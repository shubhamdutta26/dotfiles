#
# ~/.bashrc
#

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
alias grep='grep --color=auto'
PS1='[\u@\h \W]\$ '

# Optional ArchCrafted defaults, then portable and machine-specific overrides.
[[ ! -r "$HOME/.config/bash/archcrafted-defaults.sh" ]] || source "$HOME/.config/bash/archcrafted-defaults.sh"
[[ ! -r "$HOME/.config/bash/archcrafted.sh" ]] || source "$HOME/.config/bash/archcrafted.sh"
[[ ! -r "$HOME/.config/bash/personal.sh" ]] || source "$HOME/.config/bash/personal.sh"
[[ ! -r "$HOME/.config/bash/local.sh" ]] || source "$HOME/.config/bash/local.sh"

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
