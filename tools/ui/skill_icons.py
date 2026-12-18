# 스킬 아이콘 전부 만들기 (12-18 밤, 사용자 「1안 좋다 — 싹 스킬 아이콘하고 장비 아이콘도」)
#   촬영: 게임 속 _G.IC.shoot(스킬마다 흰 화면 → 시전) 를 검은 방에서 녹화 → icon_cap.py 로 구간 나눔
#   여기: 스킬마다 (영상, 구간, 초) 한 장 → 자르기 → 틀 A → assets/ui/skills/<스킬id>.png (256) + 검수 시트
#   python3 tools/ui/skill_icons.py <영상 폴더> <출력 폴더>
import os, sys, importlib.util
import numpy as np, cv2
HERE = os.path.dirname(os.path.abspath(__file__))
def load(n):
    sp = importlib.util.spec_from_file_location(n, os.path.join(HERE, n + ".py")); m = importlib.util.module_from_spec(sp); sp.loader.exec_module(m); return m
s = load("skill_icon_shot"); cap = load("icon_cap")

# id: (영상, 구간(None=영상 처음부터 초), 초, 확대, [손으로 자르기 (가운데 x, y 비율, 한 변 = 화면 높이 ×, 밝기 배)])
PICKS = {
    # 전사
    "W_Charge": ("w1", 0, 0.36, 1.0, (0.27, 0.55, 0.95, 1.2)),
    "W_Taunt": ("w1", 1, 0.55, 1.0),
    "W_Bash": ("w1", 2, 0.42, 1.0),
    "W_Whirl": ("w1", 3, 0.30, 1.0),
    "W_Chain": ("w1", 4, 0.52, 1.0),
    "W_Block": ("w1", 5, 0.95, 1.0),
    "W_Quake": ("w1", 6, 0.80, 1.0),
    "W_Rally": ("w2", 0, 0.42, 1.0),
    "W_Unyield": ("w2", 1, 0.45, 1.0),
    # 마법사
    "M_Fireball": ("m2", None, 1.45, 1.0, (0.70, 0.62, 0.72, 1.0)),
    "M_FrostRing": ("m2", None, 4.30, 1.0),
    "M_Blink": ("m4", 0, 2.75, 1.0),
    "M_FireWall": ("m5", 2, 1.00, 1.0),
    "M_Chain": ("m2", None, 7.20, 1.0),
    "M_Gravity": ("m5", 1, 0.65, 1.0),
    "M_Shield": ("m4", 3, 1.05, 1.0),
    "M_Beam": ("m5", 0, 0.80, 1.0),
    "M_Meteor": ("m2", None, 9.80, 1.0, (0.53, 0.47, 0.98, 1.1)),
    # 궁수
    "A_Pierce": ("fb", None, 1.43, 1.0),
    "A_Rain": ("a1", 0, 1.95, 1.0),
    "A_Leap": ("a3", 0, 0.60, 1.0),
    "A_Frost": ("a1", 2, 0.72, 1.0),
    "A_Trap": ("a1", 3, 0.95, 1.0),
    "A_Scatter": ("a2", 1, 0.45, 1.0),
    "A_Mark": ("a2", 2, 0.60, 1.0),
    "A_Hawk": ("fb", None, 5.54, 1.0),
    "A_Storm": ("a2", 3, 2.85, 1.0),
    # 도적
    "R_Shadow": ("r1", 0, 0.36, 1.0, (0.3, 0.6, 0.85, 2.3)),
    "R_Poison": ("r1", 1, 0.36, 1.0, (0.5, 0.68, 0.75, 1.15)),
    "R_Shuriken": ("r3", 1, 0.40, 1.0, (0.70, 0.62, 0.62, 1.7)),
    "R_Smoke": ("r", None, 4.85, 1.0, (0.63, 0.74, 0.7, 1.15)),
    "R_Stealth": ("r2", 3, 0.30, 1.0, (0.5, 0.52, 0.8, 2.3)),
    "R_Hamstring": ("r1", 3, 0.50, 1.0, (0.6, 0.62, 0.9, 1.5)),
    "R_Blades": ("r1", 4, 0.68, 1.0, (0.5, 0.5, 1.0, 1.0)),
    "R_Clone": ("r2", 2, 0.30, 1.0),
    "R_Vital": ("r2", 0, 0.62, 1.0),
}
# 패시브 12개: 쓸 때 이펙트가 없어서 검은 방에 따로 꾸며 찍은 정지 사진(assets/ui/skills_src/<id>.jpg)
#   실루엣 + 그 스킬 색 테두리 + 상징 하나(게임 속 모델·상태 이펙트·파티클)
PASSIVE = {
    "W_IronSkin": (0.52, 0.5, 1.0, 1.0),     # 방패에 튕기는 강철 불꽃
    "W_Bloodlust": (0.5, 0.42, 0.95, 1.0),   # 피 기운이 빨려 드는 붉은 검
    "W_LastStand": (0.5, 0.42, 0.8, 1.1),   # 불타며 버티는 실루엣
    "M_Affinity": (0.43, 0.45, 0.85, 1.0),     # 불·얼음이 함께 붙은 허수아비
    "M_Overload": (0.5, 0.5, 1.0, 1.0),      # 지팡이에 넘치는 마력
    "M_SoulCycle": (0.53, 0.55, 0.95, 1.0),  # 몸을 도는 비전 구슬 고리
    "A_HawkEye": (0.5, 0.5, 0.8, 1.15),      # 활 너머 사냥 표식
    "A_Stride": (0.5, 0.56, 0.78, 1.5),       # 달리는 실루엣 + 바람 줄
    "A_Sniper": (0.47, 0.64, 0.62, 1.2),       # 먼 별을 겨눈 화살과 궤적
    "R_QuickHands": (0.66, 0.62, 0.72, 1.35),    # 빛나는 쌍단검 + 엇갈린 속도 줄
    "R_Opportunist": (0.53, 0.4, 0.9, 1.0),  # 기절·중독된 허수아비
    "R_Grave": (0.5, 0.52, 0.85, 1.25),         # 발밑에서 반짝이는 금빛
}
_seg = {}


def frame(vd, v, seg, t):
    path = os.path.join(vd, v + ".mp4")
    if seg is None:
        return s.grab(path, t)
    if path not in _seg:
        fps, small = cap.read_all(path)
        _seg[path] = (fps, cap.flashes(small))
    fps, fl = _seg[path]
    return cap.frame_at(path, fl[seg] + int(round(t * fps)))


def crop(f, zoom, man=None):
    if not man:
        return s.autocrop(f, zoom=zoom)
    h, w = f.shape[:2]; cx, cy, sd, gain = man
    side = int(min(h, sd * h)); x = int(np.clip(cx * w - side / 2, 0, w - side)); y = int(np.clip(cy * h - side / 2, 0, h - side))
    c = f[y:y + side, x:x + side]
    return cv2.convertScaleAbs(c, alpha=gain) if gain != 1 else c


if __name__ == "__main__":
    vd, od = sys.argv[1], sys.argv[2]
    only = sys.argv[3].split(",") if len(sys.argv) > 3 else None
    os.makedirs(od, exist_ok=True)
    for k, p in PICKS.items():
        if only and k not in only:
            continue
        f = frame(vd, p[0], p[1], p[2])
        ic = s.frame_A(crop(f, p[3], p[4] if len(p) > 4 else None))
        s.to_png(ic, os.path.join(od, k + ".png"))
    for k, man in PASSIVE.items():
        if only and k not in only:
            continue
        f = cv2.imread(os.path.join(HERE, "..", "..", "assets", "ui", "skills_src", k + ".jpg"))
        s.to_png(s.frame_A(crop(f, 1.0, man)), os.path.join(od, k + ".png"))
    print("ok")
