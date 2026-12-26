# 评测 — 快照 — 晋级（鱼的可测场景方法 v1）

日期：2026-12-26 · 首个真实场景：小狼毫输入体验升级（见 [REPORT.md](REPORT.md)）

目标：让「改配置 / 改技能 / 改提示词 / 换插件」这类会改变体验的改动，不再靠感觉说「更好用了」，而是有一套**可复测、可回滚、可审计**的最小闭环。ODR 类重量级自进化框架暂不引入；先把这套轻量方法跑通。

## 0. 适用与不适用

- 适用：输入方案、词库、模糊音、快捷键；鱼的提示词/技能/规则、插件配置、检索参数等「能定义固定任务集和可计算判据」的改动。
- 不适用：目标本身说不清、无法稳定复现、或失败代价不可逆且没有快照的场景——先把场景改造成可测，再进入流程。

## 1. 冻结基线（Before）

1. 给现状留快照：正确排除运行中会锁定的文件，例如 Rime 的 `*.userdb`、`sync`；备份必须可解压、记录文件数/字节数/SHA-256 或清单（本次：`backup/rime-user-backup-20261226-234050.zip`，28 文件、26MB）。
2. 记录环境：版本、进程、架构、路径、时间。例：Weasel 0.18.0 / librime 1.18.0 / Windows 11 / schema `luna_pinyin_simp`。
3. 先测基线，再动任何东西；基线分数与失败样例一起留档（本次 62/76，知道丢在「新词」和「模糊音」）。

## 2. 冻结评测集（Rubric）

1. 用例 = 输入 + 期望 + 分类；从真实使用痛点出发，同时放**正例**和**反例/守卫用例**（例：模糊音要测 `zongwen→中文`，也要测 `zishi`、`douyin` 这类可能被模糊规则带偏的词）。
2. 规模先小后大：本次 76 条（常用 24 / 精确 20 / 新词 13 / 模糊音 12 / 长词句 7）。每条用例写清楚「期望是什么」；评分口径冻结后不要中途换。
3. 指标：首候选命中 top1、首屏命中 first_page（5 候选内）、任意页命中 found、MRR、平均名次、平均击键/翻页数。行为类断言（如 Shift 行为）另列断言表，不混入 top1 分数。
4. 防过拟合：本次为了快速闭环，同一套 76 条同时用于迭代与验收，且加过 20 条精确拼音守卫；后续扩到真实语料时，应留一份**未参与调参的 hold-out 集**只用于晋级判定。分数只用于同集对比，不外推成普适准确率。

## 3. 隔离候选（Candidate）

1. 每个候选一份独立目录/独立副本（本次 `env/cand*`），只评隔离副本，不先动线上；共享同一评测器和同一用例 SHA。
2. 每轮只改一个有假设的变量：
   - `cand1-shift`：只改 Shift 键位语义（行为断言，不进 76 条分数）；
   - `cand2-ice`：只换词库 → 新词 11/13→13/13，模糊音不动；
   - `cand3-ice-fuzzy`：开 4 条原始模糊音 → 模糊音 0/12→11/12，但带出「抖音」副作用；
   - `cand4-ice-fuzzy2`：加白名单修副作用 → 抖音回第 1，模糊音仍 11/12 首候选、12/12 首屏。
3. 失败实验也要留档（cand4A/B 漏 `$1` 导致规则不生效），不要只记成功路径。
4. 用确定性接口做批量评测（本次直接 ctypes 调 `rime.dll`，每条用例重置状态、禁用中文标点），真实 GUI 只做冒烟验收；避免把 UI 鼠标操作当成可重复的计分器。

## 4. 晋级闸门（Promotion Gate）

同时满足才允许上真实环境：

- [ ] 整体 top1 严格高于基线（本次 81.58% → 98.68%，+17.1pp）
- [ ] 首屏命中不降且达到目标（81.58% → 100%）
- [ ] 守卫分类不回归（常用 24/24、精确 20/20、长词句 7/7 保持满分）
- [ ] 已知副作用有记录、可解释、可接受（`zishi→知识` 首屏第 2，记为残留，不隐瞒）
- [ ] 行为断言通过（Shift 四场景 + 长按不误触）
- [ ] 回滚快照已验证可读（zip 内原 `default.custom.yaml` 已回读）

本次候选：**cand4-ice-fuzzy2 晋级**（75/76 top1，76/76 首屏，MRR 0.9934，平均名次 1.01）。

## 5. 快照与晋级动作（Deploy）

1. 晋级前再确认快照存在、大小与内容可读；记录回滚命令。
2. 用工具自身的部署入口（本次 `WeaselDeployer.exe /deploy`，退出码 0、12.1s），**不杀用户服务、不重启宿主**；本次 WeaselServer 全程 pid 23056。
3. 部署后核对产物，而不是看「命令成功」：编译产物存在（`rime_ice.prism.bin / reverse.bin / table.bin`）、实际生效配置里出现新 schema 和 `Shift_L: commit_text`、线上 schema 含 4 条规则。
4. 真实环境冒烟：记事本里输入 `nihao`→Shift→`hello world hello`→Shift→`nihao`→空格→`zongwen`→`damoxing`→`jingtian`；候选窗截图 7 张；Ctrl+A/C 剪贴板回读与保存的 [`smoke-output.txt`](smoke-output.txt) 一致；测试后保存并关闭窗口，不留前台记事本。
5. 写计分板与报告：结论、改动、前后表格、失败/边界、回滚、产物索引。

## 6. 回滚

- 环境类改动：恢复快照（本次 zip 内含原 `default.custom.yaml`）并重新部署；移除本次新增的 `rime_ice*`、`cn_dicts/`、`en_dicts/`、`opencc/`、`lua/` 等（若选择回退而非覆盖）。
- 记录类改动（鱼的规则/技能）：保留上一版副本或 git 回退，并在 24 小时内用同一评测集复测确认恢复。

## 7. 映射到鱼

- **输入法场景**就是鱼的第一份可测场景台账：基线、候选、闸门、快照、报告、回滚都留了档，`bench/results/` 与 git 历史是审计线索，`scripts/bench.py` 可在隔离副本上重跑同一份 `bench/cases.json` 做对比。
- 同样的骨架可以直接套到鱼的其它自我改动：例如改一条行为规则/技能说明 → 用固定的 20 条真实对话任务做人工/自动评分 → 通过才写入长期规则，否则只留在候选并归档失败原因。关键是先把「怎么算更好」写死，再改东西；没评测、没快照就不晋级。
- 本次跳过 ODR（open-dream-rsi）：不安装、不启用，保留为以后需要重框架时的备选。

## 8. 已知局限

- 76 条为手写小样本；未做真实语料统计，未测长句、方言、英文混输的大量样本。
- 本轮未单独留 hold-out；加过 exact 20 条守卫，但最佳候选也参与了这 76 条的选择。
- 只启用了 4 条核心模糊音；n/l、f/h、en/eng、an/ang 等会重新洗牌，未评测不开。
- 旧 `luna_pinyin.userdb` 个人词频未迁移到 `rime_ice.userdb`。
- 分数是「首候选命中」，不等于主观顺手；最终以你连续使用几天后的体感为准，若觉得某类候选变差，用同一套用例加一条回归样例再调。

## 9. 第二轮升级：把主观体验抱怨转成可测行为（2026-12-27，历史过程）

第一轮用 76 条候选集解决了「选词准不准」，但第二轮你提出的三点都不在 top1 分数里：候选键位不熟、按 Shift 后不知道现在是中文还是英文（只能再按一次试）、找不到控制操作提示的入口。这轮把方法从「候选命中率」扩展到**可观察的交互状态**。

> **历史说明**：本轮落地的 `commit_text`（组字按 Shift 先提交中文）与默认显示中/英浮标，随后被用户反馈修订为 `commit_code`（原样上屏字母）与浮标默认关闭；§9 保留当时的过程与证据，最新状态与新增的用户词典测试见 §10。

### 9.1 需求 → 判据（每条抱怨先写成可检验的断言）

| 你的反馈 | 可测判据 | 证据 |
|---|---|---|
| Tab 应像搜狗一样在候选间移动，翻页另有其键 | 候选打开时 Tab 逐项下移、Shift+Tab 上移、空格提交高亮项；Ctrl+C/A 翻页；**没有候选菜单时 Ctrl+C/A 不被拦截** | 隔离探针断言 + 真实记事本原生扫描码按键；截图与操作序列见 [REPORT.md](REPORT.md) 第九节 |
| 按 Shift 后不清楚是中文还是英文，老要按两次确认 | 按 Shift 后徽标颜色与字必须反映 Rime 引擎的 `ascii_mode`，空态/组字中都一样；再输入英文直接进正文 | 读 `%APPDATA%\Rime\ime_mode.txt`，`hint.ps1 -Action status` 的 `mode` 与 `mode_source`，真实记事本截图 `gui-08/09` |
| 操作提示应能收起/隐藏，输入法设置里应有打开隐藏入口 | 候选时展开/收起/隐藏三种状态可切换并持久化；候选消失不抢焦点；可用本机 API 命令控制；设置窗口提供同样开关 | 真实鼠标点击 + `state.txt` 回读；`hint.ps1` 管道命令矩阵；截图 `gui-10` |

### 9.2 用权威信号，而不是加一个猜测器

最初尝试用全局键盘钩子 / 轮询 `GetAsyncKeyState` 在 RimeHint 里自己推断 Shift 是否切换：在我们的受控测试会话里，编译后的 RimeHint 对注入的 Shift 完全读不到状态（PowerShell/Python 独立进程可以），导致徽标永远停在「中」。这既说明推断器会被运行环境影响，也暴露出它天然可能和引擎真实状态不一致（长按、Caps、自动复位等）。

改为**只读观测引擎**：在 `rime_ice.schema.yaml` 的 `engine/processors` 中 `ascii_composer` 之后注册 `lua_processor@*rime_mode`；`lua/rime_mode.lua` 在初始化和每次按键后读 `env.engine.context:get_option("ascii_mode")`，有变化就把 `zh` / `en` 写入 Rime 用户目录的 `ime_mode.txt`；函数返回 `2 (kNoop)` 不拦截按键。隔离副本验证不再写线上文件；线上验证 `mode_source=rime`，Shift 前后 `mode=zh → en → zh` 与真实输入一致。**判据来自产生状态的同一个引擎**，RimeHint 只负责显示。

### 9.3 API 与设置先做行为测试，再做替代入口

1. 机器可测的接口：命名管道 `RimeHint_Control` 一行命令一行响应，`status / show / hide / collapse / expand / toggle / mode on|off / settings / exit`；PowerShell 封装 `scripts/hint.ps1`。
2. 状态持久化：`state.txt`、`mode_indicator.txt` 写 exe 同目录；隐藏时徽标仍显示（除非模式指示单独关闭）。
3. 失败路径照实留档：受控会话里 RimeHint 自己写 `HKCU\...\Run`、写启动文件夹、起子进程都被拒绝（`UnauthorizedAccessException`），而 PowerShell 写 HKCU Run 正常，所以开机启动项交给安装器与 `hint.ps1 -Action autostart-on/off/status`，设置窗口只诚实显示状态并在写入失败时提示；不绕过权限硬写。

### 9.4 回滚与再验收

- Rime 配置：`install.ps1` 安装前 zip 备份 `%APPDATA%\Rime-Backups\rime-user-backup-20261227-004623.zip`；回滚用 `rollback.ps1 -BackupZip <zip>`，然后重启小狼毫算法服务/注销验证。
- RimeHint：独立于 Rime，用 `hint.ps1 -Action autostart-off`、`-Action exit`，确认进程退出后删除 `%LOCALAPPDATA%\RimeHint`。
- 一轮部署后复核：`build` 编译产物和时间戳、线上 3 个 yaml + lua 与仓库文件哈希一致、WeaselServer 原进程 pid 23056 未动、真实记事本最终状态 `mode=zh`、徽标与提示条位置截图。

### 9.5 仍待补的验证

- 没在另一台机器/全新用户目录复验安装器与开机自启；设置窗口写 `HKCU Run` 的真实桌面路径未验证（脚本写入已验证）。
- 提示条/徽标仅在单屏 150% DPI、Notepad 中实测；多屏混合 DPI、其它应用（含全屏/管理员窗口）未系统验证。
- 托盘右键菜单逐项鼠标点击、设置窗口中「开机自启」写入失败气泡只做了代码级/部分验证。
- 徽标和提示条是新增辅助程序，不是 Weasel 内置设置面板；若以后要并入小狼毫官方设置，需要给 Weasel 提交上游改动并重编译，本轮刻意没有动 C++ 源码。

## 10. 第三轮回馈修订：先按用户语义校正判据，再晋级（2026-12-27 稍晚）

§9 的闸门全绿，但你实际一用就指出两个问题：① 组字 `shita` 时按 Shift 上屏了中文「是他」，而你要的是**原样输出 `shita`、随后全部按英文直出**；② Windows 任务栏输入法图标本来就有中/英标示，不需要额外的浮动徽标；另外问词库/输入习惯学习是否已配好。这轮补上了「验收判据错了，补测试也测不出来」这一课。

### 10.1 反馈 → 改动 → 新判据

| 反馈 | 根因/取舍 | 改动 | 新判据 |
|---|---|---|---|
| 按 Shift 后要输出字母 `shita`，不是第一个候选「是他」 | 上一轮把「切英文」误当成「先上屏当前中文」，选了 `commit_text`；librime 的 `ascii_composer` 本身提供 `commit_code`：提交已打编码并保留英文态 | `default.custom.yaml`：`Shift_L`、`Shift_R` 都改为 `commit_code` | 组字 `shita`/`nihao`/`zhongguo`/`nihaoshijie` 按左右 Shift 均原样上屏已敲字母、不选中文；英文保持；再按 Shift 能回到中文正常组字；退格修正后同样原样上屏 |
| 任务栏已有中/英标记，不需要输入栏旁的额外中/英浮标 | 额外浮标是冗余信息；选项仍有存在价值（放大提示），但**默认应关闭** | `RimeHint.cs` 默认 `modeIndicators=false`（缺省或 off 均不显示）；设置标签标明任务栏已有；live `mode_indicator.txt=off`，可用 `mode-on`/设置重新开启 | 安装后 `hint.ps1 status` 返回 `mode_indicator=off`；干净目录首次启动（无 `mode_indicator.txt`）也不显示浮标；`mode-on → mode-off` 往返可切换 |
| 输入习惯学习与词库配置有没有？ | 引擎默认学习仍在（新库已有数据），但缺管理入口；官方 `/dict` 的导出/备份/导入是合并非回滚 | 新增 `scripts/userdict.ps1` 封装 status/export/backup/import/restore/learning-on/off，并让 `install.ps1` 重装时保留学习开关 | 实证 live userdb 累积；导出 TSV、快照备份往返；故意 `learning-off` → deploy → build `false`，再 `learning-on` → `true`；临时目录安装保留 `false`；文档区分导出/合并/整库回滚 |

### 10.2 新行为断言（8/8）与 76 条回归

新增 [`../scripts/shift_behavior_test.py`](../scripts/shift_behavior_test.py)，与候选命中率分开记分；它只驱动隔离副本里的 `rime.dll`（排除线上 `*.userdb`/`sync`），每条用 `RimeClearComposition` + 复位 ascii 状态隔离：

1. `shita{shift}hello{space}world` → commit `shita`，直通 `hello world`，结束英文；
2. `nihao{shift}hello{space}world` → `nihao`；
3. `shita{shift_r}hello{space}world` → `shita`（右 Shift 等效）；
4. `{shift}hello{space}world`（空闲切英）→ `hello world`，结束英文；
5. `{shift}hello{shift}nihao{space}`（切回中文）→ 直通 `hello`，提交「你好」，结束中文；
6. `nihao{shift}hello{shift}shijie{space}` → `nihao` 上屏，英文 `hello`，回到中文后正常出候选提交「世界」；
7. 长拼音 `nihaoshijie{shift}hello` → `nihaoshijie`；
8. 退格修正 `nihaox{backspace}{shift}hello` → `nihao`。

全部通过后才写报告并部署（结果 [`commitcode-probe.json`](commitcode-probe.json)）。改 Shift 不改词库/模糊音，但仍在同份打包后 live 副本复跑 76 条：[`../bench/results/verify-commitcode-live.json`](../bench/results/verify-commitcode-live.json) 为 top1 75/76（98.68%）、首屏 76/76（100%）、MRR 0.9934，与上一轮持平；唯一非 top1 仍是 `zishi` 排第 2。

真实记事本验收（截图 [`gui-11`](screenshots/gui-11-commitcode-zh-shita.png) / [`gui-12`](screenshots/gui-12-commitcode-after-shift-shita.png) / [`gui-13`](screenshots/gui-13-commitcode-english-direct.png) / [`gui-14`](screenshots/gui-14-commitcode-right-shift-zhongguo.png)）：`shita` 候选 1 是他 → 左 Shift 后正文落 `shita`、右下角已是橙「英」→ 直出 `hello world`；再按 Shift 切中文，`nihao` 候选提交「你好」；`zhongguo` 组字中按右 Shift → 原样落 `zhongguo` 且为英文；继续 `done` 直出。测试时可选浮标仍开启；随后安装最终版保留 `mode_indicator.txt=off`。这组是 commit_code 代码与安装版实测的截图，不是浮动徽标默认关闭后的最新 UI 截图。

### 10.3 用户词典/学习开关测试

用官方 `WeaselDeployer.exe /dict` 在 live 上实测（`WeaselServer` pid 23056 全程未重启）：

- `status`：`rime_ice.userdb` 已累积 **250 条、累计提交 524 次**（前 10 高频：的43、我31、是14、你12、和10、输入法8、吗7、可以7、输入6、呢5），说明自动学习本来就在工作；旧 `luna_pinyin.userdb` 仍在但不共享。
- `export` → `%APPDATA%\Rime-Backups\userdict\rime_ice-20261227-005813.tsv`（2026-12-27 本地实测，TSV）；`backup` → `rime_ice-snapshot-20261227-005815.userdb.txt`（另存副本到同目录；sync 快照）；两者都属用户数据，**不入库**。
- 把同一份 250 条导出 `import` 回 `rime_ice`（合并）后重新导出为 **251 条/527 次**；多出的是测试期间真实新选字，非重复膨胀（验证了 import 的 max/增量语义）。
- `learning-off`：先备份 `rime_ice.custom.yaml`，改 `translator/enable_user_dict: false`，deploy 后 build 也回读为 `false`；`learning-on` 恢复 `true` 并部署回读。全程保留 `rime_ice.userdb`。
- `install.ps1` 临时目录测试：原 custom 里为 `false`，复制新 overlay 后仍保留 `false`，没有被覆盖成 true；最终线上重新部署前备份 `rime-user-backup-20261227-005952.zip`，重装后线上恢复为 `true` 且 `mode_indicator=off`。
- 限制：`import` / `restore` 都是合并（只增/取较大），**不是整库覆盖回滚**；没有自动整库回滚，需事先在停止写入后人工复制整个 `rime_ice.userdb` 目录。搜狗 `.scel` 不能直接导入，需转 TSV。

### 10.4 这一轮的方法论补充

- **判据必须与用户真实语义一致**：上一轮把「按 Shift 后保持英文」实现成「提交中文再切英」，功能自报全绿但语义错了；收到反馈后把具体输入/输出例子（`shita`→`shita`）写进断言，才可作为晋级门。
- **默认值也是行为**：`mode_indicator.txt` 只是 live 状态；新安装目录没有该文件时必须验证默认值。改完源码要重编译、安装后用管道/文件回读，而不是只看设置里取消勾选。
- **测试状态与真实使用分开**：UI 自动化只能作为冒烟，不能替代隔离断言；受控自动化会话里曾出现窗口遮挡/前台变化（截图抓到别的窗口），该次数值未计为证据，报告中只引用有窗名、前台、状态回读或保存文件互证的记录；不把巧合当验证。
- **管理工具先分清语义**：`export/import` 是文本合并，`restore` 也是合并；安装器备份排除被锁的 userdb。文档必须明确「怎么备份」「怎么合并」「怎么真正回滚」，避免用户把 restore 当回滚。
