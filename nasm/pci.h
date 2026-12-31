/* The PCI and AGP clocks, timed as isa.h does it: a read of a device's configuration
 * space is a cycle on its bus, so a loop with one in it takes whole clocks of that bus.
 * Only register 0, the ID, is read. A device inside a newer chipset isn't on a PCI bus:
 * its times fit no PCI clock, and nothing is shown.
 * Each device in SPEEDSYS's list: 0 bus, 1 device, 2 function, 4 subclass, 5 class,
 * 7 vendor, 9 device ID, 23 the AGP version if it has AGP registers. */
static void out32(u16 port, u32 v);
#pragma aux out32 = 0x66 0xC1 0xE2 0x10 0x66 0x0F 0xB7 0xC0 0x66 0x09 0xD0 0x89 0xCA 0x66 0xEF \
    parm [cx] [dx ax] modify [ax dx];               /* EAX = DX:AX; OUT CX,EAX */
static u32 in32(u16 port);
#pragma aux in32 = 0x66 0xED 0x66 0x89 0xC2 0x66 0xC1 0xEA 0x10 parm [dx] value [dx ax];
static int pc_mech;                                 /* how to reach configuration space: INT 1Ah's bits */
static void pc_close(void) { if (pc_mech & 1) out32(0xCF8, 0); else outp(0xCF8, 0); }
/* The port that now reads the device's ID, or 0 */
static u16 pc_open(u8 __far *p)
{
    u32 id = *(u32 __far *)(p + 7); u16 port = 0xCFC;
    if (pc_mech & 1) out32(0xCF8, 0x80000000UL | (u32)p[0] << 16 | (u16)p[1] << 11 | (u16)p[2] << 8);
    else {
        if (p[1] > 15) return 0;
        outp(0xCF8, 0xF0 | p[2] << 1); outp(0xCFA, p[0]); port = 0xC000 | (u16)p[1] << 8;
    }
    if (in32(port) == id) return port;
    pc_close(); return 0;
}
/* The south bridges that have the LPC bus in place of ISA; they call themselves ISA bridges */
static int pc_lpc(u16 ven, u16 dev)
{
    static const u16 via[] = {0x3074, 0x3109, 0x3147, 0x3177, 0x3227, 0x3287, 0x3337, 0x3372, 0}; int i;
    switch (ven) {
    case 0x8086: return dev >= 0x2410 && dev < 0x7000 || dev >= 0x8000;             /* ICH and later */
    case 0x1106: for (i = 0; via[i]; i++) if (via[i] == dev) return 1; return 0;    /* VT8233 and later */
    case 0x10DE: case 0x1002: return 1;                                             /* nForce, ATI */
    case 0x1022: return dev == 0x7440 || dev == 0x7468 || dev >= 0x7800;            /* AMD-768, 8111 */
    case 0x1039: return dev >= 0x961 && dev <= 0x96F;
    case 0x10B9: return dev == 0x1563 || dev == 0x1573 || dev == 0x1575;
    case 0x1166: return dev >= 0x201;
    }
    return 0;
}
static u32 pc_reg(u8 __far *p, int reg)              /* the dword at reg, from a device pc_open() found */
{
    u32 v; u16 port = pc_open(p);
    if (!port) return 0;
    if (pc_mech & 1) { out32(0xCF8, 0x80000000UL | (u32)p[0] << 16 | (u16)p[1] << 11 | (u16)p[2] << 8 | reg); v = in32(port); }
    else v = in32(port | reg);
    pc_close(); return v;
}
/* Intel's Pentium boards. PIIX, PIIX3 and PIIX4 divide the PCI clock by 3 or 4 for ISA, but stretch
 * its cycles to fit each access from PCI, so isa.h finds no steps. PIIX's and PIIX3's register 6Ah,
 * bit 0, says which: 1 is 3. PIIX4 always divides by 4. And PCI runs at half the CPU's bus with the 430 chipsets */
static void pc_intel(u8 __far *l, int n)
{
    static const u16 host[] = {0x122D, 0x1250, 0x7030, 0x7100, 0}; int i, k; u8 __far *p; u16 dev; u32 half;
    for (i = 0, p = l; i < n; i++, p += X->pcilen) {
        dev = *(u16 __far *)(p + 9);
        if (p[0] || p[2] || *(u16 __far *)(p + 7) != 0x8086 || p[5] != 6) continue;
        for (k = 0; host[k]; k++) if (host[k] == dev && X->ratio && X->c_mhz > 1000) {
            half = X->c_mhz * 50 / X->ratio; if (half < 2000 || half > 5000) continue;
            half = isa_mhz(half);                   /* now 0.01 ns */
            if (!r_pci) r_pcest = 1; else if (half > r_pci + r_pci / 20 || half < r_pci - r_pci / 20) continue;
            r_pci = half;
        }
    }
    if (r_pci) for (i = 0, p = l; i < n; i++, p += X->pcilen) {
        dev = *(u16 __far *)(p + 9);
        if (p[0] || p[2] || *(u16 __far *)(p + 7) != 0x8086 || dev != 0x122E && dev != 0x7000 && dev != 0x7110) continue;
        r_isa = r_pci * (dev != 0x7110 && pc_reg(p, 0x68) >> 16 & 1 ? 3 : 4); r_isaest = 1;
    }
}
/* ALi's M1533 and M1543, one ID for both: register 42h, bits 0-2. 0 is half of 14.318 MHz, whatever PCI's clock
 * is, 1 to 5 divide PCI's by 2 to 6 */
static void pc_ali(u8 __far *l, int n)
{
    int i, k; u8 __far *p; u32 v;
    for (i = 0, p = l; i < n; i++, p += X->pcilen) {
        if (p[0] || *(u16 __far *)(p + 7) != 0x10B9 || *(u16 __far *)(p + 9) != 0x1533) continue;
        v = pc_reg(p, 0x40); k = (int)(v >> 16) & 7;
        if (!v || k > 5 || k && !r_pci) continue;
        r_isa = k ? r_pci * (k + 1) : 13968; r_isaest = 1;
    }
}
static u32 pc_time(u8 __far *p, u16 step, u32 top, u32 low, u32 lo, u32 hi)
{
    u32 c; u16 port = pc_open(p);
    if (!port) return 0;
    bc_sweep(port, step); pc_close();
    c = bc_clock(top, low);
    return c >= lo && c <= hi ? c : 0;
}
static void bus_clocks(void)
{
    static struct rg r;
    u8 __far *l = MK_FP(X->pciseg, 0), __far *p; int i, n = X->pciseg ? X->pcin : 0, agp = -1, lpc = 0, pass, tries = 0; u16 ven, dev;
    r_pci = r_agp = 0; r_pcest = r_agest = r_isaest = 0;
    for (i = 0, p = l; i < n; i++, p += X->pcilen) {
        ven = *(u16 __far *)(p + 7); dev = *(u16 __far *)(p + 9);
        if (p[5] == 6 && p[4] == 1 && pc_lpc(ven, dev)) lpc |= 1;
        if (ven == 0x1283 && dev == 0x8888) lpc |= 2;           /* a PCI to ISA bridge for such boards */
        if (p[0] && p[5] == 3 && p[23]) agp = i;                /* a card behind the AGP bridge */
    }
    if (lpc == 1 || micro_channel()) r_isa = r_isard = 0;       /* what was timed is no ISA bus */
    if (!n || a_v86()) return;
    r.ax = 0xB101; a_int(0x1A, &r);
    pc_mech = r.fl & 1 || r.ax >> 8 ? 0 : r.ax & 3;
    if (!pc_mech) return;
    /* a card behind a PCI bridge first: in a newer chipset nothing on bus 0 is on a real one */
    for (pass = 0; pass < 2; pass++) for (i = 0, p = l; i < n && !r_pci && tries < 3; i++, p += X->pcilen) {
        if (!p[0] != pass || p[2] || p[5] == 6 && (!p[4] || p[4] == 4)) continue;
        if (agp >= 0 && p[0] == l[agp * X->pcilen]) continue;
        tries++;
        r_pci = pc_time(p, 600, 5200, 900, 2350, 4650);         /* 21.5 to 42.5 MHz */
    }
    pc_intel(l, n); pc_ali(l, n);
    if (agp < 0) return;
    r_agp = pc_time(l + agp * X->pcilen, 300, 2300, 450, 1110, 2100);
    /* the two clocks come from one divider, AGP's twice as fast; else it was the CPU's bus */
    if (r_pci && (!r_agp || r_agp * 2 > r_pci + r_pci / 16 || r_agp * 2 < r_pci - r_pci / 16)) { r_agp = r_pci / 2; r_agest = 1; }
    else if (r_agp && !r_pci) { r_pci = r_agp * 2; r_pcest = 1; }
}
