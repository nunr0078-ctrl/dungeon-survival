-- 로딩 화면(12-05): 접속하자마자 로블록스 기본 로딩 화면 대신 우리 화면을 띄우고,
-- 게임 안 그림·모형·소리를 미리 불러오며 게이지와 퍼센트를 보여 준다.
-- 12-11 사용자 「마을같이 빛 들어오는 곳이 다 로딩되기 전에 먼저 화면에 들어가지 않게」:
--   ① 내 캐릭터 둘레 마을을 스트리밍으로 다 받고(RequestStreamAroundAsync) 새 부품이 더 안 들어올 때까지 기다림
--   ② 마을(지금 받은 것)·빛·화면 그림을 미리 불러옴 — 여기까지 끝나야 START
--   ③ 던전 쪽 자료·소리는 들어간 뒤 뒤에서 마저 불러옴
--   「건너뛰기」는 없앰(건너뛰면 마을이 덜 들어온 채 보여서).
-- 12-05: 시작 화면과 한 화면 — 제목은 그대로 두고 START 버튼 자리(아래)에 게이지가 뜬다.
-- 다 되거나 건너뛰면 게이지만 사라지고, 같은 모양의 시작 화면(HUD가 만든 것)이 바로 밑에 깔려 있어 START가 나타난다.
-- ReplicatedFirst에서 돌기 때문에 공용 모듈(UIKit 등)을 못 쓴다 — 색·글꼴은 같은 값을 직접 쓴다.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local player = Players.LocalPlayer
-- 12-11 마을/던전 서버 나누기: 다른 서버에서 옮겨 온 거면 시작 화면 없이 바로, 던전 서버면 1층으로 옮겨진 뒤 그 둘레를 받는다
local tdata = TeleportService:GetLocalPlayerTeleportData()
local transfer = type(tdata) == "table" and tdata.transfer == true
local toDungeon = transfer and type(tdata.mode) == "string"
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
	if false and gui.Parent then -- 12-11: 건너뛰기 없앰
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

-- 스트리밍으로 새 부품이 더 안 들어올 때까지(quiet 초 동안 조용하면) 기다린다. 최대 maxWait 초
local function waitSettled(quiet: number, maxWait: number, from: number, to: number)
	local last = os.clock()
	local c = workspace.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") or d:IsA("Light") then -- 소리·효과 같은 작은 것은 계속 생겨도 무시(부품·빛만 본다)
			last = os.clock()
		end
	end)
	local t0 = os.clock()
	while os.clock() - last < quiet and os.clock() - t0 < maxWait do
		target = from + (to - from) * math.min(1, (os.clock() - t0) / maxWait)
		task.wait(0.1)
	end
	c:Disconnect()
	target = to
end

-- 불러올 자료 주소(그림·모형·소리)를 겹치지 않게 모은다 — 같은 모형을 쓰는 부품이 많아 주소로 모으면 훨씬 적다
local function idsOf(d: Instance, out: { string })
	if d:IsA("MeshPart") then
		table.insert(out, d.TextureID) -- 모형 자체(MeshId)는 gather 에서 물체로
	elseif d:IsA("SpecialMesh") then
		table.insert(out, d.TextureId)
	elseif d:IsA("Decal") then
		table.insert(out, d.Texture)
	elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
		table.insert(out, d.Image)
	elseif d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then
		table.insert(out, d.Texture)
	elseif d:IsA("Sky") then
		for _, k in { "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp" } do
			table.insert(out, (d :: any)[k])
		end
	end
end

local function gather(roots: { Instance }): { any }
	local list, seen, n = {}, {}, 0
	local tmp = {}
	for _, root in roots do
		for _, d in root:GetDescendants() do
			table.clear(tmp)
			idsOf(d, tmp)
			for _, id in tmp do
				if id ~= "" and not seen[id] then
					seen[id] = true
					table.insert(list, id)
				end
			end
			if d:IsA("Animation") or d:IsA("MaterialVariant") or d:IsA("SurfaceAppearance") then -- 주소를 못 읽는 것은 통째로
				table.insert(list, d)
			end
			-- 모형·소리는 주소 글자로 넘기면 그림으로 불러 경고만 남는다(12-11 확인) → 같은 주소마다 그 물체 하나를 통째로
			local key = if d:IsA("MeshPart") or d:IsA("SpecialMesh") then "m:" .. (d :: any).MeshId elseif d:IsA("Sound") then "s:" .. (d :: any).SoundId else nil
			if key and #key > 2 and not seen[key] then
				seen[key] = true
				table.insert(list, d)
			end
			n += 1
			if n % 4000 == 0 then
				task.wait()
			end
		end
	end
	return list
end

-- 여러 묶음을 한꺼번에(일꾼 6) 불러온다 — 한 묶음씩 차례로 부르면 기다리는 시간이 쌓여 느리다
local function preload(list: { any }, from: number?, to: number?)
	local total = #list
	local BATCH, WORKERS = 25, 6
	local nextI, done, running = 1, 0, 0
	local function worker()
		running += 1
		while nextI <= total do
			local i = nextI
			nextI += BATCH
			local batch = table.move(list, i, math.min(i + BATCH - 1, total), 1, {})
			-- 12-11: 어떤 자료는 PreloadAsync 가 끝나지 않고 붙잡혀 98%에서 멈췄다 → 한 묶음은 최대 8초만 기다린다
			local fin = false
			task.spawn(function()
				pcall(ContentProvider.PreloadAsync, ContentProvider, batch)
				fin = true
			end)
			local t0 = os.clock()
			while not fin and os.clock() - t0 < 8 do
				task.wait(0.1)
			end
			done += #batch
			if from and to then
				target = from + (to - from) * (done / math.max(total, 1))
				count.Text = string.format("%d / %d", done, total)
			end
		end
		running -= 1
	end
	for _ = 1, WORKERS do
		task.spawn(worker)
	end
	repeat
		task.wait()
	until running == 0 and nextI > total
end

local function run()
	-- 1) 서버와 연결·기본 데이터 받기 (0~10%)
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end
	target = 0.1
	-- 2) 내 캐릭터 둘레 마을 받기 (10~40%) — 던전 서버면 1층으로 옮겨진 다음 그 둘레
	status.Text = if toDungeon then "던전으로 들어가는 중" else "마을을 불러오는 중"
	local char = player.Character or player.CharacterAdded:Wait()
	local root = char:WaitForChild("HumanoidRootPart", 30) :: BasePart?
	if toDungeon then
		local t0 = os.clock()
		while player:GetAttribute("RunFloor") == nil and os.clock() - t0 < 25 do
			task.wait(0.2)
		end
		task.wait(0.3)
		char = player.Character or char
		root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	if root and workspace.StreamingEnabled then
		pcall(function()
			player:RequestStreamAroundAsync(root.Position, 25)
		end)
	end
	if not toDungeon then
		workspace:WaitForChild("Plaza", 20)
	end
	waitSettled(1.5, 25, 0.1, 0.4)
	-- 3) 마을·빛·화면 그림 미리 불러오기 (40~100%) — 여기까지 끝나야 들어간다
	status.Text = if toDungeon then "동굴 빛과 그림을 불러오는 중" else "마을 빛과 그림을 불러오는 중"
	preload(gather({ workspace, game:GetService("Lighting"), game:GetService("MaterialService"), player:WaitForChild("PlayerGui") }), 0.4, 1)
	-- 불러오는 사이 더 들어온 게 있으면 한 번 더 조용해질 때까지
	waitSettled(0.8, 6, 1, 1)
	target = 1
	status.Text = "준비 완료"
	task.wait(0.5) -- 100%가 보이게 잠깐
	-- 4) 던전 쪽 자료·소리는 들어간 뒤 뒤에서 마저(기다리지 않음)
	task.spawn(function()
		preload(gather({ game:GetService("ReplicatedStorage"), game:GetService("SoundService") }))
	end)
end

-- 중간에 오류가 나도 로딩이 멈추지 않게(오류면 그냥 끝으로)
local co = task.spawn(function()
	local ok, err = pcall(run)
	if not ok then
		warn("[LoadingScreen] " .. tostring(err))
		target = 1
	end
end)
repeat
	task.wait()
until target >= 1 and shown >= 0.999 and coroutine.status(co) == "dead"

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
if transfer then
	-- 서버를 옮겨 온 경우: 시작 화면이 없다 → 내 데이터가 오면 화면 전체를 걷는다
	local t0 = os.clock()
	while not player:GetAttribute("DataLoaded") and os.clock() - t0 < 20 do
		task.wait(0.1)
	end
	for _, x in gui:GetDescendants() do
		if x:IsA("TextLabel") or x:IsA("TextButton") then
			TweenService:Create(x, fade, { TextTransparency = 1 }):Play()
		elseif x:IsA("Frame") then
			TweenService:Create(x, fade, { BackgroundTransparency = 1 }):Play()
		end
	end
	task.wait(0.4)
elseif not pg:FindFirstChild("TitleScreen") then
	status.Text = "캐릭터 정보를 받는 중"
	status.TextTransparency = 0
	local t0 = os.clock()
	repeat
		task.wait(0.1)
	until pg:FindFirstChild("TitleScreen") or os.clock() - t0 > 20
end
conn:Disconnect()
gui:Destroy()
