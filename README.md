# Dotfiles

Deployed with GNU Stow. Run the setup script; it installs everything below (if missing), then stows the configs.

## Install

```bash
./setup.sh
```

**OR**

```fish
./setup.fish
```

`setup.sh` installs all required tools automatically (see below), then stows everything (`bash fish lazygit nvim opencode ripgrep sesh starship tmux yazi`). `setup.fish` only stows (`bash fish lazygit nvim sesh starship tmux`), assuming the tools are already installed. Both clone tpm if missing and download `package-version-server` into `~/.local/bin` (x86_64 only).

## Dependencies

### Required

| Tool | Used for |
| --- | --- |
| `stow` | deploying the configs |
| `git` | base VCS; also used by `vim.pack` and tpm |
| `jj` | working VCS overlay on top of git |
| `fish` | shell (required for `setup.fish`) |
| `tmux` | terminal multiplexer |
| `starship` | prompt (`config.fish` fails without it) |
| `zoxide` | directory jumping (`config.fish` fails without it) |
| `fzf` | fuzzy finder; used by fzf.fish and sesh |
| `sesh` | tmux session manager (needs tmux + fzf + zoxide) |
| `neovim` | editor; must be nightly (1.x APIs, native `vim.lsp.config`, `vim.pack`) |
| `ripgrep` | search; `RIPGREP_CONFIG_PATH` must point at `~/.ripgreprc` |
| `lazygit` | git TUI (`gg` alias/abbr) |
| `yazi` | file manager |
| `wl-clipboard` | tmux copy commands (`wl-copy`) |
| `fdfind` | `fd` alias in bash |
| `opencode` | AI assistant; tmux popups and a nvim plugin shell out to it |

Neovim and lazygit are built from local clones (`~/neovim` and `~/lazygit`, cloned by the script if missing). Neovim >= 0.13 also needs Zig 0.17.x to build the bundled libghostty-vt; `setup.sh` downloads it if missing. The manual commands below cover the rest.

### Installing the tools manually

System packages (Ubuntu/Debian):

```bash
sudo apt install stow git fish tmux ripgrep fzf fd-find wl-clipboard
```

Rust toolchain, then jj, starship, and zoxide (rustup itself is a one-liner from <https://rustup.rs>):

```bash
cargo install jj-cli starship zoxide
```

sesh (needs Go):

```bash
go install github.com/joshmedeski/sesh/v2@latest
```

yazi (needs the Rust toolchain; `--force` because the crate is a wrapper that pulls in both `yazi` and `ya`):

```bash
cargo install --force yazi-build
```

Alternatively grab the prebuilt binaries from the [yazi releases page](https://github.com/sxyazi/yazi/releases) and put them in `~/.local/bin`.

opencode (installs to `~/.opencode/bin`):

```bash
curl -fsSL https://opencode.ai/install | bash
```

neovim and lazygit, from local clones (neovim needs the build packages listed in `setup.sh`, plus Zig 0.17.x for the bundled libghostty-vt):

```bash
curl -fsSL https://ziglang.org/download/0.17.1/zig-x86_64-linux-0.17.1.tar.xz | tar -xJ -C ~
ln -sf ~/zig-x86_64-linux-0.17.1/zig ~/.local/bin/zig

git clone https://github.com/neovim/neovim ~/neovim
make -C ~/neovim
sudo make -C ~/neovim install

git clone https://github.com/jesseduffield/lazygit ~/lazygit
make -C ~/lazygit install
```

### Installed automatically

- **tpm** (tmux plugin manager): cloned by the setup scripts. Run `prefix + I` inside tmux to install the tmux plugins.
- **Neovim plugins**: fetched on first launch via `vim.pack`.
- **LSP servers and formatters**: mason.nvim installs clangd, ts_ls, vue_ls, lua_ls, phpactor, oxfmt, oxlint, stylua, php-cs-fixer, taplo, djlint, and others on first `nvim` start. Needs network and a C compiler for tree-sitter parsers.
- **package-version-server**: downloaded by the setup scripts (LSP for package.json versions, not on mason).

## .bashrc

`~/.bashrc` is not in this repo. Add this so ripgrep picks up the config:

```bash
export RIPGREP_CONFIG_PATH=$HOME/.ripgreprc
```

## Machine-specific bits

- `~/.config/sesh/sesh.toml` imports `~/.sesh.toml`; create that file with your session config.
- `~/.config/opencode/opencode.json` points at a local llama.cpp server and reads its key from `~/.secrets/strata-key`.
- `~/.secrets/strata-key` and `~/.sesh.toml` are user files; nothing in the repo provides them.