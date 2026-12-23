-- 직업 스킬 연출 (12-11 4단계) — 서버 cast 이벤트 { id, who, pos, dir, … } 하나로 「동작 + 전용 이펙트 + 소리 + 흔들림」을 낸다
--   동작은 쓴 사람 화면에서만 튼다(다른 사람에겐 로블록스가 복제). 이펙트는 모두에게, 동작의 타격 시점(Anims.skill[id].at)에 맞춰 낸다
--   서버도 같은 시점에 피해를 준다(Skills.luau 의 task.delay) → 칼·방패가 닿는 순간 숫자가 뜬다
--   직업을 하나씩 채운다: 전사(12-11) → 도적 → 궁수 → 마법사
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Anims = require(ReplicatedStorage.Shared.Config.Anims)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local VfxAssets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local AnimPlay = require(script.Parent.AnimPlay)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local ScreenFx = require(script.Parent.ScreenFx)
local Sfx = require(script.Parent.Sfx)
local Vfx = require(script.Parent.Vfx)
local Layers = require(script.Parent.VfxLayers) -- 12-12: 모든 기술은 이 층 재료로(일관성)
local LX = require(script.Parent.VfxLX) -- 12-17 LX 팩 부품(사용자 「3안(우리 것 + LX) 풍성 — 이 느낌으로 통일」)
local SkillFxLX = require(script.Parent.SkillFxLX) -- 12-17 밤 스킬 새 이펙트(LX 무브 통째) — 12-18 비전 광선·연쇄 번개만 남음
local Detail = require(script.Parent.VfxDetail) -- 12-18 디테일 층
local Skin = require(script.Parent.VfxSkin) -- 12-18 질감 층(메시 한 겹 금지: 심지·몸·결 껍질 + 표면 입자)
local St = require(script.Parent.VfxStreak) -- 12-18 겹 빛줄기(입자 한 장 빛줄기·불티 → 줄기마다 빔 세 겹 + 꼬리 가루)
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
-- 12-18 저녁 사용자 플레이 영상: 내가 쓴 넓은 기술(서리 고리 등)은 카메라가 그 안에 서 있어 결정·안개가 화면을 통째로 덮었다 →
--   내 기술일 때 카메라 바로 둘레(수평 rad 칸 안)에 생기는 큰 조각·안개는 건너뜀(다른 사람 눈엔 그대로)
local function nearCam(p: Vector3, rad: number): boolean
	local c = workspace.CurrentCamera
	if not c then
		return false
	end
	local d = p - c.CFrame.Position
	return Vector3.new(d.X, 0, d.Z).Magnitude < rad and math.abs(d.Y) < rad * 1.6
end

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
	LX.slam(g0, 0.4, { amt = 0.6 }) -- 12-17 박차는 자리 가시 폭발·불티(LX)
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
		Vfx.slash(b - dir * 2.5, dir, 10, true, P.main, "l2r", true, P, nil, { k = 1.15 })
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
		LX.impact(g, 0.55, { amt = 0.7 }) -- 12-17 발밑에서 솟는 빛 가시·찢긴 불꽃(LX Kingsfall)
		Skin.field("ember", g, r * 0.55, P, 1.0, { mine = mine }) -- 12-18 바닥 장(함성이 땅을 타고 펼쳐짐)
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
		Layers.distort(hitAt, P, if Detail.on() then 6 else 9, 0.26, if Detail.on() then 0.6 else nil) -- 디테일 층: 주황 공이 아니라 옅은 막만
		local perp = CFrame.lookAt(hitAt, hitAt + dir) * CFrame.Angles(math.rad(-90), 0, 0)
		-- 12-16: 캐릭터를 덮던 큰 주황 공(core 번쩍) → 작게, 대신 방패 앞으로 뻗는 충격(불티 줄기·앞으로 밀리는 흙먼지)
		local det = Detail.on()
		Layers.core(hitAt - V3(0, 1.2, 0), P, 0.45, mine, { detail = false, stop = 0.08, h = 1.2, ground = false, flare = if det then 0.22 else 0.35, light = if det then 0.22 else 0.4 })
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
		LX.burst(hitAt, if det then 0.4 else 0.55, P, "ember", { amt = if det then 0.45 else 0.8, zb = 2 }) -- 12-17 맞는 자리 별·불꽃 혀·부스러기(LX)
		Sfx.layer("metal", hitAt, { mine = mine }) -- 방패가 닿는 쇳소리
		if det then -- 12-18 디테일 층: 큰 고리 두 장 대신 가는 고리 + 앞으로 쏟아지는 바늘 · 반짝 · 달궈진 조각 · 금가루
			Detail.hit(hitAt, dir, P, 3, { mine = mine, normal = -dir, chips = 6, hot = 0.7, spread = 48 })
		else
			Kit.plane("ig_ring", perp, 9, P.hot, { life = 0.24, from = 0.15, grow = 1, fadeOut = 0.14, bright = 3, double = true })
			Kit.plane("ig_ring", perp * CFrame.new(0, 0.6, 0), 7, P.main, { life = 0.38, from = 0.2, grow = 1, fadeOut = 0.24, bright = 2.4, double = true, t0 = 0.15 })
		end
		Layers.sparks(hitAt, P, if det then 8 else 16, 32, { spread = { 60, 60 } })
		local g = Kit.ground(tp + V3(0, 1, 0))
		if g then
			Layers.crack(g, P, 6, nil, { grow = 0.14, life = 0.7, bright = 3.2, scarLife = 2 })
			Layers.dustPuff(g, P, 3, 2)
			Sfx.layer("crack", g, { vol = 0.6, mine = mine })
			if det then
				Detail.ground(g, dir, P, 1, { mine = mine, chips = 4 })
			end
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
			Vfx.slash(p, d, 8, false, P.main, style, false, P, nil, { skip = i % 2 == 1, k = 0.9 }) -- 12-17 LX 참격은 두 번에 한 번만(너무 빽빽하지 않게)
			Vfx.slash(p, -d, 8, false, P.main, style, false, P, nil, { skip = true })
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
			LX.burst(tp, 0.38, P, "ember", { light = true, zb = 2 }) -- 12-17 걸리는 순간 별·불티(LX)
			Detail.hit(tp, nil, P, 1, { mine = mine, chips = 2, hot = 1, chipSize = 0.6 }) -- 12-18 디테일 층: 사슬이 걸리는 순간 불티·달궈진 쇳조각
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
			local f = base.Position + base.LookVector * (if Skin.on() then 1.45 else 2.7) + V3(0, if Skin.on() then 0.35 else 0.2, 0) -- 12-18 사용자 「좀 더 붙어 있게 — 방패 하나가 띵 있는 것처럼」
			return CFrame.lookAt(f, f + base.LookVector) * CFrame.Angles(math.rad(-90), 0, 0)
		end
		local life = dur - at("W_Block")
		if Skin.on() then -- 12-18 사용자 「단면적으로 장난감마냥 띡 나오는 효과는 별로」: 육각 판 한 장 → 앞으로 볼록한 3D 막(블렌더) 여러 겹
			Skin.barrier(frontCF, P, 5.6, life, mine)
			-- 12-18 사용자 「몸 앞 막하고 앞의 금색 링이 따로 논다」: 막보다 큰 9.5칸 고리(예전 판 한 장용)를 뺌 — 「띵」은 막 자체가 울림(Skin.barrier)
			LX.burst(frontCF().Position, 0.3, P, "ember", { light = true, zb = 1 })
			Detail.hit(frontCF().Position, nil, P, 1, { mine = mine, s = 0.8 })
			Sfx.layer("metal", e.pos, { vol = 0.5, pitch = 0.8, mine = mine })
			Sfx.layer("rise", e.pos, { vol = 0.8, mine = mine })
			return
		end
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
		LX.burst(frontCF().Position, 0.42, P, "ember", { light = true, zb = 1 }) -- 12-17 방패 세우는 순간 별·불티(LX)
		Detail.hit(frontCF().Position, nil, P, 1, { mine = mine }) -- 12-18 디테일 층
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
		LX.slam(g, 1.0 * power, { amt = if full then 1 else 0.5 }) -- 12-17 내리친 자리 가시 폭발·불티·바닥 빛(LX Faultline)
		Layers.crack(g, P, 15 * power, math.deg(math.atan2(-dir.X, -dir.Z)), { hotLayer = true, life = 1.25, scarLife = 3.2 })
		Layers.shock(g, P, 15 * power)
		Skin.field("ember", g, 5.5 * power, P, 1.4, { mine = mine }) -- 12-18 바닥 장(달군 땅·불씨)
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
					if center and (i == 2 or i == 4 or i == 6) or (not center and full and i == count) then -- 12-17 갈래를 따라 솟는 불기둥(LX Faultline Jet)
						LX.jet(pt, (if center then 1.5 else 1.1) * power)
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
		Layers.core(g, P, 0.5, mine, { detail = false, stop = 0, h = 5, ground = false, flare = 0.4, light = 0.45 }) -- 번쩍은 치켜든 칼끝 높이(작게)
		Kit.emit(g + V3(0, 0.4, 0), { -- 몸에서 올라오는 금빛 기운
			tex = "glow", n = 26, box = V3(2.6, 0.4, 2.6), life = { 0.5, 0.9 }, size = { 0.5, 0.3, 0 }, color = { P.hot, P.main }, bright = 2.6, le = 1,
			speed = { 8, 16 }, spread = 10, dir = "Top", drag = 1.5,
		})
		Layers.shock(g, P, r)
		-- 솟는 빛줄기 둘(크기 다르게) — 예전 「buff」 빛기둥(네모 기둥)은 싸 보여서 뺌
		Kit.board("ig_streak", g + V3(0, 3.4, 0), 8, P.main, { life = 0.5, from = 0.6, grow = 1.25, fadeOut = 0.32, bright = 3 })
		Kit.board("ig_streak", g + V3(0, 2.6, 0), 5.5, P.hot, { life = 0.35, from = 0.7, grow = 1.2, fadeOut = 0.22, bright = 3, rot = 8 })
		Layers.embers(g, P, V3(r * 1.4, 0.3, r * 1.4), { delay = 0.1, dur = 0.8, rate = 30 })
		LX.shafts(g, r * 0.55, 16, 1.4, 7, P.main) -- 12-17 위에서 내리쬐는 금빛 빛기둥·티끌(LX Sunfall)
		Skin.field("rally", g, r * 0.6, P, 1.8, { mine = mine }) -- 12-18 바닥 장(금빛 진·떠오르는 가루)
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
		Skin.field("crimson", g, 3.4, P, 1.3, { mine = mine }) -- 12-18 바닥 장
		Layers.crack(g, P, 7, nil, { grow = 0.16, life = 0.8, bright = 3.2, scarLife = 2.2 })
		Kit.board("ig_streak", g + V3(0, 3, 0), 7, P.main, { life = 0.45, from = 0.6, grow = 1.25, fadeOut = 0.3, bright = 3 })
		Layers.embers(g, P, V3(5, 0.3, 5), { delay = 0.1, dur = 0.6, rate = 24 })
		LX.slam(g, 0.55, { amt = 0.6 }) -- 12-17 터지는 순간 가시 폭발(LX)
		local fl = LX.flare(g, 1, 1.2) -- 몸을 휘감고 확 타오르는 불(LX Bonfire)
		if fl and root and root.Parent then -- 몸을 따라다니게
			local holder = fl.Parent :: BasePart
			Kit.run(2.6, function()
				if holder.Parent and root.Parent then
					holder.CFrame = CFrame.new(root.Position + V3(0, -1.3, 0))
				end
			end)
		end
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
		LX.ink(g0 + V3(0, 1.4, 0), 0.4, "tear", { amt = 0.7, tint = P.hot }) -- 12-17 사라지는 자리 먹 조각(LX Inkstep) — 2차: 도적 몸 크기에 맞게 0.7배·본색으로 물들임
		LX.ink(gd + V3(0, 1.4, 0), 0.36, "tear", { amt = 0.6, tint = P.hot })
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
		Detail.hit(hit, down, P, 2, { mine = mine, s = 0.85, spread = 60 }) -- 12-18 디테일 층(도적은 조금 작게)
		LX.rcut(hit + V3(0, 0.8, 0), down, 0.55, P, "shadow", { fin = true, zb = 1.5, tint = P.hot }) -- 12-17 내리꽂는 칼금 다발 + 터짐(LX)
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

-- 표창 투척: 손을 뿌리는 순간 작은 번쩍 + 진짜 표창 세 개가 돌며 날아감(모양은 여기, 판정은 서버의 보이지 않는 투사체)
H.R_Shuriken = function(e, mine, _, root)
	local P = Layers.PAL.shadow
	local dir = flatDir(e)
	if mine then
		AnimPlay.skill("R_Shuriken")
	end
	Kit.after(at("R_Shuriken"), function()
		local rp = if root and root.Parent then root.Position else e.pos
		local from = rp + dir * 1.4 - dir:Cross(Vector3.yAxis).Unit * 0.5 + V3(0, 0.4, 0) -- 12-16 v5: 왼손으로 뿌림(몸 앞 조금 왼쪽)
		Kit.board("flare", from, 2.2, P.main, { life = 0.06, fadeOut = 0.05, bright = 2.6, double = true })
		Kit.board("burst_star", from, 2.4, P.main, { life = 0.12, flip = true, bright = 2.4, double = true })
		-- 12-16: 진짜 표창 세 개(블렌더 모델, Vfx.shuriken) — 서버 투사체(속도 60·사거리 15·±15°)와 같은 값. 예전 칼금 줄은 뺌
		for _, deg in { -15, 0, 15 } do
			local d = CFrame.Angles(0, math.rad(deg), 0):VectorToWorldSpace(dir)
			Vfx.shuriken(from, d, 60, 15, P)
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
		LX.ink(g + V3(0, 1.2, 0), 0.6, "splash", { ground = g, tint = P.hot }) -- 12-17 터지는 먹 + 바닥에 번진 먹(LX Inkstep)
		Skin.field("shadow", g, r, P, hold, { mine = mine, k = 0.8 }) -- 12-18 바닥 장(연막이 깔린 자리)
		Kit.emit(g + V3(0, 1.4, 0), { -- 깔린 연기(구름) — 크고 옅게, 천천히 돈다
			tex = "ig_dust", rate = 12, dur = hold - 0.6, box = V3(r * 1.6, 2.2, r * 1.6), life = { 1.2, 1.9 }, size = { 5, 9 }, color = P.dust:Lerp(P.dark, 0.35),
			li = 0.25, bright = 1, transp = { 0.3, 0.42, 1 }, speed = { 0.3, 1 }, spread = 180, drag = 1, acc = V3(0, 0.4, 0), rotSpeed = { -15, 15 }, fps = 10, z = -0.5,
		})
		if St.on() then -- 그림자 조각이 피어오름(겹 빛줄기)
			St.stream(9, hold - 0.5, function()
				return St.box(g + V3(0, 0.6, 0), V3(r * 1.4, 0.4, r * 1.4)), St.cone(V3(0, 1, 0), 15) * St.rand(1, 3)
			end, { P = P, w = 0.1, len = 0.7, life = { 0.8, 1.2 }, acc = V3(0, 3, 0), drag = 0.6, dots = 6 })
		else
			Kit.emit(g + V3(0, 0.6, 0), { -- 그림자 조각이 피어오름
				tex = "spark", rate = 10, dur = hold - 0.5, box = V3(r * 1.4, 0.4, r * 1.4), life = { 0.8, 1.3 }, size = { 0.3, 0.2, 0 }, color = { P.main, P.deep },
				bright = 1.8, le = 0.7, speed = { 1, 3 }, spread = 15, acc = V3(0, 3, 0), drag = 0.6, orient = "VelocityParallel",
			})
		end
		Kit.floor("glow", g, r * 2, P.deep, { life = hold, from = 0.9, grow = 1, fadeIn = 0.2, fadeOut = 0.8, bright = 0.8, z = 1 })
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
		LX.ink(c, 0.42, "tear", { zb = 1, tint = P.hot }) -- 12-17 몸에서 찢겨 흩어지는 먹 조각(LX Inkstep)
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
		LX.rcut(knee + V3(0, 0.3, 0), -right, 0.45, P, "shadow", { zb = 1.5, tint = P.hot, noHush = true }) -- 12-17 무릎을 긋는 칼금 다발(LX)
		LX.ink(knee, 0.34, "splash", { ground = g, amt = 0.6, tint = P.hot })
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
		Detail.hit(knee, nil, P, 1, { mine = mine, s = 0.85 }) -- 12-18 디테일 층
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
	-- 12-17 5차(사용자 「검기 슥 그어지는 효과가 상대한테 나와야지 왜 내 캐릭터한테 나오냐 — 앞으로」):
	--   칼금·불티는 5m 안의 상대 몸에(여럿이면 돌아가며), 상대가 없으면 몸 앞 3칸 부채꼴에. 잔상만 내 둘레
	local function fwdOf()
		local f = if root and root.Parent then root.CFrame.LookVector * V3(1, 0, 1) else V3(0, 0, -1)
		return if f.Magnitude > 0.01 then f.Unit else V3(0, 0, -1)
	end
	local function foes(c: Vector3)
		local list = {}
		local mf = workspace:FindFirstChild("Monsters")
		if mf then
			for _, m in mf:GetChildren() do
				local hr = m:IsA("Model") and m:FindFirstChild("HumanoidRootPart")
				local hum = m:IsA("Model") and m:FindFirstChildOfClass("Humanoid")
				if hr and hr:IsA("BasePart") and hum and hum.Health > 0 and (hr.Position - c).Magnitude <= 6.5 then
					table.insert(list, hr)
				end
			end
		end
		return list
	end
	local function hitSpot(c: Vector3, i: number): Vector3
		local fl = foes(c)
		if #fl > 0 then
			local hr = fl[(i % #fl) + 1]
			local toMe = (c - hr.Position) * V3(1, 0, 1)
			toMe = if toMe.Magnitude > 0.01 then toMe.Unit else V3(0, 0, 1)
			return hr.Position + toMe * 0.6 + V3(0, qrng:NextNumber(-0.2, 0.5), 0) -- 상대 몸 앞면(내 쪽)
		end
		local f = fwdOf()
		local side = f:Cross(Vector3.yAxis)
		return c + f * 3 + side * qrng:NextNumber(-1.6, 1.6) + V3(0, qrng:NextNumber(-0.2, 0.5), 0)
	end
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
			local hs = hitSpot(c, i)
			Vfx.cut(hs, along, 6.5, P, { life = 0.22 })
			LX.rcut(hs + V3(0, 0.2, 0), along, 0.36, P, "shadow", { zb = 1.5, tint = P.hot, noHush = true }) -- 칼질마다 LX 칼금(상대 몸에)
			if Detail.on() then -- 12-18 디테일 층: 칼질마다 칼금 끝으로 튀는 바늘 조금
				Detail.needles(hs + V3(0, 0.2, 0), along, P, 4, { speed = 50, k = 0.55, spread = 20, drag = 8 })
				Detail.glints(hs, P, 1, 0.8, { size = 0.55, dur = 0.06 })
			end
			Layers.sparks(hs, P, 5, 22, { spread = { 70, 70 }, life = { 0.12, 0.28 } })
			Sfx.layer("swing", c, { vol = 0.7, pitch = 1.15 + (i % 3) * 0.05, mine = mine, gap = 0.08 })
		end)
	end
	Kit.after(first + step * 5 + 0.02, function()
		local p = if root and root.Parent then root.Position else e.pos
		local g = Kit.ground(p + V3(0, 1, 0)) or (p + FEET)
		local fs = hitSpot(p, 0)
		Vfx.lateCuts(fs, 3, 5, P, { delay = 0.02, step = 0.04, mine = mine }) -- 5차: 마지막 갈라지는 칼금도 상대 몸에
		LX.rcut(fs + V3(0, 0.2, 0), V3(1, -0.8, 0), 0.55, P, "shadow", { fin = true, zb = 1.5, tint = P.hot }) -- 마지막 절정(LX) — 상대 몸에(없으면 몸 앞 3칸)
		Detail.hit(fs + V3(0, 0.2, 0), nil, P, 2, { mine = mine, s = 0.9 }) -- 12-18 디테일 층: 마지막 절정
		Layers.crack(Kit.ground(fs + V3(0, 1, 0)) or g, P, 4.5, nil, { grow = 0.12, life = 0.6, bright = 2.6, scarLife = 1.8 }) -- 마지막 내리그음이 바닥을 긁은 자국(상대 발밑)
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
				LX.ink(p, 0.36, "tear", { amt = 0.6, tint = P.hot }) -- 12-17 분신이 먹에서 빚어짐(LX)
				local g = Kit.ground(p + V3(0, 1, 0)) or (p + FEET)
				for k = 0, 3 do
					Kit.after(k * 0.5, function()
						Kit.floor("ig_ring", g, 6, if k == 3 then P.hot else P.main, { life = 0.45, from = 1.2, grow = 0.25, fadeIn = 0.05, fadeOut = 0.15, bright = 2 + k * 0.3, z = 5 })
					end)
				end
				Kit.floor("glow", g, 5, P.deep, { life = 2, from = 0.8, grow = 1.1, fadeIn = 0.2, fadeOut = 0.2, bright = 1, z = 1 })
				Skin.field("shadow", g, 2.4, P, 2, { mine = mine, k = 0.5 }) -- 12-18 바닥 장(분신이 선 자리)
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
	LX.ink(g + V3(0, 1.3, 0), 0.5, "splash", { ground = g, tint = P.hot }) -- 12-17 터지는 먹(LX)
	LX.burst(g + V3(0, 1.4, 0), 0.36, P, "shadow", { amt = 0.7, zb = 1.5, tint = P.hot })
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
		LX.rcut(hit + V3(0, 0.6, 0), -right - V3(0, 0.75, 0), 0.55, P, "blood", { fin = true, zb = 1.5, tint = P.hot }) -- 12-17 깊게 찌른 자리 칼금 다발 + 핏빛 터짐(LX 원본 빨강)
		Detail.hit(hit + V3(0, 0.6, 0), nil, Layers.PAL.blood, 1, { mine = mine, s = 0.8, ring = false }) -- 12-18 디테일 층: 급소에서 튀는 핏빛 바늘·불티 조금
		Kit.board("ig_streak", hit + dir * 1.5, 5, P.main, { life = 0.25, from = 0.6, grow = 1.2, fadeOut = 0.18, bright = 2.4, rot = 90 })
		local g = Kit.ground(hit + V3(0, 1, 0)) or (hit + FEET)
		Layers.shock(g, P, 5)
		Layers.embers(g, P, V3(3, 0.3, 3), { delay = 0.1, dur = 0.5, rate = 20 })
		Sfx.layer("swing", hit, { pitch = 0.95, vol = 1.1, mine = mine })
		shake(mine, hit, 0.3)
	end)
end

---------------------------------------------------------------- 받기
---------------------------------------------------------------- 궁수 (12-16 v1, tools/anim/archer_skills.py)
-- 전사 짜임(VfxLayers) 그대로 + 바람 연두(wind). 화살은 서버 「arrow」 이벤트 → Vfx.arrow(블렌더 화살 모델, pal 로 색)
--   공통: 당기는 동안 시위에 화살(Vfx.nock) → 놓는 순간 활 앞 바람 「펑」(Vfx.bowRelease) → 날아가는 화살은 서버가 그 순간 쏨

local function bowPoint(ch: Model?, fallback: Vector3): Vector3
	return (ch and WeaponMarks.pos(ch, "Rest")) or fallback
end

-- 관통 화살: 귀 뒤까지 당기는 동안 화살 끝에 바람이 빨려 들고(기 모음) → 놓는 순간 큰 바람 「펑」 + 앞으로 서는 충격 고리 둘 + 발밑 회오리 + 흔들림
H.A_Pierce = function(e, mine, ch)
	local P = Layers.PAL.wind
	local dir = flatDir(e)
	local a = Anims.skill.A_Pierce
	if mine then
		AnimPlay.skill("A_Pierce")
	end
	if ch then
		Vfx.nock(ch, P, at("A_Pierce"))
	end
	local g0 = Kit.ground(e.pos + V3(0, 1, 0)) or (e.pos + FEET)
	Kit.after(a.charge, function() -- 기 모음: 활 앞에 바람이 빨려 듦 + 발밑 고리가 조여 듦
		local bp = bowPoint(ch, e.pos + dir * 1.6)
		for k = 0, 3 do
			Kit.after(k * 0.05, function()
				Layers.converge(bp + dir * 0.6, P, 2.2, 8)
			end)
		end
		Kit.board("flare", bp + dir * 0.6, 2.2, P.main, { life = at("A_Pierce") - a.charge, from = 0.3, grow = 1, fadeIn = 0.15, fadeOut = 0.04, bright = 2, double = true })
		Layers.anticipate(g0, P, { r = 3.2, lead = at("A_Pierce") - a.charge, n = 12, sfx = true })
	end)
	Kit.after(at("A_Pierce"), function()
		Vfx.bowRelease(ch, dir, P, true, mine)
		local bp = bowPoint(ch, e.pos + dir * 1.6)
		local front = bp + dir * 2.2
		local perp = CFrame.lookAt(front, front + dir) * CFrame.Angles(math.rad(-90), 0, 0)
		Kit.plane("ig_ring", perp, 4.2, P.hot, { life = 0.22, from = 0.2, grow = 1, fadeOut = 0.14, bright = 2.6, double = true })
		Kit.plane("ig_ring", perp * CFrame.new(0, 3, 0), 3, P.main, { life = 0.3, from = 0.2, grow = 1, fadeOut = 0.2, bright = 2.2, double = true, t0 = 0.15 })
		Kit.plane("windline", perp * CFrame.new(0, 1.2, 0), 3.4, P.main, { life = 0.3, from = 0.4, grow = 1.2, spin = 720, fadeOut = 0.18, t0 = 0.2, bright = 1.8, double = true })
		Layers.shock(g0, P, 3.2, { sfx = false })
		Detail.hit(front, dir, P, 2, { mine = mine, normal = dir, spread = 22 }) -- 12-18 디테일 층: 관통 화살이 나가는 쪽으로 길게 뻗는 바늘·반짝·불티
		Layers.dustSkirt(g0 - dir * 0.6, P, 0.5, 5, { r0 = 0.8, sfx = false })
		Sfx.layer("swing", bp, { pitch = 0.8, vol = 0.9, mine = mine })
		shake(mine, bp, 0.16)
	end)
end

-- 화살비: 하늘로 쏘아 올림(바람 펑 위로) → 0.45초 뒤 과녁 자리에 고리가 깔리고 3초 동안 화살이 쏟아짐(진짜 화살 모델이 떨어져 박힘 + 흙먼지)
H.A_Rain = function(e, mine, ch)
	local P = Layers.PAL.wind
	local dir = flatDir(e)
	local pt = if typeof(e.target) == "Vector3" then e.target else e.pos + dir * 12
	local r = e.r or 6
	local dur = e.dur or 3
	if mine then
		AnimPlay.skill("A_Rain")
	end
	if ch then
		Vfx.nock(ch, P, at("A_Rain"))
	end
	Kit.after(at("A_Rain"), function()
		local bp = bowPoint(ch, e.pos + dir * 1.2 + V3(0, 1, 0))
		local up = (dir * 0.55 + V3(0, 1, 0)).Unit
		local perp = CFrame.lookAt(bp, bp + up) * CFrame.Angles(math.rad(-90), 0, 0)
		Kit.plane("ig_ring", perp * CFrame.new(0, 1.2, 0), 2.4, P.hot, { life = 0.2, from = 0.2, grow = 1, fadeOut = 0.12, bright = 2.4, double = true })
		Vfx.arrow(bp, up, 140, 26, P, true, ch) -- 하늘로 올라가는 한 발
		Sfx.layer("swing", bp, { pitch = 1.2, vol = 0.8, mine = mine })
	end)
	local g = Kit.ground(pt + V3(0, 3, 0), 12) or pt
	local t0 = at("A_Rain") + 0.45
	Kit.after(at("A_Rain") + 0.05, function() -- 떨어질 자리 예고: 고리가 조여 듦
		Kit.floor("ig_ring", g, r * 2, P.main, { life = t0 - at("A_Rain"), from = 1.1, grow = 0.92, fadeIn = 0.1, t0 = 0.3, bright = 2, z = 5 })
	end)
	Kit.after(t0, function()
		Kit.floor("ig_ring", g, r * 2.05, P.main, { life = dur, from = 0.95, grow = 1, fadeIn = 0.15, fadeOut = 0.5, t0 = 0.45, bright = 1.8, z = 4 })
		Kit.floor("glow", g, r * 2, P.deep, { life = dur, from = 0.95, grow = 1, fadeIn = 0.2, fadeOut = 0.6, t0 = 0.55, bright = 0.9, z = 1 })
		Skin.field("wind", g, r, P, dur, { mine = mine }) -- 12-18 바닥 장(바람 소용돌이·반짝)
		-- 12-16 v2(사용자 「피해는 같아도 더 화살이 쏟아지는 느낌」): 진짜 화살 모델 초당 18 → 40발, 한쪽으로 쏠린 비(같은 기울기) +
		--   하늘에서 내리꽂는 가는 화살 빛줄기(입자)가 범위 전체에 촘촘히 + 땅에 박히는 자리마다 작은 흙 튐
		local slant = V3(qrng:NextNumber(-0.22, 0.22), -1, qrng:NextNumber(-0.22, 0.22)).Unit -- 비 전체가 한 방향으로 기울어 쏟아짐
		local n = math.floor(dur * 40)
		for i = 1, n do
			Kit.after((i - 1) * dur / n + qrng:NextNumber(0, 0.03), function()
				local ang = qrng:NextNumber(0, math.pi * 2)
				local d = math.sqrt(qrng:NextNumber()) * r
				local land = g + V3(math.cos(ang) * d, 0, math.sin(ang) * d)
				local tilt = (slant + V3(qrng:NextNumber(-0.06, 0.06), 0, qrng:NextNumber(-0.06, 0.06))).Unit
				Vfx.arrow(land - tilt * 24, tilt, 150, 26, P, false, nil)
				if i % 3 == 0 then
					Kit.after(0.16, function()
						Layers.dustPuff(land, P, 1.2, 1)
						if i % 6 == 0 then -- 12-17 박히는 자리 몇 곳에 LX 별 + 불티(전부면 범위가 하얗게 덮임)
							LX.burst(land + V3(0, 0.4, 0), 0.24, P, "wind", { light = true })
							if Detail.on() and mine then -- 12-18 디테일 층: 화살이 꽂힐 때마다 반짝 하나·바늘 셋(화살이 많아 아주 작게)
								Detail.needles(land + V3(0, 0.3, 0), V3(0, 1, 0), P, 3, { speed = 40, k = 0.6, spread = 50 })
								Detail.glints(land + V3(0, 0.5, 0), P, 1, 0.6, { size = 0.6, dur = 0.05 })
							end
						end
					end)
				end
			end)
		end
		if St.on() then -- 12-18 겹 빛줄기: 「작은 참격 같은 게 우수수 — 하나만 툭」 → 줄기마다 번짐·본색 몸·흰 심지·꼬리 가루 + 꽂히는 자리 반짝
			St.stream(60, dur, function()
				local land = St.disk(g, r)
				local tilt = (slant + V3(St.rand(-0.04, 0.04), 0, St.rand(-0.04, 0.04))).Unit
				return land - tilt * 17, tilt * St.rand(80, 95)
			end, { P = P, w = 0.17, len = 4.2, life = { 0.3, 0.3 }, land = g.Y + 0.05, landFx = 0.45, dots = 22, dotAcc = V3(0, 2, 0) })
		else
			Kit.emit(CFrame.lookAt(g + V3(0, 16, 0) - slant * 2, g + V3(0, 16, 0) + slant), { -- 내리꽂는 빛줄기(화살 결)
				tex = "spark", rate = 90, dur = dur, shape = "Cylinder", box = V3(r * 2, r * 2, 0.5), life = { 0.16, 0.22 },
				size = { 0.35, 0.2 }, color = { P.hot, P.main }, bright = 1.8, le = 0.5, transp = { 0.25, 0.6 },
				dir = "Front", speed = { 80, 95 }, spread = 2, orient = "VelocityParallel", squash = { 6, 4 }, rot = { 0, 0 },
			})
		end
		for k = 0, 2 do -- 1초마다(피해 순간) 바닥 충격 테 + 흙먼지
			Kit.after(k, function()
				Layers.shock(g, P, r * 0.55, { wind = false, sfx = k == 0 })
				Layers.dustSkirt(g, P, 0.45, 6, { r0 = r * 0.4, sfx = false })
			end)
		end
	end)
end

-- 후방 도약: 웅크렸다 뛰는 자리에 흙먼지·바람 고리 → 지나간 길 잔상 → 공중에서 쏨(바람 펑) → 착지 흙먼지 + 2초 동안 발밑 바람(이속)
H.A_Leap = function(e, mine, ch, root)
	local P = Layers.PAL.wind
	local dir = flatDir(e)
	local a = Anims.skill.A_Leap
	if mine then
		AnimPlay.skill("A_Leap")
	end
	if ch then
		Vfx.nock(ch, P, at("A_Leap"))
	end
	local g0 = Kit.ground(e.pos + V3(0, 1, 0)) or (e.pos + FEET)
	Kit.after(a.jump, function()
		Layers.dustSkirt(g0, P, 0.55, 6, { r0 = 0.6, sfx = false })
		Kit.floor("windline", g0 + V3(0, 0.2, 0), 4.5, P.main, { life = 0.32, from = 0.3, grow = 1.1, spin = 420, fadeOut = 0.2, t0 = 0.25, bright = 1.8 })
		Sfx.layer("dash", g0, { pitch = 1.3, vol = 0.7, mine = mine })
		if ch then
			for k = 1, 3 do
				Kit.after(k * 0.05, function()
					Vfx.ghost(ch, P.main, 0.22, nil, { t0 = 0.6 + k * 0.08 })
				end)
			end
		end
	end)
	Kit.after(at("A_Leap"), function()
		Vfx.bowRelease(ch, dir, P, false, mine)
	end)
	Kit.after(a.land, function()
		local rp = if root and root.Parent then root.Position else e.pos - dir * 8
		local g = Kit.ground(rp + V3(0, 1, 0)) or (rp + FEET)
		Layers.dustSkirt(g, P, 0.5, 6, { r0 = 0.8, sfx = false })
		Kit.floor("ig_ring", g, 4, P.hot, { life = 0.24, from = 0.3, grow = 1, fadeOut = 0.15, bright = 2.4, z = 5 })
		Detail.ground(g, nil, P, 1, { mine = mine, chips = 2 }) -- 12-18 디테일 층: 착지 자리
		Skin.field("wind", g, 2.4, P, 0.7, { mine = mine, k = 0.5 })
		shake(mine, g, 0.08)
		if root and root.Parent then -- 이속 +30%(2초): 발밑에서 바람 결이 뒤로 흘러감
			local att = Instance.new("Attachment")
			att.Position = V3(0, -2.4, 0)
			att.Parent = root
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = VfxAssets.tex.windline.id
			pe.Color = ColorSequence.new(Kit.tone(P.hot), Kit.tone(P.main))
			pe.LightEmission = 0.6
			pe.Size = NumberSequence.new(1.2, 0.4)
			pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
			pe.Lifetime = NumberRange.new(0.18, 0.28)
			pe.Rate = 26
			pe.Speed = NumberRange.new(2, 4)
			pe.SpreadAngle = Vector2.new(40, 10)
			pe.Orientation = Enum.ParticleOrientation.VelocityParallel
			pe.Parent = att
			Kit.after(2, function()
				pe.Enabled = false
			end)
			Kit.kill(att, 2.5)
		end
	end)
end

-- 빙결 화살(frost): 당긴 채 화살 끝에 서리가 모여 얼음빛이 커짐 → 놓는 순간 서리 「펑」(얼음 파편이 앞으로) — 맞으면 A_FrostHit
H.A_Frost = function(e, mine, ch)
	local P = Layers.PAL.frost
	local dir = flatDir(e)
	if mine then
		AnimPlay.skill("A_Frost")
	end
	if ch then
		Vfx.nock(ch, Layers.PAL.wind, at("A_Frost"))
	end
	local a = Anims.skill.A_Frost
	Kit.after(a.charge, function()
		local bp = bowPoint(ch, e.pos + dir * 1.6)
		local lead = at("A_Frost") - a.charge
		if St.on() then -- 12-18 겹 빛줄기: 활끝으로 모여드는 결
			St.stream(26, lead, function()
				local p, out = St.shell(bp + dir * 0.4, 1.2)
				return p, -out * St.rand(8, 11)
			end, { P = P, w = 0.08, lenT = 0.06, minLen = 0.35, maxLen = 0.8, life = { 0.11, 0.14 }, dots = 10 })
		else
			Kit.emit(bp + dir * 0.4, {
				tex = "spark", rate = 30, dur = lead, shape = "Sphere", inout = "Inward", style = "Surface", box = V3(2.4, 2.4, 2.4),
				life = { 0.14, 0.22 }, size = { 0.3, 0.16, 0 }, color = { P.hot, P.main }, bright = 2.6, le = 0.6, speed = { 10, 14 }, orient = "VelocityParallel",
			})
		end
		Kit.board("flare", bp + dir * 0.4, 1.6, P.main, { life = lead + 0.04, from = 0.2, grow = 1, fadeIn = lead * 0.8, fadeOut = 0.03, bright = 2, double = true })
		Sfx.layer("antic", bp, { lead = lead })
	end)
	Kit.after(at("A_Frost"), function()
		Vfx.bowRelease(ch, dir, P, true, mine)
		local bp = bowPoint(ch, e.pos + dir * 1.6)
		Kit.emit(CFrame.lookAt(bp + dir, bp + dir * 2), { -- 앞으로 튀는 얼음 파편
			tex = "spark", n = 10, life = { 0.18, 0.32 }, size = { 0.45, 0.25, 0 }, color = { P.hot, P.main }, bright = 2.6, le = 0.5,
			dir = "Front", speed = { 26, 44 }, spread = { 18, 18 }, drag = 8, orient = "VelocityParallel", squash = { 2, 1, 0.5 }, rot = { 0, 0 },
		})
		Sfx.layer("metal", bp, { pitch = 1.8, vol = 0.35, mine = mine })
	end)
end

H.A_FrostHit = function(e, mine)
	local P = Layers.PAL.frost
	local r = math.clamp(e.r or 2.2, 1.5, 6)
	Layers.impact(e.pos, P, 2, 2)
	Detail.hit(e.pos, nil, P, 2, { mine = mine, tier = 1, chips = 4, hot = 0, chipSize = 0.7 }) -- 12-18 디테일 층: 얼음 조각이 튀어 떨어짐
	local gfx = Kit.ground(e.pos + V3(0, 1, 0), 10)
	if gfx then
		Skin.field("frost", gfx, r, P, 1.2, { mine = mine, k = 0.6 }) -- 12-18 바닥 장(서리가 번짐)
	end
	local g = Kit.ground(e.pos + V3(0, 1, 0), 10)
	if g then
		Kit.floor("ig_ring", g, r * 2.4, P.hot, { life = 0.3, from = 0.2, grow = 1, fadeOut = 0.2, bright = 2.6, z = 5 })
		Kit.floor("glow", g, r * 2.2, P.main, { life = if e.freeze then 1.5 else 0.8, from = 0.8, grow = 1, fadeOut = 0.5, t0 = 0.4, bright = 1.6, z = 2 })
	end
	LX.burst(e.pos, 0.45, P, "frost", { amt = 0.7, zb = 2 }) -- 12-17 LX 맞는 자리 터짐(서리 파랑으로 돌린 그림)
	Kit.emit(e.pos, { -- 얼음 조각이 사방으로
		tex = "spark", n = 14, shape = "Sphere", box = V3(1, 1, 1), life = { 0.25, 0.45 }, size = { 0.5, 0.3, 0 }, color = { P.hot, P.main }, bright = 2.6, le = 0.4,
		speed = { 14, 26 }, spread = 180, drag = 4, acc = V3(0, -30, 0), orient = "VelocityParallel", squash = { 1.6, 1, 0.6 },
	})
	Sfx.layer("metal", e.pos, { pitch = 2, vol = 0.4, mine = mine })
end

-- 덫 설치: 무릎 꿇고 손이 바닥에 닿는 순간 흙먼지 + 쇳소리, 덫 둘레에 연두 고리가 한 번 「찰칵」
H.A_Trap = function(e, mine)
	if mine then
		AnimPlay.skill("A_Trap")
	end
end

H.A_TrapSet = function(e, mine)
	local P = Layers.PAL.wind
	local g = e.pos
	Layers.dustPuff(g, P, 1.6, 2)
	Kit.floor("ig_ring", g + V3(0, 0.1, 0), 3.4, P.main, { life = 0.35, from = 0.5, grow = 1, fadeOut = 0.25, bright = 2.2, z = 5 })
	Skin.field("wind", g, 1.7, P, 0.8, { mine = mine, k = 0.5 }) -- 12-18 바닥 장(덫이 놓이는 자리)
	Layers.sparks(g + V3(0, 0.3, 0), P, 5, 10, { life = { 0.2, 0.4 } })
	Sfx.layer("metal", g, { pitch = 1.3, vol = 0.5, mine = mine })
end

-- 덫이 물었을 때: 톱니가 닫히는 쇳불티 + 타격 + 땅 갈라짐 + 충격 테(각성이면 크게)
H.A_TrapSnap = function(e, mine)
	local P = Layers.PAL.wind
	local g = e.pos
	local r = e.r or 1.6
	Layers.impact(g + V3(0, 1.2, 0), P, 2, 2)
	Detail.hit(g + V3(0, 1.2, 0), nil, P, 2, { mine = mine, chips = 3, hot = 0.3, chipSize = 0.7 }) -- 12-18 디테일 층
	Detail.ground(g, nil, P, 1, { mine = mine, chips = 3 })
	LX.burst(g + V3(0, 1.2, 0), 0.42, P, "wind", { amt = 0.7, zb = 2 }) -- 12-17 덫이 문 자리 LX 터짐
	Kit.sparks(g + V3(0, 0.5, 0), Color3.fromRGB(255, 230, 180), 14, 22, { dir = "Top", spread = { 60, 60 }, acc = V3(0, -50, 0), life = { 0.2, 0.4 }, bright = 3 })
	Layers.crack(g, P, 3 + r, nil, { grow = 0.1, life = 0.5, bright = 2.4, scarLife = 1.4 })
	Layers.shock(g, P, r + 1, { sfx = false })
	Sfx.layer("metal", g, { pitch = 0.9, vol = 0.9 })
	shake(mine, g, 0.1)
end

-- 산탄 사격: 활을 눕혀 쏘는 순간 부채꼴로 바람이 터져 나감(앞쪽 바람 결 + 충격 테 + 발밑 흙먼지), 반동 흔들림
H.A_Scatter = function(e, mine, ch)
	local P = Layers.PAL.wind
	local dir = flatDir(e)
	if mine then
		AnimPlay.skill("A_Scatter")
	end
	if ch then
		Vfx.nock(ch, P, at("A_Scatter"))
	end
	Kit.after(at("A_Scatter"), function()
		Vfx.bowRelease(ch, dir, P, true, mine)
		local bp = bowPoint(ch, e.pos + dir * 1.4)
		Kit.emit(CFrame.lookAt(bp, bp + dir), { -- 부채꼴 바람(5m 넉백 범위)
			tex = "windline", n = 14, life = { 0.14, 0.22 }, size = { 2.6, 4 }, color = P.hot, bright = 1.8, le = 0.5, transp = { 0.3, 1 },
			dir = "Front", speed = { 30, 48 }, spread = { 30, 6 }, drag = 6, orient = "VelocityParallel", rot = { 90, 90 },
		})
		local g = Kit.ground(e.pos + V3(0, 1, 0)) or (e.pos + FEET)
		Kit.floor("ig_ring", g + dir * 2.5, 7, P.main, { life = 0.3, from = 0.2, grow = 1, fadeOut = 0.2, bright = 2.2, z = 5 })
		Layers.dustSkirt(g + dir * 1.5, P, 0.45, 5, { r0 = 1, sfx = false })
		Layers.sparks(bp + dir, P, 8, 26, { dir = "Front", spread = { 30, 10 }, life = { 0.15, 0.3 } })
		if Detail.on() then -- 12-18 디테일 층: 부채꼴로 퍼지는 바늘 + 반짝
			Detail.needles(bp + dir, dir, P, 14, { speed = 70, k = 0.9, spread = 34 })
			Detail.glints(bp + dir * 2.5, P, 4, 2.2, { size = 0.8, dur = 0.16 })
			Detail.motes(bp + dir, dir, P, 6, { k = 0.8, clumps = 0 })
		end
		shake(mine, bp, 0.12)
	end)
end

-- 12-16 v3(사용자 「표식 별로 — 차라리 블렌더에서 깔끔하게 뽑고 색칠해라」 → 「좀 더 쨍하게 · 바깥 눈금 넷 빼고 · 가운데는 동그라미」):
--   블렌더 과녁 모델(tools/mark_model.py → ReplicatedStorage.VFX.HuntMark: 진홍 고리 · 안쪽 가는 고리 · 금빛 화살촉 넷 · 빨간 둥근 점, 전부 Neon)
--   늘 카메라를 보고(면이 ±Z), 면 방향 축으로 천천히 돎. aim = 겨눌 때(몸 가운데, 크게 시작해서 조여 듦) / 아니면 머리 위(8초)
local markModels: { [Instance]: Model } = {}
local function markReticle(tr: BasePart, tgt: Instance?, life: number, aim: boolean?)
	local lib = ReplicatedStorage:FindFirstChild("VFX")
	local src = lib and lib:FindFirstChild("HuntMark")
	if not (src and src:IsA("Model")) then
		return nil
	end
	local m = src:Clone()
	local parts = {}
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "Root" then
			parts[p] = p.Transparency
			p.Transparency = 1
		end
	end
	local core = m:FindFirstChild("core")
	-- 12-16: 검은 외곽선(Highlight)은 사용자 「검정 테두리 말고 은은하게 그라데이션으로 검정이 묻게」로 뺌 → 모델 텍스처(가장자리가 검게 번지는 그라데이션)
	m.Parent = Kit.folder()
	local ext = if tgt and tgt:IsA("Model") then tgt:GetExtentsSize() else V3(4, 6, 4)
	local base = if aim then 1.35 else 0.85 -- 머리 위는 지름 약 2.4, 겨눌 때는 몸 앞에 크게
	local t0 = os.clock()
	local conn
	conn = game:GetService("RunService").RenderStepped:Connect(function()
		local t = os.clock() - t0
		if not m.Parent or not tr.Parent or t > life then
			conn:Disconnect()
			m:Destroy()
			return
		end
		local cam = workspace.CurrentCamera
		local pos = if aim then tr.Position else tr.Position + V3(0, ext.Y * 0.5 + 1.9 + math.sin(t * 2.2) * 0.12, 0)
		local camPos = cam and cam.CFrame.Position or pos + V3(0, 0, 10)
		local k
		if aim then
			k = base * (1.9 - 0.9 * math.clamp(t / life, 0, 1) ^ 0.6) -- 크게 → 조여 듦
		else
			local u = math.clamp(t / 0.22, 0, 1)
			k = base * (1.6 - 0.6 * (1 - (1 - u) ^ 3)) -- 처음엔 크게 → 툭 자리 잡음
		end
		m:ScaleTo(k)
		if aim then
			pos += (camPos - pos).Unit * 1.4 -- 몸 앞쪽(카메라 쪽)으로 빼서 몸에 묻히지 않게
		end
		m:PivotTo(CFrame.lookAt(pos, camPos) * CFrame.Angles(0, 0, t * (if aim then 2.4 else 0.6)))
		local fade = if aim then math.clamp(t / 0.08, 0, 1) else math.clamp(t / 0.15, 0, 1)
		if t > life - 0.35 then
			fade = math.min(fade, (life - t) / 0.35)
		end
		for p, tr0 in parts do
			p.Transparency = 1 - fade * (1 - tr0)
		end
		if core and not aim then -- 가운데 점이 숨 쉬듯
			core.Transparency = 1 - fade * (0.85 + 0.15 * math.sin(t * 5))
		end
	end)
	return m
end

-- 표식 사격: 천천히 겨누는 동안 과녁 몸에 붉은 조준 고리가 조여 들고(겨눔) → 붉은 화살 → 맞으면 A_MarkOn(머리 위 과녁 8초)
H.A_Mark = function(e, mine, ch)
	local P = Layers.PAL.blood
	local dir = flatDir(e)
	local tgt = e.target
	if mine then
		AnimPlay.skill("A_Mark")
	end
	if ch then
		Vfx.nock(ch, Layers.PAL.wind, at("A_Mark"))
	end
	local a = Anims.skill.A_Mark
	Kit.after(a.charge, function()
		local tr = typeof(tgt) == "Instance" and tgt:FindFirstChild("HumanoidRootPart")
		if tr and tr:IsA("BasePart") then
			markReticle(tr, nil, at("A_Mark") - a.charge + 0.08, true) -- 겨누는 동안 몸 앞에 크게 → 조여 듦
		end
	end)
	Kit.after(at("A_Mark"), function()
		Vfx.bowRelease(ch, dir, P, false, mine)
	end)
end

H.A_MarkOn = function(e)
	local tgt = e.target
	if typeof(tgt) ~= "Instance" or not tgt.Parent then
		return
	end
	local P = Layers.PAL.blood
	local tr = tgt:FindFirstChild("HumanoidRootPart") or tgt.PrimaryPart
	if not (tr and tr:IsA("BasePart")) then
		return
	end
	local old = markModels[tgt]
	if old then
		old:Destroy()
	end
	local m = markReticle(tr, tgt, e.dur or 8, false)
	if m then
		markModels[tgt] = m
	end
	Kit.board("burst_star", tr.Position, 4, P.main, { life = 0.16, flip = true, bright = 2.4, double = true })
	LX.burst(tr.Position, 0.38, P, "blood", { amt = 0.6, zb = 2 }) -- 12-17 표식이 박히는 순간 LX 터짐(핏빛)
	Detail.hit(tr.Position, nil, P, 1, { mine = Detail.near(tr.Position), ring = false }) -- 12-18 디테일 층
end

-- 사냥매: 휘파람(입에 손) → 하늘로 팔을 뻗는 순간 깃털 바람이 위로 흩어짐 — 매는 A_HawkBird 가 그림
H.A_Hawk = function(e, mine, ch)
	local P = Layers.PAL.wind
	if mine then
		AnimPlay.skill("A_Hawk")
	end
	Kit.after(at("A_Hawk"), function()
		local hand = (ch and WeaponMarks.pos(ch, "RightGrip")) or (ch and ch:FindFirstChild("RightHand") and (ch.RightHand :: BasePart).Position) or (e.pos + V3(0, 2, 0))
		Kit.emit(hand, {
			tex = "spark", n = 10, life = { 0.3, 0.5 }, size = { 0.35, 0.2, 0 }, color = { Color3.fromRGB(225, 205, 170), P.main }, bright = 2, le = 0.3,
			dir = "Top", speed = { 8, 16 }, spread = 50, drag = 3, acc = V3(0, -6, 0), rotSpeed = { -200, 200 },
		})
		Kit.plane("windline", CFrame.new(hand) * CFrame.Angles(0, 0, 0), 3, P.hot, { life = 0.3, from = 0.4, grow = 1.2, spin = 600, fadeOut = 0.2, t0 = 0.25, bright = 1.6, double = true })
		Sfx.layer("swing", hand, { pitch = 1.6, vol = 0.6, mine = mine })
	end)
end

-- 매 모양: 서버의 보이지 않는 부품(bird)을 따라 블렌더 매(ReplicatedStorage.VFX.Hawk)를 그리고 날개를 어깨 축으로 퍼덕임. 날개 끝에 바람 꼬리
H.A_HawkBird = function(e)
	local bird = e.bird
	if typeof(bird) ~= "Instance" and typeof(e.birdName) == "string" then -- 서버 부품이 복제돼 올 때까지(이름으로)
		local fxf = workspace:FindFirstChild("CombatFX")
		bird = fxf and fxf:WaitForChild(e.birdName, 3)
	end
	local lib = ReplicatedStorage:FindFirstChild("VFX")
	local src = lib and lib:FindFirstChild("Hawk")
	if typeof(bird) ~= "Instance" or not bird:IsA("BasePart") or not (src and src:IsA("Model")) then
		return
	end
	local P = Layers.PAL.wind
	local m = src:Clone()
	local rootP = m.PrimaryPart :: BasePart
	local wings = {}
	for _, w in m:GetChildren() do
		if w:IsA("BasePart") and w:GetAttribute("Hinge") then
			table.insert(wings, w)
			local tip = Instance.new("Attachment") -- 날개 끝(바깥 아래) 꼬리
			tip.Position = V3(w.Size.X * 0.45 * (w:GetAttribute("Side") or 1), 0, 0.1)
			tip.Parent = w
			local tip2 = Instance.new("Attachment")
			tip2.Position = tip.Position + V3(0, 0, 0.25)
			tip2.Parent = w
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = tip, tip2
			tr.Lifetime = 0.25
			tr.Color = ColorSequence.new(Kit.tone(P.hot), Kit.tone(P.main))
			tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
			tr.LightEmission = 0.5
			tr.FaceCamera = true
			tr.Parent = w
		end
	end
	m.Parent = Kit.folder()
	local t0 = os.clock()
	local last = bird.Position
	local look = CFrame.new(bird.Position)
	local conn
	conn = game:GetService("RunService").RenderStepped:Connect(function(dt)
		if not bird.Parent or os.clock() - t0 > (e.dur or 10) + 1 then
			conn:Disconnect()
			m:Destroy()
			return
		end
		local p = bird.Position
		local v = p - last
		last = p
		if v.Magnitude > 0.01 then
			local bank = math.clamp(-v.Unit:Dot(look.RightVector) * 1.6, -0.7, 0.7)
			local target = CFrame.lookAt(p, p + v) * CFrame.Angles(0, 0, bank)
			look = look:Lerp(target, math.clamp(dt * 10, 0, 1))
		else
			look = CFrame.new(p) * look.Rotation
		end
		local tt = os.clock() - t0
		local flap = math.sin(tt * 14) * 0.75 + 0.15 -- 날갯짓(라디안)
		rootP.CFrame = look
		for _, w in wings do
			local side = w:GetAttribute("Side") or 1
			local hinge: Vector3 = w:GetAttribute("Hinge")
			local off: Vector3 = w:GetAttribute("Offset")
			w.CFrame = look * CFrame.new(hinge) * CFrame.Angles(0, 0, flap * side) * CFrame.new(off) * CFrame.Angles(0, math.pi, 0)
		end
		local body = m:FindFirstChild("Body")
		if body and body:IsA("BasePart") then
			body.CFrame = look * CFrame.new(0, math.sin(tt * 14 + 1.4) * 0.06, 0) * CFrame.Angles(0, math.pi, 0)
		end
	end)
end

-- 매가 할퀼 때: 날카로운 발톱 자국 셋(나란히) + 작은 타격 + 깃털 몇 개
H.A_HawkHit = function(e)
	local P = Layers.PAL.wind
	local d = flatDir(e)
	local right = d:Cross(V3(0, 1, 0)).Unit
	for k = -1, 1 do
		Vfx.cut(e.pos + right * k * 0.4 + V3(0, 0.6, 0), (d * 0.3 - V3(0, 1, 0) + right * 0.15).Unit, 3, P, { life = 0.18, delay = (k + 1) * 0.02 })
	end
	LX.burst(e.pos + V3(0, 0.8, 0), 0.28, P, "wind", { light = true, zb = 2 }) -- 12-17 할퀸 자리 LX 별 + 불티
	Detail.hit(e.pos + V3(0, 0.8, 0), nil, P, 1, { mine = Detail.near(e.pos), s = 0.85 }) -- 12-18 디테일 층
	Kit.emit(e.pos + V3(0, 1, 0), {
		tex = "spark", n = 5, life = { 0.4, 0.7 }, size = { 0.3, 0.2, 0 }, color = Color3.fromRGB(205, 180, 140), bright = 1.6, le = 0.2,
		speed = { 4, 9 }, spread = 180, drag = 3, acc = V3(0, -5, 0), rotSpeed = { -200, 200 },
	})
	Sfx.layer("swing", e.pos, { pitch = 1.8, vol = 0.5 })
end

-- 폭풍 연사: 반복 동작을 3초 틀고(걸으며), 몸 둘레에 바람이 감기고 매 발마다 활 앞에서 작은 바람 「펑」 — 화살은 서버 arrow 이벤트
H.A_Storm = function(e, mine, ch, root)
	local P = Layers.PAL.wind
	local dur = e.dur or 3
	local n = e.n or 15
	if mine then
		AnimPlay.skill("A_Storm", { loopFor = dur + 0.15 })
	end
	-- 12-16 사용자 「쏘면서 뒤에 갈기처럼 은은하게 계속 나오는 효과가 정신없다」 → 몸을 감는 바람 결(계속 나오던 입자) 뺌. 매 발 활 앞 「펑」만
	for i = 1, n do
		Kit.after(at("A_Storm") + (i - 1) * dur / n, function()
			if ch and ch.Parent then
				local r2 = ch:FindFirstChild("HumanoidRootPart")
				local d = if r2 and r2:IsA("BasePart") then r2.CFrame.LookVector else flatDir(e)
				local bp = bowPoint(ch, e.pos)
				Kit.board("flare", bp + d * 1.2, 1.2, P.main, { life = 0.05, fadeOut = 0.04, bright = 2, double = true })
				Kit.emit(CFrame.lookAt(bp + d, bp + d * 2), {
					tex = "spark", n = 2, life = { 0.08, 0.14 }, size = { 0.3, 0.16, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 1.6,
					dir = "Front", speed = { 30, 50 }, spread = { 10, 10 }, drag = 10, orient = "VelocityParallel", squash = { 2.4, 1, 0.4 }, rot = { 0, 0 },
				})
				if i % 3 == 1 then
					Sfx.play("bow", bp, 1.05 + qrng:NextNumber(-0.05, 0.08), 0.3)
				end
			end
		end)
	end
	if mine then
		shake(mine, e.pos, 0.05)
	end
end

---------------------------------------------------------------- 마법사(12-16 v2)
-- v2(사용자 「동그라미 하나 선 하나 — 퀄리티 높여, 정성을 들이라고」): 모든 기술의 주인공을 3D 조각(블렌더·VfxAssets 메시)으로,
--   그 위에 여러 겹(빛 · 결 · 입자 · 바닥 반응 · 남는 것). 전사 짜임(5박자)은 그대로.
-- 색: 비전 파랑 arcane(점멸·중력장·보호막·광선) · 원소 ember(화염구·화염 벽·운석)·frost(서리 고리)·storm(연쇄 번개)
local SETS = VfxAssets.sets
local RunService = game:GetService("RunService")

local function muzzle(ch: Model?, fallback: Vector3): Vector3
	return (ch and WeaponMarks.pos(ch, "Muzzle")) or fallback
end

local function partPos(ch: Model?, name: string, fallback: Vector3): Vector3
	local p = ch and ch:FindFirstChild(name)
	return if p and p:IsA("BasePart") then p.Position else fallback
end

local function rcName(kind: string, n: number): string
	return string.format("rc_%s_%02d", kind, qrng:NextInteger(0, n - 1))
end

-- 기 모으기: 지팡이 머리·손에 빛이 모이고 반짝이가 빨려 듦 + 작은 마법진이 조여 듦(그 자리를 dur 동안 따라감)
local function gather(ch: Model?, which: string, P, dur: number, size: number)
	if not ch or dur <= 0.02 then
		return
	end
	local function where(): Vector3?
		if which == "muzzle" then
			return WeaponMarks.pos(ch, "Muzzle")
		end
		local p = ch:FindFirstChild(which)
		return if p and p:IsA("BasePart") then p.Position else nil
	end
	local p0 = where()
	if not p0 then
		return
	end
	local holder = Kit.emit(CFrame.new(p0), {
		tex = "twinkle", rate = 50, dur = dur, shape = "Sphere", inout = "Inward", box = V3(size * 2.4, size * 2.4, size * 2.4), life = { 0.16, 0.24 },
		size = { 0.5, 0.2, 0 }, color = { P.hot, P.main }, bright = 2, le = 0.8, speed = { size * 7, size * 9 },
	})
	local glow = Kit.board("glow", p0, size, P.main, { life = dur + 0.05, from = 0.3, grow = 1.1, fadeIn = 0.06, fadeOut = 0.05, bright = 1.8, t0 = 0.15 })
	local ring = Kit.board("circle_rune", p0, size * 1.8, P.main, { life = dur + 0.05, from = 1.4, grow = 0.5, fadeIn = 0.06, spin = 300, bright = 1.6, t0 = 0.25 })
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local p = where()
		if not p or os.clock() - t0 > dur then
			conn:Disconnect()
			return
		end
		local f = Kit.planeCF(Kit.facing(p) * CFrame.Angles(math.rad(-90), 0, 0))
		if holder and holder.Parent then
			holder.CFrame = CFrame.new(p)
		end
		for _, b in { glow, ring } do
			if b and b.Parent then
				b.CFrame = f
			end
		end
	end)
end

-- 겨눈 쪽을 보는 마법진(주문을 쏘는 순간)
local function castCircle(at: Vector3, dir: Vector3, P, size: number, life: number?)
	local face = CFrame.lookAt(at + dir * 0.4, at + dir * 2) * CFrame.Angles(math.rad(-90), 0, 0)
	Kit.plane("circle_rune", face, size, P.main, { life = life or 0.32, from = 0.4, grow = 1.15, spin = 480, fadeIn = 0.03, fadeOut = 0.18, bright = 2, double = true })
	Kit.plane(rcName("ring", 16), face * CFrame.new(0, 0.05, 0), size * 1.25, P.hot, { life = 0.2, from = 0.3, grow = 1, fadeOut = 0.12, bright = 2.2, double = true })
	Kit.board(rcName("glint", 7), at + dir * 0.4, size, P.hot, { life = 0.12, from = 0.6, grow = 1.25, rot = qrng:NextNumber(0, 90), fadeOut = 0.08, bright = 2.4 })
end

---------------------------------------------------------------- 화염구
H.M_Fireball = function(e, mine, ch)
	local P = Layers.PAL.ember
	local dir = flatDir(e)
	if mine then
		AnimPlay.skill("M_Fireball")
	end
	local a = Anims.skill.M_Fireball
	local T = at("M_Fireball")
	Kit.after(0.05, function() -- 왼손바닥 위에서 불꽃 혀가 피어오르며 커짐
		gather(ch, "LeftHand", P, T - 0.05, 1.4)
		local lh = partPos(ch, "LeftHand", e.pos)
		Skin.flicker("fire", SETS.flame, function()
			local p = partPos(ch, "LeftHand", lh)
			return CFrame.new(p + V3(0, 0.2, 0))
		end, V3(0.35, 0.45, 0.35), { P.hot, P.main, P.main, P.hot }, T - 0.05, 0.05, P, { origin = true, grow = 1.8 }) -- 12-18 질감 층
	end)
	Kit.after(T, function()
		local lh = partPos(ch, "LeftHand", e.pos + V3(0, 1, 0))
		castCircle(lh + dir * 0.3, dir, P, 3 * (e.fxk or 1))
		Layers.sparks(lh + dir * 0.6, P, 10, 22, { dir = "Front", spread = { 35, 35 } })
		Kit.emit(lh + dir * 0.4, { tex = "flame", n = 4, life = { 0.25, 0.35 }, size = { 1.6, 2.4 }, color = { P.hot, P.main, P.deep }, bright = 2.2, le = 0.7, speed = { 4, 8 }, spread = 40, transp = { 0.1, 1 } })
		Kit.flash(lh, P.main, 10, 0.14, 1.2)
		Sfx.layer("dash", lh, { pitch = 0.8, vol = 0.7, mine = mine })
	end)
end

-- 12-16 밤 사용자 「터지는 효과가 ForgeGUI 같다 — 이질적」: 뭉게 폭발 그림(boom·boom_b)을 빼고 3D 조각으로 —
--   부풀어 찢어지는 불 껍질 두 겹 + 사방으로 눕혀 뻗는 불꽃 혀 + 가운데 치솟는 불기둥 + 왕관 불꽃(전사 짜임)
-- 12-16 밤 사용자 「단일로 펑 터지니까 이질적 — 연하게 레이어를 여러 겹 쌓든지, 도적 연막탄 연기처럼 색만 입히든지」 → 두 가지를 만들어 비교:
--   A 「layer」: 옅은(반투명) 불꽃 조각을 0.05초 간격 세 겹으로 엇갈려 쌓음 — 한 덩이가 아니라 겹쳐 번지는 불
--   B 「cloud」: 도적 연막탄의 구름(ig_dust)을 불색으로 — 속 밝은 덩이 → 본색 → 짙은 색 → 연기로 식으며 부풀어 오름
--   고르는 값: ReplicatedStorage 속성 MageBurst("layer"|"cloud"), 없으면 BURST_DEFAULT
local BURST_DEFAULT = "cloud" -- 12-16 밤 사용자 「B로 확정」
local function burstLayer(g: Vector3, r: number, P, n: number)
	local layers = { -- { 지연, 크기 배율, 투명, 색들, 기울기 범위 }
		{ 0, 1.0, 0.3, { P.hot, P.main, P.main, P.deep }, { -70, -52 } },
		{ 0.05, 0.8, 0.45, { P.main, P.main, P.deep, P.deep }, { -60, -40 } },
		{ 0.1, 1.2, 0.6, { P.main, P.deep, P.deep, P.deep }, { -78, -64 } },
	}
	for li, L in layers do
		Kit.after(L[1], function()
			for i = 1, n do
				local ang = (i + li * 0.33) / n * math.pi * 2 + qrng:NextNumber(-0.2, 0.2)
				local k = qrng:NextNumber(0.85, 1.15) * L[2]
				Kit.flicker(SETS.flame, CFrame.new(g + V3(0, 0.2, 0)) * CFrame.Angles(0, ang, 0) * CFrame.Angles(math.rad(qrng:NextNumber(L[5][1], L[5][2])), 0, 0),
					V3(r * 0.22 * k, r * 0.34 * k, r * 0.22 * k), L[4], 0.34, 0.085, { origin = true, spin = false, grow = 1.5, t0 = L[3] })
			end
			Kit.flicker(SETS.flame, CFrame.new(g), V3(r * 0.36, r * 0.85, r * 0.36) * L[2], L[4], 0.42, 0.084, { origin = true, grow = 0.6, t0 = L[3] })
		end)
	end
	Kit.flicker(SETS.shell, CFrame.new(g + V3(0, r * 0.2, 0)), r * 0.28, { P.hot, P.main, P.deep }, 0.22, 0.073, { tumble = true, grow = 1.7, t0 = 0.45 })
	Kit.after(0.07, function()
		Kit.flicker(SETS.shell, CFrame.new(g + V3(0, r * 0.15, 0)), r * 0.36, { P.main, P.deep, P.deep }, 0.27, 0.09, { tumble = true, grow = 1.4, t0 = 0.65 })
	end)
	Kit.flicker(SETS.crown, CFrame.new(g), V3(r * 0.5, r * 0.7, r * 0.5), { P.hot, P.main, P.main, P.deep, P.deep }, 0.38, 0.076, { origin = true, grow = 1.4, t0 = 0.3 })
	Kit.emit(g + V3(0, r * 0.3, 0), { -- 옅은 불꽃 결 여러 장
		tex = "flame", n = 18, shape = "Sphere", box = V3(r * 0.5, r * 0.4, r * 0.5), life = { 0.35, 0.55 }, size = { r * 0.45, r * 0.75, r * 0.2 }, color = { P.hot, P.main, P.deep },
		bright = 2, le = 0.6, speed = { r * 1.5, r * 2.6 }, drag = 4, transp = { 0.35, 0.55, 1 },
	})
	Kit.emit(g + V3(0, 0.5, 0), { tex = "spark", n = 24, life = { 0.4, 0.7 }, size = { 0.6, 0 }, color = { P.hot, P.main }, bright = 2.4, le = 1, speed = { r * 3, r * 5 }, spread = 70, acc = V3(0, -20, 0), orient = "VelocityParallel", squash = { 2, 1 } })
end

local function burstCloud(g: Vector3, r: number, P, n: number)
	local smoke = P.dust:Lerp(P.dark, 0.55)
	Kit.emit(g + V3(0, r * 0.25, 0), { -- ① 바깥으로 부풀어 굴러가는 불 구름(불색 → 연기로 식음)
		tex = "ig_dust", n = n + 6, shape = "Sphere", box = V3(r * 0.5, r * 0.35, r * 0.5), life = { 0.9, 1.3 }, size = { r * 0.55, r * 1.0, r * 1.15 },
		color = if Skin.on() then { P.main, P.deep, smoke, smoke } else { P.hot, P.main, P.deep, smoke }, li = 0.25, le = 0.35, bright = 1.6,
		transp = if Skin.on() then { 0.4, 0.5, 1 } else { 0.15, 0.3, 1 }, speed = { r * 1.4, r * 2.2 }, drag = 3,
		acc = V3(0, r * 0.25, 0), rotSpeed = { -30, 30 }, fps = 14, z = 0.5,
	})
	Kit.emit(g + V3(0, r * 0.3, 0), { -- ② 가운데 밝은 불덩이(짧게, 위로) — 12-18 질감 층에선 뺌(납작한 주황 물감 덩이 → Skin.fireBoom 의 불 공 네 겹·불길 그림이 맡음)
		tex = "ig_dust", n = if Skin.on() then 0 else 8, shape = "Sphere", box = V3(r * 0.3, r * 0.3, r * 0.3), life = { 0.45, 0.7 }, size = { r * 0.5, r * 0.85, r * 0.6 },
		color = { P.hot, P.main, P.deep }, li = 0.1, le = 0.6, bright = 2, transp = { 0.1, 0.35, 1 }, speed = { r * 0.4, r * 0.9 }, drag = 2,
		acc = V3(0, r * 0.6, 0), rotSpeed = { -40, 40 }, fps = 16, z = 1,
	})
	Kit.emit(g + V3(0, r * 0.6, 0), { -- ③ 위로 오르며 식는 연기 구름(늦게, 오래)
		tex = "ig_dust", n = if Skin.on() then 6 else 10, delay = 0.18, shape = "Sphere", box = V3(r * 0.5, r * 0.4, r * 0.5), life = if Skin.on() then { 0.9, 1.3 } else { 1.3, 1.8 }, size = { r * 0.6, r * 1.1, r * 1.3 },
		color = { P.deep, smoke, smoke }, li = 0.4, bright = 1, transp = if Skin.on() then { 0.55, 0.65, 1 } else { 0.35, 0.5, 1 }, speed = { r * 0.3, r * 0.7 }, drag = 1, acc = V3(0, r * 0.35, 0),
		rotSpeed = { -15, 15 }, fps = 10, z = -0.5,
	})
	Kit.emit(g + V3(0, 0.5, 0), { tex = "spark", n = 24, life = { 0.4, 0.7 }, size = { 0.6, 0 }, color = { P.hot, P.main }, bright = 2.4, le = 1, speed = { r * 3, r * 5 }, spread = 70, acc = V3(0, -20, 0), orient = "VelocityParallel", squash = { 2, 1 } })
	Kit.floor("glow", g, r * 2, P.main, { life = 0.6, from = 0.6, grow = 1.1, fadeOut = 0.4, bright = 2, z = 2 })
end

local function fireBurst(g: Vector3, r: number, P, n: number, mine: boolean?)
	Skin.fireBoom(g + V3(0, r * 0.35, 0), g, r, P, mine) -- 12-18 질감 층: 불 공 네 겹 + 불길·불덩이·말린 불꽃·흩어지는 불 그림 + 짙은 연기 + 불씨
	local style = ReplicatedStorage:GetAttribute("MageBurst") or BURST_DEFAULT
	if style == "cloud" then
		burstCloud(g, r, P, n)
	else
		burstLayer(g, r, P, n)
	end
end

-- 터짐: 불 폭발 그림 두 겹 + 불꽃 왕관(메시)이 솟음 + 여러 겹 타격 + 충격 테 + 그을린 균열 + 돌 부스러기 + 흙먼지 + 피어오르는 불씨 + 공기 일그러짐
H.M_FireballBoom = function(e, mine)
	local P = Layers.PAL.ember
	local r = (e.r or 4) * (e.fxk or 1)
	local pos = e.pos
	local g = Kit.ground(pos + V3(0, 1, 0)) or (pos + FEET * 0.5)
	Layers.impact(pos, P, r * 0.5, 3)
	Detail.hit(pos, nil, P, 3, { mine = mine, tier = 2, s = math.clamp(r / 6, 0.9, 1.6), chips = 6, hot = 1, chipSize = 0.9 }) -- 12-18 디테일 층(마법사 등급): 화염구 폭발
	Detail.ground(g, nil, P, 2, { mine = mine, chips = 4 })
	Layers.shock(g, P, r * 1.15)
	Skin.field("ember", g, r * 0.9, P, 1.2, { mine = mine, k = 0.7 }) -- 12-18 바닥 장(그을린 땅·불씨)
	fireBurst(g, r, P, 8, mine) -- v6: 뭉게 그림 대신 3D 조각 터짐
	-- 12-17 마법사 LX 얹기(맞는 자리): Faultline 내리찍기(원래 주황이라 원본 그대로) + Crosscut 맞는 자리 터짐(ember)
	LX.slam(g, 0.16 * r, { amt = 0.7, zb = 1.5, hd = true }) -- 12-18 밤 hd: 부채 불꽃 우리 1024px 판
	LX.burst(pos, 0.12 * r, P, "ember", { amt = 0.7, zb = 2 })
	Kit.board("ig_streak", g + V3(0, r * 0.6, 0), r * 2, P.main, { life = 0.45, from = 0.6, grow = 1.2, fadeOut = 0.3, bright = 3 })
	Layers.crack(g, P, r * 1.3, nil, { grow = 0.1, life = 0.5, bright = 2.4, scarLife = 1.8 })
	for i = 1, 6 do -- 튀는 돌 부스러기(조명 받는 돌 메시)
		local ang = i / 6 * math.pi * 2 + qrng:NextNumber(-0.3, 0.3)
		local d = V3(math.cos(ang), qrng:NextNumber(0.8, 1.4), math.sin(ang)).Unit
		local m = Kit.mesh(SETS.rock[qrng:NextInteger(1, 3)], CFrame.new(g + V3(0, 0.4, 0)) * CFrame.Angles(qrng:NextNumber(0, 6), qrng:NextNumber(0, 6), 0), qrng:NextNumber(0.18, 0.32), P.rock, { material = Enum.Material.Slate })
		if m then
			local far = g + d * qrng:NextNumber(3, 5) * (r / 4)
			Kit.tween(m, 0.45, { CFrame = CFrame.new(far - V3(0, 1.2, 0)) * CFrame.Angles(qrng:NextNumber(0, 6), qrng:NextNumber(0, 6), 0), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			Kit.kill(m, 0.5)
		end
	end
	Layers.dustSkirt(g, P, 0.6, 8, { r0 = r * 0.3 })
	for i = 1, 6 do -- 남아 타는 잔불(불꽃 혀) + 달궈진 바닥 + 피어오르는 연기 기둥
		local ang = i / 6 * math.pi * 2 + qrng:NextNumber(-0.4, 0.4)
		local p = g + V3(math.cos(ang), 0, math.sin(ang)) * r * qrng:NextNumber(0.25, 0.7)
		local gg = Kit.ground(p + V3(0, 1, 0)) or p
		local k = qrng:NextNumber(0.4, 0.6)
		Kit.after(0.12, function()
			Skin.flicker("fire", SETS.flame, CFrame.new(gg), V3(k, k * 1.5, k), { P.hot, P.main }, qrng:NextNumber(1.0, 1.4), 0.08, P, { origin = true, grow = 0.35 }) -- 12-18 질감 층
		end)
	end
	Kit.floor("glow", g, r * 1.7, P.main, { life = 1.5, fadeIn = 0.05, fadeOut = 0.9, bright = 1.7, z = 1 })
	Kit.emit(g + V3(0, 1.5, 0), {
		tex = "smoke_a", rate = 10, dur = 0.8, box = V3(r * 0.5, 0.5, r * 0.5), life = { 1, 1.4 }, size = { r * 0.6, r * 1.2 }, color = P.dark, bright = 1, li = 0.5,
		transp = { 0.4, 1 }, speed = { 3, 5 }, acc = V3(0, 3, 0), spread = 25,
	})
	Layers.embers(g, P, V3(r * 1.4, 0.5, r * 1.4), { delay = 0.15, dur = 0.9 })
	Layers.distort(pos, P, r * 1.6, 0.3, if Skin.on() then 0.7 else nil) -- 12-18: 옅게(진하면 커다란 동그라미 공으로 보임)
	Sfx.layer("boom", pos, { vol = 0.95, mine = mine })
	shake(false, pos, 0.18 * math.min(e.fxk or 1, 1.6))
end

---------------------------------------------------------------- 서리 고리
-- 내리꽂는 순간: 발밑부터 바깥으로 얼음 가시(수정 메시, 유리 재질)가 두 물결로 솟았다 부서짐 + 서리 장판·고리 + 낮게 깔리는 냉기
H.M_FrostRing = function(e, mine, ch)
	local P = Layers.PAL.frost
	local S = e.fxk or 1
	local r = (e.r or 8) * S
	if mine then
		AnimPlay.skill("M_FrostRing")
	end
	local T = at("M_FrostRing")
	local function feet(): Vector3
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local pos = if root and root:IsA("BasePart") then root.Position else e.pos
		return Kit.ground(pos + V3(0, 1, 0)) or (pos + FEET)
	end
	Kit.after(0.1, function()
		gather(ch, "muzzle", P, T - 0.1, 1.6)
	end)
	Kit.after(T * 0.5, function() -- 내리꽂기 직전: 발밑에 서리가 먼저 엉기고 냉기가 바닥을 쓸며 빨려 듦
		local g = feet()
		Kit.floor("frost", g, 4.5, P.main, { life = T * 0.5 + 0.1, from = 0.4, grow = 1, fadeIn = 0.05, bright = 1.4, t0 = 0.25, z = 2 })
		Kit.emit(g + V3(0, 0.3, 0), {
			tex = "twinkle", rate = 60, dur = T * 0.5, shape = "Cylinder", inout = "Inward", box = V3(7, 0.3, 7), life = { 0.15, 0.25 },
			size = { 0.45, 0 }, color = { P.hot, P.main }, bright = 2, le = 0.8, speed = { 16, 24 },
		})
	end)
	Kit.after(T, function()
		local g = feet()
		Layers.core(g, P, 0.6, mine, { stop = 0.05, h = 1.2, flare = 0.45, light = 0.5 })
		Kit.floor("circle_rune", g, 6.5, P.main, { life = 0.7, from = 0.5, grow = 1, spin = 200, fadeIn = 0.04, fadeOut = 0.3, bright = 2, z = 5 })
		Kit.floor("frost", g, r * 2.3, P.main, { life = 2.6, from = 0.12, grow = 1, fadeIn = 0.05, fadeOut = 1.1, bright = 1.6, ease = "out", t0 = 0.05, z = 2 })
		Kit.floor("frost", g, r * 1.4, P.hot, { life = 2.2, from = 0.2, grow = 1, fadeIn = 0.05, fadeOut = 1, bright = 1.3, ease = "out", t0 = 0.35, z = 3 })
		-- 얇은 유리 얼음판이 바깥으로 번져 깔렸다가 녹음
		local sheet = Kit.part({
			Shape = Enum.PartType.Cylinder, Material = Enum.Material.Glass, Color = P.main, Transparency = 0.45,
			Size = V3(0.14, 1, 1), CFrame = CFrame.new(g + V3(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		})
		Kit.tween(sheet, 0.24, { Size = V3(0.14, r * 2, r * 2) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		Kit.tween(sheet, 0.9, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 1.5)
		Kit.kill(sheet, 2.5)
		Layers.crack(g, P, r * 1.25, nil, { grow = 0.14, life = 0.6, bright = 2.2, scarLife = 2.2 })
		for k = 0, 1 do
			Kit.after(k * 0.08, function()
				Kit.floor("ig_ring", g, r * 2.2, if k == 0 then P.hot else P.main, { life = 0.42, from = 0.1, grow = 1, fadeOut = 0.22, bright = 2.2 - k * 0.5, z = 4 })
			end)
		end
		Layers.shock(g, P, r, { wind = true })
		Skin.field("frost", g, r, P, 2.3, { mine = mine }) -- 12-18 바닥 장(서리 진·눈가루·반짝)
		-- 얼음 가시 세 물결(안 8 · 가운데 14 · 바깥 22) — 가운데서 바깥으로 차례로 솟음. 한 자리 = 큰 가시 + 옆으로 벌어진 곁가시
		-- v4(「가시가 너무 빈약」): 네 물결 · 더 굵고 길게 · 자리마다 곁가시 2~3 + 밑동 얼음 무더기 · 바깥 테는 크게 눕는 왕관 가시
		local waves = { { n = 10, rad = 0.24, k = 1.55, side = 3 }, { n = 16, rad = 0.48, k = 1.35, side = 2 }, { n = 22, rad = 0.72, k = 1.15, side = 2 }, { n = 14, rad = 0.95, k = 1.6, side = 1, crown = true } }
		local frag = {}
		for wi, w in waves do
			for i = 1, w.n do
				local ang = (i / w.n) * math.pi * 2 + (if wi == 2 then math.pi / w.n else 0) + qrng:NextNumber(-0.1, 0.1)
				local d = V3(math.cos(ang), 0, math.sin(ang))
				local sd = d:Cross(Vector3.yAxis)
				local p = g + d * (r * w.rad * qrng:NextNumber(0.92, 1.08))
				local delay = w.rad * 0.24 + qrng:NextNumber(0, 0.03)
				local hold = math.max(0.35, 0.7 - delay) -- 다 같이 부서지도록
				local k = w.k * qrng:NextNumber(0.85, 1.2) * S
				local tilt = if w.crown then qrng:NextNumber(-48, -36) else qrng:NextNumber(-34, -16)
				local hide = mine and nearCam(p, 3.5 + k * 1.6) -- 내 카메라를 덮는 가시는 안 세움
				local rot = CFrame.lookAt(V3(), d) * CFrame.Angles(math.rad(tilt), 0, math.rad(qrng:NextNumber(-8, 8)))
				-- 12-18 질감 층: 색 칠한 유리 한 겹(장난감) → 속 빛 심지 + 반투명 얼음 몸 + 일렁이는 결 껍질 두 겹
				if not hide then
				Skin.rise("ice", SETS.shard[qrng:NextInteger(1, 2)], p, rot, k * 1.15, k * 1.75, P, { up = 0.08, hold = hold, down = 0.1, delay = delay })
				end
				for s = 1, (if hide then 0 else w.side) do
					local sgn = if s == 1 then 1 else -1
					if s == 3 then
						sgn = 0
					end
					local sp = p + sd * sgn * qrng:NextNumber(0.35, 0.6) * k - d * (if s == 3 then 0.6 * k else 0.2)
					local srot = CFrame.lookAt(V3(), (d + sd * sgn * 0.6).Unit) * CFrame.Angles(math.rad(qrng:NextNumber(-55, -40)), 0, 0)
					local sk = k * qrng:NextNumber(0.5, 0.68)
					Skin.rise("ice", SETS.shard[1], sp, srot, sk * 0.85, sk * 1.5, P, { up = 0.08, hold = hold, down = 0.1, delay = delay + 0.03 }, true)
				end
				if not w.crown and i % 2 == 0 and not hide then -- 밑동을 덮는 얼음 무더기
					Skin.rise("ice", SETS.shard[3], p - d * 0.3 * k, CFrame.Angles(0, qrng:NextNumber(0, 6), 0), k * 0.9, k * 0.7, P, { up = 0.06, hold = hold + 0.05, down = 0.1, delay = delay }, true)
				end
				if wi >= 2 and i % 2 == 0 and not hide then
					table.insert(frag, { p = p + V3(0, k, 0), d = d, k = k })
				end
				if i % 2 == 1 and not hide then
					Kit.after(delay + 0.04, function()
						Kit.emit(p + V3(0, 0.6 * k, 0), { tex = "ice_burst", n = 1, life = 0.45, size = { 2.2 * k, 2.8 * k }, color = P.hot, bright = 1.6, le = 0.4, speed = 0, rot = { -20, 20 }, flip = "OneShot", fps = 30 })
					end)
				end
			end
		end
		Kit.after(0.74, function() -- 한꺼번에 부서짐: 유리 조각이 튀어 떨어지고 반짝이·서리 가루
			for _, f in frag do
				for _ = 1, 3 do
					local m = Kit.mesh(SETS.shard[1], CFrame.new(f.p) * CFrame.Angles(qrng:NextNumber(0, 6), qrng:NextNumber(0, 6), 0), f.k * qrng:NextNumber(0.2, 0.32), if Skin.on() then P.main:Lerp(P.hot, 0.3) else P.main, { material = if Skin.on() then Enum.Material.Ice else Enum.Material.Glass, t0 = if Skin.on() then 0.35 else 0.12 })
					if m then
						local far = f.p + f.d * qrng:NextNumber(1.5, 3.2) + V3(qrng:NextNumber(-1, 1), 0, qrng:NextNumber(-1, 1))
						Kit.tween(m, 0.5, { CFrame = CFrame.new(V3(far.X, g.Y + 0.15, far.Z)) * CFrame.Angles(qrng:NextNumber(0, 6), qrng:NextNumber(0, 6), 0), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
						Kit.kill(m, 0.55)
					end
				end
			end
			Kit.emit(g + V3(0, 1, 0), { tex = "twinkle", n = 40, shape = "Cylinder", box = V3(r * 1.8, 1.5, r * 1.8), life = { 0.4, 0.8 }, size = { 0.55, 0 }, color = { P.hot, P.main }, bright = 2, le = 0.7, speed = { 2, 6 }, acc = V3(0, -6, 0) })
			if Skin.on() then -- 12-18: 회색 만화 연기 덩이 → 옅은 빛 안개
				Kit.emit(g + V3(0, 0.8, 0), { tex = "glow", n = 12, shape = "Cylinder", box = V3(r * 1.7, 0.8, r * 1.7), life = { 0.7, 1.1 }, size = { 3, 5 }, color = P.hot, le = 0.3, bright = 1.4, transp = { 0.8, 1 }, speed = { 1, 2 } })
			else
				Kit.emit(g + V3(0, 0.6, 0), { tex = "smoke_b", n = 10, shape = "Cylinder", box = V3(r * 1.7, 0.6, r * 1.7), life = { 0.7, 1.0 }, size = { 2.5, 4 }, color = P.dust, bright = 1, li = 0.5, transp = { 0.5, 1 }, speed = { 1, 2 } })
			end
			Sfx.layer("crack", g, { pitch = 1.5, vol = 0.7, mine = mine })
		end)
		Kit.after(0.1, function() -- 12-18 질감 층: 결정 무리 위로 반짝·차가운 김·서리 가루가 서 있는 동안 계속
			Skin.aura("ice", g + V3(0, 1.4, 0), V3(r * 1.7, 2.6, r * 1.7), P, 0.7, 0.6) -- 12-18 저녁: 내 것도 0.6(1.4 는 안개가 화면을 덮음)
		end)
		Kit.emit(g + V3(0, 0.4, 0), { -- 낮게 깔려 바깥으로 굴러가는 냉기(12-18 질감 층: 회색 덩이 → 옅은 빛 안개)
			tex = if Skin.on() then "glow" else "smoke_b", rate = 18, dur = 0.5, shape = "Cylinder", inout = "Outward", box = V3(r * 0.5, 0.3, r * 0.5), life = { 0.8, 1.2 },
			size = if Skin.on() then { 2.5, 4.2 } else { 3, 5 }, color = if Skin.on() then P.hot else P.dust,
			bright = if Skin.on() then 1.4 else 1, li = if Skin.on() then 0 else 0.5, le = if Skin.on() then 0.3 else 0,
			transp = if Skin.on() then (if mine then { 0.95, 1 } else { 0.88, 1 }) else { 0.5, 1 }, speed = { r * 1.2, r * 1.6 }, drag = 2, -- 내 화면에선 더 옅게(카메라를 지나감)
		})
		Kit.emit(g + V3(0, 3, 0), { -- 위에서 흩날리는 눈가루
			tex = "twinkle", rate = 22, dur = 1.4, shape = "Cylinder", box = V3(r * 1.8, 0.5, r * 1.8), life = { 0.8, 1.3 }, size = { 0.3, 0 }, color = P.hot, bright = 1.6, le = 0.6,
			speed = { 0.5, 1.5 }, acc = V3(0, -2.5, 0), spread = 180,
		})
		Sfx.layer("crack", g, { pitch = 1.3, vol = 0.9, mine = mine })
		Sfx.layer("shock", g, { mine = mine })
		shake(mine, g, 0.15 * math.min(S, 1.6))
	end)
end

H.M_FrostFreeze = function(e)
	local P = Layers.PAL.frost
	local tgt = e.target
	local tr = typeof(tgt) == "Instance" and (tgt:FindFirstChild("HumanoidRootPart") or (tgt:IsA("Model") and tgt.PrimaryPart))
	local p = if tr and tr:IsA("BasePart") then tr.Position else e.pos
	local g = Kit.ground(p + V3(0, 1, 0)) or (p + FEET)
	for i = 1, 4 do -- 발목을 감싸는 얼음 덩이
		local ang = i / 4 * math.pi * 2
		Skin.rise("ice", SETS.shard[3], g + V3(math.cos(ang), 0, math.sin(ang)) * 0.8, CFrame.Angles(0, ang, 0), 0.7, 0.9, P, { up = 0.06, hold = (e.dur or 1) - 0.2, down = 0.2 })
	end
	Kit.floor("frost", g, 3.6, P.main, { life = e.dur or 1, fadeIn = 0.05, fadeOut = 0.3, bright = 1.4, t0 = 0.2, z = 2 })
	Kit.emit(p, { tex = "ice_burst", n = 2, life = 0.6, size = { 3.2, 3.6 }, color = P.hot, bright = 1.6, le = 0.4, speed = 0, rot = { 0, 360 }, flip = "OneShot", fps = 24 })
	LX.burst(p, 0.4, P, "frost", { amt = 0.7, zb = 2 }) -- 12-17 얼어붙는 몸에 LX 터짐(서리 파랑)
	Detail.hit(p, nil, P, 2, { mine = Detail.near(p), tier = 2, chips = 4, hot = 0, chipSize = 0.7 }) -- 12-18 디테일 층(마법사 등급): 얼어붙는 순간 얼음 조각·서리 티끌
end

---------------------------------------------------------------- 점멸
-- 사라지는 자리에 몸 모양 잔상(일렁이는 막)이 남아 흩어지고 → 두 자리를 잇는 빛줄기·룬 부스러기 → 나타난 자리에 마법진 + 빨려 드는 빛
H.M_Blink = function(e, mine, ch)
	local P = Layers.PAL.arcane
	if mine then
		AnimPlay.skill("M_Blink")
	end
	local g = Kit.ground(e.pos + V3(0, 1, 0)) or (e.pos + FEET)
	local T = at("M_Blink")
	local S = e.fxk or 1
	Kit.floor("circle_rune", g, 5 * S, P.main, { life = T + 0.1, from = 1.3, grow = 0.75, fadeIn = 0.05, spin = 260, bright = 1.8, t0 = 0.2, z = 3 })
	Kit.emit(g + V3(0, 1.5, 0), { tex = "twinkle", rate = 60, dur = T, shape = "Cylinder", inout = "Inward", box = V3(3, 3, 3), life = { 0.15, 0.25 }, size = { 0.45, 0 }, color = { P.hot, P.main }, bright = 2, le = 0.8, speed = { 8, 12 } })
	if ch then
		AnimPlay.trail(ch, P.main, T + 0.1, 0.02)
		Kit.after(math.max(0, T - 0.02), function()
			Vfx.ghost(ch, P.main, 0.5, nil, { t0 = 0.35 })
		end)
	end
end

H.M_BlinkOut = function(e, mine, ch)
	local P = Layers.PAL.arcane
	local a, b = e.pos, e.dest
	if typeof(b) ~= "Vector3" then
		return
	end
	local dir = b - a
	Kit.emit(a, { tex = "twinkle", n = 22, box = V3(2, 4.5, 2), life = { 0.3, 0.55 }, size = { 0.6, 0 }, color = { P.hot, P.main }, bright = 2, le = 0.8, speed = { 3, 7 }, drag = 3, spread = 180 })
	Kit.emit(a, { tex = "runes", n = 8, box = V3(1.6, 4, 1.6), life = { 0.45, 0.7 }, size = { 0.7, 0.3 }, color = P.main, bright = 1.8, le = 0.6, speed = { 1, 3 }, acc = V3(0, 2, 0), transp = { 0, 1 } })
	Kit.board("ig_ring", a, 4.4, P.main, { life = 0.24, from = 0.3, grow = 1, fadeOut = 0.12, bright = 1.8 })
	if dir.Magnitude > 1 then
		local mid = (a + b) / 2
		local cf = CFrame.lookAt(mid, b)
		local core = Kit.part({ Color = P.main, Transparency = 0.1, Size = V3(0.28, 0.28, dir.Magnitude), CFrame = cf })
		local halo = Kit.part({ Color = P.deep, Transparency = 0.6, Size = V3(1.1, 1.1, dir.Magnitude), CFrame = cf })
		Kit.tween(core, 0.28, { Transparency = 1, Size = V3(0.04, 0.04, dir.Magnitude) })
		Kit.tween(halo, 0.32, { Transparency = 1, Size = V3(0.1, 0.1, dir.Magnitude) })
		Kit.kill(core, 0.35)
		Kit.kill(halo, 0.35)
		if ch then -- 지나간 길에 몸 잔상 셋(뒤로 갈수록 옅고 빨리 사라짐)
			local rot = ch:GetPivot().Rotation
			for _, f in { 0.25, 0.5, 0.75 } do
				Vfx.ghost(ch, P.main, 0.2 + f * 0.22, CFrame.new(a:Lerp(b, f)) * rot, { t0 = 0.78 - f * 0.25 })
			end
		end
		Kit.emit(cf, { tex = "spark", n = 18, box = V3(0.6, 0.6, dir.Magnitude), life = { 0.15, 0.32 }, size = { 0.5, 0 }, color = { P.hot, P.main }, bright = 2, le = 0.8, speed = { 8, 14 }, dir = "Front", spread = 10, orient = "VelocityParallel", squash = { 3, 1 } })
	end
	local S = e.fxk or 1
	Kit.board("ig_streak", a + V3(0, 1.2 * S, 0), 6.5 * S, P.main, { life = 0.4, from = 0.7, grow = 1.2, fadeOut = 0.28, bright = 3 }) -- 두 자리에 솟는 빛줄기
	Kit.board("ig_streak", b + V3(0, 1.2 * S, 0), 6.5 * S, P.main, { life = 0.45, from = 0.6, grow = 1.25, fadeOut = 0.3, bright = 3 })
	Kit.board("ig_streak", b + V3(0, 0.8 * S, 0), 4.5 * S, P.hot, { life = 0.3, from = 0.7, grow = 1.2, fadeOut = 0.2, bright = 3, rot = 8 })
	Kit.emit(b + V3(0, 4, 0), { tex = "runes", n = 12, shape = "Cylinder", box = V3(2.4, 0.5, 2.4), life = { 0.35, 0.5 }, size = { 0.8, 0.3 }, color = P.main, bright = 1.8, le = 0.6, speed = { 0, 1 }, acc = V3(0, -16, 0), transp = { 0, 1 } })
	local gb = Kit.ground(b + V3(0, 1, 0)) or (b + FEET)
	Layers.shock(gb, P, 3.2 * S)
	Detail.hit(gb + V3(0, 2.4, 0), nil, P, 2, { mine = mine, tier = 2, s = S }) -- 12-18 디테일 층(마법사 등급): 나타나는 자리
	Skin.field("arcane", gb, 2.4 * S, P, 0.8, { mine = mine, k = 0.6 }) -- 12-18 바닥 장
	Layers.dustSkirt(gb, P, 0.35, 6, { r0 = 0.8 })
	Kit.floor("circle_rune", gb, 5 * S, P.main, { life = 0.45, from = 0.5, grow = 1.05, spin = -300, fadeIn = 0.03, fadeOut = 0.25, bright = 2, z = 4 })
	Kit.floor("ig_ring", gb, 6, P.hot, { life = 0.3, from = 0.2, grow = 1, fadeOut = 0.16, bright = 2, z = 5 })
	Layers.converge(b, P, 3, 12)
	Layers.distort(b, P, 4, 0.25)
	Sfx.layer("dash", b, { pitch = 1.4, vol = 0.8, mine = mine })
end

---------------------------------------------------------------- 화염 벽
-- 땅을 긋는 순간 a→b 를 따라 불꽃 혀(메시)가 차례로 솟아 4초 동안 일렁임 + 불꽃 그림·불티·그을음·빛·아지랑이, 끝에 사그라듦
H.M_FireWall = function(e, mine, ch)
	local P = Layers.PAL.ember
	if mine then
		AnimPlay.skill("M_FireWall")
	end
	local a, b = e.a, e.b
	if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then
		return
	end
	local S = e.fxk or 1
	do -- 보이는 벽을 양쪽으로 늘림(최대 1.6배)
		local m0 = (a + b) / 2
		local L = math.min(S, 1.6)
		a, b = m0 + (a - m0) * L, m0 + (b - m0) * L
	end
	local dur = e.dur or 4
	local T = at("M_FireWall")
	if ch then
		AnimPlay.trail(ch, P.main, T + 0.15, 0.05)
	end
	Kit.after(0.08, function()
		gather(ch, "muzzle", P, T - 0.08, 1.4)
	end)
	Kit.after(T - 0.1, function() -- 긋는 줄을 따라 먼저 불씨 줄이 달려감
		Kit.emit(CFrame.lookAt((a + b) / 2, b), { tex = "spark", n = 40, box = V3(0.6, 0.3, (b - a).Magnitude), life = { 0.2, 0.35 }, size = { 0.6, 0 }, color = { P.hot, P.main }, bright = 2.4, le = 1, speed = { 5, 10 }, dir = "Top", spread = 30 })
	end)
	Kit.after(T, function()
		local d = b - a
		local len = d.Magnitude
		local side = if len > 0.1 then d.Unit:Cross(Vector3.yAxis) else Vector3.xAxis
		local n = math.max(8, math.floor(len / 0.8))
		for i = 0, n do
			local t = i / n
			Kit.after(t * 0.24, function()
				local p0 = a + d * t
				local g = Kit.ground(p0 + V3(0, 2, 0)) or p0
				local k = qrng:NextNumber(0.85, 1.2) * S
				local edge = math.min(t, 1 - t) < 0.08 -- 양 끝은 조금 낮게
				local kk = if edge then k * 0.75 else k
				if i % 3 == 0 and Detail.on() then -- 12-18 디테일 층(마법사 등급): 불기둥이 솟는 자리마다 위로 치솟는 바늘·달궈진 조각·불티
					Detail.needles(g + V3(0, 0.4, 0), V3(0, 1, 0), P, 6, { speed = 74, k = 0.9 * S, spread = 26 })
					Detail.glints(g + V3(0, 2.2 * kk, 0), P, 2, 1.2 * S, { size = 0.8, dur = 0.2, delay = 0.06 })
					Detail.motes(g + V3(0, 1, 0), V3(0, 1, 0), P, 5, { k = 1.0, clumps = if i % 6 == 0 then 1 else 0 })
					if mine and i % 6 == 0 then
						Detail.chips(g + V3(0, 0.5, 0), nil, P, 2, { hot = 1, size = 0.8, ground = g })
					end
				end
				-- ① 솟구침: 키 4배 불기둥이 땅을 뚫고 치솟음
				Skin.flicker("fire", SETS.flame, CFrame.new(g), V3(1.15 * kk, 4.0 * kk, 1.15 * kk), { P.main, P.main, P.main, P.deep, P.deep }, 0.36, 0.072, P, { origin = true, grow = 0.55 }) -- 12-18 질감 층
				-- ② 세 줄로 탐(가운데 높고 굵게 · 앞뒤 낮게) — 사이사이 키가 들쭉날쭉
				Kit.after(0.3, function()
					Skin.flicker("fire", SETS.flame, CFrame.new(g), V3(1.1 * kk, 2.4 * kk * qrng:NextNumber(0.85, 1.15), 1.1 * kk), { P.hot, P.main }, dur - 0.75, 0.07, P, { origin = true })
					Skin.flicker("fire", SETS.flame, CFrame.new(g + side * 0.7 * S), V3(0.75 * kk, 1.5 * kk, 0.75 * kk), { P.main, P.deep }, dur - 0.75, 0.08, P, { origin = true }, true)
					Skin.flicker("fire", SETS.flame, CFrame.new(g - side * 0.7 * S), V3(0.75 * kk, 1.5 * kk, 0.75 * kk), { P.main, P.deep }, dur - 0.75, 0.08, P, { origin = true }, true)
				end)
				Kit.after(dur - 0.45, function()
					Skin.flicker("fire", SETS.flame, CFrame.new(g), V3(0.7 * kk, 0.9 * kk, 0.7 * kk), { P.main, P.deep, P.deep }, 0.4, 0.08, P, { origin = true, grow = 0.4 }, true)
				end)
				if i % 2 == 0 then
					Kit.flicker(SETS.crown, CFrame.new(g), V3(0.7, 1.1, 0.7) * S, { P.hot, P.main, P.deep }, 0.3, 0.07, { origin = true, grow = 1.3 })
				end
				if St.on() then -- 12-18 겹 빛줄기(치솟는 불티)
					St.burst(6, function()
						return St.box(g + V3(0, 0.5, 0), V3(0.8, 0.3, 0.8)), St.cone(V3(0, 1, 0), 15) * St.rand(18, 28)
					end, { P = P, w = 0.1, lenT = 0.04, minLen = 0.4, maxLen = 0.9, life = { 0.3, 0.45 }, acc = V3(0, -20, 0), dots = 14 }) -- 12-18 저녁: 길고 흰 기둥처럼 보여 짧게
				else
					Kit.emit(g + V3(0, 0.5, 0), { tex = "spark", n = 8, box = V3(0.8, 0.3, 0.8), life = { 0.35, 0.55 }, size = { 0.5, 0 }, color = { P.hot, P.main }, bright = 2.4, le = 1, speed = { 18, 28 }, dir = "Top", spread = 15, orient = "VelocityParallel", squash = { 2, 1 } })
				end
				-- 12-18 저녁 사용자 「화염 벽 그래픽 질감이 따로 노는 듯」: 허리 높이(1.6S)에 크게(3~4S) 뜨던 흐린 불 그림이 메시 불꽃과 따로
				--   가로 띠처럼 보였고, 메시보다 늦게 꺼져 끝에 흐린 띠만 남았다 → 땅에서 메시 불꽃 사이로 핥고 올라가는 작은 불결로, 메시와 같이 꺼짐
				Kit.emit(g + V3(0, 0.3, 0), {
					tex = "flame", rate = 7, dur = dur - 0.75, box = V3(1.2 * S, 0.2, 1.2 * S), life = { 0.4, 0.6 }, size = { 1.4 * S, 2.4 * S, 0.5 * S }, color = { P.hot, P.main, P.deep },
					bright = 1.8, le = 0.7, speed = { 6, 10 }, dir = "Top", spread = 10, acc = V3(0, 8, 0), transp = { 0.15, 0.4, 1 }, rot = { -10, 10 },
				})
				if St.on() then -- 위로 휘말려 오르는 불티(겹 빛줄기)
					local sway = V3(qrng:NextNumber(-2, 2), 5, qrng:NextNumber(-2, 2))
					St.stream(6, dur - 0.3, function()
						return St.box(g + V3(0, 0.6, 0), V3(1.6, 0.4, 1.6)), St.cone(V3(0, 1, 0), 30) * St.rand(6, 12)
					end, { P = P, w = 0.11, lenT = 0.08, minLen = 0.4, maxLen = 1.0, life = { 0.8, 1.2 }, acc = sway, drag = 0.5, dots = 8 })
				else
					Kit.emit(g + V3(0, 0.6, 0), { -- 위로 휘말려 오르는 불티
						tex = "spark", rate = 8, dur = dur - 0.3, box = V3(1.6, 0.4, 1.6), life = { 0.8, 1.4 }, size = { 0.4, 0 }, color = { P.hot, P.main },
						bright = 2.4, le = 1, speed = { 6, 12 }, spread = 30, acc = V3(qrng:NextNumber(-2, 2), 5, qrng:NextNumber(-2, 2)), drag = 0.5, orient = "VelocityParallel",
					})
				end
				if i % 2 == 0 then
					Kit.emit(g + V3(0, 4.5 * S, 0), { -- 위로 피어오르는 그을음(12-18 저녁: 벽 위에 회색 구름 띠로 떠 있던 것 → 옅고 작게, 불과 같이 끝남)
						tex = "smoke_a", rate = 1.0, dur = dur - 1.0, box = V3(1.2, 0.5, 1.2), life = { 1.0, 1.4 }, size = { 2 * S, 3.5 * S }, color = P.dark, bright = 1, li = 0.5,
						transp = { 0.75, 1 }, speed = { 3, 4 }, acc = V3(0, 3, 0), spread = 20,
					})
					Layers.dustPuff(g, P, 1.6, 1)
				end
				if i % 3 == 1 then -- 달아오른 땅 틈(용암빛 균열)
					Layers.crack(g, P, 3.2 * S, math.deg(math.atan2(d.X, d.Z)), { grow = 0.1, life = 0.4, bright = 2.4, scarLife = dur + 0.6 })
				end
				Kit.floor("glow", g, 3 * S, P.main, { life = dur - 0.3, fadeIn = 0.1, fadeOut = 0.6, bright = 1.3, t0 = 0.45, z = 2 }) -- 12-18 저녁: 바닥 번짐 작고 옅게(흐린 주황 안개)
				Kit.floor("ig_crack_scar", g, 3.2 * S, P.dark, { life = dur + 1, fadeIn = 0.1, fadeOut = 0.9, t0 = 0.25, li = 1, z = 1 })
			end)
		end
		-- 타는 동안 아무 자리에서나 큰 불기둥이 치솟음(0.15초마다)
		for k = 0, math.floor((dur - 0.9) / 0.15) do
			Kit.after(0.45 + k * 0.15, function()
				local g = Kit.ground(a + d * qrng:NextNumber(0.05, 0.95) + V3(0, 2, 0)) or a
				local h = qrng:NextNumber(3.6, 5.2) * S
				Skin.flicker("fire", SETS.flame, CFrame.new(g), V3(1.0 * S, h, 1.0 * S), { P.hot, P.main, P.main, P.deep }, 0.3, 0.075, P, { origin = true, grow = 0.7 })
				Kit.emit(g + V3(0, 0.4, 0), { tex = "flame", n = 2, life = { 0.4, 0.55 }, size = { 1.8 * S, 3 * S, 0.8 * S }, color = { P.hot, P.main, P.deep }, bright = 2, le = 0.7, speed = { 10, 14 }, dir = "Top", spread = 8, acc = V3(0, 12, 0), transp = { 0.1, 0.4, 1 } }) -- 12-18 저녁: 땅에서 솟게(흐린 큰 덩이 → 불결)
				Kit.emit(g + V3(0, 1.2, 0), { tex = "spark", n = 8, box = V3(0.6, 0.3, 0.6), life = { 0.35, 0.6 }, size = { 0.45, 0 }, color = { P.hot, P.main }, bright = 2.4, le = 1, speed = { 20, 30 }, dir = "Top", spread = 12, orient = "VelocityParallel", squash = { 2, 1 } })
			end)
		end
		local mid = (a + b) / 2
		if len > 0.5 then -- 12-18 질감 층: 벽 전체를 따라 진짜 불길 그림·불씨·그을음이 계속 피어오름
			Kit.after(0.3, function()
				Skin.aura("fire", CFrame.lookAt(mid + V3(0, 1.0 * S, 0), b + V3(0, 1.0 * S, 0)), V3(1.4 * S, 1.6 * S, len), P, dur - 1.05, math.clamp(len / 8, 0.8, 2) * (if mine then 0.8 else 0.5)) -- 12-18 저녁: 메시 불꽃과 같이 꺼지게
			end)
		end
		local lp = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = CFrame.new(mid + V3(0, 2.5, 0)) })
		local l = Instance.new("PointLight")
		l.Color = Kit.tone(P.main)
		l.Range = len * 0.9 + 8
		l.Brightness = 2.2
		l.Shadows = false
		l.Parent = lp
		Kit.run(dur, function(alpha, t) -- 불빛이 일렁임
			l.Brightness = (2 + 0.7 * math.noise(t * 7, 0.5)) * (if alpha > 0.88 then (1 - alpha) / 0.12 else 1)
		end)
		Kit.kill(lp, dur + 0.1)
		Layers.distort(mid + V3(0, 2, 0), P, len * 0.7, dur * 0.8)
		Kit.floor("ig_ring", Kit.ground(mid + V3(0, 2, 0)) or mid, len * 1.1, P.main, { life = 0.3, from = 0.3, grow = 1, fadeOut = 0.16, bright = 1.8, z = 3 })
		Sfx.layer("rise", mid, { vol = 0.9, mine = mine })
		Sfx.layer("boom", mid, { pitch = 1.3, vol = 0.5, mine = mine })
		shake(mine, mid, 0.14 * math.min(S, 1.6))
	end)
end

---------------------------------------------------------------- 연쇄 번개
-- 치켜든 지팡이 머리에 번개가 감기다 → 왼손 끝에서 첫 대상으로 → 대상끼리 튕김. 줄기 = 번개 메시(굵은 꺾임) + 꺾인 빛줄 두 겹 + 갈래 + 닿는 곳 번쩍
H.M_Chain = function(e, mine, ch)
	local P = Layers.PAL.storm
	if mine then
		AnimPlay.skill("M_Chain")
	end
	local T = at("M_Chain")
	gather(ch, "muzzle", P, T, 1.3)
	for k = 0, 4 do -- 지팡이 머리에 감기는 작은 번개
		Kit.after(T * (0.12 + k * 0.17), function()
			local m = muzzle(ch, e.pos + V3(0, 3, 0))
			local o = V3(qrng:NextNumber(-1, 1), qrng:NextNumber(-1, 1), qrng:NextNumber(-1, 1)).Unit * 1.1
			Kit.bolt(m + o, m - o * 0.6, P.deep, 0.07, 0.3, 0.1, 2)
		end)
	end
	Kit.after(T, function()
		local lh = partPos(ch, "LeftHand", e.pos)
		castCircle(lh, flatDir(e), P, 2.4, 0.26)
		Kit.bolt(muzzle(ch, lh + V3(0, 2, 0)), lh, P.main, 0.06, 0.5, 0.12, 2) -- 지팡이 머리에서 왼손으로 옮겨 붙는 번개
		Layers.sparks(lh, P, 8, 16)
	end)
end

H.M_ChainHop = function(e, mine)
	local P = Layers.PAL.storm
	local a, b = e.a, e.b
	if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then
		return
	end
	local src = e.src
	if (e.i or 0) == 0 and typeof(src) == "Instance" and src:IsA("Player") and src.Character then
		a = partPos(src.Character, "LeftHand", a)
		mine = src == player
	end
	local tgt = e.target
	local tr = typeof(tgt) == "Instance" and (tgt:FindFirstChild("HumanoidRootPart") or (tgt:IsA("Model") and tgt.PrimaryPart))
	if tr and tr:IsA("BasePart") then
		b = tr.Position
	end
	local d = b - a
	local len = d.Magnitude
	if len < 0.5 then
		return
	end
	local S = e.fxk or 1
	-- 번개 메시(높이 4 → 길이 맞춤): 세 모양을 바꿔 끼우며 깜빡임
	local base = CFrame.lookAt(a, b) * CFrame.Angles(math.rad(-90), 0, 0)
	Kit.flicker(SETS.bolt, function()
		return base * CFrame.Angles(0, qrng:NextNumber(0, 6), 0)
	end, V3(0.55 * S, len / 4, 0.55 * S), { P.hot, P.main, P.deep }, 0.2, 0.05, { origin = true, spin = false })
	Kit.bolt(a, b, P.deep, 0.16 * S, 1.0 * S, 0.24, 3)
	Kit.bolt(a, b, P.main, 0.06 * S, 1.4 * S, 0.18, 2)
	for _ = 1, 2 do -- 갈래
		local m = a + d * qrng:NextNumber(0.3, 0.7)
		local f = m + V3(qrng:NextNumber(-1, 1), qrng:NextNumber(-0.6, 1), qrng:NextNumber(-1, 1)).Unit * qrng:NextNumber(1.2, 2.2)
		Kit.bolt(m, f, P.main, 0.05, 0.5, 0.14, 2)
	end
	Kit.board("glow", b, 3.4 * S, P.main, { life = 0.16, from = 0.6, grow = 1.3, fadeOut = 0.1, bright = 2 })
	Kit.board(rcName("glint", 7), b, 3.6 * S, P.hot, { life = 0.12, from = 0.6, grow = 1.3, rot = qrng:NextNumber(0, 90), fadeOut = 0.08, bright = 2.4 })
	Kit.board("burst_star", b, 3.2 * S, P.main, { life = 0.16, flip = true, bright = 2.4, double = true })
	Layers.sparks(b, P, 10, 24)
	-- v5 웅장: 하늘에서 같이 내리꽂는 번개 + 빛기둥 + 타격 + 바닥 충격파
	Kit.bolt(b + V3(qrng:NextNumber(-3, 3), 14 * S, qrng:NextNumber(-3, 3)), b, P.main, 0.12 * S, 1.6 * S, 0.22, 3)
	Kit.bolt(b + V3(qrng:NextNumber(-3, 3), 14 * S, qrng:NextNumber(-3, 3)), b, P.hot, 0.05 * S, 1.2 * S, 0.16, 2)
	Kit.board("ig_streak", b + V3(0, 2 * S, 0), 6 * S, P.main, { life = 0.35, from = 0.6, grow = 1.2, fadeOut = 0.22, bright = 3 })
	Layers.impact(b, P, 1.1 * S, 2)
	LX.burst(b, 0.36 * S, P, "storm", { amt = 0.6, zb = 2 }) -- 12-17 번개가 꽂힌 몸에 LX 터짐(번개 보라)
	Kit.flicker(SETS.bolt, function() -- 가운데 흰 심지 번개 한 줄 더(굵기)
		return base * CFrame.Angles(0, qrng:NextNumber(0, 6), 0)
	end, V3(0.3, len / 4, 0.3), P.hot, 0.14, 0.035, { origin = true, spin = false })
	Kit.board("ig_ring", b, 4.2, P.main, { life = 0.22, from = 0.3, grow = 1, fadeOut = 0.12, bright = 2 })
	for k = 0, 5 do -- 맞은 몸을 타고 기어다니는 잔 번개
		Kit.after(k * 0.06, function()
			local c = if tr and tr:IsA("BasePart") and tr.Parent then tr.Position else b
			local o1 = V3(qrng:NextNumber(-1, 1), qrng:NextNumber(-1.3, 1.3), qrng:NextNumber(-1, 1)).Unit * qrng:NextNumber(0.7, 1.4)
			local o2 = V3(qrng:NextNumber(-1, 1), qrng:NextNumber(-1.3, 1.3), qrng:NextNumber(-1, 1)).Unit * qrng:NextNumber(0.7, 1.4)
			Kit.bolt(c + o1, c + o2, if k % 2 == 0 then P.main else P.hot, 0.05, 0.6, 0.1, 1)
		end)
	end
	local gbt = Kit.ground(b + V3(0, 1, 0), 6)
	if gbt then -- 발밑 그을음 + 번쩍 + 충격파
		Layers.shock(gbt, P, 2.6 * S)
		Kit.floor("ig_crack_scar", gbt, 3, P.dark, { life = 1.4, fadeIn = 0.05, fadeOut = 0.8, li = 1, z = 1 })
		Kit.floor("glow", gbt, 3.6, P.main, { life = 0.3, from = 0.6, grow = 1.2, fadeOut = 0.18, bright = 2, z = 2 })
	end
	Kit.flash(b, P.main, 10, 0.12, 1.2)
	Sfx.layer("chain", b, { pitch = 1.6, vol = 0.6, mine = mine })
	if (e.i or 0) == 0 then
		Kit.board("glow", a, 2.4, P.hot, { life = 0.12, from = 0.6, grow = 1.2, fadeOut = 0.08, bright = 2 })
		shake(mine, b, 0.07)
	end
end

---------------------------------------------------------------- 중력장
-- v4(12-16 밤 「토네이도 같다 — 보라 영역 안에서 짓눌리는 분위기」): 보라 반구 막 + 머리 위에서 천천히 내려오는 마법진 + 위에서 쏟아지는 압력 결 +
--   0.4초마다 떨어져 바닥을 누르는 고리(쿵) + 바닥에 박혀 가라앉는 돌 + 넓어지는 균열 → 끝에 마법진이 바닥에 쾅. (이전: 움켜쥐는 순간 과녁 바닥에 마법진 + 돌아가는 소용돌이 바닥 그림 + 가운데 검은 핵 · 감겨 도는 회오리 띠(메시) + 빨려 드는 입자 · 조여 드는 고리
H.M_Gravity = function(e, mine, ch)
	local P = Layers.PAL.void
	if mine then
		AnimPlay.skill("M_Gravity")
	end
	local c = e.target
	if typeof(c) ~= "Vector3" then
		return
	end
	local S = e.fxk or 1
	local r = (e.r or 6) * S
	local dur = e.dur or 2
	local g = Kit.ground(c + V3(0, 2, 0)) or c
	local T = at("M_Gravity")
	Kit.after(0.12, function()
		gather(ch, "muzzle", P, T - 0.12, 1.6)
		gather(ch, "LeftHand", P, T - 0.12, 1.1)
	end)
	Kit.floor("circle_warn", g, (e.r or 6) * 2, P.main, { life = T, from = 1.25, grow = 0.8, fadeIn = 0.1, bright = 1.2, t0 = 0.5, z = 2 }) -- 예고 원은 실제 판정 크기
	Kit.after(T, function()
		Layers.core(g + V3(0, 1, 0), P, 0.5, mine, { stop = 0.05, h = 1, flare = 0.4, light = 0.4, ground = false })
		-- ① 보라 영역: 반구 막(일렁이는 겉막 + 안을 어둡게 물들이는 속막)이 땅에서 부풀어 덮음
		local dome = Kit.part({ Shape = Enum.PartType.Ball, Size = V3(1, 1, 1) * r * 0.4, Color = P.main, Material = Enum.Material.ForceField, Transparency = 0.05, CFrame = CFrame.new(g) })
		local orb = if Skin.on() then Skin.orb(P, r * 2, { t = 0.1 }) else nil -- 12-18 질감 층: 민 공 하나 → 일렁이는 구 두 겹 + 육각 격자 두 벌(반대로 돎)
		if orb then
			dome.Transparency = 1
			orb.set(CFrame.new(g), 0.2)
		end
		Skin.field("void", g, r, P, dur, { mine = mine }) -- 12-18 바닥 장(빨려 드는 결·떨어지는 가루·마법진 두 겹)
		local shade = Kit.part({ Shape = Enum.PartType.Ball, Size = V3(1, 1, 1) * r * 0.4, Color = P.deep, Material = Enum.Material.SmoothPlastic, Transparency = 0.8, CFrame = CFrame.new(g) })
		Kit.tween(dome, 0.25, { Size = V3(1, 1, 1) * r * 2 }, Enum.EasingStyle.Back)
		Kit.tween(shade, 0.25, { Size = V3(1, 1, 1) * r * 1.97 }, Enum.EasingStyle.Back)
		-- ② 바닥: 짙은 보라 얼룩 + 마법진 + 가운데 꺼진 듯한 검보라 + 점점 넓어지는 균열
		Kit.floor("blot", g, r * 2.1, P.dark, { life = dur + 0.4, fadeIn = 0.1, fadeOut = 0.3, t0 = 0.2, z = 1 })
		Kit.floor("circle_rune", g, r * 2.05, P.main, { life = dur, from = 1.1, grow = 1, fadeIn = 0.08, fadeOut = 0.25, spin = -40, bright = 1.8, z = 3 })
		Kit.floor("glow", g, r * 1.1, P.deep, { life = dur, fadeIn = 0.1, fadeOut = 0.2, bright = 1.6, t0 = 0.2, z = 2 })
		Layers.crack(g, P, r * 0.9, nil, { grow = 0.12, life = 0.5, bright = 2, scarLife = dur + 0.6 })
		Kit.after(dur * 0.5, function()
			Layers.crack(g, P, r * 1.5, nil, { grow = 0.12, life = 0.5, bright = 2, scarLife = dur * 0.5 + 0.8 })
		end)
		-- ③ 머리 위에서 내리누르는 큰 마법진(천천히 내려옴 → 끝에 바닥에 쾅)
		local plate = Kit.plane("circle_rune", CFrame.new(g + V3(0, r * 0.9, 0)), r * 1.8, P.main, { life = dur, fadeIn = 0.15, fadeOut = 0.05, spin = 70, bright = 2.2, double = true })
		local plate2 = Kit.plane(rcName("ring", 16), CFrame.new(g + V3(0, r * 0.9, 0)), r * 2, P.hot, { life = dur, fadeIn = 0.15, fadeOut = 0.05, spin = -120, bright = 2, double = true, t0 = 0.3 })
		-- ④ 위에서 아래로 쏟아져 내리꽂히는 압력 결
		local press = nil
		if St.on() then -- 12-18 겹 빛줄기(내리누르는 결 하나하나가 번짐·몸·심지·가루 네 겹, 바닥에 꽂히면 반짝)
			local h = St.stream(34, dur, function()
				return St.disk(g + V3(0, r * 0.85, 0), r * 0.75), V3(0, -St.rand(r * 3, r * 3.6), 0)
			end, { P = P, w = 0.13 * math.min(S, 1.4), len = 3.4 * math.min(S, 1.4), life = { 0.4, 0.4 }, land = g.Y + 0.1, landFx = 0.5, dots = 20 })
			press = { Parent = true, Destroy = function()
				h.stop()
			end }
		else
			press = Kit.emit(g + V3(0, r * 0.85, 0), {
				tex = "windline", rate = 45, dur = dur, box = V3(r * 1.5, 0.5, r * 1.5), dir = "Bottom", spread = 0, life = { 0.18, 0.26 }, size = { 3.2 * S, 1 },
				color = { P.hot, P.main }, bright = 2, le = 0.6, speed = { r * 3, r * 3.6 }, orient = "VelocityParallel", rot = { 90, 90 }, transp = { 0.15, 1 },
			})
		end
		-- ⑤ 바닥에 박혀 짓눌리는 돌 부스러기(점점 가라앉으며 기울어짐)
		for i = 1, 9 do
			local ang = i / 9 * math.pi * 2 + qrng:NextNumber(-0.3, 0.3)
			local p = g + V3(math.cos(ang), 0, math.sin(ang)) * r * qrng:NextNumber(0.25, 0.85)
			local m = Kit.mesh(SETS.rock[qrng:NextInteger(1, 3)], CFrame.new(p + V3(0, 0.15, 0)) * CFrame.Angles(0, qrng:NextNumber(0, 6), 0), qrng:NextNumber(0.25, 0.45) * S, P.rock, { material = Enum.Material.Slate })
			if m then
				Kit.tween(m, dur, { CFrame = CFrame.new(p - V3(0, 0.35, 0)) * CFrame.Angles(qrng:NextNumber(-0.4, 0.4), qrng:NextNumber(0, 6), qrng:NextNumber(-0.4, 0.4)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				Kit.tween(m, 0.2, { Transparency = 1 }, nil, nil, dur)
				Kit.kill(m, dur + 0.25)
			end
		end
		-- ⑥ 쿵 쿵 — 0.4초마다 위에서 고리가 떨어져 바닥을 누름: 바닥 충격 + 옆으로 밀려나는 먼지 + 화면 살짝
		for k = 0, math.floor((dur - 0.2) / 0.4) do
			Kit.after(0.1 + k * 0.4, function()
				local rp = Kit.plane("ig_ring", CFrame.new(g + V3(0, r * 0.8, 0)), r * 1.6, P.main, { life = 0.22, bright = 2, double = true, fadeOut = 0.05 })
				if rp then
					Kit.tween(rp, 0.18, { CFrame = Kit.planeCF(CFrame.new(g + V3(0, 0.25, 0))) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				end
				Kit.after(0.18, function()
					Kit.floor("ig_ring", g, r * 2, P.hot, { life = 0.3, from = 0.55, grow = 1.05, fadeOut = 0.2, bright = 2.2, z = 5 })
					if orb then
						orb.pulse(P)
					end
					Kit.emit(g + V3(0, 0.4, 0), { tex = if Skin.on() then "glow" else "smoke_b", n = 8, shape = "Cylinder", inout = "Outward", box = V3(r * 0.6, 0.3, r * 0.6), life = { 0.4, 0.6 }, size = { 2.5 * S, 4 * S }, color = P.dust, bright = 1, li = 0.5, transp = { 0.45, 1 }, speed = { r * 2, r * 2.6 }, drag = 3 })
					shake(mine, g, 0.05)
				end)
			end)
		end
		if St.on() then -- 바닥을 쓸며 가운데로 빨려 드는 결(겹 빛줄기)
			St.stream(14, dur - 0.1, function()
				local p, out = St.rim(g + V3(0, St.rand(0.3, 0.7), 0), r)
				return p, -out * St.rand(r * 1.6, r * 2)
			end, { P = P, w = 0.14 * math.min(S, 1.4), lenT = 0.1, maxLen = 2.6 * math.min(S, 1.4), life = { 0.4, 0.48 }, dots = 18, dotAcc = V3(0, -1, 0) })
		else
			Kit.emit(g + V3(0, 0.5, 0), { -- 바닥을 쓸며 가운데로 빨려 드는 결
				tex = "windline", rate = 14, dur = dur - 0.1, shape = "Cylinder", inout = "Inward", box = V3(r * 2, 0.4, r * 2), life = { 0.4, 0.5 },
				size = { 2.4 * S, 1 }, color = P.main, bright = 1.4, le = 0.5, speed = { r * 1.6, r * 2 }, orient = "VelocityParallel", transp = { 0.3, 1 },
			})
		end
		local l = Instance.new("PointLight")
		l.Color = Kit.tone(P.main)
		l.Range = r * 2.2
		l.Brightness = 1.8
		l.Shadows = false
		l.Parent = shade
		local t0 = os.clock()
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local t = os.clock() - t0
			if t > dur then
				conn:Disconnect()
				for _, b in { dome, shade } do
					Kit.tween(b, 0.12, { Transparency = 1, Size = b.Size * 1.08 })
					Kit.kill(b, 0.15)
				end
				if orb then
					orb.fade(0.12)
				end
				if press and press.Parent then
					(press :: any):Destroy()
				end
				return
			end
			local u = t / dur
			local y = 2.2 + (r * 0.9 - 2.2) * (1 - u * u) -- 처음엔 천천히, 끝으로 갈수록 빨리 내려옴
			for _, p in { plate, plate2 } do
				if p and p.Parent then
					p.CFrame = Kit.planeCF(CFrame.new(g + V3(0, y, 0)))
				end
			end
			if orb then
				orb.set(CFrame.new(g), math.min(1, 0.2 + t / 0.25 * 0.8))
			else
				dome.Transparency = 0.05 + 0.08 * math.sin(t * 10)
			end
		end)
		Layers.distort(g + V3(0, 1.5, 0), P, r * 1.4, dur)
		Sfx.layer("rumble", g, { vol = 0.8, mine = mine })
	end)
end

-- 끝: 내리누르던 마법진이 바닥에 쾅 — 보라 막이 터지고 크게 꺼짐
H.M_GravityEnd = function(e, mine)
	local P = Layers.PAL.void
	local r = (e.r or 6) * (e.fxk or 1)
	local g = Kit.ground(e.pos + V3(0, 2, 0)) or e.pos
	Kit.floor("circle_rune", g, r * 2.2, P.hot, { life = 0.35, from = 1, grow = 1.1, fadeOut = 0.25, bright = 2.4, z = 6 })
	Layers.impact(g + V3(0, 1, 0), P, r * 0.5, 3)
	Detail.hit(g + V3(0, 1.2, 0), nil, P, 3, { mine = mine, tier = 2, s = math.clamp(r / 6, 0.9, 1.6) }) -- 12-18 디테일 층(마법사 등급): 짓눌려 터지는 순간
	Detail.ground(g, nil, P, 2, { mine = mine, chips = 5 })
	LX.burst(g + V3(0, 1.2, 0), 0.09 * r, P, "storm", { amt = 0.8, zb = 2 }) -- 12-17 짓눌려 터지는 순간 LX 터짐(보라 — void 에 가장 가까운 storm 그림)
	Skin.flicker("energy", SETS.shell, CFrame.new(g + V3(0, 0.6, 0)), r * 0.55, { P.hot, P.main, P.deep }, 0.15, 0.05, P, { tumble = true, grow = 1.6 }) -- 12-18 질감 층
	Layers.shock(g, P, r * 1.3)
	Skin.field("void", g, r * 1.1, P, 0.7, { mine = mine, k = 0.6 })
	Layers.crack(g, P, r * 1.7, nil, { grow = 0.1, life = 0.5, bright = 2.4, scarLife = 1.8 })
	Layers.dustSkirt(g, P, 0.9, 12, { r0 = r * 0.4 })
	Kit.emit(g + V3(0, 0.5, 0), { tex = "runes", n = 16, shape = "Cylinder", box = V3(r * 1.6, 0.5, r * 1.6), life = { 0.5, 0.8 }, size = { 0.9, 0.3 }, color = P.main, bright = 1.8, le = 0.6, speed = { 3, 6 }, acc = V3(0, 4, 0), transp = { 0, 1 } })
	Layers.distort(g + V3(0, 1, 0), P, r * 2.2, 0.35)
	Sfx.layer("boom", g, { pitch = 0.75, vol = 0.95, mine = mine })
	shake(false, g, 0.22 * math.min(e.fxk or 1, 1.6))
end

---------------------------------------------------------------- 마력 보호막
-- 왼손을 펼치는 순간 발밑 마법진 → 몸을 감싸는 막(일렁이는 구) + 그 위를 도는 육각 무늬 판들 + 가끔 흐르는 반짝이. 깨지면 조각이 흩어짐
H.M_Shield = function(e, mine, ch)
	local P = Layers.PAL.arcane
	if mine then
		AnimPlay.skill("M_Shield")
	end
	Kit.after(0.05, function()
		gather(ch, "LeftHand", P, at("M_Shield") - 0.05, 1.3)
	end)
end

H.M_ShieldOn = function(e, mine, ch)
	local P = Layers.PAL.arcane
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end
	local dur = e.dur or 6
	-- 12-23 사용자 「캐릭터 주변에 좀 작은 구로 돌게, 좀 더 연한 느낌 — 너무 진함」: 7 → 5.6칸, 막은 훨씬 옅게, 큰 고리·발밑 마법진은 뺌
	--   시안 A(작고 옅은 막) 확정 — B(작은 구 셋이 돎)는 뺌
	local size = 5.6 * math.min(e.fxk or 1, 1.2)
	local g = Kit.ground(root.Position) or (root.Position + FEET)
	Kit.floor("circle_rune", g, 5, P.main, { life = 0.5, from = 0.4, grow = 1, spin = 200, fadeIn = 0.04, fadeOut = 0.3, bright = 1.6, t0 = 0.3, z = 4 })
	local ball = Kit.part({ Shape = Enum.PartType.Ball, Size = V3(1, 1, 1), Color = P.main, Transparency = 0.7, CFrame = root.CFrame })
	ball.Material = Enum.Material.ForceField
	local inner = Kit.part({ Shape = Enum.PartType.Ball, Size = V3(1, 1, 1), Color = P.deep, Transparency = 0.9, CFrame = root.CFrame })
	Kit.tween(ball, 0.2, { Size = V3(size, size, size) }, Enum.EasingStyle.Back)
	Kit.tween(inner, 0.2, { Size = V3(size * 0.97, size * 0.97, size * 0.97) }, Enum.EasingStyle.Back)
	Kit.board("ig_ring", root.Position, size * 1.4, P.hot, { life = 0.25, from = 0.3, grow = 1, fadeOut = 0.12, bright = 2 })
	Detail.hit(root.Position, nil, P, 2, { mine = mine, tier = 2, s = size / 7, r = size * 0.42 }) -- 12-18 디테일 층(마법사 등급): 막이 펴지는 순간 겉면에서 튀는 바늘·반짝·떠오르는 티끌
	-- 12-18 질감 층: 육각 판 12장(스티커) → 일렁이는 구 두 겹 + 육각 격자 구 두 벌(블렌더, 반대로 돎)
	local orb = if Skin.on() then Skin.orb(P, size, if mine then { t = 0.84, shell = 0.94, hexT = 0.8, deepT = 0.92 } else { t = 0.78, shell = 0.9, hexT = 0.72, deepT = 0.88 }) else nil -- 막 너머가 보이게 옅게(진하면 파란 공) · 12-18 저녁: 내 화면에선 더 옅게(카메라 앞을 통째로 가림)
	if orb then
		ball.Transparency = 1
		inner.Transparency = 1
		orb.set(root.CFrame, 0.1)
	end
	-- 육각 무늬 판 12장(구 겉면에 붙어 천천히 돎, 하나씩 깜빡임)
	local hexes = {}
	for i = 1, (if orb then 0 else 12) do
		local yaw = (i % 6) / 6 * math.pi * 2 + (if i > 6 then math.pi / 6 else 0)
		local pitch = if i > 6 then -0.45 else 0.35
		local hp = Kit.plane("hex", CFrame.new(), 2.4, P.main, { life = dur + 0.2, from = 0.2, grow = 1, fadeIn = 0.15, fadeOut = 0.2, bright = 1.6, t0 = 0.45, double = true })
		if hp then
			table.insert(hexes, { p = hp, yaw = yaw, pitch = pitch })
		end
	end
	local inside = Kit.emit(root.CFrame, {
		tex = "runes", rate = 2.5, dur = dur, box = V3(3, 0.5, 3), life = { 0.8, 1.1 }, size = { 0.6, 0.2 }, color = P.main, bright = 1.8, le = 0.6,
		speed = { 1, 2 }, acc = V3(0, 2, 0), transp = { 0.2, 1 },
	})
	Sfx.layer("metal", root.Position, { pitch = 1.6, vol = 0.6, mine = mine })
	local t0 = os.clock()
	local conn
	local nextTw, nextPulse = 0, 0.6
	local function close(broke: boolean)
		conn:Disconnect()
		local p = ball.Position
		if broke then
			Skin.flicker("energy", SETS.shell, CFrame.new(p), size * 0.42, { P.hot, P.main, P.deep }, 0.15, 0.05, P, { tumble = true, grow = 1.4 })
			Kit.emit(p, { tex = "twinkle", n = 30, shape = "Sphere", style = "Surface", box = V3(size, size, size), life = { 0.35, 0.6 }, size = { 0.7, 0 }, color = { P.hot, P.main }, bright = 2, le = 0.8, speed = { 6, 12 }, drag = 2 })
			Kit.board("ig_ring", p, size * 1.6, P.main, { life = 0.3, from = 0.5, grow = 1, fadeOut = 0.15, bright = 2 })
			Sfx.layer("crack", p, { pitch = 1.5, vol = 0.8, mine = mine })
		end
		for _, h in hexes do
			if h.p.Parent then
				h.p:Destroy()
			end
		end
		if inside and inside.Parent then
			inside:Destroy()
		end
		Kit.tween(ball, 0.2, { Transparency = 1, Size = V3(size * 1.15, size * 1.15, size * 1.15) })
		Kit.tween(inner, 0.2, { Transparency = 1 })
		if orb then
			orb.fade(0.2)
		end
		Kit.kill(ball, 0.25)
		Kit.kill(inner, 0.25)
	end
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local marker = ch:FindFirstChild("MagicShield")
		if not root.Parent or t > dur + 0.3 or (t > 0.4 and not marker) then
			close(root.Parent ~= nil and t < dur - 0.1)
			return
		end
		ball.CFrame = root.CFrame * CFrame.Angles(0, t * 0.8, 0)
		inner.CFrame = root.CFrame
		if orb then
			orb.set(root.CFrame, math.min(1, 0.1 + t / 0.2 * 0.9))
		end
		if not orb then
			inner.Transparency = 0.94 + 0.03 * math.sin(t * 4)
		end
		local R = size * 0.5 * math.min(1, t / 0.2)
		for _, h in hexes do
			local cf = CFrame.new(root.Position) * CFrame.Angles(0, h.yaw + t * 0.6, 0) * CFrame.Angles(h.pitch, 0, 0) * CFrame.new(0, 0, -R)
			h.p.CFrame = Kit.planeCF(cf * CFrame.Angles(math.rad(-90), 0, 0))
		end
		if inside and inside.Parent then
			inside.CFrame = CFrame.new(root.Position + V3(0, -1.6, 0))
		end
		if t >= nextPulse and t < dur - 0.3 then -- 막이 숨 쉬듯 한 번씩 물결
			nextPulse = t + 1.6
			if orb then
				orb.pulse(P)
			end
		end
		if t >= nextTw then -- 막 겉을 따라 흐르는 반짝
			nextTw = t + 0.3
			local d = V3(qrng:NextNumber(-1, 1), qrng:NextNumber(-0.6, 1), qrng:NextNumber(-1, 1)).Unit
			Kit.board("twinkle", root.Position + d * R, 0.9, P.hot, { life = 0.2, from = 0.3, grow = 1, fadeOut = 0.12, bright = 2 })
		end
	end)
end

---------------------------------------------------------------- 비전 광선
-- 두 손으로 당겨 모았다가 → 지팡이 머리 앞 마법진에서 광선: 로블록스 Beam 세 겹(심지 · 흐르는 결 · 바깥 번짐, 무늬가 앞으로 흐름) +
--   광선을 따라 앞으로 밀려가는 룬 고리 + 끝에 계속 터지는 타격 · 불티 · 빛
-- 지금 조준점(화면 가운데 또는 포인터가 가리키는 땅) — 비전 광선이 쏘는 동안 계속 따라감
local function liveAim(ch: Model): Vector3
	local dev = workspace:GetAttribute("DevAim") -- 시연 녹화용(스튜디오에서만 넣음)
	if typeof(dev) == "Vector3" then
		return dev
	end
	local ray = ShoulderCamera.aimRay()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { ch, Kit.folder(), workspace:FindFirstChild("CombatFX"), workspace:FindFirstChild("Monsters") }
	local r = workspace:Raycast(ray.Origin, ray.Direction.Unit * 120, params)
	return if r then r.Position else ray.Origin + ray.Direction.Unit * 60
end
H.M_Beam = function(e, mine, ch)
	local P = Layers.PAL.arcane
	local dur = tonumber(e.dur) or 2
	local W = e.fxk or 1
	local T = at("M_Beam")
	local BEAM = Jobs.BEAM
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not (ch and root and root:IsA("BasePart")) then
		return
	end
	local track
	if mine then
		track = AnimPlay.skill("M_Beam")
		if track and dur > 2.1 then -- 각성(3초): 머리 위 버팀을 광선 끝까지 늘림(버팀 구간만 느리게)
			task.delay(0.36, function()
				if track.IsPlaying then
					track:AdjustSpeed(2.0 / dur)
				end
			end)
		end
	end
	SkillFxLX.warmLance() -- 남이 쏘는 걸 볼 때도 모으는 동안 그림을 불러 둠(내 직업이 마법사면 이미 불러 둔 상태)
	gather(ch, "muzzle", P, T, 1.8)
	for k = 0, 2 do -- 당겨 모을 때 바깥에서 빨려 드는 속도선
		Kit.after(T * (0.2 + k * 0.25), function()
			Layers.converge(muzzle(ch, e.pos + V3(0, 3, 0)), P, 2.6, 12)
		end)
	end
	local rank5 = (tonumber(e.rank) or 1) >= 5
	local lanes = if rank5 then BEAM.lanes else { BEAM.lanes[1] }
	-- 조준점: 내 것이면 화면에서 바로, 남의 것이면 서버가 적어 주는 캐릭터 속성 — 둘 다 부드럽게 따라감
	local function clampAim(p: Vector3): Vector3
		local off = V3(p.X - root.Position.X, 0, p.Z - root.Position.Z)
		local d = if off.Magnitude > 0.5 then off.Unit else flatDir(e)
		return root.Position + d * math.clamp(off.Magnitude, BEAM.min, BEAM.range)
	end
	local first = ch:GetAttribute("BeamAim")
	local aim = clampAim(if mine then liveAim(ch) elseif typeof(first) == "Vector3" then first else e.pos + flatDir(e) * 30)
	local started = os.clock()
	local fired = false
	local rays = {}
	local nextSend, nextRing, nextHit, nextCircle, nextBlast, nextStreak = 0, 0, 0, 0, 0.05, 0
	local blastN = 0
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	do
		local ex: { any } = { Kit.folder(), workspace:FindFirstChild("CombatFX"), workspace:FindFirstChild("Monsters") }
		for _, pl in Players:GetPlayers() do
			if pl.Character then
				table.insert(ex, pl.Character)
			end
		end
		params.FilterDescendantsInstances = ex
	end

	-- 머리 위 마법진 자리: 천장이 낮으면 그 아래로(땅굴·탑 안)
	local gateY = BEAM.gate
	do
		local up = workspace:Raycast(root.Position, V3(0, BEAM.gate + 3, 0), params)
		if up then
			gateY = math.clamp(up.Distance - 3, 5.4, BEAM.gate)
		end
	end
	local feed: Beam? = nil -- 지팡이 머리 → 마법진으로 차오르는 빛
	local feedA: BasePart? = nil
	local feedB: BasePart? = nil

	-- 광선 한 줄 만들기: 심지·몸·번짐 세 겹 + 휘감는 촉수 둘 + 닿는 자리 불티
	local function build(idx: number, lane)
		local w = W * (if idx == 1 then 1 else 0.88)
		local pa = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = root.CFrame })
		local pb = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = root.CFrame })
		local function beam(tex: string, width: number, c0: Color3, c1: Color3, tr: number, speed: number, le: number, len: number?)
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Parent, a1.Parent = pa, pb
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = a0, a1
			b.Texture = VfxAssets.tex[tex].id
			b.TextureMode = Enum.TextureMode.Wrap
			b.TextureLength = len or 4
			b.TextureSpeed = speed
			b.Width0, b.Width1 = 0, 0
			b.FaceCamera = true
			b.Segments = 12
			b.Color = ColorSequence.new(Kit.tone(c0), Kit.tone(c1))
			-- 12-23 사용자 「나가는 곳에서 광선 끝이 일자로 평면처럼 보인다」: 양 끝은 투명에서 스며 나오게(잘린 모서리가 안 보임)
			b.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.035, 1 - (1 - tr) * 0.45), NumberSequenceKeypoint.new(0.1, tr),
				NumberSequenceKeypoint.new(0.94, tr), NumberSequenceKeypoint.new(1, 1),
			})
			b.LightEmission = le
			b.LightInfluence = 0
			b.Brightness = 2
			b.Parent = pa
			return b, a0, a1
		end
		local R = { lane = lane, w = w, pa = pa, pb = pb, main = idx == 1, tw = {}, beams = {
			{ beam("beam_soft", 1.4, P.hot, P.main, 0, 3, 0.6), 1.4 },
			{ beam("beam_energy", 2.4, P.main, P.deep, 0.15, 7, 0.5), 2.4 },
			{ beam("beam_energy", 3, P.deep, P.dark, 0.3, 11, 0, 6), 3.1 }, -- 겉을 감싸 흐르는 짙은 파란 결(처음부터 끝까지)
			{ beam("beam_glow", 4.2, P.deep, P.deep, 0.5, 1, 0.3), if rank5 then 3.0 else 4.2 }, -- 세 줄일 땐 번짐을 좁혀 줄 사이가 보이게
		} }
		-- 속을 채우는 둥근 기둥 두 겹(어느 쪽에서 봐도 둥긂) + 나가는 자리 빛 덩어리(심지 공·겉 공·번짐)와 앞이 벌어지는 원뿔 꼴 공들
		local function solid(shape, col: Color3, tr: number, mat)
			local p = Kit.part({ Shape = shape, Size = V3(0.1, 0.1, 0.1), Color = col, Transparency = tr, CFrame = root.CFrame })
			p.Material = mat or Enum.Material.Neon
			return p
		end
		R.rods = {
			{ p = solid(Enum.PartType.Cylinder, P.hot, 0.1), d = 0.42 },
			{ p = solid(Enum.PartType.Cylinder, P.main, 0.72), d = 0.85 },
		}
		R.balls = { -- 둥근 기둥의 마개(기둥과 같은 굵기 — 잘린 원판이 안 보이게). 빛 덩어리는 아래 부드러운 번짐이 맡음
			{ p = solid(Enum.PartType.Ball, P.hot, 0.1), d = 0.46, f = 0 },
			{ p = solid(Enum.PartType.Ball, P.main, 0.72), d = 0.87, f = 0 },
		}
		-- 나가는 자리: 부드러운 빛 두 겹 + 도는 가시 빛 + 안으로 빨려 드는 바늘 + 앞으로 뿜는 결(R.src 를 매 프레임 따라 옮김)
		R.src = {}
		local function src(spec)
			spec.dur = dur + 0.1
			local h = Kit.emit(CFrame.new(root.Position), spec)
			if h then
				table.insert(R.src, h)
			end
		end
		src({ tex = "glow", rate = 20, life = { 0.12, 0.16 }, size = { 2.4 * w, 3 * w }, color = P.main, le = 0.4, bright = 1.6, transp = { 1, 0.68, 1 }, rot = { 0, 360 }, z = 0.4 })
		src({ tex = "glow", rate = 24, life = { 0.1, 0.14 }, size = { 1.1 * w, 1.4 * w }, color = P.hot, le = 0.6, bright = 2.2, transp = { 1, 0.4, 1 }, rot = { 0, 360 }, z = 0.8 })
		src({ tex = "svd_spikes", rate = 14, life = { 0.16, 0.22 }, size = { 1.2 * w, 2.4 * w }, color = P.main, le = 0.3, bright = 2, transp = { 0.4, 0.6, 1 }, rot = { 0, 360 }, rotSpeed = { -260, 260 }, z = 1 })
		src({
			tex = "svd_needle", rate = 34, shape = "Sphere", style = "Surface", inout = "Inward", box = Vector3.one * 4.2 * w, life = { 0.12, 0.2 }, size = { 0.5 * w, 0.2 * w },
			color = { P.hot, P.main }, le = 0.5, bright = 2.8, speed = { 10, 16 }, orient = "VelocityParallel", rot = { 0, 0 }, squash = { 3, 1.5 }, transp = { 0.7, 0.1, 1 },
		})
		src({ tex = "spark", rate = 46, box = V3(0.9, 0.9, 0.9) * w, life = { 0.16, 0.3 }, size = { 0.5 * w, 0 }, color = { P.hot, P.main }, le = 0.9, bright = 2.4, speed = { 26, 44 }, spread = 7, dir = "Front", orient = "VelocityParallel", squash = { 3, 1 } })
		for k = 1, 2 do
			local b, s0, s1 = beam("beam_energy", 0.4, P.hot, P.main, 0.05, 9, 0.8, 3)
			b.Segments = 24
			b.Brightness = 2.4
			table.insert(R.tw, { b = b, s0 = s0, s1 = s1, ph = k * math.pi })
		end
		if R.main then
			local l = Instance.new("PointLight")
			l.Color = Kit.tone(P.main)
			l.Range = 14
			l.Brightness = 2
			l.Shadows = false
			l.Parent = pb
		end
		R.holder = Kit.emit(CFrame.new(aim), {
			tex = "spark", rate = if R.main then 70 else 40, dur = dur, box = V3(1.2, 1.2, 1.2), life = { 0.15, 0.3 }, size = { 0.5, 0 }, color = { P.hot, P.main },
			bright = 2.2, le = 0.9, speed = { 8, 16 }, spread = 70, orient = "VelocityParallel", squash = { 2.5, 1 },
		})
		return R
	end

	local conn
	local function finish(full: boolean)
		conn:Disconnect()
		for _, R in rays do -- 구르기·기절로 끊기면 창도 바로 끔(끝까지 쐈으면 창이 스스로 사그라듦 — 늦게 시작한 창은 여기서 끔)
			R.dead = true
			if R.handle and (not full or R.late) then
				pcall(R.handle.destroy)
			end
		end
		if full and fired and Kit.ground(aim + V3(0, 3, 0)) then -- 끝까지 쐈으면 꽂힌 자리들이 한꺼번에 크게 터짐(그림만 — 피해는 서버 틱 그대로)
			for i, R in rays do
				local p = R.pb.Position
				Kit.after((i - 1) * 0.06, function()
					local g = Kit.ground(p + V3(0, 1, 0)) or p
					Layers.core(g, P, if R.main then 0.75 else 0.45, mine, { stop = 0, h = 1.2, flare = 0.5, light = 0.6, sfx = R.main })
					Layers.crack(g, P, (if R.main then 11 else 7) * W, nil, { hotLayer = true })
					Layers.shock(g, P, (if R.main then 6 else 4) * W, { sfx = R.main })
					LX.burst(g + V3(0, 1, 0), (if R.main then 0.7 else 0.45) * W, P, "arcane", { light = true, zb = 2 })
					if R.main then
						Skin.field("arcane", g, 5 * W, P, 1.4, { mine = mine, k = 0.8 })
						Layers.embers(g + V3(0, 1, 0), P, V3(6, 1, 6))
						shake(mine, g, 0.14)
					end
				end)
			end
		end
		if track and track.IsPlaying then
			track:Stop(0.18)
		end
		if feed and feedA and feedB then
			Kit.tween(feed, 0.15, { Width0 = 0, Width1 = 0 })
			Kit.kill(feedA, 0.2)
			Kit.kill(feedB, 0.2)
		end
		for _, R in rays do
			for _, b in R.beams do
				Kit.tween(b[1], 0.15, { Width0 = 0, Width1 = 0 })
			end
			for _, w in R.tw do
				Kit.tween(w.b, 0.15, { Width0 = 0, Width1 = 0 })
			end
			for _, x in R.rods do
				Kit.tween(x.p, 0.15, { Size = V3(x.p.Size.X, 0.02, 0.02), Transparency = 1 })
				Kit.kill(x.p, 0.2)
			end
			for _, h in R.src do
				if h.Parent then
					h:Destroy()
				end
			end
			for _, x in R.balls do
				Kit.tween(x.p, 0.15, { Size = V3(0.02, 0.02, 0.02), Transparency = 1 })
				Kit.kill(x.p, 0.2)
			end
			if R.holder and R.holder.Parent then
				R.holder:Destroy()
			end
			Kit.kill(R.pa, 0.2)
			Kit.kill(R.pb, 0.2)
		end
	end
	conn = RunService.RenderStepped:Connect(function(dt)
		local now = os.clock() - started
		local t = now - T
		local seen = ch:GetAttribute("BeamAim")
		if not root.Parent or t > dur or (now > 0.3 and typeof(seen) ~= "Vector3") then -- 끝났거나 구르기·기절로 끊김
			finish(root.Parent ~= nil and t > dur - 0.12)
			return
		end
		-- 조준 따라가기
		local want = aim
		if mine then
			want = liveAim(ch)
			ShoulderCamera.faceAim(0.12, want - root.Position)
			if now >= nextSend then
				nextSend = now + 0.08
				Remotes.CombatAction:FireServer("beamAim", nil, nil, want)
			end
		elseif typeof(seen) == "Vector3" then
			want = seen
		end
		aim = clampAim(aim:Lerp(clampAim(want), 1 - math.exp(-14 * dt)))
		if t < 0 then
			return
		end
		if not fired then
			fired = true
			for i, lane in lanes do
				table.insert(rays, build(i, lane))
			end
			local top = root.Position + V3(0, gateY, 0) + flatDir(e) * 2.5
			do
				local pa = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = root.CFrame })
				local pb = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = CFrame.new(top) })
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				a0.Parent, a1.Parent = pa, pb
				local b = Instance.new("Beam")
				b.Attachment0, b.Attachment1 = a0, a1
				b.Texture = VfxAssets.tex.beam_energy.id
				b.TextureMode = Enum.TextureMode.Wrap
				b.TextureLength, b.TextureSpeed = 3, 6
				b.Width0, b.Width1 = 0, 0 -- 쏘는 순간엔 안 나옴 → 아래에서 0.35초 뒤부터 가늘게
				b.FaceCamera = true
				b.Segments = 1
				b.Color = ColorSequence.new(Kit.tone(P.hot), Kit.tone(P.main))
				b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.35), NumberSequenceKeypoint.new(0.7, 0.55), NumberSequenceKeypoint.new(1, 1) }) -- 양 끝이 스며 사라짐(잘린 모서리 없음)
				b.LightEmission, b.LightInfluence, b.Brightness = 0.7, 0, 2
				b.Parent = pa
				feed, feedA, feedB = b, pa, pb
			end
			Layers.core(top, P, 0.5, mine, { stop = 0, h = 1, flare = 0.4, light = 0.5, ground = false, sfx = false })
			Layers.distort(top, P, 5, 0.3)
			Detail.hit(top + flatDir(e) * 2, flatDir(e), P, 3, { mine = mine, tier = 2, s = 1.2 }) -- 쏘는 순간 바늘·반짝·조각이 앞으로 튐
			Sfx.layer("rise", root.Position, { pitch = 1.3, vol = 0.8, mine = mine })
			shake(mine, root.Position, 0.08)
		end
		local open = math.clamp(t / 0.12, 0, 1) -- 켜질 때 확 벌어짐
		local pulse = open * (1 + 0.1 * math.sin(t * 38))
		local doRing, doHit, doCircle, doBlast, doStreak = t >= nextRing, t >= nextHit, t >= nextCircle, t >= nextBlast, t >= nextStreak
		if doBlast then -- 줄마다 돌아가며 터짐(한꺼번에 셋이면 순간 끊김)
			nextBlast = t + (if rank5 then 0.17 else 0.34)
			blastN = blastN % #lanes + 1
		end
		if doStreak then
			nextStreak = t + 0.07
		end
		if doRing then
			nextRing = t + 0.14
		end
		if doHit then
			nextHit = t + 0.12
		end
		if doCircle then
			nextCircle = t + 0.3
		end
		local fwd = (aim - root.Position) * V3(1, 0, 1)
		fwd = if fwd.Magnitude > 0.1 then fwd.Unit else flatDir(e)
		-- 마법진(문) 하나: 큰 원 두 겹 + 앞에 뜬 한 장 — 세 줄은 이 원 안 세모 꼭짓점에서 나간다
		local gate = root.Position + V3(0, gateY, 0) + fwd * 2.5
		local gdir = (aim - V3(0, 2.7, 0) - gate).Unit
		if feedA and feedB then
			feedA.CFrame = CFrame.new(muzzle(ch, root.Position + V3(0, 5, 0)))
			feedB.CFrame = CFrame.new(gate)
			if feed then
				local k = math.clamp((t - 0.35) / 0.3, 0, 1)
				feed.Width0, feed.Width1 = 0.45 * W * k, 0.9 * W * k
			end
		end
		if doCircle then
			local gf = CFrame.lookAt(gate, gate + gdir) * CFrame.Angles(math.rad(-90), 0, 0)
			local gs = (if rank5 then 4.4 else 3.4) * W * math.clamp(gateY / BEAM.gate, 0.65, 1) -- 천장이 낮으면 작게
			Kit.plane("circle_rune", gf, gs, P.main, { life = 0.34, from = 0.95, grow = 1.05, spin = 360, fadeIn = 0.04, fadeOut = 0.08, bright = 1.8, double = true })
			Kit.plane("circle_rune", gf + gdir * 0.5, gs * 0.6, P.hot, { life = 0.34, from = 0.95, grow = 1.05, spin = -600, fadeIn = 0.04, fadeOut = 0.08, bright = 2, double = true })
			Kit.plane("circle_rune", gf + gdir * 2.4, gs * 0.72, P.deep, { life = 0.34, from = 0.9, grow = 1.1, spin = 240, fadeIn = 0.04, fadeOut = 0.1, bright = 1.8, t0 = 0.2, double = true })
			Layers.converge(gate, P, 3.4, 5)
		end
		for _, R in rays do
			local a, b = Jobs.beamLane(root.Position, aim, R.lane)
			local from = a + V3(0, gateY + (if rank5 then R.lane.y else 0), 0) + fwd * 2.5
			local ground = Kit.ground(b + V3(0, 3, 0)) or (b - V3(0, 2.7, 0))
			local target = ground + V3(0, 0.3, 0)
			local hit = workspace:Raycast(from, target - from, params)
			local to = if hit then hit.Position else target
			local bd = (to - from).Unit
			local len = (to - from).Magnitude
			R.from, R.to = from, to
			if not R.lance then -- 광선이 켜지는 그 프레임에 창도 같이
				R.lance = true
				task.spawn(function() -- 그림이 아직이면 lance 가 기다림 → 이 프레임이 멈추거나 매 프레임 또 쏘지 않게 따로
					local born = os.clock()
					local h = SkillFxLX.lance(dur, function()
						return R.from, R.to
					end, if not rank5 then 0.62 elseif R.main then 0.46 else 0.4, not R.main)
					R.handle, R.late = h, os.clock() - born > 0.15
					if h and R.dead then
						pcall(h.destroy)
					end
				end)
			end
			R.pa.CFrame = CFrame.lookAt(from, to)
			R.pb.CFrame = CFrame.lookAt(to, to + bd)
			for _, bb in R.beams do
				local ww = bb[#bb] * R.w * pulse
				bb[1].Width0, bb[1].Width1 = ww * 0.45, ww -- 나가는 쪽이 좁고 앞으로 벌어짐
			end
			do
				local rodCF = CFrame.lookAt(from:Lerp(to, 0.5), to) * CFrame.Angles(0, math.rad(90), 0)
				for _, x in R.rods do
					local d = x.d * R.w * pulse
					x.p.Size = V3(math.max(len, 0.1), d, d)
					x.p.CFrame = rodCF
				end
				for _, x in R.balls do
					local d = x.d * R.w * pulse
					x.p.Size = V3(d, d, d)
					x.p.CFrame = CFrame.new(from + bd * x.f * R.w)
				end
				for _, h in R.src do
					if h.Parent then
						h.CFrame = CFrame.lookAt(from, to)
					end
				end
			end
			for _, w in R.tw do
				w.b.Width0, w.b.Width1 = 0.3 * R.w * open, 0.4 * R.w * open
				w.s0.CFrame = CFrame.Angles(0, 0, t * 9 + w.ph)
				w.s1.CFrame = CFrame.Angles(0, 0, t * 9 + w.ph + 2.2)
				w.b.CurveSize0 = len * 0.12
				w.b.CurveSize1 = -len * 0.12
			end
			if R.holder and R.holder.Parent then
				R.holder.CFrame = CFrame.new(to)
			end
			local face = CFrame.lookAt(from, to) * CFrame.Angles(math.rad(-90), 0, 0)
			if doCircle then -- 줄마다 나가는 자리에 작은 마법진
				if rank5 then
					Kit.plane("circle_rune", face + bd * 0.8, 1.25 * W, P.hot, { life = 0.34, from = 0.95, grow = 1.05, spin = 500, fadeIn = 0.04, fadeOut = 0.08, bright = 2, double = true })
				end
				if R.main then
					Layers.distort(to, P, 3.5, 0.2)
				end
			end
			if doStreak then -- 광선 겉을 스치며 앞으로 쏘아지는 겹 빛줄기
				local rx = CFrame.lookAt(from, to)
				St.burst(1, function()
					local an = qrng:NextNumber(0, math.pi * 2)
					local off = rx.RightVector * math.cos(an) + rx.UpVector * math.sin(an)
					return from + bd * qrng:NextNumber(1, len * 0.55) + off * qrng:NextNumber(0.7, 1.5) * R.w, bd * qrng:NextNumber(55, 85) + off * qrng:NextNumber(0, 3)
				end, { P = P, w = 0.12, lenT = 0.05, minLen = 1.4, maxLen = 3.6, life = { 0.16, 0.28 }, dots = 3, glow = 0.8 })
			end
			if doBlast and rays[blastN] == R then -- 닿는 자리: LX 별 터짐 + 바늘·조각·고리 + 땅 갈라짐 + 충격파(예전엔 벽에 닿을 때만 터졌음)
				LX.burst(to, (if R.main then 0.42 else 0.36) * W, P, "arcane", { light = true, zb = 2 })
				Detail.hit(to + V3(0, 0.6, 0), V3(0, 1, 0), P, 2, { mine = mine, tier = 2, s = R.w })
				Layers.crack(ground, P, (if R.main then 6.5 else 5.5) * W, nil, { grow = 0.12, life = 0.6, bright = 2.6, scarLife = 1.6 })
				Layers.shock(ground, P, (if R.main then 3.6 else 2.4) * W, { wind = R.main, sfx = R.main })
				if R.main then
					Layers.dustSkirt(ground, P, 0.45, 5, { r0 = 1 })
				end
			end
			if doRing then -- 광선을 따라 앞으로 밀려가는 룬 고리
				local rp = Kit.plane(rcName("ring", 16), face + bd * 3, 1.9 * R.w, P.main, { life = 0.3, from = 0.8, grow = 1.3, fadeOut = 0.12, bright = 1.8, double = true })
				if rp then
					Kit.tween(rp, 0.3, { CFrame = rp.CFrame + bd * math.min(len * 0.7, 16) }, Enum.EasingStyle.Linear)
				end
			end
			if doHit then
				Kit.board("burst_star", to, 4.5 * R.w, P.main, { life = 0.12, flip = true, bright = 2, double = true })
				Kit.board(rcName("glint", 7), to, 4.5 * R.w, P.hot, { life = 0.1, from = 0.6, grow = 1.2, rot = qrng:NextNumber(0, 90), fadeOut = 0.06, bright = 2.2 })
				do
					Kit.floor("glow", ground + V3(0, 0.05, 0), 6 * R.w, P.main, { life = 0.6, fadeOut = 0.5, t0 = 0.35, bright = 1.8, z = 1 })
					Kit.floor("ig_ring", ground + V3(0, 0.08, 0), 5 * R.w, P.hot, { life = 0.3, from = 0.3, grow = 1, fadeOut = 0.2, t0 = 0.2, bright = 1.8, z = 2 }) -- 훑고 지나간 땅에 잠깐 남는 빛
				end
				Kit.emit(to, { tex = "spark", n = if R.main then 4 else 2, life = { 0.3, 0.5 }, size = { 0.45, 0 }, color = { P.hot, P.main }, bright = 2.2, le = 0.9, speed = { 8, 14 }, spread = 70, acc = V3(0, -30, 0), orient = "VelocityParallel", squash = { 2, 1 } })
			end
		end
	end)
end

---------------------------------------------------------------- 운석 낙하
-- 과녁 바닥에 경고 원 → 치켜드는 순간 하늘에 마법진 → 불타는 바위(돌 메시 + 갈라진 틈으로 빛나는 속 + 뒤로 끌리는 불꽃 혀 메시 + 연기 꼬리)가 비스듬히 떨어짐 →
--   큰 폭발: 여러 겹 타격 + 폭발 그림 두 겹 + 불꽃 왕관 + 바깥으로 솟는 바위 가시 + 큰 균열 + 흙먼지 + 불씨 + 공기 일그러짐
local function meteorFall(target: Vector3, r: number, fall: number, small: boolean, S: number?)
	local P = Layers.PAL.ember
	S = S or 1
	local g = Kit.ground(target + V3(0, 3, 0)) or target
	local from = g + V3(r * 1.4, 46, r * 1.0)
	local d = (g - from).Unit
	local R = (if small then 1.1 else 2.4) * S
	local rock = Kit.mesh(SETS.rock[1], CFrame.new(from), R * 1.6, P.rock, { material = Enum.Material.Basalt })
	local glowIn = Kit.part({ Shape = Enum.PartType.Ball, Size = V3(R * 1.9, R * 1.9, R * 1.9), Color = P.main, Transparency = 0.25, CFrame = CFrame.new(from) })
	local shell = Kit.part({ Shape = Enum.PartType.Ball, Size = V3(R * 2.8, R * 2.8, R * 2.8), Color = P.deep, Transparency = 0.6, CFrame = CFrame.new(from) })
	if Skin.on() then -- 12-18 질감 층: 민 네온 공(납작한 동그라미) → 일렁이는 불 껍질 두 겹
		glowIn.Material = Enum.Material.ForceField
		glowIn.Transparency = 0
		shell.Material = Enum.Material.ForceField
		shell.Transparency = 0.35
	end
	local a0 = Instance.new("Attachment")
	a0.Position = V3(R, 0, 0)
	a0.Parent = shell
	local a1 = Instance.new("Attachment")
	a1.Position = V3(-R, 0, 0)
	a1.Parent = shell
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.FaceCamera = true
	tr.Lifetime = 0.4
	tr.Color = ColorSequence.new(Kit.tone(P.hot), Kit.tone(P.deep))
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.3), NumberSequenceKeypoint.new(1, 0.1) })
	tr.LightEmission = 0.8
	tr.LightInfluence = 0
	tr.Brightness = 3
	tr.Parent = shell
	local fireH = Kit.emit(CFrame.new(from), {
		tex = "flame", rate = 50, dur = fall, box = V3(R * 1.5, R * 1.5, R * 1.5), life = { 0.3, 0.5 }, size = { R * 2.6, R * 1.2 }, color = { P.hot, P.main, P.deep },
		bright = 2.2, le = 0.7, speed = { 1, 3 }, transp = { 0.1, 1 },
	})
	local smokeH = Kit.emit(CFrame.new(from), {
		tex = "smoke_a", rate = 26, dur = fall, box = V3(R, R, R), life = { 0.6, 0.9 }, size = { R * 2.4, R * 4 }, color = P.dark, bright = 1, li = 0.5,
		speed = { 0, 1 }, transp = { 0.35, 1 },
	})
	local l = Instance.new("PointLight")
	l.Color = Kit.tone(P.main)
	l.Range = if small then 14 else 32
	l.Brightness = 2.6
	l.Shadows = false
	l.Parent = shell
	-- 뒤로 끌리는 불꽃 혀(메시) — 떨어지는 반대쪽을 향함, 바꿔 끼우며 일렁임
	Kit.flicker(SETS.flame, function()
		local p = shell.Position
		return CFrame.lookAt(p, p - d) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.Angles(0, qrng:NextNumber(0, 6), 0)
	end, V3(R * 0.9, R * 1.6, R * 0.9), { P.hot, P.main }, fall, 0.05, { origin = true, spin = false, material = if Skin.on() then Enum.Material.ForceField else nil })
	local emberH = nil
	local curP = from
	if St.on() then -- 12-18 겹 빛줄기: 떨어지며 흩뿌리는 굵은 불티(줄기마다 번짐·몸·심지·가루)
		St.stream(if small then 12 else 34, fall, function()
			return St.box(curP, V3(R, R, R)), St.cone(-d, 70) * St.rand(4, 9)
		end, { P = P, w = 0.12 + R * 0.05, lenT = 0.12, minLen = 0.5, maxLen = 1.6, life = { 0.35, 0.6 }, acc = V3(0, -6, 0), drag = 1, dots = 10 })
	else
		emberH = Kit.emit(CFrame.new(from), { -- 떨어지며 흩뿌리는 굵은 불티
			tex = "spark", rate = if small then 15 else 45, dur = fall, box = V3(R, R, R), life = { 0.4, 0.7 }, size = { R * 0.35, 0 }, color = { P.hot, P.main },
			bright = 2.4, le = 1, speed = { 2, 6 }, spread = 180, drag = 1, orient = "VelocityParallel",
		})
	end
	local nextChip = 0
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local el = os.clock() - t0
		local u = math.clamp(el / fall, 0, 1)
		local p = from:Lerp(g, u * u)
		if not small and el >= nextChip and u < 0.9 then -- 떨어져 나가 뒤로 처지는 불붙은 돌 조각
			nextChip = el + 0.07
			local off = V3(qrng:NextNumber(-1, 1), qrng:NextNumber(-1, 1), qrng:NextNumber(-1, 1)).Unit * R * 0.8
			local m = Kit.mesh(SETS.rock[qrng:NextInteger(1, 3)], CFrame.new(p + off) * CFrame.Angles(qrng:NextNumber(0, 6), qrng:NextNumber(0, 6), 0), R * qrng:NextNumber(0.12, 0.2), P.deep, { material = Enum.Material.Neon })
			if m then
				Kit.tween(m, 0.5, { CFrame = CFrame.new(p + off * 2 - d * qrng:NextNumber(3, 6)) * CFrame.Angles(qrng:NextNumber(0, 6), qrng:NextNumber(0, 6), 0), Color = Kit.tone(P.rock), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				Kit.kill(m, 0.55)
			end
		end
		curP = p
		if emberH and emberH.Parent then
			emberH.CFrame = CFrame.new(p)
		end
		if rock then
			rock.CFrame = CFrame.new(p) * CFrame.Angles(u * 6, u * 4, 0)
		end
		glowIn.CFrame = CFrame.new(p)
		shell.CFrame = CFrame.new(p)
		for _, hh in { fireH, smokeH } do
			if hh and hh.Parent then
				hh.CFrame = CFrame.new(p)
			end
		end
		if u >= 1 then
			conn:Disconnect()
			if rock then
				rock:Destroy()
			end
			glowIn:Destroy()
			shell:Destroy()
		end
	end)
end

H.M_Meteor = function(e, mine, ch)
	local P = Layers.PAL.ember
	if mine then
		AnimPlay.skill("M_Meteor")
	end
	local c = e.target
	if typeof(c) ~= "Vector3" then
		return
	end
	local S = e.fxk or 1
	local r = (e.r or 7) * S
	local fall = e.fall or 0.7
	local g = Kit.ground(c + V3(0, 3, 0)) or c
	local T = at("M_Meteor")
	local hitR = r / S -- 예고 원·조여 드는 고리는 실제 판정 크기
	Kit.floor("circle_warn", g, hitR * 2, P.main, { life = T + fall, from = 1.1, grow = 0.95, fadeIn = 0.1, bright = 1.4, t0 = 0.3, z = 2 })
	Skin.field("ember", g, hitR, P, T + fall, { mine = mine, k = 0.6, spread = false }) -- 12-18 바닥 장(떨어질 자리가 달아오름)
	for k = 0, math.floor((T + fall) / 0.2) do -- 경고 원 안으로 조여 드는 고리(떨어질 때가 다가옴)
		Kit.after(k * 0.2, function()
			Kit.floor("ig_ring", g, hitR * 2.1, P.main, { life = 0.35, from = 1, grow = 0.2, fadeIn = 0.05, fadeOut = 0.12, bright = 1.6, ease = "lin", z = 3 })
		end)
	end
	Kit.after(0.15, function()
		gather(ch, "muzzle", P, T - 0.15, 1.9)
	end)
	Kit.after(T, function()
		local sky = g + V3(r * 1.4, 46, r * 1.0)
		Kit.plane("circle_rune", CFrame.new(sky) * CFrame.Angles(math.rad(180), 0, 0), r * 2.8, P.main, { life = fall + 0.35, from = 0.4, grow = 1, fadeIn = 0.1, fadeOut = 0.25, spin = 90, bright = 2, double = true })
		Kit.plane("ig_ring", CFrame.new(sky) * CFrame.Angles(math.rad(180), 0, 0), r * 3.4, P.hot, { life = 0.4, from = 0.3, grow = 1, fadeOut = 0.2, bright = 2, double = true })
		local m = muzzle(ch, e.pos + V3(0, 4, 0))
		Kit.board("glow", m, 3.4, P.hot, { life = 0.2, from = 0.5, grow = 1.3, fadeOut = 0.1, bright = 2 })
		Kit.board(rcName("flare", 14), m, 5, P.hot, { life = 0.16, from = 0.6, grow = 1.2, fadeOut = 0.1, bright = 2.2 })
		meteorFall(c, r / S, fall, false, S)
		Sfx.layer("rumble", g, { vol = 0.9, mine = mine })
	end)
end

H.M_MeteorSmall = function(e)
	local c = e.target
	if typeof(c) == "Vector3" then
		local P = Layers.PAL.ember
		local g = Kit.ground(c + V3(0, 3, 0)) or c
		Kit.floor("circle_warn", g, (e.r or 3) * 2, P.main, { life = e.fall or 0.3, from = 1, grow = 0.95, bright = 1.4, t0 = 0.3, z = 2 })
		meteorFall(c, e.r or 3, e.fall or 0.3, true, e.fxk)
	end
end

H.M_MeteorHit = function(e, mine)
	local P = Layers.PAL.ember
	local r = (e.r or 7) * (e.fxk or 1)
	local small = e.small == true
	local pos = e.pos
	local g = Kit.ground(pos + V3(0, 3, 0)) or pos
	Layers.impact(g + V3(0, 1, 0), P, r * 0.45, if small then 2 else 3)
	Detail.hit(g + V3(0, 1.4, 0), nil, P, if small then 2 else 3, { mine = mine, tier = 2, s = math.clamp(r / 7, 0.8, 1.8), chips = if small then 4 else 9, hot = 0.8, chipSize = 1.1 }) -- 12-18 디테일 층(마법사 등급): 운석이 떨어진 자리
	Detail.ground(g, nil, P, if small then 2 else 3, { mine = mine, chips = if small then 3 else 7 })
	fireBurst(g, r, P, if small then 6 else 12, mine) -- v6: 뭉게 그림 대신 3D 조각 터짐
	-- 12-17 LX 얹기: Faultline 내리찍기 + 맞는 자리 터짐, 큰 운석은 가운데 불기둥(Jet)까지 — 전부 원래 주황 그림
	LX.slam(g, (if small then 0.1 else 0.14) * r, { amt = if small then 0.6 else 1, zb = 1.5, hd = true })
	LX.burst(g + V3(0, 1.2, 0), (if small then 0.07 else 0.09) * r, P, "ember", { amt = if small then 0.6 else 0.9, zb = 2 })
	if not small then
		LX.jet(g, 0.2 * r, { amt = 0.8, hd = true })
	end
	if not small then
		Kit.board("ig_streak", g + V3(0, r * 0.7, 0), r * 2.4, P.main, { life = 0.5, from = 0.6, grow = 1.2, fadeOut = 0.32, bright = 3 })
	end
	Layers.shock(g, P, r * 1.2)
	Skin.field("ember", g, r * 0.85, P, 1.5, { mine = mine }) -- 12-18 바닥 장
	Layers.crack(g, P, r * 1.6, nil, { grow = 0.12, life = 0.7, bright = 2.6, scarLife = 2.4, hotLayer = not small })
	if not small then -- 바깥으로 기울어 솟는 바위 가시(틈으로 빛이 샘)
		for i = 1, 8 do
			local ang = i / 8 * math.pi * 2 + qrng:NextNumber(-0.2, 0.2)
			local dd = V3(math.cos(ang), 0, math.sin(ang))
			local p = g + dd * r * qrng:NextNumber(0.45, 0.75)
			Layers.rockSpike(p, dd, qrng:NextNumber(1.1, 1.6), 0.8, P)
		end
		Layers.distort(g + V3(0, 2, 0), P, r * 2.2, 0.4)
		-- 녹아 달아오른 구덩이 + 둘레에 남아 타는 잔불 + 솟는 연기 기둥 + 버섯처럼 위로 퍼지는 불덩이
		Kit.floor("glow", g, r * 2.2, P.main, { life = 2.4, fadeIn = 0.05, fadeOut = 1.4, bright = 1.8, z = 1 })
		for i = 1, 8 do
			local ang = i / 8 * math.pi * 2 + qrng:NextNumber(-0.3, 0.3)
			local fp = g + V3(math.cos(ang), 0, math.sin(ang)) * r * qrng:NextNumber(0.3, 0.9)
			local gg = Kit.ground(fp + V3(0, 2, 0)) or fp
			local k = qrng:NextNumber(0.5, 0.85)
			Kit.after(0.15, function()
				Kit.flicker(SETS.flame, CFrame.new(gg), V3(k, k * 1.6, k), { P.hot, P.main }, qrng:NextNumber(1.4, 2.0), 0.08, { origin = true, grow = 0.35 })
			end)
		end
		Kit.emit(g + V3(0, 2, 0), {
			tex = "smoke_a", rate = 14, dur = 1.2, box = V3(r * 0.6, 1, r * 0.6), life = { 1.3, 1.8 }, size = { r * 0.8, r * 1.6 }, color = P.dark, bright = 1, li = 0.5,
			transp = { 0.55, 1 }, speed = { 4, 7 }, acc = V3(0, 4, 0), spread = 20,
		})
		for i = 1, 8 do -- 높이 튀는 돌덩이
			local ang = i / 8 * math.pi * 2
			local d = V3(math.cos(ang), qrng:NextNumber(1.2, 2), math.sin(ang)).Unit
			local m = Kit.mesh(SETS.rock[qrng:NextInteger(1, 3)], CFrame.new(g + V3(0, 0.6, 0)), qrng:NextNumber(0.3, 0.55), P.rock, { material = Enum.Material.Slate })
			if m then
				local far = g + d * qrng:NextNumber(6, 10)
				Kit.tween(m, 0.6, { CFrame = CFrame.new(far - V3(0, 2, 0)) * CFrame.Angles(qrng:NextNumber(0, 6), qrng:NextNumber(0, 6), 0), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				Kit.kill(m, 0.65)
			end
		end
	end
	Layers.dustSkirt(g, P, if small then 0.5 else 1.0, if small then 6 else 14, { r0 = r * 0.25 })
	Layers.embers(g, P, V3(r * 1.6, 0.5, r * 1.6), { delay = 0.2, dur = 1.2 })
	Sfx.layer("boom", g, { vol = if small then 0.7 else 1.2, pitch = if small then 1.1 else 0.8, mine = mine })
	if not small then
		Sfx.layer("rubble", g, { mine = mine })
	end
	shake(false, g, (if small then 0.12 else 0.38) * math.min(e.fxk or 1, 1.4))
end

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
	if e.id == "M_ShieldOn" and not ch then
		return
	end
	if string.sub(e.id, 1, 2) == "M_" then -- 12-16 밤: 마법사 이펙트 크기 = 기본 2배 × 랭크(1 → 5 에서 1 → 1.3배). 판정 범위는 그대로(이펙트만)
		local rank = math.clamp(tonumber(e.rank) or 1, 1, 5)
		e.fxk = 2.0 * (1 + 0.3 * (rank - 1) / 4) -- 12-16 밤 v5 「더 크게 웅장하게」: 1.25 → 2.0 (5랭크 2.6배)
	end
	if e.id == "A_HawkBird" then -- 부품을 기다리므로 따로
		task.spawn(h, e, false, nil, nil)
		return
	end
	local rp = if root and root:IsA("BasePart") then root else nil
	-- 12-17 밤: 새 이펙트(LX 무브 통째, SkillFxLX)가 있는 스킬은 그것만 — 예전 것과 섞지 않음. workspace FxMode = "old" 면 예전 것(전후 비교)
	if SkillFxLX.has(e.id) then
		SkillFxLX.run(e.id, e, who == player, ch, rp, function()
			pcall(h, e, who == player, ch, rp)
		end)
		return
	end
	local ok, err = pcall(h, e, who == player, ch, rp)
	if not ok then
		warn("[SkillFx]", e.id, err)
	end
end

return SkillFx
