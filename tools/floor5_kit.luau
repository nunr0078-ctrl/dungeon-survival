-- 5층 소품 모형을 ServerStorage.DungeonKit.Props 에 만든다(스튜디오 Edit 에서 한 번 실행). 앞서 아래 모델을 ServerStorage 에 같은 이름으로 넣어 둔다
--   ds_f5_props_1 135888539727087 · _2 105602022562567 · _3 109260039465304 (tools/floor5_paint.py merge) · ds_f5_tripo 138792556717195 (tools/floor5_tripo.py) · ds_f5_lod 106468394303854 (tools/floor5_lod.py)
--   그림 묶음 ds_f5_pics 85084680351702 (tools/pics_fbx.py: 빛나는 데를 고른 그림 E_* · 하늘 sky_*) — 번호는 아래 GLOWMAP 과 Config/Floor5.SKY 에 적음
-- 4층(tools/floor4_kit.luau)과 같은 방법: 로블록스가 크기를 제멋대로 바꾸므로 아는 부품 하나로 배율과 원점을 되짚음. 블렌더 (x, y, z) → 로블록스 (-x, z, y)
local REF = {
	{ "ds_f5_props_1", "AltarGate__Body", 18.5924, Vector3.new(-0.0438, 12.2752, 0.0289) },
	{ "ds_f5_props_2", "GreatMirror__Body", 24.4532, Vector3.new(-0.0276, 12.7441, -0.0211) },
	{ "ds_f5_props_3", "TrayRimA__Body", 26.8665, Vector3.new(-0.0252, 24.4358, 4.6204) },
	{ "ds_f5_tripo", "WailCliff__Body", 47.7, Vector3.new(0, 29.9015, 12) },
	{ "ds_f5_props_4", "BigShard__Body", 15.3288, Vector3.new(-0.1423, 12.3287, 0.4517) }, -- 127337952628364: 거울 유리를 다시 칠하며 펴진 자리가 달라진 넷(BigShard · BurstMirror · MirrorGate · ColossalStele). 앞의 묶음보다 뒤에 만들어 덮어씀
	{ "ds_f5_slab", "CrackSlab__Body", 17.737, Vector3.new(-0.2622, 0.1742, 0.1286) }, -- 76516865221114: 갈라진 바닥 다시(판돌이 맞물리고 금은 가늘게)
	{ "ds_f5_moss", "HellMossA__Body", 25.3866, Vector3.new(-0.868, 23.6265, -4.978) }, -- 81149703068109: 검은 이끼(tools/floor5_moss.py, 투명 그림을 바른 얇은 판)
}
local MOSS = "rbxassetid://120625706965223" -- f5_moss.png
-- 앞 층 모형과 이름이 겹치는 것
local RENAME = { HouseWalls = "BurntWalls", HouseRoof = "BurntRoof", HouseFloor = "BurntFloor" }
-- 거울 유리를 다시 칠한 그림(12-26, 모형은 그대로): 처음 것은 거무스름한 금 때문에 돌처럼 보였음. 묶음 ds_f5_pics2b 73606112826290
local REPAINT = { ShardWallA = 72611954369071, ShardWallB = 95721230256466, ShardWallC = 123632150657069, ShardCornerA = 100251430020339, ShardCornerB = 97548128560204, LeanShardA = 113838279316878, LeanShardB = 101171158166365, ShardHeap = 131535233360131, ShardPole = 132874333030577, FloatShards = 114904353175391,
	-- 벼랑 끝 윗면을 바닥 그림으로 · 원반 테두리와 비석을 어둡게(tools/floor5_touch.py, 묶음 ds_f5_touch 130782238236580)
	HellBrinkA = 117858752380622, HellBrinkB = 87470346215359, FrostBrink = 129891733155258, ShardBrink = 109629935778918, SoulStele = 125812857648965,
	DiscRingH = 130423027561180, DiscRingW = 82270464793420, DiscRingS = 113344522331186, CrackGround = 124534744617015, TrayRimA = 100254701010192, TrayRimB = 126347122819950, -- 둘째 묶음 ds_f5_touch2 82581078375533
	-- 망령의 협곡 바위의 푸른 기를 덜어냄(셋째 묶음 ds_f5_touch3 74017974865145). 붉은 하늘 석 장은 ds_f5_sky7 123700639201493(Config/Floor5.SKY.WASTE)
	LeanRock = 103718923795450, MistHole = 130877657892311, RockFall = 96013930515628, SwordCairn = 87359654603947, WailBrink = 105827286059588, WailCornerA = 72711566857408, WailCornerB = 110325257178316, WailSpan = 91028066537997, WailWallA = 119269575109115, WailWallB = 100451137510454, WailWallC = 80976959986677 }
-- 스스로 빛날 데(달아오른 금 · 용암 · 거울 조각 · 거울면) 그림과 세기: 있으면 SurfaceAppearance 로 바꿔 단다
local GLOWMAP = {
	BeastBed = { 98467742935085, 1.6 }, BlackFireTree = { 72939039103465, 1.5 }, BlackFireTreeB = { 131891465057358, 1.5 }, BurnStump = { 107233607716058, 1.6 }, ClawBoulder = { 115790704703483, 1.7 }, FireVent5 = { 118048345141495, 1.6 },
	LavaCrust = { 131268668999411, 1.5 }, LavaFall = { 98692001776105, 1.5 }, LavaPool = { 74070202316616, 1.0 }, LavaStream = { 123220086369660, 1.0 }, MeltChain = { 73217556012105, 1.4 }, MirrorPiece = { 119193903275442, 1.0 }, RockBrazier = { 71808623956449, 1.4 },
	GlassHot = { 84667567013901, 0.9 }, GlassCold = { 115447496899886, 0.55 }, FrozenMirror = { 76334589938867, 0.28 }, StandMirror = { 133832520080074, 0.9 }, CeilVaultA = { 102413320761843, 1.1 }, CeilVaultB = { 80162816821804, 1.1 },
	ShardWallA = { 88315239623536, 0.7 }, ShardWallB = { 77566858427065, 0.7 }, ShardWallC = { 82409194887061, 0.7 }, BigShard = { 134091491901261, 0.7 }, LeanShardA = { 128314922621263, 0.7 }, LeanShardB = { 121759715561097, 0.7 }, ShardHeap = { 109301030431141, 0.6 }, ShardPole = { 76588149647657, 0.7 },
	MirrorGate = { 109477092472156, 0.7 }, BurstMirror = { 103040601768331, 0.7 }, FloatShards = { 136234426205673, 0.9 }, ShardCornerA = { 81719222260710, 0.7 }, ShardCornerB = { 115605417137728, 0.7 },
}
local M = Enum.Material
local rgb = Color3.fromRGB
local FIRE, SHUT = rgb(255, 116, 36), rgb(38, 38, 44)
local GLOW = { BurnStump = FIRE, CampCauldron = FIRE, CeilVaultA = rgb(255, 60, 50), ClawBoulder = FIRE, CrackSlab = rgb(232, 78, 20), FireVent5 = FIRE, GreatMirror = rgb(96, 60, 46), IronFireBowl = FIRE, MirrorPiece = FIRE, OrbBox = rgb(255, 70, 60), RockBrazier = FIRE, GhostLantern = rgb(150, 224, 255), RedLampPost = rgb(255, 66, 48), SoulStele = SHUT }
local PANE = { GhostLantern = rgb(150, 214, 236), RedLampPost = rgb(255, 70, 56) }
local LOOK = {
	Body = { M.Plaster, Color3.new(0.91, 0.886, 0.878) }, -- 그림이 구워진 몸. 앞 층 모형과 같은 밝기
	Glow = { M.Neon, rgb(255, 255, 255) }, Pane = { M.Glass, rgb(206, 224, 226), 0.55 }, Water = { M.Glass, rgb(120, 190, 218), 0.3 },
}
local function set(s) local t = {} for n in string.gmatch(s, "%w+") do t[n] = true end return t end
local STEPS = set("SoulDais DeadAltar HexCauseway DiscRingH DiscRingW DiscRingS SnowDrift AshDrift LavaCrust") -- 밟고 올라가는 것
local PARTS = set("BurntWalls BurntDoor BurntFloor AltarGate")
local CF = Enum.CollisionFidelity
local SS = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")
local props = SS.DungeonKit.Props
local made, parts, glows = 0, 0, 0

local function skin(p: MeshPart, name: string) -- 빛나는 그림이 있으면 SurfaceAppearance
	if REPAINT[name] then
		p.TextureID = "rbxassetid://" .. REPAINT[name]
	end
	local was = p:FindFirstChildOfClass("SurfaceAppearance")
	if was then
		was:Destroy()
	end
	if string.sub(name, 1, 8) == "HellMoss" then
		local s = Instance.new("SurfaceAppearance")
		s.ColorMap, s.AlphaMode = MOSS, Enum.AlphaMode.Transparency
		s.Parent = p
		p.DoubleSided = true
		return
	end
	local g = GLOWMAP[name]
	if not g or p.TextureID == "" then
		return
	end
	local s = Instance.new("SurfaceAppearance")
	s.ColorMap = p.TextureID
	s.AlphaMode = Enum.AlphaMode.Overlay
	s.Color = p.Color
	;(s :: any).EmissiveMaskContent = Content.fromUri("rbxassetid://" .. g[1])
	;(s :: any).EmissiveStrength = g[2]
	s.Parent = p
	glows += 1
end

for _, ref in REF do
	local model = SS:FindFirstChild(ref[1])
	if not model then
		continue
	end
	local r = model:FindFirstChild(ref[2], true) :: MeshPart
	local k = r.Size.X / ref[3]
	local by = {}
	for _, p in model:GetDescendants() do
		if p:IsA("MeshPart") then
			local name, mat = string.match(p.Name, "^(.-)__(.+)$")
			by[name] = by[name] or {}
			table.insert(by[name], { p, mat })
		end
	end
	for raw, list in by do
		local name = RENAME[raw] or raw
		local old = props:FindFirstChild(name)
		if old then
			old:Destroy()
		end
		local f = Instance.new("Model")
		f.Name = name
		for _, e in list do
			local p, mat = e[1]:Clone(), e[2]
			p:ClearAllChildren()
			local look = LOOK[mat]
			p.Name = mat
			p.Material, p.Color, p.Transparency = look[1], if mat == "Glow" then GLOW[name] or look[2] elseif mat == "Pane" then PANE[name] or look[2] else look[2], look[3] or 0
			if GLOW[name] == SHUT and mat == "Glow" then
				p.Material = M.Slate
			end
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.DoubleSided = name == "SoulStele" and mat == "Glow" -- 금이 안쪽을 보고 있음
			p.RenderFidelity = Enum.RenderFidelity.Automatic
			local off = r.CFrame:PointToObjectSpace(e[1].Position) / k + ref[4]
			p.Size = e[1].Size / k
			p.CFrame = CFrame.new(off)
			p:SetAttribute("Off", off)
			if mat == "Body" then
				skin(p, name)
			end
			p.Parent = f
			parts += 1
		end
		f.Parent = props
		for _, p in f:GetChildren() do -- 충돌 모양은 게임 안(ServerStorage)에 들어간 뒤에 정해야 남는다(밖에서 적으면 말없이 Default 로 되돌아감)
			p.CollisionFidelity = if p.Name ~= "Body" then CF.Box elseif PARTS[name] then CF.PreciseConvexDecomposition elseif STEPS[name] then CF.Default else CF.Hull
		end
		made += 1
		if made % 12 == 0 then
			task.wait()
		end
	end
end
-- 이미 만들어 둔 것에 다시 칠한 그림만 갈아 끼움(먼 모형도)
for name in REPAINT do
	local m = props:FindFirstChild(name)
	local far = RS.DungeonLod:FindFirstChild(name .. ".Body")
	if m then
		skin(m.Body, name)
	end
	if far then
		skin(far, name)
	end
end
-- 원반 땅의 돌 포장(그림 tools/floor5_tiles.py disc, 묶음 ds_f5_pics2a 126789277602060 의 둥근 판): 지름 61.2, 바닥에서 1.24 위. 색은 놓을 때 물들임(Floor5Scene PAVE)
local round = SS:FindFirstChild("ds_f5_pics2a") and SS.ds_f5_pics2a:FindFirstChild("f5_disc", true)
if round then
	local old = props:FindFirstChild("DiscTop")
	if old then
		old:Destroy()
	end
	local f = Instance.new("Model")
	f.Name = "DiscTop"
	local p = round:Clone()
	p:ClearAllChildren()
	p.Name, p.Material, p.Color = "Body", M.Plaster, rgb(255, 255, 255)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.DoubleSided = true, false, false, false, false, false
	p.Size, p.CFrame = Vector3.new(61.2, 0.06, 61.2), CFrame.new(0, 1.24, 0)
	p:SetAttribute("Off", Vector3.new(0, 1.24, 0))
	local s = Instance.new("SurfaceAppearance")
	s.ColorMap, s.NormalMap, s.AlphaMode = p.TextureID, "rbxassetid://118673655967630", Enum.AlphaMode.Overlay
	s.Parent = p
	p.Parent = f
	f.Parent = props
	p.CollisionFidelity = CF.Box
	made += 1
end
-- 먼 자리용 가벼운 모형 → ReplicatedStorage.DungeonLod 「모형.Body」
local lodN = 0
local dst = RS:FindFirstChild("DungeonLod")
local lod = SS:FindFirstChild("ds_f5_lod")
for _, src in if lod then lod:GetDescendants() else {} do
	local raw, mat = string.match(src.Name, "^(.-)__(.+)$")
	local name = raw and (RENAME[raw] or raw)
	local ref = name and src:IsA("MeshPart") and props:FindFirstChild(name) and props[name]:FindFirstChild(mat)
	if ref then
		local key = name .. "." .. mat
		local old = dst:FindFirstChild(key)
		if old then
			old:Destroy()
		end
		local c = src:Clone()
		c:ClearAllChildren()
		c.Name = key
		c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = true, false, false, false, false
		c.Size, c.TextureID, c.Material, c.Color = ref.Size, ref.TextureID, ref.Material, ref.Color
		c.CFrame = CFrame.new(0, -900, 0)
		local s = ref:FindFirstChildOfClass("SurfaceAppearance")
		if s then
			s:Clone().Parent = c
		end
		c.Parent = dst
		c.CollisionFidelity = CF.Box
		lodN += 1
	end
end
for _, n in { "ds_f5_props_1", "ds_f5_props_2", "ds_f5_props_3", "ds_f5_props_4", "ds_f5_tripo", "ds_f5_lod", "ds_f5_pics", "ds_f5_pics2a", "ds_f5_pics2b", "ds_f5_slab", "ds_f5_moss", "ds_f5_touch", "ds_f5_touch2", "ds_f5_touch3" } do
	local m = SS:FindFirstChild(n)
	if m then
		m:Destroy()
	end
end
return string.format("모형 %d, 부품 %d, 빛나는 그림 %d, 모두 %d, 먼 모형 %d", made, parts, glows, #props:GetChildren(), lodN)
