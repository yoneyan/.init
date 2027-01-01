#!/bin/bash
# macOS setup. Normally started by install.sh, but can be re-run on its own.
. "$(dirname "$0")/script/setup-lib.sh"

ONEPASS_PROGRAM_PATH=/Applications/1Password.app/Contents/MacOS/op-ssh-sign

# Homebrew: /opt/homebrew on Apple silicon, /usr/local on Intel
find_brew() {
    local brew
    for brew in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        [ -x "$brew" ] && echo "$brew" && return
    done
    command -v brew
}
if ! find_brew >/dev/null; then
    try run_installer https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh /bin/bash
fi
BREW="$(find_brew)" || { echo "Error: Homebrew is not installed" >&2; exit 1; }
eval "$("$BREW" shellenv)"
if ! grep -qs 'brew shellenv' ~/.zprofile; then
    try append_line "eval \"\$($BREW shellenv)\"" ~/.zprofile
fi

try brew update
try brew upgrade
for package in go node git curl wget neovim tmux zplug pkg-config python3 lima; do
    try brew install "$package"
done

# Apps. brew refuses to overwrite an app that was installed by hand, and both update themselves
[ -d "/Applications/1Password.app" ] || try brew install --cask 1password
[ -d "/Applications/Google Chrome.app" ] || try brew install --cask google-chrome

#zsh
try install_zinit

#neovim
try install_vim_plug

# Config
try copy_config "$CONFIG_DIR/init.vim" ~/.config/nvim/init.vim
try copy_config "$CONFIG_DIR/mac/.zshrc" ~/.zshrc
try install_gitconfig "$ONEPASS_PROGRAM_PATH"

finish
