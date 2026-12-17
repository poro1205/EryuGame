# Run the same Win64 release that is distributed to players. No editor needed.
param([string]$OutDir = (Join-Path $env:TEMP ('wisteria-' + [guid]::NewGuid())))
$ErrorActionPreference = 'Stop'
$Project = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$ZipFile = Join-Path $Project 'downloads/Wisteria-Godot6-Win64.zip'
$hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $ZipFile).Hash.ToLowerInvariant()
$checksums = Get-Content (Join-Path $Project 'downloads/SHA256SUMS.txt')
if ($checksums -notcontains "$hash  downloads/Wisteria-Godot6-Win64.zip") {throw 'Win64 archive hash mismatch'}
$Logs = Join-Path $OutDir 'logs'
New-Item -ItemType Directory -Path $Logs | Out-Null
Expand-Archive -LiteralPath $ZipFile -DestinationPath $OutDir
$Player = Join-Path $OutDir 'Wisteria/Wisteria.exe'
Write-Output "Win64 SHA256 $hash"
Write-Output ([System.Environment]::OSVersion.VersionString)
function Invoke-WisteriaTest {
    param([string]$Name,[string]$Options,[string]$Mode,[string]$Expect)
    $LogFile = Join-Path $Logs "$Name.txt"
    $Clock = if ($Mode -eq 'performance') { '' } else { '--fixed-fps 60' }
    $Arguments = "--audio-driver Dummy --disable-vsync $Clock --log-file `"$LogFile`" $Options -- $Mode"
    $Process = Start-Process -FilePath $Player -ArgumentList $Arguments -WorkingDirectory (Split-Path $Player) -PassThru
    if (!$Process.WaitForExit(150000)) {
        $Process.Kill()
        throw "Timeout in $Name"
    }
    if (!(Test-Path $LogFile)) {throw "No log in $Name"}
    $Text = Get-Content -Raw $LogFile
    Write-Host $Text
    if ($env:GITHUB_ACTIONS) {
        $Summary = ($Text -split '\r?\n' | Where-Object { $_ -match '^(PROBE|PERFORMANCE|PLAYER|CAPTURE|Shot )' }) -join ' / '
        Write-Host "::notice title=${Name}::$Summary"
    }
    if ($Process.ExitCode -ne 0 -or !$Text.Contains($Expect) -or $Text.Contains('SCRIPT ERROR')) {
        throw "Failed $Name, code $($Process.ExitCode)"
    }
}
Invoke-WisteriaTest 'controls' '--headless' 'controls' 'PLAYER 24 checks, 0 failures'
Invoke-WisteriaTest 'combat' '--headless' 'combat' 'CAPTURE PASS, 432 frames'
# On a Windows hosted runner a hardware graphics device is not guaranteed.
# Chromium ships its own software Vulkan driver. Keep any override process-local.
$oldDriver = $env:VK_DRIVER_FILES
try {
    $icd = Join-Path $env:ProgramFiles 'Google/Chrome/Application/*/vk_swiftshader_icd.json'
    $driver = Get-Item -Path $icd -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($env:GITHUB_ACTIONS -and $driver) {
        $env:VK_DRIVER_FILES = $driver.FullName
        Write-Host 'Using software Vulkan from the hosted Windows image'
    }
    Invoke-WisteriaTest 'window' '--resolution 1280x720 --rendering-driver vulkan' 'controls' 'PLAYER 26 checks, 0 failures'
    Add-Type -AssemblyName System.Drawing
    foreach ($capture in @('Field.png','Route.png')) {
        $path = Join-Path $env:APPDATA "Godot/app_userdata/Wisteria Fantasy ARPG/$capture"
        Copy-Item -LiteralPath $path -Destination $Logs
        $img = [System.Drawing.Bitmap]::new($path)
        try {
            $palette = [System.Collections.Generic.HashSet[int]]::new()
            for ($x=0; $x -lt $img.Width; $x+=13) {
                for ($y=0; $y -lt $img.Height; $y+=13) {
                    [void]$palette.Add($img.GetPixel($x,$y).ToArgb())
                }
            }
            if ($palette.Count -lt 256) {throw "Blank frame in $capture"}
            $result = "$capture $($img.Width)x$($img.Height), $($palette.Count) sampled colors"
            Write-Output $result
            if ($env:GITHUB_ACTIONS) {Write-Host "::notice title=Framebuffer::$result"}
        } finally { $img.Dispose() }
    }
    Invoke-WisteriaTest 'realtime' '--resolution 1600x900 --rendering-driver vulkan' 'performance' 'PERFORMANCE '
} finally {
    $env:VK_DRIVER_FILES = $oldDriver
}
Write-Output "Logs $Logs"
