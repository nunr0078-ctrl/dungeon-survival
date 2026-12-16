# 동작을 좌우로 뒤집는다 (12-16 양손 자유 장착: 쌍수 왼손 타 · 오른팔 방패 · 왼손 무기 드는 자세)
#   부위 이름 Left ↔ Right 를 바꾸고, 관절 변환을 몸 가운데 면(x=0)에 비춘다: 위치 (−x, y, z) · 회전 M·R·M (M = diag(−1,1,1))
#   무기 날은 손의 −Z 라 뒤집어도 그대로 앞을 본다. 발 디딤·골반·윗몸 비틀기까지 통째로 반대가 된다
#   python3 tools/anim/mirror.py <이름> [<이름> …]   — assets/anim/<이름>.json → <이름>_m.json·.rbxmx
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kfs

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "anim")


def _swap(name):
    if name.startswith("Left"):
        return "Right" + name[4:]
    if name.startswith("Right"):
        return "Left" + name[5:]
    return name


def mirror_track(a, name=None):
    out = {k: v for k, v in a.items() if k != "frames"}
    out["name"] = name or (a["name"] + "_m")
    out["frames"] = []
    for f in a["frames"]:
        poses = {}
        for part, v in f["poses"].items():
            t, r = v[:3], v[3:]
            m = [-t[0], t[1], t[2]]
            for i in range(3):
                for j in range(3):
                    s = (-1 if i == 0 else 1) * (-1 if j == 0 else 1)
                    m.append(s * r[i * 3 + j])
            poses[_swap(part)] = m
        out["frames"].append({"t": f["t"], "poses": poses, "markers": f.get("markers", [])})
    return out


def save(a):
    json.dump(a, open(os.path.join(OUT, a["name"] + ".json"), "w"))
    open(os.path.join(OUT, a["name"] + ".rbxmx"), "w").write(kfs.to_rbxmx(a))
    print("saved", a["name"], len(a["frames"]), "frames")


if __name__ == "__main__":
    for n in sys.argv[1:]:
        save(mirror_track(json.load(open(os.path.join(OUT, n + ".json")))))
