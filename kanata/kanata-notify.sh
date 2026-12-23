#!/usr/bin/env bash
# Follows kanata's TCP events and keeps the notification + state file in sync
# with the config kanata is actually running (single source of truth).
# Run by kanata-notify.service, which is bound to kanata.service: whenever kanata
# (re)starts it begins on the first --cfg (default), so every connection = default.

PORT=5829
STATE_FILE="${XDG_RUNTIME_DIR:-/tmp}/kanata-state"

set_state() {
  printf '%s' "$1" > "$STATE_FILE"
}

# Automatic (focus-driven) switches leave a marker and stay silent. A marker older
# than a few seconds is a leftover and must not mute a manual switch.
auto_switch() {
  local marker="$STATE_FILE-auto-$1" age
  [[ -e "$marker" ]] || return 1
  age=$(($(date +%s) - $(stat -c %Y "$marker")))
  rm -f "$marker"
  ((age <= 5))
}

# Wait for kanata's TCP server to come up
until exec 3<>"/dev/tcp/127.0.0.1/$PORT"; do sleep 0.5; done 2>/dev/null

set_state default

while IFS= read -r line <&3; do
  new=$(jq -r '.ConfigFileReload.new // empty' <<<"$line" 2>/dev/null)
  [[ -z "$new" ]] && continue
  if [[ "$new" == *-g.kbd ]]; then
    state=game message="🎮️   Kanata:  GAME"
  else
    state=default message="💻   Kanata:  DEFAULT"
  fi
  previous=$(<"$STATE_FILE")
  set_state "$state"
  auto_switch "$state" && continue
  [[ "$state" == "$previous" ]] || notify-send -t 750 "$message"
done
exit 1  # connection lost -> let systemd restart us
