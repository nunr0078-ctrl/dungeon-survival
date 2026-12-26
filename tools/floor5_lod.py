# 5층 소품의 먼 자리용 가벼운 모형: 그림(UV)은 그대로 두고 면만 줄임 → client/FarCull 이 멀리서 바꿔 세움. 방법은 tools/floor4_lod.py 와 같음
#   python3 tools/floor5_lod.py <floor5_paint 출력 폴더> <floor5_tripo.fbx> <출력 폴더> [이름,…]   → floor5_lod.fbx (이름 = 모형__Body). 이름을 주면 그것만 floor5_lod_fix.fbx 로
import sys, os
_h = os.path.dirname(os.path.abspath(__file__)); _s = open(os.path.join(_h, "floor4_lod.py"), encoding="utf-8").read()
W = dict(HellWall=.20, WailWall=.24, FrostWall=.15, ShardWall=.21); C = dict(HellCorner=.24, WailCorner=.24, FrostCorner=.20, ShardCorner=.24)
DEC5 = {**{k + s: v for k, v in W.items() for s in "ABC"}, **{k + s: v for k, v in C.items() for s in "AB"}, **dict(FrostFall=.17, LavaFall=.22, CaveGate=.24, HellArch=.20, WailSpan=.24, IceBridge=.17, MirrorGate=.15, GreatMirror=.12, BurstMirror=.12, FrozenMirror=.13, BigShard=.22, HellNeedle=.24, HellNeedleB=.28,
    HellBrinkA=.24, HellBrinkB=.24, WailBrink=.24, FrostBrink=.18, ShardBrink=.24, DiscRingH=.20, DiscRingW=.20, DiscRingS=.20, SoulDais=.3, SoulStele=.4, SoulChains=.10, LeanRock=.22, RockFall=.22, MistHole=.25, IceColumn=.25, IcicleBoulder=.22, SnowDrift=.32, BeastInIce=.25, IceBush=.26, SnowTent=.16, SnowSled=.13, FrozenHearth=.18,
    ShroudPole=.24, SwordCairn=.18, FallenArms=.18, GiantHorn=.14, MeltChain=.14, ClawBoulder=.22, FireVent5=.22, RockBrazier=.20, BeastBed=.20, MirrorPiece=.2, LavaPool=.3, CrackGround=.22, BrokenBridge=.3, ShardHeap=.24, ShardPole=.24, FloatShards=.4,
    AshNeedleA=.22, AshNeedleB=.22, AshArch=.16, AshTree=.28, AshCart=.18, AshDrift=.3, BlackFireTree=.27, BlackFireTreeB=.29, BurnStump=.24, WasteRock=.16, ColossalStele=.18, HouseRoof=.12, HouseWalls=.32, HexCauseway=.3, HexCluster=.28, LavaCrust=.34, DeadAltar=.16, AltarGate=.34, IronFireBowl=.14,
    TrayRimA=.3, TrayRimB=.3, StoneSlideA=.28, StoneSlideB=.28, BigTent=.15, HideTentS=.16, CargoPile=.10, SackCart=.11, WeaponStand=.24, HideRack=.18, ClanBanner=.3, MapBoard=.35, FurBench=.2, CampCauldron=.18, RagCairn=.18)}
i, j = _s.index("DEC = dict("), _s.index("bpy.ops.wm.read_factory_settings"); _s = _s[:i] + "DEC = DEC5\nDOTRI = dict(AshExplorer=.16, WailCliff=.30, HorseArmour=.14, BeastBones=.15)\n" + _s[j:]
_s = _s.replace("floor4_lod", "floor5_lod"); assert "LEAFY = dict(" in _s; exec(compile(_s, "floor5_lod", "exec"))
