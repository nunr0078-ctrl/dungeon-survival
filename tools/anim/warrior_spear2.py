# 전사 창 평타 2판 (12-16) — 사용자 「창도 한 손으로 들 거면 관우마냥 휘두르는 건 어떰」 → 확인: 「휘두르기 2 + 찌르기 마무리」
#   1타: 오른쪽 뒤로 길게 감았다 가슴 높이로 크게 휩쓸기(오른 → 왼)   2타: 되돌려 아래에서 위로 크게 걷어 올리기(왼 → 오른 위)
#   3타: 어깨 위로 넘어간 창을 옆구리로 끌어내려 겨눈 뒤 미끄러지며 깊게 찌르기(한 줄 꿰뚫기 — 판정도 3타만 좁고 길게)
#   기본판 = 방패 없음: 왼손이 자루 뒤쪽을 같이 쥔다(lgrip) → 두 손으로 휘두르는 언월도 느낌. 방패 든 판(_s)은 shield.py 가 왼팔만 바꿔 만든다(한 손 휘두르기)
#   1판(warrior_spear.py — 찌르기만)에서 배운 것: 끝 자세는 다음 타가 들어올 때(동작 시간 0.55초)까지 버틴다 · 당길 때 손목 40° 안쪽(팔꿈치를 뒤로)
#   시작·끝 = 창 드는 자세(loco_v2 hold_spear). python3 tools/anim/warrior_spear2.py [preview|check|save]
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from rig import Body, preview
from warrior_v2 import ground_check
from warrior_v3 import GUARD_LEGS
from shield import shaft_clip

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
FPS = 60
FWD, BACK = 4.95, 1.3  # 쥔 점에서 창끝 · 자루 끝까지
LAG = {"look": 0.04, "lhand": 0.0, "blade": 0.018}
EL0 = (0.5, -0.8, 0.45)
GUARD = dict(ut=(4, -12, 0), look=(0, 0), rhand=(0.3, -0.85, -0.25), blade=(0.1, 0.35, -0.93), relbow=EL0, lhand=(-0.45, -0.95, -0.25), lgrip=(0,))

END1 = dict(ut=(-10, 74, 9), look=(12, -2), rhand=(-0.8, -0.28, -0.8), blade=(-0.95, -0.05, 0.3), relbow=(0.2, -0.9, 0.4), lgrip=(1,),
            pelvis=(-0.05, -0.5, -0.95, -9, 34, 0), lfoot=(-0.06, 0, -1.45, 10, 0), rfoot=(0.14, 0.06, 0.35, 0, -38))
END2 = dict(ut=(10, -66, -8), look=(-10, 8), rhand=(0.95, 0.72, 0.1), blade=(0.5, 0.72, 0.48), relbow=(0.9, -0.2, 0.5), lgrip=(1,),
            pelvis=(0.05, -0.36, -1.1, 5, -30, 0), lfoot=(-0.06, 0.04, -1.5, 10, -24), rfoot=(0.25, 0, -1.2, -16, 0))


def sweep1():
    """1타 큰 휩쓸기: 창을 오른쪽 뒤로 길게 빼며 허리를 깊게 감고(0.15~0.20 멈칫) → 가슴 높이로 반 바퀴 크게 휩쓸며 왼발 내딛음 → 왼쪽 뒤까지 돌아가 버팀. 타격 0.25"""
    b = Body("ws2_basic1", fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", **GUARD, **GUARD_LEGS)
    b.key(0.07, "inout", lgrip=(1,))
    b.key(0.15, "out", ut=(6, -80, -7), look=(-8, 0), rhand=(1.25, -0.15, 0.3), blade=(0.45, 0.08, 0.89), relbow=(0.7, -0.5, 0.8), lgrip=(1,),
          pelvis=(0.08, -0.36, 0.3, 6, -36, 0), lfoot=(0, 0, -0.35, 12, 0), rfoot=(0.14, 0, 0.45, -32, 0))
    b.key(0.20, "lin", ut=(7, -86, -8), rhand=(1.25, -0.13, 0.36), blade=(0.4, 0.08, 0.91))
    b.key(0.23, "in", ut=(0, -36, -3), rhand=(1.25, -0.15, -0.35), blade=(0.85, 0.0, -0.5), relbow=(0.8, -0.6, 0.3))
    b.key(0.25, "lin", ut=(-5, 8, 2), look=(4, 0), rhand=(0.05, -0.2, -1.36), blade=(-0.08, -0.02, -1.0), relbow=EL0,
          pelvis=(0, -0.5, -0.8, -6, 8, 0), lfoot=(-0.04, 0, -1.4, 8, 0))
    b.key(0.28, "lin", ut=(-10, 60, 8), look=(12, -2), rhand=(-0.6, -0.22, -1.15), blade=(-0.6, -0.04, -0.8), relbow=(0.2, -0.9, 0.4),
          pelvis=(-0.05, -0.54, -0.92, -9, 30, 0), lfoot=(-0.06, 0, -1.45, 10, 0), rfoot=(0.13, 0.06, 0.32, 0, -34))
    b.key(0.34, "out", **END1)
    b.key(0.56, "lin", **END1)
    b.key(0.70, "inout", lfoot=(-0.02, 0.14, -0.8, 4, 0))
    b.key(0.86, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.25, "Hit").mark(0.2, "Sfx", "swing_heavy")
    return b


def sweep2():
    """2타 걷어 올리기: 1타 끝에서 더 낮게 웅크려 창을 왼 아래로 감고(0.13~0.18 멈칫) → 왼 아래에서 오른 위로 크게 걷어 올림, 오른발이 크게 나가고 창은 오른 어깨 위로 넘어감. 타격 0.23"""
    b = Body("ws2_basic2", fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", **END1)
    b.key(0.13, "out", ut=(-20, 84, 13), look=(10, -10), rhand=(-1.08, -0.5, 0.2), blade=(-0.78, -0.25, 0.57), relbow=(0.1, -0.9, 0.5), lgrip=(1,),
          pelvis=(-0.07, -0.66, -0.88, -14, 40, 0))
    b.key(0.18, "lin", ut=(-21, 87, 13), rhand=(-1.08, -0.52, 0.26), blade=(-0.75, -0.27, 0.6))
    b.key(0.21, "in", ut=(-9, 40, 4), rhand=(-0.7, -0.45, -0.95), blade=(-0.85, -0.3, -0.43), relbow=(0.3, -0.9, 0.3))
    b.key(0.23, "lin", ut=(-2, -4, -2), look=(0, 2), rhand=(0.15, -0.12, -1.38), blade=(0.2, 0.12, -0.97), relbow=EL0,
          pelvis=(0, -0.45, -1.0, -6, -4, 0), rfoot=(0.18, 0.2, -0.6, -6, -10))
    b.key(0.26, "lin", ut=(6, -46, -6), rhand=(0.95, 0.4, -0.7), blade=(0.85, 0.42, -0.3), relbow=(0.9, -0.4, 0.3))
    b.key(0.32, "out", **END2)
    b.key(0.56, "lin", **END2)
    b.key(0.70, "inout", lfoot=(-0.02, 0.14, -0.9, 4, 0))
    b.key(0.86, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.23, "Hit").mark(0.18, "Sfx", "swing_heavy")
    return b


def thrust3():
    """3타 꿰뚫기: 어깨 위의 창을 오른 옆구리로 끌어내려 겨누며 한 걸음 물러남(0.18~0.24 멈칫) → 왼발을 길게 미끄러뜨리며 온몸을 낮게 던져 깊게 찌르고 뻗은 채 버팀. 타격 0.30"""
    b = Body("ws2_basic3", fps=FPS)
    b.lag.update(LAG)
    b.lag["blade"] = 0.0
    b.key(0.00, "lin", **END2)
    b.key(0.09, "inout", ut=(12, -58, -7), rhand=(0.8, 0.3, 0.1), blade=(0.25, 0.45, -0.86), relbow=(0.8, 0.0, 0.8))
    b.key(0.18, "out", ut=(14, -48, -6), look=(6, 6), rhand=(0.52, -0.32, 0.08), blade=(0.05, -0.02, -1.0), relbow=(0.4, -0.2, 1.0), lgrip=(1,),
          pelvis=(0.02, -0.14, 0.3, 7, -26, 0), lfoot=(-0.02, 0.05, -0.4, 6, 0), rfoot=(0.16, 0, 0.7, -24, 0))
    b.key(0.24, "lin", ut=(15, -50, -6), rhand=(0.54, -0.3, 0.13))
    b.key(0.27, "in", ut=(0, -6, 0), rhand=(0.4, -0.25, -0.75), relbow=(0.45, -0.5, 0.6), pelvis=(0, -0.35, -0.6, -6, -6, 0), lfoot=(-0.06, 0, -1.4, 8, 0))
    b.key(0.30, "lin", ut=(-20, 28, 4), look=(-2, -8), rhand=(-0.02, -0.38, -1.42), blade=(0.0, -0.02, -1.0), relbow=EL0,
          pelvis=(0, -0.7, -1.55, -18, 18, 0), lfoot=(-0.1, 0, -2.1, 12, 0), rfoot=(0.18, 0, -0.1, -26, -10))
    b.key(0.35, "out", ut=(-22, 30, 4), rhand=(-0.02, -0.4, -1.46), pelvis=(0, -0.74, -1.62, -19, 18, 0))
    b.key(0.60, "lin", ut=(-18, 26, 3), rhand=(0.05, -0.42, -1.35), blade=(0.0, 0.02, -1.0),
          pelvis=(0, -0.68, -1.55, -17, 18, 0), lfoot=(-0.1, 0, -2.1, 12, 0), rfoot=(0.18, 0, -0.1, -26, -10))
    b.key(0.78, "inout", rfoot=(0.14, 0.14, -1.2, -8, 0), pelvis=(0, -0.42, -1.1, -8, 8, 0))
    b.key(0.96, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.30, "Hit", "heavy").mark(0.24, "Sfx", "swing_heavy")
    return b


ALL = [sweep1, sweep2, thrust3]

if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "save"
    from wrist_check import bend
    import numpy as np
    for f in ALL:
        b = f()
        gb = ground_check(b, tip_len=FWD)
        wr = max(x[1] for x in bend(b, list(np.arange(0, b.end, 1 / 60))))
        print(b.name, "%.2fs" % b.end, "뚫림:", shaft_clip(b, FWD, BACK) or "없음", "· 바닥:", (round(min(gb), 3), round(max(gb), 3), len(gb)) if gb else "없음", "· 손목 최대 %d°" % wr)
        if mode == "preview":
            os.makedirs("/tmp/animprev", exist_ok=True)
            ts = sorted(set([0.0] + [k[0] for k in b.ch["ut"]]))
            preview([b], ts, "/tmp/animprev/%s.png" % b.name)
        elif mode == "save":
            b.save(OUT)
