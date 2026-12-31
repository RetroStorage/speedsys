/* Reads the results in SPEEDSYS's QR code. GNU GPL, like SPEEDSYS.
 *
 *   const r = SpeedsysCode.decode(location.href);   // or the bare code
 *
 * Throws an Error if the code is damaged, incomplete or of an unknown format.
 * Speeds are in KB/s (disk) and MB/s (memory), times in ms, us or ns as named.
 * A value that was not measured is null. The code comes from outside: show
 * its texts as text (textContent), never as HTML. */
(function (root) {
  'use strict';
  const SET = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ-$*.:';
  const TEXT = ' 0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ.-/(),+:&\'#*_@=%[]<>!?"$;';
  const VLB = ['QDI QD6500', 'QDI QD6580', 'Appian ADI/2', 'Adaptec AIC-25PC10', 'VIA VT83C461', 'VIA VT82C496G',
    'CMD PCI-0640', 'Dataworld ADD2', 'UMC UM8672F', 'Lion3+', 'OPTi 82C611', 'Promise PDC20230C',
    'Promise PDC20630', 'Opus VIC', 'Winbond W83759A', 'ATronics 2015PL?', 'SiS 85C407'];
  /* nasm/emu.h's names, by number */
  const EMU = [null, '86Box', 'PCem', 'DOSBox', 'DOSBox-X', 'QEMU', 'Bochs or QEMU', 'VirtualBox', 'VMware', 'KVM', 'Hyper-V',
    'Virtual PC or Hyper-V', 'Xen', 'Parallels', 'a virtual machine'];
  /* The names in nasm/tokens.txt; tools/tokens.pl puts them here */
  const TOKENS = /* tokens */ (
    'INTEL PENTIUM|INTEL PENTIUM VRT|INTEL PENTIUM MMX|INTEL PENTIUM PRO|INTEL PENTIUM II|' +
    'INTEL PENTIUM II XEON|INTEL PENTIUM III|INTEL PENTIUM III-M|INTEL PENTIUM 4|INTEL XEON|' +
    'INTEL PENTIUM III XEON|INTEL CELERON|AMD AM486DX2|AMD AM486DX2WB|AMD AM486DX4|AMD AM486DX4WB|' +
    'AMD AM5X86|AMD AM5X86WB|AMD K5|AMD K6|AMD K6-2|AMD K6 III|AMD K6-2+|AMD K6 III+|AMD K7|AMD ATHLON|' +
    'AMD ATHLON 4|AMD ATHLON XP|AMD ATHLON MP|AMD DURON|AMD OPTERON|AMD K8|CYRIX CX486SLC|CYRIX CX486DLC|' +
    'CYRIX CX486SLC2|CYRIX CX486DLC2|CYRIX CX486SRX|CYRIX CX486DRX|CYRIX CX486SRX2|CYRIX CX486DRX2|' +
    'CYRIX CX486S|CYRIX CX486S2|CYRIX CX486SE|CYRIX CX486S2E|CYRIX CX486DX|CYRIX CX486DX2|CYRIX CX486DX4|' +
    'CYRIX 5X86|CYRIX 6X86|CYRIX GXM|CYRIX 6X86MX|CYRIX MII|CYRIX (M5/2-|CYRIX|VIA CYRIX III|' +
    'IDT WINCHIP C6|IDT WINCHIP 2|IDT WINCHIP 3|IDT WINCHIP 4|RISE MP6|RISE MP6 II|TRANSMETA CRUSOE|' +
    'INTEL 486DX|INTEL 486DX2|INTEL 486DX4|INTEL 486SX|INTEL 486SX2|80386SX|80386DX|80486SX|80486DX|' +
    'CYRIX CX486SLC/DLC|TI 486DX4|TI 486DX2|TI 486DX|CYRIX 6X86L|CYRIX MEDIAGX|CYRIX M II|' +
    'CYRIX/TI 486SLC/DLC|TI 486SXL|TI 486SXLC|CYRIX/TI 486DLC|CYRIX/TI 486SLC|IBM 386SLC|IBM 486BL2|' +
    'IBM 486BL3|IBM 486BL|IBM 486SLC2|IBM 486SLC3|IBM 486SLC|NEXGEN NX586|INTEL PENTIUM M|INTEL CORE|' +
    'INTEL CORE 2|INTEL ATOM|INTEL CORE I7|INTEL CORE I5/I7|INTEL CORE I3/I5|INTEL FAMILY 6|DURON|' +
    'SEMPRON|GEODE|AMD GEODE|AMD K10|VIA NANO|VIA C7|GENUINE|ENGINEERING|GENUINEINTEL|AUTHENTICAMD|' +
    'CYRIXINSTEAD|CENTAURHAULS|UMC UMC UMC|GEODE BY NSC|RISERISERISE|SIS SIS SIS|NEXGENDRIVEN|' +
    'GENUINETMX86|UMC U5D|UMC U5S|UMC U486DX2|UMC U486SX2|UMC 486|NSC GEODE GX1|NSC GEODE GX2|NSC GEODE|' +
    'INTEL 486DX4WB|INTEL PENTIUM OVERDRIVE|UMC U5SX|INTEL PENTIUM D|INTEL PENTIUM DUAL-CORE|' +
    'INTEL CELERON M|INTEL CELERON D|INTEL CORE2 DUO|INTEL CORE2 QUAD|INTEL CORE2 EXTREME|INTEL CORE I3|' +
    'INTEL CORE I5|INTEL CORE2|AMD ATHLON 64|AMD ATHLON 64 X2 DUAL CORE|AMD ATHLON II X2|' +
    'AMD ATHLON II X3|AMD ATHLON II X4|AMD PHENOM|AMD PHENOM II X2|AMD PHENOM II X4|AMD PHENOM II X6|' +
    'AMD SEMPRON|AMD TURION 64|AMD TURION 64 X2|VIA NEHEMIAH|VIA EZRA|VIA SAMUEL|VIA ESTHER|VIA C3|' +
    'MOBILE|PROCESSOR|TECHNOLOGY|EXTREME|INTEL 82420TX (SATURN)|INTEL 82420EX (ARIES)|' +
    'INTEL 82430NX/LX (NEPTUNE/MERCURY)|INTEL 82430FX (TRITON)|INTEL 82430MX (MOBILE TRITON)|' +
    'INTEL 82440FX (NATOMA)|INTEL 82430HX (TRITON II)|INTEL 82430VX (TRITON II)|' +
    'INTEL 82430TX (MOBILE TRITON II)|INTEL 810 (WHITNEY)|INTEL 810E|INTEL 82440LX/EX|INTEL 82440BX/ZX|' +
    'INTEL 82440GX|INTEL 82440MX|INTEL 82450GX/KX (ORION/MARS)|INTEL 82450NX|INTEL 82460GX|' +
    'INTEL 820 (CAMINO)|INTEL 840 (CARMEL)|INTEL 845 (BROOKDALE)|INTEL 815/E (SOLANO)|' +
    'INTEL 815/EM/EP/P (SOLANO)|INTEL 850|INTEL 860|INTEL 865GPEP|INTEL 875P|INTEL 82830MP (ALMADOR)|' +
    'INTEL 852GM MONTARA GM|VIA VT82C570 APOLLO|VIA VT82C580 VP,VPX,VPX/97|VIA 82C595 VP2,VP2/97|' +
    'VIA VT82C597 APOLLO VP3|VIA VT82C598 APOLLO MVP3|VIA VT8501 APOLLO MVP4|VIA VT8601 APOLLO PROMEDIA|' +
    'VIA PROSAVAGE PM133|VIA VT82C680 APOLLO P6|VIA VT82C69X APOLLO PRO/133/133A|VIA VT82C570MV|' +
    'VIA VT82C590 APOLLO VP2|VIA KX133|VIA KT133/KT133A|VIA KT266/A,KT333|VIA KLE133|VIA PM266/KM266|' +
    'VIA CLE266|VIA P4X266|VIA P4M266|VIA PN266/KN266|VIA P4X333|VIA P4N333|VIA K8T400M|VIA KT400/KT600|' +
    'VIA P4X600|VIA K8N400|VIA K8M400|VIA K8T890|VIA PT880|VIA PM880|VIA KM400|VIA P4X800|VIA P4M400|' +
    'AMD-751 (IRONGATE)|AMD-760MP|AMD-760|NFORCE|NFORCE2|ACER ALI M1511 ALADDIN II|' +
    'ACER ALI M1521 ALADDIN III|ACER ALI M1531 ALADDIN IV|ACER ALI M1541 ALADDIN V|' +
    'ACER ALI M1542 ALADDIN V+|ACER ALI 1561 ALADDIN 7|ACER ALI M1621 ALADDIN PRO II|' +
    'ACER ALI M1631 ALADDIN PRO III|ACER ALI M1632 ALADDIN I1 CYBERBLADE|ACER ALI M1647 ALIMAGIK1|' +
    'ACER ALI M1641 ALADDIN PRO IV|ACER ALI M1651 ALADDIN PRO 5|UTRON VXPRO II|SIS 496/497|SIS 85C501|' +
    'SIS 5511|SIS 5571|SIS 5581|SIS 5591|SIS 5596|SIS 5597|SIS 530|SIS 540|SIS 550/1/2|SIS 600|SIS 620|' +
    'SIS 630|SIS 635|SIS 640|SIS 645|SIS 645DX|SIS 648|SIS 649|SIS 650|SIS 651|SIS 655|SIS R658|SIS 660|' +
    'SIS 730S|SIS 735|SIS 740|SIS 745|SIS 746|SIS 750|SIS 755|OPTI 82C557M VIPER-N+|' +
    'OPTI 82C579 VIPER XPRESS+|OPTI FIRESTAR+|RELIANCE CNB20-LE|RELIANCE CNB20-HE|' +
    'COROLLARY/INTEL PROFUSION|ARTX S1-370 TL|AWARD SOFTWARE, INC.|AMERICAN MEGATRENDS, INC.|' +
    'PHOENIX TECHNOLOGIES, LTD.|SYSTEMSOFT CORPORATION|AST RESEARCH, INC.|TOSHIBA AMERICA, INC.|' +
    'TOSHIBA CORPORATION|NEC TECHNOLOGIES, INC.|ACER INCORPORATED|ACER AMERICA CORPORATION|' +
    'DELL COMPUTER CORPORATION|ELITEGROUP COMPUTER SYSTEMS|GATEWAY 2000|MICRON ELECTRONICS, INC.|' +
    'PACKARD BELL|IBM CORPORATION|IWILL CORPORATION|INTEL CORPORATION|SIEMENS NIXDORF|' +
    'COMPAQ COMPUTER CORPORATION|AWARD MODULAR BIOS V4.51PG|AWARD MODULAR BIOS V4.51G|' +
    'AWARD MODULAR BIOS V4.50G|AWARD MODULAR BIOS V4.50PG|AWARD MODULAR BIOS V4.50|' +
    'AWARD MODULAR BIOS V4.20|AWARD MODULAR BIOS V6.00PG|AWARD MODULAR BIOS V4.60PGMA|' +
    'AWARD MODULAR BIOS V|AMIBIOS|PHOENIXBIOS 4.0|PHOENIX|MR BIOS|MRICROID RESEARCH, INC.|' +
    'MICROID RESEARCH|QUADTEL|CHIPS AND TECHNOLOGIES|HEWLETT-PACKARD|OLIVETTI|TANDY|ZENITH|COPYRIGHT|' +
    'VERSION|RELEASE|CORPORATION|COMPUTER|MS-DOS 6.22|MS-DOS 6.21|MS-DOS 6.20|MS-DOS 6.00|MS-DOS 5.00|' +
    'MS-DOS 7.00|MS-DOS 7.10|MS-DOS 8.00|MS-DOS|PC-DOS|PC-DOS 7.00|PC-DOS 2000|DR-DOS|DR-DOS 6.00|' +
    'DR-DOS 7.03|PTS-DOS|FREEDOS|WINDOWS|WINDOWS 95|WINDOWS 95 OSR2|WINDOWS 98|WINDOWS 2000|WINDOWS XP|' +
    'WINDOWS ME|WINDOWS NT|ASUS|ASUSTEK|ASUSTEK COMPUTER INC.|GIGABYTE|GIGABYTE TECHNOLOGY|ABIT|AOPEN|' +
    'SOYO|SHUTTLE|TYAN|TEKRAM|SUPERMICRO|EPOX|CHAINTECH|BIOSTAR|ELITEGROUP|MICRO-STAR|MSI MS-|IWILL|ACER|' +
    'COMPAQ|GATEWAY|ASUS P/I-P55T2P4|ASUS P/I-P55TVP4|ASUS P/I-P55TP4XE|ASUS P/I-P54TP4XE|' +
    'ASUS P/I-P54SP4|ASUS P/I-486SP3G|ASUS P/I-486SP3|ASUS TXP4|ASUS P2B-LS|ASUS P2B|ASUS P2B-F|' +
    'ASUS P2L97|ASUS P3B-F|ASUS P3C|ASUS P5A|ASUS P5A-B|ASUS P3V4X|ASUS CUV4X|ASUS CUSL2|ASUS CUSL2-C|' +
    'ASUS CUBX|ASUS A7V|ASUS A7V133|ASUS A7A266|ASUS A7M266|ASUS A7N8X|ASUS P4B|GA-586|GA-5AX|GA-5AA|' +
    'GA-6BX|GA-6VX|GA-7|86B_HD|WDC WD|WDC AC|WDC AC2850F|WDC AC2540F|WDC AC2420F|WDC AC21600H|' +
    'WDC AC31600H|WDC AC32500H|WDC AC34000L|WDC AC36400L|WDC AC26400|WESTERN DIGITAL|CAVIAR|' +
    'QUANTUM FIREBALL|QUANTUM FIREBALLP|QUANTUM FIREBALLLCT|QUANTUM FIREBALL_TM|QUANTUM FIREBALL ST|' +
    'QUANTUM FIREBALL SE|QUANTUM FIREBALL EX|QUANTUM FIREBALL CR|QUANTUM FIREBALL EL|QUANTUM BIGFOOT|' +
    'QUANTUM TRAILBLAZER|QUANTUM MAVERICK|QUANTUM LIGHTNING|QUANTUM PRODRIVE|QUANTUM|PRODRIVE LPS|MAXTOR|' +
    'MAXTOR 6Y|MAXTOR 9|MAXTOR 7|CONNER PERIPHERALS|CONNER|SEAGATE|SEAGATE ST|ST31|ST32|ST33|ST34|ST38|' +
    'ST3120|ST3160|ST380|ST340|ST320|ST351|IBM-D|IBM-DTTA-|IBM-DJNA-|IBM-DPTA-|IBM-DTLA-|IBM-DJAA-|' +
    'IBM-DHEA-|IBM-DTCA-|IBM-DALA-|IC35L|HITACHI|HITACHI_DK|HITACHI HTS|HITACHI HDS|HGST|TOSHIBA|' +
    'TOSHIBA MK|FUJITSU|FUJITSU M|FUJITSU MPA|FUJITSU MPB|FUJITSU MPC|FUJITSU MPD|FUJITSU MPE|' +
    'FUJITSU MPF|FUJITSU MPG|FUJITSU MHT|SAMSUNG|SAMSUNG SV|SAMSUNG SP|SAMSUNG SSD|SAMSUNG HD|MICROPOLIS|' +
    'KALOK|JTS CORPORATION|CHAMPION MODEL|EXCELSTOR|INTEL SSD|CRUCIAL|CRUCIAL_CT|KINGSTON|' +
    'KINGSTON SSDNOW|KINGSTON SA400|OCZ-|CORSAIR|SANDISK|SANDISK SDCFB-|SANDISK SDCFH-|SANDISK SDCFX-|' +
    'SANDISK SDCFHS-|SANDISK SDCFXS-|SANDISK EXTREME|SANDISK ULTRA|SANDISK SSD|LEXAR|' +
    'LEXAR ATA FLASH CARD|TRANSCEND|TS128MCF|TS256MCF|TS512MCF|TS1GCF|TS2GCF|TS4GCF|TS8GCF|TS16GCF|' +
    'TS32GCF|TS64GSSD|COMPACTFLASH|COMPACT FLASH|CF CARD|CF CARD 1GB|CF CARD 2GB|CF CARD 4GB|CF CARD 8GB|' +
    'CF CARD 16GB|CF CARD 32GB|INDUSTRIAL|APACER|PQI IDE DISKONMODULE|DISKONMODULE|INNODISK|SMI MODEL|' +
    'MEMORY CARD ADAPTER|SD CARD|SD TO CF|SDXC|PLIOTEK|IDE-SD|PATA|128MB|256MB|512MB|1000MB|2000MB|120GB|' +
    '240GB|128GB|256GB|480GB|500GB').split('|') /* end */;

  function unpack(s) {
    if (s.length % 3 === 1 || !s.length) throw new Error('The code is incomplete');
    const out = [];
    for (let i = 0; i < s.length; i += 3) {
      const v = [...s.slice(i, i + 3)].reduceRight((a, c) => {
        const d = SET.indexOf(c);
        if (d < 0) throw new Error('The code has a character that does not belong: ' + c);
        return a * 41 + d;
      }, 0);
      const two = s.length - i >= 3;
      if (v > (two ? 0xFFFF : 0xFF)) throw new Error('The code is damaged');
      if (two) out.push(v >> 8);
      out.push(v & 255);
    }
    return out;
  }
  function crc32(b) {
    let c = ~0;
    for (const x of b) { c ^= x; for (let i = 0; i < 8; i++) c = c & 1 ? c >>> 1 ^ 0xEDB88320 : c >>> 1; }
    return ~c >>> 0;
  }
  class Bits {
    constructor(b) { this.b = b; this.p = 0; this.packed = false; }
    get(n) {
      let v = 0;
      while (n--) {
        if (this.p >= this.b.length * 8) throw new Error('The code ends too early');
        v = v * 2 + (this.b[this.p >> 3] >> (7 - (this.p & 7)) & 1); this.p++;
      }
      return v;
    }
    num() { const n = this.get(5); return n ? 2 ** (n - 1) + this.get(n - 1) : 0; }
    /* a number that is 0 when unknown, divided by d */
    opt(d = 1) { const v = this.num(); return v ? v / d : null; }
    text() { let s = '', c; while ((c = this.get(6))) s += c < 63 ? TEXT[c - 1] : token(this.get(10)); return s; }
    curve(n, d = 1) {
      const lo = this.num(), hi = this.num();
      return { min: lo / d, max: hi / d, points: this.points(n, lo, hi, d) };
    }
    points(n, lo, hi, d) {
      const a = lg(lo), r = lg(hi) - a, v = [], all = r && this.packed ? this.unpacked(n) : null;
      for (let i = 0; i < n; i++) {
        const q = all ? all[i] : r ? b8(this) : 0;
        v.push((q === 0 ? lo : q === 255 ? hi : unlg(a + q * r / 255)) / d);
      }
      return v;
    }
  }
  const b8 = b => b.get(8);
  /* Points as differences, from format 2 on: see nasm/points.h */
  Bits.prototype.unpacked = function (n) {
    const v = [];
    if (!n) return v;
    const k = this.get(3);
    if (k === 7) { while (v.length < n) v.push(b8(this)); return v; }
    let at = b8(this); v.push(at);
    while (v.length < n) {
      if (!this.get(1)) { for (let i = this.get(3) + 1; i; i--) v.push(at); continue; }
      let m = 0; while (this.get(1)) m++;
      m = m * 2 ** k + this.get(k) + 1;
      at += m & 1 ? -(m + 1) / 2 : m / 2;
      if (at < 0 || at > 255) throw new Error('The code is damaged: a graph leaves its scale');
      v.push(at);
    }
    if (v.length > n) throw new Error('The code is damaged: a graph has too many points');
    return v;
  };
  function token(i) { if (i >= TOKENS.length) throw new Error('This page is older than the program: it does not know name ' + i); return TOKENS[i]; }
  function lg(v) {
    if (!v) return 0;
    const e = Math.floor(Math.log2(v));
    return e * 1024 + Math.floor(v / 2 ** e * 1024) - 1024;
  }
  function unlg(x) { const e = Math.floor(x / 1024); return Math.round(2 ** e * (1 + (x - e * 1024) / 1024)); }
  const hex = (v, n) => v.toString(16).toUpperCase().padStart(n, '0');
  /* The fastest PIO mode a measured cycle reaches, within 5 %; 0 for slower ones, too */
  function pio(ns, table) { let m = 4; while (m > 0 && ns * 100 > table[m] * 105) m--; return m; }

  function decode(s) {
    s = String(s).trim();
    if (s.includes('%')) s = decodeURIComponent(s);
    s = s.toUpperCase();
    s = s.slice(Math.max(...['/', '#', '?', '=', '&'].map(c => s.lastIndexOf(c))) + 1);
    const all = unpack(s), body = all.slice(0, -4), end = all.slice(-4);
    if (body.length < 1 || crc32(body) !== end.reduce((a, x) => a * 256 + x, 0)) throw new Error('The code is damaged: its CRC is wrong');
    const b = new Bits(body), r = {};
    r.format = b.get(4);
    if (r.format !== 1 && r.format !== 2) throw new Error('This page does not know format ' + r.format);
    b.packed = r.format > 1;
    let v = b.num();                              // 480 is 4.80, 48001 its beta 1
    r.beta = v >= 10000 ? v % 100 : 0;
    if (r.beta) v = Math.floor(v / 100);
    r.version = (v / 100).toFixed(2) + (r.beta ? '\u03b2' + r.beta : '');
    r.windows = !!b.get(1); r.v86 = !!b.get(1);
    r.cpu = { name: b.text(), mhz: b.opt(), cpuid: null, features: null, cyrixDir: null };
    if (b.get(1)) { r.cpu.cpuid = hex(b.get(28), 4); r.cpu.features = hex(b.get(32), 8); }
    if (b.get(1)) r.cpu.cyrixDir = [hex(b.get(8), 2), hex(b.get(8), 2)];
    r.cpu.multiplier = b.opt(100); r.cpu.multiplierAssumed = !!b.get(1);
    r.cpu.l1Mode = [null, 'write-through', 'write-back', 'off'][b.get(2)];
    const bugs = b.get(2); r.cpu.bugs = ['FDIV', 'F00F'].filter((x, i) => bugs >> i & 1);
    r.memoryMB = b.opt();
    r.cacheKB = [b.opt(), b.opt(), b.opt()];
    r.cpu.benchmark = b.opt(100); r.memoryBandwidth = b.opt(100);
    r.bios = b.text(); r.biosDate = b.get(1) ? date(b.get(7), b.get(4), b.get(5)) : b.text(); r.board = b.text(); r.chipset = b.text(); r.os = b.text();
    const isa = b.num();
    r.isa = { mhz: isa ? Math.round(1e7 / isa) / 100 : null, ns: isa ? isa / 100 : null, readNs: b.opt() };
    /* The PCI and AGP clocks, null: no such bus, not measured, or an older code. estimated: worked out from the other one */
    r.pciBus = r.agpBus = null;
    if (b.packed) for (const k of ['pciBus', 'agpBus']) { const c = b.num(), estimated = !!b.get(1); if (c) r[k] = { mhz: Math.round(1e7 / c) / 100, estimated }; }
    r.mbCache = null;   /* the mainboard's cache; kb 0: tested, none found. L2 is only what the CPU has */
    if (b.get(1)) r.mbCache = { kb: b.num(), mode: [null, 'write-through', 'write-back', null][b.get(2)], l1Ns: b.opt(10), ns: b.opt(10), ramNs: b.opt(10) };
    /* Writes of 32 bits to video memory, KB/s; null: not tested, no such mode, or an older code */
    r.video = b.packed ? { mode13h: b.opt(), modeX: b.opt(), mode101h: b.opt() } : null;
    if (r.video && !Object.values(r.video).some(Boolean)) r.video = null;
    r.memory = b.get(1) ? memory(b) : null;
    r.disk = disk(b);
    let maker = 0x8086;
    r.pci = Array.from({ length: b.num() }, () => {
      if (b.get(1)) maker = b.get(16);
      const d = { vendor: hex(maker, 4), device: hex(b.get(16), 4), revision: hex(b.get(8), 2), subVendor: null, subDevice: null };
      if (b.get(1)) { d.subDevice = hex(b.get(16), 4); d.subVendor = hex(b.get(16), 4); }
      return d;
    });
    r.modules = Array.from({ length: b.get(4) }, () => {
      const m = { spd: {} };
      for (const i of [2, 3, 4, 5, 6, 9, 10, 13, 17, 18, 23, 25, 27, 28, 29, 30, 31, 126, 127]) m.spd[i] = b.get(8);
      m.makerBank = b.get(3) + 1; m.maker = hex(b.get(8), 2); m.part = b.text();
      return m;
    });
    /* Option ROMs; codes made before 2026-12-28's last build end here */
    r.optionRoms = body.length * 8 - b.p < 4 ? [] : Array.from({ length: b.get(4) }, () => ({
      segment: hex(0xC000 + b.get(7) * 128, 4), kb: b.get(8) / 2, ns: b.opt() }));
    /* As the program does: the first ROM, if below C800h, is the video BIOS */
    r.optionRoms.forEach((o, i) => { o.video = !i && parseInt(o.segment, 16) < 0xC800; });
    /* The VL-bus IDE controller, by its number in nasm/vlb.h. Older codes have only zeros left here */
    r.vlbIde = null;
    if (body.length * 8 - b.p >= 5) { const n = b.get(5); if (n) r.vlbIde = VLB[n - 1] || 'unknown (' + n + ')'; }
    /* The system BIOS, 64 KB at F000h. ns null: not measured, or an older code */
    r.systemBios = { segment: 'F000', kb: 64, ns: body.length * 8 - b.p >= 5 ? b.opt() : null };
    /* Newer codes: the memory curves' points between those above. In older ones only zeros can be left */
    if (!b.packed && body.length * 8 - b.p >= 1 && b.get(1)) {
      fine(b, r.memory, [5, 10, 17]);
      if (body.length * 8 - b.p >= 1 && b.get(1)) fine(b, r.memory, [2, 7, 14, 21]);
    }
    /* The controller the boot drive is on. storagePci: its place in r.pci, storage then null. Both null: none, not known, or an older code */
    r.storage = r.storagePci = null;
    const kind = body.length * 8 - b.p >= 2 ? b.get(2) : 0;
    if (kind === 1) { r.storagePci = b.num(); if (r.storagePci >= r.pci.length) throw new Error('The code is damaged: its drive controller is not in the PCI list'); }
    if (kind === 2) r.storage = r.vlbIde;
    if (kind === 3) r.storage = b.get(1) ? 'VLB IDE' : 'Legacy IDE';
    /* The emulator or virtual machine it ran in, null: no sign of one. certain false: only a guess from the timing.
     * From the program, or for codes it made before it looked for one, worked out here */
    const emu = body.length * 8 - b.p >= 5 ? b.get(5) : 0;
    r.emulator = emu && emu !== 31 ? { name: EMU[emu] || 'unknown (' + emu + ')', certain: true } : emulator(r) || (emu ? { name: null, certain: false } : null);
    /* What codes before 2026-12-30's last build do not have: null there, as when not known */
    r.videoMemory = r.videoPci = r.videoName = r.controllers = null;
    for (const o of r.optionRoms) o.name = '';
    r.cpu.tscMHz = null;                                            /* the screen's Speed via TSC; not in codes before 2026-12-31's last build */
    if (body.length * 8 - b.p >= 1 && b.get(1)) {
      more(b, r);
      if (body.length * 8 - b.p >= 1 && b.get(1)) r.cpu.tscMHz = b.num() / 100;
    }
    if (body.length * 8 - b.p > 7) throw new Error('The code is longer than its contents');
    return r;
  }
  /* The rest of what the screen has. videoPci: the video card's place in r.pci; if there is none, videoName is what
   * its BIOS says. controllers: all of them, each like storage and storagePci above, with their drives: bios the
   * number of a BIOS drive, or port 'P:M' and so on for one the BIOS does not have; text is what the screen's line has
   * after the label, empty for the tested drive: that is r.disk */
  function more(b, r) {
    const kb = b.opt(), kbs = b.opt(), pci = place => { if (place >= r.pci.length) throw new Error('The code is damaged: a device is not in the PCI list'); return place; };
    if (kb || kbs) r.videoMemory = { kb, kbs };
    const card = b.num();
    if (card) r.videoPci = pci(card - 1); else r.videoName = b.text() || null;
    for (const o of r.optionRoms) o.name = b.text();
    const tested = b.get(3);
    r.controllers = Array.from({ length: b.get(3) }, () => {
      const kind = b.get(2), c = { pci: null, name: null, drives: [] };
      if (kind === 1) c.pci = pci(b.num());
      if (kind === 2) c.name = r.vlbIde;
      if (kind === 3) c.name = b.get(1) ? 'VLB IDE' : 'Legacy IDE';
      while (b.get(1)) {
        const at = b.get(4), port = at > 7 ? 'PSTQ'[at - 8 >> 1] + ':' + 'MS'[at & 1] : null;
        c.drives.push({ bios: at > 7 ? null : at, port, kind: at > 7 ? ['ATAdevice', 'CD-ROM', 'ATAPI', 'unknown'][b.get(2)] : 'Hard drive',
          tested: !!r.disk && at === tested, text: b.text() });
      }
      return c;
    });
    const n = b.num(), graph = n ? b.curve(n, 100).points : null;    /* ms, from the start of the drive to its end */
    if (r.disk) r.disk.trackToTrackGraph = graph;
  }
  /* As nasm/emu.h does it, from what every code has. The reasons are there */
  function emulator(r) {
    const sure = i => ({ name: EMU[i], certain: true }), model = r.disk ? r.disk.model.toUpperCase() : '';
    const drive = [['86B_', 1], ['PCEMHD', 2], ['QEMU ', 5], ['VBOX ', 7], ['VMWARE ', 8], ['VIRTUAL HD', 11]].find(x => model.startsWith(x[0]));
    if (drive) return sure(drive[1]);
    let bochs = 0;
    for (const p of r.pci || []) {
      const maker = { '80EE': 7, '15AD': 8, '5853': 12, '1AB8': 13, '1AF4': 5, '1B36': 5 }[p.vendor];
      if (maker) return sure(maker);
      if (p.vendor === '1414' && p.device === '5353') return sure(10);
      if (p.subVendor === '1AF4' && p.subDevice === '1100') return sure(5);
      if (p.vendor === '1234' && p.device === '1111') bochs = 6;
    }
    if (bochs) return sure(bochs);
    const m = r.mbCache;
    if (r.cacheKB && r.cacheKB[0] && r.cpu.l1Mode !== 'off' && m && m.kb && m.l1Ns && m.ns <= m.l1Ns * 1.15 && m.ramNs < m.l1Ns * 3)
      return { name: null, certain: false };
    return null;
  }
  const date = (y, m, d) => [m, d, y].map(x => String(x).padStart(2, '0')).join('/');
  function memory(b) {
    const mmx = b.get(1), sizes = Array.from({ length: 11 }, (_, i) => 4 << i), cache = [];
    for (let i = 0; i < 10; i++) if (b.get(1)) cache.push(i);
    const more = b.packed ? b.get(2) : 0, steps = [[], [5, 10, 17], [2, 5, 7, 10, 14, 17, 21]][more];
    if (!steps) throw new Error('The code is damaged: its memory graph has no such size');
    const rows = [...cache.slice(0, 3), 10], r = { blockKB: sizes.flatMap((kb, i) => i < 10 ? [kb, ...steps.map(s => between(i, s))] : [kb]), cacheBlocksKB: cache.slice(0, 3).map(i => sizes[i]) };
    for (const name of ['move', 'read', 'write'].concat(mmx ? ['moveMMX', 'readMMX', 'writeMMX'] : [])) {
      const exact = rows.map(() => b.num() / 100);
      r[name] = { cache: exact.slice(0, -1), memory: exact[exact.length - 1], ...b.curve(r.blockKB.length, 100) };
    }
    return r;
  }
  /* The graph's sizes between 4 KB << i and the next: SPEEDSYS has 25 steps a doubling */
  const between = (i, s) => ((1024 + 41 * s << i) & ~31) / 256;
  /* In format 1: more points in between, on the scale the curve has already: first 41 instead of 11, then
   * 81. steps are those of the new points */
  function fine(b, m, steps) {
    if (!m) throw new Error('The code is damaged: it has points of a memory graph, but no graph');
    const old = m.blockKB, more = Array.from({ length: 10 }, (_, i) => steps.map(s => between(i, s))).flat();
    const all = [...old, ...more], order = all.map((_, i) => i).sort((x, y) => all[x] - all[y]), mix = a => order.map(i => a[i]);
    m.blockKB = mix(all);
    for (const k of ['move', 'read', 'write', 'moveMMX', 'readMMX', 'writeMMX']) if (m[k])
      m[k].points = mix([...m[k].points, ...b.points(more.length, Math.round(m[k].min * 100), Math.round(m[k].max * 100), 100)]);
  }
  function disk(b) {
    const mode = b.get(2);
    if (!mode) return null;
    const d = { test: mode === 1 ? 'fast' : 'full', verifyMeaningless: !!b.get(1), model: b.text(), sizeMB: b.num() };
    const x = Array.from({ length: 15 }, () => b.opt());
    d.maxSeekMs = ms(x[0]); d.averageSeekMs = ms(x[1]); d.randomSeekMs = ms(x[2]);
    d.trackToTrackMs = ms(x[3]); d.randomAccessMs = ms(x[4]);
    d.verify = lin(x, 5); d.read = lin(x, 8); d.write = lin(x, 11);
    d.bufferedRead = x[14]; d.index = b.opt(100);
    d.ata = null;
    if (b.get(1)) {
      d.firmware = b.text();
      const id = {};
      for (const w of [49, 51, 53, 63, 64, 68, 80, 88, 217]) id[w] = b.num();
      const reg = b.opt(), data = b.opt(), d32 = b.opt(), cmd = b.opt(1000);
      d.ata = { identify: id, registerNs: reg, data16Ns: data, data32Ns: d32, commandUs: cmd,
        registerPio: reg && pio(reg, [600, 383, 330, 180, 120]), dataPio: data && pio(data, [600, 383, 240, 180, 120]),
        data16KBs: data && Math.floor(1953125 / data), data32KBs: d32 && Math.floor(3906250 / d32) };
    }
    d.sequential = null; d.random4KPerSecond = null;
    if (b.get(1)) {
      d.sequential = Array.from({ length: 3 }, () => ({ sectors: b.num(), kbs: b.opt() }));
      d.random4KPerSecond = b.opt(10);
    }
    for (const k of ['read', 'verify', 'write']) { const n = b.num(); if (n) d[k].graph = b.curve(n).points; }
    return d;
  }
  const ms = v => v === null ? null : v / 100;
  const lin = (x, i) => ({ average: x[i], min: x[i + 1], max: x[i + 2] });

  const api = { decode, emulator };
  if (typeof module !== 'undefined' && module.exports) module.exports = api; else root.SpeedsysCode = api;
})(typeof self !== 'undefined' ? self : this);
