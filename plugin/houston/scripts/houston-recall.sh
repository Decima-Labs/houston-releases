#!/bin/sh
exec 2>/dev/null

socket="$HOME/Library/Application Support/Houston/recall.sock"
[ -S "$socket" ] || exit 0

request=$(mktemp)
reply=$(mktemp)
event=$(cat)
printf '%s\n' "$event" > "$request"
/usr/bin/nc -U "$socket" < "$request" > "$reply" &
sender=$!
(
    trap '[ "$!" = "$sender" ] || kill -KILL "$!"; exit 0' TERM
    /bin/sleep "${HOUSTON_RECALL_PATIENCE:-0.15}" &
    wait "$!" && kill -KILL "$sender"
) < /dev/null > /dev/null 2>&1 &
timer=$!
wait "$sender"
kill -TERM "$timer"
wait "$timer"
answer=$(cat "$reply")
rm -f "$request" "$reply"
case "$answer" in
    *Recalled:*) printf '%s\n' "$answer" ;;
esac
exit 0
