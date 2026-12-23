-- 던전 한 판(런) 클라이언트 (12-02 시안 확정)
--   진행 표시: 위 가운데 검은 띠 + 금선 「N층 이름 | 남은 시간」(층별 제한 시간 없음, 30분 강제 귀환까지)
--   층 이름 연출 A: 화면 가운데 「제 N 층」 + 층 색 줄 사이 큰 이름, 글자 위로 광택이 쓱 지나감
--   쓰러짐: 진행 표시 띠가 붉게 「쓰러졌다 | 0:10 | 파티원이 일으켜 세울 수 있다」 + 가장자리 붉게 + 오른쪽 아래 「포기하고 광장으로」
--           파티원이 일으켜 세우는 중이면 금빛 「OO이 일으켜 세우는 중」 + 띠 아래 금줄이 차오름
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local MonsterLevels = require(ReplicatedStorage.Shared.Config.MonsterLevels)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Dungeon = require(ReplicatedStorage.Shared.Config.Dungeon)
local UIKit = require(ReplicatedStorage.Shared.UIKit)
local ScreenFx = require(script.Parent.ScreenFx)

local C = UIKit.C
local new = UIKit.new
local player = Players.LocalPlayer
local RunClient = {}

local RED = Color3.fromRGB(226, 104, 92)
local RED_LINE = Color3.fromRGB(168, 50, 44)
local LINE = Color3.fromRGB(138, 116, 72)

-- 층 이름 색(글자, 줄). 채도는 금색 수준으로 낮게
local FLOOR_COLORS = {
	["수정동굴"] = { Color3.fromRGB(198, 180, 238), Color3.fromRGB(110, 90, 160) },
	["고블린 숲"] = { Color3.fromRGB(184, 207, 148), Color3.fromRGB(102, 128, 74) },
	["짐승의 소굴"] = { Color3.fromRGB(224, 160, 126), Color3.fromRGB(138, 74, 54) },
	["망자의 땅"] = { Color3.fromRGB(196, 204, 196), Color3.fromRGB(94, 106, 98) },
	["바위사막"] = { C.GOLD, LINE },
	["대해"] = { Color3.fromRGB(170, 230, 220), Color3.fromRGB(60, 140, 130) },
	["순례자의 길"] = { Color3.fromRGB(214, 196, 168), Color3.fromRGB(120, 100, 80) },
	["천공의 탑"] = { Color3.fromRGB(190, 200, 226), Color3.fromRGB(92, 100, 128) },
	["대마경"] = { Color3.fromRGB(232, 138, 90), Color3.fromRGB(138, 58, 36) },
	["암흑대륙"] = { Color3.fromRGB(176, 168, 190), Color3.fromRGB(70, 60, 86) },
	["아이스록"] = { Color3.fromRGB(200, 228, 246), Color3.fromRGB(90, 130, 170) },
	["여명의 땅"] = { Color3.fromRGB(246, 214, 160), Color3.fromRGB(150, 110, 70) },
	["별무덤"] = { Color3.fromRGB(196, 190, 255), Color3.fromRGB(90, 70, 150) },
	["심연"] = { Color3.fromRGB(206, 170, 240), Color3.fromRGB(80, 44, 110) },
}

local function clock(sec: number): string
	sec = math.max(0, math.floor(sec + 0.5))
	return string.format("%d:%02d", sec // 60, sec % 60)
end

local function text(props)
	return UIKit.outline(UIKit.text(props))
end

-- 글자 위로 빛줄기가 지나가는 덧글자(같은 글자를 흰색으로 겹치고 그라데이션 투명도를 움직임)
local function addShine(label: TextLabel)
	local over = new("TextLabel", {
		Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = label.Text,
		FontFace = label.FontFace, TextSize = label.TextSize, TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = label.TextXAlignment, ZIndex = label.ZIndex + 1, Parent = label,
	})
	local grad = new("UIGradient", {
		Rotation = 20, Offset = Vector2.new(-1.2, 0),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.15),
			NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = over,
	})
	return over, grad
end

local function sweep(grad: UIGradient, times: number)
	task.spawn(function()
		for _ = 1, times do
			grad.Offset = Vector2.new(-1.2, 0)
			local tw = TweenService:Create(grad, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Offset = Vector2.new(1.2, 0) })
			tw:Play()
			tw.Completed:Wait()
			task.wait(0.35)
		end
	end)
end

local function hideOwnRevive(ch: Model)
	ch.DescendantAdded:Connect(function(d)
		if d:IsA("ProximityPrompt") and d.Name == "RevivePrompt" then
			d.Enabled = false -- 나는 나를 못 일으킨다(이 화면에서만 끔)
		end
	end)
end

function RunClient.start()
	if player.Character then
		hideOwnRevive(player.Character)
	end
	player.CharacterAdded:Connect(hideOwnRevive)

	local gui = new("ScreenGui", {
		Name = "RunHUD", ResetOnSpawn = false, IgnoreGuiInset = false, DisplayOrder = 3,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui"),
	})

	---------------------------------------------------------------- 진행 표시 띠
	local band = new("Frame", {
		Name = "Band", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(0, 36),
		AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.fromRGB(8, 8, 9), BackgroundTransparency = 0.18,
		BorderSizePixel = 0, Visible = false, Parent = gui,
	})
	-- 줄들은 띠에, 글자는 그 안의 Row(가로 정렬)에
	local topLine = new("Frame", { Name = "Top", Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = LINE, BorderSizePixel = 0, Parent = band })
	local botLine = new("Frame", { Name = "Bottom", Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = LINE, BorderSizePixel = 0, Parent = band })
	-- 일으켜 세우는 중: 띠 아래 금줄이 차오름
	local reviveTrack = new("Frame", { Name = "Revive", Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, 1), BackgroundColor3 = Color3.fromRGB(58, 42, 36), BorderSizePixel = 0, Visible = false, Parent = band })
	local reviveFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = reviveTrack })
	local row = new("Frame", { Name = "Row", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 36), BackgroundTransparency = 1, Parent = band })
	new("UIPadding", { PaddingLeft = UDim.new(0, 26), PaddingRight = UDim.new(0, 26), Parent = row })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	local function sep(order: number)
		return new("Frame", { LayoutOrder = order, Size = UDim2.fromOffset(1, 18), BackgroundColor3 = C.INNER, BorderSizePixel = 0, Parent = row })
	end
	local floorText = text({ LayoutOrder = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 30), TextSize = 16, RichText = true, Text = "", Parent = row })
	local sep1 = sep(2)
	local timeText = text({ LayoutOrder = 3, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 30), TextSize = 22, Text = "", Parent = row })
	local sep2 = sep(4)
	local hintText = text({ LayoutOrder = 5, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 30), TextSize = 13, TextColor3 = C.DIM, Text = "", Parent = row })
	-- 나침반(원작: 나침반으로 포탈 방향을 잡는다) — 띠 오른쪽 끝
	local sep3 = sep(6)
	local compassText = text({ LayoutOrder = 7, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 30), TextSize = 14, TextColor3 = C.DIM, Text = "", Parent = row })
	local DIR_LABEL = { "북", "북동", "동", "남동", "남", "남서", "서", "북서" }
	local scrambleAt, scrambleAngle = 0, 0

	-- 포기 버튼(쓰러졌을 때만)
	local giveUp, giveUpBtn = UIKit.button({
		Name = "GiveUp", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -24), Size = UDim2.fromOffset(210, 50),
		small = true, Text = "포기하고 광장으로", TextSize = 18, TextColor3 = C.GOLD, Visible = false, Parent = gui,
	})
	giveUpBtn.Activated:Connect(function()
		Remotes.RunAction:FireServer("giveup")
	end)

	---------------------------------------------------------------- 층 이름 연출
	-- 잠깐 떴다 사라지는 연출이라 크게(12-03 요청: 70 → 108). 좁은 화면에서는 UIScale 로 줄인다
	local title = new("CanvasGroup", {
		Name = "FloorTitle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(1160, 260),
		BackgroundTransparency = 1, GroupTransparency = 1, Visible = false, Parent = gui,
	})
	local titleFit = new("UIScale", { Parent = title })
	local function fitTitle()
		local vw = Workspace.CurrentCamera.ViewportSize.X
		titleFit.Scale = math.clamp(vw / 1240, 0.45, 1)
	end
	fitTitle()
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitTitle)
	local tSub = text({ Size = UDim2.new(1, 0, 0, 38), TextSize = 32, TextColor3 = C.DIM, Text = "", Parent = title })
	local tLine1 = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 54), Size = UDim2.fromOffset(780, 3), BorderSizePixel = 0, Parent = title })
	local tName = text({ Position = UDim2.fromOffset(0, 68), Size = UDim2.new(1, 0, 0, 114), TextSize = 108, Text = "", Parent = title })
	local tLine2 = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 194), Size = UDim2.fromOffset(780, 3), BorderSizePixel = 0, Parent = title })
	local shine, shineGrad = addShine(tName)
	local titleToken = 0

	local function showTitle(floor: number, name: string)
		local col = FLOOR_COLORS[name] or { C.GOLD, LINE }
		local lvText = MonsterLevels.floorText(floor, Workspace:GetAttribute("HardServer") == true) -- 12-23 층 권장 레벨
		tSub.Text = if lvText then string.format("제 %d 층  ·  %s", floor, lvText) else string.format("제 %d 층", floor)
		tName.Text = name
		shine.Text = name
		tName.TextColor3 = col[1]
		tLine1.BackgroundColor3 = col[2]
		tLine2.BackgroundColor3 = col[2]
		titleToken += 1
		local my = titleToken
		title.Visible = true
		title.GroupTransparency = 1
		TweenService:Create(title, TweenInfo.new(0.45), { GroupTransparency = 0 }):Play()
		task.delay(0.3, function()
			sweep(shineGrad, 2)
		end)
		task.delay(3.2, function()
			if my == titleToken then
				TweenService:Create(title, TweenInfo.new(0.7), { GroupTransparency = 1 }):Play()
				task.delay(0.7, function()
					if my == titleToken then
						title.Visible = false
					end
				end)
			end
		end)
	end

	---------------------------------------------------------------- 매 프레임
	local wasDowned = false
	RunService.RenderStepped:Connect(function()
		local endsAt = player:GetAttribute("RunEndsAt")
		if not endsAt then
			band.Visible = false
			giveUp.Visible = false
			if wasDowned then
				wasDowned = false
				ScreenFx.setDowned(false)
			end
			return
		end
		band.Visible = true
		local look = Workspace.CurrentCamera.CFrame.LookVector
		local angle = math.deg(math.atan2(look.X, -look.Z)) % 360 -- 북 = -Z
		if player:GetAttribute("Disoriented") then
			-- 3층 마녀의 숲 「방향치」(원작): 방향 감각이 사라진다 → 나침반이 제멋대로 돈다
			local tNow = os.clock()
			if tNow >= scrambleAt then
				scrambleAt = tNow + 0.25 + math.random() * 0.5
				scrambleAngle = math.random(0, 359)
			end
			angle = scrambleAngle
		end
		if player:GetAttribute("Floor5Field") == "MIRROR" then
			compassText.Text = "--" -- 불의 거울 [이면세계](원작): 나침반이 듣지 않는다
		else
			compassText.Text = string.format("%s %d°", DIR_LABEL[math.floor((angle + 22.5) / 45) % 8 + 1], math.floor(angle + 0.5))
		end
		local t = Workspace:GetServerTimeNow()
		local downedUntil = player:GetAttribute("DownedUntil")
		if downedUntil then
			if not wasDowned then
				wasDowned = true
				ScreenFx.setDowned(true)
			end
			local reviveBy = player:GetAttribute("ReviveBy")
			topLine.BackgroundColor3 = RED_LINE
			botLine.BackgroundColor3 = RED_LINE
			band.BackgroundColor3 = Color3.fromRGB(28, 6, 6)
			floorText.Text = "쓰러졌다"
			floorText.TextColor3 = RED
			timeText.Text = clock(downedUntil - t)
			sep1.BackgroundColor3 = Color3.fromRGB(122, 42, 34)
			sep2.BackgroundColor3 = Color3.fromRGB(122, 42, 34)
			sep3.BackgroundColor3 = Color3.fromRGB(122, 42, 34)
			if reviveBy then
				hintText.Text = reviveBy .. "이(가) 일으켜 세우는 중"
				hintText.TextColor3 = C.GOLD
				reviveTrack.Visible = true
				local started = player:GetAttribute("ReviveAt") or t
				reviveFill.Size = UDim2.fromScale(math.clamp((t - started) / Dungeon.REVIVE_HOLD, 0, 1), 1)
			else
				hintText.Text = "파티원이 일으켜 세울 수 있다"
				hintText.TextColor3 = C.DIM
				reviveTrack.Visible = false
			end
			hintText.Visible = true
			sep2.Visible = true
			giveUp.Visible = true
		else
			if wasDowned then
				wasDowned = false
				ScreenFx.setDowned(false)
			end
			topLine.BackgroundColor3 = LINE
			botLine.BackgroundColor3 = LINE
			band.BackgroundColor3 = Color3.fromRGB(8, 8, 9)
			sep1.BackgroundColor3 = C.INNER
			sep3.BackgroundColor3 = C.INNER
			floorText.TextColor3 = C.TEXT
			floorText.Text = (if workspace:GetAttribute("HardServer") then '<font color="#E0503C">하드</font>  ' else "") -- 하드 서버(12-11)
				.. string.format('<font color="#D6B46C">%d층</font>  %s', player:GetAttribute("RunFloor") or 1, player:GetAttribute("RunFloorName") or "")
			timeText.Text = clock(endsAt - t)
			hintText.Visible = false
			sep2.Visible = false
			reviveTrack.Visible = false
			giveUp.Visible = false
		end
	end)

	Remotes.RunEvent.OnClientEvent:Connect(function(e)
		if type(e) ~= "table" then
			return
		end
		if e.t == "floor" then
			showTitle(e.floor or 1, e.name or "")
		elseif e.t == "read" and type(e.text) == "string" then -- 비석·일기장 읽기(5층 불의 거울 등)
			local Dialogue = require(script.Parent.Dialogue)
			if not Dialogue.isOpen() then
				task.spawn(Dialogue.say, { name = e.name or "", title = e.title or "", color = Color3.fromRGB(200, 170, 130), text = e.text })
			end
		end -- 판 끝·일어남은 글로 설명하지 않는다(화면 변화로 충분)
	end)
end

return RunClient
