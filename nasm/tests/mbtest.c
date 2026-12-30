/* Runs mbcache.h with simulated caches: bash nasm/tests/cputest.sh mbtest
 * Times are rough ones for such machines; this checks the logic only. */
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#undef __far
#define __far
typedef unsigned char u8; typedef unsigned short u16; typedef unsigned long u32;
#pragma pack(push, 1)
#include "../xt.h"
#pragma pack(pop)
static struct xt xx, *X = &xx;
enum { V_NONE, V_INTEL, V_AMD, V_CYRIX } c_vend; static int c_fam, c_mod;
struct lev { int kb, ways, wb, ns, rnd; };          /* kb 0: none; rnd: random replacement */
struct sys { const char *name; int want, mode, cls, fam, mem, l1st; struct lev l1, l2; int ram, wram, page, noise, line, alwd; };
/* page: % less for a RAM access in the row last used; alwd: L2 without dirty bits, always written back */
static const struct sys S[] = {
 {"386DX-33, 64 KB WT",          64, 1, 3,3, 8,0, {0},             {64,1,0,60},   180,100,40,2,16},
 {"386DX-40, 128 KB WB",        128, 2, 3,3, 8,0, {0},             {128,1,1,50},  180,110,40,2,16},
 {"386SX, no cache",              0, 0, 3,3, 4,0, {0},             {0},           250,200,60,3,16},
 {"386DX, 4 MB, 32 KB 2-way",    32, 1, 3,3, 4,0, {0},             {32,2,0,60},   200,110,40,2,16},
 {"Cx486DLC, 1 KB, 256 KB",     256, 1, 3,3, 8,1, {1,2,0,25,1},    {256,1,0,60},  180,110,40,2,16},
 {"486DX2-66, 256 KB WB",       256, 2, 4,4, 8,1, {8,4,0,15},      {256,1,1,75},  210,120,40,2,16},
 {"486DX2-66, 256 KB WT",       256, 1, 4,4, 8,1, {8,4,0,15},      {256,1,0,75},  210,120,40,2,16},
 {"486DX2-66, fake cache",        0, 0, 4,4, 8,1, {8,4,0,15},      {0},           210,120,40,2,16},
 {"486, always dirty 256 KB",   256, 0, 4,4, 8,1, {8,4,0,15},      {256,1,1,75},  210,120,40,2,16,1},
 {"486, L1 off, 128 KB WT",     128, 1, 4,4, 8,3, {0},             {128,1,0,75},  210,120,40,2,16},
 {"486, L1 random, none",         0, 0, 4,4, 8,1, {8,4,0,15,1},    {0},           210,120,40,2,16},
 {"Am5x86, 1 MB WB, 16 MB",    1024, 2, 4,4,16,2, {16,4,1,8},      {1024,1,1,60}, 200,120,40,2,16},
 {"486, 2 MB cache",           2048, 2, 4,4,16,1, {8,4,0,15},      {2048,1,1,75}, 210,120,40,2,16},
 {"486, 4 MB, 256 KB WT",       256, 1, 4,4, 4,1, {8,4,0,15},      {256,1,0,75},  210,120,40,2,16},
 {"Pentium 100, none",            0, 0, 5,5,32,0, {16,4,1,10},     {0},           170,130,50,2,32},
 {"Pentium 100, 256 KB PB WB",  256, 2, 5,5,32,0, {16,4,1,10},     {256,1,1,60},  170,130,50,2,32},
 {"Pentium 100, 512 KB WT",     512, 1, 5,5,32,0, {16,4,1,10},     {512,1,0,60},  170,130,50,2,32},
 {"K6, 512 KB WB",              512, 2, 5,5,64,0, {64,2,1,5},      {512,1,1,55},  150,110,50,2,32},
 {"K6, SDRAM, none",              0, 0, 5,5,64,0, {64,2,1,5,1},    {0},           120,90,40,3,32},
 {"Pentium II: not run",         -1, 0, 6,6,64,0, {32,4,1,8},      {512,4,1,40},  120,90,40,2,32},
 {0}};
static const struct sys *C; static double tm;
static struct { u32 tag[2048 * 64]; u8 d[2048 * 64]; u32 age[2048 * 64]; } K[2]; static u32 tick, row = 0xFFFFFFFFUL;
static void ram(u32 a, int w) { double t = w ? C->wram : C->ram; if ((a >> 12) == row) t = t * (100 - C->page) / 100; row = a >> 12; tm += t; }
static void acc(int l, u32 a, int w);
static void next(int l, u32 a, int w) { if (l == 0 && C->l2.kb) acc(1, a, w); else ram(a, w); }
static void acc(int l, u32 a, int w)
{
    const struct lev *v = l ? &C->l2 : &C->l1; u32 ln = a / C->line, sets, s, i, b;
    if (!v->kb) { next(l, a, w); return; }
    sets = v->kb * 1024UL / C->line / v->ways; s = ln % sets * v->ways; tick++;
    for (i = 0; i < v->ways; i++) if (K[l].tag[s + i] == ln) {
        K[l].age[s + i] = tick; tm += w ? v->ns / 3 : v->ns;
        if (w) { if (v->wb) K[l].d[s + i] = 1; else next(l, a, 1); }
        return;
    }
    if (w && l == 0) { next(l, a, 1); return; }     /* no line for a write */
    if (w) { ram(a, 1); return; }
    for (b = i = 0; i < v->ways; i++) if (K[l].age[s + i] < K[l].age[s + b]) b = i;
    if (v->rnd) b = rand() % v->ways;
    if (K[l].tag[s + b] != 0xFFFFFFFFUL && (K[l].d[s + b] || l && C->alwd)) next(l, K[l].tag[s + b] * C->line, 1);
    next(l, a, 0);
    K[l].tag[s + b] = ln; K[l].d[s + b] = 0; K[l].age[s + b] = tick;
}
static int a_v86(void) { return 0; }
static void a_walk(u16 r, u32 pos, u32 mask, u32 step, u32 flip, int mode)
{
    u32 n = r * 4UL, k = 0;
    while (n--) {
        tm += 30;                                   /* the loop itself */
        if (mode < 2) acc(0, 0x110000 + pos + (k & 1 ? flip : 0), 0);
        if (mode == 1) acc(0, 0x110000 + pos + (k & 1 ? flip : 0), 1);
        if (0x110000 + pos + (k & 1 ? flip : 0) + 64 > (C->mem) * 1048576UL) { printf("outside memory\n"); exit(1); }
        pos = pos + step & mask; k++;
    }
    tm += tm * 0 + (rand() % 100) * C->noise * r * 4 * .01;
}
static void pit2(void) {} static void pit3(void) {}
static double p0;
static u16 pit(void) { return (u16)(0 - (u32)(tm / 838.1)); }
#define _disable()
#define _enable()
#include "../mbcache.h"
int main(void)
{
    int bad = 0, n = 0, got; const char *const m[] = {"?", "WT", "WB"};
    for (C = S; C->name; C++, n++) {
        memset(&xx, 0, sizeof xx); memset(K, 0, sizeof K); memset(K[0].tag, 255, sizeof K[0].tag); memset(K[1].tag, 255, sizeof K[1].tag); tm = 0;
        X->memmb = C->mem; X->c_class = C->cls > 4 ? 0x84 : C->cls; X->c_l1st = C->l1st; c_fam = C->fam; c_vend = C->cls > 4 ? V_INTEL : V_NONE;
        X->l1kb = C->l1.kb ? C->l1.kb : C->l1st == 3 ? 8 : 0; if (C->fam > 5) X->l2kb = C->l2.kb;
        mb_cache(); got = m_ok ? m_kb : -1;
        printf("%s %-28s %5d KB %-2s  L1 %lu.%lu MB %lu.%lu RAM %lu.%lu ns\n", got == C->want && m_mode == C->mode ? "ok   " : (bad++, "WRONG"), C->name, got, m[m_mode],
            m_l1 / 10, m_l1 % 10, m_mb / 10, m_mb % 10, m_ram / 10, m_ram % 10);
    }
    printf("%d machines, %d wrong\n", n, bad); return bad;
}
