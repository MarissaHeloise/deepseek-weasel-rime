param(
  [string]$Action = "focus",
  [string]$Text = "",
  [string]$File = ""
)
if ([string]::IsNullOrWhiteSpace($File)) {
  $logsDir = Join-Path (Split-Path -Parent $PSScriptRoot) "logs"
  New-Item -ItemType Directory -Path $logsDir -Force | Out-Null
  $File = Join-Path $logsDir "ime-gui-smoke.txt"
}
Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class NativeKeys {
  [DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr dwExtraInfo);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
  public static void ShiftTap() { keybd_event(0xA0, 0x2A, 0, UIntPtr.Zero); System.Threading.Thread.Sleep(60); keybd_event(0xA0, 0x2A, 2, UIntPtr.Zero); }
}
"@
function Find-TestNotepad {
  $all = Get-Process Notepad -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -ne '' }
  $hit = $all | Where-Object { $_.MainWindowTitle -like "*ime-gui-smoke*" } | Select-Object -First 1
  if ($hit) { return $hit }
  return ($all | Sort-Object StartTime -Descending | Select-Object -First 1)
}
$np = Find-TestNotepad
if ($Action -eq "launch") {
  if (Test-Path -LiteralPath $File) { Remove-Item -LiteralPath $File -Force }
  Start-Process notepad.exe -ArgumentList ('"' + $File + '"')
  Start-Sleep -Milliseconds 2000
  function Find-TestNotepad {
  $all = Get-Process Notepad -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -ne '' }
  $hit = $all | Where-Object { $_.MainWindowTitle -like "*ime-gui-smoke*" } | Select-Object -First 1
  if ($hit) { return $hit }
  return ($all | Sort-Object StartTime -Descending | Select-Object -First 1)
}
$np = Find-TestNotepad
}
if ($np) {
  [NativeKeys]::ShowWindow($np.MainWindowHandle, 9) | Out-Null
  $ws = New-Object -ComObject WScript.Shell
  $ok = $ws.AppActivate($np.Id)
  [NativeKeys]::SetForegroundWindow($np.MainWindowHandle) | Out-Null
  Start-Sleep -Milliseconds 400
  Write-Output ("notepad pid=" + $np.Id + " title=" + $np.MainWindowTitle + " activated=" + $ok)
} else {
  Write-Output "notepad window not found"
}
if ($Action -eq "shift") { [NativeKeys]::ShiftTap(); Start-Sleep -Milliseconds 350 }
elseif ($Text -ne "") { [System.Windows.Forms.SendKeys]::SendWait($Text); Start-Sleep -Milliseconds 350 }
