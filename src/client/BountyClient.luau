-- 현상수배소 창 (7단계, 12-11 사용자 확정: 시안 B 수배지 포스터 — 「덜 촌스럽게, 간소화해서 깔끔하게」)
--   카일 블랙번(대화 「수배지를 본다」) · 현상수배소 앞 수배 게시판(E)
--   위: 수배지 격자(모든 서버 악명 순 20명 — 얼굴·순위·이름·악명·현상금, 상위 10명 네임드 붉은 테)
--   아래 띠: 내 낙인 상태 · 「n G 내고 낙인 풀기」
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Pvp = require(ReplicatedStorage.Shared.Config.Pvp)
local Window = require(script.Parent.Window)
local ShoulderCamera = require(script.Parent.ShoulderCamera)

local new = UIKit.new
local C = UIKit.C
local L = Enum.TextXAlignment.Left
local R = Enum.TextXAlignment.Right

local BountyClient = {}
local player = Players.LocalPlayer
local win = nil
local data = nil
local render: () -> ()
local RED = Color3.fromRGB(214, 84, 70)

local function txt(props)
	local t = UIKit.outline(UIKit.text(props))
	t.RichText = true
	return t
end

local function comma(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

local function poster(parent, e, order: number)
	local named = e.rank <= Pvp.TOP_NAMED
	local card = UIKit.panel({ small = true, LayoutOrder = order, Parent = parent })
	-- 위쪽 가는 선(네임드는 붉게)
	new("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 0, 2), BackgroundColor3 = if named then RED else C.INNER, BorderSizePixel = 0, Parent = card })
	txt({ Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(60, 22), Text = e.rank .. "위", TextSize = 16, TextColor3 = if named then RED else C.DIM, TextXAlignment = L, Parent = card })
	if named then
		txt({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(80, 22), Text = "네임드", TextSize = 13, TextColor3 = RED, TextXAlignment = R, Parent = card })
	end
	local face = new("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 38), Size = UDim2.fromOffset(88, 88), BackgroundColor3 = C.WELL, BorderSizePixel = 0,
		Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", e.id), Parent = card,
	})
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = face })
	new("UIStroke", { Color = if named then RED else C.INNER, Thickness = if named then 2 else 1, Parent = face })
	txt({ Position = UDim2.fromOffset(8, 134), Size = UDim2.new(1, -16, 0, 22), Text = e.name, TextSize = 17, TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
	txt({ Position = UDim2.fromOffset(8, 158), Size = UDim2.new(1, -16, 0, 18), Text = "악명 " .. e.notoriety, TextSize = 13, TextColor3 = C.DIM, Parent = card })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 184), Size = UDim2.new(0.7, 0, 0, 1), BackgroundColor3 = C.INNER, BorderSizePixel = 0, Parent = card })
	txt({ Position = UDim2.fromOffset(8, 192), Size = UDim2.new(1, -16, 0, 26), Text = comma(e.bounty or 0) .. " G", TextSize = 20, TextColor3 = C.GOLD, Parent = card })
end

render = function()
	if not win or not win.gui.Parent then
		return
	end
	local body = win.body
	body:ClearAllChildren()
	if not data then
		txt({ Size = UDim2.new(1, 0, 0, 60), Text = "수배지를 가져오는 중…", TextSize = 16, TextColor3 = C.DIM, Parent = body })
		return
	end
	local list = data.list or {}
	win.setSub(string.format("수배 %d명 · 모든 서버 · 악명 순", #list))
	local sc = new("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -78), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = C.GOLD, Parent = body,
	})
	new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), Parent = sc })
	new("UIGridLayout", { CellSize = UDim2.fromOffset(196, 228), CellPadding = UDim2.fromOffset(14, 14), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sc })
	if #list == 0 then
		txt({ Size = UDim2.new(1, 0, 1, -78), Text = "지금은 수배된 약탈자가 없다", TextSize = 16, TextColor3 = C.DIM, Parent = body })
	end
	for i, e in list do
		poster(sc, e, i)
	end
	-- 아래 띠: 내 상태
	local me = data.me or {}
	local bar = UIKit.panel({ small = true, Position = UDim2.new(0, 0, 1, -66), Size = UDim2.new(1, 0, 0, 66), Parent = body })
	if me.mark then
		txt({ Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -280, 0, 26), TextSize = 18, TextColor3 = RED, TextXAlignment = L, Parent = bar,
			Text = "내게 약탈자 낙인" .. (if me.rank then string.format("  ·  악명 %d위", me.rank) else "") })
		txt({ Position = UDim2.fromOffset(16, 34), Size = UDim2.new(1, -280, 0, 22), TextSize = 14, TextColor3 = C.DIM, TextXAlignment = L, Parent = bar,
			Text = string.format("악명 %d · 현상금 %s G · 푸는 값 = 10만 + 악명 × 5만", me.notoriety or 0, comma(me.bounty or 0)) })
		local f = UIKit.panel({ small = true, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(250, 44), Parent = bar })
		UIKit.wash(f, C.GOLD, 0.6, 1, 90).ZIndex = 0
		txt({ Size = UDim2.fromScale(1, 1), Text = comma(me.cost or 0) .. " G 내고 낙인 풀기", TextSize = 16, TextColor3 = C.GOLD, Parent = f })
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
		UIKit.hover(f, hit)
		hit.Activated:Connect(function()
			Remotes.BountyAction:FireServer("clear")
		end)
	else
		txt({ Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -32, 1, 0), TextSize = 15, TextColor3 = C.DIM, TextXAlignment = L, Parent = bar,
			Text = "낙인 없음 · 하드 던전에서 먼저 공격해 탐험가를 쓰러뜨리면 약탈자가 된다 · 약탈자를 잡으면 현상금" })
	end
end

function BountyClient.open()
	win = Window.open({ name = "BountyWindow", title = "현상수배소", W = 900, H = 640, camera = ShoulderCamera })
	render()
	win.show()
	Remotes.BountyAction:FireServer("open")
end

function BountyClient.start()
	Remotes.BountySync.OnClientEvent:Connect(function(d)
		if type(d) == "table" then
			data = d
			render()
		end
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, who: Player)
		if who == player and prompt:GetAttribute("WantedBoard") then
			BountyClient.open()
		end
	end)
end

return BountyClient
