Add-Type -AssemblyName PresentationCore, WindowsBase, PresentationFramework
foreach ($n in 'a','b','c','d') {
  $p = (Resolve-Path "tools/probe/$n.ttf").Path
  try {
    $g = New-Object Windows.Media.GlyphTypeface ([uri]$p)
    "$n glyphs $($g.GlyphCount) chars $($g.CharacterToGlyphMap.Count)"
    $idx = New-Object 'System.Collections.Generic.List[uint16]'; $idx.Add(5)
    $adv = New-Object 'System.Collections.Generic.List[double]'; $adv.Add(40)
    $run = New-Object Windows.Media.GlyphRun $g, 0, $false, 40, $idx, (New-Object Windows.Point 10,30), $adv, $null, $null, $null, $null, $null, $null
    $v = New-Object Windows.Media.DrawingVisual; $c = $v.RenderOpen(); $c.DrawGlyphRun([Windows.Media.Brushes]::Black, $run); $c.Close()
    $r = New-Object Windows.Media.Imaging.RenderTargetBitmap 64,64,96,96,([Windows.Media.PixelFormats]::Pbgra32); $r.Render($v)
    $px = New-Object byte[] (64*64*4); $r.CopyPixels($px, 256, 0); "$n ink $(($px | Where-Object { $_ -ne 0 }).Count)"
  } catch { "$n failed: $_" }
}
