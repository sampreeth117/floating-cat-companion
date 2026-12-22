param([ValidateSet('Enable','Disable')][string]$Mode)
$ErrorActionPreference='Stop'
try{
    . (Join-Path $PSScriptRoot 'Startup.ps1')
    if([string]::IsNullOrWhiteSpace($Mode)){throw 'Use Enable-Startup.cmd or Disable-Startup.cmd.'}
    Write-Host (Set-CatStartup ($Mode -eq 'Enable')) -ForegroundColor Green
    if($Mode -eq 'Enable'){Write-Host 'Keep this extracted folder in the same location.'}
}catch{
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
