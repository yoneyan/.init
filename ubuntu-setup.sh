#!/bin/bash
# Ubuntu desktop setup. Normally started by install.sh, but can be re-run on its own.
. "$(dirname "$0")/script/setup-lib.sh"

USER=$(whoami)
ONEPASS_PROGRAM_PATH=/opt/1Password/op-ssh-sign

try apt_get update
try apt_get upgrade

#Windows & Linux DualBoot
try sudo timedatectl set-local-rtc true

#Japanese Tool
apt_install ibus-mozc
#Programing Tool
apt_install npm golang python3-dev python3-pip libmysqlclient-dev libldap2-dev libsasl2-dev
try sudo npm install -g yarn
#Tool
apt_install software-properties-common
try sudo add-apt-repository -y universe
apt_install zfsutils-linux curl wget gpg baobab git zsh tmux thunderbird vlc filezilla gnome-calendar
apt_install remmina remmina-plugin-rdp remmina-plugin-secret remmina-plugin-vnc remmina-plugin-exec
# renamed to libfuse2t64 in Ubuntu 24.04
if apt-cache show libfuse2t64 >/dev/null 2>&1; then
    apt_install libfuse2t64
else
    apt_install libfuse2
fi
apt_install guake powertop tlp tlp-rdw

##Docker install
command -v docker >/dev/null || try run_installer https://get.docker.com sh
# takes effect after logging in again
try sudo gpasswd -a "$USER" docker

##tmux
try install_tpm
#zsh
try install_zinit

try go install github.com/justjanne/powerline-go@latest

##Neovim install
apt_install neovim
try install_vim_plug

##copy Config
try copy_config "$CONFIG_DIR/.tmux.conf" ~/.tmux.conf
try copy_config "$CONFIG_DIR/.xprofile" ~/.xprofile
try copy_config "$CONFIG_DIR/ubuntu/.zshrc" ~/.zshrc
try copy_config "$CONFIG_DIR/init.vim" ~/.config/nvim/init.vim
try install_gitconfig "$ONEPASS_PROGRAM_PATH"

# make folder(git)
mkdir -p ~/github ~/homenoc ~/firstloop

# tlp
try sudo tlp start

# bash=>zsh
try use_zsh

# vscode
install_vscode_repo() {
    local key
    key="$(mktemp)" || return 1
    curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor > "$key" || return 1
    sudo install -D -m 644 "$key" /usr/share/keyrings/packages.microsoft.gpg || return 1
    rm -f "$key"
    echo "deb [arch=amd64 signed-by=/usr/share/keyrings/packages.microsoft.gpg] https://packages.microsoft.com/repos/code stable main" |
        sudo tee /etc/apt/sources.list.d/vscode.list >/dev/null
}
# The code package sets up the repository by itself once it is installed
if ! dpkg -s code >/dev/null 2>&1; then
    try install_vscode_repo
    try apt_get update
    apt_install code
fi

# 1Password
install_1password_repo() {
    local key
    key="$(mktemp)" || return 1
    curl -fsSL https://downloads.1password.com/linux/keys/1password.asc | gpg --dearmor > "$key" || return 1
    sudo install -D -m 644 "$key" /usr/share/keyrings/1password-archive-keyring.gpg || return 1
    rm -f "$key"
    echo "deb [arch=amd64 signed-by=/usr/share/keyrings/1password-archive-keyring.gpg] https://downloads.1password.com/linux/debian/amd64 stable main" |
        sudo tee /etc/apt/sources.list.d/1password.list >/dev/null
}
if ! dpkg -s 1password >/dev/null 2>&1; then
    try install_1password_repo
    try apt_get update
    apt_install 1password
fi

# Chrome. The package sets up its own repository, so later updates come from apt
install_chrome() {
    local dir
    dir="$(mktemp -d)" || return 1
    # apt reads the file as the _apt user
    chmod 755 "$dir"
    curl -fsSL -o "$dir/chrome.deb" https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb &&
        apt_get install "$dir/chrome.deb" || { rm -rf "$dir"; return 1; }
    rm -rf "$dir"
}
dpkg -s google-chrome-stable >/dev/null 2>&1 || try install_chrome

# Docker buildx
try sudo docker run --privileged --rm tonistiigi/binfmt --install all

# mariaDB
apt_install mariadb-server mariadb-backup

# VPN
apt_install network-manager-l2tp-gnome network-manager-openconnect-gnome network-manager-openvpn-gnome network-manager-pptp-gnome network-manager-ssh-gnome network-manager-strongswan network-manager-fortisslvpn-gnome

# KVM
apt_install qemu-kvm libvirt-daemon libvirt-clients bridge-utils virt-manager

# inotify
echo fs.inotify.max_user_watches=524288 | sudo tee /etc/sysctl.d/60-inotify.conf >/dev/null
try sudo sysctl -p /etc/sysctl.d/60-inotify.conf

# Finish
try apt_get autoremove

# snap
try sudo snap install slack
try sudo snap install discord

# veracrypt is not in the Ubuntu repositories
command -v veracrypt >/dev/null || echo "VeraCrypt has to be installed by hand: https://veracrypt.io/"

finish
