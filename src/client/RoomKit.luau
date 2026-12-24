-- 강화 방 창의 공통 화면(12-24): 대장간 강화(EnhanceRoom) · 정수 강화(EssenceRoom)가 같이 씀 → 두 창의 모양이 늘 똑같다
--   사용자 확정: 배치 「가」(방 전체) + 판 「1. 판 없이 글자만」 — 양 끝만 어둡게 깔고 왼쪽 목록 · 오른쪽 큰 숫자
--   규칙(DECISIONS §15·§17): 색은 아이보리 + 금 하나 · 결과를 글로 쓰지 않음 · 설명 글 없음
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local IconAssets = require(ReplicatedStorage.Shared.Config.IconAssets)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local TutorTag = require(script.Parent.TutorTag)
local Window = require(script.Parent.Window)

local new, C = UIKit.new, UIKit.C
local L, R, MID = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local rgb = Color3.fromRGB
local player = Players.LocalPlayer
local IVORY, GREY, DARK = rgb(238, 232, 220), rgb(118, 114, 107), rgb(92, 88, 82)
local BASE_H, MIN_W = 900, 1360 -- 이 크기로 그리고 화면에 맞춰 줄임
local EDGE = 56 -- 화면 끝에서 글자까지
local WIDE = 372 -- 목록·자세히 너비

local K = { IVORY = IVORY, GREY = GREY, DARK = DARK, EDGE = EDGE, WIDE = WIDE }

---------------------------------------------------------------- 그리는 도구
function K.txt(p)
	p.BackgroundTransparency = 1
	p.FontFace = p.FontFace or UIKit.Font
	p.TextColor3 = p.TextColor3 or C.TEXT
	p.TextSize = p.TextSize or 16
	p.RichText = true
	p.TextXAlignment = p.TextXAlignment or L
	return UIKit.outline(new("TextLabel", p))
end
local txt = K.txt

function K.hair(parent, x, y, w, h, col, a, b)
	local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = col, BorderSizePixel = 0, Parent = parent })
	new("UIGradient", { Transparency = NumberSequence.new(a, b), Parent = f })
	return f
end
local hair = K.hair

function K.click(parent, onClick)
	local b = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 9, Parent = parent })
	b.Activated:Connect(onClick)
	return b
end
local click = K.click

function K.comma(n: number): string
	return ((tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()):gsub("^,", ""))
end
local comma = K.comma

local function shade(parent, left: boolean, w: number)
	local f = new("Frame", {
		AnchorPoint = Vector2.new(if left then 0 else 1, 0), Position = UDim2.fromScale(if left then 0 else 1, 0), Size = UDim2.new(0, w, 1, 0),
		BackgroundColor3 = rgb(8, 6, 5), BorderSizePixel = 0, Parent = parent,
	})
	new("UIGradient", { Rotation = if left then 0 else 180, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.08), NumberSequenceKeypoint.new(0.55, 0.32), NumberSequenceKeypoint.new(1, 1) }), Parent = f })
end

---------------------------------------------------------------- 왼쪽 목록
-- rows: { { name, level, on = 고른 것, art = function(칸, 크기, 자리), tag, tap } } · worn = 앞에서 몇 개까지가 끼고 있는 것(그 뒤에 가는 줄) · state.y = 스크롤 자리
function K.list(root, H: number, title: string, rows: { any }, worn: number, state: any, empty: string)
	local W = WIDE
	txt({ Position = UDim2.fromOffset(EDGE, 92), Size = UDim2.fromOffset(300, 44), Text = title, TextSize = 34, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, Parent = root })
	hair(root, EDGE, 146, W - 12, 1, C.BRACKET, 0.3, 1)
	local sf = new("ScrollingFrame", {
		Position = UDim2.fromOffset(EDGE, 156), Size = UDim2.fromOffset(W + 10, H - 156 - 56), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = C.BRACKET, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), Parent = root,
	})
	local y = 4
	for i, row in rows do
		if i == worn + 1 and worn > 0 then
			hair(sf, 0, y + 10, W - 12, 1, C.BRACKET, 0.55, 1)
			y += 21
		end
		local now = row.on
		local h = if now then 78 else 60
		local f = new("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(W - 12, h), BackgroundTransparency = 1, Parent = sf })
		if now then
			hair(f, 0, 0, W - 12, h, C.GOLD, 0.88, 1)
			new("Frame", { Position = UDim2.fromOffset(0, 10), Size = UDim2.fromOffset(2, h - 20), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = f })
		end
		row.art(f, if now then 52 else 38, UDim2.fromOffset(40, h / 2))
		txt({
			Position = UDim2.fromOffset(80, 0), Size = UDim2.new(1, -150, 1, 0), Text = row.name, TextSize = if now then 22 else 17,
			TextColor3 = if now then IVORY else C.DIM, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f,
		})
		txt({
			Position = UDim2.new(1, -72, 0, 0), Size = UDim2.new(0, 60, 1, 0), Text = tostring(row.level), TextSize = if now then 34 else 20, FontFace = UIKit.FontHeavy,
			TextColor3 = if now then IVORY else GREY, TextXAlignment = R, Parent = f,
		})
		if not now then
			UIKit.hover(f, click(f, row.tap))
			if row.tag then
				TutorTag.set(f, row.tag)
			end
		end
		y += h
	end
	if #rows == 0 then
		txt({ Position = UDim2.fromOffset(16, 0), Size = UDim2.fromOffset(300, 60), Text = empty, TextSize = 17, TextColor3 = C.DIM, Parent = sf })
	end
	sf.CanvasSize = UDim2.fromOffset(0, y + 8)
	sf.CanvasPosition = Vector2.new(0, state.y or 0)
	sf:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		state.y = sf.CanvasPosition.Y
	end)
end

---------------------------------------------------------------- 오른쪽 조각들
-- 이름 + 지금 → 다음(큰 숫자 하나). 반환: 다음 줄 자리
function K.head(root, x: number, y: number, w: number, name: string, level: number, top: boolean, pop: boolean?): number
	txt({ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 38), Text = name, TextSize = 28, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, TextTruncate = Enum.TextTruncate.AtEnd, Parent = root })
	y += 46
	local big = txt({
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(if top then x else x + 158, y + 44), Size = UDim2.fromOffset(200, 100), Text = tostring(if top then level else level + 1),
		TextSize = 88, FontFace = UIKit.FontHeavy, TextColor3 = IVORY, Parent = root,
	})
	if not top then
		txt({ Position = UDim2.fromOffset(x, y + 34), Size = UDim2.fromOffset(90, 44), Text = tostring(level), TextSize = 38, FontFace = UIKit.FontHeavy, TextColor3 = GREY, Parent = root })
		hair(root, x + 66, y + 58, 82, 1, C.BRACKET, 0.9, 0.2)
	end
	if pop then
		local sc = new("UIScale", { Scale = 1.28, Parent = big })
		TweenService:Create(sc, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	return y + 104
end

-- 능력치 한 줄: 이름 ……… 지금(흐림) 다음. b 가 없으면 지금 값만
function K.stat(root, x: number, y: number, w: number, label: string, a: string, b: string?, small: boolean?)
	txt({ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w * 0.55, 26), Text = label, TextSize = if not small then 17 elseif (utf8.len(label) or 0) > 6 then 12 else 15, TextColor3 = C.DIM, TextTruncate = Enum.TextTruncate.AtEnd, Parent = root })
	txt({
		Position = UDim2.fromOffset(x + w * 0.35, y), Size = UDim2.fromOffset(w * 0.65, 26), TextSize = if small then 16 else 19, TextColor3 = IVORY, TextXAlignment = R, Parent = root,
		Text = if b then string.format('<font color="#76726B">%s</font>   %s', a, b) else a,
	})
end

-- 이름 ……… 값(실패·파괴 줄)
function K.line(root, x: number, y: number, w: number, label: string, value: string, col: Color3)
	txt({ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(120, 26), Text = label, TextSize = 17, TextColor3 = C.DIM, Parent = root })
	txt({ Position = UDim2.fromOffset(x + w - 240, y), Size = UDim2.fromOffset(240, 26), Text = value, TextSize = 17, TextColor3 = col, TextXAlignment = R, Parent = root })
end

-- 성공 ……… 큰 %
function K.rate(root, x: number, y: number, w: number, value: string)
	txt({ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(100, 54), Text = "성공", TextSize = 17, TextColor3 = C.DIM, Parent = root })
	txt({ Position = UDim2.fromOffset(x + w - 200, y), Size = UDim2.fromOffset(200, 54), Text = value, TextSize = 44, FontFace = UIKit.FontHeavy, TextColor3 = IVORY, TextXAlignment = R, Parent = root })
end

-- 도움 칸: 켜면 금테 + 효과, 아니면 흐린 그림 + 이름
function K.helps(root, x: number, y: number, w: number, slots: { any })
	local step, s = (w + 14) / 4, 60
	for i, h in slots do
		local cx = x + (i - 1) * step
		local f = new("Frame", {
			Position = UDim2.fromOffset(cx, y), Size = UDim2.fromOffset(s + 8, s + 8), BackgroundColor3 = C.GOLD, BackgroundTransparency = if h.on then 0.9 else 1, BorderSizePixel = 0, Parent = root,
		})
		new("UIStroke", { Color = if h.on then C.GOLD else C.BRACKET, Thickness = 1, Transparency = if h.on then 0.1 elseif h.usable and h.n > 0 then 0.5 else 0.75, Parent = f })
		new("ImageLabel", {
			Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(s, s), BackgroundTransparency = 1, Image = IconAssets.itemOf(h.id) or "",
			ImageTransparency = if h.on then 0 elseif h.usable and h.n > 0 then 0.3 else 0.72, ZIndex = 3, Parent = f,
		})
		txt({ Position = UDim2.fromOffset(s - 26, s - 14), Size = UDim2.fromOffset(30, 20), Text = tostring(h.n), TextSize = 15, TextColor3 = if h.on then IVORY else C.DIM, TextXAlignment = R, ZIndex = 5, Parent = f })
		txt({
			Position = UDim2.fromOffset(cx - 14, y + s + 12), Size = UDim2.fromOffset(s + 36, 22), Text = if h.on then h.eff else h.label, TextSize = if h.on then 15 else 13,
			TextColor3 = if h.on then C.GOLD elseif h.usable then C.DIM else DARK, TextXAlignment = MID, Parent = root,
		})
		if h.tap and h.usable then
			UIKit.hover(f, click(f, h.tap))
		end
	end
end

-- 재료 한 줄: 그림 · 이름 ……… 드는 양 / 가진 양. art = 그림 id 또는 function(자리)
function K.cost(root, x: number, y: number, w: number, art: any, label: string, cost: string, have: string, ok: boolean)
	if type(art) == "function" then
		art(root, 30, UDim2.fromOffset(x + 17, y + 17))
	else
		new("ImageLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1, Image = art or "", Parent = root })
	end
	txt({ Position = UDim2.fromOffset(x + 44, y), Size = UDim2.fromOffset(180, 34), Text = label, TextSize = 17, TextColor3 = C.DIM, TextTruncate = Enum.TextTruncate.AtEnd, Parent = root })
	txt({ Position = UDim2.fromOffset(x + w - 200, y), Size = UDim2.fromOffset(200, 34), Text = string.format('%s <font color="#76726B">/ %s</font>', cost, have), TextSize = 19, TextColor3 = if ok then IVORY else C.DIM, TextXAlignment = R, Parent = root })
end

function K.button(root, x: number, y: number, w: number, text: string, ok: boolean, tap: () -> (), tag: string?)
	local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 56), BackgroundColor3 = C.GOLD, BackgroundTransparency = if ok then 0.82 else 0.95, BorderSizePixel = 0, Parent = root })
	new("UIStroke", { Color = if ok then C.GOLD else C.BRACKET, Thickness = 1, Transparency = if ok then 0.25 else 0.6, Parent = f })
	txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = 22, TextColor3 = if ok then C.GOLD else GREY, TextXAlignment = MID, Parent = f })
	if ok then
		UIKit.hover(f, click(f, tap))
		if tag then
			TutorTag.set(f, tag)
		end
	end
end

---------------------------------------------------------------- 방 열고 닫기
-- o = { name, stage = function() → 무대, before = function() 가림막이 덮이는 동안, onClose = function(instant), closable = function(): boolean }
-- 반환 room: { win, stage, L, R, sheet(그리기 시작 → 왼쪽·오른쪽 바탕, 크기 W·H), away(), back(), show() } — 못 열면 nil. 닫기는 room.win.close()
function K.open(o: any): any?
	local pg = player.PlayerGui
	local curtainGui = new("ScreenGui", { Name = "ForgeCurtain", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 45, Parent = pg })
	local curtain = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = curtainGui })
	local function cover(on: boolean, t: number)
		TweenService:Create(curtain, TweenInfo.new(t, Enum.EasingStyle.Quad), { BackgroundTransparency = if on then 0 else 1 }):Play()
	end
	Window.closeCurrent()
	cover(true, 0.16)
	if o.before then
		o.before()
	end
	task.wait(0.34) -- 앞 창의 화각 트윈(UIZoom)이 끝난 뒤에 카메라를 넘겨받는다

	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		curtainGui:Destroy()
		return nil
	end
	local wasAnchored = root.Anchored
	root.Anchored = true -- 방에 있는 동안 몸은 제자리(걸어가 버리면 NPC 와 멀어짐)
	local chat = false
	pcall(function()
		chat = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Chat)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
	end)
	local room: any = { stage = o.stage() }
	room.win = Window.open({
		name = o.name, room = true, camera = ShoulderCamera,
		onClose = function(instant: boolean?)
			if not curtainGui.Parent then
				curtainGui.Parent = pg
			end
			curtain.BackgroundTransparency = 0 -- 카메라가 돌아가는 순간을 가림
			room.stage.close()
			if root.Parent then
				root.Anchored = wasAnchored
			end
			if chat then
				pcall(function()
					StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true)
				end)
			end
			o.onClose(instant)
			cover(false, 0.26)
			task.delay(0.3, function()
				curtainGui:Destroy()
			end)
		end,
	})
	local win = room.win
	local holdL = new("Frame", { Name = "Left", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = win.body })
	local holdR = new("Frame", { Name = "Right", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = win.body })
	room.L, room.R = holdL, holdR

	-- 지우고 새 바탕 두 장(닫기 단추 포함). 빠져 있던 판은 들어온다
	function room.sheet(): (any, any, number, number)
		local vs = workspace.CurrentCamera.ViewportSize
		local k = math.min(vs.Y / BASE_H, vs.X / MIN_W)
		local W, H = vs.X / k, vs.Y / k
		for _, h in { holdL, holdR } do
			h:ClearAllChildren()
		end
		local function canvas(hold, left: boolean)
			shade(hold, left, (if left then 620 else 680) * k)
			local r = new("Frame", { Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Parent = hold })
			new("UIScale", { Scale = k, Parent = r })
			return r
		end
		local left, right = canvas(holdL, true), canvas(holdR, false)
		-- 닫기(다른 창과 같은 모양)
		local b = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(W - 28, 34), Size = UDim2.fromOffset(96, 32), BackgroundColor3 = rgb(150, 26, 30), BorderSizePixel = 0, ZIndex = 2, Parent = right })
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 0.3), NumberSequenceKeypoint.new(1, 0) }), Parent = b })
		txt({ Size = UDim2.new(1, -12, 1, 0), Text = "닫기", TextSize = 19, TextXAlignment = R, ZIndex = 2, Parent = b })
		click(b, function()
			if o.closable() then
				win.close()
			end
		end)
		local inn = TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		for _, h in { holdL, holdR } do
			if h.Position ~= UDim2.new() then
				TweenService:Create(h, inn, { Position = UDim2.new() }):Play()
			end
		end
		return left, right, W, H
	end
	-- 판이 양옆으로 빠진다
	function room.away()
		local out = TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(holdL, out, { Position = UDim2.fromScale(-0.5, 0) }):Play()
		TweenService:Create(holdR, out, { Position = UDim2.fromScale(0.5, 0) }):Play()
	end
	-- 다 그린 뒤 가림막을 걷음
	function room.show()
		win.show()
		task.wait(0.3)
		cover(false, 0.3)
	end
	table.insert(win.conns, player.CharacterRemoving:Connect(function()
		win.close(true)
	end))
	return room
end

return K
