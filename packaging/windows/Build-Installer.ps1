[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Iscc,
    [Parameter(Mandatory)] [string] $Executable,
    [Parameter(Mandatory)] [ValidatePattern('^\d{1,4}\.\d{1,4}\.\d{1,4}$')] [string] $Version,
    [Parameter(Mandatory)] [string] $OutputDirectory,
    [ValidatePattern('^[a-f0-9]{32}$')] [string] $SmokeId
)

$ErrorActionPreference = 'Stop'
$compiler = (Get-Item -LiteralPath $Iscc).FullName
$binary = (Get-Item -LiteralPath $Executable).FullName
$reader = [IO.BinaryReader]::new([IO.File]::OpenRead($binary))
try {
    if ($reader.ReadUInt16() -ne 0x5A4D) { throw 'The executable is not a Windows PE file.' }
    $reader.BaseStream.Position = 0x3C
    $reader.BaseStream.Position = $reader.ReadUInt32()
    if ($reader.ReadUInt32() -ne 0x00004550 -or $reader.ReadUInt16() -ne 0x8664) {
        throw 'The executable must be a Windows x64 PE file.'
    }
} finally {
    $reader.Dispose()
}

New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null
$output = (Get-Item -LiteralPath $OutputDirectory).FullName
$arguments = @("/O$output", "/DAscendVersion=$Version", "/DAscendExecutable=$binary")
if ($SmokeId) {
    $arguments += @("/DAscendAppId=Ascend-Smoke-$SmokeId", '/DAscendSmoke=1')
}
$arguments += Join-Path $PSScriptRoot 'Ascend.iss'
& $compiler @arguments
if ($LASTEXITCODE -ne 0) { throw "Inno Setup failed with exit code $LASTEXITCODE." }
$installer = Join-Path $output "Ascend-$Version-windows-x64-setup.exe"
if (-not (Test-Path -LiteralPath $installer -PathType Leaf)) { throw "Missing installer: $installer" }
