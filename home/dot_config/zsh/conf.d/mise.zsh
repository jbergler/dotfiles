# mise manages per-project toolchains (installed via COPR on Fedora, Homebrew on
# macOS). Loaded before prompt.zsh so the mise hook refreshes the environment
# before starship renders the prompt.
if (( $+commands[mise] )); then
  eval "$(mise activate zsh)"
fi
