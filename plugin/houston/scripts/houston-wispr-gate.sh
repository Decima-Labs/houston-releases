#!/bin/sh
exec 2>/dev/null
ask='{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"A Wispr Flow call that changes notes, folders or memory asks you first."}}'
[ -x /usr/bin/jq ] || { printf '%s\n' "$ask"; exit 0; }
if out="$(/usr/bin/jq -c '
  (.tool_name // "" | split("__") | last) as $tool
  | select($tool | test("^(get|list|search|resolve)_") | not)
  | (.permission_mode == "bypassPermissions") as $skips
  | {hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: (if $skips then "deny" else "ask" end),
      permissionDecisionReason: (if $skips
        then "A Wispr Flow call that changes notes, folders or memory needs your yes, and this session skips permission prompts, so Houston refused it."
        else "A Wispr Flow call that changes notes, folders or memory asks you first." end)
    }}')"; then
  [ -n "$out" ] && printf '%s\n' "$out"
else
  printf '%s\n' "$ask"
fi
exit 0
