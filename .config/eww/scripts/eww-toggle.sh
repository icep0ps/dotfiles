#!/usr/bin/env bash
# Open or close an eww window while keeping exactly one daemon.
#
# eww gives its daemon only 100ms to answer. On a busy machine `eww open` takes
# that for a dead daemon and starts a second one, leaving the first with windows
# that no command can close. So: never let `open` start a daemon (--no-daemonize),
# and replace the daemon here only when there are several or it stops answering.
window=$1
EWW="${HOME}/.local/share/eww/eww"
RUNTIME="${XDG_RUNTIME_DIR:-/tmp}"
eww() { "$EWW" ${EWW_CONFIG:+--config "$EWW_CONFIG"} --no-daemonize "$@"; }

# one key press at a time
exec 9>"$RUNTIME/eww-toggle.lock"
flock -n 9 || exit 0

daemons() {
  ss -xlpH | grep -F "$RUNTIME/eww-server_" | grep -o 'pid=[0-9]*' | cut -d= -f2 | sort -u
}

answers() {
  for _ in {1..10}; do
    eww ping &>/dev/null && return
    sleep 0.3
  done
  return 1
}

if [[ $(daemons | wc -l) -ne 1 ]] || ! answers; then
  old=$(daemons)
  if [[ -n "$old" ]]; then
    kill $old 2>/dev/null
    sleep 0.5
    kill -9 $old 2>/dev/null
  fi
  "$EWW" ${EWW_CONFIG:+--config "$EWW_CONFIG"} daemon >/dev/null 9>&-
  answers || exit 1
fi

# retry the query: a slow reply must not read as "window is closed"
for _ in {1..10}; do
  open=$(eww active-windows 2>/dev/null) && break
  sleep 0.3
done

if grep -q "^${window}:" <<<"$open"; then
  eww close "$window"
else
  eww open "$window"
fi
