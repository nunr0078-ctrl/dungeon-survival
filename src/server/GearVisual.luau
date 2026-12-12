-- 장비가 캐릭터에 보이게(12-04, 5단계 범위): 착용한 무기를 손에, 방패를 왼손에 든다
--   지금은 블록으로 만든 임시 모양(종류별 실루엣 + 소재 단계 색, 넘버스는 붉은 빛). 갑옷 모양·진짜 모델은 6.5단계 그래픽 개편
--   캐릭터 안에 넣어서 은신(투명) 처리·다른 플레이어 화면에도 같이 따라간다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local StatCalc = require(ReplicatedStorage.Shared.StatCalc)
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

local function build(item): Model
	local m = Instance.new("Model")
	local c = colorOf(item)
	local O = CFrame.new()
	local root = piece(m, Vector3.new(0.22, 0.22, 0.22), O, GRIP, Enum.Material.Wood) -- 손잡이(기준)
	root.Transparency = 1
	m.PrimaryPart = root
	local kind = item.kind or "sword"
	if item.slot == "shield" then
		piece(m, Vector3.new(0.25, 2.4, 2), O, c)
		piece(m, Vector3.new(0.3, 0.6, 0.6), O * CFrame.new(-0.05, 0, 0), GRIP, Enum.Material.Wood)
	elseif kind == "sword" then
		piece(m, Vector3.new(0.22, 0.8, 0.22), O, GRIP, Enum.Material.Wood) -- 손잡이
		piece(m, Vector3.new(0.9, 0.16, 0.25), O * CFrame.new(0, 0.48, 0), c) -- 가드
		piece(m, Vector3.new(0.12, 2.9, 0.32), O * CFrame.new(0, 2.0, 0), c) -- 날
	elseif kind == "mace" then
		piece(m, Vector3.new(0.24, 2.2, 0.24), O * CFrame.new(0, 0.7, 0), GRIP, Enum.Material.Wood)
		piece(m, Vector3.new(0.8, 0.8, 0.8), O * CFrame.new(0, 1.95, 0), c, nil, Enum.PartType.Ball)
	elseif kind == "spear" then
		piece(m, Vector3.new(0.18, 5.4, 0.18), O * CFrame.new(0, 1.4, 0), WOOD, Enum.Material.Wood)
		piece(m, Vector3.new(0.1, 0.9, 0.36), O * CFrame.new(0, 4.5, 0), c)
	elseif kind == "dagger" then
		piece(m, Vector3.new(0.2, 0.55, 0.2), O, GRIP, Enum.Material.Wood)
		piece(m, Vector3.new(0.5, 0.12, 0.2), O * CFrame.new(0, 0.33, 0), c)
		piece(m, Vector3.new(0.1, 1.2, 0.26), O * CFrame.new(0, 0.98, 0), c)
	elseif kind == "bow" then -- 가운데를 쥔다(위아래로 뻗음)
		piece(m, Vector3.new(0.2, 0.6, 0.2), O, GRIP, Enum.Material.Wood)
		piece(m, Vector3.new(0.18, 1.7, 0.18), O * CFrame.new(0, 1.05, -0.25) * CFrame.Angles(math.rad(-15), 0, 0), c, Enum.Material.Wood)
		piece(m, Vector3.new(0.18, 1.7, 0.18), O * CFrame.new(0, -1.05, -0.25) * CFrame.Angles(math.rad(15), 0, 0), c, Enum.Material.Wood)
		local s = piece(m, Vector3.new(0.04, 3.6, 0.04), O * CFrame.new(0, 0, -0.55), Color3.fromRGB(220, 214, 196), Enum.Material.Fabric)
		s.Transparency = 0.2
	elseif kind == "staff" then -- 아래 1/3을 쥔다
		piece(m, Vector3.new(0.2, 5, 0.2), O * CFrame.new(0, 1.2, 0), c, Enum.Material.Wood)
		local orb = piece(m, Vector3.new(0.6, 0.6, 0.6), O * CFrame.new(0, 3.9, 0), Color3.fromRGB(170, 150, 255), Enum.Material.Neon, Enum.PartType.Ball)
		orb.Transparency = 0.15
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
local function attach(char: Model, model: Model, item, name: string, offhand: boolean?)
	local left = offhand == true or item.slot == "shield" or item.kind == "bow"
	local hand = char:FindFirstChild(if left then "LeftHand" else "RightHand") or char:FindFirstChild(if left then "Left Arm" else "Right Arm")
	if not hand or not hand:IsA("BasePart") then
		model:Destroy()
		return
	end
	local r6 = hand.Name == "Left Arm" or hand.Name == "Right Arm"
	local grip = CFrame.new(0, if r6 then -1 else -0.15, 0)
	local rot
	if item.slot == "shield" then
		rot = CFrame.new(-0.45, 0.3, 0) * CFrame.Angles(0, 0, 0)
	elseif item.kind == "bow" or item.kind == "staff" then
		rot = CFrame.new(0, 0, -0.1)
	else
		rot = CFrame.Angles(math.rad(-90), 0, 0) -- 날이 앞으로
	end
	model.Name = name
	model:PivotTo(hand.CFrame * grip * rot)
	local w = Instance.new("Weld")
	w.Part0 = hand
	w.Part1 = model.PrimaryPart
	w.C0 = grip * rot
	w.Parent = model.PrimaryPart
	model.Parent = char
end

local signatures: { [Player]: string } = {}

function GearVisual.refresh(player: Player, force: boolean?)
	local char = player.Character
	local d = PlayerData.get(player)
	if not char or not d then
		return
	end
	local weapon, shield
	for _, it in StatCalc.equippedItems(d) do -- 직업이 못 쓰는 무기·방패는 빠진 목록
		if it.slot == "weapon" then
			weapon = it
		elseif it.slot == "shield" then
			shield = it
		end
	end
	local function sig(it)
		return if it then string.format("%s:%s:%s:%s", it.uid, tostring(it.kind), tostring(it.tier), tostring(it.numbers)) else "-"
	end
	-- 도적 + 단검 = 쌍단검(12-12 밤): 왼손에도 같은 단검(보이기만, 직업 기본 공격 「쌍단검 4연타」 동작이 두 손을 번갈아 씀)
	local dual = weapon ~= nil and weapon.kind == "dagger" and d.job == "Rogue" and shield == nil
	local s = sig(weapon) .. "|" .. sig(shield) .. (if dual then "|dual" else "")
	if not force and signatures[player] == s and (weapon == nil or char:FindFirstChild("HeldWeapon")) and (shield == nil or char:FindFirstChild("HeldShield")) then
		return
	end
	signatures[player] = s
	for _, n in { "HeldWeapon", "HeldShield", "HeldOffhand" } do
		local old = char:FindFirstChild(n)
		if old then
			old:Destroy()
		end
	end
	if weapon then
		attach(char, build(weapon), weapon, "HeldWeapon")
		if dual then
			attach(char, build(weapon), weapon, "HeldOffhand", true)
		end
	end
	if shield then
		attach(char, build(shield), shield, "HeldShield")
	end
end

function GearVisual.start()
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function(char)
			char:WaitForChild("Humanoid", 10)
			task.wait(0.5)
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
end

return GearVisual
