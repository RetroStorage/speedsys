%define BOXMAX  3500       ; bytes for the text of the boxes on the left
%define MSGWIDE 356        ; the message window's inside
%define DRVGAP  8          ; the drive bar's box is this much lower than its text rows, as in speedsys.asm
%define CPUBAR  357        ; the top of the processor's bar, as in speedsys.asm
; Converted from src/AVVLIB.ASM (TASM Ideal mode) by tools/ideal2nasm.pl
          cpu 686
          bits 16
%macro FARLOOP 2
          %1 %%take
          jmp short %%skip
%%take:   jmp near %2
%%skip:
%endmacro
; NewLib Ver 1.39 Coded by Vladimir Afanasiev 24-Jun-2003
                                        ; For SST Compressing Versions

ASCnull            equ 0
%define mkm 250,'m'

SEGMENT Dseg public class=DATA align=256

          extern MultiTask,ReportDataSeg,CounterRepBuf,RepStrCounter
          extern FileHandle,EndProgram,SkaleProc
          extern BrandID,IntelExtendedModel,CPUstepping,CPUmodel,CPUfamily
          extern CPUtype,RegEDXCPUIDlevel2,ClockRatio
          extern DataCacheL1,CacheL1,CacheL2,CacheL3
          extern SPDSocket,BaseAdrSMBus,NumByteSPD,IntelExtendedFamily
          extern IntelProcessor,CorrectFrec,NumberPCIBus

          global MesHelp,BIOSVendors

                   db 13,10,'Needed sources? Email me! ',0xE2,0xAE,0xAB,0xEC,0xAA,0xAE,' ',0xE1,' ',0xAA,0xAE,0xAD,0xAA,0xE0,0xA5,0xE2,0xAD,0xEB,0xAC,0xA8,' ',0xA2,0xAE,0xAF,0xE0,0xAE,0xE1,0xA0,0xAC,0xA8,'!',13,10,13,10
MesHelp            db 13,10,10,'Usage: SPEEDSYS {[<HD[drive#] [WT]> or <CD[drive#]>] [T#] [SM] [SP] [L]'
                   db 13,10,'                 [SP] [L] [PCX:filename] [<REP:filename> or <R>]'
                   db 13,10,'                 [DI13E] [DIDEC] [DSPDR] [NC] [DEBUG]}'
                   db 13,10,'                 {[BIOS]} {[CLCMOS]} {[ERHDD drive#]}'
                   db 13,10,'Where:'
                   db 13,10,'       HD          : Directly start Hard Drive benchmarking.'
                   db 13,10,'       CD          : Directly start CD Drive benchmarking.'
                   db 13,10,'       drive#      : Number of drive to test, 0(default), 1, 2, etc.'
                   db 13,10,'       T#          : Type of HD/CD Drive test.'
                   db 13,10,'                     T1(default) - Fast Test.'
                   db 13,10,'                     T2 - Full Test'
                   db 13,10,'       WT          : Perform HDD write speed testing (destructive!).'
                   db 13,10,'       SM          : Skip memory benchmark.'
                   db 13,10,'       SP          : Skip ISA/PnP devices detection.'
                   db 13,10,'       L           : Run the memory test without asking, in a loop.'
                   db 13,10,'       PCX:filename: After tests save screen image into PCX file.'
                   db 13,10,'       REP:filename: After tests create text report file.'
                   db 13,10,'       R           : Automatically create report and exit.'
                   db 13,10,'       NC          : No checks of Cyrix CPU and chipset registers.'
                   db 13,10,'       DEBUG       : Show a code for each step, for a system that hangs.'
                   db 13,10,'       DI13E       : Disable support for hard drives larger than 8.4GB.'
                   db 13,10,'       EI13E       : Force testing HDD < 8.4GB through INT13 Extentions.'
                   db 13,10,'       DIDEC       : Disable support for add-on PCI IDE controllers.'
                   db 13,10,'       DSPDR       : Disable reading SPD (memory type detection).'
                                        ;          DB 13,10,   '       D21AA       : Disable 2:1 antialiasing for some graphics.'
                   db 13,10,'       BIOS        : Dump system BIOS into file.'
                   db 13,10,'       CLCMOS      : Clear CMOS.'
                   db 13,10,'       ERHDD       : Erase first 128 sectors of Hard Drive.$'

BIOSVendors        db 'Award Software, Inc.',0
                   db 'American Megatrends, Inc.',0
                   db 'Phoenix Technologies, Ltd.',0
                   db 'SystemSoft Corporation',0
                   db 'AST Research, Inc.',0
                   db 'Toshiba America, Inc.',0
                   db 'Toshiba Corporation',0
                   db 'NEC Technologies, Inc.',0
                   db 'Acer Incorporated',0
                   db 'Acer America Corporation',0
                   db 'Dell Computer Corporation',0
                   db 'Elitegroup Computer Systems',0
                   db 'Gateway 2000',0
                   db 'Micron Electronics, Inc.',0
                   db 'Packard Bell',0
                   db 'IBM Corporation',0
                   db 'Iwill Corporation',0
                   db 'Intel Corporation',0
                   db 'Siemens Nixdorf',0
                   db 'Microid Research, Inc.',0
                   db 'Compaq Computer Corporation',0,1

Mes1738            db 17,3+8,0
CPUam5x86133       db 18,'Am5x86-133',0
CPUi386dx40        db 18,'386DX-40',0
CPUi486dx250       db 18,'i486DX2-50',0
CPUp54c133         db 18,'Pentium-133',0
CPUp55c233         db 18,'P55C-233',0
CPUp6200           db 18,'P6-200',0
CPUMII233          db 18,'Cx6x86-233',0
CPUpII233          db 18,'PentiumII-233',0
CPUCeleron333      db 18,'Celeron-333',0
CPUCeleron500      db 18,'Celeron-500',0
CPUCeleron1200     db 18,'Celeron-1200',0
CPUpII300          db 18,'PentiumII-300',0
CPUpII400          db 18,'PentiumII-400',0
CPUpII450          db 18,'PentiumII-450',0
CPUK62266          db 18,'K6-2-266',0
CPUK63500          db 18,'K6-III-500',0
CPUAthlon600       db 18,'Athlon-600',0
CPUpIII933         db 18,'PentiumIII-933',0
CPUAthlon800       db 18,'Athlon-800',0
CPUAthlon1400      db 18,'Athlon-1400',0
CPUCore2E8400      db 18,'Core2-E8400',0
CPUP42800          db 18,'P4-2800',0
CPUA643200         db 18,'Athlon64-3200+',0
CPUA64FX57         db 18,'Athlon64-FX57',0
CPUi7980X          db 18,'i7-980X',0
CPUi72600K         db 18,'i7-2600K',0
CPUG3220           db 18,'Pentium G3220',0
CPUi74790K         db 18,'i7-4790K',0
CPUP42400          db 18,'P4-2400',0

HDDWDC21600        db 18,'WDCAC31600H(1.51',32,31,'GB)',30,0
HDDQFBEX32Asm      db 18,31,'QFB EX3.2A(3',32,31,'GB)',30,0
HDDQFBSE3530       db 18,'QFB SE3.2A(3.00',32,31,'GB)',30,0
HDDQFBEL51A        db 18,'QFB EL5.1A(4.76',32,31,'GB)',30,0
HDDQFBLCT10        db 18,'QFB lct10(13.99',32,31,'GB)',30,0
HDDQFBLCT1507      db 18,'QFB lct15 07',0
HDDQFBLM957        db 18,'QFB LM(9.57',32,31,'GB)',30,0
HDDIBMDTLA307030   db 18,'IBM DTLA 307030(28.63',32,31,'GB)',30,0
HDDMPE3064AT       db 18,'MPE3064AT(6.04',32,31,'GB)',30,0
HDDST3491A         db 18,'ST3491(407',32,31,'MB)',30,0
HDDST32122A        db 18,'ST32122A(1.96',32,31,'GB)',30,0
HDDMPA3026         db 18,'MPA3026ATU(2.43',32,31,'GB)',30,0
HDDSHD3062A        db 18,'SHD3062(115',32,31,'MB)',30,0
HDDPLS31274A       db 18,'PLS31274A(1.18',32,31,'GB)',30,0
HDDMaxtor90651U2   db 18,'Maxtor 90651U2(6.00',32,31,'GB)',30,0
HDDMaxtor6L040J2   db 18,'Maxtor D740X(37.28',32,31,'GB)',30,0
HDDSkales          dw 1,4,8,32,320,2857
HDDLimit33         db 18,'UDMA33 Limit',0             ; estimates, see README.md
HDDLimit66         db 18,'UDMA66 Limit',0
HDDLimitPCI        db 18,'33MHz PCI Limit',0
HDDLimit150        db 18,'SATA150 Limit',0
HDDLimit300        db 18,'SATA300 Limit',0

CDP584             db 18,'Matsushita CR-584 12X',0
HPCDW7100          db 18,'HP CD-WR+7200 6X',0
TEAC540E           db 18,'TEAC CD-540E 40Xmax',0
CDP585             db 18,'Matsushita CR-585 24Xmax',0
CD2421E            db 18,'Creative CD2421E 24Xmax',0
SonyCDU311         db 18,'SONY CDU311 8X',0
LG8400B            db 18,'LG CDR-8400B 40Xmax',0
SamSCR830          db 18,'Samsung SCR-830 8X',0
SamSCR630          db 18,'Samsung630 4X',0
SonyCDU701         db 18,'SONY CDU701 32Xmax',0
SonyCDU4821        db 18,'SONY CDU4821 48Xmax',0
AsusCDS450A        db 18,'ASUS CD-S450/A 45Xmax',0

MesAMDP24          db 'P24 (0.50',mkm,')',0
MesAMDP24C         db 'P24C (0.50',mkm,')',0
MesAMDX5           db 'X5 (0.35',mkm,')',0
MesAMDSSA5         db 'SSA5 (0.5-0.35',mkm,')',0
MesAMD5k86         db '5k86 (0.35',mkm,')',0
MesAMDK6030        db 'K6 (0.30',mkm,')',0
MesAMDK6025        db 'LittleFoot(0.25',mkm,')',0
MesAMDChomper      db 'Chomper (0.25',mkm,')',0
MesAMDChomperXT    db 'ChomperXT (0.25',mkm,')',0
MesAMDSharptooth   db 'Sharptooth(0.25',mkm,')',0
MesAMDk63plus      db 'Sharptooth(0.18',mkm,')',0
MesAMDK7ES         db 'K7ES Argon(0.25',mkm,')',0
MesAMDK7           db 'K7 Argon (0.25',mkm,')',0
MesAMDK75          db 'K75 Argon (0.18',mkm,')',0
MesAMDSpitfire     db 'Spitfire (0.18',mkm,')',0
MesAMDMorgan       db 'Morgan (0.18',mkm,')',0
MesAMDThunderbird  db 'Thunderbird (0.18)',0
MesAMDPalomino     db 'Palomino (0.18',mkm,')',0
MesAMDThoroughbred db 'Thoroughbred(0.13)',0
MesAMDBarton       db 'Barton (0.13',mkm,')',0
MesAMDSledgeHammer db 'SledgeHammer(0.13)',0

MesIntelP4100      db 'P4 (1.00',mkm,')',0
MesIntelP4080      db 'P4 (0.80',mkm,')',0
MesIntelP4S        db 'P4S (1.00',mkm,')',0
MesIntelP24        db 'P24 (0.80',mkm,')',0
MesIntelP23        db 'P23 (0.80',mkm,')',0
MesIntelP24C       db 'P24C (0.60',mkm,')',0
MesIntelP5         db 'P5 (0.80',mkm,')',0
MesIntelP54C       db 'P54C (0.35',mkm,')',0
MesIntelP24T       db 'P24T (0.60-0.35',mkm,')',0
MesIntelP55C       db 'P55C (0.28',mkm,')',0
MesIntelTilamook   db 'Tilamook (0.25',mkm,')',0
MesIntelP6         db 'P6 (0.50',mkm,')',0
MesIntelP6035      db 'P6 (0.50-0.35',mkm,')',0
MesIntelKlamath    db 'Klamath (0.35',mkm,')',0
MesIntelP6T        db 'P6T (0.25',mkm,')',0
MesIntelCovington  db 'Covington (0.25',mkm,')',0
MesIntelDeshutes   db 'Deshutes (0.25',mkm,')',0
MesIntelMendocino  db 'Mendocino (0.25',mkm,')',0
MesIntelDixon      db 'Dixon (0.25',mkm,')',0
MesIntelKatmai     db 'Katmai (0.25',mkm,')',0
MesIntelTanner     db 'Tanner (0.25',mkm,')',0
MesIntelCoppermine db 'Coppermine(0.18',mkm,')',0
MesIntelCascades   db 'Cascades (0.18',mkm,')',0
MesIntelCascadesA  db 'Cascades? (0.18',mkm,')',0
MesIntelTualatin   db 'Tualatin (0.13',mkm,')',0
MesIntelMerced     db 'Merced (0.18 ',mkm,')',0
MesIntelWillamette db 'Willamette(0.18',mkm,')',0
MesIntelNorthwood  db 'Northwood (0.13',mkm,')',0
MesIntelMcKinley   db 'McKinley (0.13 ',mkm,')',0
MesIntelPrescott   db 'Prescott (0.09 ',mkm,')',0

MesCyrixM1SC       db 'M1sc (0.65',mkm,')',0
MesCyrixGX86       db 'GX86 (0.65',mkm,')',0
MesCyrixM1         db 'M1/1L(0.65-0.35',mkm,')',0
MesCyrixM2         db 'M2 (0.35-0.25',mkm,')',0
MesCyrixIIIJoshua  db 'Joshua (0.18',mkm,')',0
MesCyrixIIISamuel  db 'Samuel (0.18',mkm,')',0
MesCyrixIIISamuel2 db 'Samuel 2 (0.15',mkm,')',0
MesCyrixIIIEzra    db 'Ezra (0.15',mkm,')',0
MesCyrixIIIEzraT   db 'Ezra-T (0.15',mkm,')',0
MesCyrixIIINehemiah db 'Nehemiah (0.13',mkm,')',0

MesIDTC6           db 'C6 (0.35',mkm,')',0
MesIDTW2           db 'W2 (0.35-0.25',mkm,')',0
MesIDTW3           db 'W3 (0.25',mkm,')',0

MesRiseMP6         db 'mP6 (0.25',mkm,')',0
MesRiseMP6018      db 'mP6 (0.18',mkm,')',0

Sign               dw 050Ah
Encod              db 1
BitPix             db 1
Left               dw 0
Top                dw 0
WidthX             dw 639
HeightY            dw 479
hRes               dw 640
vRes               dw 480
Pal                times 48 db 0
vMode              db 0
nPlanes            db 4
bplin              dw 80
PalInfo            dw 1
shRes              dw 0
svRes              dw 0
xtra               times 54 db 0

                                        ;         PUBLIC MemManufacturerB1,MemManufacturerB2,MemManufacturerB3,MemManufacturerB4
                                        ;         PUBLIC MemManufacturerB5,MemManufacturerB6,MemManufacturerB7,MemManufacturerB8
          global MemManufacturerList

MemManufacturerList dw MemManufacturerB1,MemManufacturerB2
                   dw MemManufacturerB3,MemManufacturerB4
                   dw MemManufacturerB5,MemManufacturerB6
                   dw MemManufacturerB7,MemManufacturerB8

MemManufacturerB1  db 001h,'AMD',0
                   db 002h,'AMI',0
                   db 083h,'Fairchild',0
                   db 004h,'Fujitsu',0
                   db 085h,'GTE',0
                   db 086h,'Harris',0
                   db 007h,'Hitachi',0
                   db 008h,'Inmos',0
                   db 089h,'Intel',0
                   db 08Ah,'I.T.T.',0
                   db 00Bh,'Intersil',0
                   db 08Ch,'Monolithic',0
                   db 00Dh,'Mostek',0
                   db 00Eh,'Motorola',0
                   db 08Fh,'National',0
                   db 010h,'NEC',0
                   db 091h,'RCA',0
                   db 092h,'Raytheon',0
                   db 013h,'Conexant',0
                   db 094h,'Seeq',0
                   db 015h,'Philips',0
                   db 016h,'Synertek',0
                   db 097h,'TI',0
                   db 098h,'Toshiba',0
                   db 019h,'Xicor',0
                   db 01Ah,'Zilog',0
                   db 09Bh,'Eurotechnique',0
                   db 01Ch,'Mitsubishi',0
                   db 09Dh,'Lucent (AT&T)',0
                   db 09Eh,'Exel',0
                   db 01Fh,'Atmel',0
                   db 020h,'SGS/Thomson',0
                   db 0A1h,'Lattice',0
                   db 0A2h,'NCR',0
                   db 023h,'Wafer Scale',0
                   db 0A4h,'IBM',0
                   db 025h,'Tristar',0
                   db 026h,'Visic',0
                   db 0A7h,'Intl. CMOS',0
                   db 0A8h,'SSSI',0
                   db 029h,'Microchip',0
                   db 02Ah,'Ricoh',0
                   db 0ABh,'VLSI',0
                   db 02Ch,'Micron',0
                   db 0ADh,'Hyundai',0
                   db 0AEh,'OKI',0
                   db 02Fh,'ACTEL',0
                   db 0B0h,'Sharp',0
                   db 031h,'Catalyst',0
                   db 032h,'Panasonic',0
                   db 0B3h,'IDT',0
                   db 034h,'Cypress',0
                   db 0B5h,'DEC',0
                   db 0B6h,'LSI Logic',0
                   db 037h,'Plessey',0
                   db 038h,'UTMC',0
                   db 0B9h,'Thinking',0
                   db 0BAh,'Thomson',0
                   db 03Bh,'Int. CMOS',0
                   db 0BCh,'Honeywell',0
                   db 03Dh,'Tektronix',0
                   db 03Eh,'Sun',0
                   db 0BFh,'SST',0
                   db 040h,'Mosel Vitelic',0
                   db 0C1h,'Infineon(Siemens)',0
                   db 0C2h,'Macronix',0
                   db 043h,'Xerox',0
                   db 0C4h,'Plus Logic',0
                   db 045h,'SunDisk',0
                   db 046h,'Elan Circuit',0
                   db 0C7h,'Euro Silicon',0
                   db 0C8h,'Apple',0
                   db 0C9h,'Xilinx',0
                   db 04Ah,'Compaq',0
                   db 0CBh,'PE',0
                   db 04Ch,'SCI',0
                   db 0CDh,'Seiko',0
                   db 0CEh,'Samsung',0
                   db 04Fh,'I3 Design',0
                   db 0D0h,'Klic',0
                   db 051h,'Crosspoint',0
                   db 052h,'Alliance',0
                   db 0D3h,'Tandem',0
                   db 054h,'HP',0
                   db 0D5h,'IS',0
                   db 0D6h,'Brooktree',0
                   db 057h,'New Media',0
                   db 058h,'MHS',0
                   db 0D9h,'Performance',0
                   db 0DAh,'Winbond',0
                   db 05Bh,'Kawasaki',0
                   db 0DCh,'Bright Micro',0
                   db 05Dh,'TECMAR',0
                   db 05Eh,'Exar',0
                   db 0DFh,'PCMCIA',0
                   db 0E0h,'LG',0
                   db 061h,'Northern',0
                   db 062h,'Sanyo',0
                   db 0E3h,'Array',0
                   db 064h,'Crystal',0
                   db 0E5h,'Analog Devices',0
                   db 0E6h,'PMC-Sierra',0
                   db 067h,'Asparix',0
                   db 068h,'Convex',0
                   db 0E9h,'Quality',0
                   db 0EAh,'Nimbus',0
                   db 06Bh,'Transwitch',0
                   db 0ECh,'ITTI',0
                   db 06Dh,'Cannon',0
                   db 06Eh,'Altera',0
                   db 0EFh,'NEXCOM',0
                   db 070h,'QUALCOMM',0
                   db 0F1h,'Sony',0
                   db 0F2h,'Cray',0
                   db 073h,'AMS',0
                   db 0F4h,'Vitesse',0
                   db 075h,'Aster',0
                   db 076h,'Bay Networks',0
                   db 0F7h,'Zentrum',0
                   db 0F8h,'TRW',0
                   db 079h,'Thesys',0
                   db 07Ah,'Solbourne',0
                   db 0FBh,'Allied-Signal',0
                   db 07Ch,'Dialog',0
                   db 0FDh,'Media Vision',0
                   db 0FEh,'Level One',0
                   db 0FFh,'Unknown B1 ',0

MemManufacturerB2  db 001h,'Cirrus Logic',0
                   db 002h,'National',0
                   db 083h,'ILC',0
                   db 004h,'Alcatel',0
                   db 085h,'Micro Linear',0
                   db 086h,'Univ. of NC',0
                   db 007h,'JTAG',0
                   db 008h,'Loral',0
                   db 089h,'Nchip',0
                   db 08Ah,'Galileo',0
                   db 00Bh,'Bestlink',0
                   db 08Ch,'Graychip',0
                   db 00Dh,'GENNUM',0
                   db 00Eh,'VideoLogic',0
                   db 08Fh,'Robert Bosch',0
                   db 010h,'Chip Express',0
                   db 091h,'DATARAM',0
                   db 092h,'UMC',0
                   db 013h,'TCSI',0
                   db 094h,'Smart Modular',0
                   db 015h,'HA',0
                   db 016h,'Lanstar',0
                   db 097h,'Qlogic',0
                   db 098h,'Kingston',0
                   db 019h,'Music',0
                   db 01Ah,'Ericsson',0
                   db 09Bh,'SpaSE',0
                   db 01Ch,'Eon Silicon',0
                   db 09Dh,'PMC',0
                   db 09Eh,'DoD',0
                   db 01Fh,'IMT',0
                   db 020h,'Corollary',0
                   db 0A1h,'Dallas',0
                   db 0A2h,'Omnivision',0
                   db 023h,'EIV',0
                   db 0A4h,'NW',0
                   db 025h,'Mitel',0
                   db 026h,'Clearpoint',0
                   db 0A7h,'Cabletron',0
                   db 0A8h,'Simple',0
                   db 029h,'Vanguard',0
                   db 02Ah,'Hagiwara',0
                   db 0ABh,'Vantis',0
                   db 02Ch,'Celestica',0
                   db 0ADh,'Century',0
                   db 0AEh,'Hal',0
                   db 02Fh,'Rohm',0
                   db 0B0h,'Juniper',0
                   db 031h,'LSP',0
                   db 032h,'EMS',0
                   db 0B3h,'Tundra',0
                   db 034h,'Adaptec',0
                   db 0B5h,'LightSpeed',0
                   db 0B6h,'ZSP',0
                   db 037h,'AMIC',0
                   db 038h,'Adobe Systems',0
                   db 0B9h,'Dynachip',0
                   db 0BAh,'PNY',0
                   db 03Bh,'Newport',0
                   db 0BCh,'MMC Networks',0
                   db 03Dh,'T Square',0
                   db 03Eh,'Seiko Epson',0
                   db 0BFh,'Broadcom',0
                   db 040h,'Viking',0
                   db 0C1h,'V3',0
                   db 0C2h,'Orbit',0
                   db 043h,'Suwa',0
                   db 0C4h,'Transmeta',0
                   db 045h,'Micron CMS',0
                   db 046h,'American Comp.',0
                   db 0C7h,'Enhance 3000',0
                   db 0C8h,'Tower',0
                   db 049h,'CPU Design',0
                   db 04Ah,'Price Point',0
                   db 0CBh,'MIP',0
                   db 04Ch,'Tellabs',0
                   db 0CDh,'Centaur',0
                   db 0CEh,'Unigen',0
                   db 04Fh,'Transcend Info',0
                   db 0D0h,'MCT',0
                   db 051h,'CKD',0
                   db 052h,'Capital',0
                   db 0D3h,'Aica Kogyo',0
                   db 054h,'Linvex',0
                   db 0D5h,'MSC Vertriebs',0
                   db 0D6h,'AKM',0
                   db 057h,'Dynamem',0
                   db 058h,'NERA ASA',0
                   db 0D9h,'GSI',0
                   db 0DAh,'C Memory',0
                   db 05Bh,'Acorn',0
                   db 0DCh,'Lara',0
                   db 05Dh,'Oak',0
                   db 05Eh,'Itec Memory',0
                   db 0DFh,'Tanisys',0
                   db 0E0h,'Truevision',0
                   db 061h,'Wintec',0
                   db 062h,'Super PC',0
                   db 0E3h,'MGV Memory',0
                   db 064h,'Galvantech',0
                   db 0E5h,'Gadzoox',0
                   db 0E6h,'MDC',0
                   db 067h,'GateField',0
                   db 068h,'IMS',0
                   db 0E9h,'Triscend',0
                   db 0EAh,'XaQti',0
                   db 06Bh,'Goldenram',0
                   db 0ECh,'Clear Logic',0
                   db 06Dh,'Cimaron',0
                   db 06Eh,'NPNX',0
                   db 0EFh,'Advantage',0
                   db 070h,'AMCC',0
                   db 0F1h,'LeCroy',0
                   db 0F2h,'Yamaha',0
                   db 073h,'DM',0
                   db 0F4h,'NetLogic',0
                   db 075h,'MIMOS',0
                   db 076h,'AF',0
                   db 0F7h,'BFGD',0
                   db 0F8h,'Epigram',0
                   db 079h,'Acbel',0
                   db 07Ah,'Apacer',0
                   db 0FBh,'Admor',0
                   db 07Ch,'FOXCONN',0
                   db 0FDh,'Quadratics',0
                   db 0FEh,'3COM',0
                   db 0FFh,'Unknown B2 ',0

MemManufacturerB3  db 001h,'Camintonn',0
                   db 002h,'ISOA',0
                   db 083h,'Agate',0
                   db 004h,'ADMtek',0
                   db 085h,'HYPERTEC',0
                   db 086h,'Adhoc',0
                   db 007h,'MOSAID',0
                   db 008h,'Ardent',0
                   db 089h,'Switchcore',0
                   db 08Ah,'Cisco Systems',0
                   db 00Bh,'Allayer',0
                   db 08Ch,'Wichmann WorkX',0
                   db 00Dh,'Oasis',0
                   db 00Eh,'Novanet',0
                   db 08Fh,'E-M Solutions',0
                   db 010h,'Power General',0
                   db 091h,'Advanced Hardware',0
                   db 092h,'Inova',0
                   db 013h,'Telocity',0
                   db 094h,'Delkin',0
                   db 015h,'Symagery',0
                   db 016h,'C-Port',0
                   db 097h,'SiberCore',0
                   db 098h,'Southland',0
                   db 019h,'Malleable',0
                   db 01Ah,'Kendin',0
                   db 09Bh,'Great Tech',0
                   db 01Ch,'Sanmina',0
                   db 09Dh,'HADCO',0
                   db 09Eh,'Corsair',0
                   db 01Fh,'Actrans System',0
                   db 020h,'ALPHA Tech',0
                   db 0A1h,'Cygnal',0
                   db 0A2h,'Artesyn Tech',0
                   db 023h,'Align',0
                   db 0A4h,'Peregrine',0
                   db 025h,'Chameleon',0
                   db 026h,'Aplus Flash',0
                   db 0A7h,'MIPS Tech',0
                   db 0A8h,'Chrysalis',0
                   db 029h,'ADTEC',0
                   db 02Ah,'Kentron',0
                   db 0ABh,'Win Tech',0
                   db 02Ch,'ASIC Designs',0
                   db 0ADh,'Extreme Packet',0
                   db 0AEh,'RF Micro',0
                   db 02Fh,'Siemens',0
                   db 0B0h,'Sarnoff',0
                   db 031h,'Itautec Philco',0
                   db 032h,'Radiata',0
                   db 0B3h,'AVEX',0
                   db 034h,'Legend',0
                   db 0B5h,'SpecTek',0
                   db 0B6h,'Hi/fn',0
                   db 037h,'Enikia',0
                   db 038h,'SwitchOn',0
                   db 0B9h,'AANetcom',0
                   db 0BAh,'Micro Memory Bank',0
                   db 03Bh,'ESS Tech',0
                   db 0BCh,'Virata',0
                   db 03Dh,'Excess Bandwidth',0
                   db 03Eh,'West bay Semicon',0
                   db 0BFh,'DSP Group',0
                   db 040h,'Newport',0
                   db 0C1h,'Chip2Chip',0
                   db 0C2h,'Phobos',0
                   db 043h,'Intellitech',0
                   db 0C4h,'Nordic VLSI ASA',0
                   db 045h,'Ishoni Networks',0
                   db 046h,'Silicon Spice',0
                   db 0C7h,'Alchemy Semicon',0
                   db 0C8h,'Agilent Tech',0
                   db 049h,'Centillium',0
                   db 04Ah,'W.L. Gore',0
                   db 0CBh,'HanBit',0
                   db 04Ch,'GlobeSpan',0
                   db 0CDh,'Element',0
                   db 0CEh,'Pycon',0
                   db 04Fh,'Saifun Semicon',0
                   db 0D0h,'Sibyte',0
                   db 051h,'MetaLink Tech',0
                   db 052h,'Feiya Tech',0
                   db 0D3h,'I & C Tech',0
                   db 054h,'Shikatronics',0
                   db 0D5h,'Elektrobit',0
                   db 0D6h,'Megic',0
                   db 057h,'Com-Tier',0
                   db 058h,'MMS',0
                   db 0D9h,'Hyperchip',0
                   db 0DAh,'Gemstone',0
                   db 05Bh,'Anadyne',0
                   db 0DCh,'3ParData',0
                   db 05Bh,'Mellanox',0
                   db 05Eh,'Tenx Tech',0
                   db 0DFh,'Helix AG',0
                   db 0E0h,'Domosys',0
                   db 061h,'Skyup Tech',0
                   db 062h,'HiNT Corp',0
                   db 0E3h,'Chiaro',0
                   db 064h,'MCI',0
                   db 0E5h,'Exbit Tech',0
                   db 0E6h,'ITE',0
                   db 067h,'AVED Memory',0
                   db 068h,'Legerity',0
                   db 0E9h,'Jasmine',0
                   db 0EAh,'Caspian',0
                   db 06Bh,'nCUBE',0
                   db 0ECh,'Silicon Access',0
                   db 06Dh,'FDK Corp',0
                   db 06Eh,'HBA',0
                   db 0EFh,'MultiLink',0
                   db 070h,'BRECIS',0
                   db 0F1h,'WWP',0
                   db 0F2h,'APW',0
                   db 073h,'Chicory Systems',0
                   db 0F4h,'Xstream Logic',0
                   db 075h,'Fast-Chip',0
                   db 076h,'Zucotto',0
                   db 0F7h,'Realchip',0
                   db 0F8h,'Galaxy Power',0
                   db 079h,'eSilicon',0
                   db 07Ah,'Morphics Tech',0
                   db 0FBh,'Accelerant',0
                   db 07Ch,'Silicon Wave',0
                   db 0FDh,'SandCraft',0
                   db 0FEh,'Elpida',0
                   db 0FFh,'Unknown B3 ',0

MemManufacturerB4  db 001h,'Solectron',0
                   db 002h,'Optosys Tech',0
                   db 083h,'Melco',0
                   db 004h,'TriMedia Tech',0
                   db 085h,'Cyan Tech',0
                   db 086h,'Global Locate',0
                   db 007h,'Optillion',0
                   db 008h,'Terago',0
                   db 089h,'Ikanos',0
                   db 08Ah,'Princeton Tech',0
                   db 00Bh,'Nanya Tech',0
                   db 08Ch,'Elite Flash',0
                   db 00Dh,'Mysticom',0
                   db 00Eh,'LightSand',0
                   db 08Fh,'ATI Tech',0
                   db 010h,'Agere Systems',0
                   db 091h,'NeoMagic',0
                   db 092h,'AuroraNetics',0
                   db 013h,'Golden Empire',0
                   db 094h,'Muskin',0
                   db 015h,'Tioga Tech',0
                   db 016h,'Netlist',0
                   db 097h,'TeraLogic',0
                   db 098h,'Cicada Semicon',0
                   db 019h,'Centon',0
                   db 01Ah,'Tyco',0
                   db 09Bh,'Magis Works',0
                   db 01Ch,'Zettacom',0
                   db 09Dh,'Cogency Semicon',0
                   db 09Eh,'Chipcon AS',0
                   db 01Fh,'Aspex Tech',0
                   db 020h,'F5 Networks',0
                   db 0A1h,'PSS',0
                   db 0A2h,'ChipWrights',0
                   db 023h,'Acorn Networks',0
                   db 0A4h,'Quicklogic',0
                   db 025h,'Kingmax Semicon',0
                   db 026h,'BOPS',0
                   db 0A7h,'Flasys',0
                   db 0A8h,'BitBlitz',0
                   db 029h,'eMemory Tech',0
                   db 02Ah,'Procket Networks',0
                   db 0ABh,'Purple Ray',0
                   db 02Ch,'Trebia Networks',0
                   db 0ADh,'Delta Electronics',0
                   db 0AEh,'Onex Communications',0
                   db 02Fh,'Ample Communications',0
                   db 0B0h,'Memory Experts Intl',0
                   db 031h,'Astute Networks',0
                   db 032h,'Azanda Network',0
                   db 0B3h,'Dibcom',0
                   db 034h,'Tekmos',0
                   db 0B5h,'API NetWorks',0
                   db 0B6h,'Bay Microsystems',0
                   db 037h,'Firecron Ltd',0
                   db 038h,'Resonext',0
                   db 0B9h,'Tachys Tech',0
                   db 0BAh,'Equator Tech',0
                   db 03Bh,'Concept Computer',0
                   db 0BCh,'SILCOM',0
                   db 03Dh,'3Dlabs',0
                   db 06Eh,'c',0x27,'t Magazine',0
                   db 0BFh,'Sanera Systems',0
                   db 040h,'Silicon Packets',0
                   db 0C1h,'Viasystems Group',0
                   db 0C2h,'Simtek',0
                   db 043h,'Semicon Devices',0
                   db 0C4h,'Satron Handelsges',0
                   db 045h,'Improv Systems',0
                   db 046h,'INDUSYS GmbH',0
                   db 0C7h,'Corrent',0
                   db 0C8h,'Infrant Tech',0
                   db 0FFh,'Unknown B4 ',0
MemManufacturerB5  db 0FFh,'Unknown B5 ',0
MemManufacturerB6  db 0FFh,'Unknown B6 ',0
MemManufacturerB7  db 0FFh,'Unknown B7 ',0
MemManufacturerB8  db 0FFh,'Unknown B8 ',0

          align 16, db 0
          global font6x8
font6x8            db 000h,000h,000h,000h,000h,000h,000h,000h,038h,044h,06Ch,044h,054h,044h,038h,000h
                   db 038h,07Ch,054h,07Ch,044h,07Ch,038h,000h,000h,028h,07Ch,07Ch,07Ch,038h,010h,000h
                   db 000h,010h,038h,07Ch,07Ch,038h,010h,000h,010h,038h,038h,010h,07Ch,07Ch,010h,000h
                   db 000h,010h,038h,07Ch,07Ch,010h,038h,000h,000h,000h,000h,030h,030h,000h,000h,000h
                   db 0FCh,0FCh,0FCh,0CCh,0CCh,0FCh,0FCh,0FCh,000h,000h,078h,048h,048h,078h,000h,000h
                   db 0FCh,0FCh,084h,0B4h,0B4h,084h,0FCh,0FCh,000h,01Ch,00Ch,034h,048h,048h,030h,000h
                   db 038h,044h,044h,038h,010h,038h,010h,000h,010h,018h,014h,010h,030h,070h,060h,000h
                   db 00Ch,034h,02Ch,034h,02Ch,06Ch,060h,000h,000h,054h,038h,06Ch,038h,054h,000h,000h
                   db 020h,030h,038h,03Ch,038h,030h,020h,000h,008h,018h,038h,078h,038h,018h,008h,000h
                   db 010h,038h,07Ch,010h,07Ch,038h,010h,000h,028h,028h,028h,028h,028h,000h,028h,000h
                   db 03Ch,054h,054h,034h,014h,014h,014h,000h,038h,044h,030h,028h,018h,044h,038h,000h
                   db 000h,000h,000h,000h,000h,078h,078h,000h,010h,038h,07Ch,010h,07Ch,038h,010h,038h
                   db 010h,038h,07Ch,010h,010h,010h,010h,000h,010h,010h,010h,010h,07Ch,038h,010h,000h
                   db 000h,010h,018h,07Ch,018h,010h,000h,000h,000h,010h,030h,07Ch,030h,010h,000h,000h
                   db 000h,000h,000h,040h,040h,040h,07Ch,000h,000h,028h,028h,07Ch,028h,028h,000h,000h
                   db 010h,010h,038h,038h,07Ch,07Ch,000h,000h,07Ch,07Ch,038h,038h,010h,010h,000h,000h
                   db 000h,000h,000h,000h,000h,000h,000h,000h,010h,038h,038h,010h,010h,000h,010h,000h
                   db 06Ch,06Ch,048h,000h,000h,000h,000h,000h,000h,028h,07Ch,028h,028h,07Ch,028h,000h
                   db 020h,038h,040h,030h,008h,070h,010h,000h,064h,064h,008h,010h,020h,04Ch,04Ch,000h
                   db 020h,050h,050h,020h,054h,048h,034h,000h,030h,030h,020h,000h,000h,000h,000h,000h
                   db 010h,020h,020h,020h,020h,020h,010h,000h,020h,010h,010h,010h,010h,010h,020h,000h
                   db 000h,028h,038h,07Ch,038h,028h,000h,000h,000h,010h,010h,07Ch,010h,010h,000h,000h
                   db 000h,000h,000h,000h,000h,030h,030h,020h,000h,000h,000h,07Ch,000h,000h,000h,000h
                   db 000h,000h,000h,000h,000h,030h,030h,000h,000h,004h,008h,010h,020h,040h,000h,000h
                   db 038h,044h,04Ch,054h,064h,044h,038h,000h,010h,030h,010h,010h,010h,010h,038h,000h
                   db 038h,044h,004h,018h,020h,040h,07Ch,000h,038h,044h,004h,038h,004h,044h,038h,000h
                   db 008h,018h,028h,048h,07Ch,008h,008h,000h,07Ch,040h,040h,078h,004h,044h,038h,000h
                   db 018h,020h,040h,078h,044h,044h,038h,000h,07Ch,004h,008h,010h,020h,020h,020h,000h
                   db 038h,044h,044h,038h,044h,044h,038h,000h,038h,044h,044h,03Ch,004h,008h,030h,000h
                   db 000h,000h,030h,030h,000h,030h,030h,000h,000h,000h,030h,030h,000h,030h,030h,020h
                   db 008h,010h,020h,040h,020h,010h,008h,000h,000h,000h,07Ch,000h,000h,07Ch,000h,000h
                   db 020h,010h,008h,004h,008h,010h,020h,000h,038h,044h,004h,018h,010h,000h,010h,000h
                   db 038h,044h,05Ch,054h,05Ch,040h,038h,000h,038h,044h,044h,044h,07Ch,044h,044h,000h
                   db 078h,044h,044h,078h,044h,044h,078h,000h,038h,044h,040h,040h,040h,044h,038h,000h
                   db 078h,044h,044h,044h,044h,044h,078h,000h,07Ch,040h,040h,078h,040h,040h,07Ch,000h
                   db 07Ch,040h,040h,078h,040h,040h,040h,000h,038h,044h,040h,05Ch,044h,044h,03Ch,000h
                   db 044h,044h,044h,07Ch,044h,044h,044h,000h,038h,010h,010h,010h,010h,010h,038h,000h
                   db 004h,004h,004h,004h,044h,044h,038h,000h,044h,048h,050h,060h,050h,048h,044h,000h
                   db 040h,040h,040h,040h,040h,040h,07Ch,000h,044h,06Ch,054h,044h,044h,044h,044h,000h
                   db 044h,064h,054h,04Ch,044h,044h,044h,000h,038h,044h,044h,044h,044h,044h,038h,000h
                   db 078h,044h,044h,078h,040h,040h,040h,000h,038h,044h,044h,044h,054h,048h,034h,000h
                   db 078h,044h,044h,078h,048h,044h,044h,000h,038h,044h,040h,038h,004h,044h,038h,000h
                   db 07Ch,010h,010h,010h,010h,010h,010h,000h,044h,044h,044h,044h,044h,044h,038h,000h
                   db 044h,044h,044h,044h,044h,028h,010h,000h,044h,044h,054h,054h,054h,054h,028h,000h
                   db 044h,044h,028h,010h,028h,044h,044h,000h,044h,044h,044h,028h,010h,010h,010h,000h
                   db 078h,008h,010h,020h,040h,040h,078h,000h,038h,020h,020h,020h,020h,020h,038h,000h
                   db 000h,040h,020h,010h,008h,004h,000h,000h,038h,008h,008h,008h,008h,008h,038h,000h
                   db 010h,028h,044h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,0FCh
                   db 030h,030h,010h,000h,000h,000h,000h,000h,000h,000h,038h,004h,03Ch,044h,03Ch,000h
                   db 040h,040h,078h,044h,044h,044h,078h,000h,000h,000h,038h,044h,040h,044h,038h,000h
                   db 004h,004h,03Ch,044h,044h,044h,03Ch,000h,000h,000h,038h,044h,078h,040h,038h,000h
                   db 018h,020h,020h,078h,020h,020h,020h,000h,000h,000h,03Ch,044h,044h,03Ch,004h,038h
                   db 040h,040h,070h,048h,048h,048h,048h,000h,010h,000h,010h,010h,010h,010h,018h,000h
                   db 008h,000h,018h,008h,008h,008h,048h,030h,040h,040h,048h,050h,060h,050h,048h,000h
                   db 010h,010h,010h,010h,010h,010h,018h,000h,000h,000h,068h,054h,054h,044h,044h,000h
                   db 000h,000h,070h,048h,048h,048h,048h,000h,000h,000h,038h,044h,044h,044h,038h,000h
                   db 000h,000h,078h,044h,044h,044h,078h,040h,000h,000h,03Ch,044h,044h,044h,03Ch,004h
                   db 000h,000h,058h,024h,020h,020h,070h,000h,000h,000h,038h,040h,038h,004h,038h,000h
                   db 000h,020h,078h,020h,020h,028h,010h,000h,000h,000h,048h,048h,048h,058h,028h,000h
                   db 000h,000h,044h,044h,044h,028h,010h,000h,000h,000h,044h,044h,054h,07Ch,028h,000h
                   db 000h,000h,048h,048h,030h,048h,048h,000h,000h,000h,048h,048h,048h,038h,010h,060h
                   db 000h,000h,078h,008h,030h,040h,078h,000h,018h,020h,020h,060h,020h,020h,018h,000h
                   db 010h,010h,010h,000h,010h,010h,010h,000h,030h,008h,008h,00Ch,008h,008h,030h,000h
                   db 028h,050h,000h,000h,000h,000h,000h,000h,038h,044h,078h,044h,044h,044h,078h,040h  ; 127: beta
                   db 038h,044h,044h,044h,07Ch,044h,044h,000h,07Ch,040h,040h,078h,044h,044h,078h,000h
                   db 078h,044h,044h,078h,044h,044h,078h,000h,07Ch,040h,040h,040h,040h,040h,040h,000h
                   db 038h,048h,048h,048h,048h,048h,0FCh,084h,07Ch,040h,040h,078h,040h,040h,07Ch,000h
                   db 054h,054h,054h,038h,054h,054h,054h,000h,070h,088h,008h,070h,008h,088h,070h,000h
                   db 044h,044h,044h,04Ch,054h,064h,044h,000h,038h,044h,044h,04Ch,054h,064h,044h,000h
                   db 044h,048h,050h,060h,050h,048h,044h,000h,01Ch,024h,024h,024h,024h,024h,064h,000h
                   db 044h,06Ch,054h,044h,044h,044h,044h,000h,044h,044h,044h,07Ch,044h,044h,044h,000h
                   db 038h,044h,044h,044h,044h,044h,038h,000h,07Ch,044h,044h,044h,044h,044h,044h,000h
                   db 078h,044h,044h,078h,040h,040h,040h,000h,038h,044h,040h,040h,040h,044h,038h,000h
                   db 07Ch,010h,010h,010h,010h,010h,010h,000h,044h,044h,044h,03Ch,004h,044h,038h,000h
                   db 038h,054h,054h,054h,038h,010h,010h,000h,044h,044h,028h,010h,028h,044h,044h,000h
                   db 048h,048h,048h,048h,048h,048h,07Ch,004h,044h,044h,044h,03Ch,004h,004h,004h,000h
                   db 054h,054h,054h,054h,054h,054h,07Ch,000h,054h,054h,054h,054h,054h,054h,07Ch,004h
                   db 0E0h,0A0h,020h,038h,024h,024h,038h,000h,044h,044h,044h,074h,04Ch,04Ch,074h,000h
                   db 040h,040h,040h,078h,044h,044h,078h,000h,038h,044h,004h,01Ch,004h,044h,038h,000h
                   db 048h,054h,054h,074h,054h,054h,048h,000h,03Ch,044h,044h,03Ch,024h,044h,044h,000h
                   db 000h,000h,038h,004h,03Ch,044h,03Ch,000h,004h,038h,040h,078h,044h,044h,038h,000h
                   db 000h,000h,078h,044h,078h,044h,078h,000h,000h,000h,078h,048h,040h,040h,040h,000h
                   db 000h,000h,038h,048h,048h,048h,0FCh,084h,000h,000h,038h,044h,078h,040h,038h,000h
                   db 000h,000h,054h,054h,038h,054h,054h,000h,000h,000h,038h,044h,018h,044h,038h,000h
                   db 000h,000h,044h,04Ch,054h,064h,044h,000h,000h,018h,044h,04Ch,054h,064h,044h,000h
                   db 000h,000h,048h,050h,060h,050h,048h,000h,000h,000h,038h,048h,048h,048h,088h,000h
                   db 000h,000h,044h,06Ch,054h,044h,044h,000h,000h,000h,044h,044h,07Ch,044h,044h,000h
                   db 000h,000h,038h,044h,044h,044h,038h,000h,000h,000h,07Ch,044h,044h,044h,044h,000h
                   db 054h,000h,0A8h,000h,054h,000h,0A8h,000h,054h,0A8h,054h,0A8h,054h,0A8h,054h,0A8h
                   db 0A8h,0FCh,054h,0FCh,0A8h,0FCh,054h,0FCh,010h,010h,010h,010h,010h,010h,010h,010h
                   db 010h,010h,010h,0F0h,010h,010h,010h,010h,010h,0F0h,010h,0F0h,010h,010h,010h,010h
                   db 050h,050h,050h,0D0h,050h,050h,050h,050h,000h,000h,000h,0F0h,050h,050h,050h,050h
                   db 000h,0F0h,010h,0F0h,010h,010h,010h,010h,050h,0D0h,010h,0D0h,050h,050h,050h,050h
                   db 050h,050h,050h,050h,050h,050h,050h,050h,000h,0F0h,010h,0D0h,050h,050h,050h,050h
                   db 050h,0D0h,010h,0F0h,000h,000h,000h,000h,050h,050h,050h,0F0h,000h,000h,000h,000h
                   db 010h,0F0h,010h,0F0h,000h,000h,000h,000h,000h,000h,000h,0F0h,010h,010h,010h,010h
                   db 010h,010h,010h,01Ch,000h,000h,000h,000h,010h,010h,010h,0FCh,000h,000h,000h,000h
                   db 000h,000h,000h,0FCh,010h,010h,010h,010h,010h,010h,010h,01Ch,010h,010h,010h,010h
                   db 000h,000h,000h,0FCh,000h,000h,000h,000h,010h,010h,010h,0FCh,010h,010h,010h,010h
                   db 010h,01Ch,010h,01Ch,010h,010h,010h,010h,050h,050h,050h,05Ch,050h,050h,050h,050h
                   db 050h,05Ch,040h,07Ch,000h,000h,000h,000h,000h,07Ch,040h,05Ch,050h,050h,050h,050h
                   db 050h,0DCh,000h,0FCh,000h,000h,000h,000h,000h,0FCh,000h,0DCh,050h,050h,050h,050h
                   db 050h,05Ch,040h,05Ch,050h,050h,050h,050h,000h,0FCh,000h,0FCh,000h,000h,000h,000h
                   db 050h,0DCh,000h,0DCh,050h,050h,050h,050h,010h,0FCh,000h,0FCh,000h,000h,000h,000h
                   db 050h,050h,050h,0FCh,000h,000h,000h,000h,000h,0FCh,000h,0FCh,010h,010h,010h,010h
                   db 000h,000h,000h,0FCh,050h,050h,050h,050h,050h,050h,050h,07Ch,000h,000h,000h,000h
                   db 010h,01Ch,010h,01Ch,000h,000h,000h,000h,000h,01Ch,010h,01Ch,010h,010h,010h,010h
                   db 000h,000h,000h,07Ch,050h,050h,050h,050h,050h,050h,050h,0FCh,050h,050h,050h,050h
                   db 010h,0FCh,010h,0FCh,010h,010h,010h,010h,010h,010h,010h,0F0h,000h,000h,000h,000h
                   db 000h,000h,000h,01Ch,010h,010h,010h,010h,0FCh,0FCh,0FCh,0FCh,0FCh,0FCh,0FCh,0FCh
                   db 000h,000h,000h,000h,0FCh,0FCh,0FCh,0FCh,0E0h,0E0h,0E0h,0E0h,0E0h,0E0h,0E0h,0E0h
                   db 01Ch,01Ch,01Ch,01Ch,01Ch,01Ch,01Ch,01Ch,0FCh,0FCh,0FCh,0FCh,000h,000h,000h,000h
                   db 000h,000h,078h,044h,044h,044h,078h,040h,000h,000h,038h,044h,040h,044h,038h,000h
                   db 000h,000h,07Ch,010h,010h,010h,010h,000h,000h,000h,048h,048h,048h,038h,010h,060h
                   db 000h,000h,038h,054h,054h,038h,010h,000h,000h,000h,048h,048h,030h,048h,048h,000h
                   db 000h,000h,048h,048h,048h,048h,07Ch,004h,000h,000h,044h,044h,03Ch,004h,004h,000h
                   db 000h,000h,054h,054h,054h,054h,07Ch,000h,000h,000h,054h,054h,054h,054h,07Ch,004h
                   db 000h,000h,0E0h,0A0h,038h,024h,038h,000h,000h,000h,044h,044h,074h,04Ch,074h,000h
                   db 000h,000h,040h,040h,078h,044h,078h,000h,000h,000h,038h,044h,01Ch,044h,038h,000h
                   db 000h,000h,048h,054h,074h,054h,048h,000h,000h,000h,03Ch,044h,03Ch,024h,044h,000h
                   db 028h,07Ch,040h,078h,040h,040h,07Ch,000h,028h,000h,038h,044h,078h,040h,038h,000h
                   db 038h,044h,040h,070h,040h,044h,038h,000h,000h,000h,038h,044h,070h,044h,038h,000h
                   db 044h,010h,010h,010h,010h,010h,038h,000h,028h,000h,010h,010h,010h,010h,018h,000h
                   db 054h,054h,044h,03Ch,004h,044h,038h,000h,048h,030h,048h,048h,048h,038h,010h,060h
                   db 030h,048h,048h,030h,000h,000h,000h,000h,000h,000h,000h,030h,030h,000h,000h,000h
                   db 000h,000h,72,72,72,72,116,64,000h,01Ch,010h,010h,050h,050h,020h,000h
                   db 44,72,76,40,0,0,0,0,32,144,16,160,0,0,0,0
                   db 120,44,40,40,0,0,0,0,128,128,128,128,0,0,0,0
                   global Ypos6x8,YPix,Xpos6x8Space
          global BoxCap,BoxSlot,BoxPtr,BoxEndp,BoxText,MsgRows
; The boxes on the left. While BoxCap is not 0 ColorStr6x8 keeps what it is given instead of
; printing it: a new line (13) goes to the next slot. XtBoxAll in speedsys.asm prints them
BoxCap             db 0
BoxSlot            db 0         ; the slot being filled
MsgRows            db 6         ; how much lower than row 31 the message window is
                   align 2, db 0
BoxPtr             times 61 dw 0        ; each slot's text, 0: none
BoxEndp            dw BoxText
BoxText            times BOXMAX db 0
YPix               dw 0         ; ColorStr6x8 draws this much lower: pixels * 80
Ypos6x8            db 0
Xpos6x8            db 0
Xpos6x8Space       dw 0
Prizn              db 0
color              db 7

          align 2, db 0
DeCompressedListOfs dw DeCompressedMes00
                   dw DeCompressedMes01
                   dw DeCompressedMes02
                   dw DeCompressedMes03
                   dw DeCompressedMes04
                   dw DeCompressedMes05
                   dw DeCompressedMes06
                   dw DeCompressedMes07
                   dw DeCompressedMes08
                   dw DeCompressedMes09
                   dw DeCompressedMes10
                   dw DeCompressedMes11
                   dw DeCompressedMes12
                   dw DeCompressedMes13
                   dw DeCompressedMes14
                   dw DeCompressedMes15
                   dw DeCompressedMes16
                   dw DeCompressedMes17
                   dw DeCompressedMes18
                   dw DeCompressedMes19
                   dw DeCompressedMes20
                   dw DeCompressedMes21
                   dw DeCompressedMes22
                   dw DeCompressedMes23
                   dw DeCompressedMes24
                   dw DeCompressedMes25
                   dw DeCompressedMes26
                   dw DeCompressedMes27
                   dw DeCompressedMes28
                   dw DeCompressedMes29
                   dw DeCompressedMes30
                   dw DeCompressedMes31
                   dw DeCompressedMes32
                   dw DeCompressedMes33
                   dw DeCompressedMes34
                   dw DeCompressedMes35
                   dw DeCompressedMes36
                   dw DeCompressedMes37
                   dw DeCompressedMes38
                   dw DeCompressedMes39
                   dw DeCompressedMes40
                   dw DeCompressedMes41
                   dw DeCompressedMes42
                   dw DeCompressedMes43
                   dw DeCompressedMes44
                   dw DeCompressedMes45
                   dw DeCompressedMes46
                   dw DeCompressedMes47
                   dw DeCompressedMes48
                   dw DeCompressedMes49
                   dw DeCompressedMes50
                   dw DeCompressedMes51
                   dw DeCompressedMes52
                   dw DeCompressedMes53
                   dw DeCompressedMes54
                   dw DeCompressedMes55
                   dw DeCompressedMes56
                   dw DeCompressedMes57
                   dw DeCompressedMes58
                   dw DeCompressedMes59
                   dw DeCompressedMes60
                   dw DeCompressedMes61
                   dw DeCompressedMes62
                   dw DeCompressedMes63
                   dw DeCompressedMes64
                   dw DeCompressedMes65
                   dw DeCompressedMes66
                   dw DeCompressedMes67
                   dw DeCompressedMes68
                   dw DeCompressedMes69
                   dw DeCompressedMes70
                   dw DeCompressedMes71
                   dw DeCompressedMes72
                   dw DeCompressedMes73
                   dw DeCompressedMes74
                   dw DeCompressedMes75
                   dw DeCompressedMes76
                   dw DeCompressedMes77
                   dw DeCompressedMes78
                   dw DeCompressedMes79
                   dw DeCompressedMes80
                   dw DeCompressedMes81
                   dw DeCompressedMes01+1;- 0829               - 0780
                   dw DeCompressedMes03+1;- 0021               - 0003
                   dw DeCompressedMes04+1;- 0042               - 0037
                   dw DeCompressedMes05+1;- 0060               - 0000
                   dw DeCompressedMes06+1;- 0030               - 0007
                   dw DeCompressedMes07+1;- 0013               - 0002
                   dw DeCompressedMes08+1;- 0101               - 0095
                   dw DeCompressedMes10+1;- 0015               - 0010
                   dw DeCompressedMes13+1;- 0074               - 0065
                   dw DeCompressedMes15+1;- 0031               - 0026
                   dw DeCompressedMes20+1;- 0234               - 0226
                   dw DeCompressedMes22+1;- 0035               - 0025
                   dw DeCompressedMes24+1;- 0023               - 0018
                   dw DeCompressedMes26+1;- 0078               - 0012
                   dw DeCompressedMes30+1;- 0070               - 0065
                   dw DeCompressedMes31+1;- 0080               - 0073
                   dw DeCompressedMes35+1;- 0085               - 0072
                   dw DeCompressedMes38+1;- 0057               - 0040
                   dw DeCompressedMes41+1;- 0032               - 0013
                   dw DeCompressedMes42+1;- 0057               - 0020
                   dw DeCompressedMes43+1;- 0024               - 0019
                   dw DeCompressedMes44+1;- 0052               - 0036
                   dw DeCompressedMes46+1;- 0030               - 0015
                   dw DeCompressedMes47+1;- 0064               - 0039
                   dw DeCompressedMes49+1;- 0149               - 0077
                   dw DeCompressedMes51+1;- 0067               - 0050
                   dw DeCompressedMes53+1;- 0043               - 0025
                   dw DeCompressedMes54+1;- 0111               - 0098
                   dw DeCompressedMes57+1;- 0186               - 0162
                   dw DeCompressedMes58+1;- 0114               - 0015
                   dw DeCompressedMes59+1;- 0188               - 0083
                   dw DeCompressedMes60+1;- 0091               - 0022
                   dw DeCompressedMes61+1;- 0069               - 0043
                   dw DeCompressedMes62+1;- 0036               - 0013
                   dw DeCompressedMes63+1;- 0140               - 0133
                   dw DeCompressedMes64+1;- 0145               - 0104
                   dw DeCompressedMes65+1;- 0183               - 0170
                   dw DeCompressedMes66+1;- 0227               - 0207
                   dw DeCompressedMes67+1;- 0107               - 0089
                   dw DeCompressedMes69+1;- 0067               - 0043
                   dw DeCompressedMes70+1;- 0051               - 0034
                   dw DeCompressedMes71+1;- 0052               - 0041
                   dw DeCompressedMes72+1;- 0217               - 0187
                   dw DeCompressedMes73+1;- 0066               - 0048
                   dw DeCompressedMes75+1;- 0126               - 0113
                   dw DeCompressedMes76+1;- 0207               - 0163
                   dw DeCompressedMes77+1;- 0127               - 0117
                   dw DeCompressedMes78+1;- 0851               - 0541
                   dw DeCompressedMes80+1;- 0851               - 0541
                   dw DeCompressedMes81+1
                   dw 0

DeCompressedMes00  db ' GUI+3D Accelerator',0
DeCompressedMes01  db ' GUI',0
DeCompressedMes02  db ' Accelerator',0
DeCompressedMes03  db ' Ethernet',0
DeCompressedMes04  db ' LAN',0
DeCompressedMes05  db ' Creative',0
DeCompressedMes06  db ' DMA',0
DeCompressedMes07  db ' Netelligent',0
DeCompressedMes08  db ' AGP',0
DeCompressedMes09  db ' Millennium',0
DeCompressedMes10  db ' Multimedia',0
DeCompressedMes11  db ' Management',0
DeCompressedMes12  db ' Controller',0
DeCompressedMes13  db ' Wide',0
DeCompressedMes14  db ' Integrated',0
DeCompressedMes15  db ' Token Ring',0
DeCompressedMes16  db ' Compatible',0
DeCompressedMes17  db ' BusMaster',0
DeCompressedMes18  db ' Processor',0
DeCompressedMes19  db ' Interface',0
DeCompressedMes20  db ' Ether',0
DeCompressedMes21  db ' Internal',0
DeCompressedMes22  db ' Graphics',0
DeCompressedMes23  db ' FireWire',0
DeCompressedMes24  db ' Parallel',0
DeCompressedMes25  db ' Aladdin',0
DeCompressedMes26  db ' GeForce',0
DeCompressedMes27  db ' Digital',0
DeCompressedMes28  db ' Adapter',0
DeCompressedMes29  db ' with',0
DeCompressedMes30  db ' Channel',0
DeCompressedMes31  db ' Cardbus',0
DeCompressedMes32  db ' Chipset',0
DeCompressedMes33  db ' ISDN',0
DeCompressedMes34  db ' Decoder',0
DeCompressedMes35  db ' 10/100',0
DeCompressedMes36  db ' Bridge',0
DeCompressedMes37  db ' Device',0
DeCompressedMes38  db ' Serial',0
DeCompressedMes39  db ' System',0
DeCompressedMes40  db ' Memory',0
DeCompressedMes41  db ' VooDoo',0
DeCompressedMes42  db ' Savage',0
DeCompressedMes43  db ' SDRAM',0
DeCompressedMes44  db ' Dual',0
DeCompressedMes45  db ' Speed',0
DeCompressedMes46  db ' Sound',0
DeCompressedMes47  db ' Power',0
DeCompressedMes48  db ' Board',0
DeCompressedMes49  db ' Modem',0
DeCompressedMes50  db ' Audio',0
DeCompressedMes51  db ' Video',0
DeCompressedMes52  db ' North',0
DeCompressedMes53  db ' Multi',0
DeCompressedMes54  db ' ISA',0
DeCompressedMes55  db ' Fibre',0
DeCompressedMes56  db ' Frame',0
DeCompressedMes57  db ' Card',0
DeCompressedMes58  db ' Riva',0
DeCompressedMes59  db ' Mode',0
DeCompressedMes60  db ' Rage',0
DeCompressedMes61  db ' Fire',0
DeCompressedMes62  db ' Data',0
DeCompressedMes63  db ' Chip',0
DeCompressedMes64  db ' Port',0
DeCompressedMes65  db ' Fast',0
DeCompressedMes66  db ' SCSI',0
DeCompressedMes67  db ' EIDE',0
DeCompressedMes68  db ' Host',0
DeCompressedMes69  db ' RAID',0
DeCompressedMes70  db ' ATM',0
DeCompressedMes71  db ' USB',0
DeCompressedMes72  db ' Pro',0
DeCompressedMes73  db ' Bus',0
DeCompressedMes74  db ' I/O',0
DeCompressedMes75  db ' Ultra',0
DeCompressedMes76  db ' PCI to',0
DeCompressedMes77  db ' CPU to',0
DeCompressedMes78  db ' PCI',0
DeCompressedMes79  db ' TNT',0
DeCompressedMes80  db ' 256',0
DeCompressedMes81  db ' 128',0

SEGMENT Cseg public class=CODE align=256

          global AscToBin

          align 16
AscToBin:
          push    bx
          push    cx
          push    dx
          push    si
          call    StrUpper
          call    StrLength
          xor     ax,ax
          jcxz    .L99
          mov     si,di
          add     si,cx
          cmp     byte [di],0x2d
          pushf
          jne     short .L10
          inc     di
.L10:
          call    ChToBase
          call    AscToNum
          rcl     bx,1
          popf
          jne     short .L20
          neg     ax
          dec     di
.L20:
          rcr     bx,1
.L99:
          pop     si
          pop     dx
          pop     cx
          pop     bx
          ret
; ENDP AscToBin

          global StrUpper

          align 16
StrUpper:                               ; Преобразовать символы строки в прописные
          push    ax
          push    cx
          push    di
          push    si
          call    StrLength
          jcxz    .L99
          cld
          mov     si,di
.L10:     lodsb
          cmp     al,0x61
          jb      short .L20
          cmp     al,0x7a
          ja      short .L20
          sub     al,20h
.L20:     stosb
          loop    .L10
.L99:     pop     si
          pop     di
          pop     cx
          pop     ax
          ret
; ENDP StrUpper

          global StrLength

          align 16
StrLength:                              ; Подсчитать в строке кол-во ненулевых символов (длинна строки)
          push    ax
          push    di

          xor     al,al
          mov     cx,0FFFFh
          cld
          repnz scasb
          not     cx
          dec     cx

          pop     di
          pop     ax
          ret
; ENDP StrLength

          global HexDigit

          align 16
HexDigit:
          cmp     dl,10
          jb      short .L10
          add     dl,0x41-10
          ret
          align 16

.L10:     or      dl,0x30
          ret
; ENDP HexDigit

          global AscToNum

          align 16
AscToNum:
          mov     cx,1
.L10:     cmp     si,di
          je      short .L99
          dec     si
          mov     dl,[si]
          call    ValCh
          jc      short .L99
          push    cx
          xchg    ax,cx
          mul     dx
          add     cx,ax
          pop     ax
          mul     bx
          xchg    ax,cx
          jmp     short .L10
.L99:
          ret
; ENDP AscToNum

          global ValCh

          align 16
ValCh:
          cmp     dl,0x39
          jbe     short .L10
          sub     dl,7
.L10:     sub     dl,0x30
          test    dl,0f0h
          jnz     short .L99

          xor     dh,dh
          cmp     dx,bx
.L99:     cmc
          ret
; ENDP ValCh

          global NumToASCII

          align 16
NumToASCII:
          push    cx
          push    dx
          push    di
          push    si
          xor     si,si
          jcxz    .L20
.L10:
          xor     dx,dx
          div     bx
          call    HexDigit
          push    dx
          inc     si
          loop    .L10
.L20:
          inc     cx
          or      ax,ax
          jnz     short .L10
          mov     cx,si
          jcxz    .L40
          cld
.L30:
          pop     ax
          stosb
          loop    .L30
.L40:
          pop     si
          pop     di
          pop     dx
          pop     cx
          ret
; ENDP NumToASCII

          global ChToBase

          align 16
ChToBase:
          mov     dl,[si-1]
          mov     bx,16
          cmp     dl,0x48
          je      short .L10
          mov     bx,2
          cmp     dl,0x42
          je      short .L10
          mov     bx,10
          cmp     dl,0x44
          jne     short .L20
.L10:     dec     si
.L20:
          ret
; ENDP ChToBase

          global BinToAscHex,BinToAscDecH,BinToAscDec,BinToAscDec2

          align 16
BinToAscHex:                            ; в шеснадцатиричные ASCII строки
          push    ax
          push    bx
          mov     bx,16
          call    NumToASCII
          pop     bx
          pop     ax
          ret
; ENDP BinToAscHex

          align 16
BinToAscDec:                            ; в десятичные ASCII строки
          push    ax
          push    bx
          mov     bx,10
          call    NumToASCII
          pop     bx
          pop     ax
          ret
; ENDP BinToAscDec

          align 16
BinToAscDecH:
          push    eax
          push    ebx
          push    edx
          push    cx
          push    si
          push    di
          cmp     cx,4
          jae     short NidedHighBinToAscDec
          call    BinToAscDec
          jmp     short ExitFromBinToAscDec
NidedHighBinToAscDec:
          mov     ebx,10000
          xor     edx,edx
          div     ebx
          push    ax
          sub     cx,4
          push    cx
          push    di
          add     di,cx
          mov     cx,4
          mov     ax,dx
          call    BinToAscDec
          mov     dh,[di]
          mov     byte [di],0
          mov     si,di
          pop     di
          pop     cx
          pop     ax
          call    BinToAscDec
          mov     di,si
          mov     [di],dh
ExitFromBinToAscDec:
          pop     di
          pop     si
          pop     cx
          pop     edx
          pop     ebx
          pop     eax
          ret
; ENDP BinToAscDecH

          align 16
BinToAscDec2:
          push    eax
          push    si
          push    di
          inc     di
          inc     cx
          inc     cx
          call    BinToAscDecH
          dec     cx
          dec     cx
          mov     si,di
          dec     di
          push    di
          cld
          rep movsb
          mov     byte [di],0x2e
          pop     di
          call    NZInMes
          pop     di
          pop     si
          pop     eax
          ret
; ENDP BinToAscDec2

          global keywaiting,GetCh

          align 16
keywaiting:
          push    ax
          mov     ah,1
          int     16h
          pop     ax
          ret
; ENDP keywaiting

GetCh:

          xor     ah,ah
          int     16h
          or      al,al
          jnz     short .L10
          xchg    ah,al
          add     al,32
          jmp     short .L20
.L10:
          xor     ah,ah
          cmp     al,32
          jb      short .L20
          inc     ah
.L20:
          or      ah,ah
          ret
; ENDP getch

          extern ErrorDiv

          global LongTimerL
          global StartNewTimer,StopNewTimer
          global SetNewInterrupt,RestoreInterrupt
          global SetTimerInterrupt,RestoreTimerInterrupt

SetNewInterrupt:
          push    ds
          push    es
          mov     ax,3500h
          int     21h
          mov     [cs:DivSeg],es
          mov     [cs:DivOfs],bx
          push    cs
          pop     ds
          mov     ax,2500h
          mov     dx,ErrorDiv
          int     21h
          pop     es
          pop     ds

SetTimerInterrupt:
          pushf
          push    ax
          push    bx
          push    dx
          push    ds
          push    es
          mov     ax,3508h
          int     21h
                                        ;          mov     [word cs:TimerOfs],bx
                                        ;          mov     [word cs:TimerSeg],es

          mov     [cs:TimerInt],bx
          mov     [cs:TimerInt+2],es

          mov     ax,2508h
          push    cs
          pop     ds
          mov     dx,CounterClock
          int     21h
          pop     es
          pop     ds
          pop     dx
          pop     bx
          pop     ax
          popf
          ret
TimerInt           dd 0
                                        ;TimerOfs  DW ?
                                        ;TimerSeg  DW ?
DivOfs             dw 0
DivSeg             dw 0
; ENDP SetTimerInterrupt
; ENDP SetNewInterrupt

RestoreInterrupt:
          push    ds
          mov     ax,2500h
          mov     dx,[cs:DivOfs]
          mov     ds,[cs:DivSeg]
          int     21h
          pop     ds
RestoreTimerInterrupt:
          pushf
          push    ax
          push    dx
          push    ds
          mov     ax,2508h
                                        ;          mov     dx,[word cs:TimerOfs]
                                        ;          mov     ds,[word cs:TimerSeg]

          mov     dx,[cs:TimerInt]
          mov     ds,[cs:TimerInt+2]

          int     21h
          pop     ds
          pop     dx
          pop     ax
          popf
          ret
; ENDP RestoreTimerInterrupt
; ENDP RestoreInterrupt

          align 16
CounterClock:
          pushf
          call    far [cs:TimerInt]
          inc     word [cs:LongTimerL]
                                        ;          push    ax
                                        ;          mov     al,20h
                                        ;          out     20h,al
                                        ;          pop     ax
          iret
          align 16
LongTimerL         dw 0
; ENDP CounterClock

          align 16
StartNewTimer:
          push    ax
          cmp     byte [MultiTask],1
          jnz     short NotMultytaskSystem
          hlt
NotMultytaskSystem:
          in      al,61h
          and     al,0FCh
          out     61h,al
          mov     al,36h
          out     43h,al
          xor     al,al
          out     40h,al
          jmp     short $+2
          out     40h,al
          mov     al,0B4h
          out     43h,al
          xor     al,al
          out     42h,al
          jmp     short $+2
          out     42h,al
          in      al,61h
          or      al,01
          out     61h,al
          xor     ax,ax
          mov     [cs:LongTimerL],ax
          pop     ax
          ret
; ENDP StartNewTimer

          align 16
StopNewTimer:
          cli
          mov     ax,[cs:LongTimerL]
          push    ax
          in      al,061h
          and     al,0FCh
          out     061h,al

          in      al,42h
          xchg    ah,al
          in      al,42h
          xchg    ah,al
          neg     ax
          push    ax
          sti
          pop     eax
          ret
; ENDP StopNewTimer

          global InitXMSAccess

InitXMSAccess:

          push    ds
          push    es
          push    fs
          push    gs

          smsw    ax
          shr     ax,01h
          jc      short ErrorVM         ;Exit if we're in VM
          call    Set4GB
          call    EnableA20
                                        ;          jc     ErrorA20 ;Cannot enable A20
                                        ;ErrorA20:
ErrorVM:

          pop     gs
          pop     fs
          pop     es
          pop     ds

          ret

; InitXMSAccess ENDP

GDT:
                   dw nGDTs*8-1,0,0,0
g4GB               dd 0000FFFFh,008F9300h
nGDTs              equ ($-GDT)/8
Set4GB:
          xor     eax,eax
          mov     ax,cs
          shl     eax,04h
          add     eax,GDT
          mov     [cs:GDT+2],eax
          pushf
          cli
          mov     eax,cr0
          inc     ax
          mov     cr0,eax
          jmp     short $+2
          lgdt    [cs:GDT]

          mov     cx,g4GB-GDT
          mov     es,cx
          mov     ds,cx
          mov     fs,cx
          mov     gs,cx
          dec     ax
          mov     cr0,eax
          jmp     short $+2
          popf
          ret

                                        ;In: GS    0 and 4GB limit
                                        ;    IF=0
IsA20Disabled:
          mov     ebx,00100000h         ;BX=0, EBX=1MB
          mov     al,[gs:bx]
          mov     byte [gs:bx],55h
          cmp     byte [gs:ebx],55h
          jne     short IA20DRetn
          mov     byte [gs:bx],0AAh
          cmp     byte [gs:ebx],0AAh
IA20DRetn:
          mov     [gs:bx],al
          ret

EnableA20:
          pushf
          cli
          call    IsA20Disabled
          jne     short EA20Clc
          call    WaitKBInputEmpty
          jnz     short EA20Stc
          mov     al,0D1h
          out     64h,al
          call    WaitKBInputEmpty
          jnz     short EA20Stc
          mov     al,0DFh
          out     60h,al
          call    WaitKBInputEmpty
          jnz     short EA20Stc
          mov     al,0FFh
          out     64h,al
          call    WaitKBInputEmpty
          jnz     short EA20Stc
          xor     cx,cx
          call    IsA20Disabled
          loope   $-3
          loope   EA20Stc

EA20Clc:
          popf
          clc
          ret
EA20Stc:
          popf
          stc
          ret

WaitKBInputEmpty:
          xor     cx,cx
WKBILoop:
          in      al,21h
          in      al,64h
          and     al,02h
          loopnz  WKBILoop
          ret

          global Rnd,SetRnd

          align 16
Rnd:                                    ; Вход EAX - Диапозон генерации. Выход EAX - случайное число
          or      eax,eax
          jz      short NotGeneratedRandomNum
          push    esi
          push    ebx
          push    edx

          mov     esi,eax

          mov     ebx,eax
          sub     eax,eax
          mov     edx,eax
          dec     eax
          div     ebx

          mov     ebx,eax
RndNumIsTheBig:
          mov     eax,[cs:RndNum0]
          mov     edx,[cs:RndNum2]
          xor     eax,edx
          add     [cs:RndNum0],eax
          mov     edx,[cs:RndNum1]
          xor     eax,edx
          add     [cs:RndNum1],eax
          mov     edx,[cs:RndNum2]
          xor     eax,edx
          add     [cs:RndNum2],eax
          sub     edx,edx
          div     ebx
          cmp     eax,esi
          ja      short RndNumIsTheBig

          pop     edx
          pop     ebx
          pop     esi
NotGeneratedRandomNum:
          ret
          align 4
RndNum0            dd 0698B1E04h
RndNum1            dd 011B720FEh
RndNum2            dd 01C6A0068h
; ENDP Rnd
SetRnd:
          mov     dword [cs:RndNum0],0698B1E04h
          mov     dword [cs:RndNum1],011B720FEh
          mov     dword [cs:RndNum2],01C6A0068h
          ret
; ENDP SetRnd

          global NZInMes

          align 16
NZInMes:
          mov     si,di
          push    si
NewZero:
          cmp     byte [si+1],0x30
          jb      short exitMesNoZero
          cmp     byte [si+1],0x39
          ja      short exitMesNoZero
          cmp     byte [si],0x30
          jnz     short exitMesNoZero
          mov     byte [si],0x20
          inc     si
          jmp     short NewZero
exitMesNoZero:
          pop     si
          ret
; ENDP NZInMes

          global CreatePCXfile

CreatePCXfile:
          push    ds
          push    es
          mov     bp,[FileHandle]
          sub     bl,bl
          mov     si,Pal
NextPaleteColor:
          push    bx
          mov     ax,1007h
          int     10h
          mov     bl,bh                 ;Reg.BL := Reg.BH; { Узнаем pеальный номеp pегистpа палитpы }
          mov     ax,1015h              ;Reg.AH := $10;                { Узнаем 3 составляющие цвета }
          int     10h                   ;intr($10, Reg);
          pop     bx
          shl     dh,2
          shl     ch,2
          shl     cl,2
          mov     [si],dh
          mov     [si+1],ch
          mov     [si+2],cl
          add     si,3
          inc     bl
          cmp     bl,16
          jnz     short NextPaleteColor

          mov     ax,[EndProgram]
          mov     es,ax
          sub     di,di
          mov     si,Sign
          mov     cx,64
          rep movsw
          mov     ax,0A000h
          mov     ds,ax
          sub     ax,ax
NextCompressedSTR:
          push    ax
          mov     bx,80
          mul     bx
          mov     si,ax
          sub     cl,cl
NextPloskost:
          mov     dx,03CEh
          mov     al,4
          out     dx,al
          mov     dx,03CFh
          mov     al,cl
          out     dx,al
          xor     dl,dl
          mov     ch,80

NextRepitSimvol:
          lodsb
          inc     dl
          dec     ch
          cmp     al,[si]
          jnz     short NextSimvolDrugoy
          cmp     dl,63
          jz      short CounterFull
          or      ch,ch
          jz      short NextSimvolDrugoy
          jmp     short NextRepitSimvol

NextSimvolDrugoy:
          cmp     dl,1
          jz      short NotRepitSimvol
CounterFull:
          mov     ah,al
          mov     al,0C0h
          or      al,dl
UnNormalIsxod:
          stosb
          call    SaveBuffer
          jc      short BufferWriteError1
          mov     al,ah
NormalIsxod:
          stosb
          call    SaveBuffer
          jc      short BufferWriteError1
          sub     dl,dl
          or      ch,ch                 ;Счетчик строки
          jz      short EndOffLine
          jmp     short NextRepitSimvol
NotRepitSimvol:
          cmp     al,0C0h
          jb      short NormalIsxod
          mov     ah,al
          mov     al,0C1h
          jmp     short UnNormalIsxod

EndOffLine:
          sub     si,80
          inc     cl
          cmp     cl,4
          jnz     short NextPloskost

          pop     ax
          inc     ax
          cmp     ax,480
          jnz     NextCompressedSTR
          call    WriteFile
          jc      short BufferWriteError
          mov     bx,bp
          mov     ah,3Eh
          int     21h
          jmp     short BufferWriteError

BufferWriteError1:
          pop     ax
BufferWriteError:
          pop     es
          pop     ds
          ret
; ENDP CreatePCXfile

SaveBuffer:
          cmp     di,16384
          clc
          jnz     short BufferNoFull
          push    ds
          push    ax
          push    bx
          push    dx
          push    cx
          call    WriteFile
          pop     cx
          pop     dx
          pop     bx
          pop     ax
          pop     ds
          jc      short Write16384BufferError
          sub     di,di
Write16384BufferError:
BufferNoFull:
          ret
; ENDP SaveBuffer

          global WriteFile

WriteFile:                              ; Подпрограмма для чтения или записи файла
          push    es
          pop     ds
          mov     ah,40h                ; Запись
          mov     bx,bp
          mov     cx,di
          push    cx
          sub     dx,dx
          int     21h
          pop     cx
          jc      short ErrorInWriteFile
          cmp     ax,cx
          jz      short NoErrorInWriteFile
ErrorInWriteFile:
          stc
NoErrorInWriteFile:
          ret
; ENDP WriteFile

          global CursorPos,ColorFrame,Rectangle
          global ColorHorLine,ColorVerLine,ColorStr6x8,ColorLine

          align 16
Rectangle:
          push    bx
          push    dx
          jcxz    NotPutRectangle
          jmp     NextHorLine
          align 16
NextHorLine:
          call    ColorHorLine
          inc     bx
          dec     dx
          jnz     short NextHorLine
NotPutRectangle:
          pop     dx
          pop     bx
          ret
; ENDP Rectangle
; Keeps a string for the boxes: si
BoxKeep:
          push    ax
          push    bx
          push    di
          push    si
          cld
          mov     di,[BoxEndp]
BoxNext:
          lodsb
          or      al,al
          jz      short BoxDone
          cmp     di,BoxText+BOXMAX-4
          jae     short BoxDone
          cmp     al,13
          jnz     short BoxNotLine
          mov     byte [di],0
          inc     di
          movzx   bx,byte [BoxSlot]
          inc     byte [BoxSlot]
          cmp     bx,60
          jb      short BoxSlotOk
          mov     bx,60
BoxSlotOk:
          add     bx,bx
          mov     [BoxPtr+bx],di
          jmp     short BoxNext
BoxNotLine:
          mov     [di],al
          inc     di
          cmp     al,17                 ; these have a number after them
          jz      short BoxParam
          cmp     al,23
          jz      short BoxParam
          cmp     al,25
          jnz     short BoxNext
BoxParam:
          lodsb
          mov     [di],al
          inc     di
          jmp     short BoxNext
BoxDone:
          mov     byte [di],0
          mov     [BoxEndp],di
          pop     si
          pop     di
          pop     bx
          pop     ax
          ret

          align 16

ColorFrame:
          call    ColorHorLine
          xchg    cx,dx
          call    ColorVerLine
          add     ax,dx
          call    ColorVerLine
          sub     ax,dx
          xchg    cx,dx
          add     bx,dx
          inc     cx
          call    ColorHorLine
          dec     cx
          sub     bx,dx
          ret
; ENDP ColorFrame

          align 16

ColorLine:
          pusha

          push    ax
          push    cx
          push    dx
          pop     di
          pop     si
          pop     cx

          cmp     cx,si
          jle     short loc_1
          xchg    cx,si
          xchg    di,bx
loc_1:
          sub     si,cx

          mov     dx,3CEh
          mov     ax,bp
          xchg    ah,al
          out     dx,ax

          mov     ah,0A0h
          mov     gs,ax
          mov     ax,0F01h
          out     dx,ax

          mov     ax,8008h
          ror     ah,cl
          shr     cx,3
          imul    bp,bx,50h
          add     bp,cx
          mov     cl,50h
          sub     di,bx
          jge     short loc_2
          neg     cx
          neg     di
loc_2:
          cmp     di,si
          jge     short loc_3
          add     al,80h
          xchg    di,si
loc_3:
          mov     bx,di
          mov     [cs:data_2e],di

          sar     di,1
loc_4:
          out     dx,ax
          or      [gs:bp],al

          sub     di,si

          jl      short loc_5
          cmp     al,0
          jge     short loc_7
          ror     ah,1
          adc     bp,0
          jmp     short loc_6
loc_5:
          add     di,[cs:data_2e]
          ror     ah,1
loc_7:
          adc     bp,cx
loc_6:
          dec     bx
          jge     short loc_4

          popa
          ret
data_2e            dw 0
; ENDP ColorLine

          align 16
ColorHorLine:
          push    ax
          push    bx
          push    cx
          push    dx
          push    di
          push    bp

          jcxz    NotNidedPutHorLine

          call    InitPutLine

          push    cx
          mov     cl,al
          and     cx,7
          mov     bp,cx
          shr     ax,3
          mov     di,ax
          mov     ax,80
          mul     bx
          add     di,ax
          mov     bx,8000h
          ror     bx,cl

          pop     dx
          push    dx
          mov     ax,8
          cmp     dx,ax
          jb      short NoNidetBitCorrect
          and     dl,7
          add     cl,dl
          test    cl,al
          jnz     short NoNidetBitCorrect
          or      dl,al
NoNidetBitCorrect:
          mov     cl,dl
          mov     dx,bx
          jcxz    RoteteOk
Rotate:
          or      bx,dx
          ror     dx,1
          loop    Rotate
RoteteOk:
          mov     ah,bh
          mov     dx,03CEh
          out     dx,ax
          or      [gs:di],al
          inc     di

          pop     cx
          mov     ax,cx
          shr     cx,3
          jcxz    NotNidedPutFullByte
          and     ax,7
          add     ax,bp
          test    al,8
          jnz     short CorrectVstavka
          dec     cx
CorrectVstavka:
          jcxz    NotNidedPutFullByte
          mov     ax,0FF08h
PutFullByte:
          out     dx,ax
          or      [gs:di],al
          inc     di
          loop    PutFullByte
NotNidedPutFullByte:
          mov     ah,bl
          mov     al,8
          out     dx,ax
          or      [gs:di],al
NotNidedPutHorLine:

          pop     bp
          pop     di
          pop     dx
          pop     cx
          pop     bx
          pop     ax
          ret
; ENDP ColorHorLine
          align 16

InitPutLine:
          push    ax
          mov     ax,bp
          shl     ax,8
          mov     dx,03CEh
          out     dx,ax
          mov     ax,0A000h
          mov     gs,ax
          mov     ax,0F01h
          out     dx,ax
          pop     ax
          ret
; ENDP InitPutLine

          align 16
ColorVerLine:
          push    ax
          push    bx
          push    cx
          push    dx
          push    di

          jcxz    NotNidedPutVerLine

          mov     di,ax
          shr     di,3
          push    cx
          mov     cl,al
          mov     ax,8008h
          ror     ah,cl
          pop     cx

          push    ax
          mov     ax,80
          mul     bx
          add     di,ax
          call    InitPutLine
          pop     ax

          mov     bx,50h
.L10:
          out     dx,ax
          or      [gs:di],al
          add     di,bx
          loop    .L10
NotNidedPutVerLine:
          pop     di
          pop     dx
          pop     cx
          pop     bx
          pop     ax
          ret
; ENDP ColorVerLine

          align 16
CursorPos:
          mov     [Ypos6x8],ax
          ret
; ENDP CursorPos

          align 16
ColorStr6x8:
          cmp     byte [BoxCap],0
          jnz     BoxKeep
          push    ax
          push    bx
          push    cx
          push    dx
          push    di
          push    si
          push    bp

          mov     ax,0A000h
          mov     [Prizn],al
          mov     gs,ax
          mov     dx,03CEh
          mov     ax,0F01h
          out     dx,ax

          align 8
NextSimvol6x8:
          cld
          lodsb
          or      al,al
          jne     short TestingUprSimv17

          pop     bp
          pop     si
          pop     di
          pop     dx
          pop     cx
          pop     bx
          pop     ax
          ret
          align 8
TestingUprSimv17:
          test    al,11100000b
          jnz     NotUprSimv25

          cmp     al,17
          jnz     short NotUprSimv17
          lodsb
          mov     [color],al
          jmp     short NextSimvol6x8
          align 8
NotUprSimv17:
          cmp     al,22
          jnz     short NotUprSimv22
          lodsw
          cmp     al,3                  ; the message window's lines
          jnz     short NotMsgRow
          cmp     ah,31
          jb      short NotMsgRow
          cmp     ah,34
          ja      short NotMsgRow
          add     ah,[MsgRows]
NotMsgRow:
          mov     [Xpos6x8],al

          mov     al,[Ypos6x8]
          cmp     al,ah
          jz      short YposNotChanged
          mov     word [Xpos6x8Space],0
YposNotChanged:
          mov     [Ypos6x8],ah
          jmp     short NextSimvol6x8
          align 8
NotUprSimv22:
          cmp     al,13
          jnz     short NotUprSimv13
          inc     byte [Ypos6x8]
          sub     ax,ax
          mov     [Xpos6x8],al
          mov     [Xpos6x8Space],ax
          jmp     short NextSimvol6x8
NotUprSimv13:
          cmp     al,18
          jnz     short NotUprSimv18
          mov     byte [Prizn],1
          jmp     short NextSimvol6x8
NotUprSimv18:
          cmp     al,19
          jnz     short NotUprSimv19
          mov     [Prizn],al
          jmp     short NextSimvol6x8
NotUprSimv19:
          cmp     al,23
          jnz     short NotUprSimv23
          lodsb
          mov     [Xpos6x8],al
          jmp     short NextSimvol6x8
NotUprSimv23:
          cmp     al,31
          jnz     short NotUprSimv31
          add     word [Xpos6x8Space],3
          jmp     NextSimvol6x8
NotUprSimv31:
          cmp     al,30
          jnz     short NotUprSimv30
          mov     word [Xpos6x8Space],0
          jmp     NextSimvol6x8
NotUprSimv30:
          cmp     al,25
          jnz     short NotUprSimv25
          lodsb

NotUprSimv25:

          push    si
          sub     ah,ah
          shl     ax,3
          mov     si,font6x8
          add     si,ax
          xor     ah,ah
          mov     al,[Ypos6x8]          ;В DI адрес вывода на экран
          mov     bx,640                ;В DX остаток в битах
          mul     bx
          add     ax,[YPix]
          push    ax

          mov     al,[Xpos6x8]
          mov     bl,6
          mul     bl
          sub     ax,[Xpos6x8Space]

          mov     bx,8
          div     bx
          pop     di

          add     di,ax
          mov     cl,dl
          mov     bp,bx

          mov     ch,[color]
          mov     dx,03CEh

          align 8
NextByte6x8:
          lodsb

          mov     bh,[Prizn]
          or      bh,bh
          jz      short NullByte
          dec     bh
          jz      short NoNullByte
          or      al,al
          jz      short NullByte
NoNullByte:

          push    ax
          mov     ax,0FC00h
          ror     ax,cl
          mov     bh,al
          mov     al,bl
          out     dx,ax
          sub     ax,ax                 ; програмируем цвет
          out     dx,ax                 ;
          or      [gs:di],al
          mov     ax,bx
          out     dx,ax
          or      [gs:di+1],al
          pop     ax

NullByte:
          shl     ax,8
          ror     ax,cl
          mov     bh,al

          mov     al,bl
          out     dx,ax
          sub     al,al
          mov     ah,ch                 ; програмируем цвет
          out     dx,ax                 ;
          or      [gs:di],al
          mov     ax,bx
          out     dx,ax
          or      [gs:di+1],al

          add     di,80
          dec     bp
          jnz     short NextByte6x8
          inc     byte [Xpos6x8]
          pop     si
          jmp     NextSimvol6x8
; ENDP ColorStr6x8

          global StopMotor

StopMotor:
          mov     bx,40h                ; Остановка мотора дисковода
          mov     gs,bx                 ; на случай запуска с дискеты
          mov     si,bx
          mov     bl,[gs:si]
          or      bl,bl
          jz      short MotorStoped
          mov     byte [gs:si],1
          mov     ecx,01FFFFFFFh
WaitingMotorStop:
          mov     bl,[gs:si]
          or      bl,bl
          jz      short MotorStoped
          dec     ecx
          jnz     short WaitingMotorStop
MotorStoped:
          ret
; ENDP StopMotor

          global HkalaMashMSB

HkalaMashMSB:
          push    ax
          push    si
          mov     bp,3
          mov     si,280
          mov     cx,6
NextLineHkalaMSB:
          push    cx
          mov     ax,372
          xor     bx,bx
          add     bx,si
          mov     cx,51
LinMashtabaCpuSpeed1MSB:
          push    cx
          mov     cx,1
          call    ColorVerLine
          add     ax,5
          pop     cx
          loop    LinMashtabaCpuSpeed1MSB
          add     si,32
          pop     cx
          loop    NextLineHkalaMSB

          mov     ax,372
          mov     cx,5
NextMashtabStrokaMSB:
          push    cx
          add     ax,50
          mov     cx,40+8
          mov     bx,280
NextMashtabStolobecMSB:
          push    cx
          add     bx,4
          mov     cx,1
          call    ColorVerLine
          pop     cx
          loop    NextMashtabStolobecMSB
          pop     cx
          loop    NextMashtabStrokaMSB

          mov     bp,3+8
          mov     ax,372
          mov     bx,280
          mov     cx,192
          call    ColorVerLine
          mov     bx,472
          mov     cx,251
          call    ColorHorLine
          pop     si
          pop     ax
          ret
; ENDP HkalaMashMSB


          global ClearWindowMesages3,ClearWindowMesages2,ClearWindowMesages

ClearWindowMesages3:
          push    ax
          push    bx
          push    cx
          push    dx
          mov     bx,264
          mov     dx,11
          mov     cx,MSGWIDE
          mov     ax,9
          jmp     short GoClearWin
ClearWindowMesages2:
          push    ax
          push    bx
          push    cx
          push    dx
          mov     bx,256
          mov     dx,8
          mov     cx,MSGWIDE
          mov     ax,9
          jmp     short GoClearWin
ClearWindowMesages:
          push    ax
          push    bx
          push    cx
          push    dx
          mov     bx,245
          mov     dx,30
          mov     cx,MSGWIDE
          mov     ax,9
GoClearWin:
          cmp     byte [MsgRows],0
          jnz     short MsgIsWide
          mov     cx,294                ; beside the drive's window
MsgIsWide:
          push    ax
          movzx   ax,byte [MsgRows]
          shl     ax,3
          add     bx,ax
          pop     ax
          push    bp
          xor     bp,bp
          call    Rectangle
          pop     bp
          pop     dx
          pop     cx
          pop     bx
          pop     ax
          ret
; ENDP ClearWindowMesages
; ENDP ClearWindowMesages2
; ENDP ClearWindowMesages3

          global FaindPCIDevice,ReadCfgByte,WriteCfgByte
          global ReadCfgWord,WriteCfgWord

FaindPCIDevice:
          mov     ax,0B102h
          xor     si,si
          int     1Ah
          ret
; ENDP FaindPCIDevice

ReadCfgByte:
          mov     ax,0B108h
          jmp     short GoToInt1A
WriteCfgByte:
          mov     ax,0B10Bh
          jmp     short GoToInt1A
ReadCfgWord:
          mov     ax,0B109h
          jmp     short GoToInt1A
WriteCfgWord:
          mov     ax,0B10Ch
GoToInt1A:
          push    bx
          int     1Ah
          pop     bx
          ret
; ENDP WriteCfgDWord
; ENDP ReadCfgDWord
; ENDP WriteCfgWord
; ENDP ReadCfgWord
; ENDP WriteCfgByte
; ENDP ReadCfgByte

          global ReadPCIConfig,ReadPCIConfigDword,WritePCIConfigDword

          align 2
ReadPCIConfig:                          ;Bh-device Bl-Function ;Return CX-ConfWord
          push    di
          push    bx
          shl     bh,3
          or      bl,bh
          mov     bh,[NumberPCIBus]
          call    ReadCfgWord
          pop     bx
          pop     di
          ret
; ENDP ReadPCIConfig

          align 2
ReadPCIConfigDword:                     ;Bh-device Bl-Function ;Return ECX-ConfDword
          push    di
          push    bx
          mov     ax,0B10Ah
          shl     bh,3
          or      bl,bh
          mov     bh,[NumberPCIBus]
          int     1Ah
          pop     bx
          pop     di
          ret
; ENDP ReadPCIConfigDword

          align 2
WritePCIConfigDword:                    ;Bh-device Bl-Function ; ECX-Dword To Write
          push    di
          push    bx
          mov     ax,0B10Dh
          shl     bh,3
          or      bl,bh
          mov     bh,[NumberPCIBus]
          int     1Ah
          pop     bx
          pop     di
          ret
; ENDP WritePCIConfigDword

          global ClearRightScreen,ClearDownScreen

ClearRightScreen:
          mov     ax,310
          mov     bx,16
          mov     cx,327
          mov     dx,260
          sub     bp,bp
          call    Rectangle
          ret
; ENDP ClearRightScreen

ClearDownScreen:
          mov     ax,8
          mov     bx,278
          mov     cx,626
          mov     dx,196
          sub     bp,bp
          call    Rectangle
          ret
; ENDP ClearDownScreen

UpUgol:
          cmp     cl,25h
          mov     bx,CPUBAR-10-8
          mov     dx,12+8
          jz      short UpUgolGo
          cmp     cl,32h
          mov     bx,411-8+DRVGAP
          jz      short UpUgolGo
          cmp     cl,26h
          mov     dx,12
          mov     bx,CPUBAR-10
          jz      short UpUgolGo
          mov     bx,411+DRVGAP
UpUgolGo:
          push    cx
          mov     cx,10
          add     ax,12
          mov     bp,3+8
          call    ColorHorLine
          mov     cx,dx
          call    ColorVerLine
          pop     ax
          call    BarCursor
          push    si
          mov     si,Mes1738
          call    ColorStr6x8
          pop     si
          call    ColorStr6x8
          mov     word [YPix],0
          ret
; ENDP UpUgol

BarCursor:                              ; the rows below are from when the processor's bar was 5 higher
          cmp     al,30h
          jae     short BarIsDrive
          add     al,(CPUBAR-317)/8
          jmp     CursorPos
BarIsDrive:
          mov     word [YPix],DRVGAP*80
          jmp     CursorPos

          global XtBarStr
XtBarStr:                               ; ColorStr6x8 for the drive bar's box
          mov     word [YPix],DRVGAP*80
          call    ColorStr6x8
          mov     word [YPix],0
          ret

DownUgol:
          mov     bx,CPUBAR+22
          mov     dx,12+8
          mov     bp,8
          cmp     cl,2Bh
          jz      short DownUgolGo
          mov     bx,443+DRVGAP
          cmp     cl,38h
          jz      short DownUgolGo
          sub     bp,bp
          mov     bx,CPUBAR+22
          mov     dx,12
          cmp     cl,2Ah
          jz      short DownUgolGo
          mov     bx,443+DRVGAP
DownUgolGo:
          push    cx
          mov     cx,10
          add     ax,12
          add     bx,bp
          push    bp
          mov     bp,3+8
          call    ColorHorLine
          pop     bp
          sub     bx,bp
          mov     bp,3+8
          sub     bx,cx
          dec     bx
          mov     cx,dx
          call    ColorVerLine
          pop     ax
          call    BarCursor
          push    si
          mov     si,Mes1738
          call    ColorStr6x8
          pop     si
          call    ColorStr6x8
          mov     word [YPix],0
          ret
; ENDP DownUgol

          global SkaleHDD,Skale,PrintSravnenieCPU,PrintSravnenieHDD,PrintSravnenieCD

Skale:                                  ;Выбор масштаба 1:1, 1:4 или 1:16 по макс. значению
          mov     cx,3                  ; The scales end at 700, 2800, 11200 and 22400 for the processor
          mov     byte [SkaleProc],1
NextLoopSkaleProc:
          cmp     ax,335
          jb      short PrnScale
          shr     ax,1
          inc     byte [SkaleProc]
          cmp     cx,1                  ; the last one is twice the one before, the others 4 times
          je      short SkaleTwice
          shr     ax,1
SkaleTwice:
          loop    NextLoopSkaleProc
          cmp     ax,350                ; full only beyond its end
          jb      short PrnScale
          mov     ax,350
PrnScale:
          ret
; ENDP Skale

SkaleHDD:                               ; eax: drive speed index -> ax: dots of the bar, SkaleProc 1-6.
          push    ebx                   ; The scales end at 350, 1400, 2800, 11200, 112000 and 1000000
          push    ecx
          push    edx
          push    si
          mov     si,HDDSkales
          mov     byte [SkaleProc],1
          mov     ebx,eax
NextSkaleHDD:
          mov     eax,ebx
          xor     edx,edx
          movzx   ecx,word [si]
          div     ecx
          cmp     eax,335
          jb      short SkaleHDDFound
          add     si,2
          inc     byte [SkaleProc]
          cmp     byte [SkaleProc],6
          jbe     short NextSkaleHDD
          mov     byte [SkaleProc],6
          mov     ax,350
SkaleHDDFound:
          pop     si
          pop     edx
          pop     ecx
          pop     ebx
          ret
; ENDP SkaleHDD

PrintSravnenieCPU:
          mov     bp,3+8
          cmp     byte [SkaleProc],1
          jnz     Not1x1CPU

          mov     ax,273/2
          mov     cx,01A25h
          mov     si,CPUpII233          ;273%
          call    UpUgol

          mov     ax,676/2
          mov     cx,322Ah
          mov     si,CPUAthlon600       ;678%
          call    DownUgol

          mov     ax,563/2
          mov     cx,322Bh
          mov     si,CPUK63500          ;563%
          call    DownUgol

          mov     ax,383/2
          mov     cx,232Ah
          mov     si,CPUCeleron333      ;383%
          call    DownUgol

          mov     ax,351/2
          mov     cx,0202Bh
          mov     si,CPUpII300          ;351
          call    DownUgol

          mov     ax,464/2
          mov     cx,2A25h
          mov     si,CPUpII400          ;464
          call    UpUgol

          mov     ax,582/2
          mov     cx,2E26h
          mov     si,CPUCeleron500      ;582
          call    UpUgol

          mov     ax,100/2
          mov     cx,0726h
          mov     si,CPUp54c133         ;100
          call    UpUgol

          mov     ax,169/2
          mov     cx,0112Bh
          mov     si,CPUMII233          ;169
          call    DownUgol

          mov     ax,178/2
          mov     cx,0122Ah
          mov     si,CPUp55c233         ;178
          call    DownUgol

          mov     ax,307/2
          mov     cx,01D26h
          mov     si,CPUK62266          ;308
          call    UpUgol

          mov     ax,20/2
          mov     cx,052Ah
          mov     si,CPUi486dx250       ;20
          call    DownUgol

          mov     ax,44/2
          mov     cx,0725h              ;0725
          mov     si,CPUam5x86133       ;44
          call    UpUgol

          mov     ax,3/2+1
          mov     cx,032Bh
          mov     si,CPUi386dx40        ;3
          call    DownUgol

          mov     ax,206/2
          mov     cx,1225h              ;0725
          mov     si,CPUp6200           ;206
          call    UpUgol

          ret
Not1x1CPU:
          cmp     byte [SkaleProc],2
          jnz     Not1x4CPU

          mov     ax,100/2/4
          mov     cx,00525h
          mov     si,CPUp54c133
          call    UpUgol

          mov     ax,178/2/4
          mov     cx,00726h
          mov     si,CPUp55c233
          call    UpUgol

          mov     ax,351/2/4
          mov     cx,00A2Bh
          mov     si,CPUpII300
          call    DownUgol

          mov     ax,518/2/4
          mov     cx,00E2Ah
          mov     si,CPUpII450
          call    DownUgol

          mov     ax,966/2/4
          mov     cx,01725h
          mov     si,CPUAthlon800
          call    UpUgol

          mov     ax,1084/2/4
          mov     cx,01A26h
          mov     si,CPUpIII933
          call    UpUgol

          mov     ax,1377/2/4
          mov     cx,0202Bh
          mov     si,CPUCeleron1200
          call    DownUgol

          mov     ax,1669/2/4
          mov     cx,0262Ah
          mov     si,CPUAthlon1400
          call    DownUgol

          mov     ax,1884/2/4
          mov     cx,02A25h
          mov     si,CPUP42400
          call    UpUgol

          mov     ax,2000/2/4
          mov     cx,02D26h
          mov     si,CPUP42800
          call    UpUgol

          mov     ax,2500/2/4
          mov     cx,02E2Bh
          mov     si,CPUA643200
          call    DownUgol
          ret
Not1x4CPU:
          cmp     byte [SkaleProc],3
          jnz     Not1x16CPU

          mov     ax,307/2/16
          mov     cx,00525h
          mov     si,CPUK62266
          call    UpUgol

          mov     ax,1377/2/16
          mov     cx,00A2Bh
          mov     si,CPUCeleron1200
          call    DownUgol

          mov     ax,2000/2/16
          mov     cx,00C2Ah
          mov     si,CPUP42800
          call    DownUgol

          mov     ax,2500/2/16
          mov     cx,01025h
          mov     si,CPUA643200
          call    UpUgol

          mov     ax,3900/2/16
          mov     cx,01726h
          mov     si,CPUA64FX57
          call    UpUgol

          mov     ax,5150/2/16
          mov     cx,01E2Bh
          mov     si,CPUCore2E8400
          call    DownUgol

          mov     ax,7150/2/16
          mov     cx,0282Ah
          mov     si,CPUi7980X
          call    DownUgol

          mov     ax,8500/2/16
          mov     cx,02F25h
          mov     si,CPUi72600K
          call    UpUgol

          mov     ax,9500/2/16
          mov     cx,02F2Bh
          mov     si,CPUG3220
          call    DownUgol

          mov     ax,11000/2/16
          mov     cx,03426h
          mov     si,CPUi74790K
          call    UpUgol
          ret
Not1x16CPU:

          mov     ax,2000/2/32
          mov     cx,00826h
          mov     si,CPUP42800
          call    UpUgol

          mov     ax,3900/2/32
          mov     cx,00D2Bh
          mov     si,CPUA64FX57
          call    DownUgol

          mov     ax,5150/2/32
          mov     cx,0112Ah
          mov     si,CPUCore2E8400
          call    DownUgol

          mov     ax,7150/2/32
          mov     cx,01625h
          mov     si,CPUi7980X
          call    UpUgol

          mov     ax,8500/2/32
          mov     cx,01926h
          mov     si,CPUi72600K
          call    UpUgol

          mov     ax,11000/2/32
          mov     cx,0202Bh
          mov     si,CPUi74790K
          call    DownUgol
          ret
; ENDP PrintSravnenieCPU

PrintSravnenieHDD:
          mov     bp,3+8
          cmp     byte [SkaleProc],1
          jnz     short Not1x1HDD

          mov     ax,141
          mov     cx,01A33h
          mov     si,HDDMPA3026         ;141%
          call    UpUgol

          mov     ax,200
          mov     cx,02438h
          mov     si,HDDQFBSE3530       ;200
          call    DownUgol

          mov     ax,214
          mov     cx,02637h
          mov     si,HDDQFBEL51A        ;214
          call    DownUgol

          mov     ax,92
          mov     cx,01237h
          mov     si,HDDST32122A        ;92
          call    DownUgol

          mov     ax,56
          mov     cx,00C38h
          mov     si,HDDPLS31274A       ;56
          call    DownUgol

          mov     ax,100
          mov     cx,01432h
          mov     si,HDDWDC21600        ;100%
          call    UpUgol

          mov     ax,256
          mov     cx,02E32h
          mov     si,HDDQFBEX32Asm      ;256%
          call    UpUgol

          mov     ax,308
          mov     cx,03033h
          mov     si,HDDQFBLCT1507      ;308%
          call    UpUgol

          mov     ax,16
          mov     cx,0533h
          mov     si,HDDST3491A         ;16%
          call    UpUgol

          mov     ax,3
          mov     cx,0332h
          mov     si,HDDSHD3062A        ;3%
          call    UpUgol
          ret
Not1x1HDD:
          cmp     byte [SkaleProc],2
          jnz     short Not1x4HDD

          mov     ax,238
          mov     cx,2533h
          mov     si,HDDMaxtor6L040J2   ;950/4%
          call    UpUgol

          mov     ax,137
          mov     cx,1A32h
          mov     si,HDDMaxtor90651U2   ;547/4%
          call    UpUgol

          mov     ax,54
          mov     cx,0C38h
          mov     si,HDDQFBEL51A        ;214/4
          call    DownUgol

          mov     ax,197
          mov     cx,2437h
          mov     si,HDDIBMDTLA307030   ;788/4
          call    DownUgol

          mov     ax,90
          mov     cx,0D37h
          mov     si,HDDMPE3064AT       ;360/4
          call    DownUgol

          mov     ax,173
          mov     cx,2038h
          mov     si,HDDQFBLM957        ;692/4
          call    DownUgol

          mov     ax,110
          mov     cx,0C33h
          mov     si,HDDQFBLCT10        ;440/4%
          call    UpUgol

          mov     ax,25
          mov     cx,0332h
          mov     si,HDDWDC21600        ;100/4%
          call    UpUgol

          ret
Not1x4HDD:
          cmp     byte [SkaleProc],3
          jnz     short Not1x8HDD

          mov     ax,118
          mov     cx,1632h
          mov     si,HDDMaxtor6L040J2   ;950/8
          call    UpUgol

          mov     ax,97
          mov     cx,1337h
          mov     si,HDDIBMDTLA307030   ;778/8
          call    DownUgol

          mov     ax,12
          mov     cx,0232h
          mov     si,HDDQFBSE3530       ;200/8
          call    UpUgol

          mov     ax,45
          mov     cx,0B38h
          mov     si,HDDMPE3064AT       ;360/8
          call    DownUgol

          mov     ax,55
          mov     cx,0C33h
          mov     si,HDDQFBLCT10        ;440/8
          call    UpUgol

          ret
Not1x8HDD:
          cmp     byte [SkaleProc],4
          jnz     short Not1x32HDD

          mov     ax,30
          mov     cx,0833h
          mov     si,HDDMaxtor6L040J2   ;950/32
          call    UpUgol

          mov     ax,14
          mov     cx,0637h
          mov     si,HDDQFBLCT10        ;440/32
          call    DownUgol
          ret
Not1x32HDD:
          cmp     byte [SkaleProc],5
          jnz     Not1x320HDD

          mov     ax,3
          mov     cx,0432h
          mov     si,HDDMaxtor6L040J2   ;950/320
          call    UpUgol

          mov     ax,1
          mov     cx,0438h
          mov     si,HDDQFBLCT10        ;440/320
          call    DownUgol

          mov     ax,62
          mov     cx,0E37h
          mov     si,HDDLimit33         ;20000/320
          call    DownUgol

          mov     ax,116
          mov     cx,1733h
          mov     si,HDDLimit66         ;37000/320
          call    UpUgol

          mov     ax,266
          mov     cx,2B33h
          mov     si,HDDLimitPCI        ;85000/320
          call    UpUgol

          mov     ax,328
          mov     cx,2E37h
          mov     si,HDDLimit150        ;105000/320
          call    DownUgol

          ret
Not1x320HDD:
          mov     ax,7
          mov     cx,0432h
          mov     si,HDDLimit33         ;20000/2857
          call    UpUgol

          mov     ax,12
          mov     cx,0538h
          mov     si,HDDLimit66         ;37000/2857
          call    DownUgol

          mov     ax,29
          mov     cx,0833h
          mov     si,HDDLimitPCI        ;85000/2857
          call    UpUgol

          mov     ax,36
          mov     cx,0937h
          mov     si,HDDLimit150        ;105000/2857
          call    DownUgol

          mov     ax,217
          mov     cx,2733h
          mov     si,HDDLimit300        ;620000/2857
          call    UpUgol
          ret
; ENDP PrintSravnenieHDD

PrintSravnenieCD:
          mov     bp,3+8
          cmp     byte [SkaleProc],1
          jnz     short Not1x1CD

          mov     ax,52
          mov     cx,0C38h
          mov     si,SamSCR830          ;52
          call    DownUgol

          mov     ax,54
          mov     cx,0C33h
          mov     si,SonyCDU311         ;53
          call    UpUgol

          mov     ax,261
          mov     cx,2833h
          mov     si,SonyCDU701         ;261
          call    UpUgol

          mov     ax,150
          mov     cx,01C32h
          mov     si,CD2421E            ;150
          call    UpUgol

          mov     ax,315
          mov     cx,2A37h
          mov     si,TEAC540E           ;315
          call    DownUgol

          mov     ax,183
          mov     cx,02238h
          mov     si,CDP585             ;183%
          call    DownUgol

          mov     ax,12
          mov     cx,0537h
          mov     si,SamSCR630          ;12%
          call    DownUgol

          mov     ax,104
          mov     cx,1437h
          mov     si,CDP584             ;104%
          call    DownUgol

          mov     ax,17
          mov     cx,0632h
          mov     si,HPCDW7100          ;17%
          call    UpUgol
          ret
Not1x1CD:
          cmp     byte [SkaleProc],2
          jnz     short Not1x4CD

          mov     ax,261/4
          mov     cx,0232h
          mov     si,SonyCDU701         ;261
          call    UpUgol

          mov     ax,183/4
          mov     cx,0A38h
          mov     si,CDP585             ;183
          call    DownUgol

          mov     ax,392/4
          mov     cx,1337h
          mov     si,LG8400B            ;392
          call    DownUgol

          mov     ax,453/4
          mov     cx,1632h
          mov     si,SonyCDU4821        ;453
          call    UpUgol

          mov     ax,508/4
          mov     cx,1833h
          mov     si,AsusCDS450A
          call    UpUgol

Not1x4CD:
          ret
; ENDP PrintSravnenieCD

          global DetectRiseCodeName,DetectIDTCodeName
          global DetectCyrixCodeName,DetectIntelCodeName,DetectAMDCodeName

DetectRiseCodeName:
          mov     si,MesRiseMP6
          cmp     ax,5*256+0
          jz      short DetectedRiseCodeName
          mov     si,MesRiseMP6018
          cmp     ax,5*256+2
          jz      short DetectedRiseCodeName
          stc
          ret
DetectedRiseCodeName:
          clc
          ret
; ENDP DetectRiseCodeName

DetectIDTCodeName:
          mov     si,MesIDTC6
          cmp     ax,5*256+4
          jz      short DetectedIDTCodeName
          mov     si,MesIDTW2
          cmp     ax,5*256+8
          jz      short DetectedIDTCodeName
          mov     si,MesIDTW3
          cmp     ax,5*256+9
          jz      short DetectedIDTCodeName
          mov     si,MesCyrixIIISamuel
          cmp     ax,6*256+6
          jz      short DetectedCyrixCodeName
          mov     si,MesCyrixIIISamuel2
          cmp     ax,6*256+7
          jnz     short NotSamuel2OrEzraCodeName
          mov     esi,MesCyrixIIISamuel2
          cmp     byte [CPUstepping],7
          jbe     short DetectedIDTCodeName
          mov     esi,MesCyrixIIIEzra
          jmp     DetectedIDTCodeName
NotSamuel2OrEzraCodeName:
          mov     esi,MesCyrixIIIEzraT
          cmp     ax,6*256+8
          jz      short DetectedIDTCodeName
          mov     esi,MesCyrixIIINehemiah
          cmp     ax,6*256+9
          jz      short DetectedIDTCodeName
          stc
          ret
DetectedIDTCodeName:
          clc
          ret
; ENDP DetectIDTCodeName

DetectCyrixCodeName:
          mov     si,MesCyrixM1SC
          cmp     ax,4*256+9
          jz      short DetectedCyrixCodeName
          mov     si,MesCyrixGX86
          cmp     ax,4*256+4
          jz      short DetectedCyrixCodeName
          mov     si,MesCyrixM1
          cmp     ax,5*256+2
          jz      short DetectedCyrixCodeName
          mov     si,MesCyrixM2
          cmp     ax,6*256+0
          jz      short DetectedCyrixCodeName
          mov     si,MesCyrixIIIJoshua
          cmp     ax,6*256+5
          jz      short DetectedCyrixCodeName

          stc
          ret
DetectedCyrixCodeName:
          clc
          ret
; ENDP DetectCyrixCodeName

DetectIntelCodeName:
          mov     si,MesIntelP4100
          cmp     ax,4*256+0
          jz      DetectedIntelCodeName
          mov     si,MesIntelP4080
          cmp     ax,4*256+1
          jz      DetectedIntelCodeName
          mov     si,MesIntelP4S
          cmp     ax,4*256+2
          jz      DetectedIntelCodeName
          mov     si,MesIntelP24
          cmp     ax,4*256+3
          jz      DetectedIntelCodeName
          cmp     ax,4*256+7
          jz      DetectedIntelCodeName
          mov     si,MesIntelP23
          cmp     ax,4*256+5
          jz      DetectedIntelCodeName
          mov     si,MesIntelP24C
          cmp     ax,4*256+8
          jz      DetectedIntelCodeName
          cmp     ax,4*256+9
          jz      DetectedIntelCodeName
          mov     si,MesIntelP5
          cmp     ax,5*256+0
          jz      DetectedIntelCodeName
          cmp     ax,5*256+1
          jz      DetectedIntelCodeName
          mov     si,MesIntelP54C
          cmp     ax,5*256+2
          jz      DetectedIntelCodeName
          cmp     ax,5*256+7
          jz      DetectedIntelCodeName
          mov     si,MesIntelP24T
          cmp     ax,5*256+3
          jz      DetectedIntelCodeName
          mov     si,MesIntelP55C
          cmp     ax,5*256+4
          jz      DetectedIntelCodeName
          mov     si,MesIntelTilamook
          cmp     ax,5*256+8
          jz      DetectedIntelCodeName
          mov     si,MesIntelP6
          cmp     ax,6*256+0
          jz      DetectedIntelCodeName
          mov     si,MesIntelP6035
          cmp     ax,6*256+1
          jz      DetectedIntelCodeName
          mov     si,MesIntelKlamath
          cmp     ax,6*256+3
          jnz     short NoIntelKlamathOrP6T
          cmp     byte [CPUtype],0
          jz      DetectedIntelCodeName
          mov     si,MesIntelP6T
          jmp     DetectedIntelCodeName

NoIntelKlamathOrP6T:
          mov     si,MesIntelDeshutes
          cmp     ax,6*256+5
          jnz     short NoIntelCovingtonDeshutes
          cmp     byte [RegEDXCPUIDlevel2],40h
          jnz     DetectedIntelCodeName
          mov     si,MesIntelCovington
          jmp     DetectedIntelCodeName

NoIntelCovingtonDeshutes:

          mov     si,MesIntelMendocino
          cmp     ax,6*256+6
          jnz     short NoIntelMendocinoDixon
          cmp     byte [RegEDXCPUIDlevel2],42h
          jnz     short DetectedIntelCodeName
          mov     si,MesIntelDixon
          jmp     short DetectedIntelCodeName

NoIntelMendocinoDixon:

          mov     si,MesIntelKatmai
          cmp     ax,6*256+7
          jnz     short NoIntelKatmaiTanner
          cmp     byte [RegEDXCPUIDlevel2],43h
          jbe     short DetectedIntelCodeName
          mov     si,MesIntelTanner
          jmp     short DetectedIntelCodeName

NoIntelKatmaiTanner:
          mov     si,MesIntelCoppermine
          cmp     ax,6*256+8
          jnz     short NoIntelCoppermineCascades
          cmp     byte [BrandID],3
          jnz     short DetectedIntelCodeName
          mov     si,MesIntelCascades
          jmp     short DetectedIntelCodeName

NoIntelCoppermineCascades:
          cmp     ax,6*256+0Ah
          jnz     short NoIntelCascadesA
          mov     si,MesIntelCascadesA
          cmp     byte [BrandID],3
          jz      short DetectedIntelCodeName
NoIntelCascadesA:
          mov     si,MesIntelTualatin
          cmp     ax,6*256+0Bh
          jz      short DetectedIntelCodeName

          mov     si,MesIntelMerced
          cmp     ah,7
          jz      short DetectedIntelCodeName

          cmp     ah,0Fh
          jnz     NoIntelExtendFamily
          cmp     byte [IntelExtendedFamily],0
          jnz     NoIntelP4core

          mov     si,MesIntelWillamette
          or      al,al
          jz      short DetectedIntelCodeName
          cmp     al,1
          jz      short DetectedIntelCodeName
          mov     si,MesIntelNorthwood
          cmp     al,2
          jz      short DetectedIntelCodeName
          mov     si,MesIntelPrescott
          cmp     al,3
          jz      short DetectedIntelCodeName
NoIntelP4core:
          cmp     byte [IntelExtendedFamily],1
          mov     si,MesIntelMcKinley
          jz      short DetectedIntelCodeName

NoIntelMcKinley:
NoIntelExtendFamily:

          stc
          ret
DetectedIntelCodeName:
          clc
          ret
; ENDP DetectIntelCodeName

DetectAMDCodeName:
          mov     si,MesAMDP24
          cmp     ax,4*256+3
          jz      DetectedAMDCodeName
          cmp     ax,4*256+7
          jz      DetectedAMDCodeName
          mov     si,MesAMDP24C
          cmp     ax,4*256+8
          jz      DetectedAMDCodeName
          cmp     ax,4*256+9
          jz      DetectedAMDCodeName
          mov     si,MesAMDX5
          cmp     ax,4*256+0Eh
          jz      DetectedAMDCodeName
          cmp     ax,4*256+0Fh
          jz      DetectedAMDCodeName
          mov     si,MesAMDSSA5
          cmp     ax,5*256+0
          jz      DetectedAMDCodeName
          mov     si,MesAMD5k86
          cmp     ax,5*256+1
          jz      DetectedAMDCodeName
          cmp     ax,5*256+2
          jz      DetectedAMDCodeName
          cmp     ax,5*256+3
          jz      DetectedAMDCodeName
          mov     si,MesAMDK6030
          cmp     ax,5*256+6
          jz      DetectedAMDCodeName
          mov     si,MesAMDK6025
          cmp     ax,5*256+7
          jz      DetectedAMDCodeName
          mov     si,MesAMDChomper
          cmp     ax,5*256+8
          jnz     short DetectedAMDSharptooth

          cmp     byte [CPUstepping],8
          jb      short AMDChomperDetected
          mov     si,MesAMDChomperXT
AMDChomperDetected:
          jmp     short DetectedAMDCodeName

DetectedAMDSharptooth:
          mov     si,MesAMDSharptooth
          cmp     ax,5*256+9
          jz      short DetectedAMDCodeName
          mov     si,MesAMDk63plus
          cmp     ax,5*256+0Dh
          jz      short DetectedAMDCodeName
          mov     si,MesAMDK7ES
          cmp     ax,6*256+0
          jz      short DetectedAMDCodeName
          mov     si,MesAMDK7
          cmp     ax,6*256+1
          jz      short DetectedAMDCodeName
          mov     si,MesAMDK75
          cmp     ax,6*256+2
          jz      short DetectedAMDCodeName
          mov     si,MesAMDSpitfire
          cmp     ax,6*256+3
          jz      short DetectedAMDCodeName
          mov     si,MesAMDThunderbird
          cmp     ax,6*256+4
          jz      short DetectedAMDCodeName
          mov     si,MesAMDPalomino
          cmp     ax,6*256+6
          jz      short DetectedAMDCodeName
          mov     si,MesAMDMorgan
          cmp     ax,6*256+7
          jz      short DetectedAMDCodeName
          mov     si,MesAMDThoroughbred
          cmp     ax,6*256+8
          jz      short DetectedAMDCodeName
          mov     si,MesAMDBarton
          cmp     ax,6*256+10
          jz      short DetectedAMDCodeName
          cmp     ah,0Fh
          jnz     short NoAMDExtendedFam
          cmp     byte [IntelExtendedFamily],0
          jnz     short NotK8Fam
          mov     si,MesAMDSledgeHammer
          cmp     al,5
          jz      short DetectedAMDCodeName
NotK8Fam:

NoAMDExtendedFam:

NotAMDmodel6364:
          stc
          ret
DetectedAMDCodeName:
          clc
          ret
; ENDP DetectAMDCodeName

          global LaterP6
; Carry if this is Intel's family 6, but newer than the Pentium III. Those have a high
; half of the model number, or 9 and from 12 on: MSR 2Ah and 17h mean something else there,
; and cpu.h knows their multiplier.
LaterP6:
          cmp     byte [CPUfamily],6
          jne     short .no
          cmp     byte [IntelExtendedModel],0
          jne     short .yes
          cmp     byte [CPUmodel],9
          je      short .yes
          cmp     byte [CPUmodel],0Ch
          jae     short .yes
.no:
          clc
          ret
.yes:
          stc
          ret

          global GetIntelClockRatio,GetK6ClockRatio,GetK7ClockRatio,GetCyrixIIIClockRatio,GetSamuelClockRatio

GetIntelClockRatio:

          cmp     byte [CPUfamily],0Fh
          jnz     short NotIntelP4ProcesorForGetClockMult
          cmp     byte [IntelExtendedFamily],0
          jnz     short NotIntelP4ProcesorForGetClockMult
          cmp     byte [CPUmodel],2
          ja      short NotIntelP4ProcesorForGetClockMult
          jz      short IntelP4NortwoodProcesorForGetClockMult

          shr     eax,8
          and     eax,0Fh
          cmp     al,8
          jae     short .L01
          add     al,16
.L01:
          cmp     al,12
          jae     short .L02
          sub     al,al
.L02:
          mov     bl,100
          mul     bl

          mov     bx,ax
          jmp     DetectClockRatio

IntelP4NortwoodProcesorForGetClockMult:
          shr     eax,24
          and     al,11111b
          mov     bl,100
          mul     bl
          mov     bx,ax
          jmp     DetectClockRatio

NotIntelP4ProcesorForGetClockMult:
          cmp     byte [CPUfamily],06h
          jnz     NotIntelP6Core
          call    LaterP6
          jc      NotIntelP6Core
          shr     eax,22
          cmp     byte [CPUmodel],8
          jb      short GetOldMultiplier
          jnz     short Non683ClockRatio
          cmp     byte [CPUstepping],3
          jb      short GetOldMultiplier
Non683ClockRatio:
          cmp     byte [CPUmodel],0Bh
          jz      DetectedTualatin

          test    eax,100000b
          jz      short GetOldMultiplier
DetectedTualatin:
          and     al,0Fh
          mov     bx,850
          cmp     al,0110b
          jz      short Detect683ClockRatio
          mov     bx,900
          cmp     al,0000b
          jz      short Detect683ClockRatio
          mov     bx,950
          cmp     al,0100b
          jz      short Detect683ClockRatio
          mov     bx,1000
          cmp     al,1011b
          jz      short Detect683ClockRatio
          mov     bx,1050
          cmp     al,1111b
          jz      short Detect683ClockRatio
          mov     bx,1100
          cmp     al,0001b
          jz      short Detect683ClockRatio
          mov     bx,1150
          cmp     al,0101b
          jz      short Detect683ClockRatio
          mov     bx,1200
          cmp     al,0010b
          jz      short Detect683ClockRatio
          sub     bx,bx
Detect683ClockRatio:
          jmp     short DetectClockRatio
GetOldMultiplier:
          and     al,0Fh
          mov     bx,200
          cmp     al,0011b
          jz      short DetectClockRatio
          mov     bx,250
          cmp     al,0111b
          jz      short DetectClockRatio
          mov     bx,300
          cmp     al,0001b
          jz      short DetectClockRatio
          mov     bx,350
          cmp     al,0101b
          jz      short DetectClockRatio
          mov     bx,400
          cmp     al,0010b
          jz      short DetectClockRatio
          mov     bx,450
          cmp     al,0110b
          jz      short DetectClockRatio
          mov     bx,500
          cmp     al,0000b
          jz      short DetectClockRatio
          mov     bx,550
          cmp     al,0100b
          jz      short DetectClockRatio
          mov     bx,600
          cmp     al,1011b
          jz      short DetectClockRatio
          mov     bx,650
          cmp     al,1111b
          jz      short DetectClockRatio
          mov     bx,700
          cmp     al,1001b
          jz      short DetectClockRatio
          mov     bx,750
          cmp     al,1101b
          jz      short DetectClockRatio
          mov     bx,800
          cmp     al,1010b
          jz      short DetectClockRatio
          mov     bx,850
          cmp     al,1110b
          jz      short DetectClockRatio
          mov     bx,900
          cmp     al,1000b
          jz      short DetectClockRatio
          mov     bx,950
DetectClockRatio:
          mov     [ClockRatio],bx
NotIntelP6Core:
          ret
; ENDP GetIntelClockRatio

GetK6ClockRatio:
          and     al,07h
          mov     bx,250
          cmp     byte [CPUmodel],0Dh
          jnz     short AMD018detect    ;0,18mkm 2.5=2.0
          mov     bx,200
AMD018detect:
          cmp     al,100b
          jz      short DetectAMDClockRatio
          mov     bx,300
          cmp     al,101b
          jz      short DetectAMDClockRatio
          mov     bx,600
          cmp     al,110b
          jz      short DetectAMDClockRatio
          mov     bx,350
          cmp     al,111b
          jz      short DetectAMDClockRatio
          mov     bx,450
          cmp     al,000b
          jz      short DetectAMDClockRatio
          mov     bx,500
          cmp     al,001b
          jz      short DetectAMDClockRatio
          mov     bx,400
          cmp     al,010b
          jz      short DetectAMDClockRatio
          mov     bx,550
DetectAMDClockRatio:
          mov     [ClockRatio],bx
          ret
; ENDP GetK6ClockRatio

GetK7ClockRatio:

          shr     eax,18h
          cmp     byte [CPUmodel],6
          jb      short NoPalominoOrMorgan
          and     ax,1Fh

          mov     bx,300
          cmp     al,10000b
          jz      short DetectAMDPalominoOrMorganMultOK
          mov     bx,350
          cmp     al,10001b
          jz      short DetectAMDPalominoOrMorganMultOK
          mov     bx,400
          cmp     al,10010b
          jz      short DetectAMDPalominoOrMorganMultOK
          mov     bx,450
          cmp     al,10011b
          jz      short DetectAMDPalominoOrMorganMultOK
          test    al,10000b
          jnz     short GetPalominoOrMorganNewMult

NoPalominoOrMorgan:
          and     ax,0Fh
GetPalominoOrMorganNewMult:
          inc     ax
          mov     cx,ax
          mov     bx,250
NextK7MultiplierDetect:
          add     bx,50
          loop    NextK7MultiplierDetect
          cmp     byte [CPUmodel],2
          jbe     short NotAMDDuronOrTBird

          cmp     byte [CPUmodel],7
          jbe     short NotAMDTBred
          add     bx,800
          jmp     short DetectAMDTBredOK

NotAMDTBred:
          cmp     bx,300
          jnz     short NotAMD11x
          mov     bx,1100
          jmp     short DetectAMDDuronOrTBirdOK
NotAMD11x:
          cmp     bx,350
          jnz     short NotAMD115x
          mov     bx,1150
          jmp     short DetectAMDDuronOrTBirdOK
NotAMD115x:
          cmp     bx,400
          jnz     short NotAMD12x
          mov     bx,1200
          jmp     short DetectAMDDuronOrTBirdOK
NotAMD12x:
          cmp     bx,450
          jnz     short NotAMD125x
          mov     bx,1250
NotAMD125x:

NotAMDDuronOrTBird:

DetectAMDTBredOK:
DetectAMDDuronOrTBirdOK:
DetectAMDPalominoOrMorganMultOK:

          mov     [ClockRatio],bx
NotDetectK7Multiplier:
          ret
; ENDP GetK7ClockRatio

GetCyrixIIIClockRatio:
          shr     eax,22
          and     al,1111b
          mov     bx,300
          cmp     al,0001b
          jz      short DetectCyrixIIIClockRatio
          mov     bx,400
          cmp     al,0010b
          jz      short DetectCyrixIIIClockRatio
          mov     bx,500
          cmp     al,0011b
          jz      short DetectCyrixIIIClockRatio
          mov     bx,250
          cmp     al,0100b
          jz      short DetectCyrixIIIClockRatio
          mov     bx,350
          cmp     al,0101b
          jz      short DetectCyrixIIIClockRatio
          mov     bx,450
          cmp     al,0110b
          jz      short DetectCyrixIIIClockRatio
          mov     bx,550
          cmp     al,0111b
          jz      short DetectCyrixIIIClockRatio
          mov     bx,600
          cmp     al,1000b
          jz      short DetectCyrixIIIClockRatio
          mov     bx,700
          cmp     al,1001b
          jz      short DetectCyrixIIIClockRatio
          mov     bx,650
          cmp     al,1010b
          jz      short DetectCyrixIIIClockRatio
          cmp     al,1100b
          jz      short DetectCyrixIIIClockRatio
          mov     bx,750
          cmp     al,1011b
          jz      short DetectCyrixIIIClockRatio
          cmp     al,1101b
          jnz     short NotDetectCyrixIIIMultiplier

DetectCyrixIIIClockRatio:
          mov     [ClockRatio],bx
NotDetectCyrixIIIMultiplier:
          ret
; ENDP GetCyrixIIIClockRatio

GetSamuelClockRatio:
          shr     eax,22
          and     al,1111b
          cmp     byte [CPUmodel],07h
          jnz     short NotSamuel2Detected
          mov     bx,1000
          cmp     al,0011b
          jz      DetectSamuelClockRatio
          mov     bx,1100
          cmp     al,0111b
          jz      short DetectSamuelClockRatio
          mov     bx,900
          cmp     al,1000b
          jz      short DetectSamuelClockRatio
          mov     bx,1200
          cmp     al,1100b
          jz      short DetectSamuelClockRatio
          mov     bx,1300
          cmp     al,1110b
          jz      short DetectSamuelClockRatio
NotSamuel2Detected:

          mov     bx,500
          cmp     al,0000b
          jz      short DetectSamuelClockRatio
          cmp     al,1000b
          jz      short DetectSamuelClockRatio
          mov     bx,300
          cmp     al,0001b
          jz      short DetectSamuelClockRatio
          cmp     al,0011b
          jz      short DetectSamuelClockRatio
          cmp     al,0111b
          jz      short DetectSamuelClockRatio
          cmp     al,1100b
          jz      short DetectSamuelClockRatio
          cmp     al,1110b
          jz      short DetectSamuelClockRatio
          mov     bx,400
          cmp     al,0010b
          jz      short DetectSamuelClockRatio
          mov     bx,550
          cmp     al,0100b
          jz      short DetectSamuelClockRatio
          mov     bx,350
          cmp     al,0101b
          jz      short DetectSamuelClockRatio
          mov     bx,450
          cmp     al,0110b
          jz      short DetectSamuelClockRatio
          mov     bx,700
          cmp     al,1001b
          jz      short DetectSamuelClockRatio
          mov     bx,800
          cmp     al,1010b
          jz      short DetectSamuelClockRatio
          mov     bx,600
          cmp     al,1011b
          jz      short DetectSamuelClockRatio
          mov     bx,750
          cmp     al,1101b
          jz      short DetectSamuelClockRatio
          mov     bx,650
          cmp     al,1111b
          jnz     short NotDetectSamuelClockRatio
DetectSamuelClockRatio:
          mov     [ClockRatio],bx
NotDetectSamuelClockRatio:
          ret
; ENDP GetSamuelClockRatio

          global MemSpeedBlockRepl,MemSpeedBlockForZamerRepl
          global MemSpeedBlockLodsd,MemSpeedBlockForZamerLodsd
          global MemSpeedBlockStosd,MemSpeedBlockForZamerStosd
          global MemSpeedBlockLodsq,MemSpeedBlockForZamerLodsq
          global MemSpeedBlockLodsqPrg
          global MemSpeedBlockStosq,MemSpeedBlockForZamerStosq
          global MemSpeedBlockStosqPrg
          global MemSpeedBlockMovsq,MemSpeedBlockForZamerMovsq
          global MemSpeedBlockMovsqPrg
          global MemSpeedBlockMovsdPrg
          global MemSpeedBlockStosdPrg
          global MemSpeedBlockLodsdPrg
                                        ;PUBLIC MemIDX
          global GetMemPeakBandwidth32,GetMemPeakBandwidth64,GetMemPeakBandwidth128
          global ClearHMSblock

          extern AdrHMS,MemSizePriznak

          align 2
MemSpeedBlockRepl:                      ; 1182  ;Вход AX 0-250 Выход AX Mb/s *10
          call    DetectMemSize
MemSpeedBlockForZamerRepl:

          push    ds
          push    es

          sub     ax,ax
          mov     es,ax
          mov     ds,ax

          call    CalkNumBlockForMemTests
          push    ebp
          mov     eax,[cs:AdrHMS]
          push    edi
          call    StartNewTimer
          cld
          push    edx
          mov     edx,ecx
          jmp     short NextMemSpeedBlock

          align 16

NextMemSpeedBlock:
          mov     ecx,edx
          mov     esi,eax
          mov     edi,eax

                   db 0F3h,66h,67h,0A5h ;repe movsd
          dec     bx
          jnz     short NextMemSpeedBlock
          pop     ecx
          jecxz   SkipDohistka
          mov     esi,eax
          mov     edi,eax
                   db 0F3h,66h,67h,0A5h ;repe movsd
SkipDohistka:
          call    StopNewTimer
          pop     edi
          pop     ebp

          pop     es
          pop     ds

          jmp     CalcSpeed
; ENDP MemSpeedBlockForZamerRepl
; ENDP MemSpeedBlockRepl

          align 16

GetMemPeakBandwidth32:

          push    ebx
          push    cx
          mov     ax,cx

          call    DetectMemSize

          push    ds
          push    es

          sub     ax,ax
          mov     es,ax
          mov     ds,ax

          call    CalkNumBlockForMemTests

          mov     esi,[cs:AdrHMS]

          shr     ecx,1
          lea     esi,[esi+ecx*8]
          neg     ecx
          mov     edx,ecx

          call    StartNewTimer
          jmp     short NextMemPeakSpeedBlockLodsD32

          align 16

NextMemPeakSpeedBlockLodsD32:
LodsDBytesPeakBlock32:
          mov     eax,[esi+ecx*8+000h]
          mov     eax,[esi+ecx*8+020h]
          mov     eax,[esi+ecx*8+040h]
          mov     eax,[esi+ecx*8+060h]
          add     ecx,16
          jnz     short LodsDBytesPeakBlock32

          mov     ecx,edx

          dec     bx
          jnz     short NextMemPeakSpeedBlockLodsD32

          call    StopNewTimer

          pop     es
          pop     ds

          pop     cx
          pop     ebx

          jmp     CalcSpeed
; ENDP GetMemPeakBandwidth32

          align 16

GetMemPeakBandwidth64:

          push    ebx
          push    cx
          mov     ax,cx

          call    DetectMemSize

          push    ds
          push    es

          sub     ax,ax
          mov     es,ax
          mov     ds,ax

          call    CalkNumBlockForMemTests

          mov     esi,[cs:AdrHMS]

          shr     ecx,1
          lea     esi,[esi+ecx*8]
          neg     ecx
          mov     edx,ecx

          call    StartNewTimer
          jmp     short NextMemPeakSpeedBlockLodsD64

          align 16

NextMemPeakSpeedBlockLodsD64:
LodsDBytesPeakBlock64:
          mov     eax,[esi+ecx*8+000h]
          mov     eax,[esi+ecx*8+040h]
          add     ecx,16
          jnz     short LodsDBytesPeakBlock64

          mov     ecx,edx

          dec     bx
          jnz     short NextMemPeakSpeedBlockLodsD64

          call    StopNewTimer

          pop     es
          pop     ds

          pop     cx
          pop     ebx

          jmp     CalcSpeed
; ENDP GetMemPeakBandwidth64

          align 16

GetMemPeakBandwidth128:

          push    ebx
          push    cx
          mov     ax,cx

          call    DetectMemSize

          push    ds
          push    es

          sub     ax,ax
          mov     es,ax
          mov     ds,ax

          call    CalkNumBlockForMemTests

          mov     esi,[cs:AdrHMS]

          shr     ecx,1
          lea     esi,[esi+ecx*8]
          add     esi,64
          neg     ecx
          mov     edx,ecx

          call    StartNewTimer
          jmp     short NextMemPeakSpeedBlockLodsD128

          align 16

NextMemPeakSpeedBlockLodsD128:
LodsDBytesPeakBlock128:
          mov     eax,[esi+ecx*8-040h]
          mov     eax,[esi+ecx*8+040h]
          add     ecx,32
          jnz     short LodsDBytesPeakBlock128

          mov     ecx,edx

          dec     bx
          jnz     short NextMemPeakSpeedBlockLodsD128

          call    StopNewTimer

          pop     es
          pop     ds

          pop     cx
          pop     ebx

          jmp     short CalcSpeed
; ENDP GetMemPeakBandwidth128

          align 2

MemSpeedBlockLodsd:                     ; 1182  ;Вход AX 0-200 Выход AX Mb/s *10
          call    DetectMemSize
MemSpeedBlockForZamerLodsd:

          push    ds
          push    es

          sub     ax,ax
          mov     es,ax
          mov     ds,ax

          call    CalkNumBlockForMemTests
          push    ebp

                                        ;        mov     ebp,[dword cs:AdrHMS]
                                        ;
                                        ;        shr     edx,3
                                        ;        push    edx
                                        ;
                                        ;        shr     ecx,3
                                        ;        mov     edx,ecx
                                        ;        mov     esi,ebp
                                        ;
                                        ;        call    StartNewTimer
                                        ;        jmp     NextMemSpeedBlockLodsD
                                        ;
                                        ;        ALIGN 16
                                        ;
                                        ;NextMemSpeedBlockLodsD:
                                        ;LodsDBytesBlock:
                                        ;        add     esi,32
                                        ;        mov     eax,[esi-32]
                                        ;        mov     eax,[esi-28]
                                        ;        mov     eax,[esi-24]
                                        ;        mov     eax,[esi-20]
                                        ;        mov     eax,[esi-16]
                                        ;        mov     eax,[esi-12]
                                        ;        mov     eax,[esi-8]
                                        ;        mov     eax,[esi-4]
                                        ;        dec     ecx
                                        ;        jnz     LodsDBytesBlock
                                        ;        mov     esi,ebp
                                        ;        mov     ecx,edx
                                        ;
                                        ;        dec     bx
                                        ;        cmp     bh,0FFh
                                        ;        jz      SkipDohistkaLodsD
                                        ;        or      bx,bx
                                        ;        jnz     NextMemSpeedBlockLodsD
                                        ;
                                        ;        pop     ecx
                                        ;        or      ecx,ecx
                                        ;        jnz     NextMemSpeedBlockLodsD
                                        ;SkipDohistkaLodsD:

          mov     ebp,[cs:AdrHMS]
          call    StartNewTimer
          cld
          push    edx
          mov     edx,ecx
          jmp     short NextMemSpeedBlockLodsd
          align 16
NextMemSpeedBlockLodsd:
          mov     ecx,edx
          mov     esi,ebp

                   db 0F3h,66h,67h,0ADh ;repe Lodsd
          dec     bx
          jnz     short NextMemSpeedBlockLodsd

          pop     ecx
          jecxz   SkipDohistkaLodsd
          mov     esi,ebp
                   db 0F3h,66h,67h,0ADh ;repe lodsd
SkipDohistkaLodsd:

          call    StopNewTimer

          pop     ebp
          pop     es
          pop     ds

CalcSpeed:

          push    ebx
          push    cx
          mov     ebx,eax
          mov     eax,620800520
          mov     edx,1
          div     ebx
          mov     cl,[cs:MemSizePriznak]
          shl     eax,cl
          pop     cx
          pop     ebx
          ret
; ENDP MemSpeedBlockForZamerLodsd
; ENDP MemSpeedBlockLodsd

          align 2
MemSpeedBlockStosd:                     ; 1182  ;Вход AX 0-200 Выход AX Mb/s *10
          call    DetectMemSize
MemSpeedBlockForZamerStosd:

          push    ds
          push    es

          sub     ax,ax
          mov     es,ax
          mov     ds,ax

          call    CalkNumBlockForMemTests

          push    ebp
          mov     eax,[cs:AdrHMS]
          push    edi
          call    StartNewTimer
          cld
          push    edx
          mov     edx,ecx
          jmp     short NextMemSpeedBlockStosd

          align 16

NextMemSpeedBlockStosd:
          mov     ecx,edx
          mov     edi,eax

                   db 0F3h,66h,67h,0ABh ;repe stosd
          dec     bx
          jnz     short NextMemSpeedBlockStosd

          pop     ecx
          jecxz   SkipDohistkaStosd
          mov     edi,eax
                   db 0F3h,66h,67h,0ABh ;repe stosd
SkipDohistkaStosd:

          call    StopNewTimer

          pop     edi
          pop     ebp

          pop     es
          pop     ds

          jmp     short CalcSpeed
; ENDP MemSpeedBlockForZamerStosd
; ENDP MemSpeedBlockStosd

          align 2
MemSpeedBlockLodsq:                     ; 1182  ;Вход AX 0-200 Выход AX Mb/s *10
          call    DetectMemSize
MemSpeedBlockForZamerLodsq:
          push    ds
          push    es

          sub     ax,ax
          mov     es,ax
          mov     ds,ax

          call    CalkNumBlockForMemTests
          push    ebp
          mov     ebp,[cs:AdrHMS]
          call    StartNewTimer
          push    edx
          mov     edx,ecx
          jmp     short NextMemSpeedBlockLodsq
          align 16

NextMemSpeedBlockLodsq:

          mov     ecx,edx
          mov     esi,ebp
          shr     ecx,5
          jmp     short LodsqBytesBlock1
          align 16

LodsqBytesBlock1:
                   db 67h,0Fh,6Fh,46h,00;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,08;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,16;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,24;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,32;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,40;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,48;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,56;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,64;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,64+08;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,64+16;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,64+24;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,64+32;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,64+40;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,64+48;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,64+56;movq mm0,[eax+00]
          add     esi,128
          dec     ecx
          jnz     short LodsqBytesBlock1
          dec     bx
          cmp     bh,0FFh
          jz      short SkipDohistkaLodsq
          or      bx,bx
          jnz     short NextMemSpeedBlockLodsq

          pop     ecx
          shr     ecx,5
          mov     esi,ebp
          or      ecx,ecx
          jnz     short LodsqBytesBlock1

SkipDohistkaLodsq:

          call    StopNewTimer
                   db 0Fh,77h           ;emms

          pop     ebp

          pop     es
          pop     ds

          jmp     CalcSpeed

; ENDP MemSpeedBlockForZamerLodsq
; ENDP MemSpeedBlockLodsq

          align 16
MemSpeedBlockLodsqPrg:
          push    ds
          push    es

          sub     ax,ax
          mov     es,ax
          mov     ds,ax
          jmp     short LodsqBytesBlock
          align 16

LodsqBytesBlock:
                   db 67h,0Fh,6Fh,46h,00;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,08;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,16;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,24;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,32;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,40;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,48;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,56;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,64;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,64+08;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,64+16;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,64+24;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,64+32;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,64+40;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,64+48;movq mm0,[eax+00]
                   db 67h,0Fh,6Fh,46h,64+56;movq mm0,[eax+00]
          add     esi,128
          dec     ecx
          jnz     short LodsqBytesBlock
          pop     es
          pop     ds
          ret
; ENDP MemSpeedBlockLodsqPrg

          align 2
MemSpeedBlockStosq:                     ; 1182  ;Вход AX 0-200 Выход AX Mb/s *10
          call    DetectMemSize
MemSpeedBlockForZamerStosq:

          push    ds
          push    es

          sub     ax,ax
          mov     es,ax
          mov     ds,ax

          call    CalkNumBlockForMemTests
          push    ebp
          mov     ebp,[cs:AdrHMS]
          call    StartNewTimer
          push    edx
          mov     edx,ecx
          jmp     short NextMemSpeedBlockStosq

          align 16

NextMemSpeedBlockStosq:
          mov     ecx,edx
          mov     esi,ebp
          shr     ecx,5
          jmp     short Stosq64bytesBlock1

          align 16

Stosq64bytesBlock1:
                   db 67h,0Fh,7Fh,46h,00;movq mm0,[esi]
                   db 67h,0Fh,7Fh,46h,08;movq mm0,[esi+08]
                   db 67h,0Fh,7Fh,46h,16;movq mm0,[esi+16]
                   db 67h,0Fh,7Fh,46h,24;movq mm0,[esi+24]
                   db 67h,0Fh,7Fh,46h,32;movq mm0,[esi+32]
                   db 67h,0Fh,7Fh,46h,40;movq mm0,[esi+40]
                   db 67h,0Fh,7Fh,46h,40+8;movq mm0,[esi+40]
                   db 67h,0Fh,7Fh,46h,40+16;movq mm0,[esi+40]
                   db 67h,0Fh,7Fh,46h,40+24;movq mm0,[esi+40]
                   db 67h,0Fh,7Fh,46h,40+32;movq mm0,[esi+40]
                   db 67h,0Fh,7Fh,46h,40+40;movq mm0,[esi+40]
                   db 67h,0Fh,7Fh,46h,40+48;movq mm0,[esi+40]
                   db 67h,0Fh,7Fh,46h,40+56;movq mm0,[esi+40]
                   db 67h,0Fh,7Fh,46h,40+64;movq mm0,[esi+40]
                   db 67h,0Fh,7Fh,46h,48+64;movq mm0,[esi+48]
                   db 67h,0Fh,7Fh,46h,56+64;movq mm0,[esi+56]
          add     esi,128
          dec     ecx
          jnz     short Stosq64bytesBlock1

          dec     bx
          cmp     bh,0FFh
          jz      short SkipDohistkaStosq
          or      bx,bx
          jnz     short NextMemSpeedBlockStosq

          pop     ecx
          shr     ecx,5
          mov     esi,ebp
          or      ecx,ecx
          jnz     short Stosq64bytesBlock1

SkipDohistkaStosq:

          call    StopNewTimer
                   db 0Fh,77h           ;emms

          pop     ebp

          pop     es
          pop     ds

          jmp     CalcSpeed
; ENDP MemSpeedBlockForZamerStosq
; ENDP MemSpeedBlockStosq

          align 16
MemSpeedBlockStosqPrg:
          push    ds
          push    es

          sub     ax,ax
          mov     es,ax
          mov     ds,ax
          jmp     Stosq64bytesBlock

          align 16

Stosq64bytesBlock:
                   db 67h,0Fh,7Fh,46h,00;movq mm0,[esi]
                   db 67h,0Fh,7Fh,46h,08;movq mm0,[esi+08]
                   db 67h,0Fh,7Fh,46h,16;movq mm0,[esi+16]
                   db 67h,0Fh,7Fh,46h,24;movq mm0,[esi+24]
                   db 67h,0Fh,7Fh,46h,32;movq mm0,[esi+32]
                   db 67h,0Fh,7Fh,46h,40;movq mm0,[esi+40]
                   db 67h,0Fh,7Fh,46h,40+8;movq mm0,[esi+40]
                   db 67h,0Fh,7Fh,46h,40+16;movq mm0,[esi+40]
                   db 67h,0Fh,7Fh,46h,40+24;movq mm0,[esi+40]
                   db 67h,0Fh,7Fh,46h,40+32;movq mm0,[esi+40]
                   db 67h,0Fh,7Fh,46h,40+40;movq mm0,[esi+40]
                   db 67h,0Fh,7Fh,46h,40+48;movq mm0,[esi+40]
                   db 67h,0Fh,7Fh,46h,40+56;movq mm0,[esi+40]
                   db 67h,0Fh,7Fh,46h,40+64;movq mm0,[esi+40]
                   db 67h,0Fh,7Fh,46h,48+64;movq mm0,[esi+48]
                   db 67h,0Fh,7Fh,46h,56+64;movq mm0,[esi+56]
          add     esi,128
          dec     ecx
          jnz     short Stosq64bytesBlock
          pop     es
          pop     ds
          ret
; ENDP MemSpeedBlockStosqPrg

          align 2
MemSpeedBlockMovsq:                     ; 1182  ;Вход AX 0-200 Выход AX Mb/s *10
          call    DetectMemSize
MemSpeedBlockForZamerMovsq:

          push    ds
          push    es

          sub     ax,ax
          mov     es,ax
          mov     ds,ax

          call    CalkNumBlockForMemTests
          push    ebp
          mov     eax,[cs:AdrHMS]
          push    edi
          call    StartNewTimer
          push    edx
          mov     edx,ecx
          jmp     short NextMemSpeedBlockMovsq

          align 16

NextMemSpeedBlockMovsq:
          mov     ecx,edx
          mov     esi,eax
          mov     edi,eax
          shr     ecx,5
          jmp     short Movsq64bytesBlock1

          align 16

Movsq64bytesBlock1:
                   db 67h,0Fh,6Fh,46h,00;movq mm0,[esi+00]
          add     edi,128
                   db 67h,0Fh,6Fh,4Eh,08;movq mm1,[esi+08]
          add     esi,128
                   db 67h,0Fh,6Fh,56h,256-48-64;movq mm2,[esi-48]
                   db 67h,0Fh,7Fh,47h,256-64-64;movq [edi-64],mm0
                   db 67h,0Fh,6Fh,46h,256-40-64;movq mm0,[esi-40]
                   db 67h,0Fh,7Fh,4Fh,256-56-64;movq [edi-56],mm1
                   db 67h,0Fh,6Fh,4Eh,256-32-64;movq mm1,[esi-32]
                   db 67h,0Fh,7Fh,57h,256-48-64;movq [edi-48],mm2
                   db 67h,0Fh,6Fh,56h,256-24-64;movq mm2,[esi-24]
                   db 67h,0Fh,7Fh,47h,256-40-64;movq [edi-40],mm0
                   db 67h,0Fh,6Fh,46h,256-16-64;movq mm0,[esi-16]
                   db 67h,0Fh,7Fh,4Fh,256-32-64;movq [edi-32],mm1
                   db 67h,0Fh,6Fh,4Eh,256-08-64;movq mm1,[esi-08]
                   db 67h,0Fh,7Fh,57h,256-24-64;movq [edi-24],mm2
                   db 67h,0Fh,7Fh,47h,256-16-64;movq [edi-16],mm0
                   db 67h,0Fh,6Fh,46h,256-00-64;movq mm0,[esi+00]
                   db 67h,0Fh,7Fh,4Fh,256-08-64;movq [edi-08],mm1
                   db 67h,0Fh,6Fh,4Eh,256+08-64;movq mm1,[esi+08]
                   db 67h,0Fh,6Fh,56h,256-48;movq mm2,[esi-48]
                   db 67h,0Fh,7Fh,47h,256-64;movq [edi-64],mm0
                   db 67h,0Fh,6Fh,46h,256-40;movq mm0,[esi-40]
                   db 67h,0Fh,7Fh,4Fh,256-56;movq [edi-56],mm1
                   db 67h,0Fh,6Fh,4Eh,256-32;movq mm1,[esi-32]
                   db 67h,0Fh,7Fh,57h,256-48;movq [edi-48],mm2
                   db 67h,0Fh,6Fh,56h,256-24;movq mm2,[esi-24]
                   db 67h,0Fh,7Fh,47h,256-40;movq [edi-40],mm0
                   db 67h,0Fh,6Fh,46h,256-16;movq mm0,[esi-16]
                   db 67h,0Fh,7Fh,4Fh,256-32;movq [edi-32],mm1
                   db 67h,0Fh,6Fh,4Eh,256-08;movq mm1,[esi-08]
                   db 67h,0Fh,7Fh,57h,256-24;movq [edi-24],mm2
                   db 67h,0Fh,7Fh,47h,256-16;movq [edi-16],mm0
          dec     ecx
                   db 67h,0Fh,7Fh,4Fh,256-08;movq [edi-08],mm1
          jnz     Movsq64bytesBlock1

          dec     bx
          cmp     bh,0FFh
          jz      short SkipDohistkaMovsq
          or      bx,bx
          jnz     NextMemSpeedBlockMovsq

          pop     ecx
          shr     ecx,5
          mov     esi,eax
          mov     edi,eax
          or      ecx,ecx
          jnz     Movsq64bytesBlock1

SkipDohistkaMovsq:
          call    StopNewTimer
                   db 0Fh,77h           ;emms
          pop     edi
          pop     ebp

          pop     es
          pop     ds

          jmp     CalcSpeed
; ENDP MemSpeedBlockForZamerMovsq
; ENDP MemSpeedBlockMovsq

          align 16
MemSpeedBlockMovsqPrg:
          push    ds
          push    es

          sub     ax,ax
          mov     es,ax
          mov     ds,ax
          jmp     short Movsq64bytesBlock

          align 16

Movsq64bytesBlock:
                   db 67h,0Fh,6Fh,46h,00;movq mm0,[esi+00]
          add     edi,128
                   db 67h,0Fh,6Fh,4Eh,08;movq mm1,[esi+08]
          add     esi,128
                   db 67h,0Fh,6Fh,56h,256-48-64;movq mm2,[esi-48]
                   db 67h,0Fh,7Fh,47h,256-64-64;movq [edi-64],mm0
                   db 67h,0Fh,6Fh,46h,256-40-64;movq mm0,[esi-40]
                   db 67h,0Fh,7Fh,4Fh,256-56-64;movq [edi-56],mm1
                   db 67h,0Fh,6Fh,4Eh,256-32-64;movq mm1,[esi-32]
                   db 67h,0Fh,7Fh,57h,256-48-64;movq [edi-48],mm2
                   db 67h,0Fh,6Fh,56h,256-24-64;movq mm2,[esi-24]
                   db 67h,0Fh,7Fh,47h,256-40-64;movq [edi-40],mm0
                   db 67h,0Fh,6Fh,46h,256-16-64;movq mm0,[esi-16]
                   db 67h,0Fh,7Fh,4Fh,256-32-64;movq [edi-32],mm1
                   db 67h,0Fh,6Fh,4Eh,256-08-64;movq mm1,[esi-08]
                   db 67h,0Fh,7Fh,57h,256-24-64;movq [edi-24],mm2
                   db 67h,0Fh,7Fh,47h,256-16-64;movq [edi-16],mm0
                   db 67h,0Fh,6Fh,46h,256-00-64;movq mm0,[esi+00]
                   db 67h,0Fh,7Fh,4Fh,256-08-64;movq [edi-08],mm1
                   db 67h,0Fh,6Fh,4Eh,256+08-64;movq mm1,[esi+08]
                   db 67h,0Fh,6Fh,56h,256-48;movq mm2,[esi-48]
                   db 67h,0Fh,7Fh,47h,256-64;movq [edi-64],mm0
                   db 67h,0Fh,6Fh,46h,256-40;movq mm0,[esi-40]
                   db 67h,0Fh,7Fh,4Fh,256-56;movq [edi-56],mm1
                   db 67h,0Fh,6Fh,4Eh,256-32;movq mm1,[esi-32]
                   db 67h,0Fh,7Fh,57h,256-48;movq [edi-48],mm2
                   db 67h,0Fh,6Fh,56h,256-24;movq mm2,[esi-24]
                   db 67h,0Fh,7Fh,47h,256-40;movq [edi-40],mm0
                   db 67h,0Fh,6Fh,46h,256-16;movq mm0,[esi-16]
                   db 67h,0Fh,7Fh,4Fh,256-32;movq [edi-32],mm1
                   db 67h,0Fh,6Fh,4Eh,256-08;movq mm1,[esi-08]
                   db 67h,0Fh,7Fh,57h,256-24;movq [edi-24],mm2
                   db 67h,0Fh,7Fh,47h,256-16;movq [edi-16],mm0
          dec     ecx
                   db 67h,0Fh,7Fh,4Fh,256-08;movq [edi-08],mm1
          jnz     Movsq64bytesBlock
          pop     es
          pop     ds
          ret
; ENDP MemSpeedBlockMovsqPrg

          align 16
MemSpeedBlockMovsdPrg:
          push    ds
          push    es
          sub     ax,ax
          mov     ds,ax
          mov     es,ax
          cld
          mov     esi,[cs:AdrHMS]
          mov     edi,esi
                   db 0F3h,66h,67h,0A5h ;repe movsd
          pop     es
          pop     ds
          ret
; ENDP MemSpeedBlockMovsdPrg

          align 16
MemSpeedBlockStosdPrg:
          push    ds
          push    es

          sub     ax,ax
          mov     ds,ax
          mov     es,ax

          cld
          mov     edi,[cs:AdrHMS]
                   db 0F3h,66h,67h,0ABh ;repe stosd
          pop     es
          pop     ds
          ret
; ENDP MemSpeedBlockStosdPrg

          align 16
MemSpeedBlockLodsdPrg:
          push    ds
          push    es
          sub     ax,ax
          mov     ds,ax
          mov     es,ax
          cld
          mov     esi,[cs:AdrHMS]
                   db 0F3h,66h,67h,0ADh ;repe Lodsd
          pop     es
          pop     ds
          ret
; ENDP MemSpeedBlockLodsdPrg

          align 2
DetectMemSize:
          mov     bl,25
          div     bl
          mov     cl,al
          mov     ebx,1024
NextAddForMemTim:
          or      ah,ah
          jz      short EndAddForMemTim
          dec     ah
          add     ebx,41
          jmp     short NextAddForMemTim
EndAddForMemTim:
          shl     ebx,cl
          mov     cl,[cs:MemSizePriznak]
          shl     ebx,cl
          and     bl,0E0h
          ret
; ENDP DetectMemSize

          align 2
CalkNumBlockForMemTests:
          xor     edx,edx
          mov     eax,1048576
          mov     cl,[cs:MemSizePriznak]
          shl     eax,cl
          mov     ecx,ebx
          div     ebx
          mov     ebx,eax
          ret
; ENDP CalkNumBlockForMemTests

                                        ;ALIGN 2
                                        ;PROC MemIDX
                                        ;          push    ds
                                        ;          push    es

                                        ;          sub     ax,ax
                                        ;          mov     ds,ax
                                        ;          mov     es,ax

                                        ;          push    edi
                                        ;          push    bx
                                        ;          push    ecx
                                        ;          mov     esi,[dword cs:AdrHMS]
                                        ;          mov     edi,esi
                                        ;          cld
                                        ;          DB      0F3h,66h,67h,0A5h   ;repe movsd
                                        ;          pop     ecx
                                        ;          call    StartNewTimer
                                        ;          mov     bl,4
                                        ;NextCacheBlock1:
                                        ;          push    ecx
                                        ;          mov     esi,[dword cs:AdrHMS]
                                        ;          mov     edi,esi
                                        ;          DB      0F3h,66h,67h,0A5h   ;repe movsd
                                        ;          pop     ecx
                                        ;          dec     bl
                                        ;          jnz     short NextCacheBlock1
                                        ;          call    StopNewTimer
                                        ;          pop     bx
                                        ;          pop     edi

                                        ;          pop     es
                                        ;          pop     ds

                                        ;          ret
                                        ;ENDP MemIDX

          align 2
ClearHMSblock:
          mov     eax,100000h
          mov     cl,[cs:MemSizePriznak]
          shl     eax,cl
          mov     ecx,eax

          push    ds
          push    es

          mov     ds,ax
          mov     es,ax

          mov     esi,[cs:AdrHMS]
          mov     edi,esi
          cld
                   db 0F3h,66h,67h,0A5h ;repe movsd

          pop     es
          pop     ds
          ret
; ENDP ClearHMSblock

          global PutWordToReportBuf,PrnRepLine,PutByteToReportBuf,PutToReportBuf,PutDOSStr,Encoding

PutWordToReportBuf:
          push    es
          push    word [ReportDataSeg]  ;Сегмент для для файла отчета
          pop     es
          mov     di,[CounterRepBuf]
          cld
          stosw
          mov     [CounterRepBuf],di
          pop     es
          ret
; ENDP PutWordToReportBuf

PrnRepLine:
          push    ax
          push    cx
          mov     ax,0A0Dh
          call    PutWordToReportBuf
          mov     al,32
          call    PutByteToReportBuf
          mov     cx,75
NextPrnByteForRepLine:
          mov     al,196
          call    PutByteToReportBuf
          loop    NextPrnByteForRepLine
          pop     cx
          pop     ax
          ret
; ENDP PrnRepLine

PutByteToReportBuf:
          push    es
          push    word [ReportDataSeg]  ;Сегмент для для файла отчета
          pop     es
          mov     di,[CounterRepBuf]
          cld
          stosb
          mov     [CounterRepBuf],di
          pop     es
          ret
; ENDP PutByteToReportBuf

PutToReportBuf:
          push    eax
          push    di
          push    es
          mov     ax,[ReportDataSeg]    ;Сегмент для для файла отчета
          mov     es,ax
          mov     di,[CounterRepBuf]
NextByteForRepFile:
          cld
          lodsb
          or      al,al
          jz      EndStrDetectForRepFile

          cmp     al,250
          jnz     short NotMicro
          mov     al,0x75
          jmp     short NotTMLabel
NotMicro:
          cmp     al,26
          jnz     short DetectCommandByte18
          lodsb
          cmp     [RepStrCounter],al
          jae     short NextByteForRepFile
          mov     ah,al
          mov     al,32
NextPutSpaceForRep:
          stosb
          inc     byte [RepStrCounter]
          cmp     [RepStrCounter],ah
          jb      short NextPutSpaceForRep
          jmp     short NextByteForRepFile

DetectCommandByte18:
          cmp     al,18
          jz      short SkipPutSimv
          cmp     al,19
          jz      short SkipPutSimv
          cmp     al,31
          jz      short SkipPutSimv
          cmp     al,30
          jz      short SkipPutSimv
          cmp     al,23
          jz      short SkipPos
          cmp     al,22
          jz      short SkipAt
          cmp     al,25
          jz      short SkipPutSimv
          cmp     al,17
          jnz     short NoSetColorDetect
SkipPos:
          lodsb
          jmp     short SkipPutSimv
SkipAt:
          lodsw
          jmp     short SkipPutSimv
NoSetColorDetect:
          cmp     al,13
          jnz     short NoNextStrDetect
          mov     byte [RepStrCounter],0
          mov     ax,0A0Dh
          stosw
          jmp     short SkipPutSimv

NoNextStrDetect:
          cmp     al,252
          jnz     short NotRegistredLabel
          lodsb
          mov     eax,0x20297228
          jmp     short PutToBuffDword

NotRegistredLabel:
          cmp     al,254
          jnz     short NotTMLabel
          lodsb
          mov     eax,0x296d7428
PutToBuffDword:
          stosd
          add     byte [RepStrCounter],4
          jmp     short SkipPutSimv
NotTMLabel:
          stosb
          inc     byte [RepStrCounter]
SkipPutSimv:
          jmp     NextByteForRepFile

EndStrDetectForRepFile:
          mov     [CounterRepBuf],di
          pop     es
          pop     di
          pop     eax
          ret
; ENDP PutToReportBuf

PutDOSStr:
          push    ax
          mov     ah,9
          int     21h
          pop     ax
          ret
; ENDP PutDOSStr

Encoding:
          mov     di,si
          cld
NextByteIncripting:
          lodsb
          or      al,al
          jz      short NotNidedIncripting
          cmp     al,5Ah
          jz      short NotNidedIncripting
          xor     al,5Ah
NotNidedIncripting:
          stosb
          loop    NextByteIncripting
          ret
; ENDP Encoding

          global GetIntelCacheSize

GetIntelCacheSize:

          test    edx,80000000h
          jnz     NotValidCacheInfo
          sub     ax,ax
          cmp     byte [CPUfamily],0Fh
          jnz     short NoP4Fam
          cmp     dl,40h
          jz      DetectCacheL3
          jmp     GoToDetectNextIntelCS
NoP4Fam:
          cmp     dl,40h
          jz      DetectCacheL2
GoToDetectNextIntelCS:

          mov     ax,8
          cmp     dl,6h
          jz      DetectCacheL1
          cmp     dl,0Ah
          jz      DetectDataCacheL1
          cmp     dl,66h
          jz      DetectDataCacheL1

          mov     ax,12
          cmp     dl,70h
          jz      DetectCacheL1

          mov     ax,16
          cmp     dl,60h
          jz      DetectDataCacheL1
          cmp     dl,8h
          jz      DetectCacheL1
          cmp     dl,15h
          jz      DetectCacheL1
          cmp     dl,71h
          jz      DetectCacheL1
          cmp     dl,0Ch
          jz      DetectDataCacheL1
          cmp     dl,10h
          jz      DetectDataCacheL1
          cmp     dl,67h
          jz      DetectDataCacheL1

          mov     ax,32
          cmp     dl,2Ch
          jz      DetectDataCacheL1
          cmp     dl,30h
          jz      DetectCacheL1
          cmp     dl,72h
          jz      DetectCacheL1
          cmp     dl,68h
          jz      DetectDataCacheL1

          mov     ax,96
          cmp     dl,1Ah
          jz      DetectCacheL2

          mov     ax,128
          cmp     dl,39h
          jz      DetectCacheL2
          cmp     dl,3Bh
          jz      DetectCacheL2
          cmp     dl,41h
          jz      DetectCacheL2
          cmp     dl,79h
          jz      DetectCacheL2
          cmp     dl,81h
          jz      DetectCacheL2

          mov     ax,256
          cmp     dl,3Ch
          jz      DetectCacheL2
          cmp     dl,42h
          jz      DetectCacheL2
          cmp     dl,7Ah
          jz      DetectCacheL2
          cmp     dl,7Eh
          jz      DetectCacheL2
          cmp     dl,82h
          jz      DetectCacheL2

          mov     ax,512
          cmp     dl,7Fh
          jz      DetectCacheL2
          cmp     dl,86h
          jz      DetectCacheL2
          cmp     dl,22h
          jz      DetectCacheL3
          cmp     dl,43h
          jz      DetectCacheL2
          cmp     dl,7Bh
          jz      DetectCacheL2
          cmp     dl,83h
          jz      DetectCacheL2

          mov     ax,1024
          cmp     dl,78h
          jz      DetectCacheL2
          cmp     dl,87h
          jz      DetectCacheL2
          cmp     dl,23h
          jz      DetectCacheL3
          cmp     dl,44h
          jz      DetectCacheL2
          cmp     dl,7Ch
          jz      DetectCacheL2
          cmp     dl,84h
          jz      DetectCacheL2

          mov     ax,2048
          cmp     dl,7Dh
          jz      DetectCacheL2
          cmp     dl,25h
          jz      DetectCacheL3
          cmp     dl,45h
          jz      DetectCacheL2
          cmp     dl,85h
          jz      DetectCacheL2
          cmp     dl,88h
          jz      DetectCacheL3

          mov     ax,3072
          cmp     dl,8Dh
          jz      DetectCacheL3

          mov     ax,4096
          cmp     dl,29h
          jz      DetectCacheL3
          cmp     dl,89h
          jz      DetectCacheL3

          cmp     byte [CPUfamily],6    ; Core 2. On a Pentium 4 49h is an L3
          jne     short NoCore2Cache
          cmp     dl,49h
          jz      DetectCacheL2
          mov     ax,3072
          cmp     dl,48h
          jz      DetectCacheL2
          mov     ax,6144
          cmp     dl,4Eh
          jz      DetectCacheL2
NoCore2Cache:

          mov     ax,8192
          cmp     dl,8Ah
          jz      DetectCacheL3
          ret
DetectDataCacheL1:
          mov     [DataCacheL1],ax
DetectCacheL1:
          add     [CacheL1],ax
          ret
DetectCacheL2:
          mov     [CacheL2],ax
          ret
DetectCacheL3:
          mov     [CacheL3],ax
NotValidCacheInfo:
          ret
; ENDP GetIntelCacheSize

          global GetALISPDByte,GetAMD756SPDByte,GetIntelSPDByte,GetSiSSPDByte,GetSiSSPDByte2,GetnForceMCPTByte

GetALISPDByte:                          ; Return al- SPD byte

                                        ;          sub     cx,cx
                                        ;          mov     dx,[BaseAdrSMBus]
                                        ;WatingALISMBUSAccess:
                                        ;          in      al,dx
                                        ;          test    al,8
                                        ;          jz      ExitWaitingALISMBUS

                                        ;          loop    short WatingALISMBUSAccess
                                        ;          push    ax
                                        ;          inc     dx
                                        ;          mov     al,4
                                        ;          out     dx,al
                                        ;          dec     dx
                                        ;          pop     ax
                                        ;ExitWaitingALISMBUS:
                                        ;          out     dx,al

          mov     al,[SPDSocket]
          sub     al,50h
          shl     ax,1
          add     ax,0A1h
          mov     ah,al
          mov     dx,[BaseAdrSMBus]
          mov     al,0FFh
          out     dx,al
          sub     cx,cx
loc_322:
          jmp     short $+2
          in      al,dx
          test    al,4
          jnz     short loc_3221
          loop    loc_322
loc_3221:
          add     dx,3
          mov     al,ah
          out     dx,al
          sub     dx,2
          mov     al,20h
          out     dx,al
          add     dx,6
          mov     al,[NumByteSPD]
          out     dx,al
          sub     dx,5
          mov     al,0FFh
          out     dx,al
          sub     dx,2
          sub     cx,cx
loc_323:
          jmp     short $+2
          in      al,dx
          test    al,60h
          jnz     short loc_324
          test    al,10h
          jnz     short loc_3231
          loop    loc_323
loc_324:
          mov     al,0FFh
          jmp     short loc_321
loc_3231:
          add     dx,4
          in      al,dx
loc_321:
          ret
; ENDP GetALISPDByte

GetAMD756SPDByte:                       ; Return al- SPD byte
          mov     dx,[BaseAdrSMBus]
          add     dx,0E0h
          in      ax,dx
          jmp     short $+2
          out     dx,ax

          sub     cx,cx
loc_63:
          jmp     short $+2
          in      ax,dx
          test    ax,8
          jz      short loc_66
          loop    loc_63
loc_64:
          add     dx,2
          mov     ax,20h
          out     dx,ax

          sub     cx,cx
loc_65:
          jmp     short $+2
          jmp     short $+2
          loop    loc_65
loc_66:
          mov     al,[SPDSocket]
          mov     ah,0
          shl     ax,1
          or      ax,1
          mov     dx,[BaseAdrSMBus]
          add     dx,0E4h
          out     dx,ax
          add     dx,4
          mov     al,[NumByteSPD]
          out     dx,al
          sub     dx,6
          mov     ax,0Ah
          out     dx,ax
          sub     dx,2

          sub     cx,cx
loc_43:
          jmp     short $+2
          in      ax,dx
          test    ax,8
          jnz     short loc_441
          loop    loc_43
loc_441:
          sub     cx,cx
loc_45:
          jmp     short $+2
          in      ax,dx
          test    ax,8
          jz      short loc_47
          loop    loc_45
loc_47:
          in      ax,dx
          test    ax,10h
          jnz     short loc_78
          mov     al,0FFh
          jmp     short loc_80
loc_78:
          add     dx,6
          in      al,dx
loc_80:
          ret
; ENDP GetAMD756SPDByte

GetIntelSPDByte:                        ;  Return al- SPD byte
          sub     cx,cx
WatingSMBUSAccess:
          mov     dx,[BaseAdrSMBus]
          in      al,dx
          or      al,al
          jz      short SMBUSAccessOK
          test    al,1
          jnz     short GoToWaitingResetSPD
          out     dx,al
          loop    WatingSMBUSAccess
GoToWaitingResetSPD:

          push    cx
          sub     cx,cx
WaitingResetSPD:
          in      al,dx
          test    al,1
          jz      short WaitingResetSPDOk
          loop    WaitingResetSPD
          add     dx,2
          mov     al,2
          out     dx,al
WaitingResetSPDOk:
          pop     cx
          loop    WatingSMBUSAccess
SMBUSAccessOK:

          mov     dx,[BaseAdrSMBus]
          add     dx,3
          mov     al,[NumByteSPD]
          out     dx,al
          inc     dx
          mov     al,[SPDSocket]
          shl     al,1
          inc     al
          out     dx,al
          sub     dx,2
          mov     al,48h
          out     dx,al
          sub     dx,2
          sub     cx,cx
WaitingSetSPD:
          in      al,dx
          test    al,1Ch
          jnz     short ErrWatingSMBUS
          test    al,2
          jnz     short GetSPDByteReady
          loop    WaitingSetSPD
ErrWatingSMBUS:
          mov     al,0FFh
          jmp     short GoToEndGetSPDByte
GetSPDByteReady:
          add     dx,5
          in      al,dx
GoToEndGetSPDByte:
          ret
; ENDP GetIntelSPDByte

GetSiSSPDByte:
          mov     dx,[BaseAdrSMBus]
          add     dx,38h

          sub     cx,cx
loc_468:
          sub     al,al
          out     dx,al
          inc     dx
          in      al,dx
          jmp     short $+2
          dec     dx
          test    al,36h
          jz      short loc_472
          push    ax
          sub     al,al
          out     dx,al
          inc     dx
          pop     ax
          out     dx,al
          dec     dx
          loop    loc_468
          mov     al,2
          out     dx,al
          inc     dx
          mov     al,20h
          out     dx,al
          dec     dx
loc_472:
          sub     al,al
          out     dx,al
          inc     dx
          in      al,dx
          jmp     short $+2
          dec     dx

          push    ax
          sub     al,al
          out     dx,al
          inc     dx
          pop     ax
          out     dx,al
          dec     dx

          mov     al,[SPDSocket]
          shl     al,1                  ; Shift w/zeros fill
          inc     al
          push    ax
          mov     al,4
          out     dx,al
          inc     dx
          pop     ax
          out     dx,al
          dec     dx

          mov     al,[NumByteSPD]
          push    ax
          mov     al,5
          out     dx,al
          inc     dx
          pop     ax
          out     dx,al
          dec     dx

          mov     al,2
          out     dx,al
          inc     dx
          mov     al,14h
          out     dx,al
          dec     dx

          mov     ecx,1000000
WaitSiSSPDByteReady:
          sub     al,al
          out     dx,al
          jmp     short $+2
          inc     dx
          in      al,dx
          dec     dx
          test    al,30h
          jnz     short ErrorSiSSPDAccess
          test    al,40h
          jnz     short GoToGetSISSPDByte
          dec     ecx
          or      ecx,ecx
          jnz     short WaitSiSSPDByteReady
          jmp     short ErrorSiSSPDAccess
ErrorSiSSPDAccess:
          mov     al,0FFh
          jmp     short GoToEndGetSISSPDByte

GoToGetSISSPDByte:
          mov     al,8
          out     dx,al
          jmp     short $+2
          inc     dx
          in      al,dx
GoToEndGetSISSPDByte:
          ret
; ENDP GetSiSSPDByte

GetSiSSPDByte2:
          mov     dx,[BaseAdrSMBus]
          add     dx,2

          in      al,dx
          test    al,1h
          jz      short SiSSBBusReadyOK
          inc     dx
          mov     al,20h
          out     dx,al
          dec     dx
SiSSBBusReadyOK:
          sub     dx,2
          in      al,dx
          out     dx,al

          add     dx,4
          mov     al,[SPDSocket]
          shl     al,1                  ; Shift w/zeros fill
          inc     al
          out     dx,al
          inc     dx
          mov     al,[NumByteSPD]
          out     dx,al
          sub     dx,2
          mov     al,12h
          out     dx,al

          sub     dx,3

          mov     ecx,1000000

WaitSiSSPDByteReady2:
          in      al,dx
          test    al,6
          jnz     short WaitErrorInGetSiSSMBusByte
          test    al,8
          jnz     short ReadyToGetSiSSMBusByte
          dec     ecx
          or      ecx,ecx
          jnz     short WaitSiSSPDByteReady2
WaitErrorInGetSiSSMBusByte:
          mov     al,0FFh
          jmp     short ErrorInGetSiSSMBusByte
ReadyToGetSiSSMBusByte:
          add     dx,8
          in      al,dx

ErrorInGetSiSSMBusByte:

          ret
; ENDP GetSiSSPDByte2

GetnForceMCPTByte:
          mov     dx,[BaseAdrSMBus]
          inc     dx
          mov     al,1Fh
          out     dx,al                 ;BaseAdrSMBus+1
          inc     dx

          mov     al,[SPDSocket]
          shl     al,1
          inc     al
          out     dx,al                 ;BaseAdrSMBus+2
          inc     dx
          mov     al,[NumByteSPD]
          out     dx,al                 ;BaseAdrSMBus+3
          sub     dx,3
          mov     al,7
          out     dx,al                 ;BaseAdrSMBus

          inc     dx

          mov     ecx,1000000

WaitMCPTSPDByteReady2:
          in      al,dx                 ;BaseAdrSMBus+1
          test    al,80h
          jz      short WaitInGetMCPTSMBusByte
          test    al,1Fh
          jz      short ReadyToGetMCPTSMBusByte
          jmp     short WaitErrorInGetMCPTSMBusByte
WaitInGetMCPTSMBusByte:
          dec     ecx
          or      ecx,ecx
          jnz     short WaitMCPTSPDByteReady2
WaitErrorInGetMCPTSMBusByte:
          mov     al,0FFh
          jmp     short ErrorInGetMCPTSMBusByte
ReadyToGetMCPTSMBusByte:
          add     dx,3                  ;BaseAdrSMBus+4
          in      al,dx
ErrorInGetMCPTSMBusByte:
          ret
; ENDP GetnForceMCPTByte

          global Setka

Setka:
          mov     bp,3
          mov     cx,8
          mov     bx,16
NextPointLine1:
          push    cx
          mov     ax,312
NextPoint1:
          mov     cx,1
          call    ColorVerLine
          add     ax,5
          cmp     ax,617
          jnz     short NextPoint1
          pop     cx
          add     bx,32
          loop    NextPointLine1
          mov     cx,6
          mov     ax,362
NextPointLine2:
          push    cx
          mov     bx,16
NextPoint2:
          mov     cx,1
          call    ColorVerLine
          add     bx,4
          cmp     bx,272
          jbe     short NextPoint2
          pop     cx
          add     ax,50
          loop    NextPointLine2
          mov     ax,312
          mov     bx,272
          mov     cx,301
          mov     bp,3+8
          call    ColorHorLine
          mov     bx,16
          mov     cx,256
          call    ColorVerLine
          ret
; ENDP Setka

          global EnDisSPDAccessOnCUSL2,EnDisSPDAccessOnCUR
          global EnDisSPDAccessOnP4B,EnDisSPDAccessOnA7A

EnDisSPDAccessOnCUSL2:
          mov     dx,0002Eh
          mov     al,087h
          out     dx,al
          out     dx,al
          mov     al,07h
          out     dx,al
          inc     dx
          mov     al,08h
          out     dx,al
          dec     dx
          mov     ah,0F1h
          mov     al,ah
          out     dx,al
          inc     dx
          in      al,dx
          and     al,0E7h
          or      al,cl
          dec     dx
          xchg    ah,al
          out     dx,al
          inc     dx
          mov     al,ah
          out     dx,al
          dec     dx
          mov     al,0AAh
          out     dx,al
          ret
; ENDP EnDisSPDAccessOnCUSL2

EnDisSPDAccessOnCUR:
          mov     dx,0EC80h
          in      al,dx
          mov     ah,cl
          and     ah,10h
          and     al,0EFh
          or      al,ah
          out     dx,al
          add     dl,4
          in      al,dx
          and     cl,20h
          shr     cl,1
          and     al,0EFh
          or      al,cl
          out     dx,al
          ret
; ENDP EnDisSPDAccessOnCUR

EnDisSPDAccessOnP4B:                    ;cl-1 , cl-2, cl-3
          mov     dx,2Eh
          mov     al,087h
          out     dx,al
          out     dx,al
          mov     al,007
          out     dx,al
          inc     dx
          out     dx,al
          dec     dx
          mov     al,0F2h
          out     dx,al
          inc     dx
          in      al,dx
          and     al,0FCh
          or      al,cl
          out     dx,al
          dec     dx
          mov     al,2
          out     dx,al
          inc     dx
          in      al,dx
          or      al,2
          out     dx,al
          ret
; ENDP EnDisSPDAccessOnP4B

EnDisSPDAccessOnA7A:                    ;cl-40h, cl-20h, cl-60h
          mov     eax,0800088B8h
          mov     dx,00CF8h
          out     dx,eax
          mov     dl,0FCh
          in      al,dx
          and     al,09Fh
          or      al,cl
          out     dx,al
          ret
; ENDP EnDisSPDAccessOnA7A

          global UnpackPCIString

          align 2
UnpackPCIString:                        ; si - stroka
          push    ax
          push    bx
          push    cx
          push    si
          push    di
          push    bp
          mov     bp,si
          mov     ax,123
          mov     bx,DeCompressedListOfs
          cld
NextCompressedDword:
          cmp     word [bx],0
          jz      short EndOffPCICompresList

          mov     di,bp
          call    GetSTRSize
NextInStringCheck:
          repnz scasb
          jnz     short CompressedByteNotFound
          call    ExtractCompressedByte
          call    GetSTRSize
          jmp     short NextInStringCheck
CompressedByteNotFound:
          inc     bx
          inc     bx
          inc     al
          jmp     short NextCompressedDword
EndOffPCICompresList:
          pop     bp
          pop     di
          pop     si
          pop     cx
          pop     bx
          pop     ax
          ret
; ENDP UnpackPCIString

          align 16
ExtractCompressedByte:
          push    ax
          push    cx
          push    bx
          push    si
          call    GetSTRSize
          mov     si,[bx]
          push    si
          push    di
          push    cx
          xchg    di,si
          call    GetSTRSize
          dec     cx
          mov     bx,cx
          mov     di,si
          add     di,cx
          dec     di
          pop     cx
          add     si,cx
          dec     si
          add     di,cx
          dec     di
          std
          rep movsb
          pop     di
          pop     si
          dec     di
          mov     cx,bx
          cld
          rep movsb
          pop     si
          pop     bx
          pop     cx
          pop     ax
          ret
; ENDP ExtractCompressedByte

          align 16
GetSTRSize:
          push    di
          push    ax
          sub     al,al
          mov     cx,255
          push    cx
          repnz scasb
          pop     ax
          sub     ax,cx
          mov     cx,ax                 ;Длинна строки
          pop     ax
          pop     di
          ret
; ENDP GetSTRSize

          global CorrectSPDSpeedToStd,CorrectDDRSPDSpeedToStd,NonZeroPrn,GetStringLength

CorrectSPDSpeedToStd:
          push    bx
          mov     bx,ax
          mov     ax,133
          cmp     bx,ax
          jae     short PrnPCxxxSpeedForRep
          mov     ax,100
          cmp     bx,ax
          jae     short PrnPCxxxSpeedForRep
          mov     ax,66
PrnPCxxxSpeedForRep:
          pop     bx
          ret
; ENDP CorrectSPDSpeedToStd

CorrectDDRSPDSpeedToStd:
          push    bx
          mov     bx,ax
          mov     ax,166
          cmp     bx,ax
          jae     short PrnDDRPCxxxSpeedForRep
          mov     ax,133
          cmp     bx,ax
          jae     short PrnDDRPCxxxSpeedForRep
          mov     ax,100
PrnDDRPCxxxSpeedForRep:
          pop     bx
          ret
; ENDP CorrectDDRSPDSpeedToStd

NonZeroPrn:
TestNextByteNonZeroPrn:
          cmp     byte [si+1],0x2e
          jz      short ExitFromNonZeroPrn
          cmp     byte [si],0x30
          jz      short DetectZeroPrn
          cmp     byte [si],0x20
          jnz     short ExitFromNonZeroPrn
DetectZeroPrn:
          inc     si
          jmp     short TestNextByteNonZeroPrn
ExitFromNonZeroPrn:
          cmp     byte [si],0
          jnz     short NotEndStr
          dec     si
NotEndStr:
          ret
; ENDP NonZeroPrn

          align 2
GetStringLength:                        ;cx- string length
          push    ax
          push    si
          align 2
NextByteofStringForPCI:
          lodsb
          or      al,al
          jz      short FoundEndofStringForPCI
          cmp     al,2
          jz      short FoundEndofStringForPCI
          cmp     al,1
          jz      short FoundEndofStringForPCI
          jmp     short NextByteofStringForPCI
          align 2
FoundEndofStringForPCI:
          mov     cx,si
          pop     si
          sub     cx,si
          dec     cx
          pop     ax
          ret
; ENDP GetStringLength

          global CheckMSCDEX,GetCorrectFrec,CorrectDMIFSB

CheckMSCDEX:
          mov     bx,0DADAh
          push    bx
          mov     ax,1100h
          int     2Fh
          pop     bx
          cmp     bx,0ADADh
          ret
; ENDP CheckMSCDEX

GetCorrectFrec:
          mov     cx,6
          add     ax,3
NextSearchForCorrectFrec:
          mov     si,FaindCorrectFrec
NextCompareFrec:
          mov     bx,[cs:si]
          cmp     ax,bx
          jz      short FaundCorrectFrec
          add     si,2
          or      bx,bx
          jnz     short NextCompareFrec
          dec     ax
          loop    NextSearchForCorrectFrec
          add     ax,3
FaundCorrectFrec:
          ret
FaindCorrectFrec   dw 40,50,66,75,83,90,100,120,133,150
                   dw 166,180,187,190,200,210,225,233,240,262
                   dw 266,280,300,350,333,380,366,400,433,450
                   dw 466,475,500,533,550,566,600,650,667,700
                   dw 733,800,850,866,900,933,950,1000,1130
                   dw 1400,1500,000     ;END
; ENDP GetCorrectFrec

CorrectDMIFSB:
          mov     bx,ax
          cmp     bx,50h                ;Error Corect in AMI BIOS bus 66MHz = 102MHz !?
          mov     ax,50
          jz      short CorrectBusSpeedOk
          cmp     bx,60h
          mov     ax,60
          jz      short CorrectBusSpeedOk
          cmp     bx,66h
          mov     ax,66
          jz      short CorrectBusSpeedOk
          cmp     bx,75h
          mov     ax,75
          jz      short CorrectBusSpeedOk
          cmp     bx,83h
          mov     ax,83
          jz      short CorrectBusSpeedOk
          cmp     bx,100h
          mov     ax,100
          jz      short CorrectBusSpeedOk
          mov     ax,bx
CorrectBusSpeedOk:
          ret
; ENDP CorrectDMIFSB

          global Wait3SecKeyWaiting,CorrectDMIMainBoardName

Wait3SecKeyWaiting:
          mov     word [cs:LongTimerL],0
WaitPressAnyKeyPressed:
          xor     al,al
          call    keywaiting
          jnz     short KeyForPressAnyKeyPressed
          cmp     word [cs:LongTimerL],3*14
          jb      short WaitPressAnyKeyPressed
          jmp     short EndOffTime
KeyForPressAnyKeyPressed:
          call    GetCh
EndOffTime:
          ret
; ENDP Wait3SecKeyWaiting

CorrectDMIMainBoardName:
          sub     cx,cx
          push    si
NextTestWord32:
          cmp     byte [si],0
          jz      short EndMainBoardVendorFound
          cmp     word [si],0x2020
          jz      short EndMainBoardVendorFound
          inc     cx
          inc     si
          cmp     cx,20
          jnz     short NextTestWord32
EndMainBoardVendorFound:
          pop     si
          ret
; ENDP CorrectDMIMainBoardName

          global GetBlockSizeForTesting,MesagesFrame

          align 2
GetBlockSizeForTesting:
          mov     al,11
          add     al,[cs:MemSizePriznak]
          mov     ecx,400h
          ret
; ENDP GetBlockSizeForTesting

MesagesFrame:
          movzx   bx,byte [MsgRows]
          shl     bx,3
          add     bx,244
          mov     cx,296
          cmp     byte [MsgRows],0
          jz      short MsgFrameNarrow
          mov     cx,MSGWIDE+2
MsgFrameNarrow:
          mov     ax,8
          mov     dx,31
          mov     bp,3+8
          call    ColorFrame
          ret
; ENDP MesagesFrame

          global GetATABlockSize,SetATABlockSize,AtaAtapiGetParam

GetATABlockSize:
          dec     dx
          dec     dx
          in      al,dx
          mov     ah,al
          dec     dx
          in      al,dx
          add     dx,3
          mov     cx,ax
          ret
; ENDP GetATABlockSize

SetATABlockSize:
          dec     dx
          dec     dx
          xchg    ah,al
          out     dx,al
          dec     dx
          mov     al,ah
          out     dx,al
          add     dx,3
          ret
; ENDP SetATABlockSize

AtaAtapiGetParam:
          sub     di,di
          sub     dx,7
          cld
          cli
          rep insw
          sti
          out     0EDh,al
          add     dx,7
          in      al,dx
          test    al,1                  ;Error is Set?
          je      short NoErrorInGetParam
          stc
NoErrorInGetParam:
          ret
; ENDP AtaAtapiGetParam

          global WaitingBusyAndDRQClear,WaitingBusy
          global WaitBusyAndDataRequest,WaitDRQClear

WaitingBusyAndDRQClear:
          sub     cx,cx
WaitingForClearBusyAndDRQ:
          out     0EDh,al
          in      al,dx
          test    al,88h                ; Test Bit 7 - Busy ;Bit 3 -DRQ
          je      short BusyAndDRQCleared
          loop    WaitingForClearBusyAndDRQ
          stc
BusyAndDRQCleared:
          ret
; ENDP WaitingBusyAndDRQClear

WaitingBusy:
          sub     cx,cx
WaitingForClearBusy:
          out     0EDh,al
          in      al,dx
          test    al,80h                ; Test Bit 7 - Busy
          je      short BusyCleared
          loop    WaitingForClearBusy
          stc
BusyCleared:
          ret
; ENDP WaitingBusy

WaitBusyAndDataRequest:
          sub     cx,cx
WaitForDataRequest:
          out     0EDh,al
          in      al,dx
          test    al,80h                ; Test Bit 7 - Busy
          jne     short WaitBusyFailed
          test    al,8h                 ;test bit 3 - Data Request
          je      short WaitBusyFailed
          test    al,1b                 ;ERR is set?
          je      short WaitDataRequestOK
          jmp     short BusyClearingFailed
WaitBusyFailed:
          loop    WaitForDataRequest
BusyClearingFailed:
          stc
WaitDataRequestOK:
          ret
; ENDP WaitBusyAndDataRequest

WaitDRQClear:

          mov     bx,10h
NextWaitDRQLoop:
          call    GetATABlockSize
          shr     cx,1
          jcxz    DRQStateError
          cli
          sub     dx,7
ReadNextByte:
          in      ax,dx
          loop    ReadNextByte
          add     dx,7
          sti
          call    WaitBusyAndDataRequest
          jnc     short WaitingForGetNextPage
          test    al,81h
          jz      short DRQCleared
          jmp     short DRQStateError
WaitingForGetNextPage:
          dec     bx
          jnz     short NextWaitDRQLoop
DRQStateError:
          stc
DRQCleared:
          ret
; ENDP WaitDRQClear

          global GetRPM,GetIDString

GetRPM:
          call    WaitingBusy
          jc      short ErrorInRPM

          call    WatingRPMstate
          jc      short ErrorInRPM

          call    StartNewTimer
          mov     bx,10
          align 2
NextGetRPM:
          call    WatingRPMstate
          jc      short ErrorInGetRPM
          dec     bx
          jnz     short NextGetRPM
          call    StopNewTimer
          sub     edx,edx
          mov     ebx,eax
          mov     eax,720712810
          div     ebx
          cmp     ax,3000
          jb      short ErrorInRPM
          cmp     ax,10500
          ja      short ErrorInRPM
          mov     [si+42+8],ax
ErrorInRPM:
          ret
ErrorInGetRPM:
          call    StopNewTimer
          ret
; ENDP GetRPM

          align 2
WatingRPMstate:
          sub     cx,cx
NextWaitRPMstate:
          in      al,dx
          test    al,2
          jmp     short $+2
          jz      short WaitRPMstateStep1OK
          loop    NextWaitRPMstate
          jmp     short ErrorInWaitRPMstate
WaitRPMstateStep1OK:
          sub     cx,cx
NextWaitRPMstateJnz:
          in      al,dx
          test    al,2
          jmp     short $+2
          jnz     short WaitRPMstateStep2OK
          loop    NextWaitRPMstateJnz
ErrorInWaitRPMstate:
          stc
          ret
WaitRPMstateStep2OK:
          clc
          ret
; ENDP WatingRPMstate

GetIDString:
NextIDWord:
          lodsw
          xchg    ah,al
          stosw
          loop    NextIDWord
          ret
; ENDP GetIDString

          global GetHDDSizeInGB

GetHDDSizeInGB:
          mov     ebx,10000
          mul     ebx
          mov     ebx,1024
          div     ebx
          xor     edx,edx
          mov     ebx,100
          div     ebx
          cmp     dl,50
          jb      short NotNidedIncForHDDSizeInGB
          inc     eax
NotNidedIncForHDDSizeInGB:
          ret
; ENDP GetHDDSizeInGB

          global CalcResMem,WaitingAndGetCh

CalcResMem:
          mov     ebx,100
          mul     ebx                   ; more than 32 bits from 42 GB/s on: the caches of a Core i7
          shrd    eax,edx,10
          cmp     eax,9999999           ; the numbers have room for 99999.99
          jbe     short ResMemFits
          mov     eax,9999999
ResMemFits:
          mov     cx,5
          ret
; ENDP CalcResMem

          align 2
WaitingAndGetCh:
          xor     al,al
          call    keywaiting
          jz      short KeyNotPressed
          call    GetCh
KeyNotPressed:
          ret
; ENDP WaitingAndGetCh

          global ISAPnPDelay,ISAPnPCheckSum,InBitMap,ISAPnPKey

ISAPnPDelay:
          push    ax
          in      al,61h
          and     al,0FCh
          out     61h,al
          cli
          mov     al,10110000b          ; Таймеp: pежим счета 0, канал 2
          out     43h,al
          mov     al,24                 ; 112. тактов~0.1 msec
          out     42h,al                ; Загpужаем мл. байт счетчика
          mov     al,1                  ; 24+1*256=280~0.25 msec
          out     42h,al                ; Загpужаем ст. байт счетчика
          in      al,61h
          or      al,1h
          out     61h,al                ; Разpешаем счет
CheckChanel2ForOverflow:
          mov     al,10000000b          ; Защелкнем значение счетчика 2
          out     43h,al
          in      al,42h
          in      al,42h
          or      al,al
          jns     short CheckChanel2ForOverflow
          pop     ax
          ret
; ENDP ISAPnPDelay

ISAPnPCheckSum:
                                        ; Вход:  DS:SI=адpес массива CX=pазмеp массива  Выход: DL=CheckSum
          mov     dl,06Ah
          cld
NextByteISAPnPCheckSum:
          mov     dh,8
          lodsb
CalcISAPnPCheckSum:
          mov     ah,dl
          shr     ah,1
          xor     ah,dl
          xor     ah,al
          rcr     ah,1
          rcr     dl,1
          rcr     al,1
          dec     dh
          jnz     short CalcISAPnPCheckSum
          loop    NextByteISAPnPCheckSum
          ret
; ENDP ISAPnPCheckSum

InBitMap:
                                        ; заносим в битовую каpту DS:BX бит(AL=0?) n=CX
          push    dx
          push    cx
          push    bx
          push    ax
          mov     dx,cx
          shr     dx,3
          add     bx,dx
          and     cx,07h                ; Получаем: BX=адpес байта, CL=bit n
          or      al,al
          jz      short inbitmap01
          mov     dl,001h
          rol     dl,cl
          or      [bx],dl
          jmp     short inbitmap02
inbitmap01:
          mov     dl,0FEh
          rol     dl,cl
          and     [bx],dl
inbitmap02:
          pop     ax
          pop     bx
          pop     cx
          pop     dx
          ret
; ENDP InBitMap

ISAPnPKey:
          push    dx
          mov     dx,0279h
          sub     al,al
          out     dx,al
          jmp     short $+2
          out     dx,al
          jmp     short $+2
          mov     al,6Ah
NextByteISAPnPKey:
          out     dx,al
          mov     ah,al
          shr     ah,1
          xor     ah,al
          rcl     ah,8
          rcr     al,1
          cmp     al,9Ch
          jnz     short NextByteISAPnPKey
          pop     dx
          ret
; ENDP ISAPnPKey

          global DetectGA5AA

DetectGA5AA:
          push    si
          push    ds
          push    0F000h
          pop     ds
          mov     si,0f534h
          cmp     dword [si],0x4141352d
          jnz     short NotGA5AA
          mov     cx,6
          sub     si,2
          pop     ax
          pop     ax
          ret
NotGA5AA:
          pop     ds
          pop     si
          ret
; ENDP DetectGA5AA

          global GetTransmetaCPUName

GetTransmetaCPUName:
          mov     eax,80860003h

          cpuid

          mov     [si],eax
          mov     [si+4],ebx
          mov     [si+8],ecx
          mov     [si+12],edx
          mov     eax,80860004h

          cpuid

          mov     [si+16],eax
          mov     [si+4+16],ebx
          mov     [si+8+16],ecx
          mov     [si+12+16],edx
          mov     eax,80860005h

          cpuid

          mov     [si+16+16],eax
          mov     [si+4+16+16],ebx
          mov     [si+8+16+16],ecx
          mov     [si+12+16+16],edx
          mov     eax,80860006h

          cpuid

          mov     [si+16+16+16],eax
          mov     [si+4+16+16+16],ebx
          mov     [si+8+16+16+16],ecx
          mov     [si+12+16+16+16],edx
          ret
; ENDP GetTransmetaCPUName

          global GetAMDCPUName

GetAMDCPUName:
          mov     eax,80000002h

          cpuid

          mov     [si],eax
          mov     [si+4],ebx
          mov     [si+8],ecx
          mov     [si+12],edx
          mov     eax,80000003h

          cpuid

          mov     [si+16],eax
          mov     [si+4+16],ebx
          mov     [si+8+16],ecx
          mov     [si+12+16],edx
          mov     eax,80000004h

          cpuid

          mov     [si+16+16],eax
          mov     [si+4+16+16],ebx
          mov     [si+8+16+16],ecx
          mov     [si+12+16+16],edx
          ret
; ENDP GetAMDCPUName

