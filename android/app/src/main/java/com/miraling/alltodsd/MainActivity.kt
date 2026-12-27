package com.miraling.alltodsd

import android.Manifest
import android.app.Activity
import android.content.BroadcastReceiver
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.hardware.usb.UsbDevice
import android.hardware.usb.UsbManager
import android.media.projection.MediaProjectionManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.util.Log
import android.view.Gravity
import android.view.View
import android.widget.ArrayAdapter
import android.widget.Button
import android.widget.CheckBox
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.ScrollView
import android.widget.Spinner
import android.widget.TextView
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File
import java.util.Locale

class MainActivity : AppCompatActivity() {

    companion object {
        private const val TAG = "AllToDSD"
    }

    private var selectedUri: Uri? = null
    private var selectedName: String = ""
    private var directUri: Uri? = null
    private var directName: String = ""
    private var lastOutFile: File? = null
    private var convertJob: Job? = null

    private var detectedDac: UsbDevice? = null
    private val uiHandler = Handler(Looper.getMainLooper())
    private var statsTickActive = false

    private lateinit var tvDacStatus: TextView
    private lateinit var tvDirectFile: TextView
    private lateinit var tvBridgeStats: TextView
    private lateinit var spWireFmt: Spinner
    private lateinit var spCaptureRate: Spinner
    private lateinit var btnScanDac: Button
    private lateinit var btnPickDirect: Button
    private lateinit var btnDirectPlay: Button
    private lateinit var btnDirectPause: Button
    private lateinit var btnToggleBridge: Button

    private lateinit var tvFileName: TextView
    private lateinit var tvStatus: TextView
    private lateinit var tvResult: TextView
    private lateinit var progressBar: ProgressBar
    private lateinit var btnConvert: Button
    private lateinit var btnShare: Button
    private lateinit var spEngine: Spinner
    private lateinit var spRate: Spinner
    private lateinit var spMode: Spinner
    private lateinit var cbHwAccel: CheckBox

    // DSD256 first & default (DSD64 has an audible noise floor)
    private val rateValues = intArrayOf(256, 128, 512, 64)
    private val captureRates = intArrayOf(0, 44100, 48000, 96000, 192000)

    private val pickAudioLauncher = registerForActivityResult(
        ActivityResultContracts.OpenDocument()
    ) { uri ->
        if (uri != null) {
            selectedUri = uri
            selectedName = queryDisplayName(uri)
            tvFileName.text = "已选择：$selectedName"
            tvResult.text = ""
            btnShare.visibility = View.GONE
            btnConvert.isEnabled = true
        }
    }

    private val pickDirectLauncher = registerForActivityResult(
        ActivityResultContracts.OpenDocument()
    ) { uri ->
        if (uri != null) {
            try {
                contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
            } catch (_: Exception) {}
            directUri = uri
            directName = queryDisplayName(uri)
            tvDirectFile.text = "母带直通曲目：$directName"
            btnDirectPlay.isEnabled = true
        }
    }

    private val requestPermsLauncher = registerForActivityResult(
        ActivityResultContracts.RequestMultiplePermissions()
    ) { granted ->
        if (granted[Manifest.permission.RECORD_AUDIO] == true) {
            requestMediaProjection()
        } else {
            tvBridgeStats.text = "需要「录音/音频捕获」权限才能接管其他应用的音频输出。"
        }
    }

    private val mediaProjectionLauncher = registerForActivityResult(
        ActivityResultContracts.StartActivityForResult()
    ) { res ->
        if (res.resultCode == Activity.RESULT_OK && res.data != null) {
            launchBridgeService(res.resultCode, res.data!!)
        } else {
            tvBridgeStats.text = "已取消系统音频捕获授权。"
        }
    }

    private val usbReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
                UsbDacManager.ACTION_USB_PERMISSION -> {
                    val granted = intent.getBooleanExtra(UsbManager.EXTRA_PERMISSION_GRANTED, false)
                    refreshUsbDac(probe = granted)
                    if (!granted) {
                        tvBridgeStats.text = "未授予外置 USB 解码器独占访问权限。"
                    }
                }
                UsbManager.ACTION_USB_DEVICE_ATTACHED,
                UsbManager.ACTION_USB_DEVICE_DETACHED -> {
                    refreshUsbDac(probe = false)
                }
            }
        }
    }

    private val statsRunnable = object : Runnable {
        override fun run() {
            if (!statsTickActive) return
            updateBridgeUiState()
            uiHandler.postDelayed(this, 700)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(buildUi())

        val filter = IntentFilter().apply {
            addAction(UsbDacManager.ACTION_USB_PERMISSION)
            addAction(UsbManager.ACTION_USB_DEVICE_ATTACHED)
            addAction(UsbManager.ACTION_USB_DEVICE_DETACHED)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(usbReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("UnspecifiedRegisterReceiverFlag")
            registerReceiver(usbReceiver, filter)
        }

        refreshUsbDac(probe = false)

        if (intent?.getBooleanExtra("run_bench", false) == true) {
            CoroutineScope(Dispatchers.Default).launch {
                val r256 = NativeAudioBridge.nativeBenchmarkDsp(256)
                val r128 = NativeAudioBridge.nativeBenchmarkDsp(128)
                Log.i(TAG, r256)
                Log.i(TAG, r128)
            }
        }
    }

    override fun onResume() {
        super.onResume()
        statsTickActive = true
        uiHandler.post(statsRunnable)
    }

    override fun onPause() {
        super.onPause()
        statsTickActive = false
        uiHandler.removeCallbacks(statsRunnable)
    }

    override fun onDestroy() {
        try { unregisterReceiver(usbReceiver) } catch (_: Exception) {}
        super.onDestroy()
    }

    private fun dp(v: Int): Int = (v * resources.displayMetrics.density).toInt()

    private fun cardBg(fillHex: String = "#FFFFFF", strokeHex: String = "#F6DCE6", radiusDp: Int = 16): GradientDrawable {
        return GradientDrawable().apply {
            setColor(Color.parseColor(fillHex))
            cornerRadius = dp(radiusDp).toFloat()
            setStroke(dp(1), Color.parseColor(strokeHex))
        }
    }

    private fun pillBtnBg(fillHex: String): GradientDrawable {
        return GradientDrawable().apply {
            setColor(Color.parseColor(fillHex))
            cornerRadius = dp(24).toFloat()
        }
    }

    private fun buildUi(): View {
        val scroll = ScrollView(this).apply {
            setBackgroundColor(Color.parseColor("#FFF9FB"))
        }
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(20), dp(20), dp(20), dp(32))
        }
        scroll.addView(root)

        // Header
        root.addView(ImageView(this).apply {
            setImageResource(R.mipmap.ic_launcher)
            scaleType = ImageView.ScaleType.FIT_CENTER
        }, LinearLayout.LayoutParams(dp(64), dp(64)).apply {
            gravity = Gravity.CENTER_HORIZONTAL
            bottomMargin = dp(8)
        })

        root.addView(TextView(this).apply {
            text = "✦ 星泠的魔法铺"
            textSize = 13f
            setTextColor(Color.parseColor("#D47397"))
            gravity = Gravity.CENTER
        })
        root.addView(TextView(this).apply {
            text = "泠宝让声音更加清晰的魔法"
            textSize = 21f
            setTypeface(null, Typeface.BOLD)
            setTextColor(Color.parseColor("#3D2B35"))
            gravity = Gravity.CENTER
            setPadding(0, dp(4), 0, dp(4))
        })
        val cores = Runtime.getRuntime().availableProcessors()
        val abi = Build.SUPPORTED_ABIS.firstOrNull() ?: "ARM"
        root.addView(TextView(this).apply {
            text = "All To DSD Android · $abi / ${cores} 核 · 零 SRC 直通 + Native USB DSD"
            textSize = 12f
            setTextColor(Color.parseColor("#8A6F7D"))
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(16))
        })

        fun addRow(parent: LinearLayout, label: String, spinner: Spinner) {
            parent.addView(TextView(this).apply {
                text = label
                textSize = 12.5f
                setTextColor(Color.parseColor("#7A5E6C"))
                setPadding(0, dp(6), 0, dp(2))
            })
            parent.addView(spinner)
        }

        // Card 1: Shared DSP Options
        val optCard = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            background = cardBg()
            setPadding(dp(16), dp(14), dp(16), dp(14))
        }
        optCard.addView(TextView(this).apply {
            text = "✦ 声音炼金参数（直通 / 接管 / 离线共用）"
            textSize = 14f
            setTypeface(null, Typeface.BOLD)
            setTextColor(Color.parseColor("#3D2B35"))
            setPadding(0, 0, 0, dp(4))
        })

        spEngine = Spinner(this).apply {
            adapter = ArrayAdapter(
                this@MainActivity, android.R.layout.simple_spinner_dropdown_item,
                listOf("JM21 真实路径（固件复刻 · 推荐）", "通用 FIR 路径（Kaiser-Sinc）")
            )
        }
        spRate = Spinner(this).apply {
            adapter = ArrayAdapter(
                this@MainActivity, android.R.layout.simple_spinner_dropdown_item,
                listOf(
                    "DSD256 (11.2 MHz · 推荐)",
                    "DSD128 (5.6 MHz)",
                    "DSD512 (22.5 MHz · 极高码率)",
                    "DSD64 (2.8 MHz · 底噪较高，不推荐)"
                )
            )
            setSelection(0)
        }
        spMode = Spinner(this).apply {
            adapter = ArrayAdapter(
                this@MainActivity, android.R.layout.simple_spinner_dropdown_item,
                listOf("Mode 0 · 8 抽头（设备低档位默认）", "Mode 1 · 6 抽头", "Mode 2 · 4 抽头（设备高档位默认）")
            )
        }
        cbHwAccel = CheckBox(this).apply {
            text = "启用硬件加速（ARM64 硬件 FMA + 多核并行）"
            isChecked = true
            setTextColor(Color.parseColor("#4D3944"))
            setPadding(0, dp(8), 0, dp(2))
        }

        addRow(optCard, "处理引擎", spEngine)
        addRow(optCard, "目标 DSD 倍率（推荐 DSD256）", spRate)
        addRow(optCard, "JM21 量化器档位", spMode)
        optCard.addView(cbHwAccel)
        root.addView(optCard, LinearLayout.LayoutParams(-1, -2).apply { bottomMargin = dp(14) })

        // Card 2: External USB DAC Native DSD (Zero-SRC Direct + Global App Capture)
        val bridgeCard = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            background = cardBg("#FFFDFE", "#E8B7CA")
            setPadding(dp(16), dp(16), dp(16), dp(16))
        }
        bridgeCard.addView(TextView(this).apply {
            text = "✦ 外置 USB 解码器独占直出 (Native DSD)"
            textSize = 15f
            setTypeface(null, Typeface.BOLD)
            setTextColor(Color.parseColor("#3D2B35"))
        })

        tvDacStatus = TextView(this).apply {
            text = "正在扫描外置 USB 解码器…"
            textSize = 13f
            setTextColor(Color.parseColor("#4D3944"))
            setPadding(0, dp(6), 0, dp(6))
        }
        bridgeCard.addView(tvDacStatus)

        spWireFmt = Spinner(this).apply {
            adapter = ArrayAdapter(
                this@MainActivity, android.R.layout.simple_spinner_dropdown_item,
                listOf(
                    "Native DSD (U32_BE · 推荐 XMOS/FiiO/iBasso)",
                    "Native DSD (U32_LE · Savitech/部分解码器)",
                    "DoP v1.1 (兼容不支持 Native 的解码器)"
                )
            )
        }
        addRow(bridgeCard, "外置解码器输出格式", spWireFmt)

        btnScanDac = Button(this).apply {
            text = "扫描 / 探测外置 DAC 能力"
            setTextColor(Color.parseColor("#D47397"))
            background = cardBg("#FFF5F9", "#E88CAE", 24)
            setOnClickListener { onScanOrAuthorizeDac() }
        }
        bridgeCard.addView(btnScanDac, LinearLayout.LayoutParams(-1, dp(42)).apply {
            topMargin = dp(8); bottomMargin = dp(12)
        })

        // Sub-section A: Zero-SRC Bit-Perfect Local FLAC/WAV Direct Player
        bridgeCard.addView(TextView(this).apply {
            text = "① 零 SRC 母带直通播放（100% 绕过 Android 系统重采样）"
            textSize = 13.5f
            setTypeface(null, Typeface.BOLD)
            setTextColor(Color.parseColor("#3D2B35"))
        })
        bridgeCard.addView(TextView(this).apply {
            text = "原生 C++ mmap 直解 16/24/32-bit FLAC 与 WAV，完全不经过 AudioFlinger 与 MediaCodec，原始采样率直进 All To DSD → Native DSD。"
            textSize = 11.5f
            setTextColor(Color.parseColor("#7A5E6C"))
            setPadding(0, dp(2), 0, dp(6))
        })
        tvDirectFile = TextView(this).apply {
            text = "未选择直通母带（支持原生无损 FLAC / WAV）"
            textSize = 12.5f
            setTextColor(Color.parseColor("#4D3944"))
            setPadding(0, 0, 0, dp(6))
        }
        bridgeCard.addView(tvDirectFile)

        val directRow = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        btnPickDirect = Button(this).apply {
            text = "选无损曲目"
            setTextColor(Color.WHITE)
            background = pillBtnBg("#E88CAE")
            setOnClickListener { pickDirectLauncher.launch(arrayOf("audio/*", "*/*")) }
        }
        btnDirectPlay = Button(this).apply {
            text = "零 SRC 直通播放"
            isEnabled = false
            setTextColor(Color.WHITE)
            background = pillBtnBg("#D47397")
            setOnClickListener { onDirectPlayClicked() }
        }
        btnDirectPause = Button(this).apply {
            text = "暂停"
            visibility = View.GONE
            setTextColor(Color.parseColor("#D47397"))
            background = cardBg("#FFF5F9", "#E88CAE", 24)
            setOnClickListener {
                startService(Intent(this@MainActivity, AudioBridgeService::class.java).setAction(AudioBridgeService.ACTION_TOGGLE_PAUSE))
            }
        }
        directRow.addView(btnPickDirect, LinearLayout.LayoutParams(0, dp(42), 1.0f).apply { rightMargin = dp(6) })
        directRow.addView(btnDirectPlay, LinearLayout.LayoutParams(0, dp(42), 1.3f))
        directRow.addView(btnDirectPause, LinearLayout.LayoutParams(0, dp(42), 0.7f).apply { leftMargin = dp(6) })
        bridgeCard.addView(directRow, LinearLayout.LayoutParams(-1, -2).apply { bottomMargin = dp(14) })

        // Sub-section B: Global System App Audio Capture
        bridgeCard.addView(TextView(this).apply {
            text = "② 全局接管其他音乐 App 输出"
            textSize = 13.5f
            setTypeface(null, Typeface.BOLD)
            setTextColor(Color.parseColor("#3D2B35"))
        })
        bridgeCard.addView(TextView(this).apply {
            text = "捕获网易云/QQ音乐/B站等应用的 32-bit 浮点流实时转 Native DSD（免 Root 受系统混音策略约束，可优先尝试高解析捕获率减少 SRC）。"
            textSize = 11.5f
            setTextColor(Color.parseColor("#7A5E6C"))
            setPadding(0, dp(2), 0, dp(4))
        })

        spCaptureRate = Spinner(this).apply {
            adapter = ArrayAdapter(
                this@MainActivity, android.R.layout.simple_spinner_dropdown_item,
                listOf(
                    "自动匹配设备原生采样率（推荐）",
                    "44.1 kHz (CD 原生族)",
                    "48.0 kHz (系统默认)",
                    "96.0 kHz (高解析尝试)",
                    "192.0 kHz (超高解析尝试)"
                )
            )
        }
        addRow(bridgeCard, "全局接管捕获采样率", spCaptureRate)

        btnToggleBridge = Button(this).apply {
            text = "启动全局应用音频接管"
            setTextColor(Color.WHITE)
            background = pillBtnBg("#D47397")
            setOnClickListener { onToggleBridgeClicked() }
        }
        bridgeCard.addView(btnToggleBridge, LinearLayout.LayoutParams(-1, dp(44)).apply {
            topMargin = dp(8); bottomMargin = dp(10)
        })

        tvBridgeStats = TextView(this).apply {
            text = "提示：请先插入 USB-C 外置解码器并点击「扫描 / 探测外置 DAC 能力」授权。"
            textSize = 12f
            setTextColor(Color.parseColor("#6B5560"))
        }
        bridgeCard.addView(tvBridgeStats)
        root.addView(bridgeCard, LinearLayout.LayoutParams(-1, -2).apply { bottomMargin = dp(14) })

        // Card 3: Offline File -> DSF
        val fileCard = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            background = cardBg()
            setPadding(dp(16), dp(16), dp(16), dp(16))
        }
        fileCard.addView(TextView(this).apply {
            text = "✦ 离线转换本地音频为 .dsf 文件"
            textSize = 15f
            setTypeface(null, Typeface.BOLD)
            setTextColor(Color.parseColor("#3D2B35"))
            setPadding(0, 0, 0, dp(6))
        })
        tvFileName = TextView(this).apply {
            text = "尚未选择音频（支持 FLAC / WAV / MP3 / M4A / OGG）"
            textSize = 13.5f
            setTextColor(Color.parseColor("#4D3944"))
            setPadding(0, 0, 0, dp(10))
        }
        val btnPick = Button(this).apply {
            text = "选择本地音频文件"
            setTextColor(Color.WHITE)
            background = pillBtnBg("#E88CAE")
            setOnClickListener { pickAudioLauncher.launch(arrayOf("audio/*", "*/*")) }
        }
        btnConvert = Button(this).apply {
            text = "开始离线转换"
            isEnabled = false
            setTextColor(Color.WHITE)
            background = pillBtnBg("#D47397")
            setOnClickListener {
                if (convertJob?.isActive == true) convertJob?.cancel()
                else startConversion()
            }
        }
        tvStatus = TextView(this).apply {
            text = "准备就绪，离线输出将保存在 Download/AllToDSD/。"
            textSize = 12.5f
            setTextColor(Color.parseColor("#6B5560"))
            setPadding(0, dp(10), 0, 0)
        }
        progressBar = ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal).apply {
            max = 1000
            progress = 0
            setPadding(0, dp(6), 0, dp(6))
        }
        tvResult = TextView(this).apply {
            text = ""
            textSize = 12.5f
            setTextColor(Color.parseColor("#4D3944"))
        }
        btnShare = Button(this).apply {
            text = "分享 / 用音乐播放器打开 DSF"
            visibility = View.GONE
            setTextColor(Color.WHITE)
            background = pillBtnBg("#E88CAE")
            setOnClickListener { shareOutput() }
        }
        fileCard.addView(tvFileName)
        fileCard.addView(btnPick, LinearLayout.LayoutParams(-1, dp(42)).apply { bottomMargin = dp(8) })
        fileCard.addView(btnConvert, LinearLayout.LayoutParams(-1, dp(44)))
        fileCard.addView(tvStatus)
        fileCard.addView(progressBar)
        fileCard.addView(tvResult)
        fileCard.addView(btnShare, LinearLayout.LayoutParams(-1, dp(42)).apply { topMargin = dp(8) })
        root.addView(fileCard)

        return scroll
    }

    private fun refreshUsbDac(probe: Boolean) {
        val dacs = UsbDacManager.findAudioDacs(this)
        detectedDac = dacs.firstOrNull()
        val dev = detectedDac
        if (dev == null) {
            tvDacStatus.text = "外置 USB 解码器：未检测到（请插入 USB-C 小尾巴/解码器）"
        } else {
            val hasPerm = UsbDacManager.hasPermission(this, dev)
            val label = UsbDacManager.deviceLabel(dev)
            tvDacStatus.text = "已检测到：$label" + if (hasPerm) " [已授权]" else " [待授权]"
            if (probe && hasPerm) {
                tvBridgeStats.text = UsbDacManager.probeDeviceSummary(this, dev)
            }
        }
    }

    private fun onScanOrAuthorizeDac() {
        refreshUsbDac(probe = false)
        val dev = detectedDac
        if (dev == null) {
            tvBridgeStats.text = "未发现 USB Audio 设备。请检查 OTG / USB 解码器连接后重试。"
            return
        }
        if (!UsbDacManager.hasPermission(this, dev)) {
            tvBridgeStats.text = "正在请求外置解码器 USB 独占访问权限…"
            UsbDacManager.requestPermission(this, dev)
        } else {
            tvBridgeStats.text = UsbDacManager.probeDeviceSummary(this, dev)
        }
    }

    private val requestNotifPermLauncher = registerForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) {
        launchDirectService()
    }

    private fun onDirectPlayClicked() {
        if (AudioBridgeService.isRunning.get() && AudioBridgeService.isDirectMode.get()) {
            startService(Intent(this, AudioBridgeService::class.java).setAction(AudioBridgeService.ACTION_STOP))
            updateBridgeUiState()
            return
        }
        if (directUri == null) {
            tvBridgeStats.text = "请先点击「选无损曲目」选择一个 FLAC 或 WAV 文件。"
            return
        }
        refreshUsbDac(probe = false)
        val dev = detectedDac
        if (dev == null) {
            tvBridgeStats.text = "请先插入外置 USB 解码器（小尾巴 / 便携耳放）。"
            return
        }
        if (!UsbDacManager.hasPermission(this, dev)) {
            tvBridgeStats.text = "请先允许访问外置 USB 解码器，授权后再次点击「零 SRC 直通播放」。"
            UsbDacManager.requestPermission(this, dev)
            return
        }
        // Ensure Android 13+ notification permission so status bar sample rate / bit depth badge is visible
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
            requestNotifPermLauncher.launch(Manifest.permission.POST_NOTIFICATIONS)
        } else {
            launchDirectService()
        }
    }

    private fun launchDirectService() {
        val uri = directUri ?: return
        val svcIntent = Intent(this, AudioBridgeService::class.java).apply {
            action = AudioBridgeService.ACTION_START_DIRECT
            putExtra(AudioBridgeService.EXTRA_FILE_URI, uri.toString())
            putExtra(AudioBridgeService.EXTRA_DSD_MULT, rateValues[spRate.selectedItemPosition])
            putExtra(AudioBridgeService.EXTRA_JM21_MODE, spMode.selectedItemPosition)
            putExtra(AudioBridgeService.EXTRA_USE_JM21, spEngine.selectedItemPosition == 0)
            putExtra(AudioBridgeService.EXTRA_WIRE_FMT, spWireFmt.selectedItemPosition)
        }
        ContextCompat.startForegroundService(this, svcIntent)
        tvBridgeStats.text = "正在启动零 SRC 母带直通 Native DSD…"
        uiHandler.postDelayed({ updateBridgeUiState() }, 500)
    }

    private fun onToggleBridgeClicked() {
        if (AudioBridgeService.isRunning.get() && !AudioBridgeService.isDirectMode.get()) {
            startService(Intent(this, AudioBridgeService::class.java).setAction(AudioBridgeService.ACTION_STOP))
            updateBridgeUiState()
            return
        }

        refreshUsbDac(probe = false)
        val dev = detectedDac
        if (dev == null) {
            tvBridgeStats.text = "请先插入外置 USB 解码器（小尾巴 / 便携耳放）。"
            return
        }
        if (!UsbDacManager.hasPermission(this, dev)) {
            tvBridgeStats.text = "请先允许访问外置 USB 解码器，授权后再次点击启动。"
            UsbDacManager.requestPermission(this, dev)
            return
        }

        val needPerms = mutableListOf<String>()
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            needPerms.add(Manifest.permission.RECORD_AUDIO)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
            needPerms.add(Manifest.permission.POST_NOTIFICATIONS)
        }
        if (needPerms.isNotEmpty()) {
            requestPermsLauncher.launch(needPerms.toTypedArray())
        } else {
            requestMediaProjection()
        }
    }

    private fun requestMediaProjection() {
        val mpm = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
        mediaProjectionLauncher.launch(mpm.createScreenCaptureIntent())
    }

    private fun launchBridgeService(resultCode: Int, resultData: Intent) {
        val svcIntent = Intent(this, AudioBridgeService::class.java).apply {
            action = AudioBridgeService.ACTION_START
            putExtra(AudioBridgeService.EXTRA_RESULT_CODE, resultCode)
            putExtra(AudioBridgeService.EXTRA_RESULT_DATA, resultData)
            putExtra(AudioBridgeService.EXTRA_DSD_MULT, rateValues[spRate.selectedItemPosition])
            putExtra(AudioBridgeService.EXTRA_JM21_MODE, spMode.selectedItemPosition)
            putExtra(AudioBridgeService.EXTRA_USE_JM21, spEngine.selectedItemPosition == 0)
            putExtra(AudioBridgeService.EXTRA_WIRE_FMT, spWireFmt.selectedItemPosition)
            putExtra(AudioBridgeService.EXTRA_CAPTURE_RATE, captureRates[spCaptureRate.selectedItemPosition])
        }
        ContextCompat.startForegroundService(this, svcIntent)
        tvBridgeStats.text = "正在接管系统音频并开启外置解码器 Native DSD 直出…"
        uiHandler.postDelayed({ updateBridgeUiState() }, 600)
    }

    private fun updateBridgeUiState() {
        val running = AudioBridgeService.isRunning.get()
        val direct = AudioBridgeService.isDirectMode.get()

        btnDirectPlay.text = if (running && direct) "停止直通" else "零 SRC 直通播放"
        btnDirectPlay.background = pillBtnBg(if (running && direct) "#8A5E72" else "#D47397")
        btnDirectPlay.isEnabled = (directUri != null) || (running && direct)
        btnDirectPause.visibility = if (running && direct) View.VISIBLE else View.GONE

        btnToggleBridge.text = if (running && !direct) "停止全局音频接管" else "启动全局应用音频接管"
        btnToggleBridge.background = pillBtnBg(if (running && !direct) "#8A5E72" else "#D47397")

        if (running) {
            val badge = AudioBridgeService.currentFormatBadge
            val header = if (badge.isNotEmpty()) "✦ 当前音频流：$badge\n" else ""
            tvBridgeStats.text = if (direct) {
                header + NativeAudioBridge.nativeGetDirectStats()
            } else {
                header + NativeAudioBridge.nativeGetStats()
            }
        } else if (AudioBridgeService.lastStatus != "未启动实时音频输出") {
            tvBridgeStats.text = AudioBridgeService.lastStatus
        }
    }

    private fun startConversion() {
        val uri = selectedUri ?: return

        btnConvert.text = "取消转换"
        btnShare.visibility = View.GONE
        progressBar.progress = 0
        tvResult.text = ""

        val opt = ConvertOptions(
            dsdRateMult = rateValues[spRate.selectedItemPosition],
            useJm21 = spEngine.selectedItemPosition == 0,
            jm21Mode = spMode.selectedItemPosition,
            hwAccel = cbHwAccel.isChecked
        )

        convertJob?.cancel()
        convertJob = CoroutineScope(Dispatchers.Main).launch {
            try {
                tvStatus.text = "正在初始化流式引擎…"
                val baseName = selectedName.substringBeforeLast('.', "output")
                val outName = "${baseName}_DSD${opt.dsdRateMult}.dsf"
                val outDir = File(getExternalFilesDir(Environment.DIRECTORY_MUSIC), "AllToDSD").apply { mkdirs() }
                val outFile = File(outDir, outName)

                val stats = withContext(Dispatchers.Default) {
                    DspCore.convertStreaming(
                        context = this@MainActivity,
                        uri = uri,
                        file = null,
                        displayName = selectedName,
                        outFile = outFile,
                        opt = opt
                    ) { p, msg ->
                        runOnUiThread {
                            progressBar.progress = (p * 1000).toInt().coerceIn(0, 1000)
                            tvStatus.text = msg
                        }
                    }
                }

                val exportedNote = withContext(Dispatchers.IO) { exportToPublicDownloads(outFile, outName) }
                lastOutFile = outFile

                val mb = stats.outBytes / 1048576.0
                val rt = if (stats.elapsedSeconds > 0) stats.audioSeconds / stats.elapsedSeconds else 0.0
                val summary = String.format(
                    Locale.US,
                    "输出文件：%s (%.2f MiB)\n采样率：%d Hz → DSD %d Hz (%d ch)\n硬件加速：%s\n耗时：%.2f 秒 (%.2fx 实时)\n保存位置：%s",
                    outName, mb, stats.inRate, stats.dsdRate, stats.channels,
                    stats.hwInfo, stats.elapsedSeconds, rt, exportedNote
                )
                Log.i(TAG, "CONVERT_SUCCESS: $summary")
                tvStatus.text = "✦ 转换完成！"
                tvResult.text = summary
                btnShare.visibility = View.VISIBLE
            } catch (_: CancellationException) {
                tvStatus.text = "已取消转换"
            } catch (t: Throwable) {
                Log.e(TAG, "CONVERT_FAILED", t)
                tvStatus.text = "转换失败：${t.javaClass.simpleName}: ${t.message}"
            } finally {
                btnConvert.text = "开始离线转换"
                btnConvert.isEnabled = (selectedUri != null)
            }
        }
    }

    private fun exportToPublicDownloads(src: File, displayName: String): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            try {
                val values = ContentValues().apply {
                    put(MediaStore.MediaColumns.DISPLAY_NAME, displayName)
                    put(MediaStore.MediaColumns.MIME_TYPE, "application/octet-stream")
                    put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS + "/AllToDSD")
                }
                val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                if (uri != null) {
                    contentResolver.openOutputStream(uri)?.use { out ->
                        src.inputStream().use { it.copyTo(out) }
                    }
                    return "Download/AllToDSD/$displayName"
                }
            } catch (e: Exception) {
                Log.w(TAG, "MediaStore Downloads export fallback: ${e.message}")
            }
        }
        return src.absolutePath
    }

    private fun shareOutput() {
        val f = lastOutFile ?: return
        val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", f)
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = "audio/*"
            putExtra(Intent.EXTRA_STREAM, uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        startActivity(Intent.createChooser(intent, "分享或用 DSD 播放器打开"))
    }

    private fun queryDisplayName(uri: Uri): String {
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
            if (c.moveToFirst()) return c.getString(0) ?: "audio"
        }
        return uri.lastPathSegment?.substringAfterLast('/') ?: "audio"
    }
}
