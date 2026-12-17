-- LX 팩 부품으로 짠 층 (12-17, 사용자 「참격만 따오고 색 바꾸고, 부분부분 따와서 모든 직업에」)
--   그림: LX Combat VFX 의 그림을 직업 색으로 「색상만 돌려」 우리 그림으로 올린 것(밝기·투명도·모양은 원본과 1픽셀도 안 다름)
--         만드는 법·번호는 docs/VFX_GUIDE.md 「LX 부품 목록」·「LX 그림 색 돌리기」
--   값(크기·수명·속도·끌림·중력·겹 순서)은 LX 원본 Crosscut 그대로 — 크기만 k 배
local ContentProvider = game:GetService("ContentProvider")
local Workspace = game:GetService("Workspace")

local Kit = require(script.Parent.VfxKit)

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
	e.Color = o.color or CS(Color3.new(1, 1, 1))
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
	local life = 1.4
	local att = holder(CFrame.new(at), life)
	local dark = P.dark or rgb(15, 4, 0)
	local hot, main, deep = P.hot, P.main, P.deep
	local S = 13 * k

	-- 뒤를 살짝 어둡게(Hush) → 칼금이 어떤 배경에서도 튐
	emit(att, { tex = GLOW, life = { 0.17 }, size = ns({ { 0, 12 * k }, { 1, 15 * k } }), color = CS(Kit.dark(dark, 0.3)),
		transp = ns({ { 0, 0.85 }, { 0.4, 0.5 }, { 0.85, 0.5 }, { 1, 1 } }), bright = 1, z = -4 }, 1)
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
		if big then 9 else 5)

	if not big then
		-- 평타 1·2타: 맞는 자리 본색 별 하나(작게)만 — 화려한 건 막타·정수 스킬에(사용자 12-13 「직업은 전사 수준, 화려함은 정수 스킬에」)
		emit(att, { tex = tex(set, 94), grid = 2, oneShot = true, life = { 0.13 }, size = NS(S * 0.75), bright = 3, z = 4, delay = 0.08 }, 1)
	end
	if big then
		-- 맞는 순간 흰 별(Flash 0.085초) + 본색 별 앞뒤(RF1·RB1 0.13초)
		emit(att, { tex = WHITE_STAR, grid = 2, oneShot = true, life = { 0.085 }, size = NS(S), bright = 3, z = 6, delay = 0.1 }, 1)
		emit(att, { tex = tex(set, 94), grid = 2, oneShot = true, life = { 0.13 }, size = NS(S), bright = 3, z = 4, delay = 0.1 }, 1)
		emit(att, { tex = tex(set, 92), grid = 2, oneShot = true, life = { 0.13 }, size = NS(S), bright = 3, z = 0, delay = 0.1 }, 1)
		emit(att, { tex = tex(set, 95), grid = 2, oneShot = true, life = { 0.36 }, size = ns({ { 0, S }, { 1, S * 1.06 } }), bright = 3, z = 4, delay = 0.23 }, 1)
		-- 큰 번짐(Blaze)
		emit(att, { tex = GLOW, life = { 0.22 }, size = ns({ { 0, 6 * k }, { 0.3, 13 * k }, { 1, 10 * k } }), color = cs({ { 0, hot }, { 0.3, main }, { 1, deep } }),
			transp = ns({ { 0, 0.5 }, { 0.35, 0.7 }, { 1, 1 } }), le = 1, bright = 2, z = -3, delay = 0.1 }, 1)
		-- 불꽃 혀(TongH·TongD) — 빠르게 튀어 나가다 확 멈춤
		emit(att, { tex = tex(set, 99), grid = 4, oneShot = true, life = { 0.3, 0.5 }, size = ns({ { 0, 2 * k, 0.25 * k }, { 0.25, 5 * k, 1.25 * k }, { 1, 6 * k, 1.25 * k } }),
			bright = 3, z = 2, speed = { 34 * sc, 62 * sc }, spread = 102, drag = 5.5, orient = Enum.ParticleOrientation.VelocityParallel, delay = 0.1 }, if big then 7 else 4)
		emit(att, { tex = tex(set, 98), grid = 4, oneShot = true, life = { 0.42, 0.72 }, size = ns({ { 0, 2 * k, 0.25 * k }, { 0.25, 5.5 * k, 1.25 * k }, { 1, 7 * k, 1.25 * k } }),
			bright = 3, z = 3, speed = { 38 * sc, 70 * sc }, spread = 102, drag = 5.2, acc = V3(0, -12, 0), orient = Enum.ParticleOrientation.VelocityParallel, delay = 0.1 }, if big then 6 else 3)
		-- 굴러 떨어지는 부스러기(ScrD)
		emit(att, { tex = tex(set, 96), grid = 4, life = { 0.6, 1.2 }, size = ns({ { 0, 2.3 * k, 1.4 * k }, { 0.6, 1.8 * k, 1.1 * k }, { 1, 0 } }),
			bright = 4, z = 3, speed = { 8 * sc, 34 * sc }, spread = 102, drag = 2.6, acc = V3(0, -18, 0), rot = { 0, 360 }, rotSpeed = { -110, 110 }, delay = 0.1 },
			if big then 8 else 4)
	end
	return true
end

return LX
