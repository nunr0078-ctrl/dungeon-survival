-- 전투 화면·입력: 체력/영혼력/기력 바, 스킬 바 6칸, 기본 공격·회피 버튼, 피해 숫자, 이펙트
-- PC: 좌클릭 기본 공격(누르고 있으면 연속), 1~6 스킬, Q 회피, 왼쪽 Ctrl 누르고 있으면 달리기(기력 소모). 모바일: 오른쪽 버튼.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local UITheme = require(ReplicatedStorage.Shared.Config.UITheme)
local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Essences = require(ReplicatedStorage.Shared.Config.Essences)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Dialogue = require(script.Parent.Dialogue)
local Window = require(script.Parent.Window)
local Toast = require(script.Parent.Toast)
local SkillIcon = require(script.Parent.SkillIcon)
local SmithClient = require(script.Parent.SmithClient)
local Consumables = require(ReplicatedStorage.Shared.Config.Consumables)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local Sfx = require(script.Parent.Sfx)
local ScreenFx = require(script.Parent.ScreenFx)
local Vfx = require(script.Parent.Vfx)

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

-- 효과에 잠깐 빛(던전이 어두워서 폭발·번개가 주변을 밝힌다)
local function flashLight(p: BasePart, color: Color3, range: number, brightness: number, dur: number)
	local l = new("PointLight", { Color = color, Range = math.clamp(range, 6, 30), Brightness = brightness, Shadows = false, Parent = p })
	TweenService:Create(l, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
end

local function playBurst(pos: Vector3, r: number, color: Color3, dur: number)
	local p = fxPart({
		Shape = Enum.PartType.Ball, Color = color, Transparency = 0.35,
		Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(pos),
	})
	if r >= 2.5 then
		flashLight(p, color, r * 3, 2, dur + 0.15)
	end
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

-- 두 점을 잇는 막대(번개·광선·불벽·운석 꼬리). hold 동안 그대로 있다가 dur 동안 사라진다
local function playBeam(a: Vector3, b: Vector3, w: number, h: number, color: Color3, hold: number, dur: number)
	local d = b - a
	if d.Magnitude < 0.05 then
		return
	end
	local up = if math.abs(d.Unit.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
	local p = fxPart({
		Color = color, Transparency = 0.25,
		Size = Vector3.new(w, h, d.Magnitude), CFrame = CFrame.lookAt((a + b) / 2, b, up),
	})
	flashLight(p, color, math.min(d.Magnitude, 20), if hold > 0 then 1.2 else 1.8, hold + dur)
	if hold > 0 then
		task.delay(hold, function()
			if p.Parent then
				fadeOut(p, dur)
			end
		end)
	else
		fadeOut(p, dur)
	end
end

-- 바닥에 깔리는 원(중력장·운석 경고). hold 동안 유지 후 dur 동안 사라진다
local function playZone(pos: Vector3, r: number, color: Color3, hold: number, dur: number)
	local p = fxPart({
		Shape = Enum.PartType.Cylinder, Color = color, Transparency = 0.6,
		Size = Vector3.new(0.25, r * 2, r * 2), CFrame = CFrame.new(pos + Vector3.new(0, -2.2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
	})
	task.delay(hold, function()
		if p.Parent then
			fadeOut(p, dur)
		end
	end)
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

	-- 바(체력·영혼력·기력) + 스킬 바: 화면 아래 가운데 (UIKit 돌판 스타일)
	local K = UIKit.C
	local SLOT_SIZE, SLOT_GAP = 62, 8
	local width = SLOTS * SLOT_SIZE + (SLOTS - 1) * SLOT_GAP
	local bottom = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(width, 76 + 14 + SLOT_SIZE),
		BackgroundTransparency = 1, Parent = gui,
	})
	local hpBar = UIKit.bar({ Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 24), Color = K.HP, TextSize = 16, Parent = bottom })
	local soulBar = UIKit.bar({ Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 19), Color = K.SOUL, TextSize = 14, Parent = bottom })
	local stBar = UIKit.bar({ Position = UDim2.fromOffset(0, 55), Size = UDim2.new(1, 0, 0, 19), Color = K.STAMINA, TextSize = 14, Parent = bottom })

	-- 스킬 바 9칸(1~6 + Z·X·C): 번호(왼쪽 위) · 영혼력 소모(오른쪽 위) · 이름(아래), 쿨타임이면 칸 전체가 어두워지고 남은 시간이 가운데
	local row = new("Frame", { Position = UDim2.fromOffset(0, 76 + 14), Size = UDim2.new(1, 0, 0, SLOT_SIZE), BackgroundTransparency = 1, Parent = bottom })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, SLOT_GAP), Parent = row })
	local slots = {}
	for i = 1, SLOTS do
		local frame = UIKit.panel({ small = true, Size = UDim2.fromOffset(SLOT_SIZE, SLOT_SIZE), LayoutOrder = i, Parent = row })
		-- 스킬 아이콘: 칸 전체에 은은하게 + 가장자리 어둡게(12-04 시안 B). 지금은 임시 그림, 6.5단계에 진짜 그림
		local iconHolder = new("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 1, Parent = frame })
		local icon = SkillIcon.create(iconHolder, { fill = true, ZIndex = 1, edge = 12 })
		label({ Position = UDim2.fromOffset(7, 4), Size = UDim2.fromOffset(16, 16), Text = Progression.SKILL_BAR_KEYS[i] or tostring(i), TextSize = 13, TextColor3 = K.DIM, TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.4, ZIndex = 3, Parent = frame })
		local costLbl = label({ Position = UDim2.new(1, -36, 0, 4), Size = UDim2.fromOffset(30, 16), TextSize = 13, TextColor3 = K.GEM, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.4, ZIndex = 3, Parent = frame })
		-- 이름: 길면 잘리지 않고 두 줄로(아래에서 위로 쌓임)
		local nameLbl = label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 3, 1, -4), Size = UDim2.new(1, -6, 0, 26), TextSize = 11, TextScaled = false, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Bottom, TextStrokeTransparency = 0.3, LineHeight = 0.95, ZIndex = 3, Parent = frame })
		local cdOverlay = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, BorderSizePixel = 0, Visible = false, ZIndex = 4, Parent = frame })
		local cdText = label({ Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 30), TextSize = 24, FontFace = UIKit.FontHeavy, ZIndex = 5, Parent = frame })
		local btn = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 6, Parent = frame })
		slots[i] = { frame = frame, icon = icon, name = nameLbl, cost = costLbl, overlay = cdOverlay, cdText = cdText, btn = btn, id = "" }
	end

	-- 소모품 빠른 칸 2개(R·T): 스킬 바 오른쪽. 가방에서 넣은 소모품 · 남은 개수(오른쪽 아래) · 물약 대기 시간(12-04)
	local QUICK_KEYS = { "R", "T" }
	local quickFrame = new("Frame", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, width / 2 + 16, 1, -16), Size = UDim2.fromOffset(Consumables.QUICK_SLOTS * SLOT_SIZE + (Consumables.QUICK_SLOTS - 1) * SLOT_GAP, SLOT_SIZE),
		BackgroundTransparency = 1, Parent = gui,
	})
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, SLOT_GAP), Parent = quickFrame })
	local quick = {}
	for i = 1, Consumables.QUICK_SLOTS do
		local frame = UIKit.panel({ small = true, Size = UDim2.fromOffset(SLOT_SIZE, SLOT_SIZE), LayoutOrder = i, Parent = quickFrame })
		local holder = new("Frame", { Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 1, Parent = frame })
		local icon = SkillIcon.create(holder, { fill = true, ZIndex = 1, edge = 12 })
		label({ Position = UDim2.fromOffset(7, 4), Size = UDim2.fromOffset(16, 16), Text = QUICK_KEYS[i], TextSize = 13, TextColor3 = K.DIM, TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.4, ZIndex = 3, Parent = frame })
		local countLbl = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 4), Size = UDim2.fromOffset(30, 16), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.4, ZIndex = 3, Parent = frame })
		local nameLbl = label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 3, 1, -4), Size = UDim2.new(1, -6, 0, 26), TextSize = 11, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Bottom, TextStrokeTransparency = 0.3, LineHeight = 0.95, ZIndex = 3, Parent = frame })
		local overlay = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, BorderSizePixel = 0, Visible = false, ZIndex = 4, Parent = frame })
		local cdText = label({ Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 30), TextSize = 24, FontFace = UIKit.FontHeavy, ZIndex = 5, Parent = frame })
		local btn = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 6, Parent = frame })
		quick[i] = { icon = icon, count = countLbl, name = nameLbl, overlay = overlay, cdText = cdText, btn = btn }
	end

	-- 오른쪽 아래 버튼: 기본 공격(큰 판), 회피(작은 칸)
	local attackFrame, attackBtn = UIKit.button({
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -150, 1, -26), Size = UDim2.fromOffset(88, 88), Text = "공격", TextSize = 24, Parent = gui,
	})
	local dodgeFrame, dodgeBtn = UIKit.button({
		small = true, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -256, 1, -26), Size = UDim2.fromOffset(64, 64), Text = "회피", TextSize = 18, TextColor3 = K.TEXT, Parent = gui,
	})
	local dodgeCd = new("Frame", { Size = UDim2.fromScale(1, 0), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 4, Parent = dodgeFrame })
	-- 공격·회피 버튼은 터치(폰·태블릿)용. PC는 마우스 왼쪽 = 공격, Q = 회피, Ctrl = 달리기라서 숨김
	local function touchMode(): boolean
		local t = UserInputService:GetLastInputType()
		if t == Enum.UserInputType.Touch then
			return true
		end
		if t == Enum.UserInputType.Keyboard or t.Name:find("Mouse") then
			return false
		end
		return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	end
	local function refreshTouchButtons()
		local on = touchMode()
		attackFrame.Visible = on
		dodgeFrame.Visible = on
	end
	refreshTouchButtons()
	UserInputService.LastInputTypeChanged:Connect(refreshTouchButtons)


	local say = Toast.show -- 화면 알림(체력바 위에 쌓임)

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
		return Essences.getActive(id) or Jobs.getSkill(job, id) or Equipment.numbersSkill(id) -- 정수 액티브·넘버스 사용 효과도 스킬 바에 들어감
	end

	local function refreshBars()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hp, maxHp = hum and hum.Health or 0, hum and hum.MaxHealth or 1
		hpBar.set(hp / math.max(maxHp, 1), string.format("%d / %d", math.ceil(hp), math.ceil(maxHp)))
		local soul, soulMax = player:GetAttribute("Soul") or 0, player:GetAttribute("SoulMax") or 1
		soulBar.set(soul / math.max(soulMax, 1), string.format("영혼력 %d", soul))
		local stMax = player:GetAttribute("StaminaMax") or 0
		stBar.frame.Visible = stMax > 0
		if stMax > 0 then
			local st = player:GetAttribute("Stamina") or 0
			stBar.set(st / stMax, string.format("기력 %d", math.floor(st)))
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
				s.cost.Text = if (skill.cost or 0) > 0 then tostring(skill.cost) else ""
				local usable = skill.essence or skill.numbersUse or Combat.IMPLEMENTED_SKILLS[skill.id]
				s.name.TextTransparency = usable and 0 or 0.6
				s.icon.set(skill, not usable or soul < skill.cost) -- 못 쓰거나 영혼력이 모자라면 흐리게
				s.frame.BackgroundColor3 = if usable and soul >= skill.cost then UIKit.C.SLOT else UIKit.C.WELL
			else
				s.name.Text = ""
				s.cost.Text = ""
				s.icon.set(nil)
				s.frame.BackgroundColor3 = UIKit.C.WELL
			end
		end
	end

	local function refreshQuick()
		local items = SmithClient.data.items or {}
		for i = 1, Consumables.QUICK_SLOTS do
			local q = quick[i]
			local c = Consumables.get(player:GetAttribute("Quick" .. i) or "")
			local n = c and items[c.id] or 0
			if c then
				q.icon.set({ name = c.name, iconColor = c.color, icon = c.icon }, n <= 0)
				q.name.Text = c.name
				q.count.Text = "×" .. n
				q.count.TextColor3 = if n > 0 then K.TEXT else K.DIM
			else
				q.icon.set(nil)
				q.name.Text = ""
				q.count.Text = ""
			end
		end
	end

	local function updateCooldowns()
		local now = os.clock()
		local pcd = cooldowns.POTION -- 물약 공유 대기 시간
		for i = 1, Consumables.QUICK_SLOTS do
			local q = quick[i]
			local c = Consumables.get(player:GetAttribute("Quick" .. i) or "")
			if c and c.kind == "potion" and pcd and now - pcd.t0 < pcd.dur then
				local left = pcd.dur - (now - pcd.t0)
				q.overlay.Visible = true
				q.cdText.Text = tostring(math.ceil(left))
			else
				q.overlay.Visible = false
				q.cdText.Text = ""
			end
		end
		for i = 1, SLOTS do
			local s = slots[i]
			local cd = cooldowns[s.id]
			if cd and now - cd.t0 < cd.dur then
				local left = cd.dur - (now - cd.t0)
				s.overlay.Visible = true
				s.cdText.Text = if left >= 1 then tostring(math.ceil(left)) else string.format("%.1f", left)
			else
				if s.overlay.Visible then
					-- 12-05: 쿨타임이 끝나는 순간 칸 위로 광택이 한 번 스친다(다시 쓸 수 있다는 신호)
					s.readyShine = s.readyShine or UIKit.shine(s.frame, { width = 0.7, strength = 0.9, time = 0.9, z = 3 })
					s.readyShine()
				end
				s.overlay.Visible = false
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
		if kind == "basic" then
			local job = player:GetAttribute("Job") or ""
			Sfx.forBasic(job, (Combat.ATTACK_INTERVAL[job] or 0.5) * 0.85)
		end
	end

	local function useSlot(i: number)
		local s = slots[i]
		if s.id == "" then
			return
		end
		local skill = slotSkill(i)
		-- 정수 액티브는 전부 서버에 구현돼 있다. 예전엔 직업 스킬 목록만 봐서 정수 스킬이 늘 「준비 중」으로 막혔다
		if not (skill and (skill.essence or skill.numbersUse or Combat.IMPLEMENTED_SKILLS[s.id])) then
			say("준비 중인 스킬", "warn")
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

	-- 소모품 빠른 칸 쓰기: 바라보는 방향을 같이 보낸다(라이트닝 스크롤)
	local function useQuick(i: number)
		local id = player:GetAttribute("Quick" .. i) or ""
		if id == "" then
			return
		end
		if ((SmithClient.data.items or {})[id] or 0) <= 0 then
			say("남은 게 없다", "warn")
			return
		end
		local look = aimInfo()
		Remotes.ItemAction:FireServer("use", id, look)
	end

	local mouseHeld = false -- 월드를 좌클릭으로 누르고 있음
	local buttonHeld = false -- 화면의 공격 버튼을 누르고 있음 (마우스·터치)
	local keyToSlot = {
		[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3,
		[Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6,
		[Enum.KeyCode.Z] = 7, [Enum.KeyCode.X] = 8, [Enum.KeyCode.C] = 9,
	}

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or Dialogue.isOpen() or Window.isOpen() then -- 대화·메뉴 창이 열려 있으면 스킬·공격을 막는다
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			mouseHeld = true
		elseif keyToSlot[input.KeyCode] then
			useSlot(keyToSlot[input.KeyCode])
		elseif input.KeyCode == Enum.KeyCode.R then
			useQuick(1)
		elseif input.KeyCode == Enum.KeyCode.T then
			useQuick(2)
		elseif input.KeyCode == Enum.KeyCode.Q then
			dodge()
		elseif input.KeyCode == Enum.KeyCode.LeftControl then
			send("sprint", true) -- 누르고 있는 동안 달리기
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.LeftControl then
			send("sprint", false)
		end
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
	for i = 1, Consumables.QUICK_SLOTS do
		quick[i].btn.Activated:Connect(function()
			useQuick(i)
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

	---------------------------------------------------------------- 정수 액티브 「체온색적」(리자드맨 척후병): 내 화면에서만 체온이 보인다
	local thermalToken = nil
	local function thermal(dur: number, r: number)
		local token = {}
		thermalToken = token
		local marks = {}
		task.spawn(function()
			local t0 = os.clock()
			while thermalToken == token and os.clock() - t0 < dur do
				local ch = player.Character
				local root = ch and ch:FindFirstChild("HumanoidRootPart")
				local seen = {}
				if root then
					local cands = {}
					local mf = Workspace:FindFirstChild("Monsters")
					if mf then
						for _, m in mf:GetChildren() do
							table.insert(cands, m)
						end
					end
					for _, p in Players:GetPlayers() do
						if p ~= player and p.Character then
							table.insert(cands, p.Character)
						end
					end
					for _, m in cands do
						if m:IsA("Model") and #seen < 25 then
							local ok, pivot = pcall(m.GetPivot, m)
							if ok and (pivot.Position - root.Position).Magnitude <= r then
								seen[m] = true
								table.insert(seen, m)
								if not marks[m] then
									local hl = Instance.new("Highlight")
									hl.Name = "Thermal"
									hl.FillColor = Color3.fromRGB(255, 110, 40)
									hl.FillTransparency = 0.35
									hl.OutlineColor = Color3.fromRGB(255, 220, 120)
									hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
									hl.Adornee = m
									hl.Parent = Workspace.CurrentCamera
									marks[m] = hl
								end
							end
						end
					end
				end
				for m, hl in marks do
					if not seen[m] or not m.Parent then
						hl:Destroy()
						marks[m] = nil
					end
				end
				task.wait(0.4)
			end
			for _, hl in marks do
				hl:Destroy()
			end
		end)
	end

	---------------------------------------------------------------- 서버 이벤트
	Remotes.CombatEvent.OnClientEvent:Connect(function(e)
		if type(e) ~= "table" then
			return
		end
		local t = e.t
		Sfx.forEvent(e)
		ScreenFx.forEvent(e)
		if t == "cd" then
			cooldowns[e.id] = { t0 = os.clock(), dur = e.dur }
			if e.id ~= "DODGE" and e.id ~= "POTION" and not e.reset then
				Sfx.forCast(player:GetAttribute("Job") or "")
			end
		elseif t == "dmg" then
			popNumber(e.pos, tostring(e.a) .. (e.c and "!" or ""), if e.c then Color3.fromRGB(255, 220, 70) else Color3.new(1, 1, 1), if e.c then 26 else 19)
			Vfx.hit(e.p or e.pos, e.c == true, e.m) -- 맞은 자리 불꽃 + 몬스터 번쩍
		elseif t == "hurt" then
			popNumber(e.pos, "-" .. e.a, Color3.fromRGB(255, 90, 90), 20) -- 붉은 테두리·흔들림은 ScreenFx
		elseif t == "poisoned" then
			popNumber(e.pos, "-" .. e.a, Color3.fromRGB(130, 220, 90), 16)
		elseif t == "bled" then
			popNumber(e.pos, "-" .. e.a, Color3.fromRGB(200, 60, 50), 16)
		elseif t == "dodged" then
			popNumber(e.pos, "회피!", Color3.fromRGB(150, 220, 255), 20)
		elseif t == "miss" then -- 몬스터가 미끄러져 피함(프로그맨 「미끈한 점액」)
			popNumber(e.pos, "빗나감", Color3.fromRGB(196, 200, 210), 18)
		elseif t == "dash" then
			applyDash(e.dir, e.dist, e.dur)
		elseif t == "note" then
			say(e.text, e.kind)
		elseif t == "reward" then
			say(string.format("+%d EXP", e.exp), "reward")
		elseif t == "disc" then
			playDisc(e.pos, e.r, e.color, e.dur)
		elseif t == "burst" then
			playBurst(e.pos, e.r, e.color, e.dur)
		elseif t == "slash" then
			Vfx.slash(e.pos, e.dir, e.range or 7, e.big == true, e.color or Color3.new(1, 1, 1))
		elseif t == "beam" then
			playBeam(e.a, e.b, e.w or 0.5, e.h or 0.5, e.color or Color3.new(1, 1, 1), e.hold or 0, e.dur or 0.3)
		elseif t == "zone" then
			playZone(e.pos, e.r, e.color or Color3.new(1, 1, 1), e.hold or 1, e.dur or 0.3)
		elseif t == "thermal" then
			thermal(tonumber(e.dur) or 10, tonumber(e.r) or 45)
		end
	end)

	player.AttributeChanged:Connect(function()
		refreshBars()
		refreshSlots()
	end)
	RunService.RenderStepped:Connect(function()
		refreshBars()
		updateCooldowns()
	end)
	refreshBars()
	refreshSlots()
	refreshQuick()
	SmithClient.changed:Connect(refreshQuick)
	for i = 1, Consumables.QUICK_SLOTS do
		player:GetAttributeChangedSignal("Quick" .. i):Connect(refreshQuick)
	end
end

return CombatClient
