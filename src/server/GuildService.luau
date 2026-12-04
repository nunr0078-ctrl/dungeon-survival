-- 길드 교관 4명을 광장 길드 앞(Plaza.길드.GuildEntrance)에 세운다.
-- 말 걸기(ProximityPrompt)는 클라이언트(InstructorClient)가 받아서 대화창을 띄우고,
-- 전직은 기존 ChooseJob 리모트로 서버(JobService)가 검사·처리한다.
-- 외형은 임시: 기본 몸 + 직업 색 상의. 그래픽 작업 때 갈아엎는다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Instructors = require(ReplicatedStorage.Shared.Config.Instructors)
local NpcLook = require(script.Parent.NpcLook)
local NpcIdle = require(script.Parent.NpcIdle)

local GuildService = {}

local SPACING = 9 -- 교관 사이 간격(스터드) — 말 걸기 범위가 서로 겹치지 않게
local SKIN = Color3.fromRGB(234, 200, 170)

local function nameplate(head: BasePart, info, color: Color3)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Nameplate"
	bb.Size = UDim2.fromOffset(200, 50)
	bb.StudsOffset = Vector3.new(0, 1.7, 0)
	bb.MaxDistance = 60
	bb.AlwaysOnTop = false
	for i, line in { { info.title, 15, Color3.fromRGB(200, 194, 180) }, { info.name, 20, color } } do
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

local function spawnInstructor(jobId: string, cf: CFrame, parent: Instance)
	local info = Instructors.list[jobId]
	local job = Jobs.list[jobId]
	local desc = NpcLook.description("Instructor_" .. jobId)
	if not desc then
		desc = Instance.new("HumanoidDescription")
		desc.HeadColor, desc.LeftArmColor, desc.RightArmColor = SKIN, SKIN, SKIN
		desc.TorsoColor = job.color
		desc.LeftLegColor, desc.RightLegColor = Color3.fromRGB(60, 56, 52), Color3.fromRGB(60, 56, 52)
	end
	local rig = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	rig.Name = "Instructor_" .. jobId
	NpcLook.dress(rig, "Instructor_" .. jobId)
	local hum = rig:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true
	rig:PivotTo(cf + Vector3.new(0, hum.HipHeight + root.Size.Y / 2, 0))
	nameplate(rig:FindFirstChild("Head") :: BasePart, info, job.color)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Talk"
	prompt.ActionText = "말 걸기"
	prompt.ObjectText = info.name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 6
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("InstructorJob", jobId)
	prompt.Parent = root

	rig.Parent = parent
	NpcIdle.attach(rig) -- 12-05: 숨쉬기·두리번·손 흔들기
	return rig
end

local TALK_RANGE = 16 -- 교관에게 보고·초기화할 수 있는 거리

-- 그 직업 교관 가까이 있는지(서버 검사용)
function GuildService.isNear(player: Player, jobId: string): boolean
	local plaza = workspace:FindFirstChild("Plaza")
	local folder = plaza and plaza:FindFirstChild("길드")
	folder = folder and folder:FindFirstChild("Instructors")
	local npc = folder and folder:FindFirstChild("Instructor_" .. jobId)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return npc ~= nil and root ~= nil and (npc:GetPivot().Position - root.Position).Magnitude <= TALK_RANGE
end

function GuildService.start()
	local plaza = workspace:WaitForChild("Plaza", 10)
	local guild = plaza and plaza:FindFirstChild("길드")
	local entrance = guild and guild:FindFirstChild("GuildEntrance") :: BasePart?
	if not entrance then
		warn("[Guild] 길드 입구(Plaza.길드.GuildEntrance)가 없어 교관을 세우지 못함")
		return
	end
	-- 클라이언트 길 안내용: 입구 위치를 속성으로 알려 줌(스트리밍으로 입구 파트가 아직 없어도 쓸 수 있게)
	workspace:SetAttribute("GuildEntrance", entrance.Position)
	local folder = Instance.new("Folder")
	folder.Name = "Instructors"
	folder.Parent = guild
	-- 입구는 건물을 바라본다 → 교관은 반대로(광장 쪽) 서서 한 줄로
	local base = entrance.CFrame * CFrame.Angles(0, math.pi, 0)
	local n = #Instructors.order
	for i, jobId in Instructors.order do
		local offset = (i - (n + 1) / 2) * SPACING
		local p = (base * CFrame.new(offset, 0, 0)).Position
		local rig = spawnInstructor(jobId, CFrame.lookAt(Vector3.new(p.X, 0.55, p.Z), Vector3.new(p.X, 0.55, p.Z) + base.LookVector), folder)
		workspace:SetAttribute("Instructor_" .. jobId, rig:GetPivot().Position) -- 퀘스트 목표 표식용
	end
	local gate = plaza:FindFirstChild("DungeonGate")
	if gate then
		workspace:SetAttribute("DungeonGate", (gate :: Model):GetPivot().Position)
	end
end

return GuildService
