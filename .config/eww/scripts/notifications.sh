#!/usr/bin/env bash
# Notification center backend, built on mako's current list and history.
#   list          JSON array for the eww control center
#   bar           JSON for the waybar bell
#   dismiss <id>  remove one entry
#   clear         remove every entry

# mako can't delete history entries, so remember which ids were removed.
# Ids restart with mako, hence the pid in the file name.
HIDDEN="${XDG_RUNTIME_DIR:-/tmp}/notifications-hidden-$(pidof -s mako)"

list() {
  local hidden
  hidden=$(cat "$HIDDEN" 2>/dev/null)
  { makoctl list -j; makoctl history -j; } 2>/dev/null |
    jq -sc --arg hidden "$hidden" '
      def flat: (. // "") | gsub("<[^>]*>"; "") | gsub("\\s+"; " ");
      def icon: (.app_name + " " + .summary | ascii_downcase) as $t
        | if   $t | test("screenshot") then "󰄀"
          elif $t | test("bluetooth") then "󰂯"
          elif $t | test("vpn") then "󰌾"
          elif $t | test("wi-?fi|network|connect|scan") then "󰖩"
          elif $t | test("batter|charg|power") then "󰂄"
          elif $t | test("spotify|music") then "󰓇"
          elif $t | test("discord") then "󰙯"
          elif $t | test("firefox|browser|helium") then "󰖟"
          elif $t | test("kitty|claude|terminal") then "󰆍"
          elif $t | test("udiskie|mount|drive") then "󰋊"
          elif .urgency == "critical" then "󰀦"
          else "󰂚" end;
      ($hidden | split("\n") | map(select(. != "") | tonumber)) as $gone
      | add // []
      | map(select(.id as $id | $gone | index($id) | not))
      | unique_by(.id) | reverse
      | map({id, icon: icon, app: (.app_name | flat), summary: (.summary | flat),
             body: (.body | flat), urgent: (.urgency == "critical")})'
}

case "$1" in
list) list ;;
bar)
  count=$(list | jq length)
  if makoctl mode | grep -qx dnd; then
    icon="󰂛" class="dnd"
  else
    icon="󰂚" class="on"
  fi
  if [[ "$count" -gt 0 ]]; then
    icon="$icon $count"
    [[ "$class" == on ]] && class="new" # silent mode stays dim
  fi
  printf '{"text":"%s","class":"%s"}\n' "$icon" "$class"
  ;;
dismiss)
  makoctl dismiss -n "$2" -h 2>/dev/null
  echo "$2" >>"$HIDDEN"
  pkill -RTMIN+2 -x waybar
  ;;
clear)
  list | jq -r '.[].id' >>"$HIDDEN"
  makoctl dismiss --all -h 2>/dev/null
  pkill -RTMIN+2 -x waybar
  ;;
esac
