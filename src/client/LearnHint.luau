-- 「스킬 배우기 가능」 알림(12-23 사용자 「스킬 배울 수 있을 때 띄워주면 좋을 듯 — 사람들은 모르니까」) — 배울 칸(LearnLeft)이 남아 있는 동안 떠 있고 누르면 스킬 창
--   시안 B 확정: 체력 막대 바로 위 가운데 금빛 띠. 떠 있는 동안 알림(Toast)은 한 줄 위에서 뜬다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Quests = require(ReplicatedStorage.Shared.Config.Quests)

local Toast = require(script.Parent.Toast)

local new = UIKit.new
local C = UIKit.C
local player = Players.LocalPlayer

local LearnHint = {}

function LearnHint.start(gui: ScreenGui, open: () -> ())
	local made: { Instance } = {}
	local shown = false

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
	local function make()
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
	end
	local function refresh()
		local n = player:GetAttribute("LearnLeft") or 0
		local step = player:GetAttribute("BeginnerStep") or 0
		-- 튜토리얼 중에는 안내가 따로 있으니 안 띄움
		local want = n > 0 and (player:GetAttribute("Job") or "") ~= "" and step > #Quests.beginner.steps
		if want == shown then
			return
		end
		shown = want
		for _, x in made do
			x:Destroy()
		end
		made = {}
		if want then
			make()
		end
		Toast.lift(if want then 42 else 0)
	end
	for _, a in { "LearnLeft", "Job", "BeginnerStep" } do
		player:GetAttributeChangedSignal(a):Connect(refresh)
	end
	task.defer(refresh)
end

return LearnHint
