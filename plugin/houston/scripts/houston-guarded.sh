#!/bin/sh
exec 2>/dev/null
unset PERL5OPT PERL5LIB PERLLIB PERL5DB PERL_UNICODE
support="$HOME/Library/Application Support/Houston"
[ ! -e "$support/guard-every-repository" ] || exit 0
seen="$support/guarded-repository-seen"
remember() { [ -e "$seen" ] || { /bin/mkdir -p "$support" && : > "$seen"; }; }
cached=plugins/cache/houston/houston
for older in "${0%/*}"/../../0.[0-8].* "$HOME/.claude/$cached"/0.[0-8].* "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/$cached"/0.[0-8].*; do
  [ -e "$older/scripts/houston-push-guard.sh" ] || continue
  /bin/mkdir -p "$support" && : > "$support/guard-every-repository"
  exit 0
done
if [ $# -eq 0 ]; then
  at=${CLAUDE_PROJECT_DIR:-$PWD}
  case "$at" in (/*) ;; (*) exit 0 ;; esac
  while [ -n "$at" ]; do
    [ ! -e "$at/.houston/ship.json" ] || { remember; break; }
    at=${at%/*}
  done
  exit 0
fi
strict=
[ ! -e "$seen" ] || strict=1
/usr/bin/perl -e '
use strict;
$SIG{ALRM} = "DEFAULT";
my $ends = time + ($ARGV[2] || 3);
alarm($ends - time);
my $cwd = shift // "";
my $strict = shift;
my $unsure = 0;
my $whole = do { local $/; <STDIN> } // "";
$whole =~ tr/\x00-\x08/\x01/;
my $home = $ENV{HOME} // "";
my $unknown = "\x01";
my $matters = qr/push|\bgh\b|api\.github/;
my $moves = qr/^(?:cd|chdir|pushd|popd)\z/;
my $shells = qr/^(?:ba|z|da|k|mk)?sh\z/;
my $languages = qr/^(?:python|pypy|node|deno|bun|ruby|perl|php|osascript|swift)[\d.]*\z/;
my $plainly = qr/^(?:command|builtin|exec|noglob|nocorrect)\z/;
my $wrappers = qr/^(?:env|sudo|doas|nice|nohup|g?timeout|stdbuf|caffeinate|arch|setsid|xargs)\z/;
my $sets = qr/^(?:read|getopts|vared|unset|let)\z/;
my $declares = qr/^(?:export|declare|typeset|local|readonly|integer|float)\z/;
my $writers = qr/^(?:echo|print|printf|cat|tee|sed|awk)\z/;
my $talkers = qr/^(?:glab|g?sed|[gmn]?awk|[efz]?grep|rg|ag|ack|cat|tee|head|tail|less|more|sort|wc|jq|yq|say|open|man|pbcopy|touch|brew|test|true|false)\z/;
my $elsewhere = qr/^(?:submodule|rebase|bisect|filter-branch|for-each-repo)\z/;
my $tools = qr/^(?:npm|npx|pnpm|pnpx|yarn|bunx?|corepack|cargo|rustc|rustup|go|gofmt|pytest|tox|ruff|black|mypy|uvx?|poetry|pipenv|pipx?|pip3|terraform|tofu|ansible(?:-playbook)?|docker|docker-compose|podman|kubectl|helm|java|javac|kotlinc?|gradle|mvn|flutter|dart|composer|rails|rake|bundle|rspec|swiftlint|swiftformat|xcbeautify|xcpretty|xcodegen|tuist|fastlane|pod|cmake|ninja|bazel|just|turbo|nx|vite|vitest|jest|tsc|tsx|eslint|prettier|biome|playwright|vercel|netlify|wrangler|supabase|flyctl|railway|heroku|firebase|aws|gcloud|az|claude|codex|pre-commit|husky|lefthook|direnv|brew)\z/;
my $fills = qr/\b(?:clone|pull|fetch|subtree|degit|tar|bsdtar|unzip|7z|cp|mv|ln|rsync|ditto)\b/;
my $managers = qr/^(?:nvm|rvm|sdk|conda|mamba|deactivate)\z/;
my %builtin = map { $_ => 1 } qw(: [ alias autoload bg bind bindkey break builtin caller command compdef complete continue declare dirs disown echo emulate enable eval exec exit export false fc fg float for function getopts hash help history integer jobs kill let local logout noglob nocorrect print printf pwd read readonlyrehash repeat return select set setopt shift shopt source suspend test times trap true type typeset ulimit umask unalias unfunction unhash unset unsetopt vared wait whence where which zmodload zstyle . cd chdir pushd popd case nvm rvm sdk conda mamba deactivate);
our ($text, $after, $depth, $away, $lost, $pushed, $sourced, @bases, %inside) = ("", 0, 0, 0, 0, 0, 0);
our ($within, $moved, $strayed, @calls) = (0, 0, 0);
my (%root, %repositories, %value, %made, %known, %defined, %owed, %written, %asked, %looked, @texts, @path, $reached);

sub shown { my ($said) = @_; $said =~ tr/\x02-\x08/*?[]{} /; return $said }
sub place { join " ", (stat shift)[0, 1] }
sub literal { my ($said) = @_; $said =~ s/([\\*?\[\]{}~ ])/\\$1/g; return $said }
sub last_part { $_[0] =~ m{([^/]*)\z} ? $1 : "" }
sub tidy {
  my @kept;
  for (split m{/+}, shift) {
    if ($_ eq "..") { pop @kept } elsif (length && $_ ne ".") { push @kept, $_ }
  }
  return "/" . join "/", @kept;
}
sub look {
  my ($folder) = @_;
  return unless length $folder && -e $folder;
  $folder =~ s{[^/]+\z}{} unless -d _;
  my $place = place($folder);
  return $folder if exists $root{$place};
  $root{$place} = undef;
  for (my ($up, $steps) = ($folder, 0); $steps < 64; $up .= "/..", $steps++) {
    exit 0 if -e "$up/.houston/ship.json";
    $root{$place} //= $up if -e "$up/.git" || -e "$up/HEAD" && (-d "$up/objects" || -e "$up/commondir");
    last if place($up) eq place("$up/..");
  }
  $repositories{place($root{$place})} = $root{$place} if defined $root{$place};
  return $folder;
}
sub enter {
  my ($path) = @_;
  my $found = 0;
  for my $folder (tidy($path), $path) {
    next unless -d $folder && -x _;
    $found = 1;
    next if $inside{$folder}++;
    look($folder);
    push @bases, $folder;
    my $root = $root{place($folder)};
    enter($root) if defined $root;
  }
  return $found;
}
sub fresh {
  my $path = tidy(shift);
  return 0 unless $made{$path} && $whole !~ $fills;
  push @bases, $path unless $inside{$path}++;
  return 1;
}
sub paths {
  my ($value) = @_;
  return if $value =~ /\x01/;
  if ($value !~ /[\x02-\x07]/) {
    $value = shown($value);
    return $value =~ m{^/} ? $value : map { "$_/$value" } @bases;
  }
  require File::Glob;
  my $pattern = shown(literal($value));
  return map { File::Glob::bsd_glob($_ . $pattern) } $value =~ m{^/} ? "" : map { literal("$_/") } @bases;
}
sub go {
  my ($said, $file) = @_;
  return if $away;
  return $lost = 1 unless $said && @$said;
  $moved = 2 unless $file;
  for my $value (@$said) {
    my $found = 0;
    $strayed = 1 unless $value =~ m{^(?:/|\.\z)};
    for my $path (paths($value)) { $found = 1 if enter($path) || $file && look($path) || fresh($path) }
    $lost = 1 unless $found;
  }
}
sub makes {
  for my $path (map { paths($_) } map { @$_ } @_) {
    for ($path = tidy($path); length $path && !-e $path; $path =~ s{/[^/]*\z}{}) { $made{$path} = 1 }
  }
}
sub mention {
  my ($value) = @_;
  return if length $value > 1024 || $value =~ /[\x01-\x07]/ || $looked{"$#bases $bases[-1] $value"}++;
  for my $path ($value, $value =~ /^-\w(.+)/s, $value =~ /=(.+)/s, $value =~ m{^file://(?:localhost)?(/.*)}s) {
    look($_) for $path =~ m{^/} ? $path : map { "$_/$path" } @bases;
  }
}
sub known {
  my ($name) = @_;
  return 1 if $builtin{$name} || $defined{$name} || $name =~ $tools || $name =~ $languages;
  require File::Glob;
  @path = (grep({ m{^/} } split /:/, $ENV{PATH} // ""), File::Glob::bsd_glob("{/usr,,/opt/homebrew,/usr/local,/opt/*}/{bin,sbin}")) unless @path;
  my ($own, $said) = (literal($home), literal($name));
  return $known{$name} //= grep({ -f "$_/$name" && -x _ } @path) || grep { -f && -x _ } File::Glob::bsd_glob("$own/{bin,go/bin,Library/pnpm,.*/bin,.*/shims,.local/share/*/bin,.local/share/*/shims,.nvm/versions/node/*/bin}/$said");
}
sub unsure { exit 11 if $strict; $unsure = 1 }
sub reached { unsure() if $away || $lost; $reached = 1; $owed{$_} = 1 for @calls }
sub called {
  my ($name, $seen) = @_;
  return if $seen->{$name}++;
  my $body = $defined{$name};
  if (!$body) { $lost = 1 unless known($name); return }
  $lost = 1 if $body->{lost} || $body->{strayed} && $body->{from} != @bases;
  $moved = 1 if $body->{moved};
  enter($_) for @{$body->{bases}};
  called($_, $seen) for @{$body->{calls}};
}
sub repository {
  my ($said) = @_;
  $said =~ s{^\w[\w+.-]*://}{};
  $said =~ s{^[^/@]*@}{};
  $said =~ s{^([^/:]+):(?:\d+/)?}{$1/};
  $said =~ s{(?:\.git)?/*\z}{};
  my ($host, $name) = $said =~ m{^/*(?:([\w.-]+)/+)?([\w.-]+/+[\w.-]+)\z};
  return $lost = 1 unless defined $name;
  $host = "" unless defined $host && $host =~ /\./;
  $host = "github.com" if $host =~ /^(?:www|ssh)\.github\.com\z/i;
  $name =~ s{/+}{/};
  $asked{"$name $host"} = 1;
}
sub assign {
  my ($said) = @_;
  my ($name, $more) = $said->[0] =~ /^(\w+)(\+?)=/ or return;
  my @values = map { my $value = $_; $value =~ s/^\w+\+?=//; $value } @$said;
  @values = ($unknown) if $more;
  $value{$name} = [@{$value{$name} // []}, @values];
  $value{$name} = [$unknown] if @{$value{$name}} > 256;
  $lost = 1 if $name =~ /^cdpath\z/i;
  go([@values], 1) if $name =~ /^GIT_(?:DIR|COMMON_DIR|WORK_TREE)\z/ && length $values[0];
}
sub follow {
  my ($said, $far) = @_;
  return $lost = 1 if $depth > 24;
  local ($text, $after, $depth) = (shown($said), 0, $depth + 1);
  local $away = 1 if $far;
  parse("");
  $moved &&= 1;
}
sub apart {
  my ($does) = @_;
  local @bases = @bases;
  local %inside = %inside;
  local @calls = @calls;
  local ($lost, $moved, $strayed, $pushed) = ($lost, 0, 0, 0);
  return $does->();
}
sub child { my @said = @_; apart(sub { follow(@said) }) }
sub inner { my @said = @_; return apart(sub { return parse(@said) }) }
sub outcome {
  my ($said) = @_;
  return $said =~ /^\s*(?:pwd(?:\s+-[LP])?|git\s+rev-parse\s+--show-toplevel(?:\s+2>\s*\/dev\/null)?(?:\s*\|\|\s*pwd)?)\s*\z/ ? "."
    : $said =~ /^\s*(?:\S*\/)?(?:ssh-agent(?:\s+-\w)*|\w[\w-]*\s+(?:env|shellenv|export|init|hook|activate)\b[^;&|\n]*)\s*\z/ ? ":"
    : $unknown;
}
sub ticked {
  $text =~ /\G`((?:\\.|[^\\`])*)`?/gcs;
  (my $said = $1) =~ s/\\([\\`\$])/$1/g;
  child($said);
  return outcome($said);
}
sub dollar {
  if ($text =~ /\G\$\(\(/gc) {
    $text =~ /\G((?:[^()]++|\((?1)\))*)\)\)/gc;
    return $unknown;
  }
  if ($text =~ /\G\$\(/gc) {
    my $from = pos $text;
    inner(")");
    return outcome(substr $text, $from, (pos($text) // length $text) - $from - 1);
  }
  if ($text =~ /\G\$\{(\w+)(?:\[[@*]\])?\}/gc || $text =~ /\G\$([A-Za-z_]\w*+)(?!:[A-Za-z]|\[)/gc) {
    my $name = $1;
    return ($name eq "PWD" ? "." : (), @{$value{$name} // []}) if $name eq "PWD" || $value{$name};
    return $ENV{$name} // $unknown;
  }
  return $unknown if $text =~ /\G\$(\{(?:[^{}"\x27\\]++|\\.|"(?:\\.|[^"\\])*"|\x27[^\x27]*\x27|(?1))*\})/gcs || $text =~ /\G\$[\w@*#?!\$-]+/gc;
  $text =~ /\G\$/gc;
  return "\$";
}
sub joined {
  my ($so, @more) = @_;
  return [$unknown] if @$so * @more > 4096;
  return [map { my $end = $_; map { $_ . $end } @$so } @more];
}
sub quoted {
  my ($ends) = @_;
  my $so = [""];
  while (1) {
    if ($text =~ /\G([^"\$`\\]+)/gc) { $so = joined($so, $1) }
    elsif ($text =~ /\G"/gc) { return @$so if $ends; $so = joined($so, "\"") }
    elsif ($text =~ /\G\\\n/gc) { next }
    elsif ($text =~ /\G\\([\$`"\\])/gc || $text =~ /\G(\\)/gc) { $so = joined($so, $1) }
    elsif ($text =~ /\G(?=\$)/) { $so = joined($so, dollar()) }
    elsif ($text =~ /\G(?=`)/) { $so = joined($so, ticked()) }
    else { return @$so }
  }
}
sub heredoc {
  my ($word, $plain, $tabs) = @_;
  my $from = $after || index($text, "\n", pos $text) + 1 or return "";
  my $end = length $text;
  for (my $at = $from - 1; ($at = index $text, $word, $at + 1) >= 0;) {
    my $line = rindex($text, "\n", $at) + 1;
    next if $line < $from || substr($text, $line, $at - $line) !~ ($tabs ? qr/^\t*\z/ : qr/^\z/) || substr($text, $at + length $word, 1) !~ /^\n?\z/;
    ($end, $after) = ($line, $at + length($word) + 1);
    last;
  }
  $after = length $text if $end == length $text;
  my $body = substr $text, $from, $end - $from;
  return $body if $plain || $body !~ /[\$`]/;
  local ($text, $after) = ($body, 0);
  return quoted("");
}
sub other {
  my ($heard, @words) = @_;
  for my $at (0 .. $#words) {
    my $said = $words[$at][0];
    if ($said =~ m{(?:^|/)(git|gh)\z}) {
      local $away = 1;
      $1 eq "git" ? git(@words[$at + 1 .. $#words]) : github(@words[$at + 1 .. $#words]);
    }
    for (@{$words[$at]}) { child($_, 1) if /\s/ && $_ =~ $matters }
  }
  for (@$heard) { child($_, 1) if $_ =~ $matters }
}
sub sent {
  my ($said) = @_;
  for my $value (@$said) {
    my $address = shown($value);
    if ($address =~ s{^file://(?:localhost)?(?=/)}{} || $address =~ m{^[./~]} || $address !~ /:/ && $address =~ m{/}) {
      my $found = 0;
      for my $path ($address =~ /\x01/ ? () : $address =~ m{^/} ? $address : map { "$_/$address" } @bases) { $found = 1 if look($path) }
      $lost = 1 unless $found;
    } elsif ($address =~ m{^(?:[\w+.-]+://)?(?:[^/@]*@)?([\w.-]*github[\w.-]*)(?::\d+/|[:/])(.+)}is) {
      my ($host, $name) = ($1, $2);
      repository($host =~ /\./ ? "$host/$name" : $name);
    } elsif ($address =~ /\x01/) {
      $lost = 1;
    }
  }
}
sub git { my @said = @_; return apart(sub { return works(@said) }) }
sub works {
  my @words = @_;
  my @at;
  while (@words && $words[0][0] =~ /^-/) {
    my $option = shift @words;
    if ($option->[0] =~ /^(?:-C|--git-dir|--work-tree)\z/) { push @at, shift(@words) // [$unknown] }
    elsif ($option->[0] =~ /^--(?:git-dir|work-tree)=/) { push @at, [map { /=(.*)/s } @$option] }
    elsif ($option->[0] =~ /^(?:-c|--config-env|--namespace|--exec-path)\z/) {
      my $set = shift @words;
      $lost = 1 if $set && $set->[0] =~ /^(?:alias|push|submodule|remote|url)\./i;
    }
  }
  my $does = @words ? (shift @words)->[0] : "";
  if ($does eq "push" || $does =~ /\x01/) {
    go($_, 1) for @at;
    my $sent = 0;
    while (@words) {
      my $word = shift @words;
      if ($word->[0] =~ /^--recurse-submodules(?:=(.*))?/) { $lost = 1 unless ($1 // "") =~ /^(?:no|check)\z/ }
      elsif ($word->[0] =~ /^--repo(=?)/) { $sent = 1; sent($1 ? [map { /=(.*)/s } @$word] : shift(@words) // [$unknown]) }
      elsif ($word->[0] =~ /^(?:-o|--push-option|--receive-pack|--exec)\z/) { shift @words }
      elsif ($word->[0] !~ /^-/ && !$sent++) { sent($word) }
    }
    reached();
  } elsif ($does =~ $elsewhere) {
    other([], @words);
  } elsif ($does eq "init" || $does eq "worktree") {
    go($_, 1) for @at;
    makes(@words);
  }
  return 0 unless $does eq "clone";
  sent($_) for grep { $_->[0] =~ m{github[\w.-]*(?::\d+/|[:/])}i } @words;
  return filled(@words);
}
sub filled {
  my @named = grep { $_->[0] !~ /^-/ } @_;
  return @named > 1 && grep { -d } map { paths($_) } @{$named[-1]};
}
sub github {
  my @words = @_;
  my ($named, @plain) = (0);
  while (@words) {
    my $word = shift @words;
    my $said = shown($word->[0]);
    my $repo = $said =~ /^(?:-R|--repo)\z/ ? shift(@words) // [$unknown] : $said =~ /^(?:-R=?|--repo=)./ ? [map { /^(?:-R=?|--repo=)(.*)/s } @$word] : undef;
    if ($repo) { $named = 1; repository(shown($_)) for @$repo; next }
    push @plain, $said unless $said =~ /^-/;
    for (map { shown($_) } @$word) {
      my ($name) = m{^(?:https?://[^/]+/+(?:api/v3/+)?)?/*repos/+([^/]+/+[^/?#]+)};
      ($name) = m{^(https?://[^/]+/+[^/]+/+[^/]+)/+(?:pull|issues|actions|commit)/} unless defined $name;
      next if !defined $name || $name =~ m{^[:\{]};
      $named = 1;
      repository($name);
    }
  }
  return 0 if !@plain || $plain[0] =~ /^(?:auth|config|help|version|alias|extension|completion)\z/;
  if (@plain > 1 && "@plain[0, 1]" eq "repo clone") {
    repository($plain[2]) if @plain > 2 && $plain[2] =~ m{^[^\x01]+/[^\x01]+\z};
    return filled(map { [$_] } @plain[2 .. $#plain]);
  }
  my $chosen = $value{GH_REPO} // (length($ENV{GH_REPO} // "") ? [$ENV{GH_REPO}] : []);
  if (!$named) { repository($_) for grep { length } @$chosen }
  reached();
  return 0;
}
sub wrapped {
  my ($tool, $heard, @words) = @_;
  my $each;
  while (@words) {
    my $said = shown($words[0][0]);
    if ($tool ne "xargs" && $said =~ /^(?:-[CD]|--chdir)=?(.*)/s) {
      my $folder = shift @words;
      go(length $1 ? [map { /^(?:-[CD]|--chdir)=?(.*)/s } @$folder] : shift @words);
    } elsif ($tool eq "xargs" && $said =~ /^(?:-[IJi]|--replace=?)(.*)/s) {
      shift @words;
      $each = length $1 ? $1 : $said =~ /^-[IJ]/ && @words ? shown((shift @words)->[0]) : "{}";
    } elsif ($said =~ /^\w+=/) {
      assign(shift @words);
    } elsif ($said =~ /^-/ || $said !~ m{/|\x01} && !known($said)) {
      other([], shift @words);
    } else {
      last;
    }
  }
  if (defined $each) { @words = map { [map { my $said = shown($_); $said =~ s/\Q$each\E/\x01/g; $said } @$_] } @words }
  return @words ? act($heard, @words) : ();
}
sub act {
  my ($heard, @words) = @_;
  while (@words && $words[0][0] =~ /^\w+\+?=/) { assign(shift @words) }
  return unless @words;
  my $first = shift @words;
  my $name = shown($first->[0]);
  my $tool = last_part($name);
  my $folder = !$away && !@words && grep { -d } map { paths($_) } @$first;
  if ($name =~ m{^\S*/}) {
    if ($folder) { go($first); return }
    if ($written{$tool}) { child($_) for @texts }
  } elsif ($name =~ /\s/) {
    follow($_) for @$first;
    return;
  } elsif ($name =~ $moves) {
    return if $away;
    shift @words while @words && $words[0][0] =~ /^-[A-Za-z@]+\z/;
    shift @words if @words && $words[0][0] eq "--";
    if ($name eq "popd") { $lost = 1 if @words || $pushed-- < 1; return }
    return if $name eq "cd" && $moved && !$value{OLDPWD} && @words == 1 && $words[0][0] eq "-";
    $pushed++ if $name eq "pushd";
    if (@words > 1 || @words && $words[0][0] =~ /^[-+]\d*\z/ || !@words && $name eq "pushd") { $lost = 1; return }
    go($words[0] // $value{HOME} // [$home]);
    return;
  } elsif ($name =~ /\x01/ || !known($name)) {
    if ($folder) { go($first); return }
    if ($within && $name !~ /\x01/) { push @calls, $name } elsif (!$away) { $lost = 1 }
  } elsif ($defined{$name}) {
    if ($within) { push @calls, $name } elsif (!$away) { called($name, {}) }
    unsure() if $lost && $reached;
  }
  if ($tool eq "for" || $tool eq "select") {
    my $each = shift @words or return;
    my $values = @words && (shift @words)->[0] eq "in" ? [map { map { split /\x08+/ } @$_ } @words] : [$unknown];
    $value{$each->[0]} = @$values ? $values : [$unknown];
  } elsif ($tool =~ $shells) {
    my $code = 0;
    while (@words && $words[0][0] =~ /^[-+]/) {
      my $option = (shift @words)->[0];
      $code = 1 if $option =~ /^-(?!-)\w*c/;
      shift @words if $option =~ /^[-+]\w*[oO]\z/;
    }
    my $script = @words ? last_part($words[0][0]) : "";
    child($_) for $code && @words ? @{$words[0]} : !@words ? @$heard : $written{$script} ? @texts : ();
  } elsif ($tool eq "eval") {
    my $so = [""];
    $so = joined($so, map { "$_ " } @$_) for @words;
    follow($_) for @$so;
  } elsif ($tool eq "trap") {
    follow($_) for @words ? @{$words[0]} : ();
  } elsif ($tool eq "source" || $tool eq ".") {
    return if $away;
    my ($file) = grep { -f } map { paths($_) } @words ? @{$words[0]} : ();
    if (@words && $written{last_part($words[0][0])}) {
      follow($_) for @texts;
    } elsif (defined $file && -s $file < 262144 && open my $code, "<", $file) {
      my $said = do { local $/; <$code> } // "";
      $said =~ tr/\x00-\x08/\x01/;
      local $sourced = 1;
      follow($said);
    } elsif (!$sourced || defined $file || !@words || $words[0][0] =~ /[\x01-\x07]/) {
      $lost = 1;
    }
  } elsif ($tool =~ $plainly) {
    return if @words && $words[0][0] =~ /^-[vV]\z/;
    while (@words && $words[0][0] =~ /^-/) { my $option = shift @words; shift @words if $option->[0] eq "-a" }
    return @words ? act($heard, @words) : ();
  } elsif ($tool =~ $wrappers) {
    my @said = ($tool, $heard, @words);
    return apart(sub { return wrapped(@said) });
  } elsif ($tool eq "find" || $tool eq "gfind") {
    while (@words) {
      my $option = (shift @words)->[0];
      next unless $option =~ /^-(?:exec|ok)(dir)?\z/;
      local $away = 1 if $1;
      my @run;
      push @run, [map { my $said = shown($_); $said =~ s/\{\}/\x01/g; $said } @{shift @words}] while @words && $words[0][0] !~ /^[;+]\z/;
      apart(sub { act([], @run) }) if @run;
    }
  } elsif ($tool eq "git") {
    $lost = 1 if git(@words) && !$away;
  } elsif ($tool eq "gh") {
    $lost = 1 if github(@words) && !$away;
  } elsif ($tool =~ /^(?:curl|wget)\z/) {
    for (map { @$_ } @words) { repository($1) if m{api\.github\.com/+repos/+([^/]+/+[^/?#]+)} }
  } elsif ($tool eq "mkdir") {
    makes(@words) unless $away;
  } elsif ($tool =~ $sets) {
    $value{$_} = [$unknown] for "REPLY", grep { /^\w+\z/ } map { $_->[0] } @words;
  } elsif ($tool =~ $declares) {
    assign($_) for @words;
  } elsif ($tool =~ $languages) {
    for (@$heard, map { @$_ } @words) { unsure() if $_ =~ $matters && /\b(?:chdir|cwd|cd)\b/ }
  } elsif ($tool !~ $talkers && !$builtin{$tool}) {
    other($heard, @words);
  }
  if ($tool =~ $writers) {
    if ($tool eq "tee") { $written{last_part($_->[0])} = 1 for @words }
    my @said = grep { $_ =~ $matters } @$heard, join " ", map { shown($_->[0]) } @words;
    push @texts, @said;
    return @said;
  }
  return;
}
sub parse {
  my ($close, $listed) = @_;
  my (@words, @heard, @passed, @bodies, $word, $into, $case, $naming);
  my ($braces, $nested, $before) = (0, 0, "");
  my $named = sub {
    my ($name) = @_;
    $defined{$name} = {bases => [], calls => []} unless $sourced && $builtin{$name};
    $naming = $name;
  };
  my $add = sub { $word = joined($word // [""], @_) };
  my $pattern = sub { $text =~ /\G(?:\s|#[^\n]*\n)*+(?!esac\b)\(?(?:[^()"\x27\\]++|"[^"]*"|\x27[^\x27]*\x27|\\.|\$\([^()]*\))*\)/gcs };
  my $ended = sub {
    return unless $word;
    my $done = $word;
    undef $word;
    if (defined $into) {
      if ($into eq "<<<") { push @heard, @$done }
      elsif ($into =~ />/) { $written{last_part($_)} = 1 for @$done }
      undef $into;
      return;
    }
    mention($_) for @$done;
    if (!@words && !$listed) {
      my $said = shown($done->[0]);
      $nested++ if $said =~ /^(?:if|while|until|for|select|case|\{)\z/;
      $nested-- if $nested && $said =~ /^(?:fi|done|esac|\})\z/;
      if ($said eq "[[") { $text =~ /\G.*?\]\]/gcs; return }
      if ($said eq "done") { unsure() if $lost && $reached; return }
      if ($said eq "esac") { $case--; return }
      if ($said eq "{") {
        $braces++;
        return unless defined $naming;
        push @bodies, [$naming, $braces, [@bases], {%inside}, [@calls], $within, $lost, $moved, $strayed, $pushed];
        ($within, $moved, $strayed, $pushed, @calls) = (1, 0, 0, 0);
        undef $naming;
        return;
      }
      if ($said eq "}") {
        if (@bodies && $bodies[-1][1] == $braces) {
          my ($name, undef, $from, $seen, $before, @was) = @{pop @bodies};
          my $body = {lost => $lost, moved => $moved, strayed => $strayed, from => scalar @$from, bases => [@bases[@$from .. $#bases]], calls => [@calls]};
          ($within, $lost, $moved, $strayed, $pushed) = @was;
          if (!$sourced || !$builtin{$name}) { $defined{$name} = $body } elsif ($name !~ $managers) { $lost ||= $body->{lost} }
          (@bases) = @$from;
          (@calls) = @$before;
          %inside = %$seen;
        }
        $braces-- if $braces;
        return;
      }
      return if $said =~ /^(?:if|then|elif|else|fi|while|until|do|!|time|coproc)\z/;
    }
    push @words, @$done == 1 && $done->[0] =~ /\x08/ ? map { [$_] } grep { length } split /\x08+/, $done->[0] : $done;
    if (@words == 3 && $words[0][0] eq "case" && $words[2][0] eq "in") { @words = (); $case++; $pattern->() }
    if (@words == 2 && $words[0][0] eq "function") { $named->($words[1][0]); @words = () }
  };
  my $finished = sub {
    my ($by) = @_;
    $ended->();
    undef $into;
    return if $listed;
    undef $naming if @words;
    my $was = $moved;
    my @out = @words || @heard ? act([@heard, @passed], @words) : ();
    @passed = $by =~ /^\|&?\z/ ? @out : ();
    $moved = $was if $before =~ /^\|&?\z/ || $by =~ /^(?:&|\|&?)\z/;
    $moved = 1 if $moved > $was && ($nested || $before =~ /^(?:&&|\|\|)\z/);
    $moved = 0 if $moved == 1 && $by ne "&&";
    $before = $by;
    @words = @heard = ();
  };
  while (1) {
    if ($text =~ /\G[ \t\r]+/gc) { $ended->() }
    elsif ($text =~ /\G([^\s\\"\x27\$`#;&|()<>~*?\[\]{}=]+)/gc) { $add->($1) }
    elsif ($text =~ /\G\\\n/gc) { next }
    elsif ($text =~ /\G\n/gc) {
      $finished->("\n");
      if ($after) { pos($text) = $after; $after = 0 }
    }
    elsif ($text =~ /\G\\(.)/gcs) { $add->($1) }
    elsif ($text =~ /\G\x27([^\x27]*)\x27?/gc) { $add->($1) }
    elsif ($text =~ /\G\$?"/gc) { $add->(quoted("\"")) }
    elsif ($text =~ /\G\$\x27((?:\\.|[^\x27\\])*)\x27?/gcs) {
      my $said = $1;
      $said =~ s{\\(?:x([0-9A-Fa-f]{1,2})|([0-7]{1,3})|(.))}{defined $1 ? chr hex $1 : defined $2 ? chr(oct($2) & 255) : $3 eq "n" ? "\n" : $3 eq "t" ? "\t" : $3 =~ /[\\\x27"?]/ ? $3 : $unknown}ges;
      $add->($said);
    }
    elsif ($text =~ /\G(?=\$)/) { $add->(map { my $said = $_; $said =~ tr/ \t\n/\x08/; $said } dollar()) }
    elsif ($text =~ /\G(?=`)/) { $add->(ticked()) }
    elsif (!$word && $text =~ /\G#[^\n]*/gc) { next }
    elsif ($text =~ /\G<<(-?)(?!<)[ \t]*(?:\x27([^\x27\n]*)\x27|"([^"\n]*)"|(\\?)([^\s;&|()<>]+))/gc) {
      my ($tabs, $plain, $end) = ($1, defined($2) || defined($3) || length($4 // ""), $2 // $3 // $5);
      $ended->();
      push @heard, heredoc($end, $plain, $tabs);
    }
    elsif ($text =~ /\G[<>]\(/gc) { inner(")"); $add->($unknown) }
    elsif ($text =~ /\G(&>>?|<<<|>>?[&|!]?|<[&>]?)/gc) {
      my $to = $1;
      undef $word if $word && $word->[0] =~ /^\d+\z/;
      $ended->();
      $into = $to;
    }
    elsif ($text =~ /\G(;;&|;[;&|]?|&&?|\|[|&]?)/gc) {
      my $by = $1;
      $finished->($by);
      $pattern->() if $case && $by =~ /^;[;&|]/;
    }
    elsif ($text =~ /\G\(/gc) {
      if ($word && $word->[0] =~ /^(\w+)\+?=\z/) {
        my $name = $1;
        my @items = inner(")", 1);
        assign([map { "$name=$_" } @items ? map { @$_ } @items : ""]);
        undef $word;
      } elsif (!$listed && ($word && !@words || @words == 1 && !$word) && $text =~ /\G[ \t]*\)/gc) {
        $named->(($word // $words[0])->[0]);
        undef $word;
        @words = ();
      } elsif ($word || @words || $listed) {
        $text =~ /\G((?:[^()]++|\((?1)\))*)\)/gc;
        $add->($unknown);
      } elsif ($text =~ /\G(\((?:[^()]++|(?1))*\))\)/gc) {
        child($1) if $1 =~ /\b(?:git|gh|cd|pushd|popd|eval|source)\b/;
      } else {
        inner(")");
      }
    }
    elsif ($text =~ /\G\)/gc) {
      $finished->(")");
      return @words if $close;
    }
    elsif ((!$word || $word->[0] =~ /[=:]\z/) && $text =~ /\G~(\+?)(?=[\/\s;&|):]|\z)/gc) { $add->($1 ? "." : ($home, @{$value{HOME} // []})) }
    elsif ((!$word || $word->[0] =~ /[=:]\z/) && $text =~ /\G~[\w.+-]*/gc) { $add->($unknown) }
    elsif ($text =~ /\G([~=#*?\[\]{}])/gc) { (my $said = $1) =~ tr/*?[]{}/\x02-\x07/; $add->($said) }
    elsif ($text =~ /\G\s/gc) { $ended->() }
    else { last }
  }
  $finished->("");
  return @words;
}
sub patience {
  my $share = int(($ends - time) / shift);
  return $strict || $share < 3 ? 3 : $share;
}
sub answers {
  my ($seconds, @asks) = @_;
  my @said;
  while (my @some = splice @asks, 0, 8) {
    my ($waiting, %open) = ("");
    for (@some) {
      my ($github, @command) = @$_;
      my $child = open(my $out, "-|") // exit 11;
      if (!$child) {
        alarm $seconds;
        open STDERR, ">&", \*STDOUT if $github;
        exec { $command[0] } @command;
        exit 127;
      }
      push @said, [0, ""];
      $open{fileno $out} = [$github, $child, $out, $said[-1]];
      vec($waiting, fileno $out, 1) = 1;
    }
    while (%open) {
      select(my $ready = $waiting, undef, undef, undef);
      for my $at (grep { vec $ready, $_, 1 } keys %open) {
        my ($github, $child, $out, $answer) = @{$open{$at}};
        next if sysread $out, $answer->[1], 65536, length $answer->[1];
        close $out;
        $answer->[0] = $?;
        delete $open{$at};
        vec($waiting, $at, 1) = 0;
        next if $? || !$github;
        kill TERM => map { $_->[1] } values %open;
        exit 0;
      }
    }
  }
  return @said;
}

delete $ENV{OLDPWD};
unsure() unless $cwd =~ m{^/} && enter($cwd);
enter($_) for grep { length } $ENV{CLAUDE_PROJECT_DIR}, $ENV{GIT_DIR}, $ENV{GIT_WORK_TREE}, split /:/, $ENV{CDPATH} // "";
delete @ENV{grep { /^GIT_/ } keys %ENV};
follow($whole);
for (keys %owed) { $lost = 0; called($_, {}); unsure() if $lost }
my %tried;
while ($whole =~ /((?:\\.|[^\s;&|()<>"\x27\\`=])+)|(?=("[^"]{1,1024}"|\x27[^\x27]{1,1024}\x27))["\x27]/gs) {
  my $said = $1 // $2;
  next if length $said > 1026 || $tried{$said}++;
  $said =~ s{"((?:\\.|[^"\\])*)"|\x27([^\x27]*)\x27|\\(.)}{$1 // $2 // $3}gse;
  $said =~ s{^~(?=/|\z)}{$home};
  mention($said);
}
$ENV{PATH} = join ":", grep({ m{^/} } split /:/, $ENV{PATH} // ""), qw(/usr/bin /opt/homebrew/bin /usr/local/bin);
@ENV{qw(GIT_NO_LAZY_FETCH GIT_ALLOW_PROTOCOL GIT_OPTIONAL_LOCKS GIT_TERMINAL_PROMPT)} = (1, "none", 0, 0);
my @places = values %repositories;
my @remote = answers(patience(2), (map { [0, "git", "-C", $_, "for-each-ref", "--format=%(objectname)", "refs/remotes/origin/HEAD", "refs/remotes/origin/main", "refs/remotes/origin/master"] } @places), (map { [0, "git", "-C", $_, "rev-parse", "-q", "--verify", "HEAD"] } @places));
my @here = splice @remote, @places;
my @trees;
for my $at (0 .. $#places) {
  unsure() if $remote[$at][0];
  my %commits = map { $_ => 1 } grep { length } split /\s+/, $remote[$at][1] . $here[$at][1];
  push @trees, map { [0, "git", "-C", $places[$at], "ls-tree", $_, ".houston/ship.json"] } keys %commits;
}
for (answers(patience(2), @trees)) { exit 0 if length $_->[1]; unsure() if $_->[0] }
alarm 3 if $strict && $ends - time > 3;
for (answers(patience(1), map { my ($name, $host) = split / /; [1, "gh", "api", "repos/$name/contents/.houston/ship.json", $host ? ("--hostname", $host) : ()] } keys %asked)) {
  unsure() unless $_->[1] =~ /HTTP 404/;
}
exit($unsure ? 11 : 10);
' "$1" "$strict" "$2"
case $? in
  0) remember ;;
  10) exit 10 ;;
  *) [ -n "$strict" ] || exit 10 ;;
esac
exit 0
