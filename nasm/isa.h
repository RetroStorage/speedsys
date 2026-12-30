/* ISA bus clock. Also used by tests/isatest.c */
/* ---- timed loops, built here so the delay adds no jump of its own ---- */
#define BC_NOPS 3000                                /* 28 delays of up to 50 NOPs, behind up to 1600 */
static u8 bc_code[BC_NOPS + 48];
/* Timer counts for n rounds of: reads x IN AL,DX; CLC or none; NOPs */
static u16 bc_run(u16 port, u16 n, u16 nops, int clc, int reads)
{
    u8 *p = bc_code; void (__far *f)(void) = (void (__far *)(void))(void __far *)bc_code;
    u16 c0, c1, i, top;
    *p++ = 0x50; *p++ = 0x51; *p++ = 0x52;
    *p++ = 0xBA; *p++ = (u8)port; *p++ = (u8)(port >> 8);
    *p++ = 0xB9; *p++ = (u8)n; *p++ = (u8)(n >> 8);
    top = (u16)(p - bc_code);
    for (i = 0; i < (u16)reads; i++) *p++ = 0xEC;
    if (clc) *p++ = 0xF8;                           /* 2 clocks on a 386, a NOP is 3 */
    for (i = 0; i < nops; i++) *p++ = 0x90;
    *p++ = 0x49; *p++ = 0x74; *p++ = 0x03;          /* dec cx; jz +3 */
    i = top - (u16)(p - bc_code) - 3;
    *p++ = 0xE9; *p++ = (u8)i; *p++ = (u8)(i >> 8);
    *p++ = 0x5A; *p++ = 0x59; *p++ = 0x58; *p++ = 0xCB;
    _disable(); c0 = pit(); f(); c1 = pit(); _enable();
    return (u16)(c0 - c1);
}
#ifndef BC_MODEL                                    /* tests/bctest.c has its own */
/* One round in 0.01 ns */
static u32 bc_round(u16 port, u16 nops, int clc, int rd)
{
    u16 a = bc_run(port, 2049, nops, clc, rd), b = bc_run(port, 1, nops, clc, rd);
    return a > b ? (u32)(a - b) * 41905UL / 1024 : 0;
}
#endif

/* ---- ISA clock ---- */
#define BC_N 56
static u32 bc_t[BC_N];
static u16 bc_base;                                 /* NOPs before the first delay */
/* How far the times lie from multiples of c, in thousandths of c: 250 for a wrong clock */
static u16 bc_score(u32 c)
{
    u32 r, sum = 0; int i;
    for (i = 0; i < BC_N; i++) { r = bc_t[i] % c; if (r > c / 2) r = c - r; sum += r * 1000 / c; }
    return (u16)(sum / BC_N);
}
/* The longest clock from low to top the times are multiples of, in 0.01 ns, or 0. low is well
 * below the clocks looked for: the true one may be shorter than those, and must win then */
static u32 bc_clock(u32 top, u32 low)
{
    u32 c, m, bc = 0, lo = bc_t[0], hi = bc_t[0]; u16 s, best = 0xFFFF; int i, k;
    for (i = 1; i < BC_N; i++) { if (bc_t[i] < lo) lo = bc_t[i]; if (bc_t[i] > hi) hi = bc_t[i]; }
    for (c = top; c >= low; c -= c / 1024 + 1) if ((s = bc_score(c)) < best) { best = s; bc = c; }
    if (best > 90) return 0;
    for (k = 6; k > 1; k--) {
        if (bc * k > top) continue;
        m = 0; best = 90;
        for (c = bc * k - bc * k / 256; c <= bc * k + bc * k / 256; c += c / 4096 + 1)
            if ((s = bc_score(c)) < best) { best = s; m = c; }
        if (m) { bc = m; break; }
    }
    if ((hi - lo) / 5 < bc / 2) return 0;           /* under 2.5 clocks of delay tried */
    return bc;
}
/* Times loops with a read of the port and a delay that grows by step, in 0.01 ns; the empty loop's time */
static u32 bc_sweep(u16 port, u16 ns)
{
    u32 nop, l0; u16 step; int i;
    pit2();
    l0 = bc_round(port, 0, 0, 0); nop = bc_round(port, 16, 0, 0);
    nop = nop > l0 ? (nop - l0) / 16 : 1; if (!nop) nop = 1;
    step = (u16)((ns + nop - 1) / nop);
    if (step > 50) step = 50;
    for (i = 0; i < BC_N; i++) bc_t[i] = bc_round(port, bc_base + i / 2 * step, i & 1, 1);
    pit3();
    return l0;
}
/* 0.01 MHz for a clock in 0.01 ns */
static u32 isa_mhz(u32 c) { return (10000000UL + c / 2) / c; }
/* An I/O cycle starts on a bus clock edge, so a loop with an ISA read in it
 * takes whole bus clocks whatever delay is added. Port EDh is unused on a
 * PC and goes to the ISA bus. A chipset can make the CPU wait between two reads (I/O
 * recovery). Delays within that wait change nothing, so if no clock shows, a second try
 * starts with the last one of those. */
static void isa_clock(void)
{
    u32 l0, first; u16 n;
    bc_base = 0;
    l0 = bc_sweep(0xED, 2500); first = bc_t[0];
    r_isard = first > l0 ? (first - l0 + 50) / 100 : 0;         /* one 8-bit read, ns */
    r_isa = bc_clock(28000, 1800);
    if (r_isa < 8000 || r_isa > 27500) r_isa = 0;
    if (r_isa) return;
    pit2();
    for (n = 0; n < 1600 && bc_round(0xED, n + 16, 0, 1) < first + 3000; ) n += 16;
    pit3();
    if (!n || n >= 1600) return;                                /* no wait, or a port without a bus clock */
    bc_base = n; bc_sweep(0xED, 2500); bc_base = 0;
    r_isa = bc_clock(28000, 1800);
    if (r_isa < 8000 || r_isa > 27500) r_isa = 0;
}

