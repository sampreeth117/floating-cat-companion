# Floating Cat - offline companion.
param([ValidateRange(1,4)][int]$CompanionId=1,[switch]$SmokeTest)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms, System.Drawing
$mutex = New-Object System.Threading.Mutex($false, ('Local\SamFloatingCatPhase1'+$(if($CompanionId -eq 1){''}else{"-$CompanionId"})))
try { $owned = $mutex.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $owned = $true }
if (-not $owned) { $mutex.Dispose(); exit }
$script:tray = $null
$script:timer = $null
$script:sounds = @{}
try {
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
using System.Text;
public static class CatNative {
  [StructLayout(LayoutKind.Sequential)]
  public struct RECT { public int Left, Top, Right, Bottom; }
  [DllImport("user32.dll")] public static extern bool DestroyIcon(IntPtr h);
  [DllImport("user32.dll")] public static extern bool RegisterHotKey(IntPtr h, int id, uint modifiers, uint key);
  [DllImport("user32.dll")] public static extern bool UnregisterHotKey(IntPtr h, int id);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hwnd, out RECT rect);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hwnd, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int key);
  [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr hwnd);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] private static extern int GetClassName(IntPtr hwnd, StringBuilder name, int count);
  [DllImport("dwmapi.dll")] private static extern int DwmGetWindowAttribute(IntPtr hwnd, int attr, out RECT rect, int size);
  [DllImport("shell32.dll")] private static extern int SHQueryUserNotificationState(out int state);
  [DllImport("user32.dll")] private static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint pid);
  private static readonly int SelfPid = System.Diagnostics.Process.GetCurrentProcess().Id;
  public static string ForegroundProcessName(IntPtr h) {
    try {
      uint pid;
      if(h==IntPtr.Zero || GetWindowThreadProcessId(h,out pid)==0 || pid==0) return "";
      using(var process=System.Diagnostics.Process.GetProcessById((int)pid)) {
        if(process.Id==SelfPid) return "";
        return process.ProcessName;
      }
    } catch { return ""; }
  }
  public static string ClassName(IntPtr h) { var b=new StringBuilder(256); GetClassName(h,b,b.Capacity); return b.ToString(); }
  public static bool HasCaption(IntPtr h) { return (GetWindowLong(h,-16) & 0x00C00000)==0x00C00000; }
  public static bool PresentationActive() {
    try { int state; return SHQueryUserNotificationState(out state)==0 && (state==3 || state==4); }
    catch { return false; }
  }
  public static bool VisibleBounds(IntPtr h, out RECT r) {
    try { if(DwmGetWindowAttribute(h,9,out r,Marshal.SizeOf(typeof(RECT)))==0 && r.Right>r.Left && r.Bottom>r.Top) return true; }
    catch { }
    return GetWindowRect(h,out r);
  }
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr hwnd);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hwnd);
  [DllImport("user32.dll")] private static extern int GetWindowLong(IntPtr h, int n);
  [DllImport("user32.dll")] private static extern int SetWindowLong(IntPtr h, int n, int v);
  public static void NoActivate(IntPtr h) { SetWindowLong(h, -20, GetWindowLong(h, -20) | 0x08000000 | 0x80); }
  public static void Move(IntPtr h, int x, int y) { SetWindowPos(h, new IntPtr(-1), x, y, 0, 0, 0x0011); }
}
"@
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
 xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
 Title="Floating Cat" Width="154" Height="162.4" WindowStyle="None"
 AllowsTransparency="True" Background="Transparent" Opacity="0" WindowStartupLocation="Manual"
 ResizeMode="NoResize" ShowInTaskbar="False" ShowActivated="False" Topmost="True">
 <Viewbox Stretch="Uniform" StretchDirection="Both" HorizontalAlignment="Center" VerticalAlignment="Center">
 <Canvas Width="220" Height="232" ClipToBounds="True">
  
  <Canvas x:Name="BasketScene" Visibility="Collapsed" IsHitTestVisible="False" Canvas.Left="32" Canvas.Top="119">
    <Ellipse x:Name="BasketBase" Width="156" Height="82" Fill="#C8A47C" Stroke="#806449" StrokeThickness="3"/>
    <Ellipse x:Name="BasketCushion" Width="132" Height="65" Canvas.Left="12" Canvas.Top="7" Fill="#F2DCC1"/>
    <Path Data="M 4,46 Q 76,85 152,46 L 145,72 Q 76,102 11,72 Z" Fill="#C8A47C" Stroke="#806449" StrokeThickness="2.5"/>
  </Canvas>
  <Canvas x:Name="Cat" Width="174" Height="184" Canvas.Left="23" Canvas.Top="24" Cursor="Hand">
   <Canvas.RenderTransform><TransformGroup><ScaleTransform x:Name="Squash" CenterX="88" CenterY="180"/><RotateTransform x:Name="RestTilt" CenterX="87" CenterY="92"/><TranslateTransform x:Name="PeekShift"/><TranslateTransform x:Name="Bob" Y="0"/></TransformGroup></Canvas.RenderTransform>
   <Canvas x:Name="Torso" Width="174" Height="184">
    <Canvas.RenderTransform><RotateTransform x:Name="BodyAngle" CenterX="88" CenterY="112"/></Canvas.RenderTransform>
   <!-- Tail, separate joint so its tip can move. -->
   <Canvas x:Name="Tail" Canvas.Left="104" Canvas.Top="122" Width="53" Height="35">
    <Canvas.RenderTransform><RotateTransform x:Name="TailAngle" Angle="0" CenterX="4" CenterY="24"/></Canvas.RenderTransform>
    <Path Data="M 5,25 C 18,26 30,20 34,10 C 37,3 44,5 44,12 C 44,26 27,36 6,34 Z"
      Fill="#79D5DC" Stroke="#38545C" StrokeThickness="2.7" StrokeLineJoin="Round"/>
   </Canvas>
   <!-- Two separate hinged legs and a soft body. -->
   <Canvas Width="174" Height="184">
     <Canvas.RenderTransform><RotateTransform x:Name="LeftLeg" CenterX="80" CenterY="151"/></Canvas.RenderTransform>
     <Path Data="M 72,148 Q 80,144 89,151 L 89,174 Q 89,181 82,181 Q 75,181 74,174 Z" Fill="#79D5DC" Stroke="#38545C" StrokeThickness="2.7" StrokeLineJoin="Round"/>
   </Canvas>
   <Canvas Width="174" Height="184">
     <Canvas.RenderTransform><RotateTransform x:Name="RightLeg" CenterX="104" CenterY="151"/></Canvas.RenderTransform>
     <Path Data="M 96,151 Q 104,144 112,149 L 113,174 Q 113,181 106,181 Q 99,181 99,174 Z" Fill="#79D5DC" Stroke="#38545C" StrokeThickness="2.7" StrokeLineJoin="Round"/>
   </Canvas>
   <Path Data="M 69,109 C 65,128 64,145 72,154 Q 78,160 88,157 Q 94,151 99,157 Q 109,160 113,152 C 118,137 106,111 106,111 Z" Stroke="#38545C" StrokeThickness="2.7" StrokeLineJoin="Round">
     <Path.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#A0E7E5" Offset="0"/><GradientStop Color="#69C5D0" Offset="1"/></LinearGradientBrush></Path.Fill>
   </Path>
   <Canvas x:Name="AccessoryCollar" Width="174" Height="184" Visibility="Collapsed" IsHitTestVisible="False">
     <Path Data="M 68,124 Q 86,132 111,123 L 113,134 Q 89,142 66,134 Z" Fill="#F4A7AF" Tag="P5Accent" Stroke="#38545C" StrokeThickness="2" StrokeLineJoin="Round"/>
     <Ellipse Canvas.Left="84" Canvas.Top="133" Width="13" Height="13" Fill="#E8BB68" Stroke="#38545C" StrokeThickness="1.7"/>
     <Path Data="M 88,142 H 93" Stroke="#38545C" StrokeThickness="1.4" StrokeStartLineCap="Round"/>
   </Canvas>
   <Canvas x:Name="AccessoryScarf" Width="174" Height="184" Visibility="Collapsed" IsHitTestVisible="False">
     <Path Data="M 69,122 Q 88,131 111,122 L 116,136 Q 95,144 65,136 Z M 103,135 L 122,141 L 119,164 L 112,159 L 107,163 Z" Fill="#F4A7AF" Tag="P5Accent" Stroke="#38545C" StrokeThickness="2" StrokeLineJoin="Round"/>
     <Path Data="M 110,146 L 121,149 M 109,153 L 120,156" Stroke="#FFF0EF" StrokeThickness="2"/>
   </Canvas>
   <Canvas x:Name="AccessoryBowTie" Width="174" Height="184" Visibility="Collapsed" IsHitTestVisible="False">
     <Path Data="M 88,139 L 72,130 Q 68,128 67,133 L 67,145 Q 68,149 72,147 L 88,141 L 104,147 Q 108,149 109,145 L 109,133 Q 108,128 104,130 Z" Fill="#F4A7AF" Tag="P5Accent" Stroke="#38545C" StrokeThickness="2"/>
     <Ellipse Canvas.Left="84" Canvas.Top="134" Width="9" Height="11" Fill="#F4A7AF" Tag="P5Accent" Stroke="#38545C" StrokeThickness="1.7"/>
   </Canvas>
   </Canvas>
   <Canvas x:Name="Head" Width="174" Height="150">
     <Canvas.RenderTransform><RotateTransform x:Name="HeadAngle" CenterX="88" CenterY="112"/></Canvas.RenderTransform>
   <!-- Two short whiskers per cheek. -->
   <Path Data="M 31,91 L 20,87 M 32,101 L 22,106 M 143,91 L 154,87 M 142,101 L 152,106" Stroke="#38545C" StrokeThickness="3" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
   <!-- Ear joints can twitch separately while the forehead overlaps their bases. -->
   <Canvas Width="174" Height="150">
    <Canvas.RenderTransform><RotateTransform x:Name="EarL" CenterX="49" CenterY="40"/></Canvas.RenderTransform>
    <Path Data="M 36,46 L 39,12 Q 39,8 44,12 L 67,34 L 65,49 Z" Fill="#A2E8E7" Stroke="#38545C" StrokeThickness="2.8" StrokeLineJoin="Round"/>
    <Path Data="M 43,21 L 43,38 L 53,30 Z" Fill="#D1F3F0" Opacity="0.65"/>
   </Canvas>
   <Canvas Width="174" Height="150">
    <Canvas.RenderTransform><RotateTransform x:Name="EarR" CenterX="128" CenterY="40"/></Canvas.RenderTransform>
    <Path Data="M 108,34 L 137,15 Q 141,12 140,19 L 139,48 L 113,48 Z" Fill="#A2E8E7" Stroke="#38545C" StrokeThickness="2.8" StrokeLineJoin="Round"/>
    <Path Data="M 131,26 L 120,33 L 134,42 Z" Fill="#D1F3F0" Opacity="0.65"/>
   </Canvas>
   <!-- Large head derived from the pendant silhouette. -->
   <Path Data="M 38,41 Q 47,29 59,27 C 77,20 99,23 115,30 Q 130,34 139,45 C 147,59 151,72 147,91 C 144,113 121,129 88,129 C 53,129 28,114 26,91 C 24,72 28,56 38,41 Z" Stroke="#38545C" StrokeThickness="2.8" StrokeLineJoin="Round">
    <Path.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="0.85,1"><GradientStop Color="#A2E8E7" Offset="0"/><GradientStop Color="#83D7DB" Offset="0.55"/><GradientStop Color="#65C3CE" Offset="1"/></LinearGradientBrush></Path.Fill>
   </Path>
   <Canvas x:Name="HappyEyes" Width="174" Height="184" Opacity="0">
    <Path Data="M 48,80 Q 63,60 79,80 M 105,80 Q 120,60 136,80" Stroke="#203037" StrokeThickness="4.5" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
   </Canvas>
   <Canvas x:Name="SleepEyes" Width="174" Height="184" Opacity="0">
    <Path Data="M 49,79 Q 63,90 78,79 M 106,79 Q 120,90 135,79" Stroke="#203037" StrokeThickness="3.5" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
   </Canvas>
   <Canvas x:Name="Eyes" Width="174" Height="184" RenderTransformOrigin="0.5,0.423">
    <Canvas.RenderTransform><TransformGroup><ScaleTransform x:Name="EyeScale" ScaleX="1" ScaleY="1"/><TranslateTransform x:Name="EyeLook" X="0" Y="0"/></TransformGroup></Canvas.RenderTransform>
    <Ellipse Canvas.Left="48" Canvas.Top="55" Width="31" Height="45" Fill="#203037" Stroke="#405A62" StrokeThickness="1.7"/>
    <Ellipse Canvas.Left="105" Canvas.Top="55" Width="31" Height="45" Fill="#203037" Stroke="#405A62" StrokeThickness="1.7"/>
    <Ellipse Canvas.Left="55" Canvas.Top="62" Width="8" Height="23" Fill="#E0FAFA" Opacity="0.9" RenderTransformOrigin="0.5,0.5"><Ellipse.RenderTransform><RotateTransform Angle="10"/></Ellipse.RenderTransform></Ellipse>
    <Ellipse Canvas.Left="112" Canvas.Top="62" Width="8" Height="23" Fill="#E0FAFA" Opacity="0.9" RenderTransformOrigin="0.5,0.5"><Ellipse.RenderTransform><RotateTransform Angle="10"/></Ellipse.RenderTransform></Ellipse>
    <Ellipse Canvas.Left="64" Canvas.Top="89" Width="4" Height="5" Fill="#8AD4D9" Opacity="0.6"/>
    <Ellipse Canvas.Left="121" Canvas.Top="89" Width="4" Height="5" Fill="#8AD4D9" Opacity="0.6"/>
   </Canvas>
   <Path x:Name="AngryBrows" Data="M 48,51 L 77,58 M 106,58 L 135,51" Stroke="#38545C" StrokeThickness="4.2" StrokeStartLineCap="Round" StrokeEndLineCap="Round" Opacity="0" IsHitTestVisible="False"/>
   <Path x:Name="Frown" Data="M 80,110 Q 90,100 100,110" Stroke="#38545C" StrokeThickness="2.7" StrokeStartLineCap="Round" StrokeEndLineCap="Round" Opacity="0" IsHitTestVisible="False"/>
   <Ellipse x:Name="Surprise" Canvas.Left="84" Canvas.Top="101" Width="12" Height="13" Fill="#38545C" Opacity="0" IsHitTestVisible="False"/>
   <Ellipse Canvas.Left="87" Canvas.Top="94" Width="6" Height="5" Fill="#38545C"/>
   <Path x:Name="Smile" Data="M 80,103 Q 85,111 90,103 Q 95,111 100,103" Stroke="#38545C" StrokeThickness="2.7" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
   <Path x:Name="Grin" Data="M 78,103 Q 85,111 90,103 Q 95,111 102,103 Q 99,118 90,118 Q 81,118 78,103 Z" Fill="#38545C" Stroke="#38545C" StrokeThickness="1.4" Opacity="0"/>
   <Ellipse x:Name="Tongue" Canvas.Left="85" Canvas.Top="111" Width="10" Height="6" Fill="#F4A7AF" Opacity="0"/>
   <Ellipse x:Name="Yawn" Canvas.Left="82" Canvas.Top="102" Width="16" Height="18" Fill="#38545C" Opacity="0"/>
   <Ellipse x:Name="BlushL" Canvas.Left="36" Canvas.Top="100" Width="17" Height="8" Fill="#F5A7AB" Opacity="0"/>
   <Ellipse x:Name="BlushR" Canvas.Left="123" Canvas.Top="100" Width="17" Height="8" Fill="#F5A7AB" Opacity="0"/>
   <Canvas x:Name="AccessoryHeadBow" Width="174" Height="150" Visibility="Collapsed" IsHitTestVisible="False">
     <Path Data="M 128,31 L 115,21 Q 111,19 110,23 L 109,36 Q 110,40 115,38 L 128,34 L 142,39 Q 146,40 147,35 L 146,23 Q 145,19 141,22 Z" Fill="#F4A7AF" Tag="P5Accent" Stroke="#38545C" StrokeThickness="2"/>
     <Ellipse Canvas.Left="123" Canvas.Top="26" Width="10" Height="10" Fill="#F4A7AF" Tag="P5Accent" Stroke="#38545C" StrokeThickness="1.7"/>
   </Canvas>
   <Canvas x:Name="AccessoryFlower" Width="174" Height="150" Visibility="Collapsed" IsHitTestVisible="False">
     <Path Data="M 36,32 Q 23,26 27,19 Q 31,12 38,21 Q 42,10 49,14 Q 55,18 49,25 Q 61,25 60,33 Q 60,40 49,36 Q 52,47 44,48 Q 36,49 39,38 Q 28,45 26,38 Q 24,32 36,32 Z" Fill="#F4A7AF" Tag="P5Accent" Stroke="#38545C" StrokeThickness="1.8"/>
     <Ellipse Canvas.Left="37" Canvas.Top="27" Width="11" Height="11" Fill="#FFE19B" Stroke="#38545C" StrokeThickness="1.5"/>
   </Canvas>
   <Canvas x:Name="AccessoryCap" Width="174" Height="150" Visibility="Collapsed" IsHitTestVisible="False">
     <Path Data="M 54,32 Q 51,9 83,8 Q 114,8 121,32 L 118,36 Q 86,28 57,36 Z" Fill="#F4A7AF" Tag="P5Accent" Stroke="#38545C" StrokeThickness="2.4"/>
     <Path Data="M 55,32 Q 95,24 126,34 Q 143,40 119,44 Q 95,45 55,38 Z" Fill="#F4A7AF" Tag="P5Accent" Stroke="#38545C" StrokeThickness="2.1"/>
     <Path Data="M 88,11 Q 83,20 84,29" Stroke="#38545C" StrokeThickness="1.4"/>
   </Canvas>
   <Canvas x:Name="AccessoryGlasses" Width="174" Height="150" Visibility="Collapsed" IsHitTestVisible="False">
     <Rectangle Canvas.Left="40" Canvas.Top="58" Width="44" Height="36" RadiusX="13" RadiusY="13" Stroke="#F4A7AF" Tag="P5AccentStroke" StrokeThickness="3.2"/>
     <Rectangle Canvas.Left="98" Canvas.Top="58" Width="44" Height="36" RadiusX="13" RadiusY="13" Stroke="#F4A7AF" Tag="P5AccentStroke" StrokeThickness="3.2"/>
     <Path Data="M 84,73 Q 91,68 98,73 M 40,68 L 29,64 M 142,68 L 151,64" Stroke="#F4A7AF" Tag="P5AccentStroke" StrokeThickness="3.2" StrokeStartLineCap="Round"/>
   </Canvas>
   </Canvas>
   <!-- Context props are part of the cat, never a new window or input target. -->
   <Canvas x:Name="TypingScene" Canvas.Left="42" Canvas.Top="127" Width="90" Height="50" Visibility="Collapsed" IsHitTestVisible="False">
     <Path Data="M 12,2 L 78,2 L 73,29 L 17,29 Z" Fill="#38545C" Stroke="#203037" StrokeThickness="2.2" StrokeLineJoin="Round"/>
     <Path Data="M 16,5 L 74,5 L 70,25 L 20,25 Z" Fill="#C4F1EF"/>
     <Path Data="M 24,10 H 47 M 24,15 H 61 M 24,20 H 39" Stroke="#609B9E" StrokeThickness="2.2" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/>
     <Path x:Name="TypingCursor" Data="M 44,20 H 49" Stroke="#38545C" StrokeThickness="2.5" StrokeStartLineCap="Round" />
     <Path Data="M 17,29 L 73,29 L 85,40 Q 87,44 80,44 H 10 Q 3,44 5,40 Z" Fill="#90B3BD" Stroke="#38545C" StrokeThickness="2.4" StrokeLineJoin="Round"/>
     <Path Data="M 20,33 H 70 M 15,38 H 75 M 37,30 V 39 M 52,30 V 39" Stroke="#46646F" StrokeThickness="1.1" StrokeStartLineCap="Round"/>
     <Ellipse Canvas.Left="17" Canvas.Top="29" Width="19" Height="12" Fill="#9BE5E4" Stroke="#38545C" StrokeThickness="1.8">
       <Ellipse.RenderTransform><TranslateTransform x:Name="TypePawL"/></Ellipse.RenderTransform>
     </Ellipse>
     <Ellipse Canvas.Left="53" Canvas.Top="29" Width="19" Height="12" Fill="#9BE5E4" Stroke="#38545C" StrokeThickness="1.8">
       <Ellipse.RenderTransform><TranslateTransform x:Name="TypePawR"/></Ellipse.RenderTransform>
     </Ellipse>
   </Canvas>
   <Canvas x:Name="ReadingScene" Canvas.Left="40" Canvas.Top="131" Width="94" Height="44" Visibility="Collapsed" IsHitTestVisible="False">
     <Path Data="M 46,8 Q 24,-1 4,6 L 6,34 Q 26,30 46,39 Q 66,30 88,34 L 90,6 Q 67,-1 46,8 Z" Fill="#FFF1DC" Stroke="#38545C" StrokeThickness="2.3" StrokeLineJoin="Round"/>
     <Path Data="M 46,8 V 38 M 12,12 Q 26,9 39,16 M 12,19 Q 27,16 39,23 M 54,16 Q 67,9 82,12 M 54,23 Q 67,16 82,19" Stroke="#A69278" StrokeThickness="1.5" StrokeStartLineCap="Round"/>
     <Path x:Name="BookPage" Data="M 46,9 Q 60,5 78,9 L 77,30 Q 60,29 46,37 Z" Fill="#FFFAEC" Stroke="#D1BFA5" StrokeThickness="1.2" Opacity="0">
       <Path.RenderTransform><ScaleTransform x:Name="PageTurn" CenterX="46" CenterY="23" ScaleX="1"/></Path.RenderTransform>
     </Path>
     <Ellipse Canvas.Left="0" Canvas.Top="25" Width="17" Height="12" Fill="#9BE5E4" Stroke="#38545C" StrokeThickness="1.8"/>
     <Ellipse Canvas.Left="77" Canvas.Top="25" Width="17" Height="12" Fill="#9BE5E4" Stroke="#38545C" StrokeThickness="1.8"/>
   </Canvas>
   <Canvas x:Name="WaveScene" Canvas.Left="126" Canvas.Top="109" Width="38" Height="44" Visibility="Collapsed" IsHitTestVisible="False">
     <Canvas.RenderTransform><RotateTransform x:Name="WaveAngle" CenterX="7" CenterY="36"/></Canvas.RenderTransform>
     <Path Data="M 5,36 Q 10,23 17,15 L 18,8 Q 21,1 25,6 L 28,12 Q 35,8 35,15 L 30,25 Q 22,32 14,39 Z" Fill="#9BE5E4" Stroke="#38545C" StrokeThickness="2.5" StrokeLineJoin="Round"/>
     <Ellipse Canvas.Left="20" Canvas.Top="15" Width="9" Height="7" Fill="#F4B3BB"/>
   </Canvas>
   <TextBlock x:Name="SleepText" Canvas.Left="142" Canvas.Top="13" Foreground="#38545C" FontSize="18" FontWeight="Bold" Text="zZ" Opacity="0" IsHitTestVisible="False"/>
   <TextBlock x:Name="Heart2" Canvas.Left="12" Canvas.Top="13" Foreground="#F7A0AE" FontSize="15" FontWeight="Bold" Text="&#x2665;" Opacity="0" IsHitTestVisible="False"/>
   <TextBlock x:Name="Heart" Canvas.Left="145" Canvas.Top="2" Foreground="#F7A0AE" FontSize="20" FontWeight="Bold" Text="&#x2665;" Opacity="0" IsHitTestVisible="False"/>
  </Canvas>
  <Canvas x:Name="GroomPaw" Visibility="Collapsed" IsHitTestVisible="False" Canvas.Left="110" Canvas.Top="115">
    <Canvas.RenderTransform><RotateTransform x:Name="GroomAngle" CenterX="9" CenterY="38"/></Canvas.RenderTransform>
    <Path Data="M 4,40 Q 0,20 12,5 Q 21,-2 25,8 Q 28,16 19,25 L 15,40 Z" Fill="#79D5DC" Stroke="#38545C" StrokeThickness="2.5"/>
    <Ellipse Canvas.Left="12" Canvas.Top="6" Width="9" Height="8" Fill="#F4A7AF"/>
  </Canvas>
  <Canvas x:Name="ToyScene" Width="40" Height="40" Canvas.Left="165" Canvas.Top="145" Visibility="Collapsed" IsHitTestVisible="False">
    <Ellipse x:Name="ToyBall" Width="25" Height="25" Fill="#F4A7AF" Stroke="#38545C" StrokeThickness="2" Canvas.Left="6" Canvas.Top="8"/>
    <Path x:Name="ToyButterfly" Data="M 19,19 C -8,-8 1,32 19,19 C 36,-8 44,32 19,19 Z" Fill="#E9B777" Stroke="#38545C" StrokeThickness="2"/>
    <Ellipse x:Name="ToyLaser" Width="9" Height="9" Fill="#FF5363" Canvas.Left="15" Canvas.Top="18"/>
    <Path x:Name="ToyTreat" Data="M 6,12 Q 19,0 32,12 L 27,30 H 11 Z" Fill="#C78C58" Stroke="#38545C" StrokeThickness="2"/>
    <Path x:Name="ToyMouse" Data="M 3,24 Q 4,8 19,9 Q 31,9 33,23 Q 25,33 3,24 M 32,23 Q 43,17 37,7" Fill="#B7A7BC" Stroke="#38545C" StrokeThickness="2"/>
  </Canvas>
  <!-- Context bubble uses the existing space above her head. No new overlay window. -->
  <Border x:Name="ContextBubble" Canvas.Left="4" Canvas.Top="0" Width="212" Height="31"
      CornerRadius="10" Background="#F2E9FAFA" BorderBrush="#7C96A0" BorderThickness="1"
      Padding="6,2" IsHitTestVisible="False" Visibility="Collapsed" ClipToBounds="True">
    <TextBlock x:Name="ContextText" FontFamily="Segoe UI" FontSize="11" Foreground="#203037"
      TextAlignment="Center" TextWrapping="Wrap" TextTrimming="CharacterEllipsis" VerticalAlignment="Center" />
  </Border>
 </Canvas>
 </Viewbox>
</Window>
'@
$reader = New-Object System.Xml.XmlNodeReader $xaml
$script:window = [Windows.Markup.XamlReader]::Load($reader)
$reader.Close()
foreach ($name in @('Cat','Bob','RestTilt','PeekShift','Squash','BodyAngle','HeadAngle','EarL','EarR','LeftLeg','RightLeg','TailAngle','EyeScale','EyeLook','AngryBrows','Frown','Surprise','Eyes','HappyEyes','SleepEyes','Smile','Grin','Tongue','Yawn','BlushL','BlushR','Heart','Heart2','SleepText','ContextBubble','ContextText','TypingScene','TypingCursor','TypePawL','TypePawR','ReadingScene','BookPage','PageTurn','WaveScene','WaveAngle')) {
    $node = $script:window.FindName($name)
    if ($null -eq $node) { throw "Missing character element: $name" }
    Set-Variable -Name $name -Value $node -Scope Script
}
$script:clock = [Diagnostics.Stopwatch]::StartNew()
$script:wallClock = [Diagnostics.Stopwatch]::StartNew()
$script:lastTime = 0.0
$script:nextBlink = 3.5
$script:happyUntil = 0.0
$script:lastInteraction = 0.0
$script:pet = 0.0
$script:follow = $true
$script:gravity = $true
$script:ledge = $true
$script:monitor = ''
$script:lastFocusMonitor = ''
$script:nextMonitor = 0.0
$script:drag = $false
$script:dragMoved = $false
$script:hwnd = [IntPtr]::Zero
$script:posX = 0.0; $script:posY = 0.0
$script:vx = 0.0; $script:vy = 0.0
$script:width = 154; $script:height = 162.4; $script:foot = 144.2 # 70% of original 220 x 232 rig
$script:landImpact = 0.0
$script:manualHidden = $false
$script:fullscreenSuppressed = $false
$script:nextFullscreenCheck = 0.0
$script:fullscreenClearSince = -1.0
$script:lastFullscreenWindow = [IntPtr]::Zero
$script:initialized = $false
$script:volume = 0.35
$script:muted = $false
$script:quiet = $false
$script:roam = $true
$script:chaseUntil = 0.0
$script:roamUntil = 0.0
$script:nextRoam = 16.0
$script:roamDir = -1
$script:shake = 0.0
$script:shakeSign = 0
$script:annoyedUntil = 0.0
$script:mood = 'Calm'
$script:nextSound = 0.0
$script:lastSleepPurrWall = -900.0
$script:wasSleeping = $false
$script:activeSound = $null
$script:activeEffect = ''
$script:lastSentX = -999999; $script:lastSentY = -999999
$script:springs = @{
  body=@{a=0.0;v=0.0}; head=@{a=0.0;v=0.0}; left=@{a=0.0;v=0.0}
  right=@{a=0.0;v=0.0}; tail=@{a=0.0;v=0.0}
}
function Limit([double]$n,[double]$lo,[double]$hi) {
    return [Math]::Max($lo,[Math]::Min($hi,$n))
}
function Step-Joint($joint,[double]$target,[double]$dt,[double]$stiff,[double]$damp,[double]$max) {
    $steps=[Math]::Max(1,[Math]::Ceiling($dt/0.008))
    $h=$dt/$steps
    for($i=0;$i -lt $steps;$i++){
        $joint.v += (($target-$joint.a)*$stiff-$joint.v*$damp)*$h
        $joint.a = Limit ($joint.a+$joint.v*$h) (-$max) $max
        if([Math]::Abs($joint.a) -ge $max -and [Math]::Sign($joint.v) -eq [Math]::Sign($joint.a)){$joint.v *= -0.2}
    }
    return [double]$joint.a
}
# Preload only the six WAV files converted from Sam's Sounds.zip.
# A missing audio device/file must never prevent the companion from running.
foreach ($effect in @('greeting','happy','surprised','annoyed','purr','chirp')) {
    try {
        $file = Join-Path $PSScriptRoot ("Sounds/" + $effect + ".wav")
        if (Test-Path -LiteralPath $file) {
            $player = New-Object System.Windows.Media.MediaPlayer
            $player.Volume = $script:volume
            $player.Add_MediaEnded({
                param($sender,$e)
                if($script:activeSound -eq $sender) {
                    $script:activeSound=$null
                    $script:activeEffect=''
                }
            })
            $player.Open([System.Uri]::new([System.IO.Path]::GetFullPath($file)))
            $script:sounds[$effect] = $player
        }
    } catch { Write-Warning ("Audio unavailable: " + $effect) }
}
function Stop-CatSound {
    if ($null -ne $script:activeSound) {
        try { $script:activeSound.Stop() } catch {}
        $script:activeSound = $null
    }
    $script:activeEffect = ''
}
function Play-CatSound([string]$effect,[bool]$priority=$false) {
    if ($script:fullscreenSuppressed -or $script:manualHidden -or $script:muted -or $script:quiet -or $script:volume -le 0 -or -not $script:window.IsVisible -or -not $script:sounds.ContainsKey($effect)) { return }
    if ((Test-Fullscreen) -or (Test-AppExclusion)) { return }
    $now = $script:clock.Elapsed.TotalSeconds
    if (-not $priority -and $now -lt $script:nextSound) { return }
    try {
        Stop-CatSound
        $player = $script:sounds[$effect]
        $player.Volume = $script:volume
        $player.Position = [TimeSpan]::Zero
        $player.Play()
        $script:activeSound = $player
        $script:activeEffect = $effect
        $script:nextSound = $now + 0.85
    } catch { Write-Warning "Sound playback unavailable." }
}
function Start-Chase {
    if ($script:quiet -or (Test-Fullscreen) -or $script:fullscreenSuppressed) { return }
    if (-not $script:window.IsVisible) { Show-Cat }
    if($script:fullscreenSuppressed){return}
    $script:chaseUntil = $script:clock.Elapsed.TotalSeconds + 10
    $script:lastInteraction = $script:clock.Elapsed.TotalSeconds
    $script:roamUntil = 0
    Clear-Phase3Visual
    Play-CatSound 'chirp' $true
}
function Get-ActiveScreen {
    $foreground = [CatNative]::GetForegroundWindow()
    if ($foreground -ne [IntPtr]::Zero -and $foreground -ne $script:hwnd) {
        return [System.Windows.Forms.Screen]::FromHandle($foreground)
    }
    return [System.Windows.Forms.Screen]::FromPoint([System.Windows.Forms.Cursor]::Position)
}
function Update-Dimensions {
    $rect = New-Object CatNative+RECT
    if ([CatNative]::GetWindowRect($script:hwnd, [ref]$rect)) {
        $script:width = $rect.Right - $rect.Left
        $script:height = $rect.Bottom - $rect.Top
        $script:foot = $script:height * (206.0 / 232.0)
    }
}
function Send-Position {
    $x = [int][Math]::Round($script:posX); $y = [int][Math]::Round($script:posY)
    if ($x -ne $script:lastSentX -or $y -ne $script:lastSentY) {
        [CatNative]::Move($script:hwnd,$x,$y)
        $script:lastSentX = $x; $script:lastSentY = $y
    }
}
function Move-CatToScreen($screen) {
    if ($script:hwnd -eq [IntPtr]::Zero) { return }
    Update-Dimensions
    $area = $screen.WorkingArea
    $script:posX = [Math]::Max($area.Left,$area.Right-$script:width-8-$script:width*($CompanionId-1))
    $script:posY = [Math]::Max($area.Top,$area.Bottom-$script:foot)
    $script:vx=0.0; $script:vy=0.0
    $script:monitor = $screen.DeviceName
    $script:lastFocusMonitor = (Get-ActiveScreen).DeviceName
    $script:lastSentX=-999999; $script:lastSentY=-999999
    Send-Position
}
function React-Cat {
    Add-FriendshipPoint
    $script:lastInteraction = $script:clock.Elapsed.TotalSeconds
    $alreadyHappy = $script:lastInteraction -lt $script:happyUntil
    $script:happyUntil = $script:lastInteraction + 2.8
    $script:annoyedUntil = 0
    $script:pet = [Math]::Min(1.0,$script:pet+0.48)
    if ($alreadyHappy) {
        # Repeated petting sustains the current purr instead of restarting it.
        if ($script:activeEffect -ne 'purr') { Play-CatSound 'purr' $true }
    } else { Play-CatSound 'happy' $true }
}
function Test-MonitorCoverage([IntPtr]$handle) {
    if ($handle -eq [IntPtr]::Zero -or $handle -eq $script:hwnd -or -not [CatNative]::IsWindowVisible($handle) -or [CatNative]::IsIconic($handle)) { return $false }
    $cls=[CatNative]::ClassName($handle)
    if ($cls -in @('Progman','WorkerW','Shell_TrayWnd','Shell_SecondaryTrayWnd','#32768','NotifyIconOverflowWindow')) { return $false }
    $r=New-Object CatNative+RECT
    if (-not [CatNative]::VisibleBounds($handle,[ref]$r)) { return $false }
    $display=[System.Windows.Forms.Screen]::FromHandle($handle)
    $b=$display.Bounds
    $w=$display.WorkingArea
    # Full monitor bounds, NOT taskbar-excluded working area. A letterboxed
    # video still belongs to its fullscreen outer application window.
    $tol=4
    $covers=($r.Left -le $b.Left+$tol -and $r.Top -le $b.Top+$tol -and $r.Right -ge $b.Right-$tol -and $r.Bottom -ge $b.Bottom-$tol)
    if (-not $covers) {
        $outer=New-Object CatNative+RECT
        if([CatNative]::GetWindowRect($handle,[ref]$outer)){
            $covers=($outer.Left -le $b.Left+$tol -and $outer.Top -le $b.Top+$tol -and $outer.Right -ge $b.Right-$tol -and $outer.Bottom -ge $b.Bottom-$tol)
        }
    }
    if (-not $covers) { return $false }
    # Conservative: a full monitor surface may be a borderless game even
    # when Windows reports it is maximized or captioned. Hide in ambiguity.
    return $true
}
function Test-Fullscreen {
    $fg=[CatNative]::GetForegroundWindow()
    if (Test-MonitorCoverage $fg) {
        $script:lastFullscreenWindow=$fg
        return $true
    }
    if ([CatNative]::PresentationActive()) { return $true }
    # Keep suppression through transient tray/menu focus while the fullscreen
    # window is still fullscreen; ordinary app focus clears this hold.
    $cls=[CatNative]::ClassName($fg)
    if($fg -eq $script:hwnd -or $fg -eq [IntPtr]::Zero -or $cls -in @('Shell_TrayWnd','Shell_SecondaryTrayWnd','#32768','NotifyIconOverflowWindow')) {
        if(Test-MonitorCoverage $script:lastFullscreenWindow){return $true}
    }
    # Keep a still-fullscreen surface on another monitor suppressed after
    # Alt-Tab/focus moves to a different monitor. Restore once it minimizes
    # or leaves fullscreen, or an ordinary app takes focus on that monitor.
    if((Test-MonitorCoverage $script:lastFullscreenWindow) -and $fg -ne [IntPtr]::Zero) {
        $fullDisplay=[System.Windows.Forms.Screen]::FromHandle($script:lastFullscreenWindow)
        $focusDisplay=[System.Windows.Forms.Screen]::FromHandle($fg)
        if($fullDisplay.DeviceName -ne $focusDisplay.DeviceName){return $true}
    }
    $script:lastFullscreenWindow=[IntPtr]::Zero
    return $false
}
function Update-Fullscreen([double]$now) {
    $script:nextFullscreenCheck=$now+0.10
    if ((Test-Fullscreen) -or (Test-AppExclusion)) {
        $script:fullscreenClearSince=-1
        if(-not $script:fullscreenSuppressed) {
            $script:fullscreenSuppressed=$true
            # Freeze the behavioral clock, while detection uses wallClock.
            $script:clock.Stop()
            if($script:timer){$script:timer.Interval=[TimeSpan]::FromMilliseconds(100)}
            $script:drag=$false; $script:chaseUntil=0; $script:roamUntil=0; Clear-UpgradeActivity
            $script:vx=0; $script:vy=0
            Stop-CatSound
            Clear-Phase3Message
            Clear-Phase3Visual
            Suspend-Phase5Editor
            $script:phase3Candidate=''; $script:phase3Category=''; $script:phase3PendingCategory=''
            if($script:phase3Aware){$script:phase3ContextItem.Text='Activity: paused (fullscreen)'}
            $script:window.Opacity=0
            if($script:window.IsVisible){$script:window.Hide()}
            $script:moodItem.Text='Paused: fullscreen'
        }
        return
    }
    if ($script:fullscreenSuppressed) {
        # Small debounce stops flickering during fullscreen transitions.
        if($script:fullscreenClearSince -lt 0){$script:fullscreenClearSince=$now;return}
        if($now-$script:fullscreenClearSince -lt 0.35){return}
        $script:fullscreenSuppressed=$false
        $script:lastTime=$script:clock.Elapsed.TotalSeconds
        $script:clock.Start()
        if($script:timer){$script:timer.Interval=[TimeSpan]::FromMilliseconds(25)}
        $script:phase3NextContext=$script:clock.Elapsed.TotalSeconds+2
        $script:moodItem.Text='Mood: '+$script:mood
        if(-not $script:manualHidden){
            if(-not $script:window.IsVisible){$script:window.Show()}
            # Retain previous position on the same display; safely summon on a new one.
            $focus=Get-ActiveScreen
            if($script:follow -and $focus.DeviceName -ne $script:lastFocusMonitor){Move-CatToScreen $focus}
            $script:window.Opacity=1
        }
    } elseif(-not $script:manualHidden -and $script:window.IsVisible) {
        $script:window.Opacity=1
    }
}
function Show-Cat {
    $script:manualHidden=$false
    Update-Fullscreen ($script:wallClock.Elapsed.TotalSeconds)
    if($script:fullscreenSuppressed){return}
    if(-not $script:window.IsVisible){$script:window.Show()}
    Move-CatToScreen (Get-ActiveScreen)
    $script:window.Opacity=1
    Play-CatSound "greeting"
}
function Hide-Cat {
    $script:manualHidden=$true
    $script:drag=$false
    $script:chaseUntil=0; $script:roamUntil=0
    Clear-UpgradeActivity
    Stop-CatSound
    Clear-Phase3Message
    Clear-Phase3Visual
    Suspend-Phase5Editor
    $script:window.Opacity=0
    $script:window.Hide()
}
function Refresh-Ledge {
    if (-not $script:ledge) {$script:ledgeRect=$null;return}
    $fg = [CatNative]::GetForegroundWindow()
    if([CatNative]::ClassName($fg) -in @('Shell_TrayWnd','Shell_SecondaryTrayWnd','#32768','NotifyIconOverflowWindow')){return}
    $script:ledgeRect=$null
    if ($fg -eq [IntPtr]::Zero -or $fg -eq $script:hwnd -or [CatNative]::IsZoomed($fg) -or [CatNative]::IsIconic($fg) -or -not [CatNative]::IsWindowVisible($fg)) { return }
    $r = New-Object CatNative+RECT
    if ([CatNative]::GetWindowRect($fg,[ref]$r) -and ($r.Right-$r.Left) -gt 180 -and ($r.Bottom-$r.Top) -gt 120) { $script:ledgeRect = $r }
}
$script:ledgeRect = $null
. (Join-Path $PSScriptRoot 'Phase3.ps1')
. (Join-Path $PSScriptRoot 'Phase5.ps1')
. (Join-Path $PSScriptRoot 'Startup.ps1')
. (Join-Path $PSScriptRoot 'Upgrades.ps1')
Initialize-Phase5
Read-CompanionSettings
$script:window.Add_SourceInitialized({
    $script:hwnd = (New-Object System.Windows.Interop.WindowInteropHelper $script:window).Handle
    [CatNative]::NoActivate($script:hwnd)
    if($CompanionId -eq 1){Register-CatHotkey}
})
$script:window.Add_ContentRendered({
    if(-not $script:initialized){
        $script:initialized=$true
        Move-CatToScreen (Get-ActiveScreen)
        Restore-CompanionPosition
        Update-Fullscreen ($script:wallClock.Elapsed.TotalSeconds)
        if(-not $script:fullscreenSuppressed){ Play-CatSound "greeting" }
    }
})
$script:Cat.Add_MouseLeftButtonDown({
    param($sender,$e)
    Clear-Phase3Visual
    Clear-UpgradeActivity
    $script:dragOrigin = [System.Windows.Forms.Cursor]::Position
    $script:dragStartX = $script:posX; $script:dragStartY = $script:posY
    $script:drag = $true; $script:dragMoved = $false
    $script:chaseUntil = 0; $script:roamUntil = 0
    $script:shake = 0; $script:shakeSign = 0
    $script:vx=0.0; $script:vy=0.0
    $script:lastInteraction = $script:clock.Elapsed.TotalSeconds
    $e.Handled = $true
})
$script:Cat.Add_MouseLeftButtonUp({
    param($sender,$e)
    if ($script:drag -and -not $script:dragMoved) {
        $release = [System.Windows.Forms.Cursor]::Position
        $distance = [Math]::Abs($release.X-$script:dragOrigin.X)+[Math]::Abs($release.Y-$script:dragOrigin.Y)
        if ($distance -le 4) { $script:drag=$false; React-Cat }
        else { $script:dragMoved=$true }
    }
    $e.Handled=$true
})
$script:tray = New-Object System.Windows.Forms.NotifyIcon
$script:catIcon=New-CatTrayIcon
$script:tray.Icon = $script:catIcon
$script:tray.Text = Get-Phase5TrayText
$menu = New-Object System.Windows.Forms.ContextMenuStrip
$showItem = $menu.Items.Add('Show / summon cat'); $showItem.Add_Click({ Show-Cat })
$hideItem = $menu.Items.Add('Hide cat'); $hideItem.Add_Click({ Hide-Cat })
$customizeItem=$menu.Items.Add('Customize character...'); $customizeItem.Add_Click({ Open-Phase5Editor })
if($CompanionId -eq 1){Add-CatStartupMenu $menu}
Add-CompanionMenu $menu
$followItem = $menu.Items.Add('Follow active monitor')
$followItem.CheckOnClick=$true; $followItem.Checked=$script:follow
$followItem.Add_CheckedChanged({ param($sender,$e) $script:follow=$sender.Checked; if($script:follow -and $script:window.IsVisible){Move-CatToScreen (Get-ActiveScreen)} })
$gravityItem=$menu.Items.Add('Gravity and ragdoll physics')
$gravityItem.CheckOnClick=$true; $gravityItem.Checked=$script:gravity
$gravityItem.Add_CheckedChanged({ param($sender,$e) $script:gravity=$sender.Checked; $script:vx=0.0; $script:vy=0.0 })
$ledgeItem=$menu.Items.Add('Land on active window')
$ledgeItem.CheckOnClick=$true; $ledgeItem.Checked=$script:ledge
$ledgeItem.Add_CheckedChanged({ param($sender,$e) $script:ledge=$sender.Checked; Refresh-Ledge })
[void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
$script:moodItem=$menu.Items.Add('Mood: Calm'); $script:moodItem.Enabled=$false
$script:chaseItem=$menu.Items.Add('Play: chase cursor for 10 seconds'); $script:chaseItem.Add_Click({ Start-Chase })
$roamItem=$menu.Items.Add('Wander while awake')
$roamItem.CheckOnClick=$true; $roamItem.Checked=$script:roam
$roamItem.Add_CheckedChanged({ param($sender,$e) $script:roam=$sender.Checked; if(-not $script:roam){$script:roamUntil=0;if(-not $script:drag){$script:vx=0}} })
$quietItem=$menu.Items.Add('Quiet / work mode')
$quietItem.CheckOnClick=$true;$quietItem.Checked=$script:quiet;$script:chaseItem.Enabled=-not $script:quiet
$quietItem.Add_CheckedChanged({
    param($sender,$e) $script:quiet=$sender.Checked
    if ($script:quiet) { Clear-UpgradeActivity; $script:chaseUntil=0; $script:roamUntil=0; if(-not $script:drag){$script:vx=0}; Stop-CatSound; Clear-Phase3Message; Clear-Phase3Visual }
    $script:chaseItem.Enabled=-not $script:quiet
})
$muteItem=$menu.Items.Add('Mute sounds')
$muteItem.CheckOnClick=$true;$muteItem.Checked=$script:muted
$muteItem.Add_CheckedChanged({ param($sender,$e) $script:muted=$sender.Checked; if($script:muted){Stop-CatSound} })
$volMenu=[System.Windows.Forms.ToolStripMenuItem]::new('Sound volume')
$script:volumeItems=@()
foreach($percent in @(15,35,65,100)) {
    $vi=[System.Windows.Forms.ToolStripMenuItem]::new("$percent%")
    $vi.Tag=$percent; $vi.Checked=($percent -eq [int]($script:volume*100))
    $vi.Add_Click({
        param($sender,$e)
        $script:volume=[double]$sender.Tag/100
        foreach($option in $script:volumeItems){$option.Checked=($option -eq $sender)}
        if($null -ne $script:activeSound){try{$script:activeSound.Volume=$script:volume}catch{}}
    })
    $script:volumeItems += $vi
    [void]$volMenu.DropDownItems.Add($vi)
}
[void]$menu.Items.Add($volMenu)
Add-ClimbMenu $menu
Add-ButterflyMenu $menu
Add-BallMenu $menu
Add-LaserMenu $menu
Add-TreatMenu $menu
Add-MouseToyMenu $menu
Add-BasketMenu $menu
Add-SizeMenu $menu
Add-FriendshipMenu $menu
Add-SeasonMenu $menu
Add-ExclusionMenu $menu
Add-AnimationMenu $menu
Add-Phase3Menu $menu
[void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
$exitItem=$menu.Items.Add('Exit'); $exitItem.Add_Click({ $script:window.Close() })
$script:tray.ContextMenuStrip=$menu
$script:tray.Add_DoubleClick({ Show-Cat }); $script:tray.Visible=(-not $SmokeTest)
$context=New-Object System.Windows.Controls.ContextMenu
foreach ($item in @('Customize character...','Play: chase cursor','Summon to active screen','Hide (restore from tray)','Exit')) {
    $m=New-Object System.Windows.Controls.MenuItem; $m.Header=$item
    switch($item) {
      'Customize character...' { $m.Add_Click({ Open-Phase5Editor }) }
      'Play: chase cursor' { $m.Add_Click({ Start-Chase }) }
      'Summon to active screen' { $m.Add_Click({ Move-CatToScreen (Get-ActiveScreen) }) }
      'Hide (restore from tray)' { $m.Add_Click({ Hide-Cat }) }
      'Exit' { $m.Add_Click({ $script:window.Close() }) }
    }
    [void]$context.Items.Add($m)
}
$script:Cat.ContextMenu=$context
$script:timer=New-Object System.Windows.Threading.DispatcherTimer
$script:timer.Interval=[TimeSpan]::FromMilliseconds(25)
$script:timer.Add_Tick({
    if ($script:hwnd -eq [IntPtr]::Zero) { return }
    # Fullscreen detection never uses the frozen behavior clock.
    $wall=$script:wallClock.Elapsed.TotalSeconds
    if ($wall -ge $script:nextFullscreenCheck) { Update-Fullscreen $wall }
    # While fullscreen: only the detection timer runs, not physics or Phase 3.
    if ($script:fullscreenSuppressed) { return }
    if($script:initialized -and $wall -ge $script:nextSave){$script:nextSave=$wall+15;Save-CompanionSettings}
    if($script:manualHidden){$script:timer.Interval=[TimeSpan]::FromMilliseconds(150)}elseif($script:wasSleeping -and -not $script:drag){$script:timer.Interval=[TimeSpan]::FromMilliseconds(50)}else{$script:timer.Interval=[TimeSpan]::FromMilliseconds(25)}
    $t=$script:clock.Elapsed.TotalSeconds
    $dt=Limit ($t-$script:lastTime) 0.008 0.075
    $script:lastTime=$t
    Update-Phase3 $t
    if ($script:manualHidden -or -not $script:window.IsVisible) { return }
    $p=[System.Windows.Forms.Cursor]::Position
    # Monitor follow responds to changes in the foreground monitor, not manual drag position.
    if ($t -ge $script:nextMonitor) {
        $script:nextMonitor=$t+0.35
        Update-Dimensions; Refresh-Ledge
        $focus=Get-ActiveScreen
        if ($script:follow -and -not $script:drag -and $focus.DeviceName -ne $script:lastFocusMonitor) {
            Move-CatToScreen $focus
        }
        $script:lastFocusMonitor=$focus.DeviceName
    }
    if ($script:drag) {
        $dx=$p.X-$script:dragOrigin.X; $dy=$p.Y-$script:dragOrigin.Y
        if ([Math]::Abs($dx)+[Math]::Abs($dy) -gt 4 -and -not $script:dragMoved) {
            $script:dragMoved=$true; $script:happyUntil=0.0; $script:pet=0.0; Play-CatSound 'surprised' $true
        }
        if ($script:dragMoved) {
            $nx=$script:dragStartX+$dx; $ny=$script:dragStartY+$dy
            $script:vx=0.55*$script:vx+0.45*(Limit (($nx-$script:posX)/$dt) -1600 1600)
            $script:vy=0.55*$script:vy+0.45*(Limit (($ny-$script:posY)/$dt) -1600 1600)
            $script:posX=$nx; $script:posY=$ny
            $script:shake=[Math]::Max(0,$script:shake-$dt*2.2)
            $sign=[Math]::Sign($script:vx)
            if ([Math]::Abs($script:vx) -gt 380 -and $sign -ne $script:shakeSign) {
                if($script:shakeSign -ne 0){$script:shake+=1}
                $script:shakeSign=$sign
            }
            if ($script:shake -ge 2.4 -and $t -ge $script:annoyedUntil) {
                $script:annoyedUntil=$t+2.5; $script:shake=0
                Play-CatSound 'annoyed' $true
            }
            $script:lastInteraction=$t
        }
        if ([CatNative]::GetAsyncKeyState(1) -ge 0) {
            $script:drag=$false
            if (-not $script:dragMoved) { React-Cat }
            elseif (-not $script:gravity) { $script:vx=0.0; $script:vy=0.0 }
            $script:lastFocusMonitor=(Get-ActiveScreen).DeviceName
        }
    }
    $screen=[System.Windows.Forms.Screen]::FromPoint(([System.Drawing.Point]::new([int]($script:posX+$script:width/2),[int]($script:posY+$script:height/2))))
    $area=$screen.WorkingArea
    $onGround=$false
    # Optional desktop play is bounded to the current display and never creates happiness.
    $chasing=($t -lt $script:chaseUntil -and -not $script:quiet -and -not $script:drag)
    $idleNow=$t-$script:lastInteraction
    if ($script:roam -and -not $script:quiet -and $idleNow -lt 40 -and $idleNow -gt 4 -and $t -ge $script:nextRoam -and -not $script:drag -and -not $chasing) {
        $script:roamUntil=$t+3.5
        $script:nextRoam=$t+12
        $script:roamDir=if($script:posX -lt $area.Left+30){1}elseif($script:posX+$script:width -gt $area.Right-30){-1}else{(Get-Random -InputObject @(-1,1))}
    }
    $wandering=($script:roam -and $t -lt $script:roamUntil -and $idleNow -lt 40 -and -not $script:quiet -and -not $script:drag -and -not $chasing)
    $walking=$false
    if ($chasing -or $wandering) {
        $targetVel=0.0
        if ($chasing) {
            $delta=$p.X-($script:posX+$script:width*.5)
            # Keep a gap from the cursor so she does not obstruct clicks.
            if ([Math]::Abs($delta) -gt 180) { $targetVel=Limit ($delta*1.5) -190 190 }
        } else { $targetVel=$script:roamDir*85 }
        $script:vx=$targetVel
        $walking=[Math]::Abs($targetVel) -gt 10
        if(-not $script:gravity) { $script:posX+=$targetVel*$dt }
    }
    if($t -lt $script:climbUntil -and -not $script:drag){Update-Climb $t $dt $area;$walking=$true}
    elseif (-not $script:drag -and $script:gravity) {
        $previousFoot=$script:posY+$script:foot
        $script:vy=Limit ($script:vy+1350*$dt) -1800 1800
        $script:vx *= [Math]::Exp(-1.1*$dt)
        $script:posX += $script:vx*$dt
        $script:posY += $script:vy*$dt
        $minX=$area.Left; $maxX=[Math]::Max($minX,$area.Right-$script:width)
        if($script:posX -lt $minX){$script:posX=$minX;$script:vx=[Math]::Abs($script:vx)*0.35}
        if($script:posX -gt $maxX){$script:posX=$maxX;$script:vx=-[Math]::Abs($script:vx)*0.35}
        if($script:posY -lt $area.Top){$script:posY=$area.Top;$script:vy=[Math]::Abs($script:vy)*0.2}
        $floor=[double]$area.Bottom
        # Treat the active non-maximized window's top edge as a one-way platform.
        $r=$script:ledgeRect
        $center=$script:posX+$script:width*0.52
        if ($null -ne $r -and $r.Top -gt ($area.Top+$script:foot+4) -and $r.Top -lt $floor -and $center -gt ($r.Left+22) -and $center -lt ($r.Right-22) -and $previousFoot -le ($r.Top+3) -and $script:vy -ge 0) { $floor=[double]$r.Top }
        if ($script:posY+$script:foot -ge $floor) {
            $script:posY=$floor-$script:foot
            $impact=[Math]::Max(0,$script:vy)
            if ($impact -gt 115) {
                $script:vy=-$impact*(Limit (0.18+$impact/4000) 0.18 0.36)
                if($impact -gt 270){ Play-CatSound "surprised" }
                $script:landImpact=Limit ($impact/900) 0 0.23
                $script:springs.left.v-=35; $script:springs.right.v+=35
            } else { $script:vy=0.0; $onGround=$true }
            $script:vx *= [Math]::Exp(-7*$dt)
            if ([Math]::Abs($script:vx) -lt 5) { $script:vx=0.0 }
        }
    } elseif(-not $script:drag) {
        # With gravity off, leave the cat where released but keep it reachable.
        $script:posX=Limit $script:posX $area.Left ([Math]::Max($area.Left,$area.Right-$script:width))
        $script:posY=Limit $script:posY $area.Top ([Math]::Max($area.Top,$area.Bottom-$script:foot))
    }
    Update-Toy $t $dt $area $p
    Send-Position
    # Happiness is triggered only by a completed left click, never by hover.
    $happy=$t -lt $script:happyUntil
    if (-not $happy) { $script:pet=Limit ($script:pet-$dt*0.5) 0 1 }
    $idle=$t-$script:lastInteraction
    $contextMode=Get-Phase3VisualMode $t
    if($script:toyMode -or $t -lt $script:climbUntil -or $t -lt $script:animationUntil){$contextMode=''}
    $sleep=($idle -ge 45 -and -not $script:drag -and -not $happy -and [Math]::Abs($script:vy) -lt 20 -and [string]::IsNullOrEmpty($contextMode))
    $yawning=($idle -ge 23 -and $idle -lt 24.5 -and -not $happy -and -not $script:drag)
    $stretch=($idle -ge 12 -and $idle -lt 13.8 -and -not $happy -and -not $script:drag)
    $air=($script:gravity -and -not $onGround -and [Math]::Abs($script:vy) -gt 80)
    $annoyed=($t -lt $script:annoyedUntil -and -not $happy)
    $startled=($script:drag -and $script:dragMoved -or $air)
    # One sleep-onset purr at most every 15 real-time minutes, across naps.
    # Never restart a purr in the middle of a nap. Petting purr is independent.
    if($sleep -and -not $script:wasSleeping) {
        if($wall-$script:lastSleepPurrWall -ge 900 -and -not $script:muted -and -not $script:quiet -and $script:volume -gt 0 -and $script:activeEffect -ne 'purr'){
            $script:lastSleepPurrWall=$wall
            Play-CatSound 'purr' $true
        }
    } elseif(-not $sleep -and -not $happy -and $script:activeEffect -eq 'purr') {
        Stop-CatSound
    }
    $script:wasSleeping=$sleep
    $moodNow=if($annoyed){'Annoyed'}elseif($startled){'Startled'}elseif($happy){'Happy'}elseif($sleep){'Sleeping'}elseif($yawning){'Sleepy'}elseif($chasing -or $wandering){'Playful'}else{'Calm'}
    if($moodNow -ne $script:mood){$script:mood=$moodNow;$script:moodItem.Text='Mood: '+$moodNow}
    $motion=0.0
    if ($script:gravity -and ($script:dragMoved -and $script:drag -or $air -or [Math]::Abs($script:vx) -gt 20)) { $motion=Limit (-$script:vx/55) -25 25 }
    $headTarget=$motion*0.65; $bodyTarget=$motion*0.7
    $leftTarget=-$motion*0.8; $rightTarget=-$motion*1.05
    $tailTarget=[Math]::Sin($t*2.3)*6-$motion*1.5
    if($air){$leftTarget-=8;$rightTarget+=8}
    if($walking){$leftTarget+=[Math]::Sin($t*15)*20;$rightTarget-=[Math]::Sin($t*15)*20;$headTarget+=[Math]::Sin($t*15)*2}
    if($annoyed){$tailTarget+=[Math]::Sin($t*20)*28;$headTarget-=5}
    if($happy){$headTarget+=[Math]::Sin($t*8)*3;$tailTarget+=[Math]::Sin($t*15)*20;$leftTarget+=[Math]::Sin($t*10)*5;$rightTarget-=[Math]::Sin($t*10)*5}
    if($sleep){$headTarget=12;$bodyTarget=4;$leftTarget=-6;$rightTarget=6;$tailTarget=-8}
    if($stretch){$leftTarget=-16;$rightTarget=16;$headTarget=-7;$tailTarget=18}
    if($happy -or $script:drag -or $air -or $annoyed -or $walking -or $yawning -or $stretch -or $script:quiet){
        $contextMode=''
    }
    Set-Phase3Scene $contextMode $t
    switch($contextMode){
        'Typing' {$headTarget+=4+2*[Math]::Sin($t*6);$tailTarget+=5*[Math]::Sin($t*5)}
        'Reading' {$headTarget+=5+2*[Math]::Sin($t*2)}
        'Listening' {$headTarget+=7*[Math]::Sin($t*3);$tailTarget-=4}
        'Wave' {$headTarget-=4*[Math]::Sin($t*4);$tailTarget+=9*[Math]::Sin($t*6)}
    }
    $script:BodyAngle.Angle=Step-Joint $script:springs.body $bodyTarget $dt 65 12 24
    $script:HeadAngle.Angle=Step-Joint $script:springs.head $headTarget $dt 85 12 22
    $script:LeftLeg.Angle=Step-Joint $script:springs.left $leftTarget $dt 65 10 35
    $script:RightLeg.Angle=Step-Joint $script:springs.right $rightTarget $dt 60 9 35
    $script:TailAngle.Angle=Step-Joint $script:springs.tail $tailTarget $dt 50 8 42
    $earTwitch=0.0
    if ($happy) { $earTwitch=[Math]::Sin($t*15)*4 } elseif (-not $sleep -and ($t % 7) -lt 0.5) { $earTwitch=[Math]::Sin($t*25)*3 }
    $script:EarL.Angle=$earTwitch-$motion*0.12
    $script:EarR.Angle=-$earTwitch-$motion*0.12
    $script:landImpact *= [Math]::Exp(-8*$dt)
    $breath=[Math]::Sin($t*2.2)*0.012
    $script:Squash.ScaleY=1-$script:landImpact+$breath
    $script:Squash.ScaleX=1+$script:landImpact*0.7-$breath*0.5
    if($stretch){$script:Squash.ScaleY+=0.10}
    $script:Bob.Y=0
    if($happy -and -not $script:drag){$script:Bob.Y=-[Math]::Abs([Math]::Sin($t*9))*((3+7*$script:pet))}
    $script:Eyes.Opacity=1; $script:HappyEyes.Opacity=0; $script:SleepEyes.Opacity=0
    $script:AngryBrows.Opacity=0; $script:Frown.Opacity=0; $script:Surprise.Opacity=0
    $script:EyeLook.X=0; $script:EyeLook.Y=0
    $script:Smile.Opacity=1; $script:Grin.Opacity=0; $script:Tongue.Opacity=0; $script:Yawn.Opacity=0
    $script:Heart.Opacity=0; $script:Heart2.Opacity=0; $script:SleepText.Opacity=0
    $script:BlushL.Opacity=0; $script:BlushR.Opacity=0
    if($annoyed){
        $script:AngryBrows.Opacity=1; $script:Frown.Opacity=1; $script:Smile.Opacity=0
    } elseif($startled){
        $script:Smile.Opacity=0; $script:Surprise.Opacity=1
    } elseif($happy){
        $script:Eyes.Opacity=0;$script:HappyEyes.Opacity=1
        $script:Smile.Opacity=0;$script:Grin.Opacity=1;$script:Tongue.Opacity=1
        $fade=Limit (($script:happyUntil-$t)*2) 0 1
        $script:Heart.Opacity=$fade; $script:Heart2.Opacity=$fade*$script:pet
        $script:BlushL.Opacity=0.45+0.4*$script:pet; $script:BlushR.Opacity=$script:BlushL.Opacity
    } elseif($chasing -or $wandering) {
        $script:EyeLook.X=Limit (($p.X-($script:posX+$script:width*.5))/90) -5 5
    } elseif($sleep -or $yawning) {
        $script:Eyes.Opacity=0;$script:SleepEyes.Opacity=1
        if($sleep){$script:SleepText.Opacity=0.55+0.35*[Math]::Sin($t*2)}
        if($yawning){$script:Smile.Opacity=0;$script:Yawn.Opacity=1}
    }
    if($contextMode -eq 'Typing' -or $contextMode -eq 'Reading'){
        $script:EyeLook.X=2*[Math]::Sin($t*2.5); $script:EyeLook.Y=4
    } elseif($contextMode -eq 'Listening'){
        $script:EyeLook.X=Limit (($p.X-($script:posX+$script:width*.5))/90) -5 5
    }
    if(-not $happy -and -not $sleep -and -not $yawning -and -not $annoyed -and -not $startled -and -not $contextMode -and -not $script:quiet){
        $script:EyeLook.X=Limit (($p.X-$script:posX-$script:width*.5)/110) -5 5
        $script:EyeLook.Y=Limit (($p.Y-$script:posY-$script:height*.4)/100) -4 4
    }
    $groom=($idle -ge 30 -and $idle -lt 35 -and -not $happy -and -not $script:drag -and -not $startled -and -not $script:quiet -and -not $contextMode)
    $script:GroomPaw.Visibility=if($groom){'Visible'}else{'Collapsed'}
    if($groom){$script:GroomAngle.Angle=-30+25*[Math]::Sin($t*8);$script:Tongue.Opacity=[Math]::Max(0,[Math]::Sin($t*8));$script:HeadAngle.Angle=8+6*[Math]::Sin($t*8)}
    $script:RestTilt.Angle=0
    if(-not $happy -and -not $script:drag -and -not $startled -and -not $walking -and -not $contextMode -and -not $groom){
        if($sleep){$script:Squash.ScaleY*=0.77;$script:Squash.ScaleX*=0.82;$script:RestTilt.Angle=63;$script:Bob.Y=28;$script:BodyAngle.Angle=12;$script:HeadAngle.Angle=16;$script:LeftLeg.Angle=-24;$script:RightLeg.Angle=26}
        elseif($idle -gt 7 -and -not $stretch -and -not $yawning){$script:Squash.ScaleY*=0.89;$script:LeftLeg.Angle=-16;$script:RightLeg.Angle=16}
    }
    if($sleep -and ($idle % 17) -lt 1.6){
        $dream=[Math]::Sin($t*19);$script:EarL.Angle=5*$dream;$script:EarR.Angle=-3*$dream
        $script:LeftLeg.Angle+=5*$dream;$script:RightLeg.Angle-=3*$dream;$script:TailAngle.Angle+=8*[Math]::Sin($t*10)
    }
    if($idle -gt 35 -and $idle -lt 39 -and -not $happy -and -not $script:drag -and -not $script:quiet -and -not $contextMode -and ($script:posX -lt $area.Left+16 -or $script:posX+$script:width -gt $area.Right-16)){
        $script:Cat.Opacity=1;$script:PeekShift.X=if($script:posX -lt $area.Left+16){-62}else{62};$script:Squash.ScaleY*=0.9;$script:HeadAngle.Angle=if($script:posX -lt $area.Left+16){12}else{-12}
    }else{$script:Cat.Opacity=1;$script:PeekShift.X=0}
    $script:BasketScene.Visibility=if($sleep -and $script:basket -ne 'None'){'Visible'}else{'Collapsed'}
    if($script:toyMode -and -not $happy -and -not $sleep -and -not $script:drag){
        $script:EyeLook.X=Limit (([Windows.Controls.Canvas]::GetLeft($script:ToyScene)-110)/15) -5 5
        $script:EyeLook.Y=3
        $script:TailAngle.Angle=12*[Math]::Sin($t*8)
        if($script:toyMode -eq 'Treat'){$script:Tongue.Opacity=[Math]::Max(0,[Math]::Sin($t*10))}
        else{$script:Bob.Y=-5*[Math]::Abs([Math]::Sin($t*7));$script:LeftLeg.Angle=12*[Math]::Sin($t*7)}
    }
    Update-CustomAnimation $t
    $blink=$t-$script:nextBlink
    if($blink -ge 0 -and $blink -lt 0.23){$script:EyeScale.ScaleY=[Math]::Max(0.07,[Math]::Abs([Math]::Cos($blink/0.23*[Math]::PI)))}
    else{$script:EyeScale.ScaleY=1;if($blink -ge 0.23){$script:nextBlink=$t+(Get-Random -Minimum 3 -Maximum 8)}}
})
if($SmokeTest){Write-Host "Companion initialization and menu construction OK";return}
$script:timer.Start()
$app=New-Object System.Windows.Application
$app.ShutdownMode=[System.Windows.ShutdownMode]::OnMainWindowClose
[void]$app.Run($script:window)
} catch {
    if(-not $SmokeTest){[System.Windows.MessageBox]::Show($_.Exception.ToString(),'Floating Cat - startup error') | Out-Null}
    Write-Error $_
} finally {
    if($script:initialized -and (Get-Command Save-CompanionSettings -ErrorAction SilentlyContinue)){Save-CompanionSettings}
    if($script:hwnd -ne [IntPtr]::Zero -and $CompanionId -eq 1){try{[void][CatNative]::UnregisterHotKey($script:hwnd,716)}catch{}}
    if($script:timer){$script:timer.Stop()}
    if(Get-Command Suspend-Phase5Editor -ErrorAction SilentlyContinue){Suspend-Phase5Editor}
    foreach($player in $script:sounds.Values){try{$player.Close()}catch{}}
    if($script:tray){$script:tray.Visible=$false;$script:tray.Dispose()}
    if($script:catIcon){$script:catIcon.Dispose()}
    $mutex.ReleaseMutex();$mutex.Dispose()
}
