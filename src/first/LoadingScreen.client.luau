-- 로딩 화면(12-05): 접속하자마자 로블록스 기본 로딩 화면 대신 우리 화면을 띄우고,
-- 게임 안 그림·모형·소리를 미리 불러오며 게이지와 퍼센트를 보여 준다. 2초 뒤부터 「건너뛰기」 버튼.
-- 12-05: 시작 화면과 한 화면 — 제목은 그대로 두고 START 버튼 자리(아래)에 게이지가 뜬다.
-- 다 되거나 건너뛰면 게이지만 사라지고, 같은 모양의 시작 화면(HUD가 만든 것)이 바로 밑에 깔려 있어 START가 나타난다.
-- ReplicatedFirst에서 돌기 때문에 공용 모듈(UIKit 등)을 못 쓴다 — 색·글꼴은 같은 값을 직접 쓴다.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local FAMILY = "rbxasset://fonts/families/Merriweather.json"
local BOLD = Font.new(FAMILY, Enum.FontWeight.Bold)
local HEAVY = Font.new(FAMILY, Enum.FontWeight.Heavy)
local GOLD = Color3.fromRGB(214, 180, 108)
local TEXT = Color3.fromRGB(232, 226, 212)
local DIM = Color3.fromRGB(160, 154, 142)
local SKIP_AFTER = 2 -- 초

local function new(class: string, props)
	local inst = Instance.new(class)
	for k, v in props do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	inst.Parent = props.Parent
	return inst
end

local gui = new("ScreenGui", { Name = "LoadingScreen", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1000, Parent = player:WaitForChild("PlayerGui") })
ReplicatedFirst:RemoveDefaultLoadingScreen()

local bg = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 7, 10), BorderSizePixel = 0, Active = true, Parent = gui })
new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(46, 30, 70), Color3.fromRGB(6, 5, 8)), Rotation = 90, Parent = bg })

local title = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.38), Size = UDim2.fromScale(0.9, 0.16),
	BackgroundTransparency = 1, FontFace = HEAVY, Text = "DUNGEON SURVIVAL", TextScaled = true, TextColor3 = Color3.fromRGB(236, 206, 140), Parent = bg,
})
new("UITextSizeConstraint", { MaxTextSize = 110, Parent = title })
new("UIStroke", { Color = Color3.fromRGB(20, 12, 4), Thickness = 3, Parent = title })
local sub = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.05),
	BackgroundTransparency = 1, FontFace = BOLD, Text = "던전에서 살아남기", TextScaled = true, TextColor3 = Color3.fromRGB(180, 170, 200), Parent = bg,
})
new("UITextSizeConstraint", { MaxTextSize = 30, Parent = sub })

-- 게이지: 어두운 홈 + 금빛 채움 + 위에 「불러오는 중 · 42%」
local BAR_W = 520
local track = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.fromOffset(BAR_W, 12),
	BackgroundColor3 = Color3.fromRGB(18, 16, 20), BorderSizePixel = 0, Parent = bg,
})
new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = track })
new("UIStroke", { Color = Color3.fromRGB(120, 98, 60), Thickness = 1, Transparency = 0.2, Parent = track })
new("UISizeConstraint", { MaxSize = Vector2.new(BAR_W, 12), Parent = track })
local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GOLD, BorderSizePixel = 0, Parent = track })
new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = fill })
new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(150, 110, 50), Color3.fromRGB(240, 210, 140)), Parent = fill })
-- 채움 끝에서 반짝이는 작은 빛
local glint = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = Color3.fromRGB(255, 236, 190), BackgroundTransparency = 0.55, BorderSizePixel = 0, Parent = fill })
new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = glint })

local status = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.7, -16), Size = UDim2.fromOffset(BAR_W, 24),
	BackgroundTransparency = 1, FontFace = BOLD, Text = "접속하는 중", TextSize = 18, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left, Parent = bg,
})
local pct = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.7, -16), Size = UDim2.fromOffset(BAR_W, 24),
	BackgroundTransparency = 1, FontFace = HEAVY, Text = "0%", TextSize = 20, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right, Parent = bg,
})
local count = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.7, 14), Size = UDim2.fromOffset(BAR_W, 20),
	BackgroundTransparency = 1, FontFace = BOLD, Text = "", TextSize = 14, TextColor3 = Color3.fromRGB(110, 104, 96), TextXAlignment = Enum.TextXAlignment.Right, Parent = bg,
})

-- 건너뛰기(오른쪽 아래, 2초 뒤에 나타남)
local skip = new("TextButton", {
	AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -36, 1, -32), Size = UDim2.fromOffset(150, 44),
	BackgroundColor3 = Color3.fromRGB(28, 26, 30), BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = true,
	FontFace = BOLD, Text = "건너뛰기  ▶", TextSize = 18, TextColor3 = TEXT, TextTransparency = 1, Visible = false, Parent = bg,
})
new("UICorner", { CornerRadius = UDim.new(0, 6), Parent = skip })
local skipStroke = new("UIStroke", { Color = Color3.fromRGB(150, 120, 70), Thickness = 1, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = skip })

local skipped = false
skip.Activated:Connect(function()
	skipped = true
end)
task.delay(SKIP_AFTER, function()
	if gui.Parent then
		skip.Visible = true
		local t = TweenInfo.new(0.4)
		TweenService:Create(skip, t, { BackgroundTransparency = 0.1, TextTransparency = 0 }):Play()
		TweenService:Create(skipStroke, t, { Transparency = 0.2 }):Play()
	end
end)

-- 보이는 퍼센트는 실제 값을 부드럽게 따라간다
local target, shown = 0, 0
local conn = RunService.RenderStepped:Connect(function(dt)
	shown += (target - shown) * math.min(1, dt * 6)
	if target - shown < 0.002 then
		shown = target
	end
	fill.Size = UDim2.fromScale(shown, 1)
	pct.Text = string.format("%d%%", math.floor(shown * 100 + 0.5))
	glint.BackgroundTransparency = 0.55 + 0.25 * math.sin(os.clock() * 5)
end)

-- 그림·모형·소리 같은 불러올 것이 붙은 것만 골라 모은다
local function hasContent(d: Instance): boolean
	return d:IsA("Decal") or d:IsA("MeshPart") or d:IsA("SpecialMesh") or d:IsA("Sound") or d:IsA("ImageLabel") or d:IsA("ImageButton")
		or d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("SurfaceAppearance") or d:IsA("Sky") or d:IsA("Animation")
		or d:IsA("MaterialVariant")
end

local function run()
	-- 1) 서버와 연결·기본 데이터 받기 (0~10%)
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	target = 0.1
	if skipped then
		return
	end
	-- 2) 불러올 것 모으기
	status.Text = "게임 자료를 불러오는 중"
	local list = {}
	local seen = 0
	for _, root in { game:GetService("ReplicatedStorage"), workspace, game:GetService("Lighting"), game:GetService("SoundService"), game:GetService("MaterialService"), player:WaitForChild("PlayerGui") } do
		for _, d in root:GetDescendants() do
			if hasContent(d) then
				table.insert(list, d)
			end
			seen += 1
			if seen % 4000 == 0 then
				task.wait()
				if skipped then
					return
				end
			end
		end
	end
	-- 3) 묶음으로 미리 불러오기 (10~100%)
	local total = #list
	local BATCH = 40
	for i = 1, total, BATCH do
		if skipped then
			return
		end
		local batch = table.move(list, i, math.min(i + BATCH - 1, total), 1, {})
		pcall(function()
			ContentProvider:PreloadAsync(batch)
		end)
		local done = math.min(i + BATCH - 1, total)
		target = 0.1 + 0.9 * (done / math.max(total, 1))
		count.Text = string.format("%d / %d", done, total)
	end
	target = 1
	status.Text = "준비 완료"
	task.wait(0.5) -- 100%가 보이게 잠깐
end

local co = task.spawn(run)
repeat
	task.wait()
until skipped or (target >= 1 and shown >= 0.999 and coroutine.status(co) == "dead")

-- 게이지·건너뛰기만 서서히 사라진다(제목·바탕은 그대로 — 밑의 시작 화면과 똑같다)
skip.Active = false
local fade = TweenInfo.new(0.35)
for _, d in { track, status, pct, count, skip } do
	for _, x in { d, table.unpack(d:GetDescendants()) } do
		if x:IsA("TextLabel") or x:IsA("TextButton") then
			TweenService:Create(x, fade, { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		elseif x:IsA("Frame") then
			TweenService:Create(x, fade, { BackgroundTransparency = 1 }):Play()
		elseif x:IsA("UIStroke") then
			TweenService:Create(x, fade, { Transparency = 1 }):Play()
		end
	end
end
task.wait(0.4)
-- 밑에 시작 화면이 깔릴 때까지 기다렸다가(데이터 받는 중이면 「접속하는 중」) 이 화면을 걷는다 — 바뀌는 게 안 보임
local pg = player:WaitForChild("PlayerGui")
if not pg:FindFirstChild("TitleScreen") then
	status.Text = "캐릭터 정보를 받는 중"
	status.TextTransparency = 0
	local t0 = os.clock()
	repeat
		task.wait(0.1)
	until pg:FindFirstChild("TitleScreen") or os.clock() - t0 > 20
end
conn:Disconnect()
gui:Destroy()
