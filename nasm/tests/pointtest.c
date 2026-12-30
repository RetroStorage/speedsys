/* Packs made-up graphs with ../points.h and unpacks them as speedsys-code.js does */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef unsigned char u8; typedef unsigned short u16; typedef unsigned long u32;
static u8 bit[4000]; static int nb, at;
static void b_put(u32 v, int n) { while (n--) bit[nb++] = (u8)(v >> n & 1); }
static int get(int n) { int v = 0; while (n--) v = v * 2 + bit[at++]; return v; }
#include "../points.h"
int main(void)
{
    static u8 want[200], got[200]; int t, i, n, k, m, r, bad = 0; long raw = 0, sent = 0;
    for (t = 0; t < 20000; t++) {
        n = t % 201; r = t / 201 % 7; m = rand() & 255;
        for (i = 0; i < n; i++) {
            switch (r) {
            case 0: m = rand() & 255; break;                    /* noise */
            case 1: m += rand() % 7 - 3; break;                 /* a drive */
            case 2: if (rand() % 20 == 0) m = rand() & 255; break;      /* steps */
            case 3: break;                                      /* flat */
            case 4: m = i & 1 ? 255 : 0; break;                 /* the largest differences */
            case 5: m = i; break;
            case 6: if (i % 9 == 8) m ^= 1; break;
            }
            want[i] = pt_v[i] = (u8)m;
        }
        nb = at = 0; b_points(n);
        if (n) {
            k = get(3);
            if (k == 7) for (i = 0; i < n; i++) got[i] = (u8)get(8);
            else for (got[0] = (u8)get(8), i = 1; i < n; ) {
                if (!get(1)) { for (m = get(3) + 1; m-- && i < n; i++) got[i] = got[i - 1]; continue; }
                for (m = 0; get(1); m++) ;
                m = (m << k | get(k)) + 1;
                got[i] = (u8)(got[i - 1] + (m & 1 ? -(m + 1) / 2 : m / 2)); i++;
            }
        }
        if (at != nb || memcmp(want, got, n) || nb > n * 8 + 3) { bad++; if (bad < 5) printf("WRONG: kind %d, %d points\n", r, n); }
        raw += n * 8; sent += nb;
    }
    printf("%d graphs, %d wrong; %ld bits for %ld\n", t, bad, sent, raw);
    return bad != 0;
}
