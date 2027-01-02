/* The chipset of a board from before PCI. These chips have no ID register, but
 * for a few. So a chip is named by where its registers are: the ports, and which
 * indexes hold something. The BIOS naming it too, or else the tightest range,
 * decides between chips that look alike.
 *
 * It writes index ports and port 80h, never a chipset register. An empty
 * address gives back what was on the bus last, so every register is read after
 * 55h and after AAh was put there. Not under V86 mode or on a Micro Channel
 * machine. Ranges and IDs: 86Box's chipset sources (facts only) and the OPTi,
 * SiS and VIA data books; the method is Flex BIOS's CREGDUMP.
 * tests/chiptest.c runs it on a board without DOS. */
#ifndef POST
#define POST(code, detail)
#endif
#define CH_OPTI 0                   /* the ports */
#define CH_23   1
#define CH_A8   2
#define CH_EC   3
#define CH_F2   4
#define CH_1ED  5
static const struct { u16 index, data, n; } ch_port[6] = {
    {0x22, 0x24, 256}, {0x22, 0x23, 0xC0}, {0xA8, 0xA9, 0xA0},      /* C0h up at 23h: Cyrix CPUs */
    {0xEC, 0xED, 0x25}, {0xF2, 0xF3, 0x40}, {0x1ED, 0x1EF, 8}};     /* never EEh, EFh: A20 and CPU reset */
struct chip {
    u8 port, lo, hi, lo2, hi2;      /* its registers; FFh, 00h: no second range */
    u8 idx, mask, id;               /* an ID register; mask 0: none */
    const char *key, *maker, *model;        /* text its BIOS may have; the name */
};
#define NO2  0xFF, 0
#define NOID 0, 0, 0
static const struct chip chips[] = {
    {CH_OPTI, 0x10, 0x14, NO2, NOID, "283", "OPTi", "82C283"},
    {CH_OPTI, 0x10, 0x1C, 0, 1, NOID, "381", "OPTi", "82C381"},
    {CH_OPTI, 0x10, 0x1C, 0, 1, NOID, "481", "OPTi", "82C481"},
    {CH_OPTI, 0x10, 0x1C, 0, 1, NOID, "491", "OPTi", "82C491"},
    {CH_OPTI, 0x20, 0x2B, NO2, NOID, "391", "OPTi", "82C391"},
    {CH_OPTI, 0x20, 0x2B, NO2, NOID, "OPWB3", "OPTi", "82C391"},
    {CH_OPTI, 0x20, 0x2B, NO2, NOID, "493", "OPTi", "82C493"},
    {CH_OPTI, 0x20, 0x2B, NO2, NOID, "495", "OPTi", "82C495"},
    {CH_OPTI, 0x20, 0x2C, NO2, NOID, "291", "OPTi", "82C291"},
    {CH_OPTI, 0x20, 0x2D, NO2, NOID, "499", "OPTi", "82C499"},
    {CH_OPTI, 0x20, 0x2F, 0xE0, 0xEF, NOID, "895", "OPTi", "82C895"},
    {CH_OPTI, 0x20, 0x2F, 0xE0, 0xEF, NOID, "802", "OPTi", "82C802G"},
    {CH_OPTI, 0x70, 0x7B, NO2, NOID, "498", "OPTi", "82C498"},
    {CH_23, 0x10, 0x15, NO2, NOID, "6000", "ETEQ", "ET6000"},
    {CH_23, 0x00, 0x43, NO2, NOID, "1409", "ALi", "M1409"},
    {CH_23, 0x10, 0x4A, 0x57, 0x57, NOID, "1429", "ALi", "M1429"},
    {CH_23, 0x10, 0x57, 0x00, 0x0F, NOID, "M1429", "ALi", "M1429 + M1435"},
    {CH_23, 0x10, 0x7F, NO2, NOID, "1217", "ALi", "M1217"},
    {CH_23, 0x10, 0x1F, NO2, NOID, "596", "Contaq", "82C596"},
    {CH_23, 0x10, 0x1F, 0x60, 0x7C, NOID, "597", "Contaq", "82C597"},
    {CH_23, 0x05, 0x1C, NO2, NOID, "4031", "C&T", "CS4031"},
    {CH_23, 0x04, 0x2A, NO2, NOID, "8230", "C&T", "CS8230"},
    {CH_23, 0x60, 0x6F, NO2, NOID, "NEAT", "C&T", "CS8221 NEAT"},
    {CH_23, 0x40, 0x4F, NO2, NOID, "SCAT", "C&T", "SCAT"},
    {CH_23, 0x40, 0x64, NO2, NOID, "836", "C&T", "SCATsx"},
    {CH_23, 0x60, 0x71, 0, 0, NOID, "401", "SiS", "85C401"},
    {CH_23, 0x50, 0x61, NO2, NOID, "461", "SiS", "85C461"},
    {CH_23, 0x50, 0x61, NO2, NOID, "460", "SiS", "85C460"},
    {CH_23, 0x50, 0x76, 0x1C, 0x1C, NOID, "471", "SiS", "85C471"},
    {CH_23, 0x00, 0x1F, 0x80, 0x8F, NOID, "RABBIT", "SiS", "85C310 Rabbit"},
    {CH_A8, 0x00, 0x7F, 0x80, 0x9F, NOID, "VT82", "VIA", "VT82C486/495"},
    {CH_A8, 0x00, 0x7F, 0x80, 0x9F, 0, 0xF0, 0x70, "496", "VIA", "VT82C496G"},
    {CH_A8, 0x00, 0x7F, 0x80, 0x9F, 0, 0xF0, 0x90, "496", "VIA", "VT82C496G"},
    {CH_A8, 0x00, 0x7F, 0x80, 0x9F, NOID, "VT496", "VIA", "VT82C496G"},
    {CH_A8, 0x00, 0x45, NO2, NOID, "SYMPH", "Symphony", "SL82C461"},
    {CH_EC, 0x00, 0x24, NO2, 0, 0xFF, 0x90, "82C480", "VLSI", "VL82C480"},
    {CH_EC, 0x00, 0x24, NO2, 0, 0xFF, 0x98, "82C486", "VLSI", "VL82C486"},
    {CH_EC, 0x00, 0x16, NO2, NOID, "SCAMP", "VLSI", "VL82C310 SCAMP"},
    {CH_F2, 0x00, 0x1B, NO2, NOID, "2168", "ACC", "2046/2168"},
    {CH_F2, 0x20, 0x3F, NO2, NOID, "2036", "ACC", "2036"},
    {CH_1ED, 0x00, 0x07, NO2, NOID, "HEADLAND", "Headland", "HT18/HT21"}};
#define CHIPS (sizeof chips / sizeof *chips)
/* Text that opens the ports few boards have */
static const struct { const char *key; u8 port; } ch_gate[] = {
    {"VLSI", CH_EC}, {"82C480", CH_EC}, {"82C486", CH_EC}, {"SCAMP", CH_EC}, {"82C31", CH_EC},
    {"ACC", CH_F2}, {"2168", CH_F2}, {"2036", CH_F2}, {"2046", CH_F2}, {"HEADLAND", CH_1ED}, {"Headland", CH_1ED}};
#define CH_KEYS (CHIPS + sizeof ch_gate / sizeof *ch_gate)
static u8 ch_val[256], ch_has[256];                 /* ch_has: neither empty, 00h nor FFh */
static u8 ch_said[CH_KEYS], ch_first[256];          /* the BIOS has key i; a key begins with this */
static u8 ch_fit[CHIPS];
static u8 ch_odd[8][2], ch_nodd;                    /* registers an OPTi has and its entry here has not: index, value */

static const char *ch_key(int i) { return i < CHIPS ? chips[i].key : ch_gate[i - CHIPS].key; }
static int ch_digit(int c) { return c >= '0' && c <= '9'; }
/* Which keys are in the BIOS, E0000h to FFFFFh. A number has to be the whole
 * number: no 802 in 80286 */
static void ch_bios(void)
{
    u8 __far *p; u16 s, o, end; int i, k; const char *q;
    memset(ch_said, 0, sizeof ch_said); memset(ch_first, 0, sizeof ch_first);
    for (i = 0; i < CH_KEYS; i++) ch_first[(u8)*ch_key(i)] = 1;
    for (s = 0; s < 2; s++) {
        p = MK_FP(s ? 0xF000 : 0xE000, 0); end = 0xFFF0;
        for (o = 1; o < end; o++) {
            if (!ch_first[p[o]]) continue;
            for (i = 0; i < CH_KEYS; i++) {
                q = ch_key(i);
                if (ch_said[i] || (u8)*q != p[o]) continue;
                for (k = 1; q[k] && (u8)q[k] == p[o + k]; k++) ;
                if (q[k] || ch_digit(*q) && ch_digit(p[o - 1]) || ch_digit(q[k - 1]) && ch_digit(p[o + k])) continue;
                ch_said[i] = 1;
            }
        }
    }
}
/* 1: port at is the interrupt controller's mask register again, as on the first
 * ATs: an index there would set it up anew. Its mask shows through then */
static int ch_mirror(u16 mask, u16 at)
{
    u8 m, a, b;
    _disable();
    m = (u8)inp(mask);
    outp(mask, m ^ 0x80); outp(0x80, 0x55); a = (u8)inp(at);
    outp(mask, m);        outp(0x80, 0xAA); b = (u8)inp(at);
    _enable();
    return a == (u8)(m ^ 0x80) && b == m;
}
static u8 ch_read(int port, u16 i, u8 bus)
{
    u8 v;
    _disable();
    outp(ch_port[port].index, (u8)i);
    if (port == CH_A8) { inp(0xE1); inp(0xE1); }    /* VIA wants two of these after an index */
    outp(0x80, bus); v = (u8)inp(ch_port[port].data);
    _enable();
    return v;
}
/* Reads all indexes; 1: it looks like a chipset, at least 3 values, not all the same.
 * What more than half of the indexes give is what the port gives without a
 * register: a real OPTi 495 board has 25h or 35h there, changing by itself. So
 * bits that change between two equal reads don't count when values are compared */
static int ch_scan(int port)
{
    static u16 cnt[256]; u16 i; u8 a, b, c, loose = 0; int n = 0, differ = 0, none = -1; u8 first = 0;
    memset(ch_has, 0, sizeof ch_has); memset(cnt, 0, sizeof cnt);
    for (i = 0; i < ch_port[port].n; i++) {
        POST(0x50 + port, i);
        a = ch_read(port, i, 0x55); b = ch_read(port, i, 0xAA);
        c = ch_read(port, i, 0x55); ch_val[i] = b;
        if (a != b && c == a) {                     /* it follows the bus, or a loose bit did it by chance */
            for (n = 0; n < 6 && ch_read(port, i, 0x55) == a && ch_read(port, i, 0xAA) == b; n++) ;
            if (n == 6) continue;
            loose |= a ^ b;
        }
        loose |= a ^ c;
        if (port == CH_23 && i == 1) continue;      /* the 82C206's */
        if (!b || b == 0xFF) continue;
        ch_has[i] = 1;
    }
    for (a = loose, n = 0; a; a &= a - 1) n++;
    if (n > 2) loose = 0;                           /* not a value with a loose bit, but no value at all */
    for (i = 0; i < ch_port[port].n; i++) if (ch_has[i]) cnt[ch_val[i] & ~loose]++;
    for (i = 0; i < 256; i++) if (cnt[i] > ch_port[port].n / 2) none = i;
    for (i = 0, n = 0; i < ch_port[port].n; i++) {
        if (!ch_has[i]) continue;
        b = ch_val[i] & ~loose;
        if (b == none) { ch_has[i] = 0; continue; }
        if (!n++) first = b; else if (b != first) differ = 1;
    }
    return n >= 3 && differ;
}
static int ch_fits(const struct chip *c, int port)
{
    u16 i;
    if (c->port != port || c->mask && ch_has[c->idx] && (ch_val[c->idx] & c->mask) != c->id) return 0;
    for (i = 0; i < 256; i++) if (ch_has[i] && !(i >= c->lo && i <= c->hi || i >= c->lo2 && i <= c->hi2)) return 0;
    return 1;
}
static char __far *ch_out;
static void ch_puts(const char *s) { while (*s) *ch_out++ = *s++; *ch_out = 0; }
/* The name into out, 48 characters at most; "?": by its registers alone. pci: only the ports
 * of the usual chips */
static void chip_find(int pci, char __far *out)
{
    int port, i, k, n, by, best = -1, bestby = -1; u16 size, min;
    *out = 0;
    ch_bios();
    for (port = 0; port < 6; port++) {
        if (port <= CH_23 && ch_mirror(0x21, 0x23) || port == CH_A8 && ch_mirror(0xA1, 0xA3)) continue;
        if (port >= CH_EC) {
            for (i = CHIPS, k = 0; i < CH_KEYS; i++) if (ch_said[i] && ch_gate[i - CHIPS].port == port) k = 1;
            if (!k || pci) continue;
        }
        if (!ch_scan(port)) continue;
        min = 0xFFFF; best = -1; by = -1;
        for (i = 0; i < CHIPS; i++) {
            ch_fit[i] = (u8)ch_fits(chips + i, port);
            if (!ch_fit[i]) continue;
            k = chips[i].mask && ch_has[chips[i].idx] ? 2 : ch_said[i];
            size = chips[i].hi - chips[i].lo + (chips[i].hi2 >= chips[i].lo2 ? chips[i].hi2 - chips[i].lo2 + 1 : 0);
            if (k > by || k == by && size < min) { by = k; min = size; best = i; }
        }
        if (best < 0 ? port != CH_OPTI || bestby >= 0 : by <= bestby) continue;
        ch_out = out; *out = 0;
        if (best < 0) {                             /* more registers than the chip should have: by the BIOS alone */
            for (i = 0; i < CHIPS && !(chips[i].port == CH_OPTI && ch_said[i]); i++) ;
            for (k = 0; k < 256 && ch_nodd < 8; k++)
                if (ch_has[k] && !(i < CHIPS && (k >= chips[i].lo && k <= chips[i].hi || k >= chips[i].lo2 && k <= chips[i].hi2))) {
                    ch_odd[ch_nodd][0] = (u8)k; ch_odd[ch_nodd++][1] = ch_val[k];
                }
            if (i < CHIPS) { ch_puts("OPTi "); ch_puts(chips[i].model); bestby = 1; }
            else { ch_puts("OPTi, not a known one"); bestby = 0; }
            continue;
        }
        bestby = by;
        ch_puts(chips[best].maker); ch_puts(" "); ch_puts(chips[best].model);
        if (!by) {                                  /* the others with the same registers */
            for (i = best + 1, n = 0; i < CHIPS && n < 3; i++) {
                size = chips[i].hi - chips[i].lo + (chips[i].hi2 >= chips[i].lo2 ? chips[i].hi2 - chips[i].lo2 + 1 : 0);
                for (k = 0; k < i && !(ch_fit[k] && !strcmp(chips[k].model, chips[i].model)); k++) ;
                if (!ch_fit[i] || size != min || k < i || strcmp(chips[i].maker, chips[best].maker)) continue;
                ch_puts("/"); ch_puts(chips[i].model + (chips[i].model[2] == 'C' ? 3 : chips[i].model[4] == 'C' ? 5 : 0)); n++;
            }
            ch_puts("?");
        }
        if (port == CH_A8 && chips[best].maker[0] == 'V')
            for (i = 0x80; i < 0xA0; i++) if (ch_has[i]) { ch_puts(" + VT82C505"); break; }
        if (bestby == 2) break;
    }
}
