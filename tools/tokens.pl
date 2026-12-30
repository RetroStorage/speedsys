#!/usr/bin/perl
# Makes the token table for SPEEDSYS and the web decoder from nasm/tokens.txt:
#   perl tools/tokens.pl          (nasm/build.sh runs it)
# A token's number is its line, from 0. Codes already made hold these numbers:
# ONLY ADD LINES AT THE END, never change, move or delete one.
use strict; use File::Basename; my $d = dirname($0) . '/..';
my $SET = q( 0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ.-/(),+:&'#*_@=%[]<>!?"$;);
open F, '<:raw', "$d/nasm/tokens.txt" or die $!; my @t = map { s/\r?\n//r } <F>; close F;
my (%s, @g); die "over 1024 tokens\n" if @t > 1024;
for my $i (0..$#t) {
    my $t = $t[$i];
    die "line ".($i + 1).": '$t'\n" if length $t < 3 || length $t > 60 || $s{$t}++ || $t =~ /^ | $|  / || grep { index($SET, $_) < 0 } split //, $t;
    push @{$g[index $SET, substr $t, 0, 1]}, $i;
}
# by first character, the longest first: a word for each group's offset, then
# length, number, characters; length 0 ends a group
my ($idx, $body, $o) = ('', "\0", 128);
for my $k (0..63) {
    if (!$g[$k]) { $idx .= pack 'v', 128; next }
    $idx .= pack 'v', 128 + length $body;
    $body .= pack('Cv', length $t[$_], $_) . $t[$_] for sort { length $t[$b] <=> length $t[$a] || $a <=> $b } @{$g[$k]};
    $body .= "\0";
}
open F, '>:raw', "$d/nasm/tokens.bin" or die $!; print F $idx, $body; close F;
open F, '<:raw', "$d/web/speedsys-code.js" or die $!; my $j = do { local $/; <F> }; close F;
my ($q, $l) = ('', ''); 
for (@t) { my $w = s/(['\\])/\\$1/gr . '|'; if (length($l . $w) > 100) { $q .= "    '$l' +\n"; $l = '' } $l .= $w }
$l =~ s/\|$//; $q .= "    '$l'";
$j =~ s{(/\* tokens \*/).*?(/\* end \*/)}{$1 (\n$q).split('|') $2}s or die "no token marks in speedsys-code.js\n";
open F, '>:raw', "$d/web/speedsys-code.js" or die $!; print F $j; close F;
