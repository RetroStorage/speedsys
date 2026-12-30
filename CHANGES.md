# SPEEDSYS 4.80 beta 1: changes since 4.79

A modified version of Vladimir Afanasiev's System Speed Test, December 2026, GNU GPL.
The original source in [src/](src/) is unchanged. The program is
[bin/SPEEDSYS.EXE](bin/SPEEDSYS.EXE), its source is in [nasm/](nasm/). [nasm/README.md](nasm/README.md) explains each
change, how to build it, and what was tested on which machines.

## Processor

- Correct names for many more chips up to 2010: Cyrix and TI chips for 386 sockets,
  IBM 386SLC, 486SLC2 and Blue Lightning, NexGen, UMC U5, Geode, Intel DX4WB and
  Pentium OverDrive, 6x86MX and M II
- A 386SX is no longer called a 386DX
- Clock multiplier for chips without a time stamp counter; `x~` means worked out
- More cache sizes, and the L1 state of 486-class chips: WT, WB or off
- FDIV and F00F bug detection
- Warning when a memory manager such as EMM386 is running

## Mainboard

- ISA bus clock, measured
- MB Cache: size, WB or WT, access times of cache and memory. "L2" is now only a
  cache in the processor
- Chipset names for 386 and 486 boards without PCI
- ROM list: segment, size and access time
- The BIOS line is no longer missing with MR BIOS, and Flex BIOS is recognised
- The Year 2000 check is gone

## Disk controller

- `Storage Ctrl`: what the boot drive is on. PCI IDE or SCSI, a named VL-bus chip,
  `VLB IDE` or `Legacy IDE`
- VL-bus IDE chips of 386 and 486 boards are identified
- A Promise DC420 no longer hangs in the search for a second drive

## Disk tests

- ATA timing: register access, command time, 16-bit and 32-bit data
- PIO mode estimated from the measured timing
- New read tests: 1, 8 and 63 sectors at a time, and random 4 KB
- The quick test takes about as long on a large drive as on a small one
- Verify and linear read speeds that mean nothing are shown as "Invalid"
- The drive index uses the linear read speed, not verify. **Scores are lower than in
  older versions and don't compare with them**
- An index of 10,000 or more is no longer cut off
- Some drives' PIO mode was shown one too high
- More drives are matched to their IDE port, and so get a name and ATA times

## Screen

- One line a drive, so that four fit, with the values lined up
- The drive window shows RPM, cache, and supported PIO and UDMA modes
- Speeds above 9999 KB/s are in MB/s
- Spelling and grammar of several messages

## Results

- `Q` shows a QR code with the full results; it opens them on dbcc.net. It has a CRC-32,
  81 points a memory curve and up to 100 a disk graph. Serial numbers and the names of
  computer and user are left out
- `R` writes the text report and the PCX picture as before, with a new part,
  "Additional Tests", and the QR code's text at the end
- The report menu comes back after a report, and says that ESC exits

## Source

- Converted from TASM to NASM; the new tests are in C (Open Watcom)

## Not yet confirmed on real hardware

The DC420 fix, `Storage Ctrl` and Flex BIOS detection have only run in the 86Box
emulator. Many of the rarer processors were only checked with made-up ID values.
