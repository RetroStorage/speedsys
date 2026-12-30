/* ISATEST: writes the raw timings behind SPEEDSYS's ISA clock to ISATEST.TXT,
 * for boards where it is wrong, and the settings of the PCI chips that lead to ISA and IDE.
 * It only reads, and changes nothing.
 *   wcl -ms -3 -zq -os isatest.c      (with ..\isa.h) */
#include <stdio.h>
#include <conio.h>
#include <i86.h>
typedef unsigned char u8; typedef unsigned short u16; typedef unsigned long u32;
static u32 r_isa, r_isard;
static void pit2(void) { _disable(); outp(0x43, 0x34); outp(0x40, 0); outp(0x40, 0); _enable(); }
static void pit3(void) { _disable(); outp(0x43, 0x36); outp(0x40, 0); outp(0x40, 0); _enable(); }
static u16 pit(void) { u16 c; outp(0x43, 0); c = (u16)inp(0x40); return (u16)(c | inp(0x40) << 8); }
#include "../isa.h"
static FILE *f;
static int card = -1;                               /* the first PCI device that is no bridge */
static void sweep(u16 port, int rd, int n, u16 step);
static void out32(u16 port, u32 v);
#pragma aux out32 = 0x66 0xC1 0xE2 0x10 0x66 0x0F 0xB7 0xC0 0x66 0x09 0xD0 0x89 0xCA 0x66 0xEF \
    parm [cx] [dx ax] modify [ax dx];               /* EAX = DX:AX; OUT CX,EAX */
static u32 in32(u16 port);
#pragma aux in32 = 0x66 0xED 0x66 0x89 0xC2 0x66 0xC1 0xEA 0x10 parm [dx] value [dx ax];
static u32 cfg(int d, int fn, int reg)
{
    u32 v; _disable(); out32(0xCF8, 0x80000000UL | (u32)d << 11 | (u32)fn << 8 | reg); v = in32(0xCFC); out32(0xCF8, 0); _enable();
    return v;
}
/* Reads of the host bridge's and the first PCI card's ID with a growing delay: do they show the PCI clock? */
static void pcisweep(int d)
{
    out32(0xCF8, 0x80000000UL | (u32)d << 11); fprintf(f, "\nPCI device %02X:", d); sweep(0xCFC, 1, 250, 1); out32(0xCF8, 0);
}
/* The settings of the host, ISA and IDE bridges on bus 0 */
static void chips(void)
{
    union REGS r; int d, fn, i; u32 id, c;
    r.w.ax = 0xB101; int86(0x1A, &r, &r);
    if (r.w.cflag & 1 || r.h.ah || !(r.h.al & 1)) { fprintf(f, "no PCI\n"); return; }
    for (d = 0; d < 32; d++) for (fn = 0; fn < 8; fn++) {
        id = cfg(d, fn, 0); if ((u16)id == 0xFFFF || !(u16)id) { if (!fn) break; continue; }
        c = cfg(d, fn, 8) >> 16; if (card < 0 && c >> 8 != 6 && !fn) card = d;
        if (c == 0x600 || c == 0x601 || c == 0x101 || c == 0x680) {
            fprintf(f, "PCI %02X-%d %04X:%04X class %04X", d, fn, (u16)id, (u16)(id >> 16), (u16)c);
            for (i = 0; i < 256; i += 4) { if (i % 32 == 0) fprintf(f, "\n  %02X:", i); fprintf(f, " %08lX", cfg(d, fn, i)); }
            fprintf(f, "\n");
        }
        if (!fn && !(cfg(d, 0, 12) & 0x800000UL) && id != 0x122E8086UL) break;     /* a PIIX may hide its IDE part */
    }
}
static void sweep(u16 port, int rd, int n, u16 step)
{
    static u32 t[256]; int i;
    pit2(); for (i = 0; i < n; i++) t[i] = bc_round(port, i * step, 0, rd); pit3();
    fprintf(f, "\nport %02X, %d reads, %u NOPs more each time, ns:", port, rd, step);
    for (i = 0; i < n; i++) { if (i % 10 == 0) fprintf(f, "\n %4u:", i * step); fprintf(f, " %5lu.%lu", t[i] / 100, t[i] / 10 % 10); }
    fprintf(f, "\n");
}
int main(void)
{
    static const u16 c[] = {8000, 9000, 10000, 12000, 12500, 13966, 15000, 18000, 24000};   /* 0.01 ns */
    static u32 a, b; u32 n; u16 t0, t1; int i, k;
    f = fopen("ISATEST.TXT", "w"); if (!f) { printf("Can't write ISATEST.TXT\n"); return 1; }
    printf("Timing the ISA bus...\n");
    fprintf(f, "ISATEST 2\n"); chips();
    pit2(); a = bc_round(0xED, 0, 0, 0); b = bc_round(0xED, 100, 0, 0); pit3();
    fprintf(f, "empty loop %lu.%02lu ns, NOP %lu.%02lu ns\n", a / 100, a % 100, (b - a) / 10000, (b - a) / 100 % 100);
    /* memory refresh: how long port 61h bit 4 takes to change 64 times */
    pit2(); _disable(); t0 = pit();
    for (i = 0, k = inp(0x61) & 16, n = 0; i < 64 && n < 60000UL; n++) if ((inp(0x61) & 16) != k) { k ^= 16; i++; }
    t1 = pit(); _enable(); pit3();
    fprintf(f, "refresh: %d changes in %u timer counts\n", i, (u16)(t0 - t1));
    for (k = 0; k < 3; k++) {
        isa_clock();
        fprintf(f, "\nrun %d: ISA clock %lu.%02lu ns, one read %lu ns; %d timings:", k + 1, r_isa / 100, r_isa % 100, r_isard, BC_N);
        for (i = 0; i < BC_N; i++) { if (i % 10 == 0) fprintf(f, "\n "); fprintf(f, " %5lu.%02lu", bc_t[i] / 100, bc_t[i] % 100); }
        fprintf(f, "\n misfit in 1/1000 (250 = none):");
        for (i = 0; i < sizeof c / sizeof *c; i++) fprintf(f, " %u.%02u ns %u,", c[i] / 100, c[i] % 100, bc_score(c[i]));
        if (r_isa) fprintf(f, " found %u", bc_score(r_isa));
        fprintf(f, "\n");
    }
    sweep(0xED, 1, 250, 4); sweep(0xED, 1, 100, 1); sweep(0xED, 1, 100, 24); sweep(0x3DA, 1, 250, 4); sweep(0xED, 2, 60, 2); sweep(0xED, 3, 20, 4);
    sweep(0x80, 1, 125, 8); sweep(0x61, 1, 60, 2);
    if (card >= 0) pcisweep(card);
    if (fclose(f)) { printf("Can't write ISATEST.TXT\n"); return 1; }
    printf("ISA clock found: %lu.%02lu ns. The timings are in ISATEST.TXT.\n", r_isa / 100, r_isa % 100);
    return 0;
}
