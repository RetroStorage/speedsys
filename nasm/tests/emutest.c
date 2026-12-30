/* Runs emu.h on Windows with made-up machines: wcl386 -bt=nt emutest.c. Built for DOS (wcl -ms) it
 * only looks for DOSBox in the BIOS of the machine it is on. */
#include <stdio.h>
#include <string.h>
typedef unsigned char u8; typedef unsigned short u16; typedef unsigned long u32;
#ifdef __386__
#undef __far
#define __far
static u8 bios[65536], pcil[8 * 64]; static u8 data[4096];
static void *MK_FP(u32 s, u32 o) { return s == 0xF000 ? bios + o : s == 0x5000 ? pcil + o : data + o; }
#define FP_SEG(p) 0x1000
#else
#include <i86.h>
#endif
static struct { u16 s_drives, pciseg, l1kb; u8 pcin, pcilen, c_l1st; } *X, x;
static u32 c_sig, c_r[4], m_kb, m_l1, m_mb, m_ram; static int m_ok, hv; static char hvname[13];
static void leaf(u32 l, u32 s)
{
    s = s; memset(c_r, 0, sizeof c_r);
    if (l == 1) c_r[2] = hv ? 0x80000000UL : 0;
    if (l == 0x40000000UL) memcpy(&c_r[1], hvname, 12);
}
static void o_s(const char *s) { printf("%s", s); }
static void line(const char *s) { printf(" (%s)\n", s); }
#include "../emu.h"
#ifdef __386__
static int bad;
static void reset(void)
{
    int i; X = &x; memset(&x, 0, sizeof x); memset(bios, 0, sizeof bios); memset(pcil, 0, sizeof pcil); memset(data, 0, sizeof data);
    hv = 0; c_sig = 0x543; emu_no = 0; x.s_drives = 16; x.pciseg = 0x5000; x.pcilen = 60;
    for (i = 0; i < 8; i++) ((u16 *)(data + 16))[i] = (u16)(100 + i * 50);
    x.l1kb = 16; m_ok = 1; m_kb = 256; m_l1 = 75; m_mb = 660; m_ram = 11390;        /* the real Am5x86-133 */
}
static void pci(u16 v, u16 d, u32 sub) { u8 *p = pcil + x.pcin++ * x.pcilen; *(u16 *)(p + 7) = v; *(u16 *)(p + 9) = d; *(u32 *)(p + 12) = sub; }
static void want(int n, const char *what) { emu_id(); printf("%-32s %2d %s\n", what, emu_no, emu_no == n ? "ok" : "WRONG"); if (emu_no != n) bad = 1; reset(); }
int main(void)
{
    static const char *const d[] = {"86B_HD00", "PCemHD", "QEMU HARDDISK", "VBOX HARDDISK", "VMware Virtual IDE Hard Drive", "Virtual HD"};
    static const int dn[] = {1, 2, 5, 7, 8, 11}; int i;
    static const char *const h[] = {"TCGTCGTCGTCG", "VBoxVBoxVBox", "VMwareVMware", "KVMKVMKVM\0\0\0", "Microsoft Hv", "XenVMMXenVMM", " lrpepyh  vr", "somethingnew"};
    static const int hn[] = {5, 7, 8, 9, 10, 12, 13, 14};
    reset(); want(0, "real PC, no drive");
    strcpy((char *)data + 100, "QUANTUM FIREBALL EX6.4A"); pci(0x8086, 0x7000, 0); pci(0x5333, 0x8811, 0); want(0, "real PC, Quantum, Intel, S3");
    for (i = 0; i < 6; i++) { strcpy((char *)data + 100 + 50 * i, d[i]); want(dn[i], d[i]); }
    for (i = 0; i < 8; i++) { hv = 1; memcpy(hvname, h[i], 12); want(hn[i], h[i]); }
    hv = 1; c_sig = 0; want(0, "no CPUID");
    pci(0x8086, 0x1237, 0x11001AF4UL); want(5, "PCI: QEMU's subsystem");
    pci(0x8086, 0x1237, 0); pci(0x1234, 0x1111, 0); want(6, "PCI: 1234:1111");
    pci(0x1234, 0x1111, 0x11001AF4UL); want(5, "PCI: 1234:1111, QEMU's subsystem");
    pci(0x80EE, 0xBEEF, 0); want(7, "PCI: VirtualBox"); pci(0x15AD, 0x0405, 0); want(8, "PCI: VMware");
    pci(0x1414, 0x5353, 0); want(10, "PCI: Hyper-V"); pci(0x1414, 0x0001, 0); want(0, "PCI: other Microsoft");
    memcpy(bios + 0xE061, "DOSBox FakeBIOS v1.0", 20); want(3, "BIOS: DOSBox"); memcpy(bios + 0xE061, "DOSBox-X BIOS v1.0", 18); want(4, "BIOS: DOSBox-X");
    m_kb = 512; m_l1 = m_mb = 206; m_ram = 290; want(31, "86Box timing"); m_l1 = m_mb = 83; m_ram = 177; want(31, "86Box Pentium timing");
    m_l1 = m_mb = 206; m_ram = 290; x.c_l1st = 3; want(0, "the same with L1 off"); m_l1 = m_mb = 206; m_ram = 290; x.l1kb = 0; want(0, "the same without L1");
    return bad;
}
#else
int main(void) { X = &x; printf("%s\n", emu_name[emu_bios()]); return 0; }
#endif
