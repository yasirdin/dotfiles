# dotfiles

macOS dotfiles with a unified Solarized setup across zsh, Alacritty, tmux, Amethyst, Neovim, Claude Code, and Antigravity (`agy`), automated via `Makefile`.

## Quick Start

```bash
make all
```

> On a fresh Mac, `make all` will exit early once to install Xcode Command Line Tools or Homebrew — re-run `make all` after each completes.

## Useful Targets

- `make symlink` — backs up existing non-symlink configs and links dotfiles + tmux/Claude scripts; creates `~/.zshrc.local` (`0600`) from `.zshrc.local.example`
- `make configure-claude` / `make configure-agy` — non-destructively merges tracked settings into local `settings.json` via `lib/merge-settings.jq`
- `make install-nvim-plugins` — restores pinned plugin versions from `nvim/lazy-lock.json` (pass `NVIM_UPDATE=1` to update)
- `make test` — runs the `bats-core` test suite in an isolated temp `$HOME` and tmux server
- `make verify` — checks symlinks, script syntax, Neovim modules, tmux plugins, and `jq`
- `make enable-key-repeat` — disables macOS press-and-hold and sets fast key repeat

## More Docs

- [claude/README.md](claude/README.md) — Claude Code status line, tmux usage bars, window markers, and session restore
- [agy/README.md](agy/README.md) — Antigravity (`agy`) status line, theme, tmux usage bars, and window markers
