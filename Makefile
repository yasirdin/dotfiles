SHELL := /bin/bash
REPO_DIR := $(CURDIR)

.PHONY: all check-prerequisites check-homebrew check-xcode check-jq backup symlink install-tmux \
        brew-update brew-installs brew-install-terraform brew-install-alacritty \
        brew-install-ripgrep-fzf brew-install-gh brew-install-node brew-install-nvim brew-install-fonts \
        brew-install-raycast brew-install-leader-key install-opencode install-claude-code install-oh-my-zsh \
        install-nvim-plugins install-python-linters turn-off-macos-dock-bounce enable-key-repeat \
        configure-claude configure-agy clean clean-nvim verify test

# Detect architecture: Apple Silicon vs Intel
UNAME_M := $(shell uname -m)
ifeq ($(UNAME_M),arm64)
    HOMEBREW_PREFIX := /opt/homebrew
else
    HOMEBREW_PREFIX := /usr/local
endif
export PATH := $(HOMEBREW_PREFIX)/bin:$(HOMEBREW_PREFIX)/sbin:$(PATH)

all: check-prerequisites brew-installs install-oh-my-zsh symlink install-tmux install-nvim-plugins install-python-linters install-opencode install-claude-code configure-claude configure-agy turn-off-macos-dock-bounce
	@echo "✓ Setup complete!"

check-prerequisites: check-xcode check-homebrew
	@mkdir -p ~/.config
	@echo "✓ Prerequisites satisfied"

check-xcode:
	@if ! xcode-select -p &>/dev/null; then \
		echo "Installing Xcode Command Line Tools..."; \
		xcode-select --install; \
		echo "Please re-run 'make all' after installation completes."; \
		exit 1; \
	fi
	@echo "✓ Xcode CLT installed"

check-homebrew:
	@if ! command -v brew &>/dev/null; then \
		echo "Installing Homebrew..."; \
		/bin/bash -c "$$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"; \
		echo "Please restart your terminal and re-run 'make all'"; \
		exit 1; \
	fi
	@echo "✓ Homebrew installed ($(HOMEBREW_PREFIX))"

check-jq:
	@command -v jq &>/dev/null || brew install jq

BACKUP_DIR := $(HOME)/.dotfiles_backup/$(shell date +%Y%m%d_%H%M%S)

# Move existing non-symlink configs out of the way before symlinking so
# `ln -sfn` never nests a symlink inside an existing real directory.
backup:
	@set -euo pipefail; \
	backed_up=0; \
	for f in ~/.zshrc ~/.tmux.conf ~/.amethyst.yml ~/.config/alacritty ~/.config/nvim ~/.claude/statusline.sh ~/.claude/themes/solarized-blend.json; do \
		if [ -e "$$f" ] && [ ! -L "$$f" ]; then \
			if [ "$$backed_up" -eq 0 ]; then \
				echo "Backing up existing configs to $(BACKUP_DIR)..."; \
				mkdir -p "$(BACKUP_DIR)"; \
				backed_up=1; \
			fi; \
			rel="$${f#$$HOME/}"; \
			mkdir -p "$(BACKUP_DIR)/$$(dirname "$$rel")"; \
			mv "$$f" "$(BACKUP_DIR)/$$rel"; \
			echo "  Moved $$f -> $(BACKUP_DIR)/$$rel"; \
		fi; \
	done; \
	if [ "$$backed_up" -eq 1 ]; then echo "✓ Backup complete"; fi

symlink: backup
	@echo "Creating symlinks..."
	@mkdir -p ~/.config ~/.claude ~/.claude/themes ~/.tmux
	ln -sf "$(REPO_DIR)/.zshrc" ~/.zshrc
	ln -sf "$(REPO_DIR)/.tmux.conf" ~/.tmux.conf
	ln -sfn "$(REPO_DIR)/alacritty" ~/.config/alacritty
	ln -sfn "$(REPO_DIR)/nvim" ~/.config/nvim
	ln -sf "$(REPO_DIR)/.amethyst.yml" ~/.amethyst.yml
	ln -sf "$(REPO_DIR)/claude/statusline.sh" ~/.claude/statusline.sh
	ln -sf "$(REPO_DIR)/claude/mark-blocked.sh" ~/.claude/mark-blocked.sh
	ln -sf "$(REPO_DIR)/claude/themes/solarized-blend.json" ~/.claude/themes/solarized-blend.json
	ln -sf "$(REPO_DIR)/tmux/status-right.sh" ~/.tmux/status-right.sh
	ln -sf "$(REPO_DIR)/tmux/claude-limits.sh" ~/.tmux/claude-limits.sh
	ln -sf "$(REPO_DIR)/tmux/agy-limits.sh" ~/.tmux/agy-limits.sh
	ln -sf "$(REPO_DIR)/tmux/show-copied-badge.sh" ~/.tmux/show-copied-badge.sh
	ln -sf "$(REPO_DIR)/tmux/claude-window-status.sh" ~/.tmux/claude-window-status.sh
	ln -sf "$(REPO_DIR)/tmux/agy-window-status.sh" ~/.tmux/agy-window-status.sh
	ln -sf "$(REPO_DIR)/tmux/ai-sessions.sh" ~/.tmux/ai-sessions.sh
	ln -sf "$(REPO_DIR)/tmux/jump-next-attention.sh" ~/.tmux/jump-next-attention.sh
	ln -sf "$(REPO_DIR)/tmux/save-ai-sessions.sh" ~/.tmux/save-ai-sessions.sh
	ln -sf "$(REPO_DIR)/tmux/save-claude-sessions.sh" ~/.tmux/save-claude-sessions.sh
	ln -sf "$(REPO_DIR)/tmux/save-agy-sessions.sh" ~/.tmux/save-agy-sessions.sh
	@if [ ! -f ~/.zshrc.local ]; then \
		install -m 600 "$(REPO_DIR)/.zshrc.local.example" ~/.zshrc.local; \
		echo "  Created ~/.zshrc.local (0600) from example — uncomment and fill in real secrets"; \
	fi
	@echo "✓ Symlinks created"

# settings.json holds account-specific secrets, so it isn't tracked; we merge
# only the sharable keys from settings.partial.json into it. See
# lib/merge-settings.jq for how hooks are preserved rather than replaced.
configure-claude: check-jq
	@echo "Configuring Claude Code (merging tracked prefs)..."
	@set -euo pipefail; \
	mkdir -p ~/.claude; \
	[ -s ~/.claude/settings.json ] || echo '{}' > ~/.claude/settings.json; \
	tmp=$$(mktemp ~/.claude/.settings.XXXXXX); \
	trap 'rm -f "$$tmp"' EXIT; \
	jq -s -f "$(REPO_DIR)/lib/merge-settings.jq" ~/.claude/settings.json "$(REPO_DIR)/claude/settings.partial.json" > "$$tmp"; \
	mv -f "$$tmp" ~/.claude/settings.json
	@echo "✓ Claude prefs merged from claude/settings.partial.json"

AGY_SETTINGS := $(HOME)/.gemini/antigravity-cli/settings.json
configure-agy: check-jq
	@set -euo pipefail; \
	if command -v agy &>/dev/null; then \
		mkdir -p "$(dir $(AGY_SETTINGS))themes"; \
		ln -sf "$(REPO_DIR)/agy/statusline.sh" "$(dir $(AGY_SETTINGS))statusline.sh"; \
		ln -sf "$(REPO_DIR)/agy/themes/solarized-blend.json" "$(dir $(AGY_SETTINGS))themes/solarized-blend.json"; \
		[ -s "$(AGY_SETTINGS)" ] || echo '{}' > "$(AGY_SETTINGS)"; \
		tmp=$$(mktemp "$(dir $(AGY_SETTINGS)).settings.XXXXXX"); \
		trap 'rm -f "$$tmp"' EXIT; \
		jq -s -f "$(REPO_DIR)/lib/merge-settings.jq" "$(AGY_SETTINGS)" "$(REPO_DIR)/agy/settings.partial.json" > "$$tmp"; \
		mv -f "$$tmp" "$(AGY_SETTINGS)"; \
		echo "✓ Antigravity prefs merged from agy/settings.partial.json"; \
	else \
		echo "- Antigravity (agy) not installed, skipping its settings"; \
	fi

install-tmux:
	@echo "Installing tmux and TPM..."
	@brew list tmux &>/dev/null || brew install tmux
	@if [ ! -d ~/.tmux/plugins/tpm ]; then \
		git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm; \
	fi
	@echo "Installing tmux plugins..."
	@TMUX_PLUGIN_MANAGER_PATH="$$HOME/.tmux/plugins" ~/.tmux/plugins/tpm/bin/install_plugins || true
	@echo "✓ Tmux and plugins installed"

brew-update:
	@echo "Updating Homebrew..."
	@brew update || true
	@echo "Upgrading existing packages..."
	@brew upgrade || true
	@echo "✓ Homebrew updated"

brew-install-terraform:
	@brew tap hashicorp/tap 2>/dev/null || true
	@brew list hashicorp/tap/terraform &>/dev/null || brew install hashicorp/tap/terraform || true
	@echo "✓ Terraform checked/installed"

# NOTE: the alacritty Homebrew cask was deprecated for macOS notarization
# (2026-09-01). Falls back gracefully if already installed or built from source.
brew-install-alacritty:
	@if command -v alacritty &>/dev/null || [ -d /Applications/Alacritty.app ]; then \
		echo "✓ Alacritty already installed"; \
	else \
		brew install --cask alacritty || echo "⚠️  Alacritty cask failed; install from source (cargo install alacritty) or GitHub release"; \
	fi

brew-install-ripgrep-fzf:
	@brew list fzf &>/dev/null || brew install fzf
	@if [ ! -f ~/.fzf.zsh ]; then \
		$(HOMEBREW_PREFIX)/opt/fzf/install --key-bindings --completion --no-update-rc --no-bash --no-fish; \
	fi
	@brew list ripgrep &>/dev/null || brew install ripgrep
	@echo "✓ fzf and ripgrep checked/installed"

brew-install-gh:
	@brew list gh &>/dev/null || brew install gh || true
	@echo "✓ GitHub CLI checked/installed"

brew-install-node:
	@brew list node &>/dev/null || brew install node
	@echo "✓ Node checked/installed"

brew-install-nvim:
	@brew list neovim &>/dev/null || brew install neovim
	@echo "✓ Neovim checked/installed"

brew-install-fonts:
	@brew list --cask font-iosevka-nerd-font &>/dev/null || brew install --cask font-iosevka-nerd-font || true
	@brew list --cask font-jetbrains-mono-nerd-font &>/dev/null || brew install --cask font-jetbrains-mono-nerd-font || true
	@echo "✓ Nerd Fonts checked/installed"

brew-install-raycast:
	@brew list --cask raycast &>/dev/null || brew install --cask raycast || true
	@echo "✓ Raycast checked/installed"

brew-install-leader-key:
	@brew list --cask leader-key &>/dev/null || brew install --cask leader-key || true
	@echo "✓ Leader Key checked/installed"

brew-installs: brew-update brew-install-fonts brew-install-terraform brew-install-alacritty brew-install-ripgrep-fzf brew-install-node brew-install-nvim brew-install-gh brew-install-raycast brew-install-leader-key
	@echo "✓ Brew packages installed"

install-opencode:
	@if [ ! -x ~/.opencode/bin/opencode ]; then \
		echo "Installing opencode..."; \
		curl -fsSL https://opencode.ai/install | bash -s -- --no-modify-path; \
	fi
	@echo "✓ opencode installed"
	@echo "⚠️  Run 'opencode auth login' to authenticate"

install-claude-code:
	@if ! command -v claude &>/dev/null; then \
		echo "Installing Claude Code..."; \
		npm install -g @anthropic-ai/claude-code; \
	fi
	@echo "✓ Claude Code installed"

install-oh-my-zsh:
	@if [ ! -d ~/.oh-my-zsh ]; then \
		echo "Installing Oh My Zsh..."; \
		RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"; \
	fi
	@echo "✓ Oh My Zsh installed"

# Set NVIM_UPDATE=1 to update plugins non-interactively; defaults to restoring
# the pinned versions from nvim/lazy-lock.json.
install-nvim-plugins:
	@choice="$${NVIM_UPDATE:+2}"; \
	if [ -z "$$choice" ] && [ -t 0 ]; then \
		echo "Neovim plugin installation:"; \
		echo "  [1] Install from lockfile (default, recommended)"; \
		echo "  [2] Update to latest versions"; \
		read -p "Choose [1/2]: " choice; \
	fi; \
	choice=$${choice:-1}; \
	if [ "$$choice" = "2" ]; then \
		echo "Updating plugins to latest versions..."; \
		nvim --headless "+Lazy! update" +qa; \
		echo "✓ Neovim plugins updated and lockfile regenerated"; \
	else \
		echo "Restoring plugins from lockfile..."; \
		nvim --headless "+Lazy! restore" +qa; \
		echo "✓ Neovim plugins restored from lockfile"; \
	fi

# Use pipx, not pip: Homebrew's Python is "externally managed" (PEP 668), so
# `pip install` fails with an externally-managed-environment error. pipx puts
# each CLI tool in its own venv and links the executables onto PATH
# (~/.local/bin is already added in .zshrc, so we skip `pipx ensurepath`).
install-python-linters:
	@echo "Installing Python linters..."
	@brew list pipx &>/dev/null || brew install pipx
	pipx install mypy || true
	pipx install flake8 || true
	pipx install ruff || true
	@echo "✓ Python linters installed"

turn-off-macos-dock-bounce:
	@if [ "$$(defaults read com.apple.dock no-bouncing 2>/dev/null || true)" != "1" ]; then \
		defaults write com.apple.dock no-bouncing -bool TRUE; \
		killall Dock; \
	fi

enable-key-repeat:
	defaults write NSGlobalDomain ApplePressAndHoldEnabled -bool false
	defaults write NSGlobalDomain KeyRepeat -int 2
	defaults write NSGlobalDomain InitialKeyRepeat -int 15
	@echo "✓ Key repeat enabled (restart apps to take effect)"

clean-nvim:
	@echo "Cleaning up Neovim data..."
	rm -rf ~/.local/share/nvim/site/pack/packer
	rm -rf ~/.local/share/nvim/lazy
	rm -rf ~/.local/state/nvim
	rm -rf ~/.cache/nvim
	@echo "✓ Neovim data cleaned"

clean: clean-nvim
	@echo "Cleaning up all generated files..."
	rm -rf ~/.tmux/plugins
	@echo "✓ Cleanup complete"

verify:
	@set -euo pipefail; \
	echo "Verifying setup..."; \
	fail=0; \
	for link in \
		~/.zshrc ~/.tmux.conf ~/.amethyst.yml ~/.config/alacritty ~/.config/nvim \
		~/.claude/statusline.sh ~/.claude/mark-blocked.sh ~/.claude/themes/solarized-blend.json \
		~/.tmux/status-right.sh ~/.tmux/claude-limits.sh ~/.tmux/agy-limits.sh \
		~/.tmux/show-copied-badge.sh ~/.tmux/claude-window-status.sh ~/.tmux/agy-window-status.sh \
		~/.tmux/ai-sessions.sh ~/.tmux/jump-next-attention.sh \
		~/.tmux/save-ai-sessions.sh ~/.tmux/save-claude-sessions.sh ~/.tmux/save-agy-sessions.sh; do \
		if [ -L "$$link" ] && [ -e "$$link" ]; then echo "✓ $$link: OK"; \
		else echo "✗ $$link: MISSING OR BROKEN"; fail=1; fi; \
	done; \
	for script in "$(REPO_DIR)"/lib/*.sh "$(REPO_DIR)"/claude/*.sh "$(REPO_DIR)"/agy/*.sh "$(REPO_DIR)"/tmux/*.sh; do \
		if bash -n "$$script"; then echo "✓ syntax $$script: OK"; \
		else echo "✗ syntax $$script: FAIL"; fail=1; fi; \
	done; \
	nvim --version | head -1; \
	for mod in lazy telescope Navigator mini.files neo-tree cmp; do \
		if nvim --headless -u ~/.config/nvim/init.lua -c "lua if not pcall(require, '$$mod') then vim.cmd('cq') end" -c 'qa' 2>/dev/null; then \
			echo "✓ nvim $$mod: OK"; \
		else \
			echo "✗ nvim $$mod: FAIL"; fail=1; \
		fi; \
	done; \
	tmux -V; \
	for plugin in vim-tmux-navigator tmux-resurrect tmux-continuum; do \
		if [ -d "$$HOME/.tmux/plugins/$$plugin" ]; then echo "✓ $$plugin: OK"; \
		else echo "✗ $$plugin: MISSING"; fail=1; fi; \
	done; \
	command -v jq &>/dev/null && echo "✓ jq: OK" || { echo "✗ jq: MISSING"; fail=1; }; \
	[ "$$fail" -eq 0 ] && echo "✓ Verification complete" || { echo "✗ Verification failed"; exit 1; }

test:
	@command -v bats &>/dev/null || { echo "bats-core not installed. Run: brew install bats-core" >&2; exit 1; }
	bats tests/
