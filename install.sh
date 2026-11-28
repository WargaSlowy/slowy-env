#!/usr/bin/env bash
set -euo pipefail

info() { printf '[info] %s\n' "$*"; }
warn() { printf '[warn] %s\n' "$*" >&2; }
die()  { printf '[error] %s\n' "$*" >&2; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if ! command -v pacman >/dev/null 2>&1; then
  die "this installer is intended for Arch Linux (pacman not found)"
fi

if [ "${EUID:-$(id -u)}" -eq 0 ]; then
  die "run this script as a normal user, it will use sudo when needed"
fi

packages=(
  hyprland
  python
  pipewire
  pipewire-pulse
  networkmanager
  bluez
  bluez-utils
)

info "updating system packages..."
sudo pacman -Syu --noconfirm

info "installing minimal requirements..."
sudo pacman -S --needed --noconfirm "${packages[@]}"

if command -v quickshell >/dev/null 2>&1; then
  info "quickshell is already installed"
else
  aur_helper=""
  for h in yay paru; do
    if command -v "$h" >/dev/null 2>&1; then
      aur_helper="$h"
      break
    fi
  done

  if [ -n "$aur_helper" ]; then
    info "installing quickshell with $aur_helper..."
    "$aur_helper" -S --needed --noconfirm quickshell-git
  else
    warn "quickshell was not installed"
    warn "install it with an AUR helper (for example: yay -S quickshell-git) or follow https://quickshell.outfoxxed.me/"
  fi
fi

info "enabling NetworkManager and bluetooth services..."
sudo systemctl enable --now NetworkManager
sudo systemctl enable --now bluetooth

info "installing the rice..."
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell"
target="$config_dir/slowy"
source_dir="$SCRIPT_DIR/quickshell/slowy"

if [ ! -d "$source_dir" ]; then
  die "could not find $source_dir"
fi

mkdir -p "$config_dir"

if [ -L "$target" ]; then
  current="$(readlink -f "$target")"
  wanted="$(readlink -f "$source_dir")"
  if [ "$current" = "$wanted" ]; then
    info "quickshell config already linked"
  else
    warn "$target already points to $current, skipping"
  fi
elif [ -e "$target" ]; then
  warn "$target already exists, skipping to avoid overwriting it"
else
  ln -s "$source_dir" "$target"
  info "linked $target -> $source_dir"
fi

info "done, system updated, requirements installed, and rice linked"