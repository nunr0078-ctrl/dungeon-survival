# 뒤집힌 면 찾기: 게임은 면의 뒤를 안 그리므로, 바깥에서 볼 때 뒤집힌 면이 있으면 그 자리가 뚫려 보인다(12-25 오두막 뒤 지붕에서 놓친 것)
#   python3 tools/paint/holes.py <mesh 폴더(floor3_paint 의 npz)> [이름,… | all] [기준 %]   → 뚫려 보이는 비율이 큰 것부터. 필요: pip install embreex trimesh
import json, os, sys
import numpy as np
from embreex import rtcore_scene as rs
from embreex.mesh_construction import TriangleMesh
D = sys.argv[1]; W = sys.argv[2] if len(sys.argv) > 2 else "all"; LIM = float(sys.argv[3]) if len(sys.argv) > 3 else .4; N = 60


def tris(path):
    d = np.load(path); v = d["co"].astype(np.float32); out = []; s = 0; f = d["f"]
    for c in d["n"]:
        for k in range(1, c - 1): out.append((f[s], f[s + k], f[s + k + 1]))
        s += c
    return v[np.array(out, np.int64)] if out else np.zeros((0, 3, 3), np.float32)


def check(T):
    lo, hi = T.reshape(-1, 3).min(0), T.reshape(-1, 3).max(0); c = (lo + hi) / 2; R = float(np.linalg.norm(hi - lo)) / 2 + .1; sc = rs.EmbreeScene(); TriangleMesh(sc, T); nor = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); worst = (0, None); bad = tot = 0; eps = max(.3, R * .015)
    for el in (6, 24, 52, 89):
        for az in range(0, 360, 30 if el < 80 else 360):
            a, e = np.radians(az), np.radians(el); dr = -np.array([np.cos(a) * np.cos(e), np.sin(a) * np.cos(e), np.sin(e)]); u = np.cross(dr, [0, 0, 1.0]); u /= np.linalg.norm(u); w = np.cross(u, dr); g = (np.arange(N) + .5) / N * 2 - 1; gx, gy = np.meshgrid(g, g); o = c - dr * R * 1.5 + (gx.ravel()[:, None] * u + gy.ravel()[:, None] * w) * R
            if el < 0: o = o[o[:, 2] > lo[2]]
            if not len(o): continue
            o = o.astype(np.float32); ds = np.repeat(dr[None].astype(np.float32), len(o), 0); first = np.full(len(o), np.nan); front = np.full(len(o), np.inf); org = o.copy(); off = np.zeros(len(o)); live = np.arange(len(o))
            for step in range(12):
                r = sc.run(org[live], ds[live], output=1); h = r["primID"] >= 0; live = live[h]
                if not len(live): break
                t = off[live] + r["tfar"][h]; p = r["primID"][h]; back = nor[p] @ dr > 0; q = np.isnan(first[live]); first[live[q]] = np.where(back[q], t[q], np.inf); front[live[~back]] = t[~back]; off[live] = t + 2e-3; org[live] = o[live] + ds[live] * off[live][:, None]; live = live[back]
            seen = ~np.isnan(first); hole = seen & np.isfinite(first) & (front - first > eps); k = hole.sum(); n = seen.sum(); bad += k; tot += n
            if n and k / n > worst[0]: worst = (k / n, (az, el))
    return bad / max(tot, 1) * 100, worst[0] * 100, worst[1]


names = sorted({f.split("__")[0] for f in os.listdir(D) if f.endswith(".npz")}); names = names if W == "all" else W.split(","); res = []
for n in names:
    T = np.concatenate([tris(f"{D}/{f}") for f in os.listdir(D) if f.startswith(n + "__") and f.endswith(".npz")])
    if len(T): res.append((*check(T), n))
for b, w, d, n in sorted(res, key=lambda r: -r[1]):
    if w >= LIM: print(f"{n:16s} 전체 {b:5.2f}%  가장 심한 쪽 {w:5.1f}% (둘레 {d[0]}°, 높이 {d[1]}°)")
print("본 것", len(res), "· 기준", LIM, "% 넘는 것", sum(r[1] >= LIM for r in res))
