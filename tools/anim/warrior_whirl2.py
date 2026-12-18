# 회전 베기 2판 (12-18 새벽, 사용자 「전사 회전 베기 장검 방패거나 장검일 때 모션이 이상하다」)
#   1판(warrior_skills.whirl): 꼿꼿이 선 채 두 팔을 옆으로 뻗고 팽이처럼 돎 — 발이 공중에 떠 미끄러지고, 방패가 몸 앞을 가로질러 허우적댐
#   2판: 낮고 넓게 앉아 몸을 도는 쪽 안으로 기울이고, 윗몸이 골반보다 먼저 돌아 칼을 끌고 감(비틀림 → 풀림)
#        칼은 허리 높이로 바깥에 뻗되 칼끝이 살짝 뒤로 처져 「베고 지나가는」 느낌 · 한 바퀴에 두 번 낮게 내려앉았다 올라옴(발을 굴러 도는 박자)
#     장검만(W_Whirl)     왼팔은 반대쪽 바깥 아래로 벌려 균형
#     장검+방패(W_Whirl_s) 방패를 가슴 앞에 바짝 붙여 세움(돌면서 몸을 가림)
#   12-19 쌍수판(W_Whirl_d, 사용자 「회전 베기 한손 철퇴 + 한손 장검이면 모션 이상 — 가렌 E 느낌」):
#     가렌 E 처럼 허리를 세우고(덜 기울임) 두 팔을 양옆 허리~가슴 높이로 쭉 뻗어 두 무기를 수평으로 눕힌 채 팽이처럼 빠르게 돎
#     무기 끝은 도는 반대쪽으로 살짝 처짐(끌고 가는 느낌) · 발은 그대로 굴러 박자
#   python3 tools/anim/warrior_whirl2.py [preview|save]
import math, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from rig import Body, preview

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
Z5 = (0, 0, 0, 0, 0)
T, N = 0.5, 20  # 한 바퀴 0.5초(서버 판정 0.5초 박자와 같음)


def _whirl(name, shield):
    b = Body(name, loop=True, full=True)
    b.lag = {"blade": 0.0, "look": 0.0, "lblade": 0.0}
    for i in range(N + 1):
        ph = i / N
        s2 = math.sin(math.tau * ph * 2)          # 한 바퀴 두 번 내려앉음
        c2 = math.cos(math.tau * ph * 2)
        lift_l = max(0.0, math.sin(math.tau * ph * 2)) * 0.18   # 발 번갈아 살짝 듦(구르는 박자)
        lift_r = max(0.0, -math.sin(math.tau * ph * 2)) * 0.18
        left = (dict(lhand=(0.18, -0.48, -0.55), lelbow=(-0.85, -0.45, 0.2), lblade=(0.35, 0.05, -1))
                if shield else
                dict(lhand=(-0.95, -0.62 + 0.04 * s2, 0.28), lelbow=(-0.45, -0.85, 0.35)))
        b.key(T * ph, "lin",
              pelvis=(0, -0.44 + 0.07 * s2, 0, -10, -360 * ph, -9),
              lfoot=Z5, rfoot=Z5,
              lair=(1, -0.52, -1.0 + lift_l, 0.05), rair=(1, 0.5, -1.02 + lift_r, -0.08),
              ut=(-14 + 3 * c2, -24 + 6 * s2, -7),
              look=(-22, -6),
              rhand=(1.05, -0.5 + 0.05 * s2, -0.28), blade=(0.9, -0.14 + 0.05 * c2, -0.38), relbow=(0.35, -0.9, 0.25),
              **left)
    b.mark(0.0, "Sfx", "swing").mark(0.25, "Sfx", "swing")
    return b


def whirl_d():
    b = Body("w_whirl2_d", loop=True, full=True)
    b.lag = {"blade": 0.0, "look": 0.0, "lblade": 0.0}
    for i in range(N + 1):
        ph = i / N
        s2 = math.sin(math.tau * ph * 2)
        c2 = math.cos(math.tau * ph * 2)
        lift_l = max(0.0, s2) * 0.14
        lift_r = max(0.0, -s2) * 0.14
        b.key(T * ph, "lin",
              pelvis=(0, -0.3 + 0.05 * s2, 0, -4, -360 * ph, -4),
              lfoot=Z5, rfoot=Z5,
              lair=(1, -0.5, -1.08 + lift_l, 0.0), rair=(1, 0.5, -1.08 + lift_r, 0.0),
              ut=(-6 + 2 * c2, -14 + 4 * s2, -3),
              look=(-14, -4),
              # 오른팔: 오른쪽 옆으로 쭉 · 무기는 바깥 수평, 끝이 뒤(+Z)로 살짝 처짐
              rhand=(1.18, -0.32 + 0.04 * s2, 0.05), blade=(0.92, -0.06 + 0.04 * c2, 0.36), relbow=(0.2, -0.6, 0.55),
              # 왼팔: 반대쪽 옆으로 쭉 · 무기는 바깥 수평, 끝이 앞(−Z)으로 처짐(돌면 같은 쪽으로 끌림)
              lhand=(-1.18, -0.32 - 0.04 * s2, -0.05), lblade=(-0.92, -0.06 - 0.04 * c2, -0.36), lelbow=(-0.2, -0.6, -0.55))
    b.mark(0.0, "Sfx", "swing").mark(0.25, "Sfx", "swing")
    return b


def whirl():
    return _whirl("w_whirl2", False)


def whirl_s():
    return _whirl("w_whirl2_s", True)


ALL = [whirl, whirl_s, whirl_d]

if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "preview"
    for f in ALL:
        b = f()
        if mode == "save":
            b.save(OUT)
        else:
            preview([b], [round(T * k / 8, 3) for k in range(8)], "/tmp/animprev/%s.png" % b.name, title=b.name)
            print(b.name, "%.2fs" % b.end)
