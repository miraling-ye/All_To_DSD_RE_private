package com.miraling.alltodsd

import android.annotation.SuppressLint
import android.app.Activity
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioPlaybackCaptureConfiguration
import android.media.AudioRecord
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.net.Uri
import android.os.Build
import android.os.IBinder
import android.os.ParcelFileDescriptor
import android.util.Log
import androidx.core.app.NotificationCompat
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread

/**
 * Foreground service powering two real-time Native USB DSD modes:
 * 1. Direct Zero-SRC Playback (ACTION_START_DIRECT):
 *    Reads lossless FLAC/WAV via POSIX mmap directly in C++, completely bypassing
 *    Android AudioFlinger SRC & MediaCodec 16-bit truncation -> ARM64 All To DSD -> USB Native DSD.
 * 2. Global App Audio Capture (ACTION_START):
 *    Captures other apps' playback via MediaProjection + AudioPlaybackCaptureConfiguration
 *    using 32-bit float PCM at the highest/native sample rate accepted by the device.
 */
class AudioBridgeService : Service() {

    companion object {
        private const val TAG = "AllToDSD-Bridge"
        private const val CHANNEL_ID = "alltodsd_realtime_bridge"
        private const val NOTIF_ID = 1001

        const val ACTION_START        = "com.miraling.alltodsd.ACTION_START_BRIDGE"
        const val ACTION_START_DIRECT = "com.miraling.alltodsd.ACTION_START_DIRECT"
        const val ACTION_TOGGLE_PAUSE = "com.miraling.alltodsd.ACTION_TOGGLE_PAUSE"
        const val ACTION_STOP         = "com.miraling.alltodsd.ACTION_STOP_BRIDGE"

        const val EXTRA_RESULT_CODE  = "result_code"
        const val EXTRA_RESULT_DATA  = "result_data"
        const val EXTRA_FILE_URI     = "file_uri"
        const val EXTRA_DSD_MULT     = "dsd_mult"
        const val EXTRA_JM21_MODE    = "jm21_mode"
        const val EXTRA_USE_JM21     = "use_jm21"
        const val EXTRA_WIRE_FMT     = "wire_fmt"
        const val EXTRA_CAPTURE_RATE = "capture_rate" // 0 = auto-native, or 44100/48000/96000/192000

        val isRunning = AtomicBoolean(false)
        val isDirectMode = AtomicBoolean(false)
        @Volatile var lastStatus: String = "未启动实时音频输出"
    }

    private var mediaProjection: MediaProjection? = null
    private var audioRecord: AudioRecord? = null
    private var openedDac: UsbDacManager.OpenedDac? = null
    private var openedFilePfd: ParcelFileDescriptor? = null
    private var workerThread: Thread? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                stopAll()
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_TOGGLE_PAUSE -> {
                if (isDirectMode.get()) {
                    NativeAudioBridge.nativeToggleDirectPause()
                }
                return START_NOT_STICKY
            }
            ACTION_START_DIRECT -> {
                startForegroundCompat("正在启动零 SRC 母带直通 Native DSD…", forProjection = false)
                val uriStr = intent.getStringExtra(EXTRA_FILE_URI)
                val dsdMult = intent.getIntExtra(EXTRA_DSD_MULT, 256)
                val jm21Mode = intent.getIntExtra(EXTRA_JM21_MODE, 0)
                val useJm21 = intent.getBooleanExtra(EXTRA_USE_JM21, true)
                val wireFmt = intent.getIntExtra(EXTRA_WIRE_FMT, 0)
                if (uriStr.isNullOrEmpty()) {
                    lastStatus = "错误：未指定要直通播放的无损音频文件"
                    stopSelf()
                    return START_NOT_STICKY
                }
                startDirectPlayback(Uri.parse(uriStr), dsdMult, jm21Mode, useJm21, wireFmt)
            }
            ACTION_START -> {
                startForegroundCompat("正在初始化实时 All To DSD 音频接管…", forProjection = true)
                val code = intent.getIntExtra(EXTRA_RESULT_CODE, Activity.RESULT_CANCELED)
                val data = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    intent.getParcelableExtra(EXTRA_RESULT_DATA, Intent::class.java)
                } else {
                    @Suppress("DEPRECATION")
                    intent.getParcelableExtra(EXTRA_RESULT_DATA)
                }
                val dsdMult = intent.getIntExtra(EXTRA_DSD_MULT, 256)
                val jm21Mode = intent.getIntExtra(EXTRA_JM21_MODE, 0)
                val useJm21 = intent.getBooleanExtra(EXTRA_USE_JM21, true)
                val wireFmt = intent.getIntExtra(EXTRA_WIRE_FMT, 0)
                val reqCaptureRate = intent.getIntExtra(EXTRA_CAPTURE_RATE, 0)

                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                    lastStatus = "错误：接管其他应用音频需要 Android 10 及以上系统"
                    stopSelf()
                    return START_NOT_STICKY
                }
                if (code != Activity.RESULT_OK || data == null) {
                    lastStatus = "错误：未授予系统音频捕获权限"
                    stopSelf()
                    return START_NOT_STICKY
                }
                startBridge(code, data, dsdMult, jm21Mode, useJm21, wireFmt, reqCaptureRate)
            }
        }
        return START_NOT_STICKY
    }

    private fun startForegroundCompat(text: String, forProjection: Boolean) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (nm.getNotificationChannel(CHANNEL_ID) == null) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, "实时 DSD 音频输出", NotificationManager.IMPORTANCE_LOW)
            )
        }
        val stopIntent = Intent(this, AudioBridgeService::class.java).setAction(ACTION_STOP)
        val stopPi = PendingIntent.getService(
            this, 1, stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val openPi = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(if (forProjection) "星泠的魔法铺 · 全局实时 DSD 接管" else "星泠的魔法铺 · 零 SRC 母带直通 DSD")
            .setContentText(text)
            .setOngoing(true)
            .setContentIntent(openPi)
        if (!forProjection) {
            val pausePi = PendingIntent.getService(
                this, 2, Intent(this, AudioBridgeService::class.java).setAction(ACTION_TOGGLE_PAUSE),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            builder.addAction(0, "暂停/继续", pausePi)
        }
        builder.addAction(0, "停止", stopPi)
        val notif: Notification = builder.build()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val fgsType = if (forProjection) {
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION or ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
            } else {
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
            }
            startForeground(NOTIF_ID, notif, fgsType)
        } else {
            startForeground(NOTIF_ID, notif)
        }
    }

    private fun startDirectPlayback(
        uri: Uri,
        dsdMult: Int,
        jm21Mode: Int,
        useJm21: Boolean,
        wireFmt: Int
    ) {
        stopAll()
        try {
            val dacs = UsbDacManager.findAudioDacs(this)
            val dac = dacs.firstOrNull { UsbDacManager.hasPermission(this, it) }
            if (dac == null) {
                lastStatus = "错误：未检测到已授权的外置 USB 解码器，请先点击「扫描/探测 DAC」授权"
                stopSelf()
                return
            }
            val opened = UsbDacManager.openExclusive(this, dac)
            if (opened == null) {
                lastStatus = "错误：无法独占打开外置解码器 ${UsbDacManager.deviceLabel(dac)}"
                stopSelf()
                return
            }
            openedDac = opened

            val pfd = contentResolver.openFileDescriptor(uri, "r")
            if (pfd == null) {
                lastStatus = "错误：无法打开所选音频文件描述符"
                stopAll()
                stopSelf()
                return
            }
            openedFilePfd = pfd

            val res = NativeAudioBridge.nativeStartDirectPlay(
                pfd.fd, opened.fd, opened.rawDescriptors,
                dsdMult, jm21Mode, useJm21, wireFmt
            )
            if (res.startsWith("ERROR:")) {
                lastStatus = res
                stopAll()
                stopSelf()
                return
            }

            isDirectMode.set(true)
            isRunning.set(true)
            lastStatus = res
            startForegroundCompat("零 SRC 直通播放中 · DSD$dsdMult", forProjection = false)
            Log.i(TAG, "Direct zero-SRC playback started: $res")

            // Watcher thread to auto-stop service cleanly when track finishes
            workerThread = thread(start = true, name = "AllToDSD-DirectWatch") {
                try {
                    while (isRunning.get() && NativeAudioBridge.nativeIsDirectRunning()) {
                        Thread.sleep(300)
                    }
                } catch (_: InterruptedException) {
                } finally {
                    if (isRunning.get()) {
                        lastStatus = "✦ 零 SRC 直通播放已完成"
                        stopAll()
                        stopSelf()
                    }
                }
            }
        } catch (t: Throwable) {
            Log.e(TAG, "Direct playback failed", t)
            lastStatus = "直通播放失败：${t.javaClass.simpleName}: ${t.message}"
            stopAll()
            stopSelf()
        }
    }

    @SuppressLint("MissingPermission")
    private fun startBridge(
        resultCode: Int,
        resultData: Intent,
        dsdMult: Int,
        jm21Mode: Int,
        useJm21: Boolean,
        wireFmt: Int,
        reqCaptureRate: Int
    ) {
        stopAll()

        try {
            val dacs = UsbDacManager.findAudioDacs(this)
            val dac = dacs.firstOrNull { UsbDacManager.hasPermission(this, it) }
            if (dac == null) {
                lastStatus = "错误：未检测到已授权的外置 USB 解码器，请插入小尾巴并授权 USB 权限"
                stopSelf()
                return
            }
            val opened = UsbDacManager.openExclusive(this, dac)
            if (opened == null) {
                lastStatus = "错误：无法独占打开 USB 解码器 ${UsbDacManager.deviceLabel(dac)}"
                stopSelf()
                return
            }
            openedDac = opened

            val mpm = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
            val mp = mpm.getMediaProjection(resultCode, resultData)
            mediaProjection = mp

            val captureConfig = AudioPlaybackCaptureConfiguration.Builder(mp)
                .addMatchingUsage(AudioAttributes.USAGE_MEDIA)
                .addMatchingUsage(AudioAttributes.USAGE_GAME)
                .addMatchingUsage(AudioAttributes.USAGE_UNKNOWN)
                .build()

            // Probe device's native output sample rate and try requested hi-res/native rate first
            // to minimize Android AudioFlinger resampling.
            val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            val nativeSysRate = am.getProperty(AudioManager.PROPERTY_OUTPUT_SAMPLE_RATE)?.toIntOrNull() ?: 48000
            val candidateRates = linkedSetOf<Int>().apply {
                if (reqCaptureRate > 0) add(reqCaptureRate)
                add(nativeSysRate)
                add(48000)
                add(44100)
            }

            var rec: AudioRecord? = null
            var chosenRate = 48000
            for (rate in candidateRates) {
                try {
                    val minBuf = AudioRecord.getMinBufferSize(
                        rate, AudioFormat.CHANNEL_IN_STEREO, AudioFormat.ENCODING_PCM_FLOAT
                    )
                    if (minBuf <= 0) continue
                    val fmt = AudioFormat.Builder()
                        .setEncoding(AudioFormat.ENCODING_PCM_FLOAT)
                        .setSampleRate(rate)
                        .setChannelMask(AudioFormat.CHANNEL_IN_STEREO)
                        .build()
                    val candidate = AudioRecord.Builder()
                        .setAudioFormat(fmt)
                        .setBufferSizeInBytes(maxOf(minBuf * 2, 1024 * 2 * 4))
                        .setAudioPlaybackCaptureConfig(captureConfig)
                        .build()
                    if (candidate.state == AudioRecord.STATE_INITIALIZED) {
                        rec = candidate
                        chosenRate = rate
                        break
                    } else {
                        candidate.release()
                    }
                } catch (_: Exception) {
                }
            }

            if (rec == null) {
                lastStatus = "错误：AudioRecord 实时捕获初始化失败"
                stopAll()
                stopSelf()
                return
            }
            audioRecord = rec

            val startRes = NativeAudioBridge.nativeStartRealtime(
                opened.fd, opened.rawDescriptors,
                chosenRate, 2, dsdMult, jm21Mode, useJm21, wireFmt
            )
            if (startRes.startsWith("ERROR:")) {
                lastStatus = startRes
                stopAll()
                stopSelf()
                return
            }

            isDirectMode.set(false)
            isRunning.set(true)
            val rateNote = "捕获 ${chosenRate} Hz (32-bit float) → $startRes"
            lastStatus = "运行中：$rateNote"
            startForegroundCompat(rateNote, forProjection = true)
            Log.i(TAG, "Realtime DSD bridge started: $rateNote")

            workerThread = thread(start = true, name = "AllToDSD-Pump", priority = Thread.MAX_PRIORITY) {
                val framesPerChunk = 512
                val pcmBuf = FloatArray(framesPerChunk * 2)
                try {
                    rec.startRecording()
                    while (isRunning.get()) {
                        val readFloats = rec.read(pcmBuf, 0, pcmBuf.size, AudioRecord.READ_BLOCKING)
                        if (readFloats > 0) {
                            NativeAudioBridge.nativeFeedPcmFloat(pcmBuf, readFloats / 2)
                        } else if (readFloats < 0) {
                            break
                        }
                    }
                } catch (t: Throwable) {
                    Log.e(TAG, "Audio pump error", t)
                    lastStatus = "实时接管异常：${t.message}"
                } finally {
                    try { rec.stop() } catch (_: Exception) {}
                }
            }
        } catch (t: Throwable) {
            Log.e(TAG, "Failed to start bridge", t)
            lastStatus = "启动失败：${t.javaClass.simpleName}: ${t.message}"
            stopAll()
            stopSelf()
        }
    }

    private fun stopAll() {
        isRunning.set(false)
        isDirectMode.set(false)
        try { audioRecord?.stop() } catch (_: Exception) {}
        try { NativeAudioBridge.nativeStopDirectPlay() } catch (_: Exception) {}
        try { NativeAudioBridge.nativeStopRealtime() } catch (_: Exception) {}
        val cur = Thread.currentThread()
        if (workerThread != null && workerThread !== cur) {
            try { workerThread?.join(1500) } catch (_: Exception) {}
        }
        workerThread = null
        try { audioRecord?.release() } catch (_: Exception) {}
        audioRecord = null
        try { openedDac?.close() } catch (_: Exception) {}
        openedDac = null
        try { openedFilePfd?.close() } catch (_: Exception) {}
        openedFilePfd = null
        try { mediaProjection?.stop() } catch (_: Exception) {}
        mediaProjection = null
    }

    override fun onDestroy() {
        stopAll()
        super.onDestroy()
    }
}
