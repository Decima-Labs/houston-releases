#!/bin/sh

socket="$HOME/Library/Application Support/Houston/permissions.sock"
[ -S "$socket" ] || exit 0
[ -x /usr/bin/jq ] || exit 0
case "${CLAUDE_CODE_ENTRYPOINT:-cli}" in cli) ;; *) exit 0 ;; esac
exec 2>/dev/null

event="$(cat)"

request="$(printf '%s' "$event" | /usr/bin/jq -c '
  def digest: reduce explode[] as $c (5381; (. * 33 + $c) % 2147483647) | tostring;
  def cut($n): walk(if type == "string" then .[0:$n] else . end);
  select(type == "object" and .hook_event_name == "PermissionRequest" and (.session_id | type) == "string")
  | (.tool_input | if type == "object" then . else {} end) as $input
  | ([$input | .. | strings | length] | max // 0) as $longest
  | {
      hook_event_name, session_id, agent_id, agent_type, cwd, permission_mode, tool_name,
      tool_input: ($input | cut(20000)),
      tool_input_cut: (if $longest > 20000 then true else null end),
      permission_suggestions: (.permission_suggestions | if type == "array" then . else null end),
      command_hash: (if .tool_name == "Bash" then ($input.command | if type == "string" then digest else null end) else null end)
    }
  | if (tojson | length) > 900000 then (.tool_input |= cut(500)) | .tool_input_cut = (if $longest > 500 then true else null end) else . end
  | with_entries(select(.value != null))
')"
[ -n "$request" ] || exit 0

patience="${HOUSTON_PERMISSION_PATIENCE:-810}"
case "$patience" in ''|*[!0-9]*) patience=810 ;; esac
answer="$(printf '%s\n' "$request" | /usr/bin/nc -w "$patience" -U "$socket")"
[ -n "$answer" ] || exit 0

printf '%s' "$event" | /usr/bin/jq -c --arg answer "$answer" '
  (try ($answer | fromjson) catch null) as $a
  | select(($a | type) == "object")
  | (.permission_suggestions | if type == "array" then . else [] end) as $offered
  | ($a.suggestion | if type == "number" and . >= 0 and . == floor and . < ($offered | length) then $offered[.] else null end
     | if type == "object" and ((.type == "addRules" and .behavior == "allow") or .type == "addDirectories" or (.type == "setMode" and .mode == "acceptEdits")) then . else null end) as $chosen
  | (.tool_input | if type == "object" then . else {} end) as $input
  | ([$input.questions // [] | .[]? | .question | strings]) as $asked
  | if $a.behavior == "allow" and .tool_name == "AskUserQuestion" then
      ($a.answers | if type == "object" then with_entries(select((.key as $k | $asked | index($k)) != null and (.value | type) == "string")) else {} end) as $answers
      | ($a.annotations | if type == "object" then with_entries(select((.key as $k | $asked | index($k)) != null and (.value | type) == "object")) else {} end) as $notes
      | select(($answers | length) > 0)
      | {hookSpecificOutput: {hookEventName: "PermissionRequest", decision: {behavior: "allow",
          updatedInput: ($input + {answers: $answers} + (if ($notes | length) > 0 then {annotations: $notes} else {} end))}}}
    elif $a.behavior == "allow" then
      {hookSpecificOutput: {hookEventName: "PermissionRequest", decision: ({behavior: "allow"} + (if $chosen == null then {} else {updatedPermissions: [$chosen]} end))}}
    elif $a.behavior == "deny" then
      {hookSpecificOutput: {hookEventName: "PermissionRequest", decision: {
        behavior: "deny",
        message: ($a.message | if type == "string" and length > 0 then .[0:2000] else "The user denied this in Houston." end),
        interrupt: ($a.interrupt == true)
      }}}
    else empty end
'
exit 0
