/* Runs ../isa.h's search for a bus clock with made-up timings: ISA, then PCI and AGP as ../pci.h does */
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
typedef unsigned char u8; typedef unsigned short u16; typedef unsigned long u32;
#define __far
#define _disable()
#define _enable()
static u32 r_isa, r_isard;
static u16 pit(void) { return 0; }
static void pit2(void) {}
static void pit3(void) {}
#define BC_MODEL
static double edge(double t, double c);
static double w_nop, w_isa, w_ref; static int w_read, w_rec;    /* ns; ISA clocks for a read and for the wait after it */
/* isa_clock()'s reads: a cycle starts on a bus clock edge, and not before the last one's wait is over */
static u32 bc_round(u16 port, u16 nops, int clc, int rd)
{
    double d = 20 + (nops + clc * 2) * w_nop, t = 0, a = 0, free = 0; int i;
    if (!rd) return (u32)(d * 100);
    for (i = 0; i < 2148; i++) {
        if (i == 100) a = t;
        t += d; if (t < free) t = free;
        t = edge(t, w_isa) + w_read * w_isa; free = t + w_rec * w_isa;
    }
    return (u32)((int)((t - a) * (1 + w_ref) / 838.1 + (rand() % 3 - 1) * .5) * 838.1 / 2048 * 100);
}
#include "../isa.h"
/* PCI or AGP, clock by clock: the CPU asks on an edge of its own bus, the cycle starts on the next edge of
 * the slot's bus and takes some of its clocks, the CPU goes on at an edge of its own. ns; bus 0: answers at once */
static double edge(double t, double c) { return c ? ceil(t / c - 1e-6) * c : t; }
static void slot(double cpu, double fsb, double bus, int clocks, double loop, u16 want)
{
    double nop = cpu / 2, t, a; int k, i, step;             /* two NOPs a clock */
    if (nop < .15) nop = .15;
    step = (int)((want / 100.0 + nop - .01) / nop); if (step < 1) step = 1; if (step > 50) step = 50;
    for (k = 0; k < BC_N; k++) {
        for (t = a = 0, i = 0; i < 2148; i++) {
            if (i == 100) a = t;
            t = edge(t + loop + k / 2 * step * nop + (k & 1) * cpu, cpu);
            t = edge(t, fsb); t = edge(t, bus) + (bus ? clocks * bus : 60); t = edge(t, fsb);
        }
        bc_t[k] = (u32)((int)((t - a) / 838.1 + (rand() % 3 - 1) * .5) * 838.1 / 2048 * 100);
    }
}
static int slots(void)
{
    /* CPU clock, its bus, the slot's, ns; its clocks for a read; AGP?; is it to be found? */
    static const struct { const char *name; double cpu, fsb, bus; int clocks, agp, want; } s[] = {
        {"486-66, PCI 33", 15, 30, 30, 8, 0, 1}, {"Am5x86-160, PCI 40", 6.25, 25, 25, 8, 0, 1}, {"Pentium 75, PCI 25", 13.3333, 20, 40, 8, 0, 1},
        {"Pentium 90, PCI 30", 11.1111, 16.6667, 33.3333, 8, 0, 1}, {"Pentium 100, PCI 33", 10, 15, 30, 8, 0, 1}, {"M II 75x3, PCI 37.5", 4.4444, 13.3333, 26.6667, 7, 0, 1},
        {"K6-2 100x5, PCI 33", 2, 10, 30, 9, 0, 1}, {"K6-2 100x5, AGP", 2, 10, 15, 8, 1, 1}, {"PII 66x4, AGP", 3.75, 15, 15, 8, 1, 1},
        {"PIII 133x7, PCI 33", 1.0714, 7.5, 30, 8, 0, 1}, {"PIII 133x7, AGP", 1.0714, 7.5, 15, 8, 1, 1}, {"Athlon XP 2 GHz, PCI", .5, 6, 30, 8, 0, 1},
        {"Athlon XP 2 GHz, AGP", .5, 6, 15, 8, 1, 1}, {"P4 3 GHz, PCI", .3333, 5, 30, 8, 0, 1}, {"BX 112 MHz, PCI 37", 2, 8.9286, 26.7857, 8, 0, 1},
        {"inside the chipset", 1, 7.5, 15, 8, 0, 0}, {"no clock, 100 MHz bus", 1, 10, 0, 0, 0, 0}, {"no clock, 133 MHz bus", 1, 7.5, 0, 0, 1, 0}, {"no clock at all", .5, 0, 0, 0, 0, 0}};
    int i, ok, bad = 0, n = sizeof s / sizeof *s; u32 g;
    for (i = 0; i < n; i++) {
        slot(s[i].cpu, s[i].fsb, s[i].bus, s[i].clocks, 20, s[i].agp ? 300 : 600);
        g = s[i].agp ? bc_clock(2300, 450) : bc_clock(5200, 900);
        if (s[i].agp ? g < 1110 || g > 2100 : g < 2350 || g > 4650) g = 0;
        ok = s[i].want ? fabs(g / 100.0 - s[i].bus) < s[i].bus * .015 : !g;
        if (!ok) bad++;
        printf("%-5s %-24s %5.2f ns, found %lu.%02lu\n", ok ? "ok" : "WRONG", s[i].name, s[i].bus, g / 100, g % 100);
    }
    return bad;
}
/* All of isa_clock(), with an I/O recovery wait */
static int waits(void)
{
    static const struct { double nop, isa; int read, rec, want; } w[] = {
        {3.33, 119.8, 6, 8, 1}, {3.33, 119.8, 6, 4, 1}, {3.33, 119.8, 6, 3, 1}, {3.33, 159.7, 6, 4, 1}, {3.33, 159.7, 6, 8, 1}, {6.65, 119.8, 6, 8, 1}, {15, 125, 6, 8, 1},
        {3.33, 119.8, 6, 0, 1}, {1.5, 120, 6, 8, 1}, {1, 120, 6, 8, 1}, {1, 120, 6, 1, 1}, {.5, 120, 6, 0, 1}, {3.33, 0, 0, 0, 0}, {.5, 0, 0, 0, 0}};
    int i, r, ok, bad = 0, n = sizeof w / sizeof *w; double m;
    for (i = 0; i < n; i++) for (r = 0; r <= 2; r++) {
        w_nop = w[i].nop; w_isa = w[i].isa; w_read = w[i].read; w_rec = w[i].rec; w_ref = r / 100.0;
        isa_clock(); m = r_isa / 100.0;
        ok = w[i].want ? fabs(m - w_isa) < w_isa * .025 : !r_isa;
        if (!ok) bad++;
        printf("%-5s ISA %6.2f ns, wait of %d clocks, NOP %.2f ns, refresh %d%%: found %.2f, read %lu ns\n", ok ? "ok" : "WRONG", w_isa, w_rec, w_nop, r, m, r_isard);
    }
    return bad;
}
int main(void)
{
    /* CPU bus MHz x 100, divisor; ISA clocks for a read; CPU clock, ns x 100 */
    static const struct { u32 bus; int div, read; u32 cpu; } m[] = {
        {3325, 6, 6, 752}, {3325, 4, 6, 752}, {3325, 3, 6, 752}, {3325, 5, 8, 1500}, {4000, 5, 6, 2500}, {4000, 4, 6, 833},
        {4000, 6, 11, 833}, {2500, 3, 6, 1000}, {5000, 6, 6, 1000}, {6000, 8, 6, 833}, {6600, 8, 6, 500}, {3325, 2, 6, 752}, {3325, 1, 0, 752}};
    int i, k, n = sizeof m / sizeof *m, bad = 0, ref;
    for (i = 0; i < n; i++) for (ref = 0; ref <= 2; ref++) {            /* memory refresh takes 0, 1, 2 % */
        double c = 1e5 * m[i].div / m[i].bus * 100 / 100, t, nop = m[i].cpu / 100.0, step; u32 want, got; int ok;
        c = 1e5 / m[i].bus * m[i].div;                                  /* ns */
        step = (int)((25 + nop - .01) / nop); if (step > 50) step = 50;
        for (k = 0; k < BC_N; k++) {
            t = 60 + (k / 2 * step + (k & 1) * 2) * nop;
            t = ((int)((t + m[i].read * c) / c) + 1) * c * (1 + ref / 100.0);
            bc_t[k] = (u32)((int)(t * 1024 * 2 / 838.1 + rand() % 3 - 1) * 838.1 / 2048 * 100);
        }
        got = bc_clock(28000, 1800); if (got < 8000 || got > 27500) got = 0; want = m[i].bus / m[i].div;
        if (c < 80) ok = !got;                               /* no ISA bus is that fast */
        else { u32 g = got ? isa_mhz(got) : 0; ok = labs((long)g - (long)want) * 100 <= want * 5 / 2; }
        if (!ok) bad++;
        printf("%-5s %lu.%02lu MHz / %d, refresh %d%%: %lu ns, %lu.%02lu MHz\n", ok ? "ok" : "WRONG", m[i].bus / 100, m[i].bus % 100, m[i].div, ref,
            (got + 50) / 100, got ? isa_mhz(got) / 100 : 0, got ? isa_mhz(got) % 100 : 0);
    }
    printf("%d ISA clocks, %d wrong\n", n * 3, bad);
    bad += slots() + waits();
    return bad != 0;
}
