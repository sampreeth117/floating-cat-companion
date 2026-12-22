# Phase 6: offline desktop pet extensions. All updates run on the existing dispatcher.

$script:GroomPaw=$script:window.FindName('GroomPaw')
$script:GroomAngle=$script:window.FindName('GroomAngle')

$script:climbUntil=0.0
function Start-Climb {
    if($script:quiet -or (Test-Fullscreen) -or $script:fullscreenSuppressed -or -not $script:window.IsVisible){return}
    Refresh-Ledge
    if($null -eq $script:ledgeRect){return}
    $script:climbUntil=$script:clock.Elapsed.TotalSeconds+12
    $script:lastInteraction=$script:clock.Elapsed.TotalSeconds
    Clear-Phase3Visual
}
function Update-Climb($t,$dt,$area){
    if($t -ge $script:climbUntil -or $script:drag -or $script:quiet -or $null -eq $script:ledgeRect){$script:climbUntil=0;return}
    $r=$script:ledgeRect
    if($r.Top -lt $area.Top+$script:foot -or $r.Top -gt $area.Bottom){$script:climbUntil=0;return}
    $x=Limit ($r.Left-$script:width*.52+12) $area.Left ($area.Right-$script:width)
    $y=$r.Top-$script:foot
    if([Math]::Abs($script:posX-$x) -gt 8){$script:posX+=Limit ($x-$script:posX) (-200*$dt) (200*$dt)}
    else{$script:posX=$x;$script:posY+=Limit ($y-$script:posY) (-260*$dt) (260*$dt)}
    $script:vx=0;$script:vy=0
    if([Math]::Abs($script:posY-$y) -lt 4 -and [Math]::Abs($script:posX-$x) -lt 9){$script:posY=$y;$script:climbUntil=0}
}



function Add-ClimbMenu($menu) {
$i=$menu.Items.Add('Climb active window edge');$i.Add_Click({Start-Climb})
}
