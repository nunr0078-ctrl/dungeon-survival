# 장비 아이콘 전부 만들기 (12-18 밤, 사용자 확정: G1 = 게임 3D 모델 꽉 차게 + 덧칠 · 무채색 바탕 · 강화 수치는 게임에서 글자로 오른쪽 아래)
#   찍기: 게임 속 _G.GearGrid({이름 8개}) — 무기 모델을 검은 화면에 4×2(칸 400px, x = 28 + 열×420, y = 2 + 줄×402)로 세워 screen_capture
#   여기: 칸마다 잘라 G1 마감 → assets/ui/gear/<종류>_<단계>.png (256)
#   python3 tools/ui/gear_icons.py <촬영 폴더(g1~g6.jpg)> <출력 폴더>
import os, sys, importlib.util
import numpy as np, cv2
HERE = os.path.dirname(os.path.abspath(__file__))
def load(n):
    sp = importlib.util.spec_from_file_location(n, os.path.join(HERE, n + ".py")); m = importlib.util.module_from_spec(sp); sp.loader.exec_module(m); return m
g = load("gear_icon_mock"); s = g.s

SHOTS = {
    "g1": ["sword_1", "sword_2", "sword_3", "sword_4", "sword_5", "sword_6", "mace_1", "mace_2"],
    "g2": ["mace_3", "mace_4", "mace_5", "mace_6", "spear_1", "spear_2"],
    "g3": ["spear_3", "spear_4", "spear_5", "spear_6", "dagger_1", "dagger_2", "dagger_3", "dagger_4"],
    "g4": ["dagger_5", "dagger_6", "bow_1", "bow_2", "bow_3", "bow_4", "bow_5", "bow_6"],
    "g5": ["staff_1", "staff_2", "staff_3", "staff_4", "staff_5", "staff_6", "shield_1", "shield_2"],
    "g6": ["shield_3", "shield_4", "shield_5", "shield_6"],
}

if __name__ == "__main__":
    srcd, od = sys.argv[1], sys.argv[2]
    os.makedirs(od, exist_ok=True)
    n = 0
    for shot, names in SHOTS.items():
        im = cv2.imread(os.path.join(srcd, shot + ".jpg"))
        for i, nm in enumerate(names):
            r, c = divmod(i, 4)
            x, y = 28 + c * 420, 2 + r * 402
            cell = im[y:y + 400, x:x + 400].copy()
            cell[cell.max(-1) < 14] = 0  # JPEG 잡티 정리
            rgb, a = g.g1(g.cut(cell), 440)
            s.to_png(g.compose(rgb, a, 1, 440, neutral=True), os.path.join(od, nm + ".png"))
            n += 1
    print("ok", n)
