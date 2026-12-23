-- 방어구가 몸에 보이게(12-18 밤, 사용자 「갑옷도 트리포 3D로 · 모자는 머리 위에 얹는 식 · 반지도」 「부위에 붙이기로 하고 몸 규격을 정해두자」)
--   몸 규격 = BodyStandard(로블록스 기본 블록 R15). 그 부위에 3D 조각을 용접해 붙인다(레이어드 옷 아님 — 몸이 하나라 이게 제일 단순하고 확실).
--   모델: ReplicatedStorage.Armor.<부위>_<h|l>_t<모양>[_R|_L] (트리포 33개 → 블렌더 정리 → FBX 6개, docs/ARMOR_SPEC.md)
--     모양 t1 = 단계 1·2, t2 = 3·4, t3 = 5·6. 짝수 단계는 같은 모양에 색만 바꾼 텍스처(TIER_TEX). 넘버스는 6단계 모양·색.
--   캐릭터 안 Model 「ArmorGear」에 넣어 은신(StealthLook)·다른 플레이어 화면에 같이 따라간다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerData = require(script.Parent.PlayerData)
local BodyStandard = require(script.Parent.BodyStandard)
local Looks = require(ReplicatedStorage.Shared.Config.Looks)

local ArmorVisual = {}

-- 짝수 단계 텍스처(tools/armor/tier_recolor.py → 이미지 에셋). 키 = <부위>_<h|l>_tier<n> · ring_tier<n>
-- 12-19: 장갑·각반·장화는 네모 상자에 다시 구운(bake) 텍스처라 1~6단계 전부 여기서 입힌다(홀수 = 구운 원본, 짝수 = 색만 바꾼 것)
local TIER_TEX = {
	armor_h_tier2 = 103148330378948, armor_h_tier4 = 130340267597290, armor_h_tier6 = 93285424163055,
	armor_l_tier2 = 99308539796007, armor_l_tier4 = 106617942604571, armor_l_tier6 = 111882125393628,
	helm_h_tier2 = 113900732878316, helm_h_tier4 = 71427076938679, helm_h_tier6 = 70552083151753,
	helm_l_tier2 = 77004576720772, helm_l_tier4 = 102708616674520, helm_l_tier6 = 94188459772782,
	ring_tier2 = 136217582073669, ring_tier4 = 97506744863125, ring_tier6 = 115898122868288,
	boots_h_tier1 = 101957943564192, boots_h_tier2 = 118550905614151, boots_h_tier3 = 118985924879040, boots_h_tier4 = 117192590217634, boots_h_tier5 = 106781679478863, boots_h_tier6 = 97245365864273,
	boots_l_tier1 = 81613530032271, boots_l_tier2 = 117878198858660, boots_l_tier3 = 77378843116976, boots_l_tier4 = 130472854835123, boots_l_tier5 = 99088528485059, boots_l_tier6 = 135489859644868,
	gloves_h_tier1 = 87945142831529, gloves_h_tier2 = 95612465795412, gloves_h_tier3 = 99967107215846, gloves_h_tier4 = 87333573127043, gloves_h_tier5 = 109793278898446, gloves_h_tier6 = 96010702774860,
	gloves_l_tier1 = 103495903623478, gloves_l_tier2 = 78620088279462, gloves_l_tier3 = 139831658245451, gloves_l_tier4 = 132459516426098, gloves_l_tier5 = 89097473437026, gloves_l_tier6 = 82847630908503,
	legs_h_tier1 = 134802629608698, legs_h_tier2 = 92958393560935, legs_h_tier3 = 87928494193921, legs_h_tier4 = 121360690272446, legs_h_tier5 = 99360851241261, legs_h_tier6 = 109341935363262,
	legs_l_tier1 = 133624232263567, legs_l_tier2 = 79923378249424, legs_l_tier3 = 104394812279041, legs_l_tier4 = 92197736458135, legs_l_tier5 = 86549625459801, legs_l_tier6 = 70437711025792,
}

-- 붙이는 자리 — 12-18 밤 사용자 「몸 크기는 그대로, 그 부위 크기에 맞게 장비가 얹어지게」
--   몸 부위 크기(블록 R15)는 절대 안 바꾼다. 투구·흉갑·장갑·각반·장화는 블렌더(tools/armor/conform.py)에서 몸 부위 상자 모양
--   그대로(둥근 네모 통, 몸 + 한쪽 0.05~0.07) 다시 빚은 메시라 여기선 크기를 안 늘리고 자리만 잡는다.
--   12-19 새벽(사용자 「몸통이 비어 있다 · 팔 다리 몸통 머리 제대로 맞춰」): 몸 부위를 더는 숨기지 않는다. 숨기면 조끼 팔 구멍·목 구멍으로
--   속이 텅 비어 보였음. 대신 갑옷을 몸 상자 바깥에 각진 껍데기(초타원 p 40, 바깥 면이 몸 + 여유 위에 얇게)로 빚어 몸 모서리가 안 뚫고 나옴:
--   흉갑 = 윗몸+아랫몸(옆 0.035 · 앞뒤 0.06, 조끼 모양 유지) · 장갑(새 네모 장갑 · 아래팔+손 0.035) · 각반(아래다리 0.05) · 장화(발+정강이 55% 0.09)는
--   깔끔한 네모 상자에 트리포 텍스처를 구워(bake) 넣음 — 구멍·접힘이 없게. 자세한 건 docs/ARMOR_SPEC.md
--   (데브포럼 요령: 몸 부위 크기보다 아주 조금 크게(×1.025쯤) 부위마다 따로 붙이면 겹침·뚫림이 안 생김)
local MARGIN = 0.03 -- 장갑 한쪽 여유(스터드)
local FIT = {}
-- 투구(12-19 새벽, 사용자 「투구가 너무 크다, 어울리게 · 모자도 얼굴 보이게」): 블렌더에서 블록 머리(1.2) 모양 통으로 다시 빚음
--   (머리 + 한쪽 0.07, 머리 아래 0.05 ~ 머리 위 0.12) · 앞쪽 턱~눈썹 위 0.2 를 잘라 얼굴이 보이게 · 철모(중 t1)는 턱끈 빼고 챙을 눈썹 높이에
--   메시가 스터드 크기라 Size = BaseSize, 자리는 상자 가운데 위치(HELMC: 머리 가운데 기준 위아래 · 앞뒤(블렌더 y = 로블록스 z) · 좌우(부호 반대))
local HELMC = {
	helm_h_t1 = Vector3.new(0.018, 0.45, 0.0457), -- 철모: 챙 + 머리 윗부분만
	helm_h_t2 = Vector3.new(0, 0.16, 0.0007), -- 12-19: 얼굴창 + 코 아래 볼가리개 제거, 뒷목만 조금
	helm_h_t3 = Vector3.new(0, 0.16, 0),
	helm_l_t1 = Vector3.new(0, 0.16, 0),
	helm_l_t2 = Vector3.new(0, 0.16, 0.0001),
	helm_l_t3 = Vector3.new(0, 0.16, 0.0003),
}
FIT.helm = function(head: BasePart, base: Vector3, name: string)
	local c = HELMC[name] or Vector3.new(0, 0.04, 0)
	return base, CFrame.new(c.X, c.Y * head.Size.Y / 1.2, c.Z)
end
FIT.armor = function(torso: BasePart, base: Vector3, name: string, lower: BasePart?)
	local ly = if lower then lower.Size.Y else 0.4
	local bottom = -torso.Size.Y / 2 - ly - 0.02
	return base, CFrame.new(0, bottom + base.Y / 2, 0)
end
-- 12-19: 장갑·장화는 관절에서 둘로 나눠 그 몸 부위에 하나씩 붙인다(사용자 「관절 부분을 반으로 똑 떼서 여러 부품으로」)
--   장갑 = 아래팔 조각(_R/_L) + 손 조각(_RH/_LH) · 장화 = 발 조각(_R/_L) + 정강이 조각(_RS/_LS). 손목·발목이 꺾여도 각자 따라간다
FIT.gloves = function(part: BasePart, base: Vector3, name: string)
	-- 아래팔 조각: 아래팔 아래끝 0.02 밑부터 · 손 조각: 손 상자 위아래 0.02 여유(가운데 맞춤)
	if string.sub(name, -1) == "H" then
		-- 손 조각(12-19 새벽 사용자 「손목이 이상하다」): 블록 손은 두께 0.3 판이라 손목이 꺾이면 아래팔 조각과 사이가 쐐기처럼 벌어지고
		--   손이 얇은 판때기처럼 보였음 → 손목 쪽(+Y)으로 0.16 길게 올려 아래팔 조각 속으로 겹쳐 넣고(가로는 0.02 좁게 — 곧게 펴면 안에 숨음)
		--   주먹처럼 두툼하게
		local w = base.X - 0.02
		return Vector3.new(w, base.Y + 0.16, base.Z - 0.02), CFrame.new(0, 0.08, 0)
	end
	return base, CFrame.new(0, -part.Size.Y / 2 - 0.02 + base.Y / 2, 0)
end
FIT.legs = function(leg: BasePart, base: Vector3, name: string)
	return base, CFrame.new(0, -leg.Size.Y / 2 - 0.02 + base.Y / 2, 0)
end
FIT.boots = function(part: BasePart, base: Vector3, name: string)
	if string.sub(name, -1) == "S" then -- 정강이 조각: 아래다리 아래끝부터 위로
		return base, CFrame.new(0, -part.Size.Y / 2 + base.Y / 2, 0)
	end
	-- 발 조각: 발목 쪽(+Y)으로 0.14 올려 정강이 조각 속으로 겹침(가로 0.02 좁게) — 발목이 꺾여도 틈이 안 보이게
	return Vector3.new(base.X - 0.02, base.Y + 0.14, base.Z - 0.02), CFrame.new(0, 0.07, 0)
end
FIT.ring = function(arm: BasePart, base: Vector3, name: string, _x, eq) -- 손목 띠(블록 손에는 손가락이 없어서) · 장갑과 같이 아래팔에 붙여 손 동작에 안 흔들리게
	-- 장갑을 끼면 손목 통(팔 + 여유)에 맞게, 맨팔이면 네모난 팔 모서리를 감싸게(대각선 √2배)
	local w = if eq.gloves then arm.Size.X + MARGIN * 2 + 0.1 else arm.Size.X * 1.48
	return Vector3.new(w, 0.3, w), CFrame.new(0, -arm.Size.Y / 2 + 0.05, 0)
end
ArmorVisual.FIT = FIT

-- 부위 → (붙일 몸 부위, 좌우)
local PARTS = {
	helm = { { "Head" } },
	armor = { { "UpperTorso", nil, "LowerTorso" } },
	gloves = { { "RightLowerArm", "_R" }, { "LeftLowerArm", "_L" }, { "RightHand", "_RH" }, { "LeftHand", "_LH" } },
	legs = { { "RightLowerLeg", "_R" }, { "LeftLowerLeg", "_L" } },
	boots = { { "RightFoot", "_R" }, { "LeftFoot", "_L" }, { "RightLowerLeg", "_RS" }, { "LeftLowerLeg", "_LS" } },
	ring = { { "RightLowerArm" } },
}
-- 몸 부위는 거의 숨기지 않는다(12-19, 장갑·장화도 관절마다 조각이라 안 삐져나옴). 투구는 머리 장식(모자·머리카락·얼굴 장식·종족 머리 장식)을 숨긴다
-- 단, 장갑을 끼면 맨손(Hand)만 숨긴다(12-19 새벽): 장갑 손 조각은 손목 꺾임의 30%만 따라가서(클라 ArmorWrist) 아래팔과 이어져 보이는데,
--   맨손은 100% 꺾여서 장갑 밖으로 삐져나옴 — 장갑 손 조각이 손 자리를 대신한다(무기는 원래대로 손에 붙어 있음)
local HIDE = { gloves = { "RightHand", "LeftHand" } }
local SLOTS = { "helm", "armor", "gloves", "legs", "boots" } -- 12-23 사용자 「반지는 굳이 몸에 안 끼워도 될 듯(손목에 차잖아)」 → 반지는 뺌(모델은 아이콘 찍는 데 씀)

local function shapeTier(item): number
	return if item.numbers then 6 else math.clamp(item.tier or 1, 1, 6)
end

-- item → 모델 이름(좌우 빼고) · 텍스처 키
local function names(item): (string, string?)
	local tier = shapeTier(item)
	local t = math.ceil(tier / 2)
	local base = if item.slot == "ring" then "ring" else item.slot .. "_" .. (if item.heavy then "h" else "l")
	local key = base .. "_tier" .. tier -- TIER_TEX 에 있으면 그 텍스처(없으면 메시에 든 텍스처)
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

-- 치장의 모자·등 장식(12-23): 갑옷과 같은 묶음(ArmorGear)에 「look_칸」으로 넣는다 → 은신·분신·다른 플레이어 화면에 같이 따라감
--   모델은 부품 하나(MeshPart). 자리는 Config/Looks 의 part(몸 부위) · at(그 부위 기준)
function ArmorVisual.putLook(char: Model, folder: Instance, id: string)
	local def = Looks.get(id)
	local lib = ReplicatedStorage:FindFirstChild("LookModels")
	local src = def and def.model and lib and lib:FindFirstChild(def.model)
	local body = def and char:FindFirstChild(def.part or (if def.slot == "hat" then "Head" else "UpperTorso"))
	if not (def and src and src:IsA("BasePart") and body and body:IsA("BasePart")) then
		return
	end
	local p = src:Clone()
	p.Name = "look_" .. def.slot
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, false, true
	p.CastShadow = def.slot ~= "hat" -- 모자 그림자가 얼굴을 덮지 않게(투구와 같음)
	local at = def.at or CFrame.new()
	p.CFrame = body.CFrame * at
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = body, p, at
	w.Parent = p
	p.Parent = folder
end

local function hideHats(char: Model) -- 치장 모자를 쓰면 아바타가 원래 쓰던 모자만 숨김(머리카락·안경은 그대로)
	for _, a in char:GetChildren() do
		if a:IsA("Accessory") and a.AccessoryType == Enum.AccessoryType.Hat then
			for _, p in a:GetDescendants() do
				hide(p)
			end
		end
	end
end

local signatures: { [Player]: string } = {}

function ArmorVisual.refresh(player: Player, force: boolean?)
	local char = player.Character
	local d = PlayerData.get(player)
	if not char or not d or not char:GetAttribute("BodyStd") then
		return
	end
	local looks = d.looks
	local eq = if looks.hide then {} else equippedArmor(d) -- 12-23 「갑옷 숨기기」: 능력치는 그대로, 겉모습만
	local parts = { tostring(looks.on.outfit), tostring(looks.on.hat), tostring(looks.on.back) }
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
			ArmorVisual.put(char, folder, eq[slot], eq)
		end
	end
	if looks.on.hat and not eq.helm then
		ArmorVisual.putLook(char, folder, looks.on.hat)
		if folder:FindFirstChild("look_hat") then
			hideHats(char)
		end
	end
	if looks.on.back then
		ArmorVisual.putLook(char, folder, looks.on.back)
	end
	folder.Parent = char
	if char:GetAttribute("Outfit") ~= (looks.on.outfit or Looks.DEFAULT) then
		BodyStandard.wear(char, looks.on.outfit)
	end
end

function ArmorVisual.start()
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function(char)
			char:WaitForChild("Humanoid", 10)
			BodyStandard.wait(char)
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
