-- 설정 창(12-10): 오른쪽 메뉴 「설정」. 왼쪽 = 소리·조작·그래픽·화면(끌어서 맞추는 막대 · 켜기/끄기), 오른쪽 = 키 안내.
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
local function slider(parent, y: number, value: number, onChange, conns)
	local track = new("Frame", {
		Position = UDim2.new(0, 0, 0, y + 12), Size = UDim2.new(1, -70, 0, 8), BackgroundColor3 = C.WELL, BorderSizePixel = 0, Parent = parent,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = track })
	new("UIStroke", { Color = Color3.fromRGB(70, 64, 54), Thickness = 1, Parent = track })
	local fill = new("Frame", { Size = UDim2.fromScale(value, 1), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = track })
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = fill })
	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(value, 0.5), Size = UDim2.fromOffset(20, 20),
		BackgroundColor3 = Color3.fromRGB(236, 220, 180), BorderSizePixel = 0, ZIndex = 3, Parent = track,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = knob })
	new("UIStroke", { Color = C.GOLD, Thickness = 1.5, Parent = knob })
	local label = txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, y), Size = UDim2.fromOffset(60, 32), Text = math.floor(value * 100 + 0.5) .. "%", TextSize = 17, TextColor3 = C.GOLD, TextXAlignment = R, Parent = parent })
	local function set(v: number)
		v = math.clamp(math.floor(v * 20 + 0.5) / 20, 0, 1) -- 5% 단위
		fill.Size = UDim2.fromScale(v, 1)
		knob.Position = UDim2.fromScale(v, 0.5)
		label.Text = math.floor(v * 100 + 0.5) .. "%"
		onChange(v)
	end
	local hit = new("TextButton", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 32),
		BackgroundTransparency = 1, Text = "", ZIndex = 5, Parent = track,
	})
	local dragging = false
	local function fromX(x: number)
		local a, w = track.AbsolutePosition.X, track.AbsoluteSize.X
		if w > 0 then
			set((x - a) / w)
		end
	end
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			fromX(input.Position.X)
		end
	end)
	table.insert(conns, UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			fromX(input.Position.X)
		end
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
end

function SettingsWindow.open(camera, onClose)
	local win = Window.open({ name = "SettingsWindow", title = "설정", W = 940, H = 700, camera = camera, onClose = onClose })
	local body = win.body
	local render

	render = function()
		body:ClearAllChildren()
		win.setSub("")
		-- 왼쪽: 설정
		local left = UIKit.panel({ small = true, Size = UDim2.new(0, 520, 1, 0), Parent = body })
		local scroll = new("ScrollingFrame", {
			Position = UDim2.fromOffset(18, 14), Size = UDim2.new(1, -30, 1, -28), BackgroundTransparency = 1, BorderSizePixel = 0,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = left,
		})
		local y = 0
		for _, section in GameSettings.SECTIONS do
			txt({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, -10, 0, 26), Text = section, TextSize = 20, TextColor3 = C.GOLD, TextXAlignment = L, Parent = scroll })
			Window.goldLine(scroll, UDim2.fromOffset(0, y + 30), UDim.new(1, -10))
			y += 40
			for _, s in GameSettings.LIST do
				if s.section == section then
					local row = new("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, -10, 0, if s.desc then 52 else 36), BackgroundTransparency = 1, Parent = scroll })
					txt({ Size = UDim2.new(0, 160, 0, 32), Text = s.label, TextSize = 17, TextXAlignment = L, Parent = row })
					if s.desc then
						txt({ Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 20), Text = s.desc, TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = row })
					end
					local ctrl = new("Frame", { Position = UDim2.fromOffset(170, 0), Size = UDim2.new(1, -170, 0, 32), BackgroundTransparency = 1, Parent = row })
					if s.kind == "slider" then
						slider(ctrl, 0, Settings.get(s.key), function(v)
							Settings.set(s.key, v)
						end, win.conns)
					else
						local on = Settings.get(s.key) == true
						for i, opt in { { true, "켜기" }, { false, "끄기" } } do
							button(ctrl, UDim2.fromOffset((i - 1) * 104, 0), UDim2.fromOffset(96, 32), opt[2], on == opt[1], function()
								Settings.set(s.key, opt[1])
								render()
							end, 15)
						end
					end
					y += if s.desc then 56 else 42
				end
			end
			y += 8
		end

		-- 오른쪽: 키 안내
		local right = UIKit.panel({ small = true, Position = UDim2.fromOffset(536, 0), Size = UDim2.new(1, -536, 1, 0), Parent = body })
		txt({ Position = UDim2.fromOffset(18, 14), Size = UDim2.new(1, -36, 0, 26), Text = "키 안내", TextSize = 20, TextColor3 = C.GOLD, TextXAlignment = L, Parent = right })
		Window.goldLine(right, UDim2.fromOffset(18, 44), UDim.new(1, -36))
		local rows = {}
		for _, r in EXTRA_KEYS do
			table.insert(rows, r)
		end
		for _, r in ControlsGuide.ROWS or {} do
			table.insert(rows, r)
		end
		local ky = 56
		for _, r in rows do
			txt({ Position = UDim2.fromOffset(18, ky), Size = UDim2.fromOffset(128, 30), Text = r[1], TextSize = 15, TextColor3 = C.GOLD, TextXAlignment = L, TextWrapped = true, Parent = right })
			txt({ Position = UDim2.fromOffset(150, ky), Size = UDim2.new(1, -168, 0, 30), Text = r[2], TextSize = 14, TextXAlignment = L, TextWrapped = true, Parent = right })
			ky += 36
		end
		-- 아래: 기본값으로 · 안내
		button(right, UDim2.new(0, 18, 1, -56), UDim2.fromOffset(150, 40), "기본값으로", false, function()
			Settings.reset()
			render()
		end, 15)
		txt({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -22), Size = UDim2.fromOffset(200, 24), Text = "바꾸면 바로 적용 · 자동 저장", TextSize = 13, TextColor3 = C.DIM, TextXAlignment = R, Parent = right })
		if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
			txt({ Position = UDim2.fromOffset(18, ky + 4), Size = UDim2.new(1, -36, 0, 40), Text = "폰: 화면 버튼으로 공격·구르기·스킬, 화면을 끌어 돌리기", TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, TextWrapped = true, Parent = right })
		end
	end

	render()
	win.show()
	return win
end

return SettingsWindow
