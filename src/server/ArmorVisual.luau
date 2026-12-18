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

-- 붙이는 자리(부위 크기 기준, 블록 R15). size = 조각 크기(스터드), at = 부위 중심에서 조각 중심까지
--   12-18 흰 방 시험: 둥근 갑옷은 네모난 블록 팔다리를 감싸지 못하고 모서리가 뚫고 나온다 → 갑옷이 덮는 몸 부위는 숨기고(HIDE)
--   조각이 그 부위를 대신한다. 그래서 크기는 부위 크기와 거의 같게(조금 크게)
local FIT = {}
-- 투구별 따로: 폭(w) · 올림(lift) · 돌림(yaw — 트리포가 옆을 앞으로 뽑은 것: 가죽 모자 1단계 모양)
local HELM = {
	helm_h_t1 = { w = 2.25, lift = 0.5 }, -- 철모: 챙까지 폭, 챙이 눈을 가려서 더 올림
	helm_l_t1 = { w = 2.0, lift = 0.68, yaw = 90 }, -- 가죽 모자: 블렌더에서 챙이 옆(−X)을 봄 → 로블록스에서 90° 돌림 · 챙이 눈을 가려 0.68 올림
}
FIT.helm = function(head: BasePart, base: Vector3, name: string)
	local h = HELM[name] or {}
	local w = h.w or 1.95 -- 12-18 흰 방: 1.78 은 머리 윗면이 뚫고 나와 1.95
	local s = w / math.max(base.X, base.Z)
	local size = base * s
	return size, CFrame.new(0, head.Size.Y / 2 + (h.lift or 0.3) - size.Y / 2, 0.03) * CFrame.Angles(0, math.rad(h.yaw or 0), 0)
end
FIT.armor = function(torso: BasePart, base: Vector3, name: string)
	local size = Vector3.new(2.25, 2.2, 1.3)
	return size, CFrame.new(0, torso.Size.Y / 2 + 0.16 - size.Y / 2, 0)
end
FIT.gloves = function(arm: BasePart, base: Vector3, name: string, hand: BasePart?)
	local hy = if hand then hand.Size.Y else 0.3
	local size = Vector3.new(1.08, arm.Size.Y + hy + 0.05, 1.08)
	return size, CFrame.new(0, -arm.Size.Y / 2 - hy + size.Y / 2 - 0.02, 0)
end
FIT.legs = function(leg: BasePart, base: Vector3, name: string)
	local size = Vector3.new(1.05, leg.Size.Y + 0.05, 1.08)
	return size, CFrame.new(0, 0.02, 0)
end
FIT.boots = function(foot: BasePart, base: Vector3, name: string)
	local size = Vector3.new(1.12, 1.0, 1.42)
	return size, CFrame.new(0, -foot.Size.Y / 2 + size.Y / 2, -0.18)
end
FIT.ring = function(arm: BasePart, base: Vector3, name: string) -- 손목 띠(블록 손에는 손가락이 없어서) · 장갑과 같이 아래팔에 붙여 손 동작에 안 흔들리게
	local size = Vector3.new(1.18, 0.3, 1.18)
	return size, CFrame.new(0, -arm.Size.Y / 2 + 0.05, 0)
end
ArmorVisual.FIT = FIT

-- 부위 → (붙일 몸 부위, 좌우)
local PARTS = {
	helm = { { "Head" } },
	armor = { { "UpperTorso" } },
	gloves = { { "RightLowerArm", "_R", "RightHand" }, { "LeftLowerArm", "_L", "LeftHand" } },
	legs = { { "RightLowerLeg", "_R" }, { "LeftLowerLeg", "_L" } },
	boots = { { "RightFoot", "_R" }, { "LeftFoot", "_L" } },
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
function ArmorVisual.put(char: Model, folder: Instance, item)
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
			local size, at = FIT[item.slot](body, base, name, extra)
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
	if eq.helm then
		hideHeadDeco(char)
	end
	folder = Instance.new("Model")
	folder.Name = "ArmorGear"
	for _, slot in SLOTS do
		if eq[slot] then
			ArmorVisual.put(char, folder, eq[slot])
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
