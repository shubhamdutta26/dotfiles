#!/usr/bin/env bash
set -Eeuo pipefail

# ==================================================
# 1. Configuration
# ==================================================

if (( EUID == 0 )); then
    echo 'Run as your regular user, not root.' >&2
    exit 1
fi

export PATH="$HOME/.cargo/bin:$HOME/.local/bin:$PATH"

CHECK_ONLY=false
case "${1:-}" in
    --check) CHECK_ONLY=true ;;
    ""|--skip-update) ;; # This script does not run a system update.
    *) echo "Usage: $0 [--check|--skip-update]" >&2; exit 2 ;;
esac
if (( $# > 1 )); then
    echo "Usage: $0 [--check|--skip-update]" >&2
    exit 2
fi

if [[ $CHECK_ONLY == false ]]; then
    sudo -v
    while sleep 60; do sudo -n -v || exit; done &
    SUDO_PID=$!
    trap 'kill "$SUDO_PID" 2>/dev/null || true' EXIT
fi
trap 'echo "Setup failed at line $LINENO: $BASH_COMMAND" >&2' ERR

# ==================================================
# 2. Helper functions
# ==================================================

installed() {
    pacman -Q "$1" >/dev/null 2>&1
}

install_packages() {
    local pkg
    for pkg in "$@"; do
        if installed "$pkg"; then
            echo "[SKIP] $pkg already installed"
        elif pacman -Si "$pkg" >/dev/null 2>&1; then
            if [[ $CHECK_ONLY == true ]]; then
                echo "[AVAILABLE] $pkg (configured repository)"
            else
                sudo pacman -S --needed --noconfirm "$pkg"
            fi
        else
            echo "[ERROR] $pkg not found in configured repositories" >&2
            return 1
        fi
    done
}

# ==================================================
# 3. Rust installation and build dependencies
# ==================================================

install_packages base-devel git pkgconf openssl rustup

if [[ $CHECK_ONLY == true ]]; then
    echo "Pacman package availability checks passed. Rust components and Cargo tools were not checked."
    exit 0
fi

# ==================================================
# 4. Rust toolchain and components
# ==================================================

if ! rustup toolchain list | grep -E '^stable-' >/dev/null; then
    rustup toolchain install stable
fi

rustup default stable

for component in rustfmt clippy rust-analyzer rust-src; do
    if rustup component list --installed --toolchain stable |
        grep -E "^${component}(-|$)" >/dev/null; then

        echo "[SKIP] $component already installed"
    else
        rustup component add --toolchain stable "$component"
    fi
done

for pkg in \
    cargo-watch \
    cargo-edit \
    cargo-nextest \
    cargo-audit \
    cargo-outdated \
    cargo-expand \
    cargo-deb \
    cargo-generate; do

    if cargo +stable install --list |
        grep -F "$pkg v" |
        grep -E "^${pkg} v" >/dev/null; then

        echo "[SKIP] $pkg already installed"
    else
        cargo +stable install --locked "$pkg"
    fi
done

printf '\nRust setup completed successfully.\n'
