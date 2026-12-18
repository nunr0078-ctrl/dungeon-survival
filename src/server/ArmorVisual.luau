-- 방어구가 몸에 보이게(12-18 밤, 사용자 「갑옷도 트리포 3D로 · 모자는 머리 위에 얹는 식 · 반지도」 「부위에 붙이기로 하고 몸 규격을 정해두자」)
--   몸 규격 = BodyStandard(로블록스 기본 블록 R15). 그 부위에 3D 조각을 용접해 붙인다(레이어드 옷 아님 — 몸이 하나라 이게 제일 단순하고 확실).
--   모델: ReplicatedStorage.Armor.<부위>_<h|l>_t<모양>[_R|_L] (트리포 33개 → 블렌더 정리 → FBX 6개, docs/ARMOR_SPEC.md)
--     모양 t1 = 단계 1·2, t2 = 3·4, t3 = 5·6. 짝수 단계는 같은 모양에 색만 바꾼 텍스처(TIER_TEX). 넘버스는 6단계 모양·색.
--   캐릭터 안 Model 「ArmorGear」에 넣어 은신(StealthLook)·다른 플레이어 화면에 같이 따라간다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local PlayerData = require(script.Parent.PlayerData)

local ArmorVisual = {}

-- 짝수 단계 텍스처(tools/armor/tier_recolor.py → 이미지 에셋). 키 = <부위>_<h|l>_tier<n> · ring_tier<n>
local TIER_TEX = {
	armor_h_tier2 = 103148330378948, armor_h_tier4 = 130340267597290, armor_h_tier6 = 93285424163055,
	armor_l_tier2 = 99308539796007, armor_l_tier4 = 106617942604571, armor_l_tier6 = 111882125393628,
	boots_h_tier2 = 77886530776957, boots_h_tier4 = 128129254606792, boots_h_tier6 = 136347689200244,
	boots_l_tier2 = 110750164044647, boots_l_tier4 = 107355966119470, boots_l_tier6 = 80201219465724,
	gloves_h_tier2 = 101025309744217, gloves_h_tier4 = 118629149152807, gloves_h_tier6 = 100550476928606,
	gloves_l_tier2 = 123561660246380, gloves_l_tier4 = 134866622025853, gloves_l_tier6 = 114228506305407,
	helm_h_tier2 = 113900732878316, helm_h_tier4 = 71427076938679, helm_h_tier6 = 70552083151753,
	helm_l_tier2 = 77004576720772, helm_l_tier4 = 102708616674520, helm_l_tier6 = 94188459772782,
	legs_h_tier2 = 115285281253810, legs_h_tier4 = 126617862379203, legs_h_tier6 = 110238128792486,
	legs_l_tier2 = 70503930386781, legs_l_tier4 = 104732455112662, legs_l_tier6 = 132312948891365,
	ring_tier2 = 136217582073669, ring_tier4 = 97506744863125, ring_tier6 = 115898122868288,
}

-- 붙이는 자리 — 12-18 밤 사용자 「몸 크기는 그대로, 그 부위 크기에 맞게 장비가 얹어지게」
--   몸 부위 크기(블록 R15)는 절대 안 바꾼다. 조각마다 「몸이 들어가는 통」의 실제 굵기(CORE = 겉 상자 대비 비율,
--   끈·버클·엄지·무릎판 같은 튀어나온 것 빼고 잰 값 — 블렌더에서 높이 띠별 3~97% 폭의 가운데값, assets/armor/core_fractions.json)가
--   「몸 부위 + 여유(MARGIN)」가 되게 겉 크기를 정한다 → 어느 모양이든 몸 위에 같은 두께로 얹힘.
--   덮는 몸 부위는 숨긴다(HIDE): 둥근 통은 네모난 블록 팔다리 모서리를 못 감싸서(모서리가 뚫고 나옴) — 통 굵기가 그 부위 크기라 겉 모습은 같다
local CORE = {
	armor_h_t1 = { 0.951, 0.895 },
	armor_h_t2 = { 0.940, 0.893 },
	armor_h_t3 = { 0.869, 0.933 },
	armor_l_t1 = { 0.885, 0.901 },
	armor_l_t2 = { 0.799, 0.912 },
	armor_l_t3 = { 0.885, 0.896 },
	boots_h_t1_L = { 0.837, 0.486 },
	boots_h_t1_R = { 0.673, 0.505 },
	boots_h_t2_L = { 0.857, 0.390 },
	boots_h_t2_R = { 0.845, 0.429 },
	boots_h_t3_L = { 0.742, 0.399 },
	boots_h_t3_R = { 0.730, 0.423 },
	boots_l_t1_L = { 0.656, 0.577 },
	boots_l_t1_R = { 0.646, 0.577 },
	boots_l_t2_L = { 0.710, 0.588 },
	boots_l_t2_R = { 0.716, 0.588 },
	boots_l_t3_L = { 0.835, 0.509 },
	boots_l_t3_R = { 0.828, 0.509 },
	gloves_h_t1_L = { 0.745, 0.776 },
	gloves_h_t1_R = { 0.744, 0.776 },
	gloves_h_t2_L = { 0.700, 0.799 },
	gloves_h_t2_R = { 0.698, 0.799 },
	gloves_h_t3_L = { 0.722, 0.834 },
	gloves_h_t3_R = { 0.729, 0.834 },
	gloves_l_t1_L = { 0.887, 0.778 },
	gloves_l_t1_R = { 0.897, 0.778 },
	gloves_l_t2_L = { 0.889, 0.806 },
	gloves_l_t2_R = { 0.884, 0.806 },
	gloves_l_t3_L = { 0.918, 0.709 },
	gloves_l_t3_R = { 0.912, 0.709 },
	helm_h_t1 = { 0.667, 0.698 },
	helm_h_t2 = { 0.895, 0.806 },
	helm_h_t3 = { 0.766, 0.840 },
	helm_l_t1 = { 0.820, 0.838 },
	helm_l_t2 = { 0.926, 0.882 },
	helm_l_t3 = { 0.922, 0.920 },
	legs_h_t1_L = { 0.840, 0.728 },
	legs_h_t1_R = { 0.830, 0.654 },
	legs_h_t2_L = { 0.865, 0.743 },
	legs_h_t2_R = { 0.887, 0.694 },
	legs_h_t3_L = { 0.808, 0.636 },
	legs_h_t3_R = { 0.853, 0.804 },
	legs_l_t1_L = { 0.850, 0.747 },
	legs_l_t1_R = { 0.843, 0.747 },
	legs_l_t2_L = { 0.766, 0.757 },
	legs_l_t2_R = { 0.772, 0.757 },
	legs_l_t3_L = { 0.836, 0.765 },
	legs_l_t3_R = { 0.835, 0.765 },
	ring_t1 = { 0.957, 0.914 },
	ring_t2 = { 0.928, 0.894 },
	ring_t3 = { 0.958, 0.919 },
}
local MARGIN = 0.06 -- 한쪽 여유(스터드)
local FIT = {}
local function coreSize(name: string, base: Vector3, wantX: number, wantZ: number): (number, number)
	local c = CORE[name] or { 0.85, 0.85 }
	return wantX / c[1], wantZ / c[2]
end
-- 투구: 머리(1.2)는 숨기지 않고 그 위에 씌운다. lift = 머리 윗면보다 투구 꼭대기가 얼마나 위 · yaw = 트리포가 옆을 앞으로 뽑은 것
local HELM = {
	helm_h_t1 = { lift = 0.42 }, -- 철모: 챙이 눈을 가려서 더 올림
	helm_l_t1 = { lift = 0.55, yaw = 90 }, -- 가죽 모자: 블렌더에서 챙이 옆(−X)을 봄 → 90° 돌림(그래서 CORE 가로·앞뒤를 바꿔 씀)
}
FIT.helm = function(head: BasePart, base: Vector3, name: string)
	local h = HELM[name] or {}
	local want = head.Size.X + MARGIN * 4 -- 머리는 안 숨기니 조금 더 여유
	local c = CORE[name] or { 0.85, 0.85 }
	local cx, cz = c[1], c[2]
	local bx, bz = base.X, base.Z
	if h.yaw then
		cx, cz, bx, bz = cz, cx, bz, bx
	end
	local sx, sz = want / (cx * bx), want / (cz * bz)
	local size = Vector3.new(bx * sx, base.Y * (sx + sz) / 2, bz * sz)
	if h.yaw then
		size = Vector3.new(size.Z, size.Y, size.X)
	end
	return size, CFrame.new(0, head.Size.Y / 2 + (h.lift or 0.3) - size.Y / 2, 0.03) * CFrame.Angles(0, math.rad(h.yaw or 0), 0)
end
FIT.armor = function(torso: BasePart, base: Vector3, name: string, lower: BasePart?)
	local ly = if lower then lower.Size.Y else 0.4
	local x, z = coreSize(name, base, torso.Size.X + MARGIN * 2, torso.Size.Z + MARGIN * 2)
	local h = torso.Size.Y + ly + 0.25 -- 윗몸 + 아랫몸 + 어깨끈
	return Vector3.new(x, h, z), CFrame.new(0, torso.Size.Y / 2 + 0.2 - h / 2, 0)
end
FIT.gloves = function(arm: BasePart, base: Vector3, name: string, hand: BasePart?)
	local hy = if hand then hand.Size.Y else 0.3
	local x, z = coreSize(name, base, arm.Size.X + MARGIN * 2, arm.Size.Z + MARGIN * 2)
	local h = arm.Size.Y + hy + 0.06
	return Vector3.new(x, h, z), CFrame.new(0, -arm.Size.Y / 2 - hy + h / 2 - 0.03, 0)
end
FIT.legs = function(leg: BasePart, base: Vector3, name: string)
	local x, z = coreSize(name, base, leg.Size.X + MARGIN * 2, leg.Size.Z + MARGIN * 2)
	return Vector3.new(x, leg.Size.Y + 0.06, z), CFrame.new(0, 0.02, 0)
end
-- 장화: 각반이 없으면 아래다리도 숨기고 무릎까지 올라오는 장화 · 각반이 있으면 발 + 정강이 아래만(각반 아랫단을 덮음)
FIT.boots = function(foot: BasePart, base: Vector3, name: string, leg: BasePart?, eq)
	local ly = if leg then leg.Size.Y else 1.2
	local x, z = coreSize(name, base, foot.Size.X + MARGIN * 2, foot.Size.Z + MARGIN * 2)
	x = math.min(x, 1.5) -- 밑창이 넓게 퍼진 모양은 너무 넓어지지 않게
	z = math.min(z, 1.8) -- 앞코
	local h = if eq.legs then foot.Size.Y + ly * 0.55 else foot.Size.Y + ly + 0.04
	local bottom = -foot.Size.Y / 2 - 0.02
	return Vector3.new(x, h, z), CFrame.new(0, bottom + h / 2, -(z - foot.Size.Z) * 0.35)
end
FIT.ring = function(arm: BasePart, base: Vector3, name: string, _x, eq) -- 손목 띠(블록 손에는 손가락이 없어서) · 장갑과 같이 아래팔에 붙여 손 동작에 안 흔들리게
	-- 장갑을 끼면 손목 통(팔 + 여유)에 맞게, 맨팔이면 네모난 팔 모서리를 감싸게(대각선 √2배)
	local w = if eq.gloves then arm.Size.X + MARGIN * 2 + 0.16 else arm.Size.X * 1.48
	return Vector3.new(w, 0.3, w), CFrame.new(0, -arm.Size.Y / 2 + 0.05, 0)
end
ArmorVisual.FIT = FIT

-- 부위 → (붙일 몸 부위, 좌우)
local PARTS = {
	helm = { { "Head" } },
	armor = { { "UpperTorso", nil, "LowerTorso" } },
	gloves = { { "RightLowerArm", "_R", "RightHand" }, { "LeftLowerArm", "_L", "LeftHand" } },
	legs = { { "RightLowerLeg", "_R" }, { "LeftLowerLeg", "_L" } },
	boots = { { "RightFoot", "_R", "RightLowerLeg" }, { "LeftFoot", "_L", "LeftLowerLeg" } },
	ring = { { "RightLowerArm" } },
}
-- 갑옷이 덮어 숨기는 몸 부위(좌우는 PARTS 순서와 같게) — 투구는 머리 장식(모자·머리카락·얼굴 장식·종족 머리 장식)을 숨긴다
local HIDE = {
	armor = { "UpperTorso", "LowerTorso" },
	gloves = { "RightLowerArm", "RightHand", "LeftLowerArm", "LeftHand" },
	legs = { "RightLowerLeg", "LeftLowerLeg" },
	boots = { "RightFoot", "LeftFoot" },
}
local SLOTS = { "helm", "armor", "gloves", "legs", "boots", "ring" }

local function shapeTier(item): number
	return if item.numbers then 6 else math.clamp(item.tier or 1, 1, 6)
end

-- item → 모델 이름(좌우 빼고) · 텍스처 키
local function names(item): (string, string?)
	local tier = shapeTier(item)
	local t = math.ceil(tier / 2)
	local base = if item.slot == "ring" then "ring" else item.slot .. "_" .. (if item.heavy then "h" else "l")
	local key = if tier % 2 == 0 then base .. "_tier" .. tier else nil
	return base .. "_t" .. t, key
end
ArmorVisual.names = names

local function equippedArmor(d): { [string]: any }
	local byUid = {}
	for _, it in d.equipment or {} do
		byUid[it.uid] = it
	end
	local out = {}
	for _, slot in SLOTS do
		local uid = d.equipped and d.equipped[slot]
		local it = uid and byUid[uid]
		if it and it.slot == slot then
			out[slot] = it
		end
	end
	return out
end

-- 한 부위 조각을 붙인다(개발 미리보기에서도 씀: ArmorVisual.put(char, "helm", item))
function ArmorVisual.put(char: Model, folder: Instance, item, eq: { [string]: any }?)
	local lib = ReplicatedStorage:FindFirstChild("Armor")
	if not lib then
		return
	end
	local name, texKey = names(item)
	for _, spec in PARTS[item.slot] or {} do
		local body = char:FindFirstChild(spec[1])
		local src = lib:FindFirstChild(name .. (spec[2] or ""))
		if body and body:IsA("BasePart") and src then
			local p = src:Clone()
			local base = src:GetAttribute("BaseSize") or src.Size
			local extra = spec[3] and char:FindFirstChild(spec[3]) or nil
			local size, at = FIT[item.slot](body, base, name .. (spec[2] or ""), extra, eq or {})
			p.Size = size
			if texKey and TIER_TEX[texKey] then
				p.TextureID = "rbxassetid://" .. TIER_TEX[texKey]
			end
			p.Anchored = false
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Massless = true
			p.CastShadow = item.slot ~= "helm" -- 투구 그림자가 얼굴을 까맣게 덮어서
			p.Name = item.slot .. (spec[2] or "")
			p.CFrame = body.CFrame * at
			local w = Instance.new("Weld")
			w.Part0 = body
			w.Part1 = p
			w.C0 = at
			w.Parent = p
			p.Parent = folder
		end
	end
end

local function hide(inst: Instance)
	if inst:IsA("BasePart") and inst:GetAttribute("ArmorOrigT") == nil then
		inst:SetAttribute("ArmorOrigT", inst.Transparency)
		inst.Transparency = 1
	end
end

local function restoreAll(char: Model)
	for _, d in char:GetDescendants() do
		local t = d:GetAttribute("ArmorOrigT")
		if t ~= nil and d:IsA("BasePart") then
			d.Transparency = t
			d:SetAttribute("ArmorOrigT", nil)
		end
	end
end

local HEAD_ACC = { [Enum.AccessoryType.Hat] = true, [Enum.AccessoryType.Hair] = true, [Enum.AccessoryType.Face] = true }

local function hideHeadDeco(char: Model)
	local head = char:FindFirstChild("Head")
	for _, a in char:GetChildren() do
		if a:IsA("Accessory") and HEAD_ACC[a.AccessoryType] then
			for _, p in a:GetDescendants() do
				hide(p)
			end
		end
	end
	local race = char:FindFirstChild("RaceAccents")
	if race and head then
		for _, p in race:GetDescendants() do
			if p:IsA("BasePart") and (p.Position - head.Position).Magnitude < 1.8 then
				hide(p)
			end
		end
	end
end
ArmorVisual.restoreAll = restoreAll

local signatures: { [Player]: string } = {}

function ArmorVisual.refresh(player: Player, force: boolean?)
	local char = player.Character
	local d = PlayerData.get(player)
	if not char or not d or not char:GetAttribute("BodyStd") then
		return
	end
	local eq = equippedArmor(d)
	local parts = {}
	for _, slot in SLOTS do
		local it = eq[slot]
		table.insert(parts, if it then string.format("%s:%s:%s:%s", it.uid, tostring(it.tier), tostring(it.heavy), tostring(it.numbers)) else "-")
	end
	local s = table.concat(parts, "|")
	local folder = char:FindFirstChild("ArmorGear")
	if not force and signatures[player] == s and folder then
		return
	end
	signatures[player] = s
	if folder then
		folder:Destroy()
	end
	restoreAll(char)
	for slot, list in HIDE do
		if eq[slot] then
			for _, n in list do
				local b = char:FindFirstChild(n)
				if b then
					hide(b)
				end
			end
		end
	end
	if eq.boots and not eq.legs then -- 각반 없이 장화만: 무릎까지 오는 장화가 아래다리를 대신함
		for _, n in { "RightLowerLeg", "LeftLowerLeg" } do
			local b = char:FindFirstChild(n)
			if b then
				hide(b)
			end
		end
	end
	if eq.helm then
		hideHeadDeco(char)
	end
	folder = Instance.new("Model")
	folder.Name = "ArmorGear"
	for _, slot in SLOTS do
		if eq[slot] then
			ArmorVisual.put(char, folder, eq[slot], eq)
		end
	end
	folder.Parent = char
end

function ArmorVisual.start()
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function(char)
			char:WaitForChild("Humanoid", 10)
			require(script.Parent.BodyStandard).wait(char)
			task.wait(0.2)
			ArmorVisual.refresh(player, true)
		end)
		if player.Character then
			task.defer(ArmorVisual.refresh, player, true)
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

return ArmorVisual
