# 4층 소품 그림 다시 칠하기(12-25). 구워 둔 그림(floor4_paint 출력)을 자리에 맞는 빛깔로 → Floor2Props.SKIN 의 「물들임.모형」
#   python3 tools/skin_f4.py <floor4_paint 출력 폴더> <출력 폴더> pale|garden|tone
#   pale = 7~9단계 하얀 석실의 문 · 계단(푸른 돌 → 하얀 돌)
#   garden = 뒤집힌 정원: 뜰 · 회랑 · 판돌은 자리 그림 19 의 흰 돌, 아치 · 분수 · 벤치 · 산울타리 받침은 소품 시안의 연보라 돌(볕에서 어둡지 않게만), 풀포기 · 나무는 시안 밝기로
#   tone = 자리 그림과 재어 어긋난 것(그림이 구워진 모형은 부품 Color 로 안 물들어 그림을 바꿔야 함): 라르카즈 돌 → 벽돌 통로의 어두운 갈색 · 얼음 → 흐린 회청 · 하얀 석실 기둥 → 누런 기 빼기 · 바닥 문양과 운명의 바퀴 → 바닥과 같은 밝기
import sys, os
import cv2, numpy as np
SRC, OUT, WHAT = sys.argv[1:4]; os.makedirs(OUT, exist_ok=True); F = np.float32
def load(n):
    lb = cv2.cvtColor(cv2.imread(f"{SRC}/tex/T_{n}.jpg").astype(F) / 255, cv2.COLOR_BGR2LAB); return lb[:, :, 0], lb[:, :, 1], lb[:, :, 2]
def save(tag, n, L, a, b):
    out = np.clip(cv2.cvtColor(np.dstack([L, a, b]).astype(F), cv2.COLOR_LAB2BGR), 0, 1); cv2.imwrite(f"{OUT}/{tag}_{n}.png", (out * 255 + .5).astype(np.uint8)); print(n, "가운데 밝기 %.0f" % float(np.median(L)))
if WHAT == "pale":
    for n in ("DoorFrame", "KeyCourage", "KeyWisdom", "KeyEndurance", "KeyFate", "DoorLeafL", "DoorLeafR", "BackDoor", "StairFlight"):
        L, a, b = load(n); m = float(np.median(L[L > 10])); rust = np.clip((a * .5 + b - 10) / 14, 0, 1)  # 녹슨 쇠는 그대로
        L2 = np.clip((64 if not n.startswith("DoorLeaf") else 57) + (L - m) * 1.45, 6, 94)
        save("f4p", n, L2 * (1 - rust) + L * 1.15 * rust, a * .35 * (1 - rust) + a * rust, (b * .3 + 5.5) * (1 - rust) + b * rust)
elif WHAT == "tone":
    LAR = (.80, .76, .72); WHT = (.99, 1.03, 1.13)
    TONE = dict(FloorSeal=(.88, .92, .94), TorchPier=LAR, HallArch=LAR, BrickRib=LAR, HiddenFrame=(.86, .80, .76), BossFrame=(.86, .80, .78), CircleStone=(.72, .66, .62), GemAltar=(.74, .68, .64), CaveShell=(.66, .66, .62),
                PaleColumn=WHT, WingWall=(.93, .98, 1.12), WingPanel=(.93, .98, 1.12), FateRing=(.70, .69, .78), FateSpokes=(.66, .65, .76),
                ArenaPost=(1.0, 1.02, 1.12), ArenaCap=(1.0, 1.02, 1.12), ArenaGate=(1.0, 1.02, 1.12), MazePost=(.61, .71, .73), Stand=(1.0, 1.0, .88), StandStep=(1.0, 1.0, .88), StandArch=(1.0, 1.0, .88), ExitArch=(.92, 1.02, .92), ArrowHoles=(.72, .84, .78))  # 투기장 모서리 돌이 벽보다 누렇던 것 · 미로 기둥은 벽돌과 한 빛깔로
    def mul(tag, n, k, soft=1.0):
        im = cv2.imread(f"{SRC}/tex/T_{n}.jpg").astype(F)
        if soft < 1: g = im.mean(2, keepdims=True); m = float(np.median(g[g > 14])); im = im * np.where(g > m, (m + (g - m) * soft) / np.maximum(g, 1), 1)  # 밝은 긁힘 자국을 눌러 줌
        out = np.clip(im * F(k[::-1]), 0, 255); cv2.imwrite(f"{OUT}/{tag}_{n}.png", out.astype(np.uint8)); q = out.reshape(-1, 3); q = q[q.mean(1) > 10].mean(0)[::-1]; print(tag, n, "(%d,%d,%d)" % tuple(q))
    for n, k in TONE.items(): mul("f4t", n, k, .45 if n == "CaveShell" else 1)
    im = cv2.imread(f"{SRC}/tex/T_AxeSlot.jpg").astype(F); L, a, b = load("AxeSlot"); rust = np.clip((a * .5 + b - 5) / 8, 0, 1)[:, :, None]; cv2.imwrite(f"{OUT}/f4t_AxeSlot.png", np.clip(im * F((.75, .71, .61)) * (1 - rust) + im * .85 * rust, 0, 255).astype(np.uint8))  # 도끼 홈: 돌만 벽돌 빛깔로, 녹슨 쇠테는 그대로
    mul("f4l", "FloorSeal", (.56, .50, .46))  # 라르카즈 보스방 바닥 문양
    for n in ("StatueSitL", "StatueStandL"):  # 투기장 관중 석상: 트리포가 준 푸른 잿빛 → 시안의 누런 돌(그림은 floor4_statues.fbx 에서 뽑아 tex/T_<이름>.jpg 로 둠)
        L, a, b = load(n); m = float(np.median(L)); save("f4t", n, np.clip(43 + (L - m) * 1.35, 6, 90), a * .25 + 2.2, b * .3 + 10.5)
    for n, k in dict(IceDoor=.78, Icicles=.86, IceSpikesB=.86, IceSpikes=.86, PillarFrost=.88, FrozenMan=.84).items(): L, a, b = load(n); save("f4t", n, L * k, a * .68, b * .72)  # 얼음: 하늘빛을 옅게, 덜 희게
else:
    s = lambda x: np.clip(x, 0, 1)
    for n, moss in dict(TerraceRim=.3, TerraceUnder=.3, GardenSlab=.35, Arcade=1, InvFountain=1, FlowerArch=1, VineBench=1, StepIsle=1).items():
        mauve = n in ("InvFountain", "FlowerArch", "VineBench"); grey = n == "StepIsle"; k, sa, sb = (55, 5, -3.5) if mauve else (47, 1, -1) if grey else (61, 1.6, 6)
        L, a, b = load(n); green = s((-a - 4) / 5); pink = s((np.hypot(a, b) - 12) / 6) * (a > 2); brown = s((b - 14) / 8) * (1 - green)
        stone = (1 - green) * (1 - pink) * (1 - brown); m = float(np.median(L[(stone > .8) & (L > 12)])); up = np.clip(k + (L - m) * (1 if mauve or grey else .82), 10, 90); dark = s((L - 3) / 8)
        up = up * dark + L * (1 - dark)  # 안 보이는 새까만 면은 그대로
        gL = np.minimum(L * 1.3 + 7, 78)
        L2 = up * stone + gL * green * moss + (up * .5 + 34) * green * (1 - moss) + np.minimum(L * 1.3, 86) * pink * (1 - green) + (L * 1.15 + 4) * brown
        a2 = sa * stone + (a * moss - 5 * (1 - moss)) * green + a * pink * (1 - green) + a * .6 * brown
        b2 = sb * stone + (b * moss + 15 * (1 - moss)) * green + b * pink * (1 - green) + b * .55 * brown
        save("f4g", n, L2, a2, b2)
    for n in ("IsleA", "IsleB", "FlowerMat", "Hedge", "FloatRock"):
        L, a, b = load(n); green = s((-a - 2) / 4); lift = np.maximum(0, 33 - .55 * L) * green;  # 풀포기 그늘이 새까맣던 것
        near = s((cv2.boxFilter((green > .5).astype(F), -1, (19, 19)) - .3) / .12); black = near * s((31 - L) / 10) * (1 - s((a - 3) / 3))  # 풀잎 사이에 낀 새까만 점까지
        L, a, b = L + lift, a - lift * .22, b + lift * .42; L, a, b = L * (1 - black) + 37 * black, a * (1 - black) - 12 * black, b * (1 - black) + 20 * black; green = np.maximum(green, black); lift = 0
        rock = (1 - green) * s((L - 6) / 10) * (np.hypot(a, b) < 26)
        if n == "Hedge":  # 돌 받침은 밝게만
            st = s((a + 1) / 3) * s((L - 8) / 10); save("f4g", n, L + st * 10, a * (1 - st) + st * 5, b * (1 - st) - st * 3.5)
        else:
            r = .3 if n == "FloatRock" else 1; save("f4g", n, L + rock * 4 * r, a + rock * 3 * r, b - rock * 1.2 * r)
    L, a, b = load("InvTree"); leaf = s((-b - 2) / 6); save("f4g", "InvTree", L + leaf * 11 + (1 - leaf) * 3, a + leaf * 6 + (1 - leaf) * 4, b)
