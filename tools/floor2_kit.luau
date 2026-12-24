-- 2층 소품 모형을 ServerStorage.DungeonKit.Props 에 만든다(스튜디오 Edit 에서 한 번 실행).
--   앞서: floor2_props.py · floor2_tripo.py 가 만든 FBX 셋을 모델로 올려 ServerStorage 에 아래 이름으로 넣어 둔다
--   ds_f2_props 75568696210538(큰 나무 BarkTree·Lookout·OldTree 는 120463181628800 에서 다시) · ds_f2_tripo_a 106622163697241 · ds_f2_tripo_b 95178449847800
--   고친 것(맨 나중에 덮어씀): ds_f2_fix 134667222007727(얇은 웅덩이 셋 · 덩굴 비석) · ds_f2_fix2 111348817099551(돌관 · 천 걸린 죽은 나무) · ds_f2_fix3 127723992462205(구덩이 둘레)
--   · ds_f2_tripo_fix 128074422782846(채도 낮춘 아홉: 석상 셋 · 골렘 · 해골 · 장의 수레 · 진흙 뼈 · 손수레 · 쓰레기 더미. 거석병은 옆에 붙어 있던 회색 덩어리도 뗌)
-- 넣으면 로블록스가 크기를 제멋대로 바꾸므로(가장 긴 변 2048) 아는 부품 하나로 배율과 원점을 되짚는다. 부품마다 속성 Off = 기준점(바닥 가운데)에서 떨어진 자리
local REF = { -- 기준 부품의 진짜 크기 X 와 자리(블렌더 json: size, c → (-cx, cz, cy))
	ds_f2_props = { "BarkTree__Wood", 14.3699, Vector3.new(-0.8779, 23.2163, -0.8175) },
	ds_f2_tripo_a = { "GiantSoldier__Body", 18.8921, Vector3.new(0, 10.7, 0) },
	ds_f2_tripo_b = { "OldTreeT__Body", 33.829, Vector3.new(0, 10.7, 0) },
}
local FIXES = { -- 앞의 것 위에 덮어씀
	ds_f2_fix = { "SteleIvy__Rock", 8.1294, Vector3.new(-0.2484, 4.7974, 0.0414) },
	ds_f2_fix2 = { "StoneCoffin__Rock", 15.1361, Vector3.new(-0.1527, 2.3496, -2.1541) },
	ds_f2_fix3 = { "PitRim__Rock", 15.5076, Vector3.new(0.0142, 0.1167, -0.2006) },
	ds_f2_tripo_fix = { "GiantSoldier__Body", 13.7627, Vector3.new(0, 10.7, 0) },
}
local M = Enum.Material
local C = Color3.new
local LOOK = { -- 1층 모형과 같은 재질. Body(트리포 그림)·Canopy 는 Plaster: SmoothPlastic 이면 약한 햇빛에도 젖은 듯 번들거림. Rock · Earth · Canopy 는 놓을 때 구역 색으로 물들임(server/Floor2Props)
	Iron = { M.Metal, C(0.769, 0.761, 0.753) }, Rock = { M.Basalt, C(0.98, 0.957, 0.941) }, Bone = { M.SmoothPlastic, C(1, 1, 1) }, Dark = { M.SmoothPlastic, C(1, 1, 1) }, Dirt = { M.Ground, C(0.886, 0.886, 0.902) },
	Wood = { M.Wood, C(0.769, 0.8, 0.831) }, Rope = { M.Fabric, C(0.839, 0.847, 0.863) }, Cloth = { M.Fabric, C(0.784, 0.792, 0.808) }, Leaf = { M.SmoothPlastic, C(1, 1, 1) }, Moss = { M.Grass, C(1, 1, 1) }, Glow = { M.SmoothPlastic, C(1, 1, 1) },
	Water = { M.Glass, C(1, 1, 1) }, Body = { M.Plaster, C(0.91, 0.886, 0.878) }, Earth = { M.Ground, C(1, 1, 1) }, Canopy = { M.Plaster, C(1, 1, 1) }, Stain = { M.SmoothPlastic, C(1, 1, 1) }, Wax = { M.SmoothPlastic, C(1, 1, 1) },
}
local THROUGH = { RockArch = 1, CaveMouth = 1, StoneGate = 1, WallLong = 1, WindArch = 1, BuriedDoor = 1, RootArch = 1, WallCorner = 1, StickCage = 1, HobTent = 1, KobTent = 1, TombHouse = 1, LeanSlabs = 1, Lookout = 1, RockOverhang = 1 } -- 사이로 지나다니는 것: 충돌 모양을 촘촘하게
local HULL = { CliffA = 1, CliffB = 1, CliffC = 1, CliffClaw = 1, CliffCorner = 1, StandA = 1, StandB = 1, RockNeedle = 1 }
local SS = game:GetService("ServerStorage")
local props = SS.DungeonKit.Props
local made, parts = 0, 0
local ORDER = {}
for _, list in { REF, FIXES } do
	for src, ref in list do
		table.insert(ORDER, { src, ref })
	end
end
for _, o in ORDER do
	local src, ref = o[1], o[2]
	local model = SS:FindFirstChild(src)
	if not model then
		continue
	end
	local r = model:FindFirstChild(ref[1], true) :: MeshPart
	local k = r.Size.X / ref[2]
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
			local look = LOOK[mat]
			p.Name = mat
			p.Material, p.Color = look[1], look[2]
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.DoubleSided = mat == "Leaf" or mat == "Cloth" or name == "HobTent" or name == "KobTent" or name == "Hearse"
			p.RenderFidelity = Enum.RenderFidelity.Automatic
			local off = r.CFrame:PointToObjectSpace(e[1].Position) / k + ref[3]
			p.Size = e[1].Size / k
			p.CFrame = CFrame.new(off)
			if mat == "Rock" or mat == "Body" or mat == "Wood" then -- 크기를 바꾼 뒤에 정해야 남는다(먼저 정하면 Default 로 돌아감)
				p.CollisionFidelity = if THROUGH[name] then Enum.CollisionFidelity.PreciseConvexDecomposition elseif HULL[name] then Enum.CollisionFidelity.Hull else Enum.CollisionFidelity.Default
			end
			p:SetAttribute("Off", off)
			p.Parent = f
			parts += 1
		end
		f.Parent = props
		made += 1
	end
	task.wait()
end
-- 먼 나무(tools/floor2_lod.py → ds_f2_lod 102707026132974): 내 화면에서 멀리 있는 큰 나무 자리에 세움(client/FarCull). 크기·재질·색은 그때 원래 나무 것을 따라감
local lod = SS:FindFirstChild("ds_f2_lod")
if lod then
	local RS = game:GetService("ReplicatedStorage")
	local old = RS:FindFirstChild("DungeonLod")
	if old then
		old:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = "DungeonLod"
	for _, p in lod:GetDescendants() do
		local name, mat = string.match(p.Name, "^(.-)__(.+)$")
		local ref = name and p:IsA("MeshPart") and props:FindFirstChild(name) and props[name]:FindFirstChild(mat)
		if ref then
			local c = p:Clone()
			c:ClearAllChildren()
			c.Name = name .. "." .. mat
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = true, false, false, false, false
			c.Size, c.TextureID = ref.Size, ref.TextureID
			c.CollisionFidelity = Enum.CollisionFidelity.Box
			c.CFrame = CFrame.new(0, -900, 0)
			c.Parent = f
		end
	end
	f.Parent = RS
end
return string.format("모형 %d, 부품 %d, 모두 %d", made, parts, #props:GetChildren())
