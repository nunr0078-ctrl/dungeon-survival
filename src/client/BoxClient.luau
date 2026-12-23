-- 오늘의 상자 여는 연출 (12-23 사용자 「가방에서 열기 누르면 캐릭터 앞에 땅에 생성돼서 팡 열리는 모션」)
--   모델: ReplicatedStorage.VFX.DailyBox — 트리포 3D(고른 그림 2번)를 블렌더에서 뚜껑·몸통으로 자르고 안을 팜(docs/ART_STYLE.md)
--         모델 기준점 = 바닥 가운데(앞 = 자물쇠 쪽) · Lid 기준점 = 경첩(그대로 돌리면 열림)
--   장면(초): 0 떨어짐 → 0.26 쿵(먼지) → 덜컹 세 번, 점점 세게(틈으로 등급 색이 샘) → 열림(팡) → 나온 것이 떠올라 보였다가 → 내게 빨려 듦 → 상자 사라짐
--   등급(DailyBox tier): 0 꽝 흙금빛 · 1 파랑 · 2 보라 · 3 금빛 기둥. 여는 시각은 Config/DailyBox.OPEN_AT(좋은 것일수록 뜸을 들임, 서버도 같은 값으로 지급)
-- Remotes.BoxOpened(server→client 모두): (연 사람, { cf = 상자 자리, tier, icon, text, soul = 영혼석 개수(있으면) })
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DailyBox = require(ReplicatedStorage.Shared.Config.DailyBox)
local IconAssets = require(ReplicatedStorage.Shared.Config.IconAssets)
local VfxAssets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local UIKit = require(ReplicatedStorage.Shared.UIKit)
local UITheme = require(ReplicatedStorage.Shared.Config.UITheme)
local Kit = require(script.Parent.VfxKit)
local L = require(script.Parent.VfxLayers)
local Detail = require(script.Parent.VfxDetail)
local St = require(script.Parent.VfxStreak)
local ScreenFx = require(script.Parent.ScreenFx)
local Sfx = require(script.Parent.Sfx)
local Toast = require(script.Parent.Toast)

local BoxClient = {}
local V3 = Vector3.new
local rng = Random.new()

-- accent: 불똥·잔불꽃에 섞는 둘째 색(12-23 「좀 더 이쁘게」 — 한 색이면 밋밋함) · pops: 뒤따라 터지는 잔불꽃 수
local TIER = {
	[0] = { accent = L.PAL.rally, pops = 2, pal = L.PAL.holy, power = 0.55, glow = Color3.fromRGB(255, 214, 140), name = Color3.fromRGB(236, 228, 210) },
	[1] = { accent = L.PAL.frost, pops = 3, pal = L.PAL.arcane, power = 0.75, glow = Color3.fromRGB(110, 160, 255), name = Color3.fromRGB(150, 190, 255) },
	[2] = { accent = L.PAL.rally, pops = 4, pal = L.PAL.void, power = 0.95, glow = Color3.fromRGB(186, 110, 255), name = Color3.fromRGB(206, 160, 255) },
	[3] = { accent = L.PAL.holy, pops = 7, pal = L.PAL.rally, power = 1.2, glow = Color3.fromRGB(255, 190, 70), name = Color3.fromRGB(255, 210, 110) },
}
local OPEN_DEG = 112 -- 뚜껑이 끝까지 열린 각도
local SHOW = 2.1 -- 나온 것을 보여 주는 시간
local FALL = 0.26

local function iconOf(key: string): string?
	if key == "coin" then
		return UIKit.COIN_IMAGE
	elseif key == "gem" then
		return UIKit.SOUL_IMAGE
	end
	return IconAssets.itemOf(key)
end

---------------------------------------------------------------- 12-23 「펑 하고 열리는 거 좋은데 좀 더 이쁘게」 — 있던 겹은 그대로 두고 얹는 것
local function nseq(points: { { number } }): NumberSequence
	local kp = {}
	for _, q in points do
		table.insert(kp, NumberSequenceKeypoint.new(q[1], q[2]))
	end
	return NumberSequence.new(kp)
end

-- 뚜껑 틈의 빛선: 앞·양옆 이음선을 따라 가는 빛. 덜컹거릴수록 밝아지고, 열리면 사라짐. 반환: set(세기 0~1), destroy
local function seamLight(base: BasePart, m: Model, top: Vector3, P)
	local _, size = m:GetBoundingBox()
	local hx, hz = size.X * 0.5, size.Z * 0.5
	local cf = m:GetPivot()
	local y = cf:PointToObjectSpace(top).Y
	local beams = {}
	local function side(a: Vector3, b: Vector3)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = base, base
		a0.WorldPosition, a1.WorldPosition = cf:PointToWorldSpace(a), cf:PointToWorldSpace(b)
		for i, q in { { P.main, 0.5, "glow" }, { P.hot, 0.09, "" } } do
			local bm = Instance.new("Beam")
			bm.Attachment0, bm.Attachment1 = a0, a1
			bm.Texture = if q[3] == "glow" then VfxAssets.tex.glow.id else ""
			bm.TextureMode = Enum.TextureMode.Stretch
			bm.Segments = 14 -- 투명도는 마디마다만 읽음: 1이면 양 끝(투명)만 읽어 통째로 안 보임
			bm.FaceCamera = true
			bm.Color = ColorSequence.new(q[1])
			bm.Transparency = NumberSequence.new(1)
			bm.LightEmission = 0.6
			bm.LightInfluence = 0
			bm.Brightness = 2.4
			bm.ZOffset = 0.5 + i * 0.1
			bm.Width0, bm.Width1 = 0, 0
			bm.Parent = a0
			table.insert(beams, { b = bm, w = q[2] })
		end
	end
	side(V3(-hx, y, -hz), V3(hx, y, -hz))
	side(V3(-hx, y, -hz), V3(-hx, y, hz * 0.55)) -- 뒤 끝까지 가면 모서리 밖으로 선이 삐져나와 보임
	side(V3(hx, y, -hz), V3(hx, y, hz * 0.55))
	return function(k: number)
		k = math.clamp(k, 0, 1.4)
		for _, e in beams do
			e.b.Width0, e.b.Width1 = e.w * k, e.w * k
			local tr = math.clamp(1 - k * 0.8, 0.1, 1)
			e.b.Transparency = nseq({ { 0, 1 }, { 0.15, tr }, { 0.85, tr }, { 1, 1 } })
		end
	end
end

-- 상자 속에서 부챗살로 뻗는 빛줄기: 가늘고 긴 여러 가닥이 천천히 흔들리며 서 있다가, 나온 것이 내게 갈 때 스러짐
local function lightFan(top: Vector3, cf: CFrame, P, S, W: number, dur: number)
	local n = 7 + math.floor(5 * W)
	local holder = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = CFrame.new(top) })
	local list = {}
	for i = 1, n do
		local u = (i - 0.5) / n * 2 - 1 -- -1..1
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = holder, holder
		local wide = rng:NextNumber(0.35, 1)
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.FaceCamera = true
		b.Segments = 8
		b.Texture = VfxAssets.tex.glow.id
		b.TextureMode = Enum.TextureMode.Stretch
		b.Color = ColorSequence.new(if i % 3 == 0 then S.main else P.main, P.main)
		b.LightEmission = 0.3
		b.LightInfluence = 0
		b.Brightness = 2.2
		b.ZOffset = -0.6 -- 나온 것 뒤에
		b.Parent = a0
		table.insert(list, {
			a0 = a0, a1 = a1, b = b, x = u * 1.05, ang = u * 40 + rng:NextNumber(-4, 4), len = (3.4 + 3.6 * W) * rng:NextNumber(0.75, 1.15) * (1 - 0.25 * math.abs(u)),
			w0 = 0.3, w1 = 0.8 + 1.1 * wide, ph = rng:NextNumber(0, 6.28), sp = rng:NextNumber(0.8, 1.6), dep = rng:NextNumber(-0.35, 0.35), base = rng:NextNumber(0.2, 0.45),
		})
	end
	Kit.run(dur, function(_, t)
		local grow = 1 - math.exp(-14 * t) * math.cos(9 * t)
		local env = math.min(1, t / 0.05) * math.clamp((dur - t) / 0.45, 0, 1)
		for _, r in list do
			local ang = math.rad(r.ang + math.sin(t * r.sp + r.ph) * 5)
			local from = top + cf.RightVector * r.x + cf.LookVector * r.dep - V3(0, 0.35, 0)
			local dir = cf.RightVector * math.sin(ang) + V3(0, math.cos(ang), 0) + cf.LookVector * r.dep * 0.35
			r.a0.WorldPosition = from
			r.a1.WorldPosition = from + dir.Unit * r.len * grow
			r.b.Width0, r.b.Width1 = r.w0, r.w1
			local a = 1 - (1 - r.base) * env * (0.8 + 0.2 * math.sin(t * 5 * r.sp + r.ph))
			r.b.Transparency = nseq({ { 0, math.min(1, a + 0.15) }, { 0.12, a }, { 0.55, a + (1 - a) * 0.45 }, { 1, 1 } })
		end
	end, function()
		holder:Destroy()
	end)
end

-- 나온 것을 감아 오르는 빛 실 두 가닥(지나간 자리에 반짝이가 남음)
local function ribbons(top: Vector3, P, S, W: number)
	for i = 0, 1 do
		local Q = if i == 0 then P else S
		local h = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = CFrame.new(top) })
		for _, q in { { 0.34, 0.6, Q.main }, { 0.09, 0.1, Q.hot } } do
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Position, a1.Position = V3(0, q[1], 0), V3(0, -q[1], 0)
			a0.Parent, a1.Parent = h, h
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Lifetime = 0.42
			tr.MinLength = 0.02
			tr.FaceCamera = true
			tr.Color = ColorSequence.new(Kit.tone(q[3]))
			tr.Transparency = nseq({ { 0, q[2] }, { 0.6, q[2] + (1 - q[2]) * 0.4 }, { 1, 1 } })
			tr.WidthScale = nseq({ { 0, 0.25 }, { 0.12, 1 }, { 1, 0 } })
			tr.Texture = if q[1] > 0.2 then VfxAssets.tex.glow.id else ""
			tr.TextureMode = Enum.TextureMode.Stretch
			tr.LightEmission = 0.55
			tr.LightInfluence = 0
			tr.Brightness = 2.4
			tr.Parent = h
		end
		local e = Instance.new("ParticleEmitter")
		e.Texture = VfxAssets.tex.svd_dot.id
		e.Rate = 55
		e.Lifetime = NumberRange.new(0.4, 0.9)
		e.Size = nseq({ { 0, 0.07 }, { 0.7, 0.05 }, { 1, 0 } })
		e.Speed = NumberRange.new(0.2, 1)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Acceleration = V3(0, -1.6, 0)
		e.Color = ColorSequence.new(Q.hot, Q.main)
		e.LightEmission = 0.6
		e.LightInfluence = 0
		e.Brightness = 3
		e.Transparency = nseq({ { 0, 0.1 }, { 0.3, 0.7 }, { 0.5, 0.1 }, { 0.75, 0.6 }, { 1, 1 } })
		e.Parent = h
		local life = 0.62 + 0.12 * W
		local a0 = rng:NextNumber(0, 6.28) + i * math.pi
		Kit.run(life, function(_, t)
			local u = math.min(1, t / life)
			local a = a0 + u * math.pi * 3.2
			local r = 0.5 + 1.35 * math.sin(math.min(1, u * 1.15) * math.pi) -- 좁게 나와 부풀었다가 위에서 모임
			h.CFrame = CFrame.new(top + V3(math.cos(a) * r, 0.1 + 5.2 * (1 - (1 - u) ^ 1.7), math.sin(a) * r))
		end, function()
			e.Enabled = false
			Kit.emit(h.Position, { tex = "svd_glint_a", n = 1, life = 0.22, size = { 0, 1.5, 0 }, color = Q.hot, le = 0.45, bright = 3, rot = { 45, 45 }, z = 2 })
			Kit.kill(h, 1.2)
		end)
	end
end

-- 뒤따라 터지는 잔불꽃: 상자 위 여기저기서 차례로 톡톡 — 소리는 한 음씩 높아지는 맑은 울림
local CHIME = { 1, 1.12, 1.26, 1.5, 1.68, 2, 2.24 }
local function littlePops(top: Vector3, cf: CFrame, P, S, W: number, n: number, mine: boolean)
	local a0 = rng:NextNumber(0, 6.28)
	for i = 1, n do
		Kit.after(0.2 + (i - 1) * 0.13 + rng:NextNumber(0, 0.03), function()
			local side = if i % 2 == 0 then 1 else -1
			local a = a0 + i * 2.4
			local at = top + cf.RightVector * side * rng:NextNumber(1.7, 2.6 + W) + cf.LookVector * math.sin(a) * 1.1 + V3(0, 2.2 + (i % 3) * 1.25 + rng:NextNumber(0, 0.7), 0)
			local Q = if i % 2 == 0 then S else P
			local k = 0.75 + 0.3 * W
			Kit.emit(at, { tex = "svd_star", n = 1, life = 0.1, size = { 0.5 * k, 1.7 * k, 0.4 }, color = Q.hot, le = 0.45, bright = 3, rot = { 0, 90 }, z = 3 })
			Kit.emit(at, { tex = "svd_lines", n = 1, delay = 0.02, life = 0.2, size = { 0.8 * k, 2.9 * k }, color = Q.main, le = 0.4, bright = 2.4, rot = { 0, 360 }, transp = { 0.05, 0.3, 1 }, z = 2 })
			St.burst(11, function()
				local v = rng:NextUnitVector()
				return at + v * 0.15, v * rng:NextNumber(9, 15) * k
			end, { P = Q, w = 0.085, lenT = 0.06, minLen = 0.25, maxLen = 0.9, life = { 0.3, 0.5 }, drag = 4.5, acc = V3(0, -13, 0), dots = 14 })
			Detail.glints(at, Q, 4, 1.1 * k, { size = 0.75, dur = 0.35 })
			Kit.flash(at, Q.main, 7, 0.16, 0.7)
			Sfx.layer("shimmer", at, { vol = 0.3, pitch = 1.1 * CHIME[math.min(i, #CHIME)], mine = mine })
		end)
	end
end

BoxClient.fx = { fan = lightFan, ribbons = ribbons, pops = littlePops } -- 강화 성공(ForgeStage)에서도 그대로 씀

-- 떠오르는 아이템 그림 + 뒤에서 도는 빛살 + 이름
local function rewardBoard(at: Attachment, data, T)
	local gui = Instance.new("BillboardGui")
	gui.Name = "BoxReward"
	gui.Size = UDim2.fromScale(5.6, 5.6)
	gui.ClipsDescendants = false
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.MaxDistance = 90
	gui.StudsOffset = V3(0, 0, 1.2) -- 뚜껑에 묻히지 않게 카메라 쪽으로
	gui.Adornee = at
	local function img(id: string, size: number, color: Color3?, z: number)
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency = 1
		i.AnchorPoint = Vector2.new(0.5, 0.5)
		i.Position = UDim2.fromScale(0.5, 0.55)
		i.Size = UDim2.fromScale(size, size)
		i.Image = id
		i.ImageColor3 = color or Color3.new(1, 1, 1)
		i.ZIndex = z
		i.Parent = gui
		return i
	end
	local glow = img(VfxAssets.tex.glow.id, 1, T.glow, 1)
	glow.ImageTransparency = 0.45
	local rays = img(VfxAssets.tex.svd_rays.id, 1, T.glow, 2)
	rays.ImageTransparency = if data.tier >= 1 then 0.15 else 0.5
	local spikes = img(VfxAssets.tex.svd_spikes.id, 1, T.accent.main, 2) -- 12-23 반대로 도는 가시 후광
	spikes.ImageTransparency = 0.45
	local icon = img(iconOf(data.icon) or iconOf("daily_box_open") :: string, 0.36, nil, 3)
	if data.icon == "coin" or data.icon == "gem" then
		icon.ResampleMode = Enum.ResamplerMode.Pixelated
	end
	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.AnchorPoint = Vector2.new(0.5, 1)
	name.Position = UDim2.fromScale(0.5, 0.33)
	name.Size = UDim2.fromScale(1.5, 0.13)
	name.FontFace = UITheme.Heavy
	name.TextScaled = true
	name.Text = data.text or ""
	name.TextColor3 = T.name
	name.ZIndex = 4
	name.TextTransparency = 1
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(12, 9, 8)
	stroke.Thickness = 2
	stroke.Transparency = 1
	stroke.Parent = name
	name.Parent = gui
	gui.Parent = at
	return gui, { glow = glow, rays = rays, spikes = spikes, icon = icon, name = name, stroke = stroke }
end

local function play(who: Player, data)
	local lib = ReplicatedStorage:FindFirstChild("VFX")
	local src = lib and lib:FindFirstChild("DailyBox")
	local mine = who == Players.LocalPlayer
	local function toast()
		if mine then
			Toast.show("오늘의 상자 · " .. (data.text or ""), "reward")
		end
	end
	local openAt = DailyBox.OPEN_AT[data.tier] or 1.4
	if not src then
		task.delay(openAt, toast)
		return
	end
	local T = TIER[data.tier] or TIER[0]
	if (data.soul or 0) >= 500 then -- 맨 위 칸(영혼석 1,000개): 금빛에 영혼석 보라를 섞음 — 같은 등급인 정수 강화 보호권과 달라 보이게
		T = table.clone(T)
		T.accent = L.PAL.void
	end
	local P, W = T.pal, T.power
	local cf0: CFrame = data.cf
	local g = Kit.ground(cf0.Position, 10) or cf0.Position
	cf0 = CFrame.new(g) * cf0.Rotation
	if not mine and Kit.lod(g) == 0 then -- 멀리 있는 남의 상자는 안 그림
		return
	end

	local m = src:Clone()
	m.Name = "DailyBoxFx"
	local lid, base = m:FindFirstChild("Lid") :: BasePart, m:FindFirstChild("Base") :: BasePart
	local hinge = m:GetPivot():ToObjectSpace(lid:GetPivot()) -- 상자 기준 경첩 자리
	local bodyH = hinge.Position.Y -- 몸통 높이(이음선)
	local s0 = m:GetScale()
	-- 안에서 새는 빛
	local inner = Instance.new("Attachment")
	inner.Parent = base
	local light = Instance.new("PointLight")
	light.Color = T.glow
	light.Range = 9
	light.Brightness = 0
	light.Shadows = false
	light.Parent = inner

	local function pose(cf: CFrame, deg: number, scale: number)
		m:ScaleTo(s0 * scale)
		m:PivotTo(cf)
		lid:PivotTo(cf * CFrame.new(hinge.Position * scale) * hinge.Rotation * CFrame.Angles(math.rad(deg), 0, 0))
	end
	pose(cf0 * CFrame.new(0, 6, 0), 0, 0.7) -- 자리를 먼저 잡고 화면에 넣음(원점에서 나타나면 StreamFade 가 「멀리서 나타난 것」으로 보고 흐리게 함)
	m.Parent = Kit.folder()
	inner.WorldPosition = g + V3(0, bodyH, 0)
	local seam = nil :: ((number) -> ())? -- 착지해 상자가 바로 선 뒤에 붙임
	local sucked = 0

	-- 덜컹 세 번: { 시각, 세기 } — 열리기 직전으로 갈수록 촘촘하고 세게
	local knocks = {}
	for i = 1, 3 do
		local u = i / 3
		table.insert(knocks, { t = FALL + 0.24 + (openAt - FALL - 0.5) * (u ^ 0.8), k = (0.45 + 0.55 * u) * (0.7 + W * 0.4), side = if i % 2 == 0 then -1 else 1 })
	end

	local top = g + V3(0, bodyH, 0)
	local front = cf0.LookVector
	local landed, opened, nextKnock = false, false, 1
	local total = openAt + SHOW + 0.75
	local closing = openAt + SHOW + 0.3

	Sfx.layer("rise", g, { vol = 0.6, mine = mine })
	Kit.run(total, function(_, t)
		-- 떨어지기
		if t < FALL then
			local u = t / FALL
			pose(cf0 * CFrame.new(0, 6 * (1 - u * u), 0) * CFrame.Angles(math.rad(10 * (1 - u)), 0, math.rad(-7 * (1 - u))), 0, 0.7 + 0.3 * math.min(1, u * 1.6))
			return
		end
		if not landed then
			landed = true
			L.dustSkirt(g, L.PAL.holy, 0.42, 9, { sfx = false, r0 = 1.6 })
			Detail.chips(g + V3(0, 0.3, 0), nil, L.PAL.steel, 4, { k = 0.6 })
			Sfx.layer("boxLand", g, { mine = mine })
			if mine then
				ScreenFx.shake(0.12)
			end
		end
		-- 착지 튐 + 덜컹
		local y, rx, rz, lidDeg = 0, 0, 0, 0
		local b = t - FALL
		if b < 0.2 then
			y = math.sin(b / 0.2 * math.pi) * 0.28
			rz = math.sin(b / 0.2 * math.pi) * 3
		end
		local kn = knocks[nextKnock]
		if kn and t >= kn.t then
			nextKnock += 1
			local k = kn.k
			Sfx.layer("boxKnock", top, { vol = 0.6 + k * 0.5, pitch = 0.92 + nextKnock * 0.07, mine = mine })
			-- 틈으로 새는 빛: 앞 이음선에서 가는 빛줄기
			St.burst(math.floor(4 + 8 * k), function()
				local side = cf0.RightVector * rng:NextNumber(-1.5, 1.5)
				return top + front * 1.25 + side, (front * rng:NextNumber(0.6, 1.2) + V3(0, rng:NextNumber(0.2, 0.9), 0) + side * 0.25).Unit * rng:NextNumber(7, 15) * (0.6 + k)
			end, { P = P, w = 0.09, lenT = 0.05, minLen = 0.35, maxLen = 1.3, life = { 0.16, 0.34 }, drag = 5, dots = 10 })
			Kit.emit(g + V3(0, 0.2, 0), { tex = "ig_dust", n = 3, box = V3(3, 0.2, 2.4), life = { 0.35, 0.55 }, size = { 0.7, 1.5 }, color = P.dust, li = 0.45, bright = 1.1, transp = { 0.35, 0.45, 1 }, speed = { 2, 5 }, spread = 70, drag = 3, fps = 18, z = -0.5 })
			if mine then
				ScreenFx.shake(0.05 + 0.07 * k)
			end
		end
		if not opened then
			for i = 1, nextKnock - 1 do
				local q = knocks[i]
				local dt = t - q.t
				if dt >= 0 and dt < 0.3 then
					local e = (1 - dt / 0.3) ^ 1.6 * q.k
					rx += math.sin(dt * 46) * 4.5 * e
					rz += math.sin(dt * 38 + 1) * 5.5 * e * q.side
					y += math.abs(math.sin(dt / 0.3 * math.pi * 2)) * 0.22 * e
					lidDeg += math.abs(math.sin(dt * 30)) * 11 * e
				end
			end
			light.Brightness = 0.6 + 2.2 * (t / openAt) ^ 2 + lidDeg * 0.25
			if not seam and b >= 0.2 and nextKnock == 1 then
				pose(cf0, 0, 1)
				seam = seamLight(base, m, g + V3(0, bodyH, 0), P)
			end
			if seam then -- 덜컹할 때마다 번쩍, 열릴 때가 가까울수록 밝게
				seam(0.18 + 0.62 * (t / openAt) ^ 3 + lidDeg * 0.075 + math.sin(t * 30) * 0.05)
			end
			-- 열리기 직전 두 번, 둘레의 빛이 틈으로 빨려 듦
			local left = openAt - t
			if sucked == 0 and left < 0.34 or sucked == 1 and left < 0.17 then
				sucked += 1
				Kit.emit(top, { tex = "svd_dot", n = math.floor(16 + 16 * W), shape = "Sphere", style = "Surface", inout = "Inward", box = Vector3.one * (5 + 2 * W), life = { 0.2, 0.28 }, size = { 0.08, 0.17, 0 }, color = { T.accent.hot, P.main }, le = 0.6, bright = 3, speed = { 9, 12 }, z = 1 })
			end
			local suck = openAt - t
			if suck < 0.16 then -- 열리기 직전 한 번 움츠림
				rx -= (1 - suck / 0.16) * 3
			end
		end
		-- 팡
		if not opened and t >= openAt then
			opened = true
			if seam then
				seam(0)
			end
			BoxClient._burst(g, top, front, P, W, T, data, mine, cf0)
			toast()
		end
		if opened then
			local o = t - openAt
			-- 튕기듯 열림: 지나쳤다가 돌아와 멎음
			lidDeg = OPEN_DEG * (1 - math.exp(-11 * o) * math.cos(17 * o))
			rx += math.exp(-7 * o) * math.sin(o * 24) * 6 * W
			y += if o < 0.24 then math.sin(o / 0.24 * math.pi) * 0.45 * W else 0
			light.Brightness = (2.2 + 3 * math.exp(-4 * o)) * W + 0.7
			light.Range = 11 + 5 * W
		end
		local scale = 1
		if t > closing then
			local u = math.clamp((t - closing) / 0.35, 0, 1)
			scale = math.max(0.02, 1 - u * u)
			light.Brightness *= 1 - u
		end
		pose(cf0 * CFrame.new(0, y, 0) * CFrame.Angles(math.rad(rx), 0, math.rad(rz)), lidDeg, scale)
	end, function()
		m:Destroy()
	end)
	Kit.after(closing + 0.12, function()
		L.dustPuff(g, L.PAL.holy, 2.4, 3)
		Detail.glints(g + V3(0, 1, 0), P, 5, 1.6, { size = 0.9 })
	end)

	-- 나온 것: 상자 속에서 떠올라 → 머물다 → 연 사람에게 빨려 듦
	Kit.after(openAt + 0.06, function()
		local holder = Kit.part({ Transparency = 1, Size = V3(0.2, 0.2, 0.2), CFrame = CFrame.new(top) })
		local at = Instance.new("Attachment")
		at.Parent = holder
		local gui, ui = rewardBoard(at, data, T)
		local rest = top + V3(0, 3.4, 0)
		local fly = SHOW - 0.35
		Kit.run(SHOW, function(_, t)
			local u = math.clamp(t / 0.42, 0, 1)
			local e = 1 - (1 - u) ^ 3
			local pop = if u < 1 then e * (1 + 0.28 * math.sin(u * math.pi)) else 1
			local pos = top:Lerp(rest, e) + V3(0, math.sin(t * 2.6) * 0.1 * u, 0)
			local sc = pop
			if t > fly then
				local f = ((t - fly) / (SHOW - fly)) ^ 2
				local ch = who.Character
				local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root then
					pos = pos:Lerp(root.Position, f)
				end
				sc = 1 - f * 0.85
				ui.name.TextTransparency = math.min(1, f * 3)
				ui.stroke.Transparency = ui.name.TextTransparency
			else
				local n = math.clamp((t - 0.2) / 0.2, 0, 1)
				ui.name.TextTransparency = 1 - n
				ui.stroke.Transparency = 1 - n * 0.9
			end
			holder.CFrame = CFrame.new(pos)
			ui.icon.Size = UDim2.fromScale(0.36 * sc, 0.36 * sc)
			local breathe = 1 + math.sin(t * 5) * 0.04
			ui.rays.Size = UDim2.fromScale(0.95 * sc * breathe, 0.95 * sc * breathe)
			ui.rays.Rotation = t * 34
			ui.spikes.Size = UDim2.fromScale(0.7 * sc / breathe, 0.7 * sc / breathe)
			ui.spikes.Rotation = -t * 22
			ui.glow.Size = UDim2.fromScale(0.85 * sc, 0.85 * sc)
		end, function()
			local ch = who.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				Detail.glints(root.Position, P, 6, 1.3, { size = 1 })
				Detail.motes(root.Position, nil, P, 6, { k = 0.7, clumps = 0 })
				Kit.flash(root.Position, T.glow, 5, 0.12, 0.6)
			end
			if mine then
				Sfx.layer("shimmer", nil, { vol = 0.5, pitch = 1.15 })
			end
			gui:Destroy()
			holder:Destroy()
		end)
	end)
end

-- 열리는 순간의 겹(작고 또렷한 것 여러 개 — VFX_GUIDE 규칙)
function BoxClient._burst(g: Vector3, top: Vector3, front: Vector3, P, W: number, T, data, mine: boolean, cf0: CFrame)
	local UP = V3(0, 1, 0)
	local full = L.full(mine, g)
	Sfx.layer("boxOpen", top, { vol = 0.8 + W * 0.3, mine = mine })
	Sfx.layer("thump", top, { vol = 0.35 + W * 0.45, mine = mine })
	Sfx.layer("shimmer", top, { vol = 0.45 + W * 0.5, pitch = 1.05 + data.tier * 0.06, mine = mine })
	if data.icon == "coin" or data.icon == "gem" then
		Sfx.layer("coins", top, { mine = mine })
	end
	if mine then
		ScreenFx.impact(0.3 + W * 0.2, P.main)
		ScreenFx.shake(0.1 + 0.2 * W)
	end
	-- ① 속에서 터지는 빛
	L.impact(top + V3(0, 0.5, 0), P, 1.7 + 0.55 * W, if W >= 0.7 then 2 else 1) -- 크게 하면 노란 덩어리에 상자가 묻힘 → 크기는 빛줄기·고리·반짝 개수로
	L.distort(top + V3(0, 0.8, 0), P, 6 + 5 * W, 0.3, 0.55)
	-- ② 위로 솟는 빛줄기·빛 바늘
	Kit.board("ig_streak", top + V3(0, 1.9 + W, 0), 4 + 3 * W, P.main, { life = 0.55, from = 0.5, grow = 1.25, fadeOut = 0.36, bright = 2.6 })
	Detail.needles(top, UP, P, math.floor(12 + 16 * W), { spread = 34, speed = 46 + 30 * W, k = 1.15 })
	Detail.needles(top, (UP + front * 0.5).Unit, P, math.floor(6 + 8 * W), { spread = 60, speed = 34 + 16 * W, k = 0.9 })
	-- ③ 바닥으로 퍼지는 고리·먼지
	L.shock(g, P, 3.6 + 3.4 * W, { wind = W >= 0.9, sfx = false })
	L.dustSkirt(g, L.PAL.holy, 0.4 + 0.3 * W, 10, { sfx = false, r0 = 1.9 })
	-- ④ 반짝·금가루
	Detail.glints(top + V3(0, 1.8, 0), P, math.floor(6 + 9 * W), 1.8 + W, { size = 1.2, dur = 0.5 })
	Detail.motes(top + V3(0, 0.6, 0), UP, P, math.floor(10 + 12 * W), { k = 1, clumps = if W >= 0.7 then 2 else 1 })
	if full then
		-- 12-23 피어오르는 것: 짧은 줄기(작은 세모꼴로 보임) → 깜빡이는 동그란 빛 가루
		Kit.emit(top + V3(0, 0.1, 0), {
			tex = "svd_dot", rate = 26 + 30 * W, dur = SHOW - 0.5, delay = 0.12, box = V3(2.4, 0.3, 1.4), life = { 0.8, 1.5 }, size = { 0.05, 0.13, 0.08, 0 }, color = { P.hot, P.main }, le = 0.55, bright = 3,
			transp = { 0.2, 0.05, 0.6, 0.1, 0.55, 1 }, speed = { 1.4, 3.6 }, spread = 22, acc = V3(0, 1.4, 0), drag = 0.6, z = 0.5,
		})
	end
	-- ④-2 (12-23) 부챗살 빛 · 뚜껑 높이에서 퍼지는 가는 고리 둘 · 솟았다 떨어져 바닥에서 톡톡 튀는 불똥 분수 · 감아 오르는 빛 실 · 잔불꽃 · 천천히 내리는 반짝이
	local S = T.accent
	lightFan(top, cf0, P, S, W, SHOW - 0.1)
	Detail.ring(top + V3(0, 0.35, 0), UP, P, 5 + 4 * W, { life = 0.34 })
	Kit.after(0.07, function()
		Detail.ring(top + V3(0, 1.7, 0), UP, P, 3.2 + 2.4 * W, { life = 0.4, bright = 2 }) -- 위에 작은 고리 하나 더(둘째 색으로 기울이면 상자 앞에 얼룩처럼 비침)
	end)
	St.burst(math.floor((if full then 12 else 6) + 14 * W), function()
		return St.box(top, V3(2, 0.2, 1.2)), St.cone(UP, 32) * St.rand(15, 21 + 5 * W)
	end, { P = P, w = 0.12, lenT = 0.045, minLen = 0.4, maxLen = 1.4, life = { 1.4, 1.8 }, acc = V3(0, -40, 0), land = g.Y + 0.06, landFx = 0.75, dots = 16 })
	St.burst(math.floor((if full then 6 else 3) + 8 * W), function()
		return St.box(top, V3(2, 0.2, 1.2)), St.cone(UP, 46) * St.rand(12, 18 + 4 * W)
	end, { P = S, w = 0.1, lenT = 0.045, minLen = 0.35, maxLen = 1.1, life = { 1.4, 1.8 }, acc = V3(0, -40, 0), land = g.Y + 0.06, landFx = 0.75, dots = 16 })
	Kit.after(0.05, function()
		ribbons(top, P, S, W)
	end)
	littlePops(top, cf0, P, S, W, if full then T.pops else math.min(2, T.pops), mine)
	if full then
		Kit.emit(top + V3(0, 5, 0), {
			tex = "svd_glint_b", rate = 9 + 14 * W, dur = SHOW - 0.9, delay = 0.45, box = V3(7, 1.6, 5), life = { 0.9, 1.4 }, size = { 0, 0.42, 0.12, 0.38, 0 }, color = { P.hot, S.main }, le = 0.45, bright = 2.8,
			transp = { 0.1, 0.5, 0.05, 0.4, 1 }, speed = { 0.2, 0.8 }, spread = 180, acc = V3(0, -2.4, 0), drag = 0.8, rot = { 0, 90 }, z = 0.5,
		})
	end
	-- ⑤ 골드면 동전이 튄다(영혼석이면 영혼석)
	if (data.icon == "coin" or data.icon == "gem") and full then
		local holder = Kit.part({ Transparency = 1, Size = V3(1.8, 0.2, 1.2), CFrame = CFrame.new(top) })
		local e = Instance.new("ParticleEmitter")
		e.Enabled = false
		e.Texture = iconOf(data.icon) :: string
		e.Lifetime = NumberRange.new(0.8, 1.15)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.26), NumberSequenceKeypoint.new(0.85, 0.26), NumberSequenceKeypoint.new(1, 0) })
		e.Speed = NumberRange.new(17, 27)
		e.SpreadAngle = Vector2.new(26, 26)
		e.Acceleration = V3(0, -58, 0)
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-420, 420)
		e.LightInfluence = 0.25
		e.Brightness = 1.4
		e.Parent = holder
		if (data.soul or 0) >= 500 then -- 1,000개: 한 번에 톡이 아니라 1.2초 동안 콸콸 쏟아짐
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.85, 0.3), NumberSequenceKeypoint.new(1, 0) })
			e.Speed = NumberRange.new(16, 31)
			e.SpreadAngle = Vector2.new(34, 34)
			e:Emit(26)
			for k = 1, 8 do
				Kit.after(k * 0.15, function()
					e:Emit(11)
					if k % 3 == 0 then
						Sfx.layer("coins", top, { vol = 0.6, pitch = 1 + k * 0.04, mine = mine })
					end
				end)
			end
			Kit.kill(holder, 2.7)
		else
			e:Emit(if data.icon == "gem" then 12 else 22)
			Kit.kill(holder, 1.4)
		end
	end
	-- ⑥ 극악(tier 3): 빛기둥이 한참 서 있고 고리가 두 번 더
	if data.tier >= 3 then
		Sfx.layer("boom", top, { vol = 0.8, mine = mine })
		for i = 0, 2 do
			Kit.after(i * 0.28, function()
				Kit.board("ig_streak", g + V3(0, 6.5, 0), 15 - i * 2, if i == 0 then P.hot else P.main, { life = 0.9, from = 0.75, grow = 1.12, fadeOut = 0.6, bright = 2.6, rot = rng:NextNumber(-3, 3) })
				L.shock(g, P, 8 + i * 2.5, { wind = i == 0, sfx = false })
				Detail.glints(top + V3(0, 3 + i, 0), P, 10, 3.4, { size = 1.5, dur = 0.4 })
			end)
		end
	elseif data.tier == 2 then
		Kit.after(0.12, function()
			Kit.board("ig_streak", g + V3(0, 5, 0), 10, P.main, { life = 0.8, from = 0.75, grow = 1.12, fadeOut = 0.5, bright = 2.4 })
			L.shock(g, P, 7.5, { wind = false, sfx = false })
		end)
	end
end

function BoxClient.start()
	task.delay(8, function() -- 첫 상자가 늦게 보이지 않게 모델·그림을 미리 받아 둠
		local lib = ReplicatedStorage:WaitForChild("VFX", 30)
		local src = lib and lib:WaitForChild("DailyBox", 30)
		if src then
			-- 나올 수 있는 이용권 그림도 한 번 그려 둠(처음 나온 그림이 0.4초쯤 늦게 떴음 — 받기만으로는 안 됨, VfxKit.warm 설명)
			local list = {}
			for _, k in { "coin", "gem", "enhance_up_ticket", "enhance_guard_ticket", "ess_enh_up_ticket", "ess_enh_guard_ticket" } do
				local id = iconOf(k)
				if id then
					table.insert(list, id)
				end
			end
			task.spawn(function()
				pcall(function()
					game:GetService("ContentProvider"):PreloadAsync(list)
				end)
				Kit.warm(list)
			end)
			pcall(function()
				game:GetService("ContentProvider"):PreloadAsync({ src })
			end)
		end
	end)
	Remotes.BoxOpened.OnClientEvent:Connect(function(who, data)
		if typeof(who) ~= "Instance" or type(data) ~= "table" or typeof(data.cf) ~= "CFrame" then
			return
		end
		local ok, err = pcall(play, who, data)
		if not ok then
			warn("[BoxClient]", err)
			if who == Players.LocalPlayer then
				Toast.show("오늘의 상자 · " .. tostring(data.text), "reward")
			end
		end
	end)
end

return BoxClient
