-- 퀘스트 창 시안(12-19, 사용자 「오른쪽 창들 사이에 퀘스트 창 — 일일 퀘스트도 받고, 받은 의뢰도 거기 뜨고, 왼쪽 안내 칸에 골라서 고정」)
--   HTML 시안은 「다 별로」 → 실제 게임 창 틀(Window·UIKit — 대장간·가방·장비 창과 같은 돌판·금테)로 플레이 중 클라이언트에서 그려 찍는다
--   쓰는 법(플레이 중 Client): loadstring 없이 execute_luau 에 이 파일 내용을 붙이고 _G.QP(1|2|3)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIKit = require(RS.Shared.UIKit)
local Window = require(Players.LocalPlayer.PlayerScripts.Client.Window)
local new, C = UIKit.new, UIKit.C
local L, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local function txt(p)
	p.BackgroundTransparency = 1
	p.FontFace = p.FontFace or Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
	p.TextColor3 = p.TextColor3 or C.TEXT
	p.TextSize = p.TextSize or 16
	p.RichText = true
	return UIKit.outline(new("TextLabel", p))
end

local DAILY = {
	{ title = "던전 한 판 끝내기", have = 0, need = 1, pin = true },
	{ title = "몬스터 50마리 처치", have = 32, need = 50 },
	{ title = "대장간에서 강화 1번", have = 1, need = 1, done = true },
}
local REQ = {
	{ title = "4층 이상에서 몬스터 20마리 처치", have = 0, need = 20, who = "브론 하겐 · 전사 교관", left = "23시간", pin = true },
	{ title = "7등급 마석 12개 가져오기", have = 3, need = 12, who = "라그나 · 종족 강화", left = "21시간" },
}
local BEGIN = { title = "대장장이 볼그림에게 첫 무기 받기", step = "1 / 17" }

-- 고정 핀(금빛 마름모 + 바늘) — 켜짐: 금색 채움 · 꺼짐: 빈 테두리
local function pin(parent, pos, on)
	local h = new("Frame", { Position = pos, Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1, Parent = parent })
	local d = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(13, 13), Rotation = 45,
		BackgroundColor3 = if on then C.GOLD else C.WELL, BorderSizePixel = 0, Parent = h })
	new("UIStroke", { Color = if on then C.COIN_DARK else C.INNER, Thickness = 1.5, Parent = d })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.fromOffset(2, 8), BackgroundColor3 = if on then C.GOLD else C.INNER, BorderSizePixel = 0, Parent = h })
	return h
end

local function bar(parent, pos, size, have, need, color)
	local b = UIKit.bar({ Position = pos, Size = size, Color = color or C.STAMINA, TextSize = 12, Parent = parent })
	b.set(have / need, string.format("%d / %d", have, need))
	return b
end

local function tabBtn(parent, x, text, on)
	local f = UIKit.panel({ small = true, Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(150, 38), Parent = parent })
	if on then
		UIKit.wash(f, C.GOLD, 0.55, 1, 90).ZIndex = 0
	end
	txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = 15, TextColor3 = if on then C.GOLD else C.DIM, Parent = f })
	return f
end

local function btn(parent, pos, size, text, primary)
	local f = UIKit.panel({ small = true, Position = pos, Size = size, Parent = parent })
	if primary then
		UIKit.wash(f, C.GOLD, 0.55, 1, 90).ZIndex = 0
	end
	txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = 15, TextColor3 = if primary then C.GOLD else C.TEXT, Parent = f })
	return f
end

local function reward(parent, y, gold, extra)
	txt({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 22), Text = "보상", TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, Parent = parent })
	UIKit.coin(parent, UDim2.fromOffset(0, y + 28), 18)
	txt({ Position = UDim2.fromOffset(24, y + 24), Size = UDim2.fromOffset(120, 26), Text = gold, TextSize = 15, TextColor3 = C.COIN, TextXAlignment = L, Parent = parent })
	if extra then
		UIKit.gem(parent, UDim2.fromOffset(130, y + 27), 20)
		txt({ Position = UDim2.fromOffset(156, y + 24), Size = UDim2.fromOffset(200, 26), Text = extra, TextSize = 15, TextColor3 = C.GEM_SHINE, TextXAlignment = L, Parent = parent })
	end
end

-- 시안 1: 대장간처럼 위 탭 + 왼쪽 목록 + 오른쪽 자세히
local function v1(body)
	tabBtn(body, 0, "오늘의 목표 · 1/3", true)
	tabBtn(body, 158, "의뢰 · 2", false)
	tabBtn(body, 316, "초보자 · 1/17", false)
	txt({ Position = UDim2.new(1, -260, 0, 0), Size = UDim2.fromOffset(260, 38), Text = '안내 칸 고정 <font color="#D6B46C">2 / 3</font>', TextSize = 14, TextColor3 = C.DIM, TextXAlignment = R, Parent = body })
	local left = new("Frame", { Position = UDim2.fromOffset(0, 50), Size = UDim2.new(0.44, -6, 1, -50), BackgroundTransparency = 1, Parent = body })
	txt({ Size = UDim2.new(1, 0, 0, 22), Text = "아침 6시에 새로 · 5시간 12분 남음", TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = left })
	for i, q in DAILY do
		local cell = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, 28 + (i - 1) * 74), Size = UDim2.new(1, -4, 0, 66), Parent = left })
		Window.select(cell, i == 1)
		txt({ Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -54, 0, 26), Text = q.title .. (if q.done then '  <font color="#96C878">완료</font>' else ""), TextSize = 16, TextXAlignment = L, Parent = cell })
		bar(cell, UDim2.fromOffset(12, 38), UDim2.new(1, -60, 0, 16), q.have, q.need, if q.done then C.GOOD else C.STAMINA)
		pin(cell, UDim2.new(1, -36, 0, 8), q.pin)
	end
	-- 셋 다 하면
	local all = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, 28 + 3 * 74 + 6), Size = UDim2.new(1, -4, 0, 62), Parent = left })
	txt({ Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -24, 0, 24), Text = "셋 다 하면", TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, Parent = all })
	UIKit.coin(all, UDim2.fromOffset(12, 34), 16)
	txt({ Position = UDim2.fromOffset(34, 30), Size = UDim2.fromOffset(120, 24), Text = "5,000", TextSize = 15, TextColor3 = C.COIN, TextXAlignment = L, Parent = all })
	UIKit.gem(all, UDim2.fromOffset(120, 32), 18)
	txt({ Position = UDim2.fromOffset(142, 30), Size = UDim2.fromOffset(160, 24), Text = "영혼석 1", TextSize = 15, TextColor3 = C.GEM_SHINE, TextXAlignment = L, Parent = all })
	-- 오른쪽 자세히
	local right = UIKit.panel({ small = true, Position = UDim2.new(0.44, 6, 0, 50), Size = UDim2.new(0.56, -6, 1, -50), Parent = body })
	local pad = new("Frame", { Position = UDim2.fromOffset(18, 14), Size = UDim2.new(1, -36, 1, -28), BackgroundTransparency = 1, Parent = right })
	txt({ Size = UDim2.new(1, 0, 0, 32), Text = "던전 한 판 끝내기", TextSize = 22, TextColor3 = C.GOLD, TextXAlignment = L, Parent = pad })
	txt({ Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 50), Text = "아무 층이든 들어가 살아서 돌아오거나 10층까지 내려가면 된다.", TextSize = 15, TextColor3 = C.DIM, TextWrapped = true, TextXAlignment = L, TextYAlignment = Enum.TextYAlignment.Top, Parent = pad })
	bar(pad, UDim2.fromOffset(0, 104), UDim2.new(1, 0, 0, 20), 0, 1)
	reward(pad, 140, "1,500", "경험치 2,400")
	btn(pad, UDim2.new(0, 0, 1, -48), UDim2.fromOffset(220, 46), "◆ 안내 칸에서 빼기", true)
end

-- 시안 2: 탭 없이 왼쪽 「오늘의 목표」 큰 판 · 오른쪽 「의뢰」·「초보자」 — 줄마다 핀
local function v2(body)
	local left = UIKit.panel({ small = true, Size = UDim2.new(0.5, -6, 1, 0), Parent = body })
	local lp = new("Frame", { Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 1, -24), BackgroundTransparency = 1, Parent = left })
	txt({ Size = UDim2.new(1, 0, 0, 30), Text = "오늘의 목표", TextSize = 20, TextColor3 = C.GOLD, TextXAlignment = L, Parent = lp })
	txt({ Size = UDim2.new(1, 0, 0, 30), Text = "5시간 12분 뒤 새로", TextSize = 13, TextColor3 = C.DIM, TextXAlignment = R, Parent = lp })
	for i, q in DAILY do
		local y = 44 + (i - 1) * 70
		local row = new("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 62), BackgroundColor3 = C.WELL, BackgroundTransparency = 0.3, BorderSizePixel = 0, Parent = lp })
		new("UIStroke", { Color = C.INNER, Transparency = 0.5, Parent = row })
		-- 체크 칸
		local box = new("Frame", { Position = UDim2.fromOffset(12, 19), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = if q.done then C.GOOD else C.SLOT, BorderSizePixel = 0, Parent = row })
		new("UIStroke", { Color = if q.done then C.GOOD else C.INNER, Thickness = 1.5, Parent = box })
		if q.done then
			txt({ Size = UDim2.fromScale(1, 1), Text = "✓", TextSize = 18, TextColor3 = C.WELL, Parent = box })
		end
		txt({ Position = UDim2.fromOffset(48, 6), Size = UDim2.new(1, -96, 0, 26), Text = q.title, TextSize = 16, TextColor3 = if q.done then C.DIM else C.TEXT, TextXAlignment = L, Parent = row })
		bar(row, UDim2.fromOffset(48, 36), UDim2.new(1, -96, 0, 14), q.have, q.need, if q.done then C.GOOD else C.STAMINA)
		pin(row, UDim2.new(1, -36, 0, 18), q.pin)
	end
	-- 상자 보상 줄
	local chest = new("Frame", { Position = UDim2.fromOffset(0, 44 + 3 * 70 + 8), Size = UDim2.new(1, 0, 0, 70), BackgroundTransparency = 1, Parent = lp })
	txt({ Size = UDim2.new(1, 0, 0, 22), Text = '셋 다 하면 <font color="#A09A8E">· 1 / 3</font>', TextSize = 15, TextXAlignment = L, Parent = chest })
	bar(chest, UDim2.fromOffset(0, 30), UDim2.new(1, -150, 0, 16), 1, 3, C.GOLD)
	UIKit.coin(chest, UDim2.new(1, -140, 0, 29), 18)
	txt({ Position = UDim2.new(1, -116, 0, 26), Size = UDim2.fromOffset(60, 24), Text = "5,000", TextSize = 14, TextColor3 = C.COIN, TextXAlignment = L, Parent = chest })
	UIKit.gem(chest, UDim2.new(1, -54, 0, 28), 20)
	txt({ Position = UDim2.new(1, -32, 0, 26), Size = UDim2.fromOffset(30, 24), Text = "1", TextSize = 14, TextColor3 = C.GEM_SHINE, TextXAlignment = L, Parent = chest })

	local right = UIKit.panel({ small = true, Position = UDim2.new(0.5, 6, 0, 0), Size = UDim2.new(0.5, -6, 1, 0), Parent = body })
	local rp = new("Frame", { Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 1, -24), BackgroundTransparency = 1, Parent = right })
	txt({ Size = UDim2.new(1, 0, 0, 30), Text = "받은 의뢰", TextSize = 20, TextColor3 = C.GOLD, TextXAlignment = L, Parent = rp })
	txt({ Size = UDim2.new(1, 0, 0, 30), Text = "2 / 3", TextSize = 13, TextColor3 = C.DIM, TextXAlignment = R, Parent = rp })
	for i, q in REQ do
		local y = 44 + (i - 1) * 92
		local row = new("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 84), BackgroundColor3 = C.WELL, BackgroundTransparency = 0.3, BorderSizePixel = 0, Parent = rp })
		new("UIStroke", { Color = C.INNER, Transparency = 0.5, Parent = row })
		txt({ Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -60, 0, 24), Text = q.title, TextSize = 15, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		txt({ Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -60, 0, 20), Text = q.who .. '  <font color="#A09A8E">· ' .. q.left .. " 남음</font>", TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = row })
		bar(row, UDim2.fromOffset(12, 58), UDim2.new(1, -60, 0, 14), q.have, q.need)
		pin(row, UDim2.new(1, -36, 0, 28), q.pin)
	end
	local y = 44 + 2 * 92 + 10
	txt({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 28), Text = "초보자 퀘스트", TextSize = 18, TextColor3 = C.GOLD, TextXAlignment = L, Parent = rp })
	txt({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 28), Text = BEGIN.step, TextSize = 13, TextColor3 = C.DIM, TextXAlignment = R, Parent = rp })
	local row = new("Frame", { Position = UDim2.fromOffset(0, y + 34), Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = C.WELL, BackgroundTransparency = 0.3, BorderSizePixel = 0, Parent = rp })
	new("UIStroke", { Color = C.INNER, Transparency = 0.5, Parent = row })
	txt({ Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -60, 1, 0), Text = BEGIN.title, TextSize = 15, TextXAlignment = L, Parent = row })
	pin(row, UDim2.new(1, -36, 0, 11), true)
end

-- 시안 3: 왼쪽 아이콘 세로 탭(장비 창 자리처럼) + 가운데 큰 카드 한 장씩(의뢰서 종이처럼 넓게) + 아래 고정 줄 미리보기
local function v3(body)
	local tabs = new("Frame", { Size = UDim2.new(0, 170, 1, 0), BackgroundTransparency = 1, Parent = body })
	for i, t in { { "오늘의 목표", "1 / 3", true }, { "받은 의뢰", "2", false }, { "초보자 퀘스트", "1 / 17", false } } do
		local f = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, (i - 1) * 66), Size = UDim2.new(1, 0, 0, 58), Parent = tabs })
		Window.select(f, t[3])
		txt({ Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 26), Text = t[1], TextSize = 16, TextColor3 = if t[3] then C.GOLD else C.TEXT, TextXAlignment = L, Parent = f })
		txt({ Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 0, 20), Text = t[2], TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = f })
	end
	local main = new("Frame", { Position = UDim2.fromOffset(182, 0), Size = UDim2.new(1, -182, 1, 0), BackgroundTransparency = 1, Parent = body })
	txt({ Size = UDim2.new(1, 0, 0, 30), Text = "오늘의 목표", TextSize = 22, TextColor3 = C.GOLD, TextXAlignment = L, Parent = main })
	txt({ Size = UDim2.new(1, 0, 0, 30), Text = "아침 6시에 새로 · 5시간 12분 남음", TextSize = 13, TextColor3 = C.DIM, TextXAlignment = R, Parent = main })
	local w = 1 / 3
	for i, q in DAILY do
		local card = UIKit.panel({ small = true, Position = UDim2.new(w * (i - 1), if i > 1 then 6 else 0, 0, 42), Size = UDim2.new(w, -8, 0, 250), Parent = main })
		if q.pin then
			Window.select(card, true)
		end
		local cp = new("Frame", { Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 1, -24), BackgroundTransparency = 1, Parent = card })
		txt({ Size = UDim2.new(1, -30, 0, 52), Text = q.title, TextSize = 17, TextWrapped = true, TextXAlignment = L, TextYAlignment = Enum.TextYAlignment.Top, Parent = cp })
		pin(cp, UDim2.new(1, -26, 0, 0), q.pin)
		txt({ Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 40), Text = string.format('<font size="30" color="#%s">%d</font> <font color="#A09A8E">/ %d</font>', (if q.done then C.GOOD else C.GOLD):ToHex(), q.have, q.need), TextSize = 16, TextXAlignment = L, Parent = cp })
		bar(cp, UDim2.fromOffset(0, 112), UDim2.new(1, 0, 0, 14), q.have, q.need, if q.done then C.GOOD else C.STAMINA)
		UIKit.coin(cp, UDim2.fromOffset(0, 146), 16)
		txt({ Position = UDim2.fromOffset(22, 142), Size = UDim2.fromOffset(100, 24), Text = "1,500", TextSize = 14, TextColor3 = C.COIN, TextXAlignment = L, Parent = cp })
		if q.done then
			btn(cp, UDim2.new(0, 0, 1, -44), UDim2.new(1, 0, 0, 42), "보상 받기", true)
		else
			txt({ Position = UDim2.new(0, 0, 1, -40), Size = UDim2.new(1, 0, 0, 36), Text = "진행 중", TextSize = 14, TextColor3 = C.DIM, Parent = cp })
		end
	end
	local all = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, 304), Size = UDim2.new(1, 0, 0, 70), Parent = main })
	txt({ Position = UDim2.fromOffset(16, 0), Size = UDim2.fromOffset(160, 70), Text = "셋 다 하면", TextSize = 16, TextXAlignment = L, Parent = all })
	bar(all, UDim2.fromOffset(130, 27), UDim2.new(1, -380, 0, 16), 1, 3, C.GOLD)
	UIKit.coin(all, UDim2.new(1, -230, 0, 26), 18)
	txt({ Position = UDim2.new(1, -206, 0, 0), Size = UDim2.fromOffset(80, 70), Text = "5,000", TextSize = 15, TextColor3 = C.COIN, TextXAlignment = L, Parent = all })
	UIKit.gem(all, UDim2.new(1, -120, 0, 25), 20)
	txt({ Position = UDim2.new(1, -96, 0, 0), Size = UDim2.fromOffset(90, 70), Text = "영혼석 1", TextSize = 15, TextColor3 = C.GEM_SHINE, TextXAlignment = L, Parent = all })
	txt({ Position = UDim2.fromOffset(0, 386), Size = UDim2.new(1, 0, 0, 24), Text = '◆ 핀을 누르면 왼쪽 위 안내 칸에 고정(최대 3) · 지금 <font color="#D6B46C">2 / 3</font>', TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = main })
end

_G.QP = function(n: number)
	local win = Window.open({ name = "QuestProto", title = "퀘스트", W = 960, H = 560 })
	win.setSub("시안 " .. n)
	;({ v1, v2, v3 })[n](win.body)
	win.show()
	return win
end
return "ok"
