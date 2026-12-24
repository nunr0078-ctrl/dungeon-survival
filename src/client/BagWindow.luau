-- 가방 창 (12-04 컨펌 시안 A-1): 아이콘 칸 8×5(넘치면 아래로 넘김) + 오른쪽 자세히(착용 중인 것과 비교)
--   12-23 밤: 위에 가로로 있던 탭을 창 왼쪽 책갈피로(SideTabs, 사용자 그림) + 「치장」
--   탭: 장비 · 소재 · 소모품 · 보물 · 정수(12-23 — 주워서 「가방에 넣어 둔다」 한 정수, 여기서 흡수·버리기) / 정렬: 단계순 ↔ 부위순. 단축키 없음(메뉴 「가방」 버튼)
--   「골라 버리기」(12-04): 장비 탭에서 켜면 칸을 눌러 여러 개 고르고 한 번에 버린다(착용 중·넘버스는 못 고름, 두 번 눌러 확정)
--   제목 줄: 무게 / 들 수 있는 무게(근력 연동, 넘치면 빨갛게·이동 %). 아래 설명 줄 같은 군더더기는 붙이지 않는다(12-04)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local TutorTag = require(script.Parent.TutorTag)
local QtyBox = require(script.Parent.QtyBox)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Treasures = require(ReplicatedStorage.Shared.Config.Treasures)
local Items = require(ReplicatedStorage.Shared.Config.Items)
local Consumables = require(ReplicatedStorage.Shared.Config.Consumables)
local Essences = require(ReplicatedStorage.Shared.Config.Essences)
local Stats = require(ReplicatedStorage.Shared.Config.Stats)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Window = require(script.Parent.Window)
local SmithClient = require(script.Parent.SmithClient)
local GearUI = require(script.Parent.GearUI)
local SideTabs = require(script.Parent.SideTabs)
local LookView = require(script.Parent.LookView)
local Looks = require(ReplicatedStorage.Shared.Config.Looks)

local new = UIKit.new
local C = UIKit.C
local L, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local player = Players.LocalPlayer

local BagWindow = {}

local COLS, CELL, GAP = 8, 62, 6
local TAB_NAMES = { gear = "장비", mat = "소재", item = "소모품", treasure = "보물", ess = "정수", look = "치장" }
local SLOT_ORDER = { weapon = 1, shield = 2, helm = 3, armor = 4, gloves = 5, legs = 6, boots = 7, ring = 8 }

local function txt(props)
	return UIKit.outline(UIKit.text(props))
end

local function comma(n: number): string
	local s = tostring(math.floor(n))
	local k
	repeat
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end

local function fmtW(w: number): string
	return if math.abs(w - math.floor(w + 0.5)) < 0.05 then tostring(math.floor(w + 0.5)) else string.format("%.1f", w)
end

local function equippedIn(slot: string)
	local uid = SmithClient.data.equipped[slot]
	if not uid then
		return nil
	end
	for _, it in SmithClient.data.equipment do
		if it.uid == uid then
			return it
		end
	end
	return nil
end

local function isEquipped(uid: string): boolean
	for _, u in SmithClient.data.equipped do
		if u == uid then
			return true
		end
	end
	return false
end

-- 흡수 전 정수(서버 속성 EssenceInvList = "uid:id:색,…")
local function essenceInv()
	local out = {}
	for part in string.gmatch(player:GetAttribute("EssenceInvList") or "", "[^,]+") do
		local uid, id, color = string.match(part, "^(.-):(.-):(%d+)$")
		local e = id and Essences.list[id]
		if e then
			table.insert(out, { uid = uid, id = id, color = tonumber(color) or 1, def = e })
		end
	end
	table.sort(out, function(a, b)
		return if a.def.grade ~= b.def.grade then a.def.grade < b.def.grade else a.uid < b.uid
	end)
	return out
end

-- 탭별 칸 목록: { key, kind("gear"|"mat"|"item"), it/id, icon, color, lv, eq, count }
local function entries(tab: string, sortBy: string)
	local list = {}
	if tab == "gear" then
		for _, it in SmithClient.data.equipment do
			table.insert(list, { key = it.uid, kind = "gear", it = it, icon = it.slot, color = GearUI.color(it), lv = if (it.level or 0) > 0 then "+" .. it.level else "", eq = if isEquipped(it.uid) then "E" else "" })
		end
		table.sort(list, function(a, b)
			local ta = if a.it.numbers then 7 else a.it.tier or 1
			local tb = if b.it.numbers then 7 else b.it.tier or 1
			local sa, sb = SLOT_ORDER[a.it.slot] or 9, SLOT_ORDER[b.it.slot] or 9
			if sortBy == "slot" and sa ~= sb then
				return sa < sb
			end
			if ta ~= tb then
				return ta > tb
			end
			if sa ~= sb then
				return sa < sb
			end
			return (a.it.level or 0) > (b.it.level or 0)
		end)
	elseif tab == "mat" then
		for id, c in SmithClient.data.mats do
			local m = Materials.list[id]
			if m then
				local t = Equipment.TIERS[m.tier]
				table.insert(list, { key = id, kind = "mat", id = id, art = Materials.itemId(id), icon = "mat_" .. m.kind, color = t and t.color or C.TEXT, lv = "×" .. c, eq = "", tier = m.tier, count = c })
			end
		end
		table.sort(list, function(a, b)
			return if a.tier ~= b.tier then a.tier > b.tier else a.id < b.id
		end)
		-- 마석(12-04, 12-05 등급별): 가방 「소재」 맨 앞 칸들 — 높은 등급 먼저. 강화·제작·승계 재료, 상점에 팔면 골드
		local held = Manastones.held(player)
		for g = 9, 1, -1 do
			local ms = held[g]
			if ms then
				table.insert(list, 1, { key = "manastone" .. g, kind = "stone", id = "manastone", grade = g, art = "stone_" .. g, icon = "treasure", color = if g <= 5 then UIKit.gradeColor(g) else UIKit.C.GEM, lv = "×" .. comma(ms), eq = "", count = ms })
			end
		end
		-- 균열석 등 소재 아이템(12-10): 맨 앞
		for id, c in SmithClient.data.items or {} do
			local it = Items.list[id]
			if it and it.material and c > 0 then
				table.insert(list, 1, { key = id, kind = "item", id = id, art = id, icon = "treasure", color = it.color or C.GOLD, lv = "×" .. comma(c), eq = "", count = c })
			end
		end
	elseif tab == "ess" then
		for _, x in essenceInv() do
			local c = x.def.colors[x.color] or x.def.colors[1]
			table.insert(list, { key = x.uid, kind = "ess", ess = x, icon = if x.def.rainbow then "essence_rainbow" else "essence", color = c.color, lv = x.def.grade .. "등급", eq = "" })
		end
	elseif tab == "look" then
		for _, id in Looks.owned(player) do
			table.insert(list, { key = id, kind = "look", id = id, icon = "armor", color = C.GOLD, lv = "", eq = if Looks.worn(player, Looks.list[id].slot) == id then "E" else "" })
		end
	else
		for id, c in SmithClient.data.items or {} do
			local tr = Treasures.list[id]
			local matItem = Items.list[id] and Items.list[id].material
			if (tab == "treasure") == (tr ~= nil) and not matItem then
				local cons = Consumables.get(id)
				table.insert(list, { key = id, kind = "item", id = id, art = id, icon = if cons then cons.kind else "treasure", color = if tr then tr.color elseif cons then cons.color else C.GOLD, lv = "×" .. c, eq = "", count = c })
			end
		end
		table.sort(list, function(a, b)
			return a.id < b.id
		end)
	end
	return list
end

function BagWindow.open(camera, onClose)
	Remotes.QuestEvent:FireServer("ui", "bag") -- 초보자 퀘스트(12-10)
	local win = Window.open({ name = "BagWindow", title = "가방", W = 960, H = 620, camera = camera, onClose = onClose })
	local body = win.body
	local tab, sortBy, selected = "gear", "tier", nil
	local picking, picks, confirm = false, {}, false -- 골라 버리기
	local render
	local tabs
	local dropConfirm = nil -- 12-16 마석·소재 「전부 버리기」 두 번 눌러 확정(누른 칸 키)

	local function button(parent, props, text: string, on: boolean, onClick)
		local f = UIKit.panel({ small = true, Position = props.pos, Size = props.size, Parent = parent })
		if on then
			UIKit.wash(f, C.GOLD, 0.6, 1, 90).ZIndex = 0
		end
		local t = txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = props.textSize or 15, TextColor3 = if on then C.GOLD else props.color or C.DIM, Parent = f })
		t.RichText = true
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
		UIKit.hover(f, hit)
		hit.Activated:Connect(onClick)
		return f
	end

	-- 12-16 밤 사용자 「마석·소재도 버릴 수 있게 — 몇 개 버릴지 숫자로」: 자세히 칸 아래 [−][개수][+] 「버리기」 · 「전부」(두 번 눌러 확정)
	local dropQty: { [string]: number } = {}
	local function stackDrop(parent, kind: string, key: any, count: number, entryKey: string)
		local bar = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, Parent = parent })
		local q = math.clamp(dropQty[entryKey] or 1, 1, math.max(1, count))
		QtyBox.create(bar, UDim2.fromOffset(0, 0), q, count, function(v)
			dropQty[entryKey] = v
			dropConfirm = nil
			render()
		end, 44)
		local sure = dropConfirm == entryKey
		local bx = QtyBox.W + 8
		button(bar, { pos = UDim2.fromOffset(bx, 0), size = UDim2.new(0.5, -bx / 2 - 4, 1, 0), textSize = 15, color = C.TEXT }, string.format("%s개 버리기", comma(q)), false, function()
			dropConfirm = nil
			dropQty[entryKey] = 1
			Remotes.EquipAction:FireServer("discardStack", kind, { key, q })
		end)
		button(bar, { pos = UDim2.new(0.5, bx / 2 + 4, 0, 0), size = UDim2.new(0.5, -bx / 2 - 4, 1, 0), textSize = 15, color = C.TEXT }, if sure then string.format('<font color="#E2685C">정말 %s개 전부</font>', comma(count)) else "전부 버리기", false, function()
			if dropConfirm == entryKey then
				dropConfirm = nil
				Remotes.EquipAction:FireServer("discardStack", kind, { key, count })
			else
				dropConfirm = entryKey
				render()
			end
		end)
	end

	local function detail(parent, e)
		local y = 0
		local function line(text: string, size: number, color: Color3?, h: number?)
			local t = txt({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, h or size + 8), Text = text, TextSize = size, TextColor3 = color or C.TEXT, TextXAlignment = L, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = parent })
			t.RichText = true
			y += (h or size + 8) + 2
			return t
		end
		if not e then
			line("칸을 누르면 여기에 자세히 나옵니다.", 15, C.DIM, 40)
			return
		end
		if e.kind == "gear" then
			local it = e.it
			line(GearUI.subline(it) .. " · 아이템 레벨 " .. Equipment.itemLevel(it), 13, C.DIM)
			line(GearUI.name(it), 21, GearUI.color(it), 30)
			local wdef = it.slot == "weapon" and Equipment.WEAPONS[it.kind or ""]
			if wdef and wdef.style and not (it.kind == "bow" or it.kind == "staff") then
				line(wdef.style, 13, C.TEXT, 34)
			end
			new("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.INNER, BorderSizePixel = 0, Parent = parent })
			y += 8
			local cur = equippedIn(it.slot)
			local on = cur and cur.uid == it.uid
			if cur and not on then
				line("착용 중인 " .. GearUI.name(cur) .. "와(과) 비교", 13, C.DIM, 34)
			elseif on then
				line("지금 착용 중", 13, C.GOOD)
			end
			for _, r in GearUI.compare(it, if on then nil else cur) do
				local row = new("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = parent })
				txt({ Size = UDim2.fromScale(0.45, 1), Text = r.k, TextSize = 14, TextXAlignment = L, Parent = row })
				txt({ Position = UDim2.fromScale(0.45, 0), Size = UDim2.fromScale(0.55, 1), Text = r.text, TextSize = 14, TextColor3 = r.color, TextXAlignment = R, Parent = row })
				y += 24
			end
			local n = it.numbers and Equipment.NUMBERS_BY_NO[it.numbers]
			if n then
				y += 4
				line(n.desc, 13, Equipment.NUMBERS_COLOR, 36)
			end
			local job = player:GetAttribute("Job") or ""
			if it.slot == "weapon" and not (Equipment.JOB_WEAPONS[job] or {})[it.kind] then
				line("지금 직업은 이 무기를 쓸 수 없습니다", 13, GearUI.BAD)
			elseif it.slot == "shield" and not Equipment.JOB_SHIELD[job] then
				line("지금 직업은 방패를 쓸 수 없습니다", 13, GearUI.BAD)
			end
			-- 버튼
			local bar = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, Parent = parent })
			-- 12-16 양손 자유 장착: 한손 무기는 「왼손에」, 방패는 「오른손에」도 들 수 있다(기본 착용 = 무기 오른손 · 방패 왼손)
			local otherHand = if on then nil elseif it.slot == "weapon" and Equipment.canHold(job, "shield", it) then "shield" elseif it.slot == "shield" and Equipment.canHold(job, "weapon", it) then "weapon" else nil
			button(bar, { pos = UDim2.fromOffset(0, 0), size = UDim2.new(1, if otherHand then -190 else -96, 1, 0), textSize = 17 }, if on then "해제" else "착용", true, function()
				if on then
					local at = it.slot -- 12-16 양손 자유 장착: 무기·방패는 든 손 칸에서 뺀다
					for s, u in SmithClient.data.equipped do
						if u == it.uid then
							at = s
						end
					end
					Remotes.EquipAction:FireServer("unequip", at)
				else
					Remotes.EquipAction:FireServer("equip", it.uid)
				end
			end)
			if otherHand then
				button(bar, { pos = UDim2.new(1, -182, 0, 0), size = UDim2.new(0, 86, 1, 0), textSize = 14 }, if otherHand == "shield" then "왼손에" else "오른손에", false, function()
					Remotes.EquipAction:FireServer("equip", it.uid, otherHand)
				end)
			end
			if not on then
				button(bar, { pos = UDim2.new(1, -88, 0, 0), size = UDim2.new(0, 88, 1, 0), textSize = 14 }, "버리기", false, function()
					Remotes.EquipAction:FireServer("discard", it.uid)
					selected = nil
				end)
			end
		elseif e.kind == "ess" then
			local x = e.ess
			local def = x.def
			local c = def.colors[x.color] or def.colors[1]
			line(string.format("%d등급 정수 · %s", def.grade, c.name), 13, C.DIM)
			line(def.name .. "의 정수", 21, e.color, 30)
			local parts = {}
			for _, sid in Stats.order do
				local v = def.statIds[sid]
				if v then
					table.insert(parts, string.format("%s %+d", Stats.list[sid].name, v))
				end
			end
			line(table.concat(parts, " · "), 14, C.TEXT, 20 * math.max(1, math.ceil(#parts / 3)))
			if def.passive then
				line("패시브 「" .. def.passive.name .. "」", 14, C.GOLD)
				line(def.passive.desc, 13, C.TEXT, 18 * math.max(1, math.ceil(utf8.len(def.passive.desc) / 26)) + 4)
			end
			for _, aid in Essences.activesOf(x.id, x.color) do
				local a = Essences.actives[aid]
				line("액티브 「" .. a.name .. "」", 14, C.GOLD)
				line(a.desc, 13, C.TEXT, 18 * math.max(1, math.ceil(utf8.len(a.desc) / 26)) + 4)
			end
			local bar = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, Parent = parent })
			button(bar, { pos = UDim2.fromOffset(0, 0), size = UDim2.new(1, -96, 1, 0), textSize = 17 }, string.format("흡수 (%d/%d칸)", player:GetAttribute("EssenceCount") or 0, player:GetAttribute("EssenceSlots") or 1), true, function()
				Remotes.EssenceAction:FireServer("absorb", x.uid)
			end)
			local sure = dropConfirm == e.key
			button(bar, { pos = UDim2.new(1, -88, 0, 0), size = UDim2.new(0, 88, 1, 0), textSize = 14, color = C.TEXT }, if sure then '<font color="#E2685C">정말?</font>' else "버리기", false, function()
				if sure then
					dropConfirm, selected = nil, nil
					Remotes.EssenceAction:FireServer("discard", x.uid)
				else
					dropConfirm = e.key
					render()
				end
			end)
		elseif e.kind == "look" then -- 치장(12-23): 여기서도 바로 입고 벗는다
			local def = Looks.list[e.id]
			line(Looks.SLOT_NAMES[def.slot], 13, C.DIM)
			line(def.name, 21, e.color, 30)
			local stage = new("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 1, -(y + 58)), BackgroundTransparency = 1, Parent = parent })
			LookView.thumb(stage, e.id, 2, true)
			local on = Looks.worn(player, def.slot) == e.id
			local bar = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, Parent = parent })
			local basic = on and e.id == Looks.DEFAULT -- 기본 옷은 벗을 수 없다
			button(bar, { pos = UDim2.fromOffset(0, 0), size = UDim2.fromScale(1, 1), textSize = 17 }, if basic then "입고 있음" elseif on then "벗기" else "입기", not on, function()
				if on and not basic then
					Remotes.LookAction:FireServer("off", def.slot)
				elseif not on then
					Remotes.LookAction:FireServer("wear", e.id)
				end
			end)
		elseif e.kind == "stone" then
			line("던전 전리품 · 재료", 13, C.DIM)
			line(Manastones.name(e.grade), 21, e.color, 30)
			line(string.format("보유 %s개 · 개당 %s G", comma(e.count), comma(Manastones.PRICE[e.grade] or 0)), 15)
			local tiers = {}
			for t in Manastones.TIER_GRADE do -- 12-23 강화 +6·+11 부터는 윗등급 마석
				for _, from in { 0, 5, 10 } do
					if Manastones.forEnhance(t, from) == e.grade then
						table.insert(tiers, t .. "단계" .. (if from > 0 then string.format(" +%d↑", from + 1) else ""))
						break
					end
				end
			end
			if e.grade == Manastones.NUMBERS_GRADE then
				table.insert(tiers, "넘버스")
			end
			line(if #tiers > 0 then "강화·제작: " .. table.concat(tiers, " · ") else "상점에 팔면 골드. (이 등급을 쓰는 장비 단계는 없다)", 14, C.TEXT, 44)
			stackDrop(parent, "stone", e.grade, e.count, e.key)
		elseif e.kind == "mat" then
			local m = Materials.list[e.id]
			line(string.format("장비 소재 · %d단계 · %s", m.tier, ({ metal = "금속", leather = "가죽", wood = "나무" })[m.kind]), 13, C.DIM)
			line(m.name, 21, e.color, 30)
			line(string.format("보유 %d개", e.count), 15)
			local use = if m.kind == "metal" then "무기(장검·철퇴·창·단검)·방패·반지·중갑" elseif m.kind == "leather" then "경갑(두건·갑옷·장갑·바지·장화)" else "장궁·지팡이"
			line("대장간에서 만들 수 있는 것: " .. use, 14, C.TEXT, 44)
			line(string.format("상점(잡화상 하르만)에 팔면 개당 %s G", comma(Materials.price(e.id))), 14, C.DIM)
			stackDrop(parent, "mat", e.id, e.count, e.key)
		else
			local tr = Treasures.list[e.id]
			local cons = Consumables.get(e.id)
			local info = Items.list[e.id]
			line(if tr then "희귀 보물" elseif cons then ({ potion = "회복 물약", elixir = "비약", scroll = "스크롤", torch = "탐험 용품" })[cons.kind] elseif info and info.material then "소재" else "아이템", 13, C.DIM)
			line(Items.name(e.id), 21, e.color, 30)
			line(string.format("보유 %d개", e.count), 15)
			if info and info.desc then
				line(info.desc, 14, C.TEXT, 44)
			end
			if e.id == "daily_box" then -- 12-23 오늘의 상자: 마을에서만 연다
				local town = player:GetAttribute("RunFloor") == nil
				local bar = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, Parent = parent })
				button(bar, { pos = UDim2.fromOffset(0, 0), size = UDim2.new(1, 0, 1, 0), textSize = 17 }, if town then "열기" else "마을에서만 열 수 있다", town, function()
					if town then
						Remotes.DailyAction:FireServer("box")
						win.close() -- 상자가 내 앞 땅에 나타나니 창을 닫음
					end
				end)
			end
			if cons then
				-- 소모품: 설명 + 사용 · 빠른 칸(R·T)에 넣기
				line(cons.desc, 14, C.TEXT, 44)
				local bar = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 98), BackgroundTransparency = 1, Parent = parent })
				button(bar, { pos = UDim2.fromOffset(0, 0), size = UDim2.new(1, 0, 0, 46), textSize = 17 }, "사용", true, function()
					Remotes.ItemAction:FireServer("use", e.id, nil)
				end)
				for i, key in { "R", "T" } do
					local on = (player:GetAttribute("Quick" .. i) or "") == e.id
					local qb = button(bar, { pos = UDim2.new((i - 1) * 0.5, if i == 1 then 0 else 4, 0, 54), size = UDim2.new(0.5, -4, 0, 44), textSize = 14, color = C.TEXT }, if on then key .. " 칸에서 빼기" else key .. " 칸에 넣기", on, function()
						Remotes.ItemAction:FireServer("quick", i, if on then "" else e.id)
					end)
					if not on then
						TutorTag.set(qb, "bag_quick" .. i)
					end
				end
			end
			if tr then
				line("쓰임: " .. tr.use, 14, C.TEXT, 40)
				line(string.format("상점 판매가 %s G", comma(tr.price)), 14, C.DIM)
			end
		end
	end

	local function pickable(it): boolean
		return not it.numbers and not isEquipped(it.uid)
	end

	-- 골라 버리기 중 오른쪽 칸: 고른 개수·줄어드는 무게·이름 목록 + 버리기(두 번 눌러 확정)/전부 고르기/그만두기
	local function pickPanel(parent, list)
		local y = 0
		local chosen, w = {}, 0
		for _, e in list do
			if picks[e.key] then
				table.insert(chosen, e.it)
				w += Equipment.weightOf(e.it)
			end
		end
		txt({ Size = UDim2.new(1, 0, 0, 30), Text = "버릴 장비 고르기", TextSize = 21, TextColor3 = C.GOLD, TextXAlignment = L, Parent = parent })
		y += 36
		txt({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 22), Text = string.format("%d개 · 무게 −%s", #chosen, fmtW(w)), TextSize = 16, TextXAlignment = L, Parent = parent })
		y += 30
		local names = new("ScrollingFrame", {
			Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 1, -(y + 150)), BackgroundTransparency = 1, BorderSizePixel = 0,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = parent,
		})
		new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = names })
		for i, it in chosen do
			local t = txt({ LayoutOrder = i, Size = UDim2.new(1, -8, 0, 20), Text = GearUI.name(it) .. (if (it.level or 0) > 0 then " +" .. it.level else ""), TextSize = 14, TextColor3 = GearUI.color(it), TextXAlignment = L, Parent = names })
			t.TextTruncate = Enum.TextTruncate.AtEnd
		end
		local bar = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 142), BackgroundTransparency = 1, Parent = parent })
		button(bar, { pos = UDim2.fromOffset(0, 0), size = UDim2.new(0.5, -4, 0, 40), textSize = 14, color = C.TEXT }, "전부 고르기", false, function()
			for _, e in list do
				if pickable(e.it) then
					picks[e.key] = true
				end
			end
			confirm = false
			render()
		end)
		button(bar, { pos = UDim2.new(0.5, 4, 0, 0), size = UDim2.new(0.5, -4, 0, 40), textSize = 14, color = C.TEXT }, "모두 풀기", false, function()
			table.clear(picks)
			confirm = false
			render()
		end)
		local label = if #chosen == 0 then "고른 것 없음" elseif confirm then string.format('<font color="#E2685C">정말 %d개 버리기</font>', #chosen) else string.format("%d개 버리기", #chosen)
		button(bar, { pos = UDim2.fromOffset(0, 48), size = UDim2.new(1, 0, 0, 46), textSize = 17 }, label, #chosen > 0, function()
			if #chosen == 0 then
				return
			end
			if not confirm then
				confirm = true
				render()
				return
			end
			local uids = {}
			for _, it in chosen do
				table.insert(uids, it.uid)
			end
			Remotes.EquipAction:FireServer("discardMany", uids)
			picking, confirm, selected = false, false, nil
			table.clear(picks)
		end)
		button(bar, { pos = UDim2.fromOffset(0, 102), size = UDim2.new(1, 0, 0, 40), textSize = 14, color = C.TEXT }, "그만두기", false, function()
			picking, confirm = false, false
			table.clear(picks)
			render()
		end)
	end

	render = function()
		if not win.gui.Parent then
			return
		end
		-- 다시 그릴 때 칸 목록 스크롤 위치를 지킨다(누를 때마다 맨 위로 튀지 않게)
		local old = body:FindFirstChild("Grid", true)
		local keepY = if old and old:IsA("ScrollingFrame") then old.CanvasPosition.Y else 0
		body:ClearAllChildren()
		local d = SmithClient.data
		local nGear, nMat, nTr, nItem = #d.equipment, 0, 0, 0
		for _ in d.mats do
			nMat += 1
		end
		for _ in Manastones.held(player) do
			nMat += 1
		end
		for id in d.items or {} do
			if Treasures.list[id] then
				nTr += 1
			elseif Items.list[id] and Items.list[id].material then
				nMat += 1 -- 균열석(12-10)은 소재 칸
			else
				nItem += 1
			end
		end
		-- 제목 줄: 가방 무게 / 들 수 있는 무게(근력 연동). 넘치면 빨갛게 + 느려진 정도
		local w, cap = player:GetAttribute("Weight") or Equipment.carried(d), player:GetAttribute("WeightCap") or 0
		if cap > 0 and w > cap then
			win.setSub(string.format('<font color="#E2685C">무게 %s / %d · 이동 %d%%</font>', fmtW(w), cap, math.floor(Equipment.weightSpeed(w, cap) * 100 + 0.5)))
		else
			win.setSub(string.format("무게 %s / %d", fmtW(w), cap))
		end
		-- 지금 탭 이름 + 개수(왼쪽), 정렬(오른쪽)
		for id, name in TAB_NAMES do
			local cell = tabs.cell(id)
			if cell then
				TutorTag.set(cell, if id == tab then "" else "bag_tab_" .. id) -- 튜토리얼: 아직 안 열린 탭만 가리킴
			end
		end
		tabs.dot("item", (player:GetAttribute("DailyBoxes") or 0) > 0 and player:GetAttribute("RunFloor") == nil) -- 안 연 오늘의 상자
		local cnt = ({ gear = nGear, mat = nMat, item = nItem, treasure = nTr, ess = player:GetAttribute("EssenceInv") or 0, look = #Looks.owned(player) })[tab]
		local head = txt({ Position = UDim2.fromOffset(4, 0), Size = UDim2.fromOffset(260, 34), Text = string.format('%s  <font size="16" color="#A09A8E">%d</font>', TAB_NAMES[tab], cnt), TextSize = 22, TextXAlignment = L, Parent = body })
		head.RichText = true
		if tab == "gear" then
			local right = COLS * (CELL + GAP) + 14
			button(body, { pos = UDim2.fromOffset(right - 100, 0), size = UDim2.fromOffset(100, 34), textSize = 13, color = C.TEXT }, if sortBy == "tier" then "정렬 · 단계순" else "정렬 · 부위순", false, function()
				sortBy = if sortBy == "tier" then "slot" else "tier"
				render()
			end)
			button(body, { pos = UDim2.fromOffset(right - 100 - 8 - 92, 0), size = UDim2.fromOffset(92, 34), textSize = 13, color = C.TEXT }, "골라 버리기", picking, function()
				picking, confirm, selected = not picking, false, nil
				table.clear(picks)
				render()
			end)
		end
		-- 칸
		local list = entries(tab, sortBy)
		local gridW = COLS * (CELL + GAP) - GAP + 20
		local well = new("Frame", { Position = UDim2.fromOffset(0, 46), Size = UDim2.fromOffset(gridW, 5 * (CELL + GAP) - GAP + 20), BackgroundColor3 = C.WELL, BorderSizePixel = 0, Parent = body })
		new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = well })
		local scroll = new("ScrollingFrame", {
			Name = "Grid",
			Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -14, 1, -20), BackgroundTransparency = 1, BorderSizePixel = 0,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = well,
		})
		if keepY > 0 then
			task.defer(function()
				scroll.CanvasPosition = Vector2.new(0, keepY)
			end)
		end
		new("UIGridLayout", { CellSize = UDim2.fromOffset(CELL, CELL), CellPadding = UDim2.fromOffset(GAP, GAP), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
		local count = math.max(40, math.ceil(#list / COLS) * COLS)
		local selEntry = nil
		for i = 1, count do
			local e = list[i]
			local on = e and e.key == selected and not picking
			if on then
				selEntry = e
			end
			local picked = picking and e and picks[e.key]
			local locked = picking and e and e.kind == "gear" and not pickable(e.it) -- 착용 중·넘버스는 못 고름
			local cell = new("Frame", { LayoutOrder = i, BackgroundColor3 = if e then C.SLOT else Color3.fromRGB(21, 20, 23), BorderSizePixel = 0, Parent = scroll })
			new("UIStroke", { Color = if picked then GearUI.BAD elseif on then C.GOLD else Color3.fromRGB(58, 53, 44), Thickness = if on or picked then 2 else 1, Parent = cell })
			if e then
				if e.kind == "look" then
					LookView.thumb(cell, e.id, 2)
				elseif e.kind == "gear" then
					-- 12-18 밤: 무기·방패 그림 + 오른쪽 아래 +N(강마다 숫자 색)
					GearUI.itemArt(cell, e.it, e.icon, e.color, 34, UDim2.fromScale(0.5, 0.48), 2)
					GearUI.levelLabel(cell, e.it.level, CELL, 6)
				else
					GearUI.stuffArt(cell, e.art, e.icon, e.color, 34, UDim2.fromScale(0.5, 0.48))
					txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 1), Size = UDim2.fromOffset(40, 14), Text = e.lv, TextSize = 12, TextColor3 = C.GOLD, TextXAlignment = R, ZIndex = 4, Parent = cell })
				end
				txt({ Position = UDim2.fromOffset(4, 1), Size = UDim2.fromOffset(14, 14), Text = e.eq, TextSize = 11, TextColor3 = GearUI.GOOD, TextXAlignment = L, ZIndex = 4, Parent = cell })
				new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = e.color, BorderSizePixel = 0, ZIndex = 3, Parent = cell })
				if picked then
					txt({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(30, 30), Text = "✓", TextSize = 26, TextColor3 = GearUI.BAD, ZIndex = 6, Parent = cell })
				elseif locked then
					new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 5, Parent = cell })
				end
				local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
				UIKit.hover(cell, hit)
				if e.key ~= selected then
					TutorTag.set(cell, "bag_cell_" .. e.key)
				end
				hit.Activated:Connect(function()
					if picking then
						if not locked then
							picks[e.key] = if picks[e.key] then nil else true
							confirm = false
							render()
						end
						return
					end
					selected = e.key
					dropConfirm = nil
					render()
				end)
			end
		end
		-- 자세히
		local panel = UIKit.panel({ small = true, Position = UDim2.fromOffset(gridW + 16, 0), Size = UDim2.new(1, -(gridW + 16), 1, 0), Parent = body })
		local inner = new("Frame", { Position = UDim2.fromOffset(14, 14), Size = UDim2.new(1, -28, 1, -28), BackgroundTransparency = 1, Parent = panel })
		if picking then
			pickPanel(inner, list)
		else
			detail(inner, selEntry)
		end
	end

	table.insert(win.conns, SmithClient.changed:Connect(render))
	table.insert(win.conns, player:GetAttributeChangedSignal("Weight"):Connect(render))
	table.insert(win.conns, player:GetAttributeChangedSignal("Manastone"):Connect(render))
	for _, a in { "EssenceInvList", "EssenceCount", "EssenceSlots", "RunFloor", "Looks", "Look_outfit", "Look_hat", "Look_back" } do
		table.insert(win.conns, player:GetAttributeChangedSignal(a):Connect(render))
	end
	table.insert(win.conns, player:GetAttributeChangedSignal("Quick1"):Connect(render))
	table.insert(win.conns, player:GetAttributeChangedSignal("Quick2"):Connect(render))
	table.insert(win.conns, player:GetAttributeChangedSignal("WeightCap"):Connect(render))
	local list = {}
	for _, id in { "gear", "mat", "item", "treasure", "ess", "look" } do
		table.insert(list, { id = id, text = TAB_NAMES[id] })
	end
	tabs = SideTabs.attach(win, list, tab, function(id)
		tab, selected = id, nil
		picking, confirm = false, false
		table.clear(picks)
		render()
	end)
	render()
	win.show()
	Remotes.EquipAction:FireServer("sync")
	return win
end

return BagWindow
