-- 3층 소품 모형을 ServerStorage.DungeonKit.Props 에 만든다(스튜디오 Edit 에서 한 번 실행). 앞서 FBX 다섯을 모델로 올려 ServerStorage 에 아래 이름으로 넣어 둔다
--   ds_f3_props_1 127526824458411 · _2 113583471318564 · _3 100869867713748 (tools/floor3_paint.py merge) · ds_f3_tripo 129253807200373 (tools/floor3_tripo.py) · ds_f3_lod 80887778083653 (tools/floor3_lod.py)
-- 2층과 같은 방법: 로블록스가 크기를 제멋대로 바꾸므로 아는 부품 하나로 배율과 원점을 되짚음. 블렌더 (x, y, z) → 로블록스 (-x, z, y)
local REF = {
	{ "ds_f3_props_1", "GlowTree__Body", 26.6583, Vector3.new(-0.1416, 16.7377, -0.4068) },
	{ "ds_f3_props_2", "SpireWallA__Body", 32.3471, Vector3.new(3.5561, 13.3153, 2.2997) },
	{ "ds_f3_props_3", "StoneBridge__Body", 16.2763, Vector3.new(-0.0047, 0.9002, -0.0007) },
	{ "ds_f3_tripo", "BentTree__Body", 19.3973, Vector3.new(0, 12.6, 0) },
	-- 고친 것(맨 나중에 덮어씀)
}
local M = Enum.Material
local rgb = Color3.fromRGB
local FIRE = rgb(255, 104, 30)
local GLOW = { GlowTree = rgb(170, 112, 255), LightTree = rgb(192, 150, 255), ThornArch = rgb(132, 84, 214), WitchLantern = rgb(202, 158, 255), FishLamp = rgb(208, 230, 84), ManaGem = rgb(224, 96, 74), Hearth = FIRE, BigFire = FIRE, OrcForge = FIRE, StoneBrazier = FIRE }
local LOOK = {
	Body = { M.Plaster, Color3.new(0.91, 0.886, 0.878) }, -- 그림이 구워진 몸. 2층 트리포 모형과 같은 밝기
	Glow = { M.Neon, rgb(255, 255, 255) }, Pane = { M.Glass, rgb(186, 156, 240), 0.55 }, Water = { M.Glass, rgb(44, 62, 66), 0.2 },
}
local function set(s) local t = {} for n in string.gmatch(s, "%w+") do t[n] = true end return t end
local THROUGH = set("PortalDais ThornArch ArchWall DomeShard GrandStair OrcAltar ColumnFallen TuskGate Hearth") -- 밟고 지나다니는 것: 충돌 모양을 촘촘하게
local PARTS = set("FingerStump HexColumnsA HexColumnsB HexColumnsC WormBoulder DriftPile BigFishBones DryWall CandlePost RestBench BellPost WatchTower OrcForge GardenWell RoundTable")
local SOLID = set([[FirePost SpireChunk FairyNest SteelLedge LeanSlab FalconNest SlateCairn LizardHut LizardPost EggNest ReedBoat MudDome WreckBoat LedgeRock StoneStackA StoneStackB Shrine
	GiantColumnBroken Pedestal FeetPedestal StatuePray StatueKneel LogWall HideTent BigFire Barricade WarDrum MeatRack WeaponRack OfferTable StoneBrazier PebbleBasin OrcHero GardenFence GardenGate BenchApples BookShelf PatchBed]])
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
			local p, mat = e[1]:Clone(), e[2]
			p:ClearAllChildren()
			local look = LOOK[mat]
			p.Name = mat
			p.Material, p.Color, p.Transparency = look[1], if mat == "Glow" then GLOW[name] or look[2] else look[2], look[3] or 0
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.DoubleSided = false
			p.RenderFidelity = Enum.RenderFidelity.Automatic
			local off = r.CFrame:PointToObjectSpace(e[1].Position) / k + ref[4]
			p.Size = e[1].Size / k
			p.CFrame = CFrame.new(off)
			-- 크기를 바꾼 뒤에 정해야 남는다
			p.CollisionFidelity = if mat ~= "Body" then CF.Box elseif THROUGH[name] then CF.PreciseConvexDecomposition elseif PARTS[name] then CF.Default elseif SOLID[name] then CF.Hull else CF.Box
			p:SetAttribute("Off", off)
			p.Parent = f
			parts += 1
		end
		f.Parent = props
		made += 1
		if made % 12 == 0 then
			task.wait()
		end
	end
end
-- 먼 자리용 가벼운 모형 → ReplicatedStorage.DungeonLod 「모형.Body」
local lodN = 0
local lod = SS:FindFirstChild("ds_f3_lod")
if lod then
	local f = RS:FindFirstChild("DungeonLod")
	for _, p in lod:GetDescendants() do
		local name, mat = string.match(p.Name, "^(.-)__(.+)$")
		local ref = name and p:IsA("MeshPart") and props:FindFirstChild(name) and props[name]:FindFirstChild(mat)
		if ref then
			local key = name .. "." .. mat
			local old = f:FindFirstChild(key)
			if old then
				old:Destroy()
			end
			local c = p:Clone()
			c:ClearAllChildren()
			c.Name = key
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = true, false, false, false, false
			c.Size, c.TextureID = ref.Size, ref.TextureID
			c.CollisionFidelity = CF.Box
			c.CFrame = CFrame.new(0, -900, 0)
			c.Parent = f
			lodN += 1
		end
	end
end
for _, n in { "ds_f3_props_1", "ds_f3_props_2", "ds_f3_props_3", "ds_f3_tripo", "ds_f3_lod" } do
	local m = SS:FindFirstChild(n)
	if m then
		m:Destroy()
	end
end
return string.format("모형 %d, 부품 %d, 모두 %d, 먼 모형 %d", made, parts, #props:GetChildren(), lodN)
