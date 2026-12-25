-- 4층 소품 모형을 ServerStorage.DungeonKit.Props 에 만든다(스튜디오 Edit 에서 한 번 실행). 앞서 FBX 다섯을 모델로 올려 ServerStorage 에 아래 이름으로 넣어 둔다
--   ds_f4_props_1 119183132877648 · _2 93027515858051 · _3 97384163566919 (tools/floor4_paint.py merge) · ds_f4_statues 99824657287981 (tools/floor4_tripo.py → floor4_statues.py) · ds_f4_lod 135445781792678 (tools/floor4_lod.py)
--   12-25 밤 정원을 넓히며 더한 것 · 다시 만든 것: ds_f4_props_4 90572309635850 (floor4_paint merge InvTree,HangRoots,CellSkeleton,EarthCeil,HangGarden,BushRose,BushViolet,BushGreen,Wisteria,GrandIsle,MazePost,AxeSlot,FateRing,StatueStandEyes,StatueSitEyes) · ds_f4_lod_2 74655328336039. 있는 것만 넣으므로 따로 돌려도 됨
-- 3층(tools/floor3_kit.luau)과 같은 방법: 로블록스가 크기를 제멋대로 바꾸므로 아는 부품 하나로 배율과 원점을 되짚음. 블렌더 (x, y, z) → 로블록스 (-x, z, y)
local REF = {
	{ "ds_f4_props_1", "CornerPillar__Body", 12.6984, Vector3.new(0.0074, 23.9021, -0.0179) },
	{ "ds_f4_props_2", "Hourglass__Body", 9.2766, Vector3.new(-0.0277, 8.2750, -0.0479) },
	{ "ds_f4_props_3", "StairFlight__Body", 17.0623, Vector3.new(-0.0961, 11.9240, 23.9323) },
	{ "ds_f4_props_4", "GrandIsle__Body", 87.0419, Vector3.new(-0.9583, -20.5721, 0.0447) },
	{ "ds_f4_statues", "StatueGuard__Body", 9.5470, Vector3.new(0.0000, 9.9000, 0.0000) },
}
local M = Enum.Material
local rgb = Color3.fromRGB
local FIRE, SHUT = rgb(255, 116, 36), rgb(38, 38, 44)
local GLOW = { BossLeafL = rgb(96, 40, 18), BossLeafR = rgb(96, 40, 18), CircleStone = rgb(210, 44, 40), EmberHeap = rgb(255, 92, 30), ExitArch = rgb(130, 214, 255), FireGrate = FIRE, FireVent = FIRE, IronBrazier = FIRE, LavaCrack = FIRE, LavaSlab = FIRE, StatueStandEyes = rgb(140, 214, 232), StatueSitEyes = rgb(140, 214, 232),
	FifthStele = SHUT, KeyCourage = SHUT, KeyWisdom = SHUT, KeyEndurance = SHUT, KeyFate = SHUT }
local LOOK = {
	Body = { M.Plaster, Color3.new(0.91, 0.886, 0.878) }, -- 그림이 구워진 몸. 앞 층 모형과 같은 밝기
	Glow = { M.Neon, rgb(255, 255, 255) }, Pane = { M.Glass, rgb(206, 224, 226), 0.72 }, Water = { M.Glass, rgb(120, 190, 218), 0.3 },
}
local function set(s) local t = {} for n in string.gmatch(s, "%w+") do t[n] = true end return t end
local THROUGH = set("SteleDais") -- 밟고 올라가는 것: 충돌 모양을 촘촘하게
local PARTS = set("Niche StatueFallen BrokenShackle BigBones LoneDoor EyePillar GoatPole VineBench TerraceRim")
local HULL = set("PaleColumn StatueGuard RubbleHeap CampPot Backpack EmberHeap IceSpikesB SnowHeap RockingHorse CellSkeleton RustShackles IronBrazier SkullHeap SkullMount GemAltar BronzeGong GardenShears")
local CF = Enum.CollisionFidelity
local SS = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")
local props = SS.DungeonKit.Props
local made, parts = 0, 0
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
	for name, list in by do
		local old = props:FindFirstChild(name)
		if old then
			old:Destroy()
		end
		local f = Instance.new("Model")
		f.Name = name
		for _, e in list do
			if e[2] == "Body" and string.find(name, "Eyes$") then -- 눈만 있는 것: 몸은 굽는 도구가 요구하는 빈 조각
				continue
			end
			local p, mat = e[1]:Clone(), e[2]
			p:ClearAllChildren()
			local look = LOOK[mat]
			p.Name = mat
			p.Material, p.Color, p.Transparency = look[1], if mat == "Glow" then GLOW[name] or look[2] else look[2], look[3] or 0
			if GLOW[name] == SHUT and mat == "Glow" then
				p.Material = M.Slate
			end
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.DoubleSided = false
			p.RenderFidelity = Enum.RenderFidelity.Automatic
			local off = r.CFrame:PointToObjectSpace(e[1].Position) / k + ref[4]
			p.Size = e[1].Size / k
			p.CFrame = CFrame.new(off)
			p:SetAttribute("Off", off)
			p.Parent = f
			parts += 1
		end
		f.Parent = props
		for _, p in f:GetChildren() do -- 충돌 모양은 게임 안(ServerStorage)에 들어간 뒤에 정해야 남는다(밖에서 적으면 말없이 Default 로 되돌아감)
			p.CollisionFidelity = if p.Name ~= "Body" then CF.Box elseif THROUGH[name] then CF.PreciseConvexDecomposition elseif PARTS[name] then CF.Default elseif HULL[name] then CF.Hull else CF.Box
		end
		made += 1
		if made % 12 == 0 then
			task.wait()
		end
	end
end
-- 먼 자리용 가벼운 모형 → ReplicatedStorage.DungeonLod 「모형.Body」
local lodN = 0
local dst = RS:FindFirstChild("DungeonLod")
local function store(src, name, mat)
	local ref = props:FindFirstChild(name) and props[name]:FindFirstChild(mat)
	if not ref then
		return
	end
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
	c.Parent = dst
	c.CollisionFidelity = CF.Box
	lodN += 1
end
for _, n in { "ds_f4_lod", "ds_f4_lod_2" } do
	local lod = SS:FindFirstChild(n)
	for _, p in if lod then lod:GetDescendants() else {} do
		local name, mat = string.match(p.Name, "^(.-)__(.+)$")
		if name and p:IsA("MeshPart") then
			store(p, name, mat)
		end
	end
end
if SS:FindFirstChild("ds_f4_lod") then
	store(props.ArrowOne.Body, "ArrowOne", "Body") -- 날아가는 화살은 화면(client/Floor4Fx)이 직접 만듦
end
for _, n in { "ds_f4_props_1", "ds_f4_props_2", "ds_f4_props_3", "ds_f4_props_4", "ds_f4_statues", "ds_f4_lod", "ds_f4_lod_2" } do
	local m = SS:FindFirstChild(n)
	if m then
		m:Destroy()
	end
end
return string.format("모형 %d, 부품 %d, 모두 %d, 먼 모형 %d", made, parts, #props:GetChildren(), lodN)
