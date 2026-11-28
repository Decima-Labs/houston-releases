#!/bin/sh
# A nudge for honest agents, not a lock: GitHub's ruleset is what protects main (https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets).
[ -x /usr/bin/jq ] || exit 0
exec 2>/dev/null
input=$(cat)
command=$(printf '%s' "$input" | /usr/bin/jq -r '.tool_input.command // empty' | /usr/bin/awk '{ if (sub(/\\$/, "")) printf "%s", $0; else print }')
printf '%s' "$command" | /usr/bin/grep -Eq '(^|[^[:alnum:]_.-])git([[:space:]]+-[^[:space:]]+([[:space:]]+[^-[:space:]][^[:space:]]*)?)*[[:space:]]+push([^[:alnum:]_-]|$)' || exit 0
cwd=$(printf '%s' "$input" | /usr/bin/jq -r '.cwd // empty')
session=$(printf '%s' "$input" | /usr/bin/jq -r '.session_id // empty')
[ -n "$cwd" ] && cd "$cwd" || exit 0
PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"
parser="$(dirname "$0")/houston-push-refs.awk"
pushes=":unread	-	-	"
[ ! -r "$parser" ] || pushes=$(printf '%s' "$command" | /usr/bin/awk -f "$parser")
deny() {
  /usr/bin/jq -nc --arg words "$1" '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $words}}'
  exit 0
}
tab=$(printf '\t')
urls=$(printf '%s\n' "$pushes" | while IFS="$tab" read -r dst src remote dir; do
  if [ "$dst" = :all ] || [ "$dst" = :var ] || [ "$dst" = :unread ] || [ "$dst" = :main ]; then echo "$dst"; continue; fi
  case "$dst" in (refs/*) continue ;; esac
  (
    [ -z "$dir" ] || cd "$dir" || exit 0
    if [ "$dst" = ":current" ]; then
      branch=$(git symbolic-ref --short -q HEAD)
      if [ "$branch" = main ] || [ "$branch" = master ]; then echo :main; exit 0; fi
      gh pr view --json url,state -q 'select(.state == "OPEN") | .url'
    else
      gh pr list --head "$dst" --state open --json url -q '.[].url' || echo ":fail:$dst"
    fi
  )
done | /usr/bin/sort -u)
[ -n "$urls" ] || exit 0
printf '%s\n' "$urls" | /usr/bin/grep -qx ':main' &&
  deny "Agents don't push to main or master, so this push is refused. Push a branch and open a pull request: git push origin HEAD:<branch>."
printf '%s\n' "$urls" | /usr/bin/grep -qx ':unread' &&
  deny "Houston's push guard couldn't read which branch this push sends to, so it's refused. Run git push directly, without -c and not inside bash -c, sh -c, eval or a variable: git push origin HEAD:<branch>."
printf '%s\n' "$urls" | /usr/bin/grep -qx ':var' &&
  deny "Houston's push guard can't check a branch named by a variable or a command's output, so this push is refused. Name the branch literally: git push origin HEAD:<branch>."
failed=$(printf '%s\n' "$urls" | /usr/bin/sed -n 's/^:fail://p' | /usr/bin/head -1)
[ -z "$failed" ] ||
  deny "Houston could not check whether $failed has a pull request that needs a person, because gh pr list failed, so this push is refused. Check gh auth status and GitHub's rate limit, then push again."
printf '%s\n' "$urls" | /usr/bin/grep -qx ':all' &&
  deny "Houston's push guard checks only a push to one plain branch, so this push is refused (--all, --mirror, a bare :, a wildcard, braces or several refspecs). Push one branch at a time by name: git push origin HEAD:<branch>."
places=${HOUSTON_PUSH_PLACES:-"/Applications/Houston.app/Contents/MacOS/houston-cli:$HOME/Applications/Houston.app/Contents/MacOS/houston-cli:/usr/local/bin/houston:$HOME/.local/bin/houston"}
cli=
IFS=:
for place in $places; do
  [ -x "$place" ] && { cli=$place; break; }
done
unset IFS
[ -n "$cli" ] || exit 0
for url in $urls; do
  status=
  [ -z "$session" ] || status=$("$cli" ship status --pr "$url" --json --session "$session") || status=
  if [ -z "$status" ]; then
    status=$("$cli" ship status --pr "$url" --json) || { [ $? -eq 3 ] && exit 0; status=; }
  fi
  printf '%s' "$status" | /usr/bin/jq -e 'type == "object" and (.needsPerson | type) == "boolean"' >/dev/null ||
    deny "Houston could not check whether $url needs a person, so this push is refused. Run houston ship status --pr $url to see why, then push again."
  reason=$(printf '%s' "$status" | /usr/bin/jq -r 'if .needsPerson == true then .words elif (.ciUnread | type) == "string" then .ciUnread else empty end')
  [ -z "$reason" ] || deny "$reason"
done
exit 0
