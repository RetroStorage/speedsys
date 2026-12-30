/* The storage controller a drive is on. In order: the PCI device its BIOS names, a PCI controller, a VL-bus
 * chip vlb.h knows, "VLB IDE" for IDE registers faster than an ISA card's, "Legacy IDE".
 * ctrl_id in: X->port, the drive's IDE port, 0 not known; X->hrow, how many ATA drives
 * IDENTIFY found that are no BIOS drive yet. Out: X->ide, empty if there is nothing to say; for a PCI device
 * 1, its number in the list, then the text to use if the list has no name for it.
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
static void ctrl_id(int drive)                      /* the BIOS drive, 0 none */
{
    static const char *const kind[9] = {"PCI SCSI", "PCI IDE", 0, 0, "PCI RAID", "PCI ATA", "PCI SATA", "PCI SAS", "PCI NVMe"};
    int i = !X->port && drive ? ed_pci(drive) : -1; u8 s;
    if (i < 0) i = ct_pci();
    o_clear(); ct_kind = ct_no = 0;
    if (i >= 0) {
        s = *((u8 __far *)MK_FP(X->pciseg, 0) + i * X->pcilen + 4);
        ct_kind = 1; ct_no = (u8)i;                 /* pack.h sends these */
        o_c(1); o_c(i + 1);
        o_s(s < 9 && kind[s] ? kind[s] : "PCI disk controller");
    } else if (X->port) {
        if (vl_id && X->port == 0x1F0) { ct_kind = 2; o_s(vl_name[vl_id]); }
        else { ct_kind = 3; ct_no = (u8)ct_fast(); if (!ct_promise()) o_s(ct_no ? "VLB IDE" : "Legacy IDE"); }
    }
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
            cg_kind[g] = ct_kind; cg_no[g] = ct_no;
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
static void ctrl_line(void)
{
    int i;
    if (X->ide[0]) { for (i = 0; X->ide[i]; i++) o_c(X->ide[i]); line("Storage Ctrl"); }
    if (vl_id && ct_kind != 2) vlb_line();                /* there, but not the boot drive's */
}
