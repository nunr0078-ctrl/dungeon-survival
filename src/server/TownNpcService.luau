-- 마을 건물 앞 NPC (12-04): Config.TownNpcs 대로 블록 몸 NPC를 큰길 가장자리에 세운다.
-- 모든 NPC에 말 걸기(Talk)를 달고, 클라이언트(TownNpcClient)가 교관처럼 대화창을 띄운다.
-- 상점·대장간·신전은 건물의 보이지 않는 Body(거리 검사 기준)를 NPC 발밑으로 옮기고 Body의 옛 말 걸기는 끈다.
-- 외형은 임시(교관과 같은 기본 몸 + 직책 색 상의). 그래픽 작업 때 갈아엎는다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local TownNpcs = require(ReplicatedStorage.Shared.Config.TownNpcs)
local NpcLook = require(script.Parent.NpcLook)
local NpcIdle = require(script.Parent.NpcIdle)

local TownNpcService = {}

local SKIN = Color3.fromRGB(234, 200, 170)
local PANTS = Color3.fromRGB(60, 56, 52)

local function nameplate(head: BasePart, info)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Nameplate"
	bb.Size = UDim2.fromOffset(200, 50)
	bb.StudsOffset = Vector3.new(0, 1.7, 0)
	bb.MaxDistance = 60
	for i, line in { { info.title, 15, Color3.fromRGB(200, 194, 180) }, { info.name, 20, Color3.fromRGB(240, 214, 150) } } do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromOffset(0, (i - 1) * 20)
		t.Size = UDim2.new(1, 0, 0, if i == 1 then 18 else 26)
		t.Text = line[1]
		t.TextSize = line[2]
		t.TextColor3 = line[3]
		t.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold)
		t.TextStrokeTransparency = 0.4
		t.Parent = bb
	end
	bb.Parent = head
end

local function spawnNpc(info, cf: CFrame, parent: Instance, noIdle: boolean?): Model
	-- 12-05: NpcLooks 에 외형이 있으면 아바타 몸+옷, 없으면 옛 블록 몸
	local desc = NpcLook.description(info.id)
	if not desc then
		desc = Instance.new("HumanoidDescription")
		desc.HeadColor, desc.LeftArmColor, desc.RightArmColor = SKIN, SKIN, SKIN
		desc.TorsoColor = info.torso
		desc.LeftLegColor, desc.RightLegColor = PANTS, PANTS
	end
	local rig = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	rig.Name = "Npc_" .. info.id
	NpcLook.dress(rig, info.id)
	local hum = rig:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true
	rig:PivotTo(cf + Vector3.new(0, hum.HipHeight + root.Size.Y / 2, 0))
	nameplate(rig:FindFirstChild("Head") :: BasePart, info)
	rig.Parent = parent
	-- 12-05: 가만히 있을 때 동작(숨쉬기·두리번·손 흔들기). 대장장이는 망치질 + 쇳소리
	if info.id == "Smith" then
		local clang = Instance.new("Sound")
		clang.Name = "Clang"
		clang.SoundId = "rbxassetid://9113445305" -- Blacksmith Anvil Hammer Hits 1 (Pro Sound Effects)
		clang.Volume = 0.45
		clang.RollOffMode = Enum.RollOffMode.InverseTapered
		clang.RollOffMinDistance = 8
		clang.RollOffMaxDistance = 70
		clang.Parent = root
		NpcIdle.attach(rig, { hammer = true, hammerSound = clang })
	elseif not noIdle then
		NpcIdle.attach(rig)
	end
	return rig
end

---------------------------------------------------------------- 12-10 종족 강화 NPC(건물 안, 하는 일 + 소품)
-- 몸 움직임은 클라이언트(NpcActions)가 맡는다: 태그 "NpcAction" + 속성 NpcAction = practice|drink|read|engrave|pet
local function piece(parent: Instance, props): BasePart
	local p = Instance.new(props.ClassName or "Part")
	props.ClassName = nil
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Massless = true
	p.CastShadow = props.CastShadow ~= false
	props.CastShadow = nil
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

-- part 를 base 에 off 자리로 붙인다(Weld: 손이 움직이면 따라감)
local function attach(part: BasePart, base: BasePart, off: CFrame)
	part.Anchored = false
	part.CFrame = base.CFrame * off
	local w = Instance.new("Weld")
	w.Part0 = base
	w.Part1 = part
	w.C0 = off
	w.Parent = part
end

local function glowEmitter(parent: Instance, color: Color3, rate: number, size: number)
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(color)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(0.5, 1.1)
	pe.Rate = rate
	pe.Speed = NumberRange.new(0.2, 0.8)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Parent = parent
	return pe
end

-- 하는 일 소품. rig 는 이미 제자리. 손에 드는 것은 Weld(클라이언트가 팔을 움직이면 따라옴), 바닥에 두는 것은 고정
local function actProps(rig: Model, info)
	local rh = rig:FindFirstChild("RightHand") :: BasePart?
	local lh = rig:FindFirstChild("LeftHand") :: BasePart?
	local ut = rig:FindFirstChild("UpperTorso") :: BasePart?
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (rh and lh and ut and root) then
		return
	end
	local floorY = info.pos.Y
	local fwd = root.CFrame.LookVector
	local right = root.CFrame.RightVector
	local base = CFrame.lookAt(Vector3.new(root.Position.X, floorY, root.Position.Z), Vector3.new(root.Position.X, floorY, root.Position.Z) + fwd)
	if info.act == "practice" then -- 인간: 연습용 장검, 칼날에 옅은 오러
		local grip = piece(rig, { Name = "SwordGrip", Size = Vector3.new(0.22, 0.22, 0.9), Color = Color3.fromRGB(60, 40, 28), Material = Enum.Material.Wood })
		attach(grip, rh, CFrame.new(0, -0.15, -0.1))
		local guard = piece(rig, { Name = "SwordGuard", Size = Vector3.new(0.9, 0.16, 0.16), Color = Color3.fromRGB(190, 170, 110), Material = Enum.Material.Metal })
		attach(guard, rh, CFrame.new(0, -0.15, -0.6))
		local blade = piece(rig, { Name = "SwordBlade", Size = Vector3.new(0.12, 0.3, 3.4), Color = Color3.fromRGB(200, 206, 216), Material = Enum.Material.Metal })
		attach(blade, rh, CFrame.new(0, -0.15, -2.35))
		local aura = glowEmitter(blade, Color3.fromRGB(150, 200, 255), 6, 0.35)
		aura.Name = "Aura"
	elseif info.act == "drink" then -- 바바리안: 나무 잔(오른손) + 옆에 술통과 잔 하나 더
		local mug = piece(rig, { ClassName = "Part", Name = "Mug", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.75, 0.6, 0.6), Color = Color3.fromRGB(120, 84, 50), Material = Enum.Material.Wood })
		attach(mug, rh, CFrame.new(-0.05, -0.35, -0.45) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, 0))
		local foam = piece(rig, { Name = "Foam", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, 0.5, 0.5), Color = Color3.fromRGB(236, 226, 200), Material = Enum.Material.SmoothPlastic })
		attach(foam, mug, CFrame.new(0.38, 0, 0))
		local barrelPos = base * CFrame.new(2.4, 0, -1.2)
		local barrel = piece(rig.Parent, { Name = "RaceNpcBarrel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 2.2, 2.2), Color = Color3.fromRGB(110, 76, 46), Material = Enum.Material.WoodPlanks, Anchored = true })
		barrel.CFrame = barrelPos * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.rad(90))
		barrel.CanCollide = true
		for _, h in { -0.95, 0.95 } do
			local hoop = piece(barrel, { Name = "Hoop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.18, 2.3, 2.3), Color = Color3.fromRGB(60, 58, 60), Material = Enum.Material.Metal, Anchored = true })
			hoop.CFrame = barrel.CFrame * CFrame.new(h, 0, 0)
		end
		local mug2 = piece(barrel, { Name = "Mug", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.75, 0.6, 0.6), Color = Color3.fromRGB(120, 84, 50), Material = Enum.Material.Wood, Anchored = true })
		mug2.CFrame = barrelPos * CFrame.new(0.3, 3.4, 0.2) * CFrame.Angles(0, 0, math.rad(90))
	elseif info.act == "read" then -- 요정: 펼친 책(가슴 앞) + 곁에 떠 있는 작은 정령
		local book = piece(rig, { Name = "Book", Size = Vector3.new(1.4, 0.12, 1.0), Color = Color3.fromRGB(70, 40, 60), Material = Enum.Material.Fabric })
		attach(book, ut, CFrame.new(0, -0.15, -1.05) * CFrame.Angles(math.rad(50), 0, 0))
		local pages = piece(rig, { Name = "Pages", Size = Vector3.new(1.3, 0.06, 0.9), Color = Color3.fromRGB(240, 232, 210), Material = Enum.Material.SmoothPlastic })
		attach(pages, book, CFrame.new(0, 0.08, 0))
		local wisp = piece(rig.Parent, { Name = "RaceNpcWisp", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.6, Color = Color3.fromRGB(170, 255, 220), Material = Enum.Material.Neon, Anchored = true, CastShadow = false })
		wisp.CFrame = CFrame.new(ut.Position + right * 1.6 + Vector3.new(0, 1.2, 0))
		wisp:SetAttribute("Home", wisp.Position)
		CollectionService:AddTag(wisp, "NpcWisp")
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(150, 255, 210)
		l.Range = 9
		l.Brightness = 1.4
		l.Parent = wisp
		glowEmitter(wisp, Color3.fromRGB(170, 255, 220), 14, 0.25)
	elseif info.act == "engrave" then -- 드워프: 오른손 망치 · 왼손 정 + 앞에 룬석(새긴 홈이 빛남)
		local handle = piece(rig, { Name = "HammerHandle", Size = Vector3.new(0.16, 0.16, 1.2), Color = Color3.fromRGB(96, 66, 40), Material = Enum.Material.Wood })
		attach(handle, rh, CFrame.new(0, -0.1, -0.45))
		local head = piece(rig, { Name = "HammerHead", Size = Vector3.new(0.35, 0.35, 0.7), Color = Color3.fromRGB(110, 112, 118), Material = Enum.Material.Metal })
		attach(head, rh, CFrame.new(0, -0.1, -1.05) * CFrame.Angles(0, math.rad(90), 0))
		local chisel = piece(rig, { Name = "Chisel", Size = Vector3.new(0.12, 0.12, 0.8), Color = Color3.fromRGB(150, 150, 156), Material = Enum.Material.Metal })
		attach(chisel, lh, CFrame.new(0, -0.1, -0.4))
		-- 12-11 사용자 「멀쩡한 모루에서 왜 이상한 덩어리로」 → 볼그림과 같은 모루(그루터기 위)를 조금 작게, 몸 앞에.
		-- 모루 위에 룬을 새기는 작은 판(빛나는 홈)을 올리고, 두드릴 때 그 자리에서 파란 불꽃이 튄다
		local src = workspace:FindFirstChild("Plaza") and workspace.Plaza:FindFirstChild("NpcScenes")
		src = src and src:FindFirstChild("Smith")
		src = src and src:FindFirstChild("anvil")
		local stone: BasePart
		if src and src:IsA("BasePart") then
			stone = src:Clone()
			stone.Name = "RaceNpcAnvil"
			stone.Size = src.Size * 0.78
			stone.Anchored = true
			stone.CFrame = base * CFrame.new(0, stone.Size.Y / 2, -2.1) * (src.CFrame - src.Position)
			stone.Parent = rig.Parent
		else
			stone = piece(rig.Parent, { Name = "RaceNpcAnvil", Size = Vector3.new(2, 2.6, 1.2), Color = Color3.fromRGB(70, 70, 76), Material = Enum.Material.Metal, Anchored = true })
			stone.CFrame = base * CFrame.new(0, 1.3, -2.1)
		end
		stone.CanCollide = true
		-- 모루 메시의 상자는 위에 얹힌 망치까지 포함해 실제 모루 면보다 높다 → 위에서 쏴서 모루 면 높이를 잰다
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Include
		rp.FilterDescendantsInstances = { stone }
		local probe = (base * CFrame.new(-0.7, 8, -2.1)).Position
		local hit = workspace:Raycast(probe, Vector3.new(0, -10, 0), rp)
		local faceY = if hit then hit.Position.Y else floorY + stone.Size.Y * 0.77
		local top = CFrame.new(Vector3.new(probe.X, faceY + 0.04, probe.Z)) * (base - base.Position)
		local plate = piece(stone, { Name = "RunePlate", Size = Vector3.new(0.55, 0.08, 0.38), Color = Color3.fromRGB(96, 98, 106), Material = Enum.Material.Slate, Anchored = true })
		plate.CFrame = top * CFrame.Angles(0, math.rad(10), 0)
		for k, o in { Vector3.new(-0.1, 0.045, -0.05), Vector3.new(0.1, 0.045, 0.06) } do
			local rune = piece(plate, { Name = "Rune" .. k, Size = Vector3.new(0.24, 0.02, 0.05), Color = Color3.fromRGB(120, 200, 255), Material = Enum.Material.Neon, Anchored = true, CastShadow = false })
			rune.CFrame = plate.CFrame * CFrame.new(o) * CFrame.Angles(0, math.rad(if k == 1 then 35 else -40), 0)
		end
		local spark = Instance.new("Attachment")
		spark.Name = "SparkAt"
		spark.Position = stone.CFrame:PointToObjectSpace(top.Position + Vector3.new(0, 0.1, 0))
		spark.Parent = stone
		local pe = glowEmitter(spark, Color3.fromRGB(160, 220, 255), 0, 0.2)
		pe.Name = "Sparks"
		pe.Speed = NumberRange.new(4, 9)
		pe.Lifetime = NumberRange.new(0.2, 0.45)
		pe.Acceleration = Vector3.new(0, -20, 0)
		CollectionService:AddTag(stone, "NpcRuneStone")
	elseif info.act == "pet" then -- 수인: 곁에 앉아 있는 영혼 늑대
		local wolf = Instance.new("Model")
		wolf.Name = "RaceNpcSpiritWolf"
		local color = Color3.fromRGB(150, 190, 255)
		local dim = color:Lerp(Color3.new(0, 0, 0), 0.25)
		local at = base * CFrame.new(1.9, 0, -1.4) * CFrame.Angles(0, math.rad(-20), 0)
		local function wp(size: Vector3, c: Color3, off: CFrame)
			local p = piece(wolf, { Size = size, Color = c, Material = Enum.Material.Neon, Transparency = 0.35, Anchored = true, CastShadow = false })
			p.CFrame = at * off
			return p
		end
		local body = wp(Vector3.new(1.3, 1.6, 1.4), color, CFrame.new(0, 1.3, 0.3) * CFrame.Angles(math.rad(-30), 0, 0)) -- 앉은 몸(앞이 들림)
		wp(Vector3.new(1.1, 1, 1.2), color, CFrame.new(0, 2.5, -0.45)) -- 머리
		wp(Vector3.new(0.6, 0.5, 0.8), dim, CFrame.new(0, 2.3, -1.25))
		wp(Vector3.new(0.25, 0.5, 0.2), color, CFrame.new(-0.35, 3.2, -0.4))
		wp(Vector3.new(0.25, 0.5, 0.2), color, CFrame.new(0.35, 3.2, -0.4))
		for _, x in { -0.4, 0.4 } do
			wp(Vector3.new(0.35, 1.3, 0.35), dim, CFrame.new(x, 0.65, -0.35)) -- 앞다리(세움)
			wp(Vector3.new(0.45, 0.5, 1.0), dim, CFrame.new(x, 0.25, 0.7)) -- 뒷다리(접음)
		end
		wp(Vector3.new(0.3, 0.3, 1.4), color, CFrame.new(0, 0.3, 1.5) * CFrame.Angles(math.rad(-10), 0, 0)).Name = "Tail"
		local l = Instance.new("PointLight")
		l.Color = color
		l.Range = 10
		l.Brightness = 1.2
		l.Parent = body
		glowEmitter(body, color:Lerp(Color3.new(1, 1, 1), 0.5), 8, 0.25)
		wolf.PrimaryPart = body
		-- 12-11 사용자: 영혼수는 나중에 다시 만든다 → 마을에서 빼서 ServerStorage 「보관_영혼수」에 넣어 둠(태그 없음)
		local keep = game:GetService("ServerStorage"):FindFirstChild("보관_영혼수")
		if not keep then
			keep = Instance.new("Folder")
			keep.Name = "보관_영혼수"
			keep.Parent = game:GetService("ServerStorage")
		end
		wolf.Parent = keep
	end
end

local function spawnRaceNpc(info, plaza: Instance)
	local b = plaza:FindFirstChild(info.building)
	if not b then
		warn("[TownNpc] 건물 없음: " .. info.building)
		return
	end
	local p = info.pos
	local cf = CFrame.lookAt(p, Vector3.new(info.look.X, p.Y, info.look.Z))
	local rig = spawnNpc(info, cf, b, true) -- 얼굴·머리카락·수염·꼬리는 NpcLooks(카탈로그 액세서리)
	actProps(rig, info)
	rig:SetAttribute("NpcAction", info.act)
	CollectionService:AddTag(rig, "NpcAction")
	workspace:SetAttribute("TownNpc_" .. info.id, rig:GetPivot().Position)
	workspace:SetAttribute("TownNpc_Race" .. info.race, rig:GetPivot().Position) -- 종족 강화 거리 검사(RaceEnhService)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Talk"
	prompt.ActionText = "말 걸기"
	prompt.ObjectText = info.name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("TownNpc", info.id)
	prompt.Parent = rig:FindFirstChild("HumanoidRootPart")
end

function TownNpcService.start()
	local plaza = workspace:WaitForChild("Plaza", 10)
	if not plaza then
		return
	end
	for _, info in TownNpcs.list do
		local b = plaza:FindFirstChild(info.building)
		if not b or not b:IsA("Model") then
			warn("[TownNpc] 건물 없음: " .. info.building)
			continue
		end
		-- 서쪽 건물은 -x, 동쪽은 +x 쪽 길가에 서서 길 가운데를 본다
		local c = b:GetPivot().Position
		local side = if c.X < 0 then -1 else 1
		local p = Vector3.new(side * TownNpcs.EDGE_X, 0.55, c.Z)
		local cf = CFrame.lookAt(p, p + Vector3.new(-side, 0, 0))
		-- 12-05: 일하는 장면(Plaza.NpcScenes.<id>.Spot, tools/npc_scenes.luau)이 있으면 그 자리에 선다
		local scenes = plaza:FindFirstChild("NpcScenes")
		local scene = scenes and scenes:FindFirstChild(info.id)
		local spot = scene and scene:FindFirstChild("Spot") :: BasePart?
		if spot then
			cf = spot.CFrame
			p = spot.Position
		end
		local rig = spawnNpc(info, cf, b)
		workspace:SetAttribute("TownNpc_" .. info.id, rig:GetPivot().Position)
		if info.uses then
			-- 기존 말 걸기·거리 검사 기준 파트를 NPC 자리로
			local anchor = b:FindFirstChild(info.uses)
			if anchor and anchor:IsA("BasePart") then
				anchor.Size = Vector3.new(4.5, 6.8, 4.5)
				anchor.CFrame = CFrame.new(p.X, 3, p.Z)
				for _, old in anchor:GetChildren() do
					if old:IsA("ProximityPrompt") then
						old.Enabled = false
					end
				end
			end
		end
		do
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "Talk"
			prompt.ActionText = "말 걸기"
			prompt.ObjectText = info.name
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 8
			prompt.RequiresLineOfSight = false
			prompt:SetAttribute("TownNpc", info.id)
			prompt.Parent = rig:FindFirstChild("HumanoidRootPart")
		end
	end
	for _, info in TownNpcs.race or {} do
		local ok, err = pcall(spawnRaceNpc, info, plaza)
		if not ok then
			warn("[TownNpc] 종족 NPC 오류 " .. info.id .. ": " .. tostring(err))
		end
	end
end

return TownNpcService
