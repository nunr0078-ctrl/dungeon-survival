-- 퀘스트 창(12-19, 오른쪽 메뉴 「퀘스트 O」) — 사용자 확정: 시안 3(왼쪽 세로 탭 + 큰 카드) · 초보자 칸은 뺌 · 막대 C(UIKit.gauge)
--   탭: 오늘의 목표(카드 3장 + 「셋 다 하면」 줄) · 받은 의뢰(카드 최대 3장)
--   카드 오른쪽 위 핀 = 왼쪽 위 안내 칸에 고정(최대 3, QuestPins) · 오늘의 목표는 다 하면 「보상 받기」
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Daily = require(ReplicatedStorage.Shared.Config.Daily)
local Requests = require(ReplicatedStorage.Shared.Config.Requests)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Window = require(script.Parent.Window)
local QuestPins = require(script.Parent.QuestPins)
local RequestClient = require(script.Parent.RequestClient)

local new, C = UIKit.new, UIKit.C
local L, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local player = Players.LocalPlayer
local GOLD_TEXT = Color3.fromRGB(255, 214, 120)
local SOUL_TEXT = Color3.fromRGB(206, 182, 255)

local QuestWindow = {}

local tab = "daily"
local win = nil
local render

local function txt(p)
	p.BackgroundTransparency = 1
	p.FontFace = p.FontFace or UIKit.FontBold or Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
	p.TextColor3 = p.TextColor3 or C.TEXT
	p.TextSize = p.TextSize or 16
	p.RichText = true
	return UIKit.outline(new("TextLabel", p))
end

local function comma(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

local function hit(parent, onClick)
	local b = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 9, Parent = parent })
	UIKit.hover(parent, b)
	b.Activated:Connect(onClick)
	return b
end

-- 고정 핀(금빛 마름모 + 바늘) — 누르면 고정/풀기
local function pin(parent, pos, key: string)
	local on = QuestPins.has(key)
	local h = new("Frame", { Position = pos, Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1, ZIndex = 6, Parent = parent })
	local d = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(14, 14), Rotation = 45,
		BackgroundColor3 = if on then C.GOLD else C.WELL, BorderSizePixel = 0, ZIndex = 6, Parent = h })
	new("UIStroke", { Color = if on then C.COIN_DARK else C.INNER, Thickness = 1.5, Parent = d })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.fromOffset(2, 9), BackgroundColor3 = if on then C.GOLD else C.INNER, BorderSizePixel = 0, ZIndex = 6, Parent = h })
	local b = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 9, Parent = h })
	b.Activated:Connect(function()
		QuestPins.toggle(key)
	end)
	return h
end

local function button(parent, pos: UDim2, size: UDim2, text: string, primary: boolean, onClick)
	local f = UIKit.panel({ small = true, Position = pos, Size = size, Parent = parent })
	if primary then
		UIKit.wash(f, C.GOLD, 0.35, 0.85, 90).ZIndex = 0
		UIKit.shine(f, { strength = 0.85, time = 1.2, every = 3 })
	end
	txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = 16, TextColor3 = if primary then Color3.fromRGB(255, 232, 170) else C.TEXT, Parent = f })
	hit(f, onClick)
	return f
end

local CW, CH, GAP = 242, 250, 9

-- 카드 하나: 제목 · 핀 · 큰 숫자 · 막대 C · 보상 줄 · 아래(버튼/상태)
local function card(main, i: number, o)
	local f = UIKit.panel({ small = true, Position = UDim2.fromOffset((i - 1) * (CW + GAP), 42), Size = UDim2.fromOffset(CW, CH), Parent = main })
	if o.done then
		UIKit.wash(f, C.GOOD, 0.8, 1, 90).ZIndex = 0
	elseif QuestPins.has(o.key) then
		Window.select(f, true)
	end
	local cp = new("Frame", { Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 1, -24), BackgroundTransparency = 1, Parent = f })
	txt({ Size = UDim2.new(1, -34, 0, 52), Text = o.title, TextSize = 17, TextWrapped = true, TextXAlignment = L, TextYAlignment = Enum.TextYAlignment.Top, Parent = cp })
	pin(cp, UDim2.new(1, -30, 0, -4), o.key)
	if o.sub then
		txt({ Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 0, 18), Text = o.sub, TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = cp })
	end
	txt({ Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 0, 36),
		Text = string.format('<font size="28" color="#%s">%s</font><font color="#A09A8E"> / %s</font>', (if o.done then C.GOOD else GOLD_TEXT):ToHex(), comma(math.min(o.have, o.need)), comma(o.need)),
		TextSize = 16, TextXAlignment = L, Parent = cp })
	UIKit.gauge({ Position = UDim2.fromOffset(0, 106), Width = CW - 28, Color = if o.done then "green" else "gold", Parent = cp }).set(o.have / math.max(1, o.need))
	if o.gold then
		UIKit.coin(cp, UDim2.fromOffset(0, 142), 26)
		txt({ Position = UDim2.fromOffset(32, 142), Size = UDim2.fromOffset(90, 26), Text = comma(o.gold), TextSize = 16, TextColor3 = GOLD_TEXT, TextXAlignment = L, Parent = cp })
	end
	if o.exp then
		txt({ Position = UDim2.fromOffset(110, 142), Size = UDim2.new(1, -110, 0, 26), Text = "경험치 " .. comma(o.exp), TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, Parent = cp })
	end
	if o.soul then
		UIKit.gem(cp, UDim2.fromOffset(110, 142), 26)
		txt({ Position = UDim2.fromOffset(142, 142), Size = UDim2.fromOffset(80, 26), Text = "영혼석 " .. o.soul, TextSize = 15, TextColor3 = SOUL_TEXT, TextXAlignment = L, Parent = cp })
	end
	if o.action then
		button(cp, UDim2.new(0, 0, 1, -44), UDim2.new(1, 0, 0, 44), o.action, o.primary == true, o.onAction)
	else
		txt({ Position = UDim2.new(0, 0, 1, -40), Size = UDim2.new(1, 0, 0, 36), Text = o.status or "진행 중", TextSize = 14, TextColor3 = C.DIM, Parent = cp })
	end
	return f
end

local function dailyTab(main)
	local d = QuestPins.daily()
	txt({ Size = UDim2.new(1, 0, 0, 30), Text = "오늘의 목표", TextSize = 22, TextColor3 = C.GOLD, TextXAlignment = L, Parent = main })
	if not d.goals or #d.goals == 0 then
		txt({ Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 0, 60), Text = "전직하면 매일 아침 6시에 오늘의 목표 3개가 열린다.", TextSize = 16, TextColor3 = C.DIM, Parent = main })
		return
	end
	txt({ Size = UDim2.new(1, 0, 0, 30), Text = "아침 6시에 새로 · " .. QuestPins.resetText(), TextSize = 13, TextColor3 = C.DIM, TextXAlignment = R, Parent = main })
	local gold, exp = Daily.reward(player:GetAttribute("Level") or 1)
	local claimed = 0
	for i, g in d.goals do
		local done = (g.prog or 0) >= g.need
		if g.claimed then
			claimed += 1
		end
		card(main, i, {
			key = "daily_" .. i, title = Daily.title(g), have = g.prog or 0, need = g.need, done = done,
			gold = gold, exp = exp,
			action = if done and not g.claimed then "보상 받기" else nil, primary = true,
			status = if g.claimed then "받음" else nil,
			onAction = function()
				Remotes.DailyAction:FireServer("claim", i)
			end,
		})
	end
	-- 셋 다 하면
	local bg, bs = Daily.bonus(player:GetAttribute("Level") or 1)
	local all = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, 304), Size = UDim2.new(1, 0, 0, 76), Parent = main })
	UIKit.wash(all, Color3.fromRGB(150, 110, 240), 0.82, 1, 0).ZIndex = 0
	txt({ Position = UDim2.fromOffset(16, 0), Size = UDim2.fromOffset(160, 76), Text = "셋 다 하면", TextSize = 17, TextXAlignment = L, Parent = all })
	local n = #d.goals
	UIKit.gauge({ Position = UDim2.fromOffset(130, 26), Width = 300, Color = "violet", Parent = all }).set(claimed / math.max(1, n))
	UIKit.coin(all, UDim2.fromOffset(450, 22), 32)
	txt({ Position = UDim2.fromOffset(486, 0), Size = UDim2.fromOffset(80, 76), Text = comma(bg), TextSize = 17, TextColor3 = GOLD_TEXT, TextXAlignment = L, Parent = all })
	UIKit.gem(all, UDim2.fromOffset(562, 22), 32)
	txt({ Position = UDim2.fromOffset(598, 0), Size = UDim2.fromOffset(90, 76), Text = "영혼석 " .. bs, TextSize = 17, TextColor3 = SOUL_TEXT, TextXAlignment = L, Parent = all })
	if claimed >= n and not d.bonus then
		button(all, UDim2.new(1, -150, 0, 14), UDim2.fromOffset(136, 48), "보상 받기", true, function()
			Remotes.DailyAction:FireServer("bonus")
		end)
	elseif d.bonus then
		txt({ Position = UDim2.new(1, -110, 0, 0), Size = UDim2.fromOffset(96, 76), Text = "받음", TextSize = 15, TextColor3 = C.GOOD, Parent = all })
	end
	txt({ Position = UDim2.fromOffset(0, 392), Size = UDim2.new(1, 0, 0, 24),
		Text = string.format('◆ 핀을 누르면 왼쪽 위 안내 칸에 고정(최대 3) · 지금 <font color="#D6B46C">%d / 3</font>', #QuestPins.list()), TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = main })
end

local dropAsk = nil :: string? -- 포기: 한 번 더 눌러야
local function requestTab(main)
	txt({ Size = UDim2.new(1, 0, 0, 30), Text = "받은 의뢰", TextSize = 22, TextColor3 = C.GOLD, TextXAlignment = L, Parent = main })
	txt({ Size = UDim2.new(1, 0, 0, 30), Text = "교관 · 종족 강화 NPC 가 30분마다 하나씩", TextSize = 13, TextColor3 = C.DIM, TextXAlignment = R, Parent = main })
	local list = {}
	for _, q in RequestClient.list() do
		if q.state == "active" then
			table.insert(list, q)
		end
	end
	if #list == 0 then
		txt({ Position = UDim2.fromOffset(0, 60), Size = UDim2.new(1, 0, 0, 60), Text = "받은 의뢰가 없다 · 교관과 종족 강화 NPC 머리 위 깃펜 표시를 찾아 말을 걸어 보자.", TextSize = 16, TextColor3 = C.DIM, TextWrapped = true, Parent = main })
		return
	end
	for i, q in list do
		local ready = RequestClient.ready(q)
		local key = "req_" .. q.id
		card(main, i, {
			key = key, title = Requests.title(q), sub = RequestClient.giverName(q.giver) .. " · " .. (RequestClient.leftText(q) or ""),
			have = RequestClient.have(q), need = q.need or 1, done = ready,
			gold = q.gold, exp = q.exp, soul = if (q.soul or 0) > 0 then q.soul else nil,
			action = if ready then RequestClient.giverName(q.giver) .. "에게 보고" elseif dropAsk == q.id then "한 번 더 누르면 포기" else "포기",
			primary = ready,
			onAction = function()
				if ready then
					require(script.Parent.Toast).show(RequestClient.giverName(q.giver) .. "에게 가서 말을 걸면 보고할 수 있다")
				elseif dropAsk == q.id then
					dropAsk = nil
					Remotes.RequestAction:FireServer("drop", q.id)
				else
					dropAsk = q.id
					render()
				end
			end,
		})
	end
end

render = function()
	if not win then
		return
	end
	for _, c in win.body:GetChildren() do
		c:Destroy()
	end
	local body = win.body
	local d = QuestPins.daily()
	local doneN = 0
	for _, g in d.goals or {} do
		if (g.prog or 0) >= g.need then
			doneN += 1
		end
	end
	local active = 0
	for _, q in RequestClient.list() do
		if q.state == "active" then
			active += 1
		end
	end
	local tabs = new("Frame", { Size = UDim2.new(0, 170, 1, 0), BackgroundTransparency = 1, Parent = body })
	for i, t in { { "daily", "오늘의 목표", string.format("%d / %d 완료", doneN, #(d.goals or {})) }, { "req", "받은 의뢰", string.format("%d개 · 3개까지", active) } } do
		local f = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, (i - 1) * 66), Size = UDim2.new(1, 0, 0, 58), Parent = tabs })
		Window.select(f, tab == t[1])
		txt({ Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 26), Text = t[2], TextSize = 16, TextColor3 = if tab == t[1] then C.GOLD else C.TEXT, TextXAlignment = L, Parent = f })
		txt({ Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 0, 20), Text = t[3], TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = f })
		hit(f, function()
			tab = t[1]
			dropAsk = nil
			render()
		end)
	end
	win.setSub(string.format('오늘의 목표 <font color="#D6B46C">%d / %d</font> · 받은 의뢰 <font color="#D6B46C">%d</font>', doneN, #(d.goals or {}), active))
	local main = new("Frame", { Position = UDim2.fromOffset(182, 0), Size = UDim2.new(1, -182, 1, 0), BackgroundTransparency = 1, Parent = body })
	if tab == "daily" then
		dailyTab(main)
	else
		requestTab(main)
	end
end

function QuestWindow.open(camera, onClose)
	win = Window.open({ name = "QuestWindow", title = "퀘스트", W = 960, H = 520, camera = camera, onClose = function()
		win = nil
		if onClose then
			onClose()
		end
	end })
	table.insert(win.conns, QuestPins.changed.Event:Connect(function()
		render()
	end))
	render()
	win.show()
end

return QuestWindow
