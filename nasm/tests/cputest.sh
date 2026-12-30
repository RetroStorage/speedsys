#!/bin/bash
# Compiles cputest.c, mbtest.c and bctest.c for Windows with Open Watcom and runs them
D=$(cygpath -m "$(cd "$(dirname "$0")" && pwd)"); T=$(mktemp -d); cd "$T" || exit 1; cp "$D"/*.c "$D"/../*.h .
sed -i 's/"\.\.\//"/' cputest.c mbtest.c bctest.c emutest.c memtest.c pointtest.c mtchtest.c
export WATCOM=C:/WATCOM INCLUDE="C:/WATCOM/h;C:/WATCOM/h/nt" PATH=/c/WATCOM/binnt:$PATH; r=0
for t in ${*:-cputest mbtest bctest emutest memtest pointtest mtchtest}; do wcl386 -q -bt=nt -l=nt $t.c && ./$t.exe || r=1; done; exit $r
