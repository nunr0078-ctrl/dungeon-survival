-- 정수 강화의 후광·바닥 문양·떠오르는 돌(12-24 사용자 「더 좋게, 좀 더 화려하고 레이어도 여러 겹으로, 최종 콘텐츠잖아」)
--   그림 세 장(tools/essence_halo.py, 신전 장미창 모양): a 바깥 테 · b 꽃창살 · c 빛살 — 따로 돌고 따로 열려서 겹이 보인다
--   back(정수 뒤 후광) · floor(제단 둘레 바닥 문양) · rubble(떠오르는 돌). 값은 EssenceStage 의 장면 값 v 로 움직임
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VfxAssets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local Kit = require(script.Parent.VfxKit)
local Sfx = require(script.Parent.Sfx)

local Halo = {}
local V3 = Vector3.new
local WHITE = Color3.new(1, 1, 1)
local rgb = Color3.fromRGB
local rng = Random.new()

Halo.IMAGES = { ess_halo_a = "rbxassetid://75693864527279", ess_halo_b = "rbxassetid://122758157031729", ess_halo_c = "rbxassetid://108027787457920" }
for name, id in Halo.IMAGES do -- 이펙트 판(Kit.plane)에서도 쓰게. 접속할 때 모두 받는 표(VfxAssets)에는 안 넣고 신전 앞에서 받음(EssenceOrb.warm)
	(VfxAssets.tex :: any)[name] = { id = id, px = 1024 }
end

local function approach(now: number, to: number, rate: number, dt: number): number
	return now + (to - now) * (1 - math.exp(-rate * dt))
end

-- 빛나는 판 한 장(앞뒤로 보임)
local function disc(parent: Instance, tex: string, z: number): any
	local p = Kit.part({ Transparency = 1, Size = V3(1, 0.02, 1), CFrame = CFrame.new(0, -500, 0) })
	local guis, imgs = {}, {}
	for _, face in { Enum.NormalId.Top, Enum.NormalId.Bottom } do
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.CanvasSize = face, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(1024, 1024)
		g.LightInfluence, g.ZOffset = 0, z
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency, i.Size, i.Image, i.ImageTransparency = 1, UDim2.fromScale(1, 1), Halo.IMAGES[tex], 1
		i.Parent = g
		g.Parent = p
		table.insert(guis, g)
		table.insert(imgs, i)
	end
	p.Parent = parent
	local me = {}
	function me.set(cf: CFrame, size: number, col: Color3, show: number, bright: number, rot: number)
		local on = show > 0.004
		for n, g in guis do
			g.Enabled = on
			if on then
				g.Brightness = bright
				imgs[n].ImageColor3, imgs[n].ImageTransparency = col, 1 - math.min(1, show)
				imgs[n].Rotation = if n == 1 then rot else -rot
			end
		end
		if on then
			p.Size = V3(size, 0.02, size)
			p.CFrame = cf
		end
	end
	return me
end

local FACE = CFrame.Angles(math.rad(-90), 0, 0) -- 판의 윗면이 카메라를 보게

---------------------------------------------------------------- 정수 뒤 후광
-- { 그림, 지름, 도는 빠르기(도/초), 진하기, 밝기, 여는 차례, 뒤로 물러난 거리 }
local BACK = {
	{ "ess_halo_c", 6.6, 7, 0.85, 1.5, 0, 1.5 },
	{ "ess_halo_b", 4.9, -13, 0.8, 1.9, 0.12, 1.3 },
	{ "ess_halo_a", 6.3, 9, 0.9, 2.1, 0.3, 1.7 },
	{ "ess_halo_c", 4.2, -22, 0.55, 1.6, 0.4, 1.1 },
}
function Halo.back(parent: Instance): any
	local list = {}
	for i, d in BACK do
		list[i] = { d = d, disc = disc(parent, d[1], 0.1 * i), rot = rng:NextNumber(0, 360), axis = V3(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), 0).Unit, away = rng:NextUnitVector() }
	end
	local open, light = 0, 0
	local me = {}
	-- s: { halo 열림 0~1 · haloL 세기 · haloSpin 빠르기 · fling 겹이 흩어짐(0 = 제자리) }
	function me.step(at: Vector3, cam: Vector3, colors: { Color3 }, s: any, dt: number)
		open = approach(open, s.halo, if s.halo > open then 7 else 5, dt)
		light = approach(light, s.haloL, 14, dt)
		local face = CFrame.lookAt(at, cam)
		local f = s.fling
		for i, e in list do
			local d = e.d
			e.rot += d[3] * s.haloSpin * dt
			local u = math.clamp(open * 1.45 - d[6], 0, 1)
			local k = 1 - (1 - u) ^ 3
			local size = d[2] * (0.5 + 0.5 * k) * (1 + 0.55 * f)
			local cf = face * CFrame.new(0, 0, d[7])
			if f > 0.001 then -- 흩어짐: 겹마다 다른 쪽으로 기울며 멀어진다
				cf = cf * CFrame.new(e.away * f * 1.4) * CFrame.fromAxisAngle(e.axis, f * 1.25)
			end
			e.disc.set(cf * FACE, size, colors[i], k * light * d[4] * (1 - f) ^ 1.4, d[5], e.rot)
		end
	end
	return me
end

---------------------------------------------------------------- 제단 둘레 바닥 문양: 빛 씨앗이 꽂힐 때마다 안쪽부터 한 겹씩 켜진다
local FLOOR = { -- { 그림, 지름, 높이, 도는 빠르기, 진하기 }
	{ "ess_halo_b", 5.6, 0.27, 6, 0.85 },
	{ "ess_halo_a", 8.0, 0.28, -5, 0.9 },
	{ "ess_halo_a", 12.4, 0.14, 3.5, 0.85 },
}
function Halo.floor(parent: Instance, R: Vector3): any
	local list = {}
	for i, d in FLOOR do
		list[i] = { d = d, disc = disc(parent, d[1], 0), rot = 40 * i, lit = 0, pop = 0 }
	end
	local flash = disc(parent, "ess_halo_c", 0.05)
	local me = {}
	-- s: { sigil 켜진 겹 수 0~3 · sigilL 번쩍 0~1 · haloSpin }
	function me.step(colors: { Color3 }, s: any, dt: number)
		for i, e in list do
			local to = math.clamp(s.sigil - (i - 1), 0, 1)
			if to > e.lit + 0.3 and e.pop < 0.05 then -- 막 켜지는 순간 한 번 부풀었다 앉음
				e.pop = 1
			end
			e.lit = approach(e.lit, to, if to > e.lit then 16 else 5, dt)
			e.pop = math.max(0, e.pop - dt * 3.4)
			e.rot += e.d[4] * (0.6 + s.haloSpin) * dt
			local show = (if i == 1 then 0.12 else 0) + e.lit * (0.62 + 0.38 * math.max(e.pop, s.sigilL)) * e.d[5]
			e.disc.set(CFrame.new(R + V3(0, e.d[3], 0)), e.d[2] * (1 + 0.05 * e.pop * e.pop + 0.05 * s.sigilL), colors[i], show, 1.3 + 1.6 * math.max(e.pop, s.sigilL), e.rot)
		end
		flash.set(CFrame.new(R + V3(0, 0.29, 0)), 10 + 3 * (1 - s.sigilL), colors[1], s.sigilL * 0.7, 1.8, list[1].rot)
	end
	return me
end

---------------------------------------------------------------- 떠오르는 돌: 기운이 찰수록 바닥의 돌 부스러기가 떠오르고, 끊기면 떨어진다
function Halo.rubble(parent: Instance, R: Vector3, n: number): any
	local list = {}
	for i = 1, n do
		local a = i / n * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
		local r = rng:NextNumber(2.0, 4.6)
		if math.cos(a - math.pi * 1.5) > 0.9 and r < 3 then -- 제단 바로 앞(카메라 쪽)은 비움
			r += 1.6
		end
		local name = if i % 2 == 0 then "shard_a" else "shard_b"
		local base = Kit.base(name)
		local long = rng:NextNumber(0.12, 0.42) * (if i % 5 == 0 then 1.5 else 1)
		local k = long / math.max(base.X, base.Y, base.Z) / Kit.TONE.size
		local m = Kit.mesh(name, CFrame.new(R), V3(k * rng:NextNumber(0.8, 1.2), k, k * rng:NextNumber(0.6, 1)), rgb(112, 108, 124), { material = Enum.Material.Slate })
		if m then
			m.Color, m.CastShadow = rgb(112, 108, 124), false
			m.Parent = parent
			table.insert(list, {
				m = m, a = a, r = r, h = rng:NextNumber(0.8, 4.4) * (1.25 - r / 9), y = 0, vy = 0, out = 0, vo = 0, rest = (if r < 4.2 then 0.24 else 0.12) + long * 0.22,
				rot = CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), axis = rng:NextUnitVector(), spin = rng:NextNumber(0.4, 1.6), seed = rng:NextNumber(0, 99), long = long,
			})
		end
	end
	local clock = 0
	local me = {}
	-- 마지막 빛이 떨어질 때 밖으로 확 밀림
	function me.blast(k: number)
		for _, e in list do
			e.vo += rng:NextNumber(2.4, 5) * k
			e.vy += rng:NextNumber(1, 4) * k
		end
	end
	-- s: { float 0~1 · whirl 도는 빠르기 · gather 모임 0~1 · time }
	function me.step(s: any, dust: Color3, dt: number)
		dt *= s.time
		clock += dt
		for _, e in list do
			local want = s.float * e.h
			if want >= e.y then
				e.y = approach(e.y, want, 1.9, dt) + math.max(0, e.vy) * dt
				e.vy = math.max(0, e.vy - 8 * dt)
			else
				e.vy -= 24 * dt
				e.y += e.vy * dt
				if e.y <= want then
					if want < 0.02 and e.vy < -3 then -- 툭 떨어짐
						if e.long > 0.3 then
							Sfx.layer("rubble", R, { vol = 0.35, pitch = rng:NextNumber(1.1, 1.4), gap = 0.05 })
						end
						Kit.emit(V3(R.X + math.cos(e.a) * (e.r + e.out), R.Y + e.rest, R.Z + math.sin(e.a) * (e.r + e.out)), { tex = "ig_dust", n = 1, life = { 0.3, 0.5 }, size = { 0.2, 0.7 }, color = dust, li = 0.5, transp = { 0.6, 0.75, 1 }, speed = { 0.4, 1.2 }, spread = 70, fps = 16 })
					end
					e.y, e.vy = want, 0
				end
			end
			e.vo *= math.exp(-3.2 * dt)
			e.out = (e.out + e.vo * dt) * math.exp(-0.5 * dt)
			e.a += s.whirl * dt * (3.4 / e.r)
			local lift = math.clamp(e.y / 0.5, 0, 1)
			e.rot = CFrame.fromAxisAngle(e.axis, e.spin * (lift + math.abs(s.whirl) * 0.6) * dt) * e.rot
			local r = (e.r + e.out) * (1 - 0.35 * s.gather * lift)
			local bob = math.sin(clock * 1.6 + e.seed) * 0.07 * lift
			e.m.CFrame = CFrame.new(R + V3(math.cos(e.a) * r, e.rest + e.y + bob, math.sin(e.a) * r * 0.86)) * e.rot
		end
	end
	return me
end

---------------------------------------------------------------- 후광·바닥 문양 색: 정수 색 + 흰금이 번갈아
function Halo.colors(P: any, now: Color3, gold: Color3, white: number): ({ Color3 }, { Color3 })
	local soft = now:Lerp(P.hot, 0.35):Lerp(WHITE, 0.4 * white)
	local warm = gold:Lerp(WHITE, 0.15 + 0.4 * white)
	return { now, soft, warm, warm }, { soft, warm, now }
end

return Halo
