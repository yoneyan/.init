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
    'WinSCP.WinSCP'
)
# winget returns these when the latest version is already installed
$upToDateCodes = @(
    -1978335189 # 0x8A15002B: no applicable update found
    -1978335135 # 0x8A150061: package already installed
)

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Host 'Registering winget...'
    Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe
}

$failed = @()
foreach ($package in $packages) {
    Write-Host "Installing $package..."
    winget install --id $package -e --source winget --silent --accept-source-agreements --accept-package-agreements
    if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -notin $upToDateCodes) {
        $failed += "$package (winget exit code: $LASTEXITCODE)"
    }
}

# Install Office (Microsoft 365 Apps for business, 64-bit). It updates itself once installed.
function Get-OfficeInstall {
    $c2r = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration' -ErrorAction SilentlyContinue
    if ($c2r -and $c2r.ProductReleaseIds) { "$($c2r.ProductReleaseIds) ($($c2r.Platform))" }
}
$officeWanted = 'O365BusinessRetail.*\(x64\)'
$office = "$(Get-OfficeInstall)"
if ($office -match $officeWanted) {
    Write-Host 'Office is already installed.'
} elseif ($office) {
    # Do not touch an Office of another edition or architecture
    $failed += "Office (found $office; uninstall it and run this again)"
} else {
    Write-Host 'Installing Office... (large download, no progress is shown)'
    # PowerShell older than 7.3 does not escape quotes passed to native commands
    $quote = if ($PSVersionTable.PSVersion -ge [version]'7.3') { '"' } else { '\"' }
    $officeXml = Join-Path $configDir 'windows\office.xml'
    winget install --id Microsoft.Office -e --source winget --accept-source-agreements --accept-package-agreements --override "/configure $quote$officeXml$quote"
    $code = $LASTEXITCODE
    # Check the result itself, because the installer can fail without an error code
    if ("$(Get-OfficeInstall)" -notmatch $officeWanted) { $failed += "Office (winget exit code: $code)" }
}

if ($failed) { throw "Failed to install: $($failed -join ', ')" }

Write-Host 'Windows setup finished.'
