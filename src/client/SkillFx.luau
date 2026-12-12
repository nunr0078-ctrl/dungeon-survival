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
local WARRIOR = Color3.fromRGB(255, 120, 90)
local STEEL = Color3.fromRGB(196, 200, 212)
local ROAR = Color3.fromRGB(255, 170, 60)
local GOLD = Color3.fromRGB(240, 205, 120)
local RAGE = Color3.fromRGB(255, 80, 55)

-- 돌진 베기: 낮게 뻗어 돌진(지나간 자리에 빛줄기·바람) → 끝에서 크게 벰
H.W_Charge = function(e, mine, ch)
	local dir = flatDir(e)
	local a = e.pos
	local b = a + dir * (e.dist or 8)
	if mine then
		AnimPlay.skill("W_Charge")
	end
	if ch then
		AnimPlay.trail(ch, WARRIOR, 0.36, 0.02)
	end
	Sfx.play("whoosh", a, 0.8, 1)
	Vfx.dashDust(a, dir)
	Fx.beam(a - dir * 0.5 + V3(0, 0.2, 0), b + V3(0, 0.2, 0), 0.3, 0.3, WARRIOR, 0.04, 0.2)
	Kit.emit(CFrame.lookAt(a + V3(0, 0.3, 0), b + V3(0, 0.3, 0)), {
		tex = "spark", n = 12, box = V3(3.2, 2.6, 2), life = { 0.14, 0.24 }, size = { 2.6, 1.2, 0 }, color = { Kit.hot(WARRIOR, 0.7), WARRIOR }, bright = 2.2, le = 0.6,
		speed = { 26, 46 }, spread = 3, dir = "Front", orient = "VelocityParallel", rot = { 0, 0 }, squash = { 2.4, 1 }, drag = 3,
	})
	Kit.after(at("W_Charge"), function()
		Vfx.slash(b - dir * 2.5, dir, 10, true, WARRIOR, "l2r", true)
		Sfx.play("heavy", b, 0.95, 0.8)
		shake(mine, b, 0.12)
	end)
end

-- 도발의 함성: 주황 충격 고리 + 사방으로 뻗는 소리 결
H.W_Taunt = function(e, mine)
	local pos = e.pos
	if mine then
		AnimPlay.skill("W_Taunt")
	end
	Kit.after(at("W_Taunt"), function()
		Fx.nova(pos, e.r or 10, ROAR, 0.6, "none")
		local head = pos + V3(0, 1.6, 0)
		Kit.board("rays", head, 10, Kit.hot(ROAR, 0.4), { life = 0.4, fadeOut = 0.28, spin = 70, bright = 1.7, from = 0.45, grow = 1.25, double = true, t0 = 0.3 })
		Kit.emit(head, {
			tex = "windline", n = 14, shape = "Sphere", style = "Surface", box = V3(3, 3, 3), life = { 0.18, 0.3 }, size = { 2.5, 4.5 }, color = WHITE, bright = 1.4, le = 0.5,
			transp = { 0.4, 1 }, speed = { 22, 36 }, drag = 3, orient = "VelocityParallel", rot = { 90, 90 },
		})
		Sfx.play("heavy", pos, 0.6, 1)
		Sfx.play("whoosh", pos, 0.5, 0.8)
		shake(mine, pos, 0.14)
	end)
end

-- 방패 강타: 맞은 자리에 납작한 충격 고리 + 가시 별 + 쇳불티 + 기절 별
H.W_Bash = function(e, mine)
	local dir = flatDir(e)
	local tp = if typeof(e.target) == "Vector3" then e.target else e.pos + dir * 4
	if mine then
		AnimPlay.skill("W_Bash")
	end
	Kit.after(at("W_Bash"), function()
		local hot = Kit.hot(GOLD, 0.6)
		local hitAt = tp - dir * 1.2
		local perp = CFrame.lookAt(hitAt, hitAt + dir) * CFrame.Angles(math.rad(-90), 0, 0)
		Kit.emit(hitAt, { tex = "burst_star", n = 1, life = 0.18, size = { 5, 7.5 }, color = hot, bright = 2.4, le = 0.4, z = 0.6 })
		Kit.plane("shock", perp, 7.5, hot, { life = 0.28, flip = true, from = 0.4, grow = 1.1, bright = 1.8, double = true })
		Kit.plane("ring", perp * CFrame.new(0, 1.4, 0), 5.5, GOLD, { life = 0.24, from = 0.3, grow = 1, fadeOut = 0.12, bright = 1.6, double = true })
		Kit.sparks(hitAt, STEEL, 16, 32)
		Kit.flash(hitAt, hot, 12, 0.08, 3)
		Vfx.play("stun", tp - V3(0, 2.5, 0), dir, 1.5)
		Sfx.play("heavy", hitAt, 0.9, 1)
		shake(mine, hitAt, 0.2)
	end)
end

-- 회전 베기: 도는 동안 몸 둘레에 베기 호가 번갈아 돈다
H.W_Whirl = function(e, mine, ch, root)
	local dur = e.dur or 2
	if mine then
		AnimPlay.skill("W_Whirl", { loopFor = dur })
	end
	if ch then
		AnimPlay.trail(ch, WARRIOR, dur, 0)
	end
	local R = 5
	local STEP = 0.18 -- 띠 하나가 굵게 보이는 시간이 0.1초쯤이라 0.25초 간격은 사이가 비어 보였다
	local n = math.max(1, math.floor(dur / STEP + 0.5))
	for i = 0, n - 1 do
		Kit.after(i * STEP, function()
			local p = if root and root.Parent then root.Position else e.pos
			p += V3(0, -0.6 + (i % 2) * 0.6, 0)
			-- 굵은 베기 띠 두 개(앞·뒤)가 방향을 바꿔 가며 몸을 감는다
			-- (그림 호(slash_arc) 평면으로 먼저 해 봤는데 옆에서 보면 가늘어서 거의 안 보였다 — 12-11)
			local d = CFrame.Angles(0, i * 2.3, 0):VectorToWorldSpace(V3(0, 0, -1))
			local style = if i % 2 == 0 then "l2r" else "r2l"
			Vfx.slash(p, d, 8, false, WARRIOR, style, false)
			Vfx.slash(p, -d, 8, false, WARRIOR, style, false)
			Kit.sparks(p, WARRIOR, 5, 22, { spread = { 180, 12 }, life = { 0.14, 0.28 } })
			if i % 3 == 0 then
				Sfx.play("swing", p, 0.85, 0.9)
			end
		end)
	end
	local g = Kit.ground(e.pos, 6)
	if g then
		Kit.dustRing(g, R * 0.8, Color3.fromRGB(128, 114, 96), 8, { life = 0.6 })
	end
end

-- 사슬 갈고리: 손에서 대상까지 쇠줄이 뻗는다
H.W_Chain = function(e, mine, _, root)
	local dir = flatDir(e)
	local tp = if typeof(e.target) == "Vector3" then e.target else e.pos + dir * 10
	if mine then
		AnimPlay.skill("W_Chain")
	end
	Kit.after(at("W_Chain"), function()
		local from = (if root and root.Parent then root.Position else e.pos) + dir * 1.3 + V3(0, 0.7, 0)
		Fx.beam(from, tp, 0.22, 0.22, STEEL, 0.24, 0.12)
		Kit.after(0.05, function()
			Kit.emit(tp, { tex = "burst_star", n = 1, life = 0.14, size = { 2.4, 3.6 }, color = WHITE, bright = 2, le = 0.4, z = 0.5 })
			Kit.sparks(tp, STEEL, 12, 24)
		end)
		Sfx.play("whoosh", from, 1.2, 0.9)
	end)
end

-- 방패 막기: 몸 앞에 육각 방패 무늬가 버티는 동안 떠 있다(몸을 따라다님)
H.W_Block = function(e, mine, _, root)
	local dir = flatDir(e)
	local dur = e.dur or 1.5
	if mine then
		ShoulderCamera.faceAim(dur) -- 막는 동안은 조준 쪽(앞)을 계속 본다(막기는 정면만 막음)
		AnimPlay.skill("W_Block")
	end
	Kit.after(at("W_Block"), function()
		local c = Color3.fromRGB(170, 200, 240)
		local function frontCF(): CFrame
			local base = if root and root.Parent then root.CFrame else CFrame.lookAt(e.pos, e.pos + dir)
			local f = base.Position + base.LookVector * 2.7 + V3(0, 0.2, 0)
			return CFrame.lookAt(f, f + base.LookVector) * CFrame.Angles(math.rad(-90), 0, 0)
		end
		local life = dur - at("W_Block")
		local p1 = Kit.plane("hex", frontCF(), 7.5, c, { life = life, from = 0.5, grow = 1, fadeOut = 0.3, bright = 1.7, double = true, t0 = 0.12 })
		Kit.plane("hex", frontCF(), 7.5, WHITE, { life = 0.12, from = 0.85, grow = 1.1, fadeOut = 0.1, bright = 2.4, double = true, z = 1 })
		Kit.plane("ring", frontCF(), 8.8, Kit.hot(c, 0.5), { life = 0.3, from = 0.4, grow = 1, fadeOut = 0.2, bright = 1.7, double = true })
		if p1 then
			Kit.run(life - 0.02, function()
				if p1.Parent then
					p1.CFrame = Kit.planeCF(frontCF())
				end
			end)
		end
		Sfx.play("hit", e.pos, 0.7, 0.8)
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
		Layers.anticipate(g, P, { r = 7, lead = 0.38, ch = ch })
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
		Sfx.play("boom", e.pos + dir * 5, 0.8, 1.2)
		Sfx.play("heavy", g, 0.75, 1)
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

-- 전열 정비: 칼을 치켜들면 금빛 고리가 퍼지고 발밑에서 화살표가 오른다
H.W_Rally = function(e, mine)
	local pos = e.pos
	if mine then
		AnimPlay.skill("W_Rally")
	end
	Kit.after(at("W_Rally"), function()
		Fx.nova(pos, e.r or 10, GOLD, 0.7, "holy")
		Vfx.play("buff", pos + FEET, V3(0, 0, -1), GOLD)
		Kit.board("flare", pos + V3(0, 5.2, 0), 6, Kit.hot(GOLD, 0.5), { life = 0.25, fadeOut = 0.15, bright = 2, double = true })
		Sfx.play("whoosh", pos, 0.55, 0.9)
	end)
end

-- 불굴의 의지: 붉은 기운이 터지고 지속 시간 동안 발밑에서 불티가 오른다
H.W_Unyield = function(e, mine, _, root)
	local pos = e.pos
	if mine then
		AnimPlay.skill("W_Unyield")
	end
	Kit.after(at("W_Unyield"), function()
		Fx.nova(pos, 4.5, RAGE, 0.5, "none")
		Kit.emit(pos + V3(0, 0.4, 0), { tex = "burst_star", n = 1, life = 0.2, size = { 5, 8 }, color = Kit.hot(RAGE, 0.5), bright = 2.2, le = 0.4, z = 0.5 })
		Vfx.play("buff", pos + FEET, V3(0, 0, -1), RAGE)
		if root and root.Parent then
			Fx.aura(root, "unyield", (e.dur or 6) - at("W_Unyield"))
		end
		Sfx.play("heavy", pos, 0.7, 0.9)
		shake(mine, pos, 0.1)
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
