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
local TutorTag = require(script.Parent.TutorTag)
local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Essences = require(ReplicatedStorage.Shared.Config.Essences)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Dialogue = require(script.Parent.Dialogue)
local Window = require(script.Parent.Window)
local Toast = require(script.Parent.Toast)
local SkillIcon = require(script.Parent.SkillIcon)
local IconAssets = require(ReplicatedStorage.Shared.Config.IconAssets)
local SmithClient = require(script.Parent.SmithClient)
local Consumables = require(ReplicatedStorage.Shared.Config.Consumables)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local RaceEnh = require(ReplicatedStorage.Shared.Config.RaceEnh)
local Sfx = require(script.Parent.Sfx)
local ScreenFx = require(script.Parent.ScreenFx)
local Vfx = require(script.Parent.Vfx)
local Layers = require(script.Parent.VfxLayers)
local AnimPlay = require(script.Parent.AnimPlay)
local Locomotion = require(script.Parent.Locomotion)
local SkillFx = require(script.Parent.SkillFx)
local Settings = require(script.Parent.Settings)
local ShoulderCamera = require(script.Parent.ShoulderCamera)

local player = Players.LocalPlayer
local CombatClient = {}

local SLOTS = Progression.SKILL_BAR_SLOTS
local lastDmgAt = 0 -- 내 공격이 마지막으로 뭔가 맞힌 때(타격 정지·흔들림 판단, 12-11)
-- 12-14 새벽: 서버가 피해를 칼이 닿는 순간에 주므로(통신 지연만큼 늦게 옴) 타격 정지는 「피해가 오면」 건다
local pendingStop: { stop: number, shake: number, untilT: number }? = nil
local slamAt: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any -- 평타 마무리가 땅에 닿는 시각(사람별)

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

local function popNumber(pos: Vector3, text: string, color: Color3, size: number)
	if Settings.get("dmgNum") == false then -- 설정 「피해 숫자」 끔
		return
	end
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

-- 12-13 밤 평타 파고들기(도적): 칠 때마다 앞으로 짧게 미끄러진다. 바로 앞에 몬스터가 있으면 거기서 멈춘다(관통·밀치기 없음)
local function lungeStep(dir: Vector3, dist: number, dur: number)
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.FloorMaterial == Enum.Material.Air then
		return
	end
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude < 0.01 then
		return
	end
	flat = flat.Unit
	local mf = Workspace:FindFirstChild("Monsters")
	if mf then -- 앞쪽 가장 가까운 몬스터와 2.6칸 거리를 남긴다
		for _, m in mf:GetChildren() do
			local mr = m:IsA("Model") and (m.PrimaryPart or m:FindFirstChild("HumanoidRootPart"))
			if mr and mr:IsA("BasePart") then
				local d = mr.Position - root.Position
				local fwd = d:Dot(flat)
				local side = (Vector3.new(d.X, 0, d.Z) - flat * fwd).Magnitude
				if fwd > 0 and side < 3 then
					dist = math.min(dist, math.max(0, fwd - 2.6 - mr.Size.X * 0.25))
				end
			end
		end
	end
	if dist < 0.2 then
		return
	end
	local att = Instance.new("Attachment")
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	lv.MaxAxesForce = Vector3.new(1e6, 0, 1e6)
	lv.VectorVelocity = flat * (dist / dur)
	lv.Parent = root
	task.delay(dur, function()
		lv:Destroy()
		att:Destroy()
	end)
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
	Vfx.dashDust(root.Position, dir)
	task.delay(dur, function()
		lv:Destroy()
		att:Destroy()
	end)
end

---------------------------------------------------------------- 화면
local bow: any = nil -- 궁수 꾹 누르기 상태(입력 쪽에서 채움)
function CombatClient.start()
	local gui = new("ScreenGui", { Name = "CombatHUD", ResetOnSpawn = false, IgnoreGuiInset = true, Parent = player:WaitForChild("PlayerGui") })

	-- 바(체력·영혼력·기력) + 스킬 바: 화면 아래 가운데 (UIKit 돌판 스타일)
	local K = UIKit.C
	local SLOT_SIZE, SLOT_GAP = 62, 8
	local width = SLOTS * SLOT_SIZE + (SLOTS - 1) * SLOT_GAP
	local BARS_H = 62 -- 막대 두 줄 높이(스킬 줄까지)
	local BOTTOM = -36 -- 맨 아래 경험치 줄(HUD) 자리만큼 올림(12-23)
	local bottom = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, BOTTOM), Size = UDim2.fromOffset(width, BARS_H + SLOT_SIZE),
		BackgroundTransparency = 1, Parent = gui,
	})
	-- 12-23 사용자 시안 「다」(가는 금줄 두 겹) + 「2. 픽셀 그림만」: 체력 한 줄, 영혼력·기력 반반. 바깥 끝을 스킬 줄 바깥 테두리(±3)에 맞춤
	local BAR_X = 25 -- 그림 자리
	local HALF = (width + 6 - 10) / 2 -- 아래 두 막대 한 칸 폭(그림 포함, 사이 10)
	local hpBar = UIKit.slimBar({ Position = UDim2.fromOffset(BAR_X, 4), Width = width + 3 - BAR_X, big = true, kind = "hp", ValueSize = 17, LowAt = 0.25, Parent = bottom })
	local soulBar = UIKit.slimBar({ Position = UDim2.fromOffset(BAR_X, 32), Width = HALF - BAR_X - 3, kind = "mp", ValueSize = 15, Parent = bottom })
	local stBar = UIKit.slimBar({ Position = UDim2.fromOffset(HALF + 10 + BAR_X, 32), Width = width + 3 - (HALF + 10 + BAR_X), kind = "sp", ValueSize = 15, LowAt = 0.2, Parent = bottom })

	-- 스킬 바 9칸(1~6 + Z·X·C): 번호(왼쪽 위) · 영혼력 소모(오른쪽 위) · 이름(아래), 쿨타임이면 칸 전체가 어두워지고 남은 시간이 가운데
	local row = new("Frame", { Position = UDim2.fromOffset(0, BARS_H), Size = UDim2.new(1, 0, 0, SLOT_SIZE), BackgroundTransparency = 1, Parent = bottom })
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
		TutorTag.set(frame, "hotbar_" .. i) -- 튜토리얼 안내: 스킬 써 보기
	end

	-- 소모품 빠른 칸 2개(R·T): 스킬 바 오른쪽. 가방에서 넣은 소모품 · 남은 개수(오른쪽 아래) · 물약 대기 시간(12-04)
	local QUICK_KEYS = { "R", "T" }
	local quickFrame = new("Frame", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, width / 2 + 16, 1, BOTTOM), Size = UDim2.fromOffset(Consumables.QUICK_SLOTS * SLOT_SIZE + (Consumables.QUICK_SLOTS - 1) * SLOT_GAP, SLOT_SIZE),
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

	local function slotSkill(i: number)
		local job = player:GetAttribute("Job") or ""
		local id = player:GetAttribute("Slot" .. i) or ""
		if id == "" or job == "" then
			return nil
		end
		return Essences.getActive(id) or Jobs.getSkill(job, id) or Equipment.numbersSkill(id) or RaceEnh.getActive(id) -- 정수 액티브·넘버스 사용 효과·종족 액티브(12-10)도 스킬 바에 들어감
	end

	local function comma(n: number): string
		local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
		return (s:gsub("^,", ""))
	end
	local function refreshBars()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hp, maxHp = hum and hum.Health or 0, hum and hum.MaxHealth or 1
		hpBar.set(hp / math.max(maxHp, 1), comma(math.ceil(hp)) .. " / " .. comma(math.ceil(maxHp)))
		local soul, soulMax = player:GetAttribute("Soul") or 0, player:GetAttribute("SoulMax") or 1
		soulBar.set(soul / math.max(soulMax, 1), comma(soul) .. " / " .. comma(soulMax))
		local stMax = player:GetAttribute("StaminaMax") or 0
		stBar.frame.Visible = stMax > 0
		soulBar.resize(if stMax > 0 then HALF - BAR_X - 3 else width + 3 - BAR_X) -- 기력이 없는 방식이면 영혼력이 한 줄 다 씀
		if stMax > 0 then
			local st = player:GetAttribute("Stamina") or 0
			stBar.set(st / stMax, string.format("%d / %d", math.floor(st), stMax))
		end
	end

	local function refreshSlots()
		local soul = player:GetAttribute("Soul") or 0
		for i = 1, SLOTS do
			local s = slots[i]
			local skill = slotSkill(i)
			s.id = skill and skill.id or ""
			if skill then
				s.name.Text = skill.name
				s.cost.Text = if (skill.cost or 0) > 0 then tostring(skill.cost) else ""
				local usable = skill.essence or skill.numbersUse or skill.raceActive or Combat.IMPLEMENTED_SKILLS[skill.id]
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
				q.icon.set({ name = c.name, iconColor = c.color, icon = IconAssets.itemOf(c.id) }, n <= 0)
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

	-- 12-14 조준: 에임 고정 = 화면 가운데 · 풀림 = 마우스 포인터가 가리키는 곳(ShoulderCamera.aimRay)
	local function aimInfo()
		local ray = ShoulderCamera.aimRay()
		local look = ray.Direction.Unit
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { player.Character, fxFolder, Workspace:FindFirstChild("Monsters"), Workspace:FindFirstChild("CombatFX") }
		local res = Workspace:Raycast(ray.Origin, look * 120, params)
		local point = if res then res.Position else ray.Origin + look * 60
		return look, point
	end

	local function send(kind: string, arg: any)
		if not ready() then
			-- 12-16 밤: 전직 전에도 달리기·구르기는 된다(서버도 이 둘만 받음)
			if not ((kind == "sprint" or kind == "dodge") and player:GetAttribute("DataLoaded") == true and player.Character ~= nil) then
				return
			end
		end
		if (kind == "basic" or kind == "skill" or kind == "draw") and Locomotion.rolling() then
			-- 12-12: 구르는 중엔 공격 안 함. 평타는 누르고 있으면 끝나자마자 이어서 치고, 스킬은 한 번 눌러도 끝나자마자 나가게 미뤄 둔다
			if kind == "skill" then
				task.delay(Locomotion.rollLeft() + 0.03, function()
					send(kind, arg)
				end)
			end
			return
		end
		local look, point = aimInfo()
		if kind == "basic" or kind == "skill" or kind == "draw" or kind == "loose" then
			-- 12-11 밤: 평소엔 가는 쪽을 보다가 칠 때만 조준 쪽으로(12-14: 조준점 쪽 — 에임 풀림이면 마우스 포인터 쪽)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local dir = if root then point - root.Position else look
			ShoulderCamera.faceAim(if kind == "skill" then 0.9 else 0.55, dir)
			ShoulderCamera.setAimPoint(point)
		end
		Remotes.CombatAction:FireServer(kind, arg, look, point)
		if kind == "basic" then
			local job = player:GetAttribute("Job") or ""
			Sfx.forBasic(job, (Combat.ATTACK_INTERVAL[job] or 0.5) * 0.85)
		end
	end

	-- 12-19 빈손 안내(평타를 누르고 있으면 계속 불리니 2초에 한 번만)
	local lastUnarmedSay = 0
	local function unarmedSay()
		if os.clock() - lastUnarmedSay > 2 then
			lastUnarmedSay = os.clock()
			say("손에 든 무기가 없다 · 장비 창(K)에서 무기를 드세요", "warn")
		end
	end

	local function useSlot(i: number)
		local s = slots[i]
		if s.id == "" then
			return
		end
		local skill = slotSkill(i)
		if player:GetAttribute("Unarmed") == true and not (skill and skill.essence) then -- 12-19 빈손이면 직업 스킬 안 나감(정수는 됨)
			unarmedSay()
			return
		end
		-- 정수 액티브는 전부 서버에 구현돼 있다. 예전엔 직업 스킬 목록만 봐서 정수 스킬이 늘 「준비 중」으로 막혔다
		if not (skill and (skill.essence or skill.numbersUse or skill.raceActive or Combat.IMPLEMENTED_SKILLS[s.id])) then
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

	-- 궁수 꾹 누르기 상태: press 누른 시각 · t0 당기기 시작(서버가 받아 준 순간) · full 가득 차는 시간 · tapUntil 톡 누른 한 발을 이때까지 보냄
	bow = { press = nil :: number?, t0 = nil :: number?, full = 1, tapUntil = 0, off = function() end }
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
	-- 12-23 궁수 꾹 누르기: 0.2초 넘게 누르면 당기기(서버가 받아 주면 bow.t0), 놓으면 발사. 톡 누르면 놓는 순간 한 발 — 앞 화살 쉬는 시간에 눌렀으면 0.35초까지 기다렸다 나감
	--   조준점 아래 가는 금줄이 차오름(가득이면 밝게)
	local gauge = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 26), Size = UDim2.fromOffset(72, 5), BackgroundColor3 = K.EDGE, BackgroundTransparency = 0.25, BorderSizePixel = 0, Visible = false, Parent = gui })
	new("UIStroke", { Color = K.BRACKET, Thickness = 1, Transparency = 0.25, Parent = gauge })
	local gaugeFill = new("Frame", { Position = UDim2.fromOffset(1, 1), Size = UDim2.new(0, 0, 1, -2), BackgroundColor3 = K.GOLD, BorderSizePixel = 0, Parent = gauge })
	bow.off = function()
		bow.t0 = nil
		gauge.Visible = false
	end
	local function archerInput(now: number)
		local held = mouseHeld or buttonHeld
		if held and not bow.press then
			bow.press = now
			bow.tapUntil = 0
		end
		if bow.t0 then
			local f = math.clamp((now - bow.t0) / bow.full, 0, 1)
			gauge.Visible = true
			gauge.Position = if ShoulderCamera.aimLocked() then UDim2.new(0.5, 0, 0.5, 26) else UDim2.fromOffset(UserInputService:GetMouseLocation().X, UserInputService:GetMouseLocation().Y + 26)
			gaugeFill.Size = UDim2.new(f, -2 * f, 1, -2)
			gaugeFill.BackgroundColor3 = if f >= 1 then Color3.fromRGB(255, 244, 214) else K.GOLD
		end
		if held then
			if now - lastAttackSend < 0.05 then
				return
			end
			if bow.t0 then -- 당긴 채 조준 쪽을 계속 봄
				lastAttackSend = now
				local _, point = aimInfo()
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root then
					ShoulderCamera.faceAim(0.3, point - root.Position)
					ShoulderCamera.setAimPoint(point)
				end
			elseif now - bow.press >= Combat.CHARGE.HOLD then
				lastAttackSend = now
				send("draw")
			end
		elseif bow.press then -- 놓음
			bow.press = nil
			if bow.t0 then
				send("loose")
			else
				bow.tapUntil = now + 0.35
			end
		end
		if now < bow.tapUntil and now - lastAttackSend >= 0.05 then
			lastAttackSend = now
			send("basic")
		end
	end
	RunService.Heartbeat:Connect(function()
		if player:GetAttribute("Job") == "Archer" and player:GetAttribute("Unarmed") ~= true then
			archerInput(os.clock())
			return
		end
		if mouseHeld or buttonHeld then
			local now = os.clock()
			if now - lastAttackSend >= 0.05 then -- 12-12: 0.12 → 0.05초마다 보냄(서버가 간격을 지킴) — 다음 타가 최대 0.12초 늦게 나가 답답했다
				lastAttackSend = now
				if player:GetAttribute("Unarmed") == true then -- 12-19 빈손이면 평타 안 나감
					if player:GetAttribute("Job") ~= nil and player:GetAttribute("Job") ~= "" then
						unarmedSay()
					end
				else
					send("basic")
				end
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
			if e.id == "POTION" then -- 물약: 초록 빛줄기 + 마시는 동작
				Locomotion.potion()
				local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if r and r:IsA("BasePart") then
					Vfx.heal(r, Consumables.POTION_TIME)
				end
			end
			if e.id ~= "DODGE" and e.id ~= "POTION" and not e.reset then
				Sfx.forCast(player:GetAttribute("Job") or "")
			end
		elseif t == "dmg" then
			lastDmgAt = os.clock()
			local ps = pendingStop
			if ps and os.clock() <= ps.untilT then
				pendingStop = nil
				AnimPlay.hitStop(ps.stop)
				ScreenFx.shake(ps.shake)
			end
			popNumber(e.pos, tostring(e.a) .. (e.c and "!" or ""), if e.c then Color3.fromRGB(255, 220, 70) else Color3.new(1, 1, 1), if e.c then 26 else 19)
			Vfx.hit(e.p or e.pos, e.c == true, e.m) -- 맞은 자리 불꽃 + 몬스터 번쩍
		elseif t == "hurt" then
			popNumber(e.pos, "-" .. e.a, Color3.fromRGB(255, 90, 90), 20) -- 붉은 테두리·흔들림은 ScreenFx
			Vfx.hurt(e.pos)
			Locomotion.flinch(AnimPlay.attacking()) -- 맞는 동작(공격 중이면 생략)
		elseif t == "poisoned" then
			popNumber(e.pos, "-" .. e.a, Color3.fromRGB(130, 220, 90), 16)
		elseif t == "bled" then
			popNumber(e.pos, "-" .. e.a, Color3.fromRGB(200, 60, 50), 16)
		elseif t == "dodged" then
			popNumber(e.pos, "회피!", Color3.fromRGB(150, 220, 255), 20)
		elseif t == "miss" then -- 몬스터가 미끄러져 피함(프로그맨 「미끈한 점액」)
			popNumber(e.pos, "빗나감", Color3.fromRGB(196, 200, 210), 18)
		elseif t == "dash" then
			if e.roll then -- 회피: 방향키를 누르고 있었으면 그쪽으로 앞구르기, 아니면 뒤로 물러나기
				Locomotion.roll(e.dir, e.dur)
			end
			applyDash(e.dir, e.dist, e.dur)
		elseif t == "note" then
			say(e.text, e.kind)
		elseif t == "reward" then
			say(string.format("+%d EXP", e.exp), "reward")
		elseif t == "disc" then
			if e.fin then -- 평타 마무리 충격파(철퇴 등): 붉은 원판 대신 §11 충격파 + 낮은 흙먼지(12-12 밤 「일관된 느낌」)
				local who = e.who
				local job = if typeof(who) == "Instance" and who:IsA("Player") then (who:GetAttribute("Job") or "") else ""
				local P = Layers.palFor(job, e.color)
				local at = slamAt[who]
				task.delay(if at then math.max(0, at - os.clock()) else 0, function() -- 동작보다 먼저 나가지 않게(§11.1)
					local g = Vfx.Kit.ground(e.pos + Vector3.new(0, 3, 0)) or e.pos
					Layers.shock(g, P, e.r)
					Layers.dustSkirt(g, P, 0.75, 6, { r0 = 1.5 })
				end)
			else
				Vfx.disc(e.pos, e.r, e.color, e.dur, e.el)
			end
		elseif t == "burst" then
			Vfx.burst(e.pos, e.r, e.color, e.dur, e.el)
		elseif t == "slash" then
			-- 기본 공격이면(who·n 이 옴) 동작을 틀고, 베기 이펙트는 칼이 닿는 순간(Hit 마커)에 낸다
			local who = e.who
			local isPlayer = typeof(who) == "Instance" and who:IsA("Player")
			local job = if isPlayer then (who:GetAttribute("Job") or "") else ""
			local entry = AnimPlay.entry(job, e.n, e.kind, e.grip, e.kindL)
			local color = e.color or Color3.new(1, 1, 1)
			local mine = who == player
			local function fx()
				local pos, dir = e.pos, e.dir
				local ch = isPlayer and who.Character
				local r = ch and ch:FindFirstChild("HumanoidRootPart")
				if entry and r and r:IsA("BasePart") then -- 그사이 움직였으면 지금 자리·방향으로
					pos, dir = r.Position, r.CFrame.LookVector
				end
				-- 12-12 「이펙트가 밀린다」: 베기 이펙트는 그 자리에 0.2초쯤 남는데 캐릭터는 계속 달려 나가 뒤에 처지는 것처럼 보였다
				--   → 이펙트가 떠 있는 동안 캐릭터가 갈 자리(0.1초 뒤)에 낸다
				if r and r:IsA("BasePart") then
					local v = r.AssemblyLinearVelocity
					pos += Vector3.new(v.X, 0, v.Z) * 0.1
				end
				-- 12-23 사용자 「이펙트가 너무 캐릭터 중심에서 나옴, 전사 도적 마찬가지, 좀 앞에서 나오게」: 자리만 앞으로(모양·색·판정은 그대로)
				if entry then
					local fwd = player:GetAttribute("SlashFwd") or (if entry.fx == "bash" or entry.fx == "bash_slam" then 0 elseif entry.fx == "chop" then 1.8 elseif job == "Rogue" then 1.4 else 3)
					local fl = Vector3.new(dir.X, 0, dir.Z)
					if fl.Magnitude > 0.01 then
						pos += fl.Unit * fwd
					end
				end
				Vfx.slash(pos, dir, e.range or 7, e.big == true, color, entry and entry.fx, entry ~= nil, Layers.palFor(job, color))
				if entry and mine then
					local landed = lastDmgAt >= os.clock() - 0.03 -- 이번 공격이 벌써 뭔가 맞혔다
					if landed then
						AnimPlay.hitStop(entry.stop or 0)
						ScreenFx.shake(entry.shake or 0.05)
					else -- 피해가 곧 온다(서버 Hit 시점 + 통신 지연) — 0.25초 안에 오면 그때 멈칫
						pendingStop = { stop = entry.stop or 0, shake = entry.shake or 0.05, untilT = os.clock() + 0.25 }
					end
					if not landed and entry.slam then
						ScreenFx.shake(0.08) -- 헛쳐도 땅은 찍는다
					end
				end
			end
			if entry then
				local ch = isPlayer and who.Character
				local speed = AnimPlay.speedFor(e.gap, job)
				if mine and entry.lunge then -- 칼이 닿기 직전까지 파고든다
					lungeStep(e.dir or Vector3.new(0, 0, -1), entry.lunge, math.max(0.05, (entry.hit or 0.06) / speed + 0.02))
				end
				if entry.slam and isPlayer then -- 마무리 충격파(disc fin)를 칼이 땅에 닿는 순간에 맞추려고 그 시각을 적어 둔다
					slamAt[who] = os.clock() + (entry.hit or 0) / speed
				end
				if ch then
					AnimPlay.trail(ch, Layers.palFor(job, color).main, (entry.trail or 0.25) / speed, (entry.trailAt or 0) / speed, entry.hand) -- 잔상도 §11 본색
				end
				Sfx.swing(e.pos, e.big == true, (entry.hit or 0) / speed, mine, if job == "Rogue" then 1.18 else 1) -- 휙 소리의 꼭대기를 칼이 닿는 순간에(§12)
				if mine then
					if not AnimPlay.basic(job, e.n, e.gap, fx, e.kind, e.grip, e.kindL) then
						fx()
					end
				else -- 다른 사람: 동작은 복제돼 오므로 이펙트만 타격 시점만큼 늦춘다
					task.delay(entry.hit / speed, fx)
				end
			else
				if e.n ~= nil then
					Sfx.swing(e.pos, e.big == true, 0, mine)
				end
				fx()
			end
		elseif t == "draw" or t == "loose" then -- 12-23 궁수 꾹 누르기: 당기기 시작·그만둠(off) / 놓음(화살은 arrow 로 따로 옴)
			local who = e.who
			local ch = typeof(who) == "Instance" and who:IsA("Player") and who.Character or nil
			local mine = who == player
			local P = Layers.palFor("Archer", nil)
			if t == "draw" and not e.off then
				if mine then
					bow.t0, bow.full = os.clock(), e.full or 1
					AnimPlay.drawHold("Archer", "bow")
				end
				Vfx.drawHold(ch, P, e.full or 1, mine)
			else
				if mine then
					bow.off()
					AnimPlay.drawEnd(t == "loose")
				end
				if t == "loose" then
					Vfx.drawLoose(ch, e.dir or Vector3.new(0, 0, -1), P, tonumber(e.f) or 0, mine)
				else
					Vfx.drawEnd(ch)
				end
			end
		elseif t == "shot" then -- 12-13 밤 궁수 평타: 당기는 동작 + 시위에 건 화살 → 놓는 순간 바람(화살은 서버가 그때 쏘고 arrow 로 옴)
			local who = e.who
			local isPlayer = typeof(who) == "Instance" and who:IsA("Player")
			local job = if isPlayer then (who:GetAttribute("Job") or "") else ""
			local entry = AnimPlay.entry(job, e.n, e.kind)
			local ch = isPlayer and who.Character
			if entry and ch then
				local mine = who == player
				if mine then
					bow.tapUntil = 0
				end
				local P = Layers.palFor(job, nil)
				local speed = AnimPlay.speedFor(e.gap, job)
				local rel = (entry.hit or 0.1) / speed
				local mage = job == "Mage"
				local mageFx = player:GetAttribute("MageFx") or "가" -- 고르기 전 비교용(가 · 나 · 옛)
				if not mage then
					Vfx.nock(ch, P, rel)
				elseif mageFx == "가" then -- 12-23: 쏘기 직전 지팡이 끝 자리에 마법진이 한 번 열림
					Vfx.staffOpen(ch, e.dir or Vector3.new(0, 0, -1), P, rel, e.big == true, e.n or 1)
				elseif mageFx == "옛" then
					Vfx.staffCharge(ch, P, rel, e.big == true)
					AnimPlay.trail(ch, P.main, rel + 0.18, 0)
				end
				local function release()
					if mage then -- 12-16 마법사: 지팡이 머리에서 쏘는 순간(마력탄 모양은 bolt 이벤트가 따로)
						if mageFx == "옛" then
							Vfx.staffFlash(ch, e.dir or Vector3.new(0, 0, -1), P, e.big == true, mine)
						else
							Vfx.staffShot(ch, e.dir or Vector3.new(0, 0, -1), P, e.big == true, mine, e.n or 1, mageFx == "가")
						end
					else
						Vfx.bowRelease(ch, e.dir or Vector3.new(0, 0, -1), P, e.big == true, mine)
					end
					if mine and (entry.shake or 0) > 0 then -- 12-16 궁수 3타: 뒤로 뛰는 대신 놓는 순간 화면 흔들림·멈칫
						ScreenFx.shake(entry.shake)
						if (entry.stop or 0) > 0 then
							AnimPlay.hitStop(entry.stop)
						end
					end
				end
				if mine then
					if not AnimPlay.basic(job, e.n, e.gap, release, e.kind) then
						task.delay(rel, release)
					end
				else
					task.delay(rel, release)
				end
			end
		elseif t == "bolt" then -- 12-16 마법사 마력탄·화염구: 서버의 보이지 않는 판정 부품(이름)을 따라 모양을 그림
			local who = e.who
			local ch = typeof(who) == "Instance" and who:IsA("Player") and who.Character or nil
			local pal = (typeof(e.pal) == "string" and Layers.PAL[e.pal]) or Layers.PAL.arcane
			if typeof(e.name) == "string" then
				local sc = if e.kind == "fire" then 2.2 * (1 + 0.3 * (math.clamp(tonumber(e.rank) or 1, 1, 5) - 1) / 4) else nil -- 12-16 밤 화염구 탄 1.6배 × 랭크 → 12-18 저녁 2.2배(사용자 「내 화면에서 볼품없다」 — 뒤에서 보면 금방 작아짐)
				Vfx.follow(e.name, pal, if e.kind == "fire" then "fire" else "bolt", e.big == true, ch, sc)
			end
		elseif t == "arrow" then
			local who = e.who
			local job = if typeof(who) == "Instance" and who:IsA("Player") then (who:GetAttribute("Job") or "Archer") else "Archer"
			local pal = (typeof(e.pal) == "string" and Layers.PAL[e.pal]) or Layers.palFor(job, nil) -- 12-16 스킬 화살 색(frost·blood)
			Vfx.arrow(e.a, e.dir, e.speed or 90, e.range or 40, pal, e.big == true, typeof(who) == "Instance" and who:IsA("Player") and who.Character or nil, e.pierce == true)
		elseif t == "beam" then
			Vfx.beam(e.a, e.b, e.w or 0.5, e.h or 0.5, e.color or Color3.new(1, 1, 1), e.hold or 0, e.dur or 0.3, e.el)
		elseif t == "zone" then
			Vfx.zone(e.pos, e.r, e.color or Color3.new(1, 1, 1), e.hold or 1, e.dur or 0.3, e.el)
		elseif t == "absorb" then
			local ch = typeof(e.who) == "Instance" and e.who:IsA("Player") and e.who.Character
			local r = ch and ch:FindFirstChild("HumanoidRootPart")
			if r and r:IsA("BasePart") then
				Vfx.absorb(r, if typeof(e.color) == "Color3" then e.color else Color3.new(1, 1, 1))
			end
		elseif t == "crumble" then
			Vfx.crumble(e.pos, tonumber(e.s) or 1)
		elseif t == "cone" then -- 부채꼴 예고(12-11)
			Vfx.cone(e.pos, e.dir, e.r, e.deg or 90, e.color or Color3.fromRGB(255, 90, 70), e.hold or 1, e.dur or 0.25, e.soft == true)
		elseif t == "charge" then -- 12-18 몬스터가 오래 모으는 공격: 몸으로 빨려 드는 빛(StatusFx)
			require(script.Parent.StatusFx).charge(e.model, tonumber(e.hold) or 0.8, if typeof(e.color) == "Color3" then e.color else Color3.fromRGB(255, 80, 60), tonumber(e.s))
		elseif t == "lane" then -- 직선 예고
			Vfx.lane(e.a, e.b, e.w or 4, e.color or Color3.fromRGB(255, 90, 70), e.hold or 1, e.dur or 0.25)
		elseif t == "proj" then -- 날아가는 탄(닿으면 r 크기로 터짐)
			Vfx.projectile(e.a, e.b, e.speed or 60, e.color or Color3.new(1, 1, 1), e.el, e.r)
		elseif t == "aura" then -- 상태 표시(대상 = 플레이어 또는 모델)
			local who = e.who
			local model = if typeof(who) == "Instance" and who:IsA("Player") then who.Character else who
			local r = typeof(model) == "Instance" and (model:FindFirstChild("HumanoidRootPart") or (model:IsA("Model") and model.PrimaryPart))
			if r and r:IsA("BasePart") then
				Vfx.aura(r, tostring(e.kind), tonumber(e.dur) or 2)
			end
		elseif t == "fx" then -- 이름으로 부르는 이펙트(VfxFx.named)
			Vfx.play(tostring(e.name), e.pos, e.dir or Vector3.new(0, 0, -1), e.arg)
		elseif t == "cast" then -- 직업 스킬: 동작 + 전용 이펙트(12-11 4단계)
			SkillFx.cast(e)
		elseif t == "vfx" then -- 이펙트 시험장(/vfx, 12-11)
			require(script.Parent.VfxShow).handle(e)
		elseif t == "thermal" then
			thermal(tonumber(e.dur) or 10, tonumber(e.r) or 45)
		end
	end)

	player.AttributeChanged:Connect(function()
		refreshBars()
		refreshSlots()
	end)
	-- 전투 동작 미리 싣기(직업이 정해지거나 캐릭터가 새로 생길 때)
	local function preloadAnims()
		AnimPlay.preload(player:GetAttribute("Job") or "")
	end
	task.spawn(preloadAnims)
	player:GetAttributeChangedSignal("Job"):Connect(preloadAnims)
	player.CharacterAdded:Connect(function()
		task.wait(0.6)
		preloadAnims()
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
