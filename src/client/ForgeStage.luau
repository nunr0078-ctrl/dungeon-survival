-- 강화 무대(12-24, 앞으로 할 것 ②): 화덕 앞 모루에 내 장비를 올려 두고 망치로 친다
--   방은 창을 열 때 내 머리 위 빈자리에 만들고 닫을 때 지운다(종족 창과 같은 방식 — 멀리 두면 불빛이 늦게 켜짐)
--   모형: ReplicatedStorage.VFX.SmithAnvil · SmithHammer — 블렌더로 직접 깎음(원본 문서\DungeonAssets\props\smith_props.blend, 그림 assets/props)
--   쓰는 법: local s = ForgeStage.open({ shift = 가로로 밀 칸 }) → s.setItem(장비) → s.play("success", { to = 8 }, 끝나면) · s.skip() · s.close()
--   결과는 서버가 먼저 정해 두고 여기서는 보여 주기만 한다(중간에 나가도 안전)
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local UITheme = require(ReplicatedStorage.Shared.Config.UITheme)
local VfxAssets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local Kit = require(script.Parent.VfxKit)
local L = require(script.Parent.VfxLayers)
local Detail = require(script.Parent.VfxDetail)
local St = require(script.Parent.VfxStreak)
local Sfx = require(script.Parent.Sfx)
local GearUI = require(script.Parent.GearUI)
local BoxClient = require(script.Parent.BoxClient)

local ForgeStage = {}
local V3 = Vector3.new
local UP = V3(0, 1, 0)
local rgb = Color3.fromRGB
local rng = Random.new()

local FACE_Y = 3.2 -- 모루 윗면 높이
-- 성공 빛깔: 밝게 겹치면 샛노랗게 타서, 붉은 쪽으로 눌러 둔 금빛 두 가지
local GOLD = { hot = rgb(255, 216, 150), main = rgb(255, 138, 40), deep = rgb(214, 80, 16), dark = rgb(46, 28, 14), dust = rgb(214, 184, 140), rock = rgb(110, 88, 66) }
local PALE = { hot = rgb(255, 242, 220), main = rgb(255, 190, 112), deep = rgb(226, 130, 56), dark = rgb(56, 42, 26), dust = rgb(226, 208, 176), rock = rgb(140, 122, 96) }
local CAM_POS, CAM_LOOK, FOV = V3(0, 6.9, -10.2), V3(0, 3.7, 0), 34
local FORGE = V3(5.2, 0, 7.4) -- 화덕 자리(화면 왼쪽 뒤)

---------------------------------------------------------------- 방
local function findSpot(from: Vector3): Vector3
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Players.LocalPlayer.Character :: Instance }
	for _, up in { 70, 100, 130, -80 } do
		local at = V3(from.X, from.Y + up, from.Z)
		if #Workspace:GetPartBoundsInBox(CFrame.new(at + V3(0, 10, -2)), V3(38, 24, 40), params) == 0 then
			return at
		end
	end
	return from + V3(0, 70, 0)
end

local function lampAt(room: Instance, cf: CFrame, class: string, props): any
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency, p.Size, p.CFrame = 1, V3(0.2, 0.2, 0.2), cf
	local l: any = Instance.new(class)
	for k, v in props do
		l[k] = v
	end
	l.Parent = p
	p.Parent = room
	return l
end

local function buildRoom(R: Vector3)
	local room = Instance.new("Model")
	room.Name = "ForgeRoom"
	local function part(size: Vector3, pos: Vector3, color: Color3, mat: Enum.Material, rot: CFrame?)
		local x = Instance.new("Part")
		x.Anchored, x.CanCollide, x.CanQuery, x.CanTouch = true, false, false, false
		x.Size, x.CFrame, x.Color, x.Material = size, CFrame.new(R + pos) * (rot or CFrame.new()), color, mat
		x.Parent = room
		return x
	end
	local stone, wall, beam = rgb(62, 56, 54), rgb(58, 52, 51), rgb(58, 40, 30)
	part(V3(40, 1, 34), V3(0, -0.5, 0), stone, Enum.Material.Cobblestone)
	part(V3(40, 24, 1), V3(0, 12, 11), wall, Enum.Material.Slate)
	part(V3(1, 24, 34), V3(-16, 12, 0), wall, Enum.Material.Slate)
	part(V3(1, 24, 34), V3(16, 12, 0), wall, Enum.Material.Slate)
	part(V3(40, 24, 1), V3(0, 12, -16), wall, Enum.Material.Brick)
	part(V3(40, 1, 34), V3(0, 17, 0), rgb(30, 22, 18), Enum.Material.Wood)
	for _, x in { -11, -1.5, 12 } do -- 벽 기둥
		part(V3(1.3, 17, 1.2), V3(x, 8.5, 10.2), beam, Enum.Material.Wood)
	end
	part(V3(34, 1.2, 1.1), V3(0, 9.6, 10.1), beam, Enum.Material.Wood)
	-- 마을 볼그림 자리의 화덕·물통·장작을 그대로 빌려 옴
	local plaza = Workspace:FindFirstChild("Plaza")
	local scenes = plaza and plaza:FindFirstChild("NpcScenes")
	local smith = scenes and scenes:FindFirstChild("Smith")
	local function prop(name: string, pos: Vector3, yaw: number)
		local src = smith and smith:FindFirstChild(name)
		if src and src:IsA("BasePart") then
			local c = src:Clone()
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch = true, false, false, false
			c.CFrame = CFrame.new(R + pos + V3(0, c.Size.Y / 2, 0)) * CFrame.Angles(0, math.rad(yaw), 0)
			c.Parent = room
		end
	end
	prop("forge", FORGE, 0)
	prop("quenchtub", V3(-6.4, 0, 6.6), 20)
	prop("firewood", V3(-10.6, 0, 8), -10)
	local lib = ReplicatedStorage:WaitForChild("VFX")
	local anvil = lib.SmithAnvil:FindFirstChildWhichIsA("MeshPart"):Clone()
	anvil.Anchored, anvil.CanCollide, anvil.CanQuery, anvil.CanTouch = true, false, false, false
	anvil.CFrame = CFrame.new(R) * CFrame.new(-anvil.PivotOffset.Position) -- 가져온 모형의 기준축이 뒤집혀 있어 자리만 씀
	anvil.Parent = room
	local hammer = lib.SmithHammer:FindFirstChildWhichIsA("MeshPart"):Clone()
	hammer.Anchored, hammer.CanCollide, hammer.CanQuery, hammer.CanTouch = true, false, false, false
	hammer.CastShadow = true
	hammer.Parent = room
	-- 화덕 불: 이어지는 불꽃 + 불씨
	local fire = Instance.new("Part")
	fire.Anchored, fire.CanCollide, fire.CanQuery, fire.CanTouch, fire.Transparency = true, false, false, false, 1
	fire.Size, fire.Position = V3(2.4, 0.2, 1.2), R + FORGE + V3(0.75, 2.2, -0.5)
	local function em(tex: string, props)
		local a = VfxAssets.tex[tex]
		local e = Instance.new("ParticleEmitter")
		e.Texture = a.id
		if a.grid then
			e.FlipbookLayout = (Enum.ParticleFlipbookLayout :: any)["Grid" .. a.grid .. "x" .. a.grid]
			e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		end
		e.LightInfluence = 0
		for k, v in props do
			(e :: any)[k] = v
		end
		e.Parent = fire
		return e
	end
	em("sv_flame", { Rate = 16, Lifetime = NumberRange.new(0.5, 0.85), Size = Kit.seq({ 0.7, 1.15, 0.7 }), Speed = NumberRange.new(1.2, 2.6), SpreadAngle = Vector2.new(10, 10), Color = Kit.cseq({ rgb(255, 214, 130), rgb(255, 120, 30) }), LightEmission = 0.5, Brightness = 2.2, Transparency = Kit.seq({ 0.6, 0.1, 0.2, 1 }) })
	em("svd_dot", { Rate = 9, Lifetime = NumberRange.new(1.2, 2.4), Size = Kit.seq({ 0.05, 0.04, 0 }), Speed = NumberRange.new(1.5, 3.4), SpreadAngle = Vector2.new(28, 28), Color = Kit.cseq({ rgb(255, 200, 110), rgb(255, 110, 30) }), LightEmission = 0.6, Brightness = 3, Acceleration = V3(-0.4, 0.6, -0.5), Transparency = Kit.seq({ 0.1, 0.6, 0.1, 0.7, 1 }) })
	fire.Parent = room
	room.Parent = Workspace
	return room, hammer
end

---------------------------------------------------------------- 장비 올려 두기
-- 가장 얇은 쪽이 위를 보게 눕힌다(무기·방패·반지). 갑옷은 등을 대고 눕고, 투구·장화는 서 있다
local function layFlat(size: Vector3): CFrame
	local v = { size.X, size.Y, size.Z }
	local long, thin = 1, 1
	for i = 2, 3 do
		if v[i] > v[long] then
			long = i
		end
		if v[i] < v[thin] then
			thin = i
		end
	end
	if long == thin then
		thin = long % 3 + 1
	end
	local mid = 6 - long - thin
	local col = {}
	col[long], col[thin], col[mid] = V3(1, 0, 0), V3(0, -1, 0), V3(0, 0, 1) -- 방패 앞면(−X)이 위로
	if col[1]:Cross(col[2]):Dot(col[3]) < 0 then
		col[mid] = -col[mid]
	end
	return CFrame.fromMatrix(Vector3.zero, col[1], col[2], col[3])
end

local BACK = CFrame.fromMatrix(Vector3.zero, V3(1, 0, 0), V3(0, 0, 1), V3(0, -1, 0)) -- 앞(−Z)이 위, 머리 쪽이 안쪽

-- 반환: 부품들(기준 = 모루 윗면 가운데에서 본 자리), 두께
local function buildItem(it, room: Instance): ({ { p: BasePart, cf: CFrame } }, number)
	local out, top = {}, 0.3
	local function add(src: Instance?, scale: number, rot: CFrame, at: Vector3)
		local mesh = src and (if src:IsA("BasePart") then src else src:FindFirstChildWhichIsA("MeshPart", true)) :: any
		if not mesh then
			return
		end
		local p = mesh:Clone()
		for _, c in p:GetChildren() do
			if not c:IsA("SurfaceAppearance") then
				c:Destroy()
			end
		end
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, true
		p.Size = mesh.Size * scale
		local s = rot:VectorToWorldSpace(p.Size)
		local h = math.abs(s.Y)
		local cf = CFrame.new(at + V3(0, h / 2, 0)) * rot
		p.Parent = room
		table.insert(out, { p = p, cf = cf })
		top = math.max(top, at.Y + h)
		return h
	end
	local weapons, armor = ReplicatedStorage:FindFirstChild("Weapons"), ReplicatedStorage:FindFirstChild("Armor")
	local tier = math.clamp(if it.numbers then 6 else (it.tier or 1), 1, 6)
	if it.slot == "weapon" or it.slot == "shield" then
		local kind = if it.slot == "shield" then "shield" else (it.kind or "sword")
		local src = weapons and weapons:FindFirstChild(kind .. "_" .. tier)
		local mesh = src and src:FindFirstChildWhichIsA("MeshPart", true) :: any
		if mesh then
			local long = math.max(mesh.Size.X, mesh.Size.Y, mesh.Size.Z)
			add(src, math.min(1.12, 4.6 / long), CFrame.Angles(0, math.rad(-7), 0) * layFlat(mesh.Size), V3(0.1, 0, 0))
		end
	elseif armor then
		local base = if it.slot == "ring" then "ring" else it.slot .. "_" .. (if it.heavy then "h" else "l")
		base ..= "_t" .. math.ceil(tier / 2)
		if it.slot == "ring" then
			local r = armor:FindFirstChild(base) :: any
			if r then
				add(r, 1.5 / math.max(r.Size.X, r.Size.Y, r.Size.Z), CFrame.Angles(math.rad(-28), 0, 0) * layFlat(r.Size), V3())
			end
		elseif it.slot == "helm" then
			add(armor:FindFirstChild(base), 1.25, CFrame.Angles(0, math.rad(14), 0), V3())
		elseif it.slot == "armor" then
			add(armor:FindFirstChild(base), 1.05, BACK, V3())
		else -- 좌우 한 벌: 팔·다리 조각 + 손·정강이 조각을 이어 놓음
			local tail = ({ gloves = "H", boots = "S" })[it.slot]
			for i, side in { "_L", "_R" } do
				local x = if i == 1 then -0.75 else 0.75
				local a = armor:FindFirstChild(base .. side)
				if it.slot == "boots" then
					local turn = CFrame.Angles(0, math.rad(if i == 1 then -16 else 16), 0)
					local h = add(a, 1.1, turn, V3(x, 0, 0)) or 0
					add(armor:FindFirstChild(base .. side .. tail), 1.1, turn, V3(x, h * 0.86, 0))
				else
					add(a, 1.1, BACK, V3(x, 0, 0.45))
					if tail then
						add(armor:FindFirstChild(base .. side .. tail), 1.1, BACK, V3(x, 0, -0.55))
					end
				end
			end
		end
	end
	return out, top
end

---------------------------------------------------------------- 결과 숫자(+8): 화면에 쾅 찍힘
local function slamNumber(gui: ScreenGui, at: Vector3, n: number, W: number, life: number)
	local cam = Workspace.CurrentCamera
	local p = cam:WorldToViewportPoint(at)
	local col = GearUI.levelColor(n)
	local box = Instance.new("Frame")
	box.BackgroundTransparency = 1
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromOffset(p.X, p.Y)
	box.Size = UDim2.fromOffset(10, 10)
	box.Parent = gui
	local function img(tex: string, size: number, color: Color3, tr: number, z: number)
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency = 1
		i.AnchorPoint = Vector2.new(0.5, 0.5)
		i.Position = UDim2.fromScale(0.5, 0.5)
		i.Size = UDim2.fromOffset(size, size)
		i.Image = VfxAssets.tex[tex].id
		i.ImageColor3 = color
		i.ImageTransparency = tr
		i.ZIndex = z
		i.Parent = box
		return i
	end
	local glow = img("glow", 330, rgb(255, 150, 60), 0.55, 1)
	local rays = img("svd_rays", 300, rgb(255, 176, 86), 0.45, 2)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.Size = UDim2.fromOffset(600, 200)
	t.FontFace = UITheme.Heavy
	t.Text = "+" .. n
	t.TextSize = 100 -- 로블록스 글자 크기 한도 → 더 큰 건 BIG 배율로
	t.TextColor3 = Color3.new(1, 1, 1)
	t.ZIndex = 4
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, col:Lerp(Color3.new(1, 1, 1), 0.75)), ColorSequenceKeypoint.new(0.5, col:Lerp(Color3.new(1, 1, 1), 0.2)), ColorSequenceKeypoint.new(1, col:Lerp(rgb(120, 50, 10), 0.35)) })
	g.Parent = t
	local st = Instance.new("UIStroke")
	st.Thickness = 5
	st.Color = rgb(34, 18, 8)
	st.Parent = t
	local BIG = (1.45 + 0.3 * W) * math.clamp(cam.ViewportSize.Y / 800, 0.6, 1.5)
	local sc = Instance.new("UIScale")
	sc.Parent = box
	t.Parent = box
	Kit.run(life, function(_, s)
		local u = math.min(1, s / 0.12)
		sc.Scale = BIG * if u < 1 then 2.4 - 1.48 * u * u else 1 - 0.08 * math.exp(-9 * (s - 0.12)) * math.cos(30 * (s - 0.12))
		local a = math.clamp(s / 0.06, 0, 1) * math.clamp((life - s) / 0.3, 0, 1)
		t.TextTransparency = 1 - a
		st.Transparency = 1 - a
		local b = math.clamp((s - 0.1) / 0.08, 0, 1) * math.clamp((life - s) / 0.4, 0, 1)
		glow.ImageTransparency = 1 - 0.5 * b
		rays.ImageTransparency = 1 - (0.35 + 0.15 * W) * b
		rays.Rotation = s * 26
		box.Position = UDim2.fromOffset(p.X, p.Y - math.max(0, s - (life - 0.35)) * 90)
	end, function()
		box:Destroy()
	end)
end

---------------------------------------------------------------- 열기
function ForgeStage.open(opts: any?)
	opts = opts or {}
	local player = Players.LocalPlayer
	local cam = Workspace.CurrentCamera
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local R = findSpot(if hrp then hrp.Position else cam.CFrame.Position)
	local room, hammer = buildRoom(R)
	local C = R + V3(0, FACE_Y, 0) -- 모루 윗면 가운데
	local saved = { fov = cam.FieldOfView, type = cam.CameraType }
	local shift = V3(opts.shift or 0, opts.rise or 0, 0) -- 창에 가리지 않게 무대를 옆·위로 미는 칸

	-- 불빛: 앞 위 큰 등(따뜻한 흰빛) · 화덕 불(깜빡임) · 뒤에서 테두리를 잡는 푸른 빛 · 장비에서 나는 빛
	local key = lampAt(room, CFrame.lookAt(R + V3(-3.5, 12.5, -7), C), "SpotLight", { Face = Enum.NormalId.Front, Angle = 34, Range = 30, Brightness = 4, Color = rgb(255, 224, 188), Shadows = true })
	local fill = lampAt(room, CFrame.new(R + V3(1, 6, -10)), "PointLight", { Range = 20, Brightness = 0.28, Color = rgb(255, 196, 150) })
	local fireL = lampAt(room, CFrame.new(R + FORGE + V3(0, 3.6, -2)), "PointLight", { Range = 17, Brightness = 1.5, Color = rgb(255, 128, 48), Shadows = false })
	local rim = lampAt(room, CFrame.lookAt(R + V3(-7, 9, 8), C), "SpotLight", { Face = Enum.NormalId.Front, Angle = 50, Range = 26, Brightness = 1.6, Color = rgb(140, 170, 255) })
	local glow = lampAt(room, CFrame.new(C + V3(0, 0.9, -0.4)), "PointLight", { Range = 9, Brightness = 0, Color = rgb(255, 170, 70) })
	local dof = Instance.new("DepthOfFieldEffect")
	dof.Name = "ForgeDof"
	dof.FocusDistance = (CAM_POS - V3(0, FACE_Y, 0)).Magnitude
	dof.InFocusRadius = 5
	dof.NearIntensity = 0
	dof.FarIntensity = 0.32
	dof.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect") -- 마을 저녁 하늘의 붉은 기를 누르고, 정적 때 화면을 가라앉힌다
	cc.Name = "ForgeCC"
	cc.TintColor = rgb(236, 238, 255)
	cc.Parent = Lighting

	local gui = Instance.new("ScreenGui")
	gui.Name = "ForgeStageFx"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = opts.order or 60
	gui.Parent = player:WaitForChild("PlayerGui")

	-- 장비 둘레로 번지는 빛(모루 위 가운데에 붙은 그림)
	local haloAt = Instance.new("Attachment")
	haloAt.WorldPosition = C + V3(0, 0.4, 0.5)
	haloAt.Parent = Workspace.Terrain
	local haloGui = Instance.new("BillboardGui")
	haloGui.Size = UDim2.fromScale(7.4, 3.6)
	haloGui.LightInfluence = 0
	haloGui.Brightness = 1.6
	haloGui.Adornee = haloAt
	haloGui.Parent = haloAt
	local halo = Instance.new("ImageLabel")
	halo.BackgroundTransparency = 1
	halo.Size = UDim2.fromScale(1, 1)
	halo.Image = VfxAssets.tex.glow.id
	halo.ImageTransparency = 1
	halo.Parent = haloGui

	local self: any = { root = R, gui = gui }
	local parts: { { p: BasePart, cf: CFrame } } = {}
	local thick = 0.3
	local hl: Highlight? = nil
	-- 장면이 움직이는 값들(매 프레임 여기서 읽어 그림)
	local lit, heat, white, hop, hopV, lift, turn, dolly, shake = 1, 0, 0, 0, 0, 0, 0, 0, 0
	local clock = 0

	-- 망치: 화면 오른쪽 앞에서 손잡이가 나옴. 닿는 순간의 자세를 기준으로 손목 둘레를 돌린다
	local D = V3(0.86, 0, 0.51) -- 손 → 머리 방향(월드 +X = 화면 왼쪽)
	local HAND = 2.75 -- 머리에서 손까지
	local axis = D:Cross(UP)
	local baseRot = CFrame.fromMatrix(Vector3.zero, V3(0, -1, 0), D, V3(0, -1, 0):Cross(D)) -- 때리는 면(+X)이 아래
	local function poseHammer(deg: number, off: Vector3)
		local head0 = C + V3(0, thick + 1.0, 0)
		local hand = head0 - D * HAND + off
		hammer.CFrame = CFrame.new(hand) * CFrame.fromAxisAngle(axis, math.rad(deg)) * CFrame.new(D * HAND) * baseRot * CFrame.new(-hammer.PivotOffset.Position)
	end
	local REST = V3(-9, 2, -5)
	poseHammer(60, REST)

	local function placeItem()
		haloAt.WorldPosition = C + V3(0, 0.35 + lift, 0.6)
		local base = CFrame.new(C + V3(0, math.max(0, hop) + lift, 0))
		if lift > 0.001 then -- 떠오를 땐 카메라 쪽으로 살짝 세워 보여 줌
			base = CFrame.new(C + V3(0, lift + thick / 2, 0)) * CFrame.Angles(math.rad(-34 * math.min(1, lift)), 0, 0) * CFrame.Angles(0, math.rad(turn), 0) * CFrame.new(0, -thick / 2, 0)
		end
		for _, e in parts do
			e.p.CFrame = base * e.cf
		end
	end

	local play: any = nil -- 지금 하는 연출
	local function aim()
		local sx, sy = math.noise(clock * 31, 1) * shake, math.noise(clock * 29, 7) * shake
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = FOV
		local pos, look = R + CAM_POS - shift, R + CAM_LOOK - shift
		cam.CFrame = CFrame.lookAt(pos:Lerp(look, dolly), look) * CFrame.new(sx * 0.6, sy * 0.6, 0) * CFrame.Angles(math.rad(sy * 1.6), math.rad(sx * 1.6), math.rad(sx * 1.2))
	end
	local function step(dt: number)
		clock += dt
		aim() -- 연출이 화면 자리를 잴 때(숫자·터짐) 기본 카메라 값이 아니라 이 방 카메라를 보게 먼저 맞춤
		if play then
			play.t += dt
			local ok, err = pcall(play.fn, play.t, dt)
			if not ok then
				warn("[ForgeStage]", err)
				local d = play.done
				play = nil
				if d then
					d()
				end
			end
		end
		-- 통통 튐
		if hop > 0 or hopV > 0 then
			hopV -= 26 * dt
			hop = math.max(0, hop + hopV * dt)
			if hop == 0 then
				hopV = 0
			end
		end
		placeItem()
		if hl then
			hl.FillColor = rgb(255, 84, 16):Lerp(rgb(255, 186, 84), heat):Lerp(rgb(255, 244, 214), white)
			hl.FillTransparency = 1 - 0.42 * heat - 0.24 * white
		end
		glow.Brightness = heat * 1.1 + white * 2.4
		glow.Color = rgb(255, 120, 40):Lerp(rgb(255, 220, 150), white)
		local flick = 0.86 + 0.1 * math.noise(clock * 7, 3) + 0.08 * math.noise(clock * 17, 9)
		fireL.Brightness = 1.7 * flick * (0.12 + 0.88 * math.min(1, lit))
		key.Brightness, fill.Brightness, rim.Brightness = 4 * lit, 0.28 * lit, 1.6 * (0.5 + 0.5 * lit)
		cc.Brightness = 0.02 - 0.16 * math.clamp(1 - lit, 0, 1)
		cc.Contrast = 0.04 + 0.1 * math.clamp(1 - lit, 0, 1)
		cc.Saturation = -0.16 - 0.25 * math.clamp(1 - lit, 0, 1)
		halo.ImageTransparency = 1 - math.clamp(heat * 0.34 + white * 0.5, 0, 0.8)
		halo.ImageColor3 = rgb(255, 110, 30):Lerp(rgb(255, 206, 120), white)
		shake *= math.exp(-9 * dt)
		aim()
	end
	RunService:BindToRenderStep("ForgeStageCam", Enum.RenderPriority.Camera.Value + 5, step)

	function self.setItem(it: any?)
		for _, e in parts do
			e.p:Destroy()
		end
		if hl then
			hl:Destroy()
			hl = nil
		end
		parts, thick, heat, white, lift, hop = {}, 0.3, 0, 0, 0, 0
		if it then
			local holder = Instance.new("Model")
			holder.Name = "ForgeItem"
			holder.Parent = room
			parts, thick = buildItem(it, holder)
			local h = Instance.new("Highlight")
			h.Adornee = holder
			h.OutlineTransparency = 1
			h.FillTransparency = 1
			h.DepthMode = Enum.HighlightDepthMode.Occluded
			h.Parent = holder
			hl = h
			placeItem()
		end
	end

	-- 한 번 내리칠 때(i 번째, 모두 n 번)
	local function strike(i: number, n: number, big: boolean)
		local u = i / n
		local k = 0.75 + 0.45 * u + (if big then 0.15 else 0)
		local at = C + V3(0, thick, 0)
		local P = L.PAL.steel
		heat = math.min(1, heat + 1 / n)
		hopV, shake = 1.6 * k, shake + 0.16 * k
		Sfx.layer("metal", at, { vol = 0.75 + 0.35 * u, pitch = 0.92 + 0.12 * i, gap = 0.01 })
		Sfx.layer("thump", at, { vol = 0.25 + 0.3 * u, pitch = 1.25, gap = 0.01 })
		-- 불똥: 모루 면을 따라 옆으로 납작하게 퍼지는 것 + 위로 튀는 것 + 앞으로 튀는 굵은 몇 가닥
		St.burst(math.floor(24 * k), function()
			local a = rng:NextNumber(0, 6.28)
			return at + V3(math.cos(a) * 0.3, 0.05, math.sin(a) * 0.3), V3(math.cos(a), rng:NextNumber(0.08, 0.55), math.sin(a) * 0.55 + 0.1) * rng:NextNumber(10, 25) * k
		end, { P = P, w = 0.042, glow = 0.8, lenT = 0.06, minLen = 0.3, maxLen = 1.5, life = { 0.16, 0.38 }, drag = 2.4, acc = V3(0, -34, 0), dots = 10, land = R.Y + 0.05, landFx = 0.3 })
		St.burst(math.floor(14 * k), function()
			return at, St.cone((UP + V3(0, 0, 0.12)).Unit, 46) * rng:NextNumber(8, 20) * k
		end, { P = L.PAL.rally, w = 0.05, glow = 0.85, lenT = 0.055, minLen = 0.3, maxLen = 1.3, life = { 0.4, 0.8 }, acc = V3(0, -38, 0), dots = 18, land = R.Y + 0.05, landFx = 0.8 })
		Detail.needles(at, UP, P, math.floor(8 * k), { spread = 78, speed = 34 * k, k = 0.5 })
		-- 닿은 자리 번쩍
		Kit.emit(at, { tex = "svd_star", n = 1, life = 0.09, size = { 1, 3.4 * k, 0.6 }, color = P.hot, le = 0.45, bright = 3, rot = { 0, 90 }, z = 2 })
		Kit.emit(at, { tex = "svd_lines", n = 1, delay = 0.015, life = 0.16, size = { 1.2 * k, 4.4 * k }, color = P.main, le = 0.4, bright = 2.4, rot = { 0, 360 }, transp = { 0.05, 0.35, 1 }, z = 1.5 })
		Detail.ring(at + V3(0, 0.05, 0), UP, P, 2.1 * k, { life = 0.2 })
		Kit.flash(at + V3(0, 0.7, -0.4), P.main, 9, 0.07 + 0.03 * u, 2.2 * k)
		-- 떠오르는 잔불씨
		Kit.emit(at, { tex = "svd_dot", n = math.floor(9 * k), box = V3(2.2, 0.2, 0.9), life = { 0.6, 1.2 }, size = { 0.05, 0.09, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3, speed = { 0.8, 3 }, spread = 40, acc = V3(0, 1.8, 0), drag = 1, transp = { 0.1, 0.6, 0.1, 0.7, 1 }, z = 1 })
	end

	-- 성공: 금빛 폭발 + 숫자 쾅
	local function success(info, big: boolean)
		local W = if big then 1.15 else 0.8
		local at = C + V3(0, thick + 0.5, 0)
		local P, S = GOLD, PALE
		local away = (UP + V3(0, 0, 0.22)).Unit -- 카메라 코앞으로 날아드는 가닥이 없게 안쪽으로 기울임
		local face = CFrame.lookAt(at, V3(cam.CFrame.Position.X, at.Y, cam.CFrame.Position.Z))
		shake += 0.34 * W
		Sfx.layer("thump", at, { vol = 0.8 * W, gap = 0.01 })
		Sfx.layer("metal", at, { vol = 1, pitch = 1.5, gap = 0.01 })
		Sfx.layer("shimmer", at, { vol = 0.9 * W, pitch = 1.05 + (info.to or 1) * 0.015, gap = 0.01 })
		if big then
			Sfx.layer("boom", at, { vol = 0.7 })
		end
		L.impact(at, P, 0.55 + 0.2 * W, 1) -- 크게 하면 덩어리에 장비가 묻힘 → 크기는 불똥·고리·빛줄기로
		Kit.emit(at, { tex = "svd_star", n = 1, life = 0.14, size = { 2, 8 * W, 1 }, color = P.hot, le = 0.3, bright = 2, rot = { 0, 0 }, z = 2 })
		Kit.emit(at, { tex = "svd_lines", n = 1, delay = 0.02, life = 0.26, size = { 3, 11 * W }, color = P.main, le = 0.2, bright = 1.8, rot = { 0, 360 }, transp = { 0.1, 0.45, 1 }, z = 1 })
		L.distort(at, P, 5 + 3 * W, 0.3, 0.75)
		Detail.ring(at, UP, P, 4.2 + 3 * W, { life = 0.36 })
		Kit.after(0.08, function()
			Detail.ring(at + V3(0, 1.1, 0), UP, S, 2.8 + 2 * W, { life = 0.42, bright = 2 })
		end)
		Detail.ring(R + V3(0, 0.08, 0), UP, P, 6 + 3 * W, { life = 0.55, bright = 1.5 })
		Detail.needles(at, away, P, math.floor(16 + 14 * W), { spread = 62, speed = 40 + 20 * W, k = 0.8 })
		St.burst(math.floor(18 + 16 * W), function()
			return at, St.cone(away, 40) * St.rand(11, 19 + 5 * W)
		end, { P = P, w = 0.06, lenT = 0.05, minLen = 0.35, maxLen = 1.4, life = { 0.9, 1.5 }, acc = V3(0, -30, 0), land = R.Y + 0.05, landFx = 0.8, dots = 16 })
		St.burst(math.floor(8 + 8 * W), function()
			return at, St.cone(away, 56) * St.rand(9, 16)
		end, { P = S, w = 0.055, lenT = 0.05, minLen = 0.3, maxLen = 1.1, life = { 0.9, 1.5 }, acc = V3(0, -30, 0), land = R.Y + 0.05, landFx = 0.8, dots = 14 })
		Detail.glints(at + V3(0, 0.8, 0), P, math.floor(9 + 8 * W), 2 + W, { size = 1, dur = 0.6 })
		Detail.motes(at, UP, P, math.floor(14 + 10 * W), { k = 0.8, clumps = 2 })
		BoxClient.fx.fan(at, face, P, S, W * 0.8, 1.5)
		Kit.after(0.05, function()
			BoxClient.fx.ribbons(at, P, S, W * 0.7)
		end)
		BoxClient.fx.pops(at, face, P, S, W * 0.7, if big then 6 else 3, true)
		Kit.emit(at + V3(0, 3.6, 0), {
			tex = "svd_glint_b", rate = 12 + 14 * W, dur = 0.9, delay = 0.3, box = V3(7, 1.4, 4), life = { 0.8, 1.3 }, size = { 0, 0.4, 0.12, 0.36, 0 }, color = { P.hot, S.main }, le = 0.45, bright = 2.8,
			transp = { 0.1, 0.5, 0.05, 0.4, 1 }, speed = { 0.2, 0.8 }, spread = 180, acc = V3(0, -2.4, 0), drag = 0.8, rot = { 0, 90 }, z = 0.5,
		})
		slamNumber(gui, C + V3(0, 2.5, 0), info.to or 1, W, if big then 2 else 1.55)
	end

	-- kind: 지금은 "success" 하나. info = { to = 새 단계, numbers }
	function self.play(kind: string, info: any, done: (() -> ())?)
		local big = (info.to or 1) >= 10 or info.numbers ~= nil
		local beats = if big then { 0.44, 0.80, 1.12, 1.40, 1.64 } else { 0.40, 0.74, 1.04 }
		local last = beats[#beats]
		local T = last + (if big then 1.0 else 0.5) -- 결과가 나오는 때(정적이 끝나는 때)
		local tail = if big then 2.3 else 1.8
		local n, hit, stage = #beats, 0, "hit"
		heat, white, lift, turn, dolly, lit = 0, 0, 0, 0, 0, 1
		play = {
			t = 0, done = done, T = T,
			fn = function(t: number)
				if play.jump and stage ~= "result" then -- 건너뛰기: 남은 망치질 없이 바로 결과
					hit, stage, t, play.t = n, "hush", T, T
				end
				if t < T then
					dolly = 0.05 * math.min(1, t / 0.3) + 0.012 * hit
				end
				-- 망치
				local nxt = beats[hit + 1]
				if nxt then
					local prev = beats[hit] or -0.2
					local span = nxt - prev
					local s = t - prev
					local fall = 0.085
					local peak = 58 + 7 * hit
					local deg
					if s < 0.045 and hit > 0 then
						deg = 0
					elseif s < span - fall then
						local u = (s - 0.045) / (span - fall - 0.045)
						deg = peak * (1 - (1 - math.clamp(u, 0, 1)) ^ 2.4)
					else
						local u = math.clamp((s - (span - fall)) / fall, 0, 1)
						deg = peak * (1 - u * u)
					end
					local off = if hit == 0 then REST:Lerp(Vector3.zero, 1 - (1 - math.clamp((t) / (nxt - fall), 0, 1)) ^ 3) else V3(0, deg / 60 * 0.5, 0)
					poseHammer(deg, off)
					if t >= nxt then
						hit += 1
						poseHammer(0, Vector3.zero)
						strike(hit, n, big)
					end
				else
					local s = math.max(0, t - last - 0.06)
					local u = math.min(1, s / 0.4)
					poseHammer(70 * (1 - (1 - u) ^ 2), REST * (u * u))
				end
				-- 정적: 불이 가라앉고 장비만 안에서부터 빛남
				if stage == "hit" and t > last + 0.08 then
					stage = "hush"
					local at = C + V3(0, thick + 0.2, 0)
					local len = T - t
					Sfx.layer(if big then "anticDeep" else "antic", at, { lead = math.min(len, 0.95), vol = 1.2 })
					Kit.emit(at, { tex = "svd_dot", rate = if big then 70 else 60, dur = math.max(0.05, len - 0.25), shape = "Sphere", style = "Surface", inout = "Inward", box = V3(6, 6, 6), life = { 0.28, 0.4 }, size = { 0.05, 0.13, 0 }, color = { L.PAL.holy.hot, L.PAL.rally.main }, le = 0.6, bright = 3, speed = { 7, 9 }, z = 1 })
					Kit.after(math.max(0, len - 0.16), function()
						if play and play.t < T + 0.05 then
							L.converge(at, L.PAL.rally, 3, 16)
						end
					end)
				end
				if stage == "hush" then
					local u = math.clamp((t - last - 0.08) / (T - last - 0.08), 0, 1)
					lit = 1 - 0.82 * math.min(1, u * 3)
					local beat = 0.5 + 0.5 * math.sin(u * math.pi * (if big then 6 else 3) - 1.57)
					white = u * u * 0.9 + beat * 0.12
					dolly = 0.09 + 0.09 * u
					if t >= T then
						stage = "result"
						success(info, big)
					end
				end
				if stage == "result" then
					local s = t - T
					lit = 1 + 0.9 * math.exp(-4.5 * s)
					white = math.exp(-3.2 * s)
					heat = math.max(0, 1 - s / 1.1)
					dolly = 0.02 + 0.16 * math.exp(-7 * s)
					local up = 1 - math.exp(-9 * s) * math.cos(8 * s)
					local down = math.clamp((s - (tail - 0.45)) / 0.4, 0, 1)
					lift = 1.05 * up * (1 - down * down * (3 - 2 * down))
					turn = math.sin(s * 2.2) * 9 * (1 - down)
					if s >= tail then
						lift, turn, white, heat, lit, dolly = 0, 0, 0, 0, 1, 0
						play = nil
						if done then
							done()
						end
					end
				end
			end,
		}
	end

	-- 한 번 더 누르면 바로 결과
	function self.skip()
		if play and play.t < play.T - 0.05 then
			play.jump = true
		end
	end

	function self.busy(): boolean
		return play ~= nil
	end

	function self.setShift(x: number, y: number?)
		shift = V3(x, y or 0, 0)
	end

	function self.close()
		RunService:UnbindFromRenderStep("ForgeStageCam")
		play = nil
		dof:Destroy()
		cc:Destroy()
		gui:Destroy()
		haloAt:Destroy()
		room:Destroy()
		cam.FieldOfView = saved.fov
		cam.CameraType = Enum.CameraType.Custom
	end
	return self
end

return ForgeStage
