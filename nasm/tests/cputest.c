/* Runs cpu.h with made-up CPUs and prints what it makes of them:
 *   bash nasm/tests/cputest.sh
 * The values are typed in from published ones; this checks the logic,
 * not the CPUs. Cache sizes of 0 are left to speedsys.asm (CPUID leaf 2). */
#include <stdio.h>
#include <string.h>
#undef __far
#define __far
typedef unsigned char u8; typedef unsigned short u16; typedef unsigned long u32;
#pragma pack(push, 1)
#include "../xt.h"
#pragma pack(pop)
static struct xt xx, *X = &xx;
struct cpu { const char *want; const char *vendor; u32 max, sig, feat, mhz; const char *brand; u32 l1c, l1d, l2c, l3d; u32 l4[3]; u32 msr, lo, hi;
    int cl, dir, d0, d1, ccr2, et, tr4, nex, cyr, ccr0, fdiv; u32 cr0; };
static const struct cpu *C; static int ccr3;
static void a_cpuid(u32 l, u32 s, u32 *r)
{
    static const u8 lev[3] = {0x21, 0x43, 0x63};
    r[0] = r[1] = r[2] = r[3] = 0;
    if (l == 0) { r[0] = C->max; memcpy(r + 1, C->vendor, 4); memcpy(r + 3, C->vendor + 4, 4); memcpy(r + 2, C->vendor + 8, 4); }
    if (l == 1) { r[0] = C->sig; r[3] = C->feat; }
    /* 8 ways of 64 bytes: a KB is 2 sets */
    if (l == 4 && s < 3 && C->l4[s]) { r[0] = lev[s]; r[1] = 7UL << 22 | 63; r[2] = C->l4[s] * 2 - 1; }
    if (C->brand || C->l1c) {
        if (l == 0x80000000UL) r[0] = 0x80000008UL;
        if (C->brand && l >= 0x80000002UL && l <= 0x80000004UL) { char b[48]; memset(b, 0, 48); strncpy(b, C->brand, 48); memcpy(r, b + (l - 0x80000002UL) * 16, 16); }
        if (l == 0x80000005UL) { r[2] = C->l1c << 24; r[3] = C->l1d << 24; }
        if (l == 0x80000006UL) { r[2] = C->l2c << 16; r[3] = C->l3d << 18; }
    }
}
static int a_rdmsr(u32 n, u32 *r) { if (n != C->msr) return n == 0x1002 && C->msr == 0x1000 ? (r[0] = C->hi, 1) : n == 0x1004 && C->msr == 0x1000 && C->et; r[0] = C->lo; r[1] = C->hi; return 1; }
static u32 a_cr0(void) { return C->cr0; }
static int a_v86(void) { return 0; }
static int a_et(void) { return C->et; }
static int a_nexgen(void) { return C->nex; }
static int a_div52(void) { return C->cyr; }
static int a_tr4(void) { return C->tr4; }
static int a_ne(void) { return C->dir && C->d0 >> 4; }
static int a_fpuin(void) { return C->dir && C->d0 >> 4; }
static int hung;                                    /* a TI486SXL was asked for a register it doesn't have */
static void a_adds(u16 n, int h) { }
static int a_fdiv(void) { return C->fdiv; }
static int a_cyr(int i) { if (C->tr4 == 1 && i != 0xC0) hung++; return i == 0xC3 ? ccr3 : i == 0xC2 ? ccr3 >> 8 : i == 0xC0 ? C->ccr0 : i == 0xFE ? C->d0 : i == 0xFF ? C->d1 : 0xFF; }
static void a_cyw(int i, int v) { if (C->tr4 == 1) hung++; if (i == 0xC3 && C->dir) ccr3 = ccr3 & 0xFF00 | v; if (i == 0xC2 && C->ccr2) ccr3 = ccr3 & 0xFF | v << 8; }
static void pit2(void) {} static void pit3(void) {} static u16 pit(void) { return 0; }
#define _disable()
#define _enable()
#include "../cpu.h"
#define F 0x30
static const struct cpu t[] = {
 {"Cyrix/TI 486DLC|1/0/0|1.00 WT", 0,0,0,0,40, 0,0,0,0,0, {0}, 0,0,0, 4, 0,0,0,0, 1,0,0,1},
 {"Cyrix/TI 486SLC|1/0/0|1.00 off", 0,0,0,0,33, 0,0,0,0,0, {0}, 0,0,0, 4, 0,0,0,0, 0,0,0,1, 0,0,0x60000000UL},
 {"TI 486SXL|8/0/0|2.00 WT", 0,0,0,0,50, 0,0,0,0,0, {0}, 0,0,0, 4, 0,0,0,0, 1,1,0,1, 0x40},
 {"TI 486SXLC|8/0/0|1.00 WT", 0,0,0,0,25, 0,0,0,0,0, {0}, 0,0,0, 4, 0,0,0,0, 0,1,0,1, 0},
 {"Cyrix Cx486S|2/0/0|1.00 WT", 0,0,0,0,33, 0,0,0,0,0, {0}, 0,0,0, 4, 0,0,0,1, 0,0,0,1},
 {"Cyrix Cx486SLC|1/0/0|1.00 WT", 0,0,0,0,33, 0,0,0,0,0, {0}, 0,0,0, 4, 1,0x00,0,1, 0,0,0,1},
 {"Cyrix Cx486DLC|1/0/0|1.00 WT", 0,0,0,0,33, 0,0,0,0,0, {0}, 0,0,0, 4, 1,0x01,0,1, 0,0,0,1},
 {"Cyrix Cx486SLC2|1/0/0|2.00 WT", 0,0,0,0,50, 0,0,0,0,0, {0}, 0,0,0, 4, 1,0x02,0,1, 0,0,0,1},
 {"Cyrix Cx486DLC2|1/0/0|2.00 WT", 0,0,0,0,50, 0,0,0,0,0, {0}, 0,0,0, 4, 1,0x03,0,1, 0,0,0,1},
 {"Cyrix Cx486SRx|1/0/0|1.00 WT", 0,0,0,0,25, 0,0,0,0,0, {0}, 0,0,0, 4, 1,0x04,0,1, 0,0,0,1},
 {"Cyrix Cx486DRx|1/0/0|1.00 WT", 0,0,0,0,25, 0,0,0,0,0, {0}, 0,0,0, 4, 1,0x05,0,1, 0,0,0,1},
 {"Cyrix Cx486SRx2|1/0/0|2.00 WT", 0,0,0,0,50, 0,0,0,0,0, {0}, 0,0,0, 4, 1,0x06,0,1, 0,0,0,1},
 {"Cyrix Cx486DRx2|1/0/0|2.00 WT", 0,0,0,0,66, 0,0,0,0,0, {0}, 0,0,0, 4, 1,0x07,0,1, 0,0,0,1},
 {"Cyrix Cx486DX2|8/0/0|2.00 WB", 0,0,0,0,66, 0,0,0,0,0, {0}, 0,0,0, 4, 1,0x1B,0x32,1, 0,0,0,1, 0,0,0x20000000UL},
 {"TI 486DX4|8/0/0|3.00 WT", 0,0,0,0,100, 0,0,0,0,0, {0}, 0,0,0, 4, 1,0x1F,0xB2,1, 0,0,0,1},
 {"Cyrix 5x86|16/0/0|4.00 WB", 0,0,0,0,133, 0,0,0,0,0, {0}, 0,0,0, 4, 1,0x2C,0x13,1, 0,0,0,1, 0,0,0x20000000UL},
 {"Cyrix 6x86L|16/0/0|2.00 ", 0,0,0,0,133, 0,0,0,0,0, {0}, 0,0,0, 4, 1,0x31,0x22,1, 0,0,0,1},
 {"IBM 486BL3|16/0/0|3.00 ", 0,0,0,0,75, 0,0,0,0,0, {0}, 0x1000,0x80,0x04000000UL, 3, 0,0,0,0, 1},
 {"IBM 486SLC2|16/0/0|2.00 ", 0,0,0,0,50, 0,0,0,0,0, {0}, 0x1000,0x80,0x03000000UL, 3, 0,0,0,0, 0},
 {"NexGen Nx586|32/0/0|2.00 ", 0,0,0,0,93, 0,0,0,0,0, {0}, 0,0,0, 3, 0,0,0,0, 1,0,1},
 {"|8/0/0|2.00~ WT", 0,0,0,0,66, 0,0,0,0,0, {0}, 0,0,0, 4},
 {"UMC U5S|8/0/0|1.00 WT", "UMC UMC UMC ",1,0x423,0,33, 0,0,0,0,0, {0}, 0,0,0, 4},
 {"AMD Am486DX4|8/0/0|3.00 WT", "AuthenticAMD",1,0x432,1,100, 0,0,0,0,0, {0}, 0,0,0, 4},
 {"|8/0/0|2.00 WT", "AuthenticAMD",1,0x432,1,80, 0,0,0,0,0, {0}, 0,0,0, 4},
 {"|16/0/0|4.00 WB", "AuthenticAMD",1,0x4F4,1,133, 0,0,0,0,0, {0}, 0,0,0, 4},
 {"Intel 486DX4WB|16/0/0|3.00~ WB", "GenuineIntel",1,0x490,1,100, 0,0,0,0,0, {0}, 0,0,0, 4},
 {"|16/0/0|1.50~  FDIV F00F", "GenuineIntel",1,0x524,0x1BF,90, 0,0,0,0,0, {0}, 0,0,0, 0x44, 0,0,0,0, 0,0,0,0, 0,1},
 {"Cyrix M II|64/0/0|3.50 ", "CyrixInstead",2,0x601,0x80A135UL,233, 0,0,0,0,0, {0}, 0,0,0, 4, 1,0x54,0x08,1},
 {"|64/0/0|3.00~ ", "CentaurHauls",1,0x541,0x8001BFUL,200, 0,0,0,0,0, {0}, 0,0,0, 4},
 {"NSC Geode GX1|16/0/0|0.00 ", "Geode by NSC",2,0x540,0x808131UL,300, 0,0,0,0,0, {0}, 0,0,0, 4},
 {"|128/64/0|0.00 ", "CentaurHauls",1,0x678,0x803035UL,800, "VIA Ezra",64,64,0x4000,0, {0}, 0,0,0, 4},
 {"VIA Esther 1500MHz|128/128/0|0.00 Esther (0.09)", "CentaurHauls",1,0x6A9,0xA7C9BBFFUL,1500, "VIA Esther processor 1500MHz",64,64,128,0, {0}, 0,0,0, 4},
 {"Intel Pentium M 1.60GHz|0/0/0|16.00 Dothan (0.09)", "GenuineIntel",2,0x6D6,0xAFE9FBFFUL,1600, "         Intel(R) Pentium(R) M processor 1.60GHz",1,0,2048,0, {0}, 0x198,0x1000,0, 4},
 {"Intel Core2 Duo E8400|64/6144/0|9.00 Penryn (45 nm)", "GenuineIntel",10,0x10676UL,0xBFEBFBFFUL,3000, "Intel(R) Core(TM)2 Duo CPU     E8400  @ 3.00GHz",1,0,6144,0, {64,6144}, 0x198,0x0600,0x900, 4},
 {"Intel Core2 Duo E8500|64/6144/0|9.50 Penryn (45 nm)", "GenuineIntel",10,0x10676UL,0xBFEBFBFFUL,3166, "Intel(R) Core(TM)2 Duo CPU     E8500  @ 3.16GHz",1,0,6144,0, {64,6144}, 0x198,0x0600,0x4900, 4},
 {"Intel Core i7 920|64/256/8192|20.00 Bloomfield (45 nm)", "GenuineIntel",11,0x106A5UL,0xBFEBFBFFUL,2666, "Intel(R) Core(TM) i7 CPU         920  @ 2.67GHz",1,0,256,0, {64,256,8192}, 0xCE,0x1400,0, 4},
 {"Intel Core 2|64/4096/0|7.00 Merom/Conroe (65 nm)", "GenuineIntel",10,0x6F6,0xBFEBFBFFUL,1866, "Genuine Intel(R) CPU  @ 1.86GHz",1,0,4096,0, {64,4096}, 0x198,0x0700,0x700, 4},
 {"Intel Pentium 4 3.00GHz|0/1024/0|15.00 Prescott (0.09)", "GenuineIntel",5,0xF41,0xBFEBFBFFUL,3000, "              Intel(R) Pentium(R) 4 CPU 3.00GHz",1,0,1024,0, {16,1024}, 0x2C,0x0F000000UL,0, 4},
 {"AMD Duron|128/64/0|0.00 ", "AuthenticAMD",1,0x681,0x383FBFFUL,1600, "AMD Duron(tm)",64,64,64,0, {0}, 0,0,0, 4},
 {"AMD Athlon 64 X2 5600+|128/1024/0|14.00 K8, rev. F", "AuthenticAMD",1,0x40F32UL,0x78BFBFFUL,2813, "AMD Athlon(tm) 64 X2 Dual Core Processor 5600+",64,64,1024,0, {0}, 0xC0010042UL,0x14,0, 4},
 {"AMD Turion 64 X2 Mobile TL-60|128/512/0|10.00 K8, rev. G", "AuthenticAMD",1,0x60F81UL,0x78BFBFFUL,2000, "AMD Turion(tm) 64 X2 Mobile Technology TL-60",64,64,512,0, {0}, 0xC0010042UL,0x0C,0, 4},
 {"AMD Athlon 64 3200+|128/512/0|10.00 K8, rev. E", "AuthenticAMD",1,0x20FF0UL,0x78BFBFFUL,2000, "AMD Athlon(tm) 64 Processor 3200+",64,64,512,0, {0}, 0xC0010042UL,0x0C,0, 4},
 {"AMD Phenom II X4 955|128/512/6144|16.00 Deneb (45 nm)", "AuthenticAMD",5,0x100F42UL,0x178BFBFFUL,3200, "AMD Phenom(tm) II X4 955 Processor",64,64,512,12, {0}, 0xC0010064UL,0x10,0, 4},
 {"AMD K10|128/512/2048|0.00 Barcelona (65 nm)", "AuthenticAMD",5,0x100F22UL,0x178BFBFFUL,2300, "AMD Engineering Sample",64,64,512,4, {0}, 0,0,0, 4},
 {0}};
int main(void)
{
    static const char *const st[] = {"", "WT", "WB", "off"}; char b[200]; int bad = 0, n = 0;
    for (C = t; C->want; C++, n++) {
        memset(X, 0, sizeof *X); ccr3 = 0;
        X->c_class = (u8)(C->cl | (C->vendor ? 0x80 : 0)); X->c_feat = C->feat; X->c_divt = 50000;
        cpu_id(); X->c_mhz = C->mhz * 100 + (C->mhz % 100 == 33 || C->mhz % 100 == 66 ? 40 : 0); cpu_ratio();
        sprintf(b, "%s|%u/%u/%u|%u.%02u%s %s%s%s%s", X->c_name, X->c_l1, X->c_l2, X->c_l3, X->c_ratio / 100, X->c_ratio % 100, X->c_est ? "~" : "",
            st[X->c_l1st], X->c_code, X->c_bugs & 1 ? " FDIV" : "", X->c_bugs & 2 ? " F00F" : "");
        if (strcmp(b, C->want)) { printf("WRONG %s\n want %s\n", b, C->want); bad++; }
    }
    printf("%d CPUs, %d wrong\n", n, bad); return bad;
}
