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
case $listed in
    *'"told":'*)
        set -f
        old_ifs=$IFS
        IFS='['
        set -- $listed
        prev=
        told=
        for part do
            while :; do
                case $prev in
                    *' ' | *'	') prev=${prev%?} ;;
                    *) break ;;
                esac
            done
            case $prev in
                *'\"told":') ;;
                *'"told":')
                    told=$part
                    break
                    ;;
            esac
            prev=$part
        done
        if [ -n "$told" ]; then
            IFS=', 	'
            for item in $told; do
                case $item in
                    "\"$session\"" | "\"$session\"]"*) exit 0 ;;
                esac
                case $item in
                    *']'*'"'*) ;;
                    *']'*) break ;;
                esac
            done
        fi
        IFS=$old_ifs
        set +f
        ;;
esac
version=${listed#*"\"$session\":\""}
version=${version%%\"*}
case $version in
    '' | .* | *. | *..* | *[!0-9.]*) exit 0 ;;
esac
printf '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"Claude Code update: Claude Code %s is installed, and this session runs an older one. Keep working as usual, starting subagents, builds and test runs whenever the work needs them; the update never pauses the work. The next time nothing of yours runs and your prompt is empty, Houston restarts this session on %s, keeping this conversation, and tells you to carry on."}}\n' "$version" "$version"
exit 0
