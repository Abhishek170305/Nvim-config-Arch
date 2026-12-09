# Neovim Configuration Manual & Maintenance Handbook

A modular, portable **Neovim 0.12+** configuration built for **Arch Linux** using Neovim's native **`vim.pack`** plugin manager, the **`mini.nvim`** ecosystem, native **`vim.lsp`**, **`nvim-treesitter`** (`main` branch), and a self-contained `lua/productivity/` suite.

> **Important:** Make sure there is no personal data, machine-specific path, or credential anywhere in this repository before pushing to a public remote. All examples in this handbook use generic placeholders such as `<your-username>`, `<your-repo-url>`, and `~/Projects/...`.

---

## Table of Contents

1. [Project Overview](#1-project-overview)
2. [Feature & Module Overview](#2-feature--module-overview)
3. [Complete Installation Guide (Arch Linux)](#3-complete-installation-guide-arch-linux)
4. [New Device Setup](#4-new-device-setup)
5. [Complete Keyboard Shortcut Reference](#5-complete-keyboard-shortcut-reference)
6. [MiniFiles Guide](#6-minifiles-guide)
7. [Competitive Programming / C++ Guide](#7-competitive-programming--c-guide)
8. [Language-Specific Setup](#8-language-specific-setup)
9. [LSP, Mason, and Formatter Guide](#9-lsp-mason-and-formatter-guide)
10. [Plugin Management (`vim.pack`)](#10-plugin-management-vimpack)
11. [Git Workflow](#11-git-workflow)
12. [Troubleshooting Handbook](#12-troubleshooting-handbook)
13. [Backup and Recovery](#13-backup-and-recovery)
14. [Customization Guide](#14-customization-guide)
15. [Maintenance Checklist](#15-maintenance-checklist)

---

## 1. Project Overview

### What This Configuration Provides

This configuration turns stock Neovim 0.12 into a fast, keyboard-driven IDE without relying on third-party plugin managers (no `lazy.nvim`, no `packer.nvim`). Everything loads cleanly from [`init.lua`](init.lua):

1. [`vim._core.ui2`](init.lua#L1) — Enables Neovim 0.12's experimental UI2 message/cmdline interface.
2. [`lua/options.lua`](lua/options.lua) — Core editor behavior (relative line numbers, 4-space indentation, persistent undo in `stdpath("data") .. "/undodir"`, `unnamedplus` clipboard, yank highlighting via `vim.hl.on_yank()`).
3. [`lua/keymaps.lua`](lua/keymaps.lua) — Base navigation, editing, `<leader>` (`<Space>`) mappings, `:restart`, and Neovim 0.12's built-in `nvim.undotree`.
4. [`lua/commands.lua`](lua/commands.lua) — Helper user commands `:PackAdd`, `:PackDel`, and `:PackUpdate` wrapping `vim.pack`.
5. [`lua/pack.lua`](lua/pack.lua) — Native `vim.pack.add()` plugin declarations and `mini.nvim` core setup (`mini.files`, `mini.notify`, `mini.cmdline`, `mini.surround`, `mini.pick`, `mini.extra`, `mini.completion`, `mini.snippets`, `mini.diff`) plus `vim-fugitive` mappings.
6. [`lua/treesitter.lua`](lua/treesitter.lua) — `nvim-treesitter` (`main` branch) parser installation and automatic `FileType` highlighting via `vim.treesitter.start`.
7. [`lua/lsp.lua`](lua/lsp.lua) — `mason.nvim` initialization, global `mini.completion` LSP capabilities, base LSP keymaps, `lua_ls` configuration, and unconditional activation of `lua_ls`, `marksman`, `gopls`, and `rust_analyzer`.
8. [`lua/productivity/`](lua/productivity/init.lua) — Nine modular productivity extensions (`finder`, `terminal`, `editing`, `quickfix`, `formatting`, `folding`, `git`, `lsp_extra`, `session`).
9. [`vim.cmd.colorscheme("moonfly")`](init.lua#L13) — Applies the `moonfly` colorscheme.

### Installed Plugins (`lua/pack.lua` & `nvim-pack-lock.json`)

| Plugin | Source Repository | Role |
| :--- | :--- | :--- |
| `vim-moonfly-colors` | `https://github.com/bluz71/vim-moonfly-colors` | Active colorscheme (`moonfly`) |
| `mini.nvim` | `https://github.com/nvim-mini/mini.nvim` | `mini.files`, `mini.notify`, `mini.cmdline`, `mini.surround`, `mini.pick`, `mini.extra`, `mini.completion`, `mini.snippets`, `mini.diff`, `mini.ai`, `mini.pairs`, `mini.sessions` |
| `friendly-snippets` | `https://github.com/rafamadriz/friendly-snippets` | Multi-language snippet collection loaded by `mini.snippets` |
| `nvim-treesitter` (`main` branch) | `https://github.com/nvim-treesitter/nvim-treesitter` | Parser installation (`ensure_installed` for 23 languages) |
| `nvim-lspconfig` | `https://github.com/neovim/nvim-lspconfig` | Upstream LSP server definitions consumed by `vim.lsp.config` / `vim.lsp.enable` |
| `mason.nvim` | `https://github.com/mason-org/mason.nvim` | Interactive installer for LSP servers, formatters, and linters (`:Mason`) |
| `vim-fugitive` | `https://github.com/tpope/vim-fugitive` | Full-featured Git integration (`:Git`, `:Gvdiffsplit`) |

### Supported Languages & Workflows

| Workflow / Language | Treesitter Parser | LSP Configured | Formatter Configured (`<leader>f`) |
| :--- | :--- | :--- | :--- |
| **C / C++ / Competitive Programming** | `c`, `cpp` | `clangd` (auto-enabled if installed) | `clang-format` (supports range) |
| **Java / Spring Boot** | `java` | `jdtls` (auto-enabled if installed) | `google-java-format` (supports range) |
| **Python** | `python` | `basedpyright` (preferred) or `pyright` (auto-enabled if installed) | `ruff` (full buffer only) |
| **SQL** | `sql` | `sqls` (preferred) or `sqlls` (auto-enabled if installed) | `sqlfluff`, `sqlfmt`, or `pg_format` |
| **Lua (Neovim config)** | `lua` | `lua_ls` (always enabled) | `stylua` |
| **Markdown / Docs** | `markdown`, `markdown_inline` | `marksman` (always enabled) | `prettier` |
| **Go** | `go` | `gopls` (always enabled) | LSP fallback (`gopls`) |
| **Rust** | `rust` | `rust_analyzer` (always enabled) | LSP fallback (`rust_analyzer`) |
| **Web (JS / TS / TSX / HTML / CSS / JSON / YAML)** | `javascript`, `typescript`, `tsx`, `html`, `css`, `json`, `yaml` | *Not enabled by default* (add `ts_ls` etc. if needed) | `prettier` |
| **Infra / Shell / Config** | `bash`, `http`, `dockerfile`, `toml`, `vim`, `vimdoc` | *None configured* | *None configured* |

### Design Principles

- **Native 0.12 APIs first:** Uses `vim.pack`, `vim.lsp.config`/`vim.lsp.enable`, `vim.treesitter.start`, `vim.hl.on_yank`, `vim.system`, `vim.fs.root`, `vim._core.ui2`, and `nvim.undotree`.
- **Safe formatting:** Dedicated CLI formatters run via `vim.system` and never touch the buffer if the command fails or outputs nothing. Format-on-save is **OFF by default**. Visual selections refuse to silently reformat the entire file if the chosen formatter lacks range support.
- **Non-destructive sessions:** `autoread = false` prevents loading broken sessions automatically, terminal buffers are excluded via `sessionoptions`, and live buffers are never wiped before saving or restoring.
- **Graceful tool detection:** Optional LSP servers (`clangd`, `jdtls`, `basedpyright`, `pyright`, `sqls`, `sqlls`) are only enabled when their executable exists in `PATH` (including Mason's `bin/` directory).
- **Keymap preservation:** Existing mappings in `lua/keymaps.lua`, `lua/pack.lua`, and `lua/lsp.lua` are retained alongside the `<leader>p`, `<leader>t`, `<leader>e`, `<leader>q`, `<leader>g`, `<leader>l`, `<leader>z`, and `<leader>S` namespaces.

### Compatibility & Requirements

- **Neovim:** `>= 0.12.0` (developed and verified against **Neovim 0.12.7**). Older versions (0.10 / 0.11) lack `vim.pack`, `vim._core.ui2`, `:restart`, and `nvim.undotree`.
- **OS:** Arch Linux (commands below target `pacman`, AUR, `pipx`, `npm`, `go`, and `:Mason`).
- **Hard runtime dependencies:**
  - `git` (required by `vim.pack`, `mini.diff`, `vim-fugitive`, `finder`)
  - `tree-sitter-cli` (`>= 0.26.1`, hard requirement of `nvim-treesitter` `main` branch)
  - C compiler (`gcc` or `clang`), `tar`, and `curl` (required to compile Treesitter parsers)
  - `unzip` (required by Mason for extracting downloaded archives)
  - `ripgrep` (`rg`) and `fd` (used by `mini.pick` and `productivity.finder`)
  - Clipboard provider for `unnamedplus` (`wl-clipboard` on Wayland, or `xclip` / `xsel` on X11)
  - A **Nerd Font** in your terminal emulator for crisp icons (optional but recommended)

---

## 2. Feature & Module Overview

> **Note:** No screenshot image files exist in this repository yet, so no fake image links are included below.

### Repository Layout

```text
~/.config/nvim/
├── init.lua                        # Entrypoint: UI2, core modules, productivity.setup(), moonfly theme
├── nvim-pack-lock.json             # Pinned Git revisions for all 7 vim.pack plugins (keep tracked!)
├── .gitignore                      # Ignores logs, swap/temp files, local Session.vim, and secrets
├── README.md                       # This handbook
└── lua/
    ├── options.lua                 # Editor options, persistent undo, clipboard, TextYankPost highlight
    ├── keymaps.lua                 # Leader (<Space>), core navigation/editing, :restart, nvim.undotree
    ├── commands.lua                # :PackAdd, :PackDel, :PackUpdate user commands
    ├── pack.lua                    # vim.pack.add() + mini.* plugins + fugitive mappings
    ├── treesitter.lua              # nvim-treesitter parser installs + FileType start autocmd
    ├── lsp.lua                     # mason.nvim setup + base LSP keymaps + lua_ls/marksman/gopls/rust_analyzer
    └── productivity/
        ├── init.lua                # Module orchestrator + :ProductivityHealth
        ├── finder.lua              # Project-root MiniPick/MiniExtra file, grep, buffer, recent & git pickers
        ├── terminal.lua            # Split terminals at project root, terminal picker, safe close prompt
        ├── editing.lua             # mini.ai, mini.pairs, reindent, trim whitespace, copy path, guide
        ├── quickfix.lua            # Quickfix & location-list toggles, diagnostics export, item removal
        ├── formatting.lua          # Safe CLI-first formatter + single-client LSP fallback + format-on-save
        ├── folding.lua             # Treesitter folding with large-file (100 KB / 1 MB) fallbacks
        ├── git.lua                 # mini.diff hunk preview/stage/reset/qf, Git pickers, git blame line
        ├── lsp_extra.lua           # Optional LSP auto-enablement, diagnostic config, LSP pickers
        └── session.lua             # Project-scoped mini.sessions save/load/pick/delete
```

---

## 3. Complete Installation Guide (Arch Linux)

### Quick Install

If you already have a working Arch Linux desktop and just want the core setup fast:

```bash
# 1. Back up any existing Neovim config (safe, non-destructive)
[ -e ~/.config/nvim ] && mv ~/.config/nvim ~/.config/nvim.backup.$(date +%Y%m%d-%H%M%S)

# 2. Install Neovim and core dependencies from Arch official repos
sudo pacman -S --needed neovim git ripgrep fd unzip tar curl base-devel tree-sitter-cli clang

# 3. Clone this repository
git clone <your-repo-url> ~/.config/nvim

# 4. Start Neovim (vim.pack installs plugins from nvim-pack-lock.json; Treesitter compiles parsers)
nvim
```

---

### Full Step-by-Step Installation

#### Step 1: Back Up Your Existing Configuration Safely

Never overwrite an existing configuration without a backup. If you also want a clean plugin/state slate, back up `~/.local/share/nvim` and `~/.local/state/nvim` as well:

```bash
TS=$(date +%Y%m%d-%H%M%S)
[ -e ~/.config/nvim ] && cp -a ~/.config/nvim ~/.config/nvim.backup.$TS
[ -e ~/.local/share/nvim ] && cp -a ~/.local/share/nvim ~/.local/share/nvim.backup.$TS
[ -e ~/.local/state/nvim ] && cp -a ~/.local/state/nvim ~/.local/state/nvim.backup.$TS
```

Then remove or move aside the active `~/.config/nvim` directory before cloning:

```bash
[ -e ~/.config/nvim ] && rm -rf ~/.config/nvim
```

*(If something fails later, see [Backup and Recovery](#13-backup-and-recovery) to restore immediately.)*

#### Step 2: Install Core System Packages (`pacman`)

All of the following exist in the official Arch Linux repositories (`core` / `extra`):

```bash
sudo pacman -S --needed \
  neovim \
  git \
  ripgrep \
  fd \
  unzip \
  tar \
  curl \
  base-devel \
  tree-sitter-cli
```

Also install a system clipboard helper so `vim.opt.clipboard:append("unnamedplus")` works with your display server:

```bash
# Wayland:
sudo pacman -S --needed wl-clipboard

# X11:
sudo pacman -S --needed xclip
```

Verify Neovim is `0.12.0` or newer:

```bash
nvim --version | head -n 2
```

#### Step 3: Install Language Toolchains by Category

Install only the languages you actually use, or let `:Mason` manage language servers and formatters later.

##### A. Official Arch Packages (`pacman`)

| Purpose | Package(s) | Notes |
| :--- | :--- | :--- |
| **C / C++** | `gcc`, `clang` | `clang` includes both `clangd` and `clang-format` |
| **Python** | `python`, `python-pipx`, `ruff`, `pyright` | `ruff` formats Python; `pyright` provides LSP if `basedpyright` is absent |
| **Java** | `jdk-openjdk`, `maven`, `gradle` | Provides `java`, `javac`, `JAVA_HOME` tools, Maven, and Gradle |
| **SQL** | `sqlfluff` | SQL formatter (`sqlfluff` in `extra`) |
| **Lua** | `lua-language-server`, `stylua` | `lua_ls` LSP + `stylua` formatter |
| **JavaScript / TypeScript / Web** | `nodejs`, `npm`, `prettier`, `typescript-language-server` | `prettier` formats JS/TS/JSON/HTML/CSS/YAML/Markdown |
| **Markdown** | `marksman` | Markdown LSP (`marksman` always enabled in `lua/lsp.lua`) |
| **Go** | `go`, `gopls` | Go compiler/toolchain + `gopls` LSP |
| **Rust** | `rust`, `rust-analyzer` | `rust` includes `rustc`, `cargo`, and `rustfmt` (or use `rustup`) |
| **Security audit** | `gitleaks` | Secret scanner for pre-push checks |

Example for C++, Java, Python, Lua, and SQL core tools via `pacman`:

```bash
sudo pacman -S --needed \
  gcc clang \
  python python-pipx ruff \
  jdk-openjdk maven gradle \
  lua-language-server stylua \
  marksman \
  sqlfluff \
  gitleaks
```

##### B. AUR Packages (`yay` / `paru`)

These tools are in the Arch User Repository (AUR) rather than official `extra` repos:

| Tool | AUR Package Name | Used For |
| :--- | :--- | :--- |
| `jdtls` | `jdtls` | Eclipse JDT Language Server (Java / Spring Boot) |
| `google-java-format` | `google-java-format` (or `google-java-format-git`) | Java formatting (`<leader>f`) |
| `basedpyright` | `basedpyright` (or `basedpyright-bin`) | Preferred Python type-checking LSP |
| `sqls` | `sqls` | Preferred SQL language server |

Example using `paru` (or replace `paru` with `yay`):

```bash
paru -S --needed jdtls google-java-format basedpyright sqls
```

##### C. `pipx` Tools (Isolated Python CLI Tools)

If you prefer newer upstream releases than Arch repos or want isolated Python tools:

```bash
pipx install ruff
pipx install sqlfluff
pipx install sqlfmt       # optional fallback SQL formatter
pipx install basedpyright # optional alternative to AUR package
```

Ensure `~/.local/bin` is in your shell `PATH`.

##### D. `npm` Tools

If you prefer Node-managed packages (avoid global `sudo npm -g` if your npm prefix is root-owned; configure a user prefix or use `:Mason`):

```bash
npm install -g prettier typescript typescript-language-server sql-language-server
```

##### E. `go install` Tools

If `go` is installed and `~/go/bin` is in your `PATH`:

```bash
go install golang.org/x/tools/gopls@latest
go install github.com/sqls-server/sqls@latest
```

##### F. Mason-Managed Tools (`:Mason`)

`mason.nvim` is configured in [`lua/lsp.lua`](lua/lsp.lua#L1) and automatically prepends `~/.local/share/nvim/mason/bin` to Neovim's `PATH`. You can install any supported server/formatter interactively inside Neovim with `:Mason` instead of AUR or `npm`:

- LSP servers: `clangd`, `jdtls`, `basedpyright` / `pyright`, `sqls` / `sqlls`, `lua-language-server`, `marksman`, `gopls`, `rust-analyzer`, `typescript-language-server`
- Formatters: `clang-format`, `google-java-format`, `ruff`, `stylua`, `prettier`, `sqlfluff` / `sqlfmt`

##### G. Manual Installation

If you avoid AUR and Mason for Java tools:
- **Eclipse `jdtls`:** Download a milestone tarball from Eclipse JDT.LS downloads, extract it to `~/.local/share/jdtls/`, and place a wrapper script named `jdtls` in `~/.local/bin/`.
- **`google-java-format`:** Download `google-java-format-<version>-all-deps.jar` from GitHub Releases and create `~/.local/bin/google-java-format` containing `exec java -jar /path/to/google-java-format-all-deps.jar "$@"`.

#### Step 4: Clone and Launch for the First Time

```bash
git clone <your-repo-url> ~/.config/nvim
nvim
```

What happens on first launch:
1. `lua/pack.lua` calls `vim.pack.add(...)`. `vim.pack` reads [`nvim-pack-lock.json`](nvim-pack-lock.json) and clones all 7 plugins at their exact pinned commits into `~/.local/share/nvim/site/pack/core/opt/`.
2. `lua/treesitter.lua` invokes `treesitter.install(ensure_installed)` to download and compile the 23 configured language parsers (requires internet, `tree-sitter-cli`, `tar`, `curl`, and `gcc`/`clang`).
3. Wait for parser compilation/notifications to finish, then restart Neovim (`<leader>re` or `:restart`).

#### Step 5: Verify the Installation

Run the following inside Neovim:

```vim
:messages
:ProductivityHealth
:LspExtraStatus
:FormatInfo
:checkhealth
```

Verify:
- `:ProductivityHealth` shows all 9 modules (`finder`, `terminal`, `editing`, `quickfix`, `formatting`, `folding`, `git`, `lsp_extra`, `session`) as `loaded`.
- `:checkhealth vim.pack` and `:checkhealth nvim-treesitter` report no critical errors.
- `git -C ~/.config/nvim status` shows a clean working tree (plugins live outside `~/.config/nvim` in `~/.local/share/nvim`).

---

## 4. New Device Setup

When setting up a brand-new Arch Linux laptop from scratch:

1. **Install system dependencies:**
   ```bash
   sudo pacman -S --needed neovim git ripgrep fd unzip tar curl base-devel tree-sitter-cli wl-clipboard
   ```
2. **Clone this repository:**
   ```bash
   git clone <your-repo-url> ~/.config/nvim
   ```
3. **Install your language tools** (via `pacman`, AUR, `pipx`, `npm`, `go`, or `:Mason` after starting Neovim).
4. **Start Neovim:**
   ```bash
   nvim
   ```
   `vim.pack` automatically clones the plugins listed in `lua/pack.lua` at the exact commits recorded in [`nvim-pack-lock.json`](nvim-pack-lock.json).
5. **Restart once** (`<leader>re` or `:restart`) after initial plugin/Treesitter installation completes.
6. **Verify every subsystem:**
   - **Lockfile:** Run `git -C ~/.config/nvim diff -- nvim-pack-lock.json` (should be empty unless you intentionally added/updated plugins).
   - **Installed plugins:** `:lua vim.pack.update(nil, { offline = true })` (or inspect `~/.local/share/nvim/site/pack/core/opt/`).
   - **LSP servers:** Open a source file and run `:LspExtraStatus` and `:checkhealth vim.lsp`.
   - **Formatters:** Open a source file and run `:FormatInfo`.
   - **Treesitter parsers:** Run `:checkhealth nvim-treesitter` or `:lua =vim.treesitter.language.inspect("cpp")`.
   - **External commands:** Run `:ProductivityHealth` to see `installed` vs `missing` for all 17 tracked CLI binaries.

### What Is Synced via Git vs. What Remains Local

| Synced in Git (`~/.config/nvim/`) | Kept Local Only (Never Committed) |
| :--- | :--- |
| `init.lua` | `~/.local/share/nvim/site/pack/core/opt/*` (cloned plugins) |
| `lua/**/*.lua` | `~/.local/share/nvim/mason/` (Mason-installed tools) |
| `nvim-pack-lock.json` (plugin lockfile) | `~/.local/share/nvim/undodir/` (undo history) |
| `.gitignore` | `~/.local/share/nvim/sessions/` (saved project sessions) |
| `README.md` | `~/.local/state/nvim/` (ShaDa, logs, `nvim-pack.log`) |
| | `nvim.log`, `Session.vim`, `.env`, local DB configs (`sqls`) |

---

## 5. Complete Keyboard Shortcut Reference

> **Leader Key:** `<Space>` (`vim.g.mapleader = " "` in [`lua/keymaps.lua`](lua/keymaps.lua#L1)).
>
> All mappings below were extracted directly from the repository source files. Where Neovim 0.12 or a configured `mini.*` plugin provides built-in defaults that are active in this setup, they are explicitly labeled **Built-in / Plugin default**.

### A. General Editor Navigation

| Key | Mode | Action / Source | Practical Explanation |
| :--- | :--- | :--- | :--- |
| `<C-d>` | `n` | `<C-d>zz` ([`keymaps.lua`](lua/keymaps.lua#L18)) | Scroll half-page down and center cursor |
| `<C-u>` | `n` | `<C-u>zz` ([`keymaps.lua`](lua/keymaps.lua#L19)) | Scroll half-page up and center cursor |
| `n` | `n` | `nzzzv` ([`keymaps.lua`](lua/keymaps.lua#L21)) | Next search match, centered, open folds |
| `N` | `n` | `Nzzzv` ([`keymaps.lua`](lua/keymaps.lua#L22)) | Previous search match, centered, open folds |
| `<C-c>` | `n` | `:nohl<CR>` ([`keymaps.lua`](lua/keymaps.lua#L8)) | Clear search highlight |
| `<C-c>` | `i` | `<Esc>` ([`keymaps.lua`](lua/keymaps.lua#L7)) | Exit Insert mode (also stops active `mini.snippets` session) |
| `<leader>re` | `n` | `:restart` ([`keymaps.lua`](lua/keymaps.lua#L27)) | Restart Neovim cleanly (Neovim 0.12) |
| `<leader>u` | `n` | `packadd nvim.undotree` + `open()` ([`keymaps.lua`](lua/keymaps.lua#L30-L33)) | Toggle Neovim 0.12 built-in Undotree |
| `<leader>X` | `n` | `!chmod +x %` ([`keymaps.lua`](lua/keymaps.lua#L25)) | Mark current file executable |

### B. File Navigation and MiniFiles

| Key | Mode | Action / Source | Practical Explanation |
| :--- | :--- | :--- | :--- |
| `-` | `n` | `MiniFiles.open()` ([`pack.lua`](lua/pack.lua#L22)) | Open/toggle MiniFiles explorer in current working directory |
| `<leader>-` | `n` | `MiniFiles.open(buf, false)` + `reveal_cwd()` ([`pack.lua`](lua/pack.lua#L23-L26)) | Open MiniFiles focused on the current buffer's file |
| `<CR>` | `n` (MiniFiles) | `go_in` ([`pack.lua`](lua/pack.lua#L15)) | Enter directory or open file in window |
| `L` | `n` (MiniFiles) | `go_in_plus` ([`pack.lua`](lua/pack.lua#L16)) | Enter directory or open file and close explorer |
| `_` | `n` (MiniFiles) | `go_out` ([`pack.lua`](lua/pack.lua#L17)) | Go to parent directory |
| `H` | `n` (MiniFiles) | `go_out_plus` ([`pack.lua`](lua/pack.lua#L18)) | Go to parent directory and trim right preview columns |
| `=` | `n` (MiniFiles) | `synchronize` (*Plugin default*) | Apply/confirm filesystem edits (create, rename, delete, move) |
| `q` | `n` (MiniFiles) | `close` (*Plugin default*) | Close MiniFiles |
| `g?` | `n` (MiniFiles) | `show_help` (*Plugin default*) | Show all MiniFiles mappings inside the buffer |
| `m` / `'` | `n` (MiniFiles) | `mark_set` / `mark_goto` (*Plugin default*) | Set (`m<char>`) or jump (`'<char>`) to a directory bookmark |
| `<BS>` / `@` | `n` (MiniFiles) | `reset` / `reveal_cwd` (*Plugin default*) | Reset view / reveal current working directory |
| `<` / `>` | `n` (MiniFiles) | `trim_left` / `trim_right` (*Plugin default*) | Trim visible explorer columns left or right |

### C. MiniPick and Search

| Key | Mode | Action / Source | Practical Explanation |
| :--- | :--- | :--- | :--- |
| `<leader>pf` | `n` | `MiniPick.builtin.files()` ([`pack.lua`](lua/pack.lua#L62)) | Fuzzy-find files in Neovim's current working directory |
| `<leader>pF` | `n` | `finder.files_hidden()` ([`finder.lua`](lua/productivity/finder.lua#L391)) | Find project files including hidden dotfiles (excludes build dirs via `rg`/`fd`) |
| `<leader>pg` | `n` | `finder.grep_live(false)` ([`finder.lua`](lua/productivity/finder.lua#L392-L394)) | Live grep across detected project root |
| `<leader>pG` | `n` | `finder.grep_live(true)` ([`finder.lua`](lua/productivity/finder.lua#L395-L397)) | Live grep across project root with build/artifact excludes |
| `<leader>ps` | `n` | `MiniPick.builtin.grep({ pattern = cword })` ([`pack.lua`](lua/pack.lua#L63)) | Grep word under cursor in current working directory |
| `<leader>ps` | `x` | `finder.grep_visual()` ([`finder.lua`](lua/productivity/finder.lua#L399)) | Grep visually selected text across detected project root |
| `<leader>pw` | `n` | `finder.grep_word()` ([`finder.lua`](lua/productivity/finder.lua#L398)) | Grep word under cursor across detected project root |
| `<leader>pb` | `n` | `finder.buffers()` ([`finder.lua`](lua/productivity/finder.lua#L400)) | Pick from open buffers |
| `<leader>pr` | `n` | `finder.recent_files(false)` ([`finder.lua`](lua/productivity/finder.lua#L401-L403)) | Pick from all recent files (`oldfiles`) |
| `<leader>pR` | `n` | `finder.recent_files(true)` ([`finder.lua`](lua/productivity/finder.lua#L404-L406)) | Pick from recent files inside current project root |
| `<leader>pm` | `n` | `finder.git_files("modified")` ([`finder.lua`](lua/productivity/finder.lua#L407-L409)) | Pick Git-modified files |
| `<leader>p/` | `n` | `finder.buffer_lines()` ([`finder.lua`](lua/productivity/finder.lua#L410)) | Fuzzy-search lines in current buffer |
| `<leader>pl` | `n` | `finder.resume()` ([`finder.lua`](lua/productivity/finder.lua#L411)) | Resume the last MiniPick picker |
| `<leader>pk` | `n` | `MiniExtra.pickers.keymaps()` ([`pack.lua`](lua/pack.lua#L67)) | Fuzzy-search all active keymaps |
| `<leader>vh` | `n` | `MiniPick.builtin.help()` ([`pack.lua`](lua/pack.lua#L64)) | Search Vim/Neovim/plugin help tags |
| `<leader>xx` | `n` | `MiniExtra.pickers.diagnostic()` ([`pack.lua`](lua/pack.lua#L66)) | Fuzzy-search diagnostics across workspace |
| `<CR>` / `<Tab>` / `<C-Space>` | Picker | `choose` / `toggle_preview` / `refine` (*Plugin defaults*) | Open selection / toggle file preview / narrow matches inside MiniPick |

### D. Buffer Management

| Key | Mode | Action / Source | Practical Explanation |
| :--- | :--- | :--- | :--- |
| `<leader>pb` | `n` | `finder.buffers()` ([`finder.lua`](lua/productivity/finder.lua#L400)) | Switch between open buffers via MiniPick |
| `<leader>ey` | `n` | `editing.copy_path("relative")` ([`editing.lua`](lua/productivity/editing.lua#L242-L244)) | Copy relative buffer path to system clipboard (`+`) |
| `<leader>eY` | `n` | `editing.copy_path("absolute")` ([`editing.lua`](lua/productivity/editing.lua#L245-L247)) | Copy absolute buffer path to system clipboard (`+`) |
| `<leader>ef` | `n` | `editing.copy_path("filename")` ([`editing.lua`](lua/productivity/editing.lua#L248-L250)) | Copy buffer filename only to system clipboard (`+`) |
| `q` | `n` (Guide/QF) | `<cmd>close<CR>` ([`editing.lua`](lua/productivity/editing.lua#L224), [`quickfix.lua`](lua/productivity/quickfix.lua#L123)) | Close `:EditingGuide` scratch buffer or quickfix window |

*(Note: No custom `bnext`/`bprevious`/`bdelete` shortcuts are defined; standard `:bn`, `:bp`, `:bd` apply.)*

### E. Window and Split Management

| Key | Mode | Action / Source | Practical Explanation |
| :--- | :--- | :--- | :--- |
| `<A-h>` | `t` | `<C-\><C-n><C-w>h` ([`terminal.lua`](lua/productivity/terminal.lua#L319)) | Exit terminal mode and move to left window |
| `<A-j>` | `t` | `<C-\><C-n><C-w>j` ([`terminal.lua`](lua/productivity/terminal.lua#L320)) | Exit terminal mode and move to lower window |
| `<A-k>` | `t` | `<C-\><C-n><C-w>k` ([`terminal.lua`](lua/productivity/terminal.lua#L321)) | Exit terminal mode and move to upper window |
| `<A-l>` | `t` | `<C-\><C-n><C-w>l` ([`terminal.lua`](lua/productivity/terminal.lua#L322)) | Exit terminal mode and move to right window |

*(Note: Normal-mode window management uses standard Vim `<C-w>s`, `<C-w>v`, `<C-w>h/j/k/l`, `<C-w>q`, `<C-w>=`; no custom Normal-mode window bindings are defined.)*

### F. LSP Navigation

| Key | Mode | Action / Source | Practical Explanation |
| :--- | :--- | :--- | :--- |
| `gd` | `n` | `vim.lsp.buf.definition()` ([`lsp.lua`](lua/lsp.lua#L3)) | Jump directly to symbol definition |
| `<leader>ld` | `n` | `lsp_pick("definition", ...)` ([`lsp_extra.lua`](lua/productivity/lsp_extra.lua#L171-L173)) | Pick definition(s) via MiniExtra (fallback to `vim.lsp.buf.definition`) |
| `<leader>lr` | `n` | `lsp_pick("references", ...)` ([`lsp_extra.lua`](lua/productivity/lsp_extra.lua#L168-L170)) | Pick symbol references |
| `<leader>li` | `n` | `lsp_pick("implementation", ...)` ([`lsp_extra.lua`](lua/productivity/lsp_extra.lua#L174-L176)) | Pick symbol implementations |
| `<leader>ls` | `n` | `lsp_pick("document_symbol", ...)` ([`lsp_extra.lua`](lua/productivity/lsp_extra.lua#L160-L162)) | Pick document symbols |
| `<leader>lS` | `n` | `lsp_pick("workspace_symbol_live", ...)` ([`lsp_extra.lua`](lua/productivity/lsp_extra.lua#L163-L167)) | Live-search workspace symbols |
| `<leader>lh` | `n` | `vim.lsp.buf.hover()` ([`lsp_extra.lua`](lua/productivity/lsp_extra.lua#L179)) | Show hover documentation (same as `K` when LSP attached) |
| `<leader>lI` | `n` | `lsp_extra.status()` ([`lsp_extra.lua`](lua/productivity/lsp_extra.lua#L194)) | Show attached LSP clients and optional binary availability |
| `grr` / `gri` / `grt` / `gO` | `n` | *Neovim 0.12 built-in LSP defaults* | Built-in references / implementation / type definition / document symbols |

### G. Diagnostics and Code Actions

| Key | Mode | Action / Source | Practical Explanation |
| :--- | :--- | :--- | :--- |
| `df` | `n` | `vim.diagnostic.open_float()` ([`lsp.lua`](lua/lsp.lua#L5)) | Show diagnostic float for current line *(see Keymap Quirks below)* |
| `<leader>lD` | `n` | `vim.diagnostic.open_float()` ([`lsp_extra.lua`](lua/productivity/lsp_extra.lua#L193)) | Show diagnostic float for current line (without `df` ambiguity) |
| `<leader>la` | `n`, `x` | `vim.lsp.buf.code_action()` ([`lsp_extra.lua`](lua/productivity/lsp_extra.lua#L177)) | Open LSP code actions |
| `<leader>ln` | `n` | `vim.lsp.buf.rename()` ([`lsp_extra.lua`](lua/productivity/lsp_extra.lua#L178)) | Rename symbol across workspace |
| `<leader>le` | `n` | `vim.diagnostic.jump({ count = 1, severity = ERROR })` ([`lsp_extra.lua`](lua/productivity/lsp_extra.lua#L181-L183)) | Jump to next error diagnostic |
| `<leader>lE` | `n` | `vim.diagnostic.jump({ count = -1, severity = ERROR })` ([`lsp_extra.lua`](lua/productivity/lsp_extra.lua#L184-L186)) | Jump to previous error diagnostic |
| `<leader>lw` | `n` | `vim.diagnostic.jump({ count = 1, severity = { min = WARN } })` ([`lsp_extra.lua`](lua/productivity/lsp_extra.lua#L187-L189)) | Jump to next warning or error diagnostic |
| `<leader>lW` | `n` | `vim.diagnostic.jump({ count = -1, severity = { min = WARN } })` ([`lsp_extra.lua`](lua/productivity/lsp_extra.lua#L190-L192)) | Jump to previous warning or error diagnostic |
| `<leader>xx` | `n` | `MiniExtra.pickers.diagnostic()` ([`pack.lua`](lua/pack.lua#L66)) | Open diagnostic picker |
| `grn` / `gra` | `n` (`x` for `gra`) | *Neovim 0.12 built-in LSP defaults* | Built-in rename / code action |
| `[d` / `]d` / `[D` / `]D` | `n` | *Neovim 0.12 built-in defaults* | Previous / next / first / last diagnostic |

### H. Formatting

| Key | Mode | Action / Source | Practical Explanation |
| :--- | :--- | :--- | :--- |
| `<leader>f` | `n`, `x` | `formatting.format()` ([`formatting.lua`](lua/productivity/formatting.lua#L367-L369)) | **Winning mapping** (overrides `lua/lsp.lua`'s `<leader>f`): formats buffer or visual range safely via CLI formatter first, then single-client LSP fallback |
| `<leader>tf` | `n` | `formatting.toggle_format_on_save(false)` ([`formatting.lua`](lua/productivity/formatting.lua#L370-L372)) | Toggle global format-on-save (`OFF` by default) |
| `<leader>ei` | `n` | `editing.reindent_buffer()` ([`editing.lua`](lua/productivity/editing.lua#L238)) | Reindent entire buffer (`gg=G`) preserving cursor/view |
| `<leader>e=` | `n` | `mz=ip\`z` ([`editing.lua`](lua/productivity/editing.lua#L239)) | Reindent current paragraph preserving cursor |

### I. Git and Fugitive

| Key | Mode | Action / Source | Practical Explanation |
| :--- | :--- | :--- | :--- |
| `<leader>gg` | `n` | `<cmd>tabnew \| Git \| only<cr>` ([`pack.lua`](lua/pack.lua#L91)) | Open Fugitive `:Git` status in a full dedicated tab |
| `<leader>gd` | `n` | `<cmd>Gvdiffsplit<CR>` ([`pack.lua`](lua/pack.lua#L92)) | Open Fugitive side-by-side Git diff split |
| `<leader>gp` | `n` | `git.preview_hunk()` ([`git.lua`](lua/productivity/git.lua#L174)) | Toggle `mini.diff` inline hunk overlay |
| `<leader>gs` | `n`, `x` | `git.stage_hunk()` ([`git.lua`](lua/productivity/git.lua#L175)) | Stage hunk at cursor or visual selection |
| `<leader>gr` | `n`, `x` | `git.reset_hunk()` ([`git.lua`](lua/productivity/git.lua#L176)) | Reset hunk at cursor or visual selection |
| `<leader>gq` | `n` | `git.hunks_to_qf()` ([`git.lua`](lua/productivity/git.lua#L177)) | Export all Git hunks across open buffers to quickfix |
| `<leader>gh` | `n` | `git.pick("git_hunks")` ([`git.lua`](lua/productivity/git.lua#L178-L180)) | Fuzzy-pick Git hunks via MiniExtra |
| `<leader>gc` | `n` | `git.pick("git_commits")` ([`git.lua`](lua/productivity/git.lua#L181-L183)) | Fuzzy-pick Git commits via MiniExtra |
| `<leader>gb` | `n` | `git.pick("git_branches")` ([`git.lua`](lua/productivity/git.lua#L184-L186)) | Fuzzy-pick Git branches via MiniExtra |
| `<leader>gB` | `n` | `git.blame_line()` ([`git.lua`](lua/productivity/git.lua#L187)) | Show `git blame` author, date, and commit summary for current line |
| `gh` / `gH` | `n`, `x`, `o` | `mini.diff` `apply` / `reset` / `textobject` (*Plugin defaults*) | Apply or reset hunks (`gh_` / `gH_` for current line) |
| `[h` / `]h` / `[H` / `]H` | `n` | `mini.diff` hunk navigation (*Plugin defaults*) | Jump to previous / next / first / last Git hunk |

### J. Terminal

| Key | Mode | Action / Source | Practical Explanation |
| :--- | :--- | :--- | :--- |
| `<leader>th` | `n` | `terminal.open_horizontal()` ([`terminal.lua`](lua/productivity/terminal.lua#L308)) | Open terminal in bottom split (height 15) at project root |
| `<leader>tv` | `n` | `terminal.open_vertical()` ([`terminal.lua`](lua/productivity/terminal.lua#L309)) | Open terminal in vertical split (width 70) at project root |
| `<leader>tr` | `n` | `terminal.open_root()` ([`terminal.lua`](lua/productivity/terminal.lua#L310)) | Open horizontal terminal at detected project root |
| `<leader>tp` | `n` | `terminal.pick()` ([`terminal.lua`](lua/productivity/terminal.lua#L311)) | Fuzzy-pick among open terminal buffers |
| `<leader>tt` | `n` | `terminal.toggle()` ([`terminal.lua`](lua/productivity/terminal.lua#L312)) | Toggle/jump between editor and last terminal buffer |
| `<leader>tx` | `n` | `terminal.close(nil, false)` ([`terminal.lua`](lua/productivity/terminal.lua#L313-L315)) | Close current/last terminal (prompts confirmation if process is running) |
| `<C-\><C-\>` | `t` | `<C-\><C-n>` ([`terminal.lua`](lua/productivity/terminal.lua#L318)) | Exit Terminal mode to Normal mode |
| `<A-h>` / `<A-j>` / `<A-k>` / `<A-l>` | `t` | `<C-\><C-n><C-w>{h,j,k,l}` ([`terminal.lua`](lua/productivity/terminal.lua#L319-L322)) | Navigate directly from terminal to neighboring split |

*(Note: `<C-w>` and `<C-l>` are intentionally left untouched in Terminal mode so shell/readline shortcuts work normally.)*

### K. Quickfix and Location List

| Key | Mode | Action / Source | Practical Explanation |
| :--- | :--- | :--- | :--- |
| `<leader>qo` | `n` | `quickfix.open_qf()` ([`quickfix.lua`](lua/productivity/quickfix.lua#L137)) | Open quickfix window (if non-empty) |
| `<leader>qc` | `n` | `quickfix.close_qf()` ([`quickfix.lua`](lua/productivity/quickfix.lua#L138)) | Close quickfix window |
| `<leader>qt` | `n` | `quickfix.toggle_qf()` ([`quickfix.lua`](lua/productivity/quickfix.lua#L139)) | Toggle quickfix window |
| `<leader>qx` | `n` | `quickfix.clear_qf()` ([`quickfix.lua`](lua/productivity/quickfix.lua#L140)) | Clear all quickfix entries and close window |
| `<leader>ql` | `n` | `quickfix.toggle_loc()` ([`quickfix.lua`](lua/productivity/quickfix.lua#L141)) | Toggle current window's location list |
| `<leader>qd` | `n` | `quickfix.diagnostics_to_qf()` ([`quickfix.lua`](lua/productivity/quickfix.lua#L142)) | Send workspace diagnostics to quickfix and open it |
| `<leader>qr` | `n` | `quickfix.remove_qf_item()` ([`quickfix.lua`](lua/productivity/quickfix.lua#L143)) | Remove current quickfix item |
| `dd` | `n` (`qf`) | `quickfix.remove_qf_item()` ([`quickfix.lua`](lua/productivity/quickfix.lua#L122)) | Remove entry under cursor inside quickfix buffer |
| `q` | `n` (`qf`) | `<cmd>close<CR>` ([`quickfix.lua`](lua/productivity/quickfix.lua#L123)) | Close quickfix buffer |
| `[q` / `]q` / `[Q` / `]Q` | `n` | *Neovim 0.12 built-in defaults* | Previous / next / first / last quickfix item |
| `[l` / `]l` / `[L` / `]L` | `n` | *Neovim 0.12 built-in defaults* | Previous / next / first / last location-list item |

### L. Folds

| Key | Mode | Action / Source | Practical Explanation |
| :--- | :--- | :--- | :--- |
| `<leader>zo` | `n` | `zR` ([`folding.lua`](lua/productivity/folding.lua#L103)) | Open all folds in buffer |
| `<leader>zc` | `n` | `zM` ([`folding.lua`](lua/productivity/folding.lua#L104)) | Close all folds in buffer |
| `<leader>za` | `n` | `za` ([`folding.lua`](lua/productivity/folding.lua#L105)) | Toggle fold under cursor |
| `<leader>zf` | `n` | `zMzv` ([`folding.lua`](lua/productivity/folding.lua#L106)) | Close all other folds and focus fold under cursor |

### M. Sessions

| Key | Mode | Action / Source | Practical Explanation |
| :--- | :--- | :--- | :--- |
| `<leader>Ss` | `n` | `session.save()` ([`session.lua`](lua/productivity/session.lua#L188-L190)) | Save project-scoped session (`<project>__<hash>.vim`) |
| `<leader>Sl` | `n` | `session.load()` ([`session.lua`](lua/productivity/session.lua#L191-L193)) | Load saved project-scoped session |
| `<leader>Sp` | `n` | `session.pick()` ([`session.lua`](lua/productivity/session.lua#L194)) | Pick and restore any saved session |
| `<leader>Sd` | `n` | `session.delete()` ([`session.lua`](lua/productivity/session.lua#L195-L197)) | Delete current project's saved session |
| `<leader>Sw` | `n` | `session.save_local()` ([`session.lua`](lua/productivity/session.lua#L198)) | Write `Session.vim` in current working directory |

### N. Editing and Text Manipulation

| Key | Mode | Action / Source | Practical Explanation |
| :--- | :--- | :--- | :--- |
| `p` | `x` | `"_dP` ([`keymaps.lua`](lua/keymaps.lua#L3)) | Paste over visual selection without overwriting default register |
| `<leader>d` | `n`, `v` | `"_d` ([`keymaps.lua`](lua/keymaps.lua#L5)) | Delete into black-hole register (keeps yank register intact) |
| `J` | `n` | `mzJ\`z` ([`keymaps.lua`](lua/keymaps.lua#L16)) | Join next line while keeping cursor position |
| `J` | `v` | `:m '>+1<CR>gv=gv` ([`keymaps.lua`](lua/keymaps.lua#L10)) | Move selected lines down and reindent |
| `K` | `v` | `:m '<-2<CR>gv=gv` ([`keymaps.lua`](lua/keymaps.lua#L11)) | Move selected lines up and reindent |
| `<A-j>` | `n` | `<cmd>m .+1<CR>==` ([`editing.lua`](lua/productivity/editing.lua#L235)) | Move current line down and reindent |
| `<A-k>` | `n` | `<cmd>m .-2<CR>==` ([`editing.lua`](lua/productivity/editing.lua#L236)) | Move current line up and reindent |
| `<` / `>` | `v` | `<gv` / `>gv` ([`keymaps.lua`](lua/keymaps.lua#L13-L14)) | Unindent / indent and keep visual selection |
| `<leader>s` | `n` | `:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI...` ([`keymaps.lua`](lua/keymaps.lua#L24)) | Pre-fill global search-and-replace for word under cursor |
| `<leader>ew` | `n` | `editing.trim_whitespace()` ([`editing.lua`](lua/productivity/editing.lua#L240)) | Trim trailing whitespace cleanly |
| `<leader>eb` | `n` | `editing.select_code_block()` ([`editing.lua`](lua/productivity/editing.lua#L241)) | Select current code/indent block *(note: invokes `vii`; see Troubleshooting/Quirks)* |
| `<leader>eh` | `n` | `editing.show_guide()` ([`editing.lua`](lua/productivity/editing.lua#L253)) | Open built-in editing workflow cheatsheet split |
| `<CR>` | `i` | Confirm completion or `MiniPairs.cr()` ([`editing.lua`](lua/productivity/editing.lua#L69-L74)) | Accept selected completion item, or expand pair newline |
| `sa` / `sd` / `sr` / `sf` / `sF` / `sh` / `sn` | `n` (`sa` in `x`) | `mini.surround` (*Plugin defaults*) | Add (`saiw"`), delete (`sd"`), replace (`sr"'`), find, highlight surroundings |
| `af`/`if`, `aa`/`ia`, `ab`/`ib`, `aq`/`iq`, `aI`/`iI`, `aB`/`iB`, `aD`/`iD`, `aN`/`iN` | `x`, `o` | `mini.ai` + `mini.extra` ([`editing.lua`](lua/productivity/editing.lua#L35-L49)) | Function call, argument, bracket, quote, indent (`I`), buffer (`B`), diagnostic (`D`), number (`N`) textobjects |
| `<C-j>` / `<C-l>` / `<C-h>` / `<C-c>` | `i` | `mini.snippets` (*Plugin defaults*) | Expand snippet / jump next / jump prev / stop snippet session |
| `an` / `in` | `x` | *Neovim 0.12 built-in Treesitter/LSP selection* | Incremental syntax selection (`around_next`/`inside_next` in `mini.ai` disabled to preserve these) |

### O. Registers and Marks

| Key | Mode | Action / Source | Practical Explanation |
| :--- | :--- | :--- | :--- |
| `<leader>er` | `n` | `editing.pick_registers()` ([`editing.lua`](lua/productivity/editing.lua#L251)) | Fuzzy-pick registers via MiniExtra (`:registers` fallback) |
| `<leader>em` | `n` | `editing.pick_marks()` ([`editing.lua`](lua/productivity/editing.lua#L252)) | Fuzzy-pick marks via MiniExtra (`:marks` fallback) |

### P. Competitive Programming

**Honest status:** This configuration does **not** include any dedicated competitive programming plugin (such as `competitest.nvim`), any `.cpp` template file, or any single-key compile-and-run mapping. Instead, CP workflows use the existing general C++, terminal, snippet, and quickfix bindings:
- `<leader>th` / `<leader>tv` / `<leader>tt` — Open or toggle split terminal to compile and run against `input.txt`
- `<leader>f` — Format C++ code with `clang-format`
- `gd` / `df` / `<leader>le` — Navigate definitions and inspect `clangd` errors/warnings
- `<leader>qo` / `<leader>qt` — View `:make` compiler errors in quickfix
- `<C-j>` (Insert) — Expand C/C++ snippets from `friendly-snippets`

### Q. Keymap Conflicts, Overrides, and Quirks

1. **`<leader>f` override (Resolved):** [`lua/lsp.lua`](lua/lsp.lua#L4) defines Normal-mode `<leader>f` as `vim.lsp.buf.format`, and [`lua/productivity/formatting.lua`](lua/productivity/formatting.lua#L367) (loaded later via `init.lua`) overrides `<leader>f` in both `n` and `x` modes with safe CLI-first + single-client LSP formatting. **Winner:** `productivity.formatting.format()`.
2. **Normal vs. Visual `<leader>ps`:** Normal `<leader>ps` ([`lua/pack.lua`](lua/pack.lua#L63)) greps `<cword>` in Neovim's `cwd`; Visual `<leader>ps` ([`lua/productivity/finder.lua`](lua/productivity/finder.lua#L399)) greps the selected text in `project_root`. Both coexist cleanly because their modes differ (`n` vs `x`).
3. **`df` Normal-mode mapping shadows `d` + `f{char}`:** [`lua/lsp.lua`](lua/lsp.lua#L5) maps `df` directly to `vim.diagnostic.open_float`. Pressing `df` immediately opens diagnostics instead of waiting for `{char}` to delete forward. Use `<leader>lD` if you ever remove `df`, or use `dt{char}` / `v`+`f{char}`+`d` when deleting up to a character.
4. **Insert `<C-c>`:** [`lua/keymaps.lua`](lua/keymaps.lua#L7) maps `<C-c>` in Insert mode to `<Esc>`, while `mini.snippets` uses `<C-c>` by default to stop an active snippet session.

---

### All Custom User Commands (`vim.api.nvim_create_user_command`)

| Module | Command | Arguments / Flags | Description |
| :--- | :--- | :--- | :--- |
| `commands.lua` | `:PackAdd` | `<repo1> [repo2...]` | Add/install plugins via `vim.pack.add` for the current session |
| `commands.lua` | `:PackDel` | `<name1> [name2...]` | Delete installed plugins from disk via `vim.pack.del` |
| `commands.lua` | `:PackUpdate` | `[plugin1 ...]` | Update all plugins or specified plugins via `vim.pack.update` |
| `productivity/init.lua` | `:ProductivityHealth` | — | Show loaded status of all 9 modules and 17 external CLI tools |
| `productivity/finder.lua` | `:FindFiles` | — | Find files in detected project root |
| `productivity/finder.lua` | `:FindHidden` | — | Find project files including hidden files (with artifact exclusions) |
| `productivity/finder.lua` | `:FindGrep` | — | Live grep across project root |
| `productivity/finder.lua` | `:FindWord` | — | Grep word under cursor in project root |
| `productivity/finder.lua` | `:FindBuffers` | — | Pick open buffer |
| `productivity/finder.lua` | `:FindRecent` | `[!]` | Pick recent files (`!` restricts to current project root) |
| `productivity/finder.lua` | `:FindGitFiles` | `[tracked\|modified\|untracked]` | Pick Git files in repository |
| `productivity/finder.lua` | `:FindHelp` | — | Pick help tags |
| `productivity/finder.lua` | `:FindKeymaps` | — | Pick keymaps |
| `productivity/finder.lua` | `:FindDiagnostics` | — | Pick diagnostics |
| `productivity/finder.lua` | `:ProjectRoot` | — | Print detected project root path |
| `productivity/terminal.lua` | `:TermH` | — | Open terminal in horizontal split at project root |
| `productivity/terminal.lua` | `:TermV` | — | Open terminal in vertical split at project root |
| `productivity/terminal.lua` | `:TermRoot` | — | Open horizontal terminal at project root |
| `productivity/terminal.lua` | `:TermPick` | — | Pick among open terminal buffers |
| `productivity/terminal.lua` | `:TermToggle` | — | Toggle terminal window |
| `productivity/terminal.lua` | `:TermClose` | `[!]` | Close terminal safely (`!` skips running-process prompt) |
| `productivity/editing.lua` | `:Reindent` | — | Reindent entire buffer (`gg=G`) |
| `productivity/editing.lua` | `:TrimWhitespace` | — | Remove trailing whitespace |
| `productivity/editing.lua` | `:EditingGuide` | — | Open macros, marks, surround & textobjects cheatsheet |
| `productivity/quickfix.lua` | `:QfToggle` | — | Toggle quickfix window |
| `productivity/quickfix.lua` | `:QfClear` | — | Clear quickfix list and close window |
| `productivity/quickfix.lua` | `:QfDiagnostics` | — | Export workspace diagnostics to quickfix |
| `productivity/quickfix.lua` | `:LocToggle` | — | Toggle current window's location list |
| `productivity/formatting.lua` | `:Format` | `[range]` | Format buffer or line range safely |
| `productivity/formatting.lua` | `:FormatToggle` | `[!]` | Toggle format-on-save (`!` for current buffer only) |
| `productivity/formatting.lua` | `:FormatInfo` | — | Show active formatter, LSP fallback, and format-on-save status |
| `productivity/folding.lua` | `:FoldOpenAll` | — | Open all folds (`zR`) |
| `productivity/folding.lua` | `:FoldCloseAll` | — | Close all folds (`zM`) |
| `productivity/folding.lua` | `:FoldToggle` | — | Toggle fold under cursor (`za`) |
| `productivity/git.lua` | `:GitHunkPreview` | — | Toggle `mini.diff` inline hunk preview |
| `productivity/git.lua` | `:GitHunkStage` | — | Stage Git hunk at cursor |
| `productivity/git.lua` | `:GitHunkReset` | — | Reset Git hunk at cursor |
| `productivity/git.lua` | `:GitHunksQf` | — | Export Git hunks to quickfix |
| `productivity/git.lua` | `:GitBlameLine` | — | Show Git blame info for current line |
| `productivity/lsp_extra.lua` | `:LspExtraEnable` | — | Enable installed optional LSP servers |
| `productivity/lsp_extra.lua` | `:LspExtraStatus` | — | Show attached LSP clients and optional binary status |
| `productivity/session.lua` | `:SessionSave` | `[name]` | Save project-scoped (or named) session |
| `productivity/session.lua` | `:SessionLoad` | `[name]` | Restore project-scoped (or named) session |
| `productivity/session.lua` | `:SessionPick` | — | Pick and restore a saved session |
| `productivity/session.lua` | `:SessionDelete` | `[name]` | Delete project-scoped (or named) session |
| `productivity/session.lua` | `:SessionWriteLocal` | — | Save `Session.vim` in current working directory |

---

## 6. MiniFiles Guide

- **Plugin & Revision:** `nvim-mini/mini.nvim` pinned at commit `98b42cdb64ca6ab36ec4f5a623f983a9fd579a96` in [`nvim-pack-lock.json`](nvim-pack-lock.json#L12-L13).
- **Configuration (`lua/pack.lua` lines 12–26):**
  ```lua
  local MiniFiles = require("mini.files")
  MiniFiles.setup({
      mappings = {
          go_in = "<CR>",
          go_in_plus = "L",
          go_out = "_",
          go_out_plus = "H",
      },
  })
  ```
- **Why these custom mappings exist:** Overriding `go_in` (`l` -> `<CR>`) and `go_out` (`h` -> `_`) keeps `h` and `l` free for normal cursor movement inside the file-list buffer.

### Custom vs. Default Mappings in This Config

| Action | Key in This Config | Source |
| :--- | :--- | :--- |
| Open MiniFiles (cwd) | `-` (Normal mode) | **Custom** ([`lua/pack.lua`](lua/pack.lua#L22)) |
| Open MiniFiles at current file | `<leader>-` (Normal mode) | **Custom** ([`lua/pack.lua`](lua/pack.lua#L23-L26)) |
| Enter directory / open file | `<CR>` | **Custom** (`go_in`, replaces default `l`) |
| Enter directory / open file & close explorer | `L` | **Custom** (`go_in_plus`, same as default `L`) |
| Go to parent directory | `_` | **Custom** (`go_out`, replaces default `h`) |
| Go to parent directory & trim right | `H` | **Custom** (`go_out_plus`, same as default `H`) |
| Synchronize (confirm filesystem edits) | `=` | **Default** (`synchronize`) |
| Close MiniFiles | `q` | **Default** (`close`) |
| Reset explorer to initial state | `<BS>` | **Default** (`reset`) |
| Reveal current working directory | `@` | **Default** (`reveal_cwd`) |
| Set directory bookmark | `m` + `{char}` | **Default** (`mark_set`) |
| Jump to directory bookmark | `'` + `{char}` | **Default** (`mark_goto`) |
| Trim left / right column | `<` / `>` | **Default** (`trim_left` / `trim_right`) |
| Show help inside explorer | `g?` | **Default** (`show_help`) |

### Everyday File Operations in MiniFiles

MiniFiles treats directory listings as editable Vim buffers. Changes do **not** touch disk until you press `=`:

- **Open MiniFiles:** Press `-` (opens at current working directory) or `<leader>-` (opens on the current file's directory).
- **Navigate directories & open files:** Move up/down with `j`/`k`. Press `<CR>` to open a directory preview or open a file while keeping MiniFiles visible; press `L` to open the file and close MiniFiles. Press `_` or `H` to go to the parent directory.
- **Create a file:** Press `o` (or `O`), type the filename (e.g., `solution.cpp`), press `<Esc>`, then press `=` and confirm (`y`) to write it to disk.
- **Create a directory (or nested file):** Press `o`, type a trailing slash like `contest_round/` (or `contest_round/A.cpp` to create both folder and file at once), press `<Esc>`, then press `=` and confirm.
- **Rename a file or directory:** Edit the name text directly using normal Vim motions (`cw`, `ciw`, `r`, `A`, etc.), then press `=` and confirm.
- **Delete a file or directory:** Delete its line with `dd`, then press `=` and confirm.
- **Move a file or directory:** Delete its line with `dd` inside the source directory buffer, navigate to the target directory buffer (`<CR>` / `_`), paste with `p`, then press `=` and confirm.
- **Copy a file or directory:** Yank its line with `yy`, navigate to the target directory buffer, paste with `p`, optionally rename the pasted line if in the same directory, then press `=` and confirm.
- **Abort pending edits:** Press `<BS>` (`reset`) or `q` (`close`) without pressing `=`.

---

## 7. Competitive Programming / C++ Guide

> **Honest Note:** This configuration has **no** dedicated competitive programming plugin, **no** built-in `.cpp` template file, and **no** custom compile-and-run keymap. The workflow below uses the tools that are actually configured: `MiniFiles`, `mini.snippets` + `friendly-snippets`, `clangd`, `clang-format`, split terminals (`lua/productivity/terminal.lua`), and quickfix (`lua/productivity/quickfix.lua`).

### Required Tools for C++ / CP

| Tool | Arch Package | Purpose in This Config |
| :--- | :--- | :--- |
| `g++` | `gcc` (or `base-devel`) | Primary C++ compiler |
| `clang++`, `clangd`, `clang-format` | `clang` | Alternative compiler, LSP diagnostics/completions, and `<leader>f` formatting |

`clangd` is automatically enabled by [`lua/productivity/lsp_extra.lua`](lua/productivity/lsp_extra.lua#L16-L27) with:
- `--background-index`
- `--clang-tidy`
- `--completion-style=detailed`
- `--header-insertion=iwyu`

### Step-by-Step Contest Workflow

#### 1. Create a Contest Folder and C++ Files
1. Open MiniFiles (`-`).
2. Press `o` and type `round_100/A.cpp`, `B.cpp`, `C.cpp`, `input.txt`, `output.txt`.
3. Press `<Esc>`, then `=` and confirm.
4. Highlight `A.cpp` and press `L` to open it.

*(If you want a personal C++ template, see [Customization Guide](#14-customization-guide) for how to add a `templates/skeleton.cpp` or `mini.snippets` entry without altering existing keymaps.)*

#### 2. Write Code Using Snippets, Formatting, and Diagnostics
- **Snippets:** `mini.snippets` loads `friendly-snippets` (`lua/pack.lua`). Type snippet prefixes (e.g., `main`, `for`, `cout`) and press `<C-j>` in Insert mode to expand, `<C-l>` / `<C-h>` to jump placeholders.
- **Format:** Press `<leader>f` to format via `clang-format`.
- **Inspect errors:** Press `df` or `<leader>lD` on a line, `<leader>le` / `<leader>lE` to jump between errors, or `<leader>qd` to send diagnostics to quickfix.

#### 3. Compile, Run, and Compile-and-Run Together (Manual Terminal Commands)

Open a split terminal at your project root with `<leader>th` (bottom) or `<leader>tv` (right), and toggle back/forth anytime with `<leader>tt`. Exit terminal Insert mode with `<C-\><C-\>`, or jump directly to editor splits with `<A-h/j/k/l>`.

> **Manual commands (not keymaps):** Run these inside the split terminal:

- **Compile C++17 (fast & strict warnings):**
  ```bash
  g++ -std=c++17 -O2 -Wall -Wextra -Wshadow -o A A.cpp
  ```
- **Compile C++20:**
  ```bash
  g++ -std=c++20 -O2 -Wall -Wextra -Wshadow -o A A.cpp
  ```
- **Compile with Sanitizers (debugging runtime UB, out-of-bounds, overflow):**
  ```bash
  g++ -std=c++20 -g -O1 -Wall -Wextra -fsanitize=address,undefined -fno-omit-frame-pointer -o A A.cpp
  ```
- **Compile with `clang++`:**
  ```bash
  clang++ -std=c++20 -O2 -Wall -Wextra -Wshadow -o A A.cpp
  ```
- **Run interactively:**
  ```bash
  ./A
  ```
- **Compile and run together (recommended — prevents running stale binary if compilation fails!):**
  ```bash
  g++ -std=c++20 -O2 -Wall -Wextra -o A A.cpp && ./A
  ```

#### 4. Handling `input.txt`, `output.txt`, and Local Test Cases

Open `input.txt` in a split (`:vsplit input.txt`) so you can paste sample inputs quickly, then run from the terminal:

```bash
# Read from input.txt and print to terminal
g++ -std=c++20 -O2 -Wall -Wextra -o A A.cpp && ./A < input.txt

# Read from input.txt and write to output.txt
g++ -std=c++20 -O2 -Wall -Wextra -o A A.cpp && ./A < input.txt > output.txt && cat output.txt
```

#### 5. Handling Multiple Test Cases & Comparing Against Expected Output

For multiple sample files (`in1.txt`, `in2.txt`, `ans1.txt`, `ans2.txt`):

```bash
g++ -std=c++20 -O2 -Wall -Wextra -o A A.cpp && for f in in*.txt; do
  echo "=== $f ==="
  ./A < "$f"
done
```

Diff against expected answers:

```bash
./A < in1.txt | diff -u ans1.txt -
```

#### 6. Managing Multiple Contest Problems & Avoiding Stale Executables

- **Always name the binary after the problem (`-o A`, `-o B`)** rather than relying on `./a.out`, so running problem B never accidentally executes problem A's binary.
- **Always chain compilation and execution with `&&`** (`g++ ... -o A A.cpp && ./A < input.txt`), or delete the previous binary first (`rm -f A && g++ ... && ./A`). If compilation fails under `&&`, `./A` will never execute an old binary.
- Add compiled binaries (`A`, `B`, `*.out`) to `.gitignore` if your contest folder is inside a Git repo.

#### 7. Debugging Compilation Errors Inside Neovim (Quickfix Integration)

You can compile directly from Neovim into the quickfix list:

```vim
:setlocal makeprg=g++\ -std=c++20\ -O2\ -Wall\ -Wextra\ -o\ %:r\ %
:make
```

If there are compiler errors:
- Press `<leader>qo` (`:QfToggle` / `<leader>qt`) to open the quickfix window.
- Press `]q` and `[q` (Neovim 0.12 defaults) to jump between compiler error lines across your file.
- Press `<leader>qc` to close the quickfix window once fixed.

#### 8. Running a Specific File Quickly from Normal Mode

You can run Neovim's `:!command` using `%` (current file) and `%:r` (current file without extension):

```vim
:!g++ -std=c++20 -O2 -Wall -Wextra -o %:r % && ./%:r < input.txt
```

*(Note: `:!cmd` runs non-interactively; for interactive `stdin`, use the split terminal `<leader>th`.)*

---

## 8. Language-Specific Setup

### C / C++

- **Install:** `sudo pacman -S --needed gcc clang` (provides `g++`, `clang++`, `clangd`, `clang-format`).
- **Why needed:** `clangd` provides semantic diagnostics, header insertion, and go-to-definition; `clang-format` handles `<leader>f`; `gcc`/`clang` compile code and Treesitter `c`/`cpp` parsers.
- **Check installation:** `command -v clangd clang-format g++`.
- **Enable:** `clangd` is **automatically enabled** in [`lua/productivity/lsp_extra.lua`](lua/productivity/lsp_extra.lua#L16-L27) when `clangd` is executable.
- **Test LSP & formatting:** Open a `.cpp` file, run `:LspExtraStatus` (should show `Attached to current buffer: clangd`) and `:FormatInfo` (should show `clang_format (clang-format)`).
- **Troubleshooting:** For multi-file CMake/Meson projects, generate `compile_commands.json` (`cmake -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON && ln -sf build/compile_commands.json .`). For single CP files, `clangd` works without `compile_commands.json`, or you can add a `.clangd` / `compile_flags.txt` (e.g., `-std=c++20`).

### Java (Spring Boot / Maven / Gradle)

- **Install:**
  - JDK & build tools (`pacman`): `sudo pacman -S --needed jdk-openjdk maven gradle`
  - LSP & formatter (AUR or `:Mason`): `paru -S --needed jdtls google-java-format`
- **Check installation:**
  ```bash
  echo "$JAVA_HOME"
  java -version
  command -v jdtls google-java-format mvn gradle
  ```
  On Arch Linux, `jdk-openjdk` places the default JDK under `/usr/lib/jvm/default`. If `JAVA_HOME` is unset, export `export JAVA_HOME=/usr/lib/jvm/default` in your shell profile (`~/.zprofile` or `~/.bash_profile`).
- **Enable:** `jdtls` is **automatically enabled** in [`lua/productivity/lsp_extra.lua`](lua/productivity/lsp_extra.lua#L28-L31) when `jdtls` is executable. `google-java-format` is configured in [`lua/productivity/formatting.lua`](lua/productivity/formatting.lua#L21).
- **Project root detection:** `nvim-lspconfig`'s `jdtls` config and `lua/productivity/finder.lua` detect `pom.xml`, `build.gradle`, `build.gradle.kts`, `settings.gradle`, `settings.gradle.kts`, and `.git`.
- **Test LSP & formatting:** Open a `.java` file inside a Maven/Gradle project, wait a few seconds for Eclipse JDT indexing, then check `:LspExtraStatus` and `:FormatInfo`.
- **Troubleshooting:**
  - `jdtls` requires a compatible JDK version (Arch's `jdk-openjdk` works for modern `jdtls`; if using an older project JDK, ensure `jdtls` itself runs on JDK 17/21+).
  - If workspace imports break after changing `pom.xml`/`build.gradle`, clear `~/.cache/jdtls` (or the workspace data directory under `~/.local/share/eclipse/` / `~/.cache/nvim/jdtls/`) and restart Neovim.

### Python

- **Install:**
  - Core & Ruff (`pacman`): `sudo pacman -S --needed python python-pipx ruff`
  - Type checker LSP: `paru -S --needed basedpyright` (preferred by `lsp_extra.lua`) OR `sudo pacman -S --needed pyright` (or `:Mason` -> `basedpyright`, `ruff`).
- **Virtual environments (`venv`):** Create project venvs with `python -m venv .venv`. `basedpyright` / `pyright` auto-detect `.venv` or read `pyproject.toml` / `pyrightconfig.json`.
- **Check installation:** `command -v python3 ruff basedpyright-langserver pyright-langserver`.
- **Enable:** `basedpyright` is **automatically enabled** (and preferred over `pyright` if both exist) in [`lua/productivity/lsp_extra.lua`](lua/productivity/lsp_extra.lua#L32-L39). `ruff` is configured as the external formatter in [`lua/productivity/formatting.lua`](lua/productivity/formatting.lua#L22).
- **Formatting & linting notes:** `<leader>f` runs `ruff format` on the whole buffer (range formatting is disabled for `ruff` in `formatting.lua` because `supports_range = false`). For Ruff linting diagnostics inside Neovim, you can optionally install `ruff` LSP and add `vim.lsp.enable("ruff")` in `lua/lsp.lua`.
- **Test:** Open a `.py` file and run `:LspExtraStatus` and `:FormatInfo`.

### SQL

- **Install:**
  - LSP: `paru -S --needed sqls` (or `go install github.com/sqls-server/sqls@latest`, or `:Mason` -> `sqls`; fallback `npm install -g sql-language-server`).
  - Formatter: `sudo pacman -S --needed sqlfluff` (or `pipx install sqlfluff`, or `pipx install sqlfmt`, or `pg_format`).
  - Database clients (optional, for running queries or connecting `sqls`): `sudo pacman -S --needed postgresql-libs mariadb-clients sqlite`.
- **Enable:** `sqls` is **automatically enabled** (preferred over `sqlls` if both exist) in [`lua/productivity/lsp_extra.lua`](lua/productivity/lsp_extra.lua#L40-L47). Formatting supports `sql`, `mysql`, and `plsql` using `sqlfluff` -> `sqlfmt` -> `pg_format` (`lua/productivity/formatting.lua`).
- **Connection configuration (`sqls`):** `sqls` reads `~/.config/sqls/config.yml` (or project-local config). Example for PostgreSQL, MySQL, and SQLite:
  ```yaml
  connections:
    - driver: sqlite3
      dataSourceName: ./local.db
    - driver: postgresql
      dataSourceName: "host=127.0.0.1 port=5432 user=<db_user> password=<db_password> dbname=<db_name> sslmode=disable"
    - driver: mysql
      dataSourceName: "<db_user>:<db_password>@tcp(127.0.0.1:3306)/<db_name>"
  ```
- **Safe credential handling:** **Never** commit database connection files, passwords, or `.env` files into `~/.config/nvim` or any Git repository. Store `sqls` credentials outside Git (e.g., `~/.config/sqls/config.yml` with `chmod 600 ~/.config/sqls/config.yml`) or use environment variables/placeholders.
- **Formatting note:** When no `.sqlfluff`, `pyproject.toml`, or `setup.cfg` exists in the project root, `formatting.lua` passes `--dialect ansi` to `sqlfluff`. Add a `.sqlfluff` file (`[sqlfluff]\ndialect = postgres`) for PostgreSQL/MySQL-specific syntax.

### JavaScript / TypeScript

- **Install:** `sudo pacman -S --needed nodejs npm prettier typescript-language-server` (also install `typescript`: `npm install -g typescript` or per project).
- **Formatting (Already configured):** `prettier` is configured in [`lua/productivity/formatting.lua`](lua/productivity/formatting.lua#L23-L33) for `javascript`, `javascriptreact`, `typescript`, `typescriptreact`, `json`, `jsonc`, `html`, `css`, `scss`, `yaml`, `markdown`.
- **LSP (Requires opt-in configuration change):** `typescript-language-server` (`ts_ls`) is **not** enabled in `lua/lsp.lua` or `lua/productivity/lsp_extra.lua` by default. To enable it, add `"ts_ls"` to `vim.lsp.enable({ ... })` in [`lua/lsp.lua`](lua/lsp.lua#L22-L27).
- **Test:** `:FormatInfo` on `.ts`/`.js` should show `prettier`; `:LspExtraStatus` will show `ts_ls` once enabled.

### Lua (Neovim Configuration Development)

- **Install:** `sudo pacman -S --needed lua-language-server stylua` (or `:Mason`).
- **Enable:** `lua_ls` is **always enabled** in [`lua/lsp.lua`](lua/lsp.lua#L14-L27) with `diagnostics = { globals = { "vim" } }`. `stylua` is configured in [`lua/productivity/formatting.lua`](lua/productivity/formatting.lua#L34).
- **Test:** Open `~/.config/nvim/init.lua` and run `:LspExtraStatus` (`lua_ls`) and `:FormatInfo` (`stylua`).

### Go and Rust

- **Install Go:** `sudo pacman -S --needed go gopls` (`gopls` also acts as formatter via LSP fallback).
- **Install Rust:** `sudo pacman -S --needed rust rust-analyzer` (or install via `rustup` + `rustup component add rust-analyzer rustfmt`).
- **Enable:** Both `gopls` and `rust_analyzer` are **always enabled** in [`lua/lsp.lua`](lua/lsp.lua#L22-L27).
- **Formatting note:** Neither `go` nor `rust` is listed in `formatters_by_ft` in [`lua/productivity/formatting.lua`](lua/productivity/formatting.lua#L15-L38), so pressing `<leader>f` falls back automatically to the attached LSP client (`gopls` or `rust_analyzer` via `rustfmt`).
- **Troubleshooting:**
  - `gopls` requires a `go.mod` file for multi-file projects (`go mod init example.com/app`).
  - `rust_analyzer` requires a `Cargo.toml` workspace/project and `rust-src` (`sudo pacman -S rust-src` or `rustup component add rust-src`) for standard library jump-to-definition.

---

## 9. LSP, Mason, and Formatter Guide

### Understanding the Tools

| Component | Purpose | Examples in This Config |
| :--- | :--- | :--- |
| **LSP Server** | Semantic code intelligence (definitions, references, hover, rename, diagnostics, completion) | `clangd`, `jdtls`, `basedpyright`, `sqls`, `lua_ls`, `marksman`, `gopls`, `rust_analyzer` |
| **Formatter** | Rewrites whitespace, indentation, line breaks | `clang-format`, `google-java-format`, `ruff`, `stylua`, `prettier`, `sqlfluff` |
| **Linter** | Static rule/style/bug checks (often integrated into LSP or formatter) | `clang-tidy` (inside `clangd`), `sqlfluff`, `ruff` |
| **Treesitter Parser** | Fast incremental syntax tree for highlighting, folding, and textobjects | 23 parsers in `lua/treesitter.lua` |
| **Compiler** | Compiles source code into executables or bytecode | `g++`, `clang++`, `javac`, `go`, `rustc` |

### How Mason Works Here

- `require("mason").setup()` runs in [`lua/lsp.lua`](lua/lsp.lua#L1).
- `mason-lspconfig.nvim` is **not** installed; Mason does not auto-install servers on startup.
- Open Mason with `:Mason`. Use `/` to search, `i` to install, `u` to update, `X` to uninstall, `q` to close.
- Mason installs binaries into `~/.local/share/nvim/mason/bin`, which is added to Neovim's `PATH` before `productivity.setup()` runs—so optional servers installed via `:Mason` (`clangd`, `jdtls`, `basedpyright`, `sqls`) are automatically picked up by `lsp_extra` on next startup (or immediately by running `:LspExtraEnable`).

### Verifying & Adding LSP Servers

- **Check attached clients & optional binaries:** `:LspExtraStatus` (or `<leader>lI`) or `:checkhealth vim.lsp`.
- **Inspect raw attached client object:** `:lua =vim.lsp.get_clients({ bufnr = 0 })`
- **Enable optional servers after installing via Mason mid-session:** `:LspExtraEnable`
- **Register a server not yet enabled** (e.g. `ts_ls`, `bashls`, `yamlls`, `jsonls`):
  1. Ensure the binary is installed (via `pacman`, `npm`, or `:Mason`).
  2. Add its `nvim-lspconfig` name to `vim.lsp.enable({ ... })` in [`lua/lsp.lua`](lua/lsp.lua#L22-L27) (or add an entry to `M.config.servers` in [`lua/productivity/lsp_extra.lua`](lua/productivity/lsp_extra.lua#L15-L48) for executable-checked auto-enabling).
  3. Restart Neovim (`<leader>re`).

### Formatting System (`lua/productivity/formatting.lua`)

- **Priority order on `<leader>f` or `:Format`:**
  1. **External CLI formatter** from `formatters_by_ft` (first installed executable wins).
  2. **Single-client LSP fallback** (`textDocument/formatting` or `textDocument/rangeFormatting`), skipping any client in `lsp_ignore`. Only one client runs to avoid conflicting edits.
- **Visual range safety:**
  - `clang-format` and `google-java-format` support line ranges (`supports_range = true`).
  - Formatters without safe range support (`ruff`, `prettier`, `stylua`, `sqlfluff`, `sqlfmt`, `pg_format`) will **not** silently format the whole file in Visual mode; they try an LSP range-formatting client and warn if none is attached.
- **Check active formatter for current buffer:** `:FormatInfo`
- **Format-on-save:** **Disabled by default** (`format_on_save = false`).
  - Toggle globally: `<leader>tf` or `:FormatToggle`
  - Toggle for current buffer only: `:FormatToggle!`
  - Disable temporarily via variable: `:let b:disable_autoformat = 1` or `:let g:disable_autoformat = 1`
- **Test format-on-save:** Run `:FormatToggle`, misindent a line, save (`:w`), and confirm it reformats cleanly; check `:FormatInfo` to verify state.

---

## 10. Plugin Management (`vim.pack`)

This configuration uses Neovim 0.12's **built-in `vim.pack`** plugin manager (`:help vim.pack`). Do **not** install `lazy.nvim` or `packer.nvim`.

### Where Plugins Are Managed

- **Declarations:** [`lua/pack.lua`](lua/pack.lua#L1-L9) (`vim.pack.add({ ... })`)
- **Helper commands:** [`lua/commands.lua`](lua/commands.lua#L1-L21) (`:PackAdd`, `:PackDel`, `:PackUpdate`)
- **Lockfile:** [`nvim-pack-lock.json`](nvim-pack-lock.json) (tracks exact `rev` and `src` per plugin)
- **Install directory on disk:** `~/.local/share/nvim/site/pack/core/opt/<plugin-name>`

### Common `vim.pack` Operations

1. **Add a plugin permanently:**
   Add its Git URL (or `{ src = "...", branch = "...", version = "..." }` table) inside `vim.pack.add({ ... })` in [`lua/pack.lua`](lua/pack.lua#L1-L9), add its `require(...).setup()` below, and restart Neovim (`<leader>re`). `vim.pack` installs it and updates `nvim-pack-lock.json`.
2. **Test a plugin temporarily:**
   Run `:PackAdd https://github.com/<owner>/<repo>` (or `:lua vim.pack.add({ "https://github.com/<owner>/<repo>" })`). Note that unless you also add it to `lua/pack.lua`, it won't auto-load after a restart; remove it afterward with `:PackDel <plugin-name>`.
3. **Add plugin dependencies:**
   Include the dependency repository URL in the same `vim.pack.add({ ... })` list before configuring the dependent plugin (just as `friendly-snippets` and `mini.nvim` are both listed in `lua/pack.lua`).
4. **Update all plugins:**
   Run `:PackUpdate` (or `:lua vim.pack.update()`). Neovim opens a confirmation tab showing pending commits:
   - Execute `:w` (`:write`) in the confirmation buffer to apply updates and update `nvim-pack-lock.json`.
   - Execute `:q` (`:quit`) to discard updates.
   - Restart Neovim (`<leader>re`) to load updated code.
5. **Update a single plugin:**
   Run `:PackUpdate <plugin-name>` (e.g., `:PackUpdate mini.nvim`), then `:w` to confirm and `<leader>re` to restart.
6. **Remove a plugin completely:**
   1. Delete its entry and `setup()` code from [`lua/pack.lua`](lua/pack.lua) (otherwise `vim.pack.add` will reinstall it on next launch!).
   2. Run `:PackDel <plugin-name>` (e.g., `:PackDel vim-fugitive`).
   3. Restart Neovim (`<leader>re`).
7. **Revert a broken plugin update:**
   1. Restore the lockfile from Git:
      ```bash
      git -C ~/.config/nvim checkout HEAD -- nvim-pack-lock.json
      ```
   2. Restart Neovim (`<leader>re`).
   3. Run `:lua vim.pack.update({ "<plugin-name>" }, { offline = true, target = "lockfile" })`, review, and `:w` to confirm.
8. **Inspect installed plugins (offline):**
   Run `:lua vim.pack.update(nil, { offline = true })` (navigate with `[[` / `]]` or `gO`).
9. **Synchronize plugins across devices:**
   Commit and push `lua/pack.lua` + `nvim-pack-lock.json` on Device A; pull on Device B and run `:restart`, then `:lua vim.pack.update(nil, { target = "lockfile" })` (and `:PackDel` any removed plugin).

---

## 11. Git Workflow

Keep your Neovim configuration under clean version control across machines:

1. **Clone onto a machine:**
   ```bash
   git clone <your-repo-url> ~/.config/nvim
   ```
2. **Pull updates on another device:**
   ```bash
   cd ~/.config/nvim
   git pull --rebase
   ```
   Then start/restart Neovim and run `:lua vim.pack.update(nil, { target = "lockfile" })` if `nvim-pack-lock.json` changed.
3. **Everyday change & commit workflow:**
   ```bash
   cd ~/.config/nvim
   git status                         # Verify no untracked logs or secret files
   git diff                           # Inspect exact line changes
   git add init.lua lua/ nvim-pack-lock.json README.md .gitignore
   git diff --cached                  # Review staged changes before committing
   git commit -m "Describe your change clearly"
   git push
   ```
4. **Resolving merge conflicts:**
   - Pull with `git pull --rebase` (or `git pull`).
   - Open conflicted files in Neovim (`<leader>pm` picks modified Git files, or `<leader>gg` opens Fugitive) and use `<leader>gd` (`:Gvdiffsplit`) to inspect base/ours/theirs splits.
   - If `nvim-pack-lock.json` conflicts, keep the version matching your desired plugin state, then run `:restart` and `:lua vim.pack.update(nil, { target = "lockfile" })`.
   - Stage resolved files (`git add <file>`) and finish with `git rebase --continue` (or `git commit`).
5. **Pre-push security hygiene:**
   - Never use `git add -A` blindly without checking `git status` first.
   - Confirm `.gitignore` excludes `nvim.log`, `*.log`, `Session.vim`, `.env*`, `*.key`, `*.pem`.
   - Run `gitleaks detect --source ~/.config/nvim --verbose` before pushing.

---

## 12. Troubleshooting Handbook

| Symptom | Likely Cause | Diagnostic Command | Solution |
| :--- | :--- | :--- | :--- |
| **Neovim fails to start / Lua error on startup** | Syntax error in a Lua module, missing plugin on disk, or Neovim < 0.12 | `nvim -V1` or `:messages` | Inspect error traceback; start cleanly with `nvim --clean` to edit broken file; verify `nvim --version >= 0.12.0` |
| **Plugin fails to load / missing dependency** | Interrupted clone, offline first launch, or missing `git` | `:checkhealth vim.pack`, `:messages` | Ensure `git` is installed and internet is up; delete broken folder in `~/.local/share/nvim/site/pack/core/opt/` and restart Neovim |
| **MiniFiles (`-`) not working** | `mini.nvim` not installed or `netrw` interference | `:lua =_G.MiniFiles`, `:messages` | Ensure `vim.pack` installed `mini.nvim` (`:PackUpdate mini.nvim`); check `:checkhealth` |
| **MiniPick (`<leader>pf` / `<leader>pg`) slow or failing** | Missing `ripgrep` (`rg`) or `fd` | `:ProductivityHealth`, `command -v rg fd` | `sudo pacman -S --needed ripgrep fd` |
| **Keymaps not working** | Leader timing, conflicting mapping, or mode mismatch | `:verbose map <leader>f` or `<leader>pk` | Run `:verbose map <key>` to see which file/line owns the mapping; remember `<leader>` is `<Space>` |
| **LSP not attaching to buffer** | Binary missing from `PATH`, wrong filetype, or server not enabled | `:LspExtraStatus`, `:checkhealth vim.lsp`, `:set ft?` | Install binary (`pacman`/AUR/`:Mason`), verify project root marker (`pom.xml`, `.git`, etc.), or enable server in `lua/lsp.lua`; run `:LspExtraEnable` |
| **Completion menu missing** | `mini.completion` not active or LSP server not attached | `:LspExtraStatus`, `:lua =_G.MiniCompletion` | Verify an LSP client is attached; use `<C-n>` / `<C-p>` or `<CR>` when popup menu item is selected |
| **Go to definition (`gd`) failing** | No LSP attached, project unindexed, or missing `compile_commands.json` / `rust-src` | `:LspExtraStatus`, `:LspInfo` (or `:checkhealth vim.lsp`) | Ensure project root is detected (`:ProjectRoot`), generate `compile_commands.json` for C++, or install `rust-src` for Rust |
| **Formatting (`<leader>f`) not working** | External CLI formatter missing and no formatting LSP attached; or Visual selection on non-range formatter | `:FormatInfo`, `:ProductivityHealth` | Install the expected formatter (`clang-format`, `stylua`, `ruff`, `prettier`, `google-java-format`, `sqlfluff`); use Normal mode `<leader>f` for full-buffer formatters |
| **Treesitter parser missing / no highlighting** | Missing `tree-sitter-cli` (`>= 0.26.1`), `gcc`/`clang`, `tar`, or `curl` | `:checkhealth nvim-treesitter` | `sudo pacman -S --needed tree-sitter-cli gcc tar curl`, then restart Neovim or run `:TSInstall <lang>` |
| **Java (`jdtls`) errors or fails to attach** | Wrong `JAVA_HOME`, missing `jdtls`, or corrupted JDT workspace cache | `:LspExtraStatus`, `:checkhealth vim.lsp` | Install `jdk-openjdk` + `jdtls`; set `export JAVA_HOME=/usr/lib/jvm/default`; clear `~/.cache/jdtls` if project import is stuck |
| **`sqls` errors** | Missing/invalid `~/.config/sqls/config.yml` or unreachable DB | `:LspExtraStatus`, `:messages` | Verify `sqls` binary and local `~/.config/sqls/config.yml` syntax/credentials without committing secrets |
| **`clangd` errors on C++ headers/flags** | Missing `compile_commands.json` or non-default C++ standard | `:LspExtraStatus`, `clangd --version` | Export `compile_commands.json` via CMake or add `CompileFlags: { Add: [-std=c++20] }` in `.clangd` |
| **Terminal (`<leader>th`) issues** | Shell exit error or stuck running job when closing | `:messages`, `<leader>tp` | Use `<C-\><C-\>` to exit Terminal mode, `<A-h/j/k/l>` to move windows, `:TermClose!` to force-close a stuck terminal |
| **Git (`<leader>gp` / `<leader>gg`) issues** | Not inside a Git repository or `git` missing | `:ProductivityHealth`, `git status` | Initialize/open a valid Git repo; run `:ProductivityHealth` |
| **Session restore issues** | Session not saved yet for current project root | `<leader>Sp` (`:SessionPick`), `:ProjectRoot` | Save first with `<leader>Ss` (`:SessionSave`); sessions are keyed by `<project>__<sha256>.vim` in `~/.local/share/nvim/sessions` |
| **Startup performance problems** | Slow LSP startup or large file folding/Treesitter | `nvim --startuptime /tmp/startup.log` | Inspect `/tmp/startup.log`; note `folding.lua` already degrades `>100 KB` to indent and `>1 MB` to manual folding |
| **`nvim.log` error: `tempdir root has invalid permissions (40777): /tmp/nvim.<user>`** | `/tmp/nvim.<user>` created with world-writable permissions (`0777`) | `ls -ld /tmp/nvim.*` | Run `chmod 700 /tmp/nvim.<your-username>` (or remove stale dir when Neovim is closed so Neovim recreates it with `0700`) |
| **`<leader>eb` does not select indent block** | `editing.lua` maps `select_code_block()` to `vii`, whereas `mini.ai` registers indent under `iI` | Inspect `lua/productivity/editing.lua` | Use `viI` / `vaI` directly until `select_code_block()` is updated to `viI` |

---

## 13. Backup and Recovery

### Create a Full Backup

```bash
TS=$(date +%Y%m%d-%H%M%S)
mkdir -p ~/nvim-backups/$TS
cp -a ~/.config/nvim ~/nvim-backups/$TS/config-nvim
[ -e ~/.local/share/nvim ] && cp -a ~/.local/share/nvim ~/nvim-backups/$TS/share-nvim
[ -e ~/.local/state/nvim ] && cp -a ~/.local/state/nvim ~/nvim-backups/$TS/state-nvim
```

### Restore Configuration from Backup

```bash
rm -rf ~/.config/nvim
cp -a ~/nvim-backups/<timestamp>/config-nvim ~/.config/nvim
```

### Recover from a Broken Plugin Update

```bash
cd ~/.config/nvim
git checkout HEAD -- nvim-pack-lock.json
```

Then open Neovim and run:

```vim
:lua vim.pack.update(nil, { offline = true, target = "lockfile" })
```

Confirm with `:w` and restart (`<leader>re`).

### Reset Plugin Installations Safely (Without Touching Your Config)

If `~/.local/share/nvim/site/pack/core/opt` becomes corrupted:

```bash
mv ~/.local/share/nvim/site/pack/core/opt ~/.local/share/nvim/site/pack/core/opt.broken.$(date +%Y%m%d-%H%M%S)
nvim
```

`vim.pack` will cleanly re-clone every plugin at the exact revisions in `nvim-pack-lock.json`.

### Avoid Losing Custom Changes

- Never delete `~/.config/nvim` before committing (`git commit`) or copying a backup.
- Check `git -C ~/.config/nvim status` and `git -C ~/.config/nvim diff` before pulling or resetting.

---

## 14. Customization Guide

### Where to Modify Each Part

| What You Want to Change | File to Edit | Notes / Pattern |
| :--- | :--- | :--- |
| **Core editor options** | [`lua/options.lua`](lua/options.lua) | Set `vim.opt.*` (tabs, wrap, scrolloff, clipboard) |
| **General keymaps** | [`lua/keymaps.lua`](lua/keymaps.lua) | Use `vim.keymap.set(mode, lhs, rhs, { desc = "..." })` |
| **Plugins & `mini.*` core setup** | [`lua/pack.lua`](lua/pack.lua) | Add plugins to `vim.pack.add({ ... })` and configure below |
| **Pack user commands** | [`lua/commands.lua`](lua/commands.lua) | Add `vim.pack` wrapper commands |
| **Treesitter parsers** | [`lua/treesitter.lua`](lua/treesitter.lua) | Add parser names to `ensure_installed` |
| **Always-enabled LSPs & Mason** | [`lua/lsp.lua`](lua/lsp.lua) | Add `vim.lsp.config(name, opts)` and `vim.lsp.enable({ ... })` |
| **Optional/conditional LSPs** | [`lua/productivity/lsp_extra.lua`](lua/productivity/lsp_extra.lua) | Add `{ bin = "...", config = {...} }` to `M.config.servers` |
| **Formatters & format-on-save** | [`lua/productivity/formatting.lua`](lua/productivity/formatting.lua) | Edit `FORMATTERS` / `formatters_by_ft` or pass options via `productivity.setup()` |
| **Productivity module options / disable a module** | [`init.lua`](init.lua#L11) | Pass options table to `require("productivity").setup({ ... })` |
| **CP / language-specific overrides** | `after/ftplugin/<ft>.lua` (create if desired) | Automatically loaded by Neovim for that filetype without cluttering `init.lua` |

### Examples Following This Architecture

#### Disable or Configure Productivity Modules in `init.lua`

```lua
require("productivity").setup({
    formatting = {
        format_on_save = true, -- Enable globally if desired
        timeout_ms = 3000,
    },
    session = {
        autowrite = false,
    },
    -- Disable any single module by setting it to false:
    -- folding = false,
})
```

#### Add TypeScript Language Server (`ts_ls`) in `lua/lsp.lua`

```lua
vim.lsp.enable({
    "lua_ls",
    "marksman",
    "gopls",
    "rust_analyzer",
    "ts_ls",
})
```

#### Add a C++ Competitive Programming Template Safely (Optional Enhancement)

Create `~/.config/nvim/after/ftplugin/cpp.lua` (not currently present in the repo) if you want a buffer-local mapping or `:CppTemplate` command without touching `lua/keymaps.lua`:

```lua
-- Example ~/.config/nvim/after/ftplugin/cpp.lua
vim.opt_local.makeprg = "g++ -std=c++20 -O2 -Wall -Wextra -Wshadow -o %:r %"
```

---

## 15. Maintenance Checklist

### New Device Checklist
- [ ] Install Arch system dependencies (`neovim`, `git`, `ripgrep`, `fd`, `unzip`, `tar`, `curl`, `base-devel`, `tree-sitter-cli`, clipboard tool)
- [ ] Clone config to `~/.config/nvim`
- [ ] Install language servers & formatters (`pacman`, AUR, `pipx`, `npm`, `go`, or `:Mason`)
- [ ] Launch `nvim`, let `vim.pack` & Treesitter finish, then `:restart`
- [ ] Verify `:ProductivityHealth`, `:LspExtraStatus`, `:FormatInfo`, `:checkhealth`

### Plugin Update Checklist
- [ ] Run `:PackUpdate` (or `:PackUpdate <name>`)
- [ ] Review diff in confirmation tab; press `:w` to accept or `:q` to abort
- [ ] Run `:restart` and test basic workflows (`-`, `<leader>pf`, `<leader>f`, `<leader>gg`)
- [ ] Commit updated `nvim-pack-lock.json`

### Adding a Language Checklist
- [ ] Install compiler/runtime, LSP server, and formatter
- [ ] Add Treesitter parser name to `ensure_installed` in `lua/treesitter.lua`
- [ ] Enable LSP in `lua/lsp.lua` or `lua/productivity/lsp_extra.lua`
- [ ] Add formatter in `lua/productivity/formatting.lua` if not already mapped
- [ ] Test with `:LspExtraStatus`, `:FormatInfo`, and `<leader>f`

### Adding a Plugin Checklist
- [ ] Add repository URL/table to `vim.pack.add({ ... })` in `lua/pack.lua`
- [ ] Add `setup()` and documented keymaps without colliding with existing mappings
- [ ] Restart Neovim (`<leader>re`) and verify `nvim-pack-lock.json` updated

### Pre-Commit & Security Checklist
- [ ] Run `git status` and `git diff` — ensure no `.log`, `Session.vim`, `.env`, keys, or personal paths are staged
- [ ] Run `gitleaks detect --source ~/.config/nvim --verbose` (or `gitleaks git ~/.config/nvim`)
- [ ] Verify `nvim-pack-lock.json` is tracked and valid JSON
- [ ] Verify `README.md` shortcuts match source files if keymaps changed
- [ ] Commit and push cleanly
