-- 5층 대마경 화면(12-26, 시안 assets/floor5 자리 1~24). 서버(Floor5Generator · Floor5Scene · Floor5Mirror)는 자리만 정하고 모양은 여기서
--   땅 그림     지형 재질 여섯 가지에 5층 그림을 입힘(MaterialService 덮어쓰기, tools/floor5_mats.luau). 5층에 있는 동안 내 화면에서만 — 나가면 되돌림
--   용암        판이 조금씩 밀렸다가 그림 한 장(64칸)마다 제자리로(F5Lava) · 절벽에서 떨어지는 줄기(F5Fall) · 솟는 불티(F5Heat)
--   빛          자리만 적힌 빛(F5Glow) 가운데 가까운 몇 개만 스르르 켬 · 천장 구멍에서 퍼져 내리는 붉은 빛 자락(F5Shaft)
--   안개        구덩이 · 낭떠러지 밑(F5Mist) · 거울과 바위 구멍에서 흘러나오는 것(F5Pour) · 망령의 협곡에 떠도는 띠(F5Wisp)
--   거울        거울면에 일렁이는 빛(F5Sheen) · 공중에 멈춘 조각(F5Bob) · 얼음 밑을 도는 큰 그림자(F5Shadow)
--   조명 · 하늘  look(dt) 를 DungeonClient 가 5층에 있는 동안 매 프레임 부름(Config/Floor5.LIGHTING · SKY)
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local MaterialService = game:GetService("MaterialService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Device = require(ReplicatedStorage.Shared.Device)
local Floor5 = require(ReplicatedStorage.Shared.Config.Floor5)
local Floor2Fx = require(script.Parent.Floor2Fx)
local Kit = require(script.Parent.VfxKit)

local Floor5Fx = {}
local V2, V3, rgb, NR, CS = Vector2.new, Vector3.new, Color3.fromRGB, NumberRange.new, ColorSequence.new
local M = Enum.Material
local PHONE = Device.PHONE
local TAU = math.pi * 2
local player = Players.LocalPlayer
local terrain = Workspace.Terrain
local TEX = { -- fall · shadow · ray · wisp = tools/floor5_fx.py, 나머지는 tools/floor4_fx.py
	fall = "rbxassetid://79733099264509", shadow = "rbxassetid://105135939524498",
	ray1 = "rbxassetid://131159223995919", ray2 = "rbxassetid://93656993542162", wisp = "rbxassetid://126913385185375", mist = "rbxassetid://71045858946467", drift = "rbxassetid://70415151846591",
}
local emitter, air, veil = Floor2Fx.emitter, Floor2Fx.air, Floor2Fx.veil

local function onTag(tag: string, add: (any) -> (), drop: ((any) -> ())?, keep: boolean?)
	local function come(p) -- 멀어졌다가 다시 흘러든 부품엔 전에 붙인 것이 그대로 남아 있음(두 벌이 됨) → 치우고 새로
		if not keep then
			p:ClearAllChildren()
		end
		add(p)
	end
	for _, p in CollectionService:GetTagged(tag) do
		task.spawn(come, p)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(come)
	if drop then
		CollectionService:GetInstanceRemovedSignal(tag):Connect(drop)
	end
end

---------------------------------------------------------------- 지금 있는 자리
local function rootPos(): Vector3?
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return r and r.Position
end
local function zoneAt(pos: Vector3): string?
	if Floor5.inMirror(pos) then
		return Floor5.mirrorZone(pos)
	end
	local field = Floor5.fieldAt(pos)
	if field == "HELLFIRE" then -- 이프리트의 잠자리만 빛이 다름
		local land = Workspace:FindFirstChild("Floor5")
		local at, half = land and land:GetAttribute("DenAt"), land and land:GetAttribute("DenHalf")
		if at and half and math.abs(pos.X - at.X) < half.X and math.abs(pos.Z - at.Z) < half.Z then
			return "DEN"
		end
	end
	return field
end
local zone = "START"
function Floor5Fx.zone(): string
	return zone
end
function Floor5Fx.lightAt(pos: Vector3?)
	return Floor5.LIGHTING[(pos and zoneAt(pos)) or "START"]
end

---------------------------------------------------------------- 멀면 끄는 것들: 효과 묶음마다 자리와 거리
local groups: { [Instance]: any } = {}
local function group(owner: BasePart, far: number, list: { any })
	groups[owner] = { at = owner.Position, far = far * (if PHONE then 0.65 else 1), list = list, on = true }
end
local function dropGroup(owner)
	groups[owner] = nil
end

-- 큰 띠(빛 자락 · 안개 띠 · 용암 줄기)는 그림이 도착한 뒤에 붙임: 그림 없이 그려지면 허연 판때기로 보임(12-26, 그림이 늦게 오던 날 알게 됨)
--   PreloadAsync 에 번호만 주면 멀쩡한 그림도 Failure 로 돌아옴 → 화면 구석에 아주 작게 그려 받게 하고(Kit.warm) 상태를 물어봄. 띠는 따로 올라가므로 띠로도 한 번(Kit.warmBands)
local waiting: { [Instance]: any } = {} -- 기다리는 사이 멀어졌다 돌아온 부품에 두 벌 붙지 않게
local function withPics(ids: { string }, build: (any) -> ())
	return function(p)
		local token = {}
		waiting[p] = token
		task.spawn(function()
			Kit.warm(ids)
			for _, id in ids do
				while p.Parent and ContentProvider:GetAssetFetchStatus(id) ~= Enum.AssetFetchStatus.Success do
					task.wait(0.25)
				end
			end
			Kit.warmBands(ids)
			if waiting[p] == token then
				waiting[p] = nil
				if p.Parent then
					build(p)
				end
			end
		end)
	end
end
local function fetchOnly(ids: { string }) -- 받아만 두기(하늘 그림): 들고 있으면 무거우므로 받고 나면 놓음
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "F5Fetch", false, true
	local list = {}
	for i, id in ids do
		local l = Instance.new("ImageLabel")
		l.Size, l.Position, l.BackgroundTransparency, l.ImageTransparency, l.Image = UDim2.fromOffset(1, 1), UDim2.fromOffset(i, 0), 1, 0.95, id
		l.Parent = gui
		table.insert(list, l)
	end
	gui.Parent = player:WaitForChild("PlayerGui")
	local t = os.clock()
	for _, l in list do
		while not l.IsLoaded and os.clock() - t < 25 do
			task.wait(0.2)
		end
	end
	gui:Destroy()
end

---------------------------------------------------------------- 용암
local lavas: { [BasePart]: any } = {}
local TILE = 64
local function addLava(p: BasePart)
	local f = p:GetAttribute("Flow") :: Vector3
	lavas[p] = { home = p.CFrame, dir = f.Unit, v = f.Magnitude, r = math.max(p.Size.X, p.Size.Z) / 2 }
end

-- 세로로 선 띠(폭 = 부품의 X 축): 위 → 아래로 그림이 흐름
local function ribbon(p: BasePart, top: number, bottom: number, w0: number, w1: number, z: number, props): Beam
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = V3(0, top, z), V3(0, bottom, z)
	for _, q in { a, b } do
		q.Axis, q.SecondaryAxis = V3(0, -1, 0), V3(1, 0, 0)
		q.Parent = p
	end
	local e = Instance.new("Beam")
	e.Attachment0, e.Attachment1 = a, b
	e.Width0, e.Width1, e.FaceCamera, e.Segments, e.LightInfluence = w0, w1, false, 10, 0 -- 마디가 하나면 양 끝의 투명도만 먹어 통째로 안 보임
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = p
	return e
end
local EMBER = CS(rgb(255, 206, 120), rgb(255, 84, 26))
local function addFall(p: BasePart)
	local top, bottom, w = p:GetAttribute("Top") :: number, p:GetAttribute("Bottom") :: number, p:GetAttribute("W") :: number
	local list = {}
	for i, d in { { 1, 0.36, 0.34 }, { 0.62, 0.6, 0.55 } } do
		if PHONE and i == 2 then
			break
		end
		table.insert(list, ribbon(p, top - 1, bottom, w * d[1], w * d[1] * 1.12, -0.35 * i, {
			Texture = TEX.fall, TextureMode = Enum.TextureMode.Wrap, TextureLength = w * 4 * d[1], TextureSpeed = d[2], LightEmission = 0.2, Brightness = 0.9, Color = CS(rgb(255, 232, 214)),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.08, d[3]), NumberSequenceKeypoint.new(0.9, d[3]), NumberSequenceKeypoint.new(1, 0.6) }),
		}))
	end
	local foot = Instance.new("Attachment") -- 떨어져 튀는 자리
	foot.Position = V3(0, bottom + 1, -1.6)
	foot.Parent = p
	table.insert(list, emitter("svd_dot", foot, { Rate = if PHONE then 6 else 16, Lifetime = NR(0.8, 1.9), Speed = NR(5, 13), SpreadAngle = V2(46, 46), Acceleration = V3(0, -7, 0), Drag = 0.8, LightEmission = 1, Brightness = 3.2, Color = EMBER, Transparency = Kit.seq({ 0, 0.1, 0.4, 1 }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3, 0.12), NumberSequenceKeypoint.new(1, 0) }) }))
	table.insert(list, emitter("glow", foot, { Rate = 2, Lifetime = NR(1, 1.4), Speed = NR(0, 0), LightEmission = 1, Brightness = 1, Color = CS(rgb(255, 120, 44)), Transparency = Kit.seq({ 1, 0.72, 0.72, 1 }), Size = Kit.seq({ w * 1.5, w * 1.9 }), ZOffset = 1 }))
	if not PHONE then
		table.insert(list, emitter("smoke_a", foot, { Rate = 1.4, Lifetime = NR(2, 3.4), Speed = NR(3, 6), SpreadAngle = V2(20, 20), Acceleration = V3(0, 1.4, 0), LightInfluence = 0.4, LightEmission = 0.1, Color = CS(rgb(120, 62, 40), rgb(38, 30, 30)), Transparency = Kit.seq({ 1, 0.74, 0.86, 1 }), Size = Kit.seq({ w * 0.6, w * 1.9 }), Rotation = NR(0, 360), RotSpeed = NR(-18, 18) }))
	end
	group(p, 230, list)
end
local VOL = { Shape = Enum.ParticleEmitterShape.Box, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume }
local function volume(tex: string, p: BasePart, props): ParticleEmitter
	for k, v in VOL do
		props[k] = v
	end
	if PHONE then
		props.Rate *= 0.5
	end
	return emitter(tex, p, props)
end
local function addHeat(p: BasePart)
	local area = p.Size.X * p.Size.Z
	group(p, 210, { volume("svd_dot", p, { Rate = math.clamp(area / 110, 8, 46), Lifetime = NR(2, 4.2), Speed = NR(4, 11), EmissionDirection = Enum.NormalId.Top, SpreadAngle = V2(24, 24), Acceleration = V3(0.4, 1.6, 0), Drag = 0.4, LightEmission = 1, Brightness = 3.4, Color = EMBER, Transparency = Kit.seq({ 0.4, 0, 0.3, 1 }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.26, 0.12), NumberSequenceKeypoint.new(1, 0) }) }) })
end

---------------------------------------------------------------- 빛 한 점: 가까운 몇 개만. 켜고 끌 때 스르르
local LIGHTS = if PHONE then 7 else 16
local REACH = if PHONE then 110 else 170
local glows: { [BasePart]: any } = {}
local lit: { any } = {}
local function addGlow(p: BasePart)
	glows[p] = { p = p, at = p.Position, r = p:GetAttribute("R") :: number, b = p:GetAttribute("B") :: number, c = p:GetAttribute("C") :: Color3, flick = p:GetAttribute("Flick") == true, cur = 0, want = 0, seed = math.random() * 100, light = nil :: PointLight? }
end
local function pickLights(here: Vector3, look: Vector3)
	local list = {}
	for _, g in glows do
		local o = g.at - here
		local d = o.Magnitude
		g.want = 0
		if d < REACH then
			if d > 40 and o.Unit:Dot(look) < 0 then -- 등 뒤의 먼 빛은 뒤로
				d += 60
			end
			table.insert(list, { g, d - g.r * 0.3 })
		end
	end
	table.sort(list, function(a, b)
		return a[2] < b[2]
	end)
	for i, e in list do
		if i > LIGHTS then
			break
		end
		local g = e[1]
		g.want = 1
		if not g.light then
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = g.c, math.min(60, g.r), 0, false
			l.Parent = g.p
			g.light = l
			table.insert(lit, g)
		end
	end
end
local function stepLights(dt: number, t: number)
	for i = #lit, 1, -1 do
		local g = lit[i]
		local l = g.light :: PointLight
		g.cur += (g.want - g.cur) * math.min(1, dt * 3)
		if not g.p.Parent or (g.want == 0 and g.cur < 0.02) then
			l:Destroy()
			g.light = nil
			lit[i] = lit[#lit]
			table.remove(lit)
		else
			local n = if g.flick then 1 + math.noise(t * 1.7, g.seed) * 0.34 + math.noise(t * 6.1, g.seed + 7) * 0.12 else 1
			l.Brightness = g.b * g.cur * n
		end
	end
end

---------------------------------------------------------------- 천장 구멍에서 퍼져 내리는 빛 자락(시안 1): 구멍 둘레를 따라 선 넓은 빛줄기들이 아래로 갈수록 벌어짐
local rays: { any } = {}
local function rayFade(q, near: number) -- 카메라가 줄기 속으로 들어오면 그 줄기는 옅어짐(화면이 뿌옇게 덮이지 않게)
	if math.abs(near - q.near) < 0.04 then
		return
	end
	q.near = near
	local thin = 1 - (1 - q.thin) * near
	q.e.Transparency = NumberSequence.new(thin)
end
local function addShaft(p: BasePart)
	local A, B, drop = p:GetAttribute("A") :: number, p:GetAttribute("B") :: number, p:GetAttribute("Drop") :: number
	local list = {}
	local function ray(tex: string, t: number, k: number, fan: number, up: number, w0: number, w1: number, thin: number, color: Color3)
		local d = V3(math.cos(t) * A, 0, math.sin(t) * B)
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = d * k + V3(0, up, 0), d * (k * fan) - V3(0, drop - 1, 0)
		a.Parent, b.Parent = p, p
		local e = Instance.new("Beam")
		e.Attachment0, e.Attachment1 = a, b
		e.Texture, e.TextureMode, e.TextureLength, e.TextureSpeed = tex, Enum.TextureMode.Stretch, 1, 0 -- 빠르기의 기본값이 1 이라 적지 않으면 그림이 줄기를 따라 흘러내림
		e.FaceCamera, e.LightEmission, e.LightInfluence, e.Segments = true, 1, 0, 10
		e.Width0, e.Width1, e.Color, e.Transparency, e.Brightness = w0, w1, CS(color), NumberSequence.new(thin), 1
		e.Parent = p
		table.insert(list, e)
		local q = { e = e, thin = thin, near = 1, a = p.Position + a.Position, b = p.Position + b.Position, r = (w0 + w1) / 4, seed = math.random() * 100 }
		table.insert(rays, q)
		TweenService:Create(e, TweenInfo.new(6 + math.random() * 5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Width1 = w1 * 1.16, Width0 = w0 * 0.92 }):Play()
	end
	local n = if PHONE then 6 else 10
	for i = 0, n - 1 do -- 둘레의 자락
		local t = (i + 0.5) / n * TAU
		ray(if i % 2 == 0 then TEX.ray1 else TEX.ray2, t, 0.84, 1.62, 7, if PHONE then 30 else 24, if PHONE then 54 else 42, if PHONE then 0.48 else 0.62, rgb(226, 66, 56))
	end
	for i = 0, if PHONE then 0 else 2 do -- 속의 밝은 줄기
		ray(if i == 1 then TEX.ray1 else TEX.ray2, i * 2.1 + 0.4, 0.36, 1.5, 7, 26, 40, 0.72, rgb(255, 112, 98))
	end
	table.insert(list, emitter("svd_dot", p, { -- 빛 속에 떠다니는 티끌
		Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Rate = if PHONE then 5 else 14, Lifetime = NR(7, 11), Speed = NR(2.5, 5), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = V2(24, 24), Drag = 0.02,
		LightEmission = 1, Brightness = 1.6, Color = CS(rgb(255, 176, 160), rgb(255, 92, 76)), Transparency = Kit.seq({ 1, 0.25, 0.5, 0.2, 1 }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2, 0.09), NumberSequenceKeypoint.new(1, 0.1) }),
	}))
	p.Size = V3(A * 1.5, 1, B * 1.5) -- 티끌이 나오는 넓이
	group(p, 320, list)
end
local function stepRays(here: Vector3)
	for i = #rays, 1, -1 do
		local q = rays[i]
		if not q.e.Parent then
			table.remove(rays, i)
			continue
		end
		local ab = q.b - q.a
		local t = math.clamp((here - q.a):Dot(ab) / ab:Dot(ab), 0, 1)
		rayFade(q, math.clamp(((q.a + ab * t - here).Magnitude - q.r * 0.5) / (q.r * 1.3), 0.12, 1))
	end
end

---------------------------------------------------------------- 안개
local mists: { [BasePart]: { any } } = {}
local MIST = { -- 높이 · 그림 한 장 너비 · 흐르는 빠르기 · 투명도
	PIT = { tex = "mist", color = rgb(118, 42, 38), { 0, 120, 120, 1.6, 0.6, 0.12 }, { 2, 96, 96, -1.2, 1, 0.42 }, { 4.6, 150, 150, 0.8, -1.5, 0.66 } },
	WAIL = { tex = "mist", color = rgb(136, 156, 176), { 0, 92, 92, 1.5, 0.5, 0.2 }, { 3, 74, 74, -1.1, 0.9, 0.45 }, { 6.5, 118, 118, 0.7, -1.3, 0.68 } },
	FROST = { tex = "mist", color = rgb(196, 214, 230), { 0, 92, 92, 1.5, 0.5, 0.2 }, { 3, 74, 74, -1.1, 0.9, 0.45 }, { 6.5, 118, 118, 0.7, -1.3, 0.68 } },
	SHARD = { tex = "mist", color = rgb(132, 118, 168), { 0, 92, 92, 1.5, 0.5, 0.2 }, { 3, 74, 74, -1.1, 0.9, 0.45 }, { 6.5, 118, 118, 0.7, -1.3, 0.68 } },
}
local function addMist(p: BasePart)
	local m = MIST[p:GetAttribute("Kind") or "WAIL"] or MIST.WAIL
	local list = {}
	for i, d in m do
		if type(i) ~= "number" or (PHONE and i == 3) then
			continue
		end
		local b = Kit.part({ Name = "MistSheet", Transparency = 1, Size = V3(p.Size.X, 0.05, p.Size.Z), CFrame = p.CFrame + V3(0, d[1], 0) })
		b.Parent = p
		local x = Instance.new("Texture")
		x.Texture, x.Face = TEX[m.tex], Enum.NormalId.Top
		x.StudsPerTileU, x.StudsPerTileV, x.Transparency, x.Color3 = d[2], d[3], d[6], m.color
		x.Parent = b
		table.insert(list, { x, d[4], d[5] })
	end
	mists[p] = list
end
local function addPour(p: BasePart) -- 흘러나와 바닥에 깔림
	local cold, soft = p:GetAttribute("Kind") == "COLD", p:GetAttribute("Kind") == "BREATH" -- BREATH: 해골 절벽의 벌린 입에서 새는 옅은 입김
	local a = Instance.new("Attachment")
	a.CFrame = CFrame.Angles(-math.pi / 2, 0, 0) -- 내보내는 쪽(+Y)이 앞을 보게
	a.Parent = p
	group(p, 170, {
		emitter("smoke_a", a, { Rate = (if cold then 7 elseif soft then 2.6 else 4) * (if PHONE then 0.5 else 1), Lifetime = NR(3, 5), Speed = NR(if cold then 4 elseif soft then 3 else 2.4, if cold then 8 elseif soft then 6 else 4.4), SpreadAngle = V2(24, 10), Acceleration = V3(0, if cold then -1.7 else -0.9, 0), Drag = 0.7, LightInfluence = 0.35, LightEmission = 0.12, Color = if soft then CS(rgb(132, 156, 176), rgb(92, 112, 132)) else CS(rgb(184, 206, 222), rgb(120, 140, 160)), Transparency = Kit.seq(if soft then { 1, 0.8, 0.88, 1 } else { 1, 0.62, 0.78, 1 }), Size = Kit.seq({ if cold then 4 elseif soft then 3 else 2, if cold or soft then 13 else 8 }), Rotation = NR(0, 360), RotSpeed = NR(-16, 16) }),
	})
end

-- 망령의 협곡에 떠도는 안개 띠(시안 8): 길을 따라 휘며 느리게 흐름
local function addWisp(p: BasePart)
	local L, w, thin = p.Size.X, p:GetAttribute("W") :: number, p:GetAttribute("Thin") or 0.55
	local list = {}
	for i = 0, if PHONE then 0 else 1 do
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = V3(-L / 2, math.random() * 3 - 1.5, i * 3), V3(L / 2, math.random() * 4 - 2, -i * 3)
		a.CFrame, b.CFrame = CFrame.new(a.Position) * CFrame.Angles(0, math.random() * 0.8 - 0.4, 0.35 + math.random() * 0.3), CFrame.new(b.Position) * CFrame.Angles(0, math.random() * 0.8 - 0.4, 0.35)
		a.Parent, b.Parent = p, p
		local e = Instance.new("Beam")
		e.Attachment0, e.Attachment1, e.CurveSize0, e.CurveSize1 = a, b, L * 0.36, L * 0.36
		e.Texture, e.TextureMode, e.TextureLength, e.TextureSpeed = TEX.wisp, Enum.TextureMode.Wrap, w * (3.2 + i), 0.035 + i * 0.03
		e.FaceCamera, e.LightEmission, e.LightInfluence, e.Segments = true, 0.35, 0.25, 20
		e.Width0, e.Width1, e.Color = w * (1 - i * 0.35), w * (1.2 - i * 0.4), CS(rgb(168, 190, 210))
		local th = thin + i * 0.12
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.22, th), NumberSequenceKeypoint.new(0.5, th + 0.1), NumberSequenceKeypoint.new(0.78, th), NumberSequenceKeypoint.new(1, 1) })
		e.Parent = p
		table.insert(list, e)
		TweenService:Create(b, TweenInfo.new(9 + math.random() * 5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = b.Position + V3(0, 3 + math.random() * 2, 4 - math.random() * 8) }):Play()
	end
	group(p, 210, list)
end

-- 골짜기 어귀에 고인 빛 안개: 멀리서 봐도 그 협곡의 빛깔이 배어 나옴(시안 3)
local function addHaze(p: BasePart)
	local s, c, a = p:GetAttribute("S") :: number, p:GetAttribute("C") :: Color3, p:GetAttribute("A") or 0.8
	group(p, 330, {
		emitter("glow", p, { Rate = 0.6, Lifetime = NR(3, 4), Speed = NR(0, 0), LightEmission = 1, Brightness = 1, Color = CS(c), Transparency = Kit.seq({ 1, a, a, 1 }), Size = Kit.seq({ s, s * 1.15 }), ZOffset = 2 }),
		emitter("dust_veil", p, { Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Rate = if PHONE then 1 else 2, Lifetime = NR(5, 8), Speed = NR(0.6, 2), EmissionDirection = Enum.NormalId.Top, SpreadAngle = V2(30, 30), LightInfluence = 0, LightEmission = 0.5, Color = CS(c), Transparency = Kit.seq({ 1, a + 0.05, a + 0.08, 1 }), Size = Kit.seq({ s * 0.4, s * 0.7 }), Rotation = NR(-10, 10), RotSpeed = NR(-5, 5) }),
	})
end

---------------------------------------------------------------- 거울면
local SHEEN = {
	HOT = { rgb(255, 104, 62), rgb(255, 176, 96) }, COLD = { rgb(132, 196, 232), rgb(214, 240, 255) }, PALE = { rgb(150, 140, 214), rgb(224, 220, 255) },
	SOUL = { rgb(150, 74, 255), rgb(216, 170, 255) }, WARM = { rgb(255, 140, 80), rgb(255, 214, 160) },
}
local breath: { any } = {}
local function addSheen(p: BasePart)
	local kind = p:GetAttribute("Kind") or "PALE"
	local c = SHEEN[kind]
	local w, h = p.Size.X, p.Size.Y
	local thin = if kind == "PALE" then 0.82 elseif kind == "WARM" then 0.62 else 0.55
	local list = {}
	if kind == "SOUL" then -- 제단의 문: 검보라 막 위로 안개가 위아래로 엇갈려 흐름
		for i, d in { { nil, rgb(46, 14, 84), 0.12, 0, 0.05 }, { "mist", rgb(150, 70, 255), 0.18, 0.045, 0.75 }, { "mist", rgb(226, 160, 255), 0.5, -0.07, 0.9 } } :: { any } do
			table.insert(list, ribbon(p, h / 2, -h / 2, w, w, 0.1 - i * 0.12, {
				Texture = if d[1] then TEX[d[1]] else "", TextureMode = Enum.TextureMode.Wrap, TextureLength = w * (if i == 2 then 1.25 else 0.8), TextureSpeed = d[4], LightEmission = d[5], Brightness = if i == 1 then 1 else 1.5, Color = CS(d[2]),
				Transparency = NumberSequence.new(d[3]),
			}))
		end
	end
	for i = 0, if kind == "SOUL" then -1 elseif PHONE then 0 else 1 do -- 유리 속에서 위아래로 엇갈려 감도는 연기 두 겹(위아래 끝은 흐려짐)
		local e = ribbon(p, h / 2, -h / 2, w * 0.97, w * 0.97, -0.05 - i * 0.12, { Texture = TEX.mist, TextureMode = Enum.TextureMode.Wrap, TextureLength = w * (1.5 - i * 0.6), TextureSpeed = if i == 0 then 0.035 else -0.055, LightEmission = 0.8, Brightness = 1.2, Color = CS(c[1 + i]) })
		table.insert(list, e)
		table.insert(breath, { e = e, base = thin + i * 0.12, seed = math.random() * 100 })
	end
	table.insert(list, volume("svd_dot", p, { -- 거울에서 새어 나오는 빛 가루
		Rate = w * h / (if kind == "PALE" then 60 else 26), Lifetime = NR(2, 4), Speed = NR(0.8, 3), EmissionDirection = Enum.NormalId.Front, SpreadAngle = V2(38, 38), Acceleration = V3(0, if kind == "COLD" then -0.3 else 0.7, 0), Drag = 0.3,
		LightEmission = 1, Brightness = 2.6, Color = CS(c[2], c[1]), Transparency = Kit.seq({ 1, 0.1, 0.4, 1 }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.16, 0.08), NumberSequenceKeypoint.new(1, 0.04) }),
	}))
	group(p, 190, list)
end

local bobs: { [BasePart]: any } = {}
local function addBob(p: BasePart)
	bobs[p] = { home = p.CFrame, seed = math.random() * 10 }
end
local swims: { [BasePart]: any } = {}
local function addShadow(p: BasePart) -- 얼음 밑의 큰 그림자(그림의 오른쪽 = 머리)
	local b = Kit.part({ Name = "IceShadow", Transparency = 1, Size = V3(40, 0.05, 20) })
	local x = Instance.new("Decal")
	x.Texture, x.Face, x.Transparency = TEX.shadow, Enum.NormalId.Top, 0.3
	x.Parent = b
	b.Parent = p
	swims[p] = { p = b, x = x, c = p.Position + V3(0, 0.08, 0) }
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
local RISE = { Lifetime = NR(2.4, 4.6), Speed = NR(1.5, 5), EmissionDirection = Enum.NormalId.Top, SpreadAngle = V2(38, 38), Acceleration = V3(0.5, 1, 0), LightEmission = 1, Transparency = Kit.seq({ 0.4, 0.05, 0.3, 1 }) }
local function flakes(box: BasePart, rate: number, a: Color3, b: Color3, size: number, o: any?) -- 재: 팔랑거리며 내려앉음
	local p = { Rate = rate, Lifetime = NR(5, 9), Speed = NR(1.2, 3), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = V2(50, 50), Acceleration = V3(0.7, -0.25, 0.2), Rotation = NR(0, 360), RotSpeed = NR(-80, 80), LightInfluence = 0.6, LightEmission = 0, Brightness = 1.2, Color = CS(a, b), Transparency = Kit.seq({ 1, 0.1, 0.15, 1 }), Size = NumberSequence.new(size, size * 0.4) }
	for k, v in o or {} do
		p[k] = v
	end
	return air("chips", box, p)
end
function AIR.F5_START(box) -- 붉은 빛 속에 떠도는 먼지와 야영지 연기
	return { dots(box, 26, rgb(255, 176, 150), rgb(255, 84, 66), 0.09, 2, { Acceleration = V3(0, -0.08, 0) }), mistOf(box, 4, rgb(120, 40, 34), 0.86, 14, 26) }
end
function AIR.F5_HELLFIRE(box)
	return { dots(box, 64, rgb(255, 206, 120), rgb(255, 84, 26), 0.26, 3.2, RISE), mistOf(box, 6, rgb(150, 60, 26), 0.85, 14, 26, { LightEmission = 0.3, Speed = NR(1, 3) }) }
end
function AIR.F5_WRAITH(box) -- 바닥에 깔려 흐르는 안개와 떠도는 넋
	return {
		mistOf(box, 26, rgb(132, 152, 172), 0.56, 12, 24, { LightInfluence = 0.5, LightEmission = 0.08, Speed = NR(0.8, 2.4) }),
		dots(box, 7, rgb(190, 232, 255), rgb(96, 156, 206), 0.2, 2, { Lifetime = NR(3, 6), Speed = NR(0.5, 1.6), Acceleration = V3(0, 0.35, 0) }),
	}
end
function AIR.F5_FROST(box) -- 잔눈이 비스듬히 날리고 바닥으로 눈가루가 쓸림
	return {
		air("snowflake", box, { Rate = 120, Lifetime = NR(3.5, 6), Speed = NR(3, 6), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = V2(24, 24), Acceleration = V3(1.1, -0.5, 0.4), Rotation = NR(0, 360), RotSpeed = NR(-50, 50), LightInfluence = 0.35, LightEmission = 0.2, Brightness = 1.5, Color = CS(rgb(238, 246, 255)), Transparency = Kit.seq({ 1, 0.12, 0.2, 1 }), Size = NumberSequence.new(0.17, 0.08) }),
		mistOf(box, 7, rgb(190, 208, 230), 0.8, 12, 24, { Lifetime = NR(4, 7), Speed = NR(4, 9), EmissionDirection = Enum.NormalId.Right, SpreadAngle = V2(10, 4), LightInfluence = 0.5 }),
	}
end
function AIR.F5_SHARD(box) -- 반짝이며 떠도는 유리 가루
	return {
		air("twinkle", box, { Rate = 16, Lifetime = NR(1.2, 2.8), Speed = NR(0.1, 0.6), SpreadAngle = ALL, LightEmission = 1, Brightness = 2, Color = CS(rgb(236, 230, 255), rgb(170, 190, 255)), Transparency = Kit.seq({ 1, 0.2, 1 }), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.46, 0.2), NumberSequenceKeypoint.new(1, 0) }), RotSpeed = NR(-40, 40) }),
		dots(box, 14, rgb(206, 200, 255), rgb(130, 120, 200), 0.09, 1.7),
		mistOf(box, 6, rgb(96, 86, 126), 0.8, 12, 24),
	}
end
function AIR.F5_WASTE(box) -- 붉은 바람에 쓸리는 불티와 먼지
	local W = { EmissionDirection = Enum.NormalId.Right, SpreadAngle = V2(14, 10) }
	return {
		dots(box, 72, rgb(255, 196, 112), rgb(255, 78, 26), 0.32, 3, { Lifetime = NR(2, 4), Speed = NR(7, 15), EmissionDirection = W.EmissionDirection, SpreadAngle = W.SpreadAngle, Acceleration = V3(0, 0.7, 0), Transparency = Kit.seq({ 0.4, 0.05, 0.3, 1 }) }),
		mistOf(box, 9, rgb(140, 62, 44), 0.76, 13, 24, { Lifetime = NR(3, 5), Speed = NR(8, 15), EmissionDirection = W.EmissionDirection, SpreadAngle = V2(8, 3) }),
	}
end
function AIR.F5_FOREST(box) -- 검은 재와 불티
	return { flakes(box, 26, rgb(34, 26, 34), rgb(16, 12, 16), 0.32), dots(box, 76, rgb(255, 186, 104), rgb(255, 70, 30), 0.34, 3, RISE), mistOf(box, 7, rgb(98, 34, 36), 0.8, 14, 26) }
end
function AIR.F5_ASH(box) -- 눈처럼 내리는 재
	return { flakes(box, 110, rgb(196, 192, 188), rgb(120, 116, 114), 0.24), mistOf(box, 12, rgb(170, 166, 164), 0.7, 14, 28, { Speed = NR(2, 5), EmissionDirection = Enum.NormalId.Right, SpreadAngle = V2(10, 4), LightInfluence = 0.6 }) }
end
function AIR.F5_LAKE(box)
	return { dots(box, 70, rgb(255, 214, 130), rgb(255, 88, 26), 0.18, 3.4, RISE), mistOf(box, 7, rgb(170, 74, 30), 0.82, 14, 26, { LightEmission = 0.35, Speed = NR(1, 3) }) }
end
function AIR.F5_CELLAR(box)
	return { dots(box, 10, rgb(255, 190, 150), rgb(196, 96, 70), 0.07, 1.6) }
end
AIR.F5_DEN = AIR.F5_HELLFIRE
for k, h in { START = 34, HELLFIRE = 24, DEN = 24, WRAITH = 6, FROST = 26, SHARD = 20, WASTE = 20, FOREST = 24, ASH = 28, LAKE = 24, CELLAR = 10 } do
	HIGH["F5_" .. k] = h
end

---------------------------------------------------------------- 땅 그림: 지형 재질 → 5층 그림과 색(그림에 곱해짐)
local GROUND = {
	{ M.CrackedLava, "F5_Hell", rgb(186, 180, 178) }, { M.Limestone, "F5_Wail", rgb(160, 164, 168) }, { M.Glacier, "F5_Frost", rgb(210, 218, 226) }, { M.Pavement, "F5_Shard", rgb(192, 200, 186) },
	{ M.Asphalt, "F5_Waste", rgb(186, 176, 172) }, { M.Salt, "F5_Ash", rgb(182, 182, 177) },
}
local before: { any }? = nil
local function dressGround(on: boolean)
	if on == (before ~= nil) then
		return
	end
	if on then
		before = {}
		for _, g in GROUND do
			table.insert(before :: { any }, { g[1], MaterialService:GetBaseMaterialOverride(g[1]), terrain:GetMaterialColor(g[1]) })
			MaterialService:SetBaseMaterialOverride(g[1], g[2])
			terrain:SetMaterialColor(g[1], g[3])
		end
	else
		for _, b in before :: { any } do
			MaterialService:SetBaseMaterialOverride(b[1], b[2] or "")
			terrain:SetMaterialColor(b[1], b[3])
		end
		before = nil
	end
end

---------------------------------------------------------------- 미리 받아 두기(4층에 있을 때 = 야영지와 지옥불, 5층에 들면 = 나머지. 목록은 서버 Floor5Generator.PRELOAD)
local asked: { [string]: boolean } = {}
local function fetch(keys: { string }, extra: { any }?)
	task.spawn(function()
		if extra then
			pcall(ContentProvider.PreloadAsync, ContentProvider, extra)
		end
		local src = ReplicatedStorage:WaitForChild("F5Preload", 20)
		for _, key in keys do
			local v = src and src:FindFirstChild(key)
			if asked[key] or not v then
				continue
			end
			asked[key] = true
			local batch = {}
			for _, line in string.split(v.Value, "\n") do
				local q = string.split(line, " ")
				local m = Instance.new("SpecialMesh")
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
local first = false
function Floor5Fx.preload()
	task.delay(8, function()
		local list = nil
		if not first then
			first, list = true, {}
			for _, v in MaterialService:GetChildren() do -- 바닥 그림
				if v:IsA("MaterialVariant") and string.sub(v.Name, 1, 3) == "F5_" then
					table.insert(list, v)
				end
			end
			task.spawn(function()
				local ids, seen = {}, {}
				for _, id in TEX do
					table.insert(ids, id)
				end
				Kit.warm(ids)
				local sky = {}
				for _, look in Floor5.SKY do
					for _, id in look do
						if not seen[id] then
							seen[id] = true
							table.insert(sky, id)
						end
					end
				end
				fetchOnly(sky)
			end)
		end
		fetch({ "CAMP", "HELLFIRE" }, list)
	end)
end

---------------------------------------------------------------- 조명 · 하늘. 돌려주는 것 = 하늘 이름
local KEYS = { "Ambient", "OutdoorAmbient", "FogColor" }
local shown = false
function Floor5Fx.look(dt: number): string
	local pos = rootPos()
	zone = (pos and zoneAt(pos)) or zone
	local L = Floor5.LIGHTING[zone]
	local k = math.min(1, dt * 1.5)
	if not shown then
		shown, k = true, 1
		dressGround(true)
		fetch({ "CAMP", "HELLFIRE", "WRAITH", "FROST", "SHARD", "MIRROR" })
	end
	if Lighting:GetAttribute("DevHold") then -- 시험 도구: 조명을 손으로 만지는 동안
		return "F5_" .. zone
	end
	Lighting.ClockTime, Lighting.Brightness = L.ClockTime, L.Brightness
	for _, key in KEYS do
		(Lighting :: any)[key] = ((Lighting :: any)[key] :: Color3):Lerp((L :: any)[key], k)
	end
	Lighting.FogStart += (L.FogStart - Lighting.FogStart) * k
	Lighting.FogEnd += (L.FogEnd - Lighting.FogEnd) * k
	Lighting.ExposureCompensation += (L.ExposureCompensation - Lighting.ExposureCompensation) * k
	return "F5_" .. zone
end
function Floor5Fx.leave()
	shown = false
	dressGround(false)
end

function Floor5Fx.start()
	local more, floorAt = Floor2Fx.more, Floor2Fx.floorAt
	Floor2Fx.more = function(here: Vector3): string?
		local z = more and more(here)
		if z then
			return z
		end
		z = zoneAt(here)
		return z and "F5_" .. z
	end
	Floor2Fx.floorAt = function(here: Vector3): number? -- 쟁반 바위 위 · 지하실은 발밑이 지형이 아님
		local z = zoneAt(here)
		if z == "START" or z == "CELLAR" then
			local r = rootPos()
			return r and r.Y - 3
		end
		return floorAt and floorAt(here)
	end
	onTag("F5Lava", addLava, function(p)
		lavas[p] = nil
	end, true)
	onTag("F5Fall", withPics({ TEX.fall }, addFall), dropGroup)
	onTag("F5Heat", addHeat, dropGroup)
	onTag("F5Glow", addGlow, function(p)
		if glows[p] then
			glows[p].want = 0
			glows[p] = nil
		end
	end)
	onTag("F5Shaft", withPics({ TEX.ray1, TEX.ray2 }, addShaft), dropGroup)
	onTag("F5Mist", addMist, function(p)
		mists[p] = nil
	end)
	onTag("F5Pour", addPour, dropGroup)
	onTag("F5Sheen", withPics({ TEX.mist }, addSheen), dropGroup)
	onTag("F5Bob", addBob, function(p)
		bobs[p] = nil
	end, true)
	onTag("F5Haze", addHaze, dropGroup)
	onTag("F5Wisp", withPics({ TEX.wisp }, addWisp), dropGroup)
	onTag("F5Shadow", addShadow, function(p)
		swims[p] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(0.3)
			local cam = Workspace.CurrentCamera.CFrame
			local here = cam.Position
			pickLights(here, cam.LookVector)
			for _, g in groups do
				local on = (g.at - here).Magnitude < g.far
				if on ~= g.on then
					g.on = on
					for _, e in g.list do
						e.Enabled = on
					end
				end
			end
		end
	end)
	RunService:BindToRenderStep("Floor5Fx", Enum.RenderPriority.Camera.Value - 1, function(dt)
		stepLights(dt, os.clock())
		if not shown then
			return
		end
		local t = Workspace:GetServerTimeNow() % 86400
		local here = Workspace.CurrentCamera.CFrame.Position
		if zone == "START" then
			stepRays(here)
		end
		for p, l in lavas do
			if (l.home.Position - here).Magnitude < l.r + 320 then
				p.CFrame = l.home * CFrame.new(l.dir * (t * l.v % TILE - TILE / 2))
			end
		end
		for p, list in mists do
			if (p.Position - here).Magnitude < 260 then
				for _, m in list do
					m[1].OffsetStudsU, m[1].OffsetStudsV = t * m[2] % m[1].StudsPerTileU, t * m[3] % m[1].StudsPerTileV
				end
			end
		end
		for p, b in bobs do
			p.CFrame = b.home * CFrame.new(0, math.sin(t * 0.55 + b.seed) * 0.7, 0) * CFrame.Angles(math.sin(t * 0.31 + b.seed) * 0.02, math.sin(t * 0.23 + b.seed * 2) * 0.03, math.sin(t * 0.37 + b.seed * 3) * 0.02)
		end
		for _, s in swims do
			local a = t * 0.2
			local r = 17 + 4 * math.sin(t * 0.11)
			local at = s.c + V3(math.cos(a) * r, 0, math.sin(a) * r)
			local head = V3(-math.sin(a), 0, math.cos(a))
			s.p.CFrame = CFrame.lookAt(at, at + head) * CFrame.Angles(0, math.pi / 2 + math.sin(t * 1.3) * 0.05, 0) -- 부품의 +X = 머리
			s.x.Transparency = 0.34 + 0.22 * math.sin(t * 0.27)
		end
		for i = #breath, 1, -1 do
			local b = breath[i]
			if b.e.Parent then
				local n = math.clamp(b.base + math.noise(t * 0.5, b.seed) * 0.22, 0, 1)
				b.e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.22, n), NumberSequenceKeypoint.new(0.78, n), NumberSequenceKeypoint.new(1, 1) })
			else
				table.remove(breath, i)
			end
		end
	end)
end

return Floor5Fx
