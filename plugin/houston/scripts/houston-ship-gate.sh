#!/bin/sh
export LC_ALL=C
[ -x /usr/bin/jq ] || exit 0
exec 2>/dev/null
unset PERL5OPT PERL5LIB PERLLIB PERL5DB PERL_UNICODE
input=$(/usr/bin/perl -0777pe 's/(\\u[dD][89abAB][[:xdigit:]]{2}\\u[dD][c-fC-F][[:xdigit:]]{2}|\\[^u])|\\u[dD][89a-fA-F][[:xdigit:]]{2}/$1 \/\/ "?"/ge') unread=
printf '%s' "$input" | /usr/bin/jq -e 'type == "object"' >/dev/null || { unread=1; input=$(printf '%s' "$input" | /usr/bin/perl -0777pe 's/\\(?:u00([[:xdigit:]]{2})|(.))|"/defined $1 ? chr hex $1 : ($2 \/\/ "n") =~ tr{nrt}{\n\r\t}r/gse' | /usr/bin/jq -Rs '{tool_name: "Bash", tool_input: {command: .}}'); }
socket="$HOME/Library/Application Support/Houston/ship.sock"
chats="$HOME/Library/Application Support/Houston/Chat files"
older="--add-dir=$chats"
marker="--allowedTools=Read(/$(printf '%s' "$chats" | /usr/bin/tr '\\[](),' '??????')/**)"
deny() {
  /usr/bin/jq -nc --arg words "$1" '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $words}}'
  exit 0
}
[ "$(printf '%s' "$input" | /usr/bin/jq -r '.tool_name // empty')" = Bash ] || exit 0
command=$(printf '%s' "$input" | /usr/bin/jq -r '.tool_input.command // empty' | /usr/bin/awk '{ if (sub(/\\$/, "")) printf "%s", $0; else print }')
named=0
pushing=0
creating=0
printf '%s' "$command" | /usr/bin/grep -Eiq 'ship[^[:alnum:]]{0,3}sock' && named=1
piece='([^[:space:]"'\''\\]|\\.|\$'\''([^'\''\\]|\\.)*'\''|'\''[^'\'']*'\''|"([^"\\]|\\.)*")'
bare='([^-[:space:]"'\''\\]|\\.|\$'\''([^'\''\\]|\\.)*'\''|'\''[^'\'']*'\''|"([^"\\]|\\.)*")'
options='([[:space:]]+-'"$piece"'+([[:space:]]+'"$bare$piece"'*)?)*'
flags="$options[[:space:]]+"
q='(["'\''\\]|\$["'\'']|\$\{[^}]{0,64}\}|\$[[:alnum:]_@*]{1,64}|\$\([^)]{0,64}\)|`[^`]{0,64}`)*'
git='(^|[^[:alnum:]_.-])g'"$q"'i'"$q"'t(\.exe)?'"$q"
gh='(^|[^[:alnum:]_.-])g'"$q"'h(\.exe)?'"$q"
line=$(printf '%s' "$command" | /usr/bin/tr '\n' ' ')
printf '%s' "$line" | /usr/bin/grep -Eiq "$git$flags$q"'p'"$q"'u'"$q"'s'"$q"'h'"$q"'([^[:alnum:]_-]|$)' && pushing=1
printf '%s' "$line" | /usr/bin/grep -Eiq "$git$options"'[[:space:]]+'"$q"'-'"$q"'(c|-config-env)(=|[[:space:]]+)?'"$q"'alias'"$q"'\.' && pushing=1
printf '%s' "$line" | /usr/bin/grep -Eiq 'GIT_CONFIG[[:alnum:]_]*=[^[:space:]]*alias\.' && pushing=1
printf '%s' "$line" | /usr/bin/grep -Eiq "$gh$flags$q"'p'"$q"'r'"$q"'[[:space:]]+'"$q"'c'"$q"'r'"$q"'e'"$q"'a'"$q"'t'"$q"'e'"$q"'([^[:alnum:]_-]|$)' && creating=1
[ $named = 1 ] || [ $pushing = 1 ] || [ $creating = 1 ] || exit 0
houstons() {
  case "$(printf '{"question":"houstons"}\n' | /usr/bin/nc -w 10 -U "$socket" | /usr/bin/jq -r '.houstons')" in
    (true) return 0 ;;
    (false) return 1 ;;
  esac
  chain=""
  pid=$$
  while [ -n "$pid" ] && [ "$pid" -gt 1 ]; do
    /bin/ps -ww -o args= -p "$pid" | /usr/bin/grep -qF -e "$marker" -e "$older" && return 0
    chain="$chain $pid"
    pid=$(/bin/ps -o ppid= -p "$pid" | /usr/bin/tr -d ' ')
  done
  /usr/bin/jq -e --arg marker "$marker" --arg older "$older" --arg chain "$chain" '
    ($chain | split(" ") | map(select(. != "") | tonumber)) as $pids
    | any(.workers[]?; ([.pid, .replPid] | any(. as $pid | $pids | index([$pid]) != null))
      and (((.dispatch.respawnFlags // []) + (.dispatch.launch.args // []) + (.dispatch.launch.flagArgs // [])) | any(. == $marker or . == $older)))
  ' "$HOME/.claude/daemon/roster.json" >/dev/null
}
houstons || exit 0
[ $named = 0 ] ||
  deny "Houston's ship socket is Houston's own, so a session can't use or replace it. Run houston ship check to have Houston run the pre-PR check."
[ $pushing = 1 ] || [ $creating = 1 ] || exit 0
[ -z "$unread" ] ||
  deny "Houston's ship gate couldn't read this call, and it looks like a push or a pull request, so it's refused. Write the command again in plain characters and send it."
printf '%s' "$command" | /usr/bin/sed -E "s/'[^']*'//g; s/\"([^\"\\\\]|\\\\.)*\"//g" | /usr/bin/grep -Eq '&&|\|\||;|`|\$\(' &&
  deny "Houston's ship gate judges a push or pull request only in a command of its own, so it sees the commit that's really sent. Commit, change folder or switch branch first, then push in a separate command: git push origin HEAD:<branch>."
[ "$(printf '%s' "$command" | /usr/bin/wc -l)" -lt 1 ] ||
  deny "Houston's ship gate judges a push or pull request only in a one-line command of its own. Put a pull request's body in a file with --body-file, then run it again."
parser="$(dirname "$0")/houston-push-refs.awk"
[ -r "$parser" ] || deny "Houston's ship gate is missing its push parser, so it refuses this push or pull request. Reinstall the houston plugin."
cwd=$(printf '%s' "$input" | /usr/bin/jq -r '.cwd // empty')
[ -n "$cwd" ] && cd "$cwd" || deny "Houston's ship gate couldn't open this session's folder, so it refuses this push or pull request."
tab=$(printf '\t')
verdicts=$({
  [ $creating = 0 ] || printf ':current\tHEAD\t-\t\n'
  [ $pushing = 0 ] || printf '%s' "$command" | /usr/bin/awk -f "$parser"
} | {
  while IFS="$tab" read -r dst src remote dir; do
    case "$dst" in
      (:unread|:var|:all) echo ":unchecked"; continue ;;
    esac
    [ "$src" != - ] || continue
    (
      [ -z "$dir" ] || cd "$dir" || { echo ":unchecked"; exit 0; }
      tree=$(/usr/bin/git rev-parse --verify -q "$src^{tree}") || { echo ":unchecked"; exit 0; }
      top=$(/usr/bin/git rev-parse --show-toplevel) && [ -n "$top" ] || { echo ":unchecked"; exit 0; }
      here=$(/usr/bin/git symbolic-ref -q --short HEAD) || here=
      for name in "$here" "${src#+}" "${dst#+}"; do
        case "$name" in (try/*|refs/heads/try/*) echo ":candidate"; exit 0 ;; esac
      done
      if [ "$remote" = - ]; then
        branch=$(/usr/bin/git symbolic-ref -q --short HEAD) || branch=
        remote=$({ [ -n "$branch" ] && /usr/bin/git config --get "branch.$branch.pushRemote"; } || /usr/bin/git config --get remote.pushDefault || { [ -n "$branch" ] && /usr/bin/git config --get "branch.$branch.remote"; } || echo origin)
      fi
      fetch=$(/usr/bin/git config --get-all "remote.$remote.url") && [ -n "$fetch" ] && [ "$(printf '%s\n' "$fetch" | /usr/bin/wc -l)" -eq 1 ] || { echo ":remote"; exit 0; }
      [ "$(/usr/bin/git remote get-url --push --all "$remote")" = "$fetch" ] || { echo ":remote"; exit 0; }
      [ -S "$socket" ] || { echo ":closed"; exit 0; }
      answer=$(/usr/bin/jq -nc --arg tree "$tree" --arg repo "$top" --arg remote "$remote" '{tree: $tree, repo: $repo, remote: $remote}' | /usr/bin/nc -w 20 -U "$socket")
      case "$(printf '%s' "$answer" | /usr/bin/jq -r '.verdict // empty | strings')" in
        (passed|none) ;;
        (filling) echo ":filling" ;;
        (failed) printf '%s\t%s\n' "$(printf '%s' "$answer" | /usr/bin/jq -rj '.check // empty | strings' | /usr/bin/tr '\t\n' '  ')" "$(/usr/bin/git rev-parse --short "$src")" ;;
        (*) echo ":unknown" ;;
      esac
    )
  done
})
printf '%s\n' "$verdicts" | /usr/bin/grep -qx ':candidate' &&
  deny "This branch is one of several candidates for one task. Houston publishes only the one that's kept, so commit your work and stop here."
printf '%s\n' "$verdicts" | /usr/bin/grep -qx ':unchecked' &&
  deny "Houston's ship gate couldn't tell which commit this push or pull request sends, so it's refused. Push one branch by name: git push origin HEAD:<branch>."
printf '%s\n' "$verdicts" | /usr/bin/grep -qx ':remote' &&
  deny "Houston's ship gate judges a push by the repository it goes to, and this one goes to a URL, or to a remote whose push URL isn't its one fetch URL (a pushurl, a pushInsteadOf or several URLs), so it's refused. Push to a remote this checkout names, such as origin, without a separate push URL."
printf '%s\n' "$verdicts" | /usr/bin/grep -qx ':closed' &&
  deny "Houston isn't running, so its ship gate can't tell whether this repository's pre-PR check passed, and it's refused. Open Houston, run houston ship check, then push."
printf '%s\n' "$verdicts" | /usr/bin/grep -qx ':filling' &&
  deny "Houston is filling its copy of this repository's main from GitHub, so its ship gate can't judge this push yet. Try again in a minute."
printf '%s\n' "$verdicts" | /usr/bin/grep -qx ':unknown' &&
  deny "Houston couldn't read this repository's main from GitHub, so its ship gate can't tell whether the pre-PR check passed, and it's refused. Check the network and the repository's origin, then push again."
failed=$(printf '%s\n' "$verdicts" | /usr/bin/grep -v '^$' | /usr/bin/head -n 1)
[ -n "$failed" ] || exit 0
deny "This repository's pre-PR check (${failed%%"$tab"*}, from .houston/ship.json) hasn't passed on ${failed##*"$tab"}. Run houston ship check to have Houston run it, then push or open the pull request."
