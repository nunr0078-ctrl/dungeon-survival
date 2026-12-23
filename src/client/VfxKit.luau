-- 이펙트 엔진 (12-11, 6.5-B 이펙트 2차) — 재료 네 가지를 겹쳐 쓴다(docs/VFX_GUIDE.md)
--   ① 그림 입자(ParticleEmitter + 플립북)   Kit.emit
--   ② 평면 그림(바닥·허공에 눕힌 판, SurfaceGui — 어두운 곳에서도 제 빛으로 보임, 플립북 가능)   Kit.plane
--   ③ 3D 조각(ReplicatedStorage.VFX.Meshes, 모양 여러 벌을 바꿔 끼워 번쩍이게)   Kit.mesh · Kit.flicker · Kit.rise
--   ④ 꺾인 번개 줄(가는 Neon 조각)   Kit.bolt
--   원칙: 3단 평면색(그림에 밝기 띠가 구워져 있어 Color × Brightness 로 속은 희게 타고 끝은 어둡게 남는다)
--         빛은 첫 순간 꽉 찼다가 뚝 끊긴다 · 흰빛은 짧게(Bloom 이 세다)
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Assets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local Settings = require(script.Parent.Settings)

local Kit = {}
Kit.SLOW = 1 -- 시험용 느린 재생(4 = 4배 느리게). /vfxslow
Kit.ZBIAS = 0 -- 그림 입자를 카메라 쪽으로 당기는 거리(바닥 가까운 폭발이 바닥에 반듯하게 잘리지 않게, Fx.explosion 이 잠깐 켠다)
Kit.WHITE = Color3.new(1, 1, 1)
-- 전체 톤(12-11 3차 다듬기 — 사용자: 「게임 분위기에 맞춰 채도 같은 걸 살짝 낮추자」)
--   sat = 채도 배율 · val = 진한 색의 밝기 배율(흰빛·회색은 거의 그대로) · bright = 입자·평면·빛의 밝기 배율
--   모든 이펙트가 거치는 가장 아래 재료(part · emit · plane · mesh · flash · tween 의 Color)에서 한 번만 입힌다. /vfxtone 으로 바꿔 볼 수 있다.
-- 12-11 밤 사용자 「이펙트가 더 크고 좀 더 튀게, 너무 화려하진 않게」 → size(크기 배율) 추가 1.25, 채도·밝기 조금 되돌림
Kit.TONE = { sat = 1, val = 1, bright = 1, size = 1.25 } -- 12-12: 채도·색 밝기 낮추던 것 끔(사용자 「3번 상관없어」 — 흰 심지 + 진한 색으로)
function Kit.tone(c: Color3): Color3
	local t = Kit.TONE
	local h, s, v = c:ToHSV()
	if s < 0.05 or (t.sat == 1 and t.val == 1) then
		return c
	end
	return Color3.fromHSV(h, math.clamp(s * t.sat, 0, 1), math.clamp(v * (1 - (1 - t.val) * s), 0, 1))
end
local function toneAny(col: any): any
	if typeof(col) == "Color3" then
		return Kit.tone(col)
	elseif typeof(col) == "ColorSequence" then
		local keys = {}
		for _, k in col.Keypoints do
			table.insert(keys, ColorSequenceKeypoint.new(k.Time, Kit.tone(k.Value)))
		end
		return ColorSequence.new(keys)
	elseif type(col) == "table" then
		local out = {}
		for i, c in col do
			out[i] = Kit.tone(c)
		end
		return out
	end
	return col
end
Kit.toneAny = toneAny
local rng = Random.new()
Kit.rng = rng

---------------------------------------------------------------- 기본
local folder: Folder? = nil
function Kit.folder(): Folder
	if not folder or not folder.Parent then
		local f = Instance.new("Folder")
		f.Name = "VfxFX"
		f.Parent = Workspace
		folder = f
	end
	return folder :: Folder
end

function Kit.part(props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	if props.Color then
		p.Color = Kit.tone(props.Color)
	end
	p.Parent = Kit.folder()
	return p
end

function Kit.kill(o: Instance, after: number)
	Debris:AddItem(o, after * Kit.SLOW)
end

-- delay 를 주면 그때 가서 트윈을 만든다. (TweenInfo 의 DelayTime 으로 미리 걸어 두면, 같은 속성을 움직이는
-- 앞 트윈이 그 자리에서 지워져 「솟았다 가라앉기」 같은 2단 동작이 처음 자세에 멈춘다 — 12-11 돌 가시로 확인)
function Kit.tween(o: Instance, t: number, goal, style: Enum.EasingStyle?, dir: Enum.EasingDirection?, delay: number?)
	local info = TweenInfo.new(t * Kit.SLOW, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out)
	if typeof(goal.Color) == "Color3" then -- 색 목표도 같은 톤으로(처음 색만 눌리고 끝 색이 튀지 않게)
		goal = table.clone(goal)
		goal.Color = Kit.tone(goal.Color)
	end
	if delay and delay > 0 then
		task.delay(delay * Kit.SLOW, function()
			if o.Parent then
				TweenService:Create(o, info, goal):Play()
			end
		end)
		return nil
	end
	local tw = TweenService:Create(o, info, goal)
	tw:Play()
	return tw
end

function Kit.after(t: number, fn: () -> ())
	task.delay(t * Kit.SLOW, fn)
end

function Kit.hot(c: Color3, k: number?): Color3
	return c:Lerp(Kit.WHITE, k or 0.7)
end

-- 밝기 보정: 진한 색은 밝기를 올려 속이 희게 타게 하고, 흰빛에 가까운 색은 1 근처로 눌러 화면이 하얗게 덮이지 않게 한다(Bloom 이 세다)
function Kit.gain(c: Color3, b: number): number
	if b <= 1 then
		return b
	end
	local mx = math.max(c.R, c.G, c.B, 0.001)
	local mn = math.min(c.R, c.G, c.B)
	return 1 + (b - 1) * (1 - mn / mx)
end

function Kit.dark(c: Color3, k: number?): Color3
	k = k or 0.5
	return Color3.new(c.R * k, c.G * k, c.B * k)
end

-- 숫자열: {a, b, c} → 고르게 나눈 NumberSequence, {{t, v}, ...} → 그 시점대로
function Kit.seq(v: any, mul: number?): NumberSequence
	mul = mul or 1
	if typeof(v) == "NumberSequence" then
		return v
	elseif type(v) == "number" then
		return NumberSequence.new(v * mul)
	end
	local keys = {}
	if type(v[1]) == "table" then
		for _, kv in v do
			table.insert(keys, NumberSequenceKeypoint.new(kv[1], kv[2] * mul))
		end
	else
		for i, x in v do
			table.insert(keys, NumberSequenceKeypoint.new((i - 1) / (#v - 1), x * mul))
		end
	end
	return NumberSequence.new(keys)
end

function Kit.cseq(v: any): ColorSequence
	if typeof(v) == "ColorSequence" then
		return v
	elseif typeof(v) == "Color3" then
		return ColorSequence.new(v)
	end
	local keys = {}
	for i, c in v do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#v - 1), c))
	end
	return ColorSequence.new(keys)
end

-- 매 프레임 불러 주는 짧은 동작: fn(0~1 진행도, 지난 시간) — 끝나면 onEnd
local running: { any } = {}
function Kit.run(life: number, fn: (number, number) -> (), onEnd: (() -> ())?)
	table.insert(running, { t = 0, life = math.max(life, 0.001), fn = fn, onEnd = onEnd })
end

RunService.RenderStepped:Connect(function(dt: number)
	if #running == 0 then
		return
	end
	local sdt = dt / Kit.SLOW
	for i = #running, 1, -1 do
		local r = running[i]
		r.t += sdt
		local a = math.min(1, r.t / r.life)
		local ok, err = pcall(r.fn, a, r.t)
		if not ok then
			warn("[VfxKit]", err)
			a = 1
		end
		if a >= 1 then
			table.remove(running, i)
			if r.onEnd then
				pcall(r.onEnd)
			end
		end
	end
end)

---------------------------------------------------------------- 거리·설정에 따른 양 줄이기
-- 2 = 전부, 1 = 줄여서(연기·부스러기 생략), 0 = 그리지 않음
function Kit.lod(pos: Vector3): number
	local cam = Workspace.CurrentCamera
	if not cam then
		return 0
	end
	local d = (cam.CFrame.Position - pos).Magnitude
	if d > 260 then
		return 0
	end
	if d > 110 or Settings.get("lowFx") then
		return 1
	end
	return 2
end

function Kit.facing(pos: Vector3): CFrame
	local cam = Workspace.CurrentCamera
	local cp = if cam then cam.CFrame.Position else pos + Vector3.new(0, 0, 10)
	if (cp - pos).Magnitude < 0.1 then
		return CFrame.new(pos)
	end
	return CFrame.lookAt(pos, cp)
end

---------------------------------------------------------------- 바닥 찾기
function Kit.ground(pos: Vector3, down: number?): Vector3?
	local ex: { Instance } = { Kit.folder() }
	for _, name in { "Monsters", "LocalFX", "CombatFX" } do
		local f = Workspace:FindFirstChild(name)
		if f then
			table.insert(ex, f)
		end
	end
	for _, pl in Players:GetPlayers() do
		if pl.Character then
			table.insert(ex, pl.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ex
	params.RespectCanCollide = true
	local dn = down or 8
	local res = Workspace:Raycast(pos + Vector3.new(0, 1.5, 0), Vector3.new(0, -(dn + 1.5), 0), params)
	return if res then res.Position else nil
end

---------------------------------------------------------------- 번쩍(빛): 꽉 찬 빛이 dur 뒤 그대로 꺼진다
function Kit.flash(pos: Vector3, color: Color3, range: number, dur: number, bright: number?)
	local p = Kit.part({ Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(pos) })
	local l = Instance.new("PointLight")
	l.Color = Kit.tone(color)
	l.Range = math.min(range * Kit.TONE.size, 50)
	l.Brightness = (bright or 3) * Kit.TONE.bright
	l.Shadows = false
	l.Parent = p
	Kit.kill(p, dur)
	return l
end

---------------------------------------------------------------- ① 그림 입자
-- spec: tex · n(개수) · life{a,b} · size(숫자열, 지름 칸) · color(Color3/목록) · bright · le(LightEmission) · transp(숫자열)
--       speed{a,b} · spread(각도 또는 {x,y}) · dir(NormalId 이름) · acc(Vector3) · drag · rot{a,b} · rotSpeed{a,b}
--       z(ZOffset) · flip(재생 방식 덮어쓰기) · fps · orient(이름) · squash(숫자열) · box(나오는 영역 크기) · delay
--       shape("Sphere" 등) · inout("Inward"|"Outward") · style("Surface"|"Volume")
--       rate + dur 를 주면 그동안 계속 나온다(n 대신)
local function seqAt(ns: NumberSequence, t: number): number
	local k = ns.Keypoints
	for i = 1, #k - 1 do
		local a, b = k[i], k[i + 1]
		if t <= b.Time then
			local u = if b.Time > a.Time then (t - a.Time) / (b.Time - a.Time) else 0
			return a.Value + (b.Value - a.Value) * u
		end
	end
	return k[#k].Value
end
local function cseqAt(cs: ColorSequence, t: number): Color3
	local k = cs.Keypoints
	for i = 1, #k - 1 do
		local a, b = k[i], k[i + 1]
		if t <= b.Time then
			local u = if b.Time > a.Time then (t - a.Time) / (b.Time - a.Time) else 0
			return a.Value:Lerp(b.Value, u)
		end
	end
	return k[#k].Value
end
local function subSeq(ns: NumberSequence, t0: number, t1: number): NumberSequence
	local pts = { NumberSequenceKeypoint.new(0, seqAt(ns, t0)) }
	for _, kp in ns.Keypoints do
		if kp.Time > t0 and kp.Time < t1 then
			table.insert(pts, NumberSequenceKeypoint.new((kp.Time - t0) / (t1 - t0), kp.Value))
		end
	end
	table.insert(pts, NumberSequenceKeypoint.new(1, seqAt(ns, t1)))
	return NumberSequence.new(pts)
end
local function subCSeq(cs: ColorSequence, t0: number, t1: number): ColorSequence
	local pts = { ColorSequenceKeypoint.new(0, cseqAt(cs, t0)) }
	for _, kp in cs.Keypoints do
		if kp.Time > t0 and kp.Time < t1 then
			table.insert(pts, ColorSequenceKeypoint.new((kp.Time - t0) / (t1 - t0), kp.Value))
		end
	end
	table.insert(pts, ColorSequenceKeypoint.new(1, cseqAt(cs, t1)))
	return ColorSequence.new(pts)
end

function Kit.emit(at: CFrame | Vector3, spec)
	local a = Assets.tex[spec.tex]
	if not a then
		return nil
	end
	-- 12-18 오후(사용자 「스킬 이펙트는 뭉개지거나 흐려지는 거 없게」): 한 자리에서 하나만 뿜는 4×4 그림 입자(타격 별 등)는
	--   칸당 512px hd 네 장을 수명 1/4 씩 이어 뿜는다(크기·투명도·색 흐름은 그대로 잘라 넣음). 흩어지는 입자는 예전 그대로
	local spd = spec.speed
	local still = spd == nil or (type(spd) == "number" and spd == 0) or (type(spd) == "table" and (spd[2] or spd[1] or 0) == 0)
	if a.hd and Workspace:GetAttribute("HdEmit") == true and not spec.rate and (spec.n or 1) == 1 and still and not spec.shape and not spec.box and (spec.flip or a.mode) == "OneShot" and not spec.hdOff then
		local cf = if typeof(at) == "Vector3" then CFrame.new(at) else at
		local holder = Kit.part({ Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = cf })
		local life = spec.life or { 0.4, 0.4 }
		if type(life) == "number" then
			life = { life, life }
		end
		local L = rng:NextNumber(life[1], life[2])
		local size = Kit.seq(spec.size or 2, 0.5 * Kit.TONE.size)
		local tr = Kit.seq(spec.transp or 0)
		local col = toneAny(spec.color or Kit.WHITE)
		local cs = Kit.cseq(col)
		local bright = Kit.gain(if typeof(col) == "Color3" then col elseif typeof(col) == "ColorSequence" then col.Keypoints[1].Value else col[1], spec.bright or 1) * (if (spec.li or 0) >= 0.3 then 1 else Kit.TONE.bright)
		local rot = spec.rot or { 0, 360 }
		local r0 = rng:NextNumber(rot[1], rot[2])
		local rsr = spec.rotSpeed or { 0, 0 }
		local rs = rng:NextNumber(rsr[1], rsr[2])
		local q = L / 4
		for k = 0, 3 do
			local e = Instance.new("ParticleEmitter")
			e.Enabled = false
			e.Rate = 0
			e.Texture = a.hd[k + 1]
			e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
			e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
			e.Lifetime = NumberRange.new(q + 0.012)
			local t0, t1 = k / 4, (k + 1) / 4
			e.Size = subSeq(size, t0, t1)
			e.Transparency = subSeq(tr, t0, t1)
			e.Color = subCSeq(cs, t0, t1)
			e.Brightness = bright
			e.LightInfluence = spec.li or 0
			e.LightEmission = spec.le or 0
			e.Speed = NumberRange.new(0)
			e.Acceleration = Vector3.zero
			local rk = r0 + rs * q * k
			e.Rotation = NumberRange.new(rk)
			e.RotSpeed = NumberRange.new(rs)
			e.ZOffset = (spec.z or 0) + Kit.ZBIAS
			if spec.orient then
				e.Orientation = (Enum.ParticleOrientation :: any)[spec.orient]
			end
			if spec.squash then
				e.Squash = subSeq(Kit.seq(spec.squash), t0, t1)
			end
			e.TimeScale = 1 / Kit.SLOW
			e.Parent = holder
			Kit.after((spec.delay or 0) + q * k, function()
				e:Emit(1)
			end)
		end
		Kit.kill(holder, (spec.delay or 0) + L + 0.2)
		return holder, nil
	end
	local cf = if typeof(at) == "Vector3" then CFrame.new(at) else at
	local holder = Kit.part({ Transparency = 1, Size = spec.box or Vector3.new(0.2, 0.2, 0.2), CFrame = cf })
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Rate = 0
	e.Texture = a.id
	if a.grid then
		e.FlipbookLayout = (Enum.ParticleFlipbookLayout :: any)["Grid" .. a.grid .. "x" .. a.grid]
		local mode = spec.flip or a.mode
		if mode == "Static" then -- 칸 하나를 골라 그대로(부스러기·룬 글자)
			e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
			e.FlipbookFramerate = NumberRange.new(0)
			e.FlipbookStartRandom = true
		else
			e.FlipbookMode = (Enum.ParticleFlipbookMode :: any)[mode]
			e.FlipbookFramerate = NumberRange.new(spec.fps or 18)
			e.FlipbookStartRandom = mode ~= "OneShot"
		end
	end
	local life = spec.life or { 0.4, 0.4 }
	if type(life) == "number" then
		life = { life, life }
	end
	e.Lifetime = NumberRange.new(life[1], life[2])
	e.Size = Kit.seq(spec.size or 2, 0.5 * Kit.TONE.size) -- 로블록스 입자 Size 는 반지름 격 → 여기서는 「지름(칸)」으로 적는다
	local col = toneAny(spec.color or Kit.WHITE)
	e.Color = Kit.cseq(col)
	e.Transparency = Kit.seq(spec.transp or 0)
	e.LightInfluence = spec.li or 0
	e.LightEmission = spec.le or 0
	e.Brightness = Kit.gain(if typeof(col) == "Color3" then col elseif typeof(col) == "ColorSequence" then col.Keypoints[1].Value else col[1], spec.bright or 1) * (if (spec.li or 0) >= 0.3 then 1 else Kit.TONE.bright) -- 빛을 받는 연기·먼지는 그대로
	local sp = spec.speed or { 0, 0 }
	if type(sp) == "number" then
		sp = { sp, sp }
	end
	e.Speed = NumberRange.new(sp[1], sp[2])
	local spread = spec.spread or 180
	e.SpreadAngle = if type(spread) == "number" then Vector2.new(spread, spread) else Vector2.new(spread[1], spread[2])
	e.EmissionDirection = (Enum.NormalId :: any)[spec.dir or "Top"]
	e.Acceleration = spec.acc or Vector3.zero
	e.Drag = spec.drag or 0
	local rot = spec.rot or { 0, 360 }
	e.Rotation = NumberRange.new(rot[1], rot[2])
	local rs = spec.rotSpeed or { 0, 0 }
	e.RotSpeed = NumberRange.new(rs[1], rs[2])
	e.ZOffset = (spec.z or 0) + Kit.ZBIAS
	if spec.orient then
		e.Orientation = (Enum.ParticleOrientation :: any)[spec.orient]
	end
	if spec.squash then
		e.Squash = Kit.seq(spec.squash)
	end
	if spec.locked then
		e.LockedToPart = true
	end
	if spec.shape then -- "Sphere" + inout "Inward" = 둘레에서 가운데로 빨려 드는 입자
		e.Shape = (Enum.ParticleEmitterShape :: any)[spec.shape]
		e.ShapeInOut = (Enum.ParticleEmitterShapeInOut :: any)[spec.inout or "Outward"]
		e.ShapeStyle = (Enum.ParticleEmitterShapeStyle :: any)[spec.style or "Volume"]
	end
	e.TimeScale = 1 / Kit.SLOW
	e.Parent = holder
	local maxLife = life[2]
	if spec.rate then
		local dur = spec.dur or 1
		Kit.after(spec.delay or 0, function()
			e.Rate = spec.rate
			e.Enabled = true
		end)
		Kit.after((spec.delay or 0) + dur, function()
			e.Enabled = false
		end)
		Kit.kill(holder, (spec.delay or 0) + dur + maxLife + 0.2)
	else
		local n = spec.n or 1
		if spec.delay and spec.delay > 0 then
			Kit.after(spec.delay, function()
				e:Emit(n)
			end)
		else
			e:Emit(n)
		end
		Kit.kill(holder, (spec.delay or 0) + maxLife + 0.2)
	end
	return holder, e
end

---------------------------------------------------------------- ② 평면 그림
-- cf: 판의 중심(판의 +Y 쪽이 보이는 면). 그림의 「위쪽」은 cf 의 +Z(뒤) 방향을 본다. size: 한 변 칸.
--   (로블록스는 윗면 SurfaceGui 의 그림 위쪽을 부품의 −X 로 그린다 — 12-11 부채꼴 예고로 확인 → 여기서 90도 돌려 맞춘다)
-- o: bright · t0(처음 투명도) · life · grow(끝 크기 배율) · from(처음 크기 배율) · spin(초당 도) · rot(처음 각도)
--    fadeIn · fadeOut(끝에서 사라지는 시간) · flip(true 면 수명 동안 플립북 한 번) · loop(초당 칸 수로 반복) · double(양면)
--    canvas · li · z · ease("out"|"lin") · color2(끝 색) · flipT(그 초 동안 플립북 한 번 → 마지막 칸 유지)
local PLANE_FIX = CFrame.Angles(0, math.rad(90), 0)
-- 이미 만든 판을 직접 옮길 때: 같은 규칙(그림 위쪽 = cf 의 +Z)으로 부품 CFrame 을 돌려 준다
function Kit.planeCF(cf: CFrame): CFrame
	return cf * PLANE_FIX
end

function Kit.plane(tex: string, cf: CFrame, size: number, color: Color3, o)
	local a = Assets.tex[tex]
	if not a then
		return nil
	end
	o = o or {}
	color = Kit.tone(color)
	size *= Kit.TONE.size
	local color2 = if o.color2 then Kit.tone(o.color2) else nil
	local life = o.life or 0.5
	local from = o.from or 1
	local grow = o.grow or 1
	local p = Kit.part({ Transparency = 1, Size = Vector3.new(size * from, 0.05, size * from), CFrame = cf * PLANE_FIX })
	local imgs = {}
	-- 12-18 오후: hd(칸당 512px 2×2 네 장)가 있으면 판은 늘 그걸로 — 화면에 크게 펴져도 뭉개지지 않게
	local hd = if Workspace:GetAttribute("HdPlane") == false then nil else a.hd
	local grid = if hd then (a.hdGrid or 2) else a.grid -- 12-18 밤: hdGrid 1 = 한 장이 한 프레임(1024px) — 운석·화염구 큰 불
	local cell = if hd then (a.hdCell or 512) elseif a.grid then a.px / a.grid else 0
	local function face(f: Enum.NormalId)
		local g = Instance.new("SurfaceGui")
		g.Face = f
		g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		local cv = o.canvas or (if grid then cell else math.min(a.px or 512, 512)) -- 12-14: rc_* 그림엔 px 가 없어 타격 이펙트가 여기서 멈췄다
		g.CanvasSize = Vector2.new(cv, cv)
		g.LightInfluence = o.li or 0
		g.Brightness = Kit.gain(color, o.bright or 1) * (if (o.li or 0) >= 0.3 then 1 else Kit.TONE.bright)
		g.ZOffset = o.z or 0
		g.Parent = p
		-- hd: 장마다 그림 칸을 하나씩 겹쳐 두고 지금 장만 보이게(그림을 바꿔 끼우면 바뀌는 순간 한두 프레임 비어 호가 깜빡이며 옅어졌다 — 12-18 저녁)
		for k = 1, (if hd then #hd else 1) do
			local img = Instance.new("ImageLabel")
			img.BackgroundTransparency = 1
			img.Size = UDim2.fromScale(1, 1)
			img.Image = if hd then hd[k] else a.id
			img.ImageColor3 = color
			img.ImageTransparency = if k > 1 then 1 elseif o.fadeIn then 1 else (o.t0 or 0)
			img.Rotation = o.rot or 0
			if grid then
				img.ImageRectSize = Vector2.new(cell, cell)
				img.ImageRectOffset = Vector2.zero
			end
			img:SetAttribute("Sheet", k)
			img.Parent = g
			table.insert(imgs, img)
		end
	end
	face(Enum.NormalId.Top)
	if o.double then
		face(Enum.NormalId.Bottom)
	end
	local t0 = o.t0 or 0
	local per = if grid then grid * grid else 1
	local frames = per * (if hd then #hd else 1) -- 12-18 오후: 여러 장(hd)에 나눠 담은 그림(칸당 해상도 ↑)
	local lin = o.ease == "lin"
	Kit.run(life, function(alpha, t)
		local e = if lin then alpha else 1 - (1 - alpha) ^ 3
		if grow ~= from then
			local s = size * (from + (grow - from) * e)
			p.Size = Vector3.new(s, 0.05, s)
		end
		local tr = t0
		if o.fadeIn and t < o.fadeIn then
			tr = 1 - (1 - t0) * (t / o.fadeIn)
		end
		if o.fadeOut then
			local left = life - t
			if left < o.fadeOut then
				tr = 1 - (1 - t0) * math.max(0, left / o.fadeOut)
			end
		end
		local fr = 0
		if grid then
			if o.flipT then -- flipT 초 동안 한 번 돌고 마지막 칸 유지(뻗어 나간 뒤 남는 균열)
				fr = math.min(frames - 1, math.floor(t / o.flipT * frames))
			elseif o.flip then
				fr = math.min(frames - 1, math.floor(alpha * frames))
			elseif o.loop then
				fr = math.floor(t * o.loop) % frames
			end
		end
		local sheet = math.floor(fr / per) + 1
		for _, img in imgs do
			img.ImageTransparency = if hd and img:GetAttribute("Sheet") ~= sheet then 1 else tr
			if o.spin then
				img.Rotation = (o.rot or 0) + o.spin * t
			end
			if grid then
				local lf = fr % per
				img.ImageRectOffset = Vector2.new((lf % grid) * cell, math.floor(lf / grid) * cell)
			end
			if color2 then
				img.ImageColor3 = color:Lerp(color2, alpha)
			end
		end
	end, function()
		p:Destroy()
	end)
	return p, imgs
end

-- 바닥에 눕힌 평면(조금 띄워서 깜빡임 방지)
function Kit.floor(tex: string, ground: Vector3, size: number, color: Color3, o)
	o = o or {}
	local lift = 0.07 + (o.z or 0) * 0.012
	return Kit.plane(tex, CFrame.new(ground + Vector3.new(0, lift, 0)) * CFrame.Angles(0, math.rad(o.yaw or rng:NextNumber(0, 360)), 0), size, color, o)
end

-- 카메라를 보는 평면(허공의 번쩍·방패 무늬)
function Kit.board(tex: string, pos: Vector3, size: number, color: Color3, o)
	local f = Kit.facing(pos)
	return Kit.plane(tex, f * CFrame.Angles(math.rad(-90), 0, 0), size, color, o)
end

---------------------------------------------------------------- ③ 3D 조각
local meshFolder: Instance? = nil
local function meshes(): Instance?
	if not meshFolder then
		local v = ReplicatedStorage:FindFirstChild("VFX")
		meshFolder = v and v:FindFirstChild("Meshes")
	end
	return meshFolder
end

-- scale: 숫자(고르게) 또는 Vector3(축마다). 조각의 원래 크기(Base)에 곱한다.
-- o: material · t0(투명도) · origin(true 면 cf 가 기준점 — Config/VfxAssets.pivot)
function Kit.mesh(name: string, cf: CFrame, scale: any, color: Color3, o): MeshPart?
	local mf = meshes()
	local t = mf and mf:FindFirstChild(name)
	if not t then
		return nil
	end
	o = o or {}
	local m = t:Clone() :: MeshPart
	local s = (if typeof(scale) == "Vector3" then scale else Vector3.one * scale) * Kit.TONE.size
	m.Size = (t :: MeshPart).Size * s
	if o.origin then -- cf 를 조각의 기준점(밑동·닿는 끝)으로 본다
		local pv = Assets.pivot[name]
		if pv then
			cf = cf * CFrame.new(-pv * s)
		end
	end
	m.CFrame = cf
	m.Color = Kit.tone(color)
	m.Material = o.material or Enum.Material.Neon
	m.Transparency = o.t0 or 0
	m.Parent = Kit.folder()
	return m
end

function Kit.base(name: string): Vector3
	local mf = meshes()
	local t = mf and mf:FindFirstChild(name)
	return if t then (t :: MeshPart).Size else Vector3.one
end

-- 모양 여러 벌을 step 초마다 바꿔 끼운다(매번 조금 돌려서 살아 있는 듯 깜빡임). cfFn 이 함수면 매번 새 자리.
function Kit.flicker(names: { string }, cf: any, scale: any, color: any, life: number, step: number, o)
	o = o or {}
	local cur: MeshPart? = nil
	local i = rng:NextInteger(1, #names)
	local n = math.max(1, math.floor(life / step + 0.5))
	for k = 0, n - 1 do
		Kit.after(k * step, function()
			if cur then
				cur:Destroy()
			end
			i = i % #names + 1
			local c = if type(cf) == "function" then cf(k) else cf
			if o.spin ~= false then
				c = c * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
			end
			if o.tumble then
				c = c * CFrame.Angles(rng:NextNumber(0, 6), 0, rng:NextNumber(0, 6))
			end
			local col = if type(color) == "table" then color[math.min(k + 1, #color)] else color
			local sc = scale
			if o.grow then
				local g = 1 + (o.grow - 1) * (k / math.max(1, n - 1))
				sc = if typeof(scale) == "Vector3" then scale * g else scale * g
			end
			cur = Kit.mesh(names[i], c, sc, col, o)
			if cur and o.each then
				o.each(cur, k)
			end
		end)
	end
	Kit.after(n * step, function()
		if cur then
			cur:Destroy()
		end
	end)
end

-- 바닥에서 솟는 조각: 밑동이 바닥에 붙은 채 키만 자란다 → hold 동안 서 있다가 → 가라앉으며 사라짐
-- rot: 바닥 기준 회전(기울이기). wide/tall: 원래 크기 배율.
function Kit.rise(name: string, ground: Vector3, rot: CFrame, wide: number, tall: number, color: Color3, o)
	o = o or {}
	local pv = Assets.pivot[name] or Vector3.zero
	local up, hold, down = o.up or 0.1, o.hold or 0.6, o.down or 0.3
	local b = Kit.base(name)
	local baseCF = CFrame.new(ground) * rot
	local function at(sx: number, sy: number)
		local sc = Vector3.new(sx, sy, sx)
		return b * sc, baseCF * CFrame.new(-pv * sc)
	end
	local s0, c0 = at(wide * 0.55, 0.03)
	local s1, c1 = at(wide, tall)
	local m = Kit.mesh(name, c0, Vector3.new(wide * 0.55, 0.03, wide * 0.55), color, o)
	if not m then
		return nil
	end
	m.Size, m.CFrame = s0, c0
	local d = o.delay or 0
	if d > 0 then -- 차례를 기다리는 동안은 안 보이게
		m.Transparency = 1
		Kit.after(d, function()
			m.Transparency = o.t0 or 0
		end)
	end
	Kit.tween(m, up, { Size = s1, CFrame = c1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, d)
	if o.color2 then
		Kit.tween(m, up + hold * 0.6, { Color = o.color2 }, Enum.EasingStyle.Linear, nil, d)
	end
	local s2, c2 = at(wide * 0.5, 0.03)
	Kit.tween(m, down, { Size = s2, CFrame = c2, Transparency = o.t1 or 0.3 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, d + up + hold)
	Kit.kill(m, d + up + hold + down + 0.05)
	return m
end

---------------------------------------------------------------- ④ 꺾인 번개 줄
-- a → b 를 꺾어 잇는다. flick 번 다시 그려 깜빡인다.
function Kit.bolt(a: Vector3, b: Vector3, color: Color3, thick: number, jag: number, life: number, flick: number?)
	local d = b - a
	local len = d.Magnitude
	if len < 0.2 then
		return
	end
	local n = math.clamp(math.floor(len / 2.2), 3, 14)
	local times = flick or 2
	local per = life / times
	local hot = Kit.hot(color, 0.85)
	for f = 0, times - 1 do
		Kit.after(f * per, function()
			local pts = { a }
			local side = if math.abs(d.Unit.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
			local u = d.Unit:Cross(side).Unit
			local v = d.Unit:Cross(u)
			for i = 1, n - 1 do
				local t = i / n
				local k = jag * math.sin(t * math.pi) ^ 0.5
				table.insert(pts, a + d * t + u * rng:NextNumber(-k, k) + v * rng:NextNumber(-k, k))
			end
			table.insert(pts, b)
			for i = 1, #pts - 1 do
				local p0, p1 = pts[i], pts[i + 1]
				local seg = (p1 - p0).Magnitude
				local c = CFrame.lookAt((p0 + p1) / 2, p1)
				local core = Kit.part({ Color = hot, Size = Vector3.new(thick, thick, seg + thick * 0.5), CFrame = c })
				local halo = Kit.part({ Color = color, Transparency = 0.55, Size = Vector3.new(thick * 2.6, thick * 2.6, seg), CFrame = c })
				Kit.kill(core, per * 0.9)
				Kit.kill(halo, per * 0.9)
				if f == times - 1 then
					Kit.tween(core, per * 0.9, { Size = Vector3.new(0.02, 0.02, seg) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					Kit.tween(halo, per * 0.9, { Size = Vector3.new(0.03, 0.03, seg), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				end
			end
		end)
	end
end

---------------------------------------------------------------- 자주 쓰는 묶음
-- 사방으로 튀는 불티(진행 방향으로 길쭉)
function Kit.sparks(pos: Vector3, color: Color3, n: number, speed: number, o)
	o = o or {}
	return Kit.emit(pos, {
		tex = "spark", n = n, life = o.life or { 0.22, 0.42 }, size = o.size or { 0.9, 0.5, 0 }, color = { Kit.hot(color, 0.8), color },
		bright = o.bright or 2.5, le = 0.6, speed = { speed * 0.5, speed }, spread = o.spread or 180, dir = o.dir, drag = o.drag or 4,
		acc = o.acc or Vector3.new(0, -18, 0), orient = "VelocityParallel", rot = { 0, 0 }, squash = o.squash or { 1.6, 0.6 }, delay = o.delay,
	})
end

-- 바닥을 따라 바깥으로 구르는 먼지 고리
function Kit.dustRing(ground: Vector3, r: number, color: Color3, n: number?, o)
	o = o or {}
	local cnt = n or math.clamp(math.floor(r * 1.4), 5, 11)
	local a0 = rng:NextNumber(0, math.pi * 2)
	for i = 1, cnt do
		local a = a0 + i / cnt * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local at = ground + dir * r * (o.start or 0.35) + Vector3.new(0, 0.5 + r * 0.06, 0)
		local s = r * rng:NextNumber(0.5, 0.75) * (o.size or 1)
		Kit.emit(CFrame.lookAt(at, at + dir + Vector3.new(0, o.lift or 0.22, 0)), {
			tex = if i % 2 == 0 then "smoke_a" else "smoke_b", n = 1, dir = "Front", spread = 6,
			life = { (o.life or 0.7) * 0.85, (o.life or 0.7) * 1.15 }, size = { s * 0.45, s, s * 1.15 }, color = { color, Kit.dark(color, 0.8) },
			speed = { r * 1.8, r * 2.6 }, drag = 3.2, rot = { -25, 25 }, rotSpeed = { -30, 30 }, li = o.li or 0.35, bright = o.bright or 1, z = -0.5,
			delay = o.delay,
		})
	end
end

-- 포물선으로 튀었다 떨어지는 돌 조각(3D)
function Kit.rocks(ground: Vector3, r: number, n: number, color: Color3, o)
	o = o or {}
	local names = Assets.sets.rock
	for _ = 1, n do
		local a = rng:NextNumber(0, math.pi * 2)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local s = rng:NextNumber(0.45, 1.0) * (o.size or 1)
		local m = Kit.mesh(names[rng:NextInteger(1, #names)], CFrame.new(ground + dir * r * 0.25 + Vector3.new(0, 0.4, 0)) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6)), s, color, { material = o.material or Enum.Material.Slate })
		if m then
			local far = r * rng:NextNumber(0.6, 1.3)
			local up = rng:NextNumber(2.5, 5.5) * math.clamp(r / 5, 0.6, 2)
			local t = rng:NextNumber(0.26, 0.4)
			local p0 = m.Position
			local p1 = ground + dir * far + Vector3.new(0, 0.2, 0)
			local spin = CFrame.Angles(rng:NextNumber(-5, 5), rng:NextNumber(-5, 5), rng:NextNumber(-5, 5))
			local rot0 = m.CFrame.Rotation
			local size0 = m.Size
			Kit.run(t * 2, function(alpha)
				local h = 4 * up * alpha * (1 - alpha)
				m.CFrame = CFrame.new(p0:Lerp(p1, alpha) + Vector3.new(0, h, 0)) * rot0 * CFrame.new():Lerp(spin, alpha)
				if alpha > 0.75 then
					m.Size = size0 * (1 - (alpha - 0.75) / 0.25 * 0.9)
				end
			end, function()
				m:Destroy()
			end)
		end
	end
end

-- 미리 한 번 그리기 + 붙잡아 두기(12-18 저녁): 받기(PreloadAsync)만 해서는 처음 쓰는 판에서 그림이 안 뜬다 —
--   화면에 한 번 그려야 쓸 수 있게 올라가고, 그 그림을 쓰는 물체가 하나도 없으면 얼마 뒤 다시 내려간다.
--   그래서 접속 뒤 첫 평타 1·2타에 LX 칼금·별(0.1초짜리)이 통째로 빠졌다(2번째부터 정상).
--   → 받기가 끝나면 화면 왼쪽 아래 구석에 옅게(투명 0.9·크기 0.3·0.15초) 모든 그림을 한 번씩 그리고,
--     그 입자 뿜개·그림 칸은 지우지 않고 꺼 둔 채(더 안 뿜음·완전 투명) 붙잡아 둔다
--   실험: 투명 0.97 → 아예 안 그려져 효과 없음 · 0.9 로 그리고 바로 지운 판은 한참 뒤 첫 평타에서 다시 빠지는 것처럼 보임(확실치 않아 안전하게 붙잡아 둠)
local warmHolder: BasePart? = nil
local warmGui: ScreenGui? = nil
local warmSeen: { [string]: boolean } = {}
function Kit.warm(ids: { string })
	local cam = Workspace.CurrentCamera
	local lp = Players.LocalPlayer
	if not cam or not lp then
		return
	end
	if not warmHolder or not warmHolder.Parent then
		local h = Instance.new("Part")
		h.Name = "VfxWarm"
		h.Anchored, h.CanCollide, h.CanQuery, h.CanTouch, h.CastShadow = true, false, false, false, false
		h.Transparency = 1
		h.Size = Vector3.new(0.05, 0.05, 0.05)
		h.CFrame = cam.CFrame * CFrame.new(-1.2, -0.8, -2.5)
		h.Parent = Workspace
		warmHolder = h
		RunService.RenderStepped:Connect(function()
			local c = Workspace.CurrentCamera
			if c and h.Parent then
				h.CFrame = c.CFrame * CFrame.new(-1.2, -0.8, -2.5)
			end
		end)
	end
	if not warmGui or not warmGui.Parent then
		local g = Instance.new("ScreenGui")
		g.Name = "VfxWarm"
		g.ResetOnSpawn = false
		g.IgnoreGuiInset = true
		g.Parent = lp:WaitForChild("PlayerGui")
		warmGui = g
	end
	local holder, gui = warmHolder :: BasePart, warmGui :: ScreenGui
	local imgs = {}
	local n = 0
	for _, id in ids do
		if not warmSeen[id] then
			warmSeen[id] = true
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = id
			pe.Rate = 0
			pe.Enabled = false
			pe.Lifetime = NumberRange.new(0.15)
			pe.Speed = NumberRange.new(0)
			pe.Size = NumberSequence.new(0.3)
			pe.Transparency = NumberSequence.new(0.9)
			pe.LightInfluence = 0
			pe.LightEmission = 0
			pe.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2 -- 칸 그림(LX 칼금 등)과 같은 길로 그려 둠
			pe.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
			pe.Parent = holder
			pe:Emit(1)
			local img = Instance.new("ImageLabel")
			img.BackgroundTransparency = 1
			img.Image = id
			img.ImageTransparency = 0.9
			img.Size = UDim2.fromOffset(1, 1)
			img.Position = UDim2.fromOffset(0, 0)
			img.Parent = gui
			table.insert(imgs, img)
			n += 1
			if n % 40 == 0 then
				RunService.RenderStepped:Wait()
			end
		end
	end
	task.wait(0.6)
	for _, img in imgs do
		img.ImageTransparency = 1 -- 붙잡아만 둠(안 보임)
	end
	Workspace:SetAttribute("VfxWarmed", (Workspace:GetAttribute("VfxWarmed") or 0) + n) -- 확인용: 몇 장 그려 뒀는지
end

-- 광선(Beam)·꼬리(Trail)용(12-23): 띠는 입자와 그림을 따로 올린다 — 입자로만 그려 두면 첫 광선이 0.4초쯤 「그림 없는 하얀 판」으로 나옴
--   (사용자 「저기 동그라미 친 부분 안 나오게」 = 비전 광선 첫 발의 하얀 쐐기). 작게 옅게 잠깐 그린 뒤 꺼 둔 채 붙잡아 둔다
local bandSeen: { [string]: boolean } = {}
function Kit.warmBands(ids: { string })
	local holder = warmHolder
	if not holder then
		return
	end
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = Vector3.new(-0.03, 0, 0), Vector3.new(0.03, 0, 0)
	a.Parent, b.Parent = holder, holder
	local list = {}
	for _, id in ids do
		if not bandSeen[id] then
			bandSeen[id] = true
			for _, mode in { Enum.TextureMode.Wrap, Enum.TextureMode.Stretch } do
				local bm = Instance.new("Beam")
				bm.Texture = id
				bm.TextureMode = mode
				bm.Attachment0, bm.Attachment1 = a, b
				bm.Width0, bm.Width1 = 0.05, 0.05
				bm.FaceCamera = true
				bm.Transparency = NumberSequence.new(0.96)
				bm.Parent = holder
				table.insert(list, bm)
			end
		end
	end
	task.wait(1.5)
	for _, bm in list do
		bm.Enabled = false
	end
	Workspace:SetAttribute("VfxWarmedBands", (Workspace:GetAttribute("VfxWarmedBands") or 0) + #list)
end

-- 그림 미리 받기(처음 쓸 때 늦게 뜨지 않게) → 받은 뒤 한 번 그려 두기(Kit.warm)
function Kit.preload()
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(Assets.ids())
			Kit.warm(Assets.ids())
			task.spawn(Kit.warmBands, Assets.bandIds())
			local mf = meshes() -- 3D 조각(바위 가시 등)도
			if mf then
				ContentProvider:PreloadAsync({ mf })
			end
		end)
	end)
end

return Kit
