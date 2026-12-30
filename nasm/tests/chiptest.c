/* A .COM of under 7.5 KB for boards without DOS (Flex BIOS's test/comboot.asm
 * boots it): prints what ../chip.h makes of the board. Only INT 21h AH = 2.
 * Build: tests/chiptest.sh out.com */
#include <i86.h>
#include <conio.h>
#include <string.h>
typedef unsigned char u8; typedef unsigned short u16; typedef unsigned long u32;
#pragma intrinsic(inp, outp, _disable, _enable, memset, strcmp)
#include "../chip.h"
void out(int c); void quit(void);
#pragma aux out = "mov ah,2" "int 21h" __parm [__dx] __modify [__ax]
#pragma aux quit = "mov ax,4C00h" "int 21h"
static void s(const char __far *p) { while (*p) out(*p++); }
static void h(u8 v) { static const char x[] = "0123456789ABCDEF"; out(x[v >> 4]); out(x[v & 15]); }
static char name[64];
void go(void)
{
    int i, p;
    chip_find(0, name);
    s("CHIP: "); s(name); s("\r\n");
    for (p = 0; p < 6; p++) if ((p < 3) && ch_scan(p)) { h(p); out(':'); for (i = 0; i < 256; i++) if (ch_has[i]) { out(' '); h(i); } s("\r\n"); }
    s("BIOS:"); for (i = 0; i < CH_KEYS; i++) if (ch_said[i]) { out(' '); s(ch_key(i)); }
    quit();
}
