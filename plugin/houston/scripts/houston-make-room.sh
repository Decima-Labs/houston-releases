#!/bin/sh
exec 2>/dev/null

listed=
IFS= read -r listed < "$HOME/Library/Application Support/Houston/make-room.json"
case $listed in
    '' | *'"sessions":{}'*) exit 0 ;;
esac
event=
IFS= read -r event
case $event in
    *'"agent_id":"'*) exit 0 ;;
    *'"hook_event_name":"UserPromptSubmit"'*) ;;
    *) exit 0 ;;
esac
case $event in
    *'"session_id":"'*) ;;
    *) exit 0 ;;
esac
session=${event#*\"session_id\":\"}
session=${session%%\"*}
case $session in
    '' | *[!0-9A-Za-z_-]*) exit 0 ;;
esac
case $listed in
    *"\"$session\":\""*) ;;
    *) exit 0 ;;
esac
version=${listed#*"\"$session\":\""}
version=${version%%\"*}
case $version in
    '' | .* | *. | *..* | *[!0-9.]*) exit 0 ;;
esac
printf '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"Claude Code update: Claude Code %s is installed, and this session runs an older one. Keep working as usual, starting subagents, builds and test runs whenever the work needs them; the update never pauses the work. The next time nothing of yours runs and your prompt is empty, Houston restarts this session on %s, keeping this conversation, and tells you to carry on."}}\n' "$version" "$version"
exit 0
