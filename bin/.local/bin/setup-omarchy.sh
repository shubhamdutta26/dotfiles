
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
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy"

sudo -v
while sleep 60; do sudo -n -v || exit; done &
SUDO_PID=$!

trap 'kill "$SUDO_PID" 2>/dev/null || true' EXIT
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
            sudo pacman -S --needed --noconfirm "$pkg"
        else
            echo "[ERROR] $pkg not found in configured repositories" >&2
            return 1
        fi
    done
}

install_aur_packages() {
    local pkg
    for pkg in "$@"; do
        if installed "$pkg"; then
            echo "[SKIP] $pkg already installed"
        else
            yay -S --needed --noconfirm \
                --answerclean None \
                --answerdiff None \
                --answeredit None "$pkg"
        fi
    done
}

# ==================================================
# 3. Development tools
# ==================================================

install_packages \
    base-devel git github-cli stow cmake ninja gcc-fortran \
    clang llvm lldb pkgconf openssl rustup gtk4 webkitgtk-6.0 \
    python python-pip python-pipx nodejs npm jq gawk pacman-contrib

# ==================================================
# 4. R and compiled package dependencies
# ==================================================

install_packages \
    r curl libxml2 libgit2 libssh2 libsodium icu zlib xz bzip2 \
    cairo pango fontconfig freetype2 harfbuzz fribidi libpng \
    libjpeg-turbo libtiff libwebp imagemagick glpk gsl sqlite libuv

# ==================================================
# 5. Applications and document tools
# ==================================================

install_packages \
    zettlr \
    pika-backup \
    signal-desktop \
    tailscale \
    proton-vpn-gtk-app \
    typst \
    pandoc-cli

install_packages \
    texlive-xetex \
    texlive-fontsrecommended \
    texlive-latexrecommended \
    texlive-latexextra \
    texlive-plaingeneric

# TinyTeX intentionally omitted.
# System TeX Live is installed instead.

# ==================================================
# 6. AUR applications
# ==================================================

install_aur_packages \
    brave-debloater \
    rstudio-desktop-bin \
    quarto-cli-bin \
    zotero-bin \
    bibata-cursor-theme-bin \
    snapgene \
    omarchy-flux

# ==================================================
# 7. Fonts
# ==================================================

install_packages \
    otf-libertinus \
    otf-montserrat \
    ttf-firacode-nerd

if installed maplemono-nf || \
   installed ttf-maplemono-nf || \
   installed ttf-maplemono-nf-unhinted || \
   fc-list : family | grep -i 'Maple Mono NF' >/dev/null; then

    echo '[SKIP] Maple Mono NF already installed'
else
    install_aur_packages ttf-maplemono-nf-unhinted
fi

fc-cache -f

# ==================================================
# 8. Rust toolchain and components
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

# ==================================================
# 9. Disable or remove unwanted Omarchy plugins
# ==================================================

PLUGIN_LIST="$(omarchy plugin list --json)"

# Disable the built-in Omarchy Agents plugin.
if jq -e '.. | objects | select(.id? == "omarchy.agents")' \
    <<< "$PLUGIN_LIST" >/dev/null; then

    omarchy plugin disable omarchy.agents
else
    echo '[SKIP] Omarchy Agents plugin not found'
fi

# Remove the Superwhisperer plugin.
if jq -e '.. | objects | select(.id? == "superwhisperer.panel")' \
    <<< "$PLUGIN_LIST" >/dev/null; then

    omarchy plugin remove superwhisperer.panel --yes
else
    echo '[SKIP] Superwhisperer plugin not installed'
fi

# ==================================================
# 10. Omarchy Cleaner
# ==================================================

# Install and enable only if not already installed.

PLUGIN_URL='https://github.com/momostifler96/omarchy-cleaner.git'
PLUGIN_FOUND=false

for manifest in "$CONFIG_DIR"/plugins/*/manifest.json; do
    [[ -f "$manifest" ]] || continue

    if jq -e '
        (.id // "" | ascii_downcase | contains("omarchy-cleaner"))
        or
        (.name // "" | ascii_downcase == "omarchy cleaner")
    ' "$manifest" >/dev/null 2>&1; then

        PLUGIN_FOUND=true
        break
    fi
done

if [[ $PLUGIN_FOUND == true ]]; then
    echo '[SKIP] Omarchy Cleaner already installed'
else
    omarchy plugin add "$PLUGIN_URL" --enable --yes
fi

# ==================================================
# 11. Metric preferences
# ==================================================

# Set metric units without changing the display language.

omarchy bar set omarchy.weather unit metric

if ! locale -a | grep -iE '^en_GB\.(utf8|utf-8)$' >/dev/null; then
    sudo sed -i -E \
        's/^#[[:space:]]*(en_GB\.UTF-8[[:space:]]+UTF-8)[[:space:]]*$/\1/' \
        /etc/locale.gen

    sudo locale-gen
fi

sudo localectl set-locale LC_MEASUREMENT=en_GB.UTF-8

# ==================================================
# 12. Completion
# ==================================================

# No application authentication, service activation,
# or Flux setup.
#
# R packages are installed separately by setup-r.R.

printf '\nInstallation completed successfully.\n'

printf '%s\n' 'Manual steps (when ready):' \
    '  Rscript setup-r.R' \
    '  gh auth login' \
    '  sudo systemctl enable --now tailscaled.service' \
    '  sudo tailscale up' \
    '  flux-cli setup' \
    '  Sign in to Proton VPN.' \
    '  Link Signal, sign in to Zotero, and activate SnapGene.'
