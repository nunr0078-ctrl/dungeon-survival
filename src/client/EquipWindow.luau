-- 장비 창 (12-04 컨펌 시안 A-1): 가운데 몸 실루엣 양옆으로 부위 아이콘 칸 8개(테두리 색 = 소재 단계),
-- 오른쪽은 합계 / 옵션 / 넘버스 탭. 칸을 누르면 오른쪽이 그 부위 후보(가방 속, 착용 중인 것과 비교)로 바뀐다.
-- 단축키 없음(메뉴 「장비」 버튼)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local Stats = require(ReplicatedStorage.Shared.Config.Stats)
local StatCalc = require(ReplicatedStorage.Shared.StatCalc)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Window = require(script.Parent.Window)
local SmithClient = require(script.Parent.SmithClient)
local GearUI = require(script.Parent.GearUI)

local new = UIKit.new
local C = UIKit.C
local L, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local player = Players.LocalPlayer

local EquipWindow = {}

local LEFT = { "helm", "armor", "gloves", "legs" }
local RIGHT = { "weapon", "shield", "boots", "ring" }
local TILE = 72

local function txt(props)
	return UIKit.outline(UIKit.text(props))
end

local function fmt(v: number): string
	if math.abs(v) >= 10 or math.abs(v - math.floor(v + 0.5)) < 0.05 then -- 10 이상은 정수로(공격력 ▲216.7 → ▲217)
		return tostring(math.floor(v + 0.5))
	end
	return string.format("%.1f", v)
end

local function findItem(uid)
	for _, it in SmithClient.data.equipment do
		if it.uid == uid then
			return it
		end
	end
	return nil
end

function EquipWindow.open(camera, onClose)
	local win = Window.open({ name = "EquipWindow", title = "장비", W = 960, H = 620, camera = camera, onClose = onClose })
	local body = win.body
	local tab, pickSlot = "sum", nil
	local candKeepY = 0
	local render

	local function button(parent, pos: UDim2, size: UDim2, text: string, on: boolean, onClick, textSize: number?)
		local f = UIKit.panel({ small = true, Position = pos, Size = size, Parent = parent })
		if on then
			UIKit.wash(f, C.GOLD, 0.6, 1, 90).ZIndex = 0
		end
		txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = textSize or 14, TextColor3 = if on then C.GOLD else C.DIM, Parent = f })
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
		hit.Activated:Connect(onClick)
		return f
	end

	local function dataView()
		local d = SmithClient.data
		return { equipment = d.equipment, equipped = d.equipped, job = player:GetAttribute("Job") or "" }
	end

	-- 오른쪽: 합계·옵션·넘버스
	local function sumPanel(parent)
		for i, t in { { "sum", "합계" }, { "opt", "옵션" }, { "num", "넘버스" } } do
			button(parent, UDim2.new((i - 1) / 3, if i > 1 then 3 else 0, 0, 0), UDim2.new(1 / 3, -4, 0, 32), t[2], tab == t[1], function()
				tab = t[1]
				render()
			end)
		end
		local list = new("Frame", { Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 1, -44), BackgroundTransparency = 1, Parent = parent })
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
		local function row(i, k, v, color)
			local f = new("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Parent = list })
			txt({ Size = UDim2.fromScale(0.6, 1), Text = k, TextSize = 15, TextColor3 = C.DIM, TextXAlignment = L, Parent = f })
			txt({ Position = UDim2.fromScale(0.6, 0), Size = UDim2.fromScale(0.4, 1), Text = v, TextSize = 16, TextColor3 = color or C.TEXT, TextXAlignment = R, Parent = f })
			new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(46, 43, 38), BorderSizePixel = 0, Parent = f })
		end
		local items = StatCalc.equippedItems(dataView())
		if tab == "sum" then
			local s = { atk = 0, def = 0, hp = 0, move = 0, dodge = 0, block = 0 }
			for _, it in items do
				local st = Equipment.statsOf(it)
				for k in s do
					s[k] = if k == "block" then math.max(s[k], st[k]) else s[k] + st[k]
				end
			end
			row(1, "공격력", "+" .. fmt(s.atk))
			row(2, "방어력", "+" .. fmt(s.def))
			row(3, "체력", "+" .. fmt(s.hp))
			row(4, "이동 속도", (if s.move >= 0 then "+" else "−") .. fmt(math.abs(s.move) * 100) .. "%", if s.move < 0 then GearUI.BAD elseif s.move > 0 then GearUI.GOOD else nil)
			row(5, "회피", "+" .. fmt(s.dodge * 100) .. "%")
			row(6, "막기", fmt(s.block * 100) .. "%")
			row(7, "종합 전투 지수", tostring(player:GetAttribute("Power") or 0), C.GOLD)
		elseif tab == "opt" then
			local sum = {}
			for _, it in items do
				for id, v in it.opts or {} do
					sum[id] = (sum[id] or 0) + v
				end
			end
			local ids = {}
			for id in sum do
				table.insert(ids, id)
			end
			table.sort(ids, function(a, b)
				return sum[a] > sum[b]
			end)
			if #ids == 0 then
				row(1, "장비 옵션 없음", "")
			end
			for i, id in ids do
				row(i, Stats.list[id] and Stats.list[id].name or id, "+" .. fmt(sum[id]))
			end
		else
			local n = 0
			for _, it in items do
				local def = it.numbers and Equipment.NUMBERS_BY_NO[it.numbers]
				if def then
					n += 1
					local f = new("Frame", { LayoutOrder = n, Size = UDim2.new(1, 0, 0, 62), BackgroundTransparency = 1, Parent = list })
					txt({ Size = UDim2.new(1, 0, 0, 20), Text = string.format("No.%d %s%s", def.no, def.name, if (it.level or 0) > 0 then " +" .. it.level else ""), TextSize = 15, TextColor3 = Equipment.NUMBERS_COLOR, TextXAlignment = L, Parent = f })
					txt({ Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 38), Text = def.desc, TextSize = 13, TextWrapped = true, TextXAlignment = L, TextYAlignment = Enum.TextYAlignment.Top, Parent = f })
				end
			end
			if n == 0 then
				row(1, "끼고 있는 넘버스 없음", "")
			end
		end
	end

	-- 오른쪽: 고른 부위의 후보
	local function pickPanel(parent, slot: string)
		local cur = SmithClient.data.equipped[slot] and findItem(SmithClient.data.equipped[slot])
		txt({ Size = UDim2.new(1, 0, 0, 22), Text = Equipment.SLOT_NAMES[slot] .. " 칸 · 지금 " .. (if cur then GearUI.name(cur) else "비어 있음"), TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = parent })
		local job = player:GetAttribute("Job") or ""
		local cands = {}
		for _, it in SmithClient.data.equipment do
			if it.slot == slot and (not cur or it.uid ~= cur.uid) then
				local ok = not (slot == "weapon" and not (Equipment.JOB_WEAPONS[job] or {})[it.kind]) and not (slot == "shield" and not Equipment.JOB_SHIELD[job])
				local a, b = Equipment.statsOf(it), if cur then Equipment.statsOf(cur) else nil
				local key = if slot == "weapon" then "atk" elseif slot == "ring" then nil else "def"
				local delta = if key then a[key] - (if b then b[key] else 0) else 0
				table.insert(cands, { it = it, ok = ok, delta = delta, key = key })
			end
		end
		table.sort(cands, function(x, y)
			if x.ok ~= y.ok then
				return x.ok
			end
			return x.delta > y.delta
		end)
		local scroll = new("ScrollingFrame", {
			Name = "Cands",
			Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 1, -140), BackgroundTransparency = 1, BorderSizePixel = 0,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = parent,
		})
		new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
		new("UIPadding", { PaddingRight = UDim.new(0, 8), Parent = scroll })
		if candKeepY > 0 then
			task.defer(function()
				scroll.CanvasPosition = Vector2.new(0, candKeepY)
			end)
		end
		if #cands == 0 then
			txt({ Size = UDim2.new(1, 0, 0, 40), Text = "가방에 이 부위 장비가 없습니다", TextSize = 14, TextColor3 = C.DIM, Parent = scroll })
		end
		for i, c in cands do
			local cell = UIKit.panel({ small = true, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 42), Parent = scroll })
			if not c.ok then
				cell.BackgroundTransparency = 0.45
			end
			txt({ Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0.66, -10, 1, 0), Text = GearUI.name(c.it), TextSize = 14, TextColor3 = GearUI.color(c.it), TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = cell })
			local dText = if not c.ok then "직업 불가" elseif not c.key then "" else (if c.delta >= 0 then "▲" else "▼") .. fmt(math.abs(c.delta))
			txt({ Position = UDim2.fromScale(0.66, 0), Size = UDim2.new(0.34, -10, 1, 0), Text = dText, TextSize = 13, TextColor3 = if not c.ok then C.DIM elseif c.delta >= 0 then GearUI.GOOD else GearUI.BAD, TextXAlignment = R, Parent = cell })
			if c.ok then
				local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
				hit.Activated:Connect(function()
					Remotes.EquipAction:FireServer("equip", c.it.uid)
				end)
			end
		end
		txt({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -58), Size = UDim2.new(1, 0, 0, 40), Text = "후보를 누르면 바로 바꿔 낍니다 · ▲▼ = 지금 착용 중인 것과 비교", TextSize = 12, TextColor3 = C.DIM, TextWrapped = true, TextXAlignment = L, Parent = parent })
		local bar = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, Parent = parent })
		button(bar, UDim2.fromOffset(0, 0), UDim2.new(0.5, -4, 1, 0), "← 합계로", false, function()
			pickSlot = nil
			render()
		end, 15)
		if cur then
			button(bar, UDim2.new(0.5, 4, 0, 0), UDim2.new(0.5, -4, 1, 0), "벗기", false, function()
				Remotes.EquipAction:FireServer("unequip", slot)
			end, 15)
		end
	end

	-- 몸 실루엣(그림 파일 없이)
	local function silhouette(parent)
		local col = Color3.fromRGB(58, 53, 44)
		local function part(props)
			props.BackgroundColor3 = col
			props.BorderSizePixel = 0
			props.BackgroundTransparency = 0.25
			props.AnchorPoint = Vector2.new(0.5, 0)
			props.Parent = parent
			return new("Frame", props)
		end
		local head = part({ Position = UDim2.new(0.5, 0, 0, 52), Size = UDim2.fromOffset(64, 64) })
		new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = head })
		local torso = part({ Position = UDim2.new(0.5, 0, 0, 124), Size = UDim2.fromOffset(120, 170) })
		new("UICorner", { CornerRadius = UDim.new(0, 18), Parent = torso })
		part({ Position = UDim2.new(0.5, -82, 0, 132), Size = UDim2.fromOffset(30, 150), Rotation = 8 })
		part({ Position = UDim2.new(0.5, 82, 0, 132), Size = UDim2.fromOffset(30, 150), Rotation = -8 })
		part({ Position = UDim2.new(0.5, -28, 0, 300), Size = UDim2.fromOffset(40, 160) })
		part({ Position = UDim2.new(0.5, 28, 0, 300), Size = UDim2.fromOffset(40, 160) })
	end

	render = function()
		if not win.gui.Parent then
			return
		end
		local old = body:FindFirstChild("Cands", true)
		local keepY = if old and old:IsA("ScrollingFrame") then old.CanvasPosition.Y else 0
		body:ClearAllChildren()
		candKeepY = keepY
		local race = Races.list[player:GetAttribute("Race") or ""]
		local job = Jobs.list[player:GetAttribute("Job") or ""]
		win.setSub(string.format("%s · %s · Lv %d", race and race.name or "", job and job.name or "무직", player:GetAttribute("Level") or 1))
		-- 왼쪽: 몸 + 부위 칸
		local doll = new("Frame", { Size = UDim2.new(0, 580, 1, 0), BackgroundColor3 = C.WELL, BorderSizePixel = 0, ClipsDescendants = true, Parent = body })
		new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = doll })
		new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(44, 40, 34), Color3.fromRGB(14, 13, 15)), Rotation = 90, Parent = doll })
		silhouette(doll)
		local function slotTile(slot: string, side: string, i: number)
			local it = SmithClient.data.equipped[slot] and findItem(SmithClient.data.equipped[slot])
			local color = GearUI.color(it)
			local y = 18 + (i - 1) * (TILE + 40)
			local x = if side == "L" then 18 else 580 - 18 - TILE
			local tile = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(TILE, TILE), BackgroundColor3 = if it then C.SLOT else Color3.fromRGB(21, 20, 23), BorderSizePixel = 0, Parent = doll })
			new("UIStroke", { Color = if pickSlot == slot then C.GOLD else color, Thickness = if pickSlot == slot then 3 else 2, Parent = tile })
			GearUI.icon(tile, slot, color, 42)
			if it and (it.level or 0) > 0 then
				txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 1), Size = UDim2.fromOffset(40, 14), Text = "+" .. it.level, TextSize = 12, TextColor3 = C.GOLD, TextXAlignment = R, ZIndex = 4, Parent = tile })
			end
			local labX = if side == "L" then x + TILE + 10 else x - 10 - 170
			local align = if side == "L" then L else R
			txt({ Position = UDim2.fromOffset(labX, y + 14), Size = UDim2.fromOffset(170, 16), Text = Equipment.SLOT_NAMES[slot], TextSize = 12, TextColor3 = C.DIM, TextXAlignment = align, Parent = doll })
			txt({ Position = UDim2.fromOffset(labX, y + 32), Size = UDim2.fromOffset(170, 20), Text = if it then GearUI.name(it) else "비어 있음", TextSize = 14, TextColor3 = color, TextXAlignment = align, TextTruncate = Enum.TextTruncate.AtEnd, Parent = doll })
			local hit = new("TextButton", { Position = UDim2.fromOffset(math.min(x, labX), y), Size = UDim2.fromOffset(TILE + 180, TILE), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = doll })
			hit.Activated:Connect(function()
				pickSlot = if pickSlot == slot then nil else slot
				render()
			end)
		end
		for i, s in LEFT do
			slotTile(s, "L", i)
		end
		for i, s in RIGHT do
			slotTile(s, "R", i)
		end
		txt({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -10), Size = UDim2.new(1, 0, 0, 18), Text = "칸 테두리 색 = 소재 단계 · 칸을 누르면 그 부위 후보가 열립니다", TextSize = 12, TextColor3 = C.DIM, Parent = doll })
		-- 오른쪽
		local panel = UIKit.panel({ small = true, Position = UDim2.fromOffset(596, 0), Size = UDim2.new(1, -596, 1, 0), Parent = body })
		local inner = new("Frame", { Position = UDim2.fromOffset(14, 14), Size = UDim2.new(1, -28, 1, -28), BackgroundTransparency = 1, Parent = panel })
		if pickSlot then
			pickPanel(inner, pickSlot)
		else
			sumPanel(inner)
		end
	end

	table.insert(win.conns, SmithClient.changed:Connect(render))
	table.insert(win.conns, player:GetAttributeChangedSignal("Power"):Connect(render))
	render()
	win.show()
	Remotes.EquipAction:FireServer("sync")
	return win
end

return EquipWindow
