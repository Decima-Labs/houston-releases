#!/bin/sh
[ -x /usr/bin/jq ] || exit 0
exec 2>/dev/null
/usr/bin/jq -c 'select((.agent_id // "") != "") | {
  hookSpecificOutput: {
    hookEventName: "PreToolUse", permissionDecision: "deny",
    permissionDecisionReason: "Only the main thread reports progress; subagents are tracked automatically."
  }
}'
exit 0
