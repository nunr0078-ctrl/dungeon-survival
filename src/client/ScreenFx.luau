-- 화면 연출 (12-02): 카메라 흔들림 + 비네트(화면 끝 어둡게) + 맞으면 붉은 테두리 + 체력 낮으면 붉게 숨쉬기
--   흔들림은 「충격량(trauma)」 방식: 쌓였다가 빠르게 사라진다. 플레이어 속성 NoShake 면 끔(설정 창에서)
--   비네트는 광장에선 은은하게, 던전 안에선 진하게(DungeonClient 가 setDungeon 을 부른다)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent.Settings)

local player = Players.LocalPlayer
local ScreenFx = {}

ScreenFx.VIGNETTE = "rbxassetid://76664703616470" -- assets/ui/vignette.png (가운데 투명 → 가장자리 흰색, 색은 ImageColor3)
local DARK = { plaza = 0.55, dungeon = 0.3 } -- 비네트 투명도(낮을수록 진함) · 12-10: 던전 0.12 → 0.3(화면 가장자리가 너무 까맸음)
local MAX_ANGLE = math.rad(2.4) -- 흔들림 최대 각도
local DECAY = 1.7 -- 1초에 줄어드는 충격량

local trauma = 0
local rumbleUntil, rumblePower = 0, 0
local dark: ImageLabel? = nil
local red: ImageLabel? = nil
local redBase = 1 -- 체력이 낮을 때 붉은 테두리 기본값(1 = 안 보임)
local hurtUntil = 0
local downed = false
local eye: ImageLabel? = nil -- 3층 마녀의 눈: 한자리에 오래 있을수록 가장자리가 보랏빛으로 차오른다
local eyeGoal = 0
local black: Frame? = nil -- 계단을 오를 때 잠깐 어두워졌다 밝아진다(4층)

-- 화면을 잠깐 검게 덮었다가 걷는다
function ScreenFx.fade(dur: number)
	if not black then
		return
	end
	local b = black :: Frame
	b.BackgroundTransparency = 0
	TweenService:Create(b, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
end

-- 보스 등장 이름 표(12-04, 녹타르 등장 연출): 화면 가운데에 작은 제목 + 큰 이름, 위아래로 어두운 띠
local introGui: ScreenGui? = nil
function ScreenFx.intro(title: string, name: string, color: Color3?)
	local gui = introGui
	if not gui then
		return
	end
	local holder = Instance.new("Frame")
	holder.Name = "Intro"
	holder.Size = UDim2.fromScale(1, 1)
	holder.BackgroundTransparency = 1
	holder.ZIndex = 6
	holder.Parent = gui
	local bars = {}
	for _, top in { true, false } do
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0, if top then 0 else 1)
		bar.Position = UDim2.fromScale(0, if top then 0 else 1)
		bar.Size = UDim2.new(1, 0, 0, 0)
		bar.BackgroundColor3 = Color3.new(0, 0, 0)
		bar.BorderSizePixel = 0
		bar.ZIndex = 6
		bar.Parent = holder
		table.insert(bars, bar)
	end
	local function label(text: string, size: number, y: number, c: Color3): TextLabel
		local l = Instance.new("TextLabel")
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromScale(0.5, y)
		l.Size = UDim2.new(0.8, 0, 0, size + 10)
		l.BackgroundTransparency = 1
		l.Text = text
		l.TextColor3 = c
		l.TextSize = size
		l.Font = Enum.Font.GothamBlack
		l.TextStrokeTransparency = 0.5
		l.TextTransparency = 1
		l.TextStrokeColor3 = Color3.new(0, 0, 0)
		l.ZIndex = 7
		l.Parent = holder
		return l
	end
	local small = label(title, 20, 0.40, Color3.fromRGB(210, 200, 225))
	local big = label(name, 64, 0.47, color or Color3.fromRGB(190, 140, 255))
	local inT = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, b in bars do
		TweenService:Create(b, inT, { Size = UDim2.new(1, 0, 0.11, 0) }):Play()
	end
	TweenService:Create(small, inT, { TextTransparency = 0 }):Play()
	task.delay(0.25, function()
		TweenService:Create(big, inT, { TextTransparency = 0 }):Play()
	end)
	task.delay(3.2, function()
		local outT = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		for _, b in bars do
			TweenService:Create(b, outT, { Size = UDim2.new(1, 0, 0, 0) }):Play()
		end
		TweenService:Create(small, outT, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		TweenService:Create(big, outT, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.delay(0.9, function()
			holder:Destroy()
		end)
	end)
end

-- 쓰러졌을 때: 가장자리가 붉게 천천히 숨쉰다(일어나면 끔)
function ScreenFx.setDowned(on: boolean)
	downed = on
end

-- 마녀의 눈 차오름(0~1): 끝에 가까울수록 진하게
function ScreenFx.setEye(frac: number)
	eyeGoal = math.clamp(frac, 0, 1)
end

-- 순간 흔들림: amount 0~1 (0.1 살짝, 0.3 묵직, 0.6 큰 폭발)
function ScreenFx.shake(amount: number)
	if Settings.get("shake") == false then -- 설정 「화면 흔들림」 끔
		return
	end
	trauma = math.min(1, trauma + amount)
end

-- 타격 순간(12-12 대지 가르기 v3): 화면이 한 번 밝게 튀고(색 보정) 카메라가 살짝 당겼다 돌아온다
--   strength 0~1 · tint: 번쩍 색. 흔들림 설정을 끄면 카메라 당김도 끈다(번쩍은 아주 짧아 유지)
local punchOn = false
function ScreenFx.impact(strength: number, tint: Color3?)
	local Lighting = game:GetService("Lighting")
	local cc = Lighting:FindFirstChild("DS_ImpactFlash") :: ColorCorrectionEffect?
	if not cc then
		local n = Instance.new("ColorCorrectionEffect")
		n.Name = "DS_ImpactFlash"
		n.Parent = Lighting
		cc = n
	end
	local c = cc :: ColorCorrectionEffect
	c.Enabled = true
	-- 12-18 디테일 층: 화면 전체가 본색으로 물드는 건 「하나 빡 크게」 쪽이라 옅게(FxMode "old" 면 예전 세기)
	local soft = game:GetService("Workspace"):GetAttribute("FxMode") ~= "old"
	c.TintColor = Color3.new(1, 1, 1):Lerp(tint or Color3.new(1, 1, 1), if soft then 0.14 else 0.35)
	c.Brightness = (if soft then 0.13 else 0.22) * strength
	c.Contrast = 0.35 * strength
	c.Saturation = 0.25 * strength
	TweenService:Create(c, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) }):Play()
	if Settings.get("shake") == false or punchOn then
		return
	end
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	punchOn = true
	local base = cam.FieldOfView
	cam.FieldOfView = base - 5 * strength
	local tw = TweenService:Create(cam, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { FieldOfView = base })
	tw.Completed:Once(function()
		punchOn = false
	end)
	tw:Play()
end

-- 임팩트 프레임(12-12 밤 v5, 참고 릴스의 「흑백 만화 한 컷」): 0.045초 흑백·강한 대비 → 0.04초 직업 색 → 원래대로. 내 큰 타격에만
local frameOn = false
function ScreenFx.impactFrame(tint: Color3?)
	if frameOn or Settings.get("shake") == false then
		return
	end
	frameOn = true
	local Lighting = game:GetService("Lighting")
	local c = Instance.new("ColorCorrectionEffect")
	c.Name = "DS_ImpactFrame"
	-- 12-13 새벽 B안: 흑백 만화 한 컷은 튄다 → 빛이 확 번지는 쪽(색 살짝 빠지고 밝게)
	c.Saturation, c.Contrast, c.Brightness = -0.35, 0.25, 0.28
	c.Parent = Lighting
	task.delay(0.045, function()
		c.Saturation, c.Contrast, c.Brightness = 0.15, 0.1, 0.1
		c.TintColor = Color3.new(1, 1, 1):Lerp(tint or Color3.new(1, 1, 1), 0.35)
		task.delay(0.04, function()
			c:Destroy()
			frameOn = false
		end)
	end)
end

-- 계속 흔들림(계층군주 등장·운석 등): duration 동안 power 아래로 안 떨어짐
function ScreenFx.rumble(power: number, duration: number)
	if Settings.get("shake") == false then
		return
	end
	local now = os.clock()
	rumblePower = math.max(if now < rumbleUntil then rumblePower else 0, power)
	rumbleUntil = math.max(rumbleUntil, now + duration)
end

-- 맞았을 때: frac = 받은 피해 / 최대 체력
function ScreenFx.hurt(frac: number)
	ScreenFx.shake(math.clamp(frac * 2.5, 0.12, 0.5))
	if red then
		red.ImageTransparency = math.clamp(0.55 - frac * 2, 0.15, 0.5)
		hurtUntil = os.clock() + 0.08
	end
end

function ScreenFx.setDungeon(inside: boolean)
	if dark then
		TweenService:Create(dark, TweenInfo.new(1.2), { ImageTransparency = if inside then DARK.dungeon else DARK.plaza }):Play()
	end
end

-- 전투 효과 이벤트 → 화면 연출
function ScreenFx.forEvent(e)
	local t = e.t
	if t == "hurt" then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local max = if hum and hum.MaxHealth > 0 then hum.MaxHealth else 100
		ScreenFx.hurt((e.a or 0) / max)
	elseif t == "shake" then
		ScreenFx.rumble(e.power or 0.4, e.dur or 1)
	elseif t == "fade" then
		ScreenFx.fade(tonumber(e.dur) or 0.6)
	elseif t == "intro" and type(e.name) == "string" then
		ScreenFx.intro(tostring(e.title or ""), e.name, if typeof(e.color) == "Color3" then e.color else nil)
	elseif t == "dmg" then -- 내 공격이 맞음(치명타는 더 세게)
		ScreenFx.shake(if e.c then 0.07 else 0.035)
	else
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or not e.pos then
			return
		end
		local d = (e.pos - root.Position).Magnitude
		if t == "burst" and (e.r or 0) >= 3.5 and d < 45 then -- 큰 폭발: 크고 가까울수록 세게
			ScreenFx.shake(math.clamp((e.r or 4) / 14, 0.1, 0.5) * (1 - d / 45))
		elseif t == "disc" and (e.r or 0) >= 6 and d < 30 then -- 넓은 바닥 충격(서리 고리·중력장 등)
			ScreenFx.shake(0.1 * (1 - d / 30))
		elseif t == "slash" and e.big and d < 6 then -- 내 마무리 일격·큰 베기
			ScreenFx.shake(0.06)
		end
	end
end

function ScreenFx.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "ScreenFx"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = -10 -- HUD·창보다 아래
	gui.Parent = player:WaitForChild("PlayerGui")
	local function layer(name: string, color: Color3, transparency: number): ImageLabel
		local img = Instance.new("ImageLabel")
		img.Name = name
		img.Size = UDim2.fromScale(1, 1)
		img.BackgroundTransparency = 1
		img.Image = ScreenFx.VIGNETTE
		img.ImageColor3 = color
		img.ImageTransparency = transparency
		img.Active = false
		img.Parent = gui
		return img
	end
	dark = layer("Vignette", Color3.new(0, 0, 0), DARK.plaza)
	red = layer("HurtEdge", Color3.fromRGB(170, 18, 18), 1)
	eye = layer("WitchEye", Color3.fromRGB(120, 56, 170), 1)
	local fadeFrame = Instance.new("Frame")
	fadeFrame.Name = "Fade"
	fadeFrame.Size = UDim2.fromScale(1, 1)
	fadeFrame.BackgroundColor3 = Color3.new(0, 0, 0)
	fadeFrame.BackgroundTransparency = 1
	fadeFrame.BorderSizePixel = 0
	fadeFrame.ZIndex = 5
	fadeFrame.Parent = gui
	black = fadeFrame
	local ig = Instance.new("ScreenGui") -- 등장 이름 표는 HUD 위에
	ig.Name = "BossIntro"
	ig.ResetOnSpawn = false
	ig.IgnoreGuiInset = true
	ig.DisplayOrder = 20
	ig.Parent = player:WaitForChild("PlayerGui")
	introGui = ig

	RunService:BindToRenderStep("ScreenShake", Enum.RenderPriority.Camera.Value + 3, function(dt)
		local now = os.clock()
		-- 체력 낮음(30% 아래): 붉은 테두리가 천천히 숨쉰다
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local ratio = if hum and hum.MaxHealth > 0 and hum.Health > 0 then hum.Health / hum.MaxHealth else 1
		if downed then
			redBase = 0.35 + (math.sin(now * 2.5) + 1) / 2 * 0.15
		elseif ratio < 0.3 then
			local pulse = (math.sin(now * 4) + 1) / 2
			redBase = 0.5 + (ratio / 0.3) * 0.3 + pulse * 0.15
		else
			redBase = 1
		end
		if red and now > hurtUntil then -- 맞은 붉은빛은 빠르게 기본값으로 돌아간다
			local cur = red.ImageTransparency
			red.ImageTransparency = cur + (redBase - cur) * math.min(1, dt * (if cur < redBase then 3.5 else 6))
		end

		if eye then
			local goal = 1 - 0.8 * eyeGoal ^ 2
			local cur = eye.ImageTransparency
			eye.ImageTransparency = cur + (goal - cur) * math.min(1, dt * 2)
		end

		if now < rumbleUntil then
			trauma = math.max(trauma, rumblePower)
		end
		if trauma <= 0 then
			return
		end
		if player:GetAttribute("NoShake") then
			trauma = 0
			return
		end
		local s = trauma * trauma
		local t = now * 22
		local cam = Workspace.CurrentCamera
		cam.CFrame = cam.CFrame * CFrame.Angles( -- math.noise 는 대략 −0.5~0.5 라서 2배
			MAX_ANGLE * s * 2 * math.noise(t, 0.31),
			MAX_ANGLE * s * 2 * math.noise(0.73, t),
			MAX_ANGLE * 1.3 * s * 2 * math.noise(t, t * 0.5 + 9.1)
		)
		trauma = math.max(0, trauma - dt * DECAY)
	end)
end

return ScreenFx
