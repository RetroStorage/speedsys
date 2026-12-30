/* The cache on the mainboard ("MB Cache"; L2 is only what the CPU has): its
 * size, access time and whether it writes back, from timed memory accesses.
 *
 * a_walk reads one dword in every 64 bytes of a block, jumping around in it.
 * Where the block is no larger than a cache, every access hits it. Every
 * second access goes flip bytes higher: the same place in any cache, but
 * another row of the memory chips, which are fast within a row.
 *
 * It writes only the values it has just read, so it changes no memory.
 * tests/mbtest.c runs this file with simulated caches. */
static u16 m_kb; static u8 m_ok, m_mode;            /* 0: none found; 0 unknown, 1 WT, 2 WB */
static u32 m_in, m_out;                             /* what writing back adds, within the cache and beyond it */
static u32 m_l1, m_mb, m_ram;                       /* 0.1 ns an access */
static u32 m_top, m_base, m_t[13];                  /* the largest block, KB; the loop alone; by size */

/* 0.1 ns an access in a block of kb KB. mode 0 reads, 1 reads and writes back, 2 the loop alone */
static u32 mb_time(u32 kb, int mode)
{
    u32 lines = kb * 16, mask = kb * 1024 - 64, step = (lines * 3 / 8 | 1) * 64, pos = 0;
    u32 flip = kb < m_top ? m_top * 512 : 0; u16 c0, c1, best = 0xFFFF; int i;
    a_walk((u16)(lines / 4), 0, mask, step, flip, mode);    /* once round, so the cache holds what it can */
    for (i = 0; i < 3; i++) {
        _disable(); c0 = pit(); a_walk(4096, pos, mask, step, flip, mode); c1 = pit(); _enable();
        pos = pos + (step << 14) & mask;
        c0 -= c1; if (c0 < best) best = c0;
    }
    return best * 8381UL / 16384;
}
static u32 mb_net(u32 kb) { u32 t = mb_time(kb, 0); return t > m_base ? t - m_base : 1; }

/* m_kb from m_t; chip: the CPU's own largest cache, KB */
static void mb_size(u32 chip)
{
    u32 lo = 0xFFFFFFFFUL, thr, kb, from = chip * 4 < 16 ? 16 : chip * 4; int i, pass;
    m_kb = 0;
    /* a block twice the size of the CPU's cache may still hit it at times: look above that first */
    for (pass = 0; pass < 2 && !m_kb; pass++) {
        if (pass) { if (chip < 8) return; from = chip * 2; }
        for (i = 0, kb = 1; kb < m_top; i++, kb *= 2) if (kb >= from && m_t[i] < lo) lo = m_t[i];
        if (lo >= m_ram || (m_ram - lo) * 100 < m_ram * (pass ? 40 : 15)) continue;
        thr = (lo + m_ram) / 2;
        for (i = 0, kb = 1; kb < m_top; i++, kb *= 2)
            if (kb >= from && m_t[i] < thr) { m_kb = (u16)kb; m_mb = m_t[i]; }
        for (i = 0, kb = 1; kb < m_kb; i++, kb *= 2) if (kb >= from && m_t[i] < m_mb) m_mb = m_t[i];
    }
}
/* What writing back what was read adds, within the cache and beyond it. Write
 * through: a memory write both times. Both small: can't tell. */
static void mb_write(u32 chip)
{
    u32 kb = m_kb / 2 >= 16 && m_kb / 2 >= chip * 4 ? m_kb / 2 : m_kb, r, w, in, out;
    m_mode = 0;
    r = mb_time(kb, 0); w = mb_time(kb, 1); in = w > r ? w - r : 0;
    r = mb_time(m_top, 0); w = mb_time(m_top, 1); out = w > r ? w - r : 0;
    m_in = in; m_out = out;
    if (out * 100 < (m_ram - m_mb) * 40) return;
    if (in * 100 < out * 45) m_mode = 2;
    else if (in * 100 > out * 75) m_mode = 1;
}
static void mb_cache(void)
{
    u32 chip = X->l1kb, kb; int i, fam = c_fam;
    m_ok = 0; m_kb = 0; m_mode = 0; m_l1 = m_mb = m_ram = 0;
    if (a_v86() || X->memmb < 4) return;
    if ((X->c_class & 0x80) && (fam > 6 || fam == 6 && !(c_vend == V_CYRIX && !c_mod))) return;  /* no such boards */
    if ((X->c_class & 15) > 3 && !chip) return;
    if (X->l2kb > chip) chip = X->l2kb;
    if (X->l3kb > chip) chip = X->l3kb;
    if (X->c_l1st == 3) chip = 0;
    m_top = X->memmb >= 6 ? 4096 : 2048;
    pit2();
    m_base = mb_time(1, 2);
    for (i = 0, kb = 1; kb <= m_top; i++, kb *= 2) m_t[i] = mb_net(kb);
    m_ram = m_t[i - 1];
    if (chip) m_l1 = m_t[0];
    mb_size(chip);
    if (m_kb) mb_write(chip);
    pit3();
    m_ok = 1;
}
