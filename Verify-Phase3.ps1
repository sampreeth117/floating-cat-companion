$ErrorActionPreference='Stop'
foreach($name in @('CatCompanion.ps1','Phase3.ps1')){
    $tokens=$null; $errors=$null
    $ast=[System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot $name),[ref]$tokens,[ref]$errors)
    if($errors.Count){$errors | Format-List | Out-Host; throw "Syntax errors in $name"}
    Write-Host "Syntax OK: $name"
}
# Parse the actual WPF markup with the same loader used by the app.
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
$mainSource=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'CatCompanion.ps1') -Raw
$match=[regex]::Match($mainSource,'(?ms)^\[xml\]\$xaml = @''\r?\n(.*?)\r?\n''@')
if(-not $match.Success){throw 'Embedded XAML not found'}
[xml]$markup=$match.Groups[1].Value
$reader=New-Object System.Xml.XmlNodeReader $markup
try {
    $window=[Windows.Markup.XamlReader]::Load($reader)
    if($null -eq $window.FindName('Cat') -or $null -eq $window.FindName('ReadingScene')){throw 'Missing character/prop element'}
    Write-Host 'WPF XAML load OK (no window displayed)'
} finally {$reader.Close()}
# Load only the pure classifier's definition: no app launch or system reads.
$classifier=$ast.Find({param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Get-Phase3Category'},$true)
if($null -eq $classifier){throw 'Classifier not found'}
. ([ScriptBlock]::Create($classifier.Extent.Text))
$cases=@{
    'brave'='Browser'; 'Antigravity'='Coding'; 'Code'='Coding'
    'EXCEL'='Office'; 'ms-teams'='Communication'; 'vlc'='Media'; 'ChatGPT'='AI'
    'WindowsTerminal'='Terminal'; 'blender'='Creative'; 'explorer'='Files'
    'steam'='Gaming'; 'unrecognized-app'='Other'
}
foreach($name in $cases.Keys){
    if((Get-Phase3Category $name) -ne $cases[$name]){throw "Wrong category: $name"}
}
Write-Host "Classification OK: $($cases.Count) examples"
$files=@(Get-ChildItem (Join-Path $PSScriptRoot 'Sounds') -Filter '*.wav' -File)
if($files.Count -ne 6){throw 'Expected exactly six supplied WAV files'}
foreach($name in @('greeting','happy','surprised','annoyed','purr','chirp')){
    if(-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot "Sounds/$name.wav"))){throw "Missing audio $name"}
}
Write-Host 'Six audio assets OK'
Write-Host 'Static smoke tests passed. Run the desktop checklist for live behavior.'
