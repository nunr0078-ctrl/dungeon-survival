-- 1:1 거래 창 (7단계, 12-11 사용자 확정: 시안 B2 — 넓은 거래 판 + 오른쪽 가방 판)
--   왼쪽 판: 「내가 줄 것」 · 「상대가 줄 것」 두 칸(칸 수 제한 없음, 넘치면 아래로) + 골드 + 준비 → 아래 「거래 확정」
--   오른쪽 판: 내 가방(장비 · 정수 · 소재 · 보물). 누르면 올라감. 묶음(마석·소재·보물)은 아래 수량 줄에서 개수 정해 올림
--   칸에 마우스를 올리면 그게 뭔지 자세히(12-11 사용자). 칸 그림은 지금은 선으로 그린 아이콘 — 나중에 그림으로 바꿈
--   요청 받기: 화면 위 작은 판(수락/거절, 30초)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Items = require(ReplicatedStorage.Shared.Config.Items)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Trade = require(ReplicatedStorage.Shared.Config.Trade)
local Window = require(script.Parent.Window)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local SmithClient = require(script.Parent.SmithClient)
local Toast = require(script.Parent.Toast)
local ItemCell = require(script.Parent.ItemCell)

local new = UIKit.new
local C = UIKit.C
local L, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local TradeClient = {}
local player = Players.LocalPlayer

local CELL = ItemCell.CELL
local state = nil -- 서버가 보낸 거래 상태 { id, me, them, wait, myEss }
local win = nil
local closingByServer = false
local tab = "gear"
local qty = nil -- 수량 줄: { k, id?, g?, name, color, icon, held, n }
local render: () -> ()

local function txt(props)
	local t = UIKit.outline(UIKit.text(props))
	t.RichText = true
	return t
end

local function comma(n: number): string
	local s = tostring(math.floor(n))
	local k
	repeat
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end

local function button(parent, pos: UDim2, size: UDim2, text: string, onClick, color: Color3?, on: boolean?, textSize: number?)
	local f = UIKit.panel({ small = true, Position = pos, Size = size, Parent = parent })
	if on then
		UIKit.wash(f, C.GOLD, 0.55, 1, 90).ZIndex = 0
		local ring = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = f })
		new("UIStroke", { Color = C.GOLD, Thickness = 1.5, Transparency = 0.1, Parent = ring })
	end
	txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = textSize or 16, TextColor3 = color or (if on then C.GOLD else C.DIM), Parent = f })
	local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
	UIKit.hover(f, hit)
	hit.Activated:Connect(onClick)
	return f
end

---------------------------------------------------------------- 칸(공용 ItemCell: 모양 · 마우스 올리면 자세히)
local look, cell, grid, hideTip = ItemCell.look, ItemCell.cell, ItemCell.grid, ItemCell.hideTip

---------------------------------------------------------------- 가방(오른쪽 판)
local function offered(k: string, key: any): number?
	if not state then
		return nil
	end
	for _, l in state.me.lines do
		if l.k == k and (l.uid == key or l.id == key or l.g == key) then
			return l.n or 1
		end
	end
	return nil
end

local function bagEntries(): { any }
	return ItemCell.bagEntries(tab, offered, state and state.myEss)
end

local function drawQty(parent)
	-- 아래 수량 줄: 이름 · 가진 수 / −10 −1 [n] +1 +10 전부 / 올리기
	local q = qty
	local bar = UIKit.panel({ small = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 118), Parent = parent })
	txt({ Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 22), TextSize = 16, TextXAlignment = L, Parent = bar,
		Text = string.format('%s  <font color="#A09A8E">가진 %s개</font>', q.name, comma(q.held)) })
	local function set(n: number)
		q.n = math.clamp(n, 0, q.held)
		render()
	end
	local bx = 14
	for _, d in { -10, -1 } do
		button(bar, UDim2.fromOffset(bx, 38), UDim2.fromOffset(58, 32), tostring(d), function()
			set(q.n + d)
		end, C.TEXT, false, 15)
		bx += 64
	end
	local box = new("TextBox", {
		Position = UDim2.fromOffset(bx, 38), Size = UDim2.fromOffset(110, 32), BackgroundColor3 = C.WELL, BorderSizePixel = 0,
		Text = tostring(q.n), TextColor3 = C.GOLD, TextSize = 18, Font = Enum.Font.GothamBold, ClearTextOnFocus = false, Parent = bar,
	})
	new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = box })
	box.FocusLost:Connect(function()
		set(math.floor(tonumber((box.Text:gsub("[^%d]", ""))) or 0))
	end)
	bx += 116
	for _, d in { 1, 10 } do
		button(bar, UDim2.fromOffset(bx, 38), UDim2.fromOffset(58, 32), "+" .. d, function()
			set(q.n + d)
		end, C.TEXT, false, 15)
		bx += 64
	end
	button(bar, UDim2.fromOffset(bx, 38), UDim2.fromOffset(70, 32), "전부", function()
		set(q.held)
	end, C.TEXT, false, 15)
	button(bar, UDim2.fromOffset(14, 78), UDim2.new(1, -120, 0, 32), if q.n > 0 then string.format("%s개 올리기", comma(q.n)) else "내리기", function()
		Remotes.TradeAction:FireServer("add", { k = q.k, id = q.id, g = q.g, n = q.n })
		qty = nil
		render()
	end, C.GOLD, true, 16)
	button(bar, UDim2.new(1, -98, 0, 78), UDim2.fromOffset(84, 32), "닫기", function()
		qty = nil
		render()
	end, C.DIM, false, 14)
end

local function drawBag()
	local body = win.sideBody
	body:ClearAllChildren()
	local tabs = { { "gear", "장비" }, { "ess", "정수" }, { "mat", "소재" }, { "treasure", "보물" } }
	for i, t in tabs do
		button(body, UDim2.fromOffset((i - 1) * 98, 0), UDim2.fromOffset(92, 36), t[2], function()
			if tab ~= t[1] then
				tab = t[1]
				qty = nil
				render()
			end
		end, nil, tab == t[1], 15)
	end
	local gridH = if qty then -(46 + 128) else -46
	local sc = grid(body, UDim2.fromOffset(0, 46), UDim2.new(1, 0, 1, gridH))
	local list = bagEntries()
	if #list == 0 then
		txt({ Size = UDim2.fromOffset(420, CELL), Text = if tab == "ess" then "흡수하지 않은 정수가 없다" else "거래할 물건이 없다", TextSize = 15, TextColor3 = C.DIM, TextXAlignment = L, Parent = sc })
	end
	for i, e in list do
		local mark = if e.equipped then "착용" elseif e.used then "올림" else ""
		cell(sc, e.line, i, function()
			if e.equipped then
				Toast.show("착용 중인 장비는 벗고 올려야 한다", "warn")
				return
			end
			if e.stack then
				local lk = look(e.line)
				local name = if e.line.k == "stone" then Manastones.name(e.line.g) else Items.name(e.line.id)
				local mid = e.line.k == "item" and Materials.fromItemId(e.line.id)
				if mid then
					name = Materials.list[mid].name
				end
				qty = { k = e.line.k, id = e.line.id, g = e.line.g, name = name, color = lk.color, held = e.line.n, n = offered(e.line.k, e.line.id or e.line.g) or 1 }
				render()
				return
			end
			if e.used then
				return
			end
			Remotes.TradeAction:FireServer("add", { k = e.line.k, uid = e.line.uid })
		end, e.equipped or e.used, mark)
	end
	if qty then
		drawQty(body)
	end
	win.setSideSub(if tab == "gear" then "착용 중인 장비는 못 올림" elseif tab == "ess" then "흡수 전 정수" else "개수 정해서 올림")
end

---------------------------------------------------------------- 거래(왼쪽 판)
local function drawSide(parent, side, mine: boolean, x: number, w: number)
	local col = new("Frame", { Position = UDim2.fromOffset(x, 0), Size = UDim2.new(0, w, 1, -120), BackgroundTransparency = 1, Parent = parent })
	local status = if side.confirm then '<font color="#96C878">확정함</font>' elseif side.ready then '<font color="#96C878">준비 완료</font>' else '<font color="#A09A8E">고르는 중</font>'
	txt({ Size = UDim2.new(1, 0, 0, 30), TextSize = 18, TextColor3 = if mine then C.GOLD else C.TEXT, TextXAlignment = L, Parent = col,
		Text = (if mine then "내가 줄 것" else side.name .. "이(가) 줄 것") })
	txt({ Size = UDim2.new(1, 0, 0, 30), TextSize = 15, TextXAlignment = R, Parent = col, Text = status })
	local sc = grid(col, UDim2.fromOffset(0, 38), UDim2.new(1, 0, 1, -38 - 58))
	if #side.lines == 0 then
		txt({ Size = UDim2.fromOffset(w - 30, CELL), Text = if mine then "오른쪽 가방에서 눌러 올린다" else "아직 올린 게 없다", TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, Parent = sc })
	end
	for i, l in side.lines do
		cell(sc, l, i, if mine then function()
			Remotes.TradeAction:FireServer("remove", i)
		end else nil)
	end
	-- 골드 줄
	local g = UIKit.panel({ small = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 50), Parent = col })
	UIKit.coin(g, UDim2.fromOffset(14, 13), 24)
	txt({ Position = UDim2.fromOffset(48, 0), Size = UDim2.fromOffset(60, 50), Text = "골드", TextSize = 16, TextColor3 = C.DIM, TextXAlignment = L, Parent = g })
	if mine then
		local box = new("TextBox", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -86, 0.5, 0), Size = UDim2.new(1, -206, 0, 34), BackgroundColor3 = C.WELL, BorderSizePixel = 0,
			Text = comma(side.gold), TextColor3 = C.GOLD, TextSize = 19, Font = Enum.Font.GothamBold, TextXAlignment = R, ClearTextOnFocus = false, Parent = g,
		})
		new("UIPadding", { PaddingRight = UDim.new(0, 10), Parent = box })
		new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = box })
		box.FocusLost:Connect(function()
			Remotes.TradeAction:FireServer("gold", math.floor(tonumber((box.Text:gsub("[^%d]", ""))) or 0))
		end)
		button(g, UDim2.new(1, -78, 0.5, -17), UDim2.fromOffset(66, 34), "전부", function()
			Remotes.TradeAction:FireServer("gold", player:GetAttribute("Gold") or 0)
		end, C.TEXT, false, 14)
	else
		txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 0), Size = UDim2.new(1, -120, 1, 0), Text = comma(side.gold) .. " G", TextSize = 20, TextColor3 = C.GOLD, TextXAlignment = R, Parent = g })
	end
	-- 준비(내 쪽만 버튼)
	if mine then
		button(col, UDim2.new(0, 0, 1, 8), UDim2.new(1, 0, 0, 44), if side.ready then "준비 풀기" else "준비", function()
			Remotes.TradeAction:FireServer("ready", not side.ready)
		end, if side.ready then C.GOOD else C.GOLD, not side.ready, 18)
	else
		local f = UIKit.panel({ small = true, Position = UDim2.new(0, 0, 1, 8), Size = UDim2.new(1, 0, 0, 44), Parent = col })
		txt({ Size = UDim2.fromScale(1, 1), TextSize = 16, Parent = f, Text = if side.ready then '<font color="#96C878">준비 완료</font>' else '<font color="#A09A8E">준비 기다리는 중</font>' })
	end
end

local function drawTrade()
	local body = win.body
	body:ClearAllChildren()
	local me, them = state.me, state.them
	win.setSub(string.format("%s ↔ %s", me.name, them.name))
	local w = math.floor((964 - 24) / 2) -- 판 안쪽 너비(1000 − 36)를 둘로(UIScale 영향 없게 고정값)
	drawSide(body, me, true, 0, w)
	drawSide(body, them, false, w + 24, w)
	-- 맨 아래: 거래 확정
	local both = me.ready and them.ready
	local waitLeft = (state.wait or 0) - (os.clock() - (state.at or os.clock()))
	local label, on, color
	if me.confirm then
		label, on, color = "상대 확정 기다리는 중", false, C.DIM
	elseif not both then
		label, on, color = "둘 다 준비하면 확정할 수 있다", false, C.DIM
	elseif waitLeft > 0 then
		label, on, color = string.format("거래 확정 (%.1f)", waitLeft), false, C.DIM
	else
		label, on, color = "거래 확정", true, C.GOLD
	end
	button(body, UDim2.new(0, 0, 1, -44), UDim2.new(1, 0, 0, 44), label, function()
		if on then
			Remotes.TradeAction:FireServer("confirm")
		end
	end, color, on, 19)
	if both and waitLeft > 0 and not me.confirm then
		task.delay(0.1, function()
			if win and win.gui.Parent and state then
				render()
			end
		end)
	end
end

render = function()
	if not win or not win.gui.Parent or not state then
		return
	end
	hideTip()
	drawTrade()
	drawBag()
end

local function openWindow()
	if win and win.gui.Parent then
		return
	end
	tab, qty = "gear", nil
	closingByServer = false
	win = Window.open({
		name = "TradeWindow", title = "거래", W = 1000, H = 720, camera = ShoulderCamera,
		side = { W = 560, title = "가방" },
		onClose = function()
			hideTip()
			if not closingByServer and state then
				Remotes.TradeAction:FireServer("cancel")
			end
			state = nil
			win = nil
		end,
	})
	table.insert(win.conns, SmithClient.changed:Connect(function()
		if state then
			render()
		end
	end))
	table.insert(win.conns, player:GetAttributeChangedSignal("Manastone"):Connect(function()
		if state then
			render()
		end
	end))
	win.show()
	Remotes.EquipAction:FireServer("sync")
end

---------------------------------------------------------------- 요청 받기(화면 위 작은 판)
local hud = nil
local reqFrame = nil

local function jobName(id: string?): string
	local j = Jobs.list[id or ""]
	return j and j.name or "무직"
end

local function closeRequest(answer: string?, from: number?)
	if reqFrame then
		reqFrame:Destroy()
		reqFrame = nil
	end
	if answer and from then
		Remotes.TradeAction:FireServer(answer, from)
	end
end

local function showRequest(r)
	closeRequest()
	local f = UIKit.panel({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 246), Size = UDim2.fromOffset(420, 112), Parent = hud })
	reqFrame = f
	txt({ Position = UDim2.fromOffset(16, 10), Size = UDim2.new(1, -32, 0, 24), TextSize = 17, TextXAlignment = L, Parent = f,
		Text = string.format('<font color="#D6B46C">%s</font>님이 거래를 요청했다', r.name) })
	txt({ Position = UDim2.fromOffset(16, 34), Size = UDim2.new(1, -32, 0, 18), TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = f,
		Text = string.format("Lv %d · %s", r.level or 1, jobName(r.job)) })
	button(f, UDim2.fromOffset(16, 60), UDim2.fromOffset(180, 36), "수락", function()
		closeRequest("accept", r.from)
	end, C.GOLD, false, 16)
	button(f, UDim2.new(1, -196, 0, 60), UDim2.fromOffset(180, 36), "거절", function()
		closeRequest("decline", r.from)
	end, C.DIM, false, 16)
	local timer = new("Frame", { Position = UDim2.new(0, 6, 1, -6), Size = UDim2.new(1, -12, 0, 2), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = f })
	local t0, dur = os.clock(), r.time or Trade.REQUEST_TIME
	task.spawn(function()
		while reqFrame == f do
			local left = 1 - (os.clock() - t0) / dur
			if left <= 0 then
				closeRequest("decline", r.from)
				break
			end
			timer.Size = UDim2.new(left, -12, 0, 2)
			task.wait(0.1)
		end
	end)
end

-- 살펴보기 메뉴(PartyClient)에서 부름
function TradeClient.request(userId: number)
	Remotes.TradeAction:FireServer("request", userId)
end

-- 지금 거래 요청이 될 만한가(버튼 색만 — 진짜 확인은 서버)
function TradeClient.canRequest(target: Player): boolean
	return (player:GetAttribute("Level") or 1) >= Trade.MIN_LEVEL and (target:GetAttribute("Level") or 1) >= Trade.MIN_LEVEL
		and not player:GetAttribute("RunFloor") and not target:GetAttribute("RunFloor")
end

function TradeClient.start()
	hud = new("ScreenGui", { Name = "TradeHud", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 9, Parent = player:WaitForChild("PlayerGui") })
	Remotes.TradeSync.OnClientEvent:Connect(function(e)
		if type(e) ~= "table" then
			return
		end
		if e.request then
			showRequest(e.request)
		elseif e.trade then
			closeRequest()
			state = e.trade
			state.at = os.clock()
			if not win or not win.gui.Parent then
				openWindow()
			end
			render()
		elseif e.closed then
			local was = state ~= nil
			state = nil
			if win and win.gui.Parent then
				closingByServer = true
				win.close()
			end
			if was and e.closed ~= "done" then
				Toast.show(e.closed, "warn")
			end
		end
	end)
end

return TradeClient
