# Key bindings (^T, ^R, Alt-C) and ** completion; loads after config.zsh so ^R is fzf's.
if (( $+commands[fzf] )); then
  source <(fzf --zsh)
fi
