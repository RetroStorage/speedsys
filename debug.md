# SPEEDSYS: the DEBUG option

If SPEEDSYS hangs, start it as `SPEEDSYS DEBUG`. Before each step it shows two yellow hexadecimal numbers
at the top right: the code, and below it a detail. When it hangs, take a photo of the screen or write
both numbers down, and report them.

- They name the step it hung in, or something right after it that has no code of its own.
- The code also goes to port 80h, for a POST card. The chipset and VL-bus checks (34, 47, 50 to 55) use
  that port themselves, so there only the screen counts.
- Code 0B changes the video mode, so its second and third time are only on the POST card.
- Nothing is shown while something is timed.

## Start

| Code | Step | Detail |
|---|---|---|
| 01 | A 386 or later was found | |
| 02 | CPUID | |
| 03 | Memory size | |
| 04 | A20 and 4 GB segment limits | |
| 05 | CD and SMARTDRV drivers, command line | |
| 06 | PCI BIOS | |
| 07 | List of the PCI devices | |
| 08 | Ports of the PCI IDE controllers | |
| 09 | Data from Windows | |
| 0A | Video memory speed | |
| 0B | Video memory write speed | 00 mode 13h, 01 Mode X, 02 VESA mode 101h |

## Processor, memory and drives

| Code | Step | Detail |
|---|---|---|
| 10 | CPU clock | |
| 11 | Memory speed | |
| 12 | Clock by the time stamp counter | |
| 13 | Model specific registers | the last two digits of the register's number |
| 14 | Plug and Play BIOS | |
| 15 | ISA cards the Plug and Play BIOS knows | |
| 16 | What the Plug and Play BIOS says about the CPU | |
| 17 | SPD data of the memory modules | |
| 18 | Drives on the IDE ports | 00 to 07: primary master, primary slave, secondary master... |
| 19 | The BIOS's maker | |
| 1A | ISA Plug and Play cards | |
| 1B | CPU type and name | |
| 1C | CPU clock for the screen | |
| 20 | CPU with CPUID | |
| 21 | CPU without CPUID: IBM's registers | |
| 22 | CPU without CPUID: NexGen, and how DIV sets the flags | |
| 24 | Test register TR4, as TI's 486SXL has it | |
| 25 | Cyrix's registers, ports 22h and 23h | the register |
| 26 | FDIV bug | |
| 27 | State of the L1 cache | |
| 28 | CPU clock from ADD | |
| 2C | A20 and 4 GB limits again | |

## Mainboard, video and controllers

| Code | Step | Detail |
|---|---|---|
| 30 | ISA clock | |
| 31 | PCI and AGP clocks | |
| 32 | Mainboard cache | |
| 33 | ROMs | |
| 34 | VL-bus IDE chips | which one, see below |
| 35 | Text for the boxes | |
| 40 | Memory type | |
| 41 | Video card | |
| 42 | VESA BIOS and the rest of the video box | |
| 43 | BIOS hard drives | FF: how many there are; then the drive, from 00 |
| 44 | Names of the IDE drives | |
| 46 | Chipset, by PCI | |
| 47 | Chipset of a board from before PCI | |
| 48 | Mainboard's name | |
| 49 | BIOS date | |
| 4A | DOS version | |
| 4B | Controllers | |
| 4C | Notes and ROMs | |
| 4F | All found; the memory graph is next | |
| 50 | Chipset registers, ports 22h and 24h | the register |
| 51 | Chipset registers, ports 22h and 23h | the register |
| 52 | Chipset registers, ports A8h and A9h | the register |
| 53 | Chipset registers, ports ECh and EDh | the register |
| 54 | Chipset registers, ports F2h and F3h | the register |
| 55 | Chipset registers, ports 1EDh and 1EFh | the register |

50 to 55 come after 47.

## Drive test

| Code | Step |
|---|---|
| 60 | ATA: the drive's identification |
| 61 | ATA: registers |
| 62 | ATA: 16-bit data |
| 63 | ATA: 32-bit data |
| 64 | ATA: commands |
| 65 | Reads of 1, 8 and 63 sectors, and random ones |
| 66 | Done |

## Details of code 34

| Detail | Chip |
|---|---|
| 01 | QDI QD6500, QD6580 |
| 03 | Appian ADI/2, Adaptec AIC-25PC10 |
| 05 | VIA VT83C461 |
| 06 | VIA VT82C496G |
| 07 | CMD PCI-0640 |
| 08 | Dataworld ADD2 |
| 09 | UMC UM8672F |
| 0A | Lion3+ |
| 0B | OPTi 82C611 |
| 0C | Promise PDC20230C, PDC20630 |
| 0E | Opus VIC |
| 0F | Winbond W83759A |
| 10 | ATronics 2015PL |
| 11 | SiS 85C407 |

[Download](download.md) | [What is new](CHANGES.md)
