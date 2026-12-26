# 第三方组件、版本与许可说明

本仓库是一个**第三方非官方配置包**，不是 DeepSeek 官方项目，也不隶属于 Weasel、Rime 或雾凇拼音项目。本仓库不包含 Weasel / librime 的二进制或源码；安装脚本只是下载固定版本的开源词库并在本地调用你已安装的小狼毫部署器。

## 本仓库许可

- 本仓库整体以 **GNU General Public License v3.0** 发布，许可证全文见根目录 [`LICENSE`](LICENSE)。除下文列出的上游内容外，`hint/`（RimeHint 的 C# 源码与由其编译的 exe）、`config/rime_ice.custom.yaml`、`config/lua/rime_mode.lua`、`scripts/hint.ps1` 及 2026-12-27 更新的脚本与文档均为本仓库原创，同样以 GPL-3.0 提供。
- 其中 [`config/rime_ice.schema.yaml`](config/rime_ice.schema.yaml) 修改自 GPL-3.0-only 的雾凇拼音 schema，因此该文件及含有其衍生物的本仓库必须继续以 GPL-3.0 分发。脚本、文档和评测数据同样以 GPL-3.0 提供。

## 雾凇拼音 rime-ice

- 上游：<https://github.com/iDvel/rime-ice>
- 许可证：**GPL-3.0 (only)**（见上游 README 与仓库内 `LICENSE`；许可证全文已复制为本仓库的 `LICENSE`）
- 本仓库锁定的版本：commit `1b6b7d8f02889df9a7fb17e6597bcb4b3835c8f9`（2026-12-23，`dict(cn): 增改词汇 (#1662)`）
- 安装器默认下载地址：<https://codeload.github.com/iDvel/rime-ice/zip/1b6b7d8f02889df9a7fb17e6597bcb4b3835c8f9>
  - zip 字节数：16,948,746
  - zip SHA-256：`c06d86bb818d9f47f4697f24165586c8d79970daf2dc9c38f817c603e07df652`
  - 解压后顶层唯一目录：`rime-ice-1b6b7d8f02889df9a7fb17e6597bcb4b3835c8f9/`
- **仓库本身不打包 rime-ice 的文件**；`install.ps1` 在安装时下载上述固定归档、校验 SHA-256 后复制其词典与配置文件到你的 Rime 用户目录。
- 上游原始 `rime_ice.schema.yaml`（未修改）的 SHA-256 为 `ec4b0dd02ac287f53fe401f315cde648913eb60bb8cf8d9a8a613d1eb4f9698b`。
- **本仓库的修改**：[`config/rime_ice.schema.yaml`](config/rime_ice.schema.yaml) 以该原始文件为基础，仅在 `speller/algebra` 顶部启用了 4 条模糊音并附注释；其余内容与上游一致：
  - `derive/^([zcs])h/$1/`
  - `derive/^([zcs])([^h])/$1h$2/`
  - `derive/^([bjdpqtxmnl])in$/$1ing/`
  - `derive/^([bjdpqtxmnl])ing$/$1in/`

## 小狼毫 Weasel 与 librime

- 上游：<https://github.com/rime/weasel>（Weasel / 小狼毫），<https://github.com/rime/librime>（Rime 输入法引擎），<https://rime.im/>
- 许可证：GPL-3.0（Weasel 源码树中的 `LICENSE.txt`）
- 本仓库未包含其源码或二进制（Weasel 内置的 `WeaselDeployer.exe` / `rime.dll` 由你的本机安装提供）；`hint/RimeHint.exe` 是用系统自带的 .NET Framework `csc.exe` 从本仓库 [`hint/RimeHint.cs`](hint/RimeHint.cs) 编译的原创辅助程序，不使用第三方库。`install.ps1` / `rollback.ps1` 仅调用你本机 `WeaselDeployer.exe /deploy`，评测脚本通过 `ctypes` 读取你本机安装的 `rime.dll` 的公开 C API。
- 实测环境：Weasel 0.18.0、librime 1.18.0、Windows 11（版本与路径见 [docs/REPORT.md](docs/REPORT.md)）。

## 名称与商标声明

- “DeepSeek”“小狼毫”“Weasel”“Rime”“雾凇拼音 / rime-ice” 等名称仅用于**说明修改来源或所基于的项目**，不表示 DeepSeek 官方或上述上游项目对本仓库的认可、赞助或背书。
- 本仓库是社区个人维护的配置包；上游项目的问题请反馈给对应上游，本仓库只对自己新增的配置、脚本与文档负责。

## 本仓库原创内容

- `scripts/` 下的安装/回滚/评测/探针/冒烟/提示条控制脚本、`hint/` 下的 RimeHint 源码与编译产物、`config/rime_ice.custom.yaml`、`config/lua/rime_mode.lua`、`bench/cases.json` 与 `bench/results/`、`docs/` 下的报告与截图由本仓库（DeepSeek 协助，2026-12-26 至 2026-12-27）生成，按 GPL-3.0 提供，不附带任何明示或暗示的担保。
