param(
    [string]$Editor = "$env:ProgramFiles\Unity\Hub\Editor\6000.0.62f1\Editor\Unity.exe",
    [switch]$BuildOnly
)
$ErrorActionPreference = "Stop"
$project = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$work = Join-Path $project ("Builds\Checks-" + (Get-Date -Format "yyyyMMdd-HHmmss-fff"))
New-Item -Path $work -ItemType Directory | Out-Null
function Invoke-HollowProcess([string]$Binary,[string]$Arguments,[int]$Timeout) {
    $process = Start-Process -FilePath $Binary -ArgumentList $Arguments -Wait:$false -PassThru
    if (!$process.WaitForExit($Timeout*1000)) {throw "Timed out waiting for PID $($process.Id). See $work"}
    if ($process.ExitCode -ne 0) {throw "Process exited $($process.ExitCode). See $work"}
}
if (!(Test-Path -LiteralPath $Editor)) {throw "Unity 6 editor not found. Use -Editor to select Unity.exe."}
$exe = Join-Path $project "Builds\Windows\Wisteria.exe"
$log = Join-Path $work "build.log"
Invoke-HollowProcess $Editor "-batchmode -quit -projectPath `"$project`" -buildTarget Win64 -executeMethod Wisteria.Editor.MakeDemo.Windows -logFile `"$log`"" 1800
if (!(Test-Path $exe)) {throw "Player missing. See $log"}
Compress-Archive -Path (Join-Path $project "Builds\Windows") -DestinationPath (Join-Path $work "Wisteria-Win64.zip")
if ($BuildOnly) {Write-Output $work; return}
$options = "-screen-fullscreen 0 -screen-width 1600 -screen-height 900 -hollowCheck `"$work`""
Invoke-HollowProcess $exe "$options -timings -logFile `"$work\timing.log`"" 180
if (!(Test-Path "$work\timing.txt")) {throw "No timing report"}
Invoke-HollowProcess $exe "$options -logFile `"$work\capture.log`"" 900
if (!(Test-Path "$work\complete.txt")) {throw "Capture incomplete"}
foreach($shot in @('Cut','Arc','Flame')) {
    $folder = Join-Path $work $shot
    if (@(Get-ChildItem -File -Path $folder -Filter '*.png').Count -ne 144) {throw "Incomplete shot $shot"}
    if (Get-Command ffmpeg -ErrorAction SilentlyContinue) {
        & ffmpeg -loglevel error -framerate 60 -i "$folder\%04d.png" -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart "$work\$shot.mp4"
        if ($LASTEXITCODE -ne 0) {throw "Encoding failed for $shot"}
    }
}
Get-Content "$work\timing.txt"
Write-Output $work
