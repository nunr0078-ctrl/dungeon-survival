-- 도서관 도감 창 (12-05 컨펌 시안 C 「격자 카드」). 도서관 사서 오르벨에게서만 연다.
--   위: 분류 탭(몬스터·정수·종족·직업·스탯·소문·비밀 서고)
--   몬스터: 층 칩 → 장(지역·균열)마다 카드 격자(못 잡은 건 검은 실루엣 「???」) + 오른쪽 자세히
--   그 밖: 왼쪽 목록 + 오른쪽 자세히
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Codex = require(ReplicatedStorage.Shared.Config.Codex)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Essences = require(ReplicatedStorage.Shared.Config.Essences)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Stats = require(ReplicatedStorage.Shared.Config.Stats)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Window = require(script.Parent.Window)

local new = UIKit.new
local C = UIKit.C
local L, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local TOP = Enum.TextYAlignment.Top

local CodexWindow = {}

local data = { kills = {}, ess = {}, done = {} } -- 마지막으로 받은 기록
local changed = Instance.new("BindableEvent")
Remotes.CodexSync.OnClientEvent:Connect(function(s)
	data = s or data
	changed:Fire()
end)

local function txt(props)
	return UIKit.outline(UIKit.text(props))
end

local function comma(n: number): string
	local s = tostring(math.floor(n))
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

local function known(id: string): boolean
	return (data.kills[id] or 0) > 0
end

-- 도감에 실린 몬스터(중복 없이)
local ALL = {}
do
	local seen = {}
	for _, ch in Codex.chapters do
		for _, id in ch.mons do
			if not seen[id] then
				seen[id] = true
				table.insert(ALL, id)
			end
		end
	end
end

local function chapterLabel(ch): string
	if ch.kind == "rift" then
		return if ch.floor > 0 then string.format("%d층 균열 · %s", ch.floor, ch.name) else ch.name
	end
	return string.format("%d층 %s", ch.floor, ch.name)
end

local function rankText(def): string
	if def.rank == "guardian" then
		return "균열 수호자"
	elseif def.boss or def.raid then
		return "보스"
	end
	return "일반"
end

---------------------------------------------------------------- 그림(몬스터 모형)
local modelsFolder = nil
local function modelOf(id: string): Model?
	modelsFolder = modelsFolder or ReplicatedStorage:FindFirstChild("CodexModels")
	return modelsFolder and modelsFolder:FindFirstChild(id) :: Model?
end

local function fillViewport(vp: ViewportFrame, m: Model, yaw: number?)
	local c = m:Clone()
	c.Parent = vp
	local cf, size = c:GetBoundingBox()
	c:PivotTo(CFrame.Angles(0, math.rad(yaw or 205), 0) * (cf:Inverse() * c:GetPivot()))
	local cam = new("Camera", { FieldOfView = 30, Parent = vp })
	vp.CurrentCamera = cam
	local r = math.max(size.X, size.Y, size.Z)
	local d = r / 2 / math.tan(math.rad(15)) * 1.2
	cam.CFrame = CFrame.lookAt(Vector3.new(0, size.Y * 0.15, -d), Vector3.zero)
end

-- 모형이 아직 없으면 서버가 만들어 줄 때까지 기다렸다가 채운다
local function portrait(parent: GuiObject, id: string, dark: boolean, conns)
	local vp = new("ViewportFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(170, 160, 145), LightColor = Color3.fromRGB(255, 230, 190),
		LightDirection = Vector3.new(-0.5, -0.7, -0.6), ZIndex = parent.ZIndex + 1, Parent = parent,
	})
	if dark then
		vp.ImageColor3 = Color3.new(0, 0, 0)
		vp.ImageTransparency = 0.3
	end
	local m = modelOf(id)
	if m then
		fillViewport(vp, m)
	else
		local folder = ReplicatedStorage:WaitForChild("CodexModels", 5)
		if folder then
			local conn
			conn = folder.ChildAdded:Connect(function(ch)
				if ch.Name == id and vp.Parent then
					conn:Disconnect()
					task.defer(fillViewport, vp, ch)
				end
			end)
			table.insert(conns, conn)
			local again = folder:FindFirstChild(id)
			if again then
				conn:Disconnect()
				fillViewport(vp, again)
			end
		end
	end
	return vp
end

local function requestModels(ids: { string })
	local need = {}
	for _, id in ids do
		if not modelOf(id) then
			table.insert(need, id)
		end
	end
	for i = 1, #need, 40 do
		Remotes.CodexAction:FireServer("models", table.move(need, i, math.min(i + 39, #need), 1, {}))
	end
end

---------------------------------------------------------------- 공용 부품
local function tab(parent, pos: UDim2, size: UDim2, text: string, on: boolean, ts: number?, onClick)
	local f = UIKit.panel({ small = true, Position = pos, Size = size, Parent = parent })
	if on then
		UIKit.wash(f, C.GOLD, 0.55, 1, 90).ZIndex = 0
	end
	txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = ts or 15, TextColor3 = if on then C.GOLD else C.DIM, ZIndex = f.ZIndex + 1, Parent = f })
	local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
	UIKit.hover(f, hit)
	if onClick then
		hit.Activated:Connect(onClick)
	end
	return f
end

local function section(parent, y: number, title: string)
	txt({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 20), Text = title, TextSize = 14, TextColor3 = C.GOLD, TextXAlignment = L, Parent = parent })
	Window.goldLine(parent, UDim2.fromOffset(0, y + 24), UDim.new(1, 0))
	return y + 32
end

local function para(parent, y: number, text: string, size: number?, color: Color3?): number
	local lbl = txt({
		Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = text, TextSize = size or 15,
		TextColor3 = color or C.TEXT, TextWrapped = true, TextXAlignment = L, TextYAlignment = TOP, Parent = parent,
	})
	lbl.LineHeight = 1.1
	return lbl
end

local function scroll(parent, pos: UDim2, size: UDim2)
	local s = new("ScrollingFrame", {
		Name = "List", Position = pos, Size = size, BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = parent,
	})
	new("UIPadding", { PaddingRight = UDim.new(0, 8), Parent = s })
	return s
end

-- 오른쪽 자세히 판 안에 위에서부터 쌓는 글 칸
local function detailBox(right)
	local box = new("Frame", { Position = UDim2.fromOffset(16, 14), Size = UDim2.new(1, -32, 1, -28), BackgroundTransparency = 1, Parent = right })
	local list = new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = box })
	local order = 0
	local api = {}
	function api.title(text: string, color: Color3?)
		order += 1
		txt({ LayoutOrder = order, Size = UDim2.new(1, 0, 0, 32), Text = text, TextSize = 26, FontFace = UIKit.FontHeavy, TextColor3 = color or C.TEXT, TextXAlignment = L, Parent = box })
	end
	function api.sub(text: string)
		order += 1
		txt({ LayoutOrder = order, Size = UDim2.new(1, 0, 0, 20), Text = text, TextSize = 14, TextColor3 = C.GOLD, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = box })
		order += 1
		local holder = new("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 2), BackgroundTransparency = 1, Parent = box })
		Window.goldLine(holder, UDim2.fromOffset(0, 0), UDim.new(1, 0))
	end
	function api.text(text: string, size: number?, color: Color3?)
		order += 1
		local f = new("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = box })
		para(f, 0, text, size, color)
	end
	function api.row(k: string, v: string, vc: Color3?)
		order += 1
		local f = new("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Parent = box })
		txt({ Size = UDim2.fromOffset(96, 26), Text = k, TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, Parent = f })
		txt({ Position = UDim2.fromOffset(96, 0), Size = UDim2.new(1, -96, 1, 0), Text = v, TextSize = 14, TextColor3 = vc or C.TEXT, TextXAlignment = R, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
		new("Frame", { Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(46, 43, 38), BorderSizePixel = 0, Parent = f })
	end
	function api.gap(h: number)
		order += 1
		new("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, Parent = box })
	end
	function api.footer(text: string)
		txt({
			AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -12), Size = UDim2.new(1, -32, 0, 36), Text = text, TextSize = 12,
			TextColor3 = C.DIM, TextWrapped = true, TextXAlignment = L, Parent = right,
		})
	end
	return api, list
end

---------------------------------------------------------------- 창
local state = { cat = "monster", floorTab = "1층", pick = nil :: string?, essPick = nil :: string?, other = {} }

function CodexWindow.open(camera, onClose)
	local win = Window.open({ name = "CodexWindow", title = "도서관 · 도감", W = 1060, H = 640, camera = camera, onClose = onClose })
	local body = win.body
	local renderConns = {}
	local render

	local function clearConns()
		for _, c in renderConns do
			c:Disconnect()
		end
		table.clear(renderConns)
	end

	local CATS = { { "monster", "몬스터" }, { "essence", "정수" }, { "race", "종족" }, { "job", "직업" }, { "stat", "스탯" }, { "rumor", "소문" }, { "secret", "비밀 서고" } }

	local function setSub()
		local n = 0
		for _, id in ALL do
			if known(id) then
				n += 1
			end
		end
		win.setSub(string.format("라비기온 중앙 도서관   ·   기록 <font color='#D6B46C'>%d</font> / %d", n, #ALL))
	end

	-------------------------------------------------- 몬스터
	local function monsterView(area)
		-- 층 칩
		local x = 0
		for _, t in Codex.TABS do
			local w = if t == "10층" then 52 elseif t == "균열" then 56 else 46
			tab(area, UDim2.fromOffset(x, 0), UDim2.fromOffset(w, 28), t, state.floorTab == t, 13, function()
				state.floorTab = t
				state.pick = nil
				render()
			end)
			x += w + 4
		end
		local chapters = Codex.chaptersForTab(state.floorTab)
		local ids = {}
		for _, ch in chapters do
			for _, id in ch.mons do
				table.insert(ids, id)
			end
		end
		requestModels(ids)
		if not state.pick then
			state.pick = ids[1]
		end

		local gridPanel = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, 40), Size = UDim2.new(0, 640, 1, -40), Parent = area })
		local sc = scroll(gridPanel, UDim2.fromOffset(12, 10), UDim2.new(1, -16, 1, -20))
		sc.Name = "Grid"
		new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sc })
		for ci, ch in chapters do
			local got = 0
			for _, id in ch.mons do
				if known(id) then
					got += 1
				end
			end
			local sec = new("Frame", { LayoutOrder = ci, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = sc })
			new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sec })
			local head = new("Frame", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Parent = sec })
			txt({ Size = UDim2.new(0.6, 0, 1, 0), Text = chapterLabel(ch), TextSize = 15, TextColor3 = C.GOLD, TextXAlignment = L, Parent = head })
			local done = data.done[ch.id] ~= nil
			txt({
				Position = UDim2.fromScale(0.6, 0), Size = UDim2.new(0.4, 0, 1, 0), Text = (if done then "총람 ✓   " else "") .. got .. " / " .. #ch.mons,
				TextSize = 13, TextColor3 = if done then C.GOLD else C.DIM, TextXAlignment = R, Parent = head,
			})
			Window.goldLine(head, UDim2.new(0, 0, 1, -1), UDim.new(1, 0))
			local grid = new("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = sec })
			new("UIGridLayout", { CellSize = UDim2.fromOffset(110, 136), CellPadding = UDim2.fromOffset(9, 9), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
			for i, id in ch.mons do
				local def = Monsters.list[id]
				local k = known(id)
				local sel = state.pick == id
				local cell = new("Frame", { LayoutOrder = i, BackgroundColor3 = if k then C.SLOT else Color3.fromRGB(22, 21, 23), BorderSizePixel = 0, Parent = grid })
				new("UIStroke", { Color = if sel then C.GOLD else Color3.fromRGB(60, 54, 44), Thickness = if sel then 2 else 1, Parent = cell })
				local pic = new("Frame", { Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 96), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = cell })
				new("UIGradient", { Color = ColorSequence.new(if k then Color3.fromRGB(70, 60, 44) else Color3.fromRGB(34, 32, 34), Color3.fromRGB(16, 15, 17)), Rotation = 90, Parent = pic })
				portrait(pic, id, not k, renderConns)
				txt({
					Position = UDim2.new(0, 4, 1, -30), Size = UDim2.new(1, -8, 0, 26), Text = if k then def.name else "???", TextSize = 13, TextScaled = false,
					TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = if k then (if sel then C.GOLD else C.TEXT) else Color3.fromRGB(100, 94, 84), Parent = cell,
				})
				if sel then
					UIKit.shine(cell, { width = 0.7, strength = 0.85, every = 4 })
				end
				local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
				UIKit.hover(cell, hit)
				hit.Activated:Connect(function()
					state.pick = id
					render()
				end)
			end
		end

		-- 오른쪽 자세히
		local right = UIKit.panel({ small = true, Position = UDim2.fromOffset(656, 40), Size = UDim2.new(1, -656, 1, -40), Parent = area })
		local id = state.pick
		local def = id and Monsters.list[id]
		if not def then
			return
		end
		local api = detailBox(right)
		local where = {}
		local firstCh = nil
		for _, chId in Codex.chaptersOf[id] or {} do
			local ch = Codex.byId[chId]
			table.insert(where, chapterLabel(ch))
			if not firstCh and table.find(chapters, ch) then
				firstCh = ch
			end
		end
		if known(id) then
			local d = Codex.desc[id]
			api.title(def.name)
			api.sub(string.format("%d등급 마물 · %s", def.grade or 9, rankText(def)))
			api.text(d and d[1] or "기록이 짧다.", 15)
			api.gap(4)
			api.row("나오는 곳", table.concat(where, " · "))
			api.row("처치", comma(data.kills[id] or 0) .. "마리")
			local eid = Essences.byMonster[id]
			api.row("정수", if not eid then "없음" elseif data.ess[eid] then "얻어 봄 ✓" else "아직 못 얻음", if eid and data.ess[eid] then C.GOLD else nil)
			if d and d[2] and d[2] ~= "" then
				api.row("알려진 것", d[2])
			end
		else
			api.title("???", Color3.fromRGB(120, 112, 100))
			api.sub("기록 없음")
			api.text("아직 백지다. 이 마물을 쓰러뜨리면 기록이 채워진다.", 15, C.DIM)
			api.gap(4)
			api.row("나오는 곳", table.concat(where, " · "))
		end
		if firstCh then
			local got = 0
			for _, mid in firstCh.mons do
				if known(mid) then
					got += 1
				end
			end
			api.footer(if data.done[firstCh.id]
				then string.format("%s 기록 완성 · 「%s」 · 칭호 「%s」", firstCh.name, firstCh.book, firstCh.title)
				else string.format("%s 기록 %d / %d  ·  다 모으면 사서 오르벨이 「%s」과 칭호 「%s」, %s G를 준다", firstCh.name, got, #firstCh.mons, firstCh.book, firstCh.title, comma(firstCh.gold)))
		end
	end

	-------------------------------------------------- 목록형(정수·종족·직업·스탯·소문)
	local function listView(area, rows, pickKey: string, drawDetail)
		local left = UIKit.panel({ small = true, Size = UDim2.new(0, 330, 1, 0), Parent = area })
		local sc = scroll(left, UDim2.fromOffset(10, 10), UDim2.new(1, -14, 1, -20))
		sc.Name = "LeftList"
		new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sc })
		if not state.other[pickKey] then
			for _, r in rows do
				if r.id then
					state.other[pickKey] = r.id
					break
				end
			end
		end
		for i, r in rows do
			if r.header then
				local f = new("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Parent = sc })
				txt({ Position = UDim2.fromOffset(2, 8), Size = UDim2.new(1, 0, 0, 18), Text = r.header, TextSize = 13, TextColor3 = C.GOLD, TextXAlignment = L, Parent = f })
				Window.goldLine(f, UDim2.new(0, 0, 1, -2), UDim.new(1, 0))
			else
				local sel = state.other[pickKey] == r.id
				local f = new("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = C.SLOT, BackgroundTransparency = if r.dim then 0.5 else 0, BorderSizePixel = 0, Parent = sc })
				if sel then
					Window.select(f, true)
				end
				txt({ Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -90, 1, 0), Text = r.name, TextSize = 15, TextColor3 = if r.dim then Color3.fromRGB(100, 94, 84) else (r.color or C.TEXT), TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2, Parent = f })
				if r.right then
					txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.fromOffset(80, 32), Text = r.right, TextSize = 12, TextColor3 = C.DIM, TextXAlignment = R, ZIndex = 2, Parent = f })
				end
				local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
				UIKit.hover(f, hit)
				hit.Activated:Connect(function()
					state.other[pickKey] = r.id
					render()
				end)
			end
		end
		local right = UIKit.panel({ small = true, Position = UDim2.fromOffset(346, 0), Size = UDim2.new(1, -346, 1, 0), Parent = area })
		local sc2 = scroll(right, UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1))
		local holder = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = sc2 })
		new("UIPadding", { PaddingBottom = UDim.new(0, 20), Parent = holder })
		local api = detailBox(holder)
		api.footer = function() end
		drawDetail(api, state.other[pickKey])
		-- detailBox 는 판 크기 기준이라 스크롤 안에서는 높이를 내용에 맞춘다
		local box = holder:FindFirstChildOfClass("Frame")
		if box then
			box.Size = UDim2.new(1, -32, 0, 0)
			box.AutomaticSize = Enum.AutomaticSize.Y
		end
	end

	local function essenceRows()
		local ids = {}
		for id, e in Essences.list do
			if not e.hidden then
				table.insert(ids, id)
			end
		end
		table.sort(ids, function(a, b)
			local ea, eb = Essences.list[a], Essences.list[b]
			if ea.grade ~= eb.grade then
				return ea.grade > eb.grade
			end
			return ea.name < eb.name
		end)
		local rows, g = {}, nil
		local seenN = 0
		for _, id in ids do
			local e = Essences.list[id]
			if e.grade ~= g then
				g = e.grade
				table.insert(rows, { header = g .. "등급" })
			end
			local seen = data.ess[id] == true
			if seen then
				seenN += 1
			end
			table.insert(rows, { id = id, name = if seen then e.name .. "의 정수" else "???", dim = not seen, right = if e.rainbow then "수호자" else nil })
		end
		return rows, seenN, #ids
	end

	local function essenceDetail(api, id)
		local e = id and Essences.list[id]
		if not e then
			return
		end
		if not data.ess[id] then
			api.title("???", Color3.fromRGB(120, 112, 100))
			api.sub(e.grade .. "등급 정수")
			api.text("아직 얻어 본 적 없는 정수다. 한 번이라도 손에 넣으면 기록이 채워진다.", 15, C.DIM)
			return
		end
		api.title(e.name .. "의 정수")
		local mon = e.monster and Monsters.list[e.monster]
		api.sub(string.format("%d등급%s%s", e.grade, if e.rainbow then " · 수호자 정수" else "", if mon then " · " .. mon.name .. "에게서" else ""))
		local parts = {}
		for name, v in e.stats or {} do
			table.insert(parts, string.format("%s %s%d", name, if v >= 0 then "+" else "−", math.abs(v)))
		end
		table.sort(parts)
		api.row("스탯", "")
		api.text(table.concat(parts, "  ·  "), 14)
		if e.passive then
			api.gap(4)
			api.row("패시브", e.passive.name, C.GOLD)
			api.text(e.passive.desc or "", 14)
		end
		local acts = {}
		if e.rainbow and e.actives then
			for _, a in e.actives do
				table.insert(acts, { "무지개", a })
			end
		else
			for _, c in e.colors or {} do
				table.insert(acts, { c.name, c.active })
			end
		end
		for _, a in acts do
			local def = Essences.getActive(a[2])
			if def then
				api.gap(4)
				api.row("액티브 · " .. a[1], def.name, C.GOLD)
				api.text(def.desc or "", 14)
			end
		end
	end

	render = function()
		if not win.gui.Parent then
			return
		end
		clearConns()
		-- 같은 목록을 다시 그릴 때 스크롤 자리를 지킨다
		local keep = {}
		for _, d in body:GetDescendants() do
			if d:IsA("ScrollingFrame") and (d.Name == "Grid" or d.Name == "LeftList") then
				keep[d.Name] = d.CanvasPosition
			end
		end
		local keepKey = state.cat .. "/" .. state.floorTab
		if keepKey ~= state.lastKey then
			keep = {}
		end
		state.lastKey = keepKey
		body:ClearAllChildren()
		setSub()
		-- 분류 탭
		local x = 0
		for _, c in CATS do
			local w = if c[1] == "secret" then 120 else 96
			tab(body, UDim2.fromOffset(x, 0), UDim2.fromOffset(w, 34), c[2], state.cat == c[1], 15, function()
				state.cat = c[1]
				render()
			end)
			x += w + 6
		end
		local area = new("Frame", { Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 1, -46), BackgroundTransparency = 1, Parent = body })

		if state.cat == "monster" then
			monsterView(area)
		elseif state.cat == "essence" then
			local rows = essenceRows()
			listView(area, rows, "ess", essenceDetail)
		elseif state.cat == "race" then
			local rows = {}
			for _, id in Races.order do
				local r = Races.list[id]
				table.insert(rows, { id = id, name = r.name, color = r.color })
			end
			listView(area, rows, "race", function(api, id)
				local r = Races.list[id]
				if not r then
					return
				end
				api.title(r.name, r.color)
				api.sub("종족 특성 · " .. r.trait)
				api.row("장점", r.pro, UIKit.C.GOOD)
				api.row("단점", r.con, UIKit.C.BAD)
				api.gap(6)
				api.text("어느 종족도 더 강하지 않다. 무엇을 잘하고 무엇이 모자란지만 다를 뿐이다.", 14, C.DIM)
			end)
		elseif state.cat == "job" then
			local rows = {}
			for _, id in Jobs.order do
				local j = Jobs.list[id]
				table.insert(rows, { id = id, name = j.name, color = j.color, right = j.role })
			end
			listView(area, rows, "job", function(api, id)
				local j = Jobs.list[id]
				if not j then
					return
				end
				api.title(j.name, j.color)
				api.sub(j.role .. " · " .. j.desc)
				if j.basic then
					api.row("기본 공격", j.basic.name, C.GOLD)
				end
				for _, s in j.skills or {} do
					api.row(s.name .. (if s.kind == "passive" then "  · 패시브" else ""), "")
					api.text(s.desc or "", 13, C.DIM)
				end
			end)
		elseif state.cat == "stat" then
			local rows = {}
			for _, main in Stats.MAINS do
				table.insert(rows, { header = Stats.MAIN_NAMES[main] })
				for _, sid in Stats.order do
					local s = Stats.list[sid]
					if s.main == main then
						table.insert(rows, { id = sid, name = s.name, right = if s.rare == "super" then "초희귀" elseif s.rare then "희귀" else nil })
					end
				end
			end
			listView(area, rows, "stat", function(api, sid)
				local s = Stats.list[sid]
				if not s then
					return
				end
				api.title(s.name)
				api.sub(Stats.MAIN_NAMES[s.main] .. (if s.rare == "super" then " · 초희귀" elseif s.rare then " · 희귀" else ""))
				api.row("효과", "")
				api.text(s.effect or "", 15)
				if s.threshold then
					api.gap(4)
					api.row("문턱", "")
					api.text(s.threshold, 15)
				end
			end)
		elseif state.cat == "rumor" then
			local rows = {}
			for i, r in Codex.RUMORS do
				table.insert(rows, { id = i, name = r[1] })
			end
			listView(area, rows, "rumor", function(api, i)
				local r = Codex.RUMORS[i]
				if not r then
					return
				end
				api.title(r[1])
				api.sub("책장 구석의 얇은 책")
				api.text("「" .. r[2] .. "」", 16)
				api.gap(6)
				api.text("— 누가 썼는지는 적혀 있지 않다. 믿을지 말지는 읽는 사람 몫이다.", 13, C.DIM)
			end)
		else
			local p = UIKit.panel({ small = true, Size = UDim2.fromScale(1, 1), Parent = area })
			txt({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(600, 40), Text = "비밀 서고", TextSize = 28, FontFace = UIKit.FontHeavy, TextColor3 = Color3.fromRGB(130, 120, 104), Parent = p })
			txt({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(600, 40), Text = Codex.SECRET_LOCKED_TEXT, TextSize = 15, TextColor3 = C.DIM, Parent = p })
		end
		for name, pos in keep do
			local sf = body:FindFirstChild(name, true)
			if sf then
				task.defer(function()
					sf.CanvasPosition = pos
				end)
			end
		end
	end

	table.insert(win.conns, changed.Event:Connect(render))
	table.insert(win.conns, { Disconnect = clearConns } :: any) -- 창을 닫으면 그림 기다리던 연결도 끊는다
	render()
	win.show()
	Remotes.CodexAction:FireServer("sync")
	return win
end

return CodexWindow
