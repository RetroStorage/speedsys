#ifndef POST
#define POST(code, detail)          /* the tests have no DEBUG option */
#endif
/* The block SPEEDSYS shares with xt.c. xtdata.inc lays out the same block:
 * change both together. Offsets are into SPEEDSYS's data segment. */
#pragma pack(push, 1)
struct xt {
    unsigned short op;              /* what to do: XT_ISA... */
    unsigned short work;            /* segment of the 64 KB disk buffer */
    unsigned char  drive;           /* BIOS drive number, 80h.. */
    unsigned char  ext;             /* 1: use the INT 13h extensions */
    unsigned long  heads, sects, tracks;
    unsigned short port;            /* command block base, 0: not on an IDE port */
    unsigned char  slave;
    unsigned char  row;             /* first screen row that is free */
    unsigned char  flags;           /* bit 0 V86 mode, 1 Windows, 2 MMX, 3 CPUID */
    /* for the QR code */
    unsigned short s_vendor, s_model, s_mhz, ratio, s_bench, s_band;    /* strings, 0: none */
    unsigned short s_bios, s_date, s_board, s_chipset, s_os[3], s_drive;
    unsigned long  feature;
    unsigned short memmb, l1kb, l2kb, l3kb;
    unsigned short hdres;           /* the drive's entry in HDDResBuff */
    unsigned short memres, memcache;        /* ResCacheSpeedRepl, ResultsNew */
    unsigned short pciseg;          /* the PCI device list, 0: none */
    unsigned char  pcin, pcilen;    /* devices, bytes for each */
    unsigned short spdseg;          /* 8 x 256 bytes of SPD data, 0: none */
    /* a graph point */
    unsigned char  pt_ser;          /* 0 read, 1 verify, 2 write, 3 track to track */
    unsigned long  pt_i, pt_n, pt_v;        /* number, of how many, KB/s */
    /* the CPU: in */
    unsigned char  c_class;         /* 3 or 4; bit 7 CPUID, 6 FPU */
    unsigned long  c_feat, c_divt;  /* CPUID's features; CpuSpeed's time for DIV */
    /* in and out */
    unsigned long  c_mhz;           /* 0.01 MHz; from XT_CPU: 0 unless measured */
    /* out: 0 or empty is unknown, SPEEDSYS then goes by its own detection */
    unsigned long  c_div;           /* DIV time x MHz, for DevMHZ */
    unsigned short c_ratio, c_l1, c_l2, c_l3;       /* multiplier x 100; KB */
    unsigned char  c_est;           /* the multiplier is the usual one for this speed */
    unsigned char  c_l1st;          /* L1: 1 write-through, 2 write-back, 3 off */
    unsigned char  c_bugs;          /* bit 0 FDIV, 1 F00F */
    unsigned char  c_dirok, c_dir0, c_dir1;         /* Cyrix's ID registers */
    char c_name[34], c_code[24];
    unsigned short nlines;          /* out: lines for the screen; XT_QR: 0 didn't fit */
    unsigned short line[14];
    char text[1200];                /* the screen lines */
    char chip[56];                  /* XT_CHIP: in, chip[0]: 1 a PCI bus; out, the chipset */
    char isa[64], mb[32], ide[34];  /* out, the values for the screen; empty: no line. isa: the whole line */
    char vga[128];                  /* out, the same: the lines of vga.h's tests */
    unsigned long mem[6][70];       /* from the memory graph: 7 sizes between each two of memres, 0 not measured */
    unsigned char hrow;             /* XT_DISK: the first free row in the drive's window */
    unsigned short s_drives;        /* 8 offsets: the names of the ATA drives; see emu.h */
    /* the memory test's window: memmap.h */
    unsigned char  m_what, m_step;  /* in: what to do; which step, from 0 */
    unsigned long  m_loop;          /* in: which pass of an endless test, or 0 */
    unsigned long  m_base, m_total, m_left, m_sum;  /* in: first address; dwords in all, still to do; their sum */
    unsigned char  m_more, m_bad;   /* out: more boxes to draw; a fault was found */
    struct { unsigned short x, y, w, h; unsigned char col; } m_box[2];      /* out: boxes to draw, w 0: none */
    /* XT_CTRL, the storage box: DR_MAX places, BIOS drives 0-7 and then the ports' devices */
    unsigned short dport[16];       /* in: the port of each, 0 not known, FFFFh no drive there */
    unsigned char  nctl, order[24]; /* out: controllers; what to print, controllers as SL_CTL + number, FFh ends it */
    char ctl[6][34];                /* out: like ide, for each controller */
    /* XT_MATCH; ext is 0 if the INT 13h extensions are not to be used */
    unsigned short aport[4];        /* in: the four IDE ports, 0 none */
    unsigned long  asize[8];        /* in: sectors of the ATA drives on them */
    unsigned long  v_kb, v_kbs;     /* video memory, KB, and its speed as the box has it, KB/s; 0 not known */
    unsigned short s_oem, boxes;    /* the video BIOS's name; BoxPtr, the boxes' lines by slot */
    unsigned char  match;           /* out: which of the eight is BIOS drive `drive', FFh not known */
    unsigned short s_pnp, s_pname, s_pcards;        /* ISA Plug and Play, see ctrl.h: 8 storage devices of 8 bytes; offsets of the cards' names; how many cards */
    unsigned short sata;            /* in, XT_LABEL: a bit for each controller whose name says SATA */
    char hba[6][20];                /* out: "IDE HBA1     : " for the screen */
    unsigned char  noprobe;         /* in: NC on the command line: leave Cyrix's and the chipset's registers alone */
    char vname[32];                 /* out, XT_ISA: the video card's name in its BIOS; see vid.h */
};
#pragma pack(pop)
#define XT_ISA   0                  /* ISA clock and mainboard cache; needs memmb, l1kb-l3kb, 4 GB limits */
#define XT_DISK  1
#define XT_QR    2                  /* show the QR code */
#define XT_QROFF 3                  /* back to the normal screen */
#define XT_POINT 4
#define XT_CLEAR 5                  /* forget the graph points */
#define XT_CPU   6                  /* which CPU */
#define XT_RATIO 7                  /* its multiplier, for c_mhz */
#define XT_SHOW  8                  /* the notes and ROMs for the boxes: each line's slot, then its text */
#define XT_AGAIN 15                 /* the same, but only if the emulator is another now */
#define XT_MATCH 16                 /* which ATA drive a BIOS drive is; needs drive, ext, aport, asize: see match.h */
#define XT_REP   9                  /* text for the report, a piece at a time; see report() */
#define XT_READ  10                 /* checks the linear read speed; see read_check() */
#define XT_LABEL 17                 /* the controllers' labels, once ctl has their names */
#define XT_CTRL  12                 /* the drives' controllers; needs dport, hrow: see ctrl.h */
/* The boxes on the left: a slot for each line, see XtBoxAll in speedsys.asm */
#define SL_BUGS  7
#define SL_EMU   12
#define SL_MGR   16
#define SL_EISA  17
#define SL_DRV   28
#define SL_CTL   44
#define SL_ROM   52                 /* to 59 */
#define DR_MAX   16
#define XT_MEM   13                 /* the memory test's window; see memmap.h */
#define XT_VGA   14                 /* video memory's speed; changes the video mode, see vga.h */
#define XT_CHIP  11                 /* the chipset of a board from before PCI */
