-- 동작 검수 방(12-14, 사용자: 「흰색배경 빈방에 모든모션을 모든각도로 하나씩 다 확인하면서 영상으로 남겨둬」)
--   플레이 중 클라이언트(execute_luau, Client)에서 돌린다. 이 파일 내용 + 맨 끝에 명령 한 줄을 붙여 실행:
--     return LAB.setup("Warrior")                     -- 방·더미·무기·카메라 준비(직업 무기: Warrior 검 / Archer 활 / Rogue 단검 / Mage 지팡이)
--     return LAB.play("W_Charge", "rbxassetid://…", {loop=false})  -- 6방향에서 한 바퀴(영상 녹화는 바깥에서 video_capture)
--     return LAB.teardown()
--   방은 (0, 3000, 0) 흰 바닥 + 흰 벽 3면, 조명은 밝고 평평하게(그림자 약하게). 화면 위 글씨 = 동작 이름 · 방향 · 재생 시간
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LAB = {}
local ORIGIN = Vector3.new(0, 3000, 0)
local ANGLES = {
	{ "정면", 0, 4 },
	{ "앞 대각", 45, 4 },
	{ "오른쪽", 90, 3 },
	{ "뒤(플레이 시점)", 180, 12 },
	{ "왼쪽", 270, 3 },
	{ "위", 0, 62 },
}

local function white(p: BasePart)
	p.Anchored = true
	p.Color = Color3.new(1, 1, 1)
	p.Material = Enum.Material.SmoothPlastic
	p.CastShadow = false
	p.Parent = workspace:FindFirstChild("AnimLab")
end

local function sword(): Model
	local m = Instance.new("Model")
	local grip = Instance.new("Part")
	grip.Name = "Grip"
	grip.Size = Vector3.new(0.25, 0.9, 0.25)
	grip.Color = Color3.fromRGB(60, 40, 30)
	grip.CanCollide = false
	grip.Massless = true
	grip.Parent = m
	m.PrimaryPart = grip
	local blade = Instance.new("Part")
	blade.Size = Vector3.new(0.12, 3.4, 0.45)
	blade.Color = Color3.fromRGB(60, 60, 70)
	blade.Material = Enum.Material.Metal
	blade.CanCollide = false
	blade.Massless = true
	blade.CFrame = grip.CFrame * CFrame.new(0, 2.15, 0)
	blade.Parent = m
	local guard = Instance.new("Part")
	guard.Size = Vector3.new(0.3, 0.15, 1.1)
	guard.Color = Color3.fromRGB(120, 90, 40)
	guard.CanCollide = false
	guard.Massless = true
	guard.CFrame = grip.CFrame * CFrame.new(0, 0.45, 0)
	guard.Parent = m
	for _, p in { blade, guard } do
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = grip, p
		w.Parent = p
	end
	return m
end

local function holdTo(dummy: Model, m: Model, hand: string, c0: CFrame)
	local h = dummy:FindFirstChild(hand) :: BasePart
	m:PivotTo(h.CFrame * c0)
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = h, m.PrimaryPart, c0
	w.Parent = m.PrimaryPart
	m.Name = "LabWeapon"
	m.Parent = dummy
end

function LAB.setup(job: string?)
	LAB.teardown()
	local folder = Instance.new("Folder")
	folder.Name = "AnimLab"
	folder.Parent = workspace
	-- 방
	local floor = Instance.new("Part")
	floor.Size = Vector3.new(80, 1, 80)
	floor.CFrame = CFrame.new(ORIGIN - Vector3.new(0, 0.5, 0))
	white(floor)
	for _, s in { { Vector3.new(80, 40, 1), Vector3.new(0, 20, -40) }, { Vector3.new(80, 40, 1), Vector3.new(0, 20, 40) }, { Vector3.new(1, 40, 80), Vector3.new(-40, 20, 0) }, { Vector3.new(1, 40, 80), Vector3.new(40, 20, 0) } } do
		local w = Instance.new("Part")
		w.Size = s[1]
		w.CFrame = CFrame.new(ORIGIN + s[2])
		white(w)
	end
	-- 바닥 방향 표시(앞 = −Z): 회색 화살 한 줄
	local mark = Instance.new("Part")
	mark.Size = Vector3.new(0.3, 0.05, 3)
	mark.CFrame = CFrame.new(ORIGIN + Vector3.new(0, 0.03, -3.5))
	white(mark)
	mark.Color = Color3.fromRGB(200, 200, 200)
	-- 조명(내 화면만): 밝고 평평하게, 원래 값은 되돌릴 수 있게 저장
	local light = { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, FogEnd = Lighting.FogEnd, GlobalShadows = Lighting.GlobalShadows, ExposureCompensation = Lighting.ExposureCompensation }
	for k, v in light do
		folder:SetAttribute("L_" .. k, v)
	end
	Lighting.Ambient = Color3.fromRGB(150, 150, 150)
	Lighting.OutdoorAmbient = Color3.fromRGB(170, 170, 170)
	Lighting.Brightness = 2
	Lighting.ClockTime = 13
	Lighting.FogEnd = 1e6
	Lighting.GlobalShadows = true
	Lighting.ExposureCompensation = 0
	local stash = Instance.new("Folder")
	stash.Name = "LightStash"
	stash.Parent = folder
	for _, e in Lighting:GetChildren() do
		if e:IsA("PostEffect") or e:IsA("Atmosphere") or e:IsA("Sky") or e:IsA("Clouds") then
			e.Parent = stash
		end
	end
	-- 더미: 내 캐릭터 복제(스크립트·장비 뺌), 제자리 고정
	local ch = Players.LocalPlayer.Character
	ch.Archivable = true
	local d = ch:Clone()
	ch.Archivable = false
	for _, x in d:GetDescendants() do
		if x:IsA("Script") or x:IsA("LocalScript") or x:IsA("BillboardGui") or x:IsA("ForceField") then
			x:Destroy()
		end
	end
	for _, n in { "HeldWeapon", "HeldShield", "HeldOffhand" } do
		local o = d:FindFirstChild(n)
		if o then
			o:Destroy()
		end
	end
	d.Name = "LabDummy"
	local hum = d:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local hrp = d:FindFirstChild("HumanoidRootPart") :: BasePart
	hrp.Anchored = true
	d:PivotTo(CFrame.new(ORIGIN + Vector3.new(0, hum.HipHeight + hrp.Size.Y / 2, 0)))
	d.Parent = folder
	for _, t in hum:FindFirstChildOfClass("Animator"):GetPlayingAnimationTracks() do
		t:Stop(0)
	end
	-- 무기
	job = job or "Warrior"
	if job == "Warrior" or job == "Rogue" then
		holdTo(d, sword(), "RightHand", CFrame.new(0, -0.15, 0) * CFrame.Angles(math.rad(-90), 0, 0))
	end
	-- 화면: 다른 UI 숨기고 글씨 하나
	local pg = Players.LocalPlayer.PlayerGui
	for _, g in pg:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled then
			g:SetAttribute("LabHidden", true)
			g.Enabled = false
		end
	end
	local sg = Instance.new("ScreenGui")
	sg.Name = "AnimLabGui"
	sg.IgnoreGuiInset = true
	sg.Parent = pg
	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.new(1, 0, 0, 44)
	tl.BackgroundTransparency = 1
	tl.TextColor3 = Color3.fromRGB(30, 30, 30)
	tl.Font = Enum.Font.GothamBold
	tl.TextSize = 26
	tl.Text = "동작 검수 방"
	tl.Parent = sg
	LAB.label = tl
	-- 카메라: 매 프레임 우리 카메라 뒤에 덮어쓴다
	folder:SetAttribute("Cam", CFrame.lookAt(ORIGIN + Vector3.new(0, 3, -12), ORIGIN + Vector3.new(0, 2.5, 0)))
	RunService:BindToRenderStep("AnimLabCam", Enum.RenderPriority.Last.Value, function()
		local f = workspace:FindFirstChild("AnimLab")
		local c = f and f:GetAttribute("Cam")
		if typeof(c) == "CFrame" then
			workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
			workspace.CurrentCamera.CFrame = c
			workspace.CurrentCamera.FieldOfView = 50
		end
	end)
	return "lab ready"
end

local function camAt(deg: number, h: number)
	local target = ORIGIN + Vector3.new(0, 2.6, 0)
	if h > 50 then -- 위
		workspace.AnimLab:SetAttribute("Cam", CFrame.lookAt(ORIGIN + Vector3.new(0, 16, 0.01), ORIGIN))
		return
	end
	local dist = if h >= 12 then 11 else 10
	local yaw = math.rad(deg) -- 0 = 정면(더미 앞 −Z 쪽에서 봄)
	local p = ORIGIN + Vector3.new(math.sin(yaw) * dist, h > 5 and 4.2 or 3.2, -math.cos(yaw) * dist)
	workspace.AnimLab:SetAttribute("Cam", CFrame.lookAt(p, target))
end

-- 한 동작을 6방향에서 차례로. o.loop: 반복 동작은 방향마다 o.hold 초 · 한 번짜리는 끝까지 + 0.35초 멈춤
function LAB.play(name: string, id: string, o: any?)
	o = o or {}
	local d = workspace.AnimLab.LabDummy
	local label = game.Players.LocalPlayer.PlayerGui.AnimLabGui.TextLabel
	local an = d:FindFirstChildOfClass("Humanoid"):FindFirstChildOfClass("Animator")
	local a = Instance.new("Animation")
	a.AnimationId = id
	local t = an:LoadAnimation(a)
	local t0 = os.clock()
	while t.Length <= 0 and os.clock() - t0 < 5 do
		task.wait()
	end
	t.Priority = Enum.AnimationPriority.Action4
	for _, ang in ANGLES do
		camAt(ang[2], ang[3])
		label.Text = string.format("%s  ·  %s  ·  %.2f초", name, ang[1], t.Length)
		task.wait(0.25)
		t.Looped = o.loop == true
		t:Play(0, 1, o.speed or 1)
		if o.loop then
			task.wait(o.hold or 2)
			t:Stop(0)
		else
			task.wait(t.Length / (o.speed or 1) + 0.35)
			t:Stop(0.05)
		end
		task.wait(0.15)
	end
	return string.format("%s %.2fs", name, t.Length)
end

function LAB.teardown()
	pcall(function()
		RunService:UnbindFromRenderStep("AnimLabCam")
	end)
	local f = workspace:FindFirstChild("AnimLab")
	if f then
		for k, v in f:GetAttributes() do
			if string.sub(k, 1, 2) == "L_" then
				(Lighting :: any)[string.sub(k, 3)] = v
			end
		end
		local st = f:FindFirstChild("LightStash")
		if st then
			for _, e in st:GetChildren() do
				e.Parent = Lighting
			end
		end
		f:Destroy()
	end
	local pg = Players.LocalPlayer:FindFirstChild("PlayerGui")
	for _, g in pg and pg:GetChildren() or {} do
		if g:GetAttribute("LabHidden") then
			g:SetAttribute("LabHidden", nil)
			g.Enabled = true
		end
	end
	local sg = pg and pg:FindFirstChild("AnimLabGui")
	if sg then
		sg:Destroy()
	end
	return "lab off"
end
