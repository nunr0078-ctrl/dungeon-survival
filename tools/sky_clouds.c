// 뒤집힌 정원의 하늘(G4 새 판, 12-25 밤): 발밑에 뭉게구름 바다. 구름 덩이를 부피로 만들어 빛을 따라가며 그림(그냥 무늬를 입히면 밋밋한 흰 벽으로 보였음)
//   gcc -O3 -march=native -ffast-math -fopenmp sky_clouds.c -o sky_clouds -lm ; ./sky_clouds <폴더> [한 변]   → sky_G4_<면>.rgb
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
#define V 128
static float vol[V][V][V];
static unsigned h3(int x, int y, int z, int s) { unsigned h = x * 374761393u + y * 668265263u + z * 2147483647u + s * 1274126177u; h = (h ^ (h >> 13)) * 1274126177u; return h ^ (h >> 16); }
static float r01(unsigned h) { return (h & 0xffffff) / 16777216.f; }
static float worley(float x, float y, float z, int c, int s) { // 0~1 칸, c 칸마다 되풀이
    x *= c; y *= c; z *= c; int X = floorf(x), Y = floorf(y), Z = floorf(z); float b = 9;
    for (int a = -1; a < 2; a++) for (int d = -1; d < 2; d++) for (int e = -1; e < 2; e++) {
        int i = ((X + a) % c + c) % c, j = ((Y + d) % c + c) % c, k = ((Z + e) % c + c) % c; float px = X + a + r01(h3(i, j, k, s)) - x, py = Y + d + r01(h3(i, j, k, s + 7)) - y, pz = Z + e + r01(h3(i, j, k, s + 13)) - z, q = px * px + py * py + pz * pz; if (q < b) b = q; }
    b = sqrtf(b); return b > 1 ? 0 : 1 - b;
}
static inline float samp(float x, float y, float z) {
    x *= V; y *= V; z *= V; int X = floorf(x), Y = floorf(y), Z = floorf(z); float fx = x - X, fy = y - Y, fz = z - Z; int X1 = (X + 1) & (V - 1), Y1 = (Y + 1) & (V - 1), Z1 = (Z + 1) & (V - 1); X &= V - 1; Y &= V - 1; Z &= V - 1;
#define L(a, b, t) ((a) + ((b) - (a)) * (t))
    return L(L(L(vol[X][Y][Z], vol[X1][Y][Z], fx), L(vol[X][Y1][Z], vol[X1][Y1][Z], fx), fy), L(L(vol[X][Y][Z1], vol[X1][Y][Z1], fx), L(vol[X][Y1][Z1], vol[X1][Y1][Z1], fx), fy), fz);
}
static inline float sm(float a, float b, float x) { float t = (x - a) / (b - a); t = t < 0 ? 0 : t > 1 ? 1 : t; return t * t * (3 - 2 * t); }
#define BOT -74.f
#define TOP -26.f // 가까운 구름의 꼭대기. 멀리(230 너머)에는 눈높이보다 높이 솟은 탑구름이 드문드문
#define HIGH 34.f
static inline float dens(float x, float y, float z, int fine) {
    if (y < BOT || y > HIGH) return 0;
    float far = sm(230, 420, sqrtf(x * x + z * z)); if (y > -10 && far <= 0) return 0;
    float n = samp(x / 420.f + .13f, .37f, z / 420.f + .61f) * .58f + samp(x / 190.f, .71f, z / 190.f) * .42f; // 큰 덩이가 솟은 데와 꺼진 데
    float H = 10 + 38 * sm(.34f, .60f, n); if (far > 0) H += 46 * far * sm(.49f, .63f, samp(x / 1500.f + .4f, .55f, z / 1500.f + .1f)) * sm(.36f, .58f, n); float h = (y - BOT) / H; if (h > 1.3f) return 0;
    float s = samp(x / 104.f, y / 104.f, z / 104.f); if (fine) s = s * .60f + samp(x / 43.f + .3f, y / 43.f, z / 43.f) * .26f + samp(x / 17.f, y / 17.f + .2f, z / 17.f) * .14f;
    return s - (.20f + .56f * h * h);
}
static const float S[3] = {-.60f, .42f, -.68f};
static void sky(const float d[3], float c[3]) {
    float el = asinf(d[1]) * 57.2958f, sd = (d[0] * S[0] + d[1] * .10f + d[2] * S[2]) / .92f; sd = sd < 0 ? 0 : sd;
    float a[3] = {255, 246, 228}, b[3] = {214, 228, 246}, t[3] = {146, 184, 230}, w[3] = {255, 236, 190}, u = sm(1, 24, el), v = sm(22, 80, el), g = powf(sd, 5) * sm(38, 4, el) * .85f;
    for (int i = 0; i < 3; i++) { float q = L(a[i], b[i], u); q = L(q, t[i], v); c[i] = L(q, w[i], g); }
}
int main(int n_, char **v_) {
    int N = n_ > 2 ? atoi(v_[2]) : 1024; const char *F[6] = {"Ft", "Bk", "Lf", "Rt", "Up", "Dn"};
#pragma omp parallel for
    for (int i = 0; i < V; i++) for (int j = 0; j < V; j++) for (int k = 0; k < V; k++) { float x = i / (float)V, y = j / (float)V, z = k / (float)V; float a = worley(x, y, z, 4, 1) * .60f + worley(x, y, z, 8, 2) * .27f + worley(x, y, z, 16, 3) * .13f; vol[i][j][k] = a * 1.35f; }
    unsigned char *im = malloc(N * N * 3);
    for (int f = 0; f < 6; f++) {
#pragma omp parallel for schedule(dynamic, 8)
        for (int r = 0; r < N; r++) for (int q = 0; q < N; q++) {
            float acc[3] = {0, 0, 0};
            for (int ss = 0; ss < 2; ss++) {
                float u = (q + .25f + .5f * ss) / N * 2 - 1, w = (r + .25f + .5f * ss) / N * 2 - 1, d[3];
                switch (f) { case 0: d[0] = u; d[1] = -w; d[2] = -1; break; case 1: d[0] = -u; d[1] = -w; d[2] = 1; break; case 2: d[0] = 1; d[1] = -w; d[2] = u; break; case 3: d[0] = -1; d[1] = -w; d[2] = -u; break; case 4: d[0] = -w; d[1] = 1; d[2] = -u; break; default: d[0] = w; d[1] = -1; d[2] = -u; }
                float l = 1 / sqrtf(d[0] * d[0] + d[1] * d[1] + d[2] * d[2]); d[0] *= l; d[1] *= l; d[2] *= l;
                float bg[3]; sky(d, bg);
                float T = 1, col[3] = {0, 0, 0};
                if (d[1] < .07f) {
                    float hz[3]; float e[3] = {d[0], .02f, d[2]}; sky(e, hz);
                    float t0 = d[1] < -.001f ? -10.f / d[1] : 1e9f, t1 = d[1] < -.001f ? BOT / d[1] : 1e9f; if (t0 > 235) t0 = 235; if (t1 > 2600) t1 = 2600; if (d[1] > .001f && HIGH / d[1] < t1) t1 = HIGH / d[1];
                    float t = t0 + r01(h3(q, r, f, ss)) * .8f;
                    for (int st = 0; st < 420 && t < t1 && T > .02f; st++) {
                        float dt = .7f + t * .0060f, x = d[0] * t + 40, y = d[1] * t, z = d[2] * t + 90, D = dens(x, y, z, 1);
                        if (D > 0) {
                            float od = 0, ao = 0; for (int k = 1; k <= 5; k++) { float g = k * k * .8f + .9f, Q = dens(x + S[0] * g, y + S[1] * g, z + S[2] * g, k < 4); if (Q > 0) od += Q * (k + .8f); if (k < 4) { Q = dens(x, y + g * 1.3f, z, 0); if (Q > 0) ao += Q * (k + .5f); } }
                            float li = expf(-od * 2.6f) * .66f + expf(-ao * 2.0f) * .34f, hh = (y - BOT) / (TOP - BOT); hh = hh > 1 ? 1 : hh; li = sm(.08f, 1.04f, li * .86f + hh * .20f);
                            float a = 1 - expf(-D * 5.2f * dt), fog = 1 - expf(-t / 900), sun = powf(fmaxf(0, d[0] * S[0] + d[2] * S[2]), 3);
                            float hi[3] = {254, 251 - 4 * sun, 246 - 18 * sun}, mi[3] = {212 + 20 * sun, 224 + 6 * sun, 242 - 8 * sun}, lo[3] = {146 + 40 * sun, 178 + 16 * sun, 220 - 12 * sun};
                            for (int i = 0; i < 3; i++) { float c = li < .5f ? L(lo[i], mi[i], li * 2) : L(mi[i], hi[i], li * 2 - 1); c = L(c, hz[i], fog); col[i] += T * a * c; }
                            T *= 1 - a;
                        }
                        t += D > -.06f ? dt : dt * 2.2f;
                    }
                    if (d[1] < 0) { float deep[3] = {178, 204, 236}, k = sm(-.02f, -.30f, d[1]); for (int i = 0; i < 3; i++) bg[i] = L(hz[i], deep[i], k); }
                }
                for (int i = 0; i < 3; i++) acc[i] += (col[i] + T * bg[i]) * .5f;
            }
            for (int i = 0; i < 3; i++) { float c = acc[i] + (r01(h3(q, r, f * 3 + i, 99)) - .5f) * 1.2f; im[(r * N + q) * 3 + i] = c < 0 ? 0 : c > 255 ? 255 : (unsigned char)(c + .5f); }
        }
        char p[400]; snprintf(p, 400, "%s/sky_G4_%s.rgb", v_[1], F[f]); FILE *o = fopen(p, "wb"); fwrite(im, 1, N * N * 3, o); fclose(o); fprintf(stderr, "%s ", F[f]);
    }
    return 0;
}
