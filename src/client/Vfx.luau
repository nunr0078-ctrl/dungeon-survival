-- 전투 이펙트 (12-06, 6.5-B 1차): 로우폴리 덩어리 스타일
--   시험판 VFX_Tests.StylizedSlam(사용자 OK)과 같은 재료 — 기본 Part + 트윈, 그림(텍스처) 없이
--   원칙: 빛은 첫 프레임에 꽉 찼다가 서서히 말고 뚝 끊긴다 · 색은 흰 속 → 본색 → 어두운 끝 3단
--   서버 CombatEvent(slash·burst·disc·beam·zone·dmg)를 CombatClient가 받아 여기로 넘긴다
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent.Settings)

local Vfx = {}

local WHITE = Color3.new(1, 1, 1)
local DUST = { Color3.fromRGB(132, 116, 96), Color3.fromRGB(108, 96, 82), Color3.fromRGB(150, 134, 110) }
local ROCK = { Color3.fromRGB(78, 74, 72), Color3.fromRGB(62, 58, 58), Color3.fromRGB(92, 86, 80) }
local rng = Random.new()

local folder: Folder? = nil
local function fxFolder(): Folder
	if not folder or not folder.Parent then
		local f = Instance.new("Folder")
		f.Name = "VfxFX"
		f.Parent = Workspace
		folder = f
	end
	return folder :: Folder
end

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
	l.Color = color
	l.Range = math.min(range, 40)
	l.Brightness = 3
	l.Shadows = false
	l.Parent = p
	Debris:AddItem(p, dur)
end

---------------------------------------------------------------- 베기
-- 초승달 모양 호를 조각 여러 개로 — 한쪽 끝에서 반대쪽으로 쓸고 지나간 뒤 뚝 끊긴다
local sweepFlip = false
function Vfx.slash(pos: Vector3, dir: Vector3, range: number, big: boolean, color: Color3)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	flat = if flat.Magnitude < 0.01 then Vector3.new(0, 0, -1) else flat.Unit
	sweepFlip = not sweepFlip
	local sign = if sweepFlip then 1 else -1
	local R = math.clamp(range * 0.62, 3, 13)
	local span = math.rad(if big then 185 else 140)
	local W = (if big then 0.34 else 0.2) * R -- 가운데 폭
	local thick = if big then 0.22 else 0.14
	local center = pos + Vector3.new(0, 0.4, 0)
	local base = CFrame.lookAt(center, center + flat) * CFrame.Angles(0, 0, math.rad(sign * rng:NextNumber(8, 26)))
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
				p.Color = color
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

---------------------------------------------------------------- 바닥 찾기
local function groundAt(pos: Vector3, down: number): Vector3?
	local ex: { Instance } = { fxFolder() }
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
	local res = Workspace:Raycast(pos + Vector3.new(0, 1.5, 0), Vector3.new(0, -(down + 1.5), 0), params)
	return if res then res.Position else nil
end

-- 바닥을 따라 퍼지는 고리(조각 여러 개가 바깥으로 밀려나며 얇아진다)
local function ringWave(c: Vector3, r: number, color: Color3, dur: number)
	local N = 14
	local hot = color:Lerp(WHITE, 0.6)
	local dark = darker(color, 0.5)
	local r0 = r * 0.25
	for i = 1, N do
		local rot = CFrame.new(c) * CFrame.Angles(0, (i / N) * math.pi * 2, 0)
		local p = part({
			Color = hot, Size = Vector3.new(2 * math.pi * r0 / N * 1.15, 0.16, math.max(r * 0.12, 0.3)),
			CFrame = rot * CFrame.new(0, 0.12, -r0),
		})
		tween(p, dur, {
			Size = Vector3.new(2 * math.pi * r / N * 1.15, 0.03, 0.05),
			CFrame = rot * CFrame.new(0, 0.12, -r), Color = dark, Transparency = 0.5,
		})
		Debris:AddItem(p, dur + 0.03)
	end
end

-- 묵직한 충격이 바닥에 닿았을 때: 먼지 덩어리 + 튀는 돌 + (크면) 솟았다 가라앉는 금 간 바닥 돌
local function slam(g: Vector3, r: number)
	local k = r / 5
	for i = 1, math.clamp(math.floor(r * 1.3), 5, 10) do
		local a = rng:NextNumber(0, math.pi * 2)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local sz = rng:NextNumber(2.6, 4.2) * k
		local b = part({
			Shape = Enum.PartType.Ball, Material = Enum.Material.SmoothPlastic, Color = DUST[rng:NextInteger(1, #DUST)],
			Size = Vector3.one * 0.5 * k, Position = g + dir * r * 0.3 + Vector3.new(0, 0.6 * k, 0),
		})
		tween(b, 0.18, { Size = Vector3.one * sz, Position = g + dir * r * 0.85 + Vector3.new(0, 1.2 * k, 0) }, Enum.EasingStyle.Back)
		tween(b, 0.5, { Size = Vector3.one * 0.15, Position = g + dir * r * 1.25 + Vector3.new(0, 2.4 * k, 0), Transparency = 0.6 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.2)
		Debris:AddItem(b, 0.75)
	end
	for _ = 1, math.clamp(math.floor(r), 3, 8) do
		local a = rng:NextNumber(0, math.pi * 2)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local s = rng:NextNumber(0.5, 1.2) * math.max(k, 0.7)
		local far = r * rng:NextNumber(0.7, 1.5)
		local rock = part({
			Material = Enum.Material.SmoothPlastic, Color = ROCK[rng:NextInteger(1, #ROCK)], Size = Vector3.new(s, s * 0.8, s * 1.1),
			CFrame = CFrame.new(g + Vector3.new(0, 0.5, 0)) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6)),
		})
		local up = rng:NextNumber(2.5, 5) * math.max(k, 0.7)
		local t = rng:NextNumber(0.22, 0.32)
		tween(rock, t, { Position = g + dir * far * 0.55 + Vector3.new(0, up, 0), Orientation = rock.Orientation + Vector3.new(120, 80, 60) })
		tween(rock, t * 1.1, { Position = g + dir * far + Vector3.new(0, 0.2, 0), Size = Vector3.one * 0.05 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, t)
		Debris:AddItem(rock, t * 2.2 + 0.05)
	end
	if r >= 5 then
		for i = 1, 7 do
			local a = (i / 7) * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
			local at = g + Vector3.new(math.cos(a), 0, math.sin(a)) * r * 0.7
			local cf = CFrame.lookAt(at, g) * CFrame.Angles(math.rad(-28), 0, 0)
			local st = part({
				Material = Enum.Material.SmoothPlastic, Color = ROCK[rng:NextInteger(1, #ROCK)],
				Size = Vector3.new(2.2, 1.2, 1.6) * math.min(k, 1.6), CFrame = cf - Vector3.new(0, 1.2 * k, 0),
			})
			tween(st, 0.12, { CFrame = cf + Vector3.new(0, 0.15, 0) }, Enum.EasingStyle.Back)
			tween(st, 0.5, { CFrame = cf - Vector3.new(0, 1.8 * k, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 1.5)
			Debris:AddItem(st, 2.1)
		end
	end
end

---------------------------------------------------------------- 폭발
-- 흰 속이 첫 프레임에 꽉 → 본색 껍데기가 부풀며 사라짐 → 조각이 튀고 어두운 연기가 남는다
function Vfx.burst(pos: Vector3, r: number, color: Color3, dur: number)
	r = math.max(r, 0.6)
	dur = math.clamp(dur, 0.15, 1.2)
	local hot = color:Lerp(WHITE, 0.75)
	local core = part({ Shape = Enum.PartType.Ball, Color = hot, Size = Vector3.one * r * 1.25, CFrame = CFrame.new(pos) })
	tween(core, 0.07, { Size = Vector3.one * r * 0.2 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.05)
	Debris:AddItem(core, 0.13)
	local shell = part({ Shape = Enum.PartType.Ball, Color = color, Transparency = 0.25, Size = Vector3.one * r * 1.1, CFrame = CFrame.new(pos) })
	tween(shell, dur, { Size = Vector3.one * r * 2, Transparency = 1 })
	Debris:AddItem(shell, dur + 0.05)
	local dark = darker(color, 0.5)
	for _ = 1, math.clamp(math.floor(r * 2.2), 4, 12) do
		local d = rng:NextUnitVector()
		d = Vector3.new(d.X, math.abs(d.Y) * 0.8 + 0.1, d.Z).Unit
		local s = r * rng:NextNumber(0.1, 0.24)
		local c = part({
			Color = if rng:NextNumber() < 0.5 then hot else color, Size = Vector3.new(s, s, s),
			CFrame = CFrame.new(pos + d * r * 0.4) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6)),
		})
		local t = dur * rng:NextNumber(0.9, 1.4)
		tween(c, t, { Position = pos + d * r * rng:NextNumber(1.1, 1.9), Size = Vector3.one * 0.03, Color = dark })
		Debris:AddItem(c, t + 0.05)
	end
	local smoke = darker(color, 0.28):Lerp(Color3.fromRGB(40, 38, 40), 0.5)
	for _ = 1, math.clamp(math.floor(r * 1.2), 2, 7) do
		local d = rng:NextUnitVector()
		local s0 = r * rng:NextNumber(0.35, 0.6)
		local p = part({
			Shape = Enum.PartType.Ball, Material = Enum.Material.SmoothPlastic, Color = smoke, Transparency = 0.15,
			Size = Vector3.one * s0, CFrame = CFrame.new(pos + d * r * 0.3),
		})
		local t = dur * rng:NextNumber(1.5, 2.2)
		tween(p, t, { Size = Vector3.one * s0 * 1.9, Position = pos + d * r * 0.9 + Vector3.new(0, r * 0.5, 0), Transparency = 1 }, nil, nil, 0.04)
		Debris:AddItem(p, t + 0.1)
	end
	if r >= 2 then
		flash(pos, color, r * 3.5, 0.1)
	end
	if r >= 3.5 then
		local g = groundAt(pos, r + 2)
		if g then
			ringWave(g, r * 1.25, color, 0.3)
			slam(g, r)
		end
	end
end

---------------------------------------------------------------- 바닥 충격 고리
function Vfx.disc(pos: Vector3, r: number, color: Color3, dur: number)
	local g = groundAt(pos + Vector3.new(0, 2, 0), 9) or (pos - Vector3.new(0, 1.8, 0))
	dur = math.clamp(dur, 0.2, 1)
	local fill = part({
		Shape = Enum.PartType.Cylinder, Color = color, Transparency = 0.6,
		Size = Vector3.new(0.1, r * 0.5, r * 0.5), CFrame = CFrame.new(g + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.pi / 2),
	})
	tween(fill, dur, { Size = Vector3.new(0.1, r * 2, r * 2), Transparency = 1 })
	Debris:AddItem(fill, dur + 0.05)
	ringWave(g, r, color, dur)
	if r >= 6 then
		slam(g, r * 0.8)
	end
end

---------------------------------------------------------------- 광선·번개·불벽
-- 흰 심지가 첫 순간 꽉 찼다가 끊기고, 본색 몸통이 가늘어지며 사라진다. hold 가 있으면 그동안 유지
function Vfx.beam(a: Vector3, b: Vector3, w: number, h: number, color: Color3, hold: number, dur: number)
	local d = b - a
	if d.Magnitude < 0.05 then
		return
	end
	local up = if math.abs(d.Unit.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
	local cf = CFrame.lookAt((a + b) / 2, b, up)
	local body = part({ Color = color, Transparency = 0.3, Size = Vector3.new(w, h, d.Magnitude), CFrame = cf })
	local core = part({ Color = color:Lerp(WHITE, 0.8), Size = Vector3.new(w * 0.4, h * 0.4, d.Magnitude), CFrame = cf })
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = math.clamp(d.Magnitude, 6, 20)
	l.Brightness = if hold > 0 then 1.2 else 2
	l.Shadows = false
	l.Parent = body
	Debris:AddItem(core, math.max(hold, 0.05))
	tween(body, dur, { Size = Vector3.new(0.03, 0.03, d.Magnitude), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, hold)
	tween(l, dur, { Brightness = 0 }, nil, nil, hold)
	Debris:AddItem(body, hold + dur + 0.05)
	if hold <= 0 then -- 닿은 끝에 작은 섬광
		local cam = Workspace.CurrentCamera
		if cam then
			local s = math.clamp(math.max(w, h) * 3, 1.2, 5)
			local f = ellipsoid({ Color = color:Lerp(WHITE, 0.7), Size = Vector3.new(s, s, 0.2), CFrame = CFrame.lookAt(b, cam.CFrame.Position) })
			tween(f, 0.08, { Size = Vector3.new(0.1, 0.1, 0.1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.04)
			Debris:AddItem(f, 0.13)
		end
	end
end

---------------------------------------------------------------- 바닥 장판(중력장·경고 원)
function Vfx.zone(pos: Vector3, r: number, color: Color3, hold: number, dur: number)
	local g = groundAt(pos + Vector3.new(0, 2, 0), 9) or (pos - Vector3.new(0, 2.2, 0))
	local parts = {}
	table.insert(parts, part({
		Shape = Enum.PartType.Cylinder, Color = color, Transparency = 0.72,
		Size = Vector3.new(0.08, r * 2, r * 2), CFrame = CFrame.new(g + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.pi / 2),
	}))
	local N = math.clamp(math.floor(r * 2.5), 8, 18)
	local rim = color:Lerp(WHITE, 0.35)
	for i = 1, N do
		local rot = CFrame.new(g) * CFrame.Angles(0, (i / N) * math.pi * 2, 0)
		table.insert(parts, part({
			Color = rim, Transparency = 0.1, Size = Vector3.new(2 * math.pi * r / N * 0.7, 0.1, 0.22),
			CFrame = rot * CFrame.new(0, 0.1, -r),
		}))
	end
	for _, p in parts do
		tween(p, dur, { Transparency = 1 }, nil, nil, hold)
		Debris:AddItem(p, hold + dur + 0.05)
	end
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
end

---------------------------------------------------------------- 레벨 업
local GOLD = Color3.fromRGB(226, 190, 110)
function Vfx.levelUp(root: BasePart)
	local g = groundAt(root.Position, 8) or (root.Position - Vector3.new(0, 3, 0))
	ringWave(g, 6, GOLD, 0.5)
	for i = 1, 8 do
		local a = (i / 8) * math.pi * 2
		local base = g + Vector3.new(math.cos(a), 0, math.sin(a)) * 2.2
		local h = rng:NextNumber(5, 8)
		local bar = part({ Color = GOLD, Size = Vector3.new(0.2, 0.3, 0.2), CFrame = CFrame.new(base + Vector3.new(0, 0.15, 0)) })
		tween(bar, 0.16, { Size = Vector3.new(0.2, h, 0.2), Position = base + Vector3.new(0, h / 2, 0) }, nil, nil, i * 0.015)
		tween(bar, 0.4, { Size = Vector3.new(0.02, h * 1.2, 0.02), Position = base + Vector3.new(0, h * 0.9, 0), Transparency = 0.6 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.22 + i * 0.015)
		Debris:AddItem(bar, 0.8)
	end
	for _ = 1, 10 do
		local off = Vector3.new(rng:NextNumber(-2, 2), rng:NextNumber(0, 2), rng:NextNumber(-2, 2))
		local m = part({ Color = GOLD, Size = Vector3.one * rng:NextNumber(0.12, 0.2), CFrame = CFrame.new(g + off) })
		local t = rng:NextNumber(0.8, 1.3)
		tween(m, t, { Position = g + off + Vector3.new(0, rng:NextNumber(4, 7), 0), Size = Vector3.one * 0.02 }, Enum.EasingStyle.Sine, nil, rng:NextNumber(0, 0.3))
		Debris:AddItem(m, t + 0.4)
	end
	flash(g + Vector3.new(0, 3, 0), GOLD, 16, 0.12)
end

---------------------------------------------------------------- 구르기 먼지
function Vfx.dashDust(pos: Vector3, dir: Vector3)
	if Settings.get("lowFx") then -- 설정 「효과 줄이기」: 흙먼지 생략
		return
	end
	local g = groundAt(pos, 6)
	if not g then
		return
	end
	local back = -Vector3.new(dir.X, 0, dir.Z)
	back = if back.Magnitude < 0.01 then Vector3.zero else back.Unit
	for _ = 1, 5 do
		local side = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1))
		local sz = rng:NextNumber(1, 1.8)
		local b = part({
			Shape = Enum.PartType.Ball, Material = Enum.Material.SmoothPlastic, Color = DUST[rng:NextInteger(1, #DUST)],
			Size = Vector3.one * 0.4, Position = g + side * 0.8 + Vector3.new(0, 0.4, 0),
		})
		tween(b, 0.15, { Size = Vector3.one * sz, Position = g + side + back * 1.2 + Vector3.new(0, 0.8, 0) }, Enum.EasingStyle.Back)
		tween(b, 0.3, { Size = Vector3.one * 0.1, Position = g + side + back * 2.4 + Vector3.new(0, 1.5, 0), Transparency = 0.6 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.16)
		Debris:AddItem(b, 0.5)
	end
end

-- 다른 사람 레벨 업도 보이게: 모든 플레이어의 Level 이 오르면 그 자리에서 재생
function Vfx.start()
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

---------------------------------------------------------------- 회복(물약): 초록 빛줄기가 몸 둘레에서 올라간다
local HEAL = Color3.fromRGB(120, 220, 130)
function Vfx.heal(root: BasePart, time: number)
	for i = 1, math.clamp(math.floor(time / 0.2), 3, 20) do
		task.delay((i - 1) * 0.2, function()
			if not root.Parent then
				return
			end
			for _ = 1, 2 do
				local from = root.Position + Vector3.new(rng:NextNumber(-1.6, 1.6), rng:NextNumber(-2.5, -0.5), rng:NextNumber(-1.6, 1.6))
				local m = part({ Color = HEAL, Size = Vector3.new(0.12, rng:NextNumber(0.5, 0.9), 0.12), CFrame = CFrame.new(from) })
				local t = rng:NextNumber(0.5, 0.8)
				tween(m, t, { Position = from + Vector3.new(0, rng:NextNumber(2.5, 4), 0), Size = Vector3.new(0.03, 0.2, 0.03), Transparency = 0.5 })
				Debris:AddItem(m, t + 0.03)
			end
		end)
	end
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
			ringWave(g, 5, color, 0.4)
		end
		flash(p, color, 14, 0.1)
	end)
end

return Vfx
