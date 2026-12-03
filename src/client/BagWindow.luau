-- 가방 창 (12-04 컨펌 시안 A-1): 아이콘 칸 8×5(넘치면 아래로 넘김) + 오른쪽 자세히(착용 중인 것과 비교)
--   탭: 장비 · 소재 · 소모품 · 보물 / 정렬: 단계순 ↔ 부위순. 단축키 없음(메뉴 「가방」 버튼)
--   제목 줄: 무게 / 들 수 있는 무게(근력 연동, 넘치면 빨갛게·이동 %). 아래 설명 줄 같은 군더더기는 붙이지 않는다(12-04)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local Treasures = require(ReplicatedStorage.Shared.Config.Treasures)
local Items = require(ReplicatedStorage.Shared.Config.Items)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Window = require(script.Parent.Window)
local SmithClient = require(script.Parent.SmithClient)
local GearUI = require(script.Parent.GearUI)

local new = UIKit.new
local C = UIKit.C
local L, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local player = Players.LocalPlayer

local BagWindow = {}

local COLS, CELL, GAP = 8, 62, 6
local SLOT_ORDER = { weapon = 1, shield = 2, helm = 3, armor = 4, gloves = 5, legs = 6, boots = 7, ring = 8 }

local function txt(props)
	return UIKit.outline(UIKit.text(props))
end

local function comma(n: number): string
	local s = tostring(math.floor(n))
	local k
	repeat
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end

local function fmtW(w: number): string
	return if math.abs(w - math.floor(w + 0.5)) < 0.05 then tostring(math.floor(w + 0.5)) else string.format("%.1f", w)
end

local function equippedIn(slot: string)
	local uid = SmithClient.data.equipped[slot]
	if not uid then
		return nil
	end
	for _, it in SmithClient.data.equipment do
		if it.uid == uid then
			return it
		end
	end
	return nil
end

local function isEquipped(uid: string): boolean
	for _, u in SmithClient.data.equipped do
		if u == uid then
			return true
		end
	end
	return false
end

-- 탭별 칸 목록: { key, kind("gear"|"mat"|"item"), it/id, icon, color, lv, eq, count }
local function entries(tab: string, sortBy: string)
	local list = {}
	if tab == "gear" then
		for _, it in SmithClient.data.equipment do
			table.insert(list, { key = it.uid, kind = "gear", it = it, icon = it.slot, color = GearUI.color(it), lv = if (it.level or 0) > 0 then "+" .. it.level else "", eq = if isEquipped(it.uid) then "E" else "" })
		end
		table.sort(list, function(a, b)
			local ta = if a.it.numbers then 7 else a.it.tier or 1
			local tb = if b.it.numbers then 7 else b.it.tier or 1
			local sa, sb = SLOT_ORDER[a.it.slot] or 9, SLOT_ORDER[b.it.slot] or 9
			if sortBy == "slot" and sa ~= sb then
				return sa < sb
			end
			if ta ~= tb then
				return ta > tb
			end
			if sa ~= sb then
				return sa < sb
			end
			return (a.it.level or 0) > (b.it.level or 0)
		end)
	elseif tab == "mat" then
		for id, c in SmithClient.data.mats do
			local m = Materials.list[id]
			if m then
				local t = Equipment.TIERS[m.tier]
				table.insert(list, { key = id, kind = "mat", id = id, icon = "mat_" .. m.kind, color = t and t.color or C.TEXT, lv = "×" .. c, eq = "", tier = m.tier, count = c })
			end
		end
		table.sort(list, function(a, b)
			return if a.tier ~= b.tier then a.tier > b.tier else a.id < b.id
		end)
	else
		for id, c in SmithClient.data.items or {} do
			local tr = Treasures.list[id]
			if (tab == "treasure") == (tr ~= nil) then
				table.insert(list, { key = id, kind = "item", id = id, icon = "treasure", color = tr and tr.color or C.GOLD, lv = "×" .. c, eq = "", count = c })
			end
		end
		table.sort(list, function(a, b)
			return a.id < b.id
		end)
	end
	return list
end

function BagWindow.open(camera, onClose)
	local win = Window.open({ name = "BagWindow", title = "가방", W = 960, H = 620, camera = camera, onClose = onClose })
	local body = win.body
	local tab, sortBy, selected = "gear", "tier", nil
	local render

	local function button(parent, props, text: string, on: boolean, onClick)
		local f = UIKit.panel({ small = true, Position = props.pos, Size = props.size, Parent = parent })
		if on then
			UIKit.wash(f, C.GOLD, 0.6, 1, 90).ZIndex = 0
		end
		local t = txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = props.textSize or 15, TextColor3 = if on then C.GOLD else props.color or C.DIM, Parent = f })
		t.RichText = true
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
		hit.Activated:Connect(onClick)
		return f
	end

	local function detail(parent, e)
		local y = 0
		local function line(text: string, size: number, color: Color3?, h: number?)
			local t = txt({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, h or size + 8), Text = text, TextSize = size, TextColor3 = color or C.TEXT, TextXAlignment = L, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = parent })
			t.RichText = true
			y += (h or size + 8) + 2
			return t
		end
		if not e then
			line("칸을 누르면 여기에 자세히 나옵니다.", 15, C.DIM, 40)
			return
		end
		if e.kind == "gear" then
			local it = e.it
			line(GearUI.subline(it), 13, C.DIM)
			line(GearUI.name(it), 21, GearUI.color(it), 30)
			local wdef = it.slot == "weapon" and Equipment.WEAPONS[it.kind or ""]
			if wdef and wdef.style and not (it.kind == "bow" or it.kind == "staff") then
				line(wdef.style, 13, C.TEXT, 34)
			end
			new("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.INNER, BorderSizePixel = 0, Parent = parent })
			y += 8
			local cur = equippedIn(it.slot)
			local on = cur and cur.uid == it.uid
			if cur and not on then
				line("착용 중인 " .. GearUI.name(cur) .. "와(과) 비교", 13, C.DIM, 34)
			elseif on then
				line("지금 착용 중", 13, C.GOOD)
			end
			for _, r in GearUI.compare(it, if on then nil else cur) do
				local row = new("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = parent })
				txt({ Size = UDim2.fromScale(0.45, 1), Text = r.k, TextSize = 14, TextXAlignment = L, Parent = row })
				txt({ Position = UDim2.fromScale(0.45, 0), Size = UDim2.fromScale(0.55, 1), Text = r.text, TextSize = 14, TextColor3 = r.color, TextXAlignment = R, Parent = row })
				y += 24
			end
			local n = it.numbers and Equipment.NUMBERS_BY_NO[it.numbers]
			if n then
				y += 4
				line(n.desc, 13, Equipment.NUMBERS_COLOR, 36)
			end
			local job = player:GetAttribute("Job") or ""
			if it.slot == "weapon" and not (Equipment.JOB_WEAPONS[job] or {})[it.kind] then
				line("지금 직업은 이 무기를 쓸 수 없습니다", 13, GearUI.BAD)
			elseif it.slot == "shield" and not Equipment.JOB_SHIELD[job] then
				line("지금 직업은 방패를 쓸 수 없습니다", 13, GearUI.BAD)
			end
			-- 버튼
			local bar = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, Parent = parent })
			button(bar, { pos = UDim2.fromOffset(0, 0), size = UDim2.new(1, -96, 1, 0), textSize = 17 }, if on then "해제" else "착용", true, function()
				if on then
					Remotes.EquipAction:FireServer("unequip", it.slot)
				else
					Remotes.EquipAction:FireServer("equip", it.uid)
				end
			end)
			if not on then
				button(bar, { pos = UDim2.new(1, -88, 0, 0), size = UDim2.new(0, 88, 1, 0), textSize = 14 }, "버리기", false, function()
					Remotes.EquipAction:FireServer("discard", it.uid)
					selected = nil
				end)
			end
		elseif e.kind == "mat" then
			local m = Materials.list[e.id]
			line(string.format("장비 소재 · %d단계 · %s", m.tier, ({ metal = "금속", leather = "가죽", wood = "나무" })[m.kind]), 13, C.DIM)
			line(m.name, 21, e.color, 30)
			line(string.format("가진 수 %d", e.count), 15)
			local use = if m.kind == "metal" then "무기(장검·철퇴·창·단검)·방패·반지·중갑" elseif m.kind == "leather" then "경갑(두건·갑옷·장갑·바지·장화)" else "장궁·지팡이"
			line("대장간에서 만들 수 있는 것: " .. use, 14, C.TEXT, 44)
		else
			local tr = Treasures.list[e.id]
			line(if tr then "희귀 보물" else "아이템", 13, C.DIM)
			line(Items.name(e.id), 21, e.color, 30)
			line(string.format("가진 수 %d", e.count), 15)
			if tr then
				line("쓰임: " .. tr.use, 14, C.TEXT, 40)
				line(string.format("상점 판매가 %s G", comma(tr.price)), 14, C.DIM)
			end
		end
	end

	render = function()
		if not win.gui.Parent then
			return
		end
		-- 다시 그릴 때 칸 목록 스크롤 위치를 지킨다(누를 때마다 맨 위로 튀지 않게)
		local old = body:FindFirstChild("Grid", true)
		local keepY = if old and old:IsA("ScrollingFrame") then old.CanvasPosition.Y else 0
		body:ClearAllChildren()
		local d = SmithClient.data
		local nGear, nMat, nTr, nItem = #d.equipment, 0, 0, 0
		for _ in d.mats do
			nMat += 1
		end
		for id in d.items or {} do
			if Treasures.list[id] then
				nTr += 1
			else
				nItem += 1
			end
		end
		-- 제목 줄: 가방 무게 / 들 수 있는 무게(근력 연동). 넘치면 빨갛게 + 느려진 정도
		local w, cap = player:GetAttribute("Weight") or Equipment.carried(d), player:GetAttribute("WeightCap") or 0
		if cap > 0 and w > cap then
			win.setSub(string.format('<font color="#E2685C">무게 %s / %d · 이동 %d%%</font>', fmtW(w), cap, math.floor(Equipment.weightSpeed(w, cap) * 100 + 0.5)))
		else
			win.setSub(string.format("무게 %s / %d", fmtW(w), cap))
		end
		-- 탭 + 정렬
		for i, t in { { "gear", "장비", nGear }, { "mat", "소재", nMat }, { "item", "소모품", nItem }, { "treasure", "보물", nTr } } do
			button(body, { pos = UDim2.fromOffset((i - 1) * 104, 0), size = UDim2.fromOffset(96, 34), textSize = 15 }, string.format("%s %d", t[2], t[3]), tab == t[1], function()
				if tab ~= t[1] then
					tab, selected = t[1], nil
					render()
				end
			end)
		end
		if tab == "gear" then
			button(body, { pos = UDim2.fromOffset(COLS * (CELL + GAP) + 14 - 120, 0), size = UDim2.fromOffset(120, 34), textSize = 13, color = C.TEXT }, if sortBy == "tier" then "정렬 · 단계순" else "정렬 · 부위순", false, function()
				sortBy = if sortBy == "tier" then "slot" else "tier"
				render()
			end)
		end
		-- 칸
		local list = entries(tab, sortBy)
		local gridW = COLS * (CELL + GAP) - GAP + 20
		local well = new("Frame", { Position = UDim2.fromOffset(0, 46), Size = UDim2.fromOffset(gridW, 5 * (CELL + GAP) - GAP + 20), BackgroundColor3 = C.WELL, BorderSizePixel = 0, Parent = body })
		new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = well })
		local scroll = new("ScrollingFrame", {
			Name = "Grid",
			Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -14, 1, -20), BackgroundTransparency = 1, BorderSizePixel = 0,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = well,
		})
		if keepY > 0 then
			task.defer(function()
				scroll.CanvasPosition = Vector2.new(0, keepY)
			end)
		end
		new("UIGridLayout", { CellSize = UDim2.fromOffset(CELL, CELL), CellPadding = UDim2.fromOffset(GAP, GAP), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
		local count = math.max(40, math.ceil(#list / COLS) * COLS)
		local selEntry = nil
		for i = 1, count do
			local e = list[i]
			local on = e and e.key == selected
			if on then
				selEntry = e
			end
			local cell = new("Frame", { LayoutOrder = i, BackgroundColor3 = if e then C.SLOT else Color3.fromRGB(21, 20, 23), BorderSizePixel = 0, Parent = scroll })
			new("UIStroke", { Color = if on then C.GOLD else Color3.fromRGB(58, 53, 44), Thickness = if on then 2 else 1, Parent = cell })
			if e then
				GearUI.icon(cell, e.icon, e.color, 34, UDim2.fromScale(0.5, 0.48))
				txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 1), Size = UDim2.fromOffset(40, 14), Text = e.lv, TextSize = 12, TextColor3 = C.GOLD, TextXAlignment = R, ZIndex = 4, Parent = cell })
				txt({ Position = UDim2.fromOffset(4, 1), Size = UDim2.fromOffset(14, 14), Text = e.eq, TextSize = 11, TextColor3 = GearUI.GOOD, TextXAlignment = L, ZIndex = 4, Parent = cell })
				new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = e.color, BorderSizePixel = 0, ZIndex = 3, Parent = cell })
				local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
				hit.Activated:Connect(function()
					selected = e.key
					render()
				end)
			end
		end
		-- 자세히
		local panel = UIKit.panel({ small = true, Position = UDim2.fromOffset(gridW + 16, 0), Size = UDim2.new(1, -(gridW + 16), 1, 0), Parent = body })
		local inner = new("Frame", { Position = UDim2.fromOffset(14, 14), Size = UDim2.new(1, -28, 1, -28), BackgroundTransparency = 1, Parent = panel })
		detail(inner, selEntry)
	end

	table.insert(win.conns, SmithClient.changed:Connect(render))
	table.insert(win.conns, player:GetAttributeChangedSignal("Weight"):Connect(render))
	table.insert(win.conns, player:GetAttributeChangedSignal("WeightCap"):Connect(render))
	render()
	win.show()
	Remotes.EquipAction:FireServer("sync")
	return win
end

return BagWindow
