/* match.h and ctrl.h with made-up machines: which ATA drive and which PCI device a BIOS drive is. GPL, like SPEEDSYS */
#include <stdio.h>
#include <string.h>
typedef unsigned char u8; typedef unsigned short u16; typedef unsigned long u32;
#undef __far
#define __far
#undef MK_FP
#undef FP_SEG
#undef FP_OFF
static u8 mem[0x10000];                             /* 0: BIOS data (at 400h), 1000h: SPEEDSYS's strings, 8000h: PCI list */
#define MK_FP(s, o) ((void *)(mem + ((s) == 0x40 ? 0x400 : (s) == 1 ? 0x8000 : (s) == 2 ? 0x9000 : 0) + (o)))
#define FP_SEG(p) 0
#define FP_OFF(p) ((u16)0)
#pragma pack(push, 1)
#include "../xt.h"
#pragma pack(pop)
static struct xt XX, *X = &XX;
struct rg { u16 ax, bx, cx, dx, si, di, ds, es, fl; };
static struct { u32 size; int ver, dpte, pci; } bd[8];      /* BIOS drives; ver 0 no extensions; dpte: place + 1, or 100; pci: slot */
static void a_int(int no, struct rg *r);
static char o_b[64]; static int o_l;
static void o_clear(void) { o_l = 0; o_b[0] = 0; }
static void o_c(int c) { o_b[o_l++] = (char)c; o_b[o_l] = 0; }
static void o_s(const char *s) { while (*s) o_c(*s++); }
static void take(char *to, int n) { strncpy(to, o_b, n); o_clear(); }
static void line(const char *s) { (void)s; o_clear(); }
static u8 ct_kind, ct_no, cg_kind[6], cg_no[6], cg_in[16]; static u32 r_isa; static int c_fam = 6, c_mod, c_vend, vl_id; static const char *vl_name[2];
#define V_INTEL 1
static int micro_channel(void) { return 0; }
static void pit2(void) {} static void pit3(void) {}
static u16 bc_run(u16 a, int b, int c, int d, int e) { (void)a; (void)b; (void)c; (void)d; (void)e; return 0; }
static void vlb_line(void) {}
#include "../match.h"
#include "../ctrl.h"
static void a_int(int no, struct rg *r)
{
    int d = r->dx & 0xFF, i; u8 s = 0, *t = mem + 0x9000; u32 c;
    r->fl = 1; if (no != 0x13 || d < 0x80 || d >= 0x80 + mem[0x475]) return;
    d -= 0x80;
    if (r->ax == 0x4100) { if (bd[d].ver) { r->fl = 0; r->bx = 0xAA55; } return; }
    if (r->ax == 0x4800) {
        if (!bd[d].ver) return;
        *(u16 *)ed_buf = bd[d].ver == 1 ? 0x1A : bd[d].ver == 2 ? 0x1E : 0x42; *(u32 *)(ed_buf + 16) = bd[d].size;
        if (bd[d].ver > 1 && bd[d].dpte) {
            static const u16 p[4] = {0x1F0, 0x170, 0x1E8, 0x168}; int j = bd[d].dpte - 1;
            memset(t, 0, 16); *(u16 *)t = j < 8 ? p[j / 2] : 0xD400; t[4] = (u8)(0xE0 | (j & 1) << 4);
            for (i = 0; i < 15; i++) s += t[i]; t[15] = (u8)-s; *(u16 *)(ed_buf + 0x1C) = 2;
        }
        if (bd[d].ver > 2) { *(u16 *)(ed_buf + 0x1E) = 0xBEDD; memcpy(ed_buf + 0x24, "PCI ", 4); ed_buf[0x31] = (u8)bd[d].pci; }
        r->fl = 0; r->ax = 0; return;
    }
    if (bd[d].pci == 99) { r->ax = 0; r->fl = 0; r->cx = 0xFEFF; r->dx = 0x0E01; return; }      /* 1023 x 15 x 63 */
    i = bd[d].size < 1032192UL ? 16 : 255; c = bd[d].size / (i * 63UL); if (c > 1024) c = 1024; c--;
    r->ax = 0; r->fl = 0; r->cx = (u16)(c << 8 | c >> 2 & 0xC0 | 63); r->dx = (u16)(i - 1 << 8 | 1);
}
static int bad;
static void pci(int i, int slot, int sub, int prog, u16 bar) { u8 *p = mem + 0x8000 + i * 64; memset(p, 0, 64); p[1] = (u8)slot; p[3] = (u8)prog; p[4] = (u8)sub; p[5] = 1; if (bar) *(u16 *)(p + PCI_BAR) = bar | 1; X->pcin = (u8)(i + 1); }
static void start(int drives)
{
    int j; memset(mem, 0, sizeof mem); memset(X, 0, sizeof *X); memset(bd, 0, sizeof bd);
    mem[0x475] = (u8)drives; X->ext = 1; X->s_drives = 0x1000; X->pciseg = 1; X->pcilen = 64;
    for (j = 0; j < 8; j++) *(u16 *)(mem + 0x1000 + j * 2) = (u16)(0x1100 + j * 64);
    X->aport[0] = 0x1F0; X->aport[1] = 0x170; X->aport[2] = 0x1E8; X->aport[3] = 0x168;
}
static void ata(int j, u32 size) { mem[0x1100 + j * 64 + 41] = 0x80; X->asize[j] = size; }
/* what: the place of each BIOS drive, - for none, then the PCI device of each */
static void run(const char *name, const char *what)
{
    char got[32]; int n = mem[0x475], i, g, k, l = 0;
    for (i = 0; i < 16; i++) X->dport[i] = 0xFFFF;
    for (i = 0; i < n; i++) {
        X->drive = (u8)(0x80 + i); drv_match(); got[l++] = (char)(X->match == 0xFF ? '-' : '0' + X->match);
        X->dport[i] = 0;
        if (X->match != 0xFF) { mem[0x1100 + X->match * 64 + 41] |= i + 1; X->dport[i] = X->aport[X->match / 2]; }
    }
    ctrl_all(); got[l++] = ' ';
    for (i = 0; i < n; i++) {
        for (g = -1, k = 0; X->order[k] != 0xFF && X->order[k] != SL_DRV + i; k++) if (X->order[k] >= SL_CTL) g = X->order[k] - SL_CTL;
        got[l++] = (char)(g < 0 || !X->ctl[g][0] ? '?' : X->ctl[g][0] == 1 ? '0' + X->ctl[g][1] - 1 : X->ctl[g][0]);
    }
    got[l] = 0; k = strcmp(got, what); if (k) bad = 1;
    printf("%s %-52s %s\n", k ? "WRONG" : "ok   ", name, got);
}
#define SAN 31277232UL
int main(void)
{
    int v;
    for (v = 0; v < 2; v++) {
        start(2); pci(0, 17, 1, 0x8A, 0); pci(1, 9, 0x80, 0, 0xD400);
        bd[0].size = v ? SAN : 31262490UL; bd[1].size = 12594960UL; bd[0].ver = bd[1].ver = v; ata(0, SAN);
        run(v ? "A7V333: SanDisk on VIA, 6 GB on Promise" : "the same, a BIOS without the extensions", "0- 01");
    }
    start(2); pci(0, 17, 1, 0x8A, 0); pci(1, 9, 0x80, 0, 0xD400); bd[0].size = bd[1].size = SAN; bd[0].ver = bd[1].ver = 1; ata(0, SAN);
    run("two of one size, one on a card: can't tell", "-- ??");
    bd[0].ver = bd[1].ver = 2; bd[0].dpte = 100; bd[1].dpte = 1; mem[0x1100 + 41] = 0x80; run("the same, the BIOS gives the ports", "-0 10");
    bd[0].ver = bd[1].ver = 3; bd[0].dpte = bd[1].dpte = 0; bd[0].pci = 9; bd[1].pci = 17; mem[0x1100 + 41] = 0x80; run("the same, the BIOS gives the PCI devices", "-- 10");
    start(3); pci(0, 7, 1, 0x80, 0); for (v = 0; v < 3; v++) { bd[v].size = 202752UL; ata(v, 204624UL); }
    run("three of one size on three places", "012 000");
    start(1); X->pcin = 0; X->pciseg = 0; bd[0].size = 202752UL; ata(1, 204624UL); run("one drive, no PCI", "1 L");
    start(1); X->pcin = 0; X->pciseg = 0; bd[0].pci = 99; ata(0, 15625008UL); memcpy(mem + 0x1100, "DC200-0 SanDisk SDCFX-008G", 26); run("8 GB behind a Promise DC200 that stops at 504 MB", "0 P");
    start(2); X->pcin = 0; X->pciseg = 0; bd[0].pci = bd[1].pci = 99; ata(0, 15625008UL); run("two such BIOS drives, one ATA drive", "-- ??");
    start(1); X->pcin = 0; X->pciseg = 0; bd[0].size = 16450560UL; ata(0, SAN); run("one drive, the BIOS stops at 8 GB", "0 L");
    start(1); X->pcin = 0; X->pciseg = 0; bd[0].size = 4000000UL; ata(0, SAN); run("one BIOS drive, another ATA drive", "- ?");
    start(1); pci(0, 7, 1, 0x80, 0); pci(1, 9, 0, 0, 0xE800); bd[0].size = 8000000UL; run("a SCSI drive, IDE ports empty", "- 1");
    return bad;
}
