/* The points of a graph for the QR code, 0 to 255 each, in few bits. Neighbours are
 * close, and a flat stretch repeats one value, so the differences are sent:
 *   3 bits  k; 7: the points follow as they are, 8 bits each
 *   8 bits  the first point
 *   then    0 and 3 bits: 1 to 8 points like the one before
 *           1 and a number m, for a difference that isn't 0: m >> k ones, a 0, the low
 *           k bits of m. m is 0, 1, 2, 3 ... for -1, 1, -2, 2 ...
 * The k is the one that takes the fewest bits. tests/pointtest.c checks it. */
static u8 pt_v[200];
static u16 pt_dif(int i)                            /* m + 1, or 0 */
{
    int d = pt_v[i] - pt_v[i - 1];
    return (u16)(d < 0 ? -d * 2 - 1 : d * 2);
}
static int pt_run(int i, int n) { int j = i; while (j < n && j - i < 8 && pt_v[j] == pt_v[i - 1]) j++; return j - i; }
static void b_points(int n)
{
    u16 best = n * 8, s, m; int i, k, bk = 7, q;
    if (!n) return;
    for (k = 0; k < 7; k++) {
        for (s = 8, i = 1; i < n && s < best; ) {
            if ((m = pt_dif(i)) == 0) { s += 4; i += pt_run(i, n); }
            else { s += 2 + k + (m - 1 >> k); i++; }
        }
        if (s < best) { best = s; bk = k; }
    }
    b_put(bk, 3);
    if (bk == 7) { for (i = 0; i < n; i++) b_put(pt_v[i], 8); return; }
    b_put(pt_v[0], 8);
    for (i = 1; i < n; ) {
        if ((m = pt_dif(i)) == 0) { q = pt_run(i, n); b_put(0, 1); b_put(q - 1, 3); i += q; continue; }
        b_put(1, 1); m--;
        for (q = m >> bk; q; q--) b_put(1, 1);
        b_put(0, 1); b_put(m, bk);
        i++;
    }
}
