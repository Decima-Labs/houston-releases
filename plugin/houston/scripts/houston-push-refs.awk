function flush() { if (have) toks[++n] = tok; tok = ""; have = 0 }
function lead(i,   k, wrapped) {
  for (k = 1; k < i; k++) {
    if (toks[k] ~ /^[A-Za-z_][A-Za-z0-9_]*=/) continue
    if (toks[k] ~ /^(.*\/)?(env|timeout|gtimeout|nice|nohup|sudo|caffeinate|stdbuf)$/) { wrapped = 1; continue }
    if (!wrapped || toks[k] !~ /^(-.*|[0-9.]+[smhd]?)$/) return 0
  }
  return 1
}
function under(from, to,   i, k, p, kept, path, name) {
  if (match(to, /^\$\{?[A-Za-z_][A-Za-z0-9_]*\}?/) && (length(to) == RLENGTH || substr(to, RLENGTH + 1, 1) == "/")) {
    name = path = substr(to, 1, RLENGTH); gsub(/[${}]/, "", name)
    if (name in vars) to = vars[name] substr(to, length(path) + 1)
    path = ""
  }
  if (to ~ /^(~|\$HOME|\$\{HOME\})(\/|$)/) to = ENVIRON["HOME"] substr(to, index(to "/", "/"))
  if (to ~ /[$`*?[]|^-/) return from
  if (to !~ /^\//) { if (from !~ /^\//) return to; to = from "/" to }
  k = split(to, p, "/"); kept = 0
  for (i = 1; i <= k; i++) {
    if (p[i] == "..") { if (kept) kept-- } else if (p[i] != "" && p[i] != ".") p[++kept] = p[i]
  }
  for (i = 1; i <= kept; i++) path = path "/" p[i]
  return path == "" ? "/" : path
}
function holds(file,   line, got) { got = (getline line < file) > 0; close(file); return got }
function there(path) { gsub(/\047/, "\047\\\047\047", path); return system("[ -e \047" path "\047 ]") == 0 }
function top(folder,   p) {
  if (folder in tops) return tops[folder]
  for (p = folder; p != "" && !(p in made) && !holds(p "/.git/HEAD") && !holds(p "/.git"); ) if (!sub(/\/[^\/]*$/, "", p)) p = ""
  return tops[folder] = p == "" ? folder : p
}
function state(root) { return (item, root) in branch ? branch[item, root] : "-" }
function now(folder, bare,   said) {
  said = state(top(folder))
  if (sub(/:main$/, "", said) && bare) return upstream ? "=main" : said ":main"
  return said
}
function on(root, said) {
  if (!(root in known)) { known[root] = 1; roots[++rooted] = root }
  before[item, root] = state(root); branch[item, root] = said
}
function named(name) { return (name ~ /^(main|master)$/ ? "=" : "+") name }
function copy(from, to,   k) {
  for (k = 1; k <= rooted; k++) {
    if ((from, roots[k]) in branch) branch[to, roots[k]] = branch[from, roots[k]]
    if ((from, roots[k]) in before) before[to, roots[k]] = before[from, roots[k]]
  }
}
function moves(   i, name, spare) {
  for (i = 1; i <= n && toks[i] ~ /^([A-Za-z_][A-Za-z0-9_]*=.*|export|local|if|then|else|elif|do|while|until|!|\{|time|command|builtin|exec)$/; i++)
    if (toks[i] ~ /=/) { name = substr(toks[i], 1, index(toks[i], "=") - 1); spare = substr(toks[i], index(toks[i], "=") + 1); if (spare ~ /[$`]/) delete vars[name]; else vars[name] = spare }
  if (i > n) return
  if (toks[i] == "popd") { if (deep) { old = dir; dir = stack[deep--] } return }
  if (toks[i] !~ /^(cd|pushd)$/) return
  name = toks[i]
  for (i++; i <= n && toks[i] ~ /^-[A-Za-z-]/; i++) ;
  spare = dir
  if (name == "pushd" && i > n) { if (deep) { dir = stack[deep]; stack[deep] = spare } }
  else {
    dir = i <= n && toks[i] == "-" ? old : under(dir, i <= n ? toks[i] : "~")
    if (name == "pushd") stack[++deep] = spare
  }
  old = spare
}
function turns(j, folder,   does, root, k, a, new, plain, first, second, said, kind) {
  does = toks[j]; root = top(folder)
  if (does == "config" && toks[j + 1] == "push.default" && toks[j + 2] ~ /^(upstream|tracking)$/) upstream = 1
  if (does !~ /^(checkout|switch|branch|worktree|clone)$/) return
  if (does == "worktree" && toks[++j] != "add") return
  for (k = j + 1; k <= n; k++) {
    a = toks[k]
    if (does ~ /^(checkout|switch)$/ && a ~ /^(-[a-z]*[bBcC]|--orphan|--create|--force-create)$/ || does == "worktree" && a ~ /^(-[a-zA-Z]*[bB]|--orphan)$/ || does == "clone" && a ~ /^(-b|--branch)$/) new = toks[++k]
    else if (does == "worktree" && a == "--reason" || does == "clone" && a ~ /^(-[ocju]|--(origin|config|jobs|upload-pack|depth|reference|reference-if-able|separate-git-dir|template|filter|shallow-since|shallow-exclude|server-option|bundle-uri))$/) k++
    else if (does == "branch" && a ~ /^(-[mM]|--move)$/) kind = "move"
    else if (does == "worktree" && a ~ /^(-d|--detach)$/) kind = "loose"
    else if (a == "--no-track") kind = "untracked"
    else if (a == "--") plain += does == "clone" ? 0 : 9
    else if (a !~ /^-./) { if (++plain == 1) first = a; else if (plain == 2) second = a }
  }
  if (does == "branch") {
    if (kind != "move" || first == "") return
    if (second == "") on(root, named(first))
    else if (first ~ /^(main|master)$/ || second ~ /^(main|master)$/ || substr(state(root), 2) == first) on(root, named(second))
  } else if (does == "worktree") {
    if (first == "") return
    root = under(folder, first); made[root] = 1; split("", tops)
    said = new != "" ? named(new) : kind == "loose" ? "-" : second != "" ? named(second) : named(substr(root, match(root, /[^\/]*$/)))
    if (new == "") sub(/^\+/, "~", said)
    on(root, said)
  } else if (does == "clone") {
    if (first == "") return
    if (second == "") { second = first; sub(/\/+$/, "", second); sub(/\.git$/, "", second); sub(/^.*[\/:]/, "", second) }
    root = under(folder, second); made[root] = 1; split("", tops)
    said = new == "" ? "%" : named(new); sub(/^\+/, "~", said)
    on(root, said)
  } else if (new != "") {
    said = named(new)
    if (said ~ /^\+/ && kind != "untracked" && first ~ /^[^\/]+\/(main|master)$/) said = said ":main"
    on(root, said)
  } else if (plain == 1) {
    if (first == "-") on(root, (item, root) in before ? before[item, root] : "^")
    else if (first ~ /^(main|master)$/) on(root, named(first))
    else if (first !~ /\./ && !there(under(folder, first))) on(root, "-")
  }
}
function segment(   i, j, k, a, gits, typed, folder, cfg, pos, refs, ref, var, dst, src, remote, del, many) {
  flush()
  for (i = 1; i <= n; i++) {
    if (toks[i] ~ /^[0-9]*(>>?|<|>&|<&|&>>?|>\|)$/) { i++; continue }
    if (toks[i] !~ /^([0-9]*[<>]|&>)/) toks[++k] = toks[i]
  }
  n = k + 0; toks[n + 1] = toks[n + 2] = toks[n + 3] = ""
  if (track) moves()
  for (i = 1; i <= n; i++) {
    if (toks[i] ~ /(^|\/)(xargs|parallel)$/) many = 1
    if (toks[i] != "git" && toks[i] !~ /\/git$/) continue
    typed = ""; folder = dir; cfg = 0; j = i + 1
    while (j <= n && toks[j] ~ /^-/) {
      if (toks[j] == "-C") { typed = toks[j + 1]; if (track) folder = under(folder, typed); j += 2 }
      else if (toks[j] ~ /^(-c|--config-env)$/) { cfg = 1; j += 2 }
      else if (toks[j] ~ /^(-c.|--config-env=)/) { cfg = 1; j++ }
      else if (toks[j] ~ /^(--git-dir|--work-tree)$/) { cfg = 1; j += 2 }
      else if (toks[j] ~ /^(--git-dir|--work-tree)=/) { cfg = 1; j++ }
      else if (toks[j] ~ /^(--namespace|--exec-path)$/) j += 2
      else j++
    }
    if (track && !gits++ && toks[1] !~ /^(echo|printf)$/ && (open[item] || lead(i))) turns(j, folder)
    if (toks[j] != "push") continue
    read = 1
    if (!open[item] && !inside && !lead(i)) continue
    for (k = 1; k < i; k++) if (toks[k] ~ /^GIT_[A-Za-z0-9_]*=/) cfg = 1
    if (cfg) { print ":unread\t-\t-\t"; continue }
    if (typed ~ /[$`]/) { print ":var\t-\t-\t"; continue }
    pos = 0; refs = 0; ref = ""; var = 0; remote = "-"; del = 0
    for (k = j + 1; k <= n; k++) {
      a = toks[k]
      if (a == "--all" || a == "--mirror" || a == "--branches") { refs += 2; continue }
      if (a ~ /^--repo(=|$)/) { cfg = 1; continue }
      if (a == "--delete" || a ~ /^-[A-Za-z]*d[A-Za-z]*$/) { del = 1; continue }
      if (a ~ /^(--repo|-o|--push-option|--receive-pack|--exec|--recurse-submodules)$/) { k++; continue }
      if (a ~ /^-/) continue
      if (++pos == 1) { remote = a; if (a ~ /[$`]/) var = 1; continue }
      refs++
      sub(/^\+/, "", a)
      if (a ~ /[$`]/) var = 1
      ref = a
    }
    if (cfg) { print ":unread\t-\t-\t"; continue }
    if (var) { print ":var\t-\t-\t" typed; continue }
    if (refs > 1) { print ":all\t-\t-\t" typed; continue }
    if (refs == 0 && track && many) { print ":unread\t-\t-\t"; continue }
    if (refs == 0) { print ":current\tHEAD\t" (track ? now(folder, 1) "\t" folder : remote "\t" typed); continue }
    dst = index(ref, ":") ? substr(ref, index(ref, ":") + 1) : ref
    if (dst == "" || ref ~ /[*{}]/) { print ":all\t-\t-\t" typed; continue }
    src = index(ref, ":") ? substr(ref, 1, index(ref, ":") - 1) : ref
    if (src == "" || del) src = "-"
    sub(/^refs\/heads\//, "", dst)
    if (dst == "HEAD" || dst == "@") {
      if (track) { print ":current\tHEAD\t" now(folder) "\t" folder; continue }
      dst = ":current"
    } else if (dst == "main" || dst == "master") dst = ":main"
    print dst "\t" src "\t" remote "\t" typed
  }
  n = 0
}
function shell(   k) { for (k = 1; k <= n; k++) if (toks[k] ~ /^(.*\/)?(ba|z|da|k)?sh$/) return 1; return 0 }
function script(   k) {
  if (have && tok != "$") return 0
  if (toks[n] ~ /^-[a-z]*c$/ && shell()) return 1
  for (k = 1; k <= n; k++) if (toks[k] == "eval") return 1
  return 0
}
function body(text, fed,   kept, was, level, nested) {
  if (text !~ /git/ || text !~ /push/ && !fed) return
  kept = item; was = dir; level = deep; nested = inside
  if (!fed) { item = ++items; open[item] = open[kept]; copy(kept, item) }
  parse(text)
  item = kept; dir = was; deep = level; inside = nested
}
function parse(text,   c, ch, q, inner, runs, held, HD, HO, HS, HI, w, ends, fed, docs, k, rest) {
  n = 0; tok = ""; have = 0; q = ""; held = 0; docs = 0; inside = 0
  for (c = 1; c <= length(text); c++) {
    ch = substr(text, c, 1)
    if (q != "") {
      if (ch == q) {
        q = ""
        if (inner ~ /git/ && inner ~ /push/ && queued < 20) { queue[++queued] = inner; own[queued] = ++items; open[items] = runs; at[queued] = dir; copy(item, items) }
        continue
      }
      if (q == "\"" && ch == "\\") { c++; ch = substr(text, c, 1) }
      tok = tok ch; inner = inner ch; have = 1
      continue
    }
    if (ch == "\047" || ch == "\"") { runs = script(); q = ch; inner = ""; have = 1; continue }
    if (ch == "\\") { c++; tok = tok substr(text, c, 1); have = 1; continue }
    if (ch ~ /[ \t]/) { flush(); continue }
    if (ch == "#" && !have && (c == 1 || substr(text, c - 1, 1) ~ /[ \t\n;&|]/)) {
      rest = substr(text, c); k = index(rest, "\n"); if (k) rest = substr(rest, 1, k - 1)
      if (rest ~ /git/ && rest ~ /push/) read = 1
      c += length(rest) - 1
      continue
    }
    if (ch == "`") { tok = tok ch; have = 1; segment(); continue }
    if (ch == "&" && (tok ~ /[<>]$/ || substr(text, c + 1, 1) == ">")) { if (tok !~ /[<>]$/) flush(); tok = tok ch; have = 1; continue }
    if (ch ~ /[<>]/ && have && tok !~ /^([0-9]*[<>]*|&>?)$/) flush()
    if (ch == "<" && tok !~ /<$/ && match(substr(text, c, 200), /^<<-?[ \t]*[^ \t\n;&|()<>]+/)) {
      w = substr(text, c + 2, RLENGTH - 2); c += RLENGTH - 1
      ends[++docs] = w ~ /^-/ ? "\n\t*" : "\n"; sub(/^-?[ \t]*/, "", w); gsub(/[\047"\\]/, "", w); gsub(/[^A-Za-z0-9_ -]/, "\\\\&", w)
      ends[docs] = ends[docs] w "\n"; fed[docs] = shell()
      flush()
      continue
    }
    if (ch == "(") { held++; HD[held] = dir; HO[held] = old; HS[held] = deep; HI[held] = inside; k = tok ~ /\$$/; segment(); inside += k; continue }
    if (ch == ")") { segment(); if (held) { dir = HD[held]; old = HO[held]; deep = HS[held]; inside = HI[held]; held-- } continue }
    if (ch ~ /[;|&\n]/) {
      segment()
      if (ch != "\n") continue
      for (k = 1; k <= docs; k++) {
        rest = substr(text, c) "\n"
        if (match(rest, ends[k])) { c += RSTART + RLENGTH - 2; body(substr(rest, 2, RSTART - 1), fed[k]) }
        else if (!open[item]) { c = length(text); body(rest, 0) }
      }
      docs = 0
      continue
    }
    tok = tok ch; have = 1
  }
  segment()
}
{ text = text (NR > 1 ? "\n" : "") $0 }
END {
  queue[queued = 1] = text; own[1] = items = 1; open[1] = 1; at[1] = ENVIRON["from"]
  for (turn = 1; turn <= queued; turn++) { item = own[turn]; dir = old = at[turn]; deep = 0; parse(queue[turn]) }
  if (!read) print ":unread\t-\t-\t"
}
