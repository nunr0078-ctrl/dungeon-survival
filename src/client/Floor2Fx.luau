-- 2층 둘레 효과(12-25, 시안 assets/floor2): 횃불·화로·모닥불의 불꽃과 빛, 구역마다 공기에 떠다니는 것
--   불: 서버(Floor2Props.fire)가 꼬리표 VfxFire 로 자리만 알려 준다(속성 Kind torch · basket · camp · ember, S 크기, Near = 이 안에서만 타오름). 가까운 것만 켠다(빛은 가장 가까운 몇 개만 — 폰)
--     3층(12-25): candle 촛불 · hearth 벽난로(속성 Dim 만큼 꺼져 감). 멀리 트인 곳(3층 언덕)에서는 먼 모닥불을 빛 점으로만
--     4층(12-25): soul 공중에 뜬 푸르스름한 불꽃(원작) · soulv 운명의 방 보라 불꽃 · grate 바닥 창살에서 솟는 불 · vent 벽 구멍의 불
--     5층(12-26): black 불의 거울 숲에서 1년 내내 타는 검은 불꽃(원작)
--   공기: 카메라를 따라다니는 큰 상자에서 — 숲 별가루 티끌 · 협곡 흙먼지 바람 · 망자의 땅 낮은 안개 · 사막 모래 바람. 3층 필드는 client/Floor3Fx 가 AIR · HIGH · more 에 더함
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Device = require(ReplicatedStorage.Shared.Device)
local Floor2 = require(ReplicatedStorage.Shared.Config.Floor2)
local VfxAssets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local Kit = require(script.Parent.VfxKit)

local Floor2Fx = {}
local V3, rgb, NR = Vector3.new, Color3.fromRGB, NumberRange.new
local PHONE = Device.PHONE
local LIGHTS = if PHONE then 6 else 14 -- 한꺼번에 켜는 빛
local NEAR = if PHONE then 130 else 210 -- 이 안의 불만 타오름

local function emitter(tex: string, parent: Instance, props): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	local a = VfxAssets.tex[tex]
	e.Texture = a.id
	if a.grid then
		e.FlipbookLayout = (Enum.ParticleFlipbookLayout :: any)["Grid" .. a.grid .. "x" .. a.grid]
		if a.mode == "Static" then -- 칸 하나를 골라 그대로
			e.FlipbookMode, e.FlipbookFramerate, e.FlipbookStartRandom = Enum.ParticleFlipbookMode.Loop, NR(0), true
		else
			e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		end
	end
	e.LightInfluence = 0
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

---------------------------------------------------------------- 불
local FLAME = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 226, 150)), ColorSequenceKeypoint.new(0.35, rgb(255, 150, 52)), ColorSequenceKeypoint.new(1, rgb(176, 44, 16)) })
local KIND = { -- 불꽃 크기 · 빈도 · 빛 닿는 거리 · 빛 세기
	torch = { size = 1.75, rate = 11, range = 48, bright = 1.12, high = 1.2 },
	basket = { size = 2.1, rate = 15, range = 44, bright = 1.1, high = 2 },
	camp = { size = 1.7, rate = 8, range = 34, bright = 1.1, high = 1.6 },
	ember = { size = 0.7, rate = 3, range = 20, bright = 0.9, high = 0.4 },
	candle = { size = 0.7, rate = 7, range = 20, bright = 1.1, high = 0.9, calm = true, rise = 0.3 }, -- rise = 불꽃이 솟는 정도(1 이면 두세 칸: 돌기둥 홈 위로 삐져나왔음)
	hearth = { size = 1.55, rate = 13, range = 36, bright = 1.25, high = 1.4, calm = true },
	soul = { size = 2.3, rate = 9, range = 36, bright = 1.1, high = 1.4, calm = true, float = 0.45 },
	soulv = { size = 2.6, rate = 10, range = 44, bright = 1.3, high = 1.4, calm = true, float = 0.5 },
	grate = { size = 3.4, rate = 26, range = 46, bright = 1.35, high = 3.4, calm = true },
	vent = { size = 2.4, rate = 16, range = 34, bright = 1.2, high = 1.6, calm = true },
	black = { size = 2.6, rate = 12, range = 34, bright = 0.42, high = 1.6, calm = true }, -- 검은 불이라 둘레를 크게 비추지 않음(시안 16 보다 땅이 배로 밝았음, 12-26)
}
-- 4층 시안의 그린 불꽃(tools/floor4_flame.py 열여섯 칸이 끊김 없이 돎): 두 바퀴 사는 그림 한 장을 한 바퀴마다 겹쳐 내보내면 같은 칸끼리 포개져 이어져 보임
local PAINT = { -- 그림 · 한 변(칸) · 가운데를 올릴 만큼(그림 속 불꽃 뿌리가 자리에 오게) · emit = 스스로 빛나는 정도(검은 불꽃은 0 이라야 검게 보임)
	black = { tex = "f5_black", size = 10.5, up = 0.34, emit = 0, tint = rgb(255, 184, 206) }, -- tint: 그림에 곱하는 색(파란 기를 덜어 시안의 검보라로)
	soul = { tex = "f4_soul", size = 8.2, up = 0.2 },
	soulv = { tex = "f4_soulv", size = 9, up = 0.2 },
	grate = { tex = "f4_fire", size = 10.4, up = 0.36 },
	vent = { tex = "f4_fire", size = 6.6, up = 0.3 },
}
local LOOP = 1.28 -- 한 바퀴(초)
local STEADY = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.07, 0), NumberSequenceKeypoint.new(0.57, 0), NumberSequenceKeypoint.new(0.64, 1), NumberSequenceKeypoint.new(1, 1) })
-- 불빛 색(심지 · 가운데 · 끝, 번지는 빛, 둘레를 비추는 빛). 없으면 보통 불
local function hue(a: Color3, b: Color3, c: Color3): ColorSequence
	return ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.35, b), ColorSequenceKeypoint.new(1, c) })
end
local HUE = {
	soul = { hue(rgb(236, 255, 255), rgb(112, 218, 255), rgb(24, 96, 200)), rgb(84, 190, 255), rgb(184, 218, 238), rgb(196, 244, 255) },
	soulv = { hue(rgb(255, 240, 255), rgb(196, 124, 255), rgb(88, 34, 190)), rgb(160, 92, 255), rgb(190, 150, 250), rgb(236, 206, 255) },
	black = { hue(rgb(255, 170, 90), rgb(150, 70, 190), rgb(40, 20, 60)), rgb(150, 52, 104), rgb(255, 158, 138), rgb(255, 178, 110) },
}
local fires: { [BasePart]: any } = {}
local rng = Random.new()

local function build(p: BasePart)
	local kind = p:GetAttribute("Kind") or "torch"
	local d = KIND[kind] or KIND.torch
	local s = (p:GetAttribute("S") or 1) :: number
	local bare = p:GetAttribute("Bare") == true -- 그림만(불티 · 번짐 · 빛 없음)
	for _, c in p:GetChildren() do -- 멀어졌다가 다시 흘러든 불: 전에 붙인 것을 치우고 새로
		if c:IsA("Attachment") or c:IsA("BillboardGui") then
			c:Destroy()
		end
	end
	local at = Instance.new("Attachment")
	at.Name = "Flame"
	at.Parent = p
	local z = d.size * s
	local up_ = d.rise or 1
	local hues = HUE[kind]
	local paint = PAINT[kind]
	if paint then
		z = paint.size * s * 0.3 -- 둘레 빛 · 불티 크기의 기준
	end
	local tall = Instance.new("Attachment") -- 그린 불꽃의 가운데
	if paint then
		tall.Position = V3(0, paint.up * paint.size * s, 0)
		tall.Parent = p
	end
	local list = {
		if paint then emitter(paint.tex, tall, {
			Rate = 0, Lifetime = NR(LOOP * 2), Speed = NR(0, 0), FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = NR(16 / LOOP), FlipbookBlendFrames = true, FlipbookStartRandom = false,
			LightEmission = paint.emit or (if hues then 0.3 else 0.18), Color = ColorSequence.new(paint.tint or Color3.new(1, 1, 1)), Brightness = if hues then 1.15 else 1, Transparency = STEADY, -- 불은 세면 밑동이 하얗게 뭉개짐
 Size = NumberSequence.new(paint.size * s / 2), ZOffset = 0.4,
		}) else emitter("sv_flame", at, { -- 불 혀(맨 앞: Dim 이 이 불꽃을 줄임)
			Rate = d.rate, Lifetime = NR(0.42, 0.72), Speed = NR(1.6 * s * up_, 3.2 * s * up_), SpreadAngle = Vector2.new(9, 9), Acceleration = V3(0, 2.2, 0) * s * up_, Rotation = NR(-10, 10), RotSpeed = NR(-24, 24), Drag = 0.6,
			LightEmission = 0.7, Brightness = if hues then 2.1 else 1.7, Color = if hues then hues[1] else FLAME, Transparency = Kit.seq({ 0.25, 0.05, 0.35, 1 }), Size = Kit.seq({ z * 0.75, z * 1.15, z * 0.6 }), ZOffset = 0.2,
		}),
		emitter("svd_dot", at, { -- 불티
			Rate = d.rate * 0.42, Lifetime = NR(0.9, 2.1), Speed = NR(1.8 * s, 4.6 * s), SpreadAngle = Vector2.new(26, 26), Acceleration = V3(-0.7, 1.5, 0.3), Drag = 0.5,
			LightEmission = 0.9, Brightness = 3, Color = if hues then ColorSequence.new(hues[4], hues[2]) else ColorSequence.new(rgb(255, 214, 140), rgb(236, 96, 34)), Transparency = Kit.seq({ 0.1, 0.1, 0.5, 1 }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.13 * s, 0.05 * s), NumberSequenceKeypoint.new(1, 0) }),
		}),
		emitter("glow", at, { -- 둘레로 번지는 빛
			Rate = 2.2, Lifetime = NR(0.8, 1.2), Speed = NR(0, 0), LightEmission = 1, Brightness = if hues then 1.2 else 0.8, Color = ColorSequence.new(if hues then hues[2] else rgb(255, 142, 62)), Transparency = Kit.seq({ 1, 0.8, 0.8, 1 }), Size = Kit.seq({ z * 2.6, z * 3.2 }), ZOffset = -0.6,
		}),
	}
	if bare then
		for i = #list, 2, -1 do
			(list[i] :: ParticleEmitter):Destroy()
			table.remove(list, i)
		end
	end
	if kind == "candle" then -- 촛불은 불티 없이
		(list[2] :: ParticleEmitter):Destroy()
		table.remove(list, 2)
	end
	if kind ~= "ember" and not d.calm and not PHONE then
		table.insert(list, emitter("smoke_a", at, {
			Rate = 1.6, Lifetime = NR(1.6, 2.6), Speed = NR(2.4 * s, 4 * s), SpreadAngle = Vector2.new(10, 10), Acceleration = V3(-1, 1, 0.4), Rotation = NR(0, 360), RotSpeed = NR(-20, 20), LightInfluence = 0.6,
			Color = ColorSequence.new(rgb(74, 62, 56), rgb(30, 28, 30)), Transparency = Kit.seq({ 1, 0.8, 0.9, 1 }), Size = Kit.seq({ z * 0.8, z * 2.4 }), ZOffset = -1,
		}))
	end
	local l = Instance.new("PointLight")
	l.Color = p:GetAttribute("LC") or if hues then hues[3] elseif kind == "ember" or kind == "grate" or kind == "vent" then rgb(255, 118, 50) else rgb(255, 180, 116) -- 더 붉으면 모래·돌이 온통 주황으로 뜬다
	l.Range = math.min(60, d.range * math.min(1.2, s))
	l.Brightness = 0
	l.Shadows = false
	l.Enabled = false
	local up = Instance.new("Attachment")
	up.Position = V3(0, d.high * s, 0)
	up.Parent = p
	l.Parent = up
	fires[p] = {
		paint = if paint then list[1] else nil, rise = tall.Position, next = 0,
		list = list, light = l, bare = bare, bright = d.bright * (p:GetAttribute("L") or 1), on = false, seed = rng:NextNumber(0, 100), at = at, size = z, rate = d.rate, dim = 0, far = nil :: BillboardGui?, big = (kind == "camp" or kind == "basket" or kind == "torch") and z, near = p:GetAttribute("Near") or NEAR, float = d.float,
	}
	for _, e in list do
		e.Enabled = false
	end
end

local function clean(p: BasePart)
	fires[p] = nil
end

-- 꺼져 가는 불(속성 Dim 0~1)
local function dimTo(f, dim: number)
	f.dim = dim
	local s = 1 - dim * 0.75
	local e = f.list[1] :: ParticleEmitter
	e.Rate = f.rate * (1 - dim * 0.6)
	e.Size = Kit.seq({ f.size * 0.75 * s, f.size * 1.15 * s, f.size * 0.6 * s })
	f.bright = KIND.hearth.bright * (1 - dim)
end

-- 멀리 트인 곳에서 보이는 먼 불: 빛 점 하나
local FAR = 900
local function farGlow(p: BasePart, f, on: boolean)
	local g = f.far
	if on and not g then
		local b = Instance.new("BillboardGui")
		b.Name = "FarGlow"
		b.Size = UDim2.fromScale(f.big * 3.4, f.big * 3.4)
		b.LightInfluence, b.Brightness, b.MaxDistance = 0, 1.6, FAR + 60
		b.StudsOffset = V3(0, f.big * 0.4, 0)
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency, i.Size = 1, UDim2.fromScale(1, 1)
		i.Image, i.ImageColor3 = VfxAssets.tex.glow.id, rgb(255, 150, 66)
		i.Parent = b
		b.Parent = p
		f.far, g = b, b
	end
	if g and g.Enabled ~= on then
		g.Enabled = on
	end
end

---------------------------------------------------------------- 공기. box = 카메라를 따라다니는 상자(가로 150 · 높이 22)
local AIR: { [string]: (BasePart) -> { any } } = {}
local VOL = { Shape = Enum.ParticleEmitterShape.Box, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume }
local function air(tex: string, box: BasePart, props)
	for k, v in VOL do
		props[k] = v
	end
	if PHONE then
		props.Rate *= 0.5
	end
	return emitter(tex, box, props)
end
local function veil(box: BasePart, props) -- 바람에 쓸린 옅은 장막
	props.Rotation = props.Rotation or NR(-10, 10)
	props.RotSpeed = NR(-5, 5)
	props.LightInfluence = props.LightInfluence or 0.6
	return air("dust_veil", box, props)
end
Floor2Fx.emitter, Floor2Fx.air, Floor2Fx.veil, Floor2Fx.AIR = emitter, air, veil, AIR
Floor2Fx.more = nil :: ((Vector3) -> string?)? -- 2층이 아닌 곳의 공기 이름(Floor3Fx · Floor4Fx)
Floor2Fx.floorAt = nil :: ((Vector3) -> number?)? -- 발밑이 지형이 아닌 곳의 바닥 높이(Floor4Fx · Floor5Fx). 지형 위면 nil
function AIR.N(box)
	return {
		air("svd_dot", box, { Rate = 26, Lifetime = NR(4, 8), Speed = NR(0.3, 1.1), SpreadAngle = Vector2.new(180, 180), Acceleration = V3(0, 0.05, 0), LightEmission = 0.9, Brightness = 2.4, Color = ColorSequence.new(rgb(190, 255, 244), rgb(84, 214, 200)), Transparency = Kit.seq({ 1, 0.15, 0.6, 0.15, 1 }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.11, 0.05), NumberSequenceKeypoint.new(1, 0.09, 0.04) }) }),
		veil(box, { Rate = 8, Lifetime = NR(7, 11), Speed = NR(0.3, 1), SpreadAngle = Vector2.new(180, 12), LightInfluence = 0.35, LightEmission = 0.04, Color = ColorSequence.new(rgb(80, 130, 128)), Transparency = Kit.seq({ 1, 0.66, 0.72, 1 }), Size = Kit.seq({ 15, 26 }) }),
	}
end
function AIR.E(box)
	return {
		air("svd_flock", box, { Rate = 24, Lifetime = NR(1.4, 2.6), Speed = NR(20, 32), EmissionDirection = Enum.NormalId.Right, SpreadAngle = Vector2.new(6, 3), Rotation = NR(0, 360), RotSpeed = NR(-40, 40), LightInfluence = 0.5, LightEmission = 0.05, Brightness = 1.4, Color = ColorSequence.new(rgb(196, 146, 106)), Transparency = Kit.seq({ 1, 0.5, 0.6, 1 }), Size = Kit.seq({ 1.6, 2.6 }) }),
		veil(box, { Rate = 9, Lifetime = NR(2.2, 3.6), Speed = NR(14, 23), EmissionDirection = Enum.NormalId.Right, SpreadAngle = Vector2.new(8, 3), Color = ColorSequence.new(rgb(178, 130, 96)), Transparency = Kit.seq({ 1, 0.66, 0.76, 1 }), Size = Kit.seq({ 11, 19 }) }),
	}
end
function AIR.S(box)
	return {
		veil(box, { Rate = 15, Lifetime = NR(6, 10), Speed = NR(0.6, 2), EmissionDirection = Enum.NormalId.Right, SpreadAngle = Vector2.new(180, 6), LightInfluence = 0.25, Color = ColorSequence.new(rgb(130, 140, 154)), Transparency = Kit.seq({ 1, 0.47, 0.53, 1 }), Size = Kit.seq({ 15, 27 }) }),
		air("svd_dot", box, { Rate = 8, Lifetime = NR(4, 7), Speed = NR(0.3, 0.9), SpreadAngle = Vector2.new(180, 180), Acceleration = V3(0.1, -0.15, 0), LightInfluence = 0.5, Brightness = 1.2, Color = ColorSequence.new(rgb(150, 156, 164)), Transparency = Kit.seq({ 1, 0.4, 0.5, 1 }), Size = Kit.seq({ 0.1, 0.08 }) }),
	}
end
function AIR.W(box)
	return {
		air("svd_flock", box, { Rate = 12, Lifetime = NR(1.8, 3), Speed = NR(9, 15), EmissionDirection = Enum.NormalId.Left, SpreadAngle = Vector2.new(8, 3), Rotation = NR(0, 360), RotSpeed = NR(-30, 30), LightInfluence = 0.7, LightEmission = 0.05, Brightness = 1.3, Color = ColorSequence.new(rgb(206, 164, 112)), Transparency = Kit.seq({ 1, 0.6, 0.7, 1 }), Size = Kit.seq({ 1.4, 2.4 }) }),
		-- 모래폭풍 동안만(데쓰웜이 솟을 때): 옆으로 휩쓰는 모래알과 자욱한 모래 장막
		air("svd_flock", box, { Enabled = false, Rate = 90, Lifetime = NR(0.7, 1.3), Speed = NR(52, 84), EmissionDirection = Enum.NormalId.Left, SpreadAngle = Vector2.new(7, 5), Rotation = NR(0, 360), RotSpeed = NR(-90, 90), LightInfluence = 0.6, LightEmission = 0.05, Brightness = 1.6, Color = ColorSequence.new(rgb(222, 180, 128)), Transparency = Kit.seq({ 1, 0.35, 0.5, 1 }), Size = Kit.seq({ 1.8, 3.4 }) }),
		veil(box, { Enabled = false, Rate = 46, Lifetime = NR(1, 1.7), Speed = NR(42, 68), EmissionDirection = Enum.NormalId.Left, SpreadAngle = Vector2.new(9, 5), LightInfluence = 0.5, Brightness = 1.2, Color = ColorSequence.new(rgb(200, 156, 106)), Transparency = Kit.seq({ 1, 0.32, 0.52, 1 }), Size = Kit.seq({ 14, 26 }) }),
		veil(box, { Rate = 4, Lifetime = NR(3, 5), Speed = NR(7, 12), EmissionDirection = Enum.NormalId.Left, SpreadAngle = Vector2.new(10, 3), Color = ColorSequence.new(rgb(176, 132, 88)), Transparency = Kit.seq({ 1, 0.76, 0.84, 1 }), Size = Kit.seq({ 9, 17 }) }),
	}
end
local HIGH = { N = 24, E = 20, S = 5, W = 9 } -- 상자 높이
Floor2Fx.HIGH = HIGH

function Floor2Fx.start()
	for _, p in CollectionService:GetTagged("VfxFire") do
		task.spawn(build, p)
	end
	CollectionService:GetInstanceAddedSignal("VfxFire"):Connect(build)
	CollectionService:GetInstanceRemovedSignal("VfxFire"):Connect(clean)

	local box: Part? = nil
	local kind: string? = nil
	local deepDust: boolean? = nil
	local parts = {}
	local darks: { any } = {} -- 짐승의 소굴 구덩이 바닥의 새까만 판
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	ray.FilterDescendantsInstances = { Workspace.Terrain }
	task.spawn(function()
		while true do
			task.wait(0.35)
			local cam = Workspace.CurrentCamera
			local here = cam.CFrame.Position
			-- 가까운 불만, 빛은 그 가운데 가장 가까운 몇 개
			local near = {}
			local open = game:GetService("Lighting").FogEnd > 640
			for p, f in fires do
				local d = (p.Position - here).Magnitude
				if f.big then
					farGlow(p, f, open and d >= NEAR and d < FAR)
				end
				local dim = p:GetAttribute("Dim")
				if dim and dim ~= f.dim then
					dimTo(f, dim)
				end
				if d < f.near then
					table.insert(near, { f, d })
				elseif f.on then
					f.on = false
					f.light.Enabled = false
					for _, e in f.list do
						e.Enabled = false
					end
				end
			end
			table.sort(near, function(a, b)
				return a[2] < b[2]
			end)
			local i = 0
			for _, n in near do
				local f = n[1]
				i += if f.bare then 0 else 1
				if not f.on then
					f.on, f.next = true, 0
					for _, e in f.list do
						e.Enabled = true
					end
				end
				f.light.Enabled = not f.bare and i <= LIGHTS
			end
			-- 공기
			local dir = Floor2.regionAt(here) or (Floor2Fx.more and Floor2Fx.more(here))
			if dir ~= kind then
				kind = dir
				deepDust = nil
				for _, e in parts do -- 남은 티끌은 다 사라진 뒤 치움
					e.Enabled = false
				end
				if box then
					game:GetService("Debris"):AddItem(box, 10)
				end
				box, parts = nil, {}
				if dir and AIR[dir] then
					local b = Kit.part({ Name = "Floor2Air", Transparency = 1, Size = V3(150, HIGH[dir], 150) })
					b.Parent = Workspace
					box = b
					parts = AIR[dir](b)
				end
			end
			if box and dir then
				local hit = Workspace:Raycast(here, V3(0, -80, 0), ray)
				local y = (Floor2Fx.floorAt and Floor2Fx.floorAt(here)) or (if hit then hit.Position.Y else here.Y - 8)
				box.CFrame = CFrame.new(here.X, y + HIGH[dir] / 2 + 0.5, here.Z) * CFrame.Angles(0, if dir == "E" then -0.21 elseif dir == "W" then 0.32 else 0, 0)
				if dir == "W" then
					local storm = Workspace:GetAttribute("SandstormW") == true
					parts[2].Enabled, parts[3].Enabled = storm, storm
				end
				if dir == "E" then -- 깊은 곳 먼지는 잿빛
					darks = CollectionService:GetTagged("PitDark")
					local deep = Floor2.mood("E", here) > 0.5
					if deep ~= deepDust then
						deepDust = deep
						parts[1].Color = ColorSequence.new(if deep then rgb(132, 142, 160) else rgb(196, 146, 106))
						parts[2].Color = ColorSequence.new(if deep then rgb(96, 106, 124) else rgb(178, 130, 96))
					end
				end
			end
		end
	end)
	-- 불빛 흔들림
	local t = 0
	RunService.Heartbeat:Connect(function(dt)
		t += dt
		if kind == "E" then -- 구덩이에 빠지면 새까만 판을 치움(안에서 보면 몸을 가르는 판으로 보임)
			local ch = Players.LocalPlayer.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			local at = if root then root.Position else V3(0, 999, 0)
			for _, d in darks do
				local o = at - d.Position
				d.LocalTransparencyModifier = if math.abs(o.X) < 8 and math.abs(o.Z) < 8 and o.Y < 5.4 then 1 else 0
			end
		end
		for _, f in fires do
			if f.light.Enabled then
				local n = math.noise(t * 3.1, f.seed) * 0.5 + math.noise(t * 8.3, f.seed + 9) * 0.28
				f.light.Brightness = f.bright * (1 + n * 0.42)
			end
			if f.float and f.on then -- 공중에 뜬 불꽃: 천천히 오르내림
				local o = V3(math.sin(t * 0.7 + f.seed) * 0.2, math.sin(t * 1.25 + f.seed * 2) * f.float, 0)
				f.at.Position = o
				f.paint.Parent.Position = f.rise + o
			end
			if f.paint and f.on and t >= f.next then -- 그린 불꽃 한 장 더(낮은 그래픽에서 빈도가 깎여도 끊기지 않게 직접 내보냄)
				f.paint:Emit(1)
				f.next = if t - f.next > LOOP then t + LOOP else f.next + LOOP
			end
		end
	end)
end

return Floor2Fx
