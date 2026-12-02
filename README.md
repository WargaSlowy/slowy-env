[![join on discord](https://img.shields.io/badge/join_on_discord-5865F2?logo=discord&logoColor=white)](https://discord.gg/xkvjwsDrnx)

![image](.github/banner.png)

![bar_slowy_1.png](.github/showcase/bar_slowy_1.png)
![vdx_slowy_1.png](.github/showcase/vdx_slowy_1.png)

| launcher    | keybinding |
| -------- | ------- |
| ![launcher](.github/showcase/launcher_1.png)<br> three configuration of launcher | ![keybinding](.github/showcase/keybindings.png) |

| notification    | widget |
| -------- | ------- |
| ![notification](.github/showcase/push_notification.png)  | ![pomodoro](.github/showcase/widget.png) |

| greetings    | configuration settings |
| -------- | ------- |
| ![greetings](.github/showcase/custom_greetings.png)  | ![config_settings](.github/showcase/config_settings.png)    |


| file manager (Yazi)    | neovim |
| -------- | ------- |
| ![yazi](.github/showcase/yazi.png)  | ![config_settings](.github/showcase/neovim.png)    |


**wallpaper changer**

![wallpaper_change](.github/showcase/wallpaper_changer.png)

## Requirements

Before installing this config, make sure your system has these:

### System

- A Linux distro with Wayland support (Arch Linux is the main target for the included installer)
- [Hyprland](https://hyprland.org/) as your Wayland compositor
- A working audio, network, and bluetooth setup

### Dependencies

- [Quickshell](https://quickshell.outfoxxed.me/) (this whole config runs on it)
- Python 3 (used by a few helper scripts)
- PipeWire (for audio stuff)
- NetworkManager (for network controls)
- BlueZ / Bluetooth support (for bluetooth controls)
- Git (for cloning this repo)
- curl (used by helper scripts and services)
- libnotify (`notify-send` for notifications)
- wl-clipboard (`wl-copy` for clipboard actions)
- grim and slurp (for screenshots and region capture)
- brightnessctl (for brightness control)
- cava (audio visualizer)
- Starship (shell prompt config included in `quickshell/slowy/term/starship.toml`)
- fastfetch (terminal fetch config included)
- btop (system monitor config included)
- hyprsunset (night light)
- cliphist (clipboard history)
- libqalculate (`qalc` for launcher calculator)
- gpu-screen-recorder (screen recording)

### Optional

- Fonts, icons, and wallpapers that match your setup
- An AUR helper like `yay` or `paru` if you want `install.sh` to install Quickshell automatically on Arch

## Install the requirements

How you install these depends on your distro, but here is the general idea.

### Arch Linux

```bash
sudo pacman -S hyprland python pipewire pipewire-pulse networkmanager bluez bluez-utils \
  curl libnotify wl-clipboard grim slurp brightnessctl cava starship fastfetch btop \
  hyprsunset cliphist libqalculate gpu-screen-recorder xdg-user-dirs
```

For Quickshell, follow the [official install guide](https://quickshell.outfoxxed.me/).

### Ubuntu / Debian

```bash
sudo apt install python3 pipewire network-manager bluez curl libnotify-bin wl-clipboard grim slurp brightnessctl cava fastfetch btop libqalculate2 xdg-user-dirs
```

Some packages like Hyprland, Quickshell, Starship, hyprsunset, cliphist, and gpu-screen-recorder may need their official install steps depending on your distro version:

- [Hyprland installation](https://wiki.hyprland.org/Getting-Started/Installation/)
- [Quickshell installation](https://quickshell.outfoxxed.me/)
- [Starship installation](https://starship.rs/)

After installing everything, make sure the services you need are running, like NetworkManager and Bluetooth.

## Installation

1. Clone this repo:

```bash
git clone https://github.com/WargaSlowy/slowy-env.git
cd slowy-env
```

2. Install the requirements. On Arch Linux, you can use the included script:

```bash
./install.sh
```

For other distros, check the [Install the requirements](#install-the-requirements) section above.

3. If you used `install.sh`, the Quickshell config and included terminal/app configs (like Starship, cava, btop, fastfetch, kitty, and ghostty) are linked for you when safe. If you want to link the Quickshell config manually:

```bash
mkdir -p ~/.config/quickshell
ln -s "$(pwd)/quickshell/slowy" ~/.config/quickshell/slowy
```

4. Take a look through the config and adjust anything that depends on your system, like paths, fonts, wallpapers, or monitor setup.

## Default keybindings

The main modifier key is `Super`.

This repo also includes `hypr/user.lua`, which is loaded last and overrides some rice defaults. The table below lists the effective binds from the current config.

| Keybind | Action |
| --- | --- |
| `Super` (tap) | Open launcher |
| `Super + Space` | Open launcher |
| `Alt + Space` | Open settings |
| `Super + Return` | Open terminal |
| `Super + Alt + Return` | Open floating terminal |
| `Super + B` | Open browser |
| `Super + E` | Open Geany |
| `Super + Y` | Open Yazi in floating terminal |
| `Super + V` | Open Neovim in terminal |
| `Super + M` | Open ncmpcpp in floating terminal |
| `Super + P` | Open audio settings |
| `Super + T` | Open Telegram web |
| `Super + W` | Open WhatsApp web |
| `Super + Q` | Close active window |
| `Super + Shift + Q` | Kill active window |
| `Super + F` | Toggle fullscreen |
| `Alt + F` | Toggle fullscreen |
| `Alt + A` | Toggle floating window |
| `Alt + T` | Tile window |
| `Super + L` | Lock screen |
| `Super + I` | Open settings |
| `Super + A` | Open quick settings |
| `Super + Period` | Open charms/emoji picker |
| `Super + Alt + W` | Open wallpaper picker |
| `Super + Alt + C` | Open clipboard history |
| `Super + Alt + S` | Take screenshot |
| `Super + Alt + P` | Open power menu |
| `Print` / `Super + Shift + S` | Take screenshot |
| `Super + Alt + R` | Reload Hyprland config |
| `Super + Escape` | Reload Hyprland config |
| `Super + 1..0` | Switch workspace |
| `Super + Left/Right` | Switch workspace previous/next |
| `Ctrl + Super + Left/Right` | Move window to previous/next workspace |
| `Super + Alt + Left/Right/Up/Down` | Focus window direction |
| `Ctrl + Alt + Left/Right/Up/Down` | Swap window direction |
| `Ctrl + Shift + Escape` | Toggle system monitor workspace |
| `XF86AudioRaiseVolume` / `XF86AudioLowerVolume` | Change volume |
| `XF86AudioMute` | Toggle mute |
| `XF86MonBrightnessUp` / `XF86MonBrightnessDown` | Change brightness |

For the full picture, check `hypr/hyprland/keybinds.lua`, `hypr/variables.lua`, and `hypr/user.lua`.

## Font
- Copyright 2024 The Doto Project Authors (https://github.com/oliverlalan/Doto)
- Copyright 2016 The Space Mono Project Authors (https://github.com/googlefonts/spacemono)
- Copyright 2016 Google Inc. & Colophon Foundry. Copyright 2017 Florian Karsten (https://github.com/floriankarsten/space-grotesk)

This Font Software is licensed under the SIL Open Font License, Version 1.1.
This license is copied below, and is also available with a FAQ at:
https://openfontlicense.org

font was used on this config check on directory: [sddm/slowy/fonts](sddm/slowy/fonts)

## Reference / inspiration / config used

- This config is based on and inspired by [Nebelung-cloud/glyph-rice](https://github.com/Nebelung-cloud/glyph-rice)
- Some bar called vdx are improved, which is base from [diominvd/vdx](https://github.com/diominvd/vdx)
- Slowy bar inspired from cellestia, information [celestia-dots/shell](https://github.com/caelestia-dots/shell)
- Icon: [igorfmoraes/Mignon-icon-theme](https://github.com/igorfmoraes/Mignon-icon-theme)
- Colorscheme:
    - [Everblush](https://github.com/everblush)
    - [Aphelion from elenapan](https://github.com/elenapan/dotfiles)

