# All To DSD — 逆向档案（私有）

JM21「All To DSD」的完整逆向工作档案。**私有仓库**：
包含从设备固件提取的处理链细节、固件派生黄金向量与指令级分析，
**不对外公开**。公开版（算法模糊化）见 All_To_DSD_Core / All_To_DSD_网页工具。

## 内容

| 路径 | 内容 |
|---|---|
| `REVERSE_ENGINEERING.md` | 主文档（97 节）：输入契约 / 标度 / DSP / 打包 / 容器 / 全部撤回记录 |
| `HANDOFF.md` | 权威状态区（覆盖文档中被推翻的结论） |
| `MEASUREMENT_PROTOCOL.md` | 真机测量协议 |
| `src/` | C++ production 源码（与固件端到端 byte-exact） |
| `build.bat` / `build_gate.py` / `gate5.py` | 构建门禁 + 三层三方黄金回归 |
| `golden_real32/` | 18 cases × 4 文件的真实 w3=32 固件黄金向量（Unicorn 指令级执行） |
| `vendor_pull/lib64,hw/` | 从设备提取的目标库（libfiioaudio.so 等，Unicorn 模拟的输入） |
| `vendor_pull/re/` | Unicorn harness（uc_*.py）与全部分析脚本 |
| `vendor_pull/runtime_logs/` | 运行时 logcat 证据（ON/OFF A/B 等；大型 .npy 原始采集未入库，留在本地） |
| `tools/` | Python exact-FMA 参考链 / DSF 检查器 / 模拟域测量脚本 |

## 状态

数字链三方 byte-exact（mode 0/1/2 × 6 输入 × 3 层）；模拟域整形签名实测吻合。
详见 `HANDOFF.md` 第 0 节 与 `REVERSE_ENGINEERING.md` §93/§96。
