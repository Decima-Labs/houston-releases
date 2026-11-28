#!/bin/sh
[ -x /usr/bin/jq ] || exit 0
exec 2>/dev/null

listed=
IFS= read -r listed < "$HOME/Library/Application Support/Houston/make-room.json"
case $listed in
    '' | *'"sessions":{}'*) exit 0 ;;
esac
event=
IFS= read -r event
case $event in
    *'"session_id":"'*)
        session=${event#*\"session_id\":\"}
        session=${session%%\"*}
        case $listed in
            *"\"$session\":\""*) ;;
            *) exit 0 ;;
        esac
        ;;
esac
printf '%s\n' "$event" | /usr/bin/jq -c --arg listed "$listed" '
  ($listed | try fromjson catch null | if type == "object" then .sessions else null end) as $sessions
  | select(.hook_event_name == "UserPromptSubmit" and (.agent_id == null) and ($sessions | type) == "object")
  | ($sessions[.session_id // ""]) as $version
  | select(($version | type) == "string" and ($version | test("^[0-9]+(\\.[0-9]+)*$")))
  | {hookSpecificOutput: {hookEventName: "UserPromptSubmit", additionalContext:
      "Claude Code update: Claude Code \($version) is installed, and this session runs an older one. Keep working as usual, starting subagents, builds and test runs whenever the work needs them; the update never pauses the work. The next time nothing of yours runs and your prompt is empty, Houston restarts this session on \($version), keeping this conversation, and tells you to carry on."}}
'
exit 0
