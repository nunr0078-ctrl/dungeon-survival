-- 메인 퀘스트 탭 시안(12-23) — 플레이 중 Client 에서 _G.MQ("A"|"B"|"C")
local P = game.Players.LocalPlayer
local S = game.ReplicatedStorage.Shared
local UIKit = require(S.UIKit)
local Icons = require(S.Config.IconAssets)
local Window = require(P.PlayerScripts.Client.Window)
local new, C = UIKit.new, UIKit.C
local L, R, M = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local GOLDT, SOULT = Color3.fromRGB(255, 214, 120), Color3.fromRGB(206, 182, 255)
local function txt(p)
	p.BackgroundTransparency = 1; p.FontFace = p.FontFace or UIKit.Font; p.TextColor3 = p.TextColor3 or C.TEXT; p.TextSize = p.TextSize or 16; p.RichText = true
	return UIKit.outline(new("TextLabel", p))
end
local function dia(parent, x, y, s, col, fill)
	local d = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(s, s), Rotation = 45, BackgroundColor3 = if fill then col else C.WELL, BorderSizePixel = 0, ZIndex = 4, Parent = parent })
	new("UIStroke", { Color = col, Thickness = 1.5, Parent = d })
	return d
end
local STEPS = {
	{ "정수 두 칸 채우기", "2 / 2", 1 }, { "볼그림에게 무기 +5", "+5", 1 }, { "4층 천공의 탑 오르기", "완료", 1 },
	{ "5층 이프리트 쓰러뜨리기", "0 / 1", 0 }, { "교관에게 보고", "", -1 },
}
local function rewards(parent, x, y, gap)
	UIKit.coin(parent, UDim2.fromOffset(x, y), 28); txt({ Position = UDim2.fromOffset(x + 36, y), Size = UDim2.fromOffset(110, 28), Text = "150,000", TextColor3 = GOLDT, TextXAlignment = L, TextSize = 17, Parent = parent })
	UIKit.gem(parent, UDim2.fromOffset(x + gap, y), 28); txt({ Position = UDim2.fromOffset(x + gap + 36, y), Size = UDim2.fromOffset(110, 28), Text = "영혼석 3", TextColor3 = SOULT, TextXAlignment = L, TextSize = 17, Parent = parent })
end
local function button(parent, pos, size, text)
	local f = UIKit.panel({ small = true, Position = pos, Size = size, Parent = parent })
	UIKit.wash(f, C.GOLD, 0.35, 0.85, 90).ZIndex = 0
	txt({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = 16, TextColor3 = Color3.fromRGB(255, 232, 170), Parent = f })
	return f
end
local function stepRow(parent, y, w, s, h)
	local st = s[3]
	local f = UIKit.panel({ small = true, Position = UDim2.fromOffset(12, y), Size = UDim2.fromOffset(w, h or 44), Parent = parent })
	if st == 0 then Window.select(f, true) elseif st == 1 then UIKit.wash(f, C.GOOD, 0.86, 1, 0).ZIndex = 0 end
	dia(f, 22, (h or 44) / 2, 11, if st == 1 then C.GOOD elseif st == 0 then C.GOLD else C.INNER, st >= 0)
	txt({ Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -130, 1, 0), Text = s[1], TextSize = 16, TextXAlignment = L, TextColor3 = if st == 1 then C.DIM elseif st == 0 then C.TEXT else C.DIM, Parent = f })
	txt({ Position = UDim2.new(1, -96, 0, 0), Size = UDim2.fromOffset(84, h or 44), Text = s[2], TextSize = 15, TextXAlignment = R, TextColor3 = if st == 1 then C.GOOD else C.GOLD, Parent = f })
end
local function portrait(parent, pos, size)
	local box = UIKit.panel({ small = true, Position = pos, Size = size, ClipsDescendants = true, Parent = parent })
	UIKit.wash(box, C.GOLD, 0.7, 1, 270).ZIndex = 0
	local src
	for _, d in workspace:GetDescendants() do
		if d:IsA("Model") and d:FindFirstChildOfClass("Humanoid") and (d.Name:find("Instructor") or d.Name:find("Warrior") or d.Name:find("브론")) then src = d break end
	end
	if src then
		local vp = new("ViewportFrame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundTransparency = 1, Ambient = Color3.fromRGB(150, 140, 130), LightColor = Color3.fromRGB(255, 236, 200), LightDirection = Vector3.new(-1, -1, -1), ZIndex = 2, Parent = box })
		local was = src.Archivable; src.Archivable = true
		local cl = src:Clone(); src.Archivable = was
		for _, d in cl:GetDescendants() do if d:IsA("BillboardGui") or d:IsA("ProximityPrompt") or d:IsA("LuaSourceContainer") then d:Destroy() end end
		local wm = new("WorldModel", { Parent = vp }); cl.Parent = wm
		local head = cl:FindFirstChild("Head") or cl.PrimaryPart
		local cam = new("Camera", { FieldOfView = 30, Parent = vp })
		cam.CFrame = CFrame.lookAt((head.CFrame * CFrame.new(1.2, 0.1, -7)).Position, head.Position - Vector3.new(0, 0.9, 0))
		vp.CurrentCamera = cam
	end
	return box, src and src.Name
end
local function tabs(body)
	for i, t in { { "메인 퀘스트", "Lv 20 · 3 / 5" }, { "오늘의 목표", "1 / 3 완료" }, { "받은 의뢰", "2개 · 3개까지" }, { "업적", "11 / 31" } } do
		local f = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, (i - 1) * 66), Size = UDim2.fromOffset(170, 58), Parent = body })
		Window.select(f, i == 1)
		txt({ Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 26), Text = t[1], TextColor3 = if i == 1 then C.GOLD else C.TEXT, TextXAlignment = L, Parent = f })
		txt({ Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 0, 20), Text = t[2], TextSize = 13, TextColor3 = C.DIM, TextXAlignment = L, Parent = f })
	end
end
local D = {}
-- A: 위에 Lv 5~50 길, 아래 왼쪽 할 일 · 오른쪽 보상과 다음에 열리는 것
D.A = function(main, W, H)
	local road = UIKit.panel({ small = true, Size = UDim2.fromOffset(W, 86), Parent = main })
	local x0, x1 = 40, W - 40
	new("Frame", { Position = UDim2.fromOffset(x0, 33), Size = UDim2.fromOffset(x1 - x0, 3), BackgroundColor3 = C.WELL, BorderSizePixel = 0, Parent = road })
	new("Frame", { Position = UDim2.fromOffset(x0, 33), Size = UDim2.fromOffset((x1 - x0) * 3 / 9 + 26, 3), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = road })
	for i = 1, 10 do
		local lv = i * 5; local x = x0 + (x1 - x0) * (i - 1) / 9; local big = lv % 10 == 0
		local col = if lv <= 20 then C.GOLD else C.INNER
		if lv == 20 then local g = dia(road, x, 34, 32, C.GOLD, false); g.BackgroundTransparency = 1; g.ZIndex = 3 end
		dia(road, x, 34, if big then 21 else 10, col, lv <= 20)
		txt({ Position = UDim2.fromOffset(x - 35, 56), Size = UDim2.fromOffset(70, 22), Text = if big then "Lv " .. lv else tostring(lv), TextSize = if big then 15 else 12, TextColor3 = if lv == 20 then C.GOLD elseif lv < 20 then C.TEXT else C.DIM, Parent = road })
	end
	local a = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, 96), Size = UDim2.fromOffset(464, H - 96), Parent = main })
	txt({ Position = UDim2.fromOffset(14, 8), Size = UDim2.fromOffset(300, 30), Text = "정수의 힘", TextSize = 22, TextColor3 = C.GOLD, TextXAlignment = L, Parent = a })
	txt({ Position = UDim2.new(1, -130, 0, 8), Size = UDim2.fromOffset(116, 30), Text = "3 / 5", TextSize = 18, TextXAlignment = R, Parent = a })
	for i, s in STEPS do stepRow(a, 46 + (i - 1) * 52, 440, s, 45) end
	local b = UIKit.panel({ small = true, Position = UDim2.fromOffset(474, 96), Size = UDim2.fromOffset(W - 474, 158), Parent = main })
	txt({ Position = UDim2.fromOffset(14, 8), Size = UDim2.fromOffset(200, 26), Text = "보상", TextSize = 17, TextColor3 = C.GOLD, TextXAlignment = L, Parent = b })
	txt({ Position = UDim2.fromOffset(14, 38), Size = UDim2.fromOffset(240, 34), Text = '경험치 <font size="24">35,000</font>', TextSize = 16, TextXAlignment = L, Parent = b })
	rewards(b, 14, 78, 128)
	txt({ Position = UDim2.fromOffset(14, 116), Size = UDim2.fromOffset(240, 28), Text = "칭호 「정식 탐험가」", TextSize = 16, TextColor3 = GOLDT, TextXAlignment = L, Parent = b })
	local c = UIKit.panel({ small = true, Position = UDim2.fromOffset(474, 264), Size = UDim2.fromOffset(W - 474, H - 264), Parent = main })
	UIKit.wash(c, Color3.fromRGB(150, 110, 240), 0.8, 1, 0).ZIndex = 0
	txt({ Position = UDim2.fromOffset(14, 8), Size = UDim2.fromOffset(240, 26), Text = "다음  Lv 30", TextSize = 17, TextColor3 = C.GOLD, TextXAlignment = L, Parent = c })
	txt({ Position = UDim2.fromOffset(14, 36), Size = UDim2.new(1, -28, 0, 56), Text = "종족 강화 · 균열", TextSize = 19, TextXAlignment = L, TextYAlignment = Enum.TextYAlignment.Top, Parent = c })
	button(c, UDim2.new(0, 12, 1, -52), UDim2.new(1, -24, 0, 42), "길 안내 켜기")
end
-- B: 교관이 직접 부르는 느낌 — 얼굴·한마디 + 지금 할 일 하나를 크게
D.B = function(main, W, H)
	local top = UIKit.panel({ small = true, Size = UDim2.fromOffset(W, 236), Parent = main })
	local _, nm = portrait(top, UDim2.fromOffset(12, 12), UDim2.fromOffset(190, 212)); D.found = nm
	txt({ Position = UDim2.fromOffset(218, 12), Size = UDim2.fromOffset(300, 24), Text = "전사 교관 브론 하겐", TextSize = 15, TextColor3 = C.DIM, TextXAlignment = L, Parent = top })
	txt({ Position = UDim2.fromOffset(218, 36), Size = UDim2.new(1, -234, 0, 52), Text = "“불을 두려워하는 놈은 아직 새내기다. 가서 잡아 와라.”", TextSize = 18, TextWrapped = true, TextXAlignment = L, TextYAlignment = Enum.TextYAlignment.Top, Parent = top })
	Window.goldLine(top, UDim2.fromOffset(218, 98), UDim.new(1, -240))
	txt({ Position = UDim2.fromOffset(218, 106), Size = UDim2.new(1, -234, 0, 38), Text = "5층 이프리트 쓰러뜨리기", TextSize = 26, TextColor3 = C.GOLD, TextXAlignment = L, Parent = top })
	UIKit.gauge({ Position = UDim2.fromOffset(218, 150), Width = 330, Color = "gold", Parent = top }).set(0.04)
	txt({ Position = UDim2.fromOffset(560, 148), Size = UDim2.fromOffset(100, 28), Text = "0 / 1", TextSize = 18, TextXAlignment = L, Parent = top })
	button(top, UDim2.fromOffset(218, 182), UDim2.fromOffset(180, 42), "길 안내 켜기")
	-- 아래: 다섯 단계를 한 줄로 + 보상 줄
	local bw = (W - 4 * 8) / 5
	for i, s in STEPS do
		local f = UIKit.panel({ small = true, Position = UDim2.fromOffset((i - 1) * (bw + 8), 246), Size = UDim2.fromOffset(bw, 92), Parent = main })
		if s[3] == 0 then Window.select(f, true) elseif s[3] == 1 then UIKit.wash(f, C.GOOD, 0.84, 1, 90).ZIndex = 0 end
		dia(f, bw / 2, 20, 12, if s[3] == 1 then C.GOOD elseif s[3] == 0 then C.GOLD else C.INNER, s[3] >= 0)
		txt({ Position = UDim2.fromOffset(8, 34), Size = UDim2.new(1, -16, 0, 50), Text = s[1], TextSize = 14, TextWrapped = true, TextColor3 = if s[3] == 0 then C.TEXT else C.DIM, Parent = f })
	end
	local r = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, 348), Size = UDim2.fromOffset(W, H - 348), Parent = main })
	txt({ Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0, 60, 1, 0), Text = "보상", TextSize = 17, TextColor3 = C.GOLD, TextXAlignment = L, Parent = r })
	txt({ Position = UDim2.fromOffset(76, 0), Size = UDim2.new(0, 140, 1, 0), Text = "경험치 35,000", TextSize = 17, TextXAlignment = L, Parent = r })
	rewards(r, 226, math.floor((H - 348 - 28) / 2), 130)
	txt({ Position = UDim2.new(1, -212, 0, 0), Size = UDim2.new(0, 196, 1, 0), Text = "칭호 「정식 탐험가」", TextSize = 16, TextColor3 = GOLDT, TextXAlignment = R, Parent = r })
end
-- C: 다섯 장이 늘어선 카드 — 지금 장만 펼쳐지고 나머지는 접힘
D.C = function(main, W, H)
	local side, gap = 104, 8
	local bigW = W - 4 * (side + gap)
	local x = 0
	for i, t in { { 10, "첫 장비", "대장간 · 거래소", 1 }, { 20, "정수의 힘", "", 0 }, { 30, "피의 힘", "종족 강화 · 균열", -1 }, { 40, "깊은 곳", "정수 강화 · 9층", -1 }, { 50, "심연", "하드 던전", -1 } } do
		local on = t[4] == 0
		local w = if on then bigW else side
		local f = UIKit.panel({ small = true, Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(w, H), Parent = main })
		x += w + gap
		if on then
			Window.select(f, true)
			txt({ Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(80, 28), Text = "Lv 20", TextSize = 16, TextColor3 = C.DIM, TextXAlignment = L, Parent = f })
			txt({ Position = UDim2.fromOffset(66, 8), Size = UDim2.new(1, -80, 0, 30), Text = "정수의 힘", TextSize = 22, TextColor3 = C.GOLD, TextXAlignment = L, Parent = f })
			for k, s in STEPS do stepRow(f, 44 + (k - 1) * 45, w - 24, { s[1], if s[3] == 0 then s[2] else "", s[3] }, 39) end
			txt({ Position = UDim2.fromOffset(14, 274), Size = UDim2.new(1, -28, 0, 28), Text = "경험치 35,000 · 칭호 「정식 탐험가」", TextSize = 15, TextXAlignment = L, Parent = f })
			rewards(f, 14, 306, 130)
			button(f, UDim2.new(0, 12, 1, -54), UDim2.new(1, -24, 0, 44), "길 안내 켜기")
		else
			local done = t[4] == 1
			if done then UIKit.wash(f, C.GOOD, 0.82, 1, 90).ZIndex = 0 end
			dia(f, w / 2, 40, 24, if done then C.GOOD else C.INNER, done)
			txt({ Position = UDim2.fromOffset(4, 70), Size = UDim2.new(1, -8, 0, 30), Text = "Lv " .. t[1], TextSize = 20, TextColor3 = if done then C.TEXT else C.DIM, Parent = f })
			txt({ Position = UDim2.fromOffset(6, 104), Size = UDim2.new(1, -12, 0, 26), Text = t[2], TextSize = 16, TextColor3 = if done then C.GOLD else C.DIM, Parent = f })
			txt({ Position = UDim2.fromOffset(8, 140), Size = UDim2.new(1, -16, 0, 80), Text = t[3], TextSize = 14, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C.DIM, Parent = f })
			txt({ Position = UDim2.new(0, 4, 1, -44), Size = UDim2.new(1, -8, 0, 32), Text = if done then "완료" else "잠김", TextSize = 15, TextColor3 = if done then C.GOOD else C.DIM, Parent = f })
		end
	end
end
_G.MQ = function(k)
	local win = Window.open({ name = "QuestMock", title = "퀘스트", W = 960, H = 520 })
	tabs(win.body)
	win.setSub('메인 퀘스트 <font color="#D6B46C">Lv 20 · 3 / 5</font>')
	win.show(); task.wait(0.4)
	local s = win.body.AbsoluteSize; local k2 = 960 / win.panel.AbsoluteSize.X
	local W, H = math.floor(s.X * k2 - 182), math.floor(s.Y * k2)
	D[k](new("Frame", { Position = UDim2.fromOffset(182, 0), Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Parent = win.body }), W, H)
	return W .. "x" .. H .. " " .. tostring(D.found)
end
return "ready"
