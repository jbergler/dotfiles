# matches case insensitive for lowercase
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'

# pasting with tabs doesn't perform completion
zstyle ':completion:*' insert-tab pending

if (( $+commands[sops] )); then
  source <(sops completion zsh)
fi

# mise's completion script defines _mise and calls compdef, so it needs compinit.
if (( $+commands[mise] )); then
  eval "$(mise completion zsh)"
fi
