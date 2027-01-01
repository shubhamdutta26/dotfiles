#!/usr/bin/env bash
# Link personal settings and commands with GNU Stow.
set -euo pipefail

usage() {
    cat <<'HELP'
Usage: ./install.sh [--plan|--apply] [packages...]
Default: preview nvim and shell. Add optional packages by name.
Editors: qvim rstudio positron
Tools:   bin maintenance local-docs-sync cloud-backup
Use --apply --migrate-starter only for known LazyVim starter files.
HELP
}
mode=--plan
case "${1:-}" in
    --plan|--apply) mode=$1; shift ;;
    --help|-h) usage; exit 0 ;;
esac
packages=(nvim shell)
migrate=false
tools=(nvim)
for pkg in "$@"; do
    case "$pkg" in
        --migrate-starter) migrate=true; continue ;;
        qvim) tools+=(quarto git) ;;
        rstudio|positron) tools+=("$pkg") ;;
        bin)
            tools+=(python3 pandoc "${CHROMIUM_BIN:-chromium}")
            command -v decktape >/dev/null || tools+=(npx)
            ;;
        maintenance) tools+=(pacman paccache) ;;
        local-docs-sync) tools+=(rsync cryptsetup python3) ;;
        cloud-backup) tools+=(restic rclone python3) ;;
        *) usage >&2; exit 2 ;;
    esac
    [[ " ${packages[*]} " == *" $pkg "* ]] || packages+=("$pkg")
done
if $migrate && [[ $mode != --apply ]]; then
    echo '--migrate-starter requires --apply; --plan never moves files.' >&2
    exit 2
fi
if (( EUID == 0 )); then
    echo 'Run as your regular user, not root.' >&2
    exit 1
fi
command -v stow >/dev/null || { echo 'Install GNU Stow first with sudo pacman -S --needed stow.' >&2; exit 1; }
# Missing applications do not prevent linking their settings.
missing=()
for tool in "${tools[@]}"; do
    command -v -- "$tool" >/dev/null && continue
    [[ " ${missing[*]} " == *" $tool "* ]] || missing+=("$tool")
done
if (( ${#missing[@]} )); then echo "Missing commands: ${missing[*]}" >&2; fi
if [[ " ${packages[*]} " == *" bin "* ]]; then
    /usr/bin/python3 -I -c 'import yaml' 2>/dev/null ||
        echo 'For EPUB export, run sudo pacman -S --needed python-yaml.' >&2
fi
repo=$(dirname -- "$(realpath -- "${BASH_SOURCE[0]}")")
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
# Exact known starter snapshots only; never infer that a comment-only file
# is disposable. Keep the backup even after a successful installation.
backup=''
move_files=()
config="$HOME/.config/nvim/lua/config"
rollback_starter() {
    local status=$? file
    if (( status != 0 )) && [[ -n $backup ]]; then
        for file in "${move_files[@]}"; do
            if [[ -f "$backup/$file" && ! -e "$config/$file" && ! -L "$config/$file" ]]; then
                cp -p -- "$backup/$file" "$config/$file" || echo "Restore manually: $backup/$file" >&2
            fi
        done
        echo "Setup failed; starter backup retained at $backup. Inspect any partial Stow links before retrying." >&2
    fi
}
if $migrate; then
    for file in autocmds.lua keymaps.lua options.lua; do
        path="$config/$file"
        if [[ -L $path || ! -e $path ]]; then continue; fi
        if [[ ! -f $path || ! -O $path ]] || ! cmp -s -- "$path" "$repo/tests/fixtures/lazyvim-starter/$file"; then
            echo "Not a recognized starter file: $path; review manually. No files moved." >&2
            exit 1
        fi
        move_files+=("$file")
    done
    if (( ${#move_files[@]} )); then
        backup=$(mktemp -d "$HOME/.nvim-before-stow.XXXXXXXX")
        trap rollback_starter EXIT
        trap 'exit 130' INT
        trap 'exit 143' TERM
        echo "Starter backup: $backup"
        for file in "${move_files[@]}"; do
            path="$config/$file"
            [[ ! -L $path && -f $path && -O $path ]] && cmp -s -- "$path" "$repo/tests/fixtures/lazyvim-starter/$file" || exit 1
            mv -- "$path" "$backup/$file"
        done
    fi
fi
args=(-d "$repo" -t "$HOME" --no-folding -v)
echo "Selected packages: ${packages[*]}"
stow "${args[@]}" --simulate "${packages[@]}"
if [[ $mode == --apply ]]; then
    stow "${args[@]}" "${packages[@]}"
    echo 'Dotfiles linked. No applications or shell files were restarted.'
else
    echo 'Preview only. No configuration files changed.'
fi
