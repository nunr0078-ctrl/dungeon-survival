-- 포탈 모양(12-24 사용자 「공 말고 포탈로 만들어야지 — 파란 에너지가 도는 포탈, 마을 포탈 가운데 이펙트도 더 좋게」). 마을·던전이 같은 것을 씀
--   자리는 서버(PortalGate)가 꼬리표 VfxPortal 로 알려 준다: 부품의 LookVector = 앞, 속성 R 반지름 · Depth 깊이 배율(마을은 돌 고리 두께에 맞춰 얕게) · OpenAt 열린 때 · From 기운이 새어 나오는 곳
--   겹(뒤 → 앞): 깊은 속(안으로 파인 그릇) · 굵은 소용돌이 두 벌 · 가는 빛 결 두 벌 · 둘레 불길 세 벌 + 도는 불티 · 빨려 드는 줄기 · 테를 타는 번개 · 반짝
--   겹마다 깊이와 도는 빠르기가 달라서 옆으로 걸으면 속이 움직여 보인다(납작한 그림을 돌리던 예전 마을 포탈의 문제)
--   어느 쪽에서 봐도 안으로 파인 구멍(12-24 사용자 「거기 뒤 볼록 나오던데」): 그릇은 늘 보는 사람 쪽을 앞으로 삼고, 비스듬할수록 얕아져 옆에서는 납작한 원 → 그릇 겉면이 테 밖으로 나오지 않음(faceEye)
--   모형·재질 ReplicatedStorage.VFX.Portal ← tools/portal_energy.py (모형 104357778039627). 모형은 +Z 가 앞
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local VfxAssets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local Kit = require(script.Parent.VfxKit)
local St = require(script.Parent.VfxStreak)
local Sfx = require(script.Parent.Sfx)

local PortalFx = {}
local V3, rgb = Vector3.new, Color3.fromRGB
local rng = Random.new()
local TAU = math.pi * 2
local PAL = { hot = rgb(214, 240, 255), main = rgb(74, 160, 255), deep = rgb(20, 66, 210), dark = rgb(8, 16, 52), dust = rgb(150, 180, 214), rock = rgb(90, 104, 130) }
local OPEN = 1.5 -- 열리는 데 걸리는 시간
local BOWL = 0.62 -- 가장 깊은 그릇의 깊이(반지름 배, tools/portal_energy.py 의 bowl)

-- 겹: 모형, 재질, 크기(반지름 배), 앞뒤(반지름 배, + 앞), 도는 빠르기(초당 라디안, - 가 앞에서 볼 때 시계 방향), 빛 세기, 투명, 색
local LAYERS = {
	{ mesh = "bowl", skin = "abyss", k = 0.99, z = 0, spin = -0.12, glow = 0.34, tr = 0, deep = 0.31 },
	{ mesh = "bowl", skin = "arms", k = 0.985, z = 0.03, spin = -0.26, glow = 0.2, tr = 0.35, deep = 0.31, at = 1.1, tint = rgb(120, 160, 255), far = true },
	{ mesh = "mid", skin = "arms", k = 0.985, z = 0.01, spin = -0.5, glow = 0.34, tr = 0.05, deep = 0.17 },
	{ mesh = "mid", skin = "fil", k = 0.985, z = 0.03, spin = -0.68, glow = 0.55, tr = 0.35, deep = 0.17, at = 2.4, far = true },
	{ mesh = "veil", skin = "fil", k = 0.985, z = 0.01, spin = -0.95, glow = 0.95, tr = 0, deep = 0.06 },
	{ mesh = "rim", skin = "rim_b", k = 1, z = 0.015, spin = -0.85, glow = 0.55, tr = 0.05, deep = 0, rim = true },
	{ mesh = "rim", skin = "rim_a", k = 1.005, z = 0.03, spin = -1.45, glow = 0.75, tr = 0, deep = 0, rim = true },
	{ mesh = "rim", skin = "rim_a", k = 1.05, z = 0.045, spin = -2.2, glow = 0.4, tr = 0.45, deep = 0, at = 2, rim = true, far = true },
}

local function lib(): Instance
	return ReplicatedStorage:WaitForChild("VFX"):WaitForChild("Portal")
end

local function emitter(tex: string, parent: Instance, props): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = VfxAssets.tex[tex].id
	e.LightInfluence = 0
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

-- 그림이 다 오기 전에 보이면 포탈이 통째로 하얀 공이 된다(12-25 2층 도착 자리에서 몇 초씩). 쓰는 물체가 하나도 없으면 그림이 내려가서 다음 포탈에서 또 그렇게 됨
--   → 처음 한 번 화면 구석에 점만 하게 그려 받아 두고, 지우지 않고 땅속에 감춰 붙잡아 둔다. 다 온 뒤에 겹을 켠다
--   「다 왔다」는 표시 뒤에도 HOLD_FRAMES 장을 더 그리고 나서 켬(여러 장을 한 재질로 합치는 짬 — 균열에서 같은 문제를 확인, 12-25)
local HOLD_FRAMES = 30
local held: { MeshPart } = {}
local heldAt = 0
local heldIds: { string } = {}
local heldN = 0
local come = false
local function hold()
	local L = lib() :: any
	heldAt = os.clock()
	for _, s in L:GetChildren() do
		if s:IsA("SurfaceAppearance") then
			local p = L.veil:Clone() :: MeshPart
			p.Name, p.Size, p.Transparency = "Hold_" .. s.Name, V3(0.02, 0.02, 0.01), 0.97
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			local sa = s:Clone()
			sa.Parent = p
			p.Parent = Kit.folder()
			table.insert(held, p)
			for _, c in { sa.ColorMapContent, sa.EmissiveMaskContent, sa.RoughnessMapContent } do
				if c.Uri and c.Uri ~= "" then
					table.insert(heldIds, c.Uri)
				end
			end
		end
	end
end
local function fetched(): boolean
	for _, id in heldIds do
		local st = ContentProvider:GetAssetFetchStatus(id)
		if st == Enum.AssetFetchStatus.None or st == Enum.AssetFetchStatus.Loading then
			return false
		end
	end
	return true
end
local function holdStep(cam: CFrame)
	if #held == 0 or come then
		return
	end
	if heldN > 0 or fetched() then
		heldN += 1
	end
	come = heldN > HOLD_FRAMES or os.clock() - heldAt > 8
	for i, p in held do
		p.CFrame = if come then CFrame.new(0, -4000, 0) else cam * CFrame.new(-1.0 - i * 0.03, -0.64, -1)
	end
end
local function arrived(): boolean
	return come
end

local function build(host: BasePart): any
	local L = lib() :: any
	local R = host:GetAttribute("R") or 4
	local base = host.CFrame * CFrame.Angles(0, math.pi, 0) -- 여기서부터 +Z = 앞
	local model = Instance.new("Model")
	model.Name = "PortalLook"
	local self: any = { host = host, model = model, R = R, base = base, fixed = base, back = base * CFrame.Angles(0, math.pi, 0), hollow = 1, layers = {}, clock = 0, depth = host:GetAttribute("Depth") or 1, born = os.clock(), nextArc = 0, nextStreak = 0, shown = -1 }
	for i, d in LAYERS do
		local p = L[d.mesh]:Clone() :: MeshPart
		p.Name = d.skin .. i
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		local sa = L[d.skin .. "_skin"]:Clone() :: SurfaceAppearance
		sa.EmissiveStrength = d.glow
		if d.tint then
			sa.Color, sa.EmissiveTint = d.tint, d.tint
		end
		sa.Parent = p
		p.Transparency = d.tr
		p.Parent = model
		table.insert(self.layers, { p = p, sa = sa, d = d, a = d.at or 0, unit = L[d.mesh].Size / 100 })
	end

	-- 가운데에서 배어 나오는 빛 · 둘레를 도는 불티 · 반짝
	local hub = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = base })
	hub.Name, hub.Parent = "Hub", model
	self.hub = hub
	self.halo = emitter("svd_glow", hub, {
		Rate = 6, Lifetime = NumberRange.new(0.8), Speed = NumberRange.new(0), LockedToPart = true, ZOffset = -R * 0.9, LightEmission = 0.7, Brightness = 0.6,
		Color = ColorSequence.new(PAL.deep:Lerp(PAL.main, 0.4)), Transparency = Kit.seq({ 1, 0.82, 1 }), Size = Kit.seq(R * 4.2),
	})
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Shadows = rgb(96, 160, 255), math.clamp(R * 5.5, 20, 60), false
	light.Parent = hub
	self.light = light
	self.wheel = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = base })
	self.wheel.Name, self.wheel.Parent = "Wheel", model
	self.dust = {}
	for i = 1, 6 do
		local at = Instance.new("Attachment")
		at.Position = V3(math.cos(i / 6 * TAU), math.sin(i / 6 * TAU), 0) * R * 1.02
		at.Parent = self.wheel
		table.insert(self.dust, emitter("svd_dot", at, {
			Rate = 7, Lifetime = NumberRange.new(0.5, 1.3), Speed = NumberRange.new(0.1 * R, 0.3 * R), SpreadAngle = Vector2.new(180, 180), Drag = 1.4, Acceleration = V3(0, 0.12 * R, 0),
			LightEmission = 0.6, Brightness = 2.6, Color = ColorSequence.new(PAL.hot, PAL.main), Transparency = Kit.seq({ 0.05, 0.5, 0.1, 0.6, 1 }), Size = Kit.seq({ 0.035 * R, 0.028 * R, 0.01 * R }),
		}))
		if i % 2 == 0 then
			table.insert(self.dust, emitter("svd_glint_a", at, {
				Rate = 0.8, Lifetime = NumberRange.new(0.3, 0.45), Speed = NumberRange.new(0), LightEmission = 0.5, Brightness = 2.2, ZOffset = 0.6, Rotation = NumberRange.new(0, 90),
				Color = ColorSequence.new(PAL.hot), Transparency = Kit.seq({ 0.1, 0, 1 }), Size = Kit.seq({ 0, 0.42 * R, 0 }),
			}))
		end
	end
	model.Parent = Kit.folder()
	return self
end

-- 보는 쪽을 앞으로 돌리고(뒤에서도 파인 구멍), 그 각도에서 그릇이 테 밖으로 나오지 않을 만큼만 깊게
--   그릇 끝이 테 안에 있으려면 깊이 ≤ (판에서 눈까지 거리 ÷ 옆으로 벗어난 거리). 판에 다가설수록 0 → 뒤로 돌거나 뚫고 지나갈 때 튀지 않음
local function faceEye(self: any, eye: Vector3)
	local e = self.fixed:PointToObjectSpace(eye)
	local z, side = math.abs(e.Z), math.sqrt(e.X * e.X + e.Y * e.Y)
	self.base = if e.Z >= 0 then self.fixed else self.back
	local room = math.min(0.85 * z / math.max(side, 0.01), 0.45 * z / self.R)
	local x = room / (BOWL * self.depth)
	self.hollow = x / (1 + x ^ 3) ^ (1 / 3)
end

-- 앞에서 본 원 위의 자리(각도, 반지름 배, 앞으로)
local function on(self: any, a: number, k: number, z: number?): Vector3
	return self.base * V3(math.cos(a) * self.R * k, math.sin(a) * self.R * k, (z or 0) * self.R)
end

-- 소용돌이를 따라 휘어 들며 빨려 드는 가는 빛줄기. 원 안쪽에서만(밖에서 나오면 별똥별처럼 따로 놂)
local function suck(self: any)
	local R = self.R
	local a, far = rng:NextNumber(0, TAU), rng:NextNumber(0.7, 0.96)
	local pos = on(self, a, far, rng:NextNumber(0.06, 0.2))
	local tan = self.base:VectorToWorldSpace(V3(math.sin(a), -math.cos(a), 0)) -- 시계 방향
	local inn = (on(self, a, 0) - pos).Unit
	local sp = R * rng:NextNumber(1.0, 1.4)
	St.one(pos, tan * sp + inn * sp * 0.2, {
		P = PAL, w = 0.011 * R, len = 0.26 * R, life = { 0.45, 0.75 }, acc = inn * (sp * sp / (R * far) * 1.25), dots = 9, dotAcc = Vector3.zero, glow = 0.7,
	})
end

-- 테를 따라 튀는 짧은 번개
local function arc(self: any)
	local a, w = rng:NextNumber(0, TAU), rng:NextNumber(0.35, 0.75)
	Kit.bolt(on(self, a, 1.0, 0.05), on(self, a - w, rng:NextNumber(0.9, 1.12), 0.1), PAL.main, 0.013 * self.R, 0.09 * self.R, 0.16, 2)
end

local function outBack(u: number): number
	local s = 1.4
	u -= 1
	return u * u * ((s + 1) * u + s) + 1
end
local function ease(a: number, b: number, x: number): number
	local u = math.clamp((x - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end

-- 열리는 순간들(한 번씩)
local function openBeats(self: any, t: number)
	local c = self.base.Position
	local done = self.beats
	local function beat(name: string, at: number, fn: () -> ())
		if t >= at and not done[name] then
			done[name] = true
			if t < at + 0.35 then
				fn()
			end
		end
	end
	beat("seed", 0, function() -- 비석의 금에서 기운이 새어 나와 한 점으로 모임
		Sfx.layer("rise", c, { vol = 0.8 })
		Sfx.layer("backSuck", c, { vol = 0.7 })
		local from = self.host:GetAttribute("From")
		St.stream(46, 0.5, function()
			local p = if from then from + V3(rng:NextNumber(-2.4, 2.4), rng:NextNumber(-5, 5), rng:NextNumber(-2.4, 2.4)) else on(self, rng:NextNumber(0, TAU), rng:NextNumber(1.1, 1.6), 0.2)
			return p, (c - p) * rng:NextNumber(2.2, 3.2)
		end, { P = PAL, w = 0.12, lenT = 0.12, life = { 0.3, 0.42 }, dots = 14, dotAcc = Vector3.zero })
	end)
	beat("burst", 0.5, function() -- 고리가 벌어지며 터짐
		Sfx.layer("boom", c, { vol = 0.55, pitch = 1.1 })
		Sfx.layer("shock", c, { vol = 0.6 })
		Sfx.layer("shimmer", c, { vol = 0.9 })
		Kit.flash(c + self.base.LookVector * -3, PAL.main, 34, 0.35, 3)
		St.burst(26, function()
			local a = rng:NextNumber(0, TAU)
			local out = self.base:VectorToWorldSpace(V3(math.cos(a), math.sin(a), rng:NextNumber(-0.1, 0.35)))
			local tan = self.base:VectorToWorldSpace(V3(math.sin(a), -math.cos(a), 0))
			return c + out * self.R * 0.35, (out * 2.6 + tan * 2.2) * self.R * rng:NextNumber(0.7, 1.25)
		end, { P = PAL, w = 0.034 * self.R, lenT = 0.07, life = { 0.3, 0.55 }, drag = 2.2, dots = 18, dotAcc = V3(0, -2, 0) })
		for i = 1, 5 do
			task.delay(i * 0.07, arc, self)
		end
		local g = Kit.ground(c, self.R * 2)
		if g then
			Kit.dustRing(g, self.R * 0.6, PAL.dust, 10)
		end
	end)
end

local function draw(self: any, dt: number, dist: number, eye: Vector3)
	faceEye(self, eye)
	self.clock += dt
	local t, R = self.clock, self.R
	local ring, core, fast = 1, 1, 1
	local at = self.host:GetAttribute("OpenAt")
	if at and not self.opened then
		local u = Workspace:GetServerTimeNow() - at
		if u >= OPEN then
			self.opened = true
		else
			self.beats = self.beats or {}
			openBeats(self, u)
			ring = if u < 0.5 then 0.05 + 0.07 * ease(0, 0.5, u) else 0.12 + 0.88 * outBack(math.clamp((u - 0.5) / 0.55, 0, 1))
			core = ease(0.62, 1.25, u)
			fast = 1 + 5 * (1 - ease(0.5, OPEN, u))
		end
	end
	if not arrived() then
		self.born = os.clock()
	end
	local veilIn = ease(0.25, 0.9, os.clock() - self.born) -- 새로 세운 포탈도 그림이 붙을 짬을 준다
	core *= veilIn
	local near = dist < 110
	local breath = 1 + 0.012 * math.sin(t * 1.9)
	local pulse = 1 + 0.10 * math.sin(t * 1.3) + 0.05 * math.sin(t * 3.7)
	local depth = self.depth * self.hollow
	local lift = 0.004 * (1 - self.hollow) -- 납작해질 때 겹 순서가 섞이지 않게
	for i, l in self.layers do
		local d = l.d
		l.a += d.spin * fast * dt
		local k = if d.rim then ring * breath else ring * (0.35 + 0.65 * core)
		local show = (near or not d.far) and (if d.rim then veilIn > 0.02 else core > 0.02)
		if show then
			local s = d.k * R * k
			l.p.Size = l.unit * V3(s, s, math.max(s * depth, 0.02))
			l.p.CFrame = self.base * CFrame.new(0, 0, (d.z + i * lift) * R - d.deep * s * depth) * CFrame.Angles(0, 0, l.a)
			l.sa.EmissiveStrength = d.glow * pulse * (if d.rim then 1 + 0.8 * (fast - 1) / 5 else 1)
		end
		local tr = if not show then 1 elseif d.rim then 1 - (1 - d.tr) * veilIn else 1 - (1 - d.tr) * core
		if l.tr ~= tr then
			l.tr = tr
			l.p.Transparency = tr
			l.p.LocalTransparencyModifier = if show then 0 else 1
		end
	end
	self.wheel.CFrame = self.fixed * CFrame.Angles(0, 0, -t * 1.1)
	self.light.Brightness = (1.9 + 0.25 * math.sin(t * 2.3)) * core
	local live = core > 0.5 and near
	if self.live ~= live then
		self.live = live
		for _, e in self.dust do
			e.Enabled = live
		end
	end
	self.halo.Enabled = core > 0.5
	if live and dist < 26 + R * 5 then
		if t > self.nextStreak then
			self.nextStreak = t + rng:NextNumber(0.09, 0.2)
			suck(self)
		end
		if t > self.nextArc then
			self.nextArc = t + rng:NextNumber(0.7, 2.2)
			arc(self)
		end
	end
end

local active: { [Instance]: any } = {}

function PortalFx.start()
	task.spawn(hold)
	RunService.RenderStepped:Connect(function(dt)
		local cam = Workspace.CurrentCamera
		if not cam then
			return
		end
		holdStep(cam.CFrame)
		local eye = cam.CFrame.Position
		for host, self in active do
			if not host:IsDescendantOf(Workspace) then
				if self.model then
					self.model:Destroy()
				end
				active[host] = nil
				continue
			end
			local R = host:GetAttribute("R") or 4
			local dist = ((host :: BasePart).Position - eye).Magnitude
			local reach = 230 + R * 25
			if self.model then
				if dist > reach + 40 then
					self.model:Destroy()
					active[host] = {}
				else
					draw(self, dt, dist, eye)
				end
			elseif dist < reach then
				active[host] = build(host :: BasePart)
			end
		end
	end)
	local function add(host: Instance)
		if host:IsA("BasePart") and not active[host] then
			active[host] = {}
		end
	end
	for _, h in CollectionService:GetTagged("VfxPortal") do
		add(h)
	end
	CollectionService:GetInstanceAddedSignal("VfxPortal"):Connect(add)
end

return PortalFx
