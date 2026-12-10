-- 개발자 칸(스튜디오 전용, 12-04): 채팅 명령(/god, /f5 …)을 버튼으로 누른다.
--   화면 왼쪽 가운데 작은 「개발」 버튼 → 판 열고 닫기. 탭 셋: 정수 · 이동 · 기타
--   서버 DevCommands 가 스튜디오에서만 ReplicatedStorage.DevRemote 를 만든다(출시 빌드엔 없음)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Essences = require(ReplicatedStorage.Shared.Config.Essences)

local new = UIKit.new
local C = UIKit.C

local DevPanel = {}

local player = Players.LocalPlayer
local remote: RemoteEvent

local function send(cmd: string)
	if remote then
		remote:FireServer(cmd)
	end
end

local function label(props)
	props.BackgroundTransparency = 1
	props.FontFace = UIKit.Font
	props.TextColor3 = props.TextColor3 or C.TEXT
	props.TextSize = props.TextSize or 14
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return new("TextLabel", props)
end

local function button(parent: Instance, text: string, onClick: () -> (), color: Color3?)
	local b = new("TextButton", {
		BackgroundColor3 = color or Color3.fromRGB(44, 42, 46), BorderSizePixel = 0, AutoButtonColor = true,
		FontFace = UIKit.Font, Text = text, TextSize = 13, TextColor3 = C.TEXT, TextWrapped = true, Parent = parent,
	})
	new("UICorner", { CornerRadius = UDim.new(0, 4), Parent = b })
	b.Activated:Connect(onClick)
	return b
end

local function scroller(parent: Instance, pos: UDim2, size: UDim2)
	local s = new("ScrollingFrame", {
		Position = pos, Size = size, BackgroundColor3 = Color3.fromRGB(18, 17, 19), BackgroundTransparency = 0.2, BorderSizePixel = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 5, Parent = parent,
	})
	return s
end

local function grid(parent: Instance, cellH: number)
	new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, cellH), CellPadding = UDim2.fromOffset(4, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = parent })
	new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 4), Parent = parent })
end

local function vlist(parent: Instance)
	new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = parent })
	new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 4), Parent = parent })
end

---------------------------------------------------------------- 정수 탭
local function essenceTab(page: Frame)
	-- 흡수한 정수(칸 제한 없이 끼우고 뺀다)
	label({ Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -90, 0, 20), Text = "흡수한 정수", TextColor3 = C.GOLD, Parent = page })
	local clear = button(page, "모두 빼기", function()
		send("/setess none")
	end, Color3.fromRGB(90, 40, 40))
	clear.Size = UDim2.fromOffset(80, 20)
	clear.Position = UDim2.new(1, -84, 0, 0)
	local cur = scroller(page, UDim2.fromOffset(0, 22), UDim2.new(1, 0, 0, 92))
	vlist(cur)

	local function refreshCur()
		for _, ch in cur:GetChildren() do
			if ch:IsA("Frame") then
				ch:Destroy()
			end
		end
		local s = player:GetAttribute("Essences")
		if type(s) ~= "string" or s == "" then
			return
		end
		local i = 0
		for tok in string.gmatch(s, "[^,]+") do
			i += 1
			local idx = i
			local id, col = tok:match("^(%w+):?(%d*)$")
			local e = id and Essences.list[id]
			local row = new("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, LayoutOrder = i, Parent = cur })
			label({ Size = UDim2.new(1, -56, 1, 0), Text = string.format("%d. %s (%s등급 · 색%s)", i, e and e.name or tostring(id), e and e.grade or "?", col ~= "" and col or "1"), Parent = row })
			local x = button(row, "빼기", function()
				send("/essdel " .. idx)
			end, Color3.fromRGB(90, 40, 40))
			x.Position = UDim2.new(1, -52, 0, 1)
			x.Size = UDim2.fromOffset(48, 20)
		end
	end
	player:GetAttributeChangedSignal("Essences"):Connect(refreshCur)
	refreshCur()

	-- 찾기
	local search = new("TextBox", {
		Position = UDim2.fromOffset(0, 120), Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = Color3.fromRGB(30, 29, 32), BorderSizePixel = 0,
		FontFace = UIKit.Font, PlaceholderText = "정수 찾기(이름·id·등급 숫자)", Text = "", TextSize = 14, TextColor3 = C.TEXT,
		ClearTextOnFocus = false, Parent = page,
	})
	local list = scroller(page, UDim2.fromOffset(0, 148), UDim2.new(1, 0, 0, 150))
	vlist(list)
	local detail = scroller(page, UDim2.fromOffset(0, 304), UDim2.new(1, 0, 1, -304))
	vlist(detail)

	local all = {}
	for id, e in Essences.list do
		table.insert(all, { id = id, e = e })
	end
	table.sort(all, function(a, b)
		if a.e.grade ~= b.e.grade then
			return a.e.grade < b.e.grade
		end
		return a.e.name < b.e.name
	end)

	local selId, selColor = nil, 1
	local function showDetail()
		for _, ch in detail:GetChildren() do
			if ch:IsA("GuiObject") then
				ch:Destroy()
			end
		end
		local e = selId and Essences.list[selId]
		if not e then
			label({ Size = UDim2.new(1, 0, 0, 20), Text = "위 목록에서 정수를 고르세요", TextColor3 = C.DIM, Parent = detail })
			return
		end
		label({ Size = UDim2.new(1, 0, 0, 20), Text = string.format("%s · %d등급 · %s", e.name, e.grade, selId), TextColor3 = C.GOLD, LayoutOrder = 1, Parent = detail })
		if e.passive then
			label({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextSize = 12, TextColor3 = C.DIM, Text = "패시브 " .. e.passive.name .. ": " .. e.passive.desc, LayoutOrder = 2, Parent = detail })
		end
		-- 색 고르기
		if not e.rainbow and #e.colors > 1 then
			local colors = new("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, LayoutOrder = 3, Parent = detail })
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), Parent = colors })
			for ci, c in e.colors do
				local b = button(colors, c.name, function()
					selColor = ci
					showDetail()
				end, if ci == selColor then Color3.fromRGB(110, 90, 50) else nil)
				b.Size = UDim2.fromOffset(56, 22)
			end
		end
		local acts = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 4, Parent = detail })
		grid(acts, 30)
		button(acts, "끼우기(칸 제한 없이)", function()
			send(string.format("/essadd %s:%d", selId, selColor))
		end, Color3.fromRGB(50, 80, 50)).LayoutOrder = 1
		button(acts, "가방에 넣기(흡수 묻기)", function()
			send(string.format("/essence %s %d", selId, selColor))
		end).LayoutOrder = 2
		for k, aid in Essences.activesOf(selId, selColor) do
			local a = Essences.actives[aid]
			button(acts, "써보기: " .. (a and a.name or aid), function()
				send("/ecast " .. aid)
			end, Color3.fromRGB(60, 50, 90)).LayoutOrder = 10 + k
		end
	end

	local function refreshList()
		for _, ch in list:GetChildren() do
			if ch:IsA("GuiObject") then
				ch:Destroy()
			end
		end
		local q = string.lower(search.Text)
		local n = 0
		for _, it in all do
			local hit = q == "" or string.find(string.lower(it.e.name), q, 1, true) or string.find(string.lower(it.id), q, 1, true) or tostring(it.e.grade) == q
			if hit then
				n += 1
				local b = button(list, string.format("%s  ·  %d등급%s", it.e.name, it.e.grade, if it.e.guardian then " · 수호자" else ""), function()
					selId, selColor = it.id, 1
					showDetail()
				end, if it.id == selId then Color3.fromRGB(80, 66, 40) else nil)
				b.Size = UDim2.new(1, 0, 0, 22)
				b.TextXAlignment = Enum.TextXAlignment.Left
				b.LayoutOrder = n
			end
		end
	end
	search:GetPropertyChangedSignal("Text"):Connect(refreshList)
	refreshList()
	showDetail()
end

---------------------------------------------------------------- 이동 탭
local MOVES = {
	{ "광장 → 1층", "/arena" }, { "1층 포탈 비석", "/portal" },
	{ "2층 고블린 숲", "/f2 N" }, { "2층 짐승의 소굴", "/f2 E" }, { "2층 망자의 땅", "/f2 S" }, { "2층 바위사막", "/f2 W" },
	{ "3층 순례자의 길", "/f3 N" }, { "3층 마녀의 숲", "/f3 WITCH" },
	{ "4층 탑 1단계", "/f4" }, { "4층 탑 10단계", "/f4 10" },
	{ "5층 대마경", "/f5" }, { "5층 이프리트", "/f5 IFRIT" }, { "5층 망령 보스", "/f5 WRAITH" },
	{ "6층 대해", "/f6" }, { "6층 항로의 끝", "/f6 GATE" }, { "6층 아틀란테", "/f6 ATLANTE" }, { "6층 종말의 기억", "/doom" },
	{ "7층 암흑대륙", "/f7" }, { "7층 아이스록", "/f7 ICE" }, { "7층 불멸의 땅", "/f7 IMMORTAL" },
	{ "8층 여명의 땅", "/f8" }, { "8층 균열", "/rift" },
	{ "9층 별무덤", "/f9" }, { "9층 지옥성 균열", "/rift HELLCASTLE" }, { "9층 이터널 홀", "/hall" },
	{ "10층 심연", "/f10" }, { "10층 제단(녹타르)", "/f10 PLAZA" }, { "10층 심연의 문", "/f10 DOOR" },
	{ "균열 수호자 방 앞", "/riftboss" }
}

local function moveTab(page: Frame)
	local s = scroller(page, UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1))
	grid(s, 28)
	for i, m in MOVES do
		button(s, m[1], function()
			send(m[2])
		end).LayoutOrder = i
	end
end

---------------------------------------------------------------- 기타 탭
local function etcTab(page: Frame)
	local s = scroller(page, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 1, -64))
	grid(s, 28)
	local items = {
		{ "무적 켜고 끄기", "/god" }, { "체력·자원 가득", "/heal" },
		{ "가까운 몬스터 5 처치", "/killnear 5" }, { "몬스터 모두 제거", "/killall" },
		{ "Lv 1", "/lv 1" }, { "Lv 20", "/lv 20" }, { "Lv 40", "/lv 40" }, { "Lv 50", "/lv 50" }, { "Lv 100", "/lv 100" },
		{ "스킬 전부 5랭크", "/loadout 50 5" }, { "경험치 +10000", "/exp 10000" },
		{ "마석 각 등급 +100", "/manastone 100" }, { "9등급 마석 +1000", "/manastone 1000 9" }, { "정수 지우기권 +1", "/rmticket 1" }, { "영혼석 +1000", "/soulstone 1000" },
		{ "장비 1단계 한 벌", "/gearset 1" }, { "장비 3단계 한 벌", "/gearset 3" }, { "장비 6단계 한 벌", "/gearset 6" },
		{ "소재 전부 +20", "/mats" }, { "넘버스 20종", "/numbers" }, { "소모품 13종 +5", "/consumables 5" }, { "정수 드롭 ×10", "/droprate 10" }, { "정수 드롭 원래대로", "/droprate 1" },
		{ "보물 확률 ×10", "/tchance 10" }, { "스탯 출력(출력 창)", "/stats" },
		{ "쓰러지기", "/down" }, { "판 남은 시간 10초", "/runtime 10" },
		{ "직업 비우기", "/resetjob" }, { "직업 초기화권 +1", "/ticket" },
		{ "하드 서버 켜기", "/hard on" }, { "하드 서버 끄기", "/hard off" }, { "네임드 깨우기(지금 층)", "/named" }, { "10층 클리어 10회", "/hof clears 10" }, { "약탈자 낙인(악명 3)", "/looter 3" }, { "낙인 지우기", "/looter 0" }, { "골드 +1천만", "/gold" }, { "거래 시험(상인)", "/tradebot" }, { "거래소 시험 매물", "/marketbot" },
	}
	for i, it in items do
		button(s, it[1], function()
			send(it[2])
		end).LayoutOrder = i
	end
	-- 데이터 초기화: 두 번 눌러야
	local armed = false
	local wipe
	wipe = button(s, "데이터 초기화(두 번)", function()
		if not armed then
			armed = true
			wipe.Text = "한 번 더 누르면 초기화"
			task.delay(3, function()
				armed = false
				wipe.Text = "데이터 초기화(두 번)"
			end)
			return
		end
		send("/wipe")
	end, Color3.fromRGB(110, 36, 36))
	wipe.LayoutOrder = 100

	-- 몬스터 소환
	local box = new("TextBox", {
		Position = UDim2.new(0, 0, 1, -60), Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = Color3.fromRGB(30, 29, 32), BorderSizePixel = 0,
		FontFace = UIKit.Font, PlaceholderText = "몬스터 id(예: Ghoul, Troll)", Text = "", TextSize = 14, TextColor3 = C.TEXT,
		ClearTextOnFocus = false, Parent = page,
	})
	local b1 = button(page, "소환", function()
		send("/spawn " .. box.Text)
	end)
	b1.Position = UDim2.new(0, 0, 1, -30)
	b1.Size = UDim2.new(0.5, -2, 0, 28)
	local b2 = button(page, "정예 소환", function()
		send("/elite " .. box.Text)
	end)
	b2.Position = UDim2.new(0.5, 2, 1, -30)
	b2.Size = UDim2.new(0.5, -2, 0, 28)
end

---------------------------------------------------------------- 판
local function build()
	local gui = new("ScreenGui", { Name = "DevPanel", ResetOnSpawn = false, DisplayOrder = 60, IgnoreGuiInset = true, Parent = player:WaitForChild("PlayerGui") })
	local toggle = button(gui, "개발", function() end, Color3.fromRGB(70, 30, 30))
	toggle.AnchorPoint = Vector2.new(0, 0.5)
	toggle.Position = UDim2.new(0, 6, 0.5, 0)
	toggle.Size = UDim2.fromOffset(44, 26)

	local panel = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 56, 0.5, 0), Size = UDim2.fromOffset(400, 560),
		BackgroundColor3 = Color3.fromRGB(22, 21, 23), BackgroundTransparency = 0.05, BorderSizePixel = 0, Visible = false, Active = true, Parent = gui,
	})
	new("UICorner", { CornerRadius = UDim.new(0, 6), Parent = panel })
	new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = panel })
	new("UISizeConstraint", { MaxSize = Vector2.new(400, 560), Parent = panel })
	label({ Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 22), Text = "개발자 칸 (스튜디오 전용)", TextColor3 = C.GOLD, TextSize = 15, Parent = panel })

	local tabs = new("Frame", { Position = UDim2.fromOffset(8, 28), Size = UDim2.new(1, -16, 0, 26), BackgroundTransparency = 1, Parent = panel })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), Parent = tabs })
	local body = new("Frame", { Position = UDim2.fromOffset(8, 60), Size = UDim2.new(1, -16, 1, -68), BackgroundTransparency = 1, Parent = panel })

	local pages, tabBtns = {}, {}
	local function show(name: string)
		for n, p in pages do
			p.Visible = n == name
			tabBtns[n].BackgroundColor3 = if n == name then Color3.fromRGB(110, 90, 50) else Color3.fromRGB(44, 42, 46)
		end
	end
	for i, def in { { "정수", essenceTab }, { "이동", moveTab }, { "기타", etcTab } } do
		local page = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = body })
		pages[def[1]] = page
		local tb = button(tabs, def[1], function()
			show(def[1])
		end)
		tb.Size = UDim2.fromOffset(80, 26)
		tb.LayoutOrder = i
		tabBtns[def[1]] = tb
		local ok, err = pcall(def[2], page)
		if not ok then
			warn("[DevPanel] " .. def[1] .. " 탭 오류:", err)
		end
	end
	show("정수")
	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
	end)
end

function DevPanel.start()
	if not RunService:IsStudio() then
		return
	end
	task.spawn(function()
		local r = ReplicatedStorage:WaitForChild("DevRemote", 30)
		if not r then
			return
		end
		remote = r :: RemoteEvent
		build()
	end)
end

return DevPanel
