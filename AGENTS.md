# AGENTS.md

Dotfiles repo, deployed with GNU Stow. No build/test pipeline — "verification" means configs still parse/load (nvim starts, `fish -c`, `tmux -f`, etc.).

## Stow layout (easy to get wrong)

- `.stowrc` sets `--dotfiles`, so layout determines target:
  - `bash/.bashrc` -> `~/.bashrc` (dotfile sits directly in the package dir)
  - `<tool>/dot-config/<tool>/...` -> `~/.config/<tool>/...` (e.g. `nvim/dot-config/nvim/` -> `~/.config/nvim/`)
  - `ripgrep/.ripgreprc` -> `~/.ripgreprc`
- `.stowrc`/`.stow-local-ignore` exclude `.gitconfig`, `.jj`, `setup.*` — never stowed.
- Deploy: `./setup.sh` (stows `bash fish lazygit nvim opencode ripgrep sesh starship tmux yazi`) or `./setup.fish` (same minus `opencode ripgrep yazi`). If you add a new top-level tool dir, add it to BOTH scripts.

## Neovim — requires Neovim 1.x (nightly)

- Uses **native 1.x APIs**, NOT the stable/lazy.nvim way. Do not reintroduce lazy.nvim, `lazy-lock.json`, or `lspconfig`-style `require("lspconfig").X.setup()`:
  - Plugins: `vim.pack.add({...})` in `lua/pack.lua`, revisions pinned in `nvim-pack-lock.json`, feature configs in `plugin/*.lua` (numeric prefix = load order)
  - LSP: native `vim.lsp.config(name, {...})` in `plugin/40_lsp.lua`
  - `init.lua` loads `vim._core.ui2` (private 1.x API)
- Update plugins: `:lua vim.pack.update()` (no user-command wrapper; `core/usrcmd.lua` was removed on purpose).
- LSP servers/tools installed via mason.nvim; `ensure_installed` list in `plugin/40_lsp.lua` (includes oxfmt/oxlint/stylua/php-cs-fixer used for formatting).
- Lua lint: `selene --config nvim/dot-config/nvim/selene.toml <file>` (`std = "neovim"`, vim globals allowed).
- Leader key is Space; arrow keys intentionally disabled.

## Repo/VCS quirks

- Dual VCS: git is the base, Jujutsu (`.jj/`) is the working overlay — `jj` auto-imports git changes; keep commits git-compatible.
- tmux plugins (`tmux/dot-config/tmux/plugins/*`) are committed as git submodule entries **without a `.gitmodules`**; jj printing "ignoring git submodule" for them is expected. Install plugins with tpm inside tmux (prefix+I).
- The `test.*` files at repo root are tracked fixtures for exercising nvim LSP/formatters — do not delete or "clean up".
- `.gitignore` entry `tmux/.config/tmux/plugins` is stale (real path is `tmux/dot-config/tmux/plugins`); the plugins are tracked anyway.

## fish

- Plugins via fisher, but all vendored plugin files (fzf, nvm, autopair, done) are committed under `fish/dot-config/fish/` (`functions/`, `conf.d/`, `completions/`). `fish_plugins` and `fish_variables` are committed — edit them in place rather than relying on runtime state.
- `config.fish` expects `starship` and `zoxide` binaries; abbreviations (`t` = sesh connect via fzf, `gg` = lazygit) are defined there.

## ripgrep

- `ripgrep/.ripgreprc` forces `--no-ignore` (so `.gitignore` is NOT honored) and excludes `.git`, `.jj`, `node_modules`. `nvim/.rg` is a per-directory override (`--hidden`).

## opencode

- `opencode/` stows `~/.config/opencode/`: local llama.cpp provider in `opencode.json` plus skills under `skills/` (grill-me, grilling, unslop). `node_modules/`, `package.json`, lockfiles are committed for `@opencode-ai/plugin`.

## Conventions

- Default git branch: `master` (`init.defaultBranch = master` in `.gitconfig`).

## graphify

This project has a knowledge graph at graphify-out/ with god nodes, community structure, and cross-file relationships.

When the user types `/graphify`, use the installed graphify skill or instructions before doing anything else.

Rules:
- For codebase questions, first run `graphify query "<question>"` when graphify-out/graph.json exists. Use `graphify path "<A>" "<B>"` for relationships and `graphify explain "<concept>"` for focused concepts. These return a scoped subgraph, usually much smaller than GRAPH_REPORT.md or raw grep output.
- Dirty graphify-out/ files are expected after hooks or incremental updates; dirty graph files are not a reason to skip graphify. Only skip graphify if the task is about stale or incorrect graph output, or the user explicitly says not to use it.
- If graphify-out/wiki/index.md exists, use it for broad navigation instead of raw source browsing.
- Read graphify-out/GRAPH_REPORT.md only for broad architecture review or when query/path/explain do not surface enough context.
- After modifying code, run `graphify update .` to keep the graph current (AST-only, no API cost).
