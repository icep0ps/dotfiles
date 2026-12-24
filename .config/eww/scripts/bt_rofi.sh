#!/bin/bash
# Bluetooth menu for rofi (bluetoothctl), styled like the Wi-Fi menu

ROFI_ARGS=(-theme "$HOME/.config/rofi/menu.rasi" -i -no-custom -format i)

notify() { notify-send "Bluetooth" "$1"; }
notify_err() { notify-send -u critical "Bluetooth" "$1"; }
powered() { bluetoothctl show | grep -q "Powered: yes"; }
is_connected() { bluetoothctl info "$1" | grep -q "Connected: yes"; }

# menu <prompt> <items...> : prints the chosen index, fails on Escape
menu() {
  local prompt="$1"
  shift
  printf '%s\n' "$@" | rofi -dmenu -p "$prompt" "${ROFI_ARGS[@]}"
}

power_on() {
  rfkill unblock bluetooth 2>/dev/null
  bluetoothctl power on >/dev/null && sleep 1
}

connect() {
  notify "Connecting to $2..."
  bluetoothctl --timeout 15 connect "$1" >/dev/null
  is_connected "$1" && notify "Connected to $2" || notify_err "Could not connect to $2"
}

device_menu() {
  local mac="$1" name="$2" action="󰂱  Connect" i
  is_connected "$mac" && action="󰂲  Disconnect"

  i=$(menu "$name" "$action" "󰆴  Forget" "󰁍  Back") || return
  case $i in
  0)
    if is_connected "$mac"; then
      bluetoothctl disconnect "$mac" >/dev/null && notify "Disconnected from $name"
    else
      connect "$mac" "$name"
    fi
    ;;
  1)
    i=$(menu "Forget $name?" "Cancel" "Forget") || return
    [[ $i == 1 ]] && bluetoothctl remove "$mac" >/dev/null && notify "Forgot $name"
    ;;
  2) main_menu ;;
  esac
}

pair_menu() {
  notify "Scanning... put your device in pairing mode"
  bluetoothctl --timeout 8 scan on >/dev/null

  local paired macs=() names=() mac name i
  paired=$(bluetoothctl devices Paired)
  while read -r _ mac name; do
    [[ -z "$mac" || "$paired" == *"$mac"* ]] && continue
    # skip nameless devices, which are listed as their own address
    [[ "$name" == "${mac//:/-}" ]] && continue
    macs+=("$mac")
    names+=("$name")
  done < <(bluetoothctl devices)

  i=$(menu "Pair" "${names[@]/#/󰂯  }" "󰑐  Scan again") || return
  if ((i == ${#macs[@]})); then
    pair_menu
    return
  fi

  mac=${macs[$i]} name=${names[$i]}
  notify "Pairing with $name..."
  if bluetoothctl --agent NoInputNoOutput --timeout 20 pair "$mac" >/dev/null &&
    bluetoothctl info "$mac" | grep -q "Paired: yes"; then
    bluetoothctl trust "$mac" >/dev/null
    connect "$mac" "$name"
  else
    notify_err "Could not pair with $name. If it needs a PIN, use bluetoothctl in a terminal."
  fi
}

main_menu() {
  local macs=() names=() rows=() mac name i n
  if ! powered; then
    i=$(menu "Bluetooth" "󰂯  Turn Bluetooth on") || return
    power_on
  fi

  while read -r _ mac name; do
    [[ -z "$mac" ]] && continue
    macs+=("$mac")
    names+=("$name")
    if is_connected "$mac"; then
      rows+=("󰂱  $name  󰄬")
    else
      rows+=("󰂯  $name")
    fi
  done < <(bluetoothctl devices Paired)
  n=${#macs[@]}

  i=$(menu "Bluetooth" "${rows[@]}" "󰐕  Pair new device" "󰂲  Turn Bluetooth off") || return
  if ((i < n)); then
    device_menu "${macs[$i]}" "${names[$i]}"
  elif ((i == n)); then
    pair_menu
  else
    bluetoothctl power off >/dev/null && notify "Bluetooth off"
  fi
}

main_menu
