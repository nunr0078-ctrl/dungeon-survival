-- 감정표현 휠 (7단계, 12-11 사용자 확정: 시안 A 휠 + 「가운데에 실루엣처럼 작게 — 모션」 · 칸 6개 중 4개 무료)
--   PC: B 를 누르고 있으면 화면 가운데 둥근 휠 → 마우스를 그쪽으로 → B 를 떼면 그 감정표현. 칸을 눌러도 됨
--   폰: 오른쪽 아래 「감정」 버튼으로 열고 칸을 누름
--   가운데: 고른(마우스 올린) 감정표현을 내 캐릭터 실루엣이 미리 움직여 보임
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

local SIZE = 400
local RING = 140 -- 칸이 놓이는 반지름
local SLOT = 92

local gui, wheel = nil, nil
local slots = {}
local openState = false
local hover = nil -- 지금 가리키는 칸 번호
local pushed = false
local track: AnimationTrack? = nil
local playing = nil -- 지금 하는 감정표현 id
local preview = { vp = nil, rig = nil, track = nil, id = nil }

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
	t.Priority = Enum.AnimationPriority.Action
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

---------------------------------------------------------------- 가운데 실루엣
local function buildPreview(parent)
	local vp = new("ViewportFrame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(150, 150),
		BackgroundTransparency = 1, Ambient = Color3.new(1, 1, 1), LightColor = Color3.new(0, 0, 0),
		ImageColor3 = C.GOLD, ImageTransparency = 0.15, ZIndex = 3, Parent = parent,
	})
	local world = new("WorldModel", { Parent = vp })
	local cam = new("Camera", { FieldOfView = 30, Parent = vp })
	vp.CurrentCamera = cam
	preview.vp = vp
	local char = player.Character
	if not char then
		return
	end
	local was = char.Archivable
	char.Archivable = true
	local rig = char:Clone()
	char.Archivable = was
	if not rig then
		return
	end
	for _, d in rig:GetDescendants() do
		if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ModuleScript") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter")
			or d:IsA("Light") or d:IsA("Sound") or d:IsA("ForceField") or d:IsA("Decal") or d:IsA("Texture")
			or d:IsA("Clothing") or d:IsA("ShirtGraphic") or d:IsA("SurfaceAppearance") then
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
	rig.Parent = world
	cam.CFrame = CFrame.lookAt(Vector3.new(5.3, 0.6, -10.8), Vector3.new(0, -0.3, 0)) -- 비스듬히 봐야 동작이 잘 읽힌다
	preview.rig = rig
end

local function previewEmote(e)
	if preview.id == (e and e.id) then
		return
	end
	preview.id = e and e.id
	if preview.track then
		preview.track:Stop(0.15)
		preview.track = nil
	end
	local rig = preview.rig
	local hum = rig and rig:FindFirstChildOfClass("Humanoid")
	if not hum or not e or e.locked then
		return
	end
	local id = e.anim or e.preview
	if not id then
		return
	end
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	local anim = Instance.new("Animation")
	anim.AnimationId = id
	local ok, t = pcall(animator.LoadAnimation, animator, anim)
	if ok and t then
		t.Looped = true
		t:Play(0.15)
		t:AdjustSpeed(e.tempo or 1)
		preview.track = t
	end
end

---------------------------------------------------------------- 휠
local function setHover(i: number?)
	if hover == i then
		return
	end
	hover = i
	for k, s in slots do
		local on = k == i
		local e = Emotes.list[k]
		TweenService:Create(s.wash, TweenInfo.new(0.12), { BackgroundTransparency = if on then 0.55 else 1 }):Play()
		s.stroke.Color = if on then C.GOLD else C.INNER
		s.stroke.Thickness = if on then 2 else 1
		s.label.TextColor3 = if e.locked then C.DIM elseif on then C.GOLD else C.TEXT
	end
	previewEmote(if i then Emotes.list[i] else nil)
	if wheel then
		local name = wheel:FindFirstChild("Name") :: TextLabel?
		if name then
			local e = i and Emotes.list[i]
			name.Text = if e then (if e.locked then "잠김 · 상점에서" else e.name) else ""
		end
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
	if gui then
		gui:Destroy()
		gui, wheel = nil, nil
	end
	slots = {}
	preview = { vp = nil, rig = nil, track = nil, id = nil }
	if pushed then
		ShoulderCamera.popUI()
		pushed = false
	end
	if play and pick then
		playEmote(Emotes.list[pick])
	end
end

local function open()
	if openState or Window.isOpen() then
		return
	end
	openState = true
	gui = new("ScreenGui", { Name = "EmoteWheel", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, Parent = player:WaitForChild("PlayerGui") })
	wheel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(SIZE, SIZE),
		BackgroundColor3 = C.PANEL, BackgroundTransparency = 0.18, BorderSizePixel = 0, Parent = gui,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = wheel })
	new("UIStroke", { Color = C.EDGE, Thickness = 4, Parent = wheel })
	local inner = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -12, 1, -12), BackgroundTransparency = 1, Parent = wheel })
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = inner })
	new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = inner })
	-- 가운데 원(실루엣 자리)
	local hub = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(160, 160), BackgroundColor3 = C.WELL, BackgroundTransparency = 0.1, BorderSizePixel = 0, Parent = wheel })
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = hub })
	new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = hub })
	buildPreview(hub)
	local name = txt({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 10), Size = UDim2.fromOffset(240, 26), Text = "", TextSize = 18, TextColor3 = C.GOLD, Parent = wheel })
	name.Name = "Name"
	txt({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -8), Size = UDim2.fromOffset(300, 22), TextSize = 14, TextColor3 = C.DIM, Parent = wheel,
		Text = if UserInputService.TouchEnabled then "칸을 누른다" else "마우스로 고르고 B 를 뗀다" })
	for i, e in Emotes.list do
		local s = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = slotPos(i), Size = UDim2.fromOffset(SLOT, SLOT), BackgroundColor3 = C.SLOT, BackgroundTransparency = 0.05, BorderSizePixel = 0, ZIndex = 2, Parent = wheel })
		new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = s })
		local stroke = new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = s })
		local wash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.GOLD, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2, Parent = s })
		new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = wash })
		local label = txt({ Size = UDim2.fromScale(1, 1), Text = e.name, TextSize = if e.locked then 15 else 17, TextColor3 = if e.locked then C.DIM else C.TEXT, ZIndex = 4, Parent = s })
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 6, Parent = s })
		hit.MouseEnter:Connect(function()
			setHover(i)
		end)
		hit.Activated:Connect(function()
			setHover(i)
			close(true)
		end)
		slots[i] = { frame = s, stroke = stroke, wash = wash, label = label }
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
