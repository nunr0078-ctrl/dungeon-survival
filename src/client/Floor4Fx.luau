-- 4층 천공의 탑 화면(12-25, 시안 assets/floor4 자리 1~19). 서버(Floor4Kit · Floor4Generator · Floor4Fields)는 자리와 시각만 정하고 모양은 여기서
--   움직이는 것  문짝 · 쇠창살 · 가시 · 상자 뚜껑(꼬리표 F4Move) · 도끼 추(F4Axe) · 도는 바퀴와 떠 있는 보석(F4Spin) · 벽에서 나오는 화살(F4Arrow) · 모래시계(F4Glass) · 거꾸로 솟는 분수(F4Fountain)
--   빛 · 공기    탑 속 꼭대기 빛줄기(F4Shaft) · 벽 밑에 번진 불빛과 서리(F4WallGlow) · 물건 뒤의 은은한 빛무리(F4Halo) · 자리마다 공기(Floor2Fx.AIR 에 더함)
--   조명 · 하늘  look(dt) 를 DungeonClient 가 4층에 있는 동안 매 프레임 부름(Config/Floor4.LIGHTING · SKY)
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Device = require(ReplicatedStorage.Shared.Device)
local Floor4 = require(ReplicatedStorage.Shared.Config.Floor4)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local VfxAssets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local Floor2Fx = require(script.Parent.Floor2Fx)
local Kit = require(script.Parent.VfxKit)
local ScreenFx = require(script.Parent.ScreenFx)
local Sfx = require(script.Parent.Sfx)

local Floor4Fx = {}
local V2, V3, rgb, NR, CS = Vector2.new, Vector3.new, Color3.fromRGB, NumberRange.new, ColorSequence.new
local UP = Vector3.yAxis
local PHONE = Device.PHONE
local player = Players.LocalPlayer
local TEX = { heat = "rbxassetid://122805664122573", frost = "rbxassetid://112170290455530", mist = "rbxassetid://71045858946467", drift = "rbxassetid://70415151846591", fall = "rbxassetid://100829197241088", shaft = "rbxassetid://115981110669718" } -- tools/floor4_fx.py
local emitter, air, veil = Floor2Fx.emitter, Floor2Fx.air, Floor2Fx.veil

local function onTag(tag: string, add: (any) -> (), drop: ((any) -> ())?)
	for _, p in CollectionService:GetTagged(tag) do
		task.spawn(add, p)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	if drop then
		CollectionService:GetInstanceRemovedSignal(tag):Connect(drop)
	end
end
local function near(pos: Vector3, r: number): boolean
	return (Workspace.CurrentCamera.CFrame.Position - pos).Magnitude < r
end

---------------------------------------------------------------- 움직이는 부품
local moving: { [BasePart]: any } = {}
local heard: { [string]: number } = {} -- 한 문의 두 짝이 같이 움직여도 소리는 한 번
local function startMove(p: BasePart)
	local at, dur = p:GetAttribute("MvAt") :: number?, (p:GetAttribute("MvDur") or 1) :: number
	if not at or Workspace:GetServerTimeNow() > at + dur then
		return
	end
	local e = string.split((p:GetAttribute("MvEase") or "Quad.InOut") :: string, ".")
	moving[p] = {
		at = at, dur = dur, from = p:GetAttribute("MvFrom") :: CFrame, hinge = p:GetAttribute("MvHinge") :: CFrame?, axis = p:GetAttribute("MvAxis") :: Vector3,
		angle = math.rad(p:GetAttribute("MvAngle") :: number), slide = p:GetAttribute("MvSlide") :: Vector3,
		style = (Enum.EasingStyle :: any)[e[1]], dir = (Enum.EasingDirection :: any)[e[2]],
	}
	local key = string.format("%.2f", at)
	if not heard[key] and near(p.Position, 130) then
		heard[key] = 1
		task.delay(6, function()
			heard[key] = nil
		end)
		local size = p.Size.Y
		if size > 14 then -- 돌문 · 쇠창살
			Sfx.play("boom", p.Position, if e[1] == "Bounce" then 0.9 else 0.42, if e[1] == "Bounce" then 0.8 else 0.5)
		elseif size < 6 and dur < 0.2 then -- 가시
			Sfx.play("swing", p.Position, 1.5, 0.8)
		end
	end
end
local function stepMoves(now: number)
	for p, m in moving do
		local t = (now - m.at) / m.dur
		if not p.Parent then
			moving[p] = nil
		elseif t >= 0 then
			local k = TweenService:GetValue(math.clamp(t, 0, 1), m.style, m.dir)
			local cf = m.from
			if m.hinge then
				cf = m.hinge * CFrame.fromAxisAngle(m.axis, m.angle * k) * m.hinge:Inverse() * cf
			end
			p.CFrame = cf + m.slide * k
			if t >= 1 then
				moving[p] = nil
			end
		end
	end
end

---------------------------------------------------------------- 늘 움직이는 것
local axes: { [BasePart]: any } = {}
local spins: { [BasePart]: any } = {}
local function addAxe(p: BasePart)
	local hinge = p:GetAttribute("Hinge") :: CFrame
	axes[p] = { hinge = hinge, off = hinge:ToObjectSpace(p.CFrame), phase = p:GetAttribute("Phase") :: number, side = 0 }
end
local function addSpin(p: BasePart)
	local c = p:GetAttribute("SpC") :: CFrame
	spins[p] = { c = c, off = c:ToObjectSpace(p:GetAttribute("SpFrom") :: CFrame), v = math.rad(p:GetAttribute("SpV") :: number), bob = p:GetAttribute("SpBob") :: number }
end

---------------------------------------------------------------- 벽에서 나오는 화살
local HOLES = { -6.2, -3.1, 0, 3.1, 6.2 }
local function volley(p: BasePart)
	local at = p:GetAttribute("FireAt") :: number?
	local face, range = p:GetAttribute("Face") :: CFrame, p:GetAttribute("Range") :: number
	if not at or not near(face.Position, 180) then
		return
	end
	local lod = ReplicatedStorage:FindFirstChild("DungeonLod")
	local src = lod and lod:FindFirstChild("ArrowOne.Body") :: MeshPart?
	Sfx.play("swing", face.Position, 0.6, 0.7) -- 덜컥
	local wait_ = at - Workspace:GetServerTimeNow()
	if wait_ > 0 then
		task.wait(wait_)
	end
	Sfx.play("bow", face.Position, 1.1, 1)
	if not src then
		return
	end
	local dir = face.LookVector
	for i, x in HOLES do
		task.delay((i - 1) * 0.025, function()
			local a = src:Clone()
			a.Name = "Arrow"
			a.Anchored, a.CanCollide, a.CanQuery, a.CanTouch = true, false, false, false
			local from = face.Position + face.RightVector * x
			local rot = CFrame.fromMatrix(Vector3.zero, -dir, UP) -- 촉 = -X
			a.CFrame = rot + from
			a.Parent = Workspace.CurrentCamera
			TweenService:Create(a, TweenInfo.new(range / 230, Enum.EasingStyle.Linear), { CFrame = rot * CFrame.Angles(0, math.random() * 0.1 - 0.05, math.random() * 0.1 - 0.05) + from + dir * (range - 1.6) + V3(0, -0.4, 0) }):Play()
			task.delay(2.2, function()
				TweenService:Create(a, TweenInfo.new(0.5), { LocalTransparencyModifier = 1 }):Play()
			end)
			Debris:AddItem(a, 2.8)
		end)
	end
end

---------------------------------------------------------------- 모래시계: 위 모래가 줄고 아래가 참
local glasses: { [Model]: any } = {}
local function addGlass(m: Model)
	local at = m:GetAttribute("At") :: Vector3
	local top, bottom = m:WaitForChild("SandTop", 6) :: MeshPart?, m:WaitForChild("SandBottom", 6) :: MeshPart?
	if not top or not bottom then
		return
	end
	local s = Kit.part({ Name = "Stream", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Sand, Color = rgb(224, 200, 150), Size = V3(1, 0.28, 0.28) })
	s.Parent = m
	glasses[m] = { at = at, top = top, bottom = bottom, ts = top.Size, bs = bottom.Size, stream = s, t0 = m:GetAttribute("T0") :: number, dur = m:GetAttribute("Dur") :: number }
end
local function stepGlass(now: number)
	for m, g in glasses do
		if not m.Parent then
			glasses[m] = nil
			continue
		end
		local f = math.clamp((now - g.t0) / g.dur, 0, 1)
		local a, b = math.max(0.02, (1 - f) ^ 0.45), math.max(0.05, f ^ 0.45)
		g.top.Size = g.ts * a
		g.top.CFrame = CFrame.new(g.at + V3(0, 8.55 + g.ts.Y * a / 2, 0))
		g.bottom.Size = V3(g.bs.X * math.min(1, b * 1.15), g.bs.Y * b, g.bs.Z * math.min(1, b * 1.15))
		g.bottom.CFrame = CFrame.new(g.at + V3(0, 2.75 + g.bs.Y * b / 2, 0))
		local y0, y1 = 2.75 + g.bs.Y * b * 0.9, 8.7
		g.stream.Size = V3(y1 - y0, 0.26, 0.26)
		g.stream.CFrame = CFrame.new(g.at + V3(0, (y0 + y1) / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		g.stream.Transparency = if f >= 1 then 1 else 0
	end
end

---------------------------------------------------------------- 빛
local function holder(parent: Instance, cf: CFrame): (Attachment, Attachment, Part)
	local p = Kit.part({ Name = "FxHold", Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = cf })
	p.Parent = parent
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = p, p
	return a, b, p
end
local function addShaft(p: BasePart) -- 탑 속 꼭대기에서 바닥까지 떨어지는 빛줄기(그림 f4_shaft: 위가 짙고 양옆은 스르르 사라짐). 굵기가 다른 두 겹이 엇갈려 천천히 숨 쉼
	local floor = p:GetAttribute("Floor") :: Vector3
	local h = p.Position.Y - floor.Y
	for i = 0, 1 do
		local a, b, hold = holder(p, CFrame.new(floor + V3(0, h / 2, 0)))
		local o = V3(i * 5 - 2, 0, i * 6 - 3)
		a.WorldPosition, b.WorldPosition = p.Position + o * 0.4, floor + o
		local e = Instance.new("Beam")
		e.Attachment0, e.Attachment1 = a, b
		e.Texture, e.TextureMode, e.TextureLength = TEX.shaft, Enum.TextureMode.Stretch, 1
		e.FaceCamera, e.LightEmission, e.LightInfluence, e.Segments = true, 1, 0, 8
		e.Width0, e.Width1 = 34 + i * 22, 50 + i * 30
		e.Color = CS(rgb(170, 206, 236))
		e.Transparency = NumberSequence.new(0.64 + i * 0.16)
		e.Parent = hold
		if not PHONE then
			TweenService:Create(e, TweenInfo.new(5 + i * 2.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Width1 = e.Width1 * 1.12, Width0 = e.Width0 * 0.92 }):Play()
		end
	end
end
local GLOW = {
	HEAT = { tex = "heat", h = 15, color = rgb(230, 104, 64), le = 0.8, li = 0, t = 0.12, len = 60, speed = 0 },
	COLD = { tex = "frost", h = 19, color = rgb(214, 230, 250), le = 0.05, li = 0.85, t = 0.1, len = 64, speed = 0 },
}
local breath: { any } = {}
local function addWallGlow(p: BasePart)
	local g = GLOW[p:GetAttribute("Kind") or "HEAT"]
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	-- 띠의 폭 = 부착점의 Y 축(위). 그림은 세로가 띠의 길이로 깔리므로 눕혀 둔 그림을 씀
	a.CFrame = CFrame.new(-p.Size.X / 2, g.h / 2, 0)
	b.CFrame = CFrame.new(p.Size.X / 2, g.h / 2, 0)
	a.Parent, b.Parent = p, p
	local e = Instance.new("Beam")
	e.Attachment0, e.Attachment1 = a, b
	e.Texture, e.TextureMode, e.TextureLength, e.TextureSpeed = TEX[g.tex], Enum.TextureMode.Wrap, g.len, g.speed
	e.FaceCamera, e.LightEmission, e.LightInfluence, e.Segments = false, g.le, g.li, 1
	e.Width0, e.Width1 = g.h, g.h
	e.Color, e.Transparency = CS(g.color), NumberSequence.new(g.t)
	e.Parent = p
	if g.tex == "heat" then
		table.insert(breath, e)
	end
end
-- 바닥에 깔려 흐르는 안개: 얇은 판 세 장에 이어지는 그림을 서로 다른 크기 · 방향으로 흘림(위에서 보면 두께가 있어 보임)
local mists: { [BasePart]: { any } } = {}
local MIST = { -- 높이 · 그림 한 장 너비(가로, 세로) · 흐르는 빠르기(칸/초) · 투명도
	MIST = { tex = "mist", color = rgb(204, 216, 228), { 0.45, 92, 92, 1.5, 0.5, 0.26 }, { 1.15, 74, 74, -1.1, 0.9, 0.48 }, { 2.1, 118, 118, 0.7, -1.3, 0.68 } },
	SNOW = { tex = "drift", color = rgb(188, 201, 217), { 0.3, 120, 92, 15, 1, 0.34 }, { 0.9, 150, 110, 24, -2, 0.66 }, { 1.9, 190, 150, 34, 2, 0.84 } },
}
local function addMist(p: BasePart)
	local m = MIST[p:GetAttribute("Kind") or "MIST"]
	local list = {}
	for i, d in m do
		if type(i) ~= "number" or (PHONE and i == 3) then
			continue
		end
		local b = Kit.part({ Name = "MistSheet", Transparency = 1, Size = V3(p.Size.X, 0.05, p.Size.Z), CFrame = p.CFrame + V3(0, d[1] - 0.3, 0) })
		b.Parent = p
		local x = Instance.new("Texture")
		x.Texture, x.Face = TEX[m.tex], Enum.NormalId.Top
		x.StudsPerTileU, x.StudsPerTileV, x.Transparency, x.Color3 = d[2], d[3], d[6], m.color or rgb(255, 255, 255)
		x.Parent = b
		table.insert(list, { x, d[4], d[5] })
	end
	mists[p] = list
end
local function addHalo(p: BasePart) -- 어둠 속 물건 뒤의 은은한 빛무리
	local s = (p:GetAttribute("Halo") or 8) :: number
	local a = Instance.new("Attachment")
	a.Parent = p
	emitter("glow", a, {
		Rate = 1.6, Lifetime = NR(2.4, 3), Speed = NR(0, 0), LockedToPart = true, LightEmission = 0.8, Brightness = 1, Color = CS(p:GetAttribute("HaloColor") or rgb(196, 206, 214)),
		Transparency = Kit.seq({ 1, 0.8, 0.8, 1 }), Size = Kit.seq({ s * 1.1, s * 1.25 }), ZOffset = -3,
	})
end
local jets: { [BasePart]: Vector3 } = {}
local function addFountain(p: BasePart)
	local at = p:GetAttribute("At") :: Vector3
	jets[p] = at
	p.Transparency = 0.35
	local a = Instance.new("Attachment")
	a.Parent = p
	a.WorldPosition = at + V3(0, 1, 0)
	emitter("soul_drop", a, { Rate = if PHONE then 12 else 30, Lifetime = NR(1, 1.7), Speed = NR(9, 16), SpreadAngle = V2(13, 13), Acceleration = V3(0, 3, 0), LightEmission = 0.4, Brightness = 1.6, Color = CS(rgb(226, 246, 255)), Transparency = Kit.seq({ 0.1, 0.2, 1 }), Size = Kit.seq({ 0.7, 0.35 }), Rotation = NR(-20, 20) })
	emitter("smoke_a", a, { Rate = 5, Lifetime = NR(1.6, 2.4), Speed = NR(6, 10), SpreadAngle = V2(16, 16), LightEmission = 0.3, LightInfluence = 0.4, Color = CS(rgb(214, 236, 250)), Transparency = Kit.seq({ 1, 0.8, 0.88, 1 }), Size = Kit.seq({ 2, 6 }), RotSpeed = NR(-30, 30), Rotation = NR(0, 360) })
end

---------------------------------------------------------------- 시련의 바닥: 더위 = 갈라진 틈에서 솟는 불기둥, 추위 = 땅을 뚫고 솟는 얼음 결정(시안 자리 6 · 7)
local rng = Random.new()
local ERUPT = {}
function ERUPT.HEAT(g: Vector3, r: number)
	local HOT, FIRE, DEEP = rgb(255, 226, 150), rgb(255, 138, 46), rgb(200, 52, 14)
	Kit.floor("ig_crack_grow", g, r * 2.5, FIRE, { life = 2.4, fadeOut = 1.1, flipT = 0.22, bright = 2.6, z = 2 })
	Kit.floor("glow", g, r * 3, DEEP, { life = 1.3, fadeIn = 0.05, fadeOut = 0.9, bright = 1.4, t0 = 0.25, z = 1 })
	-- 한가운데 큰 불기둥 하나와 둘레의 작은 불 여섯(그린 불꽃이 이어 도는 그림이라 한 덩이로 타오름)
	local function flame(at: Vector3, w: number, wait_: number, life: number)
		Kit.emit(at + V3(0, w * 0.36, 0), { tex = "f4_fire", n = 1, life = life, fps = 18, blend = true, size = { w * 0.35, w * 1.08, w, w * 0.8 }, transp = { 0.1, 0, 0.1, 0.55, 1 }, bright = 1.5, le = 0.4, rot = { -4, 4 }, delay = wait_, z = 0.6 })
	end
	flame(g, r * 2.3, 0, 0.95)
	local a0 = rng:NextNumber(0, math.pi * 2)
	for i = 1, 6 do
		local a = a0 + i / 6 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local d = r * rng:NextNumber(0.42, 0.78)
		flame(g + V3(math.cos(a) * d, 0, math.sin(a) * d), r * rng:NextNumber(0.75, 1.2), 0.04 + d / r * 0.12, rng:NextNumber(0.6, 0.95))
	end
	Kit.emit(g + V3(0, 1, 0), { tex = "svd_dot", n = if PHONE then 14 else 34, box = V3(r * 1.3, 0.4, r * 1.3), life = { 0.6, 1.5 }, size = { 0.34, 0.26, 0 }, color = { HOT, FIRE, DEEP }, bright = 3.2, le = 1, speed = { r * 1.4, r * 4 }, spread = 24, drag = 1.6, acc = V3(0, 4, 0) })
	Kit.emit(g + V3(0, r * 0.9, 0), { tex = "smoke_a", n = 5, box = V3(r, 1, r), life = { 1, 1.7 }, size = { r * 0.7, r * 1.7 }, color = { rgb(92, 58, 42), rgb(34, 28, 28) }, li = 0.5, transp = { 1, 0.62, 0.8, 1 }, speed = { r * 0.8, r * 1.6 }, spread = 16, rotSpeed = { -30, 30 }, delay = 0.2, z = -0.6 })
	Kit.dustRing(g, r * 0.9, rgb(150, 92, 60), nil, { life = 0.8, li = 0.4 })
	Kit.flash(g + V3(0, r * 0.6, 0), FIRE, r * 5, 0.7, 2.6)
end
function ERUPT.COLD(g: Vector3, r: number)
	local ICE, DEEP, WHITE = rgb(206, 232, 246), rgb(96, 156, 206), rgb(246, 252, 255)
	Kit.floor("frost", g, r * 2.9, ICE, { life = 2.8, fadeIn = 0.06, fadeOut = 1.1, from = 0.4, grow = 1, bright = 1.2, t0 = 0.12, z = 1 })
	-- 진짜 얼음 결정 모형이 땅을 뚫고 솟았다가 부스러짐(한가운데 크게, 둘레는 바깥으로 기울게)
	local lod = ReplicatedStorage:FindFirstChild("DungeonLod")
	local function spike(at: Vector3, k: number, lean: CFrame, wait_: number)
		local src = lod and lod:FindFirstChild(if rng:NextNumber() < 0.5 then "IceSpikes.Body" else "IceSpikesB.Body") :: MeshPart?
		if not src then
			return
		end
		task.delay(wait_, function()
			local p = src:Clone()
			p.Name = "IceBurst"
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			local full = p.Size * k
			local up = CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0) * lean
			p.Size = V3(full.X * 0.5, full.Y * 0.1, full.Z * 0.5)
			p.CFrame = up * CFrame.new(0, full.Y * 0.05, 0)
			p.Parent = Workspace.CurrentCamera
			TweenService:Create(p, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = full, CFrame = up * CFrame.new(0, full.Y * 0.44, 0) }):Play()
			task.wait(0.95 + rng:NextNumber(0, 0.2))
			Kit.emit(at + V3(0, full.Y * 0.4, 0), { tex = "chips", n = 7, box = full * 0.5, life = { 0.4, 0.8 }, size = { 0.7, 0.5, 0 }, color = { WHITE, ICE }, bright = 1.4, le = 0.3, speed = { 3, 9 }, acc = V3(0, -30, 0), rotSpeed = { -200, 200 } })
			TweenService:Create(p, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = V3(full.X * 0.8, 0.2, full.Z * 0.8), CFrame = up * CFrame.new(0, -0.3, 0) }):Play()
			Debris:AddItem(p, 0.34)
		end)
	end
	spike(g, r / 5 * 1.05, CFrame.identity, 0)
	local a0 = rng:NextNumber(0, math.pi * 2)
	for i = 1, 5 do
		local a = a0 + i / 5 * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
		local o = V3(math.cos(a), 0, math.sin(a))
		spike(g + o * r * rng:NextNumber(0.55, 0.75), r / 5 * rng:NextNumber(0.42, 0.62), CFrame.fromAxisAngle(V3(o.Z, 0, -o.X), math.rad(rng:NextNumber(14, 26))), 0.05 + i * 0.018)
	end
	Kit.emit(g + V3(0, 1.4, 0), { tex = "twinkle", n = if PHONE then 9 else 20, box = V3(r * 1.4, 1, r * 1.4), life = { 0.6, 1.3 }, size = { 0, 0.6, 0 }, color = WHITE, bright = 2.2, le = 0.8, speed = { r * 0.8, r * 2.4 }, spread = 50, drag = 2.4, acc = V3(0, -3, 0), rotSpeed = { -90, 90 } })
	Kit.emit(g + V3(0, 1, 0), { tex = "smoke_a", n = 7, box = V3(r * 1.2, 0.6, r * 1.2), life = { 0.9, 1.6 }, size = { r * 0.6, r * 1.5 }, color = { rgb(226, 238, 250), rgb(168, 194, 222) }, li = 0.4, transp = { 1, 0.55, 0.8, 1 }, speed = { r * 0.5, r * 1.3 }, spread = { 80, 80 }, drag = 1.6, rotSpeed = { -30, 30 } })
	Kit.dustRing(g, r * 0.9, rgb(214, 230, 246), nil, { life = 0.9, li = 0.2, bright = 1.1 })
	Kit.flash(g + V3(0, 2, 0), DEEP, r * 4, 0.3, 0.9)
end
local function erupt(kind: string, pos: Vector3, r: number)
	if not near(pos, 200) then
		return
	end
	ERUPT[kind](pos + V3(0, 0.05, 0), r)
	Sfx.play("boom", pos, if kind == "HEAT" then 0.95 else 1.35, if kind == "HEAT" then 0.8 else 0.55)
	local d = (Workspace.CurrentCamera.CFrame.Position - pos).Magnitude
	if d < 45 then
		ScreenFx.shake(0.28 * (1 - d / 45))
	end
end

---------------------------------------------------------------- 공기(카메라를 따라다니는 상자는 Floor2Fx 가 맡음)
local AIR, HIGH = Floor2Fx.AIR, Floor2Fx.HIGH
local ALL = V2(180, 180)
local function dots(box: BasePart, rate: number, a: Color3, b: Color3, size: number, bright: number, o: any?)
	local p = { Rate = rate, Lifetime = NR(4, 8), Speed = NR(0.2, 0.9), SpreadAngle = ALL, LightEmission = 0.9, Brightness = bright, Color = CS(a, b), Transparency = Kit.seq({ 1, 0.2, 0.6, 0.2, 1 }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size, size * 0.45), NumberSequenceKeypoint.new(1, size * 0.8, size * 0.4) }) }
	for k, v in o or {} do
		p[k] = v
	end
	return air("svd_dot", box, p)
end
local function mistOf(box: BasePart, rate: number, color: Color3, thin: number, s0: number, s1: number, o: any?)
	local p = { Rate = rate, Lifetime = NR(7, 11), Speed = NR(0.4, 1.4), SpreadAngle = V2(180, 6), LightInfluence = 0.3, LightEmission = 0.05, Color = CS(color), Transparency = Kit.seq({ 1, thin, thin + 0.05, 1 }), Size = Kit.seq({ s0, s1 }) }
	for k, v in o or {} do
		p[k] = v
	end
	return veil(box, p)
end
function AIR.F4_ROOM(box)
	return { dots(box, 12, rgb(196, 230, 255), rgb(120, 176, 226), 0.08, 1.6) }
end
function AIR.F4_SHAFT(box)
	return { dots(box, 26, rgb(222, 240, 255), rgb(150, 196, 236), 0.1, 2.2, { Acceleration = V3(0, -0.12, 0) }), mistOf(box, 4, rgb(110, 132, 156), 0.86, 16, 28) }
end
function AIR.F4_PALE(box) -- 바닥에 깔린 안개
	return { mistOf(box, 24, rgb(206, 222, 238), 0.62, 11, 22, { LightInfluence = 0.55, LightEmission = 0.1, Speed = NR(0.8, 2.2) }), dots(box, 8, rgb(226, 240, 255), rgb(170, 200, 230), 0.08, 1.6) }
end
function AIR.F4_TOP(box)
	return { dots(box, 14, rgb(206, 220, 255), rgb(130, 156, 230), 0.08, 1.8, { Acceleration = V3(0, -0.1, 0) }) }
end
function AIR.F4_HEAT(box)
	return {
		dots(box, 46, rgb(255, 206, 120), rgb(255, 84, 26), 0.17, 3.4, { Lifetime = NR(1.8, 3.6), Speed = NR(2, 6), EmissionDirection = Enum.NormalId.Top, SpreadAngle = V2(35, 35), Acceleration = V3(0, 1.4, 0), Transparency = Kit.seq({ 0.4, 0.05, 0.3, 1 }) }),
		mistOf(box, 7, rgb(150, 60, 26), 0.82, 14, 26, { LightEmission = 0.35, Speed = NR(1, 3) }),
	}
end
function AIR.F4_COLD(box) -- 옆으로 몰아치는 눈보라
	return {
		air("snowflake", box, { Rate = 210, Lifetime = NR(2.4, 4), Speed = NR(12, 22), EmissionDirection = Enum.NormalId.Right, SpreadAngle = V2(16, 12), Acceleration = V3(0, -3.4, 0), Rotation = NR(0, 360), RotSpeed = NR(-60, 60), LightInfluence = 0.3, LightEmission = 0.2, Brightness = 1.6, Color = CS(rgb(238, 246, 255)), Transparency = Kit.seq({ 1, 0.15, 0.2, 1 }), Size = NumberSequence.new(0.2, 0.2) }),
		mistOf(box, 20, rgb(200, 216, 238), 0.72, 13, 25, { Lifetime = NR(3, 5), Speed = NR(9, 17), EmissionDirection = Enum.NormalId.Right, SpreadAngle = V2(8, 4), LightInfluence = 0.5 }),
	}
end
function AIR.F4_WISDOM(box)
	return { mistOf(box, 7, rgb(70, 104, 124), 0.8, 12, 22), dots(box, 9, rgb(170, 226, 255), rgb(90, 160, 210), 0.08, 1.6) }
end
function AIR.F4_LOCKED(box)
	return { dots(box, 12, rgb(216, 190, 255), rgb(140, 96, 220), 0.08, 1.8) }
end
function AIR.F4_LARKAZ(box)
	return { dots(box, 14, rgb(255, 196, 120), rgb(230, 92, 34), 0.1, 2.4, { Acceleration = V3(0, 0.5, 0), Speed = NR(0.6, 1.8) }), mistOf(box, 5, rgb(70, 40, 30), 0.82, 14, 24) }
end
function AIR.F4_ARENA(box)
	return { mistOf(box, 9, rgb(176, 146, 110), 0.82, 12, 24, { Speed = NR(2, 5) }), dots(box, 12, rgb(255, 226, 170), rgb(206, 156, 100), 0.09, 1.5) }
end
function AIR.F4_GARDEN(box) -- 바람에 날리는 꽃잎과 꽃가루
	return {
		air("soul_leaf", box, { Rate = 13, Lifetime = NR(5, 9), Speed = NR(1.5, 4), SpreadAngle = V2(180, 30), Acceleration = V3(0.6, 0.35, 0), Rotation = NR(0, 360), RotSpeed = NR(-70, 70), LightInfluence = 0.8, LightEmission = 0.1, Brightness = 1.6, Color = CS(rgb(250, 190, 222), rgb(206, 176, 246)), Transparency = Kit.seq({ 1, 0.1, 0.15, 1 }), Size = NumberSequence.new(0.42, 0.14) }),
		dots(box, 12, rgb(255, 250, 220), rgb(246, 220, 170), 0.1, 1.8, { Acceleration = V3(0, 0.15, 0) }),
	}
end
for k, h in { ROOM = 26, SHAFT = 40, PALE = 5, TOP = 26, HEAT = 22, COLD = 22, WISDOM = 12, LOCKED = 14, LARKAZ = 14, ARENA = 12, GARDEN = 26 } do
	HIGH["F4_" .. k] = h
end

-- 정원의 하늘 상자: 발밑이 트여 있어 멀리 있는 다른 층의 땅덩이가 구름 사이에 비쳤음 → 같은 하늘 그림을 바른 큰 상자(한 변 2000)로 가림
local dome: Folder? = nil
local FACES = { -- 하늘 그림 이름 · 가운데에서 본 쪽 · 그림의 위
	{ "SkyboxFt", V3(0, 0, -1), UP }, { "SkyboxBk", V3(0, 0, 1), UP }, { "SkyboxLf", V3(1, 0, 0), UP }, { "SkyboxRt", V3(-1, 0, 0), UP }, { "SkyboxUp", V3(0, 1, 0), V3(1, 0, 0) }, { "SkyboxDn", V3(0, -1, 0), V3(-1, 0, 0) },
}
local function setDome(on: boolean)
	if on == (dome ~= nil) then
		return
	end
	if dome then
		dome:Destroy()
		dome = nil
		return
	end
	local f = Instance.new("Folder")
	f.Name = "GardenSky"
	local center = Floor4.slotOrigin(Floor4.slotAt(Workspace.CurrentCamera.CFrame.Position)) + V3(0, 40, Floor4.HIDDEN_Z)
	for _, d in FACES do
		local p = Kit.part({ Name = d[1], Transparency = 1, Size = V3(2004, 2004, 1), CFrame = CFrame.lookAt(center + d[2] * 1000, center, d[3]) })
		p.CastShadow = false
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.CanvasSize = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.FixedSize, V2(1024, 1024)
		g.LightInfluence, g.MaxDistance = 0, 0
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency, i.BorderSizePixel, i.Size, i.Image = 1, 0, UDim2.fromScale(1, 1), Floor4.SKY.F4G[d[1]]
		i.Parent = g
		g.Parent = p
		p.Parent = f
	end
	f.Parent = Workspace
	dome = f
end

local function zoneNow(): string
	return (player:GetAttribute("Floor4Zone") or "ROOM") :: string
end

-- 미리 받아 두기: 3층에 있을 때 = 첫 석실 · 하늘 · 띠 그림, 탑에 들어서면 = 시련 셋과 위 단계 모습(모형 목록은 서버 Gen.PRELOAD)
local asked: { [string]: boolean } = {}
local function fetch(keys: { string }, extra: { any }?)
	task.spawn(function()
		if extra then
			pcall(ContentProvider.PreloadAsync, ContentProvider, extra)
		end
		local src = ReplicatedStorage:WaitForChild("F4Preload", 20)
		for _, key in keys do
			local v = src and src:FindFirstChild(key)
			if asked[key] or not v then
				continue
			end
			asked[key] = true
			local batch = {}
			for _, line in string.split(v.Value, "\n") do
				local q = string.split(line, " ")
				local m = Instance.new("SpecialMesh") -- 모형과 그림을 함께 받는 가장 가벼운 그릇
				m.MeshId, m.TextureId = q[1] or "", q[2] or ""
				table.insert(batch, m)
				if #batch >= 6 then
					pcall(ContentProvider.PreloadAsync, ContentProvider, batch)
					batch = {}
					task.wait(0.15)
				end
			end
			pcall(ContentProvider.PreloadAsync, ContentProvider, batch)
		end
	end)
end

---------------------------------------------------------------- 정원의 큰 섬에서 구름 속으로 떨어지는 물(서버 Floor4Fields.grand 의 F4Fall: 앞 = 물이 나가는 쪽, Len 길이, W 폭)
local FALL = { -- 폭 배수 · 앞뒤로 벌어진 정도 · 투명도 · 흐르는 빠르기 · 그림 한 장 길이
	{ 1, 0, 0.1, 0.62, 58 }, { 0.62, 0.8, 0.28, 0.85, 40 }, { 1.6, -0.7, 0.58, 0.5, 84 },
}
local function addFall(p: BasePart)
	local len, w = (p:GetAttribute("Len") or 90) :: number, (p:GetAttribute("W") or 5) :: number
	local function at(pos: Vector3, axis: Vector3): Attachment
		local a = Instance.new("Attachment")
		a.Position, a.Axis = pos, axis
		a.Parent = p
		return a
	end
	local fwd, down = V3(0, 0, -1), V3(0, -1, 0)
	for i, d in FALL do
		if PHONE and i == 3 then
			break
		end
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = at(fwd * d[2], fwd), at(down * len + fwd * (w * 1.1 + d[2]), down)
		b.CurveSize0, b.CurveSize1 = w * 1.1, len * 0.55
		b.Width0, b.Width1, b.Segments, b.FaceCamera = w * d[1], w * d[1] * 1.9, if PHONE then 8 else 14, true
		b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = TEX.fall, Enum.TextureMode.Wrap, d[5], d[4]
		b.Color, b.LightEmission, b.LightInfluence = CS(rgb(236, 244, 252)), 0.12, 0.35
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, math.min(1, d[3] + 0.2)), NumberSequenceKeypoint.new(0.06, d[3]), NumberSequenceKeypoint.new(0.62, math.min(1, d[3] + 0.16)), NumberSequenceKeypoint.new(1, 1) })
		b.ZOffset = -i * 0.4
		b.Parent = p
	end
	for _, m in { { 0.02, w * 0.5, w * 1.2, 3, 0.72 }, { 0.72, w * 1.6, w * 3.6, if PHONE then 2 else 4, 0.8 } } do -- 입구의 물보라 · 아래에서 부서지는 물안개
		emitter("smoke_a", at(down * len * m[1] + fwd * w, fwd), { Rate = m[4], Lifetime = NR(2.2, 3.6), Speed = NR(0.6, 2), SpreadAngle = V2(180, 180), Acceleration = V3(0, -1.2, 0), LightInfluence = 0.3, LightEmission = 0.1, Color = CS(rgb(240, 246, 252)), Transparency = Kit.seq({ 1, m[5], m[5] + 0.08, 1 }), Size = Kit.seq({ m[2], m[3] }), Rotation = NR(0, 360), RotSpeed = NR(-14, 14) })
	end
end

---------------------------------------------------------------- 조명 · 하늘. 돌려주는 것 = 하늘 이름(없으면 nil)
local KEYS = { "Ambient", "OutdoorAmbient", "FogColor" }
local shown: string? = nil
function Floor4Fx.look(dt: number): string?
	local z = zoneNow()
	local L = Floor4.LIGHTING[z] or Floor4.LIGHTING.ROOM
	local k = math.min(1, dt * 1.8)
	if z ~= shown then -- 밝기 · 해 자리는 바로(들어서거나 화면을 덮은 순간에 바뀜)
		shown = z
		Lighting.ClockTime, Lighting.Brightness = L.ClockTime, L.Brightness
		Lighting.ColorShift_Top, Lighting.ColorShift_Bottom = L.ColorShift_Top, L.ColorShift_Bottom
		setDome(z == "GARDEN")
		fetch({ "ROOM", "HEAT", "COLD", "GRIEF", "SHAFT", "PALE", "WISDOM", "LOCKED", "GARDEN", "ARENA", "LARKAZ", "TOP" }) -- 히든 필드도 오르는 동안 틈틈이 받아 둠(처음 들면 몇 초 동안 회색 · 흰색으로 보였음)
		k = 1
	end
	for _, key in KEYS do
		(Lighting :: any)[key] = ((Lighting :: any)[key] :: Color3):Lerp((L :: any)[key], k)
	end
	Lighting.FogStart += (L.FogStart - Lighting.FogStart) * k
	Lighting.FogEnd += (L.FogEnd - Lighting.FogEnd) * k
	Lighting.ExposureCompensation += (L.ExposureCompensation - Lighting.ExposureCompensation) * k
	return if z == "TOP" then "F4T" elseif z == "GARDEN" then "F4G" else nil
end
function Floor4Fx.leave()
	shown = nil
	setDome(false)
end

local skies = false
function Floor4Fx.preload()
	task.delay(8, function()
		local list = nil
		if not skies then
			skies, list = true, { TEX.heat, TEX.frost, TEX.mist, TEX.drift }
			for _, look in Floor4.SKY do
				for _, id in look do
					table.insert(list, id)
				end
			end
		end
		fetch({ "ROOM" }, list)
	end)
end

function Floor4Fx.start()
	local before, floorBefore = Floor2Fx.more, Floor2Fx.floorAt
	Floor2Fx.more = function(here: Vector3): string?
		return (before and before(here)) or (if Floor4.contains(here) then "F4_" .. zoneNow() else nil)
	end
	Floor2Fx.floorAt = function(here: Vector3): number?
		if Floor4.contains(here) then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			return if root then root.Position.Y - 3 else nil
		end
		return floorBefore and floorBefore(here)
	end
	onTag("F4Move", function(p)
		p:GetAttributeChangedSignal("MvAt"):Connect(function()
			startMove(p)
		end)
		startMove(p)
	end, function(p)
		moving[p] = nil
	end)
	onTag("F4Axe", addAxe, function(p)
		axes[p] = nil
	end)
	onTag("F4Spin", addSpin, function(p)
		spins[p] = nil
	end)
	onTag("F4Arrow", function(p)
		p:GetAttributeChangedSignal("FireAt"):Connect(function()
			volley(p)
		end)
	end)
	onTag("F4Glass", addGlass)
	onTag("F4Shaft", addShaft)
	onTag("F4WallGlow", addWallGlow)
	onTag("F4Halo", addHalo)
	onTag("F4Mist", addMist, function(p)
		mists[p] = nil
	end)
	Remotes.CombatEvent.OnClientEvent:Connect(function(e)
		if type(e) == "table" and e.t == "f4burst" and typeof(e.pos) == "Vector3" and ERUPT[e.kind] then
			erupt(e.kind, e.pos, tonumber(e.r) or 6)
		end
	end)
	onTag("F4Fall", addFall)
	onTag("F4Fountain", addFountain, function(p)
		jets[p] = nil
	end)
	RunService:BindToRenderStep("Floor4Fx", Enum.RenderPriority.Camera.Value - 1, function()
		local now = Workspace:GetServerTimeNow()
		if next(moving) then
			stepMoves(now)
		end
		if next(glasses) then
			stepGlass(now)
		end
		local t = os.clock()
		for p, a in axes do
			local ang = Floor4.axeAngle(now, a.phase)
			p.CFrame = a.hinge * CFrame.Angles(0, 0, ang) * a.off
			local side = if ang > 0 then 1 else -1
			if side ~= a.side then -- 가운데를 가르는 순간
				a.side = side
				if near(a.hinge.Position, 55) then
					Sfx.play("whoosh", a.hinge.Position - V3(0, 18, 0), 0.6, 0.9)
				end
			end
		end
		for p, s in spins do
			p.CFrame = s.c * CFrame.new(0, math.sin(t * 1.3) * s.bob, 0) * CFrame.Angles(0, s.v * now % (math.pi * 2), 0) * s.off
		end
		for p, list in mists do
			if near(p.Position, 170) then
				for _, m in list do
					m[1].OffsetStudsU, m[1].OffsetStudsV = t * m[2] % m[1].StudsPerTileU, t * m[3] % m[1].StudsPerTileV
				end
			end
		end
		for p, at in jets do
			p.CFrame = CFrame.new(p.Position) * CFrame.Angles(0, t * 1.4, 0)
		end
		if #breath > 0 then
			local n = 0.12 + 0.1 * (0.5 + 0.5 * math.noise(t * 0.9, 3.3)) + 0.05 * math.sin(t * 2.1)
			for i = #breath, 1, -1 do
				local e = breath[i]
				if e.Parent then
					e.Transparency = NumberSequence.new(n)
				else
					table.remove(breath, i)
				end
			end
		end
	end)
end

return Floor4Fx
