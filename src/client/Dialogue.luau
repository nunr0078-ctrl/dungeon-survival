-- NPC 대화창 (12-02 확정 A4 「영화식」): 화면 아래를 어둡게 깔고, 판 없이 이름·대사를 크게 쓰고, 선택지만 돌판.
-- 교관·퀘스트·상점 주인 등 모든 NPC 대화가 이 모듈 하나를 쓴다.
--
--   local i = Dialogue.ask({ name = "브론 하겐", title = "전사 교관", color = Color3..., text = "...",
--                            choices = { { text = "전사로 전직한다", primary = true }, { text = "다음에" } } })
--   -- 고른 번호(1부터)를 돌려준다. 닫히면 nil.
--   Dialogue.say({ name, title, color, text })  -- 선택지 없이 「다음」 하나
--
-- 대사는 한 글자씩 나오고(클릭·Space·Enter로 바로 다 보임), 다 나온 뒤 선택지가 뜬다. 숫자키 1~4로도 고른다.
-- 열려 있는 동안 HUD·전투 HUD를 숨기고 마우스를 풀어 준다.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UIKit = require(game:GetService("ReplicatedStorage").Shared.UIKit)
local TutorTag = require(script.Parent.TutorTag)
local ShoulderCamera = require(script.Parent.ShoulderCamera)

local player = Players.LocalPlayer
local K = UIKit.C
local new = UIKit.new
local L = Enum.TextXAlignment.Left

local Dialogue = {}

local CHAR_TIME = 0.022 -- 한 글자 나오는 시간
local W, H = 1100, 210
local NUM_KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four }

local current = nil -- 열려 있는 대화
local closedAt = 0 -- 마지막으로 닫힌 시각(닫는 키가 스킬로 새지 않게)

local function txt(props)
	return UIKit.outline(UIKit.text(props))
end

local function setHud(on: boolean)
	local pg = player:FindFirstChild("PlayerGui")
	if not pg then
		return
	end
	for _, n in { "HUD", "CombatHUD" } do
		local g = pg:FindFirstChild(n)
		if g then
			g.Enabled = on
		end
	end
end

local function build(opts)
	local gui = new("ScreenGui", {
		Name = "Dialogue", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 35,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui"),
	})
	local root = UIKit.fadeGroup({ Size = UDim2.fromScale(1, 1), Parent = gui })
	-- 화면 아래쪽만 어둡게
	local shade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, Parent = root })
	new("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 1),
			NumberSequenceKeypoint.new(0.75, 0.25), NumberSequenceKeypoint.new(1, 0.05),
		}),
		Parent = shade,
	})
	local box = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -40), Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Parent = root })
	local fit = new("UIScale", { Parent = box })
	local cam = workspace.CurrentCamera
	local function rescale()
		local vs = cam.ViewportSize
		fit.Scale = math.min(1, (vs.X - 32) / W)
	end
	rescale()
	local conns = { cam:GetPropertyChangedSignal("ViewportSize"):Connect(rescale) }

	local color = opts.color or K.GOLD
	local nameLbl = txt({ Size = UDim2.fromOffset(500, 40), Text = opts.name or "", TextSize = 32, TextColor3 = color, TextXAlignment = L, Parent = box })
	local titleLbl = txt({ Position = UDim2.fromOffset(0, 6), Size = UDim2.fromOffset(300, 40), Text = opts.title or "", TextSize = 19, TextColor3 = K.DIM, TextXAlignment = L, Parent = box })
	-- 12-16 밤: 글자 1.35배 뒤 이름 폭이 늦게 정해져 직함이 이름에 붙던 것 — 폭이 바뀔 때마다 다시 둔다
	local function placeTitle()
		titleLbl.Position = UDim2.fromOffset(nameLbl.TextBounds.X + 14, 6)
	end
	placeTitle()
	nameLbl:GetPropertyChangedSignal("TextBounds"):Connect(placeTitle)
	local line = new("Frame", { Position = UDim2.fromOffset(0, 48), Size = UDim2.fromOffset(640, 1), BackgroundColor3 = K.GOLD, BackgroundTransparency = 0.2, BorderSizePixel = 0, Parent = box })
	new("UIGradient", { Transparency = NumberSequence.new(0, 1), Parent = line })
	local body = txt({
		Position = UDim2.fromOffset(0, 64), Size = UDim2.fromOffset(680, 130), Text = opts.text or "", TextSize = 29,
		TextXAlignment = L, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, LineHeight = 1.25,
		MaxVisibleGraphemes = 0, Parent = box,
	})
	-- 12-10: 대사가 길면(번역된 말은 더 길어질 수 있음) 칸 밖으로 넘치지 않게 글자를 조금씩 줄인다
	do
		local TextService = game:GetService("TextService")
		local size = 29
		while size > 20 do
			local b = TextService:GetTextSize(body.Text, math.floor(size * require(script.Parent.TextScale).K + 0.5), Enum.Font.GothamBold, Vector2.new(680, 10000)) -- 12-16: 실제로 보이는 1.35배 크기로 잰다 -- 실제 글꼴과 비슷한 굵은 고딕으로 어림
			if b.Y * 1.25 <= 130 then
				break
			end
			size -= 1
		end
		body.TextSize = size
	end
	-- 선택지(대사가 다 나온 뒤 보인다)
	local choiceHolder = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 14 - math.max(0, #opts.choices - 4) * 56), Size = UDim2.fromOffset(320, 200), BackgroundTransparency = 1, Visible = false, Parent = box }) -- 선택지가 많으면 위로 올려 화면 밖으로 안 나가게
	local buttons = {}
	for i, c in opts.choices do
		local f = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, (i - 1) * 56), Size = UDim2.fromOffset(320, 48), Parent = choiceHolder })
		local wash = UIKit.wash(f, K.GOLD, 0.5, 1, 90)
		wash.Visible = c.primary == true
		local hover = UIKit.wash(f, K.GOLD, 0.75, 1, 90)
		hover.Visible = false
		local cl = txt({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -20, 1, -8), Text = c.text, TextSize = 21, TextScaled = true, Parent = f })
		new("UITextSizeConstraint", { MaxTextSize = 21, MinTextSize = 12, Parent = cl }) -- 12-17 사용자 「글자가 빠져나감」: 긴 선택지는 칸 안에 맞게 줄여 씀
		local b = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5, Parent = f })
		UIKit.hover(f, b)
		TutorTag.set(f, "dlg_" .. c.text) -- 튜토리얼 안내: 대화 선택지
		table.insert(conns, b.MouseEnter:Connect(function()
			hover.Visible = true
		end))
		table.insert(conns, b.MouseLeave:Connect(function()
			hover.Visible = false
		end))
		buttons[i] = b
	end
	return {
		gui = gui, root = root, body = body, choiceHolder = choiceHolder,
		buttons = buttons, conns = conns, nameLbl = nameLbl, titleLbl = titleLbl,
	}
end

-- 대화를 열고, 고른 선택지 번호를 돌려줄 때까지 기다린다(닫히면 nil)
function Dialogue.ask(opts)
	if current then
		current.finish(nil)
	end
	opts.choices = opts.choices or { { text = "다음", primary = true } }
	local ui = build(opts)
	local done = Instance.new("BindableEvent")
	local result = nil
	local finished, typing = false, true
	local d = {}
	current = d

	setHud(false)
	ShoulderCamera.pushUI()
	UIKit.fadeIn(ui.root)

	local total = utf8.len(ui.body.Text) or #ui.body.Text
	local function showAll()
		if not typing then
			return
		end
		typing = false
		ui.body.MaxVisibleGraphemes = -1
		ui.choiceHolder.Visible = true
		UIKit.fadeIn(ui.choiceHolder) -- 선택지는 따로 부드럽게
	end
	task.spawn(function()
		for i = 1, total do
			if not typing or finished then
				return
			end
			ui.body.MaxVisibleGraphemes = i
			task.wait(CHAR_TIME)
		end
		showAll()
	end)

	function d.finish(choice)
		if finished then
			return
		end
		finished = true
		typing = false
		result = choice
		for _, c in ui.conns do
			c:Disconnect()
		end
		if current == d then
			current = nil
		end
		closedAt = os.clock()
		UIKit.fadeOut(ui.root, function()
			ui.gui:Destroy()
		end)
		task.delay(UIKit.FADE_OUT.Time, function()
			if not current then
				setHud(true)
			end
		end)
		ShoulderCamera.popUI()
		done:Fire()
	end

	for i, b in ui.buttons do
		table.insert(ui.conns, b.Activated:Connect(function()
			if not typing then
				d.finish(i)
			end
		end))
	end
	-- 화면 아무 데나 누르면 대사를 바로 다 보여 준다
	local skip = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 0, Parent = ui.root })
	table.insert(ui.conns, skip.Activated:Connect(showAll))
	table.insert(ui.conns, UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local k = input.KeyCode
		if k == Enum.KeyCode.Space or k == Enum.KeyCode.Return then
			showAll()
		elseif not typing then
			local n = table.find(NUM_KEYS, k)
			if n and ui.buttons[n] then
				d.finish(n)
			end
		end
	end))

	done.Event:Wait()
	done:Destroy()
	return result
end

-- 선택지 없이 「다음」 하나
function Dialogue.say(opts)
	opts.choices = { { text = "다음", primary = true } }
	return Dialogue.ask(opts)
end

-- 열린 대화를 강제로 닫기(멀어졌을 때 등)
function Dialogue.close()
	if current then
		current.finish(nil)
	end
end

-- 열려 있거나 방금 닫혔으면 true: 선택지를 고른 숫자키가 같은 순간 스킬 키로 처리되지 않게 막는다
function Dialogue.isOpen(): boolean
	return current ~= nil or os.clock() - closedAt < 0.25
end

return Dialogue
