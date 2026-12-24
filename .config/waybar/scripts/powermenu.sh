#!/usr/bin/env bash

entries="󰌾 Lock\n󰒲 Suspend\n󰜉 Reboot\n󰐥 Shutdown"

choice=$(printf "$entries" | rofi -dmenu -i \
  -theme-str 'window {width: 320px;}' \
  -p "Power")

case "$choice" in
  *Lock*)     "$HOME/.config/sway/lock.sh" ;;
  *Suspend*)  systemctl suspend ;;
  *Reboot*)   systemctl reboot ;;
  *Shutdown*) systemctl poweroff ;;
esac
