-- 퀘스트 창(오른쪽 메뉴 「퀘스트」) — 12-23 사용자 확정 시안 A1: 「와 A1 개잘만들었다 … 오늘의 목표도 다 메인퀘스트창처럼 동일하게」
--   탭: 메인 퀘스트 · 오늘의 목표 · 출석(일곱 칸 띠) · 받은 의뢰 · 업적(못 이룬 것은 그림자 + 「?」) — 같은 틀: 위 숫자 줄 → 왼쪽 할 일 → 오른쪽 보상
--   규칙: 칸 안의 칸·마름모·막대·초록/보라 칠·금 그라데이션 단추 없음. 구분은 글자 크기와 끝이 사라지는 가는 선으로만
--         강조색은 금 하나 · 붉은색은 끝낸 것에만(회색 글씨 + 마른 붓줄, tools/ui/quest_ink.py)
--   막 끝낸 것은 창을 열었을 때 붉은 줄이 쓱 그어진다(서버 d.quests.fresh → 보고 나면 seen)
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Achievements = require(ReplicatedStorage.Shared.Config.Achievements)
local Attendance = require(ReplicatedStorage.Shared.Config.Attendance)
local IconAssets = require(ReplicatedStorage.Shared.Config.IconAssets)
local Daily = require(ReplicatedStorage.Shared.Config.Daily)
local DailyBox = require(ReplicatedStorage.Shared.Config.DailyBox)
local Hard = require(ReplicatedStorage.Shared.Config.Hard)
local Items = require(ReplicatedStorage.Shared.Config.Items)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local MainQuests = require(ReplicatedStorage.Shared.Config.MainQuests)
local Requests = require(ReplicatedStorage.Shared.Config.Requests)
local Stats = require(ReplicatedStorage.Shared.Config.Stats)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MainQuestClient = require(script.Parent.MainQuestClient)
local QuestPins = require(script.Parent.QuestPins)
local QuestTracker = require(script.Parent.QuestTracker)
local RequestClient = require(script.Parent.RequestClient)
local Window = require(script.Parent.Window)

local new, C = UIKit.new, UIKit.C
local L, R, MID = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local rgb = Color3.fromRGB
local player = Players.LocalPlayer

local STRIKE = { "rbxassetid://126328581185967", "rbxassetid://70919011608387", "rbxassetid://136695468459865" }
local SLASH = "rbxassetid://137908115949264"
local IVORY, GREY, DARK, RED = rgb(238, 232, 220), rgb(118, 114, 107), rgb(92, 88, 82), rgb(172, 48, 40)
local DIM_HEX = "#A09A8E"
local WIN_W = 960
local SIDE_X, SIDE_W = 516, 214 -- 오른쪽 보상 칸

local QuestWindow = {}

local tab = nil :: string?
local win = nil
local selReq = nil :: string? -- 고른 의뢰
local dropAsk = nil :: string? -- 포기: 한 번 더 눌러야
local shown: { [string]: boolean } = {} -- 이번 접속에서 이미 그어 보인 것
local lastSig = nil :: string?
local attendShown = false
local render

local function comma(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

---------------------------------------------------------------- 그리는 도구
local function txt(p)
	p.BackgroundTransparency = 1
	p.FontFace = p.FontFace or UIKit.Font
	p.TextColor3 = p.TextColor3 or C.TEXT
	p.TextSize = p.TextSize or 16
	p.RichText = true
	p.TextXAlignment = p.TextXAlignment or L
	return UIKit.outline(new("TextLabel", p))
end

-- 끝이 사라지는 가는 선(또는 옅은 띠)
local function hair(parent, x, y, w, h, col, a, b, mid)
	local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = col or C.BRACKET, BorderSizePixel = 0, Parent = parent })
	local ks = { NumberSequenceKeypoint.new(0, a or 0.4) }
	if mid then
		table.insert(ks, NumberSequenceKeypoint.new(math.clamp(mid, 0.01, 0.99), 0))
	end
	table.insert(ks, NumberSequenceKeypoint.new(1, b or 1))
	new("UIGradient", { Rotation = if h > w then 90 else 0, Transparency = NumberSequence.new(ks), Parent = f })
	return f
end

local function click(parent, onClick, noHover: boolean?)
	local b = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 9, Parent = parent })
	if not noHover then
		UIKit.hover(parent, b)
	end
	b.Activated:Connect(onClick)
	return b
end

-- 붓줄 그림: 왼쪽부터 드러나는 칸에 담아, 막 끝낸 것이면 쓱 긋는다
local waitN = 0
local function ink(parent, pos: UDim2, w: number, h: number, image: string, animate: boolean)
	local clip = new("Frame", { Position = pos, Size = UDim2.fromOffset(if animate then 0 else w, h), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = parent.ZIndex + 1, Parent = parent })
	local img = new("ImageLabel", { Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Image = image, ImageColor3 = RED, ImageTransparency = 0.06, ZIndex = parent.ZIndex + 1, Parent = clip })
	if animate then
		waitN += 1
		task.delay(0.35 + waitN * 0.22, function()
			if clip.Parent then
				TweenService:Create(clip, TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(img.Size.X.Offset, img.Size.Y.Offset) }):Play()
			end
		end)
	end
	return clip, img
end

-- 글자 위 붉은 줄: 글자 폭이 잡히는 대로 맞춘다(비율을 지켜야 안 번짐)
local function strike(label: TextLabel, i: number, animate: boolean)
	local clip, img = ink(label, UDim2.fromOffset(0, 0), 10, 15, STRIKE[(i - 1) % 3 + 1], animate)
	local function fit()
		local scale = win and win.panel.AbsoluteSize.X / WIN_W or 1
		local bw = label.TextBounds.X / math.max(scale, 0.01)
		if bw < 4 then
			return
		end
		local w = bw + 30
		local h = math.clamp(w * 0.1, 15, 24)
		local shownW = clip.Size.X.Offset
		local full = img.Size.X.Offset
		img.Size = UDim2.fromOffset(w, h)
		clip.Position = UDim2.new(0, -7, 0.5, -h / 2 + 1)
		clip.Size = UDim2.fromOffset(if animate and shownW < full then shownW else w, h)
	end
	label:GetPropertyChangedSignal("TextBounds"):Connect(fit)
	fit()
	task.defer(fit)
end

-- 방금 끝낸 것인가(한 번만 긋기)
local freshNow = {}
local function isFresh(key: string?): boolean
	if key and freshNow[key] and not shown[key] then
		shown[key] = true
		return true
	end
	return false
end

-- 글자 단추: 가는 테두리 하나
local function button(parent, y: number, text: string, onClick, strong: boolean?, x: number?, w: number?)
	local f = new("Frame", { Position = UDim2.fromOffset(x or SIDE_X, y), Size = UDim2.fromOffset(w or SIDE_W, 36), BackgroundColor3 = C.GOLD, BackgroundTransparency = if strong then 0.82 else 0.93, BorderSizePixel = 0, Parent = parent })
	new("UIStroke", { Color = if strong then C.GOLD else C.BRACKET, Thickness = 1, Transparency = 0.25, Parent = f })
	txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = 16, TextColor3 = if strong then C.GOLD else IVORY, TextXAlignment = MID, Parent = f })
	click(f, onClick)
	return f
end

-- 위 숫자 줄: 지난 것 = 회색 + 붉은 사선, 지금 것만 크게
--   list = { { text, state = "done"|"now"|"later", key?, prefix? } … }
local function numbers(main, W: number, list)
	local x0, n = 10, #list
	local step = if n > 1 then (W - 138) / (n - 1) else 0
	local nowX = nil
	for i, it in list do
		local x = x0 + 58 + (i - 1) * step
		local now = it.state == "now"
		if now then
			nowX = x
		end
		txt({ Position = UDim2.fromOffset(x - 50, if now then 0 else 8), Size = UDim2.fromOffset(100, if now then 60 else 52), Text = it.text, TextSize = if now then 52 else 24, FontFace = UIKit.FontHeavy,
			TextColor3 = if now then IVORY elseif it.state == "done" then GREY else DARK, TextXAlignment = MID, Parent = main })
		if now and it.prefix then
			txt({ Position = UDim2.fromOffset(x - 74, 31), Size = UDim2.fromOffset(26, 20), Text = it.prefix, TextSize = 14, TextColor3 = C.GOLD, TextXAlignment = R, Parent = main })
		end
		if it.state == "done" then
			ink(main, UDim2.fromOffset(x - 32, 18), 66, 32, SLASH, isFresh(it.key))
		end
		if i < n then
			new("Frame", { Position = UDim2.fromOffset(x + step / 2, 60), Size = UDim2.fromOffset(1, 8), BackgroundColor3 = if it.state == "done" then GREY else DARK, BorderSizePixel = 0, Parent = main })
		end
	end
	if nowX then
		hair(main, x0, 70, W - 10, 1, C.BRACKET, 0.85, 0.9, (nowX - x0) / (W - 10))
	else
		hair(main, x0, 70, W - 10, 1, C.BRACKET, 0.5, 0.95)
	end
end

local function heading(main, title: string, right: string?, sub: string?)
	txt({ Position = UDim2.fromOffset(10, 88), Size = UDim2.fromOffset(320, 38), Text = title, TextSize = 28, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, Parent = main })
	if right then
		txt({ Position = UDim2.fromOffset(290, 92), Size = UDim2.fromOffset(170, 32), Text = right, TextSize = 18, TextColor3 = C.DIM, TextXAlignment = R, Parent = main })
	end
	if sub then
		txt({ Position = UDim2.fromOffset(10, 126), Size = UDim2.fromOffset(480, 24), Text = sub, TextSize = 15, TextColor3 = C.DIM, Parent = main })
	end
	hair(main, SIDE_X - 22, 96, 1, 330, C.BRACKET, 0.55, 1)
end

-- 할 일 줄: { title, state = "done"|"now"|"todo", right?, key?, onClick?, pin? }
local function rows(main, list, y: number?): number
	local x, w, rowH = 10, 462, 44
	local yy = y or 166
	for i, s in list do
		local now = s.state == "now"
		local h = if now then rowH + 14 else rowH
		local f = new("Frame", { Position = UDim2.fromOffset(x, yy), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Parent = main })
		if now then
			hair(f, 0, 0, w, h, C.GOLD, 0.90, 1)
			new("Frame", { Position = UDim2.fromOffset(0, 9), Size = UDim2.fromOffset(2, h - 18), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = f })
		end
		local t = txt({ Position = UDim2.fromOffset(16, 0), Size = UDim2.fromOffset(w - 100, h), Text = s.title, TextSize = if now then 22 else 17,
			TextColor3 = if s.state == "done" then GREY elseif now then IVORY else C.DIM, Parent = f })
		if s.state == "done" then
			strike(t, i, isFresh(s.key))
		end
		if s.right then
			txt({ Position = UDim2.fromOffset(w - 102, 0), Size = UDim2.fromOffset(90, h), Text = s.right, TextSize = if now then 18 else 15, TextXAlignment = R, TextColor3 = if now or s.hot then C.GOLD else C.DIM, Parent = f })
		end
		if s.onClick then
			click(f, s.onClick, true)
		end
		yy += h
	end
	return yy
end

local function label(main, y: number, text: string, size: number?, col: Color3?, heavy: boolean?)
	return txt({ Position = UDim2.fromOffset(SIDE_X, y), Size = UDim2.fromOffset(SIDE_W + 8, (size or 15) + 12), Text = text, TextSize = size or 15, TextColor3 = col or C.DIM, FontFace = if heavy then UIKit.FontHeavy else nil, Parent = main })
end

-- 보상 칸(경험치 · 골드 · 영혼석 · 칭호). 쓴 만큼 내려간 높이를 돌려줌
local function rewards(main, y: number, o): number
	label(main, y, "보상")
	y += 26
	if (o.exp or 0) > 0 then
		label(main, y, string.format('%s <font size="15" color="%s">경험치</font>', comma(o.exp), DIM_HEX), 26, IVORY)
		y += 44
	end
	if (o.gold or 0) > 0 then
		UIKit.coin(main, UDim2.fromOffset(SIDE_X, y + 2), 24)
		txt({ Position = UDim2.fromOffset(SIDE_X + 32, y), Size = UDim2.fromOffset(170, 28), Text = comma(o.gold), TextColor3 = IVORY, TextSize = 17, Parent = main })
		y += 34
	end
	if (o.soul or 0) > 0 then
		UIKit.gem(main, UDim2.fromOffset(SIDE_X, y + 2), 24)
		txt({ Position = UDim2.fromOffset(SIDE_X + 32, y), Size = UDim2.fromOffset(170, 28), Text = "영혼석 " .. o.soul, TextColor3 = IVORY, TextSize = 17, Parent = main })
		y += 34
	end
	if o.item then
		label(main, y, Items.name(o.item[1]) .. " " .. o.item[2] .. "개", 17, IVORY)
		y += 34
	end
	if o.stone then
		label(main, y, Manastones.name(o.stone[1]) .. " " .. o.stone[2] .. "개", 17, IVORY)
		y += 34
	end
	if o.title then
		label(main, y + 4, "칭호 「" .. o.title .. "」", 17, IVORY)
		y += 34
	end
	return y
end

local function guideTo(id: string)
	QuestTracker.track(id)
	Window.closeCurrent()
end

---------------------------------------------------------------- 메인 퀘스트
local function mainTab(main, W)
	local d = MainQuestClient.data()
	local st = MainQuestClient.state()
	local q = MainQuestClient.current()
	if st == "none" then
		numbers(main, W, { { text = "10", state = "later" }, { text = "20", state = "later" }, { text = "30", state = "later" }, { text = "40", state = "later" }, { text = "50", state = "later" } })
		heading(main, "아직 이르다", nil, "초보자 퀘스트를 마치면 교관이 부른다")
		return
	end
	local slot = if q then MainQuests.slotOf(q) else #MainQuests.BIG + 1
	local list = {}
	for i, lv in MainQuests.BIG do
		table.insert(list, {
			text = if i == slot and q and not q.send then tostring(q.lv) else tostring(lv), prefix = if q and q.send then nil else "Lv", key = "m" .. lv,
			state = if i < slot then "done" elseif i == slot and not (q and q.send) then "now" else "later",
		})
	end
	numbers(main, W, list)
	local clears = d.clears or 0
	if not q then -- 다 함: 하드 던전으로 가는 길
		local lv = player:GetAttribute("Level") or 1
		heading(main, "숙련된 탐험가", nil, "여기부터는 네가 길을 정한다")
		rows(main, {
			{ title = "레벨 " .. Hard.REQ_LEVEL, state = if lv >= Hard.REQ_LEVEL then "done" else "now" },
			{ title = "10층 심연 깨기", state = if clears >= Hard.REQ_CLEARS then "done" else "now", right = string.format("%d / %d", math.min(clears, Hard.REQ_CLEARS), Hard.REQ_CLEARS) },
		})
		label(main, 94, "하드 던전")
		label(main, 120, if lv >= Hard.REQ_LEVEL and clears >= Hard.REQ_CLEARS then "열림" else "잠김", 26, IVORY)
		return
	end
	local line = MainQuestClient.line(q)
	local giver = MainQuestClient.giverName()
	local todo, done = {}, 0
	local nxt = if d.on then MainQuestClient.nextStep(q) else nil
	for _, s in q.steps do
		local phase = MainQuests.stepProg(d.prog, s)
		local fin = d.on and not s.report and phase >= s.need
		local title, _, have, need = MainQuests.view(s, if d.on then d.prog else nil)
		if fin then
			done += 1
		end
		table.insert(todo, {
			title = title, key = q.id .. ":" .. s.id,
			state = if fin then "done" elseif s == nxt then "now" else "todo",
			hot = s.favor and phase == 2,
			right = if fin or s.report or not have then (if s.favor and phase == 2 then "돌아가기" else nil) elseif s ~= nxt and need <= 1 then nil else string.format("%d / %d", have, need),
		})
	end
	if q.send then -- 교관이 한 명씩 보내는 부탁: 여섯 줄을 한 번에(지난 것은 줄, 다음 것은 아직 모름)
		local cur = if d.on then todo[1] else { title = giver .. "에게 가 보기", state = "now" }
		todo = {}
		for _, x in MainQuests.SEND do
			local place = x.steps[1].title:gsub(" 만나기$", "")
			table.insert(todo, if x.index < q.index then { title = place .. " · " .. x.name, state = "done", key = x.id } elseif x == q then cur else { title = "?", state = "todo" })
		end
		done = q.num - 1
	end
	heading(main, q.name, if q.send then string.format("%d / %d", done, #MainQuests.SEND) elseif d.on then string.format("%d / %d", done, #q.steps) elseif st == "offer" then "새 임무" else string.format("Lv %d 에 열림", q.lv),
		string.format("%s   “%s”", MainQuestClient.giverName(), line.quote or ""))
	rows(main, todo)
	rewards(main, 94, q)
	hair(main, SIDE_X, 284, SIDE_W, 1, C.BRACKET, 0.6, 1)
	local after = MainQuests.list[q.index + 1]
	if after then
		label(main, 296, if after.lv <= 1 then "다음" else "Lv " .. after.lv .. " 에 열림")
		label(main, 320, after.unlock, 17, C.TEXT)
	else
		label(main, 296, "하드 던전까지")
		label(main, 320, string.format("10층 %d / %d", math.min(clears, Hard.REQ_CLEARS), Hard.REQ_CLEARS), 17, C.TEXT)
	end
	if st ~= "locked" then
		button(main, 390, "길 안내", function()
			guideTo("main")
		end)
	end
end

---------------------------------------------------------------- 오늘의 목표
local function dailyTab(main, W)
	local d = QuestPins.daily()
	if not d.goals or #d.goals == 0 then
		heading(main, "오늘의 목표", nil, "전직하면 열린다")
		return
	end
	local nums, list, done, nowAt = {}, {}, 0, nil
	for i, g in d.goals do
		if (g.prog or 0) >= g.need then
			done += 1
		elseif not nowAt then
			nowAt = i
		end
	end
	for i, g in d.goals do
		local fin = (g.prog or 0) >= g.need
		local key = "daily_" .. i
		table.insert(nums, { text = tostring(i), state = if fin then "done" elseif i == nowAt then "now" else "later" })
		table.insert(list, {
			title = Daily.title(g), key = key, state = if fin then "done" elseif i == nowAt then "now" else "todo",
			right = if fin then nil else string.format("%s / %s", comma(math.min(g.prog or 0, g.need)), comma(g.need)),
		})
	end
	numbers(main, W, nums)
	heading(main, "오늘의 목표", string.format("%d / %d", done, #d.goals), "매일 오전 6시에 새로 나온다 · " .. QuestPins.resetText())
	local y = rows(main, list)
	-- 왼쪽 안내 칸에 고정(안 끝난 것만)
	local gold, exp = Daily.reward(player:GetAttribute("Level") or 1)
	txt({ Position = UDim2.fromOffset(26, y + 14), Size = UDim2.fromOffset(440, 24), Text = string.format("하나 끝낼 때마다   %s 골드 · 경험치 %s", comma(gold), comma(exp)), TextSize = 14, TextColor3 = DARK, Parent = main })
	if nowAt then
		local key = "daily_" .. nowAt
		local on = QuestPins.has(key)
		local f = new("Frame", { Position = UDim2.fromOffset(26, 398), Size = UDim2.fromOffset(200, 28), BackgroundTransparency = 1, Parent = main })
		txt({ Size = UDim2.fromScale(1, 1), Text = if on then "화면 왼쪽에서 빼기" else "화면 왼쪽에 띄우기", TextSize = 14, TextColor3 = if on then C.GOLD else C.DIM, Parent = f })
		click(f, function()
			QuestPins.toggle(key)
		end)
	end
	-- 상자
	local got = d.bonus == true -- 상자를 받았나(가방으로) · d.box = 오늘 연 것
	local opened = got and d.box ~= nil
	label(main, 94, "셋을 다 끝내면")
	local t = label(main, 118, "오늘의 상자", 26, if opened then GREY else IVORY)
	new("ImageLabel", { Position = UDim2.fromOffset(SIDE_X + SIDE_W - 60, 94), Size = UDim2.fromOffset(60, 60), BackgroundTransparency = 1, Image = IconAssets.itemOf(if opened then "daily_box_open" else "daily_box") :: string, Parent = main })
	if opened then
		strike(t, 2, isFresh("box"))
		label(main, 176, "오늘 나온 것")
		local b = d.box or {}
		label(main, 200, b.text or "골드", 20, if (b.tier or 0) >= 2 then C.GOLD else IVORY)
		label(main, 240, "내일 또 하나", 15, DARK)
	elseif got then
		label(main, 176, "가방에 들어왔다")
		label(main, 200, "마을에서 가방을 열고", 17, C.TEXT)
		label(main, 226, "「열기」를 누르자", 17, C.TEXT)
	else
		for i, e in DailyBox.list do
			local ey = 166 + (i - 1) * 26
			local col = if e.tier >= 3 then C.GOLD elseif e.tier == 2 then IVORY elseif e.tier == 1 then C.TEXT else DARK
			txt({ Position = UDim2.fromOffset(SIDE_X, ey), Size = UDim2.fromOffset(160, 24), Text = e.name, TextSize = 13, TextColor3 = col, Parent = main })
			txt({ Position = UDim2.fromOffset(SIDE_X + SIDE_W - 70, ey), Size = UDim2.fromOffset(70, 24), Text = DailyBox.percent(e), TextSize = 13, TextColor3 = col, TextXAlignment = R, Parent = main })
		end
	end
end

---------------------------------------------------------------- 받은 의뢰
local function requestTab(main, W)
	local list = {}
	for _, q in RequestClient.list() do
		if q.state == "active" then
			table.insert(list, q)
		end
	end
	local at = nil
	for i, q in list do
		if q.id == selReq then
			at = i
		end
	end
	at = at or 1
	local nums = {}
	for i = 1, Requests.MAX do
		local q = list[i]
		table.insert(nums, { text = tostring(i), state = if q == nil then "later" elseif i == at then "now" else "todo" })
	end
	numbers(main, W, nums)
	if #list == 0 then
		heading(main, "받은 의뢰", "0 / " .. Requests.MAX, "교관이나 종족 스승 머리 위에 깃펜이 뜨면 말을 걸어 보자")
		label(main, 94, "30분마다 하나씩 들어온다")
		return
	end
	local rs = {}
	for i, q in list do
		local ready = RequestClient.ready(q)
		table.insert(rs, {
			title = Requests.title(q), state = if ready then "done" elseif i == at then "now" else "todo", hot = ready, key = "req_" .. q.id,
			right = if ready then "보고" else string.format("%s / %s", comma(math.min(RequestClient.have(q), q.need or 1)), comma(q.need or 1)),
			onClick = function()
				selReq = q.id
				dropAsk = nil
				render(true)
			end,
		})
	end
	local q = list[at]
	local giver = RequestClient.giverName(q.giver)
	heading(main, "받은 의뢰", string.format("%d / %d", #list, Requests.MAX), string.format("%s의 부탁 · %s", giver, RequestClient.leftText(q) or ""))
	rows(main, rs)
	rewards(main, 94, { exp = q.exp, gold = q.gold, soul = q.soul })
	local ready = RequestClient.ready(q)
	hair(main, SIDE_X, 284, SIDE_W, 1, C.BRACKET, 0.6, 1)
	label(main, 296, if ready then "다 됐다" else "보고할 곳")
	label(main, 320, giver .. (if ready then "에게 보고하자" else ""), 17, C.TEXT)
	local key = "req_" .. q.id
	button(main, 390, if ready then "길 안내" elseif QuestPins.has(key) then "화면 왼쪽에서 빼기" else "화면 왼쪽에 띄우기", function()
		if ready then
			if not QuestPins.has(key) then
				QuestPins.toggle(key)
				task.wait(0.4)
			end
			guideTo(key)
		else
			QuestPins.toggle(key)
		end
	end)
	local f = new("Frame", { Position = UDim2.fromOffset(26, 398), Size = UDim2.fromOffset(230, 28), BackgroundTransparency = 1, Parent = main })
	txt({ Size = UDim2.fromScale(1, 1), Text = if dropAsk == q.id then "한 번 더 누르면 포기" else "이 의뢰 포기", TextSize = 14, TextColor3 = if dropAsk == q.id then RED:Lerp(IVORY, 0.35) else DARK, Parent = f })
	click(f, function()
		if dropAsk == q.id then
			dropAsk = nil
			Remotes.RequestAction:FireServer("drop", q.id)
		else
			dropAsk = q.id
			render(true)
		end
	end)
end

---------------------------------------------------------------- 업적
local function achSet(): { [string]: boolean }
	local out = {}
	for id in string.gmatch(player:GetAttribute("Ach") or "", "[^,]+") do
		out[id] = true
	end
	return out
end

local function rewardText(a): string
	local parts = {}
	for sid, v in a.reward or {} do
		local s = Stats.list[sid]
		table.insert(parts, string.format("%s +%d", s and s.name or sid, v))
	end
	return table.concat(parts, " · ")
end

-- 못 이룬 것 = 검은 그림자 속 「?」 · 이룬 것 = 밝은 글씨 + 금빛 보상 · 막 이룬 것은 그림자가 걷히며 드러남
local function achTab(main, W)
	local has = achSet()
	local done = 0
	for _, id in Achievements.order do
		done += if has[id] then 1 else 0
	end
	txt({ Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(160, 60), Text = string.format('%d <font size="22" color="%s">/ %d</font>', done, DIM_HEX, #Achievements.order), TextSize = 52, FontFace = UIKit.FontHeavy, TextColor3 = IVORY, Parent = main })
	txt({ Position = UDim2.fromOffset(W - 330, 22), Size = UDim2.fromOffset(320, 30), Text = "이루면 능력치가 영원히 오른다", TextSize = 15, TextColor3 = C.DIM, TextXAlignment = R, Parent = main })
	hair(main, 10, 70, W - 10, 1, C.BRACKET, 0.4, 1)
	local sf = new("ScrollingFrame", { Name = "AchList", Position = UDim2.fromOffset(10, 78), Size = UDim2.fromOffset(W - 10, 358), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 4, ScrollBarImageColor3 = C.BRACKET, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = main })
	local colW, rowH = 350, 64
	local y, shownN = 0, 0
	for _, tier in Achievements.TIERS do
		local n = 0
		for _, id in tier.ids do
			n += if has[id] then 1 else 0
		end
		txt({ Position = UDim2.fromOffset(4, y + 4), Size = UDim2.fromOffset(200, 24), Text = string.format('%s  <font color="%s">%d / %d</font>', tier.name, DIM_HEX, n, #tier.ids), TextSize = 15, TextColor3 = C.GOLD, Parent = sf })
		hair(sf, 4, y + 32, colW * 2 - 10, 1, C.BRACKET, 0.6, 1)
		y += 40
		for i, id in tier.ids do
			local a = Achievements.list[id]
			local x, cy = ((i - 1) % 2) * (colW + 6), y + math.floor((i - 1) / 2) * rowH
			local cell = new("Frame", { Position = UDim2.fromOffset(x, cy), Size = UDim2.fromOffset(colW, rowH - 6), BackgroundTransparency = 1, Parent = sf })
			local fin = has[id] == true
			local reveal = fin and isFresh("ach_" .. id)
			local name, sub
			if fin then
				name = txt({ Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(colW - 12, 28), Text = a.text, TextSize = 16, TextColor3 = IVORY, TextTransparency = if reveal then 1 else 0, Parent = cell })
				sub = txt({ Position = UDim2.fromOffset(6, 31), Size = UDim2.fromOffset(colW - 12, 20), Text = rewardText(a), TextSize = 13, TextColor3 = C.GOLD, TextTransparency = if reveal then 1 else 0, Parent = cell })
			end
			if not fin or reveal then
				local shade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.25, BorderSizePixel = 0, Parent = cell })
				local fade = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(0.1, 0.2), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(0.9, 0.2), NumberSequenceKeypoint.new(1, 0.75) })
				new("UIGradient", { Transparency = fade, Parent = shade })
				local mark = txt({ Size = UDim2.fromScale(1, 1), Text = "?", TextSize = 30, FontFace = UIKit.FontHeavy, TextColor3 = rgb(62, 58, 54), TextXAlignment = MID, Parent = cell })
				if reveal and name and sub then
					local outlines = {}
					for _, t in { name, sub } do
						local o = t:FindFirstChild("TextOutline")
						if o then
							o.Transparency = 1
							table.insert(outlines, o)
						end
					end
					shownN += 1
					task.delay(0.4 + shownN * 0.35, function()
						if not cell.Parent then
							return
						end
						local slow = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
						local gold = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.GOLD, BackgroundTransparency = 0.55, BorderSizePixel = 0, Parent = cell })
						new("UIGradient", { Transparency = fade, Parent = gold })
						TweenService:Create(gold, TweenInfo.new(1.1), { BackgroundTransparency = 1 }):Play()
						TweenService:Create(shade, slow, { BackgroundTransparency = 1 }):Play()
						TweenService:Create(mark, slow, { TextTransparency = 1 }):Play()
						local mo = mark:FindFirstChild("TextOutline")
						if mo then
							TweenService:Create(mo, slow, { Transparency = 1 }):Play()
						end
						for _, t in { name, sub } do
							TweenService:Create(t, slow, { TextTransparency = 0 }):Play()
						end
						for _, o in outlines do
							TweenService:Create(o, slow, { Transparency = 0.15 }):Play()
						end
					end)
				end
			end
		end
		y += math.ceil(#tier.ids / 2) * rowH + 10
	end
end

---------------------------------------------------------------- 출석(12-23 사용자 확정 B 「일곱 칸 띠」)
local function attendState(): (number, boolean)
	local js = player:GetAttribute("Attend")
	local ok, t = pcall(HttpService.JSONDecode, HttpService, if type(js) == "string" then js else "")
	if ok and type(t) == "table" then
		return t.n or 0, t.ready == true
	end
	return 0, false
end

local function giftArt(parent, icon: string, cx: number, cy: number, s: number, dim: boolean)
	local pos = UDim2.fromOffset(cx - s / 2, cy - s / 2)
	local img
	if icon == "coin" then
		img = UIKit.coin(parent, pos, s)
	elseif icon == "gem" then
		img = UIKit.gem(parent, pos, s)
	elseif IconAssets.itemOf(icon) then
		img = new("ImageLabel", { Position = pos, Size = UDim2.fromOffset(s, s), BackgroundTransparency = 1, Image = IconAssets.itemOf(icon) :: string, Parent = parent })
	else
		img = UIKit.icon(parent, "equip", pos, s)
	end
	img.ImageTransparency = if dim then 0.72 else 0
end

local function attendTab(main, W)
	local n, ready = attendState()
	local today = if ready then n + 1 else nil
	local gifts = Attendance.gifts(player:GetAttribute("Level") or 1)
	local last = Attendance.DAYS
	local nowW, lastW = 160, 124
	local base = (W - (if today then nowW else 0) - (if today ~= last then lastW else 0)) / (last - (if today then 1 else 0) - (if today ~= last then 1 else 0))
	local x = 0
	for i, g in gifts do
		local now, past = i == today, i <= n
		local w = if now then nowW elseif i == last then lastW else base
		local cx = x + w / 2
		if now then
			hair(main, x, 0, w, 372, C.GOLD, 0.86, 1)
			new("Frame", { Position = UDim2.fromOffset(x + 8, 0), Size = UDim2.fromOffset(w - 16, 2), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = main })
		end
		local col = if now then IVORY elseif past then GREY elseif i == last then C.GOLD else C.DIM
		txt({ Position = UDim2.fromOffset(x, 18), Size = UDim2.fromOffset(w, 60), Text = tostring(i), TextSize = if now then 48 else 24, FontFace = UIKit.FontHeavy, TextColor3 = if now or past or i == last then col else DARK, TextXAlignment = MID, Parent = main })
		giftArt(main, g.icon, cx, 160, if now then 96 elseif i == last then 76 else 56, past)
		txt({ Position = UDim2.fromOffset(x + 3, 236), Size = UDim2.fromOffset(w - 6, 60), Text = g.name, TextSize = if now then 18 else 14, TextWrapped = true, TextColor3 = col, TextXAlignment = MID, TextYAlignment = Enum.TextYAlignment.Top, Parent = main })
		if past then
			ink(main, UDim2.fromOffset(cx - 52, 134), 104, 50, SLASH, isFresh("attend_" .. i))
			txt({ Position = UDim2.fromOffset(x, 312), Size = UDim2.fromOffset(w, 30), Text = "받음", TextSize = 13, TextColor3 = DARK, TextXAlignment = MID, Parent = main })
		elseif now then
			button(main, 312, "받기", function()
				Remotes.DailyAction:FireServer("attend")
			end, true, x + 18, w - 36)
		end
		x += w
		if i < last then
			hair(main, x, 34, 1, 300, C.BRACKET, 0.7, 1)
		end
	end
	hair(main, 0, 388, W, 1, C.BRACKET, 0.6, 1)
	txt({ Position = UDim2.fromOffset(4, 398), Size = UDim2.fromOffset(420, 26), Text = "하루 빠져도 이어진다 · 7일을 채우면 다시 처음부터", TextSize = 14, TextColor3 = C.DIM, Parent = main })
	if not ready then
		txt({ Position = UDim2.fromOffset(W - 304, 398), Size = UDim2.fromOffset(300, 26), Text = "다음 선물 " .. QuestPins.resetText(), TextSize = 14, TextColor3 = C.DIM, TextXAlignment = R, Parent = main })
	end
end

---------------------------------------------------------------- 틀
local TABS = {
	{ "main", "메인 퀘스트", mainTab },
	{ "daily", "오늘의 목표", dailyTab },
	{ "attend", "출석", attendTab },
	{ "req", "받은 의뢰", requestTab },
	{ "ach", "업적", achTab },
}

-- 왼쪽 탭의 작은 글
local function tabNote(id: string): (string, boolean)
	if id == "main" then
		local q, st = MainQuestClient.current(), MainQuestClient.state()
		if not q then
			return if st == "end" then "모두 마침" else "초보자 퀘스트 중", false
		elseif st == "offer" then
			return "새 임무", true
		elseif st == "ready" then
			return "보고할 것이 있다", true
		elseif st == "locked" then
			return "Lv " .. q.lv .. " 에 열림", false
		end
		local done = 0
		for _, s in q.steps do
			if not s.report and MainQuests.stepProg(MainQuestClient.data().prog, s) >= s.need then
				done += 1
			end
		end
		if q.send then
			return string.format("%d / %d", q.num - 1, #MainQuests.SEND), false
		end
		return (if q.num then "" else "Lv " .. q.lv .. " · ") .. string.format("%d / %d", done, #q.steps), false
	elseif id == "daily" then
		local d = QuestPins.daily()
		local done = 0
		for _, g in d.goals or {} do
			if (g.prog or 0) >= g.need then
				done += 1
			end
		end
		local n = #(d.goals or {})
		return string.format("%d / %d", done, n), false
	elseif id == "attend" then
		local n, ready = attendState()
		return if ready then "오늘 받을 것이 있다" else string.format("%d일째 받음", n), ready
	elseif id == "req" then
		local n, ready = 0, false
		for _, q in RequestClient.list() do
			if q.state == "active" then
				n += 1
				ready = ready or RequestClient.ready(q)
			end
		end
		return if ready then "보고할 것이 있다" else tostring(n), ready
	end
	local n = 0
	for _ in achSet() do
		n += 1
	end
	return string.format("%d / %d", n, #Achievements.order), false
end

local function signature(): string
	local parts = { tab or "", selReq or "", dropAsk or "", QuestPins.resetText(), table.concat(QuestPins.list(), ",") }
	for _, a in { "MainQuest", "Daily", "Requests", "Ach", "Attend", "Level", "Job" } do
		table.insert(parts, tostring(player:GetAttribute(a)))
	end
	for _, q in RequestClient.list() do
		table.insert(parts, tostring(RequestClient.have(q)) .. (RequestClient.leftText(q) or ""))
	end
	return table.concat(parts, "|")
end

render = function(force: boolean?)
	if not win then
		return
	end
	local sig = signature()
	if sig == lastSig and not force then
		return -- 바뀐 게 없으면 다시 그리지 않음(붉은 줄 긋는 중에 끊기지 않게)
	end
	lastSig = sig
	for _, c in win.body:GetChildren() do
		c:Destroy()
	end
	waitN = 0
	freshNow = MainQuestClient.fresh()
	local body = win.body
	for i, t in TABS do
		local y = (i - 1) * 62 + 4
		local on = tab == t[1]
		local f = new("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(166, 54), BackgroundTransparency = 1, Parent = body })
		if on then
			hair(f, 0, 0, 166, 54, C.GOLD, 0.88, 1)
			new("Frame", { Position = UDim2.fromOffset(0, 8), Size = UDim2.fromOffset(2, 38), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = f })
		end
		local note, hot = tabNote(t[1])
		txt({ Position = UDim2.fromOffset(16, 5), Size = UDim2.fromOffset(146, 26), Text = t[2], TextSize = 18, TextColor3 = if on then IVORY else C.DIM, Parent = f })
		txt({ Position = UDim2.fromOffset(16, 29), Size = UDim2.fromOffset(146, 18), Text = note, TextSize = 13, TextColor3 = if on or hot then C.GOLD else DARK, Parent = f })
		click(f, function()
			tab = t[1]
			dropAsk = nil
			render(true)
		end, true)
	end
	hair(body, 172, 0, 1, 440, C.BRACKET, 0.55, 1)
	local W = WIN_W - 36 - 190
	local main = new("Frame", { Position = UDim2.fromOffset(190, 0), Size = UDim2.fromOffset(W, 440), BackgroundTransparency = 1, Parent = body })
	for _, t in TABS do
		if t[1] == tab then
			t[3](main, W)
		end
	end
	-- 이 탭에서 본 것은 서버에서 지움
	local seen = {}
	for k in freshNow do
		local home = if string.sub(k, 1, 6) == "daily_" then "daily" elseif string.sub(k, 1, 4) == "ach_" then "ach" elseif string.sub(k, 1, 7) == "attend_" then "attend" else "main"
		if tab == home then
			table.insert(seen, k)
		end
	end
	MainQuestClient.seen(seen)
end

-- 오른쪽 메뉴 「퀘스트」에 점을 띄울 일이 있나: 출석 · 상자 · 보고할 것
function QuestWindow.hot(): boolean
	for _, t in TABS do
		if select(2, tabNote(t[1])) then
			return true
		end
	end
	return false
end

function QuestWindow.open(camera, onClose)
	lastSig = nil
	if select(2, attendState()) and not attendShown then -- 그날 처음 열면 출석부터
		attendShown = true
		tab = "attend"
	elseif not tab then
		tab = if MainQuestClient.state() == "none" then "daily" else "main"
	end
	win = Window.open({ name = "QuestWindow", title = "퀘스트", W = WIN_W, H = 520, camera = camera, onClose = function()
		win = nil
		dropAsk = nil
		if onClose then
			onClose()
		end
	end })
	win.setSub("")
	local tex = win.panel:FindFirstChild("Texture")
	if tex then
		tex.ImageTransparency = 0.95 -- 상자가 없으니 바탕 무늬는 더 옅게
	end
	local queued = false
	table.insert(win.conns, QuestPins.changed.Event:Connect(function()
		if queued then
			return
		end
		queued = true
		task.defer(function()
			queued = false
			render()
		end)
	end))
	render()
	win.show()
end

---------------------------------------------------------------- 출석 창만 화면 가운데(12-23 피드백 3차: 초보자 퀘스트를 마치면, 그다음부터는 그날 처음 들어왔을 때)
function QuestWindow.attendReady(): boolean
	return select(2, attendState())
end

function QuestWindow.openAttend(camera, onClose)
	attendShown = true
	local W = WIN_W - 36 - 190
	local mine
	mine = Window.open({ name = "AttendWindow", title = "출석 선물", W = W + 36, H = 516, camera = camera, onClose = onClose })
	mine.setSub("")
	local function draw()
		for _, c in mine.body:GetChildren() do
			c:Destroy()
		end
		waitN = 0
		freshNow = MainQuestClient.fresh()
		attendTab(mine.body, W)
		local seen = {}
		for k in freshNow do
			if string.sub(k, 1, 7) == "attend_" then
				table.insert(seen, k)
			end
		end
		MainQuestClient.seen(seen)
	end
	local was = select(2, attendState())
	table.insert(mine.conns, player:GetAttributeChangedSignal("Attend"):Connect(function()
		task.defer(function()
			if not mine.gui.Parent then
				return
			end
			draw()
			if was and not select(2, attendState()) then -- 받았다: 줄 긋는 걸 보여 주고 닫음
				was = false
				task.delay(2.2, function()
					if mine.gui.Parent and Window.currentName() == "AttendWindow" then
						mine.close()
					end
				end)
			end
		end)
	end))
	draw()
	mine.show()
end

return QuestWindow
