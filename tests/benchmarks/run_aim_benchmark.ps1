param(
    [Parameter(Mandatory)]
    [string] $Godot,
    [ValidateRange(2, 10)]
    [int] $Runs = 3,
    [string] $OutputDirectory = 'build'
)

$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
$godotExe = (Resolve-Path -LiteralPath $Godot).Path
$parent = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)
$folder = Join-Path $parent ('aim-benchmark-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $folder -Force | Out-Null
New-Item -ItemType File -Path (Join-Path $folder '.gdignore') | Out-Null
$checkout = Join-Path $folder 'checkout'
$utf8 = [Text.UTF8Encoding]::new($false)
$revision = git -C $repo rev-parse HEAD
if ($LASTEXITCODE -ne 0) { throw 'Could not identify the benchmark source commit.' }
git -C $repo worktree add --detach $checkout $revision
if ($LASTEXITCODE -ne 0) { throw 'Could not create a benchmark checkout.' }

$previousAppData = $env:APPDATA
try {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'aim_benchmark.gd') -Destination (Join-Path $checkout '_benchmark.gd')
    [IO.File]::WriteAllText((Join-Path $checkout '_benchmark.tscn'), @'
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://_benchmark.gd" id="1"]

[node name="AimBenchmark" type="Node"]
script = ExtResource("1")
'@, $utf8)
    $config = Join-Path $checkout 'project.godot'
    $source = [IO.File]::ReadAllText($config)
    $replacement = $source.Replace('run/main_scene="res://app/main.tscn"', 'run/main_scene="res://_benchmark.tscn"')
    if ($replacement -eq $source) { throw 'The production main scene could not be found.' }
    [IO.File]::WriteAllText($config, $replacement, $utf8)
    $env:APPDATA = Join-Path $folder 'app-data'
    New-Item -ItemType Directory -Path $env:APPDATA | Out-Null

    & $godotExe --headless --editor --path $checkout --import
    if ($LASTEXITCODE -ne 0) { throw 'Benchmark import failed.' }
    $executable = Join-Path $folder 'Ascend-Benchmark.exe'
    & $godotExe --headless --path $checkout --export-release 'Windows Desktop' $executable
    if ($LASTEXITCODE -ne 0) { throw 'Benchmark export failed.' }

    $trials = [Collections.Generic.List[object]]::new()
    foreach ($scenario in 'menu', 'arena', 'restarts') {
        foreach ($index in 1..$Runs) {
            $trial = Join-Path $folder "$scenario-$index"
            New-Item -ItemType Directory -Path $trial | Out-Null
            $log = Join-Path $trial 'godot.log'
            $arguments = @('--position', '-30000,-30000', '--resolution', '1920x1080',
                '--log-file', ('"{0}"' -f $log), '--', $scenario, ('"{0}"' -f $trial))
            $ready = Join-Path $trial 'ready'
            $sample = Join-Path $trial 'sample'
            $done = Join-Path $trial 'restarts_done'
            $stopwatch = [Diagnostics.Stopwatch]::StartNew()
            $process = Start-Process -FilePath $executable -ArgumentList $arguments -WorkingDirectory $folder -PassThru -WindowStyle Hidden
            $readyMs = $null
            $sampleAt = $null
            $initial = [Collections.Generic.List[double]]::new()
            $steady = [Collections.Generic.List[double]]::new()
            $after = [Collections.Generic.List[double]]::new()
            $peak = 0.0
            try {
                while (-not $process.HasExited -and $stopwatch.Elapsed.TotalSeconds -lt 25) {
                    $process.Refresh()
                    $elapsed = $stopwatch.Elapsed.TotalMilliseconds
                    if ($null -eq $readyMs -and (Test-Path -LiteralPath $ready)) { $readyMs = $elapsed }
                    $workingSet = $process.WorkingSet64 / 1MB
                    $peak = [Math]::Max($peak, $process.PeakWorkingSet64 / 1MB)
                    if (Test-Path -LiteralPath $sample) {
                        if ($null -eq $sampleAt) { $sampleAt = $elapsed }
                        $steady.Add($workingSet)
                        if ($elapsed - $sampleAt -lt 350) { $initial.Add($workingSet) }
                        if (Test-Path -LiteralPath $done) { $after.Add($workingSet) }
                    }
                    Start-Sleep -Milliseconds 25
                }
                if (-not $process.HasExited) { throw "Benchmark timeout in $scenario run $index." }
                if ($process.ExitCode -ne 0 -or $null -eq $readyMs -or $steady.Count -eq 0) {
                    if (Test-Path -LiteralPath $log) { Get-Content -LiteralPath $log }
                    throw "Incomplete benchmark in $scenario run $index."
                }
                $result = Get-Content -Raw -LiteralPath (Join-Path $trial 'result.json') | ConvertFrom-Json
                if ($result.renderer -ne 'gl_compatibility' -or $result.vsync_mode -ne 0 -or $result.resolution[0] -ne 1920 -or $result.resolution[1] -ne 1080) {
                    throw "Unexpected video configuration in $scenario run $index."
                }
                $deltaMiB = $null
                if ($scenario -eq 'restarts') {
                    if ($initial.Count -eq 0 -or $after.Count -eq 0) { throw 'Missing restart memory samples.' }
                    $deltaMiB = ($after | Measure-Object -Average).Average - ($initial | Measure-Object -Average).Average
                }
                $trials.Add([pscustomobject]@{
                    scenario = $scenario
                    run = $index
                    fps = [Math]::Round($result.fps, 2)
                    frame_p95_ms = [Math]::Round($result.frame_p95_ms, 3)
                    startup_ms = [Math]::Round($readyMs)
                    working_set_mean_mib = [Math]::Round(($steady | Measure-Object -Average).Average, 2)
                    working_set_peak_mib = [Math]::Round($peak, 2)
                    restart_delta_mib = if ($null -eq $deltaMiB) { $null } else { [Math]::Round($deltaMiB, 2) }
                    shot_p95_ms = if ($null -eq $result.shot_p95_ms) { $null } else { [Math]::Round($result.shot_p95_ms, 3) }
                    shot_samples = $result.shot_samples
                    restarts = $result.restarts
                    physics_hz = $result.physics_hz
                })
                Write-Host "Completed $scenario run $index/$Runs."
            } finally {
                if (-not $process.HasExited) { Stop-Process -Id $process.Id }
                $process.Dispose()
            }
        }
    }
    $report = @{
        revision = $revision
        renderer = 'gl_compatibility'
        resolution = '1920x1080'
        cpu = (Get-CimInstance Win32_Processor | Select-Object -ExpandProperty Name)
        gpu = @(Get-CimInstance Win32_VideoController | Select-Object Name, DriverVersion)
        system = (Get-CimInstance Win32_OperatingSystem | Select-Object Caption, BuildNumber, TotalVisibleMemorySize)
        trials = $trials.ToArray()
    }
    $reportPath = Join-Path $folder 'report.json'
    [IO.File]::WriteAllText($reportPath, ($report | ConvertTo-Json -Depth 6), $utf8)
    Write-Output $reportPath
} finally {
    $env:APPDATA = $previousAppData
}
