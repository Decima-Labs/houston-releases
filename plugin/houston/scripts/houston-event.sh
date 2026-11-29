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

exec 3<&0
/usr/bin/jq -c '
  def digest: reduce explode[] as $c (5381; (. * 33 + $c) % 2147483647) | tostring;
  def failing: [.[-100000:] | split("\n")[]
    | select(test("(?i:\\b(errors?|fail(ed|ing|ures?)?|fatal|panic(ked)?|exception|traceback)\\b)|[a-z](Error|Exception)\\b|\u2718|\u2717"))
    | select(test("\\b(0|no) (errors?|fail(ed|ures?)?)\\b"; "i") | not)
    | gsub("[0-9]+"; "#")];
  def failure: failing | if length > 0 then join("\n") | digest else null end;
  (.tool_name == "Agent" or .tool_name == "Task") as $spawns
  | (.hook_event_name == "SubagentStop") as $finished
  | (.hook_event_name == "PostToolUseFailure") as $failed
  | (.hook_event_name == "PermissionRequest") as $asks
  | (if $asks and .tool_name == "Bash" then (.tool_input | if type == "object" then .command else null end | if type == "string" then . else null end) else null end) as $command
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
      command_words: ($command | if . == null then null else
        [splits("[ \t]+") | select(length > 0)] | .[0:3] | until(all(test("^[A-Za-z0-9._/+@:][A-Za-z0-9._/+@:-]{0,39}$")); .[:-1]) end),
      command_compound: ($command | if . == null then null else test("[;&|`\n<>]|\\$\\(") end),
      fetch_domain: (if $asks and .tool_name == "WebFetch" then
        ([.tool_input | if type == "object" then .url else null end | strings | capture("^[A-Za-z][A-Za-z0-9+.-]*://(?:[^/@?#]*@)?(?<host>[A-Za-z0-9.-]+)")] | .[0].host | if . == null then null else ascii_downcase end)
        else null end),
      shells: (.background_tasks | if type == "array" then map(select(type == "object" and .type == "shell")) | length else null end),
      git: (if .hook_event_name == "PostToolUse" and .tool_name == "Bash" then (.tool_response | if type == "object" then .gitOperation else null end
        | if type == "object" then {
            pr: (.pr | if type == "object" then {number, url, action} else null end),
            push: (.push | if type == "object" then {branch} else null end)
          } else null end) else null end),
      prompt: (.prompt | if type == "string" then .[0:80] else null end),
      tool_input: (.tool_input | if type == "object" then
        {description, file_path, notebook_path} + (if $spawns then {subagent_type, run_in_background} else {} end)
        else null end),
      last_assistant_message: (if $finished then .last_assistant_message else null end),
      agent_transcript_path: (if $finished then .agent_transcript_path else null end)
    }
  | walk(if type == "object" then with_entries(select(.value != null)) elif type == "string" then .[0:300] else . end)
' <&3 | /usr/bin/nc -U "$socket" >/dev/null &
sender=$!
exec 3<&-

patience="${HOUSTON_HOOK_PATIENCE:-1}"
case "$patience" in ''|*[!0-9]*) patience=1 ;; esac
( /bin/sleep "$patience"; kill "$sender" ) >/dev/null &
watchdog=$!
wait "$sender"
kill "$watchdog"
exit 0
