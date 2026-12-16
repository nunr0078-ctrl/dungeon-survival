# 전사 창 평타 (12-16, 사용자 「무기마다 모션이 조금씩 다르게 자연스럽게」)
#   무기 성격(Equipment.WEAPONS.spear): 「멀리 찔러 한 줄의 적을 꿰뚫는다」 · 판정 = 좁고 긴 찌르기(Combat.WEAPON_BASIC.spear half 18°)
#   그래서 세 타 모두 찌르기지만 결을 다르게: ① 짧게 빠른 잽 ② 두 손으로 몸통을 비틀어 밀어 넣는 찌르기 ③ 크게 물러섰다 미끄러져 들어가는 깊은 돌진 찌르기
#   창은 오른손이 앞, 왼손이 뒤 자루(lgrip). 창날은 늘 앞을 보고, 손만 당겼다 뻗는다 — 휘두르지 않음(검·철퇴와 안 겹치게)
#   시작·끝 = 창 드는 자세(loco_v2 hold_spear). python3 tools/anim/warrior_spear.py [preview|check|save]
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from rig import Body, preview
from warrior_v2 import clip_check, ground_check
from warrior_v3 import GUARD_LEGS

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
FPS = 60
LAG = {"look": 0.035, "lhand": 0.0, "blade": 0.0}
GUARD = dict(ut=(4, -12, 0), look=(0, 0), rhand=(0.3, -0.85, -0.25), blade=(0.1, 0.35, -0.93), relbow=(0.5, -0.8, 0.45), lhand=(-0.45, -0.95, -0.25), lgrip=(0,))
EL0 = (0.5, -0.8, 0.45)  # 팔꿈치 기본(바깥 아래)
EL_BACK = (0.3, -0.25, 1.0)  # 당길 때: 팔꿈치를 뒤로 빼 아래팔이 창과 나란히(손목이 크게 꺾이면 동작 사이 섞일 때 창이 들림 — 12-16 검수)

# 찌르고 뻗은 끝 자세
END1 = dict(ut=(-6, 18, 2), look=(-2, -2), rhand=(0.02, -0.3, -1.38), blade=(0.0, 0.06, -1.0), relbow=EL0, lgrip=(1,),
            pelvis=(0, -0.3, -0.7, -6, 12, 0), lfoot=(-0.04, 0, -1.1, 8, 0), rfoot=(0.08, 0.04, 0.2, -10, -14))
END2 = dict(ut=(-10, 34, 4), look=(-4, -4), rhand=(-0.05, -0.2, -1.4), blade=(-0.02, 0.1, -0.99), relbow=EL0, lgrip=(1,),
            pelvis=(0, -0.48, -1.1, -12, 22, 0), lfoot=(-0.06, 0, -1.55, 10, 0), rfoot=(0.12, 0.04, 0.15, -18, -20))


def back_to_guard(b, t_hold, t_end, hold, step=None):
    b.key(t_hold, "lin", **hold)
    if step:
        b.key((t_hold + t_end) / 2, "inout", **step)
    b.key(t_end, "inout", **GUARD, **GUARD_LEGS)


def jab():
    """1타 잽: 창을 허리로 짧게 당기며 오른 어깨를 뒤로(0.08~0.11 멈칫) → 왼발 반 걸음, 두 손으로 곧게 찔러 뻗음. 타격 0.15"""
    b = Body("ws_basic1", fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", **GUARD, **GUARD_LEGS)
    b.key(0.06, "inout", lgrip=(1,))
    b.key(0.08, "out", ut=(8, -34, -3), look=(4, 0), rhand=(0.45, -0.58, 0.02), blade=(0.06, 0.1, -0.99), relbow=EL_BACK, lgrip=(1,),
          pelvis=(0, -0.22, 0.12, 2, -20, 0), lfoot=(0, 0.08, -0.4, 6, 0), rfoot=(0.1, 0, 0.35, -16, 0))
    b.key(0.11, "lin", ut=(9, -37, -3), rhand=(0.46, -0.6, 0.06))
    b.key(0.15, "in", **END1)
    b.key(0.18, "out", rhand=(0.02, -0.3, -1.42))
    back_to_guard(b, 0.42, 0.66, END1, dict(lfoot=(-0.02, 0.1, -0.6, 4, 0)))
    b.mark(0.15, "Hit").mark(0.12, "Sfx", "swing")
    return b


def drive():
    """2타 밀어 넣기: 잽 끝에서 창을 오른 옆구리 뒤로 깊게 당겨 허리를 감고 낮게(멈칫) → 허리를 확 돌리며 오른발을 끌어 붙이고 두 손으로 밀어 넣음. 타격 0.17"""
    b = Body("ws_basic2", fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", **END1)
    b.key(0.09, "out", ut=(10, -52, -6), look=(8, -2), rhand=(0.5, -0.52, 0.08), blade=(0.08, 0.05, -1.0), relbow=EL_BACK, lgrip=(1,),
          pelvis=(0.04, -0.42, -0.5, -2, -30, 0), lfoot=(-0.04, 0, -1.0, 8, 0), rfoot=(0.15, 0, 0.45, -20, 0))
    b.key(0.13, "lin", ut=(11, -56, -6), rhand=(0.52, -0.54, 0.12))
    b.key(0.17, "in", **END2)
    b.key(0.21, "out", ut=(-12, 38, 5), rhand=(-0.06, -0.2, -1.44))
    back_to_guard(b, 0.45, 0.70, END2, dict(rfoot=(0.1, 0.12, -0.4, -8, 0)))
    b.mark(0.17, "Hit").mark(0.13, "Sfx", "swing")
    return b


def lunge():
    """3타 돌진 찌르기: 한 걸음 물러서며 창을 머리 옆 높이로 끌어올려 몸을 젖힘(0.16~0.22 멈칫) → 왼발을 길게 미끄러뜨리며 온몸을 낮게 던져 깊게 찌름, 뻗은 채 버팀. 타격 0.28"""
    b = Body("ws_basic3", fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", **END2)
    b.key(0.16, "out", ut=(16, -46, -6), look=(6, 8), rhand=(0.55, 0.1, 0.05), blade=(0.05, -0.05, -1.0), relbow=(0.6, 0.0, 1.0), lgrip=(1,),
          pelvis=(0.02, -0.1, 0.35, 8, -26, 0), lfoot=(-0.02, 0.05, -0.35, 6, 0), rfoot=(0.16, 0, 0.75, -24, 0))
    b.key(0.22, "lin", ut=(17, -48, -6), rhand=(0.57, 0.12, 0.1))
    b.key(0.25, "in", ut=(0, -6, 0), rhand=(0.4, -0.2, -0.75), relbow=(0.45, -0.5, 0.6), pelvis=(0, -0.35, -0.6, -6, -6, 0), lfoot=(-0.06, 0, -1.4, 8, 0))
    b.key(0.28, "lin", ut=(-20, 28, 4), look=(-2, -8), rhand=(-0.02, -0.38, -1.42), blade=(0.0, -0.02, -1.0), relbow=EL0,
          pelvis=(0, -0.7, -1.55, -18, 18, 0), lfoot=(-0.1, 0, -2.1, 12, 0), rfoot=(0.18, 0, -0.1, -26, -10))
    b.key(0.33, "out", ut=(-22, 30, 4), rhand=(-0.02, -0.4, -1.46), pelvis=(0, -0.74, -1.62, -19, 18, 0))
    b.key(0.55, "lin", ut=(-18, 26, 3), rhand=(0.05, -0.42, -1.35), blade=(0.0, 0.02, -1.0),
          pelvis=(0, -0.68, -1.55, -17, 18, 0), lfoot=(-0.1, 0, -2.1, 12, 0), rfoot=(0.18, 0, -0.1, -26, -10))
    b.key(0.72, "inout", rfoot=(0.14, 0.14, -1.2, -8, 0), pelvis=(0, -0.42, -1.1, -8, 8, 0))
    b.key(0.90, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.28, "Hit", "heavy").mark(0.22, "Sfx", "swing_heavy")
    return b


ALL = [jab, drive, lunge]

if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "save"
    for f in ALL:
        b = f()
        bad = clip_check(b)
        spans = {}
        for t, n in bad:
            spans.setdefault(n, []).append(t)
        gb = ground_check(b, tip_len=4.9)
        print(b.name, "%.2fs" % b.end, "뚫림:", {n: (round(min(v), 3), round(max(v), 3), len(v)) for n, v in spans.items()} or "없음",
              "· 바닥:", (round(min(gb), 3), round(max(gb), 3), len(gb)) if gb else "없음")
        if mode == "preview":
            os.makedirs("/tmp/animprev", exist_ok=True)
            ts = sorted(set([0.0] + [k[0] for k in b.ch["ut"]]))
            preview([b], ts, "/tmp/animprev/%s.png" % b.name)
        elif mode == "save":
            b.save(OUT)
