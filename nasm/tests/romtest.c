/* The names rom.h finds in option ROMs: romtest file... GPL, like SPEEDSYS. */
#include <stdio.h>
#include <string.h>
typedef unsigned char u8; typedef unsigned short u16; typedef unsigned long u32;
#define ROMTEST
#undef __far
#define __far
static u8 mem[0x40000];
#define MK_FP(s, o) ((void *)(mem + ((s) - 0xC000) * 16UL + (o)))
#include "../rom.h"
int main(int argc, char **argv)
{
    int i; FILE *f; char *n;
    for (i = 1; i < argc; i++) {
        memset(mem, 0xFF, sizeof mem);
        if (!(f = fopen(argv[i], "rb"))) return 1;
        fread(mem, 1, 0x10000, f); fclose(f);
        if (mem[0] != 0x55 || mem[1] != 0xAA) continue;
        o_rom[0].at = 0; o_rom[0].len = mem[2]; rom_name(0);
        n = strrchr(argv[i], '/');
        printf("%-34s %3d %s\n", n ? n + 1 : argv[i], mem[2], rom_nm[0]);
        if (strlen(rom_nm[0]) >= ROM_NAME) return 1;
    }
    return 0;
}
