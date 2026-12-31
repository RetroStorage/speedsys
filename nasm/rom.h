/* The video BIOS and option ROMs from C0000h to EFFFFh, and the system BIOS at
 * F0000h: segment, size, and the time of one access.
 *
 * One byte in every 64 is read, after the caches were filled with other memory,
 * so every read goes to the ROM, or to its copy in memory if it is shadowed.
 * Only bytes the ROM says it has are read; the BIOS read them all when the
 * machine started. */
#define ROM_MAX 12
#define ROM_NAME 21
static struct { u8 at, len; u16 ns; } o_rom[ROM_MAX];           /* 2 KB from C0000h; 512 bytes; 0 not measured */
static int rom_n;
static u16 rom_sys;         /* the system BIOS: ns, 0 not measured */
static char rom_nm[ROM_MAX][ROM_NAME];      /* whose it is, empty if it doesn't say */

/* The name in an option ROM: the product a Plug and Play header gives, or the first of these
 * found in its text, or the text around the word BIOS. Only memory is read */
static void rom_take(char *to, const char __far *p, const char __far *end)
{
    int n = 0, w = 0;
    while (p < end && *p == ' ') p++;
    while (p < end && n < ROM_NAME - 1 && *p >= ' ' && *p < 127 && *p != ',' && *p != '(' && *p != '$') {
        if (*p == ' ') { if (n && to[n - 1] == ' ') break; w = n; }     /* a gap ends it */
        to[n++] = *p++;
    }
    if (n == ROM_NAME - 1 && p < end && *p > ' ' && *p < 127 && *p != ',' && w > 9) n = w;     /* whole words */
    while (n && (to[n - 1] == ' ' || to[n - 1] == '-')) n--;
    to[n] = 0;
}
static void rom_name(int i)
{
    static const char *const known[] = {"XTIDE Universal BIOS", "Adaptec", "BusLogic", "Promise", "Tekram", "Mylex", "Symbios", "NCR",
        "QLogic", "DTC", "Future Domain", "UltraStor", "Western Digital", "HighPoint", "Silicon Image", "CMD Tech", "SIIG",
        "Trantor", "Always", "Ontrack", "3Com", "Realtek", "Novell", "Intel Corp", "BusTek", "BIOS"};
    #define KNOWN (sizeof known / sizeof *known)
    static u8 first[256];
    char __far *rom = MK_FP(0xC000 + o_rom[i].at * 0x80, 0), __far *p; const char __far *end, __far *at = 0;
    char *to = rom_nm[i]; u16 len = o_rom[i].len >= 127 ? 0xFE00 : o_rom[i].len * 512U, n, o; int k, best = KNOWN; const char *s;
    end = rom + len; to[0] = 0;
    n = *(u16 __far *)(rom + 0x1A);
    if (n > 0x1B && n < len - 32 && *(u32 __far *)(rom + n) == 0x506E5024UL) {      /* "$PnP" */
        o = *(u16 __far *)(rom + n + 0x10);
        if (o && o < len) rom_take(to, rom + o, end);
        if (strlen(to) > 3) return;
    }
    for (k = 0; k < KNOWN; k++) first[(u8)known[k][0]] = 1;
    for (n = 3; n < len - 24; n++) {
        if (!first[(u8)rom[n]]) continue;
        for (k = 0; k < best; k++) {
            for (s = known[k], p = rom + n; *s && *s == *p; s++, p++) ;
            if (!*s) { best = k; at = rom + n; break; }
        }
        if (!best) break;
    }
    if (!at) return;
    if (best == KNOWN - 1) {                        /* what is before it, in whole words */
        for (k = 0, p = (char __far *)at; k < 14 && p > rom + 3 && p[-1] >= ' ' && p[-1] < 127; k++) { p--; if (p[0] != ' ' && p[-1] == ' ') at = p; }
        if (k < 14 && *p > '"' && p[1] != ' ') at = p;
    }
    rom_take(to, at, end);
}

#ifndef ROMTEST
void __far __cdecl a_rom(u16 seg, u16 n, int mode);
/* 0.1 ns a read, the fastest of two tries. mode 0 dwords, 1 bytes */
static u32 rom_time(u16 seg, u16 n, int mode)
{
    u16 c0, c1, best = 0xFFFF, base = 0xFFFF, s; int i;
    for (i = 0; i < 2; i++) {
        if (X->memmb >= 4) a_walk(8192, 0, 0x1FFFC0UL, 64, 0, 0);       /* 2 MB */
        else for (s = 0x1000; s < 0x9000; s += 0x1000) a_rom(s, 1024, 0);
        _disable(); c0 = pit(); a_rom(seg, n, mode); c1 = pit(); _enable();
        c0 -= c1; if (c0 < best) best = c0;
        _disable(); c0 = pit(); a_rom(seg, n, 2); c1 = pit(); _enable();
        c0 -= c1; if (c0 < base) base = c0;
    }
    return best > base ? (best - base) * 8381UL / n : 1;
}
static u16 rom_ns(u16 seg, u16 n)
{
    u32 d = rom_time(seg, n, 1);
    return d < 655000UL ? (u16)((d + 5) / 10) : 65500U;
}
static void rom_scan(void)
{
    u16 a; u8 __far *p; int v86 = a_v86();
    rom_n = 0;
    pit2();
    for (a = 0; a < 96 && rom_n < ROM_MAX; ) {
        p = MK_FP(0xC000 + a * 0x80, 0);
        if (*(u16 __far *)p != 0xAA55 || !p[2] || a * 4 + p[2] > 384) { a++; continue; }
        o_rom[rom_n].at = (u8)a; o_rom[rom_n].len = p[2]; o_rom[rom_n].ns = 0;
        if (a >= 16 || rom_n) rom_name(rom_n);
        if (!v86) o_rom[rom_n].ns = rom_ns(FP_SEG(p), p[2] > 128 ? 1024 : p[2] * 8);
        a += (o_rom[rom_n].len + 3) / 4; rom_n++;
    }
    rom_sys = v86 ? 0 : rom_ns(0xF000, 1024);
    pit3();
}
/* Number i of the list, into o_buf; its name. The VGA BIOS if there is one, the
 * mainboard's BIOS, then the others by address. The first ROM, if below C8000h,
 * is the VGA's: that is where a BIOS looks for it */
static int rom_no;          /* rom_item's: its place in o_rom */
static u16 rom_t;           /* and its time */
static const char *rom_item(int i)
{
    static const char hex[] = "0123456789ABCDEF"; const char *s; int k; u16 seg, len, ns;
    int vga = rom_n && o_rom[0].at < 16;
    if (i == vga) { s = "SYS BIOS"; seg = 0xF000; len = 128; ns = rom_sys; }
    else {
        if (i > vga || !vga) i--;
        seg = 0xC000 + o_rom[i].at * 0x80; len = o_rom[i].len; ns = o_rom[i].ns;
        s = !i && vga ? "VGA BIOS" : seg < 0xD000 ? "UserROM" : "OptionROM";
    }
    for (k = 12; k >= 0; k -= 4) o_c(hex[seg >> k & 15]);
    o_s(", "); if (len & 1) o_f(len * 5UL, 1); else o_u(len / 2); o_s("KB");
    if (ns) { o_s(", "); o_u(ns); o_s("ns"); }
    rom_no = i; rom_t = ns;
    return s;
}
static void o_clear(void) { o_n = 0; o_buf[0] = 0; }
/* The report: one a line */
static void rom_report(void)
{
    int i; const char *s;
    for (i = 0; i <= rom_n; i++) {
        s = rom_item(i);
        if (*s != 'V' && *s != 'S' && rom_nm[rom_no][0]) { o_s(", "); o_s(rom_nm[rom_no]); }
        line(s);
    }
}
/* Noticeably slower than the fastest one: twice its time, and 50 ns more */
static int rom_slow(u16 ns)
{
    u16 best = rom_sys; int i;
    for (i = 0; i < rom_n; i++) if (o_rom[i].ns && (!best || o_rom[i].ns < best)) best = o_rom[i].ns;
    return ns / 2 >= best && ns - best >= 50;
}
/* The screen's box: the VGA's, the others, the system's; 47 characters a line. A slow one's time is orange */
static void rom_put(int slot, int i, int no)
{
    const char *s = rom_item(i); int commas = rom_slow(rom_t) ? 0 : 9;
    if (l_t + 80 >= sizeof X->text || X->nlines >= 14) { o_clear(); return; }
    X->line[X->nlines++] = (u16)(FP_OFF(X) + ((char __near *)X->text - (char __near *)X) + l_t);
    if (no && rom_nm[rom_no][0] && strlen(rom_nm[rom_no]) + o_n < 37) { o_c(' '); o_s(rom_nm[rom_no]); }
    T(slot); T(13); T(23); T(3);
    if (no) { for (s = "Opt ROM"; *s; s++) T(*s); T('0' + no); } else while (*s) T(*s++);
    T(':'); T(' ');
    for (s = o_buf; *s; s++) {
        if (commas == 2 && *s == ' ') { T(17); T(15); commas = 9; }
        T(*s);
        if (*s == ' ' && s[-1] == ',' && ++commas == 2) { T(17); T(6); }
    }
    T(0);
    o_clear();
}
static void rom_lines(void)
{
    int i, slot = SL_ROM, no = 0, vga = rom_n && o_rom[0].at < 16;
    if (vga) rom_put(slot++, 0, 0);
    for (i = vga + 1; i <= rom_n && slot < SL_ROM + 7; i++) rom_put(slot++, i, ++no);
    rom_put(slot, vga, 0);
}
#endif
