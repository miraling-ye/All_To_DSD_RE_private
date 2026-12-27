<div align="center">

# 泠宝让声音更加清晰的魔法

<sub>✦ 星泠的魔法铺 · 编号 `All_To_DSD` · 声音炼金与最终结论档案 ✦</sub>

<p>
来自 <a href="https://github.com/miraling-ye"><b>星泠的魔法铺（miraling-ye）</b></a> 的第一件声音藏品。
</p>

</div>

---

传说在数字信号的旷野里，每一首被压缩和转码过的歌，边缘都容易沾上一层看不见的细沙与噪点。  
泠宝在铺子最安静的角落架起了一只小坩埚，把原本棱角分明的 PCM / FLAC 声音碎片轻轻投入其中，念出校准过的升频咒语，把多余的高频杂音一一拂去，最终凝结成温润清透的 DSF 母带结晶。

现在这只小坩埚不仅给电脑装上了硬件加速引擎，还做出了一只可以装进口袋的**安卓手机版**——无论在桌前还是路上，戴上耳机就能听见魔法生效的瞬间。

> **获取魔法结晶**：直接前往右侧 [**Releases**](../../releases) 下载已炼制好的 Windows 可执行程序（`flac2dsf.exe`）与安卓手机安装包（`all-to-dsd-android.apk`），开箱即用。

---

<details>
<summary>掀开羊皮纸 · 查看现实技术说明与使用手册</summary>

<br />

### 1. 项目简介

**All To DSD** 是面向 PC 与 Android 的音频 → DSF（DSD64 / 128 / 256 / 512）转换与实时处理工具，完整复刻 FiiO JM21 播放器「All To DSD」数字处理链，并已完成**数字域逐字节对拍 + 真机模拟输出频谱 + 独立第三方 DAC 解码**验证。

- **Windows 桌面版**：在 [**Releases**](../../releases) 下载 `flac2dsf.exe`（Windows x64 静态链接，零外部运行依赖，内置硬件加速）
- **Android 手机版**：在 [**Releases**](../../releases) 下载 `all-to-dsd-android.apk`（源码见 [`android/`](./android/)，支持离线转 DSF、ARM64 硬件 FMA 与多核并行）
- **最终结论档案**：详见 [REVERSE_ENGINEERING.md](./REVERSE_ENGINEERING.md)
- **实时流式说明**：详见 [STREAMING_DSD.md](./STREAMING_DSD.md)
- **真机测量协议**：详见 [MEASUREMENT_PROTOCOL.md](./MEASUREMENT_PROTOCOL.md)

### 2. 硬件加速特性

- **CPU 硬件 FMA3（bit-exact）**：运行时通过 CPUID 自动检测，使用单条 `vfmadd213sd` 指令替代软件模拟 `jfma`，与固件 ARM64 `fmadd` 保持 **100% 逐字节一致**；
- **CPU AVX2 256-bit SIMD + 多核声道并行**：立体声左右声道多线程并行处理，通用 FIR 路径启用 AVX2 向量化点积，同样保持逐字节一致；
- **OpenCL GPU 计算**：运行时动态加载系统 `OpenCL.dll`（零额外静态链接依赖），在支持 fp64 的 GPU（如 NVIDIA / AMD 独显）上支持多相重采样与 FIR 块插值 GPU 加速，无 GPU 时自动回退到 CPU 加速；
- **实测参考（i5-9300H + GTX 1650，5 秒立体声 44.1 kHz → JM21 DSD64）**：由纯标量单线程 `4.70 s (1.06× 实时)` 提升至 `1.04 s (4.78× 实时)`，约 **4.5× 提速**，输出 SHA-256 逐字节完全一致。

### 3. Windows 命令行快速用法

```powershell
flac2dsf.exe [options] <in.flac|in.wav> [out.dsf]
```

| 选项 | 说明 |
|---|---|
| `-r, --rate N` | DSD 倍率：`64` / `128` / `256` / `512` |
| `--jm21` | 启用 **JM21 真实处理链**（与固件逐字节对齐） |
| `--jm21-mode N` | 量化器档位：`0` = 8 抽头（低档位默认）、`1` = 6 抽头、`2` = 4 抽头（高档位默认） |
| `--gain 0dB -d 0` | 与 `--jm21` 配合使用，严格对齐设备工作点（通用 FIR 路径请保留默认 `-3 dB` + `0.05` 抖动） |
| `--hw MODE` | 硬件加速模式：`auto`（默认）/ `gpu`（OpenCL）/ `cpu`（AVX2+FMA3+多核）/ `off`（标量参考） |
| `--threads N` | 并行声道工作线程数（默认 `0` 自动） |
| `--hw-info` | 打印本机检测到的 CPU SIMD / OpenCL GPU 硬件能力 |
| `--stream` / `--stream-out FILE` | 实时流式处理与流式落盘（端到端延迟约 `12 ms`） |
| `--probe` / `--dsf-play` | 探测声卡并以 WASAPI 独占 RAW 模式直接输出 DSD 至声卡 |
| `--web` | 启动内置本地网页控制台 |
| `--no-tags` / `-q, --quiet` | 不复制 FLAC 标签 / 静默输出 |

### 4. Android 手机版说明（`android/`）

- **① 零 SRC 母带直通播放（100% 绕过 Android 系统重采样）**：
  - 原生 C++ `liballtodsd_native.so` 通过 POSIX `mmap` 直接解码本地 **16/24/32-bit 无损 FLAC / WAV**，**完全绕过 Android AudioFlinger 系统重采样与 MediaCodec 16-bit 截断**；
  - 64-bit 双精度原始 PCM 经 ARM64 原生 `fmadd` 硬件指令实时转为 **JM21 DSD256/128/512/64**，再由 Linux `usbdevfs` 异步等时 URB 以 **Native DSD (`DSD_U32_BE` / `DSD_U32_LE`)** 或 **DoP v1.1** 独占直出至外置 USB 解码器；
- **② 全局接管其他应用音频输出**：
  - 基于 Android 10+ `MediaProjection` + `AudioPlaybackCapture` 实时捕获网易云音乐、QQ 音乐、B 站、本地播放器等应用的 32-bit 浮点音频流，支持优先协商设备原生 / 高解析捕获采样率（44.1 / 48 / 96 / 192 kHz），实时转 Native DSD 直出外置解码器；
- **③ 全离线本机流式转 `.dsf`**：支持手机本地 FLAC / WAV / MP3 / M4A / AAC / OGG 离线流式转换（峰值内存 < 35 MB，自动导出至 `Download/AllToDSD/`），默认推荐 **DSD256 (11.2 MHz)**。

</details>

---

<div align="center">
  <sub>✧ 返回 <a href="https://github.com/miraling-ye">星泠的魔法铺</a> 查看更多藏品 ✧</sub>
</div>
