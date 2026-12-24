#!/usr/bin/env bash
# Lock screen: draws widget-style cards over the wallpaper. gtklock adds the
# square clock and password box on top; swaylock is the fallback.
# "lock.sh --render file.png" only draws the image.

FONT=$(fc-match -f '%{file}' 'JetBrainsMono Nerd Font:style=Regular')
BOLD=$(fc-match -f '%{file}' 'JetBrainsMono Nerd Font:style=Bold')
TEAL='#3ddbd9' CARD='#1a1a1a' TEXT='#ffffff' MUTED='#9a9a9a'
GREEN='#42ff65' PINK='#ee5396'

# magick treats % and a leading @ specially, and song titles can contain both
safe() { local s=${1//\\/\\\\}; s=${s//%/%%}; [[ $s == @* ]] && s=" $s"; printf '%s' "$s"; }

# cut <text> <max> : shorten long titles
cut_to() { if ((${#1} > $2)); then printf '%s…' "${1:0:$2-1}"; else printf '%s' "$1"; fi; }

# Fetch the cover of the current track into $1; only JPEG and PNG are accepted
cover() {
  local url
  url=$(timeout 1 playerctl metadata mpris:artUrl 2>/dev/null)
  case $url in
  https://*) curl -s --max-time 1 --max-filesize 5000000 -o "$1" "$url" ;;
  file://*) cp "${url#file://}" "$1" 2>/dev/null ;;
  *) return 1 ;;
  esac
  case $(file -b --mime-type "$1" 2>/dev/null) in
  image/jpeg) printf 'jpeg:%s' "$1" ;;
  image/png) printf 'png:%s' "$1" ;;
  *) return 1 ;;
  esac
}

render() {
  local out=$1 w h
  read -r w h < <(swaymsg -t get_outputs 2>/dev/null |
    jq -r '[.[] | select(.active)][0].rect | "\(.width) \(.height)"')
  [[ $w =~ ^[0-9]+$ ]] || { w=1920 h=1080; }

  local batt title artist art tmp
  batt=$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null || echo "?")
  title=$(timeout 1 playerctl metadata title 2>/dev/null)
  artist=$(timeout 1 playerctl metadata artist 2>/dev/null)
  tmp=$(mktemp)
  art=$(cover "$tmp")

  # Elements are scattered to follow the wallpaper's off-centre composition.
  # Positions are percentages of the screen. Sizes go through z() and are drawn
  # at their final size, so nothing gets resampled and blurred.
  px() { echo $((w * $1 / 100)); }
  py() { echo $((h * $1 / 100)); }
  z() { echo $(($1 * 3 / 4)); }

  box() { # box <x> <y> <width> <height> <border> <fill>
    args+=(-stroke "$5" -strokewidth 1 -fill "$6" -draw "rectangle $1,$2 $(($1 + $3)),$(($2 + $4))" -stroke none)
  }
  put() { # put <x> <y> <font> <size> <color> <text>
    args+=(-gravity northwest -font "$3" -pointsize "$4" -fill "$5" -annotate "+$1+$2" "$(safe "$6")")
  }

  local args=(~/Pictures/wallpaper.jpg -resize "${w}x${h}^" -gravity center -extent "${w}x${h}"
    -fill black -colorize 15%)

  # song card
  local x=$(px 6) y=$(py 9)
  box $x $y $(z 420) $(z 122) "$TEAL" "$CARD"
  box $((x + $(z 11))) $((y + $(z 11))) $(z 100) $(z 100) "$TEAL" none
  if [[ -n $art ]]; then
    args+=("(" "$art" -resize "$(z 98)x$(z 98)^" -gravity center -extent "$(z 98)x$(z 98)" ")"
      -gravity northwest -geometry "+$((x + $(z 12)))+$((y + $(z 12)))" -composite)
  else
    put $((x + $(z 44))) $((y + $(z 40))) "$FONT" 26 "$TEAL" "󰝚"
  fi
  local tl=$((x + $(z 126)))
  put $tl $((y + $(z 18))) "$BOLD" 11 "$TEXT" "$(cut_to "${title:-No Music Playing}" 32)"
  put $tl $((y + $(z 42))) "$FONT" 10 "$MUTED" "$(cut_to "$artist" 36)"
  put $tl $((y + $(z 72))) "$FONT" 10 "$TEXT" "󰌾  Locked $(date +%H:%M)  ·  $(date '+%a %d %b')"
  put $tl $((y + $(z 94))) "$FONT" 10 "$TEXT" "󰁹  $batt%"

  # tiles, styled like the control center
  tile() { # tile <x> <y> <icon> <name> <status> <on?>
    local accent=$PINK
    [[ -n $6 ]] && accent=$GREEN
    box "$1" "$2" $(z 212) $(z 50) "$TEAL" "$CARD"
    box $(($1 + $(z 9))) $(($2 + $(z 9))) $(z 32) $(z 32) "$accent" none
    put $(($1 + $(z 19))) $(($2 + $(z 16))) "$FONT" 12 "$TEXT" "$3"
    put $(($1 + $(z 52))) $(($2 + $(z 7))) "$BOLD" 10 "$TEXT" "$4"
    put $(($1 + $(z 52))) $(($2 + $(z 27))) "$FONT" 10 "$TEXT" "$(cut_to "$5" 18)"
  }

  local wifi bt notes data
  wifi=$(timeout 1 nmcli -t -f TYPE,NAME connection show --active | sed -n 's/^802-11-wireless://p' | head -n1)
  timeout 1 bluetoothctl show | grep -q 'Powered: yes' && bt=on
  notes=$(timeout 2 ~/.config/eww/scripts/notifications.sh list | jq length)
  data=$(timeout 2 ~/.config/eww/scripts/data_usage.sh | jq -r .month)

  tile $(px 73) $(py 11) "󰖩" "Wi-Fi" "${wifi:-Disconnected}" "$wifi"
  tile $(px 81) $(py 21) "󰂯" "Bluetooth" "$([[ -n $bt ]] && echo On || echo Off)" "$bt"
  tile $(px 10) $(py 81) "󰂚" "Notifications" "${notes:-0} unread" "$notes"
  tile $(px 57) $(py 70) "󰓅" "Data" "${data:-?} this month" on

  # storage
  local tx=$(px 63) ty=$(py 84)
  local row=$ty name path used free color
  box $tx $ty $(z 420) $(z 56) "$TEAL" "$CARD"
  for name in ROOT:/ HOME:/home; do
    path=${name#*:} name=${name%:*}
    read -r used free < <(df -BM --output=pcent,avail "$path" | tail -1 | tr -d '%M')
    color=$TEAL
    ((used >= 95)) && color=$PINK
    put $((tx + $(z 12))) $((row + $(z 7))) "$BOLD" 10 "$TEXT" "$name"
    box $((tx + $(z 60))) $((row + $(z 11))) $(z 250) $(z 8) none '#353535'
    box $((tx + $(z 60))) $((row + $(z 11))) $(($(z 250) * used / 100)) $(z 8) none "$color"
    put $((tx + $(z 322))) $((row + $(z 7))) "$FONT" 10 "$TEXT" "$((free / 1024)).$((free % 1024 * 10 / 1024))G free"
    row=$((row + $(z 24)))
  done

  magick "${args[@]}" "$out"
  local status=$?
  rm -f "$tmp"
  return $status
}

if [[ $1 == --render ]]; then
  render "$2"
  exit
fi
pgrep -x 'swaylock|gtklock' >/dev/null && exit 0
image="${XDG_RUNTIME_DIR:-/tmp}/lockscreen.png"
render "$image" || image="$HOME/Pictures/wallpaper.jpg"
conf="$HOME/.config/gtklock"
gtklock -d -b "$image" -s "$conf/style.css" -x "$conf/layout.ui" \
  --time-format=%H:%M --date-format='%A, %d %B' && exit 0
exec swaylock -f -i "$image" --scaling fill # never stay unlocked
