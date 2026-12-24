-- 튜토리얼 안내(12-16 밤 사용자 시안 B 확정): 「누를 곳만 밝게 · 나머지 어둡게 + 아래(또는 위) NPC 대사」
--   초보자 퀘스트 단계마다(Config/Quests) 누를 곳을 차례로 적어 두고(SUBS), 화면에 보이는 것 중 가장 뒤 차례를 가리킨다.
--   누를 곳은 각 창이 TutorTag 로 이름을 붙여 둔다(menu_가방 · bag_tab_item · skill_learn · dlg_물건을 판다 …).
--   가리킬 곳이 없는 단계(마을 걷기·던전 사냥 등)는 단계가 바뀔 때 대사만 몇 초 보여 준다.
--   신전·도서관·명예의 전당은 가 보기만: 가까이 가면 서버에 「visit」을 보내고, 그곳 사람의 한마디를 띄운다.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local TextService = game:GetService("TextService")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local Instructors = require(ReplicatedStorage.Shared.Config.Instructors)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local TutorTag = require(script.Parent.TutorTag)
local Window = require(script.Parent.Window)
local Guide = require(script.Parent.Guide)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local UserInputService = game:GetService("UserInputService")

local new = UIKit.new
local C = UIKit.C
local player = Players.LocalPlayer

local TutorCoach = {}

local NPC = {
	Smith = { "볼그림", "대장장이" },
	Merchant = { "하르만", "잡화상" },
	Priest = { "아델린", "사제" },
	Librarian = { "오르벨", "사서" },
	HallKeeper = { "늙은 가렛", "전당지기" },
}

local function instructor(): { string }
	local ins = Instructors.list[player:GetAttribute("Job") or ""]
	return if ins then { ins.name, ins.title } else { "교관", "길드" }
end

-- 교관마다 다른 말투(Config/Instructors 의 coach 표)
local function ins(key: string): string
	local info = Instructors.list[player:GetAttribute("Job") or ""] or Instructors.list.Warrior
	return info.coach[key] or ""
end

-- 단계별: who = 말하는 사람, intro = 단계 시작 때 대사, subs = 누를 곳 차례({ tag, line, dim })
--   「@키」 = 내 교관이 자기 말투로 하는 말(ins)
--   tag 안의 $TUTOR = 튜토리얼 무기 uid, $WEAPON = 끼고 있는 무기 uid, $SLOT = 스킬이 든 첫 칸 번호. 끝이 "_" 면 그 이름으로 시작하는 아무거나
-- 12-23 사용자 「짧고 굵은 설명」: 한 줄에 할 일 하나. 게임이 어떻게 도는지는 사냥·판매·강화 세 대사로만 알려 준다
local COACH = {
	smith = { who = "ins", intro = "@smith" },
	equip = {
		who = "Smith",
		intro = "가방에 넣어 놨다. 손에 들어 봐.",
		subs = {
			{ tag = "menu_장비", line = "「장비」. (K)" },
			{ tag = "equip_slot_weapon", line = "「오른손」 칸. …거기 말고, 거기." },
			{ tag = "equip_cand_$TUTOR", line = "그거. 눌러." },
		},
	},
	learn = {
		who = "ins",
		intro = "@learn",
		subs = {
			{ tag = "menu_스킬", line = "@learnOpen" },
			{ tag = "skill_list", line = "@learnPick" },
		},
	},
	enter = { who = "ins", intro = "@enter" },
	hunt = { who = "ins", intro = "@hunt" },
	sell = {
		pre = "tutorReturn", -- 12-16 밤: 먼저 교관이 「이번만 내가 귀환시켜 줬다」(Instructors.tutorReturn, 교관마다 말투) → 그다음 하르만
		who = "Merchant",
		intro = "아이고, 새내기 손님! 그 마석 나한테 파시게! 이 동네에서 제일 잘 쳐 준다니까!",
		subs = {
			{ tag = "dlg_물건을 판다", line = "「물건을 판다」! 그거지, 그거!" },
			{ tag = "shop_sell_stone", line = "마석 「판매」! 아이고, 눈 딱 감고!" },
		},
	},
	enhance = {
		who = "Smith",
		intro = "이리 와. 무기 내놔. 마석은 대 준다.",
		subs = {
			{ tag = "dlg_장비를 강화한다", line = "「장비를 강화한다」." },
			{ tag = "smith_row_$WEAPON", line = "네 무기. 골라." },
			{ tag = "smith_enhance", line = "「강화하기」. …한 방에 붙어라, 이 녀석아. 너 말고, 쇠 말이다." },
		},
	},
	report = { who = "ins", intro = "@report" },
}

-- 화면 설명(12-23 피드백 3차 사용자 「2번째 3번째 사이에 이건 체력바 영혼바 기력바, 밑에는 스킬칸, 여기에 포션 — 시간 안 끌고」)
--   무기를 끼우면: 볼그림 한마디 → 장비 창을 닫고 → 다섯 장(누르면 바로 다음) → 「던전에 들어가려면 스킬부터」 → 스킬 배우기
local TOUR = {
	{ tag = "bar_hp", key = "hp" },
	{ tag = "bar_soul", key = "soul" },
	{ tag = "bar_stamina", key = "stamina" },
	{ tag = "skill_bar", key = "skills" },
	{ tag = "quick_1", key = "potion" },
}
local function readTime(line: string): number -- 읽을 시간: 글자 수에 맞춰
	return 1.4 + (utf8.len(line) or 20) * 0.055
end

-- 아직 직업이 없을 때(12-23 피드백 3차 사용자 「길드로 가 보자가 아니라 가서 원하는 교관에게 말을 걸어 직업을 얻자 — 처음에 세세하게」)
local GUILD = { "길드", "탐험가 길드" }
local GUILD_FAR = "던전에는 직업이 있어야 들어갈 수 있다. 빛을 따라 길드로 가자."
local GUILD_NEAR = "교관이 넷 있다. 배우고 싶은 교관에게 말을 걸면 그 직업을 얻는다."

-- 가 보기 단계는 12-23 에 없앴다(필요해질 때 한 줄로 안내). 틀은 남겨 둠: { NPC id = 한마디 }
local VISIT = {}

local gui, dims, ring, glow, panel, nameL, titleL, stepL, lineL, hintL
local GLOW_T = { 0.8, 0.84, 0.87, 0.9, 0.92, 0.94, 0.96, 0.975 }
local function build()
	gui = new("ScreenGui", {
		Name = "TutorCoach", ResetOnSpawn = false, IgnoreGuiInset = false, DisplayOrder = 50, Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui"),
	})
	dims = {}
	for i = 1, 4 do
		dims[i] = new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.32, BorderSizePixel = 0, Active = false, Parent = gui })
	end
	-- 12-16 밤 사용자 「금테 빡 말고 은은한 금빛 — 블러처럼」: 얇고 옅은 테 + 바깥으로 갈수록 옅어지는 빛 여러 겹 + 안쪽 옅은 빛막
	local SOFT = Color3.fromRGB(246, 220, 160)
	ring = new("Frame", { BackgroundColor3 = SOFT, BackgroundTransparency = 0.92, Active = false, ZIndex = 3, Parent = gui })
	new("UICorner", { CornerRadius = UDim.new(0, 8), Parent = ring })
	new("UIStroke", { Color = SOFT, Thickness = 1.2, Transparency = 0.5, Parent = ring })
	glow = new("Frame", { BackgroundTransparency = 1, Active = false, ZIndex = 2, Parent = gui })
	for i, t in GLOW_T do -- 번짐: 안쪽 진하게 → 바깥 옅게(2칸 간격 여러 겹이라 띠가 안 보이고 부드럽게 퍼짐)
		local layer = new("Frame", { Name = "L" .. i, BackgroundTransparency = 1, Active = false, Position = UDim2.fromOffset(-i * 2, -i * 2), Size = UDim2.new(1, i * 4, 1, i * 4), Parent = glow })
		new("UICorner", { CornerRadius = UDim.new(0, 8 + i * 2), Parent = layer })
		new("UIStroke", { Color = SOFT, Thickness = 2.5, Transparency = t, Parent = layer })
	end

	panel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -28), Size = UDim2.fromOffset(760, 120),
		BackgroundColor3 = Color3.fromRGB(16, 13, 12), BackgroundTransparency = 0.04, BorderSizePixel = 0, Active = false, ZIndex = 5, Parent = gui,
	})
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(28, 24, 21), Color3.fromRGB(12, 10, 9)), Parent = panel })
	new("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, ZIndex = 6, Parent = panel })
	new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.fromRGB(110, 95, 62), BorderSizePixel = 0, ZIndex = 6, Parent = panel })
	new("UIScale", { Name = "Fit", Parent = panel })
	local function t(props)
		props.ZIndex = 6
		props.Parent = panel
		return UIKit.text(props)
	end
	nameL = t({ Position = UDim2.fromOffset(28, 12), Size = UDim2.fromOffset(10, 30), AutomaticSize = Enum.AutomaticSize.X, TextSize = 21, TextColor3 = Color3.fromRGB(232, 196, 122), TextXAlignment = Enum.TextXAlignment.Left })
	titleL = t({ Position = UDim2.fromOffset(140, 16), Size = UDim2.fromOffset(200, 24), TextSize = 13, TextColor3 = C.DIM, TextXAlignment = Enum.TextXAlignment.Left })
	stepL = t({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0, 16), Size = UDim2.fromOffset(360, 24), TextSize = 12, TextColor3 = C.DIM, TextXAlignment = Enum.TextXAlignment.Right })
	lineL = t({ Position = UDim2.fromOffset(28, 48), Size = UDim2.new(1, -56, 0, 24), TextSize = 17, TextColor3 = C.TEXT, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true })
	hintL = t({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -28, 1, -10), Size = UDim2.fromOffset(360, 20), TextSize = 12, TextColor3 = C.DIM, TextXAlignment = Enum.TextXAlignment.Right })
	nameL:GetPropertyChangedSignal("TextBounds"):Connect(function()
		local fit = panel:FindFirstChild("Fit") :: UIScale
		local k = if fit and fit.Scale > 0 then fit.Scale else 1
		titleL.Position = UDim2.fromOffset(28 + nameL.TextBounds.X / k + 12, 18)
	end)
end

-- 누를 곳을 가리키는 동안은 시점 고정(Shift)이어도 마우스를 풀어 준다 — 안 그러면 가리키기만 하고 누를 수가 없다
local freed = false
local function freeMouse(on: boolean)
	if on ~= freed then
		freed = on
		if on then
			ShoulderCamera.pushUI()
		else
			ShoulderCamera.popUI()
		end
	end
end

local shownKey: string? = nil -- 지금 떠 있는 대사(바뀌면 사라졌다 나타나게)
local function hideAll()
	shownKey = nil
	freeMouse(false)
	if gui then
		gui.Enabled = false
	end
end

-- 다른 큰 화면이 덮고 있으면(로딩·시작·종족 창·이동 막·결산) 쉬다
local function blocked(): boolean
	local pg = player:FindFirstChild("PlayerGui")
	if not pg then
		return true
	end
	for _, n in { "LoadingScreen", "TitleScreen", "RaceWindow", "RunSummary" } do
		if pg:FindFirstChild(n) then
			return true
		end
	end
	if require(script.Parent.EnhanceRoom).busy() or require(script.Parent.EssenceRoom).busy() then -- 12-24 강화 연출이 도는 동안
		return true
	end
	local tc = pg:FindFirstChild("TravelCover") :: ScreenGui?
	return tc ~= nil and tc.Enabled
end

local function resolve(tag: string): GuiObject?
	if string.find(tag, "$TUTOR", 1, true) then
		local uid = player:GetAttribute("TutorUid")
		return if type(uid) == "string" then TutorTag.find((string.gsub(tag, "%$TUTOR", uid))) or TutorTag.findPrefix("equip_cand_") else TutorTag.findPrefix("equip_cand_")
	elseif string.find(tag, "$WEAPON", 1, true) then
		local SmithClient = require(script.Parent.SmithClient)
		local uid = SmithClient.data and SmithClient.data.equipped and SmithClient.data.equipped.weapon
		return if uid then TutorTag.find((string.gsub(tag, "%$WEAPON", uid))) else nil
	elseif string.find(tag, "$SLOT", 1, true) then
		for i = 1, 9 do
			if (player:GetAttribute("Slot" .. i) or "") ~= "" then
				return TutorTag.find("hotbar_" .. i)
			end
		end
		return nil
	end
	return TutorTag.find(tag)
end

local function speaker(who: string): { string }
	if who == "ins" then
		return instructor()
	end
	return NPC[who] or { "", "" }
end
local function say(line: string): string -- 「@키」면 내 교관 말투로
	return if string.sub(line, 1, 1) == "@" then ins(string.sub(line, 2)) else line
end

-- 12-16 밤: 엔진 자동 줄바꿈이 한글(대체 글꼴) 폭을 좁게 재서 두 줄째가 잘렸다 → 실제 글꼴 폭으로 재서 직접 줄을 나눈다(글마다 한 번, 캐시)
local wrapCache: { [string]: string } = {}
local wrapBusy: { [string]: boolean } = {}
local function measureW(text: string, font: Font, size: number): number
	local params = Instance.new("GetTextBoundsParams")
	params.Text = text
	params.Font = font
	params.Size = size
	params.Width = 100000
	local ok, v = pcall(TextService.GetTextBoundsAsync, TextService, params)
	return if ok then v.X else #text * size * 0.6
end
local function wrapped(label: TextLabel, text: string, width: number): string
	local key = text .. "|" .. label.TextSize .. "|" .. math.floor(width)
	if wrapCache[key] then
		return wrapCache[key]
	end
	if not wrapBusy[key] then
		wrapBusy[key] = true
		task.spawn(function()
			local words = string.split(text, " ")
			local lines, cur = {}, ""
			for _, w in words do
				local test = if cur == "" then w else cur .. " " .. w
				if cur ~= "" and measureW(test, label.FontFace, label.TextSize) * 1.12 > width then -- 한글은 실제로 그려지는 폭이 잰 값보다 약 6~10% 넓음
					table.insert(lines, cur)
					cur = w
				else
					cur = test
				end
			end
			if cur ~= "" then
				table.insert(lines, cur)
			end
			wrapCache[key] = table.concat(lines, "\n")
			if label.Text == text then
				label:SetAttribute("WrapReady", key) -- 다음 그리기 때 나눈 글로 바뀜
			end
		end)
	end
	return text
end

-- 12-16 밤 사용자: 대사가 띡 바뀌지 말고 사라졌다 나오는 느낌 → 말하는 사람·대사가 바뀌면 판을 잠깐 숨겼다가 아래에서 살짝 떠오르며 나타나게
local FADE_GAP, FADE_IN = 0.25, 0.35
local fadeT = 0
local fadeDone = true
local fadeA = 1
local function applyFade(a: number)
	fadeA = a
	panel.BackgroundTransparency = 0.04 + 0.96 * (1 - a)
	for _, c in panel:GetChildren() do
		if c:IsA("TextLabel") then
			c.TextTransparency = 1 - a
		elseif c:IsA("Frame") then
			c.BackgroundTransparency = 1 - a
		end
	end
end

local function show(who: { string }, stepText: string, line: string, hint: string, target: GuiObject?, dim: boolean)
	gui.Enabled = true
	freeMouse(target ~= nil and dim and not Window.isOpen())
	local key = who[1] .. "|" .. line
	local now = os.clock()
	if key ~= shownKey then
		-- 이미 다른 대사가 떠 있었으면 잠깐 비웠다가, 처음 뜨는 거면 바로 떠오르기
		fadeT = now + (if shownKey ~= nil then FADE_GAP else 0)
		shownKey = key
		fadeDone = false
	end
	if not fadeDone then
		local a = math.clamp((now - fadeT) / FADE_IN, 0, 1)
		a = 1 - (1 - a) ^ 3
		applyFade(a)
		fadeDone = a >= 1
	end
	nameL.Text = who[1]
	titleL.Text = who[2]
	stepL.Text = stepText
	lineL.Text = wrapped(lineL, line, 680 - 56 - 8) -- 판 폭 680(Fit 배율 전) 기준
	hintL.Text = hint
	local cam = Workspace.CurrentCamera
	local vs = cam.ViewportSize
	local fit = panel:FindFirstChild("Fit") :: UIScale
	fit.Scale = math.min(1, (vs.X - 40) / 680)
	-- 판 높이는 대사 줄 수에 맞춘다(한 줄이면 낮게)
	-- 12-16 밤: 엔진이 한글 줄 수를 1줄로 잘못 재서(칸 높이가 한 줄) 둘째 줄이 사라졌다 → 직접 나눈 줄 수 × 글자 크기로 칸·판 높이를 정한다
	local nLines = select(2, string.gsub(lineL.Text, "\n", "")) + 1
	local textH = math.max(24, nLines * lineL.TextSize * 1.3)
	lineL.Size = UDim2.new(1, -56, 0, textH)
	panel.Size = UDim2.fromOffset(680, 50 + textH + (if hint ~= "" then 34 else 16))
	if target then
		-- 굴려 보는 목록 안에서 화면 밖에 있으면 목록을 굴려 보이게
		local sf = target:FindFirstAncestorWhichIsA("ScrollingFrame")
		if sf then
			local top, bottom = sf.AbsolutePosition.Y, sf.AbsolutePosition.Y + sf.AbsoluteSize.Y
			local ty, th = target.AbsolutePosition.Y, target.AbsoluteSize.Y
			if ty < top or ty + th > bottom then
				sf.CanvasPosition = Vector2.new(sf.CanvasPosition.X, math.max(0, sf.CanvasPosition.Y + (ty - top - 8) * 0.8)) -- 화면 배율이 달라도 몇 프레임에 걸쳐 맞춰 들어간다
			end
		end
		local p, s = target.AbsolutePosition, target.AbsoluteSize
		local pad = 5
		local x, y, w, h = p.X - pad, p.Y - pad, s.X + pad * 2, s.Y + pad * 2
		ring.Visible, glow.Visible = true, true
		ring.Position, ring.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
		glow.Position, glow.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
		-- 천천히 숨 쉬듯(번짐 전체가 아주 조금 밝아졌다 어두워짐)
		local pulse = 0.5 + 0.5 * math.sin(os.clock() * 2.4)
		for i, t in GLOW_T do
			local layer = glow:FindFirstChild("L" .. i)
			local st = layer and layer:FindFirstChildOfClass("UIStroke")
			if st then
				st.Transparency = math.min(0.98, t + 0.06 * pulse)
			end
		end
		ring.BackgroundTransparency = 0.9 + 0.05 * pulse
		for _, d in dims do
			d.Visible = dim
		end
		if dim then
			dims[1].Position, dims[1].Size = UDim2.fromOffset(-50, -200), UDim2.fromOffset(vs.X + 100, y + 200)
			dims[2].Position, dims[2].Size = UDim2.fromOffset(-50, y + h), UDim2.fromOffset(vs.X + 100, vs.Y + 200)
			dims[3].Position, dims[3].Size = UDim2.fromOffset(-50, y), UDim2.fromOffset(x + 50, h)
			dims[4].Position, dims[4].Size = UDim2.fromOffset(x + w, y), UDim2.fromOffset(vs.X + 100, h)
		end
		-- 가리키는 곳이 아래쪽이면 대사 판은 위로
		local low = y + h / 2 > (vs.Y - 58) * 0.5
		panel.AnchorPoint = if low then Vector2.new(0.5, 0) else Vector2.new(0.5, 1)
		panel.Position = if low then UDim2.new(0.5, 0, 0, 24) else UDim2.new(0.5, 0, 1, -28)
	else
		ring.Visible, glow.Visible = false, false
		for _, d in dims do
			d.Visible = false
		end
		panel.AnchorPoint = Vector2.new(0.5, 0)
		panel.Position = UDim2.new(0.5, 0, 0, if player:GetAttribute("RunFloor") ~= nil then 112 else 24) -- 던전 안에선 위쪽 층 이름·시간 띠 밑으로 · 걸어 다니는 단계: 위쪽 가운데(체력바·스킬 바를 가리지 않게) — 12-16 사용자 「더 가운데로」
	end
	if fadeA < 1 then
		panel.Position += UDim2.fromOffset(0, math.floor(10 * (1 - fadeA))) -- 떠오르는 중
	end
end

function TutorCoach.start()
	build()
	local steps = Quests.beginner.steps
	local lastStep = -1
	local introUntil = 0
	local preUntil = 0
	local wasInRun = player:GetAttribute("RunFloor") ~= nil
	local lastFrame = os.clock()
	local visitLine: { who: string, text: string, untilT: number }? = nil
	local tour: { i: number, untilT: number, from: number }? = nil -- 화면 설명 몇 번째 장(0 = 볼그림 한마디)
	local toured = false
	local learnIntro = 0
	local farUntil = 0 -- 직업 없을 때 첫 안내
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if tour and tour.i > 0 and os.clock() - tour.from > 0.45 and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Return) then
			tour.untilT = 0 -- 눌러서 바로 다음
		end
	end)
	local lastVisitSent = 0
	local quickChecked = -1

	player:GetAttributeChangedSignal("BeginnerStep"):Connect(function()
		local prev = steps[lastStep]
		if prev and string.sub(prev.event, 1, 6) == "visit_" then
			local id = string.sub(prev.event, 7)
			if VISIT[id] then
				visitLine = { who = id, text = VISIT[id], untilT = os.clock() + 6 }
			end
		end
	end)

	RunService.RenderStepped:Connect(function()
		local n = player:GetAttribute("BeginnerStep") or 0
		local step = steps[n]
		if n ~= lastStep then
			local before = steps[lastStep]
			if step and step.id == "learn" and not toured then
				toured = true
				local now = os.clock()
				tour = { i = if before and before.id == "equip" then 0 else 1, untilT = now + 2.4, from = now }
			elseif not step or step.id ~= "learn" then
				tour = nil
			end
			lastStep = n
			introUntil = os.clock() + 7
			preUntil = 0
			local d0 = step and COACH[step.id]
			if d0 and d0.pre and player:GetAttribute("RunFloor") ~= nil then -- 던전 안에서 교관 한마디(귀환까지) → 마을에 닿으면 그 단계 대사 7초
				preUntil = os.clock() + 10
			end
		end
		local inRun = player:GetAttribute("RunFloor") ~= nil
		if wasInRun and not inRun then
			preUntil = 0
			introUntil = os.clock() + 7 -- 결산창이 덮고 있는 동안은 아래에서 밀어 줌
		end
		wasInRun = inRun
		-- 직업이 없을 때: 길드로 → 원하는 교관에게
		if not step and (player:GetAttribute("Job") or "") == "" and Guide.ready() and not blocked() then
			lastFrame = os.clock()
			if farUntil == 0 then
				farUntil = os.clock() + 8
			end
			if Window.isOpen() or player.PlayerGui:FindFirstChild("Dialogue") then
				hideAll()
			elseif Guide.nearGuild() then
				farUntil = 1
				show(GUILD, "첫 걸음 · 직업 얻기", GUILD_NEAR, "", nil, false)
			elseif os.clock() < farUntil then
				show(GUILD, "첫 걸음 · 길드로 가기", GUILD_FAR, "", nil, false)
			else
				hideAll()
			end
			return
		end
		if not step or blocked() then
			-- 결산창·이동 막 같은 게 덮고 있는 동안은 대사 시간이 흐르지 않게(덮개가 걷힌 뒤에 보이도록)
			local dt = os.clock() - lastFrame
			introUntil += dt
			if farUntil > 0 then
				farUntil += dt
			end
			if tour then
				tour.untilT += dt
			end
			lastFrame = os.clock()
			hideAll()
			return
		end
		lastFrame = os.clock()
		local def = COACH[step.id]
		if not def then
			hideAll()
			return
		end
		local now = os.clock()
		-- 가 보기 단계: 가까이 가면 서버에 알림
		if string.sub(step.event, 1, 6) == "visit_" and now - lastVisitSent > 1.5 then
			local id = string.sub(step.event, 7)
			local pos = Workspace:GetAttribute("TownNpc_" .. id)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if typeof(pos) == "Vector3" and root and (root.Position - pos).Magnitude < 14 then
				lastVisitSent = now
				Remotes.QuestEvent:FireServer("visit", id)
			end
		end
		-- 이미 빠른 칸에 소모품이 있으면 넘어가게 서버에 한 번 물어본다
		if step.event == "quickSet" and quickChecked ~= n then
			quickChecked = n
			Remotes.QuestEvent:FireServer("quickCheck")
		end
		local stepText = string.format("초보자 퀘스트 %d / %d · %s", n, #steps, step.title)
		-- 화면 설명
		if tour then
			if tour.i == 0 then
				show(speaker("Smith"), stepText, "…흠. 손에 맞네. 이제 네 교관 말이나 들어라.", "", nil, false)
				if now >= tour.untilT then
					Window.closeCurrent() -- 장비 창을 닫아야 막대와 「스킬」 단추가 보이고 눌린다
					tour = { i = 1, untilT = now + 1e6, from = now + 0.35 }
				end
				return
			end
			if now < tour.from then
				hideAll()
				return
			end
			local card = TOUR[tour.i]
			if not card then
				tour = nil
				introUntil = now + readTime(ins("learn")) + 0.6
				learnIntro = introUntil
			elseif Window.isOpen() then
				Window.closeCurrent()
				return
			else
				local line = ins(card.key)
				if tour.untilT > now + 1e5 then
					tour.untilT = now + readTime(line)
				end
				local obj = resolve(card.tag)
				show(instructor(), string.format("화면 보기 %d / %d", tour.i, #TOUR), line, "눌러서 넘기기", obj, true)
				if now >= tour.untilT then
					tour = { i = tour.i + 1, untilT = now + 1e6, from = now }
				end
				return
			end
		end
		if now < learnIntro and step.id == "learn" and not Window.isOpen() then -- 스킬 단추를 가리키기 전에 까닭부터
			show(instructor(), stepText, ins("learn"), "", nil, false)
			return
		end
		-- 방금 들른 곳 사람의 한마디
		if visitLine and now < visitLine.untilT then
			show(speaker(visitLine.who), stepText, visitLine.text, "", nil, false)
			return
		end
		-- 누를 곳(화면에 보이는 것 중 가장 뒤 차례)
		local dialogueOpen = player.PlayerGui:FindFirstChild("Dialogue") ~= nil
		for k = #(def.subs or {}), 1, -1 do
			local sub = def.subs[k]
			local obj = resolve(sub.tag)
			if obj then
				show(speaker(def.who), stepText, say(sub.line), if sub.dim == false then "" else "밝게 빛나는 곳을 눌러 보세요", obj, sub.dim ~= false)
				return
			end
		end
		-- 교관의 앞 한마디(자동 귀환 등)
		if def.pre and now < preUntil and not dialogueOpen then
			local ins = Instructors.list[player:GetAttribute("Job") or ""]
			local line = ins and ins[def.pre]
			if line then
				show(instructor(), stepText, line, "", nil, false)
				return
			end
		end
		-- 가리킬 곳이 없으면: 단계 시작 뒤 몇 초만 대사(대화창이 떠 있으면 그쪽 글을 가리지 않게 숨김)
		if now < introUntil and not dialogueOpen then
			show(speaker(def.who), stepText, say(def.intro), "", nil, false)
			return
		end
		hideAll()
	end)
end

return TutorCoach
