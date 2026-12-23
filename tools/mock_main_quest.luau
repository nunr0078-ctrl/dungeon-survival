-- 메인 퀘스트 탭 시안 2차(12-23 「A 가 좋은데 촌스럽다」) — 플레이 중 Client 에서 _G.MQ("A1"|"A2"|"A3", 회색만?)
--   걷어낸 것: 칸 안의 칸 · 마름모 길 · 노란 막대 · 초록/보라 칠 · 금 그라데이션 단추
--   남긴 것: 글자 크기와 가는 선. 끝낸 일 = 회색 + 붉은 붓줄(그림, tools/ui/quest_ink.py)
local P = game.Players.LocalPlayer
local S = game.ReplicatedStorage.Shared
local UIKit = require(S.UIKit)
local Window = require(P.PlayerScripts.Client.Window)
local new, C = UIKit.new, UIKit.C
local L, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local rgb = Color3.fromRGB
local STRIKE = { "rbxassetid://126328581185967", "rbxassetid://70919011608387", "rbxassetid://136695468459865" }
local SLASH, PAPER = "rbxassetid://137908115949264", "rbxassetid://97243078582750"
local IVORY, GREY, DARK, RED = rgb(238, 232, 220), rgb(118, 114, 107), rgb(92, 88, 82), rgb(172, 48, 40)
local INK, INKDIM, INKDONE, INKRED = rgb(46, 34, 26), rgb(98, 80, 62), rgb(114, 96, 78), rgb(150, 28, 22)
local scale, ink = 1, false

local function txt(p, plain)
	p.BackgroundTransparency = 1; p.FontFace = p.FontFace or UIKit.Font; p.TextColor3 = p.TextColor3 or C.TEXT; p.TextSize = p.TextSize or 16; p.RichText = true
	p.TextXAlignment = p.TextXAlignment or L
	local t = new("TextLabel", p)
	return if ink or plain then t else UIKit.outline(t)
end
local function hair(parent, x, y, w, h, col, a, b, mid)
	local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = col or C.BRACKET, BorderSizePixel = 0, Parent = parent })
	local ks = { NumberSequenceKeypoint.new(0, a or 0.4) }
	if mid then table.insert(ks, NumberSequenceKeypoint.new(mid[1], mid[2])) end
	table.insert(ks, NumberSequenceKeypoint.new(1, b or 1))
	new("UIGradient", { Rotation = if h > w then 90 else 0, Transparency = NumberSequence.new(ks), Parent = f })
	return f
end
local pending = {}
local function strike(label, i, col, thick)
	table.insert(pending, function()
		local b = label.TextBounds / scale
		local x0 = if label.TextXAlignment == L then 0 elseif label.TextXAlignment == R then label.Size.X.Offset - b.X else (label.Size.X.Offset - b.X) / 2
		local w = b.X + 30; local h = math.clamp(w * 0.1, 15, 24)
		new("ImageLabel", { Position = UDim2.new(0, x0 - 7, 0.5, -h / 2 + 1), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Image = STRIKE[(i - 1) % 3 + 1], ImageColor3 = col, ImageTransparency = 0.08, ZIndex = label.ZIndex + 1, Parent = label })
	end)
end
local STEPS = {
	{ "정수 두 칸 채우기", "", 1 }, { "볼그림에게 무기 +5", "", 1 }, { "4층 천공의 탑 오르기", "", 1 },
	{ "5층 이프리트 쓰러뜨리기", "0 / 1", 0 }, { "교관에게 보고", "", -1 },
}
local function steps(parent, x, y, w, rowH, gray, o)
	o = o or {}
	for i, s in STEPS do
		local st = s[3]
		local big = st == 0
		local h = if big then rowH + 14 else rowH
		if big then
			if not ink then
				hair(parent, x, y, w, h, C.GOLD, 0.90, 1)
				new("Frame", { Position = UDim2.fromOffset(x, y + 9), Size = UDim2.fromOffset(2, h - 18), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = parent })
			end
		end
		local col = if ink then (if st == 1 then INKDONE elseif big then INK else INKDIM) else (if st == 1 then GREY elseif big then IVORY else C.DIM)
		local t = txt({ Position = UDim2.fromOffset(x + 16, y), Size = UDim2.fromOffset(w - 110, h), Text = s[1], TextSize = if big then 22 else 17, TextColor3 = col, Parent = parent })
		if st == 1 and not gray then strike(t, i, if ink then INKRED else RED, 40) end
		if big then
			txt({ Position = UDim2.fromOffset(x + w - 90, y), Size = UDim2.fromOffset(78, h), Text = s[2], TextSize = 18, TextXAlignment = R, TextColor3 = if ink then INK else C.GOLD, Parent = parent })
			if ink then new("ImageLabel", { Position = UDim2.fromOffset(x + 6, y + h - 22), Size = UDim2.fromOffset(300, 26), BackgroundTransparency = 1, Image = STRIKE[2], ImageColor3 = INK, ImageTransparency = 0.25, Parent = parent }) end
		end
		y += h
	end
	return y
end
local function guide(parent, x, y, w) -- 글자 단추: 가는 테두리 하나
	local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 36), BackgroundColor3 = if ink then INK else C.GOLD, BackgroundTransparency = if ink then 0.92 else 0.93, BorderSizePixel = 0, Parent = parent })
	new("UIStroke", { Color = if ink then INKDIM else C.BRACKET, Thickness = 1, Transparency = 0.25, Parent = f })
	txt({ Size = UDim2.fromScale(1, 1), Text = "길 안내", TextSize = 16, TextColor3 = if ink then INK else IVORY, TextXAlignment = Enum.TextXAlignment.Center, Parent = f })
end
local function money(parent, x, y, gap)
	local a, b = if ink then INK else IVORY, if ink then INK else IVORY
	UIKit.coin(parent, UDim2.fromOffset(x, y + 2), 24); txt({ Position = UDim2.fromOffset(x + 32, y), Size = UDim2.fromOffset(110, 28), Text = "150,000", TextColor3 = a, TextSize = 17, Parent = parent })
	UIKit.gem(parent, UDim2.fromOffset(x + gap[1], y + gap[2] + 2), 24); txt({ Position = UDim2.fromOffset(x + gap[1] + 32, y + gap[2]), Size = UDim2.fromOffset(110, 28), Text = "영혼석 3", TextColor3 = b, TextSize = 17, Parent = parent })
end
local function tabs(body)
	for i, t in { { "메인 퀘스트", "Lv 20 · 3 / 5" }, { "오늘의 목표", "1 / 3" }, { "받은 의뢰", "2" }, { "업적", "11 / 31" } } do
		local y = (i - 1) * 62 + 4
		if i == 1 then
			hair(body, 0, y, 166, 54, C.GOLD, 0.88, 1)
			new("Frame", { Position = UDim2.fromOffset(0, y + 8), Size = UDim2.fromOffset(2, 38), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = body })
		end
		txt({ Position = UDim2.fromOffset(16, y + 5), Size = UDim2.fromOffset(146, 26), Text = t[1], TextSize = 18, TextColor3 = if i == 1 then IVORY else C.DIM, Parent = body })
		txt({ Position = UDim2.fromOffset(16, y + 29), Size = UDim2.fromOffset(146, 18), Text = t[2], TextSize = 13, TextColor3 = if i == 1 then C.GOLD else DARK, Parent = body })
	end
	hair(body, 172, 0, 1, 440, C.BRACKET, 0.55, 1)
end

local D = {}
-- A1: 위에 숫자만 — 지나온 레벨은 회색에 붉은 사선, 지금 레벨만 크게
D.A1 = function(main, W, H, gray)
	local x0 = 10
	local cols, step = { 10, 20, 30, 40, 50 }, (W - 120) / 4
	for i, lv in cols do
		local x = x0 + 40 + (i - 1) * step
		local now = lv == 20
		local t = txt({ Position = UDim2.fromOffset(x - 50, if now then 0 else 8), Size = UDim2.fromOffset(100, if now then 60 else 52), Text = tostring(lv), TextSize = if now then 52 else 24, FontFace = UIKit.FontHeavy,
			TextColor3 = if now then IVORY elseif lv < 20 then GREY else DARK, TextXAlignment = Enum.TextXAlignment.Center, Parent = main })
		if now then txt({ Position = UDim2.fromOffset(x - 68, 31), Size = UDim2.fromOffset(26, 20), Text = "Lv", TextSize = 14, TextColor3 = C.GOLD, TextXAlignment = R, Parent = main }) end
		if lv < 20 and not gray then new("ImageLabel", { Position = UDim2.fromOffset(x - 32, 18), Size = UDim2.fromOffset(66, 32), BackgroundTransparency = 1, Image = SLASH, ImageColor3 = RED, ImageTransparency = 0.05, ZIndex = 3, Parent = main }) end
		if i < 5 then new("Frame", { Position = UDim2.fromOffset(x + step / 2, 60), Size = UDim2.fromOffset(1, 8), BackgroundColor3 = if lv < 20 then GREY else DARK, BorderSizePixel = 0, Parent = main }) end
	end
	hair(main, x0, 70, W - 10, 1, C.BRACKET, 0.85, 0.9, { (40 + step) / (W - 10), 0 })
	txt({ Position = UDim2.fromOffset(x0, 88), Size = UDim2.fromOffset(300, 38), Text = "정수의 힘", TextSize = 28, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, Parent = main })
	txt({ Position = UDim2.fromOffset(x0 + 372, 92), Size = UDim2.fromOffset(78, 32), Text = "3 / 5", TextSize = 18, TextColor3 = C.DIM, TextXAlignment = R, Parent = main })
	txt({ Position = UDim2.fromOffset(x0, 126), Size = UDim2.fromOffset(470, 24), Text = "브론 하겐   “불을 두려워하는 놈은 아직 새내기다.”", TextSize = 15, TextColor3 = C.DIM, Parent = main })
	steps(main, x0, 166, 462, 44, gray)
	local rx = 516
	hair(main, rx - 22, 96, 1, 330, C.BRACKET, 0.55, 1)
	txt({ Position = UDim2.fromOffset(rx, 94), Size = UDim2.fromOffset(200, 24), Text = "보상", TextSize = 15, TextColor3 = C.DIM, Parent = main })
	txt({ Position = UDim2.fromOffset(rx, 120), Size = UDim2.fromOffset(220, 36), Text = '35,000 <font size="15" color="#A09A8E">경험치</font>', TextSize = 26, TextColor3 = IVORY, Parent = main })
	money(main, rx, 164, { 0, 34 })
	txt({ Position = UDim2.fromOffset(rx, 236), Size = UDim2.fromOffset(220, 26), Text = "칭호 「정식 탐험가」", TextSize = 17, TextColor3 = IVORY, Parent = main })
	hair(main, rx, 284, 214, 1, C.BRACKET, 0.6, 1)
	txt({ Position = UDim2.fromOffset(rx, 296), Size = UDim2.fromOffset(200, 22), Text = "Lv 30 에 열림", TextSize = 15, TextColor3 = C.DIM, Parent = main })
	txt({ Position = UDim2.fromOffset(rx, 320), Size = UDim2.fromOffset(220, 26), Text = "종족 강화 · 균열", TextSize = 17, TextColor3 = C.TEXT, Parent = main })
	guide(main, rx, 390, 214)
end
-- A2: 책 목차 — 왼쪽에 장 이름이 세로로, 지금 장만 크게. 위쪽 막대가 아예 없음
D.A2 = function(main, W, H, gray)
	local y = 4
	for i, t in { { "10", "첫 장비", 1 }, { "20", "정수의 힘", 0 }, { "30", "피의 힘", -1 }, { "40", "깊은 곳", -1 }, { "50", "심연", -1 } } do
		local now = t[3] == 0
		local h = if now then 92 else 58
		local col = if now then IVORY elseif t[3] == 1 then GREY else DARK
		txt({ Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(if now then 56 else 46, h), Text = t[1], TextSize = if now then 44 else 20, FontFace = UIKit.FontHeavy, TextColor3 = if now then C.GOLD else col, TextXAlignment = R, Parent = main })
		local n = txt({ Position = UDim2.fromOffset(if now then 72 else 64, y), Size = UDim2.fromOffset(140, h), Text = t[2], TextSize = if now then 22 else 17, TextColor3 = col, Parent = main })
		if t[3] == 1 and not gray then strike(n, 2, RED, 40) end
		y += h
		if i < 5 then hair(main, 20, y, 180, 1, C.BRACKET, 0.8, 1) end
	end
	hair(main, 226, 0, 1, 430, C.BRACKET, 0.55, 1)
	local x = 250
	txt({ Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(300, 40), Text = "정수의 힘", TextSize = 30, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, Parent = main })
	txt({ Position = UDim2.fromOffset(W - 90, 4), Size = UDim2.fromOffset(84, 34), Text = "3 / 5", TextSize = 18, TextColor3 = C.DIM, TextXAlignment = R, Parent = main })
	txt({ Position = UDim2.fromOffset(x, 40), Size = UDim2.fromOffset(470, 24), Text = "브론 하겐   “불을 두려워하는 놈은 아직 새내기다.”", TextSize = 15, TextColor3 = C.DIM, Parent = main })
	local y2 = steps(main, x, 82, W - x - 6, 46, gray)
	hair(main, x, 346, W - x - 6, 1, C.BRACKET, 0.5, 1)
	txt({ Position = UDim2.fromOffset(x, 356), Size = UDim2.fromOffset(140, 30), Text = '35,000 <font size="14" color="#A09A8E">경험치</font>', TextSize = 19, TextColor3 = IVORY, Parent = main })
	money(main, x + 146, 357, { 122, 0 })
	txt({ Position = UDim2.fromOffset(x, 396), Size = UDim2.fromOffset(240, 28), Text = "칭호 「정식 탐험가」", TextSize = 16, TextColor3 = C.TEXT, Parent = main })
	guide(main, W - 146, 394, 140)
end
-- A3: 교관이 준 낡은 종이 — 먹 글씨, 끝낸 일은 붉은 먹으로 죽
D.A3 = function(main, W, H, gray)
	new("ImageLabel", { Position = UDim2.fromOffset(-2, -10), Size = UDim2.fromOffset(W + 10, H + 18), BackgroundTransparency = 1, Image = PAPER, ZIndex = 0, Parent = main })
	ink = true
	local x = 48
	txt({ Position = UDim2.fromOffset(x, 24), Size = UDim2.fromOffset(300, 22), Text = "전사 교관 브론 하겐", TextSize = 14, TextColor3 = INKDIM, Parent = main })
	txt({ Position = UDim2.fromOffset(x, 44), Size = UDim2.fromOffset(320, 44), Text = "정수의 힘", TextSize = 32, FontFace = UIKit.FontHeavy, TextColor3 = INK, Parent = main })
	for i, lv in { 10, 20, 30, 40, 50 } do
		local now, px = lv == 20, W - 292 + (i - 1) * 54
		txt({ Position = UDim2.fromOffset(px - 30, 34), Size = UDim2.fromOffset(60, 48), Text = tostring(lv), TextSize = if now then 34 else 19, FontFace = UIKit.FontHeavy, TextColor3 = if now then INK elseif lv < 20 then INKDONE else rgb(140, 122, 100), TextXAlignment = Enum.TextXAlignment.Center, Parent = main })
		if lv < 20 and not gray then new("ImageLabel", { Position = UDim2.fromOffset(px - 27, 43), Size = UDim2.fromOffset(56, 30), BackgroundTransparency = 1, Image = SLASH, ImageColor3 = INKRED, ZIndex = 3, Parent = main }) end
	end
	hair(main, x, 98, W - 2 * x, 1, INKDIM, 0.3, 0.6)
	steps(main, x - 12, 108, W - 2 * x + 14, 42, gray)
	hair(main, x, 340, W - 2 * x, 1, INKDIM, 0.3, 0.6)
	txt({ Position = UDim2.fromOffset(x, 352), Size = UDim2.fromOffset(150, 28), Text = "경험치 35,000", TextSize = 17, TextColor3 = INK, Parent = main })
	money(main, x + 146, 352, { 124, 0 })
	txt({ Position = UDim2.fromOffset(x, 380), Size = UDim2.fromOffset(240, 26), Text = "칭호 「정식 탐험가」", TextSize = 16, TextColor3 = INK, Parent = main })
	guide(main, W - x - 130, 362, 130)
	ink = false
end
_G.MQ = function(k, gray)
	pending = {}; ink = false
	local win = Window.open({ name = "QuestMock", title = "퀘스트", W = 960, H = 520 })
	tabs(win.body); win.setSub("")
	win.panel.Texture.ImageTransparency = 0.95 -- 상자가 없으니 바탕 무늬는 더 옅게
	win.show(); task.wait(0.4)
	scale = win.panel.AbsoluteSize.X / 960
	local s = win.body.AbsoluteSize / scale
	local W, H = math.floor(s.X - 190), math.floor(s.Y)
	D[k](new("Frame", { Position = UDim2.fromOffset(190, 0), Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Parent = win.body }), W, H, gray)
	task.wait(0.2)
	for _, f in pending do f() end
	return W .. "x" .. H .. " scale " .. scale
end
return "ready"
