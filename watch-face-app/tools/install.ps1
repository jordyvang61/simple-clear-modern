<# Copies the matching Simple Clear Modern to a watch plugged in by USB, going by the part number the watch reports.
   Unplug the watch when it says COPIED, then pick Simple Clear Modern from the watch's Watch Face menu. #>
param([int]$WaitMinutes = 0)
$ready = Join-Path (Split-Path $PSScriptRoot -Parent) 'ready'
$map = @{ '006-B4260-00' = 'SimpleClearModern-Venu3.prg'; '006-B4261-00' = 'SimpleClearModern-Venu3S.prg'; '006-B4257-00' = 'SimpleClearModern-Forerunner265.prg'; '006-B4258-00' = 'SimpleClearModern-Forerunner265S.prg' }
$quiet = 1556 # copy without any Windows dialogs
$shell = New-Object -ComObject Shell.Application
function Wait-Until([scriptblock]$Test, [int]$Seconds = 20) {
    for ($i = 0; $i -lt $Seconds * 2; $i++) { if (& $Test) { return $true }; Start-Sleep -Milliseconds 500 }
    return $false
}
$end = (Get-Date).AddMinutes($WaitMinutes)
do {
    $watch = $shell.NameSpace(17).Items() | Where-Object { $_.Name -match '^(Venu 3S?|Forerunner 265S?)$' } | Select-Object -First 1
    if ($watch) { break }; Start-Sleep 2
} while ((Get-Date) -lt $end)
if (!$watch) { 'No supported watch found. Plug it straight into the PC and choose file transfer if it asks.'; exit 1 }
$garmin = $null
Wait-Until { $s = $watch.GetFolder.Items() | Select-Object -First 1; if ($s) { $f = $s.GetFolder.ParseName('GARMIN'); if ($f) { $script:garmin = $f.GetFolder } }; $script:garmin } | Out-Null
if (!$garmin) { 'The watch is connected but its files cannot be read yet. Unplug it and try again.'; exit 1 }
$temp = Join-Path ([IO.Path]::GetTempPath()) "simpleclearmodern_$PID"; New-Item -ItemType Directory $temp | Out-Null
$shell.NameSpace($temp).CopyHere($garmin.ParseName('GarminDevice.xml'), $quiet)
Wait-Until { Test-Path "$temp\GarminDevice.xml" } | Out-Null
$part = [regex]::Match((Get-Content "$temp\GarminDevice.xml" -Raw), '<PartNumber>(.*?)</PartNumber>').Groups[1].Value
$file = $map[$part]
if (!$file) { Remove-Item $temp -Recurse -Force; "Not a supported watch (part number $part)."; exit 1 }
$apps = $garmin.ParseName('Apps').GetFolder
$find = { $apps.Items() | Where-Object { $_.Name -eq $file } }
# The watch will not replace a copy that is still waiting to be installed, so move that off first.
$old = & $find
if ($old) {
    $shell.NameSpace($temp).MoveHere($old, $quiet)
    if (!(Wait-Until { !(& $find) })) { 'Could not replace the earlier copy. Unplug the watch, wait a few seconds and try again.'; exit 1 }
}
$apps.CopyHere("$ready\$file", $quiet)
Wait-Until { & $find } 30 | Out-Null; Start-Sleep 3
Remove-Item $temp -Recurse -Force
$size = (& $find).ExtendedProperty('System.Size'); $want = (Get-Item "$ready\$file").Length
if ($size -eq $want) { "COPIED $file to $($watch.Name)"; exit 0 } else { "Copy looks incomplete: $size of $want bytes"; exit 1 }
