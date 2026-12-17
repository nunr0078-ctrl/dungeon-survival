-- 신전 · 정수 강화 창(12-16 밤 사용자 컨펌: 시안 A 「대장간식」 — 왼쪽 흡수한 정수 목록, 오른쪽 자세히)
--   수치는 Config/EssenceEnh. 서버가 EssEnhResult 로 결과를 보내면 창 가운데 크게 성공/실패/파괴를 띄운다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Essences = require(ReplicatedStorage.Shared.Config.Essences)
local EssenceEnh = require(ReplicatedStorage.Shared.Config.EssenceEnh)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Stats = require(ReplicatedStorage.Shared.Config.Stats)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Window = require(script.Parent.Window)
local ShoulderCamera = require(script.Parent.ShoulderCamera)

local new = UIKit.new
local C = UIKit.C
local L, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local player = Players.LocalPlayer

local EssenceEnhWindow = {}

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 138, 122)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 211, 110)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(123, 224, 160)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(122, 176, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 155, 255)),
})
local GOOD_HEX, BAD_HEX, DIM_HEX, GOLD_HEX = "96C878", "E2685C", "A09A8E", "D6B46C"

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

-- 정수 구슬(동그라미 + 은은한 빛)
local function orb(parent: Instance, pos: UDim2, size: number, color: Color3, rainbow: boolean?)
	local holder = new("Frame", { Position = pos, Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Parent = parent })
	local glow = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.35, 1.35),
		BackgroundColor3 = color, BackgroundTransparency = 0.82, BorderSizePixel = 0, Parent = holder,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = glow })
	local b = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = if rainbow then Color3.new(1, 1, 1) else color, BorderSizePixel = 0, Parent = holder })
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = b })
	new("UIStroke", { Color = Color3.fromRGB(10, 10, 11), Thickness = 2, Parent = b })
	if rainbow then
		new("UIGradient", { Color = RAINBOW, Rotation = -45, Parent = b })
	end
	local shine = new("Frame", {
		Position = UDim2.fromScale(0.2, 0.16), Size = UDim2.fromScale(0.34, 0.26), BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.55, BorderSizePixel = 0, Parent = b,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = shine })
	return holder
end

local function absorbed()
	local list = {}
	local levels = string.split(player:GetAttribute("EssenceEnh") or "", ",")
	local i = 0
	for part in string.gmatch(player:GetAttribute("Essences") or "", "[^,]+") do
		i += 1
		local id, color = part:match("^(%w+):(%d+)$")
		if id and Essences.list[id] then
			table.insert(list, { index = i, id = id, color = tonumber(color) or 1, enh = tonumber(levels[i]) or 0 })
		end
	end
	return list
end

local function invCount(id: string): number
	local n = 0
	for part in string.gmatch(player:GetAttribute("EssenceInvIds") or "", "[^,]+") do
		if part == id then
			n += 1
		end
	end
	return n
end

local function button(parent, pos: UDim2, size: UDim2, text: string, enabled: boolean, primary: boolean?, onClick)
	local f = UIKit.panel({ small = true, Position = pos, Size = size, Parent = parent })
	if primary and enabled then
		UIKit.wash(f, C.GOLD, 0.55, 1, 90).ZIndex = 0
	end
	if not enabled then
		f.BackgroundTransparency = 0.4
	end
	txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = if primary then 22 else 16, TextColor3 = if not enabled then C.DIM elseif primary then C.GOLD else C.TEXT, Parent = f })
	if enabled then
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
		UIKit.hover(f, hit)
		hit.Activated:Connect(onClick)
	end
	return f
end

local win
local selected = 1
local useUp, useGuard = false, false

function EssenceEnhWindow.isOpen(): boolean
	return win ~= nil
end

function EssenceEnhWindow.open()
	if win then
		return
	end
	win = Window.open({
		name = "EssenceEnhWindow", title = "신전 · 정수 강화", W = 1000, H = 620, camera = ShoulderCamera,
		onClose = function()
			win = nil
		end,
	})
	local body = win.body
	local left = new("Frame", { Size = UDim2.new(0, 280, 1, 0), BackgroundTransparency = 1, Parent = body })
	local right = UIKit.panel({ small = true, Position = UDim2.fromOffset(300, 0), Size = UDim2.new(1, -300, 1, 0), Parent = body })
	local content = new("Frame", { Position = UDim2.fromOffset(22, 18), Size = UDim2.new(1, -44, 1, -36), BackgroundTransparency = 1, Parent = right })
	local busy = false

	local render
	render = function()
		left:ClearAllChildren()
		content:ClearAllChildren()
		local list = absorbed()
		win.setSub(string.format('<font color="#%s">확률 상승권 %d · 보호권 %d</font>', GOLD_HEX,
			player:GetAttribute("EssEnhUpTickets") or 0, player:GetAttribute("EssEnhGuardTickets") or 0))
		if #list == 0 then
			txt({ Position = UDim2.fromOffset(0, 180), Size = UDim2.new(1, 0, 0, 34), Text = "강화할 정수가 없다", TextSize = 26, TextColor3 = C.DIM, Parent = content })
			txt({ Position = UDim2.fromOffset(0, 220), Size = UDim2.new(1, 0, 0, 26), Text = "정수를 흡수한 뒤에 다시 찾아오세요.", TextSize = 18, TextColor3 = C.DIM, Parent = content })
			return
		end
		selected = math.clamp(selected, 1, #list)
		-- 왼쪽: 흡수한 정수
		for i, ess in list do
			local e = Essences.list[ess.id]
			local c = e.colors[ess.color] or e.colors[1]
			local cell = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, (i - 1) * 84), Size = UDim2.new(1, 0, 0, 74), Parent = left })
			orb(cell, UDim2.fromOffset(14, 17), 40, c.color, e.rainbow)
			local nm = txt({ Position = UDim2.fromOffset(66, 12), Size = UDim2.new(1, -130, 0, 26), Text = e.name .. "의 정수", TextSize = 20, TextScaled = true, TextColor3 = if i == selected then C.GOLD else C.TEXT, TextXAlignment = L, Parent = cell })
			new("UITextSizeConstraint", { MaxTextSize = 20, Parent = nm })
			txt({ Position = UDim2.fromOffset(66, 40), Size = UDim2.new(1, -130, 0, 20), Text = string.format("%d등급%s", e.grade, if e.guardian then " · 수호자" else ""), TextSize = 15, TextColor3 = C.DIM, TextXAlignment = L, Parent = cell })
			txt({ Position = UDim2.new(1, -66, 0, 0), Size = UDim2.new(0, 54, 1, 0), Text = "+" .. ess.enh, TextSize = 24, TextColor3 = C.GOLD, TextXAlignment = R, Parent = cell })
			Window.select(cell, i == selected)
			local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
			UIKit.hover(cell, hit)
			hit.Activated:Connect(function()
				if selected ~= i then
					selected = i
					render()
				end
			end)
		end

		-- 오른쪽: 고른 정수 자세히
		local ess = list[selected]
		local e = Essences.list[ess.id]
		local c = e.colors[ess.color] or e.colors[1]
		local lv = ess.enh
		orb(content, UDim2.fromOffset(0, 0), 62, c.color, e.rainbow)
		txt({ Position = UDim2.fromOffset(80, 2), Size = UDim2.new(1, -86, 0, 34), Text = string.format("%s의 정수 <font color=\"#%s\">+%d</font>", e.name, GOLD_HEX, lv), TextSize = 28, TextColor3 = C.GOLD, TextXAlignment = L, Parent = content })
		txt({ Position = UDim2.fromOffset(80, 38), Size = UDim2.new(1, -86, 0, 22), Text = string.format("%d등급 · %s%s", e.grade, if e.guardian then "균열 수호자 · " else "", c.name), TextSize = 17, TextColor3 = C.DIM, TextXAlignment = L, Parent = content })
		Window.goldLine(content, UDim2.fromOffset(0, 76), UDim.new(1, 0))

		if lv >= EssenceEnh.MAX then
			txt({ Position = UDim2.fromOffset(0, 100), Size = UDim2.new(1, 0, 0, 30), Text = string.format("최대 강화(+%d)에 이르렀다 · 스탯 +%d%% · 정수 스킬 위력 +%d%%", EssenceEnh.MAX, EssenceEnh.MAX * 5, EssenceEnh.MAX * 2), TextSize = 20, TextColor3 = C.GOLD, TextXAlignment = L, Parent = content })
			return
		end
		local target = lv + 1
		txt({ Position = UDim2.fromOffset(0, 88), Size = UDim2.new(1, 0, 0, 32), Text = string.format('+%d → +%d  <font size="15" color="#%s">(최대 +%d)</font>', lv, target, DIM_HEX, EssenceEnh.MAX), TextSize = 26, TextColor3 = C.GOLD, TextXAlignment = L, Parent = content })

		-- 스탯(왼쪽 칸): 지금 → 강화 후
		local colW = 0.5
		local y = 130
		local n = 0
		for _, sid in Stats.order do
			local v = e.statIds[sid]
			if v then
				local a, b = EssenceEnh.scale(v, lv), EssenceEnh.scale(v, target)
				local row = new("Frame", { Position = UDim2.fromOffset(0, y + n * 30), Size = UDim2.new(colW, -20, 0, 28), BackgroundTransparency = 1, Parent = content })
				txt({ Size = UDim2.fromScale(1, 1), Text = Stats.list[sid].name, TextSize = 18, TextXAlignment = L, Parent = row })
				txt({ Size = UDim2.fromScale(1, 1), Text = if b ~= a then string.format('<font color="#%s">%+d</font> → <font color="#%s">%+d</font>', DIM_HEX, a, GOOD_HEX, b) else string.format("%+d", a), TextSize = 18, TextColor3 = if v < 0 then C.BAD else C.TEXT, TextXAlignment = R, Parent = row })
				n += 1
			end
		end

		-- 오른쪽 칸: 배수·확률·비용
		local x = UDim2.new(colW, 10, 0, 0)
		local function line(yy: number, text: string, size: number?, color: Color3?)
			local l = txt({ Position = x + UDim2.fromOffset(0, yy), Size = UDim2.new(colW, -10, 0, (size or 18) + 10), Text = text, TextSize = size or 18, TextScaled = true, TextColor3 = color or C.TEXT, TextXAlignment = L, Parent = content })
			new("UITextSizeConstraint", { MaxTextSize = size or 18, MinTextSize = 11, Parent = l }) -- 12-17 「글자가 빠져나감」: 값이 길면 칸 안에서 줄여 씀
		end
		local function pair(yy: number, label: string, a: number, b: number)
			local row = new("Frame", { Position = x + UDim2.fromOffset(0, yy), Size = UDim2.new(colW, -10, 0, 28), BackgroundTransparency = 1, Parent = content })
			txt({ Size = UDim2.fromScale(1, 1), Text = label, TextSize = 18, TextXAlignment = L, Parent = row })
			txt({ Size = UDim2.fromScale(1, 1), Text = string.format('<font color="#%s">+%d%%</font> → <font color="#%s">+%d%%</font>', DIM_HEX, a, GOOD_HEX, b), TextSize = 18, TextXAlignment = R, Parent = row })
		end
		pair(130, "정수 스탯", lv * 5, target * 5)
		pair(160, "정수 스킬 위력", lv * 2, target * 2)

		local upN, guardN = player:GetAttribute("EssEnhUpTickets") or 0, player:GetAttribute("EssEnhGuardTickets") or 0
		useUp = useUp and upN > 0
		useGuard = useGuard and guardN > 0
		local breaks = EssenceEnh.breaks(target)
		local guardOn = useGuard and breaks
		local rate = EssenceEnh.rate(target, useUp)
		local failText = if not breaks then "실패해도 그대로"
			elseif guardOn then string.format('실패해도 <font color="#%s">보호권이 지킨다</font>', GOOD_HEX)
			else string.format('실패하면 <font color="#%s">정수 파괴</font>', BAD_HEX)
		line(204, string.format('성공 <font color="#%s">%s</font>%s', GOOD_HEX, EssenceEnh.pct(rate), if useUp then string.format(' <font size="15" color="#%s">(×1.5)</font>', DIM_HEX) else ""), 24)
		line(238, failText, 17)
		if not breaks then
			line(262, string.format("+%d부터는 실패하면 정수가 부서진다", EssenceEnh.BREAK_FROM), 15, C.DIM)
		end

		local cost = EssenceEnh.cost(e.grade, target)
		local gold = player:GetAttribute("Gold") or 0
		local stones = player:GetAttribute(Manastones.attr(cost.stoneGrade)) or 0
		local dupes = invCount(ess.id)
		local okGold, okStone, okDupe = gold >= cost.gold, stones >= cost.stones, (not cost.dupe) or dupes > 0
		local function need(ok: boolean, text: string): string
			return string.format('<font color="#%s">%s</font>', if ok then "E8E2D4" else BAD_HEX, text)
		end
		line(300, string.format('골드 %s <font color="#%s">(가진 %s)</font>', need(okGold, comma(cost.gold) .. " G"), DIM_HEX, comma(gold)), 18)
		line(328, string.format('<font color="#%s">%s</font> %s <font color="#%s">(가진 %d)</font>', UIKit.gradeColor(cost.stoneGrade):ToHex(), Manastones.name(cost.stoneGrade), need(okStone, cost.stones .. "개"), DIM_HEX, stones), 18)
		if cost.dupe then
			line(356, string.format('%s <font color="#%s">(가방에 %d)</font>', need(okDupe, e.name .. "의 정수 1개"), DIM_HEX, dupes), 18)
		end

		-- 아래: 강화권 두 개 + 강화하기
		local by = 452
		local function ticket(px: number, label: string, cnt: number, on: boolean, usable: boolean, flip)
			if cnt <= 0 then
				button(content, UDim2.fromOffset(px, by + 6), UDim2.fromOffset(180, 44), string.format('◇ %s <font color="#%s">· 상점</font>', label, DIM_HEX), true, false, function()
					require(script.Parent.SoulShopClient).open("util")
				end)
			else
				button(content, UDim2.fromOffset(px, by + 6), UDim2.fromOffset(180, 44), string.format('%s %s <font color="#%s">%d장</font>', if on then "◆" else "◇", label, DIM_HEX, cnt), usable, on, function()
					flip()
					render()
				end)
			end
		end
		ticket(0, "확률 상승권", upN, useUp, true, function()
			useUp = not useUp
		end)
		ticket(190, "정수 보호권", guardN, guardOn, breaks, function()
			useGuard = not useGuard
		end)
		local can = okGold and okStone and okDupe and not busy
		button(content, UDim2.new(1, -220, 0, by), UDim2.fromOffset(220, 56), "강화하기", can, true, function()
			if busy then
				return
			end
			busy = true
			Remotes.EssenceAction:FireServer("enhance", ess.index, { up = useUp, guard = guardOn })
			task.delay(1.5, function()
				busy = false
			end)
		end)
	end

	-- 결과 띄우기: 성공(금) · 실패(회색) · 파괴(빨강)
	local function showResult(info)
		if not win then
			return
		end
		busy = false
		local color, head, sub
		if info.result == "success" then
			color, head, sub = C.GOLD, "강화 성공", string.format("%s의 정수 +%d", info.name, info.level)
		elseif info.result == "broken" then
			color, head, sub = C.BAD, "정수 파괴", string.format("%s의 정수가 부서졌다", info.name)
		else
			color, head, sub = C.TEXT, "강화 실패", if info.guarded then "보호권이 정수를 지켰다" else string.format("%s의 정수 +%d 그대로", info.name, info.level)
		end
		local layer = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.18, ZIndex = 40, Parent = right })
		local h = txt({ Position = UDim2.new(0, 0, 0.5, -46), Size = UDim2.new(1, 0, 0, 56), Text = head, TextSize = 48, TextColor3 = color, ZIndex = 41, Parent = layer })
		local s = txt({ Position = UDim2.new(0, 0, 0.5, 14), Size = UDim2.new(1, 0, 0, 30), Text = sub, TextSize = 22, TextColor3 = C.TEXT, ZIndex = 41, Parent = layer })
		local sc = new("UIScale", { Scale = 1.25, Parent = h })
		TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.delay(1.4, function()
			local ti = TweenInfo.new(0.4)
			TweenService:Create(layer, ti, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(h, ti, { TextTransparency = 1 }):Play()
			TweenService:Create(s, ti, { TextTransparency = 1 }):Play()
			for _, st in { h:FindFirstChildOfClass("UIStroke"), s:FindFirstChildOfClass("UIStroke") } do
				TweenService:Create(st, ti, { Transparency = 1 }):Play()
			end
			task.wait(0.45)
			layer:Destroy()
		end)
	end

	render()
	for _, attr in { "Essences", "EssenceEnh", "EssenceInvIds", "Gold", "Manastone", "EssEnhUpTickets", "EssEnhGuardTickets" } do
		table.insert(win.conns, player:GetAttributeChangedSignal(attr):Connect(render))
	end
	table.insert(win.conns, Remotes.EssEnhResult.OnClientEvent:Connect(showResult))
	win.show()
	return win
end

return EssenceEnhWindow
