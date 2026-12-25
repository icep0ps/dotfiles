#!/usr/bin/env bash
# Remember the latest song so the lock screen can show it, also after a reboot.
# Usage: last-song.sh <title> <artist> [cover url]
dir="${XDG_CACHE_HOME:-$HOME/.cache}/lockscreen"
title=${1//$'\n'/ } artist=${2//$'\n'/ } url=$3
[[ -n $title ]] || exit 0
mkdir -p "$dir" || exit 1

# nothing to do if this song and its cover are already saved
[[ $(cat "$dir/song" 2>/dev/null) == "$title"$'\n'"$artist" && (-s $dir/cover || -z $url) ]] && exit 0

tmp=$(mktemp "$dir/tmp.XXXXXX") || exit 1
case $url in
https://*) curl -sf --max-time 5 --max-filesize 5000000 -o "$tmp" "$url" ;;
file://*) cp "${url#file://}" "$tmp" 2>/dev/null ;;
esac
# never keep the previous song's cover under a new title
if [[ -s $tmp ]]; then mv "$tmp" "$dir/cover"; else rm -f "$tmp" "$dir/cover"; fi
printf '%s\n%s\n' "$title" "$artist" >"$dir/song"
