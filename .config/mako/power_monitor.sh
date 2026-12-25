#!/usr/bin/env bash
# Notifies when the charger is plugged or unplugged, and when the battery runs low.

ADAPTER="ADP0"
BATTERY="BAT0"
SUPPLY="${POWER_SUPPLY_DIR:-/sys/class/power_supply}"
STATUS_FILE="$SUPPLY/$ADAPTER/online"
CHECK_EVERY="${CHECK_EVERY:-60}" # seconds between battery checks

if [[ ! -f "$STATUS_FILE" ]]; then
  notify-send -u critical "Power Monitor" "Adapter not found: $ADAPTER"
  exit 1
fi

notify_power() {
  if [[ "$(< "$STATUS_FILE")" == "1" ]]; then
    notify-send -u normal -i battery-charging \
      -h string:x-canonical-private-synchronous:power \
      "Power Connected" "Laptop is now charging"
  else
    notify-send -u critical -i battery-missing \
      -h string:x-canonical-private-synchronous:power \
      "Power Disconnected" "Running on battery"
  fi
}

warned=100 # lowest level already warned about; 100 = none

# one warning at 20% and one at 10% each time the battery runs down
check_battery() {
  local level
  if [[ "$(< "$STATUS_FILE")" == "1" ]]; then
    warned=100
    return
  fi
  read -r level 2>/dev/null <"$SUPPLY/$BATTERY/capacity" || return

  if ((level <= 10 && warned > 10)); then
    warned=10
    notify-send -u critical -i battery-caution \
      -h string:x-canonical-private-synchronous:battery \
      "Battery very low: ${level}%" "Plug in the charger now"
  elif ((level <= 20 && warned > 20)); then
    warned=20
    notify-send -u normal -i battery-low \
      -h string:x-canonical-private-synchronous:battery \
      "Battery low: ${level}%" "Plug in the charger soon"
  fi
}

check_battery
while true; do
  read -r -t "$CHECK_EVERY" line
  status=$?
  if ((status == 0)); then
    [[ "$line" == *"$ADAPTER"* ]] || continue
    notify_power
  elif ((status <= 128)); then
    break # udevadm ended (over 128 only means the wait timed out)
  fi
  check_battery
done < <(udevadm monitor --udev --subsystem-match=power_supply 2>/dev/null)
