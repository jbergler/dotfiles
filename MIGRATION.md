# Migration: holman-style `~/co/dotfiles.current` → chezmoi

Source: `~/.local/share/chezmoi` (default). `.chezmoiroot` = `home`, so repo-level
files (this plan, README, Brewfile) never become targets.

Targets: Fedora 45 (this machine: bash login shell, no zsh/fzf/starship/lsd/delta,
nothing from the old repo linked into `$HOME`) and macOS.

## Status

- Phases 1–6 and 9 applied on `den` (Fedora). Verified: zsh config (extracted zsh 5.9.2
  in a PTY: no startup errors, PATH order, aliases, functions, fzf/starship bindings),
  git (work include, SSH signature verifies), ssh (`ssh -G`), tmux (config + TPM
  plugins installed), vim (pathogen bundles + dracula load).
- Phase 7 scripts pending: need `sudo`/password → run `chezmoi apply` in a terminal.
- Phase 8 (macOS extras) deferred. macOS templates rendered, not run on a Mac.
- Additions found while porting: `ruby` in the Fedora package list (`git-wtf`,
  `git-rank-contributors`); `git-copy-branch-name` uses `wl-copy` on linux.

## Principles

- No behaviour loss except the explicit drop list below. Fixes only where the old
  code is broken or a no-op.
- Nothing in `$HOME` may depend on the repo path at runtime. Old references to
  `~/co/dotfiles` / `$ZSH/...` become real target paths.
- Standard chezmoi naming (`dot_`, `private_`, `executable_`, `.tmpl`). Targets stay
  where the program conventionally reads them (`~/.gitconfig`, `~/.tmux.conf`,
  `~/.vimrc`, …); no XDG relocation.
- macOS is a supported target: every shared file works on both, with `.chezmoi.os`
  templates / `.chezmoiignore` for differences.
- Machine-local / tool-written state stays out of managed files
  (`~/.gitconfig.local`, `~/.localrc`).

## Phase 0 — scaffold (done)

- `chezmoi init` → git repo at `~/.local/share/chezmoi`, branch `main`.
- `.chezmoiroot` → `home/`.
- Removed the old `~/.config/chezmoi/chezmoi.toml` (only set `sourceDir=~/co/dotfiles`)
  and the empty `~/co/dotfiles`.

## Phase 1 — config template + data

`home/.chezmoi.toml.tmpl`, prompting once per machine (`promptStringOnce` /
`promptBoolOnce`):

| key | used by |
|---|---|
| `name`, `email` | gitconfig `[user]` |
| `workEmail` | `~/.config/git/work.config` (old `mongo.config`) |
| `work` (bool) | gates the `workstation` ssh host |

Signing key path from `{{ .chezmoi.homeDir }}/.ssh/id_ed25519.pub` (old file
hardcoded `/Users/jbergler`).

## Phase 2 — git

| old | new |
|---|---|
| `git/gitconfig.symlink` | `home/dot_gitconfig.tmpl` |
| `git/mongo.config` | `home/dot_config/git/work.config.tmpl`; the 4 `includeIf` blocks (10gen + wiredtiger, ssh + https) point at `~/.config/git/work.config` |
| `git/gitignore.symlink` | `home/dot_gitignore` (`core.excludesfile = ~/.gitignore` unchanged) |
| `ssh/ssh.symlink/allowed_signers` | `home/private_dot_ssh/allowed_signers.tmpl` |

Changes:
- `credential.helper = osxkeychain` only on darwin (never existed on linux).
- Add `gpg.ssh.allowedSignersFile = ~/.ssh/allowed_signers` (file existed but was
  never referenced). Add this machine's `id_ed25519.pub` to it.
- Aliases `promote`/`wtf`/`rank-contributors` pointed at `$ZSH/bin`; remove — git
  resolves `git-*` from `PATH`, and `~/.local/bin` is on `PATH` on both OSes (phase 3).
- `[maintenance] repo = …/co/dotfiles` → not managed; add
  `[include] path = ~/.gitconfig.local` last for machine state like this.
- Keep: delta sections (pager still commented out), lfs, everything else verbatim.
- Drop: `[hub]` (hub not installed anywhere).
- Delete this machine's existing `~/.gitconfig` (only `init.defaultBranch=main`,
  already in the new file) when applying.

## Phase 3 — zsh

Replace the `**/*.zsh` glob loader with explicit files, preserving its load order
(path files → everything else → `compinit` → completion files):

```
home/dot_zshrc.tmpl                    # loader below
home/dot_config/zsh/path.zsh.tmpl      # PATH/MANPATH, brew shellenv (darwin)
home/dot_config/zsh/conf.d/*.zsh       # everything else
home/dot_config/zsh/completion.zsh     # after compinit
home/dot_config/zsh/functions/         # c, _c, extract, gf, _git-rm (fpath + autoload)
home/dot_local/bin/executable_*        # from bin/
```

`dot_zshrc` keeps, in order: source `/etc/profile`; `export ZSH={{ .chezmoi.workingTree }}`
(so `cd $ZSH` still works); `PROJECTS=~/co`; source `~/.localrc`; path; conf.d;
`compinit` (once); completion.

Port verbatim:
- `system/_path.zsh`: `./bin`, `~/bin`, `/usr/local/bin`, `/usr/local/sbin` on PATH,
  `MANPATH`; `$ZSH/bin` → `~/.local/bin`.
- `python/path.zsh` (`~/.local/bin`), `go/goenv.zsh`, `kubectl.zsh` (krew, TALOSCONFIG),
  `homebrew/env.zsh` darwin branch (`brew shellenv`, zsh-completions FPATH,
  `HOMEBREW_*`).
- `config.zsh`: options, history (`HISTFILE=~/.zsh_history`, sizes), all bindkeys,
  `DEFAULT_USER`, `fpath`/autoload of functions.
- `completion.zsh` zstyles; `git/aliases.zsh` aliases + `gnb`/`checkoutbranch`;
  `tmux-env.zsh`; `window.zsh`; `ssh/defaults.zsh`;
  `system/env.zsh` (`EDITOR=vim`); `zsh/aliases.zsh` (`reload!`, `ls=lsd`);
  `prompt-starship.zsh`; `gpg.zsh` (`~/Dropbox/Keys/gpg` GNUPGHOME + `gpg-update-key`).
- Functions `c`, `_c`, `extract`, `gf`, `_git-rm`.

Fixes (no behaviour loss):
- fzf: replace vendored `fzf-completion.zsh`, `fzf-key-bindings.zsh` and committed
  binary `bin/Linux x86_64/fzf` with `source <(fzf --zsh)` from the package. Same keys
  (`^T`, `^R`, `Alt-C`, `**<Tab>`); newer fzf UI.
- `compinit` ran twice (zshrc + `homebrew/env.zsh`) → once.
- `sops` completion and `ls=lsd` guarded on the command existing.
- `pubkey`: `id_rsa` → `id_ed25519`; `pbcopy` on darwin, `wl-copy` on linux.
- `zle -N newtab` / `^[^N`: widget does not exist → removed.

Shell switch on Fedora: phase 7 scripts (`dnf install zsh fzf lsd …`, `chsh`).
Starship is not packaged by Fedora → `.chezmoiexternal` downloads the latest release
binary to `~/.local/bin/starship` (linux only; macOS uses the Brewfile).

## Phase 4 — ssh

`home/private_dot_ssh/config.tmpl` (never add keys or `known_hosts`).

- `ControlPath ~/.ssh/tmp/...` needs the dir → `home/private_dot_ssh/private_tmp/.keep`.
- OrbStack `Include` darwin-only.
- `workstation` host only when `work`; `steamdeck` kept; ControlMaster/AddKeysToAgent/
  IdentityFile verbatim.

## Phase 5 — tmux, vim, small configs

- tmux: `home/dot_tmux.conf` verbatim except dropping `xamut/tmux-spotify`.
  TPM via `home/.chezmoiexternal.toml` `git-repo` at `~/.tmux/plugins/tpm` (replaces
  submodule; path unchanged).
- vim: `home/dot_vimrc` verbatim (pathogen kept). Bundles via `.chezmoiexternal.toml`
  `git-repo` entries at the same paths `~/.vim/bundle/<name>`: vim-pathogen, ctrlp.vim,
  dracula (https instead of `git@`), nerdtree, syntastic (both at their current
  upstream URLs, `preservim/`, `vim-syntastic/`), vim-fugitive,
  vim-tmux-navigator.
- `home/dot_config/starship.toml`, `home/dot_config/yt-dlp/config` verbatim.
- psql: `home/dot_psqlrc` + `home/dot_psql/.keep` (HISTFILE dir).

## Phase 6 — bin → `home/dot_local/bin/`

Keep: `e`, `headers`, `git-all`, `git-amend`, `git-copy-branch-name` (used by `gcb`),
`git-credit`, `git-delete-local-merged`, `git-nuke`, `git-promote`,
`git-rank-contributors`, `git-track`, `git-undo`, `git-unpushed`, `git-unpushed-stat`,
`git-up`, `git-wtf`.

## Phase 7 — packages + bootstrap

- `home/.chezmoiscripts/run_onchange_before_10-packages.sh.tmpl`: dnf list on fedora,
  `brew bundle --file={{ .chezmoi.workingTree }}/Brewfile` on darwin.
- `run_once_after_20-chsh.sh.tmpl`: switch to zsh if not already (darwin: homebrew zsh +
  `/etc/shells`, as old `zsh/install.sh`).
- Move `Brewfile` to repo root.
- README: `chezmoi init --apply jbergler/<repo>`.

## Phase 8 — deferred macOS extras

Missing on macOS until ported (darwin-only via `home/.chezmoiignore`): Karabiner
(`~/.config/karabiner`), iTerm2 plist/colors, `osx/` defaults scripts, `bin/res`.

## Phase 9 — claude skills (optional)

Only `claude-statusbar` is authored; the other 23 entries are symlinks into
`~/.agents/skills` (absent here) from an external installer. Manage
`home/dot_claude/skills/claude-statusbar/` only.

## Dropped (agreed)

| item | reason |
|---|---|
| `gls` aliases `l`/`ll`/`la`, `LSCOLORS`/`CLICOLOR` | not wanted |
| rbenv init/completion, ruby aliases `sc`/`sg`/`sd`, `gemrc`, `irbrc` | not wanted |
| `tmux-spotify` plugin | not wanted |
| linuxbrew `shellenv` | not wanted |
| `todo`, `imgcat`, `search`, `movieme` | not wanted |
| `msrepro-4.4`, `msrepro-4.2` ssh hosts | ephemeral EC2 hosts |
| `zsh/build.sh`, zshrc `exec ~/local/bin/zsh` | hand-built zsh no longer used |
| `subl` | symlink to Sublime Text 2 (broken) |
| `sss` | rsyncs `~/.dotfiles` + `script/bootstrap` (gone) |
| `gitio` | git.io shut down |
| `set-defaults` | wraps `$ZSH/osx` (re-done in phase 8) |
| `cloudapp`, `mustacheme` | [INFERENCE] backing services gone |
| `_boom`, `_brew` completions | boom not installed; brew ships its own |
| `hub` alias, `grc.zsh` | tools not installed / not in Brewfile |
| `*.off` antigen/prompt files, `fpath.zsh` | never loaded / topic dirs gone |
| `alacritty.yml` | pre-0.13 YAML format, unused |
| `git/completion.zsh` | no-op: single-quoted `$(brew --prefix)` never expanded; zsh ships `_git` |

## Cutover

1. Per phase: `chezmoi diff`, `chezmoi apply -v`; checks: `zsh -n ~/.zshrc`,
   `zsh -i -c exit` (no errors), `git config --list --show-origin`,
   `ssh -G steamdeck`, `tmux source-file ~/.tmux.conf`, `vim +q`.
2. Fresh-machine test: `chezmoi init --apply` into a throwaway container/HOME.
3. Remote: decide between force-replacing `github.com/jbergler/dotfiles` history
   (archive old as a tag/branch first) or a new repo; then retire `dotfiles.current`.

## Open decisions (defaults chosen above)

- 1Password SSH agent vs GNOME agent (default: GNOME, no change)
- Remote strategy (default: reuse `jbergler/dotfiles`, tag old history `holman-final`)
