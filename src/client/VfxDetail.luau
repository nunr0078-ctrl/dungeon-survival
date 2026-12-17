-- 디테일 층 (12-18 새벽, 사용자 「효과 하나 빡 크게 넣으니까 촌스럽다 — 레이어처럼 많이 붙여서 디테일하고 퀄리티 좋게」)
--   LX 팩을 뜯어 보고 배운 짜임: 큰 덩어리 하나가 아니라 「작고 또렷한 것 수십 개」를 0.02~0.06초씩 엇갈려 터뜨린다.
--     ① 번쩍(0~0.06초, 아주 작고 뜨겁게)  ② 가는 고리(빠르게 퍼지고 금방 사라짐)  ③ 바늘(속도 쪽으로 길게, 3번 나눠 쏨)
--     ④ 네 갈래 반짝(둘레에서 시간차로 톡톡)  ⑤ 조각(튀어 올랐다 떨어져 한 번 튕김)  ⑥ 불씨·금가루(떠다니다 깜빡이며 떨어짐)
--   규칙: 크기와 밝기는 반비례(작을수록 밝고 또렷, 큰 것은 옅게) · 한 색(팔레트 안에서 진하기만) · 전부 움직인다(가만히 커졌다 지는 판 금지)
--   재료: Sine VFX 라이브러리의 잔 그림(Config/VfxAssets svd_*) + 우리 돌 조각 메시. 예전 이펙트는 그대로 두고 그 위에 덧붙인다
--   전후 비교: workspace 속성 FxMode = "old" 면 이 층을 안 그림
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local Kit = require(script.Parent.VfxKit)
local Settings = require(script.Parent.Settings)

local D = {}
local V3 = Vector3.new
local UP = V3(0, 1, 0)
local rng = Random.new()
local TAU = math.pi * 2

function D.on(): boolean
	return Workspace:GetAttribute("FxMode") ~= "old"
end

-- 내 것이 아니고 멀거나 사람이 많으면 줄인다(0 = 안 그림 · 1 = 절반 · 2 = 전부)
local function level(pos: Vector3, mine: boolean?): number
	if Settings.get("lowFx") then
		return if mine then 1 else 0
	end
	local lod = Kit.lod(pos)
	if lod == 0 then
		return 0
	end
	if mine then
		return 2
	end
	return if lod >= 2 and #Players:GetPlayers() <= 6 then 1 else 0
end
D.level = level

-- 내 캐릭터 가까이서 난 것인가(평타처럼 「누가 썼는지」를 모르는 자리에서 양을 정할 때)
function D.near(pos: Vector3): boolean
	local ch = Players.LocalPlayer and Players.LocalPlayer.Character
	local r = ch and ch:FindFirstChild("HumanoidRootPart")
	return r ~= nil and r:IsA("BasePart") and (r.Position - pos).Magnitude < 16
end

local function facing(pos: Vector3, dir: Vector3?): CFrame
	if dir and dir.Magnitude > 0.01 then
		return CFrame.lookAt(pos, pos + dir)
	end
	return CFrame.new(pos)
end

---------------------------------------------------------------- ① 번쩍: 굵은 네 갈래 + 빛살, 2~4프레임
function D.pin(pos: Vector3, P, s: number, o)
	o = o or {}
	Kit.emit(pos, { tex = "svd_star", n = 1, life = o.life or 0.07, size = { s * 0.5, s, s * 0.7 }, color = P.hot, le = 0.45, bright = 3.2, rot = { 0, 0 }, transp = { 0, 0, 1 }, z = 3 })
	Kit.emit(pos, { tex = "svd_rays", n = 1, life = (o.life or 0.07) + 0.03, size = { s * 0.9, s * 1.7 }, color = P.main, le = 0.3, bright = 2.6, rot = { 0, 360 }, transp = { 0.15, 0.5, 1 }, z = 2 })
	Kit.emit(pos, { tex = "svd_glow", n = 1, life = 0.05, size = { s * 0.35, s * 0.2 }, color = Kit.WHITE, le = 0.6, bright = 3.5, z = 4 })
	if o.lines then -- 방사 선: 짧은 대시가 둥글게 한 번 퍼짐(무거운 타격)
		Kit.emit(pos, { tex = "svd_lines", n = 1, delay = 0.02, life = 0.12, size = { s * 0.9, s * 2.3 }, color = P.main, le = 0.35, bright = 2.6, rot = { 0, 360 }, transp = { 0, 0.3, 1 }, z = 2 })
	end
end

---------------------------------------------------------------- ② 가는 고리: normal 을 보는 판이 빠르게 퍼진다(없으면 카메라를 봄)
function D.ring(pos: Vector3, normal: Vector3?, P, size: number, o)
	o = o or {}
	-- 한 장짜리 가는 고리가 0.3배에서 확 퍼지며 사라진다(8×8 플립북 고리는 끝이 점선 무늬로 흩어져 어색했음)
	local spec = { life = o.life or 0.24, bright = o.bright or 2.4, double = true, from = o.from or 0.25, grow = 1, fadeOut = (o.life or 0.24) * 0.6, z = o.z or 1, t0 = o.t0 or 0.05 }
	local color = o.color or P.main
	if normal and normal.Magnitude > 0.01 then
		local n = normal.Unit
		local ref = if math.abs(n.Y) > 0.9 then V3(0, 0, 1) else UP
		local u = (ref - n * ref:Dot(n)).Unit
		Kit.plane(o.tex or "svd_ring_soft", CFrame.fromMatrix(pos, n:Cross(u), n, u), size, color, spec)
	else
		Kit.board(o.tex or "svd_ring_soft", pos, size, color, spec)
	end
end

---------------------------------------------------------------- ③ 바늘: 속도 방향으로 늘어난 가는 빛 결. 세 번에 나눠(뜨겁고 짧은 것 → 본색 → 어둡고 긴 것)
-- dir 이 있으면 그쪽 원뿔(spread 도), 없으면 사방. k = 크기 배율
function D.needles(pos: Vector3, dir: Vector3?, P, n: number, o)
	o = o or {}
	local k = o.k or 1
	local cf = facing(pos, dir)
	local spread = if dir then (o.spread or 55) else 180
	local sp = o.speed or 80
	local acc = o.acc or V3(0, -14, 0)
	local function batch(count: number, delay: number, color, len: number, wid: number, life, speedK: number, bright: number, tex: string?)
		if count <= 0 then
			return
		end
		Kit.emit(cf, {
			tex = tex or "svd_needle", n = count, delay = delay, life = life, size = { wid * k, wid * k * 0.7, 0 }, color = color, le = 0.35, bright = bright,
			speed = { sp * speedK * 0.45, sp * speedK }, spread = spread, dir = "Front", drag = o.drag or 9, acc = acc,
			orient = "VelocityParallel", rot = { 0, 0 }, squash = { len, len * 0.6, 0.2 }, z = 2, box = o.box,
		})
	end
	batch(math.ceil(n * 0.3), 0, P.hot, 3.2, 0.55, { 0.09, 0.16 }, 1.25, 3.2)
	batch(math.ceil(n * 0.45), 0.02, { P.hot, P.main }, 2.6, 0.7, { 0.14, 0.26 }, 1.0, 2.8)
	batch(math.floor(n * 0.25), 0.045, { P.main, P.deep }, 2.0, 0.9, { 0.2, 0.36 }, 0.7, 2.2, "svd_shard")
end

---------------------------------------------------------------- ④ 네 갈래 반짝: 둘레 r 안에서 dur 초 동안 시간차로 톡톡
function D.glints(pos: Vector3, P, n: number, r: number, o)
	o = o or {}
	local dur = o.dur or 0.18
	local s = o.size or 1
	for i = 1, n do
		local off = V3(rng:NextNumber(-1, 1), rng:NextNumber(-0.8, 1), rng:NextNumber(-1, 1)) * r
		local tex = if i % 3 == 0 then "svd_glint_c" elseif i % 2 == 0 then "svd_glint_b" else "svd_glint_a"
		local sz = s * rng:NextNumber(0.7, 1.5)
		local rot = if rng:NextNumber() < 0.5 then 0 else 45
		Kit.emit(pos + off, {
			tex = tex, n = 1, delay = (o.delay or 0.03) + dur * (i - 1) / math.max(1, n - 1) * rng:NextNumber(0.7, 1.1), life = { 0.1, 0.17 },
			size = { 0, sz, sz * 0.5, 0 }, color = if i % 2 == 0 then P.hot else P.main, le = 0.45, bright = 3.2, rot = { rot, rot }, rotSpeed = { -120, 120 }, z = 3,
		})
	end
end

---------------------------------------------------------------- ⑥ 불씨·금가루: 확 퍼졌다가 떠다니며 깜빡이고 떨어진다(전열 정비의 금빛 가루 결)
function D.motes(pos: Vector3, dir: Vector3?, P, n: number, o)
	o = o or {}
	local k = o.k or 1
	local cf = facing(pos, dir)
	-- 낱알 불씨(깜빡임): 확 퍼진 뒤 천천히 떨어진다. 붉게 식는 색은 뺌(어두운 곳에서 빨간 점 뭉치로 보임)
	Kit.emit(cf, {
		tex = "svd_dot", n = math.ceil(n * 1.4), delay = o.delay or 0.05, box = V3(0.5, 0.5, 0.5) * k, life = { 0.5, 1.1 }, size = { 0.13 * k, 0.11 * k, 0.07 * k, 0 }, color = { P.hot, P.hot, P.main }, le = 0.6, bright = 3.2,
		transp = { 0, 0.55, 0.05, 0.6, 0.1, 0.7, 1 }, speed = { 14 * k, 40 * k }, spread = if dir then 75 else 180, dir = "Front", drag = 3.2, acc = V3(0, -20, 0), z = 1,
	})
	-- 길게 끌리는 불씨 몇 개(속도 쪽으로 살짝 늘어남)
	Kit.emit(cf, {
		tex = "svd_needle", n = math.ceil(n * 0.4), delay = (o.delay or 0.05) + 0.02, life = { 0.4, 0.8 }, size = { 0.3 * k, 0.18 * k, 0 }, color = { P.hot, P.main }, le = 0.4, bright = 2.8,
		speed = { 12 * k, 30 * k }, spread = if dir then 80 else 180, dir = "Front", drag = 3, acc = V3(0, -30, 0), orient = "VelocityParallel", rot = { 0, 0 }, squash = { 1.6, 0.8, 0.2 }, z = 1,
	})
	-- 금가루 덩이: 점 수십 개짜리 그림이 천천히 가라앉으며 흩어진다(사용자가 좋아한 전열 정비의 「금빛 가루처럼 떨어지는」 결)
	local clumps = o.clumps or 1
	if clumps > 0 then
		Kit.emit(pos, {
			tex = "svd_dust", n = clumps, delay = (o.delay or 0.05) + 0.03, box = V3(1.2, 0.8, 1.2) * k, life = { 0.9, 1.4 }, size = { 1.4 * k, 3 * k, 3.8 * k }, color = { P.hot, P.hot, P.main }, le = 0.6, bright = 3,
			transp = { 0.05, 0.15, 0.5, 1 }, speed = { 0.5, 2.5 }, spread = 180, acc = V3(0, -3.2, 0), rot = { 0, 360 }, rotSpeed = { -25, 25 }, z = 0,
		})
		Kit.emit(pos, {
			tex = "svd_motes", n = clumps, delay = (o.delay or 0.05), life = { 0.45, 0.6 }, size = { 1.8 * k, 3.8 * k }, color = P.hot, le = 0.6, bright = 2.8,
			transp = { 0.05, 0.3, 1 }, rot = { 0, 360 }, speed = { 0, 1 }, fps = 30, z = 0,
		})
		-- 뒤늦게 솔솔 내려앉는 가루(0.5초 동안 조금씩)
		Kit.emit(CFrame.new(pos + V3(0, 0.8 * k, 0)), {
			tex = "svd_dot", rate = 26 * clumps, dur = 0.5, delay = (o.delay or 0.05) + 0.1, box = V3(2.4, 1.2, 2.4) * k, life = { 0.7, 1.2 }, size = { 0.1 * k, 0.08 * k, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3.2,
			transp = { 0.1, 0.6, 0.1, 0.7, 0.2, 1 }, speed = { 0.5, 2 }, spread = 40, dir = "Bottom", acc = V3(0, -2.5, 0), drag = 0.5, z = 0,
		})
	end
end

---------------------------------------------------------------- ⑤ 조각: 포물선으로 튀어 올랐다 떨어져 한 번 튕기고 구르다 작아진다
-- o.hot = 달궈진 조각(네온, 본색) 비율 0~1 · o.size · o.up · o.out · o.ground(바닥 높이, 없으면 아래로 쏴서 찾음)
local G = 68
function D.chips(pos: Vector3, dir: Vector3?, P, n: number, o)
	o = o or {}
	local names = Assets.sets.rock
	local gp = o.ground or Kit.ground(pos + V3(0, 1, 0), 14)
	local gy = if gp then gp.Y else pos.Y - 3
	for _ = 1, n do
		local name = names[rng:NextInteger(1, #names)]
		local target = rng:NextNumber(0.26, 0.6) * (o.size or 1)
		local base = Kit.base(name)
		local s = target / math.max(base.X, base.Y, base.Z) / Kit.TONE.size
		local hot = rng:NextNumber() < (o.hot or 0.4)
		local a = rng:NextNumber(0, TAU)
		local side = V3(math.cos(a), 0, math.sin(a))
		local outDir = if dir then (dir * rng:NextNumber(0.5, 1.3) + side * rng:NextNumber(0.2, 0.8)) else side
		local v = outDir.Unit * rng:NextNumber(7, 16) * (o.out or 1) + V3(0, rng:NextNumber(11, 21) * (o.up or 1), 0)
		if hot then
			target *= 0.6 -- 달궈진 조각은 작게(네온은 번져서 커 보인다)
			s *= 0.6
		end
		local m = Kit.mesh(name, CFrame.new(pos) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6)), s, if hot then P.hot else P.rock,
			{ material = if hot then Enum.Material.Neon else Enum.Material.Slate })
		if m then
			local p0 = pos + side * 0.2
			local half = target * 0.35
			local drop = math.max(0, p0.Y - (gy + half))
			local tl = (v.Y + math.sqrt(v.Y * v.Y + 2 * G * drop)) / G -- 땅에 닿는 시각
			local vy2 = math.min(9, math.abs(v.Y - G * tl) * 0.3)
			local t2 = 2 * vy2 / G
			local land = V3(p0.X + v.X * tl, gy + half, p0.Z + v.Z * tl)
			local flat = V3(v.X, 0, v.Z) * 0.4
			local axis = V3(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit
			local w = rng:NextNumber(9, 20)
			local rot0 = m.CFrame.Rotation
			local size0 = m.Size
			local life = tl + t2 + rng:NextNumber(0.25, 0.5)
			local cool = hot and P.main or nil -- 밝은 주황 → 본색까지만(더 식히면 어두운 곳에서 빨간 점으로 뜬다)
			Kit.run(life, function(alpha, t)
				local p: Vector3, turn: number
				if t < tl then
					p, turn = p0 + v * t - UP * (0.5 * G * t * t), w * t
				elseif t < tl + t2 then
					local b = t - tl
					p, turn = land + flat * b + UP * (vy2 * b - 0.5 * G * b * b), w * tl + w * 0.5 * b
				else
					local b = math.min(0.3, t - tl - t2)
					p, turn = land + flat * t2 + flat * (b - b * b / 0.6), w * tl + w * 0.5 * t2 + w * 0.2 * (b - b * b / 0.6)
				end
				m.CFrame = CFrame.new(p) * CFrame.fromAxisAngle(axis, turn) * rot0
				if cool then
					m.Color = P.hot:Lerp(cool, math.clamp(alpha * 1.4, 0, 1)) -- 달궈졌다 식는다
				end
				if alpha > 0.72 then
					m.Size = size0 * math.max(0.05, 1 - (alpha - 0.72) / 0.28)
				end
			end, function()
				m:Destroy()
			end)
		end
	end
end

---------------------------------------------------------------- 묶음: 몸·방패에 맞는 타격 한 번
-- w: 1 가벼움(평타) · 2 무거움(막타·치명) · 3 절정(스킬). dir = 힘이 가는 쪽(없으면 사방)
-- o: mine · r(반짝·가루가 퍼지는 반지름, 기본 w 에 따라) · chips(조각 수) · ring(false 면 고리 없음) · normal(고리 판 법선)
function D.hit(pos: Vector3, dir: Vector3?, P, w: number, o)
	o = o or {}
	if not D.on() then
		return
	end
	local lv = level(pos, o.mine)
	if lv == 0 then
		return
	end
	local q = if lv == 2 then 1 else 0.5
	local r = o.r or (0.9 + w * 0.5)
	D.pin(pos, P, 1.6 + w * 0.7, { lines = w >= 2 })
	if o.ring ~= false and w >= 2 then
		-- 몸 높이에서 세워지는 고리는 가는 선(ig_ring)으로: 번진 고리(svd_ring_soft)는 세우면 속이 찬 주황 공처럼 보였다
		D.ring(pos, o.normal, P, r * 3.2, { life = 0.2, color = P.hot, tex = "ig_ring", bright = 2.6 })
		if w >= 3 then
			Kit.after(0.05, function()
				D.ring(pos, o.normal, P, r * 4.2, { life = 0.26, color = P.main, t0 = 0.3, tex = "ig_ring", bright = 1.8 })
			end)
		end
	end
	D.needles(pos, dir, P, math.ceil((8 + w * 7) * q), { speed = 62 + w * 16, k = 0.8 + w * 0.12, spread = o.spread })
	if dir and w >= 2 then -- 반대쪽으로도 조금(맞은 쪽에서 튀는 것)
		D.needles(pos, -dir, P, math.ceil(4 * q), { speed = 40, k = 0.7, spread = 70 })
	end
	D.glints(pos, P, math.ceil((2 + w * 2) * q), r, { size = 0.7 + w * 0.2, dur = 0.12 + w * 0.05 })
	if (o.chips or 0) > 0 and lv == 2 then
		Kit.after(0.03, function()
			D.chips(pos, dir, P, o.chips, { hot = o.hot or 0.6, size = o.chipSize or 1, ground = o.ground })
		end)
	end
	D.motes(pos, dir, P, math.ceil((5 + w * 5) * q), { k = 0.85 + w * 0.15, clumps = if lv == 2 then math.max(0, w - 1) else 0 })
end

---------------------------------------------------------------- 묶음: 땅을 치는 타격(내려찍기·바닥 충격)
function D.ground(g: Vector3, dir: Vector3?, P, w: number, o)
	o = o or {}
	if not D.on() then
		return
	end
	local lv = level(g, o.mine)
	if lv == 0 then
		return
	end
	local q = if lv == 2 then 1 else 0.5
	local p = g + V3(0, 0.25, 0)
	D.pin(p + V3(0, 0.5, 0), P, 1.4 + w * 0.6, { lines = true })
	D.ring(g + V3(0, 0.12, 0), UP, P, 5 + w * 2.4, { life = 0.24, color = P.hot })
	-- 위로 치솟는 바늘(좁은 원뿔) + 바닥을 타고 퍼지는 바늘(낮게, 사방)
	D.needles(p, UP, P, math.ceil((6 + w * 5) * q), { speed = 58 + w * 14, spread = 38, k = 0.9 })
	Kit.emit(CFrame.new(p), {
		tex = "svd_needle", n = math.ceil((8 + w * 5) * q), delay = 0.01, life = { 0.12, 0.24 }, size = { 0.6, 0.4, 0 }, color = { P.hot, P.main }, le = 0.35, bright = 2.8,
		speed = { 30, 62 + w * 10 }, spread = { 180, 7 }, dir = "Front", drag = 8, orient = "VelocityParallel", rot = { 0, 0 }, squash = { 2.8, 1.6, 0.2 }, z = 2,
	})
	D.glints(p + V3(0, 0.6, 0), P, math.ceil((2 + w * 2) * q), 1.4 + w * 0.5, { size = 0.8, dur = 0.2 })
	if lv == 2 then
		Kit.after(0.02, function()
			D.chips(p, dir, P, o.chips or (3 + w * 2), { hot = 0.35, ground = g, up = 1.05 })
		end)
	end
	D.motes(p + V3(0, 0.4, 0), UP, P, math.ceil((5 + w * 4) * q), { k = 1, clumps = if lv == 2 then 1 else 0 })
end

---------------------------------------------------------------- 묶음: 칼이 지나가는 호를 따라 흩뿌림(휘두르는 0.07초 동안 차례로)
-- base: 호가 놓인 틀(호는 base 의 XZ 평면, 가운데 = base 원점, 앞 = −Z) · R: 호 반지름 · sign: +1 = 왼→오른, −1 = 오른→왼
function D.sweep(base: CFrame, R: number, sign: number, P, big: boolean, o)
	o = o or {}
	if not D.on() then
		return
	end
	local lv = level(base.Position, o.mine)
	if lv == 0 then
		return
	end
	local steps = if lv == 2 then (if big then 7 else 5) else 3
	local dur = o.dur or 0.075
	local span = math.rad(if big then 78 else 64)
	for i = 0, steps - 1 do
		local f = i / (steps - 1)
		Kit.after(dur * f, function()
			local th = (-span + 2 * span * f) * sign
			local onArc = base * V3(math.sin(th) * R, 0, -math.cos(th) * R)
			local tangent = base:VectorToWorldSpace(V3(math.cos(th), 0, math.sin(th)) * sign)
			local outward = base:VectorToWorldSpace(V3(math.sin(th), 0, -math.cos(th)))
			local fling = (tangent * 0.8 + outward * 0.6).Unit
			-- 칼끝에서 접선 쪽으로 털리는 바늘
			Kit.emit(CFrame.lookAt(onArc, onArc + fling), {
				tex = "svd_needle", n = if big then 3 else 2, life = { 0.1, 0.2 }, size = { 0.55, 0.35, 0 }, color = { P.hot, P.main }, le = 0.35, bright = 3,
				speed = { 22, 52 }, spread = 16, dir = "Front", drag = 8, orient = "VelocityParallel", rot = { 0, 0 }, squash = { 2.6, 1.4, 0.2 }, z = 3,
			})
			-- 칼길에 남아 깜빡이다 떨어지는 불씨
			Kit.emit(CFrame.lookAt(onArc, onArc + fling), {
				tex = "svd_dot", n = if big then 2 else 1, delay = 0.02, life = { 0.4, 0.85 }, size = { 0.16, 0.13, 0.08, 0 }, color = { P.hot, P.main, P.deep }, le = 0.5, bright = 3,
				transp = { 0, 0.5, 0.05, 0.6, 1 }, speed = { 3, 12 }, spread = 40, dir = "Front", drag = 4, acc = V3(0, -9, 0), z = 2,
			})
			if i == steps - 1 or (big and i == math.floor(steps / 2)) then -- 칼끝 반짝
				D.glints(onArc, P, 1, 0.3, { size = if big then 1.3 else 0.9, delay = 0, dur = 0.01 })
			end
		end)
	end
	if big and lv == 2 then -- 막타: 칼길 가운데에 금가루 한 장이 남는다
		local mid = base * V3(0, 0, -R * 0.9)
		Kit.emit(mid, {
			tex = "svd_flock", n = 1, delay = dur, life = { 0.6, 0.9 }, size = { R * 0.9, R * 1.5 }, color = { P.hot, P.main }, le = 0.5, bright = 2.4, transp = { 0.2, 0.4, 1 },
			speed = { 0.5, 1.5 }, acc = V3(0, -3, 0), rot = { 0, 360 }, rotSpeed = { -20, 20 }, z = 1,
		})
	end
end

return D
