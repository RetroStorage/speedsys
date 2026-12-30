/* Runs memspeed.h with simulated memory: bash nasm/tests/cputest.sh memtest */
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#undef __far
#define __far
typedef unsigned char u8; typedef unsigned short u16; typedef unsigned long u32;
static struct { u16 l1kb; u8 c_l1st; } x, *X = &x;
static u8 m_ok; static u16 m_kb;
/* MB up to which L1 and the MB Cache work (0: all), and an area of slow memory; times in ns */
struct sys { const char *name; int mb, l1, kb, lim1, lim2, from, to, t1, t2, ram, slow; const char *want; };
static const struct sys S[] = {
 {"Pentium, TX, 128 MB",      128, 16, 512, 0,64, 0,0,  8, 30, 170, 0, "MB 65-127"},
 {"Pentium, 64 MB",            64, 16, 512, 0, 0, 0,0,  8, 30, 170, 0, ""},
 {"Pentium, 512 MB cached 64",512, 16, 256, 0,64, 0,0,  8, 30, 170, 0, "MB 65-512"},
 {"Am5x86, as the real one",   32, 16, 256, 0, 0, 0,0,  7, 66,1139, 0, ""},
 {"Am5x86, 16 MB cached",      32, 16, 256, 0,16, 0,0,  7, 66,1139, 0, "MB 17-31"},
 {"486, L1 only below 16 MB",  32,  8, 256,16, 0, 0,0, 15, 75, 210, 0, "L1 17-31"},
 {"486, nothing above 16 MB",  32,  8, 256,16,16, 0,0, 15, 75, 210, 0, "L1 17-31 MB 17-31"},
 {"486, L1 only, no MB Cache", 32,  8,   0,16, 0, 0,0, 15,  0, 210, 0, "L1 17-31"},
 {"386, 64 KB, 16 MB cached",  20,  0,  64, 0,16, 0,0,  0, 60, 180, 0, "MB 17-19"},
 {"386, no cache",              8,  0,   0, 0, 0, 0,0,  0,  0, 250, 0, ""},
 {"386, 4 MB, 32 KB",           4,  0,  32, 0, 0, 0,0,  0, 60, 200, 0, ""},
 {"386, ISA memory at 8 MB",   12,  0,  64, 0, 8, 8,12, 0, 60, 180,1500, "MB 9-11 slow 9-11"},
 {"486, a slower bank",        16,  8, 256, 0, 0,12,16,15, 75, 210, 380, "slow 13-15"},
 {"K6, 64 KB L1, 512 KB",     128, 64, 512, 0,64, 0,0,  5, 55, 150, 0, "MB 65-127"},
 {"M II, no MB Cache",        32, 64,   0, 0, 0, 0,0,  7,  0, 334, 0, ""},
 {"Pentium, 2 MB cache",      64, 16,2048, 0, 0, 0,0,  8, 30, 170, 0, ""},
 {"486, 2 MB",                 2,  8, 256, 0, 0, 0,0, 15, 75, 210, 0, ""},
 {"86Box",                     32, 16, 512, 0, 0, 0,0, 20, 20,  29, 0, ""},
 {0}};
static const struct sys *C; static double tm; static u32 base = 0x110000UL, tag[2][131072];
static u8 dirty[2][131072];                          /* written, and not yet in memory */
static void a_base(u32 a) { base = a; }
static void wback(int c, u32 i) { if (dirty[c][i]) { dirty[c][i] = 0; tm += C->ram * 1.1; } }
static void a_walk(u16 r, u32 pos, u32 mask, u32 step, u32 flip, int mode)
{
    u32 n = r * 4UL, a, ln, mb; int h1, h2;
    flip = flip;
    while (n--) {
        a = base + pos; ln = a / 16; mb = a >> 20; tm += 30;
        if (mode < 2) {
            if (a + 4 > (u32)C->mb << 20) { printf("outside memory\n"); exit(1); }
            h1 = C->l1 && (!C->lim1 || mb < C->lim1); h2 = C->kb && (!C->lim2 || mb < C->lim2);
            if (h1 && tag[0][ln % (C->l1 * 64UL)] == ln) tm += C->t1;
            else {
                if (h2 && tag[1][ln % (C->kb * 64UL)] == ln) tm += C->t2;
                else { tm += (C->to && mb >= C->from && mb < C->to ? C->slow : C->ram) * (100 + rand() % 8) / 100.; if (h2) { tag[1][ln % (C->kb * 64UL)] = ln; wback(1, ln % (C->kb * 64UL)); } }
                if (h1) { tag[0][ln % (C->l1 * 64UL)] = ln; wback(0, ln % (C->l1 * 64UL)); }
            }
        }
        pos = pos + step & mask;
    }
}
static u16 pit(void) { return (u16)(0 - (u32)(tm / 838.1)); }
#define _disable()
#define _enable()
#include "../memspeed.h"
static void range(char *o, const char *t, int mark, u16 n, int per)
{
    int i, a = -1, b = -1, k = 0;
    for (i = 0; i < n; i++) if (sp_mark[i] & mark) { if (a < 0) a = i; b = i; k++; }
    if (a < 0) return;
    /* whole MB: a box begins at 1.06 MB + 256 KB each */
    sprintf(o + strlen(o), "%s%s %d-%d%s", *o ? " " : "", t, (int)((a * per * 256L + 1088 + 960) / 1024), (int)(((b + 1) * per * 256L + 1088) / 1024), k == b - a + 1 ? "" : " holes");
}
int main(void)
{
    int bad = 0; char got[80]; u32 nb, b; int per;
    for (C = S; C->name; C++) {
        memset(tag, 255, sizeof tag); tm = 0; x.l1kb = C->l1; m_ok = 1; m_kb = C->kb;
        nb = (C->mb - 1) * 4UL - 1; for (per = 1; (nb + per - 1) / per > SP_N; per *= 2) ;
        a_walk(16384, 0, C->mb < 3 ? 0x7FFC0UL : 0xFFFC0UL, 64, 0, 0);     /* what was there before stays in the cache */
        memset(dirty, 1, sizeof dirty);             /* and all of it was written to */
        sp_start(nb * 256); for (b = 0; b < nb; b++) sp_block(0x110000UL + (b << 18), (u16)(b / per)); sp_judge((u16)((nb + per - 1) / per));
        got[0] = 0; b = (nb + per - 1) / per; range(got, "L1", SP_L1, (u16)b, per); range(got, "MB", SP_MB, (u16)b, per); range(got, "slow", SP_SLOW, (u16)b, per);
        printf("%s %-28s %-24s %4.1f s\n", strcmp(got, C->want) ? (bad++, "WRONG") : "ok   ", C->name, got, tm / 1e9);
    }
    return bad;
}
