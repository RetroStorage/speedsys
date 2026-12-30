/* Runs ../isa.h's search for the ISA clock with made-up timings */
#include <stdio.h>
#include <stdlib.h>
typedef unsigned char u8; typedef unsigned short u16; typedef unsigned long u32;
#define __far
#define _disable()
#define _enable()
static u32 r_isa, r_isard;
static u16 pit(void) { return 0; }
static void pit2(void) {}
static void pit3(void) {}
#include "../isa.h"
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
        step = (int)((25 + nop - .01) / nop); if (step > 18) step = 18;
        for (k = 0; k < BC_N; k++) {
            t = 60 + (k / 2 * step + (k & 1) * 2) * nop;
            t = ((int)((t + m[i].read * c) / c) + 1) * c * (1 + ref / 100.0);
            bc_t[k] = (u32)((int)(t * 1024 * 2 / 838.1 + rand() % 3 - 1) * 838.1 / 2048 * 100);
        }
        got = bc_clock(); want = m[i].bus / m[i].div;
        if (c < 80) ok = !got;                               /* no ISA bus is that fast */
        else { u32 g = got ? isa_mhz(got) : 0; ok = labs((long)g - (long)want) * 100 <= want * 5 / 2; }
        if (!ok) bad++;
        printf("%-5s %lu.%02lu MHz / %d, refresh %d%%: %lu ns, %lu.%02lu MHz\n", ok ? "ok" : "WRONG", m[i].bus / 100, m[i].bus % 100, m[i].div, ref,
            (got + 50) / 100, got ? isa_mhz(got) / 100 : 0, got ? isa_mhz(got) % 100 : 0);
    }
    printf("%d ISA clocks, %d wrong\n", n * 3, bad);
    return bad != 0;
}
