# Local character profiles. No microphone, AI, browser, server or network.
$script:p5Editor=$null
$script:p5EditorCommitted=$false
$script:p5Loading=$false
$script:p5Draft=$null
$script:p5Active=$null
$script:p5Bindings=New-Object 'System.Collections.Generic.List[object]'
$script:p5Profiles=@{}
$script:p5ProfileFile=Join-Path $PSScriptRoot $(if($CompanionId -le 1){'CharacterProfiles.json'}else{"CharacterProfiles-$CompanionId.json"})
$script:p5Presets=[ordered]@{
    'Original turquoise'=@('#83D7DB','#203037','#38545C','#F4A7AF')
    'Peach blossom'=@('#F0AE99','#4E3038','#6A4043','#C76E91')
    'Lavender moon'=@('#B6A3E2','#342A54','#535077','#E8A9D8')
    'Honey cream'=@('#F0D69F','#634633','#735B40','#B56F58')
    'Mint garden'=@('#9FD6B1','#28483D','#436657','#F1C27D')
    'Midnight blue'=@('#586988','#E3DABF','#26354B','#D8B981')
    'Winter snow'=@('#D8E9F1','#344E67','#557389','#D74658')
    'Spring garden'=@('#C4E5A4','#40543C','#61784C','#E89BAE')
    'Autumn pumpkin'=@('#F0BA80','#5C3934','#915C41','#BB5536')
    'Festival sparkle'=@('#C3B8EF','#332F51','#5A477C','#E6B74E')
}
function New-Phase5Original {
    return [pscustomobject]@{Name='Original turquoise';Fur='#83D7DB';Eye='#203037';Outline='#38545C';Accent='#F4A7AF';Head='None';Neck='None';Glasses=$false}
}
function Copy-Phase5Profile($profile) {
    return [pscustomobject]@{Name=[string]$profile.Name;Fur=[string]$profile.Fur;Eye=[string]$profile.Eye;Outline=[string]$profile.Outline;Accent=[string]$profile.Accent;Head=[string]$profile.Head;Neck=[string]$profile.Neck;Glasses=[bool]$profile.Glasses}
}
function Test-Phase5Profile($profile) {
    if($null -eq $profile){return $false}
    if([string]::IsNullOrWhiteSpace([string]$profile.Name) -or ([string]$profile.Name).Length -gt 32 -or [string]$profile.Name -match '[\p{Cc}]'){return $false}
    foreach($key in @('Fur','Eye','Outline','Accent')){
        if([string]$profile.$key -notmatch '^#[0-9a-fA-F]{6}$'){return $false}
    }
    if([string]$profile.Head -notin @('None','Bow','Flower','Cap') -or [string]$profile.Neck -notin @('None','Collar','Scarf','Bow tie')){return $false}
    if($profile.Glasses -isnot [bool]){return $false}
    return $true
}
function ConvertTo-Phase5Color([string]$hex) {
    return [System.Windows.Media.ColorConverter]::ConvertFromString($hex)
}
function Shift-Phase5Color($original,[string]$base,[string]$target) {
    if($base -eq $target){return $original}
    $b=ConvertTo-Phase5Color $base
    $n=ConvertTo-Phase5Color $target
    $r=[byte][Math]::Max(0,[Math]::Min(255,[int]$original.R + [int]$n.R - [int]$b.R))
    $g=[byte][Math]::Max(0,[Math]::Min(255,[int]$original.G + [int]$n.G - [int]$b.G))
    $bl=[byte][Math]::Max(0,[Math]::Min(255,[int]$original.B + [int]$n.B - [int]$b.B))
    return [System.Windows.Media.Color]::FromArgb($original.A,$r,$g,$bl)
}
function Register-Phase5Palette($node) {
    if($node -is [System.Windows.Shapes.Shape]){
        foreach($property in @('Fill','Stroke')){
            $brush=$node.$property
            if($null -eq $brush){continue}
            $role=''
            if(($property -eq 'Fill' -and $node.Tag -eq 'P5Accent') -or ($property -eq 'Stroke' -and $node.Tag -eq 'P5AccentStroke')){
                $role='Accent'
            } elseif($brush -is [System.Windows.Media.LinearGradientBrush] -and $property -eq 'Fill'){
                $role='Fur'
            } elseif($brush -is [System.Windows.Media.SolidColorBrush]){
                $hex=('#{0:X2}{1:X2}{2:X2}' -f $brush.Color.R,$brush.Color.G,$brush.Color.B)
                if($property -eq 'Fill' -and $hex -in @('#79D5DC','#A2E8E7','#D1F3F0','#9BE5E4','#8AD4D9')){$role='Fur'}
                elseif($hex -in @('#38545C','#405A62')){$role='Outline'}
                elseif($hex -eq '#203037' -and ($property -eq 'Fill' -or $node.Parent.Name -in @('HappyEyes','SleepEyes'))){$role='Eye'}
            }
            if($role){$script:p5Bindings.Add([pscustomobject]@{Node=$node;Property=$property;Role=$role;Brush=$brush.CloneCurrentValue()})}
        }
    }
    if($node -is [System.Windows.Controls.Panel]){foreach($child in $node.Children){Register-Phase5Palette $child}}
}
function Set-Phase5Appearance($profile) {
    if(-not (Test-Phase5Profile $profile)){return}
    $base=New-Phase5Original
    foreach($binding in $script:p5Bindings){
        $brush=$binding.Brush.CloneCurrentValue()
        $role=$binding.Role
        $target=[string]$profile.$role;$origin=[string]$base.$role
        if($brush -is [System.Windows.Media.SolidColorBrush]){
            $brush.Color=Shift-Phase5Color $brush.Color $origin $target
        } elseif($brush -is [System.Windows.Media.LinearGradientBrush]){
            foreach($stop in $brush.GradientStops){$stop.Color=Shift-Phase5Color $stop.Color $origin $target}
        }
        $targetNode=$binding.Node; $propertyName=$binding.Property
        $targetNode.$propertyName=$brush
    }
    $map=@{
        AccessoryHeadBow=($profile.Head -eq 'Bow');AccessoryFlower=($profile.Head -eq 'Flower');AccessoryCap=($profile.Head -eq 'Cap')
        AccessoryCollar=($profile.Neck -eq 'Collar');AccessoryScarf=($profile.Neck -eq 'Scarf');AccessoryBowTie=($profile.Neck -eq 'Bow tie')
        AccessoryGlasses=[bool]$profile.Glasses
    }
    foreach($key in $map.Keys){
        $element=$script:window.FindName($key)
        if($null -ne $element){$element.Visibility=if($map[$key]){'Visible'}else{'Collapsed'}}
    }
}
function Get-Phase5TrayText {
    if($null -ne $script:p5Active){return "Floating Cat - $($script:p5Active.Name)"}
    return 'Floating Cat - Phase 5'
}
function Initialize-Phase5 {
    $original=New-Phase5Original
    $script:p5Profiles[$original.Name]=$original
    $script:p5Active=Copy-Phase5Profile $original
    Register-Phase5Palette $script:Cat
    try {
        if(Test-Path -LiteralPath $script:p5ProfileFile -PathType Leaf){
            $file=Get-Item -LiteralPath $script:p5ProfileFile
            if($file.Length -gt 131072){throw 'Profile file too large'}
            $data=Get-Content -LiteralPath $script:p5ProfileFile -Raw | ConvertFrom-Json
            if($data.version -ne 1){throw 'Unsupported profile version'}
            $loaded=@{}
            foreach($profile in @($data.profiles | Select-Object -First 30)){
                if(-not (Test-Phase5Profile $profile)){throw 'Invalid character profile'}
                $loaded[$profile.Name]=Copy-Phase5Profile $profile
            }
            foreach($key in $loaded.Keys){$script:p5Profiles[$key]=$loaded[$key]}
            if($script:p5Profiles.ContainsKey([string]$data.active)){$script:p5Active=Copy-Phase5Profile $script:p5Profiles[[string]$data.active]}
        }
    } catch { Write-Warning 'Saved character profiles could not be loaded; using the original cat.' }
    Set-Phase5Appearance $script:p5Active
}
function Save-Phase5Profile($profile) {
    if(-not (Test-Phase5Profile $profile)){throw 'Use a name of 1-32 characters and valid colors.'}
    $copy=@{}
    foreach($name in $script:p5Profiles.Keys){$copy[$name]=Copy-Phase5Profile $script:p5Profiles[$name]}
    if(-not $copy.ContainsKey($profile.Name) -and $copy.Count -ge 30){throw 'Maximum 30 saved profiles.'}
    $copy[$profile.Name]=Copy-Phase5Profile $profile
    $data=@{version=1;active=$profile.Name;profiles=@($copy.Values|Sort-Object Name)}|ConvertTo-Json -Depth 4
    $temp=$script:p5ProfileFile+'.'+[Guid]::NewGuid().ToString('N')+'.tmp'
    try{
        [System.IO.File]::WriteAllText($temp,$data,[System.Text.UTF8Encoding]::new($false))
        if([System.IO.File]::Exists($script:p5ProfileFile)){[System.IO.File]::Replace($temp,$script:p5ProfileFile,[System.Management.Automation.Language.NullString]::Value)}
        else{[System.IO.File]::Move($temp,$script:p5ProfileFile)}
    } finally{
        if([System.IO.File]::Exists($temp)){[System.IO.File]::Delete($temp)}
    }
    $script:p5Profiles=$copy
    $script:p5Active=Copy-Phase5Profile $profile
    Set-Phase5Appearance $script:p5Active
    if($null -ne $script:tray){$script:tray.Text=Get-Phase5TrayText}
}
function Update-Phase5Swatches {
    if($null -eq $script:p5Editor){return}
    foreach($key in @('Fur','Eye','Outline','Accent')){
        $button=$script:p5Editor.FindName($key+'Color')
        $color=ConvertTo-Phase5Color $script:p5Draft.$key
        $button.Background=[System.Windows.Media.SolidColorBrush]::new($color)
        $bright=0.299*$color.R+0.587*$color.G+0.114*$color.B
        $button.Foreground=if($bright -gt 145){[System.Windows.Media.Brushes]::Black}else{[System.Windows.Media.Brushes]::White}
        $button.Content=$script:p5Draft.$key
    }
}
function Show-Phase5Draft {
    if($null -eq $script:p5Editor){return}
    Set-Phase5Appearance $script:p5Draft
    Update-Phase5Swatches
    $script:p5Editor.FindName('PreviewName').Text=$script:p5Draft.Name
}
function Set-Phase5EditorFields {
    if($null -eq $script:p5Editor){return}
    $script:p5Loading=$true
    try {
        $script:p5Editor.FindName('CharacterName').Text=$script:p5Draft.Name
        $script:p5Editor.FindName('HeadChoice').SelectedItem=$script:p5Draft.Head
        $script:p5Editor.FindName('NeckChoice').SelectedItem=$script:p5Draft.Neck
        $script:p5Editor.FindName('GlassesChoice').IsChecked=$script:p5Draft.Glasses
        Show-Phase5Draft
    } finally{$script:p5Loading=$false}
}
function Read-Phase5EditorFields {
    if($null -eq $script:p5Editor -or $script:p5Loading){return}
    $name=$script:p5Editor.FindName('CharacterName').Text.Trim()
    if(-not [string]::IsNullOrWhiteSpace($name)){$script:p5Draft.Name=$name}
    $script:p5Draft.Head=[string]$script:p5Editor.FindName('HeadChoice').SelectedItem
    $script:p5Draft.Neck=[string]$script:p5Editor.FindName('NeckChoice').SelectedItem
    $script:p5Draft.Glasses=($script:p5Editor.FindName('GlassesChoice').IsChecked -eq $true)
    Show-Phase5Draft
}
function Pick-Phase5Color([string]$role) {
    if($null -eq $script:p5Editor -or $role -notin @('Fur','Eye','Outline','Accent')){return}
    $dialog=New-Object System.Windows.Forms.ColorDialog
    try {
        $dialog.FullOpen=$true
        $dialog.Color=[System.Drawing.ColorTranslator]::FromHtml($script:p5Draft.$role)
        if($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK -and $null -ne $script:p5Editor -and -not $script:fullscreenSuppressed){
            $script:p5Draft.$role=('#{0:X2}{1:X2}{2:X2}' -f $dialog.Color.R,$dialog.Color.G,$dialog.Color.B)
            $script:p5Loading=$true
            try{$script:p5Editor.FindName('PresetChoice').SelectedIndex=-1}finally{$script:p5Loading=$false}
            Show-Phase5Draft
        }
    }finally{$dialog.Dispose()}
}
function Suspend-Phase5Editor {
    if($null -ne $script:p5Editor){
        try{$script:p5Editor.Close()}catch{}
    }
}
function Open-Phase5Editor {
    if($script:fullscreenSuppressed -or (Test-Fullscreen)){return}
    if($null -ne $script:p5Editor){[void]$script:p5Editor.Activate();return}
    if($script:manualHidden){Show-Cat;if($script:fullscreenSuppressed){return}}
    # An ordinary non-topmost editor window; no new overlay over fullscreen.
    try {
[xml]$editorMarkup=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
 xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
 Title="Character studio" Width="700" Height="535" MinWidth="650" MinHeight="505" WindowStartupLocation="CenterScreen"
 Background="#F2F7F6" FontFamily="Segoe UI" FontSize="13" Foreground="#26383E" ShowInTaskbar="True">
 <Window.Resources>
   <Style TargetType="TextBlock"><Setter Property="VerticalAlignment" Value="Center"/></Style>
   <Style TargetType="ComboBox"><Setter Property="Height" Value="29"/><Setter Property="Margin" Value="0,3,0,10"/></Style>
   <Style TargetType="Button"><Setter Property="Padding" Value="12,6"/><Setter Property="Margin" Value="0,0,8,0"/><Setter Property="MinHeight" Value="32"/></Style>
 </Window.Resources>
 <Grid Margin="20">
  <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
  <StackPanel Grid.Row="0" Margin="0,0,0,15">
   <TextBlock Text="Character studio" FontSize="25" FontWeight="SemiBold"/>
   <TextBlock Text="Choose her colors, outfit and accessories." Foreground="#547078" Margin="0,4,0,0"/>
  </StackPanel>
  <Grid Grid.Row="1">
   <Grid.ColumnDefinitions><ColumnDefinition Width="220"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
   <Border Grid.Column="0" CornerRadius="12" Background="#FFFFFF" BorderBrush="#D3E3E1" BorderThickness="1" Padding="14" Margin="0,0,18,0">
    <StackPanel VerticalAlignment="Center" HorizontalAlignment="Center" Width="180">
     <TextBlock Text="Live preview" FontWeight="SemiBold" HorizontalAlignment="Center" Foreground="#547078"/>
     <Rectangle x:Name="Preview" Width="180" Height="195" Margin="0,14,0,10"/>
     <TextBlock x:Name="PreviewName" Text="Original turquoise" FontWeight="SemiBold" FontSize="16" TextAlignment="Center" TextWrapping="Wrap"/>
     <TextBlock Text="Changes appear on your cat as you edit." Foreground="#547078" TextWrapping="Wrap" TextAlignment="Center" Margin="0,6,0,0"/>
    </StackPanel>
   </Border>
   <ScrollViewer Grid.Column="1" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
    <StackPanel Margin="0,0,4,0">
     <TextBlock Text="Saved characters" FontWeight="SemiBold"/>
     <ComboBox x:Name="ProfileChoice"/>
     <TextBlock Text="Character name" FontWeight="SemiBold"/>
     <TextBox x:Name="CharacterName" MaxLength="32" Height="29" VerticalContentAlignment="Center" Margin="0,3,0,10"/>
     <TextBlock Text="Color preset" FontWeight="SemiBold"/>
     <ComboBox x:Name="PresetChoice"/>
     <Grid Margin="0,0,0,11">
      <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
      <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
      <StackPanel Grid.Row="0" Grid.Column="0" Margin="0,0,8,7"><TextBlock Text="Fur"/><Button x:Name="FurColor" Tag="Fur" HorizontalContentAlignment="Center" Margin="0,3,0,0"/></StackPanel>
      <StackPanel Grid.Row="0" Grid.Column="1" Margin="0,0,0,7"><TextBlock Text="Eyes"/><Button x:Name="EyeColor" Tag="Eye" HorizontalContentAlignment="Center" Margin="0,3,0,0"/></StackPanel>
      <StackPanel Grid.Row="1" Grid.Column="0" Margin="0,0,8,0"><TextBlock Text="Outline"/><Button x:Name="OutlineColor" Tag="Outline" HorizontalContentAlignment="Center" Margin="0,3,0,0"/></StackPanel>
      <StackPanel Grid.Row="1" Grid.Column="1"><TextBlock Text="Accessory color"/><Button x:Name="AccentColor" Tag="Accent" HorizontalContentAlignment="Center" Margin="0,3,0,0"/></StackPanel>
     </Grid>
     <Grid>
      <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
      <StackPanel Grid.Column="0" Margin="0,0,8,0"><TextBlock Text="Headwear" FontWeight="SemiBold"/><ComboBox x:Name="HeadChoice"/></StackPanel>
      <StackPanel Grid.Column="1"><TextBlock Text="Neckwear" FontWeight="SemiBold"/><ComboBox x:Name="NeckChoice"/></StackPanel>
     </Grid>
     <CheckBox x:Name="GlassesChoice" Content="Glasses" Margin="0,3,0,6"/>
    </StackPanel>
   </ScrollViewer>
  </Grid>
  <Grid Grid.Row="2" Margin="0,14,0,0">
   <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
   <TextBlock x:Name="EditorStatus" Grid.Row="0" Text="Save a new name to create a character, or update an existing name." Foreground="#547078" TextWrapping="Wrap" Margin="0,0,0,9"/>
   <StackPanel Grid.Row="1" Orientation="Horizontal" HorizontalAlignment="Right">
     <Button x:Name="ResetButton" Content="Restore original"/>
     <Button x:Name="CancelButton" Content="Cancel"/>
     <Button x:Name="SaveButton" Content="Save &amp; use" Background="#79D5DC" Foreground="#203037" FontWeight="SemiBold" Margin="0"/>
   </StackPanel>
  </Grid>
 </Grid>
</Window>
'@
        $reader=New-Object System.Xml.XmlNodeReader $editorMarkup
        try{$editor=[Windows.Markup.XamlReader]::Load($reader)}finally{$reader.Close()}
        $script:p5Editor=$editor
        $script:p5Draft=Copy-Phase5Profile $script:p5Active
        $script:p5EditorCommitted=$false
        $previewBrush=New-Object System.Windows.Media.VisualBrush
        $previewBrush.Visual=$script:Cat
        $previewBrush.Stretch=[System.Windows.Media.Stretch]::Uniform
        $editor.FindName('Preview').Fill=$previewBrush
        $script:p5Loading=$true
        $profileList=$editor.FindName('ProfileChoice')
        foreach($name in @($script:p5Profiles.Keys|Sort-Object)){[void]$profileList.Items.Add($name)}
        $profileList.SelectedItem=$script:p5Active.Name
        $presetList=$editor.FindName('PresetChoice')
        foreach($name in $script:p5Presets.Keys){[void]$presetList.Items.Add([string]$name)}
        $presetList.SelectedIndex=-1
        $head=$editor.FindName('HeadChoice')
        foreach($name in @('None','Bow','Flower','Cap')){[void]$head.Items.Add($name)}
        $neck=$editor.FindName('NeckChoice')
        foreach($name in @('None','Collar','Scarf','Bow tie')){[void]$neck.Items.Add($name)}
        Set-Phase5EditorFields
        $script:p5Loading=$false
        $profileList.Add_SelectionChanged({
            param($sender,$e)
            if($script:p5Loading -or $null -eq $sender.SelectedItem){return}
            $name=[string]$sender.SelectedItem
            if($script:p5Profiles.ContainsKey($name)){
                $script:p5Draft=Copy-Phase5Profile $script:p5Profiles[$name]
                $script:p5Loading=$true
                try{$script:p5Editor.FindName('PresetChoice').SelectedIndex=-1}finally{$script:p5Loading=$false}
                Set-Phase5EditorFields
            }
        })
        $presetList.Add_SelectionChanged({
            param($sender,$e)
            if($script:p5Loading -or $null -eq $sender.SelectedItem){return}
            $preset=[string]$sender.SelectedItem
            $colors=$script:p5Presets[$preset]
            if($null -eq $colors){return}
            $script:p5Draft.Fur=$colors[0];$script:p5Draft.Eye=$colors[1];$script:p5Draft.Outline=$colors[2];$script:p5Draft.Accent=$colors[3]
            if($script:p5Draft.Name -eq 'Original turquoise' -and $preset -ne 'Original turquoise'){$script:p5Draft.Name=$preset}
            Set-Phase5EditorFields
        })
        $editor.FindName('CharacterName').Add_TextChanged({Read-Phase5EditorFields})
        $head.Add_SelectionChanged({Read-Phase5EditorFields})
        $neck.Add_SelectionChanged({Read-Phase5EditorFields})
        $editor.FindName('GlassesChoice').Add_Checked({Read-Phase5EditorFields})
        $editor.FindName('GlassesChoice').Add_Unchecked({Read-Phase5EditorFields})
        foreach($key in @('Fur','Eye','Outline','Accent')){
            $editor.FindName($key+'Color').Add_Click({param($sender,$e) Pick-Phase5Color ([string]$sender.Tag)})
        }
        $editor.FindName('ResetButton').Add_Click({
            $script:p5Draft=New-Phase5Original
            $script:p5Loading=$true
            try{
                $script:p5Editor.FindName('PresetChoice').SelectedItem='Original turquoise'
                $script:p5Editor.FindName('ProfileChoice').SelectedIndex=-1
            }finally{$script:p5Loading=$false}
            Set-Phase5EditorFields
        })
        $editor.FindName('CancelButton').Add_Click({$script:p5Editor.Close()})
        $editor.FindName('SaveButton').Add_Click({
            try {
                Read-Phase5EditorFields
                $name=$script:p5Editor.FindName('CharacterName').Text.Trim()
                if([string]::IsNullOrWhiteSpace($name)){throw 'Please enter a character name.'}
                $script:p5Draft.Name=$name
                Save-Phase5Profile $script:p5Draft
                $script:p5EditorCommitted=$true
                $script:p5Editor.Close()
            } catch {
                if($null -ne $script:p5Editor){$script:p5Editor.FindName('EditorStatus').Text='Could not save: '+$_.Exception.Message}
            }
        })
        $editor.Add_Closed({
            if(-not $script:p5EditorCommitted){Set-Phase5Appearance $script:p5Active}
            $script:p5Editor=$null
            $script:p5Draft=$null
            $script:p5Loading=$false
        })
        $editor.Show()
    } catch {
        $script:p5Editor=$null
        $script:p5Loading=$false
        Set-Phase5Appearance $script:p5Active
        [void][System.Windows.MessageBox]::Show('Character editor could not be opened: '+$_.Exception.Message,'Floating Cat')
    }
}
