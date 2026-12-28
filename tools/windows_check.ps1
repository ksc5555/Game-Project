# Run by GitHub on a real Windows machine (.github/workflows/release.yml): does the game start, draw and listen to keys?
#   1. it starts without a window     2. with a window: from the title to the first scene, with a picture of every page
# Fails when the game stops by itself, reports an error, or shows nothing but one colour.
$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force shots | Out-Null
Expand-Archive (Get-Item zips/*Windows.zip) game
$exe = (Get-Item game/Unclaimed.exe).FullName
# The game keeps its files under its old name, so that old saves still open: ask project.godot.
$dir = (Select-String -Path project.godot -Pattern 'custom_user_dir_name="(.+)"').Matches[0].Groups[1].Value
$logs = "$env:APPDATA\$dir\logs"

# ---- without a window ----
$p = Start-Process $exe "--headless --quit-after 200" -PassThru
if (-not $p.WaitForExit(90000)) { $p.Kill(); throw "It did not close by itself" }
Write-Host "Without a window: exit $($p.ExitCode)"
if ($p.ExitCode -ne 0) { throw "It stopped with $($p.ExitCode)" }

# ---- with a window ----
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type 'using System; using System.Runtime.InteropServices; public class Keys2 {
 [DllImport("user32.dll")] public static extern void keybd_event(byte k, byte scan, uint flags, UIntPtr extra);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr w); }'
function Enter-Key { [Keys2]::keybd_event(13, 0x1C, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 120; [Keys2]::keybd_event(13, 0x1C, 2, [UIntPtr]::Zero) }
function Shot($name) {
	$b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
	$i = New-Object System.Drawing.Bitmap $b.Width, $b.Height
	[System.Drawing.Graphics]::FromImage($i).CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
	$i.Save("$PWD\shots\$name.png")
	$seen = @{}
	for ($x = 0; $x -lt $b.Width; $x += 16) { for ($y = 0; $y -lt $b.Height; $y += 16) { $seen[$i.GetPixel($x, $y).ToArgb()] = 1 } }
	Write-Host "$name : $($seen.Count) colours"
	return $seen.Count
}
$p = Start-Process $exe -PassThru
Start-Sleep 25
$p.Refresh()
[Keys2]::SetForegroundWindow($p.MainWindowHandle) | Out-Null
Start-Sleep 1
$fewest = 9999
foreach ($name in "1_title", "2_race", "3_class", "4_stats", "5_first_scene") {
	$fewest = [Math]::Min($fewest, (Shot $name))
	if ($p.HasExited) { throw "It stopped at $name" }
	Enter-Key
	Start-Sleep 5
}
[void](Shot "6_and_on")
if ($p.HasExited) { throw "It stopped" }
$p.Kill(); $p.WaitForExit()
Get-ChildItem $logs -Filter *.log | ForEach-Object { Copy-Item $_.FullName shots/ }
if (-not (Test-Path shots/*.log)) { throw "No log found in $logs" }
$bad = Select-String -Path shots/*.log -Pattern "SCRIPT ERROR|Failed loading|SHADER ERROR"
if ($bad) { $bad | Select-Object -First 10 | Out-Host; throw "Errors in the log" }
if ($fewest -lt 20) { throw "A page was empty: only $fewest colours" }
Write-Host "Windows: fine"
