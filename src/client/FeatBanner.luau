-- 강화 성공 알림 창(12-24 사용자 「위에 따로 창을 만들자, 강화 성공하고 띄워 주게」) — 같은 서버 모두의 화면 위쪽 가운데
--   대장간 +13 · 정수 +7 부터. 연출이 끝난 뒤(서버가 9초 뒤에 보냄) 하나씩 차례로 뜬다
--   FeatBanner.show({ who = 이름, name = 물건 이름, level = 단계, top = 최고 단계, essence = { color, rainbow } 또는 it = 장비 })
--   모양은 「다 글자만」 확정(12-24). 떨어진 시안: 가로 띠 · 작은 판(assets/ui/강화성공_알림창_시안.jpg)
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

---------------------------------------------------------------- 강화 방처럼 판 없이 글자만(12-24 사용자 「다」 확정): 가운데 그림, 그 밑에 이름과 큰 숫자, 가는 선, 이룬 사람
local function build(gui: Instance, d)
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
	local s = build(holder, d)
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
