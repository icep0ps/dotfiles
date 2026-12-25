#!/usr/bin/env bash
# Lock screen: draws widget-style cards over the wallpaper. gtklock adds the
# square clock and password box on top; swaylock is the fallback.
# "lock.sh --render file.png" only draws the image.

FONT=$(fc-match -f '%{file}' 'JetBrainsMono Nerd Font:style=Regular')
BOLD=$(fc-match -f '%{file}' 'JetBrainsMono Nerd Font:style=Bold')
# the clock's font and colour (see gtklock/style.css)
SERIF=$(fc-match -f '%{file}' 'IPAPMincho')
TEAL='#3ddbd9' CARD='#1a1a1a' TEXT='#ffffff' MUTED='#9a9a9a'
GREEN='#42ff65' PINK='#ee5396' PALE='#c0d4dd'

# magick treats % and a leading @ specially, and song titles can contain both
safe() { local s=${1//\\/\\\\}; s=${s//%/%%}; [[ $s == @* ]] && s=" $s"; printf '%s' "$s"; }

# cut <text> <max> : shorten long titles
cut_to() { if ((${#1} > $2)); then printf '%s…' "${1:0:$2-1}"; else printf '%s' "$1"; fi; }

# Print $1 as a magick input; only JPEG and PNG are accepted
image_spec() {
  case $(file -b --mime-type "$1" 2>/dev/null) in
  image/jpeg) printf 'jpeg:%s' "$1" ;;
  image/png) printf 'png:%s' "$1" ;;
  *) return 1 ;;
  esac
}

# Fetch the cover of the current track into $1
cover() {
  local url
  url=$(timeout 1 playerctl metadata mpris:artUrl 2>/dev/null)
  case $url in
  https://*) curl -s --max-time 1 --max-filesize 5000000 -o "$1" "$url" ;;
  file://*) cp "${url#file://}" "$1" 2>/dev/null ;;
  *) return 1 ;;
  esac
  image_spec "$1"
}

greeting() {
  local hour=$((10#$(date +%H)))
  if ((hour >= 5 && hour < 12)); then echo "Good morning"
  elif ((hour >= 12 && hour < 18)); then echo "Good afternoon"
  else echo "Good evening"; fi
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
  # nothing playing: show the saved song, or a greeting if there is none yet
  local saved="${XDG_CACHE_HOME:-$HOME/.cache}/lockscreen"
  if [[ -n $title ]]; then
    # offline, a web cover cannot be fetched: use the saved one if it is this song
    art=$(cover "$tmp") ||
      { [[ $(head -n1 "$saved/song" 2>/dev/null) == "$title" ]] && art=$(image_spec "$saved/cover"); }
  else
    { read -r title && read -r artist; } 2>/dev/null <"$saved/song"
    if [[ -n $title ]]; then
      art=$(image_spec "$saved/cover")
      artist="Last played${artist:+ · $artist}"
    else
      title=$(greeting)
      artist=$(uptime -p)
    fi
  fi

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

  # song card: no outer border, and no picture square unless there is a cover
  local x=$(px 6) y=$(py 9) tl width=420
  if [[ -n $art ]]; then tl=$((x + $(z 126))); else tl=$((x + $(z 14))) width=308; fi
  box $x $y $(z $width) $(z 122) none none
  if [[ -n $art ]]; then
    box $((x + $(z 11))) $((y + $(z 11))) $(z 100) $(z 100) "$TEAL" none
    args+=("(" "$art" -resize "$(z 98)x$(z 98)^" -gravity center -extent "$(z 98)x$(z 98)" ")"
      -gravity northwest -geometry "+$((x + $(z 12)))+$((y + $(z 12)))" -composite)
  fi
  put $tl $((y + $(z 12))) "$SERIF" 15 "$PALE" "$(cut_to "$title" 26)"
  put $tl $((y + $(z 42))) "$FONT" 10 "$MUTED" "$(cut_to "$artist" 36)"
  put $tl $((y + $(z 72))) "$FONT" 10 "$TEXT" "󰌾  Locked $(date +%H:%M)  ·  $(date '+%a %d %b')"
  put $tl $((y + $(z 94))) "$FONT" 10 "$TEXT" "󰁹  $batt%"

  # tiles, styled like the control center
  tile() { # tile <x> <y> <icon> <name> <status> <on?>
    local accent=$PINK
    [[ -n $6 ]] && accent=$GREEN
    box "$1" "$2" $(z 212) $(z 50) none none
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

  # a verse, set like the wallpaper's own lettering
  # each lock takes the next one, so all of them show before any repeats
  local verse ref all count turn
  mapfile -t all < <(grep '^[^#].*|' "$HOME/.config/sway/verses.txt" 2>/dev/null)
  if ((${#all[@]})); then
    read -r count 2>/dev/null <"$saved/verse"
    [[ $count =~ ^[0-9]+$ ]] || count=0
    turn=$((10#$count % ${#all[@]}))
    IFS='|' read -r verse ref <<<"${all[turn]}"
    mkdir -p "$saved" && echo $((turn + 1)) >"$saved/verse"
  fi
  if [[ -n $verse ]]; then
    # heading like the wallpaper's "2B": big figures, small name, dashed rule
    local vx=$(px 58) vy=$(py 80) lines book=${ref% *} number=${ref##* } wide
    lines=$(fold -s -w 46 <<<"$verse" | sed 's/ *$//')
    wide=$(magick -font "$SERIF" -pointsize 22 -kerning 1 label:"$number" -format %w info:)
    args+=(-kerning 1)
    put $vx $vy "$SERIF" 22 "$PALE" "$number"
    args+=(-kerning 4)
    put $((vx + wide + 12)) $((vy + 10)) "$SERIF" 9 "$MUTED" "${book^^}"
    args+=(-stroke "$MUTED" -strokewidth 1 -fill none -draw "stroke-dasharray 3 3 line $vx,$((vy + 31)) $((vx + 265)),$((vy + 31))" -stroke none)
    args+=(-interline-spacing 3 -kerning 0)
    put $vx $((vy + 40)) "$FONT" 10 "$PALE" "$lines"
    args+=(-kerning 0 -interline-spacing 0)
  fi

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
