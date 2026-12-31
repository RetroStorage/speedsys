/* The memory test's window: a map of extended memory, a box for each piece,
 * that takes a new colour with each step. The test itself is in speedsys.asm
 * (CheckMemory). It adds up all of memory, changes every dword nine times so that
 * the old contents come back, and adds it up again. The sums are kept for each
 * box here, so a fault has an address.
 * Before the first step memspeed.h times each box; the marked ones end yellow.
 * GPL, like SPEEDSYS. */
#define MB_X 320                                    /* the map, in pixels */
#define MB_Y 88
#define MB_N 512                                    /* boxes at most */
#define MB_STEPS 11
static const char *const mm_name[MB_STEPS + 1] = {
    "Add up the contents", "Invert bits AA55AA55", "Invert bits 0FF00FF0", "Rotate right 15 bits",
    "Invert bits F00FF00F", "Invert bits FFFFFFFF", "Invert bits 0FF00FF0", "Rotate left 15 bits",
    "Invert bits 55AA55AA", "Invert bits F00FF00F", "Add up and compare", "Fill with a new value" };
static const u8 mm_col[MB_STEPS + 1] = {1, 9, 3, 11, 5, 13, 1, 9, 3, 11, 10, 8};
static u32 mm_sum[MB_N];                            /* each box's sum from the first step */
static u32 mm_prev, mm_t0, mm_ts, mm_tl;            /* sum so far; BIOS ticks: test, step, last text */
static u32 mm_done;                                 /* blocks tested in all steps so far */
static u32 mm_bad, mm_bad0, mm_bad1;                /* bad boxes; first and last bad block */
static u16 mm_nb, mm_per, mm_n, mm_cols, mm_px;     /* blocks of 256 KB; blocks a box; boxes; columns; pixels */
static u8 mm_step;

static u32 mm_ticks(u32 from) { u32 t = BIOSTICK; return t >= from ? t - from : t + 0x1800B0UL - from; }
static void mm_box(int i, int cell, int col)
{
    X->m_box[i].x = MB_X + cell % mm_cols * mm_px; X->m_box[i].y = MB_Y + cell / mm_cols * mm_px;
    X->m_box[i].w = mm_px - 1; X->m_box[i].h = mm_px - 1; X->m_box[i].col = (u8)col;
}
static void mm_line(int row, int col, const char *label)
{
    const char *s;
    X->line[X->nlines++] = (u16)(FP_OFF(X) + ((char __near *)X->text - (char __near *)X) + l_t);
    T(17); T(col); T(22); T(53); T(row); T(18);
    for (s = label; *s; s++) T(*s);
    if (*label) { T(23); T(64); T(':'); T(' '); }
    for (s = o_buf; *s; s++) T(*s);
    T(0); o_clear();
}
static void mm_pad(int n) { while (o_n < n) o_c(' '); }
static u8 mm_whole;                                 /* whole MB, for the window */
static void o_addr(u32 block)                       /* where a block begins, in MB */
{
    u32 kb = (X->m_base >> 10) + (block ? (X->m_total >> 8) - (mm_nb - block << 8) : 0);
    if (mm_whole) o_u((kb + 512) / 1024); else o_f(kb * 100 / 1024, 2);
}
static void o_time(u32 ticks) { u32 s = ticks * 10 / 182; o_u(s / 60); o_c(':'); o_c((int)('0' + s % 60 / 10)); o_c((int)('0' + s % 10)); }

static void mm_text(u32 blocks)                     /* blocks done in this step */
{
    u32 t = mm_ticks(mm_ts), all = mm_ticks(mm_t0), n = (u32)mm_nb * MB_STEPS, at = blocks < mm_nb ? blocks : mm_nb;
    int c = X->m_step < MB_STEPS;
    if (c) { o_u(X->m_step + 1); o_s(" of 11  "); }
    o_s(mm_name[X->m_step]); mm_pad(34); mm_line(3, 15, "Step");
    o_addr(at); o_s(" MB"); mm_pad(16); mm_line(4, 15, "Address");
    if (t > 1) {                                    /* KB, 18.2 ticks a second */
        o_kbs(blocks > 80000UL ? blocks / t * 4659 : blocks * 46592UL / (t * 10)); mm_pad(16); mm_line(5, 15, "Speed");
    }
    o_time(all);
    if (c && !X->m_loop && mm_done && all > 18) {   /* parts of 1024 */
        t = n > 0x3FFFFFUL ? mm_done / (n >> 10) : (mm_done << 10) / n;
        if (t && t <= 1024) { o_s(", about "); o_time(all / t * (1024 - t) + all % t * (1024 - t) / t); o_s(" left"); }
    }
    mm_pad(28); mm_line(6, 15, "Time");
    if (X->m_loop) { o_u(X->m_loop); mm_pad(8); mm_line(9, 15, "Pass"); }
}

/* m_left: dwords still to do, at the end of each block of 64 K dwords; m_sum: the sum so far */
static void mm_block(void)
{
    u16 i = (u16)(mm_nb - 1 - (u16)(X->m_left >> 16)), c, last; int col;
    if (X->m_step != mm_step) { mm_step = X->m_step; mm_ts = BIOSTICK; mm_prev = 0; }
    if (X->m_step < MB_STEPS) mm_done++;
    c = i / mm_per; last = (i + 1) % mm_per == 0 || i + 1 == mm_nb;
    if (last) {
        col = mm_col[X->m_step];
        if (X->m_step == MB_STEPS - 1 && sp_mark[c]) col = 14;
        if (X->m_step == 0) mm_sum[c] = X->m_sum - mm_prev;
        else if (X->m_step == MB_STEPS - 1 && X->m_sum - mm_prev != mm_sum[c]) {
            col = 12; X->m_bad = 1;
            if (!mm_bad++) mm_bad0 = (u32)c * mm_per;
            mm_bad1 = (u32)c * mm_per + mm_per; if (mm_bad1 > mm_nb) mm_bad1 = mm_nb;
        }
        mm_prev = X->m_sum;
        mm_box(0, c, col);
        if (c + 1 < mm_n) mm_box(1, c + 1, 15);     /* the one it is at */
    }
    if (i + 1 == mm_nb || mm_ticks(mm_tl) > 3) { mm_tl = BIOSTICK; mm_text((u32)i + 1); }
}

/* Where the boxes with one of these marks are: up to max ranges, and how many more there are.
 * The window has room for two, in whole MB; a single one has its decimals there, too */
static int mm_range(int mark, u16 max)
{
    u16 c, a = 0, n = 0; int in = 0, k; u32 e;
    for (c = 0; c < mm_n; c++) { k = sp_mark[c] & mark; if (k && !in) n++; in = k; }
    if (!n) return 0;
    mm_whole = max == 2 && n > 1;
    for (in = 0, n = 0, c = 0; c <= mm_n; c++) {
        k = c < mm_n && sp_mark[c] & mark;
        if (k && !in) a = c;
        if (!k && in && n++ < max) {
            if (n > 1) o_s(", ");
            e = (u32)c * mm_per; if (e > mm_nb) e = mm_nb;
            o_addr((u32)a * mm_per); o_s(" - "); o_addr(e);
        }
        in = k;
    }
    o_s(" MB"); mm_whole = 0;
    if (n > max) { o_s(", "); o_u(n - max); o_s(" more"); }
    return 1;
}
static void mm_ratio(void) { o_s(", "); o_f(sp_ratio, 1); o_s(" x the time"); }
static void mm_found(void)
{
    static int all; int i;
    for (i = all = 0; i < mm_n; i++) all |= sp_mark[i];
    if (all & SP_L1) { o_s(sp_kb && !(all & SP_MB) ? "not in L1 " : "none at "); mm_range(SP_L1, 2); mm_line(7, 14, "Cache"); }
    else if (all & SP_MB) { o_s("no MB Cache "); mm_range(SP_MB, 2); mm_line(7, 14, "Cache"); }
    else if (sp_l1 || sp_kb) { o_s("the same everywhere"); mm_line(7, 15, "Cache"); }
    if (all & SP_SLOW) { mm_range(SP_SLOW, 2); if (o_n < 24) mm_ratio(); mm_line(8, 14, "Slow"); }
    if (all && X->m_loop) { o_s("Yellow: slower or not cached."); mm_line(32, 7, ""); }
}
/* For the report */
static void slow_lines(void)
{
    if (!mm_n) return;
    if (mm_range(SP_L1, 4)) line("Not in L1 cache");
    if (mm_range(SP_MB, 4)) line("Not in MB Cache");
    if (mm_range(SP_SLOW, 4)) { mm_ratio(); line("Slow memory"); }
}

/* op XT_MEM: m_what 0 start, 3 go on with it (m_more), 1 a block, 2 the end */
static void mem_map(void)
{
    static u16 k, b; static u8 judged; int i;
    l_start(0);
    X->m_box[0].w = X->m_box[1].w = 0; X->m_more = 0;
    if (X->m_what == 1) { if (mm_n) mm_block(); return; }
    if (X->m_what == 2) {
        if (mm_bad) {
            o_s("Faults between "); o_addr(mm_bad0); o_s(" and "); o_addr(mm_bad1); o_s(" MB");
            mm_line(30, 12, "");
            o_u(mm_bad); o_s(mm_bad == 1 ? " bad box" : " bad boxes"); o_s(". Press a key."); mm_line(31, 12, "");
        } else if (X->m_bad) { o_s("Fault found. Press a key."); mm_line(31, 12, ""); }
        else { o_s("Memory is good. Press a key."); mm_line(31, 10, ""); }
        return;
    }
    if (!X->m_what) {
        k = b = 0;
        mm_nb = (u16)((X->m_total + 0xFFFF) >> 16);
        for (mm_per = 1; (mm_nb + mm_per - 1) / mm_per > MB_N; mm_per <<= 1) ;
        mm_n = (mm_nb + mm_per - 1) / mm_per;
        mm_cols = mm_n <= 32 ? 8 : mm_n <= 128 ? 16 : 32;
        mm_px = 288 / mm_cols;
        X->m_bad = 0; mm_bad = mm_done = 0; mm_step = 255; mm_t0 = mm_ts = mm_tl = BIOSTICK;
        o_s("Memory test"); mm_line(2, 11, "");
        o_s("Each box is "); if (mm_per < 4) { o_u(mm_per * 256); o_s(" KB"); } else { o_u(mm_per / 4); o_s(" MB"); }
        o_s(". The contents are kept."); mm_line(10, 7, "");
        if (!X->m_loop) { o_s("Green = good.  Yellow = slow.  Red = fault."); mm_line(33, 7, ""); }
        judged = X->m_loop > 1;                     /* once is enough */
        if (!judged) { pit2(); sp_start(X->m_total >> 8); }
    }
    if (!judged) {                                  /* a block at a time; its box when all of it is timed */
        sp_block(X->m_base + (b ? (X->m_total << 2) - ((u32)(mm_nb - b) << 18) : 0), b / mm_per);
        if (++b % mm_per == 0 || b == mm_nb) mm_box(0, (b - 1) / mm_per, 8);
        if (b == mm_nb) { pit3(); sp_judge(mm_n); judged = 1; mm_t0 = mm_ts = mm_tl = BIOSTICK; }
        X->m_more = 1;
        return;
    }
    if (!k) mm_found();
    for (i = 0; i < 2 && k < mm_n; i++, k++) mm_box(i, k, sp_mark[k] ? 14 : 8);
    X->m_more = k < mm_n;
}
