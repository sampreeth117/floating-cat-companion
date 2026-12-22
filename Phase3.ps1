# Phase 3: local context, power events and session reminders.
# Dot-sourced by CatCompanion.ps1. No background service or network.
$script:phase3Aware = $true
$script:phase3PowerAlerts = $true
$script:phase3NextPoll = 0.0
$script:phase3NextPower = 0.0
$script:phase3Candidate = ''
$script:phase3CandidateSince = 0.0
$script:phase3Category = ''
$script:phase3NextContext = 0.0
$script:phase3NextRepeat = 0.0
$script:phase3PendingCategory = ''
$script:phase3BubbleUntil = 0.0
$script:phase3BubbleKind = ''
$script:phase3VisualUntil = 0.0
$script:phase3Visual = ''
$script:phase3Scene = ''
$script:phase3DialogOpen = $false
$script:phase3BatteryPending = ''
$script:phase3LastLine = ''
$script:phase3Low = $false
$script:phase3ReminderDue = $null
$script:phase3ReminderText = ''
$script:phase3BreakDue = $null
$script:phase3BreakMinutes = 0
$script:phase3VisualMap = @{
    'Coding'='Typing'; 'AI'='Typing'; 'Browser'='Typing'; 'Terminal'='Typing'
    'Office'='Reading'; 'Files'='Reading'
    'Communication'='Listening'; 'Media'='Listening'
    'Creative'='Wave'; 'Desktop'='Wave'; 'Gaming'='Wave'
}
function Set-Phase3Scene([string]$mode,[double]$t) {
    if($script:phase3Scene -ne $mode){
        $script:TypingScene.Visibility=if($mode -eq 'Typing'){'Visible'}else{'Collapsed'}
        $script:ReadingScene.Visibility=if($mode -eq 'Reading'){'Visible'}else{'Collapsed'}
        $script:WaveScene.Visibility=if($mode -eq 'Wave'){'Visible'}else{'Collapsed'}
        $script:phase3Scene=$mode
    }
    switch($mode){
        'Typing' {
            $script:TypePawL.Y=-3*[Math]::Max(0,[Math]::Sin($t*12))
            $script:TypePawR.Y=-3*[Math]::Max(0,[Math]::Sin($t*12+[Math]::PI))
            $script:TypingCursor.Opacity=if(($t % 0.7) -lt 0.35){1}else{0.15}
        }
        'Reading' {
            $flip=($t % 2.6)
            $script:BookPage.Opacity=if($flip -lt 0.6){1}else{0}
            $script:PageTurn.ScaleX=[Math]::Cos([Math]::PI*[Math]::Min(1,$flip/0.6))
        }
        'Wave' { $script:WaveAngle.Angle=-12+25*[Math]::Sin($t*10) }
    }
}
function Clear-Phase3Visual {
    $script:phase3VisualUntil=0.0
    $script:phase3Visual=''
    Set-Phase3Scene '' 0
}
function Start-Phase3Visual([string]$category,[double]$t) {
    if(-not (Test-Phase3MessageAllowed) -or (Test-Fullscreen) -or -not $script:phase3Aware){return $false}
    if(-not $script:phase3VisualMap.ContainsKey($category) -or $t -lt $script:happyUntil -or $t -lt $script:annoyedUntil -or $t -lt $script:chaseUntil -or $t -lt $script:roamUntil){return $false}
    if($script:phase3BubbleUntil -gt $t -or $script:phase3VisualUntil -gt $t){return $false}
    $script:phase3Visual=$script:phase3VisualMap[$category]
    $script:phase3VisualUntil=$t+5.0
    $script:phase3NextContext=$t+7.0
    return $true
}
function Get-Phase3VisualMode([double]$t) {
    if($t -ge $script:phase3VisualUntil -or -not (Test-Phase3MessageAllowed) -or -not $script:phase3Aware){
        if($script:phase3Visual -ne '' -or $script:phase3Scene -ne ''){Clear-Phase3Visual}
        return ''
    }
    return $script:phase3Visual
}
function Clear-Phase3Message {
    $script:ContextBubble.Visibility=[System.Windows.Visibility]::Collapsed
    $script:phase3BubbleUntil=0.0
    $script:phase3BubbleKind=''
}
function Test-Phase3MessageAllowed {
    return (-not $script:phase3DialogOpen -and -not $script:fullscreenSuppressed -and -not $script:manualHidden -and -not $script:quiet -and -not $script:drag -and $script:window.IsVisible)
}
function Show-Phase3Message([string]$message,[string]$kind,[double]$now) {
    if(-not (Test-Phase3MessageAllowed) -or (Test-Fullscreen)) { return $false }
    if($script:phase3BubbleUntil -gt $now) { return $false }
    $script:ContextText.Text=$message
    $script:ContextBubble.Visibility=[System.Windows.Visibility]::Visible
    $script:phase3BubbleUntil=$now+12.0
    $script:phase3BubbleKind=$kind
    Clear-Phase3Visual
    # The last message is in-memory only, for missed/short-lived bubbles.
    $script:phase3LastItem.Text='Last: '+$message.Replace('&','&&')
    return $true
}
function Get-Phase3Category([string]$process) {
    switch -Regex ($process) {
        '^(Code|Code - Insiders|VSCodium|Cursor|Antigravity|devenv|idea64|pycharm64|webstorm64|rider64|eclipse|sublime_text|notepad\+\+)$' { return 'Coding' }
        '^(brave|chrome|msedge|firefox|opera|vivaldi|waterfox|zen)$' { return 'Browser' }
        '^(WINWORD|EXCEL|POWERPNT|ONENOTE|soffice\.bin|notepad|AcroRd32|Acrobat)$' { return 'Office' }
        '^(ChatGPT|Claude|Copilot)$' { return 'AI' }
        '^(Teams|ms-teams|OUTLOOK|olk|Discord|slack|Zoom|thunderbird|WhatsApp)$' { return 'Communication' }
        '^(vlc|mpc-hc|mpc-hc64|mpv|Spotify|wmplayer|Video\.UI|Microsoft\.Media\.Player)$' { return 'Media' }
        '^(WindowsTerminal|cmd|powershell|pwsh|wt|conhost)$' { return 'Terminal' }
        '^(Photoshop|Illustrator|blender|krita|gimp|mspaint|figma|obs64|Resolve|Premiere Pro)$' { return 'Creative' }
        '^(explorer)$' { return 'Files' }
        '^(steam|EpicGamesLauncher|RiotClientServices|Minecraft|RobloxPlayerBeta)$' { return 'Gaming' }
        default { return 'Other' }
    }
}
function Get-Phase3ForegroundCategory {
    $fg=[CatNative]::GetForegroundWindow()
    if($fg -eq [IntPtr]::Zero -or $fg -eq $script:hwnd) { return '' }
    $cls=[CatNative]::ClassName($fg)
    if($cls -in @('Shell_TrayWnd','Shell_SecondaryTrayWnd','#32768','NotifyIconOverflowWindow')){ return '' }
    if($cls -in @('Progman','WorkerW')) { return 'Desktop' }
    $process=[CatNative]::ForegroundProcessName($fg)
    if([string]::IsNullOrEmpty($process)){return ''}
    return (Get-Phase3Category $process)
}
function Update-Phase3Power {
    if(-not $script:phase3PowerAlerts){return}
    try {
        $p=[System.Windows.Forms.SystemInformation]::PowerStatus
        $flags=[int]$p.BatteryChargeStatus
        if($flags -eq 255 -or ($flags -band 128) -ne 0 -or $p.BatteryLifePercent -lt 0 -or $p.BatteryLifePercent -gt 1) {
            $script:phase3BatteryItem.Text='Battery: not available'
            $script:phase3BatteryPending=''
            $script:phase3LastLine=''
            $script:phase3Low=$false
            return
        }
        $percent=[int][Math]::Round($p.BatteryLifePercent*100)
        $line=$p.PowerLineStatus.ToString()
        $script:phase3BatteryItem.Text="Battery: $percent% ($line)"
        if($line -eq 'Online'){
            if($script:phase3LastLine -eq 'Offline'){$script:phase3BatteryPending='Power connected. All good!'}
            $script:phase3Low=$false
        } elseif($line -eq 'Offline') {
            if($percent -le 20 -and -not $script:phase3Low){
                $script:phase3BatteryPending="Battery $percent%. Time to plug in."
                $script:phase3Low=$true
            } elseif($script:phase3LastLine -eq 'Online'){
                $script:phase3BatteryPending='Running on battery.'
            }
            if($percent -ge 25){$script:phase3Low=$false}
        }
        if($line -in @('Online','Offline')){$script:phase3LastLine=$line}
    } catch { $script:phase3BatteryItem.Text='Battery: unavailable' }
}
function Get-Phase3Countdown($due,[DateTimeOffset]$now) {
    if($null -eq $due){return 'Off'}
    if($due -le $now){return 'Due (waiting)'}
    $remaining=[int][Math]::Ceiling(($due-$now).TotalMinutes)
    return "$remaining min left"
}
function Update-Phase3ReminderLabels([DateTimeOffset]$now) {
    $script:phase3ReminderItem.Text='Timer: '+(Get-Phase3Countdown $script:phase3ReminderDue $now)
    $script:phase3BreakItem.Text='Break: '+(Get-Phase3Countdown $script:phase3BreakDue $now)
    $script:phase3CancelItem.Enabled=($null -ne $script:phase3ReminderDue)
}
function Set-Phase3Break([int]$minutes) {
    $script:phase3BreakMinutes=$minutes
    if($minutes -gt 0){$script:phase3BreakDue=[DateTimeOffset]::UtcNow.AddMinutes($minutes)}
    else{$script:phase3BreakDue=$null}
    foreach($option in $script:phase3BreakOptions){$option.Checked=([int]$option.Tag -eq $minutes)}
    Update-Phase3ReminderLabels ([DateTimeOffset]::UtcNow)
}
function Show-Phase3ReminderDialog {
    if($script:phase3DialogOpen){return}
    $script:phase3DialogOpen=$true
    Clear-Phase3Message
    Clear-Phase3Visual
    $form=$null
    try {
        $form=New-Object System.Windows.Forms.Form
        $form.Text='Cat reminder'
        $form.ClientSize=[System.Drawing.Size]::new(350,180)
        $form.StartPosition='CenterScreen'
        $form.FormBorderStyle='FixedDialog'
        $form.MaximizeBox=$false; $form.MinimizeBox=$false
        $form.ShowInTaskbar=$false; $form.TopMost=$true
        $form.Font=[System.Drawing.Font]::new('Segoe UI',10)
        $l1=New-Object System.Windows.Forms.Label
        $l1.Text='Remind me about'; $l1.Location=[System.Drawing.Point]::new(16,13); $l1.AutoSize=$true
        $entry=New-Object System.Windows.Forms.TextBox
        $entry.Location=[System.Drawing.Point]::new(16,37); $entry.Size=[System.Drawing.Size]::new(318,25)
        $entry.MaxLength=46; $entry.Text='Take a break'
        if($null -ne $script:phase3ReminderDue){$entry.Text=$script:phase3ReminderText}
        $l2=New-Object System.Windows.Forms.Label
        $l2.Text='In how many minutes?'; $l2.Location=[System.Drawing.Point]::new(16,75); $l2.AutoSize=$true
        $minutes=New-Object System.Windows.Forms.NumericUpDown
        $minutes.Location=[System.Drawing.Point]::new(16,97); $minutes.Size=[System.Drawing.Size]::new(110,25)
        $minutes.Minimum=1; $minutes.Maximum=1440; $minutes.Value=5
        $ok=New-Object System.Windows.Forms.Button
        $ok.Text='Set timer'; $ok.Location=[System.Drawing.Point]::new(158,139); $ok.Size=[System.Drawing.Size]::new(85,29)
        $ok.DialogResult=[System.Windows.Forms.DialogResult]::OK
        $cancel=New-Object System.Windows.Forms.Button
        $cancel.Text='Cancel'; $cancel.Location=[System.Drawing.Point]::new(248,139); $cancel.Size=[System.Drawing.Size]::new(85,29)
        $cancel.DialogResult=[System.Windows.Forms.DialogResult]::Cancel
        $form.Controls.AddRange([System.Windows.Forms.Control[]]@($l1,$entry,$l2,$minutes,$ok,$cancel))
        $form.AcceptButton=$ok; $form.CancelButton=$cancel
        if($form.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK){
            $label=$entry.Text.Trim()
            if([string]::IsNullOrWhiteSpace($label)){$label='Reminder'}
            $script:phase3ReminderText=$label
            $script:phase3ReminderDue=[DateTimeOffset]::UtcNow.AddMinutes([int]$minutes.Value)
            Update-Phase3ReminderLabels ([DateTimeOffset]::UtcNow)
        }
    } finally {
        if($null -ne $form){$form.Dispose()}
        $script:phase3DialogOpen=$false
    }
}
function Add-Phase3Menu($menu) {
    [void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))
    $awareMenu=$menu.Items.Add('Context awareness')
    $script:phase3ContextItem=$awareMenu.DropDownItems.Add('Activity: detecting')
    $script:phase3ContextItem.Enabled=$false
    $aware=$awareMenu.DropDownItems.Add('React to active apps')
    $aware.CheckOnClick=$true; $aware.Checked=$true
    $aware.Add_CheckedChanged({
        param($sender,$e)
        $script:phase3Aware=$sender.Checked
        $script:phase3Candidate=''; $script:phase3Category=''; $script:phase3PendingCategory=''
        if(-not $script:phase3Aware){
            $script:phase3ContextItem.Text='Activity: disabled'
            Clear-Phase3Visual
        }
    })
    $preview=$awareMenu.DropDownItems.Add('React to current app now')
    $preview.Add_Click({
        $category=$script:phase3Category
        if($category){[void](Start-Phase3Visual $category ($script:clock.Elapsed.TotalSeconds))}
    })
    $script:phase3BatteryItem=$awareMenu.DropDownItems.Add('Battery: checking')
    $script:phase3BatteryItem.Enabled=$false
    $power=$awareMenu.DropDownItems.Add('Battery and power alerts')
    $power.CheckOnClick=$true; $power.Checked=$true
    $power.Add_CheckedChanged({
        param($sender,$e)
        $script:phase3PowerAlerts=$sender.Checked
        $script:phase3BatteryPending=''; $script:phase3LastLine=''; $script:phase3Low=$false
        $script:phase3NextPower=0.0
        if(-not $script:phase3PowerAlerts){
            $script:phase3BatteryItem.Text='Battery: disabled'
            if($script:phase3BubbleKind -eq 'Power'){Clear-Phase3Message}
        }
    })
    $reminders=$menu.Items.Add('Reminders')
    $script:phase3ReminderItem=$reminders.DropDownItems.Add('Timer: Off')
    $script:phase3ReminderItem.Enabled=$false
    $set=$reminders.DropDownItems.Add('Set / replace one-time timer...')
    $set.Add_Click({ Show-Phase3ReminderDialog })
    $script:phase3CancelItem=$reminders.DropDownItems.Add('Cancel one-time timer')
    $script:phase3CancelItem.Enabled=$false
    $script:phase3CancelItem.Add_Click({
        $script:phase3ReminderDue=$null; $script:phase3ReminderText=''
        Update-Phase3ReminderLabels ([DateTimeOffset]::UtcNow)
    })
    [void]$reminders.DropDownItems.Add((New-Object System.Windows.Forms.ToolStripSeparator))
    $script:phase3BreakItem=$reminders.DropDownItems.Add('Break: Off')
    $script:phase3BreakItem.Enabled=$false
    $break=$reminders.DropDownItems.Add('Repeating break reminder')
    $script:phase3BreakOptions=@()
    foreach($n in @(0,1,25,50)){
        $label=if($n -eq 0){'Off'}elseif($n -eq 1){'1 minute (test)'}else{"Every $n minutes"}
        $option=$break.DropDownItems.Add($label)
        $option.Tag=$n; $option.Checked=($n -eq 0)
        $option.Add_Click({param($sender,$e) Set-Phase3Break ([int]$sender.Tag)})
        $script:phase3BreakOptions+=$option
    }
    $script:phase3LastItem=$reminders.DropDownItems.Add('Last: none')
    $script:phase3LastItem.Enabled=$false
}
function Update-Phase3([double]$t) {
    $allowed=Test-Phase3MessageAllowed
    if($script:phase3BubbleUntil -gt 0 -and ($t -ge $script:phase3BubbleUntil -or -not $allowed)){Clear-Phase3Message}
    if($t -lt $script:phase3NextPoll){return}
    $script:phase3NextPoll=$t+1.0
    $now=[DateTimeOffset]::UtcNow
    if($t -ge $script:phase3NextPower){$script:phase3NextPower=$t+10.0; Update-Phase3Power}
    Update-Phase3ReminderLabels $now
    if(-not $allowed) {
        Clear-Phase3Visual
        $script:phase3Candidate=''; $script:phase3Category=''; $script:phase3PendingCategory=''
        if($script:phase3Aware){$script:phase3ContextItem.Text='Activity: paused'}
        return
    }

    # User timers have priority; each due reminder stays pending until shown.
    if($null -ne $script:phase3ReminderDue -and $script:phase3ReminderDue -le $now) {
        if(Show-Phase3Message $script:phase3ReminderText 'Reminder' $t){
            $script:phase3ReminderDue=$null; $script:phase3ReminderText=''
            Update-Phase3ReminderLabels $now
        }
        return
    }
    if($null -ne $script:phase3BreakDue -and $script:phase3BreakDue -le $now) {
        if(Show-Phase3Message 'Break time! Stretch a little.' 'Reminder' $t){
            $script:phase3BreakDue=$now.AddMinutes($script:phase3BreakMinutes)
            Update-Phase3ReminderLabels $now
        }
        return
    }
    if(-not [string]::IsNullOrEmpty($script:phase3BatteryPending)) {
        if(Show-Phase3Message $script:phase3BatteryPending 'Power' $t){$script:phase3BatteryPending=''}
        return
    }
    if(-not $script:phase3Aware){return}
    # Read the process name only. Ignore menu/companion focus and do not log.
    $category=Get-Phase3ForegroundCategory
    if([string]::IsNullOrEmpty($category)){return}
    if($category -ne $script:phase3Candidate){
        $script:phase3Candidate=$category; $script:phase3CandidateSince=$t
        return
    }
    if($t-$script:phase3CandidateSince -lt 2.0){return}
    if($category -ne $script:phase3Category){
        $script:phase3Category=$category
        $script:phase3ContextItem.Text="Activity: $category"
        # Category changes can briefly rouse the cat, without counting as petting.
        $script:phase3PendingCategory=$category
        Clear-Phase3Visual
    }
    if($script:phase3PendingCategory -eq $category -and $t -ge $script:phase3NextContext){
        if(-not $script:phase3VisualMap.ContainsKey($category)){$script:phase3PendingCategory='';return}
        if(Start-Phase3Visual $category $t){$script:phase3PendingCategory='';$script:phase3NextRepeat=$t+25.0}
    } elseif($t -ge $script:phase3NextContext -and $t -ge $script:phase3NextRepeat -and $t-$script:lastInteraction -lt 45 -and $script:phase3VisualMap.ContainsKey($category)){
        # Repeat an occasional pose only while already awake and not playing.
        if(Start-Phase3Visual $category $t){$script:phase3NextRepeat=$t+25.0}
    }
}
