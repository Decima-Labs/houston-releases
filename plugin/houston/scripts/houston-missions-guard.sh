#!/bin/bash
[ -x /usr/bin/jq ] || exit 0
exec 2>/dev/null
shopt -s nocasematch
support="$HOME/Library/Application Support/Houston"
me="$(/usr/bin/id -un)"
cap=2000 seen=0 hard=() scanned=""
if [ "$1" != judge ]; then
  /bin/bash "$0" judge <&0 & judge=$!
  { /bin/sleep 3; kill -9 "$judge"; } </dev/null >/dev/null & clock=$!
  wait "$judge"
  verdict=$?
  kill -9 "$clock"
  case "$verdict" in
    0) exit 0 ;;
    10) reason="Houston changes missions, and its record of which session started which, only through its own tools, which check who may change a mission and who leads a session, so its Missions folder and session-family.json take no direct writes. Read a mission with missions_show, missions_search or missions_list, and change it with missions_edit, missions_note, missions_move or missions_link." ;;
    12) reason="This command's here-document names ~/Library, which Houston's Missions guard can't tell apart from a command it runs. If it's text, such as a commit message or a pull request body, write it to a file first and pass the file, as with git commit -F or gh pr create --body-file." ;;
    11) reason="This command names more than Houston's Missions guard checks at once: over 100 paths, a brace with over 10 commas, or over $cap paths once its braces and globs are expanded. Run it in smaller parts, or name the paths." ;;
    *) reason="Houston's Missions guard couldn't finish checking this command in 3 s. Run it in smaller parts, or name the paths." ;;
  esac
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' "$reason"
  exit 0
fi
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
same() {
  local path="$1"
  while [ -n "$path" ]; do
    [ "$path" -ef "$2" ] && return 0
    path="${path%/*}"
  done
  return 1
}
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
above() {
  local path="$missions"
  [ -z "$reads" ] || return 1
  while path="${path%/*}"; [ -n "$path" ] && [ ! "$path" -ef "$HOME" ]; do
    [ "$1" -ef "$path" ] && return 0
  done
  return 1
}
within() {
  fold "$1"
  under "$folded" "$support" || under "$folded" "$top" && return 0
  real "$1" || return 0
  under "$found" "$top" || same "$found" "$top"
}
zoned() {
  local pattern
  within "$1" || above "$1" && return 0
  [ "$1" -ef "$HOME" ] || return 1
  [[ "$zone" == *l ]] && return 0
  for pattern in "${tops[@]}"; do [[ Library == $pattern ]] && return 0; done
  return 1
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
  local commas="${1//[!,]/}" quoted="" one i
  [ "${#commas}" -le 10 ] || return 1
  for ((i = 0; i < ${#1}; i++)); do
    one="${1:i:1}"
    case "$one" in [{},]) ;; *) printf -v one %q "$one" ;; esac
    quoted+="$one"
  done
  quoted="$(printf %s "$quoted" | LC_ALL=C /usr/bin/sed -e 's/{\([^{},]*\)\.\.\([^{},]*\)}/\\*/g')" || return 1
  eval "expanded=( $quoted )" || return 1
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
  local kind="$1" text="$2" one each name dir lastdir=- lastreal="" files=()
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
        real "$each" || { [ -n "$reads" ] || return 0; continue; }
      else
        if [ "$dir" != "$lastdir" ]; then
          lastdir="$dir" lastreal=""
          real "${dir:-/}" && lastreal="$found"
        fi
        [ -n "$lastreal" ] || { [ -n "$reads" ] || return 0; continue; }
        found="${lastreal%/}/$name"
      fi
      for kept in "$missions" "$family"; do under "$found" "$kept" && return 0; done
      same "$found" "$missions" || [ "$found" -ef "$family" ] || above "$found" && return 0
      [ -n "$mentions" ] && { under "$found" "$top" || same "$found" "$top"; } && return 0
      [ -f "$found" ] && files+=("$found")
    done
  done
  [ "${#files[@]}" -gt 0 ] && linked "${files[@]}"
}
inside() {
  refused "" "$1" && return 0
  absolute "$1"
  [ -z "$reads" ] && { [ "$word" -ef "$top" ] || [ "$word" -ef "${family%/*}" ]; }
}
risky() {
  local up="$missions" each
  for each in . ..; do refused "" "$each" && risks+=("$each"); done
  while [ -n "$up" ] && [ ! "$up" -ef "$HOME" ]; do
    [ "${up%/*}" -ef "$cwd" ] && risks+=("${up##*/}")
    up="${up%/*}"
    [ -z "$reads" ] || break
  done
  [ "${family%/*}" -ef "$cwd" ] && risks+=("${family##*/}")
  while IFS= read -r -d '' each; do
    refused "" "$cwd/${each##*/}" && risks+=("${each##*/}")
  done < <(/usr/bin/find -H "$cwd" -mindepth 1 -maxdepth 1 \( -type l -o -type f -links +1 \) -print0)
}
verdict="$(/usr/bin/jq -j --arg home "$HOME" --arg me "$me" --arg q "'" --argjson cap "$cap" '
  def plain: gsub("(?<c>[ſßẞKﬀ-ﬆ])"; {"ſ": "s", "ß": "ss", "ẞ": "ss", "K": "k", "ﬀ": "ff", "ﬁ": "fi", "ﬂ": "fl", "ﬃ": "ffi", "ﬄ": "ffl", "ﬅ": "st", "ﬆ": "st"}[.c]) | ascii_downcase;
  def named: plain | gsub("(?=/\\.?/)/+(?:\\./+)*"; "/") | test("application[^/]*/+houston");
  def bare: gsub("\"[^\"]*\"|\($q)[^\($q)]*\($q)|\\\\."; "");
  def kind: bare as $b | (if $b | test("\\{[^{}]*(,|\\.\\.)[^{}]*\\}") then "bg" else "" end) + (if $b | test("[*?\\[]") then "g" else "" end);
  def pathlike: contains("/") or startswith("~") or startswith("$HOME") or startswith("${HOME");
  def word: "\(kind)\t\(gsub("\\$HOME\\b|\\$\\{HOME(?::?[-=?][^}]*)?\\}"; $home) | gsub("\\\\(?<c>.)"; .c) | gsub("[\"\($q)]"; ""))";
  def unquote: [scan("\($q)([^\($q)]*)\($q)|\"((?:[^\"\\\\]|\\\\[\\s\\S])*)\"|\\\\([\\s\\S])|([^\"\($q)\\\\]+)")] | map(.[0] // (.[1] | values | gsub("\\\\(?<c>[\"\\\\$`\\n])"; .c)) // .[2] // .[3]) | join("");
  def spaced: [scan("[^\\s;|&<>()`\"\($q)\\\\$]*(?:\\\\[\\s\\S]|\"(?:[^\"\\\\]|\\\\[\\s\\S])*\"|\($q)[^\($q)]*\($q)|\\$)(?:[^\\s;|&<>()`\"\($q)\\\\]|\\\\[\\s\\S]|\"(?:[^\"\\\\]|\\\\[\\s\\S])*\"|\($q)[^\($q)]*\($q))*") | select(test("[\\s;&|]|\\$\\{?IFS")) as $w | unquote | gsub("\\$\\{IFS[^}]*\\}|\\$IFS(?![A-Za-z0-9_])"; " ") | select(. != $w)];
  def heredoc: "(?<!<)(?<hh><<-?[ \\t]*(?<hq>[\"\($q)]?)\\\\?(?<ht>[A-Za-z_][A-Za-z0-9_]*)\\k<hq>[^\\n]*\\n)(?:[\\s\\S]*?\\n)?(?<he>[ \\t]*\\k<ht>(?=\\n|$))";
  def kept: "\($q)[^\($q)]*\($q)|\"(?:[^\"\\\\]|\\\\[\\s\\S])*\"|\\\\[\\s\\S]|(?<![^\\s;|&()])#[^\\n]*";
  def bodiless: gsub("(?<k>\(kept))|" + heredoc; .k // .hh + .he);
  def zsh($doc): gsub("(?<k>" + (if $doc then heredoc + "|" else "" end) + kept + "|\\[[^\\]\\s/;|&<>()`]*\\])|(?<![$<>=\\\\])(?<!\\$\\()\\((?:#[^()\\s;&<>`\"\($q)\\\\]*\\)[^\\s/;|&<>()`\"\($q)\\\\]*|(?!\\))[^()\\s;&<>`\"\($q)\\\\]*\\))|<[0-9]*-[0-9]*>|(?<![\\[{\\\\])\\^[^\\s/;|&<>()`\"\($q)\\\\\\]}]*|[^\\s;|&<>()=$`{}#/\"\($q)\\\\\\[]#+|(?<=[^\\s;|&<>()`=:+?#%{},~/-])~[^\\s;|&<>()`\"\($q)\\\\]*"; .k // "*") as $n | if $n == . then . else $n | zsh($doc) end;
  def loose: [scan("\\\\[\\s\\S]|\($q)[^\($q)]*\($q)|\"(?:[^\"\\\\]|\\\\[\\s\\S])*\"|[^\\\\\"\($q)]+") | select(test("^[\\\\\($q)]") | not) | if startswith("\"") then gsub("[*?\\[{]"; "") else . end] | add // "" | test("[$*?\\[{]");
  def reader: map(gsub("[\\\\\"\($q)]"; "")) as $m
    | if $m[0] == "timeout" then ($m[1:] | map(startswith("-") | not) | index(true)) as $i | $i != null and (.[1:$i + 2] | all(loose | not)) and (.[$i + 2:] | length > 0 and reader)
      else ($m[0] | IN("cd", "ls", "pwd", "du", "stat", "file", "wc", "head", "tail", "cat", "grep", "rg", "find", "echo", "printf", "sort", "uniq", "cut", "tr", "test", "[", "realpath", "readlink", "basename", "dirname", "true", "pgrep"))
        and (($m[0] | IN("find", "rg", "sort", "file", "uniq", "printf") | not) or (.[1:] | all(loose | not)))
        and ({find: "^-(delete|exec|ok|fprint|fls)", rg: "^--(pre|hostname)", sort: "^-[^-]*o|^--[oc]", file: "^-[^-]*C|^--c", printf: "^-"}[$m[0]] as $write | $write == null or ($m[1:] | all(test($write) | not)))
        and ($m[0] != "uniq" or ($m[1:] | map(test("^-.") and . != "--") | index(false) | . == null or . >= ($m | length) - 2))
      end;
  def reads: length <= 10000 and (test("`|\\$[(\"\($q)]|\\$\\{(?!HOME\\})") | not) and (gsub("(?<s>^|[\\s;|&])(?:[0-9]*>&[0-9]-?|(?:[0-9]*>>?|&>>?|[0-9]*<)\\s*/dev/null)(?=$|[\\s;|&])"; "\(.s) ")
    | [scan("\\n|[;&|]+|[^\\S\\n]+|(?:[^\\s;&|<>()\\\\\"\($q)]|\\\\[\\s\\S]|\"(?:[^\"\\\\]|\\\\[\\s\\S])*\"|\($q)[^\($q)]*\($q))+|[\\s\\S]")]
    | all(test("^[<>()\\\\\"\($q)]$") | not) and (reduce .[] as $t ([[]]; if $t | test("^[^\\S\\n]+$") then . elif $t | test("^(\\n|[;&|]+)$") then . + [[]] else .[-1] += [$t] end) | map(select(length > 0)) | length > 0 and all(reader)));
  def unsure: [scan("\\$\($q)|\($q)[^\($q)]*\($q)?|\"(?>[^\"\\\\]+|\\\\[\\s\\S])*\"?|\\\\[\\s\\S]?|(?<![^\\s;&|()<>])#[^\\n]*|\\$\\{(?![A-Za-z_][A-Za-z0-9_]*\\})|`|<<|[^\($q)\"\\\\#$`<]+|[\\s\\S]")]
    | any(.[]; if startswith("$\($q)") or startswith("${") or . == "`" or . == "<<" then true
      elif startswith($q) then length < 2 or (endswith($q) | not)
      elif startswith("\"") then gsub("\\\\[^\"\\n]"; "") | length < 2 or (endswith("\"") | not) or test("\\\\[\"\\n]|`|\\$\\(|\\$\\{(?![A-Za-z_][A-Za-z0-9_]*\\})")
      elif startswith("\\") then test("^\\\\([\"\($q)\\n]|$)")
      else startswith("#") and test("[\"\($q)`\\\\]|\\$\\{|<<") end);
  def me: $me | gsub("(?<c>[^A-Za-z0-9_-])"; "\\\(.c)");
  def guesses: me as $m | select(test("\\n") | not)
    | if test("^(?:~(?!\\+?(?:/|$)|\($m)(?:/|$))[^/\\s]*|\\$(?!(?:HOME|\\{HOME\\})(?:/|$))\\{?HOME[^/\\s]*)/+[^/]") then sub("^[^/]*/+"; "") | "~/" + ., .
      elif test("^\\$(?!(?:HOME|\\{HOME\\})(?:/|$))(?:\\{[^}\\s]*\\}|[^/\\s(]+)/+[^/]") then sub("^[^/]*/+"; "")
      else empty end;
  def wider: me as $m
    | test("(?:^|[\\s;|&()<>`=:{,])~(?!\\+?(?:/|$|[\\s;|&()<>`}:,])|\($m)(?:/|$|[\\s;|&()<>`}:,]))|\\$(?:HOME|\\{HOME\\})(?![/\\s;|&()<>`]|$)|(?:^|[\\s;|&()<>`{!])=?(?:\\S*/)?(?:(?:ba|z|da|k|c|tc|mk)?sh|fish|eval|source)(?=$|[\\s;|&()<>`}])|(?:^|[\\s;|&(){}`!])\\.(?=\\s)");
  def linking: test("(?:^|[\\s;|&(){}`!=])=?(?:\\S*/)?(?:zf_|g)?ln(?=$|[\\s;|&(){}`])") and ([splits("[\\n;&|(){}`]+") | select(test("\\S"))] | length > 1);
  def relative: "(?<![^\\s;|&<>()`=])(?<w>[a-z0-9_.*?\\[{][^\\s;|&<>()`=$~]*/missions(?![a-z0-9._-])[^\\s;|&<>()`=$~]*)(?![^\\s;|&<>()`=])";
  def tail: "(?:/*(?=$|[^a-z0-9._/-])|/[^\\s;|&<>()`]*(?:[$*?\\[{`]|\\.\\.))";
  def rawzone($after): plain | gsub("(?=/\\.?/)/+(?:\\./+)*"; "/") | gsub(relative; .w | gsub("/missions(?![a-z0-9._-])"; "/"))
    | test("application[^/]*support/houston\($after)|/missions($|[^a-z0-9._-])|session-family\\.json");
  def rawlib($cwd): ($home | plain | gsub("(?<c>[^a-z0-9_/-])"; "\\\(.c)")) as $h
    | ($home | plain | . + "/" | startswith($cwd | plain | sub("/+$"; "") + "/")) as $up
    | plain | gsub("(?=/\\.?/)/+(?:\\./+)*"; "/")
    | test("(?:(?:\\$home(?::[a-z])+|\\$\\{home[^}]*[:#%/][^}]*\\})(?:/+[^/\\s;|&<>()`]+)*/+library|(?:~[^/\\s]*|\\$home\\b|\\$\\{home(?:[:#%/][^}]*)?\\}" + (if $h == "" then "" else "|" + $h end) + ")/+library|(?:^|[^a-z0-9._-])(?:\\.\\.?/)*\\.\\./library" + (if $up then "|(?:^|[^a-z0-9._/~$-])library" else "" end) + ")" + tail);
  def raw($cwd): rawzone(tail) or rawlib($cwd);
  def tangled: plain | test("(^|[^a-z0-9._-])(missions|library|application|session-family)($|[^a-z0-9._-])|(^|[^a-z0-9._/-])houston($|[^a-z0-9._-])|(?:^|[\\s/;|&<>()`=])(?!\\.\\.?/)[^\\s/;|&<>()`=]+/+\\.\\.(?=$|[/\\s;|&<>()`])|(?:^|[\\s;|&(`{])(?:cd|pushd|chdir)(?=$|[\\s;|&)`}])[\\s\\S]*[\\s/;|&<>()`=]\\.\\.?(?=$|[/\\s;|&<>()`])")
    or any(scan("[^\\s/;|&<>()`=]*[*?\\[{][^\\s/;|&<>()`=]*") | gsub("\\{[^{}]*\\}"; "*") | gsub("\\[[^\\]]*\\]"; "?") | gsub("(?<c>[!-)+-/:->@\\[-`{-~])"; "\\\(.c)") | gsub("\\*"; ".*") | gsub("\\?"; ".") | "^(?:\(.))$"; . as $r | "library", "application support", "houston", "missions", "session-family.json" | test($r));
  def zone: plain | select(test("(^|[^a-z0-9._/-])(missions|houston|library|application)($|[^a-z0-9._-])|(^|[/\\s;|&<>()`=])\\.\\.?($|[/\\s;|&<>()`])|(^|[\\s;|&<>()`=])(?![~$/])[^\\s;|&<>()`=]*[*?\\[]"))
    | "zone\tz" + (if test("(^|[^a-z0-9._/-])(\\./+)*library($|[^a-z0-9._-])") then "l" else "" end),
      ([scan("(?<![^\\s;|&<>()`=])(?:\\./+)*(?![~$/])([^\\s;|&<>()`=/]*[*?\\[][^\\s;|&<>()`=/]*)") | .[0] | gsub("\\{[^{}]*\\}"; "*")] | unique[] | "top\t\(.)");
  def cds: "(?:[^\\s;|&<>()`\\\\\"\($q)]|\\\\[\\s\\S]|\"(?:[^\"\\\\]|\\\\[\\s\\S])*\"|\($q)[^\($q)]*\($q))+" as $w
    | [gsub("(?<![^\\s;|&(`{])(?<c>(?=[a-z]*[\\\\\"\($q)])(?:[a-z]|\\\\[a-z]|\"[a-z]*\"|\($q)[a-z]*\($q))+)(?=$|[\\s;|&)`}])"; .c as $c | $c | gsub("[\\\\\"\($q)]"; "") | if IN("cd", "pushd", "chdir") then . else $c end)
      | scan("(?:^|[\\s;|&(`{])(?:cd|pushd|chdir)(?=$|[\\s;|&)`}])(?:[^\\S\\n]+-[^\\s;|&<>()`]+)*(?:[^\\S\\n]+(\($w))(?=$|[\\s;|&)`}])(?:[^\\S\\n]+(\($w))(?=$|[\\s;|&)`}]))?)?")] as $m
    | ($m | map(.[0] // "~" | select(. != "-"))) as $t
    | [($t + reduce $t[] as $one ([]; . + [if length == 0 or ($one | unquote | test("^(?:/|~|\\$\\{?HOME)")) then $one else .[-1] + "/" + $one end]) | unique), any($m[]; .[1] != null)];
  def paths: "(?<![^\\s;|&<>()`=:+?#%{}-])(?:\\$\\{HOME(?::?[-=?][^}]*)?\\}|\\$HOME\\b|~|/)" as $root
    | "(?<![^\\s;|&<>()`=:+?#%{}-])(?=[^\\s;|&<>()`=]*(?<![^/\\s;|&<>()`=])\\.\\.?(?=$|[/\\s;|&<>()`=]))" as $relative
    | [($root, $relative) as $start | scan($start + "(?:[^\\s;|&<>()`=]| (?=[^\\s;|&<>()`=/-]))*", $start + "[^\\s;|&<>()`=]*")]
    | map(if ([scan("\\{")] | length) < ([scan("\\}")] | length) then sub("\\}+$"; "") else . end) | unique;
  def lines($c; $two): paths as $p
    | [plain | gsub("(?=/\\.?/)/+(?:\\./+)*"; "/") | match(relative; "g").string] as $m
    | zone, (if $two and (([zone] | length > 0) or (plain | test("missions|session-family"))) or (plain | gsub("_"; "") | test("cdpath|cdablevars")) then "unsure" else empty end),($c[] | "cdto\t\(word)"),
      ($c[] as $d | ($m | unique[] | "mword\t\($d + "/" + . | word)"), ($p[] | select((test("^(~|/|\\$\\{?HOME)") | not) and test("(^|/)\\.\\.(/|$)")) | "word\t\($d + "/" + . | word)"));
  def fallback($linking; $cwd; $c; $two): if rawzone("") or ($linking and tangled) then "unsure" elif rawlib($cwd) then (if test("<<") then "heredoc" else "unsure" end)
    else (paths[] | "word\t\(word)"), ([plain | gsub("(?=/\\.?/)/+(?:\\./+)*"; "/") | match(relative; "g").string] | unique[] | "mword\t\(word)"), "cdto\t\t\($cwd)", lines($c; $two) end;
  ((.tool_input // {}) as $input
  | (.tool_name // "" | test("^mcp__.*__terminal_open$")) as $terminal
  | (if $terminal and ($input.cwd | type) == "string" and $input.cwd != "" then $input.cwd | gsub("^\\s+|\\s+$"; "") | (if . == "~" or startswith("~/") then $home + .[1:] else . end) else .cwd // $home end) as $cwd
  | "cwd\t\($cwd)",
    if (.tool_name // "" | IN("Write", "Edit", "MultiEdit", "NotebookEdit")) then
      $input.file_path // $input.notebook_path // "" | select(. != "") | "path\t\t" + .
    elif (.tool_name // "" | IN("Bash", "Monitor")) or $terminal then
      ($input.command // "") as $given
      | ($given | reads) as $reading
      | ($given | bodiless | gsub("[\\\\\"\($q)]"; "") | wider | not) as $doc
      | (if $reading then [$given] else [$given | recurse(if $doc then bodiless else . end | spaced[])] end | map(zsh($doc))) as $parts
      | ($parts | join("\n")) as $command
      | "(?:[^\\s;|&<>()=`\"\($q)\\\\]|\\\\.|\"[^\"]*\"|\($q)[^\($q)]*\($q))+" as $token
      | [$parts[0] | scan($token)] as $first
      | ($first + [$parts[1:][] | scan($token)]) as $tokens
      | [$tokens[] | select(pathlike) | word] as $words
      | ($command | gsub("\\\\\\n|[\\\\\"\($q)]"; "")) as $flat
      | if ([$first[] | select(pathlike)] | length) > 100 then "many"
        else [
          (if ($flat | named) or ($cwd | named) then "named" else empty end),
          (if ($flat | plain | contains("missions") or contains("session-family")) then "mentions" else empty end),
          ($flat | linking) as $linking
          | ($command | if $doc then bodiless else . end | cds) as [$c, $two]
          | (if $command | unsure then $flat | fallback($linking; $cwd; $c; $two) elif $reading then "reads"
            elif $linking or ($flat | wider) or $parts[0] != $given or any($parts[1:][]; gsub("[\\\\\"\($q)]"; "") | raw($cwd)) then $flat | fallback($linking; $cwd; $c; $two)
            elif $c != [] then $flat | lines($c; $two) else empty end),
          "dir\t\($cwd)",
          ($words[] | "word\t\(.)"),
          ($tokens[] | select(pathlike) | gsub("[\\\\\"\($q)]"; "") | guesses | "word\t\(word)"),
          ([$tokens[] | select(pathlike | not)] | unique | if length > $cap or ([.[] | select(kind | contains("b"))] | length) > 100 then "bares" else .[] | "bare\t\(word)" end)
        ] | (.[] | select(startswith("word\t") or startswith("mword\t") | not)), (map(select(startswith("word\t") or startswith("mword\t"))) | unique[]) end
    else empty end)
  | (if explode | any(. == 0 or . == 30) then "many" else . end) + "\u001e"
')" || exit 10
deny="" many="" heredoc="" named="" mentions="" reads="" zone="" cwd="$HOME" tab=$'\t' listed="" crowd="" bares=() risks=() cds=() tops=()
while IFS= read -r -d $'\x1e' line; do
  value="${line#*"$tab"}"
  case "$line" in
    many) many=1 ;;
    "cwd$tab"*) cwd="$value" ;;
    named) named=1 ;;
    mentions) mentions=1 ;;
    reads) reads=1 ;;
    unsure) deny=1 ;;
    heredoc) deny=1 heredoc=1 ;;
    "zone$tab"*) zone="$value" ;;
    "cdto$tab"*) cds+=("$value") ;;
    "top$tab"*) tops+=("$value") ;;
    "dir$tab"*) inside "$value" && deny=1 ;;
    "path$tab"* | "word$tab"*) refused "${value%%"$tab"*}" "${value#*"$tab"}" && deny=1 ;;
    "mword$tab"*) real "$cwd" && fold "$cwd" && [ "$found" = "$folded" ] && ! refused "${value%%"$tab"*}" "${value#*"$tab"}" || deny=1 ;;
    "bare$tab"*)
      bares+=("$value")
      [ -n "${value%%"$tab"*}" ] || [ -e "$cwd/${value#*"$tab"}" ] || [ -L "$cwd/${value#*"$tab"}" ] && listed=1 ;;
    bares) listed=1 crowd=1 ;;
  esac
  [ -n "$deny$many" ] && break
done <<<"$verdict"
[ -n "$listed" ] && [ -z "$deny$many" ] && risky
[ -n "$crowd" ] && [ "${#risks[@]}" -gt 0 ] && many=1
for value in "${bares[@]}"; do
  [ "${#risks[@]}" -gt 0 ] && [ -z "$deny$many" ] || break
  kind="${value%%"$tab"*}" expanded=("${value#*"$tab"}")
  if [[ "$kind" == *b* ]]; then braces "${expanded[0]}" && seen=$((seen + ${#expanded[@]})) && [ "$seen" -le "$cap" ] || many=1; fi
  for one in "${expanded[@]}"; do
    for name in "${risks[@]}"; do
      { if [[ "$kind" == *g* ]]; then [[ "$name" == $one ]]; else [[ "$name" == "$one" ]]; fi || [ "$cwd/$one" -ef "$cwd/$name" ]; } && deny=1
    done
  done
done
for value in "${cds[@]}"; do
  [ -n "$zone" ] && [ -z "$deny$many" ] || break
  absolute "${value#*"$tab"}"
  candidates=("$word")
  if [[ "${value%%"$tab"*}" == *g* ]]; then globbed "$word" || many=1; fi
  for each in "${candidates[@]}"; do zoned "$each" && deny=1; done
done
if [ -z "$deny$many" ] && [ -n "$mentions" ] && { [ -n "$named" ] || within "$cwd"; }; then deny=1; fi
[ -n "$many" ] && exit 11
[ -n "$heredoc" ] && exit 12
[ -n "$deny" ] && exit 10
exit 0
