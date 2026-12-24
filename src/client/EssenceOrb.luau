-- 정수 구슬(12-24 사용자 「정수 모양도 이쁘게 만들어 보고」): 유리 구슬 속에 색 성운이 돌고, 빛의 결이 감겨 오른다. 색은 그 정수의 색
--   모형 ReplicatedStorage.VFX.Essence — 블렌더로 깎음(원본 DungeonAssets\props\essence_orb.blend · 에셋 137615057271929 · 84781973243906), 그림은 tools/essence_textures.c · essence_band.c(결)
--   겹(안 → 밖): 성운 알맹이(스스로 빛나는 그림) · 앞쪽 빛줄기 막 · 겉을 감는 비단 같은 결 두 벌(서로 반대로 돎) · 짙은 테 · 밝은 테 · 하얗게 타는 겹 + 뒤의 번짐·반짝이
--   알맹이와 막이 서로 다른 빠르기로 돌아서 깊이가 보인다. 네온 재질은 단색으로 납작해져 안 씀(SurfaceAppearance 의 Emissive 로 빛냄)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local VfxAssets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local Kit = require(script.Parent.VfxKit)

local Orb = {}
local V3 = Vector3.new
local WHITE = Color3.new(1, 1, 1)
local rgb = Color3.fromRGB

local function lib(): Instance
	return ReplicatedStorage:WaitForChild("VFX"):WaitForChild("Essence")
end

-- 미리 그려 두기: 재질 그림은 받아 놓아도 처음 화면에 나올 때 몇 초 걸려 그동안 단색 공으로 보인다(12-24)
--   → 신전 가까이 오면 점만 한 조각을 화면 아래쪽에 잠깐 띄워 둔다. 그 뒤엔 창을 열자마자 제대로 보임
local warmed: number? = nil
function Orb.warm()
	if warmed then
		return
	end
	warmed = os.clock()
	local L = lib() :: any
	local bits = {}
	local function dot(src: BasePart, skin: string?)
		local p = src:Clone()
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Size = src.Size * (0.012 / math.max(src.Size.X, src.Size.Y, src.Size.Z))
		if skin then
			L[skin]:Clone().Parent = p
		end
		p.Parent = Workspace.CurrentCamera
		table.insert(bits, p)
	end
	for _, s in { "core_skin", "fil_skin", "band_skin", "rib_skin" } do
		dot(L.shell, s)
	end
	dot(L.lotus, "rib_skin")
	for _, p in L.Props:GetChildren() do
		dot(p)
	end
	local conn = RunService.RenderStepped:Connect(function()
		local cf = Workspace.CurrentCamera.CFrame
		for i, p in bits do
			p.CFrame = cf * CFrame.new(-0.3 + 0.06 * i, -0.42, -2)
		end
	end)
	task.delay(8, function()
		conn:Disconnect()
		for _, p in bits do
			p:Destroy()
		end
	end)
end
-- 미리 그리기를 시작한 지 몇 초(창을 열 때 가림막을 언제 걷을지)
function Orb.warmth(): number
	return if warmed then os.clock() - warmed else 0
end

-- 정수 색 → 이펙트 색 묶음(VfxLayers.PAL 과 같은 칸)
function Orb.palette(c: Color3, rainbow: boolean?): any
	if rainbow then -- 수호자: 보랏빛 흰빛을 바탕으로(구슬 자체는 색이 흐름)
		return { hot = rgb(255, 236, 255), main = rgb(206, 140, 255), deep = rgb(92, 84, 214), dark = rgb(26, 20, 44), dust = rgb(190, 176, 206), rock = rgb(104, 92, 126) }
	end
	local h, s, v = c:ToHSV()
	local main = if v < 0.4 then Color3.fromHSV(h, 0.3, 0.6) else Color3.fromHSV(h, math.min(1, s * 1.2), math.max(v, 0.8)) -- 검은 정수는 잿빛 보라로(까맣면 안 보임)
	local _, ms, mv = main:ToHSV()
	return {
		hot = main:Lerp(WHITE, if v < 0.4 then 0.45 else 0.58), main = main, deep = Color3.fromHSV(h, math.min(1, ms * 1.2), mv * 0.5), dark = Color3.fromHSV(h, ms * 0.7, 0.13),
		dust = main:Lerp(rgb(186, 182, 186), 0.62), rock = main:Lerp(rgb(92, 88, 94), 0.65),
	}
end

-- parent 아래에 구슬 하나. 매 프레임 step(자리, 반지름, 상태, dt)
--   상태 s: power 기운(0~1.5) · white 하얗게 · grey 식음 · spin 도는 빠르기 · hide 없음 · open 겉이 갈라짐(알맹이·막·테를 숨김 — 조각이 대신 보임)
function Orb.new(parent: Instance, color: Color3, rainbow: boolean?): any
	local L = lib() :: any
	local P = Orb.palette(color, rainbow)
	local dim = select(3, color:ToHSV()) < 0.4
	local self: any = { P = P, spin = CFrame.new(), parts = {} }
	local list: { any } = {}
	local function add(name: string, k: number, skin: string?, mat: Enum.Material, o: any)
		local src = L[name]
		local p = src:Clone()
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = mat
		local sa = nil
		if skin then
			sa = L[skin]:Clone()
			sa.Parent = p
		end
		p.Parent = parent
		o.p, o.sa, o.size, o.off, o.k = p, sa, src.Size, src:GetAttribute("Off"), k
		table.insert(list, o)
		return o
	end
	local SP, FF, NEON = Enum.Material.SmoothPlastic, Enum.Material.ForceField, Enum.Material.Neon
	local core = add("core", 0.95, "core_skin", SP, { shell = true })
	local veil = add("shell", 0.97, "fil_skin", SP, { shell = true })
	local ribA = add("shell", 0.985, "band_skin", SP, { shell = true }) -- 띠 모형(swirl_a·b)은 옆에서 보면 점선처럼 깨져서 구 겉 그림으로
	local ribB = add("shell", 0.995, "band_skin", SP, { shell = true })
	local rimIn = add("shell", 1.005, nil, FF, { shell = true })
	local rimOut = add("shell", 1.035, nil, FF, { shell = true })
	local burn = add("shell", 1.015, nil, NEON, { shell = true })
	self.core = core

	-- 뒤 번짐 · 왼쪽 위 유리 반짝임 · 겉에서 피는 빛가루
	local host = core.p
	local em = {}
	local function emit(tex: string, props)
		local a = VfxAssets.tex[tex]
		local e = Instance.new("ParticleEmitter")
		e.Texture = a.id
		if a.grid then
			e.FlipbookLayout = (Enum.ParticleFlipbookLayout :: any)["Grid" .. a.grid .. "x" .. a.grid]
			e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		end
		e.LightInfluence, e.LockedToPart = 0, true
		for k, v in props do
			(e :: any)[k] = v
		end
		return e
	end
	local mid = Instance.new("Attachment")
	mid.Parent = host
	local tip = Instance.new("Attachment")
	tip.Parent = host
	em.halo = emit("svd_glow", { Rate = 9, Lifetime = NumberRange.new(0.5), Speed = NumberRange.new(0), ZOffset = -2.2, LightEmission = 0.5, Transparency = Kit.seq({ 1, 0.78, 1 }), Brightness = 1.4 })
	em.halo.Parent = mid
	em.inner = emit("svd_glow", { Rate = 14, Lifetime = NumberRange.new(0.5), Speed = NumberRange.new(0), ZOffset = 1.2, LightEmission = 1, Transparency = Kit.seq({ 1, 0.7, 1 }), Brightness = 1.5 }) -- 속에서 배어 나오는 빛
	em.inner.Parent = mid
	em.glint = emit("svd_glow", { Rate = 12, Lifetime = NumberRange.new(0.4), Speed = NumberRange.new(0), ZOffset = 1.6, LightEmission = 0.6, Transparency = Kit.seq({ 1, 0.7, 1 }), Brightness = 1.2 })
	em.glint.Parent = tip
	em.star = emit("svd_glint_a", { Rate = 0.7, Lifetime = NumberRange.new(0.35), Speed = NumberRange.new(0), ZOffset = 2, LightEmission = 0.5, Transparency = Kit.seq({ 0.1, 0, 1 }), Brightness = 2.4, Rotation = NumberRange.new(0, 90) })
	em.star.Parent = tip
	em.dust = emit("svd_dot", {
		Rate = 11, Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(0.15, 0.6), SpreadAngle = Vector2.new(180, 180), Acceleration = V3(0, 0.55, 0), Drag = 0.6, LockedToPart = false,
		LightEmission = 0.6, Brightness = 3, Transparency = Kit.seq({ 1, 0.15, 0.6, 0.1, 1 }),
	})
	em.dust.Parent = host
	self.em = em

	local clock, a, b, c = 0, 0, 0, 0
	local lastR = -1
	function self.step(at: CFrame, R: number, s: any, dt: number)
		clock += dt
		local sp = s.spin or 1
		a += dt * 0.42 * sp
		b -= dt * 0.75 * sp
		c += dt * 1.5 * sp
		local wob = CFrame.Angles(math.sin(clock * 0.4) * 0.12, 0, 0.22 + math.cos(clock * 0.33) * 0.1)
		self.spin = wob * CFrame.Angles(0, a, 0)
		core.rot, veil.rot = self.spin, wob * CFrame.Angles(0.35, b * 0.6 + 2, 0.2)
		ribA.rot, ribB.rot = CFrame.Angles(0.1, c * 0.8, 0.16), CFrame.Angles(-0.5, 2.2 - c * 0.45, -0.45)
		rimIn.rot, rimOut.rot, burn.rot = CFrame.new(), CFrame.new(), CFrame.new()
		local w, g, pw = math.clamp(s.white or 0, 0, 1), math.clamp(s.grey or 0, 0, 1), s.power or 0
		local main, hot, deep = P.main, P.hot, P.deep
		local colA, colB = main:Lerp(hot, 0.8), hot -- 결 두 벌
		if rainbow then
			local h = clock * 0.09 -- 겹마다 다른 색이라 한꺼번에 여러 빛깔이 보인다(테만은 바탕과 비슷한 색 — 반대색이면 앞을 덮어 회색이 됨)
			main, hot, deep = Color3.fromHSV(h % 1, 0.9, 1), Color3.fromHSV((h + 0.16) % 1, 0.55, 1), Color3.fromHSV((h - 0.07) % 1, 0.9, 0.9)
			colA, colB = Color3.fromHSV((h + 0.33) % 1, 0.8, 1), Color3.fromHSV((h + 0.66) % 1, 0.72, 1)
		end
		local ash = rgb(120, 116, 118)
		local breath = 1 + 0.12 * math.sin(clock * 1.7)
		local live = 1 - 0.86 * g
		local cm, ch = main:Lerp(ash, g * 0.85), hot:Lerp(ash, g * 0.8)
		colA, colB = colA:Lerp(ash, g * 0.8), colB:Lerp(ash, g * 0.8)
		self.now = cm -- 무대가 이 색으로 방을 비춤
		core.sa.Color, core.sa.EmissiveTint = cm:Lerp(WHITE, 0.3 * live), cm:Lerp(hot, math.min(1, pw * 0.25 + w * 0.8))
		core.sa.EmissiveStrength = (if dim then 3.4 elseif rainbow then 12 else 7) * breath * live * (1 + 0.5 * pw) + 7 * w
		veil.sa.Color, veil.sa.EmissiveTint, veil.sa.EmissiveStrength = ch, ch, (1.5 + 0.9 * pw) * live + 2 * w
		ribA.sa.Color, ribA.sa.EmissiveTint, ribA.sa.EmissiveStrength = colA, colA, (4 + 1.6 * pw) * live + 3 * w
		ribB.sa.Color, ribB.sa.EmissiveTint, ribB.sa.EmissiveStrength = colB, colB, (3 + 1.4 * pw) * live + 3 * w
		rimIn.p.Color = deep:Lerp(cm, 0.35 * pw)
		rimOut.p.Color = cm:Lerp(ch, math.clamp(0.25 * pw + w, 0, 1))
		burn.p.Color = Kit.tone(main:Lerp(hot, 0.35 + 0.4 * w))
		local gone, open = s.hide, s.open
		for _, e in list do
			local out = gone or (open and e.shell)
			local tr = if out then 1 else 0
			if not out then
				if e == rimOut then
					tr = 0.62 - 0.5 * math.min(1, pw * 0.7 + w)
				elseif e == rimIn then
					tr = 0.4
				elseif e == burn then
					tr = 1 - 0.62 * w
				elseif e == veil then
					tr = 0.25
				elseif e == ribA or e == ribB then
					tr = 0.55 * g + (if e == ribB then 0.35 else 0)
				end
			end
			e.p.Transparency = tr
			if e.sa then -- 재질 그림은 투명도를 안 따라가는 겹이 있어 아예 멀리 치움
				e.p.LocalTransparencyModifier = tr
			end
			if R ~= lastR then
				e.p.Size = e.size * (e.k * R)
			end
			e.p.CFrame = if out and e ~= core then CFrame.new(at.Position - V3(0, 60, 0)) else at * e.rot * CFrame.new(e.off * (e.k * R))
		end
		lastR = R
		mid.Position = Vector3.zero
		tip.WorldPosition = at.Position + V3(0.40, 0.50, -0.70) * R -- 화면 왼쪽 위(월드 +X = 화면 왼쪽)
		local show = not gone
		em.halo.Enabled, em.dust.Enabled, em.inner.Enabled = show, show, show and not open
		em.glint.Enabled, em.star.Enabled = show and not open and g < 0.6, show and not open and g < 0.6
		em.halo.Size = Kit.seq(R * (3.6 + 0.9 * pw + 1.1 * w))
		em.inner.Size = Kit.seq(R * (2.7 + 0.5 * pw))
		em.inner.Color = ColorSequence.new(cm:Lerp(ch, 0.4 * math.min(1, pw) + 0.3 * w))
		em.inner.Brightness = (if dim then 0.9 elseif rainbow then 2.1 else 1.4) * live * breath * (1 + 0.22 * pw + 0.35 * w)
		em.halo.Color, em.dust.Color = ColorSequence.new(cm), ColorSequence.new(ch, cm)
		em.halo.Brightness = (1.2 + 0.5 * pw + 0.6 * w) * live
		em.glint.Size, em.star.Size = Kit.seq(R * 0.32), Kit.seq({ 0, R * 0.8, 0 })
		em.glint.Color, em.star.Color = ColorSequence.new(hot:Lerp(WHITE, 0.6)), ColorSequence.new(hot:Lerp(WHITE, 0.5))
		em.dust.Size = Kit.seq({ 0.03, 0.055, 0.02 })
		em.dust.Rate = 9 + 26 * pw
		local ts = s.time or 1
		for _, e in em do
			e.TimeScale = ts
		end
	end

	-- 겉을 쪼갠 조각들의 제자리(ForgeFx.kit.chunks 가 받는 모양). 겉그림이 구슬과 이어지게 지금 돌아간 만큼 같이 돌린다
	function self.pieces(at: Vector3, R: number): { any }
		local out = {}
		local skin = core.sa:Clone()
		skin.EmissiveStrength *= 0.8
		local base = CFrame.new(at) * self.spin
		for _, bit in L.Bits:GetChildren() do
			table.insert(out, { src = bit, size = bit.Size * (R * 0.96), cf = base * CFrame.new((bit:GetAttribute("Off") :: Vector3) * (R * 0.96)), tex = "", mat = SP, col = P.main, wide = true, skin = skin })
		end
		return out
	end

	function self.destroy()
		for _, e in list do
			e.p:Destroy()
		end
	end
	return self
end

---------------------------------------------------------------- 창에 쓰는 작은 그림(같은 구슬을 앞에서 그린 두 장: 색 입는 몸 + 흰 결)
local BODY, SHINE = "rbxassetid://94270912652074", "rbxassetid://124675245797626"
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(255, 138, 122)), ColorSequenceKeypoint.new(0.25, rgb(255, 211, 110)), ColorSequenceKeypoint.new(0.5, rgb(123, 224, 160)),
	ColorSequenceKeypoint.new(0.75, rgb(122, 176, 255)), ColorSequenceKeypoint.new(1, rgb(196, 155, 255)),
})
function Orb.icon(parent: Instance, color: Color3, rainbow: boolean?, size: number, at: UDim2, z: number?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint, f.Position, f.Size, f.BackgroundTransparency, f.ZIndex = Vector2.new(0.5, 0.5), at, UDim2.fromOffset(size, size), 1, z or 3
	for i, id in { BODY, SHINE } do
		local g = Instance.new("ImageLabel")
		g.Size, g.BackgroundTransparency, g.Image, g.ZIndex = UDim2.fromScale(1, 1), 1, id, (z or 3) + i - 1
		if i == 1 then
			g.ImageColor3 = if rainbow then WHITE else Orb.palette(color).main
			if rainbow then
				local gr = Instance.new("UIGradient")
				gr.Color, gr.Rotation, gr.Parent = RAINBOW, -45, g
			end
		end
		g.Parent = f
	end
	f.Parent = parent
	return f
end

return Orb
