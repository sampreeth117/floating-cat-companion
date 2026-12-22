# Phase 1 - native Windows desktop companion. No networking or installation.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms, System.Drawing
$mutex = New-Object System.Threading.Mutex($false, 'Local\SamFloatingCatPhase1')
if (-not $mutex.WaitOne(0)) { $mutex.Dispose(); exit }
$script:tray = $null
$script:timer = $null
try {
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class CatNative {
  [StructLayout(LayoutKind.Sequential)]
  public struct RECT { public int Left, Top, Right, Bottom; }
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hwnd, out RECT rect);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hwnd, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int key);
  [DllImport("user32.dll")] private static extern int GetWindowLong(IntPtr h, int n);
  [DllImport("user32.dll")] private static extern int SetWindowLong(IntPtr h, int n, int v);
  public static void NoActivate(IntPtr h) { SetWindowLong(h, -20, GetWindowLong(h, -20) | 0x08000000 | 0x80); }
  public static void Move(IntPtr h, int x, int y) { SetWindowPos(h, new IntPtr(-1), x, y, 0, 0, 0x0011); }
}
"@
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
 xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
 Title="Floating Cat" Width="174" Height="196" WindowStyle="None"
 AllowsTransparency="True" Background="Transparent" WindowStartupLocation="Manual"
 ResizeMode="NoResize" ShowInTaskbar="False" ShowActivated="False" Topmost="True">
 <Canvas ClipToBounds="False">
  <Ellipse Canvas.Left="39" Canvas.Top="177" Width="99" Height="9" Fill="#30101820" IsHitTestVisible="False"/>
  <Canvas x:Name="Cat" Width="174" Height="184" Canvas.Top="0" Cursor="Hand">
   <Canvas.RenderTransform><TranslateTransform x:Name="Bob" Y="0"/></Canvas.RenderTransform>
   <!-- Tail, separate joint so its tip can move. -->
   <Canvas x:Name="Tail" Canvas.Left="104" Canvas.Top="122" Width="53" Height="35">
    <Canvas.RenderTransform><RotateTransform x:Name="TailAngle" Angle="0" CenterX="4" CenterY="24"/></Canvas.RenderTransform>
    <Path Data="M 5,25 C 18,26 30,20 34,10 C 37,3 44,5 44,12 C 44,26 27,36 6,34 Z"
      Fill="#79D5DC" Stroke="#38545C" StrokeThickness="2.7" StrokeLineJoin="Round"/>
   </Canvas>
   <!-- Body and two tiny feet. -->
   <Path Data="M 69,109 C 66,130 64,145 72,158 L 74,174 Q 75,182 82,181 Q 89,181 89,173 L 89,163 Q 89,155 94,155 Q 99,155 99,163 L 99,174 Q 99,182 106,181 Q 113,181 113,174 L 112,152 Q 118,137 106,111 Z"
     Stroke="#38545C" StrokeThickness="2.7" StrokeLineJoin="Round">
    <Path.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#A0E7E5" Offset="0"/><GradientStop Color="#69C5D0" Offset="1"/></LinearGradientBrush></Path.Fill>
   </Path>
   <!-- Two short whiskers per cheek. -->
   <Path Data="M 31,91 L 20,87 M 32,101 L 22,106 M 143,91 L 154,87 M 142,101 L 152,106" Stroke="#38545C" StrokeThickness="3" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
   <!-- Large head with pointed ears, inspired by the pendant. -->
   <Path Data="M 38,41 L 39,12 Q 39,8 44,12 L 59,27 C 77,20 99,23 115,30 L 137,15 Q 141,12 140,19 L 139,45 C 147,59 151,72 147,91 C 144,113 121,129 88,129 C 53,129 28,114 26,91 C 24,72 28,56 38,41 Z" Stroke="#38545C" StrokeThickness="2.8" StrokeLineJoin="Round">
    <Path.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="0.85,1"><GradientStop Color="#A2E8E7" Offset="0"/><GradientStop Color="#83D7DB" Offset="0.55"/><GradientStop Color="#65C3CE" Offset="1"/></LinearGradientBrush></Path.Fill>
   </Path>
   <Path Data="M 43,21 L 43,38 L 53,30 Z M 131,26 L 120,33 L 134,42 Z" Fill="#D1F3F0" Opacity="0.65"/>
   <Canvas x:Name="Eyes" Width="174" Height="184" RenderTransformOrigin="0.5,0.423">
    <Canvas.RenderTransform><ScaleTransform x:Name="EyeScale" ScaleX="1" ScaleY="1"/></Canvas.RenderTransform>
    <Ellipse Canvas.Left="48" Canvas.Top="55" Width="31" Height="45" Fill="#203037" Stroke="#405A62" StrokeThickness="1.7"/>
    <Ellipse Canvas.Left="105" Canvas.Top="55" Width="31" Height="45" Fill="#203037" Stroke="#405A62" StrokeThickness="1.7"/>
    <Ellipse Canvas.Left="55" Canvas.Top="62" Width="8" Height="23" Fill="#E0FAFA" Opacity="0.9" RenderTransformOrigin="0.5,0.5"><Ellipse.RenderTransform><RotateTransform Angle="10"/></Ellipse.RenderTransform></Ellipse>
    <Ellipse Canvas.Left="112" Canvas.Top="62" Width="8" Height="23" Fill="#E0FAFA" Opacity="0.9" RenderTransformOrigin="0.5,0.5"><Ellipse.RenderTransform><RotateTransform Angle="10"/></Ellipse.RenderTransform></Ellipse>
    <Ellipse Canvas.Left="64" Canvas.Top="89" Width="4" Height="5" Fill="#8AD4D9" Opacity="0.6"/>
    <Ellipse Canvas.Left="121" Canvas.Top="89" Width="4" Height="5" Fill="#8AD4D9" Opacity="0.6"/>
   </Canvas>
   <Ellipse Canvas.Left="87" Canvas.Top="94" Width="6" Height="5" Fill="#38545C"/>
   <Path x:Name="Smile" Data="M 90,102 Q 94,108 100,102" Stroke="#38545C" StrokeThickness="2" StrokeStartLineCap="Round" StrokeEndLineCap="Round" Opacity="0"/>
   <Ellipse x:Name="BlushL" Canvas.Left="36" Canvas.Top="100" Width="17" Height="8" Fill="#F5A7AB" Opacity="0"/>
   <Ellipse x:Name="BlushR" Canvas.Left="123" Canvas.Top="100" Width="17" Height="8" Fill="#F5A7AB" Opacity="0"/>
   <TextBlock x:Name="Heart" Canvas.Left="139" Canvas.Top="2" Foreground="#F7A0AE" FontSize="20" FontWeight="Bold" Text="&#x2665;" Opacity="0" IsHitTestVisible="False"/>
  </Canvas>
 </Canvas>
</Window>
'@
$reader = New-Object System.Xml.XmlNodeReader $xaml
$script:window = [Windows.Markup.XamlReader]::Load($reader)
$reader.Close()
foreach ($name in @('Cat','Bob','TailAngle','EyeScale','Smile','BlushL','BlushR','Heart')) {
    Set-Variable -Name $name -Value $script:window.FindName($name) -Scope Script
}
$script:clock = [Diagnostics.Stopwatch]::StartNew()
$script:nextBlink = 3.5
$script:happyUntil = 0.0
$script:nextMonitor = 0.0
$script:follow = $true
$script:monitor = ''
$script:drag = $false
$script:dragMoved = $false
$script:hwnd = [IntPtr]::Zero
function Get-ActiveScreen {
    $foreground = [CatNative]::GetForegroundWindow()
    if ($foreground -ne [IntPtr]::Zero -and $foreground -ne $script:hwnd) {
        return [System.Windows.Forms.Screen]::FromHandle($foreground)
    }
    return [System.Windows.Forms.Screen]::FromPoint([System.Windows.Forms.Cursor]::Position)
}
function Move-CatToScreen($screen) {
    if ($script:hwnd -eq [IntPtr]::Zero) { return }
    $rect = New-Object CatNative+RECT
    if (-not [CatNative]::GetWindowRect($script:hwnd, [ref]$rect)) { return }
    $area = $screen.WorkingArea
    $width = $rect.Right - $rect.Left
    $height = $rect.Bottom - $rect.Top
    [CatNative]::Move($script:hwnd, [Math]::Max($area.Left, $area.Right - $width - 18), [Math]::Max($area.Top, $area.Bottom - $height - 12))
    $script:monitor = $screen.DeviceName
}
function Show-Cat {
    if (-not $script:window.IsVisible) { $script:window.Show() }
    Move-CatToScreen (Get-ActiveScreen)
}
function Hide-Cat {
    $script:drag = $false
    $script:window.Hide()
}
function React-Cat {
    $script:happyUntil = $script:clock.Elapsed.TotalSeconds + 1.8
}
$script:window.Add_SourceInitialized({
    $script:hwnd = (New-Object System.Windows.Interop.WindowInteropHelper $script:window).Handle
    [CatNative]::NoActivate($script:hwnd)
})
$script:window.Add_ContentRendered({ Move-CatToScreen (Get-ActiveScreen) })
$script:Cat.Add_MouseLeftButtonDown({
    param($sender, $e)
    $script:dragOrigin = [System.Windows.Forms.Cursor]::Position
    $script:windowOrigin = New-Object CatNative+RECT
    if ([CatNative]::GetWindowRect($script:hwnd,[ref]$script:windowOrigin)) {
        $script:drag = $true
        $script:dragMoved = $false
    }
    $e.Handled = $true
})
# Tray menu is available even when hidden.
$script:tray = New-Object System.Windows.Forms.NotifyIcon
$script:tray.Icon = [System.Drawing.SystemIcons]::Information
$script:tray.Text = 'Floating Cat - Phase 1'
$menu = New-Object System.Windows.Forms.ContextMenuStrip
$showItem = $menu.Items.Add('Show / summon cat')
$showItem.Add_Click({ Show-Cat })
$hideItem = $menu.Items.Add('Hide cat')
$hideItem.Add_Click({ Hide-Cat })
$followItem = $menu.Items.Add('Follow active monitor')
$followItem.CheckOnClick = $true
$followItem.Checked = $true
$followItem.Add_CheckedChanged({
    param($sender,$e)
    $script:follow = $sender.Checked
    if ($script:follow -and $script:window.IsVisible) { Move-CatToScreen (Get-ActiveScreen) }
})
[void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
$exitItem = $menu.Items.Add('Exit')
$exitItem.Add_Click({ $script:window.Close() })
$script:tray.ContextMenuStrip = $menu
$script:tray.Add_DoubleClick({ Show-Cat })
$script:tray.Visible = $true
$context = New-Object System.Windows.Controls.ContextMenu
foreach ($item in @('Pet me','Summon to active screen','Hide (restore from tray)','Exit')) {
    $m = New-Object System.Windows.Controls.MenuItem
    $m.Header = $item
    switch ($item) {
        'Pet me' { $m.Add_Click({ React-Cat }) }
        'Summon to active screen' { $m.Add_Click({ Move-CatToScreen (Get-ActiveScreen) }) }
        'Hide (restore from tray)' { $m.Add_Click({ Hide-Cat }) }
        'Exit' { $m.Add_Click({ $script:window.Close() }) }
    }
    [void]$context.Items.Add($m)
}
$script:Cat.ContextMenu = $context
$script:timer = New-Object System.Windows.Threading.DispatcherTimer
$script:timer.Interval = [TimeSpan]::FromMilliseconds(33)
$script:timer.Add_Tick({
    if (-not $script:window.IsVisible) { return }
    $t = $script:clock.Elapsed.TotalSeconds
    if ($script:drag) {
        $p = [System.Windows.Forms.Cursor]::Position
        $dx = $p.X - $script:dragOrigin.X
        $dy = $p.Y - $script:dragOrigin.Y
        if ([Math]::Abs($dx) + [Math]::Abs($dy) -gt 5) { $script:dragMoved = $true }
        if ($script:dragMoved) { [CatNative]::Move($script:hwnd, ($script:windowOrigin.Left + $dx), ($script:windowOrigin.Top + $dy)) }
        if ([CatNative]::GetAsyncKeyState(1) -ge 0) {
            $script:drag = $false
            if (-not $script:dragMoved) { React-Cat }
            $script:monitor = (Get-ActiveScreen).DeviceName
        }
    }
    $happy = $t -lt $script:happyUntil
    if ($happy) {
        $script:Bob.Y = -[Math]::Abs([Math]::Sin($t * 9)) * 9
        $script:TailAngle.Angle = [Math]::Sin($t * 12) * 13
        $script:Heart.Opacity = [Math]::Min(1, [Math]::Max(0, ($script:happyUntil - $t) * 2))
        $script:Smile.Opacity = 1
        $script:BlushL.Opacity = 0.75; $script:BlushR.Opacity = 0.75
    } else {
        $script:Bob.Y = [Math]::Sin($t * 2.1) * 2.7
        $script:TailAngle.Angle = [Math]::Sin($t * 2.3) * 7
        $script:Heart.Opacity = 0
        $script:Smile.Opacity = 0
        $script:BlushL.Opacity = 0; $script:BlushR.Opacity = 0
    }
    $blink = $t - $script:nextBlink
    if ($blink -ge 0 -and $blink -lt 0.23) {
        $script:EyeScale.ScaleY = [Math]::Max(0.07, [Math]::Abs([Math]::Cos($blink / 0.23 * [Math]::PI)))
    } else {
        $script:EyeScale.ScaleY = 1
        if ($blink -ge 0.23) { $script:nextBlink = $t + (Get-Random -Minimum 3 -Maximum 8) }
    }
    if ($script:follow -and -not $script:drag -and $t -ge $script:nextMonitor) {
        $script:nextMonitor = $t + 0.75
        $screen = Get-ActiveScreen
        if ($screen.DeviceName -ne $script:monitor) { Move-CatToScreen $screen }
    }
})
$script:timer.Start()
$app = New-Object System.Windows.Application
$app.ShutdownMode = [System.Windows.ShutdownMode]::OnMainWindowClose
[void]$app.Run($script:window)
} catch {
    [System.Windows.MessageBox]::Show($_.Exception.ToString(), 'Floating Cat - startup error') | Out-Null
    Write-Error $_
} finally {
    if ($script:timer) { $script:timer.Stop() }
    if ($script:tray) { $script:tray.Visible = $false; $script:tray.Dispose() }
    $mutex.ReleaseMutex()
    $mutex.Dispose()
}
