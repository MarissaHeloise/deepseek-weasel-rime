# DEEPSEEK 修改的小狼毫 RIME 输入法

> **非官方第三方修改**：本仓库是 **DeepSeek 于 2026-12-26 协助修改、2026-12-27 继续迭代并实测**的 Weasel（小狼毫）Rime 配置升级包 + 轻量 Windows 操作提示助手（RimeHint）。名字里的 “DeepSeek” 只说明修改来源；本仓库**不是** DeepSeek 官方产品，与 DeepSeek 官方无关。Weasel、librime、雾凇拼音（rime-ice）版权归各自作者所有，本仓库按 **GPL-3.0** 开源。

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)
![Platform: Windows](https://img.shields.io/badge/Platform-Windows%2010%2F11-lightgrey)
![Weasel: 0.18.0](https://img.shields.io/badge/Tested%20with-Weasel%200.18.0-green)

一句话：**在小狼毫 0.18.0 上，用雾凇拼音替换朙月拼音，开启 4 条核心模糊音，把左右 Shift 都改成「先提交已有中文 / 切英文并保持」，再加上搜狗式候选键位、操作提示条和真正跟随引擎状态的中 / 英模式徽标。** 在 76 条自建输入评测里，首候选命中从 **81.58% → 98.68%**，首屏命中从 **81.58% → 100%**。

### 2026-12-27 新增：一眼看出中/英、贴候选窗的按键提示、设置与 API

| 中文组字：候选窗右侧蓝「中」+ 下方操作提示条 | 按 Shift：提交中文，右下角变橙色「英」 | 设置：提示条状态 / 模式指示 / 开机自启 |
|---|---|---|
| ![中文候选与中英徽标和操作提示条](docs/screenshots/gui-08-hint-and-mode-zh.png) | ![英文模式橙色英徽标](docs/screenshots/gui-09-mode-en.png) | ![RimeHint 设置](docs/screenshots/gui-10-settings.png) |

这三项是 2026-12-27 在真实记事本里对**安装版** `%LOCALAPPDATA%\RimeHint\RimeHint.exe` 的实机截屏，详见 [体验升级](#2026-12-27-体验升级搜狗式键位操作提示条中英模式徽标)。

### 2026-12-26 首版实测截图（候选与 Shift）

| 输入 `nihao` | 组字中按左 Shift：先提交「你好」 | 接着打英文：`hello world hello` 直出并保持 |
|---|---|---|
| ![nihao 候选](docs/screenshots/gui-01-candidates.png) | ![按 Shift 后你好已进正文](docs/screenshots/gui-02-after-shift.png) | ![英文持久](docs/screenshots/gui-03-english-persists.png) |

| `zongwen` → 中文 | `damoxing` → 大模型 | `jingtian` → 今天 |
|---|---|---|
| ![zongwen](docs/screenshots/gui-05-fuzzy-zongwen.png) | ![damoxing](docs/screenshots/gui-06-modern-damoxing.png) | ![jingtian](docs/screenshots/gui-07-fuzzy-jingtian.png) |

> 截图为 2026-12-26 在真实 Windows 记事本里的区域截屏（由 [`scripts/gui_smoke.ps1`](scripts/gui_smoke.ps1) 驱动；小狼毫候选窗是独立顶层窗口）。完整记录见 [docs/REPORT.md](docs/REPORT.md)。

## 改了什么

| 项 | 之前（小狼毫默认） | 之后 |
|---|---|---|
| 默认方案 | `luna_pinyin_simp`（朙月拼音·简化字） | `rime_ice`（雾凇拼音），旧方案仍保留在 `schema_list` 里可切换 |
| 词库 | 朙月拼音自带词库（约 70,782 行） | 雾凇拼音 `rime-ice`（固定 commit `1b6b7d8f`，含 `cn_dicts` 约 45MB、英文词库、日期/计算等 Lua） |
| 模糊音 | 未开启 | 4 条：`z/zh`、`c/ch`、`s/sh` 互认；`in/ing` 互认，但**限定声母 `[bjdpqtxmnl]`**，不把 `yin` 和 `ying` 互相模糊（避免「抖音」被「都应」压过） |
| 左右 Shift（2026-12-27 起） | 左 Shift `inline_ascii`：组字中是临时英文，上屏后弹回中文；右 Shift 是 `commit_text` | 左右 Shift 都是 `commit_text`：组字中先提交已有中文，再切英文并保持；空闲时按一下切回中文 |
| 候选键位（2026-12-27 起） | 数字键选词、`- / =` 或 `, / .` 翻页，`Tab` 用作拼音辅助输入 | 5 个候选一页；`Tab` 高亮下一项、`Shift+Tab` 上一项、`空格` 确认当前高亮；`Ctrl+C` 下一页、`Ctrl+A` 上一页（只在候选菜单打开时生效） |
| 操作提示条（2026-12-27 起） | 无 | 轻量 `.NET` 小工具 `RimeHint.exe`：候选窗下方常驻按键说明，可收起为「操作提示」小条、可隐藏、托盘和设置里可重新打开；**不改 Weasel 源码** |
| 中 / 英模式指示（2026-12-27 起） | 只能看候选窗或猜 | 蓝框「中」/ 橙框「英」徽标，由 Rime Lua 读**引擎真实 `ascii_mode`** 发布，不靠键盘钩子猜；Shift 一松开就更新 |

覆盖三个 Rime 用户配置文件（[`config/default.custom.yaml`](config/default.custom.yaml)、[`config/rime_ice.schema.yaml`](config/rime_ice.schema.yaml)、[`config/rime_ice.custom.yaml`](config/rime_ice.custom.yaml)）与一个只读观测器 [`config/lua/rime_mode.lua`](config/lua/rime_mode.lua)，并复制雾凇拼音的词典和配套文件；另外安装独立的 [`hint/bin/RimeHint.exe`](hint/bin/RimeHint.exe)。**没有改 Weasel / librime 的源码，也没有改 `weasel.custom.yaml`（外观保持原样）。**

### 关于 Shift 的准确说明

- 旧版**空闲时**按 Shift 本来就能切英文；真正的痛点是：**正在打拼音（组字）时按左 Shift**，librime 的 `inline_ascii` 会把你带进“临时英文”，这时打 `hello world` 空格上屏，下一句又弹回中文。
- 左 Shift 改成 `commit_text`，并在 `default.custom.yaml` 里把右 Shift 也明确设为 `commit_text`（雾凇上游的 `default.yaml` 把 `Shift_R` 默认设为 `noop`）：两个 Shift 都是先把当前候选/已组好的中文提交上屏，切到英文并**跨词保持**，直到再按一下切回中文。
- 长按 Shift ≥ 500ms 不会切换（librime 只把 500ms 内的短按算作切换）；这是引擎自带行为，实测 650ms 长按不误触。

## 2026-12-27 体验升级：搜狗式键位、操作提示条、中/英模式徽标

### 搜狗式候选键位

配置在 [`config/rime_ice.custom.yaml`](config/rime_ice.custom.yaml)（通过 Rime 的 `patch` 机制合入 `rime_ice` 方案）：

| 按键 | 行为 | 生效条件 |
|---|---|---|
| `Tab` | 高亮逐项下移；到第 5 项后再按会进入下一页高亮第 1 项 | `when: has_menu`（候选菜单打开） |
| `Shift+Tab` | 高亮逐项上移；到第 1 项后再按会回到上一页第 5 项 | `when: has_menu` |
| `空格` | 提交当前高亮候选（Rime 原生行为） | 候选菜单打开 |
| `Ctrl+C` | 下一页，高亮保持相对位置 | `when: has_menu` |
| `Ctrl+A` | 上一页，高亮保持相对位置 | `when: has_menu` |

> 没有候选菜单时这四条绑定不生效，`Ctrl+C` / `Ctrl+A` 仍然是应用的复制 / 全选（隔离探针实测无菜单时 `handled=False`）。候选页大小由 `menu/page_size: 5` 固定为 5 项。这是按本仓库维护者使用搜狗的习惯定制的键位，**不是**搜狗官方默认键位。

### 操作提示条 RimeHint

[`hint/RimeHint.cs`](hint/RimeHint.cs) 是一个无第三方依赖的 C# WinForms 小程序（.NET Framework 4.x 自带编译器即可编译），已编译为 [`hint/bin/RimeHint.exe`](hint/bin/RimeHint.exe)：

- **展开**：候选窗（WeaselPanel）出现时贴在其下方，内容为 `Tab / Shift+Tab 移动高亮 · 空格 确认 · Ctrl+C 下一页 · Ctrl+A 上一页`，右侧有「收起」「隐藏」按钮。候选窗移动时跟随；超出屏幕时自动夹回工作区；候选窗上方空间不够则显示在候选窗上方。
- **收起**：缩成一条只写「操作提示」的小条，带「展开」「隐藏」按钮。
- **隐藏**：候选时不再显示提示条；可以从托盘图标左键单击、托盘右键菜单、设置窗口或 API 重新打开。
- **预览**：没有候选窗时用托盘「显示操作提示」或 `hint.ps1 -Action show` 会在屏幕右下角预览约 2.5 秒。
- **不抢焦点**：窗口带 `WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW`，点击按钮不会夺走编辑器的前台焦点。
- **状态持久化**：`state.txt`（`expanded` / `collapsed` / `hidden`）和 `mode_indicator.txt`（`on` / `off`）保存在 **exe 同目录**（安装版即 `%LOCALAPPDATA%\RimeHint\`）；这两个文件属于运行期状态，不提交到仓库。
- **托盘菜单**（右键图标）：显示操作提示（输入时固定显示）、收起为小条、隐藏提示条、提示条设置…、显示中 / 英输入模式指示（复选）、开机自动启动（复选）、退出。左键单击 = 展开并短暂预览。

### 中 / 英模式徽标（不靠猜）

**模式来源**：librime 的 `ascii_composer` 处理按键后，Lua 观测器 [`config/lua/rime_mode.lua`](config/lua/rime_mode.lua)（schema 中注册为 `lua_processor@*rime_mode`，位于 `engine/processors` 的 `ascii_composer` 之后）读取 `env.engine.context:get_option("ascii_mode")`，把 `zh` / `en` 写入 Rime 用户目录的 `ime_mode.txt`（默认 `%APPDATA%\Rime\ime_mode.txt`）。它只观测，不修改 Rime 状态；返回值 `2 (kNoop)` 让按键继续传给后续处理器。

RimeHint 每约 80ms（每 4 个 20ms tick）读这个小文件并刷新徽标：

- **中文**：浅蓝底圆角小徽标（50×36 物理像素，150% DPI），深蓝字「中」；
- **英文**：浅橙底圆角小徽标，橙色字「英」；
- 位置：候选窗可见时贴在候选窗**右侧**（与候选窗顶端对齐）；否则显示在当前活动窗口**右下角**（在屏幕工作区内钳制）；没有合格前景窗口时在屏幕右下角。
- 不需要先打一个字才知道当前中/英：Shift 松开、Rime 切换 `ascii_mode` 后，徽标在下一个轮询（约 0.1 秒内）变色。实测在记事本中：中文组字 `ceshi` 时是蓝「中」；按左 Shift 立即提交「测试」并变成橙「英」；直出 `ok` 仍是橙「英」；再按右 Shift 变回蓝「中」，随后 `nihao` 出候选窗，徽标移到候选窗右侧。
- 隐藏提示条不影响徽标；在设置里取消「显示中 / 英输入模式指示」或执行 `hint.ps1 -Action mode-off` 才会关闭徽标。设置窗口打开期间徽标暂时隐藏。

### 设置与 API

**设置窗口**（三选一 + 两复选）：

1. 托盘右键 →「提示条设置…」；
2. 或执行 `powershell -ExecutionPolicy Bypass -File .\scripts\hint.ps1 -Action settings`；
3. 或向命名管道发送 `settings`。

选项：提示条「展开显示 / 收起为小条 / 隐藏」；是否显示中 / 英模式指示；是否开机自动启动 RimeHint（读取 `HKCU\Software\Microsoft\Windows\CurrentVersion\Run` 的值 `RimeHint`）。

**命名管道控制 API**：`\\.\pipe\RimeHint_Control`，UTF-8 文本，一问一答，每条连接发送一行命令后读回一行响应。示例（PowerShell）：

```powershell
$pipe = [System.IO.Pipes.NamedPipeClientStream]::new('.', 'RimeHint_Control', [System.IO.Pipes.PipeDirection]::InOut)
$pipe.Connect(2000)
$w = [System.IO.StreamWriter]::new($pipe, [System.Text.UTF8Encoding]::new($false), 1024, $true); $w.AutoFlush = $true
$r = [System.IO.StreamReader]::new($pipe, [System.Text.Encoding]::UTF8, $false, 1024, $true)
$w.WriteLine('hide'); $r.ReadLine(); $pipe.Dispose()
```

| 命令 | 响应 | 作用 |
|---|---|---|
| `status` / `state` | `state=<expanded\|collapsed\|hidden>; mode=zh\|en; mode_indicator=on\|off; mode_source=rime\|missing` | 查询提示条状态、真实输入模式与模式源文件是否可用 |
| `show` / `expand` / `open` | `ok expanded` | 显示并展开提示条（无候选窗时右下角预览 2.5 秒） |
| `collapse` | `ok collapsed` | 收起为「操作提示」小条 |
| `hide` / `close` | `ok hidden` | 隐藏提示条（徽标继续按设置显示） |
| `toggle` | `ok expanded` 或 `ok hidden` | 在展开与隐藏之间切换 |
| `mode on` / `mode-on` | `ok mode_indicator=on` | 打开中 / 英模式指示并写入 `mode_indicator.txt` |
| `mode off` / `mode-off` | `ok mode_indicator=off` | 关闭中 / 英模式指示并写入 `mode_indicator.txt` |
| `settings` / `config` | `ok settings` | 打开设置窗口 |
| `exit` / `quit` | `ok exit` | 退出 RimeHint（安装器会停止旧实例再替换 exe） |
| 其他 | `err unknown command: ...` | 未知命令 |

**PowerShell 封装** [`scripts/hint.ps1`](scripts/hint.ps1)：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\hint.ps1 -Action status
powershell -ExecutionPolicy Bypass -File .\scripts\hint.ps1 -Action hide
powershell -ExecutionPolicy Bypass -File .\scripts\hint.ps1 -Action mode-on
powershell -ExecutionPolicy Bypass -File .\scripts\hint.ps1 -Action settings
powershell -ExecutionPolicy Bypass -File .\scripts\hint.ps1 -Action autostart-status
```

可用 `-Action`：`status`、`show`、`expand`、`collapse`、`hide`、`toggle`、`mode-on`、`mode-off`、`settings`、`exit`、`start`、`restart`、`autostart-on`、`autostart-off`、`autostart-status`；`-Exe` 可指定 exe 路径（默认先找 `%LOCALAPPDATA%\RimeHint\RimeHint.exe`，再找仓库 `hint\bin\RimeHint.exe`）。`start` 会等待管道就绪；`restart` 先请求旧实例退出，超时再强制结束。

> 管道只在本机可连，控制范围仅限于提示条的显示/设置状态，不是远程或跨用户服务。

## 实测结果

同一套 76 条自建用例（常用 24 / 精确拼音 20 / 新词 13 / 模糊音 12 / 长词句 7），全部在隔离副本里通过 `rime.dll` C API 确定性地驱动（每条重置状态、禁用中文标点，翻页上限 5 页）：

| 运行 | 说明 | Top1 | 首屏 | MRR |
|---|---|---|---|---|
| baseline | 原配置（朙月·简体） | 62/76 (81.58%) | 62/76 (81.58%) | 0.8158 |
| cand2-ice | 只换雾凇拼音 | 64/76 (84.21%) | 64/76 (84.21%) | 0.8421 |
| cand3-ice-fuzzy | 雾凇 + 4 条原始模糊音 | 74/76 (97.37%) | 76/76 (100%) | 0.9868 |
| **cand4-ice-fuzzy2（已晋级）** | 排除 `yin/ying` 的限定版 4 条模糊音 | **75/76 (98.68%)** | **76/76 (100%)** | **0.9934** |

- 换词库解决了 `damoxing → 大模型`、`zhinengti → 智能体` 等新词丢失。
- 模糊音解决了 `zongwen → 中文`、`jingtian → 今天`、`xingming → 姓名` 等前后鼻音、平翘舌误敲。
- 唯一没拿 top1 的用例：`zishi → 知识` 首屏排第 2（第 1 是「只是」）。全拼 `zishi` 本身也是「知识」的有效拼音，这是词频排序结果，没有为了单条用例硬改词频；「知识」仍在首屏。
- 迭代中的失败变体（`cand4A/cand4B`，规则漏写 `$1` 导致不派生）也留档在 [`bench/results/`](bench/results/)，没有晋级。

> **边界**：76 条是手写小样本，用于同集前后对比与回归；其中模糊音只有 12 条、新词 13 条，**没有独立 hold-out 集**。分数不代表「任何场景 98.68%」。详见 [docs/REPORT.md](docs/REPORT.md)。

## 安装

### 前提

- Windows 10 / 11，已安装**小狼毫 Weasel 0.18.0**（本次实测版本：Weasel 0.18.0 / librime 1.18.0；其他版本未验证）。
- Windows 自带的 PowerShell 5.1 与 .NET Framework 4.x 即可（Win10/11 内置；RimeHint 已附编译好的 exe，**不需要** Visual Studio 或 SDK）。不需要 Python（Python 只用于复测评测器）。
- 默认安装需要访问 GitHub 下载固定版本的 rime-ice（约 17MB，脚本会校验 SHA-256）；访问不畅时可用 `-Archive` 指定本地已下载的包。
- **安装器只面向全新/未改过的原版 Rime 用户目录**；如果你已有大量个人补丁或自定义，请先阅读第 3 步备份说明并做好手动合并。

### 一键安装

```powershell
git clone https://github.com/MarissaHeloise/deepseek-weasel-rime.git
cd deepseek-weasel-rime

# 1) 先预览：不改任何文件
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -PlanOnly

# 2) 正式安装
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1
```

安装器会做这些事：

1. 自动定位小狼毫安装目录（要求含 `WeaselDeployer.exe` 与 `rime.dll`）。
2. 下载**固定 commit** 的雾凇拼音包并校验 SHA-256（不追上游最新版，避免今天装的和实测的不是同一份）：
   - commit `1b6b7d8f02889df9a7fb17e6597bcb4b3835c8f9`
   - zip SHA-256 `c06d86bb818d9f47f4697f24165586c8d79970daf2dc9c38f817c603e07df652`
3. 把现有 Rime 用户目录（默认 `%APPDATA%\Rime`）备份到 `%APPDATA%\Rime-Backups\rime-user-backup-<时间戳>.zip`，**跳过被进程占用的 `*.userdb` 和 `sync`**。
4. 复制雾凇拼音的词典/配套文件（`cn_dicts`、`en_dicts`、`opencc`、`lua`、`melt_eng.*`、`radical_pinyin.*` 等），再覆盖本仓库的 `config/default.custom.yaml`、`config/rime_ice.schema.yaml`、`config/rime_ice.custom.yaml`，并复制 `config/lua/rime_mode.lua` 到 `lua\rime_mode.lua`。不改 `weasel.custom.yaml`。
5. 调用 `WeaselDeployer.exe /deploy` 重新部署，并检查编译产物、默认方案、模糊音、左右 `Shift`、四条候选键位和 `lua_processor@*rime_mode` 是否真的落到 `build/`。
6. 安装 RimeHint 操作提示条：若已有 `RimeHint.exe` 在运行先结束旧进程（释放 exe 文件占用），再复制到 `%LOCALAPPDATA%\RimeHint\RimeHint.exe`（**保留已有的 `state.txt` 与 `mode_indicator.txt`**）；写入开机启动项 `HKCU\Software\Microsoft\Windows\CurrentVersion\Run` 的值 `RimeHint`；启动安装版并等待命名管道 `RimeHint_Control` 响应 `status`。

> **注意**：安装会覆盖你的 `default.custom.yaml`、`rime_ice.schema.yaml`、`rime_ice.custom.yaml` 与 `lua\rime_mode.lua`（原文件已在第 3 步备份）。如果你自定义过 `schema_list`、键位或其它补丁，安装后请对照备份手动合并。`default.custom.yaml` 中本仓库保留了 `rime_ice` 与朙月的六个旧方案；其他额外方案需自行加回。第 3 步备份**不包含** `*.userdb` / `sync`（用户词频与同步快照），安装也不会动它们；RimeHint 的提示条/模式状态同样不进入备份包。

常用参数：

| 参数 | 作用 |
|---|---|
| `-PlanOnly` | 只打印计划，不改文件 |
| `-Archive <zip>` | 用本地下载好的 rime-ice zip（仍需匹配固定 commit 的 SHA-256） |
| `-SourceDir <dir>` | 用已解压的上游 rime-ice 目录（应为本仓库锁定的版本） |
| `-WeaselDir <dir>` | 手动指定小狼毫安装目录 |
| `-RimeUserDir <dir>` | 手动指定 Rime 用户目录（默认 `%APPDATA%\Rime`） |
| `-BackupDir <dir>` | 手动指定备份目录（默认 `%APPDATA%\Rime-Backups`） |
| `-HintDir <dir>` | RimeHint 安装目录（默认 `%LOCALAPPDATA%\RimeHint`） |
| `-NoHint` | 不安装/不更新 RimeHint |
| `-NoHintAutostart` | 安装 RimeHint，但不写开机启动项 |
| `-SkipHintRun` | 安装 RimeHint 文件，但不结束旧进程、不启动新进程（适合演练/排障） |
| `-SkipDeploy` | 只复制 Rime 用户文件；**不运行 WeaselDeployer、不做线上校验、也不安装 RimeHint**（适合演练/排障） |

如果默认安装卡在下载，可先在浏览器下载这个固定版本的 zip 再安装：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -Archive .\rime-ice-1b6b7d8f02889df9a7fb17e6597bcb4b3835c8f9.zip
```

> **实测记录**：
> - 2026-12-26：`-PlanOnly`、临时目录 `-SkipDeploy` 安装（默认下载路径与固定 SHA-256 校验、`-SourceDir` 离线路径）、备份压缩包成员（确认跳过 `*.userdb`）、回滚解压、隔离副本基准复测（75/76）均已跑通。当天线上部署是在封装脚本之前用同一组文件手工完成的。
> - 2026-12-27：对新增键位、Lua 模式观测器与 RimeHint 重新做完整安装验证。首次真实安装被校验拦下（复制上游 `default.yaml` 后 `Shift_R: noop` 覆盖了期望值）；修正为同时设定 `Shift_L` 与 `Shift_R` 的 `commit_text` 后重跑通过：生成备份 `rime-user-backup-20261227-004623.zip`，部署退出码 0（5.1 s），校验通过（模糊音 / 四条键位 / `lua_processor@*rime_mode`），RimeHint 安装到 `%LOCALAPPDATA%\RimeHint`、开机启动项写入、管道就绪；随后在真实记事本中对安装版完成了中文组字、Shift 提交并切英、英文直出、再回中文的实测（见 [docs/REPORT.md](docs/REPORT.md) 第九节）。
> - **未在另一台干净机器上独立验收**；首次使用仍建议先看 `-PlanOnly` 输出。

## 回滚

每次 `install.ps1` 都会生成备份；用 `rollback.ps1` 恢复（自动定位 Weasel 并重新部署）：

```powershell
# 备份文件名以实际生成的为准
powershell -ExecutionPolicy Bypass -File .\scripts\rollback.ps1 `
  -BackupZip "$env:APPDATA\Rime-Backups\rime-user-backup-20261227-004623.zip"
```

- `rollback.ps1` 会把备份解压覆盖回 `%APPDATA%\Rime`，然后运行 `WeaselDeployer.exe /deploy`；`-SkipDeploy` 只解压不部署。
- 备份只包含安装前的用户配置文件（以及原有的 rime-ice 文件，如果有）；备份会原样恢复你的 `default.custom.yaml`。
- 安装新增的 `cn_dicts/`、`en_dicts/`、`opencc/`、`lua/`、`rime_ice*` 等文件**不会**被自动删除——恢复旧 `default.custom.yaml` 后它们不再被引用，不影响旧方案；如需彻底清理可手动删除。
- 若回滚后界面仍显示新方案，退出当前组字状态，重启托盘里的「小狼毫算法服务」（或注销/重新登录）。
- **RimeHint 是独立小工具，`rollback.ps1` 不会卸载它，也不会关掉开机启动项**。不再需要时请手动执行：

  ```powershell
  powershell -ExecutionPolicy Bypass -File .\scripts\hint.ps1 -Action autostart-off
  powershell -ExecutionPolicy Bypass -File .\scripts\hint.ps1 -Action exit
  # 确认 RimeHint 进程已退出后，再手动删除 %LOCALAPPDATA%\RimeHint 目录
  ```

  `%APPDATA%\Rime\ime_mode.txt` 只是模式状态小文件，可随手删除；回滚后旧方案不加载 `rime_mode.lua`，该文件不会再更新。

## 复测 / 评测器

需要 Python 3.10+（只用标准库；在 Windows 上通过 `ctypes` 加载本机 Weasel 的 `rime.dll`，不会写入你的线上用户目录）。先做一个隔离副本（跳过被 `WeaselServer` 占用的 `*.userdb` 和 `sync`）：

```powershell
cd deepseek-weasel-rime
python -c "import shutil,os; shutil.copytree(os.path.expandvars(r'%APPDATA%\Rime'), r'env\live-copy', ignore=shutil.ignore_patterns('*.userdb','sync','LOCK'), dirs_exist_ok=True)"

# 评测晋级后的方案（应得 75/76）
python scripts\bench.py --user-dir env\live-copy --schema rime_ice --label my-rime-ice

# 评测旧方案（把 <旧配置副本> 换成回滚后的用户目录副本，或隔离的旧配置）
python scripts\bench.py --user-dir <旧配置副本> --schema luna_pinyin_simp --label my-baseline
```

- 默认读取 [`bench/cases.json`](bench/cases.json)，结果写到 `bench/results/<label>.json`，librime 日志写到 `logs/<label>/`（`env/`、`logs/` 已 `.gitignore`）。
- `scripts\bench.py --help` 可看 `--pages`（默认 5 页）、`--only`、`--out` 等参数。
- 想复核 Shift 行为可以用探针直接跑按键脚本：

```powershell
python scripts\rime_probe.py --user-dir env\live-copy --schema rime_ice --script "nihao{shift}hello{space}world"
```

- `rime.dll` 默认自动定位（环境变量 `RIME_DIR` → 注册表 `Software\Rime\Weasel\InstallDir` → `I:\Rime\weasel-0.18.0` → Program Files 下的 `Rime\weasel-*`）；找不到时用 `--rime-dir "D:\path\to\weasel"` 指定。
- 隔离探针里，`rime_mode.lua` 写出的 `ime_mode.txt` 位于你传入的 `--user-dir` 内，不会碰线上的 `%APPDATA%\Rime\ime_mode.txt`。
- 想复核新增候选键位（Tab / Shift+Tab / Ctrl+C / Ctrl+A）可看 [docs/METHOD.md](docs/METHOD.md) 里的探针断言；`scripts/gui_smoke.ps1` 只覆盖 12-26 的候选与 Shift 基本流程，不驱动 RimeHint 的鼠标点击。

### 仓库结构

```
deepseek-weasel-rime/
├─ README.md
├─ LICENSE                     # GPL-3.0
├─ THIRD_PARTY_NOTICES.md
├─ config/
│  ├─ default.custom.yaml      # schema_list 首项 rime_ice + 左右 Shift: commit_text
│  ├─ rime_ice.schema.yaml     # 雾凇拼音 schema：4 条模糊音 + lua_processor@*rime_mode
│  ├─ rime_ice.custom.yaml     # 搜狗式键位：5 个一页、Tab/Shift+Tab、Ctrl+C/A
│  └─ lua/rime_mode.lua        # 只读观测器：真实 ascii_mode → ime_mode.txt
├─ hint/
│  ├─ RimeHint.cs              # 操作提示条 + 中/英徽标 + 设置 + 命名管道 API（C# 5）
│  ├─ build.ps1                # 用系统自带 csc.exe 重新编译（可选）
│  └─ bin/RimeHint.exe         # 编译产物（安装器会复制到 %LOCALAPPDATA%\RimeHint）
├─ scripts/
│  ├─ install.ps1              # 下载校验 → 备份 → 复制 → 部署校验 → 安装 RimeHint
│  ├─ rollback.ps1             # 恢复备份并重新部署
│  ├─ hint.ps1                 # RimeHint 命令/API 封装 + 开机启动项管理
│  ├─ bench.py                 # 76 条用例评测器
│  ├─ rime_probe.py            # rime.dll ctypes 探针 / 按键脚本
│  └─ gui_smoke.ps1            # 真实记事本 GUI 冒烟（会抢占前台）
├─ bench/
│  ├─ cases.json               # 76 条用例
│  └─ results/                 # baseline / 各候选的 JSON 结果
└─ docs/
   ├─ REPORT.md                # 完整实测报告
   ├─ METHOD.md                # 「评测—快照—晋级」方法（鱼的可测场景，含 12-27 行为断言）
   ├─ smoke-output.txt         # GUI 冒烟最终落盘文本
   └─ screenshots/             # 10 张实机截图
```

## 这套改动是怎么选出来的

本次没有引入 ODR（open-dream-rsi）之类的重型自进化框架，只做了一套轻量的 **评测 → 快照 → 晋级** 流程，并把它当成「鱼」的第一个真实可测场景：

1. 冻结基线（原配置 62/76）与 76 条用例；行为类断言（Shift）与候选分数分开记。
2. 每个假设一个隔离候选：只改 Shift → 只换词库 → 只加模糊音 → 修正副作用；每轮只动一个变量。
3. 通过晋级闸门（整体 top1 严格提升、首屏不降、守卫分类不回归、副作用有记录、行为断言通过、备份可解压）才允许动线上。
4. 部署后用 `WeaselDeployer /deploy` 官方入口，不杀 `WeaselServer`、不重启宿主；再在真实记事本里冒烟和截图。
5. 失败变体与残留副作用都留档；写回滚脚本与复测命令。

方法全文和如何套用到鱼的其他改动（提示词/规则/技能等）见 [docs/METHOD.md](docs/METHOD.md)。

## 常见问题

**为什么不干脆用 Rust 重写一个输入法？**

这次体验问题全部出在词库、模糊音和键位策略，都在 Rime 配置层，0 行 C++/Rust 就解决了。整体重写 Weasel（C++ TSF 文本服务 + librime 拼音引擎 + 候选窗 + OpenCC + Lua + 用户词频库）周期长、风险高，对当前目标没有收益。Rust 更适合用来写外围工具（评测 CLI、词典校验、未来的自研外壳），底层继续复用 librime。你本地没有装 Rust 工具链也不影响本次升级。

**Rattle 呢？**

Rattle 是 Anthropic 开源的、类 Rust 的研究预览语言（强项是形式化验证）。截至 2026-12-26 其 README 写明不维护、不接收贡献、未做安全审计、只支持 x86-64 Linux 且无 glibc 目标；对 Windows 输入法目前无法落地，也不适合替代 Rust 做这次开发。来源：[anthropics/rattle](https://github.com/anthropics/rattle)。

**会不会改动我的外观主题？**

不会。`weasel.custom.yaml` 原样保留；只替换候选词来源与键位行为，另外加一个独立的 RimeHint 提示条和徽标浮窗（不是候选窗皮肤）。

**中 / 英徽标怎么知道现在是中文还是英文？**

它不监听键盘、也不猜键位：`rime_mode.lua` 在每次按键处理完成后读 Rime 引擎的 `ascii_mode` 选项并发布到 `ime_mode.txt`，所以显示的是 Rime 的真实状态。也正因为它附在 `rime_ice` 方案的 Lua 处理器上，切回旧的 `luna_pinyin_simp` 方案时该文件不会更新（此时 `hint.ps1 -Action status` 可能显示旧的 `mode_source`；要停用徽标可在设置里取消，或 `hint.ps1 -Action mode-off`）。

**我想在别的程序/脚本里打开或隐藏操作提示，甚至做自己的设置面板，可以吗？**

可以。RimeHint 暴露本机命名管道 `\\.\pipe\RimeHint_Control`，支持 `show`、`hide`、`collapse`、`expand`、`toggle`、`mode on|off`、`settings`、`status`、`exit`（详见[设置与 API](#设置与-api)）；`scripts\hint.ps1 -Action ...` 是现成的 PowerShell 封装。

**为什么开机自启不是 RimeHint 自己写注册表？**

设置对话框里的「开机自动启动」会读取/显示 `HKCU\...\Run\RimeHint` 的当前状态，勾选后也会尝试写入；但在本仓库维护者的受控测试会话里，由自动化启动的编译 exe 写 `HKCU\...\Run`（以及启动文件夹）都会得到 `UnauthorizedAccessException`，而 PowerShell 写入成功。因此**安装器和 `hint.ps1 -Action autostart-on/off` 是开机启动项的负责入口**；若对话框内写入被安全策略拒绝，会气泡提示你改用 `hint.ps1 -Action autostart-on`（或重跑 `install.ps1`）。真实桌面会话中一般不会遇到这个限制，但本仓库没有在另一台机器上验证对话框写注册表这条路径。

**为什么只开了 4 条模糊音？**

每加一条模糊规则都会重排候选。像 `zishi` 已经会因 `z->zh` 多出「只是/知识」竞争；`n/l`、`f/h`、`en/eng`、`an/ang` 等没有经过评测集验证，不贸然打开。想开可以复制 `cases.json`，加对应正例和守卫用例，按 [docs/METHOD.md](docs/METHOD.md) 再跑一轮。

**升级后原来的个人词频还在吗？**

旧的 `luna_pinyin.userdb` 保留在原处，但不会迁移到新方案 `rime_ice.userdb`；新方案的个人词频会从零随使用累积。如很在意旧词频可自行研究 librime 的用户词典迁移，本仓库未包含。

## 已知限制

- 只测过 Windows 11 + 小狼毫 0.18.0（librime 1.18.0）；其它版本/平台不保证。
- 76 条为手写自测集，无独立 hold-out，无大规模真实语料评测；分数只做前后对比。
- 只启用 4 条核心模糊音，未调词频表、未做整句语言模型改动。
- 安装器会覆盖 `default.custom.yaml`（已先备份）；若你定制过其它补丁，请安装后对照备份合并。
- 升级 rime-ice 上游版本需要改 `scripts/install.ps1` 里的固定 commit 与 SHA-256，并用 `bench.py` 复测后再晋级；不要直接追 main。
- 终端里首次运行 `install.ps1` 时，PowerShell 执行策略可能需要 `-ExecutionPolicy Bypass`（见上面命令）。
- RimeHint 仅支持 Windows + .NET Framework 4.x（Win10/11 自带）；未做代码签名，首次运行可能触发 SmartScreen 提示。它不是输入法本体，不注入键、不联网。
- 中 / 英徽标依赖 `rime_ice` 方案里的 Lua 观测器，仅在启用 `rime_ice` 时更新；切到旧方案不会同步。提示条位置按 Weasel 0.18.0 的候选窗类名 `WeaselPanel` 与当前屏幕工作区计算，只在单显示器 150% DPI 下实测，多屏混合 DPI / 其它候选窗风格未验证。
- `setup` 设置对话框与 RimeHint 的交互（展开/收起/隐藏、模式开关、退出重开）已实测；托盘右键菜单项与自启勾选写注册表两条路径是代码级支持/部分验证，未逐项做鼠标点击验收。

## 许可证与致谢

- 本仓库以 **GPL-3.0** 发布（`LICENSE`）。修改版 schema 来自 GPL-3.0-only 的雾凇拼音，须沿用 GPL-3.0。
- [rime/weasel](https://github.com/rime/weasel)（小狼毫，GPL-3.0）、[rime/librime](https://github.com/rime/librime)（GPL-3.0）、[iDvel/rime-ice](https://github.com/iDvel/rime-ice)（雾凇拼音，GPL-3.0）及 [Rime 输入法项目](https://rime.im/) 的各位作者。详细版权与固定版本信息见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
- 名字与描述里的 “DeepSeek”“小狼毫”“Rime”“雾凇拼音” 仅用于说明修改来源与所基于的项目；本仓库不代表 DeepSeek 官方，也不代表上述上游作者背书。
- 维护者：[@MarissaHeloise](https://github.com/MarissaHeloise)。欢迎 issue / PR，但请注意这是个人维护的配置包，上游引擎问题请反馈给对应项目。
