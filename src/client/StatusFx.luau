-- 몸에 붙는 상태 이상 표시 + 몬스터 기 모으기 — 2판(12-18 밤, 사용자 「한 겹으로 유치하고 장난감 같고 촌스러울 것 같으면 제대로 해 · 1차니까 봐준다 이후에는 없다」)
--   몬스터: 모델 속성 Status(서버 MonsterService.syncStatus) · 플레이어: 캐릭터 속성 Status(서버 CombatService) — "stun,poison:3"
--   VFX_GUIDE ★ 기준을 그대로 따른다:
--     · 질감 층(메시 한 겹 금지): 얼음 결정·가시 덩굴·불꽃 혀는 층마다 한 부품(네온 속 빛 + 재질 몸 + ForceField 결 두 겹)
--     · 겹 빛줄기(입자 한 장 줄기 금지): 핏방울·독 방울·불티·기운 줄기는 VfxStreak(번짐 + 본색 몸 + 흰 심지 + 꼬리 가루)
--     · 디테일 층: 시차를 둔 반짝(glints)·번쩍 점(pin)·가는 고리(ring)·바늘(needles)·조각(chips)을 박자에 맞춰
--     · 바닥 장: 바닥 자국은 판 한 장이 아니라 그늘 + 번짐 + 무늬 + 테두리 고리 두 장(반대로 돎)
--   상태(10): 화상 · 독 · 출혈 · 빙결 · 기절 · 둔화 · 공포 · 매혹 · 속박 · 도발
--   charge(model, hold, color, s): 몬스터가 오래 모으는 공격 — 빨려 드는 겹 줄기 + 조여 드는 고리 세 장 + 커지는 심지 + 발밑 고리 + 터지는 순간 번쩍
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.VfxKit)
local Settings = require(script.Parent.Settings)
local Skin = require(script.Parent.VfxSkin)
local St = require(script.Parent.VfxStreak)
local Detail = require(script.Parent.VfxDetail)
local Layers = require(script.Parent.VfxLayers)
local Assets = require(ReplicatedStorage.Shared.Config.VfxAssets)

local StatusFx = {}
local V3 = Vector3.new
local rng = Kit.rng
local FOREVER = 3600
local M = Enum.Material
local rgb = Color3.fromRGB

-- 상태별 색 묶음(hot 심지 · main 본색 · deep 진한 색 · dark 그늘)
local PAL = {
	burn = Layers.PAL.ember,
	poison = Layers.PAL.venom,
	bleed = { hot = rgb(255, 150, 140), main = rgb(214, 28, 40), deep = rgb(130, 8, 20), dark = rgb(40, 4, 8) },
	freeze = Layers.PAL.frost,
	stun = { hot = rgb(255, 250, 220), main = rgb(255, 214, 110), deep = rgb(230, 150, 40), dark = rgb(60, 44, 20) },
	slow = { hot = rgb(220, 236, 255), main = rgb(110, 160, 255), deep = rgb(50, 80, 200), dark = rgb(16, 22, 48) },
	fear = { hot = rgb(214, 170, 255), main = rgb(140, 60, 230), deep = rgb(70, 20, 140), dark = rgb(12, 6, 22) },
	charm = { hot = rgb(255, 225, 240), main = rgb(255, 110, 190), deep = rgb(200, 40, 130), dark = rgb(50, 10, 34) },
	root = { hot = rgb(220, 255, 170), main = rgb(120, 190, 60), deep = rgb(50, 110, 30), dark = rgb(18, 30, 10) },
	taunt = { hot = rgb(255, 200, 160), main = rgb(255, 70, 40), deep = rgb(190, 20, 20), dark = rgb(40, 8, 8) },
}

local tracked = {} -- model → { model, root, b, fx = { [kind] = effect } }

---------------------------------------------------------------- 재료
-- 몸을 따라다니는 입자(꺼지면 남은 입자는 그대로 사라짐). off = 몸 가운데에서의 자리
local function stream(fx, spec, off: Vector3)
	local s = table.clone(spec)
	s.dur = FOREVER
	local h, e = Kit.emit(CFrame.new(), s)
	if h then
		table.insert(fx.parts, { h = h, e = e, off = off })
	end
end

-- 계속 나오는 겹 빛줄기: spawn(몸 가운데) → (자리, 속도)
local function streaks(fx, rate: number, spawn: (Vector3) -> (Vector3, Vector3), o)
	if not St.on() then
		return
	end
	local rec = fx.rec
	local oo = table.clone(o)
	oo.w = (oo.w or 0.22) * 1.7 -- 12-18 밤 2차 검수: 몸에서 8칸만 떨어져도 가는 줄기가 안 보였다
	local h = St.stream(rate, FOREVER, function()
		return spawn(rec.root.Position)
	end, oo)
	table.insert(fx.stops, h.stop)
end

-- 주기적으로 부르는 일(디테일 층 · 바닥 장 다시 깔기 · 상처 터짐 등): every 초마다 fn(몸 가운데)
local function every(fx, sec: number, fn: (Vector3) -> (), first: number?)
	table.insert(fx.ticks, { every = sec, next = first or 0, fn = fn })
end

-- 질감 층 메시(몸에 붙어 따라다님): 층마다 한 부품
local SKIN = {
	ice = {
		{ mat = M.Neon, c = "hot", w = 0.3, h = 0.74, t = 0.3 },
		{ mat = M.Ice, c = "main", w = 0.97, h = 0.98, t = 0.5 },
		{ mat = M.ForceField, c = "main", w = 1.0, h = 1.0, t = 0 },
		{ mat = M.ForceField, c = "hot", w = 1.08, h = 1.03, t = 0.3 },
	},
	-- 12-18 밤 3판(사용자 「기절 별·독 방울 같은 걸 그림 한 장으로 쓰지 말라 했지」): 블렌더 조각 star_puff · bubble_a/b
	star = {
		{ mat = M.Neon, c = "hot", w = 0.5, h = 0.5, t = 0.05 }, -- 속 심지(희게 타는 별)
		{ mat = M.Glass, c = "main", w = 0.92, h = 0.92, t = 0.15 }, -- 금 유리 몸(깎인 면마다 빛 다르게)
		{ mat = M.ForceField, c = "deep", w = 1.0, h = 1.0, t = 0 }, -- 결 무늬 겹
		{ mat = M.ForceField, c = "hot", w = 1.14, h = 1.14, t = 0.35 }, -- 바깥 빛 막
	},
	bubble = {
		{ mat = M.Neon, c = "hot", w = 0.32, h = 0.32, t = 0.55 }, -- 속 빛
		{ mat = M.Glass, c = "main", w = 0.96, h = 0.96, t = 0.45 }, -- 독물 막(유리)
		{ mat = M.ForceField, c = "main", w = 1.0, h = 1.0, t = 0 }, -- 막 결
		{ mat = M.ForceField, c = "hot", w = 1.07, h = 1.07, t = 0.45 }, -- 가장자리 반사
	},
	thorn = {
		{ mat = M.Neon, c = "main", w = 0.3, h = 0.7, t = 0.55 },
		{ mat = M.Slate, c = "dark", w = 0.95, h = 0.98, t = 0 },
		{ mat = M.ForceField, c = "deep", w = 1.06, h = 1.02, t = 0.25 },
	},
}
local function skinMesh(fx, kind: string, name: string, off: Vector3, rot: CFrame, wide: number, tall: number, P, delay: number)
	for _, L in SKIN[kind] do
		local col = P[L.c] or P.main
		local m = Kit.mesh(name, CFrame.new(), V3(wide * L.w, tall * L.h, wide * L.w), col, { origin = true })
		if m then
			m.Material = L.mat
			m.Transparency = L.t
			m.Color = Kit.tone(col)
			Kit.kill(m, FOREVER)
			local full = m.Size
			m.Size = full * 0.05
			Kit.tween(m, 0.22, { Size = full }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, delay)
			-- 메시 가운데가 아니라 밑동이 off 에 오게(키의 절반만큼 rot 의 위쪽으로 올림)
			table.insert(fx.meshes, { m = m, off = off, rot = rot, lift = full.Y * 0.5 })
		end
	end
end

-- 바닥 장(작게): 그늘 + 번짐 + 무늬 + 테두리 고리 두 장(반대로 돎) — life 초 동안, 주기적으로 다시 깔아 숨 쉬듯
local function floorField(g: Vector3, r: number, P, tex: string?, life: number, o)
	o = o or {}
	local D = r * 2
	local gy = g + V3(0, 0.08, 0)
	local fade = life * 0.45
	Kit.floor("glow", gy, D * 1.3, P.dark, { life = life, fadeIn = 0.25, fadeOut = fade, t0 = 0.45, li = 0.6, z = 0.3 })
	Kit.floor("glow", gy, D * 0.8, P.main, { life = life, fadeIn = 0.2, fadeOut = fade, t0 = 0.72, bright = 1.4, z = 0.5 })
	if tex then
		Kit.floor(tex, gy, D * (o.texK or 1), o.texColor or P.main, { life = life, fadeIn = 0.2, fadeOut = fade, t0 = o.texT or 0.35, bright = o.texBright or 1.3, li = o.texLi or 0, spin = o.spin, z = 1, flipT = o.flipT })
	end
	Kit.floor("ig_ring", gy, D, P.hot, { life = life, fadeIn = 0.15, fadeOut = fade, t0 = 0.35, bright = 2.2, z = 2, spin = o.ringSpin })
	Kit.floor("rc_ring_05", gy, D * 1.12, P.main, { life = life, fadeIn = 0.25, fadeOut = fade, t0 = 0.6, bright = 1.6, spin = (o.ringSpin or 20) * -0.7, z = 1.8 })
end

local function boxFor(b, kx: number, ky: number): Vector3
	return V3(b.w * kx, b.h * ky, b.w * kx)
end

-- 몸 둘레(원통 겉) 무작위 한 점 · 바깥 방향
-- 3D 독 방울 한 알(겹 4장): 몸 껍질에서 생겨 커지며 일렁이며 떠오르다 터짐(고리 + 튐 + 가루 + 번쩍)
local function bubble3d(at: Vector3, size: number, P, life: number, vel: Vector3)
	local name = if rng:NextNumber() < 0.5 then "bubble_a" else "bubble_b"
	local parts = {}
	for _, L in SKIN.bubble do
		local col = P[L.c] or P.main
		local m = Kit.mesh(name, CFrame.new(at), size * L.w, col)
		if m then
			m.Material = L.mat
			m.Transparency = L.t
			m.Color = Kit.tone(col)
			table.insert(parts, { m = m, full = m.Size, t = L.t })
		end
	end
	if #parts == 0 then
		return
	end
	local spin = CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
	local ph = rng:NextNumber(0, 6)
	Kit.run(life, function(a, t)
		local grow = math.min(1, a / 0.35)
		grow = 1 - (1 - grow) ^ 3
		local wob = 1 + math.sin(t * 13 + ph) * 0.06
		local pos = at + vel * t + V3(math.sin(t * 5 + ph) * 0.12, 0, math.cos(t * 4 + ph) * 0.12)
		local cf = CFrame.new(pos) * spin * CFrame.Angles(0, t * 1.5, 0)
		for _, x in parts do
			x.m.Size = V3(x.full.X * wob, x.full.Y / wob, x.full.Z * wob) * math.max(grow, 0.05)
			x.m.CFrame = cf
		end
	end, function()
		local pos = parts[1].m.Position
		for _, x in parts do
			x.m:Destroy()
		end
		Detail.ring(pos, nil, P, size * 1.6, { tex = "ig_ring", life = 0.18, color = P.hot, from = 0.5 })
		Kit.emit(pos, { tex = "splat", n = 1, life = 0.22, size = { size * 1.2, size * 2.2 }, color = P.main, bright = 1.6, le = 0.3, rot = { 0, 360 }, z = 1.5 })
		Kit.emit(pos, { tex = "svd_dot", n = 5, life = { 0.25, 0.45 }, size = { 0.12, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3, speed = { 3, 6 }, spread = 180, acc = V3(0, -14, 0), z = 2 })
		Detail.pin(pos, P, size * 0.9, { life = 0.04 })
	end)
end

local function shellPoint(c: Vector3, b, yk0: number, yk1: number, rk: number?): (Vector3, Vector3)
	local a = rng:NextNumber(0, math.pi * 2)
	local out = V3(math.cos(a), 0, math.sin(a))
	local p = c + out * b.w * 0.5 * (rk or 1) + V3(0, b.h * rng:NextNumber(yk0, yk1), 0)
	return p, out
end

---------------------------------------------------------------- 상태마다
local MAKE = {}

-- 화상: 질감 불꽃 혀(Skin.flicker 를 짧게 되풀이) + 불길 그림 + 핥는 불 + 불씨 + 그을음 + 겹 불티 줄기 + 반짝 + 흔들리는 빛 + 그을린 바닥
MAKE.burn = function(fx, b)
	local P = PAL.burn
	local rec = fx.rec
	every(fx, 0.42, function()
		local names = Assets.sets.flame
		local n = math.clamp(math.floor(1 + b.s), 1, 4)
		for i = 1, n do
			local a = rng:NextNumber(0, math.pi * 2)
			local off = V3(math.cos(a) * b.w * 0.3, -b.h * 0.15 + rng:NextNumber(-0.2, 0.35) * b.h, math.sin(a) * b.w * 0.3)
			local k = b.s * rng:NextNumber(0.5, 0.85)
			Kit.after((i - 1) * 0.08, function()
				if not rec.root.Parent then
					return
				end
				Skin.flicker("fire", names, function()
					return CFrame.new(rec.root.Position + off)
				end, V3(k * 0.7, k * 1.5, k * 0.7), { P.hot, P.main }, 0.5, 0.06, P, { origin = true }, i > 2)
			end)
		end
	end)
	stream(fx, { tex = "sv_flame", rate = 14 * b.s, box = boxFor(b, 0.75, 0.6), life = { 0.3, 0.5 }, size = { 1.6 * b.s, 2.6 * b.s, 0.9 * b.s }, color = { P.hot, P.main, P.deep }, le = 0.75, bright = 2.4, transp = { 0.2, 0.35, 1 }, speed = { 1, 3 }, spread = 20, acc = V3(0, 4, 0), rot = { -15, 15 }, fps = 34, z = 1 }, V3(0, -b.h * 0.05, 0))
	stream(fx, { tex = "sv_lick", rate = 6 * b.s, box = boxFor(b, 0.8, 0.5), life = { 0.35, 0.5 }, size = { 2.2 * b.s, 1.4 * b.s }, color = { P.hot, P.main, P.deep }, le = 0.6, bright = 2.2, speed = { 2, 4 }, spread = 15, rot = { -20, 20 }, z = 0.5 }, V3(0, -b.h * 0.15, 0))
	stream(fx, { tex = "svd_dot", rate = 30 * b.s, box = boxFor(b, 0.8, 0.8), life = { 0.5, 1.0 }, size = { 0.13, 0.1, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3.2, transp = { 0.1, 0.7, 0.1, 0.6, 0.2, 1 }, speed = { 2, 6 }, spread = 35, acc = V3(0, 5, 0), drag = 1.2, z = 2 }, V3())
	stream(fx, { tex = "smoke_a", rate = 4 * b.s, box = boxFor(b, 0.5, 0.2), life = { 0.9, 1.4 }, size = { 1.8 * b.s, 3.6 * b.s }, color = P.dark, li = 0.5, transp = { 0.6, 0.72, 1 }, speed = { 2, 4 }, spread = 20, acc = V3(0, 2, 0), rotSpeed = { -20, 20 }, z = -1 }, V3(0, b.h * 0.4, 0))
	streaks(fx, 7 * b.s, function(c)
		local p = shellPoint(c, b, -0.4, 0.3, 0.9)
		return p, V3(rng:NextNumber(-1, 1), rng:NextNumber(5, 9), rng:NextNumber(-1, 1))
	end, { P = P, w = 0.11, lenT = 0.06, minLen = 0.4, maxLen = 1.2, life = { 0.35, 0.6 }, acc = V3(0, 4, 0), drag = 1, dots = 10 })
	every(fx, 0.7, function(c)
		Detail.glints(c + V3(0, b.h * 0.2, 0), P, 2, b.w * 0.45, { dur = 0.3, size = 0.8 })
	end, 0.2)
	every(fx, 1.3, function(c)
		local g = Kit.ground(c, b.h + 4)
		if g then
			Kit.floor("blot", g, b.w * 1.8, P.dark, { life = 2.4, fadeIn = 0.2, fadeOut = 1.2, t0 = 0.35, li = 0.8, z = 0.2 })
			Kit.floor("glow", g + V3(0, 0.05, 0), b.w * 2.2, P.main, { life = 1.4, fadeIn = 0.2, fadeOut = 0.8, t0 = 0.7, bright = 1.6, z = 0.4 })
		end
	end)
	fx.light = { color = P.main, range = 9 * b.s, bright = 1.8, flicker = true }
end

-- 독: 방울(떠오르며 톡 터짐 — 가는 고리 + 튐) + 몸에서 흘러 떨어지는 겹 독 방울 + 옅은 독기 + 깜빡이는 티끌 + 독 웅덩이 바닥 장(거품) + 초록 물듦
MAKE.poison = function(fx, b)
	local P = PAL.poison
	every(fx, 0.16 / math.max(1, b.s * 0.7), function(c) -- 3D 방울(겹 4장) — 몸 껍질에서 부풀어 떠올라 터짐
		local p = shellPoint(c, b, -0.35, 0.4, 0.75)
		bubble3d(p, rng:NextNumber(0.32, 0.6) * math.max(1, b.s * 0.8), P, rng:NextNumber(0.6, 0.95), V3(0, rng:NextNumber(1.2, 2.4), 0))
	end)
	stream(fx, { tex = "glow", rate = 6 * b.s, box = boxFor(b, 0.7, 0.7), life = { 1.0, 1.5 }, size = { 2.2 * b.s, 4 * b.s }, color = P.deep, le = 0.25, bright = 1.4, transp = { 0.86, 0.78, 1 }, speed = { 0.3, 1 }, acc = V3(0, 0.6, 0), spread = 60, z = -0.5 }, V3())
	stream(fx, { tex = "svd_dot", rate = 22 * b.s, box = boxFor(b, 0.8, 0.8), life = { 0.6, 1.1 }, size = { 0.11, 0.08, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3, transp = { 0.1, 0.7, 0.1, 0.6, 0.2, 1 }, speed = { 0.4, 1.4 }, acc = V3(0, 1.4, 0), drag = 0.8, z = 1 }, V3())
	stream(fx, { tex = "svd_motes", rate = 1.4 * b.s, box = boxFor(b, 0.6, 0.6), life = { 0.6, 0.9 }, size = { 2.4 * b.s, 3.2 * b.s }, color = P.main, le = 0.6, bright = 2.2, transp = { 0.25, 1 }, z = 0 }, V3())
	streaks(fx, 6 * b.s, function(c)
		local p = shellPoint(c, b, -0.1, 0.35, 0.85)
		return p, V3(0, -rng:NextNumber(1, 3), 0)
	end, { P = P, w = 0.1, len = 0.5, life = { 0.5, 0.8 }, acc = V3(0, -26, 0), dots = 6, glow = 0.8 })
	every(fx, 0.55, function(c)
		local p = shellPoint(c, b, -0.2, 0.45, 1)
		Detail.ring(p, nil, P, 0.9 * b.s, { tex = "ig_ring", life = 0.2, color = P.hot, from = 0.4 })
		Kit.emit(p, { tex = "splat", n = 1, life = 0.25, size = { 0.6 * b.s, 1.2 * b.s }, color = P.main, bright = 1.6, le = 0.3 })
	end, 0.3)
	every(fx, 1.5, function(c)
		local g = Kit.ground(c, b.h + 4)
		if g then
			floorField(g, b.w * 0.85, P, "splat", 2.2, { flipT = 0.3, texT = 0.25, texColor = P.deep, texLi = 0.3, ringSpin = 25 })
			for _ = 1, 3 do -- 웅덩이에서 끓어오르는 방울
				local a = rng:NextNumber(0, math.pi * 2)
				local r = rng:NextNumber(0.1, 0.7) * b.w
				bubble3d(g + V3(math.cos(a) * r, 0.15, math.sin(a) * r), rng:NextNumber(0.25, 0.42), P, rng:NextNumber(0.45, 0.7), V3(0, 0.6, 0))
			end
		end
	end)
	fx.tint = { color = P.main, t = 0.84 }
end

-- 출혈: 겹 핏방울 줄기 + 서버 출혈 틱(0.5초) 박자로 상처가 터짐(피 튐 그림 두 장 + 바깥으로 튀는 겹 핏줄기 + 번쩍) + 바닥에 번지는 핏자국 + 붉은 물듦
MAKE.bleed = function(fx, b)
	local P = PAL.bleed
	streaks(fx, 12 * b.s, function(c)
		local p = shellPoint(c, b, -0.1, 0.3, 0.9)
		return p, V3(rng:NextNumber(-0.8, 0.8), -rng:NextNumber(0.5, 2), rng:NextNumber(-0.8, 0.8))
	end, { P = P, w = 0.14, len = 0.7, life = { 0.45, 0.75 }, acc = V3(0, -34, 0), dots = 5, glow = 0.9, dotAcc = V3(0, -8, 0) })
	stream(fx, { tex = "sv_wisp", rate = 5 * b.s, box = boxFor(b, 0.75, 0.7), life = { 0.5, 0.8 }, size = { 1.2 * b.s, 2 * b.s }, color = { P.main, P.deep }, le = 0.3, bright = 1.5, transp = { 0.45, 0.6, 1 }, speed = { 0.3, 1 }, acc = V3(0, -1, 0), fps = 16, z = 0.4 }, V3()) -- 몸에서 번지는 핏빛 기운
	stream(fx, { tex = "svd_dot", rate = 18 * b.s, box = boxFor(b, 0.7, 0.5), life = { 0.4, 0.65 }, size = { 0.34, 0.22 }, color = { P.main, P.deep }, le = 0.25, bright = 1.6, speed = { 0.5, 2 }, spread = 70, acc = V3(0, -36, 0), orient = "VelocityParallel", squash = { 1.8, 1.3 }, z = 1 }, V3(0, b.h * 0.1, 0)) -- 굵은 핏방울
	stream(fx, { tex = "glow", rate = 3 * b.s, box = boxFor(b, 0.6, 0.6), life = { 0.9, 1.3 }, size = { 1.8 * b.s, 3 * b.s }, color = P.deep, li = 0.3, le = 0.1, transp = { 0.86, 0.8, 1 }, speed = { 0.2, 0.6 }, z = -0.5 }, V3())
	every(fx, 0.5, function(c)
		local p, out = shellPoint(c, b, -0.05, 0.35, 0.95)
		Kit.emit(p, { tex = "ig_hit_blood", n = 1, life = 0.24, size = { 2.2 * b.s, 3.6 * b.s }, color = P.main, bright = 1.8, le = 0.3, rot = { 0, 360 }, z = 2 })
		Kit.emit(p, { tex = "splat", n = 1, life = 0.28, size = { 1.6 * b.s, 2.8 * b.s }, color = P.deep, bright = 1.4, le = 0.2, li = 0.3, z = 1.5 })
		if St.on() then
			St.burst(math.clamp(math.floor(3 + b.s * 2), 3, 8), function()
				return p, (out + V3(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0.2, 0.9), rng:NextNumber(-0.5, 0.5))).Unit * rng:NextNumber(6, 11)
			end, { P = P, w = 0.1, lenT = 0.05, minLen = 0.3, maxLen = 1.1, life = { 0.3, 0.5 }, acc = V3(0, -40, 0), drag = 1.5, dots = 6, glow = 0.7 })
		end
		Detail.pin(p, P, 0.9 * b.s, { life = 0.05 })
	end, 0.1)
	every(fx, 0.8, function(c)
		local g = Kit.ground(c, b.h + 4)
		if g then
			local at = g + V3(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * b.w * 0.6
			Kit.floor("splat", at, b.w * rng:NextNumber(0.9, 1.4), P.deep, { life = 3.2, fadeIn = 0.05, fadeOut = 1.6, t0 = 0.15, li = 0.6, flipT = 0.18, z = 0.6 })
			Kit.floor("blot", at, b.w * 1.2, P.dark, { life = 3.2, fadeIn = 0.2, fadeOut = 1.6, t0 = 0.4, li = 0.8, z = 0.4 })
		end
	end, 0.4)
	fx.tint = { color = P.main, t = 0.68 }
end

-- 빙결: 얼음 결정 질감 층(발밑 무더기 + 몸에 박힌 결정) + 얼음 표면 입자(반짝 두 종·옅은 빛 안개·서리 가루) + 서리 바닥 장 + 푸른 물듦 · 풀리면 깨져 흩어짐(조각·바늘·반짝·고리)
MAKE.freeze = function(fx, b)
	local P = PAL.freeze
	local n = math.clamp(math.floor(5 + b.s * 2.5), 5, 11)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local low = i <= math.ceil(n * 0.6)
		local rr = b.w * (if low then rng:NextNumber(0.3, 0.55) else rng:NextNumber(0.25, 0.4))
		local off = V3(math.cos(a) * rr, if low then -b.h * 0.5 else -b.h * 0.2 + rng:NextNumber(0, b.h * 0.45), math.sin(a) * rr)
		local lean = CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, -math.rad(rng:NextNumber(15, if low then 35 else 60)))
		local k = b.s * (if low then rng:NextNumber(0.6, 1.0) else rng:NextNumber(0.35, 0.6))
		skinMesh(fx, "ice", Assets.sets.shard[rng:NextInteger(1, 3)], off, lean, k * 0.75, k * 1.5, P, i * 0.02)
	end
	stream(fx, { tex = "svd_glint_a", rate = 22 * b.s, box = boxFor(b, 0.9, 0.9), life = { 0.12, 0.2 }, size = { 0, 0.9, 0.35, 0 }, color = { P.hot, P.main }, le = 0.45, bright = 3.2, rot = { 0, 90 }, z = 3 }, V3())
	stream(fx, { tex = "svd_glint_b", rate = 10 * b.s, box = boxFor(b, 0.9, 0.9), life = { 0.1, 0.16 }, size = { 0, 0.7, 0 }, color = P.hot, le = 0.45, bright = 3.2, rot = { 45, 45 }, z = 3 }, V3())
	stream(fx, { tex = "glow", rate = 10 * b.s, box = boxFor(b, 0.9, 0.5), life = { 0.8, 1.3 }, size = { 2.4 * b.s, 4.6 * b.s }, color = P.hot, le = 0.3, bright = 1.4, transp = { 0.85, 0.75, 1 }, speed = { 0.4, 1.2 }, acc = V3(0, -0.4, 0), spread = 60, z = -0.5 }, V3(0, -b.h * 0.3, 0))
	stream(fx, { tex = "svd_dot", rate = 34 * b.s, box = boxFor(b, 1, 1.2), life = { 0.7, 1.3 }, size = { 0.1, 0.08, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3.2, transp = { 0.1, 0.7, 0.1, 0.6, 0.2, 1 }, speed = { 0.2, 1 }, acc = V3(0, -1.2, 0), drag = 0.8, z = 1 }, V3())
	every(fx, 1.6, function(c)
		local g = Kit.ground(c, b.h + 4)
		if g then
			floorField(g, b.w * 0.95, P, "frost", 2.0, { texT = 0.25, texColor = P.hot, texBright = 1.5, ringSpin = 12 })
		end
	end)
	fx.tint = { color = P.main, t = 0.55 }
	fx.onStop = function(c)
		Detail.chips(c + V3(0, -b.h * 0.2, 0), nil, P, math.clamp(math.floor(5 + b.s * 3), 5, 12), { hot = 0.6, size = 0.5 * b.s })
		Detail.needles(c, nil, P, math.clamp(math.floor(6 + b.s * 3), 6, 14), { k = 0.8 })
		Detail.glints(c, P, 5, b.w * 0.5, { dur = 0.25 })
		Detail.ring(c + V3(0, -b.h * 0.45, 0), V3(0, 1, 0), P, b.w * 2.4, { tex = "ig_ring", color = P.hot })
	end
end

-- 기절: 머리 위를 도는 별 세 개(별마다 번짐 + 꼬리 반짝) + 반대로 도는 가는 고리 두 장 + 톡톡 켜지는 반짝 + 떠오르는 금가루
MAKE.stun = function(fx, b)
	local P = PAL.stun
	local k = math.max(1, b.s * 0.6)
	local y = b.h * 0.5 + 0.8
	fx.orbit = { mesh = "star_puff", n = 3, r = 1.15 * k, y = y, speed = 4.4, size = 0.95 * k, color = P.main, P = P } -- 3판: 그림 한 장 별 → 블렌더 깎은 별 겹 4장
	every(fx, 0.45, function(c)
		Kit.plane("ig_ring", CFrame.new(c + V3(0, y - 0.1, 0)), 2.9 * k, P.hot, { life = 0.5, from = 0.85, grow = 1.05, fadeIn = 0.05, fadeOut = 0.25, t0 = 0.25, bright = 2.2, spin = 160, double = true, z = 1 })
		Kit.plane("rc_ring_05", CFrame.new(c + V3(0, y - 0.15, 0)), 3.4 * k, P.main, { life = 0.5, fadeIn = 0.05, fadeOut = 0.25, t0 = 0.5, bright = 1.8, spin = -120, double = true, z = 0.8 })
	end)
	every(fx, 0.35, function(c)
		Detail.glints(c + V3(0, y, 0), P, 2, 0.9 * k, { dur = 0.2, size = 0.8 })
	end, 0.15)
	stream(fx, { tex = "glow", rate = 5, box = V3(0.4, 0.2, 0.4) * k, life = { 0.5, 0.8 }, size = { 2.6 * k, 3.6 * k }, color = P.main, le = 0.5, bright = 1.8, transp = { 0.75, 0.6, 1 }, z = -0.5 }, V3(0, y, 0)) -- 머리 위 금빛 번짐
	stream(fx, { tex = "sv_wisp", rate = 7, box = V3(1.6, 0.2, 1.6) * k, life = { 0.45, 0.7 }, size = { 1.0 * k, 1.6 * k }, color = { P.hot, P.main }, le = 0.5, bright = 2, transp = { 0.4, 0.55, 1 }, speed = { 0.3, 0.8 }, rotSpeed = { 200, 320 }, fps = 18, z = 0.6 }, V3(0, y, 0)) -- 어질어질 소용돌이
	local ang = 0
	streaks(fx, 9, function(c)
		ang += 1.1
		local out = V3(math.cos(ang), 0, math.sin(ang))
		return c + out * 1.2 * k + V3(0, y + rng:NextNumber(-0.2, 0.2), 0), V3(-out.Z, 0, out.X) * 7 * k
	end, { P = P, w = 0.1, lenT = 0.07, minLen = 0.5, maxLen = 1.3, life = { 0.3, 0.45 }, drag = 0.5, dots = 6 })
	fx.tint = { color = P.main, t = 0.86 }
	stream(fx, { tex = "svd_dot", rate = 14, box = V3(2.2, 0.3, 2.2) * k, life = { 0.5, 0.9 }, size = { 0.1, 0.08, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3.2, transp = { 0.1, 0.7, 0.1, 0.6, 0.2, 1 }, speed = { 0.4, 1.2 }, acc = V3(0, 1.5, 0), drag = 0.8, z = 1 }, V3(0, y, 0))
end

-- 둔화: 발밑에서 퍼지는 가는 고리(겹) + 다리를 타고 아래로 흐르는 겹 줄기 + 무겁게 가라앉는 빛 가루 + 깔린 푸른 안개 + 마법진 바닥 장
MAKE.slow = function(fx, b)
	local P = PAL.slow
	local feet = -b.h * 0.48
	every(fx, 0.55, function(c)
		local g = c + V3(0, feet + 0.1, 0)
		Detail.ring(g, V3(0, 1, 0), P, b.w * 2.6, { tex = "ig_ring", life = 0.7, from = 0.35, color = P.hot, t0 = 0.2 })
		Kit.floor("svd_ring_soft", g, b.w * 2.2, P.main, { life = 0.6, from = 0.4, grow = 1, fadeOut = 0.35, t0 = 0.4, bright = 1.8, z = 1 })
	end)
	streaks(fx, 9 * b.s, function(c)
		local p = shellPoint(c, b, -0.05, 0.25, 1.05)
		return p, V3(rng:NextNumber(-0.5, 0.5), -rng:NextNumber(4, 7), rng:NextNumber(-0.5, 0.5))
	end, { P = P, w = 0.1, lenT = 0.08, minLen = 0.5, maxLen = 1.3, life = { 0.3, 0.5 }, drag = 1, dots = 8, dotAcc = V3(0, -2, 0) })
	stream(fx, { tex = "svd_dot", rate = 20 * b.s, box = boxFor(b, 0.9, 0.8), life = { 0.6, 1.0 }, size = { 0.1, 0.08, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3, transp = { 0.1, 0.7, 0.1, 0.6, 0.2, 1 }, speed = { 0, 0.5 }, acc = V3(0, -3, 0), z = 1 }, V3())
	stream(fx, { tex = "glow", rate = 6 * b.s, box = V3(b.w * 1.2, 0.3, b.w * 1.2), life = { 0.9, 1.3 }, size = { 1.6 * b.s, 3 * b.s }, color = P.main, le = 0.3, bright = 1.3, transp = { 0.86, 0.78, 1 }, speed = { 0.2, 0.6 }, spread = 180, z = -0.5 }, V3(0, feet + 0.4, 0))
	every(fx, 1.6, function(c)
		local g = Kit.ground(c, b.h + 4)
		if g then
			floorField(g, b.w * 0.9, P, "circle_rune", 2.0, { texT = 0.55, spin = -30, ringSpin = 15 })
		end
	end)
end

-- 공포: 머리 위로 피어오르는 그림자 불 + 몸을 휘감는 검은 기운 + 위로 솟는 보라 겹 줄기 + 룬 + 반짝 + 어두운 바닥 장 + 보라 물듦
MAKE.fear = function(fx, b)
	local P = PAL.fear
	stream(fx, { tex = "sv_wisp", rate = 10 * b.s, box = V3(b.w * 0.7, 0.5, b.w * 0.7), life = { 0.6, 0.9 }, size = { 1.6 * b.s, 2.6 * b.s }, color = { P.main, P.deep }, le = 0.35, bright = 1.8, transp = { 0.35, 0.5, 1 }, speed = { 2, 3.5 }, acc = V3(0, 1.5, 0), rot = { -20, 20 }, fps = 18, z = 0.5 }, V3(0, b.h * 0.45, 0))
	stream(fx, { tex = "smoke_a", rate = 3.5 * b.s, box = boxFor(b, 0.7, 0.7), life = { 0.8, 1.2 }, size = { 1.6 * b.s, 3 * b.s }, color = P.dark, li = 0.3, transp = { 0.55, 0.7, 1 }, speed = { 0.5, 1.5 }, rotSpeed = { -30, 30 }, z = -1 }, V3())
	stream(fx, { tex = "runes", rate = 4, box = V3(b.w * 1.1, 0.6, b.w * 1.1), life = { 0.7, 1.0 }, size = { 0.8, 1.0, 0 }, color = P.hot, bright = 2, le = 0.6, speed = { 1, 2 }, spread = 10, transp = { 0, 0, 1 }, rot = { -10, 10 }, z = 1 }, V3(0, b.h * 0.35, 0))
	streaks(fx, 7 * b.s, function(c)
		local p = shellPoint(c, b, -0.3, 0.3, 0.9)
		return p, V3(rng:NextNumber(-0.6, 0.6), rng:NextNumber(5, 8), rng:NextNumber(-0.6, 0.6))
	end, { P = P, w = 0.11, lenT = 0.08, minLen = 0.5, maxLen = 1.5, life = { 0.35, 0.55 }, acc = V3(0, 3, 0), dots = 10 })
	every(fx, 0.6, function(c)
		Detail.glints(c + V3(0, b.h * 0.5, 0), P, 2, b.w * 0.5, { dur = 0.25, size = 0.8 })
	end)
	every(fx, 1.6, function(c)
		local g = Kit.ground(c, b.h + 4)
		if g then
			floorField(g, b.w * 0.9, P, "blot", 2.0, { texColor = P.dark, texT = 0.3, texLi = 0.8, ringSpin = -14 })
		end
	end)
	fx.tint = { color = P.deep, t = 0.78 }
end

-- 매혹: 몸을 감아 도는 분홍 겹 줄기(나선) + 반짝 + 빛 점 + 떠오르는 빛 가루 + 마법진 바닥 장 + 분홍 물듦
MAKE.charm = function(fx, b)
	local P = PAL.charm
	local ang = 0
	streaks(fx, 10 * b.s, function(c)
		ang += 0.9
		local out = V3(math.cos(ang), 0, math.sin(ang))
		local side = V3(-out.Z, 0, out.X)
		local p = c + out * b.w * 0.55 + V3(0, -b.h * 0.45 + rng:NextNumber(0, b.h * 0.3), 0)
		return p, (side * 6 + V3(0, 5, 0))
	end, { P = P, w = 0.1, lenT = 0.07, minLen = 0.5, maxLen = 1.4, life = { 0.4, 0.6 }, acc = V3(0, 2, 0), dots = 10 })
	stream(fx, { tex = "svd_glint_a", rate = 10 * b.s, box = boxFor(b, 0.9, 0.9), life = { 0.12, 0.2 }, size = { 0, 0.9, 0.35, 0 }, color = { P.hot, P.main }, le = 0.45, bright = 3.2, rot = { 0, 90 }, z = 3 }, V3())
	stream(fx, { tex = "svd_glow", rate = 6, box = boxFor(b, 0.7, 0.7), life = { 0.6, 1 }, size = { 1.0, 1.6, 0 }, color = P.main, bright = 2.2, le = 0.6, speed = { 1, 2 }, z = 1 }, V3(0, b.h * 0.3, 0))
	stream(fx, { tex = "sv_wisp", rate = 6 * b.s, box = V3(b.w * 0.8, 0.5, b.w * 0.8), life = { 0.6, 0.9 }, size = { 1.4 * b.s, 2.2 * b.s }, color = { P.hot, P.main }, le = 0.45, bright = 1.8, transp = { 0.35, 0.5, 1 }, speed = { 1.5, 3 }, acc = V3(0, 1.5, 0), fps = 18, z = 0.5 }, V3(0, b.h * 0.2, 0)) -- 피어오르는 분홍 기운
	every(fx, 0.5, function(c)
		Detail.glints(c + V3(0, b.h * 0.35, 0), P, 3, b.w * 0.5, { dur = 0.25, size = 1 })
	end, 0.2)
	stream(fx, { tex = "svd_dot", rate = 18 * b.s, box = boxFor(b, 0.9, 0.9), life = { 0.6, 1.0 }, size = { 0.1, 0.08, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3, transp = { 0.1, 0.7, 0.1, 0.6, 0.2, 1 }, speed = { 0.4, 1.2 }, acc = V3(0, 1.4, 0), z = 1 }, V3())
	every(fx, 1.4, function(c)
		local g = Kit.ground(c, b.h + 4)
		if g then
			floorField(g, b.w * 1.0, P, "circle_rune", 1.8, { texT = 0.4, spin = 40, ringSpin = -20 })
		end
	end)
	fx.tint = { color = P.main, t = 0.78 }
end

-- 속박: 발목을 감는 가시 덩굴 질감 층 + 땅에서 감아 오르는 초록 겹 줄기 + 룬 + 티끌 + 금 간 바닥 장 · 풀리면 부서진 조각
MAKE.root = function(fx, b)
	local P = PAL.root
	local n = math.clamp(math.floor(5 + b.s * 2), 5, 10)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local rr = b.w * rng:NextNumber(0.3, 0.55)
		local off = V3(math.cos(a) * rr, -b.h * 0.5, math.sin(a) * rr)
		local lean = CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(20, 40)))
		local k = b.s * rng:NextNumber(0.4, 0.65)
		skinMesh(fx, "thorn", Assets.sets.spike[rng:NextInteger(1, #Assets.sets.spike)], off, lean, k * 0.55, k * 1.3, P, i * 0.025)
	end
	local ang = 0
	streaks(fx, 8 * b.s, function(c)
		ang += 1.3
		local out = V3(math.cos(ang), 0, math.sin(ang))
		local side = V3(-out.Z, 0, out.X)
		return c + out * b.w * 0.5 + V3(0, -b.h * 0.48, 0), (side * 3 + V3(0, 4, 0))
	end, { P = P, w = 0.1, lenT = 0.1, minLen = 0.5, maxLen = 1.2, life = { 0.35, 0.5 }, dots = 8 })
	stream(fx, { tex = "runes", rate = 4, box = V3(b.w * 1.2, 0.2, b.w * 1.2), life = { 0.6, 0.9 }, size = { 0.7, 0.9, 0 }, color = P.hot, bright = 2, le = 0.6, speed = { 0.6, 1.2 }, spread = 6, transp = { 0, 0, 1 }, z = 1 }, V3(0, -b.h * 0.45, 0))
	stream(fx, { tex = "svd_dot", rate = 16 * b.s, box = V3(b.w * 1.2, 0.4, b.w * 1.2), life = { 0.6, 1.0 }, size = { 0.1, 0.08, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3, transp = { 0.1, 0.7, 0.1, 0.6, 0.2, 1 }, speed = { 0.4, 1.2 }, acc = V3(0, 1.6, 0), z = 1 }, V3(0, -b.h * 0.45, 0))
	every(fx, 1.5, function(c)
		local g = Kit.ground(c, b.h + 4)
		if g then
			floorField(g, b.w * 1.0, P, "crack", 2.0, { texColor = P.dark, texT = 0.2, texLi = 0.6, ringSpin = 10 })
		end
	end)
	fx.onStop = function(c)
		Detail.chips(c + V3(0, -b.h * 0.45, 0), nil, P, math.clamp(math.floor(4 + b.s * 2), 4, 9), { hot = 0.2, size = 0.4 * b.s })
	end
end

-- 도발: 머리 위 붉은 번쩍(맥박) + 가는 고리 퍼짐 + 튀는 겹 불티 + 붉은 기운
MAKE.taunt = function(fx, b)
	local P = PAL.taunt
	local y = b.h * 0.5 + 1
	local k = math.max(1, b.s * 0.6)
	every(fx, 0.6, function(c)
		local p = c + V3(0, y, 0)
		Detail.pin(p, P, 1.6 * k, { lines = true })
		Detail.ring(p, nil, P, 2.6 * k, { tex = "ig_ring", color = P.hot })
		if St.on() then
			St.burst(4, function()
				return p, V3(rng:NextNumber(-1, 1), rng:NextNumber(0.6, 1.2), rng:NextNumber(-1, 1)).Unit * rng:NextNumber(6, 10)
			end, { P = P, w = 0.1, lenT = 0.05, minLen = 0.4, maxLen = 1, life = { 0.25, 0.4 }, drag = 2, acc = V3(0, -10, 0), dots = 6 })
		end
	end)
	stream(fx, { tex = "glow", rate = 4, box = V3(0.6, 0.3, 0.6), life = { 0.5, 0.8 }, size = { 2.4 * k, 3.4 * k }, color = P.main, le = 0.4, bright = 1.8, transp = { 0.72, 0.62, 1 }, speed = { 0.5, 1 }, z = -0.5 }, V3(0, y, 0))
	stream(fx, { tex = "sv_flame", rate = 9 * b.s, box = boxFor(b, 0.7, 0.4), life = { 0.35, 0.55 }, size = { 1.0 * b.s, 1.8 * b.s }, color = { P.hot, P.main, P.deep }, le = 0.5, bright = 2, transp = { 0.4, 0.55, 1 }, speed = { 2, 3.5 }, acc = V3(0, 3, 0), fps = 24, z = 0.5 }, V3(0, -b.h * 0.2, 0)) -- 몸에서 끓어오르는 붉은 투기
	streaks(fx, 8 * b.s, function(c)
		local p = shellPoint(c, b, -0.45, 0.2, 0.9)
		return p, V3(rng:NextNumber(-0.5, 0.5), rng:NextNumber(6, 9), rng:NextNumber(-0.5, 0.5))
	end, { P = P, w = 0.1, lenT = 0.07, minLen = 0.5, maxLen = 1.4, life = { 0.3, 0.5 }, acc = V3(0, 4, 0), dots = 8 })
	every(fx, 1.4, function(c)
		local g = Kit.ground(c, b.h + 4)
		if g then
			floorField(g, b.w * 0.9, P, "crack", 1.6, { texColor = P.deep, texT = 0.35, ringSpin = 25 })
		end
	end)
	fx.tint = { color = P.main, t = 0.78 }
end

---------------------------------------------------------------- 켜고 끄기
local function body(model: Model)
	local ok, size = pcall(model.GetExtentsSize, model)
	if not ok then
		size = V3(4, 5, 2)
	end
	local h = math.clamp(size.Y, 2, 30)
	local w = math.clamp(math.max(size.X, size.Z) * 0.75, 1.4, 22)
	return { w = w, h = h, s = math.clamp(h / 5, 0.6, 4) }
end

local function start(rec, kind: string)
	local mk = MAKE[kind]
	if not mk then
		return nil
	end
	local fx = { kind = kind, rec = rec, parts = {}, meshes = {}, stops = {}, ticks = {}, t = 0 }
	mk(fx, rec.b)
	if fx.light then
		local l = Instance.new("PointLight")
		l.Color = Kit.tone(fx.light.color)
		l.Range = fx.light.range
		l.Brightness = fx.light.bright
		l.Shadows = false
		l.Parent = rec.root
		fx.lightInst = l
	end
	if fx.tint then
		local hl = Instance.new("Highlight")
		hl.FillColor = Kit.tone(fx.tint.color)
		hl.FillTransparency = fx.tint.t
		hl.OutlineColor = Kit.tone(fx.tint.color)
		hl.OutlineTransparency = 0.85
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Adornee = rec.model
		hl.Parent = Kit.folder()
		fx.hl = hl
	end
	if fx.orbit then
		local o = fx.orbit
		fx.orbitParts = {}
		local P = o.P
		for i = 1, o.n do -- 머리 위를 도는 별: 블렌더 깎은 별 겹 4장(심지·금 유리·결·빛 막) + 뒤 번짐 + 빛 꼬리(Trail) + 꼬리 가루
			local p = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = CFrame.new(rec.root.Position) })
			local bb = Instance.new("BillboardGui") -- 뒤 번짐(별 몸은 메시, 이건 빛만)
			bb.Size = UDim2.fromScale(o.size * 2.4, o.size * 2.4)
			bb.LightInfluence = 0
			bb.Brightness = 1.4
			bb.Parent = p
			local glow = Instance.new("ImageLabel")
			glow.BackgroundTransparency = 1
			glow.Size = UDim2.fromScale(1, 1)
			glow.Image = Assets.tex.glow and Assets.tex.glow.id or ""
			glow.ImageColor3 = Kit.tone(P.main)
			glow.ImageTransparency = 0.5
			glow.Parent = bb
			local layers = {}
			for _, L in SKIN.star do
				local col = P[L.c] or P.main
				local m = Kit.mesh(o.mesh, CFrame.new(), o.size * 0.55 * L.w, col)
				if m then
					m.Material = L.mat
					m.Transparency = L.t
					m.Color = Kit.tone(col)
					m.Parent = p
					table.insert(layers, m)
				end
			end
			p:SetAttribute("Phase", i * 1.3)
			fx.orbitMeshes = fx.orbitMeshes or {}
			fx.orbitMeshes[p] = layers
			local a0 = Instance.new("Attachment")
			a0.Position = V3(0, 0.16 * o.size, 0)
			a0.Parent = p
			local a1 = Instance.new("Attachment")
			a1.Position = V3(0, -0.16 * o.size, 0)
			a1.Parent = p
			local tr = Instance.new("Trail") -- 도는 길을 따라 남는 금빛 꼬리
			tr.Attachment0 = a0
			tr.Attachment1 = a1
			tr.Lifetime = 0.22
			tr.LightEmission = 0.8
			tr.LightInfluence = 0
			tr.Brightness = 2
			tr.FaceCamera = true
			tr.Color = ColorSequence.new(Kit.tone(P.hot), Kit.tone(P.deep))
			tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
			tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
			tr.Parent = p
			local at = Instance.new("Attachment")
			at.Parent = p
			local e = Instance.new("ParticleEmitter")
			e.Texture = Assets.tex.svd_dot and Assets.tex.svd_dot.id or ""
			e.Rate = 34
			e.Lifetime = NumberRange.new(0.25, 0.4)
			e.Size = NumberSequence.new(0.13, 0)
			e.Speed = NumberRange.new(0)
			e.LightEmission = 0.6
			e.LightInfluence = 0
			e.Brightness = 3
			e.Color = ColorSequence.new(Kit.tone(P.hot), Kit.tone(P.main))
			e.Parent = at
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
	for _, s in fx.stops do
		pcall(s)
	end
	if fx.onStop and fx.rec.root.Parent then
		pcall(fx.onStop, fx.rec.root.Position)
	end
	for _, m in fx.meshes do
		local p = m.m
		if p.Parent then
			Kit.tween(p, 0.22, { Transparency = 1, Size = p.Size * 1.12 })
			Kit.kill(p, 0.25)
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
		rec = { model = model, root = root, b = body(model), fx = {} }
		tracked[model] = rec
	end
	for kind, fx in rec.fx do
		if not set[kind] then
			stop(fx)
			rec.fx[kind] = nil
		end
	end
	if Settings.get("lowFx") or Kit.lod(rec.root.Position) == 0 then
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
		local pos = root.Position
		for _, fx in rec.fx do
			fx.t += dt
			for _, x in fx.parts do
				if x.h.Parent then
					x.h.CFrame = CFrame.new(pos + x.off)
				end
			end
			for _, m in fx.meshes do
				if m.m.Parent then
					local cf = CFrame.new(pos + m.off) * m.rot
					m.m.CFrame = cf * CFrame.new(0, m.lift, 0)
				end
			end
			if fx.orbitParts then
				local o = fx.orbit
				local n = #fx.orbitParts
				for i, p in fx.orbitParts do
					local a = fx.t * o.speed + (i / n) * math.pi * 2
					local at = pos + V3(math.cos(a) * o.r, o.y + math.sin(fx.t * 6 + i) * 0.15, math.sin(a) * o.r)
					p.CFrame = CFrame.new(at)
					local ph = p:GetAttribute("Phase") or 0
					-- 별 몸: 도는 방향을 보고 서서 제자리에서 돌며 까딱(깎인 면에 빛이 번갈아 걸림)
					local cf = CFrame.new(at) * CFrame.Angles(0, -a + fx.t * 3.2 + ph, 0) * CFrame.Angles(math.sin(fx.t * 4 + ph) * 0.35, 0, math.sin(fx.t * 3 + ph) * 0.25)
					for _, m in (fx.orbitMeshes and fx.orbitMeshes[p]) or {} do
						m.CFrame = cf
					end
				end
			end
			if fx.lightInst and fx.light.flicker then
				fx.lightInst.Brightness = fx.light.bright * (0.7 + 0.3 * math.noise(fx.t * 6, 0.3))
			end
			for _, tk in fx.ticks do
				if fx.t >= tk.next then
					tk.next = fx.t + tk.every
					local ok, err = pcall(tk.fn, pos)
					if not ok then
						warn("[StatusFx] " .. tostring(err))
					end
				end
			end
		end
	end
end

---------------------------------------------------------------- 몬스터 기 모으기(서버 t="charge")
-- 겹: 빨려 드는 겹 줄기(둘레 껍질 → 몸) · 빨려 드는 빛 가루 · 조여 드는 가는 고리 세 장(시차) · 커지는 번짐 + 심지 · 몸 안 반짝
--     · 발밑: 조여 드는 바닥 고리 + 그늘 + 떠오르는 가루 · 커지는 빛 → 터지는 순간: 번쩍 점(방사선) + 가는 고리 + 바늘
function StatusFx.charge(model: Instance, hold: number, color: Color3, s: number?)
	if typeof(model) ~= "Instance" or not model:IsA("Model") or Settings.get("lowFx") then
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	if not (root and root:IsA("BasePart")) or Kit.lod(root.Position) == 0 then
		return
	end
	local sk = math.clamp(s or 1, 0.6, 4)
	local P = { hot = Kit.hot(color, 0.6), main = color, deep = Kit.dark(color, 0.7), dark = Kit.dark(color, 0.15) }
	local R = 3.2 * sk
	local function at(): Vector3
		return root.Position
	end
	if St.on() then
		St.stream(26 * sk, hold * 0.92, function()
			local d = rng:NextUnitVector()
			local c = if root.Parent then at() else Vector3.zero
			return c + d * R * rng:NextNumber(0.85, 1.1), -d * R * rng:NextNumber(2.6, 3.4)
		end, { P = P, w = 0.1 * math.sqrt(sk), lenT = 0.07, minLen = 0.5, maxLen = 1.6 * sk, life = { 0.28, 0.34 }, dots = 8 })
	end
	Kit.emit(at(), { tex = "svd_dot", rate = 36 * sk, dur = hold * 0.9, box = V3(1, 1, 1) * R * 2, shape = "Sphere", inout = "Inward", life = { 0.3, 0.42 }, size = { 0.08, 0.14 }, color = { P.main, P.hot }, bright = 3, le = 0.8, speed = { R * 2.4, R * 3 } })
	for i = 0, 2 do
		Kit.after(hold * i * 0.28, function()
			if root.Parent then
				Kit.board("ig_ring", at(), R * 2.4, if i == 2 then P.hot else P.main, { life = hold * 0.5, from = 1, grow = 0.15, ease = "lin", bright = 2.4, t0 = 0.2, fadeIn = 0.06, double = true, z = 2 })
			end
		end)
	end
	Kit.board("glow", at(), R * 1.4, P.main, { life = hold + 0.1, from = 0.15, grow = 1, ease = "lin", bright = 2, t0 = 0.45, fadeOut = 0.1, double = true })
	Kit.board("svd_glow", at(), R * 0.6, P.hot, { life = hold + 0.1, from = 0.1, grow = 1, ease = "lin", bright = 3, t0 = 0.15, fadeOut = 0.08, double = true, z = 3 })
	Kit.emit(at(), { tex = "svd_glint_b", rate = 12, dur = hold, box = V3(1, 1, 1) * sk, life = { 0.08, 0.14 }, size = { 0, 0.8 * sk, 0 }, color = P.hot, bright = 3.2, le = 0.45, rot = { 0, 90 }, z = 4 })
	local g = Kit.ground(at(), 6 * sk + 4)
	if g then
		Kit.floor("ig_ring", g, R * 2.2, P.hot, { life = hold, from = 1, grow = 0.25, ease = "lin", bright = 2.2, t0 = 0.3, fadeIn = 0.08, z = 4 })
		Kit.floor("glow", g, R * 1.8, P.dark, { life = hold + 0.2, fadeIn = 0.15, fadeOut = 0.2, t0 = 0.7, li = 0.6, z = 0.5 })
		Kit.emit(CFrame.new(g + V3(0, 0.2, 0)), { tex = "svd_dot", rate = 24 * sk, dur = hold, shape = "Cylinder", box = V3(R * 2, 0.1, R * 2), life = { 0.5, 0.8 }, size = { 0.1, 0.07, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3, speed = { 0.4, 1 }, acc = V3(0, 3, 0), transp = { 0.1, 0.7, 0.1, 0.6, 0.2, 1 }, z = 1 })
	end
	local l = Kit.flash(at(), color, 10 * sk, hold + 0.12, 0.2)
	if l then
		Kit.tween(l, hold, { Brightness = 2.4 }, Enum.EasingStyle.Linear)
	end
	Kit.after(hold, function()
		if root.Parent then
			local p = at()
			Detail.pin(p, P, 2.2 * sk, { lines = true })
			Detail.ring(p, nil, P, R * 2.6, { tex = "ig_ring", color = P.hot })
			Detail.needles(p, nil, P, math.clamp(math.floor(6 + sk * 3), 6, 14), { k = 0.7 * sk })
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

-- 시험용(개발): 아무 모델에나 상태를 붙였다 떼기
function StatusFx.test(model: Model, key: string)
	model:SetAttribute("Status", key)
	hook(model)
	refresh(model)
end

return StatusFx
