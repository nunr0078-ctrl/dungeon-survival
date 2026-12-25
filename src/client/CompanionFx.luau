-- 영혼수(늑대·곰·매)와 정령의 모습과 움직임(12-25, 시안 assets/companions/영혼수_정령_시안.jpg — 늑대 가 · 정령 다 · 곰 · 매)
--   사용자 「모션이랑 주변효과 자연스럽게 쉬유웅 연기같은느낌에 정령느낌 낭낭하게」
--   서버(RaceEnhService)는 자리만 아는 안 보이는 부품 하나와 속성(Kind·El·Greater·Owner, 때릴 때 AtkPos → Atk)만 보냄. 나머지는 전부 여기
--   모형   ReplicatedStorage.CompanionModels(tools/companions_rig.py → companions_kit.luau): Root(뼈) + Body(몸) + Smoke(연기로 풀리는 갈기·꼬리·날개 끝)
--   걸음   네발짐승은 발 디딜 자리를 먼저 정하고 다리를 거기에 맞춤(발이 안 미끄러짐). 느린 걸음 → 빠른 걸음 → 달리기가 빠르기에 따라 이어짐
--   늘어진 것 갈기·꼬리·정령 아래쪽은 점마다 관성·탄성·바람을 받아 늦게 따라옴(chain)
--   연기   실제로 흐름을 푼 그림(tools/soul_smoke.py): 피어오르는 줄기 · 길게 흘러가는 띠(꼬리 뒤) · 훅 퍼지는 덩이(발자국) · 말리는 소용돌이(나타나고 사라질 때)
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Device = require(ReplicatedStorage.Shared.Device)
local Rigs = require(ReplicatedStorage.Shared.Config.CompanionRigs)
local Assets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local Kit = require(script.Parent.VfxKit)
local ScreenFx = require(script.Parent.ScreenFx)
local Settings = require(script.Parent.Settings)
local Sfx = require(script.Parent.Sfx)
local Vfx = require(script.Parent.Vfx)

local CompanionFx = {}
local V3, V2, CF, ANG, rgb, NR = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles, Color3.fromRGB, NumberRange.new
local sin, cos, atan2, acos, sqrt, abs, clamp, rad, pi = math.sin, math.cos, math.atan2, math.acos, math.sqrt, math.abs, math.clamp, math.rad, math.pi
local ID, ZERO, UP = CFrame.identity, Vector3.zero, Vector3.yAxis
local TAU = pi * 2
local PHONE = Device.PHONE
local rng = Random.new()
local me = Players.LocalPlayer

local function sm(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function mix(a: number, b: number, t: number): number
	return a + (b - a) * t
end
local function wrap(a: number): number
	return (a + pi) % TAU - pi
end

local PAL = {
	wolf = { hot = rgb(214, 244, 255), main = rgb(100, 188, 255), deep = rgb(38, 92, 200) },
	bear = { hot = rgb(238, 226, 255), main = rgb(172, 138, 255), deep = rgb(86, 50, 190) },
	hawk = { hot = rgb(216, 255, 246), main = rgb(96, 226, 208), deep = rgb(22, 118, 128) },
	fire = { hot = rgb(255, 238, 186), main = rgb(255, 132, 52), deep = rgb(210, 48, 16) },
	frost = { hot = rgb(244, 253, 255), main = rgb(140, 212, 255), deep = rgb(58, 120, 216) },
	lightning = { hot = rgb(255, 255, 226), main = rgb(255, 224, 92), deep = rgb(208, 130, 28) },
	earth = { hot = rgb(255, 240, 204), main = rgb(216, 172, 100), deep = rgb(128, 86, 42) },
	wind = { hot = rgb(242, 255, 246), main = rgb(144, 244, 186), deep = rgb(46, 150, 106) },
	water = { hot = rgb(224, 246, 255), main = rgb(84, 166, 255), deep = rgb(28, 74, 198) },
}
local SPIRIT_TEX = { fire = 89249045390298, frost = 110761724584980, lightning = 135351820790874, earth = 96090937399080, wind = 124201765829510, water = 134010825915104 }

---------------------------------------------------------------- 짐승마다 다른 값
-- legs: 이름 = { 윗다리, 아랫다리, 발, 앞다리인가, 발 내딛는 차례(느린 걸음, 빠른 걸음, 달리기) }
local QUAD_LEGS = {
	HL = { "HLU", "HLL", "HLP", false, 0, 0, 0 },
	FL = { "FLU", "FLL", "FLP", true, 0.25, 0.5, 0.52 },
	HR = { "HRU", "HRL", "HRP", false, 0.5, 0.5, 0.13 },
	FR = { "FRU", "FRL", "FRP", true, 0.75, 1, 0.66 },
}
local KIND = {
	wolf = {
		rig = "Wolf", quad = true, hip = 2.3, trot = { 4, 7.5 }, gallop = { 12, 17 }, reach = 2.5, lift = { 0.42, 0.62, 0.95 }, follow = 13, turn = 10,
		stride = function(v) return clamp(1.9 + 0.30 * v, 2, 9.4) end,
		yaw = { Neck = 12, Head = 17 }, -- 원래 모형이 옆을 보고 있어서 바로 돌림
		stretch = 0.30, -- 달릴 때 목을 앞으로 뻗는 만큼
		chains = {
			{ "Mane1", "Mane2", "Mane3", tip = "ManeT", k = { 190, 90, 46 }, air = { 1.5, 2.2, 2.6 }, gust = { 3, 6, 10 }, lift = { 0, 2, 5 } },
			{ "Tail1", "Tail2", "Tail3", "Tail4", tip = "TailT", k = { 150, 90, 52, 30 }, air = { 1.4, 1.8, 2.2, 2.6 }, gust = { 2, 5, 8, 12 }, lift = { 0, 0, 3, 8 }, wag = 0.16 },
		},
		atk = { dur = 0.66, hit = 0.27 }, light = 11,
	},
	bear = {
		rig = "Bear", quad = true, hip = 2.8, trot = { 5, 9 }, gallop = { 13, 18 }, reach = 2.7, lift = { 0.40, 0.55, 0.8 }, follow = 10, turn = 6.5,
		stride = function(v) return clamp(2.5 + 0.30 * v, 2.6, 8.6) end,
		yaw = {}, stretch = 0.12,
		chains = { { "Mane1", tip = "ManeT", k = { 90 }, air = { 2.2 }, gust = { 6 }, lift = { 3 } } },
		atk = { dur = 1.05, hit = 0.56 }, light = 13,
	},
	hawk = {
		rig = "Hawk", hip = 2, follow = 9, turn = 7, yaw = {},
		chains = {},
		atk = { dur = 1.0, hit = 0.42 }, light = 10,
	},
	spirit = {
		rig = "Spirit", hip = 1.6, follow = 8.5, turn = 7, yaw = { Head = 14 },
		chains = {
			{ "T1", "T2", "T3", "T4", "T5", "T6", tip = "TailT", k = { 120, 74, 48, 34, 24, 18 }, air = { 1.6, 1.8, 2.0, 2.2, 2.4, 2.6 }, gust = { 1.5, 2.5, 4, 5, 6, 7 }, lift = { 0, 0, 0, 0, 0, 0 }, wave = 0.13 },
			{ "EL", tip = "EarL", k = { 170 }, air = { 1.2 }, gust = { 2 }, lift = { 0 } },
			{ "ER", tip = "EarR", k = { 170 }, air = { 1.2 }, gust = { 2 }, lift = { 0 } },
		},
		atk = { dur = 0.7, hit = 0.2 }, light = 11,
	},
}

local models: Instance? = nil
local live: { [Instance]: any } = {} -- 서버 부품 → 모습
local leaving: { any } = {} -- 연기로 흩어지는 중
local folder: Folder

---------------------------------------------------------------- 입자·띠
local function em(parent: Instance, tex: string, o): ParticleEmitter
	local a = Assets.tex[tex]
	local e = Instance.new("ParticleEmitter")
	e.Texture = a.id
	if a.grid then
		e.FlipbookLayout = (Enum.ParticleFlipbookLayout :: any)["Grid" .. a.grid .. "x" .. a.grid]
		if a.mode == "Static" then
			e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
			e.FlipbookFramerate = NR(0)
			e.FlipbookStartRandom = true
		else
			e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
			e.FlipbookBlendFrames = true -- 장면 사이를 이어 붙여 연기가 끊기지 않게
		end
	end
	e.LightInfluence = 0
	e.LightEmission = 0.55
	e.Rate = 0
	e.SpreadAngle = V2(180, 180)
	for k, v in o do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end
local seq, cseq = Kit.seq, Kit.cseq
local function spread(a: number, b: number, e: number): NumberSequence -- 크기: 처음 → 끝, 들쭉날쭉
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a, a * e), NumberSequenceKeypoint.new(0.45, mix(a, b, 0.62), b * e), NumberSequenceKeypoint.new(1, b, b * e) })
end
-- 피어오르는 연기 줄기: 그림의 아래가 뿌리라 거의 안 돌리고 위로 천천히
local function wispProps(P, size: number, life: number)
	return {
		Lifetime = NR(life * 0.75, life * 1.25), Size = spread(size * 0.75, size * 1.5, 0.22), Rotation = NR(-28, 28), RotSpeed = NR(-16, 16), Speed = NR(0.25, 0.9), SpreadAngle = V2(24, 24), Acceleration = V3(0, 1.1, 0), Drag = 0.8, VelocityInheritance = 0.22,
		Color = cseq({ P.hot, P.main, P.deep }), Transparency = seq({ { 0, 0.55 }, { 0.12, 0.18 }, { 0.6, 0.35 }, { 1, 0.9 } }), Brightness = 1.35, ZOffset = 0.15,
	}
end
local function trail(o, name: string, w: number, life: number, tex: string?, c0: Color3, c1: Color3, t0: number, bright: number)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Name, a1.Name = name .. "0", name .. "1"
	a0.Parent, a1.Parent = o.root, o.root
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = a0, a1
	t.FaceCamera = true
	t.Lifetime = life
	t.MinLength = 0.05
	t.LightEmission = 0.5
	t.LightInfluence = 0
	t.Brightness = if tex then bright * 0.72 else bright
	t.Color = ColorSequence.new(c0, c1)
	if tex then
		t.Texture = Assets.tex[tex].id
		t.TextureMode = Enum.TextureMode.Stretch
		t.WidthScale = seq({ { 0, 0.5 }, { 0.25, 0.85 }, { 1, 1.7 } })
		t.Transparency = seq({ { 0, 1 }, { 0.10, 0.9 }, { 0.24, t0 }, { 0.55, t0 + 0.12 }, { 1, 1 } }) -- 앞머리는 스르르(천천히 움직일 때 별처럼 뭉쳐 보이던 것)
	else
		t.WidthScale = seq({ { 0, 1 }, { 1, 0.1 } })
		t.Transparency = seq({ { 0, t0 }, { 1, 1 } })
	end
	t.Enabled = false
	t.Parent = o.root
	local r = { t = t, a0 = a0, a1 = a1, w = w * o.s, name = name }
	table.insert(o.trails, r)
	return r
end

---------------------------------------------------------------- 뼈
local function tipAt(o, name: string): Vector3 -- 지금 그 자리(모형 좌표)
	local t = o.tips[name]
	return t.b.a * t.at
end
local function setBone(b, t: CFrame) -- t = 뼈 좌표의 돌림
	b.a = (if b.par then b.par.a else ID) * b.rest * t
	b.inst.Transform = t
end
local function turn(b, q: CFrame) -- q = 모형 축으로 돌림(어미의 돌림 위에 더해짐)
	setBone(b, b.ri * q * b.r)
end

-- 늘어진 줄(갈기·꼬리·정령 아래쪽): 점마다 탄성으로 제자리에 돌아오려 하고, 공기에 끌려 늦게 따라옴
local function chain(o, ch, dt: number)
	local root = o.root.CFrame
	local t = o.t
	local n = math.max(1, math.ceil(dt / 0.012))
	local h = dt / n
	for i, b in ch.list do
		local base0 = root * (if b.par then b.par.a else ID) * b.rest
		local base = base0
		if ch.wag then -- 꼬리 살랑: 느릴 때만 크게
			base = base0 * (b.ri * ANG(0, sin(t * 2.3 - i * 0.75) * ch.wag * o.calm, 0) * b.r)
		elseif ch.wave then
			base = base0 * (b.ri * ANG(sin(t * 1.9 - i * 0.8) * ch.wave, 0, sin(t * 1.45 - i * 0.7 + 1) * ch.wave * 1.3) * b.r)
		end
		local head, want = base.Position, base * b.tip
		local x: Vector3, v: Vector3, last: Vector3 = b.x or want, b.v or ZERO, b.want or want
		if (want - last).Magnitude > 12 then -- 순간이동
			x, v, last = want, ZERO, want
		end
		local follow = (want - last) / math.max(dt, 1e-3) -- 몸이 움직이는 빠르기
		local k, air = ch.k[i], ch.air[i]
		local c = 0.95 * sqrt(k) -- 살짝 출렁이게(딱 멎는 값의 절반)
		local g = ch.gust[i]
		local wind = V3(math.noise(t * 0.85 + b.seed, i * 0.4, 0) * g * 2, math.noise(t * 0.95, b.seed, i * 0.4) * g * 1.5 + ch.lift[i], math.noise(i * 0.4, t * 0.8, b.seed) * g * 2)
		for s = 1, n do
			local w = last + (want - last) * (s / n)
			v += ((w - x) * k - (v - follow) * c - (v - wind) * air) * h
			x += v * h
		end
		local d = x - head
		local dir = if d.Magnitude > 1e-3 then d.Unit else (want - head).Unit
		local rest = (want - head).Unit
		local dot = clamp(rest:Dot(dir), -1, 1)
		if dot < 0.26 then -- 75도 넘게는 안 꺾임
			dir = rest:Lerp(dir, 0.5).Unit
		end
		x = head + dir * b.len
		b.x, b.v, b.want = x, v, want
		local q = CFrame.fromRotationBetweenVectors(rest, dir)
		setBone(b, base0.Rotation:Inverse() * q * base.Rotation)
	end
end

-- 두 마디 다리: 엉덩이 H 에서 발목 목표 T 까지(앞뒤·위아래 평면). 처음 자세에서 바뀐 각 둘
local function ik(l, H: Vector3, T: Vector3): (number, number)
	local dy, dz = T.Y - H.Y, T.Z - H.Z
	local d = sqrt(dy * dy + dz * dz)
	local dm = clamp(d, abs(l.l1 - l.l2) + 0.08, (l.l1 + l.l2) * 0.996)
	local th = atan2(dz, -dy)
	local t1 = th + l.sgn * acos(clamp((l.l1 * l.l1 + dm * dm - l.l2 * l.l2) / (2 * l.l1 * dm), -1, 1))
	local ky, kz = H.Y - cos(t1) * l.l1, H.Z + sin(t1) * l.l1
	local t2 = atan2(H.Z + dz / d * dm - kz, -(H.Y + dy / d * dm - ky))
	return wrap(t1 - l.t1), wrap(t2 - l.t2)
end

---------------------------------------------------------------- 네발짐승
local function step3(a: number, b: number, c: number, wt: number, wg: number): number
	return mix(mix(a, b, wt), c, wg)
end
-- 때리는 동작: 앞으로 나감(fwd) · 위(up) · 앞을 듦(pitch, +가 코 위) · 목(neck) · 앞발 뻗음(paw)
local function wolfAtk(o, A, x: number) -- 웅크림 → 튀어 나가 물기 → 돌아옴
	local reach = clamp(A.dist - 2.2, 0.6, 4.2)
	local crouch = sm(0, 0.12, x) * (1 - sm(0.12, 0.2, x))
	local go = sm(0.13, 0.29, x) * (1 - sm(0.36, 0.66, x))
	local bite = sm(0.2, 0.28, x) * (1 - sm(0.3, 0.46, x))
	return { fwd = crouch * 0.5 - go * reach, up = -crouch * 0.42 + sin(clamp((x - 0.13) / 0.2, 0, 1) * pi) * 0.55, pitch = crouch * -0.10 + sm(0.13, 0.2, x) * (1 - sm(0.22, 0.33, x)) * 0.30 - bite * 0.12, neck = crouch * 0.25 + sm(0.12, 0.2, x) * (1 - sm(0.2, 0.27, x)) * 0.35 - bite * 0.55, paw = sm(0.13, 0.22, x) * (1 - sm(0.27, 0.42, x)), hind = sm(0.13, 0.2, x) * (1 - sm(0.24, 0.36, x)) }
end
local function bearAtk(o, A, x: number) -- 일어섬 → 내려찍기
	local rise = sm(0.02, 0.40, x) * (1 - sm(0.46, 0.57, x))
	local slam = sm(0.52, 0.58, x) * (1 - sm(0.66, 1.0, x))
	return { fwd = -clamp(A.dist - 3.4, 0, 2.6) * sm(0.42, 0.56, x) * (1 - sm(0.68, 1.05, x)), up = -slam * 0.30, pitch = rise * 0.86 - slam * 0.10, neck = rise * -0.35 - slam * 0.30, paw = 0, tuck = rise, pivot = 1.7 }
end

local footDown -- 발이 땅에 닿는 순간의 연기(아래)

local function quad(o, dt: number, v: number)
	local D, s, by, t = o.def, o.s, o.by, o.t
	local run = v / s
	local wm = sm(0.35, 1.8, run) -- 움직이는 정도
	local wt = sm(D.trot[1], D.trot[2], run)
	local wg = sm(D.gallop[1], D.gallop[2], run)
	local L = D.stride(run)
	o.ph = (o.ph + run / L * dt) % 1
	local duty = step3(0.64, 0.47, 0.33, wt, wg)
	local E = math.min(L * duty, D.reach)
	local p2 = o.ph * TAU
	local A = o.atk
	local K = if A then (if o.kind == "wolf" then wolfAtk else bearAtk)(o, A, A.t) else nil
	-- 몸
	local breath = sin(t * 1.8)
	local bob = wm * ((1 - wt) * 0.035 * cos(2 * p2) - wt * (1 - wg) * 0.075 * cos(2 * p2 + 0.5) + wg * 0.20 * sin(p2 + 2.6)) + (1 - wm) * breath * 0.022
	local pitch = wm * (wg * 0.12 * sin(p2 - 0.9) + wt * (1 - wg) * 0.02 * sin(2 * p2)) + (o.slope or 0)
	local flex = wm * wg * 0.20 * cos(p2 - 5.5) + (1 - wm) * breath * 0.010
	local roll = clamp(o.yawV * 0.045 * math.min(1, run / 12), -0.26, 0.26) + wm * (1 - wt) * 0.022 * sin(p2)
	local fwd, up, neckA, piv, pz = 0, bob, 0, D.hip, 0
	if K then
		fwd, up, pitch, neckA = K.fwd, bob + K.up, pitch + K.pitch, K.neck
		if K.pivot then -- 뒷발을 딛고 일어섬
			piv, pz = 0.6, K.pivot
		end
	end
	local M = CF(0, piv * s + up * s, fwd + pz * s) * ANG(pitch, 0, roll) * CF(0, -piv * s, -pz * s)
	o.root.CFrame = CF(o.pos) * ANG(0, o.yaw, 0) * M
	turn(by.Hips, ID)
	turn(by.Chest, ANG(flex, -clamp(o.yawV * 0.035, -0.22, 0.22), 0))
	local cp = flex
	-- 다리: 발 디딜 자리(땅 좌표)를 정하고 몸 좌표로 되돌려 맞춤
	for name, l in o.legs do
		local p = (o.ph - step3(l.off[1], l.off[2], l.off[3], wt, wg)) % 1
		local z, y, toe
		if p < duty then
			local k = p / duty
			z, y, toe = mix(-E / 2, E / 2, k), 0, -sm(0.72, 1, k) * 0.45
		else
			local k = (p - duty) / (1 - duty)
			local e = k * k * (3 - 2 * k)
			z, y = mix(E / 2, -E / 2, e), sin(pi * k ^ 0.85) * step3(D.lift[1], D.lift[2], D.lift[3], wt, wg)
			toe = -sin(pi * math.min(1, k * 1.15)) * (if l.front then 1.15 else 0.8)
		end
		if l.p and l.p > p and l.p > 0.7 and run > 2.5 and not A then
			footDown(o, name, run)
		end
		l.p = p
		local lean = if l.front then -0.10 * wg else 0.18 * wg -- 달릴 때 앞발은 더 앞, 뒷발은 더 뒤
		local T = l.A + V3(0, y * wm, (z + lean) * wm) * s
		if K then
			local keep = CF(0, up * s, fwd) -- 튀어 나갈 때 발도 같이 나감
			if l.front then
				T = keep * l.A + V3(0, 0.75, -1.15) * s * (K.paw or 0)
				if K.tuck and K.tuck > 0 then
					T = T:Lerp(M * (l.A + V3(0, 1.0, -0.55) * s), K.tuck)
				end
			else
				T = if K.pivot then l.A else keep * l.A + V3(0, 0.55, 0.95) * s * (K.hind or 0)
			end
			T += V3(0, math.max(0, l.A.Y - T.Y), 0)
			toe = -(if l.front then (K.paw or 0) * 0.5 + (K.tuck or 0) * 0.9 else (K.hind or 0) * 0.9)
		end
		local mine = M:PointToObjectSpace(T)
		local par = if l.front then cp else 0
		local a1, a2 = ik(l, l.U.par.a * l.U.rest.Position, mine)
		turn(l.U, ANG(-a1 - par, 0, 0))
		turn(l.L, ANG(-a2 + a1, 0, 0))
		turn(l.P, ANG(toe - pitch * 0.85 + a2, 0, 0))
	end
	-- 목·머리: 몸이 흔들려도 머리는 앞을 봄. 달릴 때는 앞으로 뻗음. 가만있을 때는 가끔 둘러봄
	local gz = o.gaze
	local look = (1 - wm) * gz.yaw
	local down = -wm * wg * D.stretch - (pitch + cp) * 0.55 + neckA
	turn(by.Neck, ANG(down * 0.65 + (1 - wm) * gz.pitch * 0.4, rad(D.yaw.Neck or 0) + look * 0.45 - o.yawV * 0.02, 0))
	turn(by.Head, ANG(-down * 0.35 + wm * wg * D.stretch * 0.55 + (1 - wm) * gz.pitch * 0.6 + (if K then neckA * 0.5 else 0), rad(D.yaw.Head or 0) + look * 0.55, (1 - wm) * gz.tilt))
end

---------------------------------------------------------------- 매
local function hawk(o, dt: number, v: number)
	local s, by, A = o.s, o.by, o.atk
	local cruise = sm(5, 16, v)
	local fold, flare = 0, 0
	local posOff, yaw, pitchAdd = o.pos, o.yaw, 0
	local dir
	if A then -- 내리꽂기: 솟았다가 곧장 떨어져 낚아채고 둥글게 돌아옴
		local x, T0 = A.t, A.pos + V3(0, 0.6, 0)
		local flat = V3(T0.X - A.from.X, 0, T0.Z - A.from.Z)
		local f = if flat.Magnitude > 0.1 then flat.Unit else V3(-sin(o.yaw), 0, -cos(o.yaw))
		local top = A.from - f * 1.1 + V3(0, 1.5, 0)
		local p
		if x < 0.14 then
			p = A.from:Lerp(top, sm(0, 0.14, x))
		elseif x < 0.42 then
			local k = ((x - 0.14) / 0.28) ^ 1.9
			p = top:Lerp(T0, k) + V3(0, -sin(pi * k) * 0.8, 0)
			fold = sm(0.14, 0.22, x) * (1 - sm(0.36, 0.42, x))
		else
			local k = (x - 0.42) / 0.58
			local e = 1 - (1 - k) ^ 2.1
			local c1, c2 = T0 + f * 4.5 + V3(0, 2.2, 0), o.pos + f * 3 + V3(0, 3.2, 0)
			local u = 1 - e
			p = T0 * (u * u * u) + c1 * (3 * u * u * e) + c2 * (3 * u * e * e) + o.pos * (e * e * e)
		end
		flare = sm(0.36, 0.43, x) * (1 - sm(0.47, 0.62, x))
		local mv = p - (A.last or p)
		A.last = p
		if mv.Magnitude > 0.02 then
			A.dir = (A.dir or f):Lerp(mv.Unit, clamp(dt * 18, 0, 1))
		end
		dir = A.dir or f
		posOff = p
		yaw = atan2(-dir.X, -dir.Z)
		pitchAdd = math.asin(clamp(dir.Y / math.max(dir.Magnitude, 0.01), -0.98, 0.98)) * (0.9 - flare * 1.2) + flare * 0.7
		cruise = 1 - flare
		o.flap = math.max(o.flap or 0, sm(0.44, 0.5, x))
	end
	-- 날갯짓: 떠 있을 때는 크게, 날아갈 때는 몇 번 치고 미끄러짐
	o.glide = (o.glide or 0) + dt
	local cyc = o.glide % 3.4
	local power = if A then (if A.t > 0.42 then 1 else 0.35) else mix(1, if cyc < 1.7 then 0.95 else 0.12, cruise)
	o.pow = (o.pow or 1) + (power - (o.pow or 1)) * math.min(1, dt * 5)
	o.ph = (o.ph + dt * mix(1.35, 1.9, math.max(cruise * 0.7, if A then 1 else 0))) % 1
	local p2, w = o.ph * TAU, o.pow
	local mean = mix(-0.50, -0.50, cruise) * (1 - fold) - fold * 0.15 + flare * 0.25
	local z1 = mean + sin(p2) * 0.72 * w * (1 - fold)
	local z2 = sin(p2 - 1.05) * 0.40 * w * (1 - fold) - fold * 0.5 - (1 - w) * 0.10
	local z3 = sin(p2 - 1.9) * 0.42 * w * (1 - fold) - fold * 0.4 + (1 - w) * 0.06
	local up = math.max(0, cos(p2)) * w -- 올릴 때 접힘
	local back = fold * 1.05 + up * 0.16 * (1 - fold) - flare * 0.15
	local tw = cos(p2) * 0.20 * w
	for sgn, side in { [1] = "L", [-1] = "R" } do
		turn(by["W" .. side .. "1"], ANG(tw * 0.5, -back * 0.55 * sgn, z1 * sgn))
		turn(by["W" .. side .. "2"], ANG(tw * 0.5, -back * 0.9 * sgn, z2 * sgn))
		turn(by["W" .. side .. "3"], ANG(tw * 0.4, -back * 0.5 * sgn, z3 * sgn))
	end
	local bob = -sin(p2 - 0.7) * 0.20 * w * (1 - fold)
	local pitch = mix(0.10, -0.20, cruise) + pitchAdd + (o.climb or 0)
	local roll = clamp(o.yawV * 0.24, -0.75, 0.75) + sin(o.t * 0.7) * 0.05
	o.root.CFrame = CF(posOff + V3(0, bob * s, 0)) * ANG(0, yaw, 0) * CF(0, 1.7 * s, 0) * ANG(pitch, 0, roll) * CF(0, -1.7 * s, 0) * CF(0, -1.7 * s, 0)
	turn(by.Body, ID)
	turn(by.Head, ANG(-pitch * 0.75 + (if A then flare * -0.3 else 0), -o.yawV * 0.05 + (1 - cruise) * o.gaze.yaw * 0.7, -roll * 0.6))
	turn(by.Tail, ANG(-mix(0.12, 0.62, cruise) + flare * 0.9 + sin(p2 - 1.4) * 0.08 * w, 0, -roll * 0.35 + sin(o.t * 1.3) * 0.05))
	local tuck = -1.25 * cruise * (1 - flare) + flare * 0.55 + sin(p2 - 1) * 0.05
	turn(by.LL, ANG(tuck, 0, 0))
	turn(by.LR, ANG(tuck, 0, 0))
end

---------------------------------------------------------------- 정령
local function spirit(o, dt: number, v: number)
	local s, by, t, A = o.s, o.by, o.t, o.atk
	local side = CF(o.pos) * ANG(0, o.yaw, 0)
	local lv = side:VectorToObjectSpace(o.vel)
	local px, pz = clamp(lv.X * 0.020, -0.35, 0.35), clamp(lv.Z * 0.024, -0.42, 0.42) -- 가는 쪽으로 몸이 기움
	local float = V3(sin(t * 0.9) * 0.10, sin(t * 1.7) * 0.14 + sin(t * 0.63) * 0.05, cos(t * 0.75) * 0.08) * s
	local cast, kick = 0, 0
	if A then
		cast = sm(0, 0.15, A.t) * (1 - sm(0.42, 0.7, A.t))
		kick = sm(0.19, 0.24, A.t) * (1 - sm(0.26, 0.5, A.t)) - sm(0, 0.12, A.t) * (1 - sm(0.14, 0.2, A.t)) * 0.7
	end
	o.root.CFrame = side * CF(float) * CF(0, 1.5 * s, 0) * ANG(pz - kick * 0.16, 0, -px + sin(t * 0.8) * 0.03) * CF(0, -1.5 * s + 0, -kick * 0.18 * s) * CF(0, -1.35 * s, 0)
	turn(by.Chest, ANG(-pz * 0.25 + sin(t * 1.7 - 0.6) * 0.03 + kick * 0.10, 0, sin(t * 1.1) * 0.03))
	local gz = o.gaze
	local hy, hp = gz.yaw * 0.9, gz.pitch
	local want
	if A then
		want = by.Chest.a:PointToObjectSpace(o.root.CFrame:PointToObjectSpace(A.pos))
		local d = o.root.CFrame:PointToObjectSpace(A.pos) - by.Chest.a.Position
		hy = mix(hy, clamp(atan2(-d.X, -d.Z), -0.9, 0.9), cast)
		hp = mix(hp, clamp(atan2(d.Y, sqrt(d.X * d.X + d.Z * d.Z)), -0.6, 0.6), cast)
	end
	turn(by.Head, ANG(-pz * 0.6 + hp, rad(o.def.yaw.Head) + hy, gz.tilt + sin(t * 0.9) * 0.03))
	-- 팔: 쉬는 팔은 물속처럼 느리게, 쏠 때 오른팔을 뻗음
	turn(by.ALU, ANG(sin(t * 1.3) * 0.06 + cast * 0.25, 0, cast * 0.45))
	turn(by.ALL, ANG(sin(t * 1.3 - 0.7) * 0.08, cast * 0.5, cast * 0.3))
	local b = by.ARU
	local q = ANG(sin(t * 1.2 + 1) * 0.10 - lv.Z * 0.01, 0, -0.10 + sin(t * 0.95) * 0.06)
	if A and want then
		local sh = by.Chest.a * b.rest.Position
		local aim = (o.root.CFrame:PointToObjectSpace(A.pos + V3(0, 0.4, 0)) - sh).Unit
		local rest = by.Chest.a.Rotation * by.Chest.r:Inverse() * b.dir
		local need = CFrame.fromRotationBetweenVectors(rest, aim)
		local bodyR = by.Chest.a.Rotation * by.Chest.r:Inverse()
		q = q:Lerp(bodyR:Inverse() * need * bodyR, cast)
	end
	turn(b, q)
	turn(by.ARL, ANG(sin(t * 1.2 + 0.3) * 0.10 * (1 - cast), 0, sin(t * 0.95 - 0.6) * 0.08 * (1 - cast) + 0.25 * cast))
	-- 귀: 가끔 쫑긋
	for i, nm in { "EL", "ER" } do
		local fl = o["ear" .. i] or 0
		o["ear" .. i] = math.max(0, fl - dt * 3.4)
		if rng:NextNumber() < dt * 0.28 then
			o["ear" .. i] = 1
		end
		local e = by[nm]
		if e.v then
			e.v += V3(0, sin(fl * pi * 3) * fl * 26 * dt, 0) * s
		end
	end
end

---------------------------------------------------------------- 둘레 효과
local function add(o, tip: string, tex: string, rate: number, props, fast: number?) -- fast: 달릴 때 몇 배까지
	local at = o.at[tip]
	if not at then
		at = Instance.new("Attachment")
		at.Name = tip
		at.Parent = o.root
		o.at[tip] = at
	end
	local e = em(at, tex, props)
	table.insert(o.ems, { e = e, rate = rate, fast = fast or 0 })
	return e
end
local function motes(P, size: number, o)
	local p = { Lifetime = NR(0.8, 1.9), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.15, size, size * 0.5), NumberSequenceKeypoint.new(1, 0) }), Speed = NR(0.4, 1.4), Acceleration = V3(0, 0.9, 0), Drag = 1.2, Color = cseq({ P.hot, P.main }), Brightness = 3, LightEmission = 0.8, Transparency = seq({ 0.1, 0.55, 0.1, 0.6, 0.15, 1 }), RotSpeed = NR(-40, 40) }
	for k, v in o or {} do
		p[k] = v
	end
	return p
end

local ELEM = {}
function ELEM.fire(o, P) -- 몸에서 작은 불길이 핥고, 불씨가 올라감
	add(o, "TailM", "sv_curl", 7, { Lifetime = NR(0.35, 0.6), Size = seq({ 0.22, 0.5, 0.16 }), Speed = NR(0.6, 1.6), Acceleration = V3(0, 3.5, 0), Rotation = NR(-30, 30), Color = cseq({ P.hot, P.main, P.deep }), Transparency = seq({ 0.25, 0.1, 1 }), Brightness = 2.2, LightEmission = 0.75, VelocityInheritance = 0.3 }, 0.6)
	add(o, "Head", "sv_curl", 5, { Lifetime = NR(0.3, 0.5), Size = seq({ 0.14, 0.34, 0.1 }), Speed = NR(0.4, 1.1), Acceleration = V3(0, 3.5, 0), Rotation = NR(-30, 30), Color = cseq({ P.hot, P.main, P.deep }), Transparency = seq({ 0.3, 0.15, 1 }), Brightness = 2.2, LightEmission = 0.75 })
	add(o, "Chest", "svd_dot", 12, motes(P, 0.055, { Acceleration = V3(0, 2.4, 0), Lifetime = NR(0.6, 1.4) }))
end
function ELEM.frost(o, P) -- 찬 김이 아래로 흐르고 눈송이가 돎
	add(o, "TailM", "dust_veil", 5, { Lifetime = NR(1.2, 2), Size = spread(0.5, 1.5, 0.2), Speed = NR(0.2, 0.6), Acceleration = V3(0, -0.9, 0), Rotation = NR(-20, 20), RotSpeed = NR(-14, 14), Color = cseq({ P.hot, P.main }), Transparency = seq({ 1, 0.55, 0.7, 1 }), LightEmission = 0.35, Drag = 1 })
	add(o, "Chest", "snowflake", 7, { Lifetime = NR(1.4, 2.4), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.09, 0.03), NumberSequenceKeypoint.new(1, 0.02) }), Speed = NR(0.5, 1.2), Acceleration = V3(0, -0.7, 0), Drag = 0.8, Rotation = NR(0, 360), RotSpeed = NR(-90, 90), Color = cseq({ P.hot, P.main }), Transparency = seq({ 0, 0.1, 0.2, 1 }), Brightness = 2, LightEmission = 0.5 })
	add(o, "Chest", "svd_dot", 7, motes(P, 0.045, { Acceleration = V3(0, -0.6, 0) }))
end
function ELEM.lightning(o, P)
	add(o, "Chest", "svd_dot", 9, motes(P, 0.05, { Speed = NR(1.5, 4), Lifetime = NR(0.25, 0.6), Drag = 4, Acceleration = ZERO }))
	o.zapAt = 0.4
end
function ELEM.earth(o, P) -- 마른 잎과 흙가루
	add(o, "Chest", "soul_leaf", 2.4, { Lifetime = NR(1.8, 3), Size = seq({ { 0, 0 }, { 0.15, 0.17 }, { 0.8, 0.15 }, { 1, 0 } }), Speed = NR(0.6, 1.4), Acceleration = V3(0, -0.5, 0), Drag = 0.7, Rotation = NR(0, 360), RotSpeed = NR(-110, 110), Color = cseq({ rgb(236, 190, 104), rgb(196, 128, 60) }), Transparency = seq({ 0.05, 0.05, 0.1, 1 }), LightEmission = 0.1, Brightness = 1.2 })
	add(o, "TailM", "svd_dot", 9, motes(P, 0.05, { Acceleration = V3(0, 0.3, 0) }))
	o.stones = 3
end
function ELEM.wind(o, P) -- 잎이 바람 띠를 타고 돎
	add(o, "Chest", "soul_leaf", 3.2, { Lifetime = NR(1.6, 2.8), Size = seq({ { 0, 0 }, { 0.15, 0.18 }, { 0.8, 0.16 }, { 1, 0 } }), Speed = NR(1, 2), Acceleration = V3(0, 0.3, 0), Drag = 0.8, Rotation = NR(0, 360), RotSpeed = NR(-190, 190), Color = cseq({ rgb(206, 246, 170), rgb(126, 206, 120) }), Transparency = seq({ 0.05, 0.05, 0.1, 1 }), LightEmission = 0.15, Brightness = 1.25 })
	add(o, "Chest", "svd_dot", 6, motes(P, 0.05))
	o.swirl = 1.5
end
function ELEM.water(o, P) -- 물방울이 떠다님
	add(o, "Chest", "soul_drop", 5, { Lifetime = NR(1.1, 2), Size = seq({ { 0, 0 }, { 0.2, 0.13 }, { 0.75, 0.11 }, { 1, 0 } }), Speed = NR(0.5, 1.3), Acceleration = V3(0, 0.5, 0), Drag = 0.9, Rotation = NR(-12, 12), Color = cseq({ P.hot, P.main }), Transparency = seq({ 0.1, 0.05, 0.2, 1 }), LightEmission = 0.3, Brightness = 1.5 })
	add(o, "TailT", "soul_drop", 3, { Lifetime = NR(0.5, 0.8), Size = seq({ 0.08, 0.06, 0 }), Speed = NR(0, 0.3), Acceleration = V3(0, -7, 0), Rotation = NR(0, 0), Color = cseq({ P.hot, P.main }), Transparency = seq({ 0.1, 0.2, 1 }), LightEmission = 0.3, Brightness = 1.5 })
	add(o, "Chest", "svd_dot", 5, motes(P, 0.045))
end

-- 몸 둘레를 도는 연기 띠 두 가닥(정령)
local function orbit(o, i: number, w: number, life: number, tex: string?, t0: number)
	local P = o.pal
	local r = trail(o, "Orb" .. i, w, life, tex, P.hot, P.main, t0, 1.5)
	r.orbit = i
	r.t.Enabled = true
	return r
end

local function dress(o) -- 모습마다 붙이는 것
	local P, k, s = o.pal, o.kind, o.s
	if k == "wolf" then
		add(o, "TailT", "soul_wisp", 6, wispProps(P, 0.85 * s, 1.1), 0.9)
		add(o, "TailM", "soul_wisp_b", 3, wispProps(P, 0.7 * s, 0.95), 0.9)
		add(o, "ManeT", "soul_wisp_b", 5, wispProps(P, 0.75 * s, 1.0), 0.9)
		add(o, "ManeB", "soul_wisp", 4, wispProps(P, 0.7 * s, 0.95), 0.8)
		add(o, "Back", "soul_wisp", 2.2, wispProps(P, 0.6 * s, 0.9), 1.4)
		add(o, "AHL", "soul_wisp_b", 2, wispProps(P, 0.42 * s, 0.7), 1.2)
		add(o, "AHR", "soul_wisp", 2, wispProps(P, 0.42 * s, 0.7), 1.2)
		add(o, "Back", "svd_dot", 6, motes(P, 0.055, { Speed = NR(0.6, 2.2) }), 0.8)
		trail(o, "TailT", 1.9, 0.85, "soul_ribbon", P.main, P.deep, 0.2, 1.6)
		trail(o, "ManeT", 1.5, 0.62, "soul_ribbon_b", P.main, P.deep, 0.28, 1.5)
		trail(o, "AFL", 0.55, 0.34, "soul_ribbon_b", P.hot, P.main, 0.3, 1.3)
		trail(o, "AHL", 0.6, 0.38, "soul_ribbon", P.hot, P.main, 0.3, 1.3)
		trail(o, "AHR", 0.6, 0.38, "soul_ribbon_b", P.hot, P.main, 0.3, 1.3)
	elseif k == "bear" then
		add(o, "ManeT", "soul_wisp", 6, wispProps(P, 1.0 * s, 1.25), 0.7)
		add(o, "ManeA", "soul_wisp_b", 5, wispProps(P, 0.95 * s, 1.15), 0.7)
		add(o, "Back", "soul_wisp_b", 5, wispProps(P, 1.0 * s, 1.2), 0.8)
		add(o, "BackB", "soul_wisp", 3, wispProps(P, 0.8 * s, 1.05), 0.8)
		add(o, "Back", "svd_dot", 7, motes(P, 0.065, { Speed = NR(0.8, 2.6) }), 0.6)
		trail(o, "Back", 2.4, 0.7, "soul_ribbon", P.main, P.deep, 0.32, 1.4)
		trail(o, "ManeT", 2.0, 0.6, "soul_ribbon_b", P.main, P.deep, 0.32, 1.4)
	elseif k == "hawk" then
		add(o, "WL", "soul_wisp", 5, wispProps(P, 0.62 * s, 0.85), 0.6)
		add(o, "WR", "soul_wisp_b", 5, wispProps(P, 0.62 * s, 0.85), 0.6)
		add(o, "WLB", "soul_wisp_b", 2, wispProps(P, 0.5 * s, 0.8), 0.6)
		add(o, "WRB", "soul_wisp", 2, wispProps(P, 0.5 * s, 0.8), 0.6)
		add(o, "TailL", "soul_wisp", 2.4, wispProps(P, 0.5 * s, 0.8), 0.8)
		add(o, "TailR", "soul_wisp_b", 2.4, wispProps(P, 0.5 * s, 0.8), 0.8)
		add(o, "Back", "svd_dot", 5, motes(P, 0.05), 0.8)
		trail(o, "WL", 1.0, 0.5, "soul_ribbon", P.main, P.deep, 0.3, 1.5)
		trail(o, "WR", 1.0, 0.5, "soul_ribbon_b", P.main, P.deep, 0.3, 1.5)
		trail(o, "TailL", 0.9, 0.45, "soul_ribbon_b", P.main, P.deep, 0.36, 1.4)
	else
		add(o, "TailT", "soul_wisp", 7, wispProps(P, 0.42 * s, 0.95), 0.6)
		add(o, "TailM", "soul_wisp_b", 5, wispProps(P, 0.48 * s, 1.0), 0.6)
		add(o, "HornL", "svd_glint_a", 1.1, { Lifetime = NR(0.35, 0.6), Size = seq({ 0, 0.22 * s, 0 }), Speed = NR(0, 0), Color = ColorSequence.new(P.hot), Transparency = seq({ 0.1, 0.1 }), Brightness = 2.4, LightEmission = 0.9, LockedToPart = true, Rotation = NR(0, 90) })
		add(o, "HornR", "svd_glint_a", 1.1, { Lifetime = NR(0.35, 0.6), Size = seq({ 0, 0.22 * s, 0 }), Speed = NR(0, 0), Color = ColorSequence.new(P.hot), Transparency = seq({ 0.1, 0.1 }), Brightness = 2.4, LightEmission = 0.9, LockedToPart = true, Rotation = NR(0, 90) })
		trail(o, "TailT", 0.75, 0.7, "soul_ribbon", P.hot, P.main, 0.2, 1.5)
		orbit(o, 1, 0.42, 1.15, "soul_ribbon", 0.25)
		if not PHONE then
			orbit(o, 2, 0.30, 0.95, "soul_ribbon_b", 0.35)
		end
		local f = ELEM[o.el]
		if f then
			f(o, P)
		end
		if o.stones then
			o.rocks = {}
			for i = 1, o.stones do
				local r = Kit.mesh("rock_" .. ({ "a", "b", "c" })[i], o.root.CFrame, V3(1, 1, 1) * (0.16 + 0.04 * i) * s, rgb(150, 118, 84), { material = Enum.Material.Slate, life = 1e6 })
				if r then
					r.Parent = o.model
					table.insert(o.rocks, r)
				end
			end
		end
	end
	if k ~= "spirit" then -- 눈빛이 스쳐 남는 줄
		for i, e in Rigs[o.def.rig].eyes do
			local nm = "Eye" .. i
			o.tips[nm] = { b = o.by.Head, at = o.by.Head.rw:PointToObjectSpace(e * s) }
			trail(o, nm, 0.12, 0.2, nil, P.hot, P.main, 0.05, 2.5)
		end
	end
	-- 발밑에 깔리는 옅은 안개
	if k ~= "hawk" and k ~= "spirit" then
		local at = Instance.new("Attachment")
		at.Name = "Ground"
		at.Position = V3(0, 0.35, 0)
		at.Parent = o.root
		o.ground = at
		local size = if k == "bear" then 2.7 else 2.0
		table.insert(o.ems, { e = em(at, "dust_veil", { Lifetime = NR(1.4, 2.4), Size = spread(size * 0.55, size * 1.25, 0.2), Speed = NR(0.3, 1.1), SpreadAngle = V2(180, 6), Rotation = NR(-16, 16), RotSpeed = NR(-10, 10), Color = cseq({ P.main, P.deep }), Transparency = seq({ 1, 0.72, 0.8, 1 }), LightEmission = 0.4, Drag = 0.6 }), rate = 3.2, fast = 0.4 })
		-- 발자국마다 쓸 것
		o.puff = {}
		for _, f in { "FL", "FR", "HL", "HR" } do
			local a = Instance.new("Attachment")
			a.Name = "Foot" .. f
			a.Parent = o.root
			o.puff[f] = { at = a, e = em(a, "soul_puff", { Lifetime = NR(0.45, 0.75), Size = spread(0.35 * s, 1.0 * s, 0.25), Speed = NR(0.6, 1.8), SpreadAngle = V2(180, 25), Acceleration = V3(0, 0.8, 0), Drag = 3, Rotation = NR(0, 360), RotSpeed = NR(-30, 30), Color = cseq({ P.hot, P.main, P.deep }), Transparency = seq({ 0.3, 0.35, 1 }), Brightness = 1.3 }), d = em(a, "svd_dot", motes(P, 0.05, { Lifetime = NR(0.3, 0.7), Speed = NR(1.5, 4), SpreadAngle = V2(70, 70) })) }
		end
	end
	local l = Instance.new("PointLight")
	l.Color = P.main
	l.Range = o.def.light * (if o.greater then 1.25 else 1)
	l.Brightness = 1
	l.Shadows = false
	local mid = Instance.new("Attachment") -- 몸 한가운데: 겉면은 모두 바깥을 보니 제 몸은 안 태우고 땅과 둘레만 비춤
	mid.Name = "Mid"
	mid.Position = V3(0, (if k == "spirit" then 1.45 elseif k == "hawk" then 1.55 else o.def.hip * 0.95) * s, 0)
	mid.Parent = o.root
	l.Parent = mid
	o.light = l
end

function footDown(o, name: string, run: number)
	local f = o.puff and o.puff[name]
	if not f or o.far > 90 then
		return
	end
	f.at.CFrame = CF(o.root.CFrame:PointToObjectSpace(o.root.CFrame * tipAt(o, name)))
	f.e:Emit(if run > 13 then 2 else 1)
	if run > 9 then
		f.d:Emit(2)
	end
end

---------------------------------------------------------------- 나타나기 · 사라지기 · 잔상
local function curl(pos: Vector3, size: number, P, life: number, rot: number, n: number?)
	Kit.emit(pos, { tex = "soul_curl", n = n or 1, life = { life * 0.9, life * 1.1 }, size = { size * 0.75, size * 1.15 }, color = { P.hot, P.main, P.deep }, le = 0.6, bright = 1.5, transp = { { 0, 0.4 }, { 0.15, 0.1 }, { 0.7, 0.25 }, { 1, 1 } }, speed = 0, rot = { rot, rot + 40 }, rotSpeed = { -120, -80 }, fps = 16 / life, blend = true })
end
local function puffs(pos: Vector3, n: number, P, size: number, speed: number, life: number, o)
	local p = { tex = "soul_puff", n = n, life = { life * 0.7, life * 1.2 }, size = { size * 0.5, size * 1.25 }, color = { P.hot, P.main, P.deep }, le = 0.6, bright = 1.4, transp = { { 0, 0.3 }, { 0.2, 0.2 }, { 1, 1 } }, speed = { speed * 0.4, speed }, drag = 4, rotSpeed = { -40, 40 }, acc = V3(0, 1.4, 0), fps = 16 / life, blend = true }
	for k, v in o or {} do
		p[k] = v
	end
	Kit.emit(pos, p)
end
local function wisps(pos: Vector3, n: number, P, size: number, box: Vector3, life: number, o)
	local p = { tex = if rng:NextNumber() < 0.5 then "soul_wisp" else "soul_wisp_b", n = n, box = box, life = { life * 0.75, life * 1.25 }, size = { size * 0.6, size * 1.4 }, color = { P.hot, P.main, P.deep }, le = 0.6, bright = 1.4, transp = { { 0, 0.4 }, { 0.15, 0.15 }, { 1, 0.95 } }, speed = { 0.4, 1.6 }, spread = 30, acc = V3(0, 1.8, 0), drag = 1, rot = { -30, 30 }, rotSpeed = { -20, 20 }, fps = 16 / life, blend = true }
	for k, v in o or {} do
		p[k] = v
	end
	Kit.emit(pos, p)
end

-- 연기 한 줄기가 a 에서 b(움직이는 자리)로 휘돌며 빨려 감
local function stream(a: Vector3, target: () -> Vector3?, P, i: number, life: number, w: number)
	local h = Kit.part({ Transparency = 1, Size = V3(0.1, 0.1, 0.1), CFrame = CF(a) })
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = V3(0, w / 2, 0), V3(0, -w / 2, 0)
	a0.Parent, a1.Parent = h, h
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1, t.FaceCamera, t.Lifetime = a0, a1, true, 0.5
	t.Texture, t.TextureMode = Assets.tex[if i % 2 == 0 then "soul_ribbon" else "soul_ribbon_b"].id, Enum.TextureMode.Stretch
	t.Color = ColorSequence.new(P.hot, P.main)
	t.Transparency, t.WidthScale = seq({ { 0, 0.1 }, { 0.5, 0.25 }, { 1, 1 } }), seq({ { 0, 0.5 }, { 0.3, 1 }, { 1, 1.5 } })
	t.LightEmission, t.LightInfluence, t.Brightness = 0.6, 0, 1.6
	t.Parent = h
	local an, rd = i * 2.1 + rng:NextNumber(0, 1), rng:NextNumber(1.2, 2.4)
	local last = a
	Kit.run(life, function(k)
		local b = target() or last
		last = b
		local e = k * k * (3 - 2 * k)
		local d = b - a
		local f = if d.Magnitude > 0.1 then d.Unit else UP
		local sx = f:Cross(UP)
		sx = if sx.Magnitude > 0.1 then sx.Unit else Vector3.xAxis
		local sy = sx:Cross(f)
		local r = sin(pi * k) * rd
		local q = an + k * 5.5
		h.CFrame = CF(a:Lerp(b, e) + sx * cos(q) * r + sy * sin(q) * r)
	end, function()
		t.Enabled = false
		Kit.kill(h, 0.6)
	end)
end

local function form(o) -- 연기가 모여 몸이 됨
	o.born = 0
	local P, s = o.pal, o.s
	local c = o.pos + V3(0, if o.kind == "spirit" or o.kind == "hawk" then 0 else o.def.hip * 0.7, 0)
	local R = if o.kind == "bear" then 5.6 elseif o.kind == "spirit" then 2.4 * s else 4.6
	if Kit.lod(c) == 0 then
		return
	end
	curl(c, R, P, 0.75, 0)
	curl(c, R * 0.7, P, 0.65, 160)
	if not PHONE then
		wisps(c, 8, P, R * 0.32, V3(1, 0.8, 1) * R * 0.55, 0.8, { shape = "Sphere", inout = "Inward", speed = { 1, 3 }, spread = 180 })
	end
	Kit.emit(c, { tex = "svd_dot", n = 22, box = V3(1, 1, 1) * R * 0.8, shape = "Sphere", inout = "Inward", life = { 0.35, 0.7 }, size = { 0.16, 0.1, 0 }, color = { P.hot, P.main }, le = 0.8, bright = 3, speed = { 2, 5 }, drag = 1 })
	Kit.flash(c, P.main, 12, 0.3, 1.6)
	Sfx.layer("backWind", c, { lead = 0.5, vol = 0.55, mine = o.owner == me.UserId })
end

local function vanish(o, how: string) -- 연기로 풀림. merge = 주인 몸으로 빨려 들어감
	o.gone, o.how = 0, how
	for _, r in o.trails do
		r.t.Enabled = false
	end
	for _, q in o.ems do
		q.e.Rate = 0
	end
	local P, s = o.pal, o.s
	local c = o.root.CFrame * V3(0, if o.kind == "spirit" then 1.4 * s else o.def.hip * 0.8, 0)
	if o.far > 160 or Kit.lod(c) == 0 then
		return
	end
	local R = if o.kind == "bear" then 5 elseif o.kind == "spirit" then 2 * s else 4
	wisps(c, if PHONE then 5 else 12, P, R * 0.36, V3(0.6, 0.5, 1) * R, 0.9, { speed = { 0.8, 3 }, spread = 80 })
	puffs(c, 4, P, R * 0.55, 3.5, 0.7)
	Kit.emit(c, { tex = "svd_dot", n = 16, box = V3(1, 1, 1) * R * 0.5, life = { 0.5, 1.2 }, size = { 0.14, 0.09, 0 }, color = { P.hot, P.main }, le = 0.8, bright = 3, speed = { 1, 3 }, acc = V3(0, 2, 0), drag = 1.5 })
	if how == "merge" then
		local pl = Players:GetPlayerByUserId(o.owner or 0)
		local ch = pl and pl.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if hrp then
			for i = 1, 5 do
				task.delay((i - 1) * 0.05, stream, c + V3(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1.5), rng:NextNumber(-1, 1)), function()
					return hrp.Parent and hrp.Position or nil
				end, P, i, 0.55, 1.5)
			end
			task.delay(0.55, function()
				if hrp.Parent then
					curl(hrp.Position, 5, P, 0.7, 0)
					puffs(hrp.Position, 4, P, 2.4, 5, 0.6)
					Kit.flash(hrp.Position, P.main, 12, 0.3, 0.9)
				end
			end)
			Sfx.layer("backWind", c, { lead = 0.7, vol = 0.8, mine = o.owner == me.UserId })
			return
		end
	end
	Sfx.layer("shadowB", c, { vol = 0.5, mine = o.owner == me.UserId })
end

-- 스쳐 간 자리에 남는 옅은 몸(때릴 때)
local function echo(o, life: number, t0: number)
	if PHONE or o.far > 70 or Settings.get("lowFx") then
		return
	end
	local m = o.src:Clone()
	if o.scaleTo then
		m:ScaleTo(o.scaleTo)
	end
	m.Root.CFrame = o.root.CFrame
	m.Smoke:Destroy()
	m.Body.Material = Enum.Material.ForceField
	m.Body.Color = o.pal.main
	m.Body.TextureID = ""
	m.Body.Transparency = t0
	for _, b in m.Root:GetDescendants() do
		if b:IsA("Bone") then
			local q = o.by[b.Name]
			b.Transform = q.inst.Transform
		end
	end
	m.Parent = folder
	Kit.run(life, function(k)
		m.Body.Transparency = t0 + (1 - t0) * k
	end, function()
		m:Destroy()
	end)
end

---------------------------------------------------------------- 때리기
local function biteFx(o, A)
	local P = o.pal
	local at = A.pos
	local d = V3(at.X - o.pos.X, 0, at.Z - o.pos.Z)
	d = if d.Magnitude > 0.1 then d.Unit else V3(0, 0, -1)
	local face = CFrame.lookAt(at, at - d)
	for i, r in { 34, 146 } do -- 위아래 이빨이 엇갈려 탁
		local cf = face * ANG(0, 0, rad(r + rng:NextNumber(-10, 10))) * ANG(rad(-70), 0, 0)
		Kit.plane("ig_slash_body", cf, 4.6, P.main, { life = 0.26, flip = true, bright = 2, double = true })
		Kit.plane("ig_slash_core", cf * CF(0, 0.05, 0), 4.4, P.hot, { life = 0.2, flip = true, bright = 2.2, double = true })
	end
	puffs(at, if PHONE then 2 else 4, P, 1.9, 7, 0.55)
	Kit.emit(at, { tex = "svd_star", n = 1, life = { 0.1, 0.12 }, size = { 2.6, 0.6 }, color = P.hot, le = 0.9, bright = 2.6, speed = 0 })
	Kit.emit(at, { tex = "svd_needle", n = 7, life = { 0.14, 0.26 }, size = { 1.1, 0.2 }, squash = { 1.4, 2 }, color = { P.hot, P.main }, le = 0.8, bright = 3, speed = { 12, 26 }, drag = 5, orient = "VelocityParallel", spread = 180 })
	Kit.emit(at, { tex = "svd_dot", n = 10, life = { 0.3, 0.8 }, size = { 0.18, 0.1, 0 }, color = { P.hot, P.main }, le = 0.8, bright = 3, speed = { 4, 12 }, drag = 4, acc = V3(0, 2, 0) })
	Kit.flash(at, P.main, 10, 0.16, 2)
	Sfx.layer("swing", at, { vol = 0.7, pitch = 1.15, mine = o.owner == me.UserId })
end
local function slamFx(o, A)
	local P = o.pal
	local g = Kit.ground(A.pos + V3(0, 2, 0), 12) or A.pos
	local d = V3(A.pos.X - o.pos.X, 0, A.pos.Z - o.pos.Z)
	d = if d.Magnitude > 0.1 then d.Unit else V3(0, 0, -1)
	Kit.floor("ig_ring", g + V3(0, 0.08, 0), 11, P.main, { life = 0.45, from = 0.35, bright = 1.8 })
	Kit.floor("soul_curl", g + V3(0, 0.12, 0), 9, P.main, { life = 0.8, flip = true, bright = 1.6, from = 0.7, grow = 1.15 })
	local face = CFrame.lookAt(A.pos, A.pos - d)
	for i = -1, 1 do -- 발톱 세 줄이 위에서 아래로
		local cf = face * CF(i * 1.05, 0.6, 0) * ANG(0, 0, rad(90 + i * 9)) * ANG(rad(-78), 0, 0)
		Kit.plane("ig_slash_body", cf, 6.4, P.main, { life = 0.32, flip = true, bright = 2, double = true })
		Kit.plane("ig_slash_core", cf * CF(0, 0.05, 0), 6.2, P.hot, { life = 0.24, flip = true, bright = 2.2, double = true })
	end
	for i = 1, if PHONE then 5 else 10 do
		local an = i / 10 * TAU
		puffs(g + V3(cos(an) * 1.6, 0.6, sin(an) * 1.6), 1, P, 2.3, 4, 0.8, { speed = { 3, 6 }, spread = 20, acc = V3(0, 2.2, 0) })
	end
	Kit.emit(g + V3(0, 0.5, 0), { tex = "svd_dot", n = 18, box = V3(3, 0.4, 3), life = { 0.4, 1.1 }, size = { 0.2, 0.12, 0 }, color = { P.hot, P.main }, le = 0.8, bright = 3, speed = { 5, 14 }, spread = 60, drag = 3, acc = V3(0, -6, 0) })
	Kit.rocks(g, 2.6, 5, rgb(110, 102, 120))
	Kit.flash(A.pos, P.main, 16, 0.22, 2.4)
	Sfx.layer("thump", g, { vol = 0.8, mine = o.owner == me.UserId })
	Sfx.layer("rubble", g, { vol = 0.6, mine = o.owner == me.UserId })
	if o.owner == me.UserId then
		ScreenFx.shake(0.16)
	end
end
local function talonFx(o, A)
	local P = o.pal
	local at = A.pos + V3(0, 0.4, 0)
	local d = A.dir or V3(0, -0.5, -1)
	d = if d.Magnitude > 0.1 then d.Unit else V3(0, 0, -1)
	local face = CFrame.lookAt(at, at - d)
	for i, r in { 60, 90, 120 } do
		local cf = face * CF((i - 2) * 0.55, 0, 0) * ANG(0, 0, rad(r)) * ANG(rad(-75), 0, 0)
		Kit.plane("ig_slash_body", cf, 4.4, P.main, { life = 0.24, flip = true, bright = 2, double = true })
		Kit.plane("ig_slash_core", cf * CF(0, 0.05, 0), 4.2, P.hot, { life = 0.18, flip = true, bright = 2.2, double = true })
	end
	Kit.emit(at, { tex = "soul_sweep", n = 3, life = { 0.4, 0.6 }, size = { 1.6, 4.2 }, color = { P.hot, P.main, P.deep }, le = 0.6, bright = 1.4, transp = { 0.15, 0.4, 1 }, speed = { 2, 6 }, drag = 4, fps = 30, blend = true })
	puffs(at, 3, P, 1.8, 8, 0.5)
	Kit.emit(at, { tex = "svd_needle", n = 8, life = { 0.14, 0.26 }, size = { 1.1, 0.2 }, squash = { 1.4, 2 }, color = { P.hot, P.main }, le = 0.8, bright = 3, speed = { 14, 30 }, drag = 5, orient = "VelocityParallel", spread = 180 })
	Kit.flash(at, P.main, 11, 0.16, 2)
	Sfx.layer("swing", at, { vol = 0.75, pitch = 1.3, mine = o.owner == me.UserId })
end

-- 정령의 탄: 빛 심지 + 두 가닥이 꼬이며 따라가는 연기 띠 + 길에 남는 연기 → 닿으면 속성대로 터짐
local function orb(o, a: Vector3, b: Vector3)
	local P, big = o.pal, if o.greater then 1.45 else 1
	local d = b - a
	local T = clamp(d.Magnitude / CompanionFx.ORB_SPEED, 0.08, 0.6)
	local dir = if d.Magnitude > 0.1 then d.Unit else V3(0, 0, -1)
	local h = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = CFrame.lookAt(a, a + dir) })
	em(h, "svd_glow", { Lifetime = NR(0.12, 0.16), Rate = 60, Size = seq({ 0.75 * big, 0.6 * big }), Speed = NR(0, 0), Color = ColorSequence.new(P.main), Transparency = seq({ 0.15, 0.6 }), Brightness = 2.4, LightEmission = 0.9, LockedToPart = true })
	em(h, "svd_glow", { Lifetime = NR(0.1, 0.13), Rate = 60, Size = seq({ 0.34 * big, 0.28 * big }), Speed = NR(0, 0), Color = ColorSequence.new(P.hot), Transparency = seq({ 0, 0.4 }), Brightness = 3, LightEmission = 1, LockedToPart = true, ZOffset = 0.4 })
	em(h, "soul_wisp", { Lifetime = NR(0.4, 0.7), Rate = if PHONE then 16 else 34, Size = spread(0.35 * big, 0.95 * big, 0.25), Speed = NR(0.2, 0.9), Rotation = NR(0, 360), RotSpeed = NR(-40, 40), Color = cseq({ P.hot, P.main, P.deep }), Transparency = seq({ 0.35, 0.3, 1 }), Brightness = 1.4 })
	em(h, "svd_dot", motes(P, 0.07 * big, { Rate = 40, Lifetime = NR(0.25, 0.6), Speed = NR(0.6, 2.4), Acceleration = ZERO }))
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = P.main, 11 * big, 2, false, h
	local tr = {}
	for i = 1, 3 do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = h, h
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1, t.FaceCamera, t.LightEmission, t.LightInfluence = a0, a1, true, 0.7, 0
		if i == 1 then -- 심지 꼬리
			t.Lifetime, t.Color, t.Brightness, t.WidthScale, t.Transparency = 0.16, ColorSequence.new(P.hot, P.main), 3, seq({ 1, 0.1 }), seq({ 0, 1 })
		else
			t.Lifetime, t.Color, t.Brightness = 0.42, ColorSequence.new(P.hot, P.main), 1.7
			t.Texture, t.TextureMode = Assets.tex[if i == 2 then "soul_ribbon" else "soul_ribbon_b"].id, Enum.TextureMode.Stretch
			t.WidthScale, t.Transparency = seq({ { 0, 0.4 }, { 0.3, 1 }, { 1, 1.6 } }), seq({ { 0, 0.05 }, { 0.5, 0.25 }, { 1, 1 } })
		end
		t.Parent = h
		tr[i] = { t = t, a0 = a0, a1 = a1 }
	end
	local arc = V3(rng:NextNumber(-1, 1), rng:NextNumber(0.4, 1.4), 0) * math.min(1.6, d.Magnitude * 0.07)
	Kit.run(T, function(k)
		local p = a + d * k
		local f = CFrame.lookAt(p, p + dir)
		h.CFrame = f + f:VectorToWorldSpace(arc) * sin(pi * k)
		tr[1].a0.Position, tr[1].a1.Position = V3(0, 0.16 * big, 0), V3(0, -0.16 * big, 0)
		for i = 2, 3 do
			local q = k * T * 26 + (i - 2) * pi
			local r = 0.42 * big
			local c = V3(cos(q) * r, sin(q) * r, 0)
			tr[i].a0.Position, tr[i].a1.Position = c + V3(0, 0.45 * big, 0), c - V3(0, 0.45 * big, 0)
		end
	end, function()
		for _, x in tr do
			x.t.Enabled = false
		end
		for _, c in h:GetChildren() do
			if c:IsA("ParticleEmitter") then
				c.Enabled = false
			elseif c:IsA("PointLight") then
				c:Destroy()
			end
		end
		Kit.kill(h, 0.9)
		if Kit.lod(b) == 0 then
			return
		end
		Vfx.burst(b, 2.4 * big, P.main, 0.35, o.el)
		puffs(b, if PHONE then 2 else 4, P, 1.9 * big, 7, 0.6)
		curl(b, 3.4 * big, P, 0.55, rng:NextNumber(0, 360))
		if o.greater then
			Kit.emit(b, { tex = "ig_ring", n = 1, life = { 0.3, 0.3 }, size = { 2, 9 }, color = P.main, le = 0.7, bright = 1.8, transp = { 0.2, 1 }, speed = 0 })
		end
	end)
end
CompanionFx.ORB_SPEED = 78 -- 서버(RaceEnhService)도 같은 빠르기로 닿을 때를 셈

local HIT = { wolf = biteFx, bear = slamFx, hawk = talonFx }
local function strike(o, pos: Vector3?)
	if not pos or o.gone then
		return
	end
	local flat = V3(pos.X - o.pos.X, 0, pos.Z - o.pos.Z)
	o.atk = { t = 0, pos = pos, dist = flat.Magnitude, from = o.pos, echo = 0 }
	if flat.Magnitude > 0.3 then
		o.face = atan2(-flat.X, -flat.Z)
		o.faceT = 0.9
	end
	if o.far > 200 then
		return
	end
	local P, mine = o.pal, o.owner == me.UserId
	if o.kind == "wolf" then
		Sfx.layer("dash", o.pos, { vol = 0.5, pitch = 1.25, mine = mine })
	elseif o.kind == "bear" then
		Sfx.layer("growl", o.pos, { vol = 0.8, pitch = 0.8, mine = mine })
	elseif o.kind == "hawk" then
		Sfx.layer("dash", o.pos, { vol = 0.6, pitch = 1.1, mine = mine })
	else -- 손끝으로 기운이 모임
		local at = o.at.HandR
		if at then
			local g = em(at, "svd_glow", { Lifetime = NR(0.16, 0.2), Rate = 0, Size = seq({ 0, 0.55 * o.s, 0.35 * o.s }), Speed = NR(0, 0), Color = ColorSequence.new(P.hot), Transparency = seq({ 0.3, 0 }), Brightness = 2.6, LightEmission = 0.95, LockedToPart = true })
			g:Emit(2)
			local q = em(at, "svd_dot", { Lifetime = NR(0.12, 0.2), Rate = 0, Size = seq({ 0.09, 0.05 }), Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, Speed = NR(3, 6), Color = cseq({ P.hot, P.main }), Brightness = 3, LightEmission = 0.9 })
			q:Emit(10)
			game.Debris:AddItem(g, 0.4)
			game.Debris:AddItem(q, 0.4)
		end
		Sfx.layer("rise", o.pos, { vol = 0.35, pitch = 1.5, mine = mine })
	end
end

local function atkStep(o, dt: number)
	local A = o.atk
	local D = o.def.atk
	local was = A.t
	A.t += dt
	local x = A.t
	if was < D.hit and x >= D.hit and o.far < 200 then
		if o.kind == "spirit" then
			orb(o, o.root.CFrame * tipAt(o, "HandR"), A.pos)
			Sfx.layer("shimmer", o.pos, { vol = 0.35, pitch = 1.6, mine = o.owner == me.UserId })
		else
			HIT[o.kind](o, A)
		end
	end
	local e0, e1 = if o.kind == "hawk" then 0.18 else 0.14, D.hit + 0.03
	if o.kind ~= "spirit" and o.kind ~= "bear" and x > e0 and x < e1 then
		A.echo += dt
		if A.echo > 0.045 then
			A.echo = 0
			echo(o, 0.28, 0.35)
		end
	end
	if x >= D.dur then
		o.atk = nil
	end
end

---------------------------------------------------------------- 만들기
local function build(part: BasePart, info)
	local kind = info.kind
	local def = KIND[kind]
	local src = def and models and models:FindFirstChild(def.rig)
	if not src then
		return nil
	end
	local m = src:Clone()
	local s = if info.greater then 1.38 else 1
	local scaleTo = nil
	if s ~= 1 then
		scaleTo = m:GetScale() * s
		m:ScaleTo(scaleTo)
	end
	local root = m:FindFirstChild("Root") :: BasePart
	local o = {
		part = part, src = src, model = m, root = root, body = m:FindFirstChild("Body"), smoke = m:FindFirstChild("Smoke"), scaleTo = scaleTo,
		kind = kind, el = info.el, greater = info.greater, owner = info.owner, def = def, s = s, pal = PAL[if kind == "spirit" then info.el or "wind" else kind] or PAL.wind,
		by = {}, tips = {}, at = {}, ems = {}, trails = {}, chains = {}, legs = {}, t = rng:NextNumber(0, 50), ph = 0, far = 0, calm = 1, slope = 0,
		pos = part.Position, vel = ZERO, yaw = 0, yawV = 0, gaze = { yaw = 0, pitch = 0, tilt = 0, ty = 0, tp = 0, tt = 0, at = 0 }, born = 0,
	}
	local look = part.CFrame.LookVector
	o.yaw = atan2(-look.X, -look.Z)
	for _, d in root:GetDescendants() do
		if d:IsA("Bone") then
			local par = o.by[d.Parent.Name]
			local rw = (if par then par.rw else ID) * d.CFrame
			o.by[d.Name] = { inst = d, par = par, rest = d.CFrame, rw = rw, r = rw.Rotation, ri = rw.Rotation:Inverse(), a = rw, seed = rng:NextNumber(0, 90) }
		end
	end
	local R = Rigs[def.rig]
	for name, t in R.tips do
		local b = o.by[t[1]]
		o.tips[name] = { b = b, at = b.rw:PointToObjectSpace(t[2] * s) }
	end
	if kind == "spirit" then
		o.tips.Head = { b = o.by.Head, at = V3(0, 0.3 * s, 0) }
		local b = o.by.ARU
		b.dir = (o.by.ARL.rw.Position - b.rw.Position).Unit
	end
	for _, c in def.chains do
		local ch = table.clone(c)
		ch.list = {}
		for i = 1, #c do
			local b = o.by[c[i]]
			local nxt = if c[i + 1] then o.by[c[i + 1]].rw.Position else R.tips[c.tip][2] * s
			b.tip = b.rw:PointToObjectSpace(nxt)
			b.len = b.tip.Magnitude
			table.insert(ch.list, b)
		end
		table.insert(o.chains, ch)
	end
	if def.quad then
		for name, q in QUAD_LEGS do
			local U, L, P = o.by[q[1]], o.by[q[2]], o.by[q[3]]
			local H, K, A = U.rw.Position, L.rw.Position, P.rw.Position
			local th = function(v) return atan2(v.Z, -v.Y) end
			local l = { U = U, L = L, P = P, front = q[4], off = { q[5], q[6], q[7] }, A = A, l1 = V2(K.Y - H.Y, K.Z - H.Z).Magnitude, l2 = V2(A.Y - K.Y, A.Z - K.Z).Magnitude, t1 = th(K - H), t2 = th(A - K) }
			l.sgn = if wrap(l.t1 - th(A - H)) >= 0 then 1 else -1
			o.legs[name] = l
		end
	end
	if kind == "spirit" then
		local id = SPIRIT_TEX[info.el] or SPIRIT_TEX.wind
		o.body.TextureID, o.smoke.TextureID = "rbxassetid://" .. id, "rbxassetid://" .. id
	end
	for _, p in { o.body, o.smoke } do
		p.Material = CompanionFx.MATERIAL
		p.LocalTransparencyModifier = 0
	end
	m.Name = "Companion_" .. kind
	dress(o)
	m.Parent = folder
	return o
end

local function readInfo(part: Instance)
	return { kind = part:GetAttribute("Kind"), el = part:GetAttribute("El"), greater = part:GetAttribute("Greater") == true, owner = part:GetAttribute("Owner") }
end

local function join(part: Instance)
	if not part:IsA("BasePart") or live[part] then
		return
	end
	if not part:GetAttribute("Kind") then
		part:GetAttributeChangedSignal("Kind"):Wait()
	end
	local ok, o = pcall(build, part, readInfo(part))
	if not ok or not o then
		if not ok then
			warn("[CompanionFx]", o)
		end
		return
	end
	live[part] = o
	o.atkN = part:GetAttribute("Atk") or 0
	o.conn = part:GetAttributeChangedSignal("Atk"):Connect(function()
		strike(o, part:GetAttribute("AtkPos"))
	end)
	form(o)
end
local function leave(part: Instance)
	local o = live[part]
	if not o then
		return
	end
	live[part] = nil
	if o.conn then
		o.conn:Disconnect()
	end
	local pl = Players:GetPlayerByUserId(o.owner or 0)
	vanish(o, if o.kind ~= "spirit" and pl and pl:GetAttribute("SoulMerge") then "merge" else "fade")
	table.insert(leaving, o)
end

---------------------------------------------------------------- 매 프레임
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
local rayAt = 0
local function refreshRay()
	local ex: { Instance } = { folder }
	for _, n in { "Monsters", "Companions", "LocalFX", "CombatFX", "VfxFX" } do
		local f = Workspace:FindFirstChild(n)
		if f then
			table.insert(ex, f)
		end
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ex, p.Character)
		end
	end
	ray.FilterDescendantsInstances = ex
end
local function groundAt(p: Vector3): number?
	local h = Workspace:Raycast(p + V3(0, 3, 0), V3(0, -7, 0), ray)
	return h and h.Position.Y
end

local function gazeStep(o, dt: number)
	local g = o.gaze
	g.at -= dt
	if g.at <= 0 then
		g.at = rng:NextNumber(1.6, 4.5)
		local still = rng:NextNumber() < 0.4
		g.ty = if still then 0 else rng:NextNumber(-0.75, 0.75)
		g.tp = if still then 0 else rng:NextNumber(-0.18, 0.22)
		g.tt = if still then 0 else rng:NextNumber(-0.14, 0.14)
	end
	local k = math.min(1, dt * 3.2)
	g.yaw += (g.ty - g.yaw) * k
	g.pitch += (g.tp - g.pitch) * k
	g.tilt += (g.tt - g.tilt) * k
end

local function move(o, dt: number) -- 서버가 준 자리(1초에 20번)를 부드럽게 따라감
	local goal = o.part.CFrame
	local gp = goal.Position
	if (gp - o.pos).Magnitude > 45 then -- 멀리 옮겨짐(포탈·추락 복귀): 연기로 풀렸다 거기서 다시 모임
		o.pos, o.vel = gp, ZERO
		for _, b in o.by do
			b.x, b.v, b.want = nil, nil, nil
		end
		form(o)
	end
	local w = o.def.follow
	local n = math.max(1, math.ceil(dt / 0.016))
	local h = dt / n
	for _ = 1, n do
		o.vel += ((gp - o.pos) * (w * w) - o.vel * (2 * w)) * h
		o.pos += o.vel * h
	end
	local flat = V3(o.vel.X, 0, o.vel.Z)
	local v = flat.Magnitude
	local look = goal.LookVector
	local ty = atan2(-look.X, -look.Z)
	if v > 2.5 and (o.kind ~= "spirit" or v > 9) then
		ty = atan2(-flat.X, -flat.Z)
	end
	if o.faceT and o.faceT > 0 then
		o.faceT -= dt
		ty = o.face
	end
	local q = o.def.turn * (if o.atk then 2 else 1)
	for _ = 1, n do
		o.yawV += (wrap(ty - o.yaw) * q * q - o.yawV * 2 * q) * h
		o.yaw += o.yawV * h
	end
	return v
end

local function fxStep(o, dt: number, v: number)
	-- 연기 양: 나타날 때 많이, 달릴 때 더, 멀면 줄임
	local lod = if o.far > 110 or Settings.get("lowFx") then 0.35 else 1
	if o.far > 200 then
		lod = 0
	end
	lod *= if PHONE then 0.5 else 1
	local fast = clamp(v / 20, 0, 1) + (if o.atk then 0.8 else 0)
	local fresh = 1 + 1.6 * (1 - sm(0.2, 1.1, o.born))
	for _, q in o.ems do
		q.e.Rate = q.rate * lod * fresh * (1 + q.fast * fast)
	end
	for name, at in o.at do
		at.Position = tipAt(o, name)
	end
	if o.ground then
		o.ground.Position = o.root.CFrame:PointToObjectSpace(o.pos + V3(0, 0.45, 0))
	end
	local on = o.far < 130 and lod > 0
	for _, r in o.trails do
		if r.orbit then
			local i, s = r.orbit, o.s
			local sp = (if i == 1 then 2.3 else -1.75) * (o.swirl or 1)
			local a = o.t * sp + i * 2
			local rad_ = (if i == 1 then 0.82 else 1.05) * s * (1 + 0.12 * sin(o.t * 1.3 + i))
			local y = (1.25 + sin(o.t * 0.9 + i * 1.7) * 0.42) * s
			local c = V3(cos(a) * rad_, y + sin(a) * 0.16 * s, sin(a) * rad_)
			r.a0.Position, r.a1.Position = c + V3(0, r.w / 2, 0), c - V3(0, r.w / 2, 0)
			r.t.Enabled = on
		else
			local c = tipAt(o, r.name)
			local upv = o.root.CFrame:VectorToObjectSpace(UP) * (r.w / 2)
			r.a0.Position, r.a1.Position = c + upv, c - upv
			local w = o.root.CFrame * c -- 거의 안 움직이는 끝에는 띠를 안 냄
			r.sp = (r.sp or 0) + ((if r.last then (w - r.last).Magnitude / math.max(dt, 1e-3) else 0) - (r.sp or 0)) * math.min(1, dt * 8)
			r.last = w
			r.t.Enabled = on and r.sp > (if o.kind == "spirit" then 2.2 else 3.5)
		end
	end
	if o.light then
		o.light.Brightness = 0.8 + math.noise(o.t * 1.7, 3) * 0.3 + (if o.atk then 0.4 else 0)
	end
	if o.rocks then -- 땅 정령: 작은 돌이 둘레를 돎
		for i, p in o.rocks do
			local a = o.t * 1.1 + i * TAU / #o.rocks
			p.CFrame = CF(o.pos) * CF(cos(a) * 1.0 * o.s, (-0.2 + sin(o.t * 1.4 + i * 2) * 0.22) * o.s, sin(a) * 1.0 * o.s) * ANG(o.t * 0.9 + i, o.t * 0.7, i)
		end
	end
	if o.zapAt and o.far < 90 then -- 번개 정령: 뿔 사이·손끝으로 잔 번개
		o.zapAt -= dt
		if o.zapAt <= 0 then
			o.zapAt = rng:NextNumber(0.18, 0.7)
			local pairs_ = { { "HornL", "HornR" }, { "HandR", "TailM" }, { "HornR", "EarR" }, { "HandL", "TailM" }, { "HornL", "EarL" } }
			local c = pairs_[rng:NextInteger(1, #pairs_)]
			local r = o.root.CFrame
			Kit.bolt(r * tipAt(o, c[1]), r * tipAt(o, c[2]), o.pal.main, 0.045 * o.s, 0.16 * o.s, 0.12, 2)
		end
	end
end

local function show(o, dt: number)
	-- 연기에서 몸이 되고(0.15~0.55초), 풀릴 때는 끝(연기 조각)이 먼저 사라짐
	o.born += dt
	local f = 1 - sm(0.12, 0.55, o.born)
	local g = 1 - sm(0.25, 0.75, o.born)
	if o.gone then
		o.gone += dt
		f = math.max(f, sm(0.04, 0.30, o.gone))
		g = math.max(g, sm(0, 0.22, o.gone))
	end
	o.body.Transparency = f
	o.smoke.Transparency = 0.02 + 0.98 * g
end

local skip = 0
local function stepOne(o, dt: number, cam: Vector3)
	o.far = (cam - o.pos).Magnitude
	o.t += dt
	local v = if o.gone then 0 else move(o, dt)
	show(o, dt)
	if o.far > 260 then
		o.root.CFrame = CF(o.pos) * ANG(0, o.yaw, 0)
		return
	end
	o.calm = 1 - sm(2, 9, v) * 0.75
	gazeStep(o, dt)
	if o.atk then
		atkStep(o, dt)
	end
	if o.def.quad then
		if rayAt <= 0 and o.far < 120 then -- 비탈에 맞춰 몸을 기울임
			local f = V3(-sin(o.yaw), 0, -cos(o.yaw))
			local a, b = groundAt(o.pos + f * 1.5 * o.s), groundAt(o.pos - f * 1.5 * o.s)
			o.slopeT = if a and b then clamp(atan2(a - b, 3 * o.s), -0.5, 0.5) else 0
		end
		o.slope += ((o.slopeT or 0) - o.slope) * math.min(1, dt * 8)
		quad(o, dt, v)
	elseif o.kind == "hawk" then
		o.climb = clamp(o.vel.Y * 0.03, -0.35, 0.35)
		hawk(o, dt, v)
	else
		spirit(o, dt, v)
	end
	for _, ch in o.chains do
		chain(o, ch, dt)
	end
	if not o.gone then
		fxStep(o, dt, v)
	end
end

function CompanionFx.step(dt: number)
	if not next(live) and #leaving == 0 then
		return
	end
	dt = math.min(dt, 0.1)
	local cam = Workspace.CurrentCamera
	local cp = if cam then cam.CFrame.Position else ZERO
	rayAt -= dt
	if rayAt <= 0 then
		refreshRay()
	end
	for _, o in live do
		local ok, err = pcall(stepOne, o, dt, cp)
		if not ok and not o.warned then
			o.warned = true
			warn("[CompanionFx]", o.kind, err)
		end
	end
	if rayAt <= 0 then
		rayAt = 0.12
	end
	for i = #leaving, 1, -1 do
		local o = leaving[i]
		pcall(stepOne, o, dt, cp)
		if o.gone > 1.4 then
			o.model:Destroy()
			table.remove(leaving, i)
		end
	end
end

CompanionFx.MATERIAL = Enum.Material.SmoothPlastic

-- 서버 없이 보기(흰 방 시험용): 부품 하나를 돌려주니 CFrame 을 옮기고 속성 Atk 를 올리면 됨
function CompanionFx.fake(kind: string, cf: CFrame, el: string?, greater: boolean?): BasePart
	local p = Instance.new("Part")
	p.Name = "FakeCompanion"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = true, false, false, false, 1, V3(1, 1, 1)
	p.CFrame = cf
	p:SetAttribute("Kind", kind)
	p:SetAttribute("El", el)
	p:SetAttribute("Greater", greater)
	p:SetAttribute("Owner", me.UserId)
	p.Parent = folder
	join(p)
	p.AncestryChanged:Connect(function()
		if not p.Parent then
			leave(p)
		end
	end)
	return p
end
function CompanionFx.get(part: Instance)
	return live[part]
end

local started = false
function CompanionFx.start()
	if started then
		return
	end
	started = true
	folder = Instance.new("Folder")
	folder.Name = "CompanionFX"
	folder.Parent = Workspace
	task.spawn(function()
		models = ReplicatedStorage:WaitForChild("CompanionModels", 30)
		local f = Workspace:WaitForChild("Companions", 120)
		if not models or not f then
			return
		end
		task.spawn(function() -- 처음 나타날 때 그림이 늦어 잿빛 몸으로 보이지 않게
			local list: { any } = models:GetDescendants()
			for _, id in SPIRIT_TEX do
				table.insert(list, "rbxassetid://" .. id)
			end
			for _, k in { "soul_wisp", "soul_wisp_b", "soul_puff", "soul_sweep", "soul_curl", "soul_ribbon", "soul_ribbon_b", "soul_leaf", "soul_drop" } do
				table.insert(list, Assets.tex[k].id)
			end
			pcall(ContentProvider.PreloadAsync, ContentProvider, list)
		end)
		f.ChildAdded:Connect(function(p)
			task.spawn(join, p)
		end)
		f.ChildRemoved:Connect(leave)
		for _, p in f:GetChildren() do
			task.spawn(join, p)
		end
	end)
	RunService.RenderStepped:Connect(CompanionFx.step)
end

return CompanionFx
