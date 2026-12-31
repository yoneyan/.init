#!/bin/bash
# Bootstrap for macOS, Ubuntu and WSL2:
#   bash -c "$(curl -fsSL https://raw.githubusercontent.com/yoneyan/.init/master/install.sh)"
#
# Installs git, clones (or updates) this repo to ~/.init and runs the setup script
# for this OS. Set INIT_REPO_URL beforehand to clone from another remote.
#
# Keep it compatible with bash 3.2 (macOS).

die() {
    echo "Error: $*" >&2
    exit 1
}

# Everything is in a function so that a partial download runs nothing
main() {
    local repo_url="${INIT_REPO_URL:-https://github.com/yoneyan/.init.git}"
    local init_dir="$HOME/.init"
    local setup origin

    [ "$(id -u)" -ne 0 ] || die "run this as a normal user, not as root (sudo is used where needed)"

    case "$(uname -s)" in
        Darwin)
            setup=mac-setup.sh
            ;;
        Linux)
            command -v apt-get >/dev/null || die "only Ubuntu (apt) is supported on Linux"
            if grep -qi microsoft /proc/version; then
                setup=wsl2-setup.sh
            else
                setup=ubuntu-setup.sh
            fi
            ;;
        *)
            die "unsupported OS: $(uname -s)"
            ;;
    esac

    # Install git
    if [ "$setup" = mac-setup.sh ]; then
        # /usr/bin/git is only a stub until the Command Line Tools are installed,
        # which the Homebrew installer takes care of
        if ! xcode-select -p >/dev/null 2>&1; then
            echo "Installing Homebrew and the Command Line Tools..."
            /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" ||
                die "failed to install Homebrew"
        fi
    elif ! command -v git >/dev/null; then
        # Wait for the lock: a new Ubuntu often runs unattended-upgrades in the background
        echo "Installing git..."
        { sudo apt-get -o DPkg::Lock::Timeout=600 update && sudo apt-get -o DPkg::Lock::Timeout=600 install -y git; } || die "failed to install git"
    fi

    # Clone or update the repo
    if [ -e "$init_dir" ]; then
        origin="$(git -C "$init_dir" config --get remote.origin.url)"
        [ "$origin" = "$repo_url" ] ||
            die "$init_dir already exists but its origin is '$origin' (expected '$repo_url'). Move it away, or run: git -C \"$init_dir\" remote set-url origin $repo_url"
        echo "Updating $init_dir..."
        git -C "$init_dir" pull --ff-only || die "failed to update $init_dir"
    else
        echo "Cloning $repo_url..."
        git clone "$repo_url" "$init_dir" || die "failed to clone $repo_url"
    fi

    bash "$init_dir/$setup"
}

main "$@"
