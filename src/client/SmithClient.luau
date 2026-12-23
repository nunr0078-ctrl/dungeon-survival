-- 대장간 (5단계, 12-04): 기능만 있는 껍데기 창. 꾸밈·건물은 6.5단계 그래픽 개편 때
--   탭: 제작(소재 → 부위) · 강화 · 승계 · 내 장비(착용·해제·버리기 — 가방·장비창 시안이 확정되면 그쪽으로 옮긴다)
--       · 진열대(12-10 사용자: 같은 서버 사람들이 차고 있는 장비 구경)
--   서버가 보낸 장비·소재(EquipSync)를 들고 있다가 그린다
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local TutorTag = require(script.Parent.TutorTag)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local GearUI = require(script.Parent.GearUI)
local SmithShopTab = require(script.Parent.SmithShopTab)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Stats = require(ReplicatedStorage.Shared.Config.Stats)
local Treasures = require(ReplicatedStorage.Shared.Config.Treasures)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Window = require(script.Parent.Window)
local ShoulderCamera = require(script.Parent.ShoulderCamera)

local new = UIKit.new
local C = UIKit.C
local L, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local player = Players.LocalPlayer

-- 마석 등급제(12-05): 그 등급 가진 수
local function held(g: number): number
	return player:GetAttribute(Manastones.attr(g)) or 0
end
local function stoneLine(cost: number, g: number): string
	local c = UIKit.gradeColor(g)
	return string.format('<font color="#%s">%s</font> %d개 (보유 %d)', c:ToHex(), Manastones.name(g), cost, held(g))
end

local SmithClient = {}
SmithClient.data = { equipment = {}, equipped = {}, mats = {}, items = {} }
local changed = Instance.new("BindableEvent")
SmithClient.changed = changed.Event

local function txt(props)
	return UIKit.outline(UIKit.text(props))
end

local function itemName(it): string
	return Equipment.displayName(it) .. (if (it.level or 0) > 0 then " +" .. it.level else "")
end

local function tierColor(it): Color3
	if it.numbers then
		return Equipment.NUMBERS_COLOR
	end
	local t = Equipment.TIERS[it.tier or 1]
	return t and t.color or C.TEXT
end

local function optText(opts): string
	local parts = {}
	for id, v in opts or {} do
		local s = Stats.list[id]
		table.insert(parts, (s and s.name or id) .. " +" .. v)
	end
	table.sort(parts)
	return if #parts > 0 then table.concat(parts, " · ") else "옵션 없음"
end

local function baseText(it): string
	local s = Equipment.statsOf(it)
	local parts = {}
	if s.atk > 0 then
		table.insert(parts, string.format("공격력 %d", math.floor(s.atk + 0.5)))
	end
	if s.def > 0 then
		table.insert(parts, string.format("방어력 %d", math.floor(s.def + 0.5)))
	end
	if s.hp > 0 then
		table.insert(parts, string.format("체력 %d", math.floor(s.hp + 0.5)))
	end
	if it.slot ~= "weapon" and it.slot ~= "shield" and it.slot ~= "ring" then
		table.insert(parts, if it.heavy then "중갑" else "경갑")
	end
	return table.concat(parts, " · ")
end

local function isEquipped(uid: string): boolean
	for _, u in SmithClient.data.equipped do
		if u == uid then
			return true
		end
	end
	return false
end

---------------------------------------------------------------- 창
local win
local tab = "craft"
local onlyTab: string? = nil -- 12-16 밤 사용자 「NPC 선택지(강화하겠다/승계하겠다)로 그 창만」: 볼그림 대화로 열면 그 칸 하나만
local selMat, selItem, selFrom, selTo = nil, nil, nil, nil
local useUp, useGuard = false, false -- 강화 확률 상승권 · 강화 보호권 쓰기(8단계 과금, 12-11)
local rateT, guardT = nil :: string?, nil :: string? -- 12-19 강화에 넣는 보물(칸 두 개: 성공률 · 보호) — 누를 때마다 가진 보물을 차례로 바꿔 넣음

local function button(parent, pos: UDim2, size: UDim2, text: string, enabled: boolean, primary: boolean?, onClick)
	local f = UIKit.panel({ small = true, Position = pos, Size = size, Parent = parent })
	if primary and enabled then
		UIKit.wash(f, C.GOLD, 0.55, 1, 90).ZIndex = 0
	end
	if not enabled then
		f.BackgroundTransparency = 0.4
	end
	local t = txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = 16, TextColor3 = if not enabled then C.DIM elseif primary then C.GOLD else C.TEXT, Parent = f })
	t.RichText = true
	if enabled then
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
		UIKit.hover(f, hit)
		hit.Activated:Connect(onClick)
	end
	return f
end

local function list(parent, rows, selected, onPick)
	local scroll = new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = parent,
	})
	new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
	new("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), Parent = scroll })
	if #rows == 0 then
		txt({ Size = UDim2.new(1, 0, 0, 60), Text = "없음", TextSize = 16, TextColor3 = C.DIM, Parent = scroll })
	end
	for i, r in rows do
		local cell = UIKit.panel({ small = true, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = i, Parent = scroll })
		Window.select(cell, r.key == selected)
		txt({ Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0.72, -10, 1, 0), Text = r.name, TextSize = 16, TextColor3 = r.color or C.TEXT, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = cell })
		txt({ Position = UDim2.fromScale(0.72, 0), Size = UDim2.new(0.28, -10, 1, 0), Text = r.right or "", TextSize = 13, TextColor3 = C.DIM, TextXAlignment = R, Parent = cell })
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
		UIKit.hover(cell, hit)
		hit.Activated:Connect(function()
			onPick(r.key)
		end)
		if r.key ~= selected and type(r.key) == "string" then
			TutorTag.set(cell, "smith_row_" .. r.key) -- 튜토리얼 안내: 강화할 장비 줄
		end
	end
	return scroll
end

local render

local function itemRows(filter)
	local rows = {}
	for _, it in SmithClient.data.equipment do
		if not filter or filter(it) then
			table.insert(rows, { key = it.uid, it = it, name = itemName(it), color = tierColor(it), right = (if isEquipped(it.uid) then "착용 중 · " else "") .. (Equipment.SLOT_NAMES[it.slot] or "") })
		end
	end
	table.sort(rows, function(a, b)
		local ta = if a.it.numbers then 7 else a.it.tier or 1
		local tb = if b.it.numbers then 7 else b.it.tier or 1
		if ta ~= tb then
			return ta > tb
		end
		return (a.it.level or 0) > (b.it.level or 0)
	end)
	return rows
end

local function findItem(uid)
	for _, it in SmithClient.data.equipment do
		if it.uid == uid then
			return it
		end
	end
	return nil
end

local function detailLines(parent, lines)
	local y = 0
	for _, l in lines do
		local h = l.h or 26
		local t = txt({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, h), Text = l.text, TextSize = l.size or 16, TextColor3 = l.color or C.TEXT, TextXAlignment = L, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = parent })
		t.RichText = true
		y += h + 4
	end
	return y
end

local function craftTab(left, right)
	local rows = {}
	for id, c in SmithClient.data.mats do
		local m = Materials.list[id]
		if m then
			table.insert(rows, { key = id, name = m.name, right = string.format("%d단계 · %d개", m.tier, c), tier = m.tier })
		end
	end
	table.sort(rows, function(a, b)
		return a.tier > b.tier
	end)
	list(left, rows, selMat, function(k)
		selMat = k
		render()
	end)
	local m = selMat and Materials.list[selMat]
	if not m then
		txt({ Size = UDim2.new(1, 0, 0, 80), Text = "소재를 고르세요.\n소재는 던전 몬스터가 떨어뜨린다.", TextSize = 16, TextColor3 = C.DIM, TextWrapped = true, Parent = right })
		return
	end
	local have = SmithClient.data.mats[selMat] or 0
	local stone = Equipment.baseStones(m.tier) * Materials.CRAFT_STONE_MULT
	local y = detailLines(right, {
		{ text = string.format('<font color="#D6B46C">%s</font>  %d단계 · 보유 %d개', m.name, m.tier, have), size = 20, h = 30 },
		{ text = "만들 때 " .. stoneLine(stone, Manastones.forTier(m.tier)) .. " · 옵션은 무작위", color = C.DIM },
	})
	local job = player:GetAttribute("Job") or ""
	local opts = {}
	if m.kind == "wood" then
		for _, k in { "bow", "staff" } do
			table.insert(opts, { slot = "weapon", kind = k, label = Equipment.WEAPONS[k].name, note = if (Equipment.JOB_WEAPONS[job] or {})[k] then nil else "직업 불가" })
		end
	else
		if m.kind == "metal" then
			for _, k in { "sword", "mace", "spear", "dagger" } do
				table.insert(opts, { slot = "weapon", kind = k, label = Equipment.WEAPONS[k].name, note = if (Equipment.JOB_WEAPONS[job] or {})[k] then nil else "직업 불가" })
			end
			table.insert(opts, { slot = "shield", label = "방패", note = if Equipment.JOB_SHIELD[job] then nil else "직업 불가" })
			table.insert(opts, { slot = "ring", label = "반지" })
		end
		local names = if m.kind == "metal" then Equipment.ARMOR_NAMES.heavy else Equipment.ARMOR_NAMES.light
		for _, s in { "helm", "armor", "gloves", "legs", "boots" } do
			table.insert(opts, { slot = s, label = names[s] })
		end
	end
	local col, bw, bh = 0, 170, 52
	y += 6
	for i, o in opts do
		local need = Materials.CRAFT_COUNT[o.slot]
		local ok = have >= need
		local label = string.format("%s\n<font size=\"13\" color=\"#A09A8E\">%s %d개%s</font>", o.label, m.name, need, if o.note then " · " .. o.note else "")
		local col0 = (i - 1) % 3
		local row0 = (i - 1) // 3
		button(right, UDim2.fromOffset(col0 * (bw + 8), y + row0 * (bh + 8)), UDim2.fromOffset(bw, bh), label, ok, false, function()
			Remotes.EquipAction:FireServer("craft", { mat = selMat, slot = o.slot, kind = o.kind })
		end)
		col = row0
	end
end

local function enhanceTab(left, right)
	local rows = itemRows()
	table.sort(rows, function(a, b) -- 12-16: 끼고 있는 장비가 맨 위(튜토리얼에서 무기를 바로 찾게)
		local ea, eb = isEquipped(a.key), isEquipped(b.key)
		if ea ~= eb then
			return ea
		end
		return false
	end)
	list(left, rows, selItem, function(k)
		selItem = k
		render()
	end)
	local it = selItem and findItem(selItem)
	if not it then
		txt({ Size = UDim2.new(1, 0, 0, 60), Text = "왼쪽에서 강화할 장비를 고르세요.", TextSize = 16, TextColor3 = C.DIM, Parent = right })
		return
	end
	local level, max = it.level or 0, Equipment.maxLevel(it)
	local lines = {
		{ text = string.format('<font color="#%s">%s</font>', tierColor(it):ToHex(), itemName(it)), size = 20, h = 30 },
		{ text = baseText(it) },
		{ text = optText(it.opts), color = C.DIM, h = 44 },
	}
	if level >= max then
		table.insert(lines, { text = string.format("최대 강화(+%d)입니다", max), color = C.GOLD })
		detailLines(right, lines)
		return
	end
	local row = (if it.numbers then Equipment.ENHANCE_NUMBERS else Equipment.ENHANCE)[level + 1]
	local cost = Equipment.enhanceCost(it.tier or 1, level, it.numbers ~= nil)
	local nextIt = table.clone(it)
	nextIt.level = level + 1
	local fail = if row[2] > 0 then string.format("실패하면 −%d", row[2]) else "실패해도 그대로"
	table.insert(lines, { text = string.format("+%d → +%d   (최대 +%d)", level, level + 1, max), size = 18, color = C.GOLD })
	table.insert(lines, { text = "강화 후: " .. baseText(nextIt) })
	-- 강화권(8단계 과금, 12-11): 상승권 +10% · 보호권은 파괴가 있는 단계에서만
	local upN, guardN = player:GetAttribute("EnhanceUpTickets") or 0, player:GetAttribute("EnhanceGuardTickets") or 0
	useUp = useUp and upN > 0 -- 다 쓰면 꺼 둠(다음에 사도 저절로 켜지지 않게)
	useGuard = useGuard and guardN > 0
	local upOn = useUp and upN > 0 and row[1] < 100
	local guardOn = useGuard and guardN > 0 and row[3] > 0
	-- 12-19 보물 칸: 가진 것만 · 다 쓰면 비움 · 그 단계에 소용없는 보호 보물은 효과 없음 표시
	local items = (SmithClient.data and SmithClient.data.items) or {}
	if rateT and (items[rateT] or 0) < 1 then
		rateT = nil
	end
	if guardT and (items[guardT] or 0) < 1 then
		guardT = nil
	end
	local rt = rateT and Treasures.list[rateT]
	local gt = guardT and Treasures.list[guardT]
	local gtUse = gt and ((gt.enh.guard == "destroy" and row[3] > 0) or (gt.enh.guard == "down" and (row[2] > 0 or row[3] > 0)))
	local bonus = (if rt then rt.enh.rate else 0) + (if gtUse and gt.enh.rate then gt.enh.rate else 0)
	local chance = math.min(100, row[1] + (if upOn then 10 else 0) + bonus)
	local destroySafe = guardOn or (gtUse and gt.enh.guard == "destroy")
	local destroyText = if row[3] > 0 then (if destroySafe then ' · <font color="#96C878">파괴 막음</font>' else string.format(' · <font color="#E2685C">파괴 %d%%</font>', row[3])) else ""
	if gtUse and gt.enh.guard == "down" and row[2] > 0 then
		fail = '<font color="#96C878">실패해도 그대로</font>'
	end
	local plus = (if upOn then 10 else 0) + bonus
	table.insert(lines, { text = string.format('성공 <font color="#96C878">%d%%</font>%s · %s%s', chance, if plus > 0 then string.format(" (+%d)", plus) else "", fail, destroyText) })
	local sg = Manastones.forEnhance(it.tier, level, it.numbers ~= nil)
	table.insert(lines, { text = stoneLine(cost, sg), color = C.DIM })
	local y = detailLines(right, lines)
	-- 강화권 켜기/끄기(가진 개수 표시, 없으면 영혼석 상점으로)
	local function ticketToggle(x: number, label: string, n: number, on: boolean, usable: boolean, flip)
		local text = string.format("%s %s  <font color=\"#A09A8E\">%d장</font>", if on then "◆" else "◇", label, n)
		if n <= 0 then
			button(right, UDim2.fromOffset(x, y + 8), UDim2.fromOffset(196, 40), label .. ' <font color="#A09A8E">· 상점</font>', true, false, function()
				require(script.Parent.SoulShopClient).open("util")
			end)
		else
			button(right, UDim2.fromOffset(x, y + 8), UDim2.fromOffset(196, 40), text, usable, on, function()
				flip()
				render()
			end)
		end
	end
	ticketToggle(0, "확률 상승권", upN, upOn, row[1] < 100, function()
		useUp = not useUp
	end)
	ticketToggle(206, "보호권", guardN, guardOn, row[3] > 0, function()
		useGuard = not useGuard
	end)
	y += 50
	-- 12-19 보물 넣기(시안 A: 칸 두 개) — 강화 연출 만들 때 이 자리를 다시 꾸밈(강화권도 같이)
	local function cycle(cur: string?, want: string): string?
		local ids = {}
		for id, t in Treasures.list do
			if t.enh and (items[id] or 0) > 0 and ((want == "rate" and t.enh.rate and not t.enh.guard) or (want == "guard" and t.enh.guard)) then
				table.insert(ids, id)
			end
		end
		table.sort(ids, function(a, b)
			return (Treasures.list[a].price or 0) < (Treasures.list[b].price or 0)
		end)
		if #ids == 0 then
			return nil
		end
		local i = table.find(ids, cur or "")
		if i == nil then
			return ids[1]
		elseif i < #ids then
			return ids[i + 1]
		end
		return nil
	end
	local function slotText(id: string?, label: string, eff: string): string
		if not id then
			return string.format('◇ %s <font color="#A09A8E">· 비어 있음</font>', label)
		end
		return string.format('◆ %s <font color="#96C878">%s</font> <font color="#A09A8E">%d개</font>', Treasures.list[id].name, eff, items[id] or 0)
	end
	local rEff = rt and string.format("+%d%%p", rt.enh.rate) or ""
	local gEff = gt and (if not gtUse then "이 단계엔 효과 없음" elseif gt.enh.guard == "destroy" then "파괴 막음" else "하락 막음") or ""
	-- 칸 하나에 한 줄씩(이름·효과·개수가 길어서 두 칸 나란히는 넘침)
	button(right, UDim2.fromOffset(0, y + 8), UDim2.fromOffset(402, 40), slotText(rateT, "성공률 보물", rEff), true, rateT ~= nil, function()
		rateT = cycle(rateT, "rate")
		render()
	end)
	y += 48
	button(right, UDim2.fromOffset(0, y + 8), UDim2.fromOffset(402, 40), slotText(guardT, "보호 보물", gEff), true, guardT ~= nil, function()
		guardT = cycle(guardT, "guard")
		render()
	end)
	y += 50
	local eb = button(right, UDim2.fromOffset(0, y + 8), UDim2.fromOffset(200, 50), "강화하기", held(sg) >= cost, true, function()
		Remotes.EquipAction:FireServer("enhance", selItem, { up = upOn, guard = guardOn, rateT = rateT, guardT = if gtUse then guardT else nil })
	end)
	TutorTag.set(eb, "smith_enhance")
end

local function inheritTab(left, right)
	local fromIt = selFrom and findItem(selFrom)
	if not fromIt then
		txt({ Size = UDim2.new(1, 0, 0, 24), Text = "① 강화를 넘겨줄 장비 (+3 이상, 넘버스 제외)", TextSize = 15, TextColor3 = C.GOLD, TextXAlignment = L, Parent = right })
		list(left, itemRows(function(it)
			return not it.numbers and (it.level or 0) > Equipment.INHERIT_LOSS
		end), selFrom, function(k)
			selFrom, selTo = k, nil
			render()
		end)
		txt({ Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 120), Text = "강화 −2로 넘어가고, 넘겨준 장비는 사라진다.\n받는 장비: +0 · 같은 단계 이상 · 부위 상관없음", TextSize = 15, TextColor3 = C.DIM, TextWrapped = true, TextXAlignment = L, TextYAlignment = Enum.TextYAlignment.Top, Parent = right })
		return
	end
	list(left, itemRows(function(it)
		return it.uid ~= fromIt.uid and not it.numbers and (it.level or 0) == 0 and (it.tier or 1) >= (fromIt.tier or 1)
	end), selTo, function(k)
		selTo = k
		render()
	end)
	local toIt = selTo and findItem(selTo)
	local moved = (fromIt.level or 0) - Equipment.INHERIT_LOSS
	local lines = {
		{ text = string.format('넘겨줄 장비: <font color="#%s">%s</font>', tierColor(fromIt):ToHex(), itemName(fromIt)), size = 17 },
		{ text = "② 왼쪽에서 받을 장비를 고르세요 (+0, 같은 단계 이상)", color = C.GOLD },
	}
	local cost = 0
	if toIt then
		cost = Equipment.ENHANCE_COST[toIt.tier or 1] * moved * Equipment.INHERIT_COST
		lines[2] = { text = string.format('받을 장비: <font color="#%s">%s</font> → <font color="#D6B46C">+%d</font>', tierColor(toIt):ToHex(), itemName(toIt), moved), size = 17 }
		table.insert(lines, { text = string.format("%s · %s은(는) 사라집니다", stoneLine(cost, Manastones.forTier(toIt.tier)), Equipment.displayName(fromIt)), color = C.DIM, h = 44 })
	end
	local y = detailLines(right, lines)
	button(right, UDim2.fromOffset(0, y + 8), UDim2.fromOffset(160, 46), "다시 고르기", true, false, function()
		selFrom, selTo = nil, nil
		render()
	end)
	if toIt then
		button(right, UDim2.fromOffset(170, y + 8), UDim2.fromOffset(200, 46), "승계하기", toIt ~= nil and held(Manastones.forTier(toIt.tier)) >= cost, true, function()
			Remotes.EquipAction:FireServer("inherit", { from = selFrom, to = selTo })
			selFrom, selTo = nil, nil
		end)
	end
end

local function gearTab(left, right)
	list(left, itemRows(), selItem, function(k)
		selItem = k
		render()
	end)
	-- 오른쪽 위: 착용 중인 부위
	local eq = {}
	for _, slot in Equipment.SLOTS do
		local it = SmithClient.data.equipped[slot] and findItem(SmithClient.data.equipped[slot])
		table.insert(eq, string.format("%s: %s", Equipment.HAND_NAMES[slot] or Equipment.SLOT_NAMES[slot], if it then string.format('<font color="#%s">%s</font>', tierColor(it):ToHex(), itemName(it)) else '<font color="#A09A8E">비어 있음</font>'))
	end
	local lines = { { text = table.concat(eq, "\n"), h = 8 * 22, size = 15 } }
	local it = selItem and findItem(selItem)
	if it then
		table.insert(lines, { text = string.format('<font color="#%s">%s</font>', tierColor(it):ToHex(), itemName(it)), size = 19, h = 28 })
		table.insert(lines, { text = baseText(it) })
		table.insert(lines, { text = optText(it.opts), color = C.DIM, h = 44 })
		local n = it.numbers and Equipment.NUMBERS_BY_NO[it.numbers]
		if n then
			table.insert(lines, { text = string.format("No.%d · %s", n.no, n.desc), color = C.GOLD, h = 44 })
		end
	end
	local y = detailLines(right, lines)
	if it then
		local on = isEquipped(it.uid)
		button(right, UDim2.fromOffset(0, y + 6), UDim2.fromOffset(150, 46), if on then "해제" else "착용", true, true, function()
			if on then
				Remotes.EquipAction:FireServer("unequip", it.slot)
			else
				Remotes.EquipAction:FireServer("equip", it.uid)
			end
		end)
		button(right, UDim2.fromOffset(160, y + 6), UDim2.fromOffset(150, 46), "버리기", not on, false, function()
			Remotes.EquipAction:FireServer("discard", it.uid)
			selItem = nil
		end)
	end
end

---------------------------------------------------------------- 진열대(12-10)
SmithClient.showcase = nil :: { any }?
local selShow, selSlot = nil :: number?, nil :: string?
local descCache: { [number]: Model | false } = {}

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

-- 그 사람 캐릭터 모습: 가까이 있으면 지금 모습(든 무기·종족 장식 포함) 그대로, 멀면 아바타로
local function charModel(id: number): Model?
	local p = Players:GetPlayerByUserId(id)
	local char = p and p.Character
	if char and char.Parent and char:FindFirstChild("HumanoidRootPart") then
		local was = char.Archivable
		char.Archivable = true
		local m = char:Clone()
		char.Archivable = was
		return m
	end
	local cached = descCache[id]
	if cached then
		return cached:Clone()
	end
	if cached == nil then
		descCache[id] = false
		task.spawn(function()
			local ok, m = pcall(function()
				local desc = Players:GetHumanoidDescriptionFromUserId(id)
				return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
			end)
			if ok and m then
				descCache[id] = m
				if selShow == id then
					render()
				end
			end
		end)
	end
	return nil
end

local function charView(parent: GuiObject, model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("ForceField") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local vp = new("ViewportFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(175, 165, 150), LightColor = Color3.fromRGB(255, 230, 190),
		LightDirection = Vector3.new(-0.6, -0.8, -0.5), ZIndex = 2, Parent = parent,
	})
	local wm = new("WorldModel", { Parent = vp })
	model.Parent = wm
	-- 앞모습이 카메라(−Z 쪽)를 보게
	local look = model:GetPivot().LookVector
	local face = math.atan2(look.X, look.Z) - math.atan2(0, -1)
	local cf0 = model:GetBoundingBox()
	model:PivotTo(CFrame.new(cf0.Position) * CFrame.Angles(0, -face, 0) * CFrame.new(cf0.Position):Inverse() * model:GetPivot())
	local cf, size = model:GetBoundingBox()
	local base = CFrame.new(cf.Position)
	local pivot0 = model:GetPivot()
	local cam = new("Camera", { FieldOfView = 30, Parent = vp })
	vp.CurrentCamera = cam
	local dist = size.Y / 2 / math.tan(math.rad(15)) * 1.25
	cam.CFrame = CFrame.lookAt(base.Position + Vector3.new(0, 0, -dist), base.Position)
	-- 끌어서 돌려 보고, 놓으면 정면으로 돌아옴(장비창과 같게)
	local yaw, dragging, lastX = 0, false, 0
	local function apply()
		model:PivotTo(base * CFrame.Angles(0, math.rad(yaw), 0) * base:Inverse() * pivot0)
	end
	local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 3, Parent = parent })
	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, lastX = true, i.Position.X
		end
	end)
	hit.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			yaw -= (i.Position.X - lastX) * 0.6
			lastX = i.Position.X
			apply()
		end
	end)
	hit.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
			yaw = (yaw + 180) % 360 - 180
		end
	end)
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		if not vp.Parent then
			conn:Disconnect()
			return
		end
		if not dragging and math.abs(yaw) > 0.05 then
			yaw *= math.exp(-dt * 8)
			apply()
		end
	end)
end

local function showcaseTab(left, right)
	local all = SmithClient.showcase
	if not all then
		txt({ Size = UDim2.new(1, 0, 0, 60), Text = "불러오는 중…", TextSize = 16, TextColor3 = C.DIM, Parent = left })
		return
	end
	local sorted = table.clone(all)
	table.sort(sorted, function(a, b)
		return (a.power or 0) > (b.power or 0)
	end)
	local rows = {}
	for _, e in sorted do
		local job = Jobs.list[e.job or ""]
		table.insert(rows, {
			key = e.id,
			name = e.name .. (if e.id == player.UserId then " (나)" else ""),
			right = string.format("Lv %d · %s", e.level or 1, job and job.name or "무직"),
		})
	end
	-- 12-10 사용자 시안 C: 처음엔 사람 카드 격자(캐릭터·이름·전투 지수·부위 8칸 장비 모양) → 누르면 그 사람 자세히
	if not selShow then
		left.Visible, right.Visible = false, false
		local grid = new("ScrollingFrame", {
			Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 1, -50), BackgroundTransparency = 1, BorderSizePixel = 0,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = left.Parent,
		})
		new("UIGridLayout", { CellSize = UDim2.fromOffset(290, 262), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
		txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 6), Size = UDim2.fromOffset(380, 24), Text = string.format("지금 이 서버 %d명 · 전투 지수 순 · 누르면 장비 자세히", #sorted), TextSize = 14, TextColor3 = C.DIM, TextXAlignment = R, Parent = left.Parent })
		for i, e in sorted do
			local race = Races.list[e.race or ""]
			local job = Jobs.list[e.job or ""]
			local card = UIKit.panel({ small = true, LayoutOrder = i, Parent = grid })
			txt({ Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(44, 24), Text = "#" .. i, TextSize = 18, TextColor3 = if i == 1 then C.GOLD else C.DIM, TextXAlignment = L, Parent = card })
			local floor = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(145, 150), Size = UDim2.fromOffset(150, 22), BackgroundColor3 = C.GOLD, BackgroundTransparency = 0.7, BorderSizePixel = 0, Parent = card })
			new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = floor })
			new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(1, 1) }), Parent = floor })
			new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(145, 6), Size = UDim2.fromOffset(150, 150), BackgroundTransparency = 1, ZIndex = 3, Image = string.format("rbxthumb://type=Avatar&id=%d&w=150&h=150", e.id), Parent = card })
			txt({ Position = UDim2.fromOffset(0, 158), Size = UDim2.new(1, 0, 0, 24), Text = e.name .. (if e.id == player.UserId then " (나)" else ""), TextSize = 19, TextColor3 = if i == 1 then C.GOLD else C.TEXT, Parent = card })
			local info = txt({
				Position = UDim2.fromOffset(0, 182), Size = UDim2.new(1, 0, 0, 18), TextSize = 14, TextColor3 = C.DIM, Parent = card,
				Text = string.format('<font color="#%s">%s</font> · Lv %d · %s', (race and race.color or C.TEXT):ToHex(), race and race.name or "?", e.level or 1, job and job.name or "무직"),
			})
			info.RichText = true
			txt({ Position = UDim2.fromOffset(0, 200), Size = UDim2.new(1, 0, 0, 18), TextSize = 14, TextColor3 = C.GOLD, Text = "전투 지수 " .. comma(e.power or 0), Parent = card })
			-- 부위 8칸: 장비 모양 아이콘(단계 색) — 없는 부위는 흐린 모양
			for k, slot in Equipment.SLOTS do
				local it = e.gear and e.gear[slot]
				local cell = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(145 + (k - 4.5) * 32, 224), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = C.SLOT, BorderSizePixel = 0, ZIndex = 3, Parent = card })
				new("UIStroke", { Color = if it then tierColor(it) else Color3.fromRGB(58, 53, 44), Thickness = 1, Parent = cell })
				GearUI.icon(cell, slot, if it then tierColor(it) else GearUI.EMPTY, 20, UDim2.fromScale(0.5, 0.5), 4)
			end
			local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = card })
			UIKit.hover(card, hit)
			hit.Activated:Connect(function()
				selShow, selSlot = e.id, nil
				render()
			end)
		end
		return
	end
	button(left, UDim2.new(0, 0, 1, -40), UDim2.new(1, -8, 0, 40), "← 카드로 돌아가기", true, false, function()
		selShow, selSlot = nil, nil
		render()
	end)
	list(left, rows, selShow, function(k)
		if selShow ~= k then
			selShow, selSlot = k, nil
			render()
		end
	end)
	local sf = left:FindFirstChildOfClass("ScrollingFrame") -- 아래 「카드로 돌아가기」 자리 비우기
	if sf then
		sf.Size = UDim2.new(1, 0, 1, -48)
	end
	local e
	for _, x in all do
		if x.id == selShow then
			e = x
		end
	end
	if not e then
		txt({ Size = UDim2.new(1, 0, 0, 60), Text = "왼쪽에서 사람을 고르세요.", TextSize = 16, TextColor3 = C.DIM, Parent = right })
		return
	end
	-- 위: 이름 · 종족 · 직업 · 레벨 · 전투 지수
	local race = Races.list[e.race or ""]
	local job = Jobs.list[e.job or ""]
	local head = txt({ Size = UDim2.new(1, 0, 0, 28), Text = string.format('<font color="#D6B46C">%s</font>  <font size="14" color="#A09A8E">@%s</font>', e.name, e.user or ""), TextSize = 21, TextXAlignment = L, Parent = right })
	head.RichText = true
	local sub = txt({
		Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 24), TextSize = 15, TextColor3 = C.DIM, TextXAlignment = L, Parent = right,
		Text = string.format('<font color="#%s">%s</font> · %s · Lv %d · 전투 지수 %s', (race and race.color or C.TEXT):ToHex(), race and race.name or "?", job and job.name or "무직", e.level or 1, comma(e.power or 0)),
	})
	sub.RichText = true
	-- 왼쪽: 캐릭터
	local viewBox = new("Frame", { Position = UDim2.fromOffset(0, 64), Size = UDim2.new(0, 180, 1, -64), BackgroundTransparency = 1, Parent = right })
	local pool = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -40), Size = UDim2.fromOffset(150, 30), BackgroundColor3 = C.GOLD, BackgroundTransparency = 0.6, BorderSizePixel = 0, Parent = viewBox })
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = pool })
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(1, 1) }), Parent = pool })
	local m = charModel(e.id)
	if m then
		charView(viewBox, m)
	else
		txt({ Size = UDim2.fromScale(1, 1), Text = "…", TextSize = 18, TextColor3 = C.DIM, Parent = viewBox })
	end
	-- 오른쪽: 부위별 장비
	local col = new("Frame", { Position = UDim2.fromOffset(192, 64), Size = UDim2.new(1, -192, 1, -64), BackgroundTransparency = 1, Parent = right })
	for i, slot in Equipment.SLOTS do
		local it = e.gear and e.gear[slot]
		local cell = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, (i - 1) * 35), Size = UDim2.new(1, -4, 0, 31), Parent = col })
		Window.select(cell, it ~= nil and selSlot == slot)
		txt({ Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0, 50, 1, 0), Text = Equipment.SLOT_NAMES[slot], TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = cell })
		txt({
			Position = UDim2.fromOffset(62, 0), Size = UDim2.new(1, -70, 1, 0), TextSize = 15, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = cell,
			Text = if it then itemName(it) else "—", TextColor3 = if it then tierColor(it) else C.DIM,
		})
		if it then
			local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
			UIKit.hover(cell, hit)
			hit.Activated:Connect(function()
				selSlot = if selSlot == slot then nil else slot
				render()
			end)
		end
	end
	-- 아래: 고른 장비 자세히
	local detail = new("Frame", { Position = UDim2.fromOffset(0, #Equipment.SLOTS * 35 + 8), Size = UDim2.new(1, -4, 1, -(#Equipment.SLOTS * 35 + 8)), BackgroundTransparency = 1, ClipsDescendants = true, Parent = col })
	local it = selSlot and e.gear and e.gear[selSlot]
	if not it then
		txt({ Size = UDim2.new(1, 0, 0, 24), Text = "장비를 누르면 능력치를 볼 수 있습니다", TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, Parent = detail })
		return
	end
	local lines = {
		{ text = baseText(it), size = 15, h = 22 },
		{ text = optText(it.opts), color = C.DIM, size = 14, h = 40 },
	}
	local n = it.numbers and Equipment.NUMBERS_BY_NO[it.numbers]
	if n then
		table.insert(lines, { text = string.format("No.%d · %s", n.no, n.desc), color = C.GOLD, size = 14, h = 40 })
	end
	detailLines(detail, lines)
end

render = function()
	if not win or not win.gui.Parent then
		return
	end
	local body = win.body
	body:ClearAllChildren()
	local f = Manastones.format(Manastones.held(player))
	win.setSub('<font color="#9684BA">◆ 마석 ' .. (if f == "" then "없음" else f) .. "</font>")
	local shown = 0
	for _, t in { { "buy", "구매" }, { "craft", "제작" }, { "enhance", "강화" }, { "inherit", "승계" }, { "gear", "내 장비" }, { "show", "진열대" } } do
		if onlyTab and (t[1] ~= onlyTab or onlyTab == "buy") then -- 구매 칸만 열 땐 탭 단추도 뺌(제목에 이미 있음)
			continue
		end
		shown += 1
		local i = shown
		button(body, UDim2.fromOffset((i - 1) * 110, 0), UDim2.fromOffset(100, 36), t[2], true, tab == t[1], function()
			if tab ~= t[1] then
				tab = t[1]
				selItem, selFrom, selTo = nil, nil, nil
				if tab == "show" then
					selShow, selSlot = nil, nil
					Remotes.EquipAction:FireServer("showcase")
				end
				render()
			end
		end)
	end
	if tab == "buy" then -- 12-23 장비 사기
		win.setSub(string.format('<font color="#C4A466">%s G</font>', (tostring(player:GetAttribute("Gold") or 0):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))))
		local top = if onlyTab then 0 else 50
		SmithShopTab.draw({ data = SmithClient.data, button = button, render = render }, new("Frame", { Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 1, -top), BackgroundTransparency = 1, Parent = body }))
		return
	end
	local left = new("Frame", { Position = UDim2.fromOffset(0, 50), Size = UDim2.new(0, 330, 1, -50), BackgroundTransparency = 1, Parent = body })
	local right = new("Frame", { Position = UDim2.fromOffset(350, 50), Size = UDim2.new(1, -350, 1, -50), BackgroundTransparency = 1, Parent = body })
	if tab == "craft" then
		craftTab(left, right)
	elseif tab == "enhance" then
		enhanceTab(left, right)
	elseif tab == "inherit" then
		inheritTab(left, right)
	elseif tab == "show" then
		showcaseTab(left, right)
	else
		gearTab(left, right)
	end
end

local TAB_NAME = { buy = "구매", craft = "제작", enhance = "강화", inherit = "승계", gear = "내 장비", show = "진열대" }

-- only = "craft"|"enhance"|"inherit"|"gear"|"show" 면 그 칸만(볼그림 대화 선택지), 없으면 다 보이는 대장간(건물 앞 「제작 · 강화 · 진열대」)
function SmithClient.open(only: string?)
	onlyTab = if only and TAB_NAME[only] then only else nil
	if onlyTab then
		tab = onlyTab
		selItem, selFrom, selTo = nil, nil, nil
	end
	win = Window.open({ name = "SmithWindow", title = if onlyTab then "대장간 · " .. TAB_NAME[onlyTab] else "대장간", W = 960, H = 620, camera = ShoulderCamera })
	table.insert(win.conns, player:GetAttributeChangedSignal("Manastone"):Connect(render))
	table.insert(win.conns, player:GetAttributeChangedSignal("Gold"):Connect(function()
		if tab == "buy" then
			render()
		end
	end))
	table.insert(win.conns, player:GetAttributeChangedSignal("EnhanceUpTickets"):Connect(render))
	table.insert(win.conns, player:GetAttributeChangedSignal("EnhanceGuardTickets"):Connect(render))
	render()
	win.show()
	Remotes.EquipAction:FireServer("sync")
	if tab == "show" then
		Remotes.EquipAction:FireServer("showcase")
	end
end

function SmithClient.start()
	Remotes.EquipSync.OnClientEvent:Connect(function(e)
		if type(e) ~= "table" then
			return
		end
		if e.showcase then
			SmithClient.showcase = e.showcase
			if tab == "show" then
				render()
			end
			return
		end
		if e.equipment then
			SmithClient.data = { equipment = e.equipment, equipped = e.equipped or {}, mats = e.mats or {}, items = e.items or {} }
			changed:Fire()
			render()
		end
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, who: Player)
		if who == player and prompt:GetAttribute("Smith") then
			SmithClient.open(nil)
		end
	end)
end

return SmithClient
