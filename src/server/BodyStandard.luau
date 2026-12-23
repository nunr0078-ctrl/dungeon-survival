-- 몸 규격(12-18 밤, 사용자 결정): 방어구를 몸 부위에 딱딱한 조각으로 붙이려고 모든 플레이어 몸을 하나로 맞춘다.
--   사용자: 「우리 게임은 몸 규격을 정해 두자 — 사용자 아바타 머리만 적용되는 느낌」 「지금 내 아바타마냥 기본으로(그거에 맞춰 이펙트·애니메이션 만들었잖아)」
--   남기는 것(사용자 선택): 얼굴·머리 모양·머리 장식(모자·안경 등) · 피부색
--   빼는 것: 몸 부위(→ 로블록스 기본 네모 몸) · 체형/비율(→ 기본 1배) · 2D 옷(셔츠·바지·티셔츠) · 3D 옷(레이어드) · 목·어깨·등·허리·앞 장식
--   12-23 피드백 3차: 맨몸 대신 옷을 입힌다(Config/Looks — 갑옷 아래, 고른 옷이 없으면 기본 탐험가 옷). 몸통·다리는 옷 그림을 받기 전에 비치지 않게 어두운 천 색
--   다 끝나면 캐릭터에 BodyStd = true — 손·머리에 무엇을 붙이는 쪽(GearVisual·RaceService·방어구)은 이걸 기다렸다 붙인다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Looks = require(ReplicatedStorage.Shared.Config.Looks)

local BodyStandard = {}

BodyStandard.CLOTH = Color3.fromRGB(58, 52, 48) -- 몸통·다리(맨몸 대신 어두운 천 색)
local KEEP_ACC = { -- 머리 쪽 장식만
	[Enum.AccessoryType.Hat] = true,
	[Enum.AccessoryType.Hair] = true,
	[Enum.AccessoryType.Face] = true,
	[Enum.AccessoryType.Eyebrow] = true,
	[Enum.AccessoryType.Eyelash] = true,
}

-- 12-23 사용자 「조명 받으면 대가리가 전구처럼 번쩍」: 흰색에 가까운 피부(0.98)는 불빛을 조금만 받아도 밝기 1을 넘어 화면 번짐(Bloom)에 타 버렸다
--   → 색감은 그대로 두고 가장 밝은 값만 SKIN_MAX 로 눌러 둔다(이펙트·번짐 설정은 안 건드림)
local SKIN_MAX = 0.72
local function softSkin(c: Color3): Color3
	local m = math.max(c.R, c.G, c.B)
	if m <= SKIN_MAX then
		return c
	end
	local k = SKIN_MAX / m
	return Color3.new(c.R * k, c.G * k, c.B * k)
end

local cache: { [number]: HumanoidDescription } = {}

local function baseDesc(player: Player): HumanoidDescription?
	local uid = if player.UserId > 0 then player.UserId else 1 -- 스튜디오 시험 계정(음수)은 기본 아바타
	if cache[uid] then
		return cache[uid]
	end
	local ok, d = pcall(function()
		return Players:GetHumanoidDescriptionFromUserId(uid)
	end)
	if ok and d then
		cache[uid] = d
		return d
	end
	return nil
end

function BodyStandard.describe(player: Player): HumanoidDescription?
	local src = baseDesc(player)
	if not src then
		return nil
	end
	local d = src:Clone()
	-- 몸 부위 → 기본(머리 Head 는 그대로)
	d.Torso, d.LeftArm, d.RightArm, d.LeftLeg, d.RightLeg = 0, 0, 0, 0, 0
	d.HeightScale, d.WidthScale, d.DepthScale, d.HeadScale = 1, 1, 1, 1
	d.BodyTypeScale, d.ProportionScale = 0, 0
	-- 옷
	d.Shirt, d.Pants, d.GraphicTShirt = 0, 0, 0
	d.BackAccessory, d.FrontAccessory, d.NeckAccessory, d.ShouldersAccessory, d.WaistAccessory = "", "", "", "", ""
	local keep = {}
	for _, a in d:GetAccessories(true) do
		if KEEP_ACC[a.AccessoryType] and not a.IsLayered then
			table.insert(keep, a)
		end
	end
	pcall(function()
		d:SetAccessories(keep, true)
	end)
	-- 색: 피부(머리 색)는 팔까지, 몸통·다리는 천 색
	d.HeadColor = softSkin(d.HeadColor)
	d.LeftArmColor = d.HeadColor
	d.RightArmColor = d.HeadColor
	d.TorsoColor = BodyStandard.CLOTH
	d.LeftLegColor = BodyStandard.CLOTH
	d.RightLegColor = BodyStandard.CLOTH
	return d
end

-- 옷 한 벌 입히기(없는 id 면 기본 옷)
function BodyStandard.wear(char: Model, id: string?)
	local o = Looks.get(id)
	if not o or o.slot ~= "outfit" then
		id = Looks.DEFAULT
		o = Looks.list[Looks.DEFAULT]
	end
	char:SetAttribute("Outfit", id)
	for _, c in char:GetChildren() do
		if c:IsA("Shirt") or c:IsA("Pants") or c:IsA("ShirtGraphic") then
			c:Destroy()
		end
	end
	local s = Instance.new("Shirt")
	s.Name = "Shirt"
	s.ShirtTemplate = "rbxassetid://" .. o.shirt
	s.Parent = char
	local p = Instance.new("Pants")
	p.Name = "Pants"
	p.PantsTemplate = "rbxassetid://" .. o.pants
	p.Parent = char
end

function BodyStandard.apply(player: Player, char: Model)
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if not hum then
		return
	end
	local d = BodyStandard.describe(player)
	if d then
		local ok, err = pcall(function()
			hum:ApplyDescription(d)
		end)
		if not ok then
			warn("[BodyStandard] " .. tostring(err))
		end
	end
	if char.Parent then
		BodyStandard.wear(char, player:GetAttribute("Look_outfit"))
		char:SetAttribute("BodyStd", true)
	end
end

-- 붙이는 쪽에서: 몸 맞추기가 끝날 때까지(최대 8초) 기다림
function BodyStandard.wait(char: Model)
	local t0 = os.clock()
	while char.Parent and not char:GetAttribute("BodyStd") and os.clock() - t0 < 8 do
		task.wait(0.1)
	end
end

function BodyStandard.start()
	local function hook(player: Player)
		player.CharacterAdded:Connect(function(char)
			task.spawn(BodyStandard.apply, player, char)
		end)
		if player.Character then
			task.spawn(BodyStandard.apply, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		if p.UserId > 0 then
			cache[p.UserId] = nil
		end
	end)
end

return BodyStandard
