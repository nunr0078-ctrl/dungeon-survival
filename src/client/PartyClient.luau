-- 파티 화면 (7단계, 12-11 사용자 확정 시안)
--   · 파티 창 A(P / 오른쪽 메뉴 「파티」): 왼쪽 내 파티 4칸 · 오른쪽 이 서버 사람(레벨 가까운 순) 초대
--   · 화면 파티원 카드 A: 왼쪽 가운데 — 이름·레벨·있는 곳(층/마을)·체력·영혼력·쓰러짐 남은 초
--   · 초대 받기: 화면 위쪽 작은 판(수락 Y · 거절 N, 30초)
--   · 살펴보기: 다른 플레이어 가까이서 G → 작은 메뉴(파티 초대 · 거래 요청 · 장비 보기)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local Workspace = game:GetService("Workspace")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local Window = require(script.Parent.Window)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local GearUI = require(script.Parent.GearUI)
local TradeClient = require(script.Parent.TradeClient)

local new = UIKit.new
local C = UIKit.C
local L = Enum.TextXAlignment.Left
local R = Enum.TextXAlignment.Right

local PartyClient = {}
local player = Players.LocalPlayer

local state = { members = {}, leader = nil, max = 4 }
local win = nil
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

local function raceText(id: string?): string
	local r = Races.list[id or ""]
	if not r then
		return "?"
	end
	return string.format('<font color="#%s">%s</font>', (r.color or C.TEXT):ToHex(), r.name)
end

local function button(parent, pos: UDim2, size: UDim2, text: string, onClick, color: Color3?, textSize: number?)
	local f = UIKit.panel({ small = true, Position = pos, Size = size, Parent = parent })
	txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = textSize or 15, TextColor3 = color or C.GOLD, Parent = f })
	local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
	UIKit.hover(f, hit)
	hit.Activated:Connect(onClick)
	return f
end

local function inParty(): boolean
	return #state.members > 0
end

local function iAmLeader(): boolean
	return not inParty() or state.leader == player.UserId
end

local function isMember(userId: number): boolean
	for _, m in state.members do
		if m.id == userId then
			return true
		end
	end
	return false
end

---------------------------------------------------------------- 파티 창 A
render = function()
	if not win or not win.gui.Parent then
		return
	end
	local body = win.body
	body:ClearAllChildren()
	win.setSub(if inParty() then string.format("%d/%d명", #state.members, state.max) else "혼자")

	-- 왼쪽: 내 파티
	local left = new("Frame", { Size = UDim2.new(0, 390, 1, 0), BackgroundTransparency = 1, Parent = body })
	txt({ Size = UDim2.new(1, 0, 0, 28), Text = string.format("내 파티  %d/%d", math.max(#state.members, 1), state.max), TextSize = 18, TextColor3 = C.GOLD, TextXAlignment = L, Parent = left })
	local rows = state.members
	if not inParty() then
		rows = { { id = player.UserId, name = player.DisplayName, level = player:GetAttribute("Level") or 1, job = player:GetAttribute("Job"), race = player:GetAttribute("Race"), leader = true, here = true } }
	end
	for i = 1, state.max do
		local m = rows[i]
		local cell = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, 34 + (i - 1) * 64), Size = UDim2.new(1, 0, 0, 56), Parent = left })
		if not m then
			txt({ Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -20, 1, 0), Text = "빈 자리", TextSize = 16, TextColor3 = Color3.fromRGB(92, 90, 86), TextXAlignment = L, Parent = cell })
		else
			local me = m.id == player.UserId
			txt({
				Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -150, 0, 24), TextSize = 17, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd,
				Text = (if m.leader then '<font color="#D6B46C">◆</font> ' else "") .. m.name .. (if me then " (나)" else ""),
				TextColor3 = if m.here then C.TEXT else C.DIM, Parent = cell,
			})
			txt({
				Position = UDim2.fromOffset(14, 29), Size = UDim2.new(1, -150, 0, 20), TextSize = 13, TextXAlignment = L, TextColor3 = C.DIM, Parent = cell,
				Text = string.format("Lv %d · %s · %s%s", m.level or 0, raceText(m.race), jobName(m.job), if m.here then "" else " · 다른 곳"),
			})
			if iAmLeader() and inParty() and not me then
				button(cell, UDim2.new(1, -132, 0.5, -15), UDim2.fromOffset(62, 30), "내보내기", function()
					Remotes.PartyAction:FireServer("kick", m.id)
				end, C.BAD, 13)
				button(cell, UDim2.new(1, -66, 0.5, -15), UDim2.fromOffset(58, 30), "파티장", function()
					Remotes.PartyAction:FireServer("leader", m.id)
				end, C.GOLD, 13)
			end
		end
	end
	if inParty() then
		button(left, UDim2.new(0, 0, 1, -42), UDim2.fromOffset(150, 40), "파티 나가기", function()
			Remotes.PartyAction:FireServer("leave")
		end, C.BAD, 16)
	end
	local noteX = if inParty() then 160 else 0
	txt({
		Position = UDim2.new(0, noteX, 1, -42), Size = UDim2.new(1, -noteX, 0, 40), TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, TextWrapped = true, Parent = left,
		Text = "먼저 때린 파티가 몬스터를 차지한다 · 때리거나 치유·강화한 파티원은 경험치 전부",
	})

	-- 오른쪽: 이 서버 사람
	local right = new("Frame", { Position = UDim2.fromOffset(410, 0), Size = UDim2.new(1, -410, 1, 0), BackgroundTransparency = 1, Parent = body })
	local others = {}
	for _, p in Players:GetPlayers() do
		if p ~= player then
			table.insert(others, p)
		end
	end
	local myLv = player:GetAttribute("Level") or 1
	table.sort(others, function(a, b)
		return math.abs((a:GetAttribute("Level") or 1) - myLv) < math.abs((b:GetAttribute("Level") or 1) - myLv)
	end)
	txt({ Size = UDim2.new(1, 0, 0, 28), Text = string.format("이 서버  %d명", #others), TextSize = 18, TextColor3 = C.GOLD, TextXAlignment = L, Parent = right })
	txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 0), Size = UDim2.fromOffset(160, 28), Text = "레벨 가까운 순", TextSize = 13, TextColor3 = C.DIM, TextXAlignment = R, Parent = right })
	local list = new("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 1, -34), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = right,
	})
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	if #others == 0 then
		txt({ Size = UDim2.new(1, 0, 0, 40), Text = "이 서버에 다른 사람이 없다", TextSize = 15, TextColor3 = C.DIM, Parent = list })
	end
	for i, p in others do
		local cell = UIKit.panel({ small = true, Size = UDim2.new(1, -8, 0, 46), LayoutOrder = i, Parent = list })
		txt({
			Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -110, 1, 0), TextSize = 15, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = cell,
			Text = string.format('%s  <font color="#A09A8E">Lv %d · %s</font>', p.DisplayName, p:GetAttribute("Level") or 1, jobName(p:GetAttribute("Job"))),
		})
		local pid = p:GetAttribute("PartyId")
		if isMember(p.UserId) then
			txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(90, 46), Text = "우리 파티", TextSize = 13, TextColor3 = C.GOLD, TextXAlignment = R, Parent = cell })
		elseif pid then
			txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(90, 46), Text = "파티 중", TextSize = 13, TextColor3 = C.DIM, TextXAlignment = R, Parent = cell })
		elseif iAmLeader() and #state.members < state.max then
			button(cell, UDim2.new(1, -78, 0.5, -15), UDim2.fromOffset(68, 30), "초대", function()
				Remotes.PartyAction:FireServer("invite", p.UserId)
			end, C.GOLD, 14)
		end
	end
end

function PartyClient.open(_camera: any?, onClose: (() -> ())?)
	win = Window.open({ name = "PartyWindow", title = "파티", W = 860, H = 460, camera = ShoulderCamera, onClose = onClose })
	table.insert(win.conns, Players.PlayerAdded:Connect(render))
	table.insert(win.conns, Players.PlayerRemoving:Connect(function()
		task.defer(render)
	end))
	render()
	win.show()
	Remotes.PartyAction:FireServer("sync")
end

---------------------------------------------------------------- 화면 파티원 카드 A
local hud: ScreenGui
local hudList: Frame
local cards: { [number]: any } = {}

local function makeCard(m)
	local card = UIKit.panel({ small = true, Size = UDim2.fromOffset(210, 62), BackgroundTransparency = 0.15, Parent = hudList })
	local name = txt({ Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 20), TextSize = 14, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
	local function bar(y: number, h: number, color: Color3)
		local back = new("Frame", { Position = UDim2.fromOffset(10, y), Size = UDim2.new(1, -20, 0, h), BackgroundColor3 = C.WELL, BorderSizePixel = 0, Parent = card })
		new("UIStroke", { Color = C.EDGE, Thickness = 1, Parent = back })
		local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0, Parent = back })
		return fill
	end
	local hp = bar(28, 10, C.HP)
	local soul = bar(43, 6, C.SOUL)
	return { frame = card, name = name, hp = hp, soul = soul, m = m }
end

local function placeOf(p: Player?): string
	if not p then
		return "다른 곳"
	end
	local f = p:GetAttribute("RunFloor")
	if f then
		return f .. "층"
	end
	return "마을"
end

local function updateHud()
	local seen = {}
	for i, m in state.members do
		if m.id ~= player.UserId then
			seen[m.id] = true
			local c = cards[m.id]
			if not c then
				c = makeCard(m)
				cards[m.id] = c
			end
			c.m = m
			c.frame.LayoutOrder = i
			local p = Players:GetPlayerByUserId(m.id)
			local now = Workspace:GetServerTimeNow()
			local downed = p and (p:GetAttribute("DownedUntil") or 0) > now
			local hpPct = p and p:GetAttribute("HpPct") or 0
			local soulMax = p and p:GetAttribute("SoulMax") or 0
			local soul = p and p:GetAttribute("Soul") or 0
			if downed then
				c.name.Text = string.format('<font color="#E2685C">%s · 쓰러짐 %d초</font>', m.name, math.ceil(p:GetAttribute("DownedUntil") - now))
			else
				c.name.Text = string.format('%s%s  <font color="#A09A8E">Lv %d · %s</font>', if m.leader then '<font color="#D6B46C">◆</font> ' else "", m.name, (p and p:GetAttribute("Level")) or m.level or 0, placeOf(p))
			end
			c.hp.Size = UDim2.fromScale(math.clamp(hpPct / 100, 0, 1), 1)
			c.soul.Size = UDim2.fromScale(if soulMax > 0 then math.clamp(soul / soulMax, 0, 1) else 0, 1)
			c.frame.BackgroundTransparency = if p then 0.15 else 0.5
		end
	end
	for id, c in cards do
		if not seen[id] then
			c.frame:Destroy()
			cards[id] = nil
		end
	end
end

---------------------------------------------------------------- 초대 받기
local inviteFrame: Frame? = nil
local inviteFrom: number? = nil

local function closeInvite(answer: string?)
	if inviteFrom and answer then
		Remotes.PartyAction:FireServer(answer, inviteFrom)
	end
	inviteFrom = nil
	if inviteFrame then
		inviteFrame:Destroy()
		inviteFrame = nil
	end
end

local function showInvite(inv)
	closeInvite(nil)
	inviteFrom = inv.from
	local f = UIKit.panel({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 120), Size = UDim2.fromOffset(420, 112), Parent = hud })
	inviteFrame = f
	txt({ Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 24), TextSize = 17, TextXAlignment = L, Parent = f,
		Text = string.format('<font color="#D6B46C">%s</font>님이 파티에 초대했다', inv.name) })
	txt({ Position = UDim2.fromOffset(16, 34), Size = UDim2.new(1, -32, 0, 18), TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = f,
		Text = string.format("Lv %d · %s", inv.level or 1, jobName(inv.job)) })
	button(f, UDim2.fromOffset(16, 60), UDim2.fromOffset(180, 36), "수락  Y", function()
		closeInvite("accept")
	end, C.GOLD, 16)
	button(f, UDim2.new(1, -196, 0, 60), UDim2.fromOffset(180, 36), "거절  N", function()
		closeInvite("decline")
	end, C.DIM, 16)
	local timer = new("Frame", { Position = UDim2.new(0, 6, 1, -6), Size = UDim2.new(1, -12, 0, 2), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = f })
	local t0, dur = os.clock(), inv.time or 30
	task.spawn(function()
		while inviteFrame == f do
			local left = 1 - (os.clock() - t0) / dur
			if left <= 0 then
				closeInvite("decline")
				break
			end
			timer.Size = UDim2.new(left, -12, 0, 2)
			task.wait(0.1)
		end
	end)
end

---------------------------------------------------------------- 살펴보기(다른 플레이어)
local lookWin = nil

local function showGear(userId: number)
	local w = Window.open({ name = "LookGear", title = "장비 보기", W = 520, H = 470, camera = ShoulderCamera })
	lookWin = w
	local function draw(list)
		if not w.gui.Parent then
			return
		end
		w.body:ClearAllChildren()
		local e
		for _, x in list or {} do
			if x.id == userId then
				e = x
			end
		end
		if not e then
			txt({ Size = UDim2.new(1, 0, 0, 40), Text = if list then "그 사람이 서버를 떠났다" else "불러오는 중…", TextSize = 16, TextColor3 = C.DIM, Parent = w.body })
			return
		end
		w.setSub(string.format("전투 지수 %d", e.power or 0))
		new("ImageLabel", { Size = UDim2.fromOffset(110, 110), BackgroundTransparency = 1, Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", e.id), Parent = w.body })
		txt({ Position = UDim2.fromOffset(124, 20), Size = UDim2.new(1, -124, 0, 26), Text = e.name, TextSize = 20, TextColor3 = C.GOLD, TextXAlignment = L, Parent = w.body })
		txt({ Position = UDim2.fromOffset(124, 50), Size = UDim2.new(1, -124, 0, 20), Text = string.format("Lv %d · %s · %s", e.level or 1, raceText(e.race), jobName(e.job)), TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, Parent = w.body })
		for k, slot in Equipment.SLOTS do
			local it = e.gear and e.gear[slot]
			local y = 122 + (k - 1) * 34
			local cell = new("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = C.SLOT, BorderSizePixel = 0, Parent = w.body })
			new("UIStroke", { Color = if it then GearUI.color(it) else Color3.fromRGB(58, 53, 44), Thickness = 1, Parent = cell })
			GearUI.icon(cell, slot, if it then GearUI.color(it) else GearUI.EMPTY, 20, UDim2.fromScale(0.5, 0.5), 4)
			txt({ Position = UDim2.fromOffset(38, y), Size = UDim2.new(1, -38, 0, 28), TextSize = 15, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = w.body,
				Text = if it then GearUI.name(it) .. (if (it.level or 0) > 0 then " +" .. it.level else "") else "—", TextColor3 = if it then GearUI.color(it) else C.DIM })
		end
	end
	draw(nil)
	local conn
	conn = Remotes.EquipSync.OnClientEvent:Connect(function(e)
		if type(e) == "table" and e.showcase then
			conn:Disconnect()
			draw(e.showcase)
		end
	end)
	table.insert(w.conns, conn)
	w.show()
	Remotes.EquipAction:FireServer("showcase")
end

local function showLook(target: Player)
	local w = Window.open({ name = "LookPlayer", title = target.DisplayName, W = 340, H = 300, camera = ShoulderCamera })
	lookWin = w
	txt({ Size = UDim2.new(1, 0, 0, 22), TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, Parent = w.body,
		Text = string.format("Lv %d · %s · %s · 전투 지수 %d", target:GetAttribute("Level") or 1, raceText(target:GetAttribute("Race")), jobName(target:GetAttribute("Job")), target:GetAttribute("Power") or 0) })
	local canInvite = iAmLeader() and not target:GetAttribute("PartyId") and #state.members < state.max
	button(w.body, UDim2.fromOffset(0, 34), UDim2.new(1, 0, 0, 44), if isMember(target.UserId) then "우리 파티" elseif target:GetAttribute("PartyId") then "파티 중" else "파티 초대", function()
		if canInvite then
			Remotes.PartyAction:FireServer("invite", target.UserId)
			w.close()
		end
	end, if canInvite then C.GOLD else C.DIM, 17)
	local canTrade = TradeClient.canRequest(target)
	button(w.body, UDim2.fromOffset(0, 86), UDim2.new(1, 0, 0, 44), if canTrade then "거래 요청" else "거래 요청 · Lv 10, 마을에서", function()
		if canTrade then
			TradeClient.request(target.UserId)
			w.close()
		end
	end, if canTrade then C.GOLD else C.DIM, 17)
	button(w.body, UDim2.fromOffset(0, 138), UDim2.new(1, 0, 0, 44), "장비 보기", function()
		showGear(target.UserId)
	end, C.GOLD, 17)
	w.show()
end

local function addLookPrompt(p: Player, char: Model)
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if not root or root:FindFirstChild("LookPrompt") then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "LookPrompt"
	prompt.ActionText = "살펴보기"
	prompt.ObjectText = p.DisplayName
	prompt.KeyboardKeyCode = Enum.KeyCode.G
	prompt.GamepadKeyCode = Enum.KeyCode.DPadUp
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	prompt.Style = Enum.ProximityPromptStyle.Default
	prompt.Parent = root
	prompt.Triggered:Connect(function()
		if not Window.isOpen() then
			showLook(p)
		end
	end)
end

local function watchPlayer(p: Player)
	if p == player then
		return
	end
	if p.Character then
		task.spawn(addLookPrompt, p, p.Character)
	end
	p.CharacterAdded:Connect(function(ch)
		addLookPrompt(p, ch)
	end)
end

---------------------------------------------------------------- 시작
function PartyClient.start()
	hud = new("ScreenGui", { Name = "PartyHud", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 8, Parent = player:WaitForChild("PlayerGui") })
	hudList = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 18, 0.5, 0), Size = UDim2.fromOffset(210, 300), BackgroundTransparency = 1, Parent = hud })
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center, Parent = hudList })

	Remotes.PartySync.OnClientEvent:Connect(function(e)
		if type(e) ~= "table" then
			return
		end
		if e.invite then
			showInvite(e.invite)
			return
		end
		state.members = e.members or {}
		state.leader = e.leader
		state.max = e.max or 4
		updateHud()
		render()
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.2 then
			acc = 0
			if inParty() then
				updateHud()
			end
		end
	end)
	-- 초대 수락 Y · 거절 N
	ContextActionService:BindActionAtPriority("PartyInvite", function(_, st: Enum.UserInputState, input: InputObject)
		if st ~= Enum.UserInputState.Begin or not inviteFrom or UserInputService:GetFocusedTextBox() then
			return Enum.ContextActionResult.Pass
		end
		closeInvite(if input.KeyCode == Enum.KeyCode.Y then "accept" else "decline")
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.Y, Enum.KeyCode.N)

	for _, p in Players:GetPlayers() do
		watchPlayer(p)
	end
	Players.PlayerAdded:Connect(watchPlayer)
	Remotes.PartyAction:FireServer("sync")
end

return PartyClient
