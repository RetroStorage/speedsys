/* ISATEST: writes the raw timings behind SPEEDSYS's ISA clock to ISATEST.TXT,
 * for boards where it is wrong. It only reads ports and changes nothing.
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
static void sweep(u16 port, int rd, int n, u16 step)
{
    static u32 t[128]; int i;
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
    fprintf(f, "ISATEST 1\n");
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
    sweep(0xED, 1, 128, 1); sweep(0xED, 1, 60, 4); sweep(0xED, 2, 60, 2); sweep(0xED, 3, 20, 4);
    sweep(0x80, 1, 60, 2); sweep(0x61, 1, 60, 2);
    if (fclose(f)) { printf("Can't write ISATEST.TXT\n"); return 1; }
    printf("ISA clock found: %lu.%02lu ns. The timings are in ISATEST.TXT.\n", r_isa / 100, r_isa % 100);
    return 0;
}
