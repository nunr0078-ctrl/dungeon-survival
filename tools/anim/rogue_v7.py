# 도적 한손 단검 평타 v7 (12-16) — 전사 v3 방식(핵심 자세 + 가속 곡선 + 멈칫)으로 다시
#   사용자: 「도적 아쉽다, 나중에 더」(12-13) → 전사 평타·엘더 이동이 확정된 뒤 다시(12-16 「다음 거 만들기 시작해」)
#   제약: 공격 간격 0.32초(RATE_MAX 1.15) → 한 타가 0.37초 안에서 「감기 → 멈칫 → 통과 → 버팀」이 다 보여야 함
#   v6 와 다른 점: ① 시작·끝 = 한손 무기 자세(hold_1h, 전사 GUARD 와 같음) → 이동과 이어짐
#                 ② 0.05~0.075초 감은 채 멈칫(예비 동작이 보이게) → 0.015초에 통과(빠른 칼)
#                 ③ 허리 회전 ±60~70°, 골반을 낮게(−0.4~−0.6), 내딛는 발 크게 → 몸이 칼을 따라감
#                 ④ 4타: 뛰어올라(골반 +0.45) 몸을 젖혔다가 착지하며 한쪽 무릎이 땅에 닿을 만큼 낮게 내리긋기
#   원칙: 칼날은 늘 몸 바깥(clip_check), 발·칼은 땅 위(ground_check). 회전·두 손 내려찍기는 없음(전사와 안 겹치게)
#   python3 tools/anim/rogue_v7.py [preview|check]
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from rig import Body, preview
from warrior_v2 import clip_check, ground_check

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
FPS = 60
GUARD = dict(ut=(4, -12, 0), look=(0, 0), rhand=(0.32, -0.82, -0.6), blade=(0.2, 0.55, -0.81), lhand=(-0.45, -0.95, -0.25), lgrip=(0,))
GUARD_LEGS = dict(pelvis=(0, -0.12, 0, 0, -8, 0), lfoot=(0, 0, -0.3, 6, 0), rfoot=(0.05, 0, 0.2, -12, 0))
LAG = {"look": 0.03, "lhand": 0.03, "blade": 0.0}

# 타 사이를 잇는 끝 자세(다음 타의 첫 자세)
END1 = dict(ut=(-18, 52, 9), look=(-14, -8), rhand=(-0.98, -0.82, -0.2), blade=(-0.72, -0.5, 0.48), lhand=(-0.75, -0.45, 0.42), lgrip=(0,),
            pelvis=(-0.05, -0.5, -0.85, -13, 28, 0), lfoot=(-0.05, 0, -1.3, 8, 0), rfoot=(0.08, 0.08, 0.12, 0, -32))
END2 = dict(ut=(14, -56, -10), look=(16, 12), rhand=(1.02, 0.78, 0.12), blade=(0.55, 0.72, 0.42), lhand=(-0.7, -0.5, 0.5), lgrip=(0,),
            pelvis=(0.06, -0.36, -1.05, 6, -32, 0), lfoot=(-0.05, 0.04, -1.25, 8, -20), rfoot=(0.22, 0, -1.05, -14, 0))
END3 = dict(ut=(-14, 26, 3), look=(-4, 0), rhand=(0.06, -0.02, -1.5), blade=(-0.02, 0.0, -1.0), lhand=(-0.82, -0.5, 0.45), lgrip=(0,),
            pelvis=(0, -0.58, -1.35, -17, 16, 0), lfoot=(-0.06, 0, -1.85, 10, 0), rfoot=(0.15, 0, 0.05, -22, -6))


def recover(b, t_hold, t_end, hold_pose, step=None):
    b.key(t_hold, "lin", **hold_pose)
    if step:
        b.key((t_hold + t_end) / 2, "inout", **step)
    b.key(t_end, "inout", **GUARD, **GUARD_LEGS)


def cut1():
    """1타 사선 베기: 오른 어깨 뒤로 허리를 70° 감고(0.05~0.075 멈칫) → 0.015초에 오른 위 → 왼 아래로 통과, 왼발 깊게 → 왼쪽 뒤까지 빼고 낮게 버팀. 타격 0.09"""
    b = Body("r7_basic1", fps=FPS)
    b.lag.update(LAG)
    b.key(0.000, "lin", **GUARD, **GUARD_LEGS)
    b.key(0.050, "out", ut=(10, -68, -10), look=(-4, -4), rhand=(0.78, 0.85, 0.5), blade=(0.3, 0.45, 0.84), lhand=(-0.15, -0.3, -1.0),
          pelvis=(0.06, -0.32, 0.18, 6, -26, 0), lfoot=(0, 0.12, -0.45, 6, 6), rfoot=(0.1, 0, 0.3, -24, 0))
    b.key(0.075, "lin", ut=(11, -72, -11), rhand=(0.8, 0.9, 0.55), blade=(0.28, 0.42, 0.86))
    b.key(0.082, "in", ut=(0, -25, -3), rhand=(0.95, 0.4, -0.7), blade=(0.85, 0.32, -0.42))
    b.key(0.090, "lin", ut=(-14, 20, 6), look=(-6, -6), rhand=(0.1, -0.25, -1.4), blade=(-0.35, -0.18, -0.92), lhand=(-0.7, -0.55, 0.25),
          pelvis=(-0.03, -0.46, -0.75, -11, 16, 0), lfoot=(-0.05, 0, -1.3, 8, 0), rfoot=(0.08, 0.05, 0.16, -8, -24))
    b.key(0.105, "lin", ut=(-17, 44, 8), rhand=(-0.75, -0.6, -0.8), blade=(-0.9, -0.32, -0.28))
    b.key(0.130, "out", **END1)
    recover(b, 0.245, 0.42, END1, dict(lfoot=(-0.02, 0.12, -0.6, 3, 0)))
    b.mark(0.090, "Hit").mark(0.06, "Sfx", "swing")
    return b


def cut2():
    """2타 되올려 베기: 1타 끝에서 왼쪽으로 더 감아 낮게(멈칫) → 허리를 120° 되돌리며 왼 아래 → 오른 위로 올려 베기, 오른발이 크게 나감. 타격 0.085"""
    b = Body("r7_basic2", fps=FPS)
    b.lag.update(LAG)
    b.key(0.000, "lin", **END1)
    b.key(0.045, "out", ut=(-26, 68, 13), look=(-10, -12), rhand=(-1.12, -0.82, 0.12), blade=(-0.5, -0.62, 0.6), lhand=(-0.4, -0.3, -0.95),
          pelvis=(-0.07, -0.6, -0.78, -16, 36, 0))
    b.key(0.070, "lin", ut=(-27, 71, 13), rhand=(-1.14, -0.84, 0.16), blade=(-0.48, -0.64, 0.6))
    b.key(0.077, "in", ut=(-12, 30, 4), rhand=(-0.6, -0.5, -1.0), blade=(-0.8, -0.42, -0.42))
    b.key(0.085, "lin", ut=(-2, -8, -2), look=(4, 3), rhand=(0.2, -0.05, -1.4), blade=(0.3, 0.18, -0.94), lhand=(-0.55, -0.65, 0.3),
          pelvis=(0, -0.42, -0.95, -6, -4, 0), rfoot=(0.15, 0.22, -0.55, -5, -10))
    b.key(0.100, "lin", ut=(8, -40, -6), rhand=(0.95, 0.45, -0.75), blade=(0.85, 0.48, -0.25))
    b.key(0.125, "out", **END2)
    recover(b, 0.24, 0.42, END2, dict(lfoot=(-0.02, 0.12, -0.6, 3, 0)))
    b.mark(0.085, "Hit").mark(0.055, "Sfx", "swing")
    return b


def cut3():
    """3타 찌르기: 단검을 허리로 바짝 당기며 웅크려(어깨 뒤로, 멈칫) → 왼발을 길게 미끄러지듯 내딛으며 곧게 찌르고 뻗은 채 버팀. 타격 0.09"""
    b = Body("r7_basic3", fps=FPS)
    b.lag.update(LAG)
    b.key(0.000, "lin", **END2)
    b.key(0.050, "out", ut=(10, -42, -4), look=(8, 0), rhand=(0.5, -0.55, 0.55), blade=(0.05, 0.05, -1.0), lhand=(-0.25, -0.3, -0.95),
          pelvis=(0, -0.5, -0.3, -8, -26, 0), lfoot=(-0.04, 0.12, -0.55, 4, -8), rfoot=(0.16, 0, -0.1, -16, 0))
    b.key(0.072, "lin", ut=(11, -45, -4), rhand=(0.52, -0.56, 0.6))
    b.key(0.090, "in", ut=(-14, 26, 3), look=(-4, 0), rhand=(0.06, -0.02, -1.5), blade=(-0.02, 0.0, -1.0), lhand=(-0.82, -0.5, 0.45),
          pelvis=(0, -0.58, -1.35, -17, 16, 0), lfoot=(-0.06, 0, -1.85, 10, 0), rfoot=(0.15, 0, 0.05, -22, -6))
    b.key(0.115, "out", ut=(-16, 28, 3), rhand=(0.06, -0.04, -1.52))
    recover(b, 0.235, 0.42, dict(ut=(-11, 20, 2), rhand=(0.3, -0.35, -1.0), blade=(0.1, 0.1, -0.99),
                                  pelvis=(0, -0.52, -1.2, -14, 12, 0), lfoot=(-0.06, 0, -1.85, 10, 0), rfoot=(0.15, 0, 0.05, -22, -6)))
    b.mark(0.090, "Hit").mark(0.06, "Sfx", "swing")
    return b


def cut4():
    """4타 마무리: 찌른 자세에서 오른손을 머리 위 뒤로 크게 들며 뛰어올라(몸을 젖힘, 0.09~0.12 공중 멈칫) → 착지와 함께 왼 아래로 비스듬히 내리 긋고 한쪽 무릎이 땅에 닿을 만큼 낮게. 타격 0.155"""
    b = Body("r7_basic4", fps=FPS)
    b.lag.update(LAG)
    b.key(0.000, "lin", ut=(-11, 20, 2), look=(-2, 0), rhand=(0.3, -0.35, -1.0), blade=(0.1, 0.1, -0.99), lhand=(-0.82, -0.5, 0.45), lgrip=(0,),
          pelvis=(0, -0.52, -1.2, -14, 12, 0), lfoot=(-0.06, 0, -1.85, 10, 0), rfoot=(0.15, 0, 0.05, -22, -6))
    # 웅크려 박차기
    b.key(0.045, "out", ut=(6, -20, -4), rhand=(0.6, 0.5, 0.2), blade=(0.3, 0.7, 0.4), pelvis=(0, -0.7, -1.0, -12, -6, 0),
          lfoot=(-0.08, 0, -1.3, 6, 0), rfoot=(0.14, 0, -0.5, -18, 0))
    # 뛰어올라 젖힘(칼은 머리 위 뒤)
    b.key(0.095, "out", ut=(22, -40, -10), look=(8, 18), rhand=(0.85, 1.25, 0.4), blade=(0.25, 0.75, 0.6), lhand=(-0.75, 0.0, -0.6),
          pelvis=(0, 0.45, -1.5, 8, -14, 0), lair=(1, -0.05, -1.1, -0.45), rair=(1, 0.08, -1.5, 0.35))
    b.key(0.125, "lin", ut=(24, -42, -10), rhand=(0.88, 1.3, 0.45), blade=(0.24, 0.72, 0.64), pelvis=(0, 0.5, -1.62, 9, -15, 0))
    b.key(0.140, "in", ut=(4, -10, -2), rhand=(0.55, 0.7, -0.8), blade=(0.12, 0.55, -0.83), pelvis=(0, 0.05, -1.75, -6, -5, 0),
          lair=(0.5, -0.1, -1.7, -0.4), rair=(0.5, 0.1, -1.6, 0.3))
    # 착지 + 내리긋기
    b.key(0.155, "lin", ut=(-30, 34, 8), look=(-6, -18), rhand=(-0.38, -0.45, -1.25), blade=(-0.62, -0.42, -0.66), lhand=(-0.95, -0.2, 0.45),
          pelvis=(0, -0.82, -1.85, -20, 16, 0), lfoot=(-0.22, 0, -2.4, 10, 0), rfoot=(0.25, 0, -1.0, -24, 0), lair=(0, 0, 0, 0), rair=(0, 0, 0, 0))
    b.key(0.190, "out", ut=(-34, 44, 10), rhand=(-0.88, -0.62, -0.7), blade=(-0.8, -0.3, -0.52), pelvis=(0, -0.95, -1.9, -24, 24, 0))
    b.key(0.330, "lin", ut=(-28, 34, 7), look=(-4, -12), rhand=(-0.82, -0.58, -0.72), blade=(-0.8, -0.28, -0.53),
          pelvis=(0, -0.88, -1.85, -21, 18, 0), lfoot=(-0.22, 0, -2.4, 10, 0), rfoot=(0.25, 0, -1.0, -24, 0))
    b.key(0.450, "inout", rfoot=(0.15, 0.15, -1.4, -6, 0), pelvis=(0, -0.45, -1.1, -9, 6, 0), lfoot=(-0.1, 0.1, -1.4, 6, 0))
    b.key(0.580, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.155, "Hit", "heavy").mark(0.11, "Sfx", "swing_heavy")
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
        gb = ground_check(b, tip_len=2.3)
        print(b.name, "%.2fs" % b.end, "뚫림:", {n: (round(min(v), 3), round(max(v), 3), len(v)) for n, v in spans.items()} or "없음",
              "· 바닥:", (round(min(gb), 3), round(max(gb), 3), len(gb)) if gb else "없음")
        if mode == "preview":
            os.makedirs("/tmp/animprev", exist_ok=True)
            ts = sorted(set([0.0] + [k[0] for k in b.ch["ut"]]))
            preview([b], ts, "/tmp/animprev/%s.png" % b.name)
        elif mode == "save":
            b.save(OUT)
