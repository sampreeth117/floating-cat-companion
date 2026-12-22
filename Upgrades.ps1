# Phase 6: offline desktop pet extensions. All updates run on the existing dispatcher.

$script:GroomPaw=$script:window.FindName('GroomPaw')
$script:GroomAngle=$script:window.FindName('GroomAngle')

$script:climbUntil=0.0
function Start-Climb {
    if($script:quiet -or (Test-Fullscreen) -or (Test-AppExclusion) -or $script:fullscreenSuppressed -or -not $script:window.IsVisible){return}
    if($null -eq $script:ledgeRect){return}
    $script:toyMode='';$script:toyUntil=0;$script:animationUntil=0
    $script:climbUntil=$script:clock.Elapsed.TotalSeconds+12
    $script:lastInteraction=$script:clock.Elapsed.TotalSeconds
    Clear-Phase3Visual
}
function Update-Climb($t,$dt,$area){
    if($t -ge $script:climbUntil -or $script:drag -or $script:quiet -or $null -eq $script:ledgeRect){$script:climbUntil=0;return}
    $r=$script:ledgeRect
    if($r.Top -lt $area.Top+$script:foot -or $r.Top -gt $area.Bottom){$script:climbUntil=0;return}
    $x=Limit ($r.Left-$script:width*.52+30) $area.Left ([Math]::Max($area.Left,$area.Right-$script:width))
    $y=$r.Top-$script:foot
    if([Math]::Abs($script:posX-$x) -gt 8){$script:posX+=Limit ($x-$script:posX) (-200*$dt) (200*$dt)}
    else{$script:posX=$x;$script:posY+=Limit ($y-$script:posY) (-260*$dt) (260*$dt)}
    $script:vx=0;$script:vy=0
    if([Math]::Abs($script:posY-$y) -lt 4 -and [Math]::Abs($script:posX-$x) -lt 9){$script:posY=$y;$script:climbUntil=0}
}



function Add-ClimbMenu($menu) {
$i=$menu.Items.Add('Climb active window edge');$i.Add_Click({Start-Climb})
}

$script:ToyScene=$script:window.FindName('ToyScene')
$script:ToyBall=$script:window.FindName('ToyBall')
$script:ToyButterfly=$script:window.FindName('ToyButterfly')
$script:ToyLaser=$script:window.FindName('ToyLaser')
$script:ToyTreat=$script:window.FindName('ToyTreat')
$script:ToyMouse=$script:window.FindName('ToyMouse')

$script:toyMode=''
$script:toyUntil=0.0
$script:toyStart=0.0
$script:nextHunt=18.0
function Start-Toy([string]$mode,[bool]$automatic=$false) {
    if($script:quiet -or (Test-Fullscreen) -or (Test-AppExclusion) -or $script:fullscreenSuppressed -or -not $script:window.IsVisible){return}
    $t=$script:clock.Elapsed.TotalSeconds
    $script:climbUntil=0;$script:animationUntil=0
    $script:toyMode=$mode;$script:toyStart=$t;$script:toyUntil=$t+8
    if(-not $automatic){$script:lastInteraction=$t; Play-CatSound 'chirp'}
    $script:chaseUntil=0;$script:roamUntil=0;Clear-Phase3Visual
}
function Update-Toy($t,$dt,$area,$p){
    if(-not $script:quiet -and $script:climbUntil -le $t -and $script:toyMode -eq '' -and $t -ge $script:nextHunt -and $t-$script:lastInteraction -lt 35 -and $t-$script:lastInteraction -gt 15 -and -not $script:drag){
        $script:nextHunt=$t+45;Start-Toy 'Butterfly' $true
    }
    $active=$script:toyMode -ne '' -and $t -lt $script:toyUntil -and -not $script:drag -and -not $script:quiet -and $t-$script:lastInteraction -lt 45
    $script:ToyScene.Visibility=if($active){'Visible'}else{'Collapsed'}
    if(-not $active){$script:toyMode='';return}
    $elapsed=$t-$script:toyStart
    foreach($n in @('Ball','Butterfly','Laser','Treat','Mouse')){
        $script:window.FindName("Toy$n").Visibility=if($n -eq $script:toyMode){'Visible'}else{'Collapsed'}
    }
    $direction=if($script:posX+$script:width -gt $area.Right-80){-1}else{1}
    $x=if($direction -eq 1){164}else{12}
    $y=145.0
    switch($script:toyMode){
        'Butterfly'{$x+=14*[Math]::Sin($elapsed*3);$y=78+24*[Math]::Sin($elapsed*5)}
        'Ball'{$x+=10*[Math]::Sin($elapsed*3);$y=145-40*[Math]::Abs([Math]::Sin($elapsed*4))*[Math]::Exp(-$elapsed*.25)}
        'Mouse'{$x+=12*[Math]::Sin($elapsed*5);$y=150-5*[Math]::Abs([Math]::Sin($elapsed*6))}
        'Treat'{$x=103;$y=150-$elapsed*4;if($elapsed -gt 3){$script:toyUntil=$t;Add-FriendshipPoint}}
        'Laser'{$x=Limit (($p.X-$script:posX)*220/$script:width) 8 182;$y=Limit (($p.Y-$script:posY)*232/$script:height) 20 180;$direction=[Math]::Sign($p.X-$script:posX-$script:width/2)}
    }
    [Windows.Controls.Canvas]::SetLeft($script:ToyScene,$x)
    [Windows.Controls.Canvas]::SetTop($script:ToyScene,$y)
    if($script:toyMode -eq 'Treat'){$direction=0}
    $script:posX=Limit ($script:posX+$direction*38*$dt) $area.Left ([Math]::Max($area.Left,$area.Right-$script:width))
}



function Add-ButterflyMenu($menu) {
$i=$menu.Items.Add('Play: hunt butterfly');$i.Add_Click({Start-Toy 'Butterfly'})
}


function Add-BallMenu($menu) {
$i=$menu.Items.Add('Play: throw ball');$i.Add_Click({Start-Toy 'Ball'})
}


function Add-LaserMenu($menu) {
$i=$menu.Items.Add('Play: laser pointer');$i.Add_Click({Start-Toy 'Laser'})
}


function Add-TreatMenu($menu) {
$i=$menu.Items.Add('Feed a virtual treat');$i.Add_Click({Start-Toy 'Treat'})
}


function Add-MouseToyMenu($menu) {
$i=$menu.Items.Add('Play: toy mouse');$i.Add_Click({Start-Toy 'Mouse'})
}

$script:BasketScene=$script:window.FindName('BasketScene')
$script:BasketBase=$script:window.FindName('BasketBase')
$script:BasketCushion=$script:window.FindName('BasketCushion')
$script:basket='None'
function Select-Basket([string]$name){
    $script:basket=$name
    $color=switch($name){'Wicker'{'#F2DCC1'} 'Cloud'{'#B7DDEB'} 'Rose'{'#F5BCD0'} default{'#F2DCC1'}}
    $script:BasketCushion.Fill=[Windows.Media.BrushConverter]::new().ConvertFromString($color)
}



function Add-BasketMenu($menu) {
$sub=New-Object System.Windows.Forms.ToolStripMenuItem 'Sleeping basket'
    foreach($name in @('None','Wicker','Cloud','Rose')){$i=$sub.DropDownItems.Add($name);$i.Add_Click({param($sender,$e) Select-Basket $sender.Text})}
    [void]$menu.Items.Add($sub)
}

$script:settingsPath=Join-Path $PSScriptRoot $(if($CompanionId -le 1){'CompanionSettings.json'}else{"CompanionSettings-$CompanionId.json"})
$script:friendship=0
$script:scale=0.7
$script:exclusions=@()
$script:excludedForeground=$false
$script:nextSave=0.0
$script:savedPosition=$null
$script:customFrames=@()
function Read-CompanionSettings {
    try{
        if(-not (Test-Path -LiteralPath $script:settingsPath)){return}
        $s=Get-Content -LiteralPath $script:settingsPath -Raw | ConvertFrom-Json
        if($s.version -ne 1){return}
        foreach($key in @('muted','quiet','roam','follow','gravity','ledge','phase3Aware','phase3PowerAlerts')){
            if($s.$key -is [bool]){Set-Variable -Name $key -Scope Script -Value $s.$key}
        }
        if($s.frames.Count -ge 2){$script:customFrames=Convert-AnimationFrames ((@(foreach($frame in $s.frames){(@(foreach($n in $frame){([double]$n).ToString([Globalization.CultureInfo]::InvariantCulture)}) -join ',')})) -join "`n")}
        $script:exclusions=@($s.exclusions | Where-Object {$_ -match '^[a-zA-Z0-9_. -]{1,64}$'} | Select-Object -First 50)
        if($s.basket -in @('None','Wicker','Cloud','Rose')){Select-Basket $s.basket}
        if($null -ne $s.scale){Set-CompanionScale ([double]$s.scale)}
        if($null -ne $s.volume){$script:volume=Limit ([double]$s.volume) 0 1}
        if($null -ne $s.friendship){$script:friendship=[int](Limit ([double]$s.friendship) 0 1000000)}
        if($null -ne $s.x -and $null -ne $s.y){$script:savedPosition=[pscustomobject]@{X=[int]$s.x;Y=[int]$s.y}}
    }catch{Write-Warning 'Could not read companion settings; defaults are retained.'}
}
function Save-CompanionSettings {
    try{
        $s=@{version=1;x=[int]$script:posX;y=[int]$script:posY;volume=$script:volume;friendship=$script:friendship;scale=$script:scale;basket=$script:basket;exclusions=@($script:exclusions);frames=@($script:customFrames)}
        foreach($key in @('muted','quiet','roam','follow','gravity','ledge','phase3Aware','phase3PowerAlerts')){$s[$key]=Get-Variable -Name $key -Scope Script -ValueOnly}
        $tmp=$script:settingsPath+'.tmp'
        $s|ConvertTo-Json -Depth 6|Set-Content -LiteralPath $tmp -Encoding UTF8
        if(Test-Path -LiteralPath $script:settingsPath){[IO.File]::Replace($tmp,$script:settingsPath,[System.Management.Automation.Language.NullString]::Value)}else{[IO.File]::Move($tmp,$script:settingsPath)}
    }catch{Write-Warning 'Could not save companion settings.'}
}
function Restore-CompanionPosition {
    if($null -eq $script:savedPosition){return}
    $p=$script:savedPosition
    $area=[System.Windows.Forms.Screen]::FromPoint([Drawing.Point]::new($p.X,$p.Y)).WorkingArea
    $script:posX=Limit $p.X $area.Left ([Math]::Max($area.Left,$area.Right-$script:width))
    $script:posY=Limit $p.Y $area.Top ([Math]::Max($area.Top,$area.Bottom-$script:foot))
    Send-Position
}
function Add-FriendshipPoint {
    $script:friendship=[Math]::Min(1000000,$script:friendship+1)
    if($script:friendItem){$script:friendItem.Text=('Friendship: level '+(1+[Math]::Floor([Math]::Sqrt($script:friendship/5))))}
}
function Add-FriendshipMenu($menu){
    $script:friendItem=$menu.Items.Add('Friendship');$script:friendItem.Enabled=$false
    $script:friendItem.Text=('Friendship: level '+(1+[Math]::Floor([Math]::Sqrt($script:friendship/5))))
}


function Set-CompanionScale([double]$scale){
    $script:scale=Limit $scale 0.4 1.5
    $oldFoot=$script:foot
    $script:window.Width=220*$script:scale;$script:window.Height=232*$script:scale
    if($script:hwnd -ne [IntPtr]::Zero){$script:window.UpdateLayout();Update-Dimensions;$script:posY+=$oldFoot-$script:foot;Restore-CompanionBounds;Send-Position}
}
function Restore-CompanionBounds {
    $area=[System.Windows.Forms.Screen]::FromPoint([Drawing.Point]::new([int]$script:posX,[int]$script:posY)).WorkingArea
    $script:posX=Limit $script:posX $area.Left ([Math]::Max($area.Left,$area.Right-$script:width))
    $script:posY=Limit $script:posY $area.Top ([Math]::Max($area.Top,$area.Bottom-$script:foot))
}
function Add-SizeMenu($menu){
    $sub=New-Object System.Windows.Forms.ToolStripMenuItem 'Size (40-150%)'
    $hostItem=New-Object System.Windows.Forms.ToolStripControlHost ([System.Windows.Forms.TrackBar]::new())
    $slider=$hostItem.Control;$slider.Minimum=40;$slider.Maximum=150;$slider.TickFrequency=10;$slider.Value=[int]($script:scale*100);$slider.Width=180
    $slider.Add_ValueChanged({param($sender,$e) Set-CompanionScale ($sender.Value/100.0)})
    [void]$sub.DropDownItems.Add($hostItem);[void]$menu.Items.Add($sub)
}


function Set-SeasonalOutfit([string]$name){
    $p=Copy-Phase5Profile $script:p5Active
    $p.Name=$name
    $palette=$script:p5Presets[$name]
    $p.Fur=$palette[0];$p.Eye=$palette[1];$p.Outline=$palette[2];$p.Accent=$palette[3]
    switch($name){
        'Winter snow'{$p.Head='Cap';$p.Neck='Scarf'}
        'Spring garden'{$p.Head='Flower';$p.Neck='Collar'}
        'Autumn pumpkin'{$p.Head='Bow';$p.Neck='Scarf'}
        'Festival sparkle'{$p.Head='Bow';$p.Neck='Bow tie'}
    }
    try{Save-Phase5Profile $p;Set-Phase5Appearance $p;$script:tray.Text=Get-Phase5TrayText}catch{[void][Windows.MessageBox]::Show($_.Exception.Message,'Outfit')}
}



function Add-SeasonMenu($menu) {
$sub=New-Object System.Windows.Forms.ToolStripMenuItem 'Seasonal outfits'
    foreach($name in @('Winter snow','Spring garden','Autumn pumpkin','Festival sparkle')){$i=$sub.DropDownItems.Add($name);$i.Add_Click({param($sender,$e) Set-SeasonalOutfit $sender.Text})}
    [void]$menu.Items.Add($sub)
}

function Test-AppExclusion {
    if($script:exclusions.Count -eq 0){$script:excludedForeground=$false;return $false}
    $name=[CatNative]::ForegroundProcessName([CatNative]::GetForegroundWindow())
    if(-not $name){return $script:excludedForeground}
    $cls=[CatNative]::ClassName([CatNative]::GetForegroundWindow())
    if($cls -in @('Shell_TrayWnd','Shell_SecondaryTrayWnd','#32768','NotifyIconOverflowWindow')){return $script:excludedForeground}
    $script:excludedForeground=($name -in $script:exclusions)
    return $script:excludedForeground
}
function Edit-AppExclusions {
    Add-Type -AssemblyName Microsoft.VisualBasic
    $value=[Microsoft.VisualBasic.Interaction]::InputBox('Enter process names separated by commas (e.g. game, vlc). Enter NONE to clear; Cancel leaves it unchanged.','Hide in selected apps',($script:exclusions -join ', '))
    if(-not $value){return}
    if($value -eq 'NONE'){$value=''}
    $script:exclusions=@($value -split ',' | ForEach-Object {$_.Trim() -replace '\.exe$',''} | Where-Object {$_ -match '^[a-zA-Z0-9_. -]{1,64}$'} | Select-Object -Unique -First 50)
    Save-CompanionSettings
}



function Add-ExclusionMenu($menu) {
$i=$menu.Items.Add('Hide in selected applications...');$i.Add_Click({Edit-AppExclusions})
}

function Register-CatHotkey {
    $script:hotkeyHook=[Windows.Interop.HwndSourceHook]{
        param([IntPtr]$hw,[int]$msg,[IntPtr]$wp,[IntPtr]$lp,[ref]$handled)
        if($msg -eq 0x312 -and $wp.ToInt64() -eq 716){
            $handled.Value=$true
            if($script:manualHidden){Show-Cat}else{Hide-Cat}
        }
        return [IntPtr]::Zero
    }
    $script:hotSource=[Windows.Interop.HwndSource]::FromHwnd($script:hwnd)
    $script:hotSource.AddHook($script:hotkeyHook)
    if(-not [CatNative]::RegisterHotKey($script:hwnd,716,0x4003,0x48)){Write-Warning 'Ctrl+Alt+H is already registered.'}
}


function New-CatTrayIcon {
    $bmp=[Drawing.Bitmap]::new(32,32)
    $g=[Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode=[Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $fur=[Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(131,215,219))
    $dark=[Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(56,84,92))
    try{
        $g.FillPolygon($fur,[Drawing.Point[]]@([Drawing.Point]::new(4,14),[Drawing.Point]::new(4,2),[Drawing.Point]::new(14,9),[Drawing.Point]::new(19,9),[Drawing.Point]::new(28,2),[Drawing.Point]::new(28,14)))
        $g.FillEllipse($fur,2,7,28,23)
        $g.FillEllipse($dark,8,15,5,8);$g.FillEllipse($dark,20,15,5,8)
        $g.FillEllipse($dark,15,23,3,2)
        $h=$bmp.GetHicon()
        try{return ([Drawing.Icon]::FromHandle($h)).Clone()}finally{[void][CatNative]::DestroyIcon($h)}
    }finally{$g.Dispose();$bmp.Dispose();$fur.Dispose();$dark.Dispose()}
}


$script:animationUntil=0.0
$script:animationStart=0.0
function Convert-AnimationFrames([string]$source){
    $frames=@()
    foreach($line in ($source -split '\r?\n')){
        if([string]::IsNullOrWhiteSpace($line)){continue}
        $v=$line -split ','
        if($v.Count -ne 7){throw 'Each row needs time, head, body, tail, left leg, right leg, ear.'}
        $n=@(foreach($value in $v){[double]::Parse($value.Trim(),[Globalization.CultureInfo]::InvariantCulture)})
        if([double]::IsNaN($n[0]) -or [double]::IsInfinity($n[0]) -or $n[0] -lt 0 -or $n[0] -gt 10 -or ($frames.Count -and $n[0] -le $frames[-1][0])){throw 'Time must increase from 0 to 10 seconds.'}
        foreach($angle in $n[1..6]){if([double]::IsNaN($angle) -or [double]::IsInfinity($angle) -or [Math]::Abs($angle) -gt 40){throw 'Use angles between -40 and 40.'}}
        $frames+=,($n)
        if($frames.Count -gt 40){throw 'Maximum 40 keyframes.'}
    }
    if($frames.Count -lt 2 -or $frames[0][0] -ne 0 -or [double]::IsNaN($frames[-1][0])){throw 'Enter at least two frames starting at time zero.'}
    return ,$frames
}
function Start-CustomAnimation {
    if($script:customFrames.Count -lt 2 -or $script:fullscreenSuppressed -or $script:quiet -or (Test-Fullscreen) -or (Test-AppExclusion)){return}
    $script:animationStart=$script:clock.Elapsed.TotalSeconds
    $script:animationUntil=$script:animationStart+$script:customFrames[-1][0]
    $script:lastInteraction=$script:animationStart
}
function Edit-CustomAnimation {
    Add-Type -AssemblyName Microsoft.VisualBasic
    $default="0,0,0,0,0,0,0;0.5,15,5,-20,20,-20,10;1,0,0,0,0,0,0"
    if($script:customFrames.Count -ge 2){$default=(@(foreach($frame in $script:customFrames){(@(foreach($n in $frame){([double]$n).ToString([Globalization.CultureInfo]::InvariantCulture)}) -join ',')}) -join ';')}
    $value=[Microsoft.VisualBasic.Interaction]::InputBox('Keyframes separated by semicolons. Each: time,head,body,tail,left leg,right leg,ears. Times 0-10s, angles -40 to 40.','Create animation',$default)
    if(-not $value){return}
    try{$script:customFrames=Convert-AnimationFrames ($value -replace ';',"`n");Save-CompanionSettings;Start-CustomAnimation}catch{[void][Windows.MessageBox]::Show($_.Exception.Message,'Animation editor')}
}
function Update-CustomAnimation($t){
    if($t -ge $script:animationUntil -or $script:drag -or $script:quiet){return}
    $elapsed=$t-$script:animationStart
    $a=$script:customFrames[0];$b=$script:customFrames[-1]
    for($i=1;$i -lt $script:customFrames.Count;$i++){if($script:customFrames[$i][0] -ge $elapsed){$a=$script:customFrames[$i-1];$b=$script:customFrames[$i];break}}
    $f=Limit (($elapsed-$a[0])/($b[0]-$a[0])) 0 1
    $names=@('HeadAngle','BodyAngle','TailAngle','LeftLeg','RightLeg','EarL')
    for($i=0;$i -lt 6;$i++){$script:window.FindName($names[$i]).Angle=$a[$i+1]+($b[$i+1]-$a[$i+1])*$f}
    $script:EarR.Angle=-$script:EarL.Angle
}



function Add-AnimationMenu($menu) {
$i=$menu.Items.Add('Create custom animation...');$i.Add_Click({Edit-CustomAnimation})
    $i=$menu.Items.Add('Play saved animation');$i.Add_Click({Start-CustomAnimation})
}

function Add-CompanionMenu($menu){
    if($CompanionId -ne 1){return}
    $sub=New-Object System.Windows.Forms.ToolStripMenuItem 'Add another cat'
    foreach($id in 2..4){
        $i=$sub.DropDownItems.Add("Companion $id");$i.Tag=$id
        $i.Add_Click({
            param($sender,$e)
            $exe=Join-Path $PSScriptRoot 'FloatingCat.exe'
            if(Test-Path -LiteralPath $exe){Start-Process -FilePath $exe -ArgumentList @([string]$sender.Tag)}
            else{Start-Process -FilePath "$env:SystemRoot\System32\WindowsPowerShell1.0\powershell.exe" -ArgumentList @('-NoProfile','-STA','-WindowStyle','Hidden','-ExecutionPolicy','Bypass','-File',('"' +(Join-Path $PSScriptRoot 'CatCompanion.ps1')+'"'),'-CompanionId',[string]$sender.Tag)}
        })
    }
    [void]$menu.Items.Add($sub)
}


function Clear-UpgradeActivity {
    $script:climbUntil=0.0;$script:toyUntil=0.0;$script:toyMode='';$script:animationUntil=0.0
    if($script:ToyScene){$script:ToyScene.Visibility='Collapsed'}
    if($script:GroomPaw){$script:GroomPaw.Visibility='Collapsed'}
}
