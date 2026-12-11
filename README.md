# dotfiles

Managed with [chezmoi](https://www.chezmoi.io/). Targets Fedora and macOS.

```sh
chezmoi init --apply jbergler/dotfiles
```

`init` asks for name, emails, and whether the machine is a work machine
(stored in `~/.config/chezmoi/chezmoi.toml`). The first `apply` installs packages
(dnf / `brew bundle` from `Brewfile`) and switches the login shell to zsh; both
need `sudo`/your password.

## Layout

- `home/` is the source state (`.chezmoiroot`); everything else in the repo is not
  applied.
- `home/.chezmoiexternal.toml.tmpl`: tmux/vim plugins and starship (Linux).
- `home/.chezmoiscripts/`: package install and `chsh`.
- Shell config: `~/.zshrc` loads `~/.config/zsh/path.zsh`, then
  `~/.config/zsh/conf.d/*.zsh`, then `compinit`, then `~/.config/zsh/completion.zsh`.
  Functions live in `~/.config/zsh/functions`, scripts in `~/.local/bin`.
- `home/dot_config/mise/config.toml`: global tool defaults for
  [mise](https://mise.jdx.dev/); projects override them with their own
  `mise.toml` / `.tool-versions`.
- Machine-local overrides: `~/.localrc` (zsh), `~/.gitconfig.local` (git).

## Daily use

```sh
chezmoi edit ~/.zshrc    # edit source by target path
chezmoi diff             # preview
chezmoi apply            # write
chezmoi cd               # shell in the source repo ($ZSH)
```

## Toolchains

mise is installed from the upstream COPR on Fedora and from the Brewfile on
macOS. Global defaults live in `~/.config/mise/config.toml`; add one with
`mise use -g node@24` and re-add it
(`chezmoi re-add ~/.config/mise/config.toml`).
