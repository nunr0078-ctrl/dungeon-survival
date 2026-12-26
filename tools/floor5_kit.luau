-- 5층 소품 모형을 ServerStorage.DungeonKit.Props 에 만든다(스튜디오 Edit 에서 한 번 실행). 앞서 아래 모델을 ServerStorage 에 같은 이름으로 넣어 둔다
--   ds_f5_props_1 135888539727087 · _2 105602022562567 · _3 109260039465304 (tools/floor5_paint.py merge) · ds_f5_tripo 138792556717195 (tools/floor5_tripo.py) · ds_f5_lod 106468394303854 (tools/floor5_lod.py)
--   다시 만든 것 ds_f5r_props 92067985639027 · ds_f5r_lod 121410655863137 · ds_f5r_moss 121608421093954 · ds_f5r_pics 122215781695247(빛나는 그림 열 · CrackGround)
--   먼 모형 ds_f5_low 78482534771956(제 그림) · ds_f5_low2 135818902013480(본 그림) (tools/floor5_low.py)
--   천장 구멍 ds_f5r_ceil 83846884693211(CeilRimA · B · CeilSky · CeilVaultA · B) · 빛나는 그림 ds_f5r_ceilpics 128344964448280
--   12-26 밤에 더한 것 ds_f5s_props 128227258177722 · 먼 모형 ds_f5s_low 114483112819501 · ds_f5s_low2 77085974606821 · 그림 ds_f5s_pics 70706830635450(CaveIce 의 빛나는 그림 · 재 바닥 · 잿빛 하늘)
--   12-26 저녁 벽 판 다시 ds_f5t_props 138144227140444 · 먼 모형 ds_f5t_low 114873849376639 · 빛나는 그림 ds_f5t_pics 101869967420021 · 71921855831422(용암 폭포) · 114686734496725(갈라진 땅)
--   그림 묶음 ds_f5_pics 85084680351702 (tools/pics_fbx.py: 빛나는 데를 고른 그림 E_* · 하늘 sky_*) — 번호는 아래 GLOWMAP 과 Config/Floor5.SKY 에 적음
-- 4층(tools/floor4_kit.luau)과 같은 방법: 로블록스가 크기를 제멋대로 바꾸므로 아는 부품 하나로 배율과 원점을 되짚음. 블렌더 (x, y, z) → 로블록스 (-x, z, y)
local REF = {
	{ "ds_f5_props_1", "AltarGate__Body", 18.5924, Vector3.new(-0.0438, 12.2752, 0.0289) },
	{ "ds_f5_props_2", "GreatMirror__Body", 24.4532, Vector3.new(-0.0276, 12.7441, -0.0211) },
	{ "ds_f5_props_3", "TrayRimA__Body", 26.8665, Vector3.new(-0.0252, 24.4358, 4.6204) },
	{ "ds_f5_tripo", "WailCliff__Body", 47.7, Vector3.new(0, 29.9015, 12) },
	{ "ds_f5_props_4", "BigShard__Body", 15.3288, Vector3.new(-0.1423, 12.3287, 0.4517) }, -- 127337952628364: 거울 유리를 다시 칠하며 펴진 자리가 달라진 넷(BigShard · BurstMirror · MirrorGate · ColossalStele). 앞의 묶음보다 뒤에 만들어 덮어씀
	{ "ds_f5_slab", "CrackSlab__Body", 17.737, Vector3.new(-0.2622, 0.1742, 0.1286) }, -- 76516865221114: 갈라진 바닥 다시(판돌이 맞물리고 금은 가늘게)
	{ "ds_f5r_props", "HellArch__Body", 55.4311, Vector3.new(-0.185, 17.7929, -0.276) }, -- 92067985639027: 시안과 견줘 약한 것 마흔 가지를 다시 만듦(12-26 2차: 네 협곡의 벽 · 서리 소품 · 나무 · 첨봉 · 천막 · 제단 …). 앞의 묶음보다 뒤에
	{ "ds_f5r_ceil", "CeilRimA__Body", 72.6042, Vector3.new(35.1009, 112.7029, -12.1862) }, -- 83846884693211: 천장 구멍 다시(시안 1: 부서진 바위 테 너머 분홍빛 하늘)
	{ "ds_f5s_props", "HexCliffA__Body", 49.6119, Vector3.new(0.0414, 21.194, -2.7141) }, -- 12-26 밤: 굴 어귀의 얼음(CaveIce) · 끝이 뾰족한 첨봉 · 재에 묻힌 돌길 · 용암호수의 돌기둥 벼랑 · 제단의 초
	{ "ds_f5t_props", "HellWallA__Body", 31.0364, Vector3.new(-0.0873, 29.8844, -3.4515) }, -- 138144227140444(12-26 저녁): 벽 판 열둘 · 두 폭포 · 굴 어귀를 다시. 처음 것은 왼쪽 옆면이 비어 뒤의 지형이 들여다보이고 오른쪽은 칼로 자른 듯했음 → 양옆이 부서진 바위 옆면으로 이웃 판 속까지 이어짐
	{ "ds_f5r_moss", "HellMossA__Body", 27.7528, Vector3.new(0.0236, 22.7954, -6.0788) }, -- 121608421093954: 검은 이끼(tools/floor5_moss.py, 투명 그림을 바른 얇은 판. 절벽 판이 바뀌면 이것도 다시). 처음 것 81149703068109
}
local MOSS = "rbxassetid://120625706965223" -- f5_moss.png
-- 앞 층 모형과 이름이 겹치는 것
local RENAME = { HouseWalls = "BurntWalls", HouseRoof = "BurntRoof", HouseFloor = "BurntFloor" }
-- 거울 유리를 다시 칠한 그림(12-26, 모형은 그대로): 처음 것은 거무스름한 금 때문에 돌처럼 보였음. 묶음 ds_f5_pics2b 73606112826290
local REPAINT = { ShardCornerA = 100251430020339, ShardCornerB = 97548128560204, LeanShardA = 113838279316878, LeanShardB = 101171158166365, ShardHeap = 131535233360131, ShardPole = 132874333030577, FloatShards = 114904353175391,
	-- 벼랑 끝 윗면을 바닥 그림으로 · 원반 테두리와 비석을 어둡게(tools/floor5_touch.py, 묶음 ds_f5_touch 130782238236580)
	HellBrinkA = 117858752380622, HellBrinkB = 87470346215359, ShardBrink = 109629935778918, SoulStele = 125812857648965,
	DiscRingH = 130423027561180, DiscRingW = 82270464793420, DiscRingS = 113344522331186, CrackGround = 100121972255840, TrayRimA = 100254701010192, TrayRimB = 126347122819950, -- 둘째 묶음 ds_f5_touch2 82581078375533
	-- 망령의 협곡 바위의 푸른 기를 덜어냄(셋째 묶음 ds_f5_touch3 74017974865145). 붉은 하늘 석 장은 ds_f5_sky7 123700639201493(Config/Floor5.SKY.WASTE)
	LeanRock = 103718923795450, MistHole = 130877657892311, SwordCairn = 87359654603947, WailBrink = 105827286059588, WailCornerA = 72711566857408, WailCornerB = 110325257178316,
	AshExplorer = 72709740196709 } -- 재로 굳은 탐험가: 숯덩이처럼 까맣던 것을 시안 64 의 잿빛 돌로
-- 스스로 빛날 데(달아오른 금 · 용암 · 거울 조각 · 거울면) 그림과 세기: 있으면 SurfaceAppearance 로 바꿔 단다
local GLOWMAP = {
	BeastBed = { 132052768794488, 1.6 }, BlackFireTree = { 116961070559960, 1.1 }, BlackFireTreeB = { 81250681700790, 1.1 }, BurnStump = { 107233607716058, 1.6 }, ClawBoulder = { 115790704703483, 1.7 }, FireVent5 = { 118048345141495, 1.6 },
	LavaCrust = { 131268668999411, 1.5 }, LavaFall = { 139543054404618, 1.5 }, LavaPool = { 74070202316616, 1.0 }, LavaStream = { 123220086369660, 1.0 }, MeltChain = { 73217556012105, 1.4 }, MirrorPiece = { 133378039925982, 1.0 }, RockBrazier = { 72019252081150, 1.4 },
	GlassHot = { 84667567013901, 0.9 }, GlassCold = { 115447496899886, 0.55 }, FrozenMirror = { 71074784985056, 0.28 }, StandMirror = { 133832520080074, 0.9 }, CeilRimA = { 134092249851546, 0.72 }, CeilRimB = { 91041787080967, 0.72 }, CeilSky = { 84937730643634, 0.75 }, CaveIce = { 131051623305855, 0.55 },
	ShardWallA = { 101581375065968, 0.35 }, ShardWallB = { 119815749009515, 0.35 }, ShardWallC = { 113580505598250, 0.35 }, BigShard = { 134091491901261, 0.45 }, LeanShardA = { 128314922621263, 0.5 }, LeanShardB = { 121759715561097, 0.5 }, ShardHeap = { 109301030431141, 0.45 }, ShardPole = { 76588149647657, 0.5 },
	GiantHorn = { 80171809214172, 1.4 }, MirrorGate = { 109477092472156, 0.45 }, BurstMirror = { 103040601768331, 0.5 }, FloatShards = { 136234426205673, 0.7 }, ShardCornerA = { 81719222260710, 0.45 }, ShardCornerB = { 115605417137728, 0.45 },
}
-- 그림에 곱하는 색: 시안과 재어 보니 게임에서 훨씬 밝던 것(12-26 밤). SurfaceAppearance.Color 로만 곱해짐
local TINT = {
	CrackGround = Color3.fromRGB(188, 200, 226), SoulDais = Color3.fromRGB(140, 146, 158), -- 무덤의 단: 시안 10 은 잿빛인데 하얗게 떴음(12-26 저녁)
	BurntWalls = Color3.fromRGB(188, 178, 172), BurntRoof = Color3.fromRGB(204, 194, 188),
	AshPathA = Color3.fromRGB(142, 154, 160), AshPathB = Color3.fromRGB(142, 154, 160), AshNeedleA = Color3.fromRGB(230, 240, 250), AshNeedleB = Color3.fromRGB(230, 240, 250),
	AshArch = Color3.fromRGB(214, 228, 240), AshDrift = Color3.fromRGB(196, 196, 192), AshTree = Color3.fromRGB(138, 140, 144), AshExplorer = Color3.fromRGB(172, 178, 184),
}
local LOWGLOW = { -- 먼 모형의 제 그림에 맞춘 빛남 그림(묶음 ds_f5_lowe 89862279939774)
	BeastBed = 100037708854754, BigShard = 116671353456560, BurnStump = 128077527078443, ClawBoulder = 82272320078620, ColossalStele = 101288898350971, FireVent5 = 122652970778763, LavaPool = 137204302082822, MirrorPiece = 97183357033763,
	RockBrazier = 124952802337606, ShardCornerA = 110895605882477, ShardCornerB = 95618221173029, ShardWallA = 86410343501648, ShardWallB = 133469566359814, ShardWallC = 96757418344881,
}
local M = Enum.Material
local rgb = Color3.fromRGB
local FIRE, SHUT = rgb(255, 116, 36), rgb(38, 38, 44)
local GLOW = { BurnStump = FIRE, CampCauldron = FIRE, ClawBoulder = FIRE, CrackSlab = rgb(232, 78, 20), FireVent5 = FIRE, GreatMirror = rgb(96, 60, 46), IronFireBowl = FIRE, MirrorPiece = FIRE, OrbBox = rgb(255, 70, 60), RockBrazier = FIRE, GhostLantern = rgb(150, 224, 255), RedLampPost = rgb(255, 66, 48), SoulStele = SHUT, AltarCandles = rgb(255, 178, 84) }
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
	local g, t = GLOWMAP[name], TINT[name]
	if not (g or t) or p.TextureID == "" then
		return
	end
	local s = Instance.new("SurfaceAppearance")
	s.ColorMap = p.TextureID
	s.AlphaMode = Enum.AlphaMode.Overlay
	s.Color = t or p.Color
	if g then
		(s :: any).EmissiveMaskContent = Content.fromUri("rbxassetid://" .. g[1])
		;(s :: any).EmissiveStrength = g[2]
		glows += 1
	end
	s.Parent = p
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
for name in TINT do -- 색만 누른 것
	local m, far = props:FindFirstChild(name), RS.DungeonLod:FindFirstChild(name .. ".Body")
	if m then
		skin(m.Body, name)
	end
	if far then
		skin(far, name)
	end
end
for name in REPAINT do
	local m = props:FindFirstChild(name)
	local far = RS.DungeonLod:FindFirstChild(name .. ".Body")
	if m then
		skin(m.Body, name)
	end
	if far and not far:GetAttribute("Own") then
		skin(far, name)
	end
end
-- 몬스터 거울의 기둥 돌 사이로 새는 불빛(시안 25): 처음 것은 돌보다 넓은 판이라 옆에서 보면 붉은 줄이 튀어나왔음 → 틈 속에만 있는 작은 판 넷
local gm = props:FindFirstChild("GreatMirror")
if gm then
	for _, c in gm:GetChildren() do
		if c.Name == "Glow" or c.Name == "Seam" then
			c:Destroy()
		end
	end
	for _, sx in { -1, 1 } do
		for _, e in { { 9.9, 5.96, 2.4, 2.8, -0.25 }, { 9.66, 9.86, 1.95, 2.35, -0.2 } } do
			local p = Instance.new("Part")
			p.Name, p.Material, p.Color = "Seam", M.Neon, rgb(226, 92, 34)
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			local off = Vector3.new(sx * e[1], e[2], e[5]) -- 앞으로 조금: 뒤쪽 모서리가 깎인 돌 밖으로 나오지 않게
			p.Size, p.CFrame = Vector3.new(e[3], 0.22, e[4]), CFrame.new(off)
			p:SetAttribute("Off", off)
			p.Parent = gm
		end
	end
	local far = RS.DungeonLod:FindFirstChild("GreatMirror.Glow")
	if far then
		far:Destroy()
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
for _, n in { "CeilVaultA.Body", "CeilVaultB.Body" } do -- 천장은 모양이 바뀌었고 면도 적어(반쪽 1,900) 먼 모형을 따로 두지 않음
	local old = dst:FindFirstChild(n)
	if old then
		old:Destroy()
	end
end
local lods = {}
for _, n in { "ds_f5_lod", "ds_f5r_lod", "ds_f5_low", "ds_f5_low2", "ds_f5s_low", "ds_f5s_low2", "ds_f5t_low" } do -- 둘째 = 다시 만든 마흔 가지(121410655863137) · 셋째 = 제 그림을 따로 구운 바위와 벽 · 넷째 = 이음매를 지켜 줄인 것(tools/floor5_low.py). 뒤의 것이 앞의 것을 갈아 끼움
	local m = SS:FindFirstChild(n)
	if m then
		table.move(m:GetDescendants(), 1, #m:GetDescendants(), #lods + 1, lods)
	end
end
for _, src in lods do
	local raw, mat = string.match(src.Name, "^(.-)__(.+)$")
	local name = raw and (RENAME[raw] or raw)
	local ref = name and src:IsA("MeshPart") and props:FindFirstChild(name) and props[name]:FindFirstChild(mat)
	if ref and string.sub(name, 1, 4) ~= "Ceil" then
		local key = name .. "." .. mat
		local old = dst:FindFirstChild(key)
		if old then
			old:Destroy()
		end
		local c = src:Clone()
		c:ClearAllChildren()
		c.Name = key
		c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = true, false, false, false, false
		local own = src:FindFirstAncestor("ds_f5_low") ~= nil or src:FindFirstAncestor("ds_f5s_low") ~= nil or src:FindFirstAncestor("ds_f5t_low") ~= nil
		c.Size, c.Material, c.Color = ref.Size, ref.Material, ref.Color
		c:SetAttribute("Own", own or nil)
		if not own then
			c.TextureID = ref.TextureID
		end
		c.CFrame = CFrame.new(0, -900, 0)
		local s = ref:FindFirstChildOfClass("SurfaceAppearance")
		if s and (not own or LOWGLOW[name]) then
			s = s:Clone()
			if own then
				s.ColorMap = c.TextureID
				;(s :: any).EmissiveMaskContent = Content.fromUri("rbxassetid://" .. LOWGLOW[name])
			end
			s.Parent = c
		end
		c.Parent = dst
		c.CollisionFidelity = CF.Box
		lodN += 1
	end
end
for _, n in { "ds_f5_props_1", "ds_f5_props_2", "ds_f5_props_3", "ds_f5_props_4", "ds_f5_tripo", "ds_f5_lod", "ds_f5_pics", "ds_f5_pics2a", "ds_f5_pics2b", "ds_f5_slab", "ds_f5_moss", "ds_f5_touch", "ds_f5_touch2", "ds_f5_touch3", "ds_f5r_props", "ds_f5r_lod", "ds_f5r_moss", "ds_f5r_pics", "ds_f5_low", "ds_f5_low2", "ds_f5_lowe", "ds_f5r_ceil", "ds_f5r_ceilpics", "ds_f5s_props", "ds_f5s_low", "ds_f5s_low2", "ds_f5s_pics", "ds_f5t_props", "ds_f5t_low", "ds_f5t_pics" } do
	local m = SS:FindFirstChild(n)
	if m then
		m:Destroy()
	end
end
return string.format("모형 %d, 부품 %d, 빛나는 그림 %d, 모두 %d, 먼 모형 %d", made, parts, glows, #props:GetChildren(), lodN)
