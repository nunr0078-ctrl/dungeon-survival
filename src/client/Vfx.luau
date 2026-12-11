-- 전투 이펙트 (12-06 1차 → 12-11 2차)
--   2차(12-11): 폭발·바닥 충격파·광선·장판·먼지를 「그림 입자 + 평면 플립북 + 3D 조각」으로 다시 만듦(VfxKit · VfxFx)
--     1차 사용자 평가: 기본 공격(베기·타격)은 괜찮음 → 그대로 둠 / 덩어리(공·네모)로 만든 폭발·고리·먼지는 망함 → 전부 바꿈
--   원칙: 빛은 첫 프레임에 꽉 찼다가 서서히 말고 뚝 끊긴다 · 색은 흰 속 → 본색 → 어두운 끝 3단
--   서버 CombatEvent(slash·burst·disc·beam·zone·dmg)를 CombatClient가 받아 여기로 넘긴다. el(속성)이 없으면 색으로 짐작(VfxFx.element)
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent.Settings)
local Assets = require(game:GetService("ReplicatedStorage").Shared.Config.VfxAssets)
local Kit = require(script.Parent.VfxKit)
local Fx = require(script.Parent.VfxFx)

local Vfx = {}
Vfx.Fx = Fx
Vfx.Kit = Kit

local WHITE = Color3.new(1, 1, 1)
local rng = Random.new()

local fxFolder = Kit.folder

local function part(props): Part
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
	if props.Color then -- 전체 톤(VfxKit.TONE)
		p.Color = Kit.tone(props.Color)
	end
	p.Parent = fxFolder()
	return p
end

-- 길쭉한 타원체(불꽃 줄기·섬광): 크기를 축마다 따로 줄 수 있는 공
local function ellipsoid(props): Part
	local p = part(props)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

local function tween(o: Instance, t: number, goal, style: Enum.EasingStyle?, dir: Enum.EasingDirection?, delay: number?)
	if typeof(goal.Color) == "Color3" then
		goal = table.clone(goal)
		goal.Color = Kit.tone(goal.Color)
	end
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, 0, false, delay or 0), goal)
	tw:Play()
	return tw
end

local function darker(c: Color3, k: number): Color3
	return Color3.new(c.R * k, c.G * k, c.B * k)
end

-- 번쩍: 꽉 찬 빛이 dur 뒤 그대로 꺼진다(서서히 줄지 않음)
local function flash(pos: Vector3, color: Color3, range: number, dur: number)
	local p = part({ Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(pos) })
	local l = Instance.new("PointLight")
	l.Color = Kit.tone(color)
	l.Range = math.min(range, 40)
	l.Brightness = 3
	l.Shadows = false
	l.Parent = p
	Debris:AddItem(p, dur)
end

---------------------------------------------------------------- 베기
-- 초승달 모양 호를 조각 여러 개로 — 한쪽 끝에서 반대쪽으로 쓸고 지나간 뒤 뚝 끊긴다
-- style(12-11, 애니메이션 방향에 맞춤): "r2l" 오른쪽→왼쪽 · "l2r" 왼쪽→오른쪽 · "chop" 위→아래 내려찍기 · 없으면 번갈아
local sweepFlip = false
function Vfx.slash(pos: Vector3, dir: Vector3, range: number, big: boolean, color: Color3, style: string?, rich: boolean?)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	flat = if flat.Magnitude < 0.01 then Vector3.new(0, 0, -1) else flat.Unit
	sweepFlip = not sweepFlip
	local sign = if style == "l2r" or style == "chop" then 1 elseif style == "r2l" then -1 elseif sweepFlip then 1 else -1
	local chop = style == "chop"
	local R = math.clamp(range * 0.62, 3, 13) * Kit.TONE.size
	local span = math.rad(if chop then 150 elseif big then 185 else 140)
	local W = (if big then 0.34 else 0.2) * R -- 가운데 폭
	local thick = if big then 0.22 else 0.14
	local center = pos + Vector3.new(0, if chop then 1.0 else 0.4, 0)
	-- 내려찍기: 호를 세워서(왼쪽 끝이 위로) 위에서 앞·아래로 쓸게 한다
	local roll = if chop then -90 + rng:NextNumber(-8, 8) else sign * rng:NextNumber(8, 26)
	local base = CFrame.lookAt(center, center + flat) * CFrame.Angles(0, 0, math.rad(roll))
	local N = if big then 11 else 9
	local segLen = (span * R / N) * 1.2
	local hot = color:Lerp(WHITE, 0.8)
	local dark = darker(color, 0.45)
	local hold = 0.05
	for i = 1, N do
		local f = (i - 0.5) / N
		local theta = (f - 0.5) * span * sign
		local w = W * (math.sin(math.pi * f) ^ 0.7) + 0.06
		local r = R - w / 2
		local cf = base * CFrame.new(math.sin(theta) * r, 0, -math.cos(theta) * r) * CFrame.Angles(0, -theta, 0)
		task.delay(f * 0.05, function()
			local p = part({ Color = hot, Size = Vector3.new(segLen, thick, w), CFrame = cf })
			task.delay(0.03, function()
				p.Color = Kit.tone(color)
			end)
			tween(p, 0.13, {
				Color = dark, Size = Vector3.new(segLen * 0.9, 0.02, 0.03),
				CFrame = cf * CFrame.new(0, 0, -w * 0.6), Transparency = 0.6,
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.In, hold)
			Debris:AddItem(p, hold + 0.15)
		end)
	end
	-- 튀는 불티
	for _ = 1, if big then 6 else 3 do
		local theta = (rng:NextNumber(0.25, 0.75) - 0.5) * span * sign
		local cf0 = base * CFrame.Angles(0, -theta, 0) * CFrame.new(0, 0, -R)
		local len = rng:NextNumber(0.7, 1.5)
		local p = part({ Color = hot, Size = Vector3.new(0.11, 0.11, len), CFrame = cf0 })
		tween(p, rng:NextNumber(0.14, 0.22), {
			CFrame = cf0 * CFrame.new(0, rng:NextNumber(-0.6, 0.9), -rng:NextNumber(1.8, 4.5)),
			Size = Vector3.new(0.03, 0.03, len * 0.3), Color = color,
		})
		Debris:AddItem(p, 0.25)
	end
	if big then
		flash(center + flat * R * 0.6, color, R * 2.2, 0.09)
	end
	if rich then -- 12-11 밤 「더 화려하게」: 그림 호(플립북) 두 겹 + 바람 줄기 + 불티
		-- 그림은 왼쪽→오른쪽으로 쓸린다(그림 위쪽 = 볼록한 쪽 = 판의 +Z). 반대 방향은 판을 뒤집어 거울상으로
		local cf2 = base * CFrame.new(0, 0, -R * 0.5) * CFrame.Angles(0, math.pi, 0)
		if sign < 0 then
			cf2 = cf2 * CFrame.Angles(0, 0, math.pi)
		end
		local hotc = color:Lerp(WHITE, 0.55)
		Kit.plane("slash_arc", cf2, R * 2.7, hotc, { life = if big then 0.26 else 0.2, flip = true, bright = 2.4, double = true })
		Kit.plane("slash_arc", cf2 * CFrame.new(0, 0.05, -R * 0.12), R * 3.1, darker(color, 0.7), { life = if big then 0.32 else 0.25, flip = true, bright = 1.3, double = true, t0 = 0.35 })
		Kit.emit(center + flat * R * 0.7, {
			tex = "windline", n = if big then 4 else 2, box = Vector3.new(R * 1.2, 0.6, R * 0.6), life = { 0.1, 0.16 }, size = { R * 0.4, R * 0.7 },
			color = WHITE, bright = 1.5, le = 0.5, transp = { 0.5, 1 }, rot = { -25, 25 }, speed = { 6, 14 }, spread = 25, orient = "FacingCamera",
		})
		Kit.sparks(center + flat * R * 0.85, color, if big then 12 else 6, if big then 26 else 18, { life = { 0.14, 0.3 } })
	end
	if chop then -- 칼끝이 닿는 바닥: 먼지 + 금 + 불티
		local g = Kit.ground(pos + flat * R * 0.9 + Vector3.new(0, 2, 0), 9)
		if g then
			Kit.dustRing(g, 3.0, Color3.fromRGB(128, 114, 96), 8, { life = 0.55 })
			Kit.floor("crack", g, 7, Color3.fromRGB(12, 10, 14), { life = 2.6, fadeOut = 1, t0 = 0.15, li = 1 })
			Kit.floor("shock", g, 9, color:Lerp(WHITE, 0.6), { life = 0.3, flip = true, from = 0.35, grow = 1.15, bright = 1.6, z = 2 })
			Kit.floor("ring", g, 11, color:Lerp(WHITE, 0.35), { life = 0.22, from = 0.3, grow = 1, fadeOut = 0.14, bright = 1.4, z = 3 })
			Kit.sparks(g + Vector3.new(0, 0.5, 0), color, 16, 28)
			if rich then -- 번쩍(가시 별이 두 번 바뀜) + 튀어 오르는 돌 + 위로 솟는 먼지 기둥
				Kit.flicker(Assets.sets.spike, CFrame.new(g + Vector3.new(0, 0.9, 0)), 1.5, { WHITE, color:Lerp(WHITE, 0.5) }, 0.09, 0.045, { tumble = true })
				Kit.rocks(g, 2.6, 6, Color3.fromRGB(96, 88, 80))
				Kit.emit(g + Vector3.new(0, 0.6, 0), {
					tex = "smoke_b", n = 4, box = Vector3.new(2.4, 0.4, 2.4), life = { 0.4, 0.7 }, size = { 2.0, 3.6 }, color = Color3.fromRGB(128, 114, 96), li = 0.4,
					speed = { 3, 8 }, spread = 35, rotSpeed = { -40, 40 }, transp = { 0.25, 1 }, z = -0.5,
				})
				flash(g + Vector3.new(0, 1.5, 0), color:Lerp(WHITE, 0.5), 16, 0.1)
			end
		end
	end
end

---------------------------------------------------------------- 타격
local activeFlash = 0
local function flashModel(model: Model, crit: boolean)
	if activeFlash >= 5 then
		return
	end
	activeFlash += 1
	local h = Instance.new("Highlight")
	h.FillColor = if crit then Color3.fromRGB(255, 236, 170) else WHITE
	h.FillTransparency = 0.35
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = fxFolder()
	tween(h, 0.1, { FillTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.04)
	task.delay(0.16, function()
		h:Destroy()
		activeFlash -= 1
	end)
end

-- 내 공격이 맞은 자리: 별 모양 불꽃 + 흰 속 + 튀는 조각, 맞은 몬스터가 한순간 하얗게
function Vfx.hit(pos: Vector3, crit: boolean, model: Instance?)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local pull = 1
	if model and model:IsA("Model") then
		local ext = model:GetExtentsSize()
		pull = math.clamp(math.min(ext.X, ext.Z) * 0.5, 0.8, 7) + 0.3
		flashModel(model, crit)
	end
	local toCam = cam.CFrame.Position - pos
	if toCam.Magnitude < 0.5 then
		return
	end
	local p0 = pos + toCam.Unit * math.min(pull, toCam.Magnitude * 0.6)
	local facing = CFrame.lookAt(p0, cam.CFrame.Position)
	local col = if crit then Color3.fromRGB(255, 214, 120) else Color3.fromRGB(255, 240, 212)
	local L = if crit then 6.5 else 3.8
	local n = if crit then 4 else 3
	local a0 = rng:NextNumber(0, math.pi)
	for i = 1, n do
		local cf = facing * CFrame.Angles(0, 0, a0 + (i - 1) * math.pi / n + rng:NextNumber(-0.2, 0.2))
		local len = L * rng:NextNumber(0.75, 1.1)
		local s = ellipsoid({ Color = col, Size = Vector3.new(len, 0.4, 0.12), CFrame = cf })
		tween(s, 0.12, { Size = Vector3.new(len * 1.35, 0.02, 0.05), Transparency = 0.5 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.03)
		Debris:AddItem(s, 0.16)
	end
	local c0 = if crit then 2.4 else 1.5
	local core = ellipsoid({ Color = WHITE, Size = Vector3.new(c0, c0, 0.3), CFrame = facing })
	tween(core, 0.07, { Size = Vector3.new(0.1, 0.1, 0.1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.03)
	Debris:AddItem(core, 0.11)
	for _ = 1, if crit then 7 else 4 do
		local out = facing * CFrame.Angles(0, 0, rng:NextNumber(0, math.pi * 2))
		local s = rng:NextNumber(0.16, 0.3)
		local chip = part({ Color = col, Size = Vector3.new(s, s, s), CFrame = out * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0) })
		tween(chip, rng:NextNumber(0.18, 0.28), {
			Position = (out * CFrame.new(rng:NextNumber(1.6, if crit then 5 else 3.4), 0, 0)).Position - Vector3.new(0, 0.5, 0),
			Size = Vector3.new(0.04, 0.04, 0.04),
		})
		Debris:AddItem(chip, 0.3)
	end
	if crit then
		local ring = part({
			Shape = Enum.PartType.Cylinder, Color = col, Transparency = 0.7,
			Size = Vector3.new(0.06, 1.4, 1.4), CFrame = facing * CFrame.Angles(0, math.pi / 2, 0),
		})
		tween(ring, 0.2, { Size = Vector3.new(0.03, 6, 6), Transparency = 1 })
		Debris:AddItem(ring, 0.22)
		flash(p0, col, 14, 0.07)
	end
end

---------------------------------------------------------------- 폭발 · 바닥 충격파 · 광선 · 장판 (2차: VfxFx)
local groundAt = Kit.ground

function Vfx.burst(pos: Vector3, r: number, color: Color3, dur: number, el: string?)
	Fx.explosion(pos, r, color, dur, el)
end

function Vfx.disc(pos: Vector3, r: number, color: Color3, dur: number, el: string?)
	Fx.nova(pos, r, color, dur, el)
end

function Vfx.beam(a: Vector3, b: Vector3, w: number, h: number, color: Color3, hold: number, dur: number, el: string?)
	Fx.beam(a, b, w, h, color, hold, dur, el)
end

function Vfx.zone(pos: Vector3, r: number, color: Color3, hold: number, dur: number, el: string?)
	Fx.zone(pos, r, color, hold, dur, el)
end

-- 부채꼴·직선 예고 · 날아가는 탄 · 상태 표시 (12-11 추가: 서버 이벤트 cone · lane · proj · aura · fx 로도 부를 수 있다)
function Vfx.cone(pos: Vector3, dir: Vector3, r: number, deg: number, color: Color3, hold: number, dur: number)
	Fx.cone(pos, dir, r, deg, color, hold, dur)
end

function Vfx.lane(a: Vector3, b: Vector3, w: number, color: Color3, hold: number, dur: number)
	Fx.lane(a, b, w, color, hold, dur)
end

function Vfx.projectile(a: Vector3, b: Vector3, speed: number, color: Color3, el: string?, r: number?)
	Fx.projectile(a, b, speed, color, el, r)
end

function Vfx.aura(target: BasePart, kind: string, dur: number)
	Fx.aura(target, kind, dur)
end

-- 이름으로 부르는 이펙트(시험장 /vfx · 나중에 스킬에 연결): 목록은 VfxFx.order
function Vfx.play(name: string, pos: Vector3, dir: Vector3, arg: any)
	local fn = Fx.named[name]
	if fn then
		fn(pos, dir, arg)
		return true
	end
	return false
end

---------------------------------------------------------------- 몬스터가 부서짐 (원작: 빛나는 먼지로)
local SHARD = Color3.fromRGB(214, 198, 246)
function Vfx.crumble(pos: Vector3, s: number)
	if Settings.get("lowFx") then -- 설정 「효과 줄이기」: 부스러기 생략
		return
	end
	s = math.clamp(s, 0.6, 4)
	for _ = 1, math.clamp(math.floor(6 + s * 4), 6, 16) do
		local d = rng:NextUnitVector()
		d = Vector3.new(d.X, math.abs(d.Y) * 0.6 + 0.15, d.Z).Unit
		local k = s * rng:NextNumber(0.7, 1.3)
		local p = part({
			Color = SHARD, Size = Vector3.new(0.22, 0.6, 0.1) * k,
			CFrame = CFrame.new(pos + d * s * 0.6) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6)),
		})
		local t = rng:NextNumber(0.45, 0.85)
		tween(p, t, {
			Position = pos + d * s * rng:NextNumber(2, 4), Size = Vector3.one * 0.03,
			Orientation = p.Orientation + Vector3.new(rng:NextNumber(-200, 200), rng:NextNumber(-200, 200), 0),
		})
		Debris:AddItem(p, t + 0.05)
	end
	for _ = 1, math.clamp(math.floor(5 + s * 3), 5, 12) do -- 천천히 떠오르는 빛가루
		local off = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.5, 1), rng:NextNumber(-1, 1)) * s * 1.2
		local m = part({ Color = SHARD, Size = Vector3.one * rng:NextNumber(0.1, 0.18), CFrame = CFrame.new(pos + off) })
		local t = rng:NextNumber(0.9, 1.5)
		tween(m, t, { Position = pos + off + Vector3.new(0, rng:NextNumber(2, 4.5), 0), Size = Vector3.one * 0.02, Transparency = 0.7 }, Enum.EasingStyle.Sine, nil, rng:NextNumber(0, 0.25))
		Debris:AddItem(m, t + 0.35)
	end
	flash(pos, SHARD, 7 * s, 0.07)
	-- 2차(12-11): 가시 별 한 번 + 옅은 연기 + 떠오르는 반짝임
	Kit.emit(pos, { tex = "burst_star", n = 1, life = 0.16, size = { s * 2.4, s * 3.6 }, color = Kit.hot(SHARD, 0.6), bright = 2.4, le = 0.5, z = 0.5 })
	Kit.emit(pos, { tex = "smoke_a", n = 2, box = Vector3.one * s, life = { 0.6, 0.9 }, size = { s * 1.4, s * 2.4 }, color = Color3.fromRGB(120, 110, 140), li = 0.2, transp = { 0.35, 0.5, 1 }, speed = { 0.5, 1.5 }, z = -1 })
	Kit.emit(pos, {
		tex = "twinkle", n = math.clamp(math.floor(4 + s * 3), 4, 12), box = Vector3.one * s * 1.6, life = { 0.8, 1.4 }, size = { 0, 0.5, 0 },
		color = SHARD, bright = 2.4, le = 0.9, speed = { 0.5, 2 }, acc = Vector3.new(0, 3, 0), rotSpeed = { -60, 60 },
	})
end

---------------------------------------------------------------- 레벨 업 (2차: 금빛 빛살이 솟고 발밑에 문양 · 꺾쇠가 오른다)
local GOLD = Color3.fromRGB(226, 190, 110)
function Vfx.levelUp(root: BasePart)
	local g = groundAt(root.Position, 8) or (root.Position - Vector3.new(0, 3, 0))
	local pale = Kit.hot(GOLD, 0.45)
	Kit.floor("shock", g, 15, pale, { life = 0.45, flip = true, from = 0.4, grow = 1.05, bright = 1.7, z = 3 })
	Kit.floor("circle_rune", g, 10, GOLD, { life = 1.5, fadeIn = 0.1, fadeOut = 0.6, spin = 70, bright = 1.7, t0 = 0.1, z = 1 })
	local rb = Kit.base("ring_wave_a")
	local rm = Kit.mesh("ring_wave_a", CFrame.new(g + Vector3.new(0, 0.1, 0)), Vector3.new(1.6, 2.4, 1.6), pale, { origin = true })
	if rm then
		Kit.tween(rm, 0.45, { Size = rb * Vector3.new(7.5, 0.4, 7.5), Transparency = 0.9, Color = GOLD })
		Kit.kill(rm, 0.46)
	end
	for i = 1, 9 do -- 위로 쏘아지는 빛살
		local a = (i / 9) * math.pi * 2
		local at = g + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(1.6, 2.6)
		local m = Kit.mesh("spindle", CFrame.new(at), Vector3.new(1.3, 0.5, 1.3), WHITE, { origin = true })
		if m then
			Kit.tween(m, rng:NextNumber(0.35, 0.55), {
				CFrame = m.CFrame + Vector3.new(0, rng:NextNumber(7, 11), 0), Size = m.Size * Vector3.new(0.3, 2.6, 0.3), Color = GOLD, Transparency = 0.65,
			}, nil, nil, i * 0.02)
			Kit.kill(m, 0.8)
		end
	end
	Kit.emit(CFrame.new(g + Vector3.new(0, 0.5, 0)), {
		tex = "chevron", n = 6, box = Vector3.new(4, 0.4, 4), life = { 0.8, 1.1 }, size = { 0.7, 1.0, 0.8 }, color = GOLD, bright = 2.2, le = 0.6,
		speed = { 5, 8 }, spread = 4, rot = { 0, 0 }, transp = { 0, 0, 1 }, orient = "FacingCameraWorldUp", delay = 0.1,
	})
	Kit.emit(g + Vector3.new(0, 1, 0), {
		tex = "twinkle", n = 16, box = Vector3.new(5, 1, 5), life = { 0.8, 1.4 }, size = { 0, 0.55, 0 }, color = pale, bright = 2.6, le = 0.9,
		speed = { 3, 7 }, spread = 16, drag = 1, rotSpeed = { -60, 60 },
	})
	Kit.board("rays", g + Vector3.new(0, 3, 0), 16, pale, { life = 0.5, fadeOut = 0.35, spin = 40, bright = 2, from = 0.6, grow = 1.1, double = true })
	flash(g + Vector3.new(0, 3, 0), GOLD, 16, 0.12)
end

---------------------------------------------------------------- 구르기 먼지 (2차: 뭉게 먼지 그림)
local DUSTC = Color3.fromRGB(132, 118, 100)
function Vfx.dashDust(pos: Vector3, dir: Vector3)
	if Settings.get("lowFx") then -- 설정 「효과 줄이기」: 흙먼지 생략
		return
	end
	local g = groundAt(pos, 6)
	if not g then
		return
	end
	local back = -Vector3.new(dir.X, 0, dir.Z)
	back = if back.Magnitude < 0.01 then Vector3.new(0, 0, 1) else back.Unit
	local at = g + Vector3.new(0, 0.7, 0)
	Kit.emit(CFrame.lookAt(at, at + back + Vector3.new(0, 0.25, 0)), {
		tex = "smoke_b", n = 3, dir = "Front", spread = 28, box = Vector3.new(1.6, 0.3, 0.6), life = { 0.4, 0.6 }, size = { 1.3, 2.6, 2.9 },
		color = { DUSTC, Kit.dark(DUSTC, 0.8) }, li = 0.4, speed = { 3, 6 }, drag = 3, rot = { -20, 20 }, rotSpeed = { -30, 30 }, z = -0.5,
	})
end

-- 다른 사람 레벨 업도 보이게: 모든 플레이어의 Level 이 오르면 그 자리에서 재생
function Vfx.start()
	Kit.preload()
	local function watch(pl: Player)
		local last = pl:GetAttribute("Level")
		pl:GetAttributeChangedSignal("Level"):Connect(function()
			local now = pl:GetAttribute("Level")
			if typeof(last) == "number" and typeof(now) == "number" and now > last then
				local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				if root and root:IsA("BasePart") then
					Vfx.levelUp(root)
				end
			end
			last = now
		end)
	end
	for _, pl in Players:GetPlayers() do
		watch(pl)
	end
	Players.PlayerAdded:Connect(watch)
end

---------------------------------------------------------------- 내가 맞음
local BLOOD = Color3.fromRGB(215, 60, 50)
function Vfx.hurt(pos: Vector3)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local c = pos - Vector3.new(0, 2.6, 0)
	local toCam = cam.CFrame.Position - c
	if toCam.Magnitude < 0.5 then
		return
	end
	local facing = CFrame.lookAt(c + toCam.Unit * 1.2, cam.CFrame.Position)
	local a0 = rng:NextNumber(0, math.pi)
	for i = 1, 2 do
		local len = rng:NextNumber(2.6, 3.6)
		local s = ellipsoid({ Color = BLOOD, Size = Vector3.new(len, 0.32, 0.1), CFrame = facing * CFrame.Angles(0, 0, a0 + (i - 1) * 1.3) })
		tween(s, 0.14, { Size = Vector3.new(len * 1.3, 0.02, 0.05), Transparency = 0.5 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.03)
		Debris:AddItem(s, 0.18)
	end
	for _ = 1, 4 do
		local out = facing * CFrame.Angles(0, 0, rng:NextNumber(0, math.pi * 2))
		local chip = part({ Color = BLOOD, Size = Vector3.one * rng:NextNumber(0.14, 0.26), CFrame = out })
		tween(chip, rng:NextNumber(0.2, 0.3), {
			Position = (out * CFrame.new(rng:NextNumber(1.2, 2.6), 0, 0)).Position - Vector3.new(0, 0.8, 0), Size = Vector3.one * 0.03,
		})
		Debris:AddItem(chip, 0.32)
	end
end

---------------------------------------------------------------- 회복(물약): 초록 십자·반짝임이 몸을 따라 떠오른다 (2차)
local HEAL = Color3.fromRGB(120, 220, 130)
function Vfx.heal(root: BasePart, time: number)
	local g = groundAt(root.Position, 8)
	if g then
		Kit.floor("ring", g, 6, HEAL, { life = 0.5, from = 0.3, grow = 1.1, fadeOut = 0.3, bright = 2, z = 2 })
	end
	local att = Instance.new("Attachment")
	att.Parent = root
	local function emitter(tex: string, rate: number, size, speed: number, bright: number)
		local e = Instance.new("ParticleEmitter")
		e.Texture = Assets.tex[tex].id
		e.Rate = rate
		e.Lifetime = NumberRange.new(0.6, 1.0)
		e.Size = Kit.seq(size)
		e.Color = ColorSequence.new(HEAL)
		e.Transparency = Kit.seq({ 0, 0, 1 })
		e.LightInfluence = 0
		e.LightEmission = 0.6
		e.Brightness = bright
		e.Speed = NumberRange.new(0.2, 0.6)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Acceleration = Vector3.new(0, speed, 0)
		e.Rotation = NumberRange.new(0)
		e.Shape = Enum.ParticleEmitterShape.Sphere
		e.Parent = att
	end
	emitter("plus", 7, { 0.3, 0.6, 0.5 }, 9, 2)
	emitter("twinkle", 6, { 0, 0.4, 0 }, 6, 2.4)
	task.delay(math.clamp(time, 0.4, 6), function()
		for _, e in att:GetChildren() do
			if e:IsA("ParticleEmitter") then
				e.Enabled = false
			end
		end
		Debris:AddItem(att, 1.2)
	end)
end

---------------------------------------------------------------- 정수 흡수: 정수 색 빛이 몸으로 빨려 들어간 뒤 퍼진다
function Vfx.absorb(root: BasePart, color: Color3)
	local c = root.Position
	local hot = color:Lerp(WHITE, 0.5)
	for i = 1, 14 do
		local a = (i / 14) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local from = c + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(4, 6.5) + Vector3.new(0, rng:NextNumber(-2, 3), 0)
		local m = part({ Color = hot, Size = Vector3.new(0.14, 0.14, rng:NextNumber(0.6, 1.1)), CFrame = CFrame.lookAt(from, c) })
		local t = rng:NextNumber(0.35, 0.55)
		tween(m, t, {
			CFrame = CFrame.lookAt(c + (from - c).Unit * 0.4, c), Size = Vector3.new(0.05, 0.05, 0.3), Color = color,
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In, i * 0.02)
		Debris:AddItem(m, t + i * 0.02 + 0.03)
	end
	task.delay(0.6, function()
		if not root.Parent then
			return
		end
		local p = root.Position
		local shell = part({ Shape = Enum.PartType.Ball, Color = color, Transparency = 0.35, Size = Vector3.one * 2.5, CFrame = CFrame.new(p) })
		tween(shell, 0.35, { Size = Vector3.one * 8, Transparency = 1 })
		Debris:AddItem(shell, 0.4)
		local g = groundAt(p, 8)
		if g then
			Kit.floor("shock", g, 12, Kit.hot(color, 0.5), { life = 0.4, flip = true, from = 0.4, grow = 1.05, bright = 1.7, z = 2 })
			Kit.floor("ring", g, 9, color, { life = 0.45, from = 0.3, grow = 1.1, fadeOut = 0.3, bright = 2, z = 3 })
		end
		Kit.emit(p, { tex = "burst_star", n = 1, life = 0.18, size = { 5, 8 }, color = Kit.hot(color, 0.7), bright = 2.6, le = 0.5, z = 0.5 })
		Kit.emit(p, { tex = "twinkle", n = 10, box = Vector3.new(4, 5, 4), life = { 0.5, 1.0 }, size = { 0, 0.5, 0 }, color = Kit.hot(color, 0.4), bright = 2.4, le = 0.9, speed = { 1, 4 } })
		flash(p, color, 14, 0.1)
	end)
end

return Vfx
