# Windows sign-in startup uses the current user's Startup folder only.
# Nothing is written unless the user explicitly enables/disables the option.
$script:catStartupRoot=$PSScriptRoot
$script:catStartupMarker='Floating Cat companion - user sign-in startup'
function Get-CatStartupLink {
    $folder=[Environment]::GetFolderPath([System.Environment+SpecialFolder]::Startup)
    if([string]::IsNullOrWhiteSpace($folder) -or -not (Test-Path -LiteralPath $folder -PathType Container)){
        throw 'Windows Startup folder is unavailable for this user.'
    }
    return (Join-Path $folder 'Sam Floating Cat.lnk')
}
function Get-CatStartupTarget {
    $hostExe=Join-Path $script:catStartupRoot 'FloatingCat.exe'
    if(Test-Path -LiteralPath $hostExe -PathType Leaf){return [pscustomobject]@{Exe=$hostExe;Arguments='';Directory=$script:catStartupRoot}}
    $exe=Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $scriptPath=Join-Path $script:catStartupRoot 'CatCompanion.ps1'
    if(-not (Test-Path -LiteralPath $exe -PathType Leaf) -or -not (Test-Path -LiteralPath $scriptPath -PathType Leaf)){
        throw 'PowerShell or the cat application could not be found. Extract the full ZIP first.'
    }
    return [pscustomobject]@{
        Exe=$exe
        Arguments=('-NoLogo -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File "'+$scriptPath+'"')
        Directory=$script:catStartupRoot
    }
}
function Get-CatStartupState {
    $shell=$null;$shortcut=$null
    try{
        $link=Get-CatStartupLink
        if(-not (Test-Path -LiteralPath $link)){return 'Off'}
        $shell=New-Object -ComObject WScript.Shell
        $shortcut=$shell.CreateShortcut($link)
        if($shortcut.Description -ne $script:catStartupMarker){return 'Conflict'}
        $target=Get-CatStartupTarget
        if($shortcut.TargetPath -eq $target.Exe -and $shortcut.Arguments -eq $target.Arguments){return 'Current'}
        return 'OtherBuild'
    }catch{return 'Unavailable'}
    finally{
        if($null -ne $shortcut){[void][Runtime.InteropServices.Marshal]::ReleaseComObject($shortcut)}
        if($null -ne $shell){[void][Runtime.InteropServices.Marshal]::ReleaseComObject($shell)}
    }
}
function Set-CatStartup([bool]$enable) {
    $state=Get-CatStartupState
    if($state -eq 'Unavailable'){throw 'Startup folder or shortcut is unavailable.'}
    if($state -eq 'Conflict'){throw 'A different shortcut named Sam Floating Cat.lnk exists. Nothing was modified.'}
    $link=Get-CatStartupLink
    if(-not $enable){
        if($state -in @('Current','OtherBuild')){Remove-Item -LiteralPath $link -Force -ErrorAction Stop}
        if((Get-CatStartupState) -ne 'Off'){throw 'Could not verify that startup was disabled.'}
        return 'Floating Cat will no longer start automatically.'
    }
    if($state -eq 'Current'){return 'Floating Cat already starts automatically when you sign in.'}
    $target=Get-CatStartupTarget
    $shell=$null;$shortcut=$null
    try{
        $shell=New-Object -ComObject WScript.Shell
        $shortcut=$shell.CreateShortcut($link)
        $shortcut.TargetPath=$target.Exe
        $shortcut.Arguments=$target.Arguments
        $shortcut.WorkingDirectory=$target.Directory
        $shortcut.Description=$script:catStartupMarker
        $shortcut.WindowStyle=7
        $shortcut.Save()
    }finally{
        if($null -ne $shortcut){[void][Runtime.InteropServices.Marshal]::ReleaseComObject($shortcut)}
        if($null -ne $shell){[void][Runtime.InteropServices.Marshal]::ReleaseComObject($shell)}
    }
    if((Get-CatStartupState) -ne 'Current'){throw 'Startup shortcut could not be verified.'}
    return 'Floating Cat will start automatically whenever you sign in to Windows.'
}
function Add-CatStartupMenu($menu) {
    $item=$menu.Items.Add('Start with Windows')
    $item.Checked=((Get-CatStartupState) -eq 'Current')
    $item.Add_Click({
        param($sender,$e)
        try{
            $state=Get-CatStartupState
            $message=Set-CatStartup ($state -ne 'Current')
            $sender.Checked=((Get-CatStartupState) -eq 'Current')
            [void][System.Windows.MessageBox]::Show($message,'Floating Cat')
        }catch{
            $sender.Checked=((Get-CatStartupState) -eq 'Current')
            [void][System.Windows.MessageBox]::Show($_.Exception.Message,'Floating Cat - startup option')
        }
    })
}
