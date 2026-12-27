package com.miraling.alltodsd

import android.content.ContentValues
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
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
    private var selectedFile: File? = null
    private var selectedName: String = ""
    private var lastOutFile: File? = null
    private var convertJob: Job? = null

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

    private val pickAudioLauncher = registerForActivityResult(
        ActivityResultContracts.OpenDocument()
    ) { uri ->
        if (uri != null) {
            selectedUri = uri
            selectedFile = null
            selectedName = queryDisplayName(uri)
            tvFileName.text = "已选择：$selectedName"
            tvResult.text = ""
            btnShare.visibility = View.GONE
            btnConvert.isEnabled = true
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(buildUi())

        // Optional automated test trigger via ADB intent extras
        val testPath = intent?.getStringExtra("test_input_path")
        if (!testPath.isNullOrEmpty()) {
            val f = File(testPath)
            if (f.exists()) {
                selectedFile = f
                selectedUri = null
                selectedName = f.name
                tvFileName.text = "已选择：${f.name}"
                btnConvert.isEnabled = true
                val testRate = intent.getIntExtra("test_rate", 256)
                val idx = rateValues.indexOf(testRate)
                if (idx >= 0) spRate.setSelection(idx)
                startConversion()
            }
        }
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
            setPadding(dp(20), dp(22), dp(20), dp(32))
        }
        scroll.addView(root)

        // Header with new audio-magic icon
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
            text = "All To DSD Android · $abi / ${cores} 核 · 流式低内存 · 硬件 FMA"
            textSize = 12f
            setTextColor(Color.parseColor("#8A6F7D"))
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(16))
        })

        // Card 1: Audio file picker
        val fileCard = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            background = cardBg()
            setPadding(dp(16), dp(16), dp(16), dp(16))
        }
        tvFileName = TextView(this).apply {
            text = "尚未选择音频（支持 FLAC / WAV / MP3 / M4A / OGG）"
            textSize = 14f
            setTextColor(Color.parseColor("#4D3944"))
            setPadding(0, 0, 0, dp(12))
        }
        val btnPick = Button(this).apply {
            text = "选择本地音频文件"
            setTextColor(Color.WHITE)
            background = pillBtnBg("#E88CAE")
            setOnClickListener {
                pickAudioLauncher.launch(arrayOf("audio/*", "*/*"))
            }
        }
        fileCard.addView(tvFileName)
        fileCard.addView(btnPick)
        root.addView(fileCard, LinearLayout.LayoutParams(-1, -2).apply { bottomMargin = dp(14) })

        // Card 2: DSP Options
        val optCard = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            background = cardBg()
            setPadding(dp(16), dp(16), dp(16), dp(16))
        }

        fun addRow(label: String, spinner: Spinner) {
            optCard.addView(TextView(this).apply {
                text = label
                textSize = 13f
                setTextColor(Color.parseColor("#7A5E6C"))
                setPadding(0, dp(6), 0, dp(2))
            })
            optCard.addView(spinner)
        }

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
            setSelection(0) // Default DSD256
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
            setPadding(0, dp(10), 0, dp(4))
        }

        addRow("处理引擎", spEngine)
        addRow("目标 DSD 倍率（推荐 DSD256）", spRate)
        addRow("JM21 量化器档位", spMode)
        optCard.addView(cbHwAccel)
        root.addView(optCard, LinearLayout.LayoutParams(-1, -2).apply { bottomMargin = dp(16) })

        // Action button
        btnConvert = Button(this).apply {
            text = "开始施展声音魔法"
            isEnabled = false
            setTextColor(Color.WHITE)
            background = pillBtnBg("#D47397")
            setOnClickListener {
                if (convertJob?.isActive == true) {
                    convertJob?.cancel()
                } else {
                    startConversion()
                }
            }
        }
        root.addView(btnConvert, LinearLayout.LayoutParams(-1, dp(48)).apply { bottomMargin = dp(14) })

        // Progress & Result Card
        val statusCard = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            background = cardBg("#FFFDF9", "#F3E5D8")
            setPadding(dp(16), dp(14), dp(16), dp(14))
        }
        tvStatus = TextView(this).apply {
            text = "准备就绪，推荐选择 DSD256 转换（DSD64 底噪较高）。"
            textSize = 13f
            setTextColor(Color.parseColor("#6B5560"))
        }
        progressBar = ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal).apply {
            max = 1000
            progress = 0
            setPadding(0, dp(8), 0, dp(8))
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
        statusCard.addView(tvStatus)
        statusCard.addView(progressBar)
        statusCard.addView(tvResult)
        statusCard.addView(btnShare, LinearLayout.LayoutParams(-1, dp(42)).apply { topMargin = dp(10) })
        root.addView(statusCard)

        return scroll
    }

    private fun startConversion() {
        val uri = selectedUri
        val file = selectedFile
        if (uri == null && file == null) return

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
                        file = file,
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

                val exportedNote = withContext(Dispatchers.IO) { exportToPublicMusic(outFile, outName) }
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
                btnConvert.text = "开始施展声音魔法"
                btnConvert.isEnabled = (selectedUri != null || selectedFile != null)
            }
        }
    }

    private fun exportToPublicMusic(src: File, displayName: String): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            try {
                // MediaStore.Audio rejects audio/x-dsf on Android 14+; MediaStore.Downloads
                // accepts any binary (.dsf) cleanly into public Download/AllToDSD/.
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
