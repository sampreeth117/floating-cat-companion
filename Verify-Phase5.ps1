param([switch]$PublicSource)
$ErrorActionPreference='Stop'
foreach($name in @('CatCompanion.ps1','Phase3.ps1','Phase5.ps1','Startup.ps1','Configure-Startup.ps1','Upgrades.ps1','Build-Exe.ps1')){
    $tokens=$null; $errors=$null
    $ast=[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot $name),[ref]$tokens,[ref]$errors)
    if($errors.Count){$errors | Format-List | Out-Host; throw "Syntax errors in $name"}
    Write-Host "Syntax OK: $name"
    if($name -eq 'Phase5.ps1'){$p5Ast=$ast}
}
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
function Test-Markup($file,$pattern,$names){
    $source=Get-Content -LiteralPath (Join-Path $PSScriptRoot $file) -Raw
    $match=[regex]::Match($source,$pattern)
    if(-not $match.Success){throw "Embedded XAML not found in $file"}
    [xml]$markup=$match.Groups[1].Value
    $reader=New-Object System.Xml.XmlNodeReader $markup
    try{
        $w=[Windows.Markup.XamlReader]::Load($reader)
        foreach($name in $names){if($null -eq $w.FindName($name)){throw "Missing $name in $file"}}
        Write-Host "WPF XAML load OK: $file"
    }finally{$reader.Close()}
}
Test-Markup 'CatCompanion.ps1' '(?ms)^\[xml\]\$xaml = @''\r?\n(.*?)\r?\n''@' @('Cat','ReadingScene','AccessoryHeadBow','AccessoryFlower','AccessoryCap','AccessoryCollar','AccessoryScarf','AccessoryBowTie','AccessoryGlasses','RestTilt','PeekShift','ToyScene','GroomPaw','BasketScene')
Test-Markup 'Phase5.ps1' '(?ms)^\[xml\]\$editorMarkup=@''\r?\n(.*?)\r?\n''@' @('Preview','CharacterName','ProfileChoice','PresetChoice','FurColor','EyeColor','OutlineColor','AccentColor','HeadChoice','NeckChoice','GlassesChoice','SaveButton','CancelButton')
foreach($name in @('New-Phase5Original','Copy-Phase5Profile','Test-Phase5Profile','ConvertTo-Phase5Color','Shift-Phase5Color')){
 $f=$p5Ast.Find({param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $name},$true)
 if($null -eq $f){throw "Missing $name"}
 . ([ScriptBlock]::Create($f.Extent.Text))
}
$profile=New-Phase5Original
if(-not (Test-Phase5Profile $profile)){throw 'Original profile did not validate'}
$copy=Copy-Phase5Profile $profile
$copy.Fur='#F0AE99'
if(-not (Test-Phase5Profile $copy) -or $profile.Fur -ne '#83D7DB'){throw 'Profile copy failed'}
$copy.Fur='invalid'
if(Test-Phase5Profile $copy){throw 'Invalid color accepted'}
$color=ConvertTo-Phase5Color '#79D5DC'
$shift=Shift-Phase5Color $color '#83D7DB' '#83D7DB'
if($shift -ne $color){throw 'Original palette not preserved'}
Write-Host 'Profile validation and original palette OK'
if(-not $PublicSource -and @(Get-ChildItem (Join-Path $PSScriptRoot 'Sounds') -Filter '*.wav' -File).Count -ne 6){throw 'Expected six audio clips'}
if(Test-Path (Join-Path $PSScriptRoot 'Phase4.ps1')){throw 'Phase4 unexpectedly installed'}
$tokens=$null;$errors=$null
$upAst=[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot 'Upgrades.ps1'),[ref]$tokens,[ref]$errors)
$f=$upAst.Find({param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Convert-AnimationFrames'},$true)
. ([ScriptBlock]::Create($f.Extent.Text))
$frames=Convert-AnimationFrames "0,0,0,0,0,0,0`n1,15,0,-10,0,0,2"
if($frames.Count -ne 2 -or $frames[1][1] -ne 15){throw 'Keyframe parser failed'}
$rejected=$false
try{[void](Convert-AnimationFrames "0,0,0,0,0,0,0`n1,99,0,0,0,0,0")}catch{$rejected=$true}
if(-not $rejected){throw 'Invalid keyframe angle accepted'}
Write-Host 'XAML, profiles, keyframe validation and AI exclusion OK. Launch the cat and test live behavior.'

# Exercise real filesystem saves and overwrites without running the desktop companion.
foreach($item in @(@{Ast=$p5Ast;Name='Save-Phase5Profile'},@{Ast=$upAst;Name='Save-CompanionSettings'})){
    $functionName=$item.Name
    $f=$item.Ast.Find({param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $functionName},$true)
    if($null -eq $f){throw "Missing $functionName"}
    . ([ScriptBlock]::Create($f.Extent.Text))
}
function Set-Phase5Appearance($profile) {} # No live window in this test.
$testDir=Join-Path ([IO.Path]::GetTempPath()) ('FloatingCat-save-test-'+[Guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($testDir)
try{
    $script:p5ProfileFile=Join-Path $testDir 'CharacterProfiles.json'
    $script:p5Profiles=@{}
    $script:tray=$null
    $profile=New-Phase5Original
    Save-Phase5Profile $profile
    $initial=Get-Content -LiteralPath $script:p5ProfileFile -Raw | ConvertFrom-Json
    if($initial.active -ne $profile.Name -or $initial.profiles[0].Fur -ne '#83D7DB'){throw 'Character profile first save failed'}
    $profile.Fur='#F0AE99'
    Save-Phase5Profile $profile
    $saved=Get-Content -LiteralPath $script:p5ProfileFile -Raw | ConvertFrom-Json
    if($saved.active -ne $profile.Name -or $saved.profiles.Count -ne 1 -or $saved.profiles[0].Fur -ne '#F0AE99'){throw 'Character profile overwrite failed'}
    if($script:p5Active.Fur -ne '#F0AE99'){throw 'Active profile was not updated'}
    Write-Host 'Character profile first save and overwrite OK'

    $script:settingsPath=Join-Path $testDir 'CompanionSettings.json'
    $script:posX=100; $script:posY=200; $script:volume=0.5; $script:friendship=0; $script:scale=0.7; $script:basket='None'; $script:exclusions=@(); $script:customFrames=@()
    foreach($key in @('muted','quiet','roam','follow','gravity','ledge','phase3Aware','phase3PowerAlerts')){Set-Variable -Name $key -Scope Script -Value $false}
    Save-CompanionSettings
    $initialSettings=Get-Content -LiteralPath $script:settingsPath -Raw | ConvertFrom-Json
    if($initialSettings.x -ne 100 -or $initialSettings.y -ne 200){throw 'Companion settings first save failed'}
    $script:posX=300
    Save-CompanionSettings
    $settings=Get-Content -LiteralPath $script:settingsPath -Raw | ConvertFrom-Json
    if($settings.x -ne 300 -or $settings.y -ne 200){throw 'Companion settings overwrite failed'}
    if(@(Get-ChildItem -LiteralPath $testDir -Filter '*.tmp').Count -ne 0){throw 'Save left temporary files behind'}
    Write-Host 'Companion settings first save and overwrite OK'
}finally{
    foreach($file in @(Get-ChildItem -LiteralPath $testDir -File)){[IO.File]::Delete($file.FullName)}
    [IO.Directory]::Delete($testDir)
}
