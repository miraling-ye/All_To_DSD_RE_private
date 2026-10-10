# 流式 DSD 核心（`--stream-out`）

把 PCM 音频流送进来，DSD256 的 DSF 块实时产出。**不缓冲整首**，所以活源可用。

与离线转换（`flac2dsf in.wav out.dsf`）**输出逐字节一致** —— 这是断言出来的，
不是"等效实现"，见第 7 节。

---

## 1. 快速开始

```powershell
cd H:\ALL_TO_DSD
python build_gate.py                      # 生成 build\flac2dsf.exe
```

转一个文件（最常见的用法）：

```powershell
ffmpeg -i "song.m4a" -f s24le - | .\build\flac2dsf.exe `
    --stream-out "song.dsf" `
    --pcm-bits 24 --pcm-channels 2 --pcm-rate 44100 `
    -r 256 --jm21 --force-dsf -q
```

> `--pcm-rate` 必须填**源**采样率。内部会自动重采样到 DSF 要求的标准率
> （DSD256 → 352800 Hz），这个不能省。

从已有裸 PCM 文件：

```powershell
.\build\flac2dsf.exe --stream-out out.dsf --pcm-bits 24 --pcm-channels 2 `
    --pcm-rate 48000 -r 256 --jm21 --force-dsf input.pcm
```

---

## 2. 输入格式：裸 PCM，无文件头

`--stream-out` **只认裸 PCM**，不吃容器。需要 WAV/FLAC/M4A 时先用 ffmpeg 剥头：

```powershell
ffmpeg -i song.flac -f s24le -ac 2 -ar 48000 -        # FLAC → 裸 PCM
ffmpeg -i song.m4a  -f s32le -ac 2 -ar 44100 -        # M4A  → 裸 PCM
```

三个参数共同定义输入：

| 参数 | 含义 | 默认 |
|---|---|---|
| `--pcm-bits` | 采样位宽：8 / 16 / 24 / 32 | 16 |
| `--pcm-channels` | 声道数（目前支持 1 或 2） | 2 |
| `--pcm-rate` | **源**采样率 Hz | 44100 |

字节序固定为**小端**，交错。位宽大于容器实际位宽时会做符号扩展
（与 `load_wav` 同一套约定）。

---

## 3. 关键参数

| 参数 | 说明 |
|---|---|
| `--stream-out FILE` | **必填**。启用流式 DSF 输出 |
| `--stream-out-chunk N` | 每次 `push()` 送多少帧，默认 1024。**输出与它无关** —— 门禁用 1/3/999/1024/4096/5000 六种值验证过 |
| `-r N` | 64 / 128 / 256 / 512，默认 256 |
| `--jm21` | 走 JM21 固件逆向链（与固件逐字节对拍过的那条） |
| `--force-dsf` | **低于 DSD256 时必填**，否则批处理路径会改出 WAV 而不是 DSF |
| `--ffmpeg` | 显式指定 ffmpeg 路径（仅在需要 ffmpeg 自动探测时） |
| `-q` | 静默 |

DSP 参数（`-g` 增益、`-d` 抖动、`-t` 抽头、`-s` 阶数、`--jm21-mode` …）
与离线路径完全一致，不单独列出。

---

## 4. 三条硬约束（会明确报错，不是静默降级）

**① 输出必须可寻址。** DSF 头里声明了总长度和 payload 大小，所以流式核心
先写 92 字节头（含 4 个待回填字段），`finish()` 时 `fseek` 回去补。
因此：

- ✅ 写普通文件（`.part` → 回填 → 改名）
- ❌ 直接写 stdout 管道 / 网络流 —— 会报 `streaming DSF needs a seekable sink`

**② 不支持 `--planar`。** planar 布局在文件末尾要把所有块重排一遍，
这与流式天然冲突。传了会报 `--planar reorders every block at the end of the
file, which cannot be streamed`。

**③ 只支持 1–2 声道。** 多声道 DSF 会报 `streaming core handles 1-2 channels`。

---

## 5. 延迟

以 DSD256（链上 PCM 352800 Hz）为例：

| 组成 | 延迟 | 说明 |
|---|---|---|
| 缓冲 | **11.61 ms** | 主项。攒满 4096 个链上帧才跑一次 DSP（4096/352800） |
| DSP 固有 | ~0.53 ms | 只有重采样器有 `(T−1)/2 = 23.5` 样点群延迟 @44.1 kHz；内插器和量化器是递归结构，零样点延迟 |
| 容器粒度 | 2.9 ms | 一个完整 DSF 块 = 32768 样点/声道 = 1024 输入帧 |
| **合计** | **≈ 12 ms** | |

缓冲那一项是为了与离线路径逐字节一致而保持 4096 块大小。
把它降到 1024 可以压到 2.9 ms，但 `runStages()` 的分块不变性只在 4096 下验证过，
改小会改变输出 —— **没有验证过，不要改**。

实测（喂 N 帧看输出文件增长）：

```
   1 帧 → 92 bytes        只有头
 100 帧 → 8,284 bytes
1024 帧 → 65,628 bytes    = 16 块
8192 帧 → 524,380 bytes   = 128 块
```

内存是常量级的：一个 4096 帧暂存 + 48 帧重采样环形历史 + 每声道 4096 字节块。

---

## 6. 输出速率

DSD256 立体声 = 11.2896 MHz × 2 ÷ 8 = **2.82 MB/s**；DSD512 是 5.65 MB/s。
这是输出必须穿过的速率，实时可用性取决于 CPU 余量。

```powershell
python gate6_throughput.py
```

会给出各档位的实时倍率（音频秒数 / 墙钟秒数）和峰值内存。

---

## 7. 怎么验证它真的和离线一致

```powershell
python gate6_stream.py
```

门禁做三件事：

1. 同一段音频，**批处理 DSF vs 流式 DSF 逐字节比对**
2. 六种 chunk 尺寸各跑一遍，**输出必须与 chunk 无关**
   （含 1 / 3 / 999 / 5000 这些故意跨 4096 块边界的值）
3. DSF 头字段自洽：rate、sample count、data chunk size、payload 与块数一致

覆盖 jm21 / FIR 两条路径、DSD256 / DSD512、44.1 k / 48 k 源、mode 0/2。

**这条门禁抓到过四个真 bug**，其中两个至今仍是既有缺陷：

| 现象 | 真因 |
|---|---|
| 全部 `0xC0000005` | sink 的 `ctx` 传成包装结构而非 `FILE*` |
| 输出恒等于静音 | `packBlock` 漏了 `runStages()`，量化器读到全零 |
| 重采样后冲激被削掉 5 万倍 | `decodeSample` 小端分支按大端组字节（**W64/RF64/CAF 一直在错**，门禁只测 WAV 所以没发现） |
| 带抖动时从第一个抖动位起分叉 | 抖动缓冲被复制成两份，两份的均值累加顺序不同 |

最后一条的修法不是把两份改一致，而是**消除重复**：抽成
`buildDitherBuffer()`，两边共用同一个函数。

---

## 8. 接活源

流式核心存在的意义就是不需要整首文件。任何能持续吐 PCM 的东西都能接：

```powershell
# 网络电台
ffmpeg -i "http://stream.example/live.mp3" -f s24le -ac 2 -ar 44100 - | `
    .\build\flac2dsf.exe --stream-out live.dsf --pcm-bits 24 --pcm-channels 2 `
        --pcm-rate 44100 -r 256 --jm21 --force-dsf -

# 声卡实时采集（WASAPI 独占）
ffmpeg -f dshow -i audio="FiiO M series" -f s24le -ac 2 -ar 44100 - | `
    .\build\flac2dsf.exe --stream-out capture.dsf --pcm-bits 24 --pcm-channels 2 `
        --pcm-rate 44100 -r 256 --jm21 --force-dsf -

# 另一段程序产生的 PCM
some_producer - | .\build\flac2dsf.exe --stream-out out.dsf `
    --pcm-bits 32 --pcm-channels 2 --pcm-rate 48000 -r 256 --jm21 --force-dsf -
```

注意：**管道输入可以，管道输出不行**（见第 4 节约束①）。
输出必须是文件。

中断时 `.part` 会被删除，不会留下半截 DSF；只有正常 `finish()` 才改名成
正式文件。所以 `.part` 存在就说明没跑完。

---

## 9. 与离线路径的差别（只有这一处）

```
flac2dsf in.wav out.dsf          # 离线：解容器 → 整首进内存 → 转换 → 写文件
flac2dsf --stream-out out.dsf -  # 流式：裸 PCM 分块进 → 块级出 → 落盘
```

DSP **完全相同**，输出逐字节相同。差别只有 I/O 编排，以及流式不支持
容器解码、`--planar`、多声道、非可寻址输出。

如果源本来就是 WAV 且不关心内存，用离线路径更省事（它能直接解容器，
还能复制 FLAC 标签）。

---

## 10. 已知边界

- **跨平台未验证。** 只在 Windows / MinGW-w64 上构建和测试过。
- **`-r 64/128` 走流式时必须加 `--force-dsf`**，否则批处理语义是出 WAV。
- **不复制标签。** 标签需要先读完整个文件才能写，流式做不到。
- **采样率必须是四个标准 DSF 率之一的结果**（`--jm21` 会自动选；
  FIR 路径按 `--pcm-rate` 推），否则报错而不是悄悄产出不可播放的文件。