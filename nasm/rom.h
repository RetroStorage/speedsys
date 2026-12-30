/* The video BIOS and option ROMs from C0000h to EFFFFh, and the system BIOS at
 * F0000h: segment, size, and the time of one access.
 *
 * One byte in every 64 is read, after the caches were filled with other memory,
 * so every read goes to the ROM, or to its copy in memory if it is shadowed.
 * Only bytes the ROM says it has are read; the BIOS read them all when the
 * machine started. */
#define ROM_MAX 12
#define ROM_ROW 45          /* on the screen: between the processor's bar and the drive's */
#define ROM_ROWS 3          /* a the frame around them takes the fourth */
static struct { u8 at, len; u16 ns; } o_rom[ROM_MAX];           /* 2 KB from C0000h; 512 bytes; 0 not measured */
static int rom_n;
static u16 rom_sys;         /* the system BIOS: ns, 0 not measured */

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
        if (!v86) o_rom[rom_n].ns = rom_ns(FP_SEG(p), p[2] > 128 ? 1024 : p[2] * 8);
        a += (o_rom[rom_n].len + 3) / 4; rom_n++;
    }
    rom_sys = v86 ? 0 : rom_ns(0xF000, 1024);
    pit3();
}
/* Number i of the list, into o_buf; its name. The VGA BIOS if there is one, the
 * mainboard's BIOS, then the others by address. The first ROM, if below C8000h,
 * is the VGA's: that is where a BIOS looks for it */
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
    o_c(','); if (len & 1) o_f(len * 5UL, 1); else o_u(len / 2); o_s("KB");
    if (ns) { o_c(','); o_u(ns); o_s("ns"); }
    return s;
}
static void o_clear(void) { o_n = 0; o_buf[0] = 0; }
/* The report: one a line */
static void rom_report(void) { int i; for (i = 0; i <= rom_n; i++) line(rom_item(i)); }
/* The screen: two columns, down the first and then the second. If there
 * are more than six, the last place says so. A row has room for 59 characters */
static void rom_lines(void)
{
    int n = rom_n + 1, rows = ROM_ROWS, r, c, i, k, w[2]; const char *s;
    for (c = 0; c < 2; c++)
        for (w[c] = 0, i = c * rows; i < n && i < (c + 1) * rows && !(i == rows * 2 - 1 && n > rows * 2); i++) {
            k = strlen(rom_item(i)); o_clear(); if (k > w[c]) w[c] = k;
        }
    for (r = 0; r < rows && r < n; r++) {
        if (l_t + 80 >= sizeof X->text || X->nlines >= 14) return;
        X->line[X->nlines++] = (u16)(FP_OFF(X) + ((char __near *)X->text - (char __near *)X) + l_t);
        T(17); T(15); T(22); T(3); T(ROM_ROW + r); T(18);
        for (c = 0; c < 2 && (i = c * rows + r) < n; c++) {
            if (c) { T(23); T(32); }
            if (i == rows * 2 - 1 && n > rows * 2) { o_u(n - i); o_s(" more, see the report"); }
            else {
                s = rom_item(i);
                for (k = 0; k < w[c]; k++) T(*s ? *s++ : ' ');
                T(':'); T(' ');
            }
            for (s = o_buf; *s; s++) T(*s);
            o_clear();
        }
        T(0);
    }
}
