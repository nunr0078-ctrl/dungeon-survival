-- 겹 빛줄기 (12-18, 사용자 「중력장·화살비에 작은 참격 같은 게 우수수 나오잖아 — 그런 효과도 다 여러 개 겹쌓아서 안 어색하게,
--                     하나만 툭 던져 넣으면 어색하다」)
--   원인: 바늘·빛줄기·불티를 입자 그림 한 장(spark · windline · svd_needle)으로 뿌림 → 줄기 하나하나가 납작한 「작은 칼금 한 장」으로 보임
--   짜임: 줄기 하나마다 같은 머리·꼬리를 공유하는 빔 세 겹 + 꼬리에 남는 빛 가루 + (땅에 닿으면) 반짝·튐
--     ① 넓은 번짐(부드러운 빛 그림, 옅게 — 줄기 둘레에 색이 번짐)
--     ② 본색 몸(머리 굵고 꼬리 가늘게 · 머리 흰빛 → 몸 본색 → 꼬리 진한 색)
--     ③ 흰 심지(아주 가늘게, 머리 쪽만)
--     ④ 지나간 자리에 남아 깜빡이며 떨어지는 빛 가루
--     ⑤ 땅에 꽂히면 작은 반짝 + 튀는 가루(o.land)
--   세 빔이 같은 두 점(머리·꼬리)에 붙어 있어 겹이 어긋나지 않는다 — 입자를 세 번 뿌리면 서로 다른 자리에 떨어져 「겹」이 아니라 「셋」이 됨
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.VfxKit)
local Assets = require(ReplicatedStorage.Shared.Config.VfxAssets)

local St = {}
local V3 = Vector3.new
local rng = Random.new()
local MAX = 240 -- 한꺼번에 살아 있는 줄기 수 상한(넘으면 새 줄기를 건너뜀)

local function texId(name: string): string
	local a = Assets.tex[name]
	return if a then a.id else ""
end
local GLOW = texId("glow")
local DOT = texId("svd_dot")

type Streak = {
	tail: Attachment,
	head: Attachment,
	beams: { { b: Beam, w0: number, w1: number } },
	em: ParticleEmitter?,
	pos: Vector3,
	vel: Vector3,
	dir: Vector3,
	acc: Vector3,
	drag: number,
	t: number,
	life: number,
	len: number,
	land: number?,
	landFx: number,
	P: any,
	fin: number?,
	wk: number,
	born: number,
}
type Stream = { rate: number, dur: number, t: number, acc: number, spawn: () -> (Vector3, Vector3), o: any, dead: boolean, born: number }

local live: { Streak } = {}
local streams: { Stream } = {}
local conn: RBXScriptConnection? = nil

local function nseq(points: { { number } }): NumberSequence
	local kp = {}
	for _, p in points do
		table.insert(kp, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	return NumberSequence.new(kp)
end

local function cseq(points: { { any } }): ColorSequence
	local kp = {}
	for _, p in points do
		table.insert(kp, ColorSequenceKeypoint.new(p[1], Kit.tone(p[2])))
	end
	return ColorSequence.new(kp)
end

local function beam(a0: Attachment, a1: Attachment, tex: string, w0: number, w1: number, col: ColorSequence, tr: NumberSequence, le: number, br: number): Beam
	local b = Instance.new("Beam")
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.Texture = tex
	b.TextureMode = Enum.TextureMode.Stretch
	b.TextureLength = 1
	b.FaceCamera = true
	b.Segments = 1
	b.Width0 = w0
	b.Width1 = w1
	b.Color = col
	b.Transparency = tr
	b.LightEmission = le
	b.LightInfluence = 0
	b.Brightness = br
	b.ZOffset = 0.5
	b.Parent = a0
	return b
end

local function landFx(pos: Vector3, P)
	Kit.emit(pos + V3(0, 0.15, 0), {
		tex = "svd_glint_a", n = 1, life = { 0.08, 0.12 }, size = { 0, 0.55, 0 }, color = P.hot, le = 0.45, bright = 3.2, rot = { 0, 90 }, z = 3,
	})
	Kit.emit(pos + V3(0, 0.1, 0), {
		tex = "svd_dot", n = 3, life = { 0.25, 0.45 }, size = { 0.1, 0.07, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3.2,
		speed = { 3, 7 }, dir = "Top", spread = 60, acc = V3(0, -20, 0), drag = 2, z = 2,
	})
end

local function kill(s: Streak)
	if s.em then
		s.em.Enabled = false
	end
	for _, bb in s.beams do
		bb.b:Destroy()
	end
	s.tail:Destroy()
	local h = s.head
	task.delay(0.6, function()
		h:Destroy()
	end)
end

local function step(real: number)
	local warp = Kit.warp -- 시간 멈춤·되감기(강화 보호권)
	-- 흐름(초당 rate 개씩 계속 뿜음)
	for i = #streams, 1, -1 do
		local f = streams[i]
		local dt = if warp and f.born <= warp.upto then math.max(0, real * warp.k) else real
		f.t += dt
		if f.dead or f.t >= f.dur then
			table.remove(streams, i)
		else
			f.acc += f.rate * dt
			while f.acc >= 1 and not f.dead do
				f.acc -= 1
				local ok, p, v = pcall(f.spawn)
				if ok then
					St.one(p, v, f.o)
				else
					f.dead = true
					warn("[VfxStreak]", p)
				end
			end
		end
	end
	for i = #live, 1, -1 do
		local s = live[i]
		local back = warp ~= nil and s.born <= warp.upto
		local dt = if back then real * (warp :: any).k else real
		s.t += dt
		if back and s.em then
			s.em.TimeScale = math.max(0, (warp :: any).k)
		end
		if back and dt <= 0 then -- 온 길을 거꾸로: 태어난 자리로 돌아가면 사라짐
			if s.em and dt < 0 then
				s.em:Clear()
				s.em.Enabled = false
			end
			s.fin = nil
			s.pos += s.vel * dt
			if s.drag > 0 then
				s.vel /= math.max(0.2, 1 + s.drag * dt)
			end
			s.vel += s.acc * dt
			if s.vel.Magnitude > 0.05 then
				s.dir = s.vel.Unit
			end
			if s.t <= 0 then
				kill(s)
				table.remove(live, i)
			else
				s.head.WorldPosition = s.pos
				s.tail.WorldPosition = s.pos - s.dir * s.len * math.min(1, s.t / 0.05)
			end
		elseif s.fin then
			s.fin -= dt
			local u = math.max(0, s.fin / 0.07)
			s.tail.WorldPosition = s.pos - s.dir * s.len * u
			if s.fin <= 0 then
				kill(s)
				table.remove(live, i)
			end
		else
			s.vel += s.acc * dt
			if s.drag > 0 then
				s.vel *= math.max(0, 1 - s.drag * dt)
			end
			s.pos += s.vel * dt
			if s.vel.Magnitude > 0.05 then
				s.dir = s.vel.Unit
			end
			if s.land and s.pos.Y <= s.land then
				s.pos = V3(s.pos.X, s.land, s.pos.Z)
				if rng:NextNumber() < s.landFx then
					landFx(s.pos, s.P)
				end
				s.fin = 0.07
			elseif s.t >= s.life then
				s.fin = 0.07
			end
			local grow = math.min(1, s.t / 0.05)
			local u = s.t / s.life
			local wk = if u > 0.7 then math.max(0.25, 1 - (u - 0.7) / 0.3 * 0.75) else 1
			if math.abs(wk - s.wk) > 0.04 then
				s.wk = wk
				for _, bb in s.beams do
					bb.b.Width0 = bb.w0 * wk
					bb.b.Width1 = bb.w1 * wk
				end
			end
			s.head.WorldPosition = s.pos
			s.tail.WorldPosition = s.pos - s.dir * s.len * grow * (if u > 0.7 then wk else 1)
		end
	end
	if #live == 0 and #streams == 0 and conn then
		conn:Disconnect()
		conn = nil
	end
end

local function ensure()
	if not conn then
		conn = RunService.RenderStepped:Connect(step)
	end
end

-- 줄기 하나: pos 에서 vel 로 날아감
-- o = { P, w(머리 굵기, 기본 0.22), len(길이, 없으면 속도 × lenT), lenT(0.045), minLen, maxLen, life={a,b}, acc, drag, land(땅 높이 Y),
--       landFx(땅에 닿을 때 반짝 확률 0.5), dots(꼬리 빛 가루 초당 수, false 면 없음), dotAcc, glow(번짐 배율 1), k(전체 크기 배율) }
function St.one(pos: Vector3, vel: Vector3, o)
	if #live >= MAX then
		return
	end
	local P = o.P
	local k = o.k or 1
	local w = (o.w or 0.22) * k
	local sp = vel.Magnitude
	local len = o.len and o.len * k or math.clamp(sp * (o.lenT or 0.045), o.minLen or 0.5, o.maxLen or 6) * k
	local life = o.life or { 0.2, 0.3 }
	if type(life) == "number" then
		life = { life, life }
	end
	local terrain = Workspace.Terrain
	local tail = Instance.new("Attachment")
	local head = Instance.new("Attachment")
	tail.WorldPosition = pos
	head.WorldPosition = pos
	tail.Parent = terrain
	head.Parent = terrain
	local beams = {}
	local gk = o.glow or 1
	-- ① 넓은 번짐
	table.insert(beams, {
		b = beam(tail, head, GLOW, w * 1.1 * gk, w * 3.4 * gk, cseq({ { 0, P.deep }, { 0.6, P.main }, { 1, P.main } }), nseq({ { 0, 1 }, { 0.5, 0.75 }, { 1, 0.5 } }), 1, 1.4),
		w0 = w * 1.1 * gk,
		w1 = w * 3.4 * gk,
	})
	-- ② 본색 몸
	table.insert(beams, {
		b = beam(tail, head, "", 0, w, cseq({ { 0, P.deep }, { 0.5, P.main }, { 0.88, P.main }, { 1, P.hot } }), nseq({ { 0, 1 }, { 0.45, 0.5 }, { 1, 0.15 } }), 0.45, 1.7),
		w0 = 0,
		w1 = w,
	})
	-- ③ 흰 심지
	table.insert(beams, {
		b = beam(tail, head, "", 0, w * 0.3, cseq({ { 0, P.hot }, { 1, P.hot } }), nseq({ { 0, 1 }, { 0.6, 1 }, { 1, 0.1 } }), 0.6, 2.8),
		w0 = 0,
		w1 = w * 0.34,
	})
	-- ④ 꼬리 빛 가루
	local em: ParticleEmitter? = nil
	if o.dots ~= false then
		local e = Instance.new("ParticleEmitter")
		e.Texture = DOT
		e.Rate = (if type(o.dots) == "number" then o.dots else 26)
		e.Lifetime = NumberRange.new(0.25, 0.5)
		e.Size = nseq({ { 0, 0.07 * k }, { 1, 0 } })
		e.Speed = NumberRange.new(0, 0.6)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Acceleration = o.dotAcc or V3(0, -3, 0)
		e.Drag = 1
		e.LightEmission = 0.6
		e.LightInfluence = 0
		e.Brightness = 3.2
		e.Color = cseq({ { 0, P.hot }, { 1, P.main } })
		e.Transparency = nseq({ { 0, 0.1 }, { 0.3, 0.7 }, { 0.55, 0.15 }, { 0.8, 0.6 }, { 1, 1 } })
		e.ZOffset = 1
		e.Parent = head
		em = e
	end
	local s: Streak = {
		tail = tail,
		head = head,
		beams = beams,
		em = em,
		pos = pos,
		vel = vel,
		dir = if sp > 0.05 then vel.Unit else V3(0, 1, 0),
		acc = o.acc or Vector3.zero,
		drag = o.drag or 0,
		t = 0,
		life = rng:NextNumber(life[1], life[2]),
		len = len,
		land = o.land,
		landFx = o.landFx or 0.5,
		P = P,
		fin = nil,
		wk = 1,
		born = os.clock(),
	}
	table.insert(live, s)
	ensure()
end

-- 한꺼번에 n 개
function St.burst(n: number, spawn: () -> (Vector3, Vector3), o)
	for _ = 1, n do
		local p, v = spawn()
		St.one(p, v, o)
	end
end

-- dur 초 동안 초당 rate 개 — 반환값의 stop() 으로 일찍 끝냄
function St.stream(rate: number, dur: number, spawn: () -> (Vector3, Vector3), o)
	local f: Stream = { rate = rate, dur = dur, t = 0, acc = 0, spawn = spawn, o = o, dead = false, born = os.clock() }
	table.insert(streams, f)
	ensure()
	return {
		stop = function()
			f.dead = true
		end,
	}
end

-- upto 까지 생긴 줄기·흐름을 바로 치움(되감기 끝)
function St.purge(upto: number)
	for i = #streams, 1, -1 do
		if streams[i].born <= upto then
			table.remove(streams, i)
		end
	end
	for i = #live, 1, -1 do
		if live[i].born <= upto then
			kill(live[i])
			table.remove(live, i)
		end
	end
end

---------------------------------------------------------------- 자주 쓰는 자리
-- 원판 안 아무 데나(가운데 c · 반지름 r)
function St.disk(c: Vector3, r: number): Vector3
	local a = rng:NextNumber(0, math.pi * 2)
	local d = math.sqrt(rng:NextNumber()) * r
	return c + V3(math.cos(a) * d, 0, math.sin(a) * d)
end

-- 원 둘레(가운데 c · 반지름 r) — 반환: 자리, 바깥쪽 방향
function St.rim(c: Vector3, r: number): (Vector3, Vector3)
	local a = rng:NextNumber(0, math.pi * 2)
	local out = V3(math.cos(a), 0, math.sin(a))
	return c + out * r, out
end

-- 구 겉면(가운데 c · 반지름 r) — 반환: 자리, 바깥쪽 방향
function St.shell(c: Vector3, r: number): (Vector3, Vector3)
	local v = rng:NextUnitVector()
	return c + v * r, v
end

function St.rand(a: number, b: number): number
	return rng:NextNumber(a, b)
end

-- 상자 안 아무 데나
function St.box(c: Vector3, box: Vector3): Vector3
	return c + V3(rng:NextNumber(-0.5, 0.5) * box.X, rng:NextNumber(-0.5, 0.5) * box.Y, rng:NextNumber(-0.5, 0.5) * box.Z)
end

-- 원뿔 안 아무 방향(axis 둘레 spread 도)
function St.cone(axis: Vector3, spread: number): Vector3
	local cf = CFrame.lookAt(Vector3.zero, axis)
	local a = rng:NextNumber(0, math.pi * 2)
	local t = math.rad(spread) * math.sqrt(rng:NextNumber())
	return cf:VectorToWorldSpace(V3(math.cos(a) * math.sin(t), math.sin(a) * math.sin(t), -math.cos(t)))
end

return St
