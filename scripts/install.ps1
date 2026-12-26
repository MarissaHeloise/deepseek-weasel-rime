#Requires -Version 5.1
<#
.SYNOPSIS
  安装「DeepSeek 修改的小狼毫 RIME 输入法」（Windows / 小狼毫 Weasel）。
.DESCRIPTION
  步骤：
    1) 备份当前 Rime 用户目录（跳过 *.userdb、sync，避免锁文件）；
    2) 下载并校验固定版本的 rime-ice（雾凇拼音）归档，复制方案、词库、Lua、OpenCC；
    3) 覆盖本仓库的用户配置：config\default.custom.yaml、config\rime_ice.schema.yaml、
       config\rime_ice.custom.yaml（保留其中已有的输入习惯学习开关）、config\weasel.custom.yaml
       （关闭小狼毫原生中/英切换通知图标），并复制 config\lua\rime_mode.lua；
    4) 调用 WeaselDeployer.exe /deploy 并校验编译产物（方案、模糊音、Shift_L/Shift_R: commit_code、候选键位、模式镜像 Lua、show_notifications: false）；
    5) 安装桌面辅助 RimeHint（操作提示条 + 本地控制 API；无浮动徽标，只在真正候选窗出现时显示，通知/状态图标小窗不挂提示）到
       %LOCALAPPDATA%\RimeHint，注册开机自启并启动（-NoHint 可跳过）。
  需要本机已安装小狼毫（Weasel 0.18.x，自动查找 WeaselDeployer.exe / rime.dll）。
.PARAMETER RimeUserDir
  Rime 用户目录，默认 %APPDATA%\Rime。
.PARAMETER WeaselDir
  小狼毫安装目录（含 WeaselDeployer.exe、rime.dll、data\），默认自动探测。
.PARAMETER BackupDir
  备份目录，默认 %APPDATA%\Rime-Backups。
.PARAMETER Archive
  已下载的 rime-ice 固定版本 zip；不传则从 GitHub 下载并校验 SHA-256。
.PARAMETER SourceDir
  已解压的 rime-ice 固定版本目录（跳过下载；主要用于离线/测试）。
.PARAMETER HintDir
  RimeHint 安装目录，默认 %LOCALAPPDATA%\RimeHint。
.PARAMETER NoHint
  不安装 / 不更新 RimeHint 桌面辅助（只装输入法方案与键位）。
.PARAMETER NoHintAutostart
  安装 RimeHint 但不写 HKCU Run 开机自启（测试或自定义启动方式时用）。
.PARAMETER SkipHintRun
  只复制 RimeHint.exe，不结束旧进程、不启动新进程（测试用）。
.PARAMETER SkipDeploy
  只复制文件，不调用 WeaselDeployer、不校验，也不会安装/启动 RimeHint（测试用；正常安装不要加）。
.PARAMETER PlanOnly
  只打印将要执行的操作，不写任何文件。
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -RimeUserDir C:\temp\rime-test -SourceDir .\rime-ice -SkipDeploy
#>
[CmdletBinding()]
param(
  [string]$RimeUserDir = (Join-Path $env:APPDATA 'Rime'),
  [string]$WeaselDir = '',
  [string]$BackupDir = '',
  [string]$Archive = '',
  [string]$SourceDir = '',
  [string]$HintDir = '',
  [switch]$NoHint,
  [switch]$NoHintAutostart,
  [switch]$SkipHintRun,
  [switch]$SkipDeploy,
  [switch]$PlanOnly
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$RepoRoot = Split-Path -Parent $PSScriptRoot
$OverlayDir = Join-Path $RepoRoot 'config'
$RimeIceCommit = '1b6b7d8f02889df9a7fb17e6597bcb4b3835c8f9'
$RimeIceUrl = "https://codeload.github.com/iDvel/rime-ice/zip/$RimeIceCommit"
$RimeIceZipSha256 = 'c06d86bb818d9f47f4697f24165586c8d79970daf2dc9c38f817c603e07df652'
$RimeIceSchemaSha256 = 'ec4b0dd02ac287f53fe401f315cde648913eb60bb8cf8d9a8a613d1eb4f9698b'

$CopyFiles = @(
  'default.yaml', 'rime_ice.dict.yaml', 'melt_eng.schema.yaml', 'melt_eng.dict.yaml',
  'radical_pinyin.schema.yaml', 'radical_pinyin.dict.yaml',
  'custom_phrase.txt', 'symbols_v.yaml', 'symbols_caps_v.yaml', 't9.schema.yaml',
  'double_pinyin.schema.yaml', 'double_pinyin_abc.schema.yaml',
  'double_pinyin_flypy.schema.yaml', 'double_pinyin_jiajia.schema.yaml',
  'double_pinyin_mspy.schema.yaml', 'double_pinyin_sogou.schema.yaml',
  'double_pinyin_ziguang.schema.yaml'
)
$CopyDirs = @('cn_dicts', 'en_dicts', 'opencc', 'lua')
$OverlayFiles = @('default.custom.yaml', 'rime_ice.schema.yaml', 'rime_ice.custom.yaml', 'weasel.custom.yaml')
$OverlayLua = 'rime_mode.lua'

function Find-WeaselDir {
  param([string]$Hint)
  $cands = @()
  if ($Hint) { $cands += $Hint }
  if ($env:WEASEL_DIR) { $cands += $env:WEASEL_DIR }
  $cmd = Get-Command WeaselDeployer.exe -ErrorAction SilentlyContinue
  if ($cmd) { $cands += (Split-Path -Parent $cmd.Source) }
  $bases = @($env:ProgramFiles, ${env:ProgramFiles(x86)}, 'I:\Rime')
  foreach ($base in $bases) {
    if ($base -and (Test-Path -LiteralPath $base)) {
      $cands += @(Get-ChildItem -LiteralPath $base -Filter 'weasel-*' -Directory -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending | ForEach-Object { $_.FullName })
    }
  }
  foreach ($c in $cands) {
    if ($c -and (Test-Path -LiteralPath (Join-Path $c 'WeaselDeployer.exe')) -and
        (Test-Path -LiteralPath (Join-Path $c 'rime.dll'))) { return $c }
  }
  return $null
}

function Get-RimeIceSource {
  param([string]$Source, [string]$ZipPath)
  if ($Source) {
    $schema = Join-Path $Source 'rime_ice.schema.yaml'
    if (-not (Test-Path -LiteralPath $schema)) { throw "SourceDir 中找不到 rime_ice.schema.yaml：$Source" }
    $h = (Get-FileHash -LiteralPath $schema -Algorithm SHA256).Hash.ToLower()
    if ($h -ne $RimeIceSchemaSha256) {
      throw "SourceDir 不是未修改的 rime-ice 固定版本（schema SHA-256=$h）。请解压 scripts 固定的归档，或改用 -Archive。"
    }
    return (Resolve-Path -LiteralPath $Source).Path
  }
  if ($ZipPath) {
    $zip = (Resolve-Path -LiteralPath $ZipPath).Path
  } else {
    $zip = Join-Path $env:TEMP "rime-ice-$RimeIceCommit.zip"
    if (Test-Path -LiteralPath $zip) {
      $h = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLower()
      if ($h -ne $RimeIceZipSha256) { Remove-Item -LiteralPath $zip -Force }
    }
    if (-not (Test-Path -LiteralPath $zip)) {
      Write-Host "[下载] rime-ice @ $RimeIceCommit（约 16 MB）..."
      try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}
      Invoke-WebRequest -UseBasicParsing -Uri $RimeIceUrl -OutFile $zip
    }
  }
  $h = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLower()
  if ($h -ne $RimeIceZipSha256) {
    throw "rime-ice 归档 SHA-256 不匹配：期望 $RimeIceZipSha256，实际 $h"
  }
  $extract = Join-Path $script:TempRoot 'rime-ice-extract'
  Expand-Archive -LiteralPath $zip -DestinationPath $extract -Force
  $tops = @(Get-ChildItem -LiteralPath $extract -Directory)
  if ($tops.Count -ne 1) { throw "rime-ice 归档目录结构异常（顶层目录数 $($tops.Count)）" }
  $src = $tops[0].FullName
  $h2 = (Get-FileHash -LiteralPath (Join-Path $src 'rime_ice.schema.yaml') -Algorithm SHA256).Hash.ToLower()
  if ($h2 -ne $RimeIceSchemaSha256) { throw "上游 rime_ice.schema.yaml 校验失败：$h2" }
  return $src
}

function New-RimeBackup {
  param([string]$UserDir, [string]$OutDir)
  if (-not (Test-Path -LiteralPath $UserDir)) { return '' }
  $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
  New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
  $outZip = Join-Path $OutDir "rime-user-backup-$stamp.zip"
  $stage = Join-Path $script:TempRoot 'backup-stage'
  New-Item -ItemType Directory -Path $stage -Force | Out-Null
  $items = @(Get-ChildItem -LiteralPath $UserDir -Force | Where-Object {
    $_.Name -notin @('sync', 'backups') -and $_.Name -notlike '*.zip' -and $_.Name -notlike '*.userdb'
  })
  if ($items.Count -eq 0) { return '' }
  foreach ($it in $items) {
    if ($it.PSIsContainer) {
      Copy-Item -LiteralPath $it.FullName -Destination (Join-Path $stage $it.Name) -Recurse -Force
    } else {
      Copy-Item -LiteralPath $it.FullName -Destination (Join-Path $stage $it.Name) -Force
    }
  }
  Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $outZip -Force
  return $outZip
}

function Invoke-WeaselDeploy {
  param([string]$Dir, [switch]$Skip)
  if ($Skip) { Write-Host '[跳过] 未执行 WeaselDeployer /deploy（-SkipDeploy）'; return }
  $exe = Join-Path $Dir 'WeaselDeployer.exe'
  $sw = [Diagnostics.Stopwatch]::StartNew()
  $p = Start-Process -FilePath $exe -ArgumentList '/deploy' -Wait -PassThru -WindowStyle Hidden
  $sw.Stop()
  Write-Host ("[部署] WeaselDeployer.exe /deploy 退出码=" + $p.ExitCode + " 用时=" + [math]::Round($sw.Elapsed.TotalSeconds, 1) + "s")
  if ($p.ExitCode -ne 0) { throw "WeaselDeployer /deploy 失败，退出码 $($p.ExitCode)。可用备份回滚，见 docs/REPORT.md。" }
}

function Install-RimeHint {
  param([string]$TargetDir, [switch]$NoAutostart, [switch]$NoRun)
  $srcExe = Join-Path $RepoRoot 'hint\bin\RimeHint.exe'
  if (-not (Test-Path -LiteralPath $srcExe)) { throw "仓库不完整：缺少 $srcExe（可从 hint\RimeHint.cs 编译，见 README）" }
  if (-not $NoRun) {
    $running = @(Get-Process -Name RimeHint -ErrorAction SilentlyContinue)
    if ($running.Count -gt 0) {
      $running | Stop-Process -Force -ErrorAction SilentlyContinue
      Start-Sleep -Milliseconds 350
    }
  }
  New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
  $dstExe = Join-Path $TargetDir 'RimeHint.exe'
  Copy-Item -LiteralPath $srcExe -Destination $dstExe -Force
  $runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
  if ($NoAutostart) {
    Write-Host '[提示条] 跳过开机自启注册（-NoHintAutostart）'
  } else {
    if (-not (Test-Path -LiteralPath $runKey)) { New-Item -Path $runKey -Force | Out-Null }
    Set-ItemProperty -LiteralPath $runKey -Name 'RimeHint' -Value ('"' + $dstExe + '"')
    Write-Host ('[提示条] 已注册开机自启 HKCU Run\RimeHint = "' + $dstExe + '"')
  }
  if ($NoRun) {
    Write-Host '[提示条] 未启动新进程（-SkipHintRun）'
  } else {
    Start-Process -FilePath $dstExe -WindowStyle Hidden | Out-Null
    $ok = $false
    for ($i = 0; $i -lt 24; $i++) {
      Start-Sleep -Milliseconds 150
      $pipe = $null; $writer = $null; $reader = $null
      try {
        $pipe = New-Object System.IO.Pipes.NamedPipeClientStream('.', 'RimeHint_Control', [System.IO.Pipes.PipeDirection]::InOut)
        $pipe.Connect(400)
        $utf8 = New-Object System.Text.UTF8Encoding($false)
        $writer = New-Object System.IO.StreamWriter($pipe, $utf8, 1024, $true)
        $reader = New-Object System.IO.StreamReader($pipe, [System.Text.Encoding]::UTF8, $false, 1024, $true)
        $writer.AutoFlush = $true
        $writer.WriteLine('status')
        $resp = $reader.ReadLine()
        if ($resp) { Write-Host ('[提示条] ' + $resp); $ok = $true }
      } catch { } finally {
        if ($reader) { $reader.Dispose() }
        if ($writer) { $writer.Dispose() }
        if ($pipe) { $pipe.Dispose() }
      }
      if ($ok) { break }
    }
    if (-not $ok) { Write-Warning 'RimeHint 已复制但未确认启动成功，可运行 scripts\hint.ps1 -Action start 手动启动。' }
  }
  $oldMode = Join-Path $TargetDir 'mode_indicator.txt'
  if (Test-Path -LiteralPath $oldMode) { Remove-Item -LiteralPath $oldMode -Force; Write-Host '[提示条] 已移除旧版 mode_indicator.txt（中/英浮动徽标已取消）' }
  Write-Host ('[提示条] 安装目录 ' + $TargetDir + '；已有的 state.txt 保留不动；不输入时不显示任何浮层。')
  Write-Host ('[提示条] 控制命令：powershell -ExecutionPolicy Bypass -File "' + (Join-Path $RepoRoot 'scripts\hint.ps1') + '" -Action status')
}

function Test-WeaselDeployment {
  param([string]$UserDir)
  $build = Join-Path $UserDir 'build'
  foreach ($f in @('rime_ice.prism.bin', 'rime_ice.reverse.bin', 'rime_ice.table.bin', 'rime_ice.schema.yaml')) {
    if (-not (Test-Path -LiteralPath (Join-Path $build $f))) { throw "校验失败：缺少 build\$f（部署可能未完成）" }
  }
  $bd = Get-Content -LiteralPath (Join-Path $build 'default.yaml') -Raw -Encoding UTF8
  if ($bd -notmatch 'schema:\s*rime_ice') { throw '校验失败：build\default.yaml 首方案不是 rime_ice' }
  if ($bd -notmatch 'Shift_L:\s*commit_code') { throw '校验失败：build\default.yaml 中 Shift_L: commit_code 未生效' }
  if ($bd -notmatch 'Shift_R:\s*commit_code') { throw '校验失败：build\default.yaml 中 Shift_R: commit_code 未生效' }
  $ls = Get-Content -LiteralPath (Join-Path $UserDir 'rime_ice.schema.yaml') -Raw -Encoding UTF8
  if ($ls -notmatch 'derive/\^\(\[zcs\]\)h/\$1/') { throw '校验失败：模糊音 zh→z 规则未出现在线上 schema' }
  if ($ls -notmatch 'derive/\^\(\[bjdpqtxmnl\]\)in\$/\$1ing/') { throw '校验失败：模糊音 in→ing 规则未出现在线上 schema' }
  if ($ls -notmatch 'lua_processor@\*rime_mode') { throw '校验失败：线上 rime_ice.schema.yaml 没有加载 lua_processor@*rime_mode' }
  if (-not (Test-Path -LiteralPath (Join-Path $UserDir 'rime_ice.custom.yaml'))) { throw '校验失败：缺少 rime_ice.custom.yaml' }
  if (-not (Test-Path -LiteralPath (Join-Path $UserDir 'weasel.custom.yaml'))) { throw '校验失败：缺少 weasel.custom.yaml' }
  $bw = Get-Content -LiteralPath (Join-Path $build 'weasel.yaml') -Raw -Encoding UTF8
  if ($bw -notmatch '(?m)^\s*show_notifications:\s*false\b') { throw '校验失败：build\weasel.yaml 中 show_notifications: false 未生效（原生中/英提示图标未关闭）' }
  if (-not (Test-Path -LiteralPath (Join-Path $UserDir 'lua\rime_mode.lua'))) { throw '校验失败：缺少 lua\rime_mode.lua' }
  $bc = Get-Content -LiteralPath (Join-Path $build 'rime_ice.schema.yaml') -Raw -Encoding UTF8
  if ($bc -notmatch 'lua_processor@\*rime_mode') { throw '校验失败：build\rime_ice.schema.yaml 未加载 lua_processor@*rime_mode（模式镜像未生效）' }
  if ($bc -notmatch 'accept:\s*Tab,\s*send:\s*Down,\s*when:\s*has_menu') { throw '校验失败：Tab → Down 未进入 build 候选键位' }
  if ($bc -notmatch 'accept:\s*"Shift\+Tab",\s*send:\s*Up,\s*when:\s*has_menu') { throw '校验失败：Shift+Tab → Up 未进入 build 候选键位' }
  if ($bc -notmatch 'accept:\s*"Control\+c",\s*send:\s*Page_Down,\s*when:\s*has_menu') { throw '校验失败：Ctrl+C → Page_Down 未进入 build 候选键位' }
  if ($bc -notmatch 'accept:\s*"Control\+a",\s*send:\s*Page_Up,\s*when:\s*has_menu') { throw '校验失败：Ctrl+A → Page_Up 未进入 build 候选键位' }
  if ($bc -notmatch 'page_size:\s*5') { throw '校验失败：menu/page_size: 5 未生效' }
  Write-Host '[校验] build 编译产物、rime_ice 方案、Shift_L/Shift_R: commit_code、4 条模糊音、Tab/Shift+Tab/Ctrl+C/Ctrl+A 键位、lua_processor@*rime_mode、show_notifications: false 均在位'
}

# ---- main ----
if (-not $BackupDir) { $BackupDir = Join-Path (Split-Path -Parent $RimeUserDir) 'Rime-Backups' }
$weasel = Find-WeaselDir $WeaselDir
if ($PlanOnly) {
  Write-Host '== PlanOnly：只预览，不修改任何文件 =='
  Write-Host ("Rime 用户目录 : " + $RimeUserDir)
  Write-Host ("Weasel 安装目录: " + $(if ($weasel) { $weasel } else { '（未找到，请传 -WeaselDir）' }))
  Write-Host ("备份目录      : " + $BackupDir)
  Write-Host ("rime-ice 版本 : " + $RimeIceCommit + "（固定 SHA-256 " + $RimeIceZipSha256.Substring(0, 12) + "...）")
  Write-Host ("覆盖文件      : " + ($OverlayFiles -join ', ') + " + lua\" + $OverlayLua + "（来自 config\）")
  Write-Host ("复制上游文件  : " + ($CopyFiles -join ', '))
  Write-Host ("复制上游目录  : " + ($CopyDirs -join ', '))
  Write-Host ("是否部署      : " + $(if ($SkipDeploy) { '否（-SkipDeploy）' } else { '是（WeaselDeployer.exe /deploy）' }))
  $hintPlanDir = if ($HintDir) { $HintDir } else { Join-Path $env:LOCALAPPDATA 'RimeHint' }
  Write-Host ("RimeHint 目录 : " + $hintPlanDir + $(if ($NoHint -or $SkipDeploy) { '（跳过安装）' } else { '' }))
  Write-Host ("RimeHint 动作 : " + $(if ($NoHint -or $SkipDeploy) { '不修改' } else { '复制 exe；' + $(if ($NoHintAutostart) { '不写开机自启；' } else { '注册 HKCU Run；' }) + $(if ($SkipHintRun) { '不启动进程' } else { '启动并等待管道响应' }) }))
  exit 0
}
if (-not $weasel) { throw '找不到小狼毫安装目录（需同时含 WeaselDeployer.exe 与 rime.dll）。请先安装 Weasel 0.18.x，或用 -WeaselDir 指定。' }
foreach ($of in $OverlayFiles) {
  if (-not (Test-Path -LiteralPath (Join-Path $OverlayDir $of))) { throw "仓库不完整：缺少 $OverlayDir\$of" }
}
if (-not (Test-Path -LiteralPath (Join-Path $OverlayDir ('lua\' + $OverlayLua)))) { throw "仓库不完整：缺少 $OverlayDir\lua\$OverlayLua" }
if (-not $HintDir) { $HintDir = Join-Path $env:LOCALAPPDATA 'RimeHint' }

$TempRoot = Join-Path ([IO.Path]::GetTempPath()) ('deepseek-weasel-install-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $TempRoot -Force | Out-Null
try {
  $src = Get-RimeIceSource -Source $SourceDir -ZipPath $Archive
  if (-not (Test-Path -LiteralPath $RimeUserDir)) { New-Item -ItemType Directory -Path $RimeUserDir -Force | Out-Null }
  $backup = New-RimeBackup -UserDir $RimeUserDir -OutDir $BackupDir
  if ($backup) { Write-Host "[备份] $backup" } else { Write-Host '[备份] 用户目录为空，跳过备份' }
  $customDst = Join-Path $RimeUserDir 'rime_ice.custom.yaml'
  $prevLearning = ''
  if (Test-Path -LiteralPath $customDst) {
    $prevText = [IO.File]::ReadAllText($customDst, [Text.Encoding]::UTF8)
    if ($prevText -match '(?m)^\s*translator/enable_user_dict:\s*(true|false)\b') { $prevLearning = $Matches[1].ToLowerInvariant() }
  }
  foreach ($f in $CopyFiles) {
    $s = Join-Path $src $f
    if (Test-Path -LiteralPath $s) {
      Copy-Item -LiteralPath $s -Destination (Join-Path $RimeUserDir $f) -Force
    } else {
      Write-Warning "上游 rime-ice 缺少预期文件：$f"
    }
  }
  foreach ($d in $CopyDirs) {
    $s = Join-Path $src $d
    if (Test-Path -LiteralPath $s) {
      Copy-Item -LiteralPath $s -Destination (Join-Path $RimeUserDir $d) -Recurse -Force
    } else {
      Write-Warning "上游 rime-ice 缺少预期目录：$d"
    }
  }
  foreach ($of in $OverlayFiles) {
    Copy-Item -LiteralPath (Join-Path $OverlayDir $of) -Destination (Join-Path $RimeUserDir $of) -Force
  }
  if ($prevLearning) {
    $oText = [IO.File]::ReadAllText($customDst, [Text.Encoding]::UTF8)
    $oNl = if ($oText.Contains("`r`n")) { "`r`n" } else { "`n" }
    $oLines = $oText -split "`r?`n"
    $foundLearning = $false
    for ($i = 0; $i -lt $oLines.Length; $i++) {
      if ($oLines[$i] -match '^([ \t]*)translator/enable_user_dict\s*:') {
        $oLines[$i] = $Matches[1] + 'translator/enable_user_dict: ' + $prevLearning
        $foundLearning = $true
        break
      }
    }
    if ($foundLearning) {
      [IO.File]::WriteAllText($customDst, ($oLines -join $oNl), (New-Object System.Text.UTF8Encoding($false)))
    } else {
      if (-not $oText.EndsWith("`n")) { $oText += $oNl }
      $oText += '  translator/enable_user_dict: ' + $prevLearning + $oNl
      [IO.File]::WriteAllText($customDst, $oText, (New-Object System.Text.UTF8Encoding($false)))
    }
    Write-Host ("[保留] rime_ice.custom.yaml 的输入习惯学习开关 translator/enable_user_dict: " + $prevLearning)
  }
  $luaDstDir = Join-Path $RimeUserDir 'lua'
  if (-not (Test-Path -LiteralPath $luaDstDir)) { New-Item -ItemType Directory -Path $luaDstDir -Force | Out-Null }
  Copy-Item -LiteralPath (Join-Path $OverlayDir ('lua\' + $OverlayLua)) -Destination (Join-Path $luaDstDir $OverlayLua) -Force
  Write-Host ("[复制] 已写入 " + $RimeUserDir + "（覆盖 " + ($OverlayFiles -join '、') + " 与 lua\" + $OverlayLua + "；weasel.custom.yaml 只写 show_notifications: false；*.userdb 未动）")
  Invoke-WeaselDeploy -Dir $weasel -Skip:$SkipDeploy
  if (-not $SkipDeploy) {
    Test-WeaselDeployment -UserDir $RimeUserDir
    if (-not $NoHint) {
      Install-RimeHint -TargetDir $HintDir -NoAutostart:$NoHintAutostart -NoRun:$SkipHintRun
    } else {
      Write-Host '[提示条] 跳过安装 RimeHint（-NoHint）'
    }
    Write-Host '[完成] 安装并部署成功。中 / 英切换用 Shift：组字中按 Shift 上屏原始字母并切英文，任务栏自带中/英显示；操作提示 API 见 scripts/hint.ps1；用户词典/学习开关见 scripts/userdict.ps1；回滚见 docs/REPORT.md 或 scripts/rollback.ps1。'
    if ($backup) { Write-Host ("[回滚命令] powershell -ExecutionPolicy Bypass -File .\scripts\rollback.ps1 -BackupZip `"" + $backup + "`"") }
  } else {
    Write-Host '[跳过] -SkipDeploy：未部署、未校验，也未安装 RimeHint。'
  }
} finally {
  Remove-Item -LiteralPath $TempRoot -Recurse -Force -ErrorAction SilentlyContinue
}
