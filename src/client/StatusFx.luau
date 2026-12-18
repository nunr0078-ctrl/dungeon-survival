-- 몸에 붙는 상태 이상 표시 + 몬스터 기 모으기(12-18 저녁, STATUS 「상태 이상 표시 · 몬스터 공격 예고」)
--   몬스터: 모델 속성 Status(서버 MonsterService.syncStatus) · 플레이어: 캐릭터 속성 Status(서버 CombatService) — "stun,poison:3"
--   상태마다 여러 겹(질감 층·디테일 층 기준 — 사용자 「한 겹이면 장난감」): 몸 둘레 입자 2~4종 + 바닥 판(주기적으로 다시 깔아 숨 쉬듯) + 빛
--   화상 · 독 · 출혈 · 빙결 · 기절 · 둔화 · 공포 · 매혹 · 속박 · 도발
--   charge(model, hold, color): 몬스터가 오래 모으는 공격 — 몸으로 빨려 드는 빛 티끌 + 조여 드는 고리 + 커지는 빛
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Kit = require(script.Parent.VfxKit)
local Settings = require(script.Parent.Settings)

local StatusFx = {}
local V3 = Vector3.new
local rng = Kit.rng
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.fromRGB(14, 10, 16)
local FOREVER = 3600

local COL = {
	burn = Color3.fromRGB(255, 120, 40), poison = Color3.fromRGB(120, 215, 90), bleed = Color3.fromRGB(190, 30, 40),
	freeze = Color3.fromRGB(150, 220, 255), stun = Color3.fromRGB(255, 225, 120), slow = Color3.fromRGB(120, 170, 255),
	fear = Color3.fromRGB(150, 80, 220), charm = Color3.fromRGB(255, 140, 205), root = Color3.fromRGB(150, 200, 90),
	taunt = Color3.fromRGB(255, 110, 70),
}

local tracked = {} -- model → { root, s, h, fx = { [kind] = effect } }

---------------------------------------------------------------- 재료
-- 몸을 따라다니는 입자(꺼지면 남은 입자는 그대로 사라짐)
-- 12-18 첫 시험: 흰 방에서 몸에 가려 거의 안 보였다 → 입자 크기 ×2.2 · 양 ×1.6 (keep = 이미 몸 크기로 잡은 것)
local SIZE_K, RATE_K = 2.2, 1.6
local function stream(list, spec, off: Vector3)
	local s = table.clone(spec)
	s.dur = FOREVER
	if not s.keep then
		if type(s.size) == "number" then
			s.size *= SIZE_K
		elseif type(s.size) == "table" then
			local t = {}
			for i, v in s.size do
				t[i] = v * SIZE_K
			end
			s.size = t
		end
		if s.box then
			s.box = s.box * 1.25 -- 몸 겉으로 조금 더 나오게(몸에 묻히지 않게)
		end
	end
	s.rate = (s.rate or 1) * RATE_K
	local h, e = Kit.emit(CFrame.new(), s)
	if h then
		table.insert(list, { h = h, e = e, off = off })
	end
end

local function boxFor(b, kx: number, ky: number): Vector3
	return V3(b.w * kx, b.h * ky, b.w * kx)
end

-- 상태 하나 켜기 → 끌 때 부를 함수
local MAKE = {}

MAKE.burn = function(b, fx)
	local c = COL.burn
	stream(fx.parts, { tex = "sv_lick", rate = 9 * b.s, box = boxFor(b, 0.6, 0.55), life = { 0.35, 0.55 }, size = { 1.3 * b.s, 0.9 * b.s }, color = { Kit.hot(c, 0.5), c, Color3.fromRGB(200, 50, 20) }, bright = 2.2, le = 0.6, speed = { 2, 4 }, spread = 12, rot = { -12, 12 }, z = 0.4 }, V3(0, -b.h * 0.1, 0))
	stream(fx.parts, { tex = "flame", rate = 6 * b.s, box = boxFor(b, 0.5, 0.3), life = { 0.3, 0.45 }, size = { 0.9 * b.s, 0.5 * b.s }, color = c, bright = 2.4, le = 0.4, speed = { 3, 5 }, spread = 8, fps = 26, z = 0.3 }, V3(0, -b.h * 0.25, 0))
	stream(fx.parts, { tex = "spark", rate = 14 * b.s, box = boxFor(b, 0.6, 0.6), life = { 0.4, 0.8 }, size = { 0.22, 0 }, color = { Kit.hot(c, 0.6), c }, bright = 2.6, le = 1, speed = { 3, 7 }, spread = 25, acc = V3(0, 4, 0), drag = 1, orient = "VelocityParallel", squash = { 1.8, 1 } }, V3())
	stream(fx.parts, { tex = "smoke_a", rate = 2.5 * b.s, box = boxFor(b, 0.4, 0.2), life = { 0.8, 1.2 }, size = { 1.2 * b.s, 2.6 * b.s }, color = Color3.fromRGB(46, 38, 34), li = 0.3, transp = { 0.55, 0.7, 1 }, speed = { 2, 3.5 }, spread = 10, rotSpeed = { -40, 40 }, z = -1, flip = "Random" }, V3(0, b.h * 0.35, 0))
	fx.light = { color = c, range = 8 * b.s, bright = 1.6, flicker = true }
end

MAKE.poison = function(b, fx)
	local c = COL.poison
	stream(fx.parts, { tex = "bubble", rate = 7 * b.s, box = boxFor(b, 0.7, 0.7), life = { 0.6, 1.0 }, size = { 0.2 * b.s, 0.45 * b.s, 0.55 * b.s, 0 }, color = Kit.hot(c, 0.25), bright = 1.6, le = 0.3, speed = { 1.2, 2.6 }, spread = 14, rot = { 0, 0 } }, V3())
	stream(fx.parts, { tex = "smoke_b", rate = 2.2 * b.s, box = boxFor(b, 0.6, 0.6), life = { 0.9, 1.4 }, size = { 1.4 * b.s, 2.6 * b.s }, color = Color3.fromRGB(70, 120, 50), li = 0.25, transp = { 0.68, 0.78, 1 }, speed = { 0.4, 1.2 }, rotSpeed = { -30, 30 }, z = -1, flip = "Random" }, V3())
	stream(fx.parts, { tex = "svd_dot", rate = 6 * b.s, box = boxFor(b, 0.55, 0.4), life = { 0.5, 0.8 }, size = { 0.26, 0.14 }, color = c, bright = 1.8, le = 0.7, speed = { 0, 0.6 }, acc = V3(0, -16, 0), orient = "VelocityParallel", squash = { 1.6, 1.2 } }, V3())
	stream(fx.parts, { tex = "svd_motes", rate = 1.2 * b.s, box = boxFor(b, 0.6, 0.6), life = { 0.7, 1.0 }, size = { 1.6 * b.s, 2.2 * b.s }, color = Kit.hot(c, 0.4), bright = 1.6, le = 0.8, transp = { 0.2, 1 } }, V3())
	fx.floor = { tex = "splat", every = 1.4, size = 2.4, color = Kit.dark(c, 0.7), life = 2.2, li = 0.3, t0 = 0.45, flipT = 0.25 }
	fx.tint = { color = c, t = 0.86 }
end

MAKE.bleed = function(b, fx)
	local c = COL.bleed
	stream(fx.parts, { tex = "svd_dot", rate = 16 * b.s, box = boxFor(b, 0.6, 0.5), life = { 0.45, 0.7 }, size = { 0.42, 0.26 }, color = { Color3.fromRGB(220, 40, 40), Color3.fromRGB(120, 10, 20) }, bright = 1.5, le = 0.35, speed = { 0.5, 2 }, spread = 60, acc = V3(0, -34, 0), orient = "VelocityParallel", squash = { 1.8, 1.3 } }, V3(0, b.h * 0.1, 0))
	stream(fx.parts, { tex = "splat", rate = 1.6 * b.s, box = boxFor(b, 0.5, 0.4), life = { 0.3, 0.4 }, size = { 0.9 * b.s, 1.4 * b.s }, color = c, bright = 1.2, le = 0.2, li = 0.3 }, V3(0, b.h * 0.1, 0))
	stream(fx.parts, { tex = "smoke_b", rate = 1.2 * b.s, box = boxFor(b, 0.5, 0.5), life = { 0.7, 1.0 }, size = { 1.0 * b.s, 2.0 * b.s }, color = Color3.fromRGB(90, 10, 16), li = 0.3, transp = { 0.75, 0.82, 1 }, speed = { 0.2, 0.8 }, z = -1, flip = "Random" }, V3())
	stream(fx.parts, { tex = "ig_hit_blood", rate = 1.1 * b.s, box = boxFor(b, 0.5, 0.5), life = { 0.25, 0.35 }, size = { 1.2 * b.s, 1.8 * b.s }, color = Color3.fromRGB(200, 30, 40), bright = 1.6, le = 0.3 }, V3(0, b.h * 0.1, 0)) -- 상처가 터지듯 잠깐씩
	fx.floor = { tex = "splat", every = 0.7, size = 2.2, color = Color3.fromRGB(120, 12, 22), life = 2.6, li = 0.5, t0 = 0.2, flipT = 0.2, scatter = 0.6 }
	fx.tint = { color = Color3.fromRGB(200, 30, 40), t = 0.88 }
end

MAKE.freeze = function(b, fx)
	local c = COL.freeze
	-- 얼음 결정 메시(발밑·몸에 박힌 수정 여러 개)
	local n = math.clamp(math.floor(4 + b.s * 2), 4, 9)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local rr = b.w * rng:NextNumber(0.35, 0.6)
		local off = V3(math.cos(a) * rr, -b.h * 0.5 + rng:NextNumber(0, b.h * 0.45), math.sin(a) * rr)
		local lean = CFrame.Angles(math.rad(rng:NextNumber(-30, 30)), a, math.rad(rng:NextNumber(-35, 35)))
		local k = b.s * rng:NextNumber(0.55, 0.95)
		local m = Kit.mesh(Kit.pickSet and Kit.pickSet("shard") or ({ "shard_a", "shard_b", "shard_c" })[rng:NextInteger(1, 3)], CFrame.new(), V3(k * 0.7, k * 1.3, k * 0.7), WHITE, { origin = true })
		if m then
			m.Material = Enum.Material.Ice
			m.Transparency = 0.12
			m.Color = Kit.hot(c, 0.45)
			Kit.kill(m, FOREVER)
			table.insert(fx.meshes, { m = m, off = off, rot = lean, size = m.Size })
			m.Size = m.Size * 0.1
			Kit.tween(m, 0.18, { Size = m.Size * 10 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, i * 0.02)
		end
	end
	stream(fx.parts, { tex = "smoke_b", rate = 3 * b.s, box = boxFor(b, 0.7, 0.4), life = { 0.9, 1.4 }, size = { 1.4 * b.s, 2.4 * b.s }, color = Kit.hot(c, 0.5), li = 0.2, transp = { 0.7, 0.8, 1 }, speed = { 0.3, 0.8 }, acc = V3(0, -0.6, 0), rotSpeed = { -20, 20 }, z = -1, flip = "Random" }, V3(0, -b.h * 0.3, 0))
	stream(fx.parts, { tex = "twinkle", rate = 5 * b.s, box = boxFor(b, 0.8, 0.8), life = { 0.5, 0.9 }, size = { 0, 0.5, 0 }, color = WHITE, bright = 2.4, le = 0.9, rotSpeed = { -60, 60 } }, V3())
	stream(fx.parts, { tex = "svd_glint_b", rate = 2 * b.s, box = boxFor(b, 0.7, 0.8), life = { 0.25, 0.4 }, size = { 0, 0.9, 0 }, color = Kit.hot(c, 0.6), bright = 2.6, le = 1 }, V3())
	fx.floor = { tex = "frost", every = 1.6, size = 3.4, color = Kit.hot(c, 0.3), life = 2.0, t0 = 0.3, bright = 1.4 }
	fx.tint = { color = c, t = 0.6 }
end

MAKE.stun = function(b, fx)
	local c = COL.stun
	fx.orbit = { tex = "star5", n = 3, r = 0.9 * math.max(1, b.s * 0.7), y = b.h * 0.5 + 0.7, speed = 4.2, size = 0.7 * math.max(1, b.s * 0.6), color = c }
	stream(fx.parts, { tex = "twinkle", rate = 6, box = V3(1.6, 0.3, 1.6) * math.max(1, b.s * 0.6), life = { 0.3, 0.5 }, size = { 0, 0.4, 0 }, color = Kit.hot(c, 0.4), bright = 2.4, le = 0.9 }, V3(0, b.h * 0.5 + 0.7, 0))
	fx.floor = { tex = "svd_ring_soft", every = 0.5, size = 2.2 * math.max(1, b.s * 0.6), color = c, life = 0.5, t0 = 0.35, bright = 1.8, air = b.h * 0.5 + 0.55, from = 0.7, grow = 1.1 }
end

MAKE.slow = function(b, fx)
	local c = COL.slow
	stream(fx.parts, { tex = "svd_ring_soft", keep = true, rate = 1.6, box = V3(0.2, 0.1, 0.2), life = { 0.9, 1.1 }, size = { b.w * 1.4, b.w * 2.6 }, color = c, bright = 1.8, le = 0.6, transp = { 0.2, 1 }, speed = { 0.6, 0.6 }, spread = 0, orient = "VelocityPerpendicular" }, V3(0, -b.h * 0.48, 0))
	stream(fx.parts, { tex = "sv_wisp", rate = 4 * b.s, box = boxFor(b, 0.6, 0.6), life = { 0.5, 0.8 }, size = { 0.8 * b.s, 0.4 * b.s }, color = Kit.hot(c, 0.2), bright = 1.6, le = 0.5, speed = { 1, 2 }, dir = "Bottom", spread = 10 }, V3())
	stream(fx.parts, { tex = "svd_dot", rate = 5 * b.s, box = boxFor(b, 0.7, 0.7), life = { 0.6, 1 }, size = { 0.18, 0 }, color = c, bright = 2, le = 0.8, speed = { 0.3, 0.8 }, acc = V3(0, -2, 0) }, V3())
end

MAKE.fear = function(b, fx)
	local c = COL.fear
	stream(fx.parts, { tex = "sv_wisp", rate = 6, box = V3(b.w * 0.6, 0.4, b.w * 0.6), life = { 0.6, 0.9 }, size = { 1.1 * b.s, 0.6 * b.s }, color = { Kit.hot(c, 0.3), Kit.dark(c, 0.5) }, bright = 1.8, le = 0.5, speed = { 2, 3.5 }, spread = 14 }, V3(0, b.h * 0.5, 0))
	stream(fx.parts, { tex = "smoke_a", rate = 2.4 * b.s, box = boxFor(b, 0.6, 0.6), life = { 0.8, 1.1 }, size = { 1.3 * b.s, 2.4 * b.s }, color = BLACK, li = 0.1, transp = { 0.55, 0.7, 1 }, speed = { 0.5, 1.5 }, z = -1, flip = "Random" }, V3())
	stream(fx.parts, { tex = "runes", rate = 2.5, box = V3(b.w, 0.4, b.w), life = { 0.7, 1.0 }, size = { 0.7, 0.9, 0 }, color = Kit.hot(c, 0.3), bright = 2, le = 0.6, speed = { 1, 2 }, spread = 10, transp = { 0, 0, 1 } }, V3(0, b.h * 0.4, 0))
	fx.tint = { color = c, t = 0.82 }
end

MAKE.charm = function(b, fx)
	local c = COL.charm
	stream(fx.parts, { tex = "twinkle", rate = 7, box = boxFor(b, 0.8, 0.6), life = { 0.5, 0.9 }, size = { 0, 0.55, 0 }, color = Kit.hot(c, 0.4), bright = 2.4, le = 0.9, speed = { 1, 2.5 }, spread = 20 }, V3(0, b.h * 0.2, 0))
	stream(fx.parts, { tex = "svd_glow", rate = 3, box = boxFor(b, 0.5, 0.5), life = { 0.6, 1 }, size = { 0.5, 0.9, 0 }, color = c, bright = 2, le = 0.8, speed = { 1, 2 } }, V3(0, b.h * 0.3, 0))
	fx.floor = { tex = "circle_rune", every = 0.9, size = 3.2 * math.max(1, b.s * 0.7), color = c, life = 1.0, t0 = 0.45, bright = 1.6, spin = 60 }
	fx.tint = { color = c, t = 0.85 }
end

MAKE.root = function(b, fx)
	local c = COL.root
	-- 발목을 감는 가시 덩굴(어두운 초록 가시 메시가 발 둘레에서 솟음)
	local n = math.clamp(math.floor(5 + b.s * 2), 5, 10)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local rr = b.w * rng:NextNumber(0.3, 0.55)
		local off = V3(math.cos(a) * rr, -b.h * 0.5, math.sin(a) * rr)
		local lean = CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(18, 38)) * -1)
		local k = b.s * rng:NextNumber(0.35, 0.6)
		local m = Kit.mesh(({ "spike_burst_a", "shard_a", "shard_b" })[rng:NextInteger(1, 3)], CFrame.new(), V3(k * 0.5, k * 1.4, k * 0.5), Color3.fromRGB(58, 84, 38), { origin = true })
		if m then
			m.Material = Enum.Material.Grass
			m.Transparency = 0
			Kit.kill(m, FOREVER)
			table.insert(fx.meshes, { m = m, off = off, rot = lean, size = m.Size })
			m.Size = m.Size * 0.1
			Kit.tween(m, 0.22, { Size = m.Size * 10 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, i * 0.025)
		end
	end
	stream(fx.parts, { tex = "svd_motes", rate = 2, box = V3(b.w, 0.3, b.w), life = { 0.6, 0.9 }, size = { 1.4, 2 }, color = c, bright = 1.8, le = 0.8, transp = { 0.2, 1 }, speed = { 1, 1.6 }, spread = 10 }, V3(0, -b.h * 0.45, 0))
	stream(fx.parts, { tex = "runes", rate = 3, box = V3(b.w * 1.1, 0.2, b.w * 1.1), life = { 0.6, 0.9 }, size = { 0.6, 0.8, 0 }, color = Kit.hot(c, 0.3), bright = 2, le = 0.6, speed = { 0.6, 1.2 }, spread = 6, transp = { 0, 0, 1 } }, V3(0, -b.h * 0.45, 0))
	fx.floor = { tex = "crack", every = 1.2, size = 3.6 * math.max(1, b.s * 0.7), color = Kit.dark(c, 0.6), life = 1.6, t0 = 0.3, li = 0.4 }
end

MAKE.taunt = function(b, fx)
	local c = COL.taunt
	stream(fx.parts, { tex = "burst_star", rate = 1.4, box = V3(0.2, 0.2, 0.2), life = { 0.35, 0.45 }, size = { 0.8, 1.4 }, color = c, bright = 2.4, le = 0.8, transp = { 0, 1 } }, V3(0, b.h * 0.5 + 1, 0))
	stream(fx.parts, { tex = "spark", rate = 6, box = boxFor(b, 0.5, 0.2), life = { 0.3, 0.5 }, size = { 0.2, 0 }, color = c, bright = 2.4, le = 1, speed = { 3, 5 }, spread = 30, orient = "VelocityParallel", squash = { 1.6, 1 } }, V3(0, b.h * 0.5, 0))
end

---------------------------------------------------------------- 켜고 끄기
local function body(model: Model, root: BasePart)
	local ok, size = pcall(model.GetExtentsSize, model)
	if not ok then
		size = V3(4, 5, 2)
	end
	local h = math.clamp(size.Y, 2, 30)
	local w = math.clamp(math.max(size.X, size.Z) * 0.75, 1.4, 22)
	return { w = w, h = h, s = math.clamp(h / 5, 0.6, 4), root = root }
end

local function start(rec, kind: string)
	local mk = MAKE[kind]
	if not mk then
		return nil
	end
	local fx = { kind = kind, parts = {}, meshes = {}, t = 0, nextFloor = 0 }
	mk(rec.b, fx)
	if fx.light then
		local l = Instance.new("PointLight")
		l.Color = fx.light.color
		l.Range = fx.light.range
		l.Brightness = fx.light.bright
		l.Shadows = false
		l.Parent = rec.root
		fx.lightInst = l
	end
	if fx.tint then
		local hl = Instance.new("Highlight")
		hl.FillColor = fx.tint.color
		hl.FillTransparency = fx.tint.t
		hl.OutlineTransparency = 1
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Adornee = rec.model
		hl.Parent = Kit.folder()
		fx.hl = hl
	end
	if fx.orbit then
		local o = fx.orbit
		fx.orbitParts = {}
		local Assets = require(game:GetService("ReplicatedStorage").Shared.Config.VfxAssets)
		local a = Assets.tex[o.tex]
		for _ = 1, o.n do -- 머리 위를 도는 별(빛나는 그림 한 장 — 카메라를 늘 봄)
			local p = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = CFrame.new(rec.root.Position) })
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromScale(o.size, o.size)
			bb.LightInfluence = 0
			bb.Brightness = 2.6
			bb.Parent = p
			local img = Instance.new("ImageLabel")
			img.BackgroundTransparency = 1
			img.Size = UDim2.fromScale(1, 1)
			img.Image = a and a.id or ""
			img.ImageColor3 = Kit.tone(o.color)
			img.Parent = bb
			table.insert(fx.orbitParts, p)
		end
	end
	return fx
end

local function stop(fx)
	for _, x in fx.parts do
		if x.e then
			x.e.Enabled = false
		end
		Kit.kill(x.h, 1.5)
	end
	for _, m in fx.meshes do -- 얼음이 깨지며 사라짐
		local p = m.m
		if p.Parent then
			Kit.tween(p, 0.25, { Transparency = 1, Size = p.Size * 1.15 })
			Kit.kill(p, 0.3)
			Kit.emit(p.Position, { tex = "twinkle", n = 2, life = { 0.3, 0.5 }, size = { 0, 0.5, 0 }, color = WHITE, bright = 2.4, le = 0.9, speed = { 3, 6 } })
		end
	end
	for _, p in fx.orbitParts or {} do
		p:Destroy()
	end
	if fx.lightInst then
		fx.lightInst:Destroy()
	end
	if fx.hl then
		fx.hl:Destroy()
	end
end

local function parse(key: string)
	local set = {}
	for part in string.gmatch(key or "", "[^,]+") do
		local k = string.match(part, "^(%a+)")
		if k then
			set[k] = true
		end
	end
	return set
end

local function refresh(model: Model)
	local rec = tracked[model]
	local set = parse(model:GetAttribute("Status") or "")
	if not rec then
		if not next(set) then
			return
		end
		local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
		if not (root and root:IsA("BasePart")) then
			return
		end
		rec = { model = model, root = root, b = body(model, root), fx = {} }
		tracked[model] = rec
	end
	for kind, fx in rec.fx do
		if not set[kind] then
			stop(fx)
			rec.fx[kind] = nil
		end
	end
	if Settings.get("lowFx") then
		return
	end
	for kind in set do
		if not rec.fx[kind] then
			rec.fx[kind] = start(rec, kind)
		end
	end
end

local function untrack(model: Model)
	local rec = tracked[model]
	if rec then
		for _, fx in rec.fx do
			stop(fx)
		end
		tracked[model] = nil
	end
end

local hooked = {}
local function hook(model: Instance)
	if hooked[model] or not model:IsA("Model") then
		return
	end
	hooked[model] = true
	model:GetAttributeChangedSignal("Status"):Connect(function()
		refresh(model)
	end)
	model.AncestryChanged:Connect(function(_, parent)
		if not parent then
			untrack(model)
			hooked[model] = nil
		end
	end)
	refresh(model)
end

local function step(dt: number)
	for model, rec in tracked do
		local root = rec.root
		if not root.Parent or not model.Parent then
			untrack(model)
			continue
		end
		local cf = root.CFrame
		local pos = cf.Position
		for kind, fx in rec.fx do
			fx.t += dt
			for _, x in fx.parts do
				if x.h.Parent then
					x.h.CFrame = CFrame.new(pos + x.off)
				end
			end
			for _, m in fx.meshes do
				if m.m.Parent then
					m.m.CFrame = CFrame.new(pos + m.off) * m.rot
				end
			end
			if fx.orbitParts then
				local o = fx.orbit
				local n = #fx.orbitParts
				for i, p in fx.orbitParts do
					local a = fx.t * o.speed + (i / n) * math.pi * 2
					p.CFrame = CFrame.new(pos + V3(math.cos(a) * o.r, o.y + math.sin(fx.t * 6 + i) * 0.12, math.sin(a) * o.r))
					local img = p:FindFirstChildOfClass("BillboardGui")
					img = img and img:FindFirstChildOfClass("ImageLabel")
					if img then
						img.Rotation = fx.t * 140 + i * 40
					end
				end
			end
			if fx.lightInst and fx.light.flicker then
				fx.lightInst.Brightness = fx.light.bright * (0.75 + 0.25 * math.noise(fx.t * 6, 0.3))
			end
			local fl = fx.floor
			if fl and fx.t >= fx.nextFloor then
				fx.nextFloor = fx.t + fl.every
				local at
				if fl.air then
					at = pos + V3(0, fl.air, 0)
					Kit.plane(fl.tex, CFrame.new(at), fl.size, fl.color, { life = fl.life, fadeIn = 0.08, fadeOut = fl.life * 0.6, t0 = fl.t0, bright = fl.bright or 1.4, from = fl.from, grow = fl.grow, spin = fl.spin, double = true })
				else
					local g = Kit.ground(pos, rec.b.h + 4)
					if g then
						if fl.scatter then
							g += V3(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * rec.b.w * fl.scatter
						end
						Kit.floor(fl.tex, g, fl.size * math.max(0.8, rec.b.s * 0.8), fl.color, { life = fl.life, fadeIn = 0.15, fadeOut = fl.life * 0.6, t0 = fl.t0, bright = fl.bright or 1.2, li = fl.li, flipT = fl.flipT, spin = fl.spin, z = 0.5 })
					end
				end
			end
		end
	end
end

---------------------------------------------------------------- 몬스터 기 모으기(서버 t="charge")
function StatusFx.charge(model: Instance, hold: number, color: Color3, s: number?)
	if typeof(model) ~= "Instance" or not model:IsA("Model") or Settings.get("lowFx") then
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	if not (root and root:IsA("BasePart")) or Kit.lod(root.Position) == 0 then
		return
	end
	s = math.clamp(s or 1, 0.6, 4)
	local pos = root.Position
	local hot = Kit.hot(color, 0.5)
	-- 둘레에서 몸으로 빨려 드는 빛 티끌 · 바늘
	Kit.emit(pos, { tex = "svd_dot", rate = 30 * s, dur = hold * 0.9, box = V3(1, 1, 1) * s * 5, shape = "Sphere", inout = "Inward", life = { 0.3, 0.45 }, size = { 0.1, 0.32 }, color = { color, hot }, bright = 2.6, le = 1, speed = { 9 * s, 14 * s } })
	Kit.emit(pos, { tex = "svd_needle", rate = 10 * s, dur = hold * 0.85, box = V3(1, 1, 1) * s * 4, shape = "Sphere", inout = "Inward", life = { 0.25, 0.35 }, size = { 0.5 * s, 0.2 }, color = hot, bright = 2.4, le = 1, speed = { 10 * s, 16 * s }, orient = "VelocityParallel", squash = { 2.4, 1 } })
	-- 조여 드는 고리 + 커지는 빛
	Kit.board("svd_ring_soft", pos, 6 * s, color, { life = hold, from = 1, grow = 0.2, ease = "lin", bright = 2, t0 = 0.3, double = true })
	Kit.board("glow", pos, 3.2 * s, hot, { life = hold + 0.12, from = 0.2, grow = 1, ease = "lin", bright = 2.6, t0 = 0.25, fadeOut = 0.12, double = true })
	local l = Kit.flash(pos, color, 10 * s, hold + 0.1, 0.2)
	if l then
		Kit.tween(l, hold, { Brightness = 2.2 }, Enum.EasingStyle.Linear)
	end
	Kit.after(hold, function() -- 터지기 직전 번쩍
		if root.Parent then
			Kit.board("burst_star", root.Position, 3.4 * s, hot, { life = 0.14, fadeOut = 0.1, bright = 2.8, double = true })
		end
	end)
end

function StatusFx.start()
	local function watchFolder(f: Instance)
		for _, m in f:GetChildren() do
			hook(m)
		end
		f.ChildAdded:Connect(hook)
	end
	local mons = Workspace:FindFirstChild("Monsters")
	if mons then
		watchFolder(mons)
	end
	Workspace.ChildAdded:Connect(function(c)
		if c.Name == "Monsters" then
			watchFolder(c)
		end
	end)
	local function watchPlayer(pl: Player)
		if pl.Character then
			hook(pl.Character)
		end
		pl.CharacterAdded:Connect(hook)
	end
	for _, pl in Players:GetPlayers() do
		watchPlayer(pl)
	end
	Players.PlayerAdded:Connect(watchPlayer)
	RunService.RenderStepped:Connect(step)
end

-- 시험용: 아무 모델에나 상태를 강제로 붙였다 떼기(개발)
function StatusFx.test(model: Model, key: string)
	model:SetAttribute("Status", key)
	hook(model)
	refresh(model)
end

return StatusFx
