#!/bin/sh
lacks=
[ -x /usr/bin/jq ] || lacks="${0%/*}/houston-without-jq.sh"
exec 2>/dev/null
unset PERL5OPT PERL5LIB PERLLIB PERL5DB PERL_UNICODE
export LC_ALL=C
within() {
  /usr/bin/perl -e '
my $left = shift() - time;
exit 124 if $left < 1;
my $child = fork // exit 124;
if (!$child) { setpgrp(0, 0); exec @ARGV; exit 127 }
setpgrp($child, $child);
$SIG{ALRM} = sub { kill "KILL", -$child; exit 124 };
alarm $left;
waitpid $child, 0;
exit($? & 127 ? 1 : $? >> 8);
' "$ends" "$@"
}
input=$(/usr/bin/perl -0777pe '(my $plain = $_) =~ s/\\"|\x27//g; exit 99 if $plain !~ /push/ && !/\\[^"nt\/]|\0/; s/(\\u[dD][89abAB][[:xdigit:]]{2}\\u[dD][c-fC-F][[:xdigit:]]{2}|\\[^u])|\\u[dD][89a-fA-F][[:xdigit:]]{2}/$1 \/\/ "?"/ge') unread=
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
ran='\$\(([^()]|\([^()]*\))*\)|`[^`]*`'
word='([^[:space:]"'\''\\]|\\"[^"]*"|\\.|"([^"\\]|\\.|'$ran')*"|'\''[^'\'']*'\''|'$ran')+'
printf '%s' "$command" | /usr/bin/grep -Eq "(^|[^[:alnum:]_.-])git([[:space:]]+-([^[:space:]]+|$word)([[:space:]]+([^-[:space:]][^[:space:]]*|$word))?)*[[:space:]]+push([^[:alnum:]_-]|\$)" ||
  printf '%s' "$command" | /usr/bin/tr -d '\047"\\' | /usr/bin/grep -Eq '(^|[^[:alnum:]_.-])git([[:space:]]+-[^[:space:]]+([[:space:]]+[^-[:space:]][^[:space:]]*)?)*[[:space:]]+push([^[:alnum:]_-]|$)' || exit 0
ends=$(($(/bin/date +%s) + 25))
cwd=$(printf '%s' "$input" | field cwd)
session=$(printf '%s' "$input" | field session_id)
[ -n "$cwd" ] && cd "$cwd" || cwd=
printf '%s' "$command" | "${0%/*}/houston-guarded.sh" "$cwd" 15
[ $? -ne 10 ] || exit 0
deny() {
  [ -z "$lacks" ] || exec "$lacks" deny "$1"
  /usr/bin/jq -nc --arg words "$1" '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $words}}'
  exit 0
}
[ -z "$unread" ] ||
  deny "Houston's push guard couldn't read this call, and it looks like a push, so it's refused. Write the command again in plain characters and send it: git push origin HEAD:<branch>."
PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"
parser="$(dirname "$0")/houston-push-refs.awk"
pushes=$(printf '%s' "$command" | from="$cwd" /usr/bin/awk -v track=1 -f "$parser") || pushes=":unread	-	-	"
tab=$(printf '\t')
unknown() { printf '\n:fail:%s\n' "$1"; }
urls=$(printf '%s\n' "$pushes" | while IFS="$tab" read -r dst src remote dir; do
  [ -n "$dst" ] || continue
  if [ "$dst" = :all ] || [ "$dst" = :var ] || [ "$dst" = :unread ] || [ "$dst" = :main ]; then echo "$dst"; continue; fi
  case "$dst" in (heads/main | heads/master) echo :main; continue ;; (refs/*) continue ;; esac
  [ "$(/bin/date +%s)" -lt "$ends" ] || { [ "$dst" != :current ] || dst="this commit"; unknown "$dst"; continue; }
  (
    case "$cwd$dir" in (/*) ;; (*) echo :gone; exit 0 ;; esac
    there=1
    [ -z "$dir" ] || cd "$dir" || there=
    [ -n "$there" ] || [ "$dst" = :current ] || exit 0
    if [ "$dst" = ":current" ]; then
      case "$remote" in (*:main)
        remote=${remote%:main}
        case "$(git config push.default)" in (upstream | tracking) echo :main; exit 0 ;; esac
      esac
      case "$remote" in
        (=*) echo :main; exit 0 ;;
        (%) [ -n "$there" ] || { echo :main; exit 0; } ;;
        (^) case "$(git rev-parse --abbrev-ref '@{-1}')" in (main | master) echo :main; exit 0 ;; esac ;;
        ([+~]*)
          name=${remote#?}
          [ -n "$there" ] && { [ "$remote" != "+$name" ] || git show-ref -q --verify "refs/heads/$name"; } ||
            { within gh pr list --head "$name" --state open --json url -q '.[].url'; [ $? -ne 124 ] || unknown "$name"; exit 0; } ;;
      esac
      branch=$(git symbolic-ref --short -q HEAD)
      if [ "$branch" = main ] || [ "$branch" = master ]; then echo :main; exit 0; fi
      within gh pr view --json url,state -q 'select(.state == "OPEN") | .url'
      [ $? -ne 124 ] || unknown "${branch:-this commit}"
    else
      within gh pr list --head "$dst" --state open --json url -q '.[].url' || unknown "$dst"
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
printf '%s\n' "$urls" | /usr/bin/grep -qx ':gone' &&
  deny "Houston's push guard couldn't open the folder this push runs in, so it's refused. Name the folder and push again: git -C /path/to/repository push origin HEAD:<branch>."
failed=$(printf '%s\n' "$urls" | /usr/bin/sed -n 's/^:fail://p' | /usr/bin/head -1)
[ -z "$failed" ] ||
  deny "Houston could not check whether $failed has a pull request that needs a person, because gh failed or GitHub took too long to answer, so this push is refused. Check gh auth status and GitHub's rate limit, then push again."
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
verdict() {
  [ -z "$lacks" ] || exec "$lacks" verdict
  /usr/bin/jq -er 'if type != "object" or (.needsPerson | type) != "boolean" then error elif .needsPerson then .words elif (.ciUnread | type) == "string" then .ciUnread else "" end'
}
for url in $urls; do
  status=
  [ -z "$session" ] || status=$(within "$cli" ship status --pr "$url" --json --session "$session") || status=
  if [ -z "$status" ]; then
    status=$(within "$cli" ship status --pr "$url" --json) || { [ $? -eq 3 ] && exit 0; status=; }
  fi
  verdict=$(printf '%s' "$status" | verdict) ||
    deny "Houston could not check whether $url needs a person, so this push is refused. Run houston ship status --pr $url to see why, then push again."
  [ -z "$verdict" ] || deny "$verdict"
done
exit 0
