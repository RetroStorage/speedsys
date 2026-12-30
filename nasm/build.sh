#!/bin/bash
# Build SPEEDSYS.EXE with NASM and Open Watcom's linker: bash nasm/build.sh [-Dname ...]
cd "$(dirname "$0")" || exit 1
NASM="${NASM:-/c/Program Files/NASM/nasm.exe}"; export WATCOM=C:/WATCOM PATH=/c/WATCOM/binnt:$PATH
# the Win32 module: size word, 6 fill bytes, the EXE XORed with 5Ah, filled up to 7680
perl -e 'binmode STDOUT; open F,"<:raw","../src/SSTWIN32.EXE" or die; local $/; $_=<F>; $n=length; die if $n>7680;
 s/([^\0\x5a])/chr(ord($1)^0x5a)/gse; print pack("v",$n),"-"x6,$_,"-"x(7680-$n)' > win32mod.bin || exit 1
perl ../tools/tokens.pl || exit 1
rm -f speedsys.exe
QRURL="${QRURL-https://dbcc.net/#}";
if [[ "$QRURL" =~ [^A-Za-z0-9\$\*+./:?\&=#_~-] ]]; then echo 'QRURL: letters, digits and $*+-./:?&=#_~ only'; exit 1; fi
printf '#define QRURL "%s"\n' "$QRURL" > qrurl.h
D=$(LC_ALL=C date +%b-%d-%Y); INCLUDE=C:/WATCOM/h wcc -mm -3 -zu -zq -s -os -zl -wx -fo=xt.obj xt.c || exit 1
for m in speedsys avvlib pcidev xta vlb; do "$NASM" -f obj -Ox -DBUILDDATE="'$D'" "$@" -o $m.obj -l $m.lst $m.asm & p="$p $!"; done
for i in $p; do wait $i || exit 1; done
wlink format dos option quiet,map=speedsys.map order clname PCIDATA clname STACK clname DATA clname BSS clname CODE clname FAR_DATA clname ENDPRG name speedsys.exe file speedsys.obj,pcidev.obj,avvlib.obj,xt.obj,xta.obj,vlb.obj libpath C:/WATCOM/lib286/dos library clibm || exit 1
ls -l speedsys.exe
