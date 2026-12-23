-- 오늘의 상자 여는 연출 (12-23 사용자 「가방에서 열기 누르면 캐릭터 앞에 땅에 생성돼서 팡 열리는 모션」)
--   모델: ReplicatedStorage.VFX.DailyBox — 트리포 3D(고른 그림 2번)를 블렌더에서 뚜껑·몸통으로 자르고 안을 팜(docs/ART_STYLE.md)
--         모델 기준점 = 바닥 가운데(앞 = 자물쇠 쪽) · Lid 기준점 = 경첩(그대로 돌리면 열림)
--   장면(초): 0 떨어짐 → 0.26 쿵(먼지) → 덜컹 세 번, 점점 세게(틈으로 등급 색이 샘) → 열림(팡) → 나온 것이 떠올라 보였다가 → 내게 빨려 듦 → 상자 사라짐
--   등급(DailyBox tier): 0 꽝 흙금빛 · 1 파랑 · 2 보라 · 3 금빛 기둥. 여는 시각은 Config/DailyBox.OPEN_AT(좋은 것일수록 뜸을 들임, 서버도 같은 값으로 지급)
-- Remotes.BoxOpened(server→client 모두): (연 사람, { cf = 상자 자리, tier, icon, text })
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

local TIER = {
	[0] = { pal = L.PAL.holy, power = 0.55, glow = Color3.fromRGB(255, 214, 140), name = Color3.fromRGB(236, 228, 210) },
	[1] = { pal = L.PAL.arcane, power = 0.75, glow = Color3.fromRGB(110, 160, 255), name = Color3.fromRGB(150, 190, 255) },
	[2] = { pal = L.PAL.void, power = 0.95, glow = Color3.fromRGB(186, 110, 255), name = Color3.fromRGB(206, 160, 255) },
	[3] = { pal = L.PAL.rally, power = 1.2, glow = Color3.fromRGB(255, 190, 70), name = Color3.fromRGB(255, 210, 110) },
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
	return gui, { glow = glow, rays = rays, icon = icon, name = name, stroke = stroke }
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
			local suck = openAt - t
			if suck < 0.16 then -- 열리기 직전 한 번 움츠림
				rx -= (1 - suck / 0.16) * 3
			end
		end
		-- 팡
		if not opened and t >= openAt then
			opened = true
			BoxClient._burst(g, top, front, P, W, T, data, mine)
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
function BoxClient._burst(g: Vector3, top: Vector3, front: Vector3, P, W: number, T, data, mine: boolean)
	local UP = V3(0, 1, 0)
	local full = L.full(mine, g)
	Sfx.layer("boxOpen", top, { vol = 0.8 + W * 0.3, mine = mine })
	Sfx.layer("thump", top, { vol = 0.35 + W * 0.45, mine = mine })
	Sfx.layer("shimmer", top, { vol = 0.45 + W * 0.5, pitch = 1.05 + data.tier * 0.06, mine = mine })
	if data.icon == "coin" then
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
		L.embers(top, P, V3(2.6, 0.4, 1.6), { delay = 0.15, rate = 18 + 22 * W, dur = SHOW - 0.4 })
	end
	-- ⑤ 골드면 동전이 튄다
	if data.icon == "coin" and full then
		local holder = Kit.part({ Transparency = 1, Size = V3(1.8, 0.2, 1.2), CFrame = CFrame.new(top) })
		local e = Instance.new("ParticleEmitter")
		e.Enabled = false
		e.Texture = UIKit.COIN_IMAGE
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
		e:Emit(22)
		Kit.kill(holder, 1.4)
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
