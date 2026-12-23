-- 출석판 시안(12-23) — 플레이 중 Client 에서 _G.AT("A"|"B"|"C"). 퀘스트 창 A1 과 같은 규칙(숫자 · 가는 선 · 받은 날은 회색 + 붉은 붓줄)
--   A 숫자 줄 + 오늘 선물 크게 · B 일곱 칸 띠(그림) · C 퀘스트 창 다섯째 탭
local P = game.Players.LocalPlayer
local S = game.ReplicatedStorage.Shared
local UIKit = require(S.UIKit)
local Icons = require(S.Config.IconAssets)
local Window = require(P.PlayerScripts.Client.Window)
local new, C = UIKit.new, UIKit.C
local L, R, M = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local rgb = Color3.fromRGB
local STRIKE = { "rbxassetid://126328581185967", "rbxassetid://70919011608387", "rbxassetid://136695468459865" }
local SLASH = "rbxassetid://137908115949264"
local IVORY, GREY, DARK, RED = rgb(238, 232, 220), rgb(118, 114, 107), rgb(92, 88, 82), rgb(172, 48, 40)
local TODAY = 3
local GIFTS = {
	{ "골드 13,000", "coin" }, { "8등급 마석 10개", "stone_8" }, { "영혼석 10개", "gem" }, { "하급 회복 물약 5개", "hp_potion" },
	{ "골드 25,000", "coin" }, { "영혼석 20개", "gem" }, { "강화 확률 상승권", "equip" },
}
local function txt(p)
	p.BackgroundTransparency = 1; p.FontFace = p.FontFace or UIKit.Font; p.TextColor3 = p.TextColor3 or C.TEXT; p.RichText = true
	p.TextXAlignment = p.TextXAlignment or L
	return UIKit.outline(new("TextLabel", p))
end
local function hair(parent, x, y, w, h, col, a, b, mid)
	local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = col, BorderSizePixel = 0, Parent = parent })
	local ks = { NumberSequenceKeypoint.new(0, a) }
	if mid then table.insert(ks, NumberSequenceKeypoint.new(mid[1], mid[2])) end
	table.insert(ks, NumberSequenceKeypoint.new(1, b))
	new("UIGradient", { Rotation = if h > w then 90 else 0, Transparency = NumberSequence.new(ks), Parent = f })
	return f
end
local function pic(parent, kind, cx, cy, s, dim)
	local x, y = cx - s / 2, cy - s / 2
	local i
	if kind == "coin" then i = UIKit.coin(parent, UDim2.fromOffset(x, y), s)
	elseif kind == "gem" then i = UIKit.gem(parent, UDim2.fromOffset(x, y), s)
	elseif kind == "equip" then i = UIKit.icon(parent, "equip", UDim2.fromOffset(x, y), s, C.GOLD)
	else i = new("ImageLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(s, s), BackgroundTransparency = 1, Image = Icons.itemOf(kind) or "", Parent = parent }) end
	if dim then
		for _, d in { i, table.unpack(i:GetDescendants()) } do
			if d:IsA("ImageLabel") then d.ImageTransparency = 0.72 elseif d:IsA("Frame") and d.BackgroundTransparency < 1 then d.BackgroundTransparency = 0.72 end
		end
	end
	return i
end
local function slash(parent, cx, cy, w, h)
	new("ImageLabel", { Position = UDim2.fromOffset(cx - w / 2, cy - h / 2), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Image = SLASH, ImageColor3 = RED, ImageTransparency = 0.05, ZIndex = 5, Parent = parent })
end
local function btn(parent, x, y, w, text)
	local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 36), BackgroundColor3 = C.GOLD, BackgroundTransparency = 0.82, BorderSizePixel = 0, Parent = parent })
	new("UIStroke", { Color = C.GOLD, Thickness = 1, Transparency = 0.25, Parent = f })
	txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = 16, TextColor3 = C.GOLD, TextXAlignment = M, Parent = f })
end
local function open(W, H, title)
	local win = Window.open({ name = "AttendMock", title = title, W = W, H = H })
	win.setSub("")
	win.panel.Texture.ImageTransparency = 0.95
	win.show()
	return win.body
end
local D = {}
D.A = function()
	local b = open(860, 400, "출석")
	local step = 700 / 6
	for i, g in GIFTS do
		local x, now, past = 62 + (i - 1) * step, i == TODAY, i < TODAY
		txt({ Position = UDim2.fromOffset(x - 50, if now then 0 else 8), Size = UDim2.fromOffset(100, if now then 60 else 52), Text = tostring(i), TextSize = if now then 52 else 24, FontFace = UIKit.FontHeavy, TextColor3 = if now then IVORY elseif past then GREY elseif i == 7 then C.GOLD else DARK, TextXAlignment = M, Parent = b })
		if past then slash(b, x + 1, 34, 66, 32) end
		pic(b, g[2], x, 102, if now then 40 else 30, past or not now and i ~= 7)
	end
	hair(b, 10, 70, 804, 1, C.BRACKET, 0.85, 0.9, { (52 + 2 * step) / 804, 0 })
	txt({ Position = UDim2.fromOffset(10, 150), Size = UDim2.fromOffset(300, 24), Text = "오늘 받을 것", TextSize = 15, TextColor3 = C.DIM, Parent = b })
	pic(b, "gem", 50, 226, 72)
	txt({ Position = UDim2.fromOffset(106, 186), Size = UDim2.fromOffset(330, 50), Text = "영혼석 10개", TextSize = 30, FontFace = UIKit.FontHeavy, TextColor3 = IVORY, Parent = b })
	txt({ Position = UDim2.fromOffset(106, 234), Size = UDim2.fromOffset(330, 26), Text = "내일은 하급 회복 물약 5개", TextSize = 15, TextColor3 = C.DIM, Parent = b })
	hair(b, 470, 150, 1, 160, C.BRACKET, 0.55, 1)
	txt({ Position = UDim2.fromOffset(496, 150), Size = UDim2.fromOffset(300, 24), Text = "이레째", TextSize = 15, TextColor3 = C.DIM, Parent = b })
	txt({ Position = UDim2.fromOffset(496, 176), Size = UDim2.fromOffset(320, 36), Text = "강화 확률 상승권", TextSize = 24, TextColor3 = C.GOLD, Parent = b })
	txt({ Position = UDim2.fromOffset(496, 212), Size = UDim2.fromOffset(320, 24), Text = "하루 빠져도 이어진다", TextSize = 14, TextColor3 = DARK, Parent = b })
	btn(b, 496, 270, 318, "받기")
end
D.B = function()
	local b = open(980, 400, "출석")
	local x = 0
	for i, g in GIFTS do
		local now, past = i == TODAY, i < TODAY
		local w = if now then 188 elseif i == 7 then 156 else 120
		if now then
			hair(b, x, 0, w, 318, C.GOLD, 0.86, 1)
			new("Frame", { Position = UDim2.fromOffset(x + 8, 0), Size = UDim2.fromOffset(w - 16, 2), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = b })
		end
		local cx = x + w / 2
		txt({ Position = UDim2.fromOffset(x, 14), Size = UDim2.fromOffset(w, 56), Text = tostring(i), TextSize = if now then 46 else 24, FontFace = UIKit.FontHeavy, TextColor3 = if now then IVORY elseif past then GREY elseif i == 7 then C.GOLD else DARK, TextXAlignment = M, Parent = b })
		pic(b, g[2], cx, 142, if now then 96 elseif i == 7 then 76 else 58, past)
		txt({ Position = UDim2.fromOffset(x + 4, 208), Size = UDim2.fromOffset(w - 8, 48), Text = g[1], TextSize = if now then 19 else 14, TextWrapped = true, TextColor3 = if now then IVORY elseif past then GREY elseif i == 7 then C.GOLD else C.DIM, TextXAlignment = M, Parent = b })
		if past then slash(b, cx, 142, 112, 54) end
		if now then btn(b, x + 24, 268, w - 48, "받기") elseif past then txt({ Position = UDim2.fromOffset(x, 268), Size = UDim2.fromOffset(w, 30), Text = "받음", TextSize = 13, TextColor3 = DARK, TextXAlignment = M, Parent = b }) end
		x += w
		if i < 7 then hair(b, x, 30, 1, 240, C.BRACKET, 0.7, 1) end
	end
end
D.C = function()
	local b = open(960, 520, "퀘스트")
	for i, t in { { "메인 퀘스트", "Lv 20 · 3 / 5" }, { "오늘의 목표", "1 / 3" }, { "출석", "오늘 받을 것이 있다" }, { "받은 의뢰", "2" }, { "업적", "11 / 29" } } do
		local y = (i - 1) * 62 + 4
		if i == 3 then hair(b, 0, y, 166, 54, C.GOLD, 0.88, 1); new("Frame", { Position = UDim2.fromOffset(0, y + 8), Size = UDim2.fromOffset(2, 38), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = b }) end
		txt({ Position = UDim2.fromOffset(16, y + 5), Size = UDim2.fromOffset(146, 26), Text = t[1], TextSize = 18, TextColor3 = if i == 3 then IVORY else C.DIM, Parent = b })
		txt({ Position = UDim2.fromOffset(16, y + 29), Size = UDim2.fromOffset(150, 18), Text = t[2], TextSize = 13, TextColor3 = if i == 3 then C.GOLD else DARK, Parent = b })
	end
	hair(b, 172, 0, 1, 440, C.BRACKET, 0.55, 1)
	local m = new("Frame", { Position = UDim2.fromOffset(190, 0), Size = UDim2.fromOffset(734, 440), BackgroundTransparency = 1, Parent = b })
	local step = (734 - 138) / 6
	for i in GIFTS do
		local x, now, past = 68 + (i - 1) * step, i == TODAY, i < TODAY
		txt({ Position = UDim2.fromOffset(x - 50, if now then 0 else 8), Size = UDim2.fromOffset(100, if now then 60 else 52), Text = tostring(i), TextSize = if now then 52 else 24, FontFace = UIKit.FontHeavy, TextColor3 = if now then IVORY elseif past then GREY else DARK, TextXAlignment = M, Parent = m })
		if past then slash(m, x + 1, 34, 66, 32) end
	end
	hair(m, 10, 70, 724, 1, C.BRACKET, 0.85, 0.9, { (58 + 2 * step) / 724, 0 })
	local y = 88
	for i, g in GIFTS do
		local now, past = i == TODAY, i < TODAY
		local h = if now then 60 else 44
		if now then hair(m, 10, y, 462, h, C.GOLD, 0.9, 1); new("Frame", { Position = UDim2.fromOffset(10, y + 9), Size = UDim2.fromOffset(2, h - 18), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = m }) end
		pic(m, g[2], 44, y + h / 2, if now then 36 else 26, past)
		local t = txt({ Position = UDim2.fromOffset(74, y), Size = UDim2.fromOffset(330, h), Text = g[1], TextSize = if now then 22 else 17, TextColor3 = if past then GREY elseif now then IVORY elseif i == 7 then C.GOLD else C.DIM, Parent = m })
		if past then new("ImageLabel", { Position = UDim2.new(0, -7, 0.5, -8), Size = UDim2.fromOffset(if i == 1 then 140 else 180, 17), BackgroundTransparency = 1, Image = STRIKE[i], ImageColor3 = RED, ImageTransparency = 0.06, ZIndex = 4, Parent = t }) end
		y += h
	end
	hair(m, 494, 96, 1, 330, C.BRACKET, 0.55, 1)
	txt({ Position = UDim2.fromOffset(516, 94), Size = UDim2.fromOffset(214, 24), Text = "오늘 받을 것", TextSize = 15, TextColor3 = C.DIM, Parent = m })
	pic(m, "gem", 623, 190, 110)
	txt({ Position = UDim2.fromOffset(516, 256), Size = UDim2.fromOffset(214, 40), Text = "영혼석 10개", TextSize = 24, TextColor3 = IVORY, TextXAlignment = M, Parent = m })
	txt({ Position = UDim2.fromOffset(516, 300), Size = UDim2.fromOffset(214, 24), Text = "하루 빠져도 이어진다", TextSize = 14, TextColor3 = DARK, TextXAlignment = M, Parent = m })
	btn(m, 516, 390, 214, "받기")
end
_G.AT = function(k) D[k]() task.wait(1.2) return k end
return "ready"
