param([Parameter(Mandatory=$true)][string]$Action, [string]$Arg = "", [string]$Arg2 = "")
# qianyu 虚拟机调试辅助脚本（VirtualBox）
$vm  = 'C:\Program Files\Oracle\VirtualBox\VBoxManage.exe'
$name = 'qianyu'
$dir  = 'C:\Users\Administrator\Desktop\trae\Linuxqy\vm\shots'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
switch ($Action) {
  'start-gui'  { & $vm startvm $name --type gui }
  'start-head' { & $vm startvm $name --type headless }
  'stop'       { & $vm controlvm $name acpipowerbutton }
  'poweroff'   { & $vm controlvm $name poweroff }
  'shot'       {
    $f = Join-Path $dir ($Arg + '.png')
    Remove-Item $f -ErrorAction SilentlyContinue
    & $vm controlvm $name screenshotpng $f | Out-Null
    if (Test-Path $f) { $f } else { 'SHOT_FAILED' }
  }
  'type'       { & $vm controlvm $name keyboardputstring $Arg }
  'keys'       { & $vm controlvm $name keyboardputscancode @($Arg -split ' ') }
  'info'       { & $vm showvminfo $name --machinereadable | Select-String -Pattern 'VMState=|GuestAdditions|resolution' }
  default      { "unknown action $Action" }
}