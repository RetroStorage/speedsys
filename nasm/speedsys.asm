; System Speed Test 5.00, a modified version of Vladimir Afanasiev's 4.79 (GNU GPL).
; Changes are listed in nasm/README.md. First converted from src/SPEEDSYS.ASM
; (TASM Ideal mode) by tools/ideal2nasm.pl; edit this file, do not convert again.
          cpu 686
          bits 16
%macro FARLOOP 2
          %1 %%take
          jmp short %%skip
%%take:   jmp near %2
%%skip:
%endmacro
          extern PCIDevData1,PCIDevData2
          extern _xt_main               ; xt.c
; System Speed Test V4.79 05-Oct-2003

ForSkaleProc       equ 1                ; 1 !!!
Win32ModuleSize    equ 7680             ; Размер Win32 модуля
SSTRESTMPSize      equ 1122+4           ; Win32 data
CacheMissCor       equ 64/4
%define SpeedsysVer '5.00'       ; in DOS text: code page 437's beta
%define DRVGAP  8                ; as in avvlib.asm
%define BOXGAP  8                ; from a box to the next, as between the message window and the bars
%macro    POST 1-2 0                    ; a step of the DEBUG option, see XtPost
          call    XtPost
          db      %1,%2
%endmacro
%define SpeedsysVerScr '5.00'     ; on the graphics screen: font6x8's beta
; The slots of the boxes' lines; xt.h has some of them too
%define SL_BUGS  7
%define SL_BOARD 8
%define SL_BIOS  9
%define SL_CHIP  10
%define SL_OS    11
%define SL_EMU   12
%define SL_CACHE 13
%define SL_MEM   14
%define SL_BUS   15
%define SL_MGR   16
%define SL_EISA  17
%define SL_VIDEO 20
%define SL_DRV   28
%define SL_CTL   44
%ifndef BUILDDATE
%define BUILDDATE 'xxx-xx-xxxx'
%endif
%define r 252,253
%define tm 254,255
ForCpuTest         equ 1                ; не менять
PCIDevLength       equ EndOfPCISruct- NumberPCIBus
ClearedPCIDevLength equ EndOfPCISruct- NumPCIVideoDev

                                        ;INCLUDE "speedsys.inc"

SEGMENT PCIDataSeg1 public class=PCIDATA align=16          ; contents: pcidev.asm. Here for the order in the EXE
          extern PCIDevData1

SEGMENT PCIDataSeg2 public class=PCIDATA align=16          ; contents: pcidev.asm. Here for the order in the EXE
          extern PCIDevData2

SEGMENT Sseg stack class=STACK align=256
                   times 2048 db 0

SEGMENT Dseg public class=DATA align=256
          global FileHandle,EndProgram,MultiTask,SkaleProc,ClockRatio
          global ReportDataSeg,CounterRepBuf,RepStrCounter
          global DataCacheL1,CacheL1,CacheL2,CacheL3,SPDSocket,BaseAdrSMBus,NumByteSPD
          global IntelProcessor,CorrectFrec,NumberPCIBus

FileName           dw 0
FileNameREP        dw 0
FileHandle         dw 0
FileHandleREP      dw 0
CreatePCX          db 0
CreateREP          db 0
CreateQuickREP     db 0
CreateBIOS         db 0
ClearCMOS          db 0
EraseHDD           db 0
PCXcreated         db 0
Int13ExtResetByComLine db 0
Int13ExtSetByComLine db 0
DisableSPDread     db 0
DisATAExtern       db 0
video              db 0
processor          db 0
MemorySize         dw 0
RemoteCall         dw 0
EndProgram         dw 0
SPDDataSeg         dw 0
PCIDevRepOfs       dw 0
PCIDevRepSeg       dw 0
ReportDataSeg      dw 0
CounterRepBuf      dw 0
RepStrCounter      db 0
PCIBusIsPresent    db 0

                   db 13,10
MyMes              db 'SYSTEM SPEED TEST            GNU GPL  Version ',SpeedsysVer,'  Compiled ',BUILDDATE,13,10
                   db 'Coded by Vladimir Afanasiev  Irkutsk, Russia  Email: dxover@email.ru',13,10
                   db 'Home page: http://user.rol.ru/~dxover/speedsys',13,10,'$'

          extern MesHelp,BIOSVendors,PCIClassName

CommLine           times 80 db 0
Fcb1               times 40 db 0
Fcb2               times 40 db 0
ParamBlock         dw 0
Parm2              dd 0
Parm3              dd 0
Parm4              dd 0

StackOfs           dw 0
StackSeg           dw 0

MesVer             db 17,3+8,22,95,0,18,'Ver ',SpeedsysVerScr,0
                                        ;MesVer             DB 17,3+8,22,98,0,18,'Ver ',SpeedsysVer,0
Win32PrgBuff: incbin "win32mod.bin"      ; made by build.sh from src/SSTWIN32.EXE
NumNameResTmp      db 'C:\SSTRES'
Extension          dd 0
                   db 0

MesNextStr         db 13,10,'$'
MesError           db 13,10,'ERROR: $'
Mes286Proc         db 'CPU 80386 or higher not found.$'
NoVGA              db 'Video adapter VGA not found.$'
NoReal             db 13,10,'- CPU is in protected mode.$'
EMMPresent         db 13,10,'- Remove EMM386 or other driver from memory.$'
QEMMPresent        db 13,10,'- Remove QEMM from memory.$'
MultitaskPresent   db 13,10,'- Please exit from multitask system.$'
WindowsPresent     db 13,10,'- Please exit from Windows'
ForWinNT           db '.$  '
NoXMS              db 13,10,'- Cannot allocate 4 MB of XMS memory.$'
MesA20             db 13,10,'- Cannot enable A20 gate.$'
NoMem              db 'Not enough memory.$'
MsdexNotInst       db 'MSCDEX not installed.$'
MesErrorCreate     db 'Cannot create PCX image file.$'
MesErrorCreateREP  db 'Cannot create TXT report file.$'
MesCreateSysBIOSOK db 13,10,13,10,'System BIOS dump (SYSBIOS.ROM) is ready.$'
MesClearCMOS       db 13,10,13,10,'CMOS is cleared.$'
MesErrComLine      db 'Invalid command.$'
MesHDDNotPresent   db 'Hard drive '
NumHDDNotPresent   db '  not present.$'
MesSmartdrv        db 13,10,'- SMARTDrive is found, remove it from memory.$'
MesErrConfig       db 13,10,10,'WARNING: Several tests cannot be performed!$'
MesWarningEraseHDD db 13,10,10,'WARNING: ALL DATA ON NON-REMOVABLE DISK DRIVE '
ErasedDrive        db 0,' WILL BE LOST!',13,10,10,'Press ',0x27,'Y',0x27,'(Yes) to confirm or other key to abort.$'

MesWarningEraseC   db 13,10,10,'WARNING: Write test will destroy all disk C: content!'
                   db 13,10,10,'Do you wish to cancel? Press ',0x27,'N',0x27,'(No) or other key to abort.$'

MesErasePassed     db 13,10,13,10,'Hard Drive '
ErasedDrive1       db 0,' erased successfully.$'
MesEraseFailed     db 13,10,13,10,'Unable to erase Hard Drive '
ErasedDrive2       db 0,'.$'
MesErrDiv          db 22,6,32,17,4,'ERROR: Divide overflow.',0
BufNoErr           db 0
ErrConfig          db 0
MultiTask          db 0
ErrConfigNoDisab   db 0
ErrConfigNoDisab2  db 0
PressAnyKeyEngNeeded db 0

MesInit            db 22,3,1,17,7+8,'Determining system contents...',0
MesDetCpuSpeed     db 22,35,1,18,'CPU clock',0
MesDetMemSpeed     db 22,35,1,18,'Memory speed',0
MesMMXMemSpeed     db 22,35,1,18,'MMX Transfer',0
MesDetMemType      db 22,35,1,18,'Memory type ',0
MesDetCPUTSCSpeed  db 22,35,1,18,'Get TSC clock',0
MesDetMSR          db 22,35,1,18,'Read MSRs    ',0
MesDetPnPBIOS      db 22,35,1,18,'Get DMI info ',0
MesDetATADrive     db 22,35,1,18,'ATA/ATAPI device '
NumATADev          db '0 at port '
NumPortATA         times 4 db 0
                   db 0
MesDetBIOSVendor   db 22,35,1,18,'BIOS vendor                      ',0
MesDetISAPnP       db 22,35,1,18,'ISA PnP RD port  ',0
MesDetISAPnPPort   db 22,51,1,18
NumISAPnPPort      times 3 db 0
                   db 0

CPUclass           db 0
FPUcheck           db 0
CPUIDsupport       db 0
VendorIDstring1    dd 0
VendorIDstring2    dd 0
VendorIDstring3    dd 0
                   db 0

AuthenticAMD       db 'AuthenticAMD'
GenuineIntel       db 'GenuineIntel'
CyrixInstead       db 'CyrixInstead'
CentaurHauls       db 'CentaurHauls'
NexGenDriven       db 'NexGenDriven'
RiseRocks          db 'RiseRiseRise'
GenuineTMx86       db 'GenuineTMx86'
SiSSiSSiS          db 'SiS SiS SiS '

FeatureFlag        dd 0
ExtFeatureFlag     dd 0

AMDProcessor       db 0
IntelProcessor     db 0
CyrixProcessor     db 0
IDTProcessor       db 0
NexGenProcessor    db 0
RiseProcessor      db 0
SiSProcessor       db 0
TransmetaProcessor db 0
CPUSerialNumberEAX dd 0
CPUSerialNumberEDX dd 0
CPUSerialNumberECX dd 0

          global BrandID,CPUstepping,CPUmodel,CPUfamily,CPUtype
          global RegEDXCPUIDlevel2,IntelExtendedFamily,IntelExtendedModel

BrandID            db 0
CPUIDLevelSupport  db 0
ExtCPUIDLevelSupport dd 0
RegEAXCPUIDlevel2  dd 0
RegEBXCPUIDlevel2  dd 0
RegECXCPUIDlevel2  dd 0
RegEDXCPUIDlevel2  dd 0
ExtCPUIDCacheL1InfoECX dd 0
ExtCPUIDCacheL1InfoEDX dd 0
ExtCPUIDCacheL2InfoECX dd 0

CPUstepping        db 0
CPUmodel           db 0                 ;* не
CPUfamily          db 0                 ;* менять
CPUtype            db 0                 ;* порядок
ExtCPUstepping     db 0                 ;*
ExtCPUmodel        db 0                 ;*
ExtCPUfamily       db 0                 ;*
ExtCPUtype         db 0                 ;*
IntelExtendedFamily db 0                ; 27-20 8 bit
IntelExtendedModel db 0                 ; 19-16 4 bit
CPUName            times 64 db 0
                   db 0
NotNidedRepCPUFrec db 0

FeatureFlagMMX     db 0
FeatureFlagTSC     db 0
FeatureFlagMSR     db 0
FeatureFlagSSE     db 0
FeatureFlagSSE2    db 0
FeatureFlagSN      db 0
FeatureFlagAMD3D   db 0
FeatureFlagAMD3DExt db 0
DataCacheL1        dw 0
CacheL1            dw 0
CacheL2            dw 0
CacheL3            dw 0
MSR00000017edx     dd 0
MSR0000002A        dd 0
MSR0000002C        dd 0
MSR0000011E        dd 0
MSRC0000087        dd 0
MSRC0000082        dd 0
MSRC0010015        dd 0
MicrocodeRev       dd 0
DetectViaMSR       db 0

mes80386dx         db '80386DX',0
mes80386sx         db '80386SX',0
mes80486dx         db '80486DX',0
mes80486sx         db '80486SX',0
intel              db 'Intel ',0
Intel486           db '486',0
intel486dx         db '486DX',tm,0
intel486sx         db '486SX',tm,0
intel486dx2        db '486DX2',tm,0
intel486sx2        db '486SX2',tm,0
intel486sl         db '486SL',tm,0
inteldx4           db '486DX4',tm,0
inteldx2wb         db '486DX2',tm,'WB',0
pentium            db 'Pentium',r,0
pentiumvr          db 'Pentium',r,'VRT',0
pentiummmx         db 'Pentium',r,'MMX',tm,0
pentiumpro         db 'Pentium',r,'Pro',0
pentium2           db 'Pentium',r,'I',31,'I',0
Xeon               db 'Pentium',r,'I',31,'I Xeon',tm,0
pentium3           db 'Pentium',r,'I',31,'I',31,'I',0
pentium3m          db 'Pentium',r,'I',31,'I',31,'I-M',0
pentium4           db 'Pentium',r,'4',0
pentium4Xeon       db 'Xeon',tm,0,0
pentium3Xeon       db 'Pentium',r,'I',31,'I',31,'I Xeon',tm,0
Celeron            db 'Celeron',tm,0
IntelItanium       db 'Itanium',tm,0
IntelItanium2      db 'Itanium 2',tm,0

amd                db 'AMD ',0
amd486dx2          db 'Am486DX2',tm,0
amd486dx2wb        db 'Am486DX2WB',tm,0
amd486dx4          db 'Am486DX4',tm,0
amd486dx4wb        db 'Am486DX4WB',tm,0
amd5x86            db 'Am5x86',tm,0
amd5x86wb          db 'Am5x86WB',tm,0
amdk5              db 'K5',tm,0
amdk6              db 'K6',tm,0
amdk63d            db 'K6',tm,31,'-2',0
amdk6III           db 'K6',tm,31,'I',31,'I',31,'I',0
amdk62plus         db 'K6',tm,31,'-2+',0
amdk6IIIplus       db 'K6',tm,31,'I',31,'I',31,'I+',0
amdK7              db 'K7',0
amdAthlon          db 'Athlon',tm,0
amdAthlon4         db 'Athlon 4',tm,0
amdAthlonXP        db 'Athlon',tm,'XP '
amdAthlonXPclk     db 'xxxx+',0
amdAthlonMP        db 'Athlon',tm,'MP '
amdAthlonMPclk     db 'xxxx+',0
amdDuron           db 'Duron',tm,0
amdOpteron         db 'Opteron',tm,0
amdK8              db 'K8',0

cyrix              db 'Cyrix ',0
cyrix486SLC        db 'Cx486SLC',tm,0
cyrix486DLC        db 'Cx486DLC',tm,0
cyrix486SLC2       db 'Cx486SLC2',tm,0
cyrix486DLC2       db 'Cx486DLC2',tm,0
cyrix486SRx        db 'Cx486SRx',tm,0
cyrix486DRx        db 'Cx486DRx',tm,0
cyrix486SRx2       db 'Cx486SRx2',tm,0
cyrix486DRx2       db 'Cx486DRx2',tm,0
cyrix486S          db 'Cx486S',tm,0
cyrix486S2         db 'Cx486S2',tm,0
cyrix486Se         db 'Cx486Se',tm,0
cyrix486S2e        db 'Cx486S2e',tm,0
cyrix486DX         db 'Cx486DX',tm,0
cyrix486DX2        db 'Cx486DX2',tm,0
cyrix486DX4        db 'Cx486DX4',tm,0
MediaGX            db 'MediaGX',tm,0
cyrix5x86          db '5x86',tm,0
cyrix6x86          db '6x86',tm,0
cyrixGXm           db 'GXm',tm,0
cyrix6x86mx        db '6x86MX',tm,0
cyrixMII           db 'MI',31,'I',tm,0
MediaGXGXm         db 'MediaGX/GXm',0
cyrix52unknown     db ' (M5/2-'
Num52method        times 2 db 0
                   db 'h)',0
cyrix52detect      db 0
VIA                db 'VIA ',0
CyrixIII           db 'Cyrix',r,'I',31,'I',31,'I',0
ViaC3              db 'C3',r,0

idt                db 'IDT ',0
winchipc6          db 'WinChip C6',tm,0
winchip2           db 'WinChip 2',tm,0
winchip3           db 'WinChip 3',tm,0

NexGen             db 'NexGen ',0
Nx586              db 'Nx586',tm,0

Rise               db 'Rise ',0
RisemP6            db 'mP6',tm,0
RisemP62           db 'mP6',tm,31,'I',31,'I',0

Transmeta          db 'Transmeta ',0
TMCrusoe           db 'Crusoe',tm,0

SiS                db 'SiS ',0
SiS55x             db '55x',0

BIOSVendorDetectOK db 0

processorMes       db 13,23,3,17,7+8,'Processor',23,16,': ',31,0
CPUIDunknown       db 'Unknown',0
MesCPUparam        db 13,23,3,'CPUID (TFMS) : ',31
NumCPUtype         times 1 db 0
NumCPUfamily       times 1 db 0
NumCPUmodel        times 1 db 0
NumCPUstepping     times 1 db 0
                   db 0

PriznMMXAMD3D      db 0
MesMMXyes          db 23,30,'MMX',tm,23,34,':Yes',0
MesMMXno           db 23,30,'MMX',tm,23,34,':No',0
MesSSEyes          db 23,39,'IA ',31,'SSE:Yes',0
MesSSEno           db 23,39,'IA ',31,'SSE:No',0
MesSSE2yes         db 23,39,'IA ',31,'SSE2:Yes',0
MesSSE2no          db 23,39,'IA ',31,'SSE2:No',0
MesAMD3Dyes        db 23,39,'3DNow!',tm,23,46,':Yes',0
MesAMD3Dno         db 23,39,'3DNow!',tm,23,46,':No',0
MesAMD3DExtyes     db 23,39,'3DNow! Extensions:Yes',0
MesAMD3DExtno      db 23,39,'3DNow! Extensions:No',0
MesFPUyes          db 23,34,'NPU:Yes',0
MesFPUno           db 23,34,'NPU:No',0

MesCPUIDnotSupport db 13,23,3,'No CPUID',0
Mhz                dd 0
MhzTSC             dw 0
OriginalFSB        dw 0
OriginalFSBExt     dd 0
OriginalFrequency  dw 0
                                        ;OriginalClockRatio DW 0
Overclocking       dd 0

SSTLabel           dd 0                 ; SST_
MHzTSCFull         dd 0                 ; DATA from Win32
GetVerEAX          dd 0                 ;
MemStatusSructLen  dd 0                 ;
dwMemoryLoad       dd 0                 ;
dwTotalPhys        dd 0                 ;
dwAvailPhys        dd 0                 ;
dwTotalPageFile    dd 0                 ;
dwAvailPageFile    dd 0                 ;
dwTotalVirtual     dd 0                 ;
dwAvailVirtual     dd 0                 ;
ComputerName       times 16 db 0        ;
UserName           times 16 db 0        ;
Win32MSR0000011E   dd 0                 ;
NumFixedDisk       dd 0                 ;
DriveBuffer        times 56 dd 0        ;
Win32MSRC0000082   dd 0                 ;
Win32MSRC0000087   dd 0                 ;
Win32MSRC0010015   dd 0                 ;
Win32MSR00000017edx dd 0                ;
Win32MSR0000002A   dd 0                 ;
Win32MSR0000002C   dd 0                 ;
Win32MicrocodeRev  dd 0
NumDriveName0      times 40 db 0
AtaAtapiPM         dw 0                 ;byte offset+97 - reserved
                   times 8 dw 0
                   times 15 dw 0
                   times 5 dw 0
NumDriveName1      times 40 db 0
AtaAtapiPS         dw 0
                   times 8 dw 0
                   times 15 dw 0
                   times 5 dw 0
NumDriveName2      times 40 db 0
AtaAtapiSM         dw 0
                   times 8 dw 0
                   times 15 dw 0
                   times 5 dw 0
NumDriveName3      times 40 db 0
AtaAtapiSS         dw 0
                   times 8 dw 0
                   times 15 dw 0
                   times 5 dw 0
NumDriveName4      times 40 db 0
AtaAtapiTM         dw 0
                   times 8 dw 0
                   times 15 dw 0
                   times 5 dw 0
NumDriveName5      times 40 db 0
AtaAtapiTS         dw 0
                   times 8 dw 0
                   times 15 dw 0
                   times 5 dw 0
NumDriveName6      times 40 db 0
AtaAtapiQM         dw 0
                   times 8 dw 0
                   times 15 dw 0
                   times 5 dw 0
NumDriveName7      times 40 db 0
AtaAtapiQS         dw 0
                   times 8 dw 0
                   times 15 dw 0
                   times 5 dw 0
AtaDrive           db 0
AtapiCDROM         db 0
MemBand            dd 0

DevMHZ             dd 5005045
CorrectFrec        dw 0
Hastota            db 17,7+8
NumHastota         times 5 db 0
                   db ' ',31,'MHz',0
MesMhzViaRDTSC     db 13,23,3,'Speed via TSC: ',31,0
NumMhzViaRDTSC     times 7 db 0
                   db ' ',31,'MHz',0
ClockRatio         dw 0
PnPBusSpeed        dw 0
MesClockFrequency  db 13,23,3,'Extern. clock: ',31,0
NumBusClock        times 4 db 0
                   db ' ',31,'MHz',0

MesDDRClock        times 7 db 0
                   db 32,31,'DDR (',0
MesQDRClock        times 7 db 0
                   db 32,31,'QDR (',0
MesExtClock        times 7 db 0
                   db 32,31,'MHz x ',0
NumRatio           times 5 db 0
                   db 0

MesCPUCaches       db 13,23,3,'CPU cache(s) : ',31,0
MesCache           db 'L'
NumCacheNumber     times 1 db 0
                   db '-',0
NumCacheSizeKB     times 5 db 0
                   db 32,31,'KB',0
NumCacheSizeMB     times 5 db 0
                   db 32,31,'MB',0
MesL2Latency       db 'L2(l'
NumL2Latency       times 1 db 0
                   db ')-',0
MesZpt             db ', ',31,0
XT_l1states        dw XT_empty,XT_l1wt,XT_l1wb,XT_l1off
XT_l1wt            db ' WT',0
XT_l1wb            db ' WB',0
XT_l1off           db ' off',0

MesFeatureReg      db 23,31,' Feature: '
NumFeatureRegH     times 4 db 0
NumFeatureRegL     times 4 db 0
                   db 'h',0
MesCodeName        db ' Codename: ',0

WinPres            db 0
WinNTPres          db 0
vermesn            db 13,23,3,'OS version   : ',31,0
DosVer             db 'DOS ',0
PcDosVer           db 'PC-DOS ',0
DrDosVer           db 'DR-DOS ',0
MsDosVer           db 'MS-DOS ',0
PtsDosVer          db 'PTS-DOS ',0
vermes01           times 1 db 0
vermese            db '.'
vermes02           times 2 db 0
                   db 0
MesWindows         db 17,4,'Windows',0
MesWindows95       db '95',0
MesWindows95OSR2   db '95',32,31,'OSR2',0
MesWindows98       db '98',0
MesWindows2000     db '2000',0
MesWindowsXP       db 'XP',0
MesWindowsNET      db '.NET',0
MesWindowsME       db 'ME',0
MesWindowsNT       db 'NT',0
MesTM              db tm,0
MesDosLabel        db '('
NumDosLabel        times 2 db 0
                   db 'h) ',0

MesBios            db 13,23,3,'BIOS         : ',31,0
NumBios            times 42 db 0        ;42 не менять
                   db 0
NumBiosDate1       db 17,2+8,' ('
NumBiosDate        times 8 db 0
                   db ')',17,7+8,0
ForBaseFrame       db 0
ForBaseLine        db 0
MesMotherboard     db 13,23,3,'Mainboard    : ',31,0
MesChipset         db 13,23,3,'Chipset      : ',31,0
ChipsetForRep      dw 0

PnPBiosSupport     db 0
BiosSelector       dw 0
PnPCall            dd 0
DMIstorageSize     dw 0
DMIstorageBase     dd 0
StructureSize      dw 0
NumStructures      dw 0
DMIBiosRevision    db 0
Structure          dw 0

PerevodStroki      db 13,0
StrTotalMem        db 13,23,3,'Memory size  : ',31,0
MesScrMBCache      db 13,23,3,'MB Cache     : ',31,0
MesUnknownIDE      db 'Unknown',0
XtDev              db 0
XtWhite            db 17,7+8,0
BoxMark            dw 0                 ; what follows is replaced if it changes
BoxLimit           dw 286               ; the boxes end above this line
BoxGap             dw 0
XtBoxCpu           db 0,1,2,3,4,5,6,SL_BUGS,0FFh
XtBoxBoard         db SL_BOARD,SL_EISA,SL_BIOS,SL_CHIP,SL_OS,SL_EMU,SL_CACHE,SL_MEM,SL_BUS,SL_MGR,0FFh
XtBoxVideo         db 20,21,22,23,24,25,26,27,0FFh
XtBoxRoms          db 52,53,54,55,56,57,58,59,0FFh
                   align 2, db 0
XtBoxes            dw XtBoxCpu,XtBoxBoard,XtBoxVideo,XT_order,XtBoxRoms,0
TotalMem           times 4 db 0
                   db ' ',31,'MB',30,0
MesMemoryType      db 23,26,0       ; the type follows the size

NumMemMapBlocks    db 0
ErrorInMemMap      db 0
AdrFromMemMap      dd 0
SizeFromMemMap     dd 0
TypeFromMemMap     dd 0

MesNewMemMap       db 22,3,36,17,3+8,18,'Memory Map (15/E820)',13,17,7+8
                   db 13,23,4,'Address',23,42-27,'Length',23,50-27,'Type',13,0
MesMemMap          db 13,23,3
NumAdrMemMap       times 8 db 0
                   db 23,12
NumSizeMemMap      times 7 db 0
                   db ' ',31,'KB',23,23,0

MesAvailableToOS   db 'Available',0
MesReserved        db 'Reserved',0
MesACPIReclaim     db 'ACPI Reclaim',0
MesACPINVS         db 'ACPI NVS',0


MainBoardForSpd    db 0
BaseAdrSMBus       dw 0
SPDSocket          db 50h
NumByteSPD         db 0
NumberDIMMModules  db 0
NumberRIMMModules  db 0
NumberDDRModules   db 0
SPDMemInfo         dd 0
MemModuleSize      dw 0
SPDAllMemType      dd 0
JEDECID            dd 0
JEDECID2           dd 0
ModuleSN           dd 0
NumRowAddrBits     db 0
NumColumnAddrBits  db 0

NumPhysicBanks     db 0
ModDataWidth       dw 0
SDRAMDeviceWidth   db 0
NumLogicBanks      db 0

SPDRevision        db 0
SDRAMModAttrib     db 0
SDRAMCycleTime     db 0
SDRAMCycleTimeForTrpTrcd db 0
SDRAMCycleTime2nd  db 0
SDRAMCycleTime3nd  db 0
AliSMBusHost       db 0
AMD756SMBusHost    db 0
nForceMCPTSMBusHost db 0
SISSMBusHost       db 0
SMBusHost          db 0
          ;  DMI  ;  SPD  ;
MesMemOther        db ' ',31,'???',0    ; bit 0 ;       ;
MesMemUnknown      db ' ',31,'???',0    ; bit 1 ; bit 8 ;
MesMemStandard     db ' ',31,'SPM',0    ; bit 2 ;       ;
MesMemFPM          db ' ',31,'FPM',0    ; bit 3 ;       ;
MesMemEDO          db ' ',31,'EDO',0    ; bit 4 ; bit 9 ;
MesMemParity       db ' ',31,'EC',0     ; bit 5 ; bit 18;
MesMemECC          db ' ',31,'ECC',0    ; bit 6 ; bit 19;
MesMemSIMM         db ' ',31,'SIMM',0   ; bit 7 ;       ;
MesMemDIMM         db ' ',31,'DIMM',0   ; bit 8 ; bit 4 ;
MesMemRIMM         db ' ',31,'RIMM',0   ;       ; bit 5 ;
MesMemSORIMM       db ' ',31,'SO-RIMM',0;       ; bit 6 ;
MesMemEmbedded     db ' ',31,'EMBED.',0 ;       ; bit 7 ;
MesMemBEDO         db ' ',31,'BEDO',0   ; bit 9 ;       ;
MesMemSDRAM        db ' ',31,'SDRAM',0  ; bit 10; bit 10;
MesMemDRDRAM       db ' ',31,'DRDRAM',0 ;       ; bit 11;
MesMemPN           db ' ',31,'PN',0     ;       ; bit 12;
MesMemROM          db ' ',31,'ROM',0    ;       ; bit 13;
MesMemSGDDR        db ' ',31,'DDR-SGRAM',0; bit 14;
MesMemSDDDR        db ' ',31,'DDR-SDRAM',0; bit 15;
MesMemVCSDRAM      db ' ',31,'VCSDRAM',0; bit 16;
MesMemPC200        db ' ',31,'PC1600',0 ; bit 20;
MesMemPC266        db ' ',31,'PC2100',0 ; bit 21;
MesMemPC333        db ' ',31,'PC2700',0 ; bit 22;
MesMemPC400        db ' ',31,'PC3200',0 ; bit 23;
MesMemPC66         db ' ',31,'PC66',0   ; bit 24;
MesMemPC100        db ' ',31,'PC100',0  ; bit 25;
MesMemPC133        db ' ',31,'PC133',0  ; bit 26;
MesMem600          db ' ',31,'PC600',0  ; bit 28;
MesMem700          db ' ',31,'PC700',0  ; bit 29;
MesMem800          db ' ',31,'PC800',0  ; bit 30;

NumAdrMemBuf       dw MesMemOther,MesMemUnknown,MesMemStandard,MesMemFPM
                   dw MesMemEDO,MesMemParity,MesMemECC,MesMemSIMM
                   dw MesMemDIMM,MesMemBEDO,MesMemSDRAM
NumAdrSPDMemBuf    dw MesMemUnknown,MesMemUnknown,MesMemUnknown,MesMemUnknown
                   dw MesMemDIMM,MesMemRIMM,MesMemSORIMM,MesMemEmbedded
                   dw MesMemUnknown,MesMemEDO,MesMemSDRAM,MesMemDRDRAM
                   dw MesMemPN,MesMemROM,MesMemSGDDR,MesMemSDDDR
                   dw MesMemVCSDRAM,MesMemUnknown,MesMemParity,MesMemECC
                   dw MesMemPC200,MesMemPC266,MesMemPC333,MesMemPC400
                   dw MesMemPC66,MesMemPC100,MesMemPC133,MesMemUnknown
                   dw MesMem600,MesMem700,MesMem800,MesMemUnknown

SPDCheckSum        db 0
MesSPDCheckSumErr  db 23,74,17,4,'SPD-EEPROM Checksum Error',17,7+8,0

MesMemInfo         db 22,3+35,36,17,3+8,18,'Memory Module Information',13,17,7+8
                   db 13,23,3+35,'Row Type',23,23+8+35,'Size',23,73,'Manufacturer',23,88,'Part Number',13,0
MesMemSocket       db 13,23,3+36
NumMemSocket       db '0',23,41,0
MesSDRAMCT         db 32,31,0
NumSDRAMCTHigh     times 2 db 0
                   db '.'
NumSDRAMCTLow      times 1 db 0
                   db 18,'ns',0
MesMinus           db 23,74,0C4h,0

SDRAMAccess        db 0
MesSDRAMAccess     db 23,68,'tAC:',0
NumSDRAMAccessHigh times 2 db 0
                   db '.'
NumSDRAMAccessLow  times 1 db 0
                   db 'ns',0

SupCASlat          db 0
MesSupCASlat       db 13,23,41,'CAS#:',0
NumSupCASlat       times 1 db 0
                   db 0
MesUpTo            db ' (up to ',0
MesUpToForT        db ' (xT up to ',0
NumUpTo            times 3 db 0
                   db ' MHz)',0

MesCASLat1         db '1',0
MesCASLat15        db '1.5',0
MesCASLat2         db '2',0
MesCASLat25        db '2.5',0
MesCASLat3         db '3',0
MesCASLat35        db '3.5',0
PrnZpt             db ',',0

MinRowPRecTime     db 0

MesSpace           db ' ',0
MesMinRowPRecTime  db 23,67,18,'tRP:'
NumMinRowPRecTime  times 2 db 0
                   db 0
MesNS              db 'ns',13,0
MesNSonly          db 'ns',0
MesErrSPDnum       db '???',0
MesPlus0           db '.0',0
MesPlus025         db '.25',0
MesPlus05          db '.5',0
MesPlus075         db '.75',0
MesSDRAMLabel      db 23,62,'Label: ',0
MesPCxxx           db 'PCxxx',0
MesUnbuffered      db 'U-',0
MesXxx             db 'xxx-',0
NumTacAndSPDRev    db 'xxx',0

MesPCxxxx          db 'PCxxxx',0
MesXxxxx           db 'xxxxx',0

TRCD               db 0
TRAS               db 0

MesTRAS            db 23,56,18,'tRAS:'
NumTRAS            times 2 db 0
                   db 0

MinPrToRASTime     db 0
MesMinPrToRASTime  db 13,23,3+36+3,'tRP-R,min:'
NumMinPrToRASTime  times 2 db 0
                   db 'T',0
RDRAMFmin          dw 0
RDRAMFmax          dw 0
MesFMinMax         db 30,23,73,18,'Fmin:'
NumFMin            times 4 db 0
                   db 32,31,'MHz',30,23,88,'Fmax:'
NumFMax            times 4 db 0
                   db 32,31,'MHz',13,0

MesMemModSize      db 30,23,66,0
NumMemModSize      times 5 db 0
                   db 32,31,'MB',23,74,31,0

NumJEDECID         times 2 db 0
                   db 'h',0
MesManufPartNum    db 23,88,18,' '
NumManufPartNum    times 17 db 0
                   db 0

MesMemDMISpeed     times 3 db 0
                   db 'ns',0
DIMMmodules        db 0
MSpeedIdx          dd 0
MemSpeedIndex      db 13,23,3,'Memory Bandwidth  ',23,32,':',23,33,32,31,0
NumMemSpeed        times 8 db 0
                   db 32,31,'MB/s',0
XMSmemLength       dd 0
MemCheckSum        dd 0
MemCheckCounter    dd 0
PriznMemLoop       db 0

PCIVideoDetected   db 0
VideoMEM           dw 0
MesVESAMem         db 13,23,3,'VESA memory  : ',31,0
MesVideoMem        db 13,23,3,'Video memory : ',31,0
TotalVESAMem       times 6 db 0
                   db 32,31,'KB',0
VideoMemRange      dd 0
NvidiaMem          dw 0
TotalVideoMem      times 3 db 0
                   db 32,31,'MB',0

MesVideoMemSpeed   db ' (',0
NumVideoSpeedVGA   times 6 db 0             ; as SpeedToAsc has it
                   db 32,31,'KB/s)',0

MesVideo           db 13,23,3,'VESA OEM     : ',31
VESAOEMString      times 32 db 0
                   db 0
VGASpeed           dd 0
VideoMode          dw 0
AllTestVideoMode   db 0
VESA101105         db 0

HDDTestComplite    db 0
MesCpuTest         db 22,35+5,45,17,7+8,'Processor benchmark',0
MesHDDTest         db 22,35+8,53,17,7+8,'Hard drive speed',0
MesPercentCompl    db 22,14,45,18,17,7+8
NumPercentCompl    times 2 db 0
                   db ' % Complete',0
MesCDTest          db 22,35+9,53,17,7+8,'CD drive speed',0
MesTesting         db 22,3,53,17,7+8,'Testing...',0
MesNoIndex         db 22,3,53,17,7+8,18,'Invalid   ',0
MesSkipped         db 22,3,53,20,17,2+8,18,' Skipped '
SkippedTT          db '  ',0
MesCDSkipped       db 17,2+8,18,'Skipped   ',0
MesAvgMaxSkipped   db 23,79,17,2+8,18,' Skipped         ',0

NumCpuSpeed        db 22,2,45,17,7+8
NumCpuSpeedH       times 8 db 0
                   db 0
NumHDDSpeed        db 22,2,53,17,7+8
NumHDDSpeedH       times 10 db 0
                   db 0

SkaleProc          db 1
NumberDrives       db 0

          align 2, db 0
Heads              dd 0
Sectors            dd 0
Tracks             dd 0
TotalNumSectL      dd 0
                                        ;TotalNumSectH      DD ?
                                        ;BytePerSect        DD ?
Int13ExtSup        db 0
Int13ExtDriveCapable dw 0
Int13Error         db 0

          align 2, db 0
ResWriteTrack      dd 0
DiskAdrPack        db 10h               ;PacketSize
                   db 0                 ;
NumTransferBlock   dw 0                 ;
TransferBufferL    dw 0                 ; Ofs
TransferBufferH    dw 0                 ; Seg
AbsNumBlockL       dd 0                 ;
AbsNumBlockH       dd 0                 ;

PCIIDEDevList      dw 105Ah,0D30h,105Ah,0D38h,105Ah,4D30h,105Ah,4D33h
                   dw 105Ah,4D38h,1095h,0646h,1095h,0648h,1095h,0649h
                   dw 1103h,0300h,1103h,0400h
                   dd 0                 ; END
PCIVideoDevList    dw 5333h,8A22h,5333h,8A23h
                   dd 0                 ; END

          align 2, db 0
IDE0BaseIO         dw 1F0h
IDE1BaseIO         dw 170h
IDE2BaseIO         dw 1E8h
IDE3BaseIO         dw 168h
TotalAllDrive      dw 0
TotalHDD           db 0
TotalCD            db 0
AllDrives          db 0
AllParam           db 13,23,3,'Hard drive '
DiskNumber         db '0 : ',31,0
MesHddCol          db 30,23,27,0       ; after a drive's size
NumTracks          times 6 db 0
                   db 0
MesCelinders       db 'C ',31,0
NumHeads           times 6 db 0
                   db 0
MesHeads           db 'H ',31,0
NumSectors         times 6 db 0
                   db 0
MesSectors         db 'S',30,0

MesHddSizeGB       db 23,32
NumHddSizeGB       times 7 db 0
                   db ' ',31,'GB',0
MesHddSizeMB       db 23,35
NumHddSizeMB       times 4 db 0
                   db ' ',31,'MB',0
MesATAscobka       db ')',17,7+8,0
MesPrnAtaFuture    db 17,7+8,22,53,3,0

NumRPM             times 5 db 0
                   db 32,31,'RPM',0
MesCacheBufferSize db 'Cache: ',31,0
NumCacheBufferSize times 5 db 0
                   db 'KB',0
MesPIO             db 'PIO ',31
NumPIO             times 1 db 0
                   db 0
MesSupports        db 'Supports ',0
MesComma           db ', ',0
AtaItems           db 0         ; bit 0: the line has something, bit 1: `Supports' is on it
MesDMA             db 'DMA ',31
NumDMA             times 1 db 0
                   db 0
MesUDMA            db 'UDMA ',31
NumUDMA            times 1 db 0
                   db 0
MesSelectedDMA     db '('
NumSelectedDMA     times 1 db 0
                   db ')',0

DefaultDrive       db 0
TotalSpeedCounter  db 0
TestingHDDnumber   db 0
HeadNumber         db 0

MesHDDforInfo      db 13,23,3,17,6+8
AtaPortLetter      db 0,':'
AtaMSLetter        db 0,' ATAdevice: ',31,17,7+8,0
IDEATAdevices      times 2 db 0
                   db '): ',31,17,7+8,0        ; for the report
MesATAPIPort       db 13,23,3
AtapiPortLetter    db 0,':'
AtapiMSLetter      db 0,0
MesATAPIforInfo    db ' ATAPI    : ',31,0
MesCDROMforInfo    db ' CD-ROM   : ',31,0   ; it says it is a CD-ROM device; DVD drives and burners do too
IDEATAPIdevices    times 2 db 0

ATAPIPacket        db 5Ah
                   db 0
ATAPIPage          db 0
                   times 4 db 0
ATAPIPageLength    dw 0
                   times 3 db 0

PrnHDDmodel        db 13,23,4,31,192,196,31,' Model (',0

BadDownScr         db 0
SkipDriveSelect    db 0
MesDriveSelect     db 22,69,4,17,3+8,18,'Drive Selection',0
MesForWin          db 22,71
YposForPrn         db 3,17
LitingPriznak      db 7+8,0
MesHDDForWin       db 'Hard drive '
NumberHDD          db '0',0
MesCDForWin        db 'CD drive   '
NumberCD           db '0',0
NumFastFullTest    db 22,69,3,17,3+8,'Method: ',0

MesHddNum          db 22,53,2,17,7+8,19,'HDD ',31
HDDNum             db 1,' ',0
MesTestingTrack    db 17,7+8,22,53,33,19,'Testing track :',0;
MesHDDFastTest     db 23,94,19,17,6+8,'FAST ',31,'TEST',0
MesHDDFullTest     db 23,94,19,17,2+8,'FULL ',31,'TEST',0
MesInt13Ex         db 23,88,19,17,7,' I13E ',0
MesLTreugScob      db '<',0
MesRTreugScob      db '>',0

MesFastTest        db 19,17,6+8,'FAST TEST',0
MesFullTest        db 19,17,2+8,'FULL TEST',0
MesRandomSeekTime  db 17,5+8,22,53,5,19,'Random seek time',23,76,':',0
RandomResultSeek   db 17,5+8,22,80,5,18,31
NumRandomSeekSpeed times 5 db 0
                   db 32,31,'ms',0
MesTrackSeekTime   db 17,4+8,22,53,4,19,'Average/Max seek time',23,76,':',0

AvgMaxSeekTime     db 17,4+8,22,80,4,18,31
AvgSeekSpeed       times 5 db 0
                   db 23,87,31
MaxSeekSpeed       times 6 db 0
                   db 0
MesAvgMaxSeekTime  db 17,4+8,22,85,4,'/',23,93,31,'ms',0

MesTimingSeek      db 18,17,7+8,22,69,33
Track              times 6 db 32
ForUscoren         db ' from '
TotalTrack         times 6 db 32
                   db 0
ResultTT           db 17,2,22,53,6,19,'Track-to-track seek',23,76,':   ',18,31
TTSpeed            times 5 db 0
                   db 32,31,'ms',0

MesRandomAccess    db 17,1+8,22,53
LineCorrect1       db 7,19,'Random access time',23,76,':   ',18,31
NumRandomAccess    times 5 db 0
                   db 32,31,'ms',0

ResultSpeedHDD     db 17,6,22,53
LineCorrect2       db 9,19,'Linear verify speed',23,76,':  ',18,31
VerifySpeedHDD     times 6 db 0
                   db 32,31,'KB/s',0

ResultReadHDD      db 17,6+8,22,53
LineCorrect        db 10,19,'Linear read speed',23,76,':  ',18,31
ReadSpeedHDD       times 6 db 0
                   db 32,31,'KB/s',0

ResultWriteHDD     db 17,7,22,53
LineCorrect5       db 11,19,'Linear write speed',23,76,':  ',18,31
WriteSpeedHDD      times 6 db 0
                   db 32,31,'KB/s',0

ResultBufferedHDD  db 17,5+8,22,53
LineCorrect4       db 8,19,'Buffered read speed',23,76,':  ',18,31,0
MesBufferedSpeedHDD db 23,79,18,30,31
BufferedSpeedHDD   times 6 db 0
                   db 32,31,'KB/s',0

HDDResBuff         times 17*4*8 db 0
CDResBuff          times 10*4*4 db 0

          align 4, db 0
RealTrack          dd 0
TotallSeekSpeed    dd 0
SumSeekSpeed       dd 0
OldTotallSeekSpeed dd 0
TotallTTSpeed      dd 0
NewTekushSpeed     dd 0
TotallRandomAccess dd 0
AverageRNDAccess   dd 0

AntialisingPer1    dd 0

AntialisingPer2    dd 0
AntialisingPer3    dd 0

AntialisingSeed    db 0
DisableAntialising db 0

SumVertKoord       dd 0
NumVertKoord       dw 0
TekuhPointHor      dw 0

MashtabHdd         dw 0
MashtabHddSeek     dw 0
MashtabHddSeekTT   dw 0
TekuhPointVert     dw 0
PointVert          dw 0
OldTekuhPointVert  dw 0
CounterHDDFastTest dd 0
HDDKolichProxodov  dd 0
SeekProblem        db 0
AtaStill           times 8 db 0         ; 1: the drive on this place says it doesn't spin
SkipVerify         db 0

SeekMashtab        db 13,19,17,7+8,22,95
NumYposSeekMashtab db 0
NumSeekMashtab     times 6 db 0
NumSDxSpeed        db 0,102,31
NumXSpeedMastab    times 3 db 0
                   db 'X',0
MesMs              db 13,19,22,97,32,'(ms)',0
MesKbsec           db 13,19,22,95,33,'(KB/s)',0

          align 2, db 0
ZamerSpeedEAX      dd 0
ZamerReadEAX       dd 0
TotallReadSpeed    dd 0
ResHDDCacheSpeed   dd 0
AverageSeek        dd 0
MaxSeek            dd 0
AverageSpeed       dd 0
MaxHDDtransfer     dd 0
MinHDDtransfer     dd 0

SeekZamer          dw 0
MashtabHddRead     dw 0
AverageTT          dw 0
MesTestCancel      db 22,3,31,17,4,'Testing cancelled.',17,7+8,' Press ',17,2+8,'SPACE',17,7+8,' for menu.',0
MesVTOCErr         db 22,3,31,17,4,'Error TOC.',0
MesTestComplete    db 22,3,31,17,7+8,'Tests complete. Press ',17,2+8,'SPACE',17,7+8,' for menu.',0
AutoPCXFileName    db 'sstimg'
NumPCXFileName     times 2 db 0
                   db '.pcx',0
AutoReportFileName db 'sstrep'
NumReportFileName  times 2 db 0
                   db '.txt',0
SysBiosFileName    db 'sysbios.rom',0

MesReportOK        db 22,3,31,17,7+8,'Reports are ready.',0
%include 'xtdata.inc'
XtDrives  dw NumDriveName0,NumDriveName1,NumDriveName2,NumDriveName3,NumDriveName4,NumDriveName5,NumDriveName6,NumDriveName7
VerifyBogus        db 0
MesVerifyNA        db 17,6,22,53
LineVerifyNA       db 9,19,'Linear verify speed',23,76,':  ',18,'Invalid',0
MesRepVerifyNA     db 13,26,18,'Linear verify speed',26,41,': Invalid',0
MesReadNA          db 17,6+8,22,53
LineReadNA         db 10,30,19,'Linear read speed',23,76,':  ',18,'Invalid     ',0
SmallPieces        db 0                 ; quick test, big cylinders: read pieces of one
FirstHead          dd 0
EndHead            dd 0
TestHeads          dd 0                 ; heads in a piece, or all
MesRepReadNA       db 13,26,18,'Linear read speed',26,41,': Invalid',0
MesPressSpace      db 22,3,33,17,7+8,'Press ',17,2+8,'SPACE',17,7+8,' to continue or ',17,2+8,'ESC',17,7+8,' to exit.',0
MesErrPCX          db 22,3,31,17,4,'Write error. ',17,7+8,'Cannot create PCX report file.',0
MesErrReport       db 22,3,31,17,4,'Write error. ',17,7+8,'Cannot create TXT report file.',0
MesPressAnyKey     db 22,3,32,17,7+8,'Press ',17,2+8,'ESC',17,7+8,' to exit.',0
MesPressC          db 22,3,31,17,7+8,'Press ',17,2+8,'C',17,7+8,'- add comments, ',17,2+8,'S',17,7+8,'- Save As... or',17,2+8,' ENTER',17,7+8,'.',0
MesPressR          db 22,3,32,17,7+8,'Press ',17,2+8,'R',17,7+8,' for report, ',17,2+8,'Q',17,7+8,' for QR code.',0
MesQRLong          db 22,3,31,17,4,'Results too long for a QR code.',0
MesAskMem          db 22,3,32,17,7+8,'Use keys: ',17,2+8,'Enter Space Esc',17,7+8,'.',0
MesMemWindow       db 22,69,4,17,3+8,18,'Memory test',19
                   db 22,70,6,17,2+8,'Enter',17,7+8,'  test it'
                   db 22,70,7,17,2+8,'Space',17,7+8,'  skip it'
                   db 22,70,8,17,2+8,'Esc',17,7+8,'    end tests',0
MesPressDriveSl    db 22,3,32,17,7+8,'Use keys: ',17,2+8,25,24,' ',25,25,' ENTER SPACE ESC',17,7+8,'.',0
MesPressI          db 22,3,33,17,7+8,'Press ',17,2+8,'I',17,7+8,' for PCI/PnP info, ',17,2+8,'ESC',17,7+8,' to exit.',0
MesPressIM         db 22,3,33,17,7+8,'Press ',17,2+8,'I',17,7+8,' for PCI/PnP, ',17,2+8,'M',17,7+8,' for memory, ',17,2+8,'ESC',17,7+8,' to exit.',0
MesPressM          db 22,3,33,17,7+8,'Press ',17,2+8,'M',17,7+8,' for memory info, ',17,2+8,'ESC',17,7+8,' to exit.',0
MesPressEsc        db 22,3,33,17,7+8,'Press ',17,2+8,'ESC',17,7+8,' to exit.',0
MesPressL          db 22,3,33,17,7+8,'Press ',17,2+8,'L',17,7+8,' for continuous loop of memory test.',0

DOSCommandStr      times 80 db 0
MesPressAnyKeyEng  db 13,10,'Press any key...',13,10,'$'
DetSMARTdrv        db 0
CacheDIV           dd 0
NumberMemTest      db 0
          align 2, db 0
ResCacheSpeedRepl  times 13 dd 0
ResCacheSpeedLodsd times 13 dd 0
ResCacheSpeedStosd times 13 dd 0
ResCacheSpeedMovsq times 13 dd 0
ResCacheSpeedLodsq times 13 dd 0
ResCacheSpeedStosq times 13 dd 0

ResultsNew         times 13 db 0        ;Результаты о найденных кэш
L1FastRes          dd 0
DivMastabaMemSpeed dd 0
LastPointInMemGrp  dw 0
XtMemSteps         db 2,5,7,10,14,17,21
XtMemCols          db 1,2,0,4,5,3       ; NumberMemTest's order to that of ResCacheSpeedRepl and on
                   align 2, db 0
XtMemTests         dw MemSpeedBlockLodsd,MemSpeedBlockStosd,MemSpeedBlockRepl
                   dw MemSpeedBlockLodsq,MemSpeedBlockStosq,MemSpeedBlockMovsq

AllCache           db 0
MesZamerMemSpeed   db 17,7+8,22,63
CorrectIfMemErr1   db 36,0
MesChipCache      db 13,23,63,'Data ',31,'cache ',31,'L'
NumberCache        db 0,0
MesMBCache         db 13,23,63,'MB ',31,'Cache',0
MesCacheSpeed      db ' ',31,'('
CacheSize          times 4 db 0
                   db ' ',31,'KB)-'
NumCacheSpeed      times 8 db 0
                   db 32,31,'MB/s',0

MesZamerMemSpeedM  db 13,23,63,19,'Memory throughput',23,84,'-'
NumZamerMemSpeedM  times 8 db 0
                   db 32,31,'MB/s',0

DisableMem         db 0
DisablePnP         db 0

MemTestExit        db 0
MemTestErr         dd 0

MesBlockTest       db 19,17,7+8,22,63
CorrectIfMemErr2   db 36,'Results testing memory-timing',22,98,36,'(MB/s)',22,60,58,31
NumBSHkala         times 5 db 0
                   db 23,66,31
                   times 5 db 0
                   db 23,75,31
                   times 5 db 0
                   db 23,84,31
                   times 5 db 0
                   db 23,93,31
                   times 5 db 0
                   db 23,100,32
                   times 5 db 0
                   db 17,7+8,22,99,38,31
NumHkala1          times 5 db 0
                   db 22,99,42,31
NumHkala2          times 5 db 0
                   db 22,99,46,31
NumHkala3          times 5 db 0
                   db 22,99,50,31
NumHkala4          times 5 db 0
                   db 22,99,54,31
NumHkala5          times 5 db 0
                   db 0

MesReadBlock       db 19,22,87,43,17,6+8,196,196,17,7+8,' Reading',0
MesWriteBlock      db 19,22,87,44,17,1+8,196,196,17,7+8,' Writing',0
MesReplBlock       db 19,22,87,45,17,2+8,196,196,17,7+8,' Moving',0

MesMMXReadBlock    db 19,22,87,47,17,6,196,196,17,7+8,' MMX Reading',0
MesMMXWriteBlock   db 19,22,87,48,17,1,196,196,17,7+8,' MMX Writing',0
MesMMXMoveBlock    db 19,22,87,49,17,5,196,196,17,7+8,' MMX Moving',0

CDROMTest          db 0
CDtested           db 0
HddTest            db 0
EnableWriteHDDInCL db 0
EnableWriteHDD     db 0
Method             db 0
KolihCDROM         db 0
ForvCDROM          db 0
AllSectorCDROM     dd 0
TekSectorCDROM     dd 0

TekSectorCDROMfast dd 0
TekSectorCDROML    dd 0
TekSectorCDROMH    dd 0
OsnovnDivade       dd 0
CDtestSkipped      db 0
HorKoord           dw 0
SectorsRead        dw 0
SectorsCounter     db 0
ErrorRead          db 0
OldErrorRead       db 0
OldReadUnstab      dw 0
UnstabRead         db 0
OldUnstab          db 0
SectorSize         dw 0
TotalResultSpeedL  dd 0
TotalResultSpeedH  dd 0
KolihProhodov      dd 0
DivMastabCDROM     dd 0
MaxResultSpeed     dd 0
MaxResultSpeedSecond dd 0
MaxResultSpeedTek  dd 0
RealResultSpeed    dd 0
TotalUnstab        dw 0
TotalError         dw 0
BasicDivadeL       dd 0
BasicDivadeH       dd 0
BasicDivadeG       dd 0
TekushSpeedCDROM   dd 0
TekushSpeedCDGrp   dd 0
TekushSeekCDROM    dd 0
CDROMSeekColor     dw 0
MaxResSpeedMashtab dd 0
ResultSeekMashtab  dw 0
CompareGraph       dw 0
MesFullMethod      db 17,2+8,22,96,36,'FULL',22,96,37,'TEST',0
MesSmartMethod     db 17,6+8,22,96,36,'FAST',22,96,37,'TEST',0
MesCDROM           db 19,22,53,2,17,7+8,'Results testing CD drive '
NumCDROM           db 'X'
                   db 22,53,3,17,2+8,'Average read speed',23,76,':',23,84,32,31,'KB/s -       X',30
                   db 22,53,4,17,2,'Maximal read speed',23,76,':',23,84,32,31,'KB/s -       X',30,0
MesCDROMunstab     db 22,53,5,17,6+8,'Unstable read zone',23,76,':'
                   db 22,53,6,17,4+8,'Fatal errors zone',23,76,':',0
MesRandAccessCDROM db 18,22,53,5,17,1+8,'Random access time',23,76,':',23,84,32,31,19,'ms',30,0
Mes13SeekCDROM     db 18,22,53,6,17,6+8,'1/3 seek time',23,76,':',23,84,32,31,19,'ms',30,0
MesFullSeekCDROM   db 18,22,53,7,17,5+8,'Full seek time',23,76,':',23,84,32,31,19,'ms',30,0
MesSeekTestCDROM   db 18,22,53,8,17,4+8,'Average access time',23,76,':',23,84,32,31,19,'ms',30,0

MesCheckReadSpeed  db 22,54,36,17,7+8,18,'Checking read speed...',0
MesCheckAccessTime db 22,54,36,17,7+8,18,'Checking access time...',0

MesSectorAllSec    db 22,54,36,17,7+8,18,'Testing sector   :',0
MesFrom            db 23,81,'from '
NumSectorCDROM     times 6 db 0
                   db 0
MesSectorAllRead   db 22,54,37,'Total read',23,71,':',23,78,'MB from ',31
NumAllTotalRead    times 4 db 0
                   db 30,'MB',0
InposibleCDTEST    db 22,53,8,17,4+8,18,'Access time test and compare results'
                   db 22,53,9,'were skipped. Testing disk ',0
SmallCD            db 'under 596MB.',0
ErrorCD            db 'has errors.',0

MesReadSpeedCDROM  db 18,22,83-4,3,17,2+8
NumReadSpeedCDROM  times 5 db 32
                   db 23,91
NumXspeed          times 3 db 48
                   db '.'
                   times 2 db 48
MesMaxReadSpeedCD  db 22,83-4,4,17,2
NumMaxReadSpeedCD  times 5 db 32
MesMaxXspeed       db 23,91
NumMaxXspeed       times 3 db 48
                   db '.'
                   times 2 db 48
                   db 19,22,84-4,5,17,6+8
NumTotalUnstab     times 3 db 32
                   db 22,84-4,6,17,4+8
NumTotalError      times 3 db 32
                   db 0

DriveCDROMNotReady db 22,3,31,17,7+8,'Insert ',17,2+8,'Data CD',17,7+8,' in CD drive '
NumCDdrive         db '0',0

MesESC             db 22,3,32,17,7+8,'Press ',17,2+8,'ESC',17,7+8,' to cancel tests,',17,2+8,' SPACE',17,7+8,' to skip test.',0

MesSectorCDROM     db 18,22,53+21,36,17,7+8
NumTekSectorCDROM  times 6 db 32
                   db 22,53+21,37,31
NumTotalRead       times 4 db 32
                   db 30,0

NumRndSeekTestCDROM db 18,22,82-4,5,17,1+8
NumRndSeekTestCDROMH times 6 db 0
                   db 0

Num13SeekTestCDROM db 18,22,82-4,6,17,6+8
Num13SeekTestCDROMH times 6 db 0
                   db 0

NumFullSeekTestCDROM db 18,22,82-4,7,17,5+8
NumFullSeekTestCDROMH times 6 db 0
                   db 0

NumSeekTestCDROM   db 18,22,82-4,8,17,4+8
NumSeekTestCDROMH  times 6 db 0
                   db 0

MesSectorCDROMSeek db 18,22,53+21,36,17,7+8
NumTekSectorCDROMH times 6 db 32
NumSkipTekSectorCDROML db '  ',25,17,25,16,'  '
NumTekSectorCDROML times 6 db 32
                   db 0

MesFullTestStart   db 22,3,31,17,7+8,'Press ',17,2+8,'ENTER',17,7+8,' to run full '
NumFullTestHDD     db ' CD tests.',0

PCICounter         db 0
ISAPnPCounter      db 0
NumberLastPCIBus   db 0

NumPCIStr          db 0

NumberPCIBus       db 0                 ;1 Первый байт структуры
NumRepPCIDev       db 0                 ;1
NumRepPCIFun       db 0                 ;1
PIClass            db 0                 ;1
SubClass           db 0                 ;1
ClassCode          db 0                 ;1
HeaderType         db 0                 ;1
PCIVEN             dw 0                 ;2
PCIDEV             dw 0                 ;2
PCIREV             db 0                 ;1
PCISUBSYSVEN       dw 0                 ;2
PCISUBSYSDEV       dw 0                 ;2
NumPCISeg          dw 0                 ;2
NumPCIDevVendor    dw 0                 ;2
NumPCIDevName      dw 0                 ;2
NumPCIVideoDev     db 0                 ;1 Данные которые обнуляются перед новым устройством
VerAGP             db 0                 ;1
SupAGPRate         db 0                 ;1
AGPDataRate        db 0                 ;1
AGPEnable          db 0                 ;1
AGPCapIdReg        dd 0                 ;4
AGPStatusReg       dd 0                 ;4
AGPCommandReg      dd 0                 ;4
MemBase0           dd 0                 ;4
MemBase1           dd 0                 ;4
MemBase2           dd 0                 ;4
MemBase3           dd 0                 ;4
MemBase4           dd 0                 ;4
MemBase5           dd 0                 ;4
MemBaseRange0      dd 0                 ;4
MemBaseRange1      dd 0                 ;4
MemBaseRange2      dd 0                 ;4
MemBaseRange3      dd 0                 ;4
MemBaseRange4      dd 0                 ;4
MemBaseRange5      dd 0                 ;4
EndOfPCISruct      db 0                 ;1 Последний байт структуры

FoundAGPController db 0

StringPos          dw 0
MesDitailedInfo    db 23,24-3
NumPCIVen          times 4 db 0
                   db 23,33-6
NumPCIDev          times 4 db 0
                   db 23,44-11
NumPCIRev          times 2 db 0
                   db ' '
NumPCISubSysVen    times 4 db 0
NumPCISubSysDev    times 4 db 0
                   db ' ',0

MesPciInstalled    db 22,3,36,17,3+8,18,'PCI/AGP Device Information',0
MesPCIBIOSVersion  db 30,18,17,3+8,'PCI ',31
NumMajorPciVersion times 1 db 0
                   db '.'
NumMinorPciVersion times 2 db 0
                   db 0
MesAGPVersion      db 18,17,3+8,'AGP ',31
NumMajorAGPVersion times 1 db 0
                   db '.'
NumMinorAGPVersion times 1 db 0
                   db 0
MesSupAGPRate      db 18,17,3+8,32,31,'('
NumSupAGPRate      times 1 db 0
                   db 'x)',0

MesPCIVideo        db 13,23,3,'Video        : ',31,0
MesAGPVideoNotRate db 13,23,3,'AGP video    : ',31,0
MesAGPVideo        db 13,23,3,'AGP/',17
NumAGPColorRate    db 6+8
NumSupAGPVideoRate times 1 db 0
                   db 'x',17,7+8,'       : ',31,0

OldPCIDevice       dw 0
NumPCIDeviceID     times 4 db 0
                   db 'h',0
MesPCITitle        db 22,3,38,17,7+8,'Bus Dev Fun IRQ  Device',13,0
MesPCITitle1       db 22,3,38,17,7+8,'Bus Dev Fun IRQ  VenID DevID Rev SubSysID  Class',13,0
MesNumberPCIBus    db 13,23,2
NumNumberPCIBus    times 4 db 0
NumNumberPCIDevice times 4 db 0
NumNumberPCIFunct  times 4 db 0
NumIRQPCIDevice    times 4 db 0
                   db '  ',0
XPosPCIList        db 0
YPosPCIList        db 0
GetPCIInfoOK       db 0
PCIRepInfoGeting   db 0
NextBusScanOK      db 0
NumPCIVendor       times 256 db 0

Year               dw 0
Day                db 0
Month              db 0
Minutes            db 0
Hour               db 0
DayLight           db 0
Seconds            db 0
MesDateTime        db 22,3,32,17,7+8
NumDay             times 2 db 0
                   db '-'
NumMonth           times 2 db 0
                   db '-'
NumYear            times 4 db 0
                   db 0
MesHour            db ' '
NumHour            times 2 db 0
                   db ':'
NumMinutes         times 2 db 0
                   db ':'
NumSeconds         times 2 db 0
                   db 0

CurrCSN            db 0
CtrlSata           db 0
PnPDevs            times 8*8 db 0       ; storage devices of ISA PnP cards, see ctrl.h
                   db 0                 ; ends the list
PnPTag             db 0
PnPLdn             db 0
PnPItem            times 4 db 0         ; the first bytes of a small item
pnprdr             db 80h
ANSIIDstring       db 0
ISAConfigStrucSupport db 0
CSNFromISAConfigStruc db 0FFh

XPosISAPnP         db 18
MesISAPnP          db 22,3
PCIcorrection      db 36,17,3+8,18,'ISA PnP Device Information',13,13
                   db 23,3,17,7+8,'Card  Vendor ID  Serial No  ANSI ID String',13,0

MesISAPnPCard      db 13,23,3+3
NumISAPnPCard      db 48,23,11,0
PosAdrNamePnPCard  dw AdrNameISAPnP+2
AdrNameISAPnP      dw NameISAPnP
                   times 9 dw 0
PosNameISAPnPBuf   dw NameISAPnP
SerialIDbuff       times 72 db 0        ;Vendor_ID+Ser.Num по 9 байт на плату, 8 плат
VendorIDISAPnP     times 7 db 0
                   db '   '
SerialNoIDISAPnP   times 8 db 0
                   db '  ',0
NameISAPnP         times 256 db 0

CacheBenchLabel    db 0

MesCacheMemBench   db 22,38,36,17,3+8,18,'Cache/Memory Benchmark',13,17,7+8
                   db 13,23,58+3-3,'Read',23,67+2+3-2,'Write',23,80+2+3-1,'Move',23,92+3,'Average',13,0
MesMMXCacheMemBench db 22,38,48,17,3+8,18,'MMX',tm,'Cache/Memory Benchmark',13,17,7+8
                   db 13,23,55+3-3,'MMX Read',23,66+3-2,'MMX Write',23,79+3-1,'MMX Move',23,92+3,'Average',13,0
MesCacheLevel      db 13,23,38,'Cache Level ',31
NumberCacheBench   times 1 db 0
                   db 30,0
MesMemBench        db 13,23,38,'Memory',0
NumCacheMemBench   db 23,55-3
NumReadMemBench    times 8 db 0
                   db 32,31,'MB/s',30,23,67-2
NumWriteMemBench   times 8 db 0
                   db 32,31,'MB/s',30,23,79-1
NumReplMemBench    times 8 db 0
                   db 32,31,'MB/s',30,23,91
NumAverageMemBench times 8 db 0
                   db 32,31,'MB/s',30,0

NumAveraging1      dd 0
NumAveraging2      dd 0
NumAveraging3      dd 0
NumAveraging4      dd 0
NumAveraging5      dd 0

          extern ChipsetsList,MemManufacturerList

MesRepFile         db 13,'System Speed Test  Ver ',SpeedsysVer,26,33,'Report file - created on ',0
MesPCXRepFile      db 22,3,31,17,7+8,'System Speed Test  Ver ',SpeedsysVerScr,22,3,33,'Report file - created on ',0

MesRepV86Mode      db 13,13,'CPU is in V86 mode: ',0
MesRepNo           db 'No',0
MesRepYes          db 'Yes',0
MesRepCPU          db 13,'Processor',26,18,': ',0
NumRepCPUVendor    dw 0
NumRepCPUModel     dw 0
MesRepMhzViaRDTSC  db 13,'Frequency via TSC : ',0
MesRepExternClock  db 13,'External clock    : ',0
MesRepWriteAloc    db 13,'Write Allocate    : ',0
MesRepCPUID        db 13,'CPUID (TFMS)',26,18,': ',0
MesRepMicrocodeRev db 13,'Microcode Revision: ',0
NumRepMicrocodeRev times 8 db 0
                   db 0

MesRepFeatureReg   db 13,'Feature',26,18,': ',0
MesExtCPUparam     db 13,'Extended CPUID',26,18,': '
ExtNumCPUtype      times 1 db 0
ExtNumCPUfamily    times 1 db 0
ExtNumCPUmodel     times 1 db 0
ExtNumCPUstepping  times 1 db 0
                   db '  ',0
CPUNameString      db 13,'CPU Name String   : ',0
MesRepOriginalClock db 13,'Original CPU Clock',26,18,': ',0
OriginalCPUClock   times 4 db 0
                   db ' MHz (',0
OriginalExternalClock times 4 db 0
                   db ' MHz x ',0
OriginalMultiplier times 5 db 0
MesScobka          db ')',0
MesRepOverclocking db ' (Overclocking: +',0
NumRepOverclocking times 7 db 0
                   db '%)',0
MesRepPlatformID   db 13,'Platform ID',26,18,': ',0
MesRepBrandID      db 13,'Brand ID',26,18,': '
NumRepBrandID      times 2 db 0
                   db 'h',0
MesRepSlot1        db 'Slot 1',0
MesRepSlot2        db 'Slot 2',0
MesRepMobileBGA2   db 'Mobile BGA2',0
MesRepSocket370pga db 'Socket 370 (PPGA Package)',0
MesRepSocket370fcpga db 'Socket 370 (FC-PGA Package)',0
MesRepSocket370fcpga2 db 'Socket 370 (FC-PGA2 Package)',0
MesRepMobileuPGA2  db 'Mobile uPGA2',0
MesRepSocket478    db 'Socket 478',0

MesRepCache        db 13,'L'
NumRepCacheNumber  times 1 db 0
                   db ' Cache size',26,18,': ',0
NumRepCache        times 5 db 0
                   db ' KB',0

MesRepL2Latency    db 13,'L2 Cache Latency',26,18,': '
NumRepL2Latency    times 1 db 0
                   db 0

MesRepSN           db 13,'Serial Number',26,18,': ',0
NumCPUSerialNumberEAXH times 4 db 0
                   db '-'
NumCPUSerialNumberEAXL times 4 db 0
                   db '-'
NumCPUSerialNumberEDXH times 4 db 0
                   db '-'
NumCPUSerialNumberEDXL times 4 db 0
                   db '-'
NumCPUSerialNumberECXH times 4 db 0
                   db '-'
NumCPUSerialNumberECXL times 4 db 0
                   db 0

MesRepExtFeature   db 13,'Extended Feature  : '
NumExtFeatureRegH  times 4 db 0
NumExtFeatureRegL  times 4 db 0
                   db 'h',0

MesRepCPUbench     db 13,'CPU speed index   : ',0
NumRepCodeName     dw 0

MesRepMemorySize   db 13,13,'Total memory size : ',0
MesRepChipset      db 13,'Mainboard chipset : ',0
MesRepMainboard    db 13,'Mainboard model   : '
NumRepMainboard    times 64 db 0

MesRepPCIVideo     db 13,13,'PCI Video',26,18,': ',0
MesRepAGPVideo     db 13,13,'AGP Video',26,18,': ',0
MesSupportAGPrate  db 13,'Support AGP rate  : ',0
NumSupportAGPrate  times 1 db 0
                   db 'x',0
MesDesiredAGPrate  db 13,'Desired AGP rate  : '
NumDesiredAGPrate  times 1 db 0
                   db 'x',0
MesAGPoperations   db 13,'AGP Operations',26,18,': ',0
MesAGPEnabled      db 'Enabled',0
MesAGPDisabled     db 'Disabled',0
MesFastWrites      db 13,'AGP Fast Writes   : ',0
MesSBA             db 13,'AGP SBA',26,18,': ',0
MesFWSupport       db 'Supported, Status: ',0
MesNotSupport      db 'Not Supported',0

MesAGPStatusReg    db 13,'AGP Status Reg.   : '
NumAGPStatusRegH   times 4 db 0
NumAGPStatusRegL   times 4 db 0
                   db 'h',13,'AGP Command Reg.  : '
NumAGPCommandRegH  times 4 db 0
NumAGPCommandRegL  times 4 db 0
                   db 'h',0
MesRepVideo        db 13,'Video             : ',0
MesRepVESAOEM      db 13,13,'VESA OEM String   : ',0
MesRepVESAMem      db 13,'VESA video memory : ',0
MesRepVideoMem     db 13,'Total video memory: ',0

AllParamForRep     db 13,'Hard drive '
DiskNumberForRep   db '0',26,18,': ',0
MesRepMaxSeekTime  db 13,26,18,'Average/Max seek time',26,41,': ',0
MesRepSeekTime     db 13,26,18,'Random seek time',26,41,': ',0
MesRepTtoTSeek     db 13,26,18,'Track-to-track seek',26,41,': ',0
MesRepRandAccess   db 13,26,18,'Random access time',26,41,': ',0
MesRepLinTransfer  db 13,26,18,'Linear verify speed',26,41,': ',0

MesRepMaxMinVerify db 13,26,18,'Min/Max verify speed',26,41,': ',0
MesRepPrnDev       db ' / ',0

MesRepLinRead      db 13,26,18,'Linear read speed',26,41,': ',0
MesRepMaxMinRead   db 13,26,18,'Min/Max read speed',26,41,': ',0

MesRepLinWrite     db 13,26,18,'Linear write speed',26,41,': ',0
MesRepMaxMinWrite  db 13,26,18,'Min/Max write speed',26,41,': ',0

MesRepBufferedRead db 13,26,18,'Buffered read speed',26,41,': ',0
MesRepHDDSpeedIdx  db 13,26,18,'Hard Drive speed index',26,41,': ',0
NumRepSpeedInMS    times 6 db 0
                   db ' ms',0
MesRepUsesFastTest db 13,26,18,'Tested in FAST mode',0
MesRepUsesFullTest db 13,26,18,'Tested in FULL mode',0

CDParamForRep      db 13,'CD drive '
CDDiskNumberForRep db '0',26,18,': ',0
MesCDNotTested     db '<Not Tested>',0
MesCDDiskSize      db 'Disk size - ',0
MesRepCDsectors    db 'S, ',0
MesRepMinus        db ' - ',0
MesRepCDReadSpeed  db 13,26,18,'Average read speed',26,41,': ',0
MesRepCDMaxRead    db 13,26,18,'Maximal read speed',26,41,': ',0
MesRepCD13Seek     db 13,26,18,'1/3 seek time',26,41,': ',0
MesRepCDFullSeek   db 13,26,18,'Full seek time',26,41,': ',0
RepNumXspeed       times 3 db 48
                   db '.'
                   times 2 db 48
                   db ' X',0
MesRepCDAccessTime db 13,26,18,'Average access time',26,41,': ',0
MesRepCDUnstabZone db 13,26,18,'Unstable read zone',26,41,': ',0
MesRepCDErrorZone  db 13,26,18,'Fatal errors zone',26,41,': ',0
MesRepCDSpeedIdx   db 13,26,18,'CD drive speed index',26,41,': ',0

MesATAATAPI        db 13,13,26,16,'ATA/ATAPI Device Information',0
MesRepIDE0Master   db 13,13,'IDE'
NumIDEForRep       times 1 db '0'
                   db 196,194,196,'Master',196,0
MesRepIDE0Slave    db 13,26,5,179,13,26,5,192,196,'Slave',196,196,0
MesRepEmpty        db '<Empty>',0
MesATAForRep       db '<ATA',0
MesATAPIForRep     db '<ATAPI',0
MesATAVerForRep    db '-'
NumATAVerForRep    times 1 db 0
                   db 0
MesRepNameTire     db '>',196,32,0
MesHDDGeometry     db 'Cylinders: ',0
NumRepCylinders    times 5 db 0
                   db ', Heads: ',0
NumRepHeads        times 5 db 0
                   db ', Sectors: ',0
NumRepSectors      times 5 db 0
                   db ' (',0
NumRepSizeGB       times 7 db 0
                   db ' GB)',0
NumRepSizeMB       times 4 db 0
                   db ' MB)',0
MesMaxTransferSpeed db 'Maximum Transfer Speed',26,41,': ',0
MesSelectedSpeed   db 'Selected Transfer Speed',26,41,': ',0
MesMaxWriteSpeed   db 'Maximum Write Speed',26,41,': ',0
MesSelectedWriteSpeed db 'Selected Write Speed',26,41,': ',0
MesMaxTransfer     db 'Maximum Transfer Mode',26,41,': ',0
MesSelectedTransfer db 'Selected DMA Transfer Mode',26,41,': ',0

MesATASerialNum    db 'Serial Number',26,41,': ',0
MesATAFirmwareRev  db 'Firmware Revision',26,41,': ',0
MesHDDCacheSize    db 'Cache Buffer Size',26,41,': ',0
MesSpindleSpeed    db 'Spindle Speed',26,41,': ',0
MesRepXSpeed       db ' (',0
NumRepXSpeed       times 3 db 0
                   db 'X)',0

MesRepPIOmode      db 'PIO '
NumRepPIOmode      times 1 db 0
                   db 0
MesRepUDMAmode     db ', UDMA '
NumRepUDMAmode     times 1 db 0
                   db 0
MesRepDMAmode      db ', DMA '
NumRepDMAmode      times 1 db 0
                   db 0
MesRepUltraDMA     db ' (UltraDMA/',0
MesRepUDMA33       db '33)',0
MesRepUDMA44       db '44)',0
MesRepUDMA66       db '66)',0
MesRepUDMA100      db ' (ATA-100)',0
MesRepUDMA133      db ' (ATA-133)',0

MesRepPos          db 13,26,5
NumRepPos          db 179,26,11,0

MesRepOSversion    db 13,'OS version',26,18,': ',0
NumRepOSver1       dw 0
NumRepOSver2       dw 0
NumRepOSver3       dw 0
MesWin2000Build    db ' Build ',0
NumWin2000Build    times 5 db 0
                   db 0
MesRepBIOS         db 13,'BIOS vendor',26,18,': ',0
MesRepComputerName db 13,13,'Computer name',26,18,': ',0
MesRepUserName     db 13,'Current user name',26,18,': ',0

MesRepStrMemBench  db 13,26,16,179,'     Read     ',179,'     Write    ',179,'     Move     ',179,'    Average   ',179,0
MesRepMMXMemBench  db 13,26,16,179,'   MMX Read   ',179,'   MMX Write  ',179,'   MMX Move   ',179,'    Average   ',179,0
MesRepStr1         db 13,13,26,16,'Cache/Memory Benchmark',0
MesRepMMXStr1      db 13,13,26,16,'MMX(tm) Cache/Memory Benchmark',0
MesRepStr1a        db 13,26,16,218
                   times 14 db 196
                   db 194
                   times 14 db 196
                   db 194
                   times 14 db 196
                   db 194
                   times 14 db 196
                   db 191,0
MesRepStr2         db 13,218
                   times 15 db 196
                   db 197
                   times 14 db 196
                   db 197
                   times 14 db 196
                   db 197
                   times 14 db 196
                   db 197
                   times 14 db 196
                   db 180,0
MesRepStr3         db 13,192
                   times 15 db 196
                   db 193
                   times 14 db 196
                   db 193
                   times 14 db 196
                   db 193
                   times 14 db 196
                   db 193
                   times 14 db 196
                   db 217,0
MesRepCacheLevel   db 13,179,' Cache Level '
NumberRepCacheBench times 1 db 0
                   db ' ',179,' ',0
MesRepMemBench     db 13,179,' Memory        ',179,' ',0
NumRepReadMemBench times 8 db 0
                   db ' MB/s',179,' '
NumRepWriteMemBench times 8 db 0
                   db ' MB/s',179,' '
NumRepReplMemBench times 8 db 0
                   db ' MB/s',179,' '
NumRepAverageMemBench times 8 db 0
                   db ' MB/s',179,' ',0

MesMemModulesForRep db 13,13,26,16,'Memory Modules Information',0
MesFoundForRep     db 13,13,26,11,'SMBus/i2c Host Controller',26,41,': ',0
MesPIIX4           db 'Intel PIIX4',0
Mes82440MXSMBus    db 'Intel 82440MX',0
MesICH             db 'Intel ICH',0
MesICH0            db 'Intel ICH0',0
MesICH2            db 'Intel ICH2',0
MesICH2M           db 'Intel ICH2-M',0
MesICH3E           db 'Intel ICH3',0
MesICH3            db 'Intel ICH3',0
MesICH4            db 'Intel ICH4',0
MesICH5            db 'Intel ICH5',0
MesVIA596          db 'VIA 596A/B',0
MesVIA686A         db 'VIA 686A/B',0
MesAMD755          db 'AMD-755',0
MesAMD756          db 'AMD-756',0
MesAMD766          db 'AMD-766',0
MesAMD768          db 'AMD-768',0
MesALIM7101        db 'ALI M7101',0
MesVIA686          db 'VIA 686',0
MesVIAVT8235       db 'VIA VT8235',0
MesVIAVT8231       db 'VIA VT8231',0
MesVIAVT8233       db 'VIA VT8233',0
MesVIAVT8233C      db 'VIA VT8233C',0
MesVIAVT8233D      db 'VIA VT8233',0
MesVIAVT8233A      db 'VIA VT8235',0
MesVIAVT8237       db 'VIA VT8237',0
MesRelOSB4         db 'Reliance OSB4',0
MesRel0227         db 'Reliance 0227',0
MesSiS5595B        db 'SiS 5595B',0
MesSiSSMBus        db 'SiS SMBus Host',0
MesnForceSMBus     db 'nForce',0
MesnForceMCPTSMBus db 'nForce MCP-T',0
MesnForceMCP3SMBus db 'nForce MCP3',0
MesSMBA            db ', I/O: ',0
NumSMBA            times 4 db 0
                   db 'h',0
MesNotDetect       db 'Not Detected',0

MesRepSlotNumber   db 13,13,'<Slot '
NumRepSlotNumber   db 0,'>',0
MesRepSPDError     db 'SPD-EEPROM Checksum',26,41,': ',0
MesRepOK           db 'OK',0
MesRepError        db 'Error',0
MesRepMemModuleSize db 13,26,11,'Memory Module Size',26,41,': ',0
MesRepMemModuleType db 13,26,11,'Memory Type',26,41,':',0
MesRepTechnology   db 13,26,11,'Technology',26,41,': ',0
NumRepNumberChips  times 3 db 0
                   db 'x[',0
NumRepSDRAMBanks   times 3 db 0
                   db 'Mx',0
NumRepSDRAMWidth   times 3 db 0
                   db '], ',0
NumRepChipMbit     times 4 db 0
                   db ' Mbit',0
MesRepSDRAMAccesTime db 13,26,11,'SDRAM Access time       (tAC) : ',0
MesRepCycleTime    db 13,26,11,'SDRAM Cycle time       (tCYC) : ',0
MesRepSupportedCAS db 13,26,11,'Supported CAS# Latency',26,41,': ',0
MesRepMinRowPreTime db 13,26,11,'Min. Row Precharge Time (tRP) : ',0
MesRepMinRAStoCAS  db 13,26,11,'Min. RAS to CAS Delay  (tRCD) : ',0
MesRepMinRASPules  db 13,26,11,'Min. RAS Pulse Width   (tRAS) : ',0
NumMemMHz          times 5 db 0
                   db ' MHz)',0
MesRepMinPrToRASTime db 13,26,11,'Min. Precharge to RAS (tRP-R) : ',0
MesRepFmax         db 13,26,11,'Max. Frequency         (Fmax) : ',0
MesRepFmin         db 13,26,11,'Min. Frequency         (Fmin) : ',0
NumRepFMinMax      times 4 db 0
                   db ' MHz',0

MesRepManufacturer db 13,26,11,'Manufacturer',26,41,': ',0
MesRepSerialNumber db 13,26,11,'Serial Number',26,41,': ',0
MesRepManufPartN   db 13,26,11,'Manufacturer',0x27,'s Part Number',26,41,': ',0
MesNotPresent      db 'Not Present',0
MesModuleLabel     db 13,26,11,'Label',26,41,': ',0

MesPciInstalledForRep db 13,13,26,16,'PCI/AGP Device Information ',0
MesRepPCIInfo      db 13,'['
NumRepPCIBus       times 2 db 0
                   db '-'
NumNumRepPCIDev    times 2 db 0
                   db '-'
NumNumRepPCIFun    times 1 db 0
                   db ']',0
MesReportPCIVEN    db 'VEN_'
NumReportPCIVEN    times 4 db 0
                   db ', DEV_'
NumReportPCIDEV    times 4 db 0
                   db ', REV_'
NumReportPCIREV    times 2 db 0
SkipSubsys         db ', SUBSYS_'
NumRepPCISUBSYSDEV times 4 db 0
NumRepPCISUBSYSVEN times 4 db 0
                   db 0
MesRepPrn13        db 13,32,32,32,32,192,196,196,196,196,196,32,0
MesRepPrnForHDDMod db 13,26,11,192,196,196,196,196,196,32,0
MesTab2611         db 13,26,11,0
MesUnknownPCIVen   db 'Unknown Vendor',0
MesUnknownPCIDev   db 'Unknown Device',0
MesRepMemoryBase   db 13,26,11,'Memory Base Address ',0
MesRepMemoryBaseRange db 13,26,11,'Memory Base Range ',0
MesRepIOBase       db 13,26,11,'I/O Base Address ',0
MesRepIOBaseRange  db 13,26,11,'I/O Base Range ',0

MesRepClassCode    db 13,26,11,'Class Code : '
NumRepClassCode    times 6 db 0
                   db ' - ',0

NumRepAdrNumber    times 1 db 0
                   db 26,41,': ',0
MesRepRengeLegth   db ' (',0
MesRepRangeInByte  times 5 db 0
                   db ')',0
MesRepRangeInKB    times 5 db 0
                   db 'KB)',0
MesRepRangeInMB    times 5 db 0
                   db 'MB)',0

NumMemoryBaseH     times 4 db 0
NumMemoryBaseL     times 4 db 0
                   db 0

MerRepISAPNP       db 13,13,26,16,'ISA PnP Device Information',13,13
                   db 26,3,'Card  Vendor ID  Serial No  ANSI ID String',13,0
MesISAPnPCardForRep db 13,26,6
NumISAPnPCardForRep db 48,26,11,0
VendorIDISAPnPForRep times 7 db 0
                   db '   '
SerialNoIDISAPnPForRep times 8 db 0
                   db '  ',0

MesRepExtra        db 13,13,26,16,'Additional Tests',13,0
MesEndOfReport     db 13,13,'End of report.',13,0

MesMax36Chars      db 22,3,31,'Max. Length: 36 chars',0
MesMax8Chars       db 22,3,31,'Max. Length: 8 chars',0
                                        ;MesComments        DB 22,3,32,18,'Comments: '
CommentsEndKey     db 0                    ; Enter or Esc
NumCommentsBufPrn  db 18
NumCommentsBuf     db '_'
                   times 38 db 0
MesComments        db 22,3,32,18,'Comments: ',0
MesRepComments     db 13,13,'Comments to report: ',0

MesFileName        db 22,3,32,18,'File Name: ',0
NumComments        times 36 db 0
                   db 0
NumFileName        times 8 db 0
CommentsCursorPos  dw 0
NumMaxChars        db 32

SEGMENT Cseg public class=CODE align=256

          global ErrorDiv

          extern MemSpeedBlockRepl,MemSpeedBlockForZamerRepl
          extern MemSpeedBlockLodsd,MemSpeedBlockForZamerLodsd
          extern MemSpeedBlockStosd,MemSpeedBlockForZamerStosd
          extern MemSpeedBlockLodsq,MemSpeedBlockForZamerLodsq
          extern MemSpeedBlockLodsqPrg,MemSpeedBlockLodsdPrg
          extern MemSpeedBlockStosq,MemSpeedBlockForZamerStosq
          extern MemSpeedBlockStosqPrg,MemSpeedBlockMovsq
          extern MemSpeedBlockForZamerMovsq,MemSpeedBlockMovsqPrg
          extern MemSpeedBlockMovsdPrg,MemSpeedBlockStosdPrg
          extern GetIntelCacheSize,ClearHMSblock;,MemIDX:proc
          extern GetMemPeakBandwidth32,GetMemPeakBandwidth64,GetMemPeakBandwidth128
          extern HkalaMashMSB
          extern Ypos6x8,YPix,XtBarStr
          extern font6x8
          extern Xpos6x8Space,BoxCap,BoxSlot,BoxPtr,BoxEndp,MsgRows
          extern LongTimerL,StopMotor,ColorFrame
          extern BinToAscHex,NZInMes,keywaiting,GetCh
          extern ColorVerLine,ColorLine,ColorHorLine
          extern ColorStr6x8,CursorPos,Rectangle
          extern BinToAscDec,BinToAscDecH,BinToAscDec2
          extern StartNewTimer,StopNewTimer,Encoding
          extern SetNewInterrupt,RestoreInterrupt
          extern SetTimerInterrupt,RestoreTimerInterrupt
          extern Rnd,SetRnd,CreatePCXfile
          extern InitXMSAccess,WriteFile,GetStringLength
          extern ClearWindowMesages3,ClearWindowMesages2,ClearWindowMesages
          extern FaindPCIDevice,ReadCfgByte,WriteCfgByte
          extern ReadCfgWord,WriteCfgWord
          extern ClearRightScreen,ClearDownScreen
          extern SkaleHDD,Skale,PrintSravnenieCPU,PrintSravnenieHDD,PrintSravnenieCD
          extern DetectRiseCodeName,DetectIDTCodeName
          extern DetectCyrixCodeName,DetectIntelCodeName,DetectAMDCodeName
          extern GetIntelClockRatio,GetK6ClockRatio
          extern GetK7ClockRatio,GetCyrixIIIClockRatio,GetSamuelClockRatio
          extern PutWordToReportBuf,PrnRepLine,PutByteToReportBuf,PutToReportBuf,PutDOSStr
          extern GetALISPDByte,GetAMD756SPDByte,GetIntelSPDByte,GetnForceMCPTByte
          extern Setka,EnDisSPDAccessOnCUSL2,EnDisSPDAccessOnCUR
          extern EnDisSPDAccessOnP4B,EnDisSPDAccessOnA7A
          extern UnpackPCIString,GetSiSSPDByte,GetSiSSPDByte2,NonZeroPrn
          extern CorrectSPDSpeedToStd,CorrectDDRSPDSpeedToStd
          extern CheckMSCDEX,GetCorrectFrec,CorrectDMIFSB,LaterP6
          extern Wait3SecKeyWaiting
          extern CorrectDMIMainBoardName,GetBlockSizeForTesting
          extern MesagesFrame,GetATABlockSize,SetATABlockSize
          extern AtaAtapiGetParam,GetRPM,GetIDString
          extern WaitingBusyAndDRQClear,WaitingBusy
          extern WaitBusyAndDataRequest,WaitDRQClear,GetHDDSizeInGB
          extern CalcResMem,WaitingAndGetCh,DetectGA5AA
          extern ReadPCIConfig,ReadPCIConfigDword,WritePCIConfigDword
          extern ISAPnPDelay,ISAPnPCheckSum,InBitMap,ISAPnPKey
          extern GetTransmetaCPUName,GetAMDCPUName

          align 2
SegMyProg          dw 0
          global AdrHMS,MemSizePriznak
AdrHMS             dd 110000h
MemSizePriznak     db 0

..start:
Start:
          mov     [cs:SegMyProg],es
          mov     ax,Dseg               ;Установка адреса сегмента данных
          mov     es,ax
          push    ax
          mov     cx,40
          mov     si,80h
          mov     di,DOSCommandStr
          cld
          rep movsw
          pop     ds

          mov     ah,30h                ; Получить версию DOS
          int     21h
          cmp     al,5
          jb      short VerExit
          mov     ax,1A00h
          int     10h
          mov     dx,MyMes
          call    PutCSMesage
          cmp     al,1Ah
          jz      short VGAPresent

          mov     dx,NoVGA
PrintAndExit:
          push    dx
          mov     dx,MesError
          call    PutDOSStr
          pop     dx
ErrComLine:
          call    PutDOSStr
VerExit:
          mov     ax,4C00h
          int     21h
VGAPresent:

          push    es
          mov     es,[cs:SegMyProg]
          mov     bx,EndPrgSeg          ; the program, and what is laid out behind it below: 2, 2 and
          mov     ax,es                 ; 32 KB, then the work buffer, which some tests fill with 64 KB.
          sub     bx,ax                 ; Too little here, and DOS's memory chain is overwritten
          add     bx,128+128+2048+4096+16
          mov     ah,4Ah
          int     21h
          pop     es
          mov     dx,NoMem
          jc      short PrintAndExit

          mov     ax,EndPrgSeg
          mov     [SPDDataSeg],ax       ;Сегмент для SPD данных
          add     ax,128                ;128*16=2048 - для SPD данных
          mov     [PCIDevRepSeg],ax
          add     ax,128                ;2KB для с PCI устройств
          mov     [ReportDataSeg],ax    ;Сегмент для для файла отчета
          add     ax,2048               ;2048*16=32KB - для файла отчета
          mov     [EndProgram],ax       ;Сегмент для работы
          mov     [TransferBufferH],ax

          call    DetectCPUclass
          mov     [processor],al
          mov     dx,Mes286Proc
          cmp     al,2
          jz      short PrintAndExit
No286Processor:

          call    XtDebugOpt
          POST    01h
          call    StopMotor

          POST    02h
          call    CPUIDmethod
          POST    03h
          call    GetMemorySize

          smsw    ax
          test    al,1
          mov     dx,NoReal
          je      short RealModeDetected
          mov     byte [ErrConfig],1
          call    PutDOSStr

          push    es
          mov     ax,1687h
          int     2Fh
          pop     es
          or      ax,ax
          mov     dx,EMMPresent
          pushf
          push    es
          push    dx
          mov     ax,0D201h
          mov     bx,0x5145
          mov     cx,0x4d4d
          mov     dx,0x3432
          int     2Fh
          pop     dx
          pop     es
          cmp     bx,0x4f4b
          jnz     short TestMultiTask
          mov     dx,QEMMPresent
TestMultiTask:
          popf
          jne     short NoMultitask

          mov     byte [MultiTask],1
          mov     ax,1600h
          int     2Fh
          or      al,al
          jz      short NoWindows
          mov     byte [WinPres],1
          mov     dx,WindowsPresent
          jmp     short NoMultitask
NoWindows:
          mov     ax,3306h
          int     21h
          cmp     bx,3205h
          jne     short NotWinNT
          mov     byte [WinNTPres],1
          mov     dword [ForWinNT],0x242e544e
          mov     dx,WindowsPresent
          jmp     short NoMultitask
NotWinNT:
          mov     dx,MultitaskPresent
NoMultitask:
          jmp     short PrnMultitaskMsg
RealModeDetected:

          mov     ax,[MemorySize]
          mov     bl,1

          cmp     ax,9
          jae     short GoToInitXMSAccess
          dec     bl
          cmp     ax,5
          mov     dx,NoXMS
          jb      short CannotFoundFreeXMSMem
GoToInitXMSAccess:
          mov     [cs:MemSizePriznak],bl

          POST    04h
          call    InitXMSAccess
          mov     dx,MesA20
          jc      short NoGateA20enabl
          jmp     short AdvancedMemAccessOK
CannotFoundFreeXMSMem:
NoGateA20enabl:
          mov     byte [ErrConfig],1
PrnMultitaskMsg:
          call    PutDOSStr

AdvancedMemAccessOK:
ConfigError1:
          POST    05h

          call    CheckMSCDEX
          jnz     short MSCDEXnotFound
          mov     ax,1500h
          xor     bx,bx
          int     2Fh
          mov     [TotalCD],bl
MSCDEXnotFound:

          mov     ax,4A10h
          xor     bx,bx
          mov     cx,0EBABh
          int     2Fh                   ; Проверить наличие SMARTDRV
          cmp     ax,0BABEh
          jnz     short SMARTDRVNotFound
          mov     byte [DetSMARTdrv],1
          mov     dx,MesSmartdrv
          call    PutDOSStr
          mov     byte [ErrConfigNoDisab],1
SMARTDRVNotFound:
          mov     si,DOSCommandStr
          cld
          lodsb
          or      al,al
          jnz     short DOSCommandStrPresent
          jmp     DetectCDROMtestPresent
ErrorInComStr:
GetHelp:
          mov     byte [ErrConfigNoDisab2],1
          call    PutMesHelp
          jmp     VerExit

DOSCommandStrPresent:
          xor     ch,ch
          mov     cl,al
          cmp     cl,79
          jbe     short ComLineIsSmoll
          mov     cl,79
ComLineIsSmoll:
          push    cx
          push    si
NextCheckSimvolComLine:
          cmp     byte [si],32
          jb      short CorrectComLine
          cmp     byte [si],123
          jb      short SkipCorrect
CorrectComLine:
          mov     byte [si],32
SkipCorrect:
          inc     si
          loop    NextCheckSimvolComLine
          mov     byte [si],13

          pop     si
          pop     cx
          mov     byte [BufNoErr],1

                                        ;********* Обработка командной строки
NextDOSSimvol:
          lodsb
          cmp     al,13
          jz      EndPoiskNextDOSSimvol
          cmp     al,0x20
          jbe     short DetectProb
          cmp     al,0x2f
          jz      short DetectProb
          cmp     al,0x3f
          jz      short GetHelp
          or      al,32
          cmp     al,0x73
          jz      DetectDisableMem
          cmp     al,0x63
          jz      short DetectCDtest
          cmp     al,0x70
          jz      DetectPcxCreate
          cmp     al,0x72
          jz      DetectRepCreate
          cmp     al,0x74
          jz      DetectMethod
          cmp     al,0x62
          jz      DetectSysBIOSCreate
          cmp     al,0x68
          jz      DetectHDDTest
          cmp     al,0x6c
          jz      DetectLoopMemTest
          cmp     al,0x64
          jz      DetectDisableI13E
          cmp     al,0x65
          jz      DetectEnableI13E
          cmp     al,0x77
          jz      DetectEnableWriteTestHDD
          cmp     al,'n'
          jz      XtDetectNC
          mov     byte [BufNoErr],0
          jmp     EndPoiskNextDOSSimvol
DetectProb:
          loop    NextDOSSimvol
          jmp     EndPoiskNextDOSSimvol
DetectCDtest:
          mov     byte [BufNoErr],0
          lodsb
          dec     cx
          or      al,32
          cmp     al,0x64
          jz      short DetectCdtestSkipDetectClkCmos
          cmp     al,0x6c
          jnz     EndPoiskNextDOSSimvol
          lodsd
          or      eax,20202020h
          cmp     eax,0x736f6d63
          jnz     EndPoiskNextDOSSimvol
          mov     byte [ClearCMOS],1
          inc     byte [BufNoErr]
          jmp     EndPoiskNextDOSSimvol

DetectCdtestSkipDetectClkCmos:
          cmp     byte [HddTest],0
          jnz     EndPoiskNextDOSSimvol
          inc     byte [BufNoErr]
          inc     byte [CDROMTest]
          inc     byte [SkipDriveSelect]
HDD_CDROMDetectDrive:
          lodsb
          dec     cx
          cmp     al,0x30
          jb      short ErrDetectCDROM
          cmp     al,0x37
          ja      short ErrDetectCDROM
          sub     al,48
          mov     [DefaultDrive],al
          jmp     NextDOSSimvol
ErrDetectCDROM:
          dec     si
          inc     cx
          jmp     NextDOSSimvol
DetectPcxCreate:
          mov     byte [BufNoErr],0
          dec     si
          lodsd
          sub     cx,3
          or      eax,20202020h
          cmp     eax,0x3a786370
          jnz     EndPoiskNextDOSSimvol
          mov     [FileName],si
          mov     byte [CreatePCX],1
          inc     byte [BufNoErr]
SkipFileName:
          lodsb
          cmp     al,0x20
          jz      NextDOSSimvol
          cmp     al,0Dh
          jz      NextDOSSimvol
          jmp     short SkipFileName
DetectRepCreate:
          mov     byte [BufNoErr],0
          mov     byte [CreateQuickREP],1
          cmp     byte [si],0x20
          jz      short GetQuickRep
          cmp     byte [si],0Dh
          jz      short GetQuickRep
          mov     byte [CreateQuickREP],0
          dec     si
          lodsd
          sub     cx,3
          or      eax,20202020h
          cmp     eax,0x3a706572
          jnz     EndPoiskNextDOSSimvol
          mov     [FileNameREP],si
          mov     byte [CreateREP],1
GetQuickRep:
          inc     byte [BufNoErr]
          jmp     short SkipFileName
DetectEnableI13E:
          mov     byte [BufNoErr],0
          lodsd
          or      eax,20000020h
          cmp     eax,0x65333169
          jnz     short NoEnI13Extension
          mov     byte [Int13ExtSetByComLine],1
          inc     byte [BufNoErr]
          jmp     NextDOSSimvol
NoEnI13Extension:
          cmp     eax,0x64646872
          jnz     EndPoiskNextDOSSimvol
          lodsb
          cmp     al,0x20
          jnz     short SkipSpace
          lodsb
SkipSpace:
          cmp     al,0x30
          jb      EndPoiskNextDOSSimvol
          cmp     al,0x37
          ja      EndPoiskNextDOSSimvol
          sub     al,48
          mov     [DefaultDrive],al
          mov     byte [EraseHDD],1
          inc     byte [BufNoErr]
          jmp     EndPoiskNextDOSSimvol

DetectDisableI13E:
          mov     byte [BufNoErr],0
          lodsd
          or      eax,20202020h
          cmp     eax,0x63656469
          jz      short DetectDisableATAExternalContr
          cmp     eax,0x65333169
          jz      short DetectDI13E
          cmp     eax,'ebug'            ; XtDebugOpt has seen it
          jz      short NoComLineEror

          cmp     eax,0x72647073
          jnz     EndPoiskNextDOSSimvol
          mov     byte [DisableSPDread],1
          jmp     short NoComLineEror

DetectDisableATAExternalContr:
          mov     byte [DisATAExtern],1
          jmp     short NoComLineEror
DetectDI13E:
          mov     byte [Int13ExtResetByComLine],1
NoComLineEror:
          inc     byte [BufNoErr]
          jmp     NextDOSSimvol
DetectSysBIOSCreate:
          mov     byte [BufNoErr],0
          dec     si
          lodsd
          sub     cx,3
          or      eax,20202020h
          cmp     eax,0x736f6962
          jnz     EndPoiskNextDOSSimvol
          mov     byte [CreateBIOS],1
          inc     byte [BufNoErr]
          jmp     EndPoiskNextDOSSimvol

DetectMethod:
          mov     byte [BufNoErr],0
          lodsb
          dec     cx
          sub     al,49
          or      al,al
          jz      short MethodDetect
          cmp     al,1
          jz      short MethodDetect

          jmp     EndPoiskNextDOSSimvol
MethodDetect:
          inc     byte [BufNoErr]
          mov     [Method],al
          jmp     NextDOSSimvol
DetectHDDTest:
          mov     byte [BufNoErr],0
          lodsb
          dec     cx
          or      al,32
          cmp     al,0x64
          jnz     EndPoiskNextDOSSimvol
          cmp     byte [CDROMTest],0
          jnz     short EndPoiskNextDOSSimvol
          inc     byte [BufNoErr]
          inc     byte [HddTest]
          inc     byte [SkipDriveSelect]
          jmp     HDD_CDROMDetectDrive
DetectEnableWriteTestHDD:
          mov     byte [BufNoErr],0
          lodsb
          dec     cx
          or      al,32
          cmp     al,0x74
          jnz     short EndPoiskNextDOSSimvol
          cmp     byte [HddTest],1
          jnz     short EndPoiskNextDOSSimvol
          inc     byte [BufNoErr]
          mov     byte [EnableWriteHDDInCL],1
          jmp     NextDOSSimvol

XtDetectNC:                             ; NC: no register checks
          mov     byte [BufNoErr],0
          lodsb
          dec     cx
          or      al,32
          cmp     al,'c'
          jnz     EndPoiskNextDOSSimvol
          inc     byte [BufNoErr]
          mov     byte [XT_noprobe],1
          jmp     NextDOSSimvol
DetectDisableMem:
          mov     byte [BufNoErr],0
          lodsb
          dec     cx
          or      al,32
          cmp     al,0x6d
          jnz     short NoMemDisableDOSSimvol
          inc     byte [BufNoErr]
          inc     byte [DisableMem]
          jmp     NextDOSSimvol

NoMemDisableDOSSimvol:
          cmp     al,0x70
          jnz     short EndPoiskNextDOSSimvol
          inc     byte [BufNoErr]
          inc     byte [DisablePnP]
          jmp     NextDOSSimvol
DetectLoopMemTest:
          inc     byte [BufNoErr]
          mov     byte [PriznMemLoop],1
          jmp     NextDOSSimvol

EndPoiskNextDOSSimvol:
          cmp     byte [BufNoErr],0
          jnz     short NoErrorInComStr
          mov     dx,MesNextStr
          call    PutDOSStr
          mov     dx,MesErrComLine
          jmp     short CDNotFound
NoErrorInComStr:
          cmp     byte [CDROMTest],1
          jz      short PresentCDtestCheck

          cmp     byte [HddTest],0
          jz      short ThisCDpresent
          mov     dl,[DefaultDrive]
          mov     ah,8
          or      dl,80h
          int     13h
          jnc     short ThisCDpresent
          mov     al,[DefaultDrive]
          mov     dx,MesHDDNotPresent
PrnMesCDnotFound:
          add     al,48
          mov     [NumHDDNotPresent],al
CDNotFound:
          push    dx
          mov     dx,MesError
          call    PutDOSStr
          pop     dx
          call    PutDOSStr
          call    PutMesHelp
          jmp     VerExit

PresentCDtestCheck:

          call    CheckMSCDEX
          jz      short MSCDEXInst
          mov     dx,MsdexNotInst
          jmp     PrintAndExit
MSCDEXInst:
          mov     al,[DefaultDrive]
          cmp     al,[TotalCD]
          jb      short ThisCDpresent
          mov     dx,MesHDDNotPresent+2
          mov     word [MesHDDNotPresent+2],0x4443
          jmp     PrnMesCDnotFound
ThisCDpresent:
          cmp     byte [ClearCMOS],1
          jnz     short NotClearCMOS
          mov     cx,7Fh
NextPutToClearCmos:

          mov     al,cl
          out     70h,al
          out     0EDh,al
          mov     al,0FFh
          out     71h,al
          loop    NextPutToClearCmos
          mov     dx,MesClearCMOS
          call    PutDOSStr
          jmp     VerExit

NotClearCMOS:
          cmp     byte [CreateBIOS],1
          jnz     short NotCreateSysBIOSdump
          mov     dx,SysBiosFileName
          mov     ax,3C00h              ; Попробовать создать sysbios.rom
          xor     cx,cx
          int     21h
          jnc     short CreateFileForBIOSdumpOK
          mov     dx,MesErrorCreate
          jmp     PrintAndExit
CreateFileForBIOSdumpOK:
          push    ax
          push    ds
          push    es
          mov     ax,[EndProgram]
          mov     es,ax
          push    0F000h
          pop     ds
          mov     cx,0FFFFh
          sub     si,si
NextPutBiosDump:
          mov     al,[si]
          mov     [es:si],al
          inc     si
          loop    NextPutBiosDump
          pop     es
          pop     ds
          pop     bx

          push    ds
          mov     ax,[EndProgram]
          mov     ds,ax
          mov     ah,40h
          mov     cx,0FFFFh
          sub     dx,dx
          int     21h
          pop     ds
          jnc     short WriteFileForBIOSdumpOK
          mov     dx,MesErrorCreate
          jmp     PrintAndExit
WriteFileForBIOSdumpOK:
          mov     dx,MesCreateSysBIOSOK
          call    PutDOSStr
          jmp     VerExit

NotCreateSysBIOSdump:
          cmp     byte [EraseHDD],1
          jnz     short NoEraseHDD
          mov     dl,[DefaultDrive]
          add     dl,48
          mov     [ErasedDrive],dl
          mov     [ErasedDrive1],dl
          mov     [ErasedDrive2],dl
          mov     dx,MesWarningEraseHDD
          call    PutDOSStr
          call    GetCh
          or      al,20h
          cmp     al,0x79
          jnz     short EraseHddSkipped
          mov     cx,1
          mov     dh,0
          mov     dl,[DefaultDrive]
          or      dl,80h
          mov     ax,0380h              ;Write 128 sectors
          push    es
          push    ax
          mov     ax,[EndProgram]
          mov     es,ax
          push    cx
          push    ax
          sub     al,al
          mov     cx,0FFFFh
          sub     di,di
          cld
          rep stosb
          pop     ax
          pop     cx
          xor     bx,bx
          pop     ax
          int     13h
          pop     es

          mov     dx,MesErasePassed
          jnc     short EraseHDDPassed
EraseHddSkipped:
          mov     dx,MesEraseFailed
EraseHDDPassed:
          call    PutDOSStr
          jmp     VerExit

NoEraseHDD:

          cmp     byte [EnableWriteHDDInCL],1
          jnz     short WriteNotEnableFromComLine
          mov     dl,[DefaultDrive]
          add     dl,48
          mov     [ErasedDrive],dl
          mov     dx,MesWarningEraseHDD
          call    PutDOSStr
          call    GetCh
          or      al,20h
          cmp     al,0x79
          mov     byte [EnableWriteHDD],1
          jz      short WriteEnablingConfirm
          mov     byte [EnableWriteHDD],0
          jmp     VerExit
WriteEnablingConfirm:
          mov     dx,MesWarningEraseC
          cmp     byte [DefaultDrive],0
          jnz     short WriteNotDiskC
          call    PutDOSStr
          call    GetCh
          or      al,20h
          cmp     al,0x6e
          jz      short WriteDiskCConfirm
          mov     byte [EnableWriteHDD],0
          jmp     VerExit

WriteDiskCConfirm:
WriteNotDiskC:
WriteNotEnableFromComLine:

          cmp     byte [CreatePCX],1    ; Надо создавать PCX файл ?
          jnz     short DetectCreateRepFile
          mov     si,[FileName]
NextSimvol:
          lodsb
          cmp     al,0Dh
          jz      short EndNextSimvolFile
          cmp     al,0x20
          jz      short EndNextSimvolFile
          cmp     al,0x2e
          jz      short EndNextSimvolFile
          jmp     short NextSimvol
EndNextSimvolFile:
          dec     si
          mov     di,si
          mov     eax,0x7863702e
          stosd
          xor     al,al
          stosb
          mov     dx,[FileName]
          mov     ax,3C00h              ; Попробовать создать PCX файл
          xor     cx,cx
          int     21h
          mov     [FileHandle],ax
          jnc     short DetectCreateRepFile
          mov     dx,MesErrorCreate
          jmp     PrintAndExit

DetectCreateRepFile:
          cmp     byte [CreateREP],1
          jnz     short DetectCDROMtestPresent
          mov     si,[FileNameREP]
NextSimvolForRep:
          lodsb
          cmp     al,0Dh
          jz      short EndNextSimvolFileForRep
          cmp     al,0x20
          jz      short EndNextSimvolFileForRep
          cmp     al,0x2e
          jz      short EndNextSimvolFileForRep
          jmp     short NextSimvolForRep
EndNextSimvolFileForRep:
          dec     si
          mov     di,si
          mov     eax,0x7478742e
          stosd
          xor     al,al
          stosb
          mov     dx,[FileNameREP]
          mov     ax,3C00h              ; Попробовать создать report файл
          xor     cx,cx
          int     21h
          mov     [FileHandleREP],ax
          jnc     short DetectCDROMtestPresent
          mov     dx,MesErrorCreateREP
          jmp     PrintAndExit

DetectCDROMtestPresent:
          cmp     byte [ErrConfigNoDisab],1
          jz      short ConfigError
          cmp     byte [ErrConfig],1
          jz      short ConfigError
          cmp     byte [ErrConfigNoDisab2],1
          jz      short ConfigError10
          jmp     short NoConfigError
ConfigError:
          mov     dx,MesErrConfig
          call    PutDOSStr
ConfigError10:
          mov     dx,MesPressAnyKeyEng
          call    PutDOSStr
          mov     byte [PressAnyKeyEngNeeded],1
NoConfigError:

          call    SetNewInterrupt

          cmp     byte [WinNTPres],1
          jz      short CanNotDetectPCIBusFromWinNT
          POST    06h
          call    DetectPCIBus
          cmp     byte [PCIBusIsPresent],0
          jz      short PciBiosNotInstalledForIDEDriveName

          mov     byte [PCICounter],1
          POST    07h
          call    GetPCIInfo

          cmp     byte [DisATAExtern],1
          jz      short PciBiosNotInstalledForIDEDriveName

          POST    08h
          call    GetIDEBaseIOPort

PciBiosNotInstalledForIDEDriveName:
CanNotDetectPCIBusFromWinNT:

          POST    09h
          call    GetNumFromWin32

          cmp     byte [WinNTPres],0
          jz      short WinNTnotDetectForMemSize
          mov     eax,[dwTotalPhys]
          or      eax,eax
          jz      short WinNTnotDetectForMemSize
          shr     eax,20
          inc     ax
          mov     [MemorySize],ax
          dec     ax
          movzx   eax,ax
          shl     eax,18

          mov     [XMSmemLength],eax
WinNTnotDetectForMemSize:

          mov     ah,0Fh
          int     10h
          mov     [video],al            ;Запомнить текущий видео режим

          POST    0Ah
          call    VideoSpeedTest
          mov     ax,14                 ; writes in modes 13h, X and 101h
          call    XtRun

          sub     ax,ax
          mov     al,[video]
          int     10h
          mov     ax,0012h              ;640*480*16
          int     10h

          xor     ax,ax                 ;Рамка на полный экран
          mov     bx,ax
          mov     cx,639
          mov     dx,479
          mov     bp,3+8
          call    ColorFrame

          mov     si,MesVer
          call    ColorStr6x8
          mov     si,MesInit
          call    ColorStr6x8

          POST    10h
          mov     si,MesDetCpuSpeed
          call    ColorStr6x8

          xor     ebx,ebx
          mov     cx,10
NewCallCPUSpeed:
          call    CpuSpeed
          add     ebx,eax
          loop    NewCallCPUSpeed
          mov     [Mhz],ebx

          call    MemTimingTest

          smsw    ax
          shr     al,1
          jc      short V86ModePresents
          cmp     byte [FeatureFlagTSC],1
          jnz     TSCNotSuported
          jmp     short GetCPUClockViaTSCorMSR

V86ModePresents:
          cmp     byte [WinPres],1
          jz      ConfigErrorWinPresent
          cmp     byte [WinNTPres],1
          jz      ConfigErrorWinPresent
          cmp     byte [FeatureFlagTSC],1
          jnz     TSCNotSuported
          cmp     byte [FeatureFlagMSR],1
          jnz     TSCNotSuported
          mov     byte [DetectViaMSR],1
GetCPUClockViaTSCorMSR:

          POST    12h
          mov     si,MesDetCPUTSCSpeed
          call    ColorStr6x8

          sub     al,al
          mov     [cs:LongTimerL],al
          align 2
LongTimerNoChenge:
          cmp     al,[cs:LongTimerL]
          jz      short LongTimerNoChenge

          call    GetTSCdata
          push    eax

          mov     al,5
          align 2
LongTimerNoChenge1:
          cmp     al,[cs:LongTimerL]
          jnz     short LongTimerNoChenge1

          call    GetTSCdata

          pop     ebx
          sub     eax,ebx
          xor     edx,edx
          mov     ebx,2197
          div     ebx

          mov     [MHzTSCFull],eax
          sub     edx,edx
          mov     ebx,100
          div     ebx
          cmp     dx,50
          jb      short NoBig50
          inc     ax
NoBig50:
          mov     [MhzTSC],ax

          cmp     byte [FeatureFlagMSR],1
          jnz     RDMSRNotSupported
          cmp     byte [FeatureFlagTSC],1
          jnz     TSCNotSuported
          mov     si,MesDetMSR
          call    ColorStr6x8
          cmp     byte [IntelProcessor],1
          jnz     NotIntelProcesorForRDMSR
          cmp     byte [CPUfamily],6
          jnz     short NotIntelP6ProcesorForRDMSR
          call    LaterP6
          jnc     short XtOldP6
          call    GetMicrocodeRev
          jmp     NotIntelProcesorForRDMSR
XtOldP6:
          cmp     byte [CPUmodel],3
          jb      short NotIntelP6ProcesorForRDMSR
          jz      short CanNotDetectPlatformID
          cmp     byte [CPUmodel],0Bh
          ja      short NotIntelP6ProcesorForRDMSR
          POST    13h,017h
          mov     ecx,17h
                   db 0Fh,32h           ;rdmsr
          or      edx,80000000h
          mov     [MSR00000017edx],edx
CanNotDetectPlatformID:
          POST    13h,02Ah
          mov     ecx,2Ah
                   db 0Fh,32h           ;rdmsr
          or      eax,80000000h
          mov     [MSR0000002A],eax
          call    GetIntelClockRatio
          POST    13h,01Eh
          mov     ecx,11Eh
                   db 0Fh,32h           ;rdmsr
          or      eax,80000000h
          mov     [MSR0000011E],eax
          call    GetMicrocodeRev
          jmp     short NotIntelProcesorForRDMSR
NotIntelP6ProcesorForRDMSR:
          cmp     byte [CPUfamily],0Fh
          jnz     short NotIntelP4ProcesorForRDMSR
          cmp     byte [IntelExtendedFamily],0
          jnz     short NotIntelP4ProcesorForRDMSR
          cmp     byte [CPUmodel],2
          ja      short NotIntelP4ProcesorForRDMSR

          POST    13h,02Ah
          mov     ecx,2Ah
                   db 0Fh,32h           ;rdmsr
          or      eax,80000000h
          mov     [MSR0000002A],eax
          POST    13h,02Ch
          mov     ecx,2Ch
                   db 0Fh,32h           ;rdmsr
          or      eax,80000000h
          mov     [MSR0000002C],eax

          mov     eax,[MSR0000002A]
          cmp     byte [CPUmodel],2
          jnz     NoNortwoodCPU
          mov     eax,[MSR0000002C]
NoNortwoodCPU:
          call    GetIntelClockRatio

          call    GetMicrocodeRev
          POST    13h,017h
          mov     ecx,17h
                   db 0Fh,32h           ;rdmsr
          or      edx,80000000h
          mov     [MSR00000017edx],edx
          jmp     short NotIntelProcesorForRDMSR
NotIntelP4ProcesorForRDMSR:

NotIntelProcesorForRDMSR:
          cmp     byte [AMDProcessor],1
          jnz     short NotAMDProcesorForRDMSR
          cmp     byte [CPUfamily],5
          jnz     short GoToDetectAMDAthlonMSRs
          cmp     byte [CPUmodel],8
          jz      short GoToGetAMDMSRsModel8
          jb      RDMSRNotSupported
          jmp     short GoToGetAMDMSRs
GoToGetAMDMSRsModel8:
          cmp     byte [CPUstepping],8
          jb      RDMSRNotSupported
GoToGetAMDMSRs:
          POST    13h,082h
          mov     ecx,0C0000082h
                   db 0Fh,32h           ;rdmsr
          or      eax,80000000h
          mov     [MSRC0000082],eax
          POST    13h,087h
          mov     ecx,0C0000087h
                   db 0Fh,32h           ;rdmsr
          mov     [MSRC0000087],eax
          call    GetK6ClockRatio
GoToDetectAMDAthlonMSRs:

          cmp     byte [CPUfamily],6
          jnz     short NotAMDProcesorForRDMSR
          cmp     byte [CPUmodel],10
          ja      short RDMSRNotSupported
          POST    13h,015h
          mov     ecx,0C0010015h
                   db 0Fh,32h           ;rdmsr
          mov     [MSRC0010015],eax
          call    GetK7ClockRatio

NotAMDProcesorForRDMSR:

          cmp     byte [CyrixProcessor],1
          jnz     short NotCyrixProcesorForRDMSR
          cmp     byte [CPUfamily],6
          jnz     short NotCyrixProcesorForRDMSR
          cmp     byte [CPUmodel],5      ; the Cyrix III only: a 6x86MX has no such register
          jnz     short NotCyrixProcesorForRDMSR
          POST    13h,02Ah
          mov     ecx,2Ah
                   db 0Fh,32h           ;rdmsr
          or      eax,80000000h
          mov     [MSR0000002A],eax
          call    GetCyrixIIIClockRatio
NotCyrixProcesorForRDMSR:
          cmp     byte [IDTProcessor],1
          jnz     short NotIDTProcesorForRDMSR
          cmp     byte [CPUfamily],6
          jnz     short NotIDTProcesorForRDMSR
          cmp     byte [CPUmodel],6
          jb      short NotIDTProcesorForRDMSR
          cmp     byte [CPUmodel],7
          ja      short NotIDTProcesorForRDMSR
          POST    13h,02Ah
          mov     ecx,2Ah
                   db 0Fh,32h           ;rdmsr
          or      eax,80000000h
          mov     [MSR0000002A],eax
          call    GetSamuelClockRatio
NotIDTProcesorForRDMSR:

TSCNotSuported:
RDMSRNotSupported:
ConfigErrorWinPresent:

          cmp     byte [WinPres],1
          jnz     NotWindowsPresentsForGetMultiplierFromWin32mod
          cmp     dword [SSTLabel],0x5f545353
          jnz     short NotWindowsPresentsForGetMultiplierFromWin32mod
          mov     eax,[Win32MSRC0000087]
          test    eax,80000000h
          jz      short NotK6ClockMultiplier
          call    GetK6ClockRatio
          jmp     short NotK7ClockMultiplier
NotK6ClockMultiplier:
          mov     eax,[Win32MSRC0010015]
          test    eax,80000000h
          jz      short NotK7ClockMultiplier
          call    GetK7ClockRatio
NotK7ClockMultiplier:

          cmp     byte [IntelProcessor],1
          jnz     short NotIntelClockMultiplier

          mov     eax,[Win32MSR0000002A]

          cmp     byte [CPUfamily],0Fh
          jnz     short NotIntelNortwoodForClockMultiplier
          cmp     byte [IntelExtendedFamily],0
          jnz     short NotIntelNortwoodForClockMultiplier
          cmp     byte [CPUmodel],2
          jnz     short NotIntelNortwoodForClockMultiplier

          mov     eax,[Win32MSR0000002C]

NotIntelNortwoodForClockMultiplier:

          test    eax,80000000h
          jz      short NotIntelClockMultiplier
          call    GetIntelClockRatio
NotIntelClockMultiplier:

          cmp     byte [CyrixProcessor],1
          jnz     short NotCyrixClockMultiplier
          mov     eax,[Win32MSR0000002A]
          test    eax,80000000h
          jz      short NotCyrixClockMultiplier
          call    GetCyrixIIIClockRatio
NotCyrixClockMultiplier:
          cmp     byte [IDTProcessor],1
          jnz     short NotIDTClockMultiplier
          mov     eax,[Win32MSR0000002A]
          test    eax,80000000h
          jz      short NotIDTClockMultiplier
          call    GetSamuelClockRatio
NotIDTClockMultiplier:

Win32MultiplierDetected:

NotWindowsPresentsForGetMultiplierFromWin32mod:

          call    GetOriginalIntelClock

          cmp     byte [DisablePnP],1
          jz      NotSuportPnPBiosForBusFrec

          POST    14h
          mov     si,MesDetPnPBIOS
          call    ColorStr6x8

          call    GetPnPBios            ;Check BIOS PnP support

          cmp     byte [PnPBiosSupport],1
          jnz     NotSuportPnPBiosForBusFrec

          push    es
          mov     ax,0F000h
          mov     es,ax
          sub     si,si
          mov     cx,16384
DetectASUSMainBoard:
          mov     eax,[es:si]
          or      eax,20202020h
          cmp     eax,0x73757361
          jz      short FainASUSmainboard
          inc     si
          loop    DetectASUSMainBoard
          jmp     NotAsusMainboard
FainASUSmainboard:
          sub     si,si
          mov     cx,16384
DetectASUSMainBoardName:
          mov     eax,[es:si]
          cmp     eax,0x58345633
          jz      FainASUSP3V4Xmainboard
          cmp     eax,0x58345655
          jz      FainASUSCUV4Xmainboard
          cmp     eax,0x4c505543
          jz      FainASUSCUPLmainboard
          cmp     eax,0x58425543
          jz      FainASUSP3Bmainboard
          cmp     eax,0x324c5355
          jz      FainASUSCUSL2mainboard
          cmp     eax,0x32435543
          jz      FainASUSCUC2orCUC2000mainboard
          cmp     eax,0x32565543
          jz      FainASUSCUV2mainboard
          cmp     eax,0x32504555
          jz      FainASUSUEP2mainboard
          cmp     eax,0x49535543
          jz      FainASUSCUSImainboard
          cmp     eax,0x47455554
          jz      FainASUSTUEGmainboard
          and     eax,0FFFFFFh
          cmp     eax,0x423350
          jz      FainASUSP3Bmainboard
          cmp     eax,0x57454d
          jz      short FainASUSMEWmainboard
          cmp     eax,0x575543
          jz      short FainASUSCUWmainboard
          cmp     eax,0x56374b
          jz      short FainASUSK7VBmainboard
          cmp     eax,0x413741
          jz      short FainASUSA7Amainboard
          cmp     eax,0x563741
          jz      short FainASUSA7Vmainboard
          cmp     eax,0x533741
          jz      short FainASUSA7Smainboard
          cmp     eax,0x503741
          jz      short FainASUSP7Vmainboard
          cmp     eax,0x4d3741
          jz      short FainASUSA7Mmainboard
          cmp     eax,0x525543
          jz      short FainASUSCURmainboard
          cmp     eax,0x433350
          jz      short FainASUSP3Cmainboard
          cmp     eax,0x423450
          jz      short FainASUSP4Bmainboard
          inc     si
          FARLOOP loop, DetectASUSMainBoardName
          jmp     short NotAsusMainboard
FainASUSP4Bmainboard:
          mov     byte [MainBoardForSpd],8
          jmp     short ASUSMainboardDetect
FainASUSA7Amainboard:
          mov     byte [MainBoardForSpd],7
          jmp     short ASUSMainboardDetect
FainASUSCURmainboard:
          mov     byte [MainBoardForSpd],6
          jmp     short ASUSMainboardDetect
FainASUSA7Smainboard:
FainASUSUEP2mainboard:
FainASUSTUEGmainboard:
FainASUSP3Cmainboard:
FainASUSMEWmainboard:
FainASUSCUC2orCUC2000mainboard:
FainASUSCUSL2mainboard:
FainASUSCUWmainboard:
FainASUSCUV2mainboard:
FainASUSCUSImainboard:
          mov     byte [MainBoardForSpd],5
          jmp     short ASUSMainboardDetect
FainASUSP3V4Xmainboard:
          mov     byte [MainBoardForSpd],1
          jmp     short ASUSMainboardDetect
FainASUSP3Bmainboard:
          mov     byte [MainBoardForSpd],3
          jmp     short ASUSMainboardDetect
FainASUSCUV4Xmainboard:
FainASUSCUPLmainboard:
          mov     byte [MainBoardForSpd],4
          jmp     short ASUSMainboardDetect
FainASUSP7Vmainboard:
FainASUSA7Mmainboard:
FainASUSA7Vmainboard:
FainASUSK7VBmainboard:
          mov     byte [MainBoardForSpd],2
ASUSMainboardDetect:
NotAsusMainboard:
          pop     es

          POST    15h
          call    GetISAPnPInfoFromPnPBIOS

          sub     cx,cx
          POST    16h
NextCheckBiosStructures:
          mov     [Structure],cx
          mov     ax,[EndProgram]
          mov     gs,ax
          call    GetPnPBiosStructure
          jc      short CPUStructureNotSupport
          cmp     byte [gs:0],4         ;CPU structure
          jnz     short CPUStructureNotSupport
          mov     ax,[gs:12h]
          call    CorrectDMIFSB
          mov     [PnPBusSpeed],ax
          jmp     short ExitForCPUStructureDetection
CPUStructureNotSupport:
          inc     cx
          cmp     cx,[NumStructures]
          jnz     short NextCheckBiosStructures
ExitForCPUStructureDetection:

NotSuportPnPBiosForBusFrec:

          cmp     byte [WinNTPres],1
          jz      short CanNotDetMemTypeWinNT
          POST    17h
          mov     si,MesDetMemType
          call    ColorStr6x8
          call    GetSPDMemType

          mov     byte [CacheBenchLabel],1
          cmp     byte [NumberDIMMModules],0
          jz      short NotSPDDIMMmodulesPresentForCacheBench
          dec     byte [CacheBenchLabel]
NotSPDDIMMmodulesPresentForCacheBench:

CanNotDetMemTypeWinNT:
          cmp     byte [MultiTask],1
          jz      short CanNotDetectInMultitask
          call    DetectIDEDriveName    ;Определение имен ATA/ATAPI
CanNotDetectInMultitask:

          POST    19h
          mov     si,MesDetBIOSVendor
          call    ColorStr6x8

          push    ds
          mov     ax,0F000h
          mov     ds,ax
          mov     si,0FFF5h
          mov     di,NumBiosDate
          mov     cx,4
          cld
          rep movsw
          mov     byte [es:di+2-8],0x2f
          mov     byte [es:di+5-8],0x2f
          xor     si,si                 ; Flex BIOS: `FlexBIOS 386/486 v0.2 12/28/26' at F000:0,
XtFlexTry:                              ; or at F000:8000h; kept as `FlexBIOS v0.2'
          cmp     dword [si],'Flex'
          jnz     short XtFlexNext
          cmp     dword [si+4],'BIOS'
          jnz     short XtFlexNext
          cmp     byte [si+8],' '
          jnz     short XtFlexNext
          mov     di,NumBios
          mov     cx,9
          rep movsb
          mov     cl,8                  ; not the edition
XtFlexToSpace:
          lodsb
          cmp     al,' '
          loopnz  XtFlexToSpace
          mov     cl,8
XtFlexNextChar:
          lodsb
          cmp     al,' '
          jbe     short XtFlexEnd
          stosb
          loop    XtFlexNextChar
XtFlexEnd:
          sub     al,al
          stosb
          pop     ds
          jmp     DetectedAwardModularBios
XtFlexNext:
          add     si,8000h
          jnz     short XtFlexTry
          sub     si,si
          mov     cx,65520
NextByteTestForAwardModularBIOS:
          cmp     dword [si],0x72617741 ;Award Modular BIOS
          jnz     short NotAwardModularBIOS
          cmp     dword [si+11],0x42207261
          jnz     short NotAwardModularBIOS
          cmp     dword [si+16],0x7620534f
          jnz     short NotAwardModularBIOS
          mov     cx,26
          mov     di,NumBios
          rep movsb
          sub     al,al
          stosb
          pop     ds
          jmp     short DetectedAwardModularBios
NotAwardModularBIOS:
          inc     si
          loop    NextByteTestForAwardModularBIOS
          pop     ds

          push    es                    ;Определение производителя BIOS
          mov     ax,0F000h
          mov     es,ax
          mov     ebp,20202020h
          mov     si,BIOSVendors
OtherBIOSVendor:
          mov     cx,65520
          sub     di,di
NextByteBIOSVendor:
          mov     eax,[si]
          or      eax,ebp
          mov     ebx,[es:di]
          or      ebx,ebp
          cmp     ebx,eax
          jnz     short String1NotFound
          mov     eax,[si+4]
          or      eax,ebp
          mov     ebx,[es:di+4]
          or      ebx,ebp
          cmp     ebx,eax
          jnz     short String1NotFound
          mov     eax,[si+8]
          or      eax,ebp
          mov     ebx,[es:di+8]
          or      ebx,ebp
          cmp     ebx,eax
          jnz     short String1NotFound
          jmp     short BIOSVendorFound
String1NotFound:
          inc     di
          loop    NextByteBIOSVendor
NextBiosVendorSelect:
          lodsb
          cmp     al,1
          jz      short BIOSVendorEndString
          or      al,al
          jz      short OtherBIOSVendor
          jmp     short NextBiosVendorSelect
BIOSVendorEndString:
          pop     es
          jmp     short BIOSVendorUnknownOrNotFound
BIOSVendorFound:
          pop     es
          mov     cx,30
          mov     di,NumBios
          rep movsb
DetectedAwardModularBios:
          mov     byte [BIOSVendorDetectOK],1
BIOSVendorUnknownOrNotFound:

          cmp     byte [WinNTPres],1
          jz      short CanNotGetISAPnPinWinNT
          cmp     byte [DisablePnP],1
          jz      short CanNotGetISAPnPinWinNT
          POST    1Ah
          mov     si,MesDetISAPnP
          call    ColorStr6x8
          call    DetectISAPnP
CanNotGetISAPnPinWinNT:

          mov     ax,8                  ;Удаление надписи "Определение параметров системы"
          mov     bx,ax
          mov     cx,399
          mov     dx,16
          xor     bp,bp
          call    Rectangle

          mov     al,0                  ; the first box
          call    XtBoxAt
          POST    1Bh
          call    PrintProcessor
          POST    1Ch
          call    DetectMHZ
          mov     eax,[MHzTSCFull]      ; the multiplier: for a chip without TSC,
          or      eax,eax               ; from the rounded clock
          jnz     short XtHaveMHz
          movzx   eax,word [CorrectFrec]
          imul    eax,eax,100
XtHaveMHz:
          mov     [XT_cmhz],eax
          mov     ax,7
          call    XtRun
          call    PrintCPUparam

          mov     ax,[CacheL1]
          or      ax,ax
          jz      CPUCachesNotFound
          mov     si,MesCPUCaches
          call    ColorStr6x8
          mov     byte [NumCacheNumber],0x31
          mov     si,MesCache
          call    ColorStr6x8
          call    PrnKBorMB
          movzx   bx,byte [XT_cl1st]
          add     bx,bx
          mov     si,[XT_l1states+bx]
          call    ColorStr6x8

          mov     ax,[CacheL2]
          or      ax,ax
          jz      short CPUCachesEnd
          mov     si,MesZpt
          call    ColorStr6x8
          mov     eax,[MSR0000011E]
          or      eax,eax
          jnz     short FainInfoMSR11E
          mov     eax,[Win32MSR0000011E]
          or      eax,eax
          jz      short L2CacheLatencyNotDetect

FainInfoMSR11E:
          shr     ax,1
          and     ax,1111b
          mov     cx,1
          mov     di,NumL2Latency
          call    BinToAscHex
          mov     si,MesL2Latency
          call    ColorStr6x8
          jmp     short L2SizeAndLatencyPrnOK
L2CacheLatencyNotDetect:
          mov     byte [NumCacheNumber],0x32
          mov     si,MesCache
          call    ColorStr6x8
L2SizeAndLatencyPrnOK:
          mov     ax,[CacheL2]
          call    PrnKBorMB

          mov     ax,[CacheL3]
          or      ax,ax
          jz      short CPUCachesEnd
          mov     si,MesZpt
          call    ColorStr6x8
          mov     byte [NumCacheNumber],0x33
          mov     si,MesCache
          call    ColorStr6x8
          call    PrnKBorMB

CPUCachesEnd:
          inc     byte [ForBaseLine]
          inc     byte [ForBaseFrame]
CPUCachesNotFound:

          cmp     word [ClockRatio],0
          jnz     short XtRatioKnown
          mov     ax,[XT_cratio]
          mov     [ClockRatio],ax
          cmp     byte [XT_cest],0
          jz      short XtRatioKnown
          mov     byte [MesExtClock+14],'~'     ; MHz x~3
XtRatioKnown:
          cmp     word [MhzTSC],0
          jnz     short XtHasTSC
          cmp     word [ClockRatio],0
          jz      NoTestedRDTSC
          mov     eax,[XT_cmhz]         ; no TSC, but multiplier and clock are known
          mov     [MHzTSCFull],eax
          jmp     short XtShowRatio
XtHasTSC:
          inc     byte [ForBaseLine]
          inc     byte [ForBaseFrame]
          mov     si,MesMhzViaRDTSC
          call    ColorStr6x8

          mov     eax,[MHzTSCFull]
          mov     cx,4
          mov     di,NumMhzViaRDTSC
          call    BinToAscDec2

          mov     si,NumMhzViaRDTSC
          call    NonZeroPrn
          call    ColorStr6x8

          call    MMX_AMD3Ddetection

XtShowRatio:
          cmp     byte [AMDProcessor],1 ; an Athlon's multiplier has 5 bits. The highest can be set
          jnz     short XtRatioOk       ; without need, and makes 6.0 a 14.0: then the bus would be
          cmp     byte [CPUfamily],6    ; slower than any Athlon's, 100 MHz and up
          jnz     short XtRatioOk
          movzx   eax,word [ClockRatio]
          cmp     ax,1300
          jb      short XtRatioOk
          imul    eax,eax,95
          cmp     [MHzTSCFull],eax
          jae     short XtRatioOk
          sub     word [ClockRatio],800
XtRatioOk:
          movzx   ebx,word [ClockRatio]
          or      bx,bx
          jz      ClockRatioNotDetect
          shr     bx,1
          mov     eax,[MHzTSCFull]
          mov     ecx,1000
          mul     ecx
          sub     edx,edx
          div     ebx
          sub     edx,edx
          mov     ecx,10
          div     ecx
          cmp     dx,5
          jb      short NoBig06
          inc     eax
NoBig06:
          mov     cx,4
          mov     di,MesDDRClock
          call    BinToAscDec2

          movzx   ebx,word [ClockRatio]
          or      bx,bx
          jz      ClockRatioNotDetect
          shr     bx,2
          mov     eax,[MHzTSCFull]
          mov     ecx,1000
          mul     ecx
          sub     edx,edx
          div     ebx
          sub     edx,edx
          mov     ecx,10
          div     ecx
          cmp     dx,5
          jb      short NoBig07
          inc     eax
NoBig07:
          mov     cx,4
          mov     di,MesQDRClock
          call    BinToAscDec2

          movzx   ebx,word [ClockRatio]
          push    ebx
          mov     eax,[MHzTSCFull]
          mov     ecx,1000
          mul     ecx
          sub     edx,edx
          div     ebx
          sub     edx,edx
          mov     ecx,10
          div     ecx
          cmp     dx,5
          jb      short NoBig05
          inc     eax
NoBig05:
          mov     cx,4
          mov     di,MesExtClock
          call    BinToAscDec2
          pop     eax
          mov     cx,2
          mov     di,NumRatio
          call    BinToAscDec2
          cmp     byte [di+4],0x30
          jnz     short NotZeroInNumRatio
          mov     byte [di+4],0
NotZeroInNumRatio:
          mov     si,MesClockFrequency
          call    ColorStr6x8

          cmp     byte [IntelProcessor],1
          jnz     short NotP4CPUForPrnExternalFrec
          cmp     byte [CPUfamily],0Fh
          jnz     short NotP4CPUForPrnExternalFrec
          cmp     byte [IntelExtendedFamily],0
          jnz     short NotP4CPUForPrnExternalFrec
          mov     si,MesQDRClock
          jmp     short PrnQDRClock

          cmp     byte [AMDProcessor],1
          jnz     short NotAMDCPUForPrnExternalFrec
          cmp     word [CPUmodel],256*6+4
          ja      short NotAMDCPUForPrnExternalFrec
          cmp     word [CPUmodel],256*6
          jb      short NotAMDCPUForPrnExternalFrec
          mov     si,MesDDRClock
PrnQDRClock:
          call    NonZeroPrn
          call    ColorStr6x8
          mov     si,MesExtClock
          call    NonZeroPrn
          call    ColorStr6x8
          mov     si,NumRatio
          call    NonZeroPrn
          call    ColorStr6x8

          mov     si,MesATAscobka
          call    ColorStr6x8
          jmp     short GetClockRatioOK

NotP4CPUForPrnExternalFrec:
NotAMDCPUForPrnExternalFrec:
          mov     si,MesExtClock
          call    NonZeroPrn
          call    ColorStr6x8
          mov     si,NumRatio
          call    NonZeroPrn
          call    ColorStr6x8
          jmp     short GetClockRatioOK

ClockRatioNotDetect:
NoTestedRDTSC:

          mov     ax,[PnPBusSpeed]
          or      ax,ax
          jz      short PnPBusSpeedNotSupport
          mov     cx,4
          mov     di,NumBusClock
          call    BinToAscDec
          call    NZInMes
          mov     si,MesClockFrequency
          call    ColorStr6x8
          mov     si,NumBusClock
          call    NonZeroPrn
          call    ColorStr6x8
          call    MMX_AMD3Ddetection
GetClockRatioOK:
          inc     byte [ForBaseLine]
          inc     byte [ForBaseFrame]

MMXAMD3DPrinting:
PnPBusSpeedNotSupport:
          mov     byte [XT_order],0FFh
          mov     byte [BoxCap],0
          call    XtBoxAll

          mov     ax,[MemorySize]
          cmp     byte [DisableMem],0
          jz      short XtMemAllowed
          xor     ax,ax                 ; no memory tests wanted: no MB cache test
XtMemAllowed:
          mov     [XT_mem],ax
          mov     ax,[CacheL1]
          mov     [XT_l1],ax
          mov     ax,[CacheL2]
          mov     [XT_l2],ax
          mov     ax,[CacheL3]
          mov     [XT_l3],ax
          pushad
          POST    2Ch
          call    InitXMSAccess         ; 4 GB limits and A20
          popad
          jnc     short XtHaveA20
          mov     word [XT_mem],0
XtHaveA20:
          mov     al,[NumPCIStr]
          mov     [XT_pcin],al
          mov     byte [XT_pcilen],PCIDevLength
          mov     ax,[PCIDevRepSeg]
          mov     [XT_pciseg],ax
          mov     ax,[ClockRatio]
          mov     [XT_ratio],ax
          mov     eax,[MHzTSCFull]
          mov     [XT_cmhz],eax
          mov     ax,0                  ; bus clocks, MB cache
          call    XtRun
          cmp     byte [XT_isa],0
          jz      short XtNoIsaLine
          mov     al,SL_BUS
          call    XtBoxAt
          mov     si,XT_isa
          call    ColorStr6x8
XtNoIsaLine:
          POST    40h
          mov     al,SL_MEM
          call    XtBoxAt

          movzx   eax,word [MemorySize]
          mov     di,TotalMem
          mov     cx,4
          call    BinToAscDecH
          call    NZInMes

          mov     si,StrTotalMem
          call    ColorStr6x8
          mov     si,TotalMem
          call    NonZeroPrn
          call    ColorStr6x8

          mov     eax,[SPDAllMemType]
          or      eax,eax
          jz      short SPDMemModuleNotFound

          mov     si,MesMemoryType
          call    ColorStr6x8
          mov     bx,NumAdrSPDMemBuf
          mov     cx,32

NextBitSPDMemTypeToTest:
          shr     eax,1
          jnc     short SPDMemTypeBitNotSet
          mov     si,[bx]
          call    ColorStr6x8
SPDMemTypeBitNotSet:
          add     bx,2
          loop    NextBitSPDMemTypeToTest
          jmp     GoToGetMemSpeedIndex

SPDMemModuleNotFound:

          cmp     byte [PnPBiosSupport],1
          jnz     NotPnPBios

          sub     cx,cx
GetNextPnPBiosStructureForMemMod:
          mov     [Structure],cx
          mov     ax,[EndProgram]
          mov     gs,ax
          call    GetPnPBiosStructure
          jc      short MemStructureNotDetect
          cmp     byte [gs:0],6         ;Memory structure
          jnz     short MemStructureNotDetect
          mov     al,[gs:0Ah]
          and     al,01111111b
          cmp     al,7Fh
          jz      short MemModuleNotInstalled
          mov     ax,[gs:07h]
          cmp     ax,1
          jnz     short FoundMemModule
MemStructureNotDetect:
MemModuleNotInstalled:
          inc     cx
          cmp     cx,[NumStructures]
          jnz     short GetNextPnPBiosStructureForMemMod
          jmp     short NotFoundMemDMIInfo
FoundMemModule:

          test    al,0111b
          jnz     short NotFoundMemDMIInfo

          mov     si,MesMemoryType
          call    ColorStr6x8

          test    ax,100000000b         ;DIMM
          jnz     short DIMMpresents
          test    ax,10000000000b       ;SDRAM
          jz      short NotDIMMpresents
DIMMpresents:
          mov     byte [DIMMmodules],1
NotDIMMpresents:

          mov     cx,11
          mov     bx,NumAdrMemBuf
NextBitMemTypeToTest:
          shr     ax,1
          jnc     short MemTypeBitNotSet
          mov     si,[bx]
          call    ColorStr6x8
MemTypeBitNotSet:
          add     bx,2
          loop    NextBitMemTypeToTest

          mov     ax,[EndProgram]
          mov     gs,ax
          mov     al,[gs:06h]
          or      al,al
          jz      short NotSpeedFound
          cmp     al,0FFh
          jz      short NotSpeedFound

          cmp     byte [DIMMmodules],1
          jnz     short NotDIMMmodules
          cmp     al,17
          ja      short NotSpeedFound
NotDIMMmodules:
          cmp     al,7
          jb      short NotSpeedFound

          mov     di,MesMemDMISpeed
          mov     cx,3
          sub     ah,ah
          cmp     al,9
          ja      short Not9nsOrFastes
          dec     cx
          inc     di
Not9nsOrFastes:
          call    BinToAscDec
          call    NZInMes
          call    ColorStr6x8
NotSpeedFound:
NotFoundMemDMIInfo:
NotPnPBios:

GoToGetMemSpeedIndex:

          mov     eax,[MSpeedIdx]
          or      eax,eax
          jnz     short MemBandDetected

          mov     eax,[MemBand]
          or      eax,eax
          jz      short ConfigErrorForMemSpeed
          mov     [MSpeedIdx],eax
          jmp     short Win32MemBandDetected
MemBandDetected:
          call    CalcResMem
Win32MemBandDetected:
          mov     di,NumMemSpeed
          mov     cx,5
          call    BinToAscDec2          ; only for the report
ConfigErrorForMemSpeed:
          cmp     byte [XT_mb],0
          jz      short XtNoMbLine
          mov     al,SL_CACHE
          call    XtBoxAt
          mov     si,MesScrMBCache
          call    ColorStr6x8
          mov     si,XT_mb
          call    ColorStr6x8
XtNoMbLine:

          mov     al,SL_VIDEO
          call    XtBoxAt
          POST    41h
          call    PCIDisplayAdapter
          POST    42h

          push    es
          mov     ax,[EndProgram]
          mov     es,ax
          mov     ax,4F00h
          xor     di,di
          mov     dword [es:di],0x32454256
          int     10h
          pop     es
          cmp     ax,004Fh
          jnz     short NotVesaSupport

          push    ds
          mov     ax,[EndProgram]
          mov     ds,ax
          xor     di,di
          mov     ax,[di+18]
          test    ah,11100000b
          jnz     short VESAVideoMemSizeError
          mov     [es:VideoMEM],ax
VESAVideoMemSizeError:
          mov     si,[di+6]
          mov     ax,[di+8]
          mov     ds,ax
          mov     di,VESAOEMString
          mov     cx,16
          cld
          rep movsw
          pop     ds

          mov     si,VESAOEMString
NextSimvolVESAOEM:
          lodsb
          or      al,al
          jz      short GoToPrnVESAOEM
          cmp     al,31
          ja      short NextSimvolVESAOEM
          mov     byte [si-1],32
          jmp     short NextSimvolVESAOEM

GoToPrnVESAOEM:
          cmp     byte [PCIVideoDetected],1
          jz      short PCIVideoWasPrint
          cmp     byte [XT_vname],0       ; printed below, with VESA or without
          jnz     short PCIVideoWasPrint
          mov     si,MesVideo
          call    ColorStr6x8
          inc     byte [ForBaseFrame]
PCIVideoWasPrint:

NotVesaSupport:
          cmp     byte [PCIVideoDetected],1
          jz      short XtNoVidName
          cmp     byte [XT_vname],0
          jz      short XtNoVidName
          mov     word [XT_oem],XT_vname  ; for the QR code
          mov     si,MesPCIVideo
          call    ColorStr6x8
          mov     si,XT_vname
          call    ColorStr6x8
          inc     byte [ForBaseFrame]
XtNoVidName:
          movzx   eax,word [VideoMEM]     ; 64 KB units. Some BIOSes count what the largest mode
          mov     cx,ax                   ; needs, 768 KB of 1 MB: up to 16 MB, round up to 256 KB,
          dec     cx                      ; 512 KB, 1 MB and so on
          cmp     cx,256
          jae     short XtVidMemOk        ; 0 is unknown
          mov     cx,4
XtVidMemUp:
          cmp     cx,ax
          jae     short XtVidMemIs
          add     cx,cx
          jmp     short XtVidMemUp
XtVidMemIs:
          mov     ax,cx
XtVidMemOk:
          shl     eax,6
          mov     [XT_vkb],eax
          mov     cx,6
          mov     di,TotalVESAMem
          mov     byte [di+8],'K'
          cmp     eax,9999
          jbe     short VESAMemInKB
          shr     eax,10
          mov     byte [di+8],'M'
VESAMemInKB:
          call    BinToAscDecH

          mov     ax,[NvidiaMem]
          or      ax,ax
          jz      short NotNvidiaCardForVideoMem
          movzx   ecx,ax
          shl     ecx,10
          mov     [XT_vkb],ecx
          mov     cx,3
          mov     di,TotalVideoMem
          call    BinToAscDec

          mov     si,MesVideoMem
          call    ColorStr6x8
          mov     si,TotalVideoMem
          jmp     short PrnNvidiaVideoMem
NotNvidiaCardForVideoMem:

          mov     si,MesVESAMem
          call    ColorStr6x8
          mov     si,TotalVESAMem
          mov     ax,[VideoMEM]
          or      ax,ax
          jnz     short VESAMemPresent
          mov     si,CPUIDunknown
PrnNvidiaVideoMem:
VESAMemPresent:
          call    NonZeroPrn
          call    ColorStr6x8

          mov     ecx,[VGASpeed]
          jecxz   SkipVideoMemSpeedPrn
          mov     si,MesVideoMemSpeed
          call    ColorStr6x8
          xor     edx,edx
          mov     eax,195700674
          div     ecx
          mov     [XT_vkbs],eax

          mov     di,NumVideoSpeedVGA
          mov     cx,6
          call    SpeedToAsc
          mov     si,NumVideoSpeedVGA
          call    NonZeroPrn
          call    ColorStr6x8

SkipVideoMemSpeedPrn:
          cmp     byte [XT_vga],0
          jz      short XtNoVgaLine
          mov     si,XT_vga
          call    ColorStr6x8
XtNoVgaLine:

                                        ;****** Определение количества и размеров HDD
          mov     word [TotalAllDrive],0
          POST    43h,0FFh
          mov     ah,8
          mov     dl,80h
          int     13h
          cmp     byte [WinNTPres],1
          jnz     short WinNTNotPresentsForGetFixedDrive
          cmp     dword [NumFixedDisk],0
          jz      short WinNTNotPresentsForGetFixedDrive
          mov     dl,[NumFixedDisk]
WinNTNotPresentsForGetFixedDrive:
          mov     [NumberDrives],dl

          call    GetDriveNameFromWin32

DetectNextDrive:
          mov     dx,[TotalAllDrive]
          mov     [TestingHDDnumber],dl
          cmp     dl,[NumberDrives]
          jz      short ExistDriveNotFound

          push    ax
          mov     al,43h
          mov     ah,dl
          call    XtPostAX
          pop     ax
          call    DetectHdd
          jc      GoToIncForNextDrive
          mov     al,[TestingHDDnumber]
          and     al,7
          add     al,SL_DRV
          call    XtBoxAt
          inc     byte [TotalHDD]
          rol     word [Int13ExtDriveCapable],1
          cmp     byte [Int13ExtSup],1
          jnz     short NotDetectInt13ExtSupport
          or      word [Int13ExtDriveCapable],1
NotDetectInt13ExtSupport:
          call    DetectHDDsizeInMB
          call    GetInt13Param

          call    GetRealATAName

          call    XtDrivePort
          call    GetNameTestingHDD
          jc      short HDDNameNotDetectForInfo
          mov     cx,23
          call    PrnClip
          jmp     short GoToIncForNextDrive
HDDNameNotDetectForInfo:
          call    PrnHddCHS             ; no model: cylinders, heads, sectors

GoToIncForNextDrive:
          inc     word [TotalAllDrive]
          jmp     DetectNextDrive

ExistDriveNotFound:
          POST    44h
          mov     byte [XtDev],0

          call    SetIDEPM
          call    XtDevSlot
          call    PrintHDD
          call    SetIDEPS
          call    XtDevSlot
          call    PrintHDD
          call    SetIDESM
          call    XtDevSlot
          call    PrintHDD
          call    SetIDESS
          call    XtDevSlot
          call    PrintHDD
          call    SetIDETM
          call    XtDevSlot
          call    PrintHDD
          call    SetIDETS
          call    XtDevSlot
          call    PrintHDD
          call    SetIDEQM
          call    XtDevSlot
          call    PrintHDD
          call    SetIDEQS
          call    XtDevSlot
          call    PrintHDD

          cmp     word [TotalAllDrive],0
          jnz     short HDDFoundGoToPerevodStroki
          cmp     byte [AtaDrive],0
          jz      short HDDNotFoundSkipPerevodStroki
HDDFoundGoToPerevodStroki:
HDDNotFoundSkipPerevodStroki:
          mov     byte [XtDev],0
                                        ;********** Проверка наличия CDROM **************
          mov     si,NumDriveName0
          mov     word [IDEATAPIdevices],0x4d50
          call    XtDevSlot
          call    PrintCDROM
          mov     si,NumDriveName1
          mov     word [IDEATAPIdevices],0x5350
          call    XtDevSlot
          call    PrintCDROM
          mov     si,NumDriveName2
          mov     word [IDEATAPIdevices],0x4d53
          call    XtDevSlot
          call    PrintCDROM
          mov     si,NumDriveName3
          mov     word [IDEATAPIdevices],0x5353
          call    XtDevSlot
          call    PrintCDROM
          mov     si,NumDriveName4
          mov     word [IDEATAPIdevices],0x4d54
          call    XtDevSlot
          call    PrintCDROM
          mov     si,NumDriveName5
          mov     word [IDEATAPIdevices],0x5354
          call    XtDevSlot
          call    PrintCDROM
          mov     si,NumDriveName6
          mov     word [IDEATAPIdevices],0x4d51
          call    XtDevSlot
          call    PrintCDROM
          mov     si,NumDriveName7
          mov     word [IDEATAPIdevices],0x5351
          call    XtDevSlot
          call    PrintCDROM
          cmp     byte [AtapiCDROM],0
          jz      short CDROMNotFound
CDROMNotFound:

                                        ; Определение чипсета

          POST    46h
          cmp     byte [PCIBusIsPresent],0
          jz      short ChipsetNotDetect

          mov     si,ChipsetsList
          cld
NextCheckChipsetID:
          lodsd
          cmp     al,1
          jz      short ChipsetNotDetect
          mov     dx,ax
          shr     eax,16
          mov     cx,ax
          push    si
          call    FaindPCIDevice
          pop     si
          jnc     short FaindChipset
NextSkipASCIIInChipsetsList:
          lodsb
          or      al,al
          jnz     short NextSkipASCIIInChipsetsList
          jmp     short NextCheckChipsetID

FaindChipset:
          push    si
          mov     [ChipsetForRep],si
          mov     al,SL_CHIP
          call    XtBoxAt
          mov     si,MesChipset
          call    ColorStr6x8
          pop     si
          mov     cx,32
          call    PrnClip

ChipsetNotDetect:
          cmp     word [ChipsetForRep],0
          jnz     short OldChipsetDone
          mov     al,[PCIBusIsPresent]
          mov     [XT_chip],al
          mov     ax,11
          call    XtRun
          cmp     byte [XT_chip],0
          jz      short OldChipsetDone
          mov     word [ChipsetForRep],XT_chip
          mov     al,SL_CHIP
          call    XtBoxAt
          mov     si,MesChipset
          call    ColorStr6x8
          inc     byte [ForBaseFrame]
          mov     si,XT_chip
          mov     cx,32
          call    PrnClip
OldChipsetDone:
          POST    48h

                                        ; Определения модели материнки
          cmp     byte [PnPBiosSupport],1
          jnz     NotPnPBiosForMotherboardDetect

          sub     cx,cx
NextCheckBiosStructuresForMainBoard:
          mov     [Structure],cx
          mov     ax,[EndProgram]
          mov     gs,ax
          call    GetPnPBiosStructure
          jc      short ErrorBiosForMotherboardDetect
          cmp     byte [gs:0],2
          jz      short BiosStructuresForMainBoardDetect
ErrorBiosForMotherboardDetect:
          inc     cx
          cmp     cx,[NumStructures]
          jnz     short NextCheckBiosStructuresForMainBoard
          jmp     NotPnPBiosForMotherboardDetect
BiosStructuresForMainBoardDetect:
          mov     di,NumPCIVendor
          push    ds
          mov     ax,[EndProgram]
          mov     ds,ax

          sub     si,si
          mov     cl,[si+4]
          call    PosDMIString
          jc      NotPnPBiosForManufacturer

          cmp     dword [si+3],0x532d4f52
          jnz     short NotVendorMSI
          mov     cl,10
          jmp     PrnMSI

NotVendorMSI:

          cmp     dword [si],0x65746e49
          jnz     short NotVendorIntel
          mov     cl,5
          jmp     PrnIntel

NotVendorIntel:
          cmp     dword [si],0x20444d41
          jnz     short NotVendorAMD
          mov     cl,3
          jmp     PrnAMD

NotVendorAMD:

          cmp     dword [si],0x65707553
          jnz     short NotVendorSupermicro
          mov     cl,10
          jmp     PrnSupermicro

NotVendorSupermicro:
          cmp     dword [si],0x726b6554
          jnz     short NotVendorTekram
          mov     cl,6
          jmp     short PrnTekram

NotVendorTekram:
          cmp     dword [si],0x54494241
          jnz     short NotVendorABIT
          mov     cl,5
          jmp     short PrnABIT

NotVendorABIT:
          cmp     dword [si+3],0x49207473
          jnz     short NotVendorFIC
          mov     dword [si],0x20434946
          mov     cl,3
          jmp     short PrnFIC

NotVendorFIC:
          cmp     dword [si],0x79596747
          jz      short VendorGigaByte
          cmp     dword [si],0x61676947
          jz      short VendorGigaByte
          cmp     dword [si],0x41474947
          jz      short VendorGigaByte
          cmp     dword [si],0x202e4147
          jnz     short NotVendorGigaByte
VendorGigaByte:
          mov     dword [si],0x41474947
          mov     dword [si+4],0x45545942
          mov     cl,8
          jmp     short PrnGigaByte

NotVendorGigaByte:
          cmp     dword [si],0x53555341
          jnz     short NotVendorASUSTeK
          mov     cl,4
          jmp     short PrnASUSTeK

NotVendorASUSTeK:
          call    CorrectDMIMainBoardName
PrnMSI:
PrnIntel:
PrnAMD:
PrnSupermicro:
PrnTekram:
PrnABIT:
PrnFIC:
PrnGigaByte:
PrnASUSTeK:
          cld
          rep movsb
          mov     al,32
          stosb
NotPnPBiosForManufacturer:

          sub     si,si
          mov     cl,[si+5]
          call    PosDMIString
          jc      short NotPnPBiosForMotherboardModel
          call    CorrectDMIMainBoardName

          call    DetectGA5AA

          rep movsb
NotPnPBiosForMotherboardModel:
          pop     ds
          cmp     byte [cs:DMIStringCounter],0
          jz      short NotPnPBiosForMotherboardDetect
          sub     al,al
          stosb
          mov     al,SL_BOARD
          call    XtBoxAt
          mov     si,MesMotherboard
          call    ColorStr6x8

          mov     si,NumPCIVendor
          push    si
          mov     di,NumRepMainboard
          mov     cx,63
          cld
          rep movsb
          pop     si
          mov     cx,32
          call    PrnClip
NotPnPBiosForMotherboardDetect:
          POST    49h

                                        ;******* Определение производителя и даты BIOS
          cmp     byte [BIOSVendorDetectOK],1
          jnz     short BIOSVendorUnknown
          call    PrnBios
          jmp     DetectDosVersion

BIOSVendorUnknown:
          push    ds
          push    0F000h
          pop     ds
          sub     si,si
          mov     cx,65530
NextSearchBIOSDate:
          lodsd
          and     eax,0FFFFFFh
          cmp     eax,0x383931
          jz      short DetectDateComplete
          cmp     eax,0x393931
          jz      short DetectDateComplete
InfinitBIOSDate:
          sub     si,3
          loop    NextSearchBIOSDate
          jmp     short NoFoundBiosManuf
DetectDateComplete:
          cmp     byte [si],0x2c
          jz      short DetectOk
          cmp     byte [si],0x2d
          jz      short DetectOk
          cmp     byte [si],0x20
          jz      short DetectOk
          jmp     short InfinitBIOSDate
DetectOk:
          mov     cx,12
NextTestSimvolBios:
          lodsb
          cmp     al,65
          jb      short NotTextDetect
          cmp     al,90
          ja      short NotTextDetect
          dec     si
          mov     di,NumBios
          mov     cx,30
          rep movsb
          pop     ds
          jmp     short NextPoiskSimv
NotTextDetect:
          loop    NextTestSimvolBios
          pop     ds
          jmp     short NoFoundBiosManuf

NextPoiskSimv:
          mov     si,NumBios
          mov     cx,30
NextByteBios:
          lodsb
          cmp     al,0x2e
          jz      short DetectPoint
          cmp     al,32
          jb      short BiosNotText
          cmp     al,127
          jb      short BiosIsText
BiosNotText:
          mov     byte [si-1],32
BiosIsText:
          loop    NextByteBios
DetectPoint:
          mov     byte [si],0
          call    PrnBios

NoFoundBiosManuf:
DetectDosVersion:
          POST    4Ah

                                        ;********* Определение версии DOS ******************
          mov     al,SL_OS
          call    XtBoxAt
          mov     si,vermesn
          call    ColorStr6x8
          cmp     byte [WinNTPres],1
          jz      WindowsPress
          mov     ah,30h
          int     21h
          cmp     byte [WinPres],1
          jz      short WindowsPress
          or      bh,bh
          mov     si,PcDosVer
          mov     [NumRepOSver1],si
          jz      short DOSVendorDetected
          cmp     bh,0FFh
          mov     si,MsDosVer
          mov     [NumRepOSver1],si
          jz      short DOSVendorDetected
          cmp     bh,0EEh
          mov     si,DrDosVer
          mov     [NumRepOSver1],si
          jz      short DOSVendorDetected
          cmp     bh,066h
          mov     si,PtsDosVer
          mov     [NumRepOSver1],si
          jz      short DOSVendorDetected
          push    ax
          sub     ah,ah
          mov     al,bh
          mov     cx,2
          mov     di,NumDosLabel
          call    BinToAscHex
          mov     si,MesDosLabel
          mov     [NumRepOSver1],si
          call    ColorStr6x8
          pop     ax
          mov     si,DosVer
          mov     [NumRepOSver2],si
DOSVendorDetected:
          call    ColorStr6x8
          push    ax
          xor     ah,ah
          mov     cx,1
          mov     di,vermes01
          call    BinToAscDec
          pop     ax
          mov     al,ah
          xor     ah,ah
          mov     cx,2
          mov     di,vermes02
          call    BinToAscDec
          mov     si,vermes01
          mov     [NumRepOSver2],si
          call    ColorStr6x8
          jmp     short OkPrnDOS
WindowsPress:
          mov     si,MesWindows
          mov     [NumRepOSver1],si
          call    ColorStr6x8
          mov     si,MesWindowsNT
          cmp     byte [WinNTPres],1
          jz      short WinNTDetect
          mov     ax,1600h
          int     2Fh

          mov     si,MesWindows95
          cmp     ax,0004h
          jz      short Win95Detect
          mov     si,MesWindows95OSR2
          cmp     ax,0304h
          jz      short Win95Detect
          mov     si,MesWindows98
          cmp     ax,0A04h
          jz      short Win95Detect
          mov     si,MesWindowsME
          cmp     ax,5A04h
          jz      short Win95Detect
          jmp     short PrintTM
WinNTDetect:
          test    dword [GetVerEAX],80000000h
          jnz     short NotWindows2000
          cmp     byte [GetVerEAX],5
          jnz     short NotWindows2000
          mov     si,MesWindows2000
NotWindows2000:
          cmp     byte [GetVerEAX],128+6
          jnz     short NotWindowsXP
          mov     si,MesWindowsXP
NotWindowsXP:
          cmp     byte [GetVerEAX],128+7
          jnz     short NotWindowsNET
          mov     si,MesWindowsNET
NotWindowsNET:
Win95Detect:
          mov     [NumRepOSver2],si
          call    ColorStr6x8
PrintTM:
          mov     si,MesTM
          mov     [NumRepOSver3],si
          call    ColorStr6x8
OkPrnDOS:
                                        ;******** Рамка конфигурации системы *****
          POST    4Bh
          call    XtCtrls               ; the storage box
          POST    4Ch
          mov     ax,[BoxEndp]
          mov     [BoxMark],ax
          mov     ax,8                  ; notes and ROMs
          call    XtNotes
          call    XtBoxAll

                                        ;******** Рамка системных сообщений *****
          POST    4Fh
          call    MesagesFrame
          call    ClearWindowMesages
          mov     si,MesESC
          call    ColorStr6x8


          cmp     byte [CDROMTest],1
          jz      GoToTestCDROM
          cmp     byte [HddTest],1
          jz      GoToTestHDD
                                        ;*************************************************************
                                        ;**********               Тест процессора                 ****
                                        ;*************************************************************
                                        ;jmp mm1
          mov     ax,12
          mov     bx,357
          mov     cx,350
          mov     dx,12
          mov     bp,3+8
          call    ColorFrame
          sub     al,4
          sub     bx,26
          add     dx,52
          add     cx,8
          call    ColorFrame

          mov     si,MesTesting
          mov     word [si+1],2D03h
          call    ColorStr6x8
          mov     si,MesCpuTest
          call    ColorStr6x8
          mov     byte [SkaleProc],ForSkaleProc
          call    PrintSravnenieCPU

          xor     ebx,ebx
          mov     bp,sp
          mov     ax,[EndProgram]
          mov     [cs:EndProgramCS],ax
          mov     cx,33                 ;Не менять

          align 2

NewCallCPUSpeedInTest:

          push    cx
          push    ds
          push    es

          push    cx
          push    dx
          mov     [cs:CounterCPUspeed],cx
          mov     ax,99
          mov     dx,cx
          add     dx,dx
          add     dx,cx
          sub     ax,dx

          mov     cx,2
          mov     di,NumPercentCompl
          call    BinToAscDec
          call    NZInMes
          mov     si,MesPercentCompl
          call    ColorStr6x8
          pop     dx
          pop     cx

          push    cs
          push    cs
          pop     ds
          pop     es
          mov     si,StartCPUTestingInstr-ForCpuTest*33
          mov     ax,ForCpuTest
          mul     cx
          add     si,ax
          mov     di,StartCPUTestingInstr
          mov     cx,EndCPUTestingInstr
          sub     cx,di
          mov     di,si
          sub     di,ForCpuTest
          cld
          rep movsb
          pop     es
          pop     ds
          pop     cx
          dec     sp

          call    CpuSpeedTest
          add     ebx,eax

          call    WaitingAndGetCh
          cmp     al,1Bh
          jz      SkipCPUSpeedTest
          cmp     al,0x20
          jz      SkipCPUSpeedTest

          loop    NewCallCPUSpeedInTest
          mov     sp,bp

          mov     edx,10
          mov     eax,1939288546
          div     ebx
          mov     di,NumCpuSpeedH
          mov     cx,5
          call    BinToAscDec2
          xor     edx,edx
          mov     ebx,100               ;Два знака после запятой
          div     ebx
          shr     eax,1
          or      eax,eax
          jnz     short NotZeroInCPUspeed
          inc     eax
NotZeroInCPUspeed:
          call    Skale
          push    ax
          mov     ax,8+1
          mov     bx,421-26+2-8*8
          mov     dx,64-3
          mov     cx,358-3
          sub     bp,bp
          call    Rectangle
          pop     cx
          mov     ax,12+1
          mov     bx,359
          mov     dx,9
          mov     bp,1+8
          call    Rectangle
          dec     ax
          mov     bx,357
          mov     cx,350
          mov     dx,ax
          mov     bp,3+8
          call    ColorFrame
          mov     ax,8
          sub     bx,26
          add     dx,52
          add     cx,8
          call    ColorFrame
          mov     si,NumCpuSpeed
          call    ColorStr6x8
          mov     si,MesCpuTest
          call    ColorStr6x8
          call    PrintSravnenieCPU
          jmp     short TestingKeyWait
SkipCPUSpeedTest:
          cmp     byte [CreateQuickREP],1
          jz      MakeQuickREP
          mov     sp,bp
          mov     si,MesSkipped
          mov     dword [si],202D0216h
          call    ColorStr6x8
TestingKeyWait:
          cmp     al,1Bh
          jnz     short VideoTestStart
          jmp     CDErrExit
VideoTestStart:

          cmp     byte [CreateQuickREP],1
          jz      MakeQuickREP
                                        ;******************************************************
                                        ;*******************      Тест памяти       ***********
                                        ;******************************************************
                                        ;mm1:
          cmp     byte [ErrConfig],1
          jz      ConfigError4
          cmp     byte [DisableMem],0
          jnz     MemTestComplite
          call    HkalaMashMSB
          call    MahtabMemSpeed
          call    InitXMSAccess

NextMemTest:
          mov     si,MesBlockTest
          call    ColorStr6x8

          mov     word [LastPointInMemGrp],0
          call    ClearHMSblock

          xor     ax,ax
          mov     bp,ax
NextTestMemBlock:
          push    ax

          cmp     byte [NumberMemTest],0
          jz      short ReadTest
          cmp     byte [NumberMemTest],1
          jz      short WriteTest
          cmp     byte [NumberMemTest],2
          jz      short ReplaceTest

          cmp     byte [FeatureFlagMMX],1
          jnz     short NotMMXTransferGraph

          cmp     byte [NumberMemTest],3
          jz      short MMXReadTest
          cmp     byte [NumberMemTest],4
          jz      short MMXWriteTest
          cmp     byte [NumberMemTest],5
          jz      short MMXMoveTest
NotMMXTransferGraph:
          jmp     EndMemTests

ReadTest:
          or      ax,ax
          jnz     short SkipReadMem
          mov     si,MesReadBlock
          call    ColorStr6x8
SkipReadMem:
          call    MemSpeedBlockLodsd
          call    MSBgrapf
          mov     bp,6+8
          jmp     short BuildMemGraph

WriteTest:
          or      ax,ax
          jnz     short SkipWriteMem
          mov     si,MesWriteBlock
          call    ColorStr6x8
SkipWriteMem:
          call    MemSpeedBlockStosd
          call    MSBgrapf
          mov     bp,1+8
          jmp     short BuildMemGraph

ReplaceTest:
          or      ax,ax
          jnz     short SkipReplMem
          mov     si,MesReplBlock
          call    ColorStr6x8
SkipReplMem:
          call    MemSpeedBlockRepl
          call    MSBgrapf
          mov     bp,2+8
          jmp     short BuildMemGraph

MMXReadTest:
          or      ax,ax
          jnz     short SkipMMXReadMem
          mov     si,MesMMXReadBlock
          call    ColorStr6x8
SkipMMXReadMem:
          call    MemSpeedBlockLodsq
          call    MSBgrapf
          mov     bp,6
          jmp     short BuildMemGraph

MMXWriteTest:
          or      ax,ax
          jnz     short SkipMMXWriteMem
          mov     si,MesMMXWriteBlock
          call    ColorStr6x8
SkipMMXWriteMem:
          call    MemSpeedBlockStosq
          call    MSBgrapf
          mov     bp,1
          jmp     short BuildMemGraph

MMXMoveTest:
          or      ax,ax
          jnz     short SkipMMXMoveMem
          mov     si,MesMMXMoveBlock
          call    ColorStr6x8
SkipMMXMoveMem:
          call    MemSpeedBlockMovsq
          call    MSBgrapf
          mov     bp,5

BuildMemGraph:

          call    ColorVerLine
          pop     ax
          inc     ax
          mov     bp,ax

          call    WaitingAndGetCh
          cmp     al,1Bh
          jz      CDErrExit
          cmp     al,0x20
          jz      short SkipMemLodsSpeedTest

          mov     ax,bp
          cmp     ax,250

          jnz     NextTestMemBlock
          jmp     short GoToNextMemTest
SkipMemLodsSpeedTest:

          cmp     byte [NumberMemTest],0
          jnz     short NotReadMemTest
          add     byte [NumberMemTest],2
          jmp     GoToNextMemTest
NotReadMemTest:
          cmp     byte [NumberMemTest],3
          jz      short EndMemTests

GoToNextMemTest:
          inc     byte [NumberMemTest]
          jmp     NextMemTest
EndMemTests:

          mov     si,MesBlockTest
          call    ColorStr6x8
          mov     si,MesZamerMemSpeed
          call    ColorStr6x8
          mov     byte [AllCache],0

          mov     si,ResultsNew
          mov     di,ResCacheSpeedRepl
          sub     cl,cl
NextByteCacheSpeedPrn:
          lodsb
          or      al,al
          jz      NextCacheForSpeed
          inc     byte [AllCache]
          cmp     byte [AllCache],4
          jz      CacheForSpeedNotFound
          push    si
          push    di
          push    cx
          mov     al,[AllCache]
          add     al,48
          mov     ah,[XT_cl1]            ; 1 or 2 KB of L1 don't show in blocks from 4 KB
          dec     ah
          cmp     ah,2
          jae     short XtCacheNumber
          inc     al
XtCacheNumber:
          mov     [NumberCache],al

          push    di
          mov     ax,4
          shl     ax,cl

          cmp     byte [AMDProcessor],1
          jnz     short NotAMDCPUForCorrectL2Cache
          cmp     word [CPUmodel],256*6+3;AMD Duron ?
          jz      short AMDDuronCPUForCorrectL2Cache
          cmp     word [CPUmodel],256*6+7;AMD Duron ?
          jnz     short NotAMDDuronCPUForCorrectL2Cache
AMDDuronCPUForCorrectL2Cache:
          cmp     ax,128
          jnz     short NotAMDDuronCPUForCorrectL2Cache
          mov     al,64
          jmp     short AMDDuronCacheSizeCorrected
NotAMDDuronCPUForCorrectL2Cache:
          cmp     word [CPUmodel],256*6+4;AMD Athlon TBird ?
          jz      short AMDCPUForCorrectL2Cache
          cmp     word [CPUmodel],256*6+6;AMD Athlon Palomino ?
          jnz     short NotAMDCPUForCorrectL2Cache
AMDCPUForCorrectL2Cache:
          cmp     ax,512
          jnz     short NotAMDCPUForCorrectL2Cache
          mov     ax,256
AMDDuronCacheSizeCorrected:
NotAMDCPUForCorrectL2Cache:

          mov     di,CacheSize
          mov     cx,4
          call    BinToAscDec
          call    NZInMes
          pop     si

          call    GetAverageMemBenchForGraphs

          mov     di,NumCacheSpeed
          call    BinToAscDec2
          mov     si,MesChipCache
          mov     al,[NumberCache]
          sub     al,'0'
          xor     ah,ah
          cmp     word [CacheL1],0
          jnz     short XtChipL1
          cmp     byte [CPUclass],3
          jne     short XtLevelOK       ; its caches are not known
          dec     ah
XtChipL1:
          inc     ah
          cmp     word [CacheL2],0
          jz      short XtChipCounted
          inc     ah
          cmp     word [CacheL3],0
          jz      short XtChipCounted
          inc     ah
XtChipCounted:
          cmp     al,ah
          jbe     short XtLevelOK
          mov     si,MesMBCache
XtLevelOK:
          call    ColorStr6x8
          mov     si,MesCacheSpeed
          call    ColorStr6x8
          pop     cx
          pop     di
          pop     si
NextCacheForSpeed:
          add     di,4
          inc     cl
          mov     al,[cs:MemSizePriznak]
          add     al,10
          cmp     cl,al
          jnz     NextByteCacheSpeedPrn
CacheForSpeedNotFound:

          mov     si,ResCacheSpeedRepl
          mov     ax,10
          add     al,[cs:MemSizePriznak]
          shl     ax,2
          add     si,ax
          call    GetAverageMemBenchForGraphs

          mov     di,NumZamerMemSpeedM
          call    BinToAscDec2
          mov     si,MesZamerMemSpeedM
          call    ColorStr6x8

NotTestCache:
          call    XtMemTest
          cmp     al,1Bh
          jz      CDErrExit
MemTestComplite:
ConfigError4:
GoToTestHDD:

          jmp     short SkipMenuInit

HDDTestStart:
          mov     byte [LitingPriznak],7+8
          mov     byte [YposForPrn],3
          mov     byte [NumberHDD],0x30
          mov     byte [NumberCD],0x30
          mov     byte [DefaultDrive],0
          mov     byte [CDROMTest],0
          cmp     byte [BadDownScr],1
          jz      short ClearDownScr
          cmp     byte [CDtested],0
          jz      short CDnotTested
ClearDownScr:
          call    XtHigh
          mov     byte [CDtested],0
CDnotTested:
          call    ClearRightScreen

SkipMenuInit:
                                        ;*******************************************
                                        ;****** Выбор тестируемого драйва **********
                                        ;*******************************************
          cmp     byte [WinNTPres],1
          jz      HDDTestStart01

          cmp     byte [SkipDriveSelect],0
          jnz     HDDTestStart01

          mov     cl,[TotalHDD]
          or      cl,cl
          jnz     short HDDIsFound
          mov     byte [CDROMTest],1
HDDIsFound:
          mov     al,[TotalCD]
          add     al,cl
          jz      HDDTestStart01
          mov     [AllDrives],al
          mov     byte [YposForPrn],6   ;позиция по горизонтали

          call    ClearWindowMesages
          mov     si,MesPressDriveSl
          call    ColorStr6x8

          mov     ax,404
          mov     bx,36
          mov     cx,124
          sub     dh,dh
          mov     dl,[AllDrives]
          shl     dx,3
          add     dx,4*8
          mov     bp,3+8
          call    ColorFrame
          mov     si,MesDriveSelect
          call    ColorStr6x8

NextPrnHDDforWin:
          mov     cl,[TotalHDD]
          cmp     [DefaultDrive],cl
          jz      short EndPrnHDDforWin
          call    PrnMesForWin
          mov     byte [LitingPriznak],3
          call    PrnMesHDDforWin
          inc     byte [DefaultDrive]
          inc     byte [YposForPrn]
          inc     byte [NumberHDD]
          jmp     short NextPrnHDDforWin
EndPrnHDDforWin:
          mov     byte [DefaultDrive],0
NextPrnCDforWin:
          mov     cl,[TotalCD]
          cmp     [DefaultDrive],cl
          jz      short EndPrnCDforWin
          call    PrnMesForWin
          mov     byte [LitingPriznak],3
          call    PrnMesCDforWin
          inc     byte [DefaultDrive]
          inc     byte [YposForPrn]
          inc     byte [NumberCD]
          jmp     short NextPrnCDforWin
EndPrnCDforWin:

          mov     byte [YposForPrn],6   ;позиция по горизонтали
          mov     byte [DefaultDrive],0
          cmp     byte [Method],0
          jz      short FullTestMethodSelect
          mov     byte [Method],0
          jmp     short GotoDetectedSpaceKey
FullTestMethodSelect:
          mov     byte [Method],1
GotoDetectedSpaceKey:
          jmp     DetectedSpaceKey

GetNewKeyForDriveSelection:
          call    GetCh
          cmp     ax,0068h
          jz      short DetectedUpKey
          cmp     ax,0070h
          jz      short DetectedDownKey
          cmp     al,0Dh
          jz      DetectedEnterKey
          cmp     al,1Bh
          jz      short DriveSelectionExit
          cmp     al,0x20
          jz      DetectedSpaceKey
          jmp     short GetNewKeyForDriveSelection
DetectedUpKey:
          cmp     byte [YposForPrn],6   ;позиция по горизонтали
          jz      short GetNewKeyForDriveSelection

          mov     byte [LitingPriznak],3
          call    PrnMesForWin

          cmp     byte [CDROMTest],1
          jz      short RealCDtestUP
          call    PrnMesHDDforWin
          dec     byte [DefaultDrive]
          mov     al,[DefaultDrive]

          call    GoPrnMesHDDforWin

          jmp     GetNewKeyForDriveSelection
DriveSelectionExit:
          call    ClearRightScreen
          jmp     NormalExit

RealCDtestUP:
          call    PrnMesCDforWin
          mov     al,[DefaultDrive]
          or      al,al
          jz      short GoToHDDdrive
          dec     byte [DefaultDrive]
          dec     byte [YposForPrn]
          call    GoPrnMesCDforWin
          jmp     GetNewKeyForDriveSelection

GoToHDDdrive:
          dec     byte [CDROMTest]
          mov     al,[TotalHDD]
          dec     al
          mov     [DefaultDrive],al
          call    GoPrnMesHDDforWin
          jmp     GetNewKeyForDriveSelection

DetectedDownKey:
          mov     al,[AllDrives]
          add     al,6-1                ;позиция по горизонтали -1
          cmp     [YposForPrn],al
          jz      GetNewKeyForDriveSelection
          mov     byte [LitingPriznak],3
          call    PrnMesForWin

          cmp     byte [CDROMTest],1
          jz      short RealCDtest
          mov     al,[DefaultDrive]
          add     al,6                  ;позиция по горизонтали
          mov     [YposForPrn],al

          mov     al,[DefaultDrive]
          add     al,48
          mov     [NumberHDD],al

          call    PrnMesHDDforWin
          mov     byte [LitingPriznak],7+8
          inc     byte [YposForPrn]
          call    PrnMesForWin

          mov     al,[DefaultDrive]
          mov     ah,[TotalHDD]
          dec     ah
          cmp     ah,al
          jz      short GoToCDdrive
          inc     al

          mov     [DefaultDrive],al
          add     al,48
          mov     [NumberHDD],al
          call    PrnMesHDDforWin
          jmp     GetNewKeyForDriveSelection
GoToCDdrive:
          xor     al,al
          mov     [DefaultDrive],al

          inc     byte [CDROMTest]
          mov     byte [NumberCD],48
          call    PrnMesCDforWin
          jmp     GetNewKeyForDriveSelection
RealCDtest:
          mov     al,[DefaultDrive]
          add     al,48
          mov     [NumberCD],al

          call    PrnMesCDforWin
          inc     byte [DefaultDrive]
          inc     byte [YposForPrn]
          call    GoPrnMesCDforWin
          jmp     GetNewKeyForDriveSelection

DetectedSpaceKey:
          mov     si,NumFastFullTest
          mov     al,[AllDrives]
          mov     [si+2],al
          add     byte [si+2],6+1       ;позиция по горизонтали +1
          call    ColorStr6x8
          cmp     byte [Method],0
          jnz     short NotFullMethod
          mov     byte [Method],1
          mov     si,MesFullTest
          call    ColorStr6x8
          jmp     GetNewKeyForDriveSelection
NotFullMethod:
          mov     byte [Method],0
          mov     si,MesFastTest
          call    ColorStr6x8
          jmp     GetNewKeyForDriveSelection

DetectedEnterKey:
          cmp     byte [CDROMTest],1
          jz      GoToTestCDROM

                                        ;****************************************************
                                        ;*************      Тест винчестера       ***********
                                        ;****************************************************
HDDTestStart01:

          mov     byte [SkipDriveSelect],0
          mov     ax,8+1
          mov     bx,421-26+2+DRVGAP
          mov     dx,64-3
          mov     cx,358-3
          sub     bp,bp
          call    Rectangle
          cmp     byte [PCXcreated],0
          jz      short NoPcxCreated
          call    ClearDownScreen
NoPcxCreated:

          call    ClearRightScreen
          call    ClearWindowMesages
          cmp     byte [WinNTPres],1
          jz      NormalExit
          mov     si,MesESC
          call    ColorStr6x8
          xor     ax,ax
          mov     [TotalUnstab],ax
          mov     [TotalError],ax

          mov     al,[TotalHDD]         ; А вобще то есть винчестер ?
          or      al,al
          jnz     short HardDrivePresent
          call    ClearWindowMesages
          jmp     NormalExit            ; Если винта нет - скип его тест
HardDrivePresent:
          cmp     [DefaultDrive],al
          jb      short HardDrivePresentGoToTest
          mov     byte [DefaultDrive],0
HardDrivePresentGoToTest:
          mov     al,[DefaultDrive]
          add     al,48
          mov     [HDDNum],al
          call    PrnBaseCompareWindow
          mov     si,MesHDDTest
          call    XtBarStr
          mov     byte [SkaleProc],ForSkaleProc
          mov     si,MesTesting
          mov     word [si+1],3503h
          call    XtBarStr
          call    PrintSravnenieHDD

          mov     byte [HDDTestComplite],0

          call    HardDriveTest

          cmp     byte [Method],1
          jz      short CompliteFullTestHDD
          mov     word [NumFullTestHDD],0x4448
          call    PrnFFullTest
          jz      HDDTestStart01
CompliteFullTestHDD:

          jmp     CDNormalExit
                                        ;************************************************
                                        ;*********     Тест CD-ROM               ********
                                        ;************************************************
GoToTestCDROM:
          mov     byte [SkipDriveSelect],0
          call    XtLow
          mov     si,MesESC
          call    ColorStr6x8
          call    ClearRightScreen
          mov     byte [CDtested],1
          cmp     byte [DetSMARTdrv],1
          jnz     short SMartDRVNot2
          mov     ax,4A10h
          mov     bx,2
          int     2Fh
SMartDRVNot2:
          xor     eax,eax
          mov     [TotalResultSpeedL],eax
          mov     [TotalResultSpeedH],eax
          mov     [HorKoord],ax
          mov     [TotalUnstab],ax
          mov     [TotalError],ax

          mov     word [SectorsRead],248
          mov     di,NumTotalUnstab
          mov     cx,3
          call    BinToAscDec
          call    NZInMes
          mov     di,NumTotalError
          xor     ax,ax
          call    BinToAscDec
          call    NZInMes
          call    ClearRightScreen

          mov     ax,1500h
          xor     bx,bx
          int     2Fh
          mov     [KolihCDROM],bl
          mov     [ForvCDROM],cl
          mov     al,[DefaultDrive]
          cmp     al,bl
          jae     short CDDriveOk
          add     [ForvCDROM],al
          jmp     short CDDriveOk1
CDDriveOk:
          mov     byte [DefaultDrive],0
CDDriveOk1:

          call    Setka
          mov     si,MesCDROM
          mov     al,[DefaultDrive]
          add     al,48
          mov     [NumCDROM],al
          call    ReadyDrive
          call    ReadVTOC

          mov     si,CDResBuff
          mov     al,10*4
          mul     byte [DefaultDrive]
          add     si,ax
          mov     eax,[AllSectorCDROM]
          mov     [si],eax
          cmp     byte [Method],0
          mov     byte [si+20],1
          jz      short CDTestedInFastMode
          mov     byte [si+20],2
CDTestedInFastMode:

          cmp     eax,298
          jb      VTOCError
          movzx   ebx,word [SectorSize]
          cmp     bx,2048
          jnz     VTOCError

          mov     eax,234249436         ;Для калибровки CDROM Speed
          movzx   ebx,word [SectorsRead]
          mul     ebx
          mov     [BasicDivadeL],eax
          mov     [BasicDivadeH],edx

          mov     ax,312
          mov     bx,282
          mov     cx,300
          mov     dx,26
          mov     bp,3+8
          call    ColorFrame
          mov     ax,564
          mov     cx,dx
          call    ColorVerLine
          cmp     byte [Method],0
          mov     si,MesFullMethod
          jnz     short FullMethod
          mov     si,MesSmartMethod
FullMethod:
          call    ColorStr6x8
                                        ;******************   Вычисление масштаба   ****************

          mov     si,MesCheckReadSpeed
          call    ColorStr6x8
          mov     dword [TekSectorCDROM],16

RepeatSpinUp:
          sub     eax,eax
          mov     [MaxResultSpeed],eax
          mov     cx,3
NextDetectSpinUp:
          push    cx
          call    ZamerCDROMSpeed
          mov     ebx,[MaxResultSpeed]
          cmp     ebx,eax
          jae     short NormalMaxSpinUp
          mov     [MaxResultSpeed],eax
NormalMaxSpinUp:

          movzx   ecx,word [SectorsRead]
          add     [TekSectorCDROM],ecx
          pop     cx
          loop    NextDetectSpinUp

          sub     eax,eax
          mov     [MaxResultSpeedSecond],eax
          mov     cx,3
NextDetectSpinUpSecond:
          push    cx
          call    ZamerCDROMSpeed
          mov     ebx,[MaxResultSpeedSecond]
          cmp     ebx,eax
          jae     short NormalMaxSpinUpSecond
          mov     [MaxResultSpeedSecond],eax
NormalMaxSpinUpSecond:

          movzx   ecx,word [SectorsRead]
          add     [TekSectorCDROM],ecx
          pop     cx
          loop    NextDetectSpinUpSecond

          mov     eax,[MaxResultSpeed]
          mov     ebx,100
          mul     ebx
          sub     edx,edx
          div     dword [MaxResultSpeedSecond]
          cmp     al,98                 ; Если разница более 2% - продолжаем раскрутку.
          jb      short RepeatSpinUp

          mov     eax,[MaxResultSpeedSecond]
          mov     [MaxResSpeedMashtab],eax

          call    MastabSpeedCDROM
          mov     [DivMastabCDROM],ebx

                                        ;***********  Инициализация переменных CDROM Test  ************

          xor     eax,eax
          mov     [TekuhPointVert],ax
          mov     [OldTekuhPointVert],ax
          mov     [KolihProhodov],eax
          mov     [MaxResultSpeed],eax
          mov     [MaxResultSpeedTek],eax
          mov     [HorKoord],ax
          mov     [TekSectorCDROMfast],eax
          mov     [TekSectorCDROM],eax
          mov     [OsnovnDivade],eax
          mov     [CDtestSkipped],al

          cmp     byte [WinPres],1
          jnz     short WindowsNotPresents
          mov     al,10h
WindowsNotPresents:
          mov     [TekSectorCDROM],eax

          cmp     byte [Method],0
          jnz     short NoFastTest
          mov     ebx,18600
          cmp     [AllSectorCDROM],ebx
          jbe     short TestInposeble
          mov     eax,[AllSectorCDROM]
          sub     eax,ebx
          push    eax
          mov     ebx,8
          xor     edx,edx
          div     ebx
          pop     eax
          sub     eax,edx
          mov     [TekSectorCDROM],eax
          jmp     short NoFastTest
TestInposeble:
          mov     byte [Method],1
NoFastTest:
          mov     eax,[AllSectorCDROM]

          push    eax
          mov     cx,6
          mov     di,NumSectorCDROM
          call    BinToAscDecH
          call    NZInMes
          mov     ebx,298
          xor     edx,edx
          div     ebx
          mov     [OsnovnDivade],eax
          movzx   ebx,word [SectorSize]
          pop     eax

          mul     ebx
          shr     eax,20
          mov     cx,4
          mov     di,NumAllTotalRead
          call    BinToAscDecH
          call    NZInMes
          mov     ax,318
          mov     bx,287
          mov     cx,238
          mov     dx,18
          sub     bp,bp
          call    Rectangle
          mov     si,MesCDROM
          call    ColorStr6x8
          mov     si,MesCDROMunstab
          call    ColorStr6x8
          mov     si,MesSectorAllSec
          call    ColorStr6x8
          mov     si,MesFrom
          call    ColorStr6x8
          mov     si,MesSectorAllRead
          call    ColorStr6x8

          cmp     byte [Method],1
          jnz     short NoFullCDTest
          call    PrnBaseCompareWindow
          mov     si,MesCDTest
          call    XtBarStr

          mov     byte [SkaleProc],ForSkaleProc
          call    PrintSravnenieCD
          mov     si,MesTesting
          mov     word [si+1],3503h
          call    XtBarStr
NoFullCDTest:
                                        ;***********  Начало тестирования поверхности *********
          cmp     byte [DetSMARTdrv],1
          jnz     short SMartDRVNot1
          mov     ax,4A10h
          mov     bx,2
          int     2Fh
SMartDRVNot1:
          xor     eax,eax
          mov     [KolihProhodov],eax
          mov     [OldTekuhPointVert],ax

          call    SeekToSector0

NextCDBlockRead:
          call    ZamerCDROMSpeed
          cmp     eax,19660800
          jb      short NormalResCDread
          mov     eax,307200
NormalResCDread:

          mov     [RealResultSpeed],eax
          inc     dword [KolihProhodov]

          mov     ebx,[MaxResultSpeed]
          cmp     ebx,eax
          jb      short NormalMaxResultSpeed
          mov     eax,ebx
NormalMaxResultSpeed:
          mov     [MaxResultSpeed],eax
          push    eax
          mov     ebx,100
          xor     edx,edx
          div     ebx
          mov     di,NumMaxReadSpeedCD
          mov     cx,5
          call    BinToAscDecH
          call    NZInMes
          pop     eax
          mov     ebx,150
          xor     edx,edx
          div     ebx
          mov     cx,3
          mov     di,NumMaxXspeed
          call    BinToAscDec2

          mov     eax,[BasicDivadeG]

          add     [TotalResultSpeedL],eax
          adc     dword [TotalResultSpeedH],0
          mov     eax,[TotalResultSpeedL]
          mov     edx,[TotalResultSpeedH]
          div     dword [KolihProhodov]

          mov     ebx,[BasicDivadeL]
          mov     edx,[BasicDivadeH]
          xchg    eax,ebx
          div     ebx

          mov     [TekushSpeedCDROM],eax
          cmp     dword [TekSectorCDROM],305152
          ja      short SizeMore
          mov     [TekushSpeedCDGrp],eax
SizeMore:

          push    eax
          xor     edx,edx
          mov     ebx,100
          div     ebx
          mov     cx,5
          mov     di,NumReadSpeedCDROM
          call    BinToAscDecH
          call    NZInMes
          pop     eax

          mov     ebx,150
          xor     edx,edx
          div     ebx
          mov     cx,3
          mov     di,NumXspeed
          call    BinToAscDec2

          mov     si,MesReadSpeedCDROM
          call    ColorStr6x8

          call    GrafikCDROM

          mov     ax,[TekuhPointVert]
          mov     [OldTekuhPointVert],ax
          cmp     byte [ErrorRead],20
          jz      CDErrExit
          call    WaitingAndGetCh
          cmp     al,1Bh
          jz      CDErrExit
          cmp     al,0x20
          jnz     short NotStopTestCDROM
          mov     ax,5B03h
          call    CursorPos
          mov     si,MesCDSkipped
          call    ColorStr6x8
          cmp     byte [Method],0
          jz      short FastCDTestRuning
          mov     ax,0335h
          call    CursorPos
          mov     si,MesCDSkipped
          call    ColorStr6x8
          mov     byte [CDtestSkipped],1
FastCDTestRuning:
          jmp     short CDTestWasSkipped

NotStopTestCDROM:
          call    PrnTekSector
          mov     eax,[TekSectorCDROMfast]
          movzx   ebx,word [SectorsRead]
          add     eax,ebx
          mov     [TekSectorCDROMfast],eax
          mov     eax,[TekSectorCDROM]
          movzx   ebx,word [SectorsRead]
          add     eax,ebx
          mov     [TekSectorCDROM],eax
          add     eax,ebx
          cmp     eax,[AllSectorCDROM]
          jb      NextCDBlockRead

          mov     si,CDResBuff
          mov     cl,[DefaultDrive]
          cmp     cl,3
          ja      short CDTestWasSkipped
          mov     al,10*4
          mul     cl
          add     si,ax
          mov     eax,[TekushSpeedCDROM]
          mov     [si+4],eax
          mov     eax,[MaxResultSpeed]
          mov     [si+8],eax
          mov     ax,[TotalUnstab]
          inc     ax
          mov     [si+12],ax
          mov     ax,[TotalError]
          mov     [si+14],ax

CDTestWasSkipped:
          mov     eax,[AllSectorCDROM]
          mov     [TekSectorCDROM],eax
          call    PrnTekSector
          call    MastabSpeedCDROM

                                        ;************* Тест CDROM RandomAccessTime **************

          cmp     byte [Method],0
          jz      DetectFastTestForRandomAccessTime

          mov     ax,318
          mov     bx,287
          mov     cx,238
          mov     dx,18
          sub     bp,bp
          call    Rectangle
          mov     si,MesSectorAllSec
          call    ColorStr6x8
          call    SetRnd

          mov     word [SectorsRead],1
          mov     dword [BasicDivadeL],12;Для калибровки CDROM Seek
          xor     eax,eax
          mov     [KolihProhodov],eax
          mov     [TotalResultSpeedL],eax
          mov     [TotalResultSpeedH],eax
          mov     [TekushSeekCDROM],eax

          mov     bx,6*8-8
          mov     ax,53*6
          mov     cx,36*6
          mov     dx,8+8
          sub     bp,bp
          call    Rectangle
          mov     si,MesRandAccessCDROM
          call    ColorStr6x8
          call    Setka

          cmp     byte [CDtestSkipped],1
          jz      short SkipRefreshCDres
          mov     si,MesCDROM
          call    ColorStr6x8
          mov     byte [NumTotalUnstab],0
          mov     si,MesReadSpeedCDROM
          call    ColorStr6x8
SkipRefreshCDres:
          call    MastabSpeedCDROM
          mov     byte [NumSkipTekSectorCDROML],0
          call    SeekToSector0

NextCDSectorSeekForRandomAccessTime:

          mov     eax,[AllSectorCDROM]
          dec     eax
          call    Rnd
          mov     [TekSectorCDROM],eax
          call    ZamerCDROMRandomAccessTime
          inc     dword [KolihProhodov]
          add     [TotalResultSpeedL],eax
          adc     dword [TotalResultSpeedH],0

          mov     eax,[TotalResultSpeedL]
          mov     edx,[TotalResultSpeedH]
          div     dword [KolihProhodov]
          xor     edx,edx
          div     dword [BasicDivadeL]

          mov     [TekushSeekCDROM],eax
          mov     cx,3
          mov     di,NumRndSeekTestCDROMH
          call    BinToAscDec2
          mov     si,NumRndSeekTestCDROM
          call    ColorStr6x8

          call    WaitingAndGetCh
          cmp     al,1Bh
          jz      CDErrExit
          cmp     al,0x20
          jnz     short NotStopTestCDROMForRandomAccessTime
          mov     ax,4E05h
          call    CursorPos
          mov     si,MesCDSkipped
          call    ColorStr6x8
          jmp     SkipTestCDROMForRandomAccessTime
NotStopTestCDROMForRandomAccessTime:
          cmp     dword [KolihProhodov],192
          jnz     NextCDSectorSeekForRandomAccessTime
          mov     si,CDResBuff
          mov     cl,[DefaultDrive]
          cmp     cl,3
          ja      short CDTestRandomAccessWasSkipped
          mov     al,10*4
          mul     cl
          add     si,ax
          mov     eax,[TekushSeekCDROM]
          mov     [si+25],eax
CDTestRandomAccessWasSkipped:

                                        ;********** Тест CDROM 1/3 Seek Time *****************

SkipTestCDROMForRandomAccessTime:

          xor     eax,eax
          mov     [KolihProhodov],eax
          mov     [TotalResultSpeedL],eax
          mov     [TotalResultSpeedH],eax
          mov     [TekSectorCDROM],eax
          mov     [TekushSeekCDROM],eax
          mov     eax,[AllSectorCDROM]
          mov     ebx,3
          sub     edx,edx
          div     ebx
          mov     [TekSectorCDROML],eax
          mov     eax,144
          add     [TekSectorCDROML],eax
          mov     [TekSectorCDROMH],eax

          mov     si,Mes13SeekCDROM
          call    ColorStr6x8
          mov     byte [NumSkipTekSectorCDROML],32

          call    SeekToSector0

NextCDSectorFor13SeekTime:

          call    ZamerCDROMSeek

          inc     dword [KolihProhodov]
          add     [TotalResultSpeedL],eax
          adc     dword [TotalResultSpeedH],0
          dec     dword [TekSectorCDROML]
          dec     dword [TekSectorCDROMH]
          mov     eax,[TotalResultSpeedL]
          mov     edx,[TotalResultSpeedH]
          div     dword [KolihProhodov]
          xor     edx,edx
          div     dword [BasicDivadeL]

          mov     [TekushSeekCDROM],eax
          mov     cx,3
          mov     di,Num13SeekTestCDROMH
          call    BinToAscDec2
          mov     si,Num13SeekTestCDROM
          call    ColorStr6x8

          call    WaitingAndGetCh
          cmp     al,1Bh
          jz      CDErrExit
          cmp     al,0x20
          jnz     short NotStopTestCDROMFor13SeekTime
          mov     ax,4E06h
          call    CursorPos
          mov     si,MesCDSkipped
          call    ColorStr6x8
          call    Setka
          jmp     SkipTestCDROMFor13SeekTime
NotStopTestCDROMFor13SeekTime:
          cmp     dword [KolihProhodov],64
          jnz     NextCDSectorFor13SeekTime

          mov     si,CDResBuff
          mov     cl,[DefaultDrive]
          cmp     cl,3
          ja      short CDTest13SeekWasSkipped
          mov     al,10*4
          mul     cl
          add     si,ax
          mov     eax,[TekushSeekCDROM]
          mov     [si+29],eax
CDTest13SeekWasSkipped:

                                        ;********* Тест CDROM Full Seek Time ****************

SkipTestCDROMFor13SeekTime:

          mov     ax,4A10h
          mov     bx,2
          int     2Fh

          xor     eax,eax
          mov     [KolihProhodov],eax
          mov     [TotalResultSpeedL],eax
          mov     [TotalResultSpeedH],eax
          mov     [TekSectorCDROM],eax
          mov     [TekushSeekCDROM],eax

          mov     eax,[AllSectorCDROM]
          mov     [TekSectorCDROML],eax

          mov     dword [TekSectorCDROMH],144-64

          mov     si,MesFullSeekCDROM
          call    ColorStr6x8

          call    SeekToSector0

NextCDSectorForFullSeekTime:

          call    ZamerCDROMSeek

          inc     dword [KolihProhodov]
          add     [TotalResultSpeedL],eax
          adc     dword [TotalResultSpeedH],0
          mov     ebx,512
          dec     dword [TekSectorCDROML]
          dec     dword [TekSectorCDROMH]
          mov     eax,[TotalResultSpeedL]
          mov     edx,[TotalResultSpeedH]
          div     dword [KolihProhodov]
          xor     edx,edx
          div     dword [BasicDivadeL]

          mov     [TekushSeekCDROM],eax
          mov     cx,3
          mov     di,NumFullSeekTestCDROMH
          call    BinToAscDec2
          mov     si,NumFullSeekTestCDROM
          call    ColorStr6x8

          call    WaitingAndGetCh
          cmp     al,1Bh
          jz      CDErrExit
          cmp     al,0x20
          jnz     short NotStopTestCDROMForFullSeekTime
          mov     ax,4E07h
          call    CursorPos
          mov     si,MesCDSkipped
          call    ColorStr6x8
          call    Setka
          jmp     short SkipTestCDROMForFullSeekTime
NotStopTestCDROMForFullSeekTime:
          cmp     dword [KolihProhodov],64
          jnz     NextCDSectorForFullSeekTime

          mov     si,CDResBuff
          mov     cl,[DefaultDrive]
          cmp     cl,3
          ja      short CDTestFullSeekWasSkipped
          mov     al,10*4
          mul     cl
          add     si,ax
          mov     eax,[TekushSeekCDROM]
          mov     [si+33],eax
CDTestFullSeekWasSkipped:

SkipTestCDROMForFullSeekTime:
DetectFastTestForRandomAccessTime:

                                        ;*********** Тест позиционирования CDROM **********
SeekTestCDROM:

          call    SeekToSector0

          cmp     byte [DetSMARTdrv],1
          jnz     short SMartDRVNot3
          mov     ax,4A10h
          mov     bx,2
          int     2Fh
SMartDRVNot3:
          cmp     byte [Method],0
          jnz     short DetectFullTest
          call    ClearWindowMesages
          mov     word [NumFullTestHDD],0x4320
          call    PrnFFullTest
          jz      GoToTestCDROM
          jmp     CDNormalExit

DetectFullTest:
          cmp     dword [AllSectorCDROM],305152
          jae     short SizeOk
          mov     si,InposibleCDTEST
          call    ColorStr6x8
          mov     si,SmallCD
          call    ColorStr6x8
          jmp     CDNormalExit

SizeOk:   cmp     word [TotalError],1
          ja      short ErrorCDROM
          cmp     word [TotalUnstab],6
          jbe     short NoErrorCDROM
ErrorCDROM:
          mov     si,InposibleCDTEST
          call    ColorStr6x8
          mov     si,ErrorCD
          call    ColorStr6x8
          jmp     CDNormalExit
NoErrorCDROM:
          mov     word [SectorsRead],1
          xor     eax,eax
          mov     [KolihProhodov],eax
          mov     [HorKoord],ax
          mov     dword [BasicDivadeL],12;Для калибровки CDROM Seek
          mov     ax,318
          mov     bx,287
          mov     cx,238
          mov     dx,18
          sub     bp,bp
          call    Rectangle
          mov     si,MesCheckAccessTime
          call    ColorStr6x8
                                        ;******* Вычисление масштаба CDROM Seek ***********
          xor     eax,eax
          mov     [TekSectorCDROML],eax
          mov     [TotalResultSpeedL],eax
          mov     [TotalResultSpeedH],eax
          mov     [TekushSeekCDROM],eax
          mov     dword [TekSectorCDROML],512
          mov     eax,305152
          mov     [TekSectorCDROMH],eax
NextCDSectorForZamer:
          call    ZamerCDROMSeekForMashtab
          mov     [RealResultSpeed],eax
          inc     dword [KolihProhodov]
          add     [TotalResultSpeedL],eax
          adc     dword [TotalResultSpeedH],0
          mov     eax,512
          add     [TekSectorCDROML],eax
          sub     [TekSectorCDROMH],eax
          cmp     dword [KolihProhodov],8
          jnz     short NextCDSectorForZamer

          mov     eax,[TotalResultSpeedL]
          mov     edx,[TotalResultSpeedH]
          div     dword [KolihProhodov]

          mov     ebx,500
          sub     edx,edx
          div     ebx
          mov     ebx,10
          sub     edx,edx
          div     ebx
          mul     ebx
          add     eax,ebx
          mov     si,ax
          mov     ebx,312
          mul     ebx
          mov     ebx,100
          sub     edx,edx
          div     ebx
          mov     ebx,eax
GoToSeekTestCDROM:
          mov     [ResultSeekMashtab],si
          mov     [DivMastabCDROM],ebx
          call    GetSeekMashtab

                                        ;**********  Начало тестирования CDROM Seek ***********
          cmp     byte [DetSMARTdrv],1
          jnz     short SMartDRVNot6
          mov     ax,4A10h
          mov     bx,2
          int     2Fh
SMartDRVNot6:
          mov     ax,318
          mov     bx,287
          mov     cx,238
          mov     dx,18
          sub     bp,bp
          call    Rectangle

          mov     si,MesMs
          call    ColorStr6x8
          mov     si,MesSectorAllSec
          call    ColorStr6x8
          call    MastabSpeedCDROM
          mov     si,MesSeekTestCDROM
          call    ColorStr6x8

          xor     eax,eax
          mov     [KolihProhodov],eax
          mov     [TotalResultSpeedL],eax
          mov     [TotalResultSpeedH],eax
          mov     eax,152576
          mov     [TekSectorCDROML],eax
          mov     [TekSectorCDROMH],eax
          mov     word [CDROMSeekColor],4+8
NextCDSectorSeek:
          call    ZamerCDROMSeek

          mov     [RealResultSpeed],eax
          inc     dword [KolihProhodov]
          add     [TotalResultSpeedL],eax
          adc     dword [TotalResultSpeedH],0
          mov     eax,[TotalResultSpeedL]
          mov     edx,[TotalResultSpeedH]
          div     dword [KolihProhodov]
          xor     edx,edx
          div     dword [BasicDivadeL]

          mov     [TekushSeekCDROM],eax
          mov     cx,3
          mov     di,NumSeekTestCDROMH
          call    BinToAscDec2
          mov     si,NumSeekTestCDROM
          call    ColorStr6x8

          call    GrafikCDROMSeek

          mov     ax,[TekuhPointVert]
          mov     [OldTekuhPointVert],ax
          call    WaitingAndGetCh
          cmp     al,1Bh
          jz      CDErrExit
          cmp     al,0x20
          jnz     short NotStopTestCDROMSeek
          mov     ax,4E08h
          call    CursorPos
          mov     si,MesCDSkipped
          call    ColorStr6x8
          mov     ax,0335h
          call    CursorPos
          mov     si,MesCDSkipped
          call    ColorStr6x8
          mov     byte [CDtestSkipped],1
          call    Setka
          mov     byte [CDtestSkipped],1
          jmp     short SkipTestCDROMSeek
NotStopTestCDROMSeek:
          mov     eax,512
          sub     [TekSectorCDROML],eax
          add     [TekSectorCDROMH],eax
          cmp     dword [KolihProhodov],299
          jnz     NextCDSectorSeek

          mov     si,CDResBuff
          mov     cl,[DefaultDrive]
          cmp     cl,3
          ja      short SkipTestCDROMSeek
          mov     al,10*4
          mul     cl
          add     si,ax
          mov     eax,[TekushSeekCDROM]
          mov     [si+16],eax

SkipTestCDROMSeek:

                                        ;******** Обработка результатов тестирования CDROM *********

          call    MastabSpeedCDROM
          mov     si,[ResultSeekMashtab]
          call    GetSeekMashtab

          cmp     byte [CDtestSkipped],1
          jz      short SkipCDcompareRes
          mov     eax,[TekushSpeedCDGrp]
          mov     ebx,786
          mul     ebx
          div     dword [TekushSeekCDROM]

          mov     si,CDResBuff
          mov     cl,[DefaultDrive]
          cmp     cl,3
          ja      short SkipGetCDIndex
          push    eax
          mov     al,10*4
          mul     cl
          add     si,ax
          pop     eax
          mov     [si+21],eax
SkipGetCDIndex:

          mov     di,NumHDDSpeedH
          mov     cx,4
          call    BinToAscDec2
          xor     edx,edx
          mov     ebx,100               ;Два знака после запятой
          div     ebx
          or      eax,eax
          jnz     short NotZeroInCDspeed
          inc     eax
NotZeroInCDspeed:
          call    Skale
          mov     [CompareGraph],ax
          call    PrnCompareWindow
          mov     si,NumHDDSpeed
          call    XtBarStr
          mov     si,MesCDTest
          call    XtBarStr
          call    PrintSravnenieCD
SkipCDcompareRes:

          jmp     CDNormalExit
                                        ;*********************************************************
                                        ;******       Завершение работы программы        *********
                                        ;*********************************************************
CDNormalExit:
          call    ClearWindowMesages
          mov     si,MesTestComplete
          call    ColorStr6x8

          jmp     short NormalExit
VTOCError:
          call    ClearWindowMesages
          mov     si,MesVTOCErr
          call    ColorStr6x8
          jmp     short NormalExit
NoExit:
          call    GetCh
CDErrExit:
          call    ClearWindowMesages
          mov     si,MesTestCancel
          call    ColorStr6x8

NormalExit:
          call    ClearWindowMesages2
          cmp     byte [CreatePCX],1
          mov     si,MesPressR
          jz      short CreatePCXforMes
          cmp     byte [CreateREP],1
          jnz     short NotCreatePCXforMes
CreatePCXforMes:
          mov     si,MesPressAnyKey
NotCreatePCXforMes:
          call    ColorStr6x8

NewCheckKey:
          call    ClearWindowMesages3

          mov     al,[PCICounter]
          or      al,[ISAPnPCounter]
          jz      short GoToDetectPressM
          mov     si,MesPressIM
          cmp     byte [NumberDIMMModules],0
          jnz     short GoToPrnPressKeyMes
          cmp     byte [ErrConfig],0
          jz      short GoToPrnPressKeyMes
          mov     al,[PCICounter]
          or      al,[ISAPnPCounter]
          jz      short OnlyExitToPrn
          mov     si,MesPressI
          jmp     short GoToPrnPressKeyMes
GoToDetectPressM:
          mov     si,MesPressM
          cmp     byte [NumberDIMMModules],0
          jnz     short GoToPrnPressKeyMes
          cmp     byte [ErrConfig],0
          jz      short GoToPrnPressKeyMes
OnlyExitToPrn:
          mov     si,MesPressEsc

GoToPrnPressKeyMes:
          call    ColorStr6x8

GoToWaitPressM:
          call    GetCh
          cmp     ax,0120h              ; space
          jz      HDDTestStart
          cmp     al,1Bh
          jz      PcxAndRepCreatedInComandLine
          or      al,32
          cmp     ax,016dh              ; m or M
          jz      short GetMemoryInfo
          cmp     ax,0169h              ; i or I
          jz      GetPCIListReport
          cmp     ax,0171h              ; q or Q
          jnz     short NotQRKey
          call    ShowQR
          jmp     NewCheckKey
NotQRKey:
          cmp     byte [CreatePCX],1
          jz      short CanNotWaitPresP
CanNotWaitPresP:
          cmp     byte [CreateREP],1
          jz      short CanNotWaitPresR
          cmp     ax,0172h              ; r or R
          jz      short GoToCreateREP
CanNotWaitPresR:
ToNewCheckKey:
          jmp     NewCheckKey

GetMemoryInfo:
          cmp     byte [NumberDIMMModules],0
          jnz     short GoToPrintMemMap
          cmp     byte [ErrConfig],0
          jnz     short ToNewCheckKey
GoToPrintMemMap:
          call    XtLowMes
          call    PrintMemMap
          mov     byte [BadDownScr],1
          jmp     NewCheckKey
GetPCIListReport:
          mov     bl,[PCICounter]
          or      bl,[ISAPnPCounter]
          jz      short ToNewCheckKey
          call    XtLowMes
          call    PCIList
          mov     byte [BadDownScr],1
          jmp     short ToNewCheckKey
CreateREPDone:

          call    ClearWindowMesages
          mov     si,MesReportOK
          call    ColorStr6x8
NotClearIfErr:

          cmp     byte [CreateQuickREP],1
          jz      Exit
          cmp     byte [CreatePCX],1    ; files asked for on the command line are
          jz      short ReportAskExit   ; written when leaving, not from the menu
          cmp     byte [CreateREP],1
          jz      short ReportAskExit
          mov     si,MesPressR          ; back to the choice of reports
          call    ColorStr6x8
          jmp     NewCheckKey
ReportAskExit:
          mov     si,MesPressSpace
          call    ColorStr6x8
WaitNextSimvolForMenu:
          call    GetCh
          cmp     al,1Bh
          jz      Exit
          cmp     ax,0120h              ; space
          jnz     short WaitNextSimvolForMenu
          jmp     HDDTestStart

MakeQuickREP:
          jmp     GoToCreateReport

GoToCreateREP:

          call    ClearWindowMesages
          mov     si,MesPressC
          call    ColorStr6x8

WaitNextSymbForRep:
          call    GetCh
          cmp     al,0Dh                ; enter
          jz      short GoToCreateReport
          cmp     al,1Bh                ;Esc
          jz      short GoToCreateReport

          or      al,32
          cmp     ax,0163h              ; c or C
          jnz     short NoAddComments
          call    ClearWindowMesages
          mov     si,MesMax36Chars
          call    ColorStr6x8
          mov     byte [NumMaxChars],36
          call    AddCommentsToReport
          mov     si,NumCommentsBuf
          mov     di,NumComments
          mov     cx,36
          cld
          rep movsb

          jmp     short WaitNextSymbForRep
NoAddComments:
          cmp     ax,0173h              ; s or S
          jnz     short WaitNextSymbForRep
          call    ClearWindowMesages
          mov     si,MesMax8Chars
          call    ColorStr6x8
          mov     byte [NumMaxChars],8
          call    AddCommentsToReport
          cmp     byte [CommentsEndKey],0Dh
          jnz     short EndCreateAndCheckFName     ; Esc: no name, and back to the choice
          mov     si,NumCommentsBuf
          cmp     byte [si],20h         ; nothing typed
          jz      short EndCreateAndCheckFName
          mov     di,NumFileName
          mov     dword [di],0x20202020
          mov     dword [di+4],0x20202020
          mov     cx,8
          cld
NextSymbolFNameCheck:
          lodsb
          or      al,al
          jz      short GoToCreateReport
          cmp     al,0x20
          jz      short GoToCreateReport
          stosb
          dec     cx
          jnz     short NextSymbolFNameCheck
          jmp     short GoToCreateReport           ; a name: save at once
EndCreateAndCheckFName:
          jmp     WaitNextSymbForRep

GoToCreateReport:
          mov     bp,1
NextOpenReportFileTest:
          mov     ax,bp
          mov     cx,2
          mov     di,NumReportFileName
          call    BinToAscDec
          mov     ax,bp
          mov     di,NumPCXFileName
          call    BinToAscDec

          cmp     byte [NumFileName],0
          jz      FileNameNotSet
          mov     si,NumFileName
          mov     di,AutoPCXFileName
          mov     cx,8
          cld
          rep movsb
          mov     si,NumFileName
          mov     di,AutoReportFileName
          mov     cx,8
          cld
          rep movsb
                                        ;AutoPCXFileName    DB 'sstimg'
                                        ;NumPCXFileName     DB 2 DUP(0),'.pcx',0
                                        ;AutoReportFileName DB 'sstrep'
                                        ;NumReportFileName  DB 2 DUP(0),'.txt',0

FileNameNotSet:

          mov     dx,AutoReportFileName
          mov     ax,3D02h
          int     21h
          jc      short ReportFileNotFound
          mov     bx,ax
          mov     ah,3Eh
          int     21h
          jmp     short FaundReportFile
ReportFileNotFound:

          cmp     byte [CreateQuickREP],1
          jz      short AllReportFileNotFound

          mov     dx,AutoPCXFileName
          mov     ax,3D02h
          int     21h
          jc      short AllReportFileNotFound
          mov     bx,ax
          mov     ah,3Eh
          int     21h

FaundReportFile:

          inc     bp
          cmp     bp,100
          jz      short PCXReportFileErr
          jmp     short NextOpenReportFileTest
AllReportFileNotFound:
          mov     dx,AutoReportFileName
          mov     ax,3C00h              ; Попробовать создать файл отчета
          xor     cx,cx                 ; с указанным именем ( проводками)
          int     21h
          mov     [FileHandleREP],ax
          jc      short TXTReportFileErr
          mov     dx,AutoReportFileName
          mov     [FileNameREP],dx
          call    GetTimeForReport
          call    CreateReportFile
          jc      short TXTReportFileErr

          cmp     byte [CreateQuickREP],1
          jz      CreateREPDone

          mov     dx,AutoPCXFileName
          mov     ax,3C00h              ; Попробовать создать PCX файл
          xor     cx,cx
          int     21h
          mov     [FileHandle],ax
          jc      short PCXReportFileErr
          mov     dx,AutoPCXFileName
          mov     [FileName],dx
          call    GetTimeForReport
          call    ClearWindowMesages2
          mov     si,NumComments
          cmp     byte [si+2],0
          jz      NoComentsInRep
          push    si
          mov     si,MesComments
          call    ColorStr6x8
          pop     si
          call    ColorStr6x8
NoComentsInRep:

          call    CreatePCXfile

          jnc     CreateREPDone

PCXReportFileErr:
          call    ClearWindowMesages
          mov     si,MesErrPCX
          call    ColorStr6x8
          jmp     NotClearIfErr
TXTReportFileErr:
          call    ClearWindowMesages
          mov     si,MesErrReport
          call    ColorStr6x8
          jmp     NotClearIfErr

PcxAndRepCreatedInComandLine:
          cmp     byte [CreatePCX],1
          jnz     short NoCreatePCXInComLine
          call    GetTimeForReport
          call    CreatePCXfile
          jc      PCXReportFileErr
          cmp     byte [CreateREP],1
          jz      short NoCreatePCXInComLine
          jmp     short Exit

NoCreatePCXInComLine:
          cmp     byte [CreateREP],1
          jnz     short Exit
          call    GetTimeForReport
          call    CreateReportFile
          jc      short TXTReportFileErr

ErrDivExit:
Exit:
          mov     al,[video]
          xor     ah,ah
          int     10h
          call    RestoreInterrupt
          mov     ax,4C00h
          int     21h

                                        ;*******************************************
                                        ;**       КОНЕЦ ПРОГРАММЫ       ************
                                        ;*******************************************
ErrorDiv:
          call    MesagesFrame
          call    ClearWindowMesages
          mov     si,MesErrDiv
          call    ColorStr6x8
          call    GetCh
          jmp     short ErrDivExit
; ENDP ErrorDiv

GetNumFromWin32:
          smsw    ax
          shr     al,1
          jnc     FileResTmpNotFoundGetCh
          cmp     byte [WinPres],1
          jz      short WindowsDetected
          cmp     byte [WinNTPres],1
          jnz     FileResTmpNotFoundGetCh
WindowsDetected:

          mov     si,Win32PrgBuff+8
          mov     cx,[Win32PrgBuff]
          call    Encoding

          mov     si,Win32PrgBuff+8
          mov     cx,[Win32PrgBuff]
LookFor2and3IDEBasePort:
          cmp     dword [si],017001F0h
          jz      short Faind2and3IDEBasePort
          inc     si
          loop    LookFor2and3IDEBasePort
          jmp     short End2and3IDEBasePort
Faind2and3IDEBasePort:
          mov     eax,[IDE2BaseIO]
          cmp     ax,01E8h
          jz      short End2and3IDEBasePort
          mov     [si+4],eax
End2and3IDEBasePort:

          mov     dx,NumNameResTmp
          mov     dword [Extension],0x4558452e
          mov     ah,3Ch
          sub     cx,cx
          int     21h
          jc      FileResTmpNotFoundGetCh;can not create
          mov     bx,ax                 ;write w32prg
          mov     ah,40h
          mov     cx,[Win32PrgBuff]
          mov     dx,Win32PrgBuff+8
          int     21h
          jc      FileResTmpNotFoundGetCh;can not create
          mov     ah,3Eh                ;close
          int     21h

          mov     ax,sp
          mov     [StackOfs],ax
          mov     ax,ss
          mov     [StackSeg],ax

          mov     dx,CommLine
          mov     [Parm2],dx
          mov     ax,ds
          mov     [Parm2+2],ax
          mov     dx,Fcb1
          mov     [Parm3],dx
          mov     ax,ds
          mov     [Parm3+2],ax
          mov     dx,Fcb2
          mov     [Parm4],dx
          mov     ax,ds
          mov     [Parm4+2],ax

          mov     dx,NumNameResTmp
          mov     bx,ParamBlock
          mov     ax,4B00h
          int     21h
          mov     ax,Dseg
          mov     ds,ax
          mov     es,ax
          cli
          mov     sp,[StackOfs]
          mov     ss,[StackSeg]
          sti

          call    Wait4Tics

          mov     dx,NumNameResTmp
          mov     ah,41h
          xor     cx,cx
          int     21h

          call    Wait3SecKeyWaiting

          mov     dx,NumNameResTmp
          mov     dword [Extension],0x504d542e

          mov     ax,3D02h
          int     21h
          jc      short NotDetectWin32InfoCorectly
          mov     bx,ax
          sub     cx,cx
          sub     dx,dx
          mov     ax,4200h
          int     21h
          mov     ah,3Fh
          mov     cx,SSTRESTMPSize
          push    cx
          mov     dx,SSTLabel
          push    dx
          int     21h
          pop     si
          pop     cx
          push    cx
          call    Encoding
          pop     cx
          cmp     dword [SSTLabel],0x5f545353
          jz      short DetectWin32InfoCorectly
          mov     di,SSTLabel
          sub     al,al
          rep stosb
DetectWin32InfoCorectly:
          mov     eax,[MHzTSCFull]
          or      eax,eax
          jz      short NotDetectWin32InfoCorectly
          sub     edx,edx
          mov     ebx,100
          div     ebx
          cmp     dx,50
          jb      short NoBig50FromWin
          inc     ax
NoBig50FromWin:
          mov     [MhzTSC],ax

NotDetectWin32InfoCorectly:

          mov     dx,NumNameResTmp
          mov     ah,41h
          xor     cx,cx
          int     21h
          ret
FileResTmpNotFoundGetCh:
          cmp     byte [PressAnyKeyEngNeeded],1
          jnz     short NotMesageFound

          call    GetCh

NotMesageFound:
          ret
; ENDP GetNumFromWin32

GetTimeForReport:
          call    GetDateAndTime
          call    PrintDateTime
          call    ClearWindowMesages
          mov     si,MesPCXRepFile
          call    ColorStr6x8
          mov     si,NumDay
          call    ColorStr6x8
          mov     si,MesHour
          call    ColorStr6x8
          ret
; ENDP GetTimeForReport

CreateReportFile:
          push    ds
          push    es
          mov     word [CounterRepBuf],0
          call    PrnRepLine
          mov     si,MesRepFile
          call    PutToReportBuf
          mov     si,NumDay
          call    PutToReportBuf
          mov     si,MesHour
          call    PutToReportBuf
          call    PrnRepLine

          mov     si,NumComments
          cmp     byte [si+2],0
          jz      NoComentsInTxtRep
          push    si
          mov     si,MesRepComments
          call    PutToReportBuf
          pop     si
          call    PutToReportBuf
NoComentsInTxtRep:

          mov     si,ComputerName
          cmp     byte [si],0
          jz      short ComputerNameNotDetect
          push    si
          mov     si,MesRepComputerName
          call    PutToReportBuf
          pop     si
          call    PutToReportBuf
ComputerNameNotDetect:

          mov     si,UserName
          cmp     byte [si],0
          jz      short UserNameNotDetect
          push    si
          mov     si,MesRepUserName
          call    PutToReportBuf
          pop     si
          call    PutToReportBuf
UserNameNotDetect:

          mov     si,MesRepV86Mode
          call    PutToReportBuf
          mov     si,MesRepYes
          smsw    ax
          shr     al,1
          jc      short RealModeDetectedForRep
          mov     si,MesRepNo
RealModeDetectedForRep:
          call    PutToReportBuf

          mov     si,MesRepCPU
          call    PutToReportBuf
          mov     si,[NumRepCPUVendor]
          call    PutToReportBuf
          mov     si,[NumRepCPUModel]
          call    PutToReportBuf
          mov     si,Hastota
          call    PutToReportBuf

          call    GetOrigClockForRep

          cmp     word [MhzTSC],0
          jz      CanNotDetectFrecViaTSC
          mov     si,MesRepMhzViaRDTSC
          call    PutToReportBuf
          mov     eax,[MHzTSCFull]
          mov     cx,4
          mov     di,NumMhzViaRDTSC
          call    BinToAscDec2
          mov     si,NumMhzViaRDTSC
          call    NonZeroPrn
          call    PutToReportBuf

          mov     eax,[Overclocking]
          or      eax,eax
          jz      short NotOverclockedForRep
          mov     si,MesRepOverclocking
          call    PutToReportBuf
          mov     cx,4
          mov     di,NumRepOverclocking
          call    BinToAscDec2
          mov     si,NumRepOverclocking
          call    NonZeroPrn
          call    PutToReportBuf

NotOverclockedForRep:

          cmp     word [ClockRatio],0
          jz      short CanNotDetectClockRatio
          mov     si,MesRepExternClock
          call    PutToReportBuf

          cmp     byte [IntelProcessor],1
          jnz     short NotP4CPUForPrnExternalFrecForRep
          cmp     byte [CPUfamily],0Fh
          jnz     short NotP4CPUForPrnExternalFrecForRep
          cmp     byte [IntelExtendedFamily],0
          jnz     short NotP4CPUForPrnExternalFrecForRep
          mov     si,MesQDRClock
          jmp     short PrnQDRClockForRep

          cmp     byte [AMDProcessor],1
          jnz     short NotAMDCPUForRepExternalFrec
          cmp     word [CPUmodel],256*6+4
          ja      short NotAMDCPUForRepExternalFrec
          cmp     word [CPUmodel],256*6
          jb      short NotAMDCPUForRepExternalFrec
          mov     si,MesDDRClock
PrnQDRClockForRep:
          call    NonZeroPrn
          call    PutToReportBuf
          mov     si,MesExtClock
          call    NonZeroPrn
          call    PutToReportBuf
          mov     si,NumRatio
          call    NonZeroPrn
          call    PutToReportBuf

          mov     al,0x29
          call    PutByteToReportBuf
          jmp     short CanNotDetectClockRatio

NotP4CPUForPrnExternalFrecForRep:
NotAMDCPUForRepExternalFrec:
          mov     si,MesExtClock
          call    NonZeroPrn
          call    PutToReportBuf
          mov     si,NumRatio
          call    NonZeroPrn
          call    PutToReportBuf
CanNotDetectClockRatio:
CanNotDetectFrecViaTSC:

          cmp     byte [CPUIDLevelSupport],1
          jb      CPUIDNotSupportForRep
          mov     si,MesRepCPUID
          call    PutToReportBuf
          mov     si,NumCPUtype
          call    PutToReportBuf
          mov     al,0x20
          call    PutByteToReportBuf
          mov     si,MesCodeName
          call    PutToReportBuf
          mov     si,[NumRepCodeName]
          call    PutToReportBuf

          mov     al,[BrandID]
          or      al,al
          jz      short BrandIDNotSupported
          sub     ah,ah
          mov     di,NumRepBrandID
          mov     cx,2
          call    BinToAscHex
          mov     si,MesRepBrandID
          call    PutToReportBuf
BrandIDNotSupported:

          mov     eax,[MSR00000017edx]
          or      eax,eax
          jnz     short GoToDetectPlatformID
          mov     eax,[Win32MSR00000017edx]
          or      eax,eax
          jz      short PlatformIDNotSupport

GoToDetectPlatformID:
          mov     si,MesRepPlatformID
          call    PutToReportBuf
          shr     eax,12h
          and     al,111b
          cmp     byte [CPUfamily],06h
          jz      short DetectP6FamForRepPlatformID
          cmp     byte [CPUfamily],0Fh
          jnz     short NoExtendedFamForRepPlatformID
          cmp     byte [IntelExtendedFamily],0
          jz      short IntelP4ProcesorForRepPlatformID
NoExtendedFamForRepPlatformID:

          jmp     short PlatformIDNotSupport

DetectP6FamForRepPlatformID:
          call    LaterP6
          jc      PlatformIDNotSupport
          mov     si,MesRepSlot1
          or      al,al
          jz      short PrnDetectRepPlatformID
          mov     si,MesRepSlot2
          cmp     al,2
          jz      short PrnDetectRepPlatformID
          mov     si,MesRepMobileBGA2
          cmp     al,3
          jz      short PrnDetectRepPlatformID
          cmp     al,4
          jnz     short NotSocket370PGAorFCPGA
          mov     si,MesRepSocket370fcpga2
          cmp     byte [CPUmodel],0Bh
          jae     short PrnDetectRepPlatformID
          mov     si,MesRepSocket370fcpga
          cmp     byte [CPUmodel],8
          jae     short PrnDetectRepPlatformID
          mov     si,MesRepSocket370pga
          jmp     short PrnDetectRepPlatformID

NotSocket370PGAorFCPGA:
          mov     si,MesRepMobileuPGA2
          cmp     al,5
          jz      short PrnDetectRepPlatformID
          mov     si,CPUIDunknown
          jmp     short PrnDetectRepPlatformID

IntelP4ProcesorForRepPlatformID:
          mov     si,MesRepSocket478
          cmp     al,2
          jz      short PrnDetectRepPlatformID
          mov     si,CPUIDunknown
PrnDetectRepPlatformID:
          call    PutToReportBuf

PlatformIDNotSupport:

          mov     eax,[Win32MicrocodeRev]
          or      eax,eax
          jnz     short Win32MicrocodeRevDetected
          mov     eax,[MicrocodeRev]
          or      eax,eax
          jz      short MicrocodeRevNotDetect
Win32MicrocodeRevDetected:
          dec     eax
          mov     cx,4
          mov     di,NumRepMicrocodeRev+4
          call    BinToAscHex
          shr     eax,16
          mov     di,NumRepMicrocodeRev
          call    BinToAscHex
          mov     si,MesRepMicrocodeRev
          call    PutToReportBuf
          mov     si,NumRepMicrocodeRev
          call    NonZeroPrn
          call    PutToReportBuf

MicrocodeRevNotDetect:

          mov     si,MesRepFeatureReg
          call    PutToReportBuf
          mov     si,NumFeatureRegH
          call    PutToReportBuf

          mov     ax,0x2020
          call    PutWordToReportBuf

          mov     si,MesMMXno
          cmp     byte [FeatureFlagMMX],1
          jnz     short FeatureFlagMMXForRepNotSupport
          mov     si,MesMMXyes
FeatureFlagMMXForRepNotSupport:
          call    PutToReportBuf
          mov     ax,0x202c
          call    PutWordToReportBuf
          mov     si,MesSSEno
          cmp     byte [FeatureFlagSSE],1
          jnz     short FeatureFlagSSEForRepNotSupport
          mov     si,MesSSEyes
FeatureFlagSSEForRepNotSupport:
          call    PutToReportBuf
          mov     ax,0x202c
          call    PutWordToReportBuf
          mov     si,MesSSE2no
          cmp     byte [FeatureFlagSSE2],1
          jnz     short FeatureFlagSSE2ForRepNotSupport
          mov     si,MesSSE2yes
FeatureFlagSSE2ForRepNotSupport:
          call    PutToReportBuf

          cmp     byte [IntelProcessor],1
          jnz     NotIntelCPUForGetCacheInfoRep
          mov     ax,[CacheL1]
          or      ax,ax
          jz      short NotIntelL1CacheInfo
          mov     cx,5
          mov     di,NumRepCache
          call    BinToAscDec
          mov     byte [NumRepCacheNumber],0x31
          mov     si,MesRepCache
          call    PutToReportBuf
          mov     si,NumRepCache
          call    NonZeroPrn
          call    PutToReportBuf
NotIntelL1CacheInfo:
          mov     ax,[CacheL2]
          or      ax,ax
          jz      short NotIntelL2CacheInfo
          mov     cx,5
          mov     di,NumRepCache
          call    BinToAscDec
          mov     byte [NumRepCacheNumber],0x32
          mov     si,MesRepCache
          call    PutToReportBuf
          mov     si,NumRepCache
          call    NonZeroPrn
          call    PutToReportBuf

          mov     eax,[MSR0000011E]
          or      eax,eax
          jnz     short FainInfoMSR11ERep
          mov     eax,[Win32MSR0000011E]
FainInfoMSR11ERep:
          shr     ax,1
          and     ax,1111b
          or      ax,ax
          jz      short L2CacheLatencyNotDetectRep
          mov     cx,1
          mov     di,NumRepL2Latency
          call    BinToAscHex
          mov     si,MesRepL2Latency
          call    PutToReportBuf

L2CacheLatencyNotDetectRep:

NotIntelL2CacheInfo:
          mov     ax,[CacheL3]
          or      ax,ax
          jz      short NotIntelL3CacheInfo
          mov     cx,5
          mov     di,NumRepCache
          call    BinToAscDec
          mov     byte [NumRepCacheNumber],0x33
          mov     si,MesRepCache
          call    PutToReportBuf
          mov     si,NumRepCache
          call    NonZeroPrn
          call    PutToReportBuf
NotIntelL3CacheInfo:

          cmp     byte [FeatureFlagSN],1
          jnz     short NotSupportSN
          mov     si,MesRepSN
          call    PutToReportBuf
          mov     cx,4
          mov     ax,[CPUSerialNumberEAX+2]
          mov     di,NumCPUSerialNumberEAXH
          call    BinToAscHex
          mov     ax,[CPUSerialNumberEAX]
          mov     di,NumCPUSerialNumberEAXL
          call    BinToAscHex

          mov     ax,[CPUSerialNumberEDX+2]
          mov     di,NumCPUSerialNumberEDXH
          call    BinToAscHex
          mov     ax,[CPUSerialNumberEDX]
          mov     di,NumCPUSerialNumberEDXL
          call    BinToAscHex

          mov     ax,[CPUSerialNumberECX+2]
          mov     di,NumCPUSerialNumberECXH
          call    BinToAscHex
          mov     ax,[CPUSerialNumberECX]
          mov     di,NumCPUSerialNumberECXL
          call    BinToAscHex
          mov     si,NumCPUSerialNumberEAXH
          call    PutToReportBuf
NotSupportSN:

          call    RepGetCPUNameString
          jmp     SkipDetectionExtendedCPUID
NotIntelCPUForGetCacheInfoRep:

          cmp     byte [TransmetaProcessor],1
          jnz     short NotTransmetaCPUForRepNameString

          call    RepGetCPUNameString

          jmp     SkipDetectionExtendedCPUID
NotTransmetaCPUForRepNameString:

          cmp     dword [ExtCPUIDLevelSupport],80000001h
          jb      ExtCPUIDNotSupportForRep
          xor     ah,ah
          mov     cx,1
          mov     al,[ExtCPUtype]
          mov     di,ExtNumCPUtype
          call    BinToAscHex
          xor     ah,ah
          mov     al,[ExtCPUfamily]
          mov     di,ExtNumCPUfamily
          call    BinToAscHex
          xor     ah,ah
          mov     al,[ExtCPUmodel]
          mov     di,ExtNumCPUmodel
          call    BinToAscHex
          xor     ah,ah
          mov     al,[ExtCPUstepping]
          mov     di,ExtNumCPUstepping
          call    BinToAscHex
          mov     si,MesExtCPUparam
          call    PutToReportBuf

          call    RepGetCPUNameString

          mov     cx,4
          mov     ax,[ExtFeatureFlag+2]
          mov     di,NumExtFeatureRegH
          call    BinToAscHex
          mov     ax,[ExtFeatureFlag]
          mov     di,NumExtFeatureRegL
          call    BinToAscHex
          mov     si,MesRepExtFeature
          call    PutToReportBuf

          mov     ax,0x2020
          call    PutWordToReportBuf
          mov     si,MesAMD3Dno
          cmp     byte [FeatureFlagAMD3D],1
          jnz     short FeatureFlagAMD3DForRepNotSupport
          mov     si,MesAMD3Dyes
FeatureFlagAMD3DForRepNotSupport:
          call    PutToReportBuf

          mov     ax,0x202c
          call    PutWordToReportBuf

          cmp     byte [FeatureFlagAMD3DExt],1
          mov     si,MesAMD3DExtno
          jnz     short FeatureFlagAMD3DExtForRepNotSupport
          mov     si,MesAMD3DExtyes
FeatureFlagAMD3DExtForRepNotSupport:
          call    PutToReportBuf

          cmp     byte [AMDProcessor],1
          jnz     short NotAMDCPUForGetCacheInfoRep
          mov     ax,[CacheL1]
          or      ax,ax
          jz      short NotAMDCPUForGetCacheInfoRep
          mov     cx,5
          mov     di,NumRepCache
          call    BinToAscDec
          mov     byte [NumRepCacheNumber],0x31
          mov     si,MesRepCache
          call    PutToReportBuf
          mov     si,NumRepCache
          call    NonZeroPrn
          call    PutToReportBuf
          mov     ax,[CacheL2]
          or      ax,ax
          jz      short NotAMDCPUForGetCacheInfoRep
          mov     cx,5
          mov     di,NumRepCache
          call    BinToAscDec
          mov     byte [NumRepCacheNumber],0x32
          mov     si,MesRepCache
          call    PutToReportBuf
          mov     si,NumRepCache
          call    NonZeroPrn
          call    PutToReportBuf

NotAMDCPUForGetCacheInfoRep:
ExtCPUIDNotSupportForRep:
SkipDetectionExtendedCPUID:

CPUIDNotSupportForRep:

          cmp     dword [MSRC0000082],0
          jz      short NotAMDk62ForRepWriteAlloc
          mov     si,MesRepWriteAloc
          call    PutToReportBuf
          test    dword [MSRC0000082],10000h
          mov     si,MesAGPDisabled
          jz      short WriteAlocIsDisabled
          mov     si,MesAGPEnabled
WriteAlocIsDisabled:
          call    PutToReportBuf
NotAMDk62ForRepWriteAlloc:

          cmp     dword [Win32MSRC0000082],0
          jz      short NotAMDk62ForRepWriteAllocWin32
          mov     si,MesRepWriteAloc
          call    PutToReportBuf
          test    dword [Win32MSRC0000082],10000h
          mov     si,MesAGPDisabled
          jz      short WriteAlocIsDisabledWin32
          mov     si,MesAGPEnabled
WriteAlocIsDisabledWin32:
          call    PutToReportBuf
NotAMDk62ForRepWriteAllocWin32:

          mov     si,NumCpuSpeedH
          cmp     dword [si],0
          jz      short CanNotGetCPUspeed
          push    si
          mov     si,MesRepCPUbench
          call    PutToReportBuf
          pop     si
          call    NonZeroPrn
          call    PutToReportBuf
CanNotGetCPUspeed:

          mov     si,MesRepMemorySize
          call    PutToReportBuf
          mov     si,TotalMem
          call    NonZeroPrn
          call    PutToReportBuf

          mov     eax,[SPDAllMemType]
          or      eax,eax
          jz      short SPDMemModuleNotFoundForRep
          push    eax
          mov     ax,0x2820
          call    PutWordToReportBuf
          pop     eax
          mov     cx,32
          mov     bx,NumAdrSPDMemBuf
NextBitSPDMemTypeToTestForRep:
          shr     eax,1
          jnc     short SPDMemTypeBitNotSetForRep
          mov     si,[bx]
          inc     si
          call    PutToReportBuf
          or      eax,eax
          jz      short SPDMemTypeBitNotSetForRep
          push    eax
          mov     al,0x20
          call    PutByteToReportBuf
          pop     eax
SPDMemTypeBitNotSetForRep:

          add     bx,2
          loop    NextBitSPDMemTypeToTestForRep
          mov     al,0x29
          call    PutByteToReportBuf

SPDMemModuleNotFoundForRep:

          mov     eax,[MSpeedIdx]
          or      eax,eax
          jz      short CanNotGetMemInfoForRep
          mov     si,MemSpeedIndex
          call    PutToReportBuf
          mov     si,NumMemSpeed
          call    NonZeroPrn
          call    PutToReportBuf

CanNotGetMemInfoForRep:

          call    GetDisplayAdapterForRep

          call    GetHDDforOS

          mov     si,[ChipsetForRep]
          or      si,si
          jz      short ChipsetNotDetectForRep
          push    si
          mov     si,MesRepChipset
          call    PutToReportBuf
          pop     si
          call    PutToReportBuf
ChipsetNotDetectForRep:

          cmp     byte [NumRepMainboard],0
          jz      short NotDefineMainboardModel
          mov     si,MesRepMainboard
          call    PutToReportBuf
NotDefineMainboardModel:

          mov     si,NumBios
          cmp     word [si],0
          jz      short NotBIOSDetect
          push    si
          mov     si,MesRepBIOS
          call    PutToReportBuf
          pop     si
          call    PutToReportBuf
          cmp     byte [NumBiosDate],0
          jz      short NotBIOSDetect
          mov     si,NumBiosDate1
          call    PutToReportBuf

NotBIOSDetect:
          mov     si,MesRepOSversion
          call    PutToReportBuf
          mov     si,[NumRepOSver1]
          or      si,si
          jz      short NotOSver1
          call    PutToReportBuf
NotOSver1:
          mov     si,[NumRepOSver2]
          or      si,si
          jz      short NotOSver2
          call    PutToReportBuf
NotOSver2:
          mov     si,[NumRepOSver3]
          or      si,si
          jz      short NotOSver3
          call    PutToReportBuf
NotOSver3:

          test    dword [GetVerEAX],80000000h
          jnz     short NotWindowsNTor2000ForBuild
          cmp     byte [GetVerEAX],4
          jb      short NotWindowsNTor2000ForBuild
          mov     ax,[GetVerEAX+2]
          mov     di,NumWin2000Build
          mov     cx,5
          call    BinToAscDec
          mov     si,MesWin2000Build
          call    PutToReportBuf
          mov     si,NumWin2000Build
          call    NonZeroPrn
          call    PutToReportBuf

NotWindowsNTor2000ForBuild:
          call    GetIDEDevReport
          call    GetMemBenchReport
          call    GetMemoryModulesReport
          call    GetPCIReport
          call    GetISAPnPForRep
          call    PrnRepLine
          mov     si,MesRepExtra        ; xt.c's tests, a piece at a time
          call    PutToReportBuf
          mov     word [XT_nlines],0
NextExtraReport:
          mov     ax,9
          call    XtFill
          mov     si,XT_text
          cmp     byte [si],0
          jz      short ExtraReportDone
          call    PutToReportBuf
          jmp     short NextExtraReport
ExtraReportDone:
          call    PrnRepLine
          mov     si,MesEndOfReport
          call    PutToReportBuf
          mov     bp,[FileHandleREP]
          mov     di,[CounterRepBuf]
          mov     ax,[ReportDataSeg]
          mov     es,ax
          call    WriteFile
          jc      short ReportFileWriteError
          mov     bx,bp
          mov     ah,3Eh
          int     21h
ReportFileWriteError:
          pop     es
          pop     ds
          ret
; ENDP CreateReportFile

RepGetCPUNameString:
          mov     si,CPUName
          cmp     byte [si],0
          jz      short CPUNameNotSupport
          push    si
          mov     si,CPUNameString
          call    PutToReportBuf
          pop     si
          call    PutToReportBuf
CPUNameNotSupport:
          ret
; ENDP RepGetCPUNameString

GetOrigClockForRep:
          mov     ax,[OriginalFrequency]
          or      ax,ax
          jz      OriginalFSBNotDetected

          mov     si,MesRepOriginalClock
          call    PutToReportBuf
          mov     di,OriginalCPUClock
          mov     cx,4
          call    BinToAscDec
          mov     si,OriginalCPUClock
          call    NonZeroPrn
          call    PutToReportBuf

          mov     eax,[OriginalFSBExt]
          push    eax
          add     eax,100
          movzx   ebx,word [ClockRatio]
          mul     ebx
          sub     edx,edx
          mov     ecx,100
          div     ecx
          mov     ebx,eax
          mov     eax,[MHzTSCFull]
          cmp     ebx,eax
          pop     eax

          jae     short CPUNotOverclocked
          movzx   ebx,word [ClockRatio]
          mul     ebx
          sub     edx,edx
          mov     ecx,100
          div     ecx
          mov     ebx,eax
          mov     eax,[MHzTSCFull]
          mov     ecx,10000
          mul     ecx
          div     ebx
          sub     eax,ecx
          mov     [Overclocking],eax
CPUNotOverclocked:

          mov     ax,[OriginalFSB]
          mov     di,OriginalExternalClock
          mov     cx,4
          call    BinToAscDec
          mov     si,OriginalExternalClock
          call    NonZeroPrn
          call    PutToReportBuf

          movzx   eax,word [ClockRatio]
          mov     di,OriginalMultiplier
          mov     cx,2
          call    BinToAscDec2
          cmp     byte [di+4],0x30
          jnz     short NotZeroInNumRatioForRep
          mov     byte [di+4],0
NotZeroInNumRatioForRep:
          mov     si,OriginalMultiplier
          call    NonZeroPrn
          call    PutToReportBuf
          mov     si,MesScobka
          call    PutToReportBuf

OriginalFSBNotDetected:
          ret
; ENDP GetOrigClockForRep

GetHDDforOS:
          cmp     byte [NumberDrives],0
          jz      ExistDriveNotFoundForRep
          mov     si,PerevodStroki
          call    PutToReportBuf
          mov     word [TotalAllDrive],0
          mov     byte [TotalHDD],0

DetectNextDriveForRep:
          mov     dx,[TotalAllDrive]
          mov     [TestingHDDnumber],dl
          cmp     dl,[NumberDrives]
          jz      ExistDriveNotFoundForRep

          call    DetectHdd
          jc      GoToIncForNextDriveForRep
          inc     byte [TotalHDD]
          call    DetectHDDsizeInMB
          call    GetInt13ParamForRep
          call    GetNameTestingHDD
          jc      short HDDNameNotDetectForInfoForRep
          push    si
          mov     si,MesRepPrnForHDDMod
          call    PutToReportBuf
          mov     si,PrnHDDmodel+8
          call    PutToReportBuf
          mov     si,IDEATAdevices
          call    PutToReportBuf
          pop     si
          call    PutToReportBuf

HDDNameNotDetectForInfoForRep:

          mov     bp,HDDResBuff
          mov     cx,[TotalAllDrive]
          mov     al,17*4
          mul     cl
          add     bp,ax
          mov     al,[ds:bp+28]

          mov     si,MesRepUsesFastTest
          cmp     al,1
          jz      short HDDTestedInFastModeForRep
          mov     si,MesRepUsesFullTest
          cmp     al,2
          jnz     short HDDTestedNotFullModeForRep
HDDTestedInFastModeForRep:
          call    PutToReportBuf
HDDTestedNotFullModeForRep:

          mov     eax,[ds:bp]
          or      eax,eax
          jz      short SkipPutToRepMaxSeekTime
          mov     si,MesRepMaxSeekTime
          call    PutToReportBuf

          mov     eax,[ds:bp+49]
          mov     cx,3
          mov     di,NumRepSpeedInMS
          call    BinToAscDec2
          mov     si,NumRepSpeedInMS
          call    NonZeroPrn
          call    PutToReportBuf

          mov     si,MesRepPrnDev
          call    PutToReportBuf

          mov     eax,[ds:bp]

          mov     cx,3
          mov     di,NumRepSpeedInMS
          call    BinToAscDec2
          mov     si,NumRepSpeedInMS
          call    NonZeroPrn
          call    PutToReportBuf
SkipPutToRepMaxSeekTime:

          mov     eax,[ds:bp+4]
          or      eax,eax
          jz      short SkipPutToRepAverageSeekTime
          mov     cx,3
          mov     di,NumRepSpeedInMS
          call    BinToAscDec2
          mov     si,MesRepSeekTime
          call    PutToReportBuf
          mov     si,NumRepSpeedInMS
          call    NonZeroPrn
          call    PutToReportBuf
SkipPutToRepAverageSeekTime:

          mov     eax,[ds:bp+8]
          or      eax,eax
          jz      short SkipPutToRepTtoTSeekTime
          mov     cx,3
          mov     di,NumRepSpeedInMS
          call    BinToAscDec2
          mov     si,MesRepTtoTSeek
          call    PutToReportBuf
          mov     si,NumRepSpeedInMS
          call    NonZeroPrn
          call    PutToReportBuf
SkipPutToRepTtoTSeekTime:

          mov     eax,[ds:bp+12]
          or      eax,eax
          jz      short SkipPutToRepRandSeekTime
          mov     cx,3
          mov     di,NumRepSpeedInMS
          call    BinToAscDec2
          mov     si,MesRepRandAccess
          call    PutToReportBuf
          mov     si,NumRepSpeedInMS
          call    NonZeroPrn
          call    PutToReportBuf
SkipPutToRepRandSeekTime:

          mov     eax,[ds:bp+16]
          or      eax,eax
          jz      short SkipPutToRepLinTransfer
          mov     cx,6
          mov     di,ReadSpeedHDD
          call    SpeedToAsc
          mov     si,MesRepLinTransfer
          call    PutToReportBuf
          mov     si,ReadSpeedHDD
          call    NonZeroPrn
          call    PutToReportBuf

          mov     si,MesRepMaxMinVerify
          call    PutToReportBuf

          mov     eax,[ds:bp+29+4]
          mov     cx,6
          mov     di,ReadSpeedHDD
          call    SpeedToAsc
          mov     si,ReadSpeedHDD
          call    NonZeroPrn
          call    PutToReportBuf
          mov     si,MesRepPrnDev
          call    PutToReportBuf
          mov     eax,[ds:bp+29+8]
          mov     cx,6
          mov     di,ReadSpeedHDD
          call    SpeedToAsc
          mov     si,ReadSpeedHDD
          call    NonZeroPrn
          call    PutToReportBuf

SkipPutToRepLinTransfer:
          cmp     byte [ds:bp+65],1
          jnz     short VerifyNotBogusForRep
          mov     si,MesRepVerifyNA
          call    PutToReportBuf
VerifyNotBogusForRep:

          cmp     byte [ds:bp+66],1
          jnz     short ReadNotInvalidForRep
          mov     si,MesRepReadNA
          call    PutToReportBuf
ReadNotInvalidForRep:
          mov     eax,[ds:bp+20]
          or      eax,eax
          jz      short SkipPutToRepLinRead
          mov     cx,6
          mov     di,ReadSpeedHDD
          call    SpeedToAsc
          mov     si,MesRepLinRead
          call    PutToReportBuf
          mov     si,ReadSpeedHDD
          call    NonZeroPrn
          call    PutToReportBuf

          mov     si,MesRepMaxMinRead
          call    PutToReportBuf

          mov     eax,[ds:bp+29+12]
          mov     cx,6
          mov     di,ReadSpeedHDD
          call    SpeedToAsc
          mov     si,ReadSpeedHDD
          call    NonZeroPrn
          call    PutToReportBuf
          mov     si,MesRepPrnDev
          call    PutToReportBuf
          mov     eax,[ds:bp+29+16]
          mov     cx,6
          mov     di,ReadSpeedHDD
          call    SpeedToAsc
          mov     si,ReadSpeedHDD
          call    NonZeroPrn
          call    PutToReportBuf

SkipPutToRepLinRead:

          mov     eax,[ds:bp+53]
          or      eax,eax
          jz      short SkipPutToRepLinWrite
          mov     cx,6
          mov     di,ReadSpeedHDD
          call    SpeedToAsc
          mov     si,MesRepLinWrite
          call    PutToReportBuf
          mov     si,ReadSpeedHDD
          call    NonZeroPrn
          call    PutToReportBuf

          mov     si,MesRepMaxMinWrite
          call    PutToReportBuf

          mov     eax,[ds:bp+57]
          mov     cx,6
          mov     di,ReadSpeedHDD
          call    SpeedToAsc
          mov     si,ReadSpeedHDD
          call    NonZeroPrn
          call    PutToReportBuf
          mov     si,MesRepPrnDev
          call    PutToReportBuf
          mov     eax,[ds:bp+61]
          mov     cx,6
          mov     di,ReadSpeedHDD
          call    SpeedToAsc
          mov     si,ReadSpeedHDD
          call    NonZeroPrn
          call    PutToReportBuf

SkipPutToRepLinWrite:

          mov     eax,[ds:bp+29]
          or      eax,eax
          jz      short SkipPutToRepBuffRead
          mov     cx,6
          mov     di,ReadSpeedHDD
          call    SpeedToAsc
          mov     si,MesRepBufferedRead
          call    PutToReportBuf
          mov     si,ReadSpeedHDD
          call    NonZeroPrn
          call    PutToReportBuf
SkipPutToRepBuffRead:

          mov     eax,[ds:bp+24]
          or      eax,eax
          jz      short SkipPutToRepHDDIdx
          mov     di,NumHDDSpeedH
          call    IndexToAsc
          mov     si,MesRepHDDSpeedIdx
          call    PutToReportBuf
          mov     si,NumHDDSpeedH
          call    NonZeroPrn
          call    PutToReportBuf
SkipPutToRepHDDIdx:

GoToIncForNextDriveForRep:
          inc     word [TotalAllDrive]
          jmp     DetectNextDriveForRep

ExistDriveNotFoundForRep:

          cmp     byte [KolihCDROM],0
          jz      NotCDfoundForRep
          mov     word [TotalAllDrive],0

NextCDDriveForRep:
          mov     ax,[TotalAllDrive]
          add     ax,30h
          mov     [CDDiskNumberForRep],al
          mov     si,CDParamForRep
          call    PutToReportBuf

          mov     bp,CDResBuff
          mov     cx,[TotalAllDrive]
          mov     al,10*4
          mul     cl
          add     bp,ax

          mov     eax,[ds:bp]
          or      eax,eax
          jnz     short CDIsTested
          mov     si,MesCDNotTested
          call    PutToReportBuf
          jmp     NotCDIndexForRep
CDIsTested:
          push    eax
          mov     cx,6
          mov     di,NumSectorCDROM
          call    BinToAscDecH
          mov     si,MesCDDiskSize
          call    PutToReportBuf
          mov     si,NumSectorCDROM
          call    NonZeroPrn
          call    PutToReportBuf
          mov     si,MesRepCDsectors
          call    PutToReportBuf
          pop     eax
          shr     eax,9
          mov     cx,4
          mov     di,NumAllTotalRead
          call    BinToAscDecH
          mov     si,NumAllTotalRead
          call    NonZeroPrn
          call    PutToReportBuf
          mov     al,[ds:bp+20]
          mov     si,MesRepUsesFastTest
          cmp     al,1
          jz      short CDTestedInFastModeForRep
          mov     si,MesRepUsesFullTest
          cmp     al,2
          jnz     short CDTestedNotFullModeForRep
CDTestedInFastModeForRep:
          call    PutToReportBuf
CDTestedNotFullModeForRep:
          mov     eax,[ds:bp+4]
          or      eax,eax
          jz      short NotDetectRepCDReadSpeed
          push    eax
          mov     ebx,100
          xor     edx,edx
          div     ebx
          mov     cx,6
          mov     di,ReadSpeedHDD
          call    SpeedToAsc
          mov     si,MesRepCDReadSpeed
          call    PutToReportBuf
          mov     si,ReadSpeedHDD
          call    NonZeroPrn
          call    PutToReportBuf
          pop     eax
          call    GetXCDspeed

          mov     eax,[ds:bp+8]
          push    eax
          mov     ebx,100
          xor     edx,edx
          div     ebx
          mov     cx,6
          mov     di,ReadSpeedHDD
          call    SpeedToAsc
          mov     si,MesRepCDMaxRead
          call    PutToReportBuf
          mov     si,ReadSpeedHDD
          call    NonZeroPrn
          call    PutToReportBuf
          pop     eax
          call    GetXCDspeed

NotDetectRepCDReadSpeed:

          mov     eax,[ds:bp+25]
          or      eax,eax
          jz      short NotDetectRepRandAccessTestCD
          mov     cx,3
          mov     di,NumRepSpeedInMS
          call    BinToAscDec2
          mov     si,MesRepRandAccess
          call    PutToReportBuf
          mov     si,NumRepSpeedInMS
          call    NonZeroPrn
          call    PutToReportBuf
NotDetectRepRandAccessTestCD:

          mov     eax,[ds:bp+29]
          or      eax,eax
          jz      short NotDetectRep13seekTestCD
          mov     cx,3
          mov     di,NumRepSpeedInMS
          call    BinToAscDec2
          mov     si,MesRepCD13Seek
          call    PutToReportBuf
          mov     si,NumRepSpeedInMS
          call    NonZeroPrn
          call    PutToReportBuf
NotDetectRep13seekTestCD:

          mov     eax,[ds:bp+33]
          or      eax,eax
          jz      short NotDetectRepFullSeekTestCD
          mov     cx,3
          mov     di,NumRepSpeedInMS
          call    BinToAscDec2
          mov     si,MesRepCDFullSeek
          call    PutToReportBuf
          mov     si,NumRepSpeedInMS
          call    NonZeroPrn
          call    PutToReportBuf
NotDetectRepFullSeekTestCD:

          mov     eax,[ds:bp+16]
          or      eax,eax
          jz      short NotDetectRepSeekTestCD
          mov     cx,3
          mov     di,NumRepSpeedInMS
          call    BinToAscDec2
          mov     si,MesRepCDAccessTime
          call    PutToReportBuf
          mov     si,NumRepSpeedInMS
          call    NonZeroPrn
          call    PutToReportBuf
NotDetectRepSeekTestCD:

          mov     ax,[ds:bp+12]
          or      ax,ax
          jz      short NotDetectRepTotalUnstab
          dec     ax
          mov     di,NumTotalError
          mov     cx,3
          call    BinToAscDec
          mov     si,MesRepCDUnstabZone
          call    PutToReportBuf
          mov     si,NumTotalError
          call    NonZeroPrn
          call    PutToReportBuf
          mov     ax,[ds:bp+14]
          mov     di,NumTotalError
          call    BinToAscDec
          mov     si,MesRepCDErrorZone
          call    PutToReportBuf
          mov     si,NumTotalError
          call    NonZeroPrn
          call    PutToReportBuf
NotDetectRepTotalUnstab:

          mov     eax,[ds:bp+21]
          or      eax,eax
          jz      short NotCDIndexForRep
          mov     di,NumHDDSpeedH
          mov     cx,4
          call    BinToAscDec2
          mov     si,MesRepCDSpeedIdx
          call    PutToReportBuf
          mov     si,NumHDDSpeedH
          call    NonZeroPrn
          call    PutToReportBuf
NotCDIndexForRep:

          inc     word [TotalAllDrive]
          mov     ax,[TotalAllDrive]
          cmp     al,4
          jz      short NotCDfoundForRep
          cmp     al,[KolihCDROM]
          jnz     NextCDDriveForRep

NotCDfoundForRep:
          mov     si,PerevodStroki
          call    PutToReportBuf
          ret
; ENDP GetHDDforOS

GetNameTestingHDD:
          mov     ax,8000h
          mov     bh,[TestingHDDnumber]
          inc     bh
          or      ah,bh
          call    SetIDEPM
          jz      short PrnHDDname
          call    SetIDEPS
          jz      short PrnHDDname
          call    SetIDESM
          jz      short PrnHDDname
          call    SetIDESS
          jz      short PrnHDDname
          call    SetIDETM
          jz      short PrnHDDname
          call    SetIDETS
          jz      short PrnHDDname
          call    SetIDEQM
          jz      short PrnHDDname
          call    SetIDEQS
          jz      short PrnHDDname
          stc
PrnHDDname:
          ret
; ENDP GetNameTestingHDD

GetXCDspeed:
          mov     ebx,150
          xor     edx,edx
          div     ebx
          mov     cx,3
          mov     di,RepNumXspeed
          call    BinToAscDec2
          mov     si,MesRepMinus
          call    PutToReportBuf
          mov     si,RepNumXspeed
          call    NonZeroPrn
          call    PutToReportBuf
          ret
; ENDP GetXCDspeed

DetectHDDsizeInMB:
          mov     eax,[Tracks]
          mul     dword [Sectors]
          mul     dword [Heads]
          shr     eax,11
          ret
; ENDP DetectHDDsizeInMB

GetISAPnPForRep:
          mov     cl,[CurrCSN]
          sub     ch,ch
          or      cl,cl
          jz      short ISAPnPCardNotPresentForRep

          call    PrnRepLine
          mov     si,MerRepISAPNP
          call    PutToReportBuf

          mov     byte [NumISAPnPCardForRep],48

          mov     di,AdrNameISAPnP
          sub     bp,bp
NextISACardForRep:
          inc     byte [NumISAPnPCardForRep]
          mov     si,MesISAPnPCardForRep
          call    PutToReportBuf
          call    UnpackVendorIDISAPnP
          mov     si,VendorIDISAPnP
          call    PutToReportBuf

          mov     si,[ds:di+bp]
          add     bp,2
          mov     ax,[ds:di+bp]
          sub     ax,si
          cmp     ax,39+37
          jbe     short ANSIIDStringSizeOKForRep
          mov     al,39+37
          mov     dword [si+35+37],00001019h
ANSIIDStringSizeOKForRep:
          cmp     [XPosISAPnP],al
          jae     short XPosISAPnPNoBigForRep
          mov     [XPosISAPnP],al
XPosISAPnPNoBigForRep:

          call    PutToReportBuf
          loop    NextISACardForRep

ISAPnPCardNotPresentForRep:
          ret
; ENDP GetISAPnPForRep

GetMemoryModulesReport:

          cmp     byte [DisableSPDread],1
          jnz     short GetSPDInfoRep
          ret
GetSPDInfoRep:
          call    PrnRepLine
          mov     si,MesMemModulesForRep
          call    PutToReportBuf
          mov     si,MesFoundForRep
          call    PutToReportBuf

          mov     al,[SMBusHost]
          mov     si,MesPIIX4
          cmp     al,1
          jz      SMBusHostDetected
          mov     si,MesICH
          cmp     al,2
          jz      SMBusHostDetected
          mov     si,MesICH0
          cmp     al,3
          jz      SMBusHostDetected
          mov     si,MesICH2
          cmp     al,4
          jz      SMBusHostDetected
          mov     si,MesICH2M
          cmp     al,5
          jz      SMBusHostDetected
          mov     si,MesICH3E
          cmp     al,6
          jz      SMBusHostDetected
          mov     si,MesICH3
          cmp     al,7
          jz      SMBusHostDetected
          mov     si,MesICH4
          cmp     al,8
          jz      SMBusHostDetected
          mov     si,MesVIA596
          cmp     al,9
          jz      SMBusHostDetected
          mov     si,MesVIA686A
          cmp     al,10
          jz      SMBusHostDetected
          mov     si,MesAMD756
          cmp     al,11
          jz      SMBusHostDetected
          mov     si,MesAMD766
          cmp     al,12
          jz      SMBusHostDetected
          mov     si,MesAMD768
          cmp     al,13
          jz      SMBusHostDetected
          mov     si,MesALIM7101
          cmp     al,14
          jz      SMBusHostDetected
          mov     si,MesVIA686
          cmp     al,15
          jz      short SMBusHostDetected
          mov     si,MesVIAVT8235
          cmp     al,16
          jz      short SMBusHostDetected
          mov     si,MesVIAVT8231
          cmp     al,17
          jz      short SMBusHostDetected
          mov     si,MesVIAVT8233
          cmp     al,18
          jz      short SMBusHostDetected
          mov     si,MesVIAVT8233C
          cmp     al,19
          jz      short SMBusHostDetected
          mov     si,MesVIAVT8233D
          cmp     al,20
          jz      short SMBusHostDetected
          mov     si,MesVIAVT8233A
          cmp     al,21
          jz      short SMBusHostDetected
          mov     si,MesRelOSB4
          cmp     al,22
          jz      short SMBusHostDetected
          mov     si,MesSiS5595B
          cmp     al,23
          jz      short SMBusHostDetected
          mov     si,MesSiSSMBus
          cmp     al,24
          jz      short SMBusHostDetected
          mov     si,MesnForceSMBus
          cmp     al,25
          jz      short SMBusHostDetected
          mov     si,MesnForceMCPTSMBus
          cmp     al,26
          jz      short SMBusHostDetected
          mov     si,MesnForceMCP3SMBus
          cmp     al,27
          jz      short SMBusHostDetected
          mov     si,Mes82440MXSMBus
          cmp     al,28
          jz      short SMBusHostDetected
          mov     si,MesAMD755
          cmp     al,29
          jz      short SMBusHostDetected
          mov     si,MesRel0227
          cmp     al,30
          jz      short SMBusHostDetected
          mov     si,MesICH5
          cmp     al,31
          jz      short SMBusHostDetected
          mov     si,MesVIAVT8237
          cmp     al,32
          jz      short SMBusHostDetected

          mov     si,MesNotPresent
          call    PutToReportBuf
          ret
SMBusHostDetected:
          call    PutToReportBuf
          mov     si,MesSMBA
          call    PutToReportBuf
          mov     ax,[BaseAdrSMBus]
          or      ax,ax
          jnz     short FoundSMBA
          mov     si,MesNotDetect
          call    PutToReportBuf
          ret
FoundSMBA:
          mov     cx,4
          mov     di,NumSMBA
          call    BinToAscHex
          mov     si,NumSMBA
          call    PutToReportBuf

          push    es
          push    word [SPDDataSeg]
          pop     es
          sub     di,di
          mov     cx,8
          mov     byte [NumRepSlotNumber],0x30

NextMemSocketForRep:
          push    es
          push    cx
          push    di
          cmp     word [es:di],0FFFFh
          jz      NotFaundFullMemSocketForRep

          cmp     byte [NumberRIMMModules],0
          jnz     short FoundRIMMModulesForGetInfo
          call    GetSDRAMInfo
          jmp     short SDRAMInfoForRepGeting
FoundRIMMModulesForGetInfo:
          call    GetRDRAMInfo
SDRAMInfoForRepGeting:

          push    es
          push    ds
          push    di
          add     di,73
          mov     si,NumManufPartNum
          push    es
          push    ds
          pop     es
          pop     ds
          xchg    si,di
          cld
          mov     cx,17
          rep movsb
          pop     di
          pop     ds
          pop     es

          mov     si,MesRepSlotNumber
          call    PutToReportBuf
          mov     si,MesRepPrn13
          call    PutToReportBuf

          mov     si,MesRepSPDError
          call    PutToReportBuf
          mov     si,MesRepOK
          call    GetSPDCheckSum
          jnc     short NoSPDCheckSumErrForRep
          mov     si,MesRepError
NoSPDCheckSumErrForRep:
          call    PutToReportBuf

          call    GetMemTypeFromSPD
          call    CalkMemModuleSize
          push    ds
          pop     es
          mov     di,NumMemModSize
          mov     cx,5
          call    BinToAscDec
          mov     si,MesRepMemModuleSize
          call    PutToReportBuf
          mov     si,NumMemModSize
          call    NonZeroPrn
          call    PutToReportBuf
          mov     si,MesRepMemModuleType
          call    PutToReportBuf
          mov     bx,NumAdrSPDMemBuf
          mov     cx,32
          mov     eax,[SPDMemInfo]
          and     eax,0FFFFFFEFh
NextBitMemTypeForMemInfoForRep:
          shr     eax,1
          jnc     short MemTypeBitNotSetForMemInfoForRep
          mov     si,[bx]
          call    PutToReportBuf
MemTypeBitNotSetForMemInfoForRep:
          add     bx,2
          loop    NextBitMemTypeForMemInfoForRep

          cmp     byte [NumberRIMMModules],0
          jnz     FoundRIMMModulesForRep

          mov     si,MesRepTechnology
          call    PutToReportBuf

          mov     ax,[ModDataWidth]     ;b6-7
          mul     byte [NumPhysicBanks]
          mov     bl,[SDRAMDeviceWidth] ;b13
          sub     bh,bh
          sub     dx,dx
          div     bx

          mov     di,NumRepNumberChips
          mov     cx,3
          call    BinToAscDec
          mov     si,NumRepNumberChips
          call    NonZeroPrn
          call    PutToReportBuf

          mov     cl,[NumRowAddrBits]
          add     cl,[NumColumnAddrBits]
          mov     eax,1
          shl     eax,cl
          movzx   ebx,byte [NumLogicBanks];b17
          mul     ebx
          shr     eax,20
          mov     di,NumRepSDRAMBanks
          mov     cx,3
          call    BinToAscDecH
          mov     si,NumRepSDRAMBanks
          call    NonZeroPrn
          call    PutToReportBuf
          mov     al,[SDRAMDeviceWidth]
          sub     ah,ah
          mov     di,NumRepSDRAMWidth
          call    BinToAscDec
          mov     si,NumRepSDRAMWidth
          call    NonZeroPrn
          call    PutToReportBuf
          mov     cl,[NumRowAddrBits]
          add     cl,[NumColumnAddrBits]
          mov     eax,1
          shl     eax,cl
          movzx   ebx,byte [NumLogicBanks];b17
          mul     ebx
          shr     eax,20
          mov     bl,[SDRAMDeviceWidth] ;b13
          sub     bh,bh
          mul     bx
          mov     di,NumRepChipMbit
          mov     cx,4
          call    BinToAscDec
          mov     si,NumRepChipMbit
          call    NonZeroPrn
          call    PutToReportBuf

NotRepTechForDDRMod:

          mov     al,[SDRAMCycleTime]
          sub     ah,ah
          or      al,al
          jz      short SDRAMCycleNotPresentForRep
          push    ax
          mov     si,MesRepCycleTime
          call    PutToReportBuf
          shr     al,4
          mov     cx,2
          mov     di,NumSDRAMAccessHigh
          call    BinToAscDec
          pop     ax
          and     al,01111b
          mov     cx,1
          mov     di,NumSDRAMAccessLow
          call    BinToAscDec
          mov     si,NumSDRAMAccessHigh
          call    NonZeroPrn
          call    PutToReportBuf

          call    GetMHzFromCycleTime

          mov     si,MesErrSPDnum
          cmp     ax,999
          ja      short ErrorInCycleTimeMHz
          mov     di,NumMemMHz
          mov     cx,5
          call    BinToAscDec
          mov     ax,0x2820
          call    PutWordToReportBuf
          mov     si,NumMemMHz
          call    NonZeroPrn
ErrorInCycleTimeMHz:
          call    PutToReportBuf

SDRAMCycleNotPresentForRep:

          cmp     byte [NumberDDRModules],0
          jnz     GetDDRFuturesForRep

          mov     al,[SDRAMAccess]
          sub     ah,ah
          or      al,al
          jz      short SDRAMAcesseNotPresentForRep
          push    ax
          mov     si,MesRepSDRAMAccesTime
          call    PutToReportBuf
          shr     al,4
          mov     cx,2
          mov     di,NumSDRAMAccessHigh
          call    BinToAscDec
          pop     ax
          and     al,01111b
          mov     cx,1
          mov     di,NumSDRAMAccessLow
          call    BinToAscDec
          mov     si,NumSDRAMAccessHigh
          call    NonZeroPrn
          call    PutToReportBuf
SDRAMAcesseNotPresentForRep:

          mov     ax,8
          sub     dl,dl
          mov     bl,[SupCASlat]
NextBitCASlatForRep:
          shl     bl,1
          jnc     short ThisCASlatNotPresentForRep
          inc     dl
          mov     di,NumSupCASlat
          mov     cx,1
          call    BinToAscDec

          mov     si,MesRepSupportedCAS
          call    PutToReportBuf
          mov     si,NumSupCASlat
          call    PutToReportBuf

          call    PrnMesCLuptoForRep

ThisCASlatNotPresentForRep:
          dec     ax
          or      ax,ax
          jnz     short NextBitCASlatForRep

          mov     si,MesRepMinRowPreTime
          call    PutToReportBuf
          mov     al,[MinRowPRecTime]
          call    GetSPDInfoTime
          mov     byte [MesUpToForT+2],0x32
          mov     bx,20000
          call    GetMesSPDTrcdTras

          mov     si,MesRepMinRAStoCAS
          call    PutToReportBuf
          mov     al,[TRCD]
          call    GetSPDInfoTime
          mov     byte [MesUpToForT+2],0x32
          mov     bx,20000
          call    GetMesSPDTrcdTras

          mov     si,MesRepMinRASPules
          call    PutToReportBuf
          mov     al,[TRAS]
          call    GetSPDInfoTime
          mov     byte [MesUpToForT+2],0x35
          mov     bx,50000
          call    GetMesSPDTrcdTras

          mov     si,MesModuleLabel
          call    PutToReportBuf

          mov     di,MesPCxxx+2
          call    GetMHzFromCycleTime
          call    CorrectSPDSpeedToStd
          mov     cx,3
          call    BinToAscDec
          mov     si,MesPCxxx
          call    PutToReportBuf

          mov     si,MesUnbuffered+1
          mov     ebx,[SPDMemInfo]
          test    ebx,04000000h         ;PC133
          jz      short SkippDetectionBufferedSDRAMForRep
          dec     si
          test    byte [SDRAMModAttrib],11b
          jz      short SkippDetectionBufferedSDRAMForRep
          mov     byte [si],0x52
SkippDetectionBufferedSDRAMForRep:

          call    PutToReportBuf

          call    GetCASForLabel
          call    PutToReportBuf

          mov     al,[SDRAMAccess]
          sub     ah,ah
          or      al,al
          jz      short SDRAMAcesseNotPresentForLabelForRep
          push    ax
          shr     al,4
          mov     cx,1
          mov     di,NumTacAndSPDRev
          call    BinToAscDec
          pop     ax
          and     al,01111b
          mov     cx,1
          mov     di,NumTacAndSPDRev+1
          call    BinToAscDec
          mov     al,[SPDRevision]
          test    al,11110000b
          jz      short NotIntelSPDRevSpecForRep
          shr     al,4
NotIntelSPDRevSpecForRep:
          mov     di,NumTacAndSPDRev+2
          call    BinToAscHex
SDRAMAcesseNotPresentForLabelForRep:
          mov     si,NumTacAndSPDRev
          call    PutToReportBuf

SkippDDRmemForRep:

          jmp     GoToDetectManufacturerForRep
GetDDRFuturesForRep:

          sub     dl,dl
          mov     bl,[SupCASlat]
          shl     bl,3
          jnc     short CASlat1NotSupForRep
          mov     si,MesRepSupportedCAS
          call    PutToReportBuf
          mov     si,MesCASLat35
          call    PutToReportBuf
          inc     dl
          call    PrnMesCLuptoForRep

CASlat1NotSupForRep:
          shl     bl,1
          jnc     short CASlat15NotSupForRep
          mov     si,MesRepSupportedCAS
          call    PutToReportBuf
          mov     si,MesCASLat3
          call    PutToReportBuf
          inc     dl
          call    PrnMesCLuptoForRep

CASlat15NotSupForRep:
          shl     bl,1
          jnc     short CASlat2NotSupForRep
          mov     si,MesRepSupportedCAS
          call    PutToReportBuf
          mov     si,MesCASLat25
          call    PutToReportBuf
          inc     dl
          call    PrnMesCLuptoForRep

CASlat2NotSupForRep:
          shl     bl,1
          jnc     short CASlat25NotSupForRep
          mov     si,MesRepSupportedCAS
          call    PutToReportBuf
          mov     si,MesCASLat2
          call    PutToReportBuf
          inc     dl
          call    PrnMesCLuptoForRep

CASlat25NotSupForRep:
          shl     bl,1
          jnc     short CASlat3NotSupForRep
          mov     si,MesRepSupportedCAS
          call    PutToReportBuf
          mov     si,MesCASLat15
          call    PutToReportBuf
          inc     dl
          call    PrnMesCLuptoForRep

CASlat3NotSupForRep:
          shl     bl,1
          jnc     short CASlat35NotSupForRep
          mov     si,MesRepSupportedCAS
          call    PutToReportBuf
          mov     si,MesCASLat1
          call    PutToReportBuf
          inc     dl
          call    PrnMesCLuptoForRep

CASlat35NotSupForRep:

          mov     si,MesRepMinRowPreTime
          call    PutToReportBuf
          mov     al,[MinRowPRecTime]
          call    GetDDRSPDInfoTime
          call    GetMesDDRSPDTrcdTras

          mov     si,MesRepMinRAStoCAS
          call    PutToReportBuf
          mov     al,[TRCD]
          call    GetDDRSPDInfoTime
          call    GetMesDDRSPDTrcdTras

          mov     si,MesRepMinRASPules
          call    PutToReportBuf
          mov     al,[TRAS]
          call    GetSPDInfoTime
          mov     byte [MesUpToForT+2],0x35
          mov     bx,50000
          call    GetMesSPDTrcdTras

          mov     si,MesModuleLabel
          call    PutToReportBuf
          call    GetDDRLabel

          mov     si,MesPCxxxx
          call    PutToReportBuf
          mov     si,MesUnbuffered
          call    PutToReportBuf
          mov     si,MesXxxxx
          call    PutToReportBuf

          jmp     short GoToDetectManufacturerForRep
FoundRIMMModulesForRep:

          mov     si,MesRepMinPrToRASTime
          call    PutToReportBuf
          sub     ah,ah
          mov     al,[MinPrToRASTime]
          mov     cx,2
          mov     di,NumMinPrToRASTime
          call    BinToAscDec
          mov     si,NumMinPrToRASTime
          call    NonZeroPrn
          call    PutToReportBuf

          mov     si,MesRepFmin
          call    PutToReportBuf
          mov     ax,[RDRAMFmin]
          mov     cx,4
          mov     di,NumRepFMinMax
          call    BinToAscDec
          mov     si,NumRepFMinMax
          call    NonZeroPrn
          call    PutToReportBuf

          mov     si,MesRepFmax
          call    PutToReportBuf
          mov     ax,[RDRAMFmax]
          mov     cx,4
          mov     di,NumRepFMinMax
          call    BinToAscDec
          mov     si,NumRepFMinMax
          call    NonZeroPrn
          call    PutToReportBuf

GoToDetectManufacturerForRep:

          mov     si,MesRepManufacturer
          call    PutToReportBuf
          call    GetManufacturerName
          jnc     short PrnManufacturerNameForRep
          or      cl,cl
          jz      short PrnManufacturerUnknownForRep
          call    PutToReportBuf
          sub     ah,ah
          mov     al,bl
          mov     cx,2
          mov     di,NumJEDECID
          call    BinToAscHex
          mov     si,NumJEDECID
          jmp     short PrnManufacturerNameForRep

PrnManufacturerUnknownForRep:
          mov     si,MesNotPresent
PrnManufacturerNameForRep:
          call    PutToReportBuf

          mov     si,MesRepManufPartN
          call    PutToReportBuf
          call    CheckManufPartNum
          mov     si,MesNotPresent
          jz      short ReportNotPresent
          mov     si,NumManufPartNum
ReportNotPresent:
          call    PutToReportBuf

          mov     si,MesRepSerialNumber
          call    PutToReportBuf
          mov     si,MesNotPresent
          mov     eax,[ModuleSN]
          or      eax,eax
          jz      short SNNotPresent
          cmp     eax,0FFFFFFFFh
          jz      short SNNotPresent
          xchg    al,ah
          mov     cx,4
          mov     di,NumRepPCISUBSYSDEV
          call    BinToAscHex
          shr     eax,16
          xchg    al,ah
          mov     di,NumRepPCISUBSYSVEN
          call    BinToAscHex
          mov     si,NumRepPCISUBSYSDEV
SNNotPresent:
          call    PutToReportBuf

NotFaundFullMemSocketForRep:
          pop     di
          pop     cx
          pop     es
          inc     byte [NumRepSlotNumber]
          add     di,80h
          FARLOOP loop, NextMemSocketForRep
          pop     es
NotPresentMemModulesInfo:
          ret
; ENDP GetMemoryModulesReport

PutDDRCASForLabel:
          push    cx
          cmp     cl,1
          jnz     short NotDDRCAS1
          mov     cx,0x3031
NotDDRCAS1:
          cmp     cl,2
          jnz     short NotDDRCAS15
          mov     cx,0x3531
NotDDRCAS15:
          cmp     cl,3
          jnz     short NotDDRCAS2
          mov     cx,0x3032
NotDDRCAS2:
          cmp     cl,4
          jnz     short NotDDRCAS25
          mov     cx,0x3532
NotDDRCAS25:
          cmp     cl,5
          jnz     short NotDDRCAS3
          mov     cx,0x3033
NotDDRCAS3:
          cmp     cl,6
          jnz     short NotDDRCAS35
          mov     cx,0x3533
NotDDRCAS35:
          mov     [MesXxxxx],cx
          pop     cx
          ret
; ENDP PutDDRCASForLabel

GetDDRLabel:
          mov     si,MesPCxxxx+2

          mov     al,[SDRAMCycleTime]

          cmp     al,50h                ;5.0ns
          ja      short NotPC400DDRForLabel
          mov     dword [si],0x30303233
          jmp     short SkipDetectionDDRPCxxxxForLabel
NotPC400DDRForLabel:

          cmp     al,60h                ;6.0ns
          ja      short NotPC333DDRForLabel
          mov     dword [si],0x30303732
          jmp     short SkipDetectionDDRPCxxxxForLabel
NotPC333DDRForLabel:
          cmp     al,75h                ;7.5ns
          ja      short NotPC266DDRForLabel
          mov     dword [si],0x30303132
          jmp     short SkipDetectionDDRPCxxxxForLabel
NotPC266DDRForLabel:
          mov     dword [si],0x30303631
SkipDetectionDDRPCxxxxForLabel:

          mov     si,MesUnbuffered
          mov     ebx,[SPDMemInfo]
          test    byte [SDRAMModAttrib],11b
          jz      short SkippDetectionBufferedDDRSDRAMForRep
          mov     byte [si],0x52
SkippDetectionBufferedDDRSDRAMForRep:
          call    GetDDRCASForLabel
          ret
; ENDP GetDDRLabel

GetMesSPDTrcdTras:
          push    ax
          xchg    ax,bx
          sub     dx,dx
          div     bx
          sub     dx,dx
          mov     bx,10
          div     bx
          cmp     dx,5
          jb      short NotNidedCorrectTrcdTras
          inc     ax
NotNidedCorrectTrcdTras:
          cmp     ax,66
          jb      short ErrorForThisLatency
          cmp     ax,999
          ja      short ErrorForThisLatency
          mov     di,NumUpTo
          mov     cx,3
          call    BinToAscDec
          mov     si,MesUpToForT
          call    PutToReportBuf
          mov     si,NumUpTo
          call    NonZeroPrn
          call    PutToReportBuf
          clc
          jmp     short ExitFromGetMesSPDTrcdTras
ErrorForThisLatency:
          stc
ExitFromGetMesSPDTrcdTras:
          pop     ax
          ret
; ENDP GetMesSPDTrcdTras

GetMesDDRSPDTrcdTras:
          mov     byte [MesUpToForT+2],0x32
          push    ax
          push    ax
          sub     ah,ah
          shr     al,2
          mov     dx,100
          mul     dx
          pop     dx
          and     dx,11b
          sub     cx,cx
          or      dl,dl
          jz      short DDRTrcdTrasPlus
          mov     cx,25
          cmp     dl,1
          jz      short DDRTrcdTrasPlus
          mov     cx,50
          cmp     dl,2
          jz      short DDRTrcdTrasPlus
          mov     cx,75
DDRTrcdTrasPlus:
          add     ax,cx
          movzx   ebx,ax
          sub     edx,edx
          mov     eax,2000000
          div     ebx
          sub     dx,dx
          mov     cx,10
          div     cx
          cmp     dx,5
          jb      short NotNidedCorrectDDRTrcdTras
          inc     ax
NotNidedCorrectDDRTrcdTras:
          cmp     ax,66
          jb      short ErrorForThisDDRLatency
          cmp     ax,999
          ja      short ErrorForThisDDRLatency
          cmp     ax,100
          jae     short NotNidedCorrectForCAS3
          mov     byte [MesUpToForT+2],0x33
          sub     edx,edx
          mov     eax,3000000
          div     ebx
          sub     dx,dx
          mov     cx,10
          div     cx
          cmp     dx,5
          jb      short NotNidedCorrectDDRTrcdTrasCAS3
          inc     ax
NotNidedCorrectDDRTrcdTrasCAS3:
NotNidedCorrectForCAS3:

          mov     di,NumUpTo
          mov     cx,3
          call    BinToAscDec
          mov     si,MesUpToForT
          call    PutToReportBuf
          mov     si,NumUpTo
          call    NonZeroPrn
          call    PutToReportBuf
          clc
          jmp     short ExitFromGetMesDDRSPDTrcdTras
ErrorForThisDDRLatency:
          stc
ExitFromGetMesDDRSPDTrcdTras:
          pop     ax
          ret
; ENDP GetMesDDRSPDTrcdTras

GetMHzFromCycleTime3ndCAS:
          mov     al,[SDRAMCycleTime3nd]
          sub     ah,ah
          or      al,al
          jz      short NotNidedCorectSDRAMMhz
          push    ebx
          push    edx
          push    ax
          shr     al,2
          mov     bx,10
          mul     bx
          mov     bx,ax
          pop     ax
          and     al,11b
          cmp     al,3
          jnz     short Not3detectedForCorrectCycleTime3nd
          add     bx,8
Not3detectedForCorrectCycleTime3nd:
          cmp     al,2
          jnz     short Not2detectedForCorrectCycleTime3nd
          add     bx,5
Not2detectedForCorrectCycleTime3nd:
          cmp     al,1
          jnz     short Not1detectedForCorrectCycleTime3nd
          add     bx,3
Not1detectedForCorrectCycleTime3nd:
          movzx   ebx,bx
          jmp     short DetectMHzFromCycleTime

GetMHzFromCycleTime2ndCAS:
          mov     al,[SDRAMCycleTime2nd]
          jmp     GoToGetMHzFromCycleTime
GetMHzFromCycleTime:
          mov     al,[SDRAMCycleTime]
GoToGetMHzFromCycleTime:
          sub     ah,ah
          or      al,al
          jz      short NotNidedCorectSDRAMMhz
          push    ebx
          push    edx
          push    ax
          shr     al,4
          mov     bl,10
          mul     bl
          mov     bl,al
          pop     ax
          and     al,01111b
          add     bl,al
          sub     edx,edx
          movzx   ebx,bl
DetectMHzFromCycleTime:
          mov     eax,100000
          div     ebx
          sub     edx,edx
          mov     ebx,10
          div     ebx
          cmp     dl,4
          pop     edx
          pop     ebx
          jbe     short NotNidedCorectSDRAMMhz
          inc     ax
NotNidedCorectSDRAMMhz:
          ret
; ENDP GetMHzFromCycleTime
; ENDP GetMHzFromCycleTime2ndCAS
; ENDP GetMHzFromCycleTime3ndCAS

GetCASForLabel:
          mov     dword [MesXxx],0x2d787878
          mov     cx,8
          sub     dl,dl
          mov     bl,[SupCASlat]
NextBitCASlatForLabel:
          shl     bl,1
          jnc     short ThisCASlatNotPresentForLabel
          inc     dl
          cmp     dl,1
          jnz     short NotHighCAS
          call    GetMHzFromCycleTime
          call    CorrectSPDSpeedToStd
          mov     bp,ax
          mov     [MesXxx],cl

          mov     al,[SDRAMCycleTime]
          mov     [SDRAMCycleTimeForTrpTrcd],al

NotHighCAS:
          cmp     dl,2
          jnz     short Not2ndHighCAS
          call    GetMHzFromCycleTime2ndCAS
          call    CorrectSPDSpeedToStd
          cmp     ax,bp
          jb      short Not2ndHighCAS
          mov     bp,ax
          mov     [MesXxx],cl
          mov     al,[SDRAMCycleTime2nd]
          mov     [SDRAMCycleTimeForTrpTrcd],al
Not2ndHighCAS:
ThisCASlatNotPresentForLabel:
          loop    NextBitCASlatForLabel
          add     byte [MesXxx],48
          cmp     byte [MesXxx],0x34
          jbe     short ResLabelCASlatOK
          mov     byte [MesXxx],0x3f
ResLabelCASlatOK:

          mov     si,MesXxx
          cmp     byte [SDRAMCycleTime],0
          jz      short ErrorSDRAMTcyc

          mov     al,[TRCD]
          call    DetectLabelTrpTrcd
          mov     [MesXxx+1],al

          mov     al,[MinRowPRecTime]
          call    DetectLabelTrpTrcd
          mov     [MesXxx+2],al
ErrorSDRAMTcyc:

          ret
; ENDP GetCASForLabel

GetDDRCASForLabel:
          mov     word [MesXxxxx],0x7878
          mov     cx,8
          sub     dl,dl
          mov     bl,[SupCASlat]
NextBitDDRCASlatForLabel:
          shl     bl,1
          jnc     short ThisDDRCASlatNotPresentForLabel
          inc     dl
          cmp     dl,1
          jnz     short NotHighDDRCAS
          call    GetMHzFromCycleTime
          call    CorrectDDRSPDSpeedToStd
          mov     bp,ax
          call    PutDDRCASForLabel

          mov     al,[SDRAMCycleTime]
          mov     [SDRAMCycleTimeForTrpTrcd],al

NotHighDDRCAS:
          cmp     dl,2
          jnz     short Not2ndHighDDRCAS
          call    GetMHzFromCycleTime2ndCAS
          call    CorrectDDRSPDSpeedToStd
          cmp     ax,bp
          jb      short Not2ndHighDDRCAS
          mov     bp,ax
          call    PutDDRCASForLabel
          mov     al,[SDRAMCycleTime2nd]
          mov     [SDRAMCycleTimeForTrpTrcd],al
Not2ndHighDDRCAS:
ThisDDRCASlatNotPresentForLabel:
          loop    NextBitDDRCASlatForLabel

          mov     si,MesXxxxx
          cmp     byte [SDRAMCycleTime],0
          jz      short ErrorDDRSDRAMTcyc

          mov     al,[TRCD]
          call    DetectLabelDDRTrpTrcd
          mov     [MesXxxxx+2],al

          mov     al,[MinRowPRecTime]
          call    DetectLabelDDRTrpTrcd
          mov     [MesXxxxx+3],al
ErrorDDRSDRAMTcyc:

          mov     al,[SPDRevision]
          and     al,1111b
          mov     cx,1
          mov     di,MesXxxxx+4
          call    BinToAscHex

          ret
; ENDP GetDDRCASForLabel

DetectLabelTrpTrcd:
          sub     ah,ah
          mov     bx,100
          mul     bx
          push    ax
          sub     bh,bh
          mov     bl,[SDRAMCycleTimeForTrpTrcd]
          push    bx
          shr     bl,4
          mov     ax,10
          mul     bx
          pop     bx
          and     bl,1111b
          add     bx,ax
          pop     ax

          sub     dx,dx
          div     bx
          sub     dx,dx
          mov     bx,10
          div     bx
          or      dx,dx
          jz      short NotNidedCorrectTrp
          inc     al
NotNidedCorrectTrp:
          add     al,48
          cmp     al,0x34
          jbe     short ResLabelTrpTrcdOK
          mov     al,0x3f
ResLabelTrpTrcdOK:

          ret
; ENDP DetectLabelTrpTrcd

DetectLabelDDRTrpTrcd:
          sub     ah,ah
          push    ax
          shr     ax,2
          mov     bx,100
          mul     bx
          pop     bx
          and     bl,11b
          sub     cx,cx
          or      bl,bl
          jz      short DDRTrcdTrasPlusForLabel
          mov     cx,25
          cmp     bl,1
          jz      short DDRTrcdTrasPlusForLabel
          mov     cx,50
          cmp     bl,2
          jz      short DDRTrcdTrasPlusForLabel
          mov     cx,75
DDRTrcdTrasPlusForLabel:
          add     ax,cx

          push    ax
          sub     bh,bh
          mov     bl,[SDRAMCycleTimeForTrpTrcd]
          push    bx
          shr     bl,4
          mov     ax,10
          mul     bx
          pop     bx
          and     bl,1111b
          add     bx,ax
          pop     ax
          movzx   eax,ax
          movzx   ebx,bx
          mov     ecx,10
          mul     ecx

          sub     edx,edx
          div     ebx

          sub     dx,dx
          mov     bx,100
          div     bx
          or      dx,dx
          jz      short NotNidedCorrectDDRTrp
          inc     al
NotNidedCorrectDDRTrp:
          add     al,48
          cmp     al,0x34
          jbe     short ResLabelDDRTrpTrcdOK
          mov     al,0x3f
ResLabelDDRTrpTrcdOK:
          ret
; ENDP DetectLabelDDRTrpTrcd

PrnMesCLuptoForRep:
          push    ax                    ; в al- текущий CL
          push    bx

          call    GetMHzFromCycleTime
          cmp     dl,1
          jz      short PrnSDRAMUpTo
          call    GetMHzFromCycleTime2ndCAS
          cmp     dl,2
          jz      short PrnSDRAMUpTo
          call    GetMHzFromCycleTime3ndCAS
          cmp     dl,3
          jz      short PrnSDRAMUpTo

          jmp     short NotSDRAMCL2Detected
PrnSDRAMUpTo:
          or      ax,ax
          jz      short NotSDRAMCL2Detected
          cmp     ax,999
          ja      short NotSDRAMCL2Detected
          mov     di,NumUpTo
          mov     cx,3
          call    BinToAscDec
          mov     si,MesUpTo
          call    PutToReportBuf
          mov     si,NumUpTo
          call    NonZeroPrn
          call    PutToReportBuf
NotSDRAMCL2Detected:
          pop     bx
          pop     ax
          ret
; ENDP PrnMesCLuptoForRep

GetSPDInfoTime:
          sub     ah,ah
          cmp     al,99
          mov     si,MesErrSPDnum
          ja      short ErrorSPDInfoTime
          mov     cx,2
          mov     di,NumMinRowPRecTime
          call    BinToAscDec
          mov     si,NumMinRowPRecTime
          call    NonZeroPrn
          call    PutToReportBuf
          mov     si,MesNSonly
ErrorSPDInfoTime:
          call    PutToReportBuf
          ret
; ENDP GetSPDInfoTime

GetDDRSPDInfoTime:
          push    ax
          sub     ah,ah
          push    ax
          shr     al,2
          cmp     al,50
          ja      short ErrorDDRSPDInfoTime

          mov     cx,2
          mov     di,NumMinRowPRecTime
          call    BinToAscDec
          mov     si,NumMinRowPRecTime
          call    PutToReportBuf

          pop     ax
          and     al,11b
          mov     si,MesPlus0
          or      al,al
          jz      short PrnMesPlusForRep
          mov     si,MesPlus025
          cmp     al,1
          jz      short PrnMesPlusForRep
          mov     si,MesPlus05
          cmp     al,2
          jz      short PrnMesPlusForRep
          mov     si,MesPlus075
PrnMesPlusForRep:
          call    PutToReportBuf
          mov     si,MesNSonly
ErrorDDRSPDInfoTime:
          call    PutToReportBuf
          pop     ax
          ret
; ENDP GetDDRSPDInfoTime

GetIDEDevReport:
          call    PrnRepLine
          mov     si,MesATAATAPI
          call    PutToReportBuf
          mov     byte [NumIDEForRep],0x30
          mov     si,MesRepIDE0Master
          mov     byte [NumRepPos],179
          call    PutToReportBuf
          mov     bp,NumDriveName0
          call    GetATAATAPIRep
          mov     si,MesRepIDE0Slave
          mov     byte [NumRepPos],32
          call    PutToReportBuf
          mov     bp,NumDriveName1
          call    GetATAATAPIRep
          inc     byte [NumIDEForRep]
          mov     si,MesRepIDE0Master
          mov     byte [NumRepPos],179
          call    PutToReportBuf
          mov     bp,NumDriveName2
          call    GetATAATAPIRep
          mov     si,MesRepIDE0Slave
          mov     byte [NumRepPos],32
          call    PutToReportBuf
          mov     bp,NumDriveName3
          call    GetATAATAPIRep
          inc     byte [NumIDEForRep]
          mov     si,MesRepIDE0Master
          mov     byte [NumRepPos],179
          call    PutToReportBuf
          mov     bp,NumDriveName4
          call    GetATAATAPIRep
          mov     si,MesRepIDE0Slave
          mov     byte [NumRepPos],32
          call    PutToReportBuf
          mov     bp,NumDriveName5
          call    GetATAATAPIRep
          inc     byte [NumIDEForRep]
          mov     si,MesRepIDE0Master
          mov     byte [NumRepPos],179
          call    PutToReportBuf
          mov     bp,NumDriveName6
          call    GetATAATAPIRep
          mov     si,MesRepIDE0Slave
          mov     byte [NumRepPos],32
          call    PutToReportBuf
          mov     bp,NumDriveName7
          call    GetATAATAPIRep
          ret
; ENDP GetIDEDevReport

GetATAATAPIRep:
          mov     al,[ds:bp+33+8]
          and     al,11100000b
          cmp     al,80h
          jnz     short NotATADevForRep
          call    RepATAInfo
          jmp     short DetectSlaveForRep
NotATADevForRep:
          cmp     al,20h
          jnz     short NotATAPIDevForRep
          call    RepATAPIInfo
          jmp     short DetectSlaveForRep
NotATAPIDevForRep:
          mov     si,MesRepEmpty
          call    PutToReportBuf
DetectSlaveForRep:
          ret
; ENDP GetATAATAPIRep

RepATAInfo:
          mov     si,MesATAForRep
          call    PutToReportBuf
          mov     bx,[ds:bp+40+8]
          or      bx,bx
          jz      short ATAVersionNotPresentForRep
          cmp     bx,0FFFFh
          jz      short ATAVersionNotPresentForRep
          mov     ax,16
WaitATAversionForRep:
          dec     ax
          shl     bx,1
          jnc     short WaitATAversionForRep
          cmp     al,9
          ja      short ATAVersionNotPresentForRep
          mov     cx,1
          mov     di,NumATAVerForRep
          call    BinToAscDec
          mov     si,MesATAVerForRep
          call    PutToReportBuf
ATAVersionNotPresentForRep:
          mov     si,MesRepNameTire
          call    PutToReportBuf
          mov     si,bp
          call    PutToReportBuf
          mov     si,MesRepPos
          call    PutToReportBuf
          mov     si,MesHDDGeometry
          call    PutToReportBuf
          mov     ax,[ds:bp+34+8]
          mov     cx,5
          mov     di,NumRepCylinders
          call    BinToAscDec
          mov     si,NumRepCylinders
          call    NonZeroPrn
          call    PutToReportBuf
          mov     ax,[ds:bp+36+8]
          mov     cx,5
          mov     di,NumRepHeads
          call    BinToAscDec
          mov     si,NumRepHeads
          call    NonZeroPrn
          call    PutToReportBuf
          mov     ax,[ds:bp+38+8]
          mov     cx,5
          mov     di,NumRepSectors
          call    BinToAscDec
          mov     si,NumRepSectors
          call    NonZeroPrn
          call    PutToReportBuf
          movzx   eax,word [ds:bp+34+8] ;Определяем
          movzx   ebx,word [ds:bp+36+8] ;размер
          mul     ebx                   ;жесткого
          movzx   ebx,word [ds:bp+38+8] ;диска
          mul     ebx                   ;в МБ.
          shr     eax,11
          cmp     eax,1024
          jb      short PrnRepHDDSizeInMB
          call    GetHDDSizeInGB
          mov     cx,4
          mov     di,NumRepSizeGB
          call    BinToAscDec2
          mov     si,NumRepSizeGB
          call    NonZeroPrn
          call    PutToReportBuf
          jmp     short SizeRepPrnOK
PrnRepHDDSizeInMB:
          mov     cx,4
          mov     di,NumRepSizeMB
          call    BinToAscDec
          mov     si,NumRepSizeMB
          call    NonZeroPrn
          call    PutToReportBuf
SizeRepPrnOK:

          call    ReportTransferModeAndCache

          mov     ax,[ds:bp+42+8]
          or      ax,ax
          jz      short HDDRPMNotPresentForRep
          mov     cx,5
          mov     di,NumRPM
          call    BinToAscDec
          mov     si,MesRepPos
          call    PutToReportBuf
          mov     si,MesSpindleSpeed
          call    PutToReportBuf
          mov     si,NumRPM
          call    NonZeroPrn
          call    PutToReportBuf
HDDRPMNotPresentForRep:
          ret
; ENDP RepATAInfo

ReportTransferModeAndCache:
          mov     ax,[ds:bp+50+8]
          or      al,al
          jz      short ATASerialNumberNotPresent
          or      ax,ax
          jz      short ATASerialNumberNotPresent

          mov     si,MesRepPos
          call    PutToReportBuf
          mov     si,MesATASerialNum
          call    PutToReportBuf
          mov     si,bp
          add     si,58
          call    PutToReportBuf

ATASerialNumberNotPresent:

          mov     ax,[ds:bp+79]
          or      al,al
          jz      short ATAFirmwareRevNotPresent
          or      ax,ax
          jz      short ATAFirmwareRevNotPresent

          mov     si,MesRepPos
          call    PutToReportBuf
          mov     si,MesATAFirmwareRev
          call    PutToReportBuf
          mov     si,bp
          add     si,71+8
          call    PutToReportBuf

ATAFirmwareRevNotPresent:

          mov     al,[ds:bp+46+8]
          or      al,al
          jz      TransferModeNotSupportForRep
          sub     ah,ah
          dec     al
          mov     cx,1
          and     al,111b
          mov     di,NumRepPIOmode
          call    BinToAscDec
          mov     si,MesRepPos
          call    PutToReportBuf
          mov     si,MesMaxTransfer
          call    PutToReportBuf
          mov     si,MesRepPIOmode
          call    PutToReportBuf

          mov     al,[ds:bp+47+8]
          or      al,al
          jz      short TransferModeNotSupportForRep
          push    ax
          shr     al,4
          or      al,al
          jz      short NotDMATransferSupportForRep
          dec     al
          mov     cx,1
          and     ax,1111b
          mov     di,NumRepDMAmode
          call    BinToAscHex
          mov     si,MesRepDMAmode
          call    PutToReportBuf

NotDMATransferSupportForRep:
          pop     ax
          and     ax,1111b
          or      al,al
          jz      short TransferModeNotSupportForRep
          dec     al
          push    ax
          mov     cx,1
          mov     di,NumRepUDMAmode
          call    BinToAscHex
          mov     si,MesRepUDMAmode
          call    PutToReportBuf
          pop     ax
          mov     si,MesRepUDMA33
          cmp     al,2
          jz      short PrnMesRepUDMA
          mov     si,MesRepUDMA44
          cmp     al,3
          jz      short PrnMesRepUDMA
          mov     si,MesRepUDMA66
          cmp     al,4
          jz      short PrnMesRepUDMA
          mov     si,MesRepUDMA100
          cmp     al,5
          jz      short PrnAta100133
          mov     si,MesRepUDMA133
          cmp     al,6
          jz      short PrnAta100133
          jmp     short TransferModeNotSupportForRep
PrnMesRepUDMA:
          push    si
          mov     si,MesRepUltraDMA
          call    PutToReportBuf
          pop     si
PrnAta100133:
          call    PutToReportBuf
TransferModeNotSupportForRep:

          mov     al,[ds:bp+96]
          or      al,al
          jz      short SelectedTransferModeNotSupportForRep
          mov     si,MesRepPos
          call    PutToReportBuf
          mov     si,MesSelectedTransfer
          call    PutToReportBuf

          push    ax
          shr     al,4
          or      al,al
          jz      short NotDMASelectedTransferSupportForRep
          dec     al
          mov     cx,1
          and     ax,1111b
          mov     di,NumRepDMAmode
          call    BinToAscHex
          mov     si,MesRepDMAmode+2
          call    PutToReportBuf
NotDMASelectedTransferSupportForRep:
          pop     ax

          and     ax,1111b
          or      al,al
          jz      short SelectedTransferModeNotSupportForRep
          dec     al
          mov     cx,1
          mov     di,NumRepUDMAmode
          call    BinToAscHex
          mov     si,MesRepUDMAmode

          mov     al,[ds:bp+96]
          shr     al,4
          or      al,al
          jnz     short SelectedDMADetectForRep
          add     si,2
SelectedDMADetectForRep:
          call    PutToReportBuf

SelectedTransferModeNotSupportForRep:

          mov     si,MesMaxTransferSpeed
          mov     ax,[ds:bp+88]
          call    RepCDROMXspeed
          mov     si,MesSelectedSpeed
          mov     ax,[ds:bp+90]
          call    RepCDROMXspeed
          mov     si,MesMaxWriteSpeed
          mov     ax,[ds:bp+92]
          call    RepCDROMXspeed
          mov     si,MesSelectedWriteSpeed
          mov     ax,[ds:bp+94]
          call    RepCDROMXspeed

          mov     ax,[ds:bp+52]
          or      ax,ax
          jz      short CacheBufferSizeNotPresentForRep
          mov     cx,5
          mov     di,NumCacheBufferSize
          call    BinToAscDec
          mov     si,MesRepPos
          call    PutToReportBuf
          mov     si,MesHDDCacheSize
          call    PutToReportBuf
          mov     si,NumCacheBufferSize
          call    NonZeroPrn
          call    PutToReportBuf
CacheBufferSizeNotPresentForRep:
          ret
; ENDP ReportTransferModeAndCache

RepCDROMXspeed:
          cmp     ax,176
          jl      short NotDetectCDROMXSpeed
          push    ax
          push    si
          mov     cx,6
          mov     di,ReadSpeedHDD
          mov     byte [di+8],'K'
          call    BinToAscDec
          mov     si,MesRepPos
          call    PutToReportBuf
          pop     si
          call    PutToReportBuf
          mov     si,ReadSpeedHDD
          call    NonZeroPrn
          call    PutToReportBuf
          pop     ax

          cmp     byte [ds:bp+40],5
          jnz     short NotDetectCDROMXSpeed
          mov     bx,176
          sub     dx,dx
          div     bx
          mov     cx,3
          mov     di,NumRepXSpeed
          call    BinToAscDec
          call    NZInMes
          mov     si,MesRepXSpeed
          call    PutToReportBuf
          mov     si,NumRepXSpeed
          call    NonZeroPrn
          call    PutToReportBuf
NotDetectCDROMXSpeed:
          ret
; ENDP RepCDROMXspeed

PrnKBorMB:
          mov     cx,5
          cmp     ax,1024
          jae     short DetectSizeInMB
          mov     di,NumCacheSizeKB
          call    BinToAscDec
          mov     si,NumCacheSizeKB
          jmp     short PrnKB
DetectSizeInMB:
          shr     ax,10
          mov     di,NumCacheSizeMB
          call    BinToAscDec
          mov     si,NumCacheSizeMB
PrnKB:
          call    NonZeroPrn
          call    ColorStr6x8
          ret
; ENDP PrnKBorMB

RepATAPIInfo:
          mov     si,MesATAPIForRep
          call    PutToReportBuf
          mov     si,MesRepNameTire
          call    PutToReportBuf
          mov     si,bp
          call    PutToReportBuf
          call    ReportTransferModeAndCache
          ret
; ENDP RepATAPIInfo

GetDisplayAdapterForRep:
          sub     ch,ch
          mov     cl,[NumPCIStr]
          or      cx,cx
          jz      NoPCIBusFoundForPrnRepDisplayAdapter
          mov     word [PCIDevRepOfs],0
FaindPCIDevInDataBaseForRep:
          push    cx
          call    GetPCIDeviceFromBuffer
          cmp     word [NumPCIDevVendor],0
          jz      NotFaundPCIVideoDevForRep

          cmp     byte [NumPCIVideoDev],1
          jnz     NotFaundPCIVideoDevForRep
          cmp     byte [FoundAGPController],0
          jz      short NotPresentAGPBusForRep
          cmp     byte [NumberPCIBus],0
          jnz     short FaundAGPVideoForRep

NotPresentAGPBusForRep:

          mov     si,MesRepPCIVideo
          call    PutToReportBuf
          call    CreateVideoName
          mov     si,NumPCIVendor

          call    UnpackPCIString

          call    PutToReportBuf
          jmp     NotFaundPCIVideoDevForRep
FaundAGPVideoForRep:
          mov     si,MesRepAGPVideo
          call    PutToReportBuf
          call    CreateVideoName
          mov     si,NumPCIVendor

          call    UnpackPCIString

          call    PutToReportBuf
          mov     ecx,[AGPStatusReg]
          call    XtAgpRates
          mov     bl,cl
          test    bl,1111b
          jz      short NotPresentForRepSupAGPRate
          mov     si,MesSupportAGPrate
          call    PutToReportBuf

          test    bl,1b
          jz      short NotSupportAGP1x
          mov     byte [NumSupportAGPrate],0x31
          mov     si,NumSupportAGPrate
          call    PutToReportBuf
NotSupportAGP1x:
          test    bl,10b
          jz      short NotSupportAGP2x
          test    bl,1
          jz      short XtNoComma2x
          mov     ax,0x202c
          call    PutWordToReportBuf
XtNoComma2x:
          mov     byte [NumSupportAGPrate],0x32
          mov     si,NumSupportAGPrate
          call    PutToReportBuf
NotSupportAGP2x:
          test    bl,100b
          jz      short NotSupportAGP4x
          test    bl,3
          jz      short XtNoComma4x
          mov     ax,0x202c
          call    PutWordToReportBuf
XtNoComma4x:
          mov     byte [NumSupportAGPrate],0x34
          mov     si,NumSupportAGPrate
          call    PutToReportBuf
NotSupportAGP4x:
          test    bl,1000b
          jz      short NotSupportAGP8x
          test    bl,7
          jz      short XtNoComma8x
          mov     ax,0x202c
          call    PutWordToReportBuf
XtNoComma8x:
          mov     byte [NumSupportAGPrate],0x38
          mov     si,NumSupportAGPrate
          call    PutToReportBuf
NotSupportAGP8x:
NotPresentForRepSupAGPRate:
          mov     al,[AGPDataRate]
          or      al,al
          jz      short NotPresentForRepDesiredAGPRate
          sub     ah,ah
          mov     cx,1
          mov     di,NumDesiredAGPrate
          call    BinToAscDec
          mov     si,MesDesiredAGPrate
          call    PutToReportBuf
NotPresentForRepDesiredAGPRate:
          mov     si,MesAGPoperations
          call    PutToReportBuf

          mov     si,MesAGPDisabled
          cmp     byte [AGPEnable],1
          jnz     short AGPForRepIsEnabled
          mov     si,MesAGPEnabled
AGPForRepIsEnabled:
          call    PutToReportBuf

          mov     si,MesSBA
          call    PutToReportBuf
          mov     ebx,[AGPStatusReg]
          test    bx,1000000000b
          mov     si,MesNotSupport
          jz      short PrnMesAGPSBADisabled
          mov     si,MesFWSupport
          call    PutToReportBuf
          mov     si,MesAGPDisabled
          mov     ebx,[AGPCommandReg]
          test    bx,1000000000b
          jz      short PrnMesAGPSBADisabled
          mov     si,MesAGPEnabled
PrnMesAGPSBADisabled:
          call    PutToReportBuf

          mov     si,MesFastWrites
          call    PutToReportBuf
          mov     ebx,[AGPStatusReg]
          test    bl,10000b
          mov     si,MesNotSupport
          jz      short PrnMesAGPFastWrites
          mov     si,MesFWSupport
          call    PutToReportBuf
          mov     ebx,[AGPCommandReg]
          mov     si,MesAGPDisabled
          test    bl,10000b
          jz      short PrnMesAGPFastWrites
          mov     si,MesAGPEnabled
PrnMesAGPFastWrites:
          call    PutToReportBuf
          mov     eax,[AGPStatusReg]
          mov     cx,4
          mov     di,NumAGPStatusRegL
          call    BinToAscHex
          shr     eax,16
          mov     di,NumAGPStatusRegH
          call    BinToAscHex
          mov     eax,[AGPCommandReg]
          mov     di,NumAGPCommandRegL
          call    BinToAscHex
          shr     eax,16
          mov     di,NumAGPCommandRegH
          call    BinToAscHex
          mov     si,MesAGPStatusReg
          call    PutToReportBuf

NotFaundPCIVideoDevForRep:
          pop     cx
          dec     cx
          jnz     FaindPCIDevInDataBaseForRep

          cmp     word [NvidiaMem],0
          jz      short NvidiaMemNotPresent

          mov     si,MesRepVideoMem
          call    PutToReportBuf
          mov     si,TotalVideoMem
          call    NonZeroPrn
          call    PutToReportBuf

NvidiaMemNotPresent:

NoPCIBusFoundForPrnRepDisplayAdapter:
          cmp     word [XT_oem],XT_vname
          jnz     short XtNoVidRep
          mov     si,MesRepVideo
          call    PutToReportBuf
          mov     si,XT_vname
          call    PutToReportBuf
XtNoVidRep:

          cmp     byte [VESAOEMString],0
          jz      short NotVESAOEMStringPresents
          mov     si,MesRepVESAOEM
          cmp     word [XT_oem],XT_vname
          jnz     short XtOemGap
          inc     si                      ; no empty line after Video
XtOemGap:
          call    PutToReportBuf
          mov     si,VESAOEMString
          call    PutToReportBuf
NotVESAOEMStringPresents:
          cmp     byte [TotalVESAMem],0
          jz      short NotVESAMemDetected
          mov     si,MesRepVESAMem
          call    PutToReportBuf
          mov     si,TotalVESAMem
          call    NonZeroPrn
          mov     ax,[VideoMEM]
          or      ax,ax
          jnz     short VESAMemPresentForRep
          mov     si,CPUIDunknown
VESAMemPresentForRep:
          call    PutToReportBuf
          cmp     byte [NumVideoSpeedVGA],0
          jz      short VideoMemSpeedNotPresent
          mov     si,MesVideoMemSpeed
          call    PutToReportBuf
          mov     si,NumVideoSpeedVGA
          call    NonZeroPrn
          call    PutToReportBuf
VideoMemSpeedNotPresent:
NotVESAMemDetected:
          ret
; ENDP GetDisplayAdapterForRep

CreateVideoName:
          push    ds
          mov     si,[NumPCIDevVendor]
          mov     di,NumPCIVendor
          push    word [NumPCISeg]
          pop     ds

          call    GetStringLength
          cld
          cmp     si,0FFFFh
          jz      short NotPrnPCIDevVendor
          rep movsb
          mov     al,0x20
          stosb
NotPrnPCIDevVendor:
          mov     si,[es:NumPCIDevName]
          call    GetStringLength
          rep movsb
          sub     al,al
          stosb
          pop     ds
          ret
; ENDP CreateVideoName

GetMemBenchReport:
          cmp     byte [ErrConfig],1
          jz      short ExitMemBenchNotPresentForRep
          call    PrnRepLine
          mov     si,MesRepStr1
          call    PutToReportBuf
          mov     si,MesRepStr1a
          call    PutToReportBuf
          mov     si,MesRepStrMemBench
          call    PutToReportBuf
          mov     si,MesRepStr2
          call    PutToReportBuf
          mov     si,ResultsNew
          mov     di,ResCacheSpeedRepl
          call    GetMemBenchForRep

          cmp     byte [FeatureFlagMMX],1
          jnz     short NotMMXCPUForCacheTableRep
          mov     si,MesRepMMXStr1
          call    PutToReportBuf
          mov     si,MesRepStr1a
          call    PutToReportBuf
          mov     si,MesRepMMXMemBench
          call    PutToReportBuf
          mov     si,MesRepStr2
          call    PutToReportBuf
          mov     si,ResultsNew
          mov     di,ResCacheSpeedMovsq
          call    GetMemBenchForRep
NotMMXCPUForCacheTableRep:

ExitMemBenchNotPresentForRep:
          ret
; ENDP GetMemBenchReport

GetMemBenchForRep:
          mov     byte [AllCache],0
          sub     cl,cl
NextByteCacheSpeedBenchRepPrn:
          lodsb
          or      al,al
          jz      short NextCacheForSpeedBenchRep
          inc     byte [AllCache]
          cmp     byte [AllCache],4
          jz      short CacheForSpeedBenchRepNotFound
          push    si
          push    di
          push    cx
          mov     al,[AllCache]
          add     al,48
          mov     [NumberRepCacheBench],al

          mov     si,MesRepCacheLevel
          call    PutToReportBuf
          call    MemBenchRep
          mov     si,NumRepReadMemBench
          call    PutToReportBuf

          pop     cx
          pop     di
          pop     si
NextCacheForSpeedBenchRep:
          add     di,4
          inc     cl
          mov     al,[cs:MemSizePriznak]
          add     al,10
          cmp     cl,al
          jnz     short NextByteCacheSpeedBenchRepPrn
CacheForSpeedBenchRepNotFound:

          mov     si,MesRepMemBench
          call    PutToReportBuf
          call    MemBenchRep
          mov     si,NumRepReadMemBench
          call    PutToReportBuf
          mov     si,MesRepStr3
          call    PutToReportBuf
          ret
; ENDP GetMemBenchForRep

GetPCIReport:
          sub     ch,ch
          mov     cl,[NumPCIStr]
          or      cx,cx
          jz      PCIDevNotFound
          mov     word [PCIDevRepOfs],0
          push    cx
          call    PrnRepLine
          mov     si,MesPciInstalledForRep
          call    PutToReportBuf

          mov     ax,0x5b20
          call    PutWordToReportBuf

          mov     si,MesPCIBIOSVersion
          call    PutToReportBuf

          cmp     byte [NumMajorAGPVersion],0
          jz      short NoAGPBusForRep
          mov     ax,0x202c
          call    PutWordToReportBuf
          mov     si,MesAGPVersion
          call    PutToReportBuf

          cmp     byte [NumSupAGPRate],0
          jz      short NoAGPBusForRep
          mov     si,MesSupAGPRate
          call    PutToReportBuf

NoAGPBusForRep:
          mov     al,0x5d
          call    PutByteToReportBuf
          mov     ax,0A0Dh
          call    PutWordToReportBuf

          pop     cx
NextPCIDevRep:
          push    cx

          call    GetPCIDeviceFromBuffer

          mov     al,[NumberPCIBus]
          sub     ah,ah
          mov     di,NumRepPCIBus
          mov     cx,2
          call    BinToAscDec

          mov     al,[NumRepPCIDev]
          mov     di,NumNumRepPCIDev
          call    BinToAscDec

          mov     al,[NumRepPCIFun]
          mov     di,NumNumRepPCIFun
          mov     cx,1
          call    BinToAscDec

          mov     ax,[PCIVEN]
          mov     di,NumReportPCIVEN
          mov     cx,4
          call    BinToAscHex

          mov     ax,[PCIDEV]
          mov     di,NumReportPCIDEV
          call    BinToAscHex

          mov     al,[PCIREV]
          sub     ah,ah
          mov     di,NumReportPCIREV
          mov     cx,2
          call    BinToAscHex

          mov     ax,[PCISUBSYSVEN]
          mov     di,NumRepPCISUBSYSVEN
          mov     cx,4
          call    BinToAscHex

          mov     ax,[PCISUBSYSDEV]
          mov     di,NumRepPCISUBSYSDEV
          mov     cx,4
          call    BinToAscHex

          cmp     byte [HeaderType],1
          jnz     short NotHeaderType1ForRep
          mov     byte [SkipSubsys],0
NotHeaderType1ForRep:

          mov     si,MesRepPCIInfo
          call    PutToReportBuf
          mov     si,MesRepPrn13
          call    PutToReportBuf
          mov     si,MesReportPCIVEN
          call    PutToReportBuf
          mov     si,MesTab2611
          call    PutToReportBuf

          mov     byte [SkipSubsys],0x2c

          mov     si,[NumPCIDevVendor]
          or      si,si
          jnz     short VendorPresentForRep
          mov     si,MesUnknownPCIVen
          call    PutToReportBuf
          jmp     short UnknownPCIVendorForRep

VendorPresentForRep:
          cmp     si,0FFFFh
          jz      short NotPrnPCIVendorForRep
          call    GetPCIDevNameForRep
          mov     al,0x20
          call    PutByteToReportBuf

NotPrnPCIVendorForRep:
          mov     si,[NumPCIDevName]
          or      si,si
          jnz     short DevNamePresentForRep
          mov     si,MesUnknownPCIDev
          call    PutToReportBuf
          jmp     short UnknownPCIDevForRep
DevNamePresentForRep:
          call    GetPCIDevNameForRep
UnknownPCIDevForRep:
UnknownPCIVendorForRep:

          call    PrnClassCode

          mov     al,[HeaderType]
          or      al,al
          jz      short HeaderType0ForRep
          cmp     al,1
          jz      short HeaderType1ForRep
          cmp     al,2
          jz      short HeaderType2ForRep

          jmp     EndGetRepRange
HeaderType1ForRep:
          mov     byte [NumRepAdrNumber],0x30
          mov     eax,[MemBase0]
          mov     ebx,[MemBaseRange0]
          call    PrnMemBaseToBuf
          inc     byte [NumRepAdrNumber]
          mov     eax,[MemBase1]
          mov     ebx,[MemBaseRange1]
          call    PrnMemBaseToBuf

          jmp     EndGetRepRange
HeaderType2ForRep:
          mov     byte [NumRepAdrNumber],0x30
          mov     eax,[MemBase0]
          mov     ebx,[MemBaseRange0]
          call    PrnMemBaseToBuf
          inc     byte [NumRepAdrNumber]
          mov     eax,[MemBase1]
          mov     ebx,[MemBaseRange1]
          call    PrnMemBaseToBuf
          jmp     short EndGetRepRange

HeaderType0ForRep:

          mov     byte [NumRepAdrNumber],0x30
          mov     eax,[MemBase0]
          mov     ebx,[MemBaseRange0]
          call    PrnMemBaseToBuf
          inc     byte [NumRepAdrNumber]
          mov     eax,[MemBase1]
          mov     ebx,[MemBaseRange1]
          call    PrnMemBaseToBuf
          inc     byte [NumRepAdrNumber]
          mov     eax,[MemBase2]
          mov     ebx,[MemBaseRange2]
          call    PrnMemBaseToBuf
          inc     byte [NumRepAdrNumber]
          mov     eax,[MemBase3]
          mov     ebx,[MemBaseRange3]
          call    PrnMemBaseToBuf
          inc     byte [NumRepAdrNumber]
          mov     eax,[MemBase4]
          mov     ebx,[MemBaseRange4]
          call    PrnMemBaseToBuf
          inc     byte [NumRepAdrNumber]
          mov     eax,[MemBase5]
          mov     ebx,[MemBaseRange5]
          call    PrnMemBaseToBuf
EndGetRepRange:

          pop     cx
          FARLOOP loop, NextPCIDevRep
PCIDevNotFound:
          ret
; ENDP GetPCIReport

PrnClassCode:
          mov     di,NumRepClassCode
          mov     cx,4
          mov     ax,[SubClass]
          call    BinToAscHex
          mov     di,NumRepClassCode+4
          mov     cx,2
          sub     ah,ah
          mov     al,[PIClass]
          call    BinToAscHex
          mov     si,MesRepClassCode
          call    PutToReportBuf
          call    GetClassCodeName
          call    PutToReportBuf
          ret
; ENDP PrnClassCode

GetClassCodeName:
          mov     si,CPUIDunknown
          mov     ax,[SubClass]
          cmp     ah,12h
          jae     short EndClassCodeDetection
          or      ah,ah
          jz      short EndClassCodeDetection
          mov     si,PCIClassName

NextClassCodeFaind:
          cmp     ah,[si+2]
          jz      short ClassCodeNameFaind
          call    FaindEndStr
          jmp     short NextClassCodeFaind
ClassCodeNameFaind:
          cmp     ax,[si+1]
          jz      short SubClassNameDetect
          call    FaindEndStr
          cmp     byte [si+1],80h
          jz      short SubClassNameDetect
          jmp     short ClassCodeNameFaind
SubClassNameDetect:
          mov     di,si
          mov     bl,[PIClass]
NextPIClassFaind:
          cmp     bl,[si]
          jz      short PIClassDetected
          call    FaindEndStr
          cmp     ax,[si+1]
          jz      short NextPIClassFaind
          mov     si,di
PIClassDetected:
          add     si,3

EndClassCodeDetection:
          ret
; ENDP GetClassCodeName

FaindEndStr:
          add     si,2
NextEndStrFaind:
          inc     si
          cmp     byte [si],0
          jnz     NextEndStrFaind
          inc     si
          ret
; ENDP FaindEndStr

PrnMemBaseToBuf:
          or      eax,eax
          jz      MemBaseNotDetectForRep
          cmp     eax,0FFFFFFFFh
          jz      MemBaseNotDetectForRep

          push    eax
          push    ebx

          test    al,1
          jnz     short DetectedIOBase
          and     al,0F0h

          mov     si,MesRepMemoryBase
          or      ebx,ebx
          jz      short GoToRepMemOrIO
          mov     si,MesRepMemoryBaseRange
          jmp     short GoToRepMemOrIO
DetectedIOBase:
          and     al,0FCh
          mov     si,MesRepIOBase
          or      ebx,ebx
          jz      short GoToRepMemOrIO
          mov     si,MesRepIOBaseRange
GoToRepMemOrIO:
          call    PutToReportBuf
          mov     si,NumRepAdrNumber
          call    PutToReportBuf

          call    PrnMemPCIAdr

          pop     ebx
          pop     eax
          or      ebx,ebx
          jz      short MemBaseRangeNotDetectForRep
          mov     si,MesRepMinus
          call    PutToReportBuf
          push    eax
          mov     eax,ebx
          call    PrnMemPCIAdr
          pop     eax

          mov     si,MesRepRengeLegth
          call    PutToReportBuf

          test    al,1
          jnz     short DetectedIOBaseForRange
          and     al,0F0h
DetectedIOBaseForRange:
          and     al,0FCh
          inc     ebx
          sub     ebx,eax
          cmp     ebx,1024
          mov     di,MesRepRangeInByte
          jb      short GoToPrnBaseRengLength
          shr     ebx,10
          cmp     ebx,1024
          mov     di,MesRepRangeInKB
          jb      short GoToPrnBaseRengLength
          shr     ebx,10
          mov     di,MesRepRangeInMB
GoToPrnBaseRengLength:
          mov     ax,bx
          mov     cx,5
          call    BinToAscDec
          mov     si,di
          call    NonZeroPrn
          call    PutToReportBuf

MemBaseRangeNotDetectForRep:
MemBaseNotDetectForRep:
          ret
; ENDP PrnMemBaseToBuf

PrnMemPCIAdr:
          push    eax
          push    ebx
          mov     cx,4
          mov     di,NumMemoryBaseL
          call    BinToAscHex
          shr     eax,16
          or      ax,ax
          jz      short NotHighWordInMemBaseRep
          mov     di,NumMemoryBaseH
          call    BinToAscHex
          mov     si,NumMemoryBaseH
          call    PutToReportBuf
          jmp     short PrnHwordOK
NotHighWordInMemBaseRep:
          mov     si,NumMemoryBaseL
          call    PutToReportBuf
PrnHwordOK:
          pop     ebx
          pop     eax
          ret
; ENDP PrnMemPCIAdr

GetPCIDevNameForRep:
          mov     di,NumPCIVendor
          push    ds
          push    word [NumPCISeg]
          pop     ds
          align 2
NextPutBytePCIForRep:
          lodsb
          or      al,al
          jz      short EndStrForPCIrep
          cmp     al,1
          jz      short EndStrForPCIrep
          cmp     al,2
          jz      short EndStrForPCIrep
          stosb
          jmp     short NextPutBytePCIForRep
          align 2
EndStrForPCIrep:
          sub     al,al
          stosb
          pop     ds
          mov     si,NumPCIVendor
          call    UnpackPCIString
          push    es
          push    word [ReportDataSeg]  ;Сегмент для для файла отчета
          pop     es
          mov     di,[CounterRepBuf]
          mov     si,NumPCIVendor
NextPutBytePCIForRepBuf:
          lodsb
          or      al,al
          jz      short EndStrForPCIRepBuf
          stosb
          jmp     short NextPutBytePCIForRepBuf
EndStrForPCIRepBuf:
          mov     [CounterRepBuf],di
          pop     es
          ret
; ENDP GetPCIDevNameForRep

GetMemorySize:
          sub     ebx,ebx
          mov     [NumMemMapBlocks],bl
          mov     ecx,ebx
GetNextMemMap:
          call    GetMemMap
          jc      short NotSupportMemMapDetect
          inc     byte [NumMemMapBlocks]
          cmp     edx,1
          jnz     short MemFromOS
          add     ecx,eax
MemFromOS:
          or      ebx,ebx
          jnz     short GetNextMemMap
          mov     eax,ecx
          jecxz   NotSupportMemMapDetect
          sub     edx,edx
          mov     ebx,1024*1024
          div     ebx
          or      edx,edx
          jz      short MemMapGeting
          inc     ax
MemMapGeting:
          jmp     short MemMapGetOK
NotSupportMemMapDetect:
          sub     ecx,ecx
          mov     edx,ecx
          mov     ax,0E801h
          int     15h
          jc      short oldstylemem
          and     edx,0ffffh
          shl     edx,6
          and     ecx,0ffffh
          add     ecx,edx
          jz      short oldstylemem
          mov     eax,ecx
          jmp     short MemUp64MbDetect
oldstylemem:
          cli
          sub     eax,eax
          mov     al,18h
          out     70h,al
          jmp     short $+2
          in      al,71h
          sti
          xchg    ah,al
MemUp64MbDetect:
          mov     ebx,1024
          add     eax,ebx
          shr     eax,10
MemMapGetOK:
          mov     [MemorySize],ax
          dec     ax
          movzx   eax,ax
          shl     eax,18
          mov     [XMSmemLength],eax
          ret
; ENDP GetMemorySize

GoPrnMesHDDforWin:
          add     al,48
          mov     [NumberHDD],al
          mov     byte [LitingPriznak],7+8
          dec     byte [YposForPrn]
          call    PrnMesForWin
PrnMesHDDforWin:
          mov     si,MesHDDForWin
          call    ColorStr6x8
          ret
; ENDP PrnMesHDDforWin
; ENDP GoPrnMesHDDforWin

GoPrnMesCDforWin:
          mov     al,[DefaultDrive]
          add     al,48
          mov     [NumberCD],al
          mov     byte [LitingPriznak],7+8
          call    PrnMesForWin
PrnMesCDforWin:
          mov     si,MesCDForWin
          call    ColorStr6x8
          ret
; ENDP PrnMesCDforWin
; ENDP GoPrnMesCDforWin

PrnMesForWin:
          mov     si,MesForWin
          call    ColorStr6x8
          ret
; ENDP PrnMesForWin

PrnFFullTest:
          mov     si,MesFullTestStart
          call    ColorStr6x8
          mov     si,MesESC
          call    ColorStr6x8
          mov     byte [Method],1
          call    GetCh
          cmp     al,0Dh
          ret
; ENDP PrnFFullTest

PrnCompareWindow:
          mov     ax,9
          mov     bx,397+DRVGAP
          mov     dx,64-3
          mov     cx,358
          sub     bp,bp
          call    Rectangle
          mov     cx,[CompareGraph]
          mov     ax,13
          mov     bx,423+DRVGAP
          mov     dx,9
          mov     bp,1+8
          call    Rectangle
PrnBaseCompareWindow:
          mov     ax,12
          mov     bx,421+DRVGAP
          mov     cx,350
          mov     dx,ax
          mov     bp,3+8
          call    ColorFrame
          mov     ax,8
          sub     bx,26
          add     dx,52
          add     cx,8
          call    ColorFrame
          ret
; ENDP PrnBaseCompareWindow
; ENDP PrnCompareWindow

CpuSpeed:
          push    cx
          push    bx
          push    es
          push    ds
          mov     ax,[EndProgram]
          mov     es,ax
          sub     di,di
          push    cs
          pop     ds
          cld
          mov     si,CPU_SS
          mov     cx,25+12
          rep movsb
          mov     cx,10240
NextDivEax:
          mov     ax,0F766h
          stosw
          mov     al,0F0h
          stosb
          loop    NextDivEax
          mov     si,CPU_SE
          mov     cx,25
          rep movsb
          pop     ds
          pop     es
          mov     si,RemoteCall
          call    far [si]
          pop     bx
          pop     cx
          ret
; ENDP CpuSpeed

CPUSpeedStart:
CPU_SS:
          in      al,061h
          and     al,0FCh
          out     061h,al
          mov     al,0B4h
          out     043h,al
          xor     al,al
          out     042h,al
          jmp     short $+2
          out     042h,al
          in      al,061h
          or      al,001h
          cli
          out     061h,al
          sub     edx,edx
          mov     eax,edx
          inc     eax
; ENDP CPUSpeedStart
CPUSpeedEnd:
CPU_SE:
          in      al,061h
          and     al,0FCh
          out     061h,al
          in      al,042h
          mov     ah,al
          in      al,042h
          xchg    al,ah
          neg     ax
          sti
          movzx   eax,ax
          retf
; ENDP CPUSpeedEnd

DetectMHZ:
          cmp     byte [NotNidedRepCPUFrec],1
          jz      short NotNidedRepCPUFrecuency

          mov     ax,[OriginalFrequency]
          or      ax,ax
          jnz     short OriginalFreqDetected
          mov     ax,[MhzTSC]
          or      ax,ax
          jnz     short SpeedViaTSCpassed
          xor     edx,edx
          mov     eax,[XT_cmhz]         ; 0.01 MHz, timed with ADD
          mov     ecx,100
          add     eax,50
          div     ecx
          or      eax,eax
          jnz     short SpeedViaTSCpassed
          xor     edx,edx
          mov     eax,[DevMHZ]
          div     dword [Mhz]
SpeedViaTSCpassed:
          call    GetCorrectFrec
          mov     [CorrectFrec],ax

OriginalFreqDetected:
          mov     di,NumHastota
          mov     cx,5
          call    BinToAscDec
          call    NZInMes
          cmp     byte [XT_cname],0
          je      short XtNameFits
          xor     di,di                 ; no room for it after a name of over 24
XtNameLong:
          inc     di
          cmp     byte [XT_cname+di],0
          jne     short XtNameLong
          cmp     di,24
          ja      short NotNidedRepCPUFrecuency
XtNameFits:
          mov     si,Hastota
          call    ColorStr6x8
NotNidedRepCPUFrecuency:
          ret
; ENDP DetectMHZ

DetectCPUclass:

          pushf
          pop     ax
          mov     cx,ax
          and     ax,0FFFh
          push    ax
          popf
          pushf
          pop     ax
          and     ax,0F000h
          cmp     ax,0F000h
          mov     byte [CPUclass],1
          jz      short CPUdetectComplite

          smsw    ax
          and     ax,1
          or      cx,0F000h
          push    cx
          popf
          pushf
          pop     ax
          and     ax,0F000h
          mov     byte [CPUclass],2     ;286 proc
          jz      short CPUdetectComplite

          pushfd
          pop     edx
          mov     ecx,edx
          xor     edx,40000h
          push    edx
          popfd
          pushfd
          pop     edx
          push    ecx
          popfd
          xor     edx,ecx
          and     edx,40000h            ;Test Alignment Check Bit
          mov     byte [CPUclass],3
          jz      short CPUdetectComplite

          pushfd
          pop     eax
          mov     ecx,eax
          xor     eax,00200000h
          push    eax
          popfd
          pushfd
          pop     eax
          xor     eax,ecx
          mov     byte [CPUclass],4
          jz      short CPUdetectComplite
          mov     byte [CPUIDsupport],1
CPUdetectComplite:

          fninit
          mov     ax,05A5Ah
          fnstsw  ax
          or      ax,ax
          jne     short FpuNotPresent
          mov     byte [FPUcheck],1
FpuNotPresent:
          xor     ah,ah
          mov     al,[CPUclass]
          ret
; ENDP DetectCPUclass

CPUIDmethod:
          cmp     byte [CPUIDsupport],1
          jnz     NotSupportCPUID

          xor     eax,eax
          cpuid

          mov     [CPUIDLevelSupport],al
          mov     [VendorIDstring1],ebx
          mov     [VendorIDstring2],edx
          mov     [VendorIDstring3],ecx
          mov     di,AuthenticAMD
          call    CompareVendors
          jnz     short NotAMDprocessor
          mov     byte [AMDProcessor],1
NotAMDprocessor:
          mov     di,GenuineIntel
          call    CompareVendors
          jnz     short NotIntelprocessor
          mov     byte [IntelProcessor],1
NotIntelprocessor:
          mov     di,CyrixInstead
          call    CompareVendors
          jnz     short NotCyrixprocessor
          mov     byte [CyrixProcessor],1
NotCyrixprocessor:
          mov     di,CentaurHauls
          call    CompareVendors
          jnz     short NotIDTprocessor
          mov     byte [IDTProcessor],1
NotIDTprocessor:
          mov     di,NexGenDriven
          call    CompareVendors
          jnz     short NotNexGenprocessor
          mov     byte [NexGenProcessor],1
NotNexGenprocessor:
          mov     di,RiseRocks
          call    CompareVendors
          jnz     short NotRiseProcessor
          mov     byte [RiseProcessor],1
NotRiseProcessor:
          mov     di,GenuineTMx86
          call    CompareVendors
          jnz     short NotTransmetaProcessor
          mov     byte [TransmetaProcessor],1
NotTransmetaProcessor:

          mov     di,SiSSiSSiS
          call    CompareVendors
          jnz     short NotSiSProcessor
          mov     byte [SiSProcessor],1
NotSiSProcessor:
          cmp     byte [CPUIDLevelSupport],1
          jb      Level2CPUIDNotSupport
          mov     eax,1
          sub     ebx,ebx

          cpuid
          mov     [BrandID],bl
          mov     [CPUSerialNumberEAX],eax
          push    eax
          and     al,0Fh
          mov     [CPUstepping],al
          pop     eax
          shr     eax,4
          push    eax
          and     al,0Fh
          mov     [CPUmodel],al
          pop     eax
          shr     eax,4
          push    eax
          and     al,0Fh
          mov     [CPUfamily],al
          pop     eax
          shr     eax,4
          push    eax
          and     al,03h
          mov     [CPUtype],al
          pop     eax
          shr     eax,4
          push    eax
          and     al,0Fh
          mov     [IntelExtendedModel],al
          pop     eax
          shr     eax,4
          mov     [IntelExtendedFamily],al

          mov     [FeatureFlag],edx
          test    edx,10h
          jz      short NotSupportTSCinstr
          mov     byte [FeatureFlagTSC],1
NotSupportTSCinstr:
          test    edx,20h
          jz      short NotSupportMSRinstr
          mov     byte [FeatureFlagMSR],1
NotSupportMSRinstr:
          test    edx,800000h
          jz      short NotSupportMMXinstr
          mov     byte [FeatureFlagMMX],1
NotSupportMMXinstr:
          test    edx,2000000h
          jz      short NotSupportSSEinstr
          mov     byte [FeatureFlagSSE],1
NotSupportSSEinstr:
          test    edx,4000000h
          jz      short NotSupportSSE2instr
          mov     byte [FeatureFlagSSE2],1
NotSupportSSE2instr:
          cmp     byte [IntelProcessor],1
          jnz     short NotSupportSNinstr
          test    edx,40000h
          jz      short NotSupportSNinstr
          mov     byte [FeatureFlagSN],1
NotSupportSNinstr:

          cmp     byte [CPUIDLevelSupport],2
          jb      short Level2CPUIDNotSupport
          mov     eax,2                 ;GetCacheInfo
          cpuid
          mov     [RegEAXCPUIDlevel2],eax
          mov     [RegEBXCPUIDlevel2],ebx
          mov     [RegECXCPUIDlevel2],ecx
          mov     [RegEDXCPUIDlevel2],edx
Level2CPUIDNotSupport:

          cmp     byte [FeatureFlagSN],1
          jnz     short Level3CPUIDNotSupport
          mov     eax,3                 ;GetSN
          cpuid
          mov     [CPUSerialNumberECX],ecx
          mov     [CPUSerialNumberEDX],edx
Level3CPUIDNotSupport:

          mov     eax,80000000h

          cpuid

          cmp     eax,80000000h
          jbe     NoExtendedCPUIDsupport
          mov     [ExtCPUIDLevelSupport],eax
          mov     eax,80000001h

          cpuid

          push    ax
          and     al,0Fh
          mov     [ExtCPUstepping],al
          pop     ax
          shr     ax,4
          push    ax
          and     al,0Fh
          mov     [ExtCPUmodel],al
          pop     ax
          shr     ax,4
          push    ax
          and     al,0Fh
          mov     [ExtCPUfamily],al
          pop     ax
          shr     ax,4
          and     al,03h
          mov     [ExtCPUtype],al
          mov     [ExtFeatureFlag],edx
          test    edx,80000000h         ;bit31
          jz      short Amd3DnowNotSupport
          mov     byte [FeatureFlagAMD3D],1
Amd3DnowNotSupport:

          test    edx,40000000h
          jz      short Amd3DnowExtNotSupport
          mov     byte [FeatureFlagAMD3DExt],1
Amd3DnowExtNotSupport:
          cmp     dword [ExtCPUIDLevelSupport],80000004h
          jb      NotSupportCPUName
          mov     si,CPUName
          call    GetAMDCPUName

          cmp     dword [ExtCPUIDLevelSupport],80000005h
          jb      short NotSupportCacheInfo
          mov     eax,80000005h

          cpuid

          mov     [ExtCPUIDCacheL1InfoECX],ecx
          mov     [ExtCPUIDCacheL1InfoEDX],edx
          cmp     dword [ExtCPUIDLevelSupport],80000006h
          jb      short NotSupportCacheInfo
          mov     eax,80000006h

          cpuid

          mov     [ExtCPUIDCacheL2InfoECX],ecx
NotSupportCacheInfo:
NotSupportCPUName:
          mov     eax,80860000h

          cpuid

          cmp     eax,80860006h
          jb      short TransmetaExtendedCPUIDNotSupport
          mov     si,CPUName
          call    GetTransmetaCPUName
TransmetaExtendedCPUIDNotSupport:

NoExtendedCPUIDsupport:

          cmp     byte [IntelProcessor],1
          jnz     short NotIntelCPUForGetCacheInfo
          mov     edx,[RegEDXCPUIDlevel2]
          call    GetIntelCacheInfo
          mov     edx,[RegECXCPUIDlevel2]
          call    GetIntelCacheInfo
          mov     edx,[RegEBXCPUIDlevel2]
          call    GetIntelCacheInfo
          mov     edx,[RegEAXCPUIDlevel2]
          sub     dl,dl
          call    GetIntelCacheInfo
NotIntelCPUForGetCacheInfo:
          cmp     byte [AMDProcessor],1
          jnz     short NotAMDCPUForGetCacheInfo
          cmp     dword [ExtCPUIDLevelSupport],80000005h
          jb      short NotAMDCPUForGetCacheInfo
          mov     eax,[ExtCPUIDCacheL1InfoECX]
          shr     eax,24
          mov     ebx,[ExtCPUIDCacheL1InfoEDX]
          shr     ebx,24
          add     ax,bx
          or      ax,ax
          jz      short NotAMDCPUForGetCacheInfo
          mov     [CacheL1],ax
          cmp     dword [ExtCPUIDLevelSupport],80000006h
          jb      short NotAMDCPUForGetCacheInfo
          mov     eax,[ExtCPUIDCacheL2InfoECX]
          shr     eax,16
          or      ax,ax
          jz      short NotAMDCPUForGetCacheInfo

          cmp     word [CPUmodel],256*6+3;AMD Duron ?
          jnz     short NotAmdDuronForL2size
          cmp     byte [CPUstepping],0  ;steping A0?
          jnz     short NotAmdDuronForL2size
          mov     ax,64
NotAmdDuronForL2size:
          mov     [CacheL2],ax
NotAMDCPUForGetCacheInfo:

NotSupportCPUID:

                                        ;     mov   [IntelProcessor],0  ;Для отладки!!!
                                        ;     mov   [AMDProcessor],1
                                        ;     mov   [CPUstepping],3
                                        ;     mov   [word ds:CPUmodel],0Fh*256+3h
                                        ;     mov   [byte ds:BrandID],6
          ret
; ENDP CPUIDmethod

GetIntelCacheInfo:
          call    GetIntelCacheSize
          shr     edx,8
          call    GetIntelCacheSize
          shr     edx,8
          call    GetIntelCacheSize
          shr     edx,8
          call    GetIntelCacheSize
          ret
; ENDP GetIntelCacheInfo

CompareVendors:
          mov     si,VendorIDstring1
          mov     cx,12
          cld
          repe cmpsb
          ret
; ENDP CompareVendors

PrintProcessor:
          mov     si,processorMes
          call    ColorStr6x8
          mov     al,[CPUclass]
          cmp     byte [FPUcheck],1
          jnz     short XtCpuNoFPU
          or      al,40h
XtCpuNoFPU:
          cmp     byte [CPUIDsupport],1
          jnz     short XtCpuNoCPUID
          or      al,80h
XtCpuNoCPUID:
          mov     [XT_cclass],al
          mov     eax,[FeatureFlag]
          mov     [XT_cfeat],eax
          mov     eax,[Mhz]
          mov     [XT_cdivt],eax
          mov     ax,6
          call    XtRun
          call    PrintProcessorName
          mov     eax,[XT_cdiv]
          or      eax,eax
          jz      short XtCpuNoDiv
          mov     [DevMHZ],eax
XtCpuNoDiv:
          mov     ax,[XT_cl1]           ; sizes SPEEDSYS doesn't know, or not for this CPU
          or      ax,ax
          jz      short XtCpuNoL1
          mov     [CacheL1],ax
          mov     ax,[XT_cl2]
          or      ax,ax
          jz      short XtCpuNoL1
          mov     [CacheL2],ax
XtCpuNoL1:
          mov     ax,[XT_cl3]
          or      ax,ax
          jz      short XtCpuNoL3
          mov     [CacheL3],ax
XtCpuNoL3:
          ret
PrintProcessorName:
          cmp     byte [XT_cname],0
          jz      short XtCpuNoName
          mov     word [NumRepCPUVendor],XT_empty
          mov     si,XT_cname
          mov     [NumRepCPUModel],si
          jmp     ColorStr6x8
XtCpuNoName:
          cmp     byte [CPUIDsupport],1
          jz      short ProcCPUIDSupport
          call    Cyrix52method
          cmp     byte [cyrix52detect],1
          jz      EndCPUdetect
          cmp     byte [CPUclass],3
          jnz     short detectCpu486dx
          mov     eax,cr0
          mov     ebx,eax
          or      al,10h
          mov     cr0,eax
          mov     eax,cr0
          mov     cr0,ebx
          test    al,10h
          mov     si,mes80386sx
          jz      short detect386dx
          mov     si,mes80386dx
detect386dx:
          mov     [NumRepCPUModel],si
          jmp     EndCPUdetectprn
detectCpu486dx:
          mov     si,mes80486dx
          cmp     byte [FPUcheck],1
          jz      short FPUpresent
          mov     si,mes80486sx
FPUpresent:
          cmp     byte [CPUclass],4
          mov     [NumRepCPUModel],si
          jz      EndCPUdetectprn
          mov     si,CPUIDunknown
          mov     [NumRepCPUModel],si
          jmp     EndCPUdetectprn

ProcCPUIDSupport:

          cmp     byte [IntelProcessor],1
          jnz     NoIntelCPU

          mov     si,intel
          mov     [NumRepCPUVendor],si
          call    ColorStr6x8
          mov     ax,[CPUmodel]
          cmp     ah,4
          jnz     short PentiumDetect
          mov     si,intel486dx
          or      al,al
          jz      IntelCPUdetect
          cmp     al,1                  ;4 1
          jz      IntelCPUdetect
          mov     si,intel486sx
          cmp     al,2                  ;4 2
          jz      IntelCPUdetect
          mov     si,intel486dx2
          cmp     al,3                  ;4 3
          jz      IntelCPUdetect
          mov     si,intel486sl
          cmp     al,4                  ;4 4
          jz      IntelCPUdetect
          mov     si,intel486sx2
          cmp     al,5                  ;4 5
          jz      IntelCPUdetect
          mov     si,inteldx2wb
          cmp     al,7                  ;4 7
          jz      IntelCPUdetect
          mov     si,inteldx4
          cmp     al,8                  ;4 8
          jz      IntelCPUdetect
          mov     si,Intel486
          jmp     IntelCPUdetect
PentiumDetect:
          cmp     ah,5                  ;5
          jnz     short DetectP6class
          mov     si,pentiumvr
          cmp     al,7                  ;5 7
          jz      IntelCPUdetect
          mov     si,pentiummmx
          cmp     al,4                  ;5 4
          jz      IntelCPUdetect
          cmp     al,8                  ;5 8
          jz      IntelCPUdetect
          mov     si,pentium
          jmp     IntelCPUdetect

DetectP6class:
          cmp     ah,6
          jnz     NotP6class
          mov     dword [DevMHZ],4765138
          mov     si,pentiumpro
          or      al,al
          jz      IntelCPUdetect
          cmp     al,1
          jz      IntelCPUdetect
          mov     dl,[RegEDXCPUIDlevel2]
          cmp     al,6
          jbe     short DetectP2CelXeon
          cmp     al,7
          jz      short DetectP3CelXeon
          cmp     al,8
          jz      short DetectP3CelXeon
          cmp     al,0Ah
          jz      short DetectP3CelXeon
          cmp     al,0Bh
          jz      short DetectP3CelTualatin

          mov     si,pentium3
          jmp     IntelCPUdetect
DetectP2CelXeon:
          mov     si,Celeron
          cmp     dl,40h                ;L2  cache 0?
          jz      IntelCPUdetect
          cmp     dl,41h                ;L2  cache 128KB?
          jz      IntelCPUdetect
          mov     si,Xeon
          cmp     dl,44h                ;L2  cache 1MB?
          jae     IntelCPUdetect
          mov     si,pentium2
          jmp     IntelCPUdetect
DetectP3CelTualatin:
          mov     si,Celeron
          cmp     byte [BrandID],3
          jz      IntelCPUdetect
          cmp     byte [BrandID],7
          jz      IntelCPUdetect
          mov     si,pentium3m
          cmp     byte [BrandID],6
          jz      IntelCPUdetect
          mov     si,pentium3
          jmp     IntelCPUdetect

DetectP3CelXeon:
          mov     si,pentium3Xeon
          cmp     byte [BrandID],3
          jz      IntelCPUdetect
          mov     si,pentium3
          cmp     byte [BrandID],2
          jz      IntelCPUdetect
          mov     si,Celeron
          cmp     byte [BrandID],1
          jz      IntelCPUdetect
          cmp     dl,40h                ;L2  cache 0?
          jz      IntelCPUdetect
          cmp     dl,41h                ;L2  cache 128KB?
          jz      IntelCPUdetect
          mov     si,pentium3
          jmp     IntelCPUdetect
NotP6class:
          cmp     ah,7
          jnz     short NotP7class
          mov     si,IntelItanium
          jmp     IntelCPUdetect

NotP7class:
          cmp     ah,0Fh
          jnz     short Not0Fclass

          cmp     byte [IntelExtendedFamily],0
          jnz     NoIntelP4coreInExt
          cmp     al,1
          ja      Detect013P4Core
          mov     si,pentium4Xeon
          cmp     byte [BrandID],0Eh
          jz      short IntelCPUdetect
          cmp     byte [BrandID],0Bh
          jz      short IntelCPUdetect
          mov     si,Celeron
          cmp     byte [BrandID],0Ah
          jz      short IntelCPUdetect
          mov     si,pentium4
          jmp     short IntelCPUdetect
Detect013P4Core:
          cmp     al,2
          jnz     NoIntelP4013core
          mov     si,pentium4Xeon
          cmp     byte [BrandID],0Bh
          jz      short IntelCPUdetect
          cmp     byte [BrandID],0Ch
          jz      short IntelCPUdetect
          mov     si,Celeron
          cmp     byte [BrandID],08h
          jz      short IntelCPUdetect
          cmp     byte [BrandID],0Fh
          jz      short IntelCPUdetect
          cmp     byte [BrandID],0Ah
          jz      short IntelCPUdetect
          mov     si,pentium4
          jmp     short IntelCPUdetect
NoIntelP4013core:
          cmp     al,3
          jnz     NoIntelP4coreInExt
          mov     si,pentium4
          jmp     short IntelCPUdetect

NoIntelP4coreInExt:
          cmp     byte [IntelExtendedFamily],1
          jnz     NoIntelMcKinley
          mov     si,IntelItanium2
          jmp     IntelCPUdetect
NoIntelMcKinley:

Not0Fclass:
          mov     si,CPUIDunknown
IntelCPUdetect:
          jmp     EndCPUdetectprn

NoIntelCPU:
          cmp     byte [AMDProcessor],1
          jnz     NoAmdCPU
          mov     si,amd
          mov     [NumRepCPUVendor],si
          call    ColorStr6x8
          mov     ax,[CPUmodel]
          cmp     ah,4                  ;4 0
          jnz     short DetectAmdClass5
          mov     si,amd486dx2
          cmp     al,3
          jz      AmdCPUdetect
          mov     si,amd486dx2wb
          cmp     al,7
          jz      AmdCPUdetect
          mov     si,amd486dx4
          cmp     al,8
          jz      AmdCPUdetect
          mov     si,amd486dx4wb
          mov     dword [DevMHZ],4894640
          cmp     al,9
          jz      AmdCPUdetect
          mov     si,amd5x86
          cmp     al,14
          jz      AmdCPUdetect
          mov     si,amd5x86wb
          cmp     al,15
          jz      AmdCPUdetect
          mov     si,amd5x86
          jmp     AmdCPUdetect
DetectAmdClass5:
          cmp     ah,5                  ;5 0
          jnz     short DetectAmdClass6
          mov     dword [DevMHZ],4550041
          mov     si,amdk5
          cmp     al,0                  ;5 0
          jz      AmdCPUdetect
          cmp     al,1                  ;5 1
          jz      AmdCPUdetect
          cmp     al,2                  ;5 2
          jz      AmdCPUdetect
          cmp     al,3                  ;5 3
          jz      AmdCPUdetect
          mov     dword [DevMHZ],2464826
          mov     si,amdk6
          cmp     al,6                  ;5 6
          jz      AmdCPUdetect
          cmp     al,7                  ;5 7
          jz      AmdCPUdetect
          mov     si,amdk63d
          cmp     al,8                  ;5 8
          jz      AmdCPUdetect
          mov     si,amdk6III
          cmp     al,9                  ;5 9
          jz      AmdCPUdetect
          cmp     al,0Dh                ;5 D
          jnz     short NotAMDk62k62orIIIplus
          mov     si,amdk62plus
          cmp     byte [CPUstepping],3
          ja      AmdCPUdetect
          mov     si,amdk6IIIplus
          jmp     AmdCPUdetect
NotAMDk62k62orIIIplus:

          mov     si,amdk6
          jmp     AmdCPUdetect

DetectAmdClass6:
          cmp     ah,6
          jnz     short NoAMDClass6
          mov     dword [DevMHZ],4804421
          mov     si,amdAthlon
          cmp     ax,1537               ;6 1
          jz      short AmdCPUdetect
          cmp     ax,1538               ;6 2
          jz      short AmdCPUdetect
          cmp     ax,256*6+4
          jz      short AmdCPUdetect
          mov     si,amdDuron
          cmp     ax,256*6+3
          jz      short AmdCPUdetect
          cmp     ax,256*6+7
          jz      short AmdCPUdetect
          mov     si,amdAthlon4
          cmp     ax,256*6+6
          jz      short AmdAthlonXPCPUdetect
          cmp     ax,256*6+8
          jz      short AmdAthlonXPCPUdetect
          cmp     ax,256*6+10
          jnz     short NotAmdAthlonXP

AmdAthlonXPCPUdetect:
          mov     si,amdAthlonXP
          cmp     word [CPUName+15],0x5058;AMD Athlon(tm) XP 1700+
          jz      short AmdCPUAlonXPdetect
          mov     si,amdAthlonMP
          cmp     word [CPUName+15],0x504d;AMD Athlon(tm) MP 1700+
          jz      short AmdCPUAlonXPdetect

          mov     si,amdAthlon
          jmp     short AmdCPUdetect

AmdCPUAlonXPdetect:
          mov     byte [NotNidedRepCPUFrec],1
          mov     edx,[CPUName+18]
          mov     [amdAthlonXPclk],edx
          mov     [amdAthlonMPclk],edx
          jmp     short AmdCPUdetect
NotAmdAthlonXP:
          mov     si,amdK7
          jmp     short AmdCPUdetect

NoAMDClass6:
          cmp     ah,0Fh
          jnz     short Not0FclassForAMD

          cmp     byte [IntelExtendedFamily],0
          jnz     NoAMDk8coreInExt
          mov     si,amdOpteron
          cmp     al,5
          jz      short AmdCPUdetect
          mov     si,amdK8
          jmp     short AmdCPUdetect
NoAMDk8coreInExt:

Not0FclassForAMD:

          mov     si,CPUIDunknown

AmdCPUdetect:
          jmp     EndCPUdetectprn
NoAmdCPU:
          cmp     byte [CyrixProcessor],1
          jnz     NoCyrixCPU
          mov     ax,[CPUmodel]
          cmp     ah,6
          jb      short NotVIACyrixIII
          mov     si,VIA
          mov     [NumRepCPUVendor],si
          call    ColorStr6x8
          mov     dword [DevMHZ],1597501
          cmp     ax,6*256+5
          mov     si,CyrixIII
          jz      short CyrixCPUdetect

          jmp     short CyrixCPUdetect
NotVIACyrixIII:
          mov     dword [DevMHZ],1597501
          mov     si,cyrix
          mov     [NumRepCPUVendor],si
          call    ColorStr6x8
          mov     ax,[CPUmodel]
          mov     si,MediaGX
          cmp     ax,4*256+4            ;4 4
          jz      short CyrixCPUdetect
          mov     si,cyrix5x86
          cmp     ax,4*256+9
          jz      short CyrixCPUdetect
          cmp     ah,4
          jz      short CyrixCPUdetect

          mov     dword [DevMHZ],1597501
          mov     si,cyrix6x86
          cmp     ax,5*256+2            ;5 2
          jz      short CyrixCPUdetect
          mov     si,cyrixGXm
          cmp     ax,5*256+4            ;1284 ;5 4
          jz      short CyrixCPUdetect
          mov     si,cyrix6x86
          cmp     ah,5
          jz      short CyrixCPUdetect

          mov     si,cyrixMII
          cmp     al,0
          ja      short CyrixCPUdetect
          cli
          mov     al,0FFh               ;DIR1
          out     22h,al
          in      al,23h
          sti
          cmp     al,8
          jae     short CyrixCPUdetect
          mov     si,cyrix6x86mx

          jmp     short CyrixCPUdetect

CyrixCPUdetect:
          jmp     EndCPUdetectprn
NoCyrixCPU:
          mov     ax,[CPUmodel]
          cmp     byte [IDTProcessor],1
          jnz     short NoIDTCPU
          cmp     ah,6
          jnz     short NotCyrixIII
          mov     si,VIA
          mov     [NumRepCPUVendor],si
          call    ColorStr6x8
          mov     si,CyrixIII
          cmp     ax,6*256+6
          jz      short IDTCPUdetect
          mov     si,ViaC3
          cmp     ax,6*256+7
          jz      short IDTCPUdetect
          cmp     ax,6*256+8
          jz      short IDTCPUdetect
          cmp     ax,6*256+9
          jz      short IDTCPUdetect
          mov     si,CyrixIII

          jmp     short IDTCPUdetect

NotCyrixIII:
          mov     si,idt
          mov     [NumRepCPUVendor],si
          call    ColorStr6x8
          cmp     ax,1288
          mov     si,winchip2
          jz      short IDTCPUdetect
          cmp     ax,1289
          mov     si,winchip3
          jz      short IDTCPUdetect
          cmp     ah,5                  ;1284 ;5 4
          mov     si,winchipc6
          jz      short IDTCPUdetect
          mov     si,CPUIDunknown
IDTCPUdetect:
          jmp     EndCPUdetectprn
NoIDTCPU:
          cmp     byte [NexGenProcessor],1
          jnz     short NoNexGenCPU
          mov     si,NexGen
          mov     [NumRepCPUVendor],si
          call    ColorStr6x8
          mov     ax,[CPUmodel]
          mov     si,Nx586
          cmp     ah,5
          jz      short NexGenCPUdetect
          mov     si,CPUIDunknown
NexGenCPUdetect:
          jmp     short EndCPUdetectprn
NoNexGenCPU:
          cmp     byte [RiseProcessor],1
          jnz     short NoRiseCPU
          mov     si,Rise
          mov     [NumRepCPUVendor],si
          call    ColorStr6x8
          mov     ax,[CPUmodel]
          cmp     ah,5
          jnz     short NoRisepP5class

          mov     si,RisemP6
          cmp     al,0
          jz      short EndCPUdetectprn
          cmp     al,2
          jz      short EndCPUdetectprn
          mov     si,RisemP62
          cmp     al,8
          jz      short EndCPUdetectprn
          cmp     al,9
          jz      short EndCPUdetectprn
          mov     si,RisemP62
          jmp     short EndCPUdetectprn
NoRisepP5class:
          mov     si,CPUIDunknown
          jmp     short EndCPUdetectprn

NoRiseCPU:
          cmp     byte [TransmetaProcessor],1
          jnz     short NoTransmetaCPU
          mov     si,Transmeta
          mov     [NumRepCPUVendor],si
          call    ColorStr6x8
          mov     si,TMCrusoe
          call    ColorStr6x8
          jmp     short EndCPUdetectprn

NoTransmetaCPU:

          cmp     byte [SiSProcessor],1
          jnz     short NoSiSCPU
          mov     si,SiS
          mov     [NumRepCPUVendor],si
          call    ColorStr6x8
          cmp     ah,5
          jnz     short Not55xClass
          cmp     al,0
          jnz     short Not55xModel
          mov     si,SiS55x
          jmp     short EndCPUdetectprn
Not55xModel:
Not55xClass:
          mov     si,CPUIDunknown
          jmp     short EndCPUdetectprn
NoSiSCPU:

          mov     si,VendorIDstring1
EndCPUdetectprn:
          mov     [NumRepCPUModel],si
          call    ColorStr6x8
EndCPUdetect:
          ret
; ENDP PrintProcessor

PrintCPUparam:
          mov     si,MesCPUIDnotSupport
          cmp     byte [CPUIDsupport],1
          jnz     NotCPUparam
          cmp     byte [CPUIDLevelSupport],1
          jb      NotCPUparam

          mov     cx,4
          mov     ax,[FeatureFlag+2]
          mov     di,NumFeatureRegH
          call    BinToAscHex
          mov     ax,[FeatureFlag]
          mov     di,NumFeatureRegL
          call    BinToAscHex

          xor     ah,ah
          mov     cx,1
          mov     al,[CPUtype]
          mov     di,NumCPUtype
          call    BinToAscHex
          xor     ah,ah
          mov     al,[CPUfamily]
          mov     di,NumCPUfamily
          call    BinToAscHex
          xor     ah,ah
          mov     al,[CPUmodel]
          mov     di,NumCPUmodel
          call    BinToAscHex
          xor     ah,ah
          mov     al,[CPUstepping]
          mov     di,NumCPUstepping
          call    BinToAscHex
          mov     si,MesCPUparam
          call    ColorStr6x8

          mov     si,XT_ccode
          cmp     byte [si],0
          jnz     DetectedCodeName
          mov     ax,[CPUmodel]
          cmp     byte [AMDProcessor],1
          jnz     short NotAMDCPUForCodeName
          call    DetectAMDCodeName
          jnc     short DetectedCodeName

NotAMDCPUForCodeName:
          cmp     byte [IntelProcessor],1
          jnz     short NotIntelCPUForCodeName
          call    DetectIntelCodeName
          jnc     short DetectedCodeName

NotIntelCPUForCodeName:

          cmp     byte [CyrixProcessor],1
          jnz     short NotCyrixCPUForCodeName
          call    DetectCyrixCodeName
          jnc     short DetectedCodeName

NotCyrixCPUForCodeName:

          cmp     byte [IDTProcessor],1
          jnz     short NotIDTCPUForCodeName
          call    DetectIDTCodeName
          jnc     short DetectedCodeName

NotIDTCPUForCodeName:

          cmp     byte [RiseProcessor],1
          jnz     short NotRiseCPUForCodeName
          call    DetectRiseCodeName
          jnc     short DetectedCodeName

NotRiseCPUForCodeName:

          mov     si,CPUIDunknown
          mov     [NumRepCodeName],si
          jmp     short CodeNameNotDetectGoPrnFeatureFlag
DetectedCodeName:
          push    si
          mov     [NumRepCodeName],si
          mov     si,MesCodeName
          call    ColorStr6x8
          pop     si
          jmp     short PrnCodeName

CodeNameNotDetectGoPrnFeatureFlag:
          mov     si,MesFeatureReg
          jmp     short FPUpresent1
NotCPUparam:
          call    ColorStr6x8
          mov     si,MesFPUyes
          cmp     byte [FPUcheck],1
          jz      short FPUpresent1
          mov     si,MesFPUno
FPUpresent1:
PrnCodeName:
          call    ColorStr6x8
          ret
; ENDP PrintCPUparam

MMX_AMD3Ddetection:
          cmp     byte [PriznMMXAMD3D],1
          jz      short MMX_AMD3DPrintingOK
          cmp     byte [CPUIDsupport],1
          jnz     short NotSupportCPUIDInstruction
          cmp     byte [FeatureFlagMMX],1
          mov     si,MesMMXyes
          jz      short MMXNotSupportForYes
          mov     si,MesMMXno
MMXNotSupportForYes:
          call    ColorStr6x8
          cmp     byte [IntelProcessor],1
          jz      short IntelProcessorPresents

          mov     si,MesAMD3Dno
          cmp     byte [FeatureFlagAMD3D],1
          jnz     short PrintMesAMD3Dno
          mov     si,MesAMD3Dyes
          jmp     short PrintMesAMD3Dno
IntelProcessorPresents:
          cmp     byte [FeatureFlagSSE],1
          mov     si,MesSSEyes
          jz      short SSENotSupportForYes
          mov     si,MesSSEno
SSENotSupportForYes:
PrintMesAMD3Dno:
          call    ColorStr6x8
NotSupportCPUIDInstruction:
          inc     byte [PriznMMXAMD3D]
MMX_AMD3DPrintingOK:
          ret
; ENDP MMX_AMD3Ddetection

Cyrix52method:
          cmp     byte [CPUclass],4
          jnz     Not486instrSupport
          xor     ax,ax
          sahf
          mov     ax,5
          mov     bl,2
          div     bl
          lahf
          cmp     ah,bl
          jne     Not486instrSupport
          mov     byte [cyrix52detect],1
          mov     si,cyrix
          mov     [NumRepCPUVendor],si
          call    ColorStr6x8
          cli
          mov     al,0FEh
          out     22h,al
          in      al,23h
          sti
          mov     ah,al
          and     ah,11110000b
          cmp     ah,20h
          mov     dword [DevMHZ],5561161
          mov     si,cyrix5x86
          jz      CPUdetect4
          mov     dword [DevMHZ],1597501
          cmp     ah,30h
          mov     si,cyrix6x86
          jz      CPUdetect4
          cmp     ah,40h
          mov     si,MediaGXGXm
          jz      CPUdetect4
          cmp     ah,50h
          jnz     short DetectCyrixCx486
          mov     si,cyrix6x86mx
          jmp     short CPUdetect4

DetectCyrixCx486:
          mov     si,cyrix486SLC
          or      al,al
          jz      short CPUdetect4
          mov     si,cyrix486DLC
          cmp     al,1
          jz      short CPUdetect4
          mov     si,cyrix486SLC2
          cmp     al,2
          jz      short CPUdetect4
          mov     si,cyrix486DLC2
          cmp     al,3
          jz      short CPUdetect4
          mov     si,cyrix486SRx
          cmp     al,4
          jz      short CPUdetect4
          mov     si,cyrix486DRx
          cmp     al,5
          jz      short CPUdetect4
          mov     si,cyrix486SRx2
          cmp     al,6
          jz      short CPUdetect4
          mov     si,cyrix486DRx2
          cmp     al,7
          jz      short CPUdetect4
          mov     si,cyrix486S
          cmp     al,10h
          jz      short CPUdetect4
          mov     si,cyrix486S2
          cmp     al,11h
          jz      short CPUdetect4
          mov     si,cyrix486Se
          cmp     al,12h
          jz      short CPUdetect4
          mov     si,cyrix486S2e
          cmp     al,13h
          jz      short CPUdetect4
          mov     si,cyrix486DX
          cmp     al,1Ah
          jz      short CPUdetect4
          mov     si,cyrix486DX2
          cmp     al,1Bh
          jz      short CPUdetect4
          mov     si,cyrix486DX4
          cmp     al,1Fh
          jz      short CPUdetect4
          xor     ah,ah
          mov     cx,2
          mov     di,Num52method
          call    BinToAscHex
          mov     si,cyrix52unknown
CPUdetect4:
          mov     [NumRepCPUModel],si
          call    ColorStr6x8
Not486instrSupport:
          ret
; ENDP Cyrix52method

; Keeps the steps of the memory graph that go into the QR code. eax = speed,
; bp = step: 25 for each doubling of the block, of which those in XtMemSteps
; are next to an eighth, a quarter and so on. The graph starts at 4 KB, or at 8 KB
; if MemSizePriznak is 1: then the seven from 4 to 8 KB are measured here.
XtMemPoint:
          pushad
          mov     ecx,eax
          mov     ax,bp
          mov     bl,25
          div     bl                    ; al doubling, ah step in it
          add     al,[cs:MemSizePriznak]
          cmp     al,10
          jae     short MemPointExtra
          call    XtMemKeep
MemPointExtra:
          or      bp,bp
          jnz     short MemPointDone
          cmp     byte [cs:MemSizePriznak],1
          jnz     short MemPointDone
          mov     byte [cs:MemSizePriznak],0
          mov     si,XtMemSteps
MemPointNext:
          push    si
          movzx   ax,byte [si]
          movzx   bx,byte [NumberMemTest]
          add     bx,bx
          call    [XtMemTests+bx]
          mov     ecx,eax
          pop     si
          mov     ah,[si]
          mov     al,0
          call    XtMemKeep
          inc     si
          cmp     si,XtMemSteps+7
          jb      short MemPointNext
          mov     byte [cs:MemSizePriznak],1
MemPointDone:
          popad
          ret

; ecx = speed, al = doubling, ah = step in it
XtMemKeep:
          xor     bx,bx
MemKeepFind:
          cmp     ah,[XtMemSteps+bx]
          jz      short MemKeepIt
          inc     bx
          cmp     bx,7
          jb      short MemKeepFind
          ret
MemKeepIt:
          mov     dl,7
          mul     dl
          add     bx,ax
          movzx   di,byte [NumberMemTest]
          movzx   ax,byte [XtMemCols+di]
          imul    ax,ax,70
          add     bx,ax
          shl     bx,2
          mov     [XT_memgr+bx],ecx
          ret

MSBgrapf:
          call    XtMemPoint
          xor     edx,edx
          div     dword [DivMastabaMemSpeed]
          mov     bx,464+8
          sub     bx,ax
          mov     dx,373
          add     dx,bp
          or      bp,bp
          jnz     short NoOnePoint1
          mov     [LastPointInMemGrp],bx
NoOnePoint1:
          mov     ax,dx
          mov     cx,1
          mov     dx,[LastPointInMemGrp]
          mov     [LastPointInMemGrp],bx
          cmp     bx,dx
          jz      short CheckKoord
          jb      short ThisPointNoBig
          push    bx
          sub     bx,dx
          mov     cx,bx
          pop     bx
          sub     bx,cx
          jmp     short CheckKoord
ThisPointNoBig:
          sub     dx,bx
          mov     cx,dx
CheckKoord:
          cmp     bx,280
          jb      short VrongGraph
          cmp     bx,471
          jbe     short NotVrongGraph
VrongGraph:
          mov     bx,280
          mov     cx,1
NotVrongGraph:
          cmp     cx,192
          jb      short VrongLineInMemGrp
          mov     cx,1
VrongLineInMemGrp:
          ret
; ENDP MSBgrapf

GetSpeedMashtab:
          mov     byte [NumYposSeekMashtab],30
          jmp     short GoToGetSpeedMashtab
GetSeekMashtab:
          mov     byte [NumYposSeekMashtab],29
GoToGetSpeedMashtab:
          push    bx
          sub     eax,eax
          mov     ax,si

          mov     ebx,eax
          mov     cx,7
LoopNextNumSeekMashtab:
          push    eax
          push    ebx
          push    cx
          mov     cx,6
          mov     di,NumSeekMashtab
          call    BinToAscDecH
          call    NZInMes
          sub     edx,edx
          mov     ebx,150
          div     ebx
          cmp     ax,999
          jb      short No4razr
          sub     eax,eax
No4razr:
          mov     cx,3
          mov     di,NumXSpeedMastab
          call    BinToAscDec
          call    NZInMes

          mov     si,SeekMashtab
          call    ColorStr6x8
          pop     cx
          pop     ebx
          pop     eax
          add     eax,ebx
          sub     byte [NumYposSeekMashtab],4
          loop    LoopNextNumSeekMashtab
          pop     bx
          ret
; ENDP GetSeekMashtab
; ENDP GetSpeedMashtab

MemTimingTest:
          cmp     byte [ErrConfig],1
          jz      CanNotDetectMemAndCacheSpeed

          POST    11h
          mov     si,MesDetMemSpeed
          call    ColorStr6x8

          cmp     dword [Mhz],18771
          jb      short CpuSpeed266AndFast
          mov     byte [cs:MemSizePriznak],0
CpuSpeed266AndFast:

          mov     cx,200

          call    GetMemPeakBandwidth32
          mov     ebx,eax
          shr     eax,1
          add     ebx,eax
          call    GetMemPeakBandwidth64
          cmp     ebx,eax
          jb      short Get32LineSizePeakBand
          mov     ebx,eax
          shr     eax,1
          add     ebx,eax
          call    GetMemPeakBandwidth128
          cmp     ebx,eax
          jb      short Get64LineSizePeakBand

Get128LineSizePeakBand:
          call    GetMemPeakBandwidth128
          mov     [NumAveraging1],eax
          call    GetMemPeakBandwidth128
          mov     [NumAveraging2],eax
          call    GetMemPeakBandwidth128
          mov     [NumAveraging3],eax
          call    GetMemPeakBandwidth128
          mov     [NumAveraging4],eax
          call    GetMemPeakBandwidth128
          mov     [NumAveraging5],eax
          jmp     short DetectAveragingPeakBand

Get64LineSizePeakBand:
          call    GetMemPeakBandwidth64
          mov     [NumAveraging1],eax
          call    GetMemPeakBandwidth64
          mov     [NumAveraging2],eax
          call    GetMemPeakBandwidth64
          mov     [NumAveraging3],eax
          call    GetMemPeakBandwidth64
          mov     [NumAveraging4],eax
          call    GetMemPeakBandwidth64
          mov     [NumAveraging5],eax
          jmp     short DetectAveragingPeakBand

Get32LineSizePeakBand:
          call    GetMemPeakBandwidth32
          mov     [NumAveraging1],eax
          call    GetMemPeakBandwidth32
          mov     [NumAveraging2],eax
          call    GetMemPeakBandwidth32
          mov     [NumAveraging3],eax
          call    GetMemPeakBandwidth32
          mov     [NumAveraging4],eax
          call    GetMemPeakBandwidth32
          mov     [NumAveraging5],eax
DetectAveragingPeakBand:
          call    GetMaxAveraging5
          mov     [MSpeedIdx],eax

          call    ClearHMSblock

          mov     di,ResCacheSpeedRepl
          call    GetBlockSizeForTesting
          align 2
NextMemBlockToScan:
          push    ax
          push    ecx
          sub     ecx,CacheMissCor
          mov     ebx,ecx
          push    di

          call    MemSpeedBlockMovsdPrg

          call    MemSpeedBlockForZamerRepl

          pop     di
          pop     ecx
          stosd
          pop     ax
          shl     ecx,1
          dec     al
          or      al,al
          jnz     short NextMemBlockToScan

          mov     di,ResCacheSpeedLodsd
          call    GetBlockSizeForTesting
          align 2
NextMemBlockToScanLodsd:
          push    ax
          push    ecx
          sub     ecx,CacheMissCor
          mov     ebx,ecx

          call    MemSpeedBlockLodsdPrg

          call    MemSpeedBlockForZamerLodsd

          pop     ecx

          stosd
          pop     ax
          shl     ecx,1
          dec     al
          or      al,al
          jnz     short NextMemBlockToScanLodsd

          mov     di,ResCacheSpeedStosd
          call    GetBlockSizeForTesting
          align 2
NextMemBlockToScanStosd:
          push    ax
          push    ecx
          sub     ecx,CacheMissCor
          mov     ebx,ecx
          push    di

          call    MemSpeedBlockStosdPrg

          call    MemSpeedBlockForZamerStosd

          pop     di
          pop     ecx
          stosd
          pop     ax
          shl     ecx,1
          dec     al
          or      al,al
          jnz     short NextMemBlockToScanStosd

          cmp     byte [FeatureFlagMMX],1
          jnz     NotMMXCPUForCacheSpeed

          mov     si,MesMMXMemSpeed
          call    ColorStr6x8

          call    ClearHMSblock

          mov     di,ResCacheSpeedMovsq
          call    GetBlockSizeForTesting
          align 2
NextMemBlockToScanMovsq:
          push    ax
          push    ecx
          sub     ecx,CacheMissCor
          mov     ebx,ecx
          push    di

          mov     esi,[cs:AdrHMS]
          mov     edi,esi
          shr     ecx,5
          call    MemSpeedBlockMovsqPrg

          call    MemSpeedBlockForZamerMovsq

          pop     di
          pop     ecx
          cld
          stosd
          pop     ax
          shl     ecx,1
          dec     al
          or      al,al
          jnz     short NextMemBlockToScanMovsq

          mov     di,ResCacheSpeedLodsq
          call    GetBlockSizeForTesting
          align 2
NextMemBlockToScanLodsq:
          push    ax
          push    ecx
          sub     ecx,CacheMissCor
          mov     ebx,ecx
          push    di

          mov     esi,[cs:AdrHMS]
          shr     ecx,5
          call    MemSpeedBlockLodsqPrg

          call    MemSpeedBlockForZamerLodsq

          pop     di
          pop     ecx
          cld
          stosd
          pop     ax
          shl     ecx,1
          dec     al
          or      al,al
          jnz     short NextMemBlockToScanLodsq

          mov     di,ResCacheSpeedStosq
          call    GetBlockSizeForTesting
          align 2
NextMemBlockToScanStosq:
          push    ax
          push    ecx
          sub     ecx,CacheMissCor
          mov     ebx,ecx
          push    di

          mov     esi,[cs:AdrHMS]
          shr     ecx,5
          call    MemSpeedBlockStosqPrg

          call    MemSpeedBlockForZamerStosq

          pop     di
          pop     ecx
          cld
          stosd
          pop     ax
          shl     ecx,1
          dec     al
          or      al,al
          jnz     short NextMemBlockToScanStosq

NotMMXCPUForCacheSpeed:

          cmp     byte [IntelProcessor],1
          jnz     short NotIntelCPUForDetectCacheSize
          cmp     byte [CPUfamily],6
          jb      short NotIntelCPUForDetectCacheSize
          cmp     byte [CPUmodel],6
          jb      short NotIntelCPUForDetectCacheSize

          xor     dx,dx                 ; one bit for each cache: 6 MB is the 4 MB block
          bsr     cx,[DataCacheL1]
          jz      short XtNoBitL1
          bts     dx,cx
XtNoBitL1:
          bsr     cx,[CacheL2]
          jz      short XtNoBitL2
          bts     dx,cx
XtNoBitL2:
          bsr     cx,[CacheL3]
          jz      short XtNoBitL3
          bts     dx,cx
XtNoBitL3:
          or      dx,dx
          jz      NotIntelCPUForDetectCacheSize
          mov     cx,1
NextByteStrInIntelCache:
          shr     dx,1
          test    dl,100b
          jz      short NotDetectIntelCache
          mov     di,ResultsNew
          add     di,cx
          mov     al,1
          cld
          stosb
          inc     byte [AllCache]
NotDetectIntelCache:

          inc     cl
          mov     bl,[cs:MemSizePriznak]
          add     bl,10
          cmp     cl,bl
          jnz     short NextByteStrInIntelCache
          jmp     short IntelPrgCacheDetected

          cmp     byte [CyrixProcessor],1
          jnz     short NotCyrixCPUForDetectCacheSize
          cmp     byte [CPUfamily],6
          jb      short NotCyrixCPUForDetectCacheSize

DetectCacheSizeThisOutWriteTests:
          mov     si,ResCacheSpeedStosd
          jmp     short GoCalcCacheInfo

NotIntelCPUForDetectCacheSize:
NotCyrixCPUForDetectCacheSize:

          mov     si,ResCacheSpeedRepl
          mov     eax,[ResCacheSpeedRepl]
          cmp     eax,[ResCacheSpeedLodsd]
          ja      short ResultsCacheSpeedMax
          mov     si,ResCacheSpeedLodsd
ResultsCacheSpeedMax:

GoCalcCacheInfo:
          mov     cx,1
NextByteStr:
          mov     di,ResultsNew
          mov     eax,[si+4]
          mov     ebx,[si+4+4]
          cmp     eax,ebx
          jbe     short Nextbyte
          push    ebx
          mov     ebx,100
          mul     ebx
          pop     ebx
          sub     edx,edx
          div     ebx
          cmp     eax,127               ; Кэш найден если медленнее предыдущего на 27%
          jb      short Nextbyte
          add     di,cx
          mov     al,1
          cld
          stosb
          inc     byte [AllCache]
Nextbyte:
          add     si,4
          inc     cl
          mov     al,[cs:MemSizePriznak]
          add     al,10
          cmp     cl,al
          jnz     short NextByteStr

IntelPrgCacheDetected:

          mov     si,ResultsNew
          mov     ax,[si]
          or      ax,ax
          jz      short CanNotDetectMemAndCacheSpeed
          mov     byte [cs:MemSizePriznak],0
CanNotDetectMemAndCacheSpeed:
          ret
; ENDP MemTimingTest

; The test of extended memory. As with the drive test, one is asked first; with a
; drive test from the command line it is left out, with L it runs in any case.
; al: 1Bh if all tests are to end
XtMemTest:
          cmp     byte [PriznMemLoop],1
          jz      short XtMemStart
          cmp     byte [SkipDriveSelect],0
          jnz     short XtMemNo
          call    ClearWindowMesages
          mov     si,MesAskMem
          call    ColorStr6x8
          mov     ax,404                ; where Drive Selection will be
          mov     bx,36
          mov     cx,124
          mov     dx,6*8
          mov     bp,3+8
          call    ColorFrame
          mov     si,MesMemWindow
          call    ColorStr6x8
XtMemAsk:
          call    GetCh
          cmp     al,1Bh
          jz      short XtMemAnswer
          cmp     al,0x20
          jz      short XtMemAnswer
          cmp     al,0Dh
          jnz     short XtMemAsk
XtMemAnswer:
          push    ax
          call    ClearRightScreen
          pop     ax
          cmp     al,1Bh
          jz      short XtMemNoKey
          cmp     al,0x20
          jz      short XtMemNo
XtMemStart:
          call    ClearWindowMesages
          mov     si,MesESC
          call    ColorStr6x8
          call    InitXMSAccess         ; its 4 GB limits, in case the BIOS changed them
          call    CheckMemory
          cmp     al,1Bh
          jz      short XtMemNoKey
          cmp     al,0x20
          jz      short XtMemNoFault
          call    ClearWindowMesages
          mov     al,2
          call    XtMemMap
          cmp     byte [SkipDriveSelect],0
          jnz     short XtMemNoFault
          call    GetCh
XtMemNoFault:
          call    ClearRightScreen
XtMemNo:
          call    ClearWindowMesages
          mov     si,MesESC
          call    ColorStr6x8
          xor     al,al
XtMemNoKey:
          ret

; The test's window: al = 0 at the start of a pass, 1 a block done, 2 the end
XtMemMap:
          pushad
XtMemMapMore:
          mov     [XT_mwhat],al
          mov     ax,13                 ; XT_MEM
          call    XtRun
          mov     cx,[XT_nlines]
          jcxz    XtMemNoLines
          mov     di,XT_line
XtMemNextLine:
          mov     si,[di]
          call    ColorStr6x8
          inc     di
          inc     di
          loop    XtMemNextLine
XtMemNoLines:
          mov     si,XT_mbox
          mov     di,2
XtMemNextBox:
          mov     ax,[si]
          mov     bx,[si+2]
          mov     cx,[si+4]
          mov     dx,[si+6]
          movzx   bp,byte [si+8]
          jcxz    XtMemNoBox
          call    Rectangle
XtMemNoBox:
          add     si,9
          dec     di
          jnz     short XtMemNextBox
          mov     al,3
          cmp     byte [XT_mmore],0
          jnz     XtMemMapMore
          popad
          ret

CheckMemory:
          cmp     byte [PriznMemLoop],1
          jz      short LoopMemTestDetected
          mov     si,MesPressL
          call    ColorStr6x8
LoopMemTestDetected:

NextLoopMemTest:
          mov     byte [XT_mstep],0
          mov     byte [MemTestExit],0
          mov     eax,[cs:AdrHMS]
          mov     [XT_mbase],eax
          mov     eax,[XMSmemLength]
          sub     eax,64*1024
          mov     [XT_mtotal],eax

          cmp     byte [PriznMemLoop],1
          jnz     short NormalMemTest
          call    ClearWindowMesages3
          inc     dword [MemCheckCounter]
          mov     eax,[MemCheckCounter]
          cmp     eax,99999
          jz      MemTestPass

NormalMemTest:
          mov     eax,[MemCheckCounter]
          mov     [XT_mloop],eax
          mov     al,0
          call    XtMemMap
          call    GetCheckSum
          mov     [MemCheckSum],ebx
          jc      short TestingMemSkipped
          call    MemXorA5
          jc      short TestingMemSkipped
          call    MemXor0F
          jc      short TestingMemSkipped
          call    MemRor
          jc      short TestingMemSkipped
          call    MemXorF0
          jc      short TestingMemSkipped
          call    MemXorFF
          jc      short TestingMemSkipped
          call    MemXor0F
          jc      short TestingMemSkipped
          call    MemRol
          jc      short TestingMemSkipped
          call    MemXor5A
          jc      short TestingMemSkipped
          call    MemXorF0
          jc      short TestingMemSkipped
          call    GetCheckSum
          jc      short TestingMemSkipped
          cmp     ebx,[MemCheckSum]
          jnz     short CheckMemFailed
          cmp     byte [XT_mbad],0
          jnz     short CheckMemFailed
          cmp     byte [PriznMemLoop],1
          jnz     short MemTestPass
          call    WriteRndToMem
          jmp     NextLoopMemTest

CheckMemFailed:
          mov     byte [XT_mbad],1
MemTestPass:
          xor     al,al
TestingMemSkipped:                      ; al: the key
          call    ClearWindowMesages3
          ret
; ENDP CheckMemory

WriteRndToMem:
          mov     edi,[cs:AdrHMS]
          mov     ecx,[XMSmemLength]
          sub     ecx,64*1024
          cld

          push    es

          sub     ax,ax
          mov     es,ax

          mov     eax,0FFFFFFFFh
          call    Rnd
          align 2
NextDwordForRnd:

                   db 66h,67h,0ABh      ;Stosd
          call    DetectKeyPressed
          dec     ecx
          jnz     short NextDwordForRnd

          pop     es

          jmp     EndOfMemTestNotBar

GetCheckSum:
          mov     esi,[cs:AdrHMS]
          xor     ebx,ebx
          mov     ecx,[XMSmemLength]
          sub     ecx,64*1024
          cld

          push    ds

          sub     ax,ax
          mov     ds,ax

          align 2
NextDwordForCheckSum:
                   db 66h,67h,0ADh      ;Lodsd
          add     ebx,eax
          call    DetectKeyPressed
          dec     ecx
          jnz     short NextDwordForCheckSum

          pop     ds

          jmp     EndOfMemTest

MemRor:
          mov     edi,[cs:AdrHMS]
          mov     ecx,[XMSmemLength]
          sub     ecx,64*1024

          push    es
          sub     ax,ax
          mov     es,ax
          align 2
NextDwordForRor:
          ror     dword [es:edi],15
          add     edi,4
          call    DetectKeyPressed
          dec     ecx
          jnz     short NextDwordForRor
          pop     es

          jmp     EndOfMemTest
MemRol:
          mov     edi,[cs:AdrHMS]
          mov     ecx,[XMSmemLength]
          sub     ecx,64*1024

          push    es
          sub     ax,ax
          mov     es,ax
          align 2
NextDwordForRol:
          rol     dword [es:edi],15
          add     edi,4
          call    DetectKeyPressed
          dec     ecx
          jnz     short NextDwordForRol
          pop     es

          jmp     short EndOfMemTest
MemXorFF:
          mov     ebx,0FFFFFFFFh
          jmp     short GoToTestMemXor
MemXorF0:
          mov     ebx,0F00FF00Fh
          jmp     short GoToTestMemXor
MemXor0F:
          mov     ebx,00FF00FF0h
          jmp     short GoToTestMemXor
MemXorA5:
          mov     ebx,0AA55AA55h
          jmp     short GoToTestMemXor
MemXor5A:
          mov     ebx,055AA55AAh
GoToTestMemXor:
          mov     edi,[cs:AdrHMS]
          mov     ecx,[XMSmemLength]
          sub     ecx,64*1024

          push    es
          sub     ax,ax
          mov     es,ax
          align 2
NextDwordForXor:
          xor     [es:edi],ebx
          add     edi,4
          call    DetectKeyPressed
          dec     ecx
          jnz     short NextDwordForXor
          pop     es

EndOfMemTest:
          inc     byte [XT_mstep]
EndOfMemTestNotBar:
          cmp     byte [MemTestExit],1
          jz      short GetCheckSumExit
          clc
          ret
GetCheckSumExit:
          stc
          ret
; ENDP MemXor5A
; ENDP MemXorA5
; ENDP MemXor0F
; ENDP MemXorF0
; ENDP MemXorFF
; ENDP MemRol
; ENDP MemRor
; ENDP GetCheckSum
; ENDP WriteRndToMem

          align 2
DetectKeyPressed:
          cmp     cx,1
          jnz     short Not256testing

          push    ds
          push    es

          mov     ax,Dseg
          mov     ds,ax
          mov     es,ax

          pushf
          push    si
          push    ebx
          mov     [XT_msum],ebx
          lea     eax,[ecx-1]
          mov     [XT_mleft],eax
          mov     al,1
          call    XtMemMap
          call    WaitingAndGetCh
          cmp     al,1Bh
          jz      short KeyDetect
          cmp     al,0x20
          jnz     short LoopKeyDetect
KeyDetect:
          mov     ecx,1
          mov     byte [MemTestExit],1
LoopKeyDetect:
          push    ax
          or      al,32
          cmp     ax,016Ch              ;l
          jnz     short NotLPressed
          mov     byte [PriznMemLoop],1
          call    ClearWindowMesages3
NotLPressed:
          pop     ax
          pop     ebx
          pop     si
          popf

          pop     es
          pop     ds
Not256testing:
          ret
; ENDP DetectKeyPressed

MahtabMemSpeed:
          mov     si,ResCacheSpeedRepl
          xor     ebx,ebx
          mov     cx,13*6-1
          cld
NextResultMemSpeed:
          lodsd
          cmp     ebx,eax
          ja      short NotChangeResultMemSpeed
          mov     ebx,eax
NotChangeResultMemSpeed:
          loop    NextResultMemSpeed

          mov     [L1FastRes],ebx
          mov     eax,10
          xchg    eax,ebx
          shr     eax,12
          sub     edx,edx
          div     ebx
          mul     ebx
          add     eax,ebx
          push    eax
          shl     eax,5
          mov     [DivMastabaMemSpeed],eax
          pop     eax

          mov     cx,5
          mov     ebx,eax
          mov     di,NumHkala5
          call    BinToAscDecH
          call    NZInMes
          add     eax,ebx
          mov     di,NumHkala4
          call    BinToAscDecH
          call    NZInMes
          add     eax,ebx
          mov     di,NumHkala3
          call    BinToAscDecH
          call    NZInMes
          add     eax,ebx
          mov     di,NumHkala2
          call    BinToAscDecH
          call    NZInMes
          add     eax,ebx
          mov     di,NumHkala1
          call    BinToAscDecH
          call    NZInMes

          mov     di,NumBSHkala
          mov     eax,4
          mov     cl,[cs:MemSizePriznak]
          shl     ax,cl
          mov     bl,6
NextPrnBSHkala:
          mov     cx,5
          call    BinToAscDecH
          call    NZInMes
          shl     ax,2
          add     di,8
          dec     bl
          jnz     short NextPrnBSHkala
          ret
; ENDP MahtabMemSpeed

          align 2
GetTSCdata:
          cmp     byte [DetectViaMSR],0
          jz      short GetClockViaRDTSC
          mov     ecx,10h
                   db 0Fh,32h           ;rdmsr
          ret
GetClockViaRDTSC:
                   db 0Fh,31h           ;rdtsc
          ret
; ENDP GetTSCdata

          align 16
CpuSpeedTest:
          push    ebp
          push    ebx
          push    ecx
          push    edx
          push    di
          call    StartNewTimer
                   times 33*ForCpuTest+1 db 90h
StartCPUTestingInstr:
          cmp     byte [FPUcheck],1
          jnz     short CoProcessorNotFound
                                        ;******FractalFPU*****
                                        ;          jmp      SkipFractalFPU
          finit
          fld1
          fldl2t
          fldpi
          fidiv   word [cs:TUDY320]
          mov     bx,0FA00h
TUDY:
          mov     cx,64
          fsub    st2,st0
          fld1
PAINT:
          fld     st0
          fld     st4
          mov     dl,100
CIKL:
          fld     st1
          fmul    st0,st0
          fld     st1
          fmul    st0,st0
          fsubp   st1,st0
          fadd    st0,st3
          fld     st2
          fmul    st0,st2
          fadd    st0,st0
          fadd    st0,st7
          fst     st2
          fabs
          fcomp   st6
          fstsw   ax
          fstp    st2
          sahf
          jnc     short EndCalc
          dec     dx
          jnz     short CIKL
EndCalc:
          fcompp
          dec     bx
                                        ;          mov      [bx],dl
Snova:
          fsub    st0,st1
          loop    PAINT
NewString:
          fcomp   st1
          jnz     short TUDY
SkipFractalFPU:
          jmp     short BuildFractal
CoProcessorNotFound:

          sub     bx,bx
          mov     si,32
Rou1:
          mov     di,-127
          dec     si
Col1:
          inc     di
          je      short Rou1
          sub     bp,bp
          mov     cl,46
Calc1:
          lea     bp,[bp+di+127]
          add     ax,si
          push    ax
          imul    bp
          sar     ax,5
          inc     ax
          pop     dx
          push    ax
          push    dx
          mov     ax,bp
          imul    bp
          mov     bp,ax
          pop     dx
          mov     ax,dx
          imul    dx
          mov     dx,ax
          pop     ax
          jb      short Paint11
          sub     bp,dx
          push    ax
          mov     ax,bp
          sar     ax,6
          mov     bp,ax
          pop     ax
          loop    Calc1
Paint11:
                                        ;  mov [bx],cl
          sub     ax,ax
          inc     bx
          jne     short Col1

BuildFractal:
                                        ;******Fractal******
                                        ;          jmp      SkipFractal
          sub     bx,bx
          mov     si,32
Rou:      mov     di,-89
          dec     si
Col:      inc     di
          je      short Rou
          sub     bp,bp
          mov     cl,46
Calc:     lea     bp,[bp+di+127]
          add     ax,si
          push    ax
          imul    bp
          sar     ax,5
          inc     ax
          pop     dx
          push    ax
          push    dx
          mov     ax,bp
          imul    bp
          mov     bp,ax
          pop     dx
          mov     ax,dx
          imul    dx
          mov     dx,ax
          pop     ax
          jb      short Paint1
          sub     bp,dx
          push    ax
          mov     ax,bp
          sar     ax,6
          mov     bp,ax
          pop     ax
          loop    Calc
Paint1:                                 ;  mov [bx],cl
          sub     ax,ax
          inc     bx
          jne     short Col
FPUfractalOK:

SkipFractal:
          push    ebp
          mov     ebp,esp
          sub     esp,0028h*2
          mov     dword [bp-12h*2],0000
          mov     eax,66
          mov     [bp-14h*2],eax
CounterCpuTestProc32:
          mov     eax,[bp-0Ah*2]
          sub     eax,[bp-0Ah*2]
          cmp     eax,0800h
          jne     short NotEndCpuTestProc132
          jmp     short EndCpuTestProc32
NotEndCpuTestProc132:
          mov     eax,03h
          push    eax
          push    dword [bp-0Ch*2]
          mov     word [bp-0Fh*2],05h
          mov     dword [bp-10h*2],0FFF0h
          inc     eax
          pop     dword [bp-0Ch*2]
          pop     eax
          cmp     eax,03h
          je      short NotEndCpuTestProc232
          jmp     short EndCpuTestProc32
NotEndCpuTestProc232:
          mov     dword [bp-04h*2],0
NextTestCpuInstr32:
          push    dword [bp-04h*2]
          mov     eax,[bp-06h*2]
          add     eax,[bp-08h*2]
          mov     [bp-06h*2],eax
          pop     dword [bp-04h*2]
          inc     dword [bp-04h*2]
          cmp     dword [bp-04h*2],07D0h
          jl      short NextTestCpuInstr32
          inc     dword [bp-12h*2]
          mov     eax,[bp-14h*2]
          cmp     [bp-12h*2],eax
          jl      CounterCpuTestProc32
EndCpuTestProc32:
          mov     esp,ebp
          pop     ebp
SkipSorting:
          push    es
          push    ds
          push    cs
          pop     ds
          mov     ax,[cs:EndProgramCS]
          mov     es,ax

          mov     di,[cs:CounterCPUspeed]

          mov     si,String_-34
          add     si,di
          cld
          mov     ecx,14
          push    ecx
          rep movsd
          pop     ecx
          mov     esi,edi
          sub     esi,14*4

          push    es
          pop     ds

          mov     ebx,2
NextMoveString:
          push    ecx
          rep movsd
          pop     ecx
          dec     ebx
          jnz     short NextMoveString

FlagSet:
          mov     si,[cs:CounterCPUspeed]
          sub     edx,edx
          mov     ecx,14*4*3
NextDwordForSorting:
          mov     edi,esi
          lodsd
          mov     ebx,eax
          lodsd
          cmp     eax,ebx
          jng     short NoBig
          stosd
          mov     eax,ebx
          stosd
          inc     edx
NoBig:
          sub     esi,4
          dec     ecx
          jnz     short NextDwordForSorting
          or      edx,edx
          jnz     short FlagSet

          pop     ds
          pop     es
SkipLodsMovs:
          jmp     short EndCPUTestingInstr
String_            db '< System Speed Test 1.0 -st String Of Buble Sorting ...>'

                   times ForCpuTest db 90h

EndCPUTestingInstr:

          call    StopNewTimer
          pop     di
          pop     edx
          pop     ecx
          pop     ebx
          pop     ebp
          ret

          align 16

EndProgramCS       dw 0
CounterCPUspeed    dw 0
TUDY320            dw 320
; ENDP CpuSpeedTest

GetMicrocodeRev:
          POST    13h,8Bh
          mov     ecx,8Bh
          xor     eax,eax
          xor     edx,edx
                   db 0Fh,30h           ;wrmsr
          mov     eax,1

          cpuid

          mov     ecx,8Bh
                   db 0Fh,32h           ;rdmsr
          inc     edx
          mov     [MicrocodeRev],edx
          ret
; ENDP GetMicrocodeRev

GetOriginalIntelClock:
          cmp     byte [IntelProcessor],1
          jnz     NotIntelCPUForOriginalClock
          cmp     byte [CPUfamily],06h
          jz      short P6FamilyForOriginalClock
          cmp     byte [CPUfamily],0Fh
          jnz     NotIntelCPUForOriginalClock
          cmp     byte [IntelExtendedFamily],0
          jnz     NotIntelCPUForOriginalClock

          mov     bx,100

          cmp     byte [CPUmodel],2
          jb      OrigExternalClockDetected
          jz      short IntelP4ProcesorForOriginalClock

          jmp     NotIntelCPUForOriginalClock

IntelP4ProcesorForOriginalClock:
          mov     eax,[MSR0000002C]
          test    eax,80000000h
          jnz     short P4OriginalClockDetected
          mov     eax,[Win32MSR0000002C]
          test    eax,80000000h
          jz      NotIntelCPUForOriginalClock
P4OriginalClockDetected:
          shr     eax,16
          and     al,111b
          mov     bx,100
          or      al,al
          jz      short OrigExternalClockDetected
          mov     bx,133
          cmp     al,001b
          jz      short OrigExternalClockDetected
          mov     bx,200
          cmp     al,010b
          jz      short OrigExternalClockDetected
          mov     bx,100
          jmp     short OrigExternalClockDetected

P6FamilyForOriginalClock:
          call    LaterP6
          jc      NotIntelCPUForOriginalClock
          mov     eax,[MSR0000002A]
          test    eax,80000000h
          jnz     short P6OriginalClockDetected
          mov     eax,[Win32MSR0000002A]
          test    eax,80000000h
          jz      NotIntelCPUForOriginalClock

P6OriginalClockDetected:
          mov     bx,100
          test    eax,80000h            ;bit19
          jnz     short OrigExternalClockDetected
          mov     bx,133
          test    eax,40000h            ;bit18
          jnz     short OrigExternalClockDetected
          mov     bx,66
          test    eax,0C0000h           ;bit19:18
          jz      short OrigExternalClockDetected
          jmp     NotIntelCPUForOriginalClock

OrigExternalClockDetected:
          mov     [OriginalFSB],bx
          mov     ax,bx
          movzx   ebx,word [ClockRatio]
          cmp     ax,66
          jnz     short Not66MhzExtClock
          mov     eax,6667
          jmp     short Not133MhzExtClock
Not66MhzExtClock:
          cmp     ax,100
          jnz     short Not100MhzExtClock
          mov     eax,10000
          jmp     short Not133MhzExtClock
Not100MhzExtClock:
          cmp     ax,133
          jnz     short Not133MhzExtClock
          mov     eax,13333
Not133MhzExtClock:
          cmp     ax,200
          jnz     short Not200MhzExtClock
          mov     eax,20000
Not200MhzExtClock:

          cmp     word [CPUfamily],06*256+7;Katmai
          jnz     short NotKatmaiCore
          cmp     eax,6667
          jnz     short NotKatmaiCore
          mov     eax,10000
NotKatmaiCore:

          mov     [OriginalFSBExt],eax
          mul     ebx
          sub     edx,edx
          mov     ebx,10000
          div     ebx
          call    GetCorrectFrec
          mov     [OriginalFrequency],ax

NotIntelCPUForOriginalClock:
          ret
; ENDP GetOriginalIntelClock

VideoSpeedTest:
          push    es
          mov     ax,[EndProgram]
          mov     es,ax
          mov     ax,4F00h
          xor     di,di
          int     10h
          pop     es
          cmp     ax,004Fh
          jnz     VESAModeNotSupported
          mov     dword [VGASpeed],0

          push    es
          mov     ax,[EndProgram]
          mov     es,ax
          add     di,0Eh
          mov     si,[es:di]
          mov     ax,[es:di+2]
          pop     es
          push    ds
          mov     ds,ax
          sub     bl,bl
          mov     cx,64
          cld
GetNextVESAMode:
          lodsw
          cmp     ax,0FFFFh
          jz      short EndOfVESAModeLost
          cmp     ax,101h
          jnz     short VESA101hNotSupported
          or      bl,1b
VESA101hNotSupported:
          cmp     ax,102h
          jnz     short VESA102hNotSupported
          or      bl,10b
VESA102hNotSupported:
          cmp     ax,103h
          jnz     short VESA103hNotSupported
          or      bl,100b
VESA103hNotSupported:
          cmp     ax,104h
          jnz     short VESA104hNotSupported
          or      bl,1000b
VESA104hNotSupported:
          cmp     ax,105h
          jnz     short VESA105hNotSupported
          or      bl,10000b
VESA105hNotSupported:
          loop    GetNextVESAMode
EndOfVESAModeLost:
          pop     ds
          mov     [VESA101105],bl

          mov     word [VideoMode],101h
          mov     byte [AllTestVideoMode],0
NextVideoModeTesting:
          mov     al,[VESA101105]
          test    al,1
          jz      short CannotSetMode

          mov     ax,4F02h
          mov     bx,[VideoMode]
          or      bx,8000h
          int     10h
          jc      short CannotSetMode
          cmp     ax,004Fh
          jnz     short CannotSetMode
          inc     byte [AllTestVideoMode]

          push    es
          cld
          mov     ax,0A000h
          mov     es,ax
          xor     eax,eax
          xor     di,di
          mov     cx,16384
          rep stosd

          call    StartNewTimer

          sub     di,di
          mov     ch,64
          rep stosd
          sub     di,di
          mov     ch,64
          rep stosd
          sub     di,di
          mov     ch,64
          rep stosd

          call    StopNewTimer

          pop     es

          add     [VGASpeed],eax
CannotSetMode:
          shr     byte [VESA101105],1
          inc     word [VideoMode]
          cmp     word [VideoMode],106h
          jnz     NextVideoModeTesting
          movzx   ecx,byte [AllTestVideoMode]
          jcxz    TestNotCompliteSetMode
          mov     eax,[VGASpeed]
          xor     edx,edx
          div     ecx
          mov     [VGASpeed],eax
TestNotCompliteSetMode:
VESAModeNotSupported:
          ret
; ENDP VideoSpeedTest

DetectHdd:
          sub     eax,eax
          mov     [Tracks],eax
          mov     [Heads],eax
          mov     [Sectors],eax
          cmp     byte [WinNTPres],1
          jnz     short WinNTNotPresentsForDetectHdd
          cmp     dword [NumFixedDisk],0
          jz      short WinNTNotPresentsForDetectHdd
          mov     al,1Ch
          mul     dl
          mov     si,DriveBuffer
          add     si,ax
          mov     eax,[si]
          dec     eax
          mov     [Tracks],eax
          mov     eax,[si+8+4]
          mov     [Heads],eax
          mov     eax,[si+12+4]
          mov     [Sectors],eax
          jmp     Int13extNotSupport

WinNTNotPresentsForDetectHdd:

          or      dl,80h
          push    dx
          mov     ah,8
          int     13h
          pop     bx
          jc      DiskNotFound
          shr     dx,8
          inc     dx
          mov     [Heads],dx
          mov     al,cl
          and     al,3Fh
          mov     [Sectors],al
          xor     ax,ax
          and     cl,0C0h
          mov     al,cl
          shl     ax,2
          mov     al,ch
          inc     ax
          mov     [Tracks],ax
          mov     byte [Int13ExtSup],0
          cmp     byte [Int13ExtResetByComLine],1
          jz      Int13extNotSupport
          mov     dl,bl
          push    dx
          mov     ah,41h
          mov     bx,55AAh
          int     13h
          pop     dx
          jc      Int13extNotSupport
          cmp     bx,0AA55h
          jnz     Int13extNotSupport
          mov     ax,[EndProgram]
          mov     ds,ax
          sub     si,si
          mov     word [si],1Ah
          mov     ah,48h
          int     13h
          jc      short Int13extError

          mov     eax,[si+10h]          ;Total Number of Sect Low Dword
          mov     edx,[si+10h+4]        ;Total Number of Sect High Dword
          or      eax,eax
          jz      short Int13extError
          or      edx,edx               ; поддержка только 2000 GB
          jnz     short Int13extError
                                        ;          mov      ecx,[dword ds:si+18h];byte per sect
          push    es
          pop     ds
          mov     [TotalNumSectL],eax
                                        ;          mov      [TotalNumSectH],edx
          cmp     byte [Int13ExtSetByComLine],1
          jz      short SetInt13EByComLine
          cmp     eax,16514064
          jbe     short HardDrive84GBNotPresent
SetInt13EByComLine:

          cmp     eax,1024*128*63
          ja      short Enable255HeadsCHS
          mov     ebx,128*63
          div     ebx
          mov     [Tracks],eax
          mov     dword [Heads],128
          jmp     short Enable128HeadsCHSIsOK
Enable255HeadsCHS:
          mov     ebx,255*63
          div     ebx
          mov     [Tracks],eax
          mov     dword [Heads],255
Enable128HeadsCHSIsOK:
          mov     byte [Int13ExtSup],1
          mov     dword [Sectors],63
Int13extError:
          push    es
          pop     ds
HardDrive84GBNotPresent:
Int13extNotSupport:

          clc
DiskNotFound:
          ret
; ENDP DetectHdd

GetInt13Param:
          cmp     eax,1024
          jb      short Not1Gb
          call    GetHDDSizeInGB
          mov     cx,4
          mov     di,NumHddSizeGB
          call    BinToAscDec2

          call    DetectHDDnumbers
          mov     si,NumHddSizeGB
          jmp     short PropuskNumHddSize
Not1Gb:
          mov     cx,4
          mov     di,NumHddSizeMB
          call    BinToAscDec
          call    NZInMes
          call    DetectHDDnumbers
          mov     si,NumHddSizeMB
PropuskNumHddSize:
          call    NonZeroPrn
          call    ColorStr6x8
          mov     si,MesHddCol
          call    ColorStr6x8
          ret
; ENDP GetInt13Param

GetInt13ParamForRep:
          cmp     eax,1024
          jb      short Not1GbForRep
          call    GetHDDSizeInGB
          mov     cx,4
          mov     di,NumHddSizeGB
          call    BinToAscDec2

          call    DetectHDDnumbersForRep
          mov     si,MesHddSizeGB
          jmp     short PropuskNumHddSizeForRep
Not1GbForRep:
          mov     cx,4
          mov     di,NumHddSizeMB
          call    BinToAscDec
          call    NZInMes
          call    DetectHDDnumbersForRep
          mov     si,MesHddSizeMB
PropuskNumHddSizeForRep:
          call    PutToReportBuf
          ret
; ENDP GetInt13ParamForRep

BuildGraph:
          push    eax
          push    ebx
          push    edx
          push    cx
          inc     dword [HDDKolichProxodov]
          mov     eax,[NewTekushSpeed]
          xor     edx,edx
          movzx   ebx,word [MashtabHdd]
          div     ebx
          mov     edx,254
          cmp     eax,edx
          jbe     short CorrectMaxResult
          mov     eax,edx
CorrectMaxResult:

          cmp     dword [HDDKolichProxodov],1
          jnz     short NotTrack0Detected
          mov     [TekuhPointVert],ax
          mov     word [NumVertKoord],1
          mov     [SumVertKoord],eax
          mov     word [TekuhPointHor],0
          jmp     short HorKoordNoBig
NotTrack0Detected:
          add     [SumVertKoord],eax
          inc     word [NumVertKoord]
          mov     eax,298*2
          mul     dword [HDDKolichProxodov]
          div     dword [CounterHDDFastTest]

          cmp     ax,[TekuhPointHor]
          jbe     short HorKoordNoBig
          mov     cx,[TekuhPointHor]
          mov     [TekuhPointHor],ax
          shr     ax,1
          shr     cx,1
          add     ax,313
          add     cx,313
          push    ax
          push    cx
          sub     edx,edx
          mov     eax,[SumVertKoord]
          movzx   ebx,word [NumVertKoord]
          div     ebx
          mov     dx,[TekuhPointVert]
          mov     [TekuhPointVert],ax
          mov     bx,271
          sub     bx,ax
          mov     cx,271
          sub     cx,dx
          mov     dx,cx
          pop     cx
          pop     ax
          call    ColorLine

          sub     eax,eax
          mov     [SumVertKoord],eax
          mov     [NumVertKoord],ax
HorKoordNoBig:
          cmp     byte [Int13Error],1
          jnz     short Int13ErrorrNotDetected
          push    bp
          mov     bp,4
          mov     ax,[TekuhPointHor]
          shr     ax,1
          add     ax,313
          mov     cx,ax
          mov     bx,271
          mov     dx,bx
          sub     dx,[TekuhPointVert]
          call    ColorLine
          pop     bp
Int13ErrorrNotDetected:

          pop     cx
          pop     edx
          pop     ebx
          pop     eax
          ret
; ENDP BuildGraph

PrnTestingTrack:
          push    cx
          mov     cx,6
          mov     di,Track
          call    BinToAscDecH
          call    NZInMes
          mov     si,MesTimingSeek
          call    ColorStr6x8
          pop     cx
          ret
; ENDP PrnTestingTrack

GraphAntialising21:
          cmp     dword [HDDKolichProxodov],0
          jnz     short NoFirstStartAntialising21
          mov     [AntialisingPer1],eax
          ret
NoFirstStartAntialising21:
          push    ebx
          mov     ebx,[AntialisingPer1]
          mov     [AntialisingPer1],eax
          add     eax,ebx
          shr     eax,1
          pop     ebx
          ret
; ENDP GraphAntialising21

GraphAntialising31:
          cmp     byte [AntialisingSeed],3
          jz      short FullAntialisingSeedDetected31
          cmp     byte [AntialisingSeed],0
          jnz     short NoFirstStartAntialising31
          sub     ebx,ebx
          mov     [AntialisingPer2],ebx
          mov     [AntialisingPer3],ebx
NoFirstStartAntialising31:
          inc     byte [AntialisingSeed]
FullAntialisingSeedDetected31:
          push    ebx
          push    edx
          mov     edx,[AntialisingPer3]
          mov     ebx,[AntialisingPer2]
          mov     [AntialisingPer3],ebx
          mov     [AntialisingPer2],eax

          add     eax,ebx
          add     eax,edx

          sub     edx,edx
          movzx   ebx,byte [AntialisingSeed]
          div     ebx
          pop     edx
          pop     ebx
          ret
; ENDP GraphAntialising31

          align 2
ZeroResIfError:
          cmp     byte [Int13Error],1
          jnz     short NoErrorInNextTrackHdd
          sub     eax,eax
NoErrorInNextTrackHdd:
          ret
; ENDP ZeroResIfError

; CF set: the drive to be tested says that it doesn't spin
DriveStill:
          push    ax
          push    bx
          push    si
          mov     al,[TestingHDDnumber]
          inc     al
          or      al,80h
          xor     bx,bx
DriveStillNext:
          mov     si,bx
          add     si,si
          mov     si,[XtDrives+si]
          cmp     [si+41],al
          jz      short DriveStillFound
          inc     bx
          cmp     bl,8
          jb      short DriveStillNext
          jmp     short DriveStillDone  ; the carry is clear
DriveStillFound:
          cmp     byte [AtaStill+bx],1
          cmc                           ; 1: no borrow, so set; 0: clear
DriveStillDone:
          pop     si
          pop     bx
          pop     ax
          ret

HardDriveTest:
          mov     dword [AverageRNDAccess],0
          mov     al,[DefaultDrive]
          or      al,80h
          mov     [XT_drive],al
          mov     ax,5                  ; forget the last drive's graphs
          call    XtRun
          call    Setka

          mov     dl,[DefaultDrive]
          mov     [TestingHDDnumber],dl

          call    DetectHdd
          call    SetPieces             ;Определение параметров винта
          mov     cl,[TotalHDD]
          sub     cl,[TestingHDDnumber]

          mov     ax,[Int13ExtDriveCapable]
          mov     byte [Int13ExtSup],0
          shr     ax,cl
          jnc     short Int13ExtNotSupportForThisDrive
          mov     byte [Int13ExtSup],1
Int13ExtNotSupportForThisDrive:

          mov     byte [ForUscoren],32
          mov     eax,[Tracks]
          mov     cx,6
          mov     di,TotalTrack
          call    BinToAscDecH
          call    NZInMes

          mov     si,HDDResBuff
          mov     al,17*4
          mul     byte [DefaultDrive]
          add     si,ax
          mov     al,[Method]
          inc     al
          mov     [si+28],al
          mov     byte [si+66],0        ; the read speed is not invalid yet

          mov     eax,1                 ;Замер скорости позиционирования
          call    SeekTrack             ;для определения масштаба
          call    StartNewTimer
          mov     eax,[Tracks]
          dec     eax
          push    eax
          call    SeekTrack
          mov     eax,1
          call    SeekTrack
          pop     eax
          call    SeekTrack
          mov     eax,1
          call    SeekTrack
          call    StopNewTimer

          call    ZeroResIfError

          xor     edx,edx
          mov     ebx,50
          div     ebx
          mov     [SeekZamer],ax
          mov     byte [LineCorrect2],9
          mov     byte [LineCorrect],10
          mov     byte [LineCorrect4],8
          mov     byte [LineCorrect5],11
          mov     byte [LineCorrect1],7
          mov     byte [SeekProblem],0  ; the drive tested before may have had it
          call    DriveStill            ; no seek tests if the drive says it has nothing to move,
          jc      short HardSeekProblem
          cmp     ax,60                 ; or if it is too fast for that
          jb      short HardSeekProblem
          cmp     byte [Int13ExtSup],1
          jnz     short NoHardSeekProblem
          cmp     byte [WinPres],1
          jnz     short NoHardSeekProblem
HardSeekProblem:
          mov     byte [SeekProblem],1
          sub     byte [LineCorrect],3
          sub     byte [LineCorrect1],3
          sub     byte [LineCorrect2],3
          sub     byte [LineCorrect4],3
          sub     byte [LineCorrect5],3
NoHardSeekProblem:
          call    MashtabSeek
          call    PrnMesHddNumAndInt13Ext
          call    PrnATAFutures
          cmp     byte [SeekProblem],1
          jz      SkipSeekTest
          mov     si,MesTimingSeek
          call    ColorStr6x8
          mov     si,MesTrackSeekTime
          call    ColorStr6x8

          xor     eax,eax               ;  ***************************
          mov     [TotallSeekSpeed],eax ;  * ВЫЧИСЕНИЕ МАКСИМАЛЬНОГО *
          mov     [SumSeekSpeed],eax    ;  *   И СРЕДНЕГО ВРЕМЕНИ    *
          mov     [OldTotallSeekSpeed],eax;  *  ПОЗИЦИОНИРОВАНИЯ HDD   *
          mov     [ForUscoren],al       ;  ***************************
          mov     [RealTrack],eax
          mov     [HDDKolichProxodov],eax
          mov     [AntialisingSeed],al
          mov     si,MesAvgMaxSeekTime
          call    ColorStr6x8

          call    SeekTrack
          inc     eax
          call    SeekTrack
          dec     eax
          call    SeekTrack

          call    GetCounterTracksHDDForSeek

NextTestingTrackInHDDSeekTest:

          mov     eax,[RealTrack]
          call    PrnTestingTrack

          call    StartNewTimer

          call    SeekTrack
          sub     eax,eax
          call    SeekTrack
          call    StopNewTimer

          call    GraphAntialising31

          call    ZeroResIfError

          mov     [NewTekushSpeed],eax
          xor     edx,edx
          mov     ebx,24                ;При изменении необходима калибровка
          div     ebx                   ;конст. MashtabHddSeek

          push    eax
          add     [SumSeekSpeed],eax

          mov     eax,[SumSeekSpeed]
          mov     ebx,[HDDKolichProxodov]
          inc     ebx
          sub     edx,edx
          div     ebx
          mov     [AverageSeek],eax
          mov     cx,2
          mov     di,AvgSeekSpeed
          call    BinToAscDec2
          pop     eax

          cmp     [OldTotallSeekSpeed],eax
          jae     short NoMaxResDetect

          mov     [OldTotallSeekSpeed],eax
          mov     [MaxSeek],eax
          mov     cx,3
          mov     di,MaxSeekSpeed
          call    BinToAscDec2
NoMaxResDetect:
          mov     si,AvgMaxSeekTime
          call    ColorStr6x8

          mov     bx,[MashtabHddSeek]
          mov     [MashtabHdd],bx

          mov     bp,4+8
          call    BuildGraph

          call    WaitingAndGetCh

          cmp     al,1Bh
          jz      short HDDAverageMaxSeekTestSkipped
          cmp     al,0x20
          jnz     short HDDAverageMaxSeekTestNotSkipped
HDDAverageMaxSeekTestSkipped:
          mov     si,MesAvgMaxSkipped
          call    ColorStr6x8

          cmp     al,1Bh
          jz      ExitFromHardDriveTest
          jmp     short SkipSaveResultsMaxSeek

HDDAverageMaxSeekTestNotSkipped:

          sub     edx,edx
          mov     eax,[Tracks]

          dec     eax

          mul     dword [HDDKolichProxodov]
          div     dword [CounterHDDFastTest]
          mov     [RealTrack],eax

          mov     eax,[HDDKolichProxodov]
          cmp     eax,[CounterHDDFastTest]
          jb      NextTestingTrackInHDDSeekTest

          mov     si,HDDResBuff
          mov     al,17*4
          mul     byte [DefaultDrive]
          add     si,ax
          mov     eax,[MaxSeek]
          mov     [si],eax
          mov     eax,[AverageSeek]
          mov     [si+49],eax

SkipSaveResultsMaxSeek:                 ;****************************
          mov     si,MesRandomSeekTime  ;* ОПРЕДЕЛЕНИЕ СЛУЧАЙНОГО   *
          call    ColorStr6x8           ;* ВРЕМЕНИ ПОЗИЦИОНИРОВАНИЯ *
          sub     eax,eax               ;* ЖЕСТКОГО ДИСКА           *
          mov     [TotallSeekSpeed],eax ;****************************
          mov     [RealTrack],eax
          mov     byte [ForUscoren],32
          call    SeekToTrack0
          call    SetRnd

          cmp     byte [Method],1
          mov     cx,300
          jz      short LoopTestingAverageHddSeek
          mov     cx,100
LoopTestingAverageHddSeek:
          push    cx

          call    StartNewTimer
          mov     cx,8
NextSeekRandomTrack:
          mov     eax,[Tracks]
          call    Rnd
          mov     ebp,eax
          call    SeekTrack
          loop    NextSeekRandomTrack
          call    StopNewTimer

          call    ZeroResIfError

          add     [TotallSeekSpeed],eax
          mov     eax,ebp
          mov     cx,6
          mov     di,Track
          call    BinToAscDecH
          call    NZInMes
          mov     eax,[TotallSeekSpeed]
          xor     edx,edx
          mov     ebx,94
          div     ebx
          xor     edx,edx
          inc     dword [RealTrack]
          mov     ebx,[RealTrack]
          div     ebx
          mov     [AverageSeek],eax
          mov     cx,2
          mov     di,NumRandomSeekSpeed
          call    BinToAscDec2
          mov     si,MesTimingSeek
          call    ColorStr6x8
          mov     si,RandomResultSeek
          call    ColorStr6x8
          pop     cx
          call    WaitingAndGetCh
          cmp     al,1Bh
          jz      short HDDRandomSeekSkipped
          cmp     al,0x20
          jnz     short HDDRandomSeekNotSkipped
HDDRandomSeekSkipped:
          mov     si,MesSkipped
          mov     dword [si],20204D17h
          call    ColorStr6x8
          cmp     al,1Bh
          jz      ExitFromHardDriveTest
          jmp     short GoToSpeedSeekTimeTesting

HDDRandomSeekNotSkipped:
          FARLOOP loop, LoopTestingAverageHddSeek

          mov     si,HDDResBuff
          mov     al,17*4
          mul     byte [DefaultDrive]
          add     si,ax
          mov     eax,[AverageSeek]
          mov     [si+4],eax

GoToSpeedSeekTimeTesting:
          call    MashtabSeek
          call    PrnMesHddNumAndInt13Ext

          xor     eax,eax
          mov     [TotallSeekSpeed],eax
          mov     [OldTotallSeekSpeed],eax
          mov     [RealTrack],eax
          mov     [HDDKolichProxodov],eax
          mov     [AntialisingSeed],al
          mov     [TotallTTSpeed],eax
          mov     [ForUscoren],al

          inc     ax
          call    SeekTrack
          dec     ax
          call    SeekTrack
          inc     ax
          call    SeekTrack
          dec     ax

          call    GetCounterTracksHDDForSeek

NextSeekForTrackToTrackSeek:

          mov     eax,[RealTrack]
          call    PrnTestingTrack

          call    StartNewTimer         ;  ************************
          inc     eax                   ;  *  TRACK TO TRACK SEEK *
          call    SeekTrack             ;  *                      *
          dec     eax                   ;  ************************
          call    SeekTrack
          inc     eax
          call    SeekTrack

          call    StopNewTimer

          call    GraphAntialising31

          call    ZeroResIfError

          mov     [NewTekushSpeed],eax
          xor     edx,edx
          mov     ebx,38                ;При изменении необходима калибровка
          div     ebx                   ;конст. MashtabHddSeekTT

          add     [TotallTTSpeed],eax
          mov     byte [XT_ptser],3
          call    XtPoint

          mov     eax,[HDDKolichProxodov]
          inc     eax
          cmp     eax,[CounterHDDFastTest]
          jae     short SkipIfTrackToTrackEnd
          cmp     dword [CounterHDDFastTest],298
          jnz     short SkipIfTrackToTrackEnd
          mov     ebx,[Tracks]
          dec     ebx
          mul     ebx
          div     dword [CounterHDDFastTest]
          call    SeekTrack
SkipIfTrackToTrackEnd:

          mov     eax,[TotallTTSpeed]
          mov     ebx,[HDDKolichProxodov]
          xor     edx,edx
          inc     ebx
          div     ebx
          mov     [AverageTT],ax
          xor     dx,dx
          mov     cx,2
          mov     di,TTSpeed
          call    BinToAscDec2
          mov     si,ResultTT
          call    ColorStr6x8

          mov     bx,[MashtabHddSeekTT]
          mov     [MashtabHdd],bx

          mov     bp,2
          call    BuildGraph

          call    WaitingAndGetCh
          cmp     al,1Bh
          jz      short HDDTrackToTrackSeekTestSkipped
          cmp     al,0x20
          jnz     short HDDTrackToTrackSeekTestNotSkipped
HDDTrackToTrackSeekTestSkipped:
          mov     si,MesSkipped
          mov     dword [si],20204D17h
          call    ColorStr6x8
          cmp     al,1Bh
          jz      ExitFromHardDriveTest
          jmp     short SkipSeekTest

HDDTrackToTrackSeekTestNotSkipped:
          sub     edx,edx
          mov     eax,[Tracks]

          dec     eax

          mul     dword [HDDKolichProxodov]
          div     dword [CounterHDDFastTest]
          mov     [RealTrack],eax

          mov     eax,[HDDKolichProxodov]
          cmp     eax,[CounterHDDFastTest]
          jb      NextSeekForTrackToTrackSeek

          mov     si,HDDResBuff
          mov     al,17*4
          mul     byte [DefaultDrive]
          add     si,ax
          movzx   eax,word [AverageTT]
          mov     [si+8],eax
SkipSeekTest:
          call    PrnMesHddNumAndInt13Ext

          call    MashtabSeek

                                        ;Замер скорости чтения для определения масштаба
          mov     byte [ForUscoren],32
          mov     eax,[Tracks]
          shr     eax,4
          call    PrnTestingTrack
          push    eax
          call    WarmRead
          call    StartNewTimer
          call    ReadTrack
          call    StopNewTimer
          mov     ebx,eax
          pop     eax
          call    NextPiece
          call    PrnTestingTrack
          call    StartNewTimer
          call    ReadTrack
          call    StopNewTimer
          add     eax,ebx
          cmp     byte [Int13Error],1
          jnz     short NoErrorInReadForDetectMashtab
          mov     eax,2000000
NoErrorInReadForDetectMashtab:
          shr     eax,1
          mov     [ZamerReadEAX],eax
          mov     eax,[Tracks]
          shr     eax,1
          call    PrnTestingTrack
          push    eax
          call    WarmRead
          call    StartNewTimer
          call    ReadTrack
          call    StopNewTimer
          mov     ebx,eax
          pop     eax
          call    NextPiece
          call    PrnTestingTrack
          call    StartNewTimer
          call    ReadTrack
          call    StopNewTimer
          add     eax,ebx
          cmp     byte [Int13Error],1
          jnz     short NoErrorInReadForDetectMashtab2
          mov     eax,2000000
NoErrorInReadForDetectMashtab2:
          shr     eax,1
          cmp     eax,[ZamerReadEAX]
          ja      short ReadHDDResultFast
          mov     [ZamerReadEAX],eax
ReadHDDResultFast:

          sub     eax,eax
          mov     [TotallRandomAccess],eax
          mov     [RealTrack],eax
          call    SeekToCentre
          call    SetRnd

          cmp     byte [Method],1
          mov     cx,300
          jz      short LoopTestingRandomAccessHDD
          mov     cx,100
LoopTestingRandomAccessHDD:
          push    cx
          call    StartNewTimer         ;ОПРЕДЕЛЕНИЕ СЛУЧАЙНОГО
          call    RandomAccessTrack     ;ВРЕМЕНИ ДОСТУПА
          call    RandomAccessTrack
          call    RandomAccessTrack
          call    RandomAccessTrack
          call    StopNewTimer

          call    ZeroResIfError

          add     [TotallRandomAccess],eax

          inc     dword [RealTrack]
          mov     eax,[Tracks]
          call    Rnd
          mov     cx,6
          mov     di,Track
          call    BinToAscDecH
          call    NZInMes
          mov     eax,[TotallRandomAccess]
          xor     edx,edx
          mov     ebx,46
          div     ebx
          xor     edx,edx
          div     dword [RealTrack]
          mov     [AverageRNDAccess],eax
          mov     cx,2
          mov     di,NumRandomAccess
          call    BinToAscDec2
          mov     si,MesRandomAccess
          call    ColorStr6x8
          mov     si,MesTimingSeek
          call    ColorStr6x8
          pop     cx
          call    WaitingAndGetCh
          cmp     al,1Bh
          jz      short HDDRandomAccessSkipped
          cmp     al,0x20
          jnz     short HDDRandomAccessNotSkipped
HDDRandomAccessSkipped:
          call    PrnMesSkipped
          cmp     al,1Bh
          jz      ExitFromHardDriveTest
          jmp     short TestingReadSpeedHDD

HDDRandomAccessNotSkipped:
          loop    LoopTestingRandomAccessHDD

          mov     si,HDDResBuff
          mov     al,17*4
          mul     byte [DefaultDrive]
          add     si,ax
          mov     eax,[AverageRNDAccess]
          mov     [si+12],eax
          inc     byte [HDDTestComplite]

TestingReadSpeedHDD:

          mov     si,ResultBufferedHDD
          call    ColorStr6x8

                                        ;Замер скорости проверки для определения масштаба

          mov     eax,[Tracks]
          shr     eax,4
          call    PrnTestingTrack
          push    eax
          call    WarmVerify
          call    StartNewTimer
          call    SpeedTrack
          call    StopNewTimer
          mov     ebx,eax
          pop     eax
          call    NextPiece
          call    PrnTestingTrack
          call    StartNewTimer
          call    SpeedTrack
          call    StopNewTimer
          add     eax,ebx

          cmp     byte [Int13Error],1
          jnz     short NoErrorInVerifyForMashtab
          mov     eax,2000000
NoErrorInVerifyForMashtab:
          shr     eax,1
          mov     [ZamerSpeedEAX],eax
          mov     eax,[Tracks]
          shr     eax,1
          call    PrnTestingTrack
          push    eax
          call    WarmVerify
          call    StartNewTimer
          call    SpeedTrack
          call    StopNewTimer
          mov     ebx,eax
          pop     eax
          call    NextPiece
          call    PrnTestingTrack
          call    StartNewTimer
          call    SpeedTrack
          call    StopNewTimer
          add     eax,ebx

          cmp     byte [Int13Error],1
          jnz     short NoErrorInVerifyForMashtab2
          mov     eax,2000000
NoErrorInVerifyForMashtab2:
          shr     eax,1
          cmp     eax,[ZamerSpeedEAX]
          ja      short NextHDDResultFast
          mov     [ZamerSpeedEAX],eax
NextHDDResultFast:

          mov     byte [SkipVerify],1   ; the index always takes the read speed
          mov     eax,[ZamerReadEAX]
          mov     ebx,100
          mul     ebx
          sub     edx,edx
          mov     ebx,[ZamerSpeedEAX]
          or      ebx,ebx
          jz      short ReadSpeedNoBigThenVerify
          div     ebx
          cmp     ax,95
          ja      short ReadSpeedNoBigThenVerify
          mov     eax,[ZamerReadEAX]
          mov     [ZamerSpeedEAX],eax
          mov     byte [SkipVerify],1
ReadSpeedNoBigThenVerify:
          ; A drive with no rotating disk answers VERIFY at once, and the figure is
          ; no media speed. Random access under 4 ms, or over 300 MB/s, gives it away.
          mov     byte [VerifyBogus],0
          mov     eax,[AverageRNDAccess]
          or      eax,eax
          jz      short AccessTimeNotKnown
          cmp     eax,400
          jb      short VerifyIsBogus
AccessTimeNotKnown:
          mov     eax,[TestHeads]
          mul     dword [Sectors]
          mov     ebx,586161
          mul     ebx
          mov     ebx,[ZamerSpeedEAX]
          or      ebx,ebx
          jz      short VerifyIsBogus
          cmp     edx,ebx
          jae     short VerifyIsBogus
          div     ebx
          cmp     eax,300000
          jb      short VerifyIsMedia
VerifyIsBogus:
          mov     byte [VerifyBogus],1
          mov     byte [SkipVerify],1
          mov     eax,[ZamerReadEAX]
          mov     [ZamerSpeedEAX],eax   ; and so does the graph's scale
VerifyIsMedia:
          mov     si,HDDResBuff
          mov     al,17*4
          mul     byte [DefaultDrive]
          add     si,ax
          mov     al,[VerifyBogus]
          mov     [si+65],al

                                        ;*************************************
                                        ;******** Buffered read speed*********
                                        ;*************************************

          mov     si,ResultBufferedHDD
          call    ColorStr6x8

          mov     dword [ResHDDCacheSpeed],0
          mov     cx,2
          mov     byte [HeadNumber],0

NextResGetHDDCacheSpeed:
          push    cx
          call    GetHDDCacheSpeed
          push    eax
          sub     eax,eax
          mov     ax,cx
          mov     ebx,586161*16
          mul     ebx
          pop     ebx
          or      ebx,ebx
          jz      short HDDCacheSpeedError
          div     ebx
          jmp     short HDDCacheSpeedNoError
HDDCacheSpeedError:
          sub     eax,eax
HDDCacheSpeedNoError:
          cmp     eax,[ResHDDCacheSpeed]
          jb      short HDDCacheSpeedIsSmall

          mov     [ResHDDCacheSpeed],eax

          mov     cx,6
          mov     di,BufferedSpeedHDD
          call    SpeedToAsc
          call    NZInMes
          mov     si,MesBufferedSpeedHDD
          call    ColorStr6x8

HDDCacheSpeedIsSmall:
          pop     cx
          add     cx,4
          cmp     cx,127
          jb      short NextResGetHDDCacheSpeed

          mov     si,HDDResBuff
          mov     al,17*4
          mul     byte [DefaultDrive]
          add     si,ax
          mov     eax,[ResHDDCacheSpeed]
          mov     [si+29],eax

          cmp     byte [VerifyBogus],1
          jnz     short VerifyToBeTested
          mov     dword [si+16],0
          mov     al,[LineCorrect2]
          mov     [LineVerifyNA],al
          mov     si,MesVerifyNA
          call    ColorStr6x8
          jmp     GoToReadTrackInHDDtest
VerifyToBeTested:

          call    MashtabSpeed          ; ***************************
          xor     eax,eax               ; *   ВЫЧИСЛЕНИЕ СКОРОСТИ   *
                                        ; *   ПРОВЕРКИ ДОРОЖКИ      *
          mov     [TotallReadSpeed],eax ; ***************************
          mov     [MaxHDDtransfer],eax
          mov     [MinHDDtransfer],eax
          mov     [RealTrack],eax
          mov     [HDDKolichProxodov],eax
          mov     [AntialisingSeed],al

          call    SeekToTrack0

          call    GetCounterTracksHDD

NextTestingTrackInHDDVerify:
          sub     edx,edx
          mov     eax,[Tracks]
          div     dword [CounterHDDFastTest]
          cmp     byte [SmallPieces],1
          jz      short GoTo4TrackMethodInVerifyTrack
          cmp     eax,5
          jae     short GoTo4TrackMethodInVerifyTrack
          mov     eax,[RealTrack]
          call    PrnTestingTrack
          call    StartNewTimer
          call    SpeedTrack
          call    StopNewTimer

          jmp     short EndFullMethodInVerifyTrack
GoTo4TrackMethodInVerifyTrack:
          mov     eax,[RealTrack]
          call    FirstPiece
          call    PrnTestingTrack
          call    SpeedTrack
          sub     ebx,ebx
          mov     cx,4
NextTrackFrom4InVerify:
          call    NextPiece

          push    eax
          call    PrnTestingTrack
          call    StartNewTimer
          call    SpeedTrack
          call    StopNewTimer
          add     ebx,eax
          pop     eax

          call    ZeroResIfError
          jz      short EndFullMethodInVerifyTrack

          loop    NextTrackFrom4InVerify
          mov     eax,ebx
          shr     eax,2
EndFullMethodInVerifyTrack:

          push    eax                   ;Вычисление скорости чтения одного кластера
          mov     eax,[TestHeads]
          mul     dword [Sectors]
          mov     ebx,586161
          mul     ebx
          pop     ebx
          dec     ebx
          div     ebx

          call    ZeroResIfError

          call    GraphAntialising21

          mov     [NewTekushSpeed],eax
          mov     byte [XT_ptser],1
          call    XtPoint

          call    GetMinMaxHDDTransfer
          add     [TotallReadSpeed],eax

          mov     eax,[TotallReadSpeed]
          xor     edx,edx
          mov     ebx,[HDDKolichProxodov]
          inc     ebx
          div     ebx
          mov     [AverageSpeed],eax
          mov     cx,6
          mov     di,VerifySpeedHDD
          call    SpeedToAsc
          call    NZInMes
          mov     si,ResultSpeedHDD
          call    ColorStr6x8

          mov     bx,[MashtabHddRead]
          mov     [MashtabHdd],bx
          mov     bp,6
          call    BuildGraph

          call    WaitingAndGetCh
          cmp     al,1Bh
          jz      short HDDReadSpeedTestSkipped
          cmp     al,0x20
          jnz     short HDDReadSpeedTestNotSkipped
HDDReadSpeedTestSkipped:
          call    PrnMesSkippedForLinearVerifySpeed
          cmp     al,1Bh
          jz      ExitFromHardDriveTest
          jmp     short GoToReadTrackInHDDtest

HDDReadSpeedTestNotSkipped:
          sub     edx,edx
          mov     eax,[Tracks]

          mul     dword [HDDKolichProxodov]
          div     dword [CounterHDDFastTest]
          mov     [RealTrack],eax
          mov     eax,[HDDKolichProxodov]
          cmp     eax,[CounterHDDFastTest]
          jb      NextTestingTrackInHDDVerify

          mov     si,HDDResBuff
          mov     al,17*4
          mul     byte [DefaultDrive]
          add     si,ax
          mov     eax,[AverageSpeed]
          mov     [si+16],eax
          mov     eax,[MinHDDtransfer]
          mov     [si+29+4],eax
          mov     eax,[MaxHDDtransfer]
          mov     [si+29+8],eax

          call    PrnMesHddNumAndInt13Ext

          call    MashtabSeek
          call    MashtabSpeed
          cmp     byte [SkipVerify],1
          jz      short GoToReadTrackInHDDtest
          inc     byte [HDDTestComplite]

GoToReadTrackInHDDtest:

SkipVerifySpeed:
          call    CompareRes

          call    MashtabSeek
          call    MashtabSpeed          ; ***************************
          xor     eax,eax               ; *   ВЫЧИСЛЕНИЕ СКОРОСТИ   *
          ; *     ЧТЕНИЯ  ДОРОЖКИ     *
          mov     [TotallReadSpeed],eax ; ***************************
          mov     [MaxHDDtransfer],eax
          mov     [MinHDDtransfer],eax
          mov     [RealTrack],eax
          mov     [HDDKolichProxodov],eax
          mov     [AntialisingSeed],al

          call    SeekToTrack0

          call    GetCounterTracksHDD

NextTestingTrackInHDDRead:
          sub     edx,edx
          mov     eax,[Tracks]
          div     dword [CounterHDDFastTest]
          cmp     byte [SmallPieces],1
          jz      short GoTo4TrackMethodInReadTrack
          cmp     eax,5
          jae     short GoTo4TrackMethodInReadTrack
          mov     eax,[RealTrack]
          call    PrnTestingTrack
          call    StartNewTimer
          call    ReadTrack
          call    StopNewTimer

          jmp     short EndFullMethodInReadTrack
GoTo4TrackMethodInReadTrack:
          mov     eax,[RealTrack]
          call    FirstPiece
          call    PrnTestingTrack
          call    ReadTrack
          sub     ebx,ebx
          mov     cx,4
NextTrackFrom4InRead:
          call    NextPiece
          push    eax
          call    PrnTestingTrack
          call    StartNewTimer
          call    ReadTrack
          call    StopNewTimer
          add     ebx,eax
          pop     eax

          call    ZeroResIfError
          jz      short EndFullMethodInReadTrack

          loop    NextTrackFrom4InRead

          mov     eax,ebx
          shr     eax,2
EndFullMethodInReadTrack:

          push    eax                   ;Вычисление скорости чтения одного кластера
          mov     eax,[TestHeads]
          mul     dword [Sectors]
          mov     ebx,586161
          mul     ebx
          pop     ebx
          dec     ebx
          cmp     edx,ebx               ; no time at all
          jae     short ReadTooFast
          div     ebx
          cmp     eax,999999
          jbe     short ReadSpeedFits
ReadTooFast:
          mov     eax,999999            ; what the screen has room for
ReadSpeedFits:

          call    ZeroResIfError

          call    GraphAntialising21

          mov     [NewTekushSpeed],eax
          mov     byte [XT_ptser],0
          call    XtPoint
          call    GetMinMaxHDDTransfer
          add     [TotallReadSpeed],eax

          mov     eax,[TotallReadSpeed]
          xor     edx,edx
          mov     ebx,[HDDKolichProxodov]
          inc     ebx
          div     ebx
          mov     [AverageSpeed],eax
          mov     cx,6
          mov     di,ReadSpeedHDD
          call    SpeedToAsc
          call    NZInMes
          mov     si,ResultReadHDD
          call    ColorStr6x8

          mov     bx,[MashtabHddRead]
          mov     [MashtabHdd],bx
          mov     bp,6+8
          call    BuildGraph

          call    WaitingAndGetCh
          cmp     al,1Bh
          jz      short HDDLinearReadSpeedTestSkipped
          cmp     al,0x20
          jnz     short HDDLinearReadSpeedTestNotSkipped
HDDLinearReadSpeedTestSkipped:
          call    PrnMesSkippedForLinearReadSpeed

          cmp     al,1Bh
          jz      ExitFromHardDriveTest
          jmp     SkipLinearReadHDDSpeedTest

HDDLinearReadSpeedTestNotSkipped:
          sub     edx,edx
          mov     eax,[Tracks]

          mul     dword [HDDKolichProxodov]
          div     dword [CounterHDDFastTest]
          mov     [RealTrack],eax
          mov     eax,[HDDKolichProxodov]
          cmp     eax,[CounterHDDFastTest]
          jb      NextTestingTrackInHDDRead

          mov     si,HDDResBuff
          mov     al,17*4
          mul     byte [DefaultDrive]
          add     si,ax
          mov     eax,[AverageSpeed]
          mov     [si+20],eax
          mov     eax,[MinHDDtransfer]
          mov     [si+29+12],eax
          mov     eax,[MaxHDDtransfer]
          mov     [si+29+16],eax
          mov     ax,10                 ; does the speed make sense?
          call    XtFill
          cmp     byte [si+66],1
          jnz     short LinearReadIsValid
          cmp     byte [SkipVerify],1
          jnz     short ReadNotForIndex
          mov     dword [si+24],0       ; no index without it
          push    si
          mov     si,MesNoIndex
          call    XtBarStr
          pop     si
ReadNotForIndex:
          mov     byte [HDDTestComplite],3
          mov     al,[LineCorrect]
          mov     [LineReadNA],al
          mov     si,MesReadNA
          call    ColorStr6x8
          jmp     short LinearReadChecked
LinearReadIsValid:
          inc     byte [HDDTestComplite]
          call    CompareRes
LinearReadChecked:

          call    PrnMesHddNumAndInt13Ext

SkipLinearReadHDDSpeedTest:

          cmp     byte [EnableWriteHDD],1
          jnz     SkipLinearWriteHDDSpeedTest
          mov     byte [EnableWriteHDD],0

          call    MashtabSeek
          call    MashtabSpeed          ; ***************************
          xor     eax,eax               ; *   ВЫЧИСЛЕНИЕ СКОРОСТИ   *
          ; *     ЗАПИСИ  ДОРОЖКИ     *
          mov     [TotallReadSpeed],eax ; ***************************
          mov     [MaxHDDtransfer],eax
          mov     [MinHDDtransfer],eax
          mov     [RealTrack],eax
          mov     [HDDKolichProxodov],eax
          mov     [AntialisingSeed],al

          call    SeekToTrack0

          call    GetCounterTracksHDD

          push    es
          mov     ax,[EndProgram]
          mov     es,ax
          sub     al,al
          mov     cx,0FFFFh
          sub     di,di
          cld
          rep stosb
          pop     es

NextTestingTrackInHDDWrite:
          sub     edx,edx
          mov     eax,[Tracks]
          div     dword [CounterHDDFastTest]
          cmp     byte [SmallPieces],1
          jz      short GoTo4TrackMethodInWriteTrack
          cmp     eax,5
          jae     short GoTo4TrackMethodInWriteTrack
          mov     eax,[RealTrack]
          call    PrnTestingTrack
          call    StartNewTimer
          call    WriteTrack
          call    StopNewTimer

          jmp     short EndFullMethodInWriteTrack
GoTo4TrackMethodInWriteTrack:
          mov     eax,[RealTrack]
          call    FirstPiece
          call    PrnTestingTrack
          call    WriteTrack
          sub     ebx,ebx
          mov     cx,4
NextTrackFrom4InWrite:
          call    NextPiece
          push    eax
          call    PrnTestingTrack
          call    StartNewTimer
          call    WriteTrack
          call    StopNewTimer
          add     ebx,eax
          pop     eax

          call    ZeroResIfError
          jz      short EndFullMethodInWriteTrack

          loop    NextTrackFrom4InWrite

          mov     eax,ebx
          shr     eax,2
EndFullMethodInWriteTrack:

          push    eax                   ;Вычисление скорости чтения одного кластера
          mov     eax,[TestHeads]
          mul     dword [Sectors]
          mov     ebx,586161
          mul     ebx
          pop     ebx
          dec     ebx
          div     ebx

          call    ZeroResIfError

          call    GraphAntialising21

          mov     [NewTekushSpeed],eax
          mov     byte [XT_ptser],2
          call    XtPoint
          call    GetMinMaxHDDTransfer
          add     [TotallReadSpeed],eax

          mov     eax,[TotallReadSpeed]
          xor     edx,edx
          mov     ebx,[HDDKolichProxodov]
          inc     ebx
          div     ebx
          mov     [AverageSpeed],eax
          mov     cx,6
          mov     di,WriteSpeedHDD
          call    SpeedToAsc
          call    NZInMes
          mov     si,ResultWriteHDD
          call    ColorStr6x8

          mov     bx,[MashtabHddRead]
          mov     [MashtabHdd],bx
          mov     bp,7
          call    BuildGraph

          call    WaitingAndGetCh
          cmp     al,1Bh
          jz      short HDDLinearWriteSpeedTestSkipped
          cmp     al,0x20
          jnz     short HDDLinearWriteSpeedTestNotSkipped
HDDLinearWriteSpeedTestSkipped:
          mov     si,MesSkipped
          mov     dword [si],20004E16h
          mov     al,[LineCorrect5]
          mov     [si+2],al
          call    ColorStr6x8

          cmp     al,1Bh
          jz      short ExitFromHardDriveTest
          jmp     short SkipLinearWriteHDDSpeedTest

HDDLinearWriteSpeedTestNotSkipped:
          sub     edx,edx
          mov     eax,[Tracks]

          mul     dword [HDDKolichProxodov]
          div     dword [CounterHDDFastTest]
          mov     [RealTrack],eax
          mov     eax,[HDDKolichProxodov]
          cmp     eax,[CounterHDDFastTest]
          jb      NextTestingTrackInHDDWrite

          mov     si,HDDResBuff
          mov     al,17*4
          mul     byte [DefaultDrive]
          add     si,ax
          mov     eax,[AverageSpeed]
          mov     [si+53],eax
          mov     eax,[MinHDDtransfer]
          mov     [si+57],eax
          mov     eax,[MaxHDDtransfer]
          mov     [si+61],eax

SkipLinearWriteHDDSpeedTest:
          call    XtDisk

IntNextTrackHdd:
ExitFromHardDriveTest:

          ret
; ENDP HardDriveTest

; For a quick test of a drive with big cylinders: pieces of about 500 KB, five
; in a row in one cylinder, instead of five whole ones. So a sample is 2.5 MB at
; most, as on a drive with 16 heads, and 50 samples take as long on any size.
SetPieces:
          pushad
          mov     byte [SmallPieces],0
          mov     dword [FirstHead],0
          mov     eax,[Heads]
          mov     [TestHeads],eax
          mov     [EndHead],eax
          cmp     byte [Method],1
          jz      short PiecesSet
          mul     dword [Sectors]
          cmp     eax,16*63
          jbe     short PiecesSet
          mov     eax,[Heads]
          sub     edx,edx
          mov     ebx,5
          div     ebx
          or      eax,eax
          jz      short PiecesSet
          mov     ecx,eax
          mov     eax,16*63
          sub     edx,edx
          div     dword [Sectors]
          or      eax,eax
          jnz     short PieceHasHead
          inc     ax
PieceHasHead:
          cmp     eax,ecx
          jbe     short PieceFits
          mov     eax,ecx
PieceFits:
          mov     [TestHeads],eax
          mov     [EndHead],eax
          mov     byte [SmallPieces],1
PiecesSet:
          popad
          ret

FirstPiece:
          push    eax
          mov     dword [FirstHead],0
          mov     eax,[TestHeads]
          mov     [EndHead],eax
          pop     eax
          ret

; eax = the track: on to the next piece, or the next track
NextPiece:
          cmp     byte [SmallPieces],1
          jz      short NextPieceInTrack
          inc     eax
          ret
NextPieceInTrack:
          push    eax
          mov     eax,[TestHeads]
          add     [FirstHead],eax
          add     [EndHead],eax
          pop     eax
          ret

; Before the trial: the first piece, so that the seek doesn't count
WarmRead:
          call    FirstPiece
          cmp     byte [SmallPieces],1
          jnz     short WarmDone
          call    ReadTrack
          jmp     short NextPieceInTrack
WarmVerify:
          call    FirstPiece
          cmp     byte [SmallPieces],1
          jnz     short WarmDone
          call    SpeedTrack
          jmp     short NextPieceInTrack
WarmDone:
          ret

GetCounterTracksHDD:
          mov     eax,[Tracks]
          cmp     byte [Method],1
          jz      short DetectFullHDDTest
          cmp     byte [SmallPieces],1
          jnz     short WholeTracksCounted
          cmp     eax,50
          jbe     short DetectFullHDDTest
          mov     eax,50
WholeTracksCounted:
          cmp     eax,50*5
          jbe     short DetectFullHDDTest
          mov     eax,50
DetectFullHDDTest:
          mov     [CounterHDDFastTest],eax
          ret
; ENDP GetCounterTracksHDD

GetCounterTracksHDDForSeek:
          mov     eax,[Tracks]
          cmp     byte [Method],1
          jz      short DetectFullHDDTestForSeek
          cmp     eax,299
          jbe     short DetectFullHDDTestForSeek
          mov     eax,298
DetectFullHDDTestForSeek:
          mov     [CounterHDDFastTest],eax
          ret
; ENDP GetCounterTracksHDDForSeek

GetMinMaxHDDTransfer:
          or      eax,eax
          jz      short ErrorInGetHDDSpeed
          cmp     [MaxHDDtransfer],eax
          ja      short NotMaxHDDTransfer
          mov     [MaxHDDtransfer],eax
NotMaxHDDTransfer:
          cmp     dword [RealTrack],0
          jnz     short NoNulTrackForGetMinMax
          mov     [MinHDDtransfer],eax
NoNulTrackForGetMinMax:
          cmp     [MinHDDtransfer],eax
          jb      short NotMinHDDTransfer
          mov     [MinHDDtransfer],eax
NotMinHDDTransfer:
ErrorInGetHDDSpeed:
          ret
; ENDP GetMinMaxHDDTransfer

PrnMesSkipped:
          push    ax
          mov     byte [HDDTestComplite],3
          mov     si,MesSkipped
          mov     dword [si],20004D16h
          mov     al,[LineCorrect1]
          mov     [si+2],al
          call    ColorStr6x8
          mov     si,MesSkipped
          mov     dword [si],20350216h
          call    XtBarStr
          pop     ax
          ret
; ENDP PrnMesSkipped

PrnMesSkippedForLinearVerifySpeed:
          push    ax
          mov     si,MesSkipped
          mov     dword [si],20004E16h
          mov     al,[LineCorrect2]
          mov     [si+2],al
          call    ColorStr6x8
          cmp     byte [SkipVerify],1
          jz      short SkipPrnMesSkippedForHDDBench
          mov     byte [HDDTestComplite],3
          mov     si,MesSkipped
          mov     dword [si],20350216h
          call    XtBarStr
SkipPrnMesSkippedForHDDBench:
          pop     ax
          ret
; ENDP PrnMesSkippedForLinearVerifySpeed

PrnMesSkippedForLinearReadSpeed:
          push    ax
          mov     si,MesSkipped
          mov     dword [si],20004E16h
          mov     al,[LineCorrect]
          mov     [si+2],al
          call    ColorStr6x8
          cmp     byte [SkipVerify],1
          jnz     short SkipPrnMesSkippedForHDDBenchViaRead
          mov     byte [HDDTestComplite],3
          mov     si,MesSkipped
          mov     dword [si],20350216h
          call    XtBarStr
SkipPrnMesSkippedForHDDBenchViaRead:
          pop     ax
          ret
; ENDP PrnMesSkippedForLinearReadSpeed

CompareRes:
          cmp     byte [HDDTestComplite],2
          jnz     short SkipCompareResultsHDD

TestHDDComplite:
          mov     eax,3467
          mul     dword [AverageSpeed]

          mov     ebx,[AverageRNDAccess]
          or      ebx,ebx
          jz      short SkipCompareResultsHDD
          div     ebx
          cmp     eax,99999999          ; 999999.99 is all there is room for
          jbe     short IndexHasRoom
          mov     eax,99999999
IndexHasRoom:
          push    eax
          mov     si,HDDResBuff
          mov     al,17*4
          mul     byte [DefaultDrive]
          add     si,ax
          pop     eax
          mov     [si+24],eax
          mov     di,NumHDDSpeedH
          call    IndexToAsc
          xor     edx,edx
          mov     ebx,100
          div     ebx
          or      eax,eax
          jnz     short NotZeroInHDDspeed
          inc     eax
NotZeroInHDDspeed:
          call    SkaleHDD
          mov     [CompareGraph],ax
          call    PrnCompareWindow

          mov     si,NumHDDSpeed
          call    XtBarStr
          mov     si,MesHDDTest
          call    XtBarStr
          call    PrintSravnenieHDD

SkipCompareResultsHDD:
          ret
; ENDP CompareRes

PrnMesHddNumAndInt13Ext:

          mov     si,MesHddNum
          call    ColorStr6x8

          call    GetNameTestingHDD
          jc      short HDDNameNotDetectForInfoForGraph
          push    si
          mov     si,MesLTreugScob
          call    ColorStr6x8
          pop     si

          mov     al,[si+27]
          mov     byte [si+27],0
          call    ColorStr6x8
          mov     [si+27],al

          mov     si,MesRTreugScob
          call    ColorStr6x8

HDDNameNotDetectForInfoForGraph:

          cmp     byte [Int13ExtSup],1
          jnz     short Int13ExtSupNotSup
          mov     si,MesInt13Ex
          call    ColorStr6x8
Int13ExtSupNotSup:

          cmp     byte [Method],1
          mov     si,MesHDDFullTest
          jz      short HDDFullTestForRepit
          mov     si,MesHDDFastTest
HDDFullTestForRepit:
          call    ColorStr6x8

          mov     si,MesTestingTrack
          call    ColorStr6x8
          ret
; ENDP PrnMesHddNumAndInt13Ext

; before a mode: a comma if the line has something, `Supports ' if it is the first
PrnAtaSep:
          call    PrnAtaComma
          test    byte [AtaItems],10b
          jnz     short AtaSepDone
          or      byte [AtaItems],10b
          mov     si,MesSupports
          jmp     ColorStr6x8

; before the RPM and the cache size: only the comma
PrnAtaComma:
          test    byte [AtaItems],1
          jz      short AtaFirstItem
          mov     si,MesComma
          call    ColorStr6x8
AtaFirstItem:
          or      byte [AtaItems],1
AtaSepDone:
          ret

PrnATAFutures:
          mov     dl,[TestingHDDnumber]
          inc     dl
          or      dl,80h
          mov     bp,NumDriveName0
          cmp     [ds:bp+41],dl
          jz      short TestingHardDriveFound
          mov     bp,NumDriveName1
          cmp     [ds:bp+41],dl
          jz      short TestingHardDriveFound
          mov     bp,NumDriveName2
          cmp     [ds:bp+41],dl
          jz      short TestingHardDriveFound
          mov     bp,NumDriveName3
          cmp     [ds:bp+41],dl
          jz      short TestingHardDriveFound
          mov     bp,NumDriveName4
          cmp     [ds:bp+41],dl
          jz      short TestingHardDriveFound
          mov     bp,NumDriveName5
          cmp     [ds:bp+41],dl
          jz      short TestingHardDriveFound
          mov     bp,NumDriveName6
          cmp     [ds:bp+41],dl
          jz      short TestingHardDriveFound
          mov     bp,NumDriveName7
          cmp     [ds:bp+41],dl
          jnz     TestingHardDriveNotFound
TestingHardDriveFound:
          mov     si,MesPrnAtaFuture
          call    ColorStr6x8
          mov     byte [AtaItems],0
          mov     ax,[ds:bp+42+8]

          or      ax,ax
          jz      short HDDRPMNotPresent
          mov     cx,5
          mov     di,NumRPM
          call    BinToAscDec
          call    PrnAtaComma
          mov     si,NumRPM
          call    NonZeroPrn
          call    ColorStr6x8
HDDRPMNotPresent:
          mov     ax,[ds:bp+44+8]       ;Cache Buffer Size
          or      ax,ax
          jz      CacheBufferSizeNotPresent
          mov     cx,5
          mov     di,NumCacheBufferSize
          call    BinToAscDec
          call    PrnAtaComma
          mov     si,MesCacheBufferSize
          call    ColorStr6x8
          mov     si,NumCacheBufferSize
          call    NonZeroPrn
          call    ColorStr6x8
CacheBufferSizeNotPresent:

          mov     al,[ds:bp+46+8]       ;PIO
          or      al,al
          jz      short PIONotPresent
          dec     al
          and     ax,111b
          mov     cx,1
          mov     di,NumPIO
          call    BinToAscDec
          call    PrnAtaSep
          mov     si,MesPIO
          call    ColorStr6x8
PIONotPresent:

          mov     al,[ds:bp+47+8]       ;UDMA bit 0-3, DMA bit 4-7
          or      al,al
          jz      short DMANotPresentForPrn
          and     ax,1111b
          or      al,al
          jz      short UDMANotSupportForPrn
          dec     al
          mov     cx,1
          mov     di,NumUDMA
          call    BinToAscHex
          call    PrnAtaSep
          mov     si,MesUDMA
          call    ColorStr6x8

          mov     al,[ds:bp+96]         ;Selected UDMA bit 0-3, DMA bit 4-7
          or      al,al
          jz      short DMANotPresentForPrn
          and     ax,1111b
          or      al,al
          jz      short DMANotPresentForPrn
          dec     al
          mov     cx,1
          mov     di,NumSelectedDMA
          call    BinToAscHex
          mov     si,MesSelectedDMA
          call    ColorStr6x8

          jmp     short DMANotPresentForPrn
UDMANotSupportForPrn:
          mov     al,[ds:bp+47+8]
          shr     al,4
          dec     al
          mov     cx,1
          and     ax,1111b
          mov     di,NumDMA
          call    BinToAscHex
          call    PrnAtaSep
          mov     si,MesDMA
          call    ColorStr6x8
          mov     al,[ds:bp+96]
          shr     al,4
          or      al,al
          jz      short DMANotPresentForPrn
          dec     al
          mov     cx,1
          and     ax,1111b
          mov     di,NumSelectedDMA
          call    BinToAscHex
          mov     si,MesSelectedDMA
          call    ColorStr6x8

DMANotPresentForPrn:

TestingHardDriveNotFound:
          ret
; ENDP PrnATAFutures

; eax = KB/s into the 6 characters at di, which ' KB/s' follows; above 9999 as
; MB/s with one decimal
SpeedToAsc:
          mov     byte [di+8],'K'
          cmp     eax,9999
          jbe     BinToAscDecH
          push    eax
          push    cx
          lea     eax,[eax+eax*4]
          add     eax,eax
          add     eax,512
          shr     eax,10
          mov     cx,5
          call    BinToAscDecH
          mov     al,[di+4]
          mov     [di+5],al
          mov     byte [di+4],'.'
          mov     byte [di+8],'M'
          pop     cx
          pop     eax
          ret
; ENDP SpeedToAsc

MashtabSpeed:
          mov     eax,[TestHeads]
          mul     dword [Sectors]
          mov     ebx,586161
          mul     ebx
          div     dword [ZamerSpeedEAX]

          mov     ebx,5
          sub     edx,edx
          div     ebx

          mov     ebx,100
          sub     edx,edx
          div     ebx
          mul     ebx
          add     eax,ebx

          mov     si,ax
          mov     ebx,10000
          mul     ebx
          mov     ebx,31746
          div     ebx
          mov     ebx,10
          sub     edx,edx
          div     ebx
          cmp     dl,5
          jb      short NotCorForHDmastab
          inc     ax
NotCorForHDmastab:
          mov     bx,ax
          mov     [MashtabHddRead],bx
          call    GetSpeedMashtab
          mov     si,MesKbsec
          call    ColorStr6x8
          ret
; ENDP MashtabSpeed

MashtabSeek:
          cmp     byte [SeekProblem],1
          jz      short MashtabSeekErr
          movzx   eax,word [SeekZamer]
          sub     edx,edx
          mov     ebx,456
          div     ebx
          mov     ebx,2
          sub     edx,edx
          div     ebx
          mul     ebx
          add     eax,ebx
          mov     si,ax
          push    eax
          mov     ebx,1192
          mul     ebx
          sub     edx,edx
          mov     ebx,10
          div     ebx
          mov     cx,ax
          pop     eax
          mov     ebx,752
          mul     ebx
          sub     edx,edx
          mov     ebx,10
          div     ebx
          mov     bx,ax
          mov     [MashtabHddSeek],bx
          mov     [MashtabHddSeekTT],cx
          call    GetSeekMashtab
          mov     si,MesMs
          call    ColorStr6x8
MashtabSeekErr:
          ret
; ENDP MashtabSeek

DetectHDDnumbers:
          mov     eax,[Tracks]
          mov     di,NumTracks
          mov     cx,6
          call    BinToAscDecH
          mov     eax,[Heads]
          mov     di,NumHeads
          call    BinToAscDecH
          mov     eax,[Sectors]
          mov     di,NumSectors
          call    BinToAscDecH
GoToPrnHDDparam:
          mov     ax,[TotalAllDrive]
          add     ax,30h
          mov     [DiskNumber],al
          mov     si,AllParam
          call    ColorStr6x8
          ret

PrnHddCHS:
          mov     si,NumTracks
          call    NonZeroPrn
          call    ColorStr6x8
          mov     si,MesCelinders
          call    ColorStr6x8
          mov     si,NumHeads
          call    NonZeroPrn
          call    ColorStr6x8
          mov     si,MesHeads
          call    ColorStr6x8
          mov     si,NumSectors
          call    NonZeroPrn
          call    ColorStr6x8
          mov     si,MesSectors
          call    ColorStr6x8
          ret
; ENDP DetectHDDnumbers
; ENDP DetectHDDATAparams

DetectHDDnumbersForRep:
          mov     eax,[Tracks]
          mov     di,NumTracks
          mov     cx,6
          call    BinToAscDecH
          mov     eax,[Heads]
          mov     di,NumHeads
          call    BinToAscDecH
          mov     eax,[Sectors]
          mov     di,NumSectors
          call    BinToAscDecH
          mov     ax,[TotalAllDrive]
          add     ax,30h
          mov     [DiskNumberForRep],al
          mov     si,AllParamForRep
          call    PutToReportBuf
          mov     si,NumTracks
          call    NonZeroPrn
          call    PutToReportBuf
          mov     si,MesCelinders
          call    PutToReportBuf
          mov     si,NumHeads
          call    NonZeroPrn
          call    PutToReportBuf
          mov     si,MesHeads
          call    PutToReportBuf
          mov     si,NumSectors
          call    NonZeroPrn
          call    PutToReportBuf
          mov     si,MesSectors
          call    PutToReportBuf
          ret
; ENDP DetectHDDnumbersForRep

DetectRealAtaName:

          or      dx,dx
          jz      short NotThisDriveCheck
          push    dx
          cmp     word [si],8000h
          jnz     short NotThisDriveCheck
          mov     byte [Int13Error],0
          call    ReadHDD5
          jc      short ErrorReadInDetectRealName

          add     dx,6
          in      al,dx
          and     al,0EFh
          or      al,bl
          out     dx,al
          add     dx,200h
          mov     al,8
          out     dx,al
          sub     dx,205h
          sub     al,al
          out     dx,al
          add     dx,2

          call    WaitingBusy
          jc      short NotThisDriveCheck

          in      al,dx
          call    ReadHDD1
          jc      short ErrorReadInDetectRealName
          and     al,0FEh
          cmp     al,4
          jne     short NotThisDriveCheck
          mov     bh,[TestingHDDnumber]
          inc     bh
          or      [si+1],bh
          clc
          jmp     short DriveCheckOK
ErrorReadInDetectRealName:
NotThisDriveCheck:
          stc
DriveCheckOK:
          pop     dx
          ret
; ENDP DetectRealAtaName

GetRealATAName:
          cmp     byte [MultiTask],1
          jz      DetectRealAtaNameOk
          mov     si,AtaAtapiPM
          mov     dx,[IDE0BaseIO]
          sub     bl,bl
          call    DetectRealAtaName
          jnc     DetectRealAtaNameOk
          cmp     byte [Int13Error],1
          jz      ErorReadInGetRealName

          mov     si,AtaAtapiPS
          mov     bl,10000b
          call    DetectRealAtaName
          jnc     short DetectRealAtaNameOk
          cmp     byte [Int13Error],1
          jz      short ErorReadInGetRealName

          mov     si,AtaAtapiSM
          mov     dx,[IDE1BaseIO]       ;Second
          sub     bl,bl
          call    DetectRealAtaName
          jnc     short DetectRealAtaNameOk
          cmp     byte [Int13Error],1
          jz      short ErorReadInGetRealName

          mov     si,AtaAtapiSS
          mov     bl,10000b
          call    DetectRealAtaName
          jnc     short DetectRealAtaNameOk
          cmp     byte [Int13Error],1
          jz      short ErorReadInGetRealName

          mov     si,AtaAtapiTM
          mov     dx,[IDE2BaseIO]       ;T
          sub     bl,bl
          call    DetectRealAtaName
          jnc     short DetectRealAtaNameOk
          cmp     byte [Int13Error],1
          jz      short ErorReadInGetRealName

          mov     si,AtaAtapiTS
          mov     bl,10000b
          call    DetectRealAtaName
          jnc     short DetectRealAtaNameOk
          cmp     byte [Int13Error],1
          jz      short ErorReadInGetRealName

          mov     si,AtaAtapiQM
          mov     dx,[IDE3BaseIO]       ;Q
          sub     bl,bl
          call    DetectRealAtaName
          jnc     short DetectRealAtaNameOk
          cmp     byte [Int13Error],1
          jz      short ErorReadInGetRealName

          mov     si,AtaAtapiQS
          mov     bl,10000b
          call    DetectRealAtaName

          jnc     short DetectRealAtaNameOk
          cmp     byte [Int13Error],1
          jz      short ErorReadInGetRealName
          call    MatchOnlyDrive
DetectRealAtaNameOk:
ErorReadInGetRealName:
          ret
; ENDP GetRealATAName

; A BIOS that reads by DMA may leave the drive's registers alone, and the check
; above finds nothing. match.h asks the BIOS, or compares the drives' sizes
MatchOnlyDrive:
          pushad
          mov     dl,[TestingHDDnumber]
          mov     al,dl
          or      dl,80h
          mov     [XT_drive],dl
          call    XtExt
          mov     eax,[IDE0BaseIO]
          mov     [XT_aport],eax
          mov     eax,[IDE2BaseIO]
          mov     [XT_aport+4],eax
          mov     ax,16                 ; XT_MATCH
          call    XtRun
          movzx   bx,byte [XT_match]
          cmp     bl,7
          ja      short MatchDone
          add     bx,bx
          mov     si,[XtDrives+bx]
          mov     al,[TestingHDDnumber]
          inc     al
          or      [si+41],al
MatchDone:
          popad
          ret

GetDriveNameFromWin32:
          cmp     byte [MultiTask],1
          jnz     short NotWinForGetRealATAName
          cmp     dword [SSTLabel],0x5f545353
          jnz     short NotWinForGetRealATAName
          cmp     dl,[AtaDrive]
          jnz     short NotWinForGetRealATAName
          mov     al,1
          mov     si,AtaAtapiPM
          call    CmpDriveNameFromWin32
          mov     si,AtaAtapiPS
          call    CmpDriveNameFromWin32
          mov     si,AtaAtapiSM
          call    CmpDriveNameFromWin32
          mov     si,AtaAtapiSS
          call    CmpDriveNameFromWin32
          mov     si,AtaAtapiTM
          call    CmpDriveNameFromWin32
          mov     si,AtaAtapiTS
          call    CmpDriveNameFromWin32
          mov     si,AtaAtapiQM
          call    CmpDriveNameFromWin32
          mov     si,AtaAtapiQS
          call    CmpDriveNameFromWin32

NotWinForGetRealATAName:
          ret
; ENDP GetDriveNameFromWin32

CmpDriveNameFromWin32:
          cmp     word [si],8000h
          jnz     short NotATADriveFound
          or      [si+1],al
          inc     al
NotATADriveFound:
          ret
; ENDP CmpDriveNameFromWin32

PrnATADev0:
          mov     byte [NumATADev],0x30
          jmp     short PrnATAPort
PrnATADev1:
          mov     byte [NumATADev],0x31
PrnATAPort:
          mov     di,NumPortATA
          mov     cx,4
          mov     ax,dx
          call    BinToAscHex
          mov     si,MesDetATADrive
          call    ColorStr6x8
          ret
; ENDP PrnATADev1
; ENDP PrnATADev0

DetectIDEDriveName:
          sub     bp,bp
          mov     dx,[IDE0BaseIO]       ;P
          call    PrnATADev0
          mov     si,NumDriveName0
          call    DetectAtaDevice
          call    PrnATADev1
          mov     si,NumDriveName1
          call    DetectAtaDevice
          mov     dx,[IDE1BaseIO]       ;S
          call    PrnATADev0
          mov     si,NumDriveName2
          call    DetectAtaDevice
          call    PrnATADev1
          mov     si,NumDriveName3
          call    DetectAtaDevice
          mov     dx,[IDE2BaseIO]       ;T
          call    PrnATADev0
          mov     si,NumDriveName4
          call    DetectAtaDevice
          call    PrnATADev1
          mov     si,NumDriveName5
          call    DetectAtaDevice       ;Q
          mov     dx,[IDE3BaseIO]
          or      dx,dx
          jz      short NotFoundIDE3BaseIO
          call    PrnATADev0
          mov     si,NumDriveName6
          call    DetectAtaDevice
          call    PrnATADev1
          mov     si,NumDriveName7
          call    DetectAtaDevice
NotFoundIDE3BaseIO:
          ret
; ENDP DetectIDEDriveName

; A caching card can stay busy for good when a drive that isn't there is asked for
; its IDENTIFY data, and then no longer serves the drive that is (seen with Promise's
; DC420 firmware 1.3). If the first drive of a pair was found and the port is busy
; after the second: reset, and let the BIOS set up its drives again.
; bp: number of the drive, si: its entry, dx: the port's status register
FreeStuckCard:
          test    bp,1
          jz      short NotStuck
          cmp     word [si-(NumDriveName1-NumDriveName0)+40],8000h
          jnz     short NotStuck
          mov     al,dl
          and     al,7
          cmp     al,7
          jnz     short NotStuck
          in      al,dx
          cmp     al,0FFh
          jz      short NotStuck
          test    al,80h
          jz      short NotStuck
          push    cx
          push    dx
          add     dx,1FFh               ; 3F6h
          mov     al,0Ch                ; reset
          out     dx,al
          mov     cx,100
StuckResetOn:
          out     0EDh,al
          loop    StuckResetOn
          mov     al,8
          out     dx,al
          xor     cx,cx                 ; the drive needs 2 ms before its status counts
StuckResetOff:
          out     0EDh,al
          loop    StuckResetOff
          sub     dx,200h               ; 1F6h: the first drive again
          mov     al,0A0h
          out     dx,al
          inc     dx
          push    bx
          mov     bx,64                 ; some seconds at most
StuckWait:
          call    WaitingBusy
          jnc     short StuckFree
          dec     bx
          jnz     short StuckWait
StuckFree:
          xor     ax,ax                 ; the BIOS's own reset, with the drives' geometry
          mov     dl,80h
          int     13h
          pop     bx
          pop     dx
          pop     cx
NotStuck:
          ret

DetectAtaDevice:                        ;получаем ATA параметры

          push    ax
          push    dx
          push    es

          mov     ax,bp
          mov     ah,al
          mov     al,18h
          call    XtPostAX
          or      dx,dx
          jz      ATAdriveNotFound

          push    word [EndProgram]
          pop     es

          add     dx,6
          in      al,dx
          and     al,0EFh
          mov     bx,bp
          and     bl,1
          shl     bl,4
          or      al,bl
          out     dx,al
          add     dx,200h
          mov     al,8
          out     dx,al
          sub     dx,205h
          sub     al,al
          out     dx,al
          add     dx,6

          call    WaitingBusyAndDRQClear
          jnc     short DriveStateOK
          test    al,80h
          jnz     ATAdriveNotFound
          call    WaitDRQClear

DriveStateOK:
          mov     ax,200h
          call    SetATABlockSize

          mov     al,0ECh               ;Identify Device
          out     dx,al

          call    WaitBusyAndDataRequest
          jnc     short ATAdriveIsReady
          test    al,80h
          jnz     ATAdriveNotFound
          test    al,1h
          jz      ATAdriveNotFound

          call    GetATABlockSize
          cmp     cx,0EB14h             ; ATAPI Device?
          jz      FaindATAPIDevices
          jmp     ATAdriveNotFound

ATAdriveIsReady:
          mov     cx,100h
          call    AtaAtapiGetParam
          jc      ATAdriveNotFound

          sub     di,di
          test    byte [es:di+1],80h
          jne     ATAdriveNotFound

          push    dx
          movzx   eax,word [es:di+2]    ;Определяем
          movzx   ebx,word [es:di+6]    ;размер
          mul     ebx                   ;жесткого
          movzx   ebx,word [es:di+12]   ;диска
          mul     ebx                   ;в MB.
          pop     dx
          shr     eax,11
          cmp     eax,819200
          ja      ATAdriveNotFound      ;Error если больше 800 GB

          call    GetATAScecInfo

          call    GetAtaAtapiDriveName
          jc      ATAdriveNotFound

          call    GetRPM

          inc     byte [AtaDrive]
          mov     word [si+32+8],8000h  ; признак ATA устройства
          movzx   ebx,word [es:2]       ; its size, for match.h
          movzx   eax,word [es:6]
          mul     ebx
          movzx   ebx,word [es:12]
          mul     ebx
          test    byte [es:99],2        ; LBA
          jz      short AtaSizeKnown
          mov     ebx,[es:120]
          cmp     ebx,eax
          jb      short AtaSizeKnown
          mov     eax,ebx
AtaSizeKnown:
          mov     bx,bp
          and     bx,7
          shl     bx,2
          mov     [XT_asize+bx],eax
          shr     bx,2
          cmp     word [es:217*2],1     ; the medium's speed: 1 it doesn't turn
          sete    [AtaStill+bx]
          clc
          jmp     ATAdriveIsFound

FaindATAPIDevices:

          mov     ax,200h
          call    SetATABlockSize
          mov     al,0A1h               ;ATAPI Identify Device
          out     dx,al

          call    WaitBusyAndDataRequest
          jc      ATAdriveNotFound

          mov     cx,100h
          call    AtaAtapiGetParam
          jc      ATAdriveNotFound

          sub     di,di
          mov     al,[es:di+1]
          and     al,11011111b          ;Bit 15,14=10-ATAPI; Bit 12-8=5-CDROM
          and     al,11000000b          ;Bit 15,14=10-ATAPI
          cmp     al,80h
          jnz     short ATAdriveNotFound

          call    GetATAPIScecInfo

          call    GetAtaAtapiDriveName
          jc      short ATAdriveNotFound;CDdriveNotFound
          inc     byte [AtapiCDROM]
          mov     ah,20h
          sub     di,di
          mov     al,[es:di+1]
          and     al,11111b             ; Bit 12-8=5-CDROM
          mov     [si+40],ax            ; признак ATAPI устройства

          call    GetATAPIDevParam
          jc      short ATAPIDevParamErrorInGet
          sub     di,di
          cmp     byte [es:di+8],02Ah
          jz      short ATAPIDevParamOK
          call    GetATAPIDevParam
          jc      short ATAPIDevParamErrorInGet
          sub     di,di
          cmp     byte [es:di+8],02Ah
          jnz     short ATAPIDevParamErrorInGet

ATAPIDevParamOK:
          cmp     byte [es:di+9],10h
          jl      short ATAPIDevParamErrorInGet
          mov     ax,[es:di+10h]        ;Max.Transfer Speed
          xchg    ah,al
          mov     [si+88],ax
          mov     ax,[es:di+14h]        ;Buffer Size
          xchg    ah,al
          mov     [si+52],ax
          mov     ax,[es:di+16h]        ;Current Transfer Speed
          xchg    ah,al
          mov     [si+90],ax
          test    byte [es:di+11],11b
          jz      short NotCDRWDrive
          mov     ax,[es:di+1Ah]        ;Max. Write Speed
          xchg    ah,al
          mov     [si+92],ax
          mov     ax,[es:di+1Ch]        ;Current Write Speed
          xchg    ah,al
          mov     [si+94],ax
NotCDRWDrive:

ATAPIDevParamErrorInGet:
          clc
          jmp     short ATAdriveIsFound

ATAdriveNotFound:
          call    FreeStuckCard
          stc
ATAdriveIsFound:
          inc     bp
          pop     es
          pop     dx
          pop     ax
          ret
; ENDP DetectAtaDevice

GetATAPIDevParam:

          mov     bx,4
CanNotGetATAPIPageAccess:
          call    WaitingBusyAndDRQClear
          jc      short ATAPIdriveNotReadyForPacked

          sub     dx,6
          mov     al,2
          out     dx,al
          add     dx,6

          mov     ax,180h
          call    SetATABlockSize

          mov     al,0A0h               ;ATAPI Packet
          out     dx,al

          call    WaitBusyAndDataRequest
          jc      short DriveNotReadyForGetATAPIPacket

          mov     byte [ATAPIPage],2Ah  ;параметры устройства, текущие значения
          mov     word [ATAPIPageLength],16h

          mov     cx,6
          call    SendAtapiPacket
          jc      short DriveNotReadyForGetATAPIPacket

          call    WaitBusyAndDataRequest
          jnc     short ATAPIPageReady
DriveNotReadyForGetATAPIPacket:
          dec     bx
          jnz     short CanNotGetATAPIPageAccess
          jmp     short ATAPIdriveNotReadyForPacked

ATAPIPageReady:
          sub     di,di
          mov     bx,16
NextATAPIPageToGet:
          call    GetATABlockSize
          shr     cx,1
          jcxz    ATAPIdriveNotReadyForPacked
          sub     dx,7
          cld
          rep insw
          add     dx,7
          call    WaitingBusyAndDRQClear
          jnc     short EndGetATAPIPages
          test    al,1h
          jnz     short ATAPIdriveNotReadyForPacked

          dec     bx
          jnz     short NextATAPIPageToGet
EndGetATAPIPages:
          test    al,1h
          jz      short ATAPIdriveReady
ATAPIdriveNotReadyForPacked:
          stc
          ret
ATAPIdriveReady:
          clc
          ret
; ENDP GetATAPIDevParam

SendAtapiPacket:
          push    si
          sub     dx,7
          mov     si,ATAPIPacket
          cld
          cli
          rep outsw
          sti
          pop     si
          add     dx,7
          out     0EDh,al
          in      al,dx
          test    al,1                  ;Error is Set?
          je      short ATAPISendPacketNoError
          stc
ATAPISendPacketNoError:
          ret
; ENDP SendAtapiPacket

DetectPCIBus:
          mov     ax,0B101h
          sub     edi,edi
          int     1Ah
          jc      short DetectPCIBusNotPresent
          or      ah,ah
          jnz     short DetectPCIBusNotPresent
          cmp     edx,0x20494350
          jz      short PCIBusPresent

DetectPCIBusNotPresent:
          stc
          ret
PCIBusPresent:
          mov     byte [PCIBusIsPresent],1
          mov     [NumberLastPCIBus],cl
          ret
; ENDP DetectPCIBus

Wait4Tics:
          mov     word [cs:LongTimerL],0
Wait2ticsNotSet:
          cmp     word [cs:LongTimerL],4
          jnz     short Wait2ticsNotSet
          ret
; ENDP Wait4Tics

GetATAScecInfo:
          mov     ax,[es:di+2]          ;celinders
          mov     [si+34+8],ax
          mov     ax,[es:di+6]          ;heads
          mov     [si+36+8],ax
          mov     ax,[es:di+12]         ;sectors
          mov     [si+38+8],ax
          call    DetectIDELBA
          mov     ax,[es:di+160]        ;revision
          mov     [si+40+8],ax
          mov     ax,[es:di+42]         ;Cache Buffer Size
          shr     ax,1
          mov     [si+44+8],ax
          call    GetATAATAPITransferMode
          ret
; ENDP GetATAScecInfo

GetATAPIScecInfo:

          call    GetATAATAPITransferMode
          ret
; ENDP GetATAPIScecInfo

GetATAATAPITransferMode:
          test    byte [es:di+106],10b
          jz      short Word6470NotValid
          mov     al,4
          test    byte [es:di+128],010b ;PIO-4 support?
          jnz     short PIOModeDetected
          mov     al,3
          test    byte [es:di+128],01b  ;PIO-3 support?
          jnz     short PIOModeDetected
Word6470NotValid:
          mov     al,[es:di+103]        ;PIO
          and     al,11b                ; the mode itself, 0 to 2 (it was shown one too high)
PIOModeDetected:
          inc     al                    ; for not support detection
          mov     [si+46+8],al          ;PIO

          mov     al,3
          mov     bl,[es:di+63*2]
          test    bl,100b               ;DMA 2
          jnz     short DMAsupport
          dec     al
          test    bl,10b                ;DMA 1
          jnz     short DMAsupport
          dec     al
          test    bl,1b                 ;DMA 0
          jnz     short DMAsupport
          dec     al
DMAsupport:
          shl     al,4
          mov     [si+47+8],al

          mov     al,3
          mov     bl,[es:di+63*2+1]
          test    bl,100b               ;DMA 2
          jnz     short SelectedDMANotSet
          dec     al
          test    bl,10b                ;DMA 1
          jnz     short SelectedDMANotSet
          dec     al
          test    bl,1b                 ;DMA 0
          jnz     short SelectedDMANotSet
          dec     al
SelectedDMANotSet:
          shl     al,4
          mov     [si+96],al            ;selected DMA

          test    byte [es:di+106],100b
          jz      short Word70xxNotValid
          mov     al,[es:di+88*2]
          or      al,al
          jz      short UDMANotSupport
          mov     bl,9
NextUDMABitCheck:
          shl     al,1
          dec     bl
          jnc     short NextUDMABitCheck
          or      [si+47+8],bl          ;UDMA

          mov     al,[es:di+88*2+1]
          or      al,al
          jz      short UDMANotSupport
          mov     bl,9
NextSelectedUDMABitCheck:
          shl     al,1
          dec     bl
          jnc     short NextSelectedUDMABitCheck
          or      [si+96],bl            ;Selected UDMA

UDMANotSupport:
Word70xxNotValid:
          ret
; ENDP GetATAATAPITransferMode

DetectIDELBA:
          cmp     word [si+34+8],03FFFh
          jz      short GoToDetectLBA
          cmp     word [si+34+8],07FFFh
          jz      short GoToDetectLBA
          cmp     word [si+34+8],0FFFFh
          jnz     short ExitFromDetectLBA
GoToDetectLBA:
          test    byte [es:di+106],10b
          jz      short ExitFromDetectLBA

          mov     eax,[es:di+60*2]
          mov     [TotalNumSectL],eax

          cmp     eax,66059280
          jb      short Heads16InLBA
          mov     word [si+36+8],0FFh
Heads16InLBA:
          sub     edx,edx
          movzx   ebx,word [si+36+8]    ;503 GB max
          div     ebx
          movzx   ebx,word [si+38+8]
          sub     edx,edx
          div     ebx
          mov     [si+34+8],ax
ExitFromDetectLBA:
          ret
; ENDP DetectIDELBA

GetAtaAtapiDriveName:
          mov     ax,[es:di+54]
          cmp     ax,2020h
          jz      short DetectSpace
          cmp     [es:di+56],ax
          jz      short ErrorInDriveName
DetectSpace:
          push    si
          push    di
          push    ds
          push    es

          push    es
          push    ds
          pop     es
          pop     ds

          mov     di,si
          mov     si,54
          mov     cx,20
          cld
          cmp     dword [si],2D524353h
          jz      short NextAtaAtapiNameWordForSCR630
          call    GetIDString
          jmp     short EndAtaAtapiNameWord
NextAtaAtapiNameWordForSCR630:
          rep movsw
EndAtaAtapiNameWord:

          add     di,18
          mov     si,20                 ;Serial num
          mov     cx,10
          call    GetIDString
          inc     di
          mov     si,46                 ;Firmware
          mov     cx,4
          call    GetIDString
          pop     es
          pop     ds
          pop     di
          pop     si

          mov     bx,40
NextByteDriveModelToCorrect:
          cmp     byte [si+bx-1],32
          ja      short EndCorrectDriveModel
          mov     byte [si+bx-1],0
          dec     bx
          jnz     short NextByteDriveModelToCorrect
EndCorrectDriveModel:
          mov     bx,20
NextByteSerialNumToCorrect:
          cmp     byte [si+bx+57],32
          ja      short EndCorrectSerialNum
          mov     byte [si+bx+57],0
          dec     bx
          jnz     short NextByteSerialNumToCorrect
EndCorrectSerialNum:
          mov     bx,8
NextByteRevisionToCorrect:
          cmp     byte [si+bx+78],32
          ja      short EndCorrectRevision
          mov     byte [si+bx+78],0
          dec     bx
          jnz     short NextByteRevisionToCorrect
EndCorrectRevision:
          clc
          ret
ErrorInDriveName:
          stc
          ret
; ENDP GetAtaAtapiDriveName

GetIDEBaseIOPort:

          sub     ch,ch
          mov     cl,[NumPCIStr]
          or      cx,cx
          jz      IDEControllerNotFound
          mov     word [PCIDevRepOfs],0
FaindPCIIDEControllerForRep:
          call    GetPCIDeviceFromBuffer

          mov     si,PCIIDEDevList
NextPCIIDENameCheck:
          cld
          lodsd
          or      eax,eax
          jz      short EndOfPCIIDEDevName
          cmp     eax,[PCIVEN]
          jz      short GetIOBase
          jmp     short NextPCIIDENameCheck
EndOfPCIIDEDevName:
          loop    FaindPCIIDEControllerForRep

          mov     word [PCIDevRepOfs],0
          mov     cl,[NumPCIStr]
FaindPCIIDEControllerStorageForRep:
          call    GetPCIDeviceFromBuffer
          cmp     word [SubClass],0104h
          jz      short GetIOBase
          cmp     word [SubClass],0180h
          jz      short GetIOBase
          loop    FaindPCIIDEControllerStorageForRep
          jmp     short IDEControllerNotFound

GetIOBase:

          mov     ecx,[MemBase0]
          jcxz    IDEControllerNotFound
          test    cl,1
          jz      short IDEControllerNotFound
          and     cl,0FCh
          cmp     cx,1F0h
          jz      short DetectedPrimStandardPort
          mov     eax,[MemBaseRange0]
          inc     eax
          sub     eax,ecx
          cmp     eax,8
          jnz     short DetectedPrimStandardPort
          mov     [IDE2BaseIO],cx
          sub     cx,cx
          mov     [IDE3BaseIO],cx
DetectedPrimStandardPort:

          mov     ecx,[MemBase2]
          jcxz    IDEControllerNotFound
          test    cl,1
          jz      short IDEControllerNotFound
          and     cl,0FCh
          cmp     cx,1F0h
          jz      short DetectedSecondStandardPort
          mov     eax,[MemBaseRange2]
          inc     eax
          sub     eax,ecx
          cmp     eax,8
          jnz     short DetectedSecondStandardPort
          mov     [IDE3BaseIO],cx
DetectedSecondStandardPort:
IDEControllerNotFound:
NoPCIBusFoundForGetPCIIDE:
          ret
; ENDP GetIDEBaseIOPort

GetPCIDeviceFromBuffer:
          push    cx
          push    ds
          mov     di,NumberPCIBus
          mov     si,[PCIDevRepOfs]
          push    word [PCIDevRepSeg]
          pop     ds
          mov     cx,PCIDevLength
          cld
          rep movsb
          pop     ds
          mov     [PCIDevRepOfs],si
          pop     cx
          ret
; ENDP GetPCIDeviceFromBuffer

ReadHDD5:
          push    ax
          mov     al,5
          jmp     short GoTOHDDRead
ReadHDD1:
          push    ax
          mov     al,1
GoTOHDDRead:
          push    bx
          push    cx
          push    dx
          push    si
          mov     dl,[TestingHDDnumber]
          or      dl,80h
          sub     dh,dh
          mov     cx,01h
          mov     ah,02h
          call    ExecINT13
          pop     si
          pop     dx
          pop     cx
          pop     bx
          pop     ax
          ret
; ENDP ReadHDD1
; ENDP ReadHDD5

SetIDEPM:
          mov     si,NumDriveName0
          mov     bx,0x4d50
          jmp     short PutIDEdev
SetIDEPS:
          mov     si,NumDriveName1
          mov     bx,0x5350
          jmp     short PutIDEdev
SetIDESM:
          mov     si,NumDriveName2
          mov     bx,0x4d53
          jmp     short PutIDEdev
SetIDESS:
          mov     si,NumDriveName3
          mov     bx,0x5353
          jmp     short PutIDEdev
SetIDETM:
          mov     si,NumDriveName4
          mov     bx,0x4d54
          jmp     short PutIDEdev
SetIDETS:
          mov     si,NumDriveName5
          mov     bx,0x5354
          jmp     short PutIDEdev
SetIDEQM:
          mov     si,NumDriveName6
          mov     bx,0x4d51
          jmp     short PutIDEdev
SetIDEQS:
          mov     si,NumDriveName7
          mov     bx,0x5351
PutIDEdev:
          mov     [IDEATAdevices],bx
          cmp     [si+32+8],ax
          ret
; ENDP SetIDEQS
; ENDP SetIDEQM
; ENDP SetIDETS
; ENDP SetIDETM
; ENDP SetIDESS
; ENDP SetIDESM
; ENDP SetIDEPS
; ENDP SetIDEPM

SpeedTrackCDROM:
          call    ReadSectorsCDROM
          jnc     short NoErrSectors
          inc     word [TotalError]
          inc     byte [ErrorRead]
          call    VTOC
          jc      CDErrExit
VTOCNormal:
          jmp     short FoundErr
NoErrSectors:
          mov     byte [ErrorRead],0
FoundErr:
          ret
; ENDP SpeedTrackCDROM

          align 2
SeekTrack:
          push    eax
          push    ecx
          push    ebx
          push    edx
          mov     byte [Int13Error],0
          cmp     byte [Int13ExtSup],1
          jnz     short NotSupportInt13ExtForSeek

          mul     dword [Heads]
          mul     dword [Sectors]
          mov     [AbsNumBlockL],eax
          mov     [AbsNumBlockH],edx

          mov     si,DiskAdrPack
          mov     dl,[DefaultDrive]
          mov     ah,47h                ;Extended Seek
          jmp     short GoInt13ExtSeek

          align 2
NotSupportInt13ExtForSeek:
          mov     cl,ah
          shl     cl,6h
          mov     ch,al
          or      cl,1
          sub     dh,dh
          mov     dl,[DefaultDrive]
          mov     ah,0Ch
GoInt13ExtSeek:
          or      dl,80h
          int     13h
          jnc     short SeekPassed
          mov     byte [Int13Error],1
SeekPassed:
          pop     edx
          pop     ebx
          pop     ecx
          pop     eax
          ret
; ENDP SeekTrack

          align 2
ExecINT13:
          push    es
          mov     bx,[EndProgram]
          mov     es,bx
          xor     bx,bx
          int     13h
          jnc     short ExecINT13Error
          mov     byte [Int13Error],1
ExecINT13Error:
          pop     es
          ret
; ENDP ExecINT13

          align 2
GetHDDCacheSpeed:
          mov     byte [Int13Error],0
          push    cx
          mov     al,cl
          mov     cl,1
          mov     ch,[HeadNumber]
          mov     dh,ch
          mov     dl,[DefaultDrive]
          or      dl,80h
          mov     ah,02h
          call    ExecINT13

          pop     cx
          mov     al,cl
          push    cx
          call    StartNewTimer
          mov     cx,16
NextBlockReadForHDDCache:
          push    ax
          push    cx
          mov     cl,1
          mov     ch,[HeadNumber]
          mov     dh,ch
          mov     dl,[DefaultDrive]
          or      dl,80h
          mov     ah,02h
          call    ExecINT13
          pop     cx
          pop     ax
          loop    NextBlockReadForHDDCache
          call    StopNewTimer
          cmp     byte [Int13Error],1
          jnz     short NoErrorsInGetHDDCacheSpeed
          sub     eax,eax
NoErrorsInGetHDDCacheSpeed:
          pop     cx
          ret
; ENDP GetHDDCacheSpeed

          align 2
SpeedTrack:
          mov     byte [Int13Error],0
          cmp     byte [Int13ExtSup],1
          jz      short GoGetSpeedTrackForInt13Ext
          push    dx
          mov     dh,[FirstHead]
          align 2
VerifyFromNextHead:
          push    ax
          push    cx
          push    bx
          push    dx
          mov     cl,ah
          shl     cl,6h
          mov     ch,al
          inc     cx
          mov     dl,[DefaultDrive]
          or      dl,80h
          mov     ah,04h                ;Verify
          mov     al,[Sectors]
          call    ExecINT13
          pop     dx
          pop     bx
          pop     cx
          pop     ax
          inc     dh
          cmp     dh,[EndHead]
          jnz     short VerifyFromNextHead
          pop     dx
          ret
          align 2
GoGetSpeedTrackForInt13Ext:
          push    eax
          push    ecx
          push    ebx
          push    edx

          mul     dword [Heads]
          add     eax,[FirstHead]
          adc     edx,0
          mov     ebx,[Sectors]
          mov     [NumTransferBlock],bx
          mul     ebx
          mov     [AbsNumBlockL],eax
          mov     [AbsNumBlockH],edx

          mov     ecx,[TestHeads]
          align 2
VerifyFromNextHeadInt13ext:

          mov     si,DiskAdrPack
          mov     dl,[DefaultDrive]
          or      dl,80h
          mov     ah,44h                ;Extended Verify
          int     13h
          jnc     short VerifyFromNextHeadInt13extPassed
          mov     byte [Int13Error],1
VerifyFromNextHeadInt13extPassed:
          mov     ebx,[Sectors]
          add     [AbsNumBlockL],ebx
          adc     dword [AbsNumBlockH],0
          dec     ecx
          jnz     short VerifyFromNextHeadInt13ext

          pop     edx
          pop     ebx
          pop     ecx
          pop     eax
          ret
; ENDP SpeedTrack

          align 2
ReadTrack:
          mov     byte [Int13Error],0
          cmp     byte [Int13ExtSup],1
          jz      short GoGetReadTrackForInt13Ext
          push    dx
          mov     dh,[FirstHead]
          align 2
ReadFromNextHead:
          push    ax
          push    cx
          push    bx
          push    dx
          mov     cl,ah
          shl     cl,6h
          mov     ch,al
          inc     cx
          mov     dl,[DefaultDrive]
          or      dl,80h
          mov     ah,02h
          mov     al,[Sectors]
          call    ExecINT13
          pop     dx
          pop     bx
          pop     cx
          pop     ax
          inc     dh
          cmp     dh,[EndHead]
          jnz     short ReadFromNextHead
          pop     dx
          ret
          align 2
GoGetReadTrackForInt13Ext:
          push    eax
          push    ecx
          push    ebx
          push    edx

          mul     dword [Heads]
          add     eax,[FirstHead]
          adc     edx,0
          mov     ebx,[Sectors]
          mov     [NumTransferBlock],bx
          mul     ebx
          mov     [AbsNumBlockL],eax
          mov     [AbsNumBlockH],edx

          mov     ecx,[TestHeads]
          align 2
ReadFromNextHeadInt13ext:

          mov     si,DiskAdrPack
          mov     dl,[DefaultDrive]
          or      dl,80h
          mov     ah,42h                ;Extended Read
          int     13h
          jnc     short ReadFromNextHeadInt13extPassed
          mov     byte [Int13Error],1
ReadFromNextHeadInt13extPassed:
          mov     ebx,[Sectors]
          add     [AbsNumBlockL],ebx
          adc     dword [AbsNumBlockH],0

          dec     ecx
          jnz     short ReadFromNextHeadInt13ext

          pop     edx
          pop     ebx
          pop     ecx
          pop     eax

          ret
; ENDP ReadTrack

          align 2
WriteTrack:
          mov     byte [Int13Error],0
          cmp     byte [Int13ExtSup],1
          jz      short GoGetWriteTrackForInt13Ext
          push    dx
          mov     dh,[FirstHead]
          align 2
WriteFromNextHead:
          push    ax
          push    cx
          push    bx
          push    dx

          mov     cl,ah
          shl     cl,6h
          mov     ch,al
          inc     cx
          mov     dl,[DefaultDrive]
          or      dl,80h
          mov     ah,03h                ;Write
          mov     al,[Sectors]
          call    ExecINT13
          pop     dx
          pop     bx
          pop     cx
          pop     ax
          inc     dh
          cmp     dh,[EndHead]
          jnz     short WriteFromNextHead
          pop     dx
          ret
          align 2
GoGetWriteTrackForInt13Ext:
          push    eax
          push    ecx
          push    ebx
          push    edx

          mul     dword [Heads]
          add     eax,[FirstHead]
          adc     edx,0
          mov     ebx,[Sectors]
          mov     [NumTransferBlock],bx
          mul     ebx

          mov     [AbsNumBlockL],eax
          mov     [AbsNumBlockH],edx

          mov     ecx,[TestHeads]
          align 2

WriteFromNextHeadInt13ext:

          mov     si,DiskAdrPack
          mov     dl,[DefaultDrive]
          or      dl,80h
          mov     ah,43h                ;Extended Write
          int     13h
          jnc     short WriteFromNextHeadInt13extPassed
          mov     byte [Int13Error],1
WriteFromNextHeadInt13extPassed:
          mov     ebx,[Sectors]
          add     [AbsNumBlockL],ebx
          adc     dword [AbsNumBlockH],0

          dec     ecx
          jnz     short WriteFromNextHeadInt13ext

          pop     edx
          pop     ebx
          pop     ecx
          pop     eax

          ret
; ENDP WriteTrack

          align 2
RandomAccessTrack:
          mov     byte [Int13Error],0
          cmp     byte [Int13ExtSup],1
          jz      short GoGetRandomAccessTrackForInt13Ext
          push    dx
          mov     eax,[Heads]
          call    Rnd
          mov     dh,al
          mov     eax,[Tracks]
          call    Rnd
          push    cx
          push    bx
          mov     cl,ah
          shl     cl,6h
          mov     ch,al
          inc     cx
          mov     dl,[DefaultDrive]
          or      dl,80h
          mov     ax,0201h
          call    ExecINT13
          pop     bx
          pop     cx
          pop     dx
          ret
          align 2
GoGetRandomAccessTrackForInt13Ext:
          push    dx
          mov     eax,[TotalNumSectL]
          call    Rnd
          mov     [AbsNumBlockL],eax
                                        ;          mov     eax,[TotalNumSectH]
                                        ;          call    Rnd
                                        ;          mov     [AbsNumBlockH],eax
          mov     word [NumTransferBlock],1
          mov     si,DiskAdrPack
          mov     dl,[DefaultDrive]
          or      dl,80h
          mov     ah,42h                ;Extended Read
          int     13h
          jnc     short RandomAccessTrackPassedInt13Ext
          mov     byte [Int13Error],1
RandomAccessTrackPassedInt13Ext:
          pop     dx
          ret
; ENDP RandomAccessTrack

          align 2
SeekToTrack0:
          mov     byte [Int13Error],0
          cmp     byte [Int13ExtSup],1
          jz      short SeekToTrack0ForInt13Ext
          push    dx
          sub     dh,dh
          push    cx
          push    bx
          mov     cx,1
          mov     dl,[DefaultDrive]
          or      dl,80h
          mov     ax,0201h
          call    ExecINT13
          pop     bx
          pop     cx
          pop     dx
          ret
          align 2
SeekToTrack0ForInt13Ext:
          push    dx
          mov     dword [AbsNumBlockL],1
          mov     word [NumTransferBlock],1
          mov     si,DiskAdrPack
          mov     dl,[DefaultDrive]
          or      dl,80h
          mov     ah,42h                ;Extended Read
          int     13h
          jnc     short SeekToTrack0PassedInt13Ext
          mov     byte [Int13Error],1
SeekToTrack0PassedInt13Ext:
          pop     dx
          ret
; ENDP SeekToTrack0

          align 2
SeekToCentre:
          mov     byte [Int13Error],0
          cmp     byte [Int13ExtSup],1
          jz      short GoGetRandomAccessTrackForInt13ExtSeekToCentre
          push    dx
          sub     dh,dh
          mov     eax,[Tracks]
          shr     eax,1
          push    cx
          push    bx
          mov     cl,ah
          shl     cl,6h
          mov     ch,al
          inc     cx
          mov     dl,[DefaultDrive]
          or      dl,80h
          mov     ax,0201h
          call    ExecINT13
          pop     bx
          pop     cx
          pop     dx
          ret
          align 2
GoGetRandomAccessTrackForInt13ExtSeekToCentre:
          push    dx
          mov     eax,[TotalNumSectL]
          shr     eax,1
          mov     [AbsNumBlockL],eax
                                        ;          mov     eax,[TotalNumSectH]
                                        ;          call    Rnd
                                        ;          mov     [AbsNumBlockH],eax
          mov     word [NumTransferBlock],1
          mov     si,DiskAdrPack
          mov     dl,[DefaultDrive]
          or      dl,80h
          mov     ah,42h                ;Extended Read
          int     13h
          jnc     short RandomAccessTrackPassedInt13ExtSeekToCentre
          mov     byte [Int13Error],1
RandomAccessTrackPassedInt13ExtSeekToCentre:
          pop     dx
          ret
; ENDP SeekToCentre

          align 2
ReadVTOC:
          call    VTOC
          mov     bx,50h
          push    es
          mov     ax,[EndProgram]
          mov     es,ax
          mov     eax,[es:bx]
          mov     [AllSectorCDROM],eax
          mov     bx,80h
          mov     ax,[es:bx]
          mov     [SectorSize],ax
          pop     es
          ret
; ENDP ReadVTOC

          align 2
VTOC:
          push    ax
          push    cx
          push    bx
          push    dx
          call    RestoreTimerInterrupt
          push    es
          xor     cx,cx
          mov     cl,[ForvCDROM]
          mov     ax,[EndProgram]
          mov     es,ax
          xor     dx,dx
          xor     bx,bx
          mov     ax,1505h
          int     2Fh
          pop     es
          call    SetTimerInterrupt
          pop     dx
          pop     bx
          pop     cx
          pop     ax
          ret
; ENDP VTOC

          align 2
ReadyDrive:
          call    VTOC
          jnc     short DriveReady
          mov     al,[DefaultDrive]
          add     al,48
          mov     [NumCDdrive],al
          mov     si,DriveCDROMNotReady
          call    ClearWindowMesages
          call    ColorStr6x8
NotReadyCDROM:
          call    VTOC
          jnc     short DriveReady
          call    keywaiting
          jz      short NotReadyCDROM
          call    GetCh
          cmp     al,27
          jz      CDErrExit
          jmp     short NotReadyCDROM
DriveReady:
          call    ClearWindowMesages
          mov     si,MesESC
          call    ColorStr6x8
          ret
; ENDP ReadyDrive

          align 2
ZamerCDROMSpeed:
          call    StartNewTimer
          mov     eax,[TekSectorCDROM]

          mov     byte [SectorsCounter],8

Next32BlockRead:
          push    eax
          push    eax
          pop     di
          pop     si
          push    es
          mov     ax,[EndProgram]
          mov     es,ax
          xor     bx,bx
          mov     ax,1508h
          xor     cx,cx
          mov     cl,[ForvCDROM]
          mov     dx,31
          int     2Fh
          pop     es
          pop     eax
          jc      short ErrSectorsRead
          add     eax,31
          dec     byte [SectorsCounter]
          cmp     byte [SectorsCounter],0
          jnz     short Next32BlockRead
          call    StopNewTimer
          jmp     NoErrSectorsRead

ErrSectorsRead:
          call    StopNewTimer
          inc     word [TotalError]
          inc     byte [ErrorRead]
          call    VTOC
          jc      CDErrExit

          jmp     short FoundErr1
NoErrSectorsRead:
          mov     byte [ErrorRead],0
FoundErr1:
          mov     ebx,[BasicDivadeL]
          mov     edx,[BasicDivadeH]
          mov     [BasicDivadeG],eax
          xchg    eax,ebx
          div     ebx
          ret
; ENDP ZamerCDROMSpeed

          align 2
SeekToSector0:
          push    dword [TekSectorCDROM]
          push    word [SectorsRead]
          mov     word [SectorsRead],1
          sub     eax,eax
          mov     [TekSectorCDROM],eax
          call    ReadSectorsCDROM
          pop     word [SectorsRead]
          pop     dword [TekSectorCDROM]
          ret
; ENDP SeekToSector0

          align 2
ZamerCDROMSeekForMashtab:
          mov     eax,[TekSectorCDROMH]
          mov     [TekSectorCDROM],eax
          call    SpeedTrackCDROM
          call    StartNewTimer
          mov     eax,[TekSectorCDROML]
          mov     [TekSectorCDROM],eax
          call    SpeedTrackCDROM
          call    StopNewTimer
          xor     edx,edx
          div     dword [BasicDivadeL]
          ret
; ENDP ZamerCDROMSeekForMashtab

          align 2
ZamerCDROMSeek:
          mov     eax,[TekSectorCDROMH]
          mov     [TekSectorCDROM],eax
          mov     cx,6
          mov     di,NumTekSectorCDROML
          call    BinToAscDecH
          call    NZInMes
          call    ReadSectorsCDROM
          call    StartNewTimer
          mov     eax,[TekSectorCDROML]
          mov     [TekSectorCDROM],eax
          mov     cx,6
          mov     di,NumTekSectorCDROMH
          call    BinToAscDecH
          call    NZInMes
          call    ReadSectorsCDROM
          jnc     short NoErrSectors2
          inc     word [TotalError]
          inc     byte [ErrorRead]
          call    StopNewTimer
          call    VTOC
          jc      CDErrExit
          jmp     short FoundErr2
          align 2
NoErrSectors2:
          call    StopNewTimer
          mov     byte [ErrorRead],0
FoundErr2:
          mov     si,MesSectorCDROMSeek
          call    ColorStr6x8
          ret
; ENDP ZamerCDROMSeek

          align 2
ZamerCDROMRandomAccessTime:
          mov     eax,[TekSectorCDROM]

          mov     cx,6
          mov     di,NumTekSectorCDROMH
          call    BinToAscDecH
          call    NZInMes
          mov     si,MesSectorCDROMSeek
          call    ColorStr6x8
          call    StartNewTimer
          call    ReadSectorsCDROM
          jnc     short NoErrSectors2ForRandomAccessTime
          inc     word [TotalError]
          inc     byte [ErrorRead]
          call    StopNewTimer
          call    VTOC
          jc      CDErrExit
          jmp     short FoundErr2ForRandomAccessTime
          align 2
NoErrSectors2ForRandomAccessTime:
          call    StopNewTimer
          mov     byte [ErrorRead],0
FoundErr2ForRandomAccessTime:
          ret
; ENDP ZamerCDROMRandomAccessTime

          align 2
ReadSectorsCDROM:
          push    dword [TekSectorCDROM]
          pop     di
          pop     si
          push    es
          mov     ax,[EndProgram]
          mov     es,ax
          xor     bx,bx
          mov     ax,1508h
          xor     cx,cx
          mov     cl,[ForvCDROM]
          mov     dx,[SectorsRead]
          int     2Fh
          pop     es
          ret
; ENDP ReadSectorsCDROM

          align 2
GrafikCDROM:
          cmp     byte [ErrorRead],0
          jz      short NormalReadTracks
          mov     ax,[TotalError]
          mov     di,NumTotalError
          mov     cx,3
          call    BinToAscDec
          call    NZInMes
          inc     cx
          xor     ax,ax
          jmp     short NonError
          align 2
NormalReadTracks:

          mov     eax,[RealResultSpeed]
          xor     edx,edx
          div     dword [DivMastabCDROM]
          mov     dx,[OldReadUnstab]
          shr     dx,1
          cmp     ax,dx
          mov     byte [UnstabRead],0
          ja      short NonUnstab
          cmp     dword [KolihProhodov],3
          jbe     short NoFixUnstab

          inc     word [TotalUnstab]
          mov     byte [UnstabRead],1
NoFixUnstab:
          push    ax
          mov     ax,[TotalUnstab]
          mov     di,NumTotalUnstab
          mov     cx,3
          call    BinToAscDec
          call    NZInMes
          pop     ax
NonUnstab:
          mov     [OldReadUnstab],ax
NonError:
          cmp     ax,254
          jbe     short NormalPointCDROM
          mov     ax,254
NormalPointCDROM:
          mov     [TekuhPointVert],ax
          cmp     dword [KolihProhodov],1
          ja      short NoNulTrackCDROM
          mov     [OldTekuhPointVert],ax
NoNulTrackCDROM:

          mov     [TekuhPointVert],ax
          mov     cx,[OldTekuhPointVert]
          cmp     ax,cx
          jbe     short TekuhPointVertNoBigCDROM
          mov     [PointVert],ax
          sub     ax,cx
          mov     cx,ax
          jmp     short LineGraphCDROM
TekuhPointVertNoBigCDROM:
          mov     [PointVert],cx
          sub     cx,ax
LineGraphCDROM:

          mov     bp,4+8
          cmp     byte [ErrorRead],0
          push    ax
          mov     al,[ErrorRead]
          mov     [OldErrorRead],al
          pop     ax
          jnz     short ErrorCDROMRead
          cmp     byte [OldErrorRead],0
          push    ax
          mov     al,[ErrorRead]
          mov     [OldErrorRead],al
          pop     ax
          jnz     short ErrorCDROMRead
          mov     bp,6+8
          cmp     byte [UnstabRead],0
          jnz     short ErrorCDROMRead
          push    bx
          mov     ebx,[MaxResultSpeed]
          shr     ebx,1
          cmp     ebx,[RealResultSpeed]
          pop     bx
          ja      short ErrorCDROMRead
          cmp     byte [OldUnstab],0
          push    ax
          mov     al,[UnstabRead]
          mov     [OldUnstab],al
          pop     ax
          jnz     short ErrorCDROMRead
          cmp     byte [Method],1
          jnz     short DetectedFastTestForSkipLine
          xor     bp,bp
          cmp     dword [KolihProhodov],1
          jz      short ErrorCDROMRead
DetectedFastTestForSkipLine:
          mov     bp,2+8
ErrorCDROMRead:

          cmp     byte [Method],1
          jz      short DetectedFullTestForCDReadGraph
          mov     eax,[KolihProhodov]
          cmp     eax,1
          jz      short SkipPrnFirstLineForCDReadGraph
          shl     ax,2
          add     ax,313-4-4
          mov     bx,271
          mov     dx,bx
          sub     bx,[TekuhPointVert]
          sub     dx,[OldTekuhPointVert]
          mov     cx,ax
          add     cx,4
          xchg    ax,cx
          call    ColorLine
SkipPrnFirstLineForCDReadGraph:
          ret
DetectedFullTestForCDReadGraph:
          or      cx,cx
          jnz     short LineNotPresentCDROM
          inc     cx
LineNotPresentCDROM:
          mov     eax,[TekSectorCDROM]
          mov     ebx,[OsnovnDivade]
FastMethod:
          xor     edx,edx
          div     ebx
          mov     bx,[HorKoord]
          cmp     ax,bx
          jbe     short HorKoordNeIzmenilas
          inc     bx
HorKoordNeIzmenilas:
          mov     [HorKoord],bx
KoordDetect:
          mov     bx,[HorKoord]
          mov     ax,313
          add     ax,bx
          mov     bx,271
          sub     bx,[PointVert]
          call    ColorVerLine
          ret
; ENDP GrafikCDROM

          align 2
GrafikCDROMSeek:
          mov     eax,[RealResultSpeed]
          xor     edx,edx
          div     dword [DivMastabCDROM]
          xor     edx,edx
          div     dword [BasicDivadeL]

          cmp     ax,254
          jbe     short NormalPointCDROMSeek
          mov     ax,254
NormalPointCDROMSeek:
          mov     [TekuhPointVert],ax
          cmp     dword [KolihProhodov],1
          ja      short NoNulTrackCDROMSeek
          mov     [OldTekuhPointVert],ax
NoNulTrackCDROMSeek:

          mov     [TekuhPointVert],ax
          mov     cx,[OldTekuhPointVert]
          cmp     ax,cx
          jbe     short TekuhPointVertNoBigCDROMSeek
          mov     [PointVert],ax
          sub     ax,cx
          mov     cx,ax
          jmp     short LineGraphCDROMSeek
TekuhPointVertNoBigCDROMSeek:
          mov     [PointVert],cx
          sub     cx,ax
LineGraphCDROMSeek:

          inc     word [HorKoord]
          mov     bx,[HorKoord]
          mov     ax,313
          add     ax,bx

          mov     bx,271
          sub     bx,[PointVert]
          or      cx,cx
          jnz     short LineNotPresentCDROMSeek
          inc     cx
LineNotPresentCDROMSeek:
          mov     bp,[CDROMSeekColor]
          call    ColorVerLine
          ret
; ENDP GrafikCDROMSeek

PrnTekSector:
          mov     eax,[TekSectorCDROM]
          mov     cx,6
          mov     di,NumTekSectorCDROM
          call    BinToAscDecH
          call    NZInMes
          mov     eax,[KolihProhodov]
          movzx   ebx,word [SectorsRead]
          mul     ebx
          movzx   ebx,word [SectorSize]
          mul     ebx
          shr     eax,20
          mov     cx,4
          mov     di,NumTotalRead
          call    BinToAscDecH
          call    NZInMes
          mov     si,MesSectorCDROM
          call    ColorStr6x8
          ret
; ENDP PrnTekSector

MastabSpeedCDROM:
          mov     eax,[MaxResSpeedMashtab]

          mov     ebx,280
          sub     edx,edx
          div     ebx
          mov     ebx,150
          sub     edx,edx
          div     ebx
          mul     ebx
          add     eax,ebx
          mov     si,ax
          mov     ebx,314
          mul     ebx
          sub     edx,edx
          mov     ebx,100
          div     ebx
          mov     bx,ax

          mov     byte [NumSDxSpeed],23
          call    GetSpeedMashtab
          mov     byte [NumSDxSpeed],0
          mov     si,MesKbsec
          call    ColorStr6x8
          ret
; ENDP MastabSpeedCDROM

PrintHDD:
          cmp     word [si+32+8],8000h
          jnz     AtapiNotFound
          push    si
          mov     ax,[IDEATAdevices]
          mov     [AtaPortLetter],al
          mov     [AtaMSLetter],ah
          mov     si,MesHDDforInfo
          call    ColorStr6x8
          pop     si
          jmp     short PrintHDDModel

PrintCDROM:

          cmp     byte [si+32+8+1],20h
          jnz     short AtapiNotFound
          push    si
          mov     ax,[IDEATAPIdevices]
          mov     [AtapiPortLetter],al
          mov     [AtapiMSLetter],ah
          cmp     byte [si+32+8],5h
          pushf
          mov     si,MesATAPIPort
          call    ColorStr6x8
          popf
          mov     si,MesCDROMforInfo
          jz      short DetectCDROMforInfo
          mov     si,MesATAPIforInfo
DetectCDROMforInfo:
          call    ColorStr6x8
          pop     si
PrintHDDModel:
          push    dword [si+31]

          cmp     byte [si+32],0
          jz      short NotNidedCorrectForModelStrLength
          mov     dword [si+31],01019h
NotNidedCorrectForModelStrLength:

          call    ColorStr6x8
          pop     dword [si+31]
          cmp     byte [si+32-6],0
          jnz     short CanNotPrnXspeed
          cmp     byte [si+32+8],5h
          jnz     short CanNotPrnXspeed
          mov     ax,[si+88]
          mov     bx,176
          cmp     ax,bx
          jb      short CanNotPrnXspeed
          sub     dx,dx
          div     bx
          mov     cx,3
          mov     di,NumRepXSpeed
          call    BinToAscDec
          push    si
          mov     si,MesRepXSpeed
          call    ColorStr6x8
          mov     si,NumRepXSpeed
          call    NonZeroPrn
          call    ColorStr6x8
          pop     si
CanNotPrnXspeed:
          inc     byte [ForBaseFrame]
AtapiNotFound:
          ret
; ENDP PrintCDROM
; ENDP PrintHDD

GetPnPBios:
          push    es
          mov     ax,0F000h
          mov     es,ax
          sub     di,di
NextSearchPnP:
          cmp     dword [es:di],0x506e5024
          jz      short SearhPnPComplite
          inc     di
          cmp     di,65530
          jnz     short NextSearchPnP
          jmp     short PnPBiosNotSupport
SearhPnPComplite:
          sub     cx,cx
          mov     bp,cx
          mov     al,cl

          mov     cl,[es:di+5]
VerifyChecksum:
          add     al,[es:di+bp]
          inc     bp
          loop    VerifyChecksum
          or      al,al
          jnz     short PnPBiosNotSupport
          mov     eax,[es:di+0Dh]
          mov     [PnPCall],eax
          mov     ax,[es:di+1Bh]
          mov     [BiosSelector],ax
          mov     ax,[BiosSelector]
          push    ax
          push    ds
          mov     si,DMIstorageSize
          push    si
          push    ds
          mov     si,DMIstorageBase
          push    si
          push    ds
          mov     si,StructureSize
          push    si
          push    ds
          mov     si,NumStructures
          push    si
          push    ds
          mov     si,DMIBiosRevision
          push    si
          push    50h
          call    far [PnPCall]
          add     sp,24
          or      ax,ax
          jnz     short PnPBiosNotSupport
          cmp     word [NumStructures],0
          jz      short PnPBiosNotSupport
          mov     byte [PnPBiosSupport],1
PnPBiosNotSupport:
          pop     es
          ret
; ENDP GetPnPBios

GetPnPBiosStructure:
          push    cx
          push    es
          mov     ax,[EndProgram]
          mov     es,ax
          sub     di,di
          mov     ax,di
          mov     cx,256
          cld
          rep stosw
          mov     ax,[BiosSelector]
          push    ax                    ;push BiosSelector
          mov     eax,[DMIstorageBase]
          shr     eax,4
          push    ax                    ;push dmiSelector
          push    es                    ;push segment/selector of dmiStrucBuffer
          push    0                     ;push offset of dmiStrucBuffer
          push    ds                    ;push segment/selector of Structure
          mov     si,Structure
          push    si                    ;push offset of Structure
          push    51h                   ;push GET_ DMI_STRUCTURE
          call    far [PnPCall]
          add     sp,14
          or      ax,ax
          jnz     short StructureError
          clc
          jmp     short StructureOk
StructureError:
          stc
StructureOk:
          pop     es
          pop     cx
          ret
; ENDP GetPnPBiosStructure

GetSPDInfo:
          cmp     byte [DisableSPDread],1
          jz      SPDReadDisabledByCommandLine

          mov     byte [SMBusHost],1
                                        ;mov cx,0E480h
                                        ;mov     [SISSMBusHost],1
                                        ;jmp CheckSMBUSAdr
          mov     cx,7113h              ; Intel PIIX4 Power Management Controller
          mov     dx,8086h
          call    FaindPCIDevice
          jnc     SMBus7113Faund

          mov     byte [SMBusHost],28
          mov     cx,719Bh              ; Intel 82440MX Power Management Controller
          mov     dx,8086h
          call    FaindPCIDevice
          jnc     SMBus7113Faund

          mov     byte [SMBusHost],2
          mov     cx,2410h              ; Intel 82801AA Chipset SMBus Controller
          mov     dx,8086h
          call    FaindPCIDevice
          mov     cx,2413h              ; Intel 82801AA Chipset SMBus Controller
          jnc     GetICHSMBus

          mov     byte [SMBusHost],3
          mov     cx,2420h              ; Intel 82801AB Chipset SMBus Controller
          mov     dx,8086h
          call    FaindPCIDevice
          mov     cx,2423h              ; Intel 82801AA Chipset SMBus Controller
          jnc     GetICHSMBus

          mov     byte [SMBusHost],4
          mov     cx,2440h              ; 82801BA (ICH2) LPC Interface Controller
          mov     dx,8086h
          call    FaindPCIDevice
          mov     cx,2443h              ; 82801BA (ICH2) SMBus Controller
          jnc     GetICHSMBus

          mov     byte [SMBusHost],5
          mov     cx,244Ch              ; 82801BA (ICH2M) LPC Interface Controller
          mov     dx,8086h
          call    FaindPCIDevice
          mov     cx,2443h              ; 82801BA (ICH2M) SMBus Controller
          jnc     GetICHSMBus

          mov     byte [SMBusHost],6
          mov     cx,2450h              ; 82801E (ICH3E) LPC Interface Controller
          mov     dx,8086h
          call    FaindPCIDevice
          mov     cx,2453h              ; 82801E (ICH3E) SMBus Controller
          jnc     GetICHSMBus

          mov     byte [SMBusHost],7
          mov     cx,2480h              ; (ICH3) LPC Interface Controller
          mov     dx,8086h
          call    FaindPCIDevice
          mov     cx,2483h              ; (ICH3) SMBus Controller
          jnc     GetICHSMBus
          mov     cx,248Ch              ; 82801CAM (ICH3-M) LPC Interface
          mov     dx,8086h
          call    FaindPCIDevice
          mov     cx,2483h              ; (ICH3) SMBus Controller
          jnc     GetICHSMBus

          mov     byte [SMBusHost],8
          mov     cx,24C0h              ; ICH4 LPC Interface
          mov     dx,8086h
          call    FaindPCIDevice
          mov     cx,24C3h              ; ICH4 SMBus Controller
          jnc     GetICHSMBus
          mov     cx,24CCh              ; ICH4 LPC Interface
          mov     dx,8086h
          call    FaindPCIDevice
          mov     cx,24C3h              ; ICH4 SMBus Controller
          jnc     GetICHSMBus

          mov     byte [SMBusHost],31
          mov     cx,24D0h              ; ICH5 LPC Interface
          mov     dx,8086h
          call    FaindPCIDevice
          mov     cx,24D3h              ; ICH5 SMBus Controller
          jnc     GetICHSMBus
          mov     cx,24DCh              ; ICH5 LPC Interface
          mov     dx,8086h
          call    FaindPCIDevice
          mov     cx,24D3h              ; ICH5 SMBus Controller
          jnc     GetICHSMBus

          mov     byte [SMBusHost],9
          mov     cx,3050h              ; VIA 596B Power Management Controller
          mov     dx,1106h
          call    FaindPCIDevice
          jnc     SMBusHostFaundVIA596

          mov     byte [SMBusHost],10
          mov     cx,3057h              ; VIA 686A Power Management Controller
          mov     dx,1106h
          call    FaindPCIDevice
          mov     di,90h
          jnc     SMBusHostFaundVIA686A

          mov     byte [SMBusHost],29
          mov     cx,7403h              ; AMD-755 Power Management Controller
          mov     dx,1022h
          call    FaindPCIDevice
          mov     di,58h
          jnc     AMD756SMbus

          mov     byte [SMBusHost],11
          mov     cx,740Bh              ; AMD-756 Power Management Controller
          mov     dx,1022h
          call    FaindPCIDevice
          mov     di,58h
          jnc     AMD756SMbus

          mov     byte [SMBusHost],12
          mov     cx,7413h              ; AMD-766
          mov     dx,1022h
          call    FaindPCIDevice
          mov     di,58h
          jnc     AMD766SMbus

          mov     byte [SMBusHost],13
          mov     cx,7443h              ; AMD-768
          mov     dx,1022h
          call    FaindPCIDevice
          mov     di,58h
          jnc     AMD768SMbus

          mov     byte [SMBusHost],14
          mov     cx,1533h              ; ALI M1533 Aladdin IV/V ISA South Bridge
          mov     dx,10B9h
          call    FaindPCIDevice

          jc      short GoTodetectALI7101
          mov     di,5Dh
          call    ReadCfgByte
          and     cl,0BFh
          call    WriteCfgByte
          mov     di,5Fh
          call    ReadCfgByte
          and     cl,0FBh
          call    WriteCfgByte
GoTodetectALI7101:
          mov     cx,7101h              ; ALI M7101 Power Management Controller
          mov     dx,10B9h
          call    FaindPCIDevice
          jnc     GetALISMBusAccess

          mov     byte [SMBusHost],15
          mov     cx,3051h              ; VIA 686 Power Management Controller
          mov     dx,1106h
          call    FaindPCIDevice
          jnc     SMBusHostFaundVIA686

          mov     byte [SMBusHost],16
          mov     cx,8235h              ; VIA VT8235
          mov     dx,1106h
          call    FaindPCIDevice
          mov     di,090h
          jnc     SMBusHostFaundVIAVT8235

          mov     byte [SMBusHost],17
          mov     cx,8231h              ; VIA VT8231
          mov     dx,1106h
          call    FaindPCIDevice
          mov     di,0B0h
          jnc     SMBusHostFaundVIAVT8231

          mov     byte [SMBusHost],18
          mov     cx,3074h              ; VIA VT8233
          mov     dx,1106h
          call    FaindPCIDevice
          mov     di,0D0h
          jnc     SMBusHostFaundVIAVT8233

          mov     byte [SMBusHost],19
          mov     cx,3109h              ; VIA VT8233C
          mov     dx,1106h
          call    FaindPCIDevice
          mov     di,0D0h
          jnc     SMBusHostFaundVIAVT8233

          mov     byte [SMBusHost],20
          mov     cx,3147h              ; VIA VT8233?
          mov     dx,1106h
          call    FaindPCIDevice
          mov     di,0D0h
          jnc     SMBusHostFaundVIAVT8233

          mov     byte [SMBusHost],21
          mov     cx,3177h              ; VIA VT8235
          mov     dx,1106h
          call    FaindPCIDevice
          mov     di,0D0h
          jnc     SMBusHostFaundVIAVT8233

          mov     byte [SMBusHost],32
          mov     cx,3227h              ; VIA VT8237
          mov     dx,1106h
          call    FaindPCIDevice
          mov     di,0D0h
          jnc     SMBusHostFaundVIAVT8233

          mov     byte [SMBusHost],22
          mov     cx,0200h              ; Reliance OSB4
          mov     dx,1166h
          call    FaindPCIDevice
          mov     di,090h
          jnc     SMBusHostFaundRelianceOSB4

          mov     byte [SMBusHost],24

          mov     cx,0016h              ; SiS SMBus
          mov     dx,1039h
          call    FaindPCIDevice
          jc      short SiS0016SMBusHostNotFound

          jmp     GetAndCorrectSiSSMBA2
SiS0016SMBusHostNotFound:

          mov     cx,0018h              ; SiS SMBus
          mov     dx,1039h
          call    FaindPCIDevice
          jc      short SiS0018SMBusHostNotFound
          jmp     short SiS0008SMBusRevZero

SiS0018SMBusHostNotFound:
          mov     cx,0961h              ; SiS SMBus
          mov     dx,1039h
          call    FaindPCIDevice
          jc      short SiS0961SMBusHostNotFound
          jmp     short SiS0008SMBusRevZero
SiS0961SMBusHostNotFound:

          mov     cx,5513h              ; SiS SMBus
          mov     dx,1039h
          call    FaindPCIDevice
          jc      short SiS5513SMBusHostNotFound
          jmp     short SiS0008SMBusRevZero
SiS5513SMBusHostNotFound:

          mov     byte [SMBusHost],23

          mov     cx,0008h              ; SiS SMBus
          mov     dx,1039h
          call    FaindPCIDevice
          jc      short SiS0008SMBusHostNotFound
          mov     di,8
          call    ReadCfgByte
          or      cl,cl
          jz      short SiS0008SMBusRevZero
          cmp     al,0B0h
          jb      short ExitFromGetSiSSMBA

          mov     byte [SMBusHost],23
          mov     di,90h
          jmp     GetAndCorrectSiSSMBA1

SiS0008SMBusRevZero:

          mov     di,77h
          call    ReadCfgByte
          and     cl,0EFh
          call    WriteCfgByte
          mov     cx,0016h              ; SiS SMBus
          mov     dx,1039h
          call    FaindPCIDevice
          jc      short ExitFromGetSiSSMBA
          mov     byte [SMBusHost],24
          jmp     GetAndCorrectSiSSMBA2

SiS0008SMBusHostNotFound:

ExitFromGetSiSSMBA:

          mov     byte [SMBusHost],25
          mov     cx,01B4h              ; nForce SMBus Controller
          mov     dx,10DEh
          call    FaindPCIDevice
          mov     di,10h
          jnc     GetnForceSMBusAddr

          mov     byte [SMBusHost],26
          mov     cx,0064h              ; nForce MCP-T SMBus Controller
          mov     dx,10DEh
          call    FaindPCIDevice
          mov     di,50h
          jnc     GetnForceMCPTSMBusAddr
                                        ;          mov     [SMBusHost],27
                                        ;          mov     cx,00D4h         ; nForce MCP3 SMBus Controller
                                        ;          mov     dx,10DEh
                                        ;          call    FaindPCIDevice
                                        ;          mov     di,10h
                                        ;          jnc     GetnForceSMBusAddr

          mov     byte [SMBusHost],30
          mov     cx,0227h              ; Reliance OSB4 Checked ????
          mov     dx,1166h
          call    FaindPCIDevice
          mov     di,090h
          jnc     SMBusHostFaundRelianceOSB4

SPDReadDisabledByCommandLine:
          mov     byte [SMBusHost],0
          jmp     ExitFromGetSPDInfo

GetICHSMBus:
          push    cx
          call    EnableICHAccess
          pop     cx
          mov     dx,8086h
          call    FaindPCIDevice
          jnc     short ICHReady
          jmp     ExitFromGetSPDInfo

SMBusHostFaundVIA686:
          mov     cx,5000h
          jmp     CheckSMBUSAdr

GetALISMBusAccess:
          mov     byte [AliSMBusHost],1
          mov     di,5Bh
          call    ReadCfgByte
          and     cl,0FBh
          call    WriteCfgByte
          mov     di,4
          call    ReadCfgByte
          or      cl,1
          call    WriteCfgByte
          mov     di,14h
          call    ReadCfgWord
          test    cl,1
          jnz     SMBusHostFaundNotIntel
          mov     di,4
          call    ReadCfgByte
          and     cl,0FEh
          call    WriteCfgByte
          mov     cx,0DF80h
          mov     di,14h
          call    WriteCfgWord
          mov     di,0E0h
          mov     cl,1
          call    WriteCfgByte
          mov     di,0E2h
          mov     cl,20h
          call    WriteCfgByte
          mov     di,4
          call    ReadCfgByte
          or      cl,1
          call    WriteCfgByte
          mov     di,14h
          jmp     SMBusHostFaundNotIntel

SMBus7113Faund:
          mov     di,0D2h
          push    di
          call    ReadCfgByte
          pop     di
          or      cl,1
          call    WriteCfgByte
          mov     di,90h
          jmp     short GetAndCorrectSMBUSAdr
ICHReady:
          mov     di,040h
          push    di
          call    ReadCfgByte
          pop     di
          or      cl,1
          call    WriteCfgByte
          mov     di,20h

SMBusHostFaundRelianceOSB4:
GetAndCorrectSMBUSAdr:
          call    ReadCfgWord
          and     cx,0FFFEh
          jmp     short CheckSMBUSAdr

GetAndCorrectSiSSMBA2:
          mov     byte [SISSMBusHost],2
          jmp     short ICHReady
GetAndCorrectSiSSMBA1:
          mov     byte [SISSMBusHost],1
          jmp     GetAndCorrectSMBUSAdr

SMBusHostFaundVIA596:
          mov     di,8
          call    ReadCfgByte
          cmp     cl,20h
          jae     short VIA596NotReady
          mov     di,80h
          jmp     short SMBusHostFaundNotIntel
VIA596NotReady:
          mov     di,0D2h
          push    di
          call    ReadCfgByte
          pop     di
          test    cl,1
          jnz     short VIA596ReadSMBA
          or      cl,1
          call    WriteCfgByte
VIA596ReadSMBA:
          mov     di,90h
          jmp     short SMBusHostFaundNotIntel

GetnForceMCPTSMBusAddr:
          mov     byte [nForceMCPTSMBusHost],1
          call    ReadCfgWord
          and     cx,0FFFEh
          jmp     short CheckSMBUSAdr

GetnForceSMBusAddr:
          mov     byte [AMD756SMBusHost],1
          call    ReadCfgWord
          and     cx,0FFFEh
          jmp     short CheckSMBUSAdr

AMD766SMbus:
AMD756SMbus:
AMD768SMbus:
          mov     byte [AMD756SMBusHost],1
          call    ReadCfgWord

SMBusHostFaundVIAVT8235:
SMBusHostFaundVIAVT8233:
SMBusHostFaundVIAVT8231:
SMBusHostFaundVIA686A:
SMBusHostFaundNotIntel:
          call    ReadCfgWord
CorrectIOAdr:
          and     cx,0FFF0h
CheckSMBUSAdr:
          FARLOOP jcxz, ExitFromGetSPDInfo
          mov     [BaseAdrSMBus],cx

          cmp     byte [MainBoardForSpd],7;A7A133 A7A266
          jnz     short NotA7AEnableAccess
          mov     cl,40h
          call    EnDisSPDAccessOnA7A
NotA7AEnableAccess:

          cmp     byte [MainBoardForSpd],8;P4B
          jnz     short Notp4BEnableAccess
          mov     cl,2h
          call    EnDisSPDAccessOnP4B
Notp4BEnableAccess:

          cmp     byte [MainBoardForSpd],4
          jnz     short NotCUV4XEnableAccess
          mov     dx,0E44Ch             ; Enable access to SPD for ASUS CUV4X
          in      eax,dx
          and     eax,0FFFFF6FFh
          or      eax,100h
          out     dx,eax
NotCUV4XEnableAccess:

          cmp     byte [MainBoardForSpd],3
          jnz     short NotP2IIX4EnableAccess
          mov     dx,0E437h             ; Enable access to SPD for ASUS P3B/CUBX
          in      al,dx
          and     al,0E7h
          or      al,8h
          out     dx,al
NotP2IIX4EnableAccess:

          cmp     byte [MainBoardForSpd],2
          jnz     short NotASUSK7VForSPD
          mov     dx,0E44Dh             ; Enable access to SPD for ASUS K7V/A7V/A7M/A7P
          in      al,dx
          and     al,0F6h
          or      al,1h
          out     dx,al
NotASUSK7VForSPD:

          cmp     byte [MainBoardForSpd],1
          jnz     short NotASUSP3V4XForSPD
          mov     dx,0E44Ch             ; Enable access to SPD for ASUS P3V4X
          in      eax,dx
          and     eax,0E7FFFFFFh
          or      eax,8000000h
          out     dx,eax
NotASUSP3V4XForSPD:

          cmp     byte [MainBoardForSpd],5
          jnz     short NotASUSCUSL2ForSPD;Enable access to SPD for ASUS CUSL2
          mov     cl,10h
          call    EnDisSPDAccessOnCUSL2
NotASUSCUSL2ForSPD:

          cmp     byte [MainBoardForSpd],6
          jnz     short NotASUSCURForSPD;Enable access to SPD for ASUS CUR
          mov     cl,30h
          call    EnDisSPDAccessOnCUR
NotASUSCURForSPD:

          call    GetSPDData

          clc
          ret
ExitFromGetSPDInfo:
          stc
          ret
; ENDP GetSPDInfo

EnableICHAccess:
          mov     di,0F2h
          push    di
          call    ReadCfgByte
          and     cl,0F7h
          pop     di
          call    WriteCfgByte
          ret
; ENDP EnableICHAccess

GetSPDData:
          mov     byte [SPDSocket],50h
          mov     byte [NumberDIMMModules],4

          push    word [SPDDataSeg]
          pop     es
          sub     di,di
GetingNextBankInfo:
          mov     byte [NumByteSPD],0
          mov     cx,080h
GetingNextByteSPD:
          cmp     cx,80h-2
          jnz     short Not2FirstBytesSPDRead
          cmp     word [es:di-2],0FFFFh
          jz      short ErrorFirstBytesSPDRead
          cmp     word [es:di-2],0h
          jnz     short Not2FirstBytesSPDRead
          mov     word [es:di-2],0FFFFh
ErrorFirstBytesSPDRead:
          add     di,80h-2
          dec     byte [NumberDIMMModules]
          jmp     short MemModulesNotFaund
Not2FirstBytesSPDRead:
          push    cx
          cmp     byte [SISSMBusHost],1
          jz      short GoToSISProc
          cmp     byte [SISSMBusHost],2
          jz      short GoToSISProc2
          cmp     byte [AliSMBusHost],1
          jz      short GoToALIProc
          cmp     byte [AMD756SMBusHost],1
          jz      short GoToAMD756Proc
          cmp     byte [nForceMCPTSMBusHost],1
          jz      short GoTonForceMCPTProc

          call    GetIntelSPDByte
          jmp     short GoStosbSPDbyte
GoToSISProc:
          call    GetSiSSPDByte
          jmp     short GoStosbSPDbyte
GoToSISProc2:
          call    GetSiSSPDByte2
          jmp     short GoStosbSPDbyte

GoToAMD756Proc:
          call    GetAMD756SPDByte
          jmp     short GoStosbSPDbyte
GoTonForceMCPTProc:
          call    GetnForceMCPTByte
          jmp     short GoStosbSPDbyte

GoToALIProc:
          call    GetALISPDByte
GoStosbSPDbyte:
          cld
          stosb
          inc     byte [NumByteSPD]
          pop     cx
          loop    GetingNextByteSPD
MemModulesNotFaund:
          inc     byte [SPDSocket]
          cmp     byte [SPDSocket],54h  ;Scaning 4 -Banks
          jnz     short GetingNextBankInfo

                                        ;     mov    si, offset RIMMSPDDump

                                        ;     mov    si, offset DDRSPDDump
                                        ;     sub    di,di
                                        ;     mov    cx,128
                                        ;     rep movsb
                                        ;     mov    si, offset DDRSPDDump
                                        ;     mov    cx,128
                                        ;     rep movsb
                                        ;     mov    si, offset DDRSPDDump
                                        ;     mov    cx,128
                                        ;     rep movsb
                                        ;     mov    [NumberDIMMModules],3
          ret
; ENDP GetSPDData

GetSPDMemType:
          push    es
          mov     ax,0FFFFh
          push    word [SPDDataSeg]
          pop     es
          sub     di,di
          mov     cx,1024
          cld
          rep stosw
          pop     es
          call    GetSPDInfo
          jc      short DIMMNotFoundExit
          call    CheckMemModulesInfo
          sub     di,di
          mov     cx,8
NextFaindFullMemBank:
          cmp     word [es:di],0FFFFh
          jz      short FullMemBankOkNotFound
          call    GetMemTypeFromSPD
          and     ebx,0FFF3FC00h        ;Save only mem type
          or      [SPDAllMemType],ebx
FullMemBankOkNotFound:
          add     di,80h
          loop    NextFaindFullMemBank
DIMMNotFoundExit:
          push    ds
          pop     es
          ret
; ENDP GetSPDMemType

CheckMemModulesInfo:
          push    di
          sub     di,di
          mov     cx,8

NextMemModulesCheck:
          cmp     byte [es:di],80h
          jz      short FaundDIMMMemModules
          add     di,80h
          loop    NextMemModulesCheck

          sub     di,di
          mov     cx,8
NextRIMMMemRowCheck:
          cmp     word [es:di],0FFFFh
          jz      short NotPresentRIMMMemModules
          cmp     byte [es:di],01h
          jz      short FaundRIMM
          cmp     byte [es:di],02h
          jz      short FaundRIMM
          cmp     byte [es:di],03h
          jnz     short MemRIMMRowCheckError
FaundRIMM:

          cmp     byte [es:di+51],90h
          jz      short FoundRIMMCheckPass
          cmp     byte [es:di+51],2Ch
          jz      short FoundRIMMCheckPass

          call    GetSPDCheckSum
          jc      short MemRIMMRowCheckError
FoundRIMMCheckPass:
          inc     byte [NumberRIMMModules]
          jmp     short MemRIMMRowCheckOK

MemRIMMRowCheckError:
          mov     word [es:di],0FFFFh
          mov     al,[NumberDIMMModules]
          or      al,al
          jz      short NotPresentRIMMMemModules
          dec     byte [NumberDIMMModules]
NotPresentRIMMMemModules:
MemRIMMRowCheckOK:
          add     di,80h
          loop    NextRIMMMemRowCheck

          jmp     short ExitFromCheckMemModules

FaundDIMMMemModules:
          sub     di,di
          mov     cx,8
NextDIMMMemRowCheck:

          cmp     word [es:di],0FFFFh
          jz      short NotPresentMemModules
          call    GetSPDCheckSum
          jnc     short MemRowCheckOK
          call    CalkMemModuleSize
          cmp     ax,8                  ; Memory module size > 8MB
          jb      short MemRowCheckError
          cmp     ax,2048               ; Memory module size < 2GB
          ja      short MemRowCheckError
          mov     al,[es:di+2]          ;Memory Type

          cmp     al,1                  ;FPM
          jz      short MemRowCheckOK
          cmp     al,2                  ;EDO
          jz      short MemRowCheckOK
          cmp     al,4                  ;SDRAM
          jz      short MemRowCheckOK
          cmp     al,6                  ;DDR SGRAM
          jz      short MemRowCheckOK
          cmp     al,7                  ;DDR SDRAM
          jz      short MemRowCheckOK

MemRowCheckError:
          mov     word [es:di],0FFFFh
          mov     al,[NumberDIMMModules]
          or      al,al
          jz      short NotPresentMemModules
          dec     byte [NumberDIMMModules]
          jmp     short NextMemModuleCheck
NotPresentMemModules:
MemRowCheckOK:
          cmp     byte [es:di+2],6      ;Memory Type
          jnz     short NotDDRSGRAM
          inc     byte [NumberDDRModules]
NotDDRSGRAM:
          cmp     byte [es:di+2],7      ;Memory Type
          jnz     short NotDDRSDRAM
          inc     byte [NumberDDRModules]
NotDDRSDRAM:
NextMemModuleCheck:
          add     di,80h
          loop    NextDIMMMemRowCheck
ExitFromCheckMemModules:
          pop     di
          ret
; ENDP CheckMemModulesInfo

GetMemTypeFromSPD:
          xor     ebx,ebx
          mov     [SPDMemInfo],ebx

          cmp     byte [NumberRIMMModules],0
          jz      short NotRIMMmemoryModules
          mov     al,[es:di+2]          ;Memory Type
          cmp     al,1
          jnz     short NotDRDRAM
          or      ebx,800h
NotDRDRAM:
          mov     al,[es:di+3]          ;Module Type
          cmp     al,1
          jnz     short NotRIMM
          or      ebx,100000b
NotRIMM:
          cmp     al,2
          jnz     short NotSORIMM
          or      ebx,1000000b
NotSORIMM:
          cmp     al,3
          jnz     short NotEmbedded
          or      ebx,10000000b
NotEmbedded:
          mov     al,[es:di+100]        ;Module Data Width
          cmp     al,12h
          jnz     short Not18bits
          or      ebx,80000h            ;ECC
Not18bits:
          mov     al,[es:di+51]         ;Fras
          cmp     al,90h
          jnz     short Not800Mhz
          or      ebx,40000000h
Not800Mhz:
          cmp     al,64h
          jnz     short Not700Mhz
          or      ebx,20000000h
Not700Mhz:
          cmp     al,2Ch
          jnz     short Not600Mhz
          or      ebx,10000000h
Not600Mhz:
          jmp     SaveMemModulesType

NotRIMMmemoryModules:
          cmp     word [es:di],0880h
          jnz     short NotDIMMmemoryModules
          or      ebx,10h               ; DIMM
NotDIMMmemoryModules:
          mov     al,[es:di+2]          ;Memory Type
          cmp     al,2
          jnz     short NotEDODIMM
          or      ebx,200h              ;EDO
          jmp     short GoToGetSPDMemIspec
NotEDODIMM:
          cmp     al,4
          jnz     short NotSDRAMDIMM
          or      ebx,400h              ;SDRAM
          jmp     short GoToGetSPDMemIspec
NotSDRAMDIMM:

          cmp     al,3
          jnz     short NotPN           ;Pipelined Nibble
          or      ebx,1000h
          jmp     short GoToGetSPDMemIspec
NotPN:
          cmp     al,5
          jnz     short NotROM          ;ROM
          or      ebx,2000h
          jmp     short GoToGetSPDMemIspec
NotROM:
          cmp     al,6
          jnz     short NotSGDDR        ;DDR SGRAM
          or      ebx,4000h
          jmp     short GoToGetSPDMemIspec
NotSGDDR:
          cmp     al,7                  ;DDR SDRAM
          jnz     short NotSDDDR
          or      ebx,8000h
          jmp     short GoToGetSPDMemIspec
NotSDDDR:
          cmp     al,8                  ;VCSDRAM
          jnz     short NotVCSDRAM
          or      ebx,10000h
          jmp     short GoToGetSPDMemIspec
NotVCSDRAM:
          or      ebx,100h              ;Unknown
GoToGetSPDMemIspec:
          cmp     byte [NumberDDRModules],0
          jz      short NotDDRMemoryModules
          cmp     byte [es:di+9],50h    ;5.0ns
          ja      short NotPC400DDR
          or      ebx,800000h
          jmp     short SkipDetectionIspec
NotPC400DDR:
          cmp     byte [es:di+9],60h    ;6.0ns
          ja      short NotPC333DDR
          or      ebx,400000h
          jmp     short SkipDetectionIspec
NotPC333DDR:
          cmp     byte [es:di+9],75h    ;8.0ns
          ja      short NotPC266DDR
          or      ebx,200000h
          jmp     short SkipDetectionIspec
NotPC266DDR:
          or      ebx,100000h
          jmp     short SkipDetectionIspec

NotDDRMemoryModules:

          mov     al,[es:di+9]
          cmp     al,75h
          ja      short GoToGetISpec
          mov     al,[es:di+10]
          cmp     al,54h
          ja      short GoToGetISpec
          or      ebx,4000000h          ;PC133
          jmp     short SkipDetectionIspec

GoToGetISpec:
          mov     al,[es:di+126]        ;Memory I-spec
          cmp     al,66h
          jnz     short NotPC66DIMM
          or      ebx,1000000h          ;PC66
NotPC66DIMM:
          cmp     al,64h
          jnz     short NotPC100DIMM
          or      ebx,2000000h          ;PC100
NotPC100DIMM:
          cmp     al,85h
          jnz     short NotPC133DIMM
          or      ebx,4000000h          ;PC133
NotPC133DIMM:
SkipDetectionIspec:

          mov     al,[es:di+11]         ;Module Configuration Type
          cmp     al,1
          jnz     short NotECDIMM
          or      ebx,40000h            ;EC (Parity)
NotECDIMM:
          cmp     al,2
          jnz     short NotECCDIMM
          or      ebx,80000h            ;ECC
NotECCDIMM:

SaveMemModulesType:
          mov     [SPDMemInfo],ebx
          ret
; ENDP GetMemTypeFromSPD

CalkMemModuleSize:
          push    cx
          push    ebx

          cmp     byte [NumberRIMMModules],0
          jz      short NoRIMMMemModules
          sub     ah,ah
          mov     al,[es:di+99]
          shl     ax,4
          jmp     short SaveRIMMMemModulesSize

NoRIMMMemModules:
          mov     cl,[es:di+3]
          add     cl,[es:di+4]
          mov     eax,1
          shl     eax,cl
          movzx   ebx,byte [es:di+5]
          mul     ebx
          movzx   ebx,byte [es:di+17]
          mul     ebx
          shr     eax,17

SaveRIMMMemModulesSize:
          mov     [MemModuleSize],ax
          pop     ebx
          pop     cx
          ret
; ENDP CalkMemModuleSize

GetSPDCheckSum:
          push    ax
          push    cx
          push    di
          mov     cx,63
          sub     al,al
NextSPDByteForCheckSum:
          add     al,[es:di]
          inc     di
          loop    NextSPDByteForCheckSum
          sub     al,[es:di]
          pop     di
          pop     cx
          pop     ax
          jnz     short SPDCheckSumErr
          mov     byte [SPDCheckSum],0
          clc
          ret
SPDCheckSumErr:
          mov     byte [SPDCheckSum],1
          stc
          ret
; ENDP GetSPDCheckSum

GetISAPnPInfoFromPnPBIOS:
          push    es
          mov     ax,[BiosSelector]
          push    ax
          mov     ax,[EndProgram]
          push    ax
          push    0
          push    40h                   ;GET_ISA_CONFIG_STRUC
          call    far [PnPCall]
          add     sp,8
          or      ax,ax
          jnz     short GetISAConfigStrucNotSupport
          mov     ax,[EndProgram]       ; Сегмент конца программы в памяти
          mov     es,ax
          sub     di,di
          cmp     byte [es:di],1
          jnz     short GetISAConfigStrucNotSupport
          mov     al,[es:di+1]
          cmp     al,0FFh
          jnz     short Not0FFhCSN
          inc     al
Not0FFhCSN:
          cmp     al,16
          ja      short GetISAConfigStrucNotSupport
          mov     [CSNFromISAConfigStruc],al
          mov     ax,[es:di+2]
          shr     ax,2
          mov     [pnprdr],al
          mov     byte [ISAConfigStrucSupport],1
GetISAConfigStrucNotSupport:
          pop     es
          ret
; ENDP GetISAPnPInfoFromPnPBIOS

GetMemMap:
          push    ecx
          push    es
          mov     ax,[EndProgram]
          mov     es,ax
          mov     eax,0E820h
          mov     edx,0x534d4150
          mov     ecx,20
          sub     di,di
          int     15h
          jc      short NotSupportMemMap
          cmp     eax,0x534d4150
          jnz     short NotSupportMemMap
          cmp     ecx,20
          jnz     short NotSupportMemMap
          mov     di,4
          sub     eax,eax
          cmp     [es:di],eax
          jnz     short NotSupportMemMap
          cmp     [es:di+8h],eax
          jnz     short NotSupportMemMap
          clc
          mov     eax,[es:di-4]
          mov     [AdrFromMemMap],eax
          mov     eax,[es:di+4]
          mov     [SizeFromMemMap],eax
          mov     edx,[es:di+0Ch]
          mov     [TypeFromMemMap],edx
          jmp     short OkMemMap
NotSupportMemMap:
          stc
          mov     byte [ErrorInMemMap],1
OkMemMap:
          pop     es
          pop     ecx
          ret
; ENDP GetMemMap

PrintMemMap:
          call    ClearDownScreen
          cmp     byte [ErrorInMemMap],1
          jz      NotSupportMemMapDetectForPrn
          mov     bx,8*36-1+4
          mov     dx,8*5-8
          mov     al,8
          mul     byte [NumMemMapBlocks]
          add     dx,ax
          mov     ax,8
          mov     cx,6*34
          mov     bp,3+8
          call    ColorFrame
          mov     si,MesNewMemMap
          call    ColorStr6x8
          sub     ebx,ebx
GetNextMemMapForPrn:
          call    GetMemMap
          jc      short NotSupportMemMapDetectForPrn
          push    ebx
          mov     eax,[AdrFromMemMap]
          mov     di,NumAdrMemMap+4
          mov     cx,4
          call    BinToAscHex
          shr     eax,16
          mov     di,NumAdrMemMap
          call    BinToAscHex
          call    NZInMes
          mov     eax,[SizeFromMemMap]
          shr     eax,10
          mov     di,NumSizeMemMap
          mov     cx,7
          call    BinToAscDecH
          call    NZInMes

          mov     si,MesMemMap
          call    ColorStr6x8
          mov     eax,[TypeFromMemMap]
          mov     si,MesAvailableToOS
          cmp     al,1
          jz      short PrnMemType
          mov     si,MesReserved
          cmp     al,2
          jz      short PrnMemType
          mov     si,MesACPIReclaim
          cmp     al,3
          jz      short PrnMemType
          mov     si,MesACPINVS
          cmp     al,4
          jnz     short NotPrnMemType
PrnMemType:
          call    ColorStr6x8
NotPrnMemType:
          pop     ebx
          or      ebx,ebx
          jnz     short GetNextMemMapForPrn
          jmp     short GoDetectSPDInfo
NotSupportMemMapDetectForPrn:
          call    ClearDownScreen
GoDetectSPDInfo:

          cmp     byte [NumberDIMMModules],0
          jnz     short DIMMmodulesPresent
          mov     byte [CacheBenchLabel],1
          jmp     short GoToDetectInfoMem
DIMMmodulesPresent:
          cmp     byte [ErrConfig],1
          jnz     short GoToDetectInfoMem
          mov     byte [CacheBenchLabel],0

GoToDetectInfoMem:

          cmp     byte [CacheBenchLabel],0
          jz      CanNotDetectMemAndCachebench

          cmp     byte [ErrConfig],1
          jz      ExitMemBenchNotPresent
          mov     byte [CacheBenchLabel],0

          mov     al,[AllCache]
          sub     ah,ah
          mov     bx,291
          mov     cx,8
          mul     cx
          mov     dx,24+16
          add     dx,ax
          mov     ax,218
          mov     cx,6*64+6*4
          mov     bp,3+8
          call    ColorFrame

          mov     si,MesCacheMemBench
          call    ColorStr6x8

          mov     si,ResultsNew
          mov     di,ResCacheSpeedRepl

          call    TableMemBench

          mov     si,MesMemBench
          call    ColorStr6x8
          call    MemBench
          mov     si,NumCacheMemBench
          call    ColorStr6x8

          cmp     byte [FeatureFlagMMX],1
          jnz     short NotMMXCPUForCacheTable

          mov     byte [CacheBenchLabel],0

          mov     al,[AllCache]
          sub     ah,ah
          mov     bx,387
          mov     cx,8
          mul     cx
          mov     dx,40
          add     dx,ax
          mov     ax,218
          mov     cx,408
          mov     bp,3+8
          call    ColorFrame

          mov     si,MesMMXCacheMemBench
          call    ColorStr6x8

          mov     si,ResultsNew
          mov     di,ResCacheSpeedMovsq
          call    TableMemBench

          mov     si,MesMemBench
          call    ColorStr6x8
          call    MemBench
          mov     si,NumCacheMemBench
          call    ColorStr6x8

NotMMXCPUForCacheTable:
          jmp     ExitMemBenchNotPresent

CanNotDetectMemAndCachebench:

          mov     al,[NumberDIMMModules]
          or      al,al
          jz      NotSPDDIMMmodulesPresent
          mov     byte [CacheBenchLabel],1

          mov     ax,[SPDDataSeg]
          mov     es,ax
          mov     al,[NumberDIMMModules]
          sub     ah,ah
          mov     bx,291
          mov     dx,24
          mul     dl
          add     dx,ax
          mov     ax,218
          mov     cx,6*69
          mov     bp,3+8
          call    ColorFrame
          mov     si,MesMemInfo
          call    ColorStr6x8

          sub     di,di
          mov     cx,8
          mov     byte [NumMemSocket],0x30

NextMemSocket:
          push    cx
          push    di
          push    es
          cmp     word [es:di],0FFFFh
          jz      NotFaundFullMemSocket
          call    GetSPDCheckSum
          call    GetMemTypeFromSPD
          call    CalkMemModuleSize

          cmp     byte [NumberRIMMModules],0
          jz      short GoToGetDIMMMemModulesParam
          call    GetRDRAMInfo
          mov     eax,[es:di+64]        ;JEDEC ID
          mov     [JEDECID],eax
          mov     eax,[es:di+64+4]      ;JEDEC ID
          mov     [JEDECID2],eax
          mov     al,[es:di+10]
          mov     [MinPrToRASTime],al
          mov     al,[es:di+35]
          and     ax,11110000b
          shl     ax,4
          mov     al,[es:di+36]
          mov     [RDRAMFmin],ax
          mov     al,[es:di+35]
          and     ax,1111b
          shl     ax,8
          mov     al,[es:di+37]
          mov     [RDRAMFmax],ax

                                        ;Определение параметров RIMM модуля
          jmp     short GetNumManufPartNum
GoToGetDIMMMemModulesParam:

          call    GetSDRAMInfo

GetNumManufPartNum:
          add     di,73
          mov     si,NumManufPartNum
          push    es
          push    ds
          pop     es
          pop     ds
          xchg    si,di
          cld
          mov     cx,17
          rep movsb
          push    es
          pop     ds

          mov     si,MesMemSocket
          call    ColorStr6x8
          mov     bx,NumAdrSPDMemBuf
          mov     cx,32
          mov     eax,[SPDMemInfo]
          and     eax,0FFFFFFEFh
NextBitMemTypeForMemInfo:
          shr     eax,1
          jnc     short MemTypeBitNotSetForMemInfo
          mov     si,[bx]
          call    ColorStr6x8
MemTypeBitNotSetForMemInfo:
          add     bx,2
          loop    NextBitMemTypeForMemInfo

          cmp     byte [NumberRIMMModules],0
          jz      short GoToGetSDRAMCycleTime
                                        ;Оределени скорости работы RIMM модуля

          jmp     short SkippDetectSDRAMCycleTime

GoToGetSDRAMCycleTime:
          call    GetSDRAMCycleTime
SkippDetectSDRAMCycleTime:

          mov     ax,[MemModuleSize]
          mov     di,NumMemModSize
          mov     cx,5
          call    BinToAscDec
          mov     si,MesMemModSize
          call    ColorStr6x8
          mov     si,NumMemModSize
          call    NonZeroPrn
          call    ColorStr6x8
          cmp     byte [SPDCheckSum],1
          jnz     short SPDCheckSumOkGoToDetectManufInfo
          mov     si,MesSPDCheckSumErr
          call    ColorStr6x8
          jmp     SPDCheckSumErrSkipManufInfo

SPDCheckSumOkGoToDetectManufInfo:

          call    GetManufacturerName
          jc      short ManufacturerNameNotDetect
          call    ColorStr6x8
          jmp     short GoPrnManufPartNum
ManufacturerNameNotDetect:
          cmp     cl,1
          jz      short UnknownMemManuf
          call    ColorStr6x8
          jmp     short GoPrnManufPartNum
UnknownMemManuf:
          call    ColorStr6x8
          sub     ah,ah
          mov     al,bl
          mov     cx,2
          mov     di,NumJEDECID
          call    BinToAscHex
          mov     si,NumJEDECID
          call    ColorStr6x8
GoPrnManufPartNum:
          call    CheckManufPartNum
          jnz     short ManufPartNumPresent
          mov     byte [si-17],196
ManufPartNumPresent:

          mov     si,MesManufPartNum
          call    ColorStr6x8

SPDCheckSumErrSkipManufInfo:

          cmp     byte [NumberDDRModules],0
          jnz     GetDDRFutures
          cmp     byte [NumberRIMMModules],0
          jz      short GetSDRAMCASlat

                                        ;Оределени дополнительных параметров RIMM модуля
          sub     ah,ah
          mov     al,[MinPrToRASTime]
          mov     cx,2
          mov     di,NumMinPrToRASTime
          call    BinToAscDec
          call    NZInMes
          mov     si,MesMinPrToRASTime
          call    ColorStr6x8
          mov     ax,[RDRAMFmin]
          mov     cx,4
          mov     di,NumFMin
          call    BinToAscDec
          call    NZInMes
          mov     ax,[RDRAMFmax]
          mov     di,NumFMax
          call    BinToAscDec
          call    NZInMes
          mov     si,MesFMinMax
          call    ColorStr6x8
          jmp     SkippSDRAMCASlat

GetSDRAMCASlat:
          mov     si,MesSupCASlat
          call    ColorStr6x8
          mov     ax,1
          mov     bl,[SupCASlat]
NextBitCASlat:
          shr     bl,1
          jnc     short ThisCASlatNotPresent
          push    ax
          mov     di,NumSupCASlat
          mov     cx,1
          call    BinToAscDec
          mov     si,NumSupCASlat
          call    PrnMesCASLat
          pop     ax
ThisCASlatNotPresent:
          inc     ax
          cmp     al,8
          jnz     short NextBitCASlat

          mov     al,[TRAS]
          mov     di,NumTRAS
          call    BinToAscDec
          call    NZInMes
          mov     si,MesTRAS
          mov     byte [si+1],52
          call    ColorStr6x8
          mov     si,MesNSonly
          call    ColorStr6x8

          mov     si,MesSDRAMLabel
          call    ColorStr6x8

          mov     di,MesPCxxx+2
          call    GetMHzFromCycleTime
          call    CorrectSPDSpeedToStd
          mov     cx,3
          call    BinToAscDec
          mov     si,MesPCxxx

          call    ColorStr6x8
          mov     si,MesUnbuffered+1
          mov     ebx,[SPDMemInfo]
          test    ebx,04000000h         ;PC133
          jz      short SkippDetectionBufferedSDRAM
          test    byte [SDRAMModAttrib],01b
          jnz     short SkippDetectionBufferedSDRAM

          dec     si
SkippDetectionBufferedSDRAM:

          call    ColorStr6x8

          call    GetCASForLabel
          call    ColorStr6x8

          mov     al,[SDRAMAccess]
          sub     ah,ah
          or      al,al
          jz      short SDRAMAcesseNotPresentForLabel
          push    ax
          shr     al,4
          mov     cx,1
          mov     di,NumTacAndSPDRev
          call    BinToAscDec
          pop     ax
          and     al,01111b
          mov     cx,1
          mov     di,NumTacAndSPDRev+1
          call    BinToAscDec
          mov     al,[SPDRevision]
          test    al,11110000b
          jz      short NotIntelSPDRevSpec
          shr     al,4
NotIntelSPDRevSpec:
          mov     di,NumTacAndSPDRev+2
          call    BinToAscDec
SDRAMAcesseNotPresentForLabel:
          mov     si,NumTacAndSPDRev
          call    ColorStr6x8

          jmp     SkippDDRmem

GetDDRFutures:
          mov     si,MesSupCASlat
          call    ColorStr6x8
          mov     bl,[SupCASlat]
          shr     bl,1
          jnc     short CASlat1NotSup
          mov     si,MesCASLat1
          call    PrnMesCASLat
CASlat1NotSup:
          shr     bl,1
          jnc     short CASlat15NotSup
          mov     si,MesCASLat15
          call    PrnMesCASLat
CASlat15NotSup:
          shr     bl,1
          jnc     short CASlat2NotSup
          mov     si,MesCASLat2
          call    PrnMesCASLat
CASlat2NotSup:
          shr     bl,1
          jnc     short CASlat25NotSup
          mov     si,MesCASLat25
          call    PrnMesCASLat
CASlat25NotSup:
          shr     bl,1
          jnc     short CASlat3NotSup
          mov     si,MesCASLat3
          call    PrnMesCASLat
CASlat3NotSup:
          shr     bl,1
          jnc     short CASlat35NotSup
          mov     si,MesCASLat35
          call    PrnMesCASLat
CASlat35NotSup:

          mov     si,MesSDRAMLabel
          call    ColorStr6x8

          call    GetDDRLabel

          mov     si,MesPCxxxx
          call    ColorStr6x8
          mov     si,MesUnbuffered
          call    ColorStr6x8
          mov     si,MesXxxxx
          call    ColorStr6x8

SkippDDRmem:

          mov     si,MesSpace
          call    ColorStr6x8

          mov     ax,[ModDataWidth]     ;b6-7
          mul     byte [NumPhysicBanks]
          sub     bh,bh
          mov     bl,[SDRAMDeviceWidth] ;b13
          sub     dx,dx
          div     bx

          mov     di,NumRepNumberChips
          mov     cx,3
          call    BinToAscDec
          mov     si,NumRepNumberChips
          call    NonZeroPrn
          call    ColorStr6x8

          mov     cl,[NumRowAddrBits]
          add     cl,[NumColumnAddrBits]
          mov     eax,1
          shl     eax,cl
          movzx   ebx,byte [NumLogicBanks];b17
          mul     ebx
          shr     eax,20

          mov     di,NumRepSDRAMBanks
          mov     cx,3
          call    BinToAscDec
          mov     si,NumRepSDRAMBanks
          call    NonZeroPrn
          call    ColorStr6x8
          sub     ah,ah
          mov     al,[SDRAMDeviceWidth]
          mov     di,NumRepSDRAMWidth
          call    BinToAscDec
          mov     si,NumRepSDRAMWidth
          call    NonZeroPrn
          call    ColorStr6x8
          mov     cl,[NumRowAddrBits]
          add     cl,[NumColumnAddrBits]
          mov     eax,1
          shl     eax,cl
          movzx   ebx,byte [NumLogicBanks];b17
          mul     ebx
          shr     eax,20
          sub     bh,bh
          mov     bl,[SDRAMDeviceWidth] ;b13
          mul     bx
          mov     di,NumRepChipMbit
          mov     cx,4
          call    BinToAscDec
          mov     si,NumRepChipMbit
          call    NonZeroPrn
          call    ColorStr6x8

SkippSDRAMCASlat:
NotFaundFullMemSocket:
          pop     es
          pop     di
          pop     cx
          inc     byte [NumMemSocket]
          add     di,80h
          FARLOOP loop, NextMemSocket
          push    ds
          pop     es
NotSPDDIMMmodulesPresent:
ExitMemBenchNotPresent:
          ret
; ENDP PrintMemMap

PrnMesCASLat:
          call    ColorStr6x8
          or      bl,bl
          jz      short NotPrnZpt
          mov     si,PrnZpt
          call    ColorStr6x8
NotPrnZpt:
          ret
; ENDP PrnMesCASLat

GetManufacturerName:
          mov     ebx,[JEDECID]
          mov     di,MemManufacturerList
          mov     cx,4
NextMemVendorIDBlock14:
          mov     si,MesMinus
          or      bl,bl
          jz      short GoPrnMesMinus
          cmp     bl,0FFh
          jz      short GoPrnMesMinus
          mov     si,[di]
          cmp     bl,7Fh
          jnz     short GoToFaindMemManuf
          add     di,2
          shr     ebx,8
          loop    NextMemVendorIDBlock14

          mov     ebx,[JEDECID2]
          mov     cl,4
NextMemVendorIDBlock58:
          mov     si,MesMinus
          or      bl,bl
          jz      short GoPrnMesMinus
          cmp     bl,0FFh
          jz      short GoPrnMesMinus
          mov     si,[di]
          cmp     bl,7Fh
          jnz     short GoToFaindMemManuf
          add     di,2
          shr     ebx,8
          loop    NextMemVendorIDBlock58

GoToFaindMemManuf:
          cld
NextManufForCheck:
          lodsb
          cmp     al,bl
          jz      short FaundMemManuf
          cmp     al,0FFh
          jz      short FaundEndMemManuf
NonEndStrInMemManuf:
          lodsb
          or      al,al
          jnz     short NonEndStrInMemManuf
          jmp     short NextManufForCheck

FaundMemManuf:
          clc
          ret
FaundEndMemManuf:
          mov     cl,1
          stc
          ret
GoPrnMesMinus:
          sub     cl,cl
          stc
          ret
; ENDP GetManufacturerName

CheckManufPartNum:
          mov     si,NumManufPartNum
          mov     cx,17
          mov     bl,cl
NextCheckManufPartNum:
          lodsb
          cmp     al,32
          jbe     short DetectUprSimvolInManufPartNum
          cmp     al,128
          jb      short SimvolInManufPartNumOk
DetectUprSimvolInManufPartNum:
          mov     byte [si-1],32
          dec     bl
SimvolInManufPartNumOk:
          loop    NextCheckManufPartNum
          or      bl,bl
          ret
; ENDP CheckManufPartNum

GetRDRAMInfo:
          mov     al,[es:di+10]
          mov     [MinPrToRASTime],al
          mov     al,[es:di+35]
          and     ax,11110000b
          shl     ax,4
          mov     al,[es:di+36]
          mov     [RDRAMFmin],ax
          mov     al,[es:di+35]
          and     ax,1111b
          shl     ax,8
          mov     al,[es:di+37]
          mov     [RDRAMFmax],ax
          mov     eax,[es:di+95]        ;Serial Number
          mov     [ModuleSN],eax
          mov     eax,[es:di+64]        ;JEDEC ID
          mov     [JEDECID],eax
          mov     eax,[es:di+64+4]      ;JEDEC ID
          mov     [JEDECID2],eax
          ret
; ENDP GetRDRAMInfo

GetSDRAMInfo:
          mov     al,[es:di+9]
          mov     [SDRAMCycleTime],al   ;SDRAM Cycle time (Tcyc)
          mov     al,[es:di+18]         ;CAS# Latencies Supported
          mov     [SupCASlat],al
          mov     al,[es:di+10]         ;SDRAM Access time (Tac)
          mov     [SDRAMAccess],al
          mov     al,[es:di+27]         ;Min Row Precharge Time (Trp)
          mov     [MinRowPRecTime],al
          mov     al,[es:di+29]         ;Minimum RAS to CAS del (Trcd)
          mov     [TRCD],al
          mov     al,[es:di+30]         ;Minimum RAS Pulse Width (Tras)
          mov     [TRAS],al
          mov     al,[es:di+62]         ;SPDRevision
          mov     [SPDRevision],al
          mov     al,[es:di+21]         ;SDRAM Module Attributes
          mov     [SDRAMModAttrib],al
          mov     al,[es:di+23]         ; 2nd Tcyc
          mov     [SDRAMCycleTime2nd],al
          mov     al,[es:di+25]         ; 3nd Tcyc
          mov     [SDRAMCycleTime3nd],al
          mov     eax,[es:di+95]        ;Serial Number
          mov     [ModuleSN],eax
          mov     eax,[es:di+64]        ;JEDEC ID
          mov     [JEDECID],eax
          mov     eax,[es:di+64+4]      ;JEDEC ID2
          mov     [JEDECID2],eax
          mov     al,[es:di+3]          ; Number of Row Address Bits
          mov     [NumRowAddrBits],al
          mov     al,[es:di+4]          ; Number of Column Address Bits
          mov     [NumColumnAddrBits],al
          mov     al,[es:di+5]          ; Number of Physical Banks
          mov     [NumPhysicBanks],al
          mov     ax,[es:di+6]          ; Module Data Width
          mov     [ModDataWidth],ax
          mov     al,[es:di+13]         ; SDRAM Device Width
          mov     [SDRAMDeviceWidth],al
          mov     al,[es:di+17]         ; Number of Logical Banks
          mov     [NumLogicBanks],al
          ret
; ENDP GetSDRAMInfo

TableMemBench:
          mov     byte [AllCache],0
          sub     cl,cl
NextByteCacheSpeedBenchPrn:
          lodsb
          or      al,al
          jz      short NextCacheForSpeedBench
          inc     byte [AllCache]
          cmp     byte [AllCache],4
          jz      short CacheForSpeedBenchNotFound
          push    si
          push    di
          push    cx
          mov     al,[AllCache]
          add     al,48
          mov     [NumberCacheBench],al
          mov     si,MesCacheLevel
          call    ColorStr6x8

          call    MemBench

          mov     si,NumCacheMemBench
          call    ColorStr6x8

          pop     cx
          pop     di
          pop     si
NextCacheForSpeedBench:
          add     di,4
          inc     cl
          mov     al,[cs:MemSizePriznak]
          add     al,10
          cmp     cl,al
          jnz     NextByteCacheSpeedBenchPrn
CacheForSpeedBenchNotFound:
          ret
; ENDP TableMemBench

GetSDRAMCycleTime:
          sub     ah,ah
          mov     al,[SDRAMCycleTime]
          or      al,al
          jz      short SDRAMCycleTimeNotPresent
          push    ax
          shr     al,4
          mov     cx,2
          mov     di,NumSDRAMCTHigh
          call    BinToAscDec
          call    NZInMes
          pop     ax
          and     al,01111b
          mov     cx,1
          mov     di,NumSDRAMCTLow
          call    BinToAscDec
          mov     si,MesSDRAMCT
          call    ColorStr6x8
          mov     si,NumSDRAMCTHigh
          call    NonZeroPrn
          call    ColorStr6x8
SDRAMCycleTimeNotPresent:
          ret
; ENDP GetSDRAMCycleTime

MemBench:
          mov     si,di
          mov     eax,[si]
          call    CalcResMem
          mov     di,NumReplMemBench
          call    BinToAscDec2
          mov     eax,[si+13*4]
          call    CalcResMem
          mov     di,NumReadMemBench
          call    BinToAscDec2
          mov     eax,[si+13*2*4]
          call    CalcResMem
          mov     di,NumWriteMemBench
          call    BinToAscDec2
          call    GetAverageMemBench
          mov     di,NumAverageMemBench
          call    BinToAscDec2
          ret
; ENDP MemBench

MemBenchRep:
          mov     si,di
          mov     eax,[si]
          call    CalcResMem
          mov     di,NumRepReplMemBench
          call    BinToAscDec2
          mov     eax,[si+13*4]
          call    CalcResMem
          mov     di,NumRepReadMemBench
          call    BinToAscDec2
          mov     eax,[si+13*2*4]
          call    CalcResMem
          mov     di,NumRepWriteMemBench
          call    BinToAscDec2
          call    GetAverageMemBench
          mov     di,NumRepAverageMemBench
          call    BinToAscDec2
          ret
; ENDP MemBenchRep

GetAverageMemBench:
          mov     eax,[si]
          add     eax,[si+13*4]
          add     eax,[si+13*2*4]
          jmp     short AbsentMMXTransferRes
GetAverageMemBenchForGraphs:
          mov     eax,[si]
          add     eax,[si+13*4]
          add     eax,[si+13*2*4]
          cmp     byte [FeatureFlagMMX],1
          jnz     short AbsentMMXTransferRes
          mov     ebx,[si+13*4*3]
          add     ebx,[si+13*4*4]
          add     ebx,[si+13*4*5]
          cmp     eax,ebx
          ja      short AbsentMMXTransferRes
          mov     eax,ebx
AbsentMMXTransferRes:
          mov     ebx,3
          xor     edx,edx
          div     ebx
          call    CalcResMem
          ret
; ENDP GetAverageMemBenchForGraphs
; ENDP GetAverageMemBench

PCIList:

          mov     byte [YPosPCIList],0
          cmp     byte [PCICounter],1
          jnz     short PciBiosNotInstalled
          call    ClearDownScreen

          call    GetPCIInfo

          cmp     byte [GetPCIInfoOK],1
          jnz     ISAPnPCardNotPresent

          cmp     byte [PCICounter],1
          jz      short PciBiosInstalledSkipClear
          call    ClearDownScreen
PciBiosInstalledSkipClear:

          mov     byte [PCIcorrection],36

          add     byte [YPosPCIList],5
PciBiosNotInstalled:
          mov     byte [NumISAPnPCard],0x30
          cmp     byte [YPosPCIList],0
          jnz     short NotClearDownScreen
          call    ClearDownScreen
NotClearDownScreen:
          mov     cl,[CurrCSN]
          sub     ch,ch
          or      cl,cl
          jz      ISAPnPCardNotPresent

          mov     al,[YPosPCIList]
          add     [PCIcorrection],al
          mov     si,MesISAPnP
          call    ColorStr6x8

          mov     di,AdrNameISAPnP
          sub     bp,bp
NextISACard:
          inc     byte [NumISAPnPCard]
          mov     si,MesISAPnPCard
          call    ColorStr6x8
          call    UnpackVendorIDISAPnP
          mov     si,VendorIDISAPnP
          call    ColorStr6x8

          mov     si,[ds:di+bp]
          add     bp,2
          mov     ax,[ds:di+bp]
          sub     ax,si
          cmp     ax,39+37
          jbe     short ANSIIDStringSizeOK
          mov     al,39+37
          mov     dword [si+35+37],00001019h
ANSIIDStringSizeOK:
          cmp     [XPosISAPnP],al
          jae     short XPosISAPnPNoBig
          mov     [XPosISAPnP],al
XPosISAPnPNoBig:

          call    ColorStr6x8
          loop    NextISACard
          mov     al,[XPosISAPnP]
          mov     bl,6
          mul     bl
          mov     cx,ax
          add     cx,27*6
          mov     al,[CurrCSN]
          mov     bx,8
          mul     bl
          mov     dx,ax
          add     dx,33
          push    bx
          mov     bx,291
          sub     ah,ah
          mov     al,[YPosPCIList]
          shl     ax,3
          add     bx,ax
          pop     ax
          mov     bp,3+8
          call    ColorFrame
          mov     si,MesISAPnP
          call    ColorStr6x8

          cmp     byte [YPosPCIList],0
          jz      short ISAPnPCardNotPresent
          sub     byte [YPosPCIList],5

ISAPnPCardNotPresent:
          ret
; ENDP PCIList

GetPCIInfo:
          mov     ax,0B101h
          sub     edi,edi
          int     1Ah
          mov     al,bh
          mov     cx,1
          mov     di,NumMajorPciVersion
          call    BinToAscHex
          call    NZInMes
          mov     al,bl
          mov     cx,2
          mov     di,NumMinorPciVersion
          call    BinToAscHex

          cmp     byte [PCIRepInfoGeting],0
          jz      short SkipGetPCIInfo

          mov     si,MesPciInstalled
          call    ColorStr6x8

          mov     si,MesPCITitle1
          cmp     byte [GetPCIInfoOK],1
          jz      short GetingDitailedInfoInMes
          mov     si,MesPCITitle
GetingDitailedInfoInMes:
          call    ColorStr6x8

SkipGetPCIInfo:
          mov     byte [NumberPCIBus],0
          mov     byte [XPosPCIList],0
          mov     byte [YPosPCIList],0
          mov     word [PCIDevRepOfs],0

NextPCIBusScan:
          mov     byte [NextBusScanOK],0
          sub     bx,bx

          align 2
NextPCIDeviceFunction:

          push    es
          pop     ds

          push    bx
          mov     [NumRepPCIDev],bh
          mov     [NumRepPCIFun],bl
          mov     word [NumPCISeg],0
          mov     word [NumPCIDevVendor],0
          mov     word [NumPCIDevName],0

          mov     cx,4
          mov     di,NumNumberPCIBus
          sub     ah,ah
          mov     al,[NumberPCIBus]
          call    BinToAscDec
          call    NZInMes
          mov     di,NumNumberPCIDevice
          sub     ah,ah
          mov     al,bh
          call    BinToAscDec
          call    NZInMes
          mov     di,NumNumberPCIFunct
          sub     ah,ah
          mov     al,bl
          call    BinToAscDec
          call    NZInMes

          call    GetFullPCIConfig
          jc      ReadPCIerror
          mov     cx,[PCIVEN]
          FARLOOP jcxz, VendorNotFoundForDevice
          cmp     cx,0FFFFh
          jz      VendorNotFoundForDevice
          mov     byte [NextBusScanOK],1
          cld
          mov     word [StringPos],0

          mov     si,PCIDevData1
          mov     [cs:PCIDeviceList],si
          mov     ax,PCIDataSeg1
          mov     [cs:PCIData],ax
          mov     ds,ax
          mov     byte [cs:PCIDeviceListChenged],0

                                        ; начало поиска производителя в ds:si
          align 2
PCIVendorNotFound:
          lodsb
          test    al,11111000b
          jnz     short PCIVendorNotFound
          call    AccessToPCIList2
          jz      UnknownPCIVendorID
          or      al,al
          jnz     short DeviceNameForVendor
          add     si,2
          jmp     short PCIVendorNotFound
DeviceNameForVendor:
          cmp     al,3
          jnz     short NotDevRev
          inc     si
          jmp     short PCIVendorNotFound
NotDevRev:
          cmp     al,4
          jnz     short NotSubSysRev
          add     si,4
          jmp     short PCIVendorNotFound
NotSubSysRev:

          lodsw
          cmp     ax,cx
          jnz     short PCIVendorNotFound
          call    GetStringLength
          mov     [es:NumPCIDevVendor],si
          mov     ax,[cs:PCIData]
          mov     [es:NumPCISeg],ax
          mov     di,NumPCIVendor
          rep movsb
          mov     al,0x20
          stosb
          push    es
          pop     ds

          mov     [StringPos],di
          mov     cx,[PCIDEV]

          cmp     cx,[OldPCIDevice]
          jz      PCIDeviceExists
          mov     [OldPCIDevice],cx

                                        ; начало поиска устройства в ds:si
          mov     ax,[cs:PCIData]
          mov     ds,ax

          align 2
PCIDeviceNotFound:
          lodsb
          or      al,al
          jz      short FoundEndOfPCIDevStr
          call    AccessToPCIList2
          jz      short UnknownPCIVendorID
          cmp     al,2
          jz      UnknownPCIDeviceID
          cmp     al,3
          jnz     short NotSkipRev
          inc     si
          jmp     short PCIDeviceNotFound
NotSkipRev:
          cmp     al,4
          jnz     short NotSkipSubSys
          add     si,4
NotSkipSubSys:
          jmp     short PCIDeviceNotFound

FoundEndOfPCIDevStr:
          lodsw
          cmp     ax,cx
          jnz     short PCIDeviceNotFound
          lodsb
          cmp     al,3
          jnz     short NotRevInDataBase
          lodsb
          cmp     al,[es:PCIREV]
          jnz     short PCIDeviceNotFound
          lodsb

NotRevInDataBase:
          cmp     al,4
          jnz     short NotSubSysInDataBase
          lodsd
          cmp     eax,[es:PCISUBSYSVEN]
          jz      short PCIExtendedInfoFaundedSkipVendor
          jmp     short PCIDeviceNotFound

PCIExtendedInfoFaundedSkipVendor:
          mov     di,NumPCIVendor
          mov     [es:StringPos],di
          mov     word [es:NumPCIDevVendor],0FFFFh
          jmp     short PCIExtendedInfoFaunded

NotSubSysInDataBase:
          dec     si
PCIExtendedInfoFaunded:
          call    CorrectNullStrDev
          call    GetStringLength
          mov     [es:NumPCIDevName],si
          mov     di,[es:StringPos]

          push    di

          rep movsb
          sub     al,al
          stosb

          push    es
          pop     ds

          pop     si

          call    UnpackPCIString

          mov     di,si
          mov     cx,256
          sub     al,al
          cld
          repnz scasb

          jmp     short CopyPCIDeviceString
UnknownPCIVendorID:
          push    es
          pop     ds

          mov     di,NumPCIDeviceID
          mov     ax,cx
          mov     cx,4
          call    BinToAscHex
          mov     si,NumPCIDeviceID
          mov     di,NumPCIVendor
          mov     cx,5
          rep movsb
          mov     al,0x20
          stosb
          mov     [es:StringPos],di
          mov     cx,[PCIDEV]
          cmp     cx,[OldPCIDevice]
          jz      PCIDeviceExists
          mov     [OldPCIDevice],cx
UnknownPCIDeviceID:
          push    es
          pop     ds
          mov     di,NumPCIDeviceID
          mov     ax,cx
          mov     cx,4
          call    BinToAscHex
          mov     si,NumPCIDeviceID
          mov     di,[StringPos]
          mov     cx,6
          rep movsb
CopyPCIDeviceString:

          cmp     byte [GetPCIInfoOK],1
          jz      short NotGetingDitailedInfoForXPos

          mov     ax,di
          mov     di,MesNumberPCIBus
          sub     ax,di
          cmp     al,[XPosPCIList]
          jbe     short StringNotLong
          cmp     al,107
          jbe     short StringNotLong1
          mov     al,107
StringNotLong1:
          mov     [XPosPCIList],al
StringNotLong:
          mov     byte [es:di+107],0
NotGetingDitailedInfoForXPos:

          mov     di,60                 ;IRQ
          call    ReadPCIConfig
          mov     dword [NumIRQPCIDevice],0x412f4e20
          or      cl,cl
          jz      short IRQNotUsed
          cmp     cl,0FFh
          jz      short IRQNotUsed
          mov     al,cl
          sub     ah,ah
          mov     cx,4
          mov     di,NumIRQPCIDevice
          call    BinToAscDec
          call    NZInMes
IRQNotUsed:
          cmp     byte [PCIRepInfoGeting],1
          jnz     short NoSkipGetPCIInfo1

          mov     si,MesNumberPCIBus
          call    ColorStr6x8
NoSkipGetPCIInfo1:
          mov     si,NumPCIVendor
          cmp     byte [GetPCIInfoOK],1
          jnz     NotGetingDitailedInfo
          mov     cx,4
          mov     ax,[PCIVEN]
          mov     di,NumPCIVen
          call    BinToAscHex
          mov     ax,[PCIDEV]
          mov     di,NumPCIDev
          call    BinToAscHex
          mov     al,[PCIREV]
          sub     ah,ah
          mov     cx,2
          mov     di,NumPCIRev
          call    BinToAscHex

          mov     cx,4
          mov     ax,[PCISUBSYSDEV]
          mov     di,NumPCISubSysVen
          call    BinToAscHex
          mov     ax,[PCISUBSYSVEN]
          mov     di,NumPCISubSysDev
          call    BinToAscHex
          cmp     byte [HeaderType],1
          jnz     short NotHeaderType1
          mov     dword [NumPCISubSysVen],0C4202020h
          mov     dword [NumPCISubSysDev],0x20202020
NotHeaderType1:
          mov     si,MesDitailedInfo

          call    ColorStr6x8

          mov     di,NumRepClassCode
          mov     cx,4
          mov     ax,[SubClass]
          call    BinToAscHex
          mov     di,NumRepClassCode+4
          mov     cx,2
          sub     ah,ah
          mov     al,[PIClass]
          call    BinToAscHex
          mov     si,NumRepClassCode
          call    ColorStr6x8

          call    GetClassCodeName
          call    GetStringLength
          add     cl,58
          cmp     cl,[XPosPCIList]
          jb      short NotGetingDitailedInfo
          mov     [XPosPCIList],cl

NotGetingDitailedInfo:

          cmp     byte [PCIRepInfoGeting],1
          jnz     short NoSkipGetPCIInfo2

          call    ColorStr6x8

NoSkipGetPCIInfo2:
GetingDitailedInfoOK:
          inc     byte [YPosPCIList]

          cmp     byte [PCIRepInfoGeting],1
          jz      short PCIDeviceExists
          mov     si,NumberPCIBus
          mov     di,[PCIDevRepOfs]
          push    word [PCIDevRepSeg]
          pop     es
          mov     cx,PCIDevLength
          rep movsb
          mov     [PCIDevRepOfs],di
          push    ds
          pop     es
          inc     byte [NumPCIStr]

PCIDeviceExists:
VendorNotFoundForDevice:
ReadPCIerror:
          pop     bx
          inc     bl
          cmp     bl,7
          jnz     NextPCIDeviceFunction
          sub     bl,bl
          mov     word [OldPCIDevice],0
          inc     bh
          cmp     bh,32
          jnz     NextPCIDeviceFunction

          mov     cl,[NumberPCIBus]
          inc     byte [NumberPCIBus]
          cmp     cl,[NumberLastPCIBus]
          jz      short EndPCIBusScan

          cmp     byte [NextBusScanOK],0
          jz      short NotNodedPerevodStrokiForNextBus
          inc     byte [YPosPCIList]
          mov     si,PerevodStroki
          call    ColorStr6x8
NotNodedPerevodStrokiForNextBus:
          jmp     NextPCIBusScan

EndPCIBusScan:
          cmp     byte [PCIRepInfoGeting],0
          jz      short NoSkipGetPCIInfo3

          mov     al,6
          mul     byte [XPosPCIList]
          mov     cx,ax
          cmp     cx,24
          ja      short NotNidedCorrectXPosSizePCIList
          add     cx,256
NotNidedCorrectXPosSizePCIList:
          sub     cx,24
          mov     al,[YPosPCIList]
          mov     bx,8
          mul     bl
          mov     dx,ax
          add     dx,33
          mov     ax,bx
          mov     bx,291
          mov     bp,3+8
          call    ColorFrame
          mov     ax,cx
          sub     ax,4*6
          mov     bx,dx
          add     bx,37*8-5
          mov     cx,25
          sub     bp,bp
          call    ColorHorLine

NoSkipGetPCIInfo3:

          call    FaundAGPVerInDataBase ; Return al - AGP version
          or      al,al
          jz      short NoAGPBus

          sub     ah,ah
          shr     al,4
          mov     cx,1
          mov     di,NumMajorAGPVersion
          call    BinToAscHex
          call    NZInMes
          mov     al,[VerAGP]
          and     al,1111b
          mov     di,NumMinorAGPVersion
          call    BinToAscHex
          mov     al,[YPosPCIList]
          add     al,40
          mov     ah,[XPosPCIList]
          sub     ah,9+8+6
          cmp     byte [PCIRepInfoGeting],0
          jz      short NoSkipGetPCIInfo5

          call    CursorPos
          mov     si,MesAGPVersion
          call    ColorStr6x8
NoSkipGetPCIInfo5:
          mov     al,[SupAGPRate]
          or      al,al
          jz      short SupAGPBusRateNotPresent
          sub     ah,ah
          mov     di,NumSupAGPRate
          mov     cx,1
          call    BinToAscHex

          cmp     byte [PCIRepInfoGeting],0
          jz      short NoSkipGetPCIInfo4

          mov     si,MesSupAGPRate
          call    ColorStr6x8
SupAGPBusRateNotPresent:
NoAGPBus:

          cmp     byte [PCIRepInfoGeting],0
          jz      short NoSkipGetPCIInfo4

          mov     al,[YPosPCIList]
          add     al,40
          mov     ah,[XPosPCIList]
          sub     ah,9+2
          call    CursorPos
          mov     si,MesPCIBIOSVersion
          call    ColorStr6x8

          mov     si,MesPciInstalled
          call    ColorStr6x8

          cmp     byte [GetPCIInfoOK],1
          jz      short DitailedInfoGeting
          mov     byte [GetPCIInfoOK],1
          jmp     short DitailedInfoNotGet
DitailedInfoGeting:
          mov     byte [GetPCIInfoOK],0
DitailedInfoNotGet:
NoSkipGetPCIInfo4:
          mov     byte [PCIRepInfoGeting],1

          ret
PCIDeviceList      dw 0
PCIData            dw 0
; ENDP GetPCIInfo

          align 2
FaundAGPVerInDataBase:
          sub     ch,ch
          mov     cl,[NumPCIStr]
          or      cx,cx
          jz      short NoAGPBusFound
          mov     word [PCIDevRepOfs],0

FaindAGPBusInDataBase:

          call    GetPCIDeviceFromBuffer

          mov     al,[VerAGP]
          or      al,al
          jnz     short FaundAGPVerOK
          loop    FaindAGPBusInDataBase
NoAGPBusFound:
          sub     al,al
FaundAGPVerOK:
          ret
; ENDP FaundAGPVerInDataBase

GetFullPCIConfig:

          mov     di,NumPCIVideoDev
          mov     cx,ClearedPCIDevLength
          sub     al,al
          cld
          rep stosb

          sub     di,di                 ;Vendor ID
          call    ReadPCIConfig
          mov     [PCIVEN],cx
          jc      GetFullPCIConfigErr
          FARLOOP jcxz, GetFullPCIConfigErr
          cmp     cx,0FFFFh
          jz      GetFullPCIConfigErr

          mov     di,2                  ;Device ID
          call    ReadPCIConfig
          mov     [PCIDEV],cx
          mov     di,8                  ;Revision and programing interface
          call    ReadPCIConfig
          mov     [PCIREV],cl
          mov     [PIClass],ch
          mov     di,0Ah                ;Sub-class and Class
          call    ReadPCIConfig
          mov     [SubClass],cx
          mov     di,0Eh                ;HeaderType
          call    ReadPCIConfig

          and     cl,01111111b

          mov     [HeaderType],cl
          or      cl,cl
          jz      short HeaderType0
          cmp     cl,1
          jz      short HeaderType1
          cmp     cl,2
          jz      short HeaderType2
          jmp     ExitGetFullPCIConfig

HeaderType1:

          mov     di,010h
          call    GetPCIBaseMemoryRange
          mov     [MemBase0],ecx
          mov     [MemBaseRange0],eax
          mov     di,014h
          call    GetPCIBaseMemoryRange
          mov     [MemBase1],ecx
          mov     [MemBaseRange1],eax

          jmp     ExitGetFullPCIConfig
HeaderType2:
          mov     di,01Ch
          call    GetPCIBaseMemoryRange
          mov     [MemBase0],ecx
          mov     [MemBaseRange0],eax
          mov     di,024h
          call    GetPCIBaseMemoryRange
          mov     [MemBase1],ecx
          mov     [MemBaseRange1],eax
          mov     di,040h               ;SUBSYS Vendor ID
          call    ReadPCIConfig
          mov     [PCISUBSYSVEN],cx
          mov     di,040h+2             ;SUBSYS Device ID
          call    ReadPCIConfig
          mov     [PCISUBSYSDEV],cx
          jmp     ExitGetFullPCIConfig

HeaderType0:
          mov     di,010h
          call    GetPCIBaseMemoryRange
          mov     [MemBase0],ecx
          mov     [MemBaseRange0],eax
          mov     di,014h
          call    GetPCIBaseMemoryRange
          mov     [MemBase1],ecx
          mov     [MemBaseRange1],eax
          mov     di,018h
          call    GetPCIBaseMemoryRange
          mov     [MemBase2],ecx
          mov     [MemBaseRange2],eax
          mov     di,01Ch
          call    GetPCIBaseMemoryRange
          mov     [MemBase3],ecx
          mov     [MemBaseRange3],eax
          mov     di,020h
          call    GetPCIBaseMemoryRange
          mov     [MemBase4],ecx
          mov     [MemBaseRange4],eax
          mov     di,024h
          call    GetPCIBaseMemoryRange
          mov     [MemBase5],ecx
          mov     [MemBaseRange5],eax

          mov     di,02Ch               ;SUBSYS Vendor ID
          call    ReadPCIConfig
          mov     [PCISUBSYSVEN],cx
          mov     di,02Ch+2             ;SUBSYS Device ID
          call    ReadPCIConfig
          mov     [PCISUBSYSDEV],cx

          mov     di,0Ah
          call    ReadPCIConfig
          cmp     cx,0300h
          jz      short VideoDevDetected
          cmp     cx,0301h
          jz      short VideoDevDetected
          cmp     cx,0302h
          jnz     short NotVideoDev
VideoDevDetected:
          mov     byte [NumPCIVideoDev],1
NotVideoDev:

          mov     di,06h                ;Status Register
          call    ReadPCIConfig
          jc      GetFullPCIConfigErr
          test    cx,10000b
          jz      GetFullPCIConfigErr
          mov     di,34h                ;Offset of capabilities list
          call    ReadPCIConfig
          sub     ch,ch
          mov     di,cx
NextCapDev:
          push    di                    ; (Offset = CAP_PTR)
          call    ReadPCIConfigDword    ; Capability ID Reg
          pop     di
          jc      GetFullPCIConfigErr
          mov     [AGPCapIdReg],ecx
          cmp     cl,2                  ; Faind AGP cap.
          jz      short FaundAGPcap
          sub     cl,cl
          xchg    ch,cl
          mov     di,cx
          or      di,di
          jnz     short NextCapDev
          jmp     ExitGetFullPCIConfig
FaundAGPcap:
          shr     ecx,16
          mov     [VerAGP],cl
          add     di,4                  ;Status Register (Offset CAP_PTR + 4)
          push    di
          call    ReadPCIConfigDword
          jc      short GetFullPCIConfigErr
          mov     byte [FoundAGPController],1
          mov     [AGPStatusReg],ecx
          pop     di
          call    XtAgpRates
          mov     al,8
          test    cl,1000b
          jnz     short SupportAGP8x
          mov     al,4
          test    cl,100b
          jnz     short SupportAGP4x
          mov     al,2
          test    cl,10b
          jnz     short SupportAGP2x
          dec     al
          test    cl,1b
          jnz     short SupportAGP1x
          mov     byte [SupAGPRate],0
          jmp     short ExitGetFullPCIConfig
SupportAGP8x:
SupportAGP4x:
SupportAGP2x:
SupportAGP1x:
          mov     [SupAGPRate],al
          add     di,4                  ;Command Register - (Offset CAP_PTR + 8)
          call    ReadPCIConfigDword
          jc      short GetFullPCIConfigErr
          mov     [AGPCommandReg],ecx
          call    XtAgpRates
          mov     al,8
          test    cl,1000b
          jnz     short AGP4xDataRate
          mov     al,4
          test    cl,100b
          jnz     short AGP4xDataRate
          mov     al,2
          test    cl,10b
          jnz     short AGP2xDataRate
          dec     al
          test    cl,1b
          jnz     short AGP1xDataRate
          sub     al,al
AGP4xDataRate:

AGP2xDataRate:
AGP1xDataRate:
          mov     [AGPDataRate],al
          test    cx,100000000b
          jz      short ExitGetFullPCIConfig
          mov     byte [AGPEnable],1
ExitGetFullPCIConfig:

GetFullPCIConfigErr:
          ret
; ENDP GetFullPCIConfig

; cl = the rates of an AGP status or command register: bits 0 to 3 become 1x, 2x, 4x, 8x.
; With bit 3 of the status set (AGP 3.0) the register's bits 0 and 1 are 4x and 8x
XtAgpRates:
          test    byte [AGPStatusReg],1000b
          jz      short XtAgpRatesOk
          and     cl,11b
          shl     cl,2
XtAgpRatesOk:
          ret

GetPCIBaseMemoryRange:
          call    ReadPCIConfigDword
          push    ecx

          test    ecx,1
          mov     ecx,0FFFFFFFCh
          jnz     short DetectIOForMemRange
          and     cl,0F0h
DetectIOForMemRange:
          push    ecx
          call    WritePCIConfigDword
          call    ReadPCIConfigDword
          pop     eax
          mov     ebp,ecx

          pop     ecx

          push    eax
          push    ecx
          push    ebp
          call    WritePCIConfigDword
          pop     ebp
          pop     ecx
          pop     eax

          cmp     ebp,ecx
          jz      short ErrorInMemRange
          cmp     ebp,eax
          jnz     short NoErrorInMemRange
ErrorInMemRange:
          sub     eax,eax
          jmp     short ErrorInMemRangeEnd
NoErrorInMemRange:
          mov     eax,ebp
          not     eax
          add     eax,ecx
          cmp     ecx,0FFFFh
          ja      short ErrorInMemRangeEnd
          movzx   eax,ax
ErrorInMemRangeEnd:
          ret
; ENDP GetPCIBaseMemoryRange

PCIDisplayAdapter:

          sub     ch,ch
          mov     cl,[NumPCIStr]
          or      cx,cx
          jz      NoPCIBusFoundForPrnPCIDisplayAdapter
          mov     word [PCIDevRepOfs],0
FaindPCIDevInDataBase:
          push    cx

          call    GetPCIDeviceFromBuffer

          cmp     word [NumPCIDevVendor],0
          jz      NotFaundPCIVideoDev
          cmp     word [NumPCIDevName],0
          jz      short NotFaundPCIVideoDev

          cmp     byte [NumPCIVideoDev],1
          jnz     short NotFaundPCIVideoDev
          inc     byte [ForBaseFrame]
          mov     byte [PCIVideoDetected],1

          cmp     byte [FoundAGPController],0
          jz      short NotPresentAGPBus
          cmp     byte [NumberPCIBus],0
          jnz     short FaundAGPVideo

NotPresentAGPBus:
          mov     si,MesPCIVideo
          call    ColorStr6x8
          mov     bx,31
          jmp     short PrnVideoDevName
FaundAGPVideo:
          mov     al,[AGPDataRate]
          or      al,al
          jz      short AGPDataRateNotPresent
          sub     ah,ah
          mov     cx,1
          mov     di,NumSupAGPVideoRate
          call    BinToAscDec
          cmp     byte [AGPEnable],1
          jnz     short AGPIsDisabled
          mov     byte [NumAGPColorRate],2+8
AGPIsDisabled:
          mov     si,MesAGPVideo
          call    ColorStr6x8
          mov     bx,31
          jmp     short PrnVideoDevName

AGPDataRateNotPresent:
          mov     si,MesAGPVideoNotRate
          call    ColorStr6x8
          mov     bx,31
          jmp     short PrnVideoDevName
PrnVideoDevName:
          call    CreateVideoName
          mov     si,NumPCIVendor

          call    UnpackPCIString

          cmp     byte [si+bx+1],0
          jz      short NotPrnPerenos
          cmp     byte [si+bx],0
          jz      short NotPrnPerenos
          mov     dword [si+bx],01019h
NotPrnPerenos:
          call    ColorStr6x8

          call    GetVideoMem

NotFaundPCIVideoDev:
          pop     cx
          dec     cx
          jnz     FaindPCIDevInDataBase

NoPCIBusFoundForPrnPCIDisplayAdapter:
          ret
; ENDP PCIDisplayAdapter

GetVideoMem:
          cmp     byte [ErrConfig],1
          jz      EndOfNvidiaDevName

          mov     si,PCIVideoDevList
          cld
NextPCIVideoNameCheck:
          lodsd
          cmp     eax,[PCIVEN]
          jz      short GoToGetVideoMemBase
          or      eax,eax
          jnz     short NextPCIVideoNameCheck

          cmp     word [PCIVEN],10DEh
          jz      short FaindVendorNVidia
          cmp     word [PCIVEN],12D2h
          jnz     EndOfNvidiaDevName
          cmp     word [PCIDEV],20h     ;TNT+...
          jb      EndOfNvidiaDevName

GoToGetVideoMemBase:
FaindVendorNVidia:

          mov     esi,[MemBase1]
          test    si,1
          jnz     EndOfNvidiaDevName
          and     esi,0FFFFFFF0h
          or      esi,esi
          jz      EndOfNvidiaDevName
          mov     eax,[MemBaseRange1]
          or      eax,eax
          jz      EndOfNvidiaDevName
          inc     eax
          sub     eax,esi
          cmp     eax,2*1024*1024
          jb      EndOfNvidiaDevName
          cmp     eax,512*1024*1024
          ja      EndOfNvidiaDevName
          mov     [VideoMemRange],eax

          push    es
          sub     ax,ax
          mov     es,ax

          add     esi,1*1024*1024       ;10000h

          mov     eax,cr0
          push    eax
          or      eax,60000000h
          mov     cr0,eax

          wbinvd

          xor     dword [es:esi],0x5353545f
          mov     eax,[es:esi]
          mov     ebx,eax
          xor     eax,5A5AA5A5h
          mov     edx,2*1024*1024

NextTestVmemSizeMethod1:

          cmp     ebx,[es:esi+edx]
          jnz     short NotFoundSignatire
          xor     dword [es:esi],5A5AA5A5h
          cmp     eax,[es:esi+edx]
          pushf
          xor     dword [es:esi],5A5AA5A5h
          popf
          jnz     short NotFoundSignatire
          xor     dword [es:esi],0x5353545f
          jmp     short FaindEndOffVmem
NotFoundSignatire:
          shl     edx,1
          cmp     edx,[VideoMemRange]
          jb      short NextTestVmemSizeMethod1
          xor     dword [es:esi],0x5353545f

          mov     edx,2*1024*1024
NextTestVmemSizeMethod2:
          mov     eax,[es:esi+edx]
          xor     dword [es:esi+edx],5A5AA5A5h
          cmp     eax,[es:esi+edx]
          pushf
          xor     dword [es:esi+edx],5A5AA5A5h
          popf
          je      short FaindEndOffVmem
          shl     edx,1
          cmp     edx,[VideoMemRange]
          jb      short NextTestVmemSizeMethod2
          jz      short FaindEndOffVmem
          mov     edx,2*1024*1024       ; for error mem detect
FaindEndOffVmem:

          pop     eax
          mov     cr0,eax
          shr     edx,14h
          pop     es
          cmp     dx,2
          jz      short VideoMemoryNotDetected
          cmp     dx,256
          jz      short VideoMemoryNotDetected
          mov     [NvidiaMem],dx
VideoMemNotAcesseble:
VideoMemoryNotDetected:
EndOfNvidiaDevName:
          ret
; ENDP GetVideoMem

          align 2
AccessToPCIList2:
          cmp     al,1
          jnz     short EndPCIList2
          cmp     byte [cs:PCIDeviceListChenged],1
          jz      short EndPCIList2
          mov     si,PCIDevData2
          mov     [cs:PCIDeviceList],si
          mov     ax,PCIDataSeg2
          mov     [cs:PCIData],ax
          mov     ds,ax
          mov     byte [cs:PCIDeviceListChenged],1
EndPCIList2:
          ret
PCIDeviceListChenged db 0
; ENDP AccessToPCIList2

          align 2
CorrectNullStrDev:
NullStrDev:
          cmp     byte [si],0
          jnz     short NotNullStrDev
          add     si,3
          cmp     byte [si],0
          jz      short NullStrDev
          cmp     byte [si],3
          jnz     short TestSybSysStrDev
          add     si,2
TestSybSysStrDev:
          cmp     byte [si],4
          jnz     short NotNullStrDev
          add     si,5
          jmp     short NullStrDev
NotNullStrDev:
          ret
; ENDP CorrectNullStrDev

TimePrn:
          mov     cx,2
          sub     ah,ah
          jmp     short GoToTimePrn
YearPrn:
          mov     cx,4
GoToTimePrn:
          call    BinToAscHex
          ret
; ENDP YearPrn
; ENDP TimePrn

PrintDateTime:
          mov     al,[Day]
          mov     di,NumDay
          call    TimePrn
          mov     al,[Month]
          mov     di,NumMonth
          call    TimePrn
          mov     ax,[Year]
          mov     di,NumYear
          call    YearPrn
          mov     al,[Hour]
          mov     di,NumHour
          call    TimePrn
          mov     al,[Minutes]
          mov     di,NumMinutes
          call    TimePrn
          mov     al,[Seconds]
          mov     di,NumSeconds
          call    TimePrn
          ret
; ENDP PrintDateTime

GetDateAndTime:
          mov     ah,2
          int     1Ah
          jc      short GetTimeError
          mov     [Minutes],cx
          mov     [DayLight],dx
          mov     ah,4
          int     1Ah
          jc      short GetTimeError
          mov     [Day],dx
          mov     [Year],cx
GetTimeError:
          ret
; ENDP GetDateAndTime

DetectISAPnP:
          cmp     byte [ISAConfigStrucSupport],1;Сканируем все возможные RD порты
          jnz     short BIOSNotSupportISAConfigStruc;если BIOS не поддерживает ISA PnP
          cmp     byte [CSNFromISAConfigStruc],0
          jz      ISAPnPCardNotFound    ; BIOS не нашел ISA PnP карты

BIOSNotSupportISAConfigStruc:
          call    ISAPnPKey             ; Инициализация ключем PnP
          mov     ax,206h               ; Fallout to 'Wait_key' state
          call    OutPnPReg
NextAdrForScan:
          mov     al,[pnprdr]
          sub     ah,ah
          push    ax
          shl     ax,2
          or      ax,11b
          mov     di,NumISAPnPPort
          mov     cx,3
          call    BinToAscHex
          mov     si,MesDetISAPnPPort
          call    ColorStr6x8

          call    ISAPnPKey             ; Инициализация ключем PnP
          mov     ax,300h               ; Wake[0]
          call    OutPnPReg
          pop     ax
          call    OutPnPReg
NextCardIsolate:
          call    GetSerIDAdr
          call    IsolatingISAPnPCard
          jc      short ErrInIsolate    ;jc
          inc     byte [CurrCSN]
          mov     al,[CurrCSN]
          mov     ah,6                  ; Write CSN
          call    OutPnPReg             ; пpисвоим ей номеp Card Serial Number
                                        ; Анализ Resource Block и вывод некотоpых сведений о PnP плате
          sub     bp,bp                 ; на всякий случай Length RB<=65536
          mov     byte [PnPLdn],0FFh
          call    ISAPnPKey
          mov     al,[CurrCSN]          ; 'pазбудить' плату
          mov     ah,3                  ; Wake [CSN]
          call    OutPnPReg
          call    GetSerIDAdr           ; For strange card f.e.: "Turtle Beach Tropez Plus"
          sub     bx,9                  ; With:
          call    ReadByteOfResourceData; no Serial Vendor_ID in Resourse Data !
          cmp     al,[bx]
          jnz     short rd_rdb
          mov     cx,8                  ; Read & Skip Vendor_ID
rd_id0:
          call    ReadByteOfResourceData
          loop    rd_id0
rdres0:
          call    ReadByteOfResourceData; Read one byte of resourse data
rd_rdb:
          mov     cl,al
          test    al,080h               ; Small or Large Item Tag ?
          jnz     short rd_rdb00
          call    GetSmallItemName
          jmp     short rd_rdb01
rd_rdb00:
          call    GetLargeItemName
rd_rdb01:
          jc      short rdres1          ; End Of Resource Block or some error
          dec     bp
          jnz     short rdres0
rdres1:
          call    PnPPorts
          cmp     byte [ANSIIDstring],0 ; a card without a name: an empty one, to keep the others' in step
          jnz     short PnPHasName
          mov     di,[PosNameISAPnPBuf]
          call    EndOfANSIIDstring
PnPHasName:
          call    ISAPnPKey             ; Инициализация ключем PnP
          mov     ax,300h               ; Wake [0]
          call    OutPnPReg
          mov     byte [ANSIIDstring],0
          jmp     short NextCardIsolate
ErrInIsolate:
          cmp     byte [CurrCSN],0      ; каpта не 1 - значит все каpты выявили
          jnz     short AllCardFound
          inc     byte [pnprdr]         ; Следующий адpес READ_DATA port
          mov     al,[pnprdr]
          cmp     al,0C0h               ; Не совсем по спецификации !!! (до 0FFh надо)
          jz      short ISAPnPCardNotFound; Все адpеса опpобованы
          call    WaitingAndGetCh
          cmp     al,0x20
          jz      short ISAPnPCardNotFound

          jmp     NextAdrForScan
AllCardFound:
          mov     ax,202h               ; all card to Wait for Key state
          call    OutPnPReg
          mov     byte [ISAPnPCounter],1
ISAPnPCardNotFound:
          ret
; ENDP DetectISAPnP

GetLargeItemName:
          and     al,07Fh               ; Large Item Name (Code)
          push    ax
          call    ReadByteOfResourceData; CX = length of Item Data
          mov     cl,al
          call    ReadByteOfResourceData
          mov     ch,al
          pop     ax
          cmp     al,02h                ; 'ANSI Identifier string'(02h) ?
          jnz     short NotANSIIDstring
          cmp     byte [ANSIIDstring],1
          jz      short NotANSIIDstring

          inc     byte [ANSIIDstring]
          mov     di,[PosNameISAPnPBuf]
          cld
NextByteOfANSIIDSring:
          call    ReadByteOfResourceData
          or      al,al
          jz      short EndOfANSIIDstring
          stosb
          loop    NextByteOfANSIIDSring
EndOfANSIIDstring:
          sub     eax,eax
          stosd
          mov     [PosNameISAPnPBuf],di
          mov     ax,di
          mov     di,[PosAdrNamePnPCard]
          stosw
          mov     [PosAdrNamePnPCard],di
          jmp     short ExitFromGetLargeItemName
NotANSIIDstring:
          jcxz    ExitFromGetLargeItemName
NextByteOfLargeItemName:
          call    ReadByteOfResourceData; Read whole Item
          loop    NextByteOfLargeItemName
ExitFromGetLargeItemName:
          clc
          ret
; ENDP GetLargeItemName

GetSmallItemName:
          shr     al,3                  ; Small Item Name (Code)
          cmp     al,0Fh                ; 'End Tag'(0fh) ?
          jnz     short NotEndSmallItemTag
          stc
          ret
NotEndSmallItemTag:
          mov     [PnPTag],al
          mov     di,PnPItem
          mov     dword [di],0
          xor     ch,ch                 ; Read whole Item
          and     cl,07h
          jz      short GetSmallItemTagOK
NullGetSmallItemTag:
          call    ReadByteOfResourceData
          cmp     di,PnPItem+4
          jae     short PnPItemFull
          mov     [di],al
          inc     di
PnPItemFull:
          loop    NullGetSmallItemTag
          call    PnPDevice
GetSmallItemTagOK:
          clc
          ret
; ENDP GetSmallItemName

; A small item: 2 is the ID of the card's next logical device, 3 one it is compatible with.
; IDE and SCSI ones are added to PnPDevs
PnPDevice:
          cmp     byte [PnPTag],2
          jb      short PnPDevDone
          cmp     byte [PnPTag],3
          ja      short PnPDevDone
          jz      short PnPCompatible
          inc     byte [PnPLdn]
PnPCompatible:
          mov     eax,[PnPItem]
          mov     cl,2
          cmp     ax,9004h              ; ADP: Adaptec's are all SCSI
          jz      short PnPStorage
          cmp     ax,0D041h             ; PNP
          jnz     short PnPDevDone
          shr     eax,16
          cmp     al,0A0h               ; PNPA0xx: SCSI, but for the makers' own CD-ROM interfaces
          jnz     short PnPNotSCSI
          cmp     ah,03h
          jz      short PnPDevDone
          cmp     ah,2Bh
          jz      short PnPDevDone
          cmp     ah,30h
          jae     short PnPDevDone
          jmp     short PnPStorage
PnPNotSCSI:
          cmp     al,06h                ; PNP06xx: IDE
          jnz     short PnPDevDone
          mov     cl,1
PnPStorage:
          mov     al,[CurrCSN]
          mov     ah,[PnPLdn]
          mov     di,PnPDevs
PnPNextPlace:
          cmp     di,PnPDevs+64
          jae     short PnPDevDone
          cmp     byte [di],0
          jz      short PnPPlace
          cmp     [di],ax               ; has it: by its own ID, now a compatible one
          jz      short PnPDevDone
          add     di,8
          jmp     short PnPNextPlace
PnPPlace:
          mov     [di],ax
          mov     [di+2],cl
PnPDevDone:
          ret

; The card is still in its Config state: is each of its storage devices active, and at which port?
PnPPorts:
          mov     di,PnPDevs
PnPNextPort:
          cmp     byte [di],0           ; there is a 0 behind the last place, too
          jz      short PnPPortsDone
          mov     al,[CurrCSN]
          cmp     [di],al
          jnz     short PnPOtherCard
          mov     al,[di+1]
          mov     ah,7                  ; selects the logical device
          call    OutPnPReg
          mov     ah,30h
          call    InPnPReg
          mov     [di+3],al
          mov     ah,60h
          call    InPnPReg
          mov     [di+5],al
          mov     ah,61h
          call    InPnPReg
          mov     [di+4],al
PnPOtherCard:
          add     di,8
          jmp     short PnPNextPort
PnPPortsDone:
          ret

ReadByteOfResourceData:
          push    cx
          sub     cx,cx
          mov     ah,5
WaitResponseISAPnPcard:
          call    InPnPReg
          test    al,01b
          loopz   WaitResponseISAPnPcard
          cmp     al,0FFh
          jnz     short ResponseISAPnPcardOK
          inc     cx
ResponseISAPnPcardOK:
          stc
          jcxz    NotResponseISAPnPcard
          mov     ah,4                  ; п/п чтения 1 байта RDB
          call    InPnPReg
          clc
NotResponseISAPnPcard:
          pop     cx
          ret
; ENDP ReadByteOfResourceData

GetSerIDAdr:
                                        ; pасчет текущего адpеса Serial ID в SerialIDbuff
          mov     al,[CurrCSN]
GetSerIDAdrForVendor:
          mov     bl,9
          mul     bl
          mov     bx,SerialIDbuff
          add     bx,ax
          ret
; ENDP GetSerIDAdrForVendor
; ENDP GetSerIDAdr

UnpackVendorIDISAPnP:
          push    cx
          push    di
          mov     al,[CurrCSN]
          sub     al,cl
          call    GetSerIDAdrForVendor
          mov     eax,[bx+4]
          push    eax
          mov     ax,[bx+2]
          push    ax
          mov     dx,[bx]
          xchg    dl,dh
          mov     di,VendorIDISAPnP
          rcl     dx,1
          mov     ch,3
          cld
NextVendorSimvolUnpack:
          xor     al,al
          mov     cl,5
unpid00:  rcl     dx,1
          rcl     al,1
          dec     cl
          jnz     short unpid00
          add     al,0x40
          stosb
          dec     ch
          jnz     short NextVendorSimvolUnpack
          pop     ax
          xchg    ah,al
          mov     cl,4
          call    BinToAscHex
          pop     eax
          cmp     eax,0FFFFFFFFh
          jz      short NotSupportSerialNoIDISAPnP
          push    eax
          pop     ax
          mov     di,SerialNoIDISAPnP+4
          call    BinToAscHex
          pop     ax
          mov     di,SerialNoIDISAPnP
          call    BinToAscHex
          jmp     short ExitUnpackVendorIDISAPnP
NotSupportSerialNoIDISAPnP:
          mov     di,SerialNoIDISAPnP
          mov     dword [di+4],202020C4h
          mov     dword [di],20202020h

ExitUnpackVendorIDISAPnP:
          pop     di
          pop     cx
          ret
; ENDP UnpackVendorIDISAPnP

IsolatingISAPnPCard:
                                        ; Вход:  DS:BX=адpес поля 72 bit serial identifier, + адpеса pегистpов
                                        ; Выход: CF=0  -> Ok! + заполненное поле
                                        ;        CF=1  -> Error
          push    dx
          push    cx
          push    ax
          push    bx
          xor     dl,dl
          mov     ah,1
          mov     cx,072                ; 72 pair of I/O for Serial_Identifier
isolat00:
          call    InPnPReg
          mov     dh,al
          call    InPnPReg
          cmp     al,055h
          jz      short isolat01
          cmp     al,0AAh
          jz      short isolat01
          xor     al,al
          jmp     short isolat04
isolat01:
          or      dl,01h
          xor     dh,al
          inc     dh
          jnz     short ErrorInIsolating
isolat04:
          push    cx
          mov     si,cx
          mov     cx,72
          sub     cx,si
          call    InBitMap              ; заносим в каpту бит[CX]=al(!=0->'1')
          pop     cx
          loop    isolat00
          test    dl,01
          jz      short ErrorInIsolating

          pop     si
          push    si
          mov     cx,8
          call    ISAPnPCheckSum
          lodsb
          cmp     dl,al
          jz      short IsolatingOK
ErrorInIsolating:
          stc
IsolatingOK:
          pop     bx
          pop     ax
          mov     al,cl
          pop     cx
          pop     dx
          ret
; ENDP IsolatingISAPnPCard

OutPnPReg:
                                        ; Вывод байта=AL в pегистp PnP=AH
          push    dx
          mov     dx,0279h
          xchg    ah,al
          out     dx,al
          call    ISAPnPDelay
          mov     dx,0A79h
          xchg    ah,al
          out     dx,al
          call    ISAPnPDelay
          pop     dx
          ret
; ENDP OutPnPReg

InPnPReg:
                                        ; Ввод байта=AL из pегистpа PnP=AH
          push    dx
          mov     dx,0279h
          mov     al,ah
          out     dx,al
          call    ISAPnPDelay
          mov     dl,[pnprdr]
          sub     dh,dh
          shl     dx,2
          or      dx,11b
          in      al,dx
          pop     dx
          ret
; ENDP InPnPReg

PosDMIString:
          or      cl,cl
          jz      short FailedPosDMIString
          mov     al,[si+1]
          sub     ah,ah
          add     si,ax
          cld
NextDMIstring:
          sub     bx,bx
NextNoZeroByte:
          lodsb
          inc     bx
          or      al,al
          jnz     short NextNoZeroByte
          dec     cl
          jnz     short NextDMIstring
          sub     si,bx
          mov     cx,bx
          cmp     byte [si],32
          jz      short FailedPosDMIString
          cmp     byte [si],0
          jz      short FailedPosDMIString
          inc     byte [cs:DMIStringCounter]
          clc
          ret
FailedPosDMIString:
          stc
          ret
DMIStringCounter   db 0
; ENDP PosDMIString

PutMesHelp:
          mov     dx,MesHelp
PutCSMesage:
          call    PutDOSStr
          ret
; ENDP PutCSMesage
; ENDP PutMesHelp

GetMaxAveraging5:
          push    ebx
          push    ecx

          mov     ecx,4
NextPassesInGetMaxAverage:
          mov     eax,[NumAveraging5]
          cmp     eax,[NumAveraging4]
          jb      NumAverage5NoBig
          mov     ebx,[NumAveraging4]
          mov     [NumAveraging4],eax
          mov     [NumAveraging5],ebx
NumAverage5NoBig:

          mov     eax,[NumAveraging4]
          cmp     eax,[NumAveraging3]
          jb      NumAverage4NoBig
          mov     ebx,[NumAveraging3]
          mov     [NumAveraging3],eax
          mov     [NumAveraging4],ebx
NumAverage4NoBig:

          mov     eax,[NumAveraging3]
          cmp     eax,[NumAveraging2]
          jb      NumAverage3NoBig
          mov     ebx,[NumAveraging2]
          mov     [NumAveraging2],eax
          mov     [NumAveraging3],ebx
NumAverage3NoBig:

          mov     eax,[NumAveraging2]
          cmp     eax,[NumAveraging1]
          jb      NumAverage2NoBig
          mov     ebx,[NumAveraging1]
          mov     [NumAveraging1],eax
          mov     [NumAveraging2],ebx
NumAverage2NoBig:
          loop    NextPassesInGetMaxAverage

          mov     eax,[NumAveraging4]
          add     eax,[NumAveraging2]
          shr     eax,1
          add     eax,[NumAveraging3]
          shr     eax,1

          pop     ecx
          pop     ebx
          ret
; ENDP GetMaxAveraging5

; ---------------------------------------------------------------------------
; Glue for xt.c
; ---------------------------------------------------------------------------
; eax = index in hundredths to ASCII at di. Four digits before the point, or
; six from 10000.00 on (four used to cut the last ones off).
IndexToAsc:
          mov     cx,4
          mov     byte [di+7],0
          cmp     eax,1000000
          jb      short IndexFourDigits
          mov     cx,6
IndexFourDigits:
          jmp     BinToAscDec2

; ax = the operation, XT_... in xt.h
; The DEBUG option: a code for the step about to start at the top right, a detail below it,
; and the code on port 80h. When a board hangs, the last one stays there. debug.md has the
; list. POST code,detail in this file, POST(code, detail) in xt.c's; all registers are kept
XtDebugOpt:
          mov     si,DOSCommandStr+1
          movzx   cx,byte [si-1]
DebugOptNext:
          cmp     cx,5
          jb      short DebugOptDone
          mov     eax,[si]
          or      eax,20202020h
          cmp     eax,'debu'
          jnz     short DebugOptNot
          mov     al,[si+4]
          or      al,20h
          cmp     al,'g'
          jnz     short DebugOptNot
          cmp     byte [si-1],'/'
          jz      short DebugOptYes
          cmp     byte [si-1],' '       ; not in a file's name
          ja      short DebugOptNot
DebugOptYes:
          mov     byte [XT_debug],1
DebugOptNot:
          inc     si
          dec     cx
          jmp     short DebugOptNext
DebugOptDone:
          ret

XtPost:                                 ; the two bytes after the call
          pushf
          push    ax
          push    bp
          mov     bp,sp
          push    bx
          mov     bx,[bp+6]
          mov     ax,[cs:bx]
          add     bx,2
          mov     [bp+6],bx
          pop     bx
          call    XtPostAX
          pop     bp
          pop     ax
          popf
          ret

          global _xt_post
_xt_post:
          call    XtPostAX
          retf

XtPostAX:                               ; al = code, ah = detail
          pushf
          push    ds
          push    word Dseg
          pop     ds
          cmp     byte [XT_debug],0
          jz      near PostOff
          pushad
          push    es
          cld
          out     80h,al
          mov     bx,ax
          push    word 40h
          pop     es
          mov     al,[es:49h]           ; the video mode
          mov     di,[es:4Eh]
          cmp     al,12h
          jz      short PostGraph
          mov     cx,0B000h
          cmp     al,7
          jz      short PostText
          mov     ch,0B8h
          and     al,0FEh
          cmp     al,2
          jnz     near PostDone         ; another mode: port 80h only
PostText:
          mov     es,cx
          add     di,78*2
          call    PostTextByte
          mov     bl,bh
          add     di,160-4
          call    PostTextByte
          jmp     PostDone
PostGraph:
          push    word 0A000h
          pop     es
          mov     dx,3C4h               ; keep what the drawing routines have set
          in      al,dx
          push    ax
          mov     al,2
          out     dx,al
          inc     dx
          in      al,dx
          push    ax
          mov     al,0Fh
          out     dx,al
          mov     dx,3CEh
          in      al,dx
          push    ax
          mov     si,PostRegs
PostKeep:
          lodsw                         ; a register, its value here
          out     dx,al
          inc     dx
          in      al,dx
          push    ax
          mov     al,ah
          out     dx,al
          dec     dx
          cmp     si,PostRegsEnd
          jb      short PostKeep
          mov     di,18*80+77
          call    PostByte
          mov     bl,bh
          mov     di,36*80+77
          call    PostByte
          mov     si,PostRegsEnd
PostBack:
          sub     si,2
          mov     al,[si]
          out     dx,al
          inc     dx
          pop     ax
          out     dx,al
          dec     dx
          cmp     si,PostRegs
          ja      short PostBack
          pop     ax
          out     dx,al
          mov     dx,3C5h
          pop     ax
          out     dx,al
          dec     dx
          pop     ax
          out     dx,al
PostDone:
          pop     es
          popad
PostOff:
          pop     ds
          popf
          ret

PostHex:                                ; al = the left digit of bl, which turns
          rol     bl,4
          mov     al,bl
          and     al,0Fh
          add     al,'0'
          cmp     al,'9'
          jbe     short PostHexDone
          add     al,7
PostHexDone:
          ret
PostTextByte:
          call    PostHex
          mov     ah,0Eh
          stosw
          call    PostHex
          mov     ah,0Eh
          stosw
          ret
PostByte:                               ; bl at es:di, each digit 8 x 16
          call    PostDigit
          sub     di,16*80-1
PostDigit:
          call    PostHex
          movzx   si,al
          shl     si,3
          add     si,font6x8
          mov     cx,16
PostRow:
          mov     ax,0FF08h             ; the cell black
          out     dx,ax
          mov     ax,0000h
          out     dx,ax
          mov     [es:di],al
          mov     al,8                  ; the digit's dots yellow
          mov     ah,[si]
          out     dx,ax
          mov     ax,0E00h
          out     dx,ax
          mov     al,[es:di]
          mov     [es:di],al
          add     di,80
          test    cl,1                  ; each row twice
          jz      short PostSameRow
          inc     si
PostSameRow:
          loop    PostRow
          ret

XtRun:
          mov     [XT_op],ax
          mov     ax,[EndProgram]
          mov     [XT_work],ax
          pushad
          push    ds
          push    es
          push    fs
          push    gs
          cld
          push    ds
          push    word XT
          call    far _xt_main
          add     sp,4
          pop     gs
          pop     fs
          pop     es
          pop     ds
          popad
          ret

; Prints cx characters of the text at si at most
PrnClip:
          push    bx
          push    ax
          mov     bx,si
          jcxz    PrnClipCut
PrnClipNext:
          cmp     byte [bx],0
          jz      short PrnClipCut
          inc     bx
          loop    PrnClipNext
PrnClipCut:
          mov     al,[bx]
          mov     byte [bx],0
          call    ColorStr6x8
          mov     [bx],al
          pop     ax
          pop     bx
          ret

; The BIOS's maker, without `, Inc.', and its date. Award's name is
; `Award Modular BIOS v4.51PG': `Award v4.51PG' fits
PrnBios:
          mov     al,SL_BIOS
          call    XtBoxAt
          mov     si,MesBios
          call    ColorStr6x8
          mov     si,NumBios
          cmp     dword [si+6],'Modu'
          jnz     short PrnBiosMaker
          mov     cx,6
          call    PrnClip
          add     si,19
PrnBiosMaker:
          mov     bx,si
          xor     cx,cx
PrnBiosNext:
          mov     al,[bx]
          or      al,al
          jz      short PrnBiosEnd
          cmp     al,','
          jz      short PrnBiosEnd
          inc     bx
          inc     cx
          cmp     cx,21
          jb      short PrnBiosNext
PrnBiosEnd:
          call    PrnClip
          mov     si,NumBiosDate1
          jmp     ColorStr6x8

; Prints xt.c's lines
XtPrint:
          pushad
          mov     cx,[XT_nlines]
          jcxz    XtPrintDone
          mov     di,XT_line
XtNextLine:
          mov     si,[di]
          call    ColorStr6x8
          inc     di
          inc     di
          loop    XtNextLine
XtPrintDone:
          popad
          ret

; What is printed next is for the boxes on the left, at slot al
XtBoxAt:
          mov     [BoxSlot],al
          mov     byte [BoxCap],1
          ret

; ax = XT_SHOW or XT_AGAIN: takes the notes and ROMs for the boxes. The first byte
; of each is its slot
XtNotes:
          pushad
          call    XtFill
          mov     cx,[XT_nlines]
          jcxz    XtNotesDone
          mov     ax,[BoxMark]
          mov     [BoxEndp],ax
          mov     di,XT_line
XtNextNote:
          mov     si,[di]
          lodsb
          call    XtBoxAt
          call    ColorStr6x8
          inc     di
          inc     di
          loop    XtNextNote
          mov     byte [BoxCap],0
XtNotesDone:
          mov     byte [BoxCap],0
          popad
          ret

; Prints the boxes, from the top: XtBoxes has their slots. Where the message window
; begins nothing more is printed
XtBoxAll:
          pushad
          mov     ax,8
          mov     bx,10
          mov     cx,297
          mov     dx,277
          xor     bp,bp
          call    Rectangle
          call    XtBoxRoom
          mov     dx,10                 ; the line above the next box
          mov     di,XtBoxes
XtBoxNext:
          mov     bx,[di]
          or      bx,bx
          jz      XtBoxEnd
          add     di,2
          mov     ax,[BoxLimit]
          sub     ax,dx
          sub     ax,8
          mov     bp,ax                 ; room for text, in pixels
          push    dx
          add     dx,6
          xor     cx,cx                 ; lines printed; ch: there were more
XtBoxText:
          mov     al,[bx]
          inc     bx
          cmp     al,0FFh
          jz      short XtBoxTextEnd
          movzx   si,al
          add     si,si
          mov     si,[BoxPtr+si]
          or      si,si
          jz      short XtBoxText
          sub     bp,8
          jae     short XtBoxFits
          mov     ch,1
          jmp     short XtBoxTextEnd
XtBoxFits:
          inc     cl
          push    si
          mov     ax,dx
          and     ax,7
          imul    ax,ax,80
          mov     [YPix],ax
          mov     ax,dx
          shr     ax,3
          mov     [Ypos6x8],al
          mov     word [Xpos6x8Space],0
          mov     si,XtWhite
          call    ColorStr6x8
          pop     si
          call    ColorStr6x8
          add     dx,8
          jmp     short XtBoxText
XtBoxTextEnd:
          pop     ax
          or      cl,cl
          jnz     short XtBoxHasText
          mov     dx,ax                 ; an empty box is left out
          jmp     short XtBoxMore
XtBoxHasText:
          add     dx,2
          call    XtBoxLine
          push    cx
          mov     cx,dx
          sub     cx,ax
          push    dx
          mov     dx,ax
          call    XtBoxLine
          mov     bx,ax
          mov     ax,8
          mov     bp,3+8
          call    ColorVerLine
          mov     ax,304
          call    ColorVerLine
          pop     dx
          pop     cx
          add     dx,[BoxGap]
XtBoxMore:
          or      ch,ch
          jz      XtBoxNext
XtBoxEnd:
          mov     word [YPix],0
          popad
          ret

; BoxGap = BOXGAP if all boxes fit with it, or else 0: they share their lines
XtBoxRoom:
          mov     dx,10-BOXGAP
          mov     di,XtBoxes
XtRoomNext:
          mov     bx,[di]
          or      bx,bx
          jz      short XtRoomEnd
          add     di,2
          xor     cx,cx                 ; the box's height
XtRoomLine:
          mov     al,[bx]
          inc     bx
          cmp     al,0FFh
          jz      short XtRoomBox
          movzx   si,al
          add     si,si
          cmp     word [BoxPtr+si],0
          jz      short XtRoomLine
          add     cx,8
          jmp     short XtRoomLine
XtRoomBox:
          jcxz    XtRoomNext            ; an empty box is left out
          add     dx,cx
          add     dx,8+BOXGAP
          jmp     short XtRoomNext
XtRoomEnd:
          mov     word [BoxGap],BOXGAP
          cmp     dx,[BoxLimit]
          jbe     short XtRoomDone
          mov     word [BoxGap],0
XtRoomDone:
          ret

XtBoxLine:
          pushad
          mov     ax,8
          mov     bx,dx
          mov     cx,297
          mov     bp,3+8
          call    ColorHorLine
          popad
          ret

; The CD test and the lists of memory and PCI devices take the lower half of the screen:
; the message window goes up beside the drive's window, and the boxes end above it
XtLow:
          mov     byte [MsgRows],0
          mov     word [BoxLimit],240
          jmp     short XtMoved
XtHigh:
          mov     byte [MsgRows],6
          mov     word [BoxLimit],286
XtMoved:
          call    ClearDownScreen
          call    XtBoxAll
          jmp     MesagesFrame

XtLowMes:
          call    XtLow
          mov     si,MesTestComplete
          call    ColorStr6x8
          mov     si,MesPressR
          jmp     ColorStr6x8

; The place of the next ATA or ATAPI device, by its port
XtDevSlot:
          push    ax
          mov     al,[XtDev]
          inc     byte [XtDev]
          and     al,7
          add     al,SL_DRV+8
          call    XtBoxAt
          pop     ax
          ret

; The port of BIOS drive TestingHDDnumber
XtDrivePort:
          pushad
          movzx   bx,byte [TestingHDDnumber]
          and     bl,7
          mov     dl,81h
          add     dl,bl
          add     bx,bx
          push    bx
          call    XtBootPort
          pop     bx
          mov     ax,[XT_port]
          mov     [XT_dport+bx],ax
          popad
          ret

; The controllers and their drives, for the storage box: see ctrl.h
XtCtrls:
          pushad
          mov     byte [BoxCap],0
          xor     bx,bx                 ; no drive in this place: FFFFh
XtCtrlPlace:
          cmp     word [BoxPtr+SL_DRV*2+bx],0
          jnz     short XtCtrlUsed
          mov     word [XT_dport+bx],0FFFFh
          jmp     short XtCtrlNext
XtCtrlUsed:
          cmp     bx,16
          jb      short XtCtrlNext      ; a BIOS drive: XtDrivePort did it
          xor     ax,ax
          cmp     byte [MultiTask],0
          jnz     short XtCtrlPort
          cmp     byte [WinPres],0
          jnz     short XtCtrlPort
          cmp     byte [WinNTPres],0
          jnz     short XtCtrlPort
          mov     si,bx                 ; two drives a port
          sub     si,16
          shr     si,1
          and     si,6
          mov     ax,[IDE0BaseIO+si]
XtCtrlPort:
          mov     [XT_dport+bx],ax
XtCtrlNext:
          add     bx,2
          cmp     bx,32
          jb      short XtCtrlPlace
          call    XtExt
          mov     ax,12
          call    XtFill
          mov     word [XT_sata],0
          movzx   cx,byte [XT_nctl]
          or      cx,cx
          jz      CtrlDone
          xor     bx,bx                 ; first the names, which say what is SATA
CtrlGetName:
          push    cx
          push    bx
          imul    si,bx,34
          add     si,XT_ctl
          call    CtrlFromList
          mov     byte [CtrlSata],0
          call    CtrlName
          pop     bx
          push    bx
          cmp     byte [CtrlSata],0
          jz      short CtrlNotSata
          bts     [XT_sata],bx
CtrlNotSata:
          imul    di,bx,34
          add     di,XT_ctl
          mov     si,XT_ide
          call    CtrlCopy34
          pop     bx
          inc     bx
          pop     cx
          loop    CtrlGetName
          mov     ax,17                 ; XT_LABEL
          call    XtFill
          movzx   cx,byte [XT_nctl]
CtrlNext:                               ; from the last: the first one's name stays in XT_ide
          push    cx
          dec     cx
          push    cx
          imul    si,cx,34
          add     si,XT_ctl
          call    CtrlFromList
          pop     cx
          push    cx
          mov     al,cl
          add     al,SL_CTL
          call    XtBoxAt
          pop     si
          imul    si,si,20
          add     si,XT_hba
          call    ColorStr6x8
          mov     si,XT_ide
          cmp     byte [si],0
          jnz     short CtrlPrn
          mov     si,MesUnknownIDE
CtrlPrn:
          call    ColorStr6x8
          mov     byte [BoxCap],0
          pop     cx
          loop    CtrlNext
          cmp     word [XT_dport],0FFFFh
          jnz     short CtrlDone
          mov     byte [XT_ide],0       ; it isn't the boot drive's
CtrlDone:
          popad
          ret

CtrlFromList:
          mov     di,XT_ide
CtrlCopy34:
          mov     cx,34
          push    es
          push    ds
          pop     es
          cld
          rep movsb
          pop     es
          ret

; XT_ide: a PCI device's number is replaced by its name; CtrlSata = 1 if that says SATA
CtrlName:
          cmp     byte [XT_ide],1
          jnz     CtrlNameDone
          mov     al,[XT_ide+1]
          dec     al
          mov     ah,PCIDevLength
          mul     ah
          mov     [PCIDevRepOfs],ax
          call    GetPCIDeviceFromBuffer
          mov     si,XT_ide+2           ; what kind it is, if it has no name
          cmp     word [NumPCIDevVendor],0
          jz      short CtrlCopy
          cmp     word [NumPCIDevName],0
          jz      short CtrlCopy
          call    CreateVideoName
          mov     si,NumPCIVendor
          call    UnpackPCIString
CtrlCopy:
          push    si
CtrlSataNext:
          mov     eax,[si]
          or      al,al
          jz      short CtrlSataDone
          inc     si
          cmp     eax,'SATA'
          jz      short CtrlIsSata
          cmp     eax,'al A'            ; Serial ATA
          jnz     short CtrlSataNext
CtrlIsSata:
          mov     byte [CtrlSata],1
CtrlSataDone:
          pop     si
          push    es
          push    ds
          pop     es
          mov     di,XT_ide
          mov     cx,32                 ; what fits in the box
          cld
CtrlCopyNext:
          lodsb
          or      al,al
          jz      short CtrlCopied
          cmp     al,' '
          jb      short CtrlCopied      ; a second line
          stosb
          loop    CtrlCopyNext
          cmp     byte [si],' '         ; too long: only whole words
          jbe     short CtrlCopied
          mov     bx,di
CtrlCutNext:
          dec     bx
          cmp     bx,XT_ide+8
          jbe     short CtrlCopied
          cmp     byte [bx],' '
          jnz     short CtrlCutNext
          mov     di,bx
CtrlCopied:
          cmp     byte [di-1],','
          jnz     short CtrlNoComma
          dec     di
CtrlNoComma:
          mov     byte [di],0
          pop     es
CtrlNameDone:
          ret

; dl = a BIOS drive as the drive table has it: XT_port and XT_slave, 0 not on an IDE port
XtBootPort:
          mov     word [XT_port],0
          mov     al,[MultiTask]        ; no port access under Windows and the like
          or      al,[WinPres]
          or      al,[WinNTPres]
          jnz     short XtPortDone
          xor     bx,bx
XtNextDrive:
          mov     si,[XtDrives+bx]
          cmp     [si+41],dl
          jz      short XtDriveFound
          add     bx,2
          cmp     bx,16
          jb      short XtNextDrive
          ret
XtDriveFound:
          shr     bx,1
          mov     al,bl
          and     al,1
          mov     [XT_slave],al
          and     bl,0FEh
          mov     ax,[IDE0BaseIO+bx]
          mov     [XT_port],ax
XtPortDone:
          ret

; The ATA port and disk tests for the drive HardDriveTest has just done
XtDisk:
          pushad
          mov     al,[Int13ExtSup]
          mov     [XT_ext],al
          mov     eax,[Heads]
          mov     [XT_heads],eax
          mov     eax,[Sectors]
          mov     [XT_sects],eax
          mov     eax,[Tracks]
          mov     [XT_tracks],eax
          mov     dl,[DefaultDrive]
          or      dl,80h
          mov     [XT_drive],dl
          inc     dl                    ; as the drive table has it
          call    XtBootPort
          mov     al,[LineCorrect]      ; below the linear read speed, or the write speed
          add     al,[EnableWriteHDD]
          inc     al
          mov     [XT_hrow],al
          mov     ax,1
          call    XtRun
          call    XtPrint
          mov     ax,15                 ; is the emulator known now, by the drive's name?
          call    XtNotes
          cmp     word [XT_nlines],0
          jz      short XtNotesSame
          call    XtBoxAll
          cmp     byte [MsgRows],0
          jnz     short XtNotesSame
          call    MesagesFrame
XtNotesSame:
          popad
          ret

; eax = KB/s, a point of the graph XT_ptser (0 read, 1 verify, 2 write)
XtPoint:
          pushad
          mov     [XT_ptv],eax
          mov     eax,[HDDKolichProxodov]
          mov     [XT_pti],eax
          mov     eax,[CounterHDDFastTest]
          mov     [XT_ptn],eax
          mov     ax,4
          call    XtRun
          popad
          ret

; May xt.c use the INT 13h extensions?
XtExt:
          mov     al,[Int13ExtResetByComLine]
          xor     al,1
          mov     [XT_ext],al
          ret

; ax = operation: hands xt.c the results so far, then runs it
XtFill:
          pushad
          push    ax
          sub     dl,dl
          smsw    ax
          test    al,1
          jz      short XtNotV86
          or      dl,1
XtNotV86:
          mov     al,[MultiTask]
          or      al,[WinPres]
          or      al,[WinNTPres]
          jz      short XtNotWindows
          or      dl,2
XtNotWindows:
          cmp     byte [FeatureFlagMMX],1
          jnz     short XtNotMMX
          or      dl,4
XtNotMMX:
          cmp     byte [CPUIDLevelSupport],1
          jb      short XtNoCPUID
          or      dl,8
XtNoCPUID:
          mov     [XT_flags],dl
          mov     ax,[NumRepCPUVendor]
          mov     [XT_vendor],ax
          mov     ax,[NumRepCPUModel]
          mov     [XT_model],ax
          mov     word [XT_mhz],Hastota
          mov     ax,[ClockRatio]
          mov     [XT_ratio],ax
          mov     word [XT_bench],NumCpuSpeedH
          mov     eax,[FeatureFlag]
          mov     [XT_feat],eax
          mov     word [XT_band],0
          cmp     dword [MSpeedIdx],0
          jz      short XtNoBand
          mov     word [XT_band],NumMemSpeed
XtNoBand:
          mov     word [XT_bios],NumBios
          mov     word [XT_date],NumBiosDate
          mov     word [XT_board],NumRepMainboard
          mov     ax,[ChipsetForRep]
          mov     [XT_chips],ax
          mov     ax,[NumRepOSver1]
          mov     [XT_os],ax
          mov     ax,[NumRepOSver2]
          mov     [XT_os+2],ax
          mov     ax,[NumRepOSver3]
          mov     [XT_os+4],ax
          mov     ax,[MemorySize]
          mov     [XT_mem],ax
          mov     ax,[CacheL1]
          mov     [XT_l1],ax
          mov     ax,[CacheL2]
          mov     [XT_l2],ax
          mov     ax,[CacheL3]
          mov     [XT_l3],ax
          mov     word [XT_memres],0
          cmp     byte [ErrConfig],1
          jz      short XtNoMemTest
          mov     word [XT_memres],ResCacheSpeedRepl
XtNoMemTest:
          mov     word [XT_memc],ResultsNew
          mov     al,[NumPCIStr]
          mov     [XT_pcin],al
          mov     byte [XT_pcilen],PCIDevLength
          mov     ax,[PCIDevRepSeg]
          mov     [XT_pciseg],ax
          mov     word [XT_spdseg],0
          cmp     byte [DisableSPDread],1
          jz      short XtNoSPD
          cmp     byte [SMBusHost],0
          jz      short XtNoSPD
          cmp     word [BaseAdrSMBus],0
          jz      short XtNoSPD
          mov     ax,[SPDDataSeg]
          mov     [XT_spdseg],ax
XtNoSPD:
          mov     al,[TestingHDDnumber]
          push    ax
          mov     al,[XT_drive]         ; the drive tested last
          and     al,7
          mov     [TestingHDDnumber],al
          mov     word [XT_name],0
          call    GetNameTestingHDD
          jc      short XtNoName
          mov     [XT_name],si
XtNoName:
          pop     ax
          mov     [TestingHDDnumber],al
          mov     si,HDDResBuff
          mov     al,17*4
          mov     ah,[XT_drive]
          and     ah,7
          mul     ah
          add     si,ax
          mov     [XT_hdres],si
          pop     ax
          call    XtRun
          popad
          ret

; The results as a QR code on the whole screen, until a key is pressed
ShowQR:
          mov     ax,2
          call    XtFill
          cmp     word [XT_nlines],0
          jz      short QRNotShown
          call    GetCh
          mov     ax,3
          jmp     XtRun
QRNotShown:
          call    ClearWindowMesages
          mov     si,MesQRLong
          jmp     ColorStr6x8


AddCommentsToReport:
          call    ClearWindowMesages2
          mov     word [CommentsCursorPos],0
          mov     si,NumCommentsBuf
          mov     byte [si],0x5f
          mov     byte [si+1],0
          cmp     byte [NumMaxChars],8
          jz      short DetectPrnFileName
          mov     si,MesComments
          call    ColorStr6x8
          jmp     PrnNumCommentsBuf
DetectPrnFileName:
          mov     si,MesFileName
          call    ColorStr6x8
PrnNumCommentsBuf:
          mov     si,NumCommentsBufPrn
          call    ColorStr6x8

AddCommentsLoop:
          call    GetCh
          cmp     al,0Dh
          jz      EndAddComments
          cmp     al,1Bh
          jz      EndAddComments
          cmp     al,8h
          jnz     GetCommentsSymbol

          cmp     word [CommentsCursorPos],0
          jbe     short AddCommentsLoop
          dec     word [CommentsCursorPos]
          mov     si,NumCommentsBuf
          add     si,[CommentsCursorPos]
          mov     [si],al
          mov     byte [si],0x5f
          mov     byte [si+1],32
          mov     byte [si+2],0
          jmp     short GoToPrnMesComments

GetCommentsSymbol:
          sub     bx,bx
          mov     bl,[NumMaxChars]
          cmp     [CommentsCursorPos],bx
          jae     short AddCommentsLoop
          cmp     al,0x20
          jb      short AddCommentsLoop

          mov     si,NumCommentsBuf
          add     si,[CommentsCursorPos]
          mov     [si],al
          mov     byte [si+1],0x5f
          mov     byte [si+2],0
          inc     word [CommentsCursorPos]

GoToPrnMesComments:
          cmp     byte [NumMaxChars],8
          jz      short DetectPrnFileName1
          mov     si,MesComments
          call    ColorStr6x8
          jmp     PrnNumCommentsBuf1
DetectPrnFileName1:
          mov     si,MesFileName
          call    ColorStr6x8
PrnNumCommentsBuf1:
          mov     si,NumCommentsBufPrn
          call    ColorStr6x8
          jmp     short AddCommentsLoop

EndAddComments:
          mov     [CommentsEndKey],al
          mov     si,NumCommentsBuf
          add     si,[CommentsCursorPos]
          mov     byte [si],0x20
          cmp     byte [NumMaxChars],8
          jz      short DetectPrnFileName2
          mov     si,MesComments
          call    ColorStr6x8
          jmp     PrnNumCommentsBuf2
DetectPrnFileName2:
          mov     si,MesFileName
          call    ColorStr6x8
PrnNumCommentsBuf2:
          mov     si,NumCommentsBufPrn
          call    ColorStr6x8
          call    ClearWindowMesages
          mov     si,MesPressC
          call    ColorStr6x8

          ret
; ENDP AddCommentsToReport

SEGMENT EndPrgSeg public class=ENDPRG align=256
                   db 'EndPrgSeg'

; entry point: ..start, at Start
