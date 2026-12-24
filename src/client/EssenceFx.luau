-- 정수 강화의 겹(12-24): 빛 씨앗 한 번 꽂힘 · 숨 멎기 · 정적 · 결과 네 가지. 무대는 EssenceStage
--   사용자 「대장간처럼 성공 실패를 느낌으로 · 터졌다가 보호권으로 다시 슈우우웅 돌아와 깨진 조각이 붙는 거 · 전체적으로 대장간 느낌에 정수 버전으로」
--   → 만드는 법은 VFX_GUIDE 2-2장 그대로(어긋나는 겹 · 물건 자체가 변함 · 빛의 방향 · 진짜 조각). 쇠 대신 빛, 불똥 대신 빛방울, 망치 대신 빛 씨앗
--     성공 = 위로 솟고 빛 꽃이 피며 띵 · 그대로 = 빛이 빠져나가 잿빛으로 · 파괴 = 금이 세 번 → 산산조각, 연기만 오름 · 보호권 = 똑같이 깨졌다가 시간이 거꾸로
--   12-24 낮 「더 좋게, 더 화려하고 레이어도 여러 겹, 최종 콘텐츠」: 정수 뒤 후광 · 바닥 문양 · 떠오르는 돌 · 물드는 촛불(EssenceHalo·EssenceStage) + 감아 도는 빛 띠 · 도는 빛 · 겉 파동
--   색: 그 정수의 색(ctx.P) + 아델린의 빛(흰금). 대장간과 같은 부품은 ForgeFx.kit 을 씀
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VfxAssets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local Kit = require(script.Parent.VfxKit)
local L = require(script.Parent.VfxLayers)
local Detail = require(script.Parent.VfxDetail)
local St = require(script.Parent.VfxStreak)
local Sfx = require(script.Parent.Sfx)
local ScreenFx = require(script.Parent.ScreenFx)
local BoxClient = require(script.Parent.BoxClient)
local ForgeFx = require(script.Parent.ForgeFx)

local Fx = {}
local V3 = Vector3.new
local UP = V3(0, 1, 0)
local rgb = Color3.fromRGB
local rng = Random.new()
local F = ForgeFx.kit
local LIGHT, ASH, GOLD = ForgeFx.PALE, ForgeFx.ASH, ForgeFx.GOLD
local damp = F.damp

-- 구 겉의 아무 자리(카메라 쪽을 조금 더)
local function skinAt(ctx, k: number?): (Vector3, Vector3)
	local d = rng:NextUnitVector()
	d = V3(d.X, d.Y, d.Z - 0.35).Unit
	return ctx.at() + d * ctx.r * (k or 1), d
end

---------------------------------------------------------------- 큰 부품: 빛기둥 · 겉 파동 · 감아 도는 빛 띠 · 둘레를 도는 빛 · 문양 찍기
-- 위로 솟는 빛기둥(번짐·몸·심지)
local function pillar(at: Vector3, cols: { any }, W: number, life: number)
	local h = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = CFrame.new(at) })
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = V3(0, -1.2, 0), V3(0, 8, 0)
	a0.Parent, a1.Parent = h, h
	local beams = {}
	for q, d in cols do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = a0, a1, true, 10
		b.Texture = VfxAssets.tex.glow.id
		b.TextureMode = Enum.TextureMode.Stretch
		b.Color = ColorSequence.new(d[1])
		b.LightEmission, b.LightInfluence, b.Brightness, b.ZOffset = 0.35, 0, d[4], -1.4 + q * 0.1
		b.Parent = a0
		table.insert(beams, { b = b, w = d[2], t = d[3] })
	end
	Kit.run(life, function(_, t)
		local open = 1 - math.exp(-16 * t)
		local shut = math.clamp((life - t) / (life * 0.72), 0, 1)
		for _, e in beams do
			e.b.Width0, e.b.Width1 = e.w * open * (0.3 + 0.7 * shut) * W, e.w * open * (0.15 + 0.5 * shut) * W
			local tr = 1 - (1 - e.t) * shut
			e.b.Transparency = Kit.seq({ { 0, 1 }, { 0.14, tr }, { 0.5, tr + (1 - tr) * 0.4 }, { 1, 1 } })
		end
	end, function()
		h:Destroy()
	end)
end

-- 겉 파동: 정수와 같은 구가 퍼지거나(from < to) 오므라든다(from > to). 테만 보이는 얇은 막
local function pulse(ctx, col: Color3, from: number, to: number, life: number, t0: number, o)
	o = o or {}
	local src = ReplicatedStorage.VFX.Essence.shell
	local m = src:Clone()
	m.Anchored, m.CanCollide, m.CanQuery, m.CanTouch, m.CastShadow = true, false, false, false, false
	m.Material, m.Color = Enum.Material.ForceField, Kit.tone(col)
	local off = src:GetAttribute("Off") :: Vector3
	local fixed = o.at
	m.Parent = Kit.folder()
	Kit.run(life, function(u)
		local e = if o.ease == "in" then u ^ 2.2 else 1 - (1 - u) ^ 3
		local k = (from + (to - from) * e) * ctx.r
		m.Size = src.Size * k
		m.CFrame = CFrame.new(fixed or ctx.at()) * CFrame.new(off * k)
		m.Transparency = 1 - (1 - t0) * (if o.ease == "in" then math.min(1, u * 5) else (1 - u) ^ 1.4)
	end, function()
		m:Destroy()
	end)
end

-- 감아 도는 빛 띠(12-24 사용자가 별로라 한 「꽃잎처럼 솟는 모양」을 대신함 — 끝이 뚝 잘려 보였음)
--   줄마다 세 겹(넓은 번짐 · 띠 · 심지)이고 양 끝이 가늘게 스러진다. 아래에서 나와 정수를 감싸고 위에서 한 점으로 모임
--   o: P · W · n 줄 수 · life · delay · down 위에서 아래로 · escape 모이지 않고 넓게 풀려 달아남 · dim 옅게
local function coil(ctx, o)
	local W, life = o.W or 1, o.life or 0.95
	for i = 1, o.n do
		Kit.after((o.delay or 0) + 0.04 * (i - 1), function()
			local Q = if i % 3 == 0 then (o.S or LIGHT) else o.P
			local h = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = CFrame.new(ctx.at()) })
			local dim = if o.dim then 0.3 else 0
			for q, d in { { 0.34, 0.86, Q.deep:Lerp(Q.main, 0.5), 0.7 }, { 0.1, 0.66, Q.main, 0.8 }, { 0.026, 0.15, Q.main:Lerp(Q.hot, 0.45), 1.3 } } do
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				a0.Position, a1.Position = V3(0, d[1] * W, 0), V3(0, -d[1] * W, 0)
				a0.Parent, a1.Parent = h, h
				local tr = Instance.new("Trail")
				tr.Attachment0, tr.Attachment1, tr.Lifetime, tr.MinLength, tr.FaceCamera = a0, a1, life * 0.55, 0.02, true
				tr.Color = ColorSequence.new(Kit.tone(d[3]), Kit.tone(Q.deep:Lerp(d[3], 0.5)))
				local t = d[2] + (1 - d[2]) * dim
				tr.Transparency = Kit.seq({ { 0, t }, { 0.55, t + (1 - t) * 0.4 }, { 1, 1 } })
				tr.WidthScale = Kit.seq({ { 0, 0.05 }, { 0.16, 1 }, { 1, 0 } })
				tr.Texture = if q <= 2 then VfxAssets.tex.glow.id else ""
				tr.TextureMode = Enum.TextureMode.Stretch
				tr.LightEmission, tr.LightInfluence, tr.Brightness = 0.12, 0, d[4] -- 겹치면 하얗게 뭉개지므로 어둡게 깔고 심지만 밝게
				tr.Parent = h
			end
			local em = {}
			for q, d in { { "svd_glow", 16, 0.12, 0.28 * W, 0 }, { "svd_dot", 46, 0.8, 0.075, 0.9 } } do
				local e = Instance.new("ParticleEmitter")
				e.Texture = VfxAssets.tex[d[1]].id
				e.Rate, e.Lifetime, e.Speed = d[2] * (if o.dim then 0.5 else 1), NumberRange.new(d[3] * 0.6, d[3]), NumberRange.new(d[5] * 0.2, d[5])
				e.SpreadAngle, e.Acceleration, e.Drag = Vector2.new(180, 180), V3(0, if q == 2 then -1.2 else 0, 0), 0.8
				e.Size = Kit.seq(if q == 1 then { d[4], d[4] * 0.5 } else { d[4], d[4] * 0.8, 0 })
				e.Color = if q == 1 then ColorSequence.new(Q.main) else ColorSequence.new(Q.hot, Q.main)
				e.LightEmission, e.LightInfluence, e.Brightness = 0.25, 0, if q == 1 then 0.9 else 2.2
				e.Transparency = Kit.seq(if q == 1 then { 0.6, 1 } else { 0.1, 0.6, 0.1, 1 })
				e.Parent = h
				em[q] = e
			end
			local a0 = i / o.n * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
			local dir = if i % 2 == 0 then 1 else -1
			local lean = CFrame.Angles(rng:NextNumber(-0.2, 0.2), 0, rng:NextNumber(-0.24, 0.24))
			local fat = rng:NextNumber(1.32, 1.72)
			Kit.run(life, function(u)
				local e = 1 - (1 - u) ^ 1.7
				local r, y
				if o.escape then
					r, y = ctx.r * (0.5 + 2.1 * e), ctx.r * (-0.5 + 4.6 * e)
				else
					local v = if o.down then 1 - e else e
					r = ctx.r * (0.22 + (fat - 0.22) * math.sin(math.clamp(e * 1.04, 0, 1) * math.pi) ^ 0.75)
					y = ctx.r * (-1.35 + 2.95 * v)
				end
				local a = a0 + dir * e * math.pi * (if o.escape then 2 else 3.1)
				h.CFrame = CFrame.new(ctx.at()) * lean * CFrame.new(math.cos(a) * r, y, math.sin(a) * r)
			end, function()
				for _, e in em do
					e.Enabled = false
				end
				Kit.run(life * 0.6 + 0.4, function() end, function()
					h:Destroy()
				end)
			end)
		end)
	end
end

-- 둘레를 도는 빛 알갱이: 넓게 돌다가 조여 들어 정수에 스민다(끝나는 순간 하나씩 반짝)
local function orbiters(ctx, P, n: number, dur: number, delay: number)
	Kit.after(delay, function()
		for i = 1, n do
			local h = Kit.part({ Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = Kit.tone(P.hot), Size = V3(1, 1, 1) * 0.1, CFrame = CFrame.new(ctx.at()) })
			h.Material = Enum.Material.Neon
			for q, d in { { 0.1, 0.5, P.main }, { 0.024, 0.1, P.main:Lerp(P.hot, 0.4) } } do
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				a0.Position, a1.Position = V3(0, d[1], 0), V3(0, -d[1], 0)
				a0.Parent, a1.Parent = h, h
				local tr = Instance.new("Trail")
				tr.Attachment0, tr.Attachment1, tr.Lifetime, tr.MinLength, tr.FaceCamera = a0, a1, 0.34, 0.02, true
				tr.Color, tr.Transparency = ColorSequence.new(Kit.tone(d[3])), NumberSequence.new(d[2], 1)
				tr.WidthScale = NumberSequence.new(1, 0)
				tr.LightEmission, tr.LightInfluence, tr.Brightness = 0.12, 0, if q == 1 then 0.8 else 1.5
				tr.Parent = h
			end
			local g = Instance.new("ParticleEmitter")
			g.Texture, g.Rate, g.Lifetime, g.Speed, g.LockedToPart = VfxAssets.tex.svd_glow.id, 24, NumberRange.new(0.14), NumberRange.new(0), true
			g.Size, g.Color, g.LightEmission, g.LightInfluence, g.Brightness, g.Transparency = Kit.seq(0.55), ColorSequence.new(P.main), 0.3, 0, 1, Kit.seq({ 1, 0.45, 1 })
			g.Parent = h
			local plane = CFrame.Angles(math.rad(-60 + 120 * (i - 0.5) / n + rng:NextNumber(-10, 10)), 0, math.rad(rng:NextNumber(-26, 26)))
			local a0, dir = i / n * math.pi * 2, if i % 2 == 0 then 1 else -1
			Kit.run(dur, function(u)
				local r = ctx.r * (2.7 - 1.62 * u ^ 1.6) * math.min(1, u * 6 + 0.35)
				local a = a0 + dir * (u * 5.2 + u * u * 6.4)
				h.CFrame = CFrame.new(ctx.at()) * plane * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r)
			end, function()
				local p = h.Position
				h.Transparency = 1
				g.Enabled = false
				Detail.pin(p, P, 0.7, { lines = true, life = 0.06 })
				Detail.ring(p, (p - ctx.at()).Unit, P, 1.3, { life = 0.22, tex = "ig_ring", bright = 1.8 })
				Kit.run(0.4, function() end, function()
					h:Destroy()
				end)
			end)
		end
	end)
end

-- 신전 문양을 허공에 찍음(카메라를 보고 커지거나 오므라듦)
local function stamp(ctx, tex: string, size: number, col: Color3, life: number, from: number, to: number, o)
	o = o or {}
	local at = o.at or ctx.at()
	local toward = (ctx.cam() - at).Unit
	return Kit.board(tex, at + toward * (o.z or -1.2), size, col, { life = life, from = from, grow = to, fadeIn = o.fadeIn, fadeOut = o.fadeOut or life * 0.6, t0 = o.t0 or 0.15, bright = o.bright or 2, spin = o.spin or 30, double = true, canvas = 1024, ease = o.ease })
end

-- 기울어진 채 퍼지는 신전 문양 바퀴(크게 퍼지는 민무늬 고리는 굵은 띠로 보여서 문양으로 바꿈)
local function wheel(at: Vector3, normal: Vector3, tex: string, size: number, col: Color3, life: number, o)
	o = o or {}
	local n = normal.Unit
	local ref = if math.abs(n.Y) > 0.9 then V3(0, 0, 1) else UP
	local u = (ref - n * ref:Dot(n)).Unit
	return Kit.plane(tex, CFrame.fromMatrix(at, n:Cross(u), n, u), size, col, { life = life, from = o.from or 0.25, grow = o.grow or 1, fadeOut = life * 0.6, t0 = o.t0 or 0.05, bright = o.bright or 2.2, spin = o.spin, double = true, canvas = 1024, z = 1 })
end

-- 바닥 문양의 테를 따라 빛이 솟음
local function ringRise(ctx, P, rad: number, n: number, up: number)
	St.burst(n, function()
		local a = rng:NextNumber(0, 6.28)
		return ctx.R + V3(math.cos(a) * rad, 0.3, math.sin(a) * rad), V3(0, rng:NextNumber(0.45, 1) * up, 0)
	end, { P = P, w = 0.04, lenT = 0.09, minLen = 0.25, maxLen = 1.1, life = { 0.35, 0.7 }, drag = 1.6, dots = 8 })
end
-- 촛불마다 확 일렁임
local function candles(ctx, P, n: number, up: number)
	for _, p in ctx.wicks do
		Kit.emit(p, { tex = "svd_dot", n = n, box = V3(0.8, 0.5, 0.8), life = { 0.4, 0.9 }, size = { 0.04, 0.08, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3, speed = { up * 0.4, up }, spread = 26, drag = 1, acc = V3(0, 1, 0), z = 0.5 })
		Kit.emit(p + V3(0, 0.1, 0), { tex = "svd_glow", n = 1, life = 0.3, size = { 0.8, 2, 1 }, color = P.main, le = 0.4, bright = 1.2, transp = { 0.7, 0.8, 1 } })
	end
end

---------------------------------------------------------------- 빛 씨앗 한 번 꽂힘(망치 한 번)
-- at: 닿은 자리 · dir: 날아온 쪽(정수 → 씨앗) · o: { i 몇 번째, k 세기, last 마지막, big 긴 판 }
function Fx.strike(ctx, at: Vector3, dir: Vector3, o)
	local E = ctx.P
	local k, i, last = o.k, o.i, o.last
	local c = ctx.at()
	-- 소리: 낮은 쿵 + 뒤로 갈수록 높아지는 종
	Sfx.layer("thump", c, { vol = if last then 1 else 0.45 + 0.1 * i, pitch = if last then 0.9 else 1.15, gap = 0.01 })
	if last then
		Sfx.layer("boom", c, { vol = 0.75 })
		Sfx.layer("handBell", c, { vol = 1.15, pitch = 0.42, gap = 0.01 })
		Sfx.layer("chime", c, { vol = 1, pitch = 0.7 })
		Sfx.layer("shimmer", c, { vol = 1, pitch = 0.8, gap = 0.01 })
	else
		Sfx.layer("handBell", c, { vol = 0.75 + 0.07 * i, pitch = ({ 0.5, 0.56, 0.63, 0.75 })[i] or 0.75, gap = 0.01 })
		Sfx.layer("shimmer", c, { vol = 0.4 + 0.1 * i, pitch = 1 + 0.08 * i, gap = 0.01 })
	end
	-- ① 닿은 자리: 번쩍·별·빗살(작게) + 남아서 가라앉는 빛
	L.impact(at, E, (if last then 0.55 else 0.32) * k, 1)
	Detail.hit(at, dir, LIGHT, 2, { mine = true, normal = dir, spread = 74, s = (if last then 0.8 else 0.48) * k, clumps = 0 })
	F.hotSpot(at, E, if last then 1.6 else 0.9, if last then 0.9 else 0.5)
	-- ② 빛방울 세 무리: 닿은 면을 따라 납작하게 → 반대편으로 뚫고 나가는 정수 빛 → 그릇으로 떨어지는 굵은 방울
	local side = dir:Cross(if math.abs(dir.Y) > 0.9 then V3(0, 0, 1) else UP).Unit
	local up2 = side:Cross(dir).Unit
	local n = if last then 40 else 16 + 4 * i
	St.burst(n, function()
		local a = rng:NextNumber(0, 6.28)
		local d = side * math.cos(a) + up2 * math.sin(a)
		return at + d * 0.2, (d + dir * rng:NextNumber(0.05, 0.6)) * rng:NextNumber(7, if last then 27 else 18) * k
	end, { P = LIGHT, w = 0.042, glow = 0.8, lenT = 0.06, minLen = 0.25, maxLen = 1.4, life = { 0.14, 0.38 }, drag = 3, acc = V3(0, -8, 0), dots = 12 })
	Kit.after(0.02, function()
		St.burst(math.floor(n * 0.75), function()
			return c - dir * ctx.r * 0.7, St.cone(-dir, 52) * rng:NextNumber(6, if last then 24 else 15) * k
		end, { P = E, w = 0.055, glow = 1, lenT = 0.06, minLen = 0.3, maxLen = 1.5, life = { 0.25, 0.6 }, drag = 2.2, acc = V3(0, -6, 0), dots = 18 })
	end)
	Kit.after(0.035, function()
		St.burst(if last then 12 else 5, function()
			local a = rng:NextNumber(0, 6.28)
			return c + V3(math.cos(a), -0.75, math.sin(a)) * ctx.r * 0.75, V3(math.cos(a) * 1.8, rng:NextNumber(1, 3.4), math.sin(a) * 1.2)
		end, { P = E, w = 0.075, glow = 1, lenT = 0.05, minLen = 0.14, maxLen = 0.4, life = { 0.5, 0.8 }, acc = V3(0, -22, 0), dots = 22, land = ctx.C.Y - 0.1, landFx = 0.8 })
	end)
	-- ③ 물결: 정수 둘레를 훑는 고리 둘(시차, 기울기 다르게) + 그릇 위 고리
	Detail.ring(c, dir, E, ctx.r * (if last then 5 else 3.2) * k, { life = 0.24, bright = 2, tex = "ig_ring" })
	Kit.after(0.045, function()
		if last then
			wheel(c, dir + side * 0.45, "ess_halo_a", ctx.r * 6.4 * k, LIGHT.main, 0.42, { spin = 60 })
			wheel(c, dir - side * 0.7, "ess_halo_b", ctx.r * 5 * k, E.main, 0.36, { spin = -80 })
		else
			Detail.ring(c, (dir + side * 0.45).Unit, LIGHT, ctx.r * 3.8 * k, { life = 0.3, tex = "ig_ring", bright = 1.6, t0 = 0.25 })
		end
	end)
	Kit.after(0.06, function()
		Detail.ring(ctx.C + V3(0, 0.06, 0), UP, E, (if last then 5 else 2.8) * k, { life = 0.3, tex = "ig_ring", bright = 1.5, t0 = 0.25 })
	end)
	-- 겉 파동 두 겹 + 바닥 문양이 켜지며 빛이 솟음 + 촛불이 일렁임
	pulse(ctx, E.main, 1.02, if last then 3.2 else 1.45 + 0.12 * i, if last then 0.5 else 0.32, 0.3)
	Kit.after(0.05, function()
		pulse(ctx, LIGHT.main, 1.02, if last then 4.6 else 1.8 + 0.15 * i, if last then 0.62 else 0.4, 0.5)
		ringRise(ctx, if i % 2 == 0 then LIGHT else E, ({ 2.6, 3.9, 6.0, 3.9 })[i] or 5, if last then 30 else 12 + 4 * i, if last then 15 else 7 + i)
		candles(ctx, LIGHT, if last then 12 else 4 + i, if last then 5 else 2.4)
	end)
	-- ④ 제단이 받아 낸 힘: 받침에서 떨어지는 먼지, 바닥 먼지
	Kit.after(0.05, function()
		for s = -1, 1, 2 do
			Kit.emit(ctx.C + V3(s * 0.9, -0.55, -0.9), { tex = "ig_dust", n = if last then 4 else 2, box = V3(0.9, 0.1, 0.4), life = { 0.4, 0.7 }, size = { 0.3, 0.9 }, color = E.dust, li = 0.5, bright = 1, transp = { 0.5, 0.65, 1 }, speed = { 0.6, 2 }, dir = "Bottom", spread = 40, acc = V3(0, -3, 0), fps = 16 })
		end
		if last or i >= 3 then
			F.lowDust(ctx, if last then 1.1 else 0.55, if last then 12 else 7, rgb(78, 76, 88))
		end
	end)
	-- ⑤ 여운: 겉에서 떠오르는 빛가루
	Kit.after(0.08, function()
		F.embers(c, E, if last then 34 else 10 + 3 * i, V3(1, 1, 1) * ctx.r * 2.1, { speed = { 0.4, 1.8 }, spread = 180, acc = V3(0, 0.9, 0) })
	end)
	Kit.flash(at + V3(0, 0.4, -0.7), LIGHT.main, if last then 14 else 9, if last then 0.12 else 0.07, if last then 2.2 else 1.5)
	if last then
		L.distort(c, E, 7 * k, 0.34, 0.62)
		ScreenFx.impact(0.75, LIGHT.main)
		-- 마지막만: 위에서 아래로 꿰뚫는 빛줄기 · 옆으로 찢는 빛 · 정수 전체가 확 타오름 · 늦은 고리와 두 번째 물결
		ctx.blast(1)
		pillar(c, { { E.main, 5, 0.62, 1.4 }, { LIGHT.main, 1.5, 0.45, 2 }, { LIGHT.hot, 0.4, 0.3, 2.4 } }, 1, 0.6)
		stamp(ctx, "ess_halo_b", 6, E.main, 0.5, 0.45, 1.5, { spin = 50, t0 = 0.1 })
		Kit.after(0.05, function()
			stamp(ctx, "ess_halo_a", 7, LIGHT.main, 0.62, 0.5, 1.7, { spin = -36, t0 = 0.2 })
		end)
		Kit.emit(ctx.R + V3(0, 11, 1), { tex = "svd_dot", rate = 60, dur = 0.7, delay = 0.1, box = V3(12, 0.4, 8), life = { 1.2, 1.9 }, size = { 0.05, 0.07, 0.04 }, color = ASH.dust, li = 0.6, bright = 1, transp = { 0.3, 0.4, 1 }, speed = { 0.4, 1.4 }, dir = "Bottom", spread = 16, acc = V3(0, -6, 0) }) -- 천장에서 떨어지는 가루
		Kit.after(0.24, function() -- 한 박자 늦게 오는 두 번째 파문
			Sfx.layer("rubble", c, { vol = 0.6, pitch = 0.9 })
			Detail.ring(ctx.R + V3(0, 0.1, 0), UP, LIGHT, 13, { life = 0.6, tex = "ig_ring", bright = 1.2, t0 = 0.35 })
			pulse(ctx, E.main, 1.1, 2.4, 0.4, 0.55)
		end)
		for q = -1, 1, 2 do
			St.burst(9, function()
				return c + V3(q * 0.5, 0, -0.2), V3(q * rng:NextNumber(14, 30), rng:NextNumber(-2, 2.4), rng:NextNumber(-1.5, 1.5))
			end, { P = E, w = 0.06, lenT = 0.07, minLen = 0.6, maxLen = 2.4, life = { 0.12, 0.26 }, drag = 3, dots = 16 })
		end
		Kit.after(0.06, function()
			Detail.needles(c, nil, LIGHT, 18, { speed = 44, k = 0.55 })
			for _ = 1, 5 do
				F.hotSpot(skinAt(ctx, 0.8), E, 0.9, 0.5)
			end
		end)
		Kit.after(0.11, function()
			Detail.ring(ctx.R + V3(0, 0.08, 0), UP, E, 8, { life = 0.4, tex = "ig_ring", bright = 1.4, t0 = 0.3 })
			St.burst(18, function()
				local p, d = skinAt(ctx)
				return p, d * rng:NextNumber(5, 13) + V3(0, 3, 0)
			end, { P = LIGHT, w = 0.045, lenT = 0.06, minLen = 0.25, maxLen = 1, life = { 0.4, 0.8 }, acc = V3(0, -16, 0), dots = 16 })
		end)
	end
end

-- 되울림(꽂힌 뒤 한 번 더 두근)
function Fx.echo(ctx)
	local c = ctx.at()
	Sfx.layer("iceTick", c, { vol = 0.5, pitch = 1.5 })
	Detail.ring(c, nil, ctx.P, ctx.r * 2.6, { life = 0.24, tex = "ig_ring", bright = 1.2, t0 = 0.4 })
	Kit.emit(c + V3(0.3, 0.45, -0.7) * ctx.r, { tex = "svd_star", n = 1, life = 0.08, size = { 0.3, 0.9, 0.2 }, color = LIGHT.hot, le = 0.4, bright = 2.2, rot = { 0, 45 }, z = 2 })
end

---------------------------------------------------------------- 마지막 빛을 드는 동안: 숨이 멎는 듯
function Fx.brace(ctx, dur: number, alive: () -> boolean)
	local E = ctx.P
	local c = ctx.at()
	St.stream(20, dur * 0.82, function()
		local d = rng:NextUnitVector()
		d = V3(d.X * 1.5, d.Y, d.Z * 0.8 - 0.1)
		return c + d * rng:NextNumber(2.6, 3.8), -d.Unit * rng:NextNumber(5, 9)
	end, { P = E, w = 0.05, lenT = 0.09, minLen = 0.35, maxLen = 0.9, life = { 0.34, 0.46 }, dots = 12 })
	Sfx.layer("rumble", c, { vol = 0.7, pitch = 1.2 })
	for q, hand in ctx.hands do -- 여신상의 두 손에서 정수로
		Kit.after(dur * 0.12 * q, function()
			if alive() then
				St.stream(24, dur * 0.72, function()
					local from = hand + V3(rng:NextNumber(-0.25, 0.25), rng:NextNumber(-0.2, 0.2), 0)
					local to = ctx.at() + V3(rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.3, 0.6), 0.6)
					return from, (to - from) / 0.5
				end, { P = if q == 1 then E else LIGHT, w = 0.055, lenT = 0.1, minLen = 0.5, maxLen = 1.6, life = { 0.46, 0.5 }, dots = 12 })
			end
		end)
	end
	for _, w in ctx.wicks do -- 촛불의 빛도 끌려온다
		St.stream(9, dur * 0.75, function()
			local from = w + V3(rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.1, 0.5), rng:NextNumber(-0.3, 0.3))
			return from, (ctx.at() - from) / 0.62
		end, { P = LIGHT, w = 0.032, lenT = 0.08, minLen = 0.2, maxLen = 0.7, life = { 0.5, 0.58 }, dots = 8 })
	end
	coil(ctx, { P = E, n = 3, W = 0.5, life = dur * 0.62, delay = dur * 0.22, down = true, dim = true })
	for q = 0, 1 do
		Kit.after(dur * (0.1 + 0.42 * q), function()
			if alive() then
				Sfx.layer("heart", c, { vol = 0.9 + 0.3 * q, gap = 0.01 })
				local tilt = CFrame.Angles(math.rad(if q == 0 then 14 else -12), 0, math.rad(if q == 0 then 10 else -14))
				Kit.plane("svd_ring_soft", CFrame.new(c) * tilt, 5.8, E.main, { life = dur * 0.4, from = 1, grow = 0.3, fadeIn = dur * 0.18, bright = 1.6, t0 = 0.45, double = true })
				Kit.plane("ig_ring", CFrame.new(ctx.C + V3(0, 0.08, 0)), 4.6, LIGHT.hot, { life = dur * 0.34, from = 1, grow = 0.2, fadeIn = dur * 0.16, bright = 1.4, t0 = 0.4 })
			end
		end)
	end
	F.embers(c, E, 18, V3(1, 1, 1) * ctx.r * 3, { life = { dur * 0.7, dur }, speed = { 0.2, 1 }, spread = 180 })
	Kit.after(math.max(0, dur - 0.76), function()
		if alive() then
			Sfx.layer("anticDeep", c, { lead = math.min(0.76, dur), vol = 1.3 })
		end
	end)
end

---------------------------------------------------------------- 정적: 정수만 하얗게. 소리는 거의 없다
function Fx.hush(ctx, len: number, alive: () -> boolean)
	local E = ctx.P
	local c = ctx.at()
	Kit.emit(c, { tex = "svd_dot", rate = 56, dur = math.max(0.05, len - 0.25), shape = "Sphere", style = "Surface", inout = "Inward", box = V3(1, 1, 1) * 6.5, life = { 0.3, 0.44 }, size = { 0.04, 0.12, 0 }, color = { LIGHT.hot, E.main }, le = 0.6, bright = 3, speed = { 6, 8 }, z = 1 })
	stamp(ctx, "ess_halo_a", 7.5, LIGHT.main, len, 1, 0.3, { spin = -190, t0 = 0.4, fadeIn = len * 0.35, fadeOut = 0.08, bright = 1.6 })
	Kit.after(math.max(0, len - 0.32), function()
		if alive() then
			pulse(ctx, E.main, 2.6, 1.05, 0.3, 0.45, { ease = "in" })
			Sfx.layer("antic", c, { lead = 0.3, vol = 1.1 })
			St.burst(16, function()
				local d = rng:NextUnitVector()
				return c + d * 3.2, -d * 11
			end, { P = E, w = 0.05, lenT = 0.07, minLen = 0.3, maxLen = 0.9, life = { 0.22, 0.28 }, dots = 8 })
		end
	end)
end

---------------------------------------------------------------- 결과
-- begin(ctx, v, info): 결과가 나오는 순간 한 번 · step(ctx, v, s, info): 매 프레임(s = 지난 초) — v 는 EssenceStage 의 장면 값
Fx.results = {}

-- 성공: 빛이 위로 솟고, 정수가 떠오르며 빛 꽃이 피고, 빛이 아래에서 위로 훑고, 끝에서 띵
Fx.results.success = {
	tail = 3.1, tailBig = 3.8,
	begin = function(ctx, v, info)
		local big = info.big
		local W = if (info.to or 1) >= 8 then 1.35 elseif big then 1.15 else 0.9 -- 높은 단계일수록 크게
		local at = ctx.at()
		local E, S = ctx.P, LIGHT
		local away = (UP + V3(0, 0, 0.22)).Unit
		local face = CFrame.lookAt(at, V3(ctx.cam().X, at.Y, ctx.cam().Z))
		v.shake += 0.15 * W
		ctx.kick(1.1 + 0.3 * W, 1)
		Sfx.layer("thump", at, { vol = 0.85 * W, gap = 0.01 })
		Sfx.layer("chime", at, { vol = 1.1, pitch = 1 })
		Sfx.layer("shimmer", at, { vol = 0.95 * W, pitch = 1.2, gap = 0.01 })
		if big then
			Sfx.layer("boom", at, { vol = 0.6 })
		end
		-- 겹 1: 서른 겹 묶음을 정수 색으로 + 공기
		Detail.grand(at, E, { r = 2.2 + 0.6 * W, lead = 0.01, mine = true, chips = false, wide = false, dust = false })
		L.impact(at, S, 0.45 + 0.15 * W, 1)
		L.distort(at, E, 5 + 3 * W, 0.36, 0.7)
		ScreenFx.impact(0.5 * W, E.main)
		-- 겹 2: 빛기둥 + 타고 오르는 줄기 둘(정수 색 · 흰금)
		pillar(at, { { E.main, 4, 0.6, 1.5 }, { E.main, 1.9, 0.45, 1.8 }, { S.main, 0.7, 0.45, 2.2 } }, W, 1.15)
		St.stream(if big then 56 else 40, 0.85, function()
			local a = rng:NextNumber(0, 6.28)
			return at + V3(math.cos(a), rng:NextNumber(-0.6, 0.4), math.sin(a)) * ctx.r * 1.1, V3(-math.sin(a) * 3, rng:NextNumber(8, 16), math.cos(a) * 3)
		end, { P = E, w = 0.055, lenT = 0.08, minLen = 0.4, maxLen = 1.4, life = { 0.35, 0.65 }, drag = 0.8, dots = 14 })
		St.stream(18, 0.7, function()
			return ctx.C + V3(rng:NextNumber(-0.9, 0.9), 0.1, rng:NextNumber(-0.6, 0.6)), V3(0, rng:NextNumber(7, 13), 0)
		end, { P = S, w = 0.04, lenT = 0.08, minLen = 0.3, maxLen = 1.1, life = { 0.35, 0.6 }, dots = 10 })
		-- 겹 3: 정수를 감아 도는 빛 띠 → 둘레를 도는 빛이 조여 들며 스밈
		v.sigilL = 1
		ctx.blast(0.35)
		coil(ctx, { P = E, n = if big then 8 else 6, W = 0.8 * W, life = 1.0, delay = 0.1 })
		if big then
			coil(ctx, { P = LIGHT, S = E, n = 3, W = 0.55, life = 1.15, delay = 0.42, down = true })
		end
		orbiters(ctx, LIGHT, if big then 5 else 3, 0.88, 0.2)
		Sfx.layer("rise", at, { vol = 0.8 * W, pitch = 1.15 })
		-- 겹 3-2: 신전 문양이 겹겹이 펼쳐짐
		pulse(ctx, E.main, 1.05, 3.4 * W, 0.5, 0.25)
		stamp(ctx, "ess_halo_b", 5.4 * W, E.main, 0.75, 0.5, 1.55, { spin = 44, t0 = 0.12 })
		Kit.after(0.07, function()
			pulse(ctx, S.main, 1.05, 4.6 * W, 0.65, 0.45)
			stamp(ctx, "ess_halo_a", 6.4 * W, S.main, 0.9, 0.5, 1.75, { spin = -30, t0 = 0.18 })
		end)
		ringRise(ctx, E, 3.9, 26, 13)
		ringRise(ctx, S, 6.0, 22, 11)
		candles(ctx, E, 14, 6)
		-- 겹 3-3: 한 박자 뒤 두 번째 터짐(첫 번보다 넓고 옅게)
		Kit.after(0.34, function()
			local c = ctx.at()
			v.sigilL = 0.8
			ctx.kick(0.5 * W, -1)
			Sfx.layer("thump", c, { vol = 0.6 * W, pitch = 0.8, gap = 0.01 })
			Sfx.layer("chime", c, { vol = 0.7, pitch = 1.33 })
			pulse(ctx, E.hot, 1.05, 2.6 * W, 0.45, 0.35)
			Detail.ring(c, (UP + V3(0.25, 0, 0.35)).Unit, E, 8 * W, { life = 0.5, tex = "ig_ring", bright = 1.8, t0 = 0.15 })
			wheel(c, UP + V3(-0.4, 0, 0.5), "ess_halo_a", 9.5 * W, S.main, 0.85, { spin = 70, t0 = 0.1 })
			wheel(c, UP + V3(0.6, 0, 0.3), "ess_halo_b", 7 * W, E.main, 0.7, { spin = -90, t0 = 0.1 })
			Detail.needles(c, nil, E, if big then 26 else 16, { speed = 40, k = 0.5 })
			St.burst(math.floor(20 * W), function()
				local p, d = skinAt(ctx)
				return p, d * rng:NextNumber(8, 20)
			end, { P = E, w = 0.05, lenT = 0.06, minLen = 0.3, maxLen = 1.3, life = { 0.4, 0.8 }, drag = 1.8, acc = V3(0, -5, 0), dots = 14 })
			candles(ctx, E, 6, 4)
		end)
		-- 겹 4: 쏟아지는 빛방울 분수 둘
		St.burst(math.floor(22 + 16 * W), function()
			return at, St.cone(away, 42) * St.rand(10, 18 + 5 * W)
		end, { P = E, w = 0.055, lenT = 0.05, minLen = 0.3, maxLen = 1.3, life = { 0.9, 1.5 }, acc = V3(0, -26, 0), land = ctx.R.Y + 0.05, landFx = 0.8, dots = 16 })
		St.burst(math.floor(10 + 8 * W), function()
			return at, St.cone(away, 60) * St.rand(8, 15)
		end, { P = S, w = 0.05, lenT = 0.05, minLen = 0.3, maxLen = 1, life = { 0.9, 1.5 }, acc = V3(0, -24, 0), land = ctx.R.Y + 0.05, landFx = 0.8, dots = 14 })
		-- 겹 5: 바닥까지 번지는 고리 + 먼지
		Detail.ring(ctx.R + V3(0, 0.08, 0), UP, E, 6 + 3 * W, { life = 0.5, bright = 1.4, tex = "ig_ring" })
		Kit.after(0.12, function()
			Detail.ring(ctx.R + V3(0, 0.1, 0), UP, S, 8 + 3 * W, { life = 0.6, bright = 1, tex = "ig_ring", t0 = 0.4 })
		end)
		F.lowDust(ctx, 0.9 * W, 10, rgb(84, 82, 94))
		-- 겹 6: 부챗살 · 톡톡 터지는 잔불꽃
		BoxClient.fx.fan(at, face, E, S, W * 0.7, 1.7)
		Kit.after(0.25, function()
			BoxClient.fx.pops(at + V3(0, 0.6, 0), face, E, S, W * 0.6, if big then 6 else 3, true)
		end)
		-- 겹 7: 0.75초, 아래에서 위로 고리가 훑고 끝에서 띵
		Kit.after(0.75, function()
			local hold = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = CFrame.new(at) })
			local a = 0
			Kit.run(0.36, function(u)
				local e = u * u * (3 - 2 * u)
				local c = ctx.at()
				local y = -1 + 2 * e
				local r = ctx.r * 1.08 * math.sqrt(math.max(0.02, 1 - y * y * 0.94))
				a += 0.5
				for q = 0, 1 do
					local b = a + q * math.pi
					local p = c + V3(math.cos(b) * r, y * ctx.r * 1.05, math.sin(b) * r - 0.1)
					Kit.emit(p, { tex = "svd_glow", n = 1, life = 0.18, size = { 0.7, 0.2 }, color = S.hot, le = 0.5, bright = 2.4, transp = { 0.25, 1 }, z = 1.4 })
					St.one(p, V3(-math.sin(b) * 4, 2.6, math.cos(b) * 4), { P = S, w = 0.035, lenT = 0.08, minLen = 0.2, maxLen = 0.5, life = { 0.2, 0.35 }, acc = V3(0, -3, 0), dots = 10 })
				end
			end, function()
				hold:Destroy()
				local tip = ctx.at() + V3(0.40, 0.62, -0.72) * ctx.r
				Sfx.layer("handBell", tip, { vol = 0.95, pitch = 1.45 })
				Detail.pin(tip, E, 1.5, { lines = true, life = 0.09 })
				Kit.emit(tip, { tex = "svd_glint_a", n = 1, life = 0.42, size = { 0, 2.8, 1.1, 0 }, color = S.hot, le = 0.4, bright = 2.4, rot = { 0, 0 }, rotSpeed = { 40, 40 }, z = 3 })
				Kit.emit(tip, { tex = "svd_glint_b", n = 1, delay = 0.03, life = 0.34, size = { 0, 2, 0.6, 0 }, color = E.main, le = 0.4, bright = 2.6, rot = { 45, 45 }, z = 2.8 })
				Detail.ring(tip, nil, S, 2, { life = 0.26, tex = "ig_ring", bright = 2 })
				Detail.needles(tip, nil, S, 8, { speed = 24, k = 0.4 })
				Detail.glints(tip, S, 5, 0.9, { size = 0.5, dur = 0.3 })
				Kit.flash(tip + V3(0, 0, -0.6), S.main, 6, 0.12, 1.4)
			end)
		end)
		-- 겹 8: 오래 떠 있는 빛가루
		Kit.emit(at + V3(0, 1.8, 0), { tex = "svd_glint_b", rate = 12 + 12 * W, dur = 1.5, delay = 0.35, box = V3(7, 3, 4), life = { 0.8, 1.3 }, size = { 0, 0.36, 0.12, 0.32, 0 }, color = { E.hot, S.main }, le = 0.45, bright = 2.8, transp = { 0.1, 0.5, 0.05, 0.4, 1 }, speed = { 0.2, 0.8 }, spread = 180, acc = V3(0, -1.4, 0), drag = 0.8, rot = { 0, 90 }, z = 0.5 })
		F.embers(at + V3(0, 0.8, 0), E, 34, V3(6, 3, 3), { delay = 0.4, life = { 1.2, 2.2 }, speed = { 0.2, 0.9 }, spread = 180, acc = V3(0, -0.3, 0) })
		-- 겹 9: 방 전체에 천천히 내리는 빛(가까운 것은 크고 흐리게, 먼 것은 작게)
		Kit.emit(ctx.R + V3(0, 9, -2), { tex = "svd_glow", rate = 9 * W, dur = 1.8, delay = 0.5, box = V3(11, 1, 5), life = { 1.6, 2.4 }, size = { 0, 0.42, 0.3, 0 }, color = { S.main, E.main }, le = 0.5, bright = 1.1, transp = { 1, 0.6, 0.7, 1 }, speed = { 0.4, 1 }, dir = "Bottom", spread = 30, acc = V3(0, -1.2, 0), drag = 0.6, z = 1 })
		Kit.emit(ctx.R + V3(0, 9, 3), { tex = "svd_dot", rate = 46 * W, dur = 2, delay = 0.4, box = V3(14, 1, 8), life = { 1.8, 2.8 }, size = { 0.04, 0.07, 0.03 }, color = { S.hot, E.hot }, le = 0.6, bright = 2.6, transp = { 1, 0.1, 0.6, 0.1, 1 }, speed = { 0.4, 1.2 }, dir = "Bottom", spread = 30, acc = V3(0, -1.6, 0), drag = 0.5 })
	end,
	step = function(_, v, s, info)
		local tail = info.tail
		v.lit = 1 + 0.5 * damp(s, 3)
		v.fire = 1 + 1.4 * damp(s, 1.6) -- 촛불도 확 살아남
		v.white = damp(s, 3.4)
		v.power = 0.25 + 1.25 * damp(s, 1.3)
		v.spin = 1 + 7 * damp(s, 1.6)
		v.dolly = 0.03 + 0.15 * damp(s, 6)
		local left = math.clamp((tail - s) / 0.9, 0, 1) -- 끝날 무렵 후광·문양·촛불 색이 함께 가라앉음
		v.halo, v.haloL, v.haloSpin = left, 0.45 + 0.55 * damp(s, 0.9), 1 + 5 * damp(s, 2)
		v.sigil, v.holy, v.grace = 3 * left, left, left * damp(s, 0.5)
		v.float, v.whirl, v.gather = 0.9 * math.clamp((tail - 0.7 - s) / 1.2, 0, 1), 2.4 * damp(s, 0.9), 0.8
		local up = 1 - math.exp(-6 * s) * math.cos(6 * s)
		local d = math.clamp((s - (tail - 0.55)) / 0.5, 0, 1)
		v.lift = 0.72 * up * (1 - d * d * (3 - 2 * d))
		v.size = 1 + 0.16 * math.exp(-5 * s) * math.cos(9 * s) + 0.05 * up * (1 - d)
	end,
}

-- 그대로: 빛이 빠져나간다. 잿빛으로 식고, 힘없이 가라앉았다 다시 떠오름
Fx.results.fail = {
	tail = 1.9,
	begin = function(ctx, v)
		local at = ctx.at()
		local E = ctx.P
		Sfx.layer("hiss", at, { vol = 0.85, pitch = 0.7 })
		Sfx.layer("shadowB", at, { vol = 0.8, pitch = 0.85 })
		Sfx.layer("chime", at, { vol = 0.6, pitch = 0.5 })
		pulse(ctx, ASH.main, 2.4, 1.0, 0.34, 0.5, { ease = "in" })
		for q, w in ctx.wicks do -- 촛불이 꺼질 듯 연기만
			Kit.after(0.08 * q, function()
				Kit.emit(w + V3(0, 0.3, 0), { tex = "ig_dust", n = 5, box = V3(0.8, 0.3, 0.8), life = { 0.9, 1.6 }, size = { 0.12, 0.5, 0.9 }, color = ASH.main, li = 0.4, bright = 1, transp = { 0.62, 0.78, 1 }, speed = { 0.6, 1.4 }, spread = 14, acc = V3(0, 0.7, 0), fps = 10 })
			end)
		end
		Kit.emit(at, { tex = "svd_dot", n = 40, shape = "Sphere", style = "Surface", box = V3(1, 1, 1) * 5.4, life = { 0.9, 1.5 }, size = { 0.07, 0.06, 0.03 }, color = { ASH.hot, ASH.deep }, li = 0.6, bright = 1, transp = { 0.1, 0.3, 1 }, speed = { 0, 0.4 }, spread = 180, acc = V3(0, -2.6, 0), drag = 0.6 }) -- 후광이 재가 되어 떨어짐
		-- 오그라드는 빛 → 꺼지는 고리 → 사방으로 풀려 나가는 옅은 김 → 힘없이 떨어지는 빛방울 → 재
		Kit.emit(at, { tex = "svd_glow", n = 1, life = 0.16, size = { 4.6, 0.5 }, color = E.hot, le = 0.3, bright = 1.6, transp = { 0.4, 1 }, z = 1 })
		Kit.plane("ig_ring", CFrame.new(at) * CFrame.Angles(0.2, 0, 0.15), 4, ASH.hot, { life = 0.24, from = 1, grow = 0.3, bright = 1.3, t0 = 0.35, double = true })
		for q = -1, 1, 2 do
			local p = at + V3(q * ctx.r * 0.8, 0.1, -0.2)
			Kit.emit(CFrame.lookAt(p, p + V3(q, 0.2, 0)), { tex = "ig_dust", n = 5, life = { 0.4, 0.7 }, size = { 0.2, 0.8, 1.2 }, color = ASH.hot:Lerp(E.main, 0.2), li = 0.35, bright = 1.1, transp = { 0.55, 0.74, 1 }, dir = "Front", speed = { 4, 9 }, spread = 16, drag = 5, acc = V3(0, 1.4, 0), fps = 18, z = 0.6 })
		end
		F.steam(at + V3(0, 0.3, 0), ASH.hot:Lerp(E.dust, 0.4), 1, 9, V3(ctx.r * 1.8, 0.5, 0.8), 0.8)
		Kit.after(0.3, function()
			F.steam(at, ASH.main, 0.8, 5, V3(ctx.r * 1.6, 0.4, 0.6), 0.5)
		end)
		St.burst(20, function()
			local p, d = skinAt(ctx, 0.9)
			return p, d * rng:NextNumber(0.6, 2.6) + V3(0, rng:NextNumber(0, 1.6), 0)
		end, { P = E, w = 0.045, glow = 0.6, lenT = 0.06, minLen = 0.15, maxLen = 0.45, life = { 0.6, 1.1 }, acc = V3(0, -9, 0), dots = 8, land = ctx.C.Y - 0.1, landFx = 0.2 })
		Kit.emit(at, { tex = "svd_dot", n = 30, delay = 0.15, box = V3(1, 1, 1) * ctx.r * 2.4, life = { 1, 1.7 }, size = { 0.06, 0.08, 0.05 }, color = ASH.main, li = 0.7, le = 0, bright = 1, transp = { 0.2, 0.3, 1 }, speed = { 0.2, 0.9 }, spread = 180, acc = V3(0, -1.7, 0), drag = 0.8 })
		-- 그릇에 톡 닿았다가 다시 뜸
		Kit.after(0.44, function()
			Sfx.layer("thump", at, { vol = 0.5, pitch = 1.3, gap = 0.01 })
			v.shake += 0.05
			ctx.kick(0.3, -1)
			Detail.ring(ctx.C + V3(0, 0.05, 0), UP, ASH, 3, { life = 0.3, tex = "ig_ring", bright = 1.1, t0 = 0.4 })
			Kit.emit(ctx.C, { tex = "ig_dust", n = 5, box = V3(1.4, 0.1, 1), life = { 0.4, 0.6 }, size = { 0.3, 0.8 }, color = ASH.dust, li = 0.5, transp = { 0.55, 0.7, 1 }, speed = { 1, 2.6 }, spread = 80, fps = 16 })
		end)
	end,
	step = function(_, v, s)
		v.white = damp(s, 26)
		v.power = 0.2 * damp(s, 4)
		v.grey0 = math.clamp(s / 0.22, 0, 1) * math.clamp(1 - (s - 0.75) / 1.0, 0, 1) -- 구슬이 식음
		v.spin = 0.12 + 0.88 * math.clamp((s - 0.9) / 0.9, 0, 1)
		v.halo, v.haloL, v.haloSpin = 0, 0.8 * damp(s, 5), 0.2
		v.sigil = 3 * math.clamp(1 - s / 0.55, 0, 1) -- 바닥 문양이 바깥부터 꺼짐
		v.holy, v.grace, v.float, v.whirl, v.gather = 0, 0, 0, 0, 0
		v.lit = 0.55 + 0.45 * math.clamp((s - 0.45) / 1.1, 0, 1)
		v.fire = 0.3 + 0.7 * math.clamp((s - 0.6) / 1.0, 0, 1)
		v.grey = damp(s, 1.7)
		v.dolly = 0.1 * damp(s, 3)
		local drop = if s < 0.44 then (s / 0.44) ^ 2 else math.exp(-3.4 * (s - 0.44)) * math.cos(5 * (s - 0.44))
		v.lift = -0.42 * drop
		v.size = 1 - 0.09 * damp(s, 1.6)
	end,
}

---------------------------------------------------------------- 깨질 조각 미리 만들기
-- 조각은 겉그림(재질)이 입혀지는 데 0.5초쯤 걸려 막 만들면 매끈한 잿빛 공으로 보인다 → 깨질 판이면 시작할 때 만들어, 점으로 줄여 정수 앞에 띄워 둔다(밝은 정수에 묻혀 안 보임)
function Fx.ready(ctx): any
	local list = F.chunks(ctx, 0, ctx.P)
	local all = {}
	for _, c in list do
		for _, l in c.layers do
			if l.m then
				table.insert(all, { m = l.m, size = l.m.Size })
				l.m.Size = l.m.Size * 0.006
			end
		end
	end
	local me: any = { list = list }
	function me.step()
		local eye, at = ctx.cam(), ctx.at()
		local cf = CFrame.lookAt(eye, at) * CFrame.new(0, 0, -2)
		for i, e in all do
			e.m.CFrame = cf * CFrame.new(((i % 7) - 3) * 0.02, ((i // 7) % 7 - 3) * 0.02, 0)
		end
	end
	function me.take(): any -- 제 크기로 되돌리고, 지금 정수가 돌아간 자리·지금 밝기로 맞춰 넘김
		for _, e in all do
			e.m.Size = e.size
		end
		for i, p in ctx.pieces() do
			local c = list[i]
			c.cf = p.cf
			local sa = c.layers[1].m:FindFirstChildWhichIsA("SurfaceAppearance")
			if sa and p.skin then
				local main = ctx.P.main -- 정수가 하얘진 순간이라 그대로 쓰면 조각이 뿌옇다 → 본색 쪽으로
				sa.Color, sa.EmissiveTint, sa.EmissiveStrength = main:Lerp(p.skin.Color, 0.25), main:Lerp(p.skin.EmissiveTint, 0.35), p.skin.EmissiveStrength
			end
			if p.skin then
				p.skin:Destroy()
			end
		end
		return list
	end
	function me.drop()
		for _, c in list do
			F.dropChunk(c)
		end
	end
	me.step()
	return me
end

---------------------------------------------------------------- 파괴 · 보호권이 같이 쓰는 앞부분: 금이 세 번 가며 겉이 들뜬다(틈으로 빛이 샘) → 산산조각
local BREAK = 0.9
-- 반환: 조각 목록과 틈 속의 빛 — 터질 때 그대로 날아가고, 되감기면 여기로 돌아온다
local function crackUp(ctx, v): any
	local E = ctx.P
	local at = ctx.at()
	local list = if ctx.spare then ctx.spare.take() else F.chunks(ctx, 0, E)
	ctx.spare = nil
	for _, c in list do
		if c.layers[3].m then
			c.layers[3].m.Color = Kit.tone(E.main:Lerp(E.hot, 0.35))
		end
	end
	v.open = true
	local heart = {}
	for _, d in { { 0.8, E.hot, 0 }, { 0.9, E.main, 0.5 } } do -- 틈으로 비치는 속빛(조각은 본색, 틈은 밝게 → 금이 또렷이)
		local b = Kit.part({ Shape = Enum.PartType.Ball, Size = V3(1, 1, 1) * ctx.r * 2 * d[1], Color = d[2], Material = Enum.Material.Neon, Transparency = d[3], CFrame = CFrame.new(at) })
		b.Material = Enum.Material.Neon
		table.insert(heart, b)
	end
	local me: any = { list = list }
	local when, dirs = {}, {}
	for i, c in list do
		when[i] = if i % 3 == 1 then 0 elseif i % 3 == 2 then 0.3 else 0.6 -- 차례로 들뜸
		dirs[i] = (c.cf.Position - at).Unit
	end
	-- s 초 때의 자리: 틈이 단계마다 툭툭 벌어지고 바르르 떨린다
	function me.pose(s: number, clock: number)
		local now = ctx.at()
		local stage = if s < 0.3 then 1 elseif s < 0.6 then 2 else 3
		for i, c in list do
			local q = math.max(0, s - when[i])
			local gap = if s >= when[i] then (0.05 + 0.035 * stage) * (1 - math.exp(-26 * q)) else 0.006
			local j = math.noise(clock * 40, i * 3.7) * 0.012 * stage
			local cf = CFrame.new(now - at + dirs[i] * (gap * ctx.r + j)) * c.cf
			for n, l in c.layers do
				if l.m then
					l.m.CFrame = cf
					if n == 2 then
						l.m.Transparency = 1 - (0.10 + 0.13 * stage) * (0.7 + 0.3 * math.sin(clock * 50 + i))
					elseif n == 3 then
						l.m.Transparency = 0.2
					end
				end
			end
		end
		for _, b in heart do
			b.CFrame = CFrame.new(now)
		end
	end
	function me.drop() -- 속의 빛만 지움(조각은 날아감)
		for _, b in heart do
			b:Destroy()
		end
		table.clear(heart)
	end
	function me.clear()
		me.drop()
		for _, c in list do
			F.dropChunk(c)
		end
	end
	-- 금 한 번: 겉을 가로지르는 갈라진 빛 + 틈에서 새는 빛
	local function fissure(j: number)
		local d = ({ V3(0.45, 0.4, -0.8), V3(-0.55, -0.1, -0.83), V3(0.05, 0.62, -0.78), V3(0.2, -0.55, -0.8) })[j].Unit
		local c = ctx.at() + d * ctx.r * 1.04
		Sfx.layer(if j >= 3 then "iceCrack" else "iceTick", c, { vol = 1 + 0.15 * j, pitch = 1.1 - 0.05 * j })
		for b = 1, 2 + j do
			local dir = d:Cross(rng:NextUnitVector()).Unit
			local prev = c
			for q = 1, 2 do -- 구 겉을 따라 두 마디로 휨
				local p = ctx.at() + ((prev - ctx.at()).Unit + dir * rng:NextNumber(0.25, 0.45)).Unit * ctx.r * 1.05
				Kit.bolt(prev, p, E.hot, 0.045, 0.1, 0.24, 3)
				Kit.bolt(prev, p, rgb(255, 250, 245), 0.018, 0.08, 0.16, 2)
				prev = p
			end
		end
		Detail.pin(c, E, 1.1, { lines = true, life = 0.06 })
		Kit.emit(c, { tex = "svd_glow", n = 1, life = 0.4, size = { 0.6, 2.2, 1.2 }, color = E.main, le = 0.3, bright = 2.2, transp = { 0.2, 0.5, 1 }, z = 0.8 })
		Detail.needles(c, d, E, 6 + 2 * j, { spread = 50, speed = 30, k = 0.4 })
		Detail.glints(c, E, 2 + j, 0.7, { size = 0.5, dur = 0.12 })
		St.stream(16 + 8 * j, 0.24, function() -- 틈에서 뿜는 빛
			return c, St.cone(d, 30) * rng:NextNumber(5, 12)
		end, { P = E, w = 0.05, lenT = 0.06, minLen = 0.3, maxLen = 1.1, life = { 0.16, 0.3 }, drag = 2, dots = 10 })
		Kit.flash(c + V3(0, 0.2, -0.5), E.main, 7, 0.06, 1.6)
	end
	fissure(1)
	v.shake += 0.05
	ctx.kick(0.25, 1)
	for j = 2, 3 do
		Kit.after(0.3 * (j - 1), function()
			if #heart == 0 then
				return
			end
			fissure(j)
			if j == 3 then
				fissure(4)
			end
			v.shake += 0.045 * j
			ctx.kick(0.22 * j, if j == 2 then -1 else 1)
		end)
	end
	Kit.after(0.72, function()
		if #heart == 0 then
			return
		end
		Sfx.layer("antic", at, { lead = 0.18, vol = 1.2 })
		St.burst(18, function()
			local d = rng:NextUnitVector()
			return at + d * 3, -d * 15
		end, { P = E, w = 0.05, lenT = 0.06, minLen = 0.3, maxLen = 0.9, life = { 0.16, 0.2 }, dots = 8 })
	end)
	return me
end
local function crackStep(v, s: number)
	local j = if s < 0.3 then 1 elseif s < 0.6 then 2 else 3
	v.white = 0.2 * j * (0.6 + 0.4 * math.sin(s * 60))
	v.power = 0.5 * j
	v.spin = 1 + 3 * j
	v.lit = 0.16
	v.fire = 0.22
	v.red = 0.12 * j
	v.dolly = 0.14 + 0.035 * j
	v.jitter = 0.012 * j * j
	v.size = 1 + 0.02 * j
	v.halo, v.haloL, v.haloSpin = 1, 0.35 + 0.2 * j * (0.5 + 0.5 * math.noise(s * 30, 4)), 1 + 3 * j -- 후광이 깜빡이며 헐떡임
	v.sigil, v.holy, v.float, v.whirl = 3, 0.4 + 0.2 * j, 0.8, 0.3 * j
end

-- 터짐. back = 되감을 것(오래 떠 있고, 끝내 가라앉는 것은 뺌). 반환: 난 소리들
local function blowUp(ctx, v, back: boolean): { Sound }
	local E = ctx.P
	local at = ctx.at()
	v.hide = true
	v.shake += 0.5
	ctx.kick(2.2, -1)
	local snd = {
		Sfx.layer("shatterBig", at, { vol = 1, pitch = 1.15 }),
		Sfx.layer("shatter", at, { vol = 1.1, pitch = 1.1 }),
		Sfx.layer("boom", at, { vol = 0.9 }),
		Sfx.layer("handBell", at, { vol = 0.8, pitch = 0.35 }),
	}
	ScreenFx.impact(1, E.main)
	Detail.grand(at, E, { r = 2.8, lead = 0.01, mine = true, chips = false, wide = false, dust = false })
	L.impact(at, LIGHT, 0.7, 2)
	L.distort(at, E, 9, 0.4, 0.5)
	ctx.blast(1.5)
	v.sigilL = 1
	pulse(ctx, E.main, 1.1, 5, if back then 0.6 else 0.5, 0.25, { at = at })
	pulse(ctx, LIGHT.main, 1.1, 7, if back then 0.75 else 0.65, 0.5, { at = at })
	candles(ctx, E, 8, 6)
	Kit.floor("ig_crack_grow", ctx.R + V3(0, 0.26, 0), 7, E.main, { life = if back then 2.6 else 1.8, flipT = 0.2, bright = 2, fadeOut = 0.9, z = 3, t0 = 0.15 })
	local slow = if back then 2.2 else 0
	St.burst(if back then 56 else 48, function() -- 사방으로 흩어지는 정수의 빛
		local p, d = skinAt(ctx, 0.6)
		return p, (d + V3(0, 0.15, 0)) * (if back then rng:NextNumber(5, 19) else rng:NextNumber(9, 28))
	end, { P = E, w = 0.058, lenT = 0.06, minLen = 0.3, maxLen = 1.7, life = { 0.4 + slow, 1.1 + slow }, acc = V3(0, if back then -8 else -22, 0), dots = 16, land = ctx.R.Y + 0.05, landFx = 0.7 })
	St.burst(if back then 20 else 18, function()
		local p, d = skinAt(ctx, 0.4)
		return p, d * rng:NextNumber(14, 30)
	end, { P = LIGHT, w = 0.045, lenT = 0.06, minLen = 0.4, maxLen = 2, life = { 0.18 + slow, 0.36 + slow }, drag = 3, dots = 12 })
	for q = 1, 3 do
		Kit.after(0.05 * (q - 1), function()
			Detail.ring(at, (UP + V3(rng:NextNumber(-1.2, 1.2), 0, rng:NextNumber(-0.7, 0.7))).Unit, E, 3 + 1.1 * q, { life = (if back then 0.42 else 0.28) + 0.05 * q, tex = "ig_ring", bright = 2 - 0.3 * q, t0 = (if back then 0.4 else 0) + 0.1 * q })
			wheel(at, UP + V3(rng:NextNumber(-1.4, 1.4), 0, rng:NextNumber(-0.2, 1.2)), if q == 2 then "ess_halo_b" else "ess_halo_a", 6 + 2 * q, if q == 2 then E.main else LIGHT.main, 0.55 + 0.12 * q, { spin = 80 * (if q == 2 then -1 else 1), t0 = 0.05 + 0.1 * q })
		end)
	end
	Detail.ring(ctx.C + V3(0, 0.05, 0), UP, E, 5, { life = 0.4, tex = "ig_ring", bright = 1.5, t0 = 0.2 })
	return snd :: any
end

-- 파괴: 쩍 … 쩍 … 쩌적 → 산산조각. 담겨 있던 기운이 연기로 풀려 오르고 제단이 빈다
Fx.results.destroyed = {
	tail = 3.4,
	begin = function(ctx, v, info)
		local E = ctx.P
		local set = crackUp(ctx, v)
		local over, blown = false, false
		info.cleanup = function()
			over = true
			if not blown then
				set.clear()
			end
		end
		info.drive = function(s: number, clock: number)
			if over or blown then
				return
			end
			if s < BREAK then
				set.pose(s, clock)
				return
			end
			blown = true
			local at = ctx.at()
			set.drop()
			blowUp(ctx, v, false)
			F.shards(ctx, 0, E, set.list)
			Detail.ring(ctx.R + V3(0, 0.08, 0), UP, E, 11, { life = 0.5, bright = 1.4, tex = "ig_ring" })
			F.lowDust(ctx, 1.4, 16, rgb(62, 60, 72))
			coil(ctx, { P = E, S = E, n = 5, W = 0.8, life = 1.5, delay = 0.12, escape = true, dim = true }) -- 갇혀 있던 기운이 빛 띠로 풀려 달아남
			-- 풀려 오르는 기운: 정수 색 연기 → 짙은 연기 → 잿빛
			F.steam(at, E.deep:Lerp(E.main, 0.25), 1.6, 12, V3(ctx.r * 1.6, 0.8, 1), 1.1)
			St.stream(24, 0.9, function()
				local a = rng:NextNumber(0, 6.28)
				return at + V3(math.cos(a) * 0.7, rng:NextNumber(-0.4, 0.4), math.sin(a) * 0.5), V3(-math.sin(a) * 2.2, rng:NextNumber(2.4, 5), math.cos(a) * 2.2)
			end, { P = E, w = 0.06, glow = 0.8, lenT = 0.12, minLen = 0.4, maxLen = 1.2, life = { 0.7, 1.2 }, drag = 0.8, dots = 14 })
			Kit.after(0.25, function()
				F.steam(at, E.deep:Lerp(rgb(86, 84, 96), 0.55), 1.5, 9, V3(ctx.r * 1.8, 0.8, 1), 0.7)
			end)
			Kit.emit(at + V3(0, 2, 0), { tex = "svd_dot", rate = 34, dur = 1.6, delay = 0.35, box = V3(7, 1.5, 4), life = { 1.4, 2.2 }, size = { 0.07, 0.09, 0.05 }, color = ASH.main, li = 0.7, bright = 1, transp = { 0.2, 0.2, 1 }, speed = { 0.2, 0.7 }, spread = 180, acc = V3(0, -1.5, 0), drag = 0.6 })
			F.embers(at, E, 40, V3(3, 2, 2), { delay = 0.2, life = { 1.2, 2.4 }, speed = { 0.4, 1.8 }, spread = 180, acc = V3(0, -0.5, 0) })
			Kit.after(1.0, function()
				Sfx.layer("knell", at, { vol = 1, pitch = 0.85 })
			end)
		end
	end,
	step = function(_, v, s)
		if s < BREAK then
			crackStep(v, s)
		else
			local q = s - BREAK
			v.jitter = 0
			v.lit = 1.4 * damp(q, 9) + 0.75 + 0.25 * math.clamp((q - 1.3) / 1.1, 0, 1)
			v.fire = 0.5 + 0.5 * math.clamp((q - 1.3) / 1.1, 0, 1)
			v.red = 0.3 * damp(q, 1.3)
			v.grey = 0.6 * math.clamp(q / 0.5, 0, 1) * math.clamp((2.5 - q) / 0.9, 0, 1)
			v.dolly = 0.2 * damp(q, 4)
			v.sink = 0.2 * math.sin(math.min(1, q / 2) * math.pi)
			v.power, v.white = 0, 0
			-- 후광은 겹겹이 떨어져 나가고 바닥 문양은 꺼지고 돌은 떨어진다
			v.fling = 1 - damp(q, 2.4)
			v.halo, v.haloL, v.haloSpin = 1, math.clamp(1.1 - q / 0.9, 0, 1), 2.5
			v.sigil = 3 * math.clamp(1 - q / 0.8, 0, 1)
			v.holy, v.grace, v.whirl = 0.8 * damp(q, 1.6), 0, 0
			v.float = if q < 0.35 then 0.7 else 0
		end
	end,
}

-- 붙는 순간: 챙 — 조각이 맞물리며 한 번 크게 번쩍, 빛이 겉을 타고 돎
local function joinFx(ctx, v)
	local E = ctx.P
	local at = ctx.at()
	Sfx.layer("handBell", at, { vol = 1.1, pitch = 0.95 })
	Sfx.layer("iceCrack", at, { vol = 0.7, pitch = 1.7 })
	Sfx.layer("shimmer", at, { vol = 1.1, gap = 0.01, pitch = 1.1 })
	Sfx.layer("thump", at, { vol = 0.7, gap = 0.01 })
	Kit.after(0.22, function()
		Sfx.layer("chime", at, { vol = 1, pitch = 0.95 })
	end)
	v.shake += 0.3
	ctx.kick(1.7, 1)
	ScreenFx.impact(0.55, E.main)
	L.impact(at, LIGHT, 0.5, 1)
	L.distort(at, E, 5, 0.3, 0.68)
	Detail.hit(at, UP, E, 3, { mine = true, spread = 90, s = 0.7, clumps = 0 })
	for _ = 1, 5 do
		F.hotSpot(skinAt(ctx, 0.85), E, 0.7, 0.4)
	end
	for q = 1, 2 do -- 겉을 타고 도는 빛 둘
		St.burst(10, function()
			local a = rng:NextNumber(0, 6.28)
			local d = V3(math.cos(a), rng:NextNumber(-0.5, 0.5), math.sin(a))
			return at + d * ctx.r * 1.05, V3(-d.Z, 0.15, d.X) * rng:NextNumber(8, 16) * (if q == 1 then 1 else -1)
		end, { P = if q == 1 then E else LIGHT, w = 0.05, lenT = 0.07, minLen = 0.4, maxLen = 1.5, life = { 0.12, 0.26 }, drag = 3, dots = 14 })
	end
	Detail.ring(at, nil, E, 5, { life = 0.34, tex = "ig_ring", bright = 1.6, t0 = 0.15 })
	Detail.ring(ctx.C + V3(0, 0.05, 0), UP, LIGHT, 5, { life = 0.36, tex = "ig_ring", bright = 1.4, t0 = 0.25 })
	Kit.after(0.07, function()
		Detail.ring(at, (UP + V3(0.5, 0, 0.3)).Unit, LIGHT, 4.4, { life = 0.32, tex = "svd_ring_soft", bright = 1.4, t0 = 0.3 })
		Detail.needles(at, nil, LIGHT, 14, { speed = 36, k = 0.5 })
	end)
	coil(ctx, { P = E, n = 6, W = 0.8, life = 0.95, delay = 0.03 })
	orbiters(ctx, LIGHT, 3, 0.8, 0.12)
	pulse(ctx, GOLD.main, 1.05, 3.4, 0.5, 0.2)
	stamp(ctx, "ess_halo_b", 5.4, GOLD.main, 0.8, 0.45, 1.5, { spin = 40, t0 = 0.08 })
	Kit.after(0.06, function()
		pulse(ctx, E.main, 1.05, 4.4, 0.62, 0.45)
		stamp(ctx, "ess_halo_a", 6.6, LIGHT.main, 0.95, 0.5, 1.6, { spin = -30, t0 = 0.15 })
	end)
	v.sigilL = 1
	ringRise(ctx, LIGHT, 3.9, 24, 12)
	candles(ctx, LIGHT, 10, 5)
	F.embers(at, E, 30, V3(1, 1, 1) * ctx.r * 2.4, { delay = 0.1, life = { 0.8, 1.7 }, speed = { 0.4, 1.8 }, spread = 180, acc = V3(0, 0.8, 0) })
end

-- 보호권: 정말로 산산조각 → 시간이 멎음 → 온 길 그대로 거꾸로(슈우우웅) → 챙, 다시 붙음. 박자는 대장간 보호권과 같다
local G = F.reel(0.3, 0.22, 0.5, 1.12, 2.5)
Fx.results.guarded = {
	tail = BREAK + G.snap + 1.75,
	begin = function(ctx, v, info)
		local E = ctx.P
		local set = crackUp(ctx, v)
		local snd: { Sound } = {}
		local bits, over, stopSuck = nil :: any, false, nil :: any
		local re = F.rewinder(info, G)
		local undo = info.cleanup
		local at0 = ctx.at()
		info.cleanup = function()
			over = true
			undo()
			set.drop()
			if bits then
				bits.clear()
				bits = nil
			else
				set.clear()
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
			if over then
				return
			end
			if s < BREAK then
				set.pose(s, clock)
				return
			end
			local q = s - BREAK
			if cue(1, true) then
				Kit.linger = 2.4
				set.drop()
				snd = blowUp(ctx, v, true)
				bits = F.timeShards(ctx, 0, G.tau, {
					list = set.list, P = E, S = E, T = LIGHT, mid = E.hot,
					out = function(c, i: number): Vector3 -- 사방으로 고르게, 다섯에 하나는 카메라 쪽으로
						local d = (c.cf.Position - at0).Unit
						local far = rng:NextNumber(1.5, 2.9)
						return V3(d.X * far * 1.45, d.Y * far * 0.8 + 0.5, if i % 5 == 0 then rng:NextNumber(-4, -2.2) else d.Z * far * 0.8)
					end,
				})
				F.embers(at0, E, 46, V3(1, 1, 1) * ctx.r * 2, { life = { 1.6, 2.4 }, speed = { 3, 9 }, spread = 180, acc = V3(0, -0.6, 0) })
			end
			if cue(2, q >= G.fly) then
				F.tapeStop(snd, G.frozen - G.fly)
			end
			re.step(q)
			if cue(3, q >= G.frozen - 0.05) then
				F.freezeFx(ctx, at0, E, bits.spot)
			end
			if cue(4, q >= G.turn) then
				F.backSound(at0, G.back, 1)
				stopSuck = F.suckFx(ctx, at0, E, LIGHT, G.back, 1)
				pulse(ctx, GOLD.main, 4.6, 1.1, G.back, 0.12, { ease = "in", at = at0 })
				pulse(ctx, LIGHT.main, 5.2, 1.25, G.back, 0.35, { ease = "in", at = at0 })
				stamp(ctx, "ess_halo_a", 9.4, GOLD.main, G.back, 1, 0.26, { at = at0, spin = -150, t0 = 0.12, fadeIn = G.back * 0.3, fadeOut = 0.06, ease = "lin" })
				stamp(ctx, "ess_halo_b", 7.4, LIGHT.main, G.back, 1, 0.24, { at = at0, spin = 200, t0 = 0.3, fadeIn = G.back * 0.45, fadeOut = 0.06, ease = "lin" })
			end
			local tau, k, u = G.at(q)
			if bits then
				bits.step(tau, math.clamp(u * 1.6, 0, 1), k < -0.05, clock)
			end
			if cue(5, q >= G.snap) then
				bits.clear()
				bits = nil
				table.clear(set.list)
				v.hide, v.open = false, false
				joinFx(ctx, v)
			end
		end
	end,
	step = function(_, v, s)
		if s < BREAK then
			crackStep(v, s)
			return
		end
		local q = s - BREAK
		local tau, k, u = G.at(q)
		v.jitter = 0
		if q < G.snap then
			-- 후광·돌도 같이 흩어졌다가 거꾸로 돌아온다
			v.fling = 0.85 * (1 - (1 - tau / G.tau) ^ 2)
			v.halo, v.haloL, v.haloSpin = 1, 0.35 + 0.65 * math.abs(k) + 0.4 * u, 4 * k
			v.sigil, v.holy, v.grace = 3, 0.5 + 0.5 * u, u
			v.float, v.whirl, v.gather = 1, -3 * u * u, u
			local cold = math.clamp((q - G.fly) / 0.16, 0, 1) * (1 - math.clamp(u * 1.5, 0, 1))
			v.power, v.white = 0, 0
			v.time = math.clamp(math.abs(k) * 1.4, 0, 1)
			v.grey = cold
			v.red = 0.3 * damp(q, 3) * (1 - cold)
			v.lit = 1.3 * damp(q, 9) + 0.85 - 0.1 * cold + 0.1 * u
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
			local left = math.clamp((1.75 - z) / 0.8, 0, 1)
			v.fling, v.halo, v.haloL, v.haloSpin = 0, left, 0.45 + 0.55 * damp(z, 1), 1 + 4 * damp(z, 2)
			v.sigil, v.holy, v.grace = 3 * left, left, left * damp(z, 0.6)
			v.float, v.whirl, v.gather = 0.7 * math.clamp((1.0 - z) / 0.9, 0, 1), 1.6 * damp(z, 1.5), 0.5
			v.white = damp(z, 3.4)
			v.power = 1.3 * damp(z, 1.5)
			v.spin = 1 + 5 * damp(z, 1.8)
			v.lit = 1 + 0.35 * damp(z, 5)
			v.fire = 1 + 0.8 * damp(z, 2)
			v.dolly = 0.03 + 0.16 * damp(z, 5)
			v.roll = -1.6 * math.exp(-10 * z)
			v.size = 1 + 0.14 * math.exp(-6 * z) * math.cos(11 * z)
		end
	end,
}

return Fx
