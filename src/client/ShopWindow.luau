-- 상점 창(12-10, 잡화상 하르만): 하르만에게 말을 걸거나 상점 앞 「사고팔기」로 연다.
--   · 사기: 소모품 13종(물약·비약·스크롤·횃불). 장비는 팔지 않는다(12-10 사용자: 소모품만)
--   · 팔기: 마석(등급별·전부) · 희귀 보물(하나씩·전부)
--   왼쪽 물건 칸 + 오른쪽 자세히(가방 창과 같은 틀). 개수는 −10 −1 [n] +1 +10
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Consumables = require(ReplicatedStorage.Shared.Config.Consumables)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Treasures = require(ReplicatedStorage.Shared.Config.Treasures)
local Items = require(ReplicatedStorage.Shared.Config.Items)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Window = require(script.Parent.Window)
local SmithClient = require(script.Parent.SmithClient)
local GearUI = require(script.Parent.GearUI)

local new = UIKit.new
local C = UIKit.C
local L = Enum.TextXAlignment.Left
local R = Enum.TextXAlignment.Right

local ShopWindow = {}

local CELL, GAP, COLS = 84, 8, 6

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

-- 사기 목록
local function buyList()
	local list = {}
	local have = items()
	for _, id in Consumables.ORDER do
		local c = Consumables.get(id)
		if c and c.price then
			table.insert(list, { key = id, kind = "buy", id = id, icon = c.kind, color = c.color, top = if (have[id] or 0) > 0 then "×" .. have[id] else "", bottom = comma(c.price) })
		end
	end
	return list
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
	return list
end

function ShopWindow.open(camera, onClose)
	local player = Players.LocalPlayer
	local win = Window.open({ name = "ShopWindow", title = "상점 · 잡화상 하르만", W = 960, H = 620, camera = camera, onClose = onClose })
	local body = win.body
	local tab, selected, qty = "buy", nil, 1
	local render

	local function gold(): number
		return player:GetAttribute("Gold") or 0
	end

	local function detail(parent, e)
		local y = 0
		local function line(text: string, size: number, color: Color3?, h: number?)
			local t = txt({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, h or size + 8), Text = text, TextSize = size, TextColor3 = color or C.TEXT, TextXAlignment = L, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = parent })
			y += (h or size + 8) + 2
			return t
		end
		if not e then
			line(if tab == "buy" then "살 물건을 고르세요." else "팔 것을 고르세요. 마석은 던전에서 몬스터를 잡으면 나옵니다.", 15, C.DIM, 44)
			return
		end
		local bar = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 150), BackgroundTransparency = 1, Parent = parent })
		if e.kind == "buy" then
			local c = Consumables.get(e.id)
			line(Consumables.KIND_NAMES[c.kind] or "소모품", 13, C.DIM)
			line(c.name, 22, c.color, 32)
			line(c.desc, 15, C.TEXT, 48)
			line(string.format("값 %s G · 가진 수 %d", comma(c.price), items()[e.id] or 0), 15, C.DIM)
			-- 개수 고르기
			local maxAfford = math.clamp(math.floor(gold() / c.price), 0, Consumables.BUY_MAX)
			qty = math.clamp(qty, 1, math.max(1, Consumables.BUY_MAX))
			local row = new("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Parent = bar })
			local steps = { { "−10", -10 }, { "−1", -1 }, nil, { "+1", 1 }, { "+10", 10 } }
			for i = 1, 5 do
				local s = steps[i]
				local pos = UDim2.new((i - 1) * 0.2, if i == 1 then 0 else 3, 0, 0)
				local size = UDim2.new(0.2, -3, 0, 40)
				if s then
					button(row, pos, size, s[1], false, true, function()
						qty = math.clamp(qty + s[2], 1, Consumables.BUY_MAX)
						render()
					end, 16)
				else
					local box = UIKit.panel({ small = true, Position = pos, Size = size, Parent = row })
					txt({ Size = UDim2.fromScale(1, 1), Text = tostring(qty), TextSize = 20, TextColor3 = C.GOLD, Parent = box })
				end
			end
			local cost = c.price * qty
			local ok = gold() >= cost
			txt({ Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, -96, 0, 34), Text = string.format('합계 <font color="%s">%s G</font>\n<font color="#A09A8E" size="13">가진 골드 %s G</font>', if ok then "#E8E2D4" else "#E2685C", comma(cost), comma(gold())), TextSize = 17, TextXAlignment = L, TextYAlignment = Enum.TextYAlignment.Top, Parent = bar })
			button(bar, UDim2.new(1, -90, 0, 48), UDim2.fromOffset(90, 34), string.format("최대 %d", math.max(maxAfford, 1)), false, maxAfford > 0, function()
				qty = math.max(maxAfford, 1)
				render()
			end, 14)
			button(bar, UDim2.fromOffset(0, 94), UDim2.new(1, 0, 0, 52), if ok then string.format("%d개 산다", qty) else "골드가 모자라다", true, ok, function()
				Remotes.ShopBuy:FireServer(e.id, qty)
			end, 19)
		elseif e.kind == "stone" then
			local g = e.grade
			local price = Manastones.PRICE[g] or 0
			line("마석", 13, C.DIM)
			line(Manastones.name(g), 22, e.color, 32)
			line(string.format("가진 수 %s · 한 개 %s G", comma(e.count), comma(price)), 15)
			line("대장간에서 장비 강화·제작·승계에 쓴다. 장비 단계에 맞는 등급이 드니 남겨 둘지 생각해 보자.", 14, C.DIM, 44)
			button(bar, UDim2.fromOffset(0, 26), UDim2.new(1, 0, 0, 48), string.format("이 등급 전부 판다 (%s G)", comma(e.count * price)), true, true, function()
				Remotes.SellManastone:FireServer(g)
			end, 17)
			local all, allGold = 0, 0
			for gg, c in Manastones.held(player) do
				all += c
				allGold += c * (Manastones.PRICE[gg] or 0)
			end
			button(bar, UDim2.fromOffset(0, 84), UDim2.new(1, 0, 0, 48), string.format("마석 전부 판다 (%s개 · %s G)", comma(all), comma(allGold)), false, all > 0, function()
				Remotes.SellManastone:FireServer(0)
			end, 16)
		else
			local t = Treasures.list[e.id]
			line("희귀 보물", 13, C.DIM)
			line(Items.name(e.id), 22, e.color, 32)
			line(string.format("가진 수 %d · 한 개 %s G", e.count, comma(t.price)), 15)
			if t.use then
				line("쓰임: " .. t.use, 14, C.DIM, 44)
			end
			button(bar, UDim2.fromOffset(0, 26), UDim2.new(1, 0, 0, 48), string.format("이 보물 전부 판다 (%s G)", comma(e.count * t.price)), true, true, function()
				Remotes.SellTreasures:FireServer(e.id)
			end, 17)
			local n, value = Treasures.count(items())
			button(bar, UDim2.fromOffset(0, 84), UDim2.new(1, 0, 0, 48), string.format("보물 전부 판다 (%d개 · %s G)", n, comma(value)), false, n > 0, function()
				Remotes.SellTreasures:FireServer()
			end, 16)
		end
	end

	render = function()
		body:ClearAllChildren()
		win.setSub(string.format('<font color="#C4A466">%s G</font>', comma(gold())))
		-- 탭
		for i, t in { { "buy", "사기" }, { "sell", "팔기" } } do
			local on = tab == t[1]
			local f = button(body, UDim2.fromOffset((i - 1) * 132, 0), UDim2.fromOffset(124, 38), t[2], on, true, function()
				if tab ~= t[1] then
					tab, selected, qty = t[1], nil, 1
					render()
				end
			end, 17)
			if on then
				Window.select(f, true)
			end
		end
		txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 8), Size = UDim2.fromOffset(420, 24), Text = if tab == "buy" then "던전 갈 채비 — 물약·비약·스크롤·횃불" else "마석·희귀 보물을 골드로", TextSize = 15, TextColor3 = C.DIM, TextXAlignment = R, Parent = body })
		local list = if tab == "buy" then buyList() else sellList()
		local gridW = COLS * CELL + (COLS - 1) * GAP + 24
		local well = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, 48), Size = UDim2.new(0, gridW, 1, -48), Parent = body })
		local scroll = new("ScrollingFrame", {
			Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -14, 1, -20), BackgroundTransparency = 1, BorderSizePixel = 0,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = well,
		})
		new("UIGridLayout", { CellSize = UDim2.fromOffset(CELL, CELL), CellPadding = UDim2.fromOffset(GAP, GAP), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
		local selEntry = nil
		local count = math.max(24, math.ceil(#list / COLS) * COLS)
		for i = 1, count do
			local e = list[i]
			local on = e and e.key == selected
			if on then
				selEntry = e
			end
			local cell = new("Frame", { LayoutOrder = i, BackgroundColor3 = if e then C.SLOT else Color3.fromRGB(21, 20, 23), BorderSizePixel = 0, Parent = scroll })
			new("UIStroke", { Color = if on then C.GOLD else Color3.fromRGB(58, 53, 44), Thickness = if on then 2 else 1, Parent = cell })
			if e then
				GearUI.icon(cell, e.icon, e.color, 38, UDim2.fromScale(0.5, 0.42))
				txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 1), Size = UDim2.fromOffset(60, 14), Text = e.top, TextSize = 12, TextColor3 = C.GOLD, TextXAlignment = R, ZIndex = 4, Parent = cell })
				txt({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Size = UDim2.new(1, -6, 0, 14), Text = e.bottom, TextSize = 12, TextColor3 = if e.kind == "buy" then C.TEXT else C.DIM, ZIndex = 4, Parent = cell })
				new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = e.color, BorderSizePixel = 0, ZIndex = 3, Parent = cell })
				local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
				UIKit.hover(cell, hit)
				hit.Activated:Connect(function()
					if selected ~= e.key then
						selected, qty = e.key, 1
					end
					render()
				end)
			end
		end
		if #list == 0 and tab == "sell" then
			txt({ Position = UDim2.fromOffset(20, 120), Size = UDim2.new(1, -40, 0, 60), Text = "팔 것이 없다.\n던전에서 마석과 희귀 보물을 들고 나오면 여기서 산다.", TextSize = 16, TextColor3 = C.DIM, TextWrapped = true, ZIndex = 6, Parent = well })
		end
		local panel = UIKit.panel({ small = true, Position = UDim2.fromOffset(gridW + 16, 48), Size = UDim2.new(1, -(gridW + 16), 1, -48), Parent = body })
		local inner = new("Frame", { Position = UDim2.fromOffset(16, 14), Size = UDim2.new(1, -32, 1, -28), BackgroundTransparency = 1, Parent = panel })
		detail(inner, selEntry)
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
