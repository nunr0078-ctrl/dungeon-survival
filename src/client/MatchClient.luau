-- 던전 매칭 창(12-23 피드백 3차): 포탈 앞 발판에 올라서면 뜨고, 내려오면 사라진다(플레이어 속성 OnPad)
--   · 일반/하드 고르기 · 함께 갈 사람(파티원이 발판 위에 있는지) · 「랜덤 매칭」(모든 마을, 최대 5초) · 「우리끼리」(혼자면 혼자)
--   · 기다리는 동안: 남은 초 · 모인 탐험가 수 · 취소(발판에서 내려와도 취소)
--   · 발판 룬은 평소 숨 쉬듯 은은하게, 기다리는 동안 밝고 빠르게
--   서버: MatchService
-- 12-23 밤 2판: 첫 판(칸 안의 칸 · 파랑/빨강 칠 · 금 그라데이션 단추)은 사용자 「지금 거 다 별로야, UI 통일성을 위해 전에 것들 참고하면서 다시」
--   → 확정된 퀘스트 창 A1 의 규칙 그대로: 칸·색칠·막대 없음, 구분은 글자 크기와 끝이 사라지는 가는 선, 강조색은 금 하나, 단추는 가는 테두리
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Hard = require(ReplicatedStorage.Shared.Config.Hard)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local Window = require(script.Parent.Window)

local new, C = UIKit.new, UIKit.C
local L, R, MID = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local rgb = Color3.fromRGB
local IVORY, GREY, DARK = rgb(238, 232, 220), rgb(118, 114, 107), rgb(92, 88, 82)
local MAX_PARTY = 4

local MatchClient = {}
MatchClient.LAYOUT = "A" -- A 퀘스트 창과 같은 뼈대(탭 + 층 숫자 줄) · B 던전 이름 둘을 크게 · C 오른쪽 세로 판(포탈이 보임)

local player = Players.LocalPlayer
local party = { members = {}, leader = nil }
local mode = "normal"
local wait_: any = nil -- 기다리는 중이면 { mode, how, close, n, max, ids }
local asked = false -- 안 온 파티원이 있을 때 한 번 되물었나
local win: any = nil -- 열려 있는 창(A·B = Window, C = 옆 판)
local closing = false -- 발판에서 내려와 닫는 중(사용자가 닫은 것과 구별)
local dismissed = false -- 사용자가 닫음 → 발판에서 내려왔다 다시 올라오면 다시 뜸
local render: () -> ()

local function jobName(id: string?): string
	local j = Jobs.list[id or ""]
	return j and j.name or "무직"
end

local function hardState(): (boolean, number, number)
	local lv = player:GetAttribute("Level") or 1
	local clears = player:GetAttribute("Clears") or 0
	return lv >= Hard.REQ_LEVEL and clears >= Hard.REQ_CLEARS, lv, clears
end

-- 함께 갈 사람들: { name, lv, job, me, here, on, leader }
local function people()
	local out = {}
	if #party.members == 0 then
		table.insert(out, { name = player.DisplayName, lv = player:GetAttribute("Level") or 1, job = player:GetAttribute("Job"), me = true, here = true, on = true })
		return out
	end
	for _, m in party.members do
		local p = Players:GetPlayerByUserId(m.id)
		table.insert(out, {
			name = if p then p.DisplayName else m.name, lv = if p then p:GetAttribute("Level") or m.level else m.level, job = if p then p:GetAttribute("Job") else m.job,
			me = m.id == player.UserId, here = p ~= nil, on = p ~= nil and p:GetAttribute("OnPad") == true, leader = m.id == party.leader,
		})
	end
	return out
end

local function amLeader(): boolean
	return #party.members == 0 or party.leader == player.UserId
end

---------------------------------------------------------------- 그리는 도구(퀘스트 창 A1 과 같은 말투)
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
	if mid then
		table.insert(ks, NumberSequenceKeypoint.new(math.clamp(mid, 0.01, 0.99), 0))
	end
	table.insert(ks, NumberSequenceKeypoint.new(1, b or 1))
	new("UIGradient", { Rotation = if h > w then 90 else 0, Transparency = NumberSequence.new(ks), Parent = f })
	return f
end

local function click(parent, onClick, noHover: boolean?)
	local b = new("TextButton", { Name = "Hit", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 9, Parent = parent })
	if not noHover then
		UIKit.hover(parent, b)
	end
	b.Activated:Connect(onClick)
	return b
end

local function button(parent, x: number, y: number, w: number, text: string, note: string?, strong: boolean, onClick)
	local f = new("Frame", { Name = "Btn_" .. text, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 44), BackgroundColor3 = C.GOLD, BackgroundTransparency = if strong then 0.82 else 0.93, BorderSizePixel = 0, Parent = parent })
	new("UIStroke", { Color = if strong then C.GOLD else C.BRACKET, Thickness = 1, Transparency = 0.25, Parent = f })
	txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = 18, TextColor3 = if strong then C.GOLD else IVORY, TextXAlignment = MID, Parent = f })
	if note then
		txt({ Position = UDim2.fromOffset(x, y + 47), Size = UDim2.fromOffset(w, 18), Text = note, TextSize = 13, TextColor3 = C.DIM, TextXAlignment = MID, Parent = parent })
	end
	click(f, onClick)
	return f
end

-- 고르는 줄(왼쪽 탭과 같은 모양): 고른 것만 금빛 띠
local function choice(parent, id: string, x: number, y: number, w: number, h: number, name: string, note: string)
	local on = mode == id
	local f = new("Frame", { Name = "Mode_" .. id, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Parent = parent })
	if on then
		hair(f, 0, 0, w, h, C.GOLD, 0.88, 1)
		new("Frame", { Position = UDim2.fromOffset(0, 8), Size = UDim2.fromOffset(2, h - 16), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = f })
	end
	txt({ Position = UDim2.fromOffset(16, 5), Size = UDim2.fromOffset(w - 20, 26), Text = name, TextSize = 18, TextColor3 = if on then IVORY else C.DIM, Parent = f })
	txt({ Position = UDim2.fromOffset(16, 29), Size = UDim2.fromOffset(w - 20, 18), Text = note, TextSize = 13, TextColor3 = if on then C.GOLD else DARK, Parent = f })
	click(f, function()
		if not wait_ and mode ~= id then
			mode = id
			asked = false
			render()
		end
	end, true)
end

-- 사람 줄(빈자리는 어두운 글씨로만)
local function peopleRows(parent, x: number, y: number, w: number, rowH: number, slots: number)
	local ps = people()
	for i = 1, math.max(slots, #ps) do
		local p = ps[i]
		local yy = y + (i - 1) * rowH
		if p then
			txt({ Position = UDim2.fromOffset(x, yy), Size = UDim2.fromOffset(w - 90, rowH), TextSize = if p.on then 20 else 17, TextColor3 = if p.on then IVORY else C.DIM, TextTruncate = Enum.TextTruncate.AtEnd, Parent = parent,
				Text = string.format('%s  <font size="14" color="#A09A8E">Lv %d %s%s</font>', p.name, p.lv or 1, jobName(p.job), if p.leader then " · 파티장" else "") })
			txt({ Position = UDim2.fromOffset(x + w - 90, yy), Size = UDim2.fromOffset(90, rowH), TextSize = 15, TextXAlignment = R, TextColor3 = if p.on then C.GOLD elseif p.here then C.DIM else DARK, Parent = parent,
				Text = if p.on then "준비" elseif p.here then "오는 중" else "다른 곳" })
		else
			txt({ Position = UDim2.fromOffset(x, yy), Size = UDim2.fromOffset(w, rowH), Text = "빈자리", TextSize = 15, TextColor3 = DARK, Parent = parent })
		end
	end
end

-- 하드가 잠겼을 때: 퀘스트 창의 할 일 줄처럼
local function lockRows(parent, x: number, y: number, w: number)
	local _, lv, clears = hardState()
	for i, s in { { "레벨 " .. Hard.REQ_LEVEL, math.min(lv, Hard.REQ_LEVEL), Hard.REQ_LEVEL }, { "10층 심연 깨기", math.min(clears, Hard.REQ_CLEARS), Hard.REQ_CLEARS } } do
		local fin = s[2] >= s[3]
		local yy = y + (i - 1) * 46
		txt({ Position = UDim2.fromOffset(x, yy), Size = UDim2.fromOffset(w - 90, 46), Text = s[1], TextSize = 20, TextColor3 = if fin then GREY else IVORY, Parent = parent })
		txt({ Position = UDim2.fromOffset(x + w - 90, yy), Size = UDim2.fromOffset(90, 46), Text = string.format("%d / %d", s[2], s[3]), TextSize = 17, TextXAlignment = R, TextColor3 = if fin then GREY else C.GOLD, Parent = parent })
	end
end

local function begin(how: string)
	if not asked then
		for _, p in people() do
			if p.here and not p.on then
				asked = true
				render()
				return
			end
		end
	end
	asked = false
	Remotes.MatchAction:FireServer("start", mode, how)
end
local function cancel()
	Remotes.MatchAction:FireServer("cancel")
end

local live: any = nil -- 기다리는 동안 매 프레임 바뀌는 글자·선
local function randomNote(): string
	return if asked then "아직 안 온 사람은 두고 간다" else "다른 탐험가와 함께 · 최대 5초"
end
local function selfText(): string
	return if #party.members > 1 then "우리끼리" else "혼자 들어가기"
end
local function selfNote(): string
	return if asked then "아직 안 온 사람은 두고 간다" elseif #party.members > 1 then "파티원만 바로" else "바로 들어간다"
end
local function waitTitle(): string
	return if wait_.how == "random" then "함께 갈 탐험가를 찾는 중" else "곧 들어간다"
end

---------------------------------------------------------------- A: 퀘스트 창 A1 과 같은 뼈대(탭 · 위 숫자 줄 = 층 · 왼쪽 사람 · 오른쪽 입장)
local SIDE_X, SIDE_W = 516, 214
local function floorNumbers(main, W: number)
	local best = math.clamp(player:GetAttribute("MaxFloor") or 0, 0, 10)
	local now = math.max(best, 1)
	local x0 = 10
	local step = (W - 138) / 9
	local nowX = x0 + 58 + (now - 1) * step
	for i = 1, 10 do
		local x = x0 + 58 + (i - 1) * step
		local big = i == now
		txt({ Position = UDim2.fromOffset(x - 40, if big then 0 else 10), Size = UDim2.fromOffset(80, if big then 60 else 50), Text = tostring(i), TextSize = if big then 50 else 22, FontFace = UIKit.FontHeavy,
			TextColor3 = if big then IVORY elseif i < now then GREY else DARK, TextXAlignment = MID, Parent = main })
	end
	txt({ Position = UDim2.fromOffset(nowX + (if now >= 10 then 32 else 19), 31), Size = UDim2.fromOffset(24, 20), Text = "층", TextSize = 14, TextColor3 = C.GOLD, Parent = main })
	hair(main, x0, 70, W - 10, 1, C.BRACKET, 0.85, 0.9, (nowX - x0) / (W - 10))
end
local function sideLabel(main, y: number, text: string, size: number?, col: Color3?, heavy: boolean?)
	return txt({ Position = UDim2.fromOffset(SIDE_X, y), Size = UDim2.fromOffset(SIDE_W + 8, (size or 15) + 12), Text = text, TextSize = size or 15, TextColor3 = col or C.DIM, FontFace = if heavy then UIKit.FontHeavy else nil, Parent = main })
end
local function drawA(body)
	local open = hardState()
	choice(body, "normal", 0, 4, 166, 54, "일반 던전", "1층 ~ 10층")
	choice(body, "hard", 0, 66, 166, 54, "하드 던전", if open then "열림" else "잠김")
	hair(body, 172, 0, 1, 440, C.BRACKET, 0.55, 1)
	local W = 960 - 36 - 190
	local main = new("Frame", { Position = UDim2.fromOffset(190, 0), Size = UDim2.fromOffset(W, 440), BackgroundTransparency = 1, Parent = body })
	floorNumbers(main, W)
	local hard = mode == "hard"
	local locked = hard and not open
	local best = player:GetAttribute("MaxFloor") or 0
	txt({ Position = UDim2.fromOffset(10, 88), Size = UDim2.fromOffset(320, 38), Text = if hard then "하드 던전" else "일반 던전", TextSize = 28, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, Parent = main })
	txt({ Position = UDim2.fromOffset(290, 92), Size = UDim2.fromOffset(182, 32), Text = if locked then "" else string.format("%d / %d", #people(), MAX_PARTY), TextSize = 18, TextColor3 = C.DIM, TextXAlignment = R, Parent = main })
	txt({ Position = UDim2.fromOffset(10, 126), Size = UDim2.fromOffset(480, 24), TextSize = 15, TextColor3 = C.DIM, Parent = main,
		Text = if hard then "몬스터가 한 단계 세고, 탐험가끼리도 싸울 수 있다" elseif best > 0 then string.format("가장 깊이 간 곳 %d층 · 늘 1층 수정동굴부터 시작한다", best) else "1층 수정동굴부터 시작한다" })
	hair(main, SIDE_X - 22, 96, 1, 330, C.BRACKET, 0.55, 1)
	if locked then
		lockRows(main, 26, 172, 446)
		sideLabel(main, 94, "하드 던전")
		sideLabel(main, 120, "잠김", 26, IVORY)
		return
	end
	peopleRows(main, 26, 172, 446, 46, MAX_PARTY)
	if #party.members == 0 then
		txt({ Position = UDim2.fromOffset(26, 376), Size = UDim2.fromOffset(446, 24), Text = "파티(P)를 맺고 오면 다 같이 들어간다", TextSize = 14, TextColor3 = C.DIM, Parent = main })
	end
	if wait_ then
		sideLabel(main, 94, waitTitle(), 15, C.GOLD)
		local n = txt({ Position = UDim2.fromOffset(SIDE_X - 2, 122), Size = UDim2.fromOffset(SIDE_W, 78), Text = "", TextSize = 72, FontFace = UIKit.FontHeavy, TextColor3 = IVORY, Parent = main })
		local line = hair(main, SIDE_X, 214, SIDE_W, 2, C.GOLD, 0, 0.6)
		local sub = sideLabel(main, 228, "", 17, C.TEXT)
		live = { n = n, sub = sub, line = line, w = SIDE_W }
		button(main, SIDE_X, 356, SIDE_W, "취소", "발판에서 내려와도 취소된다", false, cancel)
		return
	end
	sideLabel(main, 94, "한 판")
	sideLabel(main, 120, "최대 1시간", 22, IVORY)
	sideLabel(main, 156, "쓰러지면 주운 것을 떨어뜨린다", 14)
	if not amLeader() then
		hair(main, SIDE_X, 284, SIDE_W, 1, C.BRACKET, 0.6, 1)
		sideLabel(main, 298, "파티장이 시작하면", 17, IVORY)
		sideLabel(main, 324, "함께 들어간다", 17, IVORY)
		return
	end
	button(main, SIDE_X, 276, SIDE_W, "랜덤 매칭", randomNote(), true, function()
		begin("random")
	end)
	button(main, SIDE_X, 356, SIDE_W, selfText(), selfNote(), false, function()
		begin("party")
	end)
end

---------------------------------------------------------------- B: 던전 이름 둘을 크게(고른 쪽이 커지고 가는 선이 그쪽에서 빛남)
local function drawB(body)
	local W = 724
	local open = hardState()
	for i, m in { { "normal", "일반 던전", "1층 ~ 10층 · 최대 1시간" }, { "hard", "하드 던전", if open then "더 센 몬스터 · 탐험가끼리도 싸운다" else "잠김" } } do
		local on = mode == m[1]
		local f = new("Frame", { Name = "Mode_" .. m[1], Position = UDim2.fromOffset((i - 1) * W / 2, 0), Size = UDim2.fromOffset(W / 2, 92), BackgroundTransparency = 1, Parent = body })
		txt({ Position = UDim2.fromOffset(0, if on then 2 else 12), Size = UDim2.new(1, 0, 0, if on then 54 else 44), Text = m[2], TextSize = if on then 42 else 24, FontFace = UIKit.FontHeavy, TextColor3 = if on then IVORY else DARK, TextXAlignment = MID, Parent = f })
		txt({ Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 22), Text = m[3], TextSize = 14, TextColor3 = if on then C.GOLD else DARK, TextXAlignment = MID, Parent = f })
		click(f, function()
			if not wait_ and mode ~= m[1] then
				mode = m[1]
				asked = false
				render()
			end
		end, true)
	end
	hair(body, 0, 92, W, 1, C.BRACKET, 0.95, 0.95, if mode == "hard" then 0.75 else 0.25)
	if mode == "hard" and not open then
		txt({ Position = UDim2.fromOffset(120, 116), Size = UDim2.fromOffset(484, 24), Text = "들어가려면", TextSize = 15, TextColor3 = C.DIM, Parent = body })
		lockRows(body, 120, 144, 484)
		return
	end
	if wait_ then
		txt({ Position = UDim2.fromOffset(0, 120), Size = UDim2.fromOffset(W, 24), Text = waitTitle(), TextSize = 17, TextColor3 = C.GOLD, TextXAlignment = MID, Parent = body })
		local n = txt({ Position = UDim2.fromOffset(0, 146), Size = UDim2.fromOffset(W, 96), Text = "", TextSize = 88, FontFace = UIKit.FontHeavy, TextColor3 = IVORY, TextXAlignment = MID, Parent = body })
		local line = hair(body, W / 2 - 130, 254, 260, 2, C.GOLD, 0, 0.6)
		local sub = txt({ Position = UDim2.fromOffset(0, 264), Size = UDim2.fromOffset(W, 26), Text = "", TextSize = 17, TextXAlignment = MID, Parent = body })
		live = { n = n, sub = sub, line = line, w = 260 }
		button(body, W / 2 - 130, 322, 260, "취소", "발판에서 내려와도 취소된다", false, cancel)
		return
	end
	txt({ Position = UDim2.fromOffset(120, 108), Size = UDim2.fromOffset(300, 24), Text = "함께 갈 사람", TextSize = 15, TextColor3 = C.DIM, Parent = body })
	txt({ Position = UDim2.fromOffset(404, 108), Size = UDim2.fromOffset(200, 24), Text = string.format("%d / %d", #people(), MAX_PARTY), TextSize = 15, TextColor3 = C.DIM, TextXAlignment = R, Parent = body })
	peopleRows(body, 120, 136, 484, 40, MAX_PARTY)
	if not amLeader() then
		txt({ Position = UDim2.fromOffset(0, 326), Size = UDim2.fromOffset(W, 30), Text = "파티장이 시작하면 함께 들어간다", TextSize = 18, TextColor3 = IVORY, TextXAlignment = MID, Parent = body })
		return
	end
	button(body, 100, 318, 254, "랜덤 매칭", randomNote(), true, function()
		begin("random")
	end)
	button(body, 370, 318, 254, selfText(), selfNote(), false, function()
		begin("party")
	end)
end

---------------------------------------------------------------- C: 오른쪽 세로 판(화면을 어둡게 하지 않아 포탈이 보임)
local function drawC(body)
	local W = 312
	local open = hardState()
	choice(body, "normal", 0, 0, W, 54, "일반 던전", "1층 ~ 10층 · 최대 1시간")
	choice(body, "hard", 0, 56, W, 54, "하드 던전", if open then "더 센 몬스터 · 탐험가끼리도 싸운다" else "잠김")
	hair(body, 0, 122, W, 1, C.BRACKET, 0.4, 1)
	if mode == "hard" and not open then
		lockRows(body, 16, 136, W - 16)
		return
	end
	txt({ Position = UDim2.fromOffset(16, 132), Size = UDim2.fromOffset(200, 22), Text = "함께 갈 사람", TextSize = 14, TextColor3 = C.DIM, Parent = body })
	txt({ Position = UDim2.fromOffset(W - 100, 132), Size = UDim2.fromOffset(100, 22), Text = string.format("%d / %d", #people(), MAX_PARTY), TextSize = 14, TextColor3 = C.DIM, TextXAlignment = R, Parent = body })
	peopleRows(body, 16, 156, W - 16, 35, MAX_PARTY)
	hair(body, 0, 306, W, 1, C.BRACKET, 0.4, 1)
	if wait_ then
		local n = txt({ Position = UDim2.fromOffset(16, 308), Size = UDim2.fromOffset(60, 60), Text = "", TextSize = 52, FontFace = UIKit.FontHeavy, TextColor3 = IVORY, Parent = body })
		txt({ Position = UDim2.fromOffset(72, 314), Size = UDim2.fromOffset(W - 72, 22), Text = waitTitle(), TextSize = 16, TextColor3 = C.GOLD, Parent = body })
		local sub = txt({ Position = UDim2.fromOffset(72, 337), Size = UDim2.fromOffset(W - 72, 22), Text = "", TextSize = 15, Parent = body })
		local line = hair(body, 16, 368, W - 16, 2, C.GOLD, 0, 0.6)
		live = { n = n, sub = sub, line = line, w = W - 16 }
		button(body, 0, 378, W, "취소", nil, false, cancel)
		return
	end
	if not amLeader() then
		txt({ Position = UDim2.fromOffset(16, 326), Size = UDim2.fromOffset(W - 16, 30), Text = "파티장이 시작하면 함께 들어간다", TextSize = 17, TextColor3 = IVORY, Parent = body })
		return
	end
	button(body, 0, 326, 152, "랜덤 매칭", if asked then "그냥 출발" else "최대 5초", true, function()
		begin("random")
	end)
	button(body, 160, 326, 152, selfText(), if asked then "그냥 출발" else "바로 출발", false, function()
		begin("party")
	end)
end

-- C 는 가운데 창(Window)이 아니라 옆 판이라 직접 만든다 — 돌판·제목 띠·글꼴은 같은 것
local function sidePanel(W: number, H: number, title: string, onClose)
	local gui = new("ScreenGui", { Name = "MatchGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 18, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui") })
	local group = UIKit.fadeGroup({ Size = UDim2.fromScale(1, 1), Parent = gui })
	local panel = UIKit.panel({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -172, 0.5, 12), Size = UDim2.fromOffset(W, H), BackgroundTransparency = 0.04, Active = true, Parent = group })
	UIKit.texture(panel)
	UIKit.header(panel, title, 46, 25)
	local vs = Workspace.CurrentCamera.ViewportSize
	new("UIScale", { Scale = math.min(1, (vs.Y - 40) / H), Parent = panel })
	local body = new("Frame", { Name = "Body", Position = UDim2.fromOffset(18, 62), Size = UDim2.new(1, -36, 1, -80), BackgroundTransparency = 1, ZIndex = panel.ZIndex + 1, Parent = panel })
	ShoulderCamera.pushUI()
	local done = false
	return {
		gui = gui, body = body, panel = panel,
		show = function()
			UIKit.fadeIn(group)
		end,
		close = function()
			if done then
				return
			end
			done = true
			ShoulderCamera.popUI()
			UIKit.fadeOut(group, function()
				gui:Destroy()
			end)
			onClose()
		end,
	}
end

local LAYOUTS = {
	A = { W = 960, H = 520, draw = drawA },
	B = { W = 760, H = 480, draw = drawB },
	C = { W = 348, H = 502, draw = drawC, side = true },
}

render = function()
	if not win then
		return
	end
	if wait_ then
		mode = wait_.mode
	end
	live = nil
	for _, c in win.body:GetChildren() do
		c:Destroy()
	end
	LAYOUTS[MatchClient.LAYOUT].draw(win.body)
end

---------------------------------------------------------------- 켜고 끄기
local function hide()
	if win then
		closing = true
		win.close()
		closing = false
	end
end

local function show()
	if win or dismissed or Window.isOpen() then
		return
	end
	asked = false
	local lay = LAYOUTS[MatchClient.LAYOUT]
	local function onClose()
		win = nil
		live = nil
		if not closing then -- 닫기를 눌렀다: 기다리던 것도 그만, 발판에서 내려왔다 와야 다시 뜸
			dismissed = true
			if wait_ then
				cancel()
			end
			task.defer(function() -- 파티 창 같은 다른 창을 열어서 닫힌 것이면, 그 창을 닫았을 때 다시 뜬다
				if Window.isOpen() then
					dismissed = false
				end
			end)
		end
	end
	local w
	if lay.side then
		w = sidePanel(lay.W, lay.H, "던전 입구", onClose)
	else
		w = Window.open({ name = "MatchWindow", title = "던전 입구", W = lay.W, H = lay.H, camera = ShoulderCamera, onClose = function()
			if win == nil or win == w then
				onClose()
			end
		end })
		w.setSub("")
	end
	win = w
	local tex = w.panel:FindFirstChild("Texture")
	if tex then
		tex.ImageTransparency = 0.95
	end
	render()
	w.show()
end

local function refresh()
	local pg = player:FindFirstChild("PlayerGui")
	local early = pg and (pg:FindFirstChild("TitleScreen") or pg:FindFirstChild("LoadingScreen"))
	if not player:GetAttribute("OnPad") then
		dismissed = false
		hide()
	elseif (player:GetAttribute("Job") or "") ~= "" and not early then
		show()
	end
end

function MatchClient.setLayout(l: string) -- 시안 비교용
	hide()
	MatchClient.LAYOUT = l
	dismissed = false
	show()
end
function MatchClient.preview(o) -- 시안 비교용(혼자 시험할 때 파티·기다림 모습)
	if o.party then
		party = o.party
	end
	wait_ = o.wait
	if o.mode then
		mode = o.mode
	end
	render()
end

---------------------------------------------------------------- 발판 룬 빛
local function padGlow()
	local plaza = Workspace:WaitForChild("Plaza", 60)
	local pad = plaza and plaza:WaitForChild("MatchPad", 60)
	if not pad then
		return
	end
	local k = 0 -- 0 평소 · 1 기다리는 중
	RunService.Heartbeat:Connect(function(dt)
		local glow = pad:FindFirstChild("Glow") :: BasePart?
		if not glow then
			return
		end
		local want = if wait_ then 1 elseif player:GetAttribute("OnPad") then 0.45 else 0
		k += (want - k) * math.min(1, dt * 5)
		local t = os.clock()
		local breath = 0.5 + 0.5 * math.sin(t * (1.5 + (if wait_ then 5 else 0)))
		glow.Transparency = math.clamp(0.42 - 0.3 * k - 0.14 * breath, 0, 1)
		local light = glow:FindFirstChildOfClass("PointLight")
		if light then
			light.Brightness = 0.7 + 0.35 * breath + 1.6 * k
		end
	end)
end

function MatchClient.start()
	Remotes.MatchSync.OnClientEvent:Connect(function(e)
		if type(e) ~= "table" then
			return
		end
		local was = wait_ ~= nil
		wait_ = if e.state == "wait" then e else nil
		if e.state == "go" then
			hide()
		elseif was ~= (wait_ ~= nil) then
			render()
		end
	end)
	Remotes.PartySync.OnClientEvent:Connect(function(s)
		if type(s) == "table" and s.members then
			party = { members = s.members, leader = s.leader }
			render()
		end
	end)
	-- 파티원이 발판에 오르내리면 다시 그린다
	local function watch(p: Player)
		p:GetAttributeChangedSignal("OnPad"):Connect(function()
			if p == player then
				refresh()
			else
				asked = false
				render()
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	player:GetAttributeChangedSignal("Job"):Connect(refresh)
	for _, a in { "Level", "Clears", "MaxFloor" } do
		player:GetAttributeChangedSignal(a):Connect(render)
	end
	RunService.RenderStepped:Connect(function()
		if win and wait_ and live then
			local left = math.max(0, wait_.close - Workspace:GetServerTimeNow())
			live.n.Text = tostring(math.ceil(left))
			live.sub.Text = if wait_.how == "random" then string.format("모인 탐험가 %d명", wait_.n) else string.format("%d명", wait_.n)
			live.line.Size = UDim2.fromOffset(live.w * math.clamp(left / (if wait_.how == "random" then 5 else 1.5), 0, 1), 2)
		end
	end)
	task.spawn(padGlow)
	task.spawn(function()
		while true do
			task.wait(0.4)
			if not win and player:GetAttribute("OnPad") then
				refresh()
			end
		end
	end)
end

return MatchClient
