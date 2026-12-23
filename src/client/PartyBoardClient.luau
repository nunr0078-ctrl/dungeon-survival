-- 광장 파티 모집 게시판 창 (7단계, 12-11 사용자 확정: 시안 A 줄 목록 · 자유 글 없이 목표·레벨 범위만 고르기)
--   광장 알림판에서 E → 모든 마을 모집 글 목록(참가 — 다른 마을 글이면 그 마을로 옮겨 가 합류, 12-23) · 「모집 글 올리기」(목표 6 · 레벨 범위 4) · 내 글 내리기
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local PartyBoard = require(ReplicatedStorage.Shared.Config.PartyBoard)
local Window = require(script.Parent.Window)
local ShoulderCamera = require(script.Parent.ShoulderCamera)

local new = UIKit.new
local C = UIKit.C
local L = Enum.TextXAlignment.Left
local R = Enum.TextXAlignment.Right

local PartyBoardClient = {}
local player = Players.LocalPlayer
local win = nil
local list = {}
local writing = false
local pickGoal, pickRange = 4, 1
local render: () -> ()

local function txt(props)
	local t = UIKit.outline(UIKit.text(props))
	t.RichText = true
	return t
end

local function button(parent, pos: UDim2, size: UDim2, text: string, onClick, color: Color3?, on: boolean?, textSize: number?)
	local f = UIKit.panel({ small = true, Position = pos, Size = size, Parent = parent })
	if on then
		UIKit.wash(f, C.GOLD, 0.55, 1, 90).ZIndex = 0
		local ring = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = f })
		new("UIStroke", { Color = C.GOLD, Thickness = 1.5, Transparency = 0.1, Parent = ring })
	end
	txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = textSize or 15, TextColor3 = color or (if on then C.GOLD else C.DIM), Parent = f })
	local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
	UIKit.hover(f, hit)
	hit.Activated:Connect(onClick)
	return f
end

local function jobName(id: string?): string
	local j = Jobs.list[id or ""]
	return j and j.name or "무직"
end

render = function()
	if not win or not win.gui.Parent then
		return
	end
	local body = win.body
	body:ClearAllChildren()
	local mine = nil
	for _, e in list do
		if e.leader == player.UserId then
			mine = e
		end
	end
	win.setSub(string.format("모든 마을 %d건", #list))
	txt({ Size = UDim2.new(1, -220, 0, 36), Text = "파티 모집", TextSize = 19, TextColor3 = C.GOLD, TextXAlignment = L, Parent = body })
	if mine then
		button(body, UDim2.new(1, -200, 0, 0), UDim2.fromOffset(200, 36), "내 글 내리기", function()
			Remotes.BoardAction:FireServer("remove")
		end, C.BAD)
	else
		button(body, UDim2.new(1, -200, 0, 0), UDim2.fromOffset(200, 36), if writing then "작성 취소" else "+ 모집 글 올리기", function()
			writing = not writing
			render()
		end, C.GOLD)
	end

	local y = 46
	if writing and not mine then
		-- 글 올리기: 목표 6 · 레벨 범위 4 · 올리기
		local form = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 132), Parent = body })
		txt({ Position = UDim2.fromOffset(12, 6), Size = UDim2.fromOffset(60, 30), Text = "목표", TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, Parent = form })
		for i, g in PartyBoard.GOALS do
			button(form, UDim2.fromOffset(70 + (i - 1) * 118, 6), UDim2.fromOffset(112, 30), g, function()
				pickGoal = i
				render()
			end, nil, pickGoal == i, 13)
		end
		txt({ Position = UDim2.fromOffset(12, 46), Size = UDim2.fromOffset(60, 30), Text = "레벨", TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, Parent = form })
		for i, r in PartyBoard.RANGES do
			button(form, UDim2.fromOffset(70 + (i - 1) * 140, 46), UDim2.fromOffset(134, 30), r.label, function()
				pickRange = i
				render()
			end, nil, pickRange == i, 13)
		end
		button(form, UDim2.new(1, -172, 0, 88), UDim2.fromOffset(160, 34), "올리기", function()
			writing = false
			Remotes.BoardAction:FireServer("post", pickGoal, pickRange)
		end, C.GOLD, false, 16)
		y += 142
	end

	local sc = new("ScrollingFrame", {
		Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 1, -y), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = body,
	})
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sc })
	if #list == 0 then
		txt({ Size = UDim2.new(1, 0, 0, 60), Text = "아직 모집 글이 없다 · 먼저 올려 보자", TextSize = 15, TextColor3 = C.DIM, Parent = sc })
	end
	local myLv = player:GetAttribute("Level") or 1
	local inParty = player:GetAttribute("PartyId") ~= nil
	for i, e in list do
		local row = UIKit.panel({ small = true, Size = UDim2.new(1, -8, 0, 50), LayoutOrder = i, Parent = sc })
		local tag = new("Frame", { Position = UDim2.fromOffset(10, 12), Size = UDim2.fromOffset(104, 26), BackgroundTransparency = 1, Parent = row })
		new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = tag })
		txt({ Size = UDim2.fromScale(1, 1), Text = PartyBoard.GOALS[e.goal] or "?", TextSize = 13, TextColor3 = C.GOLD, Parent = tag })
		txt({
			Position = UDim2.fromOffset(126, 0), Size = UDim2.new(1, -240, 1, 0), TextSize = 15, TextXAlignment = L, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row,
			Text = string.format('%s  <font color="#A09A8E">Lv %d %s · %d/%d · %s%s</font>', e.name, e.level, jobName(e.job), e.n, e.cap, PartyBoard.rangeText(e.min, e.max), if e.far then " · 다른 마을" else ""),
		})
		local reason = if e.leader == player.UserId then "내 글"
			elseif inParty then "파티 중"
			elseif myLv < e.min or myLv > e.max then "레벨 안 맞음"
			else nil
		if reason then
			txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.fromOffset(100, 50), Text = reason, TextSize = 13, TextColor3 = C.DIM, TextXAlignment = R, Parent = row })
		else
			button(row, UDim2.new(1, -92, 0.5, -16), UDim2.fromOffset(80, 32), "참가", function()
				Remotes.BoardAction:FireServer("join", e.leader)
			end, C.GOLD, false, 15)
		end
	end
end

function PartyBoardClient.open()
	writing = false
	win = Window.open({ name = "PartyBoard", title = "파티 모집 게시판", W = 860, H = 520, camera = ShoulderCamera })
	render()
	win.show()
	local mine = win
	task.spawn(function() -- 열려 있는 동안 다른 마을 글도 새로 받는다
		while win == mine and mine.gui.Parent do
			Remotes.BoardAction:FireServer("list")
			task.wait(8)
		end
	end)
end

function PartyBoardClient.start()
	Remotes.BoardSync.OnClientEvent:Connect(function(l)
		if type(l) == "table" then
			local same = HttpService:JSONEncode(l) == HttpService:JSONEncode(list)
			list = l
			if not same then -- 바뀐 게 없으면 다시 안 그린다(내려 보던 자리가 안 튀게)
				render()
			end
		end
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, who: Player)
		if who == player and prompt:GetAttribute("PartyBoard") then
			PartyBoardClient.open()
		end
	end)
	player:GetAttributeChangedSignal("PartyId"):Connect(render)
end

return PartyBoardClient
