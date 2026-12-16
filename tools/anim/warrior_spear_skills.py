# 전사 스킬 — 창 든 판 (12-16 사용자 「창 들었을 때 회전 베기 모션이 왜 이러지」)
#   원래 회전 베기(warrior_skills.whirl)는 칼을 옆으로 뻗고 도는데, 창은 쥔 점 뒤로 자루가 1.3칸 남아 그 끝이 가슴을 뚫었다
#   → 창 판: 두 손으로 자루를 가슴 앞에 가로로 쥐고(자루 뒤끝은 몸 앞을 지남), 창끝을 오른쪽 바깥으로 길게 뻗은 채 낮게 돈다 — 관우처럼 크게 휘두르는 느낌
#   python3 tools/anim/warrior_spear_skills.py [check|preview|save]
import math, os, sys, json
sys.path.insert(0, os.path.dirname(__file__))
from rig import Body, preview
from shield import shaft_clip
import kfs

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
Z5 = (0, 0, 0, 0, 0)
FWD, BACK = 4.95, 1.3


def whirl_spear():
    """회전 베기 창 판(반복, 한 바퀴 0.5초): 두 손으로 가슴 앞에 가로로 쥔 창을 오른쪽 바깥으로 뻗고 낮은 자세로 돈다. 창끝이 위아래로 조금 출렁."""
    T, N = 0.5, 15
    b = Body("w_whirl_spear", loop=True, full=True)
    b.lag = {"blade": 0.0, "look": 0.0, "lblade": 0.0}
    for i in range(N + 1):
        ph = i / N
        s1 = math.sin(math.tau * ph * 2)
        s2 = math.sin(math.tau * ph)
        b.key(T * ph, "lin", pelvis=(0, -0.32 + 0.03 * s1, 0, -6, -360 * ph, -6), lfoot=Z5, rfoot=Z5,
              lair=(1, -0.18, -1.28, 0.12), rair=(1, 0.2, -1.26, -0.15),
              ut=(-6, -18, -8), look=(-10, 0),
              rhand=(0.2, -0.3 + 0.04 * s1, -0.9), blade=(0.95, 0.05 + 0.06 * s2, 0.3), relbow=(0.6, -0.7, 0.4),
              lgrip=(1,), lelbow=(-0.6, -0.8, 0.4))
    b.mark(0.0, "Sfx", "swing").mark(0.25, "Sfx", "swing")
    return b


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "check"
    b = whirl_spear()
    print(b.name, "%.2fs" % b.end, "자루 닿음:", shaft_clip(b, FWD, BACK))
    if mode == "preview":
        os.makedirs("/tmp/animprev", exist_ok=True)
        preview([b], [0, 0.125, 0.25, 0.375], "/tmp/animprev/%s.png" % b.name)
    elif mode == "save":
        for a in b.tracks():
            json.dump(a, open(os.path.join(OUT, a["name"] + ".json"), "w"))
            open(os.path.join(OUT, a["name"] + ".rbxmx"), "w").write(kfs.to_rbxmx(a))
            print("saved", a["name"])
