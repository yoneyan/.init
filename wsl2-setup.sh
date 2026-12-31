#!/bin/bash
# WSL2 setup. Normally started by install.sh, but can be re-run on its own.
. "$(dirname "$0")/script/setup-lib.sh"

# 1Password on the Windows side
find_onepass() {
    local appdata path
    appdata="$(cd /mnt/c && cmd.exe /c 'echo %LOCALAPPDATA%' 2>/dev/null | tr -d '\r')"
    [ -n "$appdata" ] && appdata="$(wslpath "$appdata")"
    appdata="${appdata:-/mnt/c/Users/$(whoami)/AppData/Local}"
    for path in "$appdata/1Password/app/8/op-ssh-sign-wsl" \
        "$appdata/Microsoft/WindowsApps/op-ssh-sign-wsl.exe"; do
        [ -e "$path" ] && echo "$path" && return
    done
    echo "$appdata/1Password/app/8/op-ssh-sign-wsl"
}
ONEPASS_PROGRAM_PATH="$(find_onepass)"

try apt_get update
try apt_get upgrade
apt_install curl golang git zsh tmux python3-dev python3-pip npm neovim
try sudo npm install -g yarn

#zsh
try install_zinit

##Neovim install
try install_vim_plug

##copy Config
try install_gitconfig "$ONEPASS_PROGRAM_PATH" "	sshCommand = ssh.exe"
try copy_config "$CONFIG_DIR/.tmux.conf" ~/.tmux.conf
try copy_config "$CONFIG_DIR/wsl/.zshrc" ~/.zshrc
try copy_config "$CONFIG_DIR/init.vim" ~/.config/nvim/init.vim

# mariaDB
apt_install mariadb-server mariadb-backup

# default shell
try use_zsh

finish
