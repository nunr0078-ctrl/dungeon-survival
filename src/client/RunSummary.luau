-- 던전 결산창 (12-03): 판이 끝나 광장으로 돌아오면 이번 판을 한 장으로 보여 준다
--   결과(무사 귀환·클리어·시간 종료·쓰러짐) / 도달 층·걸린 시간·레벨·경험치
--   수입: 마석(상점가로 어림), 희귀 보물(상점가), 새로 얻은 정수(팔 곳이 없어 값 없음) / 쓰러졌으면 떨군 것
--   처치: 몬스터별 마릿수(등급 높은 순)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local UIKit = require(ReplicatedStorage.Shared.UIKit)
local ShoulderCamera = require(script.Parent.ShoulderCamera)

local C = UIKit.C
local new = UIKit.new
local player = Players.LocalPlayer
local RunSummary = {}

local W, H = 560, 620

local RESULT = {
	wait = { "무사 귀환", C.GOOD },
	leave = { "무사 귀환", C.GOOD },
	clear = { "10층 클리어", C.GOLD },
	timeout = { "시간 종료 · 귀환", C.TEXT },
	death = { "쓰러짐 · 파밍물을 떨궜다", C.BAD },
}

local GRADE_COLORS = {
	[1] = Color3.fromRGB(240, 120, 100),
	[2] = Color3.fromRGB(240, 170, 90),
	[3] = Color3.fromRGB(214, 180, 108),
	[4] = Color3.fromRGB(190, 150, 230),
	[5] = Color3.fromRGB(130, 170, 240),
}
local function gradeColor(g: number?): Color3
	return GRADE_COLORS[g or 9] or C.TEXT
end

local function comma(n: number): string
	local s = tostring(math.floor(n))
	local k
	repeat
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end

local function clock(sec: number): string
	sec = math.max(0, math.floor(sec))
	if sec >= 3600 then
		return string.format("%d:%02d:%02d", sec // 3600, (sec % 3600) // 60, sec % 60)
	end
	return string.format("%d:%02d", sec // 60, sec % 60)
end

local gui: ScreenGui? = nil
local locked = false

local function close()
	if not gui then
		return
	end
	local g = gui
	gui = nil
	UIKit.blur(false)
	if locked then
		locked = false
		ShoulderCamera.popUI()
	end
	local win = g:FindFirstChild("Window")
	if win then
		UIKit.fadeOut(win :: GuiObject, function()
			g:Destroy()
		end)
	else
		g:Destroy()
	end
end

-- 줄 하나(왼쪽 이름 · 오른쪽 값)
local function row(parent: Instance, order: number, left: string, right: string, lc: Color3?, rc: Color3?)
	local f = new("Frame", { Name = "Row", LayoutOrder = order, Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Parent = parent })
	UIKit.text({ Size = UDim2.new(0.62, 0, 1, 0), Text = left, TextSize = 16, TextColor3 = lc or C.TEXT, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
	UIKit.text({ Position = UDim2.fromScale(0.62, 0), Size = UDim2.new(0.38, 0, 1, 0), Text = right, TextSize = 16, TextColor3 = rc or C.DIM, TextXAlignment = Enum.TextXAlignment.Right, Parent = f })
	return f
end

local function section(parent: Instance, order: number, title: string, right: string?)
	local f = new("Frame", { Name = "Section", LayoutOrder = order, Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Parent = parent })
	UIKit.outline(UIKit.text({ Size = UDim2.new(0.6, 0, 1, -4), Text = title, TextSize = 18, TextColor3 = C.GOLD, TextXAlignment = Enum.TextXAlignment.Left, Parent = f }))
	if right then
		UIKit.text({ Position = UDim2.fromScale(0.4, 0), Size = UDim2.new(0.6, 0, 1, -4), Text = right, TextSize = 16, TextColor3 = C.TEXT, TextXAlignment = Enum.TextXAlignment.Right, Parent = f })
	end
	new("Frame", { Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.INNER, BorderSizePixel = 0, Parent = f })
	return f
end

local function show(s)
	close()
	local sg = new("ScreenGui", {
		Name = "RunSummary", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 40,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui"),
	})
	gui = sg
	UIKit.blur(true)
	new("Frame", { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = sg })

	local win = UIKit.fadeGroup({ Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), Parent = sg })
	new("UISizeConstraint", { MaxSize = Vector2.new(W, H), Parent = win })
	local panel = UIKit.panel({ Size = UDim2.fromScale(1, 1), Parent = win })
	UIKit.header(panel, "던전 결산", 40, 22)

	-- 결과 띠
	local res = RESULT[s.reason] or { "귀환", C.TEXT }
	local band = new("Frame", { Position = UDim2.fromOffset(14, 54), Size = UDim2.new(1, -28, 0, 40), BackgroundColor3 = C.WELL, BorderSizePixel = 0, Parent = panel })
	UIKit.wash(band, res[2], 0.75, 1)
	UIKit.outline(UIKit.text({ Size = UDim2.fromScale(1, 1), Text = res[1], TextSize = 22, FontFace = UIKit.FontHeavy, TextColor3 = res[2], ZIndex = 2, Parent = band }))

	-- 요약 칸 셋: 도달 층 / 걸린 시간 / 레벨
	local floors = s.floors or {}
	local lastName = floors[#floors] or ""
	local boxes = {
		{ "도달", string.format("%d층", s.maxFloor or 1), lastName },
		{ "걸린 시간", clock(s.seconds or 0), "" },
		{ "레벨", if (s.levelTo or 1) > (s.levelFrom or 1) then string.format("Lv %d → %d", s.levelFrom, s.levelTo) else string.format("Lv %d", s.levelTo or 1), "EXP +" .. comma(s.exp or 0) },
	}
	for i, b in boxes do
		local bw = (W - 28 - 16) / 3
		local box = UIKit.panel({ small = true, Position = UDim2.fromOffset(14 + (i - 1) * (bw + 8), 104), Size = UDim2.fromOffset(bw, 74), Parent = panel })
		UIKit.text({ Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 18), Text = b[1], TextSize = 14, TextColor3 = C.DIM, ZIndex = box.ZIndex + 2, Parent = box })
		local big = UIKit.outline(UIKit.text({ Position = UDim2.fromOffset(4, 24), Size = UDim2.new(1, -8, 0, 26), Text = b[2], TextSize = 22, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, TextScaled = true, ZIndex = box.ZIndex + 2, Parent = box }))
		new("UITextSizeConstraint", { MaxTextSize = 22, Parent = big })
		UIKit.text({ Position = UDim2.fromOffset(4, 50), Size = UDim2.new(1, -8, 0, 18), Text = b[3], TextSize = 13, TextColor3 = C.TEXT, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = box.ZIndex + 2, Parent = box })
	end

	-- 본문(수입·처치): 길어지면 스크롤
	local body = new("ScrollingFrame", {
		Name = "Body", Position = UDim2.fromOffset(18, 190), Size = UDim2.new(1, -36, 1, -190 - 76), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = C.INNER,
		ScrollingDirection = Enum.ScrollingDirection.Y, Parent = panel,
	})
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2), Parent = body })
	new("UIPadding", { PaddingRight = UDim.new(0, 10), Parent = body })

	local n = 0
	local function o()
		n += 1
		return n
	end

	-- 수입
	local total = (s.manastoneGold or 0) + (s.treasureGold or 0)
	section(body, o(), "수입", "약 " .. comma(total) .. " G")
	if (s.manastone or 0) > 0 then
		row(body, o(), string.format("마석 %s개", comma(s.manastone)), comma(s.manastoneGold or 0) .. " G")
	end
	for _, t in s.treasures or {} do
		row(body, o(), string.format("%s ×%d", t.name, t.count), comma(t.price * t.count) .. " G", C.GOLD)
	end
	for _, e in s.essences or {} do
		row(body, o(), e.name .. " 정수", string.format("%d등급", e.grade), gradeColor(e.grade), gradeColor(e.grade))
	end
	for _, g in s.gear or {} do -- 장비(12-04)
		row(body, o(), g.name, if g.numbers then "넘버스 No." .. g.numbers else string.format("%d단계", g.tier), if g.numbers then C.BAD else C.TEXT, if g.numbers then C.BAD else C.DIM)
	end
	for _, m in s.materials or {} do -- 장비 소재
		row(body, o(), string.format("%s ×%d", m.name, m.count), string.format("%d단계 소재", m.tier), C.TEXT)
	end
	if #(s.essences or {}) == 0 and #(s.gear or {}) == 0 and #(s.materials or {}) == 0 and (s.manastone or 0) == 0 and #(s.treasures or {}) == 0 then
		row(body, o(), "건진 것 없음", "", C.DIM)
	end
	if s.reason == "death" and ((s.lostMs or 0) > 0 or (s.lostEss or 0) > 0 or (s.lostTr or 0) > 0 or (s.lostGear or 0) > 0) then
		local parts = {}
		if (s.lostMs or 0) > 0 then
			table.insert(parts, "마석 " .. comma(s.lostMs) .. "개")
		end
		if (s.lostEss or 0) > 0 then
			table.insert(parts, "정수 " .. s.lostEss .. "개")
		end
		if (s.lostTr or 0) > 0 then
			table.insert(parts, "보물 " .. s.lostTr .. "개")
		end
		if (s.lostGear or 0) > 0 then
			table.insert(parts, "장비·소재 " .. s.lostGear .. "개")
		end
		row(body, o(), "쓰러진 자리에 떨굼", table.concat(parts, " · "), C.BAD, C.BAD)
	end

	new("Frame", { LayoutOrder = o(), Size = UDim2.new(1, 0, 0, 10), BackgroundTransparency = 1, Parent = body })

	-- 처치
	section(body, o(), "처치", comma(s.killTotal or 0) .. "마리")
	local kills = s.kills or {}
	if #kills == 0 then
		row(body, o(), "처치한 몬스터 없음", "", C.DIM)
	else
		-- 두 줄씩 나란히
		for i = 1, #kills, 2 do
			local line = new("Frame", { LayoutOrder = o(), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Parent = body })
			for j = 0, 1 do
				local k = kills[i + j]
				if k then
					local cell = new("Frame", { Position = UDim2.fromScale(j * 0.5, 0), Size = UDim2.new(0.5, -6, 1, 0), BackgroundTransparency = 1, Parent = line })
					local mark = if k.rank == "elite" then "◆ " elseif k.rank == "guardian" or k.rank == "boss" then "★ " else ""
					UIKit.text({ Size = UDim2.new(0.75, 0, 1, 0), Text = mark .. k.name, TextSize = 15, TextColor3 = gradeColor(k.grade), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = cell })
					UIKit.text({ Position = UDim2.fromScale(0.75, 0), Size = UDim2.new(0.25, 0, 1, 0), Text = "×" .. k.count, TextSize = 15, TextColor3 = C.DIM, TextXAlignment = Enum.TextXAlignment.Right, Parent = cell })
				end
			end
		end
	end

	-- 확인
	local okF, okBtn = UIKit.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(180, 46), Text = "확인", TextSize = 20, Parent = panel })
	okF.Name = "Confirm"
	okBtn.Activated:Connect(close)

	if not locked then
		locked = true
		ShoulderCamera.pushUI()
	end
	UIKit.fadeIn(win)
end

function RunSummary.start()
	Remotes.RunEvent.OnClientEvent:Connect(function(e)
		if type(e) == "table" and e.t == "end" and type(e.summary) == "table" then
			task.delay(0.6, show, e.summary) -- 광장으로 옮겨진 뒤에 띄운다
		end
	end)
end

RunSummary.show = show -- 개발용
return RunSummary
