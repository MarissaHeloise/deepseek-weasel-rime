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

> **历史说明**：本轮落地的 `commit_text`（组字按 Shift 先提交中文）与默认显示中/英浮标，随后被用户反馈修订为 `commit_code`（原样上屏字母）、浮标默认关闭，最终在 §11 **彻底删除浮标与所有空闲浮层**；§9 保留当时的过程与证据，最新状态见 §11。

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

## 10. 第三轮回馈修订：先按用户语义校正判据，再晋级（2026-12-27 稍晚，历史过程）

> **历史说明**：本节的 `commit_code` 与用户词典/学习开关测试仍有效；但 10.1 表中“浮标默认关闭、`mode-on` 可重开”的结论已被第四轮实际使用反馈推翻并在 §11 删除——**默认关闭不等于没有浮层**：旧版的托盘/设置预览、托盘气泡与可选模式徽标仍会挡字。最新状态与验收见 §11。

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

## 11. 第四轮实际使用反馈：不需要的 UI 要删除，不能只“默认关闭”；显示闸门对齐真实输入态（2026-12-27，历史过程）

§10 把中/英浮标改成默认关闭，但用户实际使用时仍看到中文浮标与提示在无输入框时挡字。根因是旧版仍保留 `ModeBadgeForm`，且托盘左键/设置/show 等会触发右下角 2.5 秒预览、写入失败会弹托盘气泡；只改默认值无法让这些显示路径消失。这轮把方法补成：**否定的体验需求（不要某类提示/图标）要验证所有显示路径都被删除或关闭，而不是只验证默认值。**

### 11.1 反馈 → 验收判据

| 反馈 | 根因/取舍 | 改动 | 可测判据 |
|---|---|---|---|
| 任务栏已有中/英标注，切换 Shift 时仍看到“中”浮标；不需要额外浮标 | 旧版保留 `ModeBadgeForm` 与 `mode_indicator.txt`；默认关闭只是隐藏，不是删除 | 删除 `ModeBadgeForm`、设置选项、模式菜单项、`mode on/off` API；`install.ps1` 删除遗留 `mode_indicator.txt`；`rime_mode.lua` 仅保留为只读状态源 | `status` 含 `badge=removed`；管道 `mode on` 返回 `err floating mode badge has been removed`；`hint.ps1 -Action mode-on` 非法（退出码非 0）；安装目录无 `mode_indicator.txt` |
| 没有输入框的时候不要有图标和提示，会挡住屏幕文字 | 旧版 `ShowPreviewForFeedback()` 在无候选窗时右下角预览 2.5 秒；托盘 `ShowBalloonTip` 也会弹出 | 删除所有 preview 分支与气泡；提示条只允许在候选窗可见 + 可编辑前台（GTI caret/focus 或宿主类白名单）时 `MoveAndShow`，否则立即 `Hide`；托盘左键/show 只改保存状态 | 空闲时 `hint_visible=off` 且顶层可见 RimeHint 窗口数=0；执行 `show` 后 1.5 秒仍为 0；输入 `nihao`/`shita` 有候选时仅出现 HintForm 一个窗口（不含徽标）；按 Shift/空格上屏后立即 0 个可见 RimeHint 窗口；无候选窗时无任何屏幕坐标的浮窗 |
| 设置也应反映新行为 | 旧设置窗含无用的模式复选框与旧说明 | SettingsForm 改为三选一 + 开机自启；说明“只在正在输入（候选窗出现）时显示；无输入时不显示任何浮层。” | 截图 `gui-18` 文案完整且无模式选项；`settings` 打开/关闭不抢输入法的候选显示 |

### 11.2 实现与实测（证据链）

- **实现**：[`../hint/RimeHint.cs`](../hint/RimeHint.cs) `TickNow()` 的唯一显示条件是 `panelVisible && hasPanelRect && !settingsOpen && state != Hidden && IsEditableForeground()`；`IsEditableForeground()` 通过 `GetGUIThreadInfo` 的 caret/focus 或宿主类白名单判断（Electron/Chromium 等 GTI 无 caret 的宿主用类名兜底）。因为小狼毫的 `WeaselPanel` 本身只在实际组字时出现，这个闸门直接绑定真实输入态，不再靠键盘钩子或猜测。
- **真实记事本状态/窗口枚举 + 截图**（日志 [`no-overlay-gui6.log`](no-overlay-gui6.log)）：
  - 空闲：`mode_source=rime; hint_visible=off; badge=removed`，可见 RimeHint=0。
  - 输入 `nihao`：`mode=zh`，`hint_visible=on`，可见 RimeHint=1 `[(63,643,826,677)]`（HintForm 763×34），无徽标；
  - 按左 Shift：正文落 `nihao`（非「你好」），`mode=en`，`hint_visible=off`，可见 RimeHint=0；后续 `hello world` 直出，仍为 0；
  - 切回中文输入 `shita`：候选 + 提示条 `[(240,618,1003,652)]`，无徽标 → [`gui-15`](screenshots/gui-15-no-badge-zh-candidates.png)；
  - 再按 Shift：正文原样落 `shita`，`mode=en; hint_visible=off`，可见 RimeHint=0 → [`gui-16`](screenshots/gui-16-no-badge-after-shift-raw-shita.png)；
  - 保存后空闲：窗口标题无修改星号，`mode=zh; hint_visible=off`，可见 RimeHint=0 → [`gui-17`](screenshots/gui-17-idle-no-overlay.png)。
- **API 与设置**：`status` 返回 `state=...; mode=...; mode_source=...; hint_visible=on|off; badge=removed`；空闲 `hint_visible=off` 精确反映窗口不可见；`show` 命令只改状态，无预览；直连管道 `mode on` 返回移除错误；设置窗口 680×350 仅提示条三选一 + 开机自启，最终截图 [`gui-18`](screenshots/gui-18-settings-no-mode-toggle.png)。（首次截图曾发现说明文案尾部被裁切，缩短文案重编译后再验收；被裁切的中间图不纳入交付。）
- **最终完整重装**（[`install-no-overlay.log`](install-no-overlay.log)，提交前的同一份脚本与 exe）：备份 `rime-user-backup-20261227-011830.zip`；`WeaselDeployer /deploy` 退出码 0（1.1 s），全部 Rime 校验通过；RimeHint 25,600 字节安装到 `%LOCALAPPDATA%\RimeHint`（SHA-256 与仓库 exe 同为 `46248c6f8130efdfe6017401cfc23973b27ad9bb786486ba97007399b1a33d3a`），`state.txt=expanded` 保留，`mode_indicator.txt` 删除，HKCU Run `RimeHint` 指向安装版（PID 48536 运行），`WeaselServer` 仍为 PID 23056 未重启。安装后空闲 `show` → sleep 1.5s → `hint_visible=off`、可见 RimeHint=0；`hide` → `state=hidden`，`show` → `state=expanded; hint_visible=off`；`hint.ps1 -Action mode-on` 被拒绝，管道 `mode on` → `err floating mode badge has been removed`。

### 11.3 方法教训与边界

- **“默认关闭”不是“没有”**：对否定性需求，单元测试要断言窗口类/显示路径不存在，集成验收要枚举真实顶层窗口并检查坐标、可见性，状态文件只能作辅证。
- **模拟状态不等于真实可见**：`state=expanded` 是保存的偏好，不代表当前有浮窗；必须同时报告 `hint_visible` 并从 OS 枚举可见窗口，避免把“状态已展开”误当“屏幕上有东西”。
- **前台/输入框判定必须基于引擎与系统真实值**：`WeaselPanel` 可见 + GTI caret/focus（对无 caret 的 Electron 等用类白名单）比键盘钩子/轮询键状态可靠；本项目早先尝试全局钩子在受控会话读不到注入键，最终未采用。
- **测试证据要互证且清理历史残留**：交付只用无旧徽标的 `gui-15…18` 与最终日志；`gui-08…14` 明确标为历史可选功能，旧 `mode_indicator.txt` 由安装器清理。截图曾遇到其它窗口遮挡/裁切，均重拍后才入库。
- **限制**：单显示器 150% DPI、Weasel 0.18.0 + 记事本实测；托盘右键各菜单项逐项点击、设置窗内自启失败 MessageBox、浏览器/Office/终端等全面板矩阵未逐项验证；极端自绘输入框若既无 GTI caret/focus 又不在类白名单，提示条可能不显示，但不会在空闲时误显示。详见 [REPORT.md](REPORT.md) 第十一节。

## 12. 第五轮：可见的同名窗口不等于候选窗；原生通知也要从配置层关掉（2026-12-27，最终状态）

### 12.1 反馈 → 判据 → 根因

- **反馈**：用户截图并说「在这种时候也不要有」：正文正在输入 `是s`，没有候选词列表，却同时出现一个白色「中」方块和下方操作提示条。新判据：**只有真实候选列表出现时，才允许有 RimeHint 提示条；空闲或仅模式通知时，原生与自建都不允许有任何可见图标/提示。**
- **根因一**：白色「中」是小狼毫**原生**的切换通知，不是 RimeHint 的旧徽标。Weasel 源码 `WeaselUI/StandardLayout.cpp` 的 `ShouldDisplayStatusIcon()` 在 `((status.ascii_mode && !inline_preedit) || !composing || !aux.empty())` 时把 `WeaselPanel` 画成单图标窗，`STATUS_ICON_SIZE = GetSystemMetrics(SM_CXICON)`（150% DPI 下 43–64px 见方）；`RimeWithWeasel.cpp` 的 `_UpdateShowNotifications` 由 `show_notifications` 控制。之前只删 RimeHint 徽标并没有关这个原生源。
- **根因二**：RimeHint 旧闸门用 `WeaselPanel` 窗口类 + 可见 + 可编辑焦点，足以命中正常候选，但把同类的 icon-only 状态窗也当真候选，导致提示条挂在它旁边。仅修 RimeHint 或仅关原生通知都不够：前者仍会弹原生「中」，后者仍可能让提示条误挂其它可见小窗。

### 12.2 实现

- 原生侧：新增 [`../config/weasel.custom.yaml`](../config/weasel.custom.yaml)，只写 `show_notifications: false`；通过官方 `WeaselDeployer /deploy` 让 Rime 生成 `build/weasel.yaml`（实测 `show_notifications: false`）。不回滚、不修改自定义配色，不用重启 `WeaselServer`。
- RimeHint 侧：`TickNow()` 的显示条件改为 `panelVisible && hasPanelRect && pr.Width >= 180 && pr.Height >= 70 && !settingsOpen && state != Hidden && IsEditableForeground()`。`WeaselPanel` 仍是必要条件，但 icon-only 通知窗被尺寸下限排除；配合原生开关关闭，两层独立兜底。
- 安装器：`$OverlayFiles` 加入 `weasel.custom.yaml`，部署校验新增 `build/weasel.yaml` 的 `show_notifications: false`；仍保留 `rime_ice.custom.yaml` 的学习开关，不碰 `*.userdb`/`sync`。提示条状态 `state.txt` 不动；本轮 live 保留此前 `hidden`，因此最终安装后提示条也不会在候选时自动出现（想启用可 `hint.ps1 -Action show`）。

### 12.3 验证判据与证据

| 判据 | 方法 | 实测 |
|---|---|---|
| 原生通知关闭 | 回读 `weasel.custom.yaml` 哈希 + `build/weasel.yaml` 关键字 | 仓库与 `%APPDATA%\Rime` 哈希相同；build 第 487 行 `show_notifications: false` |
| 组字时提示条仍只挂真实候选 | 真实记事本输入 `nihao`，枚举可见 RimeHint 与 `WeaselPanel` 矩形 | 提示条 763×34；`WeaselPanel` 256×319；无 icon-only 小窗、无徽标/原生字块 |
| Shift 后立即全隐 | 按 Shift 后 0.35 s 与 1.55 s 各枚举一次 | 两次均可见窗口 `[]`，引擎 `en` |
| 空闲切中/英不出任何图标或提示 | 不输入，按 Shift 切英再切回中文；20 ms 采样连续 1.8 s | `WeaselPanel` 可见记录 `[]`；最终 `mode=zh; hint_visible=off; badge=removed` |
| 新安装版可部署且保持 | 新 `install.ps1` 完整跑一次并回读 exe/自启/状态 | 退出 0；部署 2.1 s 校验全过；安装版 PID 51032，exe 与仓库 SHA 相同，Run 指向安装版，state=hidden |

- 测试脚本注意：第一轮在组字过程中调用 PowerShell `hint.ps1 status`，PowerShell 抢了前台，枚举到 256×321 的无关面板，该轮作废；改为先 AttachThreadInput 聚焦记事本、不在过程中启动任何抢焦点进程、恢复原前台后再查状态，干净重跑得到上表结果。原始日志 [`no-native-notify-gui7.log`](no-native-notify-gui7.log)、安装日志 [`install-no-native-notify.log`](install-no-native-notify.log)、详细记录 [REPORT.md](REPORT.md) 第十二节。

### 12.4 方法教训与边界

- **同名/同类窗口不一定同角色**：一个系统控件类可以承载候选、状态图标、通知等多种布局；判据要加上业务几何特征（真正候选的宽高下限），并用真实窗口枚举交叉验证，而不是看到类名就当成输入态。
- **自建 UI 退场后要追到原生来源**：只删自己的徽标仍可能看到“看起来像自己”的图标；沿截图尺寸/样式追到 Weasel 源码与 `show_notifications` 才找到真正源头。配置层优先，不改上游二进制。
- **“无输入时零浮层”要测切换动作本身**：空闲稳定态本来就可能无窗口；必须在空闲时实际按 Shift 切英/回中并高频采样窗口枚举，才能发现 icon-only 通知。
- **最终 live 状态**：提示条 `state=hidden`（保留自此前用户态），所以当前连组字提示条也不显示；这是比“只挂真实候选”更保守的本机状态，可用 API 打开。若希望安装器默认也关闭提示条，可后续把 `LoadState()` 默认值改为 hidden，但本次未改源码默认，仅如实记录 live 状态。
- **未测/限制**：Weasel 0.18.0 + Windows 11 + 150% 单屏 + 记事本实测；其它应用/显示器、极大字号下真正候选窗小于 180×70 的极端布局未测；不涉及修改上游 Weasel/librime 二进制。
