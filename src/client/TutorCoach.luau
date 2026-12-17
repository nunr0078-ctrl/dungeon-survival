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

-- 단계별: who = 말하는 사람, intro = 단계 시작 때 대사, subs = 누를 곳 차례({ tag, line, dim })
--   tag 안의 $TUTOR = 튜토리얼 무기 uid, $WEAPON = 끼고 있는 무기 uid, $SLOT = 스킬이 든 첫 칸 번호. 끝이 "_" 면 그 이름으로 시작하는 아무거나
local COACH = {
	smith = { who = "ins", intro = "먼저 대장간 볼그림에게 가라. 네 손에 맞는 첫 무기를 공짜로 두드려 줄 거다. 금빛 표시를 따라가면 된다." },
	equip = {
		who = "Smith",
		intro = "받은 무기는 가방에 넣어 뒀다. 장비창에서 직접 손에 끼워 봐.",
		subs = {
			{ tag = "menu_장비", line = "장비창부터 열어 봐. 오른쪽 메뉴의 「장비」다. (단축키 K)" },
			{ tag = "equip_slot_weapon", line = "「오른손」 칸을 눌러. 손에 들 수 있는 무기가 오른쪽에 뜬다." },
			{ tag = "equip_cand_$TUTOR", line = "방금 받은 무기를 누르면 손에 쥐어진다." },
		},
	},
	shop = { who = "ins", intro = "다음은 잡화상 하르만이다. 던전 갈 채비를 챙겨 줄 거다. 가까이 가서 E로 말을 걸어라." },
	quick = {
		who = "Merchant",
		intro = "물약은 가방에 넣어 뒀네. 빠른 칸에 넣어 두면 급할 때 한 번에 마실 수 있지.",
		subs = {
			{ tag = "menu_가방", line = "가방을 열어 보게. 오른쪽 메뉴 맨 위야. (단축키 I)" },
			{ tag = "bag_tab_item", line = "「소모품」 칸에 내가 준 물약이 있네." },
			{ tag = "bag_cell_hp_potion", line = "하급 회복 물약을 눌러 보게." },
			{ tag = "bag_quick1", line = "「R 칸에 넣기」를 누르면, 급할 때 R 한 번에 마실 수 있지." },
		},
	},
	temple = { who = "ins", intro = "마을을 한 바퀴 돌아 둬라. 먼저 신전이다. 들르기만 하면 된다." },
	library = { who = "ins", intro = "다음은 도서관이다. 잡은 몬스터가 거기 책에 남는다." },
	hall = { who = "ins", intro = "마지막으로 명예의 전당이다. 이 도시에서 제일가는 놈들이 서 있는 곳이지." },
	learn = {
		who = "ins",
		intro = "이제 기술을 익혀라. 스킬 창에서 배울 수 있다.",
		subs = {
			{ tag = "menu_스킬", line = "스킬 창을 열어라. 오른쪽 메뉴의 「스킬」이다." },
			{ tag = "skill_list", line = "스킬을 이것저것 눌러 보고, 마음에 드는 걸 「배우기」 해라." },
		},
	},
	slot = {
		who = "ins",
		intro = "배운 스킬은 스킬 바에 넣어야 쓸 수 있다.",
		subs = {
			{ tag = "menu_스킬", line = "스킬 창을 열어라." },
			{ tag = "skill_row_offbar", line = "방금 배운 스킬을 골라라." },
			{ tag = "skill_tobar", line = "「스킬 바에 넣기」를 누르고," },
			{ tag = "skill_slot_free", line = "넣을 칸을 눌러라. 그 칸의 번호 키를 누르면 그 스킬이 나간다." },
		},
	},
	skill = {
		who = "ins",
		intro = "써 봐라. 스킬 바 칸에 적힌 번호 키를 누르면 된다.",
		subs = { { tag = "hotbar_$SLOT", line = "이 칸의 번호 키를 눌러 써 봐라. 영혼력을 쓴다.", dim = false } },
	},
	dodge = { who = "ins", intro = "Q를 누르면 구른다. 구르는 동안엔 맞지 않는다. 기력을 쓰니 아껴 써라." },
	sprint = { who = "ins", intro = "Ctrl을 누른 채 움직이면 달린다. 기력이 남아 있는 동안만 빠르다." },
	enter = { who = "ins", intro = "준비됐다. 광장 끝 던전 입구 포탈로 가서 1층에 들어가라. 금빛 표시를 따라가면 된다." },
	hunt = { who = "ins", intro = "몬스터 다섯을 쓰러뜨려라. 쓰러뜨리면 마석이 떨어진다. 그게 이 도시의 돈이다." },
	sell = {
		pre = "tutorReturn", -- 12-16 밤: 먼저 교관이 「이번만 내가 귀환시켜 줬다」(Instructors.tutorReturn, 교관마다 말투) → 그다음 하르만
		who = "Merchant",
		intro = "살아 돌아왔군. 던전에서 가져온 마석은 나한테 팔면 골드가 되네. 나한테 말을 걸어 보게.",
		subs = {
			{ tag = "dlg_물건을 판다", line = "「물건을 판다」를 고르게." },
			{ tag = "shop_sell_stone", line = "마석 「판매」를 누르면 골드로 바꿔 주지. 소재·희귀 보물도 여기서 팔 수 있다네." },
		},
	},
	enhance = {
		who = "Smith",
		intro = "골드가 생겼으면 장비를 강화해 봐. 이번 강화에 쓸 마석은 내가 챙겨 뒀다. 대장간으로 와.",
		subs = {
			{ tag = "dlg_장비를 강화한다", line = "「장비를 강화한다」를 골라." },
			{ tag = "smith_row_$WEAPON", line = "끼고 있는 무기를 골라." },
			{ tag = "smith_enhance", line = "「강화하기」. 단계가 오를수록 확률이 떨어지고, 높은 단계에선 실패하면 깎이거나 부서질 수도 있다." },
		},
	},
	report = { who = "ins", intro = "다 익혔으면 길드로 돌아와 보고해라." },
}

-- 신전·도서관·명예의 전당: 가 보면 그곳 사람이 한마디(짧게 — 사용자 「장소만 가 보는 느낌」)
local VISIT = {
	Priest = "어서 오세요. 여긴 신전이에요. 정수를 단련하거나 지우고, 던전에서 묻혀 온 저주를 씻어 드려요.",
	Librarian = "새로 오셨군요. 던전에서 쓰러뜨린 몬스터는 전부 여기 책에 남아요. 기록을 채우면 사례를 드리죠.",
	HallKeeper = "허허, 풋내기로군. 저 위에 선 석상들이 이 도시에서 가장 뛰어난 탐험가들이지. 언젠가 자네도.",
}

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

local shownKey: string? = nil -- 지금 떠 있는 대사(바뀌면 사라졌다 나타나게)
local function hideAll()
	shownKey = nil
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
	local k = if fit.Scale > 0 then fit.Scale else 1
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
		if not step or blocked() then
			-- 결산창·이동 막 같은 게 덮고 있는 동안은 대사 시간이 흐르지 않게(덮개가 걷힌 뒤에 보이도록)
			local dt = os.clock() - lastFrame
			introUntil += dt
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
				show(speaker(def.who), stepText, sub.line, if sub.dim == false then "" else "밝게 빛나는 곳을 눌러 보세요", obj, sub.dim ~= false)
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
			show(speaker(def.who), stepText, def.intro, "", nil, false)
			return
		end
		hideAll()
	end)
end

return TutorCoach
