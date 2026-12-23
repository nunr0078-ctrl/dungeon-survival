-- 던전 매칭 창(12-23 피드백 3차): 포탈 앞 발판에 올라서면 오른쪽 메뉴 옆에 뜨고, 내려오면 사라진다(플레이어 속성 OnPad)
--   · 일반/하드 고르기 → 단추 하나 「랜덤 매칭 시작하기」. 파티도 늘 다른 사람들과 다 같이 들어간다(최대 5초만 기다렸다 출발)
--   · 파티가 있을 때만 파티원 이름과 준비 여부
--   · 기다리는 동안: 남은 초 · 모인 사람 수 · 취소(발판에서 내려와도 취소)
--   · 발판 룬은 평소 숨 쉬듯 은은하게, 기다리는 동안 밝고 빠르게
--   서버: MatchService
-- 모양(12-23 밤 사용자 확정): 첫 판 셋 「다 별로」 → 퀘스트 창 A1 말투로 다시 셋 → 「다(오른쪽 판)로 결정, 근데 말이 너무 많아」
--   → 글자를 꼭 필요한 것만. 칸 안의 칸·색칠·막대 없음, 구분은 글자 크기와 끝이 사라지는 가는 선, 강조색은 금 하나
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Hard = require(ReplicatedStorage.Shared.Config.Hard)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local Window = require(script.Parent.Window)

local new, C = UIKit.new, UIKit.C
local L, R, MID = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local rgb = Color3.fromRGB
local IVORY, GREY, DARK = rgb(238, 232, 220), rgb(118, 114, 107), rgb(92, 88, 82)
local W = 300 -- 판 안쪽 너비
local TOP, PAD = 64, 18 -- 제목 띠 아래 · 가장자리

local MatchClient = {}

local player = Players.LocalPlayer
local party = { members = {}, leader = nil }
local mode = "normal"
local wait_: any = nil -- 기다리는 중이면 서버가 보낸 { mode, close, total, n, max, ids }
local asked = false -- 안 온 파티원이 있을 때 한 번 되물었나
local win: any = nil -- 열려 있는 판
local going = false -- 출발했다(던전 서버로 옮겨 가는 몇 초 동안 창이 다시 뜨지 않게)
local render: () -> ()

local function hardState(): (boolean, number, number)
	local lv = player:GetAttribute("Level") or 1
	local clears = player:GetAttribute("Clears") or 0
	return lv >= Hard.REQ_LEVEL and clears >= Hard.REQ_CLEARS, lv, clears
end

-- 파티원들: { name, here(같은 마을), on(발판 위) }. 파티가 없으면 빈 표
local function people()
	local out = {}
	for _, m in party.members do
		local p = Players:GetPlayerByUserId(m.id)
		table.insert(out, { name = if p then p.DisplayName else m.name, here = p ~= nil, on = p ~= nil and p:GetAttribute("OnPad") == true })
	end
	return if #out > 1 then out else {}
end

local function amLeader(): boolean
	return #party.members == 0 or party.leader == player.UserId
end

-- 같은 마을에 있는데 아직 발판에 안 올라온 파티원 수
local function missing(): number
	local n = 0
	for _, p in people() do
		if p.here and not p.on then
			n += 1
		end
	end
	return n
end

---------------------------------------------------------------- 그리는 도구(퀘스트 창 A1 과 같은 말투)
local function txt(p)
	p.BackgroundTransparency = 1
	p.FontFace = p.FontFace or UIKit.Font
	p.TextColor3 = p.TextColor3 or C.TEXT
	p.TextXAlignment = p.TextXAlignment or L
	return UIKit.outline(new("TextLabel", p))
end

local function hair(parent, x, y, w, h, col, a, b)
	local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = col, BorderSizePixel = 0, Parent = parent })
	new("UIGradient", { Transparency = NumberSequence.new(a, b), Parent = f })
	return f
end

local function click(parent, onClick)
	local b = new("TextButton", { Name = "Hit", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 9, Parent = parent })
	b.Activated:Connect(onClick)
	return b
end

local function button(parent, y: number, text: string, strong: boolean, onClick)
	local f = new("Frame", { Name = "Button", Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(W, 48), BackgroundColor3 = C.GOLD, BackgroundTransparency = if strong then 0.82 else 0.93, BorderSizePixel = 0, Parent = parent })
	new("UIStroke", { Color = if strong then C.GOLD else C.BRACKET, Thickness = 1, Transparency = 0.25, Parent = f })
	txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = 20, TextColor3 = if strong then C.GOLD else IVORY, TextXAlignment = MID, Parent = f })
	UIKit.hover(f, click(f, onClick))
end

-- 이름 왼쪽 · 상태 오른쪽 한 줄
local function row(parent, y: number, h: number, left: string, right: string, size: number, lc: Color3, rc: Color3)
	txt({ Position = UDim2.fromOffset(16, y), Size = UDim2.fromOffset(W - 90, h), Text = left, TextSize = size, TextColor3 = lc, TextTruncate = Enum.TextTruncate.AtEnd, Parent = parent })
	txt({ Position = UDim2.fromOffset(W - 74, y), Size = UDim2.fromOffset(70, h), Text = right, TextSize = 15, TextColor3 = rc, TextXAlignment = R, Parent = parent })
end

-- 고르는 줄: 고른 것만 금빛 띠
local function choice(parent, y: number, id: string, name: string, note: string)
	local on = mode == id
	local f = new("Frame", { Name = "Mode_" .. id, Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(W, 46), BackgroundTransparency = 1, Parent = parent })
	if on then
		hair(f, 0, 0, W, 46, C.GOLD, 0.88, 1)
		new("Frame", { Position = UDim2.fromOffset(0, 7), Size = UDim2.fromOffset(2, 32), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = f })
	end
	row(f, 0, 46, name, note, 21, if on then IVORY else C.DIM, if on then C.GOLD else DARK)
	click(f, function()
		if not wait_ and mode ~= id then
			mode = id
			asked = false
			render()
		end
	end)
end

---------------------------------------------------------------- 내용
local live: any = nil -- 기다리는 동안 매 프레임 바뀌는 글자·선

-- 그리고 쓴 높이를 돌려준다
local function draw(body): number
	local open, lv, clears = hardState()
	choice(body, 0, "normal", "일반 던전", "")
	choice(body, 50, "hard", "하드 던전", if open then "" else "잠김")
	local y = 108
	hair(body, 0, y, W, 1, C.BRACKET, 0.4, 1)
	y += 14
	if mode == "hard" and not open then
		for _, s in { { "레벨 " .. Hard.REQ_LEVEL, lv, Hard.REQ_LEVEL }, { "10층 클리어", clears, Hard.REQ_CLEARS } } do
			local fin = s[2] >= s[3]
			row(body, y, 38, s[1], string.format("%d / %d", math.min(s[2], s[3]), s[3]), 18, if fin then GREY else IVORY, if fin then GREY else C.GOLD)
			y += 38
		end
		return y
	end
	local ps = people()
	for _, p in ps do
		row(body, y, 34, p.name, if p.on then "준비" elseif p.here then "오는 중" else "다른 마을", 18, if p.on then IVORY else C.DIM, if p.on then C.GOLD else DARK)
		y += 34
	end
	if #ps > 0 then
		y += 10
		hair(body, 0, y, W, 1, C.BRACKET, 0.4, 1)
		y += 14
	end
	if wait_ then
		local n = txt({ Position = UDim2.fromOffset(16, y - 6), Size = UDim2.fromOffset(70, 66), Text = "", TextSize = 60, FontFace = UIKit.FontHeavy, TextColor3 = IVORY, Parent = body })
		txt({ Position = UDim2.fromOffset(W - 124, y + 2), Size = UDim2.fromOffset(120, 24), Text = "매칭 중", TextSize = 18, TextColor3 = C.GOLD, TextXAlignment = R, Parent = body })
		local sub = txt({ Position = UDim2.fromOffset(W - 124, y + 28), Size = UDim2.fromOffset(120, 24), Text = "", TextSize = 18, TextColor3 = IVORY, TextXAlignment = R, Parent = body })
		live = { n = n, sub = sub, line = hair(body, 0, y + 68, W, 2, C.GOLD, 0, 0.6) }
		button(body, y + 84, "취소", false, function()
			Remotes.MatchAction:FireServer("cancel")
		end)
		return y + 84 + 48
	end
	if not amLeader() then
		txt({ Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(W, 48), Text = "파티장을 기다리는 중", TextSize = 18, TextColor3 = C.DIM, TextXAlignment = MID, Parent = body })
		return y + 48
	end
	button(body, y, if asked then string.format("%d명 없이 시작하기", missing()) else "랜덤 매칭 시작하기", true, function()
		if not asked and missing() > 0 then -- 아직 안 온 파티원이 있으면 한 번만 되묻는다
			asked = true
			render()
			return
		end
		asked = false
		Remotes.MatchAction:FireServer("start", mode)
	end)
	return y + 48
end

render = function()
	if not win then
		return
	end
	if wait_ then
		mode = wait_.mode
	end
	if missing() == 0 then
		asked = false
	end
	live = nil
	for _, c in win.body:GetChildren() do
		c:Destroy()
	end
	win.panel.Size = UDim2.fromOffset(W + PAD * 2, TOP + draw(win.body) + PAD)
end

---------------------------------------------------------------- 켜고 끄기
local function hide()
	local w = win
	if w then
		win, live = nil, nil
		ShoulderCamera.popUI()
		UIKit.fadeOut(w.group, function()
			w.gui:Destroy()
		end)
	end
end

local function show()
	if win then
		return
	end
	asked = false
	local pg = player:WaitForChild("PlayerGui")
	local gui = new("ScreenGui", { Name = "MatchGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 18, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = pg })
	local group = UIKit.fadeGroup({ Size = UDim2.fromScale(1, 1), Parent = gui })
	-- 오른쪽 메뉴 바로 왼쪽, 메뉴와 같은 높이에서 시작
	local menu = pg:FindFirstChild("MenuWrap", true)
	local at = if menu then menu.AbsolutePosition - gui.AbsolutePosition else Vector2.new(Workspace.CurrentCamera.ViewportSize.X - 154, 168)
	local panel = UIKit.panel({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(at.X - 18, at.Y), Size = UDim2.fromOffset(W + PAD * 2, 200), Active = true, Parent = group })
	UIKit.texture(panel, 0.95)
	UIKit.header(panel, "던전 입구", 46, 25)
	new("UIScale", { Scale = math.min(1, (Workspace.CurrentCamera.ViewportSize.Y - at.Y - 20) / 440), Parent = panel })
	local body = new("Frame", { Name = "Body", Position = UDim2.fromOffset(PAD, TOP), Size = UDim2.new(1, -PAD * 2, 1, -TOP - PAD), BackgroundTransparency = 1, ZIndex = panel.ZIndex + 1, Parent = panel })
	win = { gui = gui, group = group, panel = panel, body = body }
	ShoulderCamera.pushUI()
	render()
	UIKit.fadeIn(group)
end

-- 발판 위이고 직업이 있고 다른 창이 없을 때만
local function refresh()
	local pg = player:FindFirstChild("PlayerGui")
	local early = pg and (pg:FindFirstChild("TitleScreen") or pg:FindFirstChild("LoadingScreen"))
	if not player:GetAttribute("OnPad") then
		going = false
	end
	if player:GetAttribute("OnPad") and not going and (player:GetAttribute("Job") or "") ~= "" and not early and not Window.isOpen() then
		show()
	else
		hide()
	end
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
		going = e.state == "go"
		if going then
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
				render()
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerRemoving:Connect(function()
		task.defer(render)
	end)
	for _, a in { "Level", "Clears" } do
		player:GetAttributeChangedSignal(a):Connect(render)
	end
	RunService.RenderStepped:Connect(function()
		if win and wait_ and live then
			local left = math.max(0, wait_.close - Workspace:GetServerTimeNow())
			live.n.Text = tostring(math.ceil(left))
			live.sub.Text = string.format("%d명", wait_.n)
			live.line.Size = UDim2.fromOffset(W * math.clamp(left / (wait_.total or 5), 0, 1), 2)
		end
	end)
	task.spawn(padGlow)
	task.spawn(function() -- 다른 창을 열면 비켜 주고 닫으면 다시 뜬다 · 직업을 얻은 때 · 시작 화면이 끝난 때
		while true do
			refresh()
			task.wait(0.3)
		end
	end)
end

return MatchClient
