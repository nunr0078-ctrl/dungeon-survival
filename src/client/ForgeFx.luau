-- 강화 연출의 겹(12-24): 망치 한 번 · 정적 · 결과 다섯 가지. 무대는 ForgeStage
--   사용자 「효과가 너무 한 개씩 단일로 들어간 느낌, 여러 겹으로 디테일하게 쌓아서 — 지금까지 이펙트 어떻게 만들었나 생각하면서」
--   → VFX_GUIDE 의 규칙 그대로: 큰 덩어리는 작게, 잔 층을 0.02~0.05초씩 어긋나게, 줄기 하나하나 여러 겹(VfxStreak), 겉은 재질 여러 겹(ForgeStage 의 달궈진 껍질)
--   사용자 「성공이다 실패다 안 써 줘도 느낌으로 보이니까」 → 글자·숫자 없음. 결과마다 빛의 방향이 다르다
--     성공 = 위로 솟고 떠오르며 날을 따라 빛이 훑고 띵 · 그대로 = 픽 꺼지고 김만 · 하락 = 붉게 깜빡이다 빛이 아래로 흘러내림
--     파괴 = 금이 세 번 가다가 산산조각, 빈 모루 · 보호권 = 똑같이 산산조각 났다가 시간이 멎고 거꾸로 감겨 다시 붙음 · 하락 막음 = 흘러내리던 빛이 거꾸로 올라감
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local VfxAssets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local Kit = require(script.Parent.VfxKit)
local L = require(script.Parent.VfxLayers)
local Detail = require(script.Parent.VfxDetail)
local Skin = require(script.Parent.VfxSkin)
local St = require(script.Parent.VfxStreak)
local Sfx = require(script.Parent.Sfx)
local ScreenFx = require(script.Parent.ScreenFx)
local BoxClient = require(script.Parent.BoxClient)

local Fx = {}
local V3 = Vector3.new
local UP = V3(0, 1, 0)
local rgb = Color3.fromRGB
local rng = Random.new()

-- 색: 밝게 겹치면 샛노랗게 타므로 붉은 쪽으로 눌러 둔 금빛
Fx.GOLD = { hot = rgb(255, 216, 150), main = rgb(255, 138, 40), deep = rgb(214, 80, 16), dark = rgb(46, 28, 14), dust = rgb(214, 184, 140), rock = rgb(110, 88, 66) }
Fx.PALE = { hot = rgb(255, 242, 220), main = rgb(255, 190, 112), deep = rgb(226, 130, 56), dark = rgb(56, 42, 26), dust = rgb(226, 208, 176), rock = rgb(140, 122, 96) }
Fx.RED = { hot = rgb(255, 150, 96), main = rgb(236, 44, 22), deep = rgb(150, 14, 10), dark = rgb(30, 8, 8), dust = rgb(120, 84, 76), rock = rgb(74, 48, 44) }
Fx.ASH = { hot = rgb(214, 208, 200), main = rgb(150, 144, 138), deep = rgb(96, 90, 86), dark = rgb(34, 32, 31), dust = rgb(176, 170, 164), rock = rgb(92, 88, 84) }
-- 흘러내리는 쇳물(속까지 붉게 — RED 의 밝은 속은 하얗게 타 보임)
Fx.DRIP = { hot = rgb(255, 82, 34), main = rgb(214, 28, 14), deep = rgb(130, 12, 8), dark = rgb(30, 8, 8), dust = rgb(120, 84, 76), rock = rgb(74, 48, 44) }
local GOLD, PALE, RED, ASH, DRIP = Fx.GOLD, Fx.PALE, Fx.RED, Fx.ASH, Fx.DRIP

---------------------------------------------------------------- 도우미
-- 김·연기: 크기·속도가 다른 두 묶음을 시차로
local function steam(at: Vector3, col: Color3, k: number, n: number, box: Vector3?, up: number?)
	local b = box or V3(1.6, 0.2, 0.6)
	local u = up or 1
	-- ① 결이 보이는 김(옅게) ② 그 뒤를 채우는 부드러운 번짐 ③ 늦게 크게 풀리는 김 ④ 위로 가늘게 오르는 실
	Kit.emit(at, { tex = "ig_dust", n = n, box = b, life = { 0.5, 0.9 }, size = { 0.3 * k, 1.0 * k, 1.5 * k }, color = col, li = 0.35, bright = 1.1, transp = { 0.6, 0.76, 1 }, speed = { 2.4 * u, 6 * u }, spread = 18, drag = 1.6, acc = V3(0, 2.8 * u, 0), rotSpeed = { -50, 50 }, fps = 14, z = 0.4 })
	Kit.emit(at, { tex = "svd_glow", n = math.ceil(n * 0.9), box = b * 1.1, life = { 0.6, 1.1 }, size = { 0.8 * k, 2.2 * k, 3 * k }, color = col, li = 0.3, bright = 0.9, transp = { 0.82, 0.86, 1 }, speed = { 1.6 * u, 4 * u }, spread = 24, drag = 1.2, acc = V3(0, 2 * u, 0), z = 0.2 })
	Kit.emit(at, { tex = "ig_dust", n = math.ceil(n * 0.5), delay = 0.14, box = b * 1.3, life = { 1.1, 1.8 }, size = { 0.6 * k, 1.9 * k, 2.8 * k }, color = col, li = 0.4, bright = 1, transp = { 0.78, 0.87, 1 }, speed = { 1 * u, 2.6 * u }, spread = 34, drag = 0.8, acc = V3(0, 1.6 * u, 0), rotSpeed = { -26, 26 }, fps = 9, z = 0 })
	Kit.emit(at, { tex = "svd_glow", n = math.ceil(n * 0.7), delay = 0.06, box = b, life = { 0.7, 1.2 }, size = { 0.18 * k, 0.5 * k, 0.3 * k }, color = col, li = 0.3, bright = 1, transp = { 0.55, 0.75, 1 }, speed = { 3 * u, 7 * u }, spread = 8, drag = 1, acc = V3(0, 2 * u, 0), orient = "VelocityParallel", squash = { 2.6, 3.4, 2 }, rot = { 0, 0 }, z = 0.6 })
end

-- 바닥에 낮게 깔리는 먼지(어두운 방이라 옅고 납작하게 — 밝게 하면 솜뭉치로 보임)
local function lowDust(ctx, k: number, n: number, col: Color3?)
	for q = 1, n do
		local a = (q / n + rng:NextNumber(-0.04, 0.04)) * math.pi * 2
		local d = V3(math.cos(a), 0, math.sin(a))
		local p = ctx.R + d * 2.1 + V3(0, 0.22, 0)
		Kit.emit(CFrame.lookAt(p, p + d + V3(0, 0.06, 0)), { tex = "ig_dust", n = 2, life = { 0.5, 1.0 }, size = { 0.7 * k, 2 * k, 2.6 * k }, color = col or rgb(96, 78, 68), li = 0.5, bright = 0.9, transp = { 0.55, 0.7, 1 }, dir = "Front", speed = { 5 * k, 13 * k }, spread = 14, drag = 4, acc = V3(0, 0.8, 0), rotSpeed = { -30, 30 }, fps = 14, z = -0.3 })
	end
end

-- 떠다니는 불씨(깜빡임)
local function embers(at: Vector3, P, n: number, box: Vector3, o)
	o = o or {}
	Kit.emit(at, { tex = "svd_dot", n = n, delay = o.delay or 0, box = box, life = o.life or { 0.7, 1.5 }, size = { 0.05, 0.1, 0.07, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3, transp = { 0.1, 0.6, 0.05, 0.7, 0.1, 1 }, speed = o.speed or { 0.6, 2.6 }, spread = o.spread or 50, acc = o.acc or V3(0, 1.6, 0), drag = 0.8, z = 1 })
end

-- 달궈진 자리: 맞은 곳에 남아 식는 빛(번짐 + 속)
local function hotSpot(at: Vector3, P, k: number, life: number)
	Kit.emit(at, { tex = "svd_glow", n = 1, life = life, size = { 2.4 * k, 1.7 * k, 0.8 * k }, color = P.main, le = 0.4, bright = 2, transp = { 0.35, 0.55, 1 }, z = 0.8 })
	Kit.emit(at, { tex = "svd_glow", n = 1, life = life * 0.55, size = { 1 * k, 0.6 * k, 0.2 * k }, color = P.hot, le = 0.5, bright = 2.6, transp = { 0.1, 0.4, 1 }, z = 1.2 })
end

---------------------------------------------------------------- 망치 한 번
-- ctx: ForgeStage 가 넘기는 자리 정보 { C 모루 윗면 가운데, R 바닥, along(u) 장비 위 자리, half 장비 반 길이 }
-- o: { i 몇 번째, k 세기, last 마지막 일격, big 긴 판 }
function Fx.strike(ctx, at: Vector3, o)
	local k, i = o.k, o.i
	local floorY = ctx.R.Y + 0.05
	local P = if o.last then GOLD else L.PAL.steel
	-- 소리: 모루 울림 + 낮은 쿵, 뒤로 갈수록 묵직
	if o.last then
		Sfx.layer("anvilBig", at, { vol = 1.05 })
		Sfx.layer("anvilA", at, { vol = 1.1, pitch = 0.9 })
		Sfx.layer("thump", at, { vol = 1, gap = 0.01 })
		Sfx.layer("boom", at, { vol = 0.5 })
	else
		Sfx.layer(({ "anvilB", "anvilA", "anvilC" })[(i - 1) % 3 + 1], at, { vol = 0.85 + 0.08 * i, pitch = 1 + 0.03 * i })
		Sfx.layer("thump", at, { vol = 0.3 + 0.1 * i, pitch = 1.25, gap = 0.01 })
	end
	-- ① 맞은 자리: 번쩍·터짐·별·빗살·고리·불씨(작게) + 잔 층(바늘·반짝·금가루)
	L.impact(at, P, (if o.last then 0.62 else 0.4) * k, 1)
	Detail.hit(at, UP, P, 2, { mine = true, normal = UP, spread = 78, s = (if o.last then 0.85 else 0.52) * k, clumps = if o.last then 2 else 0 })
	hotSpot(at, P, if o.last then 1.5 else 0.8 + 0.1 * i, if o.last then 0.9 else 0.55)
	-- ② 불똥 세 무리: 모루 면을 따라 납작하게 → 위로 부채꼴 → 모루 위를 구르는 굵은 방울(작게 튐)
	local n = if o.last then 46 else 20 + 5 * i
	St.burst(math.floor(n), function()
		local a = rng:NextNumber(0, 6.28)
		return at + V3(math.cos(a) * 0.25, 0.04, math.sin(a) * 0.2), V3(math.cos(a), rng:NextNumber(0.05, 0.5), math.sin(a) * 0.55 + 0.1) * rng:NextNumber(9, if o.last then 34 else 25) * k
	end, { P = P, w = 0.042, glow = 0.8, lenT = 0.06, minLen = 0.25, maxLen = 1.6, life = { 0.14, 0.4 }, drag = 2.4, acc = V3(0, -34, 0), dots = 10, land = floorY, landFx = 0.3 })
	Kit.after(0.02, function()
		St.burst(math.floor(n * 0.6), function()
			return at, St.cone((UP + V3(0, 0, 0.14)).Unit, 50) * rng:NextNumber(8, if o.last then 27 else 20) * k
		end, { P = L.PAL.rally, w = 0.05, glow = 0.85, lenT = 0.055, minLen = 0.25, maxLen = 1.3, life = { 0.35, 0.8 }, acc = V3(0, -38, 0), dots = 18, land = floorY, landFx = 0.8 })
	end)
	Kit.after(0.035, function()
		St.burst(if o.last then 12 else 5, function()
			local a = rng:NextNumber(0, 6.28)
			return at + V3(0, 0.06, 0), V3(math.cos(a) * 2.6, rng:NextNumber(3, 6), math.sin(a) * 1.3)
		end, { P = GOLD, w = 0.075, glow = 1, lenT = 0.05, minLen = 0.16, maxLen = 0.4, life = { 0.5, 0.75 }, acc = V3(0, -26, 0), dots = 22, land = ctx.C.Y + 0.05, landFx = 1 })
	end)
	-- ③ 쇠똥: 벗겨져 모루 위로 튀는 달궈진 비늘
	Detail.chips(at, nil, P, if o.last then 8 else 3, { hot = 0, size = 0.3, ground = ctx.C, out = 0.34, up = 0.5 })
	-- ④ 모루가 받아낸 힘: 윗면을 훑는 고리 둘(시차) → 받침에서 떨어지는 먼지 → 바닥 먼지
	Detail.ring(ctx.C + V3(at.X - ctx.C.X, 0.04, at.Z - ctx.C.Z), UP, P, (if o.last then 4.6 else 2.5) * k, { life = 0.2, bright = 2 })
	Kit.after(0.045, function()
		Detail.ring(at + V3(0, 0.12, 0), (UP + V3(0.12, 0, -0.18)).Unit, P, (if o.last then 5.4 else 3) * k, { life = 0.26, tex = "ig_ring", bright = 1.7, t0 = 0.25 })
	end)
	Kit.after(0.05, function()
		for s = -1, 1, 2 do
			Kit.emit(ctx.C + V3(s * 1.1, -0.45, -0.7), { tex = "ig_dust", n = if o.last then 4 else 2, box = V3(1.4, 0.1, 0.4), life = { 0.4, 0.7 }, size = { 0.3, 0.9 }, color = P.dust, li = 0.5, bright = 1, transp = { 0.45, 0.6, 1 }, speed = { 0.6, 2 }, dir = "Bottom", spread = 40, acc = V3(0, -3, 0), fps = 16 })
		end
		if o.last or i >= 3 then
			lowDust(ctx, if o.last then 1.1 else 0.6, if o.last then 12 else 7)
		end
	end)
	-- ⑤ 여운: 장비 길이를 따라 피는 연기와 불씨
	Kit.after(0.08, function()
		steam(at + V3(0, 0.1, 0), rgb(96, 82, 76), 0.55 + 0.1 * i, if o.last then 5 else 2, V3(ctx.half * 1.2, 0.1, 0.4), 0.7)
		embers(at, P, (if o.last then 26 else 8 + 2 * i), V3(ctx.half * 1.7, 0.2, 0.7))
	end)
	Kit.flash(at + V3(0, 0.8, -0.5), P.main, if o.last then 14 else 9, if o.last then 0.12 else 0.07, if o.last then 2.4 else 1.7)
	if o.last then
		L.distort(at, P, 6 * k, 0.32, 0.6)
		ScreenFx.impact(0.75, P.main)
		-- 마지막 한 방만: 옆으로 길게 찢는 빛 · 늦게 한 번 더 훑는 고리 · 두 번째 불똥 물결 · 장비 길이 전체가 확 타오름
		for q = -1, 1, 2 do
			St.burst(9, function()
				return at + V3(q * 0.2, 0.05, 0), V3(q * rng:NextNumber(16, 34), rng:NextNumber(0.4, 3.2), rng:NextNumber(-1.5, 2))
			end, { P = GOLD, w = 0.06, lenT = 0.07, minLen = 0.6, maxLen = 2.4, life = { 0.12, 0.26 }, drag = 3, dots = 16 })
		end
		Kit.after(0.06, function()
			Detail.needles(at, UP, L.PAL.steel, 16, { spread = 66, speed = 44, k = 0.55 })
			for u = -1, 1, 0.5 do
				hotSpot(ctx.along(u), GOLD, 0.8, 0.5)
			end
		end)
		Kit.after(0.11, function()
			Detail.ring(ctx.C + V3(0, 0.05, 0), UP, GOLD, 6.4, { life = 0.34, tex = "ig_ring", bright = 1.4, t0 = 0.3 })
			St.burst(16, function()
				return ctx.along(rng:NextNumber(-0.9, 0.9)), St.cone((UP + V3(0, 0, 0.2)).Unit, 40) * rng:NextNumber(6, 15)
			end, { P = L.PAL.steel, w = 0.045, lenT = 0.06, minLen = 0.25, maxLen = 1, life = { 0.4, 0.8 }, acc = V3(0, -30, 0), dots = 16, land = floorY, landFx = 0.7 })
		end)
	end
end

-- 되튄 망치가 톡 닿음(진짜 대장장이 박자)
function Fx.tap(at: Vector3)
	Sfx.layer("anvilTap", at, { vol = 0.9 })
	St.burst(5, function()
		return at, St.cone(UP, 60) * rng:NextNumber(5, 10)
	end, { P = L.PAL.steel, w = 0.035, lenT = 0.05, minLen = 0.2, maxLen = 0.6, life = { 0.16, 0.3 }, acc = V3(0, -30, 0), dots = 8 })
	Kit.emit(at, { tex = "svd_star", n = 1, life = 0.06, size = { 0.4, 1.1, 0.3 }, color = L.PAL.steel.hot, le = 0.4, bright = 2.4, rot = { 0, 45 }, z = 2 })
end

---------------------------------------------------------------- 마지막 일격을 드는 동안: 숨이 멎는 듯
-- dur 동안 둘레의 빛이 장비로 끌려 들고, 모루 위 고리가 두 번 조여 든다
function Fx.brace(ctx, dur: number, alive: () -> boolean)
	local at = ctx.C + V3(0, 0.45, 0)
	local P = L.PAL.steel
	St.stream(16, dur * 0.82, function()
		local d = rng:NextUnitVector()
		d = V3(d.X * 1.5, math.abs(d.Y) * 0.9 + 0.1, d.Z * 0.8 + 0.15)
		return at + d * rng:NextNumber(2.6, 3.8), -d.Unit * rng:NextNumber(5, 9)
	end, { P = P, w = 0.05, lenT = 0.09, minLen = 0.35, maxLen = 0.9, life = { 0.34, 0.46 }, dots = 10 })
	for q = 0, 1 do
		Kit.after(dur * (0.1 + 0.42 * q), function()
			if alive() then
				Sfx.layer("heart", at, { vol = 0.9 + 0.3 * q, gap = 0.01 })
				Kit.plane("svd_ring_soft", CFrame.new(ctx.C + V3(0, 0.05, 0)), 5.6, P.main, { life = dur * 0.4, from = 1, grow = 0.16, fadeIn = dur * 0.18, bright = 1.6, t0 = 0.45 })
				Kit.plane("ig_ring", CFrame.new(ctx.C + V3(0, 0.12, 0)), 4.4, P.hot, { life = dur * 0.34, from = 1, grow = 0.14, fadeIn = dur * 0.16, bright = 1.5, t0 = 0.4 })
			end
		end)
	end
	embers(at, P, 14, V3(ctx.half * 2, 0.3, 1), { life = { dur * 0.7, dur }, speed = { 0.2, 1 } })
	Kit.after(math.max(0, dur - 0.76), function()
		if alive() then
			Sfx.layer("anticDeep", at, { lead = math.min(0.76, dur), vol = 1.3 })
		end
	end)
end

---------------------------------------------------------------- 정적: 장비만 하얗게. 소리는 거의 없다
function Fx.hush(ctx, len: number, alive: () -> boolean)
	local at = ctx.C + V3(0, 0.35, 0)
	Kit.emit(at, { tex = "svd_dot", rate = 46, dur = math.max(0.05, len - 0.25), shape = "Sphere", style = "Surface", inout = "Inward", box = V3(7, 5, 5), life = { 0.3, 0.44 }, size = { 0.04, 0.12, 0 }, color = { PALE.hot, GOLD.main }, le = 0.6, bright = 3, speed = { 6, 8 }, z = 1 })
	Kit.after(math.max(0, len - 0.32), function()
		if alive() then
			Sfx.layer("antic", at, { lead = 0.3, vol = 1.1 })
			St.burst(14, function()
				local d = rng:NextUnitVector()
				d = V3(d.X * 1.4, math.abs(d.Y) + 0.1, d.Z * 0.7 + 0.1)
				return at + d * 3, -d.Unit * 11
			end, { P = GOLD, w = 0.05, lenT = 0.07, minLen = 0.3, maxLen = 0.9, life = { 0.22, 0.28 }, dots = 8 })
		end
	end)
end

---------------------------------------------------------------- 금: 장비를 가로지르는 갈라진 빛줄기(여러 겹). j = 몇 번째 금
local function fissure(ctx, P, j: number, k: number)
	local u = ({ 0.35, -0.45, 0.02, 0.7, -0.15 })[j] or rng:NextNumber(-0.7, 0.7)
	local c = ctx.along(u) + V3(0, 0.05, 0)
	Sfx.layer(if j >= 3 then "iceCrack" else "iceTick", c, { vol = 0.9 + 0.15 * j, pitch = 1.05 - 0.05 * j })
	for b = 1, 2 + j do
		local side = if b % 2 == 0 then 1 else -1
		local a0 = c + V3(rng:NextNumber(-0.12, 0.12), 0.03, 0)
		local a1 = c + V3(side * rng:NextNumber(0.25, 0.6) * ctx.half * 0.55, rng:NextNumber(0.02, 0.1), rng:NextNumber(-0.42, 0.42))
		Kit.bolt(a0, a1, P.main, 0.045 * k, 0.12, 0.34, 3)
		Kit.bolt(a0, a1, P.hot, 0.02 * k, 0.1, 0.2, 2)
	end
	Detail.pin(c, P, 1.1 * k, { lines = true, life = 0.06 })
	Kit.emit(c, { tex = "svd_glow", n = 1, life = 0.4, size = { 0.6 * k, 2.2 * k, 1.2 * k }, color = P.main, le = 0.3, bright = 2.2, transp = { 0.2, 0.5, 1 }, z = 0.8 })
	Detail.needles(c, UP, P, 5 + 2 * j, { spread = 60, speed = 30, k = 0.4 })
	Detail.glints(c, P, 2 + j, 0.7, { size = 0.5, dur = 0.12 })
	Detail.chips(c, nil, P, 1 + j, { hot = 0, size = 0.3, ground = ctx.C, out = 0.35, up = 0.55 })
	Kit.flash(c + V3(0, 0.6, -0.4), P.main, 7, 0.06, 1.6)
end

---------------------------------------------------------------- 깨진 조각 — 진짜 장비 모형을 블렌더에서 쪼갠 것(ReplicatedStorage.GearBits, 12-24)
-- 겹: 몸(장비 그림 그대로) · 달궈진 속빛 · 가장자리 빛. 뒤에 잔부스러기(shard_a·b)를 조금 섞음
type Chunk = { layers: { { m: MeshPart?, t: number } }, cf: CFrame, long: number, small: boolean }
local function chunks(ctx, crumbs: number, P): { Chunk }
	local list: { Chunk } = {}
	for _, e in ctx.pieces() do
		local function copy(k: number, mat: Enum.Material, col: Color3, tr: number, tex: string)
			local m = e.src:Clone() :: MeshPart
			m.Size = e.size * k + V3(1, 1, 1) * (k - 1) * 0.3
			m.CFrame, m.Material, m.Color, m.Transparency, m.TextureID = e.cf, mat, col, tr, tex
			m.Parent = Kit.folder()
			return m
		end
		table.insert(list, {
			layers = {
				{ m = copy(1, e.mat, e.col, 0, e.tex), t = 0 },
				{ m = copy(1.02, Enum.Material.Neon, Kit.tone(P.main), if e.wide then 0.5 else 0.25, ""), t = if e.wide then 0.5 else 0.25 },
				{ m = copy(1.09, Enum.Material.ForceField, Kit.tone(P.hot), 0, ""), t = 0 },
			},
			cf = e.cf, long = math.max(e.size.X, e.size.Y, e.size.Z), small = false,
		})
	end
	local metal = rgb(150, 144, 146):Lerp(ctx.tint or rgb(150, 144, 146), 0.5)
	local many = if #list == 0 then crumbs + 20 else crumbs
	for i = 1, many do
		local name = if i % 2 == 0 then "shard_a" else "shard_b"
		local base = Kit.base(name)
		local long = if #list == 0 then rng:NextNumber(0.3, 0.7) else rng:NextNumber(0.1, 0.26)
		local s = long / math.max(base.X, base.Y, base.Z) / Kit.TONE.size
		local size = V3(s * rng:NextNumber(0.8, 1.3), s, s * rng:NextNumber(0.4, 0.8))
		local cf = CFrame.new(ctx.along(rng:NextNumber(-0.95, 0.95)) + V3(0, 0.05, rng:NextNumber(-0.2, 0.2))) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6))
		table.insert(list, {
			layers = {
				{ m = Kit.mesh(name, cf, size, metal, { material = Enum.Material.SmoothPlastic }), t = 0 },
				{ m = Kit.mesh(name, cf, size * 1.06, P.main, { material = Enum.Material.Neon, t0 = 0.25 }), t = 0.25 },
			},
			cf = cf, long = long, small = true,
		})
	end
	return list
end
local function dropChunk(c: Chunk)
	for _, l in c.layers do
		if l.m then
			l.m:Destroy()
		end
	end
end

-- 파괴: 튀어 바닥에 구르고 식어서 사라짐
local function shards(ctx, crumbs: number, P)
	local floorY = ctx.R.Y + 0.08
	for i, c in chunks(ctx, crumbs, P) do
		local a = rng:NextNumber(0, 6.28)
		local side = (c.cf.Position - ctx.C).X
		local v = V3(side * rng:NextNumber(2, 5) + math.cos(a) * rng:NextNumber(1.5, 6), rng:NextNumber(5, 13) * (if c.small then 1.3 else 1), math.sin(a) * rng:NextNumber(1.5, 5) - 1)
		local axis, spin = rng:NextUnitVector(), rng:NextNumber(5, 15)
		local rot = c.cf.Rotation
		local pos, bounced, last = c.cf.Position, 0, 0
		local rest = floorY + (if c.small then 0 else 0.06)
		local life = rng:NextNumber(1.7, 2.2)
		Kit.run(life, function(_, t)
			local dt = math.min(0.05, t - last)
			last = t
			if bounced < 3 then
				v += V3(0, -36 * dt, 0)
				pos += v * dt
				rot = CFrame.fromAxisAngle(axis, spin * dt) * rot
				if pos.Y < rest and v.Y < 0 then
					bounced += 1
					pos = V3(pos.X, rest, pos.Z)
					v = V3(v.X * 0.45, -v.Y * 0.3, v.Z * 0.45)
					spin *= 0.4
					if bounced == 1 and i <= 10 then
						St.burst(3, function()
							return pos, St.cone(UP, 60) * rng:NextNumber(3, 7)
						end, { P = P, w = 0.035, lenT = 0.05, minLen = 0.15, maxLen = 0.4, life = { 0.15, 0.25 }, acc = V3(0, -20, 0), dots = 8 })
						if i <= 5 then
							Sfx.layer("clank", pos, { vol = 0.25 + 0.1 * rng:NextNumber(), pitch = rng:NextNumber(1.3, 1.9), gap = 0.03 })
						end
					end
				end
			end
			local cool = math.clamp(t / 1.15, 0, 1)
			local gone = math.clamp((t - (life - 0.45)) / 0.45, 0, 1)
			for q, l in c.layers do
				if l.m then
					l.m.CFrame = CFrame.new(pos) * rot
					l.m.Transparency = if q > 1 then 1 - (1 - l.t) * (1 - cool) else gone
				end
			end
		end, function()
			dropChunk(c)
		end)
	end
end

---------------------------------------------------------------- 결과 다섯 가지
-- begin(ctx, v, info): 결과가 나오는 순간 한 번 · step(ctx, v, s, info): 매 프레임(s = 지난 초) — v 는 ForgeStage 의 장면 값
Fx.results = {}
local function damp(s: number, k: number): number
	return math.exp(-k * s)
end

-- 성공: 빛이 위로 솟고, 장비가 떠오르고, 날을 따라 빛이 훑고, 끝에서 띵
Fx.results.success = {
	tail = 2.7, tailBig = 3.3,
	begin = function(ctx, v, info)
		local big = info.big
		local W = if big then 1.15 else 0.85
		local at = ctx.C + V3(0, 0.6, 0)
		local P, S = GOLD, PALE
		local away = (UP + V3(0, 0, 0.22)).Unit
		local face = CFrame.lookAt(at, V3(ctx.cam().X, at.Y, ctx.cam().Z))
		v.shake += 0.15 * W
		ctx.kick(1.1 + 0.3 * W, 1)
		Sfx.layer("thump", at, { vol = 0.85 * W, gap = 0.01 })
		Sfx.layer("chime", at, { vol = 1, pitch = 0.9 })
		Sfx.layer("shimmer", at, { vol = 0.8 * W, pitch = 1.1, gap = 0.01 })
		if big then
			Sfx.layer("boom", at, { vol = 0.6 })
		end
		-- 겹 1: 서른 겹 묶음(정수 급)을 모루 크기로 — 가시 후광·고리 넷·바늘 네 물결·반짝 세 물결·도는 반짝·불티·여운
		Detail.grand(at, P, { r = 2.1 + 0.6 * W, lead = 0.01, mine = true, chips = false, wide = false })
		L.impact(at, P, 0.5 + 0.15 * W, 1)
		L.distort(at, P, 5 + 3 * W, 0.34, 0.7)
		ScreenFx.impact(0.5 * W, P.main)
		-- 겹 2: 위로 솟는 빛기둥(번짐·몸·심지 세 겹) + 그 안을 타고 오르는 줄기
		local h = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = CFrame.new(at) })
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = V3(0, -0.5, 0), V3(0, 8, 0)
		a0.Parent, a1.Parent = h, h
		local beams = {}
		for q, d in { { P.main, 3.4, "glow", 0.62, 1.5 }, { P.main, 1.5, "glow", 0.42, 1.9 }, { S.main, 0.5, "glow", 0.45, 2.2 } } do
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = a0, a1, true, 10
			b.Texture = if d[3] == "glow" then VfxAssets.tex.glow.id else ""
			b.TextureMode = Enum.TextureMode.Stretch
			b.Color = ColorSequence.new(d[1])
			b.LightEmission, b.LightInfluence, b.Brightness, b.ZOffset = 0.35, 0, d[5], -0.8 + q * 0.1
			b.Parent = a0
			table.insert(beams, { b = b, w = d[2], t = d[4] })
		end
		Kit.run(1.1, function(_, t)
			local open = 1 - math.exp(-16 * t)
			local shut = math.clamp((1.1 - t) / 0.8, 0, 1)
			for _, e in beams do
				e.b.Width0, e.b.Width1 = e.w * open * (0.3 + 0.7 * shut) * W, e.w * open * (0.15 + 0.5 * shut) * W
				local tr = 1 - (1 - e.t) * shut
				e.b.Transparency = Kit.seq({ { 0, 1 }, { 0.12, tr }, { 0.5, tr + (1 - tr) * 0.4 }, { 1, 1 } })
			end
		end, function()
			h:Destroy()
		end)
		St.stream(if big then 60 else 42, 0.85, function()
			return ctx.along(rng:NextNumber(-1, 1)) + V3(0, 0.3, rng:NextNumber(-0.3, 0.4)), V3(rng:NextNumber(-0.6, 0.6), rng:NextNumber(8, 17), rng:NextNumber(-0.2, 0.6))
		end, { P = P, w = 0.055, lenT = 0.08, minLen = 0.4, maxLen = 1.4, life = { 0.35, 0.65 }, drag = 0.8, dots = 14 })
		-- 겹 3: 쏟아지는 불똥 분수 둘(본색·흰금)
		St.burst(math.floor(22 + 16 * W), function()
			return at, St.cone(away, 40) * St.rand(11, 19 + 5 * W)
		end, { P = P, w = 0.055, lenT = 0.05, minLen = 0.3, maxLen = 1.3, life = { 0.9, 1.5 }, acc = V3(0, -30, 0), land = ctx.R.Y + 0.05, landFx = 0.8, dots = 16 })
		St.burst(math.floor(10 + 8 * W), function()
			return at, St.cone(away, 58) * St.rand(8, 15)
		end, { P = S, w = 0.05, lenT = 0.05, minLen = 0.3, maxLen = 1, life = { 0.9, 1.5 }, acc = V3(0, -28, 0), land = ctx.R.Y + 0.05, landFx = 0.8, dots = 14 })
		-- 겹 4: 바닥까지 번지는 고리(가는 선) + 먼지
		Detail.ring(ctx.R + V3(0, 0.08, 0), UP, P, 6 + 3 * W, { life = 0.5, bright = 1.4, tex = "ig_ring" })
		Kit.after(0.12, function()
			Detail.ring(ctx.R + V3(0, 0.1, 0), UP, S, 8 + 3 * W, { life = 0.6, bright = 1, tex = "ig_ring", t0 = 0.4 })
		end)
		lowDust(ctx, 0.9 * W, 10)
		-- 겹 5: 부챗살 · 감아 오르는 빛 실 · 톡톡 터지는 잔불꽃
		BoxClient.fx.fan(at, face, P, S, W * 0.7, 1.7)
		Kit.after(0.05, function()
			BoxClient.fx.ribbons(at, P, S, W * 0.6)
		end)
		Kit.after(0.25, function()
			BoxClient.fx.pops(at + V3(0, 0.4, 0), face, P, S, W * 0.6, if big then 6 else 3, true)
		end)
		-- 겹 6: 0.75초, 날을 따라 빛이 훑고 끝에서 띵
		Kit.after(0.75, function()
			local m = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = CFrame.new(ctx.along(-1)) })
			Kit.run(0.34, function(u)
				local e = u * u * (3 - 2 * u)
				local p = ctx.along(-1 + 2 * e) + V3(0, 0.12, -0.15)
				m.CFrame = CFrame.new(p)
				Kit.emit(p, { tex = "svd_glow", n = 1, life = 0.16, size = { 0.9, 0.3 }, color = S.hot, le = 0.5, bright = 2.4, transp = { 0.2, 1 }, z = 1.4 })
				if rng:NextNumber() < 0.55 then
					Kit.emit(p, { tex = "svd_glint_a", n = 1, life = 0.18, size = { 0, 0.8, 0.2, 0 }, color = S.hot, le = 0.45, bright = 3, rot = { 45, 45 }, z = 2 })
				end
				St.one(p, V3(rng:NextNumber(1, 4), rng:NextNumber(0.5, 3), -0.6), { P = S, w = 0.035, lenT = 0.08, minLen = 0.2, maxLen = 0.5, life = { 0.2, 0.35 }, acc = V3(0, -6, 0), dots = 10 })
			end, function()
				m:Destroy()
				local tip = ctx.along(1) + V3(0, 0.1, -0.2)
				Sfx.layer("handBell", tip, { vol = 0.95, pitch = 1.35 })
				Detail.pin(tip, P, 1.5, { lines = true, life = 0.09 })
				Kit.emit(tip, { tex = "svd_glint_a", n = 1, life = 0.42, size = { 0, 2.8, 1.1, 0 }, color = S.hot, le = 0.4, bright = 2.4, rot = { 0, 0 }, rotSpeed = { 40, 40 }, z = 3 })
				Kit.emit(tip, { tex = "svd_glint_b", n = 1, delay = 0.03, life = 0.34, size = { 0, 2, 0.6, 0 }, color = P.main, le = 0.4, bright = 2.6, rot = { 45, 45 }, z = 2.8 })
				Detail.ring(tip, nil, S, 2, { life = 0.26, tex = "ig_ring", bright = 2 })
				Detail.needles(tip, nil, S, 8, { speed = 24, k = 0.4 })
				Detail.glints(tip, S, 5, 0.9, { size = 0.5, dur = 0.3 })
				Kit.flash(tip + V3(0, 0, -0.6), S.main, 6, 0.12, 1.4)
			end)
		end)
		-- 겹 7: 오래 떠 있는 금가루
		Kit.emit(at + V3(0, 2.6, 0), { tex = "svd_glint_b", rate = 12 + 12 * W, dur = 1.5, delay = 0.35, box = V3(7, 2.4, 4), life = { 0.8, 1.3 }, size = { 0, 0.36, 0.12, 0.32, 0 }, color = { P.hot, S.main }, le = 0.45, bright = 2.8, transp = { 0.1, 0.5, 0.05, 0.4, 1 }, speed = { 0.2, 0.8 }, spread = 180, acc = V3(0, -1.8, 0), drag = 0.8, rot = { 0, 90 }, z = 0.5 })
		embers(at + V3(0, 1.4, 0), P, 30, V3(6, 2.4, 3), { delay = 0.4, life = { 1.2, 2.2 }, speed = { 0.2, 0.9 }, spread = 180, acc = V3(0, -0.4, 0) })
	end,
	step = function(_, v, s, info)
		local tail = info.tail
		v.lit = 1 + 0.55 * damp(s, 3)
		v.fire = 1 + 1.4 * damp(s, 1.6) -- 화덕도 확 살아남
		v.white = damp(s, 2.6)
		v.heat = math.max(0, 1 - s / 1.5)
		v.dolly = 0.03 + 0.15 * damp(s, 6)
		local up = 1 - math.exp(-6 * s) * math.cos(6 * s)
		local d = math.clamp((s - (tail - 0.55)) / 0.5, 0, 1)
		v.lift = 1.05 * up * (1 - d * d * (3 - 2 * d))
		v.turn = math.sin(s * 1.7) * 10 * (1 - d)
	end,
}

-- 그대로: 픽 꺼진다. 위로 오르는 것은 김뿐
Fx.results.fail = {
	tail = 1.7,
	begin = function(ctx, v)
		local at = ctx.C + V3(0, 0.3, 0)
		Sfx.layer("hiss", at, { vol = 1.1, pitch = 0.95 })
		Sfx.layer("fireS", at, { vol = 0.6, pitch = 0.75, gap = 0.01 })
		-- 짧게 오그라드는 빛 → 양옆으로 뿜는 김 → 굵은 김 → 힘없이 떨어지는 불똥 → 재
		Kit.emit(at, { tex = "svd_glow", n = 1, life = 0.14, size = { 4.4, 0.4 }, color = PALE.main, le = 0.3, bright = 1.6, transp = { 0.4, 1 }, z = 1 })
		Kit.plane("ig_ring", CFrame.new(at), 3.6, ASH.hot, { life = 0.2, from = 1, grow = 0.1, bright = 1.3, t0 = 0.35 })
		for q = -1, 1, 2 do
			Kit.emit(CFrame.lookAt(ctx.along(q * 0.55), ctx.along(q * 0.55) + V3(q, 0.35, 0)), { tex = "ig_dust", n = 5, life = { 0.35, 0.65 }, size = { 0.2, 0.8, 1.2 }, color = ASH.hot, li = 0.35, bright = 1.2, transp = { 0.5, 0.72, 1 }, dir = "Front", speed = { 6, 12 }, spread = 12, drag = 5, acc = V3(0, 3, 0), fps = 18, z = 0.6 })
			Kit.emit(CFrame.lookAt(ctx.along(q * 0.2), ctx.along(q * 0.2) + V3(q * 0.4, 1, -0.2)), { tex = "ig_dust", n = 3, delay = 0.05, life = { 0.45, 0.8 }, size = { 0.2, 0.9, 1.4 }, color = ASH.hot, li = 0.35, bright = 1.1, transp = { 0.55, 0.75, 1 }, dir = "Front", speed = { 4, 9 }, spread = 16, drag = 3, acc = V3(0, 3, 0), fps = 16, z = 0.4 })
		end
		steam(at, ASH.hot, 1.05, 9, V3(ctx.half * 1.7, 0.2, 0.6), 1)
		Kit.after(0.3, function()
			steam(at, ASH.main, 0.8, 5, V3(ctx.half * 1.5, 0.2, 0.5), 0.6)
		end)
		St.burst(14, function()
			return ctx.along(rng:NextNumber(-0.9, 0.9)), V3(rng:NextNumber(-2.4, 2.4), rng:NextNumber(1, 4), rng:NextNumber(-1.4, 0.8))
		end, { P = RED, w = 0.04, glow = 0.6, lenT = 0.06, minLen = 0.15, maxLen = 0.4, life = { 0.5, 0.9 }, acc = V3(0, -18, 0), dots = 6, land = ctx.R.Y + 0.05, landFx = 0.2 })
		Kit.emit(at + V3(0, 1, 0), { tex = "svd_dot", n = 26, delay = 0.15, box = V3(ctx.half * 2, 1.2, 1.4), life = { 0.9, 1.6 }, size = { 0.06, 0.08, 0.05 }, color = ASH.main, li = 0.7, le = 0, bright = 1, transp = { 0.2, 0.3, 1 }, speed = { 0.2, 0.9 }, spread = 180, acc = V3(0, -1.7, 0), drag = 0.8 })
		-- 들렸다가 덜그럭 내려앉음
		v.hopV = 3.4
		Kit.after(0.3, function()
			Sfx.layer("clank", at, { vol = 0.75, pitch = 0.86 })
			v.shake += 0.05
			ctx.kick(0.3, -1)
			Kit.emit(at - V3(0, 0.2, 0), { tex = "ig_dust", n = 4, box = V3(ctx.half * 1.8, 0.1, 0.7), life = { 0.35, 0.55 }, size = { 0.3, 0.8 }, color = ASH.dust, li = 0.5, transp = { 0.5, 0.65, 1 }, speed = { 1, 3 }, spread = 80, fps = 16 })
		end)
		Kit.after(0.52, function()
			Sfx.layer("clank", at, { vol = 0.35, pitch = 1.05, gap = 0.01 })
		end)
	end,
	step = function(_, v, s)
		v.white = damp(s, 26)
		v.heat = 0.5 * damp(s, 3.4)
		v.lit = 0.32 + 0.68 * math.clamp((s - 0.35) / 1.0, 0, 1)
		v.fire = 0.35 + 0.65 * math.clamp((s - 0.5) / 1.0, 0, 1)
		v.grey = damp(s, 1.7)
		v.dolly = 0.1 * damp(s, 3)
		v.sink = 0.16 * math.sin(math.min(1, s / 1.2) * math.pi)
		v.tilt = 5 * math.exp(-5 * s) * math.sin(s * 22)
	end,
}

-- 하락: 붉게 깜빡이고, 빛이 장비에서 녹아 아래로 흘러내린다
Fx.results.down = {
	tail = 2.1,
	begin = function(ctx, v)
		local at = ctx.C + V3(0, 0.3, 0)
		Sfx.layer("iceCrack", at, { vol = 1, pitch = 0.9 })
		Sfx.layer("shadowB", at, { vol = 1, pitch = 0.9 })
		fissure(ctx, RED, 2, 1.1)
		Kit.after(0.16, function()
			fissure(ctx, RED, 1, 1)
		end)
		Detail.hit(at, UP, RED, 2, { mine = true, normal = UP, spread = 70, s = 0.6 })
		L.distort(at, RED, 5, 0.36, 0.72)
		-- 안으로 꺼지는 고리 둘
		Kit.plane("svd_ring_soft", CFrame.new(at), 6, RED.main, { life = 0.4, from = 1, grow = 0.08, fadeIn = 0.06, bright = 1.6, t0 = 0.3 })
		Kit.after(0.12, function()
			Kit.plane("ig_ring", CFrame.new(at), 4.6, RED.hot, { life = 0.36, from = 1, grow = 0.06, bright = 1.5, t0 = 0.3 })
		end)
		-- 녹아 흐르는 빛: 장비 아래 모서리에서 뚝뚝 → 모루 옆면을 타고 → 바닥에 튐
		Kit.after(0.22, function()
			-- 네 자리에서 매달렸다 떨어지는 줄기(굵기·길이·때가 다 다름) + 사이사이 낱방울. 가지런하면 창살로 보임
			local drips = { { -0.82, 0, 0.2, 0.7 }, { -0.36, 0.16, 0.42, 1.1 }, { 0.2, 0.05, 0.14, 0.6 }, { 0.62, 0.3, 0.3, 0.85 } }
			for _, d in drips do
				local x = ctx.along(d[1] + rng:NextNumber(-0.12, 0.12)).X
				local z = ctx.C.Z - rng:NextNumber(0.82, 1.0)
				local k = d[4]
				Kit.after(d[2], function()
					hotSpot(V3(x, ctx.C.Y, z), RED, 0.5 * k, 0.8)
					St.stream(math.ceil(d[3] * 34), d[3], function()
						return V3(x + rng:NextNumber(-0.05, 0.05) * k, ctx.C.Y + 0.02, z), V3(rng:NextNumber(-0.1, 0.1), rng:NextNumber(-0.5, 0.3), -0.25)
					end, { P = DRIP, w = 0.085 * k, glow = 1.2, lenT = 0.09, minLen = 0.14, maxLen = 0.8, life = { 0.55, 0.95 }, acc = V3(0, -12, 0), dots = 14, land = ctx.R.Y + 0.05, landFx = 0.8 })
				end)
			end
			St.stream(26, 0.95, function()
				local p = ctx.along(rng:NextNumber(-1, 1))
				return V3(p.X, ctx.C.Y + 0.08, ctx.C.Z - rng:NextNumber(0.5, 0.95)), V3(rng:NextNumber(-0.5, 0.5), rng:NextNumber(-1.5, 0.6), rng:NextNumber(-1.3, -0.3))
			end, { P = DRIP, w = 0.055, glow = 1, lenT = 0.07, minLen = 0.12, maxLen = 0.6, life = { 0.6, 0.85 }, acc = V3(0, -17, 0), dots = 16, land = ctx.R.Y + 0.05, landFx = 1 })
			Kit.emit(ctx.C + V3(0, -0.3, -0.95), { tex = "svd_glow", rate = 20, dur = 0.9, box = V3(ctx.half * 1.8, 0.5, 0.1), life = { 0.4, 0.6 }, size = { 0.4, 0.9, 0.2 }, color = { RED.hot, RED.main }, le = 0.35, bright = 1.8, transp = { 0.4, 0.6, 1 }, speed = { 1, 2.6 }, dir = "Bottom", spread = 10, acc = V3(0, -5, 0), z = 0.4 })
			Kit.emit(at, { tex = "svd_dot", rate = 40, dur = 0.9, box = V3(ctx.half * 2, 0.2, 0.9), life = { 0.5, 0.9 }, size = { 0.1, 0.08, 0 }, color = { RED.hot, RED.main }, le = 0.6, bright = 3, transp = { 0.1, 0.5, 0.1, 1 }, speed = { 0.5, 2 }, dir = "Bottom", spread = 40, acc = V3(0, -9, 0), z = 1 })
		end)
		-- 무겁게 주저앉음
		Kit.after(0.3, function()
			v.hopV = 2.4
			v.shake += 0.18
			ctx.kick(0.9, -1)
			Sfx.layer("thump", at, { vol = 0.95, pitch = 0.82, gap = 0.01 })
			Sfx.layer("clank", at, { vol = 0.7, pitch = 0.7, gap = 0.01 })
			steam(at, rgb(92, 52, 48), 0.95, 7, V3(ctx.half * 1.8, 0.2, 0.7), 0.8)
			lowDust(ctx, 0.8, 9, rgb(86, 54, 48))
			Detail.ring(ctx.R + V3(0, 0.08, 0), UP, RED, 7, { life = 0.45, bright = 1.1, tex = "ig_ring", t0 = 0.25 })
		end)
		Kit.after(0.9, function()
			steam(at, ASH.deep, 0.8, 4, V3(ctx.half * 1.6, 0.2, 0.6), 0.5)
		end)
	end,
	step = function(_, v, s)
		local flick = if s < 0.7 then (if math.noise(s * 34, 4) > 0 then 1 else 0.25) else 1
		v.white = 0.5 * damp(s, 9) * flick
		v.heat = 0.95 * damp(s, 1.7) * flick
		v.redHeat = 1
		v.lit = 0.44 + 0.56 * math.clamp((s - 0.8) / 1.1, 0, 1)
		v.fire = 0.4 + 0.6 * math.clamp((s - 0.9) / 1.0, 0, 1)
		v.red = damp(s, 1.6)
		v.dolly = 0.12 * damp(s, 2.4)
		v.sink = 0.22 * math.sin(math.min(1, s / 1.5) * math.pi)
		v.tilt = 7 * math.exp(-4 * s) * math.sin(s * 26)
	end,
}

---------------------------------------------------------------- 파괴 · 보호권이 같이 쓰는 앞부분(터지는 순간까지 똑같아서 정말 부서진 줄 알게)
local BREAK = 0.9
local function crackUp(ctx, v)
	local at = ctx.C + V3(0, 0.45, 0)
	fissure(ctx, RED, 1, 1)
	v.shake += 0.05
	ctx.kick(0.25, 1)
	for j = 2, 3 do
		Kit.after(0.3 * (j - 1), function()
			fissure(ctx, if j == 3 then PALE else RED, j, 1 + 0.15 * j)
			if j == 3 then
				fissure(ctx, RED, 4, 1.3)
			end
			v.shake += 0.045 * j
			ctx.kick(0.22 * j, if j == 2 then -1 else 1)
		end)
	end
	Kit.after(0.72, function()
		Sfx.layer("antic", at, { lead = 0.18, vol = 1.2 })
		St.burst(18, function()
			local d = rng:NextUnitVector()
			d = V3(d.X * 1.3, math.abs(d.Y) + 0.1, d.Z * 0.7 + 0.1)
			return at + d * 3, -d.Unit * 15
		end, { P = RED, w = 0.05, lenT = 0.06, minLen = 0.3, maxLen = 0.9, life = { 0.16, 0.2 }, dots = 8 })
	end)
end
local function crackStep(v, s: number)
	local j = if s < 0.3 then 1 elseif s < 0.6 then 2 else 3
	v.white = 0.25 + 0.22 * j * (0.6 + 0.4 * math.sin(s * 60))
	v.heat = 1
	v.redHeat = 1 - 0.2 * j
	v.lit = 0.16
	v.fire = 0.25
	v.red = 0.3 + 0.2 * j
	v.dolly = 0.14 + 0.035 * j
	v.jitter = 0.012 * j * j
end
-- 터짐: 정수 급 묶음(붉게) + 작은 번쩍 + 공기. back = 되감을 것(오래 떠 있고, 끝내 가라앉는 것은 뺌). 반환: 난 소리들
local function blowUp(ctx, v, back: boolean): { Sound }
	local at = ctx.C + V3(0, 0.45, 0)
	v.hide = true
	v.shake += 0.5
	ctx.kick(2.2, -1)
	local snd = {
		Sfx.layer("shatterBig", at, { vol = 1 }),
		Sfx.layer("shatter", at, { vol = 1 }),
		Sfx.layer("boom", at, { vol = 0.9 }),
		Sfx.layer("anvilBig", at, { vol = 0.7, pitch = 0.75 }),
	}
	ScreenFx.impact(1, RED.main)
	Detail.grand(at, RED, { r = 2.6, lead = 0.01, mine = true, chips = false, wide = false })
	L.impact(at, RED, 0.8, 2)
	L.distort(at, RED, 9, 0.4, 0.5)
	local slow = if back then 2.2 else 0 -- 되감을 불똥은 멈출 때까지 살아 있어야 함
	St.burst(if back then 56 else 44, function()
		return ctx.along(rng:NextNumber(-0.9, 0.9)), St.cone((UP + V3(0, 0, if back then -0.15 else 0.2)).Unit, 74) * (if back then rng:NextNumber(5, 19) else rng:NextNumber(10, 30))
	end, { P = RED, w = 0.055, lenT = 0.06, minLen = 0.3, maxLen = 1.7, life = { 0.4 + slow, 1.1 + slow }, acc = V3(0, if back then -14 else -32, 0), dots = 14, land = ctx.R.Y + 0.05, landFx = 0.7 })
	for q = 1, 2 do
		Kit.after(0.05 * q, function()
			Detail.ring(at, (UP + V3(rng:NextNumber(-0.7, 0.7), 0, rng:NextNumber(-0.5, 0.5))).Unit, RED, 4 + 1.6 * q, { life = (if back then 0.42 else 0.28) + 0.05 * q, tex = "ig_ring", bright = 2 - 0.3 * q, t0 = (if back then 0.42 else 0) + 0.12 * q })
		end)
	end
	Kit.floor("ig_crack_grow", ctx.C, 2.6, RED.main, { life = 1.4, flipT = 0.18, bright = 2.4, fadeOut = 0.9, z = 2 })
	return snd :: any
end

-- 파괴: 쩍 … 쩍 … 쩌적 → 산산조각. 끝나면 모루가 비어 있다
Fx.results.destroyed = {
	tail = 3.4,
	begin = function(ctx, v)
		local at = ctx.C + V3(0, 0.45, 0)
		crackUp(ctx, v)
		Kit.after(BREAK, function()
			blowUp(ctx, v, false)
			shards(ctx, 16, RED)
			Detail.chips(at, nil, RED, 14, { hot = 0, size = 0.55, ground = ctx.R, out = 0.8, up = 0.8 })
			Detail.ring(ctx.R + V3(0, 0.08, 0), UP, RED, 11, { life = 0.5, bright = 1.4, tex = "ig_ring" })
			lowDust(ctx, 1.4, 16, rgb(74, 52, 48))
			-- 그을린 자리와 검은 연기
			Kit.floor("ig_crack_scar", ctx.C, 2.6, RED.dark, { life = 3, fadeIn = 0.2, fadeOut = 0.8, li = 1, z = 1 })
			steam(at, rgb(44, 34, 34), 1.7, 12, V3(ctx.half * 1.6, 0.4, 1), 1.1)
			Kit.after(0.25, function()
				steam(at, rgb(60, 50, 48), 1.5, 8, V3(ctx.half * 1.8, 0.4, 1), 0.7)
			end)
			-- 천천히 내리는 재와 꺼져 가는 불씨
			Kit.emit(at + V3(0, 3, 0), { tex = "svd_dot", rate = 34, dur = 1.6, delay = 0.35, box = V3(8, 1.5, 4), life = { 1.4, 2.2 }, size = { 0.07, 0.09, 0.05 }, color = ASH.main, li = 0.7, bright = 1, transp = { 0.2, 0.2, 1 }, speed = { 0.2, 0.7 }, spread = 180, acc = V3(0, -1.5, 0), drag = 0.6 })
			embers(at, RED, 34, V3(ctx.half * 2.4, 1.2, 2), { delay = 0.2, life = { 1.2, 2.2 }, speed = { 0.4, 1.8 } })
			Kit.after(1.0, function()
				Sfx.layer("knell", at, { vol = 1, pitch = 0.85 })
			end)
		end)
	end,
	step = function(_, v, s)
		if s < BREAK then
			crackStep(v, s)
		else
			local q = s - BREAK
			v.jitter = 0
			v.lit = 1.5 * damp(q, 9) + 0.5 + 0.5 * math.clamp((q - 1.3) / 1.1, 0, 1)
			v.fire = 0.45 + 0.55 * math.clamp((q - 1.3) / 1.1, 0, 1)
			v.red = damp(q, 1.3)
			v.grey = 0.55 * math.clamp(q / 0.5, 0, 1) * math.clamp((2.5 - q) / 0.9, 0, 1)
			v.dolly = 0.2 * damp(q, 4)
			v.sink = 0.2 * math.sin(math.min(1, q / 2) * math.pi)
			v.heat, v.white = 0, 0
		end
	end,
}

---------------------------------------------------------------- 시간 되감기 — 12-24 사용자 「보호권 쓰면 깨졌다가 시간이 되돌아가는 듯한 모션으로 다시 붙는 거, 쉬유유유융 하고」
-- 흐름(fly) → 느려지며 멈춤(slow) → 정지(hold) → 거꾸로 점점 빠르게(back) → 붙는 순간(snap)
-- 불똥·고리·금은 VfxKit.warp 로 온 길을 그대로 되짚고, 입자(먼지·빛가루)는 거꾸로 못 가서 멈췄다 옅어지고 안으로 모이는 입자로 이어받는다
local function reel(fly: number, slow: number, hold: number, back: number, pow: number)
	local tau = fly + slow / 2
	local r = { fly = fly, frozen = fly + slow, turn = fly + slow + hold, back = back, snap = fly + slow + hold + back, tau = tau }
	-- 터진 뒤 q 초 → (그때까지 흐른 「장면 시간」, 지금 빠르기, 되감긴 정도 0~1)
	function r.at(q: number): (number, number, number)
		if q < fly then
			return q, 1, 0
		elseif q < r.frozen then
			local u = (q - fly) / slow
			return fly + slow * (u - u * u / 2), 1 - u, 0
		elseif q < r.turn then
			return tau, 0, 0
		end
		local u = math.clamp((q - r.turn) / back, 0, 1)
		return tau * (1 - u ^ pow), -tau * pow * u ^ (pow - 1) / back, u
	end
	return r
end

local function rewinder(info, r)
	local held: { any } = {}
	local state = 0
	local me = {}
	local function stop()
		if state > 0 and state < 3 then
			local upto = (Kit.warp :: any) and (Kit.warp :: any).upto or 0
			St.purge(upto)
			for _, h in held do
				if h.e.Parent then
					h.e.Parent:Destroy()
				end
			end
		end
		state = 3
		Kit.unwarp()
	end
	info.cleanup = stop -- 건너뛰거나 창을 닫아도 시간은 꼭 되돌린다(ForgeStage.finish)
	function me.step(q: number)
		if state == 3 then
			return
		end
		local _, k, u = r.at(q)
		if state == 0 and q >= r.fly then
			state = 1
			Kit.warp = { k = 1, upto = os.clock() }
			Kit.linger = 0
			for _, d in Kit.folder():GetDescendants() do
				if d:IsA("ParticleEmitter") then
					table.insert(held, { e = d, tr = d.Transparency, f = 1 })
				end
			end
		end
		if state >= 1 then
			(Kit.warp :: any).k = k
			for _, h in held do
				if h.e.Parent then
					h.e.TimeScale = math.max(0, k)
					local f = 1 - math.clamp(u / 0.32, 0, 1)
					if f ~= h.f then
						h.f = f
						local ks = {}
						for _, p in h.tr.Keypoints do
							table.insert(ks, NumberSequenceKeypoint.new(p.Time, 1 - (1 - p.Value) * f))
						end
						h.e.Transparency = NumberSequence.new(ks)
					end
				end
			end
		end
		if q >= r.snap then
			stop()
		end
	end
	return me
end

-- 되감기 동안의 겹(거꾸로가 아니라 지금 흐르는 것): 시간이 멎는 물결 → 안으로 빨려 드는 줄기·점·고리 → 끝에 몰리는 속도선
local function freezeFx(ctx, at: Vector3, P, spots: () -> Vector3)
	L.distort(at, ASH, 17, 0.55, 0.62)
	Detail.ring(at, nil, ASH, 9, { life = 0.34, tex = "ig_ring", bright = 1.1, t0 = 0.45 })
	Sfx.layer("heart", at, { vol = 0.95, pitch = 0.85 })
	for q = 1, 9 do -- 허공에 멎은 조각들이 하나씩 반짝
		Kit.after(0.05 + 0.045 * q, function()
			Kit.emit(spots(), { tex = if q % 2 == 0 then "svd_glint_a" else "svd_glint_b", n = 1, life = 0.26, size = { 0, 0.75, 0.2, 0 }, color = P.hot, le = 0.45, bright = 2.6, rot = { 0, 90 }, z = 2 })
		end)
	end
end
local function suckFx(ctx, at: Vector3, P, S, back: number, k: number)
	local alive, t0 = true, os.clock()
	local function u(): number
		return math.clamp((os.clock() - t0) / back, 0, 1)
	end
	-- 사방에서 장비로: 뒤로 갈수록 가까이서 빠르게
	for part = 0, 2 do
		Kit.after(back * part * 0.3, function()
			if not alive then
				return
			end
			St.stream((26 + 34 * part) * k, back * 0.32, function()
				local d = rng:NextUnitVector()
				d = V3(d.X * 1.5, d.Y * 0.8 + 0.15, d.Z * 0.8 - 0.2)
				local to = ctx.along(rng:NextNumber(-0.9, 0.9))
				local far = 5.4 - 2.2 * u()
				local sp = 7 + 26 * u() ^ 1.5
				return to + d * far, -d * sp
			end, { P = if part == 1 then S else P, w = 0.05, lenT = 0.075, minLen = 0.3, maxLen = 2, life = { 0.13 + 0.16 * (2 - part), 0.17 + 0.2 * (2 - part) }, dots = 10 })
		end)
	end
	for part = 0, 1 do
		Kit.emit(at, { tex = "svd_dot", rate = 60 + 60 * part, dur = back * 0.42, delay = back * 0.45 * part, shape = "Sphere", style = "Surface", inout = "Inward", box = V3(1, 0.75, 0.8) * (10 - 4 * part), life = { 0.34 - 0.1 * part, 0.46 - 0.12 * part }, size = { 0, 0.11, 0.08 }, color = { P.main, S.hot }, le = 0.55, bright = 2.8, transp = { 1, 0.2, 0 }, speed = { 9 + 5 * part, 12 + 6 * part }, z = 1 })
	end
	-- 오므라드는 고리: 기울기·굵기·때가 다 다름
	for q, r in { { 0.18, 8.5, 0.5, "svd_ring_soft", 0.9 }, { 0.4, 7.6, 0.42, "ig_ring", 1.3 }, { 0.58, 6.8, 0.36, "ig_ring", 1.6 }, { 0.74, 5.6, 0.27, "ig_ring", 2 } } do
		Kit.after(back * r[1], function()
			if alive then
				local tilt = CFrame.Angles(math.rad(rng:NextNumber(-24, 24)), 0, math.rad(rng:NextNumber(-20, 20)))
				Kit.plane(r[4], CFrame.new(at) * (if q % 2 == 0 then tilt else tilt * CFrame.Angles(math.rad(-62), 0, 0)), r[2] * (0.7 + 0.3 * k), if q % 2 == 0 then S.main else P.main, { life = r[3], from = 1, grow = 0.1, fadeIn = r[3] * 0.4, bright = r[5], t0 = 0.3, ease = "lin", double = true, spin = -260 })
			end
		end)
	end
	Kit.after(back * 0.72, function()
		if alive then
			L.converge(at, P, 3, 12)
		end
	end)
	Kit.after(back * 0.86, function()
		if alive then
			L.converge(at, S, 2.2, 14)
		end
	end)
	return function()
		alive = false
	end
end
local function backSound(at: Vector3, back: number, k: number)
	Sfx.layer("backWind", at, { lead = back, vol = 1.9 * k, gap = 0.01 })
	Sfx.layer("backSuck", at, { lead = back, vol = 1.5 * k, gap = 0.01 })
	Sfx.layer("backCymbal", at, { lead = back, vol = 1.2 * k, gap = 0.01 })
	local lead = math.min(0.8, back)
	Kit.after(back - lead, function()
		Sfx.layer("backGlass", at, { lead = lead, vol = 1.6 * k, gap = 0.01 })
	end)
end
-- 난 소리를 테이프 늘어지듯 끊음
local function tapeStop(list: { Sound }, t: number)
	for _, s in list do
		if s and s.Parent then
			TweenService:Create(s, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { PlaybackSpeed = 0.12, Volume = 0 }):Play()
		end
	end
end

-- 날아간 길을 그대로 되짚는 조각: 자리가 「장면 시간」만의 함수라 거꾸로 돌리면 정확히 제자리로 맞물린다
-- 되돌아올 때만 가는 꼬리 두 줄(번짐 + 심지)
local function timeShards(ctx, crumbs: number, tau: number)
	local list = {}
	for i, c in chunks(ctx, crumbs, RED) do
		local trails = {}
		local body = c.layers[1].m
		if body then
			for q, w in { { math.min(0.09, c.long * 0.16), 0.66, 0.2 }, { 0.022, 0.15, 0.24 } } do
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				a0.Position, a1.Position = V3(0, w[1], 0), V3(0, -w[1], 0)
				a0.Parent, a1.Parent = body, body
				local tr = Instance.new("Trail")
				tr.Attachment0, tr.Attachment1, tr.Lifetime, tr.MinLength, tr.FaceCamera = a0, a1, w[3], 0.03, true
				tr.Color = ColorSequence.new(Kit.tone(if q == 1 then GOLD.main else PALE.main), Kit.tone(GOLD.deep))
				tr.Transparency = NumberSequence.new(w[2], 1)
				tr.WidthScale = NumberSequence.new(1, 0.2)
				tr.LightEmission, tr.LightInfluence, tr.Brightness = 0.35, 0, if q == 1 then 0.8 else 1.7
				tr.Enabled = false
				tr.Parent = body
				table.insert(trails, tr)
			end
		end
		-- 화면 안에서 멎게: 제자리에서 바깥으로(옆으로 넓게), 몇 개는 카메라 쪽으로
		local rel = c.cf.Position - ctx.C
		local near = i % 5 == 0
		local out = V3(rel.X * rng:NextNumber(0.7, 1.7) + rng:NextNumber(-1.3, 1.3), rng:NextNumber(-0.2, 2.7) + (if c.small then 0.4 else 0), if near then rng:NextNumber(-4.4, -2.4) else rng:NextNumber(-1.8, 1.4))
		if c.small then
			out *= rng:NextNumber(1, 1.5)
		end
		table.insert(list, { c = c, out = out, trails = trails, axis = rng:NextUnitVector(), spin = rng:NextNumber(1.6, 5) * (if c.small then 2 else 1), seed = rng:NextNumber(0, 99) })
	end
	local full = 1 - math.exp(-6 * tau)
	local me = {}
	local function far(t: number): number
		return (1 - math.exp(-6 * t)) / full
	end
	function me.at(i: number, t: number): Vector3
		local e = list[i]
		return e.c.cf.Position + e.out * far(t) + V3(0, -2.6 * t * t, 0)
	end
	function me.spot(): Vector3
		if #list == 0 then -- 건너뛰어 이미 치워짐
			return ctx.C
		end
		return me.at(rng:NextInteger(1, #list), tau)
	end
	function me.step(t: number, gold: number, coming: boolean, clock: number)
		local hot = 1 - 0.82 * math.clamp(t / tau, 0, 1)
		local c1, c2 = Kit.tone(RED.main:Lerp(rgb(255, 96, 20), gold)), Kit.tone(RED.hot:Lerp(GOLD.main, gold)) -- 샛노랗게 타지 않게 주황 쪽
		local away = math.clamp(t / tau, 0, 1)
		for i, e in list do
			local hang = V3(math.noise(clock * 1.7, e.seed), math.noise(clock * 1.5, e.seed + 9), 0) * 0.08 * away
			local cf = CFrame.new(me.at(i, t) + hang) * CFrame.fromAxisAngle(e.axis, e.spin * far(t)) * e.c.cf.Rotation
			for q, l in e.c.layers do
				if l.m then
					l.m.CFrame = cf
					if q == 2 then
						l.m.Color = c1
						l.m.Transparency = 1 - (1 - l.t) * hot
					elseif q == 3 then
						l.m.Color = c2
						l.m.Transparency = 1 - math.clamp(hot + 0.35 * gold, 0, 1)
					end
				end
			end
			for _, tr in e.trails do
				tr.Enabled = coming
			end
		end
	end
	function me.clear()
		for _, e in list do
			dropChunk(e.c)
		end
		table.clear(list)
	end
	return me
end

-- 붙은 자리마다 금빛 이음새가 남았다 아묾(장비 위에 붙어 움직임)
local function seams(ctx, n: number, life: number)
	for q = 1, n do
		local u = -0.86 + 1.72 * (q - 0.5) / n + rng:NextNumber(-0.06, 0.06)
		Kit.after(0.02 * q, function()
			local c = ctx.along(u) + V3(0, 0.05, -0.05)
			local w = rng:NextNumber(0.75, 1.15)
			local lean = if q % 2 == 0 then 1 else -1
			local a, b = c + V3(-0.17 * lean * w, 0.015, 0.15), c + V3(0.17 * lean * w, 0.015, -0.13)
			Kit.bolt(a, b, rgb(255, 86, 16), 0.024, 0.035, life * w, 1)
			Kit.emit(c, { tex = "svd_glow", n = 1, life = life * w, size = { 0.3, 0.6, 0.3 }, color = GOLD.main, le = 0.35, bright = 1.4, transp = { 0.5, 0.7, 1 }, z = 0.7 })
			if q % 2 == 0 then
				Detail.glints(c, PALE, 2, 0.4, { size = 0.5, dur = 0.3 })
			end
		end)
	end
end

-- 붙는 순간: 챙 — 한 번 크게 번쩍하고 여러 겹이 어긋나게 퍼짐
local function joinFx(ctx, v, k: number)
	local at = ctx.C + V3(0, 0.45, 0)
	Sfx.layer("anvilA", at, { vol = 1.15 * k, pitch = 1.12 })
	Sfx.layer("clank", at, { vol = 0.9 * k, pitch = 1.1 })
	Sfx.layer("handBell", at, { vol = 1 * k, pitch = 1.05 })
	Sfx.layer("shimmer", at, { vol = 0.9 * k, gap = 0.01 })
	Kit.after(0.22, function()
		Sfx.layer("chime", at, { vol = 0.9 * k, pitch = 0.9 })
	end)
	v.shake += 0.3 * k
	ctx.kick(1.7 * k, 1)
	v.hopV = 2.2 * k
	v.pulse = 5 * k
	ScreenFx.impact(0.55 * k, GOLD.main)
	L.impact(at, GOLD, 0.5 * k, 1)
	Detail.hit(at, UP, GOLD, 3, { mine = true, normal = UP, spread = 78, s = 0.7 * k, clumps = 2 })
	for u = -1, 1, 0.4 do
		hotSpot(ctx.along(u), if math.abs(u) < 0.5 then PALE else GOLD, 0.6 * k, 0.4)
	end
	for q = -1, 1, 2 do -- 장비를 따라 양옆으로 달리는 빛
		St.burst(math.floor(8 * k), function()
			return at + V3(q * 0.2, 0.05, 0), V3(q * rng:NextNumber(9, 22), rng:NextNumber(0.4, 3), rng:NextNumber(-1.5, 1.5))
		end, { P = PALE, w = 0.05, lenT = 0.07, minLen = 0.4, maxLen = 1.8, life = { 0.12, 0.26 }, drag = 3, dots = 14 })
	end
	Detail.ring(ctx.C + V3(0, 0.06, 0), UP, GOLD, 6.4 * k, { life = 0.36, tex = "ig_ring", bright = 1.5, t0 = 0.2 })
	Kit.after(0.07, function()
		Detail.ring(at, nil, PALE, 4.4 * k, { life = 0.32, tex = "svd_ring_soft", bright = 1.4, t0 = 0.3 })
		Detail.needles(at, UP, PALE, 14, { spread = 70, speed = 36, k = 0.5 })
	end)
	embers(at + V3(0, 0.4, 0), GOLD, math.floor(26 * k), V3(ctx.half * 2, 0.5, 1), { delay = 0.1, life = { 0.8, 1.7 }, speed = { 0.4, 1.8 }, spread = 60, acc = V3(0, 1.4, 0) })
end

-- 보호권(파괴를 막음): 정말로 산산조각 → 시간이 멎음 → 온 길 그대로 거꾸로 → 챙, 다시 붙음
local G = reel(0.3, 0.22, 0.5, 1.12, 2.5)
Fx.results.guarded = {
	tail = BREAK + G.snap + 1.75,
	begin = function(ctx, v, info)
		local at = ctx.C + V3(0, 0.45, 0)
		crackUp(ctx, v)
		local snd: { Sound } = {}
		local bits, over, stopSuck = nil :: any, false, nil :: any
		local re = rewinder(info, G)
		local undo = info.cleanup
		info.cleanup = function()
			over = true
			undo()
			if bits then
				bits.clear()
				bits = nil
			end
			if stopSuck then
				stopSuck()
			end
			v.time, v.roll = 1, 0
		end
		local mark = 0
		local function cue(n: number, ok: boolean): boolean
			if ok and mark < n then
				mark = n
				return true
			end
			return false
		end
		info.drive = function(s: number, clock: number)
			local q = s - BREAK
			if over or q < 0 then
				return
			end
			if cue(1, true) then
				Kit.linger = 2.4
				snd = blowUp(ctx, v, true)
				bits = timeShards(ctx, 16, G.tau)
				embers(at, RED, 40, V3(ctx.half * 2.2, 0.8, 1.4), { life = { 1.6, 2.4 }, speed = { 3, 9 }, spread = 180, acc = V3(0, -1, 0) })
			end
			if cue(2, q >= G.fly) then
				tapeStop(snd, G.frozen - G.fly)
			end
			re.step(q)
			if cue(3, q >= G.frozen - 0.05) then
				freezeFx(ctx, at, PALE, bits.spot)
			end
			if cue(4, q >= G.turn) then
				backSound(at, G.back, 1)
				stopSuck = suckFx(ctx, at, GOLD, PALE, G.back, 1)
			end
			local tau, k, u = G.at(q)
			if bits then
				bits.step(tau, math.clamp(u * 1.6, 0, 1), k < -0.05, clock)
			end
			if cue(5, q >= G.snap) then
				bits.clear()
				bits = nil
				v.hide = false
				joinFx(ctx, v, 1)
				seams(ctx, 7, 1.0)
			end
		end
	end,
	step = function(_, v, s, info)
		if s < BREAK then
			crackStep(v, s)
			return
		end
		local q = s - BREAK
		local _, k, u = G.at(q)
		v.jitter, v.redHeat = 0, 0
		if q < G.snap then
			local cold = math.clamp((q - G.fly) / 0.16, 0, 1) * (1 - math.clamp(u * 1.5, 0, 1))
			v.heat, v.white = 0, 0
			v.time = math.clamp(math.abs(k) * 1.4, 0, 1)
			v.grey = cold
			v.red = 0.8 * damp(q, 3) * (1 - cold)
			v.lit = 1.3 * damp(q, 9) + 0.62 - 0.12 * cold + 0.1 * u
			v.fire = 0.6 + 0.6 * u
			v.dolly = 0.2 * damp(q, 6) + 0.02 * cold + 0.17 * u ^ 2.4
			v.roll = -1.6 * u ^ 2.4
			if q > G.fly and u == 0 then
				v.shake = 0 -- 멎은 동안은 카메라도 숨을 참음
			elseif u > 0 then
				v.shake = 0.07 * u * u
			end
		else
			local z = q - G.snap
			v.time, v.grey, v.red = 1, 0, 0
			v.white = damp(z, 3)
			v.heat = damp(z, 1.5)
			v.lit = 1 + 0.35 * damp(z, 5)
			v.fire = 1 + 0.8 * damp(z, 2)
			v.dolly = 0.03 + 0.16 * damp(z, 5)
			v.roll = -1.6 * math.exp(-10 * z)
		end
	end,
}

-- 하락을 막음(머큐리얼 리퀴드): 흘러내리던 빛이 멎고, 거꾸로 타고 올라가 다시 스밈
local H = reel(0.62, 0.2, 0.34, 0.86, 2.2)
Fx.results.held = {
	tail = H.snap + 1.4,
	begin = function(ctx, v, info)
		local at = ctx.C + V3(0, 0.45, 0)
		Kit.linger = 2
		Fx.results.down.begin(ctx, v, info)
		local over, stopSuck = false, nil :: any
		local re = rewinder(info, H)
		local undo = info.cleanup
		info.cleanup = function()
			over = true
			undo()
			if stopSuck then
				stopSuck()
			end
			v.time, v.roll = 1, 0
		end
		local mark = 0
		local function cue(n: number, ok: boolean): boolean
			if ok and mark < n then
				mark = n
				return true
			end
			return false
		end
		info.drive = function(s: number)
			if over then
				return
			end
			re.step(s)
			if cue(1, s >= H.frozen - 0.05) then
				freezeFx(ctx, at, PALE, function()
					return ctx.along(rng:NextNumber(-1, 1)) + V3(0, -rng:NextNumber(0.3, 2), -1)
				end)
			end
			if cue(2, s >= H.turn) then
				backSound(at, H.back, 0.8)
				stopSuck = suckFx(ctx, at, GOLD, PALE, H.back, 0.6)
			end
			if cue(3, s >= H.snap) then
				joinFx(ctx, v, 0.75)
			end
		end
	end,
	step = function(ctx, v, s, info)
		if s < H.fly then
			Fx.results.down.step(ctx, v, s, info)
			return
		end
		local _, k, u = H.at(s)
		if s < H.snap then
			local cold = math.clamp((s - H.fly) / 0.16, 0, 1) * (1 - math.clamp(u * 1.5, 0, 1))
			v.time = math.clamp(math.abs(k) * 1.4, 0, 1)
			v.grey, v.red = 0.8 * cold, 0.35 * (1 - u)
			v.redHeat = 1 - u
			v.heat = 0.35 + 0.65 * u ^ 1.6
			v.white = 0.7 * u ^ 3
			v.lit = 0.55 + 0.15 * u
			v.fire = 0.5 + 0.6 * u
			v.dolly = 0.05 + 0.13 * u ^ 2.2
			v.roll = -1.2 * u ^ 2.2
			v.tilt = 0
			v.shake = if u == 0 then 0 else 0.05 * u * u
		else
			local z = s - H.snap
			v.time, v.grey, v.red, v.redHeat, v.sink = 1, 0, 0, 0, 0
			v.white = 0.8 * damp(z, 3.4)
			v.heat = damp(z, 1.7)
			v.lit = 1 + 0.25 * damp(z, 5)
			v.fire = 1 + 0.5 * damp(z, 2)
			v.dolly = 0.02 + 0.13 * damp(z, 5)
			v.roll = -1.2 * math.exp(-10 * z)
		end
	end,
}

return Fx
