# Bootstrap for Windows. Run from PowerShell:
#   irm https://raw.githubusercontent.com/yoneyan/.init/master/install.ps1 | iex
#
# Installs git, clones (or updates) this repo to ~/.init and runs windows-setup.ps1.
# Set $env:INIT_REPO_URL beforehand to clone from another remote.
#
# Notes:
# - Runs through iex: do not use "exit" (it would close the user's shell).
# - Keep this file ASCII only; Windows PowerShell 5.1 misreads UTF-8 without BOM.

& {
    $ErrorActionPreference = 'Stop'

    $repoUrl = if ($env:INIT_REPO_URL) { $env:INIT_REPO_URL } else { 'https://github.com/yoneyan/.init.git' }
    $initDir = Join-Path $HOME '.init'

    # Installers update PATH in the registry only, so an open shell has to reload it
    function Update-SessionPath {
        $env:Path = @(
            $env:Path
            [Environment]::GetEnvironmentVariable('Path', 'Machine')
            [Environment]::GetEnvironmentVariable('Path', 'User')
        ) -join ';'
    }

    # git reports progress on stderr, which PowerShell ISE turns into errors.
    # Do not stop on those; callers check $LASTEXITCODE instead.
    function Invoke-Git {
        $ErrorActionPreference = 'Continue'
        & git @args
    }

    # Install git
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Update-SessionPath }
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
            Write-Host 'Registering winget...'
            Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe
        }

        Write-Host 'Installing git...'
        winget install --id Git.Git -e --source winget --silent --accept-source-agreements --accept-package-agreements
        # -1978334967 (0x8A150109): installed, but a restart is required to finish
        if ($LASTEXITCODE -notin 0, -1978334967) { throw "Failed to install git (winget exit code: $LASTEXITCODE)" }

        Update-SessionPath
        if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
            throw 'git was installed but is not in PATH. Open a new PowerShell and run this again.'
        }
    }

    # Clone or update the repo
    if (Test-Path $initDir) {
        $origin = Invoke-Git -C $initDir config --get remote.origin.url
        if ($origin -ne $repoUrl) {
            throw "$initDir already exists but its origin is '$origin' (expected '$repoUrl'). Move it away, or run: git -C `"$initDir`" remote set-url origin $repoUrl"
        }
        Write-Host "Updating $initDir..."
        Invoke-Git -C $initDir pull --ff-only
        if ($LASTEXITCODE -ne 0) { throw "Failed to update $initDir" }
    } else {
        Write-Host "Cloning $repoUrl..."
        Invoke-Git clone $repoUrl $initDir
        if ($LASTEXITCODE -ne 0) { throw "Failed to clone $repoUrl" }
    }

    # Use a child process so that the execution policy is bypassed for this script only
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $initDir 'windows-setup.ps1')
    if ($LASTEXITCODE -ne 0) { throw "windows-setup.ps1 failed (exit code: $LASTEXITCODE)" }
}
