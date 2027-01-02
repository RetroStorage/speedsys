# Builds SPEEDSYS.EXE under DOS or Windows with Open Watcom's wmake and NASM.
# No bash or Perl needed. In this directory:
#   wmake              make speedsys.exe
#   wmake clean        delete everything it made
#   wmake NASM=C:\NASM\NASM.EXE    if NASM is not in the PATH
# To send the results of the QR code elsewhere: SET QRURL=..., then
# wmake clean and wmake.
# DOS: keep every command under 127 characters.

!ifndef %WATCOM
!error Set WATCOM to Open Watcom's directory first, for example SET WATCOM=C:\WATCOM
!endif

!ifdef __MSDOS__
!ifndef %DOS16M
# wmake would keep all extended memory for itself: NASM says "no DPMI memory"
!error First limit the memory wmake takes, or NASM gets none: SET DOS16M=:4M
!endif
!endif

!ifndef NASM
NASM = nasm
!endif

# mkparts.exe runs during the build, so it has to be a program for this system
!ifdef __MSDOS__
HOSTCC = wcl -bt=dos -ms
!else
HOSTCC = wcl386 -bt=nt
!endif

AFLAGS = -f obj -Ox
CFLAGS = -mm -3 -zu -zq -s -os -zl -wx
OBJS   = speedsys.obj pcidev.obj avvlib.obj xt.obj xta.obj vlb.obj
HDRS   = xt.h chip.h cpu.h ctrl.h emu.h isa.h match.h mbcache.h memmap.h memspeed.h pack.h pci.h points.h qr.h rom.h vga.h vid.h vlb.h
PARTS  = win32mod.bin tokens.bin qrurl.h builddt.inc
# speedsys.obj holds the date, so any change makes it again
ALLSRC = speedsys.asm pcidev.asm avvlib.asm xta.asm vlb.asm vlbide.asm xtdata.inc xt.c $(HDRS)

speedsys.exe : $(OBJS) speedsys.lnk
    wlink libpath $(%WATCOM)\lib286\dos @speedsys.lnk

speedsys.obj : $(ALLSRC) builddt.inc
    $(NASM) $(AFLAGS) -P builddt.inc -o $@ speedsys.asm

pcidev.obj : pcidev.asm
    $(NASM) $(AFLAGS) -o $@ pcidev.asm

avvlib.obj : avvlib.asm
    $(NASM) $(AFLAGS) -o $@ avvlib.asm

xta.obj : xta.asm builddt.inc
    $(NASM) $(AFLAGS) -o $@ xta.asm

vlb.obj : vlb.asm vlbide.asm
    $(NASM) $(AFLAGS) -o $@ vlb.asm

xt.obj : xt.c $(HDRS) builddt.inc
    wcc $(CFLAGS) -i=$(%WATCOM)\h -fo=$@ xt.c

# makes all of $(PARTS); this one is written last
builddt.inc : mkparts.exe tokens.txt ..\src\SSTWIN32.EXE $(ALLSRC)
    .\mkparts

mkparts.exe : ..\tools\mkparts.c
    $(HOSTCC) -zq -wx -we -i=$(%WATCOM)\h -fe=$@ ..\tools\mkparts.c

clean : .SYMBOLIC
    @if exist *.obj del *.obj
    @if exist speedsys.map del speedsys.map
    @if exist mkparts.exe del mkparts.exe
    @if exist win32mod.bin del win32mod.bin
    @if exist tokens.bin del tokens.bin
    @if exist qrurl.h del qrurl.h
    @if exist builddt.inc del builddt.inc
    @if exist speedsys.exe del speedsys.exe
