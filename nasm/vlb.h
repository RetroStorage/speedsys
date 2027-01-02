/* The IDE controller of a 386 or 486 board's VL bus. The checks are those of
 * Douglar's VLBPIO (docs/CHIP-ID.md there), in its order, the first match wins.
 * They write to ports, but put back what was there and leave the timing alone.
 * That is why two are missing: the Holtek HT-6560 takes the check's writes as
 * its new timing, and the SiS 83C601/611 can end up slower. */
extern int __far __cdecl a_vlprobe(int id);         /* vlb.asm: the info byte or -1 */
/* a_vlprobe's numbers: vlbide.asm's order without the chips vlb.asm leaves out */
enum { VP_VIA, VP_496, VP_CMD, VP_ADD2, VP_UMC, VP_LION, VP_OPTI, VP_PROM, VP_VIC, VP_2015, VP_407 };
/* The number is what the QR code sends: add at the end, and in speedsys-code.js */
static const char *const vl_name[] = { "",
    "QDI QD6500", "QDI QD6580", "Appian ADI/2", "Adaptec AIC-25PC10", "VIA VT83C461", "VIA VT82C496G",
    "CMD PCI-0640", "Dataworld ADD2", "UMC UM8672F", "Lion3+", "OPTi 82C611", "Promise PDC20230C",
    "Promise PDC20630", "Opus VIC", "Winbond W83759A", "ATronics 2015PL?", "SiS 85C407" };

/* The ID bits, and bit 1 set at B0h only. Reads only */
static int vl_qdi(void)
{
    u16 p; u8 v;
    for (p = 0x31; p <= 0xB1; p += 0x80) {
        v = (u8)inp(p);
        if ((v >> 4 == 12 || v >> 4 == 10 || v >> 4 == 5) && !(v & 2) == (p == 0x31) && !ch_mirror(p - 0x10, p))
            return v >> 4 == 12 ? 1 : 2;
    }
    return 0;
}
static u8 vl_echo(u16 out, u16 in, u8 v) { outp(out, v); inp(0x80); inp(0x80); return (u8)inp(in); }
/* The ID port reads back the chip's own ID and no other number */
static int vl_adi(void)
{
    static const u16 base[] = { 0xAD4, 0x34, 0xB4 }; int i, id; u8 old, v;
    for (i = 0; i < 3; i++) {
        if (i && ch_mirror(base[i] - 0x13, base[i] + 1)) continue;      /* 30h would set up the interrupt controller */
        old = (u8)inp(base[i]); id = 0;
        for (v = 0x30; v < 0x3C; v++)
            if (vl_echo(base[i], base[i], v) == v) {
                if (vl_echo(base[i], base[i], v + 1) != v + 1) id = v < 0x38 ? 3 : 4;
                break;
            }
        outp(base[i], old);
        if (id) return id;
    }
    return 0;
}
/* 4B0h, 5B0h ... FFB0h. Not VLBPIO's 430h ... FF30h: many cards look at ten
 * address bits only, and at 130h, 230h or 330h this would reset a SCSI card */
static int vl_wb(void)
{
    u16 p; u8 v; int pic = ch_mirror(0xA1, 0xB1);
    for (p = 0x4B0; p >= 0x4B0; p += 0x100) {
        if (pic && !(p & 0x300)) continue;
        for (v = 0x63; v >= 0x60; v--) if (vl_echo(p, p + 12, v) == v) return 15;
    }
    return 0;
}
static int vl_496(void)
{
    u8 v;
    if (ch_mirror(0xA1, 0xA9) || a_vlprobe(VP_496) < 0) return 0;
    _disable(); outp(0xA8, 0x71); inp(0xE1); inp(0xE1); v = (u8)inp(0xA9); _enable();
    return v & 1 ? 6 : 0;                           /* the chipset's own IDE, when it is on */
}
/* n: its name's number in vl_name, for DEBUG */
static int VL(int id, int n) { POST(0x34, n); return a_vlprobe(id) >= 0; }
static int vl_find(void)
{
    int n, pic = ch_mirror(0xA1, 0xB1);
    POST(0x34, 1); if ((n = vl_qdi()) != 0) return n;
    POST(0x34, 3); if ((n = vl_adi()) != 0) return n;
    if (!ch_mirror(0xA1, 0xF0B5) && VL(VP_VIA, 5)) return 5;
    POST(0x34, 6); if ((n = vl_496()) != 0) return n;
    if (VL(VP_CMD, 7)) return 7;
    if (VL(VP_ADD2, 8)) return 8;
    if (VL(VP_UMC, 9)) return 9;
    if (VL(VP_LION, 10)) return 10;
    if (VL(VP_OPTI, 11)) return 11;
    POST(0x34, 12); if ((n = a_vlprobe(VP_PROM)) >= 0) return n & 1 ? 13 : 12;
    if (!ch_mirror(0x21, 0x27) && !ch_mirror(0x21, 0x35) && VL(VP_VIC, 14)) return 14;
    POST(0x34, 15); if ((n = vl_wb()) != 0) return n;
    if (!pic && VL(VP_2015, 16)) return 16;             /* two bytes that read back: anything might */
    if (!ch_mirror(0x21, 0x23) && VL(VP_407, 17)) return 17;
    return 0;
}
/* 386 and 486 boards: the CPU, or a Pentium OverDrive in a 486's socket */
static void vlb_id(void)
{
    vl_id = 0;
    if (c_v86 || c_fam > 4 && !(c_fam == 5 && c_mod == 3 && c_vend == V_INTEL) || micro_channel() || eisa()) return;
    vl_id = (u8)vl_find();
}
static void vlb_line(void) { if (vl_id) { o_s(vl_name[vl_id]); line("VLB IDE"); } }
