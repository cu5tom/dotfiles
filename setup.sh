#!/usr/bin/env bash
# Install all required tools (only the missing ones), then stow the configs.
# Safe to re-run.

set -euo pipefail

export PATH="$HOME/.local/bin:$HOME/go/bin:$HOME/.cargo/bin:$PATH"

NEOVIM_DIR="$HOME/neovim"
LAZYGIT_DIR="$HOME/lazygit"

# --- System packages ---
# g++/cmake/ninja/gettext/libtool are needed to compile neovim below.
sudo apt update
sudo apt install -y \
  stow git fish tmux ripgrep fzf fd-find wl-clipboard \
  cargo go \
  ninja-build cmake gettext libtool libtool-bin autoconf automake pkg-config g++ unzip

# --- Rust tools: jj, starship, zoxide ---
declare -A rust_crates=(
  [jj]=jj-cli
  [starship]=starship
  [zoxide]=zoxide
)
for tool in "${!rust_crates[@]}"; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    cargo install "${rust_crates[$tool]}"
  fi
done

# --- sesh (Go) ---
if ! command -v sesh >/dev/null 2>&1; then
  go install github.com/joshmedeski/sesh/v2@latest
fi
if ! command -v sesh >/dev/null 2>&1 && [ -x "$HOME/go/bin/sesh" ]; then
  mkdir -p "$HOME/.local/bin" && ln -sf "$HOME/go/bin/sesh" "$HOME/.local/bin/sesh"
fi

# --- yazi ---
if ! command -v yazi >/dev/null 2>&1; then
  cargo install --force yazi-build
fi

# --- opencode ---
if ! command -v opencode >/dev/null 2>&1; then
  curl -fsSL https://opencode.ai/install | bash
fi

# --- neovim (built from a local clone; master is nightly) ---
if ! command -v nvim >/dev/null 2>&1; then
  # zig: neovim >= 0.13 needs it to build the bundled libghostty-vt
  if ! command -v zig >/dev/null 2>&1; then
    ZIG_VERSION=0.17.1
    case "$(uname -m)" in
      x86_64) ZIG_URL="https://ziglang.org/download/$ZIG_VERSION/zig-x86_64-linux-$ZIG_VERSION.tar.xz" ;;
      aarch64) ZIG_URL="https://ziglang.org/download/$ZIG_VERSION/zig-aarch64-linux-$ZIG_VERSION.tar.xz" ;;
      *) echo "unsupported architecture for zig: $(uname -m)" >&2; exit 1 ;;
    esac
    curl -fsSL "$ZIG_URL" | tar -xJ -C "$HOME"
    mkdir -p "$HOME/.local/bin"
    ln -sf "$HOME/$(basename "$ZIG_URL" .tar.xz)/zig" "$HOME/.local/bin/zig"
  fi

  [ -d "$NEOVIM_DIR/.git" ] || git clone https://github.com/neovim/neovim "$NEOVIM_DIR"
  make -C "$NEOVIM_DIR"
  sudo make -C "$NEOVIM_DIR" install
fi

# --- lazygit (built from a local clone) ---
if ! command -v lazygit >/dev/null 2>&1; then
  [ -d "$LAZYGIT_DIR/.git" ] || git clone https://github.com/jesseduffield/lazygit "$LAZYGIT_DIR"
  make -C "$LAZYGIT_DIR" install
fi
if ! command -v lazygit >/dev/null 2>&1 && [ -x "$HOME/go/bin/lazygit" ]; then
  mkdir -p "$HOME/.local/bin" && ln -sf "$HOME/go/bin/lazygit" "$HOME/.local/bin/lazygit"
fi

# Check if tmux-tpm is present
if [ ! -f ~/.tmux/plugins/tpm/bin/install_plugins ]; then
  git clone https://github.com/tmux-tpm/tpm ~/.tmux/plugins/tpm
fi

# Install package-version-server (LSP for package.json versions, not in mason)
if ! command -v package-version-server >/dev/null 2>&1 && [ "$(uname -m)" = "x86_64" ]; then
  curl -fsSL https://github.com/zed-industries/package-version-server/releases/latest/download/package-version-server-x86_64-unknown-linux-gnu.tar.gz |
    tar -xz -C ~/.local/bin package-version-server
fi

stow -S bash fish lazygit nvim opencode ripgrep sesh starship tmux yazi