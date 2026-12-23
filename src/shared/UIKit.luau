-- 게임 UI 공용 부품 (12-02 확정 스타일: 묵직한 돌판 + 금빛 안쪽선 + 금속 모서리 장식)
-- 새 창(상점·장비·메뉴·스탯 등)도 반드시 여기 부품으로 만든다.
--   큰 판(창·중요 버튼·정보 카드)  : panel{...}           → 얇은 금테 + 모서리 장식
--   작은 칸(스킬 칸·보조 버튼·목록) : panel{small = true} → 장식 없음
--   막대: 눈금 10칸, 숫자는 막대 안에 / 재화: 금화·보석 아이콘 + 큰 숫자
local UITheme = require(script.Parent.Config.UITheme)
local LabelAtlas = require(script.Parent.Config.LabelAtlas)
local IconAssets = require(script.Parent.Config.IconAssets)

local UIKit = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

UIKit.C = {
	TEXT = rgb(232, 226, 212), -- 기본 글자
	DIM = rgb(160, 154, 142), -- 보조 글자·이름표
	GOLD = rgb(214, 180, 108), -- 강조(레벨·주 버튼·등급)
	GOOD = rgb(150, 200, 120), -- + 수치
	BAD = rgb(226, 104, 92), -- − 수치·경고
	PANEL = rgb(24, 23, 25), -- 큰 판 바탕
	SLOT = rgb(32, 31, 33), -- 작은 칸 바탕
	WELL = rgb(14, 13, 15), -- 판 안의 움푹한 칸
	EDGE = rgb(10, 10, 11), -- 두꺼운 바깥 테두리
	INNER = rgb(92, 80, 56), -- 금빛 안쪽선
	BRACKET = rgb(178, 150, 96), -- 모서리 장식
	HP = rgb(168, 50, 44),
	SOUL = rgb(118, 92, 196),
	STAMINA = rgb(196, 168, 84),
	EXP = rgb(232, 228, 218),
	COIN = rgb(196, 164, 102), -- 12-02: 채도를 낮춰 금테 톤에 맞춤
	COIN_DARK = rgb(104, 82, 46),
	GEM = rgb(150, 132, 186),
	GEM_DARK = rgb(74, 62, 108),
	GEM_SHINE = rgb(196, 186, 220),
}
local C = UIKit.C

-- 등급 색(12-05 사용자 확정 「희귀도 색만」: 정수·몬스터 칸·이름에만, 메뉴·탭은 금빛 그대로). 6~9등급은 기본 글자색
UIKit.GRADE = {
	[1] = rgb(240, 120, 100),
	[2] = rgb(240, 170, 90),
	[3] = rgb(214, 180, 108),
	[4] = rgb(190, 150, 230),
	[5] = rgb(130, 170, 240),
}
function UIKit.gradeColor(g: number?): Color3
	return UIKit.GRADE[g or 9] or C.TEXT
end

UIKit.Font = UITheme.Bold
UIKit.FontHeavy = UITheme.Heavy

function UIKit.new(className: string, props: { [string]: any }, children: { Instance }?)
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
local new = UIKit.new

-- 글자. 기본: 투명 배경, Merriweather Bold, 밝은 글자색
function UIKit.text(props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.FontFace = props.FontFace or UITheme.Bold
	props.TextColor3 = props.TextColor3 or C.TEXT
	return new("TextLabel", props)
end

-- 글자 테두리. 기본은 얇은 검정(밝은 막대 위 글자용), color를 주면 그 색(예: 큰 제목의 금테)
function UIKit.outline(label: TextLabel, color: Color3?, thickness: number?)
	new("UIStroke", {
		Name = "TextOutline", Color = color or Color3.new(0, 0, 0), Thickness = thickness or 1.3, Transparency = if color then 0.1 else 0.15,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = label,
	})
	return label
end

local function brackets(frame: GuiObject, len: number, th: number)
	for _, c in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
		local ox = if c[1] == 0 then -5 else 5
		local oy = if c[2] == 0 then -5 else 5
		for _, size in { UDim2.fromOffset(len, th), UDim2.fromOffset(th, len) } do
			new("Frame", {
				Name = "Bracket", AnchorPoint = Vector2.new(c[1], c[2]), Position = UDim2.new(c[1], ox, c[2], oy), Size = size,
				BackgroundColor3 = C.BRACKET, BorderSizePixel = 0, ZIndex = frame.ZIndex + 5, Parent = frame,
			})
		end
	end
end

-- 돌판. props: Position, Size, AnchorPoint, Parent, small, ZIndex, Name 등 Frame 속성
function UIKit.panel(props)
	local small = props.small
	local noFx = props.noFx
	props.small = nil
	props.noFx = nil
	props.BackgroundColor3 = props.BackgroundColor3 or (if small then C.SLOT else C.PANEL)
	props.BackgroundTransparency = props.BackgroundTransparency or 0.04
	props.BorderSizePixel = 0
	local f = new("Frame", props)
	new("UICorner", { CornerRadius = UDim.new(0, 2), Parent = f })
	new("UIStroke", { Color = C.EDGE, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = f })
	local inner = new("Frame", { Name = "Inner", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundTransparency = 1, ZIndex = f.ZIndex, Parent = f })
	new("UIStroke", { Color = C.INNER, Thickness = 1, Parent = inner })
	if not small then
		-- 큰 판: 검은 테두리 바깥에 아주 얇은 금테 + 모서리 장식
		local rim = new("Frame", { Name = "GoldRim", Position = UDim2.fromOffset(-4, -4), Size = UDim2.new(1, 8, 1, 8), BackgroundTransparency = 1, ZIndex = f.ZIndex, Parent = f })
		new("UIStroke", { Color = C.BRACKET, Thickness = 1, Transparency = 0.25, Parent = rim })
		brackets(f, 14, 3)
		-- 12-05: 큰 판은 어디서든 금테가 천천히 숨 쉬고, 가끔(10~15초) 아주 은은한 광택이 스친다
		if not noFx then
			local rimStroke = rim:FindFirstChildOfClass("UIStroke")
			task.delay(0.5, function() -- 창 페이드가 끝난 뒤(페이드 트윈과 겹치지 않게)
				if f.Parent and rimStroke then
					UIKit.breathe(rimStroke, "Transparency", 0.2, 0.6, 3.6)
				end
			end)
			UIKit.shine(f, { width = 0.35, strength = 0.97, time = 2.6, every = 10 + math.random() * 5, delay = 2 + math.random() * 6 })
		end
	end
	return f
end

-- 그림 글씨(본명조) 사용 여부. 12-02: 포지 한글판처럼 기본 고딕을 쓰기로 해서 끔(로고·층 이름 연출용으로 장치는 남김)
UIKit.USE_LABEL_IMAGES = false

-- 고정 글자 라벨: 글자 시트(본명조 Black 그림)가 올라가 있으면 그림으로, 아니면 일반 글자로 보여 준다.
-- 둘 다 얇은 검정 테두리. props: Position, Size, AnchorPoint, Parent, Text, TextSize(글자 크기), TextColor3, TextXAlignment, ZIndex, Name
-- 반환: 틀(Frame), set(글자, 색?)  — 글자가 바뀌는 곳(종족 이름 등)은 set으로 바꾼다
function UIKit.label(props)
	local holder = new("Frame", {
		Name = props.Name or "Label", Position = props.Position or UDim2.new(), Size = props.Size or UDim2.fromScale(1, 1),
		AnchorPoint = props.AnchorPoint or Vector2.zero, BackgroundTransparency = 1, ZIndex = props.ZIndex or 1, Parent = props.Parent,
	})
	local size = props.TextSize or 18
	local align = props.TextXAlignment or Enum.TextXAlignment.Center
	local color = props.TextColor3 or C.TEXT
	local img = new("ImageLabel", { Name = "Glyph", BackgroundTransparency = 1, Visible = false, ZIndex = holder.ZIndex, Parent = holder })
	local txt = UIKit.outline(UIKit.text({ Name = "Text", Size = UDim2.fromScale(1, 1), TextSize = size, TextXAlignment = align, FontFace = props.FontFace, ZIndex = holder.ZIndex, Parent = holder }))
	local ax = if align == Enum.TextXAlignment.Left then 0 elseif align == Enum.TextXAlignment.Right then 1 else 0.5
	local function set(text: string, c: Color3?)
		color = c or color
		local e = LabelAtlas.list[text]
		local sheet = e and LabelAtlas.SHEETS[e[1]]
		if UIKit.USE_LABEL_IMAGES and sheet and sheet ~= "" then
			local k = size / LabelAtlas.SIZE
			img.Image = sheet
			img.ImageRectOffset = Vector2.new(e[2], e[3])
			img.ImageRectSize = Vector2.new(e[4], e[5])
			img.ImageColor3 = color
			img.Size = UDim2.fromOffset(math.floor(e[4] * k + 0.5), math.floor(e[5] * k + 0.5))
			img.AnchorPoint = Vector2.new(ax, 0.5)
			img.Position = UDim2.fromScale(ax, 0.5)
			img.Visible = true
			txt.Visible = false
		else
			txt.Text = text
			txt.TextColor3 = color
			txt.Visible = true
			img.Visible = false
		end
	end
	set(props.Text or "")
	return holder, set
end

-- 판 모양 버튼. props: panel 속성 + Text, TextSize, TextColor3, small
-- 반환: 판(Frame), 버튼(TextButton), 글자 바꾸기 set(글자, 색?)
function UIKit.button(props)
	local text, size, color, small = props.Text, props.TextSize, props.TextColor3, props.small
	props.Text, props.TextSize, props.TextColor3 = nil, nil, nil
	local f = UIKit.panel(props)
	local _, setText = UIKit.label({ Text = text or "", TextSize = size or 20, TextColor3 = color or (if small then C.DIM else C.GOLD), ZIndex = f.ZIndex + 2, Parent = f })
	local btn = new("TextButton", { Name = "Button", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = f.ZIndex + 3, Parent = f })
	UIKit.hover(f, btn)
	return f, btn, setText
end

-- 눈금 막대. 반환: { frame, set(frac, text) }
function UIKit.bar(props: { Position: UDim2, Size: UDim2, Color: Color3, TextSize: number?, Parent: Instance, ZIndex: number? })
	local z = props.ZIndex or 1
	local back = new("Frame", { Position = props.Position, Size = props.Size, BackgroundColor3 = C.WELL, BorderSizePixel = 0, ZIndex = z, Parent = props.Parent })
	new("UIStroke", { Color = C.EDGE, Thickness = 2, Parent = back })
	local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = props.Color, BorderSizePixel = 0, ZIndex = z, Parent = back })
	for i = 1, 9 do
		new("Frame", { Position = UDim2.new(i / 10, 0, 0, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = C.EDGE, BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = z + 1, Parent = back })
	end
	local label = UIKit.outline(UIKit.text({ Size = UDim2.fromScale(1, 1), TextSize = props.TextSize or 14, Text = "", ZIndex = z + 2, Parent = back }))
	return {
		frame = back,
		fill = fill,
		label = label,
		set = function(frac: number, text: string?)
			fill.Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1)
			label.Text = text or ""
		end,
	}
end

-- 화면 아래 막대(12-23 사용자: 1차 장식 「치장이 과해」 → 「얇은 금테처럼 두르라고, 지금 UI들하고 통일」 → 「모양은 다」): 양 끝이 뾰족한 얇은 막대에 가는 금줄 두 겹
--   그림 IconAssets.bars 를 왼쪽 끝 · 가운데(늘이는 곳) · 오른쪽 끝 세 조각으로 이어 붙임(폭이 얼마든 끝 모양 그대로, 9-slice 안 씀)
--   움직임은 예전 막대 그대로: 깎이면 밝은 잔상이 0.35초 뒤 따라 줄고, 크게 차오르면 반짝, 낮으면(LowAt 아래) 깜빡
--   숫자는 가운데. Width = 양 끝 꼭짓점까지 길이(칸), big = 체력(높이 16) · 아니면 13
local BAR = { cap = 64, mid = 8, row = 66, mx = 12, my = 8, tip = 4.8 }
function UIKit.slimBar(props: { Position: UDim2, Width: number, big: boolean?, kind: string, ValueSize: number?, LowAt: number?, Parent: Instance, ZIndex: number? })
	local TweenService = game:GetService("TweenService")
	local RunService = game:GetService("RunService")
	local z = props.ZIndex or 1
	local h = if props.big then 16 else 13
	local rows = if props.big then { back = 0, fill = 1, white = 2, line = 3 } else { back = 4, fill = if props.kind == "mp" then 5 else 6, white = 7, line = 8 }
	local width = props.Width
	local frame = new("Frame", { Position = props.Position, Size = UDim2.fromOffset(width, h), BackgroundTransparency = 1, ZIndex = z, Parent = props.Parent })
	local mids, rights = {}, {}
	-- 세 조각을 이어 붙인 한 겹(부모 = 자르는 칸 또는 막대). 반환: 투명도를 바꿀 그림들
	local function layer(parent: Instance, row: number, zi: number, ox: number, oy: number, color: Color3?, transp: number?): { ImageLabel }
		local capW, hh = BAR.cap / 2, h + BAR.my * 2
		local list = {}
		for i, part in { { 0, BAR.cap }, { BAR.cap, BAR.mid }, { BAR.cap + BAR.mid, BAR.cap } } do
			local im = new("ImageLabel", {
				BackgroundTransparency = 1, Image = IconAssets.bars, ImageRectOffset = Vector2.new(part[1], row * BAR.row), ImageRectSize = Vector2.new(part[2], hh * 2),
				ImageColor3 = color or Color3.new(1, 1, 1), ImageTransparency = transp or 0, Position = UDim2.fromOffset(ox + (if i == 1 then 0 else capW), oy), Size = UDim2.fromOffset(capW, hh), ZIndex = zi, Parent = parent,
			}) :: ImageLabel
			if i == 2 then
				table.insert(mids, im)
			elseif i == 3 then
				table.insert(rights, { im, ox })
			end
			list[i] = im
		end
		return list
	end
	-- 색 겹은 자르는 칸 안에 온 길이로 두고 칸 폭만 줄인다
	local function clip(zi: number): Frame
		return new("Frame", { Position = UDim2.fromOffset(0, -1), Size = UDim2.fromOffset(width, h + 2), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = zi, Parent = frame }) :: Frame
	end
	layer(frame, rows.back, z, -BAR.mx, -BAR.my)
	local trail = clip(z + 1)
	layer(trail, rows.white, z + 1, -BAR.mx, 1 - BAR.my, rgb(255, 232, 214), 0.12)
	local fill = clip(z + 2)
	layer(fill, rows.fill, z + 2, -BAR.mx, 1 - BAR.my)
	local flash = layer(fill, rows.white, z + 3, -BAR.mx, 1 - BAR.my, nil, 1)
	local edge = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 2), Size = UDim2.new(0, 1, 1, -4), BackgroundColor3 = rgb(255, 236, 214), BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = z + 3, Visible = false, Parent = fill })
	layer(frame, rows.line, z + 4, -BAR.mx, -BAR.my)
	local function resize(w: number)
		width = w
		frame.Size = UDim2.fromOffset(w, h)
		local capW = BAR.cap / 2
		for _, im in mids do
			im.Size = UDim2.fromOffset(w + BAR.mx * 2 - capW * 2, h + BAR.my * 2)
		end
		for _, r in rights do
			r[1].Position = UDim2.fromOffset(r[2] + w + BAR.mx * 2 - capW, r[1].Position.Y.Offset)
		end
	end
	resize(width)
	-- 심장 · 영혼 불꽃 · 번개(막대 왼쪽)
	local V, M = IconAssets.menu.vital, IconAssets.menu
	new("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, -17, 0.5, 0), Size = UDim2.fromOffset(V.size, V.size), BackgroundTransparency = 1, Image = M.image,
		ImageRectOffset = Vector2.new((V :: any)[props.kind], V.y), ImageRectSize = Vector2.new(V.size, V.size), ResampleMode = Enum.ResamplerMode.Pixelated, ZIndex = z + 4, Parent = frame,
	})
	local val = UIKit.outline(UIKit.text({ Size = UDim2.fromScale(1, 1), Text = "", TextSize = props.ValueSize or 14, ZIndex = z + 5, Parent = frame }))
	local function span(f: number): UDim2
		return UDim2.fromOffset(if f <= 0 then 0 elseif f >= 1 then width else BAR.tip + (width - BAR.tip * 2) * f, h + 2)
	end
	local function setFlash(t: number)
		for _, im in flash do
			im.ImageTransparency = t
		end
	end
	local cur, trailFrac = 1, 1
	local pending = false
	local lowAt = props.LowAt or 0
	local pulseUntil, lit = 0, false
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not frame.Parent then
			conn:Disconnect()
			return
		end
		local now = os.clock()
		if cur < lowAt and cur > 0 then -- 낮으면 깜빡
			setFlash(1 - 0.38 * (0.5 + 0.5 * math.sin(now * 9)))
			lit = true
		elseif now < pulseUntil then -- 크게 차오르면 반짝
			setFlash(1 - 0.55 * ((pulseUntil - now) / 0.4))
			lit = true
		elseif lit then
			setFlash(1)
			lit = false
		end
	end)
	return {
		frame = frame,
		label = val,
		resize = function(w: number)
			if w ~= width then
				resize(w)
				fill.Size, trail.Size = span(cur), span(trailFrac)
			end
		end,
		set = function(frac: number, text: string?)
			frac = math.clamp(frac, 0, 1)
			val.Text = text or ""
			local d = frac - cur
			if math.abs(d) < 1e-4 then
				return
			end
			cur = frac
			edge.Visible = frac > 0.03 and frac < 0.97
			if math.abs(d) < 0.03 then
				fill.Size = span(frac)
			else
				TweenService:Create(fill, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = span(frac) }):Play()
			end
			if d < 0 then -- 깎임: 잔상은 남았다가 0.35초 뒤 따라 줄어듦(계속 깎이면 0.9초마다 따라잡음)
				if not pending then
					pending = true
					task.delay(0.35, function()
						pending = false
						if cur < trailFrac then
							trailFrac = cur
							TweenService:Create(trail, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = span(cur) }):Play()
						end
					end)
				end
			else
				if frac > trailFrac then
					trailFrac = frac
					trail.Size = span(frac)
				end
				if d > 0.08 then
					pulseUntil = os.clock() + 0.4
				end
			end
		end,
	}
end

-- 판 바탕 지형도 무늬 (포지 한글판처럼 은은하게). assets/ui/contour.png
UIKit.TEXTURE = "rbxassetid://111530698777797"
function UIKit.texture(panel: GuiObject, transparency: number?)
	return new("ImageLabel", {
		Name = "Texture", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = UIKit.TEXTURE, ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(256, 256), ImageTransparency = transparency or 0.86, ImageColor3 = rgb(200, 180, 150), ZIndex = panel.ZIndex, Parent = panel,
	})
end

-- 판 맨 위 제목 띠: 살짝 밝은 띠 + 아래 금선 + 왼쪽 정렬 제목
function UIKit.header(panel: GuiObject, text: string, height: number?, size: number?)
	local h = new("Frame", {
		Name = "Header", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0, height or 38), BackgroundColor3 = rgb(46, 42, 38),
		BorderSizePixel = 0, ZIndex = panel.ZIndex + 1, Parent = panel,
	})
	new("UIGradient", { Transparency = NumberSequence.new(0, 0.75), Parent = h })
	new("Frame", { Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.GOLD, BackgroundTransparency = 0.5, BorderSizePixel = 0, ZIndex = h.ZIndex, Parent = h })
	local t = UIKit.outline(UIKit.text({ Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), Text = text, TextSize = size or 22, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = h.ZIndex, Parent = h }))
	return h, t
end

-- 색 그라데이션 깔기(버튼·강조 줄): 왼쪽(또는 위)에서 진하고 반대쪽으로 흐려짐
function UIKit.wash(parent: GuiObject, color: Color3, from: number?, to: number?, rotation: number?)
	local f = new("Frame", { Name = "Wash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = parent.ZIndex, Parent = parent })
	new("UIGradient", { Rotation = rotation or 0, Transparency = NumberSequence.new(from or 0.5, to or 1), Parent = f })
	return f
end

-- 창 페이드: 창 안의 글자·판·그림·테두리 투명도를 한꺼번에 살짝 올렸다 내린다 + 아주 살짝 커짐.
-- (CanvasGroup은 창을 한 장의 그림으로 다시 그려서 글자가 뿌옇게 보여 쓰지 않는다)
UIKit.FADE_IN = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
UIKit.FADE_OUT = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local FADE_PROPS = {
	GuiObject = { "BackgroundTransparency" },
	TextLabel = { "TextTransparency" },
	TextButton = { "TextTransparency" },
	TextBox = { "TextTransparency" },
	ImageLabel = { "ImageTransparency" },
	ImageButton = { "ImageTransparency" },
	UIStroke = { "Transparency" },
}
local fadeSaved = setmetatable({}, { __mode = "k" }) -- 원래 투명도 기억
local function fadeTargets(root: Instance)
	local list = {}
	for _, d in root:GetDescendants() do
		for class, props in FADE_PROPS do
			if d:IsA(class) then
				for _, prop in props do
					table.insert(list, { d, prop })
				end
			end
		end
	end
	return list
end
function UIKit.fadeGroup(props)
	props.BackgroundTransparency = 1
	local g = new("Frame", props)
	new("UIScale", { Name = "FadeScale", Scale = 0.985, Parent = g })
	return g
end
-- 창을 다 만든 뒤에 부른다: 지금 투명도를 원래 값으로 기억하고, 투명에서 그 값까지 서서히
function UIKit.fadeIn(g: GuiObject)
	local TweenService = game:GetService("TweenService")
	for _, t in fadeTargets(g) do
		local inst, prop = t[1], t[2]
		local saved = fadeSaved[inst] or {}
		fadeSaved[inst] = saved
		saved[prop] = inst[prop]
		inst[prop] = 1
		TweenService:Create(inst, UIKit.FADE_IN, { [prop] = saved[prop] }):Play()
	end
	local s = g:FindFirstChild("FadeScale")
	if s then
		TweenService:Create(s, UIKit.FADE_IN, { Scale = 1 }):Play()
	end
end
function UIKit.fadeOut(g: GuiObject, onDone: (() -> ())?)
	local TweenService = game:GetService("TweenService")
	for _, t in fadeTargets(g) do
		TweenService:Create(t[1], UIKit.FADE_OUT, { [t[2]] = 1 }):Play()
	end
	local s = g:FindFirstChild("FadeScale")
	if s then
		TweenService:Create(s, UIKit.FADE_OUT, { Scale = 0.985 }):Play()
	end
	if onDone then
		task.delay(UIKit.FADE_OUT.Time, onDone)
	end
end

-- 금화 아이콘
-- 12-19 사용자 「돈이랑 영혼석은 약간 픽셀 느낌에 땡그란 동전 — 평면으로 앞에서」: 32픽셀 그림(tools/ui/pixel_coins.py)을 픽셀 그대로 키워 씀
UIKit.COIN_IMAGE = "rbxassetid://133097261665266"
UIKit.SOUL_IMAGE = "rbxassetid://76688267431109" -- 영혼석(보라 동전 + 영혼 불꽃, 사용자 「영혼석 1」)
local function pixelIcon(parent: Instance, name: string, image: string, pos: UDim2, s: number)
	return new("ImageLabel", {
		Name = name, Position = pos, Size = UDim2.fromOffset(s, s), BackgroundTransparency = 1, Image = image,
		ResampleMode = Enum.ResamplerMode.Pixelated, Parent = parent,
	})
end
function UIKit.coin(parent: Instance, pos: UDim2, s: number)
	return pixelIcon(parent, "Coin", UIKit.COIN_IMAGE, pos, s)
end

-- 메뉴 아이콘(흰 선 그림 한 장, assets/ui/icons/menu_icons.png — 128칸 4×2). 색은 ImageColor3로 칠한다
UIKit.ICONS = "rbxassetid://84999000979224"
UIKit.ICON_INDEX = { bag = 0, equip = 1, stats = 2, skill = 3, essence = 4, race = 5, shop = 6, settings = 7 }
UIKit.ICON_IMAGES = { quest = "rbxassetid://99736103145847" } -- 따로 올린 한 장짜리(같은 그림체 — 12-19 퀘스트 두루마리, tools/ui/quest_icon.py)
function UIKit.icon(parent: Instance, name: string, pos: UDim2, s: number, color: Color3?)
	if UIKit.ICON_IMAGES[name] then
		return new("ImageLabel", {
			Name = "Icon", Position = pos, Size = UDim2.fromOffset(s, s), BackgroundTransparency = 1, Image = UIKit.ICON_IMAGES[name],
			ImageColor3 = color or C.GOLD, Parent = parent,
		})
	end
	local i = UIKit.ICON_INDEX[name] or 0
	return new("ImageLabel", {
		Name = "Icon", Position = pos, Size = UDim2.fromOffset(s, s), BackgroundTransparency = 1, Image = UIKit.ICONS,
		ImageRectOffset = Vector2.new((i % 4) * 128, math.floor(i / 4) * 128), ImageRectSize = Vector2.new(128, 128),
		ImageColor3 = color or C.GOLD, Parent = parent,
	})
end

-- 영혼석 아이콘(이름은 예전 그대로 gem — 오른쪽 위 영혼석 칸·영혼석 상점이 씀)
function UIKit.gem(parent: Instance, pos: UDim2, s: number)
	return pixelIcon(parent, "Gem", UIKit.SOUL_IMAGE, pos, s)
end

-- 진행 막대(12-19 사용자 「막대 C 좋다 — 앞으로 게이지는 이런 느낌」): 양 끝 금빛 마름모 + 가는 금테 안에 광택 채움
--   local g = UIKit.gauge({ Position, Width, Color = "gold"|"green"|"violet", Parent })  g.set(0~1)  (높이 24 고정)
UIKit.GAUGE = {
	tip = "rbxassetid://91635395579621", -- 마름모 꼭지(tools/ui/bar_diamond.py)
}
UIKit.GAUGE_COLORS = { -- 위 · 가운데 · 아래
	gold = { Color3.fromRGB(255, 226, 150), Color3.fromRGB(224, 172, 78), Color3.fromRGB(150, 98, 34) },
	green = { Color3.fromRGB(176, 240, 140), Color3.fromRGB(96, 196, 92), Color3.fromRGB(40, 118, 54) },
	violet = { Color3.fromRGB(214, 190, 255), Color3.fromRGB(150, 110, 236), Color3.fromRGB(84, 52, 170) },
}
function UIKit.gauge(props: { Position: UDim2, Width: number, Color: string?, Parent: Instance, ZIndex: number? })
	-- 12-19 막대 C: 양 끝 금빛 마름모 + 가는 금테 어두운 홈 + 위 밝고 아래 진한 채움.
	--   처음엔 한 장 그림을 9-slice 로 늘렸는데 로블록스에서 꼭지가 깨져서 → 꼭지만 그림(UIKit.GAUGE.tip), 홈·채움은 판+그라데이션
	local z = props.ZIndex or 2
	local w = props.Width
	local box = new("Frame", { Name = "Gauge", Position = props.Position, Size = UDim2.fromOffset(w, 24), BackgroundTransparency = 1, ZIndex = z, Parent = props.Parent })
	local track = new("Frame", {
		Position = UDim2.fromOffset(11, 7), Size = UDim2.new(1, -22, 0, 10), BackgroundColor3 = Color3.fromRGB(10, 9, 12),
		BorderSizePixel = 0, ClipsDescendants = true, ZIndex = z, Parent = box,
	})
	new("UIStroke", { Color = Color3.fromRGB(184, 152, 92), Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = track })
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z + 1, Parent = track })
	local grad = new("UIGradient", { Rotation = 90, Parent = fill })
	new("Frame", { Position = UDim2.fromOffset(0, 1), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = z + 2, Parent = fill })
	for _, x in { 0, 1 } do
		new("ImageLabel", {
			AnchorPoint = Vector2.new(x, 0), Position = UDim2.fromScale(x, 0), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1,
			Image = UIKit.GAUGE.tip, ZIndex = z + 3, Parent = box,
		})
	end
	local function paint(color: string)
		local c = UIKit.GAUGE_COLORS[color] or UIKit.GAUGE_COLORS.gold
		grad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, c[1]), ColorSequenceKeypoint.new(0.5, c[2]), ColorSequenceKeypoint.new(1, c[3]) })
	end
	paint(props.Color or "gold")
	local g = { frame = box, fill = fill, border = track }
	function g.set(frac: number, color: string?)
		fill.Size = UDim2.fromScale(math.clamp(frac, 0, 1), 1)
		if color then
			paint(color)
		end
	end
	return g
end

-- ── 12-05 UI 효과(모든 창 공통) ──────────────────────────────────────────
-- 광택: 판 위로 비스듬한 빛줄기가 한 번 스쳐 지나간다. play()를 부르면 다시 스침.
--   UIKit.shine(frame, { strength = 0.9, time = 0.9, every = 7 })  every를 주면 그 간격(초)마다 반복 (width·rotation 은 예전 줄 광택용, 지금은 안 씀)
function UIKit.shine(frame: GuiObject, opts: { [string]: any }?)
	-- 12-11 사용자: 흰 줄이 반짝 지나가는 광택 대신 「은은하게 올라왔다 내려가는」 빛 → 모든 창·버튼 공통
	--   판 전체에 바랜 금빛이 아래에서 천천히 차올라 밝아졌다가 다시 가라앉으며 사라진다(줄 없음)
	local o = opts or {}
	local TweenService = game:GetService("TweenService")
	local clip = new("Frame", { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = frame.ZIndex + (o.z or 30), Parent = frame })
	local glow = new("Frame", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = o.color or Color3.fromRGB(236, 214, 168),
		BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = clip.ZIndex, Parent = clip,
	})
	-- 아래쪽이 조금 더 밝고 위로 갈수록 옅게(빛이 아래에서 올라오는 느낌)
	local grad = new("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 0.6), NumberSequenceKeypoint.new(1, 0),
		}),
		Offset = Vector2.new(0, 0.5),
		Parent = glow,
	})
	-- 가장 밝을 때 투명도(클수록 은은). 12-10 「너무 하얗고 너무 빛남」 기준을 그대로 따름
	local peak = 1 - (1 - (o.strength or 0.9)) * 1.6 -- 판 전체에 퍼지므로 줄보다 조금 진하게(그래도 은은하게)
	local half = (o.time or 2) * 0.6
	local busy = false
	local function play()
		if busy then
			return
		end
		busy = true
		glow.BackgroundTransparency = 1
		grad.Offset = Vector2.new(0, 0.5)
		local up = TweenInfo.new(half, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		local down = TweenInfo.new(half * 1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		TweenService:Create(glow, up, { BackgroundTransparency = peak }):Play()
		local t = TweenService:Create(grad, up, { Offset = Vector2.new(0, 0) })
		t:Play()
		t.Completed:Once(function()
			if not glow.Parent then
				return
			end
			TweenService:Create(glow, down, { BackgroundTransparency = 1 }):Play()
			local t2 = TweenService:Create(grad, down, { Offset = Vector2.new(0, 0.5) })
			t2:Play()
			t2.Completed:Once(function()
				busy = false
			end)
		end)
	end
	if o.every then
		local every = o.every * 2.2 -- 12-10: 「너무 자주」 → 되풀이 간격 2.2배
		task.spawn(function()
			task.wait(o.delay or 0)
			while clip.Parent do
				play()
				task.wait(every)
			end
		end)
	end
	return play, clip
end

-- 마우스를 올리면 칸 위로 연한 광택 + 아주 살짝 커짐, 누르면 살짝 눌림(버튼·메뉴·탭·선택지·칸 공통)
local HOVER_IN = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PRESS = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
function UIKit.hover(frame: GuiObject, button: GuiButton, o: { scale: number? }?)
	local TweenService = game:GetService("TweenService")
	local up = (o and o.scale) or 1.02 -- 12-16 밤: 오른쪽 메뉴 칸은 1.08(사용자 「올린 창이 조금 커지게」)
	local play = nil
	local scale = frame:FindFirstChild("HoverScale") :: UIScale?
	if not scale then
		scale = new("UIScale", { Name = "HoverScale", Parent = frame }) :: any
	end
	local over = false
	local function size(s: number, info: TweenInfo)
		TweenService:Create(scale :: any, info, { Scale = s }):Play()
	end
	button.MouseEnter:Connect(function()
		over = true
		size(up, HOVER_IN)
		if not play then
			play = UIKit.shine(frame, { width = 0.6, strength = 0.95, time = 1.0, z = 4 })
		end
		play()
	end)
	button.MouseLeave:Connect(function()
		over = false
		size(1, HOVER_IN)
	end)
	button.MouseButton1Down:Connect(function()
		size(0.97, PRESS)
	end)
	button.MouseButton1Up:Connect(function()
		size(if over then up else 1, HOVER_IN)
	end)
end

-- 숨 쉬는 빛: 테두리(UIStroke)나 판 투명도를 a↔b 사이로 천천히 오르내린다
function UIKit.breathe(inst: Instance, prop: string, a: number, b: number, period: number?)
	local TweenService = game:GetService("TweenService")
	;(inst :: any)[prop] = a
	local t = TweenService:Create(inst, TweenInfo.new((period or 2.6) / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { [prop] = b })
	t:Play()
	return t
end

-- 뒤 화면 흐리기: 창이 열려 있는 동안 게임 화면만 흐려지고 창은 선명하다
local blurCount = 0
function UIKit.blur(on: boolean, size: number?)
	local Lighting = game:GetService("Lighting")
	local TweenService = game:GetService("TweenService")
	local b = Lighting:FindFirstChild("UIBlur") :: BlurEffect?
	if not b then
		b = new("BlurEffect", { Name = "UIBlur", Size = 0, Parent = Lighting }) :: any
	end
	blurCount = math.max(0, blurCount + (if on then 1 else -1))
	TweenService:Create(b :: any, TweenInfo.new(if on then 0.25 else 0.18, Enum.EasingStyle.Quad), { Size = if blurCount > 0 then (size or 14) else 0 }):Play()
end

return UIKit
