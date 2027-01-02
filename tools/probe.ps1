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
  t 'ioctl fe' $ip { param($s) [void]$s.IOControl(0x98000011L, [byte[]](0xfe,0xff,0xfe,0), $null) }
}
$l = New-Object Net.Sockets.TcpListener ([Net.IPAddress]::IPv6Loopback), 47123; $l.Start()
t 'ioctl, listening' '::1' { param($s) [void]$s.IOControl(0x98000011L, [byte[]](0xfe,0xff,0xfe,0), $null) }
[Net.Dns]::GetHostAddresses('localhost') | % { "localhost $_" }
Add-Type -AssemblyName PresentationCore
[Windows.Media.Fonts]::SystemFontFamilies | % { $_.Source } | sort
Get-ItemProperty HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize
Get-ChildItem C:\ -Recurse -Filter dwrite_1.h -ErrorAction SilentlyContinue | select -First 1 | % { $_.FullName }
