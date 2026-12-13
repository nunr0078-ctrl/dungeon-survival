# 전사 한손검 평타 v3 (12-14 새벽, 사용자: 「직접 짜넣은 게 낫다, 역동적인 느낌이 아직 부족」 → 「다 고쳐서 최종본으로」)
#   v2 → v3: 몸이 밀고 들어감(Anims lunge + 앞발 크게) · 세 타 방향이 다 다름(가로 → 대각선 아래 → 세로)
#            · 허리 회전을 90° 이상 · 3타는 한 바퀴 돌며 뛰어올라 두 손으로 내려찍기
#   원칙: 크게 감고 잠깐 멈춤 → 3~4프레임에 통과 → 타격 자세에서 멈춤·반동 → 회복. 칼날은 늘 몸 바깥(clip_check · ground_check)
#   끝 자세 = GUARD = 한손 무기 드는 자세(hold_1h, loco_v2.py)와 같다 → 평타가 끝나면 이동 자세로 그대로 이어짐
#   python3 tools/anim/warrior_v3.py [preview|check]
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from rig import Body, preview
from warrior_v2 import clip_check, ground_check

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
FPS = 60
GUARD = dict(ut=(4, -12, 0), look=(0, 0), rhand=(0.32, -0.82, -0.6), blade=(0.2, 0.55, -0.81), lhand=(-0.45, -0.95, -0.25), lgrip=(0,))
GUARD_LEGS = dict(pelvis=(0, -0.12, 0, 0, -8, 0), lfoot=(0, 0, -0.3, 6, 0), rfoot=(0.05, 0, 0.2, -12, 0))
LAG = {"look": 0.04, "lhand": 0.035, "blade": 0.0}


def hit1():
    """1타 가로베기: 오른쪽 뒤로 허리를 90° 가까이 감고(0.15~0.19 멈춤) → 0.05초에 반 바퀴 쓸며 왼발 크게 내딛음 → 왼쪽 뒤까지 휘감고 멈춤. 타격 0.22"""
    b = Body("w3_basic1", fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", **GUARD, **GUARD_LEGS)
    b.key(0.15, "out", ut=(10, -70, -10), look=(-6, -4), rhand=(0.85, 0.45, 0.45), blade=(0.6, 0.2, 0.78), lhand=(-0.4, 0.05, -1.05),
          pelvis=(0.06, -0.32, 0.25, 6, -32, 0), lfoot=(0, 0, -0.4, 12, 0), rfoot=(0.12, 0, 0.35, -28, 0))
    b.key(0.19, "lin", ut=(11, -76, -11), rhand=(0.87, 0.48, 0.52), blade=(0.56, 0.22, 0.8))
    b.key(0.205, "in", ut=(4, -35, -5), rhand=(0.85, 0.2, -0.75), blade=(0.92, 0.05, -0.38), lhand=(-0.5, -0.4, -0.55))
    b.key(0.22, "lin", ut=(-6, 15, 4), look=(6, 0), rhand=(0.05, 0.08, -1.36), blade=(-0.12, 0.02, -0.99),
          pelvis=(0.0, -0.46, -0.75, -6, 10, 0), lfoot=(-0.04, 0, -1.35, 8, 0))
    b.key(0.24, "lin", ut=(-14, 70, 12), look=(16, 0), rhand=(-1.0, 0.0, -0.6), blade=(-0.95, -0.05, -0.28), lhand=(-0.7, -0.75, 0.4),
          pelvis=(-0.06, -0.55, -0.95, -10, 34, 0), lfoot=(-0.06, 0, -1.5, 10, 0), rfoot=(0.12, 0.06, 0.3, 0, -34))
    b.key(0.28, "out", ut=(-16, 84, 14), rhand=(-1.0, -0.05, -0.2), blade=(-0.9, -0.1, 0.42))
    b.key(0.42, "out", ut=(-12, 76, 11), rhand=(-0.98, -0.12, -0.25), blade=(-0.9, -0.15, 0.4), pelvis=(-0.06, -0.5, -0.92, -9, 31, 0))
    b.key(0.70, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.22, "Hit").mark(0.18, "Sfx", "swing")
    return b


def hit2():
    """2타 대각선 내려베기: 1타 끝에서 칼을 왼쪽 어깨 위로 들어 올렸다(0.13~0.16 멈춤) → 오른쪽 발밑까지 크게 내려그음, 오른발이 나감. 타격 0.185"""
    b = Body("w3_basic2", fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", ut=(-12, 76, 11), look=(16, 0), rhand=(-0.98, -0.12, -0.25), blade=(-0.9, -0.15, 0.4), lhand=(-0.7, -0.75, 0.4), lgrip=(0,),
          pelvis=(-0.06, -0.5, -0.92, -9, 31, 0), lfoot=(-0.06, 0, -1.5, 10, 0), rfoot=(0.12, 0.06, 0.3, 0, -34))
    b.key(0.13, "out", ut=(14, 55, 12), look=(4, 10), rhand=(-0.75, 1.0, 0.25), blade=(-0.35, 0.65, 0.68), lhand=(-0.35, -0.25, -0.95),
          pelvis=(-0.02, -0.25, -0.75, 4, 22, 0))
    b.key(0.16, "lin", ut=(16, 58, 13), rhand=(-0.78, 1.06, 0.3), blade=(-0.33, 0.62, 0.71))
    b.key(0.172, "in", ut=(4, 25, 4), rhand=(-0.45, 0.65, -0.95), blade=(-0.45, 0.6, -0.66))
    b.key(0.185, "lin", ut=(-14, -10, -6), look=(0, -6), rhand=(0.15, -0.25, -1.3), blade=(0.25, -0.35, -0.9),
          pelvis=(0.04, -0.45, -1.05, -8, -6, 0), rfoot=(0.2, 0.12, -0.6, -8, -6))
    b.key(0.21, "lin", ut=(-24, -55, -12), look=(-10, -12), rhand=(0.85, -0.55, -0.6), blade=(0.72, -0.25, -0.65), lhand=(-0.75, -0.4, 0.5),
          pelvis=(0.06, -0.5, -1.15, -13, -26, 0), rfoot=(0.25, 0, -1.25, -16, 0), lfoot=(-0.06, 0.04, -1.5, 10, -22))
    b.key(0.25, "out", ut=(-26, -66, -14), rhand=(0.95, -0.55, -0.25), blade=(0.85, -0.2, 0.48))
    b.key(0.40, "out", ut=(-22, -60, -12), rhand=(0.92, -0.52, -0.27), blade=(0.85, -0.22, 0.48), pelvis=(0.06, -0.46, -1.12, -11, -24, 0))
    b.key(0.52, "inout", lfoot=(-0.02, 0.16, -0.8, 4, 0))
    b.key(0.68, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.185, "Hit").mark(0.15, "Sfx", "swing")
    return b


def hit3():
    """3타 마무리: 두 손으로 칼을 들며 오른쪽으로 돌기 시작 → 뛰어올라 한 바퀴(0.12~0.34) 돌며 머리 위로 들어 올림 → 착지와 동시에 내려찍고 낮게 멈춤. 타격 0.40"""
    b = Body("w3_basic3", fps=FPS)
    b.lag.update(LAG)
    b.lag["blade"] = 0.0
    A0 = dict(lair=(0, 0, -1.25, 0), rair=(0, 0, -1.25, 0))
    b.key(0.00, "lin", ut=(-22, -60, -12), look=(-10, -12), rhand=(0.92, -0.52, -0.27), blade=(0.85, -0.22, 0.48), lhand=(-0.75, -0.4, 0.5), lgrip=(0,),
          pelvis=(0.06, -0.46, -1.12, -11, -24, 0), rfoot=(0.25, 0, -1.25, -16, 0), lfoot=(-0.06, 0.04, -1.5, 10, -22), **A0)
    # 웅크리며 감기(칼을 오른쪽 뒤 아래로)
    b.key(0.10, "out", ut=(-10, -40, -6), look=(0, 0), rhand=(1.0, -0.6, 0.35), blade=(0.65, -0.3, 0.7), lgrip=(1,),
          pelvis=(0.04, -0.62, -0.9, -8, -60, 0), lfoot=(-0.1, 0, -1.0, 0, 0), rfoot=(0.2, 0, -0.5, -40, 0), **A0)
    # 뛰어오르며 돌기 시작(반 바퀴) — 칼은 머리 위로
    b.key(0.20, "out", ut=(12, -10, 0), look=(0, 8), rhand=(0.3, 1.05, 0.45), blade=(-0.1, 0.45, 0.89),
          pelvis=(0, 0.55, -1.05, 4, -190, 0), lair=(1, -0.05, -0.95, -0.35), rair=(1, 0.05, -1.15, 0.3))
    # 공중 꼭대기(한 바퀴 거의 다), 몸을 젖혀 칼을 뒤로
    b.key(0.30, "out", ut=(22, -6, 0), look=(0, 14), rhand=(0.25, 1.2, 0.6), blade=(-0.12, 0.2, 0.97),
          pelvis=(0, 0.75, -1.15, 10, -330, 0), lair=(1, -0.05, -1.05, -0.3), rair=(1, 0.05, -1.2, 0.2))
    b.key(0.36, "lin", ut=(24, -4, 0), rhand=(0.22, 1.22, 0.64), blade=(-0.12, 0.15, 0.98),
          pelvis=(0, 0.6, -1.2, 12, -355, 0))
    # 내려찍기(0.04초) + 착지
    b.key(0.385, "in", ut=(2, -2, 0), look=(0, 0), rhand=(0.1, 0.9, -0.85), blade=(-0.05, 0.75, -0.66), pelvis=(0, 0.25, -1.25, 0, -360, 0),
          lair=(0.4, -0.15, -1.2, -0.4), rair=(0.4, 0.15, -1.2, 0.3), lfoot=(-0.25, 0, -1.7, 12, 0), rfoot=(0.25, 0, -0.45, -20, -15))
    b.key(0.40, "lin", ut=(-30, 0, 0), look=(0, -18), rhand=(-0.05, -0.45, -1.1), blade=(0.0, -0.14, -0.99),
          pelvis=(0, -0.64, -1.0, -18, -364, 0), lair=(0, -0.15, -1.2, -0.4), rair=(0, 0.15, -1.2, 0.3))
    b.key(0.44, "out", ut=(-33, 0, 0), rhand=(-0.05, -0.55, -1.05), blade=(0.0, -0.1, -0.99), pelvis=(0, -0.72, -1.05, -20, -364, 0))
    b.key(0.66, "lin", ut=(-30, 0, 0), look=(0, -15), rhand=(-0.05, -0.52, -1.06), blade=(0.0, -0.12, -0.99), lgrip=(1,),
          pelvis=(0, -0.68, -1.03, -19, -364, 0), lfoot=(-0.25, 0, -1.7, 12, 0), rfoot=(0.25, 0, -0.45, -20, -15))
    b.key(0.82, "inout", lfoot=(-0.1, 0.15, -0.9, 6, 0), lgrip=(0,))
    b.key(1.00, "inout", **GUARD, pelvis=(0, -0.12, 0, 0, -368, 0), lfoot=GUARD_LEGS["lfoot"], rfoot=GUARD_LEGS["rfoot"])
    b.mark(0.40, "Hit", "heavy").mark(0.33, "Sfx", "swing_heavy")
    return b


ALL = [hit1, hit2, hit3]

if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "save"
    for f in ALL:
        b = f()
        bad = clip_check(b)
        spans = {}
        for t, n in bad:
            spans.setdefault(n, []).append(t)
        gb = ground_check(b)
        print(b.name, "%.2fs" % b.end, "뚫림:", {n: (min(v), max(v), len(v)) for n, v in spans.items()} or "없음",
              "· 바닥:", (min(gb), max(gb), len(gb)) if gb else "없음")
        if mode == "preview":
            os.makedirs("/tmp/animprev", exist_ok=True)
            ts = sorted(set([0.0] + [k[0] for k in b.ch["ut"]]))
            preview([b], ts, "/tmp/animprev/%s.png" % b.name)
        elif mode == "save":
            b.save(OUT)
