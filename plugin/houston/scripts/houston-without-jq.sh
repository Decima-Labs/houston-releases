#!/bin/sh
exec 2>/dev/null
unset PERL5OPT PERL5LIB PERLLIB PERL5DB PERL_UNICODE
exec /usr/bin/perl -MJSON::PP -e '
use strict;
binmode STDOUT, ":utf8";
my ($wanted, $words) = @ARGV;
if ($wanted eq "deny") {
  utf8::decode($words);
  print JSON::PP->new->canonical->encode({hookSpecificOutput => {hookEventName => "PreToolUse", permissionDecision => "deny", permissionDecisionReason => $words}}), "\n";
  exit 0;
}
my $text = do { local $/; <STDIN> } // "";
my $said = eval { decode_json($text) };
if (ref $said ne "HASH") {
  exit 1 if $wanted ne "command";
  $text =~ s/\\(?:u00([[:xdigit:]]{2})|(.))|"/defined $1 ? chr hex $1 : ($2 \/\/ "n") =~ tr{nrt}{\n\r\t}r/gse;
  utf8::decode($text);
  print $text;
  exit 1;
}
my $value;
if ($wanted eq "verdict") {
  exit 1 unless JSON::PP::is_bool($said->{needsPerson});
  $value = $said->{$said->{needsPerson} ? "words" : "ciUnread"};
  exit 1 if $said->{needsPerson} && !defined $value;
  exit 0 if !$said->{needsPerson} && ref $value;
} elsif ($wanted eq "command") {
  $value = $said->{tool_input}{command} if ref $said->{tool_input} eq "HASH";
} else {
  $value = $said->{$wanted};
}
$value = JSON::PP->new->allow_nonref->canonical->encode($value) if ref $value;
print $value if defined $value;
exit 0;
' "$@"
