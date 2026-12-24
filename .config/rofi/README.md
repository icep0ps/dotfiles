# Rofi Configuration

Application launcher and menus. They all share one theme.

## Theme

- `menu.rasi` - layout used by every menu (set as the default in `config.rasi`)
- `colors.rasi` - colors

## Menus

| Menu | Open with | Script |
|------|-----------|--------|
| App launcher | `Mod+p` | built into rofi |
| Wi-Fi, including hidden networks | `Mod+n` or click the network block | `.config/eww/scripts/wifi_rofi.sh` |
| Bluetooth | `Mod+b` or click the Bluetooth icon | `.config/eww/scripts/bt_rofi.sh` |
| Power | `Alt+F4` or click the power button | `.config/waybar/scripts/powermenu.sh` |
| VPN | click the VPN block | `.local/bin/startvpn` |
| Reload components | `Mod+Shift+r` | `.config/rofi/scripts/restart-rice-menu.sh` |

## Dependencies

```
rofi networkmanager bluez-utils papirus-icon-theme ttf-jetbrains-mono-nerd
```
