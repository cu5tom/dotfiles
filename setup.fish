#!/usr/bin/env fish

# Check if stow is installed
if command -v stow >/dev/null 2>&1; else
  sudo apt install stow
end

# Check if tmux-tpm is present
if test -e ~/.tmux/plugins/tpm/bin/install_plugins; else
  git clone https://github.com/tmux-tpm/tpm ~/.tmux/plugins/tpm
end

# Install package-version-server (LSP for package.json versions, not in mason)
if not command -q package-version-server; and test (uname -m) = x86_64
  curl -fsSL https://github.com/zed-industries/package-version-server/releases/latest/download/package-version-server-x86_64-unknown-linux-gnu.tar.gz |
    tar -xz -C ~/.local/bin package-version-server
end

stow -S bash fish lazygit nvim sesh starship tmux
