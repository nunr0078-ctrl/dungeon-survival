-- 개수 고르기(12-16 밤 사용자 「버리거나 팔 때 몇 개인지 숫자로 — 1개 아니면 다는 말이 안 된다」)
--   [−] [숫자 칸(직접 입력)] [+]  · Shift 누른 채 −/+ 는 10개씩. 상점 「사기」 줄의 −/숫자/+ 와 같은 모양.
--   QtyBox.create(parent, pos, value, max, onChange) → 틀(Frame). onChange(새 값)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UIKit = require(ReplicatedStorage.Shared.UIKit)

local new = UIKit.new
local C = UIKit.C

local QtyBox = {}
QtyBox.W = 32 + 4 + 52 + 4 + 32 -- 전체 너비

local function small(parent, x: number, text: string, enabled: boolean, onClick)
	local f = UIKit.panel({ small = true, Position = UDim2.fromOffset(x, 0), Size = UDim2.new(0, 32, 1, 0), Parent = parent })
	if not enabled then
		f.BackgroundTransparency = 0.35
	end
	UIKit.text({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = 18, TextColor3 = if enabled then C.TEXT else C.DIM, Parent = f })
	if enabled then
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = f })
		UIKit.hover(f, hit)
		hit.Activated:Connect(onClick)
	end
	return f
end

function QtyBox.create(parent: Instance, pos: UDim2, value: number, max: number, onChange: (number) -> (), height: number?)
	max = math.max(1, max)
	value = math.clamp(math.floor(value), 1, max)
	local holder = new("Frame", { Position = pos, Size = UDim2.fromOffset(QtyBox.W, height or 34), BackgroundTransparency = 1, Parent = parent })
	local function step(d: number)
		local shift = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
		onChange(math.clamp(value + d * (if shift then 10 else 1), 1, max))
	end
	small(holder, 0, "−", value > 1, function()
		step(-1)
	end)
	local box = UIKit.panel({ small = true, Position = UDim2.fromOffset(36, 0), Size = UDim2.new(0, 52, 1, 0), Parent = holder })
	local tb = new("TextBox", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = tostring(value), TextSize = 17, TextColor3 = C.GOLD,
		FontFace = UIKit.Font,
		ClearTextOnFocus = true, PlaceholderText = tostring(value), PlaceholderColor3 = C.DIM, ZIndex = 6, Parent = box,
	})
	tb.FocusLost:Connect(function()
		local n = tonumber((string.gsub(tb.Text, "[^%d]", "")))
		if n then
			onChange(math.clamp(math.floor(n), 1, max))
		else
			tb.Text = tostring(value)
		end
	end)
	small(holder, 92, "+", value < max, function()
		step(1)
	end)
	return holder
end

return QtyBox
