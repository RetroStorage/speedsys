# SPEEDSYS 5.00: changes since 4.79

A modified version of Vladimir Afanasiev's System Speed Test, December 2026, GNU GPL.
The original source in [src/](src/) is unchanged. The program is
[bin/SPEEDSYS.EXE](bin/SPEEDSYS.EXE), its source is in [nasm/](nasm/). [nasm/README.md](nasm/README.md) explains each
change, how to build it, and what was tested on which machines.

## Screen

- The left side is five boxes: processor, mainboard, video, storage, ROMs. What doesn't fit
  above the message window is only in the report
- Each drive is listed under its controller, which is found by the BIOS's answer or the drive's size
- AGP 3.0 cards show the right speeds (4x and 8x), and USB 2.0 controllers are named EHCI
- "Save As..." saves as soon as the name is entered; Esc there goes back
- Video memory over 9999 KB is in MB, and all its speeds over 9999 KB/s in MB/s, as for drives
- An option ROM that is much slower than the fastest has its time in orange
- Option ROMs are named, if they say what they are
- The message window is above the benchmark bars
- The memory bandwidth is only in the report

## Processor

- Correct names for many more chips up to 2010: Cyrix and TI chips for 386 sockets,
  IBM 386SLC, 486SLC2 and Blue Lightning, NexGen, UMC U5, Geode, Intel DX4WB and
  Pentium OverDrive, 6x86MX and M II
- No longer reads a register that a Cyrix 6x86MX or M II doesn't have, where 4.78 froze at
  "Reading MSRs"
- No longer reads a Cyrix register that TI's 486SXL and SXLC don't have. The chipset gets it instead,
  and some boards hang. The new option `NC` leaves out all checks of Cyrix CPU and chipset registers
- A 386SX is no longer called a 386DX
- A Core 2 is no longer taken for a Pentium III, which gave an E8400 700 MHz, x 7.0 and Slot 1
- The memory test shows the L2 cache of a Core 2 with 3, 4 or 6 MB
- The processor bar has marks for a Pentium 4 2800, Athlon 64 3200+ and FX-57, Core 2 Duo E8400, Core i7-980X,
  i7-2600K and i7-4790K, Pentium G3220, and a scale to 22,400. It is no longer full for everything from an index of 2,680 on
- Memory and cache speeds from 42 GB/s on, as of a Core i7, no longer wrap round to a wrong small number
- Long processor names stay in their box: "Dual Core" and the like go, and if that isn't enough the clock, which is two lines below
- An Athlon's multiplier is no longer read 8 too high (14.0 for 6.0), which gave a bus clock no
  Athlon has
- Clock multiplier for chips without a time stamp counter; `x~` means estimated
- More cache sizes, and the L1 state of 486-class chips: WT, WB or off
- FDIV and F00F bug detection instead of Y2K bug detection
- Warning when a memory manager such as EMM386 is running

## Mainboard

- Estimated ISA, PCI and AGP bus clocks, shown only for a bus the board has.
  On Intel's Pentium boards (PIIX, PIIX3, PIIX4) and ALi's (M1533, M1543)
  the ISA clock is worked out from the chipset's setting: `~`
- Write speed of video memory in mode 13h, Mode X and VESA mode 101h
- "L2" is now only for caches in the processor package
- "MB Cache" is used for cache on the system board
- Memory timing for ROMs and caches
- Chipset names for 386 and 486 boards without PCI
- The mainboard's ID on EISA boards
- ROM list: segment, size and access time
- The BIOS line is no longer missing with MR BIOS, and Flex BIOS is recognised

## Memory test

- Comes after the memory graph and is optional, like the drive test
- Shows a live map of memory while it runs, with address, speed and time left
- Marks memory that is slower than the rest or not cached, and lists each range
- A fault is shown with its address range

## Disk controller

- Try to identify the main storage controller: PCI IDE or SCSI, a named VL-bus chip,
  VLB IDE or Legacy IDE
- Controllers are labelled by kind: `IDE HBA1`, `SATA HBA1`, `SCSI HBA1`, or `Other HBA1` for RAID, NVMe and
  unknown ones. The report lists them all
- ISA Plug and Play SCSI and IDE cards get the name they give themselves
- VL-bus IDE chips of 386 and 486 boards are identified, but not on EISA boards, where the check could
  write to a card's registers
- A drive on a card whose BIOS stops at 504 MB is no longer listed twice, and Promise's caching
  cards are named, if they put their name before the drive's
- A Promise DC420 no longer hangs in the search for a second drive
- ISA and VL-bus video cards are named from their video BIOS: the chip, its family or its maker, as
  far as the BIOS says. The chip's registers are not touched
- Video memory size is rounded up to a power of 2. Some BIOSes say 768 KB for a card with 1 MB

## Disk tests

- ATA timing: register access, command time, raw 16-bit and 32-bit PIO data. Drives that say they don't
  spin are timed with real sector reads, others with their identification data
- No seek tests for a drive that says it doesn't spin. Before, only a very fast answer to a seek
  gave it away. A flash drive tested first no longer turns them off for the next drive
- New read tests: 1, 8 and 63 sectors at a time, and random 4 KB
- Changed the quick test to do a fixed number of samples so that quick tests on large
  storage devices are not slow tests
- Verify and linear read speeds that mean nothing are shown as "Invalid"
- Drive index uses the linear read speed instead of verify so scores are lower than before
- Drive index > 10,000 is no longer cut off
- The drive bar has larger scales, up to an index of 1,000,000, with estimated limits of UDMA33, UDMA66, 33 MHz PCI, SATA150 and SATA300
- Some drives' PIO mode was shown one too high
- More drives are matched to their IDE port, and so get a name and ATA times

## Screen

- One line per drive, up to 4 drives
- The drive window shows RPM, cache, and supported PIO and UDMA modes
- Speeds above 9999 KB/s are in MB/s
- Updated spelling & grammar on several messages

## Results

- The new option `DEBUG` shows a code at the top right, and on port 80h, before each step, to find
  out where a system hangs. [The list of codes](debug.md)
- Emulators and virtual machines are named, or marked "possible" by their memory timing
- `Q` shows a QR code with the full results; it opens them on dbcc.net. It has a CRC-32,
  81 points a memory curve and up to 100 a disk graph. Serial numbers and the names of
  computer and user are left out
- `R` writes the text report and the PCX picture as before, with a new part,
  "Additional Tests", and the QR code's text at the end
- The report menu comes back after a report, and says that ESC exits

## Source

- Converted from TASM to NASM; the new tests are in C (Open Watcom)
