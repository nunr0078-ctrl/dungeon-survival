-- 영혼석 상점 창 (8단계 과금, 12-11) — 오른쪽 위 영혼석 칸을 누르면 열림
--   시안 C 고침(12-11 사용자: 「다른 창과 통일성 · 글씨·숫자 촌스럽지 않게 · 확률 공개는 작게 구석에 · 바탕 넓게」)
--   위: VIP 띠(그림 자리 + 혜택 4줄 + 가격) → 탭(추천·게임패스·영혼석·강화·편의·치장) → 그림이 큰 카드 4칸씩
--   카드: 그림(지금은 선 아이콘, 그래픽 작업 때 트리포 그림) · 이름 · 한 줄 설명 · 로벅스 가격(산 게임패스는 「보유」)
--   확률 공개는 창 왼쪽 아래 작은 글자
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local Window = require(script.Parent.Window)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local Toast = require(script.Parent.Toast)

local new = UIKit.new
local C = UIKit.C
local L, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local SoulShopClient = {}
local player = Players.LocalPlayer

local W, H = 1280, 800
local IW, IH = W - 36, H - 80
local ROBUX = "rbxasset://textures/ui/common/robux.png"
local win = nil
local tab = "pick"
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

-- 가격 버튼(로벅스 그림 + 숫자) · 산 게임패스는 「보유」
local function priceButton(parent, pos: UDim2, size: UDim2, item, big: boolean?)
	local f = UIKit.panel({ small = true, Position = pos, Size = size, Parent = parent })
	local have = owned(item)
	if not have then
		UIKit.wash(f, C.GOLD, 0.72, 1, 90).ZIndex = 0
		local ring = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = f })
		new("UIStroke", { Color = C.GOLD, Thickness = 1.5, Transparency = 0.15, Parent = ring })
	end
	local ts = if big then 24 else 19
	if have then
		txt({ Size = UDim2.fromScale(1, 1), Text = "보유", TextSize = ts, TextColor3 = C.DIM, Parent = f })
	else
		local row = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = f })
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), Parent = row })
		new("ImageLabel", { Size = UDim2.fromOffset(ts, ts), BackgroundTransparency = 1, Image = ROBUX, ImageColor3 = C.GOLD, LayoutOrder = 1, Parent = row })
		local n = txt({ Size = UDim2.fromOffset(0, ts + 6), AutomaticSize = Enum.AutomaticSize.X, Text = comma(item.price), TextSize = ts, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, LayoutOrder = 2, Parent = row })
		n.TextXAlignment = L
	end
	local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
	UIKit.hover(f, hit)
	hit.Activated:Connect(function()
		if have then
			return
		end
		SoulShopClient.buy(item)
	end)
	return f
end

-- 영혼석 더미 그림(개수가 클수록 보석이 많아짐)
local function gemPile(parent, n: number, s: number)
	local spots = {
		{ { 0, 0 } },
		{ { -0.55, 0.1 }, { 0.55, 0.1 } },
		{ { -0.7, 0.25 }, { 0.7, 0.25 }, { 0, -0.35 } },
		{ { -0.95, 0.3 }, { 0, 0.3 }, { 0.95, 0.3 }, { -0.45, -0.45 }, { 0.45, -0.45 } },
	}
	for _, p in spots[math.clamp(n, 1, 4)] do
		UIKit.gem(parent, UDim2.new(0.5, p[1] * s - s / 2, 0.5, p[2] * s - s / 2), s)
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
	local ART = math.max(60, ch - 132) -- 그림 + 이름 + 설명 + 가격이 겹치지 않게
	local art = new("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, ART), BackgroundColor3 = C.WELL, BorderSizePixel = 0, Parent = f })
	new("UIStroke", { Color = C.INNER, Thickness = 1, Transparency = 0.5, Parent = art })
	UIKit.wash(art, C.GOLD, 0.92, 1, 90)
	if item.stones then
		gemPile(art, item.gems or 1, math.floor(ART * 0.34))
	else
		UIKit.icon(art, item.icon or "shop", UDim2.new(0.5, -ART * 0.28, 0.5, -ART * 0.28), math.floor(ART * 0.56), C.GOLD)
	end
	local bonus = Shop.bonus(item)
	if bonus > 0 then
		local tagW = if item.best then 132 else 70
		local tag = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.fromOffset(tagW, 26), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, ZIndex = 3, Parent = f })
		UIKit.text({ Size = UDim2.fromScale(1, 1), Text = (if item.best then "가장 이득 " else "") .. "+" .. bonus .. "%", TextSize = 15, TextColor3 = C.PANEL, ZIndex = 4, Parent = tag })
	end
	local ty = 8 + ART + 10
	txt({ Position = UDim2.fromOffset(14, ty), Size = UDim2.new(1, -28, 0, 26), Text = item.name, TextSize = 21, TextColor3 = C.TEXT, TextXAlignment = L, Parent = f })
	local desc = item.desc or (if item.stones then string.format("기본 %s개 + 보너스", comma(item.price * Shop.BASE_RATE)) else "")
	txt({ Position = UDim2.fromOffset(14, ty + 28), Size = UDim2.new(1, -28, 0, 20), Text = desc, TextSize = 15, TextColor3 = C.DIM, TextXAlignment = L, Parent = f })
	priceButton(f, UDim2.new(0, 12, 1, -54), UDim2.new(1, -24, 0, 42), item)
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
	UIKit.icon(art, "shop", UDim2.new(0.5, -48, 0.5, -48), 96, C.GOLD)
	-- 글
	txt({ Position = UDim2.fromOffset(294, 16), Size = UDim2.fromOffset(300, 44), Text = "VIP", TextSize = 40, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, TextXAlignment = L, Parent = f })
	txt({ Position = UDim2.fromOffset(380, 26), Size = UDim2.fromOffset(300, 28), Text = "영구", TextSize = 17, TextColor3 = C.DIM, TextXAlignment = L, Parent = f })
	for i, p in v.perks do
		local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
		local px, py = 294 + col * 330, 72 + row * 36
		new("Frame", { Position = UDim2.fromOffset(px, py + 10), Size = UDim2.fromOffset(7, 7), Rotation = 45, BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = f })
		txt({ Position = UDim2.fromOffset(px + 18, py), Size = UDim2.fromOffset(310, 28), Text = p, TextSize = 18, TextColor3 = C.TEXT, TextXAlignment = L, Parent = f })
	end
	priceButton(f, UDim2.new(1, -244, 0.5, -30), UDim2.fromOffset(224, 60), v, true)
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
			render()
		end
	end)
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
	local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = link })
	hit.Activated:Connect(function()
		Toast.show("확률 공개 창은 다음에", "warn")
	end)
end

function SoulShopClient.buy(item)
	if (item.id or 0) == 0 then
		Toast.show("아직 상품을 준비 중이다", "warn")
		return
	end
	local MarketplaceService = game:GetService("MarketplaceService")
	if item.kind == "pass" then
		MarketplaceService:PromptGamePassPurchase(player, item.id)
	else
		MarketplaceService:PromptProductPurchase(player, item.id)
	end
end

function SoulShopClient.open(startTab: string?)
	tab = startTab or "pick"
	win = Window.open({
		name = "SoulShopWindow", title = "영혼석 상점", W = W, H = H, camera = ShoulderCamera,
		onClose = function()
			win = nil
		end,
	})
	table.insert(win.conns, player.AttributeChanged:Connect(function(a)
		if a == "Soulstone" or string.sub(a, 1, 5) == "Pass_" then
			render()
		end
	end))
	render()
	win.show()
end

return SoulShopClient
