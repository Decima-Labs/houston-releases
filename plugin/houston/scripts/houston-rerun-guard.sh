#!/bin/sh
[ -x /usr/bin/jq ] || exit 0
exec 2>/dev/null
input=$(cat)
command=$(printf '%s' "$input" | /usr/bin/jq -r '.tool_input.command // empty')
case "$command" in *rerun*) ;; *) exit 0 ;; esac
target=$(printf '%s\n' "$command" | /usr/bin/awk '
function find(   i, j, k, a, repo, id, job) {
  for (i = 1; i <= n; i++) {
    if (t[i] != "gh" && t[i] !~ /\/gh$/) continue
    repo = "-"; j = i + 1
    while (j <= n && t[j] ~ /^-/) {
      if (t[j] ~ /^(-R|--repo)$/) { repo = t[j + 1]; j += 2 }
      else { if (t[j] ~ /^--repo=/) repo = substr(t[j], 8); j++ }
    }
    if (t[j] == "run" && t[j + 1] == "rerun") {
      id = ""; job = ""
      for (k = j + 2; k <= n; k++) {
        a = t[k]
        if (a ~ /^(-R|--repo)$/) { repo = t[++k]; continue }
        if (a ~ /^--repo=/) { repo = substr(a, 8); continue }
        if (a ~ /^(-j|--job)$/) { job = t[++k]; continue }
        if (a ~ /^--job=/) { job = substr(a, 7); continue }
        if (a ~ /^[0-9]+$/ && id == "") id = a
      }
      if (job ~ /^[0-9]+$/) { print "job", job, repo; return 1 }
      if (id != "") { print "run", id, repo; return 1 }
      continue
    }
    if (t[j] != "api") continue
    for (k = j + 1; k <= n; k++) {
      a = t[k]; gsub(/["\047]/, "", a); sub(/^\//, "", a)
      if (a ~ /^repos\/[^\/]+\/[^\/]+\/actions\/runs\/[0-9]+\/(attempts\/[0-9]+\/)?rerun(-failed-jobs)?$/) {
        split(a, p, "/"); print "run", p[6], p[2] "/" p[3]; return 1
      }
      if (a ~ /^repos\/[^\/]+\/[^\/]+\/actions\/jobs\/[0-9]+\/rerun$/) {
        split(a, p, "/"); print "job", p[6], p[2] "/" p[3]; return 1
      }
    }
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
    if (find()) exit
  }
}')
[ -n "$target" ] || exit 0
set -- $target
kind=$1 id=$2 repo=$3
cwd=$(printf '%s' "$input" | /usr/bin/jq -r '.cwd // empty')
[ -n "$cwd" ] && cd "$cwd"
PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"
command -v gh >/dev/null || exit 0
if [ "$repo" = - ]; then path='{owner}/{repo}'; set --; else path=$repo; set -- -R "$repo"; fi
if [ "$kind" = job ]; then
  id=$(gh api "repos/$path/actions/jobs/$id" --jq .run_id) || exit 0
  case "$id" in ''|*[!0-9]*) exit 0 ;; esac
fi
view=$(gh run view "$id" "$@" --json attempt,jobs) || exit 0
verdict=$(printf '%s' "$view" | /usr/bin/jq -r '
  def red: .conclusion == "failure" or .conclusion == "timed_out" or .conclusion == "startup_failure";
  [.jobs[] | select(.conclusion == "timed_out")] as $slow
  | [.jobs[] | select(.conclusion == "failure") | . as $job | .steps[]? | select(.conclusion == "failure" and .name != "Set up job") | [$job.name, .name]] as $code
  | if (.attempt // 1) >= 2 then "again\t\(.attempt)"
    elif ($slow | length) > 0 then "slow\t\($slow[0].name)"
    elif ($code | length) > 0 then "code\t\($code[0][0])\t\($code[0][1])"
    elif any(.jobs[]; red or .conclusion == "cancelled") then "runner"
    else "none" end') || exit 0
case "$verdict" in
  code*)
    jobs=$(printf '%s' "$view" | /usr/bin/jq -r '.jobs[] | select(.conclusion == "failure" and any(.steps[]?; .conclusion == "failure" and .name != "Set up job")) | .databaseId')
    stopped=${jobs:+yes}
    for job in $jobs; do
      case "$job" in *[!0-9]*) stopped=; break ;; esac
      notes=$(gh api "repos/$path/check-runs/$job/annotations?per_page=100") || { stopped=; break; }
      printf '%s' "$notes" | /usr/bin/jq -e '[.[] | select(.annotation_level == "failure") | .message | select(test("^Process completed with exit code [0-9]+\\.$"))] | length > 0 and all(. == "Process completed with exit code 75.")' >/dev/null || { stopped=; break; }
    done
    [ -z "$stopped" ] || exit 0 ;;
esac
tab=$(printf '\t')
IFS=$tab
set -- $verdict
fix="Read why with gh run view $id --log-failed, then fix it and push, or hand it back to the pull request's author. Houston allows one re-run, and only of a runner failure: a job cancelled or failed with no step of its own failing, or whose failed steps all exited 75, a stop to run again."
case "$1" in
  runner) exit 0 ;;
  again) reason="Run $id is already on attempt $2, so Houston won't re-run it again: a second red is the code's, not the runner's. $fix" ;;
  slow) reason="Run $id's job $2 ran past its timeout, and a re-run takes a runner for as long again. A job over its time is the change's to fix. $fix" ;;
  code) reason="Run $id failed in its own code: job $2, step $3. A re-run lands the same red and holds a runner. $fix" ;;
  none) reason="Run $id has no failed or cancelled job, so there is nothing to re-run. To test it on a newer main, merge main in and push." ;;
  *) exit 0 ;;
esac
/usr/bin/jq -cn --arg reason "$reason" '{
  hookSpecificOutput: { hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $reason }
}'
exit 0
