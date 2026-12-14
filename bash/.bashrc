# Omarchy environment (OMARCHY_PATH + PATH), needed even for non-interactive shells
[[ -r /usr/share/omarchy/default/bash/env-bootstrap ]] && source /usr/share/omarchy/default/bash/env-bootstrap

# If not running interactively, don't do anything else (leave this above the rc source)
[[ $- != *i* ]] && return

# All the default Omarchy aliases and functions
# (don't mess with these directly, just overwrite them here!)
source "$OMARCHY_PATH/default/bash/rc"

# Add your own exports, aliases, and functions here.
#
# Make an alias for invoking commands you use constantly
# alias p='python'


nvim() {
    local args=()
    local quarto_type=""

    for arg in "$@"; do
        case "$arg" in
            --revealjs) quarto_type="revealjs" ;;
            --typst)    quarto_type="typst" ;;
            *)          args+=("$arg") ;;
        esac
    done

    if [[ -n "$quarto_type" ]]; then
        QUARTO_TYPE="$quarto_type" command nvim "${args[@]}"
    else
        command nvim "${args[@]}"
    fi
}

unalias qvim 2>/dev/null || true

qvim() {
    local args=()
    local quarto_type="typst"

    for arg in "$@"; do
        case "$arg" in
            --revealjs) quarto_type="revealjs" ;;
            --typst)    quarto_type="typst" ;;
            *)          args+=("$arg") ;;
        esac
    done

    NVIM_APPNAME=qvim QUARTO_TYPE="$quarto_type" \
        command nvim "${args[@]}"
}

export PATH="$HOME/.cargo/bin:$PATH"

[[ ! -r "$HOME/.config/air/env.sh" ]] || source "$HOME/.config/air/env.sh"

# Private aliases and SSH setup are local, not tracked.
[[ ! -r "$HOME/.config/bash/local.sh" ]] || source "$HOME/.config/bash/local.sh"
