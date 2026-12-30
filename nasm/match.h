/* Which IDE port, or which PCI card, a BIOS drive is on, when the drive's registers did
 * not show it (DetectRealAtaName in speedsys.asm): a BIOS that reads by DMA leaves them alone.
 *
 * The BIOS may say it itself: function 48h of INT 13h gives the port and master or slave
 * (from version 2 of the extensions), or the PCI device (version 3). If not, the sizes are
 * compared: as many BIOS drives as ATA drives of one size are the same drives, in order.
 * tests/mtchtest.c runs this file. */
static u8 ed_buf[80];
static struct rg ed_r;
/* Asks about a drive; the length of the answer in ed_buf, 0 none */
static int ed_ask(int drive)
{
    int i;
    if (!X->ext) return 0;
    ed_r.ax = 0x4100; ed_r.bx = 0x55AA; ed_r.dx = drive; a_int(0x13, &ed_r);
    if (ed_r.fl & 1 || ed_r.bx != 0xAA55) return 0;
    for (i = 0; i < 2; i++) {
        memset(ed_buf, 0, sizeof ed_buf); *(u16 *)ed_buf = i ? 0x1A : 0x4A;
        ed_r.ax = 0x4800; ed_r.dx = drive; ed_r.ds = FP_SEG((void __far *)ed_buf); ed_r.si = FP_OFF((void __far *)ed_buf);
        a_int(0x13, &ed_r);
        if (!(ed_r.fl & 1) && !(ed_r.ax >> 8)) return *(u16 *)ed_buf;
    }
    return 0;
}
static u8 ed_cap;                                   /* ed_size: as large as a BIOS without translation goes, 504 MB */
static u32 ed_size(int drive)                       /* sectors, 0 not known */
{
    ed_cap = 0;
    if (ed_ask(drive) >= 0x1A && *(u32 *)(ed_buf + 0x10) && !*(u32 *)(ed_buf + 0x14)) return *(u32 *)(ed_buf + 0x10);
    ed_r.ax = 0x800; ed_r.dx = drive; ed_r.es = ed_r.di = 0; a_int(0x13, &ed_r);
    if (ed_r.fl & 1 || ed_r.ax >> 8) return 0;
    ed_cap = (ed_r.cx >> 8 | (ed_r.cx & 0xC0) << 2) >= 1021 && ed_r.dx >> 8 < 16 && (ed_r.cx & 63) == 63;
    return (u32)((ed_r.cx >> 8 | (ed_r.cx & 0xC0) << 2) + 1) * ((ed_r.dx >> 8) + 1) * (ed_r.cx & 63);
}
/* The same drive? 3 %, and 2 MB for the BIOS's last cylinders; without the extensions it stops at 8 GB */
static int ed_same(u32 bios, u32 ata)
{
    u32 d = bios > ata ? bios - ata : ata - bios;
    return bios && ata && (d <= ata / 32 + 4096 || bios >= 15900000UL && bios <= 16515072UL && ata > bios);
}
/* ATA drive j's entry in SPEEDSYS: byte 41 is 80h, and once it is known which BIOS drive it is, its number + 1 on top */
static u8 __far *ed_ata(int j) { return MK_FP(FP_SEG(X), ((u16 __far *)MK_FP(FP_SEG(X), X->s_drives))[j]); }
static int ed_free(int j) { return ed_ata(j)[41] == 0x80 && !ed_ata(j)[40]; }
/* A card or BIOS that stops at 504 MB, like Promise's DC200: if one BIOS drive and one ATA drive are left, they are one */
static void ed_only(u32 me, int n)
{
    int e, j, at = -1, k = 0;
    for (j = 0; j < 8; j++) if (ed_free(j)) { at = j; k++; }
    if (k != 1 || X->asize[at] <= me) return;
    for (k = e = 0; e < n && e < 8; e++) { for (j = 0; j < 8 && ed_ata(j)[41] != (0x80 | e + 1); j++) ; k += j == 8; }
    if (k == 1) X->match = (u8)at;
}
/* X->drive is on which of the eight places, master and slave of four ports? X->match, FFh not known */
static void drv_match(void)
{
    static u32 me; u8 __far *t; int i, j, e, n = *(u8 __far *)MK_FP(0x40, 0x75), v, ata = 0, bios = 0, first = -1; u16 port; u8 sum = 0, cap;
    X->match = 0xFF;
    me = ed_size(X->drive); cap = ed_cap; if (!me) return;
    v = ed_ask(X->drive);
    if (v >= 0x1E && *(u32 *)(ed_buf + 0x1A) && *(u32 *)(ed_buf + 0x1A) != 0xFFFFFFFFUL) {
        t = MK_FP(*(u16 *)(ed_buf + 0x1C), *(u16 *)(ed_buf + 0x1A));
        for (i = 0; i < 16; i++) sum += t[i];
        port = *(u16 __far *)t;
        if (!sum && port) {
            for (i = 0; i < 4 && X->aport[i] != port; i++) ;
            if (i == 4) return;                     /* on a port that wasn't looked at */
            j = i * 2 + (t[4] >> 4 & 1);
            if (ed_free(j) && ed_same(me, X->asize[j])) { X->match = (u8)j; return; }
        }
    }
    for (j = 0; j < 8; j++) if (ed_free(j) && ed_same(me, X->asize[j])) { if (first < 0) first = j; ata++; }
    if (!ata) { if (cap) ed_only(me, n); return; }
    for (e = 0; e < n && e < 8; e++) {
        for (j = 0; j < 8 && ed_ata(j)[41] != (0x80 | e + 1); j++) ;
        if (j == 8 && (e == (X->drive & 7) || ed_same(ed_size(0x80 + e), X->asize[first]))) bios++;
    }
    if (bios == ata) X->match = (u8)first;
}
/* The PCI device the BIOS says a drive is on: its number in the list, -1 not known */
static int ed_pci(int drive)
{
    u8 __far *p = MK_FP(X->pciseg, 0); int i, n = X->pciseg ? X->pcin : 0;
    if (X->flags & 2 || ed_ask(drive) < 0x42 || *(u16 *)(ed_buf + 0x1E) != 0xBEDD || memcmp(ed_buf + 0x24, "PCI", 3)) return -1;
    for (i = 0; i < n; i++, p += X->pcilen) if (p[5] == 1 && p[0] == ed_buf[0x30] && p[1] == ed_buf[0x31] && p[2] == ed_buf[0x32]) return i;
    return -1;
}
