#!/usr/bin/env bash
# This month's and today's data usage from vnStat, as JSON for the control center.
# Only physical adapters are counted, so VPN and docker traffic isn't counted twice.

fail() {
  printf '{"month":"%s","detail":""}\n' "$1"
  exit 0
}

command -v vnstat >/dev/null || fail "vnstat not installed"
json=$(vnstat --json 2>/dev/null) || fail "No data yet"

ifaces=$(for d in /sys/class/net/*/device; do basename "${d%/device}"; done | jq -R . | jq -sc .)

jq -c --argjson ifaces "$ifaces" --arg month "$(date +%-Y-%-m)" --arg day "$(date +%-Y-%-m-%-d)" '
  def size:
    if . >= 1073741824 then "\(. / 1073741824 * 10 | round / 10) GiB"
    else "\(. / 1048576 | round) MiB" end;
  [.interfaces[] | select(.name as $n | $ifaces | index($n)) | .traffic] as $t
  | [$t[].month[]? | select("\(.date.year)-\(.date.month)" == $month)] as $m
  | [$t[].day[]? | select("\(.date.year)-\(.date.month)-\(.date.day)" == $day)] as $d
  | { month: ([$m[] | .rx + .tx] | add // 0 | size),
      detail: "↓ \([$m[].rx] | add // 0 | size)  ↑ \([$m[].tx] | add // 0 | size)  ·  today \([$d[] | .rx + .tx] | add // 0 | size)" }
' <<<"$json" 2>/dev/null || fail "No data yet"
