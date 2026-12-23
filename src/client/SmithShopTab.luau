-- 대장간 「장비를 산다」 화면(12-23) — SmithClient 가 불러 씀. 시안 셋을 workspace 속성 SmithShopLook("A"|"B"|"C")으로 비교
--   A 진열장: 왼쪽 물건 칸들(위 = 오늘의 2단계, 아래 = 늘 파는 1단계) + 오른쪽 자세히·비교·구매
--   B 카드: 위에 오늘의 2단계 큰 카드 셋 + 아래 1단계 작은 카드, 카드마다 구매
--   C 목록: 잡화상처럼 한 줄씩(부위 고르기 + 줄마다 구매)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local SmithShop = require(ReplicatedStorage.Shared.Config.SmithShop)
local Daily = require(ReplicatedStorage.Shared.Config.Daily)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local GearUI = require(script.Parent.GearUI)
local Window = require(script.Parent.Window)

local new = UIKit.new
local C = UIKit.C
local L, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local CENTER = Enum.TextXAlignment.Center
local player = Players.LocalPlayer

local M = {}
local sel: string? = nil
local group = "weapon"

local function txt(props)
	local t = UIKit.outline(UIKit.text(props))
	t.RichText = true
	return t
end
local function comma(n: number): string
	local s, k = tostring(math.floor(n)), 0
	repeat
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end
local function gold(): number
	return player:GetAttribute("Gold") or 0
end
local function now(): number
	return workspace:GetServerTimeNow()
end
local function leftText(): string
	local s = math.max(0, Daily.resetAt(now()) - now())
	return string.format("%d시간 %d분 뒤 교체", math.floor(s / 3600), math.floor(s % 3600 / 60))
end
local function usable(it): boolean
	local job = player:GetAttribute("Job") or ""
	if it.slot == "weapon" then
		return (Equipment.JOB_WEAPONS[job] or {})[it.kind] == true
	elseif it.slot == "shield" then
		return Equipment.JOB_SHIELD[job] == true
	end
	return true
end
local function tierColor(tier: number): Color3
	return Equipment.TIERS[tier].color
end
-- 지금 끼고 있는 같은 부위(비교용)
local function worn(ctx, it)
	local uid = (ctx.data.equipped or {})[it.slot]
	for _, x in ctx.data.equipment or {} do
		if x.uid == uid and x.slot == it.slot then
			return x
		end
	end
	return nil
end
local function shortStat(it): string
	local s = Equipment.statsOf(it)
	local p = {}
	for _, k in { { "atk", "공격" }, { "def", "방어" }, { "hp", "체력" } } do
		if s[k[1]] >= 0.5 then
			table.insert(p, k[2] .. " " .. math.floor(s[k[1]] + 0.5))
		end
	end
	if it.slot == "ring" then
		table.insert(p, "옵션 1개")
	end
	return table.concat(p, " · ")
end
local function buy(e)
	Remotes.EquipAction:FireServer("buyGear", e.key)
end
local function buyButton(ctx, parent, pos, size, e, long: boolean?)
	local ok = gold() >= e.price
	return ctx.button(parent, pos, size, if not ok then "골드 부족" elseif long then "구매  " .. comma(e.price) .. " G" else "구매", ok, true, function()
		buy(e)
	end)
end
local function price(parent, pos: UDim2, w: number, n: number, size: number, align)
	local f = new("Frame", { Position = pos, Size = UDim2.fromOffset(w, size + 6), BackgroundTransparency = 1, Parent = parent })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = align or Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 5), Parent = f })
	UIKit.coin(f, UDim2.new(), size + 2)
	txt({ AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, size + 6), Text = comma(n), TextSize = size, TextColor3 = if gold() >= n then C.GOLD else C.DIM, LayoutOrder = 2, Parent = f })
	return f
end
local function head(parent, y: number, text: string, right: string?)
	txt({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(0.6, 0, 0, 24), Text = text, TextSize = 17, TextColor3 = C.GOLD, TextXAlignment = L, Parent = parent })
	if right then
		txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, y + 2), Size = UDim2.new(0.5, 0, 0, 22), Text = right, TextSize = 14, TextColor3 = C.DIM, TextXAlignment = R, Parent = parent })
	end
	Window.goldLine(parent, UDim2.fromOffset(0, y + 26), UDim.new(1, -8))
end
-- 물건 칸: 그림 + (못 쓰면 어둡게)
local function cell(parent, pos: UDim2, s: number, e, on: boolean, pick: () -> ())
	local it = SmithShop.item(e)
	local f = UIKit.panel({ small = true, Position = pos, Size = UDim2.fromOffset(s, s), Parent = parent })
	UIKit.wash(f, tierColor(e.tier), if e.tier >= 2 then 0.72 else 0.88, 1, -90).ZIndex = 0
	local art = GearUI.itemArt(f, it, e.slot, if e.tier >= 2 then C.GOLD else C.TEXT, s * 0.5, nil, 3, UDim2.fromScale(0.86, 0.86))
	if not usable(it) then
		new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 5, Parent = f })
	end
	Window.select(f, on)
	local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
	UIKit.hover(f, hit, { scale = 1.06 })
	hit.Activated:Connect(pick)
	return f, it, art
end

---------------------------------------------------------------- A 진열장
local function lookA(ctx, body)
	local today, always = SmithShop.today(now()), SmithShop.all(1)
	local cur = sel and SmithShop.find(sel, now()) or today[1]
	local left = new("Frame", { Size = UDim2.new(0, 540, 1, 0), BackgroundTransparency = 1, Parent = body })
	head(left, 0, "오늘의 물건 · 2단계", leftText())
	local function pick(e)
		return function()
			sel = e.key
			ctx.render()
		end
	end
	for i, e in today do
		local _, it = cell(left, UDim2.fromOffset((i - 1) * 180, 38), 84, e, e.key == cur.key, pick(e))
		txt({ Position = UDim2.fromOffset((i - 1) * 180 + 92, 42), Size = UDim2.fromOffset(84, 44), Text = Equipment.displayName(it), TextSize = 14, TextColor3 = tierColor(2), TextWrapped = true, TextXAlignment = L, TextYAlignment = Enum.TextYAlignment.Top, Parent = left })
		price(left, UDim2.fromOffset((i - 1) * 180 + 90, 94), 84, e.price, 13, Enum.HorizontalAlignment.Left)
	end
	head(left, 142, "늘 파는 물건 · 1단계")
	for i, e in always do
		local c, r = (i - 1) % 6, math.floor((i - 1) / 6)
		cell(left, UDim2.fromOffset(c * 88, 180 + r * 88), 78, e, e.key == cur.key, pick(e))
	end
	-- 오른쪽: 고른 것
	local it = SmithShop.item(cur)
	local right = UIKit.panel({ small = true, Position = UDim2.fromOffset(556, 0), Size = UDim2.new(1, -556, 1, 0), Parent = body })
	UIKit.wash(right, tierColor(cur.tier), 0.82, 1, 90).ZIndex = 0
	GearUI.itemArt(right, it, cur.slot, C.GOLD, 80, UDim2.new(0.5, 0, 0, 92), 3, UDim2.fromOffset(140, 140))
	txt({ Position = UDim2.fromOffset(14, 172), Size = UDim2.new(1, -28, 0, 28), Text = Equipment.displayName(it), TextSize = 20, TextColor3 = tierColor(cur.tier), TextXAlignment = CENTER, Parent = right })
	txt({ Position = UDim2.fromOffset(14, 200), Size = UDim2.new(1, -28, 0, 20), Text = string.format("%d단계 · %s%s", cur.tier, Equipment.SLOT_NAMES[cur.slot], if usable(it) then "" else ' · <font color="#D2645A">내 직업 불가</font>'), TextSize = 14, TextColor3 = C.DIM, TextXAlignment = CENTER, Parent = right })
	local w = worn(ctx, it)
	txt({ Position = UDim2.fromOffset(20, 236), Size = UDim2.new(1, -40, 0, 20), Text = if w then "지금 장비와 비교" else "빈 칸", TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = right })
	local y = 260
	for _, r in GearUI.compare(it, w) do
		if y > 400 then
			break
		end
		txt({ Position = UDim2.fromOffset(20, y), Size = UDim2.new(0.5, -20, 0, 22), Text = r.k, TextSize = 15, TextColor3 = C.TEXT, TextXAlignment = L, Parent = right })
		txt({ Position = UDim2.new(0.4, 0, 0, y), Size = UDim2.new(0.6, -20, 0, 22), Text = r.text, TextSize = 15, TextColor3 = r.color, TextXAlignment = R, Parent = right })
		y += 24
	end
	if cur.slot == "ring" then
		txt({ Position = UDim2.fromOffset(20, y), Size = UDim2.new(1, -40, 0, 22), Text = "무작위 옵션 1개", TextSize = 15, TextColor3 = C.GOLD, TextXAlignment = L, Parent = right })
	end
	buyButton(ctx, right, UDim2.new(0, 18, 1, -62), UDim2.new(1, -36, 0, 46), cur, true)
end

---------------------------------------------------------------- B 카드
local function lookB(ctx, body)
	head(body, 0, "오늘의 물건", leftText())
	for i, e in SmithShop.today(now()) do
		local it = SmithShop.item(e)
		local f = UIKit.panel({ small = true, Position = UDim2.new((i - 1) / 3, 0, 0, 38), Size = UDim2.new(1 / 3, -10, 0, 150), Parent = body })
		UIKit.wash(f, C.GOLD, 0.8, 1, 0).ZIndex = 0
		GearUI.itemArt(f, it, e.slot, C.GOLD, 60, UDim2.fromOffset(64, 75), 3, UDim2.fromOffset(108, 108))
		txt({ Position = UDim2.fromOffset(126, 14), Size = UDim2.new(1, -136, 0, 24), Text = Equipment.displayName(it), TextSize = 17, TextColor3 = tierColor(2), TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
		txt({ Position = UDim2.fromOffset(126, 40), Size = UDim2.new(1, -136, 0, 20), Text = shortStat(it), TextSize = 14, TextColor3 = C.TEXT, TextXAlignment = L, Parent = f })
		if not usable(it) then
			txt({ Position = UDim2.fromOffset(126, 60), Size = UDim2.new(1, -136, 0, 18), Text = "내 직업 불가", TextSize = 13, TextColor3 = GearUI.BAD, TextXAlignment = L, Parent = f })
		end
		price(f, UDim2.fromOffset(124, 80), 130, e.price, 17, Enum.HorizontalAlignment.Left)
		buyButton(ctx, f, UDim2.new(0, 124, 1, -44), UDim2.new(1, -138, 0, 34), e)
	end
	head(body, 202, "1단계 장비")
	local sc = new("ScrollingFrame", { Position = UDim2.fromOffset(0, 238), Size = UDim2.new(1, 0, 1, -238), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = body })
	for i, e in SmithShop.all(1) do
		local it = SmithShop.item(e)
		local c, r = (i - 1) % 6, math.floor((i - 1) / 6)
		local f = UIKit.panel({ small = true, Position = UDim2.new(c / 6, 2, 0, r * 166 + 2), Size = UDim2.new(1 / 6, -10, 0, 158), Parent = sc })
		GearUI.itemArt(f, it, e.slot, C.TEXT, 40, UDim2.new(0.5, 0, 0, 40), 3, UDim2.fromOffset(66, 66))
		txt({ Position = UDim2.fromOffset(4, 74), Size = UDim2.new(1, -8, 0, 20), Text = Equipment.displayName(it), TextSize = 13, TextColor3 = if usable(it) then C.TEXT else C.DIM, TextXAlignment = CENTER, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
		price(f, UDim2.new(0.5, -60, 0, 94), 120, e.price, 14)
		buyButton(ctx, f, UDim2.new(0, 10, 1, -38), UDim2.new(1, -20, 0, 30), e)
	end
end

---------------------------------------------------------------- C 목록
local GROUPS = { { "weapon", "무기" }, { "heavy", "중갑" }, { "light", "경갑" }, { "etc", "방패 · 반지" } }
local function groupOf(e): string
	return if e.slot == "weapon" then "weapon" elseif e.slot == "shield" or e.slot == "ring" then "etc" elseif e.heavy then "heavy" else "light"
end
local function lookC(ctx, body)
	for i, g in GROUPS do
		local f = ctx.button(body, UDim2.fromOffset(0, (i - 1) * 48), UDim2.fromOffset(150, 40), g[2], true, group == g[1], function()
			group = g[1]
			ctx.render()
		end)
		Window.select(f, group == g[1])
	end
	local sc = new("ScrollingFrame", { Position = UDim2.fromOffset(166, 0), Size = UDim2.new(1, -166, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = body })
	local y = 0
	local function row(e)
		local it = SmithShop.item(e)
		local f = UIKit.panel({ small = true, Position = UDim2.fromOffset(2, y), Size = UDim2.new(1, -12, 0, 58), Parent = sc })
		if e.tier >= 2 then
			UIKit.wash(f, C.GOLD, 0.8, 1, 0).ZIndex = 0
		end
		GearUI.itemArt(f, it, e.slot, C.TEXT, 34, UDim2.fromOffset(34, 29), 3, UDim2.fromOffset(50, 50))
		txt({ Position = UDim2.fromOffset(68, 7), Size = UDim2.new(1, -400, 0, 24), Text = Equipment.displayName(it) .. (if usable(it) then "" else '  <font color="#D2645A">직업 불가</font>'), TextSize = 16, TextColor3 = if e.tier >= 2 then tierColor(2) else C.TEXT, TextXAlignment = L, Parent = f })
		txt({ Position = UDim2.fromOffset(68, 31), Size = UDim2.new(1, -400, 0, 20), Text = shortStat(it), TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = f })
		price(f, UDim2.new(1, -290, 0, 18), 140, e.price, 16, Enum.HorizontalAlignment.Right)
		buyButton(ctx, f, UDim2.new(1, -136, 0, 11), UDim2.fromOffset(122, 36), e)
		y += 64
	end
	head(sc, y, "오늘의 물건 · 2단계", leftText())
	y += 36
	for _, e in SmithShop.today(now()) do
		row(e)
	end
	y += 8
	head(sc, y, "1단계")
	y += 36
	for _, e in SmithShop.all(1) do
		if groupOf(e) == group then
			row(e)
		end
	end
end

-- ctx = { data, button, render }
function M.draw(ctx, body)
	local look = workspace:GetAttribute("SmithShopLook") or "A"
	;(if look == "B" then lookB elseif look == "C" then lookC else lookA)(ctx, body)
end

return M
