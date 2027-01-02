# Uses the screen for tools/windows.sh, one step after the other: `shot NAME`, `keys KEYS` as SendKeys has them, `click X Y`, `about FILE`.
param([string]$out, [Parameter(ValueFromRemainingArguments)][string[]]$steps)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Namespace Win -Name Mouse -MemberDefinition '[DllImport("user32.dll")] public static extern void mouse_event(uint f, uint x, uint y, uint d, UIntPtr e);'
$i = 0
while ($i -lt $steps.Count) {
    switch ($steps[$i]) {
        'shot' {
            $s = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
            $b = New-Object System.Drawing.Bitmap $s.Width, $s.Height
            [System.Drawing.Graphics]::FromImage($b).CopyFromScreen(0, 0, 0, 0, $b.Size)
            $b.Save("$out\$($steps[$i + 1]).png")
            $i += 2
        }
        'keys' { [System.Windows.Forms.SendKeys]::SendWait($steps[$i + 1]); Start-Sleep 3; $i += 2 }
        'click' {
            [System.Windows.Forms.Cursor]::Position = New-Object System.Drawing.Point $steps[$i + 1], $steps[$i + 2]
            Start-Sleep -Milliseconds 300
            [Win.Mouse]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); [Win.Mouse]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
            Start-Sleep 3; $i += 3
        }
        'about' { (Get-Item $steps[$i + 1]).VersionInfo | Format-List ProductName, ProductVersion, FileDescription, FileVersion, LegalCopyright; $i += 2 }
        default { throw "No step is called $($steps[$i])" }
    }
}
