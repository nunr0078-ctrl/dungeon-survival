-- 균열 입구 모양(12-24 사용자 「3번 2번 같이해서」 = 찢어진 틈 + 깨진 유리, 「균열 모양새만 똑같이 하고 색깔이나 분위기는 걸맞게」, 「비칠 풍경도 우리 던전 그림체하고 맞게」)
--   자리는 서버(RiftGate)가 꼬리표 VfxRift 로 알려 준다: 부품 가운데 = 틈 가운데, 속성 H 높이의 절반 · Rift 균열 이름 · OpenAt 열린 때 · CloseAt 닫힌 때
--   겹(뒤 → 앞): 허공의 금(뒤로 휘어 감쌈) · 안으로 파인 구멍 · 속에서 흔들리는 결 · 탄 가장자리 두 벌 · 가장 뜨거운 심지 · 이따금 금을 타고 번쩍 · 유리 열네 조각(그 균열 안의 풍경이 비침)
--   그 둘레: 균열마다 다른 떠다니는 것(까마귀·눈·금화…) · 발밑 연기 · 떠오른 돌 · 작은 번개 · 빛
--   어느 쪽에서 봐도 틈으로 보인다: 판이 보는 사람을 따라 돌되 24도까지 어긋나게 둬서(SWAY) 걸으면 깊이가 느껴지고, 옆에서 가는 줄이 되지 않음. 유리는 한 박자 늦게 따라옴
--   모형·재질 ReplicatedStorage.VFX.Rift ← tools/rift_tear.py(모형 74519170665262) · 유리 그림 tools/rift_dioramas.py → rift_glass.py · 색 Config/RiftLooks. 모형은 +Z 가 앞
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Looks = require(ReplicatedStorage.Shared.Config.RiftLooks)
local VfxAssets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local Kit = require(script.Parent.VfxKit)
local Layers = require(script.Parent.VfxLayers)
local St = require(script.Parent.VfxStreak)
local Sfx = require(script.Parent.Sfx)

local RiftFx = {}
local V3, rgb = Vector3.new, Color3.fromRGB
local rng = Random.new()
local TAU = math.pi * 2
local SWAY = 0.42 -- 판이 보는 사람과 어긋나는 가장 큰 각도(라디안)
local BREAK, OPEN = 0.75, 1.9 -- 깨지는 순간 · 다 열리는 때(OpenAt 부터 초)
local SHUT = 0.5 -- 닫힐 때 유리가 다 빨려 드는 때(CloseAt 부터 초)

-- 겹: 모형, 재질, 앞뒤(높이의 절반 배), 빛 세기, 투명, 색을 고르는 함수
local LAYERS = {
	{ mesh = "sheet_c", skin = "crack", z = -0.2, glow = 1.7, tr = 0, tint = function(l) return l.main end, kind = "crack" },
	{ mesh = "maw", skin = "maw", z = 0, glow = 0.75, tr = 0, tint = function(l) return l.main end, kind = "tear", bowl = true },
	{ mesh = "veil", skin = "veil", z = 0.004, glow = 0.8, tr = 0.15, tint = function(l) return l.deep:Lerp(l.main, 0.45) end, kind = "tear", bowl = true, far = true },
	{ mesh = "sheet_t", skin = "rim_b", z = 0.012, glow = 0.9, tr = 0.12, tint = function(l) return l.deep:Lerp(l.main, 0.6) end, kind = "tear" },
	{ mesh = "sheet_t", skin = "rim_a", z = 0.02, glow = 1.25, tr = 0, tint = function(l) return l.main end, kind = "tear" },
	{ mesh = "sheet_t", skin = "rim_c", z = 0.028, glow = 2.1, tr = 0, tint = function(l) return l.hot end, kind = "tear", far = true },
	{ mesh = "sheet_c", skin = "hot", z = -0.17, glow = 2.6, tr = 1, tint = function(l) return l.hot end, kind = "zap" },
}

local function lib(): any
	return ReplicatedStorage:WaitForChild("VFX"):WaitForChild("Rift")
end
local function wrap(a: number): number
	return (a + math.pi) % TAU - math.pi
end
local function ease(a: number, b: number, x: number): number
	local u = math.clamp((x - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end
local function outBack(u: number, s: number): number
	u -= 1
	return u * u * ((s + 1) * u + s) + 1
end
local function seq(v: any): NumberSequence
	return Kit.seq(v)
end

---------------------------------------------------------------- 입자
local function emitter(tex: string, parent: Instance, props): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	local a = VfxAssets.tex[tex]
	if a then
		e.Texture = a.id
		if a.grid then
			e.FlipbookLayout = (Enum.ParticleFlipbookLayout :: any)["Grid" .. a.grid .. "x" .. a.grid]
			e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		end
	else -- 균열 전용 그림(4×4)
		e.Texture = Looks.motes[tex]
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
		e.FlipbookStartRandom = true
		e.FlipbookFramerate = NumberRange.new(props.Fps or 0)
	end
	e.LightInfluence = 0
	for k, v in props do
		if k ~= "Fps" then
			(e :: any)[k] = v
		end
	end
	e.Parent = parent
	return e
end
local NR = NumberRange.new

-- 균열마다 떠다니는 것. box = 틈을 감싼 상자(세상에 고정), hole = 틈 가운데(판과 함께 돎, 앞 = +Z)
local MOTES: { [string]: (any, BasePart, BasePart, number, any) -> () } = {}
local function add(self: any, e: ParticleEmitter)
	table.insert(self.motes, e)
end
local function dots(self: any, box: BasePart, k: number, look: any, o)
	add(self, emitter("svd_dot", box, {
		Rate = o.rate, Lifetime = NR(o.life[1], o.life[2]), Speed = NR(o.speed[1] * k, o.speed[2] * k), SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180), EmissionDirection = o.dir or Enum.NormalId.Top,
		Acceleration = o.acc * k, Drag = o.drag or 0.6, LightEmission = 0.6, Brightness = o.bright or 2.4, Color = ColorSequence.new(o.a or look.hot, o.b or look.main),
		Transparency = seq({ 1, 0.1, 0.45, 0.1, 0.5, 1 }), Size = seq({ o.size * 0.4 * k, o.size * k, o.size * 0.7 * k, 0 }),
	}))
end
function MOTES.snow(self, box, _hole, k, look)
	add(self, emitter("snow", box, {
		Rate = 15, Lifetime = NR(2.6, 4.6), Speed = NR(0.4 * k, 1.2 * k), SpreadAngle = Vector2.new(180, 180), Acceleration = V3(0.25, -0.42, 0.1) * k, Drag = 0.4, Rotation = NR(0, 360), RotSpeed = NR(-50, 50),
		LightInfluence = 0.35, LightEmission = 0.15, Brightness = 1.5, Color = ColorSequence.new(look.hot), Transparency = seq({ 1, 0.1, 0.15, 1 }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1 * k, 0.05 * k), NumberSequenceKeypoint.new(1, 0.085 * k, 0.04 * k) }),
	}))
end
function MOTES.blizzard(self, box, _hole, k, look)
	add(self, emitter("snow", box, {
		Rate = 34, Lifetime = NR(1.1, 1.9), Speed = NR(4 * k, 7.5 * k), EmissionDirection = Enum.NormalId.Right, SpreadAngle = Vector2.new(14, 9), Acceleration = V3(0, -0.8, 0) * k, Rotation = NR(0, 360), RotSpeed = NR(-160, 160),
		LightInfluence = 0.3, LightEmission = 0.2, Brightness = 1.6, Color = ColorSequence.new(look.hot), Transparency = seq({ 1, 0.1, 0.2, 1 }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1 * k, 0.05 * k), NumberSequenceKeypoint.new(1, 0.08 * k, 0.04 * k) }),
	}))
	add(self, emitter("svd_needle", box, {
		Rate = 3, Lifetime = NR(0.45, 0.8), Speed = NR(7 * k, 11 * k), EmissionDirection = Enum.NormalId.Right, SpreadAngle = Vector2.new(8, 5), Orientation = Enum.ParticleOrientation.VelocityParallel, LightEmission = 0.3, Brightness = 1.2,
		Color = ColorSequence.new(look.hot, look.main), Transparency = seq({ 1, 0.55, 0.7, 1 }), Size = seq({ 0.22 * k, 0.34 * k }), Squash = seq(1.6),
	}))
end
function MOTES.gem(self, box, _hole, k, look)
	add(self, emitter("gem", box, {
		Rate = 3.2, Lifetime = NR(2.4, 4), Speed = NR(0.2 * k, 0.6 * k), SpreadAngle = Vector2.new(180, 180), Acceleration = V3(0, 0.12, 0) * k, Rotation = NR(0, 360), RotSpeed = NR(-30, 30), Fps = 8,
		LightInfluence = 0.25, LightEmission = 0.15, Brightness = 1.9, Color = ColorSequence.new(look.main:Lerp(look.hot, 0.25)), Transparency = seq({ 1, 0, 0, 1 }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.17 * k, 0.07 * k), NumberSequenceKeypoint.new(1, 0.15 * k, 0.06 * k) }),
	}))
	dots(self, box, k, look, { rate = 5, life = { 0.8, 1.8 }, speed = { 0.1, 0.4 }, acc = V3(0, 0.25, 0), size = 0.03 })
end
function MOTES.rainbow(self, box, _hole, k, _look)
	for i, c in { rgb(255, 122, 162), rgb(255, 206, 106), rgb(120, 236, 196), rgb(128, 178, 255), rgb(206, 140, 255) } do
		add(self, emitter("gem", box, {
			Rate = 0.8, Lifetime = NR(2.6, 4.2), Speed = NR(0.2 * k, 0.6 * k), SpreadAngle = Vector2.new(180, 180), Acceleration = V3(0, 0.1, 0) * k, Rotation = NR(0, 360), RotSpeed = NR(-30, 30), Fps = 7,
			LightInfluence = 0.15, LightEmission = 0.2, Brightness = 2.1, Color = ColorSequence.new(c), Transparency = seq({ 1, 0, 0, 1 }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.16 * k, 0.07 * k), NumberSequenceKeypoint.new(1, 0.14 * k, 0.06 * k) }),
		}))
		dots(self, box, k, nil, { rate = 1.6, life = { 0.8, 1.8 }, speed = { 0.1, 0.4 }, acc = V3(0, 0.2, 0), size = 0.032 + i * 0.001, a = c:Lerp(Kit.WHITE, 0.6), b = c })
	end
end
function MOTES.spark(self, box, _hole, k, look) -- 등잔불 불티
	dots(self, box, k, look, { rate = 9, life = { 0.8, 1.9 }, speed = { 0.2, 0.7 }, acc = V3(0, 0.5, 0), size = 0.034, a = rgb(255, 226, 168), b = rgb(232, 138, 52), bright = 3 })
end
function MOTES.sand(self, box, _hole, k, look)
	add(self, emitter("svd_flock", box, {
		Rate = 7, Lifetime = NR(0.8, 1.5), Speed = NR(3 * k, 5.5 * k), EmissionDirection = Enum.NormalId.Right, SpreadAngle = Vector2.new(12, 6), Rotation = NR(0, 360), RotSpeed = NR(-40, 40), LightInfluence = 0.3, LightEmission = 0.1, Brightness = 1.6,
		Color = ColorSequence.new(look.hot, look.main), Transparency = seq({ 1, 0.25, 0.35, 1 }), Size = seq({ 0.3 * k, 0.55 * k }),
	}))
	add(self, emitter("svd_needle", box, {
		Rate = 2.4, Lifetime = NR(0.5, 0.9), Speed = NR(5 * k, 8 * k), EmissionDirection = Enum.NormalId.Right, SpreadAngle = Vector2.new(8, 4), Orientation = Enum.ParticleOrientation.VelocityParallel, LightInfluence = 0.3, LightEmission = 0.1, Brightness = 1.1,
		Color = ColorSequence.new(look.mist), Transparency = seq({ 1, 0.6, 0.75, 1 }), Size = seq({ 0.22 * k, 0.34 * k }), Squash = seq(1.6),
	}))
end
function MOTES.light(self, box, hole, k, look)
	dots(self, box, k, look, { rate = 12, life = { 1.4, 2.8 }, speed = { 0.1, 0.4 }, acc = V3(0, 0.2, 0), size = 0.04, bright = 3 })
	add(self, emitter("svd_glint_a", box, {
		Rate = 2.2, Lifetime = NR(0.5, 0.9), Speed = NR(0), Rotation = NR(0, 90), LightEmission = 0.6, Brightness = 2.2, Color = ColorSequence.new(look.hot), Transparency = seq({ 0.2, 0, 1 }), Size = seq({ 0, 0.3 * k, 0 }),
	}))
	add(self, emitter("svd_rays", hole, { -- 틈에서 쏟아지는 빛살
		Rate = 1.6, Lifetime = NR(1.6, 2.4), Speed = NR(0), Rotation = NR(0, 360), RotSpeed = NR(-8, 8), LockedToPart = true, ZOffset = 0.5 * k, LightEmission = 0.8, Brightness = 1.1, Color = ColorSequence.new(look.core or look.hot), Transparency = seq({ 1, 0.78, 1 }), Size = seq({ 0.8 * k, 1.1 * k }),
	}))
end
function MOTES.star(self, box, _hole, k, look)
	add(self, emitter("svd_glint_b", box, {
		Rate = 7, Lifetime = NR(0.6, 1.3), Speed = NR(0), Rotation = NR(0, 45), LightEmission = 0.6, Brightness = 2.6, Color = ColorSequence.new(look.hot, look.main), Transparency = seq({ 0.2, 0, 0.2, 1 }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.11 * k, 0.07 * k), NumberSequenceKeypoint.new(1, 0) }),
	}))
	dots(self, box, k, look, { rate = 8, life = { 1, 2.4 }, speed = { 0, 0.2 }, acc = V3(0, -0.12, 0), size = 0.028 })
end
function MOTES.coin(self, box, hole, k, look) -- 틈에서 금화가 쏟아져 나옴
	for _, dir in { Enum.NormalId.Back } do
		add(self, emitter("coin", hole, {
			Rate = 4.5, Lifetime = NR(1, 1.35), Speed = NR(0.7 * k, 1.5 * k), EmissionDirection = dir, SpreadAngle = Vector2.new(55, 50), Acceleration = V3(0, -2.1, 0) * k, Rotation = NR(0, 360), RotSpeed = NR(-120, 120), Fps = 18, ZOffset = 0.15 * k,
			LightInfluence = 0.2, LightEmission = 0.05, Brightness = 1.7, Color = ColorSequence.new(rgb(255, 232, 178)), Transparency = seq({ 0.3, 0, 0, 0, 1 }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05 * k), NumberSequenceKeypoint.new(0.2, 0.095 * k, 0.025 * k), NumberSequenceKeypoint.new(1, 0.09 * k, 0.025 * k) }),
		}))
	end
	add(self, emitter("svd_glint_b", box, { Rate = 3.5, Lifetime = NR(0.3, 0.6), Speed = NR(0), LightEmission = 0.6, Brightness = 2.6, Color = ColorSequence.new(look.hot), Transparency = seq({ 0.1, 0, 1 }), Size = seq({ 0, 0.17 * k, 0 }) }))
end
function MOTES.shadow(self, box, hole, k, look)
	add(self, emitter("sv_wisp", hole, { -- 틈에서 기어 나오는 그림자
		Rate = 5, Lifetime = NR(1.2, 2.2), Speed = NR(0.2 * k, 0.8 * k), SpreadAngle = Vector2.new(180, 180), Acceleration = V3(0, 0.18, 0) * k, Drag = 0.8, Rotation = NR(0, 360), RotSpeed = NR(-50, 50), LightEmission = 0, Brightness = 1,
		Color = ColorSequence.new(look.deep:Lerp(rgb(0, 0, 0), 0.5)), Transparency = seq({ 1, 0.2, 0.45, 1 }), Size = seq({ 0.2 * k, 0.5 * k, 0.62 * k }), ZOffset = 0.2 * k,
	}))
	dots(self, box, k, look, { rate = 6, life = { 0.9, 2 }, speed = { 0.1, 0.4 }, acc = V3(0, 0.25, 0), size = 0.034 })
end
function MOTES.ember(self, box, _hole, k, look)
	dots(self, box, k, look, { rate = 20, life = { 1, 2.3 }, speed = { 0.2, 0.9 }, acc = V3(0.1, 0.62, 0), size = 0.036, bright = 3.2, b = look.main })
	add(self, emitter("sv_lick", box, {
		Rate = 2.6, Lifetime = NR(0.45, 0.75), Speed = NR(0.4 * k, 1 * k), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(20, 20), Rotation = NR(-20, 20), LightEmission = 0.5, Brightness = 2, Color = ColorSequence.new(look.hot, look.main), Transparency = seq({ 0.3, 0.1, 1 }), Size = seq({ 0.1 * k, 0.24 * k, 0.16 * k }),
	}))
end
function MOTES.blackfire(self, box, hole, k, look) -- 검은 불꽃 + 붉은 불티
	add(self, emitter("sv_flame", hole, {
		Rate = 9, Lifetime = NR(0.6, 1), Speed = NR(0.5 * k, 1.3 * k), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(26, 26), Rotation = NR(-15, 15), LightEmission = 0, Brightness = 1, ZOffset = 0.2 * k,
		Color = ColorSequence.new(rgb(20, 8, 10), rgb(54, 10, 6)), Transparency = seq({ 0.5, 0.12, 0.4, 1 }), Size = seq({ 0.2 * k, 0.45 * k, 0.32 * k }),
	}))
	dots(self, box, k, look, { rate = 17, life = { 0.9, 2.1 }, speed = { 0.2, 0.9 }, acc = V3(0, 0.6, 0), size = 0.036, bright = 3.2 })
end
function MOTES.feather(self, box, _hole, k, look)
	add(self, emitter("feather", box, {
		Rate = 2.2, Lifetime = NR(3, 4.8), Speed = NR(0.1 * k, 0.5 * k), SpreadAngle = Vector2.new(180, 180), Acceleration = V3(0.05, -0.16, 0) * k, Drag = 0.7, Rotation = NR(0, 360), RotSpeed = NR(-35, 35), Fps = 6,
		LightInfluence = 0.25, LightEmission = 0.2, Brightness = 1.7, Color = ColorSequence.new(look.hot), Transparency = seq({ 1, 0, 0, 1 }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2 * k, 0.06 * k), NumberSequenceKeypoint.new(1, 0.2 * k, 0.06 * k) }),
	}))
	dots(self, box, k, look, { rate = 9, life = { 1.4, 2.8 }, speed = { 0.1, 0.4 }, acc = V3(0, 0.2, 0), size = 0.036, bright = 3 })
end
function MOTES.plume(self, box, _hole, k, look) -- 와이번 깃 + 높은 데 부는 바람
	add(self, emitter("feather", box, {
		Rate = 2.6, Lifetime = NR(1.6, 2.6), Speed = NR(1.4 * k, 3 * k), EmissionDirection = Enum.NormalId.Right, SpreadAngle = Vector2.new(30, 24), Acceleration = V3(0, -0.12, 0) * k, Rotation = NR(0, 360), RotSpeed = NR(-120, 120), Fps = 11,
		LightInfluence = 0.4, LightEmission = 0.05, Brightness = 1.4, Color = ColorSequence.new(look.mist), Transparency = seq({ 1, 0, 0, 1 }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.19 * k, 0.06 * k), NumberSequenceKeypoint.new(1, 0.18 * k, 0.06 * k) }),
	}))
	add(self, emitter("svd_needle", box, {
		Rate = 3, Lifetime = NR(0.5, 0.9), Speed = NR(5 * k, 9 * k), EmissionDirection = Enum.NormalId.Right, SpreadAngle = Vector2.new(8, 5), Orientation = Enum.ParticleOrientation.VelocityParallel, LightEmission = 0.3, Brightness = 1.2,
		Color = ColorSequence.new(look.hot), Transparency = seq({ 1, 0.6, 0.75, 1 }), Size = seq({ 0.22 * k, 0.34 * k }), Squash = seq(1.6),
	}))
end
function MOTES.soul(self, box, _hole, k, look) -- 도깨비불
	add(self, emitter("sv_curl", box, {
		Rate = 2.4, Lifetime = NR(1.4, 2.4), Speed = NR(0.2 * k, 0.6 * k), SpreadAngle = Vector2.new(180, 180), Acceleration = V3(0, 0.2, 0) * k, Rotation = NR(-30, 30), LightEmission = 0.4, Brightness = 1.7, Color = ColorSequence.new(look.hot, look.main), Transparency = seq({ 1, 0.25, 0.4, 1 }), Size = seq({ 0.12 * k, 0.26 * k, 0.2 * k }),
	}))
	dots(self, box, k, look, { rate = 8, life = { 1.2, 2.4 }, speed = { 0.1, 0.4 }, acc = V3(0, 0.28, 0), size = 0.036 })
end
-- 까마귀: 틈 둘레를 도는 새. 입자로는 나는 쪽과 몸이 안 맞아서 한 마리씩 판을 옮긴다(왼쪽으로 날 때는 그림을 뒤집음)
function MOTES.crow(self, box, _hole, k, look)
	self.crows = {}
	for i = 1, 6 do
		local at = Instance.new("Attachment")
		at.Parent = box
		local g = Instance.new("BillboardGui")
		local s = 0.3 * k * rng:NextNumber(0.8, 1.2)
		g.Size, g.LightInfluence, g.Brightness, g.MaxDistance, g.Enabled = UDim2.fromScale(s, s), 0.25, 1, 260, false
		local im = Instance.new("ImageLabel")
		im.BackgroundTransparency, im.Size, im.Image, im.ImageColor3 = 1, UDim2.fromScale(1, 1), Looks.motes.crow, rgb(118, 96, 104)
		im.ImageRectSize = Vector2.new(128, 128)
		im.Parent = g
		g.Parent = at
		table.insert(self.crows, { at = at, g = g, im = im, a = i / 6 * TAU, r = rng:NextNumber(0.95, 1.7), y = rng:NextNumber(0.1, 1.15), v = rng:NextNumber(0.5, 0.85) * (if i % 3 == 0 then -1 else 1), f = rng:NextNumber(0, 16), bob = rng:NextNumber(0, TAU) })
	end
	dots(self, box, k, look, { rate = 6, life = { 1, 2.2 }, speed = { 0.1, 0.4 }, acc = V3(0, 0.3, 0), size = 0.034 })
end
local function flyCrows(self: any, dt: number, right: Vector3, show: boolean)
	local H = self.H
	for _, c in self.crows do
		if c.g.Enabled ~= show then
			c.g.Enabled = show
		end
		if show then
			c.a += c.v * dt
			c.bob += dt * 1.1
			local gliding = math.sin(c.bob * 0.7 + c.r * 9) > 0.45 -- 이따금 날개를 펴고 미끄러짐
			c.f = if gliding then 1 else (c.f + dt * 17) % 16
			c.at.Position = V3(math.cos(c.a) * c.r * H, (c.y + 0.1 * math.sin(c.bob)) * H, math.sin(c.a) * c.r * H * 0.8)
			local vel = V3(-math.sin(c.a), 0, math.cos(c.a) * 0.8) * c.v
			local f = math.floor(c.f)
			local flip = self.box.CFrame:VectorToWorldSpace(vel):Dot(right) < 0
			c.im.ImageRectOffset = Vector2.new((f % 4 + (if flip then 1 else 0)) * 128, math.floor(f / 4) * 128)
			c.im.ImageRectSize = Vector2.new(if flip then -128 else 128, 128)
		end
	end
end

---------------------------------------------------------------- 그림 미리 받기
-- 그림이 다 오기 전에 보이면 판이 통째로 흰 네모가 된다(12-24 확인) → 열리기 전에 화면 구석에 거의 투명한 점으로 그려 받아 두고, 다 온 뒤에 연다
--   「다 왔다」는 표시만 믿으면 안 됨: 여러 장을 한 재질로 합치는 짬이 더 있어서 첫 균열이 흰 네모로 열렸다(12-25 촬영에서 확인) → 다 온 뒤에도 WARM_FRAMES 장을 더 그리고 나서
local WARM_FRAMES = 30
local WARM_MAX = 10 -- 그래도 안 오면 이만큼 기다리고 그냥 연다(초)
local warm: { [string]: { p: BasePart, t: number, ids: { string }, ok: boolean, n: number, done: boolean } } = {}
local function warmUp(name: string)
	if warm[name] then
		return
	end
	local sa = lib():FindFirstChild(name)
	if not sa then
		return
	end
	local p = lib().sheet_t:Clone() :: MeshPart
	p.Name, p.Size, p.DoubleSided, p.Transparency = "Warm_" .. name, V3(0.014, 0.028, 0.01), true, 0.97
	local s = sa:Clone()
	s.Parent = p
	p.Parent = Kit.folder()
	local ids = {}
	for _, c in { s.ColorMapContent, s.EmissiveMaskContent, s.RoughnessMapContent } do
		if c.Uri and c.Uri ~= "" then
			table.insert(ids, c.Uri)
		end
	end
	warm[name] = { p = p, t = os.clock(), ids = ids, ok = false, n = 0, done = false }
end
local function fetched(ids: { string }): boolean
	for _, id in ids do
		local st = ContentProvider:GetAssetFetchStatus(id)
		if st == Enum.AssetFetchStatus.None or st == Enum.AssetFetchStatus.Loading then
			return false
		end
	end
	return true
end
local function warmStep(cam: CFrame)
	local now, k = os.clock(), 0
	for _, w in warm do
		if w.done then
			continue
		end
		if w.ok then
			w.n += 1
		else
			w.ok = fetched(w.ids)
		end
		if w.n > WARM_FRAMES or now - w.t > WARM_MAX then
			w.done = true
			w.p.CFrame = CFrame.new(0, -4000, 0) -- 지우지 않고 감춰 둠(그림이 메모리에 남게)
		else
			k += 1
			w.p.CFrame = cam * CFrame.new(-0.95 + k * 0.03, -0.62, -1)
		end
	end
end
local function arrived(name: string): boolean
	local w = warm[name]
	return not w or w.done
end
local function glassSkin(id: any): string
	return "glass_" .. (if id and lib():FindFirstChild("glass_" .. tostring(id)) then id else "LIGHTRIFT")
end
-- 곧 열릴 균열(서버가 플레이어 속성 RiftSoon 으로 알려 줌)의 그림을 미리 받아 둠
local function prepare(id: any)
	for _, d in LAYERS do
		warmUp(d.skin .. "_skin")
	end
	warmUp(glassSkin(id))
end

---------------------------------------------------------------- 만들기
local function build(host: BasePart): any
	local L = lib()
	local id = host:GetAttribute("Rift")
	local look = Looks.list[id] or Looks.list.LIGHTRIFT
	local H = host:GetAttribute("H") or 5.6
	local c = host.Position
	local f = host.CFrame.LookVector
	local model = Instance.new("Model")
	model.Name = "RiftLook"
	local self: any = {
		host = host, model = model, id = id, look = look, H = H, c = c, yaw0 = math.atan2(f.X, f.Z), clock = rng:NextNumber(0, 50), layers = {}, glass = {}, motes = {}, beats = {}, nextZap = 0, zap = 9, tick = 0,
		P = { hot = look.hot, main = look.main, deep = look.deep, dark = look.deep:Lerp(rgb(0, 0, 0), 0.6), dust = look.mist:Lerp(rgb(158, 150, 144), 0.8), rock = look.mist:Lerp(rgb(70, 66, 64), 0.6) },
		parts = {}, cfs = {},
	}
	self.need, self.wait, self.seen = {}, 0, false
	local function piece(mesh: string, name: string, skin: string): (MeshPart, SurfaceAppearance)
		warmUp(skin)
		self.need[skin] = true
		local p = L[mesh]:Clone() :: MeshPart
		p.Name = name
		local sa = L[skin]:Clone() :: SurfaceAppearance
		sa.Parent = p
		p.Parent = model
		table.insert(self.parts, p)
		return p, sa
	end
	for i, d in LAYERS do
		local p, sa = piece(d.mesh, d.skin .. i, d.skin .. "_skin")
		p.DoubleSided = not d.bowl
		local tint = d.tint(look)
		sa.Color, sa.EmissiveTint, sa.EmissiveStrength = tint, tint, d.glow
		p.Transparency = 1
		table.insert(self.layers, { p = p, sa = sa, d = d, unit = L[d.mesh]:GetAttribute("Unit"), off = L[d.mesh]:GetAttribute("Off"), n = #self.parts, tr = 1, sx = 0, sy = 0, sz = 0 })
	end
	local skin = glassSkin(id)
	for i, s in Looks.shards do
		local p, sa = piece(s[1], "glass" .. i, skin)
		sa.EmissiveStrength = 0.5
		p.Transparency = 1
		local m = L[s[1]]
		table.insert(self.glass, {
			p = p, sa = sa, n = #self.parts, unit = m:GetAttribute("Unit") * s[5], off = m:GetAttribute("Off") * s[5], at = V3(s[2], s[3], s[4]), rot = CFrame.Angles(s[6], s[7], 0) * CFrame.Angles(0, 0, s[8]), ph = s[9], small = s[5] < 0.7 or s[1] == "g6" or s[1] == "g7" or s[1] == "g8",
			tumble = CFrame.Angles(rng:NextNumber(-3, 3), rng:NextNumber(-4, 4), rng:NextNumber(-2, 2)), lag = rng:NextNumber(2.2, 3.6), yaw = 0, k = -1,
		})
		if i <= 5 then -- 큰 조각의 모서리에서 이따금 반짝
			add(self, emitter("svd_glint_a", p, { Rate = 0.35, Lifetime = NR(0.3, 0.5), Speed = NR(0), Rotation = NR(0, 90), LightEmission = 0.6, Brightness = 2.4, ZOffset = 0.4, Color = ColorSequence.new(look.hot), Transparency = seq({ 0.1, 0, 1 }), Size = seq({ 0, 0.2 * H, 0 }) }))
		end
	end

	-- 틈 가운데(판과 함께 돎) · 둘레 상자(세상에 고정) · 발밑
	local hole = Kit.part({ Transparency = 1, Size = V3(0.16 * H, 1.1 * H, 0.1), CFrame = CFrame.new(c) })
	hole.Name, hole.Parent = "Hole", model
	self.hole = hole
	local box = Kit.part({ Transparency = 1, Size = V3(2.7, 1.9, 1.5) * H, CFrame = CFrame.new(c) * CFrame.Angles(0, self.yaw0, 0) })
	box.Name, box.Parent = "Air", model
	self.box = box
	MOTES[look.mote](self, box, hole, H, look)
	local g = Kit.ground(c, H * 1.6) or (c - V3(0, 1.1 * H, 0))
	self.g = g
	local feet = Kit.part({ Transparency = 1, Size = V3(1.5 * H, 0.1, 1.2 * H), CFrame = CFrame.new(g + V3(0, 0.12 * H, 0)) })
	feet.Name, feet.Parent = "Feet", model
	add(self, emitter("glow", feet, { -- 발밑에 깔리는 옅은 안개(둥근 연기 그림은 만화 구름처럼 보여서 부드러운 번짐으로)
		Rate = 7, Lifetime = NR(2.6, 4.2), Speed = NR(0.04 * H, 0.16 * H), SpreadAngle = Vector2.new(180, 180), Drag = 0.5, LightInfluence = 0.5, LightEmission = 0, Brightness = 1.1, ZOffset = -0.5, Squash = seq(-0.55),
		Color = ColorSequence.new(look.mist), Transparency = seq({ 1, 0.8, 0.84, 1 }), Size = seq({ 0.5 * H, 0.95 * H, 1.15 * H }),
	}))
	self.halo = emitter("svd_glow", hole, {
		Rate = 5, Lifetime = NR(1), Speed = NR(0), LockedToPart = true, ZOffset = -0.5 * H, LightEmission = 0.7, Brightness = 0.7, Color = ColorSequence.new(look.deep:Lerp(look.main, 0.55)), Transparency = seq({ 1, 0.86, 1 }), Size = seq(1.35 * H), Squash = seq(0.35),
	})
	add(self, self.halo)
	if look.core then -- 밝은 균열: 구멍 안쪽에서 빛이 샘
		add(self, emitter("svd_glow", hole, {
			Rate = 6, Lifetime = NR(0.8, 1.2), Speed = NR(0), LockedToPart = true, ZOffset = 0.1 * H, LightEmission = 0.8, Brightness = 1.6, Color = ColorSequence.new(look.core), Transparency = seq({ 1, 0.72, 1 }), Size = seq({ 0.24 * H, 0.34 * H }), Squash = seq(1.6),
		}))
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Shadows, light.Brightness = look.core or look.main, math.clamp(H * 4.4, 16, 42), false, 0
	light.Parent = hole
	self.light = light
	-- 떠오른 돌 몇 개(보는 사람을 따라 돌지 않음)
	self.stones = {}
	for i = 1, 6 do
		local a = i / 6 * TAU + rng:NextNumber(-0.4, 0.4)
		local r = rng:NextNumber(0.42, 0.95) * H
		local m = Kit.mesh(({ "rock_a", "rock_b", "rock_c" })[i % 3 + 1], CFrame.new(g), rng:NextNumber(0.07, 0.14) * H / Kit.TONE.size * (if i <= 2 then 1.5 else 1), self.P.rock, { material = Enum.Material.Slate })
		if m then
			m.Parent = model
			table.insert(self.stones, { p = m, at = V3(math.cos(a) * r, rng:NextNumber(0.1, 0.42) * H, math.sin(a) * r), rot = CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), ph = rng:NextNumber(0, TAU), v = rng:NextNumber(-0.25, 0.25), size = m.Size })
		end
	end
	for _, e in self.motes do
		e.Enabled = false
	end
	model.Parent = Kit.folder()
	return self
end

---------------------------------------------------------------- 연출
local function zap(self: any, power: number) -- 금을 타고 번쩍
	self.zap, self.zapPow = 0, power
end
-- 틈의 윤곽 위 한 점(u = -1 아래 ~ 1 위, 옆 = ±1). 폭은 tools/rift_tear.py 의 width
local function rimAt(self: any, u: number, side: number): Vector3
	local w = math.max(0, 1 - math.abs(u) ^ 1.35) * 0.25
	return self.base * V3(side * w * self.H, u * self.H, 0.04 * self.H)
end

local function tickSound(self: any, name: string, vol: number)
	Sfx.layer(name, self.c, { vol = vol })
end

-- 깨질 때·닫힐 때 바닥을 쓸며 퍼지는 먼지. 다른 데서 쓰는 둥근 연기(Kit.dustRing)는 이렇게 크게 쓰면 동그란 공들로 보여서 결이 있는 장막 그림으로(12-25)
local function billow(self: any, r: number, n: number, life: number)
	local c = self.P.dust
	local a0 = rng:NextNumber(0, TAU)
	for i = 1, n do
		local a = a0 + i / n * TAU + rng:NextNumber(-0.25, 0.25)
		local dir = V3(math.cos(a), 0, math.sin(a))
		local at = self.g + dir * r * 0.4 + V3(0, 0.15 * self.H, 0)
		local s = r * rng:NextNumber(0.8, 1.15)
		Kit.emit(CFrame.lookAt(at, at + dir + V3(0, 0.14, 0)), {
			tex = "dust_veil", n = 1, dir = "Front", spread = 8, life = { life * 0.9, life * 1.6 }, size = { s * 0.8, s * 1.7, s * 2.1 }, color = { c, Kit.dark(c, 0.8) },
			speed = { r * 1.5, r * 2.4 }, drag = 3, rot = { -16, 16 }, rotSpeed = { -14, 14 }, li = 0.55, bright = 1, transp = { 0.1, 0.35, 1 }, z = -0.5,
		})
	end
end

local function shatter(self: any)
	local c, H, P = self.c, self.H, self.P
	Sfx.layer("shatterBig", c, { vol = 0.8 })
	Sfx.layer("shatter", c, { vol = 0.55, pitch = 0.85 })
	Sfx.layer("boom", c, { vol = 0.7, pitch = 0.9 })
	Sfx.layer("rumble", c, { vol = 1 })
	Kit.flash(c + self.base.LookVector * -0.6 * H, P.main, H * 7, 0.22, 2.2)
	zap(self, 1)
	-- 유리 가루: 사방으로 튀었다 떨어짐
	Kit.emit(CFrame.new(c), {
		tex = "svd_shard", n = 46, box = V3(0.3 * H, 1.5 * H, 0.2 * H), life = { 0.5, 1.1 }, size = { 0.12 * H, 0.09 * H, 0.03 * H }, color = { P.hot, P.main }, bright = 2.6, le = 0.5,
		speed = { 1.6 * H, 4.6 * H }, spread = 180, acc = V3(0, -3.6 * H, 0), drag = 1.6, orient = "VelocityParallel", rot = { 0, 0 }, squash = { 0.9, 0.3 }, transp = { 0, 0.1, 1 },
	})
	Kit.emit(CFrame.new(c), {
		tex = "svd_glint_b", n = 14, box = V3(1.4, 1.8, 0.8) * H, life = { 0.2, 0.55 }, size = { 0, 0.34 * H, 0 }, color = P.hot, bright = 2.6, le = 0.6, z = 1,
	})
	St.burst(26, function()
		local u, side = rng:NextNumber(-0.8, 0.8), if rng:NextNumber() < 0.5 then -1 else 1
		local p = rimAt(self, u, side)
		local out = (self.base:VectorToWorldSpace(V3(side, u * 1.1, rng:NextNumber(-0.3, 0.8)))).Unit
		return p, out * H * rng:NextNumber(3.2, 6.5)
	end, { P = P, w = 0.028 * H, lenT = 0.06, life = { 0.25, 0.5 }, drag = 3, dots = 16, dotAcc = V3(0, -4, 0) })
	for i = 1, 5 do
		task.delay(i * 0.07, function()
			if self.model.Parent then
				local a = rng:NextNumber(-0.9, 0.9)
				local side = if i % 2 == 0 then 1 else -1
				Kit.bolt(rimAt(self, a * 0.7, side), self.base * (V3(side * rng:NextNumber(0.8, 1.2), a, 0.1) * H), P.main, 0.009 * H, 0.13 * H, 0.12, 2)
			end
		end)
	end
	billow(self, 1.35 * H, 11, 0.75)
	Kit.rocks(self.g, 1.1 * H, 7, P.rock, { size = 0.16 * H })
	Layers.crack(self.g, P, 1.5 * H, nil, { grow = 0.16, life = 0.9, bright = 3, scarLife = 5 })
end

local function openBeats(self: any, t: number)
	local function beat(name: string, at: number, fn: () -> ())
		if t >= at and not self.beats[name] then
			self.beats[name] = true
			if t < at + 0.4 then
				fn()
			end
		end
	end
	for i, at in { 0, 0.24, 0.47 } do -- 허공에 금이 세 번
		beat("tick" .. i, at, function()
			tickSound(self, if i == 3 then "iceCrack" else "iceTick", 0.5 + 0.2 * i)
			tickSound(self, "rumble", 0.4)
			self.pop = 1
			Kit.flash(self.c, self.P.main, self.H * (2 + i), 0.09, 1.4)
			zap(self, 0.5 + 0.17 * i)
			Kit.emit(CFrame.new(self.c), { tex = "svd_shard", n = 5 + i * 3, box = V3(0.3, 0.6, 0.2) * self.H * i / 3, life = { 0.25, 0.5 }, size = { 0.07 * self.H, 0.02 * self.H }, color = { self.P.hot, self.P.main }, bright = 2.4, le = 0.5, speed = { self.H, 2.4 * self.H }, acc = V3(0, -3 * self.H, 0), orient = "VelocityParallel", rot = { 0, 0 }, squash = { 0.8, 0.3 } })
		end)
	end
	beat("break", BREAK, function()
		shatter(self)
	end)
	beat("breath", BREAK + 0.4, function()
		tickSound(self, "backSuck", 0.6)
		tickSound(self, "shimmer", 0.6)
	end)
end

local function closeBeats(self: any, t: number)
	if not self.beats.suck then
		self.beats.suck = true
		if t < 0.4 then
			tickSound(self, "backGlass", 1)
			tickSound(self, "backSuck", 0.9)
			St.stream(60, SHUT * 0.8, function()
				local a = rng:NextNumber(0, TAU)
				local p = self.base * (V3(math.cos(a) * 1.3, math.sin(a) * 1.1, 0.2) * self.H)
				return p, (self.c - p) * rng:NextNumber(2.4, 3.4)
			end, { P = self.P, w = 0.02 * self.H, lenT = 0.1, life = { 0.28, 0.38 }, dots = 10, dotAcc = Vector3.zero })
		end
	end
	if t >= SHUT and not self.beats.shut then
		self.beats.shut = true
		if t < SHUT + 0.4 then
			local H, c, P = self.H, self.c, self.P
			tickSound(self, "shatter", 0.5)
			tickSound(self, "boom", 0.55)
			Kit.flash(c, P.main, H * 7, 0.16, 2.4)
			zap(self, 1)
			Kit.emit(CFrame.new(c), { tex = "svd_star", n = 1, life = { 0.16, 0.16 }, size = { 1.2 * H, 2.6 * H, 0 }, color = P.hot, bright = 2.4, le = 0.7, z = 1, rot = { 0, 90 } })
			St.burst(20, function()
				local u = rng:NextNumber(-0.9, 0.9)
				local a = rng:NextNumber(0, TAU)
				return c + V3(0, u * H, 0), V3(math.cos(a), rng:NextNumber(-0.2, 0.5), math.sin(a)) * H * rng:NextNumber(2, 4.5)
			end, { P = P, w = 0.024 * H, lenT = 0.06, life = { 0.22, 0.42 }, drag = 3, dots = 14, dotAcc = V3(0, -4, 0) })
			billow(self, H, 8, 0.6)
		end
	end
end

---------------------------------------------------------------- 매 프레임
local HIDE = CFrame.new(0, -4000, 0)
local function draw(self: any, dt: number, dist: number, cam: CFrame)
	local H, c = self.H, self.c
	self.clock += dt
	local t = self.clock
	-- 보는 쪽으로 돌기
	local e = cam.Position - c
	local flat = math.sqrt(e.X * e.X + e.Z * e.Z)
	local th = wrap(math.atan2(e.X, e.Z) - self.yaw0)
	local want = self.yaw0 + th - SWAY * math.sin(2 * th)
	if not self.yaw then
		self.yaw = want
		for _, g in self.glass do
			g.yaw = want
		end
	else
		local cap = 5 * math.clamp((flat / H - 0.2) / 1.1, 0.03, 1) * dt -- 바로 앞에서는 천천히(코앞에서 홱 돌지 않게)
		self.yaw += math.clamp(wrap(want - self.yaw) * (1 - math.exp(-9 * dt)), -cap, cap)
	end
	local base = CFrame.new(c) * CFrame.Angles(0, self.yaw, 0)
	self.base = base
	-- 비스듬히 보일수록 구멍을 얕게(그릇 겉면이 테 밖으로 나오지 않게)
	local loc = base:PointToObjectSpace(cam.Position)
	local hollow = math.clamp(math.abs(loc.Z) / math.max(math.abs(loc.X), 0.01) / 2, 0.05, 1)

	-- 여닫힘
	local now = Workspace:GetServerTimeNow()
	local at, off = self.host:GetAttribute("OpenAt"), self.host:GetAttribute("CloseAt")
	local crackK, crackTr, sx, sy, glassK, live = 1, 0, 1, 1, 1, true
	if self.need then
		local ok = true
		for name in self.need do
			ok = ok and arrived(name)
		end
		if ok then
			self.need = nil
		end
	end
	if self.need or (at and now < at) then -- 그림이 오는 중 · 아직 열릴 때가 아님
		if at and now > at then
			self.wait = now - at -- 늦은 만큼 연출도 늦춤(이미 다 열린 것을 처음 볼 때는 아래에서 바로 다 열림)
		end
		crackTr, sx, sy, glassK, live = 1, 0, 0, 0, false
	elseif at and not self.opened then
		local u = now - at - (if self.wait < 5 then self.wait else 0)
		if u >= OPEN then
			self.opened = true
		else
			openBeats(self, u)
			self.pop = math.max(0, (self.pop or 0) - dt * 9)
			local v = u - BREAK
			crackK = if v < 0 then (if u < 0.24 then 0.3 elseif u < 0.47 then 0.52 else 0.76) * (1 + 0.07 * self.pop) else 0.8 + 0.2 * outBack(math.clamp(v / 0.24, 0, 1), 2.4)
			sx = if v < 0 then (if u < 0.24 then 0.05 elseif u < 0.47 then 0.08 else 0.13) + 0.03 * self.pop else math.max(0.1, outBack(math.clamp(v / 0.5, 0, 1), 2.2))
			sy = if v < 0 then (if u < 0.24 then 0.28 elseif u < 0.47 then 0.46 else 0.66) * (1 + 0.05 * self.pop) else 0.62 + 0.38 * outBack(math.clamp(v / 0.32, 0, 1), 1.2)
			glassK = if v < 0 then 0 else outBack(math.clamp(v / 0.75, 0, 1), 1.5)
			live = u > BREAK + 0.45
		end
	end
	if off then
		local u = now - off
		closeBeats(self, u)
		local q = math.clamp(u / SHUT, 0, 1)
		sx, sy, glassK = math.max(1 - q ^ 2.2, 0.03), 1 + 0.12 * q, 1 - q ^ 2.6
		if u >= SHUT then
			sx, glassK = 0, 0
		end
		crackTr = ease(SHUT, SHUT + 0.6, u)
		live = false
	end

	local near = dist < 110
	-- 살아 있는 빛: 가장자리가 제각각 일렁임
	local n1, n2 = math.noise(t * 1.7, 3.1, self.yaw0), math.noise(t * 2.9, 9.7, self.yaw0)
	local breath = 1 + 0.012 * math.sin(t * 1.7)
	self.zap += dt
	if live and near and t > self.nextZap then
		self.nextZap = t + rng:NextNumber(2.2, 6)
		zap(self, rng:NextNumber(0.35, 0.8))
		if dist < 60 then
			tickSound(self, "iceTick", 0.22)
			local s = self.glass[rng:NextInteger(1, 5)]
			local u = rng:NextNumber(-0.6, 0.6)
			Kit.bolt(rimAt(self, u, if s.at.X > 0 then 1 else -1), s.p.Position, self.P.main, 0.011 * H, 0.08 * H, 0.15, 2)
		end
	end
	local amp = 0
	if self.zap < 0.5 then
		local z = self.zap / 0.5
		amp = (self.zapPow or 1) * (1 - z) ^ 1.5 * (if (self.zap > 0.05 and self.zap < 0.09) or (self.zap > 0.17 and self.zap < 0.2) then 0.25 else 1)
	end
	for _, l in self.layers do
		local d = l.d
		local show = near or not d.far
		local kx, ky, kz, tr = 1, 1, 1, d.tr
		if d.kind == "crack" then
			kx, ky, tr = crackK, crackK, crackTr
		elseif d.kind == "zap" then
			kx, ky, tr = crackK, crackK, 1 - amp
			show = show and amp > 0.02
		else
			kx, ky = sx * breath, sy
			kz = if d.bowl then hollow * math.min(1, sx) else 1
			show = show and sx > 0
		end
		if show then
			if math.abs(l.sx - kx) > 0.004 or math.abs(l.sy - ky) > 0.004 or math.abs(l.sz - kz) > 0.02 then
				l.sx, l.sy, l.sz = kx, ky, kz
				l.p.Size = V3(l.unit.X * kx * H, l.unit.Y * ky * H, math.max(l.unit.Z * kz * H, 0.02))
			end
			self.cfs[l.n] = base * CFrame.new(l.off.X * kx * H, l.off.Y * ky * H, (l.off.Z * kz + d.z) * H)
			if d.kind == "tear" then
				l.sa.EmissiveStrength = d.glow * (1 + 0.45 * (if d.skin == "rim_b" then n2 else n1) + amp * 0.6)
			end
		else
			self.cfs[l.n] = HIDE
			tr = 1
		end
		if math.abs(l.tr - tr) > 0.01 or (tr == 1 and l.tr ~= 1) then
			l.tr = tr
			l.p.Transparency = tr
		end
	end
	for _, g in self.glass do
		local show = glassK > 0.01 and (near or not g.small)
		if show then
			g.yaw += wrap(self.yaw - g.yaw) * (1 - math.exp(-g.lag * dt))
			local w = t * 0.62 + g.ph
			local out = 1 - math.min(glassK, 1)
			local p = V3(g.at.X * glassK, g.at.Y * (0.35 + 0.65 * glassK) + 0.022 * math.sin(w * 1.3), g.at.Z + 0.25 * math.sin(out * math.pi) + 0.02 * math.cos(w))
			local spin = if out > 0.002 then CFrame.identity:Lerp(g.tumble, out) else CFrame.identity
			if math.abs(g.k - math.min(1, 0.3 + glassK)) > 0.01 then
				g.k = math.min(1, 0.3 + glassK)
				g.p.Size = g.unit * g.k * H
			end
			self.cfs[g.n] = CFrame.new(c) * CFrame.Angles(0, g.yaw, 0) * CFrame.new(p * H) * spin * CFrame.Angles(0.05 * math.sin(w), 0.07 * math.sin(w * 0.8 + 1), 0.035 * math.sin(w * 0.6 + 2)) * g.rot * CFrame.new(g.off * g.k * H)
		else
			self.cfs[g.n] = HIDE
		end
		local tr = if show then 0 else 1
		if g.tr ~= tr then
			g.tr = tr
			g.p.Transparency = tr
		end
	end
	Workspace:BulkMoveTo(self.parts, self.cfs, Enum.BulkMoveMode.FireCFrameChanged)
	self.hole.CFrame = base * CFrame.new(0, 0, 0.05 * H)
	local lit = if off then math.max(0, 1 - (now - off) / SHUT) elseif self.need then 0 elseif self.opened or not at then 1 else ease(0, OPEN, now - at - self.wait)
	self.light.Brightness = lit * (0.95 + 0.3 * n1 + 1.3 * amp)
	-- 돌: 열리면 떠오르고 닫히면 떨어짐
	local up = if off then 1 - ease(SHUT, SHUT + 0.35, now - off) else lit
	if near then
		for _, s in self.stones do
			local y = s.at.Y * up + 0.035 * H * up * math.sin(t * 0.8 + s.ph)
			s.p.CFrame = CFrame.new(self.g + V3(s.at.X, y, s.at.Z)) * CFrame.Angles(0, t * s.v, 0) * s.rot
		end
	end
	local on = live and near
	if self.on ~= on then
		self.on = on
		for _, m in self.motes do
			m.Enabled = on
		end
	end
	if self.crows then
		flyCrows(self, dt, cam.RightVector, live and dist < 220)
	end
end

---------------------------------------------------------------- 켜기
local active: { [Instance]: any } = {}

function RiftFx.start()
	RunService.RenderStepped:Connect(function(dt)
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local cam = camera.CFrame
		warmStep(cam)
		for host, self in active do
			if not host:IsDescendantOf(Workspace) then
				if self.model then
					self.model:Destroy()
				end
				active[host] = nil
				continue
			end
			local id = host:GetAttribute("Rift")
			local H = host:GetAttribute("H") or 5.6
			local dist = ((host :: BasePart).Position - cam.Position).Magnitude
			local reach = 220 + H * 22
			if self.model then
				local off = host:GetAttribute("CloseAt")
				if dist > reach + 40 or self.id ~= id or self.openAt ~= host:GetAttribute("OpenAt") or (off and Workspace:GetServerTimeNow() - off > 1.4) then
					self.model:Destroy()
					active[host] = {}
				else
					draw(self, dt, dist, cam)
				end
			elseif id and dist < reach and not host:GetAttribute("CloseAt") then
				local s = build(host :: BasePart)
				s.openAt = host:GetAttribute("OpenAt")
				active[host] = s
			end
		end
	end)
	local function addHost(host: Instance)
		if host:IsA("BasePart") and not active[host] then
			active[host] = {}
		end
	end
	local me = Players.LocalPlayer
	local function soon()
		local id = me:GetAttribute("RiftSoon")
		if id then
			prepare(id)
		end
	end
	me:GetAttributeChangedSignal("RiftSoon"):Connect(soon)
	task.spawn(soon)
	for _, h in CollectionService:GetTagged("VfxRift") do
		addHost(h)
	end
	CollectionService:GetInstanceAddedSignal("VfxRift"):Connect(addHost)
end

return RiftFx
