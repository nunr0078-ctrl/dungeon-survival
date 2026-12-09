-- 마을 소리 (12-05): 배경음악 + 웅성임 + 분수 물소리 + 화로 타닥 소리. 마을 안에 있을 때만 서서히 켜지고 던전에 가면 꺼진다.
-- 대장간 망치 소리는 서버 NpcIdle 이 망치질에 맞춰 낸다. 소리는 Creator Store 무료(라이선스) 오디오.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local TownSound = {}

TownSound.IDS = {
	bgm = "rbxassetid://137023744071437", -- The Ancient Lutes | Medieval Tavern Music (DistroKid)
	walla = "rbxassetid://9118150889", -- 야외 카페 웅성임(Pro Sound Effects)
	fountain = "rbxassetid://9120557629", -- 분수 물소리(Pro Sound Effects)
	fire = "rbxassetid://236387093", -- 장작불 타닥(반복용)
}

local VOL = { bgm = 0.22, walla = 0.07 }
-- 마을 범위(이 안에 있으면 마을 소리). 놀이 구역 x ±86, z +70~-434 보다 조금 넓게
local function inTown(p: Vector3): boolean
	return math.abs(p.X) < 130 and p.Z < 110 and p.Z > -480 and p.Y < 80 and p.Y > -30
end

-- 주변 소리 묶음(설정 창 「주변 소리」) · 배경 음악 묶음(「배경 음악」) — 이미 있으면 그것을 쓴다
local function soundGroup(name: string): SoundGroup
	local g = SoundService:FindFirstChild(name) :: SoundGroup?
	if not g then
		g = Instance.new("SoundGroup")
		g.Name = name
		g.Volume = 1
		g.Parent = SoundService
	end
	return g :: SoundGroup
end
local group = soundGroup("Town")
local bgmGroup = soundGroup("BGM")

local function loop2D(id: string, vol: number): Sound
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Looped = true
	s.Volume = vol
	s.SoundGroup = group
	s.Parent = group
	s:Play()
	return s
end

local function loop3D(id: string, pos: Vector3, vol: number, minD: number, maxD: number)
	local att = Instance.new("Attachment")
	att.Name = "TownSound"
	att.WorldPosition = pos
	att.Parent = workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Looped = true
	s.Volume = vol
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = minD
	s.RollOffMaxDistance = maxD
	s.SoundGroup = group
	s.TimePosition = math.random() * 10 -- 여러 화로가 같은 박자로 나지 않게
	s.Parent = att
	s:Play()
end

function TownSound.start()
	-- 배경음악 톤을 살짝 낮춘다(12-10 사용자: 분위기는 좋은데 조금 높다) — 반음쯤 낮추고 고음을 조금 깎음
	local bgm = loop2D(TownSound.IDS.bgm, VOL.bgm)
	bgm.SoundGroup = bgmGroup
	bgm.PlaybackSpeed = 0.95
	local eq = Instance.new("EqualizerSoundEffect")
	eq.LowGain, eq.MidGain, eq.HighGain = 1, 0, -3
	eq.Parent = bgm
	loop2D(TownSound.IDS.walla, VOL.walla)

	-- 자리에 붙는 소리: 분수, 화로·대장간 불(스트리밍과 무관하게 좌표로 둔다)
	task.spawn(function()
		local plaza = workspace:WaitForChild("Plaza", 20)
		if not plaza then
			return
		end
		loop3D(TownSound.IDS.fountain, Vector3.new(0, 4, 0), 0.5, 12, 80)
		-- 화로는 스트리밍으로 늦게 들어올 수 있어 들어올 때마다 한 번씩(같은 자리는 한 번만) 소리를 단다
		local seen = {}
		local function addFire(d: Instance)
			if d:IsA("BasePart") and (d.Name == "brazier" or d.Name == "ForgeFire") then
				local p = d.Position
				local key = string.format("%d,%d,%d", p.X, p.Y, p.Z)
				if not seen[key] then
					seen[key] = true
					loop3D(TownSound.IDS.fire, p, 0.35, 5, 32)
				end
			end
		end
		for _, d in plaza:GetDescendants() do
			addFire(d)
		end
		plaza.DescendantAdded:Connect(addFire)
	end)

	-- 마을 안/밖에 따라 배경음악·웅성임을 서서히 켜고 끈다(마을 밖에서는 그룹 전체를 끔)
	local level = 0 -- 0(던전·마을 밖) ~ 1(마을 안)
	RunService.Heartbeat:Connect(function(dt)
		local char = Players.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local want = if root and inTown(root.Position) then 1 else 0
		level += (want - level) * math.min(1, dt * 0.8)
		group.Volume = level
	end)
end

return TownSound
