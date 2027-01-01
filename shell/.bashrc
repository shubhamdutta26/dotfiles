#
# ~/.bashrc
#

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
alias grep='grep --color=auto'
PS1='[\u@\h \W]\$ '

# >>> arch-desktop user path >>>
case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) export PATH="$PATH:$HOME/.local/bin" ;;
esac
# <<< arch-desktop user path <<<

# >>> arch-desktop starship >>>
if [[ $- == *i* ]] && command -v starship >/dev/null 2>&1; then
    eval "$(starship init bash)"
fi
# <<< arch-desktop starship <<<

# >>> arch-desktop personal shell >>>
if [[ $- == *i* && -z ${_ARCH_DESKTOP_SHELL_READY:-} ]]; then
    _ARCH_DESKTOP_SHELL_READY=1
    # Apply personal interactive defaults; never change non-interactive shells.
    if command -v nvim >/dev/null 2>&1; then
        export EDITOR="${EDITOR:-nvim}" VISUAL="${VISUAL:-nvim}"
    fi
    if ! declare -F _completion_loader >/dev/null && [[ -r /usr/share/bash-completion/bash_completion ]]; then
        source /usr/share/bash-completion/bash_completion
    fi
    if command -v fzf >/dev/null 2>&1 && ! declare -F __fzf_history__ >/dev/null; then
        eval "$(fzf --bash)"
    fi
    if command -v zoxide >/dev/null 2>&1 && ! declare -F __zoxide_z >/dev/null && ! declare -F cd >/dev/null && ! alias cd >/dev/null 2>&1 && ! declare -F z >/dev/null && ! alias z >/dev/null 2>&1; then
        eval "$(zoxide init bash --cmd cd)"
        type -t z >/dev/null || alias z='cd'
        type -t zi >/dev/null || alias zi='cdi'
    fi
    if command -v fastfetch >/dev/null 2>&1; then
        type -t ff >/dev/null || alias ff='fastfetch'
    fi
fi
# Reapply these requested aliases even when an existing .bashrc is re-sourced.
if [[ $- == *i* ]] && command -v eza >/dev/null 2>&1; then
    _arch_desktop_ls() {
        case "${1:-}" in
            -l|--long) shift ;;
            -la|-al) shift; set -- -a "$@" ;;
        esac
        command eza --icons=auto --group-directories-first -l "$@"
    }
    alias ls='_arch_desktop_ls'
    alias ll='ls'
    alias la='ls -a'
    type -t lt >/dev/null || alias lt='eza --tree --level=2 --icons=auto'
fi
if [[ $- == *i* ]] && command -v bat >/dev/null 2>&1; then
    alias cat='bat'
    alias bcat='bat'
fi
if [[ $- == *i* ]]; then
    # Portable dotfiles (optional). Personal identity belongs in local.sh.
    [[ ! -r "$HOME/.config/bash/personal.sh" ]] || source "$HOME/.config/bash/personal.sh"
    [[ ! -r "$HOME/.config/bash/local.sh" ]] || source "$HOME/.config/bash/local.sh"
fi
# <<< arch-desktop personal shell <<<

# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
__conda_setup="$('/home/sam/anaconda3/bin/conda' 'shell.bash' 'hook' 2> /dev/null)"
if [ $? -eq 0 ]; then
    eval "$__conda_setup"
else
    if [ -f "/home/sam/anaconda3/etc/profile.d/conda.sh" ]; then
        . "/home/sam/anaconda3/etc/profile.d/conda.sh"
    else
        export PATH="/home/sam/anaconda3/bin:$PATH"
    fi
fi
unset __conda_setup
# <<< conda initialize <<<


[[ ! -r "$HOME/.config/bash/archcrafted.sh" ]] || source "$HOME/.config/bash/archcrafted.sh"
