#!/bin/sh
exec 2>/dev/null
seats="$HOME/Library/Application Support/Houston/live-seats"

if [ "${1:-}" = seat ]; then
  read -r live limit saved more < "$seats" || exit 0
  [ -z "$more" ] || exit 0
  for number in "$live" "$limit" "$saved"; do
    case "$number" in
      "" | *[!0-9]* | 0?*) exit 0 ;;
    esac
    [ "${#number}" -le 12 ] || exit 0
  done
  now="$(date +%s)"
  age=$((now - saved))
  [ "$age" -ge -60 ] && [ "$age" -le 300 ] || exit 0
  unseen="$(/usr/bin/awk -v now="$now" -v saved="$saved" '
    NR > 1 && NF == 2 && $1 == "+" && $2 ~ /^[0-9]+$/ && ($2 >= saved || now - $2 < 15) { starts++ }
    END { print starts + 0 }' "$seats")"
  taken=$((live + unseen))
  if [ "$taken" -lt "$limit" ]; then printf '+ %s\n' "$now" >> "$seats"; else echo "$taken $limit"; fi
  exit 0
fi

input="$(cat)"
[ -x /usr/bin/jq ] || exit 0
[ -f "$seats" ] && [ -r "$seats" ] && [ -w "$seats" ] || exit 0

starts="$(printf '%s' "$input" | /usr/bin/jq -r '
  .hook_event_name == "PreToolUse" and (has("cursor_version") | not)
  and (.tool_name == "Agent" or .tool_name == "Task" or .tool_name == "Workflow")')" || exit 0
[ "$starts" = true ] || exit 0

full="$(/usr/bin/lockf -k -s -t 3 "$seats.lock" "$0" seat)"
case "$?" in
  0) [ -n "$full" ] || exit 0 ;;
  75) full="" ;;
  *) exit 0 ;;
esac

/usr/bin/jq -nc --arg taken "${full% *}" --arg limit "${full#* }" '
  {hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason:
    (if $taken == "" then "Houston: too many subagents are starting at once to tell whether a seat is free, so this one was not started. Start it again in a moment."
    else "Houston: \($taken) sessions and subagents are live on this Mac, and Houston runs at most \($limit) at once, so this one was not started. Do this part yourself, or start it once one of them finishes." end)}}'
exit 0
