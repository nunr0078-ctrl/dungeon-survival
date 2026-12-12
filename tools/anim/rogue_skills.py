# 도적 스킬 동작 9개 (코드 방식, 12-12 밤 5단계). python3 tools/anim/rogue_skills.py [preview [이름…]]
#   두 손 단검(오른손 blade · 왼손 lblade). 전사보다 짧고 낮고 빠르게 — 「보이지 않다가 순간에 찌른다」
#   온몸(full): 그림자 습격 · 다리 베기 · 칼날 폭풍(반복) · 급소 찌르기
#   상체만:     독 바르기 · 표창 투척 · 연막탄 · 은신 · 그림자 분신 — 걸으면서도 쓰게
#   마커: Hit(타격) · Fx(이펙트를 낼 순간) — 시점은 Anims.skill 의 at 과 같게
import math, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from rig import Body, preview

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "anim")
Z5, Z6 = (0, 0, 0, 0, 0), (0, 0, 0, 0, 0, 0)
REST_UP = dict(ut=(0, 0, 0), look=(0, 0), rhand=(0.25, -1.05, -0.45), blade=(0.05, -0.2, -0.98), lhand=(-0.25, -1.05, -0.45), lblade=(-0.05, -0.2, -0.98))
REST_LEGS = dict(pelvis=Z6, lfoot=Z5, rfoot=Z5)

def shadow():
    """그림자 습격(0.5초): 낮게 웅크려 두 단검을 뒤로 숨겼다가(0.12 사라짐 — 서버가 등 뒤로 옮김) 나타나며 오른손으로 깊게 찌른다(0.18)."""
    b = Body("r_shadow", full=True)
    b.key(0.00, "lin", **REST_UP, **REST_LEGS)
    b.key(0.10, "out", pelvis=(0, -0.55, 0.15, 14, 0, 0), lfoot=(-0.1, 0, -0.2, 6, 0), rfoot=(0.12, 0, 0.35, -16, 0),
          ut=(22, -10, 0), look=(0, -6), rhand=(0.55, -0.75, 0.55), blade=(0.2, -0.3, 0.93), lhand=(-0.55, -0.75, 0.55), lblade=(-0.2, -0.3, 0.93))
    b.key(0.14, "in", pelvis=(0, -0.45, -0.4, -10, 8, 0), ut=(-6, 10, 0), rhand=(0.3, -0.2, -0.9), blade=(0, 0, -1))
    b.key(0.18, "lin", pelvis=(0, -0.4, -0.75, -16, 14, 0), lfoot=(-0.1, 0, -1.1, 8, 0), rfoot=(0.15, 0, 0.45, -18, -10),
          ut=(-10, 18, 2), look=(-6, 2), rhand=(0.05, 0.05, -1.4), blade=(-0.05, 0.05, -1), lhand=(-0.6, -0.5, 0.35), lblade=(-0.3, -0.2, 0.93))
    b.key(0.26, "out", ut=(-8, 16, 2), rhand=(0.05, 0.0, -1.35), blade=(-0.05, 0.02, -1))
    b.key(0.50, "inout", **REST_UP, **REST_LEGS)
    b.mark(0.18, "Hit").mark(0.12, "Fx")
    return b

def poison():
    """독 바르기(상체, 0.6초): 단검을 가슴 앞에 눕혀 들고 왼손 손가락으로 날을 손잡이 → 끝까지 훑은 뒤(0.25) 날을 아래로 털어 낸다. 한 손 무기."""
    b = Body("r_poison", legs=False)
    b.key(0.00, "lin", **REST_UP)
    b.key(0.12, "out", ut=(-6, 0, 0), look=(0, -18), rhand=(0.05, -0.35, -0.75), blade=(-0.95, 0.15, -0.25), lhand=(0.45, -0.3, -0.8), lelbow=(-0.6, -0.6, 0.4))
    b.key(0.25, "inout", lhand=(-0.5, -0.25, -0.85), look=(0, -16), rhand=(0.05, -0.35, -0.75), blade=(-0.95, 0.15, -0.25))
    b.key(0.34, "out", ut=(4, -10, 0), look=(0, -4), rhand=(0.75, -0.9, -0.45), blade=(0.3, -0.85, -0.4), lhand=(-0.5, -0.7, -0.2))
    b.key(0.60, "inout", **REST_UP, lelbow=(-0.5, -0.8, 0.45))
    b.mark(0.25, "Fx")
    return b

def shuriken():
    """표창 투척(상체, 0.45초): 오른손을 왼쪽 허리로 감았다가 가로로 채찍처럼 뿌린다(0.14 놓음). 왼손은 앞에서 겨눔."""
    b = Body("r_shuriken", legs=False)
    b.key(0.00, "lin", **REST_UP)
    b.key(0.08, "out", ut=(2, 34, 4), look=(-20, 0), rhand=(-0.85, -0.55, -0.35), blade=(-0.6, -0.3, 0.75), lhand=(-0.35, -0.2, -0.95), lblade=(0.1, 0.3, -0.95))
    b.key(0.12, "in", rhand=(-0.2, -0.15, -1.2), blade=(0.3, 0, -0.95))
    b.key(0.14, "lin", ut=(-2, -14, -3), look=(4, 0), rhand=(0.55, -0.05, -1.2), blade=(0.85, 0, -0.5))
    b.key(0.22, "out", ut=(-4, -30, -5), rhand=(1.15, -0.3, -0.45), blade=(0.8, -0.2, 0.55), lhand=(-0.55, -0.6, -0.4), lblade=(-0.1, 0.1, -0.99))
    b.key(0.45, "inout", **REST_UP)
    b.mark(0.14, "Fx")
    return b

def smoke():
    """연막탄(상체, 0.5초): 오른손을 귀 옆으로 들었다가 발밑으로 내리꽂아 던진다(0.16). 고개를 숙여 피함."""
    b = Body("r_smoke", legs=False)
    b.key(0.00, "lin", **REST_UP)
    b.key(0.09, "out", ut=(10, -8, 0), look=(0, 6), rhand=(0.55, 0.75, 0.25), blade=(0.3, 0.8, 0.5), lhand=(-0.5, -0.5, -0.55), lblade=(-0.1, 0.1, -0.99))
    b.key(0.13, "in", rhand=(0.45, 0.0, -0.95), blade=(0.2, -0.3, -0.93))
    b.key(0.16, "lin", ut=(-26, 0, 0), look=(0, -30), rhand=(0.3, -0.95, -0.8), blade=(0.1, -0.8, -0.6), lhand=(-0.6, -0.3, -0.5))
    b.key(0.26, "out", ut=(-20, 0, 0), look=(0, -24), rhand=(0.35, -0.9, -0.6), lhand=(-0.45, 0.2, -0.55), lblade=(0.2, 0.6, -0.75))
    b.key(0.50, "inout", **REST_UP)
    b.mark(0.16, "Fx")
    return b

def stealth():
    """은신(상체, 0.5초): 두 팔을 얼굴 앞에서 엇갈려 몸을 감추듯 웅크림(0.18 사라짐)."""
    b = Body("r_stealth", legs=False)
    b.key(0.00, "lin", **REST_UP)
    b.key(0.12, "out", ut=(18, 0, 0), look=(0, -18), rhand=(-0.25, 0.2, -0.75), blade=(-0.3, 0.8, 0.5), lhand=(0.25, 0.25, -0.75), lblade=(0.3, 0.8, 0.5))
    b.key(0.18, "lin", ut=(22, 0, 0), look=(0, -22), rhand=(-0.2, 0.15, -0.7), lhand=(0.2, 0.2, -0.7))
    b.key(0.32, "out", ut=(16, 0, 0), look=(0, -14))
    b.key(0.50, "inout", **REST_UP)
    b.mark(0.18, "Fx")
    return b

def hamstring():
    """다리 베기(0.45초): 한쪽 무릎을 꿇듯 낮게 떨어지며 오른손 단검으로 무릎 높이를 오른쪽 → 왼쪽으로 쓸어 벤다(0.12)."""
    b = Body("r_hamstring", full=True)
    b.key(0.00, "lin", **REST_UP, **REST_LEGS)
    b.key(0.07, "out", pelvis=(0, -0.55, -0.3, 6, -24, 0), lfoot=(-0.1, 0, -0.7, 6, 0), rfoot=(0.15, 0, 0.3, -12, 0),
          ut=(6, -34, -4), look=(10, -12), rhand=(0.95, -0.85, 0.2), blade=(0.6, -0.4, 0.7), lhand=(-0.45, -0.6, -0.55), lblade=(0.1, 0.1, -0.99))
    b.key(0.10, "in", rhand=(0.55, -1.0, -0.8), blade=(0.6, -0.5, -0.62))
    b.key(0.12, "lin", pelvis=(0, -0.95, -0.55, 10, 0, 0), lfoot=(-0.12, 0, -1.0, 8, 0), rfoot=(0.15, 0.1, 0.5, -60, 0),
          ut=(-6, 10, 4), look=(-4, -16), rhand=(-0.1, -1.05, -1.1), blade=(-0.6, -0.35, -0.72))
    b.key(0.17, "out", ut=(-10, 32, 6), rhand=(-0.85, -0.95, -0.4), blade=(-0.8, -0.3, 0.5))
    b.key(0.30, "lin", pelvis=(0, -0.9, -0.55, 10, 4, 0), rhand=(-0.8, -0.92, -0.4))
    b.key(0.45, "inout", **REST_UP, **REST_LEGS)
    b.mark(0.12, "Hit")
    return b

def blades():
    """칼날 폭풍(0.8초, 반복 아님): 제자리에서 낮게 웅크린 채 좌우로 몸을 비틀며 높낮이를 바꿔 여섯 번 난도질(0.065 + 0.13·i).
    12-12 밤 v4: 예전엔 두 팔 벌려 도는 동작 → 사용자 「회전하듯 베는 게 전사와 겹친다」 → 돌지 않고 비틀기만. 둘레의 「잔상이 베는」 이펙트가 범위를 보여 줌."""
    b = Body("r_blades", full=True)
    b.key(0.00, "lin", **REST_UP, **REST_LEGS)
    seq = [  # (윗몸 비틀기, 손 시작, 손 끝, 높이)
        (-40, (0.85, 0.35, 0.1), (-0.8, -0.5, -0.7), 0.0),
        (40, (-0.85, -0.3, 0.0), (0.85, 0.35, -0.6), -0.15),
        (-30, (0.8, -0.6, 0.2), (-0.75, 0.25, -0.8), -0.25),
        (35, (-0.7, 0.55, 0.1), (0.75, -0.55, -0.75), -0.1),
        (-45, (0.9, 0.0, 0.2), (-0.85, -0.1, -0.6), -0.2),
        (0, (0.3, 0.95, 0.1), (-0.2, -0.75, -1.1), -0.3),
    ]
    for i, (yaw, h0, h1, low) in enumerate(seq):
        t = 0.065 + 0.13 * i
        s = 1 if i % 2 == 0 else -1
        b.key(t - 0.05, "out", ut=(6, -yaw * 0.6, -4 * s), rhand=h0, blade=(h0[0] * 0.6, 0.4, 0.6),
              pelvis=(0, -0.45 + low, -0.15, -6, -yaw * 0.35, 0), lfoot=(-0.15, 0, -0.5, 6, 0), rfoot=(0.2, 0, 0.35, -12, 0),
              lhand=(-0.7, -0.3, 0.35))
        b.key(t, "lin", ut=(-8, yaw, 4 * s), look=(-yaw * 0.3, -6), rhand=h1, blade=(h1[0] * 0.8, h1[1] * 0.4, -0.6),
              pelvis=(0, -0.5 + low, -0.25, -8, yaw * 0.35, 0))
    b.key(0.80, "out", ut=(-14, 0, 0), rhand=(-0.2, -0.8, -1.0), blade=(-0.3, -0.6, -0.7), pelvis=(0, -0.8, -0.3, -12, 0, 0))
    b.key(1.05, "inout", **REST_UP, **REST_LEGS)
    b.mark(0.065, "Hit")
    return b

def clone():
    """그림자 분신(상체, 0.4초): 왼손을 얼굴 앞에 세워 수인을 맺고(0.1 분신이 남음) 단검을 거꾸로 쥔 채 물러서듯 몸을 뺀다. 한 손 무기."""
    b = Body("r_clone", legs=False)
    b.key(0.00, "lin", **REST_UP)
    b.key(0.08, "out", ut=(-4, 10, 0), look=(0, 4), lhand=(0.15, 0.25, -0.7), lelbow=(-0.8, -0.2, 0.2), rhand=(0.55, -0.7, 0.1), blade=(0.1, -0.95, 0.2))
    b.key(0.14, "lin", lhand=(0.12, 0.28, -0.68))
    b.key(0.24, "out", ut=(10, -6, 0), lhand=(-0.6, -0.6, 0.0), rhand=(0.6, -0.75, -0.2), blade=(0.2, -0.3, -0.93))
    b.key(0.40, "inout", **REST_UP, lelbow=(-0.5, -0.8, 0.45))
    b.mark(0.10, "Fx")
    return b

def vital():
    """급소 찌르기(0.6초): 오른손 단검을 뒤로 깊게 당겨 몸을 감았다가(준비가 보이게 느리게) 한 걸음 뛰어들며 앞으로 깊게 찌른다(0.24)."""
    b = Body("r_vital", full=True)
    b.key(0.00, "lin", **REST_UP, **REST_LEGS)
    b.key(0.16, "out", pelvis=(0, -0.35, 0.3, 4, -30, 0), lfoot=(-0.12, 0, -0.45, 6, 0), rfoot=(0.15, 0, 0.55, -16, -20),
          ut=(8, -40, -4), look=(16, -4), rhand=(0.75, -0.3, 0.85), blade=(0.2, 0.1, -0.97), lhand=(-0.2, -0.3, -1.0), lblade=(0.15, 0.2, -0.96))
    b.key(0.21, "in", pelvis=(0, -0.42, -0.35, -8, -10, 0), rhand=(0.55, -0.2, -0.3), blade=(0, 0, -1))
    b.key(0.24, "lin", pelvis=(0, -0.48, -1.05, -18, 10, 0), lfoot=(-0.12, 0, -1.55, 10, 0), rfoot=(0.18, 0, 0.35, -24, -8),
          ut=(-10, 16, 2), look=(-4, 2), rhand=(0.0, 0.0, -1.42), blade=(0, 0.02, -1), lhand=(-0.75, -0.5, 0.45), lblade=(-0.4, -0.3, 0.86))
    b.key(0.34, "out", ut=(-12, 18, 2), rhand=(0.0, -0.05, -1.38))
    b.key(0.46, "lin", pelvis=(0, -0.46, -1.0, -16, 10, 0))
    b.key(0.60, "inout", **REST_UP, **REST_LEGS)
    b.mark(0.24, "Hit", "heavy")
    return b

ALL = {"r_shadow": shadow, "r_poison": poison, "r_shuriken": shuriken, "r_smoke": smoke, "r_stealth": stealth,
       "r_hamstring": hamstring, "r_blades": blades, "r_clone": clone, "r_vital": vital}

if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "preview":
        os.makedirs("/tmp/animprev", exist_ok=True)
        for nm in sys.argv[2:] or list(ALL):
            b = ALL[nm]()
            preview([b], [round(b.end * k / 8, 3) for k in range(8)], "/tmp/animprev/%s.png" % nm)
            print(nm, "%.2fs" % b.end)
    else:
        for nm, f in ALL.items():
            f().save(OUT)
