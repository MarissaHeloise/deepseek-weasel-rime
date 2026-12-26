# DEEPSEEK 修改的小狼毫 RIME 输入法

> **非官方第三方修改**：本仓库是 **DeepSeek 于 2026-12-26 协助修改并实测**的 Weasel（小狼毫）Rime 配置升级包。名字里的 “DeepSeek” 只说明修改来源；本仓库**不是** DeepSeek 官方产品，与 DeepSeek 官方无关。Weasel、librime、雾凇拼音（rime-ice）版权归各自作者所有，本仓库按 **GPL-3.0** 开源。

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)
![Platform: Windows](https://img.shields.io/badge/Platform-Windows%2010%2F11-lightgrey)
![Weasel: 0.18.0](https://img.shields.io/badge/Tested%20with-Weasel%200.18.0-green)

一句话：**在小狼毫 0.18.0 上，用雾凇拼音替换朙月拼音，开启 4 条核心模糊音，并把「打拼音途中按左 Shift」改成先提交已有中文、再保持英文直出。** 在 76 条自建输入评测里，首候选命中从 **81.58% → 98.68%**，首屏命中从 **81.58% → 100%**。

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
| 左 Shift | `inline_ascii`：组字中是临时英文，上屏后弹回中文 | `commit_text`：组字中先提交已有中文，再切英文并保持；空闲时按 Shift 切回中文（与右 Shift 一致） |

只覆盖两个 Rime 用户配置文件（[`config/default.custom.yaml`](config/default.custom.yaml)、[`config/rime_ice.schema.yaml`](config/rime_ice.schema.yaml)），并复制雾凇拼音的词典和配套文件。**没有改 Weasel / librime 的源码，也没有改 `weasel.custom.yaml`（外观保持原样）。**

### 关于 Shift 的准确说明

- 旧版**空闲时**按 Shift 本来就能切英文；真正的痛点是：**正在打拼音（组字）时按左 Shift**，librime 的 `inline_ascii` 会把你带进“临时英文”，这时打 `hello world` 空格上屏，下一句又弹回中文。
- 改成 `Shift_L: commit_text` 后，左 Shift 与原本就是 `commit_text` 的右 Shift 行为一致：先把当前候选/已组好的中文提交上屏，切到英文，并**跨词保持**英文，直到你再按一次 Shift 回中文。
- 长按 Shift ≥ 500ms 不会切换（librime 只把 500ms 内的短按算作切换）；这是引擎自带行为，实测 650ms 长按不误触。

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
- Windows 自带的 PowerShell 5.1 即可；不需要 Python（Python 只用于复测评测器）。
- 默认安装需要访问 GitHub 下载固定版本的 rime-ice（约 17MB，脚本会校验 SHA-256）；访问不畅时可用 `-Archive` 指定本地已下载的包。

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
4. 复制雾凇拼音的词典/配套文件（`cn_dicts`、`en_dicts`、`opencc`、`lua`、`melt_eng.*`、`radical_pinyin.*` 等），再覆盖本仓库的 `config/rime_ice.schema.yaml` 与 `config/default.custom.yaml`。不改 `weasel.custom.yaml`。
5. 调用 `WeaselDeployer.exe /deploy` 重新部署，并检查编译产物、默认方案与规则是否真的落到 `build/`。

> **注意**：安装会覆盖你的 `default.custom.yaml`（原文件已在第 3 步备份）。如果你自定义过 `schema_list` 或其它补丁，安装后请对照备份手动合并。`default.custom.yaml` 中本仓库保留了 `rime_ice` 与朙月的六个旧方案；其他额外方案需自行加回。

常用参数：

| 参数 | 作用 |
|---|---|
| `-PlanOnly` | 只打印计划，不改文件 |
| `-Archive <zip>` | 用本地下载好的 rime-ice zip（仍需匹配固定 commit 的 SHA-256） |
| `-SourceDir <dir>` | 用已解压的上游 rime-ice 目录（应为本仓库锁定的版本） |
| `-WeaselDir <dir>` | 手动指定小狼毫安装目录 |
| `-RimeUserDir <dir>` | 手动指定 Rime 用户目录（默认 `%APPDATA%\Rime`） |
| `-BackupDir <dir>` | 手动指定备份目录（默认 `%APPDATA%\Rime-Backups`） |
| `-SkipDeploy` | 只复制文件，不运行 WeaselDeployer（适合演练/排障） |

如果默认安装卡在下载，可先在浏览器下载这个固定版本的 zip 再安装：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -Archive .\rime-ice-1b6b7d8f02889df9a7fb17e6597bcb4b3835c8f9.zip
```

> 本仓库的发布调试记录：`-PlanOnly`、临时目录 `-SkipDeploy` 安装（含默认下载路径与固定 SHA-256 校验、`-SourceDir` 离线路径）、备份压缩包成员（确认跳过 `*.userdb`）、回滚解压、隔离副本基准复测均已在本机跑通。本机 2026-12-26 的线上部署是在封装脚本之前用同一组文件手工完成的（见 [docs/REPORT.md](docs/REPORT.md)）；安装器的 `WeaselDeployer /deploy` 环节与线上手工部署用的是同一个部署器，但整套脚本尚未在另一台干净机器上独立验收过，首次使用建议先看 `-PlanOnly` 输出。

## 回滚

每次 `install.ps1` 都会生成备份；用 `rollback.ps1` 恢复（自动定位 Weasel 并重新部署）：

```powershell
# 备份文件名以实际生成的为准
powershell -ExecutionPolicy Bypass -File .\scripts\rollback.ps1 `
  -BackupZip "$env:APPDATA\Rime-Backups\rime-user-backup-20261226-234954.zip"
```

- `rollback.ps1` 会把备份解压覆盖回 `%APPDATA%\Rime`，然后运行 `WeaselDeployer.exe /deploy`；`-SkipDeploy` 只解压不部署。
- 备份只包含安装前的用户配置文件（以及原有的 rime-ice 文件，如果有）；备份会原样恢复你的 `default.custom.yaml`。
- 安装新增的 `cn_dicts/`、`en_dicts/`、`opencc/`、`lua/`、`rime_ice*` 等文件**不会**被自动删除——恢复旧 `default.custom.yaml` 后它们不再被引用，不影响旧方案；如需彻底清理可手动删除。
- 若回滚后界面仍显示新方案，退出当前组字状态，重启托盘里的「小狼毫算法服务」（或注销/重新登录）。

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

### 仓库结构

```
deepseek-weasel-rime/
├─ README.md
├─ LICENSE                     # GPL-3.0
├─ THIRD_PARTY_NOTICES.md
├─ config/
│  ├─ default.custom.yaml      # schema_list 首项 rime_ice + Shift_L: commit_text
│  └─ rime_ice.schema.yaml     # 雾凇拼音 schema，仅加 4 条模糊音
├─ scripts/
│  ├─ install.ps1              # 固定版本下载校验 → 备份 → 复制 → 部署 → 校验
│  ├─ rollback.ps1             # 恢复备份并重新部署
│  ├─ bench.py                 # 76 条用例评测器
│  ├─ rime_probe.py            # rime.dll ctypes 探针 / 按键脚本
│  └─ gui_smoke.ps1            # 真实记事本 GUI 冒烟（会抢占前台）
├─ bench/
│  ├─ cases.json               # 76 条用例
│  └─ results/                 # baseline / 各候选的 JSON 结果
└─ docs/
   ├─ REPORT.md                # 完整实测报告
   ├─ METHOD.md                # 「评测—快照—晋级」方法（鱼的可测场景 v1）
   ├─ smoke-output.txt         # GUI 冒烟最终落盘文本
   └─ screenshots/             # 7 张实机截图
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

不会。`weasel.custom.yaml` 原样保留；只替换候选词来源与键位行为。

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

## 许可证与致谢

- 本仓库以 **GPL-3.0** 发布（`LICENSE`）。修改版 schema 来自 GPL-3.0-only 的雾凇拼音，须沿用 GPL-3.0。
- [rime/weasel](https://github.com/rime/weasel)（小狼毫，GPL-3.0）、[rime/librime](https://github.com/rime/librime)（GPL-3.0）、[iDvel/rime-ice](https://github.com/iDvel/rime-ice)（雾凇拼音，GPL-3.0）及 [Rime 输入法项目](https://rime.im/) 的各位作者。详细版权与固定版本信息见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
- 名字与描述里的 “DeepSeek”“小狼毫”“Rime”“雾凇拼音” 仅用于说明修改来源与所基于的项目；本仓库不代表 DeepSeek 官方，也不代表上述上游作者背书。
- 维护者：[@MarissaHeloise](https://github.com/MarissaHeloise)。欢迎 issue / PR，但请注意这是个人维护的配置包，上游引擎问题请反馈给对应项目。
