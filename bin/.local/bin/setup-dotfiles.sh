#!/usr/bin/env bash
set -Eeuo pipefail

DOTFILES_DIR="${DOTFILES_DIR:-$HOME/dotfiles}"
BACKUP_DIR="$HOME/.local/state/dotfiles/backups/$(date +%Y%m%d-%H%M%S)-$$"

if (( EUID == 0 )); then
    echo 'Run as your regular user, not root.' >&2
    exit 1
fi
# The legacy setup replaces desktop-owned files; never run it on ArchCrafted.
if [[ -d "$HOME/.local/state/arch-desktop" ]] || grep -qF '# >>> arch-desktop personal shell >>>' "$HOME/.bashrc" 2>/dev/null; then
    echo 'ArchCrafted detected. Use the portable Stow instructions in PORTABLE.md instead.' >&2
    exit 1
fi
command -v stow >/dev/null || { echo 'Install GNU Stow first.' >&2; exit 1; }
[[ -d "$DOTFILES_DIR" ]] || { echo "Clone your dotfiles repository to $DOTFILES_DIR first." >&2; exit 1; }
DOTFILES_DIR=$(realpath "$DOTFILES_DIR")

PACKAGES=(bash bin foot git hypr nvim rstudio xcompose zettlr)
for pkg in "${PACKAGES[@]}"; do
    [[ -d "$DOTFILES_DIR/$pkg" ]] || { echo "Missing package: $pkg" >&2; exit 1; }
done

# Check for overlapping source files and unsafe target parent symlinks.
declare -A SOURCES=()
for pkg in "${PACKAGES[@]}"; do
    while IFS= read -r -d '' source; do
        rel=${source#"$DOTFILES_DIR/$pkg/"}
        case "$rel" in
            .git|.git/*|.gitignore|*/.gitignore|.stow-local-ignore|*/.stow-local-ignore|README*|LICENSE*|COPYING*) continue ;;
        esac
        if [[ -n ${SOURCES[$rel]+x} ]]; then
            echo "Overlapping dotfile: $rel ($pkg and ${SOURCES[$rel]})" >&2
            exit 1
        fi
        SOURCES[$rel]=$pkg
    done < <(find "$DOTFILES_DIR/$pkg" -mindepth 1 \( -type f -o -type l \) -print0)
done

# Preserve existing files that would conflict with Stow.
for rel in "${!SOURCES[@]}"; do
    target="$HOME/$rel"
    source="$DOTFILES_DIR/${SOURCES[$rel]}/$rel"
    parent=$(dirname "$target")
    while [[ "$parent" != "$HOME" ]]; do
        if [[ -L "$parent" ]]; then
            echo "Parent is a symlink: $parent; inspect it before continuing." >&2
            exit 1
        fi
        if [[ -e "$parent" && ! -d "$parent" ]]; then
            echo "Parent is not a directory: $parent" >&2
            exit 1
        fi
        parent=$(dirname "$parent")
    done
    if [[ -L "$target" && $(realpath -m "$target") == $(realpath -m "$source") ]]; then
        continue
    fi
    if [[ -d "$target" && ! -L "$target" ]]; then
        echo "Directory conflicts with a source file: $target" >&2
        exit 1
    fi
done

for rel in "${!SOURCES[@]}"; do
    target="$HOME/$rel"
    source="$DOTFILES_DIR/${SOURCES[$rel]}/$rel"
    if [[ -L "$target" && $(realpath -m "$target") == $(realpath -m "$source") ]]; then
        continue
    fi
    if [[ -e "$target" || -L "$target" ]]; then
        mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
        mv -- "$target" "$BACKUP_DIR/$rel"
        echo "[BACKUP] $rel"
    fi
done

# Preview, then create symlinks. Avoid folding entire config directories.
stow -d "$DOTFILES_DIR" -t "$HOME" --no-folding --simulate "${PACKAGES[@]}"
stow -d "$DOTFILES_DIR" -t "$HOME" --no-folding "${PACKAGES[@]}"

echo "Dotfiles installed successfully."
[[ ! -d "$BACKUP_DIR" ]] || echo "Original files saved in: $BACKUP_DIR"
echo 'No applications restarted. Reload configuration or log out when ready.'
