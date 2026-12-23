-- 장비 창 (12-04 컨펌 시안 A-1, 12-05 가운데를 내 캐릭터 3D로): 가운데 내 캐릭터 양옆으로 부위 아이콘 칸 8개(테두리 색 = 소재 단계),
-- 오른쪽은 합계 / 옵션 / 넘버스 탭. 칸을 누르면 오른쪽이 그 부위 후보(가방 속, 착용 중인 것과 비교)로 바뀐다.
-- 단축키 없음(메뉴 「장비」 버튼)
--   12-23 밤 사용자 그림: 창 왼쪽 책갈피 탭 「장비 ↔ 치장」(SideTabs). 장비 = 원래 창 그대로, 치장 = 모자 · 옷 · 등 + 「갑옷 숨기기」
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local TutorTag = require(script.Parent.TutorTag)
local CharPose = require(script.Parent.CharPose)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local Stats = require(ReplicatedStorage.Shared.Config.Stats)
local StatCalc = require(ReplicatedStorage.Shared.StatCalc)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Window = require(script.Parent.Window)
local SmithClient = require(script.Parent.SmithClient)
local IconAssets = require(ReplicatedStorage.Shared.Config.IconAssets)
local GearUI = require(script.Parent.GearUI)
local SideTabs = require(script.Parent.SideTabs)
local LookView = require(script.Parent.LookView)
local Looks = require(ReplicatedStorage.Shared.Config.Looks)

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
	Remotes.QuestEvent:FireServer("ui", "equip") -- 초보자 퀘스트(12-10)
	local win = Window.open({ name = "EquipWindow", title = "장비", W = 960, H = 620, camera = camera, onClose = onClose })
	local body = win.body
	local tab, pickSlot = "sum", nil
	local page = "gear" -- gear 장비 · look 치장
	local lookSlot, trying = "outfit", nil -- 치장에서 고른 칸 · 입어 보는 중인 것(아직 안 입음)
	local candKeepY = 0
	local render

	local function button(parent, pos: UDim2, size: UDim2, text: string, on: boolean, onClick, textSize: number?)
		local f = UIKit.panel({ small = true, Position = pos, Size = size, Parent = parent })
		if on then
			UIKit.wash(f, C.GOLD, 0.6, 1, 90).ZIndex = 0
		end
		txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = textSize or 14, TextColor3 = if on then C.GOLD else C.DIM, Parent = f })
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
		UIKit.hover(f, hit)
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
			-- 12-16 양손 자유 장착: 무기·방패 공격력·방어력은 드는 방식(두 손·쌍수·방패만…)이 반영된 값으로
			local okG, derived = pcall(StatCalc.derive, dataView())
			local g = if okG and derived then derived.gear else nil
			if g then
				s.atk, s.def = g.atk, g.def
				local desc = Equipment.gripDesc(g.grip, g.kind)
				if desc then
					local f = new("Frame", { LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Parent = list })
					txt({ Size = UDim2.fromScale(1, 1), Text = desc, TextSize = 14, TextColor3 = C.GOLD, TextXAlignment = L, TextWrapped = true, Parent = f })
				end
			end
			row(1, "공격력", "+" .. fmt(s.atk))
			row(2, "방어력", "+" .. fmt(s.def))
			row(3, "체력", "+" .. fmt(s.hp))
			row(4, "이동 속도", (if s.move >= 0 then "+" else "−") .. fmt(math.abs(s.move) * 100) .. "%", if s.move < 0 then GearUI.BAD elseif s.move > 0 then GearUI.GOOD else nil)
			row(5, "회피", "+" .. fmt(s.dodge * 100) .. "%")
			row(6, "막기", fmt(s.block * 100) .. "%")
			local il = 0
			for _, it in items do
				il += Equipment.itemLevel(it)
			end
			row(7, "아이템 레벨 합", tostring(il))
			row(8, "종합 전투 지수", tostring(player:GetAttribute("Power") or 0), C.GOLD)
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
		local isHand = slot == "weapon" or slot == "shield" -- 12-16 양손 자유 장착: 손 칸에는 무기·방패 둘 다
		txt({ Size = UDim2.new(1, 0, 0, 22), Text = (Equipment.HAND_NAMES[slot] or Equipment.SLOT_NAMES[slot]) .. " 칸 · 지금 " .. (if cur then GearUI.name(cur) else "비어 있음"), TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = parent })
		local job = player:GetAttribute("Job") or ""
		-- 손 칸: 그 손에 들었을 때의 실제 합계(드는 방식 반영 — 두 손 +35%가 사라지거나 쌍수가 되는 것까지)로 비교한다. 서버 정리(Equipment.hands)를 그대로 흉내
		local function gearIf(it)
			local eq = table.clone(SmithClient.data.equipped)
			if it then
				local other = if slot == "weapon" then "shield" else "weapon"
				if eq[other] == it.uid then
					eq[other] = nil
				end
				eq[slot] = it.uid
				local r, l = Equipment.hands(job, eq.weapon and findItem(eq.weapon), eq.shield and findItem(eq.shield), slot)
				eq.weapon, eq.shield = r and r.uid or nil, l and l.uid or nil
			end
			local ok, st = pcall(StatCalc.derive, { equipment = SmithClient.data.equipment, equipped = eq, job = job })
			return if ok and st then st.gear else nil
		end
		local gear0 = if isHand then gearIf(nil) else nil
		local cands = {}
		for _, it in SmithClient.data.equipment do
			local fits = if isHand then (it.slot == "weapon" or it.slot == "shield") else it.slot == slot
			local otherUid = if isHand then SmithClient.data.equipped[if slot == "weapon" then "shield" else "weapon"] else nil -- 다른 손에 이미 든 것은 후보에서 뺀다
			if fits and (not cur or it.uid ~= cur.uid) and it.uid ~= otherUid then
				local ok = if isHand then Equipment.canHold(job, slot, it) else true
				local a, b = Equipment.statsOf(it), if cur then Equipment.statsOf(cur) else nil
				local key = if it.slot == "weapon" then "atk" elseif it.slot == "ring" then nil else "def"
				local delta = if key then a[key] - (if b then b[key] else 0) else 0
				local note = nil
				local gear1 = if isHand and ok and gear0 then gearIf(it) else nil
				if gear0 and gear1 and key then
					delta = gear1[key] - gear0[key]
					local okey = if key == "atk" then "def" else "atk" -- 다른 쪽도 바뀌면 같이 알려 준다(방패를 들면 두 손 공격력이 빠지는 것 등)
					local od = gear1[okey] - gear0[okey]
					local parts = {}
					local sp = (gear1.speed / math.max(0.01, gear0.speed) - 1) * 100 -- 공격 간격(작을수록 빠름) — 쌍수는 한 방이 약해지는 대신 빨라진다
					if math.abs(sp) >= 1 then
						table.insert(parts, "간격 " .. (if sp < 0 then "−" else "+") .. fmt(math.abs(sp)) .. "%")
					end
					if math.abs(od) >= 0.5 then
						table.insert(parts, (if okey == "atk" then "공 " else "방 ") .. (if od >= 0 then "▲" else "▼") .. fmt(math.abs(od)))
					end
					if #parts > 0 then
						note = table.concat(parts, " · ")
					end
				end
				table.insert(cands, { it = it, ok = ok, delta = delta, key = key, note = note })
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
			Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 1, -86), BackgroundTransparency = 1, BorderSizePixel = 0,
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
			txt({ Position = UDim2.fromOffset(10, 0), Size = UDim2.new(if isHand then 0.5 else 0.66, -10, 1, 0), Text = GearUI.name(c.it), TextSize = 14, TextColor3 = GearUI.color(c.it), TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = cell })
			local dText = if not c.ok then (if isHand and Equipment.jobCanHold(job, c.it) then "이 손 불가" else "직업 불가") elseif not c.key then "" else (if c.note then c.note .. " · " else "") .. (if isHand then (if c.key == "atk" then "공 " else "방 ") else "") .. (if c.delta >= 0 then "▲" else "▼") .. fmt(math.abs(c.delta))
			txt({ Position = UDim2.fromScale(if isHand then 0.5 else 0.66, 0), Size = UDim2.new(if isHand then 0.5 else 0.34, -10, 1, 0), Text = dText, TextSize = 13, TextColor3 = if not c.ok then C.DIM elseif c.delta >= 0 then GearUI.GOOD else GearUI.BAD, TextXAlignment = R, Parent = cell })
			if c.ok then
				local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
				UIKit.hover(cell, hit)
				hit.Activated:Connect(function()
					Remotes.EquipAction:FireServer("equip", c.it.uid, if isHand then slot else nil)
				end)
				TutorTag.set(cell, "equip_cand_" .. c.it.uid)
			end
		end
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

	-- 가운데: 내 캐릭터(12-05). 지금 모습을 복제해 뷰포트에 세운다. 정면 고정(12-10 사용자) — 끌면 돌려 볼 수 있고, 놓으면 다시 정면으로.
	local yaw, dragging, lastX = 0, false, 0
	local spinConn = nil
	local function charView(parent)
		local holder = new("Frame", { Name = "CharView", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0, 300, 1, 0), BackgroundTransparency = 1, Parent = parent })
		-- 발밑 빛 웅덩이
		local pool = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -58), Size = UDim2.fromOffset(240, 46), BackgroundColor3 = C.GOLD, BackgroundTransparency = 0.55, BorderSizePixel = 0, Parent = holder })
		new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = pool })
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.3), NumberSequenceKeypoint.new(1, 1) }), Parent = pool })
		-- 뒤쪽 은은한 빛기둥(옆은 부드럽게, 위로 갈수록 사라짐)
		local beamGroup = new("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -58), Size = UDim2.new(0, 220, 1, -40), BackgroundTransparency = 1, Parent = holder })
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.75, 0.35), NumberSequenceKeypoint.new(1, 0) }), Parent = beamGroup })
		local beam = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.GOLD, BackgroundTransparency = 0.8, BorderSizePixel = 0, Parent = beamGroup })
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = beam })
		local vp = new("ViewportFrame", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(175, 165, 150), LightColor = Color3.fromRGB(255, 230, 190),
			LightDirection = Vector3.new(-0.6, -0.8, -0.5), ZIndex = 2, Parent = holder,
		})
		local wm = new("WorldModel", { Parent = vp })
		local model
		if page == "look" then -- 입어 보는 중이거나 갑옷을 숨겼으면 갑옷 없이
			model = LookView.model(if trying then { [lookSlot] = trying } else nil, trying ~= nil or player:GetAttribute("HideArmor") == true, true)
		else
			model = LookView.model(nil, false)
		end
		if not model then
			return
		end
		model.Parent = wm
		-- 언제 열어도 같은 자세: 똑바로 선 채 앞모습이 카메라(−Z 쪽)를 본다(CharPose)
		CharPose.rest(model)
		local center, height = CharPose.bodyBox(model)
		local base = CFrame.new(center)
		local pivot0 = model:GetPivot()
		local cam = new("Camera", { FieldOfView = 30, Parent = vp })
		vp.CurrentCamera = cam
		local dist = height / 2 / math.tan(math.rad(15)) * 1.78 -- 무기 길이와 상관없이 늘 같은 크기
		cam.CFrame = CFrame.lookAt(base.Position + Vector3.new(0, height * 0.135, -dist), base.Position + Vector3.new(0, height * 0.135, 0))
		local function apply()
			model:PivotTo(base * CFrame.Angles(0, math.rad(yaw), 0) * base:Inverse() * pivot0)
		end
		apply()
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 3, Parent = holder })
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
				yaw = (yaw + 180) % 360 - 180 -- 가까운 쪽으로 정면 복귀
			end
		end)
		if spinConn then
			spinConn:Disconnect()
		end
		spinConn = game:GetService("RunService").RenderStepped:Connect(function(dt)
			if not holder.Parent then
				return
			end
			if not dragging and math.abs(yaw) > 0.05 then
				yaw += (0 - yaw) * math.min(1, dt * 8)
				apply()
			end
		end)
		table.insert(win.conns, spinConn)
	end

	-- 치장: 왼쪽 칸 셋(모자·옷·등) + 가운데 내 캐릭터 + 아래 「갑옷 숨기기」 · 오른쪽 그 칸에 가진 것
	local function lookPage()
		win.setSub("")
		local hidden = player:GetAttribute("HideArmor") == true
		local doll = new("Frame", { Size = UDim2.new(0, 580, 1, 0), BackgroundColor3 = C.WELL, BorderSizePixel = 0, ClipsDescendants = true, Parent = body })
		new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = doll })
		new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(44, 40, 34), Color3.fromRGB(14, 13, 15)), Rotation = 90, Parent = doll })
		charView(doll)
		for i, slot in Looks.SLOTS do
			local worn = Looks.worn(player, slot)
			local on = slot == lookSlot
			local y = 18 + (i - 1) * (TILE + 40)
			local tile = new("Frame", { Position = UDim2.fromOffset(18, y), Size = UDim2.fromOffset(TILE, TILE), BackgroundColor3 = if worn then C.SLOT else Color3.fromRGB(21, 20, 23), BorderSizePixel = 0, Parent = doll })
			new("UIStroke", { Color = if on then C.GOLD elseif worn then C.BRACKET else Color3.fromRGB(110, 104, 94), Thickness = if on then 3 else 2, Parent = tile })
			if worn then
				LookView.thumb(tile, worn, 2)
			else
				LookView.empty(tile, slot)
			end
			txt({ Position = UDim2.fromOffset(18 + TILE + 10, y + 14), Size = UDim2.fromOffset(170, 16), Text = Looks.SLOT_NAMES[slot], TextSize = 12, TextColor3 = C.DIM, TextXAlignment = L, ZIndex = 4, Parent = doll })
			txt({ Position = UDim2.fromOffset(18 + TILE + 10, y + 32), Size = UDim2.fromOffset(170, 20), Text = if worn then Looks.list[worn].name else "비어 있음", TextSize = 14, TextColor3 = if worn then C.TEXT else C.DIM, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = doll })
			local hit = new("TextButton", { Position = UDim2.fromOffset(18, y), Size = UDim2.fromOffset(TILE + 180, TILE), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = doll })
			hit.Activated:Connect(function()
				lookSlot, trying = slot, nil
				render()
			end)
		end
		button(doll, UDim2.new(0.5, -75, 1, -48), UDim2.fromOffset(150, 34), "갑옷 숨기기", hidden, function()
			Remotes.LookAction:FireServer("hide", not hidden)
		end, 15).ZIndex = 5

		local worn = Looks.worn(player, lookSlot)
		local pick = trying or worn
		local owned = Looks.owned(player, lookSlot)
		local panel = UIKit.panel({ small = true, Position = UDim2.fromOffset(596, 0), Size = UDim2.new(1, -596, 1, 0), Parent = body })
		local inner = new("Frame", { Position = UDim2.fromOffset(14, 14), Size = UDim2.new(1, -28, 1, -28), BackgroundTransparency = 1, Parent = panel })
		txt({ Size = UDim2.new(1, 0, 0, 18), Text = Looks.SLOT_NAMES[lookSlot], TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = inner })
		txt({ Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 0, 30), Text = if pick then Looks.list[pick].name else "비어 있음", TextSize = 21, TextColor3 = if pick then C.GOLD else C.DIM, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = inner })
		local grid = new("ScrollingFrame", { Name = "Looks", Position = UDim2.fromOffset(-2, 58), Size = UDim2.new(1, 8, 1, -114), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = inner })
		new("UIGridLayout", { CellSize = UDim2.fromOffset(90, 108), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
		new("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2), Parent = grid })
		for i = 1, math.max(9, math.ceil(#owned / 3) * 3) do
			local id = owned[i]
			local on = id ~= nil and id == pick
			local cell = new("Frame", { LayoutOrder = i, BackgroundColor3 = if id then C.SLOT else Color3.fromRGB(21, 20, 23), BorderSizePixel = 0, Parent = grid })
			new("UIStroke", { Color = if on then C.GOLD else Color3.fromRGB(58, 53, 44), Thickness = if on then 2 else 1, Parent = cell })
			if id then
				LookView.thumb(cell, id, 2)
				if id == worn then
					txt({ Position = UDim2.fromOffset(4, 1), Size = UDim2.fromOffset(14, 14), Text = "E", TextSize = 11, TextColor3 = GearUI.GOOD, TextXAlignment = L, ZIndex = 4, Parent = cell }) -- 가방의 착용 표시와 같음
				end
				local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
				UIKit.hover(cell, hit)
				hit.Activated:Connect(function()
					trying = if id == worn then nil else id
					render()
				end)
			end
		end
		if pick then
			local basic = pick == worn and pick == Looks.DEFAULT -- 기본 옷은 벗을 수 없다
			button(inner, UDim2.new(0, 0, 1, -46), UDim2.new(1, 0, 0, 46), if basic then "입고 있음" elseif pick == worn then "벗기" else "입기", pick ~= worn, function()
				if pick ~= worn then
					Remotes.LookAction:FireServer("wear", pick)
				elseif not basic then
					Remotes.LookAction:FireServer("off", lookSlot)
				end
			end, 18)
		end
	end

	render = function()
		if not win.gui.Parent then
			return
		end
		if page == "look" then
			body:ClearAllChildren()
			lookPage()
			return
		end
		local old = body:FindFirstChild("Cands", true)
		local keepY = if old and old:IsA("ScrollingFrame") then old.CanvasPosition.Y else 0
		body:ClearAllChildren()
		candKeepY = keepY
		local race = Races.list[player:GetAttribute("Race") or ""]
		local job = Jobs.list[player:GetAttribute("Job") or ""]
		local _, _, grip = StatCalc.hands(dataView()) -- 12-16 양손 자유 장착: 지금 드는 방식(두 손·쌍수·무기 + 방패·방패…)
		local gripName = Equipment.GRIP_NAMES[grip]
		win.setSub(string.format("%s · %s · Lv %d%s", race and race.name or "", job and job.name or "무직", player:GetAttribute("Level") or 1, if gripName then " · " .. gripName else ""))
		-- 왼쪽: 몸 + 부위 칸
		local doll = new("Frame", { Size = UDim2.new(0, 580, 1, 0), BackgroundColor3 = C.WELL, BorderSizePixel = 0, ClipsDescendants = true, Parent = body })
		new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = doll })
		new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(44, 40, 34), Color3.fromRGB(14, 13, 15)), Rotation = 90, Parent = doll })
		charView(doll)
		local function slotTile(slot: string, side: string, i: number)
			local it = SmithClient.data.equipped[slot] and findItem(SmithClient.data.equipped[slot])
			local color = GearUI.color(it)
			local y = 18 + (i - 1) * (TILE + 40)
			local x = if side == "L" then 18 else 580 - 18 - TILE
			local tile = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(TILE, TILE), BackgroundColor3 = if it then C.SLOT else Color3.fromRGB(21, 20, 23), BorderSizePixel = 0, Parent = doll })
			new("UIStroke", { Color = if pickSlot == slot then C.GOLD else color, Thickness = if pickSlot == slot then 3 else 2, Parent = tile })
			local sil = (not it) and IconAssets.slotEmpty[slot]
			if sil then -- 12-18 밤 사용자 시안 C: 안 낀 칸은 그 부위 모양을 옅은 실루엣 + 테두리로
				new("ImageLabel", {
					Name = "EmptySil", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.9),
					BackgroundTransparency = 1, Image = sil, ImageColor3 = Color3.fromRGB(214, 206, 190), ImageTransparency = 0.72, ScaleType = Enum.ScaleType.Fit, ZIndex = 2, Parent = tile,
				})
			else
				GearUI.itemArt(tile, it, if it then it.slot else slot, color, 42) -- 손 칸엔 무기·방패 어느 쪽이든 들어가므로 든 것의 그림으로(12-18 밤: 무기·방패는 3D 모델 그림)
			end
			if it then
				GearUI.levelLabel(tile, it.level, TILE, 6) -- 12-18 밤: 오른쪽 아래 +N, 강마다 숫자 색
			end
			local labX = if side == "L" then x + TILE + 10 else x - 10 - 170
			local align = if side == "L" then L else R
			txt({ Position = UDim2.fromOffset(labX, y + 14), Size = UDim2.fromOffset(170, 16), Text = Equipment.HAND_NAMES[slot] or Equipment.SLOT_NAMES[slot], TextSize = 12, TextColor3 = C.DIM, TextXAlignment = align, ZIndex = 4, Parent = doll })
			txt({ Position = UDim2.fromOffset(labX, y + 32), Size = UDim2.fromOffset(170, 20), Text = if it then GearUI.name(it) else "비어 있음", TextSize = 14, TextColor3 = color, TextXAlignment = align, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = doll })
			local hit = new("TextButton", { Position = UDim2.fromOffset(math.min(x, labX), y), Size = UDim2.fromOffset(TILE + 180, TILE), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = doll })
			hit.Activated:Connect(function()
				pickSlot = if pickSlot == slot then nil else slot
				render()
			end)
			if pickSlot ~= slot then
				TutorTag.set(hit, "equip_slot_" .. slot)
			end
		end
		for i, s in LEFT do
			slotTile(s, "L", i)
		end
		for i, s in RIGHT do
			slotTile(s, "R", i)
		end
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
	SideTabs.attach(win, { { id = "gear", text = "장비" }, { id = "look", text = "치장" } }, page, function(id)
		page, pickSlot, trying = id, nil, nil
		win.setTitle(if id == "look" then "치장" else "장비")
		render()
	end)
	for _, a in { "Looks", "Look_outfit", "Look_hat", "Look_back", "HideArmor" } do
		table.insert(win.conns, player:GetAttributeChangedSignal(a):Connect(function()
			trying = nil
			render()
		end))
	end
	-- 서버가 갑옷·모자·등 장식을 새로 붙이면 가운데 모습도 다시
	local char = player.Character
	if char then
		table.insert(win.conns, char.ChildAdded:Connect(function(c)
			if c.Name == "ArmorGear" then
				task.defer(render)
			end
		end))
	end
	render()
	win.show()
	Remotes.EquipAction:FireServer("sync")
	return win
end

return EquipWindow
