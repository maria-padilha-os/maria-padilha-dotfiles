# zsh equivalents of the fish behaviour: inline history suggestions and the
# extra completion definitions shipped by zsh-completions.
fpath=(/usr/share/zsh/plugins/zsh-completions/src $fpath)

if [ -r /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]; then
    ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=8'
    source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
fi

autoload -Uz compinit
compinit -i

# Reuse the agent hypr/utils/ssh-agent.sh starts, so git and lazygit do not
# fall back to prompting for the key passphrase on every operation.
if [ -z "${SSH_AUTH_SOCK:-}" ] && [ -S "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/ssh-agent.sock" ]; then
    export SSH_AUTH_SOCK="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/ssh-agent.sock"
fi
