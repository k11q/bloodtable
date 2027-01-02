function t($what, $ip, $set) {
  1..3 | % {
    $s = New-Object Net.Sockets.Socket ($(if ($ip -match ':') {'InterNetworkV6'} else {'InterNetwork'}), 'Stream', 'Tcp')
    try { & $set $s } catch { "  set failed: $($_.Exception.InnerException.Message)" }
    $w = [Diagnostics.Stopwatch]::StartNew(); $r = 'connected'
    try { $s.Connect([Net.IPAddress]::Parse($ip), 47123) } catch { $r = $_.Exception.InnerException.SocketErrorCode }
    "$what $ip $r $($w.ElapsedMilliseconds) ms"; $s.Dispose()
  }
}
$tcp = [Net.Sockets.SocketOptionLevel]::Tcp
foreach ($ip in '127.0.0.1', '::1') {
  t 'plain' $ip {}
  t 'maxrt 0' $ip { param($s) $s.SetSocketOption($tcp, [Net.Sockets.SocketOptionName]5, 0) }
  t 'maxrt 1' $ip { param($s) $s.SetSocketOption($tcp, [Net.Sockets.SocketOptionName]5, 1) }
  t 'maxrtms 50' $ip { param($s) $s.SetSocketOption($tcp, [Net.Sockets.SocketOptionName]14, 50) }
  t 'ioctl fe' $ip { param($s) [void]$s.IOControl(-1744830447, [byte[]](0xfe,0xff,0xfe,0), $null) }
}
$l = New-Object Net.Sockets.TcpListener ([Net.IPAddress]::IPv6Loopback), 47123; $l.Start()
t 'ioctl, listening' '::1' { param($s) [void]$s.IOControl(-1744830447, [byte[]](0xfe,0xff,0xfe,0), $null) }
$l.Stop()
$h = 'C:\ghcup\ghc\9.14.2\mingw\include'
Select-String -Path "$h\dwrite_1.h" -Pattern 'IDWriteFont1' -Context 1,14 | select -First 2
# A full backlog, with and without the new setting.
$l = New-Object Net.Sockets.Socket ('InterNetworkV6', 'Stream', 'Tcp'); $l.Bind((New-Object Net.IPEndPoint ([Net.IPAddress]::IPv6Loopback), 47124)); $l.Listen(1)
$held = 1..4 | % { $s = New-Object Net.Sockets.Socket ('InterNetworkV6', 'Stream', 'Tcp'); if ($_ -gt 1) { [void]$s.IOControl(-1744830447, [byte[]](0xfe,0xff,0xfe,0), $null) }
  $w = [Diagnostics.Stopwatch]::StartNew(); $r='connected'; try { $s.Connect([Net.IPAddress]::IPv6Loopback, 47124) } catch { $r = $_.Exception.InnerException.SocketErrorCode }; "backlog $_ $r $($w.ElapsedMilliseconds) ms"; $s }
$held | ? { $_ -is [string] }
