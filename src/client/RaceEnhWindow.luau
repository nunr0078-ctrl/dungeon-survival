-- 종족 고유 강화 창(12-10): 종족 NPC에게 말을 걸어 연다. 스킬 창(시안 B)처럼 왼쪽 단계 목록 + 오른쪽 자세히.
--   · 다음 단계만 새길 수 있다(1~5단계 골드, 6단계 균열석·희귀 보물·황금 모래).
--   · 요정 1단계는 속성, 수인 3단계는 영혼수를 고르고 새긴다. 종족을 바꿔 비어 있으면 다시 고를 수 있다(무료).
--   · 드워프 3단계부터 아래에 「장비 룬」: 착용한 장비를 고르고 룬 종류를 누르면 새김(다시 새기기·지우기 무료).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local RaceEnh = require(ReplicatedStorage.Shared.Config.RaceEnh)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Items = require(ReplicatedStorage.Shared.Config.Items)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Window = require(script.Parent.Window)
local SmithClient = require(script.Parent.SmithClient)
local GearUI = require(script.Parent.GearUI)

local new = UIKit.new
local C = UIKit.C
local L = Enum.TextXAlignment.Left

local RaceEnhWindow = {}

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

local function hex(c: Color3): string
	return string.format("#%02X%02X%02X", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255))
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
	txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = textSize or 18, TextColor3 = if not enabled then C.DIM elseif primary then C.GOLD else C.TEXT, Parent = f })
	if enabled then
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
		UIKit.hover(f, hit)
		hit.Activated:Connect(onClick)
	end
	return f
end

local function parseRunes(s: string): { [string]: string }
	local t = {}
	for part in string.gmatch(s or "", "[^,]+") do
		local uid, kind = part:match("^(.-):(%w+)$")
		if uid then
			t[uid] = kind
		end
	end
	return t
end

function RaceEnhWindow.open(camera, onClose)
	local player = Players.LocalPlayer
	local race = player:GetAttribute("Race") or ""
	local def = RaceEnh.of(race)
	if not def then
		return nil
	end
	local raceInfo = Races.list[race]
	local win = Window.open({ name = "RaceEnhWindow", title = "종족 강화 · " .. def.name, W = 980, H = 640, camera = camera, onClose = onClose })
	local body = win.body
	local left = new("Frame", { Size = UDim2.new(0, 300, 1, 0), BackgroundTransparency = 1, Parent = body })
	local right = new("Frame", { Position = UDim2.fromOffset(322, 0), Size = UDim2.new(1, -322, 1, 0), BackgroundTransparency = 1, Parent = body })

	local selected = nil :: number?
	local pickEl, pickBeast = nil :: string?, nil :: string?
	local runeItem = nil :: string?
	local render

	local function stage(): number
		return player:GetAttribute("RaceEnhStage") or 0
	end

	local function items()
		return SmithClient.data.items or {}
	end

	local function renderList()
		left:ClearAllChildren()
		local cur = stage()
		if not selected then
			selected = math.min(cur + 1, RaceEnh.MAX)
		end
		txt({ Size = UDim2.new(1, 0, 0, 26), Text = string.format('<font color="%s">%s</font> · %d / %d단계', hex(raceInfo and raceInfo.color or C.GOLD), raceInfo and raceInfo.name or race, cur, RaceEnh.MAX), TextSize = 19, TextXAlignment = L, Parent = left })
		for i, s in def.stages do
			local done = i <= cur
			local nextOne = i == cur + 1
			local cell = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, 36 + (i - 1) * 74), Size = UDim2.new(1, 0, 0, 66), Parent = left })
			if not done and not nextOne then
				cell.BackgroundTransparency = 0.35
			end
			Window.select(cell, i == selected)
			-- 단계 숫자 칸
			local badge = new("Frame", { Position = UDim2.fromOffset(10, 13), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = if done then C.GOLD else C.WELL, BackgroundTransparency = if done then 0.15 else 0, BorderSizePixel = 0, Parent = cell })
			new("UIStroke", { Color = C.GOLD, Thickness = 1, Transparency = if done or nextOne then 0.1 else 0.6, Parent = badge })
			txt({ Size = UDim2.fromScale(1, 1), Text = tostring(i), TextSize = 22, TextColor3 = if done then C.PANEL else (if nextOne then C.GOLD else C.DIM), Parent = badge })
			txt({ Position = UDim2.fromOffset(62, 8), Size = UDim2.new(1, -70, 0, 26), Text = s.name .. (if s.core then '  <font size="13" color="#D6B46C">핵심</font>' else ""), TextSize = 19, TextColor3 = if done then C.TEXT elseif nextOne then C.GOLD else C.DIM, TextXAlignment = L, Parent = cell })
			local state = if done then '<font color="#96C878">새김</font>' elseif nextOne then (if i <= 5 then comma(RaceEnh.COST[i]) .. " G" else "균열석 · 보물") else "잠김"
			txt({ Position = UDim2.fromOffset(62, 34), Size = UDim2.new(1, -70, 0, 22), Text = state, TextSize = 15, TextColor3 = C.DIM, TextXAlignment = L, Parent = cell })
			local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
			UIKit.hover(cell, hit)
			hit.Activated:Connect(function()
				selected = i
				render()
			end)
		end
	end

	-- 고르기 칸(속성 6 · 영혼수 3): 지금 고른 것 금빛
	local function choiceRow(parent, y: number, kind: string, current: string?, onPick)
		local list = if kind == "el" then RaceEnh.ELEMENTS else RaceEnh.BEAST_ORDER
		local w = if kind == "el" then 96 else 196
		for i, id in list do
			local name = if kind == "el" then RaceEnh.ELEMENT_NAMES[id] else RaceEnh.BEASTS[id].name
			local on = current == id
			local f = button(parent, UDim2.fromOffset((i - 1) * (w + 8), y), UDim2.fromOffset(w, 40), name, on, true, function()
				onPick(id)
			end, 17)
			if on then
				Window.select(f, true)
			end
		end
		if kind == "beast" and current then
			local b = RaceEnh.BEASTS[current]
			txt({ Position = UDim2.fromOffset(0, y + 46), Size = UDim2.new(1, 0, 0, 22), Text = b.name .. " — " .. b.desc, TextSize = 16, TextColor3 = C.DIM, TextXAlignment = L, Parent = parent })
		end
	end

	local function renderDetail()
		right:ClearAllChildren()
		local cur = stage()
		local i = selected or 1
		local s = def.stages[i]
		txt({ Size = UDim2.new(1, 0, 0, 36), Text = string.format('<font color="#A09A8E" size="20">%d단계</font>  %s', i, s.name), TextSize = 30, TextColor3 = C.GOLD, TextXAlignment = L, Parent = right })
		Window.goldLine(right, UDim2.fromOffset(0, 44), UDim.new(1, 0))
		txt({ Position = UDim2.fromOffset(2, 56), Size = UDim2.new(1, -4, 0, 56), Text = s.desc, TextSize = 21, TextXAlignment = L, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Parent = right })
		local y = 122
		local active = s.active and RaceEnh.actives[s.active]
		if active then
			local box = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 70), Parent = right })
			txt({ Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 22), Text = string.format('<font color="#D6B46C">%s</font>  <font color="#A09A8E" size="14">종족 액티브 · 쿨 %d초 · 영혼력 %d</font>', active.name, active.cd, active.cost), TextSize = 18, TextXAlignment = L, Parent = box })
			txt({ Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -28, 0, 36), Text = active.desc, TextSize = 15, TextColor3 = C.DIM, TextXAlignment = L, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = box })
			y += 80
		end

		local done = i <= cur
		local nextOne = i == cur + 1
		-- 고르는 단계
		if s.choose then
			local have = if s.choose == "el" then (player:GetAttribute("RaceEnhEl") or "") else (player:GetAttribute("RaceEnhBeast") or "")
			have = if have ~= "" then have else nil
			txt({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 24), Text = if s.choose == "el" then "속성 고르기" else "영혼수 고르기", TextSize = 17, TextColor3 = C.DIM, TextXAlignment = L, Parent = right })
			y += 28
			if done and have then
				choiceRow(right, y, s.choose, have, function() end)
			elseif done then -- 종족을 바꿔 비어 있음 → 바로 고르기
				choiceRow(right, y, s.choose, nil, function(id)
					Remotes.RaceEnhAction:FireServer("choose", s.choose, id)
				end)
			else
				local current = if s.choose == "el" then pickEl else pickBeast
				choiceRow(right, y, s.choose, current, function(id)
					if s.choose == "el" then
						pickEl = id
					else
						pickBeast = id
					end
					render()
				end)
			end
			y += if s.choose == "beast" then 76 else 52
		end

		-- 비용 + 버튼
		local by = math.max(y + 8, if race == "Dwarf" and cur >= 3 then 200 else 300) -- 드워프 3단계부터는 아래 190칸이 장비 룬 자리 → 단추가 그 밑에 깔렸다(12-25)
		if done then
			txt({ Position = UDim2.fromOffset(0, by), Size = UDim2.new(1, 0, 0, 30), Text = '<font color="#96C878">새김</font> · 영구', TextSize = 19, TextXAlignment = L, Parent = right })
		elseif not nextOne then
			txt({ Position = UDim2.fromOffset(0, by), Size = UDim2.new(1, 0, 0, 30), Text = string.format("%d단계를 먼저 새겨야 한다", cur + 1), TextSize = 19, TextColor3 = C.DIM, TextXAlignment = L, Parent = right })
		else
			local cost = RaceEnh.costOf(race, i)
			local ok = true
			local lines = {}
			if cost.gold then
				local gold = player:GetAttribute("Gold") or 0
				ok = gold >= cost.gold
				table.insert(lines, string.format('<font color="%s">%s G</font>  <font color="#A09A8E" size="15">(보유 %s G)</font>', if ok then "#E8E2D4" else "#E2685C", comma(cost.gold), comma(gold)))
			else
				local it = items()
				local function req(name, have, need)
					ok = ok and have >= need
					table.insert(lines, string.format('<font color="%s">%s %d / %d</font>', if have >= need then "#E8E2D4" else "#E2685C", name, have, need))
				end
				req("균열석", player:GetAttribute("RiftStone") or it.RiftStone or 0, cost.riftStone)
				req(Items.name(cost.treasure), it[cost.treasure] or 0, cost.treasureN)
				req(Items.name(RaceEnh.SAND), it[RaceEnh.SAND] or 0, cost.sand)
			end
			txt({ Position = UDim2.fromOffset(0, by), Size = UDim2.new(1, 0, 0, 22), Text = "필요한 것", TextSize = 16, TextColor3 = C.DIM, TextXAlignment = L, Parent = right })
			txt({ Position = UDim2.fromOffset(0, by + 24), Size = UDim2.new(1, 0, 0, 24 * #lines), Text = table.concat(lines, "\n"), TextSize = 19, TextXAlignment = L, TextYAlignment = Enum.TextYAlignment.Top, Parent = right })
			local needPick = (s.choose == "el" and not pickEl) or (s.choose == "beast" and not pickBeast)
			local label = if needPick then (if s.choose == "el" then "속성을 고르세요" else "영혼수를 고르세요") elseif ok then string.format("%s — %d단계", def.act, i) else "모자라다"
			button(right, UDim2.fromOffset(0, by + 30 + 24 * #lines), UDim2.fromOffset(280, 48), label, true, ok and not needPick, function()
				Remotes.RaceEnhAction:FireServer("engrave", { el = pickEl, beast = pickBeast })
			end, 19)
		end
	end

	-- 드워프 장비 룬(3단계부터)
	local function renderRunes()
		local fxRunes = 0
		local cur = stage()
		for k = 1, math.min(cur, RaceEnh.MAX) do
			local f = def.stages[k].fx
			if f and f.runes then
				fxRunes = f.runes
			end
		end
		if race ~= "Dwarf" or fxRunes <= 0 then
			return
		end
		local box = UIKit.panel({ small = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 190), Parent = right })
		local runes = parseRunes(player:GetAttribute("RaceEnhRunes") or "")
		local nUsed = 0
		for _ in runes do
			nUsed += 1
		end
		txt({ Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 24), Text = string.format('<font color="#D6B46C">장비 룬</font>  <font color="#A09A8E" size="15">%d / %d개 · 장비를 고르고 룬을 누르면 새긴다(다시 새기기 무료)</font>', nUsed, fxRunes), TextSize = 18, TextXAlignment = L, Parent = box })
		-- 착용한 장비 칸
		local byUid = {}
		for _, it in SmithClient.data.equipment or {} do
			byUid[it.uid] = it
		end
		local x = 14
		for _, slot in Equipment.SLOTS do
			local uid = (SmithClient.data.equipped or {})[slot]
			local it = uid and byUid[uid]
			if it then
				local on = runeItem == uid
				local cell = UIKit.panel({ small = true, Position = UDim2.fromOffset(x, 36), Size = UDim2.fromOffset(70, 70), Parent = box })
				Window.select(cell, on)
				GearUI.itemArt(cell, it, slot, GearUI.color(it), 40, if GearUI.hasArt(it) then UDim2.new(0.5, 0, 0.5, -9) else UDim2.fromOffset(15, 6), nil, UDim2.fromOffset(46, 46)) -- 12-18 밤: 무기·방패는 그림
				local r = runes[uid]
				txt({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, -2), Size = UDim2.new(1, -4, 0, 18), Text = if r then RaceEnh.RUNES[r].name else Equipment.SLOT_NAMES[slot], TextSize = 12, TextColor3 = if r then C.GOLD else C.DIM, Parent = cell })
				local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
				UIKit.hover(cell, hit)
				hit.Activated:Connect(function()
					runeItem = uid
					render()
				end)
				x += 76
			end
		end
		if x == 14 then
			txt({ Position = UDim2.fromOffset(14, 40), Size = UDim2.new(1, -28, 0, 60), Text = "착용한 장비가 없다", TextSize = 16, TextColor3 = C.DIM, TextXAlignment = L, Parent = box })
			return
		end
		local it = runeItem and byUid[runeItem]
		if it then
			local current = runes[runeItem]
			local full = not current and nUsed >= fxRunes
			txt({ Position = UDim2.fromOffset(14, 112), Size = UDim2.new(1, -28, 0, 22), Text = GearUI.name(it) .. (if full then '  <font color="#E2685C" size="14">룬 자리가 없다 — 다른 장비의 룬을 먼저 지운다</font>' else ""), TextSize = 16, TextColor3 = GearUI.color(it), TextXAlignment = L, Parent = box })
			for k, kind in RaceEnh.RUNE_ORDER do
				local r = RaceEnh.RUNES[kind]
				local f = button(box, UDim2.fromOffset(14 + (k - 1) * 150, 138), UDim2.fromOffset(142, 40), r.name, current == kind, not full, function()
					Remotes.RaceEnhAction:FireServer("rune", runeItem, kind)
				end, 15)
				if current == kind then
					Window.select(f, true)
				end
			end
			if current then
				button(box, UDim2.fromOffset(14 + 3 * 150, 138), UDim2.fromOffset(110, 40), "지우기", false, true, function()
					Remotes.RaceEnhAction:FireServer("rune", runeItem, "")
				end, 15)
			end
		else
			txt({ Position = UDim2.fromOffset(14, 116), Size = UDim2.new(1, -28, 0, 22), Text = "수호의 룬: 방어력 +10% · 힘의 룬: 공격력 +8% · 생명의 룬: 최대 체력 +8%", TextSize = 15, TextColor3 = C.DIM, TextXAlignment = L, Parent = box })
		end
	end

	render = function()
		local gold = player:GetAttribute("Gold") or 0
		win.setSub(string.format('<font color="#C4A466">%s G</font>   균열석 %d', comma(gold), player:GetAttribute("RiftStone") or 0))
		renderList()
		renderDetail()
		renderRunes()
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
	for _, attr in { "Gold", "RaceEnhStage", "RaceEnhEl", "RaceEnhBeast", "RaceEnhRunes", "RiftStone", "Race" } do
		table.insert(win.conns, player:GetAttributeChangedSignal(attr):Connect(schedule))
	end
	table.insert(win.conns, SmithClient.changed:Connect(schedule))
	table.insert(win.conns, Remotes.RaceEnhAction.OnClientEvent:Connect(function(kind, st)
		if kind == "done" then
			selected = math.min((st or stage()) + 1, RaceEnh.MAX)
			if (st or 0) >= RaceEnh.MAX then
				selected = RaceEnh.MAX
			end
			pickEl, pickBeast = nil, nil
			schedule()
		end
	end))
	win.show()
	return win
end

return RaceEnhWindow
