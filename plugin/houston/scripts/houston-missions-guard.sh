#!/bin/bash
[ -x /usr/bin/jq ] || exit 0
exec 2>/dev/null
shopt -s nocasematch
support="$HOME/Library/Application Support/Houston"
me="$(/usr/bin/id -un)"
cap=2000 seen=0 hard=() scanned=""
under() { case "$1/" in "$2"/*) return 0 ;; esac; return 1; }
fold() {
  folded="" saved="$IFS"
  IFS=/
  set -f
  for part in $1; do
    case "$part" in "" | .) ;; ..) folded="${folded%/*}" ;; *) folded="$folded/$part" ;; esac
  done
  set +f
  IFS="$saved"
  folded="${folded:-/}"
}
real() {
  path="$1" hops=0 found=""
  while [ "$hops" -lt 40 ]; do
    case "$path" in /*) ;; *) path="/$path" ;; esac
    hops=$((hops + 1)) head="$path" tail=""
    until [ -z "$head" ] || [ -d "$head" ] || [ -L "$head" ]; do tail="/${head##*/}$tail" head="${head%/*}"; done
    if [ -L "$head" ] && [ ! -d "$head" ]; then
      link="$(/usr/bin/readlink "$head")" || return 1
      case "$link" in /*) path="$link$tail" ;; *) path="${head%/*}/$link$tail" ;; esac
      continue
    fi
    cd -P "${head:-/}" || return 1
    fold "$PWD$tail"
    case "$tail/" in */../*) path="$folded" && continue ;; esac
    found="$folded"
    return 0
  done
  return 1
}
real "$support" && top="$found" || top="$support"
real "$support/Missions" && missions="$found" || missions="$support/Missions"
real "$support/session-family.json" && family="$found" || family="$support/session-family.json"
linked() {
  local each kept
  for each in "$@"; do [ "$each" -ef "$family" ] && return 0; done
  /usr/bin/stat -f %l -- "$@" | /usr/bin/grep -qvx 1 || return 1
  if [ -z "$scanned" ]; then
    scanned=1
    while IFS= read -r -d '' kept; do hard+=("$kept"); done < <(/usr/bin/find "$missions" -type f -links +1 -print0)
  fi
  for kept in "${hard[@]}"; do for each in "$@"; do [ "$each" -ef "$kept" ] && return 0; done; done
  return 1
}
within() {
  fold "$1"
  under "$folded" "$support" || under "$folded" "$top" && return 0
  real "$1" && under "$found" "$top"
}
absolute() {
  word="$1"
  case "$word" in
    "~" | "~/"*) word="$HOME${word:1}" ;;
    "~"*)
      local name="${word%%/*}" away
      name="${name:1}"
      local rest="${word:${#name}+1}"
      case "$name" in
        +) word="$cwd$rest" ;;
        "$me") word="$HOME$rest" ;;
        -* | *[!A-Za-z0-9._-]*) word="$cwd/$word" ;;
        *) eval "away=~$name"; case "$away" in "~"*) word="$cwd/$word" ;; *) word="$away$rest" ;; esac ;;
      esac ;;
    /*) ;;
    *) word="$cwd/$word" ;;
  esac
}
braces() {
  expanded=("$1")
  local commas="${1//[!,]/}" quoted
  [ "${#commas}" -le 10 ] || return 1
  quoted="$(printf %q "$1" | /usr/bin/sed -e 's/\\\([{},]\)/\1/g' -e 's/{\([^{},]*\)\.\.\([^{},]*\)}/\\*/g')"
  eval "expanded=( $quoted )"
}
globbed() {
  candidates=("$1")
  case "$1" in *[*?[]*) ;; *) return 0 ;; esac
  local IFS=/ part base each parts next matches
  set -f
  parts=($1)
  set +f
  candidates=("")
  for part in "${parts[@]}"; do
    [ -n "$part" ] || continue
    next=()
    for base in "${candidates[@]}"; do
      case "$part" in
        *[*?[]*)
          IFS=
          shopt -s nullglob nocaseglob
          matches=("$base"/$part)
          shopt -u nullglob nocaseglob
          IFS=/
          [ "${#matches[@]}" -gt 0 ] || matches=("$base/$part")
          for each in "${matches[@]}"; do next+=("$each"); done ;;
        *) next+=("$base/$part") ;;
      esac
      [ "$((seen + ${#next[@]}))" -le "$cap" ] || return 1
    done
    candidates=("${next[@]}")
  done
  [ "${#candidates[@]}" -gt 0 ] || candidates=("$1")
}
refused() {
  local kind="$1" text="$2" one each name dir lastdir="" lastreal="" files=()
  expanded=("$text")
  if [[ "$kind" == *b* ]]; then braces "$text" || { many=1; return 0; }; fi
  for one in "${expanded[@]}"; do
    absolute "$one"
    candidates=("$word")
    if [[ "$kind" == *g* ]]; then globbed "$word" || { many=1; return 0; }; fi
    for each in "${candidates[@]}"; do
      seen=$((seen + 1))
      [ "$seen" -le "$cap" ] || { many=1; return 0; }
      fold "$each"
      for kept in "$support/Missions" "$support/session-family.json" "$missions" "$family"; do under "$folded" "$kept" && return 0; done
      [ -n "$mentions" ] && { under "$folded" "$support" || under "$folded" "$top"; } && return 0
      name="${each##*/}" dir="${each%/*}"
      if [ -L "$each" ] || [ "$name" = . ] || [ "$name" = .. ] || [ -z "$name" ]; then
        real "$each" || continue
      else
        if [ "$dir" != "$lastdir" ]; then
          lastdir="$dir" lastreal=""
          real "${dir:-/}" && lastreal="$found"
        fi
        [ -n "$lastreal" ] || continue
        found="${lastreal%/}/$name"
      fi
      for kept in "$missions" "$family"; do under "$found" "$kept" && return 0; done
      [ -n "$mentions" ] && under "$found" "$top" && return 0
      [ -f "$found" ] && files+=("$found")
    done
  done
  [ "${#files[@]}" -gt 0 ] && linked "${files[@]}"
}
verdict="$(/usr/bin/jq -r --arg home "$HOME" --arg q "'" '
  def named: ascii_downcase | gsub("/+(\\./+)*"; "/") | test("application[^/]*/+houston");
  def bare: gsub("\"[^\"]*\"|\($q)[^\($q)]*\($q)|\\\\."; "");
  def kind: bare as $b | (if $b | test("\\{[^{}]*(,|\\.\\.)[^{}]*\\}") then "bg" else "" end) + (if $b | test("[*?\\[]") then "g" else "" end);
  (.tool_input // {}) as $input
  | (.cwd // $home) as $cwd
  | "cwd\t\($cwd)",
    if (.tool_name // "" | IN("Write", "Edit", "MultiEdit", "NotebookEdit")) then
      $input.file_path // $input.notebook_path // "" | select(. != "") | "path\t\t" + .
    elif .tool_name == "Bash" then
      ($input.command // "") as $command
      | [$command | scan("(?:[^\\s;|&<>()=`\"\($q)\\\\]|\\\\.|\"[^\"]*\"|\($q)[^\($q)]*\($q))+")
          | select(contains("/") or startswith("~") or startswith("$HOME") or startswith("${HOME}"))
          | "\(kind)\t\(gsub("\\$HOME\\b|\\$\\{HOME\\}"; $home) | gsub("\\\\(?<c>.)"; .c) | gsub("[\"\($q)]"; ""))"] as $words
      | ($command | gsub("[\\\\\"\($q)]"; "")) as $flat
      | if ($words | length) > 100 then "many"
        else
          (if ($flat | named) or ($cwd | named) then "named" else empty end),
          (if ($flat | ascii_downcase | contains("missions") or contains("session-family")) then "mentions" else empty end),
          ($words[] | "word\t\(.)")
        end
    else empty end
')"
deny="" many="" named="" mentions="" cwd="$HOME" tab=$'\t'
while IFS= read -r line; do
  value="${line#*"$tab"}"
  case "$line" in
    many) many=1 ;;
    "cwd$tab"*) cwd="$value" ;;
    named) named=1 ;;
    mentions) mentions=1 ;;
    "path$tab"* | "word$tab"*) refused "${value%%"$tab"*}" "${value#*"$tab"}" && deny=1 ;;
  esac
  [ -n "$deny$many" ] && break
done <<<"$verdict"
if [ -z "$deny$many" ] && [ -n "$mentions" ] && { [ -n "$named" ] || within "$cwd"; }; then deny=1; fi
if [ -n "$many" ]; then
  reason="This command names more than Houston's Missions guard checks at once: over 100 paths, a brace with over 10 commas, or over $cap paths once its braces and globs are expanded. Run it in smaller parts, or name the paths."
elif [ -n "$deny" ]; then
  reason="Houston changes missions, and its record of which session started which, only through its own tools, which check who may change a mission and who leads a session, so its Missions folder and session-family.json take no direct writes. Read a mission with missions_show, missions_search or missions_list, and change it with missions_edit, missions_note, missions_move or missions_link."
else
  exit 0
fi
printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' "$reason"
