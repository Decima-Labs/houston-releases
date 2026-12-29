#!/bin/sh
exec 2>/dev/null
input="$(cat)"
[ -x /usr/bin/jq ] || exit 0

policy="$HOME/Library/Application Support/Houston/subagents.json"
[ -r "$policy" ] || exit 0
limit="$(/usr/bin/jq -r 'select(.onlyMine == true) | "limited", (.allowed[]? | strings)' "$policy")" || exit 0
[ -n "$limit" ] || exit 0
switched="$(printf '%s\n' "$limit" | sed 1d)"

refuse() {
  /usr/bin/jq -nc --arg reason "$1" '
    {hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: ("Houston: the user limits subagents to their own, " + $reason)}}'
  exit 0
}

input="$(printf '%s' "$input" | LC_ALL=C sed 's/\\u[dD][89a-fA-F][0-9a-fA-F][0-9a-fA-F]/\\u003f/g')"
asked="$(printf '%s' "$input" | /usr/bin/jq -r '
  if .hook_event_name != "PreToolUse" or has("cursor_version") then "other"
  elif .tool_name == "Workflow" then "type Workflow"
  elif .tool_name != "Agent" and .tool_name != "Task" then "other"
  else .tool_input | if (.prompt | type) != "string" then "other"
    else "type " + (.subagent_type // "" | if . == "" then "general-purpose" else gsub("\n"; " ") end) end
  end')" || asked=""
case "$asked" in
  "type "*) type="${asked#type }" ;;
  other) exit 0 ;;
  *) refuse "and Houston couldn't read this call, so it wasn't started. Send it again in plain text." ;;
esac

builtin="general-purpose
Explore
Plan
fork
claude
claude-code-guide
statusline-setup
web-fetch
Workflow"

has() { printf '%s\n' "$1" | grep -qxF -- "$2"; }

names() {
  [ -d "$1" ] || return 0
  find -L "$1" -maxdepth 4 -type f -name '*.md' -exec awk '
    function done() { if (inside && !found) print "*"; inside = 0; found = 0 }
    FNR == 1 { done(); sub(/^\357\273\277/, ""); inside = /^---/; next }
    inside && /^---/ { done() }
    inside && /^name[ \t]*:/ {
      sub(/^name[ \t]*:[ \t]*/, ""); sub(/[ \t]+#.*$/, ""); sub(/[ \t\r]+$/, ""); gsub(/^["\047]|["\047]$/, "")
      print ($0 ~ /^[A-Za-z0-9][A-Za-z0-9 ._-]*$/ ? $0 : "*"); found = 1
    }
    END { done() }
  ' {} +
}

noted() {
  /usr/bin/jq -r --arg here "$1" '
    .names // {} | to_entries[] | select(.key as $place | $place != "" and ($here + "/" | startswith($place + "/"))) | "in " + .key, (.value[] | strings)' "$policy"
}

checkout() {
  folder="$cwd"
  while :; do
    case "$folder" in (/?*) ;; (*) return ;; esac
    if [ -e "$folder/.git" ]; then
      sed -n "s|^gitdir: \(/.*\)/\.git/worktrees/[^/]*$|\1|p" "$folder/.git"
      return
    fi
    folder="$(dirname "$folder")"
  done
}

cwd="$(printf '%s' "$input" | /usr/bin/jq -r '.cwd // ""')"
project="$(noted "$cwd")"
[ -n "$project" ] || project="$(noted "$(checkout)")"

home="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/agents"
own="$(
  /usr/bin/jq -r '.names[""][]? | strings' "$policy"
  names "$home" | grep -vxF '*'
)"
theirs="$(
  folder="$cwd"
  while :; do
    case "$folder" in (/?*) ;; (*) break ;; esac
    [ "$folder/.claude/agents" -ef "$home" ] || names "$folder/.claude/agents"
    folder="$(dirname "$folder")"
  done
)"

allowed() {
  has "$project" "$1" && return 0
  has "$theirs" "$1" && return 1
  [ -z "$project" ] && has "$theirs" '*' && return 1
  return 0
}

may="$(
  printf '%s\n%s\n' "$project" "$own" | grep -v -e '^$' -e '^in /' | sort -u | grep -vixF -- "$builtin" | while IFS= read -r one; do
    allowed "$one" && printf '%s\n' "$one"
  done
  printf '%s\n' "$switched" | grep -v '^$' | while IFS= read -r one; do
    allowed "$one" && printf '%s\n' "$one"
  done
)"
has "$may" "$type" && exit 0

listed="$(printf '%s\n' "$may" | grep -v -e '^$' -e '^Workflow$' | sort -u | head -n 40 | tr '\n' ',' | sed 's/,$//; s/,/, /g')"
what="\"$type\""
[ "$type" = Workflow ] && what="workflows, whose subagents Houston can't see,"
next="Call the Agent tool with subagent_type set to one of: $listed."
[ -n "$listed" ] || next="There are none yet, so do the work yourself."
refuse "so $what can't be started. $next To add one, use Houston's subagents_set tool. For one that's already a file, ask them to open Settings › Subagents, which lists it."
