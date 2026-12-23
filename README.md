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

只要戴上耳机，就能听见魔法生效时，背景悄然褪去、人声与细节重新浮现的那个瞬间。

> **获取魔法结晶**：直接前往右侧 [**Releases**](../../releases) 下载已炼制好的 Windows 可执行程序（`flac2dsf.exe`），开箱即用，无需额外运行环境。

---

<details>
<summary>掀开羊皮纸 · 查看现实技术说明与使用手册</summary>

<br />

### 1. 项目简介

**All To DSD** 是面向 PC 的 FLAC / WAV → DSF（DSD64 / 128 / 256 / 512）转换与实时处理工具，完整复刻 FiiO JM21 播放器「All To DSD」数字处理链，并已完成**数字域逐字节对拍 + 真机模拟输出频谱 + 独立第三方 DAC 解码**验证。

- **开箱即用**：在 [**Releases**](../../releases) 下载 `flac2dsf.exe`（Windows x64 静态链接，无运行时依赖）
- **最终结论档案**：详见 [REVERSE_ENGINEERING.md](./REVERSE_ENGINEERING.md)（仅保留验证结论与结构说明）
- **实时流式说明**：详见 [STREAMING_DSD.md](./STREAMING_DSD.md)
- **真机测量协议**：详见 [MEASUREMENT_PROTOCOL.md](./MEASUREMENT_PROTOCOL.md)

### 2. 快速用法

```powershell
flac2dsf.exe [options] <in.flac|in.wav> [out.dsf]
```

| 选项 | 说明 |
|---|---|
| `-r, --rate N` | DSD 倍率：`64` / `128` / `256` / `512` |
| `--jm21` | 启用 **JM21 真实处理链**（与固件逐字节对齐） |
| `--jm21-mode N` | 量化器档位：`0` = 8 抽头（低档位默认）、`1` = 6 抽头、`2` = 4 抽头（高档位默认） |
| `--gain 0dB -d 0` | 与 `--jm21` 配合使用，严格对齐设备工作点（通用 FIR 路径请保留默认 `-3 dB` + `0.05` 抖动） |
| `--stream` | 实时流式处理：读取裸 PCM（文件或 stdin）边到边转 DSD |
| `--stream-out FILE` | 流式落盘：不缓存整首，端到端延迟约 `12 ms`，输出与离线路径逐字节一致 |
| `--probe` | 探测声卡渲染端点，检查共享模式与独占 DSD 支持情况 |
| `--dsf-play` / `--dev N` | 采集系统音频并以 WASAPI 独占 RAW 模式直接输出 DSD 至声卡（需管理员权限及驱动支持） |
| `--web` | 启动内置本地网页控制台 |
| `--no-tags` | 不复制 FLAC 标签到 DSF |
| `-q, --quiet` | 静默输出 |

### 3. 处理链结构一览

```text
int32 立体声 PCM（8 B/帧）
  → 归一化（÷ 2³¹）
  → 5 级 2× 零插入 + 双二阶滤波（×32，线性）
  → N 抽头 1-bit 噪声整形量化器（mode 0/1/2 = 8/6/4 抽头，d8 = 16）
  → 8:1 打包 → 标准 DSF 容器
```

更多参数细节请运行 `flac2dsf.exe --help` 查看。

</details>

---

<div align="center">
  <sub>✧ 返回 <a href="https://github.com/miraling-ye">星泠的魔法铺</a> 查看更多藏品 ✧</sub>
</div>
