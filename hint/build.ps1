#Requires -Version 5.1
<#
.SYNOPSIS
  Rebuild hint\bin\RimeHint.exe from hint\RimeHint.cs with the built-in .NET Framework C# compiler.
.DESCRIPTION
  No Visual Studio / SDK required on Windows 10/11. If RimeHint.exe is running,
  stop it first (scripts\hint.ps1 -Action exit, or Stop-Process -Name RimeHint).
#>
param([string]$OutFile = '')
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path -LiteralPath $csc)) { throw "找不到 .NET Framework 4.x 的 csc.exe：$csc" }
if (-not $OutFile) { $OutFile = Join-Path $PSScriptRoot 'bin\RimeHint.exe' }
$outDir = Split-Path -Parent $OutFile
if (-not (Test-Path -LiteralPath $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }
& $csc -nologo -target:winexe -optimize+ -codepage:65001 -r:System.dll -r:System.Core.dll -r:System.Windows.Forms.dll -r:System.Drawing.dll "-out:$OutFile" (Join-Path $PSScriptRoot 'RimeHint.cs')
if ($LASTEXITCODE -ne 0) { throw "编译失败，退出码 $LASTEXITCODE" }
Write-Host ("[build] 已生成 " + $OutFile + "（" + (Get-Item -LiteralPath $OutFile).Length + " 字节）")
