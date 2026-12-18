-- 이펙트 조합 (12-11, 6.5-B 이펙트 2차) — VfxKit 재료를 겹쳐 만든 「완성 이펙트」들
--   범용: 폭발(explosion) · 바닥 충격파(nova) · 광선(beam) · 벽(wall) · 바닥 예고·장판(zone)
--   속성 10가지: fire 불 · ice 얼음 · lightning 번개 · poison 독 · dark 어둠 · holy 신성 · earth 대지 · water 물 · arcane 비전 · blood 피
--                (그 밖은 none = 색만 입힌 에너지 폭발)
--   서버가 속성(el)을 안 보내면 색으로 짐작한다(Fx.element) — 직업 색(전사 빨강·궁수 초록 등)은 none 으로 남게 좁게 잡음
--   이름으로 부르는 것(Fx.named): 불기둥·얼음 가시 줄·낙뢰·독 안개·공허·심판·돌 가시·물기둥·회오리·검기·보호막·강화/약화·기절·순간이동 등
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Assets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local Kit = require(script.Parent.VfxKit)
local St = require(script.Parent.VfxStreak) -- 12-18 밤 예고 겹(테두리 줄기)
local Detail = require(script.Parent.VfxDetail)

local Fx = {}
local rng = Kit.rng
local V3 = Vector3.new
local WHITE = Color3.new(1, 1, 1)
local SETS = Assets.sets

local BLACK = Color3.fromRGB(12, 10, 14)
local SOOT = Color3.fromRGB(44, 40, 40)
local DUST = Color3.fromRGB(128, 114, 96)
local ROCK = Color3.fromRGB(88, 80, 72)

-- 속성 기본 색(서버가 색 없이 속성만 줄 때 · 이름으로 부르는 이펙트)
Fx.COLORS = {
	none = Color3.fromRGB(235, 225, 205), fire = Color3.fromRGB(255, 120, 40), ice = Color3.fromRGB(150, 220, 255),
	lightning = Color3.fromRGB(200, 170, 255), poison = Color3.fromRGB(120, 215, 90), dark = Color3.fromRGB(150, 80, 220),
	holy = Color3.fromRGB(255, 230, 140), earth = Color3.fromRGB(170, 130, 80), water = Color3.fromRGB(90, 170, 255),
	arcane = Color3.fromRGB(150, 130, 255), blood = Color3.fromRGB(190, 40, 45), wind = Color3.fromRGB(200, 230, 225),
}

---------------------------------------------------------------- 색 → 속성 짐작
function Fx.element(color: Color3, el: string?): string
	if el and Fx.COLORS[el] then
		return el
	end
	local h, s, v = color:ToHSV()
	local deg = h * 360
	if v < 0.36 then
		return "dark"
	end
	if s < 0.16 then
		return if v < 0.72 then "earth" else "none"
	end
	if deg >= 5 and deg <= 42 and s > 0.75 and v > 0.85 then
		return "fire"
	elseif deg >= 18 and deg <= 46 and s >= 0.3 and s <= 0.62 and v >= 0.4 and v <= 0.78 then
		return "earth"
	elseif deg >= 38 and deg <= 60 and s >= 0.25 and s <= 0.6 and v > 0.85 then
		return "holy"
	elseif deg >= 95 and deg < 119 and s > 0.5 and v > 0.6 then
		return "poison"
	elseif deg >= 195 and deg <= 210 and s >= 0.3 and s <= 0.5 and v > 0.8 then
		return "ice"
	elseif deg > 199 and deg < 219 and s > 0.5 then
		return "water"
	elseif deg >= 219 and deg <= 255 then
		return "arcane"
	elseif deg > 255 and deg <= 300 then
		return if s < 0.45 and v > 0.9 then "lightning" else "dark"
	elseif (deg < 8 or deg > 340) and s > 0.7 and v >= 0.5 and v <= 0.86 then
		return "blood"
	end
	return "none"
end

local function smokeOf(color: Color3): Color3
	return Kit.dark(color, 0.26):Lerp(SOOT, 0.55)
end

local function yaw(): CFrame
	return CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
end

---------------------------------------------------------------- 공통 조각
-- 가시 별(카메라를 보는 한 장) + 3D 가시 조각이 3번 바뀌며 번쩍
local function starFlash(pos: Vector3, r: number, color: Color3, mesh: boolean?)
	local hot = Kit.hot(color, 0.78)
	if mesh ~= false and r >= 1.2 then
		Kit.flicker(SETS.spike, CFrame.new(pos), r * 0.6, { WHITE, hot, color }, 0.105, 0.035, { tumble = true })
	end
	Kit.emit(pos, { tex = "burst_star", n = 1, life = 0.2, size = { r * 2.1, r * 3.0 }, color = hot, bright = 2.2, le = 0.15, z = 0.6 })
end

-- 순식간에 퍼지는 얇은 고리(카메라를 봄)
local function popRing(pos: Vector3, r: number, color: Color3, life: number?)
	Kit.emit(pos, { tex = "ring", n = 1, life = life or 0.22, size = { r * 1.0, r * 3.4, r * 4.0 }, color = color, bright = 1.6, le = 0.4, transp = { 0.2, 0.55, 1 }, rot = { 0, 0 }, z = 0.3 })
end

-- 몸통 뭉게 덩이(크면 여러 덩이)
local function body(pos: Vector3, r: number, color: Color3, dur: number, o)
	o = o or {}
	local life = math.clamp(dur * 0.95, 0.32, 0.75)
	local puffs = if r >= 7 then 4 elseif r >= 3.5 then 3 else 1
	for i = 1, puffs do
		local main = i == 1
		local off = if main then Vector3.zero else rng:NextUnitVector() * r * 0.45
		Kit.emit(pos + off, {
			tex = o.tex or "boom_b", n = 1, life = { life * 0.9, life * 1.1 },
			size = if main then { r * 1.5, r * 2.6, r * 2.9 } else { r * 1.0, r * 1.8, r * 2.0 },
			color = color, bright = o.bright or 2.3, le = o.le or 0, li = o.li or 0, rotSpeed = { -18, 18 },
			z = if main then 0.2 else 0, delay = if main then 0 else rng:NextNumber(0.02, 0.09),
		})
	end
end

local function smoke(pos: Vector3, r: number, color: Color3, dur: number, n: number?, o)
	o = o or {}
	Kit.emit(pos, {
		tex = "smoke_a", n = n or math.clamp(math.floor(r * 0.8), 2, 6), box = V3(r * 0.9, r * 0.6, r * 0.9),
		life = { dur * 1.5, dur * 2.3 }, size = { r * 0.7, r * 1.25, r * 1.45 }, color = color, li = o.li or 0.3, bright = o.bright or 1,
		speed = { r * 0.3, r * 0.9 }, acc = V3(0, r * 0.35, 0), drag = 1.5, rotSpeed = { -25, 25 }, z = -1, delay = o.delay or 0.06,
		transp = o.transp or 0,
	})
end

local function chips(pos: Vector3, r: number, color: Color3, n: number)
	Kit.emit(pos, {
		tex = "chips", n = n, life = { 0.5, 0.9 }, size = { 0.5, 0.42, 0 }, color = color, li = 0.6,
		speed = { r * 2.5, r * 5.5 }, spread = { 70, 70 }, acc = V3(0, -55, 0), drag = 1, rotSpeed = { -500, 500 },
	})
end

-- 3D 충격 고리: 작게 시작해 r 까지 퍼지며 낮아지고 사라진다
local function ringMesh(g: Vector3, r: number, color: Color3, t: number?, name: string?)
	local nm = name or "ring_wave_a"
	local b = Kit.base(nm)
	local m = Kit.mesh(nm, CFrame.new(g + V3(0, 0.1, 0)) * yaw(), V3(r * 0.3, math.clamp(r * 0.45, 0.6, 3.5), r * 0.3), Kit.hot(color, 0.6), { origin = true })
	if m then
		local life = t or 0.3
		Kit.tween(m, life, { Size = b * V3(r * 1.25, math.clamp(r * 0.08, 0.15, 0.6), r * 1.25), Transparency = 0.85, Color = color })
		Kit.kill(m, life + 0.01)
	end
end

-- 바닥에 닿은 큰 충격: 충격 고리(평면) + 3D 고리 + 먼지 고리 + 금 + 돌
local function groundHit(g: Vector3, r: number, color: Color3, lod: number, o)
	o = o or {}
	local hot = Kit.hot(color, 0.6)
	Kit.floor("shock", g, r * 2.7, hot, { life = 0.36, flip = true, from = 0.45, grow = 1.12, bright = 1.6, t0 = 0.05, z = 2 })
	ringMesh(g, r, color)
	if o.crack ~= false and r >= 3 then
		Kit.floor("crack", g, r * 2.3, hot, { life = 0.35, fadeOut = 0.25, bright = 2.2, z = 1, yaw = 0 })
		Kit.floor("crack", g, r * 2.3, BLACK, { life = 3.4, fadeOut = 1.4, t0 = 0.12, li = 1, z = 0, yaw = 0 })
	end
	if lod >= 2 then
		Kit.dustRing(g, r, o.dust or DUST)
		if r >= 5 then
			Kit.rocks(g, r, math.clamp(math.floor(r * 0.7), 3, 7), ROCK)
			chips(g + V3(0, 0.5, 0), r, ROCK, 8)
		end
	end
end

---------------------------------------------------------------- 빛기둥(세로 띠)
local function beamPair(a: Vector3, b: Vector3)
	local p = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = CFrame.new(a) })
	local a0 = Instance.new("Attachment")
	a0.Parent = p
	local a1 = Instance.new("Attachment")
	a1.Parent = p
	a1.WorldPosition = b
	return p, a0, a1
end

local function ribbon(p: Instance, a0: Attachment, a1: Attachment, width: number, color: Color3, tex: string?, o)
	o = o or {}
	local bm = Instance.new("Beam")
	bm.Attachment0 = a0
	bm.Attachment1 = a1
	bm.FaceCamera = true
	bm.Width0 = width
	bm.Width1 = width * (o.taper or 1)
	color = Kit.tone(color)
	bm.Color = ColorSequence.new(color)
	bm.LightEmission = o.le or 0.5
	bm.LightInfluence = 0
	bm.Brightness = Kit.gain(color, o.bright or 2) * Kit.TONE.bright
	bm.Transparency = Kit.seq(o.transp or 0)
	bm.Segments = o.segments or 1 -- (길이 방향 투명도 곡선은 마디 수만큼만 따라간다: 1 이면 처음 → 끝 직선)
	bm.ZOffset = o.z or 0
	if tex then
		bm.Texture = Assets.tex[tex].id
		if o.stretch then -- 그림 한 장을 처음부터 끝까지 늘여 쓴다(양 끝 모양이 구워진 beam_cap · beam_glow)
			bm.TextureMode = Enum.TextureMode.Stretch
			bm.TextureLength = 1
			bm.TextureSpeed = 0
		else
			bm.TextureMode = Enum.TextureMode.Wrap
			bm.TextureLength = o.texLen or math.max(width * 4, 2)
			bm.TextureSpeed = o.speed or 2.5
		end
	end
	bm.Parent = p
	return bm
end

-- 바닥에서 위로 선 빛기둥: 처음부터 꽉 찬 굵기 → hold 뒤 dur 동안 가늘어져 사라진다(위쪽 끝은 옅어짐)
local function pillar(base: Vector3, H: number, width: number, color: Color3, hold: number, dur: number, o)
	o = o or {}
	local p, a0, a1 = beamPair(base, base + V3(0, H, 0))
	local bm = ribbon(p, a0, a1, width, color, "beam_soft", {
		bright = o.bright or 2.2, le = o.le or 0.5, speed = o.speed or 1.5, transp = o.transp or { 0, 0, 0.3, 1 }, z = o.z, texLen = math.max(width * 3, 4),
		segments = 10, -- 아래쪽은 또렷하고 위쪽 끝만 옅어지게(마디가 1 이면 기둥 전체가 반투명해 보였다 — 12-11 불기둥)
	})
	Kit.run(hold + dur, function(alpha, t)
		if t > hold then -- (서 있는 동안은 굵기를 건드리지 않는다: 매 프레임 바꾸면 흐릿해짐)
			local k = math.max(0, 1 - (t - hold) / math.max(dur, 0.01)) ^ 1.5
			bm.Width0, bm.Width1 = width * k, width * k
		end
	end, function()
		p:Destroy()
	end)
	return bm
end

---------------------------------------------------------------- 속성별 폭발
local explode = {}

function explode.none(pos, r, color, dur, g, near, lod)
	starFlash(pos, r, color)
	body(pos, r, color, dur)
	popRing(pos, r, Kit.hot(color, 0.6))
	Kit.sparks(pos, color, math.clamp(math.floor(r * 3), 5, 20), r * 9)
	if lod >= 2 and r >= 1.6 then
		smoke(pos, r, smokeOf(color), dur)
	end
end

function explode.arcane(pos, r, color, dur, g, near, lod)
	explode.none(pos, r, color, dur, g, near, lod)
	if g and near then
		Kit.floor("circle_rune", g, r * 2.3, Kit.hot(color, 0.35), { life = 0.6, fadeOut = 0.3, from = 0.6, grow = 1.05, spin = 160, bright = 2, z = 3 })
	end
	Kit.emit(pos, {
		tex = "runes", n = math.clamp(math.floor(r), 3, 7), box = V3(r, r * 0.6, r), life = { 0.6, 1.0 }, size = { 0.9, 1.1, 0 },
		color = Kit.hot(color, 0.4), bright = 2, le = 0.6, speed = { 1, 3 }, spread = 40, rot = { -15, 15 }, transp = { 0, 0, 1 },
	})
end

function explode.fire(pos, r, color, dur, g, near, lod)
	local base = if g and near then g else pos - V3(0, r * 0.4, 0)
	starFlash(pos, r, color)
	body(pos, r, color, dur, { tex = "boom", bright = 2.7 })
	popRing(pos, r, Kit.hot(color, 0.6))
	Kit.sparks(pos, color, math.clamp(math.floor(r * 3), 6, 20), r * 9)
	if r >= 2.5 then -- 불꽃 왕관(3D)이 두 번 바뀌며 솟는다
		Kit.flicker(SETS.crown, CFrame.new(base), V3(r * 0.5, r * 0.7, r * 0.5), { Kit.hot(color, 0.6), color, color, Kit.dark(color, 0.7) }, 0.26, 0.065, { origin = true, grow = 1.25 })
	end
	Kit.emit(CFrame.new(base + V3(0, r * 0.15, 0)), { -- 위로 타오르는 불꽃
		tex = "flame", n = math.clamp(math.floor(r * 1.5), 4, 12), box = V3(r * 1.5, 0.3, r * 1.5), life = { 0.45, 0.85 },
		size = { r * 0.55, r * 0.8, r * 0.25 }, color = color, bright = 2.4, le = 0.3, speed = { r * 0.6, r * 1.6 }, spread = 12,
		rot = { -8, 8 }, fps = 26, delay = 0.05, z = 0.1,
	})
	if lod >= 2 then
		Kit.emit(pos, { -- 천천히 떠오르는 불씨
			tex = "glow", n = math.clamp(math.floor(r * 3), 8, 22), box = V3(r, r * 0.5, r), life = { 0.8, 1.6 }, size = { 0.3, 0.2, 0 },
			color = { Kit.hot(color, 0.5), color }, bright = 3.5, le = 1, speed = { r * 0.8, r * 2.5 }, spread = 65, acc = V3(0, 5, 0), drag = 2,
		})
		smoke(pos + V3(0, r * 0.3, 0), r, SOOT, dur)
		if g and near then
			Kit.floor("blot", g, r * 2.0, BLACK, { life = 4.5, fadeOut = 1.8, t0 = 0.3, li = 1 })
		end
	end
end

function explode.ice(pos, r, color, dur, g, near, lod)
	local pale = Kit.hot(color, 0.35)
	starFlash(pos, r, pale, false)
	Kit.emit(pos, { tex = "ice_burst", n = 1, life = math.clamp(dur, 0.4, 0.7), size = { r * 1.8, r * 2.8, r * 3.0 }, color = pale, bright = 1.9, le = 0.2, rot = { 0, 360 }, z = 0.2 })
	popRing(pos, r, WHITE)
	Kit.emit(pos, { -- 반짝이는 얼음 가루
		tex = "twinkle", n = math.clamp(math.floor(r * 3), 8, 20), box = V3(r, r, r), life = { 0.5, 1.1 }, size = { 0, 0.55, 0 },
		color = WHITE, bright = 2.5, le = 0.8, speed = { r * 0.6, r * 2.2 }, drag = 2.5, acc = V3(0, -3, 0), rotSpeed = { -90, 90 },
	})
	if g and near then
		Kit.floor("frost", g, r * 2.6, pale, { life = 2.8, fadeIn = 0.06, fadeOut = 1.1, from = 0.5, grow = 1, bright = 1.5, t0 = 0.1, z = 1 })
		local n = math.clamp(math.floor(r * 1.7), 5, 12) -- 바깥으로 기운 얼음 가시가 솟는다
		local a0 = rng:NextNumber(0, math.pi * 2)
		for i = 1, n do
			local a = a0 + i / n * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
			local d = r * rng:NextNumber(0.3, 0.85)
			local at = g + V3(math.cos(a) * d, 0, math.sin(a) * d)
			local rot = CFrame.Angles(0, -a + math.pi / 2, 0) * CFrame.Angles(math.rad(rng:NextNumber(14, 40)), 0, 0) * yaw()
			local k = math.clamp(r, 1.5, 14) * rng:NextNumber(0.75, 1.25)
			Kit.rise(SETS.shard[rng:NextInteger(1, 3)], at, rot, k * 0.36, k * 0.46, WHITE, {
				up = 0.09, hold = 0.75, down = 0.35, delay = (d / r) * 0.07, color2 = color, t0 = 0.05,
			})
		end
		if lod >= 2 then
			Kit.dustRing(g, r, Color3.fromRGB(214, 236, 250), nil, { life = 0.9, li = 0.1, bright = 1.2 })
		end
	elseif lod >= 2 then
		smoke(pos, r, Color3.fromRGB(214, 236, 250), dur, 3, { li = 0.1, transp = { 0.3, 0.5, 1 } })
	end
end

function explode.lightning(pos, r, color, dur, g, near, lod)
	local hit = if g and near then g else pos
	local H = math.clamp(r * 5, 14, 42)
	local k = H / 4
	Kit.flicker(SETS.bolt, CFrame.new(hit), V3(k * 0.75, k, k * 0.75), { WHITE, Kit.hot(color, 0.6), color, WHITE }, 0.17, 0.042, { origin = true })
	if g and near then
		pos = hit + V3(0, r * 0.5, 0)
	end
	starFlash(pos, r * 0.9, Kit.hot(color, 0.5))
	Kit.board("flare", pos, r * 5, WHITE, { life = 0.12, fadeOut = 0.08, bright = 3, double = true })
	popRing(pos, r, WHITE, 0.18)
	Kit.emit(pos, { tex = "bolt", n = math.clamp(math.floor(r * 1.2), 3, 8), box = V3(r, r, r), life = { 0.08, 0.16 }, size = { r * 1.1, r * 1.5 }, color = Kit.hot(color, 0.3), bright = 3, le = 1, fps = 30 })
	Kit.sparks(pos, Kit.hot(color, 0.5), math.clamp(math.floor(r * 3.5), 6, 22), r * 11, { life = { 0.15, 0.3 } })
	Kit.flash(pos, Kit.hot(color, 0.5), r * 5, 0.09, 5)
	if g and near then
		for i = 1, math.clamp(math.floor(r), 3, 6) do -- 바닥을 기는 전기
			local a = rng:NextNumber(0, math.pi * 2)
			local b = g + V3(math.cos(a), 0, math.sin(a)) * r * rng:NextNumber(0.6, 1.2) + V3(0, 0.25, 0)
			Kit.after(rng:NextNumber(0.02, 0.14), function()
				Kit.bolt(g + V3(0, 0.3, 0), b, color, 0.12, r * 0.14, 0.12, 2)
			end)
		end
		Kit.floor("blot", g, r * 1.3, BLACK, { life = 2.5, fadeOut = 1.2, t0 = 0.4, li = 1 })
		Kit.floor("shock", g, r * 2.4, Kit.hot(color, 0.5), { life = 0.28, flip = true, from = 0.5, grow = 1.1, bright = 2, z = 2 })
	end
end

function explode.poison(pos, r, color, dur, g, near, lod)
	local deep = Kit.dark(color, 0.55)
	-- (splat 그림은 칸의 가운데 2/3 만 쓰므로 다른 폭발보다 크게 적는다)
	Kit.emit(pos, { tex = "splat", n = 1, life = math.clamp(dur, 0.4, 0.7), size = { r * 2.4, r * 4.2, r * 4.5 }, color = color, bright = 1.6, le = 0.1, z = 0.3 })
	Kit.emit(pos, { tex = "boom_b", n = 1, life = 0.34, size = { r * 1.4, r * 2.3 }, color = deep, bright = 1.3, z = 0 })
	Kit.emit(pos, { -- 떠오르다 터지는 방울
		tex = "bubble", n = math.clamp(math.floor(r * 3), 6, 18), box = V3(r * 1.4, r * 0.6, r * 1.4), life = { 0.7, 1.4 }, size = { 0.2, 0.55, 0.7, 0 },
		color = Kit.hot(color, 0.3), bright = 1.6, speed = { 1, 3.5 }, spread = 25, acc = V3(0, 2.5, 0), rot = { 0, 0 }, delay = 0.08,
	})
	if lod >= 2 then
		Kit.emit(pos - V3(0, r * 0.2, 0), { -- 낮게 깔려 남는 독 안개
			tex = "smoke_b", n = math.clamp(math.floor(r), 3, 6), box = V3(r * 1.5, r * 0.3, r * 1.5), life = { 1.4, 2.2 }, size = { r * 1.2, r * 2.0, r * 2.3 },
			color = { Kit.dark(color, 0.8), Kit.dark(color, 0.5) }, speed = { 0.4, 1.4 }, spread = 90, drag = 1, rotSpeed = { -12, 12 }, transp = { 0.1, 0.25, 1 }, z = -1, delay = 0.1,
		})
	end
	if g and near then
		Kit.floor("blot", g, r * 2.1, deep, { life = 3.6, fadeIn = 0.1, fadeOut = 1.4, t0 = 0.25, from = 0.6, grow = 1, bright = 1.2 })
	end
end

function explode.dark(pos, r, color, dur, g, near, lod)
	-- 먼저 한순간 안으로 빨려 든 뒤(소용돌이) 검은 속 + 보랏빛 가장자리로 터진다
	local f = Kit.facing(pos) * CFrame.Angles(math.rad(-90), 0, 0)
	local zb = Kit.ZBIAS
	Kit.plane("swirl", f, r * 3.2, color, { life = 0.14, from = 1.25, grow = 0.3, spin = -900, bright = 2, double = true, ease = "lin" })
	Kit.after(0.11, function()
		Kit.ZBIAS = zb
		-- 검은 가시가 두 번 바뀌며 튀어나온다(네온이 아닌 재질: 네온 보라는 분홍 공처럼 떠 보였다)
		Kit.flicker(SETS.spike, CFrame.new(pos), r * 0.62, { BLACK, Kit.dark(color, 0.45), BLACK }, 0.12, 0.04, { tumble = true, material = Enum.Material.SmoothPlastic })
		Kit.emit(pos, { tex = "boom_b", n = 1, life = math.clamp(dur, 0.4, 0.7), size = { r * 1.6, r * 2.8, r * 3.0 }, color = color, bright = 1.9, le = 0.2, z = 0 })
		Kit.emit(pos, { tex = "boom_b", n = 1, life = math.clamp(dur, 0.4, 0.7) * 0.9, size = { r * 1.1, r * 2.0, r * 2.2 }, color = BLACK, bright = 1, rot = { 0, 360 }, z = 0.4 })
		Kit.emit(pos, { tex = "burst_star", n = 1, life = 0.2, size = { r * 2.2, r * 3.1 }, color = Kit.hot(color, 0.5), bright = 2.6, le = 0.5, z = 0.8 })
		popRing(pos, r, color)
		Kit.sparks(pos, color, math.clamp(math.floor(r * 2.5), 5, 16), r * 8)
		Kit.flash(pos, color, r * 3, 0.08)
		if lod >= 2 then
			smoke(pos, r, BLACK, dur, nil, { li = 0.1 })
			Kit.emit(pos, {
				tex = "runes", n = math.clamp(math.floor(r * 0.8), 2, 5), box = V3(r, r * 0.6, r), life = { 0.7, 1.1 }, size = { 0.9, 1.1, 0 },
				color = Kit.hot(color, 0.3), bright = 2, le = 0.6, speed = { 1, 2.5 }, spread = 40, rot = { -15, 15 }, transp = { 0, 0, 1 },
			})
		end
		if g and near then
			Kit.floor("swirl", g, r * 2.4, Kit.dark(color, 0.7), { life = 0.7, fadeOut = 0.4, spin = 240, from = 0.5, grow = 1.1, bright = 1.4, z = 1 })
		end
		Kit.ZBIAS = 0
	end)
end

function explode.holy(pos, r, color, dur, g, near, lod)
	local pale = Kit.hot(color, 0.45)
	local gold = Kit.hot(color, 0.12)
	local base = if g and near then g else pos - V3(0, r, 0)
	-- 12-11 3차: 굵은 흰 기둥에 폭발이 묻혔다 → 기둥은 가늘고 낮게(뒤로), 금빛 폭발 몸통을 앞에 세운다
	local H = math.clamp(r * 5, 14, 44)
	pillar(base, H, r * 0.75, pale, 0.07, 0.3, { bright = 2.0, le = 0.6, z = -1 })
	body(pos, r * 0.92, gold, dur, { bright = 2.1 })
	starFlash(pos, r * 0.9, color)
	if lod >= 2 and r >= 2 then
		Kit.flicker(SETS.shell, CFrame.new(pos), r * 0.55, { WHITE, pale }, 0.1, 0.05, { tumble = true, grow = 1.5 })
	end
	for i = 1, math.clamp(math.floor(r * 1.1), 3, 7) do
		local a = rng:NextNumber(0, math.pi * 2)
		local at = base + V3(math.cos(a), 0, math.sin(a)) * r * rng:NextNumber(0.35, 0.95)
		local k = rng:NextNumber(0.8, 1.3) * math.clamp(r / 4, 0.7, 2)
		local m = Kit.mesh("spindle", CFrame.new(at), V3(1.1 * k, 0.6 * k, 1.1 * k), WHITE, { origin = true })
		if m then
			Kit.tween(m, rng:NextNumber(0.3, 0.5), { CFrame = m.CFrame + V3(0, H * rng:NextNumber(0.3, 0.6), 0), Size = m.Size * V3(0.3, 1.6, 0.3), Color = color, Transparency = 0.6 }, nil, nil, i * 0.012)
			Kit.kill(m, 0.6)
		end
	end
	Kit.board("rays", pos, r * 5, pale, { life = 0.45, fadeOut = 0.3, spin = 40, bright = 1.8, from = 0.6, grow = 1.1, double = true, t0 = 0.25 })
	popRing(pos, r, pale)
	Kit.emit(base + V3(0, 0.5, 0), { -- 떠오르는 반짝임
		tex = "twinkle", n = math.clamp(math.floor(r * 3), 8, 22), box = V3(r * 1.6, 0.5, r * 1.6), life = { 0.7, 1.4 }, size = { 0, 0.6, 0 },
		color = pale, bright = 2.6, le = 0.9, speed = { r * 0.8, r * 2.2 }, spread = 14, drag = 1.2, rotSpeed = { -60, 60 },
	})
	Kit.flash(pos, pale, r * 4, 0.12, 3)
	if g and near then
		Kit.floor("ring", g, r * 2.6, pale, { life = 0.4, from = 0.3, grow = 1.15, fadeOut = 0.25, bright = 2.4, z = 2 })
		Kit.floor("circle_rune", g, r * 2.2, pale, { life = 0.9, fadeOut = 0.5, spin = 50, bright = 1.6, t0 = 0.15, z = 1 })
	end
end

function explode.earth(pos, r, color, dur, g, near, lod)
	local dust = color:Lerp(DUST, 0.5)
	Kit.emit(pos, { tex = "burst_star", n = 1, life = 0.16, size = { r * 1.6, r * 2.4 }, color = Kit.hot(dust, 0.5), bright = 1.6, z = 0.5 })
	-- 먼지 덩이는 작고 짧게(뒤에 솟는 돌 가시가 주인공)
	Kit.emit(pos, { tex = "boom", n = 1, life = math.clamp(dur * 0.7, 0.3, 0.5), size = { r * 1.2, r * 2.0, r * 2.2 }, color = dust, bright = 1.15, li = 0.45, z = -1.5 })
	chips(pos, r, ROCK, math.clamp(math.floor(r * 3), 6, 18))
	if g and near then
		groundHit(g, r, dust, lod, { dust = dust })
		local n = math.clamp(math.floor(r * 1.3), 4, 9) -- 돌 가시가 둥글게 솟는다
		local a0 = rng:NextNumber(0, math.pi * 2)
		for i = 1, n do
			local a = a0 + i / n * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
			local d = r * rng:NextNumber(0.4, 0.85)
			local at = g + V3(math.cos(a) * d, 0, math.sin(a) * d)
			local rot = CFrame.Angles(0, -a + math.pi / 2, 0) * CFrame.Angles(math.rad(rng:NextNumber(10, 32)), 0, 0) * yaw()
			local k = math.clamp(r, 1.5, 14) * rng:NextNumber(0.8, 1.25)
			Kit.rise(SETS.rockSpike[rng:NextInteger(1, 2)], at, rot, k * 0.42, k * 0.5, ROCK:Lerp(color, 0.25), {
				material = Enum.Material.Slate, up = 0.1, hold = 0.9, down = 0.4, delay = (d / r) * 0.06, t1 = 0,
			})
		end
	elseif lod >= 2 then
		smoke(pos, r, dust, dur, nil, { li = 0.45 })
		Kit.rocks(pos - V3(0, r * 0.3, 0), r, 4, ROCK)
	end
end

function explode.water(pos, r, color, dur, g, near, lod)
	local pale = Kit.hot(color, 0.55)
	Kit.emit(pos, { tex = "splat", n = 1, life = math.clamp(dur, 0.4, 0.7), size = { r * 2.4, r * 4.2, r * 4.5 }, color = pale, bright = 1.7, le = 0.15, z = 0.3 })
	Kit.emit(pos, { tex = "boom", n = 1, life = 0.34, size = { r * 1.4, r * 2.4 }, color = color, bright = 1.5, z = 0 })
	popRing(pos, r, WHITE)
	Kit.sparks(pos, pale, math.clamp(math.floor(r * 4), 8, 24), r * 8, { life = { 0.35, 0.7 }, acc = V3(0, -60, 0), drag = 1.2, spread = { 70, 70 }, bright = 1.6 })
	if g and near then
		for i = 0, 1 do
			Kit.floor("ring", g, r * 2.8, pale, { life = 0.6 + i * 0.25, from = 0.2, grow = 1.1 + i * 0.25, fadeOut = 0.4, bright = 1.4, t0 = 0.2, z = 1 })
		end
	end
	if lod >= 2 then
		smoke(pos, r, Color3.fromRGB(225, 238, 250), dur * 0.8, 3, { li = 0.15, transp = { 0.35, 0.55, 1 } })
	end
end

function explode.blood(pos, r, color, dur, g, near, lod)
	local deep = Kit.dark(color, 0.6)
	Kit.emit(pos, { tex = "splat", n = 1, life = math.clamp(dur, 0.35, 0.6), size = { r * 2.0, r * 3.6, r * 3.9 }, color = color, bright = 1.3, li = 0.2, z = 0.2 })
	Kit.emit(pos, { tex = "boom_b", n = 1, life = 0.3, size = { r * 1.2, r * 2.0 }, color = deep, bright = 1.1, li = 0.2 })
	Kit.sparks(pos, color, math.clamp(math.floor(r * 3.5), 6, 20), r * 7, { life = { 0.35, 0.65 }, acc = V3(0, -55, 0), drag = 1.2, bright = 1.2 })
	if g and near then
		Kit.floor("blot", g, r * 1.8, deep, { life = 3.2, fadeIn = 0.08, fadeOut = 1.4, t0 = 0.2, from = 0.5, grow = 1, li = 0.7 })
	end
end

-- 폭발: 어디서 무엇이 터지든 이 하나로
-- 12-11 3차 「더 풍성하게」: 모든 속성에 공통으로 얹는 곁들임
--   남는 빛(폭발이 뚝 끊긴 뒤 옅게 남았다 사라짐) · 잔불(천천히 흩어지며 꺼짐) · 뒤따라 터지는 작은 섬광 2~3개
local EMBER = { ice = "twinkle", holy = "twinkle", poison = "bubble", water = "bubble" }
local function garnish(pos: Vector3, r: number, color: Color3, e: string, lod: number)
	if lod < 2 or r < 1.2 then
		return
	end
	local hot = Kit.hot(color, 0.6)
	if e ~= "dark" and e ~= "earth" and e ~= "blood" then
		Kit.emit(pos, { tex = "glow", n = 1, life = 0.5, size = { r * 2.4, r * 3.2 }, color = color, bright = 1.2, le = 1, transp = { 0.6, 0.82, 1 }, z = -0.4, delay = 0.07, rot = { 0, 0 } })
	end
	if e ~= "earth" and e ~= "blood" then
		local tw = EMBER[e] == "twinkle"
		Kit.emit(pos, {
			tex = EMBER[e] or "glow", n = math.clamp(math.floor(r * 2.4), 5, 20), box = V3(r * 0.8, r * 0.6, r * 0.8), life = { 0.6, 1.3 },
			size = if tw then { 0, 0.7, 0 } elseif EMBER[e] then { 0.25, 0.55, 0 } else { 0.5, 0.36, 0 }, color = { hot, color, Kit.dark(color, 0.6) },
			bright = if EMBER[e] == "bubble" then 1.5 else 2.6, le = if EMBER[e] == "bubble" then 0.2 else 1, speed = { r * 0.8, r * 2.6 }, spread = 180, drag = 2.4,
			acc = V3(0, if e == "ice" or e == "water" or e == "poison" then -6 else 3, 0), rotSpeed = if tw then { -90, 90 } else { 0, 0 }, delay = 0.05,
		})
	end
	if e ~= "earth" and e ~= "blood" and e ~= "water" and e ~= "poison" then -- 첫 순간 바깥으로 쏘아지는 긴 빛줄기
		Kit.emit(pos, {
			tex = "spark", n = math.clamp(math.floor(r * 2.2), 6, 16), life = { 0.12, 0.2 }, size = { r * 0.55, r * 0.3, 0 }, color = { hot, color }, bright = 2.6, le = 0.6,
			speed = { r * 8, r * 15 }, spread = 180, drag = 7, orient = "VelocityParallel", rot = { 0, 0 }, squash = { 2.6, 1 },
		})
	end
	if r >= 3 and e ~= "earth" and e ~= "blood" and e ~= "water" and e ~= "poison" then
		for i = 1, if r >= 6 then 3 else 2 do
			local off = rng:NextUnitVector() * r * rng:NextNumber(0.45, 0.8)
			off = V3(off.X, math.abs(off.Y) * 0.6, off.Z)
			Kit.emit(pos + off, { tex = "burst_star", n = 1, life = 0.14, size = { r * 0.4, r * 0.8 }, color = hot, bright = 2.4, le = 0.5, z = 0.4, delay = 0.05 + i * 0.045 })
		end
	end
end

function Fx.explosion(pos: Vector3, r: number, color: Color3, dur: number, el: string?)
	local lod = Kit.lod(pos)
	if lod == 0 then
		return
	end
	r = math.max(r, 0.6)
	dur = math.clamp(dur, 0.2, 1.2)
	local e = Fx.element(color, el)
	local g = if r >= 1.5 then Kit.ground(pos, r + 3) else nil
	local near = g ~= nil and (pos.Y - g.Y) < r * 0.9 + 1.5
	if g and near then
		-- 바닥에 붙은 폭발: 중심을 반지름만큼 띄우고 그림을 카메라 쪽으로 당긴다
		-- (카메라를 보는 그림은 아래 절반이 바닥에 묻혀 반듯한 직선으로 잘려 보인다 — 12-11 시험에서 확인)
		pos = V3(pos.X, math.max(pos.Y, g.Y + r * 0.75), pos.Z)
		Kit.ZBIAS = math.min(r * 1.2, 5)
	end
	local fn = explode[e] or explode.none
	fn(pos, r, color, dur, g, near, lod)
	garnish(pos, r, color, e, lod)
	Kit.ZBIAS = 0
	if e ~= "lightning" and e ~= "holy" and e ~= "blood" and e ~= "dark" and r >= 1.5 then
		Kit.flash(pos, color, r * 3.5, 0.1)
	end
	-- 큰 폭발이 바닥 가까이면 바닥 충격(대지는 이미 했음)
	if g and near and r >= 3.5 and e ~= "earth" and e ~= "poison" and e ~= "blood" and e ~= "water" then
		groundHit(g, r, color, lod, { crack = e ~= "ice" and e ~= "holy" })
	end
end

---------------------------------------------------------------- 바닥 충격파(nova)
function Fx.nova(pos: Vector3, r: number, color: Color3, dur: number, el: string?)
	local lod = Kit.lod(pos)
	if lod == 0 then
		return
	end
	local e = Fx.element(color, el)
	local g = Kit.ground(pos + V3(0, 2, 0), 9) or (pos - V3(0, 1.8, 0))
	dur = math.clamp(dur, 0.25, 0.9)
	local hot = Kit.hot(color, 0.55)
	Kit.floor("shock", g, r * 2.45, hot, { life = math.clamp(dur, 0.3, 0.55), flip = true, from = 0.4, grow = 1.05, bright = 1.7, t0 = 0.05, z = 2 })
	ringMesh(g, r, color, math.clamp(dur * 0.9, 0.25, 0.5))
	if r >= 5 then
		Kit.after(0.07, function()
			ringMesh(g, r * 0.7, color, 0.3, "ring_wave_b")
		end)
	end
	Kit.flash(g + V3(0, 1, 0), color, r * 2.5, 0.08, 2)
	if e == "fire" then
		Kit.emit(CFrame.new(g + V3(0, 0.3, 0)), {
			tex = "flame", n = math.clamp(math.floor(r * 1.6), 5, 14), box = V3(r * 1.7, 0.2, r * 1.7), life = { 0.4, 0.75 }, size = { r * 0.3, r * 0.42, r * 0.12 },
			color = color, bright = 2.4, le = 0.3, speed = { 1.5, 4 }, spread = 10, rot = { -8, 8 }, fps = 26, delay = 0.08,
		})
		Kit.floor("blot", g, r * 1.9, BLACK, { life = 3, fadeOut = 1.4, t0 = 0.4, li = 1 })
	elseif e == "ice" then
		Kit.floor("frost", g, r * 2.3, Kit.hot(color, 0.35), { life = 2.4, fadeIn = 0.08, fadeOut = 1, from = 0.4, grow = 1, bright = 1.5, t0 = 0.1, z = 1 })
		local n = math.clamp(math.floor(r * 1.2), 5, 10)
		for i = 1, n do
			local a = i / n * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
			local at = g + V3(math.cos(a), 0, math.sin(a)) * r * rng:NextNumber(0.75, 0.95)
			local k = math.clamp(r / 7, 0.4, 1.4) * rng:NextNumber(0.7, 1.2)
			Kit.rise(SETS.shard[rng:NextInteger(1, 2)], at, CFrame.Angles(0, -a + math.pi / 2, 0) * CFrame.Angles(math.rad(rng:NextNumber(15, 35)), 0, 0), k, k * 1.2, WHITE, { up = 0.08, hold = 0.5, down = 0.3, delay = 0.1, color2 = color })
		end
	elseif e == "lightning" then
		for _ = 1, math.clamp(math.floor(r * 0.8), 4, 8) do
			local a = rng:NextNumber(0, math.pi * 2)
			Kit.bolt(g + V3(0, 0.3, 0), g + V3(math.cos(a), 0, math.sin(a)) * r * rng:NextNumber(0.7, 1.05) + V3(0, 0.3, 0), color, 0.13, r * 0.12, 0.16, 2)
		end
	elseif e == "holy" then
		Kit.floor("ring", g, r * 2.4, hot, { life = 0.45, from = 0.2, grow = 1.05, fadeOut = 0.3, bright = 2.2, z = 3 })
		Kit.emit(g + V3(0, 0.4, 0), { tex = "twinkle", n = math.clamp(math.floor(r * 2), 6, 16), box = V3(r * 1.6, 0.3, r * 1.6), life = { 0.6, 1.1 }, size = { 0, 0.5, 0 }, color = hot, bright = 2.4, le = 0.9, speed = { 2, 5 }, spread = 10 })
	elseif e == "dark" then
		Kit.floor("swirl", g, r * 2.2, Kit.dark(color, 0.75), { life = 0.6, fadeOut = 0.35, spin = 260, from = 0.4, grow = 1.05, bright = 1.4, z = 1 })
	elseif e == "arcane" then
		Kit.floor("circle_rune", g, r * 2.1, Kit.hot(color, 0.3), { life = 0.6, fadeOut = 0.3, spin = 140, from = 0.6, grow = 1.02, bright = 1.9, z = 1 })
	elseif e == "poison" then
		Kit.floor("blot", g, r * 2.0, Kit.dark(color, 0.55), { life = 3, fadeIn = 0.1, fadeOut = 1.3, t0 = 0.3, from = 0.5, grow = 1 })
		Kit.emit(g + V3(0, 0.3, 0), { tex = "bubble", n = math.clamp(math.floor(r * 2), 5, 14), box = V3(r * 1.6, 0.2, r * 1.6), life = { 0.6, 1.2 }, size = { 0.2, 0.5, 0.6, 0 }, color = Kit.hot(color, 0.3), bright = 1.5, speed = { 1, 3 }, spread = 15, rot = { 0, 0 } })
	elseif e == "water" then
		Kit.floor("ring", g, r * 2.5, Kit.hot(color, 0.6), { life = 0.7, from = 0.2, grow = 1.1, fadeOut = 0.4, bright = 1.4, t0 = 0.2, z = 3 })
		Kit.sparks(g + V3(0, 0.4, 0), Kit.hot(color, 0.6), math.clamp(math.floor(r * 2), 6, 16), r * 5, { acc = V3(0, -50, 0), drag = 1, spread = { 60, 60 }, life = { 0.3, 0.6 }, bright = 1.5 })
	elseif e == "earth" and r >= 3 then
		Kit.floor("crack", g, r * 2.0, BLACK, { life = 3, fadeOut = 1.3, t0 = 0.15, li = 1 })
	end
	if lod >= 2 and r >= 2 then -- 12-11 3차: 고리가 지나간 자리에 옅은 빛 고리가 잠깐 남고, 둘레에서 잔불이 떠오른다
		Kit.floor("ring", g, r * 2.3, color, { life = 0.6, fadeOut = 0.45, bright = 1.3, t0 = 0.55, z = 1 })
		if e ~= "earth" and e ~= "blood" then
			Kit.emit(g + V3(0, 0.4, 0), {
				tex = EMBER[e] or "glow", n = math.clamp(math.floor(r * 2), 6, 18), shape = "Cylinder", style = "Surface", box = V3(r * 1.8, 0.3, r * 1.8),
				life = { 0.5, 1.1 }, size = if EMBER[e] == "twinkle" then { 0, 0.5, 0 } elseif EMBER[e] then { 0.2, 0.4, 0 } else { 0.3, 0.2, 0 }, color = { hot, color },
				bright = if EMBER[e] == "bubble" then 1.5 else 2.6, le = if EMBER[e] == "bubble" then 0.2 else 1, speed = { 1.5, 5 }, spread = 25, drag = 1.6, delay = 0.12,
			})
		end
	end
	if lod >= 2 and r >= 3 and e ~= "ice" and e ~= "water" then
		Kit.dustRing(g, r * 0.9, if e == "earth" then color:Lerp(DUST, 0.5) else DUST, nil, { life = 0.6 })
	end
	if lod >= 2 and r >= 6 and (e == "earth" or e == "none") then
		Kit.rocks(g, r * 0.8, 4, ROCK)
	end
end

---------------------------------------------------------------- 광선 · 벽
-- 불벽처럼 세로로 선 벽: 선을 따라 hold 동안 타오른다
function Fx.wall(a: Vector3, b: Vector3, w: number, h: number, color: Color3, hold: number, dur: number, el: string?)
	local d = b - a
	local len = d.Magnitude
	local mid = (a + b) / 2
	local g = Kit.ground(mid + V3(0, 2, 0), h + 6) or (mid - V3(0, h / 2, 0))
	local base = V3(mid.X, g.Y + 0.2, mid.Z)
	local cf = CFrame.lookAt(base, base + V3(d.X, 0, d.Z).Unit)
	local e = Fx.element(color, el)
	Kit.emit(cf, {
		tex = "flame", rate = math.clamp(len * 2.2, 8, 60), dur = hold, box = V3(w, 0.2, len), life = { 0.5, 0.9 },
		size = { h * 0.45, h * 0.62, h * 0.2 }, color = color, bright = 2.3, le = 0.3, speed = { h * 0.5, h * 1.1 }, spread = 6, rot = { -8, 8 }, fps = 24,
	})
	if e == "fire" or e == "none" then
		Kit.emit(cf, {
			tex = "glow", rate = math.clamp(len * 1.2, 4, 30), dur = hold, box = V3(w, 0.2, len), life = { 0.8, 1.5 }, size = { 0.28, 0.18, 0 },
			color = { Kit.hot(color, 0.5), color }, bright = 3.5, le = 1, speed = { h * 0.6, h * 1.6 }, spread = 25, drag = 1.5,
		})
	end
	local l = Kit.flash(base + V3(0, h * 0.5, 0), color, math.clamp(len, 10, 30), hold + dur, 1.6)
	Kit.tween(l, dur, { Brightness = 0 }, nil, nil, hold)
end

function Fx.beam(a: Vector3, b: Vector3, w: number, h: number, color: Color3, hold: number, dur: number, el: string?)
	local d = b - a
	local len = d.Magnitude
	if len < 0.05 or Kit.lod((a + b) / 2) == 0 then
		return
	end
	if h > w * 1.8 and hold >= 0.5 then
		return Fx.wall(a, b, w, h, color, hold, dur, el)
	end
	local e = Fx.element(color, el)
	local W = math.max(w, h)
	local hot = Kit.hot(color, 0.85)
	local sky = d.Unit.Y < -0.9 and len > 20 -- 하늘에서 내리꽂는 기둥
	if sky and len > 70 then
		a = b - d.Unit * 70
		len = 70
		d = b - a
	end
	local lod = Kit.lod((a + b) / 2)
	local shoot = if e == "lightning" then 0 elseif sky then 0.07 else math.clamp(len / 400, 0.03, 0.07) -- 끝까지 뻗는 데 걸리는 시간
	if e == "lightning" then
		Kit.bolt(a, b, color, math.clamp(W * 0.5, 0.12, 0.7), math.clamp(len * 0.07, 0.4, 2.4), math.max(hold, 0.06) + dur * 0.6, if hold > 0.3 then 6 else 3)
		Kit.flash(b, Kit.hot(color, 0.5), 12, 0.08, 3)
	else
		-- 12-11 3차(사용자: 「광선이 어색하다」): 끝이 네모나게 잘린 고른 띠 → 양 끝이 뾰족한 3톤 몸통 + 바깥 빛 번짐 + 끝이 풀리는 물결,
		--   그리고 쏘는 순간 굵게 뻗어 나갔다가 제 굵기로 줄어든다(처음부터 그 자리에 「놓여 있는」 느낌이 어색함의 큰 몫이었다)
		local p, a0, a1 = beamPair(a, b)
		local OW = W * (1.2 + 1.6 / (1 + W)) -- 가는 광선은 넉넉히, 굵은 기둥은 덜 부풀림
		local CW = OW * 0.85
		local GW = OW * 2.2
		local glow = ribbon(p, a0, a1, GW, color, "beam_glow", { stretch = true, bright = 1, le = 0.9, z = -0.2, transp = 0.3 })
		local outer = ribbon(p, a0, a1, OW, color, "beam_energy", {
			bright = 1.3, le = 0.5, speed = if sky then 4 else 3, segments = 12, transp = { { 0, 1 }, { 0.1, 0.1 }, { 0.82, 0.1 }, { 1, 1 } },
		})
		local core = ribbon(p, a1, a0, CW, color, "beam_cap", { stretch = true, bright = 2.2, le = 0.35, z = 0.1 })
		local layers = { { glow, GW }, { outer, OW }, { core, CW } }
		local life = hold + dur
		a1.WorldPosition = a + d * 0.12
		local lastK = -1
		Kit.run(shoot + life, function(_, t)
			local k = 1
			if t < shoot then
				a1.WorldPosition = a + d * (0.12 + 0.88 * (t / shoot))
				k = 1.55
			else
				a1.WorldPosition = b
				local tt = t - shoot
				if tt < 0.07 then
					k = 1.55 - 0.55 * (tt / 0.07)
				elseif tt > hold then
					k = math.max(0, 1 - (tt - hold) / math.max(dur, 0.01)) ^ 1.6
				end
			end
			if k ~= lastK then -- (서 있는 동안은 굵기를 건드리지 않는다: 매 프레임 바꾸면 흐릿해짐)
				lastK = k
				for _, L in layers do
					L[1].Width0, L[1].Width1 = L[2] * k, L[2] * k
				end
			end
		end, function()
			p:Destroy()
		end)
		local l = Kit.flash((a + b) / 2, color, math.clamp(len * 0.5, 6, 22), life, if hold > 0 then 1.3 else 2)
		Kit.tween(l, dur, { Brightness = 0 }, nil, nil, hold)
		-- 줄기를 따라 흩어지는 빛 알갱이
		if lod == 2 and len > 4 then
			local mcf = CFrame.lookAt((a + b) / 2, b)
			local spec = {
				tex = "glow", box = V3(OW * 0.6, OW * 0.6, len * 0.9), life = { 0.25, 0.5 }, size = { 0.34, 0.2, 0 }, color = { hot, color },
				bright = 3, le = 1, speed = { 1, 4 }, spread = 180, drag = 2, delay = shoot,
			}
			if hold > 0.4 then
				spec.rate, spec.dur = math.clamp(len * 1.2, 8, 40), hold
			else
				spec.n = math.clamp(math.floor(len * 0.5), 4, 22)
			end
			Kit.emit(mcf, spec)
		end
		-- 쏘는 쪽: 줄기를 감싼 고리가 퍼진다(굵은 광선은 한 겹 더)
		if not sky and W >= 0.35 then
			local perp = CFrame.lookAt(a, b) * CFrame.Angles(math.rad(-90), 0, 0)
			Kit.plane("ring", perp * CFrame.new(0, math.min(1, len * 0.1), 0), OW * 3.4, hot, { life = 0.18, from = 0.25, grow = 1, fadeOut = 0.1, bright = 2, double = true })
			if W >= 0.8 then
				Kit.after(0.05, function()
					Kit.plane("ring", perp * CFrame.new(0, math.min(3.5, len * 0.3), 0), OW * 2.4, color, { life = 0.2, from = 0.3, grow = 1, fadeOut = 0.12, bright = 1.6, double = true })
				end)
			end
		end
	end
	Kit.after(shoot, function()
		-- 닿은 끝: 가시 별 + 불티(오래 쏘는 광선은 계속 튄다)
		local s = math.clamp(W * 3.2, 1.2, 9)
		Kit.emit(b, { tex = "burst_star", n = 1, life = 0.18, size = { s * 1.2, s * 1.9 }, color = hot, bright = 3, le = 0.5, z = 0.5 })
		Kit.emit(b, { tex = "glow", n = 1, life = 0.22, size = { s * 1.6, s * 2.6 }, color = color, bright = 1.8, le = 1, transp = { 0.25, 1 }, z = 0.3 })
		Kit.sparks(b, color, math.clamp(math.floor(W * 8), 4, 14), s * 5)
		if hold > 0.4 then
			Kit.emit(b, {
				tex = "spark", rate = 26, dur = hold, life = { 0.2, 0.4 }, size = { 0.8, 0.4, 0 }, color = { hot, color }, bright = 2.5, le = 0.6,
				speed = { s * 2.5, s * 5 }, drag = 4, acc = V3(0, -18, 0), orient = "VelocityParallel", rot = { 0, 0 },
			})
		end
		if sky then
			local g = Kit.ground(b + V3(0, 2, 0), 8)
			if g then
				Kit.floor("shock", g, W * 4.5, Kit.hot(color, 0.5), { life = 0.35, flip = true, from = 0.4, grow = 1.1, bright = 1.8, z = 2 })
				if hold > 0.5 then
					Kit.floor("ring", g, W * 3.2, color, { life = hold, fadeIn = 0.1, fadeOut = 0.3, spin = 0, bright = 2, t0 = 0.2, z = 1 })
				end
			end
		end
	end)
	if not sky and W >= 0.4 and hold < 0.4 then -- 쏘는 쪽 섬광
		Kit.board("flare", a, math.clamp(W * 3.2, 1.2, 9) * 1.6, hot, { life = 0.1, fadeOut = 0.06, bright = 2.5, double = true })
	end
end

---------------------------------------------------------------- 바닥 예고 · 장판
-- 12-18 밤 사용자 「공격 예고도 한 겹이면 장난감 — 제대로」: 예고 셋(원·부채꼴·띠)에 같은 겹을 얹는다(VFX_GUIDE ★ 예고 겹)
--   그늘(바닥에서 떼어 읽히게) · 안쪽 번짐 · 또렷한 테두리 두 줄(가는 선) · 바깥 점선 고리(돎) · 차오르는 번짐(남은 시간)
--   · 테두리에서 솟는 겹 빛줄기 + 빛 가루 · 치기 직전 조여 드는 고리 · 치는 순간 테두리 반짝
local function teleP(color: Color3)
	return { hot = Kit.hot(color, 0.6), main = color, deep = Kit.dark(color, 0.7), dark = Kit.dark(color, 0.12) }
end
-- 두 점을 잇는 빛 선(번짐 + 또렷한 심지 두 겹) — life 초 동안, 끝 dur 초에 사라짐
local function teleEdge(a: Vector3, b: Vector3, P, w: number, life: number, fadeOut: number)
	local terrain = Workspace.Terrain
	local a0 = Instance.new("Attachment")
	local a1 = Instance.new("Attachment")
	a0.WorldPosition = a
	a1.WorldPosition = b
	a0.Parent = terrain
	a1.Parent = terrain
	local soft = Assets.tex.beam_soft and Assets.tex.beam_soft.id or ""
	local beams = {}
	for i, L in { { tex = soft, w = w * 3, c = P.main, t = 0.55, le = 0.5 }, { tex = "", w = w * 0.6, c = P.hot, t = 0.05, le = 0.6 } } do
		local bm = Instance.new("Beam")
		bm.Attachment0, bm.Attachment1 = a0, a1
		bm.Texture = L.tex
		bm.Width0, bm.Width1 = L.w, L.w
		bm.FaceCamera = false
		bm.Segments = 1
		bm.Color = ColorSequence.new(Kit.tone(L.c))
		bm.Transparency = NumberSequence.new(1)
		bm.LightEmission = L.le
		bm.LightInfluence = 0
		bm.Brightness = 2.2
		-- 바닥에 눕힘: 너비는 SecondaryAxis 쪽(옆으로 눕힌 수평 방향)
		local fwd = (b - a).Unit
		local sideAx = fwd:Cross(Vector3.yAxis)
		if sideAx.Magnitude < 0.01 then
			sideAx = Vector3.xAxis
		end
		a0.Axis, a0.SecondaryAxis = fwd, sideAx.Unit
		a1.Axis, a1.SecondaryAxis = fwd, sideAx.Unit
		bm.Parent = a0
		beams[i] = { bm = bm, t = L.t }
	end
	Kit.run(life, function(_, t)
		local k = math.min(1, t / 0.12)
		if t > life - fadeOut then
			k = math.max(0, (life - t) / fadeOut)
		end
		for _, x in beams do
			x.bm.Transparency = NumberSequence.new(1 - (1 - x.t) * k)
		end
	end, function()
		a0:Destroy()
		a1:Destroy()
	end)
end
Fx.teleP = teleP

function Fx.zone(pos: Vector3, r: number, color: Color3, hold: number, dur: number, el: string?)
	local lod = Kit.lod(pos)
	if lod == 0 then
		return
	end
	local e = Fx.element(color, el)
	local g = Kit.ground(pos + V3(0, 2, 0), 9) or (pos - V3(0, 2.2, 0))
	local life = hold + dur
	local D = r * 2 / 0.955
	do -- 12-18 밤 예고 겹(위 설명)
		local P = teleP(color)
		local RR = r * 2
		Kit.floor("glow", g, RR * 1.25, P.dark, { life = life, fadeIn = 0.12, fadeOut = dur, t0 = 0.28, li = 0.6, z = 0.2 })
		Kit.floor("glow", g, RR * 0.9, P.main, { life = life, fadeIn = 0.12, fadeOut = dur, t0 = 0.72, bright = 1.6, z = 0.4 })
		Kit.floor("ig_ring", g, RR, P.hot, { life = life, fadeIn = 0.08, fadeOut = dur, t0 = 0.05, bright = 3, z = 5 })
		Kit.floor("ig_ring", g, RR * 0.93, P.main, { life = life, fadeIn = 0.1, fadeOut = dur, t0 = 0.5, bright = 2, z = 4.8 })
		Kit.floor("rc_ring_05", g, RR * 1.12, P.main, { life = life, fadeIn = 0.15, fadeOut = dur, t0 = 0.55, bright = 1.8, spin = 24, z = 4.4 })
		if hold >= 0.3 then
			Kit.floor("glow", g, RR * 0.95, P.main, { life = hold + 0.05, from = 0.05, grow = 1, ease = "lin", t0 = 0.55, bright = 1.8, z = 0.6 })
			Kit.after(math.max(0, hold - 0.14), function() -- 치기 직전 조여 드는 고리
				Kit.floor("ig_ring", g, RR, P.hot, { life = 0.14, from = 1.3, grow = 1, fadeIn = 0.03, bright = 3, t0 = 0.05, z = 6 })
			end)
		end
		if lod >= 2 and hold >= 0.3 then
			Kit.emit(CFrame.new(g + V3(0, 0.15, 0)), { tex = "svd_dot", rate = math.clamp(r * 7, 10, 60), dur = hold, shape = "Cylinder", style = "Surface", box = V3(RR, 0.1, RR), life = { 0.5, 0.8 }, size = { 0.12, 0.09, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3.2, speed = { 0.2, 0.5 }, acc = V3(0, 3.5, 0), transp = { 0.1, 0.7, 0.1, 0.6, 0.2, 1 }, z = 2 })
			if St.on() then
				St.stream(math.clamp(r * 2.6, 4, 22), hold, function()
					return St.rim(g + V3(0, 0.15, 0), r), V3(0, St.rand(2, 4), 0)
				end, { P = P, w = 0.11, len = 1.0, life = { 0.3, 0.5 }, acc = V3(0, 8, 0), dots = 10 })
			end
			Kit.after(hold, function()
				Detail.glints(g + V3(0, 0.5, 0), P, math.clamp(math.floor(r), 3, 8), r * 0.9, { dur = 0.15, size = 0.9 })
			end)
		end
	end
	-- 테두리·눈금(천천히 돈다)
	Kit.floor("circle_warn", g, D, color, { life = life, fadeIn = 0.12, fadeOut = dur, spin = 14, bright = 1.7, t0 = 0.1, z = 2, canvas = 512 })
	-- 안에서 바깥으로 차오르는 고리 = 남은 시간
	if hold >= 0.4 then
		Kit.floor("ring", g, r * 2 / 0.86, Kit.hot(color, 0.5), { life = hold, from = 0.04, grow = 1, ease = "lin", bright = 2.2, t0 = 0.15, z = 3 })
		Kit.after(hold, function() -- 다 차는 순간 한 번 번쩍
			Kit.floor("circle_warn", g, D, Kit.hot(color, 0.7), { life = 0.16, fadeOut = 0.14, bright = 3, z = 4, canvas = 512 })
		end)
	end
	if e == "arcane" or e == "dark" or e == "holy" or (r >= 6 and hold >= 2) then
		Kit.floor("circle_rune", g, r * 1.9, color, { life = life, fadeIn = 0.25, fadeOut = dur, spin = -24, bright = 1.3, t0 = 0.4, z = 1 })
	end
	if lod < 2 or hold < 0.6 then
		return
	end
	local area = V3(r * 1.5, 0.2, r * 1.5)
	local at = g + V3(0, 0.3, 0)
	if e == "fire" then
		Kit.emit(at, { tex = "glow", rate = math.clamp(r * 3, 6, 30), dur = hold, box = area, life = { 0.7, 1.3 }, size = { 0.26, 0.16, 0 }, color = { Kit.hot(color, 0.5), color }, bright = 3.5, le = 1, speed = { 2, 5 }, spread = 14, drag = 1 })
	elseif e == "ice" then
		Kit.floor("frost", g, r * 2.1, Kit.hot(color, 0.3), { life = life, fadeIn = hold * 0.8, fadeOut = dur, bright = 1.3, t0 = 0.35, z = 0 })
	elseif e == "poison" then
		Kit.emit(at, { tex = "bubble", rate = math.clamp(r * 2, 4, 18), dur = hold, box = area, life = { 0.6, 1.1 }, size = { 0.2, 0.45, 0.55, 0 }, color = Kit.hot(color, 0.3), bright = 1.5, speed = { 1, 2.5 }, spread = 12, rot = { 0, 0 } })
	elseif e == "lightning" then
		local n = math.floor(hold / 0.28)
		for i = 1, n do
			Kit.after(i * 0.28, function()
				local a1, a2 = rng:NextNumber(0, math.pi * 2), rng:NextNumber(0, math.pi * 2)
				Kit.bolt(g + V3(math.cos(a1), 0, math.sin(a1)) * r * 0.8 + V3(0, 0.3, 0), g + V3(math.cos(a2), 0, math.sin(a2)) * r * 0.8 + V3(0, 0.3, 0), color, 0.1, r * 0.12, 0.1, 2)
			end)
		end
	elseif e == "dark" then
		Kit.floor("swirl", g, r * 1.5, Kit.dark(color, 0.6), { life = life, fadeIn = 0.3, fadeOut = dur, spin = 70, bright = 1.2, t0 = 0.45, z = 0 })
	elseif e == "holy" then
		Kit.emit(at, { tex = "twinkle", rate = math.clamp(r * 2, 4, 16), dur = hold, box = area, life = { 0.6, 1.1 }, size = { 0, 0.45, 0 }, color = Kit.hot(color, 0.4), bright = 2.4, le = 0.9, speed = { 1.5, 4 }, spread = 8 })
	end
end

---------------------------------------------------------------- 부채꼴 · 직선 예고 (보스 범위 공격)
local function flatDir(dir: Vector3): Vector3
	local f = V3(dir.X, 0, dir.Z)
	return if f.Magnitude > 0.01 then f.Unit else V3(0, 0, -1)
end

-- 부채꼴 예고: pos = 꼭짓점, dir = 가운데 방향, r = 길이(칸), deg = 벌어진 각(60 · 90 · 120 중 가까운 그림)
function Fx.cone(pos: Vector3, dir: Vector3, r: number, deg: number, color: Color3, hold: number, dur: number, soft: boolean?)
	if Kit.lod(pos) == 0 then
		return
	end
	-- 12-18 soft = 일반 몬스터의 짧은 평타(0.6초 안): 옅게 — 화면이 빨간 부채로 뒤덮이지 않게
	local B = if soft then 0.55 else 1
	local g = Kit.ground(pos + V3(0, 2, 0), 9) or (pos - V3(0, 2.2, 0))
	local name = if deg <= 75 then "sector_60" elseif deg <= 105 then "sector_90" else "sector_120"
	local f = flatDir(dir)
	local yawDeg = math.deg(math.atan2(f.X, f.Z)) -- 그림 위쪽(= 판의 +Z)이 가운데 방향을 보게
	local D = r * 2 / 0.955
	Kit.floor(name, g, D, color, { life = hold + dur, fadeIn = 0.12, fadeOut = dur, bright = 1.7 * B, t0 = if soft then 0.45 else 0.1, z = 2, yaw = yawDeg, canvas = 512 })
	if hold >= 0.4 then -- 꼭짓점에서 바깥으로 차오르는 부채 = 남은 시간
		Kit.floor(name, g, D, Kit.hot(color, 0.5), { life = hold, from = 0.04, grow = 1, ease = "lin", bright = 1.5 * B, t0 = if soft then 0.7 else 0.5, z = 3, yaw = yawDeg, canvas = 512 })
		Kit.after(hold, function()
			Kit.floor(name, g, D, Kit.hot(color, 0.7), { life = 0.16, fadeOut = 0.14, bright = 3 * B, z = 4, yaw = yawDeg, canvas = 512 })
		end)
	end
	do -- 12-18 밤 예고 겹: 그늘 · 또렷한 양옆 선(번짐 + 심지) · 호를 따라 솟는 겹 줄기 · 치는 순간 호 반짝
		local P = teleP(color)
		local f3 = flatDir(dir)
		local right = f3:Cross(Vector3.yAxis)
		local half = math.rad(deg / 2)
		local life = hold + dur
		Kit.floor(name, g, D * 1.04, P.dark, { life = life, fadeIn = 0.12, fadeOut = dur, t0 = if soft then 0.6 else 0.3, li = 0.6, z = 1, yaw = yawDeg, canvas = 512 })
		local lift = V3(0, 0.12, 0)
		for _, sg in { -1, 1 } do
			local edge = (f3 * math.cos(half) + right * math.sin(half) * sg).Unit
			teleEdge(g + lift, g + lift + edge * r, P, if soft then 0.1 else 0.16, life, dur)
		end
		if not soft and hold >= 0.4 and St.on() and Kit.lod(pos) >= 2 then
			St.stream(math.clamp(r * 2, 4, 18), hold, function()
				local a = St.rand(-half, half)
				local d2 = (f3 * math.cos(a) + right * math.sin(a)).Unit
				return g + lift + d2 * r * St.rand(0.92, 1.0), V3(0, St.rand(2, 4), 0)
			end, { P = P, w = 0.1, len = 0.9, life = { 0.3, 0.5 }, acc = V3(0, 8, 0), dots = 10 })
			Kit.after(hold, function()
				Detail.glints(g + V3(0, 0.5, 0) + f3 * r * 0.8, P, 4, r * 0.4, { dur = 0.15, size = 0.9 })
			end)
		end
	end
	if not soft and hold >= 0.6 and Kit.lod(pos) >= 2 then -- 12-18 큰 공격: 테두리를 따라 일어나는 불티 + 꼭짓점 먼지(여러 겹)
		local f2 = flatDir(dir)
		local right = f2:Cross(Vector3.yAxis)
		local half = math.rad(deg / 2)
		Kit.emit(g + V3(0, 0.3, 0) + f2 * r * 0.55, { tex = "spark", rate = math.clamp(r * 2, 6, 24), dur = hold, box = V3(r * 0.9, 0.2, r * 0.9), life = { 0.3, 0.5 }, size = { 0.18, 0 }, color = { Kit.hot(color, 0.5), color }, bright = 2.4, le = 1, speed = { 2, 4 }, spread = 10, orient = "VelocityParallel", squash = { 1.6, 1 } })
		for _, sg in { -1, 1 } do
			local edge = (f2 * math.cos(half) + right * math.sin(half) * sg).Unit
			local mid = g + V3(0, 0.25, 0) + edge * r * 0.5
			Kit.emit(CFrame.lookAt(mid, mid + edge), { tex = "svd_dot", rate = math.clamp(r * 2.5, 6, 30), dur = hold, box = V3(0.3, 0.1, r * 0.95), life = { 0.35, 0.55 }, size = { 0.2, 0 }, color = Kit.hot(color, 0.4), bright = 2.4, le = 1, speed = { 0.5, 1.5 }, spread = 20 })
		end
	end
end

-- 직선 예고: a → b 로 너비 w 의 띠. 시작에서 끝으로 차오른다.
function Fx.lane(a: Vector3, b: Vector3, w: number, color: Color3, hold: number, dur: number)
	local d = b - a
	local f = V3(d.X, 0, d.Z)
	local len = f.Magnitude
	local mid = (a + b) / 2
	if len < 0.5 or Kit.lod(mid) == 0 then
		return
	end
	local g = Kit.ground(mid + V3(0, 2, 0), 9) or (mid - V3(0, 2.2, 0))
	local at = V3(mid.X, g.Y + 0.1, mid.Z)
	local PPS = 24
	-- 윗면 그림의 위쪽은 부품의 −X → 부품의 −X 가 진행 방향을 보게 돌리고, 길이는 X 축으로
	local p = Kit.part({ Transparency = 1, Size = V3(len, 0.05, w), CFrame = CFrame.lookAt(at, at + f.Unit) * CFrame.Angles(0, math.rad(-90), 0) })
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = PPS
	sg.LightInfluence = 0
	sg.Brightness = Kit.gain(color, 1.7)
	sg.Parent = p
	local frame = Instance.new("Frame")
	frame.Position = UDim2.fromOffset(4, 4)
	frame.Size = UDim2.new(1, -8, 1, -8)
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Parent = sg
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = 3
	stroke.Transparency = 1
	stroke.Parent = frame
	local arrows = Instance.new("ImageLabel") -- 진행 방향 꺾쇠가 줄지어
	arrows.BackgroundTransparency = 1
	arrows.Size = UDim2.fromScale(1, 1)
	arrows.Image = Assets.tex.chevron.id
	arrows.ImageColor3 = color
	arrows.ImageTransparency = 1
	arrows.ScaleType = Enum.ScaleType.Tile
	arrows.TileSize = UDim2.new(1, 0, 0, math.max(24, w * PPS))
	arrows.Parent = frame
	local fill = Instance.new("Frame") -- 시작(그림 아래쪽)에서 끝으로 차오름
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.Size = UDim2.fromScale(1, 0)
	fill.BackgroundColor3 = Kit.hot(color, 0.5)
	fill.BackgroundTransparency = 0.62
	fill.BorderSizePixel = 0
	fill.Parent = frame
	local life = hold + dur
	do -- 12-18 밤 예고 겹: 그늘 띠 · 양옆 또렷한 선 · 끝 자리 고리 · 진행 방향으로 달리는 겹 줄기(돌진 방향이 읽히게)
		local P = teleP(color)
		local fu = f.Unit
		local side = fu:Cross(Vector3.yAxis)
		local a2 = V3(a.X, g.Y + 0.12, a.Z)
		local b2 = V3(b.X, g.Y + 0.12, b.Z)
		local dark = Kit.part({ Transparency = 1, Size = V3(len, 0.05, w * 1.2), CFrame = CFrame.lookAt(at - V3(0, 0.03, 0), at - V3(0, 0.03, 0) + fu) * CFrame.Angles(0, math.rad(-90), 0) })
		local dg = Instance.new("SurfaceGui")
		dg.Face = Enum.NormalId.Top
		dg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		dg.PixelsPerStud = 8
		dg.LightInfluence = 0.6
		dg.Parent = dark
		local df = Instance.new("Frame")
		df.Size = UDim2.fromScale(1, 1)
		df.BackgroundColor3 = P.dark
		df.BackgroundTransparency = 1
		df.BorderSizePixel = 0
		df.Parent = dg
		local grad = Instance.new("UIGradient") -- 가장자리로 갈수록 옅게
		grad.Rotation = 90
		grad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.4), NumberSequenceKeypoint.new(0.75, 0.4), NumberSequenceKeypoint.new(1, 1) })
		grad.Parent = df
		Kit.run(life, function(_, t)
			local k = math.min(1, t / 0.12)
			if t > hold then
				k = math.max(0, 1 - (t - hold) / math.max(dur, 0.01))
			end
			df.BackgroundTransparency = 1 - 0.72 * k
		end, function()
			dark:Destroy()
		end)
		for _, sg in { -1, 1 } do
			teleEdge(a2 + side * w * 0.5 * sg, b2 + side * w * 0.5 * sg, P, 0.15, life, dur)
		end
		Kit.floor("ig_ring", b2, w * 1.3, P.hot, { life = life, fadeIn = 0.1, fadeOut = dur, t0 = 0.25, bright = 2.4, z = 5 })
		Kit.floor("glow", b2, w * 1.6, P.main, { life = life, fadeIn = 0.1, fadeOut = dur, t0 = 0.7, bright = 1.6, z = 1 })
		if St.on() and Kit.lod(mid) >= 2 and hold >= 0.25 then
			St.stream(math.clamp(len * 0.9, 6, 26), hold, function()
				return a2 + side * St.rand(-w * 0.4, w * 0.4) + V3(0, 0.2, 0), fu * St.rand(len * 2.2, len * 3)
			end, { P = P, w = 0.1, lenT = 0.06, minLen = 0.8, maxLen = 2.6, life = { 0.3, 0.42 }, dots = 8 })
		end
	end
	Kit.run(life, function(alpha, t)
		local show = math.min(1, t / 0.12)
		local k = 1
		if t > hold then
			k = math.max(0, 1 - (t - hold) / math.max(dur, 0.01))
			sg.Brightness = Kit.gain(color, 1.7) * (1 + 1.2 * k)
		end
		local vis = show * k
		frame.BackgroundTransparency = 1 - 0.3 * vis -- 12-18 2차: 밝은 바닥에서 돌진 줄이 안 읽혀 진하게
		stroke.Transparency = 1 - vis
		arrows.ImageTransparency = 1 - 0.7 * vis
		fill.BackgroundTransparency = 1 - 0.38 * vis
		fill.Size = UDim2.fromScale(1, math.min(1, t / math.max(hold, 0.01)))
	end, function()
		p:Destroy()
	end)
end

---------------------------------------------------------------- 날아가는 탄
-- a → b 를 speed(칸/초)로 날아가 닿으면 r 크기로 터진다. 속성(el)에 따라 몸통·꼬리가 달라진다.
-- onHit 을 주면 터지는 대신 그 함수를 부른다(닿은 자리).
function Fx.projectile(a: Vector3, b: Vector3, speed: number, color: Color3, el: string?, r: number?, onHit: ((Vector3) -> ())?)
	local d = b - a
	local len = d.Magnitude
	if len < 0.1 or Kit.lod(a) == 0 then
		return
	end
	local e = Fx.element(color, el)
	local life = len / math.max(speed, 1)
	local R = r or 2.5
	local s = math.clamp(R * 0.58, 0.95, 2.6) -- 12-11 3차: 작아서 안 보였다(0.5배·최소 0.7) → 조금 키움(0.66배는 가까이서 화면을 하얗게 덮었다)
	local hot = Kit.hot(color, 0.7)
	local cf0 = CFrame.lookAt(a, b)
	local head = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = cf0 })
	local t0 = Instance.new("Attachment")
	t0.Position = V3(0, s * 0.34, 0)
	t0.Parent = head
	local t1 = Instance.new("Attachment")
	t1.Position = V3(0, -s * 0.34, 0)
	t1.Parent = head
	local tr = Instance.new("Trail")
	tr.Attachment0 = t0
	tr.Attachment1 = t1
	tr.FaceCamera = true
	tr.Lifetime = 0.24 * Kit.SLOW
	tr.Color = ColorSequence.new(Kit.tone(Kit.hot(color, 0.45)), Kit.tone(color))
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
	tr.LightEmission = 0.4
	tr.LightInfluence = 0
	tr.Brightness = Kit.gain(color, 1.5) * Kit.TONE.bright
	tr.Parent = head
	-- 몸통(3D)
	local body: BasePart? = nil
	local tip = CFrame.Angles(math.rad(-90), 0, 0) -- 조각의 +Y 가 날아가는 쪽을 보게
	if e == "ice" then
		body = Kit.mesh(SETS.shard[1], cf0 * tip, 1, WHITE)
		if body then
			body.Size = V3(s * 0.7, s * 2.6, s * 0.7)
		end
	elseif e == "earth" then
		body = Kit.mesh("rock_a", cf0, 1, ROCK, { material = Enum.Material.Slate })
		if body then
			body.Size = V3(s * 1.3, s * 1.3, s * 1.3)
		end
	elseif e == "dark" then
		body = Kit.part({ Shape = Enum.PartType.Ball, Color = BLACK, Material = Enum.Material.SmoothPlastic, Size = Vector3.one * s * 1.1, CFrame = cf0 })
	elseif e ~= "poison" and e ~= "water" and e ~= "blood" then
		body = Kit.mesh("spindle", cf0 * tip, 1, Kit.hot(color, 0.3)) -- (흰빛에 가까우면 Bloom 에 타서 무슨 속성인지 안 보였다)
		if body then
			body.Size = V3(s * 0.55, s * 2.6, s * 0.55)
		end
	end
	-- 머리 빛 + 속성 꼬리 입자
	local movers = {}
	local function add(spec)
		spec.dur = life
		local h = Kit.emit(a, spec)
		if h then
			table.insert(movers, h)
		end
	end
	add({ tex = "glow", rate = 30, life = { 0.07, 0.09 }, size = { s * 2.3, s * 1.9 }, color = color, bright = 1.25, le = 0.45, locked = true, z = -0.3, rot = { 0, 0 } })
	add({ tex = "glow", rate = 20, life = { 0.2, 0.32 }, size = { s * 1.2, s * 0.4 }, color = { color, Kit.dark(color, 0.6) }, bright = 1.2, le = 0.6, transp = { 0.5, 1 }, z = -0.5, rot = { 0, 0 } }) -- 뒤에 남는 빛 꼬리
	if e == "fire" then
		add({ tex = "flame", rate = 40, life = { 0.22, 0.4 }, size = { s * 1.5, s * 0.9, 0 }, color = color, bright = 2.5, le = 0.3, speed = { 0, 1.5 }, fps = 28, rot = { -180, 180 } })
		add({ tex = "glow", rate = 24, life = { 0.4, 0.8 }, size = { 0.25, 0.15, 0 }, color = { hot, color }, bright = 3.5, le = 1, speed = { 1, 4 }, drag = 2 })
	elseif e == "ice" then
		add({ tex = "twinkle", rate = 30, life = { 0.3, 0.6 }, size = { 0, 0.5, 0 }, color = WHITE, bright = 2.5, le = 0.8, speed = { 0.5, 2.5 }, rotSpeed = { -90, 90 } })
	elseif e == "poison" or e == "water" or e == "blood" then
		add({ tex = "boom_b", rate = 26, life = { 0.12, 0.16 }, size = { s * 1.5, s * 1.2 }, color = color, bright = 1.6, locked = true, flip = "Random" })
		add({ tex = "bubble", rate = 26, life = { 0.3, 0.6 }, size = { 0.25, 0.5, 0 }, color = Kit.hot(color, 0.3), bright = 1.5, speed = { 0.5, 2 }, rot = { 0, 0 } })
		add({ tex = "spark", rate = 20, life = { 0.25, 0.45 }, size = { 0.5, 0.3, 0 }, color = color, bright = 1.6, speed = { 2, 6 }, acc = V3(0, -30, 0), orient = "VelocityParallel", rot = { 0, 0 } })
	elseif e == "dark" then
		add({ tex = "runes", rate = 12, life = { 0.35, 0.6 }, size = { 0.7, 0.8, 0 }, color = Kit.hot(color, 0.3), bright = 2, le = 0.6, speed = { 0.5, 1.5 }, rot = { -15, 15 }, transp = { 0, 0, 1 } })
		add({ tex = "smoke_a", rate = 16, life = { 0.25, 0.4 }, size = { s * 1.0, s * 1.6 }, color = BLACK, li = 0.1, transp = { 0.2, 1 }, z = -0.6, flip = "Random" })
	elseif e == "holy" then
		add({ tex = "twinkle", rate = 30, life = { 0.3, 0.6 }, size = { 0, 0.55, 0 }, color = Kit.hot(color, 0.4), bright = 2.6, le = 0.9, speed = { 0.5, 2 } })
	elseif e == "earth" then
		add({ tex = "chips", rate = 22, life = { 0.3, 0.5 }, size = { 0.4, 0.3, 0 }, color = ROCK, li = 0.6, speed = { 1, 4 }, acc = V3(0, -30, 0), rotSpeed = { -400, 400 } })
		add({ tex = "smoke_b", rate = 14, life = { 0.3, 0.5 }, size = { s * 1.2, s * 2.0 }, color = DUST, li = 0.3, transp = { 0.3, 1 }, z = -0.6, flip = "Random" })
	else
		add({ tex = "spark", rate = 26, life = { 0.15, 0.3 }, size = { 0.7, 0.4, 0 }, color = { hot, color }, bright = 2.5, le = 0.6, speed = { 2, 7 }, drag = 3, orient = "VelocityParallel", rot = { 0, 0 } })
	end
	Kit.board("flare", a, s * 2.6, Kit.hot(color, 0.4), { life = 0.09, fadeOut = 0.06, bright = 1.8, double = true }) -- 쏘는 순간 섬광
	Kit.run(life, function(alpha, t)
		local at = a + d * alpha
		local cf = CFrame.lookAt(at, at + d)
		head.CFrame = cf
		for _, m in movers do
			m.CFrame = cf
		end
		if body then
			if e == "earth" then
				body.CFrame = cf * CFrame.Angles(t * 11, t * 7, 0)
			elseif e == "dark" then
				body.CFrame = cf
			else
				body.CFrame = cf * tip * CFrame.Angles(0, t * 18, 0)
			end
		end
	end, function()
		tr.Enabled = false
		Kit.kill(head, 0.2)
		if body then
			body:Destroy()
		end
		if onHit then
			onHit(b)
		else
			Fx.explosion(b, R, color, 0.45, e)
		end
	end)
end

---------------------------------------------------------------- 상태 이상 · 강화 표시(대상을 따라다님)
local C = Fx.COLORS
local AURA = {
	unyield = { -- 불굴의 의지(전사): 발밑에서 붉은 불티와 낮은 불꽃이 계속 오른다
		{ tex = "glow", rate = 14, box = V3(2.4, 0.4, 2.4), off = V3(0, -2.4, 0), life = { 0.6, 1.0 }, size = { 0.4, 0.28, 0 }, color = { Color3.fromRGB(255, 170, 110), Color3.fromRGB(232, 62, 28) }, bright = 2.6, le = 1, speed = { 3, 6 }, spread = 8 }, -- 12-16 진홍
		{ tex = "flame", rate = 7, box = V3(2.2, 0.3, 2.2), off = V3(0, -2.5, 0), life = { 0.35, 0.6 }, size = { 1.2, 1.9, 0.5 }, color = Color3.fromRGB(236, 86, 36), bright = 1.8, le = 0.3, speed = { 2, 4 }, spread = 8, rot = { -8, 8 }, fps = 24, transp = { 0.3, 0.6, 1 } },
	},
	burn = {
		{ tex = "flame", rate = 16, box = V3(2.4, 3.4, 1.8), life = { 0.4, 0.7 }, size = { 1.4, 2.0, 0.6 }, color = C.fire, bright = 2.4, le = 0.3, speed = { 2, 4 }, spread = 8, rot = { -8, 8 }, fps = 24 },
		{ tex = "glow", rate = 12, box = V3(2, 3, 2), life = { 0.6, 1.1 }, size = { 0.28, 0.18, 0 }, color = { Kit.hot(C.fire, 0.5), C.fire }, bright = 3.5, le = 1, speed = { 2, 4 }, spread = 25 },
	},
	poison = {
		{ tex = "bubble", rate = 11, box = V3(2.4, 3.5, 2), life = { 0.6, 1.0 }, size = { 0.25, 0.6, 0.7, 0 }, color = Kit.hot(C.poison, 0.3), bright = 1.5, speed = { 1, 2.5 }, spread = 15, rot = { 0, 0 } },
		{ tex = "smoke_b", rate = 2.5, box = V3(2, 2, 2), life = { 0.8, 1.2 }, size = { 1.8, 3.0 }, color = Kit.dark(C.poison, 0.7), transp = { 0.4, 0.55, 1 }, speed = { 0.3, 1 }, z = -1 },
	},
	freeze = {
		{ tex = "twinkle", rate = 14, box = V3(2.6, 4, 2.6), life = { 0.5, 0.9 }, size = { 0, 0.65, 0 }, color = WHITE, bright = 2.4, le = 0.8, speed = { 0.2, 1 }, rotSpeed = { -60, 60 } },
		{ tex = "smoke_b", rate = 2, box = V3(2.4, 0.4, 2.4), off = V3(0, -2.4, 0), life = { 0.8, 1.2 }, size = { 1.8, 3.2 }, color = Color3.fromRGB(214, 236, 250), transp = { 0.5, 0.65, 1 }, speed = { 0.2, 0.8 }, spread = 80, z = -1 },
	},
	bleed = {
		{ tex = "spark", rate = 18, box = V3(1.8, 2.4, 1.4), life = { 0.35, 0.6 }, size = { 0.8, 0.5, 0 }, color = C.blood, bright = 1.4, speed = { 1, 3 }, spread = 60, acc = V3(0, -40, 0), orient = "VelocityParallel", rot = { 0, 0 } },
	},
	shock = {
		{ tex = "bolt", rate = 15, box = V3(2.4, 4, 2.4), life = { 0.07, 0.13 }, size = { 2.2, 3.4 }, color = Kit.hot(C.lightning, 0.3), bright = 3, le = 1, fps = 30 },
	},
	bless = {
		{ tex = "twinkle", rate = 13, box = V3(2.8, 0.5, 2.8), off = V3(0, -2.4, 0), life = { 0.8, 1.3 }, size = { 0, 0.65, 0 }, color = Kit.hot(C.holy, 0.4), bright = 2.4, le = 0.9, speed = { 2.5, 4.5 }, spread = 6 },
	},
	curse = {
		{ tex = "runes", rate = 7, box = V3(2.6, 1, 2.6), off = V3(0, -1.5, 0), life = { 0.8, 1.2 }, size = { 0.9, 1.1, 0 }, color = Kit.hot(C.dark, 0.3), bright = 2, le = 0.6, speed = { 1.5, 3 }, spread = 10, rot = { -15, 15 }, transp = { 0, 0, 1 } },
		{ tex = "smoke_a", rate = 2, box = V3(2, 2, 2), life = { 0.7, 1.0 }, size = { 1.6, 2.8 }, color = BLACK, li = 0.1, transp = { 0.45, 0.6, 1 }, speed = { 0.5, 1.5 }, z = -1, flip = "Random" },
	},
	haste = {
		{ tex = "windline", rate = 8, box = V3(2.6, 4, 2.6), life = { 0.2, 0.35 }, size = { 1.8, 2.6 }, color = WHITE, bright = 1.6, le = 0.4, transp = { 0.2, 0.2, 1 }, rotSpeed = { 300, 500 }, orient = "FacingCameraWorldUp" },
	},
}
Fx.AURAS = { "burn", "poison", "freeze", "bleed", "shock", "bless", "curse", "haste" }

-- target(보통 몸통 부품)을 따라다니며 dur 초 동안 계속 나온다
function Fx.aura(target: BasePart, kind: string, dur: number)
	local specs = AURA[kind]
	if not specs or not target or not target.Parent or Kit.lod(target.Position) == 0 then
		return
	end
	local list = {}
	for _, sp in specs do
		local spec = table.clone(sp)
		spec.dur = dur
		local h = Kit.emit(target.Position + (sp.off or Vector3.zero), spec)
		if h then
			table.insert(list, { h = h, off = sp.off or Vector3.zero })
		end
	end
	Kit.run(dur + 0.3, function()
		if target.Parent then
			local p = target.Position
			for _, x in list do
				if x.h.Parent then
					x.h.CFrame = CFrame.new(p + x.off)
				end
			end
		end
	end)
end

---------------------------------------------------------------- 이름으로 부르는 이펙트 (pos = 바닥 근처 한 점, dir = 보는 방향)
Fx.named = {}
local N = Fx.named

local function groundOf(pos: Vector3): Vector3
	return Kit.ground(pos + V3(0, 3, 0), 14) or pos
end

-- 불기둥: 1.2초 동안 타오르는 기둥 (3톤 빛기둥 몸통 + 3D 불꽃 왕관 + 치솟는 불꽃 그림)
function N.fire_pillar(pos: Vector3, dir: Vector3, r: number?)
	local c = Fx.COLORS.fire
	local g = groundOf(pos)
	r = r or 3
	local life = 1.2
	Kit.floor("circle_warn", g, r * 2.1, c, { life = life + 0.3, fadeIn = 0.1, fadeOut = 0.3, spin = 30, bright = 1.6, t0 = 0.15, z = 2 })
	pillar(g, r * 5, r * 1.7, c, life - 0.25, 0.25, { bright = 2.3, le = 0.15, speed = 5, z = -0.5 })
	Kit.flicker(SETS.crown, CFrame.new(g), V3(r * 0.8, r * 1.1, r * 0.8), { Kit.hot(c, 0.6), c, c, Kit.hot(c, 0.3) }, life, 0.07, { origin = true })
	Kit.emit(CFrame.new(g + V3(0, 0.3, 0)), { tex = "flame", rate = 34, dur = life, box = V3(r * 1.3, 0.2, r * 1.3), life = { 0.4, 0.75 }, size = { r * 1.1, r * 1.5, r * 0.5 }, color = c, bright = 2.5, le = 0.3, speed = { r * 3, r * 6 }, spread = 5, rot = { -8, 8 }, fps = 26, z = 0.3 })
	Kit.emit(g + V3(0, 1, 0), { tex = "glow", rate = 30, dur = life, box = V3(r, 0.5, r), life = { 0.9, 1.6 }, size = { 0.3, 0.2, 0 }, color = { Kit.hot(c, 0.5), c }, bright = 3.5, le = 1, speed = { r * 2, r * 5 }, spread = 20, drag = 1.2 })
	ringMesh(g, r * 1.3, c, 0.35)
	Kit.dustRing(g, r, DUST)
	local l = Kit.flash(g + V3(0, r, 0), c, r * 6, life + 0.3, 2.5)
	Kit.tween(l, 0.3, { Brightness = 0 }, nil, nil, life)
	Kit.floor("blot", g, r * 2, BLACK, { life = 5, fadeOut = 2, t0 = 0.3, li = 1 })
	Kit.after(life, function()
		smoke(g + V3(0, r, 0), r, SOOT, 0.7)
	end)
end

-- 얼음 가시 줄: 앞으로 달려가며 솟는다
function N.ice_line(pos: Vector3, dir: Vector3)
	local c = Fx.COLORS.ice
	local g0 = groundOf(pos)
	local right = dir:Cross(Vector3.yAxis).Unit
	for i = 1, 9 do
		Kit.after(i * 0.045, function()
			local at = groundOf(g0 + dir * i * 2.6 + right * rng:NextNumber(-0.8, 0.8))
			local k = 1.0 + i * 0.16
			local lean = CFrame.lookAt(Vector3.zero, dir) * CFrame.Angles(math.rad(-rng:NextNumber(18, 38)), 0, math.rad(rng:NextNumber(-14, 14)))
			Kit.rise(SETS.shard[rng:NextInteger(1, 3)], at, lean * yaw(), k * 1.35, k * 1.5, WHITE, { up = 0.08, hold = 0.8, down = 0.35, color2 = c, t0 = 0.05 })
			Kit.floor("frost", at, k * 4.5, Kit.hot(c, 0.35), { life = 1.8, fadeIn = 0.05, fadeOut = 0.8, from = 0.4, grow = 1, bright = 1.4, t0 = 0.2 })
			Kit.emit(at + V3(0, 1, 0), { tex = "twinkle", n = 4, life = { 0.4, 0.8 }, size = { 0, 0.5, 0 }, color = WHITE, bright = 2.4, le = 0.8, speed = { 2, 6 }, drag = 2 })
			if i == 9 then
				Fx.explosion(at + V3(0, 2, 0), 4.5, c, 0.6, "ice")
			end
		end)
	end
end

-- 낙뢰
function N.lightning_strike(pos: Vector3, dir: Vector3, r: number?)
	local c = Fx.COLORS.lightning
	local g = groundOf(pos)
	Kit.floor("circle_warn", g, (r or 4) * 2.1, c, { life = 0.5, fadeIn = 0.08, fadeOut = 0.1, bright = 1.8, t0 = 0.15, z = 2 })
	Kit.after(0.45, function()
		Fx.explosion(g + V3(0, 1.5, 0), r or 4, c, 0.5, "lightning")
	end)
end

-- 연쇄 번개: 세 점을 차례로 잇는다
function N.chain_lightning(pos: Vector3, dir: Vector3)
	local c = Fx.COLORS.lightning
	local right = dir:Cross(Vector3.yAxis).Unit
	local pts = { pos + V3(0, 2, 0), pos + dir * 9 + right * 3 + V3(0, 2, 0), pos + dir * 15 - right * 5 + V3(0, 2.5, 0), pos + dir * 22 + right * 2 + V3(0, 2, 0) }
	for i = 1, #pts - 1 do
		Kit.after((i - 1) * 0.07, function()
			Fx.beam(pts[i], pts[i + 1], 0.35, 0.35, c, 0.08, 0.2, "lightning")
			Kit.emit(pts[i + 1], { tex = "bolt", n = 3, life = { 0.08, 0.16 }, size = { 2.5, 3.5 }, color = Kit.hot(c, 0.3), bright = 3, le = 1, fps = 30 })
		end)
	end
end

-- 독 안개: 3초 남는 구름
function N.poison_cloud(pos: Vector3, dir: Vector3, r: number?)
	local c = Fx.COLORS.poison
	local g = groundOf(pos)
	r = r or 5
	Fx.explosion(g + V3(0, 1.2, 0), r * 0.6, c, 0.5, "poison")
	Kit.emit(g + V3(0, 1.6, 0), { tex = "smoke_b", rate = 6, dur = 2.6, box = V3(r * 1.6, 0.6, r * 1.6), life = { 1.2, 1.9 }, size = { r * 0.9, r * 1.6, r * 1.9 }, color = { Kit.dark(c, 0.8), Kit.dark(c, 0.5) }, speed = { 0.3, 1 }, rotSpeed = { -10, 10 }, transp = { 0.12, 0.28, 1 }, z = 1 })
	Kit.emit(g + V3(0, 0.4, 0), { tex = "bubble", rate = 9, dur = 2.8, box = V3(r * 1.6, 0.2, r * 1.6), life = { 0.7, 1.3 }, size = { 0.2, 0.5, 0.6, 0 }, color = Kit.hot(c, 0.3), bright = 1.5, speed = { 1, 3 }, spread = 12, rot = { 0, 0 } })
	Kit.floor("blot", g, r * 2.1, Kit.dark(c, 0.55), { life = 4, fadeIn = 0.2, fadeOut = 1, t0 = 0.25, from = 0.5, grow = 1 })
end

-- 공허: 검은 구가 자라며 빨아들이다가 터진다
function N.dark_void(pos: Vector3, dir: Vector3, r: number?)
	local c = Fx.COLORS.dark
	r = r or 4
	local at = groundOf(pos) + V3(0, r * 0.9, 0)
	local orb = Kit.part({ Shape = Enum.PartType.Ball, Color = BLACK, Material = Enum.Material.SmoothPlastic, Size = Vector3.one * 0.4, CFrame = CFrame.new(at) })
	Kit.tween(orb, 0.9, { Size = Vector3.one * r * 0.9 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	Kit.kill(orb, 1.0)
	Kit.emit(at, { tex = "glow", n = 1, life = 0.95, size = { r * 1.0, r * 2.9 }, color = c, bright = 2.2, le = 0.7, rot = { 0, 0 }, z = -1.5 }) -- 검은 구 뒤의 보랏빛 테
	local f = Kit.facing(at) * CFrame.Angles(math.rad(-90), 0, 0)
	Kit.plane("swirl", f, r * 3.4, c, { life = 0.95, from = 1.1, grow = 0.75, spin = -420, bright = 1.8, t0 = 0.1, fadeIn = 0.15, double = true, ease = "lin" })
	Kit.emit(at, { -- 둘레에서 가운데로 빨려 드는 빛
		tex = "spark", rate = 40, dur = 0.85, box = V3(r * 3.4, r * 3.4, r * 3.4), shape = "Sphere", inout = "Inward", style = "Surface", spread = 0,
		life = { 0.22, 0.3 }, size = { 0.5, 0.9, 0.3 }, color = { c, Kit.hot(c, 0.5) }, bright = 2.5, le = 0.6, speed = { r * 4.5, r * 5.5 },
		orient = "VelocityParallel", rot = { 0, 0 },
	})
	local g = groundOf(pos)
	Kit.floor("circle_rune", g, r * 2.4, c, { life = 1.25, fadeIn = 0.2, fadeOut = 0.25, spin = -90, bright = 1.6, t0 = 0.2, z = 1 })
	Kit.after(0.95, function()
		Fx.explosion(at, r * 1.25, c, 0.7, "dark")
	end)
end

-- 심판: 하늘에서 빛기둥
function N.holy_smite(pos: Vector3, dir: Vector3, r: number?)
	local c = Fx.COLORS.holy
	local g = groundOf(pos)
	r = r or 4
	Kit.floor("circle_rune", g, r * 2.2, c, { life = 0.75, fadeIn = 0.1, fadeOut = 0.15, spin = 60, bright = 1.8, t0 = 0.1, z = 1 })
	Kit.emit(g + V3(0, 0.4, 0), { tex = "twinkle", rate = 20, dur = 0.5, box = V3(r * 1.6, 0.3, r * 1.6), life = { 0.5, 0.9 }, size = { 0, 0.5, 0 }, color = Kit.hot(c, 0.4), bright = 2.4, le = 0.9, speed = { 2, 5 }, spread = 8 })
	Kit.after(0.5, function()
		Fx.beam(g + V3(0, 60, 0), g, r * 0.5, r * 0.5, c, 0.12, 0.3, "holy")
		Fx.explosion(g + V3(0, 1.5, 0), r, c, 0.6, "holy")
	end)
end

-- 돌 가시 줄
function N.earth_line(pos: Vector3, dir: Vector3, o)
	o = if type(o) == "table" then o else {}
	local c = Fx.COLORS.earth
	local g0 = groundOf(pos)
	local right = dir:Cross(Vector3.yAxis).Unit
	local count, step, scale, d0 = o.count or 8, o.step or 2.8, o.scale or 1, o.delay or 0
	for i = 1, count do
		Kit.after(d0 + i * 0.055, function()
			local at = groundOf(g0 + dir * i * step + right * rng:NextNumber(-0.9, 0.9))
			local k = (1.1 + i * 0.18) * scale
			local lean = CFrame.lookAt(Vector3.zero, dir) * CFrame.Angles(math.rad(-rng:NextNumber(16, 36)), 0, math.rad(rng:NextNumber(-14, 14)))
			Kit.rise(SETS.rockSpike[rng:NextInteger(1, 2)], at, lean * yaw(), k * 1.3, k * 1.5, ROCK:Lerp(c, 0.25), { material = Enum.Material.Slate, up = 0.09, hold = 0.9, down = 0.4, t1 = 0 })
			Kit.dustRing(at, k * 1.6, c:Lerp(DUST, 0.5), 4, { life = 0.6 })
			chips(at + V3(0, 0.6, 0), k * 1.5, ROCK, 4)
			Kit.floor("crack", at, k * 4, BLACK, { life = 2.6, fadeOut = 1.2, t0 = 0.15, li = 1 })
		end)
	end
end

-- 물기둥: 0.8초 솟구치는 물줄기(3톤 띠) + 위에서 부서지는 물보라
function N.water_spout(pos: Vector3, dir: Vector3, r: number?)
	local c = Fx.COLORS.water
	local g = groundOf(pos)
	r = r or 3.5
	local pale = Kit.hot(c, 0.55)
	local H = r * 3.4
	pillar(g, H, r * 1.5, c, 0.55, 0.3, { bright = 1.9, le = 0.25, speed = 7, transp = { 0, 0, 0.15, 1 } })
	Kit.emit(CFrame.new(g + V3(0, 0.3, 0)), { tex = "splat", rate = 16, dur = 0.7, box = V3(r, 0.2, r), life = { 0.4, 0.6 }, size = { r * 1.6, r * 2.6 }, color = pale, bright = 1.6, speed = { r * 4, r * 6 }, spread = 8, acc = V3(0, -30, 0), z = 0.3 })
	Kit.emit(g + V3(0, H * 0.85, 0), { tex = "splat", rate = 10, dur = 0.6, box = V3(r, 0.5, r), life = { 0.35, 0.5 }, size = { r * 1.8, r * 3.0 }, color = WHITE, bright = 1.3, speed = { 2, 6 }, spread = 70, delay = 0.12 })
	Kit.sparks(g + V3(0, 1, 0), pale, 30, r * 9, { dir = "Top", spread = { 22, 22 }, acc = V3(0, -60, 0), drag = 0.6, life = { 0.6, 1.0 }, bright = 1.6 })
	Fx.explosion(g + V3(0, 1, 0), r, c, 0.6, "water")
end

-- 회오리: 1.8초 동안 도는 띠 (비치는 띠 네 겹이 서로 다른 빠르기로 돈다)
function N.tornado(pos: Vector3, dir: Vector3, r: number?)
	local g = groundOf(pos)
	r = r or 3
	local life = 1.8
	local H = r * 3.1
	-- 12-11 3차: 3D 띠만 또렷해서 「하얀 종이 원뿔」처럼 보였다 → 띠는 옅은 뼈대로만 두고,
	--   높이마다 도는 입자 뿌리개가 지나간 자리에 짧은 꼬리를 남겨 나선 바람 띠를 그린다(+ 휩쓸려 도는 부스러기·바닥 소용돌이)
	local parts = {}
	for layer, wide in { 1, 0.62 } do
		for i, nm in SETS.tornado do
			local m = Kit.mesh(nm, CFrame.new(g), V3(r * 0.2, r * 0.3, r * 0.2), if layer == 1 then Color3.fromRGB(96, 118, 124) else Color3.fromRGB(165, 190, 192), { origin = true, t0 = 0.95, material = Enum.Material.SmoothPlastic })
			if m then
				table.insert(parts, { m = m, name = nm, wide = wide, sp = (if i == 1 then 9 else -13) * (if layer == 1 then 1 else 1.6), show = if layer == 1 then 0.16 else 0.1 })
			end
		end
	end
	local orbs = {}
	local function orb(f: number, ph: number, sp: number, spec)
		spec.rate, spec.dur = spec.rate or 30, life - 0.3
		local h = Kit.emit(g, spec)
		if h then
			table.insert(orbs, { h = h, f = f, ph = ph, sp = sp })
		end
	end
	for i = 1, 8 do
		local f = (i - 0.5) / 8
		orb(f, i * 2.4, 12 - f * 4, {
			tex = if i % 2 == 0 then "smoke_a" else "smoke_b", rate = 34, life = { 0.26, 0.4 }, size = { r * (0.3 + f * 0.45), r * (0.55 + f * 0.75) },
			color = { Color3.fromRGB(206, 226, 224), Color3.fromRGB(120, 142, 148) }, li = 0.05, bright = 1, transp = { 0.3, 0.6, 1 }, speed = { 0, 0.6 }, rotSpeed = { -120, 120 }, z = 0.2,
		})
	end
	for i = 1, 4 do
		local f = 0.15 + i * 0.2
		orb(f, i * 1.7 + 0.8, -(15 - f * 4), {
			tex = "glow", rate = 40, life = { 0.16, 0.24 }, size = { 0.5, 0.3, 0 }, color = WHITE, bright = 1.6, le = 0.6, transp = { 0.2, 1 }, speed = { 0, 0.3 },
		})
	end
	for i = 1, 3 do
		orb(0.1 + i * 0.22, i * 2.1, 9, {
			tex = "chips", rate = 12, life = { 0.4, 0.7 }, size = { 0.5, 0.4, 0 }, color = ROCK, li = 0.6, speed = { 1, 4 }, acc = V3(0, -12, 0), rotSpeed = { -500, 500 },
		})
	end
	Kit.run(life, function(alpha, t)
		local grow = math.min(1, t / 0.3)
		local fade = math.clamp((life - t) / 0.35, 0, 1)
		for _, p in parts do
			local w = r * (0.25 + 0.75 * grow) * p.wide
			local sc = V3(w, r * 1.7 * (0.3 + 0.7 * grow) * (0.4 + 0.6 * fade), w)
			p.m.Size = Kit.base(p.name) * sc
			p.m.CFrame = CFrame.new(g) * CFrame.Angles(0, t * p.sp, 0) * CFrame.new(-Assets.pivot[p.name] * sc)
			p.m.Transparency = 1 - p.show * fade
		end
		for _, o in orbs do
			local ang = t * o.sp + o.ph
			local rad = r * (0.2 + 0.72 * o.f) * (0.4 + 0.6 * grow)
			local sway = math.sin(t * 5 + o.f * 4) * r * 0.12 * o.f -- 위쪽이 살짝 흔들린다
			o.h.CFrame = CFrame.new(g + V3(math.cos(ang) * rad + sway, H * o.f * (0.3 + 0.7 * grow) + 0.4, math.sin(ang) * rad))
		end
	end, function()
		for _, p in parts do
			p.m:Destroy()
		end
	end)
	Kit.floor("swirl", g, r * 2.8, Color3.fromRGB(190, 214, 212), { life = life, fadeIn = 0.15, fadeOut = 0.4, spin = -420, t0 = 0.5, bright = 1.1, z = 1 })
	Kit.emit(g + V3(0, r * 1.5, 0), { tex = "windline", rate = 10, dur = life - 0.3, box = V3(r * 1.6, r * 3, r * 1.6), life = { 0.25, 0.45 }, size = { r * 1.0, r * 1.5 }, color = WHITE, bright = 1.2, le = 0.4, transp = { 0.55, 0.55, 1 }, rot = { -40, 40 }, rotSpeed = { 300, 500 }, speed = { 3, 6 }, spread = 10, orient = "FacingCameraWorldUp" })
	Kit.emit(g + V3(0, 0.8, 0), { tex = "smoke_b", rate = 9, dur = life - 0.2, box = V3(r * 1.4, 0.2, r * 1.4), life = { 0.5, 0.9 }, size = { r * 0.7, r * 1.3 }, color = DUST, li = 0.3, speed = { 2, 5 }, spread = 60, rotSpeed = { -60, 60 }, z = 1 })
	Kit.dustRing(g, r * 0.9, DUST, nil, { life = 0.6 })
	chips(g + V3(0, 0.6, 0), r, ROCK, 6)
end

-- 검기: 초승달이 앞으로 날아간다 (조각은 눕힌 초승달: 가로 X · 볼록한 쪽 +Z → 뒤집어 앞을 보게 하고 비스듬히 기울임)
function N.sword_wave(pos: Vector3, dir: Vector3, color: Color3?)
	local c = color or Color3.fromRGB(180, 220, 255)
	local start = pos + V3(0, 2.6, 0) + dir * 2
	local roll = math.rad((if rng:NextNumber() < 0.5 then -1 else 1) * rng:NextNumber(35, 70))
	local life, dist, W = 0.42, 26, 9
	local m: MeshPart? = nil
	local i = 0
	local last = -1
	local function scaleAt(alpha: number): Vector3
		return V3(W / 1.96 * (1 + alpha * 0.3), 3.2, W * 0.42 / 0.79)
	end
	local hold, em = Kit.emit(start, { tex = "glow", rate = 26, dur = life, life = { 0.12, 0.2 }, size = { W * 0.5, 0 }, color = c, bright = 2, le = 0.7, transp = { 0.4, 1 }, z = -0.5 })
	Kit.run(life, function(alpha, t)
		local stepI = math.floor(t / 0.05)
		local at = start + dir * dist * alpha
		local cf = CFrame.lookAt(at, at + dir) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, 0, roll)
		local sc = scaleAt(alpha)
		if hold then
			hold.CFrame = CFrame.new(at)
		end
		if stepI ~= last then -- 0.05초마다 모양을 바꿔 끼움
			last = stepI
			if m then
				m:Destroy()
			end
			i = i % 2 + 1
			m = Kit.mesh(SETS.crescent[i], cf, sc, if stepI % 2 == 0 then Kit.hot(c, 0.75) else c, { origin = true, t0 = alpha * 0.5 })
			Kit.sparks(at, c, 3, 14, { life = { 0.12, 0.25 } })
		elseif m then
			m.CFrame = cf * CFrame.new(-Assets.pivot[SETS.crescent[i]] * sc)
		end
	end, function()
		if m then
			m:Destroy()
		end
		local hit = start + dir * dist
		Kit.emit(hit, { tex = "burst_star", n = 1, life = 0.18, size = { 5, 8 }, color = Kit.hot(c, 0.7), bright = 3, le = 0.5 })
		Kit.sparks(hit, c, 12, 26)
	end)
end

-- 베기 호(그림): 눕힌 판에 플립북
function N.slash_arc(pos: Vector3, dir: Vector3, color: Color3?)
	local c = color or Color3.fromRGB(235, 235, 255)
	local at = pos + V3(0, 2.4, 0) + dir * 3.2
	-- 호의 볼록한 쪽(그림 위쪽 = 판의 +Z)이 앞을 보게: 뒤를 보는 판을 눕혀 놓고 좌우로 기울인다
	local cf = CFrame.lookAt(at, at - dir) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-30, 30)))
	Kit.plane("slash_arc", cf, 12, c, { life = 0.3, flip = true, bright = 2.2, double = true })
	Kit.sparks(at + dir * 2.5, c, 5, 20, { life = { 0.12, 0.22 } })
end

-- 할퀴기
function N.claw(pos: Vector3, dir: Vector3, color: Color3?)
	local c = color or Color3.fromRGB(255, 120, 110)
	local at = pos + V3(0, 2.6, 0) + dir * 3
	-- 앞쪽 끝을 들어 올린 판(볼록한 쪽이 앞·위)에 세 줄
	local cf = CFrame.lookAt(at, at - dir) * CFrame.Angles(math.rad(-58), 0, 0) * CFrame.Angles(0, math.rad(rng:NextNumber(-25, 25)), 0)
	Kit.plane("claw", cf, 11, c, { life = 0.32, flip = true, bright = 2.2, double = true })
	Kit.sparks(at, c, 6, 18, { life = { 0.12, 0.25 } })
end

-- 보호막: 육각 무늬가 탁 서고 둥근 막이 감싼다
function N.shield(pos: Vector3, dir: Vector3, color: Color3?)
	local c = color or Color3.fromRGB(150, 200, 255)
	local at = pos + V3(0, 2.6, 0)
	local hot = Kit.hot(c, 0.6)
	local life = 1.4
	-- 12-11 3차: 기본 반투명 공 하나뿐이었다 → 힘의 막 + 금방 걷히는 속 빛 + 둘레에 차례로 박히는 육각 판 + 바닥 문양 + 반짝임
	local orb = Kit.part({ Shape = Enum.PartType.Ball, Material = Enum.Material.ForceField, Color = c, Transparency = 0.1, Size = Vector3.one * 3, CFrame = CFrame.new(at) })
	Kit.tween(orb, 0.18, { Size = Vector3.one * 8.4 }, Enum.EasingStyle.Back)
	Kit.tween(orb, 0.35, { Transparency = 1 }, nil, nil, life - 0.35)
	Kit.kill(orb, life + 0.05)
	local inner = Kit.part({ Shape = Enum.PartType.Ball, Color = c, Transparency = 0.82, Size = Vector3.one * 2.6, CFrame = CFrame.new(at) })
	Kit.tween(inner, 0.18, { Size = Vector3.one * 7.8 }, Enum.EasingStyle.Back)
	Kit.tween(inner, 0.3, { Transparency = 1 }, nil, nil, 0.2)
	Kit.kill(inner, 0.6)
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2 + 0.5
		local n = V3(math.cos(a), rng:NextNumber(-0.2, 0.4), math.sin(a)).Unit
		local f = at + n * 4.25
		local cf = CFrame.lookAt(f, f + n) * CFrame.Angles(math.rad(-90), 0, 0)
		Kit.after(i * 0.035, function()
			Kit.plane("hex", cf, 3.8, hot, { life = life - 0.3 - i * 0.035, from = 0.3, grow = 1, fadeOut = 0.35, bright = 1.7, double = true, t0 = 0.2 })
			Kit.plane("hex", cf, 3.8, WHITE, { life = 0.1, from = 0.8, grow = 1.15, fadeOut = 0.08, bright = 2.6, double = true, z = 1 })
		end)
	end
	local f = at + dir * 3.6
	local cf = CFrame.lookAt(f, f + dir) * CFrame.Angles(math.rad(-90), 0, 0)
	Kit.plane("hex", cf, 9, c, { life = 1.2, from = 0.55, grow = 1, fadeOut = 0.4, bright = 2, double = true })
	Kit.plane("hex", cf, 9, WHITE, { life = 0.12, from = 0.9, grow = 1.08, fadeOut = 0.1, bright = 3, double = true, z = 1 })
	local g = groundOf(pos)
	Kit.floor("ring", g, 9.4, c, { life = life, fadeIn = 0.1, fadeOut = 0.4, spin = 60, bright = 1.7, t0 = 0.2, z = 1 })
	Kit.floor("circle_rune", g, 7.6, hot, { life = life, fadeIn = 0.1, fadeOut = 0.4, spin = -40, bright = 1.3, t0 = 0.4 })
	Kit.emit(at, {
		tex = "twinkle", rate = 16, dur = life - 0.4, shape = "Sphere", style = "Surface", box = V3(8.2, 8.2, 8.2), life = { 0.4, 0.8 }, size = { 0, 0.5, 0 },
		color = hot, bright = 2.4, le = 0.9, speed = { 0.2, 1 }, rotSpeed = { -60, 60 },
	})
	popRing(at, 3.4, c)
	Kit.flash(at, c, 12, 0.1, 2)
end

-- 보호권·막기: 금빛 방패가 탁 막는다
function N.guard(pos: Vector3, dir: Vector3)
	N.shield(pos, dir, Color3.fromRGB(240, 205, 120))
	Kit.sparks(pos + V3(0, 2.6, 0) + dir * 3.6, Color3.fromRGB(255, 220, 140), 14, 24)
end

-- 강화(버프): 꺾쇠가 올라가고 발밑 고리
local function arrows(pos: Vector3, color: Color3, up: boolean)
	local g = groundOf(pos)
	Kit.floor("ring", g, 7, color, { life = 0.5, from = 0.3, grow = 1.1, fadeOut = 0.3, bright = 2.2, z = 2 })
	Kit.floor("circle_rune", g, 6, color, { life = 1.0, fadeIn = 0.1, fadeOut = 0.4, spin = if up then 90 else -90, bright = 1.5, t0 = 0.2, z = 1 })
	Kit.emit(CFrame.new(g + V3(0, if up then 0.5 else 6.5, 0)), {
		tex = "chevron", n = 7, box = V3(4, 0.5, 4), life = { 0.7, 1.0 }, size = { 0.7, 1.0, 0.8 }, color = color, bright = 2.2, le = 0.6,
		speed = { 5, 8 }, spread = 4, dir = if up then "Top" else "Bottom", rot = if up then { 0, 0 } else { 180, 180 }, transp = { 0, 0, 1 }, orient = "FacingCameraWorldUp",
	})
	Kit.emit(g + V3(0, 2, 0), { tex = "twinkle", n = 10, box = V3(4, 4, 4), life = { 0.5, 1.0 }, size = { 0, 0.5, 0 }, color = Kit.hot(color, 0.4), bright = 2.4, le = 0.9, speed = { 0.5, 2 } })
	pillar(g, 9, 5, color, 0.08, 0.5, { bright = 1.6, le = 0.7, transp = { 0.45, 0.55, 0.8, 1 }, z = -1 })
end

function N.buff(pos: Vector3, dir: Vector3, color: Color3?)
	arrows(pos, color or Color3.fromRGB(255, 215, 130), true)
end

function N.debuff(pos: Vector3, dir: Vector3, color: Color3?)
	arrows(pos, color or Color3.fromRGB(170, 100, 230), false)
end

-- 기절: 머리 위를 도는 별
function N.stun(pos: Vector3, dir: Vector3, time: number?)
	-- 12-11 밤 사용자 「별 뜨는 건 좋은데 너무 촌스러움, 기존 그래픽·UI 에 맞게」
	--   → 만화 별 3개 대신 UI 금테 같은 가는 금빛 고리 두 겹(서로 반대로 천천히 돎) + 고리를 따라 도는 작은 빛 알갱이 3개
	local gold = Color3.fromRGB(232, 196, 120)
	local dim = Color3.fromRGB(150, 118, 70)
	local top = pos + V3(0, 6.0, 0)
	local life = time or 1.6
	local flat = CFrame.new(top) * CFrame.Angles(math.rad(8), 0, 0)
	local ring1 = Kit.plane("ring", flat, 3.4, gold, { life = life, fadeIn = 0.08, fadeOut = 0.3, from = 0.6, grow = 1, spin = 70, bright = 1.4, t0 = 0.15, double = true })
	Kit.plane("circle_rune", flat * CFrame.new(0, -0.05, 0), 2.9, dim, { life = life, fadeIn = 0.12, fadeOut = 0.3, spin = -45, bright = 1.1, t0 = 0.45, double = true })
	local motes = {}
	for i = 1, 3 do
		local h = Kit.emit(top, { tex = "glow", rate = 26, dur = life - 0.25, life = { 0.18, 0.26 }, size = { 0.42, 0.22, 0 }, color = { Kit.hot(gold, 0.4), gold }, bright = 2, le = 0.9, speed = { 0, 0.2 }, locked = false })
		if h then
			table.insert(motes, { h = h, a = i / 3 * math.pi * 2 })
		end
	end
	Kit.run(life, function(_, t)
		for _, m in motes do
			local a = m.a + t * 3.2
			m.h.CFrame = flat * CFrame.new(math.cos(a) * 1.3 * Kit.TONE.size, math.sin(t * 6 + m.a) * 0.1, math.sin(a) * 1.3 * Kit.TONE.size)
		end
	end)
	Kit.emit(top, { tex = "glow", n = 1, life = 0.18, size = { 2.2, 3.4 }, color = gold, bright = 1.4, le = 0.8, transp = { 0.3, 1 } })
	return ring1
end

-- 기 모으기: 빛이 빨려 들다가 번쩍
function N.charge(pos: Vector3, dir: Vector3, color: Color3?)
	local c = color or Fx.COLORS.arcane
	local at = pos + V3(0, 2.6, 0)
	local f = Kit.facing(at) * CFrame.Angles(math.rad(-90), 0, 0)
	Kit.plane("swirl", f, 9, c, { life = 0.8, from = 1.3, grow = 0.5, spin = -520, bright = 1.8, t0 = 0.15, fadeIn = 0.15, double = true, ease = "lin" })
	for i = 1, 16 do
		Kit.after(i * 0.045, function()
			local d = rng:NextUnitVector() * rng:NextNumber(5, 7)
			local p = Kit.part({ Color = Kit.hot(c, 0.5), Size = V3(0.12, 0.12, 1.1), CFrame = CFrame.lookAt(at + d, at) })
			Kit.tween(p, 0.22, { CFrame = CFrame.lookAt(at + d.Unit * 0.4, at), Size = V3(0.04, 0.04, 0.3) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Kit.kill(p, 0.23)
		end)
	end
	local g = groundOf(pos)
	Kit.floor("circle_rune", g, 7, c, { life = 1.0, fadeIn = 0.15, fadeOut = 0.2, spin = 120, bright = 1.6, t0 = 0.15, z = 1 })
	Kit.after(0.82, function()
		starFlash(at, 2.6, c)
		popRing(at, 3, Kit.hot(c, 0.6))
		Kit.board("flare", at, 12, WHITE, { life = 0.12, fadeOut = 0.08, bright = 3, double = true })
		Kit.flash(at, c, 14, 0.1, 3)
	end)
end

-- 순간이동: 위로 솟는 빛살 + 고리(사라지는 자리·나타나는 자리 둘 다 이걸로)
function N.teleport(pos: Vector3, dir: Vector3, color: Color3?)
	local c = color or Fx.COLORS.arcane
	local g = groundOf(pos)
	for i = 1, 7 do
		local a = i / 7 * math.pi * 2
		local at = g + V3(math.cos(a), 0, math.sin(a)) * rng:NextNumber(0.6, 1.8)
		local m = Kit.mesh("spindle", CFrame.new(at), V3(1.2, 0.5, 1.2), Kit.hot(c, 0.6), { origin = true })
		if m then
			Kit.tween(m, rng:NextNumber(0.22, 0.36), { CFrame = m.CFrame + V3(0, rng:NextNumber(7, 12), 0), Size = m.Size * V3(0.3, 2.2, 0.3), Color = c, Transparency = 0.7 })
			Kit.kill(m, 0.4)
		end
	end
	Kit.floor("ring", g, 7, Kit.hot(c, 0.5), { life = 0.35, from = 0.2, grow = 1.1, fadeOut = 0.22, bright = 2.4, z = 2 })
	Kit.emit(g + V3(0, 2.5, 0), { tex = "twinkle", n = 12, box = V3(3, 5, 3), life = { 0.4, 0.8 }, size = { 0, 0.55, 0 }, color = Kit.hot(c, 0.4), bright = 2.4, le = 0.9, speed = { 1, 4 }, spread = 30 })
	Kit.emit(g + V3(0, 2.5, 0), { tex = "smoke_a", n = 2, life = { 0.4, 0.6 }, size = { 3, 5 }, color = Kit.dark(c, 0.5), li = 0.2, transp = { 0.3, 1 }, z = -1 })
	Kit.flash(g + V3(0, 2.5, 0), c, 12, 0.09, 2.5)
end

-- 운석: 비스듬히 떨어져 터진다
function N.meteor(pos: Vector3, dir: Vector3, r: number?)
	local c = Fx.COLORS.fire
	r = r or 6
	local g = groundOf(pos)
	local from = g + V3(-dir.X * 18, 55, -dir.Z * 18)
	Kit.floor("circle_warn", g, r * 2.1, c, { life = 1.0, fadeIn = 0.1, fadeOut = 0.1, spin = 20, bright = 1.7, t0 = 0.12, z = 2 })
	Kit.floor("ring", g, r * 2 / 0.86, Kit.hot(c, 0.5), { life = 0.9, from = 0.04, grow = 1, ease = "lin", bright = 2.2, t0 = 0.15, z = 3 })
	local rockm = Kit.mesh("rock_a", CFrame.new(from), r * 0.55, Color3.fromRGB(70, 44, 36), { material = Enum.Material.Slate })
	local holder, em = Kit.emit(from, { tex = "flame", rate = 60, dur = 0.9, life = { 0.25, 0.45 }, size = { r * 0.9, r * 0.5, 0 }, color = c, bright = 2.6, le = 0.3, speed = { 0, 2 }, fps = 28 })
	local t0 = 0.9
	Kit.run(t0, function(alpha, t)
		local e = alpha * alpha
		local at = from:Lerp(g + V3(0, r * 0.3, 0), e)
		if rockm then
			rockm.CFrame = CFrame.new(at) * CFrame.Angles(t * 9, t * 7, 0)
		end
		if holder then
			holder.CFrame = CFrame.new(at)
		end
	end, function()
		if rockm then
			rockm:Destroy()
		end
		Fx.explosion(g + V3(0, 1.5, 0), r, c, 0.8, "fire")
	end)
end

-- 땅 찍기: 묵직한 내려찍기
function N.ground_slam(pos: Vector3, dir: Vector3, r: number?)
	local g = groundOf(pos + dir * 3)
	r = r or 6
	Fx.nova(g, r, Color3.fromRGB(230, 215, 190), 0.5, "none")
	groundHit(g, r * 0.8, Color3.fromRGB(230, 215, 190), 2)
	starFlash(g + V3(0, 1, 0), r * 0.45, Color3.fromRGB(255, 240, 210))
end

-- 회복: 초록 십자가 떠오르고 발밑 고리
function N.heal(pos: Vector3, dir: Vector3)
	local c = Color3.fromRGB(120, 225, 135)
	local g = groundOf(pos)
	Kit.floor("ring", g, 6.5, c, { life = 0.5, from = 0.3, grow = 1.1, fadeOut = 0.3, bright = 2, z = 2 })
	Kit.emit(CFrame.new(g + V3(0, 0.6, 0)), { tex = "plus", n = 8, box = V3(3.5, 0.5, 3.5), life = { 0.7, 1.1 }, size = { 0.4, 0.75, 0.6 }, color = c, bright = 2, le = 0.5, speed = { 3.5, 6 }, spread = 5, rot = { 0, 0 }, transp = { 0, 0, 1 }, orient = "FacingCameraWorldUp" })
	Kit.emit(g + V3(0, 2.5, 0), { tex = "twinkle", n = 10, box = V3(3.5, 4, 3.5), life = { 0.5, 1.0 }, size = { 0, 0.45, 0 }, color = Kit.hot(c, 0.5), bright = 2.2, le = 0.9, speed = { 0.5, 2 } })
	Kit.flash(g + V3(0, 2.5, 0), c, 10, 0.12, 1.5)
end

-- 전리품 빛기둥(떨어진 물건 표시): 등급 색을 넘기면 그 색으로
function N.loot_beam(pos: Vector3, dir: Vector3, color: Color3?)
	local c = color or Color3.fromRGB(255, 200, 90)
	local g = groundOf(pos)
	pillar(g, 14, 1.2, c, 2.4, 0.6, { bright = 2.2, le = 0.7, transp = { 0.1, 0.3, 0.7, 1 }, speed = 1 })
	Kit.floor("ring", g, 4.5, c, { life = 3, fadeIn = 0.15, fadeOut = 0.6, spin = 40, bright = 2, z = 2 })
	Kit.floor("rays", g, 5.5, c, { life = 3, fadeIn = 0.2, fadeOut = 0.6, spin = -25, bright = 1.3, t0 = 0.3, z = 1 })
	Kit.emit(g + V3(0, 0.5, 0), { tex = "twinkle", rate = 8, dur = 2.6, box = V3(2.2, 0.4, 2.2), life = { 0.8, 1.4 }, size = { 0, 0.5, 0 }, color = Kit.hot(c, 0.4), bright = 2.4, le = 0.9, speed = { 2, 5 }, spread = 6 })
	popRing(g + V3(0, 1.2, 0), 2.2, Kit.hot(c, 0.5))
end

-- 등장(몬스터·소환): 마법진 → 검은 연기 기둥 → 번쩍
function N.spawn(pos: Vector3, dir: Vector3, color: Color3?)
	local c = color or Fx.COLORS.dark
	local g = groundOf(pos)
	Kit.floor("circle_rune", g, 7.5, c, { life = 0.95, fadeIn = 0.1, fadeOut = 0.35, spin = 120, from = 0.5, grow = 1, bright = 1.8, t0 = 0.1, z = 1 })
	Kit.floor("swirl", g, 6, Kit.dark(c, 0.7), { life = 0.8, fadeIn = 0.1, fadeOut = 0.3, spin = 300, bright = 1.3, t0 = 0.3, z = 0 })
	Kit.after(0.28, function()
		pillar(g, 11, 3.4, c, 0.1, 0.35, { bright = 1.9, le = 0.6, transp = { 0.15, 0.35, 0.8, 1 } })
		Kit.emit(g + V3(0, 1.5, 0), { tex = "smoke_a", n = 5, box = V3(3, 2, 3), life = { 0.6, 1.0 }, size = { 2.4, 4.2, 4.6 }, color = BLACK, li = 0.1, speed = { 2, 5 }, spread = 30, rotSpeed = { -30, 30 }, z = -1 })
		Kit.emit(g + V3(0, 1.5, 0), { tex = "runes", n = 5, box = V3(3, 1, 3), life = { 0.7, 1.1 }, size = { 0.8, 1.0, 0 }, color = Kit.hot(c, 0.3), bright = 2, le = 0.6, speed = { 2, 4 }, spread = 15, rot = { -15, 15 }, transp = { 0, 0, 1 } })
		starFlash(g + V3(0, 2.8, 0), 2.2, c)
		popRing(g + V3(0, 2.8, 0), 3, Kit.hot(c, 0.5))
		Kit.flash(g + V3(0, 2.8, 0), c, 14, 0.1, 2.5)
	end)
end

-- 차원문: 2.4초 동안 도는 문(세로로 선 소용돌이 두 겹 + 빨려 드는 빛)
function N.portal(pos: Vector3, dir: Vector3, color: Color3?)
	local c = color or Fx.COLORS.arcane
	local at = groundOf(pos) + V3(0, 4.2, 0)
	local cf = CFrame.lookAt(at, at + flatDir(dir)) * CFrame.Angles(math.rad(-90), 0, 0)
	local life = 2.4
	Kit.plane("swirl", cf, 9.5, c, { life = life, fadeIn = 0.25, fadeOut = 0.4, spin = 200, from = 0.15, grow = 1, bright = 1.9, double = true })
	Kit.plane("swirl", cf * CFrame.new(0, 0.06, 0), 6.5, Kit.hot(c, 0.6), { life = life, fadeIn = 0.25, fadeOut = 0.4, spin = -330, from = 0.15, grow = 1, bright = 2.2, double = true })
	Kit.plane("ring", cf * CFrame.new(0, -0.06, 0), 9.8, Kit.hot(c, 0.4), { life = life, fadeIn = 0.3, fadeOut = 0.4, from = 0.15, grow = 1, bright = 2, double = true })
	Kit.emit(at, {
		tex = "spark", rate = 26, dur = life - 0.4, box = V3(9, 9, 9), shape = "Sphere", inout = "Inward", style = "Surface", spread = 0, life = { 0.22, 0.3 },
		size = { 0.5, 0.8, 0.3 }, color = { c, Kit.hot(c, 0.5) }, bright = 2.5, le = 0.6, speed = { 13, 16 }, orient = "VelocityParallel", rot = { 0, 0 }, delay = 0.3,
	})
	local l = Kit.flash(at, c, 16, life, 1.6)
	Kit.tween(l, 0.4, { Brightness = 0 }, nil, nil, life - 0.4)
end

-- 예고 시연: 부채꼴 → 터짐 / 직선 → 광선
function N.telegraph_cone(pos: Vector3, dir: Vector3, deg: number?)
	local g = groundOf(pos)
	local c = Color3.fromRGB(255, 90, 70)
	local f = flatDir(dir)
	Fx.cone(g, f, 15, deg or 90, c, 1.2, 0.25)
	Kit.after(1.2, function()
		local half = math.rad((deg or 90) / 2)
		for i = -1, 1 do
			local a = i * half * 0.6
			local dd = CFrame.Angles(0, a, 0):VectorToWorldSpace(f)
			Fx.explosion(g + dd * 9 + V3(0, 2, 0), 4.5, c, 0.5, "fire")
		end
	end)
end

function N.telegraph_line(pos: Vector3, dir: Vector3, w: number?)
	local g = groundOf(pos)
	local c = Color3.fromRGB(255, 90, 70)
	local f = flatDir(dir)
	Fx.lane(g, g + f * 28, w or 4.5, c, 1.2, 0.25)
	Kit.after(1.2, function()
		Fx.beam(g + V3(0, 2.2, 0), g + f * 28 + V3(0, 2.2, 0), 2.4, 2.4, c, 0.2, 0.3, "none")
	end)
end

-- 탄 · 상태 표시를 이름으로
for _, el in { "fire", "ice", "poison", "dark", "holy", "arcane", "earth", "water" } do
	N["projectile_" .. el] = function(pos: Vector3, dir: Vector3)
		local a = pos + V3(0, 2.6, 0) + dir * 2
		Fx.projectile(a, a + dir * 32, 55, Fx.COLORS[el], el, 3)
	end
end
for _, kind in Fx.AURAS do
	N["aura_" .. kind] = function(pos: Vector3, dir: Vector3)
		local p = Kit.part({ Transparency = 1, Size = V3(2, 2, 1), CFrame = CFrame.new(pos + V3(0, 3, 0)) })
		Fx.aura(p, kind, 2.5)
		Kit.kill(p, 4)
	end
end

-- 속성 폭발 · 충격파 · 예고를 이름으로
for el, col in Fx.COLORS do
	if el ~= "wind" then
		N["explosion_" .. el] = function(pos: Vector3, dir: Vector3, r: number?)
			Fx.explosion(groundOf(pos) + V3(0, 2.2, 0), r or 5, col, 0.6, el)
		end
		N["nova_" .. el] = function(pos: Vector3, dir: Vector3, r: number?)
			Fx.nova(groundOf(pos), r or 7, col, 0.5, el)
		end
		N["zone_" .. el] = function(pos: Vector3, dir: Vector3, r: number?)
			local g = groundOf(pos)
			Fx.zone(g, r or 6, col, 1.6, 0.25, el)
			Kit.after(1.6, function()
				Fx.explosion(g + V3(0, 2, 0), r or 6, col, 0.6, el)
			end)
		end
		N["beam_" .. el] = function(pos: Vector3, dir: Vector3)
			Fx.beam(pos + V3(0, 2.4, 0) + dir * 1.5, pos + V3(0, 2.4, 0) + dir * 30, 0.7, 0.7, col, 0.25, 0.3, el)
		end
	end
end

-- 시험장 목록(보기 좋은 순서)
Fx.order = {
	"explosion_none", "explosion_fire", "explosion_ice", "explosion_lightning", "explosion_poison", "explosion_dark", "explosion_holy",
	"explosion_earth", "explosion_water", "explosion_arcane", "explosion_blood",
	"nova_none", "nova_fire", "nova_ice", "nova_lightning", "nova_holy", "nova_dark", "nova_arcane", "nova_earth",
	"zone_fire", "zone_ice", "zone_lightning", "zone_dark", "zone_holy", "zone_poison",
	"telegraph_cone", "telegraph_line",
	"beam_none", "beam_fire", "beam_lightning", "beam_holy", "beam_arcane",
	"projectile_fire", "projectile_ice", "projectile_poison", "projectile_dark", "projectile_holy", "projectile_arcane", "projectile_earth", "projectile_water",
	"fire_pillar", "meteor", "ice_line", "lightning_strike", "chain_lightning", "poison_cloud", "dark_void", "holy_smite",
	"earth_line", "water_spout", "tornado", "ground_slam",
	"sword_wave", "slash_arc", "claw", "shield", "guard", "buff", "debuff", "stun", "charge", "teleport", "heal",
	"aura_burn", "aura_poison", "aura_freeze", "aura_bleed", "aura_shock", "aura_bless", "aura_curse", "aura_haste",
	"loot_beam", "spawn", "portal",
}

return Fx
