# 도적 장검 평타 (12-16, 사용자 「무기마다 모션이 조금씩 다르게 자연스럽게」)
#   도적은 단검(rogue_v7)이 기본, 장검(Rogue_sword)도 든다. 공격 간격: 단검 0.27 / 장검 0.32초
#   단검과 다른 점: 칼이 길어(3.9) 팔을 더 펴고 큰 호로 벤다 · 찌르기 대신 수평 베기 연결 · 마무리는 낮게 웅크렸다 솟구치며 올려 베기(작게 뜀)
#   전사 장검(warrior_v3)과 다른 점: 감기가 짧고(0.05~0.07) 통과가 빠르며(0.015) 몸이 가볍게 앞으로 흘러감 — 두 손·내려찍기 없음
#   시작·끝 = 한손 무기 자세(hold_1h). python3 tools/anim/rogue_sword.py [preview|check|save]
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from rig import Body, preview
from warrior_v2 import clip_check, ground_check
from rogue_v7 import GUARD, GUARD_LEGS, recover

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
FPS = 60
LAG = {"look": 0.03, "lhand": 0.03, "blade": 0.0}

END1 = dict(ut=(-8, 62, 6), look=(-8, -4), rhand=(-1.05, -0.3, -0.55), blade=(-0.88, 0.0, 0.47), lhand=(-0.6, -0.7, 0.55), lgrip=(0,),
            pelvis=(-0.04, -0.4, -0.9, -9, 30, 0), lfoot=(-0.05, 0, -1.35, 8, 0), rfoot=(0.1, 0.06, 0.2, 0, -30))
END2 = dict(ut=(8, -64, -8), look=(10, 4), rhand=(1.1, -0.2, -0.45), blade=(0.85, 0.05, 0.52), lhand=(-0.75, -0.55, 0.45), lgrip=(0,),
            pelvis=(0.05, -0.38, -1.05, 4, -32, 0), lfoot=(-0.05, 0.04, -1.3, 8, -18), rfoot=(0.22, 0, -1.0, -14, 0))
END3 = dict(ut=(-20, 30, 6), look=(-6, -14), rhand=(-0.55, -0.45, -1.05), blade=(-0.72, -0.15, -0.68), lhand=(-0.85, -0.3, 0.4), lgrip=(0,),
            pelvis=(0, -0.62, -1.3, -16, 20, 0), lfoot=(-0.08, 0, -1.8, 10, 0), rfoot=(0.15, 0, -0.05, -22, -6))


def cut1():
    """1타 수평 베기: 오른 어깨 뒤로 칼을 눕혀 감고(0.06~0.08 멈칫) → 가슴 높이로 오른 → 왼 크게 가로 베기, 왼발 내딛음. 타격 0.10"""
    b = Body("rs_basic1", fps=FPS)
    b.lag.update(LAG)
    b.key(0.000, "lin", **GUARD, **GUARD_LEGS)
    b.key(0.060, "out", ut=(6, -66, -6), look=(-4, -2), rhand=(1.0, 0.15, 0.55), blade=(0.55, 0.12, 0.83), lhand=(-0.2, -0.3, -1.0),
          pelvis=(0.05, -0.28, 0.2, 4, -26, 0), lfoot=(0, 0.1, -0.45, 6, 6), rfoot=(0.1, 0, 0.3, -22, 0))
    b.key(0.080, "lin", ut=(7, -70, -7), rhand=(1.02, 0.17, 0.6), blade=(0.52, 0.12, 0.85))
    b.key(0.090, "in", ut=(0, -25, -2), rhand=(1.0, -0.05, -0.85), blade=(0.95, 0.05, -0.3))
    b.key(0.100, "lin", ut=(-4, 18, 2), look=(-3, -2), rhand=(0.05, -0.2, -1.42), blade=(-0.2, 0.02, -0.98), lhand=(-0.65, -0.6, 0.35),
          pelvis=(-0.02, -0.38, -0.75, -7, 14, 0), lfoot=(-0.05, 0, -1.3, 8, 0), rfoot=(0.08, 0.05, 0.18, -6, -22))
    b.key(0.115, "lin", ut=(-7, 48, 5), rhand=(-0.9, -0.25, -0.95), blade=(-0.98, 0.0, -0.2))
    b.key(0.145, "out", **END1)
    recover(b, 0.26, 0.44, END1, dict(lfoot=(-0.02, 0.12, -0.6, 3, 0)))
    b.mark(0.100, "Hit").mark(0.07, "Sfx", "swing")
    return b


def cut2():
    """2타 되돌려 가로 베기: 1타 끝에서 손목을 뒤집어 왼쪽으로 더 감고(멈칫) → 허리를 되돌리며 왼 → 오른 가로 베기, 오른발이 앞으로 흘러 나감. 타격 0.095"""
    b = Body("rs_basic2", fps=FPS)
    b.lag.update(LAG)
    b.key(0.000, "lin", **END1)
    b.key(0.050, "out", ut=(-12, 76, 9), look=(-8, -6), rhand=(-1.12, -0.25, 0.25), blade=(-0.55, 0.0, 0.84), lhand=(-0.6, -0.55, -0.45),
          pelvis=(-0.05, -0.45, -0.85, -11, 38, 0))
    b.key(0.075, "lin", ut=(-13, 79, 9), rhand=(-1.13, -0.25, 0.3), blade=(-0.52, 0.0, 0.85))
    b.key(0.085, "in", ut=(-6, 35, 3), rhand=(-0.75, -0.12, -1.22), blade=(-0.85, 0.05, -0.52), lhand=(-0.65, -0.65, 0.2))
    b.key(0.090, "lin", rhand=(-0.3, -0.12, -1.42), blade=(-0.45, 0.05, -0.89))
    b.key(0.095, "lin", ut=(0, -6, -1), look=(3, 2), rhand=(0.15, -0.15, -1.42), blade=(0.25, 0.04, -0.97), lhand=(-0.55, -0.65, 0.3),
          pelvis=(0, -0.38, -0.98, -5, -4, 0), rfoot=(0.15, 0.2, -0.55, -5, -10))
    b.key(0.110, "lin", ut=(5, -42, -5), rhand=(1.0, -0.15, -0.85), blade=(0.98, 0.05, -0.2))
    b.key(0.140, "out", **END2)
    recover(b, 0.255, 0.44, END2, dict(lfoot=(-0.02, 0.12, -0.6, 3, 0)))
    b.mark(0.095, "Hit").mark(0.065, "Sfx", "swing")
    return b


def cut3():
    """3타 사선 내려 베기: 칼을 오른 머리 위로 세워 들며 몸을 살짝 세우고(멈칫) → 오른 위 → 왼 아래로 비스듬히 크게 내리 긋고 왼발 깊게, 낮게 버팀. 타격 0.10"""
    b = Body("rs_basic3", fps=FPS)
    b.lag.update(LAG)
    b.key(0.000, "lin", **END2)
    b.key(0.055, "out", ut=(12, -50, -8), look=(-2, 10), rhand=(0.75, 1.05, 0.25), blade=(0.2, 0.75, 0.63), lhand=(-0.3, -0.2, -0.95),
          pelvis=(0.03, -0.18, -0.55, 6, -22, 0), lfoot=(-0.04, 0.1, -0.7, 6, 0), rfoot=(0.16, 0, -0.3, -18, 0))
    b.key(0.078, "lin", ut=(13, -53, -8), rhand=(0.77, 1.1, 0.3))
    b.key(0.088, "in", ut=(0, -15, -2), rhand=(0.7, 0.5, -0.95), blade=(0.55, 0.45, -0.7))
    b.key(0.100, "lin", ut=(-14, 16, 4), look=(-4, -10), rhand=(0.05, -0.2, -1.4), blade=(-0.4, -0.12, -0.9), lhand=(-0.8, -0.4, 0.4),
          pelvis=(0, -0.52, -1.2, -13, 12, 0), lfoot=(-0.08, 0, -1.8, 10, 0), rfoot=(0.15, 0, -0.05, -22, -6))
    b.key(0.115, "lin", ut=(-19, 26, 6), rhand=(-0.48, -0.45, -1.08), blade=(-0.66, -0.16, -0.73))
    b.key(0.140, "out", **END3)
    recover(b, 0.25, 0.44, END3, dict(rfoot=(0.12, 0.12, -1.0, -8, 0)))
    b.mark(0.100, "Hit").mark(0.07, "Sfx", "swing")
    return b


def cut4():
    """4타 솟구쳐 올려 베기: 낮게 웅크려 칼을 왼 허리 아래로 숨기고(0.07~0.10 멈칫) → 땅을 차고 작게 뛰어오르며 왼 아래 → 오른 위로 크게 올려 베고 공중에서 젖힘 → 가볍게 착지. 타격 0.15"""
    b = Body("rs_basic4", fps=FPS)
    b.lag.update(LAG)
    b.key(0.000, "lin", **END3)
    b.key(0.070, "out", ut=(-26, 60, 10), look=(-6, -12), rhand=(-0.95, -0.75, 0.2), blade=(-0.68, -0.25, 0.69), lhand=(-0.3, -0.4, -0.9),
          pelvis=(0, -0.85, -1.1, -18, 34, 0), lfoot=(-0.08, 0, -1.4, 8, 0), rfoot=(0.15, 0, -0.1, -20, 0))
    b.key(0.100, "lin", ut=(-27, 63, 10), rhand=(-0.97, -0.72, 0.25), pelvis=(0, -0.88, -1.12, -19, 35, 0))
    b.key(0.125, "in", ut=(-8, 20, 2), rhand=(-0.45, -0.55, -1.1), blade=(-0.7, -0.1, -0.7), pelvis=(0, -0.2, -1.3, -6, 14, 0))
    b.key(0.150, "lin", ut=(14, -30, -6), look=(6, 16), rhand=(0.65, 0.9, -0.85), blade=(0.45, 0.8, -0.4), lhand=(-0.85, -0.2, 0.35),
          pelvis=(0, 0.42, -1.5, 8, -14, 0), lair=(1, -0.05, -1.2, -0.45), rair=(1, 0.08, -1.55, 0.35))
    b.key(0.185, "out", ut=(20, -42, -9), rhand=(0.9, 1.2, -0.1), blade=(0.4, 0.88, 0.25), pelvis=(0, 0.5, -1.6, 10, -18, 0))
    b.key(0.240, "in", ut=(4, -20, -3), pelvis=(0, -0.45, -1.65, -8, -10, 0), lair=(0, 0, 0, 0), rair=(0, 0, 0, 0),
          lfoot=(-0.1, 0, -2.0, 8, 0), rfoot=(0.18, 0, -1.2, -16, 0))
    b.key(0.360, "lin", ut=(2, -18, -2), look=(2, 4), rhand=(0.85, 0.8, 0.0), blade=(0.4, 0.85, 0.3), pelvis=(0, -0.4, -1.6, -6, -10, 0))
    b.key(0.480, "inout", rfoot=(0.15, 0.12, -1.5, -6, 0), pelvis=(0, -0.3, -1.2, -4, -6, 0))
    b.key(0.600, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.135, "Hit", "heavy").mark(0.1, "Sfx", "swing_heavy")
    return b


ALL = [cut1, cut2, cut3, cut4]

if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "save"
    for f in ALL:
        b = f()
        bad = clip_check(b)
        spans = {}
        for t, n in bad:
            spans.setdefault(n, []).append(t)
        gb = ground_check(b, tip_len=3.9)
        print(b.name, "%.2fs" % b.end, "뚫림:", {n: (round(min(v), 3), round(max(v), 3), len(v)) for n, v in spans.items()} or "없음",
              "· 바닥:", (round(min(gb), 3), round(max(gb), 3), len(gb)) if gb else "없음")
        if mode == "preview":
            os.makedirs("/tmp/animprev", exist_ok=True)
            ts = sorted(set([0.0] + [k[0] for k in b.ch["ut"]]))
            preview([b], ts, "/tmp/animprev/%s.png" % b.name)
        elif mode == "save":
            b.save(OUT)
