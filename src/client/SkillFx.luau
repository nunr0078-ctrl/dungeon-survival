-- 직업 스킬 연출 (12-11 4단계) — 서버 cast 이벤트 { id, who, pos, dir, … } 하나로 「동작 + 전용 이펙트 + 소리 + 흔들림」을 낸다
--   동작은 쓴 사람 화면에서만 튼다(다른 사람에겐 로블록스가 복제). 이펙트는 모두에게, 동작의 타격 시점(Anims.skill[id].at)에 맞춰 낸다
--   서버도 같은 시점에 피해를 준다(Skills.luau 의 task.delay) → 칼·방패가 닿는 순간 숫자가 뜬다
--   직업을 하나씩 채운다: 전사(12-11) → 도적 → 궁수 → 마법사
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Anims = require(ReplicatedStorage.Shared.Config.Anims)
local AnimPlay = require(script.Parent.AnimPlay)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local ScreenFx = require(script.Parent.ScreenFx)
local Sfx = require(script.Parent.Sfx)
local Vfx = require(script.Parent.Vfx)
local Layers = require(script.Parent.VfxLayers) -- 12-12: 모든 기술은 이 층 재료로(일관성)

local Kit, Fx = Vfx.Kit, Vfx.Fx
local qrng = Random.new()
local player = Players.LocalPlayer
local SkillFx = {}
local H: { [string]: (e: any, mine: boolean, ch: Model?, root: BasePart?) -> () } = {}

local V3 = Vector3.new
local WHITE = Color3.new(1, 1, 1)
local UP = V3(0, 1, 0)
local FEET = V3(0, -2.7, 0) -- 몸 가운데 → 발밑

local function at(id: string): number
	return Anims.impact(id) -- 12-12: 준비 동작을 느리게 튼 만큼 늦춘 실제 타격 순간
end

-- 내 화면 흔들림: 내가 썼으면 그대로, 남이 썼으면 가까울 때만 약하게
local function shake(mine: boolean, pos: Vector3, amount: number)
	if mine then
		ScreenFx.shake(amount)
		return
	end
	local ch = player.Character
	local r = ch and ch:FindFirstChild("HumanoidRootPart")
	if r and r:IsA("BasePart") and (r.Position - pos).Magnitude < 28 then
		ScreenFx.shake(amount * 0.4)
	end
end

local function flatDir(e): Vector3
	local d = e.dir
	if typeof(d) ~= "Vector3" or d.Magnitude < 0.01 then
		return V3(0, 0, -1)
	end
	d = V3(d.X, 0, d.Z)
	return if d.Magnitude > 0.01 then d.Unit else V3(0, 0, -1)
end

---------------------------------------------------------------- 전사

-- 12-12 밤: 전사 스킬 전부 §11(VfxLayers) 틀로 — 공격은 ember, 전열 정비는 holy, 불굴은 blood
--   일반 스킬 등급(§11.4): ① 짧게(0.2~0.3) ② 전부(화면 튐 약하게) ③ 하나 ④ 둘 이상 ⑤ 흉터 또는 불씨

-- 돌진 베기: 박차고 나간 자리에 그을린 자국·불티가 남고 → 끝에서 크게 벤다(평타보다 큰 결 잔상 + 절정)
H.W_Charge = function(e, mine, ch)
	local P = Layers.PAL.ember
	local dir = flatDir(e)
	local a = e.pos
	local dist = e.dist or 8
	local b = a + dir * dist
	if mine then
		AnimPlay.skill("W_Charge")
	end
	if ch then
		AnimPlay.trail(ch, P.main, 0.36, 0.02)
	end
	Sfx.layer("dash", a, { mine = mine })
	local g0 = Kit.ground(a + V3(0, 1, 0)) or (a + FEET)
	Layers.dustPuff(g0, P, 3.2, 2) -- 박차는 흙먼지
	Layers.crack(g0, P, 4.5, math.deg(math.atan2(-dir.X, -dir.Z)), { grow = 0.12, life = 0.6, bright = 3, scarLife = 1.6 })
	-- 지나간 자리: 바람 결 + 그을린 자국 두 곳
	Kit.emit(CFrame.lookAt(a + V3(0, 0.3, 0), b + V3(0, 0.3, 0)), {
		tex = "spark", n = 12, box = V3(3.2, 2.6, 2), life = { 0.14, 0.24 }, size = { 2.6, 1.2, 0 }, color = { P.hot, P.main }, bright = 2.6, le = 0.8,
		speed = { 26, 46 }, spread = 3, dir = "Front", orient = "VelocityParallel", rot = { 0, 0 }, squash = { 2.4, 1 }, drag = 3,
	})
	for k = 1, 2 do
		Kit.after(k * 0.06, function()
			local p0 = a + dir * (dist * k / 3)
			local pt = Kit.ground(p0 + V3(0, 1, 0)) or (p0 + FEET)
			Kit.floor("ig_crack_scar", pt, 4, P.dark, { life = 1.4, fadeIn = 0.1, fadeOut = 0.7, yaw = math.deg(math.atan2(-dir.X, -dir.Z)) + 90, t0 = 0.25, li = 1, z = 1 })
		end)
	end
	Kit.after(at("W_Charge"), function()
		local gb = Kit.ground(b + V3(0, 1, 0)) or (b + FEET)
		Layers.core(gb + dir * 1.5, P, 0.55, mine, { stop = 0.06, h = 1.6 })
		Vfx.slash(b - dir * 2.5, dir, 10, true, P.main, "l2r", true, P)
		Layers.shock(gb + dir * 2, P, 6, { wind = true })
		Layers.dustSkirt(gb + dir * 2, P, 0.6, 6, { r0 = 1.2 })
		Sfx.layer("swing", b, { vol = 1.15, pitch = 0.9, mine = mine })
		shake(mine, b, 0.14)
	end)
end

-- 도발의 함성: 기를 모았다가 함성과 함께 소리 결 고리 셋이 퍼지고, 발밑 충격파·흙먼지
H.W_Taunt = function(e, mine)
	local P = Layers.PAL.ember
	local pos = e.pos
	local r = e.r or 10
	if mine then
		AnimPlay.skill("W_Taunt")
	end
	local g = Kit.ground(pos + V3(0, 1, 0)) or (pos + FEET)
	local T = at("W_Taunt")
	Kit.after(math.max(0, T - 0.25), function()
		Layers.anticipate(g, P, { r = 5, lead = 0.25, n = 14 })
	end)
	Kit.after(T, function()
		local head = pos + V3(0, 1.6, 0)
		Layers.core(head - V3(0, 1.1, 0), P, 0.5, mine, { stop = 0, h = 1.2, ground = false })
		Sfx.layer("growl", head, { mine = mine }) -- 함성 밑에 짐승 같은 그르렁(사람 목소리는 안 씀 — 캐릭터 성별·종족이 제각각)
		for k = 0, 2 do -- 소리 결: 얼굴 앞에서 퍼지는 고리 셋(시간차)
			Kit.after(k * 0.07, function()
				Kit.board("ig_ring", head, r * 0.9, if k == 0 then P.hot else P.main, { life = 0.32, from = 0.12, grow = 1, fadeOut = 0.2, bright = 2.6 - k * 0.4, t0 = 0.1 + k * 0.15 })
			end)
		end
		Kit.emit(head, {
			tex = "windline", n = 14, shape = "Sphere", style = "Surface", box = V3(3, 3, 3), life = { 0.18, 0.3 }, size = { 2.5, 4.5 }, color = P.hot, bright = 1.6, le = 0.6,
			transp = { 0.4, 1 }, speed = { 22, 36 }, drag = 3, orient = "VelocityParallel", rot = { 90, 90 },
		})
		Layers.shock(g, P, r * 0.8)
		Layers.dustSkirt(g, P, 0.7, 8, { r0 = 1.4 })
		shake(mine, pos, 0.16)
	end)
end

-- 방패 강타: 방패가 닿는 자리에 세로로 선 충격 테(본색) + 흰 번쩍 + 쇳불티, 맞은 자리 균열
H.W_Bash = function(e, mine)
	local P = Layers.PAL.ember
	local dir = flatDir(e)
	local tp = if typeof(e.target) == "Vector3" then e.target else e.pos + dir * 4
	if mine then
		AnimPlay.skill("W_Bash")
	end
	local T = at("W_Bash")
	Kit.after(math.max(0, T - 0.22), function()
		Layers.anticipate(Kit.ground(e.pos + dir * 1.5 + V3(0, 1, 0)) or (e.pos + FEET), P, { r = 4, lead = 0.22, n = 10 })
	end)
	Kit.after(T, function()
		local hitAt = tp - dir * 1.2
		local perp = CFrame.lookAt(hitAt, hitAt + dir) * CFrame.Angles(math.rad(-90), 0, 0)
		Layers.core(hitAt - V3(0, 1.2, 0), P, 0.6, mine, { stop = 0.07, h = 1.2, ground = false })
		Sfx.layer("metal", hitAt, { mine = mine }) -- 방패가 닿는 쇳소리
		Kit.plane("ig_ring", perp, 9, P.hot, { life = 0.24, from = 0.15, grow = 1, fadeOut = 0.14, bright = 3, double = true })
		Kit.plane("ig_ring", perp * CFrame.new(0, 0.6, 0), 7, P.main, { life = 0.38, from = 0.2, grow = 1, fadeOut = 0.24, bright = 2.4, double = true, t0 = 0.15 })
		Layers.sparks(hitAt, P, 16, 32, { spread = { 60, 60 } })
		local g = Kit.ground(tp + V3(0, 1, 0))
		if g then
			Layers.crack(g, P, 6, nil, { grow = 0.14, life = 0.7, bright = 3.2, scarLife = 2 })
			Layers.dustPuff(g, P, 3, 2)
			Sfx.layer("crack", g, { vol = 0.6, mine = mine })
		end
		Vfx.play("stun", tp - V3(0, 2.5, 0), dir, 1.5)
		shake(mine, hitAt, 0.2)
	end)
end

-- 회전 베기: 도는 동안 몸 둘레에 결 잔상이 번갈아 감기고, 0.36초마다 발밑에 충격 테·낮은 흙먼지
H.W_Whirl = function(e, mine, ch, root)
	local P = Layers.PAL.ember
	local dur = e.dur or 2
	if mine then
		AnimPlay.skill("W_Whirl", { loopFor = dur })
	end
	if ch then
		AnimPlay.trail(ch, P.main, dur, 0)
	end
	local STEP = 0.18 -- 띠 하나가 굵게 보이는 시간이 0.1초쯤이라 0.25초 간격은 사이가 비어 보였다
	local n = math.max(1, math.floor(dur / STEP + 0.5))
	local full = Layers.full(mine, e.pos)
	for i = 0, n - 1 do
		Kit.after(i * STEP, function()
			local p = if root and root.Parent then root.Position else e.pos
			p += V3(0, -0.6 + (i % 2) * 0.6, 0)
			local d = CFrame.Angles(0, i * 2.3, 0):VectorToWorldSpace(V3(0, 0, -1))
			local style = if i % 2 == 0 then "l2r" else "r2l"
			Vfx.slash(p, d, 8, false, P.main, style, false, P)
			Vfx.slash(p, -d, 8, false, P.main, style, false, P)
			if i % 2 == 0 then
				local g = Kit.ground(p + V3(0, 1, 0))
				if g then
					Kit.floor("ig_ring", g, 11, P.main, { life = 0.3, from = 0.3, grow = 1, fadeOut = 0.18, bright = 2.2, t0 = 0.2, z = 5 })
					if full then
						Layers.dustSkirt(g, P, 0.45, 4, { r0 = 1.2, sfx = false })
					end
				end
			end
			if i % 2 == 0 then -- 휙 소리는 두 번에 한 번(0.36초), 높낮이를 조금씩 바꿔 같은 소리 반복처럼 안 들리게
				Sfx.layer("swing", p, { vol = 0.75, pitch = 0.92 + (i % 4) * 0.04, mine = mine, gap = 0.1 })
			end
			if i % 4 == 0 then
				Sfx.layer("fireS", p, { vol = 0.7, mine = mine })
			end
		end)
	end
	local g = Kit.ground(e.pos, 6)
	if g then
		Layers.embers(g, P, V3(9, 0.3, 9), { delay = 0.2, dur = dur, rate = 14 })
	end
end

-- 사슬 갈고리: 손에서 대상까지 쇠줄이 뻗고, 걸린 자리에 번쩍·불티
H.W_Chain = function(e, mine, _, root)
	local P = Layers.PAL.ember
	local dir = flatDir(e)
	local tp = if typeof(e.target) == "Vector3" then e.target else e.pos + dir * 10
	if mine then
		AnimPlay.skill("W_Chain")
	end
	Kit.after(at("W_Chain"), function()
		local from = (if root and root.Parent then root.Position else e.pos) + dir * 1.3 + V3(0, 0.7, 0)
		Fx.beam(from, tp, 0.22, 0.22, P.rock:Lerp(P.hot, 0.55), 0.24, 0.12)
		Kit.after(0.05, function()
			Kit.board("flare", tp, 4.5, P.hot, { life = 0.08, fadeOut = 0.06, bright = 3, double = true })
			Kit.board("burst_star", tp, 4.2, P.main, { life = 0.16, flip = true, bright = 3, double = true })
			Layers.sparks(tp, P, 12, 24, { spread = { 80, 80 } })
			Sfx.layer("metal", tp, { vol = 0.55, pitch = 1.1, mine = mine })
		end)
		Sfx.layer("chain", from, { mine = mine })
	end)
end

-- 방패 막기: 몸 앞에 본색 육각 방패 무늬가 버티는 동안 떠 있다(몸을 따라다님) — 세워질 때 흰 번쩍·테
H.W_Block = function(e, mine, _, root)
	local P = Layers.PAL.ember
	local dir = flatDir(e)
	local dur = e.dur or 1.5
	if mine then
		ShoulderCamera.faceAim(dur) -- 막는 동안은 조준 쪽(앞)을 계속 본다(막기는 정면만 막음)
		AnimPlay.skill("W_Block")
	end
	Kit.after(at("W_Block"), function()
		local function frontCF(): CFrame
			local base = if root and root.Parent then root.CFrame else CFrame.lookAt(e.pos, e.pos + dir)
			local f = base.Position + base.LookVector * 2.7 + V3(0, 0.2, 0)
			return CFrame.lookAt(f, f + base.LookVector) * CFrame.Angles(math.rad(-90), 0, 0)
		end
		local life = dur - at("W_Block")
		local p1 = Kit.plane("hex", frontCF(), 7.5, P.main, { life = life, from = 0.5, grow = 1, fadeOut = 0.3, bright = 1.9, double = true, t0 = 0.2, color2 = P.deep })
		Kit.plane("hex", frontCF(), 7.5, P.hot, { life = 0.12, from = 0.85, grow = 1.1, fadeOut = 0.1, bright = 2.6, double = true, z = 1 })
		Kit.plane("ig_ring", frontCF(), 9.5, P.hot, { life = 0.3, from = 0.3, grow = 1, fadeOut = 0.2, bright = 2.4, double = true })
		if p1 then
			Kit.run(life - 0.02, function()
				if p1.Parent then
					p1.CFrame = Kit.planeCF(frontCF())
				end
			end)
		end
		Sfx.layer("metal", e.pos, { vol = 0.5, pitch = 0.8, mine = mine }) -- 방패 세우는 쇳소리 + 솟는 바람
		Sfx.layer("rise", e.pos, { vol = 0.8, mine = mine })
	end)
end

-- 대지 가르기 v3 (12-12 밤 사용자 확정 = 「최소 품질」 기준) — VfxLayers 5박자 그대로(docs/VFX_GUIDE.md §11)
--   ① 기 모으기 0.38초 ② 멈칫·번쩍·화면 튐 ③ 다섯 갈래 「틈이 벌어진 바위 가시」 ④ 충격파·바닥 바람선·흙먼지·불티 ⑤ 균열 흉터·불씨
--   성능(12-12 측정): 처음 197부품·60입자·70판 → 갈래 장식을 갈래마다 2곳으로 줄여 예산(§11.7) 안으로
H.W_Quake = function(e, mine, ch)
	local P = Layers.PAL.ember
	local dir = flatDir(e)
	local feet = e.pos + FEET
	if mine then
		AnimPlay.skill("W_Quake")
	end
	local T = at("W_Quake")
	local hit0 = feet + dir * 2.2
	local g = Kit.ground(hit0 + V3(0, 2, 0)) or hit0
	local full = Layers.full(mine, g)
	Kit.after(math.max(0, T - 0.38), function()
		Layers.anticipate(g, P, { r = 7, lead = 0.38, ch = ch, power = 1 })
	end)
	local function wave(power: number)
		Layers.core(g, P, power, mine)
		Layers.crack(g, P, 15 * power, math.deg(math.atan2(-dir.X, -dir.Z)), { hotLayer = true, life = 1.25, scarLife = 3.2 })
		Layers.shock(g, P, 15 * power)
		Layers.dustSkirt(g, P, power, if full then 9 else 5)
		Kit.rocks(g + dir * 4, 9 * power, if full then 8 else 4, P.rock, { size = 1.1 })
		Layers.sparks(g + V3(0, 0.8, 0), P, 30, 38 * power)
		for _, deg in { -38, -19, 0, 19, 38 } do
			local d = CFrame.Angles(0, math.rad(deg), 0):VectorToWorldSpace(dir)
			local center = deg == 0
			local lag = math.abs(deg) / 19 * 0.03
			local count = if center then 7 else 5
			local step = if center then 2.6 else 2.4
			local right = d:Cross(Vector3.yAxis).Unit
			local yaw = math.deg(math.atan2(-d.X, -d.Z))
			for i = 1, count do
				Kit.after(lag + i * 0.045, function()
					local p0 = g + d * (i * step) + right * qrng:NextNumber(-0.8, 0.8)
					local pt = Kit.ground(p0 + V3(0, 3, 0)) or p0
					local k = (1.0 + i * 0.16) * (if center then 1.12 else 0.86) * power
					Layers.rockSpike(pt, d, k, 0.85 - i * 0.03, P)
					if center then -- 가시가 솟는 소리: 가운데 갈래만(소리 수 예산), 멀어질수록 조금 높게
						Sfx.layer("crack", pt, { vol = 0.3, pitch = 1.15 + i * 0.03, gap = 0.03, mine = mine })
					end
					local mark = i == 2 or i == count - 1 -- 갈래마다 두 곳만 장식(성능 예산)
					if mark then
						Layers.crack(pt, P, k * 5.5, yaw + qrng:NextNumber(-40, 40), { grow = 0.18, life = 0.9, bright = 3.4, scarLife = 2.8 })
						local sz = qrng:NextNumber(5.5, 9) * power
						Kit.board("ig_streak", pt + V3(0, sz * 0.45, 0), sz, P.main, { life = 0.36, from = 0.55, grow = 1.25, fadeOut = 0.26, bright = 3.2 })
					end
					if full and (i == 3 or i == count) then
						Layers.dustPuff(pt, P, 3 * k, 1)
						Layers.sparks(pt + V3(0, 0.6, 0), P, 4, 18, { spread = { 35, 35 }, acc = V3(0, -50, 0), life = { 0.25, 0.45 } })
					end
				end)
			end
			if deg % 38 == 0 then -- 바깥 두 갈래·가운데 끝: 흙먼지 기둥 + 빛
				Kit.after(lag + count * 0.045 + 0.05, function()
					local tip0 = g + d * (count * step + 1)
					local tip = Kit.ground(tip0 + V3(0, 3, 0)) or tip0
					Layers.dustPuff(tip, P, 4.4 * power, 2)
					Kit.flash(tip + V3(0, 1.5, 0), P.main, 9, 0.15, 1.4)
				end)
			end
		end
		Layers.embers(g + dir * 7, P, V3(12 * power, 0.3, 14 * power))
		Sfx.layer("rumble", g + dir * 6, { vol = power, mine = mine }) -- ⑤ 땅 울림 꼬리
		shake(mine, e.pos, 0.55 * power)
	end
	Kit.after(T, function()
		wave(1)
	end)
	if e.twice then
		Kit.after(T + 0.45, function()
			wave(0.8)
		end)
	end
end

-- 전열 정비(holy): 칼을 치켜들면 금빛 기운이 모였다가 터지고, 바닥 충격 테가 범위까지 퍼지며 금빛 불씨가 오른다
H.W_Rally = function(e, mine)
	local P = Layers.PAL.holy
	local pos = e.pos
	local r = e.r or 10
	if mine then
		AnimPlay.skill("W_Rally")
	end
	local g = Kit.ground(pos + V3(0, 1, 0)) or (pos + FEET)
	local T = at("W_Rally")
	Kit.after(math.max(0, T - 0.3), function()
		Layers.anticipate(g, P, { r = 6, lead = 0.3, n = 16 })
	end)
	Kit.after(T, function()
		Layers.core(g, P, 0.5, mine, { stop = 0, h = 5, ground = false }) -- 번쩍은 치켜든 칼끝 높이
		Layers.shock(g, P, r)
		-- 솟는 빛줄기 둘(크기 다르게) — 예전 「buff」 빛기둥(네모 기둥)은 싸 보여서 뺌
		Kit.board("ig_streak", g + V3(0, 3.4, 0), 8, P.main, { life = 0.5, from = 0.6, grow = 1.25, fadeOut = 0.32, bright = 3 })
		Kit.board("ig_streak", g + V3(0, 2.6, 0), 5.5, P.hot, { life = 0.35, from = 0.7, grow = 1.2, fadeOut = 0.22, bright = 3, rot = 8 })
		Layers.embers(g, P, V3(r * 1.4, 0.3, r * 1.4), { delay = 0.1, dur = 0.8, rate = 30 })
	end)
end

-- 불굴의 의지(blood): 붉은 기운이 몸으로 빨려 들었다가 터지고, 지속 시간 동안 발밑에서 붉은 불씨가 오른다
H.W_Unyield = function(e, mine, _, root)
	local P = Layers.PAL.blood
	local pos = e.pos
	if mine then
		AnimPlay.skill("W_Unyield")
	end
	local g = Kit.ground(pos + V3(0, 1, 0)) or (pos + FEET)
	local T = at("W_Unyield")
	Kit.after(math.max(0, T - 0.3), function()
		Layers.anticipate(g, P, { r = 5, lead = 0.3, n = 16 })
	end)
	Kit.after(T, function()
		Layers.core(g, P, 0.55, mine, { stop = 0.05, h = 1.4 })
		Layers.shock(g, P, 4.5)
		Layers.crack(g, P, 7, nil, { grow = 0.16, life = 0.8, bright = 3.2, scarLife = 2.2 })
		Kit.board("ig_streak", g + V3(0, 3, 0), 7, P.main, { life = 0.45, from = 0.6, grow = 1.25, fadeOut = 0.3, bright = 3 })
		Layers.embers(g, P, V3(5, 0.3, 5), { delay = 0.1, dur = 0.6, rate = 24 })
		if root and root.Parent then
			Fx.aura(root, "unyield", (e.dur or 6) - T)
		end
		shake(mine, pos, 0.12)
	end)
end

---------------------------------------------------------------- 받기
function SkillFx.cast(e)
	local h = H[e.id]
	if not h then
		return
	end
	local who = e.who
	local isPlayer = typeof(who) == "Instance" and who:IsA("Player")
	local ch = if isPlayer then who.Character else nil
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if typeof(e.pos) ~= "Vector3" then
		if not (root and root:IsA("BasePart")) then
			return
		end
		e.pos = root.Position
	end
	local ok, err = pcall(h, e, who == player, ch, if root and root:IsA("BasePart") then root else nil)
	if not ok then
		warn("[SkillFx]", e.id, err)
	end
end

return SkillFx
