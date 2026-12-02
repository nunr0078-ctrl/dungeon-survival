-- 전투 화면·입력: 체력/영혼력/기력 바, 스킬 바 6칸, 기본 공격·회피 버튼, 피해 숫자, 이펙트
-- PC: 좌클릭 기본 공격(누르고 있으면 연속), 1~6 스킬, Q/왼쪽 Ctrl 회피. 모바일: 오른쪽 버튼.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local UITheme = require(ReplicatedStorage.Shared.Config.UITheme)
local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local player = Players.LocalPlayer
local CombatClient = {}

local PANEL = Color3.fromRGB(22, 20, 28)
local CARD = Color3.fromRGB(38, 35, 48)
local HP_COLOR = Color3.fromRGB(220, 70, 70)
local SOUL_COLOR = Color3.fromRGB(90, 150, 255)
local STAMINA_COLOR = Color3.fromRGB(235, 200, 80)
local SLOTS = Progression.SKILL_BAR_SLOTS

local function new(className: string, props: { [string]: any }, children: { Instance }?)
	local inst = Instance.new(className)
	for k, v in props do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	for _, c in children or {} do
		c.Parent = inst
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

local function corner(r: number)
	return new("UICorner", { CornerRadius = UDim.new(0, r) })
end

local function label(props)
	props.BackgroundTransparency = 1
	props.FontFace = props.FontFace or UITheme.Bold
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	return new("TextLabel", props)
end

---------------------------------------------------------------- 로컬 이펙트
local fxFolder = new("Folder", { Name = "LocalFX", Parent = Workspace })

local function fxPart(props)
	props.Anchored = true
	props.CanCollide = false
	props.CanQuery = false
	props.CanTouch = false
	props.Material = Enum.Material.Neon
	props.Parent = fxFolder
	return new("Part", props)
end

local function fadeOut(part: BasePart, dur: number, goal: { [string]: any }?)
	local g = goal or {}
	g.Transparency = 1
	TweenService:Create(part, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), g):Play()
	Debris:AddItem(part, dur + 0.1)
end

local function playDisc(pos: Vector3, r: number, color: Color3, dur: number)
	local p = fxPart({
		Shape = Enum.PartType.Cylinder, Color = color, Transparency = 0.45,
		Size = Vector3.new(0.3, 1, 1), CFrame = CFrame.new(pos + Vector3.new(0, -1.8, 0)) * CFrame.Angles(0, 0, math.pi / 2),
	})
	fadeOut(p, dur, { Size = Vector3.new(0.3, r * 2, r * 2) })
end

local function playBurst(pos: Vector3, r: number, color: Color3, dur: number)
	local p = fxPart({
		Shape = Enum.PartType.Ball, Color = color, Transparency = 0.35,
		Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(pos),
	})
	fadeOut(p, dur, { Size = Vector3.new(r * 2, r * 2, r * 2) })
end

local function playSlash(pos: Vector3, dir: Vector3, range: number, big: boolean, color: Color3)
	local len = math.max(range * 0.8, 4)
	local p = fxPart({
		Color = color, Transparency = 0.25,
		Size = Vector3.new(len, 0.25, if big then 2.6 else 1.4),
		CFrame = CFrame.lookAt(pos + dir * (len * 0.55), pos + dir * 20) * CFrame.Angles(0, math.pi / 2, 0),
	})
	fadeOut(p, 0.18)
end

local function popNumber(pos: Vector3, text: string, color: Color3, size: number)
	local anchor = fxPart({
		Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(pos + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)),
	})
	local gui = new("BillboardGui", {
		Size = UDim2.fromOffset(120, 40), AlwaysOnTop = true, Adornee = anchor, Parent = anchor,
	})
	local lbl = label({
		Size = UDim2.fromScale(1, 1), Text = text, TextSize = size, TextColor3 = color, TextStrokeTransparency = 0.4, Parent = gui,
	})
	TweenService:Create(anchor, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { Position = anchor.Position + Vector3.new(0, 3, 0) }):Play()
	TweenService:Create(lbl, TweenInfo.new(0.7), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 0.8)
end

local function applyDash(dir: Vector3, dist: number, dur: number)
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local att = Instance.new("Attachment")
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	lv.MaxAxesForce = Vector3.new(1e7, 0, 1e7)
	lv.VectorVelocity = Vector3.new(dir.X, 0, dir.Z).Unit * (dist / dur)
	lv.Parent = root
	task.delay(dur, function()
		lv:Destroy()
		att:Destroy()
	end)
end

---------------------------------------------------------------- 화면
function CombatClient.start()
	local gui = new("ScreenGui", { Name = "CombatHUD", ResetOnSpawn = false, IgnoreGuiInset = true, Parent = player:WaitForChild("PlayerGui") })

	-- 바(체력·영혼력·기력): 화면 아래 가운데
	local bottom = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(6 * 58, 130),
		BackgroundTransparency = 1, Parent = gui,
	})

	local function bar(y: number, h: number, color: Color3)
		local back = new("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = Color3.fromRGB(30, 27, 38), BorderSizePixel = 0, Parent = bottom }, { corner(4) })
		local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0, Parent = back }, { corner(4) })
		local txt = label({ Size = UDim2.fromScale(1, 1), TextSize = math.max(h - 4, 9), TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.6, Parent = back })
		return back, fill, txt
	end
	local hpBack, hpFill, hpText = bar(0, 18, HP_COLOR)
	local soulBack, soulFill, soulText = bar(22, 12, SOUL_COLOR)
	local stBack, stFill = bar(38, 8, STAMINA_COLOR)

	-- 스킬 바 6칸
	local row = new("Frame", { Position = UDim2.fromOffset(0, 52), Size = UDim2.fromOffset(6 * 58, 56), BackgroundTransparency = 1, Parent = bottom })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), Parent = row })
	local slots = {}
	for i = 1, SLOTS do
		local frame = new("Frame", { Size = UDim2.fromOffset(54, 54), BackgroundColor3 = CARD, BorderSizePixel = 0, LayoutOrder = i, Parent = row }, { corner(8), new("UIStroke", { Color = Color3.fromRGB(80, 75, 100), Thickness = 1 }) })
		local nameLbl = label({ Size = UDim2.new(1, -4, 0, 28), Position = UDim2.fromOffset(2, 12), TextSize = 12, TextWrapped = true, Parent = frame })
		label({ Size = UDim2.fromOffset(14, 12), Position = UDim2.fromOffset(4, 1), Text = tostring(i), TextSize = 11, TextColor3 = Color3.fromRGB(200, 195, 215), TextXAlignment = Enum.TextXAlignment.Left, Parent = frame })
		local costLbl = label({ Size = UDim2.fromOffset(30, 12), Position = UDim2.new(1, -32, 1, -13), TextSize = 11, TextColor3 = SOUL_COLOR, TextXAlignment = Enum.TextXAlignment.Right, Parent = frame })
		local cdOverlay = new("Frame", { Size = UDim2.fromScale(1, 0), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4, BorderSizePixel = 0, Parent = frame }, { corner(8) })
		local cdText = label({ Size = UDim2.fromScale(1, 1), TextSize = 16, Parent = frame })
		local btn = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = frame })
		slots[i] = { frame = frame, name = nameLbl, cost = costLbl, overlay = cdOverlay, cdText = cdText, btn = btn, id = "" }
	end

	-- 오른쪽 아래 버튼: 기본 공격(크게), 회피
	local attackBtn = new("TextButton", {
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -150, 1, -26), Size = UDim2.fromOffset(84, 84),
		BackgroundColor3 = Color3.fromRGB(200, 80, 70), Text = "공격", TextSize = 20, FontFace = UITheme.Bold, TextColor3 = Color3.new(1, 1, 1), Parent = gui,
	}, { corner(42) })
	local dodgeBtn = new("TextButton", {
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -250, 1, -26), Size = UDim2.fromOffset(58, 58),
		BackgroundColor3 = Color3.fromRGB(70, 110, 170), Text = "회피", TextSize = 16, FontFace = UITheme.Bold, TextColor3 = Color3.new(1, 1, 1), Parent = gui,
	}, { corner(29) })
	local dodgeCd = new("Frame", { Size = UDim2.fromScale(1, 0), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4, BorderSizePixel = 0, Parent = dodgeBtn }, { corner(29) })

	local hurtFlash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(200, 30, 30), BackgroundTransparency = 1, BorderSizePixel = 0, Active = false, Parent = gui })

	local toast = label({
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -150), Size = UDim2.fromOffset(260, 28),
		BackgroundColor3 = PANEL, BackgroundTransparency = 1, TextTransparency = 1, TextSize = 15, Parent = gui,
	})
	corner(8).Parent = toast
	local toastToken = 0
	local function say(text: string)
		toastToken += 1
		local mine = toastToken
		toast.Text = text
		toast.BackgroundTransparency = 0.25
		toast.TextTransparency = 0
		task.delay(1.6, function()
			if toastToken == mine then
				TweenService:Create(toast, TweenInfo.new(0.3), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			end
		end)
	end

	---------------------------------------------------------------- 상태
	local cooldowns: { [string]: { t0: number, dur: number } } = {}

	local function jobData()
		return Jobs.list[player:GetAttribute("Job") or ""]
	end

	local function slotSkill(i: number)
		local job = player:GetAttribute("Job") or ""
		local id = player:GetAttribute("Slot" .. i) or ""
		if id == "" or job == "" then
			return nil
		end
		return Jobs.getSkill(job, id)
	end

	local function refreshBars()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hp, maxHp = hum and hum.Health or 0, hum and hum.MaxHealth or 1
		hpFill.Size = UDim2.fromScale(math.clamp(hp / math.max(maxHp, 1), 0, 1), 1)
		hpText.Text = string.format("%d / %d", math.ceil(hp), math.ceil(maxHp))
		local soul, soulMax = player:GetAttribute("Soul") or 0, player:GetAttribute("SoulMax") or 1
		soulFill.Size = UDim2.fromScale(math.clamp(soul / math.max(soulMax, 1), 0, 1), 1)
		soulText.Text = string.format("%d / %d", soul, soulMax)
		local stMax = player:GetAttribute("StaminaMax") or 0
		stBack.Visible = stMax > 0
		if stMax > 0 then
			stFill.Size = UDim2.fromScale(math.clamp((player:GetAttribute("Stamina") or 0) / stMax, 0, 1), 1)
		end
	end

	local function refreshSlots()
		local level = player:GetAttribute("Level") or 1
		local soul = player:GetAttribute("Soul") or 0
		for i = 1, SLOTS do
			local s = slots[i]
			local skill = slotSkill(i)
			s.id = skill and skill.id or ""
			if skill then
				s.name.Text = skill.name
				s.cost.Text = tostring(skill.cost)
				local usable = level >= skill.unlock and Combat.IMPLEMENTED_SKILLS[skill.id]
				s.name.TextTransparency = usable and 0 or 0.6
				s.frame.BackgroundColor3 = if usable and soul >= skill.cost then CARD else Color3.fromRGB(28, 26, 34)
			else
				s.name.Text = ""
				s.cost.Text = ""
				s.frame.BackgroundColor3 = Color3.fromRGB(28, 26, 34)
			end
		end
	end

	local function updateCooldowns()
		local now = os.clock()
		for i = 1, SLOTS do
			local s = slots[i]
			local cd = cooldowns[s.id]
			if cd and now - cd.t0 < cd.dur then
				local left = cd.dur - (now - cd.t0)
				s.overlay.Size = UDim2.fromScale(1, left / cd.dur)
				s.cdText.Text = if left >= 1 then tostring(math.ceil(left)) else string.format("%.1f", left)
			else
				s.overlay.Size = UDim2.fromScale(1, 0)
				s.cdText.Text = ""
			end
		end
		local dc = cooldowns["DODGE"]
		if dc and now - dc.t0 < dc.dur then
			dodgeCd.Size = UDim2.fromScale(1, (dc.dur - (now - dc.t0)) / dc.dur)
		else
			dodgeCd.Size = UDim2.fromScale(1, 0)
		end
	end

	---------------------------------------------------------------- 입력
	local function ready(): boolean
		return (player:GetAttribute("Job") or "") ~= "" and player:GetAttribute("DataLoaded") == true and player.Character ~= nil
	end

	local function aimInfo()
		local cam = Workspace.CurrentCamera
		local look = cam.CFrame.LookVector
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { player.Character, fxFolder, Workspace:FindFirstChild("Monsters"), Workspace:FindFirstChild("CombatFX") }
		local res = Workspace:Raycast(cam.CFrame.Position, look * 120, params)
		local point = if res then res.Position else cam.CFrame.Position + look * 60
		return look, point
	end

	local function send(kind: string, arg: any)
		if not ready() then
			return
		end
		local look, point = aimInfo()
		Remotes.CombatAction:FireServer(kind, arg, look, point)
	end

	local function useSlot(i: number)
		local s = slots[i]
		if s.id == "" then
			return
		end
		if not Combat.IMPLEMENTED_SKILLS[s.id] then
			say("준비 중인 스킬")
			return
		end
		send("skill", i)
	end

	local function dodge()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local dir = nil
		if hum and hum.MoveDirection.Magnitude > 0.1 then
			dir = hum.MoveDirection
		end
		send("dodge", dir)
	end

	local mouseHeld = false -- 월드를 좌클릭으로 누르고 있음
	local buttonHeld = false -- 화면의 공격 버튼을 누르고 있음 (마우스·터치)
	local keyToSlot = {
		[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3,
		[Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6,
	}

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			mouseHeld = true
		elseif keyToSlot[input.KeyCode] then
			useSlot(keyToSlot[input.KeyCode])
		elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.LeftControl then
			dodge()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			mouseHeld = false
			buttonHeld = false
		elseif input.UserInputType == Enum.UserInputType.Touch then
			buttonHeld = false
		end
	end)
	attackBtn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			buttonHeld = true
		end
	end)
	dodgeBtn.Activated:Connect(dodge)
	for i = 1, SLOTS do
		slots[i].btn.Activated:Connect(function()
			useSlot(i)
		end)
	end

	local lastAttackSend = 0
	RunService.Heartbeat:Connect(function()
		if mouseHeld or buttonHeld then
			local now = os.clock()
			if now - lastAttackSend >= 0.12 then
				lastAttackSend = now
				send("basic")
			end
		end
	end)

	---------------------------------------------------------------- 서버 이벤트
	Remotes.CombatEvent.OnClientEvent:Connect(function(e)
		if type(e) ~= "table" then
			return
		end
		local t = e.t
		if t == "cd" then
			cooldowns[e.id] = { t0 = os.clock(), dur = e.dur }
		elseif t == "dmg" then
			popNumber(e.pos, tostring(e.a) .. (e.c and "!" or ""), if e.c then Color3.fromRGB(255, 220, 70) else Color3.new(1, 1, 1), if e.c then 26 else 19)
		elseif t == "hurt" then
			popNumber(e.pos, "-" .. e.a, Color3.fromRGB(255, 90, 90), 20)
			hurtFlash.BackgroundTransparency = 0.7
			TweenService:Create(hurtFlash, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
		elseif t == "poisoned" then
			popNumber(e.pos, "-" .. e.a, Color3.fromRGB(130, 220, 90), 16)
		elseif t == "dodged" then
			popNumber(e.pos, "회피!", Color3.fromRGB(150, 220, 255), 20)
		elseif t == "dash" then
			applyDash(e.dir, e.dist, e.dur)
		elseif t == "note" then
			say(e.text)
		elseif t == "reward" then
			say(string.format("+%d EXP  +%d G", e.exp, e.gold))
		elseif t == "disc" then
			playDisc(e.pos, e.r, e.color, e.dur)
		elseif t == "burst" then
			playBurst(e.pos, e.r, e.color, e.dur)
		elseif t == "slash" then
			playSlash(e.pos, e.dir, e.range or 7, e.big == true, e.color or Color3.new(1, 1, 1))
		end
	end)

	player.AttributeChanged:Connect(function()
		refreshBars()
		refreshSlots()
		local job = jobData()
		if job then
			attackBtn.BackgroundColor3 = job.color
		end
	end)
	RunService.RenderStepped:Connect(function()
		refreshBars()
		updateCooldowns()
	end)
	refreshBars()
	refreshSlots()
end

return CombatClient
