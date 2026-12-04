-- 마을 건물 앞 NPC (12-04): Config.TownNpcs 대로 블록 몸 NPC를 큰길 가장자리에 세운다.
-- 모든 NPC에 말 걸기(Talk)를 달고, 클라이언트(TownNpcClient)가 교관처럼 대화창을 띄운다.
-- 상점·대장간·신전은 건물의 보이지 않는 Body(거리 검사 기준)를 NPC 발밑으로 옮기고 Body의 옛 말 걸기는 끈다.
-- 외형은 임시(교관과 같은 기본 몸 + 직책 색 상의). 그래픽 작업 때 갈아엎는다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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

local function spawnNpc(info, cf: CFrame, parent: Instance): Model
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
	else
		NpcIdle.attach(rig)
	end
	return rig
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
end

return TownNpcService
