/* Is this an emulator or a virtual machine? Most say so somewhere: in the drive's name, in
 * CPUID's hypervisor leaf, by a PCI device no real board has, or in the BIOS. 86Box and PCem
 * copy real PCs and say it only in the drive's name. Without that name there is a guess from
 * the timing: see emu_timing(). The number goes into the QR code: only add names at the end,
 * here and in web/speedsys-code.js, which also does the drive, PCI and timing checks, for codes from
 * before this one. GPL, like SPEEDSYS. */
#define EMU_MAYBE 31
static const char *const emu_name[] = {"", "86Box", "PCem", "DOSBox", "DOSBox-X", "QEMU", "Bochs or QEMU", "VirtualBox",
    "VMware", "KVM", "Hyper-V", "Virtual PC or Hyper-V", "Xen", "Parallels", "a virtual machine"};
static u8 emu_no;
static int emu_eq(const char __far *p, const char *s) { while (*s) if (*p++ != *s++) return 0; return 1; }

static int emu_drive(void)                          /* drive names, as IDENTIFY gave them */
{
    static const struct { const char *s; u8 no; } t[] = {{"86B_", 1}, {"PCemHD", 2}, {"QEMU ", 5}, {"VBOX ", 7}, {"VMware ", 8}, {"Virtual HD", 11}};
    int d, i; u16 __far *tab = MK_FP(FP_SEG(X), X->s_drives);
    if (X->s_drives) for (d = 0; d < 8; d++) for (i = 0; i < sizeof t / sizeof *t; i++)
        if (emu_eq(MK_FP(FP_SEG(X), tab[d]), t[i].s)) return t[i].no;
    return 0;
}
static int emu_pci(void)
{
    u8 __far *p = MK_FP(X->pciseg, 0); int i, n = X->pciseg ? X->pcin : 0, r = 0; u16 v, d;
    for (i = 0; i < n; i++, p += X->pcilen) {
        v = *(u16 __far *)(p + 7); d = *(u16 __far *)(p + 9);
        if (v == 0x80EE) return 7;
        if (v == 0x15AD) return 8;
        if (v == 0x5853) return 12;
        if (v == 0x1AB8) return 13;
        if (v == 0x1414 && d == 0x5353) return 10;
        if (v == 0x1AF4 || v == 0x1B36 || *(u32 __far *)(p + 12) == 0x11001AF4UL) return 5;
        if (v == 0x1234 && d == 0x1111) r = 6;
    }
    return r;
}
static int emu_cpuid(void)
{
    static const struct { const char *s; u8 no; } t[] = {{"TCGTCGTCGTCG", 5}, {"VBoxVBoxVBox", 7}, {"VMwareVMware", 8}, {"KVMKVMKVM", 9},
        {"Microsoft Hv", 10}, {"XenVMMXenVMM", 12}, {"prl hyperv", 13}, {" lrpepyh", 13}};
    int i;
    if (!c_sig) return 0;
    leaf(1, 0);
    if (!(c_r[2] >> 31)) return 0;                  /* the bit is 0 in every real processor */
    leaf(0x40000000UL, 0);
    for (i = 0; i < sizeof t / sizeof *t; i++) if (emu_eq((char __far *)&c_r[1], t[i].s)) return t[i].no;
    return 14;
}
static int emu_bios(void)
{
    u16 a;
    for (a = 0xE000; a < 0xFFF0; a++) if (emu_eq(MK_FP(0xF000, a), "DOSBox")) return emu_eq(MK_FP(0xF000, a + 6), "-X") ? 4 : 3;
    return 0;
}
/* 86Box and PCem don't slow memory down as a board does: the mainboard's cache is as fast
 * as the one in the processor, and memory takes under 3 times as long. In a real PC a
 * jump to memory costs far more (Am5x86-133: 7.5, 66 and 1139 ns). Only with L1 on */
static int emu_timing(void) { return X->l1kb && X->c_l1st != 3 && m_ok && m_kb && m_l1 && m_mb * 20 <= m_l1 * 23 && m_ram < m_l1 * 3; }

static void emu_id(void)
{
    if (emu_no && emu_no != EMU_MAYBE) return;
    if (!(emu_no = (u8)emu_drive()) && !(emu_no = (u8)emu_pci()) && !(emu_no = (u8)emu_cpuid()) && !(emu_no = (u8)emu_bios()) && emu_timing())
        emu_no = EMU_MAYBE;
}
static void emu_line(void)
{
    emu_id();
    if (!emu_no) return;
    o_s(emu_no == EMU_MAYBE ? "possible (timing)" : emu_name[emu_no]); line("Emulator");
}
