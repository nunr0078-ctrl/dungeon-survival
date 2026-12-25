-- 3층 순례자의 길 화면(12-25, 시안 assets/floor3 자리 1~20). DungeonClient 가 3층에 있는 동안 enter → 매 프레임 step(dt, 자리) → leave 를 부른다
--   조명      필드마다(Config/Floor3.LIGHTING) 부드럽게 섞음 · 꽃밭을 드나들 때만 바로 바꿈
--   안개 띠   하늘 아래쪽을 지금 안개 색으로 덮어 땅과 하늘이 이어지게. 카메라를 따라다니는 하늘 모형(ReplicatedStorage.DungeonFx.F3Dome, 45도씩 여덟 쪽)
--             안개 끝보다 멀리 두면 로블록스가 안개 색으로 칠해 주니 색을 따로 맞추지 않는다. 한 통으로 만들면 가운데가 카메라라 투명한 것 중 맨 나중에 그려져 불꽃·홀씨를 가림 → 여덟 쪽
--   첨탑 끝   위로 갈수록 옅어지는 상자(F3Fade). 숲 안에서는 안개가 짧으니 더 아래에서부터 사라짐
--   지형 색 이 층에 있는 동안 내 화면에서만 바꿈(Floor3.PALETTE)
--   물결 · 숲 위에 고인 보랏빛 안개(밖에서 볼 때) · 필드마다 공기(Floor2Fx.AIR 에 더함) · 은빛 홀씨(Workspace.SilverAt) · 꽃밭 굴뚝 연기
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Device = require(ReplicatedStorage.Shared.Device)
local Floor3 = require(ReplicatedStorage.Shared.Config.Floor3)
local Kit = require(script.Parent.VfxKit)
local Floor2Fx = require(script.Parent.Floor2Fx)

local Floor3Fx = {}
local V2, V3, rgb, NR, CS = Vector2.new, Vector3.new, Color3.fromRGB, NumberRange.new, ColorSequence.new
local PHONE = Device.PHONE
local ID = "rbxassetid://"
local TEX = { -- tools/floor3_fx.py
	band = ID .. 137198792827314, haze = ID .. 99145254876778, fade = ID .. 96565181926154,
	ripple = ID .. 118013538726853, seed = ID .. 126848356123028, petal = ID .. 91470702070543,
}
local ORIGIN, WITCH_R = Floor3.ORIGIN, Floor3.FIELDS.WITCH.r
local emitter, air, veil = Floor2Fx.emitter, Floor2Fx.air, Floor2Fx.veil

---------------------------------------------------------------- 필드마다 공기(카메라를 따라다니는 상자는 Floor2Fx 가 맡음)
local AIR, HIGH = Floor2Fx.AIR, Floor2Fx.HIGH
local ALL = V2(180, 180)
local function dots(box: BasePart, rate: number, a: Color3, b: Color3, size: number, bright: number, o: any?)
	local p = { Rate = rate, Lifetime = NR(4, 8), Speed = NR(0.3, 1.1), SpreadAngle = ALL, LightEmission = 0.9, Brightness = bright, Color = CS(a, b), Transparency = Kit.seq({ 1, 0.15, 0.6, 0.15, 1 }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size, size * 0.45), NumberSequenceKeypoint.new(1, size * 0.8, size * 0.4) }) }
	for k, v in o or {} do
		p[k] = v
	end
	return air("svd_dot", box, p)
end
local function mistOf(box: BasePart, rate: number, color: Color3, thin: number, s0: number, s1: number, o: any?) -- thin = 가장 짙을 때의 투명도
	local p = { Rate = rate, Lifetime = NR(7, 11), Speed = NR(0.4, 1.4), SpreadAngle = V2(180, 8), LightInfluence = 0.3, LightEmission = 0.04, Color = CS(color), Transparency = Kit.seq({ 1, thin, thin + 0.05, 1 }), Size = Kit.seq({ s0, s1 }) }
	for k, v in o or {} do
		p[k] = v
	end
	return veil(box, p)
end
function AIR.F3_WITCH(box)
	return {
		mistOf(box, 17, rgb(132, 96, 190), 0.56, 14, 27, { LightInfluence = 0.15, LightEmission = 0.08 }),
		dots(box, 17, rgb(228, 196, 255), rgb(150, 96, 255), 0.12, 2.6, { Acceleration = V3(0, 0.12, 0) }),
	}
end
function AIR.F3_N(box) -- 물안개와 반딧불
	return {
		mistOf(box, 9, rgb(96, 146, 118), 0.66, 14, 25),
		dots(box, 5, rgb(236, 255, 150), rgb(170, 226, 84), 0.26, 4, { Lifetime = NR(3.5, 6.5), Speed = NR(0.8, 2.2), Acceleration = V3(0, 0.1, 0), Transparency = Kit.seq({ 1, 0.05, 0.9, 0.05, 0.85, 0.1, 1 }) }),
		dots(box, 9, rgb(170, 230, 196), rgb(90, 180, 140), 0.09, 1.8),
	}
end
function AIR.F3_S(box) -- 뻘에 깔린 고약한 안개
	return {
		mistOf(box, 17, rgb(150, 154, 72), 0.6, 15, 28, { Speed = NR(0.6, 2), LightInfluence = 0.2, LightEmission = 0.08 }),
		dots(box, 7, rgb(196, 206, 96), rgb(120, 130, 50), 0.1, 1.3, { Acceleration = V3(0, 0.25, 0), LightEmission = 0.5 }),
	}
end
function AIR.F3_E(box) -- 높은 언덕의 찬 바람
	return {
		air("svd_flock", box, { Rate = 10, Lifetime = NR(1.4, 2.6), Speed = NR(18, 30), EmissionDirection = Enum.NormalId.Right, SpreadAngle = V2(6, 4), Rotation = NR(0, 360), RotSpeed = NR(-40, 40), LightInfluence = 0.4, LightEmission = 0.1, Brightness = 1.4, Color = CS(rgb(190, 208, 240)), Transparency = Kit.seq({ 1, 0.62, 0.7, 1 }), Size = Kit.seq({ 1.3, 2.2 }) }),
		mistOf(box, 6, rgb(120, 146, 196), 0.8, 12, 21, { Lifetime = NR(2.4, 3.8), Speed = NR(13, 22), EmissionDirection = Enum.NormalId.Right, SpreadAngle = V2(8, 3) }),
	}
end
function AIR.F3_W(box) -- 지는 빛에 떠다니는 흙먼지와 풀씨
	return {
		air("svd_flock", box, { Rate = 11, Lifetime = NR(2.4, 4), Speed = NR(6, 11), EmissionDirection = Enum.NormalId.Right, SpreadAngle = V2(10, 5), Rotation = NR(0, 360), RotSpeed = NR(-30, 30), LightInfluence = 0.4, LightEmission = 0.15, Brightness = 1.5, Color = CS(rgb(244, 200, 170)), Transparency = Kit.seq({ 1, 0.55, 0.65, 1 }), Size = Kit.seq({ 1.2, 2 }) }),
		mistOf(box, 5, rgb(176, 130, 150), 0.76, 13, 23, { Speed = NR(3, 7), EmissionDirection = Enum.NormalId.Right }),
	}
end
function AIR.F3_TEMPLE(box) -- 차게 내려앉는 돌먼지
	return {
		dots(box, 20, rgb(222, 236, 255), rgb(150, 176, 214), 0.1, 1.9, { Acceleration = V3(0, -0.22, 0), LightEmission = 0.6 }),
		mistOf(box, 6, rgb(140, 160, 192), 0.74, 14, 25),
	}
end
function AIR.F3_ORC(box) -- 모닥불에서 날리는 불티와 연기
	return {
		dots(box, 13, rgb(255, 196, 110), rgb(236, 88, 30), 0.13, 3, { Lifetime = NR(2.4, 5), Speed = NR(1, 3), Acceleration = V3(-0.5, 0.9, 0.2) }),
		mistOf(box, 7, rgb(96, 76, 70), 0.66, 13, 24, { LightInfluence = 0.6 }),
	}
end
function AIR.F3_REED(box) -- 갈대 티끌
	return {
		air("svd_flock", box, { Rate = 9, Lifetime = NR(3, 5.5), Speed = NR(2, 5), EmissionDirection = Enum.NormalId.Right, SpreadAngle = V2(40, 14), Rotation = NR(0, 360), RotSpeed = NR(-30, 30), LightInfluence = 0.5, LightEmission = 0.1, Brightness = 1.4, Color = CS(rgb(222, 214, 196)), Transparency = Kit.seq({ 1, 0.5, 0.6, 1 }), Size = Kit.seq({ 0.9, 1.5 }) }),
		mistOf(box, 6, rgb(120, 126, 150), 0.72, 13, 24),
	}
end
function AIR.F3_DEFAULT(box)
	return {
		mistOf(box, 5, rgb(104, 116, 150), 0.76, 14, 25),
		dots(box, 7, rgb(190, 210, 244), rgb(110, 134, 186), 0.09, 1.7),
	}
end
function AIR.F3_GARDEN(box) -- 꽃잎과 햇빛에 뜬 꽃가루
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX.petal
	e.FlipbookLayout, e.FlipbookMode, e.FlipbookFramerate, e.FlipbookStartRandom = Enum.ParticleFlipbookLayout.Grid2x2, Enum.ParticleFlipbookMode.Loop, NR(0), true
	e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
	e.Rate, e.Lifetime, e.Speed, e.SpreadAngle = if PHONE then 5 else 10, NR(6, 10), NR(0.6, 1.6), ALL
	e.Acceleration, e.Rotation, e.RotSpeed, e.LightInfluence = V3(0.25, -0.32, 0.1), NR(0, 360), NR(-60, 60), 0.7
	e.Color = CS(rgb(255, 232, 240), rgb(236, 206, 255))
	e.Transparency, e.Size = Kit.seq({ 1, 0.05, 0.05, 1 }), NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3, 0.1), NumberSequenceKeypoint.new(1, 0.28, 0.1) })
	e.Squash = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.8), NumberSequenceKeypoint.new(0.6, -0.4), NumberSequenceKeypoint.new(1, 0.6) })
	e.Parent = box
	return { e, dots(box, 18, rgb(255, 246, 200), rgb(255, 222, 140), 0.12, 2.2) }
end
function AIR.F3_COTTAGE(box)
	return { dots(box, 8, rgb(255, 226, 170), rgb(255, 186, 110), 0.06, 1.6) }
end
for k, h in { WITCH = 15, N = 13, S = 7, E = 20, W = 16, TEMPLE = 24, ORC = 20, REED = 9, DEFAULT = 14, GARDEN = 18, COTTAGE = 12 } do
	HIGH["F3_" .. k] = h
end
Floor2Fx.more = function(here: Vector3): string?
	return if Floor3.contains(here) or Floor3.inGarden(here) then "F3_" .. Floor3.lookAt(here) else nil
end

---------------------------------------------------------------- 물결: 서버가 깐 물판(꼬리표 F3Water, 속성 Kind)에 가는 빛줄 두 겹
local WAVE = { -- 칸 크기 · 색 · 투명도 · 흐르는 빠르기(X, Z)
	N = { { 34, rgb(150, 214, 170), 0.72, 0.5, 0.35 }, { 61, rgb(96, 160, 128), 0.78, -0.35, 0.25 } },
	RIVER = { { 38, rgb(168, 204, 255), 0.62, 0.5, 4.6 }, { 67, rgb(112, 150, 226), 0.7, -0.7, 2.7 } },
	S = { { 44, rgb(150, 160, 96), 0.82, 0.25, 0.7 }, { 83, rgb(92, 104, 72), 0.84, -0.2, 0.4 } },
}
local waves: { [Instance]: { any } } = {}
local function ripple(p: Instance)
	if waves[p] or not p:IsA("BasePart") then
		return
	end
	local list = {}
	for _, w in WAVE[p:GetAttribute("Kind") or "RIVER"] or WAVE.RIVER do
		local t = Instance.new("Texture")
		t.Texture, t.Face = TEX.ripple, Enum.NormalId.Top
		t.StudsPerTileU, t.StudsPerTileV = w[1], w[1]
		t.Color3, t.Transparency = w[2], w[3]
		t.Parent = p
		-- 이웃한 물판과 무늬가 이어지게 모서리 자리만큼 밀어 둠
		table.insert(list, { t = t, u = w[4], v = w[5], u0 = (p.Position.X - p.Size.X / 2) % w[1], v0 = (p.Position.Z - p.Size.Z / 2) % w[1] })
	end
	waves[p] = list
end

---------------------------------------------------------------- 하늘 둘레 안개 띠 · 첨탑 끝 · 숲 위에 고인 안개
local R = 1020 -- 안개 끝(1000)보다 멀게
local folder: Folder? = nil
local dome: { any } = {}
local mist: { ParticleEmitter } = {}
local tower: any = nil
local mistOn = false

local FAR = if PHONE then 700 else math.huge -- 폰에서는 언덕에서도 이만큼까지만

local function build()
	local src = ReplicatedStorage:FindFirstChild("DungeonFx")
	if folder or not src then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "Floor3Fx"
	f.Parent = Workspace
	folder = f
	local sector, fade = src:FindFirstChild("F3Dome") :: MeshPart?, src:FindFirstChild("F3Fade") :: MeshPart?
	if sector then
		for i, kind in { "band", "haze" } do
			local r = R - (i - 1) * 8
			for k = 0, 7 do
				local p = sector:Clone()
				p.Name = "Haze"
				p.Size = V3(0.7654, 1.4226, 1) * r
				p.TextureID = TEX[kind]
				p.Transparency = 1
				p.Parent = f
				table.insert(dome, { p = p, kind = kind, off = CFrame.Angles(0, k * math.pi / 4, 0) * CFrame.new(0, 0.2887 * r, -0.5 * r) })
			end
		end
	end
	local land = Workspace:FindFirstChild("Floor3")
	local sp = land and land:FindFirstChild("Spire")
	if sp and fade and sp:GetAttribute("FadeY") then
		local w = sp:GetAttribute("Width") :: number
		local h = 157.5 -- 몸통 두 토막
		local function box(y: number): MeshPart
			local p = fade:Clone()
			p.Name = "SpireEnd"
			p.Size = V3(w * 1.004, h, w * 1.004)
			p.CFrame = CFrame.new(ORIGIN.X, y + h / 2 - 1.2, ORIGIN.Z) -- 몸통 맨 위와 조금 겹침(멀리서 이음매로 하늘이 비쳤음)
			p.Material, p.Color = Enum.Material.Plaster, Color3.new(0.91, 0.886, 0.878)
			p.TextureID = TEX.fade
			p.Transparency = 1
			p.Parent = f
			return p
		end
		local shafts = {}
		for _, d in sp:GetChildren() do
			if d.Name == "SpireShaft.Body" or d.Name == "ShaftCore" then
				table.insert(shafts, d)
			end
		end
		tower = { far = box(sp:GetAttribute("FadeY") :: number), near = box(sp:GetAttribute("ShaftY") :: number), shafts = shafts, k = -1 }
	end
	for i = 0, 8 do
		local a = i / 8 * math.pi * 2
		local r = if i == 8 then 0 else 172
		local p = Kit.part({ Name = "WitchMist", Transparency = 1, Size = V3(150, 26, 150), CFrame = CFrame.new(ORIGIN + V3(math.cos(a) * r, 17, math.sin(a) * r)) })
		p.Parent = f
		table.insert(mist, air("dust_veil", p, {
			Enabled = false, Rate = 1.9, Lifetime = NR(12, 18), Speed = NR(0.5, 2), SpreadAngle = V2(180, 10), Rotation = NR(-10, 10), RotSpeed = NR(-3, 3),
			LightInfluence = 0, LightEmission = 0.14, Color = CS(rgb(124, 90, 186)), Transparency = Kit.seq({ 1, 0.6, 0.64, 1 }), Size = Kit.seq({ 46, 76 }),
		}))
	end
end

---------------------------------------------------------------- 은빛 홀씨: 땅에서 떠올라 층이 서서히 밝아졌다가 진다
local seeds: any = nil
local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function silverNow(): (number, number) -- 밝아진 정도, 지난 초
	local at = Workspace:GetAttribute("SilverAt")
	if type(at) ~= "number" then
		return 0, math.huge
	end
	local t, dur = Workspace:GetServerTimeNow() - at, Floor3.SILVER.dur
	return smooth(1, 13, t) * (1 - smooth(dur - 15, dur, t)), t
end
local function seedEmitter(box: BasePart, rate: number, s0: number, s1: number, speed: NumberRange, life: NumberRange): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX.seed
	e.Shape, e.ShapeStyle, e.EmissionDirection = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume, Enum.NormalId.Top
	e.Rate, e.Lifetime, e.Speed, e.SpreadAngle = rate * (if PHONE then 0.5 else 1), life, speed, V2(16, 16)
	e.Acceleration, e.Drag = V3(0.18, 0.05, 0.08), 0.02
	e.Rotation, e.RotSpeed = NR(0, 360), NR(-14, 14)
	e.LightInfluence, e.LightEmission, e.Brightness = 0, 0.75, 1.9
	e.Color = CS(rgb(214, 246, 255), rgb(150, 220, 255))
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0.08), NumberSequenceKeypoint.new(0.8, 0.14), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s0 * 0.4, 0), NumberSequenceKeypoint.new(0.15, (s0 + s1) / 2, (s1 - s0) / 2), NumberSequenceKeypoint.new(1, (s0 + s1) / 2, (s1 - s0) / 2) })
	e.Parent = box
	return e
end
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = { Workspace.Terrain }
local function tickSeeds(cam: Vector3, t: number, on: boolean)
	local rising = on and t >= 0 and t < Floor3.SILVER.dur - 12
	if rising and not seeds and folder then
		local near = Kit.part({ Name = "SilverNear", Transparency = 1, Size = V3(170, 2, 170) })
		local far = Kit.part({ Name = "SilverFar", Transparency = 1, Size = V3(760, 3, 760) })
		near.Parent, far.Parent = folder, folder
		seeds = { near = near, far = far, list = {
			seedEmitter(near, 24, 0.8, 2, NR(1.8, 4), NR(9, 14)),
			seedEmitter(far, 62, 2, 5, NR(3, 7), NR(12, 18)),
			emitter("svd_dot", near, { Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Rate = if PHONE then 14 else 34, Lifetime = NR(5, 9), Speed = NR(1.5, 4.5), SpreadAngle = V2(24, 24), LightEmission = 1, Brightness = 2.6, Color = CS(rgb(220, 248, 255), rgb(130, 206, 255)), Transparency = Kit.seq({ 1, 0.1, 0.4, 1 }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.14, 0.06), NumberSequenceKeypoint.new(1, 0.06, 0.03) }) }),
		} }
	end
	if not seeds then
		return
	end
	for _, e in seeds.list do
		e.Enabled = rising
	end
	if rising then
		local hit = Workspace:Raycast(cam + V3(0, 4, 0), V3(0, -140, 0), ray)
		local y = if hit then hit.Position.Y else cam.Y - 8
		seeds.near.CFrame = CFrame.new(cam.X, y + 1, cam.Z)
		seeds.far.CFrame = CFrame.new(cam.X, ORIGIN.Y + 4, cam.Z)
	elseif t > Floor3.SILVER.dur + 8 or t < 0 then
		seeds.near:Destroy()
		seeds.far:Destroy()
		seeds = nil
	end
end

---------------------------------------------------------------- 꽃밭 굴뚝 연기
local smokeAt: BasePart? = nil
local function chimney(on: boolean)
	if on and not smokeAt and folder then
		local o = Floor3.GARDEN.ORIGIN
		local p = Kit.part({ Name = "Chimney", Transparency = 1, Size = V3(1.6, 0.4, 1.6), CFrame = CFrame.new(o + V3(1.9, 36, -20)) })
		p.Parent = folder
		emitter("smoke_a", p, {
			Rate = 3.4, Lifetime = NR(4, 6.5), Speed = NR(2.4, 3.8), EmissionDirection = Enum.NormalId.Top, SpreadAngle = V2(8, 8), Acceleration = V3(0.7, 0.25, 0.3), Rotation = NR(0, 360), RotSpeed = NR(-14, 14), LightInfluence = 0.8,
			Color = CS(rgb(226, 220, 212), rgb(196, 196, 196)), Transparency = Kit.seq({ 1, 0.55, 0.75, 1 }), Size = Kit.seq({ 1.8, 7 }),
		})
		smokeAt = p
	elseif not on and smokeAt then
		smokeAt:Destroy()
		smokeAt = nil
	end
end

---------------------------------------------------------------- 조명
local COLORS = { "Ambient", "OutdoorAmbient", "ColorShift_Top", "FogColor" }
local NUMS = { "Brightness", "FogStart", "FogEnd", "ExposureCompensation", "band", "haze" }
local EXTRA = { band = true, haze = true, hand = true, silver = true }
local cur: any = nil -- 섞이는 중인 값(은빛 홀씨 몫은 빼고)
local atHome = false
local SILVER_AMB, SILVER_FOG = rgb(150, 182, 208), rgb(56, 96, 124)
local slow = 0

-- 들어설 때 DungeonClient 가 바로 넣을 조명(원래 값을 적어 두었다가 되돌리므로 Lighting 속성만)
function Floor3Fx.lightAt(pos: Vector3): { [string]: any }
	local out = {}
	for k, v in Floor3.LIGHTING[Floor3.lookAt(pos)] do
		if not EXTRA[k] then
			out[k] = v
		end
	end
	return out
end

local ground: { [string]: Color3 }? = nil -- 바꾸기 전 지형 재질 색
local function palette(on: boolean)
	local terrain = Workspace.Terrain
	if on and not ground then
		local old = {}
		for name, c in Floor3.PALETTE do
			local m = (Enum.Material :: any)[name]
			old[name] = terrain:GetMaterialColor(m)
			terrain:SetMaterialColor(m, c)
		end
		ground = old
	elseif not on and ground then
		for name, c in ground do
			terrain:SetMaterialColor((Enum.Material :: any)[name], c)
		end
		ground = nil
	end
end

function Floor3Fx.enter()
	cur = nil
	palette(true)
	build()
end

function Floor3Fx.leave()
	cur = nil
	palette(false)
	chimney(false)
	if folder then
		folder:Destroy()
	end
	for _, d in if tower then tower.shafts else {} do
		d.LocalTransparencyModifier = 0
	end
	folder, tower, seeds, mistOn = nil, nil, nil, false
	table.clear(dome)
	table.clear(mist)
end

-- 3층에 있는 동안 매 프레임. 지금 자리 이름을 돌려줌(하늘 · 손불을 DungeonClient 가 고름)
function Floor3Fx.step(dt: number, pos: Vector3): string
	local key = Floor3.lookAt(pos)
	local L = Floor3.LIGHTING[key]
	local home = key == "GARDEN" or key == "COTTAGE"
	local k = 1 - math.exp(-dt * 1.4)
	if not cur or home ~= atHome then
		cur, k = {}, 1
		for _, n in COLORS do
			cur[n] = L[n]
		end
		for _, n in NUMS do
			cur[n] = L[n]
		end
		cur.silver, cur.forest = L.silver, if key == "WITCH" then 1 else 0
	end
	atHome = home
	for _, n in COLORS do
		cur[n] = (cur[n] :: Color3):Lerp(L[n], k)
	end
	for _, n in NUMS do
		cur[n] += ((if n == "FogEnd" then math.min(L[n], FAR) else L[n]) - cur[n]) * k
	end
	cur.silver += (L.silver - cur.silver) * k
	cur.forest += ((if key == "WITCH" then 1 else 0) - cur.forest) * k
	local cam = Workspace.CurrentCamera.CFrame.Position
	local s, st = silverNow()
	tickSeeds(cam, st, not home)
	s *= cur.silver
	if not Lighting:GetAttribute("DevHold") then -- 시험 도구: 조명을 손으로 만지는 동안
		local amb = (cur.Ambient :: Color3):Lerp(SILVER_AMB, 0.75 * s)
		Lighting.Ambient, Lighting.OutdoorAmbient = amb, amb
		Lighting.ColorShift_Top = cur.ColorShift_Top
		Lighting.FogColor = (cur.FogColor :: Color3):Lerp(SILVER_FOG, 0.72 * s)
		Lighting.Brightness = cur.Brightness + 0.5 * s
		Lighting.FogStart = cur.FogStart * (1 + 0.6 * s)
		Lighting.FogEnd = cur.FogEnd + (math.min(1000, cur.FogEnd * 1.6) - cur.FogEnd) * s
		Lighting.ExposureCompensation = cur.ExposureCompensation + 0.12 * s
	end
	-- 안개 띠
	local parts, cfs = {}, {}
	for _, d in dome do
		local want = 1 - 0.98 * cur[d.kind]
		if math.abs(d.p.Transparency - want) > 0.004 then
			d.p.Transparency = if want > 0.985 then 1 else want
		end
		if d.p.Transparency < 1 then
			table.insert(parts, d.p)
			table.insert(cfs, CFrame.new(cam) * d.off)
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	if tower and math.abs(tower.k - cur.forest) > 0.004 then
		tower.k = cur.forest
		tower.far.Transparency = 1 - 0.98 * (1 - tower.k)
		tower.near.Transparency = if tower.k < 0.01 then 1 else 1 - 0.98 * tower.k
		for _, d in tower.shafts do
			d.LocalTransparencyModifier = if tower.k > 0.98 then 1 else tower.k
		end
	end
	slow += dt
	if slow > 0.05 then
		local t = os.clock()
		slow = 0
		for _, list in waves do
			for _, w in list do
				w.t.OffsetStudsU = (w.u0 - t * w.u) % w.t.StudsPerTileU
				w.t.OffsetStudsV = (w.v0 - t * w.v) % w.t.StudsPerTileV
			end
		end
		chimney(home)
		-- 숲 위의 안개는 숲 밖에서, 멀리까지 보이는 필드에서만
		local on = not home and key ~= "WITCH" and L.FogEnd > 300 and V3(cam.X - ORIGIN.X, 0, cam.Z - ORIGIN.Z).Magnitude > WITCH_R + 16
		if on ~= mistOn then
			mistOn = on
			for _, e in mist do
				e.Enabled = on
				if on then
					e:Emit(if PHONE then 6 else 12) -- 들어서자마자 텅 비어 있지 않게
				else
					task.delay(4, function() -- 숲 안개가 짙어진 뒤에 치움
						if not e.Enabled then
							e:Clear()
						end
					end)
				end
			end
		end
	end
	return key
end

function Floor3Fx.start()
	for _, p in CollectionService:GetTagged("F3Water") do
		ripple(p)
	end
	CollectionService:GetInstanceAddedSignal("F3Water"):Connect(ripple)
	CollectionService:GetInstanceRemovedSignal("F3Water"):Connect(function(p)
		for _, w in waves[p] or {} do
			w.t:Destroy()
		end
		waves[p] = nil
	end)
end

-- 2층에 있을 때 3층 하늘과 그림을 미리 받아 둠
local asked = false
function Floor3Fx.preload()
	if asked then
		return
	end
	asked = true
	task.delay(6, function()
		local list = {}
		for _, look in Floor3.SKY do
			for _, id in look do
				table.insert(list, id)
			end
		end
		for _, id in TEX do
			table.insert(list, id)
		end
		pcall(ContentProvider.PreloadAsync, ContentProvider, list)
	end)
end

return Floor3Fx
