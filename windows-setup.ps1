# Windows setup. Normally started by install.ps1, but can be re-run on its own.
# Keep this file ASCII only; Windows PowerShell 5.1 misreads UTF-8 without BOM.

$ErrorActionPreference = 'Stop'

$configDir = Join-Path $PSScriptRoot 'config'

# Copy ssh config (keep a backup if the existing one differs)
Write-Host 'Copying ssh config...'
$sshDir = Join-Path $HOME '.ssh'
$sshSource = Join-Path $configDir 'windows/ssh_config'
$sshConfig = Join-Path $sshDir 'config'

New-Item -ItemType Directory -Path $sshDir -Force | Out-Null
if ((Test-Path $sshConfig) -and (Get-FileHash $sshConfig).Hash -ne (Get-FileHash $sshSource).Hash) {
    $backup = "$sshConfig.$(Get-Date -Format 'yyyyMMddHHmmss').bak"
    Copy-Item $sshConfig $backup
    Write-Host "Existing config was backed up to $backup"
}
Copy-Item $sshSource $sshConfig -Force

Write-Host 'Windows setup finished.'
