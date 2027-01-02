/* Additions to System Speed Test: ISA bus clock, ATA register, data and
 * command timing, more disk tests, and the results as a QR code.
 * SPEEDSYS is GPL, and so is this file. The bus clock method is from
 * VLBPIO's busclk.c (CC0).
 *
 * xt_main() is called from speedsys.asm with a far pointer to struct xt.
 * It has its own data segment; the stack is SPEEDSYS's (2 KB), so big
 * things are static. Compile with -zu (SS is not DS). */
#include <conio.h>
#include <i86.h>
#include <string.h>
/* DEBUG's code for the step that comes next: XtPost in speedsys.asm. Never with interrupts off or while timing */
extern void __far xt_post(unsigned short);
#pragma aux xt_post "_*" parm [ax] modify exact [ax];
#define POST(code, detail) xt_post((unsigned short)((unsigned short)(unsigned char)(detail) << 8 | (code)))
#include "xt.h"

#ifndef XTVER
#define XTVER "5.00"
#endif
#define XTBETA 0                                    /* a beta's number, 0 in a release */
/* QRURL goes before the results in the QR code: the address of the page that
 * reads them, for example "https://host.org/speedsys#". May be empty. */
#include "qrurl.h"            /* made by build.sh */

typedef unsigned char u8; typedef unsigned short u16; typedef unsigned long u32;
#define BIOSTICK (*(volatile u32 __far *)MK_FP(0x40, 0x6C))

static struct xt __far *X;
#define QR_FAR __far
#define QR_BUF ((u8 __far *)MK_FP(X->work, 0))
#include "qr.h"
static u32 r_isa, r_isard;                          /* 0.01 ns; ns */
static u8 r_isaest; static u32 r_pci, r_agp; static u8 r_pcest, r_agest;   /* 0.01 ns, 0 not known; worked out from the other */
static struct dres {
    int ata, w32;                                   /* ATA part done; 32-bit: 1 works, -1 not */
    u32 reg, data, d32, cmd;                        /* ns: a register, a word, a dword, a command */
    int disk;                                       /* INT 13h part done */
    u16 n[3]; u32 kb[3];                            /* sequential reads: sectors, KB/s */
    u32 iops, rkb;                                  /* random 4 KB reads: 0.1 per s, KB/s */
    u16 port; u8 slave;
} D, d_all[8];                                      /* the drive tested last; every drive, for the report */

/* ---- text ---- */
static char o_buf[400]; static int o_n;
static void o_c(int c) { if (o_n < sizeof o_buf - 1) o_buf[o_n++] = (char)c; o_buf[o_n] = 0; }
static void o_s(const char *s) { while (*s) o_c(*s++); }
static void o_u(u32 v)
{
    static char d[12]; int i = 0;
    do d[i++] = (char)('0' + v % 10); while (v /= 10);
    while (i) o_c(d[--i]);
}
static void o_f(u32 v, int dec)                     /* v with dec decimals */
{
    u32 p = 1; int i;
    for (i = 0; i < dec; i++) p *= 10;
    o_u(v / p); if (dec) o_c('.');
    for (v %= p; dec--; v %= p) { p /= 10; o_c((int)('0' + v / p)); }
}

static void o_mb(u32 kb) { o_f((kb * 10 + 512) / 1024, 1); }
static void o_kbs(u32 kb)                           /* a speed: above 9999 KB/s in MB/s */
{
    if (kb > 9999) { o_mb(kb); o_s(" MB/s"); } else { o_u(kb); o_s(" KB/s"); }
}

/* ---- screen and report lines ---- */
static int l_t, l_rep; static u8 l_slot;    /* the line's place in the boxes */
static void l_start(int rep) { X->nlines = 0; l_t = 0; X->text[0] = 0; l_rep = rep; }
#define T(c) X->text[l_t++] = (char)(c)
/* "label : o_buf" for a box on the screen, or as a line of the report */
static void line(const char *label)
{
    const char *s; int n;
    if (l_rep) {
        if (l_t + o_n + 48 < sizeof X->text) {
            T(13);
            for (s = label; *s; s++) T(*s);
            T(26); T(18); T(':'); T(' ');           /* 26: go to column */
            for (s = o_buf; *s; s++) T(*s);
            X->text[l_t] = 0;
        }
    } else if (l_t + o_n + 48 < sizeof X->text && X->nlines < 14) {
        X->line[X->nlines++] = (u16)(FP_OFF(X) + ((char __near *)X->text - (char __near *)X) + l_t);
        T(l_slot); T(13); T(23); T(3);
        for (s = label, n = 0; n < 13; n++) T(*s ? *s++ : ' ');
        T(':'); T(' '); T(31);
        for (s = o_buf; *s; s++) T(*s);
        T(0);
    }
    o_n = 0; o_buf[0] = 0;
}

/* ---- time ---- */
static void pit2(void) { _disable(); outp(0x43, 0x34); outp(0x40, 0); outp(0x40, 0); _enable(); }
static void pit3(void) { _disable(); outp(0x43, 0x36); outp(0x40, 0); outp(0x40, 0); _enable(); }
static u16 pit(void) { u16 c; outp(0x43, 0); c = (u16)inp(0x40); return (u16)(c | inp(0x40) << 8); }
/* Timer counts (838.1 ns) since midnight; the timer is in mode 2 */
static u32 now(void)
{
    u32 t; u16 c; int irq;
    _disable();
    c = pit();
    outp(0x20, 0x0A); irq = inp(0x20) & 1;          /* a tick not yet counted */
    t = BIOSTICK;
    if (irq && c > 0x8000) t++;
    _enable();
    return (t << 16) + (u16)(0 - c);
}
#define SEC 1193182UL
static u32 us(u32 counts) { return counts < 4000000UL ? counts * 838UL / 1000 : counts / 1000 * 838; }
static u32 kbs(u32 kb, u32 counts)                  /* KB/s */
{
    u32 m = us(counts) / 10;                        /* 10 us units */
    return m ? kb * 100000UL / m : 0;               /* kb up to 42000 */
}

#include "isa.h"

/* ---- ATA, on the ports ---- */
static u16 io; static u8 dh;
static u16 id0[256], id1[256];
static u8 alt(void) { return (u8)inp(io + 0x206); }
static int nbusy(void)                              /* 1: not busy, waits up to 2 s */
{
    u32 t = now();
    while (alt() & 0x80) if (now() - t > 2 * SEC) return 0;
    return 1;
}
static int drq(void)
{
    u32 t = now(); u8 s;
    for (;;) {
        s = alt();
        if (!(s & 0x80)) { if (s & 0x08) return 1; if (s & 0x21) return 0; }
        if (now() - t > SEC) return 0;
    }
}
static void d400(void) { alt(); alt(); alt(); alt(); }
static void insw_(u16 port, u16 n, u16 *p);
#pragma aux insw_ = "push es" "push ds" "pop es" "cld" "rep insw" "pop es" parm [dx] [cx] [di] modify exact [cx di];
static void insd_(u16 port, u16 n, u16 *p);
#pragma aux insd_ = "push es" "push ds" "pop es" "cld" "db 66h" "rep insw" "pop es" parm [dx] [cx] [di] modify exact [cx di];

/* One IDENTIFY; the data's timer counts, 0: failed */
static u16 identify(u16 *p, int wide)
{
    u16 a, b; int i;
    if (!nbusy()) return 0;
    outp(io + 6, dh); d400();
    if (!nbusy()) return 0;
    outp(io + 7, 0xEC); d400();
    if (!drq()) return 0;
    _disable(); a = pit();
    if (wide) insd_(io, 128, p); else insw_(io, 256, p);
    b = pit(); _enable();
    d400();
    for (i = 0; i < 512 && (alt() & 0x88) == 0x08; i++) inpw(io);   /* a 16-bit card gave only half */
    inp(io + 7);                                    /* clears the interrupt request */
    return i ? 0 : (u16)(a - b);
}
/* Words 128 up can change from one read to the next: caching cards keep counters there */
static int same(void) { int i; for (i = 0; i < 128; i++) if (id0[i] != id1[i]) return 0; return 1; }
/* The drive says it doesn't spin: a solid state drive, or a CF card by its signature */
static int still(void) { return id0[217] == 1 || id0[0] == 0x848A; }
/* The first 32 sectors, 8 at a time: the timer counts of the fastest one's data, 0 failed.
 * What a drive hands over is the same speed as for IDENTIFY, or faster: a sector comes out of its buffer */
static u16 sectors(int wide)
{
    u16 best = 0xFFFF, a, b; int i, k;
    if (!(id0[49] & 0x200)) return 0;               /* no LBA */
    for (k = 0; k < 4; k++) {
        if (!nbusy()) return 0;
        outp(io + 6, dh | 0x40); d400();
        if (!nbusy()) return 0;
        outp(io + 2, 8); outp(io + 3, k * 8); outp(io + 4, 0); outp(io + 5, 0);
        outp(io + 7, 0x20); d400();
        for (i = 0; i < 8; i++) {
            if (!drq()) return 0;
            _disable(); a = pit();
            if (wide) insd_(io, 128, id1); else insw_(io, 256, id1);
            b = pit(); _enable();
            d400();
            if ((u16)(a - b) < best) best = a - b;
        }
        if (!nbusy() || inp(io + 7) & 0x29) return 0;   /* fault, data left, error */
    }
    return best;
}
/* ns per transfer from the fastest of 8 reads, less the timer reads themselves */
static u32 port_ns(int wide)
{
    u16 best = 0xFFFF, c, o, a; int i;
    _disable(); a = pit(); o = (u16)(a - pit()); _enable();
    for (i = 0; i < 8; i++) {
        c = identify(id1, wide);
        if (!c || !same()) return 0;
        if (c < best) best = c;
    }
    if (still() && (c = sectors(wide)) != 0) best = c;
    best = best > o ? best - o : 1;
    return best * 83810UL / 100 / (wide ? 128 : 256);
}
static void ata_tests(void)
{
    u32 t, sum = 0; u16 a, b; int i, n = 0;
    D.ata = D.w32 = 0; D.reg = D.data = D.d32 = D.cmd = 0;
    if (!X->port) return;
    io = X->port; dh = X->slave ? 0xB0 : 0xA0;
    pit2();
    outp(io + 0x206, 0x0A);                         /* no interrupts from the drive */
    POST(0x60, 0);
    if (identify(id0, 0) && identify(id1, 0) && same()) {
        D.ata = 1;
        /* registers: 4096 reads of the status, less the loop */
        POST(0x61, 0);
        a = bc_run(io + 7, 128, 0, 0, 32); b = bc_run(io + 7, 128, 0, 0, 0);
        D.reg = (u32)(a - b) * 8381UL / 4096 / 10;
        POST(0x62, 0);
        D.data = port_ns(0);
        POST(0x63, 0);
        D.d32 = port_ns(1);
        D.w32 = D.d32 ? 1 : -1;
        if (D.w32 < 0) identify(id1, 0);             /* leaves the channel in step */
        /* command: CHECK POWER MODE moves no data and doesn't wake the drive */
        POST(0x64, 0);
        for (i = 0; i < 32; i++) {
            if (!nbusy()) break;
            t = now();
            outp(io + 7, 0xE5);
            alt();
            if (!nbusy()) break;
            sum += now() - t; n++;
            inp(io + 7);
        }
        if (n) D.cmd = sum * 838UL / n;
    }
    nbusy();
    outp(io + 0x206, 0x08);                         /* as the BIOS has it */
    inp(io + 7);
    pit3();
}
/* The fastest PIO mode whose cycle the measured one reaches, within 5 %; 0 for slower ones, too */
static int pio(u32 ns, int reg)
{
    static const u16 cd[5] = {600, 383, 240, 180, 120}, cr[5] = {600, 383, 330, 180, 120};
    const u16 *c = reg ? cr : cd; int m;
    for (m = 4; m > 0; m--) if (ns * 100 <= c[m] * 105UL) break;
    return m;
}
static void o_mode(u32 ns, int reg)
{
    o_s("~PIO "); o_c('0' + pio(ns, reg));
}
static void o_pio(u32 ns, int reg) { o_u(ns); o_s(" ns, "); o_mode(ns, reg); }

/* ---- the disk through INT 13h ---- */
static struct { u8 size, res; u16 n; u16 off, seg; u32 lo, hi; } dap;
static u8 i13(u16 ax, u16 cx, u16 dx, u16 seg, void *si);
#pragma aux i13 = "push es" "push bx" "mov es,bx" "xor bx,bx" "int 13h" "sti" "mov al,0" "adc al,0" "pop bx" "pop es" \
    parm [ax] [cx] [dx] [bx] [si] value [al] modify [ax cx dx si di];
static u32 rng = 1;
static int rd13(u32 lba, u16 n)                     /* 0: OK */
{
    u16 s, h, c; u32 t;
    if (X->ext) {
        dap.size = 16; dap.res = 0; dap.n = n; dap.off = 0; dap.seg = X->work; dap.lo = lba; dap.hi = 0;
        return i13(0x4200, 0, X->drive, X->work, &dap);
    }
    s = (u16)(lba % X->sects); t = lba / X->sects; h = (u16)(t % X->heads); c = (u16)(t / X->heads);
    return i13(0x0200 | n, c << 8 | (c >> 2 & 0xC0) | (s + 1), h << 8 | X->drive, X->work, 0);
}
static void disk_tests(void)
{
    u32 total = X->tracks * X->heads * X->sects, lba, t, kb, ms; u16 spt = (u16)X->sects, n; int i, k, err;
    D.disk = 0; D.iops = D.rkb = 0;
    for (i = 0; i < 3; i++) D.kb[i] = D.n[i] = 0;
    if (total < 20000 || !spt) return;
    pit2();
    for (i = 0; i < 3; i++) {
        n = i == 0 ? 1 : i == 1 ? 8 : spt < 63 ? spt : 63;
        lba = total / 4 * (i + 1) / 2; lba -= lba % spt;
        rd13(lba, 1); lba += spt; kb = 0; err = 0;
        t = now();                                  /* up to 512 KB or 1.5 s */
        for (k = 0; (u32)k * n < 1024 && now() - t < SEC * 3 / 2; k++) {
            if (lba % spt + n > spt) lba += spt - lba % spt;
            if (rd13(lba, n)) { err = 1; break; }
            lba += n;
        }
        t = now() - t;
        D.n[i] = n; D.kb[i] = err || !k ? 0 : kbs((u32)k * n / 2, t);
    }
    err = 0; t = now();
    for (k = 0; k < 200 && now() - t < SEC * 3; k++) {
        rng = rng * 1664525UL + 1013904223UL;
        lba = ((rng >> 16) * (total >> 16)) + ((rng >> 16) * (total & 0xFFFF) >> 16);
        if (lba > total - 16) lba = 0;
        if (spt >= 8 && lba % spt + 8 > spt) lba -= 8;
        if (rd13(lba, 8)) { err = 1; break; }
    }
    ms = us(now() - t) / 100;                       /* 0.1 ms */
    if (!err && k && ms) { D.iops = (u32)k * 100000UL / ms; D.rkb = (u32)k * 40000UL / ms; }
    D.disk = 1;
    pit3();
}

/* ---- the CPU ---- */
void __far __cdecl a_cpuid(u32 l, u32 sub, u32 __far *r);
int  __far __cdecl a_rdmsr(u32 n, u32 __far *r);
u32  __far __cdecl a_cr0(void);
int  __far __cdecl a_v86(void);
int  __far __cdecl a_et(void);
int  __far __cdecl a_ne(void);
int  __far __cdecl a_fpuin(void);
int  __far __cdecl a_nexgen(void);
int  __far __cdecl a_div52(void);
int  __far __cdecl a_tr4(void);
void __far __cdecl a_adds(u16 rounds, int half);
int  __far __cdecl a_fdiv(void);
int  __far __cdecl a_cyr(int index);
void __far __cdecl a_cyw(int index, int value);
void __far __cdecl a_walk(u16 rounds, u32 pos, u32 mask, u32 step, u32 flip, int mode);
void __far __cdecl a_base(u32 address);
#include "cpu.h"
#include "mbcache.h"

/* ---- output ---- */
static void o_isa(void) { if (r_isaest) o_c('~'); o_f(isa_mhz(r_isa), 2); o_s(" MHz ("); o_u((r_isa + 50) / 100); o_s(" ns)"); }
/* A bus that isn't there has no line, and none if PCI or AGP gave no clock */
static void o_clk(u32 c, int est) { if (est) o_c('~'); o_f(isa_mhz(c), 2); }
static void bus_lines(void)
{
    if (r_isa) { o_isa(); if (r_isaest) o_s(", as the chipset is set"); line("ISA bus clock"); }
    else if (r_isard) { o_s("not measured, read "); o_u(r_isard); o_s(" ns"); line("ISA bus clock"); }
    if (r_pci) { o_clk(r_pci, r_pcest); o_s(" MHz"); line("PCI bus clock"); }
    if (r_agp) { o_clk(r_agp, r_agest); o_s(" MHz"); line("AGP bus clock"); }
}
static void o_ns(u32 v) { if (v < 100) o_f(v, 1); else o_u((v + 5) / 10); }
static void o_mb_cache(void)
{
    if (m_kb) {
        o_u(m_kb); o_s(m_mode == 2 ? "KB WB (" : m_mode ? "KB WT (" : "KB (");
        o_ns(m_mb); o_s("ns/"); o_ns(m_ram); o_s("ns)");        /* cache/memory */
    } else { o_s("not found ("); o_ns(m_ram); o_s("ns/"); o_ns(m_ram); o_s("ns)"); }
}
static void mb_line(void) { if (m_ok) { o_mb_cache(); line("MB Cache"); } }
static void emu_line(void);
static void emu_id(void); static u8 emu_no;
static void slow_lines(void);
/* An EISA board says so at the end of its BIOS. The checks for old chipsets and VL-bus chips are not for it: its
 * ports from 400h up, which an ISA board doesn't have, belong to the board and, slot by slot, to the cards */
static int eisa(void) { return *(u32 __far *)MK_FP(0xF000, 0xFFD9) == 0x41534945UL; }
/* The board's ID: three letters of 5 bits, the highest bit 0, then four hex digits. Only read. The spec has
 * FFh written to the first port before, to see if a slot is empty; for the board that isn't needed */
static void eisa_line(void)
{
    static const char hex[] = "0123456789ABCDEF"; u8 id[4]; u16 w; int i;
    if (!eisa()) return;
    for (i = 0; i < 4; i++) id[i] = (u8)inp(0xC80 + i);
    w = (u16)id[0] << 8 | id[1];
    for (i = 10; i >= 0; i -= 5) if (!(w >> i & 31) || (w >> i & 31) > 26) return;
    if (w & 0x8000) return;
    for (i = 10; i >= 0; i -= 5) o_c(64 + (w >> i & 31));     /* 1 is A */
    for (i = 2; i < 4; i++) { o_c(hex[id[i] >> 4]); o_c(hex[id[i] & 15]); }
    line("EISA board ID");
}
static void note_lines(void)
{
    l_slot = SL_EISA; eisa_line();
    l_slot = SL_EMU; emu_line();
    l_slot = SL_BUGS;
    if (X->c_bugs) { o_s(X->c_bugs & 1 ? "FDIV, F00F" : "F00F"); line("CPU bugs"); }
    l_slot = SL_MGR;
    if (c_v86) { o_s("V86 mode, may slow the tests"); line("Memory manager"); }
}
static void ctrl_line(void);
static void sys_lines(void) { bus_lines(); mb_line(); ctrl_line(); note_lines(); }
static void disk_lines(void)
{
    int i;
    if (D.ata) {
        o_pio(D.reg, 1); line("ATA registers");
        if (D.data) { o_pio(D.data, 0); o_s(", "); o_kbs(1953125UL / D.data); } else o_s("not readable");
        line("ATA 16-bit raw");
        if (D.w32 > 0) { o_u(D.d32); o_s(" ns, "); o_kbs(3906250UL / D.d32); } else o_s("not supported");
        line("ATA 32-bit raw");
        if (D.cmd) { o_f(D.cmd / 100, 1); o_s(" us"); line("ATA commands"); }
    }
    else if (D.port) { o_s("none, no steady answer to IDENTIFY"); line("ATA timing"); }
    if (D.disk) {
        int big = D.kb[0] > 9999 || D.kb[1] > 9999 || D.kb[2] > 9999;
        for (i = 0; i < 3; i++) { if (i) o_s(" / "); if (!D.kb[i]) o_s("error"); else if (big) o_mb(D.kb[i]); else o_u(D.kb[i]); }
        o_s(big ? " MB/s" : " KB/s");
        line(D.n[2] == 63 ? "Read 1/8/63 sect." : "Read 1/8/max sect");
        if (D.iops) { o_f(D.iops, 1); o_s(" per s, "); o_kbs(D.rkb); line("Random 4 KB reads"); }
    }
}
#include "rom.h"
static u8 ch_odd[8][2], ch_nodd;                    /* see chip.h */
static u8 vl_id;                                    /* the VL-bus IDE controller; see vlb.h */
/* What the box at the top shows of these tests: empty if there is nothing to show */
static void take(char __far *to, int max) { int i; for (i = 0; i < max - 1 && o_buf[i]; i++) to[i] = o_buf[i]; to[i] = 0; o_clear(); }
static void bus_text(void)                          /* "ISA/PCI/AGP  : 8.33 / 33.33 / 66.66 MHz" */
{
    static const char *const name[3] = {"ISA", "PCI", "AGP"}; static u32 c[3]; static u8 est[3]; int i, n = 0;
    c[0] = r_isa; c[1] = r_pci; c[2] = r_agp; est[0] = r_isaest; est[1] = r_pcest; est[2] = r_agest;
    if (!r_isa && !r_pci && !r_agp) return;
    o_c(13); o_c(23); o_c(3);
    for (i = 0; i < 3; i++) if (c[i]) { if (n++) o_c('/'); o_s(name[i]); }
    o_s(n == 1 ? " bus clock" : n == 2 ? " bus  " : "  "); o_s(": "); o_c(31);
    if (n == 1 && r_isa) { o_isa(); return; }
    for (i = n = 0; i < 3; i++) if (c[i]) { if (n++) o_s(" / "); o_clk(c[i], est[i]); }
    o_s(" MHz");
}
static void box_text(void)
{
    bus_text();
    take(X->isa, sizeof X->isa);
    if (m_ok) o_mb_cache();
    take(X->mb, sizeof X->mb);
}
/* A line in the drive's window, in the columns of those above it: the number ends at
 * column 85, then the unit. 31 is speedsys.asm's half space, 30 undoes those before */
static void hd_line(int row, const char *label)
{
    const char *s; int n;
    if (l_t + o_n + 48 >= sizeof X->text || X->nlines >= 14) { o_clear(); return; }
    X->line[X->nlines++] = (u16)(FP_OFF(X) + ((char __near *)X->text - (char __near *)X) + l_t);
    T(17); T(11); T(22); T(53); T(row); T(18);
    for (s = label; *s; s++) T(*s);
    T(23); T(76); T(':'); T(23); T(79); T(30); T(31);
    for (n = 0; o_buf[n] && o_buf[n] != ' '; n++) ;
    for (; n < 6; n++) T(' ');
    for (s = o_buf; *s; s++) { T(*s); if (*s == ' ') T(31); }
    T(0);
    o_clear();
}
static void ata_lines(void)
{
    int row = X->hrow;
    if (!D.ata || !row) return;
    o_u(D.reg); o_s(" ns"); hd_line(row++, "ATA registers");
    if (D.cmd) { o_f(D.cmd / 100, 1); o_s(" us"); hd_line(row++, "ATA commands"); }
    if (D.data) o_kbs(1953125UL / D.data); else o_s("NA");      /* the PIO modes are in the report */
    hd_line(row++, "ATA 16-bit raw");
    if (D.data) { if (D.w32 > 0) o_kbs(3906250UL / D.d32); else o_s("NA"); hd_line(row, "ATA 32-bit raw"); }
}
/* The boxes' lines from here: the notes and the ROMs */
static u8 emu_was;
static void lines(void) { l_start(0); note_lines(); rom_lines(); emu_was = emu_no; }
static void lines_again(void) { emu_id(); if (emu_was != emu_no) lines(); else l_start(0); }

/* The report's part about these tests, in pieces: nlines is which one, and
 * then the next. Empty text: that was all. Piece 0 the machine,
 * 1 the ROMs, 2 to 9 a drive, then the QR code's text */
static void code_text(int piece);
static void vga_lines(void);
static void report(void)
{
    static struct dres now; static const char hex[] = "0123456789ABCDEF"; static const char *const st[] = {"", " WT", " WB", " off"};
    u16 part = X->nlines; const char *s; int i;
    l_start(1);
    if (!part) {
        if (X->ratio) { o_f(X->ratio / 10, 1); if (X->c_est) o_s(" (worked out from the clock speed)"); line("CPU multiplier"); }
        if (X->l1kb) { o_u(X->l1kb); o_s(" KB"); o_s(st[X->c_l1st & 3]); line("CPU L1 cache"); }
        if (X->c_dirok) {
            o_s("DIR0 "); o_c(hex[X->c_dir0 >> 4]); o_c(hex[X->c_dir0 & 15]);
            o_s("h, DIR1 "); o_c(hex[X->c_dir1 >> 4]); o_c(hex[X->c_dir1 & 15]); o_c('h'); line("Cyrix ID");
        }
        sys_lines();
        if (ch_nodd) {                              /* to add this chip to chip.h */
            for (i = 0; i < ch_nodd; i++) { if (i) o_c(' '); o_c(hex[ch_odd[i][0] >> 4]); o_c(hex[ch_odd[i][0] & 15]); o_c('='); o_c(hex[ch_odd[i][1] >> 4]); o_c(hex[ch_odd[i][1] & 15]); }
            line("More OPTi regs.");
        }
        slow_lines();
        if (r_isa) { o_u(r_isard); o_s(" ns"); line("ISA 8-bit read"); }
        if (m_ok && m_kb) {
            o_s("L1 "); o_ns(m_l1); o_s(" ns, MB Cache "); o_ns(m_mb); o_s(" ns, RAM "); o_ns(m_ram); o_s(" ns"); line("Random access");
            o_s("+"); o_ns(m_in); o_s(" ns in MB Cache, +"); o_ns(m_out); o_s(" ns in RAM"); line("Writing back");
        }
        X->nlines = 1;
        return;
    }
    if (part == 1) { vga_lines(); rom_report(); X->nlines = 2; return; }
    if (part < 2) part = 2;
    while (part <= 9 && !d_all[part - 2].ata && !d_all[part - 2].disk) part++;
    if (part > 9) { code_text(part - 10); X->nlines = part + 1; return; }
    now = D; D = d_all[part - 2];
    T(13); T(13);
    for (s = "Hard drive "; *s; s++) T(*s);
    T('0' + part - 2);
    if (D.port) {
        for (s = " (port "; *s; s++) T(*s);
        for (i = 8; i >= 0; i -= 4) T(hex[D.port >> i & 15]);
        for (s = D.slave ? "h, slave)" : "h, master)"; *s; s++) T(*s);
    }
    X->text[l_t] = 0;
    disk_lines();
    D = now; X->nlines = part + 1;
}

#include "emu.h"
#include "pack.h"
struct rg { u16 ax, bx, cx, dx, si, di, ds, es, fl; };
void __far __cdecl a_int(int no, struct rg __far *r);     /* xta.asm */
#include "chip.h"
static int micro_channel(void)
{
    static struct rg r;
    r.ax = 0xC000; a_int(0x15, &r);
    return !(r.fl & 1) && !(r.ax >> 8) && *(u8 __far *)MK_FP(r.es, r.bx + 5) & 2;
}
static void chip_id(void)
{
    int pci = X->chip[0];
    X->chip[0] = 0;
    if (X->noprobe || a_v86() || pci && c_fam > 4) return;        /* a Pentium's chipset is a PCI device */
    if (micro_channel() || eisa()) return;
    chip_find(pci, X->chip);
}
#include "pci.h"
#include "vga.h"
#include "vlb.h"
#include "match.h"
#include "ctrl.h"
#include "memspeed.h"
#include "memmap.h"

void __far __loadds __cdecl xt_main(struct xt __far *p)
{
    X = p;
    switch (p->op) {
    case XT_ISA:  POST(0x30, 0); isa_clock(); POST(0x31, 0); bus_clocks(); POST(0x32, 0); mb_cache(); POST(0x33, 0); rom_scan(); if (!X->noprobe) vlb_id(); POST(0x35, 0); box_text(); break;
    case XT_SHOW: lines(); break;
    case XT_AGAIN: lines_again(); break;
    case XT_DISK: ata_tests(); POST(0x65, 0); disk_tests(); POST(0x66, 0); D.port = X->port; D.slave = X->slave; d_all[X->drive & 7] = D; l_start(0); ata_lines(); break;
    case XT_REP:  report(); break;
    case XT_READ: read_check(); break;
    case XT_QR:    qr_show(); break;
    case XT_QROFF: qr_off(); break;
    case XT_POINT: g_point(); break;
    case XT_CLEAR: g_clear(); break;
    case XT_CPU:   cpu_id(); break;
    case XT_CHIP:  POST(0x47, 0); chip_id(); break;
    case XT_CTRL:  ctrl_all(); break;
    case XT_LABEL: ctrl_label(); break;
    case XT_MATCH: drv_match(); break;
    case XT_MEM:   mem_map(); break;
    case XT_VGA:   vga_tests(); vga_text(); take(X->vga, sizeof X->vga); break;
    case XT_RATIO: cpu_ratio(); break;
    }
}
