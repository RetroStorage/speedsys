# SPEEDSYS 5.00 (NASM)

A modified version of Vladimir Afanasiev's System Speed Test, based on the
4.79 source in [../src](../src). GNU GPL, like the original. The "not modified
in any way" terms in `src/SPEEDSYS.TXT` belong to the original program and do
not apply to this version. The files in `src/` are unchanged.

## Building

Needs NASM 2.16 and Open Watcom 2.0.

**In DOS or a Windows command prompt**, with Open Watcom's `wmake`:

    SET WATCOM=C:\WATCOM
    SET PATH=C:\WATCOM\BINW;C:\NASM;%PATH%
    SET DOS16M=:4M
    CD NASM
    WMAKE

In Windows it is `BINNT` in place of `BINW`, and `DOS16M` isn't needed. In DOS it keeps
`wmake` from taking all the memory, which NASM needs too. The build needs 16 MB (8 MB was not
enough), and NASM needs its `CWSDPMI.EXE` in the `PATH`. `WMAKE NASM=C:\TOOLS\NASM.EXE` names
a NASM that isn't in the `PATH`, and `WMAKE CLEAN` deletes what was made. For another `QRURL` (see below), use
`SET QRURL=...`, then `WMAKE CLEAN` and `WMAKE`.

**In bash with Perl** (Git Bash will do). It expects `C:\WATCOM` and
`C:\Program Files\NASM`, or `$NASM`:

    bash nasm/build.sh
    QRURL='https://example.org/#' bash nasm/build.sh

After a change to `tokens.txt` use this one: only it also updates the web script.

The DOS build isn't the same byte for byte: Watcom's compiler for DOS puts some variables in
another order.

Either way makes `nasm/speedsys.exe`. The published program is the copy in [../bin](../bin).

The results are put behind `QRURL` in the QR code, normally `https://dbcc.net/#`.
End it in `#` so that the results stay in the browser: servers and proxies often
refuse very long addresses. Keep it short, too. If it is empty, the QR code holds
only the results.

| File | Contents |
|---|---|
| `speedsys.asm`, `avvlib.asm`, `pcidev.asm` | The original program, converted. These are now the working source: `tools/ideal2nasm.pl` would overwrite the changes |
| `xt.c` | The new tests |
| `cpu.h`, `xta.asm` | Processor detection: the logic, and the instructions it needs |
| `isa.h` | The ISA bus clock test |
| `pci.h` | The PCI and AGP clocks, and whether the board has an ISA bus |
| `vga.h` | How fast video memory can be written |
| `mbcache.h` | The mainboard cache test |
| `memmap.h` | The memory test's window: the map, the times, the address of a fault |
| `emu.h` | Is this an emulator or a virtual machine? |
| `memspeed.h` | Which parts of memory are slower or not cached |
| `chip.h` | Names the chipset of a board from before PCI |
| `vlb.h`, `vlb.asm` | Names a 386 or 486 board's VL-bus IDE controller |
| `vlbide.asm` | The probes `vlb.asm` uses, an unchanged copy from Douglar's VLBPIO (CC0) |
| `ctrl.h` | Names the controller the boot drive is on |
| `match.h` | Which IDE port or PCI card a BIOS drive is on |
| `rom.h` | Video BIOS, system BIOS, option ROMs: segment, size, access time |
| `tests/cputest.sh` | Runs `cpu.h`, `mbcache.h`, `isa.h`, `emu.h`, `memspeed.h` and `points.h` on Windows with made-up processors, caches, bus clocks, emulators, memory and graphs |
| `tests/chiptest.c`, `tests/chiptest.sh` | Makes a .COM that runs `chip.h` alone, on boards without DOS (boot it with Flex BIOS's `test/comboot.asm`) |
| `tests/isatest.c` | A small DOS program that writes the raw ISA timings and the settings of the host, ISA and IDE bridges to `ISATEST.TXT`, for boards where the clock is wrong or missing. It only reads |
| `pack.h`, `points.h`, `qr.h` | The results packed for the QR code, the points of its graphs, and the QR encoder |
| `tokens.txt` | Names that are sent as a number. **Only add lines at the end**: the line is the number |
| `../tools/tokens.pl` | Puts `tokens.txt` into the program and the web script; `build.sh` runs it |
| `makefile`, `speedsys.lnk` | The build for DOS: what `wmake` does, and the linker's options |
| `../tools/mkparts.c` | Makes the generated files for the makefile, without Perl |
| `../web/speedsys-code.js` | Reads the packed results, for the web page |
| `xt.h`, `xtdata.inc` | The data block both sides share. Change them together |

The version number is in both `speedsys.asm` (`SpeedsysVer`,
`SpeedsysVerScr`) and `xt.c` (`XTVER`, and `XTBETA` for a beta's number).

## What changed since 4.79

- Assembled with NASM instead of TASM.
- **ISA bus clock.** Timed reads of port EDh with a growing delay between them
  fall on multiples of the bus clock. Many chipsets add a wait between two I/O accesses (I/O recovery), which
  hides short delays, so if no clock shows, a second try starts behind that wait. The wait is part of the
  read time shown. The second try is only tested with made-up timings (`tests/bctest.c`); it was
  added for a 430TX board, whose reads took 1662 ns. If there is still no steady step, the screen has no
  such line, and the report has "not measured" with the average read time. It can read 1 or 2 % low,
  probably because of memory refresh.
- **PCI and AGP clocks**, the same way: timed reads of the ID of a device on that bus.
  A line only names buses that are there and whose clock was found: `ISA/PCI/AGP : 8.33 / 33.33 / 66.67 MHz`.
  - The AGP clock is the PCI clock times two. If only one of them can be measured, the other is
    worked out from it and has a `~`. AGP is only named with a card in the slot.
  - Intel's PIIX, PIIX3 and PIIX4 hang ISA behind PCI and stretch its clock to fit each access, so timed reads
    show PCI's steps, not ISA's. Their datasheets give the ISA clock as PCI's divided by 4, or by 3 if bit 0 of
    register 6Ah is set (PIIX, PIIX3). `pc_intel` in `pci.h` uses that, and half the CPU's bus as the PCI clock on
    the 430FX, HX, VX and TX. Both have a `~`.
    ALi's M1533 and M1543 set it in register 42h: 7.16 MHz, or PCI's divided by 2 to 6 (`pc_ali`). The QR code has the ISA clock without the `~`.
  - ISA is left out on boards whose south bridge has the LPC bus instead (`pc_lpc` in `pci.h` lists
    them), and on Micro Channel machines. Port EDh still answers there, but not at an ISA clock.
  - Not in V86 mode. In a chipset without a real PCI bus the reads fit no PCI clock, so there is no PCI clock then.
  - Tested only with made-up timings (`tests/cputest.sh bctest`). 86Box doesn't imitate bus clocks. No real board yet.
- **Video memory writes**, as `VGA write : 13h 7.4, X 7.4, 101h 14.0 MB/s`: mode 13h and Mode X (320x240, all four planes at
  once) on any VGA, mode 101h if the VESA BIOS has it, with its window at A000h. The screen has writes of 32 bits, the report 8, 16
  and 32. In Mode X the speed is that of the bytes written; each makes four pixels.
  - The figure behind `VESA memory` is the original test, unchanged: 192 KB in each of modes 101h to 105h that the card
    has, averaged. 102h and 104h have 16 colours, which is slower on many cards. Its conversion gives about 15 % less than the real speed.
  - Seen in 86Box with four video cards. No real one yet.
- **MB Cache**, the cache on the mainboard: size, access time next to the
  memory's, and WB (write-back) or WT (write-through). "L2" is only a cache the
  processor itself has. All of it is timed, not read from the chipset, so a
  board with fake cache chips shows "not found". `256KB WB (66ns/210ns)` means
  66 ns for a read from the cache, 210 ns for one from memory. Without a cache
  both are the memory's: `not found (210ns/210ns)`.
  - No WB or WT means the timing doesn't tell. That happens, for example, on
    boards that write every line back whether it changed or not.
  - The times are for reads that jump around, without the loop's own time.
  - The largest size it can find is 2 MB, or 1 MB with under 6 MB of memory.
    It is not run in V86 mode, or on processors from the Pentium Pro and
    Athlon on.
  - It changes no memory: it only writes back values it has just read.
  - Emulators don't imitate such a cache. 86Box shows 512 KB on every machine;
    that is the size its own page table covers.
- **ATA timing**, for a drive on an IDE port: time per register access, per
  16-bit data word and per 32-bit data access, and the time a command takes
  without touching the disk (CHECK POWER MODE). The data is IDENTIFY's. Drives without moving parts (word 217
  is 1, or a CF card's signature) read their first 32 sectors instead, 8 at a time; the fastest sector counts.
- **PIO estimate**, from the measured cycle times. A `~` marks it as an
  estimate; anything slower than PIO 0 is `~PIO 0`, too. The "PIO" in the drive
  graph's heading is still the original one: what the drive says it can do.
- **The memory test is optional.** It used to run before the memory graph. Now it comes
  after it, in a window where Drive Selection comes next: ENTER runs it, SPACE skips it, ESC ends the tests. With `HD` or `CD` on the
  command line it is left out; `L` runs it in any case, in a loop. The test is the same: add up
  extended memory, change every dword nine times so that the old contents come back, add it up again.
  - The drive's window shows it at work: a map with a box for every 256 KB (more from 128 MB on)
    that takes a new colour with each step, the address, the speed and the time left. The speed
    is that of the test, not of the memory.
  - The sums are kept for each box, so a fault now has an address: its box turns red.
  - The result is shown in that window until a key is pressed. The line and bar above the memory graph are gone.
  - Before the first step, each 256 KB is timed: 1 KB again and again (L1), a block that only fits the MB Cache, and a
    first read (the memory itself). Up to 8 MB is read before that, to empty write-back caches of what earlier tests
    wrote: a Cyrix M II's 64 KB had made its first box look 2.1 times slower. Boxes that are slower than the others, or not cached while others are, stay yellow, and
    the window and the report say where. If no part is cached, none is marked. It is not in the QR code.
  - Checked with made-up boards and with planted times in 86Box, whose memory is all alike. Not yet on a real PC.
  - In 86Box: 8, 32 and 192 MB, with and without a drive, skipped, ended and in a loop. Two bits
    changed on purpose were found in the right boxes. No real board yet.
- **Emulators and virtual machines**, as `Emulator : 86Box` below the box at the top, in the
  report and in the QR code. dbcc.net marks them. In this order: the drive's name (86Box, PCem, QEMU, VirtualBox,
  VMware, Virtual PC), PCI devices only they have, CPUID's hypervisor bit and name, `DOSBox` in the BIOS.
  - 86Box and PCem say it only in the drive's name, and 86Box can give a drive a real one's name. So there is a guess, too,
    `possible (timing)`: the mainboard's cache is as fast as L1, and memory takes under 3 times as long. In 86Box 1.4 to 2.2
    times, on a real Am5x86-133 150 times. It needs L1, so a 386 without a drive is not noticed.
  - Seen in 86Box. The DOSBox check was only run by itself in DOSBox-X, as SPEEDSYS doesn't get through its tests
    there (4.79 neither). The others only in `tests/cputest.sh emutest`, with names from their sources.
  - It is no proof of a real PC if nothing is found.
- **Drive bar:** six scales, to 350, 1,400, 2,800, 11,200, 112,000 and 1,000,000 (`SkaleHDD`). Before, the bar was full from about 1,400 on. The marks on the
  last two are **estimates, not measurements**. The index is KB/s x 0.3467 / random access time in ms. The speeds are what
  DOS should get from a fast SSD through the BIOS, in pieces of 32 KB with 0.12 to 0.3 ms lost for each, not the interface's own. SATA300's is about the most the interface can do:

  | Mark | Linear read | Random access | Index |
  |---|---|---|---|
  | UDMA33 Limit | 23 MB/s | 0.40 ms | 20,000 |
  | UDMA66 Limit | 38 MB/s | 0.36 ms | 37,000 |
  | 33MHz PCI Limit | | | 85,000 |
  | SATA150 Limit | 74 MB/s | 0.25 ms | 105,000 |
  | SATA300 Limit | 280 MB/s | 0.16 ms | 620,000 |

  Measured, for comparison: a 250 GB drive of `reports/archive/EVO840.TXT` on an Athlon XP, 49.1 MB/s, 0.33 ms, 52,865. The same size of drive on the
  SATA300 port of a Core 2 board, `WOLFDALE.TXT`: 135.8 MB/s, 0.16 ms, 301,360. The SATA300 mark is above that. The website has the same in `marks.js`.
- **More disk tests:** sequential reads of 1, 8 and 63 sectors at a time, and
  random 4 KB reads. They only read.
- **Chipsets of 386 and 486 boards without PCI**, as `Chipset : OPTi 82C495`.
  Most have no ID register, so the name comes from which registers answer and
  what the BIOS text says. With a `?` it is from the registers alone, and
  `OPTi 82C391/493/495?` means they can't be told apart that way. No line: not
  recognised. The test only selects and reads registers, never writes one. It is
  left out in V86 mode and on Micro Channel and EISA machines, and tries the ports of
  VLSI, ACC and Headland only if the BIOS names one of them.
  An OPTi with more registers than expected gets the name its BIOS gives, and
  the report lists those registers (`More OPTi regs.`).
- **The mainboard's ID on an EISA board**, as `EISA board ID : ADP1740`: the maker's three letters and the product
  number, from ports C80h to C83h. They are only read, and only if the BIOS has `EISA` at F000:FFD9.
  Not in the QR code. Seen in 86Box with the BIOSes of two EISA boards: Tyan S1437 (TYN0001) and
  AIR 54TDP (AIR0901), where the chipset is still found through PCI. Not yet on a real EISA board.
- **The controllers with drives**, as `IDE HBA1 : QDI QD6580`, above their
  drives on the screen and in the report. The boot drive's is first. The first of these that fits:
  1. A PCI controller, IDE or SCSI, by its name in the PCI list. A drive that isn't on a
     known IDE port gets a name only if just one PCI controller can have it.
  2. A VL-bus chip (see below), on a 386 or 486 board.
  3. `VLB IDE`: a 386 or 486 whose drive answers a register read in under 5.5 ISA clocks.
  4. `Legacy IDE`: any other drive on an IDE port. For this and 3, an ISA Plug and Play card
     with that port gives its own name instead.
  5. For a drive on no IDE port: the only active ISA Plug and Play SCSI card, if there is no PCI card it can
     be on and no ATA drive is left over. SCSI is an `ADP`xxxx or `PNPA0`xx device ID, or `SCSI` in the card's name.
  `Unknown`: none of these, for example an ISA SCSI card without Plug and Play.
  The label is `IDE` for a drive on an IDE port, and else by the PCI subclass: `IDE`, `SATA`, `SCSI` (also SAS) or
  `Other` (RAID, NVMe). A chip with SATA in its name is `SATA` even if it says it is IDE or RAID.
  The QR code has no number for an ISA Plug and Play card.
- **The VL-bus IDE controller of a 386 or 486 board**, by its chip, also in the QR code.
  The report has it as `VLB IDE` if no drive is on it.
  The checks are VLBPIO's. They write to ports and put back what was there, so
  they are left out on a Pentium (but not a Pentium OverDrive), in V86 mode, on
  Micro Channel and EISA (some of the ports are an EISA card's there), and where the ports are copies of the interrupt controller's.
  - Not looked for: Holtek HT-6560A/B and SiS 83C601/611. Their checks change the
    timing, so the disk results would be wrong and the PC slower until a reset.
  - A Winbond W83759A is found at its `x1B0h`-type addresses, not at `x130h`:
    the check could reset a SCSI card there.
  - `ATronics 2015PL?`: only two bytes that read back, so it may be something else.
  - Cards without registers, or set by jumpers, can't be recognised.
- **The report ends with the QR code's text**, after `Result code:`, in lines of 75
  characters up to an empty line, without the address before it. dbcc.net checks an
  uploaded report by it. It is the same text as in the QR code of that run.
- **The code has 81 sizes a memory curve**, not 11: 7 more in each doubling, from the
  memory graph's steps 2, 5, 7, 10, 14, 17 and 21 of 25. They are measured, not worked out:
  4.25, 4.75, 5, 5.5, 6.13, 6.63 and 7.25 KB between 4 and 8 KB, and so on. Where the graph
  starts at 8 KB, those seven are measured for this. Too long for the QR code: 80 points a
  drive graph, then 41 sizes, then 50 points, then 11 sizes. A skipped memory graph: 11.
- **The Year 2000 check is gone**, and with it the short change of the clock it
  made.
- **The box at the top** has one line for each drive, `Hard drive 0 : 6.00 GB  QUANTUM
  FIREBALL EX6.4A`, so four drives fit. All colons and values line up. Cylinders,
  heads and sectors are shown only for a drive without a model name; the report
  has them for all. The BIOS line is back for MR BIOS: a control character
  before its name made the program leave the line out.
- **Flex BIOS is recognised**, from its header at F000:0000 or F000:8000, as
  `FlexBIOS v0.2` and its date, without the edition (`386/486`). Right in 86Box with its OPTi 495SX, SiS 471 and OPTi 391
  builds; the 286 edition's header is read the same way, not tried.
- **The ROMs**, as segment, size and access time: `VGA BIOS: C000, 32KB, 1175ns`.
  The first ROM from C0000 to C7FFF is `VGA BIOS`. Others are `UserROM` below
  D0000 and `OptionROM` from there to EFFFF. `SYS BIOS` is always shown as
  `F000,64KB`; a part of it below F0000 isn't looked for. The time is for
  reading one byte, past the caches. In V86 mode there is no time. The screen has
  two columns of 3 rows between the two benchmark bars, with one line above and below, so room for 6; the report shows them all, up to 13.
- **Verify speeds that mean nothing are hidden.** CF cards, SSDs and some
  controllers answer a verify without reading. The verify speed is shown as
  "Invalid" if random access takes under 4 ms, or verify is over
  300,000 KB/s or takes no time.
- **A linear read speed that can't be true is shown as "Invalid"**, too: when
  nothing could be read, or when it is over 3 times the buffered read speed, over
  twice the memory's speed, or at 999,999 KB/s. It and its graph are left out of
  the QR code. There is no drive index then.
- **The quick test takes as long on a large drive as on a small one.** It always
  took 50 samples, but each was five whole cylinders: 40 MB with 255 heads. Now a
  sample is at most 2.5 MB in one stretch, as it was with 16 heads, so the linear
  tests read about 125 MB each on any size. The full test still reads everything.
- **Drive index.** It is `3467 x speed / random access`, where the speed was
  always the verify speed. It is now always the linear read speed, as verify sends
  no data over the interface. So drives score lower than in older versions, and
  the drives named on the bar still have verify scores. An index of 10,000 or more is no
  longer cut off.
- **The top of the drive's window** says `HDD 0 <SMART CF>` and
  `5398 RPM, Cache: 418KB, Supports PIO 4, UDMA 2`: what the drive claims, not the mode in use. A drive that
  lists its PIO mode only in IDENTIFY word 51 was shown one mode too high (2 as 3),
  on the screen and in the report.
- **The left side is five boxes**: processor, mainboard, video, storage and ROMs. While they are
  being filled, `ColorStr6x8` keeps the text (`BoxKeep` in avvlib.asm), each line in a slot of
  its own; `XtBoxAll` in speedsys.asm then draws the slots in the order of `XtBoxes`. An empty box
  is left out, and where the message window begins nothing more is drawn. The boxes are 8 lines
  apart (`BOXGAP`), like the message window and the bars, or joined if they would not all fit so. The lists of `M` and `I`
  and the CD test need the lower half: `XtLow` moves the message window up for them.
- **Drives are listed under their controller** (`ctrl_all` in ctrl.h): one for each port, or for
  each PCI device. Drives are matched to ports by their registers; if the BIOS reads by DMA that shows nothing, and then
  by what it says itself (INT 13h function 48h) or by size: as many BIOS drives as ATA drives of one size. `Unknown`: the drive isn't on an IDE port and no PCI controller fits.
- **Option ROMs have names** (`rom_name` in rom.h): the product in a Plug and Play header, or a
  known maker's name, or the text around the word BIOS. `tests/romtest.c` shows them for ROM files. A time is orange if it
  is at least twice the fastest ROM's and 50 ns more: that ROM is likely not shadowed, or its shadow not cached.
- **Where the other values are.** The bus clocks are at the end of the mainboard box, only if one
  was found. The memory bandwidth is only in the report. The ATA
  times are in the drive's window, below its speeds, one to a line: register access,
  command time, 16-bit and 32-bit data speed (`NA` if 32-bit does not work). The
  PIO modes and times behind the data speeds, the 1/8/63 sector
  reads and the random 4 KB reads are only in the report and the QR code.
- **Disk speeds above 9999 KB/s are in MB/s** with one decimal: `17.7 MB/s`
  (1 MB = 1024 KB). The graph's scale stays in KB/s, and so does the QR code.
- **The menu after the tests says that ESC exits.** It always did.
- **Two ways to keep the results.** `R` writes the text report and the PCX
  picture, laid out as before; the text report has a new part at the end,
  "Additional Tests", with the new values for the machine and for every drive
  tested. Then the choice of reports is back. `Q` shows
  a QR code on the whole screen, with more in it than the report has. Any key
  goes back.
- **Processor detection**, for processors up to 2010:
  - A 386SX is no longer called a 386DX.
  - Cyrix and TI chips for 386 sockets: Cx486SLC, DLC, SLC2, DLC2, SRx, DRx,
    SRx2, DRx2, and TI's 486SXL and SXLC. TI's plain SLC and DLC have no ID
    registers and look like early Cyrix ones, so they are "Cyrix/TI 486SLC" or
    "DLC". In V86 mode they can't be told apart.
  - Also new: IBM 386SLC, 486SLC2 and BL, NexGen Nx586, UMC U5, Geode, Intel
    DX4WB and Pentium OverDrive, 6x86MX and M II (they were "VIA Cyrix III").
    Later processors get the name they report themselves.
  - Clock multiplier for processors without a time stamp counter, too. `x~`
    means it was worked out from the clock speed, not read from the processor.
  - Cache sizes for many more processors, and for 486 class ones the L1 state:
    WT (write-through), WB (write-back) or off.
  - The FDIV and F00F bugs of early Pentiums, and a warning if a memory manager
    such as EMM386 is running.
- **More drives are recognized.** Speedsys found out which IDE port a BIOS drive
  is on by looking at the drive's registers after a read. After a DMA read that
  can fail. Then the BIOS is asked, or the sizes are compared (`match.h`).
- **No seek tests on flash.** They are left out if IDENTIFY word 217 is 1, "doesn't rotate", or, as in
  4.79, if a seek is over almost at once: many older cards leave that word at 0, and SCSI drives aren't
  asked. 4.79 then left them out for every drive tested after that one, too.

## The DEBUG option

`SPEEDSYS DEBUG` shows two yellow hexadecimal numbers at the top right before each step: the code, and
below it a detail. If the system hangs, they name the step it hung in, or something after it that has no
code of its own. The code also goes to port 80h, for a POST card. Code 0Bh changes the video mode, so there
only the port has it. The chipset and VL-bus checks (34h, 47h, 50h-55h) use port 80h themselves, so there
only the screen counts. Nothing is shown while something is timed. In the code: `XtPost` in
`speedsys.asm`, and `POST(code, detail)` in C.

| Code | Step | Detail |
|---|---|---|
| 01 | Start, a 386 or later was found | |
| 02, 03 | CPUID; memory size | |
| 04 | A20 and 4 GB segment limits | |
| 05 | CD and SMARTDRV drivers, command line | |
| 06, 07, 08 | PCI BIOS; list of PCI devices; ports of PCI IDE controllers | |
| 09 | Data from Windows | |
| 0A, 0B | Video memory speed; the same in modes 13h, X and 101h | 0B: which mode, 0 to 2 |
| 10, 11, 12 | CPU clock; memory speed; time stamp counter | |
| 13 | Model specific registers | the register's low byte |
| 14, 15, 16 | Plug and Play BIOS; its ISA cards; its list for the CPU | |
| 17 | SPD data of the memory modules | |
| 18 | Drives on the IDE ports | 0 to 7: P:M, P:S, S:M ... Q:S |
| 19 | The BIOS's maker | |
| 1A | ISA Plug and Play cards | |
| 1B, 1C | CPU type and name; its clock | |
| 20 | CPU with CPUID | |
| 21, 22 | CPU without: IBM's registers; NexGen, and how DIV sets the flags | |
| 24 | Test register TR4, as TI's 486SXL has it | |
| 25 | Cyrix's registers, ports 22h and 23h | the register |
| 26, 27, 28 | FDIV bug; state of the L1 cache; CPU clock from ADD | |
| 2C | A20 and 4 GB limits again | |
| 30, 31, 32, 33 | ISA clock; PCI and AGP clocks; mainboard cache; ROMs | |
| 34 | VL-bus IDE chips | the chip's place in `vl_name` in `vlb.h` |
| 35 | Text for the boxes | |
| 40 | Memory type | |
| 41, 42 | Video card; VESA BIOS and the rest of the video box | |
| 43 | BIOS hard drives | the drive, FF: how many there are |
| 44 | Names of the IDE drives | |
| 46, 47 | Chipset: by PCI; of a board from before PCI | |
| 50 to 55 | Chipset registers at ports 22h/24h, 22h/23h, A8h/A9h, ECh/EDh, F2h/F3h, 1EDh/1EFh | the register |
| 48, 49, 4A | Mainboard's name; BIOS date; DOS version | |
| 4B, 4C | Controllers; notes and ROMs | |
| 4F | All found; the memory graph is next | |
| 60 to 64 | Drive test, ATA: IDENTIFY; registers; 16-bit and 32-bit data; commands | |
| 65, 66 | Drive test, more reads; done | |

## The QR code

It holds the drive tested last. It leaves out the serial numbers of the drive,
the processor and the memory modules, and the computer's and user's name.

SPEEDSYS uses the most pixels per module the screen has room for (4 to 8), then
the strongest error correction (Q or M). The disk graphs have
up to 100 points. If the results don't fit, they get fewer: 80, 50, 25. With 25, the memory modules' part
numbers go too, and level L is allowed.

`SpeedsysCode.decode(text)` in `web/speedsys-code.js` takes the whole address or
only the code and returns an object. It throws an error if the code is damaged.
Text in it comes from outside, so a page must show it as text, not as HTML.

The CRC finds damage. It does not stop anyone from making up results: the source
is public.

### Format 1

Two bytes, high byte first, make a number that is written as three characters of
`0-9 A-Z - $ * . :` (values 0 to 40), the lowest first. A byte left over makes
two. The last four bytes are the CRC-32 (as in ZIP) of the ones before. The rest
is a string of bits, highest first, filled up with zeros:

- *num*: 5 bits for the length n, then the lowest n - 1 bits; the first is
  always 1. Length 0 is 0, which mostly means "not measured".
- *text*: 6 bits a character, from 1 to 62:
  ``(space)0-9A-Z.-/(),+:&'#*_@=%[]<>!?"$;``; 0 ends it. No lower case. 63 stands
  for a name: 10 bits follow, its line in `tokens.txt`, counted from 0. Characters
  and names can be mixed.
- *date*: 1 bit; if 1, year (2 digits), month, day in 7, 4, 5 bits, else text.
- *curve*: num lowest, num highest, and unless they are equal the points, 0
  for the lowest to 255 for the highest, on a log scale: a value of
  2^e * (1 + m/1024) counts as 1024e + m.
- *points*: 3 bits k. If k is 7, 8 bits a point. Else 8 bits for the first, then the differences:
  0 and 3 bits for 1 to 8 points like the one before, or 1 and a number m, sent as m >> k ones,
  a 0, and the low k bits of m. m = 0, 1, 2, 3 ... is a difference of -1, +1, -2, +2 ...

Format 1, which 4.80 beta 1 of 29 December 2026 has, sent all points with 8 bits. It had no bus clocks but ISA and no
video speeds, and the memory curves' extra sizes were at the end. `speedsys-code.js` reads both.

| Contents | As |
|---|---|
| Format, 2 | 4 bits |
| Version x 100; in a beta that x 100, plus its number (4.80 beta 1: 48001) | num |
| Windows, V86 mode | 1 bit each |
| Processor; MHz | text; num |
| CPUID present; if so signature (EAX of leaf 1), features | 1 bit; 28, 32 bits |
| Cyrix ID registers present; if so DIR0, DIR1 | 1 bit; 8, 8 bits |
| Multiplier x 100; whether it was worked out from the clock | num; 1 bit |
| L1: 0 unknown, 1 write-through, 2 write-back, 3 off; bugs: 1 FDIV, 2 F00F | 2 bits; 2 bits |
| Memory in MB; L1, L2, L3 cache in KB | num each |
| Processor benchmark x 100; memory bandwidth in 0.01 MB/s | num each |
| BIOS; its date; mainboard; chipset; DOS | text; date; text each |
| ISA clock period in 0.01 ns; 8-bit ISA read in ns | num each |
| PCI clock period in 0.01 ns, whether it was worked out from AGP's; the same for AGP | num, 1 bit each |
| MB Cache tested; if so KB (0: none found); 0 unknown, 1 write-through, 2 write-back; time per access of L1, MB Cache, memory in 0.1 ns | 1 bit; num; 2 bits; num each |
| 32-bit writes to video memory in modes 13h, X and 101h in KB/s | num each |
| Memory speeds present | 1 bit |
| - with MMX; which of the blocks 4 KB to 2 MB stand for caches; sizes between two blocks: 0 none, 1 three (steps 5, 10, 17 of the graph's 25), 2 seven (also 2, 7, 14, 21) | 1 bit; 10 bits; 2 bits |
| - move, read, write (then with MMX): the first 3 caches' speeds and the memory's, in 0.01 MB/s; all 11, 41 or 81 sizes from 4 KB to 4 MB | num each; curve |
| Disk test: 0 none, 1 fast, 2 full. If not 0: | 2 bits |
| - verify invalid; model; MB | 1 bit; text; num |
| - maximum, average, random and track-to-track seek, random access, in 0.01 ms | num each |
| - verify, read, write: average, lowest, highest KB/s | num each |
| - buffered read in KB/s; drive index x 100 | num each |
| - ATA part present; if so firmware; IDENTIFY words 49, 51, 53, 63, 64, 68, 80, 88, 217; ns for a register, 16-bit data, 32-bit data, a command | 1 bit; text; num each |
| - extra reads present; if so sectors and KB/s, three times; random 4 KB reads per 10 s | 1 bit; num each |
| - graphs for read, verify, write: points; if not 0, KB/s | num; curve |
| PCI devices: how many; for each whether the vendor differs from the one before (8086h before the first), if so vendor; device, revision, and whether a subsystem follows: its device, then its vendor | num; 1, 16, 16, 8, 1, 16, 16 bits |
| Memory modules: how many; for each SPD bytes 2-6, 9, 10, 13, 17, 18, 23, 25, 27-31, 126, 127; maker's bank, number; part number | 4 bits; 8 bits each; 3, 8 bits; text |
| Option ROMs: how many; for each its address (2 KB steps from C0000h), size in 512 bytes, ns for one byte. | 4 bits; 7, 8 bits; num |
| VL-bus IDE controller: its number in `vlb.h`, 0 none. Then ns for one byte of the system BIOS | 5 bits; num |
| Controller of the boot drive: 0 none or not known; 1 PCI, then its place in the list above, from 0; 2 the VL-bus one above; 3, then 0 `Legacy IDE`, 1 `VLB IDE` | 2 bits; num or 1 bit |
| Emulator: its number in `emu.h`, 0 no sign of one, 31 possible | 5 bits |
| **From here on not in codes before 2026-12-30's last build**, which only have zeros left: 1 | 1 bit |
| Video memory in KB; its speed in KB/s | num each |
| Video card: its place in the PCI list, from 1; if 0, the name in its VESA BIOS follows | num; text |
| Name of each option ROM above, may be empty | text each |
| Number of the BIOS drive tested | 3 bits |
| Storage controllers: how many; for each what it is, as for the boot drive's above; for each of its drives a 1, its place (0 to 7 a BIOS drive, 8 to 15 the ports' P:M, P:S, S:M ... Q:S), from place 8 up 0 `ATAdevice`, 1 `CD-ROM`, 2 `ATAPI`, and what its line on the screen has after the label (nothing for the tested drive); then a 0 | 3 bits; as above; 1, 4, 2 bits, text; 1 bit |
| Track-to-track seek graph: points; if not 0, time in 0.01 ms | num; curve |
| Speed via TSC: whether there is one; if so 0.01 MHz. Not in codes before 2026-12-31's last build | 1 bit; num |

## Memory

`speedsys.asm` gives back the DOS memory it doesn't need, and keeps the program, 36 KB for lists and the
report, and a 64 KB work buffer. Until 2026-12-30 it kept a fixed 384 KB. The program had outgrown that: a drive
test filled 6 KB too much, and DOS halted with "Cannot load COMMAND" at the end.

## Processor detection: what was tested

In 86Box: 386DX and SX, Cx486SLC, DLC, SRx2, DRx2 and DX2, IBM 486BL3, 486DX2,
DX4, Am5x86, Cyrix 5x86, 6x86, 6x86MX and M II, Pentium, Pentium MMX and
OverDrive, K5, K6, K6-2, WinChip and WinChip 2, Pentium II. The others only ran
in `tests/cputest.sh`, with ID values typed in. Real hardware: only the
one machine below. Least certain are TI, IBM SLC, NexGen and UMC.

- First real machine, 2026-12-28: an Am5x86-133 without a drive. The ISA clock,
  5.49 MHz, is right: the board is set to CLK/6, 5.54 MHz. MB Cache 256 KB, WB or
  WT not found out; not checked against the board yet.
- Same machine with a 4 GB CF card on a 16-bit ISA port: every value of the QR
  code, read by an iPhone, is the same as in the text report. The report's
  "Writing back" line now has the times behind WB and WT, to find out why this
  board gets neither.
- Option ROMs: 86Box reads a ROM as fast as memory, so its times mean nothing.
  Longer times were only seen with video memory in place of a ROM, not yet with
  a real ROM.
- Chipsets: in 86Box with 27 boards' own BIOSes, 24 got a name. The right chip was
  first or among those named, except on a board with a Contaq 82C597 whose BIOS says
  596. Three from OEMs (ACC 2036, HT18, VLSI 82C486) got none, as their BIOSes name
  no maker. Not on a real board yet. OPTi 82C295, Acer M1209, ETEQ 82C491 and
  UM82C881 have no known registers: a CREGDUMP from such a board is needed.
- VL-bus IDE detection: right on the two real cards tried so far, a Promise PDC20630 and a QDI QD6500.
  In 86Box: OPTi 82C611 and QDI QD6580 right.
- ISA Plug and Play in 86Box: an Adaptec AHA-1542CP with the boot drive gets its name, also next to a Sound
  Blaster 16 with an IDE port. A drive on such a card's IDE port was only tried in `tests/mtchtest.c`.
- The controller's name in 86Box: right for a PIIX3 (one and two drives), a PCI NCR 53C810 SCSI
  card and VL-bus chips. An ISA card is `VLB IDE` there, as 86Box doesn't slow ISA ports
  down. `Legacy IDE` was seen only while PCI detection was broken. No real board yet.
- A Promise DC420 (firmware 1.3) failed every BIOS read. In 86Box
  with that firmware the cause is the search for a second drive: asked to identify a
  drive that isn't there, the card stays busy for good. SPEEDSYS now resets a port that
  hangs that way (`FreeStuckCard`). Right in 86Box; not yet on the real card.
- Until 2026-12-29 the QR code left out the card makers' IDs of PCI disk and video cards:
  the wrong byte was taken for the class.
- ATA times: a Promise DC100 caching card got none. The likely cause: IDENTIFY words
  129 and up hold counters there, so two reads differed. Since 2026-12-29 only words
  0 to 127 are compared. A later run has the times, but
  with another CF card, so the cause is likely, not proven. A drive on a known port
  without ATA times now says so in the report.
- Screen of 2026-12-29 in 86Box: a 486 without a drive, with one and with two, and a
  Pentium with one (fast and full test) are right. With two drives on a BIOS that
  reads by DMA (ASUS P55T2P4) no drive gets its name or ATA times: which BIOS
  number belongs to which drive is found by watching the drives' registers, and
  the way around it (`MatchOnlyDrive`) is for a single drive.
- OPTi boards: index 22h, data 24h gives 25h or 35h at random where a real 495 board has
  no register. These are left out since 2026-12-29; right on that board since.
- An Am486DX4 is taken to have 8 KB of L1.
- With L1 off, the clock speed and a multiplier marked `~` can be wrong.

Sources: [Cyrix application note 112](https://datasheets.chipdb.org/Cyrix/112ap.pdf)
(ID registers), Linux `arch/x86/kernel/cpu/cyrix.c`, and TI's TI486SXL reference
guide.
