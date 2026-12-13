-- 감정표현 휠 (7단계, 12-11 사용자 확정: 시안 A 휠 그대로 + 「칸마다 작은 동그라미에 그 동작 실루엣」 · 칸 6개 중 4개 무료)
--   PC: B 를 누르고 있으면 화면 가운데 둥근 휠 → 마우스를 그쪽으로 → B 를 떼면 그 감정표현. 칸을 눌러도 됨
--   폰: 오른쪽 아래 「감정」 버튼으로 열고 칸을 누름
--   칸: 위에 작은 동그라미(내 캐릭터 실루엣이 그 동작 자세) + 아래 이름. 마우스를 올린 칸은 실루엣이 움직이고 금색으로
--   움직이거나 점프하면 감정표현이 멈춘다(앉기는 움직이면 일어남)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Emotes = require(ReplicatedStorage.Shared.Config.Emotes)
local Window = require(script.Parent.Window)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local Toast = require(script.Parent.Toast)

local new = UIKit.new
local C = UIKit.C

local EmoteWheel = {}
local player = Players.LocalPlayer

local SIZE = 420
local RING = 142 -- 칸이 놓이는 반지름
local ICON = 74 -- 칸 동그라미(실루엣 자리)
local CELL_W, CELL_H = 116, ICON + 32 -- 동그라미 + 이름
local SIL_IDLE = Color3.fromRGB(214, 204, 182) -- 실루엣 평소 색(옅은 양피지)

local gui, wheel = nil, nil
local slots = {}
local openState = false
local hover = nil -- 지금 가리키는 칸 번호
local pushed = false
local track: AnimationTrack? = nil
local playing = nil -- 지금 하는 감정표현 id

local function txt(props)
	return UIKit.outline(UIKit.text(props))
end

---------------------------------------------------------------- 내 캐릭터 감정표현
local function stopEmote()
	if track then
		track:Stop(0.25)
		track = nil
	end
	if playing == "sit" then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Sit then
			hum.Sit = false
		end
	end
	playing = nil
end

local function playEmote(e)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end
	if e.locked then
		Toast.show("아직 잠긴 칸이다", "warn")
		return
	end
	if (player:GetAttribute("DownedUntil") or 0) > workspace:GetServerTimeNow() then
		return
	end
	stopEmote()
	if e.sit then
		hum.Sit = true
		playing = "sit"
		return
	end
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	local anim = Instance.new("Animation")
	anim.AnimationId = e.anim
	local ok, t = pcall(animator.LoadAnimation, animator, anim)
	if not ok or not t then
		return
	end
	t.Priority = Enum.AnimationPriority.Action2 -- 12-14: 무기 든 자세(Action)보다 위
	t.Looped = e.loop == true
	t:Play(0.2)
	t:AdjustSpeed(e.tempo or 1)
	track = t
	playing = e.id
	t.Stopped:Connect(function()
		if track == t then
			track = nil
			playing = nil
		end
	end)
end

---------------------------------------------------------------- 칸 실루엣
-- 내 캐릭터를 하얀 덩어리로 복제(옷 무늬·재질·글씨 다 뺌) → ViewportFrame 이 색을 입혀 실루엣이 된다
local function silhouetteRig(): Model?
	local char = player.Character
	if not char then
		return nil
	end
	local was = char.Archivable
	char.Archivable = true
	local rig = char:Clone()
	char.Archivable = was
	if not rig then
		return nil
	end
	for _, d in rig:GetDescendants() do
		if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter")
			or d:IsA("Light") or d:IsA("Sound") or d:IsA("ForceField") or d:IsA("Decal") or d:IsA("Texture")
			or d:IsA("Clothing") or d:IsA("ShirtGraphic") or d:IsA("SurfaceAppearance") or d:IsA("Trail") or d:IsA("Beam") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Color = Color3.new(1, 1, 1)
			d.Material = Enum.Material.SmoothPlastic
			d.Anchored = false
			d.CanCollide = false
			if d:IsA("MeshPart") then
				d.TextureID = ""
			end
		elseif d:IsA("SpecialMesh") then
			d.TextureId = ""
		end
	end
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = true
		root.CFrame = CFrame.new(0, 0, 0)
	end
	local hum = rig:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.PlatformStand = true
	end
	return rig
end

-- 실루엣을 그 동작의 멈춘 장면(pose)에 세우거나(hover 아님) 움직이게(hover)
local function setPose(s, moving: boolean)
	local t: AnimationTrack? = s.track
	if not t then
		return
	end
	local e = s.e
	if moving then
		t:AdjustSpeed(e.tempo or 1)
	elseif t.Length > 0 then
		t.TimePosition = t.Length * (e.pose or 0.5)
		t:AdjustSpeed(0)
	end
end

local function fillIcon(s, base: Model?)
	local e = s.e
	local id = e.anim or e.preview
	if e.locked or not id or not base then
		return
	end
	local vp = new("ViewportFrame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(ICON - 4, ICON - 4),
		BackgroundTransparency = 1, Ambient = Color3.new(1, 1, 1), LightColor = Color3.new(0, 0, 0),
		ImageColor3 = SIL_IDLE, ImageTransparency = 0.1, ZIndex = 3, Parent = s.circle,
	})
	local world = new("WorldModel", { Parent = vp })
	local cam = new("Camera", { FieldOfView = 30, Parent = vp })
	vp.CurrentCamera = cam
	cam.CFrame = CFrame.lookAt(Vector3.new(6, 0.8, -12.2), Vector3.new(0, -0.1, 0)) -- 비스듬히 봐야 동작이 잘 읽힌다(손·무기가 동그라미 밖으로 안 나가게 조금 멀리)
	local rig = base:Clone()
	rig.Parent = world
	s.vp = vp
	local hum = rig:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	local anim = Instance.new("Animation")
	anim.AnimationId = id
	local ok, t = pcall(animator.LoadAnimation, animator, anim)
	if not ok or not t then
		return
	end
	t.Looped = true
	t:Play(0)
	s.track = t
	-- 길이를 알아야 멈춘 장면을 잡을 수 있다(처음 한 번은 받아 오는 데 잠깐 걸림)
	task.spawn(function()
		local t0 = os.clock()
		while t.Length <= 0 and os.clock() - t0 < 3 do
			task.wait()
		end
		if s.track == t then
			setPose(s, hover == s.i)
		end
	end)
end

---------------------------------------------------------------- 휠
local function setHover(i: number?)
	if hover == i then
		return
	end
	hover = i
	for k, s in slots do
		local on = k == i
		local e = s.e
		TweenService:Create(s.wash, TweenInfo.new(0.12), { BackgroundTransparency = if on then 0.72 else 1 }):Play()
		s.stroke.Color = if on then C.GOLD else C.INNER
		s.stroke.Thickness = if on then 2 else 1.5
		s.label.TextColor3 = if e.locked then C.DIM elseif on then C.GOLD else C.TEXT
		if s.vp then
			s.vp.ImageColor3 = if on then C.GOLD else SIL_IDLE
		end
		setPose(s, on)
	end
end

local function slotPos(i: number): UDim2
	local a = math.rad(-90 + (i - 1) * (360 / Emotes.SLOTS))
	return UDim2.new(0.5, math.cos(a) * RING, 0.5, math.sin(a) * RING)
end

local function close(play: boolean)
	if not openState then
		return
	end
	openState = false
	local pick = hover
	setHover(nil)
	for _, s in slots do
		s.track = nil
	end
	if gui then
		gui:Destroy()
		gui, wheel = nil, nil
	end
	slots = {}
	if pushed then
		ShoulderCamera.popUI()
		pushed = false
	end
	if play and pick then
		playEmote(Emotes.list[pick])
	end
end

local function open()
	-- 다른 창(던전 결산창 포함)이 떠 있으면 열지 않음
	if openState or Window.isOpen() or player.PlayerGui:FindFirstChild("RunSummary") then
		return
	end
	openState = true
	gui = new("ScreenGui", { Name = "EmoteWheel", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, Parent = player:WaitForChild("PlayerGui") })
	wheel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(SIZE, SIZE),
		BackgroundColor3 = C.PANEL, BackgroundTransparency = 0.12, BorderSizePixel = 0, Parent = gui,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = wheel })
	new("UIStroke", { Color = C.EDGE, Thickness = 4, Parent = wheel })
	local inner = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -12, 1, -12), BackgroundTransparency = 1, Parent = wheel })
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = inner })
	new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = inner })
	-- 가운데: 시안 그대로 안내 글
	txt({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(150, 26), TextSize = 17, TextColor3 = C.DIM, Parent = wheel,
		Text = if UserInputService.TouchEnabled then "칸을 누른다" else "B 누른 채" })
	local base = silhouetteRig()
	for i, e in Emotes.list do
		local cell = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = slotPos(i), Size = UDim2.fromOffset(CELL_W, CELL_H), BackgroundTransparency = 1, ZIndex = 2, Parent = wheel })
		local circle = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(ICON, ICON), BackgroundColor3 = C.WELL, BackgroundTransparency = if e.locked then 0.45 else 0.15, BorderSizePixel = 0, ZIndex = 2, Parent = cell })
		new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = circle })
		local stroke = new("UIStroke", { Color = C.INNER, Thickness = 1.5, Transparency = if e.locked then 0.5 else 0, Parent = circle })
		local wash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.GOLD, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2, Parent = circle })
		new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = wash })
		local label = txt({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(1, 0, 0, 26), Text = e.name, TextSize = if e.locked then 15 else 18, TextColor3 = if e.locked then C.DIM else C.TEXT, ZIndex = 4, Parent = cell })
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 6, Parent = cell })
		hit.MouseEnter:Connect(function()
			setHover(i)
		end)
		hit.Activated:Connect(function()
			setHover(i)
			close(true)
		end)
		local s = { i = i, e = e, frame = cell, circle = circle, stroke = stroke, wash = wash, label = label, vp = nil, track = nil }
		slots[i] = s
		fillIcon(s, base)
	end
	if base then
		base:Destroy()
	end
	-- 화면 아무 데나 누르면 닫힘(폰)
	if UserInputService.TouchEnabled then
		local shade = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 0, Parent = gui })
		shade.Activated:Connect(function()
			close(false)
		end)
		wheel.ZIndex = 1
	end
	ShoulderCamera.pushUI()
	pushed = true
	local sc = new("UIScale", { Scale = 0.85, Parent = wheel })
	TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- 마우스 방향으로 칸 고르기(PC)
local function trackMouse()
	if not openState or not wheel or UserInputService.TouchEnabled then
		return
	end
	local m = UserInputService:GetMouseLocation()
	local c = wheel.AbsolutePosition + wheel.AbsoluteSize / 2
	local v = m - c
	if v.Magnitude < 60 then
		return -- 가운데 가까이는 그대로(놓으면 마지막 고른 것)
	end
	local a = (math.deg(math.atan2(v.Y, v.X)) + 90) % 360
	local step = 360 / Emotes.SLOTS
	local i = (math.floor((a + step / 2) / step) % Emotes.SLOTS) + 1
	setHover(i)
end

function EmoteWheel.start()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or UserInputService:GetFocusedTextBox() then
			return
		end
		if input.KeyCode == Emotes.KEY then
			open()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Emotes.KEY and openState and not UserInputService.TouchEnabled then
			close(true)
		end
	end)
	RunService.RenderStepped:Connect(function()
		if openState then
			trackMouse()
		end
		-- 움직이면 감정표현 멈춤
		if playing then
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if not hum or hum.MoveDirection.Magnitude > 0.1 or hum:GetState() == Enum.HumanoidStateType.Jumping then
				stopEmote()
			end
		end
	end)
	player.CharacterAdded:Connect(function()
		close(false)
		track, playing = nil, nil
	end)
	-- 폰: 감정 버튼
	if UserInputService.TouchEnabled then
		local g = new("ScreenGui", { Name = "EmoteButton", ResetOnSpawn = false, DisplayOrder = 6, Parent = player:WaitForChild("PlayerGui") })
		local b = UIKit.panel({ small = true, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -230), Size = UDim2.fromOffset(72, 40), Parent = g })
		txt({ Size = UDim2.fromScale(1, 1), Text = "감정", TextSize = 16, TextColor3 = C.GOLD, Parent = b })
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = b })
		hit.Activated:Connect(function()
			if openState then
				close(false)
			else
				open()
			end
		end)
	end
end

return EmoteWheel
