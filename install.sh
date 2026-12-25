#!/usr/bin/env bash
# Link the dotfiles and apply the settings that live in commands, not files.
# Safe to run again: links already in place are left alone, and any other file
# in the way is kept next to it as <file>.bak.<timestamp>.
set -euo pipefail

DOTFILES=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
STAMP=$(date +%s)

has() { command -v "$1" >/dev/null 2>&1; }
step() { printf '\n==> %s\n' "$*"; }

install_stow() {
  has stow && return
  step "Installing stow"
  if has omarchy; then omarchy pkg add stow
  elif has pacman; then sudo pacman -S --needed stow
  elif has brew; then brew install stow
  else echo "Install GNU Stow first" >&2; exit 1
  fi
}

# Move aside whatever stow would refuse to replace.
backup_conflicts() {
  local src target
  while IFS= read -r -d '' src; do
    target="$HOME/${src#"$DOTFILES/$1/"}"
    [[ $target -ef $src ]] && continue
    if [[ -e $target || -L $target ]]; then
      mv "$target" "$target.bak.$STAMP"
      echo "backup: $target.bak.$STAMP"
    fi
  done < <(find "$DOTFILES/$1" -type f -print0)
}

link() {
  local pkg
  for pkg in "$@"; do
    step "Linking $pkg"
    backup_conflicts "$pkg"
    stow --dir="$DOTFILES" --target="$HOME" "$pkg"
  done
}

setup_omarchy() {
  local app

  step "Default browser: Firefox"
  if [[ $(omarchy default browser) != firefox ]]; then
    has firefox || omarchy install browser firefox
    omarchy default browser firefox
  fi

  step "Removing unused web apps"
  for app in ChatGPT "Google Messages" HEY; do
    if [[ -e "$HOME/.local/share/applications/$app.desktop" ]]; then
      OMARCHY_REMOVE_NOTIFY=false omarchy webapp remove "$app"
    fi
  done

  # Omarchy sends email links to HEY unless told otherwise.
  step "Email links: Firefox"
  xdg-mime default firefox.desktop x-scheme-handler/mailto

  step "App icons: original"
  omarchy icons set original

  step "Reloading the desktop"
  hyprctl reload || echo "Hyprland is not running; it loads at next login"
  omarchy restart shell || echo "The shell loads at next login"

  if [[ ! -d "$HOME/.config/omarchy/plugins/ljesparis.sysmon" ]]; then
    echo "The bar's sysmon widget is missing; see the omarchy note in README.md"
  fi
}

install_stow
link shell tmux nvim

if has omarchy; then
  # Real directories, so apps never write their own files into the repo.
  mkdir -p "$HOME/.config/hypr" "$HOME/.config/omarchy" "$HOME/.local/bin" \
    "$HOME/.local/share/applications" "$HOME/.local/share/icons/hicolor/48x48/apps"
  link omarchy hypr
  setup_omarchy
fi

step "Done"
