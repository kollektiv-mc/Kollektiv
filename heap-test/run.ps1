$ErrorActionPreference = 'Stop'
$java = "$env:JAVA_HOME_21_X64\bin"
& "$java\java.exe" -version 2>&1 | ForEach-Object { "$_" }
$os = Get-CimInstance Win32_OperatingSystem
"Windows $($os.Version) build $($os.BuildNumber), RAM $([int]($os.TotalVisibleMemorySize/1024)) MB, commit limit $([int]($os.TotalVirtualMemorySize/1024)) MB"
& "$java\javac.exe" HeapAgent.java Load.java
"Premain-Class: HeapAgent" | Out-File -Encoding ascii m.txt
& "$java\jar.exe" cfm agent.jar m.txt HeapAgent*.class

function Start-Load($n, $xmx, $soft, $gc) {
  Set-Content "$n.lim" "${soft}m" -NoNewline
  $jvm = @('-Xms512M', "-Xmx$xmx") + $gc + @("-Xlog:gc*=info:file=gc-$n.log", "-javaagent:agent.jar=$n.lim", '-cp', '.', 'Load', "$n.busy")
  Start-Process "$java\java.exe" $jvm -PassThru -NoNewWindow
}
function Limit($n, $mb) { Set-Content "$n.lim" "${mb}m" -NoNewline }
function Busy($n) { New-Item "$n.busy" -Force | Out-Null }
function Idle($n) { Remove-Item "$n.busy" -ErrorAction SilentlyContinue }
function Priv($p) { $p.Refresh(); [int]($p.PrivateMemorySize64/1MB) }
function Work($p) { $p.Refresh(); [int]($p.WorkingSet64/1MB) }
function Show($label, $ps) {
  $o = Get-CimInstance Win32_OperatingSystem
  $s = ($ps | ForEach-Object { "private $(Priv $_) / working $(Work $_)" }) -join ' | '
  "{0,-34} {1} | system: free RAM {2}, committed {3}" -f $label, $s, [int]($o.FreePhysicalMemory/1024), [int](($o.TotalVirtualMemorySize-$o.FreeVirtualMemory)/1024)
}
$z = @('-XX:+UseZGC', '-XX:+ZGenerational', '-XX:ZUncommitDelay=10')

foreach ($case in @(@('zgc', $z), @('zgc-default-delay', $z[0..1]), @('g1', @('-XX:+UseG1GC')))) {
  $n = $case[0]; "`n== one server, $n, max 8 GB"
  $p = Start-Load $n '8G' 7000 $case[1]
  Start-Sleep 2; Show 'started' $p
  Busy $n; Start-Sleep 35; Show 'busy, limit 7000' $p
  Idle $n; Start-Sleep 15; Show 'idle 15 s, limit unchanged' $p
  Limit $n 2000
  foreach ($t in 5, 10, 15, 20, 30) { Start-Sleep $(if ($t -eq 30) { 10 } else { 5 }); Show "limit 2000 for $t s" $p }
  Busy $n; Start-Sleep 10; Show 'busy again, limit 2000' $p
  "alive: $(-not $p.HasExited)"; Stop-Process $p
}

"`n== two servers, max 12 GB each"
$H = 9000; $low = 1024
$a = Start-Load 'a' '12G' $H $z; $b = Start-Load 'b' '12G' $low $z
Busy 'a'; Start-Sleep 35; Show 'a busy' @($a, $b)
$turns = @(@('a', $a, 'b', $b), @('b', $b, 'a', $a), @('a', $a, 'b', $b))
foreach ($t in $turns) {
  $w = [Diagnostics.Stopwatch]::StartNew()
  Idle $t[0]; Limit $t[0] $low
  while ((Priv $t[1]) -gt 2200 -and $w.Elapsed.TotalSeconds -lt 90) { Start-Sleep 1 }
  $s = [int]$w.Elapsed.TotalSeconds
  Limit $t[2] $H; Busy $t[2]; Show "$($t[0]) gave RAM back after $s s" @($a, $b)
  Start-Sleep 35; Show "$($t[2]) busy" @($a, $b)
}
"alive: a $(-not $a.HasExited), b $(-not $b.HasExited)"
Stop-Process $a, $b
foreach ($n in 'zgc', 'a', 'b') { "stalls $n`: $((Select-String 'Allocation Stall' "gc-$n.log").Count)" }
Select-String 'Uncommit' gc-zgc.log | Select-Object -First 6 | ForEach-Object { $_.Line }
