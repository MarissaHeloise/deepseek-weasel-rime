#Requires -Version 5.1
<#
.SYNOPSIS
  用 install.ps1 生成的备份 zip 回滚「DeepSeek 修改的小狼毫 RIME 输入法」。
.DESCRIPTION
  把备份解压覆盖回 Rime 用户目录（默认 %APPDATA%\Rime），再执行 WeaselDeployer.exe /deploy。
  备份不含 *.userdb 与 sync；安装时新增的 rime-ice 词典文件会留在目录里但不会被旧方案引用。
.PARAMETER BackupZip
  install.ps1 输出的 rime-user-backup-*.zip。
.PARAMETER RimeUserDir
  Rime 用户目录，默认 %APPDATA%\Rime。
.PARAMETER WeaselDir
  小狼毫安装目录；默认自动探测。
.PARAMETER SkipDeploy
  只解压，不调用 WeaselDeployer（测试用）。
#>
[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)][string]$BackupZip,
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
  foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, 'I:\Rime')) {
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

$zip = (Resolve-Path -LiteralPath $BackupZip).Path
if (-not (Test-Path -LiteralPath $RimeUserDir)) { New-Item -ItemType Directory -Path $RimeUserDir -Force | Out-Null }
Write-Host "[回滚] 解压 $zip 到 $RimeUserDir"
Expand-Archive -LiteralPath $zip -DestinationPath $RimeUserDir -Force
if ($SkipDeploy) {
  Write-Host '[跳过] 未执行 WeaselDeployer /deploy（-SkipDeploy）'
  exit 0
}
$weasel = Find-WeaselDir $WeaselDir
if (-not $weasel) { throw '找不到小狼毫安装目录，请用 -WeaselDir 指定。' }
$p = Start-Process -FilePath (Join-Path $weasel 'WeaselDeployer.exe') -ArgumentList '/deploy' -Wait -PassThru -WindowStyle Hidden
if ($p.ExitCode -ne 0) { throw "WeaselDeployer /deploy 失败，退出码 $($p.ExitCode)" }
Write-Host ('[完成] 已回滚并重新部署（退出码 ' + $p.ExitCode + '）。若界面仍显示新方案，请在托盘退出/重开小狼毫或注销重新登录。')
