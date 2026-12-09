# ==========================================
# MY PC - AUTOMATIC APP INSTALLER (Win 10/11)
# Run in a NORMAL (non-admin) PowerShell window so Spotify installs.
# Checks each app first and skips anything already installed.
# ==========================================

$ErrorActionPreference = "Continue"
$ProgressPreference = "SilentlyContinue"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

if (!(Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Host "WinGet is missing. Install 'App Installer' from the Microsoft Store first." -ForegroundColor Red
    Read-Host "Press Enter to exit"; return
}

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if ($isAdmin) {
    Write-Host "WARNING: running as admin. Spotify's installer will fail. Re-run in a normal window." -ForegroundColor Yellow
}

# ---------- app list: biggest install first ----------
# Sizes are the installed footprint measured on this PC (Dec 2026), not download size.
# Keep Spicetify after Spotify.
# Type: winget | store | github
$items = @(
    @{Name="Docker Desktop";       Type="winget"; ID="Docker.DockerDesktop"; Match="Docker Desktop*"}   # 3.3 GB
    @{Name="CapCut";               Type="winget"; ID="ByteDance.CapCut"; Match="CapCut*"}   # 2.8 GB
    @{Name="Steam";                Type="winget"; ID="Valve.Steam"; Match="Steam"}   # 1.8 GB
    @{Name="Bloxstrap";            Type="winget"; ID="pizzaboxer.Bloxstrap"; Match="Bloxstrap*"}   # 1.2 GB, downloads Roblox itself on first launch
    @{Name="Obsidian";             Type="winget"; ID="Obsidian.Obsidian"; Match="Obsidian*"}   # 1.1 GB
    @{Name="Razer Synapse";        Type="winget"; ID="RazerInc.RazerInstaller.Synapse4"; Match="Razer Synapse*"}   # 1.1 GB
    @{Name="Visual Studio Code";   Type="winget"; ID="Microsoft.VisualStudioCode"; Match="Microsoft Visual Studio Code*"}   # 1.0 GB
    @{Name="Kimi";                 Type="winget"; ID="MoonshotAI.Kimi"; Match="Kimi*"}   # 1.0 GB
    @{Name="OpenCode";             Type="winget"; ID="Anomaly.OpenCode.Desktop"; Match="OpenCode*"}   # 859 MB
    @{Name="Claude";               Type="winget"; ID="Anthropic.Claude"; Match="Claude*"}   # 764 MB
    @{Name="Thorium";              Type="winget"; ID="Alex313031.Thorium"; Match="Thorium*"}   # 758 MB
    @{Name="PowerToys";            Type="winget"; ID="Microsoft.PowerToys"; Match="PowerToys*"}   # 727 MB
    @{Name="Epic Games Launcher";  Type="winget"; ID="EpicGames.EpicGamesLauncher"; Match="Epic Games Launcher*"}   # 692 MB
    @{Name="calibre";              Type="winget"; ID="calibre.calibre"; Match="calibre*"}   # 669 MB
    @{Name="Spotify";              Type="winget"; ID="Spotify.Spotify"; Match="Spotify*"}   # 487 MB
    @{Name="OBS Studio";           Type="winget"; ID="OBSProject.OBSStudio"; Match="OBS Studio*"}   # 466 MB
    @{Name="Ubisoft Connect";      Type="winget"; ID="Ubisoft.Connect"; Match="Ubisoft Connect*"}   # 460 MB
    @{Name="Xbox App";             Type="store";  ID="9MV0B5HZVK9Z"; Appx="Microsoft.GamingApp"}   # 357 MB
    @{Name="Firefox";              Type="winget"; ID="Mozilla.Firefox"; Match="Mozilla Firefox*"}   # 356 MB
    @{Name="ChatGPT";              Type="store";  ID="9PLM9XGG6VKS"}   # 349 MB
    @{Name="Git";                  Type="winget"; ID="Git.Git"; Match="Git"}   # 342 MB
    @{Name="Xbox Gaming Services"; Type="store";  ID="9MWPM2CQNLHN"; Appx="Microsoft.GamingServices"}   # 241 MB
    @{Name="VLC";                  Type="winget"; ID="VideoLAN.VLC"; Match="VLC media player*"}   # 192 MB
    @{Name="Python 3.13";          Type="winget"; ID="Python.Python.3.13"; Match="Python 3.13*"}   # 168 MB
    @{Name="gravecord";            Type="github"; Repo="LoreanXavier/gravecord"; Release="nightly"; Asset="gravecord-setup.exe"; Args="--silent"; Match="*gravecord*"; Folders=@("$env:LOCALAPPDATA\Programs\gravecord")}   # 144 MB
    @{Name="Node.js";              Type="winget"; ID="OpenJS.NodeJS.LTS"; Match="Node.js*"}   # 111 MB
    @{Name="Modrinth";             Type="winget"; ID="Modrinth.ModrinthApp"; Match="Modrinth*"}   # 53 MB
    @{Name="GitHub CLI";           Type="winget"; ID="GitHub.cli"; Match="GitHub CLI*"}   # 40 MB
    @{Name="Xbox Game Bar";        Type="store";  ID="9NZKPSTSNW4P"; Appx="Microsoft.XboxGamingOverlay"}   # 34 MB
    @{Name="uv";                   Type="winget"; ID="astral-sh.uv"; Match="uv"}   # 32 MB
    @{Name="Parsec";               Type="winget"; ID="Parsec.Parsec"; Match="Parsec*"}   # 27 MB
    @{Name="Spicetify";            Type="winget"; ID="Spicetify.Spicetify"; Exe="$env:LOCALAPPDATA\spicetify\spicetify.exe"; Cmd="spicetify"}   # 25 MB
    @{Name="MultiAlt";             Type="github"; Repo="luanmacea/MultiAlt"; Asset="*.msi"; Match="*MultiAlt*"; Folders=@("$env:LOCALAPPDATA\MultiAlt","$env:LOCALAPPDATA\Programs\MultiAlt","$env:ProgramFiles\MultiAlt")}   # 19 MB
    @{Name="Rustup";               Type="winget"; ID="Rustlang.Rustup"; Match="Rustup*"}   # 15 MB before toolchains
    @{Name="7-Zip";                Type="winget"; ID="7zip.7zip"; Match="7-Zip*"}   # 5.6 MB
    @{Name="TranslucentTB";        Type="winget"; ID="CharlesMilette.TranslucentTB"; Match="TranslucentTB*"}   # 3.6 MB
    @{Name="OP Auto Clicker";      Type="store";  ID="9N621DM2LVHQ"}   # 1.3 MB
    @{Name="SharpKeys";            Type="winget"; ID="RandyRants.SharpKeys"; Match="SharpKeys*"}   # 0.1 MB
)

$success = @(); $already = @(); $failed = @(); $skipped = @(); $notes = @()
$alreadyCodes = @(-1978335135, -1978335189)   # winget: already installed / no upgrade available

# ---------- detection helpers ----------
function Test-WingetInstalled($id, $src) {
    winget list --id $id --exact --source $src --accept-source-agreements *> $null
    return ($LASTEXITCODE -eq 0)
}

function Test-UninstallEntry($pattern) {
    $keys = @(
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )
    $hit = Get-ItemProperty $keys -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like $pattern }
    return [bool]$hit
}

function Test-ItemInstalled($item) {
    switch ($item.Type) {
        "winget" {
            if (Test-WingetInstalled $item.ID "winget") { return $true }
            if ($item.Match -and (Test-UninstallEntry $item.Match)) { return $true }
            if ($item.Exe -and (Test-Path $item.Exe)) { return $true }
            if ($item.Cmd -and (Get-Command $item.Cmd -ErrorAction SilentlyContinue)) { return $true }
            return $false
        }
        "store" {
            if (Test-WingetInstalled $item.ID "msstore") { return $true }
            if ($item.Appx -and (Get-AppxPackage -Name $item.Appx -ErrorAction SilentlyContinue)) { return $true }
            return $false
        }
        "github" {
            if (Test-UninstallEntry $item.Match) { return $true }
            foreach ($f in $item.Folders) { if (Test-Path $f) { return $true } }
            return $false
        }
    }
}

# ---------- install helpers ----------
function Install-Winget($item) {
    $src = if ($item.Type -eq "store") { "msstore" } else { "winget" }

    winget show --id $item.ID --exact --source $src --accept-source-agreements *> $null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "  NOT FOUND: $($item.Name) ($($item.ID))" -ForegroundColor Magenta
        $script:skipped += "$($item.Name) ($($item.ID))"; return
    }

    winget install --id $item.ID --exact --source $src --silent `
        --accept-package-agreements --accept-source-agreements --disable-interactivity

    if ($LASTEXITCODE -eq 0) { Write-Host "  SUCCESS: $($item.Name)" -ForegroundColor Green; $script:success += $item.Name }
    elseif ($alreadyCodes -contains $LASTEXITCODE) { Write-Host "  ALREADY INSTALLED: $($item.Name)" -ForegroundColor DarkGreen; $script:already += $item.Name }
    else { Write-Host "  FAILED: $($item.Name) (code $LASTEXITCODE)" -ForegroundColor Red; $script:failed += $item.Name }
}

function Install-GitHub($item) {
    try {
        $rel = Invoke-RestMethod "https://api.github.com/repos/$($item.Repo)/releases/$(if ($item.Release) { "tags/$($item.Release)" } else { "latest" })" -Headers @{ "User-Agent" = "pc-installer" }
        $asset = $rel.assets | Where-Object { $_.name -like $item.Asset } | Select-Object -First 1
        if (-not $asset) { throw "No asset matching $($item.Asset) in $($rel.tag_name)" }

        # Only ever download from the project's own GitHub release
        if ($asset.browser_download_url -notlike "https://github.com/$($item.Repo)/releases/download/*") { throw "Unexpected download URL" }

        $file = Join-Path $env:TEMP $asset.name
        Write-Host "  Downloading $($asset.name) ($($rel.tag_name))..."
        Invoke-WebRequest $asset.browser_download_url -OutFile $file -UseBasicParsing

        if ($asset.digest -and $asset.digest -like "sha256:*") {
            $expected = $asset.digest.Substring(7)
            $actual = (Get-FileHash $file -Algorithm SHA256).Hash
            if ($actual -ne $expected) { Remove-Item $file -Force; throw "Hash mismatch, file deleted" }
            Write-Host "  Hash verified" -ForegroundColor DarkGreen
        } else {
            Write-Host "  No published hash for this asset, skipping hash check" -ForegroundColor DarkYellow
        }

        if ($file -like "*.msi") { $p = Start-Process msiexec.exe -ArgumentList "/i `"$file`" /qn" -Wait -PassThru }
        else { $p = Start-Process $file -ArgumentList $item.Args -Wait -PassThru }

        if ($p.ExitCode -eq 0) { Write-Host "  SUCCESS: $($item.Name) $($rel.tag_name)" -ForegroundColor Green; $script:success += "$($item.Name) $($rel.tag_name)" }
        else { throw "Installer exit code $($p.ExitCode)" }
    }
    catch {
        Write-Host "  FAILED: $($item.Name) - $_" -ForegroundColor Red
        $script:failed += $item.Name
    }
}

# ---------- Thorium helpers ----------
function Get-ThoriumPath {
    $candidates = @(
        "$env:LOCALAPPDATA\Thorium\Application\thorium.exe",
        "$env:ProgramFiles\Thorium\Application\thorium.exe",
        "${env:ProgramFiles(x86)}\Thorium\Application\thorium.exe"
    )
    foreach ($c in $candidates) { if (Test-Path $c) { return $c } }
    return $null
}

function Open-InThorium($url) {
    $exe = Get-ThoriumPath
    if ($exe) { Start-Process $exe -ArgumentList $url }
    else { Start-Process $url }
}

# ---------- Spicetify / Bloxstrap helpers ----------
function Invoke-SpicetifySetup {
    # Refresh PATH so a fresh spicetify install is found in this session
    $env:Path = [Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [Environment]::GetEnvironmentVariable("Path","User")
    $sp = (Get-Command spicetify -ErrorAction SilentlyContinue).Source
    if (-not $sp -and (Test-Path "$env:LOCALAPPDATA\spicetify\spicetify.exe")) { $sp = "$env:LOCALAPPDATA\spicetify\spicetify.exe" }
    if (-not $sp) { $script:notes += "Spicetify: couldn't find the spicetify command. Open a new PowerShell and run: spicetify backup apply"; return }

    $spotify = "$env:APPDATA\Spotify\Spotify.exe"
    $prefs   = "$env:APPDATA\Spotify\prefs"
    if (-not (Test-Path $spotify)) { $script:notes += "Spicetify: Spotify.exe not found, open Spotify once then run: spicetify backup apply"; return }

    Write-Host "  Opening Spotify so Spicetify can set up..." -ForegroundColor Yellow
    Start-Process $spotify
    $waited = 0
    while (-not (Test-Path $prefs) -and $waited -lt 60) { Start-Sleep -Seconds 2; $waited += 2 }
    Start-Sleep -Seconds 5
    Get-Process Spotify -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 2

    Write-Host "  Running spicetify backup apply..."
    & $sp backup apply
    if ($LASTEXITCODE -eq 0) { Write-Host "  SUCCESS: Spicetify applied" -ForegroundColor Green; $script:success += "Spicetify applied to Spotify" }
    else { Write-Host "  Spicetify apply failed (code $LASTEXITCODE)" -ForegroundColor Red; $script:failed += "Spicetify apply"; $script:notes += "Spicetify: 'backup apply' failed. Open Spotify, log in once, then run: spicetify backup apply" }
}

# ---------- main loop ----------
$total = $items.Count; $count = 0
foreach ($item in $items) {
    $count++
    Write-Progress -Activity "Installing apps" -Status "$($item.Name) ($count/$total)" -PercentComplete (($count / $total) * 100)
    Write-Host "`n[$count/$total] $($item.Name)" -ForegroundColor Yellow
    Write-Host "  Checking if already installed..."

    $justInstalled = $false
    if (Test-ItemInstalled $item) {
        Write-Host "  ALREADY INSTALLED: $($item.Name)" -ForegroundColor DarkGreen
        $already += $item.Name
    }
    else {
        Write-Host "  Not found, installing..."
        $justInstalled = $true
        if ($item.Type -eq "github") { Install-GitHub $item } else { Install-Winget $item }
    }

    # Spicetify wasn't there: open Spotify once, then run backup apply
    if ($item.Name -eq "Spicetify" -and $justInstalled) { Invoke-SpicetifySetup }
}
Write-Progress -Activity "Installing apps" -Completed

# ---------- FINAL STEP: CPU-based driver tool ----------
Write-Host "`n[FINAL STEP] Checking CPU for driver software..." -ForegroundColor Yellow
$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
Write-Host "  CPU: $($cpu.Name) ($($cpu.Manufacturer))"

if ($cpu.Manufacturer -like "*Intel*") {
    $drv = @{Name="Intel Driver & Support Assistant"; Type="winget"; ID="Intel.IntelDriverAndSupportAssistant"; Match="Intel*Driver*Support Assistant*"}
    Write-Host "  Intel CPU detected. Checking if $($drv.Name) is installed..."
    if (Test-ItemInstalled $drv) {
        Write-Host "  ALREADY INSTALLED: $($drv.Name)" -ForegroundColor DarkGreen
        $already += $drv.Name
    } else {
        Write-Host "  Not found, installing..."
        Install-Winget $drv
    }
}
elseif ($cpu.Manufacturer -like "*AMD*") {
    Write-Host "  AMD CPU detected."
    $gpus = (Get-CimInstance Win32_VideoController).Name -join ", "
    Write-Host "  Graphics: $gpus"
    if (Test-UninstallEntry "AMD Software*") {
        Write-Host "  ALREADY INSTALLED: AMD Software: Adrenalin Edition" -ForegroundColor DarkGreen
        $already += "AMD Software: Adrenalin Edition"
    } else {
        # AMD has no winget package and blocks direct download links, so open their official page
        Write-Host "  AMD doesn't allow scripted downloads. Opening AMD's official drivers page..." -ForegroundColor Yellow
        Open-InThorium "https://www.amd.com/en/support/download/drivers.html"
        $notes += "AMD Software: Adrenalin Edition - AMD's drivers page was opened in Thorium (or your default browser). Use the auto-detect option or pick your Radeon graphics (covers integrated Radeon on Ryzen laptops too)."
    }
}
else {
    Write-Host "  Unknown CPU vendor, skipping driver software." -ForegroundColor DarkYellow
}

# ---------- report ----------
Write-Host "`n==== REPORT ====" -ForegroundColor Cyan
Write-Host "`nNewly installed:" -ForegroundColor Green;   $success | ForEach-Object { Write-Host " + $_" }
Write-Host "`nAlready installed:" -ForegroundColor DarkGreen; $already | ForEach-Object { Write-Host " = $_" }
Write-Host "`nFailed:" -ForegroundColor Red;              $failed  | ForEach-Object { Write-Host " - $_" }
Write-Host "`nID not found (check with 'winget search'):" -ForegroundColor Magenta; $skipped | ForEach-Object { Write-Host " ? $_" }

Write-Host "`nManual steps:" -ForegroundColor Yellow
$notes | ForEach-Object { Write-Host " * $_" }
# ---------- launch Bloxstrap (it downloads Roblox on first run) ----------
$blox = "$env:LOCALAPPDATA\Bloxstrap\Bloxstrap.exe"
if (Test-Path $blox) {
    Write-Host "`nLaunching Bloxstrap..." -ForegroundColor Cyan
    Start-Process $blox
} else {
    Write-Host "`nCouldn't find Bloxstrap at $blox, open it from the Start menu." -ForegroundColor DarkYellow
}

if ($failed.Count -gt 0 -or $skipped.Count -gt 0) {
    Read-Host "`nSomething needs a look (see above). Press Enter to close"
} else {
    Write-Host "`nAll done. Closing in 10 seconds..." -ForegroundColor Cyan
    Start-Sleep -Seconds 10
}
exit
