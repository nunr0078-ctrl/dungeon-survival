-- 설정 창(12-10): 오른쪽 메뉴 「설정」. 시안 B(12-10 사용자 선택) — 왼쪽 항목 고르기, 오른쪽에 그 항목(끌어서 맞추는 막대 · 켜기/끄기 · 키 안내).
--   바꾸면 바로 적용되고(Settings), 조금 뒤 저장된다. 「기본값으로」로 되돌리기.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local GameSettings = require(ReplicatedStorage.Shared.Config.GameSettings)
local Window = require(script.Parent.Window)
local Settings = require(script.Parent.Settings)
local ControlsGuide = require(script.Parent.ControlsGuide)

local new = UIKit.new
local C = UIKit.C
local L = Enum.TextXAlignment.Left
local R = Enum.TextXAlignment.Right

local SettingsWindow = {}

-- 키 안내: 조작 안내 판의 줄 + 몇 가지 더
local EXTRA_KEYS = {
	{ "W A S D", "움직이기" },
	{ "마우스 오른쪽 끌기", "화면 돌리기 (에임이 풀려 있을 때)" },
	{ "Shift", "에임 고정 ↔ 풀기" },
	{ "E", "말 걸기 · 줍기 · 문 열기" },
	{ "마우스 휠", "카메라 가까이 · 멀리" },
	{ "P", "파티 창" },
	{ "G", "다른 사람 가까이서 살펴보기 (파티 초대 · 거래 요청 · 장비 보기)" },
	{ "B 누른 채", "감정표현 휠 (마우스로 고르고 떼기)" },
	{ "Enter · /", "채팅 (머리 위 말풍선)" },
}

local function txt(props)
	local t = UIKit.outline(UIKit.text(props))
	t.RichText = true
	return t
end

local function button(parent, pos: UDim2, size: UDim2, text: string, on: boolean, onClick, textSize: number?)
	local f = UIKit.panel({ small = true, Position = pos, Size = size, Parent = parent })
	if on then
		UIKit.wash(f, C.GOLD, 0.55, 1, 90).ZIndex = 0
		local ring = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = f })
		new("UIStroke", { Color = C.GOLD, Thickness = 1.5, Transparency = 0.1, Parent = ring })
	end
	txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = textSize or 16, TextColor3 = if on then C.GOLD else C.DIM, Parent = f })
	local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
	UIKit.hover(f, hit)
	hit.Activated:Connect(onClick)
	return f
end

-- 끌어서 맞추는 막대(0~1). onChange(v) 는 끄는 동안 계속 불린다
-- 12-10 사용자 「막대기에 동그라미 붙인 것 같아 촌스러움」 → 가는 홈 + 금빛 그라데이션 채움(은은한 번짐) + 25·50·75 눈금 + 마름모 손잡이(올리거나 끌면 살짝 커지고 빛남)
local GOLD_DARK = Color3.fromRGB(122, 94, 46)
local GOLD_LIGHT = Color3.fromRGB(238, 208, 140)
local function slider(parent, y: number, value: number, onChange, conns)
	local TweenService = game:GetService("TweenService")
	local area = new("Frame", { Position = UDim2.new(0, 0, 0, y), Size = UDim2.new(1, -78, 0, 34), BackgroundTransparency = 1, Parent = parent })
	local track = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.new(1, -20, 0, 6), BackgroundColor3 = Color3.fromRGB(16, 15, 14), BorderSizePixel = 0, Parent = area,
	})
	new("UICorner", { CornerRadius = UDim.new(0, 3), Parent = track })
	new("UIStroke", { Color = Color3.fromRGB(66, 58, 46), Thickness = 1, Parent = track })
	for _, t in { 0.25, 0.5, 0.75 } do -- 눈금
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(t, 0.5), Size = UDim2.fromOffset(2, 12), BackgroundColor3 = Color3.fromRGB(96, 84, 62), BackgroundTransparency = 0.35, BorderSizePixel = 0, Parent = track })
	end
	local glow = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(value, 0, 0, 16), BackgroundColor3 = C.GOLD, BackgroundTransparency = 0.84, BorderSizePixel = 0, Parent = track })
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = glow })
	local fill = new("Frame", { Size = UDim2.fromScale(value, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 2, Parent = track })
	new("UICorner", { CornerRadius = UDim.new(0, 3), Parent = fill })
	new("UIGradient", { Color = ColorSequence.new(GOLD_DARK, GOLD_LIGHT), Parent = fill })
	-- 마름모 손잡이: 어두운 속 + 금테 + 가운데 작은 금 보석
	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(value, 0.5), Size = UDim2.fromOffset(16, 16), Rotation = 45,
		BackgroundColor3 = Color3.fromRGB(30, 27, 22), BorderSizePixel = 0, ZIndex = 4, Parent = track,
	})
	local ks = new("UIStroke", { Color = GOLD_LIGHT, Thickness = 1.5, Parent = knob })
	local gem = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = GOLD_LIGHT, BorderSizePixel = 0, ZIndex = 5, Parent = knob })
	local scale = new("UIScale", { Parent = knob })
	local label = txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, y), Size = UDim2.fromOffset(64, 34), Text = math.floor(value * 100 + 0.5) .. "%", TextSize = 18, TextColor3 = C.GOLD, TextXAlignment = R, Parent = parent })
	local function set(v: number)
		v = math.clamp(math.floor(v * 20 + 0.5) / 20, 0, 1) -- 5% 단위
		fill.Size = UDim2.fromScale(v, 1)
		glow.Size = UDim2.new(v, 0, 0, 16)
		knob.Position = UDim2.fromScale(v, 0.5)
		label.Text = math.floor(v * 100 + 0.5) .. "%"
		onChange(v)
	end
	local info = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local over, dragging = false, false
	local function lift()
		local on = over or dragging
		TweenService:Create(scale, info, { Scale = if on then 1.3 else 1 }):Play()
		TweenService:Create(ks, info, { Color = if on then Color3.fromRGB(255, 236, 190) else GOLD_LIGHT }):Play()
		gem.BackgroundColor3 = if on then Color3.fromRGB(255, 236, 190) else GOLD_LIGHT
	end
	local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 6, Parent = area })
	local function fromX(x: number)
		local a, w = track.AbsolutePosition.X, track.AbsoluteSize.X
		if w > 0 then
			set((x - a) / w)
		end
	end
	hit.MouseEnter:Connect(function()
		over = true
		lift()
	end)
	hit.MouseLeave:Connect(function()
		over = false
		lift()
	end)
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			lift()
			fromX(input.Position.X)
		end
	end)
	table.insert(conns, UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			fromX(input.Position.X)
		end
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			lift()
		end
	end))
end

function SettingsWindow.open(camera, onClose)
	-- 12-10 사용자 시안 B: 왼쪽에서 항목(소리·조작·그래픽·화면·키 안내) 고르기 → 오른쪽에 그 항목만
	local win = Window.open({ name = "SettingsWindow", title = "설정", W = 940, H = 640, camera = camera, onClose = onClose })
	local body = win.body
	local render
	local tabs = {}
	for _, sec in GameSettings.SECTIONS do
		local names = {}
		for _, s in GameSettings.LIST do
			if s.section == sec then
				table.insert(names, s.label)
			end
		end
		table.insert(tabs, { sec, table.concat(names, " · ") })
	end
	table.insert(tabs, { "키 안내", "조작키 한눈에" })
	local cur = tabs[1][1]

	render = function()
		body:ClearAllChildren()
		win.setSub("")
		for i, t in tabs do
			local on = cur == t[1]
			local f = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, (i - 1) * 74), Size = UDim2.fromOffset(230, 66), Parent = body })
			if on then
				Window.select(f, true)
			end
			txt({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -24, 0, 26), Text = t[1], TextSize = 20, TextColor3 = if on then C.GOLD else C.TEXT, TextXAlignment = L, Parent = f })
			txt({ Position = UDim2.fromOffset(16, 36), Size = UDim2.new(1, -24, 0, 20), Text = t[2], TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
			local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
			UIKit.hover(f, hit)
			hit.Activated:Connect(function()
				if cur ~= t[1] then
					cur = t[1]
					render()
				end
			end)
		end
		button(body, UDim2.new(0, 0, 1, -50), UDim2.fromOffset(230, 46), "기본값으로", false, function()
			Settings.reset()
			render()
		end, 16)
		local pnl = UIKit.panel({ small = true, Position = UDim2.fromOffset(246, 0), Size = UDim2.new(1, -246, 1, 0), Parent = body })
		local inner = new("Frame", { Position = UDim2.fromOffset(28, 22), Size = UDim2.new(1, -56, 1, -44), BackgroundTransparency = 1, Parent = pnl })
		txt({ Size = UDim2.new(1, 0, 0, 34), Text = cur, TextSize = 26, TextColor3 = C.GOLD, TextXAlignment = L, Parent = inner })
		Window.goldLine(inner, UDim2.fromOffset(0, 42), UDim.new(1, 0))
		if cur ~= "키 안내" then
			txt({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 22), Text = "바꾸면 바로 적용되고 자동으로 저장됩니다", TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = inner })
		end
		if cur == "키 안내" then
			-- 12-16 밤: 글자 1.35배로 줄이 창 밖으로 넘쳐서 — 줄들을 굴려 보는 칸 안에 넣는다
			local list = new("ScrollingFrame", {
				Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 1, -56), BackgroundTransparency = 1, BorderSizePixel = 0,
				CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = inner,
			})
			local rows = {}
			for _, r in EXTRA_KEYS do
				table.insert(rows, r)
			end
			for _, r in ControlsGuide.ROWS or {} do
				table.insert(rows, r)
			end
			local ky = 4
			for _, r in rows do
				txt({ Position = UDim2.fromOffset(0, ky), Size = UDim2.fromOffset(170, 30), Text = r[1], TextSize = 16, TextColor3 = C.GOLD, TextXAlignment = L, TextWrapped = true, Parent = list })
				txt({ Position = UDim2.fromOffset(180, ky), Size = UDim2.new(1, -190, 0, 30), Text = r[2], TextSize = 15, TextXAlignment = L, TextWrapped = true, Parent = list })
				ky += 38
			end
			if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
				txt({ Position = UDim2.fromOffset(0, ky + 4), Size = UDim2.new(1, -10, 0, 40), Text = "폰: 화면 버튼으로 공격·구르기·스킬, 화면을 끌어 돌리기", TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, TextWrapped = true, Parent = list })
				ky += 48
			end
			new("Frame", { Position = UDim2.fromOffset(0, ky), Size = UDim2.fromOffset(1, 8), BackgroundTransparency = 1, Parent = list }) -- 맨 아래 여백(자동 높이용)
			return
		end
		local y = 70
		for _, s in GameSettings.LIST do
			if s.section == cur then
				txt({ Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(220, 28), Text = s.label, TextSize = 20, TextXAlignment = L, Parent = inner })
				if s.desc then
					txt({ Position = UDim2.fromOffset(0, y + 34), Size = UDim2.new(1, 0, 0, 40), Text = s.desc, TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = inner })
				end
				local ctrl = new("Frame", { Position = UDim2.fromOffset(250, y - 2), Size = UDim2.new(1, -250, 0, 34), BackgroundTransparency = 1, Parent = inner })
				if s.kind == "slider" then
					slider(ctrl, 0, Settings.get(s.key), function(v)
						Settings.set(s.key, v)
					end, win.conns)
				else
					local on = Settings.get(s.key) == true
					for i, opt in { { true, "켜기" }, { false, "끄기" } } do
						button(ctrl, UDim2.fromOffset((i - 1) * 110, 0), UDim2.fromOffset(102, 34), opt[2], on == opt[1], function()
							Settings.set(s.key, opt[1])
							render()
						end, 15)
					end
				end
				y += 92
			end
		end
	end

	render()
	win.show()
	return win
end

return SettingsWindow
