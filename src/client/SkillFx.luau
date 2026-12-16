-- 직업 스킬 연출 (12-11 4단계) — 서버 cast 이벤트 { id, who, pos, dir, … } 하나로 「동작 + 전용 이펙트 + 소리 + 흔들림」을 낸다
--   동작은 쓴 사람 화면에서만 튼다(다른 사람에겐 로블록스가 복제). 이펙트는 모두에게, 동작의 타격 시점(Anims.skill[id].at)에 맞춰 낸다
--   서버도 같은 시점에 피해를 준다(Skills.luau 의 task.delay) → 칼·방패가 닿는 순간 숫자가 뜬다
--   직업을 하나씩 채운다: 전사(12-11) → 도적 → 궁수 → 마법사
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Anims = require(ReplicatedStorage.Shared.Config.Anims)
local VfxAssets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local AnimPlay = require(script.Parent.AnimPlay)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local ScreenFx = require(script.Parent.ScreenFx)
local Sfx = require(script.Parent.Sfx)
local Vfx = require(script.Parent.Vfx)
local Layers = require(script.Parent.VfxLayers) -- 12-12: 모든 기술은 이 층 재료로(일관성)
local WeaponMarks = require(game:GetService("ReplicatedStorage").Shared.WeaponMarks)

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
		Layers.core(gb + dir * 1.5, P, 0.5, mine, { stop = 0.06, h = 1.6, flare = 0.45, light = 0.4 }) -- 12-16 하얗게 타던 번쩍·바닥 빛 줄임
		Vfx.slash(b - dir * 2.5, dir, 10, true, P.main, "l2r", true, P)
		Layers.shock(gb + dir * 2, P, 6, { wind = true })
		Layers.distort(gb + dir * 2 + V3(0, 1.5, 0), P, 8, 0.25) -- 12-16 공기 일그러짐(공개 이펙트에서 배움)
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
		Layers.core(head - V3(0, 1.1, 0), P, 0.5, mine, { stop = 0, h = 1.2, ground = false, flare = 0.35, light = 0.4 })
		Layers.distort(head, P, r * 1.3, 0.4) -- 함성이 공기를 밀어냄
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
		-- 12-16 「함성이 퍼지는 충격파가 약하다」: 땅을 타고 두 번 더 밀려나는 테 + 바깥까지 밀려나는 흙먼지 + 발밑 금
		Layers.crack(g, P, 6, nil, { grow = 0.14, life = 0.7, bright = 3, scarLife = 1.6 })
		for k = 1, 2 do
			Kit.after(k * 0.12, function()
				Kit.floor("ig_ring", g + V3(0, 0.2, 0), r * (1.2 + k * 0.45), P.main, { life = 0.42, from = 0.25, grow = 1, fadeOut = 0.28, bright = 2.4 - k * 0.4, t0 = 0.15, z = 5 })
				Layers.dustSkirt(g, P, 0.55, 7, { r0 = r * (0.35 + k * 0.2), sfx = false })
			end)
		end
		shake(mine, pos, 0.22)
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
	Kit.after(math.max(0, T - 0.13), function() -- 방패 앞 한 점으로 빨려 드는 속도선
		Layers.converge(tp - dir * 1.2, P, 3.2, 12)
	end)
	Kit.after(T, function()
		local hitAt = tp - dir * 1.2
		Layers.distort(hitAt, P, 9, 0.26)
		local perp = CFrame.lookAt(hitAt, hitAt + dir) * CFrame.Angles(math.rad(-90), 0, 0)
		-- 12-16: 캐릭터를 덮던 큰 주황 공(core 번쩍) → 작게, 대신 방패 앞으로 뻗는 충격(불티 줄기·앞으로 밀리는 흙먼지)
		Layers.core(hitAt - V3(0, 1.2, 0), P, 0.45, mine, { stop = 0.08, h = 1.2, ground = false, flare = 0.35, light = 0.4 })
		Kit.emit(CFrame.lookAt(hitAt, hitAt + dir), {
			tex = "spark", n = 16, box = V3(2.4, 2.4, 0.6), life = { 0.12, 0.22 }, size = { 2.4, 1, 0 }, color = { P.hot, P.main }, bright = 2.6, le = 0.8,
			speed = { 34, 56 }, spread = 14, dir = "Front", orient = "VelocityParallel", rot = { 0, 0 }, squash = { 2.4, 1 }, drag = 4,
		})
		local gf = Kit.ground(hitAt + V3(0, 1, 0))
		if gf then
			Kit.emit(CFrame.lookAt(gf + V3(0, 0.6, 0), gf + dir * 4 + V3(0, 1, 0)), {
				tex = "ig_dust", n = 5, box = V3(2.4, 0.4, 0.6), life = { 0.4, 0.65 }, size = { 2, 3.8 }, color = P.dust, li = 0.45, bright = 1.2, transp = { 0.1, 0.2, 1 },
				dir = "Front", speed = { 16, 26 }, spread = 22, drag = 5, rot = { 0, 360 }, rotSpeed = { -40, 40 }, fps = 20, z = -0.5,
			})
		end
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

-- 사슬 갈고리 (12-16 다시): 「거의 안 보인다」 → 쇠고리가 손에서 대상까지 차례로 뻗어 나가고(0.12초), 걸리면 번쩍·불티,
--   잠깐 팽팽했다가 대상 쪽부터 손으로 감겨 들어옴(끌어당김). 사슬 밑에 가는 주황 빛줄이 같이 달려 어두운 곳에서도 보임
local CHAIN_C = Color3.fromRGB(176, 156, 136)
local function chainLinks(from: Vector3, to: Vector3, P, mine: boolean)
	local axis = to - from
	local len = axis.Magnitude
	if len < 1 then
		return
	end
	local u = axis.Unit
	local n = math.clamp(math.floor(len / 0.8), 2, 40)
	local links = {}
	local OUT, HOLD, BACK = 0.12, 0.16, 0.16
	for i = 1, n do
		Kit.after(OUT * (i / n), function()
			local p0 = from + u * (i - 0.5) * (len / n)
			local cf = CFrame.lookAt(p0, p0 + u) * CFrame.Angles(0, 0, (i % 2) * math.pi * 0.5)
			local link = Kit.part({ Size = V3(0.2, 0.55, 0.85), CFrame = cf, Color = CHAIN_C:Lerp(P.hot, 0.25), Material = Enum.Material.Metal, Reflectance = 0.25 })
			Kit.kill(link, OUT + HOLD + BACK + 0.1)
			links[i] = link
		end)
	end
	Fx.beam(from, to, 0.3, 0.3, P.main, OUT + HOLD, 0.1) -- 사슬 밑 주황 빛줄
	local tip = Kit.part({ Shape = Enum.PartType.Ball, Size = V3(0.5, 0.5, 0.5), CFrame = CFrame.new(from), Color = P.hot, Transparency = 0.1 })
	Kit.run(OUT, function(k)
		if tip.Parent then
			tip.CFrame = CFrame.new(from + axis * k)
		end
	end, function()
		tip:Destroy()
	end)
	for i = n, 1, -1 do -- 감겨 들어옴: 대상 쪽 고리부터
		Kit.after(OUT + HOLD + BACK * ((n - i) / n), function()
			local l = links[i]
			if l and l.Parent then
				Kit.tween(l, 0.05, { Size = V3(0.05, 0.05, 0.1) })
				Kit.kill(l, 0.06)
			end
		end)
	end
	Kit.after(OUT + HOLD, function()
		Sfx.layer("chain", from, { vol = 0.8, pitch = 1.15, mine = mine })
	end)
end

H.W_Chain = function(e, mine, _, root)
	local P = Layers.PAL.ember
	local dir = flatDir(e)
	local tp = if typeof(e.target) == "Vector3" then e.target else e.pos + dir * 10
	if mine then
		AnimPlay.skill("W_Chain")
	end
	Kit.after(at("W_Chain"), function()
		local from = (if root and root.Parent then root.Position else e.pos) + dir * 1.3 + V3(0, 0.7, 0)
		chainLinks(from, tp, P, mine)
		Sfx.layer("chain", from, { mine = mine })
		Kit.after(0.12, function() -- 걸리는 순간
			Kit.board("flare", tp, 3.2, P.hot, { life = 0.08, fadeOut = 0.06, bright = 2.6, double = true })
			Kit.board("burst_star", tp, 3.6, P.main, { life = 0.16, flip = true, bright = 2.8, double = true })
			Kit.plane("ig_ring", CFrame.lookAt(tp, tp + dir) * CFrame.Angles(math.rad(-90), 0, 0), 4.5, P.hot, { life = 0.22, from = 0.25, grow = 1, fadeOut = 0.15, bright = 2.6, double = true })
			Layers.sparks(tp, P, 14, 26, { spread = { 80, 80 } })
			Sfx.layer("metal", tp, { vol = 0.6, pitch = 1.1, mine = mine })
			shake(mine, tp, 0.12)
		end)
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

-- 대지 가르기 v3 (12-12 밤 사용자 확정 = 「최소 품질」 기준) — VfxLayers 5박자 그대로(docs/VFX_GUIDE.md §4)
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
	local P = Layers.PAL.rally -- 12-16: holy(거의 흰빛) → 금빛 주황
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
		Layers.core(g, P, 0.5, mine, { stop = 0, h = 5, ground = false, flare = 0.4, light = 0.45 }) -- 번쩍은 치켜든 칼끝 높이(작게)
		Kit.emit(g + V3(0, 0.4, 0), { -- 몸에서 올라오는 금빛 기운
			tex = "glow", n = 26, box = V3(2.6, 0.4, 2.6), life = { 0.5, 0.9 }, size = { 0.5, 0.3, 0 }, color = { P.hot, P.main }, bright = 2.6, le = 1,
			speed = { 8, 16 }, spread = 10, dir = "Top", drag = 1.5,
		})
		Layers.shock(g, P, r)
		-- 솟는 빛줄기 둘(크기 다르게) — 예전 「buff」 빛기둥(네모 기둥)은 싸 보여서 뺌
		Kit.board("ig_streak", g + V3(0, 3.4, 0), 8, P.main, { life = 0.5, from = 0.6, grow = 1.25, fadeOut = 0.32, bright = 3 })
		Kit.board("ig_streak", g + V3(0, 2.6, 0), 5.5, P.hot, { life = 0.35, from = 0.7, grow = 1.2, fadeOut = 0.22, bright = 3, rot = 8 })
		Layers.embers(g, P, V3(r * 1.4, 0.3, r * 1.4), { delay = 0.1, dur = 0.8, rate = 30 })
	end)
end

-- 불굴의 의지(blood): 붉은 기운이 몸으로 빨려 들었다가 터지고, 지속 시간 동안 발밑에서 붉은 불씨가 오른다
H.W_Unyield = function(e, mine, _, root)
	local P = Layers.PAL.crimson -- 12-16: 분홍 도는 blood → 주황 쪽 진홍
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
		Layers.core(g, P, 0.55, mine, { stop = 0.05, h = 1.4, flare = 0.5, light = 0.5 })
		Layers.distort(g + V3(0, 2.2, 0), P, 7, 0.3)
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

---------------------------------------------------------------- 도적 (12-12 밤 v4, shadow — 독 바르기 venom · 급소 찌르기 blood)
-- 도적 손맛(§11.9): 넓은 초승달·회전 금지(전사와 겹침). 「가는 칼금(Vfx.cut) + 그림자 잔상(Vfx.ghost) + 뒤늦게 갈라지는 칼금(Vfx.lateCuts)
--   + 찌르기 번쩍(Vfx.stab) + 그림자 연기(shadowPuff)」 다섯 재료로만 짠다. 작고 짧고 날카롭게, 대신 여러 겹으로 촘촘하게

-- 그림자 흩어짐(사라지고 나타나는 자리) — 12-16 사용자 「싼티 나는 안개」 → 연기 덩어리(ig_dust)를 뺐다.
--   대신 몸 모양이 조각나 흩어지는 느낌: 진보라 조각(빛 더하기 0 + 밝기 크게 = 진한 색, §2-1)이 사방으로 튀고 + 위로 빨려 올라가는 그림자 결 + 짧은 번쩍 하나
local function shadowPuff(p: Vector3, P, size: number)
	Kit.board("flare", p + V3(0, 0.3, 0), size * 0.9, P.main, { life = 0.06, fadeOut = 0.05, bright = 2.6, double = true })
	Kit.board("burst_star", p + V3(0, 0.3, 0), size * 0.8, P.main, { life = 0.14, flip = true, bright = 2.4, double = true })
	Kit.emit(p, { -- 흩어지는 그림자 조각(몸이 깨져 흩어지듯)
		tex = "spark", n = 22, shape = "Box", box = V3(1.6, 2.6, 1.6), life = { 0.25, 0.5 }, size = { 0.55, 0.3, 0 }, color = { P.main, P.deep },
		bright = 4, le = 0, speed = { 10, 22 }, spread = 180, acc = V3(0, 10, 0), drag = 5, orient = "VelocityParallel", squash = { 1.6, 1, 0.5 },
	})
	Kit.emit(p - V3(0, 0.6, 0), { -- 위로 빨려 올라가는 그림자 결(짧고 빠르게 — 연기처럼 머물지 않음)
		tex = "windline", n = 7, box = V3(1.4, 1.4, 1.4), life = { 0.18, 0.3 }, size = { size * 0.5, size * 0.85 }, color = P.main, bright = 3, le = 0,
		transp = { 0.15, 1 }, dir = "Top", speed = { 9, 15 }, spread = 12, orient = "VelocityParallel", rot = { 90, 90 },
	})
	local g = Kit.ground(p + V3(0, 1, 0))
	if g then -- 발밑에 그림자 고리 한 번
		Kit.floor("ig_ring", g, size * 1.4, P.main, { life = 0.3, from = 0.3, grow = 1, fadeOut = 0.2, bright = 2.2, z = 5 })
	end
end

-- 몸 기준 CFrame(발이 땅에 닿는 높이로) — 잔상을 다른 자리에 세울 때
local function bodyAt(ch: Model?, pos: Vector3, face: Vector3): CFrame
	local y = pos.Y
	if ch then
		y = ch:GetPivot().Position.Y
	end
	local p = V3(pos.X, y, pos.Z)
	local f = V3(face.X, y, face.Z)
	if (f - p).Magnitude < 0.05 then
		return CFrame.new(p)
	end
	return CFrame.lookAt(p, f)
end

-- 그림자 습격: 웅크렸다 사라지고(연기 + 제자리 잔상) → 지나간 길에 잔상 셋 → 대상 등 뒤에 나타나 찌름 + 칼금 + 뒤늦은 칼금
H.R_Shadow = function(e, mine, ch)
	local P = Layers.PAL.shadow
	local dir = flatDir(e)
	local a = e.pos
	local dest = if typeof(e.dest) == "Vector3" then e.dest else a + dir * 6
	local tp = if typeof(e.target) == "Vector3" then e.target else dest + dir * 2
	if mine then
		AnimPlay.skill("R_Shadow")
	end
	local T = at("R_Shadow")
	local tv = T * 0.66 -- 사라지는 순간(서버가 등 뒤로 옮기는 때와 같음)
	local g0 = Kit.ground(a + V3(0, 1, 0)) or (a + FEET)
	Kit.after(math.max(0, tv - 0.16), function()
		Layers.anticipate(g0, P, { r = 3.5, lead = 0.16, n = 10, ch = ch })
	end)
	Kit.after(tv - 0.01, function()
		Vfx.ghost(ch, P.deep, 0.5, nil, { t0 = 0.45 }) -- 제자리에 남는 그림자(옮겨지기 직전 자세)
	end)
	Kit.after(tv, function()
		shadowPuff(g0 + V3(0, 1.4, 0), P, 4)
		local gd = Kit.ground(dest + V3(0, 1, 0)) or (dest + FEET)
		shadowPuff(gd + V3(0, 1.4, 0), P, 3.4)
		for k, f in { 0.3, 0.55, 0.8 } do -- 지나간 길의 잔상 셋(뒤로 갈수록 옅게)
			local pt = a:Lerp(dest, f)
			Vfx.ghost(ch, P.main, 0.22 + k * 0.06, bodyAt(ch, pt, tp), { t0 = 0.75 - k * 0.08 })
		end
		Kit.emit(CFrame.lookAt(a, dest), { -- 지나간 길(바람 결)
			tex = "windline", n = 6, box = V3(1.5, 1.5, (dest - a).Magnitude), life = { 0.12, 0.2 }, size = { 2, 3.5 }, color = P.hot, bright = 1.6, le = 0.6,
			transp = { 0.4, 1 }, speed = { 1, 3 }, orient = "VelocityParallel", rot = { 90, 90 },
		})
		Sfx.layer("dash", a, { pitch = 1.25, vol = 0.8, mine = mine })
	end)
	Kit.after(math.max(0, T - 0.12), function() -- 12-16 v5: 솟구쳐 치켜든 칼끝으로 그림자 선이 빨려 듦(내리꽂기 직전)
		local d2 = V3(tp.X - dest.X, 0, tp.Z - dest.Z)
		d2 = if d2.Magnitude > 0.01 then d2.Unit else dir
		Layers.converge(dest + d2 * 1.6 + V3(0, 0.8, 0), P, 2.6, 12)
	end)
	Kit.after(T, function()
		local d2 = V3(tp.X - dest.X, 0, tp.Z - dest.Z)
		d2 = if d2.Magnitude > 0.01 then d2.Unit else dir
		local hit = dest + d2 * 1.6 + V3(0, 0.3, 0)
		local down = (d2 * 0.55 - V3(0, 1, 0)).Unit -- 12-16 v5: 위에서 아래로 내리꽂음
		Layers.core(hit - V3(0, 1.3, 0), P, 0.6, mine, { stop = 0.08, h = 1.3, ground = false, flare = 0.45, light = 0.45 })
		Vfx.stab(hit, down, P, 1.15)
		Vfx.cut(hit + V3(0, 1.2, 0) - d2 * 0.3, down, 7, P, { life = 0.28, gb = 2, cb = 2.8 }) -- 칼이 지나간 세로 궤적(굵게)
		Layers.impact(hit, P, 2.4, 2)
		Vfx.lateCuts(hit + V3(0, 0.4, 0), 2, 4.5, P, { delay = 0.12, mine = mine })
		local g = Kit.ground(hit + V3(0, 1, 0)) or (hit + FEET)
		Layers.shock(g, P, 3.8, { wind = false })
		Layers.crack(g, P, 3.2, nil, { grow = 0.1, life = 0.5, bright = 2.6, scarLife = 1.6 }) -- 바닥이 갈라진 자국(무게)
		shadowPuff(g + V3(0, 0.6, 0), P, 2.6)
		Sfx.layer("swing", hit, { pitch = 1.15, vol = 1, mine = mine })
		shake(mine, hit, 0.16)
	end)
end

-- 독이 날에서 떨어지는 방울(지속 시간 동안 무기 끝에) — 무기 잔상 붙임점(TrailTip)에 단다
local function weaponDrip(ch: Model?, P, dur: number)
	local held = ch and ch:FindFirstChild("HeldWeapon")
	local root = held and held:IsA("Model") and held.PrimaryPart
	local tip = WeaponMarks.att(ch, "Tip") or (root and root:FindFirstChild("TrailTip")) -- 12-14: 무기 표시점 Tip 먼저
	if not tip then
		return
	end
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = VfxAssets.tex.spark.id
	pe.Color = ColorSequence.new(Kit.tone(P.hot), Kit.tone(P.main))
	pe.LightEmission = 1
	pe.Brightness = 2
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0.05) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(0.35, 0.6)
	pe.Rate = 7
	pe.Speed = NumberRange.new(0.2, 0.8)
	pe.SpreadAngle = Vector2.new(30, 30)
	pe.Acceleration = V3(0, -14, 0)
	pe.Parent = tip
	task.delay(dur, function()
		pe.Enabled = false
		task.delay(0.7, function()
			pe:Destroy()
		end)
	end)
end

-- 독 바르기(venom): 왼손으로 날을 훑으면(0.25) 날을 따라 초록 칼금이 그어지고, 지속 시간 동안 날 끝에서 독 방울이 떨어진다
H.R_Poison = function(e, mine, ch, root)
	local P = Layers.PAL.venom
	if mine then
		AnimPlay.skill("R_Poison")
	end
	local T = at("R_Poison")
	local g = Kit.ground(e.pos + V3(0, 1, 0)) or (e.pos + FEET)
	Kit.after(math.max(0, T - 0.2), function()
		Layers.anticipate(g, P, { r = 3, lead = 0.2, n = 10 })
	end)
	Kit.after(T, function()
		local rc = if root and root.Parent then root.CFrame else CFrame.lookAt(e.pos, e.pos + flatDir(e))
		local c = rc.Position + rc.LookVector * 1.1 + V3(0, -0.3, 0)
		Vfx.cut(c, -rc.RightVector, 2.6, P, { life = 0.3 }) -- 손가락이 날을 훑은 자리
		Layers.core(c - V3(0, 1.1, 0), P, 0.3, mine, { stop = 0, screen = false, ground = false, h = 1.1, flare = 0.35, light = 0.3 }) -- 12-16 검수: 초록 번쩍이 몸을 덮었음 → 작게
		Layers.sparks(c, P, 12, 10, { dir = "Bottom", spread = { 40, 40 }, acc = V3(0, -40, 0), life = { 0.4, 0.7 } })
		if ch then
			AnimPlay.trail(ch, P.main, 0.4, 0) -- 붙임점(TrailTip)이 이때 생긴다
			weaponDrip(ch, P, e.dur or 10)
		end
		Layers.embers(g, P, V3(3, 0.3, 3), { delay = 0.05, dur = 0.6, rate = 18 })
	end)
end

-- 표창 투척: 손을 뿌리는 순간 작은 번쩍 + 세 갈래로 공기를 가르는 칼금(앞으로 차례로) — 표창 자체는 서버 투사체
H.R_Shuriken = function(e, mine, _, root)
	local P = Layers.PAL.shadow
	local dir = flatDir(e)
	if mine then
		AnimPlay.skill("R_Shuriken")
	end
	Kit.after(at("R_Shuriken"), function()
		local rp = if root and root.Parent then root.Position else e.pos
		local from = rp + dir * 1.4 - dir:Cross(Vector3.yAxis).Unit * 0.5 + V3(0, 0.4, 0) -- 12-16 v5: 왼손으로 뿌림(몸 앞 조금 왼쪽)
		Kit.board("flare", from, 3.5, P.hot, { life = 0.07, fadeOut = 0.05, bright = 3, double = true })
		Kit.board("burst_star", from, 3.2, P.main, { life = 0.14, flip = true, bright = 2.6, double = true })
		for _, deg in { -15, 0, 15 } do
			local d = CFrame.Angles(0, math.rad(deg), 0):VectorToWorldSpace(dir)
			for k = 1, 3 do
				Vfx.cut(from + d * (2.2 + k * 3.4), d, 3.6, P, { delay = k * 0.03, life = 0.16, gb = 1.6 })
			end
		end
		Sfx.layer("swing", from, { pitch = 1.35, vol = 0.8, mine = mine })
		Sfx.layer("metal", from, { pitch = 1.6, vol = 0.3, mine = mine })
	end)
end

-- 연막탄: 발밑에 내리꽂으면 쿵 + 충격 테, 그 자리에 짙은 보라 연기가 4초 — 가장자리 고리로 범위 표시, 안에서 그림자 조각이 피어오름
H.R_Smoke = function(e, mine)
	local P = Layers.PAL.shadow
	local r = e.r or 6
	local hold = e.dur or 3.7
	if mine then
		AnimPlay.skill("R_Smoke")
	end
	Kit.after(at("R_Smoke"), function()
		local g = Kit.ground(e.pos + V3(0, 1, 0)) or (e.pos + FEET)
		Layers.core(g, P, 0.5, mine, { stop = 0, h = 0.8, ground = false })
		Layers.shock(g, P, r * 0.8)
		Layers.dustSkirt(g, P, 0.9, 12, { r0 = 1.2, sfx = false })
		-- 12-16 사용자 「싼티 나는 안개」 → 깔린 연기 구름(ig_dust)을 뺐다. 대신 「그림자 장막」: 범위 가장자리에서 그림자 결이 위로 솟아 벽처럼 둘러싸고
		--   (바깥에서 범위가 한눈에 보임), 안쪽은 바닥만 어둡게 + 피어오르는 조각
		Kit.emit(CFrame.new(g + V3(0, 0.3, 0)), {
			tex = "windline", rate = 44, dur = hold - 0.5, shape = "Cylinder", style = "Surface", box = V3(r * 2, 0.4, r * 2),
			life = { 0.6, 0.9 }, size = { 4, 6 }, color = P.main, bright = 2.6, le = 0, transp = { 0.25, 0.15, 1 },
			dir = "Top", speed = { 6, 9 }, spread = 4, orient = "VelocityParallel", rot = { 90, 90 },
		})
		Kit.emit(CFrame.new(g + V3(0, 0.5, 0)), { -- 안쪽에서 피어오르는 그림자 조각(진한 색, 연기 대신)
			tex = "spark", rate = 18, dur = hold - 0.6, shape = "Cylinder", box = V3(r * 1.7, 0.4, r * 1.7), life = { 0.7, 1.2 },
			size = { 0.4, 0.25, 0 }, color = { P.main, P.deep }, bright = 3, le = 0, dir = "Top", speed = { 2, 4 }, spread = 10,
			orient = "VelocityParallel", squash = { 1.8, 1.2 },
		})
		Kit.emit(g + V3(0, 0.6, 0), { -- 그림자 조각이 피어오름
			tex = "spark", rate = 10, dur = hold - 0.5, box = V3(r * 1.4, 0.4, r * 1.4), life = { 0.8, 1.3 }, size = { 0.3, 0.2, 0 }, color = { P.main, P.deep },
			bright = 1.8, le = 0.7, speed = { 1, 3 }, spread = 15, acc = V3(0, 3, 0), drag = 0.6, orient = "VelocityParallel",
		})
		Kit.floor("glow", g, r * 2, P.dark, { life = hold, from = 0.9, grow = 1, fadeIn = 0.2, fadeOut = 0.8, bright = 0.5, z = 1 })
		Kit.floor("ig_ring", g, r * 2.05, P.main, { life = hold, from = 0.92, grow = 1, fadeIn = 0.3, fadeOut = 0.8, t0 = 0.55, bright = 1.6, z = 2 })
		shake(mine, g, 0.1)
	end)
end

-- 은신: 몸을 감추듯 웅크리면 그림자가 빨려 들고 → 그 자리에 잔상 하나를 남긴 채 연기로 흩어진다(몸 투명은 서버)
H.R_Stealth = function(e, mine, ch, root)
	local P = Layers.PAL.shadow
	if mine then
		AnimPlay.skill("R_Stealth")
	end
	local T = at("R_Stealth")
	local g = Kit.ground(e.pos + V3(0, 1, 0)) or (e.pos + FEET)
	Kit.after(math.max(0, T - 0.18), function()
		Layers.anticipate(g, P, { r = 3.5, lead = 0.18, n = 12 })
	end)
	Kit.after(T - 0.02, function()
		Vfx.ghost(ch, P.deep, 0.7, nil, { t0 = 0.4 })
	end)
	Kit.after(T, function()
		local c = if root and root.Parent then root.Position else e.pos
		shadowPuff(c, P, 4.2)
		Layers.shock(Kit.ground(c + V3(0, 1, 0)) or g, P, 3, { wind = false })
		Layers.embers(g, P, V3(2.5, 0.3, 2.5), { delay = 0.05, dur = 0.5, rate = 16 })
		Sfx.core(c, "shadow", 0.35, mine, false)
	end)
end

-- 다리 베기: 낮게 떨어지며 무릎 높이를 가로로 긋는다 → 대상 다리에 칼금 둘 + 균열, 발이 묶인 동안 발밑에서 그림자 손(빛줄기)이 붙잡고 고리가 조인다
H.R_Hamstring = function(e, mine)
	local P = Layers.PAL.shadow
	local dir = flatDir(e)
	local tp = if typeof(e.target) == "Vector3" then e.target else e.pos + dir * 4
	local hold = e.root or 2
	if mine then
		AnimPlay.skill("R_Hamstring")
	end
	Kit.after(at("R_Hamstring"), function()
		local right = dir:Cross(Vector3.yAxis).Unit
		local g = Kit.ground(tp + V3(0, 1, 0)) or (tp + FEET)
		local knee = g + V3(0, 1.1, 0) - dir * 0.8
		Vfx.cut(knee, -right + V3(0, -0.08, 0), 6, P, { life = 0.26, gb = 2.6 })
		Vfx.cut(knee + V3(0, 0.45, 0), -right + V3(0, 0.12, 0), 3.4, P, { delay = 0.05, life = 0.2 })
		Layers.core(g, P, 0.5, mine, { stop = 0.06, h = 0.8 })
		Layers.crack(g, P, 4.5, nil, { grow = 0.12, life = 0.6, bright = 3, scarLife = 2 })
		Kit.floor("ig_ring", g, 4.2, P.main, { life = hold, from = 1.6, grow = 0.55, fadeIn = 0.1, fadeOut = 0.5, bright = 2.2, t0 = 0.3, z = 5 }) -- 묶임
		for k = 0, 3 do -- 발밑에서 붙잡는 그림자 손(짙은 빛줄기 넷)
			local a2 = k * math.pi / 2 + 0.4
			local pt = g + V3(math.cos(a2), 0, math.sin(a2)) * 1.2
			Kit.board("ig_streak", pt + V3(0, 1.1, 0), 2.4, P.deep, { life = hold, from = 0.4, grow = 1, fadeIn = 0.12, fadeOut = 0.4, bright = 1.6, t0 = 0.2 })
		end
		Layers.sparks(knee, P, 10, 20)
		Layers.impact(knee, P, 2, 2)
		-- 12-16 v5: 미끄러져 들어간 자리에 낮은 흙먼지(무게)
		local g0 = Kit.ground(e.pos + V3(0, 1, 0)) or (e.pos + FEET)
		Layers.dustSkirt(g0 + dir * 1.5, P, 0.5, 5, { r0 = 0.8, sfx = false })
		Sfx.layer("swing", e.pos, { pitch = 1.1, mine = mine })
		shake(mine, g, 0.12)
	end)
end

-- 칼날 폭풍(v4): 돌지 않는다. 제자리 난도질 여섯 번 — 매번 둘레 한 곳에 잔상이 번쩍 나타나 가운데를 가로질러 긋는다(빨라서 여러 명처럼)
--   → 끝에 둘레 전체가 뒤늦게 네 줄 갈라지고 작은 절정
H.R_Blades = function(e, mine, ch, root)
	local P = Layers.PAL.shadow
	local dur = e.dur or 0.8
	if mine then
		AnimPlay.skill("R_Blades")
	end
	if ch then
		AnimPlay.trail(ch, P.main, dur, 0)
	end
	local base = qrng:NextNumber(0, math.pi * 2)
	local B = Anims.skill.R_Blades -- 12-16 v5: 타격 시각(first + step·i)을 서버와 같은 값으로
	local first, step = B.first or 0.12, B.step or 0.13
	for i = 0, 5 do
		Kit.after(first + i * step, function()
			local c = (if root and root.Parent then root.Position else e.pos)
			local a2 = base + i * 2.3 -- 둘레를 건너뛰며(옆자리 연속 X)
			local off = V3(math.cos(a2), 0, math.sin(a2))
			local from = c + off * 3.4
			Vfx.ghost(ch, P.main, 0.26, bodyAt(ch, from, c), { t0 = 0.6 })
			local along = (-off + V3(-off.Z, 0, off.X) * qrng:NextNumber(-0.6, 0.6) + V3(0, qrng:NextNumber(-0.5, 0.5), 0))
			Vfx.cut(c + V3(0, qrng:NextNumber(-0.3, 0.7), 0), along, 7.5, P, { life = 0.22 })
			Layers.sparks(c + off * 1.2 + V3(0, 0.4, 0), P, 5, 22, { spread = { 70, 70 }, life = { 0.12, 0.28 } })
			Sfx.layer("swing", c, { vol = 0.7, pitch = 1.15 + (i % 3) * 0.05, mine = mine, gap = 0.08 })
		end)
	end
	Kit.after(first + step * 5 + 0.02, function()
		local p = if root and root.Parent then root.Position else e.pos
		local g = Kit.ground(p + V3(0, 1, 0)) or (p + FEET)
		Vfx.lateCuts(p + V3(0, 0.3, 0), 4, 6.5, P, { delay = 0.02, step = 0.04, mine = mine })
		Layers.crack(g, P, 4.5, nil, { grow = 0.12, life = 0.6, bright = 2.6, scarLife = 1.8 }) -- 마지막 내리그음이 바닥을 긁은 자국
		shake(mine, g, 0.12)
		Layers.core(g, P, 0.45, mine, { stop = 0, screen = false, ground = false, h = 1.2 })
		Layers.shock(g, P, 5)
		Layers.dustSkirt(g, P, 0.6, 8, { r0 = 1.2, sfx = false })
	end)
end

-- 그림자 분신: 수인을 맺으면(0.1) 분신 자리에 연기 + 발밑에서 0.5초마다 조여 드는 고리(터지는 때를 알려 줌)
H.R_Clone = function(e, mine)
	local P = Layers.PAL.shadow
	local spots = if typeof(e.spots) == "table" then e.spots else { e.pos }
	if mine then
		AnimPlay.skill("R_Clone")
	end
	Kit.after(at("R_Clone"), function()
		for _, p in spots do
			if typeof(p) == "Vector3" then
				shadowPuff(p, P, 4.5)
				local g = Kit.ground(p + V3(0, 1, 0)) or (p + FEET)
				for k = 0, 3 do
					Kit.after(k * 0.5, function()
						Kit.floor("ig_ring", g, 6, if k == 3 then P.hot else P.main, { life = 0.45, from = 1.2, grow = 0.25, fadeIn = 0.05, fadeOut = 0.15, bright = 2 + k * 0.3, z = 5 })
					end)
				end
				Kit.floor("glow", g, 5, P.deep, { life = 2, from = 0.8, grow = 1.1, fadeIn = 0.2, fadeOut = 0.2, bright = 1, z = 1 })
			end
		end
		Sfx.core(e.pos, "shadow", 0.4, mine, false)
	end)
end

-- 분신이 터짐(2초 뒤 서버가 보냄): 기 모음 없이 바로 절정 — 쿵 + 칼금이 사방으로 터짐 + 충격파 + 연기 + 불티
H.R_CloneBoom = function(e, mine)
	local P = Layers.PAL.shadow
	local g = Kit.ground(e.pos + V3(0, 1, 0)) or (e.pos + FEET)
	Layers.core(g, P, 0.8, mine, { stop = 0, h = 1.4, ground = false })
	Vfx.lateCuts(g + V3(0, 1.4, 0), 5, 6, P, { delay = 0, step = 0.03, mine = mine })
	Layers.shock(g, P, e.r or 4)
	Layers.dustSkirt(g, P, 0.8, 9, { r0 = 1.4 })
	shadowPuff(g + V3(0, 1.4, 0), P, 5)
	Layers.sparks(g + V3(0, 1, 0), P, 18, 30)
	Layers.embers(g, P, V3(4, 0.3, 4), { delay = 0.15, dur = 0.5, rate = 20 })
	shake(mine, g, 0.18)
end

-- 급소 찌르기(blood): 단검을 깊게 당겼다가(기 모음 길게) 뛰어들며 찌른다 — 출발 자리에 잔상, 큰 찌르기 번쩍 + 대각 칼금 + 뒤늦은 칼금 넷
H.R_Vital = function(e, mine, ch)
	local P = Layers.PAL.blood
	local dir = flatDir(e)
	local tp = if typeof(e.target) == "Vector3" then e.target else e.pos + dir * 4
	if mine then
		AnimPlay.skill("R_Vital")
	end
	local T = at("R_Vital")
	local g0 = Kit.ground(e.pos + V3(0, 1, 0)) or (e.pos + FEET)
	Kit.after(math.max(0, T - 0.32), function()
		Layers.anticipate(g0, P, { r = 4.5, lead = 0.32, n = 16, ch = ch })
	end)
	Kit.after(T - 0.06, function()
		Vfx.ghost(ch, P.deep, 0.45, nil, { t0 = 0.5 }) -- 뛰어드는 순간의 자세가 남음
	end)
	Kit.after(math.max(0, T - 0.12), function() -- 12-16 v5: 찌르기 직전 칼끝 자리로 속도선이 빨려 듦
		Layers.converge(tp - dir * 1 + V3(0, 0.2, 0), P, 3.2, 16)
	end)
	Kit.after(T, function()
		local right = dir:Cross(Vector3.yAxis).Unit
		local hit = tp - dir * 1 + V3(0, 0.2, 0)
		-- 12-16 v5 검수: 처음엔 impact w3 + 큰 일그러짐(7)으로 화면이 통째로 붉게 덮였음 → 작게(§2-1 「몸 가까이 터지는 번쩍은 작게」)
		Layers.core(hit - V3(0, 1.3, 0), P, 0.75, mine, { stop = 0.12, h = 1.3, ground = false, flare = 0.45, light = 0.45 })
		Layers.distort(hit, P, 3.5, 0.25)
		do -- 뛰어든 자리에 낮은 흙먼지(무게)
			local g0 = Kit.ground(e.pos + V3(0, 1, 0)) or (e.pos + FEET)
			Layers.dustSkirt(g0 + dir * 2.5, P, 0.6, 6, { r0 = 1, sfx = false })
		end
		Vfx.stab(hit, dir, P, 1.15) -- 12-16 검수: 1.6 은 흰 고리가 몸보다 크게 떴음
		Vfx.cut(hit + V3(0, 0.6, 0), -right - V3(0, 0.75, 0), 8.5, P, { delay = 0.03, life = 0.3, gb = 2.8 })
		Vfx.lateCuts(hit + V3(0, 0.5, 0), 4, 6, P, { delay = 0.14, step = 0.05, mine = mine })
		Kit.board("ig_streak", hit + dir * 1.5, 5, P.main, { life = 0.25, from = 0.6, grow = 1.2, fadeOut = 0.18, bright = 2.4, rot = 90 })
		local g = Kit.ground(hit + V3(0, 1, 0)) or (hit + FEET)
		Layers.shock(g, P, 5)
		Layers.embers(g, P, V3(3, 0.3, 3), { delay = 0.1, dur = 0.5, rate = 20 })
		Sfx.layer("swing", hit, { pitch = 0.95, vol = 1.1, mine = mine })
		shake(mine, hit, 0.3)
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
