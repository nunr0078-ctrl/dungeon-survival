-- 정수 흡수(12-24 사용자 「스며드는 느낌 슈루룩」 → 「은은하고 몸에 확 스며드는 느낌」 → 「이거랑 전 거랑 합쳐서 둘이 잘 섞어 봐」)
--   0.00 머리 위에 옅은 빛이 피고 그 속에서 구슬이 떠오름 · 바닥 문양 두 장이 서로 반대로 돌며 오므라들기 시작
--   0.36 슈루룩 — 구슬이 빛 실로 풀려 나감. 실은 몸을 휘감아 내려가 발밑을 돌고, 점점 빨라지며 머리·팔·다리·가슴으로 하나씩 스밈. 둘레의 빛가루도 끌려옴
--   0.66 실을 풀고 작아진 구슬이 몸을 감돌며 가슴으로 내려옴. 몸 둘레에 옅은 빛이 어려 오므라듦
--   1.50 확 — 마지막 실과 구슬이 함께 가슴으로. 빛이 가슴에서 팔다리 끝까지 번져 나갔다가 천천히 몸속으로 가라앉음
--   빛의 방향은 끝까지 안쪽(밖으로 터지는 것·번쩍·민무늬 고리 없음). 실은 심지를 살리되 희게 타지 않게
--   몸을 따라가야 하므로 자리는 매 프레임 몸에서 읽는다. 남의 것은 겹을 줄이고, 멀면 안 보임
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VfxAssets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local Kit = require(script.Parent.VfxKit)
local St = require(script.Parent.VfxStreak)
local Sfx = require(script.Parent.Sfx)
local EssenceOrb = require(script.Parent.EssenceOrb)
require(script.Parent.EssenceHalo) -- 신전 문양 그림을 그림 표에 올려 둠

local Soak = {}
local V3 = Vector3.new
local rng = Random.new()
local TAU = math.pi * 2

local SOAK = 1.5 -- 확 스며드는 때
local FALL = 0.66 -- 구슬이 내려오기 시작하는 때(그 전엔 머리 위에서 실을 풂)
local ORB_UP = 3.2 -- 구슬이 뜨는 높이(몸 가운데에서)
local CHEST = V3(0, 0.5, 0)
local LIMBS = { "LeftUpperLeg", "RightUpperArm", "Head", "RightUpperLeg", "LeftUpperArm", "UpperTorso" } -- 실이 스미는 곳(차례로)

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- 구슬의 길(e 0→1): 머리 위 → 몸을 감돌며 → 가슴 속
local function orbAt(e: number, a0: number, spin: number): Vector3
	local r = 1.75 * math.sin(math.pi * e) ^ 0.8
	local a = a0 + spin * TAU * 0.62 * e
	return V3(math.cos(a) * r, ORB_UP + (CHEST.Y - ORB_UP) * smooth(e), math.sin(a) * r)
end

-- 실의 길(e 0→1): 구슬 → 넓게 휘감아 내려가 발밑 → 좁아지며 스밀 곳(goal, 몸 가운데에서 잰 자리)
local function path(e: number, a0: number, turns: number, wide: number, goal: Vector3): Vector3
	local r = wide * math.sin(math.pi * (0.05 + 0.95 * e)) ^ 0.75
	local y = if e < 0.58 then ORB_UP + (-2.1 - ORB_UP) * smooth(e / 0.58) else -2.1 + (goal.Y + 2.1) * smooth((e - 0.58) / 0.42)
	local a = a0 + turns * TAU * (0.45 * e + 0.55 * e * e)
	return V3(math.cos(a) * r, y, math.sin(a) * r):Lerp(goal, smooth((e - 0.68) / 0.32))
end

-- 빛 실: 넓은 번짐 · 띠 · 심지 세 겹 + 지나간 자리에 남는 고운 빛가루
local function thread(root: BasePart, limb: BasePart, from: Vector3, Q, a0: number, spin: number, life: number, full: boolean, onArrive: () -> ())
	local h = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = CFrame.new(root.Position + from) })
	for q, d in { { 0.6, 0.74, Q.main, 1.05 }, { 0.22, 0.44, Q.main, 1.3 }, { 0.055, 0.34, Q.main:Lerp(Q.hot, 0.22), 1.5 } } do
		local a1, a2 = Instance.new("Attachment"), Instance.new("Attachment")
		a1.Position, a2.Position = V3(0, d[1], 0), V3(0, -d[1], 0)
		a1.Parent, a2.Parent = h, h
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1, tr.Lifetime, tr.MinLength, tr.FaceCamera = a1, a2, 0.42, 0.02, true
		tr.Color = ColorSequence.new(Kit.tone(d[3]), Kit.tone(Q.deep:Lerp(Q.main, 0.5)))
		tr.Transparency = Kit.seq({ { 0, d[2] }, { 0.55, d[2] + (1 - d[2]) * 0.38 }, { 1, 1 } })
		tr.WidthScale = Kit.seq({ { 0, 0.05 }, { 0.17, 1 }, { 1, 0 } }) -- 양 끝이 가늘게
		tr.Texture, tr.TextureMode = if q <= 2 then VfxAssets.tex.glow.id else "", Enum.TextureMode.Stretch
		tr.LightEmission, tr.LightInfluence, tr.Brightness = 0.2, 0, d[4]
		tr.Parent = h
	end
	local e = Instance.new("ParticleEmitter")
	e.Texture = VfxAssets.tex.svd_dot.id
	e.Rate, e.Lifetime, e.Speed = if full then 34 else 12, NumberRange.new(0.35, 0.6), NumberRange.new(0.1, 0.6)
	e.SpreadAngle, e.Drag = Vector2.new(180, 180), 0.8
	e.Size, e.Color = Kit.seq({ 0.09, 0.07, 0 }), ColorSequence.new(Q.main:Lerp(Q.hot, 0.5), Q.main)
	e.LightEmission, e.LightInfluence, e.Brightness = 0.25, 0, 1.6
	e.Transparency = Kit.seq({ 0.2, 0.55, 0.2, 1 })
	e.Parent = h
	local turns, wide = spin * rng:NextNumber(1.3, 1.65), rng:NextNumber(1.7, 2.25)
	Kit.run(life, function(u)
		if not root.Parent or not limb.Parent then
			return
		end
		local k = 0.36 * u + 0.64 * u * u -- 갈수록 빨라짐(슈루룩)
		local at = path(k, a0, turns, wide, limb.Position - root.Position)
		h.CFrame = CFrame.new(root.Position + from:Lerp(at, smooth(k / 0.12)))
	end, function()
		e.Enabled = false
		if root.Parent then
			onArrive()
		end
		Kit.run(0.6, function() end, function()
			h:Destroy()
		end)
	end)
end

-- 몸 겉에 어린 옅은 빛: 팔다리마다 겉에서 태어나 살 속으로 가라앉음. 반환: 세기 정하기(k 0~1), 끝내기
local function mist(char: Model, P, full: boolean): ((number) -> (), () -> ())
	local made = {}
	for _, p in char:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 1 then
			local vol = math.clamp(p.Size.Magnitude / 2, 0.4, 1)
			for q, d in { { "svd_glow", 20, 1.7, 0.4, 0.83, 1.1, 0.5 }, { "svd_dot", 26, 0.09, 0.03, 0.15, 2, 0.42 } } do
				if q == 1 or full then
					local e = Instance.new("ParticleEmitter")
					e.Texture = VfxAssets.tex[d[1]].id
					e.Shape, e.ShapeStyle, e.ShapeInOut = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleEmitterShapeInOut.Inward
					e.Lifetime, e.Speed = NumberRange.new(d[7] * 0.7, d[7]), NumberRange.new(0.2, 0.7)
					e.Size = Kit.seq({ d[3] * vol, d[4] * vol }) -- 넓게 어렸다가 몸으로 오므라듦
					e.Color = ColorSequence.new(if q == 1 then P.main else P.hot, P.main)
					e.LightEmission, e.LightInfluence, e.Brightness, e.LockedToPart, e.ZOffset, e.Rate = 0.25, 0, d[6], true, 0.3, 0
					e.Transparency = Kit.seq({ 1, d[5], 1 })
					e.Parent = p
					table.insert(made, { e = e, rate = d[2] * vol * (if full then 1 else 0.5) })
				end
			end
		end
	end
	return function(k: number)
		for _, m in made do
			m.e.Rate = m.rate * k
		end
	end, function()
		for _, m in made do
			m.e.Enabled = false
		end
		task.delay(0.7, function()
			for _, m in made do
				m.e:Destroy()
			end
		end)
	end
end

-- 몸과 갑옷의 겉을 따라 도는 빛 막: 가장자리만 빛나고 안은 비침(평평하게 칠한 듯 보이지 않게). 가슴에서 먼 곳일수록 늦게 켜져 번져 나감
--   반환: 매 프레임(s = 스민 뒤 초, hue = 수호자만: 가슴의 빛깔. 멀어질수록 다음 빛깔로 흐름), 지우기
local function skin(root: BasePart, char: Model, P): ((number, number?) -> (), () -> ())
	local list = {}
	local f = Instance.new("Folder")
	f.Name = "EssenceSkin"
	for _, p in char:GetDescendants() do
		if p:IsA("MeshPart") and p.Transparency < 0.9 and #list < 40 then
			local m = p:Clone()
			m:ClearAllChildren()
			m.Anchored, m.CanCollide, m.CanQuery, m.CanTouch, m.Massless, m.CastShadow = false, false, false, false, true, false
			m.Material, m.Color, m.TextureID, m.Transparency = Enum.Material.ForceField, Kit.tone(P.main), "", 0.988
			m.Size = p.Size * 1.03 + V3(0.05, 0.05, 0.05)
			m.CFrame = p.CFrame
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = p, m
			w.Parent = m
			m.Parent = f
			table.insert(list, { m = m, late = (p.Position - (root.Position + CHEST)).Magnitude * 0.075 })
		end
	end
	f.Parent = Workspace
	return function(s: number, hue: number?)
		for _, e in list do
			local q = s - e.late
			local k = if q <= 0 then 0 else (1 - math.exp(-18 * q)) * math.exp(-2.3 * math.max(0, q - 0.12))
			e.m.Transparency = 1 - math.max(0.55 * k, 0.012) -- 0 이면 그리지 않다가 켤 때 늦게 나타나므로 아주 옅게 깔아 둠
			if hue then
				e.m.Color = Kit.tone(Color3.fromHSV((hue + e.late * 1.6) % 1, 0.72, 1))
			end
		end
	end, function()
		f:Destroy()
	end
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
	local spin = if rng:NextNumber() < 0.5 then 1 else -1
	local c = root.Position
	-- 화면 앞쪽(카메라 쪽)을 지나 들어가게: 시작 각도를 카메라 옆으로
	local toCam = cam.CFrame.Position - c
	local a0 = math.atan2(toCam.Z, toCam.X) - spin * TAU * 0.31

	-- 소리: 맑게 떠오름 → 실이 풀리는 바람 → 빨려 드는 바람이 「확」에 맞춰 끝남 → 낮은 두근과 옅은 울림
	Sfx.layer("shimmer", c, { vol = 0.48, pitch = 1.2, mine = mine })
	Kit.after(0.15, function()
		Sfx.layer("backSuck", c, { lead = SOAK - 0.15, vol = 0.85, mine = mine })
	end)
	Kit.after(0.34, function() -- 실이 풀려 나가는 바람
		Sfx.layer("dash", c, { vol = 0.28, pitch = 1.35, gap = 0.01, mine = mine })
	end)

	-- 구슬
	local f = Instance.new("Folder")
	f.Name = "EssenceSoak"
	f.Parent = Workspace
	local orb = EssenceOrb.new(f, color, rainbow)
	local lamp = Instance.new("PointLight") -- 지나가며 몸을 은은히 비춤
	lamp.Range, lamp.Brightness, lamp.Shadows, lamp.Color = 7, 0, false, P.main
	local lampAt = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = CFrame.new(c + V3(0, ORB_UP, 0)) })
	lamp.Parent = lampAt
	local spot = V3(0, ORB_UP, 0)
	Kit.run(SOAK + 0.06, function(_, t)
		if not root.Parent then
			return
		end
		local open = smooth((t - 0.3) / 0.2) -- 처음엔 겉그림이 아직 안 입혀져 비쳐 보임 → 점으로 두고 빛이 먼저 핌
		local e = math.clamp((t - FALL) / (SOAK - FALL), 0, 1)
		e = 0.5 * e + 0.5 * e * e
		spot = orbAt(e, a0, spin) + V3(0, 0.05 * math.sin(t * 7), 0)
		local at = root.Position + spot
		orb.step(CFrame.new(at), math.max(0.02, 0.8 * open * (1 - 0.34 * smooth((t - 0.36) / 0.45)) * (1 - 0.5 * e * e)), { power = 0.3 - 0.2 * e, white = 0, spin = spin * (1 + 7 * smooth((t - 0.3) / 0.4)) }, 1 / 60)
		lampAt.CFrame = CFrame.new(at)
		lamp.Brightness = 0.9 * open
		if rainbow and orb.now then
			lamp.Color = orb.now
		end
	end, function()
		f:Destroy()
		lampAt:Destroy()
	end)

	Kit.after(0.04, function() -- 한 박자 뒤: 수호자는 구슬의 지금 빛깔로
		Kit.emit(c + V3(0, ORB_UP, 0), { tex = "svd_glow", n = 1, life = 0.55, size = { 0.5, 3.4, 2 }, color = if rainbow and orb.now then orb.now else P.main, le = 0.25, bright = 1.1, transp = { 1, 0.5, 1 }, z = 0.4 })
	end)

	-- 몸이 물듦: 실이 스밀 때마다 옅게, 「확」에서 온몸에 퍼졌다가 천천히 가라앉음(테두리 선은 안 씀)
	local hl = Instance.new("Highlight")
	hl.FillColor, hl.FillTransparency, hl.OutlineTransparency, hl.DepthMode = P.main, 1, 1, Enum.HighlightDepthMode.Occluded
	hl.Adornee, hl.Parent = char, char
	local setMist, endMist = mist(char, P, full)
	local setSkin, endSkin = nil :: any, nil :: any
	local touch, last, level = 0, 0, 0
	local hue: number? = nil -- 수호자: 구슬이 들어간 순간의 빛깔에서 이어져 흐름
	Kit.run(SOAK + 2, function(_, t)
		local dt = t - last
		last = t
		if full and not setSkin and t > 0.3 and root.Parent then
			setSkin, endSkin = skin(root, char, P)
		end
		if rainbow and orb.now then
			local now: number = if t < SOAK then (orb.now:ToHSV()) else ((hue or 0) + 0.35 * dt) % 1
			hue = now
			hl.FillColor = Color3.fromHSV(now, 0.72, 1)
		end
		if setSkin then
			setSkin(t - SOAK, hue)
		end
		local want
		if t < SOAK then
			want = 0.32 * touch
			setMist(smooth((t - 0.8) / 0.55))
		else
			local s = t - SOAK
			want = math.exp(-2 * math.max(0, s - 0.18)) -- 0.18초 머금었다가 가라앉음
			setMist(math.max(0, 1 - s / 0.35))
		end
		level += (want - level) * (1 - math.exp(-(if want > level then 16 else 9) * dt))
		hl.FillTransparency = 1 - (if full then 0.3 else 0.36) * level
	end, function()
		hl:Destroy()
		endMist()
		if endSkin then
			endSkin()
		end
	end)

	-- 실: 머리 위 구슬에서 사방으로 차례로 풀려 저마다 다른 곳으로. 마지막 것은 가슴으로
	local n = if full then 8 else 4
	local life = 0.78
	local gap = (SOAK - 0.12 - 0.36 - life) / (n - 1) -- 마지막 실은 「확」 바로 앞에: 꼬리까지 다 스민 뒤에 몸이 물들게
	for i = 1, n do
		Kit.after(0.36 + gap * (i - 1), function()
			local limb = root.Parent and (if i == n then root else char:FindFirstChild(LIMBS[(i - 1) % #LIMBS + 1]) or root)
			if not limb or not limb:IsA("BasePart") then
				return
			end
			local Q = P
			if rainbow then -- 수호자: 실마다 다른 빛깔
				local h = i / n
				Q = { hot = Color3.fromHSV(h, 0.35, 1), main = Color3.fromHSV(h, 0.78, 1), deep = Color3.fromHSV(h, 0.95, 0.6) }
			elseif i % 3 == 0 then -- 사이사이 한 톤 옅은 실
				Q = { hot = P.hot, main = P.main:Lerp(P.hot, 0.3), deep = P.main }
			end
			thread(root, limb, spot, Q, i * 3 / 8 * TAU + rng:NextNumber(-0.2, 0.2), spin, life, full, function()
				touch = math.max(touch, i / n)
				Kit.emit(limb.Position, { tex = "svd_glow", n = 1, life = 0.35, size = { 1.7, 0.5 }, color = Q.main, le = 0.25, bright = 1.2, transp = { 1, 0.55, 1 }, z = 0.9 })
			end)
		end)
	end
	-- 둘레의 고운 빛가루가 같은 쪽으로 휘어 끌려옴
	local soft = table.clone(P) -- 심지가 희지 않게
	soft.hot = P.main:Lerp(P.hot, 0.25)
	Kit.after(0.4, function()
		St.stream(if full then 24 else 8, 0.7, function()
			local a = rng:NextNumber(0, TAU)
			local r = rng:NextNumber(2.4, 3.9)
			local out = V3(math.cos(a), 0, math.sin(a))
			local side = V3(-out.Z, 0, out.X) * spin
			local p = root.Position + out * r + V3(0, rng:NextNumber(-1.9, 2.4), 0)
			return p, (root.Position - p) * 2.1 + side * rng:NextNumber(3, 5)
		end, { P = soft, w = 0.04, glow = 0.8, lenT = 0.09, minLen = 0.25, maxLen = 0.9, life = { 0.34, 0.46 }, dots = 8 })
	end)

	-- 바닥: 신전 문양 두 장이 서로 반대로 돌며 발밑으로 오므라듦
	local ground = if full then Kit.ground(c + V3(0, 1, 0), 9) else nil
	if ground then
		local g = ground + V3(0, 0.08, 0)
		Kit.floor("ess_halo_b", g, 8, P.main, { life = SOAK, from = 1, grow = 0.12, fadeIn = 0.35, fadeOut = 0.13, bright = 1.45, t0 = 0.32, spin = 110 * spin, z = 3, canvas = 1024 })
		Kit.floor("ess_halo_a", g, 10.5, P.main, { life = SOAK * 0.94, from = 1, grow = 0.15, fadeIn = 0.4, fadeOut = 0.13, bright = 1.1, t0 = 0.5, spin = -80 * spin, z = 2, canvas = 1024 })
	end

	-- 확: 둘레의 빛이 한꺼번에 가슴으로 오므라들며 사라짐
	Kit.after(SOAK - 0.2, function()
		if root.Parent then
			Kit.emit(root.Position + V3(0, 0.1, 0), { tex = "svd_glow", n = 1, life = 0.42, size = { 6.4, 1.2 }, color = hl.FillColor, le = 0.2, bright = 1.1, transp = { 1, 0.5, 1 }, z = -0.6 })
		end
	end)
	Kit.after(SOAK, function()
		if root.Parent then
			Sfx.layer("heart", root.Position, { vol = 0.75, mine = mine })
			Sfx.layer("chime", root.Position, { vol = 0.45, pitch = 0.9, mine = mine })
			if full then -- 몸 곁에 맺혔다 내려앉는 작은 빛 몇 개
				Kit.emit(root.Position + V3(0, 0.3, 0), { tex = "svd_glint_b", n = 7, box = V3(2.4, 4.2, 2.4), delay = 0.15, life = { 0.5, 0.9 }, size = { 0, 0.28, 0.09, 0 }, color = { P.hot, P.main }, le = 0.35, bright = 2, speed = { 0.05, 0.3 }, spread = 180, acc = V3(0, -0.7, 0), rot = { 0, 90 }, z = 0.8 })
			end
		end
	end)
end

return Soak
