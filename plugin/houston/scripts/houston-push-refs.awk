function flush() { if (have) toks[++n] = tok; tok = ""; have = 0 }
function lead(i,   k) {
  for (k = 1; k < i; k++) if (toks[k] !~ /^[A-Za-z_][A-Za-z0-9_]*=/) return 0
  return 1
}
function segment(   i, j, k, a, dir, cfg, pos, refs, ref, var, dst, src, remote, del) {
  flush()
  for (i = 1; i <= n; i++) {
    if (toks[i] != "git" && toks[i] !~ /\/git$/) continue
    dir = ""; cfg = 0; j = i + 1
    while (j <= n && toks[j] ~ /^-/) {
      if (toks[j] == "-C") { dir = toks[j + 1]; j += 2 }
      else if (toks[j] ~ /^(-c|--config-env)$/) { cfg = 1; j += 2 }
      else if (toks[j] ~ /^(-c.|--config-env=)/) { cfg = 1; j++ }
      else if (toks[j] ~ /^(--git-dir|--work-tree)$/) { cfg = 1; j += 2 }
      else if (toks[j] ~ /^(--git-dir|--work-tree)=/) { cfg = 1; j++ }
      else if (toks[j] ~ /^(--namespace|--exec-path)$/) j += 2
      else j++
    }
    if (toks[j] != "push") continue
    read = 1
    if (at > 1 && !lead(i)) continue
    for (k = 1; k < i; k++) if (toks[k] ~ /^GIT_[A-Za-z0-9_]*=/) cfg = 1
    if (cfg) { print ":unread\t-\t-\t"; continue }
    if (dir ~ /[$`]/) { print ":var\t-\t-\t"; continue }
    pos = 0; refs = 0; ref = ""; var = 0; remote = "-"; del = 0
    for (k = j + 1; k <= n; k++) {
      a = toks[k]
      if (a ~ /^[0-9]*(>>?|<|>&|<&|&>>?|>\|)$/) { k++; continue }
      if (a ~ /^([0-9]*[<>]|&>)/) continue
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
    if (var) { print ":var\t-\t-\t" dir; continue }
    if (refs > 1) { print ":all\t-\t-\t" dir; continue }
    if (refs == 0) { print ":current\tHEAD\t" remote "\t" dir; continue }
    dst = index(ref, ":") ? substr(ref, index(ref, ":") + 1) : ref
    if (dst == "" || ref ~ /[*{}]/) { print ":all\t-\t-\t" dir; continue }
    src = index(ref, ":") ? substr(ref, 1, index(ref, ":") - 1) : ref
    if (src == "" || del) src = "-"
    sub(/^refs\/heads\//, "", dst)
    if (dst == "HEAD" || dst == "@") dst = ":current"
    else if (dst == "main" || dst == "master") dst = ":main"
    print dst "\t" src "\t" remote "\t" dir
  }
  n = 0
}
function parse(text,   c, ch, q, inner) {
  n = 0; tok = ""; have = 0; q = ""
  for (c = 1; c <= length(text); c++) {
    ch = substr(text, c, 1)
    if (q != "") {
      if (ch == q) {
        q = ""
        if (inner ~ /git/ && inner ~ /push/ && queued < 20) queue[++queued] = inner
        continue
      }
      if (q == "\"" && ch == "\\") { c++; ch = substr(text, c, 1) }
      tok = tok ch; inner = inner ch; have = 1
      continue
    }
    if (ch == "\047" || ch == "\"") { q = ch; inner = ""; have = 1; continue }
    if (ch == "\\") { c++; tok = tok substr(text, c, 1); have = 1; continue }
    if (ch ~ /[ \t]/) { flush(); continue }
    if (ch == "`") { tok = tok ch; have = 1; segment(); continue }
    if (ch == "&" && (tok ~ /[<>]$/ || substr(text, c + 1, 1) == ">")) { tok = tok ch; have = 1; continue }
    if (ch ~ /[;|&()\n]/) { segment(); continue }
    tok = tok ch; have = 1
  }
  segment()
}
{ text = text (NR > 1 ? "\n" : "") $0 }
END {
  queue[queued = 1] = text
  for (at = 1; at <= queued; at++) parse(queue[at])
  if (!read) print ":unread\t-\t-\t"
}
