/* The names vid.h finds in video BIOSes: vidtest file... GPL, like SPEEDSYS. */
#include <stdio.h>
#include <string.h>
typedef unsigned char u8; typedef unsigned short u16; typedef unsigned long u32;
#undef __far
#define __far
#include "../vid.h"
static u8 mem[0x20000];
int main(int argc, char **argv)
{
    int i; FILE *f; char *n, to[VID_LEN + 8];
    for (i = 1; i < argc; i++) {
        memset(mem, 0xFF, sizeof mem); memset(to, 0x7E, sizeof to);
        if (!(f = fopen(argv[i], "rb"))) return 1;
        fread(mem, 1, 0x10000, f); fclose(f);
        if (mem[0] != 0x55 || mem[1] != 0xAA) continue;
        vid_name(to, (char *)mem, mem[2] >= 127 ? 0xFE00 : mem[2] * 512U);
        if (strlen(to) >= VID_LEN || to[VID_LEN] != 0x7E) return 1;
        n = strrchr(argv[i], '/');
        printf("%-30s %-52.52s\n", to[0] ? to : "-", argv[i]);
    }
    return 0;
}
