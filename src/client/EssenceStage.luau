-- 정수 강화 무대(12-24): 신전 제단 위에 정수가 떠 있고, 빛 씨앗이 하나씩 꽂힌다. 겹(이펙트)은 EssenceFx, 구슬은 EssenceOrb
--   사용자 「대장간처럼 성공 실패를 느낌으로 · 대장간과 최대한 동일한 UI · 전체적으로 대장간 느낌에 정수 버전으로」
--   → 방 뼈대·카메라·박자·흔들림(StageKit)은 ForgeStage 와 똑같다. 쓰는 법도 같다:
--     local s = EssenceStage.open() → s.setItem({ key, color, rainbow }) → s.play(결과, { to = 단계 }, 끝나면) · s.skip() · s.close()
--     결과 = "success" | "fail"(그대로) | "destroyed" | "guarded"(보호권이 막음)
--   박자: 우웅 … 우웅 … 우웅 … 숨 멎는 동안 마지막 빛이 높이 오름 … 콰앙 → 정적 → 결과. 큰 판(+6부터 = 실패하면 부서지는 구간, 그리고 수호자 정수)은 한 번 더
--   소품은 ReplicatedStorage.VFX.Essence.Props(아델린 자리의 제단·촛불·여신상·휘장을 떠 둔 것)
local ContextActionService = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local VfxAssets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local EssenceEnh = require(ReplicatedStorage.Shared.Config.EssenceEnh)
local Kit = require(script.Parent.VfxKit)
local EssenceFx = require(script.Parent.EssenceFx)
local EssenceHalo = require(script.Parent.EssenceHalo)
local EssenceOrb = require(script.Parent.EssenceOrb)
local ForgeFx = require(script.Parent.ForgeFx)
local Settings = require(script.Parent.Settings)
local ScreenFx = require(script.Parent.ScreenFx)
local Sfx = require(script.Parent.Sfx)
local StageKit = require(script.Parent.StageKit)

local EssenceStage = {}
local V3 = Vector3.new
local UP = V3(0, 1, 0)
local WHITE = Color3.new(1, 1, 1)
local rgb = Color3.fromRGB

local TOP_Y = 2.86 -- 제단 그릇 높이
local ORB_Y, ORB_R = 4.3, 0.92
local CAM_POS, CAM_LOOK, FOV = V3(0, 6.9, -10.2), V3(0, 4.05, 0), 34 -- 대장간과 같은 자리·화각(보는 곳만 정수 높이)
local lampAt = StageKit.lampAt

---------------------------------------------------------------- 방
-- 촛불 심지 자리(촛대 가운데에서)
local WICKS = { V3(-0.02, 1.65, 0.09), V3(0.39, 1.33, -0.04), V3(-0.09, 1.1, -0.25), V3(-0.45, 0.98, -0.19), V3(0.21, 0.94, 0.2), V3(0.18, 0.88, -0.45), V3(-0.27, 0.86, 0.12), V3(0.51, 0.81, 0.2) }

local function buildRoom(R: Vector3)
	local room = Instance.new("Model")
	room.Name = "EssenceRoomStage"
	local function part(size: Vector3, pos: Vector3, color: Color3, mat: Enum.Material, rot: CFrame?, shape: Enum.PartType?)
		local x = Instance.new("Part")
		x.Anchored, x.CanCollide, x.CanQuery, x.CanTouch = true, false, false, false
		x.Shape = shape or Enum.PartType.Block
		x.Size, x.CFrame, x.Color, x.Material = size, CFrame.new(R + pos) * (rot or CFrame.new()), color, mat
		x.Parent = room
		return x
	end
	local stone, wall, pillar = rgb(76, 76, 86), rgb(48, 50, 64), rgb(78, 80, 96)
	part(V3(40, 1, 34), V3(0, -0.5, 0), stone, Enum.Material.Pavement)
	part(V3(40, 26, 1), V3(0, 13, 12), wall, Enum.Material.Slate)
	part(V3(1, 26, 34), V3(-16, 13, 0), wall, Enum.Material.Slate)
	part(V3(1, 26, 34), V3(16, 13, 0), wall, Enum.Material.Slate)
	part(V3(40, 26, 1), V3(0, 13, -16), wall, Enum.Material.Slate)
	part(V3(40, 1, 34), V3(0, 19, 0), rgb(30, 30, 38), Enum.Material.Slate)
	-- 제단을 올린 낮은 단 두 층
	local lay = CFrame.Angles(0, 0, math.rad(90))
	part(V3(0.24, 8.6, 8.6), V3(0, 0.12, 0), rgb(88, 88, 100), Enum.Material.Pavement, lay, Enum.PartType.Cylinder)
	part(V3(0.5, 13, 13), V3(0, -0.13, 0), rgb(70, 70, 82), Enum.Material.Pavement, lay, Enum.PartType.Cylinder)
	-- 기둥(받침·머리 포함)
	for _, p in { V3(-8.4, 0, 8), V3(8.4, 0, 8), V3(-12, 0, 2), V3(12, 0, 2) } do
		part(V3(18, 1.7, 1.7), p + V3(0, 9, 0), pillar, Enum.Material.Limestone, lay, Enum.PartType.Cylinder)
		part(V3(2.6, 0.8, 2.6), p + V3(0, 0.4, 0), pillar, Enum.Material.Limestone)
	end
	local props = ReplicatedStorage:WaitForChild("VFX"):WaitForChild("Essence"):WaitForChild("Props")
	local function prop(name: string, pos: Vector3, yaw: number, k: number): BasePart
		local c = (props:FindFirstChild(name) :: BasePart):Clone()
		c.Size *= k
		c.CFrame = CFrame.new(R + pos + V3(0, c.Size.Y / 2, 0)) * CFrame.Angles(0, math.rad(yaw), 0)
		c.Parent = room
		return c
	end
	local altar = prop("altar", V3(0, 0.24, 0), 0, (TOP_Y - 0.24) / 2.94)
	prop("goddess", V3(0, 0, 9), 0, 0.62)
	prop("banner", V3(-5, 1.4, 10.8), 0, 1.25)
	prop("banner", V3(5, 1.4, 10.8), 0, 1.25)
	-- 촛불: 심지마다 작은 불꽃
	local flames, wicks, moon = {}, {}, {}
	local a = VfxAssets.tex.sv_flame
	for i, c in { { V3(-3.5, 0.24, 1.7), 20, 0.86, 8 }, { V3(3.6, 0.24, 1.5), -140, 0.9, 8 }, { V3(-4.9, 0, 5.4), 90, 1.05, 5 }, { V3(5.1, 0, 5.6), 200, 1.0, 5 } } do
		local m = prop("candles", c[1], c[2], c[3])
		table.insert(wicks, m.Position + V3(0, 1.15 * c[3], 0))
		for q = 1, c[4] do
			local at = Instance.new("Attachment")
			at.Position = WICKS[q] * c[3] + V3(0, 0.03, 0)
			at.Parent = m
			local e = Instance.new("ParticleEmitter")
			e.Texture = a.id
			e.FlipbookLayout = (Enum.ParticleFlipbookLayout :: any)["Grid" .. a.grid .. "x" .. a.grid]
			e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
			e.Rate, e.Lifetime, e.Speed = 6, NumberRange.new(0.35, 0.5), NumberRange.new(0.12, 0.3)
			e.Size = Kit.seq({ 0.13, 0.2, 0.1 })
			e.Color = Kit.cseq({ rgb(255, 232, 170), rgb(255, 168, 70) })
			e.LightEmission, e.LightInfluence, e.Brightness, e.LockedToPart = 0.6, 0, 1.7, true
			e.Transparency = Kit.seq({ 0.5, 0.05, 0.2, 1 })
			e.Parent = at
			table.insert(flames, { e = e, rate = 6, hot = rgb(255, 232, 170), main = rgb(255, 168, 70) })
			if q <= 4 or i <= 2 then -- 불꽃 둘레의 번짐
				local g = Instance.new("ParticleEmitter")
				g.Texture = VfxAssets.tex.svd_glow.id
				g.Rate, g.Lifetime, g.Speed, g.Size = 3, NumberRange.new(0.6), NumberRange.new(0), Kit.seq({ 0.7, 0.85, 0.7 })
				g.Color = ColorSequence.new(rgb(255, 170, 80))
				g.LightEmission, g.LightInfluence, g.Brightness, g.LockedToPart = 0.5, 0, 1, true
				g.Transparency = Kit.seq({ 1, 0.84, 1 })
				g.Parent = at
				table.insert(flames, { e = g, rate = 3, hot = rgb(255, 170, 80), main = rgb(255, 170, 80) })
			end
		end
	end
	-- 높은 창에서 비스듬히 드는 달빛 + 떠다니는 먼지
	for q, d in { { -7, 2.6, 0.93 }, { -4.6, 1.5, 0.95 }, { -9, 1.2, 0.95 } } do
		local h = part(V3(0.2, 0.2, 0.2), V3(0, 0, 0), WHITE, Enum.Material.SmoothPlastic)
		h.Transparency = 1
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = h, h
		a0.WorldPosition, a1.WorldPosition = R + V3(-d[1] + 1, 15, 8.5), R + V3(-d[1] - 9, -1, 5 - q)
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = a0, a1, true, 6
		b.Texture = VfxAssets.tex.glow.id
		b.TextureMode = Enum.TextureMode.Stretch
		b.Color = ColorSequence.new(rgb(170, 190, 255))
		b.Width0, b.Width1 = d[2], d[2] * 1.7
		b.LightEmission, b.LightInfluence, b.Brightness = 0.6, 0, 1.2
		b.Transparency = Kit.seq({ { 0, 1 }, { 0.25, d[3] }, { 0.7, d[3] + 0.02 }, { 1, 1 } })
		b.Parent = h
		table.insert(moon, b)
	end
	local air = part(V3(16, 8, 10), V3(0, 5, 3), WHITE, Enum.Material.SmoothPlastic)
	air.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Texture = VfxAssets.tex.svd_dot.id
	e.Rate, e.Lifetime, e.Speed, e.SpreadAngle = 9, NumberRange.new(4, 7), NumberRange.new(0.05, 0.25), Vector2.new(180, 180)
	e.Size = Kit.seq({ 0.03, 0.05, 0.03 })
	e.Color = ColorSequence.new(rgb(255, 226, 180))
	e.LightEmission, e.LightInfluence, e.Brightness = 0.6, 0, 1.6
	e.Transparency = Kit.seq({ 1, 0.5, 0.3, 0.6, 1 })
	e.Parent = air
	table.insert(flames, { e = e, rate = 9 })
	room.Parent = Workspace
	return room, altar, flames, wicks, moon
end

---------------------------------------------------------------- 빛 씨앗: 정수 둘레를 돌다가 하나씩 꽂힌다(대장간의 망치)
local function newSeed(room: Instance, P: any)
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch, ball.CastShadow = true, false, false, false, false
	ball.Material, ball.Color, ball.Size = Enum.Material.Neon, P.hot:Lerp(WHITE, 0.5), V3(0.13, 0.13, 0.13)
	ball.CFrame = CFrame.new(0, -500, 0)
	local mid = Instance.new("Attachment")
	mid.Parent = ball
	local gl = {}
	for q, d in { { "svd_glow", 0.9, P.main, 0.72 }, { "svd_glow", 0.34, P.hot, 0.4 }, { "svd_star", 0.42, P.hot, 0.5 } } do
		local e = Instance.new("ParticleEmitter")
		e.Texture = VfxAssets.tex[d[1]].id
		e.Rate, e.Lifetime, e.Speed = 22, NumberRange.new(0.16), NumberRange.new(0)
		e.Size, e.Color = Kit.seq(d[2]), ColorSequence.new(d[3])
		e.LightEmission, e.LightInfluence, e.Brightness, e.LockedToPart = 0.5, 0, 1.1, true
		e.Transparency = Kit.seq({ 1, d[4], 1 })
		if q == 3 then
			e.Rotation = NumberRange.new(0, 90)
		end
		e.Parent = mid
		table.insert(gl, { e = e, s = d[2] })
	end
	local trails = {}
	for _, d in { { 0.085, 0.35, P.main, 0.42 }, { 0.024, 0.1, rgb(255, 246, 226), 0.3 } } do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = V3(0, d[1], 0), V3(0, -d[1], 0)
		a0.Parent, a1.Parent = ball, ball
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1, tr.Lifetime, tr.MinLength, tr.FaceCamera = a0, a1, d[4], 0.03, true
		tr.Color, tr.Transparency = ColorSequence.new(d[3]), NumberSequence.new(d[2], 1)
		tr.WidthScale = NumberSequence.new(1, 0)
		tr.LightEmission, tr.LightInfluence, tr.Brightness = 0.5, 0, 2.2
		tr.Parent = ball
		table.insert(trails, tr)
	end
	ball.Parent = room
	local me = {}
	function me.at(p: Vector3, k: number)
		ball.Size = V3(0.13, 0.13, 0.13) * k
		ball.CFrame = CFrame.new(p)
		for _, g in gl do
			g.e.Size = Kit.seq(g.s * k)
		end
	end
	function me.gone()
		ball.Transparency = 1
		for _, g in gl do
			g.e.Enabled = false
		end
		for _, tr in trails do -- 꼬리는 남아서 스러짐
			tr.Enabled = false
		end
	end
	function me.destroy()
		ball:Destroy()
	end
	return me
end

---------------------------------------------------------------- 열기
function EssenceStage.open()
	local player = Players.LocalPlayer
	local cam = Workspace.CurrentCamera
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local R = StageKit.findSpot(if hrp then hrp.Position else cam.CFrame.Position)
	local room, altar, flames, wicks, moon = buildRoom(R)
	local altarAt = altar.CFrame
	local C = R + V3(0, TOP_Y, 0) -- 제단 그릇
	local HOME = R + V3(0, ORB_Y, 0) -- 정수가 떠 있는 곳
	local saved = { fov = cam.FieldOfView, type = cam.CameraType }

	-- 불빛: 어둡게 — 정수가 이 방에서 가장 밝아야 한다(밝게 하면 흰 촛농·제단보가 하얗게 타고 구슬이 죽음)
	--   앞 위 큰 등(달빛) · 양옆 촛불(깜빡임) · 뒤에서 테두리를 잡는 푸른 빛 · 정수에서 나는 빛
	local key = lampAt(room, CFrame.lookAt(R + V3(-3.5, 13, -7), C), "SpotLight", { Face = Enum.NormalId.Front, Angle = 30, Range = 30, Brightness = 0.75, Color = rgb(200, 210, 255), Shadows = true })
	local fill = lampAt(room, CFrame.new(R + V3(1, 6, -10)), "PointLight", { Range = 22, Brightness = 0.12, Color = rgb(150, 164, 230) })
	local candle = {}
	for _, p in { V3(-3.5, 4.4, 1.2), V3(3.6, 4.4, 1), V3(-4.9, 4.2, 5), V3(5.1, 4.2, 5.2) } do
		table.insert(candle, lampAt(room, CFrame.new(R + p), "PointLight", { Range = 9, Brightness = 0.5, Color = rgb(255, 150, 70) }))
	end
	local rim = lampAt(room, CFrame.lookAt(R + V3(6, 10, 8), HOME), "SpotLight", { Face = Enum.NormalId.Front, Angle = 50, Range = 26, Brightness = 2, Color = rgb(130, 160, 255) })
	local glow = lampAt(room, CFrame.new(HOME), "PointLight", { Range = 13, Brightness = 1.4, Color = WHITE })
	-- 여신상의 두 손과 등 뒤에서 배어 나오는 빛(기운이 찰수록)
	local hands = { R + V3(1.65, 4.86, 7.5), R + V3(-1.76, 4.86, 7.5) }
	local handL, handE = {}, {}
	for i, p in hands do
		handL[i] = lampAt(room, CFrame.new(p + V3(0, 0.2, -0.5)), "PointLight", { Range = 6, Brightness = 0, Color = WHITE })
		for q, d in { { "svd_glow", 1.5, 0.62 }, { "svd_glow", 0.55, 0.3 }, { "svd_glint_b", 0.9, 0.35 } } do
			local e = Instance.new("ParticleEmitter")
			e.Texture, e.Rate, e.Lifetime, e.Speed = VfxAssets.tex[d[1]].id, if q == 3 then 5 else 12, NumberRange.new(0.4), NumberRange.new(0)
			e.Size, e.Transparency = Kit.seq(if q == 3 then { 0, d[2], 0 } else d[2]), Kit.seq({ 1, d[3], 1 })
			e.LightEmission, e.LightInfluence, e.LockedToPart, e.ZOffset, e.Enabled = 0.6, 0, true, 0.8, false
			if q == 3 then
				e.Rotation = NumberRange.new(0, 90)
			end
			e.Parent = handL[i].Parent
			table.insert(handE, e)
		end
	end
	local aura = lampAt(room, CFrame.new(R + V3(0, 5.6, 10.6)), "PointLight", { Range = 13, Brightness = 0, Color = WHITE })
	local back = EssenceHalo.back(room)
	local floor = EssenceHalo.floor(room, R)
	local rubble = EssenceHalo.rubble(room, R, 22)
	local dof = Instance.new("DepthOfFieldEffect")
	dof.Name = "EssenceDof"
	dof.FocusDistance = (CAM_POS - V3(0, ORB_Y, 0)).Magnitude
	dof.InFocusRadius = 5
	dof.NearIntensity, dof.FarIntensity = 0, 0.36
	dof.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "EssenceCC"
	cc.Parent = Lighting
	local sky = { a = Lighting.Ambient, o = Lighting.OutdoorAmbient } -- 마을 저녁 하늘 색은 여는 동안만 중립으로
	Lighting.Ambient, Lighting.OutdoorAmbient = rgb(28, 29, 40), rgb(28, 29, 40)
	local grades = {}
	for _, e in Lighting:GetChildren() do
		if e:IsA("ColorCorrectionEffect") and e ~= cc and e.Enabled and string.find(e.Name, "Grade") then
			e.Enabled = false
			table.insert(grades, e)
		end
	end
	ScreenFx.hold = true

	local self: any = { root = R }
	-- 장면 값(EssenceFx 의 결과가 여기를 바꾸고, 매 프레임 그대로 그린다)
	--   lit 등불 · fire 촛불 · power 정수 기운 · white 하얗게 · grey0 정수가 식음 · spin 도는 빠르기 · size 크기 · lift 떠오름 · hide 없음 · open 겉이 갈라짐
	--   halo 후광 열림 · haloL 세기 · haloSpin 도는 빠르기 · fling 후광이 흩어짐 · sigil 바닥 문양 켜진 겹(0~3) · sigilL 문양 번쩍 · float 돌이 떠오름 · whirl 돌이 돎 · gather 모임
	--   holy 촛불·달빛이 정수 색으로 물듦 · grace 여신상 손의 빛 · surge 촛불이 확 일렁임
	--   red 정수 색으로 물드는 화면 · grey 화면 잿빛 · dolly 다가감 · sink 처짐 · roll 기울기(도) · jitter 떨림 · shake 잔떨림 · time 방 안의 시간(0 = 멎음)
	local function fresh()
		return { lit = 1, fire = 1, power = 0, white = 0, grey0 = 0, spin = 1, size = 1, lift = 0, hide = false, open = false, red = 0, grey = 0, dolly = 0, sink = 0, roll = 0, jitter = 0, shake = 0, time = 1,
			halo = 0, haloL = 0, haloSpin = 1, fling = 0, sigil = 0, sigilL = 0, float = 0, whirl = 0, gather = 0, holy = 0, grace = 0, surge = 0 }
	end
	local v: any = fresh()
	local clock, seen = 0, 1
	local orb: any = nil
	local push = { p = Vector3.zero, v = Vector3.zero, s = 0, sv = 0 } -- 꽂힐 때 밀렸다 돌아오는 용수철(자리 · 크기)
	local at = HOME

	local ctx: any = { R = R, C = C, r = ORB_R, half = ORB_R, P = nil, hands = hands, wicks = wicks, blast = rubble.blast }
	function ctx.at(): Vector3
		return at
	end
	function ctx.cam(): Vector3
		return cam.CFrame.Position
	end
	function ctx.along(u: number): Vector3 -- 대장간 부품이 쓰는 「물건 위 자리」
		return at + V3(u * ORB_R * 0.7, math.sin(u * 7) * ORB_R * 0.5, -0.2)
	end
	function ctx.pieces(): { any }
		return orb and orb.pieces(at, ORB_R) or {}
	end

	local spring, kick, swing = StageKit.spring()
	ctx.kick = kick

	local soft = { dolly = 0, sink = 0, roll = 0 }
	local holy, painted = 0, -1 -- 촛불·달빛 물든 정도(천천히 따라감)
	local function aim()
		local s = if Settings.get("shake") == false then 0 else v.shake
		local sx, sy = math.noise(clock * 31, 1) * s, math.noise(clock * 29, 7) * s
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = FOV + spring.z[1]
		local hx, hy = math.noise(clock * 0.4, 21) * 0.03 * v.time, math.noise(clock * 0.35, 33) * 0.025 * v.time
		local pos, look = R + CAM_POS, R + CAM_LOOK - V3(0, soft.sink, 0)
		cam.CFrame = CFrame.lookAt(pos:Lerp(look, soft.dolly), look) * CFrame.new(sx * 0.6 + hx + spring.x[1], sy * 0.6 + hy + spring.y[1], 0) * CFrame.Angles(math.rad(sy * 1.6), math.rad(sx * 1.6), math.rad(sx * 0.6 + soft.roll + spring.r[1]))
	end

	local play: any = nil
	local function finish()
		local p = play
		play = nil
		ContextActionService:UnbindAction("EssenceSkip")
		if p then
			if p.info.cleanup then -- 되감던 시간·들뜬 조각은 꼭 되돌림
				p.info.cleanup()
			end
			for _, s in p.seeds do
				s.destroy()
			end
			if ctx.spare then -- 깨지기 전에 창이 닫힘
				ctx.spare.drop()
				ctx.spare = nil
			end
			if p.done then
				p.done()
			end
		end
	end
	local function step(dt: number)
		clock += dt
		seen = math.min(1, seen + dt / 0.32)
		swing(dt)
		for key0, now in soft do
			soft[key0] = now + (v[key0] - now) * (1 - math.exp(-11 * dt))
		end
		local n = math.clamp(math.ceil(dt / 0.008), 1, 12)
		for _ = 1, n do
			local h = dt / n
			push.v += (-420 * push.p - 13 * push.v) * h
			push.p += push.v * h
			push.sv += (-520 * push.s - 15 * push.sv) * h
			push.s += push.sv * h
		end
		if ctx.spare then
			ctx.spare.step()
		end
		altar.CFrame = altarAt + V3(0, spring.a[1] * 0.35, 0)
		local bob = math.sin(clock * 1.5) * 0.055 * v.time
		local j = v.jitter
		local shiftJ = if j > 0 then V3(math.noise(clock * 47, 1), math.noise(clock * 53, 5), math.noise(clock * 41, 9)) * j * 3 else Vector3.zero
		at = HOME + V3(0, v.lift + bob, 0) + push.p + shiftJ
		aim()
		if play then
			if play.hold > 0 then
				play.hold -= dt
			else
				play.t += dt
				local ok, err = pcall(play.fn, play.t, dt)
				if not ok then
					warn("[EssenceStage]", err)
					v = fresh()
					finish()
				end
			end
		end
		if orb then
			local pop = 1 - (1 - seen) ^ 3 * math.cos(seen * 5)
			orb.step(CFrame.new(at), ORB_R * v.size * (1 + push.s) * math.max(0.05, pop), { power = v.power, white = v.white, grey = v.grey0, spin = v.spin, hide = v.hide, open = v.open, time = v.time }, dt * v.time)
		end
		local lit, fireK = v.lit, v.fire
		local alive = if v.hide then 0 else 1 - 0.8 * v.grey0
		glow.Brightness = (1.1 + 0.35 * v.power + 0.8 * v.white) * alive * (if v.open then 1.1 else 1)
		glow.Range = 12 + 5 * v.white
		if orb then
			glow.Color = (orb.now or ctx.P.main):Lerp(WHITE, 0.12 + 0.25 * v.white)
		end
		for i, l in candle do
			l.Brightness = 0.55 * (0.86 + 0.1 * math.noise(clock * 6, i * 3) + 0.08 * math.noise(clock * 15, i * 9)) * (0.12 + 0.88 * fireK)
		end
		key.Brightness, fill.Brightness, rim.Brightness = 0.75 * lit, 0.12 * lit, 2 * (0.45 + 0.55 * lit)
		for _, e in flames do
			e.e.Rate = e.rate * (0.3 + 0.7 * fireK) * (1 + 1.6 * v.surge)
			e.e.TimeScale = v.time
		end
		v.surge *= math.exp(-3.4 * dt)
		v.sigilL *= math.exp(-4.2 * dt)
		-- 후광 · 바닥 문양 · 떠오르는 돌 · 물드는 촛불
		if ctx.P then
			local now = orb and orb.now or ctx.P.main
			local c1, c2 = EssenceHalo.colors(ctx.P, now, ForgeFx.PALE.main, v.white * 0.5)
			local ht = dt * v.time
			back.step(at, cam.CFrame.Position, c1, v, if v.time < 0.02 then 0 else dt)
			floor.step(c2, v, dt)
			rubble.step(v, ctx.P.dust, ht)
			holy += (v.holy - holy) * (1 - math.exp(-(if v.holy > holy then 9 else 3) * dt))
			if math.abs(holy - painted) > 0.03 or (holy > 0.05 and self.item and self.item.rainbow) then
				painted = holy
				local k = math.clamp(holy, 0, 1)
				for _, e in flames do
					if e.hot then
						e.e.Color = ColorSequence.new(e.hot:Lerp(ctx.P.hot, k), e.main:Lerp(now, k))
					end
				end
				for _, l in candle do
					l.Color = rgb(255, 150, 70):Lerp(now, k * 0.85)
				end
				for _, b in moon do
					b.Color = ColorSequence.new(rgb(170, 190, 255):Lerp(now, k * 0.75))
					b.Brightness = 1.2 + 2.2 * k
				end
			end
			for i, l in handL do
				l.Brightness, l.Color = 1.5 * v.grace * (0.9 + 0.2 * math.noise(clock * 5, i * 7)), now:Lerp(WHITE, 0.35)
			end
			for i, e in handE do
				e.Enabled = v.grace > 0.06
				e.Brightness, e.Color = 1.5 * v.grace, ColorSequence.new(if i % 3 == 1 then now else ctx.P.hot)
			end
			aura.Brightness, aura.Color = 1.5 * holy + 2.6 * v.sigilL, now:Lerp(WHITE, 0.2)
		end
		local dark = math.clamp(1 - lit, 0, 1)
		cc.Brightness = 0.025 - 0.16 * dark
		cc.Contrast = 0.12 + 0.1 * dark
		cc.Saturation = 0.02 - 0.14 * dark - 0.5 * v.grey + 0.15 * v.red
		cc.TintColor = rgb(252, 250, 255):Lerp(if ctx.P then ctx.P.main:Lerp(WHITE, 0.55) else WHITE, math.clamp(v.red, 0, 1)):Lerp(rgb(222, 226, 234), v.grey * 0.7)
		v.shake *= math.exp(-11 * dt)
		aim()
	end
	RunService:BindToRenderStep("EssenceStageCam", Enum.RenderPriority.Camera.Value + 5, step)

	-- it = { color, rainbow } (nil = 빈 제단)
	function self.setItem(it: any?)
		if orb then
			orb.destroy()
			orb = nil
		end
		v = fresh()
		self.item = it
		if it then
			orb = EssenceOrb.new(room, it.color, it.rainbow)
			ctx.P, ctx.tint = orb.P, orb.P.main
			seen = 0
		else
			ctx.P = nil
		end
	end

	-- 결과(kind)와 { to = 새 단계, rainbow = 수호자면 } → 처음부터 끝까지
	function self.play(kind: string, info: any, done: (() -> ())?)
		local res = EssenceFx.results[kind] or EssenceFx.results.fail
		info = table.clone(info or {})
		local big = EssenceEnh.breaks(info.to or 1) or info.rainbow == true
		info.big = big
		info.tail = if big then res.tailBig or res.tail else res.tail
		-- 날아드는 쪽(정수 → 씨앗): 앞에서 번갈아, 마지막은 위에서 곧장
		local beats = if big
			then { { 0.7, V3(0.75, 0.25, -0.62) }, { 1.45, V3(-0.8, -0.05, -0.6) }, { 2.15, V3(0.5, -0.5, -0.7) }, { 2.8, V3(-0.55, 0.55, -0.62) }, { 4.55, V3(0, 1, -0.12) } }
			else { { 0.62, V3(0.78, 0.22, -0.6) }, { 1.37, V3(-0.8, 0, -0.6) }, { 2.1, V3(0.45, 0.5, -0.74) }, { 3.35, V3(0, 1, -0.12) } }
		local n = #beats
		local last = beats[n][1]
		local T = last + (if big then 1.0 else 0.62)
		local hit, stage = 0, "hit"
		v = fresh()
		seen = 1
		local seeds = {}
		for i = 1, n do
			seeds[i] = newSeed(room, ctx.P)
		end
		if kind == "destroyed" or kind == "guarded" then
			ctx.spare = EssenceFx.ready(ctx)
		end
		local me: any = { t = 0, hold = 0, done = done, T = T, jump = false, info = info, seeds = seeds }
		local function alive(): boolean
			return play == me and not me.jump and stage ~= "result"
		end
		local where: { Vector3 } = {}
		local dived = {}
		-- 씨앗 자리: 그릇에서 솟아 → 정수 둘레를 돌다가 → 뒤로 당겨졌다가 → 꽂힘
		local function seedAt(i: number, t: number): (Vector3, number)
			local a = t * 2.1 + i * 2 * math.pi / n
			local ring = 1.75 + 0.12 * math.sin(t * 3 + i)
			local orbit = at + V3(math.cos(a) * ring, math.sin(a * 1 + i) * 0.42 + 0.05, math.sin(a) * ring * 0.8)
			local born = math.clamp((t - 0.03 * i) / 0.42, 0, 1)
			local e = 1 - (1 - born) ^ 3
			local p, k = (C + V3(0, 0.15, 0)):Lerp(orbit, e), 0.3 + 0.7 * e
			local b = beats[i]
			local dir = b[2].Unit
			local final = i == n
			local fall = if final then 0.085 else 0.1
			local from = if final then beats[n - 1][1] + 0.22 else b[1] - 0.4
			local far = if final then 2.15 else 2.5
			if t > from then
				local span = b[1] - fall - from
				local u = math.clamp((t - from) / span, 0, 1)
				local w = 1 - (1 - u) ^ (if final then 2.2 else 2.4)
				local hover = at + dir * far
				if final then
					local tremble = math.max(0, u - 0.4) * 0.09
					hover += V3(math.noise(clock * 38, 3), math.noise(clock * 43, 8), 0) * tremble
					k = k + 1.1 * w
				else
					k = k + 0.35 * w
				end
				p = p:Lerp(hover, w)
				if t > b[1] - fall then
					local q = math.clamp((t - (b[1] - fall)) / fall, 0, 1)
					p = hover:Lerp(at + dir * ORB_R, q * q)
					if not dived[i] then
						dived[i] = true
						Sfx.layer("dash", at, { vol = if final then 0.9 else 0.5, pitch = 1.25, gap = 0.01 })
					end
				end
			end
			return p, k
		end
		me.fn = function(t: number, dt: number)
			if me.jump and stage ~= "result" then -- 건너뛰기: 남은 씨앗 없이 바로 결과
				hit, stage, t, me.t = n, "hush", T, T
				v.halo, v.haloL, v.sigil, v.holy, v.float = 1, 0.6, 3, 0.8, 0.6
				for _, s in seeds do
					s.gone()
				end
				v.power = 1
			end
			for i = hit + 1, n do
				local p, k = seedAt(i, t)
				where[i] = p
				seeds[i].at(p, k)
			end
			local nxt = beats[hit + 1]
			if nxt then
				local prevT = if hit > 0 then beats[hit][1] else 0
				local span, s = nxt[1] - prevT, t - prevT
				local final = hit + 1 == n
				if hit > 0 and s >= 0.22 and not me["echo" .. hit] then
					me["echo" .. hit] = true
					if not final or hit == 2 then
						EssenceFx.echo(ctx)
						push.sv += 0.5
					end
				end
				if final then -- 숨 멎는 동안: 불빛이 가라앉고 다가간다
					local u = math.clamp((s - 0.22) / (span - 0.3), 0, 1)
					if not me.brace and s > 0.24 then
						me.brace = true
						EssenceFx.brace(ctx, span - 0.085 - 0.24, alive)
					end
					v.lit = 1 - 0.68 * u
					v.fire = 1 - 0.6 * u
					v.dolly = 0.03 + 0.12 * u * u
					v.jitter = 0.003 * u
					v.power = 0.62 + 0.14 * math.sin(clock * (5 + 9 * u))
					v.spin = 1.6 + 2.6 * u
					v.size = 1 - 0.05 * u
					v.halo, v.haloL, v.haloSpin = 0.78 + 0.22 * u, 0.5 + 0.12 * math.sin(clock * (5 + 9 * u)), 2 + 6 * u
					v.float, v.whirl, v.holy, v.grace = 0.3 + 0.7 * u, 0.14 * u, 0.5 + 0.5 * u, u
				else
					v.dolly += (0.015 * hit + 0.01 - v.dolly) * math.min(1, dt * 5)
					v.power = math.max(0.16 * hit, v.power - dt * 0.7)
					v.white = math.max(0, v.white - dt * 4)
					v.spin = 1 + 0.35 * hit + 2 * v.power
				end
				if t >= nxt[1] then
					hit += 1
					local dir = nxt[2].Unit
					local k = if final then 1.15 else 0.82 + 0.09 * hit
					local spot = at + dir * ORB_R * v.size
					seeds[hit].at(spot, 1)
					seeds[hit].gone()
					v.power = if final then 1.2 else 0.5 + 0.1 * hit
					v.white = if final then 1 else 0.2 + 0.06 * hit
					-- 꽂힐 때마다 후광이 더 열리고, 바닥 문양이 한 겹씩 켜지고, 돌이 들썩이고, 촛불이 정수 색으로 물들어 간다
					v.sigil = math.min(3, hit * 3 / (n - 1))
					v.sigilL = if final then 1 else 0.3 + 0.06 * hit
					v.halo = if final then 1 else 0.34 + 0.44 * hit / (n - 1)
					v.haloL = if final then 1 else 0.42 + 0.1 * hit
					v.haloSpin = 1 + 0.7 * hit
					v.float = if final then 1 else 0.3 * hit / (n - 1)
					v.holy = if final then 1 else 0.5 * hit / (n - 1)
					v.surge = if final then 1.6 else 0.8
					v.shake += if final then 0.42 else 0.1 * k
					push.v -= dir * (if final then 5.4 else 3.6 * k)
					push.sv -= (if final then 3.4 else 1.7 * k)
					kick(if final then 1.9 else 0.72 * k, if dir.X > 0 then 1 else -1)
					EssenceFx.strike(ctx, spot, dir, { i = hit, k = k, last = final, big = big })
					me.hold = if final then 0.1 else 0.03
					if final then
						v.lit, v.fire = 1.3, 1.2
					end
				end
			end
			if stage == "hit" and hit == n and t > last + 0.1 then
				stage = "hush"
				EssenceFx.hush(ctx, T - t, alive)
			end
			if stage == "hush" then
				local u = math.clamp((t - last - 0.1) / (T - last - 0.1), 0, 1)
				local e = math.min(1, u * 3.2)
				v.lit = 1.25 + (0.12 - 1.25) * e
				v.fire = 1.4 + (0.12 - 1.4) * e
				v.power = 1
				v.white = 0.95 - 0.4 * e + 0.3 * u + 0.1 * math.sin(u * math.pi * (if big then 6 else 4))
				v.size = 1 - 0.1 * u
				v.spin = 4 + 5 * u
				v.dolly = 0.1 + 0.09 * u
				v.jitter = 0.006 * u
				-- 후광이 오므라들고 바닥은 안쪽 한 겹만 남고 돌은 허공에 멎는다
				v.halo, v.haloL, v.haloSpin = 1 - 0.3 * u, 0.3 + 0.6 * (1 - e), 9 * (1 - u) ^ 2
				v.sigil, v.holy, v.grace, v.float, v.whirl = 3 - 1.8 * e, 1 - 0.55 * e, 1 - e, 1, 0
				if t >= T then
					stage = "result"
					v.jitter = 0
					res.begin(ctx, v, info)
				end
			end
			if stage == "result" then
				local s = t - T
				res.step(ctx, v, s, info)
				if info.drive then
					info.drive(s, clock)
				end
				if s >= info.tail or me.over then
					local gone = kind == "destroyed"
					v = fresh()
					v.hide = gone
					finish()
				end
			end
		end
		play = me
		ContextActionService:BindActionAtPriority("EssenceSkip", function(_, state)
			if state == Enum.UserInputState.Begin then
				self.skip()
			end
			return Enum.ContextActionResult.Sink
		end, false, 3000, Enum.KeyCode.Space, Enum.UserInputType.MouseButton1, Enum.UserInputType.Touch, Enum.KeyCode.ButtonA)
	end

	-- 한 번 누르면 바로 결과, 결과 중에 또 누르면 끝(대장간과 같음)
	function self.skip()
		local p = play
		if not p or p.t < 0.15 then
			return
		end
		if p.t < p.T - 0.05 then
			p.jump = true
			p.hold = 0
		elseif p.t > p.T + 0.35 then
			p.over = true
		end
	end

	function self.busy(): boolean
		return play ~= nil
	end

	function self.close()
		RunService:UnbindFromRenderStep("EssenceStageCam")
		ContextActionService:UnbindAction("EssenceSkip")
		if play and play.info.cleanup then
			play.info.cleanup()
		end
		if ctx.spare then
			ctx.spare.drop()
			ctx.spare = nil
		end
		play = nil
		ScreenFx.hold = false
		dof:Destroy()
		cc:Destroy()
		Lighting.Ambient, Lighting.OutdoorAmbient = sky.a, sky.o
		for _, e in grades do
			e.Enabled = true
		end
		room:Destroy()
		cam.FieldOfView = saved.fov
		cam.CameraType = Enum.CameraType.Custom
	end
	return self
end

return EssenceStage
