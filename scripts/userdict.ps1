#Requires -Version 5.1
<#
.SYNOPSIS
  小狼毫用户词典与输入习惯学习管理（包装 WeaselDeployer.exe /dict）。
.DESCRIPTION
  自动学习：Rime 会把选字结果写进 %APPDATA%\Rime\<词典>.userdb（LevelDB），
  主翻译器默认 translator/enable_user_dict: true。本脚本可查看状态、导出/导入
  TSV、备份/恢复快照，以及开关这项学习功能。

  重要区别：
    - export 导出文本 TSV（词<TAB>拼音<TAB>提交次数），可读、可编辑；
    - import 导入是“合并”：只把次数/权重取较大值，负数次数据说会标记删除，不会清空旧词典；
    - backup 生成 .userdb.txt 快照；restore 同样是合并语义，不是整库覆盖回滚；
    - 没有自动整库回滚：需要还原历史词典时，请在停止输入的状态下提前备份整个
      %APPDATA%\Rime\<词典>.userdb 目录，还原时放回原位。
    - 安装器的 rime-user-backup-*.zip、本脚本均不会复制或回滚 *.userdb / sync。
.PARAMETER Action
  status（默认）| list | export | import | backup | restore | learning-on | learning-off
.PARAMETER Dict
  词典名，默认 rime_ice。
.PARAMETER File
  import/export/restore 的文件路径。export 省略时自动写到 <OutDir>\<Dict>-<时间>.tsv。
.PARAMETER OutDir
  export / backup 输出目录，默认 %APPDATA%\Rime-Backups\userdict。
.PARAMETER RimeUserDir
  用户目录，默认 %APPDATA%\Rime。
.PARAMETER WeaselDir
  小狼毫安装目录；省略时自动探测（同 install.ps1）。
.PARAMETER SkipDeploy
  仅 learning-on/off：只改 rime_ice.custom.yaml，不调用 WeaselDeployer /deploy、不校验。
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts\userdict.ps1 -Action status
  powershell -ExecutionPolicy Bypass -File scripts\userdict.ps1 -Action export
  powershell -ExecutionPolicy Bypass -File scripts\userdict.ps1 -Action import -File .\my-words.tsv
  powershell -ExecutionPolicy Bypass -File scripts\userdict.ps1 -Action backup
  powershell -ExecutionPolicy Bypass -File scripts\userdict.ps1 -Action learning-off
#>
param(
  [ValidateSet('status', 'list', 'export', 'import', 'backup', 'restore', 'learning-on', 'learning-off')]
  [string]$Action = 'status',
  [string]$Dict = 'rime_ice',
  [string]$File = '',
  [string]$OutDir = '',
  [string]$RimeUserDir = (Join-Path $env:APPDATA 'Rime'),
  [string]$WeaselDir = '',
  [switch]$SkipDeploy
)

$ErrorActionPreference = 'Stop'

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

function Invoke-DictCli {
  param([string[]]$Arguments)
  $out = & $script:deployer @Arguments 2>&1 | Out-String
  $code = $LASTEXITCODE
  if ($code -ne 0) {
    throw ("WeaselDeployer.exe /dict " + ($Arguments -join ' ') + " 失败（退出码 $code）：" + $out.Trim())
  }
  return $out.Trim()
}

function Read-DictRows {
  param([string]$Path)
  $rows = @()
  foreach ($line in [IO.File]::ReadLines($Path, [Text.Encoding]::UTF8)) {
    if (-not $line -or $line.StartsWith('#')) { continue }
    $p = $line -split "`t"
    if ($p.Length -ge 3 -and $p[2] -match '^-?\d+$') {
      # export TSV: 词<TAB>拼音编码<TAB>提交次数
      $rows += [pscustomobject]@{ Word = $p[0]; Code = $p[1]; Count = [int]$p[2] }
    } elseif ($p.Length -ge 3 -and $p[2] -match 'c=(-?\d+)') {
      # sync 快照 .userdb.txt: 拼音编码<TAB>词<TAB>c=次数 d=衰减 t=时间
      $rows += [pscustomobject]@{ Word = $p[1]; Code = $p[0].Trim(); Count = [int]$Matches[1] }
    }
  }
  return $rows
}

function Get-TranslatorEnableUserDict {
  param([string]$SchemaPath)
  $inTranslator = $false
  foreach ($line in [IO.File]::ReadLines($SchemaPath, [Text.Encoding]::UTF8)) {
    if ($line -match '^translator:\s*$') { $inTranslator = $true; continue }
    if ($inTranslator) {
      if ($line -match '^\S') { break }
      if ($line -match '^\s+enable_user_dict:\s*([A-Za-z]+)') { return $Matches[1].ToLowerInvariant() }
    }
  }
  return ''
}

$weasel = Find-WeaselDir -Hint $WeaselDir
if (-not $weasel) { throw '找不到小狼毫安装目录（需含 WeaselDeployer.exe 与 rime.dll）。请用 -WeaselDir 指定，或先安装 Weasel 0.18.x。' }
$script:deployer = Join-Path $weasel 'WeaselDeployer.exe'
if (-not (Test-Path -LiteralPath $RimeUserDir)) { throw "找不到 Rime 用户目录：$RimeUserDir" }
if (-not $OutDir) { $OutDir = Join-Path (Split-Path -Parent $RimeUserDir) 'Rime-Backups\userdict' }
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'

if ($Action -eq 'status') {
  $custom = Join-Path $RimeUserDir ($Dict + '.custom.yaml')
  $learning = '默认开启（未显式配置，Rime 默认 enable_user_dict=true）'
  if (Test-Path -LiteralPath $custom) {
    $raw = [IO.File]::ReadAllText($custom, [Text.Encoding]::UTF8)
    if ($raw -match '(?m)^\s*translator/enable_user_dict:\s*false\b') { $learning = '已关闭（' + ($Dict + '.custom.yaml') + ' 中 translator/enable_user_dict: false）' }
    elseif ($raw -match '(?m)^\s*translator/enable_user_dict:\s*true\b') { $learning = '已显式开启（translator/enable_user_dict: true）' }
  }
  Write-Host ("WeaselDir   : " + $weasel)
  Write-Host ("RimeUserDir : " + $RimeUserDir)
  Write-Host ("学习开关    : " + $learning)
  Write-Host ("词典名      : " + $Dict + "（自定义词频/选字记录存于 " + $Dict + ".userdb）")
  Write-Host '--- 用户词典目录（LevelDB，不要手工改）---'
  $dictDirs = @(Get-ChildItem -LiteralPath $RimeUserDir -Directory -Filter '*.userdb' -ErrorAction SilentlyContinue | Sort-Object Name)
  if ($dictDirs.Count -eq 0) { Write-Host '  (没有 *.userdb — 还没在这个目录里输入/选过字？)' }
  foreach ($d in $dictDirs) {
    $files = @(Get-ChildItem -LiteralPath $d.FullName -File -Recurse -ErrorAction SilentlyContinue)
    $size = 0
    if ($files.Count -gt 0) { $size = ($files | Measure-Object -Property Length -Sum).Sum }
    $last = ''
    if ($files.Count -gt 0) { $last = ($files | Sort-Object LastWriteTime -Descending | Select-Object -First 1).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') }
    Write-Host ("  {0,-16} {1,10:N0} 字节  {2} 个文件  最近写入 {3}" -f $d.Name, $size, $files.Count, $last)
  }
  Write-Host '--- sync 备份快照 ---'
  $syncRoot = Join-Path $RimeUserDir 'sync'
  $snaps = @()
  if (Test-Path -LiteralPath $syncRoot) {
    $snaps = @(Get-ChildItem -LiteralPath $syncRoot -Recurse -File -Filter '*.userdb.txt' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)
  }
  if ($snaps.Count -eq 0) { Write-Host '  (还没有快照；用 -Action backup 生成)' }
  foreach ($s in $snaps) {
    $rows = @(Read-DictRows $s.FullName)
    $sum = 0
    if ($rows.Count -gt 0) { $sum = ($rows | Measure-Object -Property Count -Sum).Sum }
    Write-Host ("  {0}  {1:N0} 字节  条目 {2}  累计提交 {3}  写入 {4}" -f $s.FullName, $s.Length, $rows.Count, $sum, $s.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
  }
  Write-Host '--- 安装器配置备份（不含 *.userdb / sync）---'
  $backupRoot = Join-Path (Split-Path -Parent $RimeUserDir) 'Rime-Backups'
  $zips = @()
  if (Test-Path -LiteralPath $backupRoot) {
    $zips = @(Get-ChildItem -LiteralPath $backupRoot -File -Filter 'rime-user-backup-*.zip' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 5)
  }
  if ($zips.Count -eq 0) { Write-Host '  (没有安装器配置备份；它在部署前自动生成，但不含用户词典)' }
  foreach ($z in $zips) { Write-Host ("  " + $z.FullName + "  (" + [string]::Format('{0:N0}', $z.Length) + " 字节)") }
  exit 0
}

if ($Action -eq 'list') {
  $res = Invoke-DictCli @('/dict', 'list')
  Write-Host $res
  exit 0
}

if ($Action -eq 'export') {
  if ($File) {
    $outFile = [IO.Path]::GetFullPath($File)
  } else {
    if (-not (Test-Path -LiteralPath $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }
    $outFile = Join-Path $OutDir ($Dict + '-' + $stamp + '.tsv')
  }
  $parent = Split-Path -Parent $outFile
  if ($parent -and -not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
  $res = Invoke-DictCli @('/dict', 'export', $Dict, $outFile)
  if (-not (Test-Path -LiteralPath $outFile)) { throw "导出命令已执行，但没有找到输出文件：$outFile" }
  $rows = @(Read-DictRows $outFile)
  $sum = 0
  if ($rows.Count -gt 0) { $sum = ($rows | Measure-Object -Property Count -Sum).Sum }
  Write-Host ("[导出] " + $Dict + " -> " + $outFile)
  Write-Host ("[统计] 条目 " + $rows.Count + "；累计提交 " + $sum + "；WeaselDeployer 返回 " + $res)
  if ($rows.Count -gt 0) {
    Write-Host '[高频前 10]'
    $rows | Sort-Object -Property Count -Descending | Select-Object -First 10 | ForEach-Object {
      Write-Host ("  {0}`t{1}`t{2}" -f $_.Word, $_.Code, $_.Count)
    }
  }
  Write-Host '[提示] 请另存/备份导出的 TSV 防止误操作；import/restore 是合并语义，不是清空后替换。'
  exit 0
}

if ($Action -eq 'backup') {
  if (-not (Test-Path -LiteralPath $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }
  $res = Invoke-DictCli @('/dict', 'backup', $Dict)
  $snapshot = ''
  $lines = @($res -split "`r?`n" | Where-Object { $_.Trim() })
  if ($lines.Count -gt 0) { $snapshot = $lines[$lines.Count - 1].Trim() }
  if (-not $snapshot -or -not (Test-Path -LiteralPath $snapshot)) {
    $syncRoot = Join-Path $RimeUserDir 'sync'
    if (Test-Path -LiteralPath $syncRoot) {
      $cand = Get-ChildItem -LiteralPath $syncRoot -Recurse -File -Filter ($Dict + '.userdb.txt') -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
      if ($cand) { $snapshot = $cand.FullName }
    }
  }
  if (-not $snapshot -or -not (Test-Path -LiteralPath $snapshot)) { throw "备份命令结束但找不到 $Dict.userdb.txt（WeaselDeployer 输出：$res）" }
  $copy = Join-Path $OutDir ($Dict + '-snapshot-' + $stamp + '.userdb.txt')
  Copy-Item -LiteralPath $snapshot -Destination $copy -Force
  $rows = @(Read-DictRows $snapshot)
  $sum = 0
  if ($rows.Count -gt 0) { $sum = ($rows | Measure-Object -Property Count -Sum).Sum }
  Write-Host ("[备份] Rime sync 快照: " + $snapshot)
  Write-Host ("[备份] 另存副本: " + $copy)
  Write-Host ("[统计] 条目 " + $rows.Count + "；累计提交 " + $sum)
  Write-Host '[提示] 这是用户词典文本快照（.userdb.txt）；要整库还原请事先停止写入并复制整个 %APPDATA%\Rime\<词典>.userdb 目录。'
  exit 0
}

if ($Action -eq 'import' -or $Action -eq 'restore') {
  if (-not $File) { throw "$Action 需要 -File <路径>（import 为 TSV；restore 为 .userdb.txt 快照）" }
  if (-not (Test-Path -LiteralPath $File)) { throw "找不到文件：$File" }
  $full = (Resolve-Path -LiteralPath $File).Path
  if ($Action -eq 'import') {
    $res = Invoke-DictCli @('/dict', 'import', $Dict, $full)
    Write-Host ("[导入] " + $full + " -> " + $Dict + "（WeaselDeployer 返回：" + $res + "）")
    Write-Host '[注意] import 是合并：只增/取较大次数，负数次数用于标记删除；不会清空现有词典。'
  } else {
    $res = Invoke-DictCli @('/dict', 'restore', $full)
    Write-Host ("[恢复] " + $full + "（WeaselDeployer 返回：" + $res + "）")
    Write-Host '[注意] restore 也是合并语义（次数/权重取较大），不是整库覆盖回滚。'
  }
  exit 0
}

if ($Action -eq 'learning-on' -or $Action -eq 'learning-off') {
  $value = if ($Action -eq 'learning-off') { 'false' } else { 'true' }
  $custom = Join-Path $RimeUserDir ($Dict + '.custom.yaml')
  if (-not (Test-Path -LiteralPath $custom)) { throw "找不到自定义配置：$custom（请先运行 scripts\install.ps1）" }
  $raw = [IO.File]::ReadAllText($custom, [Text.Encoding]::UTF8)
  $nl = if ($raw.Contains("`r`n")) { "`r`n" } else { "`n" }
  $lines = $raw -split "`r?`n"
  $idx = -1
  for ($i = 0; $i -lt $lines.Length; $i++) {
    if ($lines[$i] -match '^([ \t]*)translator/enable_user_dict\s*:') {
      $indent = $Matches[1]
      $lines[$i] = $indent + 'translator/enable_user_dict: ' + $value
      $idx = $i
      break
    }
  }
  if ($idx -lt 0) {
    $patchIdx = -1
    for ($i = 0; $i -lt $lines.Length; $i++) {
      if ($lines[$i] -match '^patch:\s*$') { $patchIdx = $i; break }
    }
    if ($patchIdx -lt 0) { throw "无法在 $custom 中找到顶层 patch:，未修改文件。" }
    $list = New-Object 'System.Collections.Generic.List[string]'
    for ($i = 0; $i -lt $lines.Length; $i++) {
      $list.Add($lines[$i])
      if ($i -eq $patchIdx) { $list.Add('  translator/enable_user_dict: ' + $value) }
    }
    $lines = $list.ToArray()
  }
  $backupDir = Join-Path $OutDir 'config-backups'
  if (-not (Test-Path -LiteralPath $backupDir)) { New-Item -ItemType Directory -Path $backupDir -Force | Out-Null }
  $bak = Join-Path $backupDir ($Dict + '.custom.yaml.before-' + $Action + '-' + $stamp + '.bak')
  Copy-Item -LiteralPath $custom -Destination $bak -Force
  $text = ($lines -join $nl)
  [IO.File]::WriteAllText($custom, $text, (New-Object System.Text.UTF8Encoding($false)))
  Write-Host ("[配置] " + $custom + " -> translator/enable_user_dict: " + $value + "（已备份到 " + $bak + "）")
  if (-not $SkipDeploy) {
    $p = Start-Process -FilePath $script:deployer -ArgumentList '/deploy' -Wait -PassThru -WindowStyle Hidden
    if ($p.ExitCode -ne 0) { throw "WeaselDeployer /deploy 失败（退出码 $($p.ExitCode)）；原配置备份在 $bak" }
    $buildSchema = Join-Path $RimeUserDir ('build\' + $Dict + '.schema.yaml')
    if (-not (Test-Path -LiteralPath $buildSchema)) { throw "部署后找不到 $buildSchema" }
    $got = Get-TranslatorEnableUserDict $buildSchema
    if ($got -ne $value) { throw "部署后 build 的 translator/enable_user_dict 为 '$got'，期望 '$value'（原配置备份：$bak）" }
    Write-Host ("[部署] 完成；build 校验 translator/enable_user_dict = " + $got)
  } else {
    Write-Host '[跳过] -SkipDeploy：未调用 WeaselDeployer /deploy、未校验构建产物。'
  }
  if ($Action -eq 'learning-off') {
    Write-Host '[说明] 已停止记录新的选字词频（已有 userdb 保留但暂不参与学习）；随时可 -Action learning-on 恢复。'
  } else {
    Write-Host '[说明] 已重新开启选字学习；之后的选字会继续累计到 userdb。'
  }
  exit 0
}
