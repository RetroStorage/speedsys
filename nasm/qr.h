/* QR code encoder: levels L, M and Q, versions 1-23 (ISO/IEC 18004).
 * qr_fit(prefix, n, level): the version for the prefix and n characters more,
 * 0: too long. qr_make(prefix, text, level) -> size in modules, 0: too long.
 * The text is alphanumeric; the prefix may have any characters.
 * QM(y,x): bit 0 dark, bit 1 part of a fixed pattern. QM, qr_cw and qr_out
 * are in QR_BUF, 16 KB the program sets aside. */
#define QR_VMAX 23
#define QR_MAX 109
#define QM(y, x) (QR_BUF[(unsigned)(y) * QR_MAX + (x)])
#define qr_cw  (QR_BUF + 12000)
#define qr_out (QR_BUF + 13400)
#define qr_e   (QR_BUF + 14800)
static unsigned char gf_exp[256], gf_log[256];
static const char qr_set[] = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:";
#define QR_L 0
#define QR_M 1
#define QR_Q 2
static const unsigned short qr_tot[24] = {0, 26, 44, 70, 100, 134, 172, 196, 242, 292, 346, 404, 466, 532,
    581, 655, 733, 815, 901, 991, 1085, 1156, 1258, 1364};       /* codewords */
static const unsigned char qr_ec[3][24] = {                     /* error correction codewords per block */
    {0,  7, 10, 15, 20, 26, 18, 20, 24, 30, 18, 20, 24, 26, 30, 22, 24, 28, 30, 28, 28, 28, 28, 30},
    {0, 10, 16, 26, 18, 24, 16, 18, 22, 22, 26, 30, 22, 22, 24, 24, 28, 28, 26, 26, 26, 26, 28, 28},
    {0, 13, 22, 18, 26, 18, 24, 18, 22, 20, 24, 28, 26, 24, 20, 30, 24, 28, 28, 26, 30, 28, 30, 30}};
static const unsigned char qr_blk[3][24] = {                    /* blocks */
    {0, 1, 1, 1, 1, 1, 2, 2, 2, 2, 4, 4, 4, 4, 4, 6, 6, 6, 6, 7, 8, 8, 9, 9},
    {0, 1, 1, 1, 2, 2, 4, 4, 4, 5, 5, 5, 8, 9, 9, 10, 10, 11, 13, 14, 16, 17, 17, 18},
    {0, 1, 1, 2, 2, 4, 4, 6, 6, 8, 8, 8, 10, 12, 16, 12, 17, 16, 18, 21, 20, 23, 23, 25}};
static const unsigned char qr_al[24][5] = {{0},{0},{6,18},{6,22},{6,26},{6,30},{6,34},{6,22,38},{6,24,42},
    {6,26,46},{6,28,50},{6,30,54},{6,32,58},{6,34,62},{6,26,46,66},{6,26,48,70},{6,26,50,74},{6,30,54,78},
    {6,30,56,82},{6,30,58,86},{6,34,62,90},{6,28,50,72,94},{6,26,50,74,98},{6,30,54,78,102}};
static unsigned qr_bit;

static void qr_put(unsigned v, int n)
{
    while (n--) { if (v >> n & 1) qr_cw[qr_bit >> 3] |= 0x80 >> (qr_bit & 7); qr_bit++; }
}
static int qr_idx(int c)
{
    int i;
    for (i = 0; i < 45; i++) if (qr_set[i] == c) return i;
    return -1;
}
static unsigned char gf_mul(unsigned a, unsigned b)
{
    return a && b ? gf_exp[(gf_log[a] + gf_log[b]) % 255] : 0;
}
static void gf_init(void)
{
    unsigned i, x = 1;
    for (i = 0; i < 255; i++) { gf_exp[i] = (unsigned char)x; gf_log[x] = (unsigned char)i; x <<= 1; if (x & 256) x ^= 0x11D; }
}
/* n error correction codewords of len data codewords */
static void qr_rs(const unsigned char QR_FAR *d, int len, int n, unsigned char QR_FAR *ec)
{
    static unsigned char g[32];
    int i, j; unsigned char f;
    for (i = 0; i <= n; i++) g[i] = 0;
    g[0] = 1;                               /* g[i]: coefficient of x^(degree-i) */
    for (i = 0; i < n; i++) for (j = i + 1; j > 0; j--) g[j] ^= gf_mul(g[j - 1], gf_exp[i]);
    for (i = 0; i < n; i++) ec[i] = 0;
    while (len--) {
        f = *d++ ^ ec[0];
        for (i = 0; i < n - 1; i++) ec[i] = ec[i + 1] ^ gf_mul(f, g[i + 1]);
        ec[n - 1] = gf_mul(f, g[n]);
    }
}
static unsigned long qr_bch(unsigned long v, unsigned long poly, int deg)
{
    unsigned long r = v << deg; int i;
    for (i = 17; i >= deg; i--) if (r >> i & 1) r ^= poly << (i - deg);
    return v << deg | r;
}
static void qr_fix(int x, int y, int dark) { QM(y, x) = (unsigned char)(2 | (dark != 0)); }
static void qr_format(int s, int lv, int mask)
{
    unsigned f = (unsigned)qr_bch((unsigned)(lv == QR_L ? 8 : lv == QR_Q ? 24 : 0) | mask, 0x537, 10) ^ 0x5412;
    int i;
    for (i = 0; i < 15; i++) {
        int b = f >> i & 1;
        if (i < 6) qr_fix(8, i, b); else if (i < 8) qr_fix(8, i + 1, b);
        else if (i == 8) qr_fix(7, 8, b); else qr_fix(14 - i, 8, b);
        if (i < 8) qr_fix(s - 1 - i, 8, b); else qr_fix(8, s - 15 + i, b);
    }
    qr_fix(8, s - 8, 1);
}
static int qr_mask(int k, int x, int y)
{
    switch (k) {
    case 0: return !((x + y) & 1);
    case 1: return !(y & 1);
    case 2: return !(x % 3);
    case 3: return !((x + y) % 3);
    case 4: return !((y / 2 + x / 3) & 1);
    case 5: return !(x * y % 2 + x * y % 3);
    case 6: return !((x * y % 2 + x * y % 3) & 1);
    }
    return !(((x + y) % 2 + x * y % 3) & 1);
}
static void qr_flip(int s, int k)
{
    int x, y;
    for (y = 0; y < s; y++) for (x = 0; x < s; x++) if (!(QM(y, x) & 2) && qr_mask(k, x, y)) QM(y, x) ^= 1;
}
static long qr_penalty(int s)
{
    long p = 0; int x, y, d, run, last, b, dark = 0; unsigned h;
    for (d = 0; d < 2; d++) for (y = 0; y < s; y++) {
        run = 0; last = -1; h = 0;
        for (x = 0; x < s; x++) {
            b = (d ? QM(x, y) : QM(y, x)) & 1;
            if (b == last) { if (++run == 5) p += 3; else if (run > 5) p++; } else { run = 1; last = b; }
            h = (h << 1 | b) & 0x7FF;
            if (x >= 10 && (h == 0x5D0 || h == 0x05D)) p += 40;
        }
    }
    for (y = 0; y < s; y++) for (x = 0; x < s; x++) {
        b = QM(y, x) & 1; dark += b;
        if (x && y && b == (QM(y-1, x) & 1) && b == (QM(y, x-1) & 1) && b == (QM(y-1, x-1) & 1)) p += 3;
    }
    d = (int)((long)dark * 20 / ((long)s * s)) - 10;
    if (d < 0) d = -d - 1;
    return p + d * 10;
}
static int qr_cap(int v, int lv) { return (qr_tot[v] - qr_ec[lv][v] * qr_blk[lv][v]) * 8; }
static int qr_alnum(const char *t) { while (*t) if (qr_idx(*t++) < 0) return 0; return 1; }
static int qr_fit(const char *u, int n, int lv)
{
    int v, p = 0, a = qr_alnum(u); long b;
    while (u[p]) p++;
    if (a) n += p;
    for (v = 1; v <= QR_VMAX; v++) {
        b = 4 + (v < 10 ? 9 : 11) + n / 2 * 11L + (n & 1) * 6;
        if (!a) b += 4 + (v < 10 ? 8 : 16) + p * 8L;
        if (b <= qr_cap(v, lv)) return v;
    }
    return 0;
}
static int qr_make(const char *u, const char *t, int lv)
{
    int v, s, n = 0, np = 0, i, j, x, y, k, best, nb, ec, data, cap, sh, up, c;
    long p, bp;
    static int off[26];
    while (t[n]) if (qr_idx(t[n++]) < 0) return 0;
    if (!(v = qr_fit(u, n, lv))) return 0;
    cap = qr_cap(v, lv);
    gf_init();
    for (i = 0; i < 1364; i++) qr_cw[i] = 0;
    qr_bit = 0;
    c = -1;                                 /* c: a character waiting for its pair */
    while (u[np]) np++;
    if (qr_alnum(u)) { qr_put(2, 4); qr_put(np + n, v < 10 ? 9 : 11); }
    else {
        qr_put(4, 4); qr_put(np, v < 10 ? 8 : 16);
        while (*u) qr_put((unsigned char)*u++, 8);
        qr_put(2, 4); qr_put(n, v < 10 ? 9 : 11);
    }
    for (;;) {
        if (!*u) { u = t; t = ""; if (!*u) break; }
        i = qr_idx(*u++);
        if (c < 0) c = i; else { qr_put(c * 45 + i, 11); c = -1; }
    }
    if (c >= 0) qr_put(c, 6);
    qr_bit += cap - (int)qr_bit < 4 ? cap - qr_bit : 4;
    qr_bit = (qr_bit + 7) & ~7u;
    for (i = 0; (int)qr_bit < cap; i++) qr_put(i & 1 ? 0x11 : 0xEC, 8);
    /* blocks: the short ones first; interleave */
    nb = qr_blk[lv][v]; ec = qr_ec[lv][v]; data = cap / 8; sh = data / nb; k = 0;
    for (i = 0; i < nb; i++) { off[i] = k; j = sh + (i >= nb - data % nb); qr_rs(qr_cw + k, j, ec, qr_e + i * 30); k += j; }
    off[nb] = k; k = 0;
    for (j = 0; j <= sh; j++) for (i = 0; i < nb; i++) if (off[i] + j < off[i + 1]) qr_out[k++] = qr_cw[off[i] + j];
    for (j = 0; j < ec; j++) for (i = 0; i < nb; i++) qr_out[k++] = qr_e[i * 30 + j];
    /* fixed patterns */
    s = 17 + 4 * v;
    for (y = 0; y < s; y++) for (x = 0; x < s; x++) QM(y, x) = 0;
    for (i = 0; i < s; i++) { qr_fix(i, 6, !(i & 1)); qr_fix(6, i, !(i & 1)); }
    for (k = 0; k < 3; k++) for (y = -1; y < 8; y++) for (x = -1; x < 8; x++) {
        i = x + (k == 1 ? s - 7 : 0); j = y + (k == 2 ? s - 7 : 0);
        if (i < 0 || j < 0 || i >= s || j >= s) continue;
        qr_fix(i, j, x >= 0 && x < 7 && y >= 0 && y < 7 && (x == 0 || x == 6 || y == 0 || y == 6 ||
               (x > 1 && x < 5 && y > 1 && y < 5)));
    }
    if (v > 1) for (i = 0; i < 5; i++) for (j = 0; j < 5; j++) {
        int cx = qr_al[v][i], cy = qr_al[v][j];
        if (!cx || !cy || (cx == 6 && cy == 6) || (cx == 6 && cy == s - 7) || (cx == s - 7 && cy == 6)) continue;
        for (y = -2; y < 3; y++) for (x = -2; x < 3; x++)
            qr_fix(cx + x, cy + y, x == -2 || x == 2 || y == -2 || y == 2 || (!x && !y));
    }
    if (v > 6) {
        unsigned long vi = qr_bch(v, 0x1F25, 12);
        for (i = 0; i < 18; i++) { k = (int)(vi >> i & 1); qr_fix(i / 3, s - 11 + i % 3, k); qr_fix(s - 11 + i % 3, i / 3, k); }
    }
    qr_format(s, lv, 0);
    /* the data, in two-module columns from the lower right */
    i = 0; up = 1;
    for (x = s - 1; x > 0; x -= 2) {
        if (x == 6) x--;
        for (k = 0; k < s; k++) for (c = 0; c < 2; c++) {
            y = up ? s - 1 - k : k;
            if (QM(y, x - c) & 2) continue;
            if (i < (int)qr_tot[v] * 8) { QM(y, x - c) = qr_out[i >> 3] >> (7 - (i & 7)) & 1; i++; }
        }
        up = !up;
    }
    best = 0; bp = 0x7FFFFFFFL;
    for (k = 0; k < 8; k++) {
        qr_flip(s, k); qr_format(s, lv, k);
        p = qr_penalty(s);
        if (p < bp) { bp = p; best = k; }
        qr_flip(s, k);
    }
    qr_flip(s, best); qr_format(s, lv, best);
    return s;
}
/* CRC-32 (the ZIP and Ethernet one) */
static unsigned long crc32(const unsigned char *t, int n)
{
    unsigned long c = 0xFFFFFFFFUL; int i;
    while (n--) { c ^= *t++; for (i = 0; i < 8; i++) c = c & 1 ? c >> 1 ^ 0xEDB88320UL : c >> 1; }
    return ~c;
}
