-- 창 왼쪽에 튀어나온 책갈피 탭(12-23 사용자 그림 docs/refs/ui_tabs_sketch1~3.png — 가방·장비 창이 같이 씀)
--   고른 탭: 창과 한 몸 — 창의 금테가 S자로 갈라져 나와 탭 둘레를 돌아 다시 붙는다(사이에 선이 없음). 안 고른 탭: 어둡게, 창 뒤로 들어가 있음(「레이어마냥」)
--   누르면: 창은 그대로, 옛 탭이 들어가고 새 탭이 커지며 나온다(「전환할 때 부드럽게」)
--   모양은 시안 셋 중 「가 세로 글자」 확정 + 「살짝만 더 이쁘게」 → 곡선·이음매·끝에 금빛 줄·나올 때 스치는 빛
--   그림 한 장(tools/ui/side_tab.py): 모양 mid(가운데) · top(맨 위 — 창 윗선이 그대로 이어짐) × 겹 fill · rim(바깥 금줄) · mask(속만)
--   local st = SideTabs.attach(win, { { id = "gear", text = "장비" }, … }, "gear", function(id) … end)
--   st.set(id) 밖에서 탭 바꾸기 · st.cell(id) 누르는 자리(튜토리얼 꼬리표용) · st.dot(id, 켤까) 작은 금빛 점(볼 것이 있음)
local TweenService = game:GetService("TweenService")

local UIKit = require(game:GetService("ReplicatedStorage").Shared.UIKit)
local new, C = UIKit.new, UIKit.C

local SideTabs = {}

local IMAGE = "rbxassetid://100632155906005"
-- side_tab.py 와 같은 값: 튀어나오는 길이 · 비스듬한 높이 · 늘어나는 가운데 · 바깥 여백(옆, 위아래) · 창 안으로 덮는 너비
local P, S, MID, MX, MY, RIGHT = 58, 22, 36, 7, 28, 4
local CELL = Vector2.new((P + MX + RIGHT) * 2, (S * 2 + MID + MY * 2) * 2)
local AT = { mid = { fill = 0, rim = 142, mask = 284 }, top = { fill = 426, rim = 568, mask = 710 } }
local TUCK = 15 -- 안 고른 탭이 창 뒤로 들어가는 길이
local GROW = 12 -- 고른 탭이 커지는 높이
local LAP = 25 -- 이웃 탭이 겹치는 높이(비스듬한 부분끼리)
local OUT = TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local QUICK = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local LEAVE = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

local function vertical(text: string): string -- 「장비」 → 「장⏎비」
	local out = {}
	for _, cp in utf8.codes(text) do
		table.insert(out, utf8.char(cp))
	end
	return table.concat(out, "\n")
end

local function keys(...): NumberSequence
	local ks = {}
	for _, k in { ... } do
		table.insert(ks, NumberSequenceKeypoint.new(k[1], k[2]))
	end
	return NumberSequence.new(ks)
end

local function piece(parent, shape: string, layer: string, props)
	props.BackgroundTransparency = 1
	props.Image = IMAGE
	props.ImageRectOffset = Vector2.new(AT[shape][layer], 0)
	props.ImageRectSize = CELL
	props.ScaleType = Enum.ScaleType.Slice
	props.SliceCenter = Rect.new(CELL.X / 2, (MY + S + 14) * 2, CELL.X / 2 + 2, (MY + S + MID - 14) * 2)
	props.SliceScale = 0.5
	props.Parent = parent
	return new("ImageLabel", props)
end

function SideTabs.attach(win, items: { any }, current: string, onPick: (string) -> ())
	local panel = win.panel :: Frame
	local content = panel.Parent :: Frame
	-- 뒤(창 판보다 아래)와 앞(창 판보다 위) 두 겹. 앞 겹은 창 옆선까지만 보이게 자른다
	local back = new("Frame", { Name = "TabsBack", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = panel.ZIndex - 1, Parent = content })
	local front = new("Frame", { Name = "TabsFront", Position = UDim2.fromOffset(-P - MX, -MY), Size = UDim2.new(0, P + MX + RIGHT, 1, MY * 2), ClipsDescendants = true, BackgroundTransparency = 1, ZIndex = panel.ZIndex + 6, Parent = content })
	local over = new("Frame", { Name = "TabsText", Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1, ZIndex = panel.ZIndex + 7, Parent = content })

	-- 창 바깥 금줄은 천천히 숨을 쉰다(Window) → 탭의 금줄도 같은 밝기로
	local rim = panel:FindFirstChild("GoldRim")
	local rimStroke = rim and rim:FindFirstChildOfClass("UIStroke")
	-- 창 바탕 무늬·제목 띠가 창 왼쪽 끝에서 뚝 끊기지 않게: 탭과 이어지는 쪽을 옅게
	local texture = panel:FindFirstChild("Texture")
	if texture then
		new("UIGradient", { Transparency = keys({ 0, 1 }, { 0.045, 0 }, { 1, 0 }), Parent = texture })
	end
	local header = panel:FindFirstChild("Header")
	local headerFade = header and header:FindFirstChildOfClass("UIGradient")
	-- 맨 위 탭을 고르면 창의 왼쪽 위 모서리가 탭 끝으로 옮겨 간다 → 꺾쇠 장식도
	local corner, newCorner = {}, {}
	for _, b in panel:GetChildren() do
		if b.Name == "Bracket" and b:IsA("Frame") and b.AnchorPoint == Vector2.zero then
			table.insert(corner, b)
		end
	end
	for _, size in { UDim2.fromOffset(14, 3), UDim2.fromOffset(3, 14) } do
		table.insert(newCorner, new("Frame", { Size = size, BackgroundColor3 = C.BRACKET, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 5, Parent = front }))
	end

	local tabs = {}
	for i, it in items do
		local n = utf8.len(it.text) or 2
		local shape = if i == 1 then "top" else "mid"
		local t = { id = it.id, i = i, h = n * 22 + (if i == 1 then 40 else 52) }
		-- 뒤 겹: 어둡게, 창 쪽으로 갈수록 그늘
		t.back = piece(back, shape, "fill", { ZIndex = 20 - i, ImageColor3 = Color3.fromRGB(205, 200, 195) })
		new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(0.42, Color3.fromRGB(190, 190, 190)), ColorSequenceKeypoint.new(0.8, Color3.fromRGB(64, 64, 64)), ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 40, 40)) }), Parent = t.back })
		t.backRim = piece(back, shape, "rim", { ZIndex = 20 - i, ImageColor3 = C.BRACKET, ImageTransparency = 0.66 })
		-- 앞 겹: 창과 한 몸(바탕 · 끝에서 번지는 금빛 · 나올 때 스치는 빛 · 금테 · 끝의 금빛 줄)
		t.front = piece(front, shape, "fill", { ZIndex = 1, ImageTransparency = 1 })
		t.wash = piece(front, shape, "mask", { ZIndex = 2, ImageColor3 = C.GOLD, ImageTransparency = 1 })
		new("UIGradient", { Transparency = keys({ 0, 0 }, { 0.5, 0.55 }, { 1, 1 }), Parent = t.wash })
		t.glint = piece(front, shape, "mask", { ZIndex = 3, ImageColor3 = Color3.fromRGB(255, 236, 196), ImageTransparency = 1 })
		t.glintAt = new("UIGradient", { Rotation = 62, Transparency = keys({ 0, 1 }, { 0.4, 1 }, { 0.5, 0 }, { 0.6, 1 }, { 1, 1 }), Offset = Vector2.new(0, -1), Parent = t.glint })
		t.rim = piece(front, shape, "rim", { ZIndex = 4, ImageColor3 = C.BRACKET, ImageTransparency = 1 })
		t.bar = new("Frame", { BackgroundColor3 = C.GOLD, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 4, Parent = front })
		new("UIGradient", { Rotation = 90, Transparency = keys({ 0, 1 }, { 0.22, 0 }, { 0.78, 0 }, { 1, 1 }), Parent = t.bar })
		-- 글자
		t.label = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(P, 90), BackgroundTransparency = 1, Parent = over })
		t.scale = new("UIScale", { Parent = t.label })
		t.text = UIKit.outline(UIKit.text({ Size = UDim2.fromScale(1, 1), Text = vertical(it.text), TextSize = 18, LineHeight = 1.02, Parent = t.label }))
		t.dot = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(7, 7), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Visible = false, Parent = over })
		new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = t.dot })
		new("UIStroke", { Color = Color3.new(), Thickness = 1.5, Parent = t.dot })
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
		local at = 0
		for i, t in tabs do
			at = if t.id == chosen then i else at
		end
		for i, t in tabs do
			local on = t.id == chosen
			local h = t.h + (if on then GROW else 0)
			local slide = if on then 0 elseif hover == t then TUCK - 6 else TUCK
			local size = UDim2.fromOffset(CELL.X / 2, h + MY * 2)
			go(t.back, { Position = UDim2.fromOffset(-P - MX + slide, y - MY), Size = size })
			go(t.backRim, { Position = UDim2.fromOffset(-P - MX + slide, y - MY), Size = size, ImageTransparency = if hover == t and not on then 0.25 else 0.66 })
			for _, f in { t.front, t.wash, t.glint, t.rim } do
				go(f, { Position = UDim2.fromOffset(slide, y), Size = size })
			end
			local y0 = if i == 1 then 14 else S + 2
			go(t.bar, { Position = UDim2.fromOffset(slide + MX + 5, y + MY + y0), Size = UDim2.fromOffset(2, h - y0 - S - 2) })
			-- 앞 겹은 나올 때 빨리 나타나고, 들어갈 때는 미끄러지는 동안 사라진다
			local fade = if on then QUICK else LEAVE
			go(t.front, { ImageTransparency = if on then 0.02 else 1 }, fade)
			go(t.wash, { ImageTransparency = if on then 0.84 else 1 }, fade)
			go(t.rim, { ImageTransparency = if on then (if rimStroke then rimStroke.Transparency else 0.25) else 1 }, fade)
			go(t.bar, { BackgroundTransparency = if on then 0 else 1 }, fade)
			local seen = P - slide
			local cy = y + (if i == 1 then (h - S) / 2 + 6 else h / 2) + (if i == at - 1 then -5 elseif i == at + 1 then 5 else 0) -- 고른 탭의 곡선에 이웃 글자가 안 닿게
			go(t.label, { Position = UDim2.fromOffset(-seen / 2 + (if on then 1 else -2), cy) })
			go(t.text, { TextColor3 = if on then C.GOLD elseif hover == t then C.TEXT else C.DIM }, QUICK)
			go(t.scale, { Scale = if on then 1.14 else 1 })
			go(t.dot, { Position = UDim2.fromOffset(-seen + 13, y + (if i == 1 then 14 else S + 6)) })
			t.hit.Position = UDim2.fromOffset(-seen, y + (if i == 1 then 0 else LAP / 2))
			t.hit.Size = UDim2.fromOffset(seen, h - (if i == 1 then LAP / 2 else LAP))
			t.on = on
			if i == 1 then
				topOn = on
			end
			y += h - LAP
		end
		for _, b in corner do
			go(b, { BackgroundTransparency = if topOn then 1 else 0 }, QUICK)
		end
		for _, b in newCorner do
			go(b, { BackgroundTransparency = if topOn then 0 else 1 }, QUICK)
			go(b, { Position = UDim2.fromOffset(MX - 5 + (if topOn then 0 else TUCK), MY - 5) })
		end
		if headerFade then
			headerFade.Transparency = if topOn then keys({ 0, 1 }, { 0.06, 0.05 }, { 1, 0.75 }) else keys({ 0, 0 }, { 1, 0.75 })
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

	-- 내용 바꾸기: 창 바탕(무늬까지 같은)이 살짝 덮였다 걷히고, 내용은 탭 쪽에서 조금 밀려 들어온다
	local body = win.body :: Frame
	local home = body.Position
	local veil = new("Frame", { Name = "Veil", Position = UDim2.fromOffset(8, 54), Size = UDim2.new(1, -14, 1, -60), BackgroundColor3 = C.PANEL, BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = body.ZIndex + 20, Parent = panel })
	local veilTex = nil
	if texture then
		veilTex = texture:Clone()
		veilTex.ImageTransparency = 1
		veilTex.Position = UDim2.fromOffset(-8, -54)
		veilTex.Size = UDim2.new(1, 14, 1, 60)
		veilTex.Parent = veil
	end
	local function cover(on: boolean, time: number)
		local ti = TweenInfo.new(time, Enum.EasingStyle.Quad, if on then Enum.EasingDirection.In else Enum.EasingDirection.Out)
		TweenService:Create(veil, ti, { BackgroundTransparency = if on then 0 else 1 }):Play()
		if veilTex then
			TweenService:Create(veilTex, ti, { ImageTransparency = if on then texture.ImageTransparency else 1 }):Play()
		end
	end
	local turn = 0
	local api = {}
	function api.set(id: string)
		if id == chosen then
			return
		end
		chosen = id
		turn += 1
		local my = turn
		layout()
		for _, t in tabs do
			if t.id == id then
				t.glintAt.Offset = Vector2.new(0, -0.75)
				t.glint.ImageTransparency = 0.72
				TweenService:Create(t.glintAt, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Offset = Vector2.new(0, 0.75) }):Play()
				TweenService:Create(t.glint, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play()
			end
		end
		cover(true, 0.08)
		task.delay(0.085, function()
			if my ~= turn or not veil.Parent then
				return
			end
			onPick(id)
			body.Position = home + UDim2.fromOffset(-14, 0)
			TweenService:Create(body, OUT, { Position = home }):Play()
			cover(false, 0.2)
		end)
	end
	local function find(id: string)
		for _, t in tabs do
			if t.id == id then
				return t
			end
		end
		return nil
	end
	function api.cell(id: string): GuiObject?
		local t = find(id)
		return t and t.hit
	end
	function api.dot(id: string, on: boolean)
		local t = find(id)
		if t then
			t.dot.Visible = on
		end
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
