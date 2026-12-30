#!/bin/bash
# chiptest.sh <out.com>: builds chiptest.c as a .COM
export WATCOM=C:/WATCOM PATH=/c/WATCOM/binnt:$PATH; o="$(cygpath -am "${1:-chiptest.com}")"; d="$(cd "$(dirname "$0")" && pwd)"; t="$(mktemp -d)"; cd "$t" || exit 1
cat > start.asm <<'A'
segment _TEXT public class=CODE use16
segment CONST public class=DATA use16
segment CONST2 public class=DATA use16
segment _DATA public class=DATA use16
segment _BSS public class=BSS use16
group DGROUP _TEXT CONST CONST2 _DATA _BSS
segment _TEXT
extern go_
resb 100h
..start: jmp go_
A
INCLUDE=C:/WATCOM/h wcc -ms -3 -zq -s -os -zl -wx -fo=c.obj "$(cygpath -am "$d/chiptest.c")" &&
"${NASM:-/c/Program Files/NASM/nasm.exe}" -f obj -o start.obj start.asm &&
wlink format dos com option quiet option map=c.map name "$o" file start.obj,c.obj && ls -l "$o"
