-- 대장간 「장비를 산다」 화면(12-23) — SmithClient 가 불러 씀. 시안 C(목록) 확정: 왼쪽 부위 고르기 + 오른쪽 한 줄씩(위 = 오늘의 2단계, 아래 = 늘 파는 1단계)
--   내 직업이 못 드는 무기도 살 수 있다(사용자 「강화해서 친구 주거나 할 수 있잖아, 장착만 못 하게」) — 이름 옆에 「장착 불가」만 적음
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
local player = Players.LocalPlayer

local M = {}
local group = "weapon"
local scrollY = 0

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
local function buyButton(ctx, parent, pos, size, e)
	local ok = gold() >= e.price
	return ctx.button(parent, pos, size, if ok then "구매" else "골드 부족", ok, true, function()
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
local GROUPS = { { "weapon", "무기" }, { "heavy", "중갑" }, { "light", "경갑" }, { "etc", "방패 · 반지" } }
local function groupOf(e): string
	return if e.slot == "weapon" then "weapon" elseif e.slot == "shield" or e.slot == "ring" then "etc" elseif e.heavy then "heavy" else "light"
end
-- ctx = { data, button, render }
function M.draw(ctx, body)
	for i, g in GROUPS do
		local f = ctx.button(body, UDim2.fromOffset(0, (i - 1) * 48), UDim2.fromOffset(150, 40), g[2], true, group == g[1], function()
			group = g[1]
			scrollY = 0
			ctx.render()
		end)
		Window.select(f, group == g[1])
	end
	local sc = new("ScrollingFrame", { Position = UDim2.fromOffset(166, 0), Size = UDim2.new(1, -166, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = body })
	task.defer(function() -- 살 때마다 다시 그려도 보던 자리 그대로
		if sc.Parent then
			sc.CanvasPosition = Vector2.new(0, scrollY)
			sc:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
				scrollY = sc.CanvasPosition.Y
			end)
		end
	end)
	local y = 0
	local function row(e)
		local it = SmithShop.item(e)
		local f = UIKit.panel({ small = true, Position = UDim2.fromOffset(2, y), Size = UDim2.new(1, -12, 0, 58), Parent = sc })
		if e.tier >= 2 then
			UIKit.wash(f, C.GOLD, 0.8, 1, 0).ZIndex = 0
		end
		GearUI.itemArt(f, it, e.slot, C.TEXT, 34, UDim2.fromOffset(34, 29), 3, UDim2.fromOffset(50, 50))
		txt({ Position = UDim2.fromOffset(68, 7), Size = UDim2.new(1, -400, 0, 24), Text = Equipment.displayName(it) .. (if usable(it) then "" else '  <font color="#A09A8E">장착 불가</font>'), TextSize = 16, TextColor3 = if e.tier >= 2 then tierColor(2) else C.TEXT, TextXAlignment = L, Parent = f })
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

return M
