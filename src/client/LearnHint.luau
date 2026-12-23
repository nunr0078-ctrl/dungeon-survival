-- 「스킬 배우기 가능」 알림(12-23 사용자 「스킬 배울 수 있을 때 띄워주면 좋을 듯 — 사람들은 모르니까」) — 배울 칸(LearnLeft)이 남아 있는 동안 떠 있고 누르면 스킬 창
--   시안 셋을 workspace 속성 LearnLook("A"|"B"|"C")으로 비교
--   A 오른쪽 메뉴 「스킬」 칸이 금빛으로 숨 쉬고 왼쪽에 「배우기 가능」 꼬리표
--   B 스킬 바 바로 위 가운데에 금빛 띠
--   C 왼쪽 위 레벨 칸 바로 아래 작은 판
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Quests = require(ReplicatedStorage.Shared.Config.Quests)

local new = UIKit.new
local C = UIKit.C
local player = Players.LocalPlayer

local LearnHint = {}

function LearnHint.start(gui: ScreenGui, menuCell: GuiObject, open: () -> ())
	local made: { Instance } = {}
	local shown: string? = nil

	local function button(f: GuiObject)
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 9, Parent = f })
		UIKit.hover(f, hit, { scale = 1.06 })
		hit.Activated:Connect(open)
	end
	local function diamond(parent, pos: UDim2, s: number)
		local d = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(s, s), Rotation = 45, BackgroundColor3 = C.GOLD, BorderSizePixel = 0, ZIndex = 5, Parent = parent })
		UIKit.breathe(d, "BackgroundTransparency", 0, 0.55, 1.6)
		return d
	end
	local function glow(f: GuiObject)
		local ring = new("Frame", { Name = "LearnRing", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4, Parent = f })
		local st = new("UIStroke", { Color = C.GOLD, Thickness = 2, Transparency = 0.1, Parent = ring })
		UIKit.breathe(st, "Transparency", 0.05, 0.75, 1.6)
		return ring
	end
	local MAKE = {
		A = function(n: number)
			local w = UIKit.wash(menuCell, C.GOLD, 0.55, 1, 180)
			w.ZIndex = 0
			table.insert(made, w)
			table.insert(made, glow(menuCell))
			-- 꼬리표는 판 밖(왼쪽)에: 메뉴 판이 자르지 않게 화면에 바로 붙이고 자리를 따라감
			local tag = UIKit.panel({ small = true, AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(128, 32), Parent = gui })
			UIKit.wash(tag, C.GOLD, 0.7, 1, 0).ZIndex = 0
			UIKit.label({ Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -34, 1, 0), Text = "배우기 가능", TextSize = 16, TextColor3 = C.GOLD, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = tag })
			diamond(tag, UDim2.new(0, 16, 0.5, 0), 8)
			button(tag)
			table.insert(made, tag)
			local function place()
				local a, s, o = menuCell.AbsolutePosition, menuCell.AbsoluteSize, gui.AbsolutePosition
				tag.Position = UDim2.fromOffset(a.X - o.X - 24, a.Y - o.Y + s.Y / 2)
			end
			place()
			local c1 = menuCell:GetPropertyChangedSignal("AbsolutePosition"):Connect(place)
			tag.Destroying:Connect(function()
				c1:Disconnect()
			end)
		end,
		B = function(n: number)
			local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -186), Size = UDim2.fromOffset(300, 34), BackgroundColor3 = Color3.fromRGB(12, 11, 14), BackgroundTransparency = 0.25, BorderSizePixel = 0, Parent = gui })
			new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.22, 0.1), NumberSequenceKeypoint.new(0.78, 0.1), NumberSequenceKeypoint.new(1, 1) }), Parent = f })
			for _, y in { 0, 1 } do
				local l = new("Frame", { AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, ZIndex = 2, Parent = f })
				new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = l })
			end
			UIKit.label({ Size = UDim2.fromScale(1, 1), Text = "스킬 배우기 가능", TextSize = 19, TextColor3 = C.GOLD, ZIndex = 3, Parent = f })
			diamond(f, UDim2.new(0, 62, 0.5, 0), 9)
			diamond(f, UDim2.new(1, -62, 0.5, 0), 9)
			button(f)
			table.insert(made, f)
		end,
		C = function(n: number)
			local f = UIKit.panel({ small = true, AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(336, 64), Size = UDim2.fromOffset(178, 44), Parent = gui })
			UIKit.wash(f, C.GOLD, 0.72, 1, 0).ZIndex = 0
			UIKit.icon(f, "skill", UDim2.fromOffset(12, 10), 24)
			UIKit.label({ Position = UDim2.fromOffset(44, 0), Size = UDim2.new(1, -50, 1, 0), Text = "스킬 배우기 가능", TextSize = 16, TextColor3 = C.GOLD, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = f })
			glow(f)
			button(f)
			table.insert(made, f)
		end,
	}
	local function refresh()
		local n = player:GetAttribute("LearnLeft") or 0
		local step = player:GetAttribute("BeginnerStep") or 0
		-- 튜토리얼 중에는 안내가 따로 있으니 안 띄움
		local want = if n > 0 and (player:GetAttribute("Job") or "") ~= "" and step > #Quests.beginner.steps then (workspace:GetAttribute("LearnLook") or "A") else nil
		if want == shown then
			return
		end
		shown = want
		for _, x in made do
			x:Destroy()
		end
		made = {}
		if want and MAKE[want] then
			MAKE[want](n)
		end
	end
	for _, a in { "LearnLeft", "Job", "BeginnerStep" } do
		player:GetAttributeChangedSignal(a):Connect(refresh)
	end
	workspace:GetAttributeChangedSignal("LearnLook"):Connect(refresh)
	task.defer(refresh)
end

return LearnHint
