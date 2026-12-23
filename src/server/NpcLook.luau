-- NpcLooks 설정으로 블록 몸 NPC 외형을 만든다(마을 NPC·교관 공용).
-- description(key): 피부색·체형·액세서리 → HumanoidDescription(설정 없으면 nil → 호출한 쪽이 옛 기본 몸)
-- dress(rig, key): 그린 셔츠·바지 입히고, 움직이는 머리를 숨긴 뒤 클래식 머리+그린 얼굴을 붙인다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local NpcLooks = require(ReplicatedStorage.Shared.Config.NpcLooks)

local NpcLook = {}

local function img(id: number): string
	return "rbxassetid://" .. id
end

function NpcLook.description(key: string): HumanoidDescription?
	local look = NpcLooks.list[key]
	if not look then
		return nil
	end
	local d = Instance.new("HumanoidDescription")
	for _, k in { "HeadColor", "LeftArmColor", "RightArmColor", "TorsoColor", "LeftLegColor", "RightLegColor" } do
		(d :: any)[k] = look.skin
	end
	-- 12-10: 그린 옷이 아직 없을 때(업로드 전) 몸통·팔·다리 색으로 옷 색을 낸다
	if look.torso then
		d.TorsoColor = look.torso
	end
	if look.arm then
		d.LeftArmColor, d.RightArmColor = look.arm, look.arm
	end
	if look.leg then
		d.LeftLegColor, d.RightLegColor = look.leg, look.leg
	end
	d.HeightScale = look.height or 1
	d.WidthScale = look.width or 1
	d.DepthScale = look.width or 1
	d.BodyTypeScale = 0
	d.ProportionScale = 0
	local acc = {}
	for _, a in look.rigid or {} do
		table.insert(acc, { AssetId = a[1], AccessoryType = (Enum.AccessoryType :: any)[a[2]], IsLayered = false })
	end
	local ok, err = pcall(function()
		d:SetAccessories(acc, true)
	end)
	if not ok then
		warn("[NpcLook] 착용 실패", key, err)
	end
	return d
end

function NpcLook.dress(rig: Model, key: string)
	local look = NpcLooks.list[key]
	if not look then
		return
	end
	for _, c in rig:GetChildren() do
		if c:IsA("Shirt") or c:IsA("Pants") or c:IsA("ShirtGraphic") then
			c:Destroy()
		end
	end
	if look.shirt then
		local s = Instance.new("Shirt")
		s.ShirtTemplate = img(look.shirt)
		s.Color3 = look.clothTint or Color3.new(1, 1, 1)
		s.Parent = rig
	end
	if look.pants then
		local p = Instance.new("Pants")
		p.PantsTemplate = img(look.pants)
		p.Color3 = look.clothTint or Color3.new(1, 1, 1)
		p.Parent = rig
	end
	if look.hairOffset then
		for _, a in rig:GetChildren() do
			if a:IsA("Accessory") and a.AccessoryType == Enum.AccessoryType.Hair then
				local h = a:FindFirstChild("Handle")
				local w = h and h:FindFirstChildWhichIsA("Weld")
				if w then
					w.C0 = w.C0 * CFrame.new(look.hairOffset)
				end
			end
		end
	end
	-- 12-10: 액세서리는 이제 Weld 대신 RigidConstraint 로 붙어 위 hairOffset 이 안 먹는다 → 머리카락의 붙는 점을 옮겨 들어 올린다.
	-- hairLift = Vector3(옆, 위, 뒤) 스터드. 클래식 머리를 덧대면 얼굴 그림의 눈이 앞머리에 가려서 쓴다
	-- 머리카락마다 붙는 점이 돌아가 있을 수 있어 「머리 기준 위·뒤」를 그 붙는 점 기준으로 바꿔서 옮긴다(12-11)
	local rhead = rig:FindFirstChild("Head")
	local headAt = rhead and rhead:FindFirstChild("HairAttachment")
	if look.hairLift and headAt and headAt:IsA("Attachment") then
		for _, a in rig:GetChildren() do
			if a:IsA("Accessory") then
				local at = a:FindFirstChild("Handle") and a.Handle:FindFirstChild("HairAttachment")
				if at and at:IsA("Attachment") then
					at.Position -= (at.CFrame.Rotation * headAt.CFrame.Rotation:Inverse()) * look.hairLift
				end
			end
		end
	end
	local head = rig:FindFirstChild("Head") :: BasePart?
	if look.face and head then
		-- 기본 R15 머리는 움직이는 머리(메시)라 얼굴 그림이 안 붙음 → 숨기고 클래식 머리를 덧댐
		head.Transparency = 1
		for _, c in head:GetChildren() do
			if c:IsA("Decal") or c:IsA("FaceControls") then
				c:Destroy()
			end
		end
		local ch = Instance.new("Part")
		ch.Name = "ClassicHead"
		ch.Size = Vector3.new(2, 1, 1)
		ch.Color = look.skin
		ch.CanCollide, ch.CanQuery, ch.CanTouch = false, false, false
		ch.Massless = true
		ch.CastShadow = true
		ch.CFrame = head.CFrame
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Head
		m.Scale = Vector3.one * (head.Size.Y * 1.042) -- 머리 높이에 맞춤(기본 1.18 → 1.23)
		m.Parent = ch
		local f = Instance.new("Decal")
		f.Name = "face"
		f.Face = Enum.NormalId.Front
		f.Texture = img(look.face)
		f.Parent = ch
		-- 12-11: 몸 크기 조정(넓고 작은 드워프·큰 바바리안)이 캐릭터 바로 아래 부품을 늘리고 옮겨서
		-- 얼굴이 넓적해지고 떠 있었다(수염·머리카락은 진짜 머리 기준이라 따로 놂) → 머리 안에 넣고 Weld 로 정확히 겹침
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = head, ch
		w.Parent = ch
		ch.Parent = head
		ch:GetPropertyChangedSignal("Size"):Connect(function()
			if ch.Size ~= Vector3.new(2, 1, 1) then
				ch.Size = Vector3.new(2, 1, 1)
			end
		end)
	end
end

return NpcLook
