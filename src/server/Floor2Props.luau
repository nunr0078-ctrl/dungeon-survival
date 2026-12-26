-- 2층 네 구역 소품 놓기(3층도 이 도구로 놓음 — Floor3Scene). 모형 = ServerStorage.DungeonKit.Props (블렌더 tools/floor2_props.py 90가지 + 트리포 tools/floor2_tripo.py 21가지 + 1층 것, 시안 assets/floor2/2층_시안_*.jpg)
--   바위 · 흙 · 잎은 한 모형을 구역마다 물들여 씀(TINT). 기준점 = 바닥 가운데, 앞 = LookVector
--   place 는 모형을 묶지 않고 부품만 folder 에 넣는다(수천 개라 묶음까지 만들면 두 배) · 돌려주는 것 = 부품 목록
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local SolidGround = require(script.Parent.SolidGround)

local P = {}
local V3, rgb = Vector3.new, Color3.fromRGB
local M = Enum.Material

-- 구역별 재질·색. Earth 는 그 구역 지형과 같은 재질·색이라 땅에 이어져 보임
P.TINT = {
	N = { Rock = { M.Basalt, rgb(176, 188, 184) }, Earth = { M.Ground, rgb(74, 70, 46) }, Canopy = { M.Plaster, rgb(222, 246, 226) }, Dirt = { M.Ground, rgb(196, 188, 160) }, Moss = { M.Grass, rgb(214, 232, 206) } },
	E = { Rock = { M.Sandstone, rgb(184, 124, 104) }, Earth = { M.Sandstone, rgb(114, 76, 57) }, Body = { M.Plaster, rgb(244, 214, 196) } }, -- 붉은 절벽
	E2 = { Rock = { M.Basalt, rgb(74, 80, 96) }, Earth = { M.Slate, rgb(116, 101, 88) }, Leaf = { M.SmoothPlastic, rgb(150, 156, 176) }, Body = { M.Plaster, rgb(206, 212, 226) } }, -- 깊은 곳 검은 절벽
	E3 = { Rock = { M.Basalt, rgb(150, 158, 174) } }, -- 검은 절벽 앞에서 도드라져야 하는 것(비석)
	S = { Rock = { M.Basalt, rgb(168, 176, 186) }, Earth = { M.Mud, rgb(56, 51, 47) }, Dirt = { M.Mud, rgb(96, 90, 86) }, Moss = { M.Grass, rgb(170, 184, 160) }, Body = { M.Plaster, rgb(216, 218, 226) } }, -- 남쪽 검은 진흙 위 석조 잔해
	S2 = { Rock = { M.Basalt, rgb(160, 168, 180) }, Earth = { M.Mud, rgb(62, 57, 53) }, Dirt = { M.Mud, rgb(100, 94, 90) }, Moss = { M.Grass, rgb(160, 176, 156) }, Body = { M.Plaster, rgb(216, 218, 226) } }, -- 북쪽 돌바닥(둔덕은 흙)
	W = { Rock = { M.Basalt, rgb(74, 68, 70) }, Earth = { M.Sand, rgb(142, 112, 80) }, Body = { M.Plaster, rgb(216, 196, 180) } }, -- 검은 바위
	W2 = { Rock = { M.Sandstone, rgb(182, 142, 106) }, Earth = { M.Sand, rgb(142, 112, 80) }, Body = { M.Plaster, rgb(216, 196, 180) } }, -- 모래에 묻힌 유적
	-- 3층(12-25): 1·2층 모형을 다시 쓸 때만 물들임. 3층에서 새로 만든 모형은 그림이 구워져 있어 안 물든다
	F3 = { Rock = { M.Basalt, rgb(152, 150, 154) }, Earth = { M.Ground, rgb(74, 70, 46) }, Dirt = { M.Ground, rgb(170, 160, 140) }, Moss = { M.Grass, rgb(196, 208, 176) }, Body = { M.Plaster, rgb(214, 212, 214) } },
	F3F = { Rock = { M.Basalt, rgb(116, 108, 128) }, Earth = { M.Mud, rgb(56, 51, 47) }, Leaf = { M.SmoothPlastic, rgb(82, 72, 92) }, Wood = { M.Basalt, rgb(150, 138, 146) }, Moss = { M.Grass, rgb(132, 124, 140) }, Body = { M.Plaster, rgb(196, 188, 204) } }, -- 마녀의 숲: 검보라
	F3N = { Rock = { M.Basalt, rgb(146, 158, 138) }, Earth = { M.Grass, rgb(64, 78, 46) }, Moss = { M.Grass, rgb(198, 220, 156) }, Leaf = { M.SmoothPlastic, rgb(212, 232, 196) }, Body = { M.Plaster, rgb(206, 218, 200) } }, -- 녹빛꼬리 습지
	F3E = { Rock = { M.Slate, rgb(150, 168, 204) }, Earth = { M.Limestone, rgb(86, 92, 104) }, Leaf = { M.SmoothPlastic, rgb(168, 176, 190) }, Moss = { M.Grass, rgb(150, 164, 160) }, Dirt = { M.Ground, rgb(150, 150, 156) } }, -- 강철바위 언덕
	F3S = { Rock = { M.Basalt, rgb(108, 106, 108) }, Earth = { M.Snow, rgb(32, 30, 28) }, Dirt = { M.Mud, rgb(60, 56, 52) } }, -- 칠흑의 강어귀
	F3W = { Rock = { M.Basalt, rgb(182, 160, 136) }, Earth = { M.Sandstone, rgb(92, 82, 77) }, Moss = { M.Grass, rgb(186, 176, 140) }, Leaf = { M.SmoothPlastic, rgb(255, 244, 222) } }, -- 황혼의 비탈길
	F3T = { Rock = { M.Slate, rgb(190, 216, 232) }, Earth = { M.Ground, rgb(120, 112, 98) }, Dirt = { M.Ground, rgb(150, 144, 132) }, Moss = { M.Grass, rgb(170, 176, 150) }, Leaf = { M.SmoothPlastic, rgb(226, 214, 186) }, Body = { M.Plaster, rgb(246, 244, 236) } }, -- 조각 사원
	F3TS = { Rock = { M.Slate, rgb(196, 214, 224) } }, -- 사원 바닥 돌판. 1·2층 돌 모형은 면 색이 갈빛이라 푸른 쪽으로 눌러야 회백색이 됨
	F3P = { Rock = { M.Slate, rgb(140, 160, 170) } }, -- 강어귀 징검돌: 검은 뻘에서 길이 보이게
	F3O = { Rock = { M.Basalt, rgb(168, 146, 130) }, Earth = { M.Asphalt, rgb(82, 66, 52) }, Dirt = { M.Ground, rgb(170, 140, 116) } }, -- 오크 군락지
	F3G = { Rock = { M.Basalt, rgb(176, 174, 164) }, Earth = { M.LeafyGrass, rgb(70, 104, 58) }, Moss = { M.Grass, rgb(214, 232, 180) }, Canopy = { M.Plaster, rgb(255, 255, 226) }, Leaf = { M.SmoothPlastic, rgb(236, 255, 206) } }, -- 오두막 꽃밭
}
-- 그림이 구워진 모형을 다른 층에서 다른 색으로 쓸 때 갈아 끼우는 그림(원래 그림을 다시 칠한 것, tools/skin_f3.py): 「물들임.모형」
local SKIN = {
	["F3T.StoneFace"] = "rbxassetid://132496599212639", ["F3O.SkullPost"] = "rbxassetid://96153516426261",
	-- 4층 하얀 석실의 문 · 계단(tools/skin_f4.py)
	["F4P.DoorFrame"] = "rbxassetid://112520180731725", ["F4P.DoorLeafL"] = "rbxassetid://93000099558484", ["F4P.DoorLeafR"] = "rbxassetid://73259132726765", ["F4P.BackDoor"] = "rbxassetid://133516636288601", ["F4P.StairFlight"] = "rbxassetid://79240718633006",
	["F4P.KeyCourage"] = "rbxassetid://137115651554781", ["F4P.KeyWisdom"] = "rbxassetid://72118738080451", ["F4P.KeyEndurance"] = "rbxassetid://89892960846789", ["F4P.KeyFate"] = "rbxassetid://95311647322145",
	-- 자리 그림과 재어 밝기 · 빛깔을 맞춘 그림(tools/skin_f4.py tone). 그림이 구워진 모형은 부품 Color 로는 안 물든다
	TorchPier = "rbxassetid://120684429241595", HallArch = "rbxassetid://112094726701590", BrickRib = "rbxassetid://139114023031328", HiddenFrame = "rbxassetid://102801969684947", BossFrame = "rbxassetid://74829726821291", CircleStone = "rbxassetid://84801568344691", GemAltar = "rbxassetid://88863796349133", CaveShell = "rbxassetid://109109666085209", IceDoor = "rbxassetid://118912796648628", Icicles = "rbxassetid://114083368094033", IceSpikesB = "rbxassetid://85368769699546", PillarFrost = "rbxassetid://99346309281929", FrozenMan = "rbxassetid://128968284746516", PaleColumn = "rbxassetid://124787742755034", WingWall = "rbxassetid://103321166818118", WingPanel = "rbxassetid://117253012902874", FateRing = "rbxassetid://125669894058159", ArenaPost = "rbxassetid://97816369051825", ArenaCap = "rbxassetid://102925505178631", ArenaGate = "rbxassetid://98903833280597", MazePost = "rbxassetid://138578607904648", ExitArch = "rbxassetid://127092603712781", ArrowHoles = "rbxassetid://104287213353891", AxeSlot = "rbxassetid://102868885972044", Stand = "rbxassetid://94602655142846", StandStep = "rbxassetid://118694369679633", StandArch = "rbxassetid://102163368237336", StatueSitL = "rbxassetid://90806425198576", StatueStandL = "rbxassetid://100582540607795", FateSpokes = "rbxassetid://132685626355471",
	["F4S.FloorSeal"] = "rbxassetid://108799836719936", ["F4LS.FloorSeal"] = "rbxassetid://83747093072779", -- 바닥 문양: 석실 · 라르카즈 보스방
	-- 뒤집힌 정원(같은 도구 garden): 볕 아래에서 시안 밝기가 나오게
	["F4G.Arcade"] = "rbxassetid://135781414245283", ["F4G.TerraceRim"] = "rbxassetid://119816999157774", ["F4G.TerraceUnder"] = "rbxassetid://87579746288930", ["F4G.GardenSlab"] = "rbxassetid://129404452853672", ["F4G.FlowerArch"] = "rbxassetid://78084041727454", ["F4G.InvFountain"] = "rbxassetid://108305773830115", ["F4G.VineBench"] = "rbxassetid://77771789476013", ["F4G.Hedge"] = "rbxassetid://118775105292018", ["F4G.StepIsle"] = "rbxassetid://75164474052506", ["F4G.IsleA"] = "rbxassetid://96770269819070", ["F4G.IsleB"] = "rbxassetid://73567721450485", ["F4G.FlowerMat"] = "rbxassetid://87863273210720", ["F4G.FloatRock"] = "rbxassetid://108793902156063",
}
P.SKIN = SKIN
-- 모형 하나하나에 정해 둔 재질·색(구역 색보다 먼저). 나무줄기는 Wood 로 두면 결이 가로로 누워 합판처럼 보임 → 껍질처럼 거친 Basalt
local BARK = { M.Basalt, rgb(214, 196, 180) }
local FIX = {
	["OldTree.Wood"] = BARK, ["OldTreeB.Wood"] = BARK, ["BarkTree.Wood"] = BARK, ["DeadTree.Wood"] = { M.Basalt, rgb(216, 208, 198) }, ["DeadTreeRag.Wood"] = { M.Basalt, rgb(210, 210, 212) }, ["WindBush.Wood"] = BARK, ["Stump.Wood"] = BARK, ["HollowLog.Wood"] = BARK,
	["OldTree.Leaf"] = { M.SmoothPlastic, rgb(118, 132, 118) }, ["OldTreeB.Leaf"] = { M.SmoothPlastic, rgb(118, 132, 118) }, -- 줄기에 늘어진 덩굴(그대로 두면 형광 연두)
	["HandCart.Body"] = { M.Plaster, rgb(240, 214, 198) }, ["TrashHeap.Body"] = { M.Plaster, rgb(246, 216, 198) },
	["MudPool.Water"] = { M.Glass, rgb(255, 255, 255), 0.35 },
	["FishLamp.Glow"] = { M.Neon, rgb(158, 166, 84) }, -- 부레 등불: 더 밝으면 형광으로 번짐
	["PuddleA.Water"] = { M.Glass, rgb(255, 255, 255), 0.35 }, ["PuddleB.Water"] = { M.Glass, rgb(255, 255, 255), 0.35 }, ["PuddleC.Water"] = { M.Glass, rgb(255, 255, 255), 0.35 },
	["PuddleA.Stain"] = { M.Mud, rgb(36, 32, 30) }, ["PuddleB.Stain"] = { M.Mud, rgb(36, 32, 30) }, ["PuddleC.Stain"] = { M.Mud, rgb(36, 32, 30) },
}
local SINK = { OldTreeT = 0.9 } -- 뿌리가 땅에서 들떠 보이는 것: 크기 1 일 때 이만큼 더 묻음

-- 몸이 부딪히는 것. 나머지는 밟고 지나감(싸우다 걸리적거리지 않게)
local SOLID = {}
for _, n in { "BoulderA", "BoulderB", "BoulderC", "MossRock", "Column", "FlatRock",
	"HollowLog", "Stump", "MossSlab", "RootArch", "GoblinBurrow", "HobTent", "SkullPost", "FurSeat", "NailClub", "StickCage", "StakeFence", "SpikeLog",
	"CliffA", "CliffB", "CliffC", "CliffClaw", "CliffCorner", "RockArch", "CaveMouth", "LeanSlabs", "RockNeedle", "RockOverhang", "BlockHeap", "SplitBoulder", "TeethRocks", "StainSlab", "RubRock", "MoleHole", "HandCart",
	"WallCorner", "WallLong", "StoneGate", "LeanPillar", "FallenPillar", "StumpPillar", "StairStub", "RuinHeap", "LowWall", "GraveA", "GraveB", "GraveC", "StoneCoffin", "TombHouse", "SwordGrave", "IronFence", "OldWell", "Hearse", "HeadlessKnight", "HeadlessRider", "LeanSkeleton",
	"StandA", "StandB", "LayerHill", "MushRock", "WindArch", "SandRocks", "BuriedColumn", "TallColumn", "BuriedDoor", "BuriedWall", "BuriedStair", "SquarePillar", "StoneFace", "KobTent", "PostTorch", "DugStones", "WormHusk", "WormRibs", "SleepGolem", "GiantSoldier", "GolemChest", "SteleDead" } do
	SOLID[n] = true
end
for _, n in { "PortalDais", "FirePost", "SpireChunk", "FingerStump", "ThornArch", "FairyNest", -- 3층: 첨탑·숲
	"HexColumnsA", "HexColumnsB", "HexColumnsC", "SteelLedge", "LeanSlab", "FalconNest", "WormBoulder", "SlateCairn", -- 언덕
	"LizardHut", "LizardPost", "EggNest", "ReedBoat", "MudDome", "WreckBoat", "BigFishBones", "DriftPile", -- 습지·강어귀
	"LedgeRock", "DryWall", "StoneStackA", "StoneStackB", "Shrine", "CandlePost", "RestBench", "BellPost", -- 비탈길
	"GiantColumnBroken", "ColumnFallen", "ArchWall", "DomeShard", "GrandStair", "Pedestal", "FeetPedestal", "StatuePray", "StatueKneel", -- 사원
	"LogWall", "TuskGate", "HideTent", "WatchTower", "BigFire", "Barricade", "WarDrum", "MeatRack", "WeaponRack", "OrcForge", "OrcAltar", "OfferTable", "StoneBrazier", "PebbleBasin", "OrcHero", -- 군락지
	"GardenFence", "GardenGate", "GardenWell", "BenchApples", "Hearth", "BookShelf", "RoundTable", "PatchBed" } do -- 꽃밭·오두막 안
	SOLID[n] = true
end
for _, n in { "Plinth", "PlinthB", "CornerPillar", "PaleColumn", "Niche", "StatueGuard", "StatueFallen", "RubbleHeap", "CampPot", "TallyStone", "Backpack", "SteleDais", "BrokenShackle", "BigBones", -- 4층: 석실
	"EmberHeap", "IceSpikesB", "FrozenMan", "SnowHeap", "OldTable", "OldClock", "LoneDoor", "RockingHorse", -- 인내의 시련
	"EyePillar", "CellSkeleton", "RustShackles", "TorchPier", "IronBrazier", "SkullHeap", "SkullMount", "GemAltar", "GoatPole", "BullBlock", -- 미로 · 라르카즈
	"ArenaPost", "BronzeGong", "Hedge", "VineBench", "GardenShears", "TerraceRim", "Arcade", "FlowerArch" } do -- 투기장 · 정원
	SOLID[n] = true
end
for _, n in { "HellWallA", "HellWallB", "HellWallC", "WailWallA", "WailWallB", "WailWallC", "FrostWallA", "FrostWallB", "FrostWallC", "ShardWallA", "ShardWallB", "ShardWallC", "FrostFall", "LavaFall", "WailCliff", "WailCliffB", -- 5층: 절벽
	"HellCornerA", "HellCornerB", "WailCornerA", "WailCornerB", "FrostCornerA", "FrostCornerB", "ShardCornerA", "ShardCornerB",
	"HellNeedle", "HellNeedleB", "FireVent5", "RockBrazier", "ClawBoulder", "MirrorPiece", "GiantHorn", "FallenArms", "GreatMirror", "FrozenMirror", "BurstMirror", -- 협곡
	"LeanRock", "RockFall", "MistHole", "SwordCairn", "IceColumn", "IcicleBoulder", "BeastInIce", "SnowTent", "FrozenHearth", "SnowSled", "BigShard", "LeanShardA", "LeanShardB", "SoulDais", "DiscRingH", "DiscRingW", "DiscRingS",
	"BigTent", "HideTentS", "CampCauldron", "WeaponStand", "CargoPile", "FurBench", "MapBoard", "SackCart", "HideRack", "RagCairn", -- 야영지
	"StandMirror", "WasteRock", "BurnStump", "ColossalStele", "AshNeedleA", "AshNeedleB", "AshCart", "HexCluster", "HexCauseway", "DeadAltar", "AltarGate", "IronFireBowl", "BurntTable", "BurntBed", "DiaryDesk", "OrbBox", "JarShelf" } do -- 불의 거울
	SOLID[n] = true
end
local HARD_PART = { Rock = true, Body = true, Bone = true }
local WOOD_HARD = { HollowLog = true, Stump = true, StickCage = true, StakeFence = true, SpikeLog = true, OldWell = true }

local kit: Instance? = nil
local function srcOf(name: string): Instance?
	if not kit or not kit.Parent then
		local k = ServerStorage:FindFirstChild("DungeonKit")
		kit = k and k:FindFirstChild("Props")
	end
	return kit and kit:FindFirstChild(name)
end

function P.has(name: string): boolean
	return srcOf(name) ~= nil
end

P.made = 0 -- 지금까지 놓은 부품 수(생성 기록용)

-- o = { solid = false(부딪힘 끄기), only = 부품 이름 하나만, skip = 빼는 부품 이름, shadow = true }
function P.place(name: string, cf: CFrame, parent: Instance, scale: any, tint: string?, o: any?): { BasePart }
	local out = {}
	local src = srcOf(name)
	if not src then
		return out
	end
	local s = if typeof(scale) == "Vector3" then scale else Vector3.one * (scale or 1)
	local T = P.TINT[tint or ""] or {}
	local skin = (tint and SKIN[tint .. "." .. name]) or SKIN[name]
	local solid = SOLID[name] and not (o and o.solid == false)
	for _, part in src:GetChildren() do
		if o and ((o.only and part.Name ~= o.only) or o.skip == part.Name) then
			continue
		end
		local p = part:Clone() :: BasePart
		p.Size = (part :: BasePart).Size * s
		p.CFrame = cf * CFrame.new((part:GetAttribute("Off") :: Vector3) * s - V3(0, (SINK[name] or 0) * s.Y, 0))
		local look = FIX[name .. "." .. part.Name] or T[part.Name]
		if look then
			p.Material, p.Color = look[1], look[2]
			if look[3] then
				p.Reflectance = look[3]
			end
		end
		if skin and part.Name == "Body" then
			(p :: MeshPart).TextureID = skin
		end
		if solid and (HARD_PART[part.Name] or (part.Name == "Wood" and WOOD_HARD[name])) then
			p.CanCollide = true
			p.CanQuery = true
		end
		if o and o.shadow then
			p.CastShadow = true
		end
		p.Name = name .. "." .. part.Name
		p.Parent = parent
		table.insert(out, p)
	end
	P.made += #out
	return out
end

-- 보이지 않는 줄기: 나무는 뿌리·가지까지 부딪히면 끼이니 몸통만 둥근 기둥으로 막는다
function P.trunk(pos: Vector3, radius: number, height: number, parent: Instance): BasePart
	local p = Instance.new("Part")
	p.Name = "Trunk"
	p.Shape = Enum.PartType.Cylinder
	p.Size = V3(height, radius * 2, radius * 2)
	p.CFrame = CFrame.new(pos + V3(0, height / 2 - 1, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	p.Anchored, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, 1
	p:SetAttribute("CamBlock", true) -- 카메라도 막음(client/ShoulderCamera)
	p.Parent = parent
	P.made += 1
	return p
end

-- 자리 셋: 땅에서 가장 낮은 곳에 맞춰 놓기(비탈에서 한쪽이 뜨지 않게)
function P.sit(groundAt: (Vector3) -> Vector3, p: Vector3, r: number): Vector3
	local g = groundAt(p)
	local y = g.Y
	if r > 1 then
		for k = 0, 3 do
			local a = k * math.pi / 2 + 0.6
			y = math.min(y, groundAt(p + V3(math.cos(a) * r, 0, math.sin(a) * r)).Y)
		end
	end
	return V3(g.X, math.max(y, g.Y - 2.5), g.Z)
end

-- 얇게 고인 물: 둘레까지 평평한 자리에만(비탈이면 땅에 파묻히거나 뜸). 놓았으면 true
function P.puddle(groundAt: (Vector3) -> Vector3, p: Vector3, scale: number, parent: Instance, rng: Random): boolean
	local g = groundAt(p)
	for k = 0, 7 do
		local a = k * math.pi / 4
		for _, r in { 4.5, 9 } do
			if math.abs(groundAt(p + V3(math.cos(a) * r * scale, 0, math.sin(a) * r * scale)).Y - g.Y) > 0.07 then
				return false
			end
		end
	end
	P.place(({ "PuddleA", "PuddleB", "PuddleC" })[rng:NextInteger(1, 3)], P.yaw(g + V3(0, 0.03, 0), rng:NextNumber(0, 6.28)), parent, V3(scale, 1, scale * rng:NextNumber(0.8, 1.15)))
	return true
end

-- 구역 끝: 반듯한 벽 대신 들쭉날쭉한 능선(안개 속에서 먼 산처럼 보이게). mat(자리) = 지형 재질, low~high = 능선 높이, craggy = 둥근 둔덕 대신 모난 바위
--   진짜로 막는 것은 보이지 않는 울타리(SolidGround) — 능선을 넘어 맵 밖으로 떨어지지 않게
function P.ridge(folder: Instance, O: Vector3, W: number, L: number, rng: Random, mat: (Vector3) -> Enum.Material, low: number, high: number, craggy: boolean?, tall: ((Vector3) -> number)?) -- tall(자리) = 높이에 곱할 값(지평선을 보여 줄 데는 낮게)
	local terrain = Workspace.Terrain
	local seed = rng:NextNumber(0, 900)
	for k = 0, 3 do
		local alongX = k % 2 == 0
		local out = if k < 2 then 1 else -1
		local half, off = (if alongX then W else L) / 2, (if alongX then L else W) / 2
		local function at(t: number, d: number, y: number): Vector3
			return O + (if alongX then V3(t, y, out * (off + d)) else V3(out * (off + d), y, t))
		end
		for t = -half - 60, half + 60, 20 do
			local n = math.noise(t * 0.011, seed, k * 7.3) + 0.45 * math.noise(t * 0.037, seed + 5, k * 3.1)
			local h = (low + (high - low) * math.clamp(0.5 + n * 0.75, 0, 1)) * (if tall then tall(at(t, 30, 0)) else 1)
			local p0 = at(t, 30, 0)
			terrain:FillBlock(CFrame.new(p0 + V3(0, h * 0.42 - 6, 0)), if alongX then V3(24, h * 0.84 + 12, 46) else V3(46, h * 0.84 + 12, 24), mat(p0))
			if craggy then
				for _ = 1, 2 do
					local hh = h * rng:NextNumber(0.7, 1.15)
					local p = at(t + rng:NextNumber(-9, 9), rng:NextNumber(12, 30), hh * 0.4)
					terrain:FillBlock(CFrame.new(p) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 6.28), rng:NextNumber(-0.2, 0.2)), V3(rng:NextNumber(14, 26), hh, rng:NextNumber(14, 26)), mat(p))
				end
			else
				local r = rng:NextNumber(17, 27)
				local p = at(t + rng:NextNumber(-7, 7), r * 0.62 + rng:NextNumber(0, 8), h * 0.55 - r * 0.4)
				terrain:FillBall(p, r, mat(p))
				local r2 = rng:NextNumber(16, 24)
				local q = at(t + rng:NextNumber(-7, 7), 34, h - r2 * 0.72)
				terrain:FillBall(q, r2, mat(q))
			end
		end
	end
	SolidGround.rect(folder, O, W / 2 + 5, L / 2 + 5, O.Y - 6, O.Y + 140)
end

function P.face(at: Vector3, dir: Vector3): CFrame -- at 에 서서 dir 쪽을 보게(높이 무시)
	local d = V3(dir.X, 0, dir.Z)
	return CFrame.lookAt(at, at + (if d.Magnitude > 0.01 then d else V3(0, 0, -1)))
end

function P.yaw(at: Vector3, a: number): CFrame
	return CFrame.new(at) * CFrame.Angles(0, a, 0)
end

---------------------------------------------------------------- 불(모양은 client/Floor2Fx 가 그림). kind: torch · basket · camp · ember
P.FIRE_TAG = "VfxFire"
function P.fire(pos: Vector3, parent: Instance, kind: string, size: number?, bare: boolean?): BasePart -- bare = 불꽃 그림만(불티 · 빛 없음): 한 나무에 여러 줄기로 덧댈 때
	local a = Instance.new("Part")
	a.Name = "Fire"
	a.Size = Vector3.one
	a.CFrame = CFrame.new(pos)
	a.Anchored, a.CanCollide, a.CanQuery, a.CanTouch, a.CastShadow, a.Transparency = true, false, false, false, false, 1
	a:SetAttribute("Kind", kind)
	a:SetAttribute("S", size or 1)
	if bare then
		a:SetAttribute("Bare", true)
	end
	CollectionService:AddTag(a, P.FIRE_TAG)
	a.Parent = parent
	P.made += 1
	return a
end

-- 은은한 빛 한 점(굴 속 틈새 빛, 비석 앞에 떨어진 천장 빛)
function P.gleam(pos: Vector3, parent: Instance, color: Color3, range: number, bright: number)
	local a = Instance.new("Part")
	a.Name = "Gleam"
	a.Size = Vector3.one
	a.Position = pos
	a.Anchored, a.CanCollide, a.CanQuery, a.CanTouch, a.CastShadow, a.Transparency = true, false, false, false, false, 1
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright, false
	l.Parent = a
	a.Parent = parent
	P.made += 1
end

---------------------------------------------------------------- 포탈 비석(시안 97~102): 1층과 같은 판에 구역마다 옷만. 금은 평소엔 어둡고 열리면 빛남
local CRACK_SHUT = rgb(84, 74, 66)
local STELE = 1.6
function P.stele(kind: string, cf: CFrame, parent: Instance, index: number, tint: string): BasePart
	local slab = Instance.new("Part")
	slab.Name = "PortalStele_" .. index
	slab.Size = V3(5.6, 10, 1.8) * STELE
	slab.CFrame = cf * CFrame.new(0, 5 * STELE - 0.4, 0)
	slab.Anchored, slab.CanCollide, slab.CanQuery, slab.CanTouch, slab.CastShadow, slab.Transparency = true, true, true, false, false, 1
	slab:SetAttribute("Tint", tint)
	local look = Instance.new("Model")
	look.Name = "Look"
	local parts = P.place(kind, cf * CFrame.new(0, -0.4, 0), look, STELE, tint)
	for _, p in parts do
		p.CanCollide = false
		if p.Name == kind .. ".Glow" then -- 금
			p.Name = "Glow"
			p.Color = CRACK_SHUT
		end
	end
	if #parts == 0 then
		slab.Transparency, slab.Material, slab.Color = 0, M.Slate, rgb(100, 98, 96)
	end
	look.Parent = slab
	slab.Parent = parent
	return slab
end

function P.openStele(slab: BasePart)
	local look = slab:FindFirstChild("Look")
	local crack = look and look:FindFirstChild("Glow") :: BasePart?
	if crack then
		crack.Material = M.Neon
		TweenService:Create(crack, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Color = rgb(116, 172, 255) }):Play()
	end
end

-- 다른 비석이 열리면 나머지는 돌덩이(원작): 판이 무너져 내리고 울퉁불퉁한 바위가 남는다
function P.deadStele(slab: BasePart)
	local look = slab:FindFirstChild("Look")
	if not look or slab:GetAttribute("Dead") then
		return
	end
	slab:SetAttribute("Dead", true)
	slab.CanCollide = false
	local foot = slab.CFrame * CFrame.new(0, -slab.Size.Y / 2, 0)
	for _, p in look:GetChildren() do
		TweenService:Create(p, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = (p :: BasePart).CFrame * CFrame.new(0, -slab.Size.Y - 2, 0) }):Play()
	end
	for _, p in P.place("SteleDead", foot * CFrame.new(0, -9, 0), slab, 1.35, slab:GetAttribute("Tint")) do
		TweenService:Create(p, TweenInfo.new(0.8, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = p.CFrame * CFrame.new(0, 9, 0) }):Play()
	end
	task.delay(0.8, function()
		look:Destroy()
	end)
end

return P
