-- 아이템 칸 공용 (12-11 거래·거래소): 칸 모양(선 아이콘 — 나중에 그림으로 바꿀 자리는 여기 한곳) · 마우스 올리면 자세히 · 가방 탭 목록
--   줄(line) 꼴: { k = "gear", it } · { k = "ess", ess = {id, color} } · { k = "stone", g, n } · { k = "item", id, n }
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local Essences = require(ReplicatedStorage.Shared.Config.Essences)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Treasures = require(ReplicatedStorage.Shared.Config.Treasures)
local Items = require(ReplicatedStorage.Shared.Config.Items)
local SmithClient = require(script.Parent.SmithClient)
local GearUI = require(script.Parent.GearUI)

local new = UIKit.new
local C = UIKit.C
local L, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local ItemCell = {}
local player = Players.LocalPlayer

ItemCell.CELL, ItemCell.GAP = 74, 10
local CELL, GAP = ItemCell.CELL, ItemCell.GAP
local tip = nil -- 마우스 설명 판(한 번에 하나)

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
ItemCell.comma = comma

local ESS_GRADE = function(g: number): Color3
	return if g <= 5 then UIKit.gradeColor(g) else C.TEXT
end

local function essColor(id: string, ci: number?): (Color3, string)
	local def = Essences.list[id]
	local c = def and def.colors and def.colors[ci or 1]
	return (c and c.color) or C.GEM, (c and c.name) or ""
end

-- 거래 줄/가방 칸 → { icon, color, corner(오른쪽 위 글자), tip = function(parent) }
function ItemCell.look(line)
	if line.k == "gear" then
		local it = line.it
		if not it then
			return { icon = "treasure", color = C.DIM, corner = "" }
		end
		return { icon = it.slot, color = GearUI.color(it), corner = if (it.level or 0) > 0 then "+" .. it.level else "" }
	elseif line.k == "ess" then
		local e = line.ess or {}
		local col = essColor(e.id or "", e.color)
		local def = Essences.list[e.id or ""]
		return { icon = if def and def.rainbow then "essence_rainbow" else "essence", color = col, corner = "" }
	elseif line.k == "stone" then
		return { art = "stone_" .. tostring(line.g), icon = "treasure", color = if line.g <= 5 then UIKit.gradeColor(line.g) else C.GEM, corner = "×" .. comma(line.n or 0) }
	else
		local id = line.id or ""
		local mid = Materials.fromItemId(id)
		if mid then
			local m = Materials.list[mid]
			local t = Equipment.TIERS[m.tier]
			return { art = id, icon = "mat_" .. m.kind, color = t and t.color or C.TEXT, corner = "×" .. comma(line.n or 0) }
		end
		local tr = Treasures.list[id]
		local info = Items.list[id]
		return { art = id, icon = "treasure", color = (tr and tr.color) or (info and info.color) or C.GOLD, corner = "×" .. comma(line.n or 0) }
	end
end

function ItemCell.tipLines(line): { { string } }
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
			add(m.name, 19, ItemCell.look(line).color)
		else
			add(if tr then "희귀 보물" else "소재", 13, C.DIM)
			add(Items.name(id), 19, ItemCell.look(line).color)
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

function ItemCell.hideTip()
	if tip then
		tip:Destroy()
		tip = nil
	end
end

-- gui: 설명 판을 붙일 화면(창의 ScreenGui)
function ItemCell.showTip(line, gui: Instance?)
	ItemCell.hideTip()
	if not gui or not gui.Parent then
		return
	end
	local rows = ItemCell.tipLines(line)
	if #rows == 0 then
		return
	end
	local W = 320
	local f = UIKit.panel({ small = true, Size = UDim2.fromOffset(W, 40), ZIndex = 50, Parent = gui })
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

-- 아이콘 칸 하나(마우스 올리면 자세히)
function ItemCell.cell(parent, line, order: number, onClick, dim: boolean?, mark: string?)
	local lk = ItemCell.look(line)
	local f = new("Frame", { LayoutOrder = order, BackgroundColor3 = C.SLOT, BorderSizePixel = 0, Parent = parent })
	new("UIStroke", { Color = Color3.fromRGB(58, 53, 44), Thickness = 1, Parent = f })
	if line.k == "gear" and line.it then
		-- 12-18 밤: 무기·방패는 게임 3D 모델을 찍은 그림으로 칸을 꽉 채우고, 강화 수치는 오른쪽 아래 +N(강마다 숫자 색)
		GearUI.itemArt(f, line.it, lk.icon, lk.color, 40, UDim2.fromScale(0.5, 0.48), 2)
		GearUI.levelLabel(f, line.it.level, CELL, 6)
	else
		GearUI.stuffArt(f, lk.art, lk.icon, lk.color, 40, UDim2.fromScale(0.5, 0.48))
		txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 2), Size = UDim2.fromOffset(60, 15), Text = lk.corner, TextSize = 12, TextColor3 = C.GOLD, TextXAlignment = R, ZIndex = 4, Parent = f })
	end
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
		ItemCell.showTip(line, f:FindFirstAncestorOfClass("ScreenGui"))
	end)
	hit.MouseLeave:Connect(function()
		if tip then
			ItemCell.hideTip()
		end
	end)
	if onClick then
		hit.Activated:Connect(function()
			ItemCell.hideTip()
			onClick()
		end)
	end
	return f
end

function ItemCell.grid(parent, pos: UDim2, size: UDim2)
	local well = new("Frame", { Position = pos, Size = size, BackgroundColor3 = C.WELL, BorderSizePixel = 0, Parent = parent })
	new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = well })
	local sc = new("ScrollingFrame", {
		Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -14, 1, -20), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = well,
	})
	new("UIGridLayout", { CellSize = UDim2.fromOffset(CELL, CELL), CellPadding = UDim2.fromOffset(GAP, GAP), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sc })
	return sc
end

-- 가방 탭(gear·ess·mat·treasure)의 칸 목록. offered(k, key) → 이미 올린 개수(없으면 nil). myEss: 흡수 전 정수 목록(서버가 보냄)
function ItemCell.bagEntries(tab: string, offered: (string, any) -> number?, myEss: { any }?): { any }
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
		for _, e in myEss or {} do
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


return ItemCell
