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
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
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
import android.os.PowerManager
import android.os.Process
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.graphics.drawable.IconCompat
import java.util.Locale
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread

/**
 * Foreground service powering two real-time Native USB DSD modes, with live
 * status bar badge rendering showing current sample rate & bit depth (e.g. "24b / 96k").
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
        const val EXTRA_CAPTURE_RATE = "capture_rate"

        val isRunning = AtomicBoolean(false)
        val isDirectMode = AtomicBoolean(false)
        @Volatile var lastStatus: String = "未启动实时音频输出"
        @Volatile var currentFormatBadge: String = ""
    }

    private var mediaProjection: MediaProjection? = null
    private var audioRecord: AudioRecord? = null
    private var openedDac: UsbDacManager.OpenedDac? = null
    private var openedFilePfd: ParcelFileDescriptor? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var workerThread: Thread? = null

    private fun acquireWakeLock() {
        releaseWakeLock()
        try {
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "AllToDSD::RealtimeAudio").apply {
                setReferenceCounted(false)
                acquire(6 * 60 * 60 * 1000L) // up to 6 hours, released on stop
            }
        } catch (_: Exception) {}
    }

    private fun releaseWakeLock() {
        try { wakeLock?.let { if (it.isHeld) it.release() } } catch (_: Exception) {}
        wakeLock = null
    }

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
                startForegroundCompat(
                    title = "星泠的魔法铺 · 零 SRC 母带直通",
                    text = "正在解析原始采样率与位深…",
                    forProjection = false,
                    sampleRateHz = 0,
                    bitDepth = 0,
                    isFloat = false
                )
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
                startForegroundCompat(
                    title = "星泠的魔法铺 · 全局实时 DSD 接管",
                    text = "正在初始化系统音频捕获…",
                    forProjection = true,
                    sampleRateHz = 0,
                    bitDepth = 0,
                    isFloat = true
                )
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

    /**
     * Renders a crisp monochrome two-line status bar icon displaying bit depth (top)
     * and sample rate in kHz (bottom), e.g.:
     *   24b       32f       16b
     *   96k       48k       44k
     */
    private fun createRateBitStatusIcon(sampleRateHz: Int, bitDepth: Int, isFloat: Boolean): IconCompat {
        val size = 96
        val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)

        val topText = when {
            bitDepth <= 0 -> "DSD"
            isFloat -> "${bitDepth}f"
            else -> "${bitDepth}b"
        }
        val khz = sampleRateHz / 1000.0
        val botText = when {
            sampleRateHz <= 0 -> "HQ"
            sampleRateHz % 1000 == 0 -> "${sampleRateHz / 1000}k"
            sampleRateHz == 44100 -> "44k"
            sampleRateHz == 88200 -> "88k"
            sampleRateHz == 176400 -> "176"
            sampleRateHz == 352800 -> "352"
            else -> String.format(Locale.US, "%.0fk", khz)
        }

        val paintTop = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            textAlign = Paint.Align.CENTER
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
            textSize = 40f
        }
        val paintBot = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            textAlign = Paint.Align.CENTER
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
            textSize = if (botText.length >= 4) 36f else 42f
        }

        canvas.drawText(topText, size / 2f, 40f, paintTop)
        canvas.drawText(botText, size / 2f, 86f, paintBot)
        return IconCompat.createWithBitmap(bmp)
    }

    private fun formatRateKhz(rateHz: Int): String {
        return if (rateHz % 1000 == 0) {
            "${rateHz / 1000} kHz"
        } else {
            String.format(Locale.US, "%.1f kHz", rateHz / 1000.0)
        }
    }

    private fun formatDsdMhz(dsdMult: Int): String {
        return when (dsdMult) {
            64 -> "2.8 MHz"
            128 -> "5.6 MHz"
            256 -> "11.2 MHz"
            512 -> "22.5 MHz"
            else -> "${dsdMult}x"
        }
    }

    private fun startForegroundCompat(
        title: String,
        text: String,
        forProjection: Boolean,
        sampleRateHz: Int,
        bitDepth: Int,
        isFloat: Boolean
    ) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (nm.getNotificationChannel(CHANNEL_ID) == null) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, "实时 DSD 音频与采样率状态栏", NotificationManager.IMPORTANCE_LOW)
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
            .setContentTitle(title)
            .setContentText(text)
            .setStyle(NotificationCompat.BigTextStyle().bigText(text))
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(openPi)

        if (sampleRateHz > 0 && bitDepth > 0) {
            builder.setSmallIcon(createRateBitStatusIcon(sampleRateHz, bitDepth, isFloat))
        } else {
            builder.setSmallIcon(R.mipmap.ic_launcher)
        }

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

            val fmt = NativeAudioBridge.nativeGetDirectFormat()
            val srcRate = if (fmt.size >= 2 && fmt[0] > 0) fmt[0] else 44100
            val srcBits = if (fmt.size >= 2 && fmt[1] > 0) fmt[1] else 16
            val badgeTitle = "${srcBits}-bit / ${formatRateKhz(srcRate)} → 1-bit DSD${dsdMult} (${formatDsdMhz(dsdMult)})"
            currentFormatBadge = badgeTitle

            isDirectMode.set(true)
            isRunning.set(true)
            acquireWakeLock()
            lastStatus = res
            startForegroundCompat(
                title = badgeTitle,
                text = "零 SRC 母带直通 · ${UsbDacManager.deviceLabel(dac)}\n$res",
                forProjection = false,
                sampleRateHz = srcRate,
                bitDepth = srcBits,
                isFloat = false
            )
            Log.i(TAG, "Direct zero-SRC playback started: $badgeTitle")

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
                        .setBufferSizeInBytes(maxOf(minBuf * 4, 8192 * 2 * 4))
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

            val badgeTitle = "32-bit float / ${formatRateKhz(chosenRate)} → 1-bit DSD${dsdMult} (${formatDsdMhz(dsdMult)})"
            currentFormatBadge = badgeTitle

            isDirectMode.set(false)
            isRunning.set(true)
            acquireWakeLock()
            lastStatus = "运行中：$badgeTitle\n$startRes"
            startForegroundCompat(
                title = badgeTitle,
                text = "全局实时接管 · ${UsbDacManager.deviceLabel(dac)}\n$startRes",
                forProjection = true,
                sampleRateHz = chosenRate,
                bitDepth = 32,
                isFloat = true
            )
            Log.i(TAG, "Realtime DSD bridge started: $badgeTitle")

            workerThread = thread(start = true, name = "AllToDSD-Pump", priority = Thread.MAX_PRIORITY) {
                try { Process.setThreadPriority(Process.THREAD_PRIORITY_URGENT_AUDIO) } catch (_: Exception) {}
                val framesPerChunk = 1024 // ~21.3 ms @ 48 kHz for smoother scheduling & higher DSP efficiency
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
        currentFormatBadge = ""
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
        releaseWakeLock()
    }

    override fun onDestroy() {
        stopAll()
        super.onDestroy()
    }
}
