# 도적 스킬 동작 9개 v5 (12-16) — 평타 v7·전사 v3 기준(핵심 자세 + 가속 곡선 + 멈칫 + 버팀)으로 다시
#   사용자: 「만들어 쭉, 웬만하면 한 번에 다 만든 후에 컨펌」(12-16)
#   v4(rogue_skills.py, 12-12)와 다른 점
#     ① 두 손 단검 가정 → 오른손 한 자루(평타 v7과 같음). 왼손은 비어 있어 표창·연막탄·수인·독 훑기를 맡는다
#     ② 시작·끝 = 한손 무기 자세(hold_1h = rogue_v7.GUARD) → 이동·평타와 이어짐
#     ③ 감고 멈칫(예비 동작이 보이게) → 빠른 통과 → 끝 자세 버팀 → 회수. 몸 전체(허리·골반·내딛는 발)가 칼을 따라감
#     ④ 회전·두 손 내려찍기 없음(전사와 안 겹치게)
#   온몸(full): 그림자 습격 · 다리 베기 · 칼날 폭풍 · 급소 찌르기 / 윗몸만: 독 바르기 · 표창 투척 · 연막탄 · 은신 · 그림자 분신(걸으면서 씀)
#   at(Anims.skill) = 아래 Hit/Fx 마커 시각. python3 tools/anim/rogue_skills_v5.py [check|preview [이름…]|save]
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from rig import Body, preview
from warrior_v2 import clip_check, ground_check
from rogue_v7 import GUARD, GUARD_LEGS, LAG

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
FPS = 60
UP_GUARD = GUARD  # 윗몸만 동작도 같은 자세에서 시작·끝


def hold(b, t, **over):
    """멈칫·버팀: 지금까지의 모든 채널을 그 자리에 고정하는 키(안 적은 채널이 다음 키 쪽으로 흘러가지 않게) + 조금 바꿀 것만 over"""
    for ch in list(b.ch):
        if ch not in over:
            b.key(t, "lin", **{ch: tuple(float(x) for x in b._sample(ch, t))})
    if over:
        b.key(t, "lin", **over)


def shadow():
    """그림자 습격(0.62초): 낮게 가라앉아 단검을 등 뒤로 감추고 멈칫(0.09~0.15 — 이때 서버가 등 뒤로 옮김) →
    솟구치며 단검을 머리 위로 거꾸로 치켜들었다가(0.20) 대상 등에 위에서 아래로 깊게 내리꽂음(타격 0.23), 무릎을 굽혀 버팀"""
    b = Body("r5_shadow", full=True, fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", **GUARD, **GUARD_LEGS)
    b.key(0.09, "out", pelvis=(0, -0.68, 0.25, 18, -14, 0), lfoot=(-0.1, 0, -0.35, 8, 0), rfoot=(0.14, 0, 0.45, -24, 0),
          ut=(-24, -22, -4), look=(0, 10), rhand=(0.62, -0.55, 0.72), blade=(0.25, -0.15, 0.96), lhand=(-0.35, -0.75, -0.75), lgrip=(0,))
    hold(b, 0.15, pelvis=(0, -0.7, 0.27, 19, -14, 0), ut=(-26, -24, -4), rhand=(0.62, -0.64, 0.75))
    b.key(0.20, "out", pelvis=(0, -0.18, -0.2, -4, 4, 0), lfoot=(-0.08, 0.1, -0.7, 6, 0), rfoot=(0.12, 0.05, 0.3, -16, 0),
          ut=(14, 8, 2), look=(0, -4), rhand=(0.35, 1.05, -0.05), blade=(0.05, -0.55, -0.83), lhand=(-0.55, 0.05, -0.75))
    b.key(0.215, "in", ut=(0, 10, 2), rhand=(0.25, 0.45, -0.85), blade=(0.0, -0.75, -0.66))
    b.key(0.23, "lin", pelvis=(0, -0.62, -0.6, -16, 10, 0), lfoot=(-0.08, 0, -1.2, 8, 0), rfoot=(0.14, 0.04, 0.3, -18, -8),
          ut=(-24, 12, 2), look=(0, -12), rhand=(0.12, -0.05, -1.25), blade=(-0.02, -0.55, -0.83), lhand=(-0.7, -0.45, 0.35))
    b.key(0.27, "out", ut=(-26, 12, 2), rhand=(0.12, -0.12, -1.22), pelvis=(0, -0.66, -0.62, -18, 10, 0))
    hold(b, 0.42, ut=(-25, 12, 2), rhand=(0.12, -0.1, -1.22), pelvis=(0, -0.64, -0.6, -17, 10, 0))
    b.key(0.52, "inout", lfoot=(-0.04, 0.12, -0.7, 4, 0))
    b.key(0.62, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.23, "Hit").mark(0.12, "Fx").mark(0.2, "Sfx", "swing")
    return b


def poison():
    """독 바르기(윗몸, 0.72초): 단검을 가슴 앞에 눕혀 들고(0.12) 잠깐 멈췄다가 왼손 손가락으로 날을 손잡이 → 끝까지 훑음(0.16~0.30) →
    손목을 꺾어 날을 아래로 탁 털어 냄(0.38). 마커 Fx 0.30"""
    b = Body("r5_poison", legs=False, fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", **UP_GUARD)
    b.key(0.12, "out", ut=(-8, 6, 0), look=(0, -20), rhand=(0.02, -0.32, -0.78), blade=(-0.95, 0.18, -0.22), lhand=(0.42, -0.28, -0.82), lelbow=(-0.6, -0.6, 0.4))
    hold(b, 0.16, lhand=(0.4, -0.27, -0.83))
    b.key(0.30, "inout", lhand=(-0.55, -0.22, -0.86), look=(0, -18), rhand=(0.02, -0.32, -0.78), blade=(-0.95, 0.18, -0.22))
    b.key(0.34, "out", ut=(-2, -6, 0), rhand=(0.45, -0.5, -0.75), blade=(-0.2, 0.5, -0.84))
    b.key(0.38, "in", ut=(4, -14, 0), look=(0, -6), rhand=(0.78, -0.8, -0.45), blade=(0.6, -0.35, -0.72), lhand=(-0.5, -0.72, -0.2))
    hold(b, 0.52, ut=(3, -12, 0), rhand=(0.76, -0.9, -0.42))
    b.key(0.72, "inout", **UP_GUARD, lelbow=(-0.5, -0.8, 0.45))
    b.mark(0.30, "Fx")
    return b


def shuriken():
    """표창 투척(윗몸, 0.55초): 단검은 오른손에 쥔 채 가슴 앞으로 당기고, 왼손이 오른 허리의 표창을 집어 허리를 오른쪽으로 감았다 멈칫(0.08~0.12) →
    허리를 풀며 왼손을 앞으로 부채꼴로 뿌림(놓음 0.16), 팔이 왼쪽 앞까지 따라 나가 버팀"""
    b = Body("r5_shuriken", legs=False, fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", **UP_GUARD)
    b.key(0.08, "out", ut=(-4, -42, -4), look=(16, 0), rhand=(0.15, -0.55, -0.35), blade=(-0.2, 0.75, -0.6), lhand=(0.95, -0.72, -0.15), lelbow=(-0.5, -0.8, 0.2))
    hold(b, 0.12, ut=(-5, -46, -4), lhand=(0.98, -0.74, -0.1))
    b.key(0.145, "in", ut=(-6, -10, 0), lhand=(0.45, -0.25, -1.05))
    b.key(0.16, "lin", ut=(-8, 18, 3), look=(-6, 0), lhand=(-0.25, -0.12, -1.3), lelbow=(-0.8, -0.4, 0.2))
    b.key(0.21, "out", ut=(-9, 30, 4), lhand=(-0.9, -0.2, -0.75))
    hold(b, 0.34, ut=(-8, 28, 4), lhand=(-0.88, -0.25, -0.72))
    b.key(0.55, "inout", **UP_GUARD, lelbow=(-0.5, -0.8, 0.45))
    b.mark(0.16, "Fx")
    return b


def smoke():
    """연막탄(윗몸, 0.6초): 왼손이 허리의 연막탄을 집어 귀 옆으로 치켜들고 멈칫(0.10~0.14) → 발 앞에 내리꽂음(0.18),
    고개를 숙이고 단검을 얼굴 앞에 세워 가림, 그대로 버팀"""
    b = Body("r5_smoke", legs=False, fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", **UP_GUARD)
    b.key(0.10, "out", ut=(10, 10, 4), look=(0, 8), lhand=(-0.45, 0.7, 0.25), lelbow=(-0.8, 0.1, 0.4), rhand=(0.3, -0.7, -0.5), blade=(0.15, 0.6, -0.78))
    hold(b, 0.14, ut=(11, 11, 4), lhand=(-0.46, 0.74, 0.3))
    b.key(0.165, "in", ut=(-10, 4, 0), lhand=(-0.2, 0.05, -0.85))
    b.key(0.18, "lin", ut=(-30, 0, 0), look=(0, -28), lhand=(0.05, -1.05, -0.75), lelbow=(-0.7, -0.3, 0.3),
          rhand=(-0.15, 0.1, -0.75), blade=(-0.35, 0.9, -0.25))
    b.key(0.24, "out", ut=(-28, 0, 0), lhand=(0.0, -0.95, -0.6))
    hold(b, 0.38, ut=(-26, 0, 0), look=(0, -24), rhand=(-0.14, 0.08, -0.74))
    b.key(0.60, "inout", **UP_GUARD, lelbow=(-0.5, -0.8, 0.45))
    b.mark(0.18, "Fx")
    return b


def stealth():
    """은신(윗몸, 0.6초): 왼팔을 바깥으로 크게 벌렸다가(0.10) 망토를 끌어 덮듯 얼굴 앞을 가로질러 감싸고(0.20 사라짐),
    몸을 앞으로 웅크린 채 단검은 가슴께에 거꾸로 붙임 — 0.40까지 버팀"""
    b = Body("r5_stealth", legs=False, fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", **UP_GUARD)
    b.key(0.10, "out", ut=(6, 18, 0), look=(-8, 4), lhand=(-0.85, 0.35, -0.35), lelbow=(-0.8, 0.1, 0.3), rhand=(0.35, -0.55, -0.5), blade=(0.1, -0.7, -0.7))
    hold(b, 0.14, lhand=(-0.88, 0.38, -0.3))
    b.key(0.20, "in", ut=(-20, -6, 0), look=(4, -18), lhand=(0.62, 0.32, -0.62), lelbow=(-0.8, -0.2, 0.2),
          rhand=(-0.05, -0.35, -0.55), blade=(-0.15, -0.55, 0.82))
    hold(b, 0.40, ut=(-22, -6, 0), look=(4, -20), lhand=(0.6, 0.3, -0.6))
    b.key(0.60, "inout", **UP_GUARD, lelbow=(-0.5, -0.8, 0.45))
    b.mark(0.20, "Fx")
    return b


def hamstring():
    """다리 베기(0.6초): 허리를 오른쪽으로 감아 단검을 오른 뒤 낮게 빼고 멈칫(0.07~0.10) → 미끄러지듯 앞으로 떨어지며 오른 무릎이
    땅에 닿을 만큼 낮게, 무릎 높이를 오른 → 왼으로 쓸어 벰(타격 0.13), 왼쪽 뒤까지 빼고 낮게 버팀"""
    b = Body("r5_hamstring", full=True, fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", **GUARD, **GUARD_LEGS)
    b.key(0.07, "out", pelvis=(0, -0.5, -0.1, 6, -26, 0), lfoot=(-0.1, 0, -0.65, 6, 0), rfoot=(0.15, 0, 0.35, -14, 0),
          ut=(4, -52, -6), look=(16, -12), rhand=(0.95, -0.72, 0.35), blade=(0.55, -0.32, 0.77), lhand=(-0.3, -0.45, -0.85))
    hold(b, 0.10, ut=(5, -55, -6), rhand=(0.97, -0.72, 0.4), pelvis=(0, -0.52, -0.08, 6, -28, 0))
    b.key(0.118, "in", ut=(-4, -18, 0), rhand=(0.75, -0.95, -0.7), blade=(0.7, -0.45, -0.55))
    b.key(0.13, "lin", pelvis=(0, -1.0, -0.65, 10, 0, 0), lfoot=(-0.12, 0, -1.1, 8, 0), rfoot=(0.15, 0.12, 0.55, -62, 0),
          ut=(-10, 10, 4), look=(-4, -18), rhand=(-0.05, -1.05, -1.15), blade=(-0.62, -0.35, -0.7), lhand=(-0.75, -0.35, 0.3))
    b.key(0.18, "out", ut=(-12, 36, 6), rhand=(-0.88, -0.95, -0.38), blade=(-0.82, -0.3, 0.48))
    hold(b, 0.36, pelvis=(0, -0.95, -0.62, 10, 4, 0), ut=(-11, 34, 6), rhand=(-0.86, -0.93, -0.38))
    b.key(0.48, "inout", lfoot=(-0.06, 0.12, -0.7, 4, 0), pelvis=(0, -0.45, -0.35, 4, 0, 0))
    b.key(0.60, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.13, "Hit").mark(0.1, "Sfx", "swing")
    return b


BLADES_FIRST, BLADES_STEP = 0.12, 0.13


def blades():
    """칼날 폭풍(1.12초): 돌지 않는다. 낮게 웅크린 채 허리를 좌우로 비틀며 높낮이를 바꿔 여섯 번 난도질 — 타격 0.12 + 0.13·i.
    매 타 「감음(타격 0.05초 전) → 통과」, 발을 번갈아 조금씩 내딛음. 여섯째는 크게 위에서 내리그음 → 낮게 버팀"""
    b = Body("r5_blades", full=True, fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", **GUARD, **GUARD_LEGS)
    seq = [  # (허리 비틀기, 감은 손, 통과 손, 높이)
        (-46, (0.9, 0.4, 0.2), (-0.8, -0.55, -0.75), 0.0),
        (44, (-0.9, -0.35, 0.05), (0.9, 0.35, -0.65), -0.15),
        (-36, (0.85, -0.65, 0.25), (-0.78, 0.25, -0.85), -0.25),
        (40, (-0.8, 0.45, 0.3), (0.8, -0.6, -0.8), -0.1),
        (-50, (0.95, 0.0, 0.25), (-0.88, -0.1, -0.65), -0.2),
        (0, (0.3, 1.05, 0.15), (-0.15, -0.55, -1.2), -0.35),
    ]
    for i, (yaw, h0, h1, low) in enumerate(seq):
        t = BLADES_FIRST + BLADES_STEP * i
        s = 1 if i % 2 == 0 else -1
        b.key(t - 0.05, "out", ut=(6, -yaw * 0.7, -5 * s), look=(yaw * 0.2, -4), rhand=h0, blade=(h0[0] * 0.95, 0.25, 0.55),
              pelvis=(0, -0.42 + low, -0.15, -6, -yaw * 0.35, 0),
              lfoot=(-0.15, 0, -0.55 - 0.1 * s, 6, 0), rfoot=(0.2, 0, 0.35 + 0.1 * s, -12, 0), lhand=(-0.75, -0.35, 0.6))
        b.key(t - 0.012, "in", ut=(-2, -yaw * 0.1, 0))
        b.key(t, "lin", ut=(-10, yaw, 5 * s), look=(-yaw * 0.3, -6), rhand=h1, blade=(h1[0] * 0.8, h1[1] * 0.4, -0.6),
              pelvis=(0, -0.5 + low, -0.28, -9, yaw * 0.35, 0))
    tl = BLADES_FIRST + BLADES_STEP * 5
    b.key(tl + 0.06, "out", ut=(-18, 0, 0), look=(0, -14), rhand=(-0.2, -0.55, -1.1), blade=(-0.35, -0.25, -0.9),
          pelvis=(0, -0.85, -0.35, -14, 0, 0), lfoot=(-0.12, 0, -0.9, 8, 0), rfoot=(0.18, 0.05, 0.45, -30, 0))
    hold(b, tl + 0.22, ut=(-17, 0, 0), rhand=(-0.2, -0.53, -1.1), pelvis=(0, -0.83, -0.35, -13, 0, 0))
    b.key(tl + 0.35, "inout", **GUARD, **GUARD_LEGS)
    b.mark(BLADES_FIRST, "Hit")
    return b


def clone():
    """그림자 분신(윗몸, 0.55초): 왼손 두 손가락을 얼굴 앞에 세워 수인을 맺고 멈칫(0.08~0.16, 분신이 남는 때 0.12) →
    몸을 뒤로 빼며 단검을 거꾸로 쥔 채 왼팔을 아래로 뿌림"""
    b = Body("r5_clone", legs=False, fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", **UP_GUARD)
    b.key(0.08, "out", ut=(-6, 12, 0), look=(-4, 4), lhand=(0.12, 0.28, -0.72), lelbow=(-0.8, -0.2, 0.2), rhand=(0.55, -0.7, 0.05), blade=(0.1, -0.6, 0.8))
    hold(b, 0.16, ut=(-7, 13, 0), lhand=(0.1, 0.3, -0.7))
    b.key(0.24, "out", ut=(12, -8, 0), look=(0, 6), lhand=(-0.75, -0.65, 0.1), lelbow=(-0.6, -0.6, 0.4), rhand=(0.62, -0.72, -0.25), blade=(0.2, -0.35, -0.92))
    hold(b, 0.36, ut=(11, -8, 0))
    b.key(0.55, "inout", **UP_GUARD, lelbow=(-0.5, -0.8, 0.45))
    b.mark(0.12, "Fx")
    return b


def vital():
    """급소 찌르기(0.82초): 뒤꿈치를 빼고 낮게 가라앉으며 허리를 오른쪽으로 깊게 감아 단검을 허리 뒤까지 당기고, 왼손은 앞으로 뻗어 겨눔 —
    기를 모으며 멈칫(0.14~0.27) → 폭발하듯 한 걸음 뛰어들며 앞으로 깊게 찌름(타격 0.31) → 몸을 쭉 뻗은 채 버팀"""
    b = Body("r5_vital", full=True, fps=FPS)
    b.lag.update(LAG)
    b.key(0.00, "lin", **GUARD, **GUARD_LEGS)
    b.key(0.14, "out", pelvis=(0, -0.5, 0.4, 6, -32, 0), lfoot=(-0.12, 0, -0.5, 6, 0), rfoot=(0.16, 0, 0.6, -18, -22),
          ut=(6, -48, -5), look=(18, -4), rhand=(0.8, -0.38, 0.9), blade=(0.22, 0.08, -0.97), lhand=(0.15, -0.22, -1.1), lelbow=(-0.7, -0.4, 0.3))
    hold(b, 0.27, pelvis=(0, -0.54, 0.43, 7, -34, 0), ut=(7, -51, -5), rhand=(0.82, -0.4, 0.95))
    b.key(0.29, "in", pelvis=(0, -0.45, -0.3, -8, -12, 0), ut=(-4, -20, 0), rhand=(0.6, -0.25, -0.35), blade=(0.02, 0.0, -1))
    b.key(0.31, "lin", pelvis=(0, -0.5, -1.15, -20, 10, 0), lfoot=(-0.12, 0, -1.7, 10, 0), rfoot=(0.18, 0, 0.38, -26, -8),
          ut=(-12, 18, 2), look=(-6, 2), rhand=(0.0, 0.0, -1.45), blade=(0, 0.02, -1), lhand=(-0.78, -0.5, 0.48))
    b.key(0.36, "out", ut=(-14, 20, 2), rhand=(0.0, -0.04, -1.42), pelvis=(0, -0.53, -1.18, -21, 10, 0))
    hold(b, 0.56, ut=(-13, 19, 2), rhand=(0.0, -0.04, -1.4), pelvis=(0, -0.51, -1.15, -20, 10, 0))
    b.key(0.68, "inout", lfoot=(-0.06, 0.12, -1.0, 6, 0), pelvis=(0, -0.35, -0.6, -8, 4, 0))
    b.key(0.82, "inout", **GUARD, **GUARD_LEGS)
    b.mark(0.31, "Hit", "heavy").mark(0.27, "Sfx", "swing_heavy")
    return b


ALL = {"r5_shadow": shadow, "r5_poison": poison, "r5_shuriken": shuriken, "r5_smoke": smoke, "r5_stealth": stealth,
       "r5_hamstring": hamstring, "r5_blades": blades, "r5_clone": clone, "r5_vital": vital}

if __name__ == "__main__":
    import json, kfs
    mode = sys.argv[1] if len(sys.argv) > 1 else "check"
    names = sys.argv[2:] or list(ALL)
    for nm in names:
        b = ALL[nm]()
        cd = clip_check(b)  # 칼날(장검 길이 기준)이 몸을 뚫는 순간
        gd = ground_check(b, tip_len=2.3)  # 단검 끝이 땅에 박히는 순간
        gs = ground_check(b, tip_len=3.9)  # 장검이면
        print(nm, "%.2fs" % b.end, "몸 뚫음:", (cd[0], cd[-1], len(cd)) if cd else "없음",
              "· 단검 땅:", (gd[0], gd[-1]) if gd else "없음", "· 장검 땅:", (gs[0], gs[-1]) if gs else "없음")
        if mode == "preview":
            os.makedirs("/tmp/animprev", exist_ok=True)
            ts = sorted(set([0.0] + [round(k[0], 3) for k in b.ch["ut"]]))
            if len(ts) > 10:
                ts = ts[:: max(1, len(ts) // 10)]
            preview([b], ts, "/tmp/animprev/%s.png" % nm)
        elif mode == "save":
            for a in b.tracks():
                json.dump(a, open(os.path.join(OUT, a["name"] + ".json"), "w"))
                open(os.path.join(OUT, a["name"] + ".rbxmx"), "w").write(kfs.to_rbxmx(a))
                print("  saved", a["name"])
