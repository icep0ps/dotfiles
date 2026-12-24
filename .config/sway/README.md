# Sway Configuration

Wayland compositor configuration for tiling window management.

## Keybindings

### Core

| Key | Action |
|-----|--------|
| `Mod+Return` | Open terminal (kitty) |
| `Mod+Shift+q` | Kill focused window |
| `Mod+p` | Application launcher (rofi) |
| `Mod+n` | Wi-Fi menu |
| `Mod+b` | Bluetooth menu |
| `Alt+F4` | Power menu |
| `Mod+Ctrl+l` | Lock screen |
| `Mod+Shift+n` | Control center |
| `Mod+Shift+r` | Reload components menu |
| `Mod+Shift+c` | Reload configuration |
| `Mod+Shift+e` | Exit sway |

### Window Management

| Key | Action |
|-----|--------|
| `Mod+j/k/l/;` or arrows | Focus left/down/up/right |
| `Mod+Shift+j/k/l/;` or arrows | Move window left/down/up/right |
| `Mod+h` | Split horizontal |
| `Mod+v` | Split vertical |
| `Mod+f` | Toggle fullscreen |
| `Mod+Shift+Space` | Toggle floating |
| `Mod+Space` | Toggle focus floating/tiling |
| `Mod+a` | Focus parent container |

### Layouts

| Key | Action |
|-----|--------|
| `Mod+s` | Stacking layout |
| `Mod+w` | Tabbed layout |
| `Mod+e` | Toggle split layout |

### Workspaces

| Key | Action |
|-----|--------|
| `Mod+1-9` | Switch to workspace 1-9 |
| `Mod+Shift+1-9` | Move window to workspace 1-9 |

### Media & System

| Key | Action |
|-----|--------|
| `XF86AudioRaiseVolume` | Volume up |
| `XF86AudioLowerVolume` | Volume down |
| `XF86AudioMute` | Toggle mute |
| `XF86AudioMicMute` | Toggle mic mute |
| `XF86MonBrightnessUp` | Brightness up |
| `XF86MonBrightnessDown` | Brightness down |
| `XF86AudioPlay/Next/Prev` | Media controls |
| `Print` | Screenshot (region select) |

## Features

### Auto-tiling
Automatically alternates between horizontal and vertical splits.

**Disable:**
```bash
# Comment out in config:
# exec autotiling
```

### Screenshot Tool
Region selection with slurp, saves to `~/Pictures/screenshots/` and copies to clipboard.

**Script:** `.config/sway/screenshot.sh`

### Gaps & Borders
- Inner gaps: 0
- Outer gaps: 0
- Border width: 2px

**Customize:**
```
gaps inner 0
gaps outer 0
default_border pixel 2
```

## Autostart

Services started on sway launch:
- `waybar` - Status bar
- `mako` - Notifications
- `autotiling` - Auto split direction
- `swaybg` - Wallpaper
- Power monitor (charger plug/unplug notifications)
- `swayidle` - Locks after 5 minutes and before sleep, screen off after 10

## Display Configuration

### Multiple Monitors
Edit output configuration in `config`:
```
output HDMI-A-1 resolution 1920x1080 position 0,0
output eDP-1 resolution 1920x1080 position 1920,0
```

**List outputs:**
```bash
swaymsg -t get_outputs
```

### Wallpaper
```
exec_always swaybg -i $HOME/Pictures/wallpaper.jpg --mode fill
```

## Customization

### Change Modifier Key
```
set $mod Mod4  # Super/Windows key
# or
set $mod Mod1  # Alt key
```

### Font
```
font pango:JetBrainsMono Nerd Font 8
```

### Colors
Window border colors defined in config. Modify the `client.*` lines.

## Troubleshooting

### Waybar not showing
```bash
killall waybar
waybar &
```

### Autotiling not working
```bash
pip install autotiling
```

### Screenshot not working
Install dependencies:
```bash
sudo pacman -S grim slurp wl-clipboard
```

## Dependencies

```bash
# Core
sway swaybg swaylock swayidle

# Tools
waybar mako rofi kitty playerctl
grim slurp wl-clipboard
autotiling

# Fonts
ttf-jetbrains-mono-nerd
```
