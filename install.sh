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
  curl
  libnotify
  wl-clipboard
  grim
  slurp
  brightnessctl
  cava
  starship
  fastfetch
  btop
  hyprsunset
  cliphist
  libqalculate
  gpu-screen-recorder
  xdg-user-dirs
)

config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell"
target="$config_dir/slowy"
source_dir="$SCRIPT_DIR/quickshell/slowy"

printf '\n slowy-env installer \n\n'
info "this script will do these steps:"
printf '  1. Update system packages with pacman -Syu\n'
printf '  2. Install required packages\n'
printf '  3. Install Quickshell if it is missing and an AUR helper is available\n'
printf '  4. Enable NetworkManager and bluetooth services\n'
printf '  5. Link the slowy Quickshell config into your system\n'
printf '  6. Link terminal/app configs like starship, cava, btop, fastfetch, kitty, and ghostty\n'
printf '  7. Link NvChad nvim config if Neovim is installed\n'
printf '\n'

info "packages that will be installed (if needed):"
for pkg in "${packages[@]}"; do
  printf '  - %s\n' "$pkg"
done
printf '\n'

info "quickshell config that will be installed:"
printf '  - source: %s\n' "$source_dir"
printf '  - target: %s\n' "$target"
if [ -d "$source_dir" ]; then
  printf '  - config contents:\n'
  for item in "$source_dir"/*; do
    [ -e "$item" ] || continue
    printf '    - %s\n' "$(basename "$item")"
  done
else
  warn "config source directory was not found at $source_dir"
fi
printf '\n'

info "updating system packages..."
sudo pacman -Syu --noconfirm

info "installing required packages..."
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
    info "quickshell is missing, installing quickshell-git with $aur_helper..."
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
if [ ! -d "$source_dir" ]; then
  die "could not find $source_dir"
fi

mkdir -p "$config_dir"

if [ -L "$target" ]; then
  current="$(readlink -f "$target")"
  wanted="$(readlink -f "$source_dir")"
  if [ "$current" = "$wanted" ]; then
    info "quickshell config already linked: $target -> $source_dir"
  else
    warn "$target already points to $current, skipping"
  fi
elif [ -e "$target" ]; then
  warn "$target already exists, skipping to avoid overwriting it"
else
  ln -s "$source_dir" "$target"
  info "linked $target -> $source_dir"
fi

info "linking terminal and app configs..."
term_dir="$source_dir/term"
link_term() {
  local src="$1"
  local dest="$2"
  local dest_dir
  dest_dir="$(dirname "$dest")"

  if [ ! -e "$src" ]; then
    warn "missing config source: $src"
    return
  fi

  mkdir -p "$dest_dir"

  if [ -L "$dest" ]; then
    local current wanted
    current="$(readlink -f "$dest")"
    wanted="$(readlink -f "$src")"
    if [ "$current" = "$wanted" ]; then
      info "already linked: $dest"
    else
      warn "$dest already points to $current, skipping"
    fi
  elif [ -e "$dest" ]; then
    warn "$dest already exists, skipping to avoid overwriting it"
  else
    ln -s "$src" "$dest"
    info "linked $dest -> $src"
  fi
}

link_term "$term_dir/starship.toml" "$HOME/.config/starship.toml"
link_term "$term_dir/cava" "$HOME/.config/cava"
link_term "$term_dir/btop" "$HOME/.config/btop"
link_term "$term_dir/fastfetch" "$HOME/.config/fastfetch"
link_term "$term_dir/kitty" "$HOME/.config/kitty"
link_term "$term_dir/ghostty" "$HOME/.config/ghostty"
link_term "$term_dir/gtk-3.0" "$HOME/.config/gtk-3.0"
link_term "$term_dir/gtk-4.0" "$HOME/.config/gtk-4.0"
link_term "$term_dir/qtengine.colors" "$HOME/.config/qtengine.colors"

if command -v nvim >/dev/null 2>&1; then
  info "neovim detected, linking NvChad pre-config..."
  link_term "$SCRIPT_DIR/nvim" "$HOME/.config/nvim"
else
  warn "neovim not found, skipping nvim config (install neovim, then re-run to link $SCRIPT_DIR/nvim)"
fi

printf '\n'
info "done"
printf '  - system packages updated\n'
printf '  - required packages installed\n'
printf '  - services enabled: NetworkManager, bluetooth\n'
printf '  - quickshell config linked to: %s\n' "$target"
printf '  - terminal/app configs linked where safe\n'
printf '  - nvim config linked when neovim is present\n'
