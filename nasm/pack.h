/* The results, packed for the QR code. nasm/README.md describes the format and
 * web/speedsys-code.js reads it: change all three together, and PK_FORMAT when
 * a page for the old format would misread the new one. */
#define PK_FORMAT 2
#define PK_BINS 200
static u8 pk[1100]; static u16 pk_n;                /* the bits, and how many */
static char pk_text[1660];
static u32 g_sum[4][PK_BINS]; static u8 g_cnt[4][PK_BINS]; static u16 g_n[4];

static void b_put(u32 v, int n)
{
    while (n--) {
        if (pk_n >= sizeof pk * 8 - 64) return;     /* far over what fits; the length tells */
        if (!(pk_n & 7)) pk[pk_n >> 3] = 0;
        if (v >> n & 1) pk[pk_n >> 3] |= 0x80 >> (pk_n & 7);
        pk_n++;
    }
}
static int b_len(u32 v) { int n = 0; while (v) { n++; v >>= 1; } return n; }
/* A number: 5 bits for its length, then its bits less the first, which is 1 */
static void b_num(u32 v)
{
    int n;
    if (v > 0x7FFFFFFFUL) v = 0x7FFFFFFFUL;
    n = b_len(v); b_put(n, 5);
    if (n > 1) b_put(v, n - 1);
}
/* Text: 6 bits a character, 0 ends it. No lower case. 63 and 10 bits: a token,
 * a name out of tokens.txt (tools/tokens.pl makes the table) */
static const char t_set[] = " 0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ.-/(),+:&'#*_@=%[]<>!?\"$;";
extern const u8 __far tk_tab[];
static char t_buf[64]; static int t_n, t_sp;
static void t_add(const char __far *s, int max)
{
    int c, i;
    if (t_n) t_sp = 1;
    while (max && (c = (u8)*s++) != 0) {
        max--;
        if (c == 22) { if (!*s++) break; if (!*s++) break; continue; }      /* SPEEDSYS's control codes */
        if (c == 17 || c == 23 || c == 25 || c == 26) { if (!*s++) break; continue; }
        if (c == ' ') { if (t_n) t_sp = 1; continue; }
        if (c == 253 || c == 255) {                 /* the second half of (R) or TM: a space, but K6-2 */
            if (t_n && (*s >= '0' && *s <= '9' || (*s | 32) >= 'a' && (*s | 32) <= 'z' || *s == 31)) t_sp = s[0] != 31 || s[1] != '-';
            continue;
        }
        if (c >= 'a' && c <= 'z') c -= 32;
        for (i = 1; t_set[i]; i++) if (t_set[i] == c) break;
        if (!t_set[i] || t_n > 60) continue;
        if (t_sp) { t_buf[t_n++] = ' '; t_sp = 0; }
        t_buf[t_n++] = (char)c;
    }
}
static void t_off(u16 off, int max) { if (off) t_add(MK_FP(FP_SEG(X), off), max); }
static void t_end(void)
{
    int i = 0, k, n; const u8 __far *p;
    t_buf[t_n] = 0;
    while (i < t_n) {
        for (k = 0; t_set[k] != t_buf[i]; k++) ;
        for (p = tk_tab + ((const u16 __far *)tk_tab)[k]; (n = *p) != 0; p += n + 3) {     /* longest first */
            int m = 1;
            while (m < n && p[m + 3] == (u8)t_buf[i + m]) m++;      /* stops at the 0 after t_buf */
            if (m == n) break;
        }
        if (n) { b_put(63, 6); b_put(*(const u16 __far *)(p + 1), 10); i += n; }
        else { b_put(k + 1, 6); i++; }
    }
    b_put(0, 6); t_n = t_sp = 0;
}
/* "04/28/99": year, month, day; anything else as text */
static void p_date(u16 off)
{
    const char __far *s = MK_FP(FP_SEG(X), off); static u8 d[8]; int i, ok = off != 0, m, y, a;
    for (i = 0; ok && i < 8; i++) { d[i] = s[i] - '0'; if (i == 2 || i == 5 ? s[i] != '/' : d[i] > 9) ok = 0; }
    if (ok) { m = d[0] * 10 + d[1]; a = d[3] * 10 + d[4]; y = d[6] * 10 + d[7]; if (m > 15 || a > 31) ok = 0; }
    b_put(ok, 1);
    if (ok) { b_put(y, 7); b_put(m, 4); b_put(a, 5); } else { t_off(off, 8); t_end(); }
}
/* The digits in a string of SPEEDSYS's as a number: "281.85" is 28185 */
static u32 s_num(u16 off)
{
    const char __far *s = MK_FP(FP_SEG(X), off); u32 v = 0; int c, n = 0;
    if (!off) return 0;
    while ((c = (u8)*s++) != 0 && n < 8) {
        if (c == 22) { s += 2; continue; }
        if (c == 17 || c == 23 || c == 25 || c == 26) { s++; continue; }
        if (c >= '0' && c <= '9') { v = v * 10 + c - '0'; n++; } else if (n && c != '.') break;
    }
    return v;
}

/* 1024 a doubling, straight lines between the powers of two */
static u16 lg(u32 v)
{
    int e = b_len(v) - 1;
    if (e < 0) return 0;
    return (u16)(e << 10 | (u16)(e > 10 ? v >> (e - 10) : v << (10 - e)) & 1023);
}
static u32 cv_lo, cv_hi;
static void range(const u32 *v, int n) { while (n--) { if (*v < cv_lo) cv_lo = *v; if (*v > cv_hi) cv_hi = *v; v++; } }
#include "points.h"
static u32 vg_kb[4][3];                             /* see vga.h */
/* At most 200 points, on a log scale from cv_lo to cv_hi */
static void points(const u32 *v, int n)
{
    u16 a = lg(cv_lo), d = lg(cv_hi) - a; int i;
    if (d) { for (i = 0; i < n; i++) pt_v[i] = (u8)(((u32)(lg(v[i]) - a) * 255 + d / 2) / d); b_points(n); }
}
/* A curve: its lowest and highest value, then the points */
static void curve(const u32 *v, int n)
{
    cv_lo = 0xFFFFFFFFUL; cv_hi = 0; range(v, n);
    b_num(cv_lo); b_num(cv_hi); points(v, n);
}
static void g_clear(void) { int s, i; D.ata = D.disk = 0; for (s = 0; s < 4; s++) { g_n[s] = 0; for (i = 0; i < PK_BINS; i++) { g_sum[s][i] = 0; g_cnt[s][i] = 0; } } }
static void g_point(void)
{
    u32 i = X->pt_i, n = X->pt_n; u16 b, s = X->pt_ser;
    if (s > 3 || !n || i >= n || i > 0xFFFFFF) return;
    b = (u16)(n > PK_BINS ? i * PK_BINS / n : i);
    if (g_cnt[s][b] < 255) { g_sum[s][b] += X->pt_v; g_cnt[s][b]++; }
    if (b >= g_n[s]) g_n[s] = b + 1;
}
/* A disk graph in at most max points */
static void g_out(int s, int max)
{
    static u32 v[PK_BINS]; u32 sum; u16 i, k, c, m = g_n[s] < max ? g_n[s] : max;
    b_num(m);
    if (!m) return;
    for (i = k = 0; i < m; i++) {
        for (sum = 0, c = 0; k < (u16)((u32)(i + 1) * g_n[s] / m); k++) if (g_cnt[s][k]) { sum += g_sum[s][k] / g_cnt[s][k]; c++; }
        v[i] = c ? sum / c : 0;
    }
    curve(v, m);
}
static u32 xd(u16 off) { return *(u32 __far *)MK_FP(FP_SEG(X), off); }
static u32 to_mb(u32 v) { return v > 40000000UL ? v / 1024 * 100 : v * 100 / 1024; }  /* 0.01 MB/s, as SPEEDSYS's CalcResMem */
static u32 mem_kb(int col, int i) { return to_mb(xd(X->memres + (col * 13 + i) * 4)); }
static int m_curves(void) { return X->flags & 4 ? 6 : 3; }
static int fine_ok(void)
{
    int c, i, n = m_curves();
    if (!X->memres || !xd(X->memres + 13 * 4 + 40)) return 0;
    for (c = 0; c < n; c++) for (i = 0; i < 70; i++) if (!X->mem[c][i]) return 0;
    return 1;
}
/* Memory speeds: move, read, write, and the same with MMX, for blocks of 4 KB to 4 MB:
 * 11 sizes; with fine 1 also those at quarters of a doubling, with 2 at eighths */
static void p_mem(int fine)
{
    static u32 v[81]; u8 __far *f = MK_FP(FP_SEG(X), X->memcache); int c, i, k, n = m_curves(), step = 8 >> (fine ? fine + 1 : 0);
    if (!X->memres || !xd(X->memres + 13 * 4 + 40)) { b_put(0, 1); return; }
    b_put(1, 1); b_put(n == 6, 1);
    for (i = 0; i < 10; i++) b_put(f[i] != 0, 1);   /* the sizes that stand for the caches */
    b_put(fine, 2);
    for (c = 0; c < n; c++) {
        for (i = k = 0; i < 10 && k < 3; i++) if (f[i]) { b_num(mem_kb(c, i)); k++; }
        b_num(mem_kb(c, 10));
        for (i = k = 0; i <= 80; i += step) v[k++] = i & 7 ? to_mb(X->mem[c][(i >> 3) * 7 + (i & 7) - 1]) : mem_kb(c, i >> 3);
        curve(v, k);
    }
}
/* Does the linear read speed make sense? If not, it and its graph are dropped and
 * byte 66 of the drive's results is 1. It must have read something, and can't be
 * much faster than reading the same sectors again, or than memory. The limits are
 * wide: a real drive must never fail. */
static void read_check(void)
{
    u8 __far *r = MK_FP(FP_SEG(X), X->hdres); u32 v = *(u32 __far *)(r + 20), top = *(u32 __far *)(r + 45), buf = *(u32 __far *)(r + 29), m, mem = 0; int i;
    for (i = 0; X->memres && i < 3; i++) if ((m = xd(X->memres + (i * 13 + 10) * 4)) > mem) mem = m;     /* 4 MB block, KB/s */
    r[66] = !v || top >= 999999UL || buf && v / 3 > buf || mem && v / 2 > mem;
    if (!r[66]) return;
    *(u32 __far *)(r + 20) = *(u32 __far *)(r + 41) = *(u32 __far *)(r + 45) = 0; g_n[0] = 0;
}
static void p_disk(int pts)
{
    static const u8 res[16] = {0, 49, 4, 8, 12, 16, 33, 37, 20, 41, 45, 53, 57, 61, 29, 24};
    static const u8 idw[9] = {49, 51, 53, 63, 64, 68, 80, 88, 217};
    static char fw[9]; u8 __far *r = MK_FP(FP_SEG(X), X->hdres); int i;
    b_put(r[28], 2);                                /* not tested, fast, full */
    if (!r[28]) return;
    b_put(r[65] == 1, 1);
    t_off(X->s_drive, 40); t_end();
    b_num(X->tracks * X->heads * X->sects / 2048);
    for (i = 0; i < 16; i++) b_num(*(u32 __far *)(r + res[i]));
    b_put(D.ata, 1);
    if (D.ata) {
        for (i = 0; i < 8; i++) fw[i] = (char)(i & 1 ? id0[23 + i / 2] : id0[23 + i / 2] >> 8);
        t_add(fw, 8); t_end();
        for (i = 0; i < 9; i++) b_num(id0[idw[i]]);
        b_num(D.reg); b_num(D.data); b_num(D.d32); b_num(D.cmd);
    }
    b_put(D.disk, 1);
    if (D.disk) { for (i = 0; i < 3; i++) { b_num(D.n[i]); b_num(D.kb[i]); } b_num(D.iops); }
    for (i = 0; i < 3; i++) g_out(i, pts);
}
static void p_pci(void)
{
    u8 __far *p = MK_FP(X->pciseg, 0); int i, n = X->pciseg ? X->pcin : 0; u32 sub; u16 v = 0x8086;
    b_num(n);
    for (i = 0; i < n; i++, p += X->pcilen) {
        b_put(*(u16 __far *)(p + 7) != v, 1);       /* the same maker as the last one? */
        if (*(u16 __far *)(p + 7) != v) { v = *(u16 __far *)(p + 7); b_put(v, 16); }
        b_put(*(u16 __far *)(p + 9), 16); b_put(p[11], 8);
        /* who made the card: for disk controllers and video cards */
        sub = *(u32 __far *)(p + 12);               /* vendor in the low half */
        if (p[6] || (p[5] != 1 && p[5] != 3) || sub == 0xFFFFFFFFUL) sub = 0;
        b_put(sub != 0, 1); if (sub) b_put(sub, 32);
    }
}
static void p_spd(int names)
{
    static const u8 idx[19] = {2, 3, 4, 5, 6, 9, 10, 13, 17, 18, 23, 25, 27, 28, 29, 30, 31, 126, 127};
    u8 __far *p; int i, k, n = 0;
    for (i = 0; X->spdseg && i < 8; i++) { p = MK_FP(X->spdseg, i * 256); if (*(u16 __far *)p != 0xFFFF) n++; }
    b_put(n, 4);
    for (i = 0; n && i < 8; i++) {
        p = MK_FP(X->spdseg, i * 256);
        if (*(u16 __far *)p == 0xFFFF) continue;
        for (k = 0; k < 19; k++) b_put(p[idx[k]], 8);
        for (k = 0; k < 7 && p[64 + k] == 0x7F; k++) ;
        b_put(k, 3); b_put(p[64 + k], 8);           /* the maker: JEDEC bank and number */
        if (names) t_add((char __far *)p + 73, 18);
        t_end();
    }
}
/* The boot drive's controller, from ctrl.h: 0 none, 1 PCI, its number in the list from 0,
 * 2 the VL-bus chip above, 3 "Legacy IDE", or with a 1 after it "VLB IDE" */
static u8 ct_kind, ct_no;
static u8 cg_kind[6], cg_no[6], cg_in[DR_MAX];      /* the same of every controller; which one each drive is on, FFh none */
static void p_ctrl(void)
{
    b_put(ct_kind, 2);
    if (ct_kind == 1) b_num(ct_no);
    if (ct_kind == 3) b_put(ct_no, 1);
}
/* The emulator: its number in emu.h, 0 none seen, 31 possible */
static void p_emu(void) { emu_id(); b_put(emu_no, 5); }
/* A drive's line in the storage box, without its label: "Hard drive 0 : " or "P:M ATAdevice: " */
static void p_drive(int at, int names)
{
    const char __far *s = MK_FP(FP_SEG(X), ((u16 __far *)MK_FP(FP_SEG(X), X->boxes))[SL_DRV + at]), __far *p;
    while (*s && *s++ != ':') ;
    if (at > 7) {
        while (*s && *s != ' ') s++;
        while (*s == ' ') s++;
        b_put(*s == 'C' ? 1 : *s && s[1] && s[2] && s[3] == 'P' ? 2 : 0, 2);    /* CD-ROM, ATAPI, ATAdevice */
        while (*s && *s++ != ':') ;
    }
    if (names && (at > 7 || at != (X->drive & 7) || !*(u8 __far *)MK_FP(FP_SEG(X), X->hdres + 28))) {
        for (p = s; *p && *p != 23; p++) ;          /* the size, a jump to a column, the model */
        t_add(s, (int)(p - s)); t_add(p, 46);
    }
    t_end();                                        /* the tested drive's is above */
}
/* What was on the screen only: the video memory, the video card, the option ROMs' names, every
 * controller with its drives, the track-to-track graph */
static void p_more(int pts, int names)
{
    u8 __far *p = MK_FP(X->pciseg, 0); int i, g, n = X->pciseg ? X->pcin : 0;
    b_put(1, 1);
    b_num(X->v_kb); b_num(X->v_kbs);
    for (i = 0; i < n && p[5] != 3; i++) p += X->pcilen;
    b_num(i < n ? i + 1 : 0);
    if (i >= n) { t_off(X->s_oem, 32); t_end(); }
    for (i = 0; i < rom_n; i++) { if (names) t_add(rom_nm[i], ROM_NAME); t_end(); }
    b_put(X->drive & 7, 3); b_put(X->nctl, 3);
    for (g = 0; g < X->nctl; g++) {
        ct_kind = cg_kind[g]; ct_no = cg_no[g]; p_ctrl();
        for (i = 0; i < DR_MAX; i++) if (cg_in[i] == g) { b_put(1, 1); b_put(i, 4); p_drive(i, names); }
        b_put(0, 1);
    }
    g_out(3, pts);
}
/* Everything, with at most pts points a drive graph, and 11, 41 or 81 points a
 * memory curve (fine 0, 1, 2); the length of pk_text */
static int p_all(int pts, int names, int fine)
{
    static const char set[] = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ-$*.:";
    const char *s; u32 c, v = 0; u16 w; int i, n, g, t = 0;
    pk_n = 0; t_n = t_sp = 0; if (!fine_ok()) fine = 0;
    b_put(PK_FORMAT, 4);
    for (s = XTVER; *s; s++) if (*s >= '0' && *s <= '9') v = v * 10 + *s - '0';
#if XTBETA
    v = v * 100 + XTBETA;                           /* 480 is 4.80, 48001 its beta 1 */
#endif
    b_num(v);
    b_put(X->flags, 2);
    t_off(X->s_vendor, 20); t_off(X->s_model, 40); t_end();
    v = s_num(X->s_mhz);                            /* an Athlon XP's name has its rating instead */
    b_num(v ? v : (X->c_mhz + 50) / 100);
    b_put(X->flags >> 3, 1);
    if (X->flags & 8) { b_put(c_sig, 28); b_put(X->feature, 32); }
    b_put(X->c_dirok, 1); if (X->c_dirok) { b_put(X->c_dir0, 8); b_put(X->c_dir1, 8); }
    b_num(X->ratio); b_put(X->c_est, 1); b_put(X->c_l1st, 2); b_put(X->c_bugs, 2);
    b_num(X->memmb); b_num(X->l1kb); b_num(X->l2kb); b_num(X->l3kb);
    b_num(s_num(X->s_bench)); b_num(s_num(X->s_band));
    t_off(X->s_bios, 42); t_end(); p_date(X->s_date);
    t_off(X->s_board, 60); t_end(); t_off(X->s_chipset, 50); t_end();
    for (i = 0; i < 3; i++) t_off(X->s_os[i], 30);
    t_end();
    b_num(r_isa); b_num(r_isard);
    b_num(r_pci); b_put(r_pcest, 1); b_num(r_agp); b_put(r_agest, 1);
    b_put(m_ok, 1); if (m_ok) { b_num(m_kb); b_put(m_mode, 2); b_num(m_l1); b_num(m_mb); b_num(m_ram); }
    for (i = 0; i < 3; i++) b_num(vg_kb[i][2]);
    p_mem(fine); p_disk(pts); p_pci(); p_spd(names);
    b_put(rom_n, 4);
    for (i = 0; i < rom_n; i++) { b_put(o_rom[i].at, 7); b_put(o_rom[i].len, 8); b_num(o_rom[i].ns); }
    b_put(vl_id, 5);
    b_num(rom_sys);
    p_ctrl();
    p_emu();
    g = ct_kind; i = ct_no; p_more(pts / 2, names); ct_kind = (u8)g; ct_no = (u8)i;
    g = X->c_feat & 0x10 && X->c_mhz; b_put(g, 1); if (g) b_num(X->c_mhz);    /* Speed via TSC */
    while (pk_n & 7) b_put(0, 1);
    c = crc32(pk, pk_n >> 3); b_put(c, 32);
    /* two bytes make three characters, the first counts least; a byte left over makes two */
    n = pk_n >> 3;
    for (i = 0; i < n; i += 2) {
        w = i + 1 < n ? pk[i] << 8 | pk[i + 1] : pk[i];
        pk_text[t++] = set[w % 41]; w /= 41;
        pk_text[t++] = set[w % 41]; w /= 41;
        if (i + 1 < n) pk_text[t++] = set[w];
    }
    pk_text[t] = 0;
    return t;
}

/* ---- on the screen ---- */
#define QR_AT 38400U                                /* video memory below the 480 lines */
static u8 crt9;
static u8 crtc(int r) { outp(0x3D4, r); return (u8)inp(0x3D5); }
/* w pixels of row y in the part of video memory that isn't shown */
static void bar(int x, int y, int w, int col)
{
    u8 __far *v; int e, i; u8 m; volatile u8 d;
    outpw(0x3CE, 0x0F01); outpw(0x3CE, col << 8);
    for (i = x; i < x + w; ) {
        e = i & 7; m = (u8)(0xFF >> e);
        if (x + w - (i - e) < 8) m &= (u8)(0xFF << (8 - (x + w - (i - e))));
        outpw(0x3CE, m << 8 | 8);
        v = MK_FP(0xA000, QR_AT + y * 80 + (i >> 3)); d = *v; *v = 0;
        i += 8 - e;
    }
    outpw(0x3CE, 0xFF08);
}
/* As many pixels a module as the screen has room for, then the strongest level */
static int choose(int n, int *lv)
{
    int m, v;
    for (m = 8; m >= 4; m--) for (*lv = QR_Q; *lv >= QR_M; --*lv) {
        v = qr_fit(QRURL, n, *lv);
        if (v && (25 + 4 * v) * m <= 480) return m;
    }
    return 0;
}
/* Packs the results into pk_text as the code has them: pixels a module, 0 if it is
 * too long for the screen */
static int qr_lv;                                   /* not on the stack: SS is not DS */
static int qr_pack(void)
{
    static const u8 pts[6] = {100, 80, 80, 50, 50, 25}, fine[6] = {2, 2, 1, 1, 0, 0}; int i, m;
    for (i = m = 0; i < 6 && !m; i++) m = choose(p_all(pts[i], i < 5, fine[i]), &qr_lv);
    if (!m) { qr_lv = QR_L; if (qr_fit(QRURL, p_all(25, 0, 0), qr_lv)) m = 4; }
    return m;
}
/* The same text for the report, which dbcc.net reads: 13 lines of 75 a piece */
static void code_text(int piece)
{
    const char *s; int i;
    if (!piece) { qr_pack(); T(13); T(13); for (s = "Result code:"; *s; s++) T(*s); }
    for (i = 0; i < piece * 975; i++) if (!pk_text[i]) return;
    if (!pk_text[i]) return;
    for (s = pk_text + i, i = 0; *s && i < 975; i++) { if (i % 75 == 0) T(13); T(*s++); }
    if (!*s) T(13);                                 /* an empty line ends it */
    X->text[l_t] = 0;
}
/* The screen shows video memory from QR_AT, each row m lines high. The normal
 * picture stays where it is, so XT_QROFF only has to switch back. */
static void qr_show(void)
{
    int m, s, x, y, x0, y0, rows, r;
    X->nlines = 0;
    m = qr_pack();
    if (!m) return;
    s = qr_make(QRURL, pk_text, qr_lv);
    if (!s) return;
    rows = 479 / m + 1;
    x0 = (640 - (s + 8) * m) / 2 & ~7; y0 = (480 / m - s - 8) / 2;
    for (y = 0; y < rows; y++) {
        bar(0, y, 640, 0);
        if (y < y0 || y >= y0 + s + 8) continue;
        bar(x0, y, (s + 8) * m, 15);                /* 4 light modules all round */
        if (y < y0 + 4 || y >= y0 + s + 4) continue;
        for (x = 0; x < s; x += r) {
            for (r = 1; x + r < s && ((QM(y - y0 - 4, x + r) ^ QM(y - y0 - 4, x)) & 1) == 0; r++) ;
            if (QM(y - y0 - 4, x) & 1) bar(x0 + (x + 4) * m, y, r * m, 0);
        }
    }
    crt9 = crtc(9);
    while (inp(0x3DA) & 8) ;
    while (!(inp(0x3DA) & 8)) ;
    outpw(0x3D4, QR_AT & 0xFF00 | 0x0C); outpw(0x3D4, (QR_AT & 0xFF) << 8 | 0x0D);
    outpw(0x3D4, (crt9 & 0x60 | m - 1) << 8 | 9);
    X->nlines = s;
}
static void qr_off(void)
{
    while (inp(0x3DA) & 8) ;
    while (!(inp(0x3DA) & 8)) ;
    outpw(0x3D4, 0x000C); outpw(0x3D4, 0x000D); outpw(0x3D4, crt9 << 8 | 9);
}
