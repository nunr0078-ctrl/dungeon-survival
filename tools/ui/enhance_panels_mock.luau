-- 시안 전용(스튜디오에만): 강화 방 양쪽 판 세 가지
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UIKit = require(RS.Shared.UIKit)
local Equipment = require(RS.Shared.Config.Equipment)
local IconAssets = require(RS.Shared.Config.IconAssets)
local GearUI = require(script.Parent.GearUI)
local new, C = UIKit.new, UIKit.C
local L, R, MID = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local rgb = Color3.fromRGB
local IVORY, GREY, DARK = rgb(238, 232, 220), rgb(118, 114, 107), rgb(92, 88, 82)
local M = {}
local gui
local LIST = {
	{ slot = "weapon", kind = "sword", tier = 4, level = 11 }, { slot = "shield", tier = 3, level = 8 }, { slot = "helm", heavy = true, tier = 4, level = 10 }, { slot = "armor", heavy = true, tier = 4, level = 9 },
	{ slot = "gloves", heavy = true, tier = 3, level = 7 }, { slot = "legs", heavy = true, tier = 3, level = 7 }, { slot = "boots", heavy = true, tier = 3, level = 6 }, { slot = "ring", tier = 4, level = 5 },
}
M.ITEM = LIST[1]
local HELP = { { "enhance_up_ticket", "+10%", 3, true, "확률 상승권" }, { "enhance_guard_ticket", "파괴 막음", 1, true, "보호권" }, { "GobQuartz", "+5%", 2, false, "고블 쿼츠" }, { "Mercurial", "하락 막음", 0, false, "머큐리얼 리퀴드" } }
local function txt(p)
	p.BackgroundTransparency = 1
	p.FontFace = p.FontFace or UIKit.Font
	p.TextColor3 = p.TextColor3 or C.TEXT
	p.TextSize = p.TextSize or 16
	p.RichText = true
	p.TextXAlignment = p.TextXAlignment or L
	return UIKit.outline(new("TextLabel", p))
end
local function hair(parent, x, y, w, h, col, a, b, mid)
	local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = col or C.BRACKET, BorderSizePixel = 0, Parent = parent })
	local ks = { NumberSequenceKeypoint.new(0, a or 0.4) }
	if mid then table.insert(ks, NumberSequenceKeypoint.new(mid, 0)) end
	table.insert(ks, NumberSequenceKeypoint.new(1, b or 1))
	new("UIGradient", { Rotation = if h > w then 90 else 0, Transparency = NumberSequence.new(ks), Parent = f })
	return f
end
local function button(parent, x, y, w, h, text, size)
	local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = C.GOLD, BackgroundTransparency = 0.82, BorderSizePixel = 0, Parent = parent })
	new("UIStroke", { Color = C.GOLD, Thickness = 1, Transparency = 0.25, Parent = f })
	txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = size or 20, TextColor3 = C.GOLD, TextXAlignment = MID, Parent = f })
	return f
end
local function shade(parent, left, w)
	local f = new("Frame", { AnchorPoint = Vector2.new(if left then 0 else 1, 0), Position = UDim2.fromScale(if left then 0 else 1, 0), Size = UDim2.new(0, w, 1, 0), BackgroundColor3 = rgb(8, 6, 5), BorderSizePixel = 0, Parent = parent })
	new("UIGradient", { Rotation = if left then 0 else 180, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.08), NumberSequenceKeypoint.new(0.55, 0.32), NumberSequenceKeypoint.new(1, 1) }), Parent = f })
end
local function art(parent, it, x, y, s)
	GearUI.itemArt(parent, it, it.slot, GearUI.color(it), s, UDim2.fromOffset(x + s / 2, y + s / 2), 3, UDim2.fromOffset(s, s))
end
local function pic(parent, id, x, y, s, tr)
	return new("ImageLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(s, s), BackgroundTransparency = 1, Image = IconAssets.itemOf(id) or "", ImageTransparency = tr or 0, ZIndex = 3, Parent = parent })
end
local function stats(lv)
	local it = table.clone(M.ITEM) it.level = lv
	return math.floor(Equipment.statsOf(it).atk + 0.5)
end
local function rows(parent, x, y, w, h)
	for i, it in LIST do
		local now = i == 1
		local hh = if now then h + 18 else h
		local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, hh), BackgroundTransparency = 1, Parent = parent })
		if now then
			hair(f, 0, 0, w, hh, C.GOLD, 0.88, 1)
			new("Frame", { Position = UDim2.fromOffset(0, 10), Size = UDim2.fromOffset(2, hh - 20), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = f })
		end
		local s = if now then 52 else 38
		art(f, it, 14 + (52 - s) / 2, (hh - s) / 2, s)
		txt({ Position = UDim2.fromOffset(80, 0), Size = UDim2.new(1, -150, 1, 0), Text = Equipment.displayName(it), TextSize = if now then 22 else 17, TextColor3 = if now then IVORY else C.DIM, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
		txt({ Position = UDim2.new(1, -76, 0, 0), Size = UDim2.new(0, 64, 1, 0), Text = tostring(it.level), TextSize = if now then 34 else 20, FontFace = UIKit.FontHeavy, TextColor3 = if now then IVORY else GREY, TextXAlignment = R, Parent = f })
		y += hh
	end
	return y
end
local function helps(parent, x, y, w, vertical)
	for i, h in HELP do
		local id, eff, n, on, name = h[1], h[2], h[3], h[4], h[5]
		if vertical then
			local f = new("Frame", { Position = UDim2.fromOffset(x, y + (i - 1) * 62), Size = UDim2.fromOffset(w, 58), BackgroundTransparency = 1, Parent = parent })
			if on then
				hair(f, 0, 0, w, 58, C.GOLD, 0.9, 1)
				new("Frame", { Position = UDim2.fromOffset(0, 9), Size = UDim2.fromOffset(2, 40), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = f })
			end
			pic(f, id, 12, 5, 48, if on then 0 elseif n == 0 then 0.65 else 0.3)
			txt({ Position = UDim2.fromOffset(72, 0), Size = UDim2.new(1, -140, 1, 0), Text = name, TextSize = if on then 19 else 17, TextColor3 = if on then IVORY else if n == 0 then DARK else C.DIM, Parent = f })
			txt({ Position = UDim2.new(1, -130, 0, 0), Size = UDim2.new(0, 120, 1, 0), Text = if on then eff else (if n == 0 then "없음" else tostring(n)), TextSize = if on then 17 else 16, TextColor3 = if on then C.GOLD else if n == 0 then DARK else C.DIM, TextXAlignment = R, Parent = f })
		else
			local step = w / 4
			local cx = x + (i - 1) * step
			local s = 60
			local f = new("Frame", { Position = UDim2.fromOffset(cx, y), Size = UDim2.fromOffset(s + 8, s + 8), BackgroundColor3 = C.GOLD, BackgroundTransparency = if on then 0.9 else 1, BorderSizePixel = 0, Parent = parent })
			new("UIStroke", { Color = if on then C.GOLD else C.BRACKET, Thickness = 1, Transparency = if on then 0.1 else 0.6, Parent = f })
			pic(f, id, 4, 4, s, if on then 0 elseif n == 0 then 0.72 else 0.35)
			txt({ Position = UDim2.fromOffset(s - 26, s - 14), Size = UDim2.fromOffset(30, 20), Text = tostring(n), TextSize = 15, TextColor3 = if on then IVORY else C.DIM, TextXAlignment = R, ZIndex = 5, Parent = f })
			txt({ Position = UDim2.fromOffset(cx - 14, y + s + 12), Size = UDim2.fromOffset(s + 36, 22), Text = if on then eff else "", TextSize = 15, TextColor3 = C.GOLD, TextXAlignment = MID, Parent = parent })
		end
	end
end
local function cost(parent, x, y, w)
	pic(parent, "stone_6", x, y, 34)
	txt({ Position = UDim2.fromOffset(x + 44, y), Size = UDim2.fromOffset(200, 34), Text = "6등급 마석", TextSize = 17, TextColor3 = C.DIM, Parent = parent })
	txt({ Position = UDim2.fromOffset(x + w - 160, y), Size = UDim2.fromOffset(160, 34), Text = '7 <font color="#76726B">/ 132</font>', TextSize = 19, TextColor3 = IVORY, TextXAlignment = R, Parent = parent })
end
-- 오른쪽 내용(1·2 공용)
local function detail(p, x, y, w)
	txt({ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 38), Text = Equipment.displayName(M.ITEM), TextSize = 28, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, Parent = p })
	y += 46
	txt({ Position = UDim2.fromOffset(x, y + 34), Size = UDim2.fromOffset(90, 44), Text = "11", TextSize = 38, FontFace = UIKit.FontHeavy, TextColor3 = GREY, Parent = p })
	hair(p, x + 62, y + 58, 86, 1, C.BRACKET, 0.9, 0.2)
	txt({ Position = UDim2.fromOffset(x + 158, y - 6), Size = UDim2.fromOffset(160, 100), Text = "12", TextSize = 88, FontFace = UIKit.FontHeavy, TextColor3 = IVORY, Parent = p })
	y += 104
	txt({ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(120, 26), Text = "공격력", TextSize = 17, TextColor3 = C.DIM, Parent = p })
	txt({ Position = UDim2.fromOffset(x + w - 200, y), Size = UDim2.fromOffset(200, 26), Text = string.format('<font color="#76726B">%d</font>   %d', stats(11), stats(12)), TextSize = 19, TextColor3 = IVORY, TextXAlignment = R, Parent = p })
	y += 40
	hair(p, x, y, w, 1, C.BRACKET, 0.35, 1)
	y += 14
	txt({ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(100, 54), Text = "성공", TextSize = 17, TextColor3 = C.DIM, Parent = p })
	txt({ Position = UDim2.fromOffset(x + w - 200, y), Size = UDim2.fromOffset(200, 54), Text = "40%", TextSize = 44, FontFace = UIKit.FontHeavy, TextColor3 = IVORY, TextXAlignment = R, Parent = p })
	y += 54
	txt({ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(200, 26), Text = "실패", TextSize = 17, TextColor3 = C.DIM, Parent = p })
	txt({ Position = UDim2.fromOffset(x + w - 260, y), Size = UDim2.fromOffset(260, 26), Text = '한 단계 떨어짐', TextSize = 17, TextColor3 = C.TEXT, TextXAlignment = R, Parent = p })
	y += 44
	return y
end
function M.show(n)
	if gui then gui:Destroy() end
	local vs = workspace.CurrentCamera.ViewportSize
	gui = new("ScreenGui", { Name = "EnhMock", IgnoreGuiInset = true, DisplayOrder = 60, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = Players.LocalPlayer.PlayerGui })
	local k = vs.Y / 900
	local W, H = vs.X / k, 900
	local root = new("Frame", { Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Parent = gui })
	new("UIScale", { Scale = k, Parent = root })
	if n == 1 then
		shade(root, true, 620) shade(root, false, 680)
		txt({ Position = UDim2.fromOffset(56, 92), Size = UDim2.fromOffset(300, 44), Text = "강화", TextSize = 34, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, Parent = root })
		hair(root, 56, 146, 360, 1, C.BRACKET, 0.3, 1)
		rows(root, 56, 160, 360, 60)
		local x, w = W - 56 - 372, 372
		local y = detail(root, x, 116, w)
		helps(root, x, y + 6, w + 14)
		y += 116
		hair(root, x, y, w, 1, C.BRACKET, 0.35, 1)
		cost(root, x, y + 14, w)
		button(root, x, y + 66, w, 56, "강화하기", 22)
	elseif n == 2 then
		local function panel(x, w, title, h)
			local p = UIKit.panel({ Position = UDim2.fromOffset(x, (H - h) / 2 + 10), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 0.06, noFx = true, Parent = root })
			UIKit.texture(p, 0.95)
			UIKit.header(p, title, 46, 25)
			return p
		end
		local a = panel(48, 380, "장비", 640)
		rows(a, 12, 64, 356, 60)
		local b = panel(W - 48 - 420, 420, "강화", 690)
		local x, w = 28, 364
		local y = detail(b, x, 62, w)
		helps(b, x, y + 4, w + 14)
		y += 112
		hair(b, x, y, w, 1, C.BRACKET, 0.35, 1)
		cost(b, x, y + 12, w)
		button(b, x, y + 60, w, 54, "강화하기", 22)
	else
		shade(root, true, 420) shade(root, false, 620)
		local y = 120
		for i, it in LIST do
			local now = i == 1
			local s = if now then 88 else 66
			local f = new("Frame", { Position = UDim2.fromOffset(56 + (88 - s) / 2, y), Size = UDim2.fromOffset(s, s), BackgroundColor3 = if now then C.GOLD else rgb(16, 14, 12), BackgroundTransparency = if now then 0.88 else 0.45, BorderSizePixel = 0, Parent = root })
			new("UIStroke", { Color = if now then C.GOLD else C.BRACKET, Thickness = 1, Transparency = if now then 0 else 0.55, Parent = f })
			art(f, it, 5, 5, s - 10)
			txt({ Position = UDim2.fromOffset(s - 40, s - 24), Size = UDim2.fromOffset(36, 22), Text = tostring(it.level), TextSize = if now then 22 else 17, FontFace = UIKit.FontHeavy, TextColor3 = if now then IVORY else C.DIM, TextXAlignment = R, ZIndex = 6, Parent = f })
			if now then
				txt({ Position = UDim2.fromOffset(166, y), Size = UDim2.fromOffset(240, s), Text = Equipment.displayName(it), TextSize = 26, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, Parent = root })
			end
			y += s + 11
		end
		-- 가운데 아래: 큰 숫자 한 줄
		local cx = W / 2
		txt({ Position = UDim2.fromOffset(cx - 250, 716), Size = UDim2.fromOffset(110, 80), Text = "11", TextSize = 44, FontFace = UIKit.FontHeavy, TextColor3 = GREY, TextXAlignment = R, Parent = root })
		hair(root, cx - 124, 757, 248, 1, C.BRACKET, 0.85, 0.15)
		txt({ Position = UDim2.fromOffset(cx - 100, 720), Size = UDim2.fromOffset(200, 32), Text = "성공 40%", TextSize = 24, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, TextXAlignment = MID, Parent = root })
		txt({ Position = UDim2.fromOffset(cx - 120, 762), Size = UDim2.fromOffset(240, 26), Text = "실패하면 한 단계 떨어짐", TextSize = 16, TextColor3 = C.DIM, TextXAlignment = MID, Parent = root })
		txt({ Position = UDim2.fromOffset(cx + 142, 690), Size = UDim2.fromOffset(180, 110), Text = "12", TextSize = 96, FontFace = UIKit.FontHeavy, TextColor3 = IVORY, Parent = root })
		local x, w = W - 56 - 350, 350
		txt({ Position = UDim2.fromOffset(x, 230), Size = UDim2.fromOffset(120, 26), Text = "공격력", TextSize = 17, TextColor3 = C.DIM, Parent = root })
		txt({ Position = UDim2.fromOffset(x + w - 200, 230), Size = UDim2.fromOffset(200, 26), Text = string.format('<font color="#76726B">%d</font>   %d', stats(11), stats(12)), TextSize = 20, TextColor3 = IVORY, TextXAlignment = R, Parent = root })
		hair(root, x, 270, w, 1, C.BRACKET, 0.35, 1)
		helps(root, x, 284, w, true)
		hair(root, x, 546, w, 1, C.BRACKET, 0.35, 1)
		cost(root, x, 562, w)
		button(root, x, 616, w, 56, "강화하기", 22)
	end
	return "ok"
end
return M
