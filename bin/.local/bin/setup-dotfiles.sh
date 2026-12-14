#!/usr/bin/env bash
# Install only portable configuration, never the desktop or application data.
set -euo pipefail

usage() {
    printf '%s\n' 'Usage: setup-dotfiles.sh [--plan|--apply] [rstudio] [positron]' \
        'Default: preview nvim and portable-shell; optional IDE settings are opt-in.'
}
mode=--plan
case "${1:-}" in
    --plan|--apply) mode=$1; shift ;;
    --help|-h) usage; exit 0 ;;
esac
packages=(nvim portable-shell)
for pkg in "$@"; do
    case "$pkg" in
        rstudio|positron)
            [[ " ${packages[*]} " == *" $pkg "* ]] || packages+=("$pkg") ;;
        *) usage >&2; exit 2 ;;
    esac
done
if (( EUID == 0 )); then
    echo 'Run as your regular user, not root.' >&2
    exit 1
fi
command -v stow >/dev/null || { echo 'Install GNU Stow first.' >&2; exit 1; }
repo=$(dirname -- "$(realpath -- "${BASH_SOURCE[0]}")")/../../..
repo=$(realpath -- "$repo")
for pkg in "${packages[@]}"; do
    [[ -d "$repo/$pkg" ]] || { echo "Missing package: $pkg" >&2; exit 1; }
done
# Stow reads .stowrc from its working directory and HOME. Do not allow a
# local config to change the selected packages, target or overwrite policy.
cd "$repo"
if [[ -e .stowrc || -L .stowrc || -e "$HOME/.stowrc" || -L "$HOME/.stowrc" ]]; then
    echo 'Review your .stowrc and run Stow manually; setup does not use custom Stow options.' >&2
    exit 1
fi
if [[ ${XDG_CONFIG_HOME:-$HOME/.config} != "$HOME/.config" ]]; then
    echo 'Nonstandard XDG_CONFIG_HOME; use Stow manually.' >&2
    exit 1
fi
# Do not follow linked config directories into another repository or machine.
for pkg in "${packages[@]}"; do
    while IFS= read -r -d '' dir; do
        rel=${dir#"$repo/$pkg/"}
        if [[ -L "$HOME/$rel" ]]; then
            echo "Linked target directory: $rel; review manually." >&2
            exit 1
        fi
    done < <(find "$repo/$pkg" -mindepth 1 -type d -print0)
done
args=(-d "$repo" -t "$HOME" --no-folding -v)
echo "Portable packages: ${packages[*]}"
stow "${args[@]}" --simulate "${packages[@]}"
if [[ $mode == --apply ]]; then
    stow "${args[@]}" "${packages[@]}"
    echo 'Dotfiles linked. No applications or shell files were restarted.'
else
    echo 'Preview only. No configuration files changed.'
fi
