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
import android.media.AudioPlaybackCaptureConfiguration
import android.media.AudioRecord
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread

/**
 * Foreground service that intercepts playback audio from other Android apps via
 * MediaProjection + AudioPlaybackCaptureConfiguration (Android 10+), processes
 * the live PCM stream through native C++ ARM64 All-To-DSD, and streams Native DSD
 * (or DoP) exclusively to the attached external USB DAC via usbdevfs ISO URBs.
 */
class AudioBridgeService : Service() {

    companion object {
        private const val TAG = "AllToDSD-Bridge"
        private const val CHANNEL_ID = "alltodsd_realtime_bridge"
        private const val NOTIF_ID = 1001

        const val ACTION_START = "com.miraling.alltodsd.ACTION_START_BRIDGE"
        const val ACTION_STOP  = "com.miraling.alltodsd.ACTION_STOP_BRIDGE"

        const val EXTRA_RESULT_CODE = "result_code"
        const val EXTRA_RESULT_DATA = "result_data"
        const val EXTRA_DSD_MULT    = "dsd_mult"
        const val EXTRA_JM21_MODE   = "jm21_mode"
        const val EXTRA_USE_JM21    = "use_jm21"
        const val EXTRA_WIRE_FMT    = "wire_fmt"

        val isRunning = AtomicBoolean(false)
        @Volatile var lastStatus: String = "未启动实时音频接管"
    }

    private var mediaProjection: MediaProjection? = null
    private var audioRecord: AudioRecord? = null
    private var openedDac: UsbDacManager.OpenedDac? = null
    private var workerThread: Thread? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                stopBridge()
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_START -> {
                startForegroundCompat("正在初始化实时 All To DSD 音频接管…")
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
                startBridge(code, data, dsdMult, jm21Mode, useJm21, wireFmt)
            }
        }
        return START_NOT_STICKY
    }

    private fun startForegroundCompat(text: String) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (nm.getNotificationChannel(CHANNEL_ID) == null) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, "实时 DSD 音频接管", NotificationManager.IMPORTANCE_LOW)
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
        val notif: Notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("星泠的魔法铺 · 实时 DSD 音频接管")
            .setContentText(text)
            .setOngoing(true)
            .setContentIntent(openPi)
            .addAction(0, "停止接管", stopPi)
            .build()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIF_ID, notif,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION or
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
            )
        } else {
            startForeground(NOTIF_ID, notif)
        }
    }

    @SuppressLint("MissingPermission")
    private fun startBridge(
        resultCode: Int,
        resultData: Intent,
        dsdMult: Int,
        jm21Mode: Int,
        useJm21: Boolean,
        wireFmt: Int
    ) {
        stopBridge()

        try {
            // 1. Exclusively open authorized USB DAC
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

            // 2. Start native C++ ARM64 DSP + UAC2 Native DSD USB streamer
            val captureRate = 48000
            val startRes = NativeAudioBridge.nativeStartRealtime(
                opened.fd, opened.rawDescriptors,
                captureRate, 2, dsdMult, jm21Mode, useJm21, wireFmt
            )
            if (startRes.startsWith("ERROR:")) {
                lastStatus = startRes
                stopBridge()
                stopSelf()
                return
            }

            // 3. Configure MediaProjection + AudioPlaybackCapture to capture other apps' audio
            val mpm = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
            val mp = mpm.getMediaProjection(resultCode, resultData)
            mediaProjection = mp

            val captureConfig = AudioPlaybackCaptureConfiguration.Builder(mp)
                .addMatchingUsage(AudioAttributes.USAGE_MEDIA)
                .addMatchingUsage(AudioAttributes.USAGE_GAME)
                .addMatchingUsage(AudioAttributes.USAGE_UNKNOWN)
                .build()

            val fmt = AudioFormat.Builder()
                .setEncoding(AudioFormat.ENCODING_PCM_FLOAT)
                .setSampleRate(captureRate)
                .setChannelMask(AudioFormat.CHANNEL_IN_STEREO)
                .build()

            val minBuf = AudioRecord.getMinBufferSize(
                captureRate, AudioFormat.CHANNEL_IN_STEREO, AudioFormat.ENCODING_PCM_FLOAT
            )
            val bufBytes = maxOf(minBuf * 2, 1024 * 2 * 4)

            val rec = AudioRecord.Builder()
                .setAudioFormat(fmt)
                .setBufferSizeInBytes(bufBytes)
                .setAudioPlaybackCaptureConfig(captureConfig)
                .build()

            if (rec.state != AudioRecord.STATE_INITIALIZED) {
                lastStatus = "错误：AudioRecord 实时捕获初始化失败"
                stopBridge()
                stopSelf()
                return
            }
            audioRecord = rec

            isRunning.set(true)
            lastStatus = "运行中：$startRes"
            startForegroundCompat(startRes)
            Log.i(TAG, "Realtime DSD bridge started: $startRes")

            // 4. Dedicated high-priority audio pump thread
            workerThread = thread(start = true, name = "AllToDSD-Pump", priority = Thread.MAX_PRIORITY) {
                val framesPerChunk = 512 // ~10.6 ms latency @ 48 kHz
                val pcmBuf = FloatArray(framesPerChunk * 2)
                try {
                    rec.startRecording()
                    while (isRunning.get()) {
                        val readFloats = rec.read(pcmBuf, 0, pcmBuf.size, AudioRecord.READ_BLOCKING)
                        if (readFloats > 0) {
                            val frames = readFloats / 2
                            NativeAudioBridge.nativeFeedPcmFloat(pcmBuf, frames)
                        } else if (readFloats < 0) {
                            Log.w(TAG, "AudioRecord.read returned $readFloats")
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
            stopBridge()
            stopSelf()
        }
    }

    private fun stopBridge() {
        isRunning.set(false)
        try { audioRecord?.stop() } catch (_: Exception) {}
        try { workerThread?.join(1500) } catch (_: Exception) {}
        workerThread = null
        try { audioRecord?.release() } catch (_: Exception) {}
        audioRecord = null
        try { NativeAudioBridge.nativeStopRealtime() } catch (_: Exception) {}
        try { openedDac?.close() } catch (_: Exception) {}
        openedDac = null
        try { mediaProjection?.stop() } catch (_: Exception) {}
        mediaProjection = null
        if (!lastStatus.startsWith("错误") && !lastStatus.startsWith("启动失败")) {
            lastStatus = "已停止实时音频接管"
        }
    }

    override fun onDestroy() {
        stopBridge()
        super.onDestroy()
    }
}
