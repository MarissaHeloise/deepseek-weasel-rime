#Requires -Version 5.1
<#
.SYNOPSIS
  小狼毫操作提示 / 中英模式徽标（RimeHint）的控制 API（PowerShell 包装）。
.DESCRIPTION
  通过本机命名管道 \\.\pipe\RimeHint_Control 与正在运行的 RimeHint.exe 通信，无需管理员权限。
  动作：
    status    查询提示条状态与真实输入模式（中 / 英）
    show      显示并展开操作提示条（短暂预览）
    expand    展开操作提示条
    collapse  收起为「操作提示」小条
    hide      隐藏提示条（中/英模式徽标仍按设置显示）
    toggle    显示 / 隐藏提示条
    mode-on   打开中 / 英模式指示
    mode-off  关闭中 / 英模式指示
    settings  打开「提示条设置」窗口
    exit      退出 RimeHint
    start     启动 RimeHint（若尚未运行）
    restart   重启 RimeHint
    autostart-on    写入开机启动项（HKCU Run，值 RimeHint = 安装的 exe）
    autostart-off   移除开机启动项
    autostart-status 查看开机启动项状态
.PARAMETER Action
  上列动作之一，默认 status。
.PARAMETER Exe
  RimeHint.exe 路径（仅 start / restart 使用）；默认 %LOCALAPPDATA%\RimeHint\RimeHint.exe，找不到时退回仓库 hint\bin\RimeHint.exe。
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\scripts\hint.ps1 -Action status
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\scripts\hint.ps1 -Action hide
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\scripts\hint.ps1 -Action mode-on
#>
[CmdletBinding()]
param(
  [ValidateSet('status','show','expand','hide','collapse','toggle','mode-on','mode-off','settings','exit','start','restart','autostart-on','autostart-off','autostart-status')]
  [string]$Action = 'status',
  [string]$Exe = ''
)
$ErrorActionPreference = 'Stop'
$PipeName = 'RimeHint_Control'

function Resolve-RimeHintExe {
  if ($Exe) { return $Exe }
  $cands = @(
    (Join-Path $env:LOCALAPPDATA 'RimeHint\RimeHint.exe'),
    (Join-Path (Split-Path -Parent $PSScriptRoot) 'hint\bin\RimeHint.exe')
  )
  foreach ($c in $cands) {
    if ($c -and (Test-Path -LiteralPath $c)) { return $c }
  }
  return ''
}

function Send-HintCommand {
  param([string]$Command, [int]$TimeoutMs = 2000)
  $pipe = $null
  $writer = $null
  $reader = $null
  try {
    $pipe = New-Object System.IO.Pipes.NamedPipeClientStream('.', $PipeName, [System.IO.Pipes.PipeDirection]::InOut)
    $pipe.Connect($TimeoutMs)
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    $writer = New-Object System.IO.StreamWriter($pipe, $utf8, 1024, $true)
    $reader = New-Object System.IO.StreamReader($pipe, [System.Text.Encoding]::UTF8, $false, 1024, $true)
    $writer.AutoFlush = $true
    $writer.WriteLine($Command)
    return $reader.ReadLine()
  } finally {
    if ($reader) { $reader.Dispose() }
    if ($writer) { $writer.Dispose() }
    if ($pipe) { $pipe.Dispose() }
  }
}

$exePath = Resolve-RimeHintExe
$RunKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$RunName = 'RimeHint'

if ($Action -eq 'autostart-status' -or $Action -eq 'autostart-on' -or $Action -eq 'autostart-off') {
  if ($Action -eq 'autostart-status') {
    $v = $null
    try { $v = (Get-ItemProperty -Path $RunKey -Name $RunName -ErrorAction Stop).$RunName } catch { $v = $null }
    if ($v) { Write-Output ("enabled: " + $v) } else { Write-Output 'disabled' }
    exit 0
  }
  if ($Action -eq 'autostart-off') {
    Remove-ItemProperty -Path $RunKey -Name $RunName -ErrorAction SilentlyContinue
    Write-Output 'ok autostart=off'
    exit 0
  }
  if (-not $exePath -or -not (Test-Path -LiteralPath $exePath)) {
    Write-Error '找不到 RimeHint.exe，请用 -Exe 指定安装路径（或先运行 scripts\install.ps1）。'
    exit 1
  }
  Set-ItemProperty -Path $RunKey -Name $RunName -Value ('"' + $exePath + '"')
  Write-Output ('ok autostart=on (' + $exePath + ')')
  exit 0
}

if ($Action -eq 'start' -or $Action -eq 'restart') {
  if ($Action -eq 'restart') {
    try { [void](Send-HintCommand 'exit' 800) } catch { }
    Start-Sleep -Milliseconds 600
    $left = @(Get-Process -Name RimeHint -ErrorAction SilentlyContinue)
    if ($left.Count -gt 0) {
      $left | Stop-Process -Force -ErrorAction SilentlyContinue
      Start-Sleep -Milliseconds 250
    }
  }
  $resp = $null
  try { $resp = Send-HintCommand 'status' 400 } catch { $resp = $null }
  if (-not $resp) {
    if (-not $exePath) {
      Write-Error '找不到 RimeHint.exe，请用 -Exe 指定安装路径（或先运行 scripts\install.ps1）。'
      exit 1
    }
    Start-Process -FilePath $exePath -WindowStyle Hidden | Out-Null
    for ($i = 0; $i -lt 24; $i++) {
      Start-Sleep -Milliseconds 150
      try { $resp = Send-HintCommand 'status' 500 } catch { $resp = $null }
      if ($resp) { break }
    }
  }
  if ($resp) { Write-Output $resp; exit 0 }
  Write-Error 'RimeHint 未能就绪。请确认没有被安全软件拦截。'
  exit 1
}

try {
  $resp = Send-HintCommand $Action
} catch {
  Write-Error ("无法连接 RimeHint（" + $_.Exception.Message + "）。可先运行：powershell -ExecutionPolicy Bypass -File .\scripts\hint.ps1 -Action start")
  exit 1
}
Write-Output $resp
if ($resp -like 'err *') { exit 1 }
