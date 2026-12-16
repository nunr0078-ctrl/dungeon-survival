-- 스탯창(12-02 컨펌 시안): 왼쪽 종합 전투 지수 · 육체/정신/이능(고른 것만 금빛) · 전투 수치,
-- 오른쪽 고른 메인의 세부 스탯 목록. 줄을 누르면 그 스탯이 어디서 왔는지(종족·정수·업적·훈련…) 펼쳐진다.
-- 계산은 서버가 하고(StatsSnapshot) 여기서는 보여 주기만. 단축키 없음.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Stats = require(ReplicatedStorage.Shared.Config.Stats)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Window = require(script.Parent.Window)

local new = UIKit.new
local C = UIKit.C
local L, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local StatWindow = {}

local lastMains = nil -- 지난번 창을 닫을 때의 메인 수치(New +n 표시용)
local cached = nil -- 마지막으로 받은 계산 결과: 다시 열 때 바로 그려서 깜박이지 않게
local HttpService = game:GetService("HttpService")

local function txt(props)
	return UIKit.outline(UIKit.text(props))
end

local function num(v: number): string
	if math.abs(v - math.floor(v + 0.5)) < 0.05 then
		return tostring(math.floor(v + 0.5))
	end
	return string.format("%.1f", v)
end

local function signed(v: number): string
	return (if v >= 0 then "+" else "−") .. num(math.abs(v))
end

local GOOD_HEX = "#96C878"
local BAD_HEX = "#E2685C"

-- 출처 한 줄: 종족 기본값 7 · 정수: 폭군 타룬바스 +70 · 훈련 +1
local function sourceText(list): string
	if not list or #list == 0 then
		return "아직 이 스탯을 올린 것이 없다"
	end
	local parts = {}
	for _, s in list do
		if s.src == "race" then
			table.insert(parts, s.name .. " " .. num(s.value))
		else
			local hex = if s.value >= 0 then GOOD_HEX else BAD_HEX
			table.insert(parts, string.format('<font color="#E8E2D4">%s</font> <font color="%s">%s</font>', s.name, hex, signed(s.value)))
		end
	end
	return table.concat(parts, "  ·  ")
end

function StatWindow.open(camera, onClose)
	local player = Players.LocalPlayer
	local snap = nil
	local startMains = lastMains
	local win = Window.open({
		name = "StatWindow", title = "스탯", W = 920, H = 600, camera = camera,
		onClose = function()
			if snap then
				lastMains = snap.mains
			end
			if onClose then
				onClose()
			end
		end,
	})
	local body = win.body
	local left = new("Frame", { Size = UDim2.new(0, 280, 1, 0), BackgroundTransparency = 1, Parent = body })
	local right = new("Frame", { Position = UDim2.fromOffset(302, 0), Size = UDim2.new(1, -302, 1, 0), BackgroundTransparency = 1, Parent = body })
	local mainKey = "body"
	local openRow = nil -- 출처를 펼친 스탯 id

	local function setSub()
		local race = Races.list[player:GetAttribute("Race") or ""]
		local job = Jobs.list[player:GetAttribute("Job") or ""]
		win.setSub(string.format('%s  ·  %s  ·  <font color="#D6B46C">Lv %d</font>',
			race and race.name or "?", job and job.name or "무직", player:GetAttribute("Level") or 1))
	end

	local renderRight

	local function renderLeft()
		left:ClearAllChildren()
		if not snap then
			txt({ Position = UDim2.fromOffset(0, 180), Size = UDim2.new(1, 0, 0, 30), Text = "불러오는 중…", TextSize = 20, TextColor3 = C.DIM, Parent = left })
			return
		end
		-- 종합 전투 지수
		local pw = UIKit.panel({ small = true, Size = UDim2.new(1, 0, 0, 100), Parent = left })
		UIKit.wash(pw, C.GOLD, 0.72, 1, 90).ZIndex = 0
		txt({ Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 22), Text = "종합 전투 지수", TextSize = 17, TextColor3 = C.DIM, Parent = pw })
		txt({ Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 54), Text = tostring(snap.power), TextSize = 46, TextColor3 = C.GOLD, FontFace = UIKit.FontHeavy, Parent = pw })

		-- 육체·정신·이능 (고른 것만 금빛)
		for i, key in Stats.MAINS do
			local v = snap.mains[key] or 0
			local cell = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, 112 + (i - 1) * 56), Size = UDim2.new(1, 0, 0, 48), Parent = left })
			local on = key == mainKey
			txt({ Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0.5, 0, 1, 0), Text = Stats.MAIN_NAMES[key], TextSize = 22, TextColor3 = if on then C.GOLD else C.TEXT, TextXAlignment = L, Parent = cell })
			local delta = startMains and math.floor(v - (startMains[key] or v) + 0.5) or 0
			local valText = num(v)
			if delta > 0 then
				valText = string.format('%s  <font color="%s" size="16">+%d</font>', valText, GOOD_HEX, delta)
			end
			local val = txt({ Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, -16, 1, 0), Text = valText, TextSize = 24, TextXAlignment = R, Parent = cell })
			val.RichText = true
			Window.select(cell, on)
			local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
			UIKit.hover(cell, hit)
			hit.Activated:Connect(function()
				if mainKey ~= key then
					mainKey = key
					openRow = nil
					renderLeft()
					renderRight()
				end
			end)
		end

		-- 전투 수치 요약
		local cb = snap.combat
		local rows = {
			{ "체력", num(cb.maxHp) },
			{ "공격력", num(cb.atk) },
			{ "방어", num(cb.def) },
			{ "영혼력", string.format("%s  (+%.1f/초)", num(cb.soulMax), cb.soulRegen) },
			{ "기력", num(cb.staminaMax) },
			{ "치명타", string.format("%.1f%%", cb.crit * 100) },
		}
		Window.goldLine(left, UDim2.fromOffset(0, 286), UDim.new(1, 0))
		for i, r in rows do
			local y = 296 + (i - 1) * 30
			txt({ Position = UDim2.fromOffset(6, y), Size = UDim2.new(0.5, 0, 0, 30), Text = r[1], TextSize = 18, TextColor3 = C.DIM, TextXAlignment = L, Parent = left })
			txt({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, -6, 0, 30), Text = r[2], TextSize = 19, TextXAlignment = R, Parent = left })
		end
	end

	renderRight = function()
		right:ClearAllChildren()
		if not snap then
			return
		end
		local scroll = new("ScrollingFrame", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD,
			ScrollBarImageTransparency = 0.3, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = right,
		})
		new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
		new("UIPadding", { PaddingRight = UDim.new(0, 12), Parent = scroll })
		local order = 0
		for _, sid in Stats.order do
			local s = Stats.list[sid]
			if s.main == mainKey then
				order += 1
				local v = snap.totals[sid] or 0
				local isOpen = openRow == sid
				local row = new("Frame", { Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, LayoutOrder = order * 2, Parent = scroll })
				if isOpen then
					UIKit.wash(row, C.GOLD, 0.75, 1).ZIndex = 0
				end
				new("Frame", { Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(70, 64, 58), BackgroundTransparency = 0.5, BorderSizePixel = 0, Parent = row })
				local nameLbl = txt({ Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0, 10, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = s.name, TextSize = 20, TextColor3 = if v == 0 then C.DIM else C.TEXT, TextXAlignment = L, Parent = row })
				local tag = if s.rare == "super" then '  <font color="#D6B46C">초희귀</font>' elseif s.rare == "rare" then '  <font color="#D6B46C">희귀</font>' else ""
				local eff = txt({ Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -90, 1, 0), Text = s.effect .. tag, TextSize = 15, TextColor3 = C.DIM, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
				eff.RichText = true
				local function place()
					eff.Position = UDim2.fromOffset(12 + nameLbl.TextBounds.X + 12, 0)
					eff.Size = UDim2.new(1, -(12 + nameLbl.TextBounds.X + 12 + 70), 1, 0)
				end
				task.defer(place)
				nameLbl:GetPropertyChangedSignal("TextBounds"):Connect(place)
				txt({ Size = UDim2.new(1, -12, 1, 0), Text = num(v), TextSize = 21, TextColor3 = if isOpen then C.GOLD elseif v == 0 then C.DIM else C.TEXT, TextXAlignment = R, Parent = row })
				local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = row })
				UIKit.hover(row, hit)
				hit.Activated:Connect(function()
					openRow = if openRow == sid then nil else sid
					local y = scroll.CanvasPosition
					renderRight()
					local sc = right:FindFirstChildOfClass("ScrollingFrame")
					if sc then
						sc.CanvasPosition = y
					end
				end)
				if isOpen then
					local detail = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = order * 2 + 1, Parent = scroll })
					new("UIPadding", { PaddingLeft = UDim.new(0, 26), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 10), PaddingRight = UDim.new(0, 12), Parent = detail })
					local src = txt({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = sourceText(snap.sources[sid]), TextSize = 16, TextColor3 = C.DIM, TextXAlignment = L, TextWrapped = true, Parent = detail })
					src.RichText = true
					if s.threshold then
						txt({ Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = "문턱 · " .. s.threshold, TextSize = 15, TextColor3 = C.GOLD, TextXAlignment = L, TextWrapped = true, Parent = detail })
						new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = detail })
					end
				end
			end
		end
	end

	local conns = win.conns
	local snapKey = nil
	table.insert(conns, Remotes.StatsSnapshot.OnClientEvent:Connect(function(s)
		cached = s
		local key = HttpService:JSONEncode(s)
		if key == snapKey then
			return -- 바뀐 게 없으면 다시 그리지 않음
		end
		snapKey = key
		snap = s
		renderLeft()
		renderRight()
		win.show()
	end))
	local function request()
		Remotes.StatsRequest:FireServer()
	end
	for _, attr in { "StatsRev", "Level", "Essences", "Rebirth" } do
		table.insert(conns, player:GetAttributeChangedSignal(attr):Connect(function()
			setSub()
			task.delay(0.3, request)
		end))
	end
	setSub()
	if cached then
		snap = cached
		snapKey = HttpService:JSONEncode(cached)
	end
	renderLeft()
	renderRight()
	if cached then
		win.show()
	end
	request()
	-- 처음 열 때 응답이 늦어도 창은 뜨게
	task.delay(0.6, win.show)
	return win
end

return StatWindow
