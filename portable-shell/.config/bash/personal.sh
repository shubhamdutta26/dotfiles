# Portable interactive Bash settings. Source from ~/.bashrc.
# Quarto format flags are consumed here, not by Neovim. No qvim wrapper.
if [[ $- == *i* ]] && command -v nvim >/dev/null 2>&1; then
    if ! declare -F nvim >/dev/null && ! alias nvim >/dev/null 2>&1; then
        function nvim {
            local args=() quarto_type="" arg parse_options=1
            for arg in "$@"; do
                if (( parse_options )); then
                    case "$arg" in
                        --revealjs) quarto_type="revealjs"; continue ;;
                        --typst) quarto_type="typst"; continue ;;
                        --) parse_options=0 ;;
                    esac
                fi
                args+=("$arg")
            done
            if [[ -n "$quarto_type" ]]; then
                QUARTO_TYPE="$quarto_type" command nvim "${args[@]}"
            else
                command nvim "${args[@]}"
            fi
        }
    fi
fi
