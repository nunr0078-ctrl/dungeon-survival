-- 장비가 캐릭터에 보이게(12-04, 5단계 범위): 착용한 무기를 손에, 방패를 왼손에 든다
--   지금은 블록으로 만든 임시 모양(종류별 실루엣 + 소재 단계 색, 넘버스는 붉은 빛). 갑옷 모양·진짜 모델은 6.5단계 그래픽 개편
--   캐릭터 안에 넣어서 은신(투명) 처리·다른 플레이어 화면에도 같이 따라간다
--   12-14 무기 규격(docs/WEAPON_SPEC.md): PrimaryPart 이름 Grip(= 쥐는 점·원점), +Y = 날·머리 쪽, 활은 −Z = 시위(몸 쪽).
--     무기 안에 표시점(Attachment) Base·Tip·Nock·Rest·TopTip·BottomTip·Muzzle·Center — 이펙트는 이걸 읽는다(Shared/WeaponMarks).
--     ReplicatedStorage.Weapons 에 「종류_단계」(넘버스는 「종류_numbers」, 없으면 「종류」) 모델이 있으면 그걸 복제해 쓴다 = 진짜 모델 자리.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local StatCalc = require(ReplicatedStorage.Shared.StatCalc)
local BowCarry = require(ReplicatedStorage.Shared.BowCarry)
local PlayerData = require(script.Parent.PlayerData)

local GearVisual = {}

local WOOD = Color3.fromRGB(92, 64, 40)
local GRIP = Color3.fromRGB(54, 40, 30)

local function colorOf(item): Color3
	if item.numbers then
		return Equipment.NUMBERS_COLOR
	end
	local t = Equipment.TIERS[item.tier or 1]
	return t and t.color or Color3.fromRGB(180, 180, 186)
end

-- 모델 안 부품: 무기 기준점(손잡이 = 원점), 위쪽(+Y)이 날·머리 방향
local function piece(model: Model, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.Metal
	if shape then
		p.Shape = shape
	end
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Anchored = false
	p.CastShadow = false
	p.Parent = model
	return p
end

-- 표시점(무기 모델 좌표, Grip 기준) — WEAPON_SPEC 2장
local function mark(root: BasePart, name: string, pos: Vector3)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = pos
	a.Parent = root
end

-- 진짜 모델(있으면): ReplicatedStorage.Weapons.<종류>_<단계> · <종류>_numbers · <종류> · shield_<단계> …
local function realModel(item): Model?
	local lib = ReplicatedStorage:FindFirstChild("Weapons")
	if not lib then
		return nil
	end
	local kind = if item.slot == "shield" then "shield" else (item.kind or "sword")
	local src = (item.numbers and lib:FindFirstChild(kind .. "_numbers")) or lib:FindFirstChild(kind .. "_" .. tostring(item.tier or 1)) or lib:FindFirstChild(kind)
	if not (src and src:IsA("Model")) then
		return nil
	end
	local m = src:Clone()
	local root = m.PrimaryPart or m:FindFirstChild("Grip", true)
	if not (root and root:IsA("BasePart")) then
		m:Destroy()
		return nil
	end
	m.PrimaryPart = root
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Massless = true
			p.CastShadow = false
			if p ~= root and not p:FindFirstChildWhichIsA("WeldConstraint") then
				local w = Instance.new("WeldConstraint")
				w.Part0 = root
				w.Part1 = p
				w.Parent = p
			end
		end
	end
	return m
end

local function build(item): Model
	local real = realModel(item)
	if real then
		return real
	end
	local m = Instance.new("Model")
	local c = colorOf(item)
	local O = CFrame.new()
	local root = piece(m, Vector3.new(0.22, 0.22, 0.22), O, GRIP, Enum.Material.Wood) -- 손잡이(기준 = 쥐는 점)
	root.Name = "Grip"
	root.Transparency = 1
	m.PrimaryPart = root
	local kind = item.kind or "sword"
	if item.slot == "shield" then
		piece(m, Vector3.new(0.25, 2.4, 2), O, c)
		piece(m, Vector3.new(0.3, 0.6, 0.6), O * CFrame.new(-0.05, 0, 0), GRIP, Enum.Material.Wood)
		mark(root, "Center", Vector3.new(-0.13, 0, 0)) -- 앞면(팔 바깥 = −X)
	elseif kind == "sword" then
		piece(m, Vector3.new(0.22, 0.8, 0.22), O, GRIP, Enum.Material.Wood) -- 손잡이
		piece(m, Vector3.new(0.9, 0.16, 0.25), O * CFrame.new(0, 0.48, 0), c) -- 가드
		piece(m, Vector3.new(0.12, 2.9, 0.32), O * CFrame.new(0, 2.0, 0), c) -- 날
		mark(root, "Base", Vector3.new(0, 0.56, 0))
		mark(root, "Tip", Vector3.new(0, 3.45, 0))
	elseif kind == "mace" then
		piece(m, Vector3.new(0.24, 2.2, 0.24), O * CFrame.new(0, 0.7, 0), GRIP, Enum.Material.Wood)
		piece(m, Vector3.new(0.8, 0.8, 0.8), O * CFrame.new(0, 1.95, 0), c, nil, Enum.PartType.Ball)
		mark(root, "Base", Vector3.new(0, 1.55, 0))
		mark(root, "Tip", Vector3.new(0, 2.35, 0))
	elseif kind == "spear" then
		piece(m, Vector3.new(0.18, 5.4, 0.18), O * CFrame.new(0, 1.4, 0), WOOD, Enum.Material.Wood)
		piece(m, Vector3.new(0.1, 0.9, 0.36), O * CFrame.new(0, 4.5, 0), c)
		mark(root, "Base", Vector3.new(0, 4.05, 0))
		mark(root, "Tip", Vector3.new(0, 4.95, 0))
	elseif kind == "dagger" then
		piece(m, Vector3.new(0.2, 0.55, 0.2), O, GRIP, Enum.Material.Wood)
		piece(m, Vector3.new(0.5, 0.12, 0.2), O * CFrame.new(0, 0.33, 0), c)
		piece(m, Vector3.new(0.1, 1.2, 0.26), O * CFrame.new(0, 0.98, 0), c)
		mark(root, "Base", Vector3.new(0, 0.39, 0))
		mark(root, "Tip", Vector3.new(0, 1.58, 0))
	elseif kind == "bow" then -- 가운데를 쥔다(위아래로 뻗음)
		piece(m, Vector3.new(0.2, 0.6, 0.2), O, GRIP, Enum.Material.Wood)
		piece(m, Vector3.new(0.18, 1.7, 0.18), O * CFrame.new(0, 1.05, -0.25) * CFrame.Angles(math.rad(-15), 0, 0), c, Enum.Material.Wood)
		piece(m, Vector3.new(0.18, 1.7, 0.18), O * CFrame.new(0, -1.05, -0.25) * CFrame.Angles(math.rad(15), 0, 0), c, Enum.Material.Wood)
		local s = piece(m, Vector3.new(0.04, 3.6, 0.04), O * CFrame.new(0, 0, -0.55), Color3.fromRGB(220, 214, 196), Enum.Material.Fabric)
		s.Name = "String" -- 당기는 동안은 클라이언트가 숨기고 손까지 꺾인 시위를 그린다(Vfx.nock)
		s.Transparency = 0.2
		mark(root, "Nock", Vector3.new(0, 0, -0.55)) -- 시위 가운데(몸 쪽)
		mark(root, "Rest", Vector3.new(0, 0.12, 0.1)) -- 화살이 얹히는 곳(과녁 쪽)
		mark(root, "TopTip", Vector3.new(0, 1.87, -0.47))
		mark(root, "BottomTip", Vector3.new(0, -1.87, -0.47))
	elseif kind == "staff" then -- 아래 1/3을 쥔다
		piece(m, Vector3.new(0.2, 5, 0.2), O * CFrame.new(0, 1.2, 0), c, Enum.Material.Wood)
		local orb = piece(m, Vector3.new(0.6, 0.6, 0.6), O * CFrame.new(0, 3.9, 0), Color3.fromRGB(170, 150, 255), Enum.Material.Neon, Enum.PartType.Ball)
		orb.Transparency = 0.15
		mark(root, "Base", Vector3.new(0, 3.3, 0))
		mark(root, "Tip", Vector3.new(0, 3.9, 0))
		mark(root, "Muzzle", Vector3.new(0, 4.3, 0))
	end
	if item.numbers then -- 넘버스: 은은한 붉은 빛
		local l = Instance.new("PointLight")
		l.Color = Equipment.NUMBERS_COLOR
		l.Range = 6
		l.Brightness = 0.8
		l.Parent = root
	end
	-- 모든 부품을 손잡이에 붙인다
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p ~= root then
			local w = Instance.new("WeldConstraint")
			w.Part0 = root
			w.Part1 = p
			w.Parent = p
		end
	end
	return m
end

-- 손에 붙이기: 오른손 무기는 앞쪽으로(+Y → 손의 앞), 활은 왼손에 세워서, 지팡이는 오른손에 세워서, 방패는 왼팔 바깥
local function attach(char: Model, model: Model, item, name: string, offhand: boolean?, rightShield: boolean?)
	local left = offhand == true or (item.slot == "shield" and not rightShield) or item.kind == "bow"
	local hand = char:FindFirstChild(if left then "LeftHand" else "RightHand") or char:FindFirstChild(if left then "Left Arm" else "Right Arm")
	if not hand or not hand:IsA("BasePart") then
		model:Destroy()
		return
	end
	local r6 = hand.Name == "Left Arm" or hand.Name == "Right Arm"
	local grip = CFrame.new(0, if r6 then -1 else -0.15, 0)
	local rot
	if item.slot == "shield" and rightShield then
		rot = CFrame.new(0.55, 0.3, 0) * CFrame.Angles(0, math.pi, 0) -- 12-16 방패 둘: 오른팔 바깥(왼팔 것을 좌우로 뒤집음) · 12-17 진짜 모델에 맞춰 0.55
	elseif item.slot == "shield" then
		rot = CFrame.new(-0.55, 0.3, 0) * CFrame.Angles(0, 0, math.rad(12)) -- 12-17 진짜 방패 모델: 0.45 는 어깨에 묻히고(「다 보이게」) 0.75 는 앞에서 보면 떨어져 보여서(「팔에 붙여」) 0.55 + 윗변을 바깥으로 12° 기울여 팔에 붙임
	elseif item.kind == "bow" then
		-- 12-14 궁수 동작 = 믹사모 모션 캡처: 활을 쥔 주먹의 −Z(엄지 쪽)가 활 위, 손 +Y(팔꿈치 쪽)가 시위(몸 쪽) — docs/WEAPON_SPEC.md 1장
		rot = CFrame.fromMatrix(Vector3.zero, Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1), Vector3.new(0, -1, 0))
	elseif item.kind == "staff" then
		rot = CFrame.new(0.2, 0, -0.1) * CFrame.Angles(math.rad(-60), 0, 0) -- 12-17 진짜 지팡이: 뒤로 기울어 팔·몸에 묻혀서(사용자 「앞으로 들어야」·「더 앞으로」) 앞으로 60° · 바깥 0.2
	else
		rot = CFrame.Angles(math.rad(-90), 0, 0) -- 날이 앞으로
	end
	-- 12-19 사용자 「무기가 너무 작다」 → 무기 전부 1.4배 · 방패는 전사만 1.4배, 마법사·도적이 든 방패는 1.2배(흰 방 비교 사진에서 고름)
	local sc = if item.slot == "shield" then (if char:GetAttribute("GearJob") == "Warrior" then 1.4 else 1.2) else 1.4
	model:ScaleTo(sc)
	model:SetAttribute("GearScale", sc)
	model.Name = name
	model:SetAttribute("Kind", item.kind)
	model:SetAttribute("HandC0", grip * rot) -- 12-14 활 메기: 손에 쥘 때의 자리(BowCarry 가 등 ↔ 손을 오갈 때 씀)
	model:PivotTo(hand.CFrame * grip * rot)
	local w = Instance.new("Weld")
	w.Name = "GripWeld"
	w.Part0 = hand
	w.Part1 = model.PrimaryPart
	w.C0 = grip * rot
	w.Parent = model.PrimaryPart
	model.Parent = char
	if item.kind == "bow" and name == "HeldWeapon" then
		BowCarry.set(char, false) -- 평소엔 등에(사용자 12-14 「등에 메는걸로」)
	end
end

local signatures: { [Player]: string } = {}

function GearVisual.refresh(player: Player, force: boolean?)
	local char = player.Character
	local d = PlayerData.get(player)
	if not char or not d then
		return
	end
	-- 12-16 양손 자유 장착: 오른손·왼손에 든 것(StatCalc.hands — 직업이 못 쓰는 것은 빠짐). 이름으로 클라이언트가 구분한다
	--   HeldWeapon = 오른손 무기 · HeldShield = 왼팔 방패 · HeldOffhand = 왼손 무기(쌍수) · HeldShieldR = 오른팔 방패(방패 둘)
	local right, left, grip = StatCalc.hands(d)
	local weapon = if right and right.slot == "weapon" then right else nil
	local shieldR = if right and right.slot == "shield" then right else nil
	local shield = if left and left.slot == "shield" then left else nil
	local offhand = if left and left.slot == "weapon" then left else nil
	local function sig(it)
		return if it then string.format("%s:%s:%s:%s", it.uid, tostring(it.kind), tostring(it.tier), tostring(it.numbers)) else "-"
	end
	-- (12-12 밤 쌍단검 시험 → 사용자: 「양손으로 하면 장비 제한이 생긴다, 다 들 수 있게」 → 되돌림. 도적 평타는 오른손 하나로)
	local s = sig(weapon) .. "|" .. sig(shield) .. "|" .. sig(offhand) .. "|" .. sig(shieldR) .. "|" .. tostring(d.job)
	char:SetAttribute("GearJob", d.job) -- 방패 크기가 직업 따라 달라서(attach 가 읽음)
	char:SetAttribute("Grip", grip) -- 드는 방식(2h·1h·ws·dual·s1·s2·none) — 클라이언트 동작 고르기
	if not force and signatures[player] == s and (weapon == nil or char:FindFirstChild("HeldWeapon")) and (shield == nil or char:FindFirstChild("HeldShield"))
		and (offhand == nil or char:FindFirstChild("HeldOffhand")) and (shieldR == nil or char:FindFirstChild("HeldShieldR")) then
		return
	end
	signatures[player] = s
	for _, n in { "HeldWeapon", "HeldShield", "HeldOffhand", "HeldShieldR" } do
		local old = char:FindFirstChild(n)
		if old then
			old:Destroy()
		end
	end
	if weapon then
		attach(char, build(weapon), weapon, "HeldWeapon")
	end
	if shield then
		attach(char, build(shield), shield, "HeldShield")
	end
	if offhand then
		attach(char, build(offhand), offhand, "HeldOffhand", true)
	end
	if shieldR then
		attach(char, build(shieldR), shieldR, "HeldShieldR", false, true)
	end
end

function GearVisual.start()
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function(char)
			char:WaitForChild("Humanoid", 10)
			require(script.Parent.BodyStandard).wait(char) -- 12-18 밤: 몸 규격 맞춘 뒤(손 부위가 바뀔 수 있어서)
			task.wait(0.2)
			GearVisual.refresh(player, true)
		end)
		if player.Character then
			task.defer(GearVisual.refresh, player, true)
		end
	end
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
	Players.PlayerAdded:Connect(onPlayer)
	Players.PlayerRemoving:Connect(function(p)
		signatures[p] = nil
	end)
	task.spawn(function() -- 활: 마지막 공격 뒤 BowCarry.HOLD 초 지나면 등으로
		while true do
			task.wait(0.2)
			for _, p in Players:GetPlayers() do
				BowCarry.tick(p.Character)
			end
		end
	end)
end

return GearVisual
