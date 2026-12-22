$ErrorActionPreference='Stop'
if($PSVersionTable.PSEdition -ne 'Desktop'){throw 'Use Windows PowerShell 5.1.'}
$source=Join-Path $PSScriptRoot 'FloatingCatHost.cs'
$exe=Join-Path $PSScriptRoot 'FloatingCat.exe'
$compiler=Join-Path ([Runtime.InteropServices.RuntimeEnvironment]::GetRuntimeDirectory()) 'csc.exe'
if(-not (Test-Path -LiteralPath $compiler)){throw '.NET Framework C# compiler not found.'}
$sma=[System.Management.Automation.PowerShell].Assembly.Location
& $compiler /nologo /target:winexe /platform:anycpu "/out:$exe" "/reference:$sma" /reference:System.Windows.Forms.dll $source
if($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $exe)){throw 'Executable compilation failed.'}
Write-Host "Built $exe"
