-- 조작 안내 (12-10 사용자: 조작키를 알려 주기)
-- 초보자 퀘스트의 스킬 써 보기 → 구르기 → 던전 사냥 단계 동안 오른쪽에 조작 안내 판을 띄운다.
-- 해 본 조작에는 체크가 켜지고, 퀘스트가 던전 밖 단계로 넘어가거나 닫기(X)를 누르면 사라진다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Quests = require(ReplicatedStorage.Shared.Config.Quests)

local player = Players.LocalPlayer
local C = UIKit.C
local new = UIKit.new

local ControlsGuide = {}

-- { 키, 설명, 해 보면 체크할 이름? }
local ROWS = {
	{ "좌클릭", "기본 공격 (누르고 있으면 계속 · 궁수는 당기기)", "attack" },
	{ "1~6 · Z X C", "스킬 (스킬 바 칸 번호)", "skill" },
	{ "Q", "구르기 — 피할 때 (기력을 쓴다)", "dodge" },
	{ "Ctrl 누른 채", "달리기", "sprint" },
	{ "R · T", "빠른 칸 소모품 (물약)" },
	{ "I · K · J · L", "가방 · 장비 · 스탯 · 정수" },
	{ "포탈 앞 F 꾹", "던전이 끝날 때까지 기다리기 → 광장으로" },
}
ControlsGuide.ROWS = ROWS -- 설정 창 「키 안내」도 같은 줄을 쓴다(12-10)

local gui: ScreenGui? = nil
local checks: { [string]: Frame } = {}
local closedByUser = false

local function inDungeonStep(): boolean -- 이름은 그대로, 지금은 「안내판을 띄울 단계」(스킬·구르기·사냥)
	local step = Quests.beginner.steps[player:GetAttribute("BeginnerStep") or 0]
	return step ~= nil and Quests.beginner.guideSteps[step.id] == true
end

local function mark(name: string)
	local c = checks[name]
	if c and not c.Visible then
		c.Visible = true
	end
end

local function build()
	local g = new("ScreenGui", { Name = "ControlsGuide", ResetOnSpawn = false, DisplayOrder = 5, Parent = player:WaitForChild("PlayerGui") })
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local rowH = 30
	local h = 48 + #ROWS * rowH + 34
	local p = UIKit.panel({ Name = "Panel", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -150, 0, 110), Size = UDim2.fromOffset(380, h), Parent = g })
	UIKit.header(p, "조작 안내", 38, 21)
	local x = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(28, 28), BackgroundTransparency = 1,
		Text = "X", TextSize = 18, TextColor3 = C.DIM, Font = Enum.Font.GothamBold, ZIndex = 5, Parent = p,
	})
	x.Activated:Connect(function()
		closedByUser = true
		g:Destroy()
		gui = nil
	end)
	for i, r in ROWS do
		local y = 48 + (i - 1) * rowH
		local box = new("Frame", { Position = UDim2.fromOffset(14, y + 6), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = C.WELL, BorderSizePixel = 0, ZIndex = 3, Parent = p })
		new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = box })
		if r[3] then
			local tick = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = C.GOOD, BorderSizePixel = 0, ZIndex = 4, Visible = false, Parent = box })
			checks[r[3]] = tick
		else
			box.BackgroundTransparency = 1
			new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(6, 6), Rotation = 45, BackgroundColor3 = C.DIM, BorderSizePixel = 0, ZIndex = 4, Parent = box })
		end
		UIKit.outline(UIKit.text({
			Position = UDim2.fromOffset(38, y), Size = UDim2.fromOffset(112, rowH), Text = r[1], TextSize = 17, TextColor3 = C.GOLD,
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = p,
		}))
		UIKit.outline(UIKit.text({
			Position = UDim2.fromOffset(150, y), Size = UDim2.fromOffset(222, rowH), Text = r[2], TextSize = 16, TextColor3 = C.TEXT,
			TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, ZIndex = 3, Parent = p,
		}))
	end
	UIKit.outline(UIKit.text({
		Position = UDim2.fromOffset(14, h - 34), Size = UDim2.new(1, -28, 0, 26),
		Text = if touch then "휴대폰: 오른쪽 아래 버튼으로 공격·스킬·구르기" else "왼쪽 위 퀘스트 목표를 따라가 보자",
		TextSize = 15, TextColor3 = C.DIM, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = p,
	}))
	UIKit.fadeIn(p)
	return g
end

local function refresh()
	if inDungeonStep() then
		if not gui and not closedByUser then
			checks = {}
			gui = build()
		end
	elseif gui then
		local g = gui
		gui = nil
		local p = g:FindFirstChild("Panel")
		if p then
			UIKit.fadeOut(p :: GuiObject, function()
				g:Destroy()
			end)
		else
			g:Destroy()
		end
	end
	if not inDungeonStep() then
		closedByUser = false -- 다음에 다시 던전 단계가 되면 또 보여 줌
	end
end

function ControlsGuide.start()
	for _, name in { "BeginnerStep", "RunEndsAt" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()
	-- 해 본 조작 체크(안내 판이 떠 있을 때만 의미 있음)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not gui then
			return
		end
		local k = input.KeyCode
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			mark("attack")
		elseif k == Enum.KeyCode.Q then
			mark("dodge")
		elseif k == Enum.KeyCode.LeftControl then
			mark("sprint")
		elseif (k.Value >= Enum.KeyCode.One.Value and k.Value <= Enum.KeyCode.Six.Value) or k == Enum.KeyCode.Z or k == Enum.KeyCode.X or k == Enum.KeyCode.C then
			mark("skill")
		end
	end)
end

return ControlsGuide
