/* How fast the processor writes to video memory, in three modes with 256 colours:
 *   13h   320x200, four planes in a chain. Any VGA
 *   X     320x240, the chain off and all four planes written at once. Any VGA. The speed
 *         is that of the bytes written; each is four pixels here
 *   101h  640x480, set by a VESA BIOS that has it, which takes a card with 512 KB
 * Each with writes of 8, 16 and 32 bits to the first 64 KB at A0000h, 8 KB at a time with
 * interrupts off, for 50 ms, three pictures or so: the picture is read from the same memory.
 * It runs before the program's own screen; speedsys.asm sets the mode again afterwards. */
#define VG_PART 8192U
/* vg_kb: mode; width: KB/s, 0 not tested */
static void vg_b(u8 __far *to, u16 v, u16 n);
#pragma aux vg_b = 0xFC 0xF3 0xAA parm [es di] [ax] [cx] modify [di cx];
static void vg_w(u8 __far *to, u16 v, u16 n);
#pragma aux vg_w = 0xFC 0xD1 0xE9 0xF3 0xAB parm [es di] [ax] [cx] modify [di cx];
static void vg_d(u8 __far *to, u16 v, u16 n);
#pragma aux vg_d = 0xFC 0xC1 0xE9 0x02 0x89 0xC2 0x66 0xC1 0xE0 0x10 0x89 0xD0 0x66 0xF3 0xAB \
    parm [es di] [ax] [cx] modify [ax dx di cx];
static u32 vg_run(int width)
{
    u32 t = 0; u16 kb = 0, at = 0, a, b, v = 0;
    pit2();
    do {
        u8 __far *to = MK_FP(0xA000, at);
        if (!at) v += 0x0909;                       /* something to look at */
        _disable(); a = pit();
        if (width == 0) vg_b(to, v, VG_PART); else if (width == 1) vg_w(to, v, VG_PART); else vg_d(to, v, VG_PART);
        b = pit(); _enable();
        t += (u16)(a - b); at += VG_PART; kb += VG_PART / 1024;
    } while (t < 60000UL && kb < 3584);             /* 3584 KB x 1193182 still fits */
    pit3();
    return t ? kb * 1193182UL / t : 0;
}
static void vg_modex(void)                          /* from mode 13h, as Michael Abrash did it */
{
    static const u16 crt[] = {0x0D06, 0x3E07, 0x4109, 0xEA10, 0xAC11, 0xDF12, 0x0014, 0xE715, 0x0616, 0xE317}; int i;
    outpw(0x3C4, 0x0604); outpw(0x3C4, 0x0100); outp(0x3C2, 0xE3); outpw(0x3C4, 0x0300);
    outp(0x3D4, 0x11); outp(0x3D5, inp(0x3D5) & 0x7F);
    for (i = 0; i < sizeof crt / sizeof *crt; i++) outpw(0x3D4, crt[i]);
    outpw(0x3C4, 0x0F02);
}
static int vg_vesa(void)                            /* sets mode 101h, 1 if it is there */
{
    static struct rg r; u16 __far *m = MK_FP(X->work, 0);
    m[0] = 0;
    r.ax = 0x4F01; r.cx = 0x101; r.es = X->work; r.di = 0; a_int(0x10, &r);
    if (r.ax != 0x4F || !(m[0] & 1) || (m[1] & 5) != 5 || m[4] != 0xA000) return 0;    /* window A there, can be written */
    r.ax = 0x4F02; r.bx = 0x101; a_int(0x10, &r);
    return r.ax == 0x4F;
}
static void vga_tests(void)
{
    static struct rg r; int i, w;
    for (i = 0; i < 3; i++) {
        POST(0x0B, i);
        if (i < 2) { r.ax = 0x13; a_int(0x10, &r); if (i) vg_modex(); }
        else if (!vg_vesa()) break;
        for (w = 0; w < 3; w++) vg_kb[i][w] = vg_run(w);
    }
}
static const char *const vg_name[3] = {"13h", "X", "101h"};
static void vga_lines(void)                         /* for the report */
{
    static char s[20]; int i, w, big; const char *n; char *p;
    for (i = 0; i < 3; i++) if (vg_kb[i][2]) {
        big = vg_kb[i][0] > 9999 || vg_kb[i][1] > 9999 || vg_kb[i][2] > 9999;      /* as the drives' speeds */
        for (w = 0; w < 3; w++) { if (w) o_s(" / "); if (big) o_mb(vg_kb[i][w]); else o_u(vg_kb[i][w]); }
        o_s(big ? " MB/s, 8/16/32 bits" : " KB/s, 8/16/32 bits");
        p = s; for (n = "VGA mode "; *n; ) *p++ = *n++; for (n = vg_name[i]; *n; ) *p++ = *n++; *p = 0;
        line(s);
    }
}
static void vga_text(void)                          /* the screen: writes of 32 bits */
{
    int i; const char *s;
    if (!vg_kb[0][2]) return;
    for (i = 0; i < 3; i++) if (vg_kb[i][2]) {
        o_c(13); o_c(23); o_c(3);
        o_s("VGA mode "); o_s(vg_name[i]); for (s = vg_name[i] + strlen(vg_name[i]); s < vg_name[i] + 4; s++) o_c(' ');
        o_s(": "); o_c(31);
        o_kbs(vg_kb[i][2]);
    }
}
