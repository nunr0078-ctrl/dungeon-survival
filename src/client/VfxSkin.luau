-- 질감 층 (12-18, 사용자 「마법사 얼음·화염구가 장난감 질감 — 한 겹이면 장난감, 여러 겹 쌓고 쌓아야 디테일이 나온다」
--                 · 「방패 막기처럼 단면적으로 장난감마냥 띡 나오는 효과는 별로」)
--   원인: 메시 조각 하나에 한 가지 재질(색 칠한 유리·네온)만 → 플라스틱 장난감처럼 보임. 판 한 장(육각 무늬)만 → 스티커처럼 보임
--   짜임(흰 방·어두운 방 둘 다 시험해 고름, 12-18 MatBench):
--     얼음 = 속 빛 심지(네온, 흰빛) + 반투명 얼음 몸(Ice 재질 t0.6) + 일렁이는 결 껍질 두 겹(ForceField 본색 · 흰빛)
--     불   = 흰 심지(네온) + 반투명 본색(네온 t0.55) + 일렁이는 겉불 두 겹(ForceField 본색 · 진한 색)
--     용암 = 원래 빛나는 속(네온) + 일렁이는 껍질 두 겹(ForceField 밝은 색 · 진한 색)
--   + 표면에서 피어나는 입자(얼음: 반짝·서리 김 / 불: 불길 그림·불씨). 메시는 이 층들 중 하나일 뿐, 혼자 두지 않는다
--   전후 비교: workspace 속성 FxMode = "old" 면 예전처럼 한 겹
local Workspace = game:GetService("Workspace")

local Kit = require(script.Parent.VfxKit)
local Detail = require(script.Parent.VfxDetail)
local St = require(script.Parent.VfxStreak) -- 12-18 겹 빛줄기(입자 한 장 바늘 → 빔 세 겹 + 꼬리 가루)

local S = {}
local V3 = Vector3.new
local rng = Random.new()
local M = Enum.Material

function S.on(): boolean
	return Workspace:GetAttribute("FxMode") ~= "old"
end

-- 층 목록: w 너비 배율 · h 키 배율 · t0 보이는 투명도 · c 색(P 의 칸 이름) · c2 식어 가는 색 · lite = 가벼운 판에서도 남김
local LAYERS = {
	ice = {
		{ mat = M.Neon, c = "hot", c2 = "main", w = 0.28, h = 0.72, t0 = 0.3, lite = true }, -- 가는 속 빛줄기(굵으면 납작한 하늘색 면이 됨)
		{ mat = M.Ice, c = "main", c2 = "deep", w = 0.97, h = 0.98, t0 = 0.6, lite = true },
		{ mat = M.ForceField, c = "main", w = 1.0, h = 1.0, t0 = 0, lite = true },
		{ mat = M.ForceField, c = "hot", w = 1.08, h = 1.03, t0 = 0.3 },
	},
	fire = {
		{ mat = M.Neon, c = "hot", w = 0.45, h = 0.7, t0 = 0.05 },
		{ mat = M.Neon, c = "main", w = 0.85, h = 0.9, t0 = 0.55, lite = true },
		{ mat = M.ForceField, c = "main", w = 1.0, h = 1.0, t0 = 0, lite = true },
		{ mat = M.ForceField, c = "deep", w = 1.15, h = 1.12, t0 = 0.2 },
	},
	energy = { -- 마력·번개 조각(찢어진 껍질·파편): 흰 심지 + 일렁이는 결 두 겹
		{ mat = M.Neon, c = "hot", w = 0.5, h = 0.5, t0 = 0.35 },
		{ mat = M.ForceField, c = "main", w = 1.0, h = 1.0, t0 = 0, lite = true },
		{ mat = M.ForceField, c = "hot", w = 1.08, h = 1.08, t0 = 0.4 },
	},
	magma = { -- 바위 틈 속(원래 네온)에 덧씌우는 껍질만
		{ mat = M.ForceField, c = "hot", w = 1.04, h = 1.02, t0 = 0.15, lite = true },
		{ mat = M.ForceField, c = "deep", w = 1.1, h = 1.05, t0 = 0.45 },
	},
}
S.LAYERS = LAYERS

local function pick(P, key: string?, fallback: Color3): Color3
	if not key then
		return fallback
	end
	return P[key] or fallback
end

---------------------------------------------------------------- 솟는 조각(Kit.rise 를 층마다 한 번씩 — 밑동이 같아 겹이 어긋나지 않는다)
-- kind: "ice" | "fire" | "magma" · lite: 가벼운 판(곁가시 등) · o: Kit.rise 옵션(up·hold·down·delay·t1)
function S.rise(kind: string, name: string, ground: Vector3, rot: CFrame, wide: number, tall: number, P, o, lite: boolean?)
	o = o or {}
	if not S.on() then
		return Kit.rise(name, ground, rot, wide, tall, P.main, o)
	end
	local first = nil
	for _, L in LAYERS[kind] do
		if lite and not L.lite then
			continue
		end
		local oo = table.clone(o)
		oo.material = L.mat
		oo.t0 = L.t0
		oo.t1 = 1
		oo.color2 = if L.c2 then pick(P, L.c2, P.main) else nil
		local m = Kit.rise(name, ground, rot, wide * L.w, tall * L.h, pick(P, L.c, P.main), oo)
		first = first or m
	end
	return first
end

---------------------------------------------------------------- 깜빡이는 조각(Kit.flicker 를 층마다) — 불꽃 혀
-- colors: 원래 넘기던 색 목록(몸·겉불에 씀) · scale: 숫자 또는 Vector3
function S.flicker(kind: string, names: { string }, cf: any, scale: any, colors: any, life: number, step: number, P, o, lite: boolean?)
	o = o or {}
	if not S.on() then
		return Kit.flicker(names, cf, scale, colors, life, step, o)
	end
	local sv = if typeof(scale) == "Vector3" then scale else Vector3.one * scale
	for _, L in LAYERS[kind] do
		if lite and not L.lite then
			continue
		end
		local oo = table.clone(o)
		oo.material = L.mat
		oo.t0 = L.t0
		local col = if L.c == "main" then colors else pick(P, L.c, P.main)
		Kit.flicker(names, cf, V3(sv.X * L.w, sv.Y * L.h, sv.Z * L.w), col, life, step, oo)
	end
end

---------------------------------------------------------------- 공(화염구 몸통 등): 심지 + 반투명 + 결 껍질 두 겹. 반환 = 부품 목록(따라 옮길 것)
function S.balls(kind: string, pos: Vector3, R: number, P): { BasePart }
	local out = {}
	local spec = if kind == "fire"
		then {
			{ M.Neon, P.hot, 0.65, 0 },
			{ M.Neon, P.main, 1.15, 0.6 },
			{ M.ForceField, P.main, 1.45, 0 },
			{ M.ForceField, P.deep, 1.8, 0.4 },
		}
		else {
			{ M.Neon, P.hot, 0.6, 0.05 },
			{ M.Ice, P.main, 1.1, 0.6 },
			{ M.ForceField, P.main, 1.3, 0 },
			{ M.ForceField, P.hot, 1.5, 0.35 },
		}
	for _, s in spec do
		local b = Kit.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * R * 2 * s[3], Color = Kit.tone(s[2]), Material = s[1], Transparency = s[4], CFrame = CFrame.new(pos) })
		b.Material = s[1]
		table.insert(out, b)
	end
	return out
end

---------------------------------------------------------------- 표면 입자(조각 무리 위로 피어나는 것) — 자리(가운데)와 넓이(box)를 받아 dur 초 동안
function S.aura(kind: string, center: CFrame | Vector3, box: Vector3, P, dur: number, k: number?)
	if not S.on() then
		return
	end
	k = k or 1
	if kind == "ice" then
		-- 결정 겉에서 톡톡 켜지는 반짝(네 갈래 · 시간차)
		Kit.emit(center, { tex = "svd_glint_a", rate = 26 * k, dur = dur, box = box, life = { 0.12, 0.2 }, size = { 0, 0.9, 0.35, 0 }, color = { P.hot, P.main }, le = 0.45, bright = 3.2, rot = { 0, 90 }, z = 3 })
		Kit.emit(center, { tex = "svd_glint_b", rate = 14 * k, dur = dur, box = box, life = { 0.1, 0.16 }, size = { 0, 0.7, 0 }, color = P.hot, le = 0.45, bright = 3.2, rot = { 45, 45 }, z = 3 })
		-- 차가운 김: 결정 사이에서 옅게 번져 오름(만화 연기 덩이 말고 부드러운 빛 안개)
		Kit.emit(center, {
			tex = "glow", rate = 12 * k, dur = dur, box = box, life = { 0.8, 1.3 }, size = { 2.4, 4.6 }, color = P.hot, le = 0.3, bright = 1.4,
			transp = { 0.85, 0.75, 1 }, speed = { 0.5, 1.5 }, acc = V3(0, 0.8, 0), spread = 60, z = -0.5,
		})
		-- 떠다니다 반짝이며 내려앉는 서리 가루
		Kit.emit(center, {
			tex = "svd_dot", rate = 40 * k, dur = dur, box = box + V3(0, 2, 0), life = { 0.7, 1.3 }, size = { 0.1, 0.08, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3.2,
			transp = { 0.1, 0.7, 0.1, 0.6, 0.2, 1 }, speed = { 0.2, 1 }, spread = 180, acc = V3(0, -1.2, 0), drag = 0.8, z = 1,
		})
	elseif kind == "fire" then
		-- 불길 그림(위로 핥고 올라가는 불) — 메시 불꽃 위에 진짜 불결을 얹음
		Kit.emit(center, {
			tex = "sv_flame", rate = 22 * k, dur = dur, box = box, life = { 0.3, 0.5 }, size = { 1.2, 2.2, 0.8 }, color = { P.hot, P.main, P.deep }, le = 0.75, bright = 2.4,
			transp = { 0.2, 0.35, 1 }, speed = { 1, 3 }, dir = "Top", spread = 20, acc = V3(0, 4, 0), rot = { -15, 15 }, fps = 34, z = 1,
		})
		-- 불씨(깜빡이며 위로)
		Kit.emit(center, {
			tex = "svd_dot", rate = 34 * k, dur = dur, box = box, life = { 0.5, 1.0 }, size = { 0.12, 0.09, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3.2,
			transp = { 0.1, 0.7, 0.1, 0.6, 0.2, 1 }, speed = { 2, 6 }, dir = "Top", spread = 35, acc = V3(0, 5, 0), drag = 1.2, z = 2,
		})
		-- 위로 오르는 그을음
		Kit.emit(center, {
			tex = "smoke_a", rate = 5 * k, dur = dur, box = box, life = { 0.9, 1.4 }, size = { 1.6, 3.2 }, color = P.dark, li = 0.5, bright = 1,
			transp = { 0.6, 0.7, 1 }, speed = { 2, 4 }, dir = "Top", spread = 20, acc = V3(0, 2, 0), rotSpeed = { -20, 20 }, z = -1,
		})
	end
end

---------------------------------------------------------------- 불 폭발 질감 층(화염구·운석이 터지는 자리). 판 한 장·공 하나가 아니라
--   ① 아주 짧은 흰 심지 공 ⑤ 불길 그림 여러 장(사방, 각도·시간 제각각)
--   ⑥ 피었다 지는 불덩이 그림 몇 개(가운데 · 엇갈려) ⑦ 말려 오르는 불꽃 조각 ⑧ 흩어지며 사라지는 불 ⑩ 불씨 (짙은 연기는 burstCloud 가 맡음)
function S.fireBoom(pos: Vector3, g: Vector3, r: number, P, mine: boolean?)
	if not S.on() then
		return
	end
	local lv = Detail.level(pos, mine)
	if lv == 0 then
		return
	end
	local q = if lv == 2 then 1 else 0.5
	-- ① 아주 짧은 흰 심지 공 하나만(큰 네온 공·포스필드 공은 납작한 빨간 원판·동그라미로 보였다 — 12-18 검수)
	local core = Kit.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * r * 0.25, Color = Kit.tone(P.hot), Material = M.Neon, Transparency = 0, CFrame = CFrame.new(pos) })
	Kit.tween(core, 0.06, { Size = Vector3.one * r * 0.8 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	Kit.tween(core, 0.12, { Transparency = 1, Color = Kit.tone(P.main) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.03)
	Kit.kill(core, 0.2)
	-- ⑤ 불길 그림: 가운데에서 사방으로 밀려 나가며 타오름
	Kit.emit(pos, {
		tex = "sv_flame", n = math.ceil(22 * q), shape = "Sphere", box = Vector3.one * r * 0.5, life = { 0.35, 0.6 }, size = { r * 0.35, r * 0.8, r * 0.6 },
		color = { P.hot, P.main, P.deep }, le = 0.7, bright = 2.6, transp = { 0.1, 0.25, 1 }, speed = { r * 2, r * 4 }, drag = 5, acc = V3(0, r * 0.8, 0),
		rot = { 0, 360 }, rotSpeed = { -60, 60 }, fps = 32, z = 2,
	})
	Kit.emit(pos, {
		tex = "sv_lick", n = math.ceil(10 * q), delay = 0.04, shape = "Sphere", box = Vector3.one * r * 0.6, life = { 0.4, 0.6 }, size = { r * 0.4, r * 0.9 },
		color = { P.hot, P.main, P.deep }, le = 0.7, bright = 2.4, transp = { 0.15, 0.3, 1 }, speed = { r * 1.5, r * 3 }, drag = 4, acc = V3(0, r * 1.2, 0), rot = { 0, 360 }, fps = 28, z = 1,
	})
	-- ⑥ 피었다 지는 불덩이(가운데 몇 개, 크기·시간 엇갈림)
	for i = 0, 2 do
		Kit.emit(pos + V3(rng:NextNumber(-1, 1), rng:NextNumber(-0.3, 1), rng:NextNumber(-1, 1)) * r * 0.45, {
			tex = "sv_glow", n = 1, delay = i * 0.035, life = { 0.45, 0.6 }, size = { r * (0.5 + i * 0.1), r * (0.75 + i * 0.12) }, color = { P.hot, P.main, P.deep },
			le = 0.75, bright = 2.4, transp = { 0.05, 0.2, 1 }, rot = { 0, 360 }, fps = 100, z = 2 - i * 0.2,
		})
	end
	-- ⑦ 말려 오르는 불꽃 조각
	Kit.emit(pos + V3(0, r * 0.3, 0), {
		tex = "sv_curl", n = math.ceil(10 * q), delay = 0.08, shape = "Sphere", box = Vector3.one * r * 0.8, life = { 0.55, 0.85 }, size = { r * 0.3, r * 0.6 },
		color = { P.hot, P.main, P.deep }, le = 0.7, bright = 2.4, transp = { 0.2, 0.35, 1 }, speed = { r * 0.5, r * 1.2 }, acc = V3(0, r * 1.6, 0), drag = 1.5, rot = { -30, 30 }, fps = 22, z = 1,
	})
	-- ⑧ 흩어지며 사라지는 불(늦게)
	Kit.emit(pos + V3(0, r * 0.4, 0), {
		tex = "sv_wisp", n = math.ceil(6 * q), delay = 0.22, shape = "Sphere", box = Vector3.one * r * 1.1, life = { 0.5, 0.7 }, size = { r * 0.4, r * 0.7 },
		color = { P.main, P.deep }, le = 0.6, bright = 2, transp = { 0.3, 0.45, 1 }, speed = { r * 0.3, r * 0.6 }, acc = V3(0, r * 0.8, 0), rot = { 0, 360 }, fps = 24, z = 0,
	})
	-- ⑩ 불씨: 사방으로 튀었다가 떠오름(깜빡)
	Kit.emit(pos, {
		tex = "svd_dot", n = math.ceil(40 * q), delay = 0.03, box = Vector3.one * r * 0.4, life = { 0.8, 1.6 }, size = { 0.16, 0.12, 0 }, color = { P.hot, P.hot, P.main }, le = 0.6, bright = 3.2,
		transp = { 0.1, 0.7, 0.1, 0.6, 0.2, 1 }, speed = { r * 2, r * 5 }, spread = 180, drag = 3, acc = V3(0, 4, 0), z = 2,
	})
	-- 바닥: 불길이 낮게 깔려 사방으로 번짐
	Kit.emit(CFrame.new(g + V3(0, 0.4, 0)), {
		tex = "sv_lick", n = math.ceil(12 * q), delay = 0.02, shape = "Cylinder", inout = "Outward", box = V3(r * 0.6, 0.2, r * 0.6), life = { 0.35, 0.55 }, size = { r * 0.35, r * 0.7 },
		color = { P.hot, P.main, P.deep }, le = 0.7, bright = 2.4, transp = { 0.15, 0.3, 1 }, speed = { r * 3, r * 5 }, drag = 6, acc = V3(0, r * 0.6, 0), rot = { -20, 20 }, fps = 28, z = 1,
	})
end

---------------------------------------------------------------- 바닥 장(場): 땅에 펼쳐지는 모든 것(서리 고리·중력장·연막·화살비·함성·전열 정비 …)의 공통 겹
-- 사용자 12-18 「바닥에 펼쳐지거나 퍼지는 것들도 디테일하게 — 상의만 이쁜 옷 말고 상의·하의·양말·신발이 다 이뻐야」
--   ① 밑 번짐(넓고 옅게) ② 가운데 짙은 번짐 ③ 바닥 무늬(종류마다: 서리·얼룩·금빛 …) ④ 테두리 두 겹(흰빛 가는 테 + 본색 안쪽 테)
--   ⑤ 바깥 점선 고리(천천히 돎) ⑥ 마법진 두 겹(서로 반대로 돎 — 마법 종류만) ⑦ 0.45초마다 안에서 밖으로 퍼지는 물결
--   ⑧ 테두리를 따라 솟는 빛 결(막처럼) ⑨ 바닥에서 떠오르는 빛 가루 ⑩ 톡톡 켜지는 반짝 ⑪ 땅에 깔려 흐르는 옅은 안개
--   ⑫ 종류별 덧층(서리 눈가루·빨려 드는 가루·연기 결·바람 소용돌이·불씨·금가루) ⑬ 펼쳐지는 순간: 빠르게 퍼지는 고리 + 테두리 바늘
-- kind: "frost" | "void" | "shadow" | "wind" | "ember" | "rally" | "arcane" | "crimson" · o.mine · o.k(양) · o.spread(펼쳐지는 순간, 기본 true)
local FIELD = {
	frost = { floor = "frost", runes = true, mist = "hot" },
	void = { floor = "blot", runes = true, mist = "deep", inward = true },
	arcane = { runes = true, mist = "main" },
	shadow = { floor = "blot", mist = "dark", smoke = true },
	wind = { mist = "hot", swirl = true },
	ember = { floor = "ig_crack_scar", mist = "deep", embers = true },
	crimson = { floor = "ig_crack_scar", mist = "deep", embers = true },
	rally = { runes = true, mist = "hot", gold = true },
}
function S.field(kind: string, g: Vector3, r: number, P, dur: number, o)
	o = o or {}
	if not S.on() then
		return
	end
	local lv = Detail.level(g, o.mine)
	if lv == 0 then
		return
	end
	local F = FIELD[kind] or FIELD.arcane
	local q = (o.k or 1) * (if lv == 2 then 1 else 0.45)
	local D = r * 2
	local fadeOut = math.min(0.6, dur * 0.4)
	local gy = g + V3(0, 0.08, 0)
	local function floor(tex: string, size: number, col: Color3, oo)
		oo.life = oo.life or dur
		oo.fadeOut = oo.fadeOut or fadeOut
		return Kit.floor(tex, gy, size, col, oo)
	end
	-- ①② 번짐
	floor("glow", D * 1.25, P.deep, { from = 0.7, grow = 1, fadeIn = 0.12, bright = 1.2, t0 = 0.55, z = 0.5 })
	floor("glow", D * 0.6, P.main, { from = 0.5, grow = 1, fadeIn = 0.1, bright = 1.6, t0 = 0.6, z = 0.6 })
	-- ③ 바닥 무늬
	if F.floor then
		floor(F.floor, D * 1.02, if F.floor == "blot" or F.floor == "ig_crack_scar" then P.dark else P.main, { from = 0.4, grow = 1, fadeIn = 0.1, bright = 1.3, t0 = 0.3, z = 1, li = if F.floor == "frost" then 0 else 0.6 })
	end
	-- ④ 테두리 두 겹 · ⑤ 바깥 점선 고리
	floor("ig_ring", D * 1.0, P.hot, { from = 0.2, grow = 1, fadeIn = 0.05, bright = 2.6, t0 = 0.1, z = 5 })
	floor("ig_ring", D * 0.93, P.main, { from = 0.25, grow = 1, fadeIn = 0.08, bright = 2, t0 = 0.4, z = 4.6 })
	floor("rc_ring_05", D * 1.1, P.main, { from = 0.9, grow = 1, fadeIn = 0.2, bright = 1.8, t0 = 0.55, spin = 18, z = 4.4 })
	-- ⑥ 마법진 두 겹
	if F.runes then
		floor("circle_rune", D * 0.82, P.main, { from = 0.5, grow = 1, fadeIn = 0.15, bright = 1.8, t0 = 0.45, spin = 28, z = 3 })
		floor("circle_rune", D * 0.45, P.hot, { from = 0.3, grow = 1, fadeIn = 0.2, bright = 2, t0 = 0.55, spin = -50, z = 3.2 })
	else
		floor("rc_ring_11", D * 0.7, P.main, { from = 0.5, grow = 1, fadeIn = 0.15, bright = 1.6, t0 = 0.6, spin = -22, z = 3 })
	end
	-- ⑦ 물결
	local n = math.max(1, math.floor((dur - 0.2) / 0.45))
	for i = 0, n - 1 do
		Kit.after(0.05 + i * 0.45, function()
			Kit.floor("ig_ring", gy, D, if i % 2 == 0 then P.hot else P.main, { life = 0.5, from = 0.2, grow = 1, fadeOut = 0.3, bright = 2, t0 = 0.35, z = 4.8 })
		end)
	end
	-- ⑧ 테두리에서 솟는 빛 결(원통 겉면에서 위로)
	--   12-18 겹 빛줄기: 입자 바늘 한 장씩 → 줄기마다 번짐·본색 몸·흰 심지·꼬리 가루(VfxStreak)
	St.stream(22 * q, dur, function()
		local p = St.rim(g + V3(0, 0.15, 0), r)
		return p, V3(0, St.rand(1.5, 3), 0)
	end, { P = P, w = 0.13, len = 1.3, life = { 0.4, 0.65 }, acc = V3(0, 9, 0), dots = 14 })
	Kit.emit(CFrame.new(g + V3(0, 0.15, 0)), {
		tex = "svd_dot", rate = 30 * q, dur = dur, shape = "Cylinder", style = "Surface", box = V3(D, 0.1, D), life = { 0.6, 1.0 }, size = { 0.13, 0.1, 0 },
		color = { P.hot, P.main }, le = 0.6, bright = 3.2, speed = { 0.2, 0.5 }, acc = V3(0, 3.5, 0), transp = { 0.1, 0.7, 0.1, 0.6, 0.2, 1 }, z = 2,
	})
	-- ⑨ 떠오르는 빛 가루 · ⑩ 반짝
	Kit.emit(CFrame.new(g + V3(0, 0.2, 0)), {
		tex = "svd_dot", rate = 36 * q, dur = dur, shape = "Cylinder", box = V3(D * 0.9, 0.2, D * 0.9), life = { 0.8, 1.4 }, size = { 0.12, 0.09, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3.2,
		transp = { 0.1, 0.7, 0.1, 0.6, 0.2, 1 }, speed = { 0.3, 1 }, acc = V3(0, if F.inward then -1 else 2.2, 0), drag = 0.6, z = 1,
	})
	Kit.emit(CFrame.new(g + V3(0, 0.4, 0)), { tex = "svd_glint_a", rate = 16 * q, dur = dur, shape = "Cylinder", box = V3(D * 0.9, 0.6, D * 0.9), life = { 0.12, 0.2 }, size = { 0, 0.8, 0.3, 0 }, color = { P.hot, P.main }, le = 0.45, bright = 3.2, rot = { 0, 90 }, z = 3 })
	-- ⑪ 땅에 깔린 옅은 안개
	local mc = P[F.mist] or P.main
	Kit.emit(CFrame.new(g + V3(0, 0.5, 0)), {
		tex = "glow", rate = 7 * q, dur = dur, shape = "Cylinder", box = V3(D * 0.85, 0.4, D * 0.85), life = { 1.0, 1.6 }, size = { r * 0.7, r * 1.0 }, color = mc,
		le = if F.mist == "dark" then 0 else 0.3, li = if F.mist == "dark" then 0.3 else 0, bright = 1.3, transp = { 0.88, 0.8, 1 }, speed = { 0.3, 0.8 }, spread = 180, z = -0.5,
	})
	-- ⑫ 종류별 덧층
	if kind == "frost" then
		Kit.emit(CFrame.new(g + V3(0, 3.5, 0)), { tex = "twinkle", rate = 18 * q, dur = dur, shape = "Cylinder", box = V3(D * 0.9, 0.3, D * 0.9), life = { 0.9, 1.4 }, size = { 0.28, 0 }, color = P.hot, le = 0.6, bright = 1.8, speed = { 0.3, 1 }, acc = V3(0, -2.4, 0), spread = 180, z = 1 })
		Kit.emit(CFrame.new(g + V3(0, 0.3, 0)), { tex = "ice_burst", rate = 3 * q, dur = dur * 0.8, shape = "Cylinder", box = V3(D * 0.8, 0.2, D * 0.8), life = { 0.4, 0.5 }, size = { 0.9, 1.4 }, color = P.hot, le = 0.4, bright = 1.6, rot = { -20, 20 }, flip = "OneShot", fps = 30, z = 1 })
	elseif F.inward then
		St.stream(20 * q, dur, function() -- 가장자리에서 가운데로 빨려 드는 줄기(살짝 휘어 돎)
			local p, out = St.rim(g + V3(0, St.rand(0.4, 1.2), 0), r * St.rand(0.85, 1.0))
			local side = V3(-out.Z, 0, out.X)
			return p, (-out + side * 0.35).Unit * r * St.rand(1.4, 1.8)
		end, { P = P, w = 0.16, lenT = 0.11, maxLen = 2.6, life = { 0.4, 0.55 }, dots = 18, dotAcc = V3(0, -1, 0) })
		St.stream(16 * q, dur, function() -- 위에서 짓눌러 떨어지는 가루 줄기
			return St.disk(g + V3(0, r * 0.9, 0), r * 0.8), V3(0, -St.rand(7, 11), 0)
		end, { P = P, w = 0.09, len = 0.9, life = { 0.4, 0.7 }, land = g.Y + 0.1, landFx = 0.35, dots = 8 })
	elseif F.smoke then
		Kit.emit(CFrame.new(g + V3(0, 0.4, 0)), {
			tex = "sv_wisp", rate = 8 * q, dur = dur, shape = "Cylinder", box = V3(D * 0.8, 0.3, D * 0.8), life = { 0.7, 1.0 }, size = { 1.4, 2.6 }, color = { P.main, P.deep }, le = 0.35, bright = 1.8,
			transp = { 0.4, 0.55, 1 }, speed = { 0.5, 1.5 }, acc = V3(0, 1.5, 0), rot = { -20, 20 }, fps = 18, z = 0.5,
		})
	elseif F.swirl then
		for k = 0, 2 do
			floor("windline", D * (0.55 + k * 0.2), P.hot, { from = 0.6, grow = 1, fadeIn = 0.15, bright = 1.6, t0 = 0.45 + k * 0.1, spin = (if k % 2 == 0 then 220 else -160), rot = k * 120, z = 5.5 })
		end
		St.stream(12 * q, dur, function() -- 바닥을 따라 휘감아 도는 바람 줄기
			local p, out = St.rim(g + V3(0, St.rand(0.3, 0.9), 0), r * St.rand(0.3, 0.9))
			local side = V3(-out.Z, 0, out.X)
			return p, (side + out * 0.15).Unit * St.rand(8, 12)
		end, { P = P, w = 0.15, lenT = 0.2, maxLen = 2.4, life = { 0.3, 0.45 }, acc = V3(0, 2, 0), dots = 16 })
	elseif F.embers then
		Kit.emit(CFrame.new(g + V3(0, 0.3, 0)), { tex = "sv_flame", rate = 6 * q, dur = dur * 0.8, shape = "Cylinder", box = V3(D * 0.8, 0.2, D * 0.8), life = { 0.35, 0.55 }, size = { 0.9, 1.6, 0.4 }, color = { P.hot, P.main, P.deep }, le = 0.75, bright = 2.4, transp = { 0.2, 0.35, 1 }, speed = { 1, 2 }, dir = "Top", spread = 10, rot = { -10, 10 }, fps = 34, z = 1 })
	elseif F.gold then
		Kit.emit(CFrame.new(g + V3(0, 2.5, 0)), { tex = "svd_dust", rate = 4 * q, dur = dur, shape = "Cylinder", box = V3(D * 0.6, 1.5, D * 0.6), life = { 1.0, 1.4 }, size = { 1.4, 2.6, 3 }, color = { P.hot, P.hot, P.main }, le = 0.6, bright = 3, transp = { 0.1, 0.2, 0.5, 1 }, speed = { 0.3, 1 }, acc = V3(0, -1.5, 0), rot = { 0, 360 }, z = 0 })
	end
	-- ⑬ 펼쳐지는 순간
	if o.spread ~= false then
		Kit.floor("ig_ring", gy, D * 1.05, P.hot, { life = 0.28, from = 0.1, grow = 1, fadeOut = 0.12, bright = 2.8, z = 6 })
		Kit.floor("svd_ring_soft", gy, D * 1.15, P.main, { life = 0.35, from = 0.15, grow = 1, fadeOut = 0.2, bright = 2, t0 = 0.2, z = 5.8 })
		St.burst(math.ceil(18 * q), function() -- 펼쳐지는 순간 바깥으로 쭉 뻗는 줄기
			local p, out = St.rim(g + V3(0, St.rand(0.25, 0.6), 0), r * 0.2)
			return p, (out + V3(0, St.rand(0, 0.15), 0)).Unit * r * St.rand(5, 7)
		end, { P = P, w = 0.2, lenT = 0.05, minLen = 1, maxLen = 3.2, life = { 0.2, 0.32 }, drag = 6, dots = 20 })
	end
	-- 끝: 테두리에서 가루가 확 떠오르며 꺼짐
	Kit.after(math.max(0.1, dur - 0.15), function()
		Kit.emit(CFrame.new(g + V3(0, 0.2, 0)), {
			tex = "svd_dot", n = math.ceil(30 * q), shape = "Cylinder", style = "Surface", box = V3(D, 0.1, D), life = { 0.5, 0.9 }, size = { 0.14, 0.1, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3.2,
			transp = { 0.1, 0.7, 0.1, 0.6, 0.2, 1 }, speed = { 0.5, 2 }, acc = V3(0, 5, 0), z = 2,
		})
	end)
end

---------------------------------------------------------------- 막 구(보호막·돔): 일렁이는 구(ForceField) + 육각 격자 구(블렌더 tools/orb_model.py, 안팎 두 벌 반대로 돎) + 흰 테 맥박
-- 반환 = { parts, set(cf, scale) }: 매 프레임 set 으로 옮김(크기는 지름)
function S.orb(P, diameter: number, o)
	o = o or {}
	local parts = {}
	local function ball(col: Color3, mat, t: number, k: number)
		local b = Kit.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * diameter * k, Color = Kit.tone(col), Material = mat, Transparency = t, CFrame = CFrame.new() })
		b.Material = mat
		table.insert(parts, { p = b, k = k, spin = 0 })
		return b
	end
	ball(P.main, M.ForceField, o.t or 0.05, 1)
	ball(P.hot, M.ForceField, o.shell or 0.6, 1.04)
	local base = Kit.base("orb_hex")
	local function hex(col: Color3, t: number, k: number, spin: number)
		local m = Kit.mesh("orb_hex", CFrame.new(), diameter * k / math.max(base.X, 0.01) / Kit.TONE.size, col, { material = M.Neon, t0 = t })
		if m then
			m.Material = M.Neon
			table.insert(parts, { p = m, k = k, spin = spin, mesh = true })
		end
		return m
	end
	local h1 = hex(P.main, o.hexT or 0.3, 1.0, 0.35)
	hex(P.deep, o.deepT or 0.6, 0.94, -0.5)
	local t0 = os.clock()
	local api = {}
	api.parts = parts
	api.hex = h1
	function api.set(cf: CFrame, scale: number?)
		local t = os.clock() - t0
		local sc = scale or 1
		for _, it in parts do
			if it.p.Parent then
				it.p.CFrame = cf * CFrame.Angles(0, t * it.spin, t * it.spin * 0.3)
				if it.mesh then
					local b = Kit.base("orb_hex")
					it.p.Size = b * (diameter * it.k * sc / math.max(b.X, 0.01))
				else
					it.p.Size = Vector3.one * diameter * it.k * sc
				end
			end
		end
	end
	function api.fade(time: number)
		for _, it in parts do
			if it.p.Parent then
				Kit.tween(it.p, time, { Transparency = 1 })
				Kit.kill(it.p, time + 0.05)
			end
		end
	end
	function api.pulse(P2)
		if h1 and h1.Parent then
			h1.Color = Kit.tone(P2.hot)
			h1.Transparency = math.max(0, (o.hexT or 0.3) - 0.3) -- 12-23 옅은 막은 맥박도 옅게
			Kit.tween(h1, 0.25, { Color = Kit.tone(P2.main), Transparency = o.hexT or 0.3 })
		end
	end
	return api
end

---------------------------------------------------------------- 에너지 막(방패 막기 등): 판 한 장이 아니라 앞으로 볼록한 3D 막(블렌더 tools/barrier_model.py)
-- getCF(): 막의 가운데·방향(판 좌표 — Y 가 앞쪽을 봄, Kit.plane 과 같은 규칙) · size: 너비 · life: 유지 시간
--   ① 일렁이는 덮개(ForceField) ② 바깥 덮개 한 겹 더(흰빛, 옅게) ③ 육각 결 선(네온) ④ 안쪽 육각 결(진하게·조금 작게·30° 돌림 → 깊이)
--   ⑤ 테두리 고리(흰빛 네온) ⑥ 뒤 번짐(옅은 판) ⑦ 0.28초마다 육각 결이 한 번씩 확 밝아졌다 식는 맥박
--   ⑧ 겉에서 톡톡 켜지는 반짝 ⑨ 앞으로 떠오르는 빛 가루 ⑩ 테두리에서 옆으로 튀는 바늘 → 끝나면 조각으로 부서짐
function S.barrier(getCF: () -> CFrame, P, size: number, life: number, mine: boolean?)
	local items: { { p: BasePart, kind: string, off: CFrame? } } = {}
	local cf0 = getCF()
	local base = Kit.base("barrier_cap")
	local k = size / math.max(base.X, 0.01) / Kit.TONE.size
	-- 메시 한 벌: name · 크기 배율 · 색 · 재질 · 보이는 투명도 · 돌림(앞 축 기준)
	local meshes = {}
	local function mesh(name: string, sc: number, col: Color3, mat, t0: number, roll: number?)
		local m = Kit.mesh(name, cf0, k * sc * 0.3, col, { material = mat, t0 = 1 })
		if not m then
			return nil
		end
		m.Material = mat
		table.insert(items, { p = m, kind = "mesh", off = CFrame.Angles(0, 0, math.rad(roll or 0)), rim = name == "barrier_rim" })
		table.insert(meshes, { m = m, sc = sc, t0 = t0 })
		Kit.tween(m, 0.16, { Size = Kit.base(name) * k * sc * Kit.TONE.size }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		Kit.tween(m, 0.1, { Transparency = t0 })
		Kit.tween(m, 0.22, { Transparency = 1 }, nil, nil, life - 0.22)
		Kit.kill(m, life + 0.05)
		return m
	end
	mesh("barrier_cap", 0.985, P.main, M.Glass, 0.66) -- 단단한 몸(방패 한 장이 「띵」 서 있는 느낌 — 12-18 사용자)
	mesh("barrier_cap", 1.0, P.main, M.ForceField, 0)
	mesh("barrier_cap", 1.05, P.hot, M.ForceField, 0.55)
	local hex = mesh("barrier_hex", 1.0, P.main, M.Neon, 0.25)
	mesh("barrier_hex", 0.93, P.deep, M.Neon, 0.55, 30)
	local rim = mesh("barrier_rim", 1.0, P.hot, M.Neon, 0.05)
	mesh("barrier_rim", 1.03, P.main, M.ForceField, 0)
	mesh("barrier_rim", 1.08, P.main, M.ForceField, 0.5) -- 가장자리 번짐 한 겹 더
	-- ⑥ 뒤 번짐(막 가운데 뒤, 아주 옅게 — 흰 방에서도 색이 남게)
	local glow = Kit.plane("glow", cf0, size * 1.1, P.main, { life = life, from = 0.5, grow = 1, fadeIn = 0.08, fadeOut = 0.3, bright = 1.2, double = true, t0 = 0.7 })
	if glow then
		table.insert(items, { p = glow, kind = "plane", off = CFrame.new(0, -0.6, 0) })
	end
	-- ⑧⑨ 겉 입자(막을 따라 움직이는 받침)
	local glints = Kit.emit(cf0, { tex = "svd_glint_a", rate = 24, dur = life, shape = "Cylinder", box = V3(size * 0.8, 0.1, size * 0.8), life = { 0.12, 0.2 }, size = { 0, 0.75, 0.25, 0 }, color = { P.hot, P.main }, le = 0.45, bright = 3.2, rot = { 0, 90 }, z = 3 })
	local motes = Kit.emit(cf0, {
		tex = "svd_dot", rate = 30, dur = life, shape = "Cylinder", box = V3(size * 0.85, 0.1, size * 0.85), life = { 0.5, 0.9 }, size = { 0.12, 0.09, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3.2,
		transp = { 0.1, 0.7, 0.1, 0.6, 0.2, 1 }, speed = { 0.6, 2 }, dir = "Top", spread = 30, drag = 1, z = 2,
	})
	for _, h in { glints, motes } do
		if h then
			table.insert(items, { p = h, kind = "holder" })
		end
	end
	-- 따라다니기: 판 좌표(Y = 앞) → 메시 좌표(−Z = 앞). 메시 가운데는 꼭짓점에서 깊이/2 뒤
	--   12-18 사용자 「몸 앞에 붙은 막하고 앞에 금색 링이 따로 논다」: 테두리 고리(barrier_rim)를 꼭짓점 자리에 두던 것 → 덮개 가장자리(뒤쪽)에 딱 맞춤
	local capB, rimB = Kit.base("barrier_cap"), Kit.base("barrier_rim")
	local function place()
		local cf = getCF()
		local pos, look = cf.Position, cf.UpVector
		local mcf = CFrame.lookAt(pos, pos + look)
		for _, it in items do
			local p = it.p
			if p.Parent then
				if it.kind == "mesh" then
					local z = p.Size.Z * 0.5
					if it.rim then -- 가장자리 = 꼭짓점에서 덮개 깊이만큼 뒤
						z = capB.Z / math.max(rimB.X, 0.01) * p.Size.X - p.Size.Z * 0.5
					end
					p.CFrame = mcf * CFrame.new(0, 0, z) * (it.off or CFrame.identity)
				elseif it.kind == "plane" then
					p.CFrame = Kit.planeCF(cf * (it.off or CFrame.identity))
				else
					p.CFrame = cf
				end
			end
		end
	end
	place()
	Kit.run(life, function()
		place()
	end)
	-- 「띵」: 따로 뜨는 큰 고리 없이 막 자체가 울림 — 꼭짓점 반짝 → 육각 결이 꼭짓점부터 밝아짐 → 가장자리 테가 한 번 번쩍(같은 자리·같은 크기)
	local depth = capB.Z / math.max(capB.X, 0.01) * size
	do
		local cf = getCF()
		Detail.pin(cf.Position + cf.UpVector * 0.15, P, 2.2, { lines = true })
		local ring = Kit.plane("ig_ring", cf, size * 1.12, P.hot, { life = 0.26, from = 0.96, grow = 1.04, fadeOut = 0.18, bright = 3, double = true })
		if ring then -- 가장자리 테와 같은 자리·같은 크기(덮개 깊이만큼 뒤)
			table.insert(items, { p = ring, kind = "plane", off = CFrame.new(0, -depth, 0) })
		end
		Kit.after(0.06, function()
			if rim and rim.Parent then
				rim.Color = Kit.tone(Kit.WHITE)
				rim.Transparency = 0
				Kit.tween(rim, 0.3, { Color = Kit.tone(P.hot), Transparency = 0.05 })
			end
			St.burst(10, function() -- 테두리를 따라 옆으로 튀는 줄기(막 가장자리에서만)
				local c = getCF()
				local a = rng:NextNumber(0, math.pi * 2)
				local rr = size * 0.5
				local pp = (c * CFrame.new(math.cos(a) * rr, -depth, math.sin(a) * rr)).Position
				local tan = c:VectorToWorldSpace(V3(-math.sin(a), 0, math.cos(a)) * (if rng:NextNumber() < 0.5 then 1 else -1) + V3(math.cos(a), 0, math.sin(a)) * 0.4).Unit
				return pp, tan * St.rand(14, 22)
			end, { P = P, w = 0.12, lenT = 0.06, minLen = 0.6, maxLen = 1.4, life = { 0.14, 0.22 }, drag = 6, dots = 12 })
		end)
		Kit.after(0.12, function()
			if hex and hex.Parent then
				hex.Color = Kit.tone(P.hot)
				hex.Transparency = 0
				Kit.tween(hex, 0.25, { Color = Kit.tone(P.main), Transparency = 0.25 })
			end
		end)
	end
	-- ⑦ 맥박 · ⑩ 테두리 바늘
	local n = math.max(1, math.floor((life - 0.25) / 0.28))
	for i = 1, n do
		Kit.after(i * 0.28, function()
			if hex and hex.Parent then
				hex.Color = Kit.tone(P.hot)
				hex.Transparency = 0
				Kit.tween(hex, 0.2, { Color = Kit.tone(P.main), Transparency = 0.25 })
			end
			if mine then
				local cf = getCF()
				local a = rng:NextNumber(0, math.pi * 2)
				local edge = (cf * CFrame.new(math.cos(a) * size * 0.5, -depth, math.sin(a) * size * 0.5)).Position
				local tangent = cf:VectorToWorldSpace(V3(-math.sin(a), 0.2, math.cos(a))).Unit
				St.burst(2, function()
					return edge, (tangent + St.cone(tangent, 25) * 0.3).Unit * St.rand(10, 16)
				end, { P = P, w = 0.1, lenT = 0.06, minLen = 0.5, maxLen = 1.1, life = { 0.14, 0.2 }, drag = 6, dots = 10 })
			end
		end)
	end
	-- 끝: 조각으로 부서져 떨어짐
	Kit.after(life - 0.12, function()
		local cf = getCF()
		Kit.emit(cf, {
			tex = "svd_shard", n = 18, shape = "Cylinder", box = V3(size * 0.8, 0.1, size * 0.8), life = { 0.35, 0.6 }, size = { 0.5, 0.3, 0 }, color = { P.hot, P.main }, le = 0.4, bright = 2.6,
			speed = { 4, 10 }, dir = "Top", spread = 60, acc = V3(0, -30, 0), drag = 2, orient = "VelocityParallel", rot = { 0, 0 }, squash = { 2.2, 1.6 }, z = 2,
		})
		Detail.glints(cf.Position, P, 5, size * 0.35, { size = 0.8, dur = 0.16 })
		Detail.motes(cf.Position, nil, P, 10, { k = 0.9, clumps = 1 })
	end)
end

return S
