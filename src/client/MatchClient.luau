-- 던전 매칭 창(12-23 피드백 3차): 포탈 앞 발판에 올라서면 뜨고, 내려오면 사라진다(플레이어 속성 OnPad)
--   · 일반/하드 고르기 · 함께 갈 사람(파티원이 발판 위에 있는지) · 「랜덤 매칭」(모든 마을, 최대 5초) · 「우리끼리」(혼자면 혼자)
--   · 기다리는 동안: 남은 초 · 모인 탐험가 수 · 취소(발판에서 내려와도 취소)
--   · 발판 룬은 평소 숨 쉬듯 은은하게, 기다리는 동안 밝고 빠르게
--   서버: MatchService
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Hard = require(ReplicatedStorage.Shared.Config.Hard)
local ShoulderCamera = require(script.Parent.ShoulderCamera)

local new = UIKit.new
local C = UIKit.C
local L = Enum.TextXAlignment.Left
local R = Enum.TextXAlignment.Right
local BLUE = Color3.fromRGB(96, 150, 240) -- 포탈 소용돌이 색
local RED = Color3.fromRGB(196, 62, 52) -- 하드

local MatchClient = {}
MatchClient.LAYOUT = "A" -- A 오른쪽 세로 판 · B 가운데 큰 카드 둘 · C 아래 가로 띠

local player = Players.LocalPlayer
local party = { members = {}, leader = nil }
local mode = "normal"
local wait_: any = nil -- 기다리는 중이면 { mode, how, close, n, max, ids }
local shown = false
local asked = false -- 안 온 파티원이 있을 때 한 번 되물었나
local gui, root, group
local render: () -> ()

local function txt(props)
	local t = UIKit.outline(UIKit.text(props))
	t.RichText = true
	return t
end

local function jobName(id: string?): string
	local j = Jobs.list[id or ""]
	return j and j.name or "무직"
end

local function hardOpen(): (boolean, number, number)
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

---------------------------------------------------------------- 조각
-- 던전 고르는 칸
local function modeCard(parent, id: string, pos: UDim2, size: UDim2, tall: boolean?)
	local hard = id == "hard"
	local on = mode == id
	local open, lv, clears = true, 0, 0
	if hard then
		open, lv, clears = hardOpen()
	end
	local tint = if hard then RED else BLUE
	local f = UIKit.panel({ small = true, Name = "Mode_" .. id, Position = pos, Size = size, BackgroundColor3 = if on then C.SLOT else C.WELL, Parent = parent })
	UIKit.wash(f, tint, if on then 0.45 else 0.82, 1, 90).ZIndex = 0
	if on then
		local ring = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4, Parent = f })
		new("UIStroke", { Color = C.GOLD, Thickness = 1.5, Transparency = 0.05, Parent = ring })
	end
	local name = if hard then "하드 던전" else "일반 던전"
	local sub = if not hard then "1층 수정동굴부터 · 한 판 최대 1시간"
		elseif open then "더 센 몬스터 · 서로 싸울 수 있다"
		else string.format("Lv %d / %d · 10층 클리어 %d / %d", lv, Hard.REQ_LEVEL, clears, Hard.REQ_CLEARS)
	local x = if tall then 0 else 14
	local al = if tall then Enum.TextXAlignment.Center else L
	txt({ Position = if tall then UDim2.new(0, 0, 0.5, -30) else UDim2.fromOffset(x, 7), Size = UDim2.new(1, -x, 0, 28), Text = name, TextSize = if tall then 25 else 20,
		TextColor3 = if on then C.GOLD elseif open then C.TEXT else C.DIM, TextXAlignment = al, ZIndex = 5, Parent = f })
	txt({ Position = if tall then UDim2.new(0, 0, 0.5, 4) else UDim2.fromOffset(x, 33), Size = UDim2.new(1, -x, 0, 20), Text = sub, TextSize = 13,
		TextColor3 = if open then C.DIM else C.BAD, TextXAlignment = al, ZIndex = 5, Parent = f })
	if not open then
		txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8), Size = UDim2.fromOffset(60, 22), Text = "잠김", TextSize = 13, TextColor3 = C.DIM, TextXAlignment = R, ZIndex = 5, Parent = f })
	end
	local hit = new("TextButton", { Name = "Hit", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
	UIKit.hover(f, hit)
	hit.Activated:Connect(function()
		if not wait_ and amLeader() then
			mode = id
			asked = false
			render()
		end
	end)
	return f
end

local function personRow(parent, p, pos: UDim2, size: UDim2)
	local f = new("Frame", { Position = pos, Size = size, BackgroundColor3 = C.WELL, BackgroundTransparency = 0.25, BorderSizePixel = 0, Parent = parent })
	new("Frame", { Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = if p.on then C.GOLD else C.INNER, BorderSizePixel = 0, Parent = f })
	txt({ Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -100, 1, 0), TextSize = 15, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f,
		TextColor3 = if p.on then C.TEXT else C.DIM,
		Text = string.format('%s  <font color="#A09A8E" size="13">Lv %d %s%s</font>', p.name, p.lv or 1, jobName(p.job), if p.leader then " · 파티장" else "") })
	txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.fromOffset(86, size.Y.Offset), TextSize = 13, TextXAlignment = R, Parent = f,
		Text = if p.on then "준비" elseif p.here then "오는 중" else "다른 곳", TextColor3 = if p.on then C.GOLD else C.DIM })
end

local function bigButton(parent, pos: UDim2, size: UDim2, text: string, sub: string, main: boolean, onClick)
	local f = UIKit.panel({ small = true, Name = "Btn_" .. text, Position = pos, Size = size, Parent = parent })
	if main then
		UIKit.wash(f, C.GOLD, 0.6, 1, 90).ZIndex = 0
	end
	txt({ Position = UDim2.new(0, 0, 0.5, -23), Size = UDim2.new(1, 0, 0, 26), Text = text, TextSize = 19, TextColor3 = if main then C.GOLD else C.TEXT, ZIndex = 5, Parent = f })
	txt({ Position = UDim2.new(0, 0, 0.5, 3), Size = UDim2.new(1, 0, 0, 18), Text = sub, TextSize = 13, TextColor3 = C.DIM, ZIndex = 5, Parent = f })
	local hit = new("TextButton", { Name = "Hit", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
	UIKit.hover(f, hit)
	hit.Activated:Connect(onClick)
	return f
end

local function begin(how: string)
	local missing = {}
	for _, p in people() do
		if p.here and not p.on then
			table.insert(missing, p.name)
		end
	end
	if #missing > 0 and not asked then
		asked = true
		render()
		return
	end
	asked = false
	Remotes.MatchAction:FireServer("start", mode, how)
end

local count, countSub, ringFill -- 기다리는 칸에서 매 프레임 바뀌는 것
-- 시작 단추 둘(또는 기다리는 칸·파티장 기다림). w×h 자리 안에
local function actions(parent, pos: UDim2, w: number, h: number)
	local box = new("Frame", { Position = pos, Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Parent = parent })
	count, countSub, ringFill = nil, nil, nil
	if wait_ then
		local f = UIKit.panel({ small = true, Size = UDim2.new(1, -96, 1, 0), Parent = box })
		UIKit.wash(f, if wait_.mode == "hard" then RED else BLUE, 0.6, 1, 90).ZIndex = 0
		count = txt({ Position = UDim2.fromOffset(0, 0), Size = UDim2.new(0, 74, 1, 0), Text = "", TextSize = 38, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, ZIndex = 5, Parent = f })
		txt({ Position = UDim2.new(0, 78, 0.5, -24), Size = UDim2.new(1, -84, 0, 24), Text = if wait_.how == "random" then "함께 갈 탐험가를 찾는 중" else "곧 들어간다", TextSize = 17, TextXAlignment = L, ZIndex = 5, Parent = f })
		countSub = txt({ Position = UDim2.new(0, 78, 0.5, 2), Size = UDim2.new(1, -84, 0, 20), Text = "", TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, ZIndex = 5, Parent = f })
		local track = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 3, 1, -3), Size = UDim2.new(1, -6, 0, 3), BackgroundColor3 = C.EDGE, BorderSizePixel = 0, ZIndex = 5, Parent = f })
		ringFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, ZIndex = 6, Parent = track })
		local c = UIKit.panel({ small = true, Name = "Btn_취소", Position = UDim2.new(1, -86, 0, 0), Size = UDim2.new(0, 86, 1, 0), Parent = box })
		txt({ Size = UDim2.fromScale(1, 1), Text = "취소", TextSize = 17, TextColor3 = C.BAD, ZIndex = 5, Parent = c })
		local hit = new("TextButton", { Name = "Hit", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = c })
		UIKit.hover(c, hit)
		hit.Activated:Connect(function()
			Remotes.MatchAction:FireServer("cancel")
		end)
		return
	end
	if not amLeader() then
		local f = UIKit.panel({ small = true, Size = UDim2.fromScale(1, 1), Parent = box })
		txt({ Size = UDim2.fromScale(1, 1), Text = "파티장이 시작하면 함께 들어간다", TextSize = 16, TextColor3 = C.DIM, ZIndex = 5, Parent = f })
		return
	end
	local n = #party.members
	local half = (w - 10) / 2
	bigButton(box, UDim2.fromOffset(0, 0), UDim2.fromOffset(half, h), "랜덤 매칭", if asked then "아직 안 온 사람은 두고 간다" else "다른 탐험가와 함께 · 최대 5초", true, function()
		begin("random")
	end)
	bigButton(box, UDim2.fromOffset(half + 10, 0), UDim2.fromOffset(half, h), if n > 1 then "우리끼리" else "혼자 들어가기", if asked then "아직 안 온 사람은 두고 간다" elseif n > 1 then "파티원만 바로 들어간다" else "바로 들어간다", false, function()
		begin("party")
	end)
end

local function sectionLabel(parent, text: string, pos: UDim2, w: number)
	txt({ Position = pos, Size = UDim2.fromOffset(w, 20), Text = text, TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, Parent = parent })
end

---------------------------------------------------------------- 배치
local function frame(W: number, H: number, anchor: Vector2, pos: UDim2, title: string)
	root = UIKit.panel({ AnchorPoint = anchor, Position = pos, Size = UDim2.fromOffset(W, H), Active = true, Parent = group })
	UIKit.texture(root)
	UIKit.header(root, title, 42, 22)
	local vs = Workspace.CurrentCamera.ViewportSize
	new("UIScale", { Scale = math.min(1, (vs.X - 40) / W, (vs.Y - 40) / H), Parent = root })
	return root
end

local function layoutA()
	local ps = people()
	local W = 420
	local rows = math.max(#ps, 1)
	local H = 42 + 18 + 62 * 2 + 8 + 34 + rows * 36 + (if #ps == 1 then 26 else 4) + 14 + 64 + 18
	local f = frame(W, H, Vector2.new(1, 0.5), UDim2.new(1, -172, 0.5, 0), "던전 입구")
	local y = 58
	modeCard(f, "normal", UDim2.fromOffset(18, y), UDim2.fromOffset(W - 36, 60))
	modeCard(f, "hard", UDim2.fromOffset(18, y + 68), UDim2.fromOffset(W - 36, 60))
	y += 138
	sectionLabel(f, string.format("함께 갈 사람 %d", #ps), UDim2.fromOffset(18, y), 200)
	y += 24
	for _, p in ps do
		personRow(f, p, UDim2.fromOffset(18, y), UDim2.fromOffset(W - 36, 32))
		y += 36
	end
	if #ps == 1 then
		txt({ Position = UDim2.fromOffset(18, y), Size = UDim2.fromOffset(W - 36, 20), Text = "파티를 맺고 오면 다 같이 들어간다", TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = f })
		y += 22
	end
	actions(f, UDim2.fromOffset(18, H - 82), W - 36, 64)
end

local function layoutB()
	local ps = people()
	local W, H = 760, 430
	local f = frame(W, H, Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.46, 0), "던전 입구")
	local cw = (W - 36 - 14) / 2
	modeCard(f, "normal", UDim2.fromOffset(18, 60), UDim2.fromOffset(cw, 130), true)
	modeCard(f, "hard", UDim2.fromOffset(18 + cw + 14, 60), UDim2.fromOffset(cw, 130), true)
	sectionLabel(f, string.format("함께 갈 사람 %d", #ps), UDim2.fromOffset(18, 202), 300)
	for i, p in ps do
		local col, rowN = (i - 1) % 2, (i - 1) // 2
		personRow(f, p, UDim2.fromOffset(18 + col * (cw + 14), 228 + rowN * 42), UDim2.fromOffset(cw, 36))
	end
	if #ps == 1 then
		txt({ Position = UDim2.fromOffset(18 + cw + 14, 228), Size = UDim2.fromOffset(cw, 36), Text = "파티를 맺고 오면 다 같이 들어간다", TextSize = 14, TextColor3 = C.DIM, Parent = f })
	end
	actions(f, UDim2.fromOffset(18, H - 92), W - 36, 74)
end

local function layoutC()
	local ps = people()
	local W, H = 1080, 214
	local f = frame(W, H, Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -178), "던전 입구")
	modeCard(f, "normal", UDim2.fromOffset(18, 58), UDim2.fromOffset(320, 66))
	modeCard(f, "hard", UDim2.fromOffset(18, 132), UDim2.fromOffset(320, 66))
	for i = 1, math.max(4, #ps) do
		local p = ps[i]
		local pos = UDim2.fromOffset(354, 58 + (i - 1) * 36)
		if p then
			personRow(f, p, pos, UDim2.fromOffset(330, 32))
		else
			local e = new("Frame", { Position = pos, Size = UDim2.fromOffset(330, 32), BackgroundColor3 = C.WELL, BackgroundTransparency = 0.6, BorderSizePixel = 0, Parent = f })
			if i == 2 and #ps == 1 then
				txt({ Size = UDim2.fromScale(1, 1), Text = "파티를 맺고 오면 다 같이 들어간다", TextSize = 13, TextColor3 = C.DIM, Parent = e })
			end
		end
	end
	actions(f, UDim2.fromOffset(700, 58), W - 718, 140)
end

render = function()
	if not shown or not group then
		return
	end
	if root then
		root:Destroy()
		root = nil
	end
	if wait_ then
		mode = wait_.mode
	end
	(if MatchClient.LAYOUT == "B" then layoutB elseif MatchClient.LAYOUT == "C" then layoutC else layoutA)()
end

---------------------------------------------------------------- 켜고 끄기
local function show()
	if shown then
		return
	end
	shown = true
	asked = false
	if mode == "hard" and not hardOpen() then
		mode = "normal"
	end
	gui.Enabled = true
	ShoulderCamera.pushUI() -- 마우스를 풀어 단추를 누를 수 있게(걷기는 그대로)
	render()
	UIKit.fadeIn(group)
end

local function hide()
	if not shown then
		return
	end
	shown = false
	ShoulderCamera.popUI()
	UIKit.fadeOut(group, function()
		if not shown then
			gui.Enabled = false
			if root then
				root:Destroy()
				root = nil
			end
		end
	end)
end

local function refresh()
	local pg = player:FindFirstChild("PlayerGui")
	local early = pg and (pg:FindFirstChild("TitleScreen") or pg:FindFirstChild("LoadingScreen"))
	if player:GetAttribute("OnPad") and (player:GetAttribute("Job") or "") ~= "" and not early then
		show()
	else
		hide()
	end
end

function MatchClient.setLayout(l: string) -- 시안 비교용
	MatchClient.LAYOUT = l
	render()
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
	gui = new("ScreenGui", { Name = "MatchGui", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 18, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui") })
	group = UIKit.fadeGroup({ Size = UDim2.fromScale(1, 1), Parent = gui })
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
	player:GetAttributeChangedSignal("Level"):Connect(render)
	RunService.RenderStepped:Connect(function()
		if shown and wait_ and count then
			local left = math.max(0, wait_.close - Workspace:GetServerTimeNow())
			count.Text = tostring(math.ceil(left))
			countSub.Text = if wait_.how == "random" then string.format("모인 탐험가 %d명", wait_.n) else string.format("%d명", wait_.n)
			ringFill.Size = UDim2.fromScale(1 - math.clamp(left / (if wait_.how == "random" then 5 else 1.5), 0, 1), 1)
		end
	end)
	task.spawn(padGlow)
	refresh()
end

return MatchClient
