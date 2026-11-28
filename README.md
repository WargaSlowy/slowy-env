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

## Reference / inspiration

- This config is based on and inspired by [Nebelung-cloud/glyph-rice](https://github.com/Nebelung-cloud/glyph-rice)
- Some bar called vdx are improved, which is base from ![diominvd/vdx](https://github.com/diominvd/vdx)
- Colorscheme:
    - [Everblush](https://github.com/everblush)
    - [Aphelion from elenapan](https://github.com/elenapan/dotfiles)

