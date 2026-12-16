-- 무기 21종(v3C, 트리포 → 블렌더 정리) → ReplicatedStorage.Weapons.<종류>_<1..6> 만들기 (12-17)
--   스튜디오 Edit 에서 실행. 재료: ServerStorage.DS_Weapons_v3C (모델 에셋 77690645934665, weapons_all.fbx)
--   ※ 로블록스 FBX 가져오기는 블렌더 (x,y,z) → 로블록스 (−x, z, y) 로 들어온다(=예상 (x, z, −y) 에서 Y축 180° 돈 것).
--     그래서 메시를 Grip 기준 bbox 가운데에 두고 Y축 180° 한 번 더 돌린다 → info.json 표시점(예상 좌표)과 맞음
--   단계: 1·2 = t1, 3·4 = t2, 5·6 = t3 모양. 짝수 단계는 색만 바꾼 텍스처(tiers/<종류>_tier2/4/6.png)
local SRC = game.ServerStorage:FindFirstChild("DS_Weapons_v3C")
assert(SRC, "ServerStorage.DS_Weapons_v3C 없음 — insert_asset 77690645934665")
local INFO = {
	sword_t1 = { c = Vector3.new(0.0000, 1.3690, 0.0000), marks = { Base = Vector3.new(0.000, 0.555, -0.000), Tip = Vector3.new(0.000, 3.219, -0.000) } },
	sword_t2 = { c = Vector3.new(0.0000, 1.2960, 0.0005), marks = { Base = Vector3.new(0.000, 0.629, -0.000), Tip = Vector3.new(0.000, 3.145, -0.000) } },
	sword_t3 = { c = Vector3.new(-0.0005, 1.3315, 0.0000), marks = { Base = Vector3.new(0.000, 0.592, -0.000), Tip = Vector3.new(0.000, 3.182, -0.000) } },
	mace_t1 = { c = Vector3.new(0.0000, 0.7940, 0.0000), marks = { Base = Vector3.new(0.000, 1.441, -0.000), Tip = Vector3.new(0.000, 1.993, -0.000) } },
	mace_t2 = { c = Vector3.new(0.0005, 0.8095, -0.0015), marks = { Base = Vector3.new(0.000, 1.385, -0.000), Tip = Vector3.new(0.000, 2.009, -0.000) } },
	mace_t3 = { c = Vector3.new(0.0000, 0.8040, 0.0000), marks = { Base = Vector3.new(0.000, 1.404, -0.000), Tip = Vector3.new(0.000, 2.004, -0.000) } },
	dagger_t1 = { c = Vector3.new(-0.0005, 0.6030, 0.0000), marks = { Base = Vector3.new(0.000, 0.333, -0.000), Tip = Vector3.new(0.000, 1.503, -0.000) } },
	dagger_t2 = { c = Vector3.new(0.0000, 0.5670, 0.0000), marks = { Base = Vector3.new(0.000, 0.369, -0.000), Tip = Vector3.new(0.000, 1.467, -0.000) } },
	dagger_t3 = { c = Vector3.new(0.0000, 0.5760, 0.0000), marks = { Base = Vector3.new(0.000, 0.360, -0.000), Tip = Vector3.new(0.000, 1.476, -0.000) } },
	shield_t1 = { c = Vector3.new(-0.2130, -0.1195, -0.0045), marks = { Center = Vector3.new(-0.476, 0.000, -0.000) } },
	shield_t2 = { c = Vector3.new(-0.2855, -0.1200, -0.0020), marks = { Center = Vector3.new(-0.624, 0.000, -0.000) } },
	shield_t3 = { c = Vector3.new(-0.1935, -0.1195, 0.0030), marks = { Center = Vector3.new(-0.439, 0.000, -0.000) } },
	spear_t1 = { c = Vector3.new(0.0015, 0.9830, -0.0015), marks = { Base = Vector3.new(0.000, 2.983, 0.000), Tip = Vector3.new(0.000, 3.933, -0.000) } },
	spear_t2 = { c = Vector3.new(0.0000, 0.9825, -0.0005), marks = { Base = Vector3.new(0.000, 2.983, 0.000), Tip = Vector3.new(0.000, 3.933, -0.000) } },
	spear_t3 = { c = Vector3.new(0.0000, 0.9875, 0.0005), marks = { Base = Vector3.new(0.000, 2.983, 0.000), Tip = Vector3.new(0.000, 3.933, -0.000) } },
	bow_t1 = { c = Vector3.new(-0.0310, -0.0010, -0.2265), marks = { Nock = Vector3.new(0.000, 0.000, -0.467), Rest = Vector3.new(0.000, 0.120, 0.078), TopTip = Vector3.new(0.000, 1.820, -0.467), BottomTip = Vector3.new(0.000, -1.820, -0.467) } },
	bow_t2 = { c = Vector3.new(0.0070, 0.0000, -0.1350), marks = { Nock = Vector3.new(0.000, 0.000, -0.409), Rest = Vector3.new(0.000, 0.120, 0.079), TopTip = Vector3.new(0.000, 1.820, -0.409), BottomTip = Vector3.new(0.000, -1.820, -0.409) } },
	bow_t3 = { c = Vector3.new(-0.0165, 0.0010, -0.1200), marks = { Nock = Vector3.new(0.000, 0.000, -0.418), Rest = Vector3.new(0.000, 0.120, 0.074), TopTip = Vector3.new(0.000, 1.820, -0.418), BottomTip = Vector3.new(0.000, -1.820, -0.418) } },
	staff_t1 = { c = Vector3.new(-0.0015, 0.8680, 0.0015), marks = { Base = Vector3.new(0.000, 2.670, 0.000), Tip = Vector3.new(0.000, 3.170, 0.000), Muzzle = Vector3.new(0.000, 3.170, 0.000) } },
	staff_t2 = { c = Vector3.new(-0.0015, 0.8675, 0.0000), marks = { Base = Vector3.new(0.000, 2.323, -0.000), Tip = Vector3.new(0.000, 2.895, -0.000), Muzzle = Vector3.new(0.000, 2.895, -0.000) } },
	staff_t3 = { c = Vector3.new(-0.0030, 0.8685, -0.0060), marks = { Base = Vector3.new(0.000, 2.167, -0.000), Tip = Vector3.new(0.000, 2.817, -0.000), Muzzle = Vector3.new(0.000, 2.817, -0.000) } },
}
local TEX = {
	sword = { 103295912827327, 72643403419005, 110902491042025 }, -- 단계 2·4·6
	mace = { 119361270563242, 106761425094656, 81427402895706 }, -- 단계 2·4·6
	dagger = { 132135796874211, 136057666094238, 123165297001291 }, -- 단계 2·4·6
	shield = { 107029553627801, 109235378243635, 92207549209004 }, -- 단계 2·4·6
	spear = { 130542093490980, 107974841194036, 132002719679408 }, -- 단계 2·4·6
	bow = { 87517523638370, 108761426446418, 129135623801450 }, -- 단계 2·4·6
	staff = { 134977145027770, 124690509388700, 70408830423584 }, -- 단계 2·4·6
}

local RS = game:GetService("ReplicatedStorage")
local lib = RS:FindFirstChild("Weapons") or Instance.new("Folder")
lib.Name = "Weapons"
lib.Parent = RS
lib:ClearAllChildren()
local made = {}
for kind, tex in TEX do
	for tier = 1, 6 do
		local t = math.ceil(tier / 2)
		local key = kind .. "_t" .. t
		local srcName = key
		if not SRC:FindFirstChild(srcName) then srcName = key .. ".001" end
		local src = SRC:FindFirstChild(srcName)
		local info = INFO[key]
		assert(src and info, key)
		local m = Instance.new("Model")
		m.Name = kind .. "_" .. tier
		local grip = Instance.new("Part")
		grip.Name = "Grip"
		grip.Size = Vector3.new(0.2, 0.2, 0.2)
		grip.Transparency = 1
		grip.Anchored = true
		grip.CanCollide = false
		grip.CanQuery = false
		grip.CanTouch = false
		grip.CFrame = CFrame.new()
		grip.Parent = m
		m.PrimaryPart = grip
		local mesh = src:Clone()
		mesh.Name = "Mesh"
		mesh.Anchored = true
		mesh.CanCollide = false
		mesh.CanQuery = false
		mesh.CanTouch = false
		mesh.CastShadow = false
		-- 방패는 블렌더에서 앞면이 실제로는 +X 였다(12-17 사용자 「방패 거꾸로 단 거 같은데」 — 끈·손잡이 있는 뒷면이 밖을 봄)
		--   → 방패만 180° 안 돌림: 앞면(쇠 징) = −X(팔 바깥), 뒷면 = Grip 쪽
		if kind == "shield" and t ~= 3 then -- 방패 1·2 모양: 블렌더 앞면이 +X 였음 / 3 모양(5·6단계)은 블렌더에서 따로 돌려 −X 라 다른 무기처럼 180°(12-17 사용자 「6단계 방패 앞뒤가 바뀌었잖아」)
			mesh.CFrame = grip.CFrame * CFrame.new(info.c)
		else
			mesh.CFrame = grip.CFrame * CFrame.new(info.c) * CFrame.Angles(0, math.pi, 0)
		end
		if kind == "shield" and t == 2 then -- 12-17 방패 3·4단계는 너무 오목해서(두께 0.67) 손잡이 막대가 보이고 팔에서 떨어져 보임 → 두께 60%
			mesh.Size = Vector3.new(mesh.Size.X * 0.6, mesh.Size.Y, mesh.Size.Z)
			local c = info.c
			mesh.CFrame = grip.CFrame * CFrame.new(0.05 - mesh.Size.X / 2, c.Y, c.Z)
			info = { c = info.c, marks = { Center = Vector3.new(0.05 - mesh.Size.X, 0, 0) } }
		end
		if tier % 2 == 0 then
			mesh.TextureID = "rbxassetid://" .. tex[tier / 2]
		end
		for _, ch in mesh:GetChildren() do ch:Destroy() end
		mesh.Parent = m
		for name, pos in info.marks do
			local a = Instance.new("Attachment")
			a.Name = name
			a.Position = pos
			a.Parent = grip
		end
		if kind == "staff" and not info.marks.Muzzle then
			local a = Instance.new("Attachment") a.Name = "Muzzle" a.Position = info.marks.Tip a.Parent = grip
		end
		if kind == "bow" then
			local n = info.marks.Nock
			local s = Instance.new("Part")
			s.Name = "String"
			s.Size = Vector3.new(0.035, 3.64, 0.035)
			s.CFrame = CFrame.new(n)
			s.Color = Color3.fromRGB(220, 214, 196)
			s.Material = Enum.Material.Fabric
			s.Transparency = 0.2
			s.Anchored = true
			s.CanCollide = false
			s.CanQuery = false
			s.CanTouch = false
			s.CastShadow = false
			s.Parent = m
		end
		m:SetAttribute("Src", "v3C " .. key)
		m.Parent = lib
		table.insert(made, m.Name)
	end
end
table.sort(made)
return #made .. " models: " .. table.concat(made, ",")
