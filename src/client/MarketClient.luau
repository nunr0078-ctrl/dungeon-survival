-- 거래소 창 (7단계, 12-11 사용자 확정: 시안 A — 왼쪽 분류 + 오른쪽 줄 목록 · 모든 서버 통합)
--   위 탭: 사기 · 팔기 · 보관함
--   사기: 분류(전체·무기·방어구·장신구·넘버스·정수·마석·소재·희귀 보물) + 이름 찾기 + 싼 순/새것 순 → 줄마다 「사기」(한 번 더 눌러 확정)
--   팔기: 왼쪽 내 가방(장비·정수·소재·보물) → 오른쪽에서 값 정해 「거래소에 올리기」(묶음은 개수도) · 아래 판매 중 목록(내리기)
--   보관함: 팔린 돈(수수료 7% 뺀 값) · 기간 끝난 물건 → 「모두 찾기」 · 아래에 지금 판매 중인 내 매물과 남은 시간(12-17)
--   칸에 마우스를 올리면 자세히(ItemCell)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Market = require(ReplicatedStorage.Shared.Config.Market)
local Window = require(script.Parent.Window)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local SmithClient = require(script.Parent.SmithClient)
local ItemCell = require(script.Parent.ItemCell)
local Toast = require(script.Parent.Toast)

local new = UIKit.new
local C = UIKit.C
local L, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local comma = ItemCell.comma

local MarketClient = {}
local player = Players.LocalPlayer

local W, H = 1200, 740
local IW = W - 36 -- 판 안쪽 너비
local win = nil
local page = "buy" -- buy · sell · box
local onlyPage: string? = nil -- 12-16 밤: 대화 선택지로 연 칸 하나만
local cat, sortBy, query = "all", "price", ""
local browseList = nil -- 서버가 보낸 매물(사기 탭)
local mineData = nil -- { list, ess, claim, count }
local confirmId = nil -- 「정말 사기」 기다리는 매물
local bagTab = "gear"
local pick = nil -- 팔기: 고른 물건 { line, held? , n }
local priceText = ""
local render: () -> ()

local function txt(props)
	local t = UIKit.outline(UIKit.text(props))
	t.RichText = true
	return t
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

local function now(): number
	return workspace:GetServerTimeNow()
end

local function leftText(exp: number?): string
	local s = math.max(0, (exp or 0) - now())
	if s <= 0 then
		return "기간 끝"
	end
	local h = math.floor(s / 3600)
	if h >= 1 then
		return string.format("%d시간 남음", h)
	end
	return string.format("%d분 남음", math.max(1, math.floor(s / 60)))
end

local function catName(id: string): string
	for _, c in Market.CATEGORIES do
		if c.id == id then
			return c.name
		end
	end
	return ""
end

-- 작은 아이콘 칸(줄 목록용)
local function rowIcon(parent, line, x: number, size: number)
	local holder = new("Frame", { Position = UDim2.fromOffset(x, 4), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Parent = parent })
	local c = ItemCell.cell(holder, line, 1, nil)
	c.Size = UDim2.fromScale(1, 1)
	return holder
end

local function textBox(parent, pos: UDim2, size: UDim2, text: string, placeholder: string, onDone)
	local box = new("TextBox", {
		Position = pos, Size = size, BackgroundColor3 = C.WELL, BorderSizePixel = 0, Text = text, PlaceholderText = placeholder,
		PlaceholderColor3 = Color3.fromRGB(110, 104, 94), TextColor3 = C.TEXT, TextSize = 17, Font = Enum.Font.GothamBold,
		TextXAlignment = L, ClearTextOnFocus = false, Parent = parent,
	})
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = box })
	new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = box })
	box.FocusLost:Connect(function(enter)
		onDone(box.Text, enter)
	end)
	return box
end

-- clear: 분류·정렬·찾기가 바뀌면 목록을 비우고 「넘기는 중」, 새로고침이면 이전 목록을 둔 채로
local function askBrowse(clear: boolean?)
	if clear then
		browseList = nil
	end
	Remotes.MarketAction:FireServer("browse", { cat = cat, sort = sortBy, q = query })
end

---------------------------------------------------------------- 사기
local function drawBuy(body)
	-- 왼쪽 분류
	for i, c in Market.CATEGORIES do
		button(body, UDim2.fromOffset(0, 48 + (i - 1) * 46), UDim2.fromOffset(170, 40), c.name, function()
			if cat ~= c.id then
				cat = c.id
				confirmId = nil
				askBrowse(true)
				render()
			end
		end, nil, cat == c.id, 16)
	end
	local x0 = 186
	local rw = IW - x0
	textBox(body, UDim2.fromOffset(x0, 48), UDim2.fromOffset(420, 38), query, "이름으로 찾기", function(t)
		if t ~= query then
			query = t
			askBrowse(true)
			render()
		end
	end)
	button(body, UDim2.fromOffset(x0 + 430, 48), UDim2.fromOffset(100, 38), "싼 순", function()
		if sortBy ~= "price" then
			sortBy = "price"
			askBrowse(true)
			render()
		end
	end, nil, sortBy == "price", 15)
	button(body, UDim2.fromOffset(x0 + 536, 48), UDim2.fromOffset(100, 38), "새것 순", function()
		if sortBy ~= "new" then
			sortBy = "new"
			askBrowse(true)
			render()
		end
	end, nil, sortBy == "new", 15)
	button(body, UDim2.new(1, -110, 0, 48), UDim2.fromOffset(110, 38), "새로고침", function()
		askBrowse()
		render()
	end, C.TEXT, false, 15)
	-- 머리줄
	local hy = 96
	txt({ Position = UDim2.fromOffset(x0 + 76, hy), Size = UDim2.fromOffset(300, 22), Text = "물건", TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, Parent = body })
	txt({ Position = UDim2.fromOffset(x0 + rw - 470, hy), Size = UDim2.fromOffset(150, 22), Text = "판매자", TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, Parent = body })
	txt({ Position = UDim2.fromOffset(x0 + rw - 330, hy), Size = UDim2.fromOffset(180, 22), Text = "값", TextSize = 14, TextColor3 = C.DIM, TextXAlignment = R, Parent = body })
	local well = new("Frame", { Position = UDim2.fromOffset(x0, 122), Size = UDim2.new(0, rw, 1, -122), BackgroundColor3 = C.WELL, BorderSizePixel = 0, Parent = body })
	new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = well })
	local sc = new("ScrollingFrame", {
		Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -12, 1, -12), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = well,
	})
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sc })
	if not browseList then
		txt({ Size = UDim2.new(1, 0, 0, 60), Text = "장부를 넘기는 중…", TextSize = 15, TextColor3 = C.DIM, Parent = sc })
		return
	end
	if #browseList == 0 then
		txt({ Size = UDim2.new(1, 0, 0, 60), Text = if query ~= "" then "찾는 물건이 없다" else "아직 올라온 물건이 없다", TextSize = 15, TextColor3 = C.DIM, Parent = sc })
		return
	end
	local gold = player:GetAttribute("Gold") or 0
	for i, s in browseList do
		local row = new("Frame", { LayoutOrder = i, Size = UDim2.new(1, -8, 0, 64), BackgroundColor3 = C.SLOT, BackgroundTransparency = 0.2, BorderSizePixel = 0, Parent = sc })
		rowIcon(row, s.line, 6, 56)
		txt({ Position = UDim2.fromOffset(76, 8), Size = UDim2.new(1, -560, 0, 24), Text = s.name or "?", TextSize = 17, TextColor3 = ItemCell.look(s.line).color, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		txt({ Position = UDim2.fromOffset(76, 34), Size = UDim2.new(1, -560, 0, 20), Text = catName(s.cat) .. " · " .. leftText(s.exp), TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = row })
		txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -330, 0, 0), Size = UDim2.fromOffset(140, 64), Text = s.sellerName or "", TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -150, 0, 0), Size = UDim2.fromOffset(180, 64), Text = comma(s.price) .. " G", TextSize = 19, TextColor3 = if gold >= s.price then C.GOLD else C.BAD, TextXAlignment = R, Parent = row })
		if s.seller == player.UserId then
			txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(120, 64), Text = "내 물건", TextSize = 14, TextColor3 = C.DIM, Parent = row })
		else
			local sure = confirmId == s.id
			button(row, UDim2.new(1, -132, 0.5, -19), UDim2.fromOffset(122, 38), if sure then "정말 사기" else "사기", function()
				if gold < s.price then
					Toast.show("골드가 모자라다", "warn")
					return
				end
				if confirmId ~= s.id then
					confirmId = s.id
					render()
					return
				end
				confirmId = nil
				Remotes.MarketAction:FireServer("buy", s.id, s.price)
			end, if sure then C.BAD else C.GOLD, sure, 16)
		end
	end
end

---------------------------------------------------------------- 팔기
local function drawSell(body)
	local LW = 540
	-- 왼쪽 가방
	local tabs = { { "gear", "장비" }, { "ess", "정수" }, { "mat", "소재" }, { "treasure", "보물" } }
	for i, t in tabs do
		button(body, UDim2.fromOffset((i - 1) * 98, 48), UDim2.fromOffset(92, 36), t[2], function()
			if bagTab ~= t[1] then
				bagTab = t[1]
				render()
			end
		end, nil, bagTab == t[1], 15)
	end
	local sc = ItemCell.grid(body, UDim2.fromOffset(0, 94), UDim2.new(0, LW, 1, -94))
	local list = ItemCell.bagEntries(bagTab, function()
		return nil
	end, mineData and mineData.ess)
	if #list == 0 then
		txt({ Size = UDim2.fromOffset(420, ItemCell.CELL), Text = if bagTab == "ess" then "흡수하지 않은 정수가 없다" else "올릴 물건이 없다", TextSize = 15, TextColor3 = C.DIM, TextXAlignment = L, Parent = sc })
	end
	local found = false
	for i, e in list do
		local isPick = pick and ((e.line.uid and pick.line.uid == e.line.uid) or (not e.line.uid and pick.line.k == e.line.k and pick.line.id == e.line.id and pick.line.g == e.line.g))
		if isPick then
			found = true
			pick.held = e.line.n
			if pick.stack then
				pick.n = math.clamp(pick.n, 1, math.max(1, e.line.n or 1))
			end
		end
		ItemCell.cell(sc, e.line, i, function()
			if e.equipped then
				Toast.show("착용 중인 장비는 벗고 올려야 한다", "warn")
				return
			end
			pick = { line = e.line, held = e.line.n, n = e.line.n or 1, stack = e.stack }
			priceText = ""
			render()
		end, e.equipped, if e.equipped then "착용" elseif isPick then "고름" else "")
	end
	if pick and not found then
		local pc = Market.category(pick.line)
		local pickTab = if pick.line.k == "gear" then "gear" elseif pick.line.k == "ess" then "ess" elseif pc == "treasure" then "treasure" else "mat"
		if pickTab == bagTab then
			pick = nil -- 올렸거나 없어진 물건(그 물건의 탭을 보고 있을 때만 판단)
		end
	end
	-- 오른쪽: 올리기
	local x0 = LW + 16
	local rw = IW - x0
	local pan = UIKit.panel({ small = true, Position = UDim2.fromOffset(x0, 48), Size = UDim2.new(0, rw, 0, 268), Parent = body })
	if not pick then
		txt({ Size = UDim2.fromScale(1, 1), Text = "왼쪽 가방에서 팔 물건을 고른다", TextSize = 16, TextColor3 = C.DIM, Parent = pan })
	else
		local line = table.clone(pick.line)
		if pick.stack then
			line.n = pick.n
		end
		rowIcon(pan, line, 14, 72).Position = UDim2.fromOffset(14, 14)
		txt({ Position = UDim2.fromOffset(100, 18), Size = UDim2.new(1, -114, 0, 26), Text = Market.name(line), TextSize = 19, TextColor3 = ItemCell.look(line).color, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = pan })
		txt({ Position = UDim2.fromOffset(100, 48), Size = UDim2.new(1, -114, 0, 20), Text = catName(Market.category(line)) .. " · 마우스를 올리면 자세히", TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = pan })
		local y = 100
		if pick.stack then
			txt({ Position = UDim2.fromOffset(14, y), Size = UDim2.fromOffset(60, 34), Text = "개수", TextSize = 15, TextColor3 = C.DIM, TextXAlignment = L, Parent = pan })
			local bx = 74
			local function set(n: number)
				pick.n = math.clamp(n, 1, pick.held or 1)
				render()
			end
			for _, d in { -10, -1 } do
				button(pan, UDim2.fromOffset(bx, y), UDim2.fromOffset(54, 34), tostring(d), function()
					set(pick.n + d)
				end, C.TEXT, false, 14)
				bx += 60
			end
			textBox(pan, UDim2.fromOffset(bx, y), UDim2.fromOffset(100, 34), tostring(pick.n), "", function(t)
				set(math.floor(tonumber((t:gsub("[^%d]", ""))) or 1))
			end)
			bx += 106
			for _, d in { 1, 10 } do
				button(pan, UDim2.fromOffset(bx, y), UDim2.fromOffset(54, 34), "+" .. d, function()
					set(pick.n + d)
				end, C.TEXT, false, 14)
				bx += 60
			end
			button(pan, UDim2.fromOffset(bx, y), UDim2.fromOffset(64, 34), "전부", function()
				set(pick.held or 1)
			end, C.TEXT, false, 14)
			txt({ Position = UDim2.fromOffset(bx + 72, y), Size = UDim2.fromOffset(100, 34), Text = "가진 " .. comma(pick.held or 0), TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = pan })
			y += 46
		end
		txt({ Position = UDim2.fromOffset(14, y), Size = UDim2.fromOffset(60, 38), Text = "값", TextSize = 15, TextColor3 = C.DIM, TextXAlignment = L, Parent = pan })
		local price = math.floor(tonumber((priceText:gsub("[^%d]", ""))) or 0)
		textBox(pan, UDim2.fromOffset(74, y), UDim2.fromOffset(240, 38), if price > 0 then comma(price) else "", "골드", function(t)
			priceText = t
			render()
		end)
		txt({ Position = UDim2.fromOffset(324, y), Size = UDim2.new(1, -338, 0, 38), TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, Parent = pan,
			Text = (function()
				local fee = if player:GetAttribute("Pass_VIP") then Market.VIP_FEE else Market.FEE
				local pct = math.floor(fee * 100 + 0.5)
				return if price > 0 then string.format('수수료 %d%% → 받는 돈 <font color="#D6B46C">%s G</font>', pct, comma(Market.payout(price, fee))) else string.format("수수료 %d%% · 48시간", pct)
			end)() })
		y += 50
		local can = price >= Market.MIN_PRICE and (mineData == nil or (mineData.count or 0) < Market.MAX_LISTINGS)
		button(pan, UDim2.new(0, 14, 1, -52), UDim2.new(1, -28, 0, 40), if price < Market.MIN_PRICE then string.format("값을 정한다 (%s G 이상)", comma(Market.MIN_PRICE)) else "거래소에 올리기", function()
			if not can then
				return
			end
			local l = pick.line
			Remotes.MarketAction:FireServer("list", { k = l.k, uid = l.uid, id = l.id, g = l.g, n = if pick.stack then pick.n else nil, price = price })
			pick, priceText = nil, ""
			render()
		end, if can then C.GOLD else C.DIM, can, 17)
	end
	-- 판매 중
	local ly = 48 + 268 + 14
	local n = mineData and mineData.count or 0
	txt({ Position = UDim2.fromOffset(x0, ly), Size = UDim2.new(0, rw, 0, 26), Text = string.format("내 매물 %d / %d", n, Market.MAX_LISTINGS), TextSize = 16, TextColor3 = C.GOLD, TextXAlignment = L, Parent = body })
	local well = new("Frame", { Position = UDim2.fromOffset(x0, ly + 32), Size = UDim2.new(0, rw, 1, -(ly + 32)), BackgroundColor3 = C.WELL, BorderSizePixel = 0, Parent = body })
	new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = well })
	local ms = new("ScrollingFrame", {
		Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -10, 1, -12), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = well,
	})
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = ms })
	for i, m in (mineData and mineData.list) or {} do
		local row = new("Frame", { LayoutOrder = i, Size = UDim2.new(1, -8, 0, 52), BackgroundColor3 = C.SLOT, BackgroundTransparency = 0.2, BorderSizePixel = 0, Parent = ms })
		rowIcon(row, m.line, 4, 44)
		txt({ Position = UDim2.fromOffset(58, 4), Size = UDim2.new(1, -250, 0, 22), Text = m.name, TextSize = 15, TextColor3 = ItemCell.look(m.line).color, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		local st = if m.status == "sold" then '<font color="#96C878">팔림 · 보관함에서 찾기</font>' elseif m.status == "expired" then '<font color="#E2685C">기간 끝 · 보관함에서 찾기</font>' else leftText(m.exp)
		txt({ Position = UDim2.fromOffset(58, 26), Size = UDim2.new(1, -250, 0, 20), Text = comma(m.price) .. " G · " .. st, TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = row })
		if m.status == "active" then
			button(row, UDim2.new(1, -104, 0.5, -17), UDim2.fromOffset(96, 34), "내리기", function()
				Remotes.MarketAction:FireServer("cancel", m.id)
			end, C.TEXT, false, 14)
		end
	end
end

---------------------------------------------------------------- 보관함
local function drawBox(body)
	local list = {}
	local gold = 0
	for _, m in (mineData and mineData.list) or {} do
		if m.status == "sold" or m.status == "expired" then
			table.insert(list, m)
			if m.status == "sold" then
				gold += m.pay or 0
			end
		end
	end
	local top = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 0, 70), Parent = body })
	txt({ Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -300, 1, 0), TextSize = 18, TextXAlignment = L, Parent = top,
		Text = if #list > 0 then string.format('찾을 것 %d개 · 받을 돈 <font color="#D6B46C">%s G</font>', #list, comma(gold)) else '<font color="#A09A8E">찾을 것이 없다</font>' })
	button(top, UDim2.new(1, -236, 0.5, -22), UDim2.fromOffset(220, 44), "모두 찾기", function()
		if #list > 0 then
			Remotes.MarketAction:FireServer("claim")
		end
	end, if #list > 0 then C.GOLD else C.DIM, #list > 0, 17)
	local well = new("Frame", { Position = UDim2.fromOffset(0, 130), Size = UDim2.new(1, 0, 1, -130), BackgroundColor3 = C.WELL, BorderSizePixel = 0, Parent = body })
	new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = well })
	local sc = new("ScrollingFrame", {
		Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -12, 1, -12), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = well,
	})
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sc })
	-- 12-17 사용자: 보관함에서도 지금 올려 둔 내 매물과 남은 시간을 같이 → 찾을 것 아래에 「판매 중」
	local active = {}
	for _, m in (mineData and mineData.list) or {} do
		if m.status == "active" then
			table.insert(active, m)
		end
	end
	table.sort(active, function(a, b)
		return (a.exp or 0) < (b.exp or 0)
	end)
	if #list == 0 then
		txt({ LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 44), Text = "물건이 팔리거나 기간(48시간)이 끝나면 여기로 온다", TextSize = 15, TextColor3 = C.DIM, Parent = sc })
	end
	txt({ LayoutOrder = 1000, Size = UDim2.new(1, -8, 0, 34), TextSize = 16, TextColor3 = C.GOLD, TextXAlignment = L, Parent = sc,
		Text = string.format("판매 중 %d / %d", #active, Market.MAX_LISTINGS) })
	if #active == 0 then
		txt({ LayoutOrder = 1001, Size = UDim2.new(1, -8, 0, 36), Text = "올려 둔 물건이 없다", TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, Parent = sc })
	end
	for i, m in active do
		local row = new("Frame", { LayoutOrder = 1001 + i, Size = UDim2.new(1, -8, 0, 64), BackgroundColor3 = C.SLOT, BackgroundTransparency = 0.35, BorderSizePixel = 0, Parent = sc })
		rowIcon(row, m.line, 6, 56)
		txt({ Position = UDim2.fromOffset(76, 8), Size = UDim2.new(1, -330, 0, 24), Text = m.name, TextSize = 17, TextColor3 = ItemCell.look(m.line).color, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		txt({ Position = UDim2.fromOffset(76, 34), Size = UDim2.new(1, -330, 0, 20), Text = comma(m.price) .. " G에 올림", TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -124, 0, 0), Size = UDim2.fromOffset(130, 64), Text = leftText(m.exp), TextSize = 16, TextColor3 = C.TEXT, TextXAlignment = R, Parent = row })
		button(row, UDim2.new(1, -112, 0.5, -17), UDim2.fromOffset(100, 34), "내리기", function()
			Remotes.MarketAction:FireServer("cancel", m.id)
		end, C.TEXT, false, 14)
	end
	for i, m in list do
		local row = new("Frame", { LayoutOrder = i, Size = UDim2.new(1, -8, 0, 64), BackgroundColor3 = C.SLOT, BackgroundTransparency = 0.2, BorderSizePixel = 0, Parent = sc })
		rowIcon(row, m.line, 6, 56)
		txt({ Position = UDim2.fromOffset(76, 8), Size = UDim2.new(1, -420, 0, 24), Text = m.name, TextSize = 17, TextColor3 = ItemCell.look(m.line).color, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		txt({ Position = UDim2.fromOffset(76, 34), Size = UDim2.new(1, -420, 0, 20), TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = row,
			Text = if m.status == "sold" then string.format("%s에게 팔림 · %s G − 수수료 7%%", m.buyerName or "누군가", comma(m.price)) else "기간 끝 · 물건을 돌려받는다" })
		txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 0), Size = UDim2.fromOffset(300, 64), TextSize = 19, TextXAlignment = R, Parent = row,
			Text = if m.status == "sold" then string.format('<font color="#D6B46C">+%s G</font>', comma(m.pay or 0)) else '<font color="#A09A8E">물건 돌려받기</font>' })
	end
end

---------------------------------------------------------------- 창
render = function()
	if not win or not win.gui.Parent then
		return
	end
	ItemCell.hideTip()
	local body = win.body
	body:ClearAllChildren()
	local claimN = player:GetAttribute("MarketClaim") or 0
	local shown = 0
	for _, t in { { "buy", "사기" }, { "sell", "팔기" }, { "box", if claimN > 0 then "보관함 " .. claimN else "보관함" } } do
		if onlyPage and t[1] ~= onlyPage then
			continue
		end
		shown += 1
		local i = shown
		button(body, UDim2.fromOffset((i - 1) * 132, 0), UDim2.fromOffset(124, 38), t[2], function()
			if page ~= t[1] then
				page = t[1]
				confirmId = nil
				if page == "buy" then
					askBrowse()
				else
					Remotes.MarketAction:FireServer("mine")
				end
				render()
			end
		end, if t[1] == "box" and claimN > 0 and page ~= "box" then C.GOOD else nil, page == t[1], 17)
	end
	txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(560, 38), TextSize = 14, TextColor3 = C.DIM, TextXAlignment = R, Parent = body,
		Text = string.format('골드 <font color="#D6B46C">%s G</font> · 수수료 7%% · 48시간 · 모든 서버', comma(player:GetAttribute("Gold") or 0)) })
	if page == "buy" then
		drawBuy(body)
	elseif page == "sell" then
		drawSell(body)
	else
		drawBox(body)
	end
end

-- only = "buy"|"sell"|"box" 면 그 칸만(12-16 밤 페릭스 대화 선택지), 없으면 셋 다(건물 앞 「사고팔기」)
function MarketClient.open(only: string?)
	if win and win.gui.Parent then
		return
	end
	onlyPage = if only == "buy" or only == "sell" or only == "box" then only else nil
	if (player:GetAttribute("Level") or 1) < Market.MIN_LEVEL then
		Toast.show(string.format("거래소는 Lv %d부터", Market.MIN_LEVEL), "warn")
		return
	end
	page, confirmId, pick, priceText = onlyPage or "buy", nil, nil, ""
	win = Window.open({
		name = "MarketWindow", title = if onlyPage == "buy" then "거래소 · 사기" elseif onlyPage == "sell" then "거래소 · 팔기" elseif onlyPage == "box" then "거래소 · 보관함" else "거래소", W = W, H = H, camera = ShoulderCamera,
		onClose = function()
			ItemCell.hideTip()
			win = nil
		end,
	})
	win.setSub("페릭스 로웰")
	table.insert(win.conns, SmithClient.changed:Connect(function()
		if page == "sell" then
			render()
		end
	end))
	for _, a in { "Gold", "MarketClaim", "Manastone" } do
		table.insert(win.conns, player:GetAttributeChangedSignal(a):Connect(render))
	end
	render()
	win.show()
	askBrowse()
	Remotes.MarketAction:FireServer("mine")
	Remotes.EquipAction:FireServer("sync")
end

function MarketClient.start()
	Remotes.MarketSync.OnClientEvent:Connect(function(e)
		if type(e) ~= "table" then
			return
		end
		if e.browse then
			if e.browse.cat == cat then
				browseList = e.browse.list or {}
			end
		elseif e.mine then
			mineData = e.mine
		elseif e.refresh then
			askBrowse()
			Remotes.MarketAction:FireServer("mine")
		end
		render()
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, who: Player)
		if who == player and prompt:GetAttribute("Market") then
			MarketClient.open(nil)
		end
	end)
end

return MarketClient
