-- 강철바위 언덕의 하늘: 오로라와 눈(12-25 사용자). 원작에서 이 언덕은 3층이 한눈에 보이는 고지대이고, 여기서 「땅에서 은빛 빛 덩이가 떠올라 층이 밝아지는」 장면이 나온다
--   그 빛은 「사람들이 이해 못할 것 같다」 → 오로라와 눈으로, 「원작의 그 이쁜 장소에만」 → 언덕에서만 · 언덕에 가면 언제나
--   client/Floor3Fx 가 3층에 있는 동안 매 프레임 rise(언덕에 올라온 정도) → step 을 부른다. 올라갈수록 커튼이 한쪽부터 펼쳐지고 눈이 짙어지며, 내려가면 거꾸로 걷힌다
--   오로라  「여러 겹 쌓아서 최대한 이쁘고 화려하게」(12-25 사용자). 뒤에서 앞으로
--           번지는 빛 → 먼 커튼 → 앞 커튼 → 솟는 빛기둥 → 가운데 리본 → 머리 위를 도는 커튼 → 한 점으로 모이는 왕관 빛살 · 별가루 · 별똥별 · 눈밭에 비친 빛
--           커튼 그림은 얇은 빛의 막이 접히는 모양을 계산해 그린 열 장(tools/floor3_aurora.py). 두 벌의 빔이 앞뒤 장을 겹쳐 넘겨 커튼이 춤추고, 27초마다 밝은 물결이 하늘을 한 바퀴 돈다
--           빔은 안개를 탄다(안개 끝에서 사라짐) → 카메라를 따라다니는 하늘에 두고 거리를 안개 끝의 0.72 배로, 안개에 먹히는 만큼 밝기로 메움. 겉보기는 안 바뀐다
--           빔 그림: 붙임점 Y 축이 띠의 폭. 그림은 아랫단이 왼쪽이라 Y 를 아래로 둬야 바로 선다. 그림 한 장이 여러 마디에 걸침(TextureLength = tile + SetTextureOffset)
--   눈      실제 눈 크기. 가까운 눈송이는 하나하나 따로(빠르기 · 나풀거림 · 녹는 때와 시간), 나머지는 입자 · 공기에 뜬 빛가루
--   조명과 물빛은 look 을 Floor3Fx 가 섞고, 언덕 땅의 눈빛은 Config/Floor3.PALETTE 의 Limestone(이 층에서 언덕에만 쓰는 재질)
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Device = require(ReplicatedStorage.Shared.Device)
local Floor3 = require(ReplicatedStorage.Shared.Config.Floor3)
local VfxAssets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local Kit = require(script.Parent.VfxKit)

local AuroraFx = {}
local V2, V3, rgb, NR, NS, CS = Vector2.new, Vector3.new, Color3.fromRGB, NumberRange.new, NumberSequence.new, ColorSequence.new
local K, CK = NumberSequenceKeypoint.new, ColorSequenceKeypoint.new
local cos, sin, clamp = math.cos, math.sin, math.clamp
local PHONE = Device.PHONE
local ID = "rbxassetid://"
local TEX = {
	fold = { ID .. 90866652584467, ID .. 85722007100283, ID .. 135303029572537, ID .. 124752090814900, ID .. 136427249348157, ID .. 113050763539284, ID .. 88412412983494, ID .. 110625488975450, ID .. 110582511543335, ID .. 124256559330932 }, -- 접히며 흐르는 커튼(차례로 이어짐). tools/floor3_aurora.py
	glow = ID .. 137893263927310, ray = ID .. 79197286797146, crown = ID .. 105812157761099, floor = ID .. 84130498970547, -- 번지는 빛 · 솟는 빛기둥 · 머리 위 왕관 · 눈밭에 비친 빛
	flake = ID .. 72004501805064, -- 싸락눈 넷(2×2, 입자). 눈 그림은 tools/floor3_snow.py
	one = { ID .. 129213377506483, ID .. 136756106231324, ID .. 86482578975616, ID .. 128861050674212, ID .. 105699794364239, ID .. 102862313520961, ID .. 115394592987970, ID .. 137455689128615 }, -- 눈송이 하나씩: 1~4 결정 · 5~8 함박눈
}
if PHONE then -- 폰은 다섯 장만 받아 씀
	TEX.fold = { TEX.fold[1], TEX.fold[3], TEX.fold[5], TEX.fold[7], TEX.fold[9] }
end
AuroraFx.ART = { TEX.crown, TEX.floor, TEX.flake }
for _, id in if PHONE then {} else { TEX.glow, TEX.ray } do
	table.insert(AuroraFx.ART, id)
end
for _, set in { TEX.fold, TEX.one } do
	for _, id in set do
		table.insert(AuroraFx.ART, id)
	end
end

local function smooth(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

---------------------------------------------------------------- 얼마나 보이나
local show, now = 0, 0
-- want = 언덕에 올라온 정도 0~1(Floor3.auroraAt). 막 도착했을 때도 눈앞에서 펼쳐지도록 천천히 따라간다. 지금 보이는 정도를 돌려줌
function AuroraFx.rise(dt: number, want: number): number
	now += dt
	show += clamp(want - show, -dt / 5, dt / 8)
	return show
end

-- 오로라 빛이 청록 ↔ 보라로 천천히 오감: 둘레 밝기 · 위에서 내리는 빛 · 안개 · 물에 비친 색
local A1, A2 = rgb(106, 168, 170), rgb(132, 134, 190)
local T1, T2 = rgb(70, 182, 156), rgb(132, 112, 214)
local F1, F2 = rgb(28, 62, 78), rgb(46, 50, 90)
local W1, W2 = rgb(116, 255, 206), rgb(188, 156, 255)
function AuroraFx.look(): (Color3, Color3, Color3, Color3)
	local k = 0.5 + 0.5 * sin(now * 0.16 - 0.9)
	return A1:Lerp(A2, k), T1:Lerp(T2, k), F1:Lerp(F2, k), W1:Lerp(W2, k)
end

---------------------------------------------------------------- 오로라. 하늘 반지름을 1 로 본 자리
--   az 방위(도, 0 = +X · 90 = +Z) · ring 한 바퀴 이어진 커튼 · n 마디 수 · r 거리 · y 그림 맨 아래 높이(눈에 보이는 아랫단은 h 의 0.13 위) · h 키 · spin 도는 빠르기(도/초) · tile 한 마디에 그림을 얼마나 쓰나(그림의 가로세로 비가 지켜지게. ring 은 n × tile 이 정수)
--   fold 휘는 정도(크면 커튼이 카메라 쪽으로 곧게 뻗는 데가 생겨 날카로운 한 줄로 보임) · at 펼쳐지기 시작하는 때(보이는 정도 0~1) · more 폰에서는 뺌
--   겹마다: k 그림 · b 밝기 · go 옆으로 흐르는 빠르기(그림/초) · pace 한 장 넘기는 데 걸리는 초 · from 몇 번째 장부터 · c 오가는 두 빛깔(그림에 곱함)
local PLAIN, MINT, ROSE, LILAC, AQUA = rgb(255, 255, 255), rgb(176, 255, 214), rgb(255, 178, 236), rgb(214, 176, 255), rgb(170, 236, 255)
local BANDS = {
	-- 먼 커튼: 높고 푸르스름 · 보랏빛. 번지는 빛을 깔고 섬
	{ az = { 84, 336 }, n = 12, r = 1.02, y = 0.15, h = 0.80, fold = 0.07, seed = 31, tile = 0.28, at = 0.04, more = true, layers = { { k = "glow", b = 0.75, go = 0.001, c = { MINT, LILAC } }, { k = "fold", b = 1.0, go = -0.003, pace = 3.7, from = 4, c = { AQUA, LILAC } } } },
	{ az = { 276, 516 }, n = 12, r = 1.04, y = 0.15, h = 0.76, fold = 0.07, seed = 37, tile = 0.27, at = 0.12, more = true, layers = { { k = "glow", b = 0.75, go = -0.001, c = { LILAC, MINT } }, { k = "fold", b = 1.0, go = 0.003, pace = 3.5, from = 7, c = { LILAC, AQUA } } } },
	-- 앞 커튼: 가장 밝고 또렷한 주인공(서쪽 = 첨탑과 노을 위, 동쪽)
	{ az = { 98, 322 }, n = 12, r = 0.88, y = 0.105, h = 0.68, fold = 0.11, seed = 1, tile = 0.26, at = 0, layers = { { k = "fold", b = 1.7, go = 0.004, pace = 2.6, from = 0, c = { PLAIN, MINT } }, { k = "ray", b = 0.7, go = -0.009, c = { ROSE, PLAIN } } } },
	{ az = { 290, 502 }, n = 12, r = 0.92, y = 0.11, h = 0.64, fold = 0.11, seed = 7, tile = 0.26, at = 0.1, layers = { { k = "fold", b = 1.65, go = -0.004, pace = 2.8, from = 5, c = { MINT, PLAIN } }, { k = "ray", b = 0.7, go = 0.008, c = { PLAIN, ROSE } } } },
	-- 가운데 높이를 가로지르는 리본: 분홍 · 보라
	{ az = { 122, 296 }, n = 9, r = 0.66, y = 0.36, h = 0.52, fold = 0.075, seed = 13, tile = 0.22, at = 0.22, more = true, layers = { { k = "fold", b = 1.3, go = -0.006, pace = 2.3, from = 2, c = { ROSE, LILAC } } } },
	{ az = { -82, 104 }, n = 9, r = 0.70, y = 0.36, h = 0.50, fold = 0.075, seed = 23, tile = 0.22, at = 0.3, more = true, layers = { { k = "fold", b = 1.3, go = 0.006, pace = 2.4, from = 8, c = { LILAC, ROSE } } } },
	-- 머리 위를 천천히 도는 둥근 커튼: 밑에서 보면 빛이 한 점으로 모이는 왕관
	{ az = { 0, 360 }, ring = true, spin = 1.3, n = 9, r = 0.37, y = 0.56, h = 0.56, fold = 0.032, seed = 47, tile = 2 / 9, at = 0.3, layers = { { k = "fold", b = 1.35, go = 0.003, pace = 3.1, from = 6, c = { MINT, AQUA } } } },
}
local HEM = 0.72 -- 안개 끝의 몇 배 거리에 둘까. 가까울수록 위쪽 보랏빛이 살지만 먼 산과 첨탑 앞에 걸림
local GLOW_H, GLOW_MID = 662 / 512, (662 / 2 - 150) / 512 -- 번지는 빛 그림은 커튼보다 아래로 더 내려감(그림 만드는 코드의 여백 150)
local LAKE = 235 -- 눈밭에 비친 빛의 반지름(언덕 위 평평한 데)
local sky: any = nil

local function pin(parent: Instance): Attachment
	local a = Instance.new("Attachment")
	a.Parent = parent
	return a
end
local function ribbon(parent: Instance, a: Attachment, b: Attachment, tex: string, seg: number): Beam
	local m = Instance.new("Beam")
	m.Attachment0, m.Attachment1, m.Texture = a, b, tex
	m.TextureMode, m.TextureLength, m.TextureSpeed = Enum.TextureMode.Stretch, 1, 0
	m.LightEmission, m.LightInfluence, m.FaceCamera, m.Segments = 1, 0, false, seg
	m.CurveSize0, m.CurveSize1, m.Transparency, m.Enabled = 0, 0, NS(1), false
	m.Parent = parent
	return m
end
local function buildSky()
	local base = Kit.part({ Name = "Aurora", Transparency = 1, Size = Vector3.one })
	base.Parent = Workspace
	local bands, count = {}, 0
	for _, d in BANDS do
		if PHONE and d.more then
			continue
		end
		local b = { d = d, pts = {}, low = {}, beams = {} }
		for i = 0, d.n do
			b.pts[i] = pin(base)
		end
		for _, l in d.layers do
			if PHONE and l.k ~= "fold" then
				continue
			end
			local row = b.pts
			if l.k == "glow" then
				row = b.low
				for i = 0, d.n do
					row[i] = pin(base)
				end
			end
			for i = 0, d.n - 1 do
				for slot = 0, if l.k == "fold" then 1 else 0 do -- 커튼은 두 벌: 짝수째 장 · 홀수째 장
					local m = ribbon(base, row[i], row[i + 1], if l.k == "fold" then TEX.fold[1] else TEX[l.k], if PHONE then 6 else 10)
					m.TextureLength = d.tile
					count += 1
					table.insert(b.beams, { m = m, i = i, l = l, slot = slot, frame = -1, turn = count % 3 })
				end
			end
		end
		table.insert(bands, b)
	end
	-- 머리 위 왕관 빛살 두 장(서로 반대로 돎)
	local crown = {}
	for q = 1, if PHONE then 1 else 2 do
		local a, b = pin(base), pin(base)
		crown[q] = { a = a, b = b, m = ribbon(base, a, b, TEX.crown, 1) }
	end
	-- 눈밭에 비친 빛 두 장
	local at = Floor3.FIELDS.E.at
	local lake = Kit.part({ Name = "AuroraLake", Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(Floor3.ORIGIN + V3(at.X, Floor3.FIELDS.E.height + 2.35, at.Y)) })
	lake.Parent = base
	local pools = {}
	for q = 1, if PHONE then 1 else 2 do
		local a, b = pin(lake), pin(lake)
		local m = ribbon(lake, a, b, TEX.floor, 1)
		m.Width0, m.Width1, m.ZOffset = LAKE * 2, LAKE * 2, 0.6
		pools[q] = { a = a, b = b, m = m }
	end
	-- 별똥별
	local ma, mb = pin(base), pin(base)
	local meteor = ribbon(base, ma, mb, VfxAssets.tex.svd_needle.id, 1)
	meteor.FaceCamera, meteor.Brightness = true, 6
	-- 별가루: 하늘에 떠서 반짝이는 가는 네 갈래 빛
	local dust = {}
	for q, c in { CS(rgb(226, 255, 246), rgb(150, 244, 255)), CS(rgb(255, 226, 250), rgb(206, 164, 255)) } do
		local p = Kit.part({ Name = "StarDust", Transparency = 1, Size = V3(1150, 330, 1150) })
		p.Parent = base
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Rate = VfxAssets.tex.svd_glint_a.id, 0
		e.Shape, e.ShapeStyle, e.LockedToPart = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume, true
		e.Lifetime, e.Speed, e.Rotation, e.RotSpeed = NR(0.9, 2.8), NR(0, 1), NR(-12, 12), NR(-10, 10)
		e.LightEmission, e.LightInfluence, e.Brightness, e.Color = 1, 0, 7, c
		e.Size = NS({ K(0, 0), K(0.5, if q == 1 then 7 else 6, 3), K(1, 0) })
		e.Transparency = NS({ K(0, 1), K(0.35, 0.1), K(0.5, 0), K(0.65, 0.15), K(1, 1) })
		e.Parent = p
		dust[q] = { p = p, e = e }
	end
	-- 색을 조금 더 진하게
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "AuroraGrade"
	grade.Parent = Lighting
	sky = { base = base, bands = bands, crown = crown, lake = lake, pools = pools, meteor = { m = meteor, a = ma, b = mb, wait = 3 }, dust = dust, grade = grade, frame = 0 }
end

local function stepSky(dt: number, cam: CFrame, t: number)
	local eye = cam.Position
	local fog0, fog1 = Lighting.FogStart, Lighting.FogEnd
	local R = HEM * fog1
	local function clear(far: number): number -- 안개에 먹히고 남는 정도
		return clamp(1 - (far - fog0) / (fog1 - fog0), 0.12, 1)
	end
	sky.base.CFrame = CFrame.new(eye)
	sky.frame += 1
	local turn = sky.frame % 3 -- 폭 · 밝기 · 색은 세 번에 나눠서(한 초에 스무 번이면 충분)
	local sweep = (t % 27) / 7.5 * 1.3 - 0.15 -- 밝은 물결: 27초마다 북쪽에서 서쪽(첨탑 위)을 지나 한 바퀴
	for _, b in sky.bands do
		local d = b.d
		local P, E, H, C = {}, {}, {}, {}
		local least = 1
		for i = 0, d.n do
			local j, u = if d.ring then i % d.n else i, i / d.n
			local az = math.rad(d.az[1] + (d.az[2] - d.az[1]) * u + 40 * d.fold * sin(t * 0.13 + j * 1.3 + d.seed) + (d.spin or 0) * t)
			local r = d.r + d.fold * (sin(j * 1.9 + d.seed + t * 0.11) * 0.7 + sin(j * 0.83 + d.seed * 2 - t * 0.06) * 0.5)
			local y = d.y + 0.032 * sin(j * 1.27 + d.seed + t * 0.15) + 0.010 * sin(j * 2.3 + d.seed - t * 0.55)
			P[i] = V3(cos(az) * r, y, sin(az) * r) * R
			local open = smooth(d.at + u * 0.36, d.at + u * 0.36 + 0.3, show) -- 띠의 한쪽 끝에서 차례로 펼쳐지고, 걷힐 때는 거꾸로
			local lit = math.exp(-(((0.75 - az / 6.28319) % 1 - sweep) / 0.075) ^ 2) -- 밝은 물결이 지나는 자리
			local wave = clamp(0.70 + 0.9 * math.noise(j * 0.62 - t * 0.12, d.seed * 3.1, 0.3), 0.3, 0.9) -- 밝은 곳이 띠를 따라 흐름
			E[i] = math.min(1, wave * (1 + 0.9 * lit)) * (if d.ring then 1 else math.min(1, math.min(u, 1 - u) * 5)) * open
			H[i] = d.h * R * (0.30 + 0.70 * open) * (1 + 0.14 * lit) -- 빛이 솟아오르듯 키가 자람
			C[i] = clear((P[i] + V3(0, H[i] * 0.35, 0)).Magnitude)
			least = math.min(least, C[i])
		end
		for i = 0, d.n do
			local n = d.n
			local p, q = P[if d.ring then (i + 1) % n else math.min(n, i + 1)], P[if d.ring then (i - 1) % n else math.max(0, i - 1)]
			local T = ((p - q) * V3(1, 0, 1)).Unit -- 옆으로만 휘게: 커튼은 늘 곧게 섬(기울면 이웃한 폭이 겹쳐 밝은 금이 감)
			local Y = V3(0, -1, 0)
			local cf = CFrame.fromMatrix(P[i], T, Y, T:Cross(Y))
			b.pts[i].CFrame = cf + V3(0, H[i] / 2, 0)
			if b.low[i] then
				b.low[i].CFrame = cf + V3(0, H[i] * GLOW_MID, 0)
			end
			E[i] *= least / C[i] -- 멀어서 더 흐린 데에 맞추고 가까운 데는 덜 밝게: 마디 사이에 턱이 안 지게
		end
		for _, e in b.beams do
			if e.turn ~= turn then
				continue
			end
			local i, l, m = e.i, e.l, e.m
			local w = 1
			if l.pace then -- 앞 장이 옅어지는 만큼 다음 장이 짙어짐
				local p = t / l.pace + l.from
				local k = math.floor(p)
				local f = p - k
				if k % 2 ~= e.slot then
					k += 1
					w = f
				else
					w = 1 - f
				end
				if e.frame ~= k then
					e.frame = k
					m.Texture = TEX.fold[k % #TEX.fold + 1]
				end
			end
			local on = (E[i] + E[i + 1]) * w > 0.006
			m.Enabled = on
			if on then
				local len = ((P[i + 1] - P[i]) * V3(1, 0, 1)).Magnitude / 3
				local tall = if l.k == "glow" then GLOW_H else 1
				m.CurveSize0, m.CurveSize1 = len, len
				m.Width0, m.Width1 = H[i] * tall, H[i + 1] * tall
				m.Brightness = l.b / least
				m.Transparency = NS(1 - E[i] * w, 1 - E[i + 1] * w)
				local a, z = 0.5 + 0.5 * sin(t * 0.11 + d.seed + i * 0.7), 0.5 + 0.5 * sin(t * 0.11 + d.seed + (i + 1) * 0.7)
				m.Color = CS(l.c[1]:Lerp(l.c[2], a), l.c[1]:Lerp(l.c[2], z))
				m:SetTextureOffset((i * d.tile + t * l.go + d.seed * 0.37) % 1)
			end
		end
	end
	local full = smooth(0.35, 1, show)
	local beat = math.exp(-((sweep - 0.45) / 0.35) ^ 2) -- 밝은 물결이 도는 동안 왕관과 땅빛도 함께 밝아짐
	-- 왕관
	for q, c in sky.crown do
		local s, a = (if q == 1 then 0.82 else 0.62) * R, t * (if q == 1 then 0.016 else -0.027) + q * 1.7
		local X, Y, at = V3(cos(a), 0, sin(a)), V3(-sin(a), 0, cos(a)), V3(0, 0.86 * R, 0)
		c.a.CFrame, c.b.CFrame = CFrame.fromMatrix(at - X * s, X, Y), CFrame.fromMatrix(at + X * s, X, Y)
		c.m.Enabled = full > 0.01
		c.m.Width0, c.m.Width1 = s * 2, s * 2
		c.m.Brightness = (if q == 1 then 1.15 else 0.8) / clear(1.0 * R)
		c.m.Transparency = NS(1 - full * (0.55 + 0.12 * sin(t * 0.37 + q * 2) + 0.33 * beat))
		c.m.Color = CS(if q == 1 then PLAIN else ROSE)
	end
	-- 눈밭에 비친 빛
	for q, c in sky.pools do
		local a = t * (if q == 1 then 0.013 else -0.019) + q * 2.4
		local X, Y = V3(cos(a), 0, sin(a)), V3(-sin(a), 0, cos(a))
		c.a.CFrame, c.b.CFrame = CFrame.fromMatrix(X * -LAKE, X, Y), CFrame.fromMatrix(X * LAKE, X, Y)
		c.m.Enabled = full > 0.01
		c.m.Brightness = 0.75
		c.m.Transparency = NS(1 - full * (0.50 + 0.14 * sin(t * 0.29 + q * 2.6) + 0.30 * beat))
	end
	-- 별똥별: 몇 초에 한 번, 보고 있는 쪽 하늘에
	local s = sky.meteor
	s.wait -= dt
	if s.wait <= 0 and show > 0.6 then
		local yaw = math.atan2(cam.LookVector.Z, cam.LookVector.X) + (math.random() - 0.5) * 1.7
		local e0, side = clamp(math.asin(cam.LookVector.Y) + math.rad(math.random(8, 28)), 0.5, 1.1), if math.random() < 0.5 then -1 else 1
		local e1, yaw1 = e0 - math.rad(math.random(8, 16)), yaw + side * math.rad(math.random(22, 42))
		s.from, s.to = V3(cos(yaw) * cos(e0), sin(e0), sin(yaw) * cos(e0)), V3(cos(yaw1) * cos(e1), sin(e1), sin(yaw1) * cos(e1))
		s.at, s.dur, s.wait = 0, 0.6 + math.random() * 0.45, 4 + math.random() * 7
	end
	if s.at then
		s.at += dt / s.dur
		local f = s.at
		if f >= 1.45 then
			s.at = nil
			s.m.Enabled = false
		else
			local far = 0.8 * R
			s.b.Position, s.a.Position = s.from:Lerp(s.to, math.min(1, f)) * far, s.from:Lerp(s.to, clamp(f - 0.45, 0, 1)) * far
			s.m.Enabled = true
			s.m.Width0, s.m.Width1 = far * 0.001, far * 0.0065
			s.m.Brightness = 4.5 / clear(far)
			s.m.Transparency = NS({ K(0, 1), K(0.7, 1 - 0.6 * smooth(0, 0.2, f) * (1 - smooth(0.95, 1.45, f))), K(1, 1 - smooth(0, 0.2, f) * (1 - smooth(0.95, 1.45, f))) })
			s.m.Color = CS(rgb(150, 220, 255), rgb(240, 252, 255))
		end
	end
	for q, c in sky.dust do
		c.p.CFrame = CFrame.new(eye + V3(0, 0.62 * R, 0))
		c.e.Rate = (if PHONE then 9 else 26) * full * (1 + 0.8 * beat)
	end
	sky.grade.Saturation, sky.grade.Contrast = 0.12 * full, 0.05 * full
end

---------------------------------------------------------------- 눈. 실제 눈 크기로, 눈송이마다 다 다르게(12-25 사용자 「작고 실제 눈 크기로」「떨어지는 속도 녹는 시간 이런 거 신경 써서」)
--   가까운 눈송이(NEAR 안)는 얇은 판을 하나하나 따로 움직인다: 크기 · 빠르기 · 나풀거리는 폭과 박자 · 구르기 · 언제 어디서 녹기 시작해 얼마나 걸려 녹는지가 모두 다름
--     셋에 하나쯤은 내려오다 허공에서, 나머지는 땅 · 바위 · 지붕에 내려앉아 누운 채로 사르르 녹음. 물에 닿으면 바로 사라짐. 판이라 횃불 · 손불 빛을 받음
--   그 사이를 채우는 싸락눈과 먼 눈은 입자(수명 · 빠르기 폭을 넓게, 뒤로 갈수록 작아지며 사라짐)
local NEAR, COUNT = 24, if PHONE then 130 else 560 -- 화면이 버거우면 stepSnow 가 알아서 줄임
local SLOW, FAST = if PHONE then 1 / 24 else 1 / 42, if PHONE then 1 / 28 else 1 / 54
local rng = Random.new()
local function between(r: { number }, k: number?): number
	return r[1] + (r[2] - r[1]) * (k or rng:NextNumber())
end
local FLAKES = { -- tex 그림 · s 지름 · v 떨어지는 빠르기 · sway 나풀거리는 폭 · beat 그 박자 · tilt 기우는 정도(rad, 없으면 데굴데굴) · w 섞는 몫
	{ tex = { 1, 2, 3, 4 }, s = { 0.07, 0.145 }, v = { 1.4, 3.3 }, sway = { 0.25, 0.9 }, beat = { 0.8, 2.1 }, tilt = { 0.55, 1.25 }, w = 0.42 }, -- 홑결정: 가벼워서 나풀나풀
	{ tex = { 5, 6, 7, 8 }, s = { 0.085, 0.185 }, v = { 2.5, 5.6 }, sway = { 0.3, 1.2 }, beat = { 0.4, 1.1 }, w = 0.36 }, -- 여럿이 엉긴 함박눈: 크고 빠르게
	{ tex = { 5, 6, 7, 8 }, s = { 0.045, 0.08 }, v = { 1.8, 4.4 }, sway = { 0.1, 0.5 }, beat = { 0.7, 1.9 }, w = 0.22 }, -- 자잘한 알갱이
}
local WATER_Y = 1 -- 이보다 낮은 땅은 물속(3층 물 높이 0.45~0.95, 평지 2)
local snow: any = nil

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
local function born(f: any, c: Vector3, t: number, anywhere: boolean) -- anywhere = 하늘 아무 높이에서나(처음 채울 때 · 뛰어서 벗어난 것)
	local pick, kind = rng:NextNumber(), FLAKES[3]
	for _, q in FLAKES do
		if pick < q.w then
			kind = q
			break
		end
		pick -= q.w
	end
	local size = rng:NextNumber() ^ 1.5 -- 작은 것이 많게
	f.s = between(kind.s, size)
	f.v = between(kind.v, 0.55 * size + 0.45 * rng:NextNumber()) -- 큰 것이 대체로 빠르지만 저마다
	local a, d = rng:NextNumber(0, 6.283), math.sqrt(rng:NextNumber()) * NEAR
	f.x, f.z = c.X + cos(a) * d, c.Z + sin(a) * d
	f.y = c.Y + (if anywhere then rng:NextNumber(-5, 15) else rng:NextNumber(12, 17))
	f.ax, f.az = between(kind.sway), between(kind.sway)
	f.b1, f.b2, f.b3 = between(kind.beat), between(kind.beat), between(kind.beat) * 1.3
	f.p1, f.p2, f.p3 = rng:NextNumber(0, 6.283), rng:NextNumber(0, 6.283), rng:NextNumber(0, 6.283)
	f.tilt = if kind.tilt then between(kind.tilt) else nil
	f.spin = rng:NextNumber(-1.6, 1.6)
	f.wind = rng:NextNumber(0.5, 1.4)
	f.age, f.m, f.landed = 0, 0, false
	f.melt = if rng:NextNumber() < 0.36 then rng:NextNumber(1.6, 7.5) else math.huge -- 허공에서 녹는 것
	f.dur = between({ 0.9, 3.4 }, rng:NextNumber() ^ 1.4) -- 녹는 데 걸리는 시간
	f.fade = rng:NextNumber(0.4, 1.1)
	f.hold, f.popped = 0, false
	local hit = Workspace:Raycast(V3(f.x, f.y, f.z), V3(0, -70, 0), ray)
	f.g = if hit then hit.Position.Y else f.y - 70
	f.up = if hit then hit.Normal else V3(0, 1, 0)
	f.roof = anywhere and Workspace:Raycast(V3(f.x, f.y, f.z), V3(0, 60, 0), ray) ~= nil -- 지붕 · 처마 밑이면 안 보이게
	if f.g < Floor3.ORIGIN.Y + WATER_Y then
		f.g, f.up, f.wet = Floor3.ORIGIN.Y + WATER_Y - 0.1, V3(0, 1, 0), true
	else
		f.wet = false
	end
	f.p.TextureID = TEX.one[kind.tex[rng:NextInteger(1, #kind.tex)]]
	f.p.Size = V3(f.s, f.s, 0.001)
	f.p.Transparency = 1
	f.seen = 1
end

local function emit(box: BasePart, tex: string, sheet: boolean, o: any): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = tex
	if sheet then
		e.FlipbookLayout, e.FlipbookMode, e.FlipbookFramerate, e.FlipbookStartRandom = Enum.ParticleFlipbookLayout.Grid2x2, Enum.ParticleFlipbookMode.Loop, NR(0), true
	end
	e.Shape, e.ShapeStyle, e.EmissionDirection = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume, Enum.NormalId.Bottom
	e.LightInfluence, e.Rotation = 0, NR(0, 360)
	for k, v in o do
		(e :: any)[k] = v
	end
	e.Parent = box
	return e
end
local WHITE = CS(rgb(244, 250, 255), rgb(206, 224, 250))
local function buildSnow()
	local f = Instance.new("Folder")
	f.Name = "Snowfall"
	f.Parent = Workspace
	local function box(size: Vector3): Part
		local p = Kit.part({ Name = "Snow", Transparency = 1, Size = size })
		p.Parent = f
		return p
	end
	-- 입자: s 크기, thin 가장 또렷할 때의 투명도. 끝의 40% 동안 작아지며 스르르 사라짐
	local function fine(b: BasePart, s: number, ds: number, thin: number, o: any): ParticleEmitter
		o.LightEmission, o.Brightness, o.Color = 0.2, 1.05, WHITE
		o.Transparency = NS({ K(0, 1), K(0.08, thin), K(0.55, thin), K(0.85, (1 + thin) / 2), K(1, 1) })
		o.Size = NS({ K(0, s * 0.8, ds * 0.6), K(0.1, s, ds), K(0.6, s, ds), K(1, s * 0.25, 0) })
		return emit(b, TEX.flake, true, o)
	end
	local near, mid, far = box(V3(110, 32, 110)), box(V3(210, 46, 210)), box(V3(640, 130, 640))
	local spark, sparks = box(Vector3.one), {}
	for i = 1, 8 do -- 녹는 순간의 반짝임(자리를 옮겨 가며 터뜨림)
		local at = Instance.new("Attachment")
		at.Parent = spark
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Enabled = VfxAssets.tex.svd_glint_a.id, false
		e.Lifetime, e.Speed, e.SpreadAngle, e.Acceleration = NR(0.3, 0.9), NR(0, 0.3), V2(180, 180), V3(0, -0.4, 0)
		e.LightEmission, e.LightInfluence, e.Brightness = 1, 0, 2.4
		e.Color = CS(rgb(214, 246, 255), rgb(176, 190, 255))
		e.Size = NS({ K(0, 0.03), K(0.25, 0.17, 0.07), K(1, 0) })
		e.Transparency = NS({ K(0, 1), K(0.2, 0.15), K(0.5, 0.35), K(1, 1) })
		e.Parent = at
		sparks[i] = { at = at, e = e }
	end
	snow = { folder = f, near = near, mid = mid, far = far, flakes = {}, src = ReplicatedStorage:FindFirstChild("DungeonFx") and ReplicatedStorage.DungeonFx:FindFirstChild("F3Flake"), sparks = sparks, turn = 1, frame = 0, avg = 1 / 60, quality = 1, list = {
		{ 240, fine(near, 0.062, 0.028, 0.12, { Lifetime = NR(2.6, 11), Speed = NR(1.2, 3.5), SpreadAngle = V2(24, 24), Acceleration = V3(0.16, 0, 0.1), RotSpeed = NR(-60, 60) }) }, -- 느리게 떠 내리는 싸락눈
		{ 200, fine(near, 0.085, 0.035, 0.08, { Lifetime = NR(2.2, 8.5), Speed = NR(3, 6.6), SpreadAngle = V2(9, 9), Acceleration = V3(0.22, 0, -0.06), RotSpeed = NR(-40, 40) }) }, -- 빠르게 내리는 것
		{ 360, fine(mid, 0.13, 0.055, 0.1, { Lifetime = NR(4, 13), Speed = NR(2.2, 6.6), SpreadAngle = V2(14, 14), Acceleration = V3(0.2, 0, 0.05), RotSpeed = NR(-30, 30) }) }, -- 중간 거리
		{ 180, fine(far, 0.42, 0.17, 0.25, { Lifetime = NR(8, 17), Speed = NR(4.5, 11), SpreadAngle = V2(8, 8) }) }, -- 먼 눈발
		-- 공기에 뜬 빛가루: 오로라 색으로 깜빡임
		{ 38, emit(near, VfxAssets.tex.svd_dot.id, false, { Lifetime = NR(2, 5), Speed = NR(0.3, 1.2), SpreadAngle = V2(180, 180), LightEmission = 1, Brightness = 2.4, Color = CS({ CK(0, rgb(120, 255, 214)), CK(0.5, rgb(150, 200, 255)), CK(1, rgb(224, 150, 255)) }), Transparency = NS({ K(0, 1), K(0.15, 0.05), K(0.3, 0.8), K(0.45, 0), K(0.6, 0.85), K(0.78, 0.1), K(1, 1) }), Size = NS({ K(0, 0.055, 0.022), K(1, 0.045, 0.02) }) }) },
	} }
end

local function stepSnow(dt: number, cam: CFrame, t: number)
	local k = smooth(0.08, 0.85, show)
	if snow.k ~= k then
		snow.k = k
		for _, n in snow.list do
			n[2].Rate = n[1] * k * (if PHONE then 0.35 else 1)
		end
	end
	local look = cam.LookVector * V3(1, 0, 1)
	local p = cam.Position + look * 18
	snow.near.CFrame = CFrame.new(p + V3(0, 15, 0))
	snow.mid.CFrame = CFrame.new(p + look * 40 + V3(0, 24, 0))
	snow.far.CFrame = CFrame.new(cam.Position + V3(0, 70, 0))
	-- 눈송이 하나하나
	local c = cam.Position + look * 9
	local wx, wz = 2.6 * math.noise(t * 0.17, 3.7), 2.6 * math.noise(t * 0.14, 9.2) -- 천천히 바뀌는 바람
	snow.avg += (dt - snow.avg) * 0.04 -- 화면이 느려지면 눈송이 수를 줄이고, 넉넉해지면 되돌림
	if snow.avg > SLOW then
		snow.quality = math.max(0.3, snow.quality - dt * 0.25)
	elseif snow.avg < FAST then
		snow.quality = math.min(1, snow.quality + dt * 0.08)
	end
	local alive = math.floor(COUNT * k * snow.quality + 0.5)
	if snow.src and #snow.flakes < alive then -- 한꺼번에 만들면 화면이 멈칫하므로 조금씩
		local ch = Players.LocalPlayer.Character
		ray.FilterDescendantsInstances = { ch or snow.folder, snow.folder }
		for _ = 1, math.min(24, alive - #snow.flakes) do
			local p = snow.src:Clone()
			p.Name = "Flake"
			p.Transparency = 1
			p.CFrame = CFrame.new(0, -400, 0)
			p.Parent = snow.folder
			table.insert(snow.flakes, { p = p, idle = true })
		end
	end
	local eye = cam.Position
	local parts, cfs, n = {}, {}, 0
	local pops = 0
	local step = math.min(dt, 0.1)
	snow.frame += 1
	for i, f in snow.flakes do
		if f.idle then
			if i > alive then
				continue
			end
			f.idle = false
			born(f, c, t, k > 0.6) -- 내리기 시작할 때는 위에서부터
		end
		f.hold += step
		local ex, ey, ez = f.x - eye.X, f.y - eye.Y, f.z - eye.Z
		local away = ex * ex + ey * ey + ez * ez
		if away > 170 and (i + snow.frame) % 2 == 0 then -- 13 넘게 떨어진 것은 한 프레임씩 걸러서
			continue
		end
		local dt = f.hold
		f.hold = 0
		f.age += dt
		local slow = 1
		if f.m > 0 then -- 녹는 중
			f.m += dt / f.dur
			slow = if f.landed then 0 else 1 - 0.55 * f.m
		elseif f.age > f.melt then
			f.m = 0.001
		end
		if not f.landed then
			local breeze = f.wind * (1 + 0.5 * sin(f.x * 0.21 + t * 0.6))
			f.x += wx * breeze * dt
			f.z += wz * breeze * dt
			f.y -= f.v * slow * (0.8 + 0.2 * sin(f.age * f.b2 * 2.1 + f.p3)) * dt
			if f.y <= f.g + 0.04 then -- 내려앉음: 누운 채로 녹음
				f.landed = true
				f.y = f.g + 0.04
				if f.m == 0 then
					f.m = 0.001
				end
				f.dur = if f.wet then 0.3 else f.dur * rng:NextNumber(0.6, 1.5)
			end
		end
		local dx, dz = f.x - c.X, f.z - c.Z
		if f.m >= 1 or dx * dx + dz * dz > (NEAR + 6) ^ 2 or f.y < c.Y - 40 then
			if i > alive then
				f.idle = true
				f.p.Transparency = 1
				f.p.CFrame = CFrame.new(0, -400, 0)
			else
				born(f, c, t, f.m < 1)
			end
			continue
		end
		-- 모습
		local cf
		if f.landed then
			cf = CFrame.lookAt(V3(f.x, f.y, f.z), V3(f.x, f.y, f.z) + f.up) * CFrame.Angles(0, 0, f.p1)
		else
			local x = f.x + f.ax * sin(f.age * f.b1 + f.p1) * math.min(1, f.y - f.g)
			local z = f.z + f.az * sin(f.age * f.b2 + f.p2) * math.min(1, f.y - f.g)
			cf = CFrame.new(x, f.y, z) * (if f.tilt
				then CFrame.Angles(1.5708 + f.tilt * sin(f.age * f.b3 + f.p3), 0.5 * sin(f.age * f.b1 * 0.8 + f.p2), f.p1 + f.age * f.spin)
				else CFrame.Angles(f.p1 + f.age * f.spin * 1.4, f.p2 + f.age * f.b3, f.p3))
		end
		n += 1
		parts[n], cfs[n] = f.p, cf
		local want = 0.02 + 0.98 * math.max(1 - f.age / f.fade, 0)
		if away < 40 then -- 눈앞(6 안)을 스치는 것은 커 보이므로 흐리게
			want = math.max(want, 1 - smooth(8, 40, away))
		end
		if f.roof then
			want = 1
		end
		if f.m > 0 then
			local e = f.m * f.m * (3 - 2 * f.m)
			want = math.max(want, 0.02 + 0.98 * f.m ^ 1.3)
			local s = f.s * (1 - 0.62 * e)
			f.p.Size = V3(s, s, 0.001)
			if not f.popped and f.m > 0.45 then -- 물방울이 되며 반짝
				f.popped = true
				if pops < 3 and dx * dx + dz * dz < 300 and rng:NextNumber() < 0.45 then
					pops += 1
					local q = snow.sparks[snow.turn]
					snow.turn = snow.turn % #snow.sparks + 1
					q.at.WorldPosition = cf.Position
					q.e:Emit(rng:NextInteger(1, 3))
				end
			end
		else
			f.popped = false
		end
		if math.abs(want - f.seen) > 0.01 then
			f.seen = want
			f.p.Transparency = want
		end
	end
	if n > 0 then
		Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

---------------------------------------------------------------- 밖에서 부르는 것
function AuroraFx.step(dt: number, cam: CFrame)
	if show > 0.003 then
		if not sky then
			buildSky()
			buildSnow()
		end
		stepSky(dt, cam, now)
		stepSnow(dt, cam, now)
	elseif sky then
		AuroraFx.clear()
	end
end

function AuroraFx.clear()
	show = 0
	if sky then
		sky.base:Destroy()
		sky.grade:Destroy()
		snow.folder:Destroy()
		sky, snow = nil, nil
	end
end

return AuroraFx
