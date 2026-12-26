# DEEPSEEK 修改的小狼毫 RIME 输入法

> **非官方第三方修改**：本仓库是 **DeepSeek 于 2026-12-26 协助修改、2026-12-27 继续迭代并实测**的 Weasel（小狼毫）Rime 配置升级包 + 轻量 Windows 操作提示助手（RimeHint）。名字里的 “DeepSeek” 只说明修改来源；本仓库**不是** DeepSeek 官方产品，与 DeepSeek 官方无关。Weasel、librime、雾凇拼音（rime-ice）版权归各自作者所有，本仓库按 **GPL-3.0** 开源。

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)
![Platform: Windows](https://img.shields.io/badge/Platform-Windows%2010%2F11-lightgrey)
![Weasel: 0.18.0](https://img.shields.io/badge/Tested%20with-Weasel%200.18.0-green)

一句话：**在小狼毫 0.18.0 上，用雾凇拼音替换朙月拼音，开启 4 条核心模糊音；左右 Shift 改成「组字中按一下，把已敲的字母原样上屏（`shita` → `shita`，不选中文候选）并切到英文保持」；再加上搜狗式候选键位、可收起/隐藏/API 控制的按键提示条，以及默认开启的用户词频学习与可导出的个人词库。** 在 76 条自建输入评测里，首候选命中从 **81.58% → 98.68%**，首屏命中从 **81.58% → 100%**。

### 2026-12-27 最新：Shift 原样上屏已敲字母、彻底无浮动徽标/状态通知/空闲浮层、用户词典管理

| 中文组字 `shita`：候选第一是「是他」；仅候选窗下方的操作提示条 | 按 Shift：正文原样落 `shita` 并切英文；提示条与任何浮层都不显示 | 保存并空闲：无中/英图标、无提示、不遮挡文字 |
|---|---|---|
| ![中文组字 shita 候选与提示条，无中英浮标](docs/screenshots/gui-15-no-badge-zh-candidates.png) | ![按 Shift 后原样上屏 shita，无任何浮层](docs/screenshots/gui-16-no-badge-after-shift-raw-shita.png) | ![保存后空闲，无浮层](docs/screenshots/gui-17-idle-no-overlay.png) |

**最新行为（按 2026-12-27 的实际使用反馈收敛）**：

- **没有任何中 / 英浮动徽标**：任务栏输入法图标本身已标中/英，所以 RimeHint 已把上一版的可选模式徽标连同设置项、`mode-on/off` API 一起彻底删除，不是仅默认关闭。旧截图 `gui-08`/`gui-09`/`gui-10` 和 `gui-11…14` 里的蓝「中」/橙「英」小徽标只是历史记录，**不再出现在当前版本**。
- **小狼毫自带的“中/英”切换通知也关闭了**：`config/weasel.custom.yaml` 写入 `show_notifications: false`，并在部署后核对 `build/weasel.yaml`。以前没有输入框时按 Shift 仍会弹出一个白色方块「中」/「英」图标；现在空闲切中/英不再出现任何状态图标。注意这是对 `weasel.custom.yaml` 的显式补丁（原文件会进入安装备份），不会再原样保留。
- **无输入时零浮层**：删除了右下角“预览 2.5 秒”和托盘气泡；操作提示条只在 **编辑器里有焦点且真正的候选窗（宽 ≥180、高 ≥70 的可见 `WeaselPanel`）出现** 时贴到候选窗下方。小狼毫原生只显示状态图标时也是 `WeaselPanel`，但只有 43–64px 见方；RimeHint 现在明确排除这种 icon-only 小窗，绝不再把提示条挂到它旁边。按空格/选词/按 Shift 上屏或取消组字后立即隐藏；读文章、看网页、空闲桌面不会看到 RimeHint 的任何图标、气泡或提示。只读的 Lua 状态文件不再驱动任何 UI。
- **右键托盘图标**仍可打开设置、展开/收起/隐藏提示、切换开机自启或退出；它是“需要配置/重新打开”时的入口，不会自行弹窗或显示预览。
- **用户习惯学习与词库配置**：`rime_ice` 自动学习选字词频/自造词（`rime_ice.userdb`）；[`scripts/userdict.ps1`](scripts/userdict.ps1) 提供状态、导出、备份、合并导入、开关学习和整库快照（见[用户词典与输入习惯](#用户词典与输入习惯)）。
- 右 Shift 与左 Shift 相同：组字 `shita` 或 `zhongguo` 时按任意 Shift → 原样上屏已敲字母并切英文，继续打 `hello world` 直出。

### 2026-12-26 首版实测截图（候选与 Shift）

| 输入 `nihao` | （历史行为）组字中按左 Shift：先提交「你好」——现已被 `commit_code` 取代 | 接着打英文：`hello world hello` 直出并保持 |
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
| 左右 Shift（2026-12-27 起） | 左 Shift `inline_ascii`：组字中是临时英文，上屏后弹回中文；右 Shift 是 `commit_text` | 左右 Shift 都是 `commit_code`：组字中把已敲字母**原样上屏**（`shita` → `shita`，不选中文、不加空格）并切英文且保持；空闲时按一下切中/英 |
| 候选键位（2026-12-27 起） | 数字键选词、`- / =` 或 `, / .` 翻页，`Tab` 用作拼音辅助输入 | 5 个候选一页；`Tab` 高亮下一项、`Shift+Tab` 上一项、`空格` 确认当前高亮；`Ctrl+C` 下一页、`Ctrl+A` 上一页（只在候选菜单打开时生效） |
| 操作提示条（2026-12-27 起） | 无 | 轻量 `.NET` 小工具 `RimeHint.exe`：候选窗下方按键说明，可收起为「操作提示」小条、可隐藏、托盘/设置/API 可重新打开或指定状态；**不改 Weasel 源码** |
| 中 / 英指示 | 看任务栏输入法图标或候选窗 | **不加任何浮动徽标**：Windows 任务栏输入法图标本身已有中/英标注；RimeHint 不显示额外图标/窗口角落徽标/空闲预览 |
| 输入习惯与词库（2026-12-27 起） | 朙月拼音个人词频存在旧的 `luna_pinyin.userdb` | 雾凇方案默认开启 `translator/enable_user_dict: true`，选字/词频记入 `rime_ice.userdb`；新增 [`scripts/userdict.ps1`](scripts/userdict.ps1) 管理状态、导出 TSV、备份、合并导入、开关学习 |

覆盖三个 Rime 用户配置文件（[`config/default.custom.yaml`](config/default.custom.yaml)、[`config/rime_ice.schema.yaml`](config/rime_ice.schema.yaml)、[`config/rime_ice.custom.yaml`](config/rime_ice.custom.yaml)）与一个只读观测器 [`config/lua/rime_mode.lua`](config/lua/rime_mode.lua)，并复制雾凇拼音的词典和配套文件；另外安装独立的 [`hint/bin/RimeHint.exe`](hint/bin/RimeHint.exe)。**没有改 Weasel / librime 的源码，也没有改 `weasel.custom.yaml`（外观保持原样）。**

### 关于 Shift 的准确说明

- 旧版**空闲时**按 Shift 本来就能切英文；真正的痛点是：**正在打拼音（组字）时按左 Shift**，librime 的 `inline_ascii` 会把你带进“临时英文”，这时打 `hello world` 空格上屏，下一句又弹回中文。
- 现在 `default.custom.yaml` **同时把左、右 Shift 设为 `commit_code`**（雾凇上游的 `default.yaml` 把 `Shift_R` 默认设为 `noop`）：正在组字时按任意一个 Shift，会把已敲的拼音**原样提交为字母**（如 `shita` → `shita`，或 `nihao` → `nihao`；不选中文候选、不加空格），同时切到英文并**跨词保持**，直到再按一下 Shift 切回中文；空闲时按 Shift 就是单纯切中/英。
- 这个行为是 2026-12-27 根据反馈从早先的 `commit_text`（先提交中文候选，如 `shita` → 「是他」）改过来的：`commit_text` 不符合「按 Shift 后全部默认输入字母」的预期，所以换成 librime 原生 `commit_code`；旧截图 `gui-02` 等保留为历史。
- 长按 Shift ≥ 500ms 不会切换（librime 只把 500ms 内的短按算作切换）；这是引擎自带行为，实测 650ms 长按不误触。

## 2026-12-27 体验升级：搜狗式键位、只在输入时出现的操作提示条、用户词典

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

- **显示闸门（唯一）**：仅当小狼毫**真正的候选窗**可见（可见 `WeaselPanel`，且窗口矩形宽 ≥180、高 ≥70；排除 43–64px 的 icon-only 状态图标通知窗）**并且** 存在可编辑输入焦点时显示。RimeHint 通过 `GetGUIThreadInfo` 检查前台线程的 caret/focus，遇到 Electron/Chromium（如 DSH、VS Code）、Firefox、Office、终端、记事本、Java/Qt 等自绘光标宿主再用窗口类白名单兜底；单纯的“窗口在前台”不足以显示。
- **展开**：候选窗出现时贴在其下方 6px，内容为 `Tab / Shift+Tab 移动高亮 · 空格 确认 · Ctrl+C 下一页 · Ctrl+A 上一页`，右侧有「收起」「隐藏」按钮。候选窗移动时跟随；超出屏幕时自动夹回工作区；下方放不下则显示在候选窗上方。
- **收起**：缩成一条只写「操作提示」的小条，带「展开」「隐藏」按钮；同样只在输入时出现。
- **隐藏**：候选时不再显示提示条；可以从托盘图标左键单击、托盘右键菜单、设置窗口或 API 重新打开。
- **没有空闲预览、没有气泡、没有中/英浮标**：`show`/`expand`/`toggle` 只改状态，绝不会在没有候选窗时把提示条或预览弹到屏幕上；`hint.ps1 -Action show` 之后若你不在输入，`status` 仍返回 `hint_visible=off`。设置说明明确写着“只在正在输入（候选窗出现）时显示；无输入时不显示任何浮层”。
- **不抢焦点**：窗口带 `WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW`，点击按钮不会夺走编辑器的前台焦点。
- **状态持久化**：`state.txt`（`expanded` / `collapsed` / `hidden`）保存在 **exe 同目录**（安装版即 `%LOCALAPPDATA%\RimeHint\`）；属运行期状态，不提交到仓库。旧版的 `mode_indicator.txt` 已废除，安装/启动时会删除。
- **托盘菜单**（右键图标）：显示操作提示（仅在输入时显示）、收起为小条（输入时显示）、隐藏提示条、提示条设置…、开机自动启动（复选）、退出。左键单击只展开状态，不预览、不弹气泡。

### 关于模式状态文件（不再驱动任何 UI）

[`config/lua/rime_mode.lua`](config/lua/rime_mode.lua) 仍保留为**只读状态观测器**：librime 的 `ascii_composer` 处理按键后，Lua 读取引擎真实 `ascii_mode` 并写入 `%APPDATA%\Rime\ime_mode.txt`（`zh`/`en`），供排障查询 `status` 里的 `mode=` 与 `mode_source=`。RimeHint **不会**据此创建任何窗口/徽标/提示；模式显示请直接看 Windows 任务栏输入法图标或候选窗。

### 设置与 API

**设置窗口**（提示条状态三选一 + 开机自启复选；没有中/英徽标选项）：

1. 托盘右键 →「提示条设置…」；
2. 或执行 `powershell -ExecutionPolicy Bypass -File .\scripts\hint.ps1 -Action settings`；
3. 或向命名管道发送 `settings`。

选项：提示条「展开显示 / 收起为小条 / 隐藏」；是否开机自动启动 RimeHint（读取 `HKCU\Software\Microsoft\Windows\CurrentVersion\Run` 的值 `RimeHint`）。窗口内注明“只在正在输入（候选窗出现）时显示；无输入时不显示任何浮层”。最新界面见 [`gui-18-settings-no-mode-toggle.png`](docs/screenshots/gui-18-settings-no-mode-toggle.png)。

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
| `status` / `state` | `state=<expanded\|collapsed\|hidden>; mode=zh\|en; mode_source=rime\|missing; hint_visible=on\|off; badge=removed` | 查询保存的提示条状态、引擎真实模式源、提示条**此刻**是否真的可见、以及浮动徽标已移除 |
| `show` / `expand` / `open` | `ok expanded (visible only while typing)` | 保存为展开状态；只有正在输入（候选窗打开）时才显示，空闲不预览、不弹窗 |
| `collapse` | `ok collapsed (visible only while typing)` | 保存为「操作提示」小条状态；同样仅在输入时出现 |
| `hide` / `close` | `ok hidden` | 保存为隐藏状态（候选时也不显示），直到通过托盘/设置/API 重新设为显示 |
| `toggle` | `ok expanded` 或 `ok hidden` | 在展开与隐藏之间切换；不预览 |
| `mode on` / `mode-on` / `mode off` | `err floating mode badge has been removed` | 旧模式浮标 API 已彻底移除（不再是合法开关） |
| `settings` / `config` | `ok settings` | 打开设置窗口 |
| `exit` / `quit` | `ok exit` | 退出 RimeHint（安装器会停止旧实例再替换 exe） |
| 其他 | `err unknown command: ...` | 未知命令 |

**PowerShell 封装** [`scripts/hint.ps1`](scripts/hint.ps1)：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\hint.ps1 -Action status
powershell -ExecutionPolicy Bypass -File .\scripts\hint.ps1 -Action hide
powershell -ExecutionPolicy Bypass -File .\scripts\hint.ps1 -Action show
powershell -ExecutionPolicy Bypass -File .\scripts\hint.ps1 -Action settings
powershell -ExecutionPolicy Bypass -File .\scripts\hint.ps1 -Action autostart-status
```

可用 `-Action`：`status`、`show`、`expand`、`collapse`、`hide`、`toggle`、`settings`、`exit`、`start`、`restart`、`autostart-on`、`autostart-off`、`autostart-status`；`-Exe` 可指定 exe 路径（默认先找 `%LOCALAPPDATA%\RimeHint\RimeHint.exe`，再找仓库 `hint\bin\RimeHint.exe`）。`start` 会等待管道就绪；`restart` 先请求旧实例退出，超时再强制结束。`mode-on`/`mode-off` 已从合法动作中移除。

> 管道只在本机可连，控制范围仅限于提示条的显示/设置状态，不是远程或跨用户服务。

### 用户词典与输入习惯

Rime 的用户词典**默认随使用自动学习**，不需要额外开启：

- 雾凇拼音主翻译器使用词典 `rime_ice`，并已显式写入 `translator/enable_user_dict: true`；你选过的字、词和频次记在 `%APPDATA%\Rime\rime_ice.userdb\`（LevelDB 目录，**不要手工编辑**）。`melt_eng` 英文输入与拆字反查不写用户词典。
- 2026-12-27 凌晨实测时 `rime_ice.userdb` 里已有 **250 条、累计提交 524 次**（且随输入持续增长）；前 10 高频是：的 43 次、我 31、是 14、你 12、和 10、输入法 8、吗 7、可以 7、输入 6、呢 5。旧的 `luna_pinyin.userdb` 保留但不迁移，旧方案仍然可用但不会共享新词频。
- 注意：候选排序由 词库词频 + 用户词频 共同决定；`userdict.ps1 -Action learning-off` 可随时停止记录新词频（不影响词库本身），`learning-on` 再打开。

新增 [`scripts/userdict.ps1`](scripts/userdict.ps1)，包装小狼毫 0.18.0 自带的 `WeaselDeployer.exe /dict` 并在前后做状态检查/备份/统计：

```powershell
cd deepseek-weasel-rime

# 只读查看：学习开关、userdb 大小与写入时间、sync 快照条目/累计次数、最近备份
powershell -ExecutionPolicy Bypass -File .\scripts\userdict.ps1 -Action status

# 看有哪些词典；导出当前词典为可读 TSV（「词<TAB>拼音<TAB>次数」）
powershell -ExecutionPolicy Bypass -File .\scripts\userdict.ps1 -Action list
powershell -ExecutionPolicy Bypass -File .\scripts\userdict.ps1 -Action export

# 备份 Rime 文本快照（.userdb.txt），同时复制到 %APPDATA%\Rime-Backups\userdict
powershell -ExecutionPolicy Bypass -File .\scripts\userdict.ps1 -Action backup

# 合并导入另一份 TSV 或历史快照（例如把旧词频并进来）
powershell -ExecutionPolicy Bypass -File .\scripts\userdict.ps1 -Action import -File "<你的词库.tsv>"
powershell -ExecutionPolicy Bypass -File .\scripts\userdict.ps1 -Action restore -File "<快照.userdb.txt>"

# 关闭 / 开启自动学习（备份原 custom.yaml → 改 translator/enable_user_dict → /deploy → 回读 build 校验）
powershell -ExecutionPolicy Bypass -File .\scripts\userdict.ps1 -Action learning-off
powershell -ExecutionPolicy Bypass -File .\scripts\userdict.ps1 -Action learning-on
```

| 你想做的事 | 怎么做 | 关键语义 |
|---|---|---|
| 导出给人看 / 留档 / 合并到别的机器 | `-Action export` 生成 TSV；`-File <路径>` 或默认 `%APPDATA%\Rime-Backups\userdict\rime_ice-<时间戳>.tsv` | 来自官方 `/dict export`，格式 `词<TAB>拼音<TAB>提交次数`；可编辑次数后导回 |
| 备份词典到文件 | `-Action backup` → sync 快照 + `%APPDATA%\Rime-Backups\userdict\rime_ice-snapshot-<时间戳>.userdb.txt` | 快照是文本 `编码<TAB>词<TAB>c=次数 d=衰减权重 t=时间刻度`；包含统计信息 |
| 导入/合并词库 | `-Action import -File <tsv>` 或 `-Action restore -File <快照>` | **都是合并，不是清空替换**：同词条只增/取较多次数（负数次数用于标记删除）；不会删掉现有其他词。导入后当前词会保留 |
| 还原到某时刻的整库状态 | **没有自动整库回滚**：请事先在停止输入/释放写锁后手动复制整个 `rime_ice.userdb` 目录，还原时放回原位 | 安装器备份 zip 和本脚本都**不会**复制或回滚 `*.userdb` / `sync`；`restore` 只是基于文本快照的合并 |
| 暂停/恢复学习 | `-Action learning-off` / `learning-on` | 改的是 `rime_ice.custom.yaml` 的 `translator/enable_user_dict`；修改前自动备份到 `%APPDATA%\Rime-Backups\userdict\config-backups\`；`install.ps1` 重装时会**保留**你当前的开启/关闭选择 |
| 换成搜狗/别的词库 | 导出 TSV → 改成 `词<TAB>拼音<TAB>次数` → `-Action import` | 第三方搜狗细胞词库（.scel/.bin）不能直接导入，需要先转成 TSV；本仓库未附带转换器 |

其它参数：`-Dict <词典名>`（默认 `rime_ice`）、`-OutDir <目录>`、`-RimeUserDir`、`-WeaselDir`、`-SkipDeploy`（仅 `learning-on/off`：只改配置不部署，适合演练）。`/dict` 会短暂进入维护模式，成功后小狼毫服务 23056 进程并未重启（实测）。2026-12-27 实测 `learning-off` → deploy → build 为 `false`，`learning-on` → deploy → build 为 `true`；`import` 同一份 250 条导出后再导出为 251 条/527 次（多出的是期间真实新输入，非重复膨胀）。

> 自动学习能记住你**选过哪些词、每个词选了多少次**，从而影响后续候选排序与首屏；它**不能**自动学到搜狗那种整句语法模型或云端热词。新词热词靠换词库/上游更新，个性化靠 `rime_ice.userdb`；这两块都已覆盖。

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

**Shift 行为回归（`commit_code`，2026-12-27 更新）**：切换 Shift 策略只改 `ascii_composer`、不改词库与模糊音，因此另外用 [`scripts/shift_behavior_test.py`](scripts/shift_behavior_test.py) 做了 8 条独立行为断言（[`docs/commitcode-probe.json`](docs/commitcode-probe.json)，8/8 通过）；同时用打包后的 live 副本复跑 76 条基准，结果见 [`bench/results/verify-commitcode-live.json`](bench/results/verify-commitcode-live.json)：

- `shita` + 左 Shift → 提交 `shita`（不是「是他」），`hello world` 直通应用，结束为英文；
- `shita` + **右** Shift → 同样提交 `shita`；空闲时 Shift 切英、再 Shift 切回中文后 `nihao` 仍提交「你好」；
- `nihao` + Shift → `nihao`；英文下再按 Shift 后输入 `shijie` 出现候选并提交「世界」；长拼音 `nihaoshijie`、退格改错 `nihaox{backspace}` 后按 Shift 也原样提交；
- 词库/模糊音 76 条基准在同份候选上复跑仍为 top1 **75/76（98.68%）**、首屏 **100%**、MRR **0.9934**，与晋级版持平，没有回归。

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
4. 复制雾凇拼音的词典/配套文件（`cn_dicts`、`en_dicts`、`opencc`、`lua`、`melt_eng.*`、`radical_pinyin.*` 等），再复制本仓库的 `config/default.custom.yaml`、`config/rime_ice.schema.yaml`、`config/rime_ice.custom.yaml`、`config/weasel.custom.yaml`（只写入 `show_notifications: false`，关闭小狼毫自带的中/英切换状态图标与通知），并复制 `config/lua/rime_mode.lua` 到 `lua\rime_mode.lua`。**你之前在 `rime_ice.custom.yaml` 里设置的 `translator/enable_user_dict: true/false`（习惯学习开关）会被读取并在覆盖后保留**；`*.userdb` / `sync` 完全不碰。原 `weasel.custom.yaml`（若有）会在第 3 步备份中。
5. 调用 `WeaselDeployer.exe /deploy` 重新部署，并检查编译产物、默认方案、模糊音、左右 `Shift: commit_code`、四条候选键位、`lua_processor@*rime_mode` 和 `build/weasel.yaml` 的 `show_notifications: false` 是否真的落到 `build/`。
6. 安装 RimeHint 操作提示条：若已有 `RimeHint.exe` 在运行先结束旧进程（释放 exe 文件占用），再复制到 `%LOCALAPPDATA%\RimeHint\RimeHint.exe`（**保留已有的 `state.txt`**；旧版遗留的 `mode_indicator.txt` 会被删除；不保存、不显示任何中/英徽标）；写入开机启动项 `HKCU\Software\Microsoft\Windows\CurrentVersion\Run` 的值 `RimeHint`；启动安装版并等待命名管道 `RimeHint_Control` 响应 `status`。

> **注意**：安装会覆盖你的 `default.custom.yaml`、`rime_ice.schema.yaml`、`rime_ice.custom.yaml`、`weasel.custom.yaml` 与 `lua\rime_mode.lua`（原文件已在第 3 步备份），只自动保留 `rime_ice.custom.yaml` 里的学习开关。如果你自定义过外观、`schema_list`、键位或其它补丁，安装后请对照备份手动合并；`weasel.custom.yaml` 只关掉了原生中/英切换通知，不涉及候选窗配色/字体。`default.custom.yaml` 中本仓库保留了 `rime_ice` 与朙月的六个旧方案；其他额外方案需自行加回。第 3 步备份**不包含** `*.userdb` / `sync`（用户词频与同步快照），安装也不会动它们；RimeHint 的提示条状态同样不进入备份包。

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
> - 2026-12-27 首轮：对新增键位、Lua 模式观测器与 RimeHint 做完整安装验证。首次真实安装被校验拦下（复制上游 `default.yaml` 后 `Shift_R: noop` 覆盖了期望值）；修正后通过：生成备份 `rime-user-backup-20261227-004623.zip`，部署退出码 0（5.1 s），校验通过（模糊音 / 四条键位 / `lua_processor@*rime_mode`），RimeHint 安装到 `%LOCALAPPDATA%\RimeHint`、开机启动项写入、管道就绪；随后在真实记事本中完成了中文组字、Shift 切英、英文直出、再回中文的实测（见 [docs/REPORT.md](docs/REPORT.md) 第九节）。
> - 2026-12-27 后续更新①：根据反馈把 Shift 改成 `commit_code`（原样上屏已敲字母）、中/英浮标默认关闭，并加入 `userdict.ps1` 学习开关保护。完整重装成功：备份 `rime-user-backup-20261227-005952.zip`，部署退出码 0（1.1 s），校验全部通过。隔离回读：`shift_behavior_test.py` 8/8 通过；线上 `build/default.yaml` 含 `Shift_L/Shift_R: commit_code`。
> - 2026-12-27 后续更新②：根据反馈**彻底删除中/英浮标、空闲预览、托盘气泡**，提示条只在真实组字（候选窗可见）时出现。已在真实记事本里实测：`shita` 候选时只显示候选窗 + 提示条（无徽标），按 Shift 后正文原样落 `shita` 且提示条消失、无任何浮层；保存后空闲无任何 RimeHint 可见窗口。日志与截图见 [docs/no-overlay-gui6.log](docs/no-overlay-gui6.log)、[`gui-15…18`](docs/screenshots/)；完整部署与回滚记录见 [docs/REPORT.md](docs/REPORT.md) 第十一节。
> - 2026-12-27 后续更新③（当前最新）：用户指出用 Shift 切换时仍会看到白色「中」图标连同提示条。定位到两处：小狼毫原生的 `show_notifications` 会在空闲切中/英时画 icon-only 状态窗，RimeHint 旧闸门只看 `WeaselPanel` 可见而误挂提示条。已新增 `weasel.custom.yaml` 设 `show_notifications: false`，RimeHint 只认宽 ≥180、高 ≥70 的真正候选窗。干净实机验证：组字时可见 `WeaselPanel` 256×319 + 提示条；Shift 后 0.35s/1.55s 均无可见窗口；空闲连续 Shift 切英/回中并用 20ms 采样 1.8s，`WeaselPanel` 可见记录为 `[]`，状态 `mode=zh; hint_visible=off`。日志见 [docs/no-native-notify-gui7.log](docs/no-native-notify-gui7.log)，部署与报告见 [docs/REPORT.md](docs/REPORT.md) 第十二节。重装后当前保留的提示条状态为 `hidden`（不主动显示；要恢复候选时的提示条可执行 `hint.ps1 -Action show`）。
> - **未在另一台干净机器上独立验收**；首次使用仍建议先看 `-PlanOnly` 输出。

## 回滚

每次 `install.ps1` 都会生成备份；用 `rollback.ps1` 恢复（自动定位 Weasel 并重新部署）：

```powershell
# 备份文件名以实际生成的为准
powershell -ExecutionPolicy Bypass -File .\scripts\rollback.ps1 `
  -BackupZip "$env:APPDATA\Rime-Backups\rime-user-backup-20261227-005952.zip"
```

- `rollback.ps1` 会把备份解压覆盖回 `%APPDATA%\Rime`，然后运行 `WeaselDeployer.exe /deploy`；`-SkipDeploy` 只解压不部署。
- 备份只包含安装前的用户配置文件（以及原有的 rime-ice 文件，如果有），**不含 `*.userdb` 与 `sync`**；备份会原样恢复你的 `default.custom.yaml`。`rollback.ps1` 不解压任何用户词典，也不会把 `rime_ice.userdb` 清掉；要还原某时刻的词典，只能靠你事先手动复制的整个 `rime_ice.userdb` 目录（见[用户词典与输入习惯](#用户词典与输入习惯)）。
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
- 复核 Shift 行为（`commit_code`，原样上屏已敲字母）：

```powershell
python scripts\shift_behavior_test.py --user-dir env\live-copy --schema rime_ice
# 或只跑一条脚本观察过程：
python scripts\rime_probe.py --user-dir env\live-copy --schema rime_ice --script "shita{shift}hello{space}world"
```

- `shift_behavior_test.py` 共 8 个断言（左/右 Shift 原样上屏、空闲切换、切回中文、长拼音、退格改错），全通过才以 0 退出；结果留档 [`docs/commitcode-probe.json`](docs/commitcode-probe.json)。
- `rime.dll` 默认自动定位（环境变量 `RIME_DIR` → 注册表 `Software\Rime\Weasel\InstallDir` → `I:\Rime\weasel-0.18.0` → Program Files 下的 `Rime\weasel-*`）；找不到时用 `--rime-dir "D:\path\to\weasel"` 指定。
- 隔离探针里，`rime_mode.lua` 写出的 `ime_mode.txt` 位于你传入的 `--user-dir` 内，不会碰线上的 `%APPDATA%\Rime\ime_mode.txt`。
- 想复核新增候选键位（Tab / Shift+Tab / Ctrl+C / Ctrl+A）可看 [docs/METHOD.md](docs/METHOD.md) 里的探针断言；`scripts/gui_smoke.ps1` 只覆盖 12-26 的候选与 Shift 基本流程，不驱动 RimeHint 的鼠标点击。
- 用户词典与自动学习：`scripts\userdict.ps1 -Action status`（只读）；导出/导入/备份等见[用户词典与输入习惯](#用户词典与输入习惯)。

### 仓库结构

```
deepseek-weasel-rime/
├─ README.md
├─ LICENSE                     # GPL-3.0
├─ THIRD_PARTY_NOTICES.md
├─ config/
│  ├─ default.custom.yaml      # schema_list 首项 rime_ice + 左右 Shift: commit_code（原样上屏字母再切英）
│  ├─ rime_ice.schema.yaml     # 雾凇拼音 schema：4 条模糊音 + lua_processor@*rime_mode
│  ├─ rime_ice.custom.yaml     # 搜狗式键位 + translator/enable_user_dict: true（习惯学习开关）
│  ├─ weasel.custom.yaml       # show_notifications: false（关闭小狼毫原生中/英切换状态图标与通知）
│  └─ lua/rime_mode.lua        # 只读引擎模式观测：真实 ascii_mode → ime_mode.txt；不驱动任何 UI
├─ hint/
│  ├─ RimeHint.cs              # 仅输入时显示的操作提示条 + 设置 + 命名管道 API（C# 5）；无徽标/预览/气泡
│  ├─ build.ps1                # 用系统自带 csc.exe 重新编译（可选）
│  └─ bin/RimeHint.exe         # 编译产物（安装器会复制到 %LOCALAPPDATA%\RimeHint）
├─ scripts/
│  ├─ install.ps1              # 下载校验 → 备份 → 复制 → 部署校验 → 安装 RimeHint
│  ├─ rollback.ps1             # 恢复备份并重新部署
│  ├─ hint.ps1                 # RimeHint 命令/API 封装 + 开机启动项管理
│  ├─ userdict.ps1             # 用户词典：状态/导出/备份/合并导入/学习开关（包装官方 /dict）
│  ├─ shift_behavior_test.py   # Shift(commit_code) 8 条隔离行为断言
│  ├─ bench.py                 # 76 条用例评测器
│  ├─ rime_probe.py            # rime.dll ctypes 探针 / 按键脚本
│  └─ gui_smoke.ps1            # 真实记事本 GUI 冒烟（会抢占前台）
├─ bench/
│  ├─ cases.json               # 76 条用例
│  └─ results/                 # baseline / 各候选 / verify-commitcode-live 的 JSON 结果
└─ docs/
   ├─ REPORT.md                # 完整实测报告
   ├─ METHOD.md                # 「评测—快照—晋级」方法（含 12-27 行为断言与用户反馈轮）
   ├─ commitcode-probe.json    # 8 条 Shift 行为断言结果
   ├─ smoke-output.txt         # 首版 GUI 冒烟最终落盘文本
   ├─ smoke-commitcode-output.txt  # commit_code 实机记事本冒烟保存并回读的最终文本
   ├─ no-overlay-gui6.log      # 2026-12-27 无浮标/无空闲浮层实测状态日志
   ├─ install-no-overlay.log   # 2026-12-27 最终安装日志（路径已脱敏）
   ├─ no-native-notify-gui7.log     # 2026-12-27 关闭原生状态通知 + 只挂真实候选窗的实机日志
   ├─ install-no-native-notify.log  # 2026-12-27 含 weasel.custom.yaml 的最终安装日志（已脱敏）
   └─ screenshots/             # 18 张实机截图（gui-15~18 为无浮标最新实测；gui-08~14 为历史可选/已移除功能）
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

不会改动候选窗配色/字体。`weasel.custom.yaml` 只写入 `show_notifications: false`，用来关掉小狼毫自带的中/英切换状态图标与通知（原文件会进入安装备份）；其余是替换候选词来源与键位行为，另外加一个独立的 RimeHint 操作提示条（不是候选窗皮肤）。它只在真正的候选列表出现时显示，没有中/英徽标、没有空闲预览、没有气泡；不想要任何额外浮窗也可以直接退出 RimeHint（或用 `-Action hide`），不影响输入法本体。

**按 Shift 时弹出的白色「中」/「英」图标和提示条为什么还在？**

那个白底「中」是小狼毫**原生**的切换状态通知（`show_notifications`），不是 RimeHint 的模式徽标。2026-12-27 最新版已在 `config/weasel.custom.yaml` 中设为 `false`，部署后 `build/weasel.yaml` 校验为 `show_notifications: false`；同时 RimeHint 只把提示条挂在真正的候选窗（宽 ≥180、高 ≥70）旁，不再把 icon-only 的状态小窗当成候选窗。因此空闲切中/英、或 Shift 上屏后无候选时，既没有白色状态图标，也不会再有提示条。安装后若仍看到，请先重跑 `install.ps1` 并确认 `build/weasel.yaml` 含 `show_notifications: false`；配置生效需要小狼毫重新部署。

**按 Shift 后是上屏英文，而不是输入 `shita` 选中文？**

这是特意按你的要求改的：`default.custom.yaml` 里左右 Shift 都是 `commit_code`，组字中按 Shift 会把已敲的字母原样上屏（`shita` → `shita`、`nihao` → `nihao`），同时切英文并保持；不会选「是他/你好」。如果你这时其实想选中文，按空格或 `1–5` 即可；想在组字中途放弃字母，退格改完或按 Esc 再按 Shift。要是看到候选被提交成中文，说明系统里还在跑旧配置——请重跑 `install.ps1` 或检查 `build\default.yaml` 里两个 Shift 是否都是 `commit_code`。

**中 / 英浮标去哪了？现在怎么知道是中文还是英文？**

按 2026-12-27 的实际使用反馈，**浮动中/英徽标已彻底删除**（不是默认关闭）：任务栏输入法图标本身已有中/英标注，额外浮标只会挡字。设置里不再有该选项，`hint.ps1 -Action mode-on/mode-off` 也不再合法。RimeHint 不再创建任何模式窗口；只保留 `rime_mode.lua` 把引擎真实 `ascii_mode` 写到 `ime_mode.txt`，`status` 可用于排障。切回旧方案时该文件不会更新（`mode_source`/`mode` 可能保留旧值），但不影响任何 UI。

**我想在别的程序/脚本里打开或隐藏操作提示，甚至做自己的设置面板，可以吗？**

可以。RimeHint 暴露本机命名管道 `\\.\pipe\RimeHint_Control`，支持 `show`、`hide`、`collapse`、`expand`、`toggle`、`settings`、`status`、`exit`（详见[设置与 API](#设置与-api)）；`scripts\hint.ps1 -Action ...` 是现成的 PowerShell 封装。`show` 等命令只改保存的状态，**空闲时不会把任何预览/浮层弹出来**；提示条只在候选窗可见时出现。旧的 `mode on|off` 返回 `err floating mode badge has been removed`。

**为什么开机自启不是 RimeHint 自己写注册表？**

设置对话框里的「开机自动启动」会读取/显示 `HKCU\...\Run\RimeHint` 的当前状态，勾选后也会尝试写入；但在本仓库维护者的受控测试会话里，由自动化启动的编译 exe 写 `HKCU\...\Run`（以及启动文件夹）都会得到 `UnauthorizedAccessException`，而 PowerShell 写入成功。因此**安装器和 `hint.ps1 -Action autostart-on/off` 是开机启动项的负责入口**；若对话框内写入被安全策略拒绝，会弹出 MessageBox 提示你改用 `hint.ps1 -Action autostart-on`（或重跑 `install.ps1`）——为了让提示只在输入时出现，原先的托盘气泡也已删除。真实桌面会话中一般不会遇到这个限制，但本仓库没有在另一台机器上验证对话框写注册表这条路径。

**为什么只开了 4 条模糊音？**

每加一条模糊规则都会重排候选。像 `zishi` 已经会因 `z->zh` 多出「只是/知识」竞争；`n/l`、`f/h`、`en/eng`、`an/ang` 等没有经过评测集验证，不贸然打开。想开可以复制 `cases.json`，加对应正例和守卫用例，按 [docs/METHOD.md](docs/METHOD.md) 再跑一轮。

**升级后原来的个人词频还在吗？输入习惯学习和词库管理现在能用吗？**

旧的 `luna_pinyin.userdb` 保留在原处，但不会自动迁移到新方案 `rime_ice.userdb`；新方案会从使用起自动学习选字词频/自造词（默认 `enable_user_dict: true`，截至 2026-12-27 凌晨已累积 250 条/524 次）。词库管理已提供 `scripts\userdict.ps1`：`status` 看状态、`export` 导出可编辑 TSV、`backup` 留快照、`import/restore` 合并导入、`learning-off/on` 暂停/恢复学习；详见[用户词典与输入习惯](#用户词典与输入习惯)。它包装的是官方 `WeaselDeployer.exe /dict`，**导入/恢复是合并不是整库覆盖**；旧 `luna_pinyin` 词典转换成 `rime_ice` 可用的导入格式需要另行处理（本仓库未内置转换器）。

## 已知限制

- 只测过 Windows 11 + 小狼毫 0.18.0（librime 1.18.0）；其它版本/平台不保证。
- 76 条为手写自测集，无独立 hold-out，无大规模真实语料评测；分数只做前后对比。
- 只启用 4 条核心模糊音，未调词频表、未做整句语言模型改动。
- 安装器会覆盖 `default.custom.yaml`、`rime_ice.schema.yaml`、`rime_ice.custom.yaml`（已先备份），只自动保留 `rime_ice.custom.yaml` 中的 `translator/enable_user_dict` 学习开关；若你定制过其它补丁，请安装后对照备份合并。
- 升级 rime-ice 上游版本需要改 `scripts/install.ps1` 里的固定 commit 与 SHA-256，并用 `bench.py` 复测后再晋级；不要直接追 main。
- 终端里首次运行 `install.ps1` 时，PowerShell 执行策略可能需要 `-ExecutionPolicy Bypass`（见上面命令）。
- RimeHint 仅支持 Windows + .NET Framework 4.x（Win10/11 自带）；未做代码签名，首次运行可能触发 SmartScreen 提示。它不是输入法本体，不注入键、不联网。
- **没有任何浮动中/英徽标、原生状态图标通知或空闲提示**；提示条只在真正的 `WeaselPanel` 候选窗（宽 ≥180、高 ≥70）可见且前台控件像可编辑输入框时出现，依赖 Weasel 0.18.0 的候选窗类名、小窗尺寸阈值和 Windows 自带控件/宿主类白名单；只在记事本与单显示器 150% DPI 下做了真实鼠标/键盘实测，其他应用（浏览器、Office、终端、全屏/管理员窗口）与多屏混合 DPI 未逐一验证；极大字号/极高 DPI 下若候选窗小于 180×70 也可能不显示提示（不影响候选与打字）。极端自绘输入框既无 caret/focus 又不在白名单时，提示条可能不出现（不影响打字）。
- 用户词典自动学习记录的是**选词频次/自造词**，不等于搜狗整句语法模型或云联想；`userdict.ps1` 的 `import/restore` 只做合并（负数次数用于标记删除），**不提供整库回滚**，不能恢复被删除的旧记录；真要回滚整库只能事先在停止写入时手动复制整个 `rime_ice.userdb` 目录。第三方搜狗 `.scel` 等二进制词库需先转 TSV，本仓库未附带转换器。
- RimeHint 管道命令（show/collapse/hide/expand/toggle/settings/status）与新版设置窗口已实测；托盘右键菜单项逐项鼠标点击、自启勾选写注册表两条路径是代码级支持/部分验证。`rime_mode.lua` 仍会写入 `ime_mode.txt`，但不再有任何 UI 消费它。

## 许可证与致谢

- 本仓库以 **GPL-3.0** 发布（`LICENSE`）。修改版 schema 来自 GPL-3.0-only 的雾凇拼音，须沿用 GPL-3.0。
- [rime/weasel](https://github.com/rime/weasel)（小狼毫，GPL-3.0）、[rime/librime](https://github.com/rime/librime)（GPL-3.0）、[iDvel/rime-ice](https://github.com/iDvel/rime-ice)（雾凇拼音，GPL-3.0）及 [Rime 输入法项目](https://rime.im/) 的各位作者。详细版权与固定版本信息见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
- 名字与描述里的 “DeepSeek”“小狼毫”“Rime”“雾凇拼音” 仅用于说明修改来源与所基于的项目；本仓库不代表 DeepSeek 官方，也不代表上述上游作者背书。
- 维护者：[@MarissaHeloise](https://github.com/MarissaHeloise)。欢迎 issue / PR，但请注意这是个人维护的配置包，上游引擎问题请反馈给对应项目。
