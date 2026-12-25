--!native
--!optimize 2
-- 3층 땅(12-25 새로 씀, 지도 = assets/floor3/3층_시안_0_구성.jpg): 4스터드 칸마다 높이와 재질을 정해 지형에 한 번에 써넣는다
--   전에는 FillBlock·FillCylinder 를 겹쳐 쌓아 비탈이 계단처럼 보이고 물길이 네모였음 → 칸마다 직접 쓰면 비탈·물가가 매끈하다
--   겉면은 채운 높이보다 정확히 2 위에 생긴다(12-25 잼) → 여기서 말하는 높이는 모두 「발 딛는 겉면」
--   자리 좌표 = Floor3.ORIGIN 기준 (X, Z). 북쪽 = -Z
-- build(O, rng) → land: height(x,z) · edge(x,z)(가장 가까운 물가까지, 물속은 음수) · road(x,z)(길 가장자리까지, 길 위는 음수) · zone(x,z) · 물길과 웅덩이 목록 · 다리 자리
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor3 = require(ReplicatedStorage.Shared.Config.Floor3)

local terrain = Workspace.Terrain
local noise, floor, sqrt, abs, clamp, cos, sin, max, min = math.noise, math.floor, math.sqrt, math.abs, math.clamp, math.cos, math.sin, math.max, math.min
local V2, V3 = Vector2.new, Vector3.new

local Land = {}
local C, N = 4, 592 -- 칸 크기 · 한 줄 칸 수(가로 2368)
local HALF = N * C / 2
local LOW = -12 -- 지형 맨 밑(보이지 않는 밑판 SolidGround 가 바로 아래)
Land.LEVEL = 2 -- 평지 높이
Land.HILL = 46 -- 강철바위 언덕 위
Land.SLOPE = 58 -- 황혼의 비탈길이 오르는 높이
Land.WATER = { N = 0.95, RIVER = 0.6, S = 0.45 } -- 물 높이

-- 지형 재질: 색은 맵 전체에 하나뿐(docs/ART_STYLE 지형 재질 표)
local M = Enum.Material
local MATS = {
	M.Ground, -- 1 그냥 땅
	M.Grass, -- 2 녹빛 이끼(이 층)
	M.Limestone, -- 3 강철빛 바위(색은 PALETTE). Concrete 는 겉면이 2칸 단위로 꺾여 비탈이 계단처럼, 벽이 판자처럼 보여서 바꿈(12-25 잼)
	M.Snow, -- 4 검은 뻘(이 층)
	M.Sandstone, -- 5 마른 흙(비탈길 · 갈대밭). 색은 내 화면에서만 바꿈(Config/Floor3.PALETTE)
	M.Salt, -- 6 빛바랜 돌바닥(이 층)
	M.Asphalt, -- 7 밟아 다진 흙(이 층)
	M.Mud, -- 8 축축한 흙(망자의 땅과 같은 색)
	M.Rock, -- 9 바위산
	M.Slate, -- 10 마른 흙 위 밟힌 길(색은 PALETTE)
}
local SOIL, MOSS, STEEL, PEAT, DRY, PALE, TROD, MUD, ROCK, TRACK = 1, 2, 3, 4, 5, 6, 7, 8, 9, 10
local WITCH, ZN, ZS, ZW, TEMPLE, ORC, REED = 1, 2, 4, 5, 6, 7, 8 -- 3 = 언덕(E)
local ZONES = { "WITCH", "N", "E", "S", "W", "TEMPLE", "ORC", "REED" }

local function smooth(t: number): number
	t = clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- 언덕을 오르는 비탈: 언덕 가운데에서 U0(꼭대기) ~ U1(발치). 길바닥 높이와 양옆 바위벽 높이
local U0, U1 = 224, 408
function Land.rampFloor(u: number): number
	return Land.HILL - (Land.HILL - Land.LEVEL) * clamp((u - U0) / (U1 - U0), 0, 1)
end
function Land.rampWall(u: number): number -- 발치로 갈수록 낮아짐
	return Land.LEVEL + (Land.HILL - Land.LEVEL) * (1 - 0.40 * smooth((u - 268) / (U1 - 262)) - 0.42 * smooth((u - U1 + 8) / 34))
end

-- 점들을 지나는 매끈한 선(캣멀롬), 간격 step
function Land.curve(pts: { Vector2 }, step: number): { Vector2 }
	local out = {}
	for i = 1, #pts - 1 do
		local a, b, c, d = pts[max(1, i - 1)], pts[i], pts[i + 1], pts[min(#pts, i + 2)]
		local n = max(1, math.ceil((c - b).Magnitude / step))
		for k = 0, n - 1 do
			local t = k / n
			local t2, t3 = t * t, t * t * t
			table.insert(out, (b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t2 + (b * 3 - a - c * 3 + d) * t3) * 0.5)
		end
	end
	table.insert(out, pts[#pts])
	return out
end

-- 강: 습지 → 숲 동쪽을 감쌈 → 강어귀 검은 못
Land.RIVER = { V2(148, -700), V2(122, -622), V2(92, -545), V2(92, -465), V2(100, -370), V2(150, -285), V2(225, -215), V2(288, -108), V2(308, 0), V2(288, 108), V2(225, 215), V2(150, 290), V2(118, 385), V2(95, 480), V2(15, 650), V2(-60, 770), V2(-125, 868), V2(-168, 930) }
Land.LAGOON = { at = V2(-170, 930), r = 95 }
Land.HOMES = { V2(-58, 868), V2(-44, 922), V2(-58, 976), V2(-196, 800), V2(-250, 815) } -- 프로그맨 움집 자리: 도랑이 비켜 흐른다(운에 맡기면 어떤 판에는 집이 하나도 없었음)
-- 큰길 넷(도착 자리 → 숲)과 다리 건너는 샛길 둘
Land.ROADS = {
	N = { V2(0, -1000), V2(6, -880), V2(-7, -760), V2(5, -640), V2(-4, -500), V2(2, -380), V2(0, -262) },
	E = { V2(1010, 0), V2(900, 10), V2(790, -8), V2(660, 6), V2(570, 0), V2(380, 0), V2(262, 0) },
	S = { V2(152, 975), V2(132, 880), V2(108, 770), V2(62, 650), V2(48, 560), V2(26, 420), V2(0, 262) },
	W = { V2(-1012, 0), V2(-880, -7), V2(-740, 8), V2(-600, -5), V2(-470, 3), V2(-360, -3), V2(-262, 0) },
	NE = { V2(184, -178), V2(225, -215), V2(300, -300), V2(405, -412), V2(470, -478) },
	SE = { V2(184, 178), V2(225, 215), V2(300, 300), V2(400, 402), V2(470, 470) },
}
-- 황혼의 비탈길 돌담 줄(동 → 서). 담 하나를 지날 때마다 땅이 RISE 만큼 높아진다
local TERRACE, RISE = { -548, -640, -732, -824, -916 }, 4.6
Land.TERRACE, Land.RISE = TERRACE, RISE
-- 돌다리 셋: 자리와 건너는 쪽
Land.BRIDGES = { { at = V2(308, 0), dir = V2(1, 0) }, { at = V2(225, -215), dir = V2(0.723, -0.691) }, { at = V2(225, 215), dir = V2(0.723, 0.691) } }

function Land.build(O: Vector3, rng: Random)
	local F = Floor3.FIELDS
	local R = Floor3.RADIUS
	local sd = rng:NextNumber(0, 300)
	local function rnd(a: number, b: number): number
		return rng:NextNumber(a, b)
	end
	local H = buffer.create(N * N * 4) -- 높이
	local MB = buffer.create(N * N) -- 재질
	local ZB = buffer.create(N * N) -- 구역(1~8, 없으면 0)
	local WB = buffer.create(N * N * 4) -- 물가까지
	local RB = buffer.create(N * N * 4) -- 길 가장자리까지
	local DB = buffer.create(N * N * 4) -- 물 깊이 몫(가장 깊은 바닥 높이)
	for i = 0, N * N - 1 do
		buffer.writef32(WB, i * 4, 999)
		buffer.writef32(RB, i * 4, 999)
		buffer.writef32(DB, i * 4, 99)
	end
	local REACH = 40
	-- 점 하나 둘레에 「가장자리까지 거리」를 새김. bed 를 주면 그 물의 바닥 높이도
	local function stamp(buf: buffer, x: number, z: number, half: number, bed: number?)
		local reach = half + REACH
		local i0, i1 = max(0, floor((x - reach + HALF) / C)), min(N - 1, floor((x + reach + HALF) / C))
		local j0, j1 = max(0, floor((z - reach + HALF) / C)), min(N - 1, floor((z + reach + HALF) / C))
		for j = j0, j1 do
			local dz = (j + 0.5) * C - HALF - z
			for i = i0, i1 do
				local dx = (i + 0.5) * C - HALF - x
				local d = sqrt(dx * dx + dz * dz) - half
				local o = (j * N + i) * 4
				if d < buffer.readf32(buf, o) then
					buffer.writef32(buf, o, d)
				end
				if bed and d < 6 then
					local b = bed + (Land.LEVEL - bed) * smooth((d + min(half, 7)) / (min(half, 7) + 3))
					if b < buffer.readf32(DB, o) then
						buffer.writef32(DB, o, b)
					end
				end
			end
		end
	end

	---------------------------------------------------------------- 물길
	local river = Land.curve(Land.RIVER, 6)
	for i, p in river do
		local t = i / #river
		stamp(WB, p.X, p.Y, 14 + 2.5 * noise(i * 0.09, sd, 3) + (if t < 0.10 then 3 else 0) + (if t > 0.86 then 5 else 0), -1.25)
	end
	-- 습지 웅덩이: 리자드맨 마을 두 못 + 크고 작은 것들(가운데 흙길은 비운다)
	local pools = {}
	local function pool(x: number, z: number, r: number, bed: number, squash: number?)
		local a, q = rnd(0, 3.14), squash or rnd(0.62, 0.95)
		local n = max(3, floor(r / 5))
		for k = 0, n - 1 do -- 겹친 동그라미 여럿 = 들쭉날쭉한 못
			local b, d = k / n * 6.283 + a, r * 0.42
			local px, pz = cos(b) * d, sin(b) * d * q
			stamp(WB, x + px * cos(a) - pz * sin(a), z + px * sin(a) + pz * cos(a), r * rnd(0.46, 0.66), bed)
		end
		stamp(WB, x, z, r * 0.6, bed)
		table.insert(pools, { at = V2(x, z), r = r })
	end
	pool(150, -712, 78, -1.5, 0.8)
	pool(-172, -830, 60, -1.4, 0.85)
	local tries = 0
	while #pools < 30 and tries < 1200 do
		tries += 1
		local a, d = rnd(0, 6.283), sqrt(rng:NextNumber()) * F.N.r * 0.9
		local x, z, r = F.N.at.X + cos(a) * d, F.N.at.Y + sin(a) * d, rnd(15, 36)
		local ok = abs(x) > r + 24 and (V2(x, z) - Floor3.ARRIVALS.N.at).Magnitude > r + 44 and V2(x, z).Magnitude < R - 60 and z < -440 - r
		for _, p in pools do
			if (p.at - V2(x, z)).Magnitude < p.r + r + 9 then
				ok = false
				break
			end
		end
		if ok then
			pool(x, z, r, rnd(-1.5, -0.6))
		end
	end
	-- 강어귀: 북에서 남으로 흐르는 옅은 도랑 수십 갈래(원작) + 검은 못
	local S = F.S
	stamp(WB, Land.LAGOON.at.X, Land.LAGOON.at.Y, Land.LAGOON.r - 12, -2)
	for k = 0, 8 do
		local a = k / 9 * 6.283
		stamp(WB, Land.LAGOON.at.X + cos(a) * 62, Land.LAGOON.at.Y + sin(a) * 58, rnd(26, 40), -2)
	end
	local ditches = {}
	for k = 1, 25 do
		local x = S.at.X - S.r * 0.92 + S.r * 1.84 * (k - 0.5) / 25 + rnd(-8, 8)
		local z = S.at.Y - sqrt(max(0, S.r * S.r - (x - S.at.X) ^ 2)) * rnd(0.62, 0.9)
		local hx, pts, w = rnd(-0.25, 0.25), { V2(x, z) }, rnd(2.6, 5.4)
		for _ = 1, 46 do
			hx = clamp(hx * 0.86 + rnd(-0.22, 0.22) + clamp((Land.LAGOON.at.X - x) / 2400, -0.03, 0.03), -0.5, 0.5)
			x += hx * 14
			z += 13
			for _, h in Land.HOMES do -- 집터를 돌아 흐름
				local dx, dz = x - h.X, z - h.Y
				if abs(dx) < 34 and abs(dz) < 34 then
					x += (if dx < 0 then -1 else 1) * (34 - abs(dx)) * 0.55
				end
			end
			if (V2(x, z) - S.at).Magnitude > S.r * 0.99 or V2(x, z).Magnitude > R - 34 then
				break
			end
			table.insert(pts, V2(x, z))
		end
		if #pts > 3 then
			local c = Land.curve(pts, 5)
			for i, p in c do
				local dry = (p - Floor3.ARRIVALS.S.at).Magnitude > 34 -- 도착 자리와 집터는 마른 땅
				for _, h in Land.HOMES do
					dry = dry and (p - h).Magnitude > 24
				end
				if dry then
					stamp(WB, p.X, p.Y, w * (0.55 + 0.45 * smooth(i / 8)) * (1 + 0.3 * noise(i * 0.13, k * 3.1, sd)), -0.55)
				end
			end
			table.insert(ditches, c)
		end
	end

	---------------------------------------------------------------- 길
	local roads = {}
	for id, pts in Land.ROADS do
		local c = Land.curve(pts, 5)
		roads[id] = c
		local half = if id == "NE" or id == "SE" then 5.5 elseif id == "W" then 9 else 7.5
		for i, p in c do
			stamp(RB, p.X, p.Y, half + noise(i * 0.17, sd, 9) * 1.4)
		end
	end
	-- 숲 안: 네 방향으로 흐릿한 오솔길
	local paths = {}
	for k = 0, 3 do
		local a = k * 1.5708
		local pts = {}
		for d = 56, 276, 20 do
			local b = a + sin(d * 0.03 + k * 1.7) * 0.10 * smooth((268 - d) / 90) -- 숲 어귀는 큰길과 한 줄로(가시 아치가 길 옆으로 비켜 섰음)
			table.insert(pts, V2(cos(b), sin(b)) * d)
		end
		pts[#pts] = V2(cos(a), sin(a)) * 276
		local c = Land.curve(pts, 5)
		table.insert(paths, c)
		for i, p in c do
			stamp(RB, p.X, p.Y, 5 + noise(i * 0.2, sd, k) * 1.5)
		end
	end
	task.wait()

	---------------------------------------------------------------- 언덕 둘레·오르는 비탈 셋
	local E = F.E
	local rim = {}
	for k = 0, 720 do
		local a = k / 720 * 6.28318
		rim[k] = 294 + 13 * noise(cos(a) * 2.1, sin(a) * 2.1, sd) + 8 * noise(cos(a) * 6.3, sin(a) * 6.3, sd + 5)
	end
	local ramps = {}
	for i, t in { F.WITCH.at, F.ORC.at, F.TEMPLE.at } do
		ramps[i] = (t - E.at).Unit
	end
	local r1x, r1z, r2x, r2z, r3x, r3z = ramps[1].X, ramps[1].Y, ramps[2].X, ramps[2].Y, ramps[3].X, ramps[3].Y
	local HILL, LEVEL = Land.HILL, Land.LEVEL
	local fx, fz, fr = {}, {}, {}
	for i, id in ZONES do
		fx[i], fz[i], fr[i] = F[id].at.X, F[id].at.Y, F[id].r
	end
	local mt = Floor3.MOUNTAINS

	---------------------------------------------------------------- 칸마다
	for j = 0, N - 1 do
		local z = (j + 0.5) * C - HALF
		for i = 0, N - 1 do
			local x = (i + 0.5) * C - HALF
			local o = j * N + i
			local n1 = noise(x / 74, z / 74, sd)
			local n2 = noise(x / 24, z / 24, sd + 11)
			local wob = noise(x / 44, z / 44, sd + 3) * 15 + noise(x / 14, z / 14, sd + 4) * 6
			local far = sqrt(x * x + z * z)
			-- 구역
			local zone = 0
			if far + wob < fr[WITCH] then
				zone = WITCH
			else
				local best = 1.06
				for q = 2, 8 do
					local dx, dz = x - fx[q], z - fz[q]
					local k = (sqrt(dx * dx + dz * dz) + wob) / fr[q]
					if k < best then
						zone, best = q, k
					end
				end
			end
			local road = buffer.readf32(RB, o * 4)
			local water = buffer.readf32(WB, o * 4)
			local open = smooth((min(road, water) - 2) / 16) -- 길·물가 둘레는 평평하게
			local h = LEVEL
			local mat = SOIL
			if zone == 0 then
				h += (max(0, n1 + 0.15) * 4.2 + n2 * 0.9) * open
				mat = if n2 + n1 * 0.6 > 0.22 then MOSS elseif n2 < -0.34 then MUD else SOIL
			elseif zone == WITCH then
				h += (n1 * 1.1 + n2 * 0.9 + 0.4) * open * smooth((far - 62) / 20)
				mat = if n2 + n1 * 0.5 > 0.42 then SOIL else MUD
			elseif zone == ZN then
				h += (n1 * 0.7 + n2 * 0.7 + 0.35) * open
				mat = if n2 < -0.30 then TROD elseif n1 + n2 * 0.5 < -0.32 then SOIL else MOSS
				if water < 3 then
					mat = MUD
				end
			elseif zone == ZS then
				h += (n1 * 0.45 + n2 * 0.6) * open
				mat = PEAT
			elseif zone == ZW then
				h += (n1 * 1.6 + n2 * 0.7) * open
				mat = if n1 * 0.7 + n2 > 0.36 then SOIL else DRY
			elseif zone == TEMPLE then
				h += n2 * 0.25 * open
				mat = if n2 > 0.52 then MOSS elseif n2 < -0.54 or n2 * 0.6 + n1 < -0.52 then SOIL else PALE
			elseif zone == ORC then
				h += n2 * 0.35 * open
				mat = if n2 < -0.36 then SOIL else TROD
			elseif zone == REED then
				mat = if n2 + n1 * 0.4 < -0.34 then MUD else DRY
			end
			-- 황혼의 비탈길: 서쪽으로 길고 완만하게, 길 밖은 돌담마다 한 층씩 높아지는 층층 밭
			if x < -462 then
				h += Land.SLOPE * smooth((-462 - x) / 640)
				local step = 0
				local prev, prevAt = 0, -462
				for q = 1, #TERRACE + 1 do
					local lx = if q <= #TERRACE then TERRACE[q] + 11 * noise(z / 64, q * 3.7, sd) else -1010
					if x > lx or q > #TERRACE then
						local t = clamp((x - prevAt) / (lx - prevAt), 0, 1)
						step = prev + ((if q <= #TERRACE then -RISE / 2 else 0) - prev) * t
						break
					end
					prev, prevAt = RISE / 2, lx
				end
				h += step * smooth((road - 3) / 14)
			end
			-- 강철바위 언덕
			local ex, ez = x - E.at.X, z - E.at.Y
			local er = sqrt(ex * ex + ez * ez)
			if er < U1 + 40 then
				local a = math.atan2(ez, ex)
				local edge = rim[floor((a % 6.28318) / 6.28318 * 720)]
				local rough = noise(x / 17, z / 17, sd + 21)
				if er < edge then
					h, mat = HILL + 0.12 * n2, STEEL
				elseif er < edge + 9 + rough * 7 then -- 벼랑 허리에 걸린 턱
					h, mat = max(h, LEVEL + (HILL - LEVEL) * (0.42 + 0.3 * rough)), STEEL
				end
				for q = 1, 3 do
					local dx = if q == 1 then r1x elseif q == 2 then r2x else r3x
					local dz = if q == 1 then r1z elseif q == 2 then r2z else r3z
					local u = ex * dx + ez * dz
					if u > U0 - 8 and u < U1 + 26 then
						local w = abs(ex * dz - ez * dx)
						local flare = 26 + rough * 3 + max(0, u - 330) * 0.10
						local top = Land.rampFloor(u)
						if w < flare then
							if u < U1 then
								h, mat = top + 0.25 * n2, STEEL
							end
						else -- 양옆 바위벽: 아래로 갈수록 낮아짐
							local wide = flare + 20 + rough * 10 - max(0, u - 350) * 0.12
							if w < wide and er > edge - 30 then
								local s = LEVEL + (Land.rampWall(u) - LEVEL) * (0.94 + 0.34 * rough)
								if er < edge then -- 언덕 위로는 안 솟게(전망 자리 앞을 둔덕이 가렸음)
									s = min(s, HILL)
								end
								if s > h then
									h, mat = s, STEEL
								end
							end
						end
					end
				end
			end
			-- 바위산: 맵 둘레와 서쪽 두 모서리
			local nm = noise(x / 165, z / 165, sd + 31)
			local dm = far - (R + nm * 46)
			for _, m in mt do
				local mx, mz = x - m.at.X, z - m.at.Y
				dm = max(dm, m.r + nm * 66 - sqrt(mx * mx + mz * mz))
			end
			local cx, cz = x - F.ORC.at.X, z - F.ORC.at.Y
			dm = min(dm, sqrt(cx * cx + cz * cz) - 246) -- 오크 군락지 울타리(반지름 205)와 바깥 문 앞은 바위산이 덮지 않게
			if dm > 0 then
				local t = smooth(dm / 95)
				local ridge = 1 - abs(noise(x / 118, z / 118, sd + 41)) * 2.1
				local spike = 1 - abs(noise(x / 47, z / 47, sd + 47)) * 2.1
				-- 황혼의 비탈길 너머(서쪽 끝)는 낮게: 지평선의 노을이 보이는 단 한 곳(시안 자리 15)
				local west = if x < 0 then 1 - smooth((abs(math.atan2(z, -x)) - 0.10) / 0.20) else 0
				h += (24 * smooth(dm / 11) + t * (26 + 96 * max(0, ridge) ^ 1.6 + 38 * max(0, spike) ^ 1.4) + noise(x / 15, z / 15, sd + 51) * 7 * smooth(dm / 11)) * (1 - 0.92 * west)
				mat = ROCK
			elseif road < 0 then -- 길바닥
				mat = if er < U1 + 6 then STEEL elseif zone == ZW or zone == REED then TRACK elseif zone == ZS then MUD elseif zone == TEMPLE then PALE elseif zone == WITCH then SOIL else TROD
				if zone == ZN then -- 습지 흙길은 둑처럼 살짝 높게
					h = max(h, LEVEL + 0.9 * smooth(-road / 5))
				end
			end
			-- 물길 파기
			local bed = buffer.readf32(DB, o * 4)
			if bed < h and dm <= 0 and er > 296 then
				h = bed
				if zone ~= ZS and zone ~= ZN then
					mat = MUD
				end
			end
			buffer.writef32(H, o * 4, h)
			buffer.writeu8(MB, o, mat)
			buffer.writeu8(ZB, o, zone)
		end
		if j % 48 == 0 then
			task.wait()
		end
	end

	---------------------------------------------------------------- 지형에 써넣기
	local CH = 32
	local count = 0
	local AIR = M.Air
	for cj = 0, N - 1, CH do
		local nj = min(CH, N - cj)
		for ci = 0, N - 1, CH do
			local ni = min(CH, N - ci)
			local top = -1e9
			for j = cj, cj + nj - 1 do
				for i = ci, ci + ni - 1 do
					top = max(top, buffer.readf32(H, (j * N + i) * 4))
				end
			end
			local ny = max(5, math.ceil((top - 2 - LOW) / 4) + 1)
			local ms, os = table.create(ni), table.create(ni)
			for i = 1, ni do
				local mi, oi = table.create(ny), table.create(ny)
				for k = 1, ny do
					mi[k], oi[k] = table.create(nj, AIR), table.create(nj, 0)
				end
				for j = 1, nj do
					local o = (cj + j - 1) * N + ci + i - 1
					local L = (buffer.readf32(H, o * 4) - 2 - LOW) / 4
					local full = floor(L)
					local frac = L - full
					local mat = MATS[buffer.readu8(MB, o)]
					for k = 1, min(full, ny) do
						mi[k][j], oi[k][j] = mat, 1
					end
					if frac > 0.004 and full < ny then
						mi[full + 1][j], oi[full + 1][j] = mat, frac
					end
				end
				ms[i], os[i] = mi, oi
			end
			local lo = O + V3(ci * C - HALF, LOW, cj * C - HALF)
			terrain:WriteVoxels(Region3.new(lo, lo + V3(ni * C, ny * 4, nj * C)), 4, ms, os)
			count += 1
			if count % 10 == 0 then
				task.wait()
			end
		end
	end

	local function read(buf: buffer, x: number, z: number, out: number): number
		local i, j = floor((x + HALF) / C), floor((z + HALF) / C)
		if i < 0 or j < 0 or i >= N or j >= N then
			return out
		end
		return buffer.readf32(buf, (j * N + i) * 4)
	end
	return {
		river = river,
		pools = pools,
		ditches = ditches,
		roads = roads,
		paths = paths,
		ramps = ramps,
		rim = function(a: number): number
			return rim[floor((a % 6.28318) / 6.28318 * 720)]
		end,
		terrace = function(q: number, z: number): number -- 돌담 줄 q 의 x 자리
			return TERRACE[q] + 11 * noise(z / 64, q * 3.7, sd)
		end,
		height = function(x: number, z: number): number
			return read(H, x, z, 0)
		end,
		edge = function(x: number, z: number): number
			return read(WB, x, z, 999)
		end,
		road = function(x: number, z: number): number
			return read(RB, x, z, 999)
		end,
		zone = function(x: number, z: number): string?
			local i, j = floor((x + HALF) / C), floor((z + HALF) / C)
			if i < 0 or j < 0 or i >= N or j >= N then
				return nil
			end
			return ZONES[buffer.readu8(ZB, j * N + i)]
		end,
	}
end

function Land.colors()
	terrain:SetMaterialColor(M.Grass, Color3.fromRGB(64, 78, 46))
	terrain:SetMaterialColor(M.Snow, Color3.fromRGB(32, 30, 28))
	terrain:SetMaterialColor(M.Salt, Color3.fromRGB(116, 118, 122))
	terrain:SetMaterialColor(M.Asphalt, Color3.fromRGB(82, 66, 52))
end

return Land
