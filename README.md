[![join on discord](https://img.shields.io/badge/join_on_discord-5865F2?logo=discord&logoColor=white)](https://discord.gg/xkvjwsDrnx)

![image](.github/banner.png)

Wayland dotfiles with Quickshell.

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

**wallpaper changer**

![wallpaper_change](.github/showcase/wallpaper_changer.png)

## Before you install

Make sure you have these installed first:

- [Quickshell](https://quickshell.outfoxxed.me/) (this whole config runs on it)
- A Wayland compositor, this setup is built around [Hyprland](https://hyprland.org/)
- Python 3 (used by a few helper scripts)
- PipeWire (for audio stuff)
- NetworkManager (for network controls)
- BlueZ / Bluetooth support (for bluetooth controls)

You might also want to have your fonts, icons, and wallpapers set up the way you like. Take a quick look through the config and adjust paths or dependencies to match your system.

## Install the requirements

How you install these depends on your distro, but here is the general idea.

### Arch Linux

```bash
sudo pacman -S hyprland python pipewire pipewire-pulse networkmanager bluez bluez-utils
```

For Quickshell, follow the [official install guide](https://quickshell.outfoxxed.me/).

### Ubuntu / Debian

```bash
sudo apt install python3 pipewire network-manager bluez
```

For Hyprland and Quickshell, check their official docs since the setup can vary by distro and version:

- [Hyprland installation](https://wiki.hyprland.org/Getting-Started/Installation/)
- [Quickshell installation](https://quickshell.outfoxxed.me/)

After installing everything, make sure the services you need are running, like NetworkManager and Bluetooth.

## Installation

1. Clone this repo:

```bash
git clone https://github.com/WargaSlowy/slowy-env.git
cd slowy-env
```

2. Install the minimal requirements. On Arch Linux, you can use the included script:

```bash
./install.sh
```

For other distros, check the [Install the requirements](#install-the-requirements) section above.

3. Link the Quickshell config to your config folder:

```bash
mkdir -p ~/.config/quickshell
ln -s "$(pwd)/quickshell/slowy" ~/.config/quickshell/slowy
```

4. Take a look through the config and adjust anything that depends on your system, like paths, fonts, wallpapers, or monitor setup.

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

