/* Which CPU this is, where SPEEDSYS's own detection has gaps: chips without
 * CPUID, clock multipliers, caches, and the names of later CPUs.
 *
 * cpu_id() runs before the CPU's line is printed, cpu_ratio() once its clock
 * is known. They only set X->c_*; speedsys.asm uses what is set. The hardware
 * is reached through the a_*() functions alone (xta.asm), so that
 * tests/cputest.c can run this file with made-up CPUs. */
static u32 c_sig, c_r[4];
static int c_fam, c_mod, c_step, c_v86;
static enum { V_NONE, V_INTEL, V_AMD, V_CYRIX, V_IDT, V_UMC, V_NSC, V_RISE, V_SIS, V_NEXGEN, V_TM, V_OTHER } c_vend;
static char c_brand[49];
static u32 c_xmax, c_max;

static void leaf(u32 l, u32 sub) { a_cpuid(l, sub, (u32 __far *)c_r); }
static void cname(const char *s) { int i = 0; while (*s && i < sizeof X->c_name - 1) X->c_name[i++] = *s++; X->c_name[i] = 0; }
static void ccode(const char *s) { int i = 0; while (*s && i < sizeof X->c_code - 1) X->c_code[i++] = *s++; X->c_code[i] = 0; }
/* s holds t; upper and lower case count as the same */
static int has(const char *s, const char *t)
{
    int i;
    for (; *s; s++) { for (i = 0; t[i] && (s[i] | 32) == (t[i] | 32); i++) ; if (!t[i]) return 1; }
    return 0;
}
static int near_mhz(u16 mhz) { u32 m = mhz * 100UL, d = m / 50; return X->c_mhz + d >= m && X->c_mhz <= m + d; }     /* 2 % */

/* The name the CPU gives itself, less the parts that say nothing. In the processor's box
 * a line has room for 32 characters, or 24 and the clock: a longer name loses more words,
 * and if it still is too long SPEEDSYS leaves out the clock (XtNameLong) */
static void brand(void)
{
    static const char *const cut2[] = {" dual core", " dual-core", "dual core ", "dual-core ", " quad-core", "quad-core ", " technology", 0};
    static const char *const cut[] = {"(tm)", "(r)", " cpu", " processor", 0};
    static char raw[49]; const char *p; int i, k, n = 0;
    c_brand[0] = 0;
    if (c_xmax < 0x80000004UL) return;
    for (i = 0; i < 3; i++) { leaf(0x80000002UL + i, 0); for (k = 0; k < 16; k++) raw[i * 16 + k] = (char)(c_r[k >> 2] >> (k & 3) * 8); }
    raw[48] = 0;
    for (p = raw; *p; ) {
        if (*p == '@') break;
        for (i = 0; cut[i]; i++) { for (k = 0; cut[i][k] && (p[k] | 32) == (cut[i][k] | 32); k++) ; if (!cut[i][k]) break; }
        if (cut[i]) { p += k; continue; }
        if (*p == ' ' && (!n || c_brand[n - 1] == ' ')) { p++; continue; }
        c_brand[n++] = (u8)*p < 32 || (u8)*p > 126 ? '?' : *p; p++;
    }
    while (n && c_brand[n - 1] == ' ') n--;
    c_brand[n] = 0;
    for (i = 0; n > 24 && cut2[i]; i++) for (p = c_brand; *p; p++) {
        for (k = 0; cut2[i][k] && (p[k] | 32) == cut2[i][k]; k++) ;
        if (cut2[i][k]) continue;
        n -= k; memmove((char *)p, p + k, strlen(p + k) + 1); break;
    }
    if (n > 32) c_brand[32] = 0;
}

/* ---- without CPUID ---- */
static const char *const s_cyr0[8] = {"Cyrix Cx486SLC", "Cyrix Cx486DLC", "Cyrix Cx486SLC2", "Cyrix Cx486DLC2",
                                      "Cyrix Cx486SRx", "Cyrix Cx486DRx", "Cyrix Cx486SRx2", "Cyrix Cx486DRx2"};
static const char *const s_cyrs[4] = {"Cyrix Cx486S", "Cyrix Cx486S2", "Cyrix Cx486Se", "Cyrix Cx486S2e"};

/* DIR0 and DIR1 if there are any, and what they say about the clock. The way
 * to find out is Cyrix's and Linux's: the first Cx486SLC/DLC and TI's chips
 * have no DIRs, and no writable MAPEN bits in CCR3 either.
 * But a register the CPU doesn't have goes out to the chipset, and a board with a TI
 * 486SXLC hangs when FEh is read. So a CPU without an FPU of its own is only asked if
 * its cache isn't a TI486SXL's. The read of CCR0 is for a bus that keeps the last value. */
static int dir_safe(void)
{
    if (X->noprobe) return 0;
    if (c_fam) return 1;                                    /* CPUID says it's Cyrix's */
    if (X->c_class & 0x40 && (c_v86 || a_ne()) && a_fpuin()) return 1;
    POST(0x24, 0);
    return !c_v86 && a_tr4() != 1;
}
static void cyrix_dir(void)
{
    static const u8 m1[8] = {4, 8, 0, 0, 16, 12, 0, 0};     /* x 4; index & 5 */
    static const u8 m2[8] = {4, 8, 10, 12, 14, 16, 18, 20};
    static const u8 gx1[8] = {4, 6, 4, 6, 7, 8, 7, 5}, gx2[8] = {4, 10, 4, 6, 9, 5, 7, 8};
    int c3, t, l, q = 0;
    POST(0x25, 0xC3);
    c3 = a_cyr(0xC3); a_cyw(0xC3, c3 ^ 0x80); a_cyr(0xC0); t = a_cyr(0xC3); a_cyw(0xC3, c3);
    if (!((t ^ c3) & 0x80)) return;
    X->c_dirok = 1; POST(0x25, 0xFE); X->c_dir0 = (u8)a_cyr(0xFE); POST(0x25, 0xFF); X->c_dir1 = (u8)a_cyr(0xFF);
    l = X->c_dir0 & 15;
    switch (X->c_dir0 >> 4) {
    case 0: q = l & 2 ? 8 : 4; break;                       /* SLC2, DLC2, SRx2, DRx2 */
    case 1: q = l < 8 ? (l & 1 ? 8 : 4) : l == 15 ? 12 : l == 11 ? 8 : l == 10 ? 4 : 0; break;
    case 2: case 3: q = m1[l & 5]; break;
    case 4: q = c_fam ? (X->c_dir1 >= 0x50 ? gx2 : gx1)[l & 7] : l & 1 ? 12 : 16;
            if (c_fam == 4) q = l & 1 ? 12 : 16;            /* MediaGX with CPUID turned on */
            break;
    case 5: q = m2[l & 7]; break;
    }
    X->c_ratio = q * 25;
}
static void cyrix_name(void)
{
    int l = X->c_dir0 & 15, t;
    X->c_div = 4765138UL;                                   /* DIV by a doubleword: 38 or 39 clocks */
    if (X->c_dirok) switch (X->c_dir0 >> 4) {
    case 0: X->c_l1 = 1; if (l < 8) cname(s_cyr0[l]); else cname("Cyrix Cx486SLC/DLC"); return;
    case 1:
        if (l < 4) { X->c_l1 = 2; cname(s_cyrs[l]); return; }
        X->c_l1 = 8;
        if (X->c_dir1 & 0x80) cname(l == 15 ? "TI 486DX4" : l == 11 ? "TI 486DX2" : "TI 486DX");
        else cname(l == 15 ? "Cyrix Cx486DX4" : l == 11 ? "Cyrix Cx486DX2" : "Cyrix Cx486DX");
        return;
    case 2: X->c_div = 5561161UL; X->c_l1 = 16; cname("Cyrix 5x86"); return;
    case 3: X->c_div = 1597501UL; X->c_l1 = 16; cname(X->c_dir1 > 0x21 ? "Cyrix 6x86L" : "Cyrix 6x86"); return;
    case 4: X->c_div = 1597501UL; X->c_l1 = 16; cname("Cyrix MediaGX"); return;
    case 5: X->c_div = 1597501UL; X->c_l1 = 64; cname(X->c_dir1 > 7 && X->c_dir1 < 0x80 ? "Cyrix M II" : "Cyrix 6x86MX"); return;
    default: return;                                        /* SPEEDSYS shows the number */
    }
    if (X->noprobe || c_v86) { X->c_l1 = 1; cname("Cyrix/TI 486"); return; }
    POST(0x24, 1);
    if (a_tr4() >= 1) {
        POST(0x25, 0xC0);
        X->c_l1 = 8; X->c_ratio = a_cyr(0xC0) & 0x40 ? 200 : 100;
        cname(a_et() ? "TI 486SXL" : "TI 486SXLC"); return;
    }
    /* no DIRs. Bit 2 of CCR2 is there on a Cx486S */
    POST(0x25, 0xC2);
    l = a_cyr(0xC2); a_cyw(0xC2, l ^ 4); a_cyr(0xC0); t = a_cyr(0xC2); a_cyw(0xC2, l);
    if ((t ^ l) & 4) { X->c_l1 = 2; X->c_ratio = 100; cname("Cyrix Cx486S"); return; }
    X->c_l1 = 1; X->c_ratio = 100;
    cname(a_et() ? "Cyrix/TI 486DLC" : "Cyrix/TI 486SLC");
}
/* IBM's own 486s have registers of their own at MSR 1000h */
static int ibm(void)
{
    static u32 m[2]; int k, bl;
    POST(0x21, 0);
    if (c_v86 || !a_rdmsr(0x1000, (u32 __far *)m)) return 0;
    X->c_l1st = m[0] & 0x80 ? 0 : 3;
    if (!a_rdmsr(0x1002, (u32 __far *)m)) { X->c_l1 = 8; X->c_ratio = 100; cname("IBM 386SLC"); return 1; }
    k = (int)(m[0] >> 24 & 7);
    bl = a_rdmsr(0x1004, (u32 __far *)m);
    X->c_l1 = 16; X->c_ratio = k == 0 ? 100 : k == 3 ? 200 : k == 4 ? 300 : 0;
    if (bl) cname(k == 3 ? "IBM 486BL2" : k == 4 ? "IBM 486BL3" : "IBM 486BL");
    else cname(k == 3 ? "IBM 486SLC2" : k == 4 ? "IBM 486SLC3" : "IBM 486SLC");
    return 1;
}
static void old_cpu(void)
{
    if (ibm()) { X->c_div = 0; return; }
    POST(0x22, 0);
    if ((X->c_class & 15) == 3) {
        if (a_nexgen()) { cname("NexGen Nx586"); X->c_l1 = 32; X->c_ratio = 200; return; }
        cname(c_v86 ? "80386" : a_et() ? "80386DX" : "80386SX");
        return;
    }
    if (a_div52()) { if (dir_safe()) cyrix_dir(); cyrix_name(); return; }
    X->c_l1 = 8;                                            /* a 486 from Intel or AMD */
}

/* ---- with CPUID ---- */
static void caches(void)
{
    static u32 kb[4]; int i, t, l; u32 v;
    if (c_vend == V_INTEL) {
        if (c_max >= 4) for (i = 0; i < 8; i++) {
            leaf(4, i); t = (int)c_r[0] & 31; l = (int)(c_r[0] >> 5) & 7;
            if (!t || i == 0 && t > 3) break;
            v = ((c_r[1] >> 22) + 1) * ((c_r[1] >> 12 & 1023) + 1) * ((c_r[1] & 4095) + 1);
            v = c_r[2] >= 1023 ? v * ((c_r[2] + 1) >> 10) : v * (c_r[2] + 1) >> 10;
            if (i == 0) kb[1] = kb[2] = kb[3] = 0;
            if (l >= 1 && l <= 3) kb[l] += v;
        }
        if (c_max >= 4 && i) {
            if (c_fam != 15) X->c_l1 = (u16)kb[1];          /* a Pentium 4 leaves out its code cache */
            X->c_l2 = (u16)kb[2]; X->c_l3 = (u16)kb[3]; return;
        }
        if (c_fam == 5) X->c_l1 = c_mod == 3 || c_mod == 4 || c_mod == 8 ? 32 : 16;
        if (c_fam == 4) X->c_l1 = c_mod >= 8 ? 16 : 8;
        return;
    }
    if (c_xmax >= 0x80000005UL && c_vend != V_CYRIX) {
        leaf(0x80000005UL, 0); X->c_l1 = (u16)((c_r[2] >> 24) + (c_r[3] >> 24));
        if (c_xmax >= 0x80000006UL) {
            leaf(0x80000006UL, 0); v = c_r[2] >> 16;
            if (c_vend == V_IDT && c_fam == 6 && (c_mod == 7 || c_mod == 8)) v >>= 8;   /* the size is elsewhere on these */
            if (c_vend == V_IDT && c_fam == 6 && c_mod == 9 && v == 65) v = 64;
            if (c_vend == V_AMD && c_fam == 6 && c_mod == 3 && c_step == 0) v = 64;     /* Duron A0 says 1 KB */
            X->c_l2 = (u16)v;
            if (c_vend == V_AMD && c_fam >= 16) X->c_l3 = (u16)((c_r[3] >> 18) * 512);
        }
    }
    if (X->c_l1) return;
    switch (c_vend) {
    case V_AMD: X->c_l1 = c_fam == 4 ? (c_mod >= 14 ? 16 : 8) : c_fam == 5 && c_mod == 0 ? 24 : 0; break;
    case V_UMC: X->c_l1 = 8; break;
    case V_CYRIX: X->c_l1 = c_fam == 6 ? 64 : 16; if (c_fam == 6 && c_mod == 5) { X->c_l1 = 64; X->c_l2 = 256; } break;
    case V_IDT: if (c_fam == 5) X->c_l1 = 64; break;
    case V_RISE: case V_SIS: case V_NSC: X->c_l1 = 16; break;
    }
}
static const struct { u8 mod; const char *name, *code; } i6[] = {
    {9, "Intel Pentium M", "Banias (0.13)"}, {13, "Intel Pentium M", "Dothan (0.09)"}, {14, "Intel Core", "Yonah (65 nm)"},
    {15, "Intel Core 2", "Merom/Conroe (65 nm)"}, {22, "Intel Celeron", "Conroe-L (65 nm)"}, {23, "Intel Core 2", "Penryn (45 nm)"},
    {29, "Intel Xeon", "Dunnington (45 nm)"}, {28, "Intel Atom", "Bonnell (45 nm)"}, {38, "Intel Atom", "Bonnell (45 nm)"},
    {26, "Intel Core i7", "Bloomfield (45 nm)"}, {30, "Intel Core i5/i7", "Lynnfield (45 nm)"}, {31, "Intel Core i7", "Nehalem (45 nm)"},
    {37, "Intel Core i3/i5", "Westmere (32 nm)"}, {44, "Intel Core i7", "Gulftown (32 nm)"}, {46, "Intel Xeon", "Beckton (45 nm)"}, {47, "Intel Xeon", "Westmere (32 nm)"}, {0}};
static const struct { u8 mod; const char *code; } a16[] = {
    {2, "Barcelona (65 nm)"}, {4, "Deneb (45 nm)"}, {5, "Propus (45 nm)"}, {6, "Regor (45 nm)"}, {8, "Istanbul (45 nm)"},
    {9, "Magny-Cours (45 nm)"}, {10, "Thuban (45 nm)"}, {0}};
/* CPUs that SPEEDSYS doesn't know by number: their own name, or the family's */
static void later(void)
{
    static const char k8[] = "CDEEFFGG????F???";        /* by the extended model */
    static char kc[] = "K8, rev. ?"; const char *f = 0; int i, own = 0;
    if (c_vend == V_INTEL && c_fam == 6 && c_mod >= 9 && c_mod != 10 && c_mod != 11) {
        own = 1; f = "Intel family 6";
        for (i = 0; i6[i].mod; i++) if (i6[i].mod == c_mod) { f = i6[i].name; ccode(i6[i].code); }
    }
    if (c_vend == V_INTEL && c_fam == 15 && c_mod >= 3) {
        own = 1; f = "Intel Pentium 4";
        ccode(c_mod == 6 ? "Cedar Mill (65 nm)" : c_mod == 3 || c_mod == 4 ? "Prescott (0.09)" : "");
    }
    if (c_vend == V_AMD) {
        if (c_fam == 6 && (has(c_brand, "Duron") || has(c_brand, "Sempron") || has(c_brand, "Geode"))) own = 1;
        if (c_fam == 5 && c_mod >= 10 && c_mod != 13) { own = 1; f = "AMD Geode"; ccode("Geode LX (0.13)"); }
        if (c_fam >= 15) { own = 1; f = c_fam == 15 ? "AMD K8" : "AMD K10"; }
        if (c_fam == 15) { kc[9] = k8[c_mod >> 4 & 15]; if (kc[9] != '?') ccode(kc); }
        if (c_fam == 16) for (i = 0; a16[i].mod; i++) if (a16[i].mod == c_mod) ccode(a16[i].code);
    }
    if (c_vend == V_IDT && c_fam == 6 && c_mod >= 10) {
        own = 1; f = c_mod == 15 ? "VIA Nano" : "VIA C7";
        ccode(c_mod == 15 ? "Isaiah (65 nm)" : "Esther (0.09)");
    }
    if (c_vend == V_OTHER && c_brand[0]) own = 1;
    if (!own) return;
    cname(c_brand[0] && !has(c_brand, "Genuine") && !has(c_brand, "unknown") && !has(c_brand, "Engineering") ? c_brand : f ? f : "");
}
static void new_cpu(void)
{
    static const char *const v[] = {"GenuineIntel", "AuthenticAMD", "CyrixInstead", "CentaurHauls", "UMC UMC UMC ",
                                    "Geode by NSC", "RiseRiseRise", "SiS SiS SiS ", "NexGenDriven", "GenuineTMx86", 0};
    static char id[13]; int i, k;
    POST(0x20, 0);
    leaf(0, 0); c_max = c_r[0];
    for (i = 0; i < 12; i++) { k = i < 4 ? 1 : i < 8 ? 3 : 2; id[i] = (char)(c_r[k] >> (i & 3) * 8); }
    c_vend = V_OTHER;
    for (i = 0; v[i]; i++) { for (k = 0; k < 12 && v[i][k] == id[k]; k++) ; if (k == 12) c_vend = i + 1; }
    if (c_max < 1) return;
    leaf(1, 0); c_sig = c_r[0] & 0x0FFFFFFFUL;
    c_step = (int)c_sig & 15; c_mod = (int)(c_sig >> 4) & 15; c_fam = (int)(c_sig >> 8) & 15;
    if (c_fam == 15) c_fam += (int)(c_sig >> 20) & 255;
    if (c_fam >= 15 || c_fam == 6) c_mod += (int)(c_sig >> 12) & 0xF0;
    leaf(0x80000000UL, 0); c_xmax = c_r[0] >= 0x80000000UL && c_r[0] < 0x80010000UL ? c_r[0] : 0;
    brand();
    if (c_vend == V_CYRIX && c_fam <= 6 && !(c_fam == 6 && c_mod) && dir_safe()) cyrix_dir();
    if (c_vend == V_UMC) {
        cname(c_mod == 1 ? "UMC U5D" : c_mod == 2 ? "UMC U5S" : c_mod == 3 ? "UMC U486DX2" : c_mod == 5 ? "UMC U486SX2" : "UMC 486");
        X->c_ratio = c_mod == 3 || c_mod == 5 ? 200 : 100;
    }
    if (c_vend == V_NSC) { cname(c_mod == 4 ? "NSC Geode GX1" : c_mod == 5 ? "NSC Geode GX2" : "NSC Geode"); X->c_div = 1597501UL; }
    if (c_vend == V_CYRIX && c_fam == 6 && !c_mod) cname(X->c_dirok && X->c_dir1 > 7 && X->c_dir1 < 0x80 ? "Cyrix M II" : "Cyrix 6x86MX");
    if (c_vend == V_INTEL && c_fam == 4 && c_mod == 9) cname("Intel 486DX4WB");
    if (c_vend == V_INTEL && c_fam == 5 && c_mod == 3) cname("Intel Pentium OverDrive");
    later(); caches();
    /* the FDIV bug by trying, F00F by family: every Pentium and Pentium MMX has it */
    if (c_vend == V_INTEL && c_fam == 5) {
        X->c_bugs = 2; POST(0x26, 0);
        if (X->c_class & 0x40 && a_fdiv()) X->c_bugs |= 1;
    }
}

/* The clock from a chain of ADDs, in 0.01 MHz. A CPU that can't get at its
 * cache takes longer than DIV says, and then DIV counts. */
static u32 add_mhz(void)
{
    u16 best = 0xFFFF, a, b, c0, c1; int i;
    pit2();
    for (i = 0; i < 3; i++) {
        _disable(); a_adds(4, 0); c0 = pit(); a_adds(400, 0); c1 = pit(); a = c0 - c1;
        a_adds(4, 1); c0 = pit(); a_adds(400, 1); c1 = pit(); _enable(); b = c0 - c1;
        if (a > b && a - b < best) best = a - b;
    }
    pit3();
    return best == 0xFFFF || !best ? 0 : 6109092UL / best;
}
static void l1_state(void)
{
    u32 cr0; int wb = 0, k = X->c_class & 15;
    if (X->c_l1st || k < 4 || c_v86) return;
    cr0 = a_cr0();
    if (cr0 & 0x40000000UL) { X->c_l1st = 3; return; }
    if (c_vend == V_NONE && !X->c_name[0]) wb = 0;                          /* 486s without CPUID write through */
    else if (c_vend == V_NONE || c_vend == V_CYRIX) {
        if (!X->c_dirok || X->c_dir0 >> 4 > 2) { if (X->c_dirok) return; }  /* 6x86 and later */
        else if (X->c_dir0 >> 4) wb = (cr0 & 0x20000000UL) != 0;            /* Cyrix turns write-back on with CR0.NW */
    }
    else if (c_fam != 4) return;
    else if (c_vend == V_INTEL || c_vend == V_AMD) wb = c_mod == 7 || c_mod == 9 || c_mod == 15;
    X->c_l1st = wb ? 2 : 1;
}

static void cpu_id(void)
{
    int cl = X->c_class & 15;
    X->c_name[0] = X->c_code[0] = 0; X->c_ratio = 0; X->c_est = 0; X->c_div = X->c_mhz = 0;
    X->c_l1 = X->c_l2 = X->c_l3 = 0; X->c_l1st = X->c_bugs = X->c_dirok = X->c_dir0 = X->c_dir1 = 0;
    c_sig = 0; c_fam = c_mod = c_step = 0; c_vend = V_NONE; c_brand[0] = 0; c_max = c_xmax = 0;
    c_v86 = a_v86();
    if (X->c_class & 0x80) new_cpu(); else old_cpu();
    POST(0x27, 0);
    l1_state();
    POST(0x28, 0);
    if (cl == 4 && !(X->c_feat & 0x10) || cl == 3 && X->c_l1 == 16) {        /* no TSC; IBM's may count as a 386 */
        u32 m = add_mhz(), d = X->c_divt ? (X->c_div ? X->c_div : 5005045UL) * 100 / X->c_divt : 0;
        if (m && m >= d - d / 8) X->c_mhz = m;
    }
}

/* The multiplier, now that c_mhz is the clock. What the CPU doesn't say is
 * taken from the speeds it was sold at: c_est */
static const struct { u16 mhz, r; } p54[] = {{75, 150}, {90, 150}, {100, 150}, {120, 200}, {133, 200}, {150, 250}, {166, 250}, {180, 300}, {200, 300}, {0}},
    p55[] = {{120, 200}, {133, 200}, {150, 250}, {166, 250}, {187, 250}, {200, 300}, {225, 300}, {233, 350}, {262, 350}, {266, 400}, {300, 450}, {0}},
    p5[] = {{60, 100}, {66, 100}, {0}}, i486[] = {{25, 100}, {33, 100}, {40, 100}, {66, 200}, {75, 300}, {80, 200}, {100, 300}, {120, 300}, {0}},
    k6[] = {{166, 250}, {200, 300}, {233, 350}, {266, 400}, {300, 450}, {0}}, wc[] = {{180, 300}, {200, 300}, {225, 300}, {240, 400}, {0}};
static void cpu_ratio(void)
{
    static u32 m[2]; u16 r = X->c_ratio; int i;
#define TAB(t) { for (i = 0; t[i].mhz; i++) if (near_mhz(t[i].mhz)) { r = t[i].r; X->c_est = 1; break; } }
    if (r) return;
    if (c_vend == V_NONE) { if ((X->c_class & 15) == 4 && !X->c_name[0]) TAB(i486) }
    else if (c_fam == 4 && c_vend == V_INTEL) r = c_mod == 3 || c_mod == 5 || c_mod == 7 ? 200 : c_mod >= 8 ? (X->c_est = 1, 300) : 100;
    else if (c_fam == 4 && c_vend == V_AMD) {
        r = c_mod >= 14 ? 400 : c_mod >= 8 ? 300 : c_mod == 3 || c_mod == 7 ? 200 : 0;
        /* the first Am486DX4 has the number of a DX2, which went up to 80 MHz */
        if (c_mod == 3 && (X->c_mhz > 9000 || near_mhz(75))) { r = 300; cname("AMD Am486DX4"); }
    }
    else if (c_fam == 5 && c_vend == V_INTEL) {
        if (c_mod == 3) { r = 250; X->c_est = 1; }
        else if (c_mod == 1) TAB(p5)
        else if (c_mod == 2 || c_mod == 7) TAB(p54)
        else if (c_mod == 4 || c_mod == 8) TAB(p55)
    }
    else if (c_fam == 5 && c_vend == V_AMD) {
        if (c_mod <= 3) { r = c_mod == 2 ? 175 : c_mod == 3 ? 200 : 150; X->c_est = 1; }
        else if (c_mod == 6 || c_mod == 7) TAB(k6)
    }
    else if (c_fam == 5 && c_vend == V_IDT) TAB(wc)
    else if (c_v86 || !(X->c_feat & 0x20)) ;
    else if (c_vend == V_INTEL && c_fam == 15 && c_mod >= 3) { if (a_rdmsr(0x2C, (u32 __far *)m)) r = (u16)(m[0] >> 24) * 100; }
    else if (c_vend == V_INTEL && c_fam == 6 && c_mod >= 9 && c_mod != 10 && c_mod != 11) {
        if (c_mod == 26 || c_mod == 30 || c_mod == 31 || c_mod == 37 || c_mod == 44 || c_mod == 46 || c_mod == 47) {
            if (a_rdmsr(0xCE, (u32 __far *)m)) r = (u16)(m[0] >> 8 & 255) * 100;
        } else if (a_rdmsr(0x198, (u32 __far *)m)) {
            r = (u16)(m[1] >> 8 & 31) * 100;                /* the highest one, which the TSC counts at */
            if (r && m[1] & 0x4000) r += 50;
            if (!r || c_mod == 9 || c_mod == 13) r = (u16)(m[0] >> 8 & 31) * 100;       /* the present one */
        }
    }
    else if (c_vend == V_AMD && c_fam == 15) { if (a_rdmsr(0xC0010042UL, (u32 __far *)m)) r = ((u16)m[0] & 63) * 50 + 400; }
    else if (c_vend == V_AMD && c_fam == 16) { if (a_rdmsr(0xC0010064UL, (u32 __far *)m)) r = (((u16)m[0] & 63) + 16) * 50 >> ((u16)m[0] >> 6 & 7); }
    if (r > 6000) r = 0;
    X->c_ratio = r;
}
