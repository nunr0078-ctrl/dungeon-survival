# 전사 철퇴 평타 (12-16, 사용자 「무기마다 모션이 조금씩 다르게 자연스럽게 — 하나로 돌려쓰면 어색」)
#   무기 성격(Equipment.WEAPONS.mace): 「느리지만 넓게 휩쓸어 밀쳐 내고, 마무리 일격은 땅을 울린다」 · 공격 간격 ×1.15
#   장검(warrior_v3)과 다른 점: 감는 시간이 길고(무게를 싣는 예비 동작) · 휘두름이 낮고 넓게(허리 높이 수평) ·
#     휘두른 뒤 머리 무게에 끌려 몸이 한 발 더 돌아감(관성) · 마무리는 머리 위로 들어 한 발 내딛으며 땅을 내리찍음(slam)
#   끝 자세 = 한손 무기 자세(GUARD) → 이동과 이어짐. python3 tools/anim/warrior_mace.py [preview|check|save]
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from rig import Body, preview
from warrior_v2 import clip_check, ground_check
from warrior_v3 import GUARD, GUARD_LEGS

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
FPS = 60
LAG = {"look": 0.04, "lhand": 0.04, "blade": 0.022}  # 철퇴 머리가 손보다 늦게 따라옴(무게)

END1 = dict(ut=(-12, 78, 12), look=(14, -2), rhand=(-1.05, -0.35, 0.05), blade=(-0.85, -0.25, 0.48), lhand=(-0.7, -0.7, 0.45), lgrip=(0,),
            pelvis=(-0.06, -0.55, -0.95, -10, 36, 0), lfoot=(-0.06, 0, -1.45, 10, 0), rfoot=(0.14, 0.06, 0.35, 0, -40))
END2 = dict(ut=(10, -74, -10), look=(-14, 6), rhand=(1.05, 0.55, 0.2), blade=(0.6, 0.6, 0.5), lhand=(-0.75, -0.55, 0.4), lgrip=(0,),
            pelvis=(0.06, -0.42, -1.1, 4, -36, 0), lfoot=(-0.06, 0.04, -1.5, 10, -26), rfoot=(0.25, 0, -1.2, -16, 0))


def hit1():
    """1타 수평 휩쓸기: 오른쪽 뒤로 허리를 깊게 감고 무게를 뒷발에(0.16~0.22 멈칫) → 허리 높이로 넓게 휩쓸며 왼발 내딛음 → 머리 무게에 끌려 한 발 더 돎. 타격 0.27"""
    b = Body("wm_basic1", fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", **GUARD, **GUARD_LEGS)
    b.key(0.16, "out", ut=(6, -82, -8), look=(-8, -2), rhand=(0.95, 0.05, 0.65), blade=(0.55, 0.05, 0.83), lhand=(-0.35, -0.2, -1.0),
          pelvis=(0.08, -0.4, 0.32, 6, -38, 0), lfoot=(0, 0, -0.35, 12, 0), rfoot=(0.14, 0, 0.45, -32, 0))
    b.key(0.22, "lin", ut=(7, -88, -9), rhand=(0.96, 0.08, 0.72), blade=(0.52, 0.06, 0.85))
    b.key(0.25, "in", ut=(0, -35, -3), rhand=(0.95, -0.15, -0.7), blade=(0.95, -0.05, -0.3), lhand=(-0.5, -0.5, -0.5))
    b.key(0.27, "lin", ut=(-6, 10, 3), look=(4, 0), rhand=(0.0, -0.22, -1.38), blade=(-0.1, -0.08, -0.99),
          pelvis=(0, -0.52, -0.8, -6, 8, 0), lfoot=(-0.04, 0, -1.4, 8, 0))
    b.key(0.30, "lin", ut=(-11, 62, 10), look=(12, -2), rhand=(-0.98, -0.3, -0.55), blade=(-0.95, -0.2, -0.2), lhand=(-0.7, -0.75, 0.4),
          pelvis=(-0.05, -0.56, -0.92, -9, 30, 0), lfoot=(-0.06, 0, -1.45, 10, 0), rfoot=(0.13, 0.06, 0.32, 0, -34))
    b.key(0.36, "out", **END1)  # 관성으로 더 돎
    b.key(0.52, "lin", ut=(-10, 72, 11), rhand=(-1.0, -0.38, 0.0), blade=(-0.85, -0.28, 0.45), pelvis=(-0.05, -0.52, -0.92, -9, 33, 0))
    b.key(0.66, "inout", lfoot=(-0.02, 0.14, -0.8, 4, 0))
    b.key(0.82, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.27, "Hit").mark(0.22, "Sfx", "swing_heavy")
    return b


def hit2():
    """2타 되감아 올려치기: 1타 끝에서 낮게 웅크려 감은 채(멈칫) → 왼 아래에서 오른 위로 크게 퍼 올림, 오른발 크게 나감. 타격 0.24"""
    b = Body("wm_basic2", fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", **END1)
    b.key(0.15, "out", ut=(-22, 84, 14), look=(10, -10), rhand=(-1.1, -0.5, 0.25), blade=(-0.75, -0.28, 0.6), lhand=(-0.4, -0.4, -0.9),
          pelvis=(-0.07, -0.68, -0.85, -15, 40, 0))
    b.key(0.20, "lin", ut=(-23, 86, 14), rhand=(-1.1, -0.52, 0.3))
    b.key(0.225, "in", ut=(-10, 40, 4), rhand=(-0.65, -0.55, -0.95), blade=(-0.75, -0.45, -0.5))
    b.key(0.24, "lin", ut=(-2, -4, -2), look=(0, 2), rhand=(0.2, -0.1, -1.38), blade=(0.3, 0.25, -0.92), lhand=(-0.55, -0.65, 0.3),
          pelvis=(0, -0.45, -1.0, -6, -4, 0), rfoot=(0.18, 0.2, -0.6, -6, -10))
    b.key(0.27, "lin", ut=(6, -48, -6), rhand=(0.95, 0.45, -0.7), blade=(0.8, 0.5, -0.3))
    b.key(0.33, "out", **END2)
    b.key(0.50, "lin", ut=(8, -68, -9), rhand=(1.0, 0.5, 0.2), blade=(0.6, 0.6, 0.5), pelvis=(0.05, -0.42, -1.05, 4, -33, 0))
    b.key(0.64, "inout", lfoot=(-0.02, 0.14, -0.9, 4, 0))
    b.key(0.80, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.24, "Hit").mark(0.2, "Sfx", "swing_heavy")
    return b


def hit3():
    """3타 땅 내려찍기(방패 없으면 두 손으로 — 12-16): 철퇴를 머리 위 뒤로 크게 들어 몸을 젖힘(0.24~0.30 멈칫) → 한 발 깊게 내딛으며 앞 땅을 내리찍고 낮게 버팀(충격). 타격 0.36"""
    b = Body("wm_basic3", fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", **END2)
    b.key(0.14, "out", ut=(18, -20, -4), look=(0, 10), rhand=(0.55, 0.95, 0.55), blade=(0.15, 0.35, 0.92), lhand=(-0.6, 0.0, -0.6), lgrip=(1,),
          pelvis=(0.02, -0.2, -0.5, 8, -12, 0), lfoot=(-0.04, 0, -0.7, 8, 0), rfoot=(0.15, 0, 0.1, -16, 0))
    b.key(0.24, "out", ut=(28, -10, -2), look=(0, 16), rhand=(0.35, 1.25, 0.7), blade=(-0.05, 0.1, 0.99), lhand=(-0.75, 0.3, -0.45),
          pelvis=(0.0, -0.08, -0.6, 12, -6, 0))
    b.key(0.30, "lin", ut=(30, -9, -2), rhand=(0.33, 1.28, 0.74), blade=(-0.05, 0.05, 1.0))
    b.key(0.33, "in", ut=(6, -4, 0), rhand=(0.2, 0.9, -0.85), blade=(0.0, 0.8, -0.6), pelvis=(0, -0.3, -1.2, -4, -2, 0),
          lfoot=(-0.08, 0, -1.8, 10, 0))
    b.key(0.36, "lin", ut=(-32, 2, 0), look=(0, -20), rhand=(0.0, -0.45, -1.15), blade=(0.0, -0.16, -0.99), lhand=(-0.8, -0.5, 0.3),
          pelvis=(0, -0.78, -1.35, -20, 0, 0), lfoot=(-0.1, 0, -1.95, 12, 0), rfoot=(0.2, 0, -0.1, -26, 0))
    b.key(0.40, "out", ut=(-35, 2, 0), rhand=(0.0, -0.52, -1.1), pelvis=(0, -0.84, -1.38, -22, 0, 0))
    b.key(0.62, "lin", ut=(-30, 2, 0), look=(0, -16), rhand=(0.0, -0.5, -1.1), blade=(0.0, -0.15, -0.99), lgrip=(1,),
          pelvis=(0, -0.8, -1.35, -20, 0, 0), lfoot=(-0.1, 0, -1.95, 12, 0), rfoot=(0.2, 0, -0.1, -26, 0))
    b.key(0.80, "inout", lfoot=(-0.06, 0.15, -1.0, 6, 0), pelvis=(0, -0.45, -0.7, -8, -4, 0), lgrip=(0,))
    b.key(0.98, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.36, "Hit", "heavy").mark(0.3, "Sfx", "swing_heavy")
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
        gb = ground_check(b, tip_len=3.2)
        print(b.name, "%.2fs" % b.end, "뚫림:", {n: (round(min(v), 3), round(max(v), 3), len(v)) for n, v in spans.items()} or "없음",
              "· 바닥:", (round(min(gb), 3), round(max(gb), 3), len(gb)) if gb else "없음")
        if mode == "preview":
            os.makedirs("/tmp/animprev", exist_ok=True)
            ts = sorted(set([0.0] + [k[0] for k in b.ch["ut"]]))
            preview([b], ts, "/tmp/animprev/%s.png" % b.name)
        elif mode == "save":
            b.save(OUT)
