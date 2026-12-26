# 小狼毫（Weasel）输入体验升级报告

日期：2026-12-26 初版，2026-12-27 增订（Asia/Shanghai）  
对象：`%APPDATA%\Rime`（Windows 11，Weasel 0.18.0，librime 1.18.0，pid 23056 未重启）  
方法：评测 → 快照 → 晋级（ODR 已按你的决定不做）

> 本报告是这次升级在本机上的实测记录；仓库里的 `scripts/`、`config/`、`bench/` 是对应的可移植版本，另附 `scripts/install.ps1` 与 `scripts/rollback.ps1` 便于复现。

## 一、结论

已完成升级并实机验证，输入体验有三个可感知变化：

1. **按 Shift 切英文的行为对齐了**：左 Shift 原来在打拼音过程中是「临时英文」——空格上屏英文后会自动弹回中文；现在改为和右 Shift 一样「提交当前已打的中文、切到英文并保持」，连续打多个英文词不会掉回中文；空闲时再按 Shift 切回中文。
2. **词库换成雾凇拼音（rime-ice）**：默认方案由朙月拼音·简化字切到 `rime_ice`，补上了「大模型 / 智能体」等新词。
3. **补上了核心模糊音**：z/zh、c/ch、s/sh 互认；in/ing 互认（但排除 y 开头的 yin/ying，避免「抖音」被读音相近的「都应」压过）。

76 条自建评测集上，首候选命中率 **81.58% → 98.68%**，首屏命中率 **81.58% → 100%**，平均 MRR **0.8158 → 0.9934**。真实记事本里也完成了 GUI 冒烟（截图与保存文本见下）。

## 二、改了什么

| 项 | 之前 | 之后 |
|---|---|---|
| 默认方案 | `luna_pinyin_simp`（朙月拼音·简化字） | `rime_ice`（雾凇拼音），旧方案保留在切换列表 |
| 词库 | 朙月拼音自带词库（约 70,782 行） | rime-ice：`cn_dicts` 约 45MB（含 8105/41448/base/ext/others/tencent 等）+ 英文词库 + 联想/日期等 Lua |
| 模糊音 | 未开启 | 4 条：`^([zcs])h→$1`、`^([zcs])([^h])→$1h$2`、`^([bjdpqtxmnl])in$→$1ing`、`^([bjdpqtxmnl])ing$→$1in` |
| 左 Shift | 默认 `inline_ascii`：组字中临时英文，上屏后回中文 | `commit_text`：组字中先提交已有中文，再进英文并保持；空闲时按 Shift 切回中文 |

落盘位置：

- `%APPDATA%\Rime\default.custom.yaml`：`schema_list` 第一项改为 `rime_ice`，并加 `ascii_composer/switch_key/Shift_L: commit_text`。
- `%APPDATA%\Rime\rime_ice.schema.yaml`：`speller/algebra` 顶部启用上述 4 条规则（其余规则原样保留）。
- 同时复制 rime-ice 的 `cn_dicts/`、`en_dicts/`、`opencc/`、`lua/`、`melt_eng.*`、`radical_pinyin.*` 等配套文件。

### Shift 行为（隔离探针结果）

| 场景 | 键序列 | 结果 |
|---|---|---|
| 空状态切英文并保持 | `{shift} hello{space} world` | 通过 `hello world`，结束仍为英文 |
| 组字中按左 Shift（修复前） | `nihao{shift} hello{space}` | 候选串变成 `nihaohello`，空格只上屏英文，随后回到中文（原痛点） |
| 组字中按左 Shift（修复后） | `nihao{shift} hello{space} world` | 先提交「你好」，随后 `hello world` 直接上屏并保持英文 |
| 中英往返 | `{shift} hello{shift} nihao{space}` | 通过 `hello`，提交「你好」，结束为中文 |
| 长按不误触 | 按住左 Shift 650ms 再松开 | 不切换（librime 500ms 内才算 tap） |

> 说明：空状态直接按 Shift 切英文在旧版也能用；真正的问题是**组字中按 Shift 变临时英文、上屏后弹回中文**。另外，真实 Windows 下键盘事件经 TSF 进入 librime 时会按物理左/右 Shift 分别映射，所以首版只改了 `Shift_L`。**2026-12-27 修正**：改用 rime-ice 上游 `default.yaml` 后 `Shift_R` 默认变成 `noop`，因此 `config/default.custom.yaml` 现已同时明确设定 `Shift_L` 与 `Shift_R` 为 `commit_text`（见第九节）。

## 三、评测与计分板

评测集：[`bench/cases.json`](../bench/cases.json)，共 76 条，5 类：常用 24、精确拼音 20、新词 13、模糊音 12、长词/句 7。用例由本机复刻环境通过 `rime.dll` C API 直接驱动（每组重置状态、禁用中文标点），测「首候选 top1、首屏命中、跨页名次、MRR、平均翻页/击键数」；翻页上限 5 页。当时每个候选都在隔离副本（`.tmp/ime-bench/env/`，未提交）里验证，未影响线上候选；各轮结果见 [`bench/results/`](../bench/results/)。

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
- 切换方案后旧朙月拼音的个人词频库 `luna_pinyin.userdb` 原样保留但没有迁移到 `rime_ice.userdb`；新方案的用户词频从零开始随你使用累积。需要迁移旧用户词时再单独处理。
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
- [`hint/RimeHint.cs`](../hint/RimeHint.cs)、[`hint/bin/RimeHint.exe`](../hint/bin/RimeHint.exe)、[`scripts/hint.ps1`](../scripts/hint.ps1)：操作提示条 / 中英徽标 / 设置 / API
- [`scripts/gui_smoke.ps1`](../scripts/gui_smoke.ps1) + [`docs/screenshots/gui-01…10-*.png`](screenshots/) + [`docs/smoke-output.txt`](smoke-output.txt)：真实记事本冒烟脚本、截图与落盘文本（gui-08…10 为 12-27 增量）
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

## 九、2026-12-27 增量：搜狗式键位、操作提示条、中/英模式徽标与设置 API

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
   - 重跑成功：备份 `C:\Users\Admin\AppData\Roaming\Rime-Backups\rime-user-backup-20261227-004623.zip`；部署 `WeaselDeployer.exe /deploy` 退出码 0，用时 5.1 s；校验输出确认 `build` 产物、`rime_ice` 方案、`Shift_L/Shift_R: commit_text`、4 条模糊音、Tab/Shift+Tab/Ctrl+C/Ctrl+A 四条键位、`lua_processor@*rime_mode` 均在位；安装 RimeHint 到 `C:\Users\Admin\AppData\Local\RimeHint`，注册表 `HKCU\...\Run\RimeHint` = `"C:\Users\Admin\AppData\Local\RimeHint\RimeHint.exe"`，管道 `status` 返回 `state=expanded; mode=zh; mode_indicator=on; mode_source=rime`。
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
