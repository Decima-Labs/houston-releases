#!/bin/sh
lacks=
[ -x /usr/bin/jq ] || lacks="${0%/*}/houston-without-jq.sh"
exec 2>/dev/null
unset PERL5OPT PERL5LIB PERLLIB PERL5DB PERL_UNICODE
input=$(/bin/cat)
field() {
  if [ -n "$lacks" ]; then
    printf '%s' "$input" | "$lacks" "$1"
  else
    printf '%s' "$input" | /usr/bin/jq -r "$2 // empty"
  fi
}
session=$(field session_id .session_id)
case "$session" in ''|*[!A-Za-z0-9_-]*) exit 0 ;; esac
record="$HOME/Library/Application Support/Houston/person/$session"
[ -r "$record" ] || exit 0
{ IFS= read -r device; IFS= read -r words; } < "$record"

if [ "$(field hook_event_name .hook_event_name)" = UserPromptSubmit ]; then
  if [ -n "$lacks" ]; then
    printf '%s\n' "$words"
  else
    /usr/bin/jq -nc --arg words "$words" '{hookSpecificOutput:{hookEventName:"UserPromptSubmit",additionalContext:$words}}'
  fi
  exit 0
fi

[ "$device" != home ] || exit 0
command=$(field command .tool_input.command)
printf '%s\n' "$command" | /usr/bin/awk '
  { gsub(/&&|\|\||[;|(]/, "\n"); print }
' | /usr/bin/grep -E '^[[:space:]]*([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+)*(/usr/bin/)?open[[:space:]]' \
  | /usr/bin/grep -qiE '[[:space:]]["'\'']?(https?://[^[:space:]]+|[^-[:space:]"'\''][^"'\'']*\.(html?|pdf|png|jpe?g|gif|webp|heic|tiff?|bmp|svg|txt|md|markdown|csv|tsv|json|log|xml|ya?ml|mp4|m4v|mov|webm|mp3|m4a|wav|aac|aiff?|flac|ogg))(["'\'']|[[:space:]]|$)' || exit 0
reason="$words They aren't at this Mac, so open would show it to nobody. Call open_for_user with the file or address."
if [ -n "$lacks" ]; then
  "$lacks" deny "$reason"
else
  /usr/bin/jq -nc --arg words "$reason" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$words}}'
fi
