# USB DAC → 模拟回录测量协议

目的不是"听感"，而是回答三个目前无法回答的问题：

1. 真机 All-To-DSD 的**带内噪声**是多少（我的模型仿真给的是 19.3 dB SFSR，无参考）
2. 真机是否呈现模型预测的"**带内压低、带外明显抬升**"——这是最强的独立验证
3. 进入 `h+0x203A0` 的 PCM 标度，从而闭合 `x2` 的单位

## 0. 现状

- `FiiO M series` USB 音频设备已在 Windows 上枚举（不需要 ADB）
- **缺的是观测侧**：本机没有音频接口/ADC
- 因此本协议的第 3 节起需要一块 ADC；第 1–2 节不需要

## 1. 不需要 ADC 就能做的：USB 音频能力枚举

设备处于 USB DAC 模式时，把 JM21 当作外部音频设备。

```powershell
# 已确认存在
Get-PnpDevice | Where-Object { $_.FriendlyName -match 'FiiO' }
# -> fiio_usbaudio_sc "FiiO M series" (MEDIA)
# -> 耳机 (FiiO M series)          (AudioEndpoint)
```

要拿到**完整 UAC 能力**（支持的 Fs / bit depth / channels），任选其一：

| 工具 | 说明 |
|---|---|
| USB Device Tree Viewer (UsbTreeView) | 读 UAC/AS 描述符，最直接 |
| `usbview.exe` | 微软自带 |
| Windows 声音属性面板 | 高级属性 → 高级 → 允许 24 位 |
| 逐档试探 | 直接用 ffmpeg 指定格式打开，看是否成功（最可靠，因为它测的是实际通路） |

**逐档试探**（推荐，因为它测的是实际能通行的格式，不只是声明）：

```powershell
$ff = "C:\Program Files\BiliLiveDM\tools\ffmpeg.exe"   # 任一带 dshow 的 ffmpeg
foreach ($r in 44100,48000,88200,96000,176400,192000,384000) {
  foreach ($b in 16,24,32) {
    $dev = 'audio="FiiO M series"'
    & $ff -hide_banner -f dshow -i $dev -sample_fmt s32 -ar $r -ac 2 -t 0.1 -f null NUL 2>&1 |
      Select-String 'Audio:|Invalid|error'
  }
}
```

记录哪些 (Fs, bit depth) 组合成功 → 得到 JM21 USB DAC 的**能力边界**。
官方标称 USB DAC 输入最高 384 kHz / 32 bit，DSD256 Native。

## 2. 不需要 ADC 就能做的：受控输入信号生成

一旦确认某个 (Fs, depth) 可用，生成三个测试信号并通过 USB 送入。
**这三个信号是核心实验材料**：

```bash
# 24-bit WAV，1 kHz，-6 dBFS
# 24-bit WAV，1 kHz，-60 dBFS
# 24-bit WAV，全零（数字静音）
```

注意：All-To-DSD 是全局功能，所以**这一步就足以让设备内部走完整的 PCM→DSD 链**，
不需要在设备上做任何转换操作。

## 3. 需要 ADC：模拟回录 A/B

链路：

```
PC ──USB──► JM21 (USB DAC, All-To-DSD ON/OFF) ──► 3.5/4.4mm ──► ADC ──► PC
```

要求：

- ADC 24 bit / 96 kHz 或更高，自噪声越低越好
- 输出电平留几 dB 裕量，不要接近削波
- **固定**：同一输出口、固定数字音量、固定模拟音量

采集 20–30 秒，每个输入各一份：

| # | 输入 | All-To-DSD | 用途 |
|---|---|---|---|
| A1 | 静音 | OFF | 模拟输出本底噪声（基线） |
| A2 | 静音 | ON  | **最重要**：直接看噪声底 |
| B1 | -60 dBFS 1 kHz | OFF | 基线 |
| B2 | -60 dBFS 1 kHz | ON  | 低电平下噪声是否被信号淹没 |
| C1 | -6 dBFS 1 kHz | OFF | 基线 |
| C2 | -6 dBFS 1 kHz | ON  | 带内噪声 vs 带外抬升 |

## 4. 分析（我会做的）

```
A2 - A1  -> All-To-DSD 引入的噪声增量
分频段积分噪声: 20-200 / 200-2000 / 2k-20k / 20k-40k / 40k-96k
C2 的 1 kHz 基波幅度与失真
带外噪声抬升曲线 -> 与模型预测的 NTF 形状对比
```

**判据：**

- 若 C2 呈现"带内明显低于带外、且随频率单调抬升" → 模型的结构性结论得到独立验证
- 若 A2 的噪声底明显**低于**我的模型预测（19.3 dB 意味着 in-band 噪声偏高）
  → 我的模型在增益/标度上仍有问题
- 若真机带外抬升比模型**更陡** → 真机有我还没找到的更高阶整形环节

## 5. 已知限制（必须写进结论）

- 96 kHz 采样只能看到 **0–96 kHz**，看不到 DSD64 在 MHz 区的完整噪声整形
- 分析时必须把 **JM21 模拟输出级自己的低通响应**算进去，
  不能把录音 PSD 直接当作数字 NTF
- 因此本实验能判定"**趋势与阶数**"，不能唯一确定 NTF 系数

## 6. 术语纪律

本实验产出的一切数字都写作 **"JM21 measured"**，
与模型侧的 **"reverse-engineered model simulation"** 严格区分，不得混用。
