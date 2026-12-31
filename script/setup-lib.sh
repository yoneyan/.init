# shellcheck shell=bash
# Helpers for the *-setup.sh scripts. Keep it compatible with bash 3.2 (macOS).

INIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_DIR="$INIT_DIR/config"
FAILED=()

# Run a command, and remember it if it fails instead of stopping
try() {
    "$@" || FAILED+=("$*")
}

# Report the result; use as the last command of a setup script
finish() {
    if [ "${#FAILED[@]}" -gt 0 ]; then
        echo "Setup finished, but these steps failed:" >&2
        printf '  - %s\n' "${FAILED[@]}" >&2
        exit 1
    fi
    echo "Setup finished."
}

# Wait for the lock: a new Ubuntu often runs unattended-upgrades in the background
apt_get() {
    sudo env DEBIAN_FRONTEND=noninteractive apt-get -y -o DPkg::Lock::Timeout=600 "$@"
}

# Install packages one by one, so that a missing one does not block the others
apt_install() {
    local package
    for package in "$@"; do
        try apt_get install "$package"
    done
}

# Whether a package is installed. dpkg -s also succeeds for a removed one whose config is left
deb_installed() {
    [ "$(dpkg-query -W -f='${Status}' "$1" 2>/dev/null)" = "install ok installed" ]
}

# copy_config SRC DEST: copy a file, keeping a backup if the existing one differs
copy_config() {
    mkdir -p "$(dirname "$2")" || return 1
    if [ -e "$2" ] && ! cmp -s "$1" "$2"; then
        local backup
        backup="$2.$(date +%Y%m%d%H%M%S).bak"
        cp "$2" "$backup" || return 1
        echo "Existing $2 was backed up to $backup"
    fi
    # Replace a symlink itself, not the file it points to
    if [ -L "$2" ]; then
        rm "$2" || return 1
    fi
    cp "$1" "$2"
}

# append_line LINE FILE: append a line, even if the file does not end with a newline
append_line() {
    if [ -s "$2" ] && [ -n "$(tail -c 1 "$2")" ]; then
        echo >> "$2"
    fi
    printf '%s\n' "$1" >> "$2"
}

# install_gitconfig SIGN_PROGRAM [EXTRA]: EXTRA is appended to ~/.gitconfig (its last
# section is [core])
install_gitconfig() {
    local src name tmp
    tmp="$(mktemp)" || return 1
    for src in "$CONFIG_DIR"/.gitconfig*; do
        name="$(basename "$src")"
        sed "s|{ONEPASS_PROGRAM_PATH}|$1|g" "$src" > "$tmp" || return 1
        if [ "$name" = .gitconfig ] && [ -n "${2:-}" ]; then
            printf '\n%s\n' "$2" >> "$tmp"
        fi
        copy_config "$tmp" "$HOME/$name" || return 1
        chmod 644 "$HOME/$name"
    done
    rm -f "$tmp"
}

# Run an installer script from a URL: run_installer URL [SHELL]
run_installer() {
    local script
    script="$(curl -fsSL "$1")" || return 1
    "${2:-bash}" -c "$script"
}

install_zinit() {
    # ~/.zshrc of this repo already loads zinit, so the installer must not edit it
    NO_INPUT=1 NO_EDIT=1 NO_TUTORIAL=1 \
        run_installer https://raw.githubusercontent.com/zdharma-continuum/zinit/HEAD/scripts/install.sh
    # The installer returns 0 even if it failed. This is the path ~/.zshrc loads.
    [ -f "$HOME/.local/share/zinit/zinit.git/zinit.zsh" ]
}

install_vim_plug() {
    curl -fLo "${XDG_DATA_HOME:-$HOME/.local/share}/nvim/site/autoload/plug.vim" --create-dirs \
        https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim
}

install_tpm() {
    [ -d "$HOME/.tmux/plugins/tpm" ] ||
        git clone https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
}

use_zsh() {
    local zsh
    zsh="$(command -v zsh)" || return 1
    sudo chsh -s "$zsh" "$(whoami)"
}
