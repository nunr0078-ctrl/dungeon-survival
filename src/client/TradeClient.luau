-- 1:1 거래 창 (7단계, 12-11 사용자 확정: 시안 B2 — 넓은 거래 판 + 오른쪽 가방 판)
--   왼쪽 판: 「내가 줄 것」 · 「상대가 줄 것」 두 칸(칸 수 제한 없음, 넘치면 아래로) + 골드 + 준비 → 아래 「거래 확정」
--   오른쪽 판: 내 가방(장비 · 정수 · 소재 · 보물). 누르면 올라감. 묶음(마석·소재·보물)은 아래 수량 줄에서 개수 정해 올림
--   칸에 마우스를 올리면 그게 뭔지 자세히(12-11 사용자). 칸 그림은 지금은 선으로 그린 아이콘 — 나중에 그림으로 바꿈
--   요청 받기: 화면 위 작은 판(수락/거절, 30초)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local Essences = require(ReplicatedStorage.Shared.Config.Essences)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Treasures = require(ReplicatedStorage.Shared.Config.Treasures)
local Items = require(ReplicatedStorage.Shared.Config.Items)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Trade = require(ReplicatedStorage.Shared.Config.Trade)
local Window = require(script.Parent.Window)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local SmithClient = require(script.Parent.SmithClient)
local GearUI = require(script.Parent.GearUI)
local Toast = require(script.Parent.Toast)

local new = UIKit.new
local C = UIKit.C
local L, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local TradeClient = {}
local player = Players.LocalPlayer

local CELL, GAP = 74, 10
local state = nil -- 서버가 보낸 거래 상태 { id, me, them, wait, myEss }
local win = nil
local closingByServer = false
local tab = "gear"
local qty = nil -- 수량 줄: { k, id?, g?, name, color, icon, held, n }
local tip = nil -- 마우스 설명 판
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

---------------------------------------------------------------- 칸 하나의 모양·설명
local ESS_GRADE = function(g: number): Color3
	return if g <= 5 then UIKit.gradeColor(g) else C.TEXT
end

local function essColor(id: string, ci: number?): (Color3, string)
	local def = Essences.list[id]
	local c = def and def.colors and def.colors[ci or 1]
	return (c and c.color) or C.GEM, (c and c.name) or ""
end

-- 거래 줄/가방 칸 → { icon, color, corner(오른쪽 위 글자), tip = function(parent) }
local function look(line)
	if line.k == "gear" then
		local it = line.it
		if not it then
			return { icon = "treasure", color = C.DIM, corner = "" }
		end
		return { icon = it.slot, color = GearUI.color(it), corner = if (it.level or 0) > 0 then "+" .. it.level else "" }
	elseif line.k == "ess" then
		local e = line.ess or {}
		local col = essColor(e.id or "", e.color)
		return { icon = "essence", color = col, corner = "" }
	elseif line.k == "stone" then
		return { icon = "treasure", color = if line.g <= 5 then UIKit.gradeColor(line.g) else C.GEM, corner = "×" .. comma(line.n or 0) }
	else
		local id = line.id or ""
		local mid = Materials.fromItemId(id)
		if mid then
			local m = Materials.list[mid]
			local t = Equipment.TIERS[m.tier]
			return { icon = "mat_" .. m.kind, color = t and t.color or C.TEXT, corner = "×" .. comma(line.n or 0) }
		end
		local tr = Treasures.list[id]
		local info = Items.list[id]
		return { icon = "treasure", color = (tr and tr.color) or (info and info.color) or C.GOLD, corner = "×" .. comma(line.n or 0) }
	end
end

local function tipLines(line): { { string } }
	-- { {글, 크기, 색} } 줄들
	local out = {}
	local function add(text: string, size: number, color: Color3?)
		table.insert(out, { text, size, color or C.TEXT })
	end
	if line.k == "gear" and line.it then
		local it = line.it
		add(GearUI.subline(it) .. " · 아이템 레벨 " .. Equipment.itemLevel(it), 13, C.DIM)
		add(GearUI.name(it), 19, GearUI.color(it))
		for _, r in GearUI.compare(it, nil) do
			add(r.k .. "  " .. r.text, 14)
		end
		local n = it.numbers and Equipment.NUMBERS_BY_NO[it.numbers]
		if n then
			add(n.desc, 13, Equipment.NUMBERS_COLOR)
		end
	elseif line.k == "ess" and line.ess then
		local def = Essences.list[line.ess.id]
		local col, cname = essColor(line.ess.id, line.ess.color)
		if def then
			add(string.format("흡수 전 정수 · %d등급%s", def.grade, if cname ~= "" then " · " .. cname else ""), 13, C.DIM)
			add(def.name .. "의 정수", 19, col)
			local parts = {}
			for k, v in def.stats or {} do
				table.insert(parts, string.format("%s %s%d", k, if v >= 0 then "+" else "", v))
			end
			table.sort(parts)
			if #parts > 0 then
				add(table.concat(parts, " · "), 14)
			end
			if def.passive then
				add("패시브 「" .. def.passive.name .. "」 " .. (def.passive.desc or ""), 13, ESS_GRADE(def.grade))
			end
		end
	elseif line.k == "stone" then
		add("마석 · 강화·제작·승계 재료", 13, C.DIM)
		add(Manastones.name(line.g), 19, if line.g <= 5 then UIKit.gradeColor(line.g) else C.GEM)
		add(string.format("%s개 · 상점가 개당 %s G", comma(line.n or 0), comma(Manastones.PRICE[line.g] or 0)), 14)
	elseif line.k == "item" then
		local id = line.id or ""
		local mid = Materials.fromItemId(id)
		local tr = Treasures.list[id]
		local info = Items.list[id]
		if mid then
			local m = Materials.list[mid]
			add(string.format("장비 소재 · %d단계", m.tier), 13, C.DIM)
			add(m.name, 19, look(line).color)
		else
			add(if tr then "희귀 보물" else "소재", 13, C.DIM)
			add(Items.name(id), 19, look(line).color)
			if tr and tr.use then
				add("쓰임: " .. tr.use, 13)
			elseif info and info.desc then
				add(info.desc, 13)
			end
		end
		add(comma(line.n or 0) .. "개", 14)
	end
	return out
end

local function hideTip()
	if tip then
		tip:Destroy()
		tip = nil
	end
end

local function showTip(line)
	hideTip()
	if not win or not win.gui.Parent then
		return
	end
	local rows = tipLines(line)
	if #rows == 0 then
		return
	end
	local W = 320
	local f = UIKit.panel({ small = true, Size = UDim2.fromOffset(W, 40), ZIndex = 50, Parent = win.gui })
	f.Name = "TradeTip"
	local inner = new("Frame", { Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 51, Parent = f })
	new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = inner })
	for i, r in rows do
		txt({ LayoutOrder = i, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = r[1], TextSize = r[2], TextColor3 = r[3], TextXAlignment = L, TextWrapped = true, ZIndex = 52, Parent = inner })
	end
	tip = f
	local function place()
		if tip ~= f or not f.Parent then
			return
		end
		f.Size = UDim2.fromOffset(W, inner.AbsoluteSize.Y + 20)
		local m = UserInputService:GetMouseLocation()
		local vs = workspace.CurrentCamera.ViewportSize
		local x = m.X + 18
		local yy = m.Y + 14
		if x + W > vs.X - 8 then
			x = m.X - W - 12
		end
		if yy + f.AbsoluteSize.Y > vs.Y - 8 then
			yy = vs.Y - 8 - f.AbsoluteSize.Y
		end
		f.Position = UDim2.fromOffset(x, yy)
	end
	place()
	task.spawn(function()
		while tip == f and f.Parent do
			place()
			RunService.RenderStepped:Wait()
		end
	end)
end

-- 아이콘 칸 하나
local function cell(parent, line, order: number, onClick, dim: boolean?, mark: string?)
	local lk = look(line)
	local f = new("Frame", { LayoutOrder = order, BackgroundColor3 = C.SLOT, BorderSizePixel = 0, Parent = parent })
	new("UIStroke", { Color = Color3.fromRGB(58, 53, 44), Thickness = 1, Parent = f })
	GearUI.icon(f, lk.icon, lk.color, 40, UDim2.fromScale(0.5, 0.48))
	txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 2), Size = UDim2.fromOffset(60, 15), Text = lk.corner, TextSize = 12, TextColor3 = C.GOLD, TextXAlignment = R, ZIndex = 4, Parent = f })
	new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = lk.color, BorderSizePixel = 0, ZIndex = 3, Parent = f })
	if dim then
		new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 5, Parent = f })
	end
	if mark and mark ~= "" then
		txt({ Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(40, 15), Text = mark, TextSize = 11, TextColor3 = C.GOOD, TextXAlignment = L, ZIndex = 6, Parent = f })
	end
	local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
	UIKit.hover(f, hit)
	hit.MouseEnter:Connect(function()
		showTip(line)
	end)
	hit.MouseLeave:Connect(function()
		if tip then
			hideTip()
		end
	end)
	if onClick then
		hit.Activated:Connect(function()
			hideTip()
			onClick()
		end)
	end
	return f
end

local function grid(parent, pos: UDim2, size: UDim2)
	local well = new("Frame", { Position = pos, Size = size, BackgroundColor3 = C.WELL, BorderSizePixel = 0, Parent = parent })
	new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = well })
	local sc = new("ScrollingFrame", {
		Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -14, 1, -20), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = well,
	})
	new("UIGridLayout", { CellSize = UDim2.fromOffset(CELL, CELL), CellPadding = UDim2.fromOffset(GAP, GAP), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sc })
	return sc
end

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
	local list = {}
	local d = SmithClient.data
	if tab == "gear" then
		local eq = {}
		for _, u in d.equipped do
			eq[u] = true
		end
		for _, it in d.equipment do
			table.insert(list, { line = { k = "gear", uid = it.uid, it = it }, equipped = eq[it.uid] == true, used = offered("gear", it.uid) ~= nil })
		end
		table.sort(list, function(a, b)
			local ta = if a.line.it.numbers then 7 else a.line.it.tier or 1
			local tb = if b.line.it.numbers then 7 else b.line.it.tier or 1
			if a.equipped ~= b.equipped then
				return not a.equipped
			end
			return if ta ~= tb then ta > tb else (a.line.it.level or 0) > (b.line.it.level or 0)
		end)
	elseif tab == "ess" then
		for _, e in (state and state.myEss) or {} do
			table.insert(list, { line = { k = "ess", uid = e.uid, ess = e }, used = offered("ess", e.uid) ~= nil })
		end
	elseif tab == "mat" then
		local held = Manastones.held(player)
		for g = 1, 9 do
			if held[g] then
				table.insert(list, { line = { k = "stone", g = g, n = held[g] }, stack = true, used = offered("stone", g) ~= nil })
			end
		end
		for id, c in d.items or {} do
			if Items.list[id] and Items.list[id].material and c > 0 then
				table.insert(list, { line = { k = "item", id = id, n = c }, stack = true, used = offered("item", id) ~= nil })
			end
		end
		local mats = {}
		for mid, c in d.mats do
			if c > 0 and Materials.list[mid] then
				table.insert(mats, { line = { k = "item", id = Materials.itemId(mid), n = c }, stack = true, used = offered("item", Materials.itemId(mid)) ~= nil, tier = Materials.list[mid].tier })
			end
		end
		table.sort(mats, function(a, b)
			return if a.tier ~= b.tier then a.tier > b.tier else a.line.id < b.line.id
		end)
		for _, e in mats do
			table.insert(list, e)
		end
	else
		for id, c in d.items or {} do
			if Treasures.list[id] and c > 0 then
				table.insert(list, { line = { k = "item", id = id, n = c }, stack = true, used = offered("item", id) ~= nil })
			end
		end
		table.sort(list, function(a, b)
			return a.line.id < b.line.id
		end)
	end
	return list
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
