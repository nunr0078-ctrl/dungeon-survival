-- LX 팩 부품으로 짠 층 (12-17, 사용자 「참격만 따오고 색 바꾸고, 부분부분 따와서 모든 직업에」)
--   그림: LX Combat VFX 의 그림을 직업 색으로 「색상만 돌려」 우리 그림으로 올린 것(밝기·투명도·모양은 원본과 1픽셀도 안 다름)
--         만드는 법·번호는 docs/VFX_GUIDE.md 「LX 부품 목록」·「LX 그림 색 돌리기」
--   값(크기·수명·속도·끌림·중력·겹 순서)은 LX 원본 Crosscut 그대로 — 크기만 k 배
local ContentProvider = game:GetService("ContentProvider")
local Workspace = game:GetService("Workspace")

local Kit = require(script.Parent.VfxKit)
local Detail = require(script.Parent.VfxDetail) -- 12-18 디테일 층 켜짐 여부(큰 별·혀를 눌러 둠)

local LX = {}
local V3 = Vector3.new
local rgb = Color3.fromRGB
local rng = Random.new()

-- 색 묶음 이름 → 그 색으로 돌린 그림(번호 = LX 부품 목록 번호)
--   84~87 참격 초승달(2×2) · 88 흰 바늘 · 90·91 칼금 띠 · 92~95 맞는 별(2×2) · 96~99 긁힘·불티 줄(4×4)
--   89(흰 별)는 원래 흰색이라 원본 그대로
local SETS = {
	ember = { -- 전사 주황(색상 20°)
		[84] = 139484292696604, [85] = 106615985298549, [86] = 83037917511439, [87] = 87360724240401,
		[88] = 93144316741238, [90] = 83333496762022, [91] = 94143331270030,
		[92] = 74138166612557, [93] = 118849281692057, [94] = 74547240759636, [95] = 100435017157366,
		[96] = 80905829777740, [97] = 97803115862371, [98] = 112486657704741, [99] = 80633704376930,
	},
}
SETS.steel = SETS.ember
SETS.shadow = { -- 도적 보라(색상 263° = PAL.shadow 본색) — 84~99 Crosscut + 306~318 ThousandCuts
	[84] = 116566971138239, [85] = 138380666881135, [86] = 139043581040435, [87] = 130019915120099,
	[88] = 89308937590898, [92] = 86510121249763, [93] = 112735228658278, [94] = 117157676230561, [95] = 135399651555532,
	[96] = 124406693481956, [97] = 94205293510386, [98] = 75574985610893, [99] = 90303070389448,
	[306] = 118712758758403, [307] = 122374250138437, [308] = 98505910701541, [309] = 89018364771654, [310] = 132452957182221,
	[311] = 77122590633538, [312] = 111655330952175, [313] = 120804726810304, [314] = 99407355054740, [315] = 128218431158319,
	[316] = 136854002286900, [317] = 123621784512981, [318] = 134605159309059,
}
SETS.blood = { -- 급소 찌르기 등 핏빛: LX 원본 빨강 그대로(색상 0° 근처) — ThousandCuts 는 원본 분홍
	[84] = 78244094684446, [85] = 130320870883162, [86] = 139831521786508, [87] = 133520560305041,
	[88] = 95085652770599, [92] = 79996308091728, [93] = 113019660282294, [94] = 125676573195077, [95] = 102631471932305,
	[96] = 84960345867934, [97] = 118666513141215, [98] = 132253608581294, [99] = 110240485389796,
	[306] = 105537721169634, [307] = 134792596022487, [308] = 135608184892796, [309] = 115562965635438, [310] = 101513635459111,
	[315] = 137102522970725, [316] = 88093277154026, [317] = 79639906449904,
}
SETS.crimson = SETS.blood
SETS.wind = { -- 궁수 바람 연두(색상 144° = PAL.wind 본색) — 84~99 Crosscut (12-17, tools/lx_recolor.js)
	[84] = 127538010154973, [85] = 106123697741081, [86] = 75196270316915, [87] = 134416976310995,
	[88] = 70433221365430, [90] = 130439436635575, [91] = 130826229477397,
	[92] = 78930398842471, [93] = 109502189810389, [94] = 80136831699883, [95] = 95891233176033,
	[96] = 78045370886379, [97] = 112072371434135, [98] = 96930029432478, [99] = 84589831118102,
}
SETS.frost = { -- 서리 파랑(색상 203° = PAL.frost 본색) — 궁수 빙결 화살·마법사 서리 (12-17)
	[84] = 123104697121147, [85] = 82460531825667, [86] = 107099893894082, [87] = 138220640384938,
	[88] = 98918745322498, [90] = 74254465657978, [91] = 111303705474015,
	[92] = 125034383507785, [93] = 100625315059024, [94] = 136349783697222, [95] = 134123393020974,
	[96] = 89331766359092, [97] = 78189792703201, [98] = 108414894738328, [99] = 89346449227171,
}
SETS.arcane = { -- 마법사 비전 파랑(색상 223° = PAL.arcane 본색) — 마법사 작업 때 씀 (12-17 미리 만들어 둠)
	[84] = 89359760008174, [85] = 95432148700810, [86] = 100530459367531, [87] = 80162582866157,
	[88] = 117957192865794, [90] = 111674114151629, [91] = 137833150455983,
	[92] = 83592582634353, [93] = 87896142891265, [94] = 132739765898655, [95] = 83652938524028,
	[96] = 85461804127727, [97] = 112726697041980, [98] = 109788083618241, [99] = 75096757897276,
}
SETS.storm = { -- 번개 보라(색상 261° = PAL.storm 본색) — 마법사 연쇄 번개·비전 광선 (12-17 미리 만들어 둠)
	[84] = 90673720652981, [85] = 140641152314373, [86] = 105034295563028, [87] = 113518739574828,
	[88] = 131568220381251, [90] = 79719776534789, [91] = 85075830667197,
	[92] = 70523597446540, [93] = 125830380908665, [94] = 112151159556992, [95] = 122075235978243,
	[96] = 94268540619624, [97] = 91214130195352, [98] = 102718660661213, [99] = 71309308224312,
}
local WHITE_STAR = "rbxassetid://108685731447870" -- 89 Flash
local GLOW = "rbxassetid://126151501789904" -- 251 흰 둥근 빛(Hush·Spill·Blaze·Halo)

local function tex(set, n: number): string
	return "rbxassetid://" .. tostring(set[n])
end

function LX.has(palName: string?): boolean
	return palName ~= nil and SETS[palName] ~= nil
end

function LX.ids(): { string }
	local out = { WHITE_STAR, GLOW }
	for _, set in SETS do
		for _, id in set do
			table.insert(out, "rbxassetid://" .. tostring(id))
		end
	end
	return out
end

-- 미리 그리기(LX 에서 배운 것): 안 보이는 점에 한 번씩 그려 두면 처음 쓸 때 흰 네모가 안 뜬다
function LX.preload()
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(LX.ids())
			Kit.warm(LX.ids()) -- 받기만으로는 첫 평타에 칼금·별이 빠짐(12-18 저녁) → 한 번 그려 둠
			Kit.warmBands({ GLOW, "rbxassetid://138714930550103", "rbxassetid://91070128968016" }) -- 빛줄기(Beam)로 쓰는 것: 겹 빛줄기 번짐 · 빛기둥 Shaft1·2
		end)
	end)
end

local NS, CS = NumberSequence.new, ColorSequence.new
local function ns(pairs_: { { number } }): NumberSequence
	local keys = {}
	for _, p in pairs_ do
		table.insert(keys, NumberSequenceKeypoint.new(p[1], p[2], p[3] or 0))
	end
	return NS(keys)
end
local function cs(pairs_: { any }): ColorSequence
	local keys = {}
	for _, p in pairs_ do
		table.insert(keys, ColorSequenceKeypoint.new(p[1], p[2]))
	end
	return CS(keys)
end

-- 입자 하나 짜서 n 개 뿜기. o: tex · grid(2|4) · oneShot · life{a,b} · size(NumberSequence) · color · transp · le · bright
--   z · speed{a,b} · spread · drag · acc · rot{a,b} · rotSpeed{a,b} · orient · delay
local ZB = 0 -- 지금 그리는 이펙트 전체를 카메라 쪽으로 당기는 칸(맞는 몸에 가려지지 않게)
local TINT: Color3? = nil -- 색을 따로 안 준 그림에 곱할 색(12-17 도적 「색이 날린다」: 흰 심지까지 본색 쪽으로 물들여 진하게)
local function emit(att: Attachment, o, n: number)
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Rate = 0
	e.Texture = o.tex
	if o.grid then
		e.FlipbookLayout = if o.grid == 2 then Enum.ParticleFlipbookLayout.Grid2x2 else Enum.ParticleFlipbookLayout.Grid4x4
		e.FlipbookMode = if o.oneShot then Enum.ParticleFlipbookMode.OneShot else Enum.ParticleFlipbookMode.Loop
		if not o.oneShot then
			e.FlipbookFramerate = NumberRange.new(0)
			e.FlipbookStartRandom = true -- 칸 하나 고정(긁힘 줄은 16가지 모양 중 아무거나)
		end
	end
	e.Lifetime = NumberRange.new(o.life[1], o.life[2] or o.life[1])
	e.Size = o.size
	e.Color = o.color or (if TINT then CS(TINT) else CS(Color3.new(1, 1, 1)))
	e.Transparency = o.transp or NS(0)
	e.LightEmission = o.le or 0
	e.LightInfluence = 0
	e.Brightness = o.bright or 3
	e.ZOffset = (o.z or 0) + ZB
	local sp = o.speed or { 0, 0 }
	e.Speed = NumberRange.new(sp[1], sp[2])
	e.SpreadAngle = Vector2.new(o.spread or 0, o.spread or 0)
	e.Drag = o.drag or 0
	e.Acceleration = o.acc or Vector3.zero
	local r = o.rot or { 0, 0 }
	e.Rotation = NumberRange.new(r[1], r[2])
	local rs = o.rotSpeed or { 0, 0 }
	e.RotSpeed = NumberRange.new(rs[1], rs[2])
	if o.orient then
		e.Orientation = o.orient
	end
	e.TimeScale = 1 / Kit.SLOW
	e.Parent = att
	if o.delay and o.delay > 0 then
		Kit.after(o.delay, function()
			if e.Parent then
				e:Emit(n)
			end
		end)
	else
		e:Emit(n)
	end
	return e
end

local function holder(at: CFrame, life: number): Attachment
	local p = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = at })
	local a = Instance.new("Attachment")
	a.Parent = p
	Kit.kill(p, life)
	return a
end

-- 맞는 자리 크게 터짐(Crosscut 「RIP」 순간 그대로): 흰 별 · 본색 별 앞뒤 · 큰 번짐 · 불꽃 혀 · 부스러기
--   d0: 늦게 터질 초 · amt: 혀·부스러기 개수 배율(1 = 원본)
local function hitBurst(att: Attachment, k: number, set, P, d0: number, amt: number, tk: number?)
	local S = 13 * k
	local sc = k
	local hot, main, deep = P.hot, P.main, P.deep
	-- 12-18 디테일 층(사용자 「효과 하나 빡 크게 넣으니까 촌스럽다」): 화면을 덮던 큰 흰 별은 작게·본색 심지로, 길게 남던 혀는 줄이고 짧게
	--   → 그 자리를 VfxDetail 의 잔 층(바늘·반짝·조각·금가루)이 채운다
	--   12-18 오후: 줄임 정도 t(0 = 예전 크기 · 1 = 줄인 크기) — 평타는 Vfx 가 직업별 값(Detail.tk)을 넘기고, 기술은 지금처럼 1
	local t = tk or (if Detail.trim() then 1 else 0)
	local det = Detail.on() and t > 0 -- 혀 끝이 가늘어지며 사라지는 모양(t = 0 이면 예전 그대로 — 전사 D안 그대로)
	local mx = Detail.mix
	local WS, CSz, TK, TL, TN = mx(1, 0.5, t), mx(1, 0.72, t), mx(1, 0.65, t), mx(1, 0.6, t), mx(1, 0.45, t)
	-- 맞는 순간 흰 별(Flash 0.085초) + 본색 별 앞뒤(RF1·RB1 0.13초)
	emit(att, { tex = WHITE_STAR, grid = 2, oneShot = true, life = { mx(0.085, 0.06, t) }, size = NS(S * WS), color = if t >= 0.5 then CS(hot) else nil, bright = 3, z = 6, delay = d0 }, 1)
	emit(att, { tex = tex(set, 94), grid = 2, oneShot = true, life = { 0.13 }, size = NS(S * CSz), bright = 3, z = 4, delay = d0 }, 1)
	emit(att, { tex = tex(set, 92), grid = 2, oneShot = true, life = { 0.13 }, size = NS(S * CSz), bright = 3, z = 0, delay = d0 }, 1)
	emit(att, { tex = tex(set, 95), grid = 2, oneShot = true, life = { 0.36 * TL }, size = ns({ { 0, S * CSz }, { 1, S * CSz * 1.06 } }), bright = 3, z = 4, delay = d0 + 0.13 }, 1)
	-- 큰 번짐(Blaze)
	emit(att, { tex = GLOW, life = { 0.22 }, size = ns({ { 0, 6 * k * CSz }, { 0.3, 13 * k * CSz }, { 1, 10 * k * CSz } }), color = cs({ { 0, hot }, { 0.3, main }, { 1, deep } }),
		transp = ns({ { 0, 0.5 }, { 0.35, 0.7 }, { 1, 1 } }), le = 1, bright = 2, z = -3, delay = d0 }, 1)
	-- 불꽃 혀(TongH·TongD) — 빠르게 튀어 나가다 확 멈춤
	-- 디테일 층에서는 혀가 멈춘 채 허공에 걸려 있지 않게: 끝으로 갈수록 가늘어지며 사라진다(흰 방에서 검붉은 할퀸 자국처럼 남던 것)
	local tongueSize = function(a: number, b: number)
		if det then
			return ns({ { 0, 2 * k * TK, 0.25 * k }, { 0.25, a * k * TK, 1.25 * k * TK }, { 1, 0.6 * k * TK, 0 } })
		end
		return ns({ { 0, 2 * k * TK, 0.25 * k }, { 0.25, a * k * TK, 1.25 * k * TK }, { 1, b * k * TK, 1.25 * k * TK } })
	end
	local tongueTr = if det then ns({ { 0, 0 }, { 0.45, 0 }, { 1, 1 } }) else nil
	emit(att, { tex = tex(set, 99), grid = 4, oneShot = true, life = { 0.3 * TL, 0.5 * TL }, size = tongueSize(5, 6), transp = tongueTr,
		bright = 3, z = 2, speed = { 34 * sc, 62 * sc }, spread = 102, drag = 5.5, orient = Enum.ParticleOrientation.VelocityParallel, delay = d0 }, math.ceil(7 * amt * TN))
	emit(att, { tex = tex(set, 98), grid = 4, oneShot = true, life = { 0.42 * TL, 0.72 * TL }, size = tongueSize(5.5, 7), transp = tongueTr,
		bright = 3, z = 3, speed = { 38 * sc, 70 * sc }, spread = 102, drag = 5.2, acc = V3(0, -12, 0), orient = Enum.ParticleOrientation.VelocityParallel, delay = d0 }, math.ceil(6 * amt * TN))
	-- 굴러 떨어지는 부스러기(ScrD)
	local DK, DL = mx(1, 0.62, t), mx(1, 0.7, t) -- 디테일 층: 부스러기도 잘게·짧게
	emit(att, { tex = tex(set, 96), grid = 4, life = { 0.6 * DL, 1.2 * DL }, size = ns({ { 0, 2.3 * k * DK, 1.4 * k * DK }, { 0.6, 1.8 * k * DK, 1.1 * k * DK }, { 1, 0 } }),
		bright = 4, z = 3, speed = { 8 * sc, 34 * sc }, spread = 102, drag = 2.6, acc = V3(0, -18, 0), rot = { 0, 360 }, rotSpeed = { -110, 110 }, delay = d0 },
		math.ceil(8 * amt * mx(1, 0.6, t)))
end

-- 칼 한 번 그음(LX Crosscut 한 획 그대로) ─────────────────────────────────────────────
--   at: 베기 가운데 · dir: 베는 쪽(앞) · sweep: 칼이 지나가는 쪽(월드) · k: 크기 배율(Crosscut 원본 = 1, 지름 약 26칸)
--   style: nil|"chop"(내려찍기) · big: 막타(별·흰 번쩍·불꽃 혀 더) · P: 색 묶음
function LX.cut(at: Vector3, dir: Vector3, sweep: Vector3, k: number, P, palName: string, o)
	o = o or {}
	local set = SETS[palName]
	if not set then
		return false
	end
	local cam = Workspace.CurrentCamera
	-- 화면에서 칼이 오른쪽으로 가면 B(왼 위 → 오른 아래), 왼쪽으로 가면 A(오른 위 → 왼 아래)
	local right = if cam then cam.CFrame.RightVector else V3(1, 0, 0)
	local toRight = sweep:Dot(right) >= 0
	local first, second = if toRight then 86 else 84, if toRight then 87 else 85
	local roll = o.roll or 0 -- 화면에서 더 돌리기(도, 시계 방향 +)
	if o.chop then -- 세로로 세움(입자 Rotation + = 반시계)
		roll += if toRight then -50 else 55
	end
	local big = o.big == true
	ZB = o.zb or 0
	TINT = o.tint
	local life = 1.4
	local att = holder(CFrame.new(at), life)
	local dark = P.dark or rgb(15, 4, 0)
	local hot, main, deep = P.hot, P.main, P.deep
	local S = 13 * k

	-- 뒤를 살짝 어둡게(Hush) → 칼금이 어떤 배경에서도 튐 (o.noHush = 뺌: 도적은 회색 번짐이 「붙인 느낌」이라 뺌)
	if not o.noHush then
		emit(att, { tex = GLOW, life = { 0.17 }, size = ns({ { 0, 12 * k }, { 1, 15 * k } }), color = CS(Kit.dark(dark, 0.3)),
			transp = ns({ { 0, 0.85 }, { 0.4, 0.5 }, { 0.85, 0.5 }, { 1, 1 } }), bright = 1, z = -4 }, 1)
	end
	-- 첫 획(0.1초) + 그림자 겹(조금 크게, 어두운 색) — 그림자 겹이 있어서 흰 바탕에서도 칼금 모양이 또렷
	emit(att, { tex = tex(set, first), grid = 2, oneShot = true, life = { 0.1 }, size = NS(S), bright = 3, z = 2, rot = { roll, roll } }, 1)
	emit(att, { tex = tex(set, first), grid = 2, oneShot = true, life = { 0.1 }, size = NS(S * 1.05), color = CS(dark),
		transp = ns({ { 0, 0.25 }, { 1, 0.4 } }), bright = 1, z = 0.8, rot = { roll, roll } }, 1)
	-- 번진 빛(Spill)
	emit(att, { tex = GLOW, life = { 0.22 }, size = ns({ { 0, 7 * k }, { 0.2, 12 * k }, { 1, 10 * k } }), color = cs({ { 0, main }, { 1, deep } }),
		transp = ns({ { 0, 0.6 }, { 0.3, 0.72 }, { 1, 1 } }), le = 1, bright = 1.3, z = -5 }, 1)
	-- 남는 획(0.3초)
	emit(att, { tex = tex(set, second), grid = 2, oneShot = true, life = { 0.3 }, size = NS(S), bright = 3, z = 2, rot = { roll, roll }, delay = 0.095 }, 1)
	emit(att, { tex = tex(set, second), grid = 2, oneShot = true, life = { 0.3 }, size = NS(S * 1.05), color = CS(dark),
		transp = ns({ { 0, 0.25 }, { 1, 0.4 } }), bright = 1, z = 0.8, rot = { roll, roll }, delay = 0.095 }, 1)
	-- 칼날이 긁고 간 불티(ScrH) — 흰 → 본색 → 진한 색, 중력
	local sc = k
	emit(att, { tex = tex(set, 97), grid = 4, life = { 0.45, 1.1 }, size = ns({ { 0, 1.4 * k, 0.9 * k }, { 0.6, 1.0 * k, 0.65 * k }, { 1, 0 } }),
		color = cs({ { 0, Color3.new(1, 1, 1) }, { 0.3, hot }, { 0.65, main }, { 1, deep } }), bright = 3, z = 2,
		speed = { 10 * sc, 42 * sc }, spread = 102, drag = 2.8, acc = V3(0, -24, 0), orient = Enum.ParticleOrientation.VelocityParallel, delay = 0.02 },
		if big then 9 else (o.sparks or 5))

	if not big then
		-- 평타 1·2타: 맞는 자리 본색 별 하나(작게)만 — 화려한 건 막타·정수 스킬에(사용자 12-13 「직업은 전사 수준, 화려함은 정수 스킬에」)
		emit(att, { tex = tex(set, 94), grid = 2, oneShot = true, life = { 0.13 }, size = NS(S * 0.75), bright = 3, z = 4, delay = 0.08 }, 1)
	end
	if big then
		hitBurst(att, k * (o.bk or 1), set, P, 0.1, o.ba or 1, o.tk) -- bk·ba: 터짐 크기·양(도적은 몸이 작아 줄여 씀) · tk: 평타 줄임 정도
	end
	return true
end

-- 아래는 원래 색이 이미 전사 주황·금빛 근처라 원본 그림 그대로 쓰는 부품(색상: Faultline 7~30° · Kingsfall 26~34° · Sunfall 31~37° · Bonfire 25~30°)
local function rid(n: number): string
	return "rbxassetid://" .. tostring(n)
end
local FL = { B1 = rid(89429505301421), B2 = rid(78441369949986), Jet = rid(94839201834898), Spit = rid(130078690895418), Grit = rid(106899039158042), Dust = rid(126779202800011) }
local KF = { B = rid(91694475122446), F = rid(79906274893112), Chip = rid(77519333401762), Hot = rid(94197522852614), Rag = rid(84591905810592), RagD = rid(77680817554620), Dust = rid(121539253014776) }
local SF = { Shaft1 = rid(138714930550103), Shaft2 = rid(91070128968016), Flecks = rid(84366417625391), Pool = rid(79110602196342) }
local BF = { Fire = rid(71581665931462), Fire2 = rid(77700528171426), Embers = rid(92896862915602) }
local EXTRA = {}
for _, t in { FL, KF, SF, BF } do
	for _, id in t do
		table.insert(EXTRA, id)
	end
end
local oldIds = LX.ids
function LX.ids(): { string }
	local out = oldIds()
	for _, id in EXTRA do
		table.insert(out, id)
	end
	return out
end
local W = Color3.new(1, 1, 1)
local function emberSeq(): ColorSequence -- Faultline 불티 색(흰 → 주황 → 진한 적갈)
	return cs({ { 0, W }, { 0.35, W }, { 0.7, rgb(255, 51, 3) }, { 1, rgb(107, 7, 1) } })
end

-- 칼 한 번 크게 터짐만(맞는 자리) — 방패 강타·사슬 걸림·막기 등. k: 크기(원본 1) · amt: 혀·부스러기 개수 배율
function LX.burst(at: Vector3, k: number, P, palName: string, o)
	o = o or {}
	local set = SETS[palName]
	if not set then
		return false
	end
	ZB = o.zb or 0
	TINT = o.tint
	local att = holder(CFrame.new(at), 1.6)
	if o.light then -- 가볍게: 본색 별 하나 + 불티
		emit(att, { tex = tex(set, 94), grid = 2, oneShot = true, life = { 0.13 }, size = NS(13 * k), bright = 3, z = 4 }, 1)
		emit(att, { tex = tex(set, 97), grid = 4, life = { 0.45, 1.1 }, size = ns({ { 0, 1.4 * k, 0.9 * k }, { 0.6, 1.0 * k, 0.65 * k }, { 1, 0 } }),
			color = cs({ { 0, W }, { 0.3, P.hot }, { 0.65, P.main }, { 1, P.deep } }), bright = 3, z = 2,
			speed = { 10 * k, 42 * k }, spread = 102, drag = 2.8, acc = V3(0, -24, 0), orient = Enum.ParticleOrientation.VelocityParallel }, 6)
		return true
	end
	hitBurst(att, k, set, P, 0, o.amt or 1, o.tk)
	return true
end

-- 땅 내리찍기(Faultline 「Slam」 그대로): 뒤 어둡게 · 번쩍 · 땅에서 솟는 가시 폭발(B1 → B2) · 흙먼지 · 돌가루 · 튀는 불티 · 바닥 빛
function LX.slam(ground: Vector3, k: number, o)
	o = o or {}
	ZB = o.zb or 0
	TINT = o.tint
	local att = holder(CFrame.new(ground + V3(0, 0.3, 0)), 2)
	emit(att, { tex = GLOW, life = { 0.12 }, size = ns({ { 0, 6 * k }, { 1, 9 * k } }), color = CS(rgb(2, 0, 0)), transp = ns({ { 0, 0.8 }, { 0.5, 0.5 }, { 1, 1 } }), bright = 1, z = -4 }, 1)
	emit(att, { tex = GLOW, life = { 0.09 }, size = ns({ { 0, 2.5 * k }, { 1, 5 * k } }), color = cs({ { 0, rgb(255, 168, 76) }, { 1, rgb(107, 7, 1) } }),
		transp = ns({ { 0, 0.45 }, { 1, 1 } }), le = 1, bright = 1.5, z = -2, delay = 0.06 }, 1)
	-- 가시 폭발(2×2): 0.2초 → 0.42초, 그림자 겹 뒤에
	if o.hd and Workspace:GetAttribute("HdLX") ~= false then -- 12-18 밤: 운석·화염구처럼 크게 펴지는 곳 = 우리가 새로 그린 1024px 부채(8 프레임 한 장씩, 그림자 겹 포함)
		Kit.after(0.06, function()
			local base = ground + V3(0, 0.05, 0)
			local cam = Workspace.CurrentCamera
			if cam and (o.zb or 0) > 0 then -- 맞는 몸에 가리지 않게 카메라 쪽으로 조금(LX ZB 와 같은 뜻)
				base += (cam.CFrame.Position - base).Unit * o.zb
			end
			Kit.board("flamefan_hd", base, 12.5 * k, rgb(3, 1, 0), { life = 0.625, flip = true, ease = "lin", t0 = 0.25, bright = 1, z = 0, li = 0 })
			Kit.board("flamefan_hd", base, 12 * k, rgb(255, 255, 255), { life = 0.625, flip = true, ease = "lin", bright = 2.4, z = 1 })
		end)
	else
		emit(att, { tex = FL.B1, grid = 2, oneShot = true, life = { 0.205 }, size = NS(12 * k), bright = 3, z = 1, delay = 0.06 }, 1)
		emit(att, { tex = FL.B1, grid = 2, oneShot = true, life = { 0.205 }, size = NS(12.54 * k), color = CS(rgb(3, 1, 0)), transp = ns({ { 0, 0.2 }, { 1, 0.35 } }), bright = 1, z = 0, delay = 0.06 }, 1)
		emit(att, { tex = FL.B2, grid = 2, oneShot = true, life = { 0.42 }, size = NS(12 * k), bright = 3, z = 1, delay = 0.265 }, 1)
		emit(att, { tex = FL.B2, grid = 2, oneShot = true, life = { 0.42 }, size = NS(12.54 * k), color = CS(rgb(3, 1, 0)), transp = ns({ { 0, 0.2 }, { 1, 0.35 } }), bright = 1, z = 0, delay = 0.265 }, 1)
	end
	emit(att, { tex = GLOW, life = { 0.24 }, size = ns({ { 0, 5 * k }, { 0.3, 13 * k }, { 1, 10 * k } }), color = cs({ { 0, rgb(255, 168, 76) }, { 0.3, rgb(255, 51, 3) }, { 1, rgb(107, 7, 1) } }),
		transp = ns({ { 0, 0.45 }, { 0.35, 0.7 }, { 1, 1 } }), le = 1, bright = 2, z = -4, delay = 0.06 }, 1)
	emit(att, { tex = FL.Dust, grid = 4, oneShot = true, life = { 0.8, 1.3 }, size = ns({ { 0, 2 * k, 0.5 * k }, { 0.35, 3.5 * k, 0.75 * k }, { 1, 5 * k, 0.75 * k } }),
		transp = ns({ { 0, 0.3 }, { 0.6, 0.55 }, { 1, 1 } }), bright = 3, z = -1, speed = { 4 * k, 13 * k }, spread = 70, drag = 2.4, acc = V3(0, 6, 0), rot = { 0, 360 }, rotSpeed = { -60, 60 }, delay = 0.06 }, math.ceil(6 * (o.amt or 1)))
	emit(att, { tex = FL.Grit, grid = 4, life = { 0.5, 1 }, size = ns({ { 0, 0.9 * k, 0.5 * k }, { 0.7, 0.65 * k, 0.35 * k }, { 1, 0 } }), bright = 4, z = 1,
		speed = { 10 * k, 27 * k }, spread = 46, drag = 1.8, acc = V3(0, -60, 0), rot = { 0, 360 }, rotSpeed = { -420, 420 }, delay = 0.06 }, math.ceil(20 * (o.amt or 1)))
	emit(att, { tex = FL.Spit, grid = 4, life = { 0.5, 1.1 }, size = ns({ { 0, 1.1 * k, 0.5 * k }, { 0.6, 0.8 * k, 0.35 * k }, { 1, 0 } }), color = emberSeq(), bright = 3, z = 2,
		speed = { 13 * k, 32 * k }, spread = 34, drag = 1.1, acc = V3(0, -62, 0), orient = Enum.ParticleOrientation.VelocityParallel, delay = 0.06 }, math.ceil(9 * (o.amt or 1)))
	emit(att, { tex = GLOW, life = { 0.5 }, size = ns({ { 0, 7 * k }, { 0.3, 16 * k }, { 1, 18 * k } }), color = cs({ { 0, rgb(255, 51, 3) }, { 1, rgb(107, 7, 1) } }),
		transp = ns({ { 0, 0.55 }, { 0.25, 0.76 }, { 1, 1 } }), le = 1, bright = 1.4, z = 0.1, speed = { 0.01, 0.01 }, orient = Enum.ParticleOrientation.VelocityPerpendicular, delay = 0.06 }, 1)
	return true
end

-- 땅에서 솟는 불기둥 하나(Faultline 「Jet」 그대로, 4×4 0.92초) + 불티·돌가루·흙먼지
function LX.jet(ground: Vector3, k: number, o)
	o = o or {}
	ZB = o.zb or 0
	TINT = o.tint
	local att = holder(CFrame.new(ground + V3(0, 1.6 * k, 0)), 2)
	if o.hd and Workspace:GetAttribute("HdLX") ~= false then -- 12-18 밤: 우리가 새로 그린 1024px 불 다발(8 프레임)
		local base = ground + V3(0, 0.05, 0)
		Kit.board("flamejet_hd", base, 4.6 * k, rgb(3, 1, 0), { life = 0.92, flip = true, ease = "lin", t0 = 0.3, bright = 1, z = 0 })
		Kit.board("flamejet_hd", base, 4.4 * k, rgb(255, 255, 255), { life = 0.92, flip = true, ease = "lin", bright = 2.4, z = 1 })
	else
		emit(att, { tex = FL.Jet, grid = 4, oneShot = true, life = { 0.92 }, size = NS(3.438 * k), bright = 3, z = 1 }, 1)
		emit(att, { tex = FL.Jet, grid = 4, oneShot = true, life = { 0.92 }, size = NS(3.678 * k), color = CS(rgb(3, 1, 0)), transp = ns({ { 0, 0.2 }, { 1, 0.4 } }), bright = 1, z = 0 }, 1)
	end
	local g = holder(CFrame.new(ground + V3(0, 0.2, 0)), 2)
	emit(g, { tex = GLOW, life = { 0.2 }, size = ns({ { 0, 1.53 * k }, { 0.3, 3.67 * k }, { 1, 2.75 * k } }), color = cs({ { 0, rgb(255, 168, 76) }, { 0.35, rgb(255, 51, 3) }, { 1, rgb(107, 7, 1) } }),
		transp = ns({ { 0, 0.5 }, { 0.35, 0.74 }, { 1, 1 } }), le = 1, bright = 1.5, z = -1 }, 1)
	emit(g, { tex = FL.Spit, grid = 4, life = { 0.5, 1.1 }, size = ns({ { 0, 1.1 * k, 0.5 * k }, { 0.6, 0.8 * k, 0.35 * k }, { 1, 0 } }), color = emberSeq(), bright = 3, z = 2,
		speed = { 13 * k, 32 * k }, spread = 34, drag = 1.1, acc = V3(0, -62, 0), orient = Enum.ParticleOrientation.VelocityParallel }, 9)
	emit(g, { tex = FL.Grit, grid = 4, life = { 0.5, 1 }, size = ns({ { 0, 0.9 * k, 0.5 * k }, { 0.7, 0.65 * k, 0.35 * k }, { 1, 0 } }), bright = 4, z = 1,
		speed = { 10 * k, 27 * k }, spread = 46, drag = 1.8, acc = V3(0, -60, 0), rot = { 0, 360 }, rotSpeed = { -420, 420 } }, 6)
	emit(g, { tex = FL.Dust, grid = 4, oneShot = true, life = { 0.8, 1.3 }, size = ns({ { 0, 2 * k, 0.5 * k }, { 0.35, 3.5 * k, 0.75 * k }, { 1, 5 * k, 0.75 * k } }),
		transp = ns({ { 0, 0.3 }, { 0.6, 0.55 }, { 1, 1 } }), bright = 3, z = -1, speed = { 4 * k, 13 * k }, spread = 70, drag = 2.4, acc = V3(0, 6, 0), rot = { 0, 360 }, rotSpeed = { -60, 60 } }, 3)
	return true
end

-- 땅을 크게 내리치는 충격(Kingsfall 「Stab」 그대로): 솟는 빛 가시(4×4 앞·뒤 + 그림자) · 큰 번짐 · 흙먼지 · 돌조각 · 불티 · 찢긴 불꽃
function LX.impact(ground: Vector3, k: number, o)
	o = o or {}
	ZB = o.zb or 0
	TINT = o.tint
	local amt = o.amt or 1
	local att = holder(CFrame.new(ground + V3(0, 0.2, 0)), 2)
	emit(att, { tex = KF.B, grid = 4, oneShot = true, life = { 0.62 }, size = ns({ { 0, 16 * k }, { 1, 17.5 * k } }), bright = 3, z = -1 }, 1)
	emit(att, { tex = KF.F, grid = 4, oneShot = true, life = { 0.62 }, size = ns({ { 0, 16 * k }, { 1, 17.5 * k } }), bright = 3, z = 5 }, 1)
	emit(att, { tex = KF.B, grid = 4, oneShot = true, life = { 0.62 }, size = ns({ { 0, 16.7 * k }, { 1, 18.3 * k } }), color = CS(rgb(7, 5, 1)), transp = NS(0.35), bright = 1, z = -3 }, 1)
	emit(att, { tex = KF.B, grid = 4, oneShot = true, life = { 0.14 }, size = ns({ { 0, 11 * k }, { 1, 15 * k } }), transp = ns({ { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }), bright = o.flash or 4, z = 7 }, 1)
	emit(att, { tex = GLOW, life = { 0.26 }, size = ns({ { 0, 7 * k }, { 0.3, 18 * k }, { 1, 13 * k } }), color = cs({ { 0, rgb(255, 214, 114) }, { 0.4, rgb(255, 127, 15) }, { 1, rgb(107, 38, 2) } }),
		transp = ns({ { 0, 0.4 }, { 0.35, 0.68 }, { 1, 1 } }), le = 1, bright = 2, z = -4 }, 1)
	emit(att, { tex = KF.Dust, grid = 4, oneShot = true, life = { 0.7, 1.3 }, size = ns({ { 0, 2.5 * k, 0.5 * k }, { 0.4, 6 * k, 1.5 * k }, { 1, 8 * k, 1.5 * k } }),
		transp = ns({ { 0, 0.3 }, { 0.6, 0.5 }, { 1, 1 } }), bright = 3, z = -2, speed = { 14 * k, 34 * k }, spread = 86, drag = 3, rot = { 0, 360 }, rotSpeed = { -40, 40 } }, math.ceil(16 * amt))
	emit(att, { tex = KF.Chip, grid = 4, life = { 0.5, 1.1 }, size = ns({ { 0, 0.9 * k, 0.45 * k }, { 0.7, 0.65 * k, 0.35 * k }, { 1, 0 } }), bright = 4, z = 1,
		speed = { 22 * k, 58 * k }, spread = 70, drag = 2, acc = V3(0, -58, 0), rot = { 0, 360 }, rotSpeed = { -420, 420 } }, math.ceil(30 * amt))
	emit(att, { tex = KF.Hot, grid = 4, life = { 0.4, 1 }, size = ns({ { 0, 1.4 * k, 0.5 * k }, { 0.6, 0.9 * k, 0.35 * k }, { 1, 0 } }), color = cs({ { 0, W }, { 0.4, W }, { 1, rgb(255, 153, 51) } }),
		bright = 3, z = 3, speed = { 26 * k, 66 * k }, spread = 66, drag = 2, acc = V3(0, -46, 0), orient = Enum.ParticleOrientation.VelocityParallel }, math.ceil(20 * amt))
	emit(att, { tex = KF.RagD, grid = 4, oneShot = true, life = { 0.45, 0.9 }, size = ns({ { 0, 2 * k, 0.5 * k }, { 0.3, 6 * k, 1.5 * k }, { 1, 7.5 * k, 1.5 * k } }),
		bright = 3, z = 4, speed = { 30 * k, 66 * k }, spread = 60, drag = 2.2, acc = V3(0, -34, 0), orient = Enum.ParticleOrientation.VelocityParallel }, math.ceil(8 * amt))
	return true
end

-- 금빛 빛기둥(Sunfall 「Shaft」 그대로 — 위에서 내리쬐는 빛줄기 여러 개가 천천히 켜졌다 꺼짐) + 떠다니는 금빛 티끌
--   r: 퍼진 반지름 · tall: 높이 · life: 켜져 있는 초
function LX.shafts(ground: Vector3, r: number, tall: number, life: number, n: number?, color: Color3?)
	ZB, TINT = 0, nil
	n = n or 6
	local folder = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = CFrame.new(ground) })
	Kit.kill(folder, life + 0.3)
	local beams = {}
	for i = 1, n do
		local ang = (i / n) * math.pi * 2 + rng:NextNumber(-0.4, 0.4)
		local d = rng:NextNumber(0.2, 1) * r
		local p = ground + V3(math.cos(ang) * d, 0, math.sin(ang) * d)
		local a0 = Instance.new("Attachment")
		a0.Parent = folder -- 부모 먼저(부모 없을 때 WorldPosition 을 넣으면 부품 위치만큼 두 번 밀림)
		a0.WorldPosition = p + V3(rng:NextNumber(-1, 1), tall, rng:NextNumber(-1, 1))
		local a1 = Instance.new("Attachment")
		a1.Parent = folder
		a1.WorldPosition = p
		local b = Instance.new("Beam")
		b.Texture = if i % 2 == 0 then SF.Shaft1 else SF.Shaft2
		b.Attachment0, b.Attachment1 = a0, a1
		local w = rng:NextNumber(1.2, 3.2) * math.max(1, r / 6)
		b.Width0, b.Width1 = w * 0.55, w
		b.FaceCamera = true
		b.Color = CS(color or W) -- 원본은 흰빛에 가까운 금빛 — 밝은 곳에서도 보이게 색을 입힘
		b.LightEmission = 0
		b.LightInfluence = 0
		b.Brightness = 3
		b.TextureMode = Enum.TextureMode.Stretch
		b.Segments = 10 -- 1 이면 투명도가 양 끝 값(1)만 써서 안 보임
		b.Transparency = NS(1)
		b.Parent = folder
		table.insert(beams, { b = b, t0 = rng:NextNumber(0, 0.2) })
	end
	local fade = math.min(0.35, life * 0.3)
	Kit.run(life, function(_, t)
		for _, s in beams do
			local u = t - s.t0
			local vis = if u < 0 then 0 elseif u < fade then u / fade elseif u > life - fade - s.t0 then math.max(0, (life - s.t0 - u) / fade) else 1
			local a = 1 - vis
			-- 투명도 모양(위·아래 끝은 흐리게, 가운데가 진함)에 보이는 정도를 곱함
			s.b.Transparency = ns({ { 0, 1 }, { 0.12, 1 - (1 - 0.6) * vis }, { 0.36, 1 - (1 - 0.1) * vis }, { 0.92, 1 - (1 - 0.05) * vis }, { 1, 1 } }) -- 원본(0.8·0.32·0.14)보다 진하게: 원본은 어두운 맵용, 밝은 곳에선 안 보였음
			if a >= 1 then
				s.b.Enabled = false
			else
				s.b.Enabled = true
			end
		end
	end)
	local box = Kit.part({ Transparency = 1, Size = V3(r * 2, tall * 0.8, r * 2), CFrame = CFrame.new(ground + V3(0, tall * 0.4, 0)) })
	Kit.kill(box, life + 4.5)
	local e = emit(box :: any, { tex = SF.Flecks, grid = 4, life = { 1.6, 2.6 }, size = ns({ { 0, 0.15 }, { 0.2, 0.4, 0.12 }, { 0.85, 0.36, 0.09 }, { 1, 0 } }),
		transp = ns({ { 0, 1 }, { 0.12, 0 }, { 0.85, 0 }, { 1, 1 } }), bright = 4.5, z = 1, speed = { 0.5, 2 }, spread = 180, drag = 0.35, acc = V3(0, -0.75, 0), rot = { 0, 360 }, rotSpeed = { -160, 160 } }, 0)
	e.Rate = 60
	e.Enabled = true
	Kit.after(life * 0.8, function()
		e.Enabled = false
	end)
	return true
end

-- 몸에서 타오르는 불(Bonfire 「Fire·Licks·Embers」 그대로) — 불굴처럼 몸에 붙는 강화. 한 번 확 피었다가 꺼짐
function LX.flare(ground: Vector3, k: number, dur: number)
	ZB, TINT = 0, nil
	local att = holder(CFrame.new(ground + V3(0, 1.4 * k, 0)), dur + 1.8)
	local fire = emit(att, { tex = BF.Fire, grid = 4, oneShot = true, life = { 0.72, 0.98 }, size = ns({ { 0, 3.7 * k, 0.6 * k }, { 1, 3.85 * k, 0.6 * k } }), bright = 3, z = 0,
		speed = { 0.1, 2.2 }, rot = { -5, 5 }, orient = Enum.ParticleOrientation.FacingCameraWorldUp }, 3)
	local licks = emit(att, { tex = BF.Fire2, grid = 4, oneShot = true, life = { 0.45, 0.7 }, size = ns({ { 0, 2.3 * k, 0.37 * k }, { 1, 2.4 * k, 0.37 * k } }), bright = 3, z = 0.6,
		speed = { 0.1, 2.2 }, rot = { -12, 12 }, orient = Enum.ParticleOrientation.FacingCameraWorldUp }, 4)
	local emb = emit(att, { tex = BF.Embers, grid = 4, life = { 0.7, 1.6 }, size = ns({ { 0, 0.25 * k * 1.6, 0.1 * k }, { 0.6, 0.3 * k * 1.6, 0.15 * k }, { 1, 0 } }),
		color = cs({ { 0, W }, { 0.5, rgb(255, 204, 153) }, { 1, rgb(204, 76, 38) } }), transp = ns({ { 0, 0 }, { 0.75, 0 }, { 1, 1 } }), bright = 3, z = 1.5,
		speed = { 4, 9 }, spread = 26, drag = 0.5, acc = V3(1.2, 3.5, 0), orient = Enum.ParticleOrientation.VelocityParallel }, 12)
	for _, e in { fire, licks, emb } do
		e.Rate = if e == emb then 14 else 5
		e.Enabled = true
	end
	Kit.after(dur, function()
		for _, e in { fire, licks, emb } do
			e.Enabled = false
		end
	end)
	return att
end

-- 도적 칼금(ThousandCuts 「A」 한 줄 그대로: 0.125초 가는 칼금 다발 + 그림자 겹 + 튀는 불티 + 갈라지는 혀)
--   along: 칼이 지나가는 쪽(월드) → 화면 각도로 돌림. fin = 마무리(B 0.4초 + 갈라짐 더 + 맞는 자리 터짐)
local RCUT_BASE = 15 -- 그림 속 칼금 기울기(도, 반시계)
function LX.rcut(at: Vector3, along: Vector3, k: number, P, palName: string, o)
	o = o or {}
	-- 12-17 3차(사용자 「먼지 흩날리듯 나온다 · 전사랑 느낌 통일」): 가는 칼금 다발(ThousandCuts) 대신 전사와 같은 Crosscut 칼금을 도적 보라로.
	--   크기는 도적 몸에 맞게(원래 칼금 그림 크기와 같도록 k×0.6), 끝 터짐은 작게, 회색 번짐 없이. o.thin = 예전 가는 칼금(남겨 둠)
	if not o.thin then
		local cam = Workspace.CurrentCamera
		local chop = false
		if cam then
			local x = along:Dot(cam.CFrame.RightVector)
			local y = along:Dot(cam.CFrame.UpVector)
			chop = math.abs(y) > math.abs(x) * 1.6
		end
		return LX.cut(at, along, along, k * 0.6, P, palName, { big = o.fin, bk = 0.7, ba = 0.5, zb = o.zb, tint = o.tint, noHush = true, chop = chop, sparks = 3, tk = o.tk })
	end
	local set = SETS[palName]
	if not (set and set[306]) then
		return false
	end
	ZB = o.zb or 0
	TINT = o.tint
	local cam = Workspace.CurrentCamera
	local deg = 0
	if cam then
		local x = along:Dot(cam.CFrame.RightVector)
		local y = along:Dot(cam.CFrame.UpVector)
		deg = math.deg(math.atan2(y, x))
	end
	local rot = deg - RCUT_BASE + (o.roll or 0)
	local att = holder(CFrame.new(at), 1.6)
	local dark = P.dark or rgb(12, 0, 3)
	local A = tex(set, 306 + rng:NextInteger(0, 3))
	local S = 8 * k
	if not o.noHush then
		emit(att, { tex = GLOW, life = { 0.2 }, size = ns({ { 0, 7.5 * k }, { 1, 9 * k } }), color = CS(Kit.dark(dark, 0.3)), transp = ns({ { 0, 0.9 }, { 0.4, 0.5 }, { 0.85, 0.5 }, { 1, 1 } }), bright = 1, z = -5 }, 1)
	end
	emit(att, { tex = A, grid = 2, oneShot = true, life = { 0.125 }, size = NS(S), bright = 3, z = 1, rot = { rot, rot } }, 1)
	emit(att, { tex = A, grid = 2, oneShot = true, life = { 0.125 }, size = NS(S * 1.04), color = CS(dark), transp = ns({ { 0, 0.25 }, { 1, 0.4 } }), bright = 1, z = 0, rot = { rot, rot } }, 1)
	emit(att, { tex = tex(set, 315), grid = 4, life = { 0.16, 0.4 }, size = ns({ { 0, 0.65 * k * 1.5, 0.3 * k }, { 0.6, 0.45 * k * 1.5, 0.2 * k }, { 1, 0 } }),
		color = cs({ { 0, W }, { 0.35, W }, { 0.7, P.main }, { 1, P.deep } }), bright = 3, z = 3, speed = { 10 * k, 34 * k }, spread = 60, drag = 3, acc = V3(0, -30, 0),
		orient = Enum.ParticleOrientation.VelocityParallel }, 4)
	emit(att, { tex = tex(set, 317), grid = 4, oneShot = true, life = { 0.28, 0.46 }, size = ns({ { 0, 1.5 * k, 0.25 * k }, { 0.25, 4 * k, 1.25 * k }, { 1, 5 * k, 1.25 * k } }),
		bright = 3, z = 3, speed = { 28 * k, 56 * k }, spread = 102, drag = 5.2, orient = Enum.ParticleOrientation.VelocityParallel }, if o.fin then 6 else 2)
	if not o.fin then -- 평타·짧은 칼질: 0.125초 칼금만으론 눈에 잘 안 남아서 남는 칼금(B)을 조금 작게 이어 붙임
		emit(att, { tex = tex(set, 310), grid = 2, oneShot = true, life = { 0.3 }, size = NS(S * 0.9), bright = 3, z = 1, rot = { rot, rot }, delay = 0.06 }, 1)
		emit(att, { tex = tex(set, 310), grid = 2, oneShot = true, life = { 0.3 }, size = NS(S * 0.94), color = CS(dark), transp = ns({ { 0, 0.3 }, { 1, 0.5 } }), bright = 1, z = 0, rot = { rot, rot }, delay = 0.06 }, 1)
	end
	if o.fin then
		emit(att, { tex = tex(set, 310), grid = 2, oneShot = true, life = { 0.4 }, size = NS(S), bright = 3, z = 1, rot = { rot, rot }, delay = 0.1 }, 1)
		emit(att, { tex = tex(set, 310), grid = 2, oneShot = true, life = { 0.4 }, size = NS(S * 1.04), color = CS(dark), transp = ns({ { 0, 0.25 }, { 1, 0.4 } }), bright = 1, z = 0, rot = { rot, rot }, delay = 0.1 }, 1)
		emit(att, { tex = tex(set, 316), grid = 4, oneShot = true, life = { 0.36, 0.62 }, size = ns({ { 0, 1.5 * k, 0.25 * k }, { 0.25, 4 * k, 1.25 * k }, { 1, 5.5 * k, 1.25 * k } }),
			bright = 3, z = 4, speed = { 28 * k, 60 * k }, spread = 102, drag = 5, acc = V3(0, -12, 0), orient = Enum.ParticleOrientation.VelocityParallel, delay = 0.1 }, 5)
		emit(att, { tex = GLOW, life = { 0.5 }, size = ns({ { 0, 11 * k }, { 0.25, 18 * k }, { 1, 20 * k } }), color = cs({ { 0, P.main }, { 1, P.deep } }),
			transp = ns({ { 0, 0.62 }, { 0.25, 0.78 }, { 1, 1 } }), le = 1, bright = if o.tint then 0.6 else 1.1, z = -8, delay = 0.1 }, 1)
		if set[94] then
			hitBurst(att, k * (if o.tint then 0.6 else 0.75), set, P, 0.1, if o.tint then 0.45 else 0.6, o.tk) -- 2차: 도적 몸 크기에 맞게 조금 작게
		end
	end
	return true
end

-- 먹물 그림자(Inkstep 그대로 — 원래 보라 263°라 원본 그림): "splash" = 터지는 먹 + 바닥에 번진 먹 · "tear" = 몸에서 찢겨 나가는 먹 조각
local INK = { B1 = rid(108403666932701), B2 = rid(81734093697553), Drop = rid(122565874581491), Mist = rid(137668058761926), Rag = rid(121271625254279),
	Slit = rid(92219693161354), Splat = rid(90649864170445), Tear = rid(107647289577275) }
for _, id in INK do
	table.insert(EXTRA, id)
end
function LX.ink(at: Vector3, k: number, mode: string, o)
	o = o or {}
	ZB = o.zb or 0
	TINT = o.tint
	local att = holder(CFrame.new(at), 2.2)
	local amt = o.amt or 1
	emit(att, { tex = GLOW, life = { 0.2 }, size = ns({ { 0, 7.5 * k }, { 1, 9.5 * k } }), color = CS(rgb(3, 1, 7)), transp = ns({ { 0, 1 }, { 0.5, 0.45 }, { 0.9, 0.5 }, { 1, 1 } }), bright = 1, z = -1 }, 1)
	if mode == "splash" then
		emit(att, { tex = INK.B1, grid = 2, oneShot = true, life = { 0.15 }, size = NS(11 * k), bright = 3, z = 3 }, 1)
		emit(att, { tex = INK.B2, grid = 2, oneShot = true, life = { 0.4 }, size = NS(11 * k), bright = 3, z = 3, delay = 0.15 }, 1)
		emit(att, { tex = INK.Drop, grid = 4, life = { 0.35, 0.7 }, size = ns({ { 0, 0.8 * k, 0.45 * k }, { 0.7, 0.6 * k, 0.3 * k }, { 1, 0 } }), bright = 3, z = 1,
			speed = { 14 * k, 34 * k }, spread = 62, drag = 1.2, acc = V3(0, -62, 0), orient = Enum.ParticleOrientation.VelocityParallel }, math.ceil(14 * amt))
		emit(att, { tex = INK.Mist, grid = 4, oneShot = true, life = { 0.5, 0.85 }, size = ns({ { 0, 1.75 * k, 0.5 * k }, { 0.4, 3 * k, 0.75 * k }, { 1, 3.75 * k, 0.75 * k } }),
			transp = ns({ { 0, 0.35 }, { 0.6, 0.6 }, { 1, 1 } }), bright = 3, z = -3, speed = { 2 * k, 7 * k }, spread = 180, drag = 2, rot = { 0, 360 }, rotSpeed = { -40, 40 } }, math.ceil(6 * amt))
		local g = o.ground or Kit.ground(at + V3(0, 1, 0))
		if g then
			local fa = holder(CFrame.new(g + V3(0, 0.08, 0)), 2.2)
			emit(fa, { tex = INK.Splat, grid = 2, oneShot = true, life = { 0.95 }, size = ns({ { 0, 4 * k }, { 0.15, 5 * k }, { 1, 5 * k } }), bright = 3, z = 0.1, speed = { 0.01, 0.01 },
				rot = { 0, 360 }, orient = Enum.ParticleOrientation.VelocityPerpendicular }, 1)
			emit(fa, { tex = GLOW, life = { 0.4 }, size = ns({ { 0, 7 * k }, { 0.3, 13 * k }, { 1, 14 * k } }), color = cs({ { 0, rgb(132, 51, 255) }, { 1, rgb(40, 7, 140) } }),
				transp = ns({ { 0, 0.6 }, { 0.3, 0.76 }, { 1, 1 } }), le = 1, bright = 1.1, z = 0.05, speed = { 0.01, 0.01 }, orient = Enum.ParticleOrientation.VelocityPerpendicular }, 1)
		end
	else -- tear
		emit(att, { tex = INK.Tear, grid = 2, oneShot = true, life = { 0.34 }, size = NS(6.5 * k), bright = 3, z = 2, rot = { 0, 360 } }, 1)
		emit(att, { tex = INK.Slit, grid = 2, oneShot = true, life = { 0.46 }, size = NS(9.5 * k), bright = 3, z = 6, rot = { -20, 20 }, delay = 0.04 }, 1)
		emit(att, { tex = INK.Rag, grid = 4, life = { 0.3, 0.6 }, size = ns({ { 0, 1.25 * k, 0.5 * k }, { 0.3, 2.3 * k, 0.75 * k }, { 1, 0.25 * k } }), bright = 3, z = 2,
			speed = { 22 * k, 44 * k }, spread = 58, drag = 3.5, acc = V3(0, -30, 0), orient = Enum.ParticleOrientation.VelocityParallel }, math.ceil(10 * amt))
		emit(att, { tex = INK.Drop, grid = 4, life = { 0.3, 0.6 }, size = ns({ { 0, 0.55 * k, 0.25 * k }, { 0.7, 0.4 * k, 0.15 * k }, { 1, 0 } }), bright = 3, z = 3,
			speed = { 12 * k, 30 * k }, spread = 80, drag = 1.6, acc = V3(0, -48, 0), orient = Enum.ParticleOrientation.VelocityParallel }, math.ceil(10 * amt))
		emit(att, { tex = INK.Mist, grid = 4, oneShot = true, life = { 0.5, 0.85 }, size = ns({ { 0, 1.75 * k, 0.5 * k }, { 0.4, 3 * k, 0.75 * k }, { 1, 3.75 * k, 0.75 * k } }),
			transp = ns({ { 0, 0.35 }, { 0.6, 0.6 }, { 1, 1 } }), bright = 3, z = -3, speed = { 2 * k, 7 * k }, spread = 180, drag = 2, rot = { 0, 360 }, rotSpeed = { -40, 40 } }, math.ceil(4 * amt))
	end
	return true
end

return LX
