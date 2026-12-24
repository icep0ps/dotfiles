#!/bin/bash
# =============================================================
#  wifi_rofi.sh — NetworkManager Wi-Fi manager for Rofi
# =============================================================

EWW_BIN="/home/overlord/.local/share/eww/eww"
ROFI_ARGS=(-theme "$HOME/.config/rofi/menu.rasi" -i)
LIST_ARGS=("${ROFI_ARGS[@]}" -no-custom) # pick from a list

$EWW_BIN close control_center

# -------------------------------------------------------------
#  HELPERS
# -------------------------------------------------------------

notify() { notify-send "$1" "${2:-}"; }
notify_err() { notify-send -u critical "$1" "${2:-}"; }
wifi_on() { nmcli radio wifi | grep -q "enabled"; }
is_saved() { nmcli connection show "$1" &>/dev/null; }

# Free-text prompt. Returns non-zero if cancelled with Escape.
ask() { rofi -dmenu -l 0 -p "$1" "${ROFI_ARGS[@]}" "${@:2}" </dev/null; }

# Join a new network: join <ssid> <password, may be empty> [hidden]
join() {
  local args=(device wifi connect "$1") was_saved=
  is_saved "$1" && was_saved=1
  [[ -n "$2" ]] && args+=(password "$2")
  [[ -n "$3" ]] && args+=(hidden yes)
  nmcli "${args[@]}" &>/dev/null && return 0
  # don't keep a broken profile, or the password is never asked for again
  [[ -z "$was_saved" ]] && nmcli connection delete "$1" &>/dev/null
  return 1
}

get_ip() {
  local dev
  dev=$(nmcli -t -f DEVICE,TYPE,STATE dev | awk -F: '$2=="wifi" && $3=="connected" {print $1; exit}')
  nmcli -t -f IP4.ADDRESS dev show "$dev" 2>/dev/null | awk -F'[:/]' 'NR==1 {print $2}'
}

# -------------------------------------------------------------
#  BUILD NETWORK LIST
# -------------------------------------------------------------

declare -gA ssid_map
declare -gA security_map
declare -gA band_map
declare -gA connected_map

get_networks() {
  ssid_map=()
  security_map=()
  band_map=()
  connected_map=()
  NETWORKS=()
  local -A seen=()

  # SSID is last so that names containing ":" stay in one piece
  while IFS=':' read -r in_use security signal freq ssid; do
    ssid="${ssid//\\:/:}"
    ssid="${ssid//\\\\/\\}"
    [[ -z "$ssid" || -n "${seen[$ssid]}" ]] && continue
    seen["$ssid"]=1

    local band="2.4G"
    [[ "$freq" == 5* ]] && band="5G"

    local strength="󰤟"
    ((signal >= 40)) && strength="󰤢"
    ((signal >= 60)) && strength="󰤥"
    ((signal >= 80)) && strength="󰤨"

    local lock=""
    [[ -n "$security" && "$security" != "--" ]] && lock="  󰌾"

    local active=""
    [[ "$in_use" == "*" ]] && {
      active="  󰄬"
      connected_map["$ssid"]=1
    }

    local display="${strength}  ${ssid}${lock}${active}"

    ssid_map["$display"]="$ssid"
    security_map["$ssid"]="$security"
    band_map["$ssid"]="$band"
    NETWORKS+=("$display")
  done < <(nmcli -t -f IN-USE,SECURITY,SIGNAL,FREQ,SSID device wifi list 2>/dev/null)
}

# -------------------------------------------------------------
#  CONNECTED SUBMENU
# -------------------------------------------------------------

connected_submenu() {
  local ssid="$1"
  local ip
  ip=$(get_ip)
  local band="${band_map[$ssid]}"

  local choice
  choice=$(printf '%s\n' \
    "󰌐  Disconnect" \
    "󰮯  Forget Network" \
    "󰁍  Back" |
    rofi -dmenu -p "${ssid}  |  ${ip:-no ip}  |  ${band:-?}" "${LIST_ARGS[@]}")

  [[ -z "$choice" ]] && return

  case "$choice" in
  *Disconnect*)
    nmcli connection down "$ssid" &>/dev/null
    notify "Disconnected" "You left ${ssid}."
    ;;
  *Forget*)
    local confirm
    confirm=$(printf '%s\n' "Yes, forget it" "Cancel" |
      rofi -dmenu -p "Forget \"${ssid}\"?" "${LIST_ARGS[@]}")
    [[ "$confirm" == "Yes"* ]] && {
      nmcli connection delete "$ssid" &>/dev/null
      notify "Forgotten" "${ssid} removed from saved networks."
    }
    ;;
  *Back*) main_menu ;;
  esac
}

# -------------------------------------------------------------
#  CONNECT
# -------------------------------------------------------------

connect_to() {
  local ssid="$1"
  local security="${security_map[$ssid]}"

  if is_saved "$ssid"; then
    notify "Connecting" "Reconnecting to ${ssid}..."
    nmcli connection up "$ssid" &>/dev/null &&
      notify "Connected" "Now on ${ssid}." ||
      notify_err "Failed" "Could not reconnect to ${ssid}."
    return
  fi

  local pw=""
  if [[ -n "$security" && "$security" != "--" ]]; then
    pw=$(ask "Password for \"${ssid}\"" -password)
    [[ -z "$pw" ]] && return
  fi

  join "$ssid" "$pw" &&
    notify "Connected" "Now on ${ssid}." ||
    notify_err "Failed" "Wrong password or ${ssid} unreachable."
}

# -------------------------------------------------------------
#  HIDDEN NETWORK
# -------------------------------------------------------------

connect_hidden() {
  local ssid pw
  ssid=$(ask "Hidden network name")
  [[ -z "$ssid" ]] && return
  pw=$(ask "Password (leave empty if open)" -password) || return
  notify "Connecting" "Looking for ${ssid}..."
  join "$ssid" "$pw" hidden &&
    notify "Connected" "Now on hidden network ${ssid}." ||
    notify_err "Failed" "Could not connect to ${ssid}. Check the name and password."
}

# -------------------------------------------------------------
#  MAIN MENU
# -------------------------------------------------------------

main_menu() {
  get_networks

  local toggle="󰖪  Turn Wi-Fi off"
  ! wifi_on && toggle="󰖩  Turn Wi-Fi on"
  local hidden="󰐕  Hidden network"
  local rescan="󰑐  Rescan"

  local choice
  choice=$(printf '%s\n' "${NETWORKS[@]}" "$hidden" "$rescan" "$toggle" |
    rofi -dmenu -p "Wi-Fi" "${LIST_ARGS[@]}")

  [[ -z "$choice" ]] && exit 0

  case "$choice" in
  "$toggle")
    if wifi_on; then
      nmcli radio wifi off && notify "Wi-Fi Off" "Wireless disabled."
    else
      nmcli radio wifi on && notify "Wi-Fi On" "Scanning for networks..." && sleep 2 && main_menu
    fi
    ;;
  "$hidden")
    connect_hidden
    ;;
  "$rescan")
    notify "Rescanning" "Refreshing network list..."
    nmcli device wifi rescan &>/dev/null
    sleep 2
    main_menu
    ;;
  *)
    local ssid="${ssid_map[$choice]}"
    [[ -z "$ssid" ]] && exit 0
    [[ -n "${connected_map[$ssid]}" ]] &&
      connected_submenu "$ssid" ||
      connect_to "$ssid"
    ;;
  esac
}

# -------------------------------------------------------------
#  ENTRY POINT — kick off a background rescan immediately
#  so by the time the user picks a network the list is fresh
# -------------------------------------------------------------

nmcli device wifi rescan &>/dev/null &

if ! wifi_on; then
  choice=$(printf '%s\n' "󰖩  Enable Wi-Fi" "  Cancel" |
    rofi -dmenu -p "  Wi-Fi is off" "${LIST_ARGS[@]}")
  [[ "$choice" == *Enable* ]] && {
    nmcli radio wifi on
    sleep 2
    main_menu
  }
  exit 0
fi

main_menu
