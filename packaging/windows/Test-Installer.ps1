[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Iscc,
    [Parameter(Mandatory)] [string] $Executable,
    [string] $PreviousExecutable = $Executable
)

$ErrorActionPreference = 'Stop'
if (Get-NetFirewallProfile -PolicyStore ActiveStore | Where-Object Enabled -ne 'True') {
    throw 'The installer smoke test requires an active Windows Firewall.'
}

function Invoke-Process([string] $File, [string[]] $Arguments) {
    $process = Start-Process -FilePath $File -ArgumentList $Arguments -PassThru -WindowStyle Hidden
    if (-not $process.WaitForExit(45000)) {
        Stop-Process -Id $process.Id
        throw "Timed out: $File"
    }
    if ($process.ExitCode -ne 0) { throw "Exit code $($process.ExitCode): $File" }
}

function Test-OfflineStartup([string] $File, [string] $Log) {
    $rule = New-NetFirewallRule -DisplayName "Ascend installer smoke $id" -Direction Outbound -Program $File -Action Block -Profile Any
    try {
        Invoke-Process $File @('--headless', '--quit-after', '3', '--log-file', ('"{0}"' -f $Log))
        if (-not (Test-Path -LiteralPath $Log -PathType Leaf) -or
            -not (Select-String -LiteralPath $Log -SimpleMatch 'Godot Engine v') -or
            (Select-String -LiteralPath $Log -Pattern 'SCRIPT ERROR|ERROR:')) {
            throw "Offline startup validation failed: $Log"
        }
    } finally {
        $rule | Remove-NetFirewallRule
    }
}

$id = [guid]::NewGuid().ToString('N')
$base = Join-Path ([IO.Path]::GetTempPath()) "ascend-installer-$id"
$installDir = Join-Path $base 'Program'
$packages = Join-Path $base 'Packages'
$exe = Join-Path $installDir 'Ascend.exe'
$settings = Join-Path $base 'Profile/AppData/Godot/app_userdata/Ascend/settings.json'
$baseline = '{"version":1,"preferences":{"locale":"pt_BR","reduced_motion":true}}'

New-Item -ItemType Directory -Path $base | Out-Null
& (Join-Path $PSScriptRoot 'Build-Installer.ps1') -Iscc $Iscc -Executable $PreviousExecutable -Version '0.0.1' -OutputDirectory $packages -SmokeId $id
& (Join-Path $PSScriptRoot 'Build-Installer.ps1') -Iscc $Iscc -Executable $Executable -Version '0.0.2' -OutputDirectory $packages -SmokeId $id
$setupArgs = @('/SP-', '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', ('/DIR="{0}"' -f $installDir))
$uninstallArgs = @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART')

$oldAppData = $env:APPDATA
try {
    $env:APPDATA = Join-Path $base 'Profile/AppData'
    if (Test-Path -LiteralPath $installDir) { throw 'The initial install directory must be empty.' }
    Invoke-Process (Join-Path $packages 'Ascend-0.0.1-windows-x64-setup.exe') ($setupArgs + ('/LOG="{0}"' -f (Join-Path $base 'install.log')))
    if ((Get-FileHash -LiteralPath $exe).Hash -ne (Get-FileHash -LiteralPath $PreviousExecutable).Hash) {
        throw 'The first installation did not install the expected executable.'
    }
    Test-OfflineStartup $exe (Join-Path $base 'startup.log')

    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $settings) | Out-Null
    [IO.File]::WriteAllText($settings, $baseline)
    Invoke-Process (Join-Path $packages 'Ascend-0.0.2-windows-x64-setup.exe') ($setupArgs + ('/LOG="{0}"' -f (Join-Path $base 'upgrade.log')))
    if ((Get-FileHash -LiteralPath $exe).Hash -ne (Get-FileHash -LiteralPath $Executable).Hash) {
        throw 'The upgrade did not install the expected executable.'
    }
    $uninstallKey = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Ascend-Smoke-$($id)_is1"
    if ((Get-ItemProperty -LiteralPath $uninstallKey).DisplayVersion -ne '0.0.2') {
        throw 'Registered uninstall version did not update.'
    }
    Test-OfflineStartup $exe (Join-Path $base 'upgrade-startup.log')
    if ([IO.File]::ReadAllText($settings) -ne $baseline) { throw 'User data changed during upgrade.' }

    Invoke-Process (Join-Path $installDir 'unins000.exe') ($uninstallArgs + ('/LOG="{0}"' -f (Join-Path $base 'uninstall.log')))
    if ((Test-Path -LiteralPath $exe) -or (Test-Path -LiteralPath $uninstallKey) -or
        [IO.File]::ReadAllText($settings) -ne $baseline) {
        throw 'Uninstall did not remove the application while preserving user data.'
    }
    Write-Host 'Clean install, offline startup, upgrade, and uninstall passed.'
} finally {
    $env:APPDATA = $oldAppData
    $uninstaller = Join-Path $installDir 'unins000.exe'
    if (Test-Path -LiteralPath $uninstaller -PathType Leaf) {
        try { Invoke-Process $uninstaller $uninstallArgs } catch { Write-Warning $_.Exception.Message }
    }
    Write-Host "Installer smoke logs: $base"
}
