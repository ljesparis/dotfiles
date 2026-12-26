# dotfiles

Managed with [GNU Stow](https://www.gnu.org/software/stow/). Each top-level
directory is a *package* whose contents mirror `$HOME`.

## Layout

```
dotfiles/
├── tmux/                         # package
│   ├── .tmux.conf                → ~/.tmux.conf
│   └── .config/tmux/tmux.conf    → ~/.config/tmux/tmux.conf
├── shell/
│   ├── .bashrc                   → ~/.bashrc
│   └── .zshrc                    → ~/.zshrc
├── nvim/
│   └── .config/nvim/             → ~/.config/nvim/
├── omarchy/
│   ├── .config/omarchy/          → ~/.config/omarchy/ (shell.json, shell.toml)
│   ├── .local/share/applications → web launchers that open in Firefox
│   ├── .local/share/icons        → GitHub icon
│   └── .local/bin                → Zoom link handler
├── hypr/
│   ├── .config/hypr/bindings.lua → ~/.config/hypr/bindings.lua
│   └── .local/bin/restore-minimized
└── install.sh                    # links everything and runs the setup commands
```

## Apply on a new machine

```bash
git clone https://github.com/ljesparis/dotfiles.git ~/dotfiles
~/dotfiles/install.sh
```

`install.sh` installs stow if needed, links the packages, and on Omarchy also
sets Firefox as the default browser, removes the ChatGPT, Google Messages and
HEY launchers, opens email links in Firefox and picks the `original` icon set. It can be run again at any time.
Files in the way are kept as `<file>.bak.<timestamp>`.

To link a single package by hand: `cd ~/dotfiles && stow <pkg>`.

## Remove a package

```bash
cd ~/dotfiles && stow -D tmux
```

## Add a new package

```bash
mkdir -p ~/dotfiles/<pkg>/<path-under-home>
mv ~/<path-under-home>/file ~/dotfiles/<pkg>/<path-under-home>/file
cd ~/dotfiles && stow <pkg>
```

## Notes

- **tmux**: `~/.config/tmux/tmux.conf` (Omarchy base) sources `~/.tmux.conf`
  (personal overrides) at its end. Both tracked. TPM plugins
  (`~/.tmux/plugins/tpm`) are not vendored — clone separately, then
  `prefix + I` to install.
- **shell**: `.bashrc` (Linux/bash) and `.zshrc` (macOS/zsh). External tool
  loads (rust, uv, zig, mason, omarchy) are existence-guarded, so a machine
  missing them won't error on shell start. macOS needs `stty -ixon` for the
  tmux `C-s` prefix — already in `.zshrc`.
- **nvim**: config vendored (previously a standalone repo). `lazy-lock.json`
  pins plugin versions; lazy.nvim installs on first launch. Plugin installs
  live in `~/.local/share/nvim` — not tracked.
  Debugging (C, C++, Odin, Zig, Python) is set up in `after/plugin/dap.lua`;
  mason installs the adapters on first launch. Zig projects need
  `.use_llvm = true` in `build.zig`'s `addExecutable` to show variables.
- **waybar**: config vendored, split into modular jsonc
  (`center/left-hand/right-hand.jsonc` + `modules/`) plus `style.css`.
  Hyprland/Omarchy bar. Linux only. The weather module needs
  [`wttrbar`](https://github.com/bjesus/wttrbar) — not vendored. Install with
  `paru -S wttrbar` (AUR), or user-local without root via
  `cargo install --git https://github.com/bjesus/wttrbar` (lands in
  `~/.cargo/bin`). The module execs `$HOME/.cargo/bin/wttrbar`; adjust the path
  in `modules/custom.jsonc` if you install it elsewhere.
- **omarchy**: `shell.json` holds the Omarchy shell config (dock, bar, idle).
  Linux only. `omarchy dock` / `omarchy bar` write through the symlink, so
  changes show up in `git diff`.
  The bar depends on [`sysmon`](https://github.com/ljesparis/sysmon), a CPU and
  memory widget — not vendored. It needs Zig 0.17.1 to build. Install with
  `git clone https://github.com/ljesparis/sysmon.git && ./sysmon/install.sh`.
  The icon set is stored in `~/.local/state`, where Omarchy replaces the file,
  so `install.sh` sets it with a command instead of a link. The Zoom
  launcher holds the absolute path `/home/ljesparis`.
- **hypr**: only `bindings.lua`; the other Hyprland files are Omarchy defaults.
- **macOS extras**: Ghostty needs `macos-option-as-alt = true` in
  `~/.config/ghostty/config` for the `M-h/j/k/l` tmux pane navigation.
