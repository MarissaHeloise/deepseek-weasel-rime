# 小狼毫（Weasel）输入体验升级报告

日期：2026-12-26 初版，2026-12-27 多次增订（Asia/Shanghai；最终状态见第十二节，第十一至十节为历史记录）
对象：`%APPDATA%\Rime`（Windows 11，Weasel 0.18.0，librime 1.18.0，pid 23056 未重启）  
方法：评测 → 快照 → 晋级（ODR 已按你的决定不做）

> 本报告是这次升级在本机上的实测记录；仓库里的 `scripts/`、`config/`、`bench/` 是对应的可移植版本，另附 `scripts/install.ps1` 与 `scripts/rollback.ps1` 便于复现。

## 一、结论

已完成升级并实机验证，输入体验有三个可感知变化：

1. **按 Shift 时原样上屏已敲字母并切英文（最终行为，`commit_code`）**：组字 `shita` 时按左右 Shift 任意一个，上屏的是字母 `shita`（不是候选「是他」），随后切到英文并保持——`hello world` 直接进正文；再按 Shift 切回中文正常组字。中间版本曾按 `commit_text` 先提交中文，已在 2026-12-27 第三轮按反馈替换（见第十节）。
2. **词库换成雾凇拼音（rime-ice）**：默认方案由朙月拼音·简化字切到 `rime_ice`，补上了「大模型 / 智能体」等新词。
3. **补上了核心模糊音**：z/zh、c/ch、s/sh 互认；in/ing 互认（但排除 y 开头的 yin/ying，避免「抖音」被读音相近的「都应」压过）。

76 条自建评测集上，首候选命中率 **81.58% → 98.68%**，首屏命中率 **81.58% → 100%**，平均 MRR **0.8158 → 0.9934**。真实记事本里也完成了 GUI 冒烟（截图与保存文本见下）。

**另两项最终状态**：**中/英浮动徽标已按使用反馈彻底删除**，右下角空闲预览和托盘气泡也一并删除；按 2026-12-27 最后一轮反馈，`weasel.custom.yaml` 的 `show_notifications: false` 也关掉了小狼毫**原生**的中/英切换通知图标，操作提示条只在真正的候选列表（宽 ≥180、高 ≥70 的可见 `WeaselPanel`）出现时显示，其余时候不显示任何 RimeHint 窗口/状态图标/提示（任务栏输入法图标本身已有中/英标注）。个人词频自动学习原本就在工作（`rime_ice.userdb` 实测 250 条、累计提交 524 次），新增 `scripts/userdict.ps1` 来查看、导出、备份、合并导入与开关学习。

## 二、改了什么

| 项 | 之前 | 之后 |
|---|---|---|
| 默认方案 | `luna_pinyin_simp`（朙月拼音·简化字） | `rime_ice`（雾凇拼音），旧方案保留在切换列表 |
| 词库 | 朙月拼音自带词库（约 70,782 行） | rime-ice：`cn_dicts` 约 45MB（含 8105/41448/base/ext/others/tencent 等）+ 英文词库 + 联想/日期等 Lua |
| 模糊音 | 未开启 | 4 条：`^([zcs])h→$1`、`^([zcs])([^h])→$1h$2`、`^([bjdpqtxmnl])in$→$1ing`、`^([bjdpqtxmnl])ing$→$1in` |
| 左右 Shift（最终） | 左 Shift 默认 `inline_ascii`（上屏后弹回中文）；右 Shift 默认 `commit_text`/上游覆盖为 `noop`；中间版本曾改成提中文的 `commit_text` | **`commit_code`**：组字中把已敲字母原样上屏（`shita`→`shita`，不选中文）并切英文保持；空闲时按一下切中/英；左、右 Shift 行为一致 |

落盘位置：

- `%APPDATA%\Rime\default.custom.yaml`：`schema_list` 第一项改为 `rime_ice`；最终 `ascii_composer/switch_key/Shift_L` 与 `Shift_R` 均为 `commit_code`（历史版本一度用 `commit_text`）。
- `%APPDATA%\Rime\rime_ice.schema.yaml`：`speller/algebra` 顶部启用上述 4 条规则（其余规则原样保留）。
- `%APPDATA%\Rime\rime_ice.custom.yaml`：搜狗式候选键位（5 个/页、Tab/Shift+Tab 高亮、Ctrl+C/A 翻页）+ `translator/enable_user_dict: true`（学习开关）；`lua\rime_mode.lua`：只读观测引擎真实 `ascii_mode` 写入 `ime_mode.txt` 供状态查询，不驱动任何 UI。
- 同时复制 rime-ice 的 `cn_dicts/`、`en_dicts/`、`opencc/`、`lua/`、`melt_eng.*`、`radical_pinyin.*` 等配套文件。

### Shift 行为（历史阶段：`commit_text` 的隔离探针结果）

> 下表反映 2026-12-27 白天的中间版本；最终 `commit_code` 行为断言与实测见第十节。保留此表作为迭代记录。

| 场景 | 键序列 | 结果 |
|---|---|---|
| 空状态切英文并保持 | `{shift} hello{space} world` | 通过 `hello world`，结束仍为英文 |
| 组字中按左 Shift（修复前） | `nihao{shift} hello{space}` | 候选串变成 `nihaohello`，空格只上屏英文，随后回到中文（原痛点） |
| 组字中按左 Shift（中间版 commit_text） | `nihao{shift} hello{space} world` | 先提交「你好」，随后 `hello world` 直接上屏并保持英文 |
| 中英往返 | `{shift} hello{shift} nihao{space}` | 通过 `hello`，提交「你好」，结束为中文 |
| 长按不误触 | 按住左 Shift 650ms 再松开 | 不切换（librime 500ms 内才算 tap） |

> 说明：空状态直接按 Shift 切英文在旧版也能用；真正的问题是**组字中按 Shift 变临时英文、上屏后弹回中文**。另外，真实 Windows 下键盘事件经 TSF 进入 librime 时会按物理左/右 Shift 分别映射，所以首版只改了 `Shift_L`。**2026-12-27 修正**：改用 rime-ice 上游 `default.yaml` 后 `Shift_R` 默认变成 `noop`，因此 `config/default.custom.yaml` 现已同时明确设定 `Shift_L` 与 `Shift_R` 为 `commit_text`（见第九节）。

## 三、评测与计分板

评测集：[`bench/cases.json`](../bench/cases.json)，共 76 条，5 类：常用 24、精确拼音 20、新词 13、模糊音 12、长词/句 7。用例由本机复刻环境通过 `rime.dll` C API 直接驱动（每组重置状态、禁用中文标点），测「首候选 top1、首屏命中、跨页名次、MRR、平均翻页/击键数」；翻页上限 5 页。当时每个候选都在隔离副本（未提交）里验证，未影响线上候选；各轮结果见 [`bench/results/`](../bench/results/)。

| 运行 | 说明 | Top1 | 首屏 | MRR | 平均排名 | 失败/备注 |
|---|---|---|---|---|---|---|
| baseline | 原配置（朙月·简体） | 62/76 (81.58%) | 62/76 (81.58%) | 0.8158 | 1.00 | 新词 2 条、模糊音 12 条全丢 |
| cand2-ice | 只换雾凇拼音 | 64/76 (84.21%) | 64/76 (84.21%) | 0.8421 | 1.00 | 新词 13/13；模糊音仍 0/12 |
| cand3-ice-fuzzy | 雾凇 + 4 条原始模糊音 | 74/76 (97.37%) | 76/76 (100%) | 0.9868 | 1.03 | 「抖音」输给「都应」；「知识」排第 2 |
| cand4A / cand4B | 限定规则写错（漏 `$1`） | 失败变体 | — | — | — | 今天/明天/姓名不派生等；留档未晋级 |
| **cand4-ice-fuzzy2（已晋级）** | 排除 yin/ying 的 4 条规则 | **75/76 (98.68%)** | **76/76 (100%)** | **0.9934** | **1.01** | 唯一非 top1：`zishi → 知识` 排第 2（首屏第 2） |

分类对比（baseline → 晋级）：

| 类别 | n | Top1 | 首屏 |
|---|---|---|---|
| 常用 | 24 | 24/24 → 24/24 | 24/24 → 24/24 |
| 精确拼音（含 in/ing、zh/z 反例） | 20 | 20/20 → 20/20 | 20/20 → 20/20 |
| 新词（大模型、智能体、抖音等） | 13 | 11/13 → 13/13 | 11/13 → 13/13 |
| 模糊音 | 12 | 0/12 → 11/12 | 0/12 → 12/12 |
| 长词/句 | 7 | 7/7 → 7/7 | 7/7 → 7/7 |

失败样例与副作用说明：

- baseline：`damoxing→大模型` 首屏只有「打模型/打磨/大漠」；`zhinengti→智能体` 首屏只有「只能提/只能/智能」→ 换词库后均第 1。
- 模糊音未开时：`zongwen→中文` 首屏是「纵纹/总/宗」；`jingtian→今天` 首屏是「惊天/井田/景天」→ 晋级后均为第 1。
- 残留代价：`zishi` 本意「知识」，首屏第 1 是「只是」、第 2 是「知识」（全拼 zishi 不依赖模糊音，「知识」本身也常用但频次低于「只是」）。保留「只是」第 1 是词频结果，未为了单一用例硬改词频。
- 选用 `^([bjdpqtxmnl])` 白名单而不是全量 `in/ing`：全量方案会让 `douyin`（抖音）首屏多出 `都应` 并挤到第 2；限定后 `douyin→抖音` 第 1，同时 `今天/明天/姓名` 仍由模糊音派生命中。

## 四、晋级过程与快照（审计线索）

1. 备份：升级前的备份为 `rime-user-backup-20261226-234050.zip`（26,153,464 字节，28 个文件，跳过 `*.userdb` 与 `sync`；含原 `default.custom.yaml`）。该快照含个人配置，**没有提交进仓库**；仓库的 `scripts/install.ps1` 会在每次安装前自动生成同类备份。
2. 候选验证通过后，才复制到真实用户目录并调用 `WeaselDeployer.exe /deploy`：退出码 0，用时 12.1s；`build/` 生成 `rime_ice.prism.bin / reverse.bin / table.bin` 等。
3. 校验：`build/default.yaml` 首方案为 `rime_ice`，`Shift_L: commit_text` 生效；线上 schema 4 条模糊音存在；`WeaselServer` 仍为原 pid 23056（没有杀进程、没有重启宿主）。

### 回滚

如果用自己的备份：先解压到 `%APPDATA%\Rime`（先退出正在输入的组字状态），再执行 `<WeaselDir>\WeaselDeployer.exe /deploy`。用仓库安装器的话，直接运行（会自动找 Weasel 并部署）：

- `powershell -ExecutionPolicy Bypass -File .\scripts\rollback.ps1 -BackupZip <你的备份.zip>`；或
- 把 `default.custom.yaml` 改回原来的 `schema_list`（首项 `luna_pinyin_simp`），移除 `rime_ice` 等新增文件后重新部署。

## 五、真实 GUI 冒烟（记事本）

[`scripts/gui_smoke.ps1`](../scripts/gui_smoke.ps1) 用系统级 `SendKeys`/`keybd_event` 在真实记事本中输入（当时进程 pid 42148，Weasel 候选窗为独立顶层窗口，故用区域截图；截图存于 [`docs/screenshots/`](screenshots/)）：

1. `gui-01-candidates.png`：输入 `nihao`，候选窗「ni hao」：1 你好、2 👋、3 拟好、4 你、5 尼。
2. `gui-02-after-shift.png`：按左 Shift，候选窗消失，「你好」已进正文。
3. `gui-03-english-persists.png`：接着输入 `hello world hello`，正文「你好hello world hello」，英文整段直出。
4. `gui-04-back-to-chinese.png`：再按 Shift 回中文、输入 `nihao`，候选窗重新出现，1 你好。
5. `gui-05-fuzzy-zongwen.png`：空格上屏「你好」后输入 `zongwen`，候选：1 中文、2 总问、3 纵纹、4 重文。
6. `gui-06-modern-damoxing.png`：空格上屏「中文」、回车后输入 `damoxing`，候选：1 大模型、2 大漠、3 打磨。
7. `gui-07-fuzzy-jingtian.png`：上屏「大模型」、回车后输入 `jingtian`，候选：1 今天（高亮）、2 惊天、3 景天。

最终记事本保存的文件保存在 [`docs/smoke-output.txt`](smoke-output.txt)（UTF-8，用 Ctrl+A/C 剪贴板回读一致后 Ctrl+S 保存并关闭窗口）：

```
你好hello world hello你好
中文
大模型
今天
```

## 六、没做什么 / 边界

- 没有安装 ODR（open-dream-rsi）：按你的指示，本次只做轻量的「评测—快照—晋级」。
- 没有重写 Weasel，也没有改 `weasel.custom.yaml`（外观保持原样）；没有启用额外模糊音（n/l、f/h、en/eng、an/ang 等）——每一条都会改变候选排序，未经过评测集不贸然开。以后要开可按 `METHOD.md` 走一遍。
- 76 条是自建小样本，不是大规模输入法评测；其中模糊音只有 12 条、新词 13 条。分数用于同一套用例的前后对比与回归检查，不能外推成「任何场景 98.68%」。
- 切换方案后旧朙月拼音的个人词频库 `luna_pinyin.userdb` 原样保留但没有迁移到 `rime_ice.userdb`；新方案从零开始已随使用累积 250 条/524 次（截至 2026-12-27 验收时）。词库管理见第十节 10.4；旧词频迁移/整合未做。
- 没有改系统其它输入法、没有改注册表、没有重启 WeaselServer 或 DSH 宿主。

## 七、Rust 重构与 Rattle：我的判断

### 你会写 Rust 吗？是不是更好？

会写——但这次没有用 Rust，因为**本案的瓶颈不在 C++ 运行时，而在词库与配置策略**：换词库、四条模糊音、一个 Shift 键位就已经把 76 条自测的首候选从 62 提到 75；这部分用 Rime 现成配置 0 行 C++/Rust 就拿到了。把整个 Weasel（C++ TSF 文本服务 + librime 引擎）用 Rust 重写，要重做 COM/TSF 注册与候选窗渲染、拼音切分与词库/语言模型、OpenCC 简繁、Lua 扩展、用户词频库（LevelDB）兼容等，周期以月计，还未必比现在的 librime 稳。**所以当下不建议整体重写**；Rust 更适合用在外围：把本次的 `rime.dll` 探针/计分器做成独立 Rust CLI、做词典与配置校验器，或将来若要自研「外壳 App」时用 Rust 写前端、底层仍先复用 librime（Rust 通过 FFI 调 C API）。真正的完全自研引擎可以作为长期项目，但不应作为这次体验优化的前置条件。

### Rattle 是什么？比 Rust 更好吗？

查了一手仓库（2026-12-26 读取，Anthropic 开源，Apache-2.0，约 3.3 万星）：Rattle 是**类 Rust、依赖类型、自带形式化验证的研究预览语言**，主打从源码契约（`requires`/`ensures`）一路证明到 x86 产物。但它的 README 明确写着：**Research preview. Not maintained and not accepting contributions**；未做安全审计，不建议用于生产；目前只支持 **x86-64 Linux、无 glibc**；用 Bazel 单仓构建，没有包注册表；FFI 调 C 的契约按公理处理，前端到 MIR 的编译被视为可信基。对我们要解决的 Windows 输入法来说，它没有 Windows 后端、没有 TSF/COM 生态，连「工程上能不能跑起来」都过不了关；形式化证明对词库/模糊音这类配置收益也几乎为零。因此：**Rattle 目前不如 Rust 适合我们，更不适合拿来重写小狼毫**。Rust 是当下自研系统组件的稳妥选择；Rattle 适合继续观察，等它补齐维护与 Windows/FFI 支持后再评估。

来源：[anthropics/rattle README](https://github.com/anthropics/rattle)、[anthropics/rattle 仓库](https://github.com/anthropics/rattle)。

## 八、复现与产物索引

仓库结构：

- [`scripts/rime_probe.py`](../scripts/rime_probe.py)：rime.dll ctypes 探针（可跑任意按键脚本）
- [`scripts/bench.py`](../scripts/bench.py) + [`bench/cases.json`](../bench/cases.json) + [`bench/results/*.json`](../bench/results/)：评测器、用例与各轮运行记录
- [`scripts/install.ps1`](../scripts/install.ps1) / [`scripts/rollback.ps1`](../scripts/rollback.ps1)：一键安装（固定上游版本并校验 SHA-256、自动备份、部署与校验）与回滚
- [`config/default.custom.yaml`](../config/default.custom.yaml)、[`config/rime_ice.schema.yaml`](../config/rime_ice.schema.yaml)、[`config/rime_ice.custom.yaml`](../config/rime_ice.custom.yaml)、[`config/lua/rime_mode.lua`](../config/lua/rime_mode.lua)：覆盖配置与 Lua 模式观测器
- [`hint/RimeHint.cs`](../hint/RimeHint.cs)、[`hint/bin/RimeHint.exe`](../hint/bin/RimeHint.exe)、[`scripts/hint.ps1`](../scripts/hint.ps1)：操作提示条 / 可选（默认关）中英浮标 / 设置 / API
- [`scripts/userdict.ps1`](../scripts/userdict.ps1)：用户词典状态/导出/备份/合并导入/学习开关管理；[`scripts/shift_behavior_test.py`](../scripts/shift_behavior_test.py) + [`docs/commitcode-probe.json`](commitcode-probe.json)：最终 `commit_code` 的 8 条行为断言
- [`scripts/gui_smoke.ps1`](../scripts/gui_smoke.ps1) + [`docs/screenshots/gui-01…14-*.png`](screenshots/) + [`docs/smoke-output.txt`](smoke-output.txt)：真实记事本冒烟脚本、截图与落盘文本（gui-08…10 为 12-27 二轮；gui-11…14 为第三轮最终 commit_code 实测）
- [`docs/METHOD.md`](METHOD.md)：把「评测 — 快照 — 晋级」沉淀成可复用流程，本次即第一个真实可测场景（鱼的场景）
- [`docs/REPORT.md`](REPORT.md)：本报告

复跑方式（Python 3.10+，仅用标准库；Windows 上需要系统自带的 `rime.dll`，版本与本次一致的 Weasel 0.18.x 最佳）。先把当前用户配置复制成一个隔离副本（跳过被占用的 `*.userdb` 和 `sync`），再用它跑评测：

```powershell
cd deepseek-weasel-rime
# 先准备隔离副本 <DIR>（复制 %APPDATA%\Rime，排除 *.userdb 与 sync），然后：
python scripts\bench.py --user-dir <DIR> --schema rime_ice --label my-rime-ice
python scripts\bench.py --user-dir <旧配置副本> --schema luna_pinyin_simp --label my-baseline
```

结果写入 `bench/results/<label>.json`，日志写入 `logs/<label>/`。也可以直接对当前生效的线上配置的只读副本复测：把上面的 `<DIR>` 换成该副本目录即可，`--schema rime_ice` 应得到 75/76（top1 98.68%、首屏 100%、MRR 0.9934；唯一非 top1 是 `zishi→知识` 排第 2，仍首屏可见）。

## 九、2026-12-27 第二轮增量（历史）：搜狗式键位、操作提示条、中/英模式徽标与设置 API

> **历史说明**：本节记录的是当天较早的中间版本（`commit_text` + 默认显示浮标）。最终 `commit_code`、浮标默认关闭与用户词典管理见第十节；这里保留调试与权限限制等过程证据。

### 9.1 需求与改动

第一轮上线后你反馈：候选键位不顺手（希望 Tab 像搜狗一样移动高亮、空格确认、Ctrl+C/A 翻页）；按 Shift 后没有明显提示、不确定当前中/英、不想再按一次试探；希望操作提示可以收起/隐藏，并在设置里开放打开/隐藏的 API。对应改动：

1. **候选键位**（`rime_ice.custom.yaml` → 合入 `build/rime_ice.schema.yaml`）：`menu/page_size: 5`；`has_menu` 时 `Tab→Down`、`Shift+Tab→Up`、`Control+c→Page_Down`、`Control+a→Page_Up`；`空格` 确认高亮（原生）。无候选菜单时 Ctrl+C/A 不拦截（隔离探针 `handled=False`）。
2. **左右 Shift 统一**（`default.custom.yaml`）：rime-ice 上游 `default.yaml` 把 `Shift_R` 变为 `noop`；改为 `Shift_L`、`Shift_R` 均 `commit_text`。组字中按任一 Shift：提交已有中文并保持英文；再按一次回中文。
3. **引擎真实状态镜像**（`lua/rime_mode.lua` + `rime_ice.schema.yaml` 的 `engine/processors` 在 `ascii_composer` 后加 `- lua_processor@*rime_mode`）：每次初始化/按键后读取 `env.engine.context:get_option("ascii_mode")`，变化时把 `zh`/`en` 写入 `<RimeUserDir>/ime_mode.txt`；返回 `2 (kNoop)` 不拦截按键；`io`/`rime_api` 调用都用 `pcall` 保护。
4. **RimeHint**（`hint/RimeHint.cs` → 编译 `hint/bin/RimeHint.exe`，安装到 `%LOCALAPPDATA%\RimeHint`）：
   - 操作提示条贴候选窗下方，展开/收起/隐藏三态；托盘左键、右键菜单或 API 可重新显示；隐藏时中/英徽标按设置继续显示。
   - 中/英徽标 50×36 圆角：中=蓝（底 231,243,255 / 边 118,172,228 / 字 20,92,164），英=橙（底 255,240,224 / 边 232,160,84 / 字 166,73,8）；候选窗可见时贴其右侧；否则在活动窗口右下角（工作区内钳制）。
   - 设置窗口：提示条三选一、中/英模式指示开关（写 `mode_indicator.txt`）、开机自启勾选（读/尝试写 HKCU Run `RimeHint`）。
   - 命名管道 `\\.\pipe\RimeHint_Control`：`status`、`show`、`expand`、`collapse`、`hide`、`toggle`、`mode on|off`、`settings`、`exit`；`scripts/hint.ps1` PowerShell 封装（另有 `start`、`restart`、`autostart-on/off/status`）。

### 9.2 实机验收记录

1. **隔离副本探针（`cand7-lua`）**：无头 `rime.dll` 驱动输入 `nihao`→Shift→英文；`mode` 文件随 `ascii_mode` 在 zh/en 间切换；隔离副本写出的是副本自己的 `ime_mode.txt`，未触碰线上。
2. **真实完整安装**：执行 `scripts/install.ps1 -SourceDir .tmp\research\rime-ice`。
   - 首次被校验失败拦下：`build\default.yaml 中 Shift_L: commit_text 未生效`（实际原因是校验正则未匹配嵌套 YAML，且上游 `default.yaml` 将 `Shift_R` 设为 `noop`）。修正 `default.custom.yaml`（加 `Shift_R: commit_text`）与 `install.ps1` 校验后重跑。
   - 重跑成功：备份 `%APPDATA%\Rime-Backups\rime-user-backup-20261227-004623.zip`；部署 `WeaselDeployer.exe /deploy` 退出码 0，用时 5.1 s；校验输出确认 `build` 产物、`rime_ice` 方案、当时的 `Shift_L/Shift_R: commit_text`、4 条模糊音、Tab/Shift+Tab/Ctrl+C/Ctrl+A 四条键位、`lua_processor@*rime_mode` 均在位；安装 RimeHint 到 `%LOCALAPPDATA%\RimeHint`，注册表 `HKCU\...\Run\RimeHint` 指向该 exe，管道 `status` 返回 `state=expanded; mode=zh; mode_indicator=on; mode_source=rime`。
   - 线上 `default.custom.yaml / rime_ice.schema.yaml / rime_ice.custom.yaml / lua/rime_mode.lua` 与仓库文件哈希一致；`WeaselServer` 仍为 pid 23056（未重启）。
3. **真实记事本 GUI**（安装版 RimeHint PID 32452）：
   - 中文组字 `ceshi`：蓝「中」徽标在候选窗右侧，下方操作提示条展开（`docs/screenshots/gui-08-hint-and-mode-zh.png`，实际截图在 `gui3-25-final-zh-panel.png`）。
   - 组字中按左 Shift：候选消失，「测试」已提交，右下角变橙「英」徽标（`docs/screenshots/gui-09-mode-en.png`）；`hint.ps1 -Action status` 同步显示 `mode=en; mode_source=rime`。
   - 英文模式下输入 `ok` 直出；按右 Shift 回中文，`status` 变 `mode=zh`；继续输入 `nihao` 重新出候选窗和蓝「中」徽标。
   - 设置窗口截图 `docs/screenshots/gui-10-settings.png`（提示条三选一；模式指示、开机自启两项读取 Run 状态后显示勾选）。
   - 提示条状态：`hint.ps1 -Action collapse` 后 `state.txt`=collapsed、`status` 一致；`expand` 恢复 expanded；隐藏后 `state.txt`=hidden 且候选窗仍在、前台不变。

### 9.3 调试过程中放弃的方案与原因

- **低级键盘钩子 `WH_KEYBOARD_LL` 与 `GetAsyncKeyState` 轮询（C# 编译 exe）**：在本维护环境（受控会话）里，编译后的独立 exe 对注入的 Shift 读不到任何事件/状态（hook 回调 0 次；GetAsyncKeyState 始终 0），而 PowerShell 内联 P/Invoke 与 Python 进程可以看到注入键。即便真实硬件可能正常，这种「在应用外自己猜 Shift」的方式也不如直接读取 Rime 引擎选项可靠，故弃用。
- **Python sidecar**：曾实现 `RimeKeys.py/ps1` 作为子进程轮询；在 RimeHint 下启动时无法捕获注入键且管道输出阻塞，放弃并删除相关文件；最终改用 Lua 观测器，不引入 Python 运行依赖。

### 9.4 权限/限制与回滚

- 受控会话里由编译 exe 写 `HKCU\...\Run` 与启动文件夹均被拒绝（`UnauthorizedAccessException`；子进程 powershell/reg/schtasks 同样被拒），而 bash 启动的 PowerShell `Set-ItemProperty` 可写。因此开机自启由 `install.ps1` / `scripts/hint.ps1 -Action autostart-on/off/status` 负责；RimeHint 设置窗口的勾选在拒绝时会气泡提示改用 `hint.ps1 -Action autostart-on`。该对话框写注册表的路径在普通桌面会话未验证。
- 回滚 Rime：`rollback.ps1 -BackupZip "$env:APPDATA\Rime-Backups\rime-user-backup-20261227-004623.zip"`；新增词典/`rime_ice*` 不自动删除。RimeHint 独立卸载：`hint.ps1 -Action autostart-off`、`hint.ps1 -Action exit`，确认退出后删除 `%LOCALAPPDATA%\RimeHint`。
- RimeHint 为 GPL-3.0 原创辅助工具，仅 Windows + .NET Framework 4.x；无代码签名；不注入键盘、不联网，只读 `ime_mode.txt` 并监听本机管道。中/英徽标只在启用 `rime_ice` 方案时更新（旧方案不加载观测器）。
- 未在另一台干净机器上验收；多显示器混合 DPI、托盘右键菜单逐项点击与设置写自启的成功路径未系统验证。

## 十、2026-12-27 收尾第三轮（历史过程）：Shift 原样上屏字母、浮标默认关闭、用户词典管理

> **历史说明**：本节 Shift `commit_code` 与用户词典管理仍然有效；但 **10.2 的“浮标默认关闭”已被第十一节取代**——用户实际使用后反馈中/英浮标仍在且无输入框时也有提示挡字，最终版已彻底删除中/英浮标、设置项、`mode-on/off` API、空闲预览与托盘气泡。保留本节作为迭代过程记录。

第二轮部署后你实际使用又提了三点：① `shita` 组字时按 Shift 你要的是输出 `shita` 然后全部输入英文，而不是输出第一个候选「是他」；② Windows 任务栏输入法图标本来就有中/英标注，不需要在输入栏旁/窗口角落再加中/英浮标；③ 输入习惯学习与词库配置功能是否已有。本轮据此收敛成最终状态。

### 10.1 Shift：`commit_text` → `commit_code`

- **根因**：第二轮把「切英文并保持」实现成 `commit_text`（先提交当前中文候选再切英文），功能测试全绿但语义与用户预期不符。librime `ascii_composer` 原生 `commit_code` 会把已敲编码原样提交再置 `ascii_mode=true`（源码 `ascii_composer.cc` 的 `CommitAndReset` 分支），正好对应「`shita` → `shita`」。
- **最终配置** `config/default.custom.yaml`：`Shift_L: commit_code`、`Shift_R: commit_code`（两个都显式设置，避免上游 `default.yaml` 的 `Shift_R: noop` 覆盖）。在线 `%APPDATA%\Rime\default.custom.yaml` 与 `build/default.yaml` 已同步并通过部署校验。切回中文/空格选字/退格/Esc 等其它 Rime 行为不变；长按≥500ms 不切换仍是引擎规则。
- **8 条隔离断言全部通过**（[`commitcode-probe.json`](commitcode-probe.json)，脚本 [`../scripts/shift_behavior_test.py`](../scripts/shift_behavior_test.py)）：
  - `shita` / `nihao` / `nihaoshijie` / `nihaox{backspace}` 在左 Shift 后分别原样上屏 `shita` / `nihao` / `nihaoshijie` / `nihao`，随后英文直通、结束为英文；
  - 右 Shift 在 `shita{shift_r}hello world` 上同样原样上屏 `shita`；空闲 Shift 切英/再 Shift 回中正常；回到中文输入 `shijie` 可出候选并提交「世界」。
- **76 条候选回归**：同份 76 条用例在打包后的 live 隔离副本复跑 → 见 [`../bench/results/verify-commitcode-live.json`](../bench/results/verify-commitcode-live.json)：Top1 **75/76（98.68%）**、首屏 **76/76（100%）**、MRR **0.9934**、平均名次 1.01、平均击键 8.25；唯一非 top1 仍为 `zishi → 知识` 第 2（首屏内）。此次只改 `ascii_composer`，词库与模糊音未变。
- **真实记事本验收**（安装版 RimeHint PID 28884；截图 [`gui-11-commitcode-zh-shita.png`](screenshots/gui-11-commitcode-zh-shita.png)、[`gui-12-commitcode-after-shift-shita.png`](screenshots/gui-12-commitcode-after-shift-shita.png)、[`gui-13-commitcode-english-direct.png`](screenshots/gui-13-commitcode-english-direct.png)、[`gui-14-commitcode-right-shift-zhongguo.png`](screenshots/gui-14-commitcode-right-shift-zhongguo.png)）：
  1. 输入 `shita` → 候选「1.是他 2.是她 3.使他 4.是它 5.使它」，蓝「中」浮标在右侧，下方提示条展开。
  2. 按左 Shift → 候选消失，正文新增 **`shita`**（不是「是他」），右下角变橙「英」浮标，提示条隐藏；接着实际键入 `hello world` → 正文落 `shitahello world`，仍为英文。
  3. 再按 Shift 回中文，输入 `nihao` → 候选正常（「你好」…）；空格提交「你好」。
  4. 输入 `zhongguo` → 按右 Shift → 正文原样新增 `zhongguo`，仍为英文；继续输入 ` done` 直出；最后再按 Shift 回中文（status `mode=zh; mode_source=rime`）。
  5. 测试文件（记事本保存并回读；副本见 [`smoke-commitcode-output.txt`](smoke-commitcode-output.txt)）最终 3 行为：`是hello world你好拟好` / `测试` / `shitahello world你好zhongguo done`（前两行为更早轮次留下的内容；第三行是本轮 commit_code 实测新增），末行与截图及按键日志三者一致。
- **说明**：这组截图拍摄时（commit_code 验收阶段）可选浮标仍处于开启状态（`mode_indicator.txt=on`）；按后来的反馈改为默认关闭后，**没有另拍到无浮标的最新 UI 截图**，最新状态以下节的管道/状态文件回读为准。此期间自动化截图脚本有一轮因记事本被其它窗口遮挡而未取得可用画面，未计作证据。

### 10.2 中/英浮标默认关闭

- **反馈**：Windows 任务栏/托盘输入法图标本身会显示中/英文，不需要额外浮标。
- **改动** [`../hint/RimeHint.cs`](../hint/RimeHint.cs)：`LoadModeIndicator()` 默认值从 `true` 改为 `false`——`mode_indicator.txt` 缺失或内容不是 `on/1/true` 时不显示 `ModeBadgeForm`；设置对话框相应选项默认不勾选，文案注明任务栏已有中/英标注。操作提示条仍在；仍可用 `hint.ps1 -Action mode-on` 或设置勾选重新打开。
- **验证**：重编译 exe（26,624 字节，`hint/bin/RimeHint.exe` 已入库），用临时空目录加 `-SkipHintRun` 验证无 `mode_indicator.txt` 时 `status` 为 `mode_indicator=off`；最终完整重装后 live `hint.ps1 -Action status` 返回 `state=expanded; mode=zh; mode_indicator=off; mode_source=rime`，`%LOCALAPPDATA%\RimeHint\mode_indicator.txt` 为 `off`，安装版进程 PID 52056 运行；`WeaselServer` 仍为 pid 23056（全程未重启）。
- 历史截图 [`gui-08`](screenshots/gui-08-hint-and-mode-zh.png)/[`gui-09`](screenshots/gui-09-mode-en.png) 与 [`gui-10`](screenshots/gui-10-settings.png)（旧文案，浮标仍开启的上一版）保留作为可选功能与设置窗体的视觉记录；当前默认关闭，只有手动 `mode-on` 或勾选后才显示浮标。

### 10.3 最终完整重装

- 最终 `install.ps1` 校验更新为 `Shift_L/Shift_R: commit_code`，并验证 `translator/enable_user_dict` 保留逻辑。
- 重装日志：备份 `%APPDATA%\Rime-Backups\rime-user-backup-20261227-005952.zip`；`WeaselDeployer.exe /deploy` 退出码 0，用时 1.1 s；校验通过（4 条模糊音、左右 `commit_code`、四条候选键位、`lua_processor@*rime_mode`、`rime_ice.custom.yaml` 与 `lua\rime_mode.lua` 在位）；RimeHint 安装到 `%LOCALAPPDATA%\RimeHint`，保留 `mode_indicator.txt=off`，HKCU Run 指向该 exe，管道就绪。

### 10.4 用户词典与输入习惯（已可用）

- **自动学习本来就在生效**：`rime_ice.custom.yaml` 最终显式 `translator/enable_user_dict: true`（`install.ps1` 重装保留现有开关）。`%APPDATA%\Rime\rime_ice.userdb` 在 2026-12-27 00:58 左右实测已有 **250 条、累计提交 524 次**；最高频：的 43、我 31、是 14、你 12、和 10、输入法 8、吗 7、可以 7、输入 6、呢 5。`melt_eng` 与拆字反查不写用户词典；旧 `luna_pinyin.userdb` 保留但不迁移/不合并。
- **新增 [`../scripts/userdict.ps1`](../scripts/userdict.ps1)**（包装 `WeaselDeployer.exe /dict`）：
  - `-Action status`：打印学习开关、各 `*.userdb` 大小/文件数/最近写入、sync 快照条目与累计次数、安装器配置备份列表（注：安装器 zip 不含 userdb/sync）。`list` 列出词典；`export` 导出 TSV `词<TAB>拼音<TAB>次数` 到 `%APPDATA%\Rime-Backups\userdict\rime_ice-<时间戳>.tsv`（可 `-File` 指定）；`backup` 生成 `.userdb.txt` 文本快照并另存副本到同目录。
  - `import -File <tsv>` / `restore -File <快照>`：**合并**语义（只增/取较大次数与权重；负数次数用于标记删除；不清空现有词典）。**不是整库覆盖回滚**；整库回滚只能靠事先在停止写入时手工复制整个 `rime_ice.userdb` 目录。安装器备份 zip 与 `rollback.ps1` 也不回滚用户词典。
  - `learning-off` / `learning-on`：备份原 `rime_ice.custom.yaml` 到 `…\userdict\config-backups\`，改 `translator/enable_user_dict: false/true`，调用 `/deploy`（或 `-SkipDeploy` 演练）并回读 `build/rime_ice.schema.yaml` 与线上 custom 校验；`rime_ice.userdb` 保留。
- **实测**（`WeaselServer` pid 23056 未重启）：
  - `export` 生成 `rime_ice-20261227-005813.tsv`（250 条、524 次）；`backup` 生成 `rime_ice-snapshot-20261227-005815.userdb.txt`（`%APPDATA%\Rime-Backups\userdict\`，用户数据不入库）。
  - 把同份 250 条导出 `import` 回 `rime_ice` 成功；随后再导出为 **251 条/527 次**——多出的是期间真实新选字（非重复膨胀），验证合并语义。
  - `learning-off`：`/deploy` 后 custom 与 build 均为 `translator/enable_user_dict: false`；`learning-on` 后恢复 `true` 并部署回读；全程 userdb 保留。最终 live 重装回读为 `true`。
  - 临时目录验证：原 `rime_ice.custom.yaml` 设为 `false`，`install.ps1 -SourceDir … -SkipDeploy` 覆盖后仍保留 `false`（再也不会被仓库默认 `true` 冲掉）。
- **边界**：自动学习记的是选词频次/自造词，不等于搜狗整句语法模型或云联想；第三方的搜狗 `.scel/.bin` 词库不能直接导入，需先转成 `词<TAB>拼音<TAB>次数` TSV，本仓库未附转换器。因未做整库回滚，`import` 时负数标记或原始库被改需自己预先备份 `rime_ice.userdb`。

### 10.5 本轮遗留边界

- 未验证“把旧 `luna_pinyin.userdb` 迁移/并入 `rime_ice.userdb`”的可行流程；只确认旧库保留在新库之外。
- 未在新的干净用户目录/第二台机器上完整安装验收；`-PlanOnly` 与临时 `-SkipDeploy` 测试已做。
- 浮标默认关闭后的最新 UI 当时未重拍新截图；第十一节已补充彻底删除浮标后的真实记事本验收截图与日志。其余托盘菜单、编辑器通用性、多显示器混合 DPI 限制同第九节。

## 十一、2026-12-27 第四轮（历史过程）：彻底删除中/英浮标、空闲预览与气泡；只在真实输入时显示提示条

### 11.1 反馈与根因

- **用户反馈**：“中文浮标在切换shift的时候怎么还在，在没有输入框的时候，不要有图标和提示，这也会挡住我屏幕上的字。”
- **根因**：第三轮只把可选的 `ModeBadgeForm` 默认值改成关闭，但该功能仍在源码/安装 exe 中且由 `mode_indicator.txt` 控制；旧版托盘/设置/管道 `show` 等操作会调用 `ShowPreviewForFeedback()` 在屏幕右下角强制预览 2.5 秒，隐藏/开机自启失败会调用托盘 `ShowBalloonTip`。因此中/英浮标或预览/气泡仍可能在无候选窗时盖在屏幕文字上。**“默认关闭”不等于“没有浮层”**，对已明确不需要的 UI 必须删除并让状态机里不存在该显示路径。

### 11.2 改动（[`../hint/RimeHint.cs`](../hint/RimeHint.cs)、[`../scripts/hint.ps1`](../scripts/hint.ps1)、[`../scripts/install.ps1`](../scripts/install.ps1)）

- **删除** `ModeBadgeForm`、模式浮标字段/菜单项/设置复选框、`LoadModeIndicator`/`SaveModeIndicator`、`mode_indicator.txt` 读写；`mode on/off/mode-on/mode-off` 管道命令固定返回 `err floating mode badge has been removed`，`hint.ps1` 的合法 `-Action` 列表不再包含它们。
- **删除** `previewUntil`、`ShowPreviewForFeedback()`、所有托盘 `ShowBalloonTip`；托盘左键只展开保存状态，不再短暂弹窗。隐藏/自启失败改用 MessageBox（只在用户主动操作设置时出现）。
- **唯一显示闸门**：`TickNow()`（20ms）中 `showHint = panelVisible && hasPanelRect && !settingsOpen && state != Hidden && IsEditableForeground()`。`panelVisible` 来自枚举/查找可见的 `WeaselPanel`（Weasel 0.18.0 真实候选窗，只在实际组字时可见）；`IsEditableForeground()` 用 `GetGUIThreadInfo` 检查前台线程 `hwndCaret`/`hwndFocus`/GUI_INMOVESIZE，若 Electron/Chromium（GTI 无 caret）等自绘控件则用 `GetClassName` 的宿主类前缀白名单（Chrome_WidgetWin、MozillaWindowClass、ApplicationFrameWindow、CASCADIA_HOSTING_WINDOW_CLASS、ConsoleWindowClass、WindowsForms10.、HwndWrapper、OpusApp、XLMAIN、PPNTP/PowerPnt、Scintilla、RichEdit、SunAwt、Qt5/Qt6、WwG、gdkWindowToplevel 等）兜底。只要不满足，立即 `form.Hide()`；**没有任何 preview 分支**。
- **状态与排障**：`status` 新格式 `state=<expanded|collapsed|hidden>; mode=<zh|en>; mode_source=rime|missing; hint_visible=<on|off>; badge=removed`。`hint_visible` 是当前实际可见性而非保存状态。`rime_mode.lua` 保留为只读观测器（`ime_mode.txt` 仅用于 `mode`/`mode_source` 查询），不再驱动任何 UI。
- **设置窗口**：`SettingsForm` 改为 680×350、仅提示条三选一 + 开机自启复选框 + 灰字说明“只在正在输入（候选窗出现）时显示；无输入时不显示任何浮层。”；无模式浮标选项。最终截图 [`gui-18-settings-no-mode-toggle.png`](screenshots/gui-18-settings-no-mode-toggle.png)。（第一次截到的中间图文案尾部被裁切，未纳入交付；缩短文案重编译后再截为最终图。）
- **安装器**：`install.ps1` 的 RimeHint 步骤复制新 exe、保留 `state.txt`、**删除遗留 `mode_indicator.txt`**、写入开机自启并启动安装版；Rime 配置校验（`Shift_L/Shift_R: commit_code`、4 条模糊音、Tab/Shift+Tab/Ctrl+C/Ctrl+A、`lua_processor@*rime_mode`、`translator/enable_user_dict` 保留）不变。
- 最终编译产物 [`../hint/bin/RimeHint.exe`](../hint/bin/RimeHint.exe) **25,600 字节**，SHA-256 `46248c6f8130efdfe6017401cfc23973b27ad9bb786486ba97007399b1a33d3a`（仓库与 `%LOCALAPPDATA%\RimeHint\RimeHint.exe` 校验一致）。

### 11.3 验收证据（真实记事本 + 状态/窗口枚举 + 安装版）

**真实记事本全过程**（用 `AttachThreadInput` 聚焦记事本的验收脚本，日志归档 [`no-overlay-gui6.log`](no-overlay-gui6.log)，截图 [`gui-15`](screenshots/gui-15-no-badge-zh-candidates.png)…[`gui-17`](screenshots/gui-17-idle-no-overlay.png)）：

1. 启动空闲：`state=expanded; mode=zh; mode_source=rime; hint_visible=off; badge=removed`，顶层可见 RimeHint 窗口 **0**。
2. 输入 `nihao`：候选窗出现；`ime_mode.txt=zh`，`hint_visible=on`，可见 RimeHint **仅 1 个**：HintForm `(63,643,826,677)`（763×34 提示条）。同轮辅助截图显示候选窗 + 下方操作提示条，**无中/英徽标**。
3. 按左 Shift：正文原样提交 `nihao`（不是「你好」），`ime_mode.txt=en`，`hint_visible=off`，可见 RimeHint **0**。随后键入 `hello world` 直出，仍无任何浮层。
4. 再按 Shift 回中文输入 `shita`：候选「是他/是她/使他/是它/使它」+ 提示条 `(240,618,1003,652)`，`hint_visible=on`，仍无徽标 → [`gui-15-no-badge-zh-candidates.png`](screenshots/gui-15-no-badge-zh-candidates.png)。
5. 按左 Shift：正文原样落 **`shita`**，`mode=en; hint_visible=off`，可见 RimeHint **0**，无徽标、无提示条 → [`gui-16-no-badge-after-shift-raw-shita.png`](screenshots/gui-16-no-badge-after-shift-raw-shita.png)。测试最终行 `nihaohello worldshita` 与按键序列一致。
6. Ctrl+S 保存后：窗口标题无星号、桌面空闲，`mode=zh; hint_visible=off`，可见 RimeHint **0** → [`gui-17-idle-no-overlay.png`](screenshots/gui-17-idle-no-overlay.png)；保存文本 4 行为 `是hello world你好拟好` / `测试` / `shitahello world你好zhongguo done还有` / `nihaohello worldshita`。

**设置窗口与 API**（仓库 exe 实测）：

- `hint.ps1 -Action settings` 打开 680×350 设置框，截屏 `gui-18` 显示新文案完整、无中/英模式选项；`PostMessage WM_CLOSE` 关闭后无可见窗口，状态正常。
- 仓库 exe：`show/collapse/expand/toggle/hide/status` 全部返回新格式；空闲时 `hint_visible=off`、可见窗口 0。`hint.ps1 -Action show` 后等待仍不出现任何窗口；直接连管道 `mode on` → `err floating mode badge has been removed`。

**最终安装（2026-12-27 01:18 本地，日志 [`install-no-overlay.log`](install-no-overlay.log)，其中本机用户名路径已脱敏为 `%APPDATA%` / `%LOCALAPPDATA%`）**：

- 执行 `scripts/install.ps1 -SourceDir <固定的 rime-ice 1b6b7d8f 目录>`：备份 `%APPDATA%\Rime-Backups\rime-user-backup-20261227-011830.zip`（87,779,107 字节，含已安装的 rime-ice 文件）；保留 `translator/enable_user_dict: true`；`WeaselDeployer.exe /deploy` 退出码 0、1.1 s；校验输出确认 build 编译产物、rime_ice 方案、`Shift_L/Shift_R: commit_code`、4 条模糊音、四条候选键位、`lua_processor@*rime_mode` 均在位。
- 安装后：`%LOCALAPPDATA%\RimeHint\RimeHint.exe`（25,600 字节，SHA 与仓库一致）运行，PID **48536**；`WeaselServer` 仍为 PID **23056** 未重启；`state.txt=expanded` 保留；`mode_indicator.txt` 不存在（安装器已删除）；HKCU Run `RimeHint` = `"%LOCALAPPDATA%\RimeHint\RimeHint.exe"`。
- 安装版管道：`hint.ps1 -Action status` → `state=expanded; mode=zh; mode_source=rime; hint_visible=off; badge=removed`；空闲枚举可见 RimeHint 窗口 `[]`、可见 `WeaselPanel` `[]`；`show` 命令后 sleep 1.5s 再查仍 `hint_visible=off`；`hide` → `state=hidden; hint_visible=off`，`show` → `state=expanded; hint_visible=off`。直连管道 `mode on` → `err floating mode badge has been removed`；`hint.ps1 -Action mode-on` 被 PowerShell ValidateSet 拒绝（退出码非 0）。
- 安装后的 RimeHint 是最终编译产物；`gui-15…18` 截自提交给它的同一份代码的前一次编译，之后只缩短了设置说明文字并重编译（行为代码未变），已用仓库/安装 exe SHA 相同及安装版管道状态交叉核对。

### 11.4 边界与回滚

- 只在 Windows 11 + Weasel 0.18.0、单显示器 150% DPI、记事本实测；Electron/Chromium 宿主（如 DSH 输入框）曾在开发中观察到候选窗出现时短暂显示提示且停止输入后自动隐藏，但未作新的逐应用截图矩阵。极端自绘输入框既无 `hwndCaret/hwndFocus` 又不在类白名单时，提示条可能不显示（不影响打字）；不会反向导致空闲误显示。
- 托盘右键菜单逐项鼠标点击、设置窗口内「开机自动启动」写入失败 MessageBox 的视觉路径未逐项验收；开机自启写入由 `install.ps1`/`hint.ps1 -Action autostart-on/off/status` 负责并已回读 Run 值。
- Rime 侧回滚用 `scripts/rollback.ps1 -BackupZip "$env:APPDATA\Rime-Backups\rime-user-backup-20261227-011830.zip"`；RimeHint 侧用 `hint.ps1 -Action autostart-off`、`-Action exit` 后删除 `%LOCALAPPDATA%\RimeHint`。旧版 `mode_indicator.txt` 已被删除，重装不会恢复浮标。

## 十二、2026-12-27 第五轮（最终状态）：关闭小狼毫原生「中/英」状态通知，提示条只挂真正候选窗

### 12.1 用户反馈与根因

- **用户反馈**：用户贴图并说「在这种时候也不要有」：截图正文正在输入（例如 `是s`），候选词列表并未出现，但旁边仍有一个白色方块「中」状态图标，下方还跟着 RimeHint 操作提示条。用户要求这种状态也不要出现任何图标或提示。
- **根因一（原生通知）**：这个白底「中」不是 RimeHint 已删除的蓝/橙模式徽标，而是小狼毫原生 `show_notifications` 机制在切换中/英时显示的状态通知。本地检出的 Weasel 0.18.0 源码中：`RimeWithWeasel/RimeWithWeasel.cpp` 的 `_UpdateShowNotifications` 读取 `show_notifications`；`WeaselUI/StandardLayout.cpp` 的 `ShouldDisplayStatusIcon()` 在 `((status.ascii_mode && !inline_preedit) || !composing || !aux.empty())` 时为真，`StandardLayout` 会把窗口设成只放一个状态图标的尺寸（`STATUS_ICON_SIZE = GetSystemMetrics(SM_CXICON)`，150% DPI 下约 43–64px 见方）。
- **根因二（RimeHint 误挂）**：上一轮 RimeHint 的闸门只判断 `WeaselPanel` 是否可见 + 有可编辑焦点。小狼毫这种 icon-only 状态通知也使用同一个 `WeaselPanel` 窗口类，于是 RimeHint 把它误当候选窗，在它旁边挂了操作提示条。需要同时关闭原生通知，并在 RimeHint 里明确排除 icon-only 小窗，而不是依赖默认隐藏某个提示。

### 12.2 改动

- 新增 [`../config/weasel.custom.yaml`](../config/weasel.custom.yaml)（随 lib 一起在通用部署中生效）：

  ```yaml
  patch:
    # 关闭小狼毫自带的中/英切换状态图标与通知（任务栏图标已有中/英）
    show_notifications: false
  ```

  部署后回读 `%APPDATA%\Rime\build\weasel.yaml`：第 487 行左右 `show_notifications: false`；同文件 `show_notifications_time: 1200` 保留但不再触发通知。
- [`../hint/RimeHint.cs`](../hint/RimeHint.cs) 的 `TickNow()`：显示条件增加真正候选窗的尺寸门槛 `pr.Width >= 180 && pr.Height >= 70`；icon-only 状态通知窗只有 43–64px 见方，被排除。条件仍保留 `!settingsOpen && state != HintForm.StateHidden && IsEditableForeground()`。最终 exe **25,600 字节**，SHA-256 `6576b9d789dab65873b0f37250a83c1eaacf22a2f4b3ea1fa7484d65d7ac8710`。
- [`../scripts/install.ps1`](../scripts/install.ps1)：覆盖文件清单增至 4 个 YAML 配置（多 `weasel.custom.yaml`）；`Test-WeaselDeployment` 增加 `build/weasel.yaml` 中 `^\s*show_notifications:\s*false\b` 的校验；脚本另新增 `rime_ice.custom.yaml` 学习开关保留（上一轮已有），不改 `*.userdb` / `sync`。脚本保持 UTF-8 BOM + CRLF，AST 解析 0 错。
- 仓库文件仅这 3 个源码改动；未改任何 C++/librime、不重启 `WeaselServer`（部署由官方 `WeaselDeployer /deploy` 完成其正常重载）。

### 12.3 实机验证（无干扰的干净一轮）

**测试方式**：用内置 Python + DPI-aware Win32 API，AttachThreadInput 将记事本（hwnd 18222516）设为前台；测试过程中不启动 PowerShell `hint.ps1 status`（它可能抢前台），直到恢复原前台并结束输入后再查一次状态。每次用 `EnumWindows` 查 RimeHint 进程（PID 44964）与 `WeaselPanel` 的可见顶层窗口及矩形。

| 步骤 | 中文/英文引擎模式 | 可见的 RimeHint 窗口 | 可见的 WeaselPanel | 说明 |
|---|---|---|---|---|
| 启动空闲 | zh | `[]` | `[]` | 无任何提示/图标 |
| 键入 `nihao` 组字 | zh | 1 个：`WindowsForms10...` pid 44964 `(63, 699, 826, 733)` 763×34 操作提示条 | `WeaselPanel` pid 35408 `(63, 374, 319, 693)` 256×319 | 真正候选窗 + 下方提示条，无徽标/无原生「中」icon-only 窗 |
| 按 Shift 后 0.35 s | en | `[]` | `[]` | 原样上屏 `nihao`，无任何浮层 |
| 按 Shift 后 1.55 s | en | `[]` | `[]` | 英文空闲仍零浮层 |
| 空闲再按 Shift 回中文，20 ms 采样连续 1.8 s | zh | `[]` | `[]`（记录：`WeaselPanel visible during idle en->zh shift (1.8s): []`） | 原生 `show_notifications: false` 生效：再也不会弹出白色方块「中」/「英」图标；RimeHint 也不会借机挂提示条 |
| 结束恢复前台后 | zh | `[]` | （不再采） | `hint.ps1 -Action status` → `state=expanded; mode=zh; mode_source=rime; hint_visible=off; badge=removed` |

原始测试输出摘要保存于 [`no-native-notify-gui7.log`](no-native-notify-gui7.log)。之前一轮在测试中误调用 PowerShell `status` 抢走了记事本焦点，导致枚举到一个 256×321 的无关面板，那一轮丢弃、不计入验收；上表是修正测试脚本后的干净重跑。

### 12.4 边界、部署与回滚

- **边界**：只实测 Windows 11 + Weasel 0.18.0 + 150% 单屏 + 记事本；其他应用/多屏未做逐应用矩阵。提示条依赖真正 `WeaselPanel` 矩形 ≥180×70；极大字号/异常 DPI 若把真正候选窗缩到小于该阈值，提示条不会出现（不影响候选与打字），也不会反过来在空闲时出现。`weasel.custom.yaml` 只设 `show_notifications: false`，不改变候选窗外观（配色/字体）；如用户原先有其它 `weasel.custom.yaml` 补丁，安装备份保留原文件，需自行对照合并。
- **部署（2026-12-27 01:28 本地实际执行）**：`scripts/install.ps1 -SourceDir <固定的 rime-ice 1b6b7d8f 目录>` 退出码 0，日志 [`install-no-native-notify.log`](install-no-native-notify.log)（本机用户名/绝对路径已脱敏）。先生成备份 `%APPDATA%\Rime-Backups\rime-user-backup-20261227-012820.zip`；保留了 `translator/enable_user_dict: true`；覆盖 `default.custom.yaml`、`rime_ice.schema.yaml`、`rime_ice.custom.yaml`、`weasel.custom.yaml` 与 `lua/rime_mode.lua`；`WeaselDeployer.exe /deploy` 退出码 0、2.1 s；校验 build 编译产物、`rime_ice` 方案、`Shift_L/Shift_R: commit_code`、4 条模糊音、四条候选键位、`lua_processor@*rime_mode`、`show_notifications: false` 全部通过。安装日志显示启动新 RimeHint 后 `state=hidden; mode=zh; mode_source=rime; hint_visible=off; badge=removed`（沿用之前保留的 `state.txt=hidden`，并非由本次反馈新设的默认值；因此目前连组字提示条也不弹出，想启用候选下方提示可执行 `hint.ps1 -Action show`）。
- **部署后只读核对**：`%APPDATA%\Rime\weasel.custom.yaml` 与仓库 `config/weasel.custom.yaml` SHA-256 同为 `cf326c0bdeffd6b6bf80d2cb2985942fdab26e9b8c839b35e90c9d381433bcdf`，`build/weasel.yaml` 第 487 行为 `show_notifications: false`；`%LOCALAPPDATA%\RimeHint\RimeHint.exe` 与仓库 `hint/bin/RimeHint.exe` SHA-256 同为 `6576b9d789dab65873b0f37250a83c1eaacf22a2f4b3ea1fa7484d65d7ac8710`；安装版进程 PID 51032（2026-12-27 01:28:34 启动），`HKCU\Software\Microsoft\Windows\CurrentVersion\Run\RimeHint` 为 `"%LOCALAPPDATA%\RimeHint\RimeHint.exe"`，目录内只有 exe 与 `state.txt=hidden`，不再生成 `mode_indicator.txt`；`WeaselServer` 仍 PID 23056 未重启。
- **回滚**：Rime 侧可从本次安装备份中恢复原 `weasel.custom.yaml` 再部署，或解压整个备份（`rollback.ps1`）；RimeHint 侧用 `hint.ps1 -Action autostart-off`、`-Action exit` 后删除 `%LOCALAPPDATA%\RimeHint`。用户词典（`rime_ice.userdb`、`sync`）不在安装备份内，回滚脚本也不动它们。
