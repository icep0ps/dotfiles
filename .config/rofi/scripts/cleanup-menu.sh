#!/usr/bin/env bash
# One-click cleanup of caches that download or rebuild themselves.
# Nothing is deleted without confirming. Edit the list below to add folders.
set -u
: "${HOME:?}"

# name | folder (only its contents are removed) | running process that blocks it
targets=(
  "Gradle cache|$HOME/.gradle/caches|GradleDaemon"
  "npm cache|$HOME/.npm/_cacache|"
  "AUR builds (yay)|$HOME/.cache/yay|^(/usr/bin/)?yay"
  "Helium cache|$HOME/.cache/net.imput.helium|helium"
  "Firefox cache|$HOME/.cache/mozilla|firefox"
  "Trash|$HOME/.local/share/Trash|"
)

# rofi needs a double click by default; open on a single one instead
menu() { rofi -dmenu -i -no-custom -me-select-entry '' -me-accept-entry MousePrimary -p "$1" -theme menu -theme-str 'window { width: 360px; }' "${@:2}"; }
bytes() { du -sxB1 "$1" 2>/dev/null | cut -f1; }
human() { numfmt --to=iec --format='%.1f' "$1"; }

rows=() picks=() all=() total=0
for i in "${!targets[@]}"; do
  IFS='|' read -r name dir _ <<<"${targets[i]}"
  [[ -d $dir ]] || continue
  size=$(bytes "$dir")
  ((${size:-0} > 1000000)) || continue
  rows+=("$(printf '%-20s %7s' "$name" "$(human "$size")")")
  picks+=("$i")
  # the trash may hold things you still want, so "Everything" leaves it alone
  [[ $name == Trash ]] || { all+=("$i"); total=$((total + size)); }
done
((${#all[@]} > 1)) && { rows=("$(printf '%-20s %7s' "Everything but trash" "$(human $total)")" "${rows[@]}"); picks=(all "${picks[@]}"); }
command -v bleachbit >/dev/null && { rows+=("Open BleachBit"); picks+=(bleachbit); }

n=$(printf '%s\n' "${rows[@]}" | menu "Clean" -format i) || exit 0
[[ $n ]] || exit 0
pick=${picks[n]}
if [[ $pick == bleachbit ]]; then
  notify-send "Opening BleachBit" "This can take a few seconds"
  exec swaymsg -q exec bleachbit # let sway start it, apart from the panel
fi

[[ $pick == all ]] && chosen=("${all[@]}") || chosen=("$pick")
label=${rows[n]%% [0-9]*}
answer=$(printf 'No\nYes, delete\n' | menu "Delete ${label%"${label##*[![:space:]]}"}?") || exit 0
[[ $answer == "Yes, delete" ]] || exit 0

notify-send "Cleaning…" "You will be told when it is done"
freed=0 skipped=()
for i in "${chosen[@]}"; do
  IFS='|' read -r name dir proc <<<"${targets[i]}"
  if [[ $proc ]] && pgrep -f -- "$proc" >/dev/null; then
    skipped+=("$name")
    continue
  fi
  before=$(bytes "$dir")
  find "$dir" -mindepth 1 -delete 2>/dev/null
  freed=$((freed + before - $(bytes "$dir")))
done

rm -f "${XDG_CACHE_HOME:-$HOME/.cache}/eww-disk/data.json" # re-measure the pie chart
msg="Freed $(human $freed)"
((${#skipped[@]})) && msg+=$'\n'"Skipped (still running): $(IFS=,; echo "${skipped[*]}")"
notify-send "Cleanup done" "$msg"
