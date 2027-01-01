# Windows setup. Normally started by install.ps1, but can be re-run on its own.
# Keep this file ASCII only; Windows PowerShell 5.1 misreads UTF-8 without BOM.

$ErrorActionPreference = 'Stop'

$configDir = Join-Path $PSScriptRoot 'config'

# Install ssh config as a separate file and include it from ~/.ssh/config,
# so that machine specific settings in ~/.ssh/config are kept.
Write-Host 'Copying ssh config...'
$sshDir = Join-Path $HOME '.ssh'
$sshConfig = Join-Path $sshDir 'config'
$sshIncludeDir = Join-Path $sshDir 'config.d'

New-Item -ItemType Directory -Path $sshIncludeDir -Force | Out-Null
Copy-Item (Join-Path $configDir 'windows/ssh_config') (Join-Path $sshIncludeDir 'init.conf') -Force

$current = if (Test-Path $sshConfig) { Get-Content $sshConfig -Raw } else { '' }
if ($current -notmatch '(?m)^\s*Include\s+config\.d/init\.conf\s*$') {
    # ssh uses the first value it finds, so append to let existing settings win.
    # "Match all" keeps the Include out of a preceding Host block.
    $separator = if ($current) { "`n`n" } else { '' }
    [IO.File]::AppendAllText($sshConfig, "${separator}Match all`n    Include config.d/init.conf`n")
}

# Install packages, or upgrade them if they are already installed
$packages = @(
    'Microsoft.VisualStudioCode'
    '7zip.7zip'
    'AgileBits.1Password'
    'Google.Chrome'
    'WinSCP.WinSCP'
    'WinMerge.WinMerge'
    'SlackTechnologies.Slack'
    'OpenClaw.OpenClawCompanion'
)
# winget returns these when the latest version is already installed
$upToDateCodes = @(
    -1978335189 # 0x8A15002B: no applicable update found
    -1978335135 # 0x8A150061: package already installed
)
# winget returns these when the install succeeded but needs a restart
$rebootCodes = @(
    -1978334967 # 0x8A150109: restart required to finish
    -1978334965 # 0x8A15010B: restart initiated by the installer
)

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Host 'Registering winget...'
    Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe
}

$failed = @()
$rebootNeeded = $false
foreach ($package in $packages) {
    Write-Host "Installing $package..."
    winget install --id $package -e --source winget --silent --accept-source-agreements --accept-package-agreements
    if ($LASTEXITCODE -in $rebootCodes) {
        $rebootNeeded = $true
    } elseif ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -notin $upToDateCodes) {
        $failed += "$package (winget exit code: $LASTEXITCODE)"
    }
}

# Install Office (Microsoft 365 Apps for business, 64-bit). It updates itself once installed.
$officeProduct = 'O365BusinessRetail'
$officeLanguage = 'ja-jp'
# 64-bit products that can stay next to it
$officeCompatible = '^(Visio|Project|OneNote|AccessRuntime)'

# Read the 64-bit registry even from 32-bit PowerShell
function Open-Registry64($path) {
    [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64').OpenSubKey($path)
}
function Get-OfficeInstall {
    $products = @()
    $platform = ''
    $config = Open-Registry64 'SOFTWARE\Microsoft\Office\ClickToRun\Configuration'
    if ($config) {
        $products = @("$($config.GetValue('ProductReleaseIds'))" -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        $platform = "$($config.GetValue('Platform'))"
    }
    # Office registers one uninstall entry for each product and language
    $language = Open-Registry64 "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$officeProduct - $officeLanguage"
    $hasProduct = $products -contains $officeProduct -and $platform -eq 'x64'
    [pscustomobject]@{
        Products   = $products
        Platform   = $platform
        HasProduct = $hasProduct
        Complete   = $hasProduct -and [bool]$language
    }
}

$office = Get-OfficeInstall
$conflicts = @($office.Products | Where-Object { $office.Platform -ne 'x64' -or $_ -notmatch $officeCompatible })
if ($office.Complete) {
    Write-Host 'Office is already installed.'
} elseif ($conflicts -and -not $office.HasProduct) {
    # Do not touch an Office of another edition or architecture
    $failed += "Office (found $($conflicts -join ', ') ($($office.Platform)); uninstall it and run this again)"
} else {
    if ($office.HasProduct) {
        Write-Host "Adding $officeLanguage to Office... (large download, no progress is shown)"
    } else {
        Write-Host 'Installing Office... (large download, no progress is shown)'
    }
    # PowerShell older than 7.3 does not escape quotes passed to native commands
    $quote = if ($PSVersionTable.PSVersion -ge [version]'7.3') { '"' } else { '\"' }
    $officeXml = Join-Path $configDir 'windows\office.xml'
    # --force: winget would otherwise skip an Office that is already up to date
    winget install --id Microsoft.Office -e --source winget --force --accept-source-agreements --accept-package-agreements --override "/configure $quote$officeXml$quote"
    $code = $LASTEXITCODE
    if ($code -in $rebootCodes) { $rebootNeeded = $true }
    # Check the result itself, because the installer can fail without an error code
    if (-not (Get-OfficeInstall).Complete) { $failed += "Office (winget exit code: $code)" }
}

# Install Ubuntu on WSL2, next to any existing distribution
$wslDistro = 'Ubuntu-26.04'
# Returns nothing if the distribution is not registered
function Get-WslDistro($name) {
    Get-ChildItem 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss' -ErrorAction SilentlyContinue |
        Where-Object { $_.GetValue('DistributionName') -eq $name } |
        ForEach-Object {
            [pscustomobject]@{
                Installed = $_.GetValue('State') -eq 1 # 3: installing, or interrupted while installing
                Wsl2      = [bool]($_.GetValue('Flags') -band 8)
            }
        }
}
# 32-bit PowerShell sees wsl.exe only through Sysnative
$wsl = @("$env:SystemRoot\Sysnative\wsl.exe", 'wsl.exe') |
    Where-Object { Get-Command $_ -ErrorAction SilentlyContinue } | Select-Object -First 1
$wslHint = ''
$distro = Get-WslDistro $wslDistro
if ($distro -and -not $distro.Installed) {
    $failed += "$wslDistro (not completely installed; unless it is being installed right now, run 'wsl --unregister $wslDistro' and run this again)"
} elseif ($distro) {
    Write-Host "$wslDistro is already installed."
    if (-not $distro.Wsl2) { $wslHint = "$wslDistro runs on WSL1. To use WSL2, run 'wsl --set-version $wslDistro 2'." }
} elseif (-not $wsl) {
    $failed += "$wslDistro (wsl.exe not found; update Windows and run this again)"
} else {
    Write-Host "Installing $wslDistro..."
    & $wsl --install -d $wslDistro --no-launch
    $code = $LASTEXITCODE
    $distro = Get-WslDistro $wslDistro
    if ($distro -and $distro.Installed) {
        $wslHint = "Run 'wsl -d $wslDistro' to create the Linux user, then run install.sh in it (see README.md)."
        if (-not $distro.Wsl2) {
            # The default version of this PC is WSL1
            & $wsl --set-version $wslDistro 2
            $code = $LASTEXITCODE
            if (-not (Get-WslDistro $wslDistro).Wsl2) { $failed += "$wslDistro (could not convert it to WSL2, wsl exit code: $code)" }
        }
    } elseif ($code -in 0, 3010) {
        # If WSL itself was just enabled, wsl.exe succeeds without installing the distribution
        $rebootNeeded = $true
        $wslHint = "$wslDistro is not installed yet. Run this setup again after restarting Windows."
    } else {
        # Do not update WSL here, because that stops the running distributions
        $failed += "$wslDistro (wsl exit code: $code; if WSL is old, run 'wsl --update' and run this again)"
    }
}

if ($rebootNeeded) { Write-Host 'Restart Windows to finish the installation.' }
if ($wslHint) { Write-Host $wslHint }
if ($failed) { throw "Failed to install: $($failed -join ', ')" }

Write-Host 'Windows setup finished.'
