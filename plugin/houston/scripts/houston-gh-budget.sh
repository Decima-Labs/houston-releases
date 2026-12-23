#!/bin/sh
[ -x /usr/bin/jq ] || exit 0
exec 2>/dev/null
command=$(/usr/bin/jq -r '.tool_input.command // empty')
[ -n "$command" ] || exit 0
printf '%s\n' "$command" | /usr/bin/awk '
function unknown(rest, k,   end) {
  end = match(rest, /[,}]/)
  if (end) rest = substr(rest, 1, end - 1)
  if (rest ~ /[$`]/) return 1
  if (end || k + 1 > n || t[k + 1] ~ /^-|:\/\/|(^|\/)repos\//) return 0
  return C[k + 1]
}
function writes(   k, a, low, method, sends, target, file, blind, write) {
  method = ""; sends = 0; target = 0; file = 0; blind = 0
  L[n + 1] = n + 1; L[n + 2] = n + 2
  for (k = n; k >= 1; k--) {
    a = t[k]; low = tolower(a)
    write = target && (method == "" ? sends : toupper(method) != "GET") && (mark || file || blind || escaped)
    L[k] = a ~ /^-/ ? L[k + (a ~ /^(-R|--repo)$/ ? 2 : 1)] : k
    if (write && (low ~ /^[$(`{]*(.*\/)?curl[)`}]*$/ || low ~ /(^|\/)[^\/]*[$`?*[{][^\/]*$/ || (low ~ /^[$(`{]*(.*\/)?gh[)`}]*$/ && t[L[k + 1]] == "api"))) return 1
    if ((low ~ /(^|\/)statuses([\/?#]|$)/ && (low !~ /:\/\// || low ~ /^[a-z]*:\/\/([^\/@]*@)?[^\/]*github/)) || (named && a ~ /repos\/+[^\/]+\/+[^\/]+\/+[^\/]*[$`]/)) target = 1
    C[k] = unknown(a, k)
    if (a ~ /context[=:]/ && unknown(substr(a, match(a, /context[=:]/) + RLENGTH), k)) blind = 1
    if (a ~ /^@|=@|^-[dfF]@|^--input|^-T$|^--upload-file/) file = 1
    if (a ~ /^(-X|--method|--request)$/) method = t[k + 1]
    else if (a ~ /^(-X|--method=|--request=)./) { method = a; sub(/^(-X|--method=|--request=)/, "", method) }
    else if (a ~ /^(-[dfFT]|--field|--raw-field|--input|--upload-file|--json|--form[a-z-]*|--data[a-z-]*)(=|$)/ || a ~ /^-[dfF]./) sends = 1
  }
  return 0
}
function join(lo, hi,   mid) {
  if (lo >= hi) return lo == hi ? lines[lo] "\n" : ""
  mid = int((lo + hi) / 2)
  return join(lo, mid) join(mid + 1, hi)
}
{ lines[NR] = $0 }
END {
  line = join(1, NR)
  if (tolower(line) !~ /s[\047"\\]*t[\047"\\]*a[\047"\\]*t[\047"\\]*u[\047"\\]*s[\047"\\]*e[\047"\\]*s/) exit 1
  escaped = line ~ /\\[uU][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F]|\\[xX][0-9a-fA-F][0-9a-fA-F]|\\[0-7][0-7][0-7]|%[0-9a-fA-F][0-9a-fA-F]/
  gsub(/\\\n/, " ", line)
  gsub(/\\x20|\\040|\\u0020|%20|\+/, " ", line)
  gsub(/[\047"\\]/, "", line)
  mark = tolower(line) ~ /houston[[:space:]]*pre-pr/
  named = tolower(line) ~ /statuses/
  gsub(/&&|\|\||[;|&]/, "\n", line)
  m = split(line, segments, "\n")
  for (s = 1; s <= m; s++) {
    n = split(segments[s], t, /[[:space:]]+/)
    if (t[1] == "") { for (i = 1; i < n; i++) t[i] = t[i + 1]; n-- }
    if (writes()) exit 0
  }
  exit 1
}
' && {
  /usr/bin/jq -cn --arg reason "Only Houston posts the \"Houston pre-PR\" mark, after a pre-PR check passes, so an agent's command can't write that status, or a status whose body it reads from a file. Run the check with ship_check and Houston marks the pull request; another status names its context as plain text, with -f context=… in the command, not from a variable, a command or an escape." '{
    hookSpecificOutput: { hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $reason }
  }'
  exit 0
}
poll=$(printf '%s\n' "$command" | /usr/bin/awk '
function ends(   w, b) {
  if (cur == "") return
  w = cur; cur = ""
  if (oarg) oarg = 0
  else {
    if (shell) { if (w ~ /^[-+][oO]$/) oarg = 1; else if (w ~ /^-[A-Za-z]*c[A-Za-z]*$/) shell = 2; else if (w !~ /^[-+]/) shell = 0 }
    if (index(w, "sh") || index(w, "SH") || index(w, "Sh") || index(w, "sH")) { b = tolower(w); sub(/^.*\//, "", b); if (b ~ /^(ba|z|da|k)?sh$/) { shell = 1; oarg = 0 } }
  }
  if (first == "" && w !~ /^[A-Za-z_][A-Za-z0-9_]*=/ && w !~ /^(do|then|else|sudo|exec|time|nohup|command)$/) { first = tolower(w); sub(/^.*\//, "", first) }
  prev = w
}
function put(s,   m, i, q, w, a, z) {
  if (s == "") return
  printf "%s", s
  if (s == "\n") { ends(); first = ""; prev = ""; shell = 0; oarg = 0; last = " "; return }
  if (s ~ /[;&|()`\n]/) { m = split(s, q, /[;&|()`\n]/); ends(); first = ""; prev = ""; shell = 0; oarg = 0; s = q[m]; if (s == "") { last = " "; return } }
  z = substr(s, length(s))
  if (s ~ /[ \t]/) {
    a = substr(s, 1, 1)
    if (a == " " || a == "\t") ends()
    m = split(s, w)
    for (i = 1; i < m; i++) { cur = cur w[i]; ends() }
    if (z == " " || z == "\t") { cur = cur w[m]; ends(); last = " "; return }
    s = w[m]
  }
  if (length(cur) < 64) cur = cur s
  last = z
}
function pieces(L,   a, b, c, na, nb, nc, i, j, k) {
  np = 0
  na = split(L, a, "\"")
  for (i = 1; i <= na; i++) {
    if (i > 1) p[++np] = "\""
    if (!index(a[i], "\047") && !index(a[i], "\\")) { p[++np] = a[i]; continue }
    nb = split(a[i], b, "\047")
    for (j = 1; j <= nb; j++) {
      if (j > 1) p[++np] = "\047"
      if (!index(b[j], "\\")) { p[++np] = b[j]; continue }
      nc = split(b[j], c, "\\")
      for (k = 1; k <= nc; k++) { if (k > 1) p[++np] = "\\"; p[++np] = c[k] }
    }
  }
}
function runs(sub_) {
  if (first == "watch") return 1
  if (cur == "" && ((shell == 2 && !oarg) || tolower(prev) == "eval" || first == "ssh" || feeds || (prev == "<<<" && first ~ /^(ba|z|da|k)?sh$/))) return 2
  return sub_
}
function names(s,   q, m, i) {
  m = split(s, q, "$")
  for (i = 2; i <= m; i++) if (match(q[i], /^\{?[A-Za-z_][A-Za-z0-9_]*/)) put("$" substr(q[i], RSTART, RLENGTH))
}
function opening(k, c,   j, d, digits, safe, size, sub_, skip, shut) {
  quote = (c == "\047" && last == "$") ? "$" : c
  shut = quote == "\"" ? "\"" : "\047"
  sub_ = 0; digits = 1; safe = 1; size = 0; skip = 0
  for (j = k + 1; j <= np; j++) {
    d = p[j]
    if (d == "") continue
    if (skip) { skip = 0; if (length(d) == 1) continue; d = substr(d, 2) }
    else if (d == "\\" && quote != "\047") { skip = 1; safe = 0; digits = 0; continue }
    else if (d == shut) break
    size += length(d)
    if (d !~ /^[0-9]*$/) digits = 0
    if (d !~ /^[A-Za-z0-9_{}%@.:\/=,+-]*$/) safe = 0
    if (quote == "\"" && (index(d, "`") || index(d, "$("))) sub_ = 1
  }
  j = runs(sub_)
  if (j == 2) { put(";"); mode = 1 }
  else if (j == 1 || (size && digits)) mode = 1
  else { put("Q"); mode = (safe && size <= 64) ? 1 : 2 }
}
{
  L = $0
  if (here != "") {
    body = L; sub(/^[ \t]+/, "", body); sub(/[ \t]+$/, "", body)
    if (body == here) { here = ""; next }
    if (!fed) next
  } else if (index(L, "<<") && match(L, /<<-?[ \t]*[\\\047"]?[A-Za-z_][A-Za-z0-9_]*/) && substr(L, RSTART - 1, 1) != "<") {
    here = substr(L, RSTART, RLENGTH); sub(/^<<-?[ \t]*[\\\047"]?/, "", here)
    fed = substr(L, 1, RSTART - 1) ~ /(^|[;&|( \t\/])((ba|z)?sh|ssh)([ \t]|$)/
  }
  feeds = index(L, "|") && tolower(L) ~ /\|[ \t]*((sudo|exec|command|env)[ \t]+)*([^ \t;&|<>()]*\/)?(ba|z|da|k)?sh([ \t;&|)<>]|$)/
  pieces(L)
  for (; np > 0 && p[np] == ""; np--) ;
  cont = 0
  for (k = 1; k <= np; k++) {
    s = p[k]
    if (s == "") continue
    if (quote != "") {
      if (esc) {
        esc = 0
        if (mode == 1) put(s)
        else if (quote == "\"" && length(s) > 1) names(substr(s, 2))
        continue
      }
      if (s == "\\" && quote != "\047") { esc = 1; if (mode == 1) put(s); continue }
      if (s == (quote == "\"" ? "\"" : "\047")) { quote = ""; continue }
      if (mode == 1) put(s)
      else if (quote == "\"" && index(s, "$")) names(s)
      continue
    }
    if (esc) {
      esc = 0
      c = substr(s, 1, 1)
      put(c ~ /[A-Za-z0-9_.\/:=@%+,-]/ ? c : "_")
      if (length(s) == 1) continue
      s = substr(s, 2)
    }
    if (s == "\\") { if (k == np) { cont = 1; break } esc = 1; continue }
    if (s == "\047" || s == "\"") { opening(k, s); continue }
    if (index(s, "#")) {
      c = (cur == "" && (last == "" || index(" \t;&|()", last))) && substr(s, 1, 1) == "#"
      if (c || match(s, /[ \t;&|()]#/)) { if (!c) put(substr(s, 1, RSTART)); break }
    }
    put(s)
  }
  esc = 0
  if (quote == "" || mode == 1) put(cont ? " " : "\n")
}
' | /usr/bin/awk '
BEGIN {
  m = split("while,until,for,select,done,if,fi,case,esac,{,},do,then,else,elif,!,function,time,exec,builtin,nohup,sudo,eval,noglob,nocorrect,command,env,nice,caffeinate,timeout,gtimeout,stdbuf,xargs,sh,bash,zsh,dash,ksh,ssh,sleep,watch,gh,curl,wget,yes,seq,jot", hw, ",")
  for (k = 1; k <= m; k++) hot[hw[k]] = 1
}
function seconds(word,   unit, v) {
  if (word !~ /^[0-9]+(\.[0-9]+)?[smhd]?$/) return 0
  unit = substr(word, length(word)); v = word + 0
  return unit == "m" ? v * 60 : unit == "h" ? v * 3600 : unit == "d" ? v * 86400 : v
}
function every(from, to,   k, v, low, got) {
  low = -1
  for (k = from; k <= to; k++) {
    if (t[k] ~ /^(--interval|-[A-Za-z]*[in])$/) { v = t[k + 1]; k++ }
    else if (t[k] ~ /^--interval=/) { v = t[k]; sub(/^--interval=/, "", v) }
    else if (t[k] ~ /^-[A-Za-z]*[in]=?[^A-Za-z=]/) { v = t[k]; sub(/^-[A-Za-z]*[in]=?/, "", v) }
    else continue
    got = v ~ /^[0-9]+(\.[0-9]+)?$/ ? v + 0 : 0
    if (low < 0 || got < low) low = got
  }
  return low < 0 ? 0 : low
}
function note(what) { if (said == "") said = what }
function opens(kind, cond) {
  depth++; K[depth] = kind; C[depth] = cond; G[depth] = 0; W[depth] = 0; S[depth] = 0; M[depth] = 0; V[depth] = ""; T[depth] = tick; R[depth] = 0; N[depth] = ""
  NK[kind]++
}
function shuts(   k, used, i, m, names, poll) {
  if (depth < 1) return
  k = K[depth]; poll = 0
  if (k == "loop" || k == "each") {
    used = V[depth] == ""
    m = split(V[depth], names, " ")
    for (i = 1; i <= m; i++) if (seen[names[i]] > T[depth]) used = 1
    poll = G[depth] && W[depth] < 120 && (k == "loop" || S[depth] || M[depth] || !used)
  }
  if (k == "func") { poll = G[depth] && R[depth] && W[depth] < 120; if (G[depth]) calls[N[depth]] = 1; open[N[depth]]-- }
  if (poll) note("a loop calls GitHub with less than 2 minutes of sleep between its turns")
  if (depth > 1 && k != "func") { if (G[depth]) G[depth - 1] = 1; if (S[depth]) S[depth - 1] = 1; if (!C[depth]) W[depth - 1] += W[depth] }
  NK[k]--; depth--
}
function popto(a, b) { if (!(NK[a] + NK[b])) return; while (depth && K[depth] != a && K[depth] != b) shuts(); shuts() }
function poploop() { if (!(NK["loop"] + NK["each"] + NK["few"])) return; while (depth && K[depth] !~ /^(loop|each|few)$/) shuts(); shuts() }
function arrays(line,   out, r, k, part, c) {
  out = ""
  for (c = 0; c < 64 && match(line, /for[ \t]*\(\([ \t]*[A-Za-z_][A-Za-z0-9_]*[ \t]*=[ \t]*0[ \t]*;[ \t]*[A-Za-z_][A-Za-z0-9_]*[ \t]*<[ \t]*\$\{#[A-Za-z_][A-Za-z0-9_]*\[[@*]\]\}[ \t]*;[ \t]*([A-Za-z_][A-Za-z0-9_]*[ \t]*\+\+|\+\+[ \t]*[A-Za-z_][A-Za-z0-9_]*)[ \t]*\)\)/); c++) {
    r = substr(line, RSTART, RLENGTH); k = split(r, part, /[^A-Za-z0-9_]+/)
    if (part[k] == "") k--
    if ((RSTART == 1 || substr(line, RSTART - 1, 1) !~ /[A-Za-z0-9_]/) && part[2] == part[4] && part[2] == part[k]) r = "for " part[2] " in __array__"
    out = out substr(line, 1, RSTART - 1) r; line = substr(line, RSTART + RLENGTH)
  }
  return out line
}
function many(word) { sub(/^.*\//, "", word); word = tolower(word); return word == "yes" || word == "seq" || word == "jot" }
function few(i,   k, c) {
  if (i == n) return -1
  for (k = i + 1; k <= n && t[k] != "in"; k++) ;
  if (k > n) return 0
  c = 0
  for (k++; k <= n && t[k] != "do"; k++) { if (t[k] == "__many__") return -1; if (t[k] == "__array__") return 0; if (t[k] !~ /^[A-Za-z0-9_.:\/@%+,=-]+$/) return 0; c++ }
  return c <= 3
}
function read_names(k,   out) {
  out = ""
  for (; k <= n; k++) {
    if (t[k] ~ /^-[dinNptu]$/) k++
    else if (t[k] == "-a") { out = out " " t[k + 1]; k++ }
    else if (t[k] ~ /^[A-Za-z_][A-Za-z0-9_]*$/) out = out " " t[k]
  }
  return out == "" ? "REPLY" : substr(out, 2)
}
function plain(i,   k) {
  if (t[i + 1] !~ /^[0-9]+(\.[0-9]+)?[smhd]?$/) return 0
  for (k = i + 2; k <= n; k++) {
    if (t[k] ~ /^[0-9]*(>>?|<)$/) k++
    else if (t[k] !~ /^[0-9]*(>>?|<)/) return 0
  }
  return 1
}
function github(word) { word = tolower(word); return word == "gh" || word ~ /\/gh$/ }
function uses(word,   parts, m, p) {
  m = split(word, parts, "$")
  for (p = 2; p <= m; p++) if (match(parts[p], /^\{?[A-Za-z_][A-Za-z0-9_]*/)) { word = substr(parts[p], RSTART, RLENGTH); sub(/^\{/, "", word); seen[word] = tick }
}
function reads(i,   w, low, k, j, noun, verb, wrapped, bare, found) {
  wrapped = 0; bare = 1
  while (i <= n) {
    w = t[i]; low = tolower(w)
    if (w == "while" || w == "until") {
      if (t[i + 1] == "read" || (t[i + 1] ~ /^[A-Za-z_][A-Za-z0-9_]*=/ && t[i + 2] == "read")) { opens("each", 0); V[depth] = read_names(t[i + 1] == "read" ? i + 2 : i + 3); M[depth] = chain == "|" && many(source) }
      else opens("loop", 0)
      i++; continue
    }
    if (w == "for" || w == "select") { j = few(i); opens(j > 0 ? "few" : "each", 0); M[depth] = j < 0; if (t[i + 1] ~ /^[A-Za-z_][A-Za-z0-9_]*$/) V[depth] = t[i + 1]; return }
    if (w == "done") { poploop(); i++; continue }
    if (w == "if") { opens("if", 1); i++; continue }
    if (w == "fi") { popto("if"); i++; continue }
    if (w == "case") { opens("case", 1); return }
    if (w == "esac") { popto("case"); i++; continue }
    if (w == "{") {
      if (pending != "") { opens("func", 1); N[depth] = pending; open[pending]++; at[pending] = depth; pending = "" }
      else opens("brace", i == 1 && chain != "")
      chain = ""; i++; continue
    }
    if (w == "}") { popto("brace", "func"); i++; continue }
    if (w ~ /^(do|then|else|elif|!)$/) { i++; continue }
    if (t[i + 1] == "__defines__") { pending = w; i += 2; continue }
    if (w == "function") { pending = t[i + 1]; i += 2; if (t[i] == "__defines__") i++; continue }
    if (w ~ /^(time|exec|builtin|nohup|sudo|eval|noglob|nocorrect)$/ || w ~ /^[A-Za-z_][A-Za-z0-9_]*=/) { wrapped = 1; i++; continue }
    if (w == "command") { wrapped = 1; bare = 0; i++; continue }
    if (low ~ /^(.*\/)?(env|nice|caffeinate|timeout|gtimeout|stdbuf)$/) { wrapped = 1; i++; while (i <= n && (t[i] ~ /^-/ || t[i] ~ /^[0-9.]+[smhd]?$/ || t[i] ~ /^[A-Za-z_][A-Za-z0-9_]*=/)) i++; continue }
    if (low ~ /^(.*\/)?xargs$/) {
      wrapped = 1; xargs = 1; xmany = chain == "|" && many(source); xrep = ""; xused = 0; xcalls = 0; i++
      while (i <= n && t[i] ~ /^-/) {
        if (t[i] ~ /^-[IJ]$/) { xrep = t[i + 1]; i += 2 }
        else if (t[i] ~ /^-[IJ]./) { xrep = substr(t[i], 3); i++ }
        else if (t[i] ~ /^(-i|--replace)/) { xrep = t[i] ~ /=./ ? substr(t[i], index(t[i], "=") + 1) : t[i] ~ /^-i./ ? substr(t[i], 3) : "{}"; i++ }
        else i += (t[i] ~ /^-[nPLdsEaRS]$/) ? 2 : 1
      }
      if (xrep != "") for (k = i; k <= n; k++) if (index(t[k], xrep)) xused = 1
      continue
    }
    if (low ~ /^(.*\/)?(ba|z|da|k)?sh$/) {
      found = 0; i++
      while (i <= n && t[i] ~ /^[-+]/) { if (t[i] ~ /^[-+][oO]$/) i++; else if (t[i] ~ /^-[A-Za-z]*c[A-Za-z]*$/) found = 1; i++ }
      if (!found) return
      wrapped = 1; continue
    }
    if (low ~ /^(.*\/)?ssh$/) { i++; while (i <= n && t[i] ~ /^-/) i += (t[i] ~ /^-[oipFlJbcDEeILmOQRSWw]$/) ? 2 : 1; i++; continue }
    break
  }
  if (i > n) return
  w = t[i]; low = tolower(w); sub(/^.*\//, "", low); source = low
  if (bare && open[w]) R[at[w]] = 1
  if (calls[w] && depth) G[depth] = 1
  if (low == "sleep") {
    if (depth) { S[depth] = 1; if (!wrapped && chain == "" && after != "&" && after != "|" && plain(i)) W[depth] += seconds(t[i + 1]) }
    return
  }
  if (low == "watch") {
    for (k = i + 1; k <= n && !github(t[k]) && tolower(t[k]) !~ /api\.github\.com/; k++) ;
    if (k <= n) { if (depth) G[depth] = 1; if (every(i + 1, k - 1) < 120) note("watch re-runs a GitHub call faster than every 2 minutes") }
    return
  }
  if (github(w)) {
    j = i + 1
    while (j <= n && t[j] ~ /^-/) j += (t[j] ~ /^(-R|--repo)$/) ? 2 : 1
    noun = t[j]; verb = t[j + 1]
    if (noun ~ /^(auth|config|help|version|alias|extension|completion)$/ || noun == "") return
    if (noun == "api") for (k = j + 1; k <= n; k++) if (t[k] ~ /^\/?rate_limit$/) return
    if (depth) G[depth] = 1
    if (xargs) xcalls = 1
    if (noun == "run" && verb == "watch" && every(j + 2, n) < 120) note("gh run watch asks GitHub every 3 seconds unless it is given --interval 120 or more")
    if (noun == "pr" && verb == "checks") for (k = j + 2; k <= n; k++) if (t[k] == "--watch") { if (every(j + 2, n) < 120) note("gh pr checks --watch asks GitHub every 10 seconds unless it is given --interval 120 or more"); break }
    return
  }
  if (low == "curl" || low == "wget") for (k = i + 1; k <= n; k++) if (tolower(t[k]) ~ /api\.github\.com/) { if (depth) G[depth] = 1; if (xargs) xcalls = 1; return }
}
function xargs_done() {
  if (xargs && xcalls && (xmany || (xrep != "" && !xused))) note("xargs runs a GitHub call over and over")
  xargs = 0
}
{
  line = $0
  if (index(line, "&")) { gsub(/&>/, ">", line); gsub(/[0-9]*>&[0-9]*-?/, " ", line); gsub(/\|&/, "|", line) }
  if (index(line, "((")) line = arrays(line)
  if (index(line, "(")) {
    gsub(/\([ \t]*\)/, " __defines__ ", line)
    if (index(line, "$(")) gsub(/\$\([ \t]*([^ \t()]*\/)?([sS][eE][qQ]|[jJ][oO][tT]|[yY][eE][sS])([ \t][^()]*)?\)/, " __many__ ", line)
  }
  if (index(line, "`")) gsub(/`[ \t]*([^ \t`]*\/)?([sS][eE][qQ]|[jJ][oO][tT]|[yY][eE][sS])([ \t][^`]*)?`/, " __many__ ", line)
  if (index(line, "..")) gsub(/\{[^{} \t]*\.\.[^{} \t]*\}/, " __many__ ", line)
  if (line ~ /[;&|()`]/) gsub(/&&|\|\||[;&|()`]/, "\n&", line)
  m = split(line, segments, "\n")
  carry = ""
  for (s = 1; s <= m; s++) {
    x = segments[s]; sep = ""
    if (s > 1) { sep = substr(x, 1, 2); if (sep != "&&" && sep != "||") sep = substr(x, 1, 1); x = substr(x, length(sep) + 1) }
    after = s < m ? substr(segments[s + 1], 1, 2) : ""
    after = after ~ /^&($|[^&])/ ? "&" : after ~ /^\|($|[^|])/ ? "|" : ""
    tick++
    if (xargs && xrep != "" && index(x, xrep)) xused = 1
    n = split(x, t)
    t[n + 1] = ""; t[n + 2] = ""; t[n + 3] = ""
    if (index(x, "$")) for (k = 1; k <= n; k++) if (index(t[k], "$")) uses(t[k])
    chain = sep == "&&" || sep == "||" || sep == "|" ? sep : ""
    if (sep == "(") { opens("sub", carry != "" || last ~ /[$<>]$/); chain = "" }
    else if (sep == ")") popto("sub")
    else if (sep == "`") { if (NK["tick"]) popto("tick"); else opens("tick", 1) }
    if (!n) { if (chain != "") carry = chain; continue }
    carry = ""
    fw = tolower(t[1])
    if (fw in hot || index(fw, "/") || index(fw, "=") || t[2] == "__defines__" || t[1] in calls || t[1] in open) reads(1)
    last = t[n]
  }
  xargs_done()
}
END {
  xargs_done()
  while (depth) shuts()
  if (said != "") print said
}
')
[ -n "$poll" ] && {
  /usr/bin/jq -cn --arg reason "This polls GitHub faster than once every 2 minutes ($poll), and every agent shares one GitHub token and its 5,000 requests an hour. One read on its own goes through: gh pr view, gh pr checks, gh run list or gh run view. To wait, run one command in the background: gh pr checks <N> --watch --interval 120 for a pull request's checks, or gh run watch <id> --interval 120 --exit-status for one run. A loop of your own sleeps 120 or more between its calls." '{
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
  L[n + 1] = n + 1; L[n + 2] = n + 2
  for (k = n; k >= 1; k--) L[k] = t[k] ~ /^-/ ? L[k + (t[k] ~ /^(-R|--repo)$/ ? 2 : 1)] : k
  for (i = 1; i <= n; i++) {
    if (t[i] != "gh" && t[i] !~ /\/gh$/) continue
    j = L[i + 1]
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
