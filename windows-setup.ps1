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

Write-Host 'Windows setup finished.'
