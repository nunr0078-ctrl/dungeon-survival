-- 창 왼쪽에 튀어나온 책갈피 탭(12-23 사용자 그림 docs/refs/ui_tabs_sketch1~3.png — 가방·장비 창이 같이 씀)
--   고른 탭: 창과 한 몸 — 창의 금테가 탭 둘레로 이어져 돌아 나간다(사이에 선이 없음). 안 고른 탭: 어둡게, 창 뒤로 들어가 있음(「레이어마냥」)
--   누르면: 창은 그대로, 옛 탭이 들어가고 새 탭이 커지며 나온다(「전환할 때 부드럽게」)
--   그림 한 장(tools/ui/side_tab.py): 모양 mid(가운데) · top(맨 위 — 창 윗선이 그대로 이어짐) × 겹 fill · rim(바깥 금줄) · mask(금빛 물들이기)
--   local st = SideTabs.attach(win, { { id = "gear", text = "장비", art = "rbxassetid://…" }, … }, "gear", function(id) … end)
--   st.set(id) 밖에서 탭 바꾸기 · st.cell(id) 누르는 자리(튜토리얼 꼬리표용)
local TweenService = game:GetService("TweenService")

local UIKit = require(game:GetService("ReplicatedStorage").Shared.UIKit)
local new, C = UIKit.new, UIKit.C

local SideTabs = {}
SideTabs.STYLE = "A" -- A 세로 글자(그림 그대로) · B 그림 + 이름 · C 가로 글자

local IMAGE = "rbxassetid://139601092461749"
local S, M, RIGHT, MID = 16, 7, 4, 24 -- 비스듬한 높이 · 바깥 여백 · 창 안으로 덮는 너비 · 늘어나는 가운데(side_tab.py 와 같은 값)
local RECT = {
	A = { P = 58, w = 138, mid = { fill = { 0, 0 }, rim = { 142, 0 }, mask = { 284, 0 } }, top = { fill = { 426, 0 }, rim = { 568, 0 }, mask = { 710, 0 } } },
	B = { P = 72, w = 166, mid = { fill = { 852, 0 }, rim = { 0, 144 }, mask = { 170, 144 } }, top = { fill = { 340, 144 }, rim = { 510, 144 }, mask = { 680, 144 } } },
	C = { P = 96, w = 214, mid = { fill = { 0, 288 }, rim = { 218, 288 }, mask = { 436, 288 } }, top = { fill = { 654, 288 }, rim = { 0, 432 }, mask = { 218, 432 } } },
}
local TUCK = 16 -- 안 고른 탭이 창 뒤로 들어가는 길이
local GROW = 14 -- 고른 탭이 커지는 높이
local LAP = 13 -- 이웃 탭이 겹치는 높이(비스듬한 부분끼리)
local TIME = 0.24
local OUT = TweenInfo.new(TIME, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local QUICK = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function vertical(text: string): string -- 「장비」 → 「장⏎비」
	local out = {}
	for _, cp in utf8.codes(text) do
		table.insert(out, utf8.char(cp))
	end
	return table.concat(out, "\n")
end

function SideTabs.width(): number
	return RECT[SideTabs.STYLE].P
end

function SideTabs.attach(win, items: { any }, current: string, onPick: (string) -> ())
	local style = SideTabs.STYLE
	local R = RECT[style]
	local P = R.P
	local panel = win.panel :: Frame
	local content = panel.Parent :: Frame
	-- 뒤(창 판보다 아래)와 앞(창 판보다 위) 두 겹. 앞 겹은 창 옆선까지만 보이게 자른다
	local back = new("Frame", { Name = "TabsBack", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = panel.ZIndex - 1, Parent = content })
	local front = new("Frame", { Name = "TabsFront", Position = UDim2.fromOffset(-P - M - 4, -M), Size = UDim2.new(0, P + M + 4 + RIGHT, 1, M * 2), ClipsDescendants = true, BackgroundTransparency = 1, ZIndex = panel.ZIndex + 6, Parent = content })
	local over = new("Frame", { Name = "TabsText", Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1, ZIndex = panel.ZIndex + 7, Parent = content })

	local function piece(parent, shape: string, layer: string, props)
		local r = R[shape][layer]
		props.BackgroundTransparency = 1
		props.Image = IMAGE
		props.ImageRectOffset = Vector2.new(r[1], r[2])
		props.ImageRectSize = Vector2.new(R.w, (S * 2 + MID + M * 2) * 2)
		props.ScaleType = Enum.ScaleType.Slice
		props.SliceCenter = Rect.new(R.w / 2, (M + S + 4) * 2, R.w / 2 + 2, (M + S + MID - 4) * 2)
		props.SliceScale = 0.5
		props.Parent = parent
		return new("ImageLabel", props)
	end

	-- 창 바깥 금줄은 천천히 숨을 쉰다(Window) → 탭의 금줄도 같은 밝기로
	local rim = panel:FindFirstChild("GoldRim")
	local rimStroke = rim and rim:FindFirstChildOfClass("UIStroke")
	-- 맨 위 탭을 고르면 창의 왼쪽 위 모서리가 탭 끝으로 옮겨 간다 → 꺾쇠 장식도
	local corner = {}
	for _, b in panel:GetChildren() do
		if b.Name == "Bracket" and b:IsA("Frame") and b.AnchorPoint == Vector2.zero then
			table.insert(corner, b)
		end
	end
	local newCorner = {}
	for _, size in { UDim2.fromOffset(14, 3), UDim2.fromOffset(3, 14) } do
		table.insert(newCorner, new("Frame", { Size = size, BackgroundColor3 = C.BRACKET, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3, Parent = front }))
	end

	local tabs = {}
	for i, it in items do
		local n = utf8.len(it.text) or 2
		local h = if style == "A" then n * 23 + 38 elseif style == "B" then 88 else 62
		local shape = if i == 1 then "top" else "mid"
		local t = { id = it.id, h = h - (if i == 1 then 8 else 0), shape = shape, i = i }
		-- 뒤 겹: 어둡게, 창 쪽으로 갈수록 그늘
		t.back = piece(back, shape, "fill", { ZIndex = 20 - i, ImageColor3 = Color3.fromRGB(196, 190, 184) })
		new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.45, Color3.fromRGB(200, 200, 200)), ColorSequenceKeypoint.new(0.85, Color3.fromRGB(70, 70, 70)), ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 40, 40)) }), Parent = t.back })
		t.backRim = piece(back, shape, "rim", { ZIndex = 20 - i, ImageColor3 = C.BRACKET, ImageTransparency = 0.62 })
		-- 앞 겹: 창과 한 몸
		t.front = piece(front, shape, "fill", { ZIndex = 1, ImageTransparency = 1 })
		t.wash = piece(front, shape, "mask", { ZIndex = 1, ImageColor3 = C.GOLD, ImageTransparency = 1 })
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = t.wash })
		t.rim = piece(front, shape, "rim", { ZIndex = 2, ImageColor3 = C.BRACKET, ImageTransparency = 1 })
		-- 글자·그림
		t.label = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(P, 80), BackgroundTransparency = 1, Parent = over })
		t.scale = new("UIScale", { Parent = t.label })
		if style == "B" then
			t.art = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -9), Size = UDim2.fromOffset(38, 38), BackgroundTransparency = 1, Image = it.art or "", ScaleType = Enum.ScaleType.Fit, Parent = t.label })
			t.text = UIKit.outline(UIKit.text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 20), Size = UDim2.new(1, 0, 0, 18), Text = it.text, TextSize = 14, Parent = t.label }))
		else
			t.text = UIKit.outline(UIKit.text({ Size = UDim2.fromScale(1, 1), Text = if style == "A" then vertical(it.text) else it.text, TextSize = 18, LineHeight = 1.05, Parent = t.label }))
		end
		t.hit = new("TextButton", { Name = "Tab_" .. it.id, BackgroundTransparency = 1, Text = "", ZIndex = 9, Parent = over })
		tabs[i] = t
	end

	local hover: any = nil
	local chosen = current
	local function layout(instant: boolean?, info: TweenInfo?)
		local function go(inst: Instance, props, ti: TweenInfo?)
			if instant then
				for k, v in props do
					(inst :: any)[k] = v
				end
			else
				TweenService:Create(inst, ti or info or OUT, props):Play()
			end
		end
		local y = 0
		local topOn = false
		for i, t in tabs do
			local on = t.id == chosen
			local h = t.h + (if on then GROW else 0)
			local slide = if on then 0 elseif hover == t then TUCK - 6 else TUCK
			local yy = if i == 1 then 0 else y
			local pos = UDim2.fromOffset(-P - M + slide, yy - M)
			local size = UDim2.fromOffset(R.w / 2, h + M * 2)
			go(t.back, { Position = pos, Size = size })
			go(t.backRim, { Position = pos, Size = size, ImageTransparency = if hover == t and not on then 0.25 else 0.62 })
			local fpos = UDim2.fromOffset(4 + slide, yy) -- 앞 겹 틀 안에서의 자리
			for _, f in { t.front, t.wash, t.rim } do
				go(f, { Position = fpos, Size = size })
			end
			-- 앞 겹은 나올 때 빨리 나타나고, 들어갈 때는 미끄러지는 동안 사라진다
			local fade = if on then QUICK else TweenInfo.new(TIME * 0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			go(t.front, { ImageTransparency = if on then 0.02 else 1 }, fade)
			go(t.wash, { ImageTransparency = if on then 0.86 else 1 }, fade)
			go(t.rim, { ImageTransparency = if on then (if rimStroke then rimStroke.Transparency else 0.25) else 1 }, fade)
			local seen = P - slide
			go(t.label, { Position = UDim2.fromOffset(-seen / 2 - (if style == "C" then 2 else 1), yy + h / 2 - (if i == 1 then 5 else 0)) })
			go(t.text, { TextColor3 = if on then C.GOLD elseif hover == t then C.TEXT else C.DIM }, QUICK)
			go(t.scale, { Scale = if on then 1.14 else 1 })
			if t.art then
				go(t.art, { ImageTransparency = if on then 0 elseif hover == t then 0.1 else 0.35 }, QUICK)
			end
			t.hit.Position = UDim2.fromOffset(-seen, yy + (if i == 1 then 0 else LAP / 2))
			t.hit.Size = UDim2.fromOffset(seen, h - (if i == 1 then LAP / 2 else LAP))
			t.on = on
			if i == 1 then
				topOn = on
			end
			y = yy + h - LAP
		end
		for _, b in corner do
			go(b, { BackgroundTransparency = if topOn then 1 else 0 }, QUICK)
		end
		local cx = 4 + M - 5 + (if topOn then 0 else TUCK)
		for _, b in newCorner do
			go(b, { BackgroundTransparency = if topOn then 0 else 1 }, QUICK)
			go(b, { Position = UDim2.fromOffset(cx, M - 5) })
		end
	end
	layout(true)
	if rimStroke then
		table.insert(win.conns, rimStroke:GetPropertyChangedSignal("Transparency"):Connect(function()
			for _, t in tabs do
				if t.on and t.rim.ImageTransparency < 0.9 then
					t.rim.ImageTransparency = rimStroke.Transparency
				end
			end
		end))
	end

	-- 내용 바꾸기: 창 바탕색 막이 살짝 덮였다 걷히고, 내용은 탭 쪽에서 조금 밀려 들어온다
	local body = win.body :: Frame
	local home = body.Position
	local veil = new("Frame", { Name = "Veil", Position = UDim2.new(0, 4, 0, 52), Size = UDim2.new(1, -8, 1, -56), BackgroundColor3 = C.PANEL, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = body.ZIndex + 20, Parent = panel })
	local turn = 0
	local api = {}
	function api.set(id: string, quiet: boolean?)
		if id == chosen then
			return
		end
		chosen = id
		turn += 1
		local my = turn
		layout()
		local cover = TweenService:Create(veil, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 0.02 })
		cover:Play()
		task.delay(0.085, function()
			if my ~= turn or not veil.Parent then
				return
			end
			if not quiet then
				onPick(id)
			end
			body.Position = home + UDim2.fromOffset(-14, 0)
			TweenService:Create(body, OUT, { Position = home }):Play()
			TweenService:Create(veil, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
		end)
	end
	function api.cell(id: string): GuiObject?
		for _, t in tabs do
			if t.id == id then
				return t.hit
			end
		end
		return nil
	end
	for _, t in tabs do
		t.hit.Activated:Connect(function()
			hover = nil
			api.set(t.id)
		end)
		t.hit.MouseEnter:Connect(function()
			if t.id ~= chosen then
				hover = t
				layout(false, QUICK)
			end
		end)
		t.hit.MouseLeave:Connect(function()
			if hover == t then
				hover = nil
				layout(false, QUICK)
			end
		end)
	end
	return api
end

return SideTabs
