/* The name of an ISA or VL-bus video card's chip, as its BIOS has it. Only the BIOS is read,
 * no register of the chip: each maker's ID needs its own unlock code, and a wrong one can change
 * the clock or the picture of another maker's chip. The first of these keys that is found
 * names it. TOK: what follows the key, with a digit in it, is added. OPT: the same, but it needn't be there. Nothing is guessed: a Trident BIOS says TVGA on a TGUI9440, too, so it is just Trident. */
#define VID_LEN 32
#define TOK 1
#define OPT 3
static const struct { const char *key, *name; u8 how; } vid_key[] = {       /* keys in small letters */
    {"s3 incorporated. ", "S3 ", TOK}, {"s3 86c", "S3 86C", TOK}, {"s3 vision", "S3 Vision", TOK}, {"s3 trio", "S3 Trio", TOK},
    {"(trio", "S3 Trio", TOK}, {"#9-", "Number Nine #9-", TOK},
    {"cl-gd", "Cirrus Logic GD", TOK}, {"cirrus logic gd-", "Cirrus Logic GD", TOK}, {"cirrus 6", "Cirrus Logic 6", TOK},
    {"speedstar pro", "Diamond SpeedStar Pro", 0}, {"speedstar 64", "Diamond SpeedStar 64", 0}, {"acumos avga", "Acumos AVGA", TOK},
    {"et4000/w32", "Tseng ET4000/W32", OPT}, {"et4000", "Tseng ET4000", 0}, {"vga-4000", "Tseng ET4000", 0}, {"et3000", "Tseng ET3000", 0},
    {"stealth 32", "Diamond Stealth 32", 0}, {"hercules dynamite", "Hercules Dynamite", 0}, {"tseng", "Tseng Labs", 0},
    {"diamond stealth 64", "Diamond Stealth 64", 0}, {"stealth vram", "Diamond Stealth VRAM", 0}, {"fahrenheit 1280", "Orchid Fahrenheit 1280", 0},
    {"elsa winner ", "ELSA Winner ", TOK},
    {"oti#0077", "Oak OTI-077", 0}, {"oti#0067", "Oak OTI-067", 0}, {"oti#0087", "Oak OTI-087", 0}, {"oak technology", "Oak", 0}, {"trident", "Trident", 0}, {"realtek", "Realtek", 0},
    {"video seven", "Video Seven", 0}, {"headland", "Headland", 0}, {"chips 6", "Chips & Technologies 6", TOK},
    {"chips and tech", "Chips & Technologies", 0}, {"avance logic", "Avance Logic", 0}, {"weitek", "Weitek", 0},
    {"western digital", "Western Digital", 0}, {"paradise", "Paradise", 0}};
#define VID_KEYS (sizeof vid_key / sizeof *vid_key)

static int vid_low(int c) { return c >= 'A' && c <= 'Z' ? c + 32 : c; }
static int vid_tok(int c) { c = vid_low(c); return c >= 'a' && c <= 'z' || c >= '0' && c <= '9' || c == '/' || c == '+'; }
/* "All" of "S3 Incorporated. All rights reserved" is no chip */
static int vid_num(const char __far *p) { for (; vid_tok((u8)*p); p++) if (*p >= '0' && *p <= '9') return 1; return 0; }
static void vid_name(char *to, const char __far *rom, u16 len)
{
    static u8 first[256];
    const char *s; const char __far *p, __far *at = 0; u16 n; int k, c, best = VID_KEYS;
    to[0] = 0;
    for (n = 0, s = "761295520"; *s && rom[0x31 + n] == *s; s++, n++) ;
    if (!*s) {                                      /* ATI's BIOSes have this number, and the chip at 43h */
        c = rom[0x43];
        strcpy(to, c == '1' || c == '2' ? "ATI 18800" : c >= '3' && c <= '6' ? "ATI 28800" : c >= 'a' && c <= 'c' ? "ATI Mach32" : c == ' ' ? "ATI Mach64" : "ATI");
        return;
    }
    for (k = 0; k < VID_KEYS; k++) first[(u8)vid_key[k].key[0]] = 1;
    for (n = 3; n < len - 32 && best; n++) {
        if (!first[vid_low((u8)rom[n])]) continue;
        for (k = 0; k < best; k++) {
            for (s = vid_key[k].key, p = rom + n; *s && *s == vid_low((u8)*p); s++, p++) ;
            if (!*s && (vid_key[k].how != TOK || vid_num(p))) { best = k; at = p; break; }
        }
    }
    if (!at) return;
    strcpy(to, vid_key[best].name);
    if (vid_key[best].how) for (k = strlen(to); k < VID_LEN - 1 && vid_tok((u8)*at); ) to[k++] = *at++, to[k] = 0;
}
