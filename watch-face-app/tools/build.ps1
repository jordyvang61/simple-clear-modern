<# Builds Simple Clear Modern into the ready folder for the four watches install.ps1 knows. Other supported watches build the same way: add them to $watches here and to $map there.
   Needs Java 11 or newer, a Connect IQ SDK set as current in Garmin's SDK Manager, and your developer key. #>
param([string]$Key = "$env:USERPROFILE\Tools\Garmin-developer-key\developer_key.der")
$app = Split-Path $PSScriptRoot -Parent
$sdk = (Get-Content "$env:APPDATA\Garmin\ConnectIQ\current-sdk.cfg").Trim()
if (!(Test-Path $Key)) { throw "Developer key not found: $Key" }
$java = (Get-Command java -ErrorAction SilentlyContinue).Source
if (!$java) { $java = (Get-ChildItem 'C:\Program Files\Microsoft\jdk-*\bin\java.exe' | Select-Object -Last 1).FullName }
if (!$java) { throw 'Java not found' }
New-Item -ItemType Directory -Force "$app\ready" | Out-Null
$watches = [ordered]@{ venu3 = 'Venu3'; venu3s = 'Venu3S'; fr265 = 'Forerunner265'; fr265s = 'Forerunner265S' }
$work = Join-Path ([IO.Path]::GetTempPath()) "simpleclearmodern_$PID"; New-Item -ItemType Directory $work | Out-Null
$failed = 0
foreach ($id in $watches.Keys) {
    $out = & $java -jar "$sdk\bin\monkeybrains.jar" -o "$work\$id.prg" -f "$app\monkey.jungle" -y $Key -d $id -l 2 2>&1
    if ($LASTEXITCODE -eq 0) { Copy-Item "$work\$id.prg" "$app\ready\SimpleClearModern-$($watches[$id]).prg" -Force; "$id built" }
    else { $failed++; "$id FAILED"; $out }
}
Remove-Item $work -Recurse -Force
exit $failed
