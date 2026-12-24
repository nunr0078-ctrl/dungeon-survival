-- 정수 흡수(12-24 사용자 「새로 바꾸자, 스며드는 느낌 슈루룩」) — 구슬이 빛 실로 풀려 몸을 휘감고 가슴으로 빨려 든다
--   0.00 구슬이 머리 위에 떠서 숨을 들이쉼 · 바닥 문양이 돌며 오므라들기 시작
--   0.28 구슬이 겉에서부터 빛 실로 풀림 — 실은 몸을 감아 내려가 발밑을 돌고, 점점 빨라지며 가슴으로(배수구처럼 한쪽으로만 돎)
--   0.55 둘레의 빛가루도 같이 끌려옴. 실이 하나 스밀 때마다 몸이 정수 색으로 조금씩 더 물듦
--   1.55 마지막 실이 스미는 순간: 가슴에 짧은 반짝 + 물든 빛이 몸속으로 가라앉음(터지는 것 없음 — 빛의 방향은 끝까지 안쪽)
--   몸을 따라가야 하므로 자리는 매 프레임 몸에서 읽는다. 남의 것은 겹을 줄이고, 멀면 안 보임
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VfxAssets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local Kit = require(script.Parent.VfxKit)
local St = require(script.Parent.VfxStreak)
local Detail = require(script.Parent.VfxDetail)
local Sfx = require(script.Parent.Sfx)
local EssenceOrb = require(script.Parent.EssenceOrb)
require(script.Parent.EssenceHalo) -- 신전 문양 그림을 그림 표에 올려 둠

local Soak = {}
local V3 = Vector3.new
local UP = V3(0, 1, 0)
local PALE = { hot = Color3.fromRGB(255, 248, 236), main = Color3.fromRGB(255, 224, 180), deep = Color3.fromRGB(222, 170, 110) } -- 사이사이 섞이는 흰금 실
local rng = Random.new()
local TAU = math.pi * 2

local DUR = 1.55 -- 마지막 실이 스미는 때
local ORB_UP = 3.3 -- 구슬이 뜨는 높이(몸 가운데에서)

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- 실 하나의 길(e 0→1): 구슬 → 넓게 감아 내려가 발밑 → 좁아지며 가슴
local function path(e: number, a0: number, turns: number, wide: number): Vector3
	local r = wide * math.sin(math.pi * (0.05 + 0.95 * e)) ^ 0.75
	local y = if e < 0.6 then ORB_UP + (-2 - ORB_UP) * smooth(e / 0.6) else -2 + 2.5 * smooth((e - 0.6) / 0.4)
	local a = a0 + turns * TAU * (0.45 * e + 0.55 * e * e)
	return V3(math.cos(a) * r, y, math.sin(a) * r)
end

-- 빛 실: 번짐 · 띠 · 심지 세 겹이 한 자리를 따라감(어둡게 깔고 심지만 밝게 — VFX_GUIDE 2-2)
local function thread(root: BasePart, Q, i: number, n: number, spin: number, life: number, bright: number, onArrive: () -> ())
	local h = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = CFrame.new(root.Position + V3(0, ORB_UP, 0)) })
	for q, d in { { 0.5, 0.74, Q.main, 1.1 }, { 0.17, 0.35, Q.main, 1.6 }, { 0.05, 0, Q.main:Lerp(Q.hot, 0.55), 2.2 } } do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = V3(0, d[1], 0), V3(0, -d[1], 0)
		a0.Parent, a1.Parent = h, h
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1, tr.Lifetime, tr.MinLength, tr.FaceCamera = a0, a1, 0.46, 0.02, true
		tr.Color = ColorSequence.new(Kit.tone(d[3]), Kit.tone(Q.deep:Lerp(d[3], 0.5)))
		tr.Transparency = Kit.seq({ { 0, d[2] }, { 0.6, d[2] + (1 - d[2]) * 0.4 }, { 1, 1 } })
		tr.WidthScale = Kit.seq({ { 0, 0.05 }, { 0.14, 1 }, { 1, 0 } }) -- 양 끝이 가늘게
		tr.Texture = if q <= 2 then VfxAssets.tex.glow.id else ""
		tr.TextureMode = Enum.TextureMode.Stretch
		tr.LightEmission, tr.LightInfluence, tr.Brightness = 0.3, 0, d[4] * bright
		tr.Parent = h
	end
	local em = {}
	for q, d in { { "svd_glow", 20, 0.12, 0.6, 0 }, { "svd_dot", 60, 0.7, 0.1, 0.9 } } do
		local e = Instance.new("ParticleEmitter")
		e.Texture = VfxAssets.tex[d[1]].id
		e.Rate, e.Lifetime, e.Speed = d[2], NumberRange.new(d[3] * 0.6, d[3]), NumberRange.new(d[5] * 0.2, d[5])
		e.SpreadAngle, e.Drag = Vector2.new(180, 180), 0.8
		e.Size = Kit.seq(if q == 1 then { d[4], d[4] * 0.5 } else { d[4], d[4] * 0.8, 0 })
		e.Color = ColorSequence.new(if q == 1 then Q.main else Q.hot, Q.main)
		e.LightEmission, e.LightInfluence, e.Brightness = 0.3, 0, if q == 1 then 1 else 2.2
		e.Transparency = Kit.seq(if q == 1 then { 0.55, 1 } else { 0.1, 0.6, 0.1, 1 })
		e.Parent = h
		em[q] = e
	end
	local a0, turns, wide = i / n * TAU + rng:NextNumber(-0.2, 0.2), spin * rng:NextNumber(1.35, 1.75), rng:NextNumber(1.8, 2.4)
	Kit.run(life, function(u)
		if root.Parent then
			h.CFrame = CFrame.new(root.Position + path(0.35 * u + 0.65 * u * u, a0, turns, wide)) -- 갈수록 빨라짐(슈루룩)
		end
	end, function()
		for _, e in em do
			e.Enabled = false
		end
		if root.Parent then
			onArrive()
		end
		Kit.run(0.6, function() end, function()
			h:Destroy()
		end)
	end)
end

-- 팔다리 겉에 맺혔다가 살 속으로 가라앉는 빛가루
local function sinkInto(char: Model, P, dur: number, rate: number)
	local made = {}
	for _, p in char:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 1 then
			local vol = math.min(1, p.Size.Magnitude / 2)
			for q = 1, 2 do
				local e = Instance.new("ParticleEmitter")
				e.Texture = VfxAssets.tex[if q == 1 then "svd_dot" else "svd_glow"].id
				e.Shape, e.ShapeStyle, e.ShapeInOut = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleEmitterShapeInOut.Inward
				e.Rate, e.Lifetime, e.Speed = (if q == 1 then rate else rate * 0.4) * vol, NumberRange.new(0.25, 0.45), NumberRange.new(0.3, 0.9)
				e.Size = Kit.seq(if q == 1 then { 0.09, 0.05, 0 } else { 0.5, 0.2 })
				e.Color = ColorSequence.new(P.hot, P.main)
				e.LightEmission, e.LightInfluence, e.Brightness, e.LockedToPart, e.ZOffset = 0.3, 0, if q == 1 then 2.6 else 0.9, true, 0.35
				e.Transparency = Kit.seq(if q == 1 then { 0.2, 0, 1 } else { 1, 0.6, 1 })
				e.Parent = p
				table.insert(made, e)
			end
		end
	end
	task.delay(dur, function()
		for _, e in made do
			e.Enabled = false
		end
		task.delay(0.6, function()
			for _, e in made do
				e:Destroy()
			end
		end)
	end)
end

function Soak.play(root: BasePart, color: Color3, rainbow: boolean?)
	local char = root.Parent
	local cam = Workspace.CurrentCamera
	if not char or not char:IsA("Model") or not cam then
		return
	end
	local mine = char == game:GetService("Players").LocalPlayer.Character
	local far = (cam.CFrame.Position - root.Position).Magnitude
	if far > 140 then
		return
	end
	local full = mine or far < 45
	local P = EssenceOrb.palette(color, rainbow)
	local n = if full then 9 else 4
	local spin = if rng:NextNumber() < 0.5 then 1 else -1
	local c = root.Position
	local ground = Kit.ground(c + V3(0, 1, 0), 9)

	-- 소리: 맑게 떠오름 → 빨려 드는 바람이 마지막 실에 맞춰 끝남 → 낮은 두근과 작은 종
	Sfx.layer("shimmer", c, { vol = 0.55, pitch = 1.25, mine = mine })
	Kit.after(0.2, function()
		Sfx.layer("backSuck", c, { lead = DUR - 0.2, vol = 0.9, mine = mine })
		Sfx.layer("dash", c, { vol = 0.4, pitch = 1.4, gap = 0.01, mine = mine })
	end)

	-- 구슬: 떠올라 한 번 부풀었다가, 실이 풀려 나가는 만큼 작아짐
	local f = Instance.new("Folder")
	f.Name = "EssenceSoak"
	f.Parent = Workspace
	local orb = EssenceOrb.new(f, color, rainbow)
	Kit.run(1.1, function(u, t)
		if not root.Parent then
			return
		end
		local open = 1 - (1 - math.clamp((t - 0.1) / 0.2, 0, 1)) ^ 3 -- 첫 0.1초는 겉그림이 아직 안 입혀져 비쳐 보임 → 점으로 둠
		local left = 1 - smooth((t - 0.3) / 0.76)
		orb.step(CFrame.new(root.Position + V3(0, ORB_UP - 0.5 * (1 - open) + 0.06 * math.sin(t * 9), 0)), math.max(0.02, 0.8 * open * (1 + 0.12 * math.exp(-((t - 0.24) / 0.07) ^ 2)) * left), { power = 0.4 + 0.9 * u, white = 0.35 * u, spin = spin * (1.5 + 12 * u * u) }, 1 / 60)
	end, function()
		f:Destroy()
	end)

	-- 몸이 물듦: 실이 스밀 때마다 한 단계씩, 끝나면 천천히 몸속으로 가라앉음
	local hl = Instance.new("Highlight")
	hl.FillColor, hl.OutlineColor, hl.FillTransparency, hl.OutlineTransparency, hl.DepthMode = P.main, P.hot, 1, 1, Enum.HighlightDepthMode.Occluded
	hl.Adornee, hl.Parent = char, char
	local want, level, done = 0, 0, false
	local last = 0
	Kit.run(DUR + 0.9, function(_, t)
		local dt = t - last
		last = t
		if done then
			want *= math.exp(-3.6 * dt)
		end
		level += (want - level) * (1 - math.exp(-14 * dt))
		hl.FillTransparency = 1 - 0.42 * level
		hl.OutlineTransparency = 1 - 0.6 * level
	end, function()
		hl:Destroy()
	end)

	-- 실: 0.28초부터 차례로 풀려 1.55초에 마지막 것이 스밈
	local first, life = 0.28, 0.86
	local gap = (DUR - first - life) / (n - 1)
	for i = 1, n do
		Kit.after(first + gap * (i - 1), function()
			if not root.Parent then
				return
			end
			local Q = if i % 4 == 0 then PALE else P
			if rainbow then -- 수호자: 실마다 다른 빛깔
				local h = i / n
				Q = { hot = Color3.fromHSV(h, 0.35, 1), main = Color3.fromHSV(h, 0.8, 1), deep = Color3.fromHSV(h, 0.95, 0.6) }
			end
			thread(root, Q, i * 4, n, spin, life, if i % 4 == 0 then 0.8 else 1, function()
				want = math.max(want, i / n)
				local at = root.Position + V3(0, 0.5, 0)
				Kit.emit(at, { tex = "svd_glow", n = 1, life = 0.2, size = { 0.7, 2.1, 0.5 }, color = P.main, le = 0.3, bright = 1.5, transp = { 0.35, 0.5, 1 }, z = 1.4 })
			end)
		end)
	end

	-- 바닥: 신전 문양이 돌면서 발밑으로 오므라듦(두 장, 서로 반대로)
	if ground then
		local g = ground + V3(0, 0.08, 0)
		Kit.floor("ess_halo_b", g, 8.5, P.main, { life = DUR, from = 1, grow = 0.12, fadeIn = 0.3, fadeOut = 0.12, bright = 1.6, t0 = 0.25, spin = 120 * spin, z = 3, canvas = 1024 })
		if full then
			Kit.floor("ess_halo_a", g, 11, P.main, { life = DUR * 0.92, from = 1, grow = 0.16, fadeIn = 0.35, fadeOut = 0.12, bright = 1.2, t0 = 0.45, spin = -90 * spin, z = 2, canvas = 1024 })
			for q = 0, 1 do
				Kit.after(0.3 + 0.36 * q, function()
					Kit.floor("ig_ring", g, 9, P.main, { life = 0.46, from = 1, grow = 0.08, fadeIn = 0.16, bright = 1.3, t0 = 0.4, z = 4 })
				end)
			end
		end
	end
	-- 둘레의 빛가루가 휘어 끌려옴
	Kit.after(0.3, function()
		St.stream(if full then 40 else 14, 0.9, function()
			local a = rng:NextNumber(0, TAU)
			local r = rng:NextNumber(2.8, 4.4)
			local out = V3(math.cos(a), 0, math.sin(a))
			local side = V3(-out.Z, 0, out.X) * spin
			local p = root.Position + out * r + V3(0, rng:NextNumber(-2, 2.6), 0)
			return p, (root.Position - p) * 2.1 + side * rng:NextNumber(3, 5)
		end, { P = P, w = 0.055, glow = 0.8, lenT = 0.09, minLen = 0.3, maxLen = 1.1, life = { 0.34, 0.46 }, dots = 10 })
	end)
	Kit.after(0.8, function()
		if root.Parent then
			sinkInto(char, P, DUR - 0.8 + 0.25, if full then 26 else 10)
		end
	end)

	-- 다 스민 순간: 가슴에 짧은 반짝 하나. 밖으로 터지는 것은 없음
	Kit.after(DUR, function()
		want, done = 1, true
		if not root.Parent then
			return
		end
		local at = root.Position + V3(0, 0.5, 0)
		Sfx.layer("heart", at, { vol = 0.8, mine = mine })
		Sfx.layer("handBell", at, { vol = 0.4, pitch = 1.5, mine = mine })
		Detail.pin(at, P, 1.5, { life = 0.08 })
		Kit.emit(at, { tex = "svd_glint_a", n = 1, life = 0.34, size = { 0, 2.4, 0.8, 0 }, color = P.hot, le = 0.4, bright = 2.4, rot = { 0, 0 }, rotSpeed = { 50, 50 }, z = 2.4 })
		Kit.board("ig_ring", at, 3.4, P.main, { life = 0.3, from = 1, grow = 0.15, fadeIn = 0.06, bright = 1.8, t0 = 0.2 })
		Kit.flash(at, P.main, 9, 0.16, 1.2)
		if full then
			Kit.emit(root.Position + UP * 0.4, { tex = "svd_glint_b", n = 9, box = V3(2.6, 4.4, 2.6), delay = 0.1, life = { 0.5, 0.9 }, size = { 0, 0.34, 0.1, 0 }, color = { P.hot, P.main }, le = 0.4, bright = 2.6, speed = { 0.1, 0.5 }, spread = 180, acc = V3(0, -0.8, 0), rot = { 0, 90 }, z = 0.8 })
		end
	end)
end

return Soak
