#!/usr/bin/perl
# Convert the System Speed Test sources from TASM Ideal mode to NASM.
#   perl tools/ideal2nasm.pl <srcdir> <outdir>
# Reads SPEEDSYS.ASM, AVVLIB.ASM and PCIDEV.ASM; writes speedsys.asm,
# avvlib.asm and pcidev.asm. Comments go from CP866 to UTF-8.
#
# What TASM does silently and NASM needs spelled out:
#  - operand size comes from the variable's DB/DW/DD (also through EXTRN)
#  - a variable in Cseg gets a cs: override
#  - names are not case sensitive
#  - 'AB' as a number is 4142h, not 4241h
#  - @@name is local to the code between two ordinary labels
use strict; use warnings; use Encode;
my ($in, $out) = @ARGV;
my @mods = qw(SPEEDSYS AVVLIB PCIDEV);
my (%canon, %size, %seg, %src, %equ);
my %SZ = (DB=>'byte', DW=>'word', DD=>'dword', DQ=>'qword', DF=>'fword', DT=>'tword');
my $ID = qr/[A-Za-z_][A-Za-z0-9_]*/;
my %regs = map { $_=>1 } qw(al ah bl bh cl ch dl dh ax bx cx dx si di bp sp eax ebx ecx edx esi edi ebp esp
    cs ds es ss fs gs cr0 cr2 cr3 cr4 st);
my %reserved = map { $_=>1 } qw(version name string type data loop wait lock test in out);
my $bad = 0;
sub oops { warn "$_[0]\n"; $bad++ }

# split a line into code and comment, minding quotes
sub split_comment {
    my $l = shift; my $q = '';
    for my $i (0 .. length($l) - 1) {
        my $c = substr($l, $i, 1);
        if ($q) { $q = '' if $c eq $q }
        elsif ($c eq "'" || $c eq '"') { $q = $c }
        elsif ($c eq ';') { return (substr($l, 0, $i), substr($l, $i)) }
    }
    return ($l, '');
}

# pass 1: every definition, its size and its segment
for my $m (@mods) {
    open my $f, '<:raw', "$in/$m.ASM" or die "$in/$m.ASM: $!";
    my @l = map { s/[\r\n\x1a]+//gr } <$f>;
    $src{$m} = \@l;
    my $s = '';
    for (@l) {
        my ($c) = split_comment($_);
        if ($c =~ /^\s*SEGMENT\s+($ID)/i) { $s = lc $1; $canon{lc $1} //= $1; next }
        if ($c =~ /^\s*ENDS\b/i) { $s = ''; next }
        if ($c =~ /^\s*PROC\s+($ID)/i || $c =~ /^\s*($ID)\s*:/ || $c =~ /^($ID)\s+PROC\b/i) {
            oops("$m: $1 defined twice") if exists $seg{lc $1} && $size{lc $1};
            $canon{lc $1} = $1; $seg{lc $1} = $s; next;
        }
        if ($c =~ /^\s*($ID)\s+(EQU\b|=)/i) { $canon{lc $1} = $1; $equ{lc $1} = 1; next }
        if ($c =~ /^\s*($ID)\s+(DB|DW|DD|DQ|DF|DT|label\s+qword)\b/i) {
            my ($n, $t) = ($1, uc $2);
            oops("$m: $n defined twice") if exists $seg{lc $n};
            $canon{lc $n} = $n; $seg{lc $n} = $s; $size{lc $n} = $t =~ /LABEL/ ? 'qword' : $SZ{$t};
        }
    }
}
sub sym { my $n = shift; my $c = $canon{lc $n}; $c = "$c\_" if $reserved{lc $c} || $regs{lc $c}; $c }

my @str;                                        # strings put aside while a line is rewritten
sub stash { my $s = shift; push @str, $s; "\x01$#str\x02" }
sub num_str { my $s = $str[$_[0]]; my $h = unpack 'H*', $s; "0x$h" }    # as TASM reads it: first character highest
sub data_str {
    my $s = $str[$_[0]];
    return "''" if $s eq '';
    my @p;
    while ($s =~ /\G([\x20-\x26\x28-\x7e]+|[^\x20-\x26\x28-\x7e])/g) {
        my $p = $1; push @p, $p =~ /^[\x20-\x26\x28-\x7e]/ ? "'$p'" : sprintf('0x%02X', ord $p);
    }
    join ',', @p;
}
sub fix_syms {
    my $e = shift;
    $e =~ s{\b($ID)\b}{
        my $w = $1; my $l = lc $w;
        $regs{$l} || $l =~ /^(byte|word|dword|qword|short|near|far|x[0-9a-f]+)$/ ? $w
        : $l eq 'offset' ? '' : exists $canon{$l} ? sym($w) : do { oops("unknown name '$w'"); $w }
    }ge;
    $e =~ s/^\s+//; $e =~ s/\boffset\b//gi; $e;
}
# one memory operand: text between the brackets
sub mem {
    my ($e, $where) = @_;
    my ($sz, $ov) = ('', '');
    $sz = lc $1 if $e =~ s/^\s*(byte|word|dword|qword|tbyte)\b\s*(ptr\b)?\s*//i;
    $ov = lc $1 if $e =~ s/^\s*([c-gs]s)\s*:\s*//i;
    my ($var) = grep { exists $seg{lc $_} } $e =~ /\b($ID)\b/g;
    my $bp = $e =~ /\be?[bs]p\b/i;
    if ($var) {
        my $vs = $seg{lc $var};
        $sz ||= $size{lc $var} // '';
        $ov ||= 'cs' if $vs eq 'cseg';
    }
    $ov = '' if $ov eq 'ds' && !$bp;            # the default already
    $ov = '' if $ov eq 'ss' && $bp;
    $e = fix_syms($e); $e =~ s/\s+//g;
    return ($sz, '[' . ($ov ? "$ov:" : '') . $e . ']');
}
sub split_ops { my ($s, @o, $d, $c) = (shift); $d = 0; $c = '';
    for my $ch (split //, $s) { if ($ch eq ',' && !$d) { push @o, $c; $c = ''; next } $d++ if $ch =~ /[\[(]/; $d-- if $ch =~ /[\])]/; $c .= $ch }
    push @o, $c; map { s/^\s+|\s+$//gr } @o }

sub is_reg { my $o = lc shift; $regs{$o} || $o =~ /^st\d?$/ }

my %widen = (jcxz=>1, jecxz=>1, loop=>1, loope=>1, loopne=>1, loopz=>1, loopnz=>1);

# loop and jcxz targets out of a short jump's reach
my %far = map { lc($_)=>1 } qw(DetectASUSMainBoardName ExitFromGetSPDInfo GetFullPCIConfigErr LoopTestingAverageHddSeek NextMemSocket NextMemSocketForRep NextPCIDevRep VendorNotFoundForDevice );
# pass 2
for my $m (@mods) {
    my (@o, $masm, $cur); $cur = ''; my $n = 0; my (%ext, %opened, %done);
    my $lcm = lc $m;
    for my $raw (@{ $src{$m} }) {
        $n++; @str = ();
        my ($c, $cm) = split_comment($raw);
        $cm = encode('UTF-8', decode('cp866', $cm));
        my $where = "$m.ASM:$n";
        local $SIG{__WARN__} = sub { print STDERR "$where: $_[0]" };
        $c =~ s/'((?:[^']|'')*)'/my $s = $1; $s =~ s{''}{'}g; stash($s)/ge;
        $c =~ s/"([^"]*)"/stash($1)/ge;
        $c =~ s/\s+$//;
        my $emit = sub { my $t = join '', @_; push @o, $cm ne '' ? sprintf('%-40s%s', $t, $cm) : $t; $cm = '' };
        if ($c =~ /^\s*$/) { $c = ''; $emit->($cm ne '' && $raw =~ /^(\s+);/ ? $1 : ''); $o[-1] =~ s/\s+$//;
            $o[-1] =~ s/^ {41,}/ ' ' x 10 /e; next }
        if ($c =~ /^\s*%TITLE\s+\x01(\d+)/i) { $emit->("; $str[$1]"); next }
        if ($c =~ /^\s*(IDEAL|JUMPS)\s*$/i) { $masm = 0 if lc $1 eq 'ideal'; $emit->(''); next }
        if ($c =~ /^\s*MASM\s*$/i) { $masm = 1; $emit->(''); next }
        if ($c =~ /^\s*(P\d86|P\d87|ASSUME\b.*|END\b.*)$/i) {
            my $x = $1; if ($x =~ /^END\s+($ID)/i) { $emit->("; entry point: ..start, at $1") } else { $emit->('') } next }
        if ($c =~ /^\s*SEGMENT\s+($ID)\s*(.*)$/i) {
            my ($s, $r) = ($1, $2); $cur = lc $s; my $name = sym($s);
            my $a = $opened{$cur}++ ? '' : $r =~ /Stack/i ? ' stack class=STACK align=256'
                  : $cur eq 'dseg' ? ' public class=DATA align=256' : $cur eq "endprgseg" ? " public class=ENDPRG align=256" : $r =~ /public/i ? " public class=CODE align=256"
                  : " public class=PCIDATA align=16";
            if ($cur =~ /^pcidataseg/ && $m eq "SPEEDSYS") { $emit->("SEGMENT $name$a          ; contents: pcidev.asm. Here for the order in the EXE"); next }
            $emit->("SEGMENT $name$a"); next }
        if ($c =~ /^\s*ENDS\b/i) { $cur = ''; $emit->(''); next }
        if ($c =~ /^\s*EXTRN\s+(.*)$/i) {
            my @e = map { sym($_) } grep { exists $canon{lc $_} } map { /^\s*($ID)/ ? $1 : () } split /,/, $1;
            $ext{lc $_} = 1 for @e; $emit->('          extern ', join ',', @e); next }
        if ($c =~ /^\s*PUBLIC\s+(.*)$/i) { $emit->('          global ', join ',', map { /($ID)/; sym($1) } split /,/, $1); next }
        if ($c =~ /^\s*ENDP\b/i || $c =~ /^$ID\s+ENDP/i) { $emit->("; $c" =~ s/;\s+/; /r); next }
        if ($c =~ /^\s*PROC\s+($ID)/i || ($masm && $c =~ /^($ID)\s+PROC\b/i)) { $emit->(sym($1), ':'); next }
        if ($c =~ /^\s*ALIGN\s+(\d+)/i) { $emit->($cur eq 'cseg' ? "          align $1" : "          align $1, db 0"); next }
        if ($c =~ /^\s*($ID)\s+(?:EQU\b|=)\s*(.*)$/i) {
            my ($s, $v) = (sym($1), $2);
            if ($v =~ /^\x01(\d+)\x02$/) { $emit->("%define $s ", data_str($1)) }
            elsif ($v =~ /,/) { $v =~ s{\x01(\d+)\x02}{data_str($1)}ge; $emit->("%define $s $v") }
            else { $emit->(sprintf '%-18s equ %s', $s, fix_syms($v)) }
            next }
        if ($masm && $c =~ /^($ID)\s+label\b/i) { $emit->(sym($1), ':'); next }
        if ($c =~ /^\s*(?:($ID)\s+)?(DB|DW|DD|DQ|DF|DT)\b\s*(.*)$/i) {
            my ($s, $d, $v) = ($1 ? sym($1) : '', lc $2, $3); my @run; my $first = 1;
            my $flush = sub { return unless @run; $emit->(sprintf '%-18s %s %s', $first ? $s : '', $d, join ',', @run); $first = 0; @run = () };
            for my $it (map { $_ eq "" ? 0 : $_ } split_ops($v)) {   # an empty item is a 0
                my $conv = sub { my $x = shift; return '0' if $x eq '?';
                    if ($x =~ /^\x01(\d+)\x02$/) { return $d eq 'db' ? data_str($1) : num_str($1) } fix_syms($x) };
                if ($it =~ /^(.*?)\s*\bDUP\s*\((.*)\)$/i) {
                    my ($k, $w) = ($1, join ',', map { $conv->($_) } split_ops($2)); $flush->();
                    if ($k =~ /^Win32ModuleSize/i) { $emit->("Win32PrgBuff: incbin \"win32mod.bin\"      ; made by build.sh from src/SSTWIN32.EXE"); $first = 0; next }
                    $emit->(sprintf '%-18s times %s %s %s', $first ? $s : '', fix_syms($k), $d, $w); $first = 0;
                } else { push @run, $conv->($it) }
            }
            $flush->(); next }
        # code
        my $lab = '';
        if ($c =~ s/^\s*(\@\@\w+)\s*:\s*//) { $lab = $1 =~ s/^\@\@/.L/r . ':' }
        elsif ($c =~ s/^\s*($ID)\s*:\s*//) { $lab = sym($1) . ':' }
        $lab = "" if $lab ne "" && $lab !~ /^\./ && $done{$lab}++;       # AGP4xDataRate: is there twice in a row
        if ($lab eq 'Start:') { $lab = "..start:\nStart:" }
        if ($c =~ /^\s*$/) { $emit->($lab); next }
        $c =~ s/^\s+//;
        my ($op, $rest) = $c =~ /^(\S+)\s*(.*)$/; $op = lc $op;
        if ($op =~ /^rep(n?z|n?e)?$/) { $emit->($lab, '          ', "$op ", lc $rest); next }
        my @ops = $rest ne '' ? split_ops($rest) : ();
        my (@r, @sz);
        for my $x (@ops) {
            if ($x =~ /^\@\@(\w+)$/) { push @r, ".L$1"; push @sz, ''; next }
            if ($x =~ /^short\s+\@\@(\w+)$/i) { push @r, "short .L$1"; push @sz, ''; next }
            if ($x =~ /^\$([-+]\d+)$/) { push @r, "short \$$1"; push @sz, ''; next }
            if ($x =~ /^short\s+(\S+)$/i) { push @r, 'short ' . fix_syms($1); push @sz, ''; next }
            if ($op =~ /^f/ && $x =~ /^ST(?:\((\d)\))?$/i) { push @r, 'st' . ($1 // 0); push @sz, ''; next }
            my $y = $x;
            $y =~ s/^large\s+//i;
            if ($masm) {                        # size ptr seg:[reg], or size ptr NAME+n
                if ($y =~ /^(?:(byte|word|dword|fword)\s+ptr\s+)?(?:([c-gs]s)\s*:)?\s*\[(.*)\]$/i) {
                    push @r, '[' . ($2 ? lc("$2:") : '') . "$3]"; push @sz, lc($1 // ''); next }
                if ($y =~ /^(byte|word|dword|fword)\s+ptr\s+(.*)$/i) {
                    my ($z, $e) = (lc $1, $2); my (undef, $t) = mem($e, $where); push @r, $t; push @sz, $z eq 'fword' ? '' : $z; next }
            }
            if ($y =~ /^\[(.*)\]$/) { my ($z, $t) = mem($1, $where); push @r, $t; push @sz, $z; next }
            $y =~ s/\x01(\d+)\x02/num_str($1)/ge;
            push @r, is_reg($y) ? lc $y : fix_syms($y); push @sz, '';
        }
        # the size is needed when no register gives it, and for movzx and one-operand forms
        my $i = 0; my ($mi) = grep { $r[$_] =~ /^\[/ } 0 .. $#r;
        if (defined $mi) {
            my $other = grep { $_ != $mi && is_reg($r[$_]) } 0 .. $#r;
            my $shift = $op =~ /^(sh|sa|ro|rc)[lr]$/;
            my $need = !$other || $shift || $op =~ /^(movzx|movsx)$/;
            $need = 0 if $op =~ /^(lea|lgdt|lidt)$/;
            if ($need) {
                if ($op eq 'call' || $op eq 'jmp') { $r[$mi] = ($sz[$mi] eq 'dword' ? 'far ' : 'word ') . $r[$mi] }
                elsif ($sz[$mi]) { $r[$mi] = "$sz[$mi] $r[$mi]" } else { oops("$where: no size for $rest") }
            }
        }
        if ($op eq 'fcompp') { @r = () }
        $op = 'fld' if $op eq 'fld';
        if ($op eq 'retn') { $op = 'ret' }
        if ($op =~ /^push$|^pop$/ && @r == 1 && $r[0] =~ /^\d/) { $r[0] = "word $r[0]" if 0 }
        $r[0] =~ s/^short // if $widen{$op} && @r;
        if ($widen{$op} && $far{lc $r[0]}) { $op = "FARLOOP $op," }     # TASM JUMPS did this unasked
        $emit->($lab eq '' ? '' : $lab . (length($lab) < 9 ? ' ' x (10 - length $lab) : "\n"),
            $lab ne '' && length($lab) < 9 ? '' : '          ', sprintf('%-7s ', $op), join ',', @r);
        $o[-1] =~ s/\s+$//;
    }
    open my $f, '>:raw', "$out/$lcm.asm" or die;
    print $f "; Converted from src/$m.ASM (TASM Ideal mode) by tools/ideal2nasm.pl\n          cpu 686\n          bits 16\n";
    print $f "%macro FARLOOP 2\n          %1 %%take\n          jmp short %%skip\n%%take:   jmp near %2\n%%skip:\n%endmacro\n";
    print $f "          extern PCIDevData1,PCIDevData2\n" if $m eq 'SPEEDSYS';
    my $blank = 0;
    for (@o) { if (/^\s*$/) { next if $blank++; print $f "\n"; next } $blank = 0; print $f "$_\n" }
}
die "$bad problem(s)\n" if $bad;
