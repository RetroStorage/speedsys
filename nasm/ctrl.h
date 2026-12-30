/* The storage controller the boot drive is on. In order: a PCI controller, a VL-bus
 * chip vlb.h knows, "VLB IDE" for IDE registers faster than an ISA card's, "Legacy IDE".
 * In: X->port, the boot drive's IDE port, 0 not known; X->hrow, how many ATA drives
 * IDENTIFY found. Out: X->ide, empty if there is nothing to say; for a PCI device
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
        if (p[4] == 1 && !X->hrow) continue;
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
static void ctrl_id(void)
{
    static const char *const kind[9] = {"PCI SCSI", "PCI IDE", 0, 0, "PCI RAID", "PCI ATA", "PCI SATA", "PCI SAS", "PCI NVMe"};
    int i = ct_pci(); u8 s;
    o_clear(); ct_kind = ct_no = 0;
    if (i >= 0) {
        s = *((u8 __far *)MK_FP(X->pciseg, 0) + i * X->pcilen + 4);
        ct_kind = 1; ct_no = (u8)i;                 /* pack.h sends these */
        o_c(1); o_c(i + 1);
        o_s(s < 9 && kind[s] ? kind[s] : "PCI disk controller");
    } else if (X->port) {
        if (vl_id && X->port == 0x1F0) { ct_kind = 2; o_s(vl_name[vl_id]); }
        else { ct_kind = 3; ct_no = (u8)ct_fast(); o_s(ct_no ? "VLB IDE" : "Legacy IDE"); }
    }
    take(X->ide, sizeof X->ide);
}
static void ctrl_line(void)
{
    int i;
    if (X->ide[0]) { for (i = 0; X->ide[i]; i++) o_c(X->ide[i]); line("Storage Ctrl"); }
    if (vl_id && ct_kind != 2) vlb_line();                /* there, but not the boot drive's */
}
