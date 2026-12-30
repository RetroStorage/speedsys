/* Which parts of extended memory are not cached, or slower than the rest. Boards often
 * cache only the first 16, 32 or 64 MB, and memory on an ISA card is slow.
 *
 * Three times for every 256 KB, from its first bytes, with a_walk as in mbcache.h:
 *   sp_t[0]  1 KB again and again: fast if L1 caches this memory
 *   sp_t[1]  a block that only fits the MB Cache, again and again
 *   sp_t[2]  its first read: the memory itself
 * Nothing here says what is fast: the boxes are compared with each other. So if no
 * part is cached, no part is marked. Only reads. tests/memtest.c runs this file. */
#define SP_N 512
#define SP_L1 1                                     /* marks: not in L1 */
#define SP_MB 2                                     /* not in the MB Cache */
#define SP_SLOW 4
static u16 sp_t[3][SP_N];                           /* 0.1 ns an access, the slowest block of each box */
static u8 sp_mark[SP_N];
static u32 sp_kb, sp_base, sp_ratio;                /* the block for the MB Cache, KB, 0 no test; the loop alone; slowest / usual x 10 */
static u8 sp_l1;

/* ns / 10 an access, n accesses (up to 8192) to kb KB at address at */
static u32 sp_time(u32 at, u32 kb, u16 n, int mode)
{
    u32 lines = kb * 16, mask = kb * 1024 - 64, step = (lines * 3 / 8 | 1) * 64; u16 c0, c1;
    a_base(at);
    _disable(); c0 = pit(); a_walk(n / 4, 0, mask, step, 0, mode); c1 = pit(); _enable();
    a_base(0x110000UL);
    return (u16)(c0 - c1) * 8381UL / n;
}
static u16 sp_net(u32 t) { t = t > sp_base ? t - sp_base : 1; return t > 65000UL ? 65000U : (u16)t; }
/* have: KB of extended memory */
static void sp_start(u32 have)
{
    u32 chip = X->c_l1st == 3 ? 0 : X->l1kb, kb;
    /* Write-back caches are still full of what the tests before wrote. Each first read would have to
     * write some of that back, and the first box would look slow. So read enough to get it all out */
    for (kb = 8192; kb > have; kb >>= 1) ;
    if (kb) { a_base(0x110000UL); a_walk((u16)(kb * 4), 0, kb * 1024 - 64, 64, 0, 0); }
    memset(sp_t, 0, sizeof sp_t); memset(sp_mark, 0, sizeof sp_mark); sp_ratio = 0;
    sp_l1 = chip != 0; sp_kb = 0;
    if (m_ok && m_kb) {                             /* 4 times L1, but no more than half of the MB Cache if that is enough */
        kb = chip * 4 < 16 ? 16 : chip * 4;
        if (kb > m_kb) kb = m_kb;
        if (kb <= 256 && kb > chip) sp_kb = kb;
    }
    sp_base = sp_time(0x110000UL, 1, 4096, 2);
}
/* Block at the address at, in box c */
static void sp_block(u32 at, u16 c)
{
    u32 t, u, kb = sp_kb ? sp_kb : 32; u16 n = (u16)(kb * 16), v[3]; int i;
    /* the first read: the better one of two halves, as anything may get in the way once */
    t = sp_time(at, kb / 2, n / 2, 0); u = sp_time(at + kb * 512, kb / 2, n / 2, 0);
    v[2] = sp_net(t < u ? t : u); v[0] = v[1] = 0;
    if (sp_kb) {
        sp_time(at, kb, n, 0);
        t = sp_time(at, kb, n, 0); u = sp_time(at, kb, n, 0); v[1] = sp_net(t < u ? t : u);
    }
    if (sp_l1) {
        sp_time(at, 1, 64, 0);
        t = sp_time(at, 1, 1024, 0); u = sp_time(at, 1, 1024, 0); v[0] = sp_net(t < u ? t : u);
    }
    for (i = 0; i < 3; i++) if (v[i] > sp_t[i][c]) sp_t[i][c] = v[i];
}
/* The marks, when all n boxes have their times */
static void sp_judge(u16 n)
{
    u16 i, k, low[3], usual = 0xFFFF, c, top = 0; int j;
    for (j = 0; j < 3; j++) for (low[j] = 0xFFFF, i = 0; i < n; i++) if (sp_t[j][i] < low[j]) low[j] = sp_t[j][i];
    /* for the memory itself not the fastest one, which may have been in a cache, but a quarter of them */
    for (i = 0; i < n; i++) {
        if (sp_t[2][i] >= usual) continue;
        for (c = k = 0; k < n; k++) if (sp_t[2][k] <= sp_t[2][i]) c++;
        if (c > n / 4) usual = sp_t[2][i];
    }
    for (i = 0; i < n; i++) {
        /* not cached: L1 2.5 times the best box and 4 ns more; MB Cache most of the way to the memory's own time */
        if (sp_l1 && (u32)sp_t[0][i] * 2 > low[0] * 5UL + 80) sp_mark[i] |= SP_L1;
        if (sp_kb && (u32)sp_t[1][i] * 10 > low[1] * 14UL && usual > low[1] && (u32)(sp_t[1][i] - low[1]) * 10 > (u32)(usual - low[1]) * 6) sp_mark[i] |= SP_MB;
        if ((u32)sp_t[2][i] * 10 > usual * 15UL) { sp_mark[i] |= SP_SLOW; if (sp_t[2][i] > top) top = sp_t[2][i]; }
    }
    if (top) sp_ratio = (u32)top * 10 / (usual ? usual : 1);
}
