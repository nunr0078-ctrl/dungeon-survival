-- 전사 스킬 이펙트 3판 (12-18 새벽, 사용자 「LX 를 그대로 때려박지 말고 따와서 비슷하게 — 새로 산 Sine VFX 도 같이 써서」)
--   재료: Sine VFX 라이브러리 그림(불 혀·불길·불덩이·불꽃 고리·타격 별·칼 호 — Config/VfxAssets 의 sv_*)
--         + 우리 층 재료(VfxLayers: 기 모으기·공기 일그러짐·균열·흙먼지) + 전사 사슬 소품
--   LX 무브 통째·예전 전사 이펙트와 섞지 않는다(스킬마다 이 파일 것만). 전후 비교: workspace 속성 FxMode = "old" 면 예전 것
--   짜는 법(LX·Sine 에서 배운 것): 타격 순간에 「번쩍(짧게) → 주 모양(칼 호·불꽃 고리) → 남는 불(혀·불덩이) → 바닥(고리·균열)」 4겹,
--   색은 전사 주황 하나(진하게, 흰 심지 없이), 크기는 처음 확 커지고 천천히
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Anims = require(ReplicatedStorage.Shared.Config.Anims)
local AnimPlay = require(script.Parent.AnimPlay)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local Sfx = require(script.Parent.Sfx)
local Vfx = require(script.Parent.Vfx)
local Layers = require(script.Parent.VfxLayers)

local Kit, Fx = Vfx.Kit, Vfx.Fx
local V3 = Vector3.new
local UP = V3(0, 1, 0)
local FEET = V3(0, -2.7, 0)

local M = {}
local N: { [string]: (e: any, mine: boolean, ch: Model?, root: BasePart?, tools: any) -> () } = {}

function M.enabled(): boolean
	return Workspace:GetAttribute("FxMode") ~= "old"
end

local function at(id: string): number
	return Anims.impact(id)
end

local function flatDir(e): Vector3
	local d = e.dir
	if typeof(d) ~= "Vector3" or d.Magnitude < 0.01 then
		return V3(0, 0, -1)
	end
	d = V3(d.X, 0, d.Z)
	return if d.Magnitude > 0.01 then d.Unit else V3(0, 0, -1)
end

local function gnd(p: Vector3): Vector3
	return Kit.ground(p + V3(0, 1, 0)) or (p + FEET)
end

-- 평면(그림 앞면 = normal 쪽, 그림의 위쪽 = up 쪽)
local function face(pos: Vector3, normal: Vector3, up: Vector3): CFrame
	local n = normal.Unit
	local u = up - n * up:Dot(n)
	if u.Magnitude < 1e-3 then
		u = if math.abs(n.Y) < 0.9 then UP else V3(0, 0, 1)
		u = u - n * u:Dot(n)
	end
	u = u.Unit
	return CFrame.fromMatrix(pos, n:Cross(u), n, u)
end

-- 칼 호 한 장(그어지는 플립북). sweep = 칼이 지나가는 쪽, normal = 호가 놓인 판의 법선
local function arc(tex: string, center: Vector3, normal: Vector3, sweep: Vector3, size: number, color: Color3, o)
	o = o or {}
	return Kit.plane(tex, face(center, normal, sweep), size, color, {
		life = o.life or 0.32, flip = true, bright = o.bright or 1.5, double = true, from = o.from or 0.85, grow = o.grow or 1.08,
		fadeOut = o.fadeOut or 0.1, rot = o.rot, z = o.z or 2,
	})
end

-- 카메라를 보는 불 한 번(플립북)
local function puff(tex: string, pos: Vector3, size: number, color: Color3, o)
	o = o or {}
	return Kit.board(tex, pos, size, color, {
		life = o.life or 0.45, flip = true, bright = o.bright or 1.5, from = o.from or 0.8, grow = o.grow or 1.1, fadeOut = o.fadeOut or 0.08,
		rot = o.rot or Kit.rng:NextNumber(-25, 25), z = o.z or 1, double = true,
	})
end

-- 위로 솟는 불길 입자 n 개(바닥 g 둘레 box 안)
local function flames(g: Vector3, n: number, box: Vector3, size: { number }, color: { Color3 }, o)
	o = o or {}
	return Kit.emit(CFrame.new(g + V3(0, (o.lift or 0.6), 0)), {
		tex = o.tex or "sv_flame", n = n, box = box, life = o.life or { 0.42, 0.6 }, size = size, color = color,
		bright = o.bright or 1.5, le = 0.3, speed = o.speed or { 2, 6 }, spread = o.spread or 12, dir = "Top", drag = 2,
		rot = o.rot or { -12, 12 }, fps = o.fps or 30, z = o.z or 1, delay = o.delay,
	})
end

local function flash(pos: Vector3, P, range: number, dur: number)
	Kit.flash(pos, P.main, range * 0.45, dur * 0.7, 0.8) -- 12-18 크게 켜면 흰 방·밝은 곳이 통째로 하얗게 날림
end

---------------------------------------------------------------- 돌진 베기
-- 박차는 자리에 불꽃 고리가 터지고 → 지나간 길에 불 혀가 줄지어 솟고 → 끝에서 굵은 칼 호가 가로로 그어지며 맞는 자리 불꽃 뿔이 터짐
N.W_Charge = function(e, mine, ch, _, T)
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
	local g0 = gnd(a)
	Kit.floor("sv_pop", g0, 6.5, P.main, { life = 0.42, flip = true, bright = 1.64, from = 0.7, grow = 1.15, fadeOut = 0.08, z = 2 })
	puff("sv_wisp", g0 + V3(0, 1, 0) - dir * 1.2, 4.2, P.deep, { life = 0.5 })
	Layers.dustPuff(g0, P, 2.6, 2)
	for k = 1, 5 do -- 지나간 길: 불 혀가 차례로
		Kit.after(0.03 + k * 0.035, function()
			local p = a + dir * (dist * k / 6)
			local gp = gnd(p)
			flames(gp, 2, V3(0.8, 0.1, 0.8), { 4.4, 5.6 }, { P.hot, P.main }, { tex = "sv_lick", life = { 0.38, 0.5 }, speed = { 1, 3 } })
		end)
	end
	Kit.after(at("W_Charge"), function()
		local gb = gnd(b)
		local hitAt = gb + V3(0, 2.4, 0) + dir * 1.5
		local right = dir:Cross(UP)
		flash(hitAt, P, 14, 0.18)
		-- 굵은 칼 호: 화면을 보는 한 장(어느 각도에서든 보이게) + 바닥 쪽으로 눕힌 가는 호 한 장
		Kit.board("sv_fcres", hitAt, 13, P.main, { life = 0.4, flip = true, bright = 1.7, from = 0.85, grow = 1.1, fadeOut = 0.1, rot = -25, z = 2, double = true })
		Kit.board("sv_slash", hitAt, 11, P.hot, { life = 0.3, flip = true, bright = 1.6, from = 0.9, grow = 1.08, fadeOut = 0.08, rot = 155, z = 3, double = true })
		arc("sv_thin", hitAt + V3(0, 0.3, 0), (UP * 0.6 + dir * 0.8).Unit, right, 14, P.hot, { life = 0.24, z = 3 })
		puff("sv_hit", hitAt + dir * 0.8, 9, P.main, { life = 0.4, bright = 1.72, rot = 0 })
		puff("sv_star", hitAt, 4.5, P.hot, { life = 0.14, bright = 1.8, z = 3 })
		Kit.after(0.06, function()
			puff("sv_glow", hitAt + dir * 1.2, 6, P.main, { life = 0.6, bright = 1.48, z = 0 })
		end)
		Kit.floor("sv_ring", gb + dir * 2, 8, P.main, { life = 0.42, flip = true, bright = 1.48, from = 0.6, grow = 1.2, fadeOut = 0.12 })
		Layers.sparks(hitAt, P, 14, 30, { spread = { 70, 70 } })
		Layers.distort(hitAt, P, 8, 0.22)
		Sfx.layer("swing", b, { vol = 1.15, pitch = 0.9, mine = mine })
		T.shake(mine, b, 0.16)
	end)
end

---------------------------------------------------------------- 도발의 함성
-- 기를 모았다가 → 함성: 가슴 앞 가시 별 번쩍 + 발밑에서 불꽃 고리가 터져 퍼지고(두 겹) + 몸 둘레에 불길이 치솟음
N.W_Taunt = function(e, mine, _, root, T)
	local P = Layers.PAL.ember
	local pos = e.pos
	local r = e.r or 10
	if mine then
		AnimPlay.skill("W_Taunt")
	end
	local g = gnd(pos)
	local t0 = at("W_Taunt")
	Kit.after(math.max(0, t0 - 0.25), function()
		Layers.anticipate(g, P, { r = 4.5, lead = 0.25, n = 12 })
	end)
	Kit.after(t0, function()
		local here = if root and root.Parent then root.Position else pos
		g = gnd(here)
		local chest = g + V3(0, 3.6, 0)
		flash(chest, P, 18, 0.25)
		puff("sv_star", chest, 7, P.hot, { life = 0.18, bright = 1.8, z = 3, rot = 0 })
		puff("sv_blast", chest - V3(0, 0.4, 0), 7.5, P.main, { life = 0.5, bright = 1.56, z = 1 })
		Kit.floor("sv_pop", g, r * 1.1, P.main, { life = 0.48, flip = true, bright = 1.64, from = 0.5, grow = 1.1, fadeOut = 0.1, z = 3 })
		Kit.after(0.1, function()
			Kit.floor("sv_ring", g, r * 1.7, P.deep, { life = 0.5, flip = true, bright = 1.48, from = 0.5, grow = 1.15, fadeOut = 0.14, z = 2 })
		end)
		flames(g, 9, V3(3.4, 0.2, 3.4), { 4.5, 6.5 }, { P.hot, P.main, P.deep }, { life = { 0.5, 0.7 }, speed = { 3, 7 } })
		flames(g, 5, V3(5.5, 0.2, 5.5), { 3, 4.2 }, { P.main, P.deep }, { tex = "sv_lick", life = { 0.4, 0.55 }, delay = 0.08 })
		Layers.distort(chest, P, r * 1.2, 0.35)
		Layers.dustSkirt(g, P, 0.6, 7, { r0 = 1.6 })
		Sfx.layer("growl", chest, { mine = mine })
		Sfx.layer("boom", g, { vol = 0.6, mine = mine })
		T.shake(mine, pos, 0.22)
	end)
end

---------------------------------------------------------------- 방패 강타
-- 방패 앞 한 점으로 빨려 들었다가 → 쾅: 십자 별 + 불꽃 뿔이 앞으로 터지고, 맞은 자리 불덩이·바닥 고리
N.W_Bash = function(e, mine, _, _, T)
	local P = Layers.PAL.ember
	local dir = flatDir(e)
	local tp = if typeof(e.target) == "Vector3" then e.target else e.pos + dir * 4
	if mine then
		AnimPlay.skill("W_Bash")
	end
	local t0 = at("W_Bash")
	Kit.after(math.max(0, t0 - 0.13), function()
		Layers.converge(tp - dir * 1.2, P, 3.2, 12)
	end)
	Kit.after(t0, function()
		local hitAt = tp - dir * 1.2
		flash(hitAt, P, 14, 0.2)
		Kit.plane("sv_cross", face(hitAt, -dir, UP), 9.5, P.hot, { life = 0.22, flip = true, bright = 1.8, double = true, from = 0.8, grow = 1.1, fadeOut = 0.06, z = 3 })
		puff("sv_hit", hitAt + dir * 1, 9.5, P.main, { life = 0.42, bright = 1.72 })
		puff("sv_blast", hitAt + dir * 1.6, 6.5, P.deep, { life = 0.5, bright = 1.5, z = 0 })
		Kit.after(0.05, function()
			puff("sv_glow", hitAt + dir * 1.4, 5.5, P.main, { life = 0.6, bright = 1.48, z = 0 })
		end)
		Kit.emit(CFrame.lookAt(hitAt, hitAt + dir), {
			tex = "sv_wisp", n = 4, box = V3(1.6, 1.6, 0.4), life = { 0.4, 0.55 }, size = { 3, 5 }, color = { P.main, P.deep }, bright = 1.48, le = 0.3,
			speed = { 14, 22 }, spread = 22, dir = "Front", drag = 5, rot = { 0, 360 }, fps = 30,
		})
		Layers.sparks(hitAt, P, 16, 34, { spread = { 60, 60 } })
		local g = Kit.ground(tp + V3(0, 1, 0))
		if g then
			Kit.floor("sv_ring", g, 7, P.main, { life = 0.4, flip = true, bright = 1.48, from = 0.6, grow = 1.15, fadeOut = 0.12 })
			Layers.crack(g, P, 5, nil, { grow = 0.14, life = 0.6, bright = 1.8, scarLife = 1.6 })
			Sfx.layer("crack", g, { vol = 0.6, mine = mine })
		end
		Layers.distort(hitAt, P, 9, 0.24)
		Sfx.layer("metal", hitAt, { mine = mine })
		Vfx.play("stun", tp - V3(0, 2.5, 0), dir, 1.5)
		T.shake(mine, hitAt, 0.2)
	end)
end

---------------------------------------------------------------- 회전 베기
-- 도는 동안 0.25초마다 굵은 칼 호가 몸 둘레를 가로로 감고(번갈아 위·아래로 살짝 기울어), 0.5초마다 발밑에 불꽃 고리
N.W_Whirl = function(e, mine, ch, root)
	local P = Layers.PAL.ember
	local dur = e.dur or 2
	if mine then
		AnimPlay.skill("W_Whirl", { loopFor = dur })
	end
	if ch then
		AnimPlay.trail(ch, P.main, dur, 0)
	end
	local STEP = 0.125
	local n = math.max(1, math.floor(dur / STEP + 0.5))
	local full = Layers.full(mine, e.pos)
	for i = 0, n - 1 do
		Kit.after(i * STEP, function()
			local c = if root and root.Parent then root.Position else e.pos
			local yaw = -i * math.pi * 0.5 -- 한 바퀴 0.5초(동작과 같은 쪽)
			local sweep = V3(math.sin(yaw), 0, math.cos(yaw))
			local tilt = if i % 2 == 0 then 0.18 else -0.18
			local normal = (UP + sweep:Cross(UP) * tilt).Unit
			if i % 2 == 0 then
				arc("sv_slash", c - V3(0, 0.5, 0), normal, sweep, 11, P.main, { life = 0.3, bright = 1.64 })
			else
				arc("sv_sweep", c - V3(0, 0.3, 0), normal, sweep, 12, P.hot, { life = 0.26, bright = 1.56, z = 3 })
			end
			if i % 4 == 0 then
				local g = gnd(c)
				Kit.floor("sv_pop", g, 7.5, P.main, { life = 0.4, flip = true, bright = 1.48, from = 0.7, grow = 1.15, fadeOut = 0.1, z = 1 })
				if full then
					flames(g, 3, V3(4.5, 0.2, 4.5), { 2.6, 3.6 }, { P.main, P.deep }, { tex = "sv_lick", life = { 0.35, 0.5 } })
				end
			end
		end)
	end
end

---------------------------------------------------------------- 사슬 갈고리
-- 사슬이 날아가 걸리는 순간 타격 별 + 불꽃 뿔, 잡아당길 때 걸린 자리에서 불 혀가 끌려옴
N.W_Chain = function(e, mine, _, root, T)
	local P = Layers.PAL.ember
	local dir = flatDir(e)
	local tp = if typeof(e.target) == "Vector3" then e.target else e.pos + dir * 10
	if mine then
		AnimPlay.skill("W_Chain")
	end
	Kit.after(at("W_Chain"), function()
		local from = (if root and root.Parent then root.Position else e.pos) + dir * 1.3 + V3(0, 0.7, 0)
		if T.chainLinks then
			T.chainLinks(from, tp, P, mine)
		end
		Sfx.layer("chain", from, { mine = mine })
		Kit.after(0.12, function()
			flash(tp, P, 10, 0.15)
			puff("sv_cross", tp, 5.5, P.hot, { life = 0.2, bright = 1.8, z = 3, rot = 0 })
			puff("sv_hit", tp - dir * 0.6, 7.5, P.main, { life = 0.38, bright = 1.64 })
			puff("sv_glow", tp, 5, P.deep, { life = 0.55, bright = 1.5, z = 0 })
			Layers.sparks(tp, P, 12, 26, { spread = { 80, 80 } })
			Sfx.layer("metal", tp, { vol = 0.6, pitch = 1.1, mine = mine })
			T.shake(mine, tp, 0.12)
			for k = 1, 3 do -- 끌려오는 불 혀
				Kit.after(0.06 + k * 0.05, function()
					local p = tp + (from - tp) * (k / 4)
					puff("sv_wisp", p, 3.2 - k * 0.3, P.main, { life = 0.4, bright = 1.4 })
				end)
			end
		end)
	end)
end

---------------------------------------------------------------- 방패 막기
-- 방패를 세우는 순간 앞에 불꽃 고리가 세로로 터지고 별 번쩍, 막는 동안 앞에 불 무늬 방패가 떠 있음(몸을 따라다님)
N.W_Block = function(e, mine, _, root)
	local P = Layers.PAL.ember
	local dir = flatDir(e)
	local dur = e.dur or 1.5
	if mine then
		ShoulderCamera.faceAim(dur)
		AnimPlay.skill("W_Block")
	end
	Kit.after(at("W_Block"), function()
		local function frontCF(): CFrame
			local base = if root and root.Parent then root.CFrame else CFrame.lookAt(e.pos, e.pos + dir)
			local f = base.Position + base.LookVector * 2.7 + V3(0, 0.2, 0)
			return face(f, base.LookVector, UP)
		end
		local cf = frontCF()
		flash(cf.Position, P, 10, 0.18)
		Kit.plane("sv_pop", cf, 11, P.main, { life = 0.42, flip = true, bright = 1.64, double = true, from = 0.6, grow = 1.1, fadeOut = 0.08, z = 2 })
		Kit.plane("sv_star", cf, 7.5, P.hot, { life = 0.16, flip = true, bright = 1.8, double = true, z = 3 })
		local life = dur - at("W_Block")
		local p1 = Kit.plane("hex", cf, 7, P.main, { life = life, from = 0.6, grow = 1, fadeOut = 0.3, bright = 1.24, double = true, t0 = 0.3, color2 = P.deep })
		if p1 then
			Kit.run(life - 0.02, function()
				if p1.Parent then
					p1.CFrame = Kit.planeCF(frontCF())
				end
			end)
		end
		Kit.emit(CFrame.lookAt(cf.Position, cf.Position + cf.UpVector), {
			tex = "sv_lick", n = 5, box = V3(2.4, 2.4, 0.4), life = { 0.35, 0.5 }, size = { 3.5, 5 }, color = { P.hot, P.main }, bright = 1.6, le = 0.3,
			speed = { 8, 14 }, spread = 30, dir = "Front", drag = 5, rot = { 0, 360 }, fps = 30, z = 1,
		})
		puff("sv_glow", cf.Position, 6, P.main, { life = 0.5, bright = 1.5, z = 0 })
		Layers.sparks(cf.Position, P, 10, 22, { spread = { 70, 70 } })
		Sfx.layer("metal", e.pos, { vol = 0.5, pitch = 0.8, mine = mine })
		Sfx.layer("rise", e.pos, { vol = 0.8, mine = mine })
	end)
end

---------------------------------------------------------------- 대지 가르기
-- 기를 모았다가 → 내리찍는 자리 불 폭발·고리 → 앞으로 땅을 가르며 불길이 차례로 치솟고(균열), 끝에서 한 번 더 크게
N.W_Quake = function(e, mine, ch, _, T)
	local P = Layers.PAL.ember
	local dir = flatDir(e)
	local a = e.pos
	if mine then
		AnimPlay.skill("W_Quake")
	end
	local g0 = gnd(a)
	local t0 = at("W_Quake")
	Kit.after(math.max(0, t0 - 0.36), function()
		Layers.anticipate(g0 + dir * 2, P, { r = 4.5, lead = 0.36, n = 14 })
	end)
	local function wave(delay: number, k: number)
		Kit.after(t0 + delay, function()
			local s = g0 + dir * 2.2
			flash(s + V3(0, 1, 0), P, 16, 0.22)
			puff("sv_blast", s + V3(0, 1.6, 0), 8 * k, P.main, { life = 0.55, bright = 1.64 })
			puff("sv_star", s + V3(0, 1, 0), 5.5 * k, P.hot, { life = 0.16, bright = 1.8, z = 3 })
			Kit.floor("sv_ring", s, 10 * k, P.main, { life = 0.5, flip = true, bright = 1.56, from = 0.5, grow = 1.15, fadeOut = 0.12 })
			Layers.crack(s, P, 7 * k, math.deg(math.atan2(-dir.X, -dir.Z)), { grow = 0.16, life = 0.8, bright = 1.88, scarLife = 2.2 })
			Sfx.layer("boom", s, { mine = mine })
			Sfx.layer("rumble", s, { mine = mine })
			T.shake(mine, s, 0.3 * k)
			local L = 9
			for i = 1, L do
				Kit.after(i * 0.035, function()
					local p = gnd(a + dir * (2.2 + i * 1.9) + dir:Cross(UP) * Kit.rng:NextNumber(-0.5, 0.5))
					flames(p, 2, V3(1.2, 0.1, 1.2), { 4.5 * k, 6.5 * k }, { P.hot, P.main, P.deep }, { life = { 0.45, 0.65 }, speed = { 4, 8 } })
					Kit.floor("sv_pop", p, 4.2 * k, P.main, { life = 0.4, flip = true, bright = 1.4, from = 0.6, grow = 1.1, fadeOut = 0.1 })
					if i % 3 == 0 then
						Layers.crack(p, P, 4.5 * k, math.deg(math.atan2(-dir.X, -dir.Z)), { grow = 0.12, life = 0.6, bright = 1.72, scarLife = 1.6 })
						Layers.dustPuff(p, P, 2.4, 1)
					end
				end)
			end
			Kit.after(L * 0.035 + 0.05, function() -- 끝에서 한 번 더 크게
				local pe = gnd(a + dir * (2.2 + L * 1.9))
				puff("sv_glow", pe + V3(0, 2, 0), 8 * k, P.main, { life = 0.7, bright = 1.56 })
				flames(pe, 5, V3(2.4, 0.2, 2.4), { 6 * k, 8 * k }, { P.hot, P.main, P.deep }, { life = { 0.55, 0.75 }, speed = { 5, 10 } })
				Kit.floor("sv_ring", pe, 8 * k, P.deep, { life = 0.45, flip = true, bright = 1.48, from = 0.5, grow = 1.15, fadeOut = 0.12 })
			end)
		end)
	end
	wave(0, 1)
	if e.twice then
		wave(0.5, 0.8)
	end
end

---------------------------------------------------------------- 전열 정비
-- 칼을 치켜드는 순간 발밑에서 큰 불꽃 고리 → 둘레에 불길 여덟이 솟아 원을 그리고, 위로 불티가 올라감
N.W_Rally = function(e, mine, _, root, T)
	local P = Layers.PAL.rally
	local pos = e.pos
	local r = e.r or 10
	if mine then
		AnimPlay.skill("W_Rally")
	end
	local t0 = at("W_Rally")
	Kit.after(math.max(0, t0 - 0.3), function()
		Layers.anticipate(gnd(pos), P, { r = 5, lead = 0.3, n = 14 })
	end)
	Kit.after(t0, function()
		local here = if root and root.Parent then root.Position else pos
		local g = gnd(here)
		flash(g + V3(0, 4, 0), P, 20, 0.3)
		puff("sv_star", g + V3(0, 5.5, 0), 6, P.hot, { life = 0.2, bright = 1.8, rot = 0 })
		Kit.floor("sv_pop", g, r * 1.2, P.main, { life = 0.55, flip = true, bright = 1.56, from = 0.4, grow = 1.1, fadeOut = 0.12, z = 2 })
		Kit.floor("sv_ring", g, r * 1.8, P.deep, { life = 0.5, flip = true, bright = 1.4, from = 0.4, grow = 1.1, fadeOut = 0.14, t0 = 0.1, z = 1 })
		local R = r * 0.55
		for k = 0, 7 do
			local ang = k / 8 * math.pi * 2
			Kit.after(k * 0.03, function()
				local p = gnd(g + V3(math.cos(ang) * R, 0.5, math.sin(ang) * R))
				flames(p, 2, V3(0.8, 0.1, 0.8), { 4.5, 6 }, { P.hot, P.main }, { life = { 0.6, 0.8 }, speed = { 3, 6 } })
			end)
		end
		Kit.emit(g + V3(0, 0.6, 0), {
			tex = "sv_curl", n = 10, box = V3(R * 2, 0.4, R * 2), life = { 0.7, 1.1 }, size = { 1.6, 1, 0 }, color = { P.hot, P.main }, bright = 1.56, le = 0.4,
			speed = { 8, 14 }, spread = 8, dir = "Top", drag = 1.5, rot = { -20, 20 }, fps = 24,
		})
		Sfx.layer("rise", g, { mine = mine })
		T.shake(mine, here, 0.1)
	end)
end

---------------------------------------------------------------- 불굴의 의지
-- 웅크렸다 가슴을 펴는 순간 가슴에서 진홍 불 폭발 → 발밑 불꽃 고리 두 겹 + 몸을 감싸 치솟는 불길, 그 뒤엔 몸에 붙는 기운(aura)
N.W_Unyield = function(e, mine, _, root, T)
	local P = Layers.PAL.crimson
	local pos = e.pos
	if mine then
		AnimPlay.skill("W_Unyield")
	end
	local t0 = at("W_Unyield")
	Kit.after(math.max(0, t0 - 0.3), function()
		Layers.anticipate(gnd(pos), P, { r = 4.5, lead = 0.3, n = 14 })
	end)
	Kit.after(t0, function()
		local here = if root and root.Parent then root.Position else pos
		local g = gnd(here)
		local chest = g + V3(0, 3.4, 0)
		flash(chest, P, 18, 0.3)
		puff("sv_star", chest, 7, P.hot, { life = 0.18, bright = 1.8, z = 3, rot = 0 })
		puff("sv_blast", chest, 9, P.main, { life = 0.55, bright = 1.64 })
		Kit.floor("sv_pop", g, 9, P.main, { life = 0.48, flip = true, bright = 1.64, from = 0.5, grow = 1.15, fadeOut = 0.1, z = 2 })
		Kit.after(0.1, function()
			Kit.floor("sv_ring", g, 13, P.deep, { life = 0.5, flip = true, bright = 1.48, from = 0.5, grow = 1.15, fadeOut = 0.14, z = 1 })
		end)
		flames(g, 8, V3(2.2, 0.2, 2.2), { 6, 8.5 }, { P.hot, P.main, P.deep }, { life = { 0.55, 0.8 }, speed = { 6, 11 } })
		flames(g, 4, V3(3.5, 0.2, 3.5), { 3.5, 5 }, { P.main, P.deep }, { tex = "sv_lick", delay = 0.12, life = { 0.45, 0.6 } })
		Layers.distort(chest, P, 8, 0.3)
		Layers.crack(g, P, 6.5, nil, { grow = 0.16, life = 0.8, bright = 1.8, scarLife = 2 })
		Sfx.layer("boom", g, { vol = 0.7, mine = mine })
		if root and root.Parent then
			Fx.aura(root, "unyield", (e.dur or 6) - t0)
		end
		T.shake(mine, pos, 0.15)
	end)
end

function M.has(id: string): boolean
	return N[id] ~= nil and M.enabled()
end

-- tools: { shake, chainLinks } — SkillFx 안의 공용 도구를 넘겨받음
function M.run(id: string, e, mine: boolean, ch: Model?, root: BasePart?, tools)
	local h = N[id]
	if not h then
		return false
	end
	local ok, err = pcall(h, e, mine, ch, root, tools)
	if not ok then
		warn("[WarFx]", id, err)
	end
	return true
end

return M
