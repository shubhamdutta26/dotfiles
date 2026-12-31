# Sourced by ArchCrafted from interactive Bash. Leave user overrides alone.
[[ $- == *i* ]] || return 0
command -v nvim >/dev/null 2>&1 || return 0
if declare -F nvim >/dev/null || alias nvim >/dev/null 2>&1; then
    return 0
fi

function nvim {
    local arg format=''
    local -a args=()
    while (( $# )); do
        arg=$1
        shift
        case "$arg" in
            --revealjs|--typst) format=${arg#--} ;;
            --) args+=(-- "$@"); break ;;
            *) args+=("$arg") ;;
        esac
    done
    if [[ -n $format ]]; then
        QUARTO_TYPE="$format" command nvim "${args[@]}"
    else
        command nvim "${args[@]}"
    fi
}
