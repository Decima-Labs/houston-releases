#!/bin/sh
[ -x /usr/bin/jq ] || exit 0
exec 2>/dev/null
command=$(/usr/bin/jq -r '.tool_input.command // empty')
[ -n "$command" ] || exit 0
printf '%s\n' "$command" | /usr/bin/awk '
function state(   i, j, sub_, verb, k) {
  for (i = 1; i <= n; i++) {
    if (t[i] != "gh" && t[i] !~ /\/gh$/) continue
    j = i + 1
    while (j <= n && t[j] ~ /^-/) j += (t[j] ~ /^(-R|--repo)$/) ? 2 : 1
    sub_ = t[j]; verb = t[j + 1]
    if (sub_ == "pr" && verb == "checks") return 1
    if (sub_ == "run" && verb ~ /^(list|watch)$/) return 1
    if (sub_ == "pr" && verb == "view")
      for (k = j + 2; k <= n; k++) if (t[k] ~ /^--json/ && (t[k] t[k + 1]) ~ /state|statusCheckRollup|mergeable|mergeStateStatus|headRefOid|reviewDecision|isDraft/) return 1
  }
  return 0
}
{
  line = $0
  gsub(/&&|\|\||[;|&()`]/, "\n", line)
  m = split(line, segments, "\n")
  for (s = 1; s <= m; s++) {
    n = split(segments[s], t, /[[:space:]]+/)
    if (t[1] == "") { for (i = 1; i < n; i++) t[i] = t[i + 1]; n-- }
    if (state()) { found = 1; exit }
  }
}
END { exit found ? 0 : 1 }
' && {
  /usr/bin/jq -cn --arg reason "Houston's app is the one reader of pull request, check and run state, so agents don't spend the shared GitHub limit on it. Use ship_status (houston ship status --pr N): it says the head, the CI run with its link and conclusion, and where the pull request stands. For a failed run's log, gh run view <id> --log-failed still works." '{
    hookSpecificOutput: { hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $reason }
  }'
  exit 0
}
budget="$HOME/Library/Application Support/Houston/github-budget"
[ -r "$budget" ] || exit 0
read -r remaining reset < "$budget" || exit 0
case "$remaining$reset" in *[!0-9]*|'') exit 0 ;; esac
now=$(/bin/date +%s)
[ "$remaining" -lt 500 ] && [ "$now" -lt "$reset" ] || exit 0
printf '%s\n' "$command" | /usr/bin/awk '
function reads(   i, j, sub_, verb, k, a, method, fields) {
  for (i = 1; i <= n; i++) {
    if (t[i] != "gh" && t[i] !~ /\/gh$/) continue
    j = i + 1
    while (j <= n && t[j] ~ /^-/) j += (t[j] ~ /^(-R|--repo)$/) ? 2 : 1
    sub_ = t[j]; verb = t[j + 1]
    if (sub_ == "pr" && verb ~ /^(view|checks|list|status)$/) return 1
    if (sub_ == "run" && verb ~ /^(view|list|watch)$/) return 1
    if (sub_ != "api") continue
    method = ""; fields = 0
    for (k = j + 1; k <= n; k++) {
      a = t[k]
      if (a ~ /^rate_limit$|^\/?rate_limit$/) return 0
      if (a == "-X" || a == "--method") method = t[k + 1]
      else if (a ~ /^(-X|--method=)./) { method = a; sub(/^(-X|--method=)/, "", method) }
      else if (a ~ /^(-f|-F|--field|--raw-field|--input)$/ || a ~ /^(-f|-F)./ || a ~ /^(--field|--raw-field|--input)=/) fields = 1
      else if (a ~ /mutation/) return 0
    }
    if (method != "" && toupper(method) != "GET") return 0
    if (fields && method == "" && t[j + 1] != "graphql") return 0
    return 1
  }
  return 0
}
{
  line = $0
  gsub(/&&|\|\||[;|&()`]/, "\n", line)
  m = split(line, segments, "\n")
  for (s = 1; s <= m; s++) {
    n = split(segments[s], t, /[[:space:]]+/)
    if (t[1] == "") { for (i = 1; i < n; i++) t[i] = t[i + 1]; n-- }
    if (reads()) { found = 1; exit }
  }
}
END { exit found ? 0 : 1 }
' || exit 0
until=$(/bin/date -r "$reset" '+%-I:%M %p')
/usr/bin/jq -cn --arg reason "GitHub's hourly limit is down to $remaining, so Houston holds agents' gh reads until $until. Read a pull request's head, CI run and where it stands with ship_status (houston ship status --pr N) instead. Merges, pushes, gh pr create and gh api rate_limit still go through." '{
  hookSpecificOutput: { hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $reason }
}'
exit 0
