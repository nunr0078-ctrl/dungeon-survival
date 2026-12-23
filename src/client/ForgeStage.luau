-- 강화 무대(12-24, 앞으로 할 것 ②): 화덕 앞 모루에 내 장비를 올려 두고 망치로 친다. 겹(이펙트)은 ForgeFx
--   방은 창을 열 때 내 머리 위 빈자리에 만들고 닫을 때 지운다(종족 창과 같은 방식 — 멀리 두면 불빛이 늦게 켜짐)
--   모형: ReplicatedStorage.VFX.SmithAnvil · SmithHammer — 블렌더로 직접 깎음(원본 문서\DungeonAssets\props\smith_props.blend, 그림 assets/props)
--   쓰는 법: local s = ForgeStage.open({ shift = 가로로 밀 칸 }) → s.setItem(장비) → s.play(결과, { to = 8, numbers = … }, 끝나면) · s.skip() · s.close()
--     결과 = "success" | "fail"(그대로) | "down" | "destroyed" | "guarded"(보호권·보호 보물이 막음)
--   결과는 서버가 먼저 정해 두고 여기서는 보여 주기만 한다(중간에 나가도 안전)
--   박자(사용자 「땅 땅 땅 라스트 땅, 긴장감 있게」): 땅 … 땅(토독) … 땅(토독) … 숨 멎는 동안 높이 듦 … 땅!! → 정적 → 결과
--   건너뛰기: 스페이스 · 클릭 · 탭 — 한 번이면 바로 결과, 결과 중에 한 번 더면 끝
local ContentProvider = game:GetService("ContentProvider")
local ContextActionService = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ArmorTex = require(ReplicatedStorage.Shared.Config.ArmorTex)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local VfxAssets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local Kit = require(script.Parent.VfxKit)
local ForgeFx = require(script.Parent.ForgeFx)
local Settings = require(script.Parent.Settings)
local ScreenFx = require(script.Parent.ScreenFx)

local ForgeStage = {}
local V3 = Vector3.new
local UP = V3(0, 1, 0)
local rgb = Color3.fromRGB
local rng = Random.new()

local FACE_Y = 3.2 -- 모루 윗면 높이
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
	return room, hammer, anvil
end

---------------------------------------------------------------- 장비 올려 두기 — 무엇이든 옆으로 눕힌다(12-24 사용자 「그냥 눕히면 되잖아, 검이나 무기 놓은 것처럼」)
-- 무기·방패·반지: 가장 얇은 쪽이 위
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
-- 방어구: 세로축(Y)이 모루를 따라 눕고 앞면(−Z)이 위. 껍데기라 뚫린 위아래가 양옆을 보게 되어 속이 안 보인다. 카메라 쪽으로 조금 기울임
local LAY = CFrame.fromMatrix(Vector3.zero, V3(0, 0, -1), V3(1, 0, 0), V3(0, -1, 0))
local function lean(deg: number): CFrame
	return CFrame.Angles(math.rad(-deg), 0, 0) * LAY
end

-- 겉 여러 겹(VFX_GUIDE 「질감 층」): 달궈질수록 짙은 붉은 결 → 주황 속빛 → 흰 심지
local SKIN = {
	{ mat = Enum.Material.Neon, k = 1.004, key = "body" },
	{ mat = Enum.Material.ForceField, k = 1.02, key = "rim" },
	{ mat = Enum.Material.ForceField, k = 1.06, key = "aura" },
}

-- 반환: 부품들(기준 = 모루 윗면 가운데에서 본 자리), 두께, 반 길이, 끝(칼끝 쪽 = +1/−1)
local function buildItem(it, room: Instance)
	local out, top, half = {}, 0.2, 0.6
	local function add(src: Instance?, scale: number, rot: CFrame, at: Vector3, tex: string?, bits: string?)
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
		p.Transparency = 0
		p.Size = mesh.Size * scale
		local id = tex and ArmorTex[tex]
		if id then
			p.TextureID = "rbxassetid://" .. id
		end
		-- 기울여 놓은 상자가 실제로 차지하는 높이·길이
		local rx, ry, rz = rot.XVector, rot.YVector, rot.ZVector
		local h = math.abs(rx.Y) * p.Size.X + math.abs(ry.Y) * p.Size.Y + math.abs(rz.Y) * p.Size.Z
		local w = math.abs(rx.X) * p.Size.X + math.abs(ry.X) * p.Size.Y + math.abs(rz.X) * p.Size.Z
		local cf = CFrame.new(at + V3(0, h / 2, 0)) * rot
		p.Parent = room
		local skins = {}
		for _, s in SKIN do
			local q = p:Clone()
			q:ClearAllChildren()
			q.TextureID = ""
			q.Material = s.mat
			q.Size = p.Size * s.k + V3(1, 1, 1) * 0.012
			q.CastShadow = false
			q.Transparency = 1
			q.Parent = room
			skins[s.key] = q
		end
		table.insert(out, { p = p, cf = cf, skins = skins, bits = bits })
		top = math.max(top, at.Y + h)
		half = math.max(half, math.abs(at.X) + w / 2)
		return h, w
	end
	local weapons, armor = ReplicatedStorage:FindFirstChild("Weapons"), ReplicatedStorage:FindFirstChild("Armor")
	local tier = math.clamp(if it.numbers then 6 else (it.tier or 1), 1, 6)
	if it.slot == "weapon" or it.slot == "shield" then
		local kind = if it.slot == "shield" then "shield" else (it.kind or "sword")
		local src = weapons and weapons:FindFirstChild(kind .. "_" .. tier)
		local mesh = src and src:FindFirstChildWhichIsA("MeshPart", true) :: any
		if mesh then
			local long = math.max(mesh.Size.X, mesh.Size.Y, mesh.Size.Z)
			add(src, math.min(1.12, 4.6 / long), CFrame.Angles(0, math.rad(-7), 0) * layFlat(mesh.Size), V3(0.1, 0, 0), nil, kind .. "_t" .. math.ceil(tier / 2))
		end
	elseif armor then
		local base = if it.slot == "ring" then "ring" else it.slot .. "_" .. (if it.heavy then "h" else "l")
		local tex = base .. "_tier" .. tier
		base ..= "_t" .. math.ceil(tier / 2)
		local function piece(tail: string)
			return armor:FindFirstChild(base .. tail) :: any
		end
		if it.slot == "ring" then
			local r = piece("")
			if r then
				add(r, 1.5 / math.max(r.Size.X, r.Size.Y, r.Size.Z), CFrame.Angles(math.rad(-34), 0, 0) * layFlat(r.Size), V3(), tex, base)
			end
		elseif it.slot == "helm" then
			add(piece(""), 1.2, CFrame.Angles(0, math.rad(24), 0), V3(0, 0, 0.1), tex, base)
		elseif it.slot == "armor" then
			add(piece(""), 1.0, lean(12), V3(0, 0, 0.1), tex, base)
		else -- 좌우 한 벌을 앞뒤로 어긋나게 눕힘(손·발 조각은 팔·다리 끝에 이어 붙임)
			local tail = ({ gloves = "H", boots = "S" })[it.slot]
			for i, side in { "_L", "_R" } do
				local z = if i == 1 then -0.42 else 0.72
				local x = if i == 1 then -0.35 else 0.4
				local a, b = piece(side), if tail then piece(side .. tail) else nil
				if a and b then
					local long = (a.Size.Y + b.Size.Y) * 1.05
					-- 장갑: 손 조각이 팔 아래 · 장화: 정강이 조각이 발 위
					local first, second = if it.slot == "boots" then b else a, if it.slot == "boots" then a else b
					add(first, 1.05, lean(10), V3(x + long / 2 - first.Size.Y * 0.525, 0, z), tex, it.slot .. "_" .. (if it.slot == "boots" then "S" else "a"))
					add(second, 1.05, lean(10), V3(x - long / 2 + second.Size.Y * 0.525, 0, z), tex, it.slot .. "_" .. (if it.slot == "boots" then "a" else "H"))
				elseif a then
					add(a, 1.1, lean(10), V3(x, 0, z), tex, it.slot .. "_a")
				end
			end
		end
	end
	return out, top, half
end

---------------------------------------------------------------- 열기
function ForgeStage.open(opts: any?)
	opts = opts or {}
	local player = Players.LocalPlayer
	local cam = Workspace.CurrentCamera
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local R = findSpot(if hrp then hrp.Position else cam.CFrame.Position)
	local room, hammer, anvil = buildRoom(R)
	local anvilAt = anvil.CFrame
	local C = R + V3(0, FACE_Y, 0) -- 모루 윗면 가운데
	local saved = { fov = cam.FieldOfView, type = cam.CameraType }
	local shift = V3(opts.shift or 0, opts.rise or 0, 0) -- 창에 가리지 않게 무대를 옆·위로 미는 칸

	-- 불빛: 앞 위 큰 등(따뜻한 흰빛) · 화덕 불(깜빡임) · 뒤에서 테두리를 잡는 푸른 빛 · 장비에서 나는 빛
	local key = lampAt(room, CFrame.lookAt(R + V3(-3.5, 12.5, -7), C), "SpotLight", { Face = Enum.NormalId.Front, Angle = 34, Range = 30, Brightness = 4, Color = rgb(255, 224, 188), Shadows = true })
	local fill = lampAt(room, CFrame.new(R + V3(1, 6, -10)), "PointLight", { Range = 24, Brightness = 0.45, Color = rgb(255, 196, 150) })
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
	-- 마을 저녁 하늘 색(붉은 주변빛·보정)은 이 방에 안 어울림 → 여는 동안만 중립으로
	local sky = { a = Lighting.Ambient, o = Lighting.OutdoorAmbient }
	Lighting.Ambient, Lighting.OutdoorAmbient = rgb(64, 58, 56), rgb(66, 60, 58)
	local grades = {}
	for _, e in Lighting:GetChildren() do
		if e:IsA("ColorCorrectionEffect") and e ~= cc and e.Enabled and string.find(e.Name, "Grade") then
			e.Enabled = false
			table.insert(grades, e)
		end
	end

	ScreenFx.hold = true
	local self: any = { root = R }
	local parts: { any } = {}
	local thick, half = 0.3, 1
	local bodyK = 1 -- 달궈진 속빛 세기: 넓은 방어구는 약하게(한 색 덩어리로 뭉개지지 않고 무늬가 보이게)
	-- 장면 값(ForgeFx 의 결과가 여기를 바꾸고, 매 프레임 그대로 그린다)
	--   lit 등불 · fire 화덕 · heat 달궈짐 · white 하얗게 · redHeat 붉은 쪽으로 · red/grey 화면 색 · lift·turn·tilt 장비 자세 · dolly 다가감 · sink 처짐 · jitter 떨림 · hide 장비 없음
	--   time 방 안의 시간(0 = 화덕 불도 멎음) · roll 화면 기울기(도)
	local function fresh()
		return { lit = 1, fire = 1, heat = 0, white = 0, redHeat = 0, red = 0, grey = 0, lift = 0, turn = 0, tilt = 0, dolly = 0, sink = 0, jitter = 0, shake = 0, hop = 0, hopV = 0, pulse = 0, hide = false, time = 1, roll = 0 }
	end
	local v: any = fresh()
	local clock = 0

	-- 화덕 불꽃·불씨 입자(세기에 따라 양을 바꿈) · 장비 겉에서 오르는 불씨·불결
	local fireE = {}
	for _, d in room:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			table.insert(fireE, { e = d, rate = d.Rate, size = d.Size })
		end
	end
	local itemE: { ParticleEmitter } = {}

	local ctx: any = { R = R, C = C, half = 1, kick = function(k: number, side: number) end }
	function ctx.cam(): Vector3
		return cam.CFrame.Position
	end
	-- 장비 위 자리: u = −1(손잡이 쪽 = 화면 오른쪽) ~ +1(끝 = 화면 왼쪽)
	function ctx.along(u: number): Vector3
		return C + V3(u * half * 0.92, v.lift + thick * 0.8, -0.05)
	end

	-- 이 장비를 쪼갠 조각들의 제자리(GearBits: 조각마다 Off = 전체 상자 가운데에서의 자리)
	function ctx.pieces(): { any }
		local list = {}
		local lib = ReplicatedStorage:FindFirstChild("GearBits")
		for _, e in parts do
			local set = lib and e.bits and lib:FindFirstChild(e.bits)
			if set then
				local k = e.p.Size / (set:GetAttribute("Full") :: Vector3)
				for _, b in set:GetChildren() do
					table.insert(list, {
						src = b, size = (b :: MeshPart).Size * k, cf = CFrame.new(C) * e.cf * CFrame.new((b:GetAttribute("Off") :: Vector3) * k),
						tex = e.p.TextureID, mat = e.p.Material, col = e.p.Color, wide = bodyK < 1,
					})
				end
			end
		end
		return list
	end

	-- 망치: 화면 오른쪽 앞에서 손잡이가 나옴. 닿는 순간의 자세를 기준으로 손목 둘레를 돌린다
	local D = V3(0.86, 0, 0.51) -- 손 → 머리 방향(월드 +X = 화면 왼쪽)
	local HAND = 2.75 -- 머리에서 손까지
	local axis = D:Cross(UP)
	local baseRot = CFrame.fromMatrix(Vector3.zero, V3(0, -1, 0), D, V3(0, -1, 0):Cross(D)) -- 때리는 면(+X)이 아래
	local function poseHammer(deg: number, off: Vector3, x: number?)
		local hand = C + V3(x or 0, thick + 1.0, 0) - D * HAND + off
		hammer.CFrame = CFrame.new(hand) * CFrame.fromAxisAngle(axis, math.rad(deg)) * CFrame.new(D * HAND) * baseRot * CFrame.new(-hammer.PivotOffset.Position)
	end
	local REST = V3(-9, 2, -5)
	poseHammer(60, REST)

	-- 망치 머리가 지나간 자리: 넓은 번짐 + 가는 결(휘두를 때만)
	local trails = {}
	for _, q in { { 0.5, 0.75, rgb(255, 150, 70), 0.09 }, { 0.12, 0.35, rgb(255, 224, 180), 0.06 } } do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position = hammer.PivotOffset.Position + V3(0.9, 0, -q[1] * 0.7)
		a1.Position = hammer.PivotOffset.Position + V3(0.9, 0, q[1] * 0.7)
		a0.Parent, a1.Parent = hammer, hammer
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1, tr.Lifetime, tr.MinLength, tr.FaceCamera = a0, a1, q[4], 0.05, true
		tr.Color = ColorSequence.new(q[3])
		tr.Transparency = NumberSequence.new(q[2], 1)
		tr.LightEmission, tr.LightInfluence, tr.Brightness = 0.4, 0, 1.6
		tr.Enabled = false
		tr.Parent = hammer
		table.insert(trails, tr)
	end

	-- 치는 맛(12-24 사용자 「화면이 너무 정적이네, 조금 흔들리게」 → 「너무 흔들린다, 반 정도, 멀미 나면 안 돼」)
	--   맞을 때마다 카메라를 용수철로 툭 친다: y 위아래 · x 옆 · r 기울기(도) · z 화각(도, 음수 = 확대) · a 모루 들썩
	--   멀미는 기울기와 느린 일렁임에서 온다 → 기울기는 아주 조금, 한두 번 만에 멈추게(DAMP), 평소 일렁임은 거의 없음
	local spring = { y = { 0, 0, 20 }, x = { 0, 0, 18 }, r = { 0, 0, 18 }, z = { 0, 0, 18 }, a = { 0, 0, 30 } } -- { 자리, 빠르기, 떨림 빠르기 }
	local DAMP = 0.42
	local function kick(k: number, side: number)
		spring.a[2] -= 3 * k -- 모루·장비가 받침째 들썩(카메라가 아니라 물건이 움직여서 멀미 없음)
		if Settings.get("shake") == false then -- 설정 「화면 흔들림」 끔
			return
		end
		spring.y[2] -= 2.4 * k -- 눌렸다 튀어 오름
		spring.x[2] += 0.5 * k * side
		spring.r[2] += 7 * k * side
		spring.z[2] -= 26 * k
	end
	ctx.kick = kick
	local function swing(dt: number)
		for _, s in spring do
			local n = math.clamp(math.ceil(dt / 0.008), 1, 12)
			for _ = 1, n do
				local h = dt / n
				s[2] += (-s[3] * s[3] * s[1] - 2 * DAMP * s[3] * s[2]) * h
				s[1] += s[2] * h
			end
		end
	end

	local COLD, EMBER, HOT, WHITE = rgb(120, 18, 6), rgb(255, 66, 10), rgb(255, 124, 34), rgb(255, 232, 204)
	local CRIM = rgb(236, 30, 16)
	local function drawItem()
		local j = v.jitter
		local shiftJ = if j > 0 then V3(math.noise(clock * 47, 1), math.noise(clock * 53, 5) * 0.6, math.noise(clock * 41, 9)) * j * 4 else Vector3.zero
		local base = CFrame.new(C + V3(0, math.max(0, v.hop) + v.lift + spring.a[1] * 0.5, 0) + shiftJ)
		if v.lift > 0.001 or v.tilt ~= 0 then -- 떠오를 땐 카메라 쪽으로 살짝 세워 보여 줌
			base = base * CFrame.new(0, thick / 2, 0) * CFrame.Angles(math.rad(-34 * math.min(1, v.lift)), 0, math.rad(v.tilt)) * CFrame.Angles(0, math.rad(v.turn), 0) * CFrame.new(0, -thick / 2, 0)
		end
		local h, w = v.heat, v.white
		local col = COLD:Lerp(EMBER, math.min(1, h * 1.6)):Lerp(HOT, math.max(0, h - 0.6) / 0.4):Lerp(CRIM, v.redHeat * 0.8):Lerp(WHITE, w)
		local rim = EMBER:Lerp(HOT, h):Lerp(CRIM, v.redHeat):Lerp(WHITE, w * 0.7)
		local breath = 1 + 0.12 * math.noise(clock * 6, 2) * h
		for _, e in parts do
			local cf = base * e.cf
			e.p.CFrame = cf
			e.p.Transparency = if v.hide then 1 else 0
			for key, q in e.skins do
				q.CFrame = cf
				if key == "body" then
					q.Color = col
					q.Transparency = if v.hide then 1 else 1 - math.clamp((0.52 * h * breath + 0.42 * w) * bodyK, 0, 0.94)
				elseif key == "rim" then
					q.Color = rim
					q.Transparency = if v.hide then 1 else 1 - math.clamp(1.1 * h * breath + w, 0, 1)
				else
					q.Color = rim
					q.Transparency = if v.hide then 1 else 1 - math.clamp((h - 0.35) * 0.8 + w * 0.6, 0, 0.8)
				end
			end
		end
	end

	-- 다가감·처짐·기울기는 뚝뚝 끊기지 않게 따라간다(끊기면 흔들림처럼 느껴짐)
	local soft = { dolly = 0, sink = 0, roll = 0 }
	local function aim()
		local s = if Settings.get("shake") == false then 0 else v.shake
		local sx, sy = math.noise(clock * 31, 1) * s, math.noise(clock * 29, 7) * s
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = FOV + spring.z[1]
		local hx, hy = math.noise(clock * 0.4, 21) * 0.03 * v.time, math.noise(clock * 0.35, 33) * 0.025 * v.time -- 거의 안 느껴지는 숨결
		local pos, look = R + CAM_POS - shift, R + CAM_LOOK - shift - V3(0, soft.sink, 0)
		cam.CFrame = CFrame.lookAt(pos:Lerp(look, soft.dolly), look) * CFrame.new(sx * 0.6 + hx + spring.x[1], sy * 0.6 + hy + spring.y[1], 0) * CFrame.Angles(math.rad(sy * 1.6), math.rad(sx * 1.6), math.rad(sx * 0.6 + soft.roll + spring.r[1]))
	end

	local play: any = nil -- 지금 하는 연출
	local function finish()
		local done = play and play.done
		if play and play.info.cleanup then -- 되감던 시간은 꼭 되돌림
			play.info.cleanup()
		end
		play = nil
		ContextActionService:UnbindAction("ForgeSkip")
		if done then
			done()
		end
	end
	local function step(dt: number)
		clock += dt
		swing(dt)
		for key, now in soft do
			soft[key] = now + (v[key] - now) * (1 - math.exp(-11 * dt))
		end
		anvil.CFrame = anvilAt + V3(0, spring.a[1] * 0.5, 0)
		aim() -- 연출이 화면 자리를 잴 때 기본 카메라 값이 아니라 이 방 카메라를 보게 먼저 맞춤
		if play then
			if play.hold > 0 then -- 타격 정지: 장면은 멈추고 불똥만 난다
				play.hold -= dt
			else
				play.t += dt
				local ok, err = pcall(play.fn, play.t, dt)
				if not ok then
					warn("[ForgeStage]", err)
					finish()
				end
			end
		end
		if v.hop > 0 or v.hopV > 0 then -- 통통 튐
			v.hopV -= 26 * dt
			v.hop = math.max(0, v.hop + v.hopV * dt)
			if v.hop == 0 then
				v.hopV = if v.hopV < -2 then -v.hopV * 0.28 else 0
			end
		end
		drawItem()
		v.pulse *= math.exp(-14 * dt)
		local lit, fireK = v.lit, v.fire
		local flick = 0.86 + 0.1 * math.noise(clock * 7, 3) + 0.08 * math.noise(clock * 17, 9)
		glow.Brightness = v.heat * 0.9 + v.white * 2.4 + v.pulse
		glow.Range = 9 + 5 * v.white
		glow.Color = rgb(255, 120, 40):Lerp(rgb(255, 40, 20), v.redHeat):Lerp(rgb(255, 224, 170), v.white)
		fireL.Brightness = 1.7 * flick * (0.1 + 0.9 * fireK)
		key.Brightness, fill.Brightness, rim.Brightness = 4.4 * lit, 0.45 * lit, 1.6 * (0.45 + 0.55 * lit)
		for _, e in fireE do
			e.e.Rate = e.rate * (0.25 + 0.75 * fireK)
			e.e.TimeScale = math.clamp(0.6 + 0.4 * fireK, 0.4, 1) * v.time
		end
		for i, e in itemE do
			e.Enabled = not v.hide and v.heat + v.white > 0.12
			e.Rate = (if i == 1 then 34 else 12) * math.clamp(v.heat + v.white * 0.5, 0, 1.2)
		end
		local dark = math.clamp(1 - lit, 0, 1)
		cc.Brightness = 0.035 - 0.17 * dark
		cc.Contrast = 0.12 + 0.1 * dark
		cc.Saturation = -0.06 - 0.2 * dark - 0.45 * v.grey + 0.2 * v.red
		cc.TintColor = rgb(250, 248, 255):Lerp(rgb(255, 176, 160), math.clamp(v.red * 0.6, 0, 1)):Lerp(rgb(226, 230, 236), v.grey * 0.7)
		v.shake *= math.exp(-11 * dt)
		aim()
	end
	RunService:BindToRenderStep("ForgeStageCam", Enum.RenderPriority.Camera.Value + 5, step)

	local holder: Model? = nil
	function self.setItem(it: any?)
		if holder then
			holder:Destroy()
			holder = nil
		end
		table.clear(itemE)
		parts, thick, half = {}, 0.3, 1
		v = fresh()
		self.item = it
		if it then
			local m = Instance.new("Model")
			m.Name = "ForgeItem"
			m.Parent = room
			holder = m
			parts, thick, half = buildItem(it, m)
			bodyK = if it.slot == "weapon" or it.slot == "ring" then 1 else 0.55
			-- 겉에서 오르는 불씨·불결은 가장 긴 조각에서
			local host = nil
			for _, e in parts do
				if not host or e.p.Size.Magnitude > host.Size.Magnitude then
					host = e.p
				end
			end
			if host then
				for i, tex in { "svd_dot", "sv_flame" } do
					local a = VfxAssets.tex[tex]
					local e = Instance.new("ParticleEmitter")
					e.Texture = a.id
					if a.grid then
						e.FlipbookLayout = (Enum.ParticleFlipbookLayout :: any)["Grid" .. a.grid .. "x" .. a.grid]
						e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
					end
					e.Enabled, e.LightInfluence, e.LightEmission = false, 0, 0.6
					e.Lifetime = if i == 1 then NumberRange.new(0.6, 1.3) else NumberRange.new(0.28, 0.5)
					e.Size = if i == 1 then Kit.seq({ 0.03, 0.05, 0 }) else Kit.seq({ 0.12, 0.26, 0.1 })
					e.Speed = NumberRange.new(0.1, 0.7)
					e.SpreadAngle = Vector2.new(180, 180)
					e.Acceleration = V3(0, if i == 1 then 2 else 3.4, 0)
					e.Color = Kit.cseq({ rgb(255, 214, 140), rgb(255, 104, 24) })
					e.Brightness = if i == 1 then 3 else 1.6
					e.Transparency = if i == 1 then Kit.seq({ 0.1, 0.6, 0.1, 1 }) else Kit.seq({ 0.6, 0.45, 1 })
					e.Parent = host
					table.insert(itemE, e)
				end
			end
			drawItem()
			-- 깨지는 순간 늦지 않게: 조각을 아주 작게 줄여 모루 속에 숨겨 둔다(화면 안에 있어야 모형을 미리 받음 — PreloadAsync 만으로는 0.7초 늦었음)
			for _, b in ctx.pieces() do
				local w = b.src:Clone()
				w.Size, w.CFrame, w.TextureID = b.size * 0.03, CFrame.new(C - V3(0, 0.4, 0)), b.tex
				w.Parent = m
			end
		end
		ctx.half = half
		ctx.tint = it and (if it.numbers then Equipment.NUMBERS_COLOR else (Equipment.TIERS[it.tier or 1] or Equipment.TIERS[1]).color) or nil
	end

	-- 결과(kind)와 { to = 새 단계, numbers = 넘버스면 } → 처음부터 끝까지
	function self.play(kind: string, info: any, done: (() -> ())?)
		local res = ForgeFx.results[kind] or ForgeFx.results.fail
		info = table.clone(info or {})
		local big = (info.to or 1) >= 10 or info.numbers ~= nil
		info.big = big
		info.tail = if big then res.tailBig or res.tail else res.tail
		-- 칠 때마다 다른 자리를 친다(장비 길이에 맞춰)
		local spread = math.min(1.1, half * 0.5)
		local beats = if big
			then { { 0.7, 0.8 }, { 1.45, -0.7 }, { 2.15, 0.35 }, { 2.8, -0.25 }, { 4.55, 0 } }
			else { { 0.62, 0.75 }, { 1.37, -0.65 }, { 2.1, 0.3 }, { 3.35, 0 } }
		local n = #beats
		local last = beats[n][1]
		local T = last + (if big then 1.0 else 0.62)
		local hit, stage = 0, "hit"
		local shaken = v.shake
		v = fresh()
		v.shake = shaken
		local me: any = { t = 0, hold = 0, done = done, T = T, jump = false, info = info }
		local function alive(): boolean
			return play == me and not me.jump and stage ~= "result"
		end
		me.fn = function(t: number, _dt: number)
			if me.jump and stage ~= "result" then -- 건너뛰기: 남은 망치질 없이 바로 결과
				hit, stage, t, me.t = n, "hush", T, T
				poseHammer(60, REST)
				v.heat = 1
			end
			local nxt = beats[hit + 1]
			if nxt then
				local prevT = if hit > 0 then beats[hit][1] else -0.1
				local prevX = if hit > 0 then beats[hit][2] * spread else nxt[2] * spread
				local x1 = nxt[2] * spread
				local span, s = nxt[1] - prevT, t - prevT
				local final = hit + 1 == n
				local fall = if final then 0.075 else 0.09
				local peak = if final then 104 else 62 + 6 * hit
				local deg, off = 0, Vector3.zero
				local u = math.clamp((s - 0.22) / (span - fall - 0.22), 0, 1)
				local ease = 1 - (1 - u) ^ (if final then 1.9 else 2.6)
				if s >= span - fall then
					local q = math.clamp((s - (span - fall)) / fall, 0, 1)
					deg = peak * (1 - q * q * q)
				elseif hit > 0 and s < 0.22 then -- 맞고 → 되튐 → 톡 닿음
					deg = if s < 0.05 then 0 else 13 * math.sin(math.clamp((s - 0.05) / 0.15, 0, 1) * math.pi)
				else
					deg = peak * ease
				end
				if hit == 0 then
					off = REST:Lerp(Vector3.zero, 1 - (1 - math.clamp(t / (nxt[1] - fall), 0, 1)) ^ 3)
				elseif final then -- 높이, 뒤로, 부들부들
					local tremble = math.max(0, u - 0.45) * 0.05
					off = V3(-0.5 * ease + math.noise(clock * 38, 3) * tremble, 1.25 * ease + math.noise(clock * 43, 8) * tremble, -0.35 * ease) * (if s >= span - fall then 1 - ((s - (span - fall)) / fall) ^ 2 else 1)
				else
					off = V3(0, deg / 60 * 0.45, 0)
				end
				for _, tr in trails do
					tr.Enabled = s >= span - fall - 0.02
				end
				poseHammer(deg, off, prevX + (x1 - prevX) * ease)
				if hit > 0 and not me["tap" .. hit] and s >= 0.2 then
					me["tap" .. hit] = true
					if hit >= 2 and not final or hit == 2 then
						ForgeFx.tap(C + V3(prevX, thick, 0))
						v.shake += 0.03
						kick(0.15, if prevX > 0 then -1 else 1)
					end
				end
				if final then -- 숨 멎는 동안: 불빛이 가라앉고 다가간다
					if not me.brace and s > 0.24 then
						me.brace = true
						ForgeFx.brace(ctx, span - fall - 0.24, alive)
					end
					v.lit = 1 - 0.68 * u
					v.fire = 1 - 0.55 * u
					v.dolly = 0.03 + 0.12 * u * u
					v.jitter = 0.003 * u
					v.heat = 0.62 + 0.1 * math.sin(clock * (5 + 9 * u))
				else
					v.dolly += (0.015 * hit + 0.01 - v.dolly) * math.min(1, _dt * 5)
					v.heat = math.max(0, v.heat - _dt * 0.1)
				end
				if t >= nxt[1] then
					hit += 1
					poseHammer(0, Vector3.zero, x1)
					local k = if final then 1.15 else 0.82 + 0.09 * hit
					v.heat = if final then 1 else math.min(0.7, v.heat + 0.62 / (n - 1))
					v.pulse = if final then 5 else 2.4
					v.hopV = (if final then 2.4 else 1.3) * k
					v.shake += if final then 0.48 else 0.11 * k
					kick(if final then 1.9 else 0.72 * k, if x1 > 0 then 1 else -1)
					ForgeFx.strike(ctx, C + V3(x1, thick, 0), { i = hit, k = k, last = final, big = big })
					me.hold = if final then 0.1 else 0.03
					if final then
						v.white, v.lit, v.fire = 1, 1.6, 1.5
					end
				end
			else
				local s = math.max(0, t - last - 0.07)
				local u = math.min(1, s / 0.45)
				poseHammer(76 * (1 - (1 - u) ^ 2), REST * (u * u))
				for _, tr in trails do
					tr.Enabled = false
				end
			end
			if stage == "hit" and hit == n and t > last + 0.1 then
				stage = "hush"
				ForgeFx.hush(ctx, T - t, alive)
			end
			if stage == "hush" then
				local u = math.clamp((t - last - 0.1) / (T - last - 0.1), 0, 1)
				local e = math.min(1, u * 3.2)
				v.lit = 1.35 + (0.12 - 1.35) * e
				v.fire = 1.5 + (0.14 - 1.5) * e
				v.heat = 1
				v.white = 0.95 - 0.35 * e + 0.28 * u + 0.1 * math.sin(u * math.pi * (if big then 6 else 4))
				v.dolly = 0.1 + 0.09 * u
				v.jitter = 0.006 * u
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
					local gone = v.hide and kind == "destroyed"
					v = fresh()
					v.hide = gone
					finish()
				end
			end
		end
		play = me
		-- 스페이스(점프로 새지 않게 먹음)·클릭·탭 = 건너뛰기
		ContextActionService:BindActionAtPriority("ForgeSkip", function(_, state)
			if state == Enum.UserInputState.Begin then
				self.skip()
			end
			return Enum.ContextActionResult.Sink
		end, false, 3000, Enum.KeyCode.Space, Enum.UserInputType.MouseButton1, Enum.UserInputType.Touch, Enum.KeyCode.ButtonA)
	end

	-- 한 번 더 누르면 바로 결과, 결과 중에 또 누르면 끝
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

	function self.setShift(x: number, y: number?)
		shift = V3(x, y or 0, 0)
	end

	function self.close()
		RunService:UnbindFromRenderStep("ForgeStageCam")
		ContextActionService:UnbindAction("ForgeSkip")
		if play and play.info.cleanup then
			play.info.cleanup()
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

-- 처음 열 때 모루·망치·소리 그림이 늦지 않게 미리 받아 둠(대장간 창을 여는 쪽에서 부름)
function ForgeStage.warm(items: { any }?)
	task.spawn(function()
		local list: { any } = {}
		local lib = ReplicatedStorage:FindFirstChild("VFX")
		for _, n in { "SmithAnvil", "SmithHammer" } do
			table.insert(list, lib and lib:FindFirstChild(n))
		end
		for _, it in items or {} do
			local kind = if it.slot == "shield" then "shield" else it.kind
			local w = kind and ReplicatedStorage.Weapons:FindFirstChild(kind .. "_" .. (if it.numbers then 6 else it.tier or 1))
			if w then
				table.insert(list, w)
			end
		end
		pcall(function()
			ContentProvider:PreloadAsync(list)
		end)
	end)
end

return ForgeStage
