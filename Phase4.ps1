# Local assistant. No microphone or AI request until explicitly enabled/invoked.
$script:p4Form=$null
$script:p4History=New-Object 'System.Collections.Generic.List[object]'
$script:p4Transcript=New-Object 'System.Collections.Generic.List[string]'
$script:p4Voice=$null
$script:p4Synth=$null
$script:p4Http=$null
$script:p4Task=$null
$script:p4Cts=$null
$script:p4Content=$null
$script:p4PendingText=''
$script:p4PendingModel=''
$script:p4NextPoll=0.0
$script:p4LocalEnabled=$false
$script:p4Model=''
$script:p4SpeakEnabled=$false
function Add-Phase4Line([string]$who,[string]$message) {
    $script:p4Transcript.Add(('{0}: {1}' -f $who,$message))
    while($script:p4Transcript.Count -gt 80){$script:p4Transcript.RemoveAt(0)}
    if($null -ne $script:p4Form -and -not $script:p4Form.IsDisposed){
        $script:p4TranscriptBox.Text=($script:p4Transcript -join "`r`n`r`n")
        $script:p4TranscriptBox.SelectionStart=$script:p4TranscriptBox.TextLength
        $script:p4TranscriptBox.ScrollToCaret()
    }
}
function Set-Phase4Status([string]$status) {
    if($null -ne $script:p4Form -and -not $script:p4Form.IsDisposed){$script:p4Status.Text=$status}
}
function Stop-Phase4Speech {
    if($null -ne $script:p4Synth){try{$script:p4Synth.SpeakAsyncCancelAll()}catch{}}
}
function Stop-Phase4Voice {
    Stop-Phase4Speech
    if($null -ne $script:p4Voice){
        try{$script:p4Voice.Dispose()}catch{}
        $script:p4Voice=$null
        if($null -ne $script:p4Form -and -not $script:p4Form.IsDisposed -and $null -eq $script:p4Task){$script:p4Mic.Enabled=$true;$script:p4Send.Enabled=$true}
    }
}
function Stop-Phase4Request {
    if($null -ne $script:p4Cts){try{$script:p4Cts.Cancel()}catch{};try{$script:p4Cts.Dispose()}catch{}}
    if($null -ne $script:p4Content){try{$script:p4Content.Dispose()}catch{}}
    $script:p4Cts=$null; $script:p4Task=$null; $script:p4Content=$null
    $script:p4PendingText='';$script:p4PendingModel=''
}
function Suspend-Phase4 {
    Stop-Phase4Voice
    Stop-Phase4Request
    if($null -ne $script:p4Form -and -not $script:p4Form.IsDisposed){
        $script:p4Form.Hide()
        Set-Phase4Status 'Paused. Open Talk to cat to continue.'
        $script:p4Send.Enabled=$true; $script:p4Mic.Enabled=$true
    }
}
function Close-Phase4 {
    Stop-Phase4Voice
    Stop-Phase4Request
    if($null -ne $script:p4Synth){try{$script:p4Synth.Dispose()}catch{};$script:p4Synth=$null}
    if($null -ne $script:p4Http){try{$script:p4Http.Dispose()}catch{};$script:p4Http=$null}
    if($null -ne $script:p4Form -and -not $script:p4Form.IsDisposed){try{$script:p4Form.Dispose()}catch{}}
}
function Speak-Phase4Reply([string]$text) {
    if(-not $script:p4SpeakEnabled -or $script:muted -or $script:quiet -or $script:fullscreenSuppressed -or $script:manualHidden -or (Test-Fullscreen)){return}
    try {
        if($null -eq $script:p4Synth){Add-Type -AssemblyName System.Speech; $script:p4Synth=New-Object System.Speech.Synthesis.SpeechSynthesizer}
        Stop-Phase4Speech
        Stop-CatSound
        $script:p4Synth.Volume=[int]([Math]::Round($script:volume*100))
        $script:p4Synth.Rate=0
        [void]$script:p4Synth.SpeakAsync($text)
    } catch { Set-Phase4Status 'Windows speech voice unavailable. Text reply is shown.' }
}
function Reply-Phase4([string]$text) {
    Add-Phase4Line 'Cat' $text
    Speak-Phase4Reply $text
}
function Get-Phase4Help {
    return "I can set local timers, break reminders, tell the time, report battery and mood. Try 'remind me in 5 minutes to stretch', 'break 25', 'battery', 'time', 'mood', 'quiet on' or 'mute off'. For general conversation, enable an installed local Ollama model."
}
function Invoke-Phase4Local([string]$message) {
    $q=$message.Trim()
    # Explicit local commands are handled before AI; no AI output runs commands.
    if($q -match '^(?:/help|help|what can you do\??)$'){return (Get-Phase4Help)}
    if($q -match '^(?:/time|time|what time is it\??|what is the time\??)$'){return ('It is '+[DateTime]::Now.ToString('h:mm tt, d MMMM yyyy')+'.')}
    if($q -match '^(?:/mood|mood|how are you\??)$'){return ("I am $($script:mood.ToLowerInvariant()) right now.")}
    if($q -match '^(?:/battery|battery|battery status|how much battery(?: is left)?\??)$'){
        try{
            $p=[System.Windows.Forms.SystemInformation]::PowerStatus
            $flags=[int]$p.BatteryChargeStatus
            if($flags -eq 255 -or ($flags -band 128) -ne 0 -or $p.BatteryLifePercent -lt 0 -or $p.BatteryLifePercent -gt 1){return 'No battery information is available on this PC.'}
            $pct=[Math]::Round($p.BatteryLifePercent*100)
            return ("Battery is $pct% ($($p.PowerLineStatus)).")
        }catch{return 'I could not read battery status.'}
    }
    if($q -match '^(?:/timer|timer)\s+(\d{1,4})(?:\s+(.+))?$' -or
       $q -match '^(?:remind me in|set (?:a )?timer for)\s+(\d{1,4})\s+minutes?(?:\s+(?:to\s+)?(.+))?\s*$'){
        $minutes=[int]$Matches[1]; $label=[string]$Matches[2]
        if($minutes -lt 1 -or $minutes -gt 1440){return 'Please choose 1 to 1440 minutes.'}
        if([string]::IsNullOrWhiteSpace($label)){$label='Timer finished'}
        if($label.Length -gt 46){$label=$label.Substring(0,46)}
        $script:phase3ReminderText=$label
        $script:phase3ReminderDue=[DateTimeOffset]::UtcNow.AddMinutes($minutes)
        Update-Phase3ReminderLabels ([DateTimeOffset]::UtcNow)
        return ("Timer set for $minutes minute(s): $label. This replaces any previous one-time timer.")
    }
    if($q -match '^(?:/cancel|cancel (?:my )?(?:timer|reminder))$'){
        $script:phase3ReminderDue=$null;$script:phase3ReminderText=''
        Update-Phase3ReminderLabels ([DateTimeOffset]::UtcNow)
        return 'One-time timer cancelled.'
    }
    if($q -match '^(?:/break|break)\s+(off|1|25|50)$'){
        $n=if($Matches[1] -eq 'off'){0}else{[int]$Matches[1]}
        Set-Phase3Break $n
        if($n -eq 0){return 'Break reminders are off.'}
        return "Repeating break reminder set for every $n minute(s)."
    }
    if($q -match '^(?:/quiet|quiet(?: mode)?)\s+(on|off)$'){
        $script:quietItem.Checked=($Matches[1] -eq 'on')
        return ('Quiet mode '+$Matches[1]+'.')
    }
    if($q -match '^(?:/mute|mute(?: sounds)?)\s+(on|off)$'){
        $script:muteItem.Checked=($Matches[1] -eq 'on')
        return ('Mute '+$Matches[1]+'.')
    }
    if($q -match '^(?:hi|hello|hey|namaskara|namaste|hey cat)[!. ]*$'){return 'Meow! I am here, Sam.'}
    return $null
}
function Start-Phase4Ai([string]$text) {
    if(-not $script:p4LocalEnabled){Reply-Phase4 ("I can help with local commands, but general AI chat is not enabled. "+(Get-Phase4Help));return}
    $model=$script:p4Model.Trim()
    if([string]::IsNullOrWhiteSpace($model) -or $model -notmatch '^[A-Za-z0-9][A-Za-z0-9._:/-]{0,100}$' -or $model -match '(?i)cloud'){
        Reply-Phase4 'Enter the exact name of an installed local model (not a cloud model).';return
    }
    try {
        if($null -eq $script:p4Http){
            Add-Type -AssemblyName System.Net.Http
            $handler=New-Object System.Net.Http.HttpClientHandler
            $handler.UseProxy=$false;$handler.AllowAutoRedirect=$false
            $script:p4Http=[System.Net.Http.HttpClient]::new($handler)
            $script:p4Http.Timeout=[TimeSpan]::FromSeconds(120)
        }
        $messages=@(@{role='system';content='You are Sam''s friendly turquoise desktop cat. Reply concisely and honestly in the user''s language; casual Kannada/Kanglish is welcome. You can chat but cannot see the screen, run commands, access files or control apps. Never claim an action was executed. For local commands suggest the built-in assistant commands.'})
        $messages+=@($script:p4History.ToArray() | Select-Object -Last 12)
        $messages+=@{role='user';content=$text}
        $body=@{model=$model;messages=$messages;stream=$false;max_tokens=450;temperature=0.5}|ConvertTo-Json -Depth 6 -Compress
        $script:p4Cts=New-Object System.Threading.CancellationTokenSource
        $script:p4Content=[System.Net.Http.StringContent]::new($body,[System.Text.Encoding]::UTF8,'application/json')
        $script:p4PendingText=$text;$script:p4PendingModel=$model
        $script:p4Task=$script:p4Http.PostAsync('http://127.0.0.1:11434/v1/chat/completions',$script:p4Content,$script:p4Cts.Token)
        $script:p4Send.Enabled=$false;$script:p4Mic.Enabled=$false
        Set-Phase4Status 'Thinking locally... (Stop cancels)'
    } catch {
        Stop-Phase4Request
        Reply-Phase4 ('Could not start the local AI request. Start Ollama and use an installed local model. '+$_.Exception.Message)
    }
}
function Send-Phase4Input {
    if($null -ne $script:p4Task -or $null -ne $script:p4Voice -or $script:fullscreenSuppressed -or $script:manualHidden -or (Test-Fullscreen)){return}
    $text=$script:p4Input.Text.Trim()
    if([string]::IsNullOrWhiteSpace($text)){return}
    if($text.Length -gt 2000){$text=$text.Substring(0,2000)}
    Stop-Phase4Speech
    $script:p4Input.Clear()
    Add-Phase4Line 'You' $text
    $reply=Invoke-Phase4Local $text
    if($null -ne $reply){Reply-Phase4 $reply; return}
    Start-Phase4Ai $text
}
function Initialize-Phase4VoiceType {
    Add-Type -AssemblyName System.Speech
    if('CatSpeechBridge' -as [type]){return}
    $speechAssembly=[System.Speech.Recognition.SpeechRecognitionEngine].Assembly.Location
    Add-Type -ReferencedAssemblies @($speechAssembly,'System.dll','System.Core.dll') -TypeDefinition @"
using System;
using System.Speech.Recognition;
using System.Threading.Tasks;
public sealed class CatSpeechBridge : IDisposable {
  private SpeechRecognitionEngine engine;
  private readonly TaskCompletionSource<string> result = new TaskCompletionSource<string>();
  public Task<string> Result { get { return result.Task; } }
  public CatSpeechBridge() {
    try {
      engine = new SpeechRecognitionEngine();
      engine.InitialSilenceTimeout = TimeSpan.FromSeconds(6);
      engine.BabbleTimeout = TimeSpan.FromSeconds(4);
      engine.EndSilenceTimeout = TimeSpan.FromSeconds(1);
      engine.LoadGrammar(new DictationGrammar());
      engine.SetInputToDefaultAudioDevice();
      engine.RecognizeCompleted += Complete;
      engine.RecognizeAsync(RecognizeMode.Single);
    } catch { Dispose(); throw; }
  }
  private void Complete(object sender, RecognizeCompletedEventArgs e) {
    if(e.Error != null) result.TrySetException(e.Error);
    else if(e.Cancelled) result.TrySetCanceled();
    else result.TrySetResult(e.Result == null ? "" : e.Result.Text);
  }
  public void Dispose() {
    var old=engine;
    engine=null;
    if(old != null) {
      old.RecognizeCompleted -= Complete;
      try { old.RecognizeAsyncCancel(); } catch {}
      try { old.Dispose(); } catch {}
    }
    result.TrySetCanceled();
  }
}
"@
}
function Start-Phase4Mic {
    if($null -ne $script:p4Task -or $null -ne $script:p4Voice -or $script:quiet -or $script:fullscreenSuppressed -or $script:manualHidden -or (Test-Fullscreen)){Set-Phase4Status 'Voice unavailable while quiet, hidden or busy.';return}
    try {
        Stop-Phase4Speech
        Stop-CatSound
        Initialize-Phase4VoiceType
        $script:p4Voice=[CatSpeechBridge]::new()
        $script:p4Mic.Enabled=$false;$script:p4Send.Enabled=$false
        Set-Phase4Status 'Listening once... speak, then review the text.'
    } catch {
        Stop-Phase4Voice
        $script:p4Mic.Enabled=$true;$script:p4Send.Enabled=$true
        Set-Phase4Status 'Microphone or Windows offline dictation unavailable. You can type instead.'
    }
}
function Test-Phase4AudioBusy {
    if($null -ne $script:p4Voice){return $true}
    if($null -ne $script:p4Synth){
        try { return ($script:p4Synth.State -eq [System.Speech.Synthesis.SynthesizerState]::Speaking) } catch {}
    }
    return $false
}
function Stop-Phase4Interaction {
    Stop-Phase4Voice; Stop-Phase4Request
    if($null -ne $script:p4Form -and -not $script:p4Form.IsDisposed){
        $script:p4Send.Enabled=$true;$script:p4Mic.Enabled=$true
        Set-Phase4Status 'Stopped.'
    }
}
function Update-Phase4 {
    if($null -eq $script:p4Form -or $script:p4Form.IsDisposed -or -not $script:p4Form.Visible){return}
    $now=$script:wallClock.Elapsed.TotalSeconds
    if($now -lt $script:p4NextPoll){return}
    $script:p4NextPoll=$now+0.15
    if($null -ne $script:p4Voice -and $script:p4Voice.Result.IsCompleted){
        try{
            $text=$script:p4Voice.Result.GetAwaiter().GetResult()
            if([string]::IsNullOrWhiteSpace($text)){Set-Phase4Status 'No speech detected. Try again or type.'}
            else{$script:p4Input.Text=$text;Set-Phase4Status 'Review recognized text, then Send.'}
        }catch{Set-Phase4Status 'Recognition failed or stopped. Type instead.'}
        finally{
            Stop-Phase4Voice
            $script:p4Mic.Enabled=$true;$script:p4Send.Enabled=$true
        }
    }
    if($null -ne $script:p4Task -and $script:p4Task.IsCompleted){
        $response=$null
        try{
            $response=$script:p4Task.GetAwaiter().GetResult()
            if(-not $response.IsSuccessStatusCode){throw ("Local model returned HTTP "+[int]$response.StatusCode)}
            $json=$response.Content.ReadAsStringAsync().GetAwaiter().GetResult()|ConvertFrom-Json
            $answer=[string]$json.choices[0].message.content
            if([string]::IsNullOrWhiteSpace($answer)){throw 'Empty reply'}
            if($answer.Length -gt 4000){$answer=$answer.Substring(0,4000)}
            $script:p4History.Add(@{role='user';content=$script:p4PendingText})
            $script:p4History.Add(@{role='assistant';content=$answer})
            while($script:p4History.Count -gt 12){$script:p4History.RemoveAt(0)}
            Reply-Phase4 $answer
            Set-Phase4Status 'Ready.'
        } catch {
            Reply-Phase4 'I could not reach or get a reply from the local model. Check that Ollama is running and the model name is installed. Local commands still work.'
            Set-Phase4Status 'Local AI unavailable.'
        } finally{
            if($null -ne $response){$response.Dispose()}
            Stop-Phase4Request
            $script:p4Send.Enabled=$true;$script:p4Mic.Enabled=$true
        }
    }
}
function Open-Phase4Chat {
    if($script:fullscreenSuppressed -or $script:manualHidden -or (Test-Fullscreen)){return}
    try {
        if($null -ne $script:p4Form -and -not $script:p4Form.IsDisposed){
            $script:p4Form.Show()
            $script:p4Form.Activate()
            return
        }
        Add-Type -AssemblyName WindowsFormsIntegration
        [System.Windows.Forms.Integration.WindowsFormsHost]::EnableWindowsFormsInterop()
        $form=New-Object System.Windows.Forms.Form
        $form.Text='Talk to Cat'
        $form.StartPosition='CenterScreen'
        $form.ClientSize=[System.Drawing.Size]::new(560,595)
        $form.FormBorderStyle='FixedDialog';$form.MaximizeBox=$false
        $form.Font=[System.Drawing.Font]::new('Segoe UI',10)
        $form.BackColor=[System.Drawing.Color]::FromArgb(242,249,248)
        $form.ShowInTaskbar=$true
        $title=New-Object System.Windows.Forms.Label
        $title.Text='Talk to Cat'
        $title.Font=[System.Drawing.Font]::new('Segoe UI Semibold',19)
        $title.ForeColor=[System.Drawing.Color]::FromArgb(32,48,55)
        $title.SetBounds(16,10,528,36)
        $subtitle=New-Object System.Windows.Forms.Label
        $subtitle.Text='Local commands work without AI. Voice is push-to-talk only.'
        $subtitle.ForeColor=[System.Drawing.Color]::FromArgb(70,100,111)
        $subtitle.SetBounds(18,49,524,24)
        $script:p4TranscriptBox=New-Object System.Windows.Forms.RichTextBox
        $script:p4TranscriptBox.SetBounds(16,82,528,286)
        $script:p4TranscriptBox.ReadOnly=$true
        $script:p4TranscriptBox.BackColor=[System.Drawing.Color]::White
        $script:p4TranscriptBox.BorderStyle='FixedSingle'
        $script:p4TranscriptBox.DetectUrls=$false
        $script:p4TranscriptBox.Text=($script:p4Transcript -join "`r`n`r`n")
        $script:p4Input=New-Object System.Windows.Forms.TextBox
        $script:p4Input.SetBounds(16,380,528,70)
        $script:p4Input.Multiline=$true;$script:p4Input.MaxLength=2000
        $script:p4Input.ScrollBars='Vertical'
        $script:p4Input.Add_KeyDown({
            param($sender,$e)
            if($e.KeyCode -eq [System.Windows.Forms.Keys]::Enter -and -not $e.Shift){
                $e.SuppressKeyPress=$true;Send-Phase4Input
            }
        })
        $script:p4Send=New-Object System.Windows.Forms.Button
        $script:p4Send.Text='Send';$script:p4Send.SetBounds(450,458,94,32)
        $script:p4Send.BackColor=[System.Drawing.Color]::FromArgb(121,213,220)
        $script:p4Send.FlatStyle='Flat'
        $script:p4Send.Add_Click({Send-Phase4Input})
        $script:p4Mic=New-Object System.Windows.Forms.Button
        $script:p4Mic.Text='Speak';$script:p4Mic.SetBounds(16,458,90,32)
        $script:p4Mic.Add_Click({Start-Phase4Mic})
        $stop=New-Object System.Windows.Forms.Button
        $stop.Text='Stop';$stop.SetBounds(112,458,74,32)
        $stop.Add_Click({Stop-Phase4Interaction})
        $clear=New-Object System.Windows.Forms.Button
        $clear.Text='Clear chat';$clear.SetBounds(192,458,94,32)
        $clear.Add_Click({
            Stop-Phase4Interaction
            $script:p4History.Clear();$script:p4Transcript.Clear();$script:p4TranscriptBox.Clear()
            Set-Phase4Status 'Chat cleared.'
        })
        $tts=New-Object System.Windows.Forms.CheckBox
        $tts.Text='Speak replies';$tts.SetBounds(296,462,145,26);$tts.Checked=$script:p4SpeakEnabled
        $tts.Add_CheckedChanged({param($sender,$e) $script:p4SpeakEnabled=$sender.Checked;if(-not $script:p4SpeakEnabled){Stop-Phase4Speech}})
        $local=New-Object System.Windows.Forms.CheckBox
        $local.Text='Enable local AI (Ollama)';$local.SetBounds(16,504,230,24);$local.Checked=$script:p4LocalEnabled
        $local.Add_CheckedChanged({param($sender,$e) $script:p4LocalEnabled=$sender.Checked;if(-not $script:p4LocalEnabled){Stop-Phase4Interaction}})
        $model=New-Object System.Windows.Forms.TextBox
        $model.SetBounds(253,504,291,26);$model.Text=$script:p4Model
        $model.Add_TextChanged({param($sender,$e) $script:p4Model=$sender.Text})
        $hint=New-Object System.Windows.Forms.Label
        $hint.Text='Installed model name (optional), e.g. your ollama list entry'
        $hint.SetBounds(16,535,528,22)
        $hint.ForeColor=[System.Drawing.Color]::FromArgb(70,100,111)
        $script:p4Status=New-Object System.Windows.Forms.Label
        $script:p4Status.Text='Ready. Try: remind me in 5 minutes to stretch'
        $script:p4Status.SetBounds(16,563,528,25)
        $script:p4Status.ForeColor=[System.Drawing.Color]::FromArgb(56,84,92)
        $form.Controls.AddRange([System.Windows.Forms.Control[]]@($title,$subtitle,$script:p4TranscriptBox,$script:p4Input,$script:p4Send,$script:p4Mic,$stop,$clear,$tts,$local,$model,$hint,$script:p4Status))
        $form.Add_FormClosing({
            param($sender,$e)
            if($e.CloseReason -eq [System.Windows.Forms.CloseReason]::UserClosing){
                $e.Cancel=$true
                Stop-Phase4Interaction
                $sender.Hide()
            }
        })
        $script:p4Form=$form
        if($script:p4Transcript.Count -eq 0){Add-Phase4Line 'Cat' 'Hi Sam! Ask me for a reminder, the time, battery status, or enable a local model to chat.'}
        $form.Show()
        $script:p4Input.Focus()|Out-Null
    } catch {
        [void][System.Windows.MessageBox]::Show('Unable to open the assistant window: '+$_.Exception.Message,'Floating Cat')
    }
}
