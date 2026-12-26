# 5층 소품 그림에서 스스로 빛날 데를 골라냄: 달아오른 금 · 용암(hot) · 거울 조각(silver) · 거울면(pane) → <폴더>/tex/E_<이름>.png(회색, 흴수록 빛남)
#   python3 tools/floor5_glow.py <굽기 폴더> [이름,…]
#   E_ 그림은 Image 로 따로 올려 tools/floor5_kit.luau 의 GLOWMAP 에 적음 → SurfaceAppearance.EmissiveMask (FBX 재질의 빛남 그림으로 같이 올리면 마스크 번호가 rbxassetid://3 처럼 깨져서 못 씀, 12-26 확인)
import sys, os
import cv2, numpy as np
F = np.float32; D = sys.argv[1] + "/tex/"; ONLY = set(sys.argv[2].split(",")) if len(sys.argv) > 2 else None
HOT = "LavaFall LavaStream LavaPool CrackSlab FireVent5 BeastBed GiantHorn ClawBoulder MeltChain RockBrazier MirrorPiece GreatMirror RopePost GlassHot BlackFireTree BlackFireTreeB BurnStump LavaCrust ColossalStele StandMirror CampCauldron IronFireBowl AltarGate HexCauseway".split()
SILVER = "ShardWallA ShardWallB ShardWallC ShardCornerA ShardCornerB BigShard LeanShardA LeanShardB ShardHeap ShardPole MirrorGate BurstMirror FloatShards".split()
PANE = "GlassCold GlassHot FrozenMirror".split()
LIT = "CeilRimA CeilRimB CeilSky".split()  # 하늘빛이 닿은 바위(그림에 이미 빛이 칠해져 있음)
JADE = ["CaveIce"]  # 굴 속에서 비치는 옥빛 얼음
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
for n in dict.fromkeys(HOT + SILVER + PANE + LIT + JADE):
    if ONLY and n not in ONLY or not os.path.exists(f"{D}T_{n}.jpg"): continue
    a = cv2.imread(f"{D}T_{n}.jpg").astype(F) / 255; b, g, r = a[..., 0], a[..., 1], a[..., 2]; v = a.max(2); s = (v - a.min(2)) / (v + 1e-3); m = np.zeros_like(v)
    if n in HOT + SILVER: m = np.maximum(m, ss(.56, .80, s) * ss(.30, .62, r) * (r > g) * (g >= b * .82))
    if n in SILVER: m = np.maximum(m, ss(.008, .032, g - r) * ss(.26, .52, v) * (.25 + .75 * v))  # 유리는 초록이 빨강보다 셈, 보랏빛 바위는 그 반대
    if n in SILVER: m = np.maximum(m, ss(.26, .50, s) * ss(.50, .78, r) * (r > g) * (g > b)); m = np.maximum(m, ss(.22, .42, (b - r) / (v + 1e-3)) * ss(.52, .78, b) * .9)  # 유리에 비친 불빛 · 얼음빛
    if n in PANE: m = np.maximum(m, ss(.10, .75, a.mean(2)) * .9 + .1)
    if n in LIT: m = np.maximum(m, np.ones_like(m) if n == "CeilSky" else ss(.05, .40, r - b))
    if n in JADE: m = np.maximum(m, ss(.20, .36, b - r) * ss(.42, .80, g))
    m = cv2.GaussianBlur(m, (0, 0), .8); q = 512 if a.shape[0] > 300 else 256; m = cv2.resize(m, (q, q), interpolation=cv2.INTER_AREA); cv2.imwrite(f"{D}E_{n}.png", (np.clip(m, 0, 1) * 255 + .5).astype(np.uint8)); print(n, "빛나는 몫 %.1f%%" % (m.mean() * 100), flush=True)
