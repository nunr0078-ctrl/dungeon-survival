// 영혼 연기 그림(12-25, 영혼수·정령): 가는 연기 줄기가 피어올라 말리고 풀리는 모습을 실제로 흐름을 풀어서 그림
//   gcc -O3 -march=native -ffast-math -o /tmp/soul tools/soul_smoke.c -lm && /tmp/soul <종류 0~3> <씨앗> <칸 수(한 변)> <칸 크기 px> <출력.raw>
//   종류 0 = 가는 줄기(위로 피어오름) · 1 = 훅 하고 터져 퍼지는 덩이(발자국·때림) · 2 = 가로로 쓸려 가는 갈래(달릴 때) · 3 = 소용돌이로 말리는 것(나타나고 사라질 때) · 4 = 길게 흘러가는 띠 한 장(달릴 때 꼬리, 왼쪽이 새것)
//   출력: 장면마다 (칸 크기 × 2)² 부동소수. tools/soul_smoke.py 가 부르고 4×4 한 장으로 접음(투명도만, 색은 게임에서)
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#ifndef NX
#define NX 192            // 흐름 격자(가로 · 세로). 4번 연기 띠는 -DNX=640 -DNY=160
#define NY 192
#endif
#define N NY
#define I(x, y) ((y) * NX + (x))
static float u[NX * NY], v[NX * NY], u0[NX * NY], v0[NX * NY], p[NX * NY], dv[NX * NY], w[NX * NY], rho[NX * NY];
static unsigned rs = 1;
static inline float rnd(void) { rs ^= rs << 13; rs ^= rs >> 17; rs ^= rs << 5; return (rs & 0xffffff) / 16777216.f; }
static inline float gs(void) { return sqrtf(-2 * logf(rnd() + 1e-7f)) * cosf(6.2831853f * rnd()); }
static inline float smp(const float *f, float x, float y) {
	if (x < 0) x = 0; if (x > NX - 1.001f) x = NX - 1.001f; if (y < 0) y = 0; if (y > NY - 1.001f) y = NY - 1.001f;
	int i = (int)x, j = (int)y; float a = x - i, b = y - j;
	return (f[I(i, j)] * (1 - a) + f[I(i + 1, j)] * a) * (1 - b) + (f[I(i, j + 1)] * (1 - a) + f[I(i + 1, j + 1)] * a) * b;
}
static void step(float dt, float vort, float buoy) {
	for (int k = 0; k < NX * NY; k++) v[k] += buoy * rho[k] * dt;
	// 소용돌이 살리기
	for (int y = 1; y < NY - 1; y++) for (int x = 1; x < NX - 1; x++) w[I(x, y)] = .5f * (v[I(x + 1, y)] - v[I(x - 1, y)] - u[I(x, y + 1)] + u[I(x, y - 1)]);
	for (int y = 2; y < NY - 2; y++) for (int x = 2; x < NX - 2; x++) {
		float gx = .5f * (fabsf(w[I(x + 1, y)]) - fabsf(w[I(x - 1, y)])), gy = .5f * (fabsf(w[I(x, y + 1)]) - fabsf(w[I(x, y - 1)])), L = sqrtf(gx * gx + gy * gy) + 1e-5f;
		u[I(x, y)] += dt * vort * gy / L * w[I(x, y)]; v[I(x, y)] -= dt * vort * gx / L * w[I(x, y)];
	}
	memcpy(u0, u, sizeof u); memcpy(v0, v, sizeof v);
	for (int y = 0; y < NY; y++) for (int x = 0; x < NX; x++) {
		float mx = x - .5f * dt * u0[I(x, y)], my = y - .5f * dt * v0[I(x, y)], a = smp(u0, mx, my), b = smp(v0, mx, my);
		u[I(x, y)] = smp(u0, x - dt * a, y - dt * b); v[I(x, y)] = smp(v0, x - dt * a, y - dt * b);
	}
	for (int y = 1; y < NY - 1; y++) for (int x = 1; x < NX - 1; x++) dv[I(x, y)] = .5f * (u[I(x + 1, y)] - u[I(x - 1, y)] + v[I(x, y + 1)] - v[I(x, y - 1)]);
	for (int it = 0; it < 60; it++) for (int c = 0; c < 2; c++) for (int y = 1; y < NY - 1; y++) for (int x = 1 + ((y + c) & 1); x < NX - 1; x += 2)
		p[I(x, y)] += 1.85f * (.25f * (p[I(x + 1, y)] + p[I(x - 1, y)] + p[I(x, y + 1)] + p[I(x, y - 1)] - dv[I(x, y)]) - p[I(x, y)]);
	for (int y = 1; y < NY - 1; y++) for (int x = 1; x < NX - 1; x++) { u[I(x, y)] -= .5f * (p[I(x + 1, y)] - p[I(x - 1, y)]); v[I(x, y)] -= .5f * (p[I(x, y + 1)] - p[I(x, y - 1)]); }
}
typedef struct { float x, y, a, born; } P;
int main(int c, char **q) {
	int kind = atoi(q[1]); rs = atoi(q[2]) * 7919 + 13; int G = atoi(q[3]), S = atoi(q[4]), F = G * G; for (int i = 0; i < 20; i++) rnd();
	int M = 1400000, live = 0; P *a = malloc(sizeof(P) * M); float *img = malloc(sizeof(float) * S * S * 4 * NX / NY); FILE *o = fopen(q[5], "wb");
	float ph[6]; for (int i = 0; i < 6; i++) ph[i] = rnd() * 6.283f;
	// 처음 흐름: 큰 물결 몇 개(연기가 곧게만 오르지 않게)
	for (int k = 0; k < 14; k++) { float cx = NX * (.15f + .7f * rnd()), cy = N * (.1f + .8f * rnd()), r = N * (.05f + .10f * rnd()), s = (rnd() < .5f ? -1 : 1) * (kind == 0 ? 3.2f : kind == 1 ? 2.2f : kind == 2 ? 4.5f : kind == 3 ? 2.5f : 1.2f) * (.4f + rnd()); for (int y = 0; y < NY; y++) for (int x = 0; x < NX; x++) { float dx = x - cx, dy = y - cy, g = exp(-(dx * dx + dy * dy) / (2 * r * r)); u[I(x, y)] += -dy / r * s * g; v[I(x, y)] += dx / r * s * g; } }
	int sub = 6; float T = 0, dt = 1.f / sub;
	for (int f = 0; f < F; f++) {
		float t = (float)f / (F - 1);
		for (int s = 0; s < sub; s++, T += dt / F) {
			memset(rho, 0, sizeof rho); for (int i = 0; i < live; i += 3) { int x = (int)a[i].x, y = (int)a[i].y; if (x > 0 && y > 0 && x < NX && y < NY) rho[I(x, y)] += .02f; }
			// 뿜는 곳
			float em = kind == 1 ? .10f : kind == 3 ? .30f : kind == 4 ? 1.01f : .42f; int e = T < em, add = e ? M / (F * sub * em) : 0;
			float sx = N * (.5f + .055f * sinf(10 * T + ph[0]) + .025f * sinf(24 * T + ph[1])), sy = N * .10f;
			for (int i = 0; i < add && live < M; i++) {
				P o; o.born = T; o.a = .6f + .8f * rnd(); float T1 = T; T = T1 + rnd() * dt / F; sx = N * (.5f + .055f * sinf(10 * T + ph[0]) + .025f * sinf(24 * T + ph[1]));
				if (kind == 0) { float th = (.012f + .008f * sinf(31 * T + ph[2])) * N; o.x = sx + gs() * th; o.y = sy + gs() * N * .012f; }
				else if (kind == 1) { float an = 6.2831853f * rnd(), r = N * (.012f + .078f * sqrtf(rnd())); r *= 1 + .16f * sinf(3 * an + ph[3]) + .12f * sinf(7 * an + ph[4]); o.x = N * .5f + cosf(an) * r; o.y = N * .5f + sinf(an) * r; }
				else if (kind == 2) { float h = (rnd() - .5f), k = h * 40; o.x = N * (.13f + .05f * sinf(k * .7f + ph[0]) + .03f * rnd()); o.y = N * (.5f + h * .26f + .02f * sinf(9 * T + ph[1])); o.a *= .25f + .75f * powf(.5f + .5f * sinf(k + ph[2] + 1.3f * sinf(k * .37f + ph[3])), 3); }
				else if (kind == 4) { o.x = NX * .015f + rnd() * 4; o.y = N * (.5f + .05f * sinf(34 * T + ph[0]) + .03f * sinf(71 * T + ph[1])) + gs() * N * .018f; }
				else { float an = 9 * T * 3 + (rnd() < .5f ? 0 : 3.14159f) + ph[5]; float r = N * (.30f - .55f * T); o.x = N * .5f + cosf(an) * r + gs() * N * .010f; o.y = N * .5f + sinf(an) * r + gs() * N * .010f; }
				T = T1; a[live++] = o;
			}
			if (e) for (int y = 0; y < NY; y++) for (int x = 0; x < NX; x++) {
				if (kind == 0) { float dx = x - sx, dy = y - sy, g = exp(-(dx * dx + dy * dy) / (2 * 30.f)); v[I(x, y)] += 4.4f * g * dt; u[I(x, y)] += 2.6f * sinf(15 * T + ph[1]) * g * dt; }
				else if (kind == 1) { float dx = x - N * .5f, dy = y - N * .5f, r = sqrtf(dx * dx + dy * dy) + .1f, an = atan2f(dy, dx), m = 1 + .30f * sinf(7 * an + ph[3]) + .28f * sinf(11 * an + ph[4]) + .2f * sinf(4 * an + ph[5]), g = exp(-(r - 15) * (r - 15) / (2 * 70.f)) * m; u[I(x, y)] += dx / r * 15 * g * dt; v[I(x, y)] += dy / r * 15 * g * dt; }
				else if (kind == 2) { float dy = y - N * .5f, dx = x - N * .12f, g = exp(-(dx * dx) / (2 * 160.f) - dy * dy / (2 * 420.f)); u[I(x, y)] += 8.5f * g * dt * (1 + .45f * sinf(dy * .17f + ph[4]) + .30f * sinf(dy * .43f + ph[5])); v[I(x, y)] += 2.0f * g * dt * sinf(dx * .12f - 12 * T + ph[2]); }
				else if (kind == 4) { if (x > 60) break; float dy = y - N * .5f, g = exp(-dy * dy / (2 * 130.f)); u[I(x, y)] += (13 * g - u[I(x, y)]) * .25f * dt; v[I(x, y)] += 3.2f * g * sinf(60 * T + ph[2]) * dt * .5f; }
				else { float dx = x - N * .5f, dy = y - N * .5f, r = sqrtf(dx * dx + dy * dy) + 1, g = exp(-r * r / (2 * 1500.f)); u[I(x, y)] += (-dy / r * 7 - dx / r * 1.2f) * g * dt; v[I(x, y)] += (dx / r * 7 - dy / r * 1.2f) * g * dt; }
			}
			step(dt, kind == 1 ? .55f : .38f, kind == 0 ? .30f : kind == 1 ? .06f : .05f);
			#pragma omp parallel for
			for (int i = 0; i < live; i++) { float x = a[i].x, y = a[i].y, mx = x + .5f * dt * smp(u, x, y), my = y + .5f * dt * smp(v, x, y); a[i].x = x + dt * smp(u, mx, my); a[i].y = y + dt * smp(v, mx, my); }
		}
		// 찍기: 두 배 크기 그대로(부동소수) 내보냄 → 번짐 · 밝기 · 칸 나누기는 tools/soul_smoke.py
		if (kind == 4 && f < F - 1) continue;
		int D = S * 2, W = D * NX / NY; memset(img, 0, sizeof(float) * D * W); float k = (float)D / N;
		for (int i = 0; i < live; i++) {
			float age = (T - a[i].born), al = a[i].a * (age < .02f ? age / .02f : 1) * expf(-age * (kind == 1 ? 1.5f : kind == 4 ? 1.1f : .9f)); float X = a[i].x * k - .5f, Y = D - 1 - (a[i].y * k - .5f); int x = (int)X, y = (int)Y; if (x < 0 || y < 0 || x >= W - 1 || y >= D - 1) continue; float fx = X - x, fy = Y - y;
			img[y * W + x] += al * (1 - fx) * (1 - fy); img[y * W + x + 1] += al * fx * (1 - fy); img[(y + 1) * W + x] += al * (1 - fx) * fy; img[(y + 1) * W + x + 1] += al * fx * fy;
		}
		fwrite(img, sizeof(float), D * W, o);
	}
	fclose(o); fprintf(stderr, "입자 %d\n", live); return 0;
}
