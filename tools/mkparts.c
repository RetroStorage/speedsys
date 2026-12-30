/* Makes the four files SPEEDSYS needs before it can be built, without Perl:
 *   mkparts      (in the nasm directory; the makefile runs it)
 * win32mod.bin  from ../src/SSTWIN32.EXE
 * tokens.bin    from tokens.txt, the same table tokens.pl makes
 * qrurl.h       from the environment variable QRURL, normally https://dbcc.net/#
 * builddt.inc   today's date
 * GNU GPL, like SPEEDSYS. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#define MAXT 1024
#define WMAX 7680
static char set[] = " 0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ.-/(),+:&'#*_@=%[]<>!?\"$;";
static char *tok[MAXT];
static unsigned char wbuf[WMAX + 1];
static unsigned idx[64];

static void die(char *what, char *why) { printf("mkparts: %s: %s\n", what, why); exit(1); }
static FILE *fo(char *n, char *m) { FILE *f = fopen(n, m); if (!f) die(n, "cannot open"); return f; }
static void fc(FILE *f, char *n) { int e = ferror(f); if (fclose(f) || e) die(n, "read or write error"); }
static void word(unsigned v, FILE *f) { putc(v & 255, f); putc(v >> 8 & 255, f); }

/* size word, 6 fill bytes, the EXE XORed with 5Ah (not 0 and 5Ah), filled up */
static void win32mod(void)
{
    char *in = "../src/SSTWIN32.EXE", *out = "win32mod.bin";
    unsigned n, i; FILE *f = fo(in, "rb");
    n = fread(wbuf, 1, WMAX + 1, f); fc(f, in);
    if (!n || n > WMAX) die(in, "wrong size");
    f = fo(out, "wb"); word(n, f);
    for (i = 0; i < 6; i++) putc('-', f);
    for (i = 0; i < n; i++) putc(wbuf[i] && wbuf[i] != 0x5a ? wbuf[i] ^ 0x5a : wbuf[i], f);
    for (; i < WMAX; i++) putc('-', f);
    fc(f, out);
}

static void tokens(void)
{
    char *in = "tokens.txt", *out = "tokens.bin", s[128], *p;
    unsigned n = 0, i, k, l, pos = 1; FILE *f = fo(in, "rb");
    while (fgets(s, sizeof s, f)) {
        l = strlen(s);
        while (l && (s[l-1] == '\n' || s[l-1] == '\r')) s[--l] = 0;
        if (l < 3 || l > 60 || s[0] == ' ' || s[l-1] == ' ' || strstr(s, "  ")) die(in, s);
        for (p = s; *p; p++) if (!strchr(set, *p)) die(in, s);
        for (i = 0; i < n; i++) if (!strcmp(tok[i], s)) die("name is there twice", s);
        if (n == MAXT) die(in, "over 1024 names");
        if (!(p = malloc(l + 1))) die(in, "out of memory");
        tok[n++] = strcpy(p, s);
    }
    fc(f, in);
    /* a word for each first character: where its names begin (128: none) */
    for (k = 0; k < 64; k++) {
        idx[k] = 128;
        for (l = i = 0; k < 63 && i < n; i++) if (tok[i][0] == set[k]) l += 3 + strlen(tok[i]);
        if (l) idx[k] += pos, pos += l + 1;
    }
    f = fo(out, "wb");
    for (k = 0; k < 64; k++) word(idx[k], f);
    putc(0, f);
    /* the longest first: length, number, characters; length 0 ends a group */
    for (k = 0; k < 63; k++) if (idx[k] != 128) {
        for (l = 60; l > 2; l--) for (i = 0; i < n; i++)
            if (tok[i][0] == set[k] && strlen(tok[i]) == l) { putc(l, f); word(i, f); fputs(tok[i], f); }
        putc(0, f);
    }
    fc(f, out);
}

static void qrurl(void)
{
    char *u = getenv("QRURL"), *p, *out = "qrurl.h"; FILE *f;
    if (!u) u = "https://dbcc.net/#";
    for (p = u; *p; p++)
        if (!strchr("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789$*+./:?&=#_~-", *p))
            die("QRURL", "letters, digits and $*+-./:?&=#_~ only");
    f = fo(out, "w"); fprintf(f, "#define QRURL \"%s\"\n", u); fc(f, out);
}

int main(void)
{
    char *out = "builddt.inc", d[32]; time_t t = time(NULL); FILE *f;
    win32mod(); tokens(); qrurl();
    strftime(d, sizeof d, "%b-%d-%Y", localtime(&t));
    f = fo(out, "w"); fprintf(f, "%%define BUILDDATE '%s'\n", d); fc(f, out);
    return 0;
}
