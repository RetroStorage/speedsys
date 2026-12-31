/* The storage controller a drive is on. In order: the PCI device its BIOS names, a PCI controller, a VL-bus
 * chip vlb.h knows, "VLB IDE" for IDE registers faster than an ISA card's, "Legacy IDE".
 * ctrl_id in: X->port, the drive's IDE port, 0 not known; X->hrow, how many ATA drives
 * IDENTIFY found that are no BIOS drive yet. Out: X->ide, empty if there is nothing to say; for a PCI device
 * 1, its number in the list, then the text to use if the list has no name for it.
 * ct_type is for the label: 0 other, 1 IDE, 2 SATA, 3 SCSI.
 * Each device in the list: 3 programming interface, 4 subclass, 5 class, 39 on the
 * base addresses (see NumberPCIBus in speedsys.asm). */
#define PCI_BAR 39
static u16 ct_bar(u8 __far *p, int n)
{
    u16 v = *(u16 __far *)(p + PCI_BAR + n * 4);
    return v & 1 ? v & 0xFFFC : 0;
}
static int ct_serves(u8 __far *p, u16 port)
{
    if (p[4] == 1) {                                /* IDE: each channel at its old address or its own */
        if ((p[3] & 1 ? ct_bar(p, 0) : 0x1F0) == port) return 1;
        return (p[3] & 4 ? ct_bar(p, 2) : 0x170) == port;
    }
    return ct_bar(p, 0) == port || ct_bar(p, 2) == port;
}
static int ct_pci(void)                             /* number in the list, or -1 */
{
    u8 __far *p = MK_FP(X->pciseg, 0); int i, n = X->pciseg ? X->pcin : 0, at = -1, many = 0;
    for (i = 0; i < n; i++, p += X->pcilen) {
        if (p[5] != 1 || p[4] == 2) continue;       /* disk controllers, but for floppies */
        if (X->port) { if (ct_serves(p, X->port)) return i; continue; }
        /* not on a port we know: only if there is just one it can be */
        if (p[4] == 1 && !X->hrow && (ct_serves(p, 0x1F0) || ct_serves(p, 0x170))) continue;    /* it would have been found there */
        at = i; many++;
    }
    return many == 1 ? at : -1;
}
static int ct_fast(void)                            /* an ISA card's 8-bit register takes 6 clocks or more */
{
    u16 a, b; u32 ns, clk = r_isa ? r_isa / 100 : 120;
    if (c_fam > 4 && !(c_fam == 5 && c_mod == 3 && c_vend == V_INTEL) || micro_channel()) return 0;
    pit2();
    a = bc_run(X->port + 7, 128, 0, 0, 32); b = bc_run(X->port + 7, 128, 0, 0, 0);
    pit3();
    ns = (u32)(a - b) * 8381UL / 4096 / 10;
    return ns * 2 < clk * 11;
}
/* Promise's caching cards put their own name before the drive's: "DC200-0 SanDisk ..." */
static int ct_promise(void)
{
    u8 __far *t; int i, j, k;
    for (i = 0; i < 4 && X->aport[i] != X->port; i++) ;
    if (i < 4) for (j = i * 2; j < i * 2 + 2; j++) {
        t = ed_ata(j); if (t[41] < 0x80 || t[0] != 'D' || t[1] != 'C') continue;
        for (k = 2; t[k] >= '0' && t[k] <= '9'; k++) ;
        if (k < 5 || k > 6 || t[k] != '-' || t[k + 1] < '0' || t[k + 1] > '9' || t[k + 2] != ' ') continue;
        o_s("Promise "); for (i = 0; i < k; i++) o_c(t[i]);
        return 1;
    }
    return 0;
}
/* ISA Plug and Play cards, from speedsys.asm's scan. A storage device has 8 bytes: card from 1 (0 ends the list),
 * its number on the card, 1 IDE or 2 SCSI, active, port. The card with the IDE port, or for port 0 the only
 * SCSI card, by its device's ID or else by its name; from 0, or -1 */
static u8 __far *pn_name(int card) { return MK_FP(FP_SEG(X), ((u16 __far *)MK_FP(FP_SEG(X), X->s_pname))[card]); }
static int pn_scsi(u8 __far *p) { for (; *p; p++) if (p[0] == 'S' && p[1] == 'C' && p[2] == 'S' && p[3] == 'I') return 1; return 0; }
static int pn_card(u16 port)
{
    u8 __far *p = MK_FP(FP_SEG(X), X->s_pnp); int i, c, at = -1, known, n = *(u8 __far *)MK_FP(FP_SEG(X), X->s_pcards);
    for (c = 0; c < n && c < 8; c++) {
        for (known = i = 0; i < 8 && p[i * 8]; i++) {
            if (p[i * 8] != c + 1 || p[i * 8 + 2] != (port ? 1 : 2)) continue;
            if (!known) known = 1;                  /* 1 switched off, 2 it is one */
            if (p[i * 8 + 3] & 1 && (!port || *(u16 __far *)(p + i * 8 + 4) == port)) known = 2;
        }
        if (known == 2 || !known && !port && pn_scsi(pn_name(c))) { if (at >= 0) return -1; at = c; }
    }
    return at;
}
static int pn_text(int card)                        /* the name it gives itself */
{
    u8 __far *p = pn_name(card); int n = 0;
    while (*p && *p <= ' ') p++;
    for (; *p >= ' ' && *p < 127 && n < 33; p++, n++) o_c(*p);
    return n > 3;
}
static u8 ct_type, cg_type[6];
static void ctrl_id(int drive)                      /* the BIOS drive, 0 none */
{
    static const char *const kind[9] = {"PCI SCSI", "PCI IDE", 0, 0, "PCI RAID", "PCI ATA", "PCI SATA", "PCI SAS", "PCI NVMe"};
    int i = !X->port && drive ? ed_pci(drive) : -1, c = -1; u8 s;
    if (i < 0) {
        /* a drive on no IDE port, and none of those is left over: an ISA SCSI card's, if that is all there is */
        i = ct_pci();
        if (X->port || !(X->flags & 2) && !X->hrow) c = pn_card(X->port);
        if (!X->port && i >= 0 && c >= 0) i = c = -1;       /* or the PCI card's? */
    }
    o_clear(); ct_kind = ct_no = 0; ct_type = X->port != 0;
    if (i >= 0) {
        s = *((u8 __far *)MK_FP(X->pciseg, 0) + i * X->pcilen + 4);
        if (s == 0 || s == 7) ct_type = 3; else if (s == 6) ct_type = 2; else if (s == 1 || s == 5) ct_type = 1;
        ct_kind = 1; ct_no = (u8)i;                 /* pack.h sends these */
        o_c(1); o_c(i + 1);
        o_s(s < 9 && kind[s] ? kind[s] : "PCI disk controller");
    } else if (X->port) {
        if (vl_id && X->port == 0x1F0) { ct_kind = 2; o_s(vl_name[vl_id]); }
        else { ct_kind = 3; ct_no = (u8)ct_fast(); if (!ct_promise() && (c < 0 || !pn_text(c))) { o_clear(); o_s(ct_no ? "VLB IDE" : "Legacy IDE"); } }
    } else if (c >= 0) { ct_type = 3; if (!pn_text(c)) { o_clear(); o_s("ISA SCSI"); } }     /* the QR code has no number for it */
    take(X->ide, sizeof X->ide);
}
/* Every drive's controller, for the storage box: a PCI device is one controller however many
 * channels it has, the others are one for each port. The first is the boot drive's, and stays
 * in X->ide, ct_kind and ct_no for the report and the QR code */
static void ctrl_all(void)
{
    static u16 key[6]; static u8 in[DR_MAX]; int i, g, j, n = 0; u16 k; u8 kind = 0, no = 0;
    for (X->hrow = 0, i = 0; i < 8; i++) X->hrow += ed_free(i);
    for (i = 0; i < DR_MAX; i++) {
        in[i] = 0xFF;
        if (X->dport[i] == 0xFFFF) continue;
        for (j = X->dport[i] ? 0 : i; j < i; j++) if (X->dport[j] == X->dport[i]) { in[i] = in[j]; break; }
        if (j < i) continue;
        X->port = X->dport[i]; ctrl_id(i < 8 ? 0x80 + i : 0);
        k = X->ide[0] == 1 ? X->ide[1] : X->port;   /* no port is this low, but for 0: not known */
        for (g = 0; g < n && key[g] != k; g++) ;
        if (g == n) {
            if (n == 6) continue;
            key[n++] = k;
            for (j = 0; j < sizeof X->ide; j++) X->ctl[g][j] = X->ide[j];
            cg_kind[g] = ct_kind; cg_no[g] = ct_no; cg_type[g] = ct_type;
            if (!g) { kind = ct_kind; no = ct_no; }
        }
        in[i] = (u8)g;
    }
    if (X->dport[0] == 0xFFFF) kind = no = 0;       /* no boot drive */
    ct_kind = kind; ct_no = no; X->nctl = (u8)n;
    for (g = j = 0; g < n; g++) {
        X->order[j++] = (u8)(SL_CTL + g);
        for (i = 0; i < DR_MAX; i++) if (in[i] == g) X->order[j++] = (u8)(SL_DRV + i);
    }
    X->order[j] = 0xFF;
    for (i = 0; i < DR_MAX; i++) cg_in[i] = in[i];
}
/* "IDE HBA1", each kind counted for itself. A chip that says it is IDE or RAID, but SATA in its name, is SATA */
static const char *ct_label(int g)
{
    static const char *const name[4] = {"Other", "IDE", "SATA", "SCSI"}; static char to[12]; u8 n[4], t = 0; int i; const char *s;
    for (i = 0; i < 4; i++) n[i] = 0;
    for (i = 0; i <= g; i++) { t = cg_type[i]; if (t < 2 && X->sata >> i & 1) t = 2; n[t]++; }
    for (i = 0, s = name[t]; *s; s++) to[i++] = *s;
    for (s = " HBA"; *s; s++) to[i++] = *s;
    to[i++] = (char)('0' + n[t]); to[i] = 0;
    return to;
}
static void ctrl_label(void)
{
    int g, i; const char *s; char __far *p;
    for (g = 0; g < X->nctl; g++) {
        p = X->hba[g]; *p++ = 13; *p++ = 23; *p++ = 3;
        for (s = ct_label(g), i = 0; i < 13; i++) *p++ = *s ? *s++ : ' ';
        *p++ = ':'; *p++ = ' '; *p++ = 31; *p = 0;
    }
}
static void ctrl_line(void)
{
    int g, i, v = 0;
    for (g = 0; g < X->nctl; g++) {
        for (i = 0; X->ctl[g][i]; i++) o_c(X->ctl[g][i]);
        if (!i) o_s("Unknown");
        line(ct_label(g)); if (cg_kind[g] == 2) v = 1;
    }
    if (vl_id && !v) vlb_line();                          /* there, but no drive on it */
}
