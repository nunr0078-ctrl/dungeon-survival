-- 길드 교관 4명 일하는 장면 (12-05, 마을 NPC 장면과 같은 방식) — Studio 명령줄/MCP 로 한 번 실행.
-- 교관 자리는 GuildService 가 GuildEntrance 기준으로 계산(간격 9). 같은 식으로 자리를 구해 뒤·옆에 소품을 둔다.
-- 결과: Plaza.길드.InstructorScenes.<직업> (소품 + 얼굴 비추는 불빛)
local P = game:GetService("ServerStorage").DS_Props
local guild = workspace.Plaza["길드"]
local entrance = guild.GuildEntrance
local base = entrance.CFrame * CFrame.Angles(0, math.pi, 0)
local ORDER = { "Warrior", "Mage", "Archer", "Rogue" }
local SPACING = 9

-- a = 큰길 쪽(+)/길드 쪽(-), b = 옆(교관 줄 방향), s = 크기 배율, yaw = 추가 회전(도)
local SCENES = {
	Warrior = { { "weaponrack2", -2.6, 0, 0.5 }, { "armorstand", -2.2, 3.2, 0.5, 20 }, { "barrel", 0.2, -3.2, 0.5 } },
	Mage = { { "candles", 0.4, -3, 0.45 }, { "globe", -2.4, -2.4, 0.5 }, { "potioncabinet", -2.8, 2, 0.45 } },
	Archer = { { "hay", -2.2, 2.8, 0.5 }, { "weaponrack2", -2.6, -1.2, 0.45, 10 }, { "barrel", 0.6, 3.2, 0.45 } },
	Rogue = { { "crates", -2.6, 2.4, 0.45 }, { "chest", 0.4, -3, 0.5, 25 }, { "table", -2, -2.4, 0.5 } },
}

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
local root = guild:FindFirstChild("InstructorScenes")
if root then
	root:Destroy()
end
root = Instance.new("Folder")
root.Name = "InstructorScenes"
rp.FilterDescendantsInstances = { root, workspace:FindFirstChild("NpcStage"), guild:FindFirstChild("Instructors") }
local function groundY(x: number, z: number): number
	local hit = workspace:Raycast(Vector3.new(x, 40, z), Vector3.new(0, -80, 0), rp)
	return hit and hit.Position.Y or 0.55
end

local fwd = base.LookVector
local right = base.RightVector
for i, job in ORDER do
	local p = (base * CFrame.new((i - (#ORDER + 1) / 2) * SPACING, 0, 0)).Position
	local sp = Vector3.new(p.X, 0, p.Z)
	local m = Instance.new("Model")
	m.Name = job
	for _, it in SCENES[job] do
		local src = P:FindFirstChild(it[1])
		if not src then
			warn("소품 없음", it[1])
			continue
		end
		local part = src:Clone()
		part.Anchored = true
		part.Size = part.Size * it[4]
		local pos = sp + fwd * it[2] + right * it[3]
		local look = CFrame.lookAt(Vector3.zero, fwd) * CFrame.Angles(0, math.rad(it[5] or 0), 0)
		part.CFrame = CFrame.new(pos.X, groundY(pos.X, pos.Z) + part.Size.Y / 2, pos.Z) * look.Rotation
		part.Parent = m
	end
	local glow = Instance.new("Part")
	glow.Name = "NpcGlow"
	glow.Anchored, glow.CanCollide, glow.CanQuery, glow.CanTouch = true, false, false, false
	glow.Transparency = 1
	glow.Size = Vector3.new(0.2, 0.2, 0.2)
	glow.Position = sp + fwd * 3 + Vector3.new(0, 7, 0)
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 196, 140)
	l.Brightness = 0.9
	l.Range = 13
	l.Parent = glow
	glow.Parent = m
	m.Parent = root
end
root.Parent = guild
return "ok"
