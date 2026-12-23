-- 영혼석 상점 창 (8단계 과금, 12-11) — 오른쪽 위 영혼석 칸 · 메뉴 「상점」으로 열림
--   시안 C 고침(12-11 사용자: 「다른 창과 통일성 · 글씨·숫자 촌스럽지 않게 · 확률 공개는 작게 구석에 · 바탕 넓게」)
--   위: VIP 띠(그림 자리 + 혜택 4줄 + 가격) → 탭(추천·게임패스·영혼석·강화·편의·골드·치장) → 그림이 큰 카드 4칸 × 2줄
--   카드: 그림(지금은 선 아이콘, 그래픽 작업 때 트리포 그림) · 이름 · 한 줄 설명 · 가격
--     로벅스 상품은 로벅스 버튼, 영혼석으로도 살 수 있으면 옆에 영혼석 버튼(영혼석은 한 번 더 눌러 확정) · 산 게임패스는 「보유」
--   확률 공개: 창 왼쪽 아래 작은 글자 → 누르면 작은 판(종족 뽑기 · 강화 표)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local IconAssets = require(ReplicatedStorage.Shared.Config.IconAssets)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Window = require(script.Parent.Window)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local Toast = require(script.Parent.Toast)
local QtyBox = require(script.Parent.QtyBox)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)

local new = UIKit.new
local C = UIKit.C
local L = Enum.TextXAlignment.Left

local SoulShopClient = {}
local player = Players.LocalPlayer

local W, H = 1280, 800
local IW, IH = W - 36, H - 80
local ROBUX = "rbxasset://textures/ui/common/robux.png"
local win = nil
local tab = "pick"
local confirmKey = nil -- 영혼석으로 사기: 한 번 누르면 「확인」, 한 번 더 누르면 산다
local qtys: { [string]: number } = {} -- 12-17 영혼석으로 살 개수(상품 키 → 개수)
local oddsOpen = false
local render: () -> ()

local function txt(props)
	local t = UIKit.outline(UIKit.text(props))
	t.RichText = true
	return t
end

local function comma(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

local function owned(item): boolean
	return item.kind == "pass" and player:GetAttribute("Pass_" .. item.key) == true
end

-- 값 버튼 공통: 아이콘(로벅스 그림 · 영혼석) + 숫자
local function priceButton(parent, pos: UDim2, size: UDim2, opts)
	local f = UIKit.panel({ small = true, Position = pos, Size = size, Parent = parent })
	if opts.glow then
		UIKit.wash(f, C.GOLD, 0.72, 1, 90).ZIndex = 0
		local ring = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = f })
		new("UIStroke", { Color = C.GOLD, Thickness = 1.5, Transparency = 0.15, Parent = ring })
	end
	local ts = opts.size or 19
	if opts.text then -- 12-17: 긴 글(「영혼석 24,255 쓰기 (99장)」)이 반쪽 버튼에서 넘치지 않게 칸에 맞춰 줄임
		local t = txt({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -12, 1, -8), Text = opts.text, TextScaled = true, TextColor3 = opts.color or C.DIM, Parent = f })
		new("UITextSizeConstraint", { MaxTextSize = ts, MinTextSize = 10, Parent = t })
	else
		local row = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = f })
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), Parent = row })
		if opts.stone then
			local holder = new("Frame", { Size = UDim2.fromOffset(ts, ts), BackgroundTransparency = 1, LayoutOrder = 1, Parent = row })
			UIKit.gem(holder, UDim2.fromOffset(0, 0), ts)
		else
			new("ImageLabel", { Size = UDim2.fromOffset(ts, ts), BackgroundTransparency = 1, Image = ROBUX, ImageColor3 = C.GOLD, LayoutOrder = 1, Parent = row })
		end
		local n = txt({ Size = UDim2.fromOffset(0, ts + 6), AutomaticSize = Enum.AutomaticSize.X, Text = comma(opts.value), TextSize = ts, FontFace = UIKit.FontHeavy, TextColor3 = if opts.stone then C.TEXT else C.GOLD, LayoutOrder = 2, Parent = row })
		n.TextXAlignment = L
		if opts.suffix then -- 12-17 개수(「5장」)
			local sfx = txt({ Size = UDim2.fromOffset(0, ts + 6), AutomaticSize = Enum.AutomaticSize.X, Text = opts.suffix, TextSize = ts - 4, TextColor3 = C.DIM, LayoutOrder = 3, Parent = row })
			sfx.TextXAlignment = L
		end
	end
	if opts.onClick then
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
		UIKit.hover(f, hit)
		hit.Activated:Connect(opts.onClick)
	end
	return f
end

-- 카드 아래 값 버튼들(로벅스 · 영혼석 · 보유)
local function priceRow(parent, item, y: number, h: number, big: boolean?)
	if owned(item) then
		priceButton(parent, UDim2.new(0, 12, 0, y), UDim2.new(1, -24, 0, h), { text = "보유", size = if big then 24 else 19 })
		return
	end
	local robux = item.kind ~= "stone" and item.id ~= 0
	local stone = item.stonePrice ~= nil
	local q = if Shop.multi(item) then math.clamp(qtys[item.key] or 1, 1, Shop.STONE_BUY_MAX) else 1
	local unit = if q > 1 then (if item.goldHours then "×" .. q else q .. "장") else nil
	local total = (item.stonePrice or 0) * q
	local function buyStone()
		if confirmKey == item.key then
			confirmKey = nil
			Remotes.SoulShopAction:FireServer("buyStone", item.key, q)
			render()
		else
			confirmKey = item.key
			render()
		end
	end
	local stoneOpts = if confirmKey == item.key
		then { text = string.format("%s %s", if q > 1 then comma(total) else "영혼석 " .. comma(total), if q > 1 then "확정" else "쓰기"), color = C.GOLD, glow = true, size = 16, onClick = buyStone } -- 개수는 위 칸에 보여서 뺌(반쪽 버튼에 한 줄로)
		else { stone = true, value = total, suffix = unit, onClick = buyStone }
	if robux and stone then
		priceButton(parent, UDim2.new(0, 12, 0, y), UDim2.new(0.5, -16, 0, h), { value = item.price, glow = true, onClick = function()
			SoulShopClient.buy(item)
		end })
		priceButton(parent, UDim2.new(0.5, 4, 0, y), UDim2.new(0.5, -16, 0, h), stoneOpts)
	elseif robux then
		priceButton(parent, UDim2.new(0, 12, 0, y), UDim2.new(1, -24, 0, h), { value = item.price, glow = true, size = if big then 24 else 19, onClick = function()
			SoulShopClient.buy(item)
		end })
	elseif stone then
		priceButton(parent, UDim2.new(0, 12, 0, y), UDim2.new(1, -24, 0, h), stoneOpts)
	end
end

-- 영혼석 더미 · 금화 더미 그림(클수록 많아짐)
local SPOTS = {
	{ { 0, 0 } },
	{ { -0.55, 0.1 }, { 0.55, 0.1 } },
	{ { -0.7, 0.25 }, { 0.7, 0.25 }, { 0, -0.35 } },
	{ { -0.95, 0.3 }, { 0, 0.3 }, { 0.95, 0.3 }, { -0.45, -0.45 }, { 0.45, -0.45 } },
}
local function pile(parent, n: number, s: number, draw, cx: number?)
	for _, p in SPOTS[math.clamp(n, 1, 4)] do
		draw(parent, UDim2.new(cx or 0.5, p[1] * s - s / 2, 0.58, p[2] * s - s / 2), s) -- 조금 아래로(위 보너스 띠와 안 겹치게)
	end
end

-- 카드 하나
local function card(parent, item, x: number, y: number, cw: number, ch: number)
	local f = UIKit.panel({ small = true, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(cw, ch), Parent = parent })
	if item.best then
		local ring = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = f })
		new("UIStroke", { Color = C.GOLD, Thickness = 1.5, Transparency = 0.2, Parent = ring })
	end
	-- 그림 자리
	local multi = Shop.multi(item) -- 12-17: 영혼석으로 여러 개 — 그림 칸 오른쪽에 [−][개수][+](카드가 낮아 줄을 더 못 넣음), 아이콘은 왼쪽으로
	local ART = math.max(60, ch - 132) -- 그림 + 이름 + 설명 + 가격이 겹치지 않게
	local art = new("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, ART), BackgroundColor3 = C.WELL, BorderSizePixel = 0, Parent = f })
	new("UIStroke", { Color = C.INNER, Thickness = 1, Transparency = 0.5, Parent = art })
	UIKit.wash(art, C.GOLD, 0.92, 1, 90)
	if item.stones then
		pile(art, item.gems or 1, math.floor(ART * 0.34), UIKit.gem)
	elseif item.goldHours then -- 12-17: 개수 칸(오른쪽)과 안 겹치게 개수를 고르는 카드는 더미를 왼쪽에
		pile(art, item.coins or 1, math.floor(ART * 0.34), UIKit.coin, if multi then 0.2 else 0.5)
	else
		local x = if multi then UDim2.new(0, 16, 0.5, -ART * 0.28) else UDim2.new(0.5, -ART * 0.28, 0.5, -ART * 0.28)
		local g = item.grant or {}
		local img = IconAssets.itemOf(if g.item then g.item[1] elseif g.raceRerolls then "race_ticket" else nil) -- 12-23 이용권 그림
		local pass = IconAssets.pass[item.key]
		if pass then -- 게임패스: 픽셀 동전(32칸 그림이라 32의 배수일 때 칸이 고름)
			local s = if ART >= 72 then 64 else math.floor(ART * 0.88)
			new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s, s), BackgroundTransparency = 1, Image = pass, ResampleMode = Enum.ResamplerMode.Pixelated, Parent = art })
		elseif img then
			local s = math.floor(ART * 0.92)
			new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = if multi then UDim2.new(0, 8 + s / 2, 0.5, 0) else UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s, s), BackgroundTransparency = 1, Image = img, Parent = art })
		else
			UIKit.icon(art, item.icon or "shop", x, math.floor(ART * 0.56), C.GOLD)
		end
	end
	local bonus = Shop.bonus(item)
	if bonus > 0 then
		local tagW = if item.best then 132 else 70
		local tag = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 4), Size = UDim2.fromOffset(tagW, 22), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, ZIndex = 3, Parent = f })
		UIKit.text({ Size = UDim2.fromScale(1, 1), Text = (if item.best then "가장 이득 " else "") .. "+" .. bonus .. "%", TextSize = 14, TextColor3 = C.PANEL, ZIndex = 4, Parent = tag })
	end
	local ty = 8 + ART + 10
	txt({ Position = UDim2.fromOffset(14, ty), Size = UDim2.new(1, -28, 0, 26), Text = item.name, TextSize = 21, TextColor3 = C.TEXT, TextXAlignment = L, Parent = f })
	local desc = item.desc
	if not desc then
		if item.stones then
			desc = string.format("기본 %s개 + 보너스", comma(item.price * Shop.STONE_PER_ROBUX))
		elseif item.goldHours then -- 12-17 재화 기준: 지금 내 레벨에서 그만큼 사냥한 골드 — 사용자 「사냥 몇 시간치는 짜치니 금액만」
			local lv = player:GetAttribute("Level") or 1
			desc = string.format('<font color="#D6B46C">%s G</font>', comma(Economy.goldPack(lv, item.goldHours, item.goldBonus)))
		else
			desc = ""
		end
	end
	txt({ Position = UDim2.fromOffset(14, ty + 28), Size = UDim2.new(1, -28, 0, 20), Text = desc, TextSize = 15, TextColor3 = C.DIM, TextXAlignment = L, Parent = f })
	if multi then
		local q = math.clamp(qtys[item.key] or 1, 1, Shop.STONE_BUY_MAX)
		local qh = math.min(34, ART - 12)
		txt({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -QtyBox.W - 18, 0, 8 + ART / 2), Size = UDim2.fromOffset(60, 20), Text = "개수", TextSize = 14, TextColor3 = C.DIM, TextXAlignment = Enum.TextXAlignment.Right, Parent = f })
		QtyBox.create(f, UDim2.new(1, -QtyBox.W - 14, 0, 8 + ART / 2 - qh / 2), q, Shop.STONE_BUY_MAX, function(v)
			qtys[item.key] = v
			if confirmKey == item.key then
				confirmKey = nil -- 개수가 바뀌면 확인을 다시(합계가 달라짐)
			end
			render()
		end, qh)
	end
	priceRow(f, item, ch - 54, 42)
	return f
end

local function drawVip(body)
	local v = Shop.VIP
	local f = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 168), Parent = body })
	UIKit.wash(f, C.GOLD, 0.8, 1, 0)
	local ring = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = f })
	new("UIStroke", { Color = C.GOLD, Thickness = 1.5, Transparency = 0.25, Parent = ring })
	-- 그림 자리(왼쪽)
	local art = new("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.new(0, 260, 1, -20), BackgroundColor3 = C.WELL, BorderSizePixel = 0, Parent = f })
	new("UIStroke", { Color = C.INNER, Thickness = 1, Transparency = 0.5, Parent = art })
	new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(128, 128), BackgroundTransparency = 1, Image = IconAssets.pass.VIP, ResampleMode = Enum.ResamplerMode.Pixelated, Parent = art })
	-- 글
	txt({ Position = UDim2.fromOffset(294, 16), Size = UDim2.fromOffset(300, 44), Text = "VIP", TextSize = 40, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, TextXAlignment = L, Parent = f })
	txt({ Position = UDim2.fromOffset(380, 26), Size = UDim2.fromOffset(300, 28), Text = "영구", TextSize = 17, TextColor3 = C.DIM, TextXAlignment = L, Parent = f })
	for i, p in v.perks do
		local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
		local px, py = 294 + col * 330, 72 + row * 36
		new("Frame", { Position = UDim2.fromOffset(px, py + 10), Size = UDim2.fromOffset(7, 7), Rotation = 45, BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = f })
		txt({ Position = UDim2.fromOffset(px + 18, py), Size = UDim2.fromOffset(320, 28), Text = p, TextSize = 18, TextColor3 = C.TEXT, TextXAlignment = L, Parent = f })
	end
	local holder = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(248, 60), BackgroundTransparency = 1, Parent = f })
	priceRow(holder, v, 0, 60, true)
end

local function tabButton(parent, x: number, t)
	local on = tab == t.id
	local f = UIKit.panel({ small = true, Position = UDim2.fromOffset(x, 186), Size = UDim2.fromOffset(150, 42), Parent = parent })
	if on then
		UIKit.wash(f, C.GOLD, 0.55, 1, 90).ZIndex = 0
		local ring = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = f })
		new("UIStroke", { Color = C.GOLD, Thickness = 1.5, Transparency = 0.1, Parent = ring })
	end
	txt({ Size = UDim2.fromScale(1, 1), Text = t.name, TextSize = 18, TextColor3 = if on then C.GOLD else C.DIM, Parent = f })
	local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
	UIKit.hover(f, hit)
	hit.Activated:Connect(function()
		if tab ~= t.id then
			tab = t.id
			confirmKey = nil
			render()
		end
	end)
end

-- 확률 공개 작은 판(왼쪽 아래)
local function drawOdds(body)
	local pw, ph = 470, 400
	local f = UIKit.panel({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -30), Size = UDim2.fromOffset(pw, ph), noFx = true, BackgroundTransparency = 0, ZIndex = 20, Parent = body })
	txt({ Position = UDim2.fromOffset(16, 12), Size = UDim2.fromOffset(300, 26), Text = "확률 공개", TextSize = 20, TextColor3 = C.GOLD, TextXAlignment = L, ZIndex = 21, Parent = f })
	local close = txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 12), Size = UDim2.fromOffset(60, 26), Text = "닫기", TextSize = 16, TextColor3 = C.DIM, ZIndex = 21, Parent = f })
	new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 22, Parent = close }).Activated:Connect(function()
		oddsOpen = false
		render()
	end)
	-- 종족 뽑기
	local names = {}
	for _, id in Races.order do
		table.insert(names, Races.list[id].name)
	end
	local each = math.floor(1000 / #Races.order + 0.5) / 10
	txt({ Position = UDim2.fromOffset(16, 46), Size = UDim2.new(1, -32, 0, 22), Text = string.format("종족 뽑기 · %s 각 %s%%", table.concat(names, " · "), tostring(each)), TextSize = 15, TextColor3 = C.TEXT, TextXAlignment = L, ZIndex = 21, Parent = f })
	-- 강화 표(일반 · 넘버스)
	local scroll = new("ScrollingFrame", {
		Position = UDim2.fromOffset(16, 78), Size = UDim2.new(1, -32, 1, -92), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 4, ScrollBarImageColor3 = C.INNER, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 21, Parent = f,
	})
	new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
	local order = 0
	local function line(text: string, color: Color3?)
		order += 1
		txt({ Size = UDim2.new(1, -8, 0, 20), Text = text, TextSize = 14, TextColor3 = color or C.TEXT, TextXAlignment = L, LayoutOrder = order, ZIndex = 21, Parent = scroll })
	end
	local function tableOf(title: string, rows)
		line(title, C.GOLD)
		for i, r in rows do
			local fail = if r[2] > 0 then string.format("실패 −%d", r[2]) else "실패해도 그대로"
			line(string.format("+%d → +%d   성공 %d%% · %s%s", i - 1, i, r[1], fail, if r[3] > 0 then string.format(" · 파괴 %d%%", r[3]) else ""))
		end
	end
	tableOf("강화 (일반 장비)", Equipment.ENHANCE)
	tableOf("강화 (넘버스)", Equipment.ENHANCE_NUMBERS)
	line("강화 확률 상승권: 성공 +10% · 강화 보호권: 파괴 대신 −1", C.DIM)
	-- 정수 강화(12-16, 신전)
	local EssenceEnh = require(ReplicatedStorage.Shared.Config.EssenceEnh)
	line("정수 강화 (신전)", C.GOLD)
	for i, r in EssenceEnh.RATE do
		line(string.format("+%d → +%d   성공 %s · %s", i - 1, i, EssenceEnh.pct(r), if EssenceEnh.breaks(i) then "실패하면 정수 파괴" else "실패해도 그대로"))
	end
	line("확률 상승권: 확률 ×1.5 · 보호권: 실패해도 파괴 안 됨", C.DIM)
end

render = function()
	if not win then
		return
	end
	local body = win.body
	for _, c in body:GetChildren() do
		c:Destroy()
	end
	win.setSub(string.format("영혼석 %s", comma(player:GetAttribute("Soulstone") or 0)))
	drawVip(body)
	for i, t in Shop.TABS do
		tabButton(body, (i - 1) * 162, t)
	end
	-- 카드 격자
	local items = {}
	for _, it in Shop.list do
		if table.find(it.tabs, tab) then
			table.insert(items, it)
		end
	end
	local gridY = 246
	local COLS, GAP = 4, 18
	local cw = math.floor((IW - GAP * (COLS - 1)) / COLS)
	local ch = math.floor((IH - gridY - 34 - GAP) / 2) -- 두 줄이 꼭 들어가게
	if #items == 0 then
		txt({ Position = UDim2.fromOffset(0, gridY + 120), Size = UDim2.new(1, 0, 0, 30), Text = "준비 중", TextSize = 20, TextColor3 = C.DIM, Parent = body })
	end
	local scroll = new("ScrollingFrame", {
		Position = UDim2.fromOffset(0, gridY), Size = UDim2.new(1, 0, 1, -gridY - 34), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 4, ScrollBarImageColor3 = C.INNER, CanvasSize = UDim2.fromOffset(0, math.ceil(#items / COLS) * (ch + GAP)), Parent = body,
	})
	for i, it in items do
		local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
		card(scroll, it, col * (cw + GAP), row * (ch + GAP), cw, ch)
	end
	-- 확률 공개: 왼쪽 아래 작게
	local link = txt({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.fromOffset(240, 24), Text = "<u>확률 공개</u> · 종족 뽑기 · 강화", TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, Parent = body })
	new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = link }).Activated:Connect(function()
		oddsOpen = not oddsOpen
		render()
	end)
	if oddsOpen then
		drawOdds(body)
	end
end

function SoulShopClient.buy(item)
	if (item.id or 0) == 0 then
		Toast.show("아직 상품을 준비 중이다", "warn")
		return
	end
	if item.kind == "pass" then
		MarketplaceService:PromptGamePassPurchase(player, item.id)
	else
		MarketplaceService:PromptProductPurchase(player, item.id)
	end
end

function SoulShopClient.open(startTab: string?)
	tab = startTab or "pick"
	confirmKey, oddsOpen = nil, false
	qtys = {}
	win = Window.open({
		name = "SoulShopWindow", title = "영혼석 상점", W = W, H = H, camera = ShoulderCamera,
		onClose = function()
			win = nil
		end,
	})
	table.insert(win.conns, player.AttributeChanged:Connect(function(a)
		if a == "Soulstone" or string.sub(a, 1, 5) == "Pass_" then
			confirmKey = nil
			render()
		end
	end))
	render()
	win.show()
end

return SoulShopClient
