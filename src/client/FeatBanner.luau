-- 강화 성공 알림 창(12-24 사용자 「위에 따로 창을 만들자, 강화 성공하고 띄워 주게」) — 같은 서버 모두의 화면 위쪽 가운데
--   대장간 +13 · 정수 +7 부터. 연출이 끝난 뒤(서버가 9초 뒤에 보냄) 하나씩 차례로 뜬다
--   FeatBanner.show({ who = 이름, name = 물건 이름, level = 단계, top = 최고 단계, essence = { color, rainbow } 또는 it = 장비 })
--   시안: LocalPlayer 속성 FeatStyle = "A" 가로 띠 · "B" 작은 판 · "C" 글자만
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local GearUI = require(script.Parent.GearUI)
local EssenceOrb = require(script.Parent.EssenceOrb)
local EssenceHalo = require(script.Parent.EssenceHalo)
local Sfx = require(script.Parent.Sfx)

local Banner = {}
local C = UIKit.C
local new = UIKit.new
local IVORY = Color3.fromRGB(240, 234, 220)
local HOLD = 4.6
local GLOW = "rbxassetid://93430779332959" -- 부드러운 빛 점
local OUT, INOUT, QUINT = Enum.EasingDirection.Out, Enum.EasingDirection.InOut, Enum.EasingStyle.Quint

local function tw(i: Instance, t: number, goal, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local x = TweenService:Create(i, TweenInfo.new(t, style or QUINT, dir or OUT), goal)
	x:Play()
	return x
end
local function ends(a: number, mid: number): NumberSequence -- 양 끝이 사라지는 투명도
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(a, mid), NumberSequenceKeypoint.new(1 - a, mid), NumberSequenceKeypoint.new(1, 1) })
end
local function txt(p): TextLabel
	p.BackgroundTransparency = 1
	p.FontFace = p.FontFace or UIKit.Font
	p.TextColor3 = p.TextColor3 or IVORY
	return UIKit.outline(new("TextLabel", p))
end
-- 글자 너비(긴 이름은 잘리지 않고 창이 늘어나게). GetTextBoundsAsync 는 대체 글꼴로 그리는 한글을 좁게 재서 실제 글자칸에서 읽음
local function widthOf(text: string, size: number, font: Font): number
	local g = new("ScreenGui", { Name = "FeatMeasure", Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	local l = new("TextLabel", { Position = UDim2.fromOffset(0, -400), Size = UDim2.fromOffset(2000, 100), BackgroundTransparency = 1, FontFace = font, TextSize = size, Text = text, Parent = g })
	RunService.RenderStepped:Wait()
	local w = math.ceil(l.TextBounds.X) + 4
	g:Destroy()
	return w
end
local function line(parent: Instance, pos: UDim2, size: UDim2, tr: number): Frame
	local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = size, BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = parent })
	new("UIGradient", { Transparency = ends(0.35, tr), Parent = f })
	return f
end

-- 물건 그림 + 뒤에서 천천히 도는 신전 문양(정수는 제 색, 장비는 금)
local function emblem(parent: Instance, d, size: number, at: UDim2): (Frame, () -> ())
	local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = at, Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = 4, Parent = parent })
	local col = if d.essence then EssenceOrb.palette(d.essence.color, d.essence.rainbow).main else C.GOLD
	local rings = {}
	for i, r in { { "ess_halo_a", 2.3, 0.45, 14 }, { "ess_halo_b", 1.75, 0.35, -22 } } do
		rings[i] = { r[4], new("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(r[2], r[2]), BackgroundTransparency = 1,
			Image = (EssenceHalo.IMAGES :: any)[r[1]], ImageColor3 = col, ImageTransparency = r[3], ZIndex = 3, Parent = f,
		}) }
	end
	new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(2, 2), BackgroundTransparency = 1, Image = GLOW, ImageColor3 = col, ImageTransparency = 0.62, ZIndex = 2, Parent = f })
	if d.essence then
		EssenceOrb.view(f, d.essence.color, d.essence.rainbow, size, UDim2.fromScale(0.5, 0.5), 5)
	elseif d.it then
		GearUI.itemArt(f, d.it, d.it.slot, GearUI.color(d.it), size, UDim2.fromScale(0.5, 0.5), 5, UDim2.fromOffset(size, size))
	end
	local conn = RunService.RenderStepped:Connect(function(dt)
		for _, r in rings do
			r[2].Rotation += r[1] * dt
		end
	end)
	return f, function()
		conn:Disconnect()
	end
end

-- 도는 구슬(ViewportFrame)은 글자처럼 옅어지지 않아 작아지며 사라지게
local function shrink(em: Frame)
	local s = em:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = em })
	tw(s, 0.32, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
end

---------------------------------------------------------------- 시안 셋: 판을 만들고 { 틀, 들어오기, 나가기, 그림 끄기 } 를 돌려줌
local STYLES = {}

-- 가 · 가로 띠: 검은 띠가 가운데에서 양옆으로 펼쳐지고 글자가 떠오름
function STYLES.A(gui: Instance, d)
	local tw1, nw = math.max(widthOf(d.name, 25, UIKit.Font), widthOf(d.who, 17, UIKit.Font)), widthOf("+" .. d.level, 52, UIKit.FontHeavy)
	local inner = 62 + 34 + tw1 + 44 + nw -- 그림 · 이름 · 숫자를 한 덩어리로 가운데에
	local W = math.max(760, inner + 300)
	local x0 = (W - inner) / 2
	local g = UIKit.fadeGroup({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(W, 150), Parent = gui })
	local band = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W / 2, 75), Size = UDim2.fromOffset(0, 74), BackgroundColor3 = Color3.fromRGB(8, 8, 10), BorderSizePixel = 0, Parent = g })
	new("UIGradient", { Transparency = ends(0.3, 0.2), Parent = band })
	local l1 = line(g, UDim2.fromOffset(W / 2, 38), UDim2.fromOffset(0, 1), 0.15)
	local l2 = line(g, UDim2.fromOffset(W / 2, 112), UDim2.fromOffset(0, 1), 0.15)
	local body = UIKit.fadeGroup({ Size = UDim2.fromScale(1, 1), Parent = g })
	local em, stop = emblem(body, d, 62, UDim2.fromOffset(x0 + 31, 75))
	txt({ Position = UDim2.fromOffset(x0 + 96, 44), Size = UDim2.fromOffset(tw1, 22), Text = d.who, TextSize = 17, TextColor3 = C.DIM, TextXAlignment = Enum.TextXAlignment.Left, Parent = body })
	txt({ Position = UDim2.fromOffset(x0 + 96, 66), Size = UDim2.fromOffset(tw1, 36), Text = d.name, TextSize = 25, TextXAlignment = Enum.TextXAlignment.Left, Parent = body })
	local num = txt({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromOffset(x0 + inner, 76), Size = UDim2.fromOffset(nw, 70), Text = "+" .. d.level, TextSize = 52, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, TextXAlignment = Enum.TextXAlignment.Right, Parent = body })
	return {
		stop = stop,
		enter = function()
			for _, x in { band, l1, l2 } do
				tw(x, 0.5, { Size = UDim2.new(0, W, 0, x.Size.Y.Offset) })
			end
			body.Visible = false
			task.delay(0.2, function()
				body.Visible = true
				UIKit.fadeIn(body)
				local s = new("UIScale", { Scale = 0.4, Parent = em })
				tw(s, 0.6, { Scale = 1 }, Enum.EasingStyle.Back)
				local s2 = new("UIScale", { Scale = 1.7, Parent = num })
				tw(s2, 0.45, { Scale = 1 })
			end)
		end,
		leave = function()
			UIKit.fadeOut(g)
			shrink(em)
		end,
	}
end

-- 나 · 작은 판: 다른 창들과 같은 돌판이 위에서 내려옴
function STYLES.B(gui: Instance, d)
	local tw1, nw = math.max(widthOf(d.name, 24, UIKit.Font), widthOf(d.who, 17, UIKit.Font)), widthOf("+" .. d.level, 50, UIKit.FontHeavy)
	local W, H = math.max(420, 118 + tw1 + 38 + nw + 24), 104
	local g = UIKit.fadeGroup({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -150), Size = UDim2.fromOffset(W + 80, H + 80), Parent = gui })
	local panel = UIKit.panel({ Position = UDim2.fromOffset(40, 30), Size = UDim2.fromOffset(W, H), BackgroundTransparency = 0.06, noFx = true, Parent = g })
	UIKit.texture(panel, 0.93)
	local shine = UIKit.shine(panel, { strength = 0.9, time = 1.6 })
	local clip = new("Frame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2, Parent = panel })
	local _, stop = emblem(clip, d, 66, UDim2.new(0, 58, 0.5, 0))
	txt({ Position = UDim2.fromOffset(118, 22), Size = UDim2.fromOffset(tw1, 22), Text = d.who, TextSize = 17, TextColor3 = C.DIM, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6, Parent = panel })
	txt({ Position = UDim2.fromOffset(118, 45), Size = UDim2.fromOffset(tw1, 34), Text = d.name, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6, Parent = panel })
	local num = txt({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -24, 0.5, 0), Size = UDim2.fromOffset(nw, 70), Text = "+" .. d.level, TextSize = 50, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 6, Parent = panel })
	return {
		stop = stop,
		enter = function()
			tw(g, 0.55, { Position = UDim2.new(0.5, 0, 0, -8) })
			local s2 = new("UIScale", { Scale = 1.7, Parent = num })
			tw(s2, 0.6, { Scale = 1 })
			task.delay(0.35, shine)
		end,
		leave = function()
			tw(g, 0.45, { Position = UDim2.new(0.5, 0, 0, -170) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end,
	}
end

-- 다 · 글자만: 강화 방처럼 판 없이. 가운데 그림, 그 밑에 이름과 큰 숫자
function STYLES.C(gui: Instance, d)
	local W = 620
	local g = UIKit.fadeGroup({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(W, 230), Parent = gui })
	new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W / 2, 128), Size = UDim2.fromOffset(820, 380), BackgroundTransparency = 1, Image = GLOW, ImageColor3 = Color3.new(), ImageTransparency = 0.18, ZIndex = 1, Parent = g }) -- 글자 뒤 부드러운 그늘
	local em, stop = emblem(g, d, 84, UDim2.fromOffset(W / 2, 76))
	local row = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(W / 2, 134), Size = UDim2.fromOffset(0, 46), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, ZIndex = 6, Parent = g })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	txt({ LayoutOrder = 1, Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, Text = d.name, TextSize = 27, ZIndex = 6, Parent = row })
	txt({ LayoutOrder = 2, Size = UDim2.fromOffset(0, 46), AutomaticSize = Enum.AutomaticSize.X, Text = "+" .. d.level, TextSize = 42, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, ZIndex = 6, Parent = row })
	local l = line(g, UDim2.fromOffset(W / 2, 182), UDim2.fromOffset(0, 1), 0.1)
	txt({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(W / 2, 188), Size = UDim2.fromOffset(400, 26), Text = d.who, TextSize = 18, TextColor3 = C.DIM, ZIndex = 6, Parent = g })
	return {
		stop = stop,
		enter = function()
			UIKit.fadeIn(g)
			local s = new("UIScale", { Scale = 0.3, Parent = em })
			tw(s, 0.7, { Scale = 1 }, Enum.EasingStyle.Back)
			tw(l, 0.8, { Size = UDim2.fromOffset(460, 1) }, QUINT, INOUT)
		end,
		leave = function()
			UIKit.fadeOut(g)
			shrink(em)
		end,
	}
end

---------------------------------------------------------------- 하나씩 차례로
local queue: { any } = {}
local busy = false
local function nextOne()
	local d = table.remove(queue, 1)
	if not d then
		busy = false
		return
	end
	busy = true
	local player = Players.LocalPlayer
	local gui = new("ScreenGui", { Name = "FeatBanner", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 49, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui") }) -- 창·강화 방 위에도 보임
	local holder = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui })
	local vx = (Workspace.CurrentCamera :: Camera).ViewportSize.X
	if vx < 1000 then -- 폰: 통째로 줄임(위쪽 가운데 기준)
		holder.AnchorPoint, holder.Position = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0)
		new("UIScale", { Scale = math.max(0.55, vx / 1000), Parent = holder })
	end
	local s = STYLES[player:GetAttribute("FeatStyle") or "A"](holder, d)
	s.enter()
	Sfx.layer("handBell", nil, { vol = 0.8, pitch = 1.15 })
	Sfx.layer("chime", nil, { vol = 0.7, pitch = 1.2 })
	task.delay(if d.top then HOLD + 2 else HOLD, function()
		s.leave()
		task.delay(0.55, function()
			s.stop()
			gui:Destroy()
			nextOne()
		end)
	end)
end

function Banner.show(d)
	table.insert(queue, d)
	if not busy then
		task.spawn(nextOne)
	end
end

return Banner
