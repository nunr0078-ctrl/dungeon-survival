-- 스킬 창(12-02 컨펌 시안 B): 왼쪽 목록(직업 / 정수 탭, 배운 것 위·안 배운 것 아래), 오른쪽 자세히,
-- 아래 스킬 바 6칸. 스킬을 고르고 「스킬 바에 넣기」 → 원하는 칸을 누르면 끼운다(폰에서도 되게 누르는 방식).
-- 배우기는 해금 레벨 없이 배울 칸(LearnLeft)으로, 랭크는 스킬 포인트로. 단축키 없음.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local TutorTag = require(script.Parent.TutorTag)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Essences = require(ReplicatedStorage.Shared.Config.Essences)
local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Window = require(script.Parent.Window)
local SkillIcon = require(script.Parent.SkillIcon)
local SmithClient = require(script.Parent.SmithClient)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local RaceEnh = require(ReplicatedStorage.Shared.Config.RaceEnh)

local new = UIKit.new
local C = UIKit.C
local L, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local MAX_RANK = Progression.SKILL_MAX_RANK

local SkillWindow = {}

local function txt(props)
	return UIKit.outline(UIKit.text(props))
end

local function skillRanks(player: Player): { [string]: number }
	local t = {}
	for part in string.gmatch(player:GetAttribute("Skills") or "", "[^,]+") do
		local id, rank = part:match("^([%w_]+):(%d+)$")
		if id then
			t[id] = tonumber(rank)
		end
	end
	return t
end

local function essenceActives(player: Player)
	local list = {}
	for part in string.gmatch(player:GetAttribute("Essences") or "", "[^,]+") do
		local id, color = part:match("^(%w+):(%d+)$")
		if id and Essences.list[id] then
			for _, aid in Essences.activesOf(id, tonumber(color) or 1) do
				table.insert(list, { id = aid, def = Essences.actives[aid], from = Essences.list[id].name })
			end
		end
	end
	return list
end

-- 랭크 점(◆ 5개)
local function pips(parent: Instance, pos: UDim2, rank: number)
	local holder = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = pos, Size = UDim2.fromOffset(MAX_RANK * 14, 12), BackgroundTransparency = 1, Parent = parent })
	for i = 1, MAX_RANK do
		local d = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((i - 1) * 14 + 6, 6), Size = UDim2.fromOffset(8, 8), Rotation = 45,
			BackgroundColor3 = C.GOLD, BackgroundTransparency = if i <= rank then 0 else 1, BorderSizePixel = 0, Parent = holder,
		})
		new("UIStroke", { Color = C.GOLD, Thickness = 1, Transparency = 0.15, Parent = d })
	end
	return holder
end

function SkillWindow.open(camera, onClose)
	local player = Players.LocalPlayer
	local win = Window.open({ name = "SkillWindow", title = "스킬", W = 960, H = 640, camera = camera, onClose = onClose })
	local body = win.body
	local left = new("Frame", { Size = UDim2.new(0, 290, 1, -118), BackgroundTransparency = 1, Parent = body })
	local right = new("Frame", { Position = UDim2.fromOffset(312, 0), Size = UDim2.new(1, -312, 1, -118), BackgroundTransparency = 1, Parent = body })
	-- 12-16 밤 사용자: 튜토리얼 「스킬 배우기」는 목록 + 설명을 통째로 밝힌다(여러 개 눌러 보고 고르게 — 배우기 버튼으로 몰지 않음)
	local learnArea = new("Frame", { Size = UDim2.new(1, 0, 1, -118), BackgroundTransparency = 1, Active = false, Parent = body })
	local bar = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 100), BackgroundTransparency = 1, Parent = body })

	local tab = "job" -- "job" | "essence" | "gear"(착용한 넘버스 사용 효과, 12-04)
	local selected = nil -- 고른 스킬 id
	local userPicked = false -- 12-16 튜토리얼: 사용자가 목록에서 직접 골랐는지(처음 열 때 맨 위가 저절로 골라진 건 아님)
	local assigning = false -- 「스킬 바에 넣기」를 누른 뒤 칸을 고르는 중
	local render

	local function jobSkills()
		local job = Jobs.list[player:GetAttribute("Job") or ""]
		return job and job.skills or {}
	end

	local function findDef(id: string)
		local job = player:GetAttribute("Job") or ""
		local s = Jobs.getSkill(job, id)
		if s then
			return s, "job"
		end
		local e = Essences.getActive(id)
		if e then
			return e, "essence"
		end
		local ns = Equipment.numbersSkill(id)
		if ns then
			return ns, "gear"
		end
		local ra = RaceEnh.getActive(id)
		if ra then
			return ra, "race"
		end
		return nil, nil
	end

	local function barIndexOf(id: string): number?
		for i = 1, Progression.SKILL_BAR_SLOTS do
			if (player:GetAttribute("Slot" .. i) or "") == id then
				return i
			end
		end
		return nil
	end

	local function setSub()
		local job = Jobs.list[player:GetAttribute("Job") or ""]
		local nextLv = player:GetAttribute("NextLearnLevel") or 0
		local learn = player:GetAttribute("LearnLeft") or 0
		local learnText = if learn > 0 then string.format('배울 칸 <font color="#96C878">%d</font>', learn)
			elseif nextLv > 0 then string.format("다음 배울 칸 Lv %d", nextLv) else "배울 칸 없음"
		win.setSub(string.format('%s · Lv %d    %s    <font color="#D6B46C">포인트 %d</font>',
			job and job.name or "무직", player:GetAttribute("Level") or 1, learnText, player:GetAttribute("SkillPoints") or 0))
	end

	-- 왼쪽 목록
	-- 목록 스크롤 위치(탭마다). 누를 때마다 목록을 다시 그려서 맨 위로 올라가던 것 → 그리기 전 위치를 기억했다가 되돌린다(12-03)
	local scrollY = { job = 0, essence = 0, gear = 0, race = 0 }
	local function renderList(ranks)
		local old = left:FindFirstChild("List")
		if old and old:IsA("ScrollingFrame") and old:GetAttribute("Tab") then
			scrollY[old:GetAttribute("Tab")] = old.CanvasPosition.Y
		end
		left:ClearAllChildren()
		-- 탭
		for i, t in { { "job", "직업" }, { "essence", "정수" }, { "gear", "장비" }, { "race", "종족" } } do
			local on = tab == t[1]
			local cell = UIKit.panel({ small = true, Position = UDim2.fromOffset((i - 1) * 72, 0), Size = UDim2.fromOffset(66, 34), Parent = left })
			if on then
				UIKit.wash(cell, C.GOLD, 0.6, 1, 90).ZIndex = 0
			end
			txt({ Size = UDim2.fromScale(1, 1), Text = t[2], TextSize = 18, TextColor3 = if on then C.GOLD else C.DIM, Parent = cell })
			local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
			UIKit.hover(cell, hit)
			hit.Activated:Connect(function()
				if tab ~= t[1] then
					tab = t[1]
					selected = nil
					assigning = false
					render()
				end
			end)
		end

		local scroll = new("ScrollingFrame", {
			Name = "List",
			Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 1, -46), BackgroundTransparency = 1, BorderSizePixel = 0,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4,
			ScrollBarImageColor3 = C.GOLD, ScrollBarImageTransparency = 0.3, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = left,
		})
		new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
		new("UIPadding", { PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), Parent = scroll })
		scroll:SetAttribute("Tab", tab)
		local keepY = scrollY[tab] or 0
		if keepY > 0 then
			-- 칸을 다 채운 뒤(캔버스 크기가 정해진 뒤)에 되돌린다
			task.defer(function()
				if scroll.Parent then
					scroll.CanvasPosition = Vector2.new(0, keepY)
				end
			end)
		end

		local rows = {}
		if tab == "job" then
			local learnLeft = player:GetAttribute("LearnLeft") or 0
			for i, s in jobSkills() do
				local rank = ranks[s.id] or 0
				table.insert(rows, { id = s.id, name = s.name, passive = s.kind == "passive", rank = rank, order = (if rank > 0 then 0 else 100) + i, canLearn = rank == 0 and learnLeft > 0 })
			end
		elseif tab == "essence" then
			for i, a in essenceActives(player) do
				table.insert(rows, { id = a.id, name = a.def.name, essence = a.from, order = i })
			end
		elseif tab == "race" then -- 종족 강화로 연 종족 액티브(12-10)
			local race = player:GetAttribute("Race") or ""
			local stage = player:GetAttribute("RaceEnhStage") or 0
			for id, a in RaceEnh.actives do
				if a.race == race and stage >= a.stage then
					table.insert(rows, { id = id, name = a.name, essence = (RaceEnh.of(race) or {}).name or "", order = a.stage })
				end
			end
		else -- 착용한 넘버스 중 사용 효과가 있는 것
			local eq = SmithClient.data.equipped or {}
			for _, it in SmithClient.data.equipment or {} do
				local ns = it.numbers and Equipment.numbersSkill("N_" .. it.numbers)
				local worn = false
				for _, u in eq do
					worn = worn or u == it.uid
				end
				if ns and worn then
					table.insert(rows, { id = ns.id, name = ns.name, essence = "No." .. it.numbers, order = it.numbers })
				end
			end
		end
		table.sort(rows, function(a, b)
			return a.order < b.order
		end)
		if not selected and rows[1] then
			selected = rows[1].id
		end
		if #rows == 0 then
			txt({ Size = UDim2.new(1, 0, 0, 60), Text = if tab == "gear" then "착용한 넘버스의 사용 효과가 여기에 나온다" elseif tab == "race" then "종족 강화로 얻은 종족 스킬이 여기에 나온다" else "흡수한 정수의 스킬이 여기에 나온다", TextSize = 16, TextColor3 = C.DIM, TextWrapped = true, Parent = scroll })
		end
		for i, r in rows do
			local on = r.id == selected
			local cell = UIKit.panel({ small = true, Size = UDim2.new(1, 0, 0, 46), LayoutOrder = i, Parent = scroll })
			local dim = tab == "job" and r.rank == 0
			if dim then
				cell.BackgroundTransparency = 0.35
			end
			Window.select(cell, on)
			SkillIcon.create(cell, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), size = 32 }).set(findDef(r.id), dim)
			local nameLbl = txt({
				Position = UDim2.fromOffset(48, 0), Size = UDim2.new(0, 10, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = r.name, TextSize = 18,
				TextColor3 = if on then C.GOLD elseif dim then C.DIM else C.TEXT, TextXAlignment = L, Parent = cell,
			})
			if r.passive then
				local tag = txt({ Position = UDim2.fromOffset(48, 0), Size = UDim2.new(0, 50, 1, 0), Text = "패시브", TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = cell })
				local function place()
					tag.Position = UDim2.fromOffset(48 + nameLbl.TextBounds.X + 8, 1)
				end
				task.defer(place)
				nameLbl:GetPropertyChangedSignal("TextBounds"):Connect(place)
			end
			if tab == "job" then
				if r.rank > 0 then
					pips(cell, UDim2.new(1, -10, 0.5, 0), r.rank)
				elseif r.canLearn then
					txt({ Size = UDim2.new(1, -12, 1, 0), Text = "배우기", TextSize = 15, TextColor3 = C.GOOD, TextXAlignment = R, Parent = cell })
				end
			else
				txt({ Size = UDim2.new(1, -12, 1, 0), Text = r.essence, TextSize = 13, TextColor3 = C.DIM, TextXAlignment = R, Parent = cell })
			end
			local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
			UIKit.hover(cell, hit)
			hit.Activated:Connect(function()
				selected = r.id
				userPicked = true
				assigning = false
				render()
			end)
			if tab == "job" and not r.passive then -- 튜토리얼 안내: 배울 수 있는 스킬은 목록 통째로(아무거나 고르게, 12-16 밤 사용자) · 배웠는데 바에 없는 스킬
				if r.rank == 0 and r.canLearn then
					TutorTag.set(learnArea, "skill_list")
				elseif r.rank > 0 and not barIndexOf(r.id) and not on then
					TutorTag.set(cell, "skill_row_offbar")
				end
			end
		end
	end

	-- 오른쪽 자세히
	local function button(parent, pos: UDim2, w: number, text: string, primary: boolean, enabled: boolean, onClick)
		local f = UIKit.panel({ small = true, Position = pos, Size = UDim2.fromOffset(w, 44), Parent = parent })
		if primary and enabled then
			UIKit.wash(f, C.GOLD, 0.55, 1, 90).ZIndex = 0
			local ring = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = f })
			new("UIStroke", { Color = C.GOLD, Thickness = 1.5, Transparency = 0.1, Parent = ring })
		end
		if not enabled then
			f.BackgroundTransparency = 0.35
		end
		local t = txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = 18, TextColor3 = if not enabled then C.DIM elseif primary then C.GOLD else C.TEXT, Parent = f })
		t.RichText = true
		if enabled then
			local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
			UIKit.hover(f, hit)
			hit.Activated:Connect(onClick)
		end
		return f
	end

	local function renderDetail(ranks)
		right:ClearAllChildren()
		local def, kind = nil, nil
		if selected then
			def, kind = findDef(selected)
		end
		if not def then
			txt({ Position = UDim2.fromOffset(0, 140), Size = UDim2.new(1, 0, 0, 30), Text = "스킬을 고르세요", TextSize = 22, TextColor3 = C.DIM, Parent = right })
			return
		end
		local rank = if kind == "job" then ranks[selected] or 0 else 1
		local passive = def.kind == "passive"
		SkillIcon.create(right, { AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(4, 4), size = 52 }).set(def)
		txt({ Position = UDim2.fromOffset(68, 0), Size = UDim2.new(1, -72, 0, 34), Text = def.name, TextSize = 28, TextColor3 = C.GOLD, TextXAlignment = L, Parent = right })
		local meta = {}
		table.insert(meta, if kind == "essence" then "정수 액티브" elseif kind == "gear" then "넘버스 사용 효과" elseif kind == "race" then "종족 액티브" elseif passive then "패시브" else "액티브")
		if kind == "job" then
			table.insert(meta, if rank > 0 then string.format("랭크 %d / %d", rank, MAX_RANK) else "아직 안 배움")
		end
		if not passive then
			table.insert(meta, string.format("쿨 %s초", tostring(def.cd)))
			if (def.cost or 0) > 0 then -- 넘버스 사용 효과는 영혼력을 쓰지 않는다
				table.insert(meta, string.format("영혼력 %s", tostring(def.cost)))
			end
		end
		txt({ Position = UDim2.fromOffset(68, 36), Size = UDim2.new(1, -72, 0, 22), Text = table.concat(meta, " · "), TextSize = 17, TextColor3 = C.DIM, TextXAlignment = L, Parent = right })
		Window.goldLine(right, UDim2.fromOffset(0, 70), UDim.new(1, 0))
		txt({
			Position = UDim2.fromOffset(4, 82), Size = UDim2.new(1, -8, 0, 54), Text = def.desc, TextSize = 20, TextXAlignment = L,
			TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Parent = right,
		})
		local y = 140
		if kind == "job" and not passive and def.dmg then
			local now = 1 + Combat.RANK_DAMAGE_PER_RANK * (math.max(rank, 1) - 1)
			local line = if rank >= MAX_RANK then string.format("랭크 피해 +%d%% (최대)", math.floor((now - 1) * 100 + 0.5))
				else string.format('랭크 피해 +%d%%  →  다음 랭크 <font color="#96C878">+%d%%</font>', math.floor((now - 1) * 100 + 0.5), math.floor((now - 1 + Combat.RANK_DAMAGE_PER_RANK) * 100 + 0.5))
			local l = txt({ Position = UDim2.fromOffset(4, y), Size = UDim2.new(1, -8, 0, 24), Text = line, TextSize = 17, TextColor3 = C.DIM, TextXAlignment = L, Parent = right })
			l.RichText = true
			y += 34
		end
		if kind == "job" and def.awaken then
			local aw = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 52), Parent = right })
			if rank >= MAX_RANK then
				UIKit.wash(aw, C.GOLD, 0.6, 1).ZIndex = 0
			end
			local t = txt({
				Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -28, 1, 0), TextSize = 17, TextXAlignment = L, TextWrapped = true, Parent = aw,
				Text = string.format('<font color="#D6B46C">%s</font>   %s', if rank >= MAX_RANK then "각성됨" else "5랭크 각성", def.awaken),
				TextColor3 = if rank >= MAX_RANK then C.TEXT else C.DIM,
			})
			t.RichText = true
			y += 64
		end

		-- 버튼
		local by = math.max(y + 8, 268)
		if kind == "job" then
			if rank == 0 then
				local can = (player:GetAttribute("LearnLeft") or 0) > 0
				local nextLv = player:GetAttribute("NextLearnLevel") or 0
				-- 12-16 튜토리얼 「스킬 배우기」: 첫 스킬은 바에 넣어 써 봐야 해서 액티브만(서버도 막음)
				local tutStep = Quests.beginner.steps[player:GetAttribute("BeginnerStep") or 0]
				local tutPassive = passive and can and tutStep ~= nil and tutStep.id == "learn"
				if tutPassive then
					can = false
				end
				local lb = button(right, UDim2.fromOffset(0, by), 230, if tutPassive then "첫 스킬은 액티브로" elseif can then "배우기" elseif nextLv > 0 then string.format("Lv %d에 배울 칸", nextLv) else "배울 칸 없음", true, can, function()
					Remotes.SkillAction:FireServer("learn", selected)
				end)
				-- (12-16 밤) 「배우기」 버튼만 따로 가리키지 않는다 — 목록·설명 전체를 밝힌 채로 둔다
			elseif rank < MAX_RANK then
				local pts = player:GetAttribute("SkillPoints") or 0
				button(right, UDim2.fromOffset(0, by), 230, if pts > 0 then '랭크 올리기 <font size="14" color="#A09A8E">(1포인트)</font>' else "포인트 없음", true, pts > 0, function()
					Remotes.SkillAction:FireServer("rankup", selected)
				end)
			else
				button(right, UDim2.fromOffset(0, by), 230, "최대 랭크", true, false, function() end)
			end
		end
		if not passive and (kind == "essence" or kind == "gear" or kind == "race" or rank > 0) then
			local onBar = barIndexOf(selected)
			local bx = if kind == "job" then 242 else 0
			if onBar then
				button(right, UDim2.fromOffset(bx, by), 210, "스킬 바에서 빼기", false, true, function()
					Remotes.SetSkillSlot:FireServer(onBar, "")
				end)
			else
				local tb = button(right, UDim2.fromOffset(bx, by), 210, if assigning then "칸을 누르세요" else "스킬 바에 넣기", false, true, function()
					assigning = not assigning
					render()
				end)
				if not assigning then
					TutorTag.set(tb, "skill_tobar")
				end
			end
		end
	end

	-- 아래 스킬 바
	local function renderBar()
		bar:ClearAllChildren()
		Window.goldLine(bar, UDim2.fromOffset(0, 0), UDim.new(1, 0))
		txt({ Position = UDim2.fromOffset(0, 14), Size = UDim2.fromOffset(90, 76), Text = "스킬 바", TextSize = 18, TextColor3 = C.DIM, TextXAlignment = L, Parent = bar })
		for i = 1, Progression.SKILL_BAR_SLOTS do
			local id = player:GetAttribute("Slot" .. i) or ""
			local def = if id ~= "" then findDef(id) else nil
			local cell = UIKit.panel({ small = true, Position = UDim2.fromOffset(96 + (i - 1) * 80, 14), Size = UDim2.fromOffset(72, 76), Parent = bar })
			if assigning then
				local ring = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = cell })
				new("UIStroke", { Color = C.GOLD, Thickness = 1.5, Transparency = 0.2, Parent = ring })
				UIKit.wash(cell, C.GOLD, 0.8, 1, 90).ZIndex = 0
			elseif id ~= "" and id == selected then
				Window.select(cell, true)
			end
			txt({ Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(20, 16), Text = Progression.SKILL_BAR_KEYS[i] or tostring(i), TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, ZIndex = 3, Parent = cell })
			if def then -- 칸 전체에 은은한 아이콘 + 아래 이름(길면 두 줄) — 핫바와 같은 모양(시안 B)
				local holder = new("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 1, Parent = cell })
				SkillIcon.create(holder, { fill = true, ZIndex = 1, edge = 14 }).set(def)
				local n = txt({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 3, 1, -4), Size = UDim2.new(1, -6, 0, 30), Text = def.name, TextSize = 12, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Bottom, ZIndex = 3, Parent = cell })
				n.LineHeight = 0.95
			else
				txt({ Position = UDim2.fromOffset(4, 22), Size = UDim2.new(1, -8, 1, -26), Text = "비어 있음", TextSize = 13, TextColor3 = C.DIM, TextWrapped = true, Parent = cell })
			end
			local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
			UIKit.hover(cell, hit)
			if assigning then -- 튜토리얼 안내: 넣을 칸(빈 칸 먼저)
				TutorTag.set(cell, if id == "" then "skill_slot_free" else "skill_slot_any")
			end
			hit.Activated:Connect(function()
				if assigning and selected then
					assigning = false
					Remotes.SetSkillSlot:FireServer(i, selected)
				elseif id ~= "" then
					selected = id
					tab = if Essences.getActive(id) then "essence" elseif string.sub(id, 1, 2) == "N_" then "gear" elseif RaceEnh.getActive(id) then "race" else "job"
					render()
				end
			end)
		end
		if assigning then
			txt({ Position = UDim2.fromOffset(96 + Progression.SKILL_BAR_SLOTS * 80 + 6, 14), Size = UDim2.new(1, -(96 + Progression.SKILL_BAR_SLOTS * 80 + 6), 0, 76), Text = "넣을 칸을\n누르세요", TextSize = 15, TextColor3 = C.GOLD, TextXAlignment = L, Parent = bar })
		end
	end

	render = function()
		local ranks = skillRanks(player)
		setSub()
		renderList(ranks)
		renderDetail(ranks)
		renderBar()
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
	for _, attr in { "Skills", "LearnLeft", "NextLearnLevel", "SkillPoints", "Level", "Job", "BeginnerStep", "Essences", "RaceEnhStage", "Race", "Slot1", "Slot2", "Slot3", "Slot4", "Slot5", "Slot6", "Slot7", "Slot8", "Slot9" } do
		table.insert(win.conns, player:GetAttributeChangedSignal(attr):Connect(schedule))
	end
	table.insert(win.conns, SmithClient.changed:Connect(schedule)) -- 넘버스를 끼고 벗으면 「장비」 탭이 바뀐다
	win.show()
	return win
end

return SkillWindow
