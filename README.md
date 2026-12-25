# dotfiles

Configuration files for my Arch Linux / Sway setup.

## Stack

| Component       | Tool                        |
|-----------------|-----------------------------|
| Compositor      | Sway                        |
| Bar             | Waybar                      |
| Widgets         | Eww                         |
| Notifications   | Mako                        |
| Launcher        | Rofi                        |
| Terminal        | Kitty                       |
| Editor          | Neovim                      |
| Shell           | Zsh                         |

## Features

- **Eww widgets**: Multi-device music player (Spotify via playerctl + Web API), control center with Wi-Fi, Bluetooth, DND, power profile, and disk usage
- **Waybar**: Workspace indicator, mic status, battery, network, memory, VPN status, Spotify integration
- **Rofi menus**: One shared theme for apps, Wi-Fi (including hidden networks), Bluetooth, VPN and power
- **Screenshot tool**: Region select with slurp, auto-saved and copied to clipboard
- **Power notifications**: Mako alerts on AC plug/unplug, and when the battery drops to 20% and 10%

## Quick Start

### Health Check
Validate your setup and check for missing dependencies:
```sh
~/.config/scripts/health-check.sh
```

### Component Documentation
- [Eww Widgets](.config/eww/README.md) - Music player, control center
- [Sway](.config/sway/README.md) - Keybindings and configuration
- [Waybar](.config/waybar/README.md) - Status bar modules
- [Rofi](.config/rofi/README.md) - Launcher and menus
- [Spotify Widget](.config/eww/SPOTIFY_WIDGET_README.md) - Multi-device setup

## Dependencies

```
sway swaybg swaylock swayidle autotiling kitty rofi mako eww waybar
gtklock imagemagick otf-ipafont vnstat bluez-utils
playerctl spotify-player grim slurp wl-copy
nmcli bluetoothctl pactl pamixer brightnessctl tlp libnotify curl jq
ttf-jetbrains-mono-nerd
```

## Setup

```sh
git clone https://github.com/icep0ps/dotfiles ~/dotfiles
cd ~/dotfiles
stow --target="$HOME" .
```

### Spotify Multi-Device Setup
To enable Spotify playback from any device (phone, web, etc.):
```sh
~/.config/eww/scripts/spotify_auth_setup.sh
```

## Utilities

### Backup & Restore
```sh
# Create backup
~/.config/scripts/backup.sh

# Restore from backup
~/.config/scripts/restore.sh <backup-file.tar.gz>
```

### Health Check
```sh
~/.config/scripts/health-check.sh
```

## Screenshots

| Desktop | Control center |
|---|---|
| ![Desktop](screenshots/desktop.png) | ![Control center](screenshots/control-center.png) |

| Lock screen | Wi-Fi menu |
|---|---|
| ![Lock screen](screenshots/lock.png) | ![Wi-Fi menu](screenshots/wifi-menu.png) |

| Spotify player | btop |
|---|---|
| ![Spotify player](screenshots/spotify.png) | ![btop](screenshots/btop.png) |
