-- 상점 창(12-10, 잡화상 하르만): 하르만에게 말을 걸거나 상점 앞 「사고팔기」로 연다.
--   · 사기: 소모품 13종(물약·비약·스크롤·횃불). 장비는 팔지 않는다(12-10 사용자: 소모품만)
--   · 팔기: 마석(등급별·전부) · 희귀 보물(하나씩·전부)
--   12-10 사용자 시안 B: 줄 목록형(왼쪽 종류 · 한 줄에 이름·효과·값·개수·사기)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local TutorTag = require(script.Parent.TutorTag)
local QtyBox = require(script.Parent.QtyBox)
local Consumables = require(ReplicatedStorage.Shared.Config.Consumables)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Treasures = require(ReplicatedStorage.Shared.Config.Treasures)
local Items = require(ReplicatedStorage.Shared.Config.Items)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Window = require(script.Parent.Window)
local SmithClient = require(script.Parent.SmithClient)
local GearUI = require(script.Parent.GearUI)

local new = UIKit.new
local C = UIKit.C
local L = Enum.TextXAlignment.Left
local R = Enum.TextXAlignment.Right

local ShopWindow = {}

local function txt(props)
	local t = UIKit.outline(UIKit.text(props))
	t.RichText = true
	return t
end

local function comma(n: number): string
	local s = tostring(math.floor(n))
	while true do
		local k
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then
			break
		end
	end
	return s
end

local function button(parent, pos: UDim2, size: UDim2, text: string, primary: boolean, enabled: boolean, onClick, textSize: number?)
	local f = UIKit.panel({ small = true, Position = pos, Size = size, Parent = parent })
	if primary and enabled then
		UIKit.wash(f, C.GOLD, 0.55, 1, 90).ZIndex = 0
		local ring = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = f })
		new("UIStroke", { Color = C.GOLD, Thickness = 1.5, Transparency = 0.1, Parent = ring })
	end
	if not enabled then
		f.BackgroundTransparency = 0.35
	end
	txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = textSize or 17, TextColor3 = if not enabled then C.DIM elseif primary then C.GOLD else C.TEXT, Parent = f })
	if enabled then
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
		UIKit.hover(f, hit)
		hit.Activated:Connect(onClick)
	end
	return f
end

local function items(): { [string]: number }
	return SmithClient.data.items or {}
end

-- 팔기 목록: 마석(높은 등급 먼저) → 희귀 보물
local function sellList()
	local list = {}
	local player = Players.LocalPlayer
	local held = Manastones.held(player)
	for g = 1, 9 do
		local c = held[g]
		if c and c > 0 then
			table.insert(list, { key = "stone" .. g, kind = "stone", grade = g, icon = "treasure", color = if g <= 5 then UIKit.gradeColor(g) else C.GEM, top = "×" .. comma(c), bottom = Manastones.name(g), count = c })
		end
	end
	local tr = {}
	for id, c in items() do
		local t = Treasures.list[id]
		if t and c > 0 then
			table.insert(tr, { key = id, kind = "treasure", id = id, icon = "treasure", color = t.color, top = "×" .. c, bottom = comma(t.price), count = c, price = t.price })
		end
	end
	table.sort(tr, function(a, b)
		return if a.price ~= b.price then a.price > b.price else a.id < b.id
	end)
	for _, e in tr do
		table.insert(list, e)
	end
	-- 12-16 밤: 장비 소재(높은 단계 먼저)
	local mats = {}
	for id, c in SmithClient.data.mats or {} do
		local itemId = Materials.itemId(id)
		if Materials.list[id] and c > 0 then
			local m = Materials.list[id]
			local t = Equipment.TIERS[m.tier]
			table.insert(mats, { key = itemId, kind = "mat", id = id, icon = "mat_" .. m.kind, color = t and t.color or C.TEXT, count = c, price = Materials.price(id), tier = m.tier })
		end
	end
	table.sort(mats, function(a, b)
		return if a.tier ~= b.tier then a.tier > b.tier else a.id < b.id
	end)
	for _, e in mats do
		table.insert(list, e)
	end
	return list
end

-- only = "buy"|"sell" 면 그 칸만(12-16 밤 하르만 대화 「물건을 산다」·「물건을 판다」), 없으면 사기·팔기 둘 다
function ShopWindow.open(camera, onClose, only: string?)
	local player = Players.LocalPlayer
	if only ~= "buy" and only ~= "sell" then
		only = nil
	end
	local win = Window.open({ name = "ShopWindow", title = if only == "buy" then "상점 · 사기" elseif only == "sell" then "상점 · 팔기" else "상점 · 잡화상 하르만", W = 960, H = 620, camera = camera, onClose = onClose })
	local body = win.body
	-- 12-10 사용자 시안 B(줄 목록형): 왼쪽 종류 · 가운데 한 줄에 이름·효과·값·개수·사기 · 아래 가진 골드
	local tab, kind = only or "buy", "all"
	local qtys: { [string]: number } = {}
	local sellQtys: { [string]: number } = {} -- 팔기 줄마다 고른 개수(12-16)
	local render

	local function gold(): number
		return player:GetAttribute("Gold") or 0
	end

	local KINDS = {
		buy = { { "all", "전체" }, { "potion", "회복 물약" }, { "elixir", "비약" }, { "scroll", "스크롤" }, { "torch", "탐험 용품" } },
		sell = { { "all", "전체" }, { "stone", "마석" }, { "mat", "소재" }, { "treasure", "희귀 보물" } },
	}

	-- 한 줄: 색 띠 · 아이콘 · 이름/설명 · 값 · (사기면) 개수 −/+ · 버튼
	local function row(list, i, e)
		local r = new("Frame", { LayoutOrder = i, Size = UDim2.new(1, -8, 0, 54), BackgroundColor3 = C.SLOT, BorderSizePixel = 0, Parent = list })
		new("UIStroke", { Color = Color3.fromRGB(58, 53, 44), Thickness = 1, Parent = r })
		new("Frame", { Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = e.color, BorderSizePixel = 0, Parent = r })
		GearUI.icon(r, e.icon, e.color, 36, UDim2.fromOffset(34, 27), 3)
		local nameW = if e.kind == "buy" then -420 else -470
		txt({ Position = UDim2.fromOffset(62, 5), Size = UDim2.new(1, nameW, 0, 24), Text = e.name, TextSize = 17, TextColor3 = C.TEXT, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = r })
		txt({ Position = UDim2.fromOffset(62, 28), Size = UDim2.new(1, nameW, 0, 20), Text = e.desc, TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = r })
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 1, Parent = r }) -- 12-16 밤: ZIndex 2 이던 이 줄 전체 판이 「산다」·「판다」 버튼을 덮어 눌리지 않던 것 — 1로(뒤에 만드는 버튼이 위)
		UIKit.hover(r, hit)
		if e.kind == "buy" then
			local q = qtys[e.id] or 1
			local cost = e.price * q
			local ok = gold() >= cost
			txt({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -250, 0.5, 0), Size = UDim2.fromOffset(110, 24), Text = comma(e.price) .. " G", TextSize = 17, TextColor3 = C.GOLD, TextXAlignment = R, Parent = r })
			button(r, UDim2.new(1, -230, 0, 10), UDim2.fromOffset(32, 34), "−", false, q > 1, function()
				local shift = game:GetService("UserInputService"):IsKeyDown(Enum.KeyCode.LeftShift)
				qtys[e.id] = math.max(1, q - (if shift then 10 else 1))
				render()
			end, 18)
			local box = UIKit.panel({ small = true, Position = UDim2.new(1, -194, 0, 10), Size = UDim2.fromOffset(44, 34), Parent = r })
			txt({ Size = UDim2.fromScale(1, 1), Text = tostring(q), TextSize = 18, TextColor3 = C.GOLD, Parent = box })
			button(r, UDim2.new(1, -146, 0, 10), UDim2.fromOffset(32, 34), "+", false, q < Consumables.BUY_MAX, function()
				local shift = game:GetService("UserInputService"):IsKeyDown(Enum.KeyCode.LeftShift)
				qtys[e.id] = math.min(Consumables.BUY_MAX, q + (if shift then 10 else 1))
				render()
			end, 18)
			button(r, UDim2.new(1, -106, 0, 8), UDim2.fromOffset(98, 38), if ok then "산다" else "골드 부족", true, ok, function()
				Remotes.ShopBuy:FireServer(e.id, q)
			end, 16)
			if e.have > 0 then
				txt({ Position = UDim2.fromOffset(22, 36), Size = UDim2.fromOffset(30, 14), Text = "×" .. e.have, TextSize = 11, TextColor3 = C.GOLD, ZIndex = 4, Parent = r })
			end
		else
			-- 12-16 밤 사용자 「팔 때 몇 개 팔지 숫자로」: 가진 수 · 개당 값 | [−][개수][+] | 판다 (합계)
			local key = e.kind .. ":" .. tostring(e.grade or e.id)
			local q = math.clamp(sellQtys[key] or e.count, 1, math.max(1, e.count)) -- 처음엔 전부(그대로 누르면 예전처럼 다 판다)
			txt({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -296, 0.5, 0), Size = UDim2.fromOffset(150, 24), Text = string.format('×%s  <font color="#A09A8E">· 개당</font> %s G', comma(e.count), comma(e.price)), TextSize = 15, TextColor3 = C.GOLD, TextXAlignment = R, Parent = r })
			QtyBox.create(r, UDim2.new(1, -158 - 8 - QtyBox.W, 0, 10), q, e.count, function(v)
				sellQtys[key] = v
				render()
			end)
			local sb = button(r, UDim2.new(1, -158, 0, 8), UDim2.fromOffset(150, 38), string.format("판다 (%s G)", comma(q * e.price)), true, true, function()
				sellQtys[key] = nil
				if e.kind == "stone" then
					Remotes.SellManastone:FireServer(e.grade, q)
				elseif e.kind == "mat" then
					Remotes.SellMaterials:FireServer(e.id, q)
				else
					Remotes.SellTreasures:FireServer(e.id, q)
				end
			end, 14)
			TutorTag.set(sb, "shop_sell_" .. e.kind) -- 튜토리얼 안내: 마석 「판다」
		end
	end

	render = function()
		body:ClearAllChildren()
		win.setSub(string.format('<font color="#C4A466">%s G</font>', comma(gold())))
		local shown = 0
		for _, t in { { "buy", "사기" }, { "sell", "팔기" } } do
			if only and t[1] ~= only then
				continue
			end
			shown += 1
			local i = shown
			local on = tab == t[1]
			local f = button(body, UDim2.fromOffset((i - 1) * 132, 0), UDim2.fromOffset(124, 38), t[2], on, true, function()
				if tab ~= t[1] then
					tab, kind = t[1], "all"
					render()
				end
			end, 17)
			if on then
				Window.select(f, true)
			end
		end
		txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 8), Size = UDim2.fromOffset(420, 24), Text = if tab == "buy" then "던전 갈 채비 — 물약·비약·스크롤·횃불" else "마석·소재·희귀 보물을 골드로", TextSize = 15, TextColor3 = C.DIM, TextXAlignment = R, Parent = body })
		-- 왼쪽 종류
		for i, k in KINDS[tab] do
			local on = kind == k[1]
			local f = button(body, UDim2.fromOffset(0, 48 + (i - 1) * 46), UDim2.fromOffset(150, 40), k[2], on, true, function()
				kind = k[1]
				render()
			end, 16)
			if on then
				Window.select(f, true)
			end
		end
		-- 가운데 목록
		local entries = {}
		if tab == "buy" then
			local have = items()
			for _, id in Consumables.ORDER do
				local c = Consumables.get(id)
				if c and c.price and (kind == "all" or c.kind == kind) then
					table.insert(entries, { kind = "buy", id = id, icon = c.kind, color = c.color, name = c.name, desc = c.desc, price = c.price, have = have[id] or 0 })
				end
			end
		else
			for _, e in sellList() do
				if kind == "all" or e.kind == kind then
					if e.kind == "stone" then
						table.insert(entries, { kind = "stone", grade = e.grade, icon = "treasure", color = e.color, name = Manastones.name(e.grade), desc = "대장간 강화·제작·승계 재료 — 장비 단계에 맞는 등급이 든다", count = e.count, price = Manastones.PRICE[e.grade] or 0 })
					elseif e.kind == "mat" then
						local m = Materials.list[e.id]
						table.insert(entries, { kind = "mat", id = e.id, icon = e.icon, color = e.color, name = m.name, desc = string.format("장비 소재 · %d단계 · 대장간에서 장비를 만든다", m.tier), count = e.count, price = e.price })
					else
						local t = Treasures.list[e.id]
						table.insert(entries, { kind = "treasure", id = e.id, icon = "treasure", color = e.color, name = Items.name(e.id), desc = if t.use then "쓰임: " .. t.use else "희귀 보물", count = e.count, price = t.price })
					end
				end
			end
		end
		local well = UIKit.panel({ small = true, Position = UDim2.fromOffset(162, 48), Size = UDim2.new(1, -162, 1, -128), Parent = body })
		local list = new("ScrollingFrame", {
			Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -16, 1, -20), BackgroundTransparency = 1, BorderSizePixel = 0,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = well,
		})
		new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
		for i, e in entries do
			row(list, i, e)
		end
		if #entries == 0 then
			txt({ Position = UDim2.fromOffset(20, 40), Size = UDim2.new(1, -40, 0, 60), Text = if tab == "sell" then "팔 것이 없다.\n던전에서 마석·소재·희귀 보물을 들고 나오면 여기서 산다." else "", TextSize = 16, TextColor3 = C.DIM, TextWrapped = true, ZIndex = 6, Parent = well })
		end
		-- 아래 띠
		local bar = UIKit.panel({ small = true, Position = UDim2.new(0, 162, 1, -70), Size = UDim2.new(1, -162, 0, 70), Parent = body })
		if tab == "buy" then
			txt({ Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -360, 1, 0), Text = 'Shift 누른 채 <font color="#D6B46C">−/+</font> 하면 10개씩', TextSize = 15, TextColor3 = C.DIM, TextXAlignment = L, Parent = bar })
		else
			local all, allGold = 0, 0
			for gg, c in Manastones.held(player) do
				all += c
				allGold += c * (Manastones.PRICE[gg] or 0)
			end
			local n, value = Treasures.count(items())
			local mn, mGold = 0, 0
			for id, c in SmithClient.data.mats or {} do
				if Materials.list[id] and c > 0 then
					mn += c
					mGold += c * Materials.price(id)
				end
			end
			-- 12-16 밤: 「소재 전부」 추가로 세 개 — 폭을 줄여 오른쪽 가진 골드와 안 겹치게
			button(bar, UDim2.fromOffset(12, 14), UDim2.fromOffset(164, 42), string.format("마석 전부 (%s G)", comma(allGold)), false, all > 0, function()
				Remotes.SellManastone:FireServer(0)
			end, 14)
			button(bar, UDim2.fromOffset(184, 14), UDim2.fromOffset(164, 42), string.format("소재 전부 (%s G)", comma(mGold)), false, mn > 0, function()
				Remotes.SellMaterials:FireServer()
			end, 14)
			button(bar, UDim2.fromOffset(356, 14), UDim2.fromOffset(164, 42), string.format("보물 전부 (%s G)", comma(value)), false, n > 0, function()
				Remotes.SellTreasures:FireServer()
			end, 14)
		end
		txt({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, 0), Size = UDim2.fromOffset(300, 30), Text = string.format('가진 골드 <font color="#D6B46C">%s G</font>', comma(gold())), TextSize = 18, TextXAlignment = R, Parent = bar })
	end

	render()
	local pending = false
	local function schedule()
		if pending then
			return
		end
		pending = true
		task.defer(function()
			pending = false
			if win.gui.Parent then
				render()
			end
		end)
	end
	local attrs = { "Gold", "Manastone", "TreasureCount" }
	for _, g in Manastones.GRADES do
		table.insert(attrs, Manastones.attr(g))
	end
	for _, attr in attrs do
		table.insert(win.conns, player:GetAttributeChangedSignal(attr):Connect(schedule))
	end
	table.insert(win.conns, SmithClient.changed:Connect(schedule))
	win.show()
	return win
end

return ShopWindow
