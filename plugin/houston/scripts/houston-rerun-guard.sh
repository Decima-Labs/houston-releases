#!/bin/sh
lacks=
[ -x /usr/bin/jq ] || lacks="${0%/*}/houston-without-jq.sh"
exec 2>/dev/null
unset PERL5OPT PERL5LIB PERLLIB PERL5DB PERL_UNICODE
input=$(/usr/bin/perl -0777pe '(my $plain = $_) =~ s/\\"//g; $plain =~ tr/\x27\$//d; exit 99 if $plain !~ /rerun/ && !/\\[^"nt\/]|\0/; s/(\\u[dD][89abAB][[:xdigit:]]{2}\\u[dD][c-fC-F][[:xdigit:]]{2}|\\[^u])|\\u[dD][89a-fA-F][[:xdigit:]]{2}/$1 \/\/ "?"/ge') unread=
[ $? -ne 99 ] || exit 0
[ -n "$lacks" ] || printf '%s' "$input" | /usr/bin/jq -e 'type == "object"' >/dev/null || { unread=1; input=$(printf '%s' "$input" | /usr/bin/perl -0777pe 's/\\(?:u00([[:xdigit:]]{2})|(.))|"/defined $1 ? chr hex $1 : ($2 \/\/ "n") =~ tr{nrt}{\n\r\t}r/gse' | /usr/bin/jq -Rs '{tool_name: "Bash", tool_input: {command: .}}'); }
joined() { /usr/bin/awk '{ if (sub(/\\$/, "")) printf "%s", $0; else print }'; }
if [ -n "$lacks" ]; then
  command=$(printf '%s' "$input" | "$lacks" command) || unread=1
  command=$(printf '%s\n' "$command" | joined)
else
  command=$(printf '%s' "$input" | /usr/bin/jq -r '.tool_input.command // empty' | joined)
fi
field() { if [ -n "$lacks" ]; then "$lacks" "$1"; else /usr/bin/jq -r ".$1 // empty"; fi; }
case "$command" in
  *rerun*) ;;
  *[\"\'\\]*) case "$(printf '%s' "$command" | LC_ALL=C /usr/bin/tr -d '"\047\\$')" in *rerun*) ;; *) exit 0 ;; esac ;;
  *) exit 0 ;;
esac
targets=$(printf '%s\n' "$command" | /usr/bin/awk '
BEGIN { folder = "-" }
function plain(said,   p, host) {
  gsub(/["\047\\]/, "", said)
  sub(/^[A-Za-z][A-Za-z0-9+.-]*:\/\//, "", said)
  sub(/^[^\/@]*@/, "", said)
  sub(/:([0-9]+\/)?/, "/", said)
  sub(/\/+$/, "", said)
  sub(/\.git$/, "", said)
  if (split(said, p, /\/+/) != 3) return said
  host = tolower(p[1])
  if (host ~ /^(www|ssh)\.github\.com$/) host = "github.com"
  return p[2] "/" p[3] " " host
}
function attached(a) {
  return a ~ /^--repo=/ ? substr(a, 8) : a ~ /^-R=/ ? substr(a, 4) : a ~ /^-R./ ? substr(a, 3) : ""
}
function target(kind, id, repo,   p, line) {
  split(plain(repo), p, " ")
  line = kind "\t" id "\t" (p[1] == "" ? "-" : p[1]) "\t" (p[2] == "" ? "-" : p[2]) "\t" folder
  if (!said[line]++) print line
}
function opened(   i, end) {
  for (i = 1; i <= n; i++) {
    if (word[i] !~ /[$]\\?["\047]/) continue
    end = match(word[i], /[$]("\047?|\047"?|\\["\047]+)([<>].*)?$/) ? substr(word[i], RSTART) : ""
    t[i] = substr(word[i], 1, length(word[i]) - length(end))
    gsub(/[$]\\?["\047]|["\047\\]/, "", t[i])
    gsub(/["\047\\]/, "", end)
    t[i] = t[i] end
  }
}
function moved(   k, to) {
  k = 2; while (k <= n && t[k] ~ /^-./) k++
  to = t[k]
  if (word[k] ~ /^[$](\047[^"\047\\$~]+\047|"[^"\047\\$~]+")$/) to = substr(to, 2)
  if (k > n || to == "-" || t[1] == "popd") { folder = "-"; return }
  sub(/^(~|[$]HOME|[$][{]HOME[}])/, ENVIRON["HOME"], to)
  if (index(to, "$")) folder = "-"
  else folder = to ~ /^\// || folder == "-" ? to : folder "/" to
}
function find(   i, j, k, a, repo, id, job) {
  opened()
  for (i = 1; i <= n; i++) {
    if (t[i] ~ /^GH_REPO=./) chosen = substr(t[i], 9)
    if (t[i] != "gh" && t[i] !~ /\/gh$/) continue
    repo = chosen; noun = ""
    for (j = i + 1; j <= n; j++) {
      if (t[j] ~ /^(-R|--repo)$/) repo = t[++j]
      else if (attached(t[j]) != "") repo = attached(t[j])
      else if (t[j] ~ /^-/) continue
      else if (noun == "" && t[j] == "run") noun = "run"
      else break
    }
    if (noun == "run") {
      if (t[j] != "rerun") continue
      id = ""; job = ""
      for (k = j + 1; k <= n; k++) {
        a = t[k]
        if (a ~ /^(-R|--repo)$/) { repo = t[++k]; continue }
        if (attached(a) != "") { repo = attached(a); continue }
        if (a ~ /^(-j|--job)$/) { job = t[++k]; continue }
        if (a ~ /^(--job=|-j)/) { job = a; sub(/^(--job=|-j=?)/, "", job); continue }
        sub(/[<>].*/, "", a)
        if (a ~ /^[0-9]+$/ && id == "") id = a
      }
      if (job ~ /^[0-9]+$/) target("job", job, repo)
      else if (id != "") target("run", id, repo)
      continue
    }
    if (t[j] != "api") continue
    for (k = j + 1; k <= n; k++) {
      a = t[k]; sub(/^https?:\/\/[^\/]+\/(api\/v3\/)?/, "", a); sub(/^\//, "", a)
      if (a !~ /^repos\/[^\/]+\/[^\/]+\/actions\/(runs\/[0-9]+\/(attempts\/[0-9]+\/)?rerun(-failed-jobs)?|jobs\/[0-9]+\/rerun)$/) continue
      split(a, p, "/")
      target(p[5] == "jobs" ? "job" : "run", p[6], p[2] "/" p[3] ~ /^([{]owner[}]\/[{]repo[}]|:owner\/:repo)$/ ? repo : p[2] "/" p[3])
    }
  }
}
{
  line = $0
  gsub(/&&|\|\||[;|&()`]/, "\n", line)
  m = split(line, segments, "\n")
  for (s = 1; s <= m; s++) {
    n = split(segments[s], t, /[[:space:]]+/)
    if (t[1] == "") { for (i = 1; i < n; i++) t[i] = t[i + 1]; n-- }
    for (i = 1; i <= n; i++) { word[i] = t[i]; gsub(/["\047\\]/, "", t[i]) }
    if (t[1] ~ /^(cd|pushd|popd)$/) moved()
    else if (t[1] !~ /^(echo|printf)$/ || $0 ~ /[|][[:space:]]*([^[:space:]]*\/)?(ba|z|da|k)?sh([^[:alnum:]_.-]|$)/) find()
  }
}')
[ -n "$targets" ] || exit 0
cwd=$(printf '%s' "$input" | field cwd)
[ -n "$cwd" ] && cd "$cwd"
PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"
command -v gh >/dev/null || exit 0
printf '%s' "$command" | "${0%/*}/houston-guarded.sh" "$cwd" 6
[ $? -ne 10 ] || exit 0
refuse() {
  [ -z "$lacks" ] || exec "$lacks" deny "$1"
  /usr/bin/jq -cn --arg reason "$1" '{
    hookSpecificOutput: { hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $reason }
  }'
  exit 0
}
[ -z "$unread" ] ||
  refuse "Houston couldn't read this call, and it looks like a re-run of CI, so it's refused. Write the command again in plain characters and send it."
[ -z "$lacks" ] ||
  refuse "Houston reads a run with /usr/bin/jq before it's re-run, and this Mac has no such file, so this re-run is refused. It comes with macOS: ask the user to update macOS, or to re-run it themselves."
tab=$(printf '\t')
judge() (
kind=$1 id=$2 repo=${3#-} host=${4#-}
path=${repo:-'{owner}/{repo}'}
set -- ${repo:+-R "${host:+$host/}$repo"}
if [ "$kind" = job ]; then
  id=$(gh api "repos/$path/actions/jobs/$id" --jq .run_id ${host:+--hostname "$host"}) || exit 1
  case "$id" in ''|*[!0-9]*) exit 1 ;; esac
fi
view=$(gh run view "$id" "$@" --json attempt,jobs) || exit 1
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
      notes=$(gh api "repos/$path/check-runs/$job/annotations?per_page=100" ${host:+--hostname "$host"}) || { stopped=; break; }
      printf '%s' "$notes" | /usr/bin/jq -e '[.[] | select(.annotation_level == "failure") | .message | select(test("^Process completed with exit code [0-9]+\\.$"))] | length > 0 and all(. == "Process completed with exit code 75.")' >/dev/null || { stopped=; break; }
    done
    [ -z "$stopped" ] || exit 0 ;;
esac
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
)
printf '%s\n' "$targets" | while IFS=$tab read -r kind id repo host folder; do
  said=
  [ "$folder" != - ] && said=$(cd "$folder" && judge "$kind" "$id" "$repo" "$host" </dev/null) ||
    said=$(judge "$kind" "$id" "$repo" "$host" </dev/null)
  [ -z "$said" ] || { printf '%s\n' "$said"; break; }
done
exit 0
