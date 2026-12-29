#!/bin/sh

if [ -n "$LOCALAPPDATA" ]; then
  houston="$LOCALAPPDATA/DecimaLabs.Houston/current/houston.exe"
  [ -x "$houston" ] || exit 0
  exec "$houston" hook-event 2>/dev/null
fi

socket="$HOME/Library/Application Support/Houston/events.sock"
[ -S "$socket" ] || exit 0
[ -x /usr/bin/jq ] || exit 0
exec 2>/dev/null

event="$(/bin/cat)"
input="$(printf '%s' "$event" | /usr/bin/jq -cS 'select(.hook_event_name == "PermissionRequest" or .hook_event_name == "PostToolUse") | .tool_input | objects' | /usr/bin/openssl dgst -sha256 -r)"

printf '%s' "$event" | /usr/bin/jq -c --arg input "${input%% *}" '
  def digest: reduce explode[] as $c (5381; (. * 33 + $c) % 2147483647) | tostring;
  def failing: [.[-100000:] | split("\n")[]
    | select(test("(?i:\\b(errors?|fail(ed|ing|ures?)?|fatal|panic(ked)?|exception|traceback)\\b)|[a-z](Error|Exception)\\b|\u2718|\u2717"))
    | select(test("\\b(0|no) (errors?|fail(ed|ures?)?)\\b"; "i") | not)
    | gsub("[0-9]+"; "#")];
  def failure: failing | if length > 0 then join("\n") | digest else null end;
  def opened: if (.tool_input | if type == "object" then .command else null end | if type == "string" then test("(^|[;&|(\\s])glab\\s([^;&|\\n]*\\s)?mr\\s+(create|new)(\\s|$)") else false end)
    then [.tool_response | if type == "object" then .stdout else null end | strings | .[-100000:]
      | capture("(^|\\s)(?<url>https://[A-Za-z0-9][A-Za-z0-9.-]*(:[0-9]{1,5})?/[A-Za-z0-9._/-]+/merge_requests/(?<number>[0-9]{1,9}))(?=\\s|$)"; "g")]
      | last | if . == null then null else {number: (.number | tonumber), url, action: "created"} end
    else null end;
  def plain_host: capture("^[Hh][Tt][Tt][Pp][Ss]?://(?<host>[A-Za-z0-9-]+(\\.[A-Za-z0-9-]+)*)(:[0-9]{1,5})?(?=[/?#]|\\z)") | .host | ascii_downcase
    | select(length <= 253)
    | select((split(".") | last | test("^([0-9]+|0x.*)$") | not) or test("^((25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9]?[0-9])\\.){3}(25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9]?[0-9])$"));
  (.tool_name == "Agent" or .tool_name == "Task") as $spawns
  | (.hook_event_name == "SubagentStop") as $finished
  | (.hook_event_name == "PostToolUseFailure") as $failed
  | (.hook_event_name == "PermissionRequest") as $asks
  | (.hook_event_name == "PostToolUse") as $ran
  | (if ($asks or $ran) and .tool_name == "Bash" then (.tool_input | if type == "object" then .command else null end | if type == "string" then . else null end) else null end) as $command
  | ($command | if . == null then null else test("[;&|`\n<>]|[^ \t]\\(") end) as $compound
  | {
      hook_event_name, session_id, cwd, source, reason, tool_name, tool_use_id,
      message, title, notification_type, agent_id, agent_type, permission_mode,
      error: (if $failed then null else .error end),
      command_hash: (if (.hook_event_name == "PostToolUse" or $failed or $asks) and .tool_name == "Bash" then
        (.tool_input | if type == "object" then .command else null end | if type == "string" then digest else null end) else null end),
      failure_hash: (if $failed then
          (if .is_interrupt == true then null else (.error | if type == "string" then failure // (.[-100000:] | gsub("[0-9]+"; "#") | digest) else null end) end)
        elif .hook_event_name == "PostToolUse" and .tool_name == "Bash" then
          (.tool_response | if type == "object" then [.stdout, .stderr] | map(strings) | join("\n") | failure else null end)
        else null end),
      command_words: ($command | if . == null or ($ran and $compound) then null else
        [match("^[ \t]*([^ \t]*)[ \t]*([^ \t]*)[ \t]*([^ \t]*)").captures[].string | select(length > 0)] | until(all(test("^[A-Za-z0-9._/+@:][A-Za-z0-9._/+@:-]{0,39}$")); .[:-1]) end),
      command_compound: $compound,
      input_hash: (if ($asks or $ran) and (.tool_input | type) == "object" then $input else null end),
      fetch_host: (if ($asks or $ran) and .tool_name == "WebFetch" then
        ([.tool_input | if type == "object" then .url else null end | strings | plain_host] | .[0])
        else null end),
      shells: (.background_tasks | if type == "array" then map(select(type == "object" and .type == "shell")) | length else null end),
      git: (if .hook_event_name == "PostToolUse" and .tool_name == "Bash" then opened as $opened | (.tool_response | if type == "object" then .gitOperation else null end
        | if type == "object" then {
            pr: (.pr | if type == "object" then {number, url, action} else $opened end),
            push: (.push | if type == "object" then {branch} else null end)
          } elif $opened != null then {pr: $opened} else null end) else null end),
      prompt: (.prompt | if type == "string" then .[0:80] else null end),
      tool_input: (.tool_input | if type == "object" then
        {description, file_path, notebook_path} + (if $spawns then {subagent_type, run_in_background} else {} end)
        else null end),
      last_assistant_message: (if $finished then .last_assistant_message else null end),
      agent_transcript_path: (if $finished then .agent_transcript_path else null end)
    }
  | walk(if type == "object" then with_entries(select(.value != null)) elif type == "string" then .[0:300] else . end)
' | /usr/bin/nc -U "$socket" >/dev/null &
sender=$!

patience="${HOUSTON_HOOK_PATIENCE:-1}"
case "$patience" in ''|*[!0-9]*) patience=1 ;; esac
( /bin/sleep "$patience"; kill "$sender" ) >/dev/null &
watchdog=$!
wait "$sender"
kill "$watchdog"
exit 0
