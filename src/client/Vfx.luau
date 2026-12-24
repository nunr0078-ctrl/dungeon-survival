-- 전투 이펙트 (12-06 1차 → 12-11 2차)
--   2차(12-11): 폭발·바닥 충격파·광선·장판·먼지를 「그림 입자 + 평면 플립북 + 3D 조각」으로 다시 만듦(VfxKit · VfxFx)
--     1차 사용자 평가: 기본 공격(베기·타격)은 괜찮음 → 그대로 둠 / 덩어리(공·네모)로 만든 폭발·고리·먼지는 망함 → 전부 바꿈
--   원칙: 빛은 첫 프레임에 꽉 찼다가 서서히 말고 뚝 끊긴다 · 색은 흰 속 → 본색 → 어두운 끝 3단
--   서버 CombatEvent(slash·burst·disc·beam·zone·dmg)를 CombatClient가 받아 여기로 넘긴다. el(속성)이 없으면 색으로 짐작(VfxFx.element)
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent.Settings)
local Assets = require(game:GetService("ReplicatedStorage").Shared.Config.VfxAssets)
local Kit = require(script.Parent.VfxKit)
local Detail = require(script.Parent.VfxDetail) -- 12-18 디테일 층(작고 또렷한 것 여러 겹)
local Skin = require(script.Parent.VfxSkin) -- 12-18 질감 층(메시 한 겹 금지)
local Fx = require(script.Parent.VfxFx)
local Layers = require(script.Parent.VfxLayers) -- 12-12: 베기·타격도 §11 색 묶음으로
local LX = require(script.Parent.VfxLX) -- 12-17 LX 팩 부품(색만 돌린 그림)
local Sfx = require(script.Parent.Sfx)
local ScreenFx = require(script.Parent.ScreenFx)
local WeaponMarks = require(game:GetService("ReplicatedStorage").Shared.WeaponMarks) -- 12-14 무기 표시점(docs/WEAPON_SPEC.md)

local Vfx = {}
Vfx.Fx = Fx
Vfx.Kit = Kit
Vfx.LX = LX
LX.preload()

local WHITE = Color3.new(1, 1, 1)
local rng = Random.new()

local fxFolder = Kit.folder

local function part(props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	if props.Color then -- 전체 톤(VfxKit.TONE)
		p.Color = Kit.tone(props.Color)
	end
	p.Parent = fxFolder()
	return p
end

-- 길쭉한 타원체(불꽃 줄기·섬광): 크기를 축마다 따로 줄 수 있는 공
local function ellipsoid(props): Part
	local p = part(props)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

local function tween(o: Instance, t: number, goal, style: Enum.EasingStyle?, dir: Enum.EasingDirection?, delay: number?)
	if typeof(goal.Color) == "Color3" then
		goal = table.clone(goal)
		goal.Color = Kit.tone(goal.Color)
	end
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, 0, false, delay or 0), goal)
	tw:Play()
	return tw
end

-- 번쩍: 꽉 찬 빛이 dur 뒤 그대로 꺼진다(서서히 줄지 않음)
local function flash(pos: Vector3, color: Color3, range: number, dur: number)
	local p = part({ Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(pos) })
	local l = Instance.new("PointLight")
	l.Color = Kit.tone(color)
	l.Range = math.min(range, 40)
	l.Brightness = 3
	l.Shadows = false
	l.Parent = p
	Debris:AddItem(p, dur)
end

---------------------------------------------------------------- 베기
-- 12-12 밤 v2(스타일 바이블 §11): 네온 조각 호 → IlluGen 결 텍스처 잔상 두 겹(본색 몸통 + 흰 심지) + 불티. 색은 VfxLayers 묶음
-- style(12-11, 애니메이션 방향에 맞춤): "r2l" 오른쪽→왼쪽 · "l2r" 왼쪽→오른쪽 · "diag" 왼 위→오른 아래 사선 · "chop" 위→아래 내려찍기 · 없으면 번갈아
-- pal: 색 묶음(없으면 color 에 가장 가까운 묶음)
local sweepFlip = false
---------------------------------------------------------------- 도적 손맛(12-12 밤 v4, 사용자: 「도적 베기가 전사랑 겹친다」)
-- 전사 = 넓은 초승달 결 + 땅 충격(무겁게). 도적 = 가는 칼금 + 그림자 잔상 + 뒤늦게 갈라지는 칼금(빠르고 날카롭게). §11.9
-- 칼금: 카메라를 보는 판에 가는 선이 그어졌다 가늘어지며 사라짐. along = 선이 그어지는 방향(월드), 머리가 그쪽으로 감
local CUT_SIGN = 1
function Vfx.cut(center: Vector3, along: Vector3, len: number, P, o)
	o = o or {}
	if along.Magnitude < 0.01 then
		return
	end
	local function go()
		local cam = Workspace.CurrentCamera
		local d = if cam then cam.CFrame:VectorToObjectSpace(along.Unit) else along.Unit
		local rot = math.deg(math.atan2(-d.Y, d.X)) * CUT_SIGN
		local life = o.life or 0.3
		local size = len * 1.09 -- 그림 속 선이 칸의 92%
		-- 12-16 사용자 「전사 느낌으로 통일, ForgeGUI 로 만든 건 다 빼고」 → ForgeGUI 결(fg_cut·fg_thrust) 분기 삭제. 모든 직업이 같은 IlluGen 칼금
		Kit.board("ig_cut_glow", center, size, o.glow or P.main, { life = life * 1.2, flip = true, rot = rot, bright = o.gb or 2.2, double = true })
		Kit.board("ig_cut", center, size, P.hot, { life = life, flip = true, rot = rot, bright = o.cb or 4, double = true, z = 1 })
	end
	if o.delay and o.delay > 0 then
		Kit.after(o.delay, go)
	else
		go()
	end
end

-- 찌르기 번쩍: 날 끝 자리에 세로로 선 고리(앞으로 퍼짐) + 앞으로 짧은 칼금 + 앞으로 튀는 불티
function Vfx.stab(at: Vector3, dir: Vector3, P, k: number)
	local perp = CFrame.lookAt(at, at + dir) * CFrame.Angles(math.rad(-90), 0, 0)
	Kit.plane("ig_ring", perp, 5 * k, P.hot, { life = 0.18, from = 0.15, grow = 1, fadeOut = 0.11, bright = 3, double = true })
	Kit.plane("ig_ring", perp * CFrame.new(0, 0.5, 0), 3.8 * k, P.main, { life = 0.3, from = 0.2, grow = 1, fadeOut = 0.18, bright = 2.4, double = true, t0 = 0.15 })
	Kit.board("flare", at, 3 * k, P.hot, { life = 0.07, fadeOut = 0.05, bright = 3, double = true })
	Vfx.cut(at - dir * 1.2 * k, dir + Vector3.new(0, 0.12, 0), 3.2 * k, P, { life = 0.18 })
	Layers.sparks(at, P, math.floor(8 * k), 30 * k, { dir = "Front", spread = { 22, 22 }, acc = Vector3.new(0, -30, 0), life = { 0.15, 0.32 } })
end

-- 뒤늦게 갈라지는 칼금: 칼이 지나간 뒤 그 자리에 n 줄이 차례로 「쫙」 — 도적 마무리·큰 기술의 표시
function Vfx.lateCuts(center: Vector3, n: number, size: number, P, o)
	o = o or {}
	local base = o.delay or 0.1
	local step = o.step or 0.045
	for i = 1, n do
		Kit.after(base + (i - 1) * step, function()
			local a = rng:NextNumber(0, math.pi * 2)
			local along = Vector3.new(math.cos(a), math.sin(a) * 0.8, math.sin(a + 1.3) * 0.4)
			local c = center + Vector3.new(rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.5, 0.5)) * size * 0.25
			Vfx.cut(c, along, size * rng:NextNumber(0.75, 1.05), P, { life = 0.2 })
			Kit.board("flare", c, size * 0.3, P.main, { life = 0.06, fadeOut = 0.05, bright = 2, double = true })
			Layers.sparks(c, P, 3, 18, { spread = { 80, 80 }, life = { 0.12, 0.25 } })
			if o.sfx ~= false then
				Sfx.layer("metal", c, { vol = 0.22, pitch = 1.7 + i * 0.08, gap = 0.02, mine = o.mine })
			end
		end)
	end
end

-- 그림자 잔상: 캐릭터 겉모습을 짙은 빛 덩어리로 한 장 떠서 life 초 동안 사라지게. at = 다른 자리에 뜰 때(그 자리의 몸 기준 CFrame)
local ghostCount = 0
function Vfx.ghost(ch: Model?, color: Color3, life: number, at: CFrame?, o)
	if not ch or not ch.Parent or ghostCount >= 6 or Settings.get("lowFx") then
		return
	end
	o = o or {}
	local pivot = ch:GetPivot()
	local m = Instance.new("Model")
	m.Name = "Ghost"
	local col = Kit.tone(color)
	for _, p in ch:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 0.9 and p.Size.Magnitude < 12 then
			local ok, c = pcall(function()
				return p:Clone()
			end)
			if ok and c then
				for _, k in c:GetChildren() do
					if not k:IsA("DataModelMesh") then
						k:Destroy()
					end
				end
				c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow, c.Massless = true, false, false, false, false, true
				c.Material = Enum.Material.ForceField -- v5: 분홍 덩어리처럼 보이던 Neon 대신 일렁이는 막(잔상답게)
				c.Color = col
				c.Transparency = o.t0 or 0.55
				if c:IsA("MeshPart") then
					c.TextureID = ""
				end
				c.CFrame = if at then at * pivot:ToObjectSpace(p.CFrame) else p.CFrame
				c.Parent = m
				Kit.tween(c, life, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end
		end
	end
	m.Parent = Kit.folder()
	ghostCount += 1
	task.delay(life + 0.05, function()
		ghostCount -= 1
		m:Destroy()
	end)
	return m
end

-- 도적 평타 모양(Anims.basic.Rogue 의 fx): cut_r2l · cut_l2r · stab · cut_fin
-- 12-13 새벽 v10(사용자 「너무 휘황찬란, 담백해야 — 별처럼 반짝이는 게 너무 많다, 톤은 진하게」):
--   몸통보다 조금 긴 진보라 칼금 한 줄 + 칼 방향 빗살 몇 개만. 별·반짝이·겹선·절정 빛은 뺐다(전사 v3 수준의 절제).
--   진짜 맞은 느낌은 Vfx.hit → Layers.impact 「담백」 짜임(번쩍 하나 + 빗살 + 그림자 연기)이 맡는다.
local function rogueBasic(pos: Vector3, flat: Vector3, range: number, big: boolean, style: string, P): boolean
	-- 반환 true = 여기서 다 그림(찌르기). false = 이어서 전사 초승달 결(Vfx.slash 아래)을 그림
	local right = flat:Cross(Vector3.yAxis).Unit
	local up = Vector3.yAxis
	local c = pos + flat * math.clamp(range * 0.42, 2, 4) + up * 0.5
	local len = math.clamp(range * 1.1, 5, 7.5)
	if style == "stab" then -- 찌르기: 날 끝 앞에 세로 고리 + 번쩍 + 앞으로 가는 칼금 + 불티(Vfx.stab) + 앞으로 쓸리는 바람선
		local at = c + flat * 0.8
		Vfx.stab(at, flat, P, if big then 1.2 else 0.95)
		local pn = Layers.palName(P)
		if pn and LX.has(pn) then -- 12-17 찌른 자리 별·불티(LX)
			LX.burst(at, if big then 0.38 else 0.3, P, pn, { light = not big, amt = 0.5, zb = 1.5, tint = P.hot, tk = Detail.tk() })
		end
		Kit.emit(CFrame.lookAt(at - flat, at), {
			tex = "windline", n = 2, box = Vector3.new(0.6, 0.6, 1), life = { 0.1, 0.16 }, size = { 2.2, 3.2 }, color = P.hot, bright = 1.4, le = 0.5,
			transp = { 0.5, 1 }, dir = "Front", speed = { 14, 22 }, spread = 6, orient = "VelocityParallel", rot = { 90, 90 },
		})
		return true
	end
	-- 12-17 4차(사용자 「전에 것도 괜찮았는데 다 새로 하니까 별로 — 전에 것 위에 얹어서 잘 섞어」): 예전 도적 칼금 줄·늦게 갈라지는 줄 되살림 + 그 위에 LX 칼금(아래 Vfx.slash)
	if style == "cut_r2l" or style == "cut_l2r" then -- 초승달 결 위에 칼날 방향 가는 칼금 한 줄
		local s = if style == "cut_r2l" then -1 else 1
		local along = right * s + up * (if s < 0 then -0.28 else 0.22)
		Vfx.cut(c, along, len, P, { gb = 1.8, cb = 3, life = 0.22, delay = 0.02 })
		return false
	end
	-- cut_fin: 사선 큰 결(아래) + 같은 방향 칼금 + 뒤늦게 갈라지는 칼금 두 줄
	local along = -right - up * 0.85
	Vfx.cut(c + up * 0.4, along, len * 1.25, P, { life = 0.28, gb = 2, cb = 3.2, delay = 0.02 })
	Vfx.lateCuts(c, 2, len * 0.7, P, { delay = 0.12, step = 0.06 })
	return false
end

-- 12-16 방패로 치기: 베는 호 대신 방패 면이 닿는 자리에 둔탁한 충격(앞을 보고 선 충격 테 + 번쩍 + 불티). slam = 마무리 내려찍기(바닥 균열·흙먼지 — 충격파는 서버 disc fin 이 따로 옴)
local function shieldBash(pos: Vector3, flat: Vector3, range: number, big: boolean, slam: boolean, P, rich: boolean?)
	local reach = math.clamp(range * 0.42, 2.2, 4)
	if slam then
		local g = Kit.ground(pos + flat * reach + Vector3.new(0, 2, 0), 9)
		if g then
			Kit.board("flare", g + Vector3.new(0, 1, 0), 6.5, P.hot, { life = 0.1, fadeOut = 0.07, bright = 3, double = true })
			Kit.board("burst_star", g + Vector3.new(0, 0.9, 0), 6, P.main, { life = 0.18, flip = true, bright = 3, double = true })
			Layers.crack(g, P, 7, nil, { grow = 0.16, life = 0.75, bright = 3.4, scarLife = 2 })
			Layers.dustSkirt(g, P, 0.7, if rich then 6 else 4, { r0 = 1 })
			Layers.sparks(g + Vector3.new(0, 0.5, 0), P, 14, 28)
			if rich then
				Kit.rocks(g, 2.6, 5, P.rock)
			end
		end
		return
	end
	local c = pos + Vector3.new(0, 0.7, 0) + flat * reach
	local ringCf = CFrame.lookAt(c, c + flat) * CFrame.Angles(math.rad(-90), 0, 0) -- 판의 법선(+Y)이 앞을 보게 세움
	local s = if big then 5.6 else 4.4
	Kit.plane("ig_ring", ringCf, s, P.hot, { life = 0.2, from = 0.25, grow = 1, fadeOut = 0.13, bright = 3, double = true })
	Kit.plane("ig_ring", ringCf * CFrame.new(0, -0.35, 0), s * 0.7, P.main, { life = 0.3, from = 0.2, grow = 1, fadeOut = 0.2, bright = 2.4, double = true, t0 = 0.1 })
	Kit.board("burst_star", c, s * 0.9, P.main, { life = 0.14, flip = true, bright = 3, double = true })
	Kit.board("flare", c, s * 1.1, P.hot, { life = 0.07, fadeOut = 0.05, bright = 3, double = true })
	Layers.sparks(c, P, if big then 9 else 5, 20, { life = { 0.14, 0.3 }, spread = { 50, 50 } })
end

function Vfx.slash(pos: Vector3, dir: Vector3, range: number, big: boolean, color: Color3, style: string?, rich: boolean?, pal: any?, rollDeg: number?, lxo: any?)
	local P = pal or Layers.palFor(nil, color)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	flat = if flat.Magnitude < 0.01 then Vector3.new(0, 0, -1) else flat.Unit
	if style == "bash" or style == "bash_slam" then
		shieldBash(pos, flat, range, big, style == "bash_slam", P, rich)
		return
	end
	local isRogue = style ~= nil and (string.sub(style, 1, 4) == "cut_" or style == "stab")
	local rogueFin = style == "cut_fin"
	if style and (string.sub(style, 1, 4) == "cut_" or style == "stab") then -- 도적(§11.9)
		-- 12-16 사용자 「전사 느낌에 맞추자, 딱 적당」: 도적도 전사와 같은 초승달 결(ig_slash) 짜임으로 — 다만 단검 거리라 작고,
		--   칼날 방향으로 가는 칼금 한 줄이 같이 그어짐(도적 표시). 찌르기는 찌르기 번쩍, 마무리는 사선 큰 결 + 뒤늦게 갈라지는 칼금
		if rogueBasic(pos, flat, range, big, style, P) then
			return
		end
		if style == "cut_fin" then
			big = true
		end
		style = if style == "cut_r2l" then "r2l" elseif style == "cut_l2r" then "l2r" else "diag"
		rich = true -- 4차: 예전 그대로(바람선 포함)
	end
	sweepFlip = not sweepFlip
	local sign = if style == "l2r" or style == "chop" or style == "diag" then 1 elseif style == "r2l" then -1 elseif sweepFlip then 1 else -1
	local chop = style == "chop"
	-- 12-14 새벽 「diag」(전사 2타): 왼 어깨 위 → 오른 아래 사선 내리베기 = 왼쪽 끝이 들린 호(음수 기울기)
	if style == "diag" and not rollDeg then
		rollDeg = -38 + rng:NextNumber(-6, 6)
	end
	local R = math.clamp(range * 0.62, 3, 13) * Kit.TONE.size
	local center = pos + Vector3.new(0, if chop then 1.0 else 0.4, 0)
	-- 내려찍기: 호를 세워서(왼쪽 끝이 위로) 위에서 앞·아래로 쓸게 한다
	local roll = if rollDeg then rollDeg elseif chop then -90 + rng:NextNumber(-8, 8) else sign * rng:NextNumber(8, 26)
	local base = CFrame.lookAt(center, center + flat) * CFrame.Angles(0, 0, math.rad(roll))
	-- 그림은 왼쪽→오른쪽으로 쓸린다(그림 위쪽 = 볼록한 쪽 = 판의 +Z). 반대 방향은 판을 뒤집어 거울상으로
	local cf2 = base * CFrame.new(0, 0, -R * 0.5) * CFrame.Angles(0, math.pi, 0)
	if sign < 0 then
		cf2 = cf2 * CFrame.Angles(0, 0, math.pi)
	end
	local life = if big then 0.27 else 0.21
	local size = R * 2.7
	-- 12-17 LX 부품 참격: 시험 스위치(플레이어 속성 LxSlash = "off" | "add" 우리 호 + LX | "only" LX 만)
	local lxMode = (Players.LocalPlayer and Players.LocalPlayer:GetAttribute("LxSlash")) or "add"
	local palName = Layers.palName(P)
	local lxOn = false
	if lxMode ~= "off" and palName and LX.has(palName) and not (lxo and lxo.skip) then
		local sweepW = flat:Cross(Vector3.yAxis) * sign
		if isRogue then -- 12-17 도적: 넓은 초승달 대신 가는 칼금 다발(LX ThousandCuts) — 전사와 손맛이 겹치지 않게
			local along = sweepW + Vector3.new(0, if style == "diag" then -0.85 else (if sign < 0 then -0.25 else 0.2), 0)
			-- 12-17 2차(사용자 「애니메이션은 조그만데 이펙트가 너무 크다 · 색이 날리고 갖다 붙인 느낌」): 칼이 지나가는 자리(R×0.6)에 더 작게,
			--   카메라 쪽으로 덜 당기고(1.5), 흰 심지까지 본색(P.hot)으로 물들여 진하게, 뒤 어둡게(Hush) 뺌
			-- 3차(사용자 「너무 앞에서 난다, 도적 바로 앞에 딱 붙어서」): 전사와 같은 Crosscut 칼금을 몸 바로 앞(R×0.35)에
			--   4차: 예전 도적 결(초승달·칼금 줄·바람선)은 그대로 두고 이 LX 칼금만 위에 얹음
			local _ = along
			lxOn = LX.cut(center + flat * R * 0.35 + Vector3.new(0, 0.5, 0), flat, sweepW, R * 0.115 * (if big then 1.1 else 1) * (lxo and lxo.k or 1), P, palName,
				{ big = rogueFin, bk = 0.7, ba = 0.5, zb = 2, tint = P.hot, noHush = true, chop = style == "diag", sparks = 3, tk = Detail.tk() })
			if Detail.near(pos) then -- 12-18 디테일 층: 칼금 끝으로 튀는 가는 바늘 + 칼끝 반짝(작게 — 도적은 동작이 작다)
				local cp = center + flat * R * 0.35 + Vector3.new(0, 0.5, 0)
				local av = along.Unit
				Detail.basic(Detail.needles, cp, av, P, if rogueFin then 9 else 5, { speed = 54, k = 0.6, spread = 18, drag = 8 })
				Detail.basic(Detail.glints, cp + av * R * 0.3, P, if rogueFin then 3 else 2, 0.9, { size = 0.6, dur = 0.1 })
				if rogueFin then
					Detail.basic(Detail.motes, cp, av, P, 5, { k = 0.7, clumps = 0 })
				end
			end
		else
			lxOn = LX.cut(center + flat * R * 0.85 + Vector3.new(0, 0.6, 0), flat, sweepW, R * 0.13 * (if big then 1.15 else 1) * (lxo and lxo.k or 1), P, palName, { big = big and not (lxo and lxo.small), rich = rich, chop = chop, zb = 3, bk = Detail.mix(1, 0.72, Detail.tk()), tk = Detail.tk() }) -- 맞는 몸에 안 가리게 앞으로·위로·카메라 쪽으로 3칸
		end
	end
	if lxOn and lxMode == "only" then
		size = 0 -- 우리 호는 안 그림(아래 판 두께 0)
	end
	-- 12-16 2차(사용자 「너무 딱 붙어서 나오니까 이펙트가 없다」): 앞에 뜨는 호를 예전 세기로 되돌림. 흰 심지만 직업 색을 조금 섞어 둠(색 진하게)
	-- 12-18 디테일 층: 큰 호는 조금 눌러 두고(넓고 옅은 겹은 막타만), 칼길을 따라 바늘·불씨·반짝을 차례로 흩뿌린다
	local det = not isRogue
	local tk = if det then Detail.tk() else 0 -- (도적 초승달은 원래 안 줄였음) 12-18 오후: 큰 덩어리 줄임 정도(전사 0 = 예전 크기 + 잔 층)
	local mx = Detail.mix
	local mineish = Detail.near(pos)
	if size > 0 then
		Kit.plane("ig_slash_body", cf2, size, P.main, { life = life, flip = true, bright = mx(2.6, 2.2, tk), double = true, color2 = P.deep })
		Kit.plane("ig_slash_core", cf2 * CFrame.new(0, 0.03, 0), size, P.hot, { life = life * 0.85, flip = true, bright = 3, double = true })
	end
	if size > 0 and (big or rich) and not (tk >= 0.5 and not big) then -- 한 겹 더 넓고 옅게(두께감)
		Kit.plane("ig_slash_body", cf2 * CFrame.new(0, -0.08, R * 0.06), size * 1.12, P.deep, { life = life * 1.15, flip = true, bright = mx(1.5, 1.2, tk), double = true, t0 = mx(0.35, 0.5, tk) })
	end
	if det then
		Detail.basic(Detail.sweep, base * CFrame.new(0, 0, -R * 0.5), R * 1.15, sign, P, big, { mine = mineish })
	end
	if rich then
		Kit.emit(center + flat * R * 0.7, {
			tex = "windline", n = if big then 3 else 2, box = Vector3.new(R * 1.2, 0.6, R * 0.6), life = { 0.1, 0.16 }, size = { R * 0.4, R * 0.7 },
			color = P.hot, bright = 1.4, le = 0.5, transp = { 0.5, 1 }, rot = { -25, 25 }, speed = { 6, 14 }, spread = 25, orient = "FacingCamera",
		})
	end
	Layers.sparks(center + flat * R * 0.85, P, if big then 10 else 5, if big then 26 else 18, { life = { 0.14, 0.3 }, spread = { 50, 50 } })
	if big then
		Kit.flash(center + flat * R * 0.6, P.main, R * mx(2, 1.2, tk), mx(0.09, 0.07, tk), mx(1.6, 0.9, tk))
	end
	if chop then -- 칼끝이 닿는 바닥: §11 층 그대로 작게(번쩍 · 균열 → 흉터 · 충격 테 · 낮은 흙먼지 · 불티 · 돌)
		local g = Kit.ground(pos + flat * R * 0.9 + Vector3.new(0, 2, 0), 9)
		if g then
			Kit.board("flare", g + Vector3.new(0, 1, 0), mx(6, 3.4, tk), P.hot, { life = 0.1, fadeOut = 0.07, bright = 3, double = true })
			Kit.board("burst_star", g + Vector3.new(0, 0.9, 0), mx(5.5, 3.6, tk), P.main, { life = 0.18, flip = true, bright = 3, double = true })
			if det then
				Detail.basic(Detail.ground, g, flat, P, 2, { mine = mineish })
			end
			Layers.crack(g, P, 7.5, nil, { grow = 0.16, life = 0.75, bright = 3.4, scarLife = 2 })
			Layers.shock(g, P, 5.5)
			Layers.dustSkirt(g, P, 0.6, if rich then 6 else 4, { r0 = 1 })
			Layers.sparks(g + Vector3.new(0, 0.5, 0), P, 14, 28)
			if rich then
				Kit.rocks(g, 2.6, 5, P.rock)
			end
		end
	end
end

---------------------------------------------------------------- 타격
local activeFlash = 0
local function flashModel(model: Model, crit: boolean)
	if activeFlash >= 5 then
		return
	end
	activeFlash += 1
	local h = Instance.new("Highlight")
	local MP = Layers.mine()
	-- 12-16: 맞은 몬스터가 하얗게 → 직업 밝은색으로(전사 = 밝은 주황). 하얀 번쩍이 진한 직업색과 따로 놀았음
	h.FillColor = if crit then MP.hot else MP.main
	if MP.glow and MP.glow < 1 then -- 그림자(도적): 맞은 몬스터도 하얗게가 아니라 보랏빛으로(12-13 「하얀빛이 너무 밝다」)
		h.FillColor = MP.main
	end
	local thin = 0
	-- v6: 큰 몬스터(정예 트롤 등)가 통째로 하얘져 화면을 덮던 문제 → 클수록 옅게
	local ext = model:GetExtentsSize().Magnitude
	h.FillTransparency = (if ext > 14 then 0.9 elseif ext > 8 then 0.7 else 0.4) + thin -- 12-16: 큰 몬스터 더 옅게
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model
	h.Parent = fxFolder()
	tween(h, 0.1, { FillTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.04)
	task.delay(0.16, function()
		h:Destroy()
		activeFlash -= 1
	end)
end

-- 내 공격이 맞은 자리(12-12 밤 v2, §11): 본색 가시 별 + 흰 번쩍 + 불티, 치명타는 흰 고리·빛 더. 맞은 몬스터는 한순간 하얗게
function Vfx.hit(pos: Vector3, crit: boolean, model: Instance?)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local pull = 1
	if model and model:IsA("Model") then
		local ext = model:GetExtentsSize()
		pull = math.clamp(math.min(ext.X, ext.Z) * 0.5, 0.8, 7) + 0.3
		flashModel(model, crit)
	end
	local toCam = cam.CFrame.Position - pos
	if toCam.Magnitude < 0.5 then
		return
	end
	local p0 = pos + toCam.Unit * math.min(pull, toCam.Magnitude * 0.6)
	local P = Layers.mine()
	-- 12-16 사용자 영상: 큰 몬스터에 붙어 때리면 타격 별이 카메라 코앞에서 터져 화면이 하얗게 탐 → 카메라에 가까울수록 작게
	local near = math.clamp((cam.CFrame.Position - p0).Magnitude / 9, 0.35, 1)
	Layers.impact(p0, P, (if crit then 2.8 else 1.7) * near * Detail.mix(1, 0.72, Detail.tk()), if crit then 2 else 1) -- v8: 여러 겹 타격(VfxLayers.impact)
	Layers.sparks(p0, P, if crit then 10 else 5, if crit then 28 else 18, { spread = { 90, 90 }, life = { 0.16, 0.32 }, acc = Vector3.new(0, -40, 0) })
	-- 12-18 디테일 층: 번쩍 · 바늘 · 반짝 · 불씨(치명타는 고리·달궈진 조각까지)
	local job = Players.LocalPlayer and Players.LocalPlayer:GetAttribute("Job")
	Detail.basic(Detail.hit, p0, nil, P, if crit then 2 else 1, {
		mine = Detail.near(pos), chips = if crit and job ~= "Mage" then 3 else 0, hot = 1, chipSize = 0.6,
		tier = if job == "Mage" then 2 else 1, s = if job == "Rogue" then 0.85 else 1, -- 등급: 마법사 한 단계 더 · 도적은 동작이 작아 조금 작게
	})
	if crit then
		Kit.board("ig_ring", p0, 8 * near, P.hot, { life = 0.18, from = 0.25, grow = 1, fadeOut = 0.12, bright = 2.6 })
		flash(p0, P.main, 14 * near, 0.07)
	end
end

---------------------------------------------------------------- 궁수 (12-13 밤 v1): 시위에 건 화살 · 시위 놓기 · 날아가는 바람 화살
-- 원칙(도적에서 배운 것): 동작과 이펙트가 한 몸 — 당기는 동안 손 사이에 화살이 보이고, 놓는 순간 활에서 바람이 튀고, 그 자리에서 화살이 나간다.
local RunService = game:GetService("RunService")
local function grip(ch: Model, side: string): Vector3?
	local h = ch:FindFirstChild(side .. "Hand")
	if h and h:IsA("BasePart") then
		return (h.CFrame * CFrame.new(0, -0.15, 0)).Position
	end
	return nil
end

-- 화살이 얹히는 곳: 활의 Rest 표시점(12-14 무기 규격), 없으면 왼손
local function bowRest(ch: Model): Vector3?
	return WeaponMarks.pos(ch, "Rest") or grip(ch, "Left")
end

-- 당기는 동안 시위가 손까지 꺾여 따라온다: 활 모델의 곧은 시위(String)를 내 화면에서만 숨기고 위 활끝 → 손 → 아래 활끝 두 줄을 그린다.
--   손이 시위보다 몸 쪽(활 좌표 z < 시위)에 있고 활 높이 안일 때만 꺾는다(그 밖엔 곧은 시위 그대로)
local STRING_C = Color3.fromRGB(220, 214, 196)
local function stringPull(ch: Model)
	local m = WeaponMarks.model(ch)
	local str = m and m:FindFirstChild("String", true)
	local nockA = WeaponMarks.att(ch, "Nock")
	local topA, botA = WeaponMarks.att(ch, "TopTip"), WeaponMarks.att(ch, "BottomTip")
	if not (m and str and str:IsA("BasePart") and nockA and topA and botA) then
		return function(_h: Vector3?) end, function() end
	end
	local function seg(): Part
		local q = part({ Color = STRING_C, Material = Enum.Material.Fabric, Size = Vector3.new(0.04, 0.04, 1), Transparency = 1 })
		return q
	end
	local s1, s2 = seg(), seg()
	local function line(q: Part, a: Vector3, b: Vector3)
		local d = (b - a).Magnitude
		q.Size = Vector3.new(0.04, 0.04, math.max(d, 0.05))
		q.CFrame = CFrame.lookAt((a + b) * 0.5, b)
	end
	local update = function(h: Vector3?)
		local root = m.PrimaryPart
		if not (h and root and str.Parent) then
			return
		end
		local lp = root.CFrame:PointToObjectSpace(h)
		local nz = nockA.Position.Z
		if lp.Z < nz - 0.05 and math.abs(lp.Y) < 1.4 and math.abs(lp.X) < 1.2 then
			str.LocalTransparencyModifier = 1
			s1.Transparency, s2.Transparency = 0.2, 0.2
			line(s1, topA.WorldPosition, h)
			line(s2, h, botA.WorldPosition)
		else
			str.LocalTransparencyModifier = 0
			s1.Transparency, s2.Transparency = 1, 1
		end
	end
	local done = function()
		if str.Parent then
			str.LocalTransparencyModifier = 0
		end
		s1:Destroy()
		s2:Destroy()
	end
	return update, done
end

-- 진짜 화살 모델(12-14, ReplicatedStorage.VFX.Arrow — 원점 = 가운데, −Z = 촉, 길이 2.4, 표시점 Head·Tail · docs/WEAPON_SPEC.md 5장)
--   나무 화살대 · 쇠 촉 · 깃 3장(깃은 직업 색으로 살짝 물듦). 3타 큰 화살은 1.3배. 모델이 없으면 nil(옛 막대 화살로)
local ARROW_LEN = 2.4
local function arrowModel(P, big: boolean): (Model?, number)
	local lib = game:GetService("ReplicatedStorage"):FindFirstChild("VFX")
	local src = lib and lib:FindFirstChild("Arrow")
	if not (src and src:IsA("Model")) then
		return nil, 0
	end
	local m = src:Clone()
	local k = if big then 1.3 else 1
	if k ~= 1 then
		m:ScaleTo(k)
	end
	local fl = m:FindFirstChild("Fletch")
	if fl and fl:IsA("BasePart") then
		fl.Color = Kit.tone(P.hot:Lerp(P.main, 0.3))
	end
	m.Parent = fxFolder()
	return m, ARROW_LEN * k
end
local function arrowHide(m: Model)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Transparency = 1
		end
	end
end

-- 당기는 동안 시위(오른손)에서 활(Rest)까지 화살 한 대 + 꺾인 시위. dur 뒤 사라짐(놓는 순간 — 시위는 곧게 돌아감)
-- alive(있으면) 가 false 가 되면 바로 끝(꾹 누르기)
function Vfx.nock(ch: Model?, P, dur: number, alive: (() -> boolean)?)
	if not ch or not ch.Parent then
		return
	end
	local am, alen = arrowModel(P, false)
	local shaft = (not am) and part({ Color = Color3.fromRGB(120, 92, 64), Material = Enum.Material.Wood, Size = Vector3.new(0.07, 0.07, 2), Transparency = 0 })
	local tip = (not am) and part({ Color = P.main, Size = Vector3.new(0.12, 0.12, 0.3), Transparency = 0.1 })
	local pull, pullDone = stringPull(ch)
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local a, b = grip(ch, "Right"), bowRest(ch)
		if os.clock() - t0 > dur or not a or not b or not ch.Parent or (alive and not alive()) then
			conn:Disconnect()
			if am then
				am:Destroy()
			end
			if shaft then
				shaft:Destroy()
			end
			if tip then
				tip:Destroy()
			end
			pullDone()
			return
		end
		pull(a)
		local d = b - a
		if d.Magnitude < 0.05 then
			return
		end
		local u = d.Unit
		if am then -- 오늬(꼬리)가 시위 손에, 활(Rest)을 지나 촉이 앞으로
			am:PivotTo(CFrame.lookAt(a + u * alen * 0.5, a + u * alen))
			return
		end
		local len = math.max(d.Magnitude + 0.5, 1.2) -- 활 앞으로 살촉이 조금 나온다
		shaft.Size = Vector3.new(0.07, 0.07, len)
		shaft.CFrame = CFrame.lookAt(a + u * len * 0.5, a + u * len)
		tip.CFrame = CFrame.lookAt(a + u * (len + 0.1), a + u * (len + 1))
	end)
end

-- 시위를 놓는 순간: 활 앞에 바람 고리가 「탁」 터지고 바람선이 앞으로 쓸려 나간다. big = 3타(끝까지 당긴 한 발)
function Vfx.bowRelease(ch: Model?, dir: Vector3, P, big: boolean, mine: boolean)
	if not ch or not ch.Parent then
		return
	end
	local at = bowRest(ch)
	local r = ch:FindFirstChild("HumanoidRootPart")
	if not at or not (r and r:IsA("BasePart")) then
		return
	end
	local flat = Vector3.new(dir.X, 0, dir.Z)
	flat = if flat.Magnitude > 0.01 then flat.Unit else r.CFrame.LookVector
	-- 12-14 새벽(영상: 놓는 순간 흰 빛이 머리를 덮음): 활 앞 1.8칸으로 내보내고 작게·어둡게
	local front = at + flat * 1.8
	local G = (P.glow or 1) * 0.7
	local perp = CFrame.lookAt(front, front + flat) * CFrame.Angles(math.rad(-90), 0, 0) -- 고리가 화살 방향을 향해 선다
	Kit.plane("ig_ring", perp, if big then 2.6 else 1.6, P.main, { life = if big then 0.24 else 0.16, from = 0.2, grow = 1, fadeOut = 0.12, bright = 1.8 * G, double = true })
	-- 12-14 「펑」: 시위를 놓는 순간 활 앞에서 바람 덩어리가 소용돌이치며 터진다(전사 충격파의 바람판 — 크고 하나)
	Kit.plane("windline", perp * CFrame.new(0, 0, 0), if big then 2.2 else 1.4, P.hot, { life = if big then 0.26 else 0.18, from = 0.35, grow = 1.15, spin = if big then 720 else 540, rot = rng:NextNumber(0, 360), fadeOut = 0.14, t0 = 0.2, bright = 1.6 * G, double = true })
	Kit.board("burst_star", front, if big then 1.6 else 1, P.main, { life = 0.1, flip = true, bright = 2.2 * G, double = true, rot = rng:NextNumber(0, 360) }) -- 12-16 ForgeGUI 번쩍(fg_hit) → 전사와 같은 터짐
	Kit.emit(CFrame.lookAt(front, front + flat), { -- 앞으로 쓸려 나가는 바람선 몇 가닥
		tex = "spark", n = if big then 6 else 3, life = { 0.1, 0.18 }, size = { 0.32, 0.18, 0 }, color = { P.hot, P.main }, le = 1, bright = 1.6 * G,
		dir = "Front", speed = { 40, 70 }, spread = { 14, 14 }, drag = 10, orient = "VelocityParallel", squash = { 2.6, 1, 0.4 }, rot = { 0, 0 }, z = 2,
	})
	if big then -- 끝까지 당긴 한 발: 발밑 바람 회오리 + 뒤로 밀리는 흙먼지 + 화면 살짝
		local g = Kit.ground(r.Position, 6)
		if g then
			Kit.floor("windline", g + Vector3.new(0, 0.2, 0), 6, P.main, { life = 0.34, from = 0.3, grow = 1.1, spin = 300, fadeOut = 0.2, t0 = 0.3, bright = 1.6 * G })
			Kit.floor("windline", g + Vector3.new(0, 0.25, 0), 4, P.hot, { life = 0.26, from = 0.4, grow = 1.2, spin = -420, rot = 60, fadeOut = 0.16, t0 = 0.4, bright = 1.4 * G, z = 1 }) -- (흙먼지는 바위 덩어리처럼 보여 뺌 — 바람 두 겹만)
		end
		if mine then
			ScreenFx.shake(0.06)
		end
	end
	Detail.basic(Detail.muzzle, front, flat, P, big, { mine = mine }) -- 12-18 디테일 층: 앞으로 좁게 뻗는 바늘 + 반짝(끝까지 당긴 한 발은 가는 고리·불티까지)
	Sfx.play("bow", at, if big then 0.86 else 1 + rng:NextNumber(-0.04, 0.06), if big then 0.5 else 0.38)
end

-- 날아가는 화살(모양만 — 판정은 서버): 연두 꼬리 두 겹, 3타는 회오리 바람이 감긴다. 벽·몬스터에 닿으면 그 자리에 바람 한 줌
local arrowParams = RaycastParams.new()
arrowParams.FilterType = Enum.RaycastFilterType.Exclude
-- 궁수 꾹 누르기(12-23): 당기는 동안 화살 끝에 바람이 두 번 빨려 들고, 가득 차는 순간 딱 한 번 고리가 터진다(그 뒤엔 촉만 가끔 반짝 — 요란하게 계속 따라다니지 않게)
local drawing: { [Model]: { on: boolean } } = {}
local function arrowHead(ch: Model): (Vector3?, Vector3)
	local r = ch:FindFirstChild("HumanoidRootPart")
	local b, h = bowRest(ch), grip(ch, "Right")
	local d = if b and h and (b - h).Magnitude > 0.3 then (b - h).Unit elseif r and r:IsA("BasePart") then r.CFrame.LookVector else Vector3.new(0, 0, -1)
	return b and b + d * 0.9, d
end
function Vfx.drawEnd(ch: Model?)
	if ch and drawing[ch] then
		drawing[ch].on = false
		drawing[ch] = nil
	end
end
function Vfx.drawHold(ch: Model?, P, full: number, mine: boolean)
	if not ch then
		return
	end
	Vfx.drawEnd(ch)
	local rec = { on = true }
	drawing[ch] = rec
	Vfx.nock(ch, P, 30, function()
		return rec.on
	end)
	local G = (P.glow or 1) * 0.7
	for _, k in { 0.35, 0.7 } do
		task.delay(full * k, function()
			local p = rec.on and arrowHead(ch)
			if p then
				Layers.converge(p, P, 1.5, 7)
			end
		end)
	end
	Sfx.play("whoosh", bowRest(ch), 0.62, 0.35)
	if mine then -- 12-23 피드백 3차 사용자 「차징해서 하면 화면 흔들리거나 이런 효과」: 당길수록 팔이 떨리듯 화면이 미세하게 떨린다(가득이면 유지)
		task.spawn(function()
			local t0 = os.clock()
			while rec.on and ch.Parent do
				local f = math.clamp((os.clock() - t0) / math.max(full, 0.05), 0, 1)
				if f > 0.3 then
					ScreenFx.rumble(0.13 + 0.15 * f, 0.08)
				end
				task.wait(0.05)
			end
		end)
	end
	task.delay(full, function()
		local first = true
		while rec.on and ch.Parent do
			local p, d = arrowHead(ch)
			if p then
				if first then -- 가득!
					local perp = CFrame.lookAt(p, p + d) * CFrame.Angles(math.rad(-90), 0, 0)
					Kit.plane("ig_ring", perp, 2.4, P.hot, { life = 0.22, from = 0.25, grow = 1, fadeOut = 0.14, bright = 2.2 * G, double = true })
					Kit.plane("windline", perp, 2, P.main, { life = 0.3, from = 0.4, grow = 1.2, spin = 600, fadeOut = 0.18, t0 = 0.2, bright = 1.7 * G, double = true })
					Kit.board("burst_star", p, 1.3, P.hot, { life = 0.14, flip = true, bright = 2.4 * G, double = true, rot = rng:NextNumber(0, 360) })
					Detail.basic(Detail.glints, p, P, 4, 0.8, { size = 0.6, dur = 0.14 })
					Sfx.play("zap", p, 1.7, 0.3)
					if mine then
						ScreenFx.shake(0.3) -- 가득 찬 순간 「툭」
					end
					first = false
				else
					Kit.board("rc_glint_0" .. tostring(rng:NextInteger(0, 6)), p, 0.9, P.hot, { life = 0.22, from = 0.5, grow = 1.1, rot = rng:NextNumber(0, 90), fadeOut = 0.12, bright = 1.8 * G })
				end
			end
			task.wait(0.45)
		end
	end)
end
-- 당겼다 놓는 순간: 평타 놓는 바람(당긴 만큼 큼) + 가득이면 앞으로 서는 고리 둘(관통 화살과 같은 결, 작게)
function Vfx.drawLoose(ch: Model?, dir: Vector3, P, f: number, mine: boolean)
	Vfx.drawEnd(ch)
	Vfx.bowRelease(ch, dir, P, f >= 0.6, mine)
	if mine then -- 당긴 만큼 크게 튄다(가득이면 화면이 앞으로 확 쏠림)
		ScreenFx.shake(0.16 + 0.34 * f)
		if f >= 0.6 then
			ScreenFx.impact(0.18 + 0.3 * f, P.main)
		end
	end
	local b = ch and bowRest(ch)
	if not b or f < 0.98 then
		return
	end
	local G = P.glow or 1
	local front = b + dir * 2.2
	local perp = CFrame.lookAt(front, front + dir) * CFrame.Angles(math.rad(-90), 0, 0)
	Kit.plane("ig_ring", perp, 3.4, P.hot, { life = 0.22, from = 0.2, grow = 1, fadeOut = 0.14, bright = 2.2 * G, double = true })
	Kit.plane("ig_ring", perp * CFrame.new(0, 2.4, 0), 2.4, P.main, { life = 0.28, from = 0.2, grow = 1, fadeOut = 0.18, bright = 1.9 * G, double = true, t0 = 0.15 })
end

function Vfx.arrow(a: Vector3, dir: Vector3, speed: number, range: number, P, big: boolean, ch: Model?, pierce: boolean?)
	if dir.Magnitude < 0.01 or Kit.lod(a) == 0 then
		return
	end
	dir = dir.Unit
	local g = ch and bowRest(ch) -- 모양은 활(Rest)에서 나가게(판정 위치와 0.5칸 안쪽 차이)
	if g and (g - a).Magnitude < 3 then
		a = g + dir * 0.4
	end
	local G = P.glow or 1
	local am, alen = arrowModel(P, big) -- 12-14 진짜 화살 모델(없으면 옛 막대)
	local len = if am then alen else (if big then 2.6 else 2.0)
	local body: BasePart = if am then (am.PrimaryPart :: BasePart) else part({ Color = P.main, Size = Vector3.new(0.1, 0.1, len), Transparency = 0.15, CFrame = CFrame.lookAt(a, a + dir) }) -- 흰빛으로 타지 않게 본색(도적에서 배운 것)
	local function place(cf: CFrame)
		if am then
			am:PivotTo(cf)
		else
			body.CFrame = cf
		end
	end
	place(CFrame.lookAt(a - dir * len * 0.5, a + dir))
	-- 12-14 꼬리: 깃 뒤에서 나가는 가는 심지 하나 + 화살을 휘감는 바람 두 줄(화살이 돌며 날아가 나선으로 남음).
	--   예전 넓은 바람 칼집은 카메라 가까이서 넓은 판처럼 화살을 덮어서 뺌
	local tailZ = len * 0.5 + 0.05
	local function trail(x: number, y: number, w: number, c0: Color3, c1: Color3, life: number, t0: number, le: number)
		local x0 = Instance.new("Attachment")
		x0.Position = Vector3.new(x, y + w, tailZ)
		x0.Parent = body
		local x1 = Instance.new("Attachment")
		x1.Position = Vector3.new(x, y - w, tailZ)
		x1.Parent = body
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = x0, x1
		tr.FaceCamera = true
		tr.Lifetime = life
		tr.Color = ColorSequence.new(Kit.tone(c0), Kit.tone(c1))
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, t0), NumberSequenceKeypoint.new(1, 1) })
		tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.15) })
		tr.LightEmission = le
		tr.LightInfluence = 0
		tr.Brightness = Kit.gain(c1, 1.1 * G) * Kit.TONE.bright
		tr.Parent = body
		return tr
	end
	trail(0, 0, if big then 0.07 else 0.045, P.hot, P.main, if big then 0.16 else 0.11, 0.05, 0.8) -- 가는 심지
	local hr = if big then 0.32 else 0.2 -- 휘감는 바람 반지름
	trail(hr, 0, 0.035, P.main, P.deep, if big then 0.26 else 0.18, 0.25, 0.6)
	trail(-hr, 0, 0.035, P.main, P.deep, if big then 0.26 else 0.18, 0.25, 0.6)
	local spin0 = rng:NextNumber(0, math.pi * 2)
	local SPIN = if big then 22 else 16 -- 초당 라디안(화살이 돌며 날아감 → 바람 두 줄이 나선)
	local t0c = os.clock()
	local basePlace = place
	place = function(cf: CFrame)
		basePlace(cf * CFrame.Angles(0, 0, spin0 + (os.clock() - t0c) * SPIN))
	end
	local ex = { fxFolder(), Workspace:FindFirstChild("CombatFX") }
	for _, pl in Players:GetPlayers() do
		if pl.Character then
			table.insert(ex, pl.Character)
		end
	end
	if pierce then -- 꿰뚫는 화살은 몬스터 몸에서 안 멈춤(맞는 이펙트는 피해가 들어갈 때 따로)
		table.insert(ex, Workspace:FindFirstChild("Monsters"))
	end
	arrowParams.FilterDescendantsInstances = ex
	local pos, gone, nextRing = a, 0, 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local step = math.min(speed * dt, range - gone)
		local hit = Workspace:Raycast(pos, dir * step, arrowParams)
		local np = if hit then hit.Position else pos + dir * step
		gone += (np - pos).Magnitude
		pos = np
		place(CFrame.lookAt(pos - dir * len * 0.5, pos + dir))
		if big and gone >= nextRing then -- 회오리: 일정 간격마다 화살을 감는 바람 고리
			nextRing = gone + 3.2
			local cf = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(math.rad(-90), 0, 0)
			Kit.plane("windline", cf, 2.4, P.main, { life = 0.3, from = 0.5, grow = 1.25, spin = 500, rot = rng:NextNumber(0, 360), fadeOut = 0.2, t0 = 0.25, bright = 1.6 * G, double = true })
		end
		if hit or gone >= range - 0.01 then
			conn:Disconnect()
			if hit then -- 닿은 자리: 바람 충격 고리(화살 방향을 향해 섬) + 바람 한 줌(타격 이펙트는 피해가 들어가면 Vfx.hit 이 따로)
				local hp = pos - dir * 0.4
				local rcf = CFrame.lookAt(hp, hp + dir) * CFrame.Angles(math.rad(-90), 0, 0)
				Kit.plane("ig_ring", rcf, if big then 4.2 else 2.6, P.main, { life = if big then 0.26 else 0.18, from = 0.2, grow = 1, fadeOut = 0.14, bright = 1.8 * G, double = true })
				if big then
					Kit.plane("windline", rcf, 3.6, P.hot, { life = 0.3, from = 0.4, grow = 1.2, spin = 600, rot = rng:NextNumber(0, 360), fadeOut = 0.18, t0 = 0.25, bright = 1.6 * G, double = true })
				end
				-- 12-16: ForgeGUI 바람 연기(fg_smoke) 뺌 — 맞은 자리 타격은 Vfx.hit(전사와 같은 짜임)
				-- 12-17 궁수 LX 통일(사용자 「전에 것 위에 얹어」·「맞는 쪽에」): 몬스터·사람 몸에 박힌 자리에만 LX 터짐을 얹음
				--   보통 화살 = 본색 별 + 불티(light) · 큰 화살(3타·관통) = Crosscut 맞는 자리 터짐(작게)
				local pn = Layers.palName(P)
				local mdl = hit.Instance and hit.Instance:FindFirstAncestorWhichIsA("Model")
				if big then -- 12-18 디테일 층: 큰 화살이 박힌 자리에서 뒤로 튀는 바늘·조각(보통 화살은 Vfx.hit 쪽 층으로 충분)
					Detail.basic(Detail.needles, hp, -dir, P, 8, { speed = 60, k = 0.8, spread = 50 })
					Detail.basic(Detail.glints, hp, P, 3, 1.2, { size = 0.8, dur = 0.14 })
				end
				if pn and LX.has(pn) and mdl and mdl:FindFirstChildOfClass("Humanoid") then
					if big then
						LX.burst(hp, 0.42, P, pn, { amt = 0.6, zb = 2, tk = Detail.tk() })
					else
						LX.burst(hp, 0.3, P, pn, { light = true, zb = 2 })
					end
				end
			end
			if not hit then -- 12-17 끝 사거리: 꼬리째 그 자리에서 바로 사라짐
				if am then
					am:Destroy()
				else
					body:Destroy()
				end
			elseif am then -- 박힌 화살이 잠깐 남는다(촉이 0.35칸 들어간 채)
				place(CFrame.lookAt(pos + dir * 0.35 - dir * len * 0.5, pos + dir))
				task.delay(0.22, function()
					if am.Parent then
						arrowHide(am)
					end
				end)
				Debris:AddItem(am, 0.6)
			else
				body.Transparency = 1
				Debris:AddItem(body, 0.35)
			end
		end
	end)
end

-- 12-16 v2 마법사(사용자 「기본공격 그냥 동그라미 딸랑 하나는 뭐야 — 퀄리티 높여, 정성을 들이라고」):
--   ①② 쏘기 전·쏘는 순간은 12-23 에 아래 staffOpen·staffShot 으로 바꿈
--   ③ 날아가는 마력탄(follow bolt): 블렌더 「비전 수정 창」(tools/arcane_missile.py — 깎인 유리 수정 + 빛나는 속 심지 + 뒤로 감겨 도는 리본 두 가닥)
--      + 심지 꼬리 · 넓은 빛 꼬리 · 리본 끝 나선 꼬리 둘 · 반짝이·룬 글자 부스러기 · 빛(큰 탄은 1.45배 + 허리 룬 고리 + 지나는 자리마다 마법진 고리)
--   ④ 닿은 자리(shatter): 여러 겹 타격(전사와 같은 Layers.impact) + 수정 조각이 깨져 흩어짐 + 룬 고리 번쩍
local function muzzleOf(ch: Model?, dir: Vector3): Vector3?
	local m = ch and WeaponMarks.pos(ch, "Muzzle")
	if m then
		return m
	end
	local r = ch and ch:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r.Position + Vector3.new(0, 1.2, 0) + dir * 1.5 else nil
end

-- 12-23 사용자 「요란하게 지팡이에 이펙트 계속 따라가지 말고 깔끔하게 한 번에 뜨던가, 쏘기 전 지팡이 끝에 마법진 열리고 나가던가」 → 「가」 마법진 열리고 발사
-- 12-23 밤 v3: 동작을 참고 영상대로 「가로질러 휘두르며 뿌리기」로 다시 짬(tools/anim/mage_basic_v3.py) → 이펙트도 그 길에 맞춤
--   마법진 세 겹(mc_outer 룬 띠 · mc_star 별 · mc_core 핵, tools/vfx_magic_circle.py)이 앞뒤로 벌어져 서로 거꾸로 돈다
--   세 타 모두: 휘두르는 짧은 동안만 지팡이 머리가 빛 궤적을 남기고, 머리가 몸 앞을 지나는 순간 그 자리(GATE)에 마법진이 열리며 탄이 나간다
--   1타 오른쪽 위 → 왼쪽 아래 · 2타 왼쪽 아래 → 오른쪽 위 · 3타 뒤에서 머리 위로 한 바퀴 돌아 내려찍기(발밑 큰 마법진 + 금 + 흙먼지)
--   GATE: 몸 기준 고정 자리 — 지팡이 끝을 그대로 쓰면 휘두르는 중이라 마법진이 옆으로 튄다
local GATE = { Vector3.new(0.3, 0.9, -4.4), Vector3.new(0.1, 0.7, -4.4), Vector3.new(0, 0.5, -5.2) }
local SWING = { { hit = 0.15, a = 0.105, b = 0.215 }, { hit = 0.15, a = 0.085, b = 0.215 }, { hit = 0.31, a = 0.205, b = 0.38 } } -- 동작 속 시각(궤적이 남는 동안)
local function aimFrame(r: BasePart, dir: Vector3): CFrame -- 몸이 도는 중이어도 흔들리지 않게 겨눈 쪽 기준
	local f = Vector3.new(dir.X, 0, dir.Z)
	return CFrame.lookAt(r.Position, r.Position + (if f.Magnitude > 0.01 then f else r.CFrame.LookVector))
end
-- 마법진 한 벌. at() = 마법진 가운데(움직이면 따라감), n = 앞을 보는 쪽
local function sigil(at: () -> Vector3?, dir: Vector3, k: number, P, life: number, o)
	o = o or {}
	local G = P.glow or 1
	local out = o.fadeOut or 0.16
	local list = {}
	local function face(c: Vector3, d: number): CFrame
		return CFrame.lookAt(c + dir * d, c + dir * (d + 2)) * CFrame.Angles(math.rad(-90), 0, 0)
	end
	local c0 = at()
	if not c0 then
		return
	end
	local function add(tex: string, size: number, color: Color3, d: number, spin: number, bright: number, delay: number?, t0: number?)
		Kit.after(delay or 0, function()
			local c = at()
			if not c then
				return
			end
			local p = Kit.plane(tex, face(c, d), size * k, color, { life = life - (delay or 0), from = 0.12, grow = 1, spin = spin, rot = rng:NextNumber(0, 360), fadeIn = 0.03, fadeOut = out, bright = bright * G, double = true, t0 = t0 or 0 })
			if p then
				table.insert(list, { p = p, d = d })
			end
		end)
	end
	add("mc_outer", 4.7, P.main, 0, 150, 2.5)
	add("mc_star", 3.7, P.hot, 0.45, -230, 2.2, 0.015)
	add("mc_core", 1.9, P.hot, 0.95, 420, 2.5, 0.03)
	add("ig_ring", 5.2, P.main, -0.1, 0, 1.6, 0, 0.35)
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if os.clock() - t0 > life + 0.05 then
			conn:Disconnect()
			return
		end
		local c = at()
		if c then
			for _, e in list do
				if e.p.Parent then
					e.p.CFrame = Kit.planeCF(face(c, e.d))
				end
			end
		end
	end)
end
-- 지팡이 머리가 도는 동안만 남는 빛 궤적. Trail 은 화면 한 장에 한 번만 점을 찍어 빠른 회전이 각져 보인다
--   → 찍힌 점들을 휜 빔으로 잇는다. 이음매의 방향을 앞뒤 두 토막에서 함께 구해(한 장 늦게 그림) 꺾이지 않고,
--   붓자국처럼 가늘게 시작해 굵어지고 꼬리부터 가늘어지며 사라진다
local function staffArc(ch: Model, P, dur: number, W: number)
	local G = P.glow or 1
	local soft = Assets.tex.beam_soft.id
	local LIFE = 0.2
	-- at: 지팡이 끝(0) → 자루 끝(1) · 겹: { 그림, 굵기, 색, 진하기, 밝기 }
	local lines = {
		{ at = 0, set = { { soft, 2.2, P.main, 0.5, 1.4 }, { "", 0.5, P.main, 0.85, 1.6 }, { "", 0.18, P.hot, 1, 2.2 } } },
		{ at = 0.2, set = { { soft, 1.3, P.deep, 0.4, 1.6 }, { "", 0.16, P.main, 0.7, 2.2 } } },
	}
	local terrain = Workspace.Terrain
	local t0 = os.clock()
	local hist = {} -- 줄마다 찍힌 점 { p, t, env, tan }
	for i in lines do
		hist[i] = {}
	end
	local segs = {}
	local function draw(l, a, b) -- 점 a → b (방향은 a.tan, b.tan)
		local c = b.p - a.p
		local u = c.Unit
		local k = c.Magnitude / (1.5 * (1 + math.clamp((a.tan:Dot(u) + b.tan:Dot(u)) / 2, 0, 1)))
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		for _, x in { { a0, a }, { a1, b } } do
			local side = if math.abs(x[2].tan.Y) < 0.95 then Vector3.yAxis else Vector3.xAxis
			x[1].CFrame = CFrame.fromMatrix(x[2].p, x[2].tan, x[2].tan:Cross(side).Unit)
			x[1].Parent = terrain
		end
		local beams = {}
		for _, x in l.set do
			local bm = Instance.new("Beam")
			bm.Attachment0, bm.Attachment1 = a0, a1
			bm.Texture = x[1]
			bm.TextureMode = Enum.TextureMode.Stretch
			bm.TextureLength = 1
			bm.TextureSpeed = 0
			bm.FaceCamera = true
			bm.Segments = 10
			bm.CurveSize0, bm.CurveSize1 = k, k
			bm.Color = ColorSequence.new(Kit.tone(x[3]))
			bm.LightEmission = 0.6
			bm.LightInfluence = 0
			bm.Brightness = Kit.gain(x[3], x[5]) * Kit.TONE.bright * G
			bm.Transparency = NumberSequence.new(1 - x[4])
			bm.Width0, bm.Width1 = 0, 0
			bm.Parent = a0
			table.insert(beams, { b = bm, w = x[2], a = x[4] })
		end
		table.insert(segs, { a0 = a0, a1 = a1, t0 = a.t, t1 = b.t, e0 = a.env, e1 = b.env, beams = beams })
	end
	local function push(i: number, pos: Vector3, now: number)
		local h = hist[i]
		local n = #h
		if n > 0 and (pos - h[n].p).Magnitude < 0.12 then
			return
		end
		local e = math.clamp((now - t0) / (dur * 0.45), 0, 1)
		table.insert(h, { p = pos, t = now, env = 0.12 + 0.88 * e * e * (3 - 2 * e) })
		n += 1
		if n == 2 then
			h[1].tan = (h[2].p - h[1].p).Unit
		elseif n > 2 then
			local c1, c2 = h[n - 1].p - h[n - 2].p, h[n].p - h[n - 1].p
			local d1, d2 = c1.Magnitude, c2.Magnitude
			local v = c1 / d1 * d2 + c2 / d2 * d1 -- 짧은 토막 쪽 방향을 더 따름(원 위의 점이면 그 자리의 접선)
			h[n - 1].tan = if v.Magnitude > 0.01 then v.Unit else c2.Unit
			if n == 3 then -- 첫 점은 둘째 점의 방향을 되비춘 것
				local u = c1.Unit
				h[1].tan = (u * 2 * u:Dot(h[2].tan) - h[2].tan).Unit
			end
			draw(lines[i], h[n - 2], h[n - 1])
		end
	end
	local function finish() -- 남은 마지막 토막
		for i, l in lines do
			local h = hist[i]
			local n = #h
			if n >= 2 then
				local a, b = h[n - 1], h[n]
				local u = (b.p - a.p).Unit
				b.tan = (u * 2 * u:Dot(a.tan) - a.tan).Unit
				draw(l, a, b)
			end
		end
	end
	local done = false
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		if now - t0 <= dur then
			local m, b = WeaponMarks.pos(ch, "Muzzle"), WeaponMarks.pos(ch, "Base")
			if m and b then
				for i, l in lines do
					push(i, m:Lerp(b, l.at), now)
				end
			end
		elseif not done then
			done = true
			finish()
		end
		for i = #segs, 1, -1 do
			local s = segs[i]
			local f0, f1 = math.clamp(1 - (now - s.t0) / LIFE, 0, 1), math.clamp(1 - (now - s.t1) / LIFE, 0, 1)
			if f1 <= 0 then
				s.a0:Destroy()
				s.a1:Destroy()
				table.remove(segs, i)
			else
				for _, x in s.beams do
					x.b.Width0, x.b.Width1 = x.w * W * f0 * s.e0, x.w * W * f1 * s.e1
					x.b.Transparency = NumberSequence.new(1 - x.a * math.min(1, f0 * 1.6), 1 - x.a * math.min(1, f1 * 1.6))
				end
			end
		end
		if done and #segs == 0 then
			conn:Disconnect()
		end
	end)
end
local function gateOf(ch: Model?, dir: Vector3, n: number): Vector3?
	local r = ch and ch:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then aimFrame(r, dir):PointToWorldSpace(GATE[n] or GATE[1]) else nil
end
function Vfx.staffOpen(ch: Model?, dir: Vector3, P, lead: number, big: boolean, n: number)
	local r = ch and ch:FindFirstChild("HumanoidRootPart")
	if not (ch and r and r:IsA("BasePart")) then
		return
	end
	local function at(): Vector3?
		return if r.Parent then gateOf(ch, dir, n) else nil
	end
	local open = math.min(0.07, lead)
	local sw = SWING[n] or SWING[1]
	local rate = lead / sw.hit -- 동작 재생 속도에 맞춤
	Kit.after(sw.a * rate, function()
		staffArc(ch, P, (sw.b - sw.a) * rate, if big then 1.1 else 0.95)
		Sfx.play("whoosh", r.Position, if big then 0.95 elseif n == 2 then 1.35 else 1.2, if big then 0.6 else 0.4)
	end)
	if big then -- 뒤로 늘어뜨린 지팡이 머리로 빛이 두 번 빨려 든다
		for _, k in { 0.3, 0.52 } do
			Kit.after(lead * k, function()
				local m = WeaponMarks.pos(ch, "Muzzle")
				if m then
					Layers.converge(m, P, if k > 0.4 then 2.4 else 1.8, 10)
				end
			end)
		end
	end
	Kit.after(lead - open, function()
		if big then
			sigil(at, dir, 1.35, P, open + 0.36, { fadeOut = 0.2 })
		else
			sigil(at, dir, 1, P, open + 0.26)
			if n == 2 then -- 앞에 작은 것 하나 더
				Kit.after(0.03, function()
					sigil(function()
						local c = at()
						return c and c + dir * 2.3
					end, dir, 0.62, P, open + 0.2)
				end)
			end
		end
	end)
end
function Vfx.staffShot(ch: Model?, dir: Vector3, P, big: boolean, mine: boolean, n: number)
	local m = gateOf(ch, dir, n) or muzzleOf(ch, dir)
	local r = ch and ch:FindFirstChild("HumanoidRootPart")
	if not m then
		return
	end
	local G = P.glow or 1
	local k = if big then 1.4 else 1
	local perp = CFrame.lookAt(m, m + dir) * CFrame.Angles(math.rad(-90), 0, 0)
	-- 꿰뚫는 순간: 별빛 + 앞으로 밀려 나가며 커지는 고리 둘 + 바람 가닥 + 앞으로 튀는 빛 바늘
	Kit.board("rc_glint_0" .. tostring(rng:NextInteger(0, 6)), m + dir * 0.4, 2.8 * k, P.hot, { life = 0.13, from = 0.5, grow = 1.25, rot = rng:NextNumber(0, 90), fadeOut = 0.08, bright = 2.5 * G })
	for i = 0, 1 do
		Kit.after(i * 0.035, function()
			local p = Kit.plane("ig_ring", perp * CFrame.new(0, 0.6 + i * 1.7, 0), (2.6 + i * 1.2) * k, if i == 0 then P.hot else P.main, { life = 0.2, from = 0.25, grow = 1, fadeOut = 0.13, bright = (2.4 - i * 0.5) * G, double = true })
			if p then
				Kit.tween(p, 0.2, { Position = p.Position + dir * 1.6 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			end
		end)
	end
	Kit.plane("windline", perp * CFrame.new(0, 0.9, 0), 3 * k, P.main, { life = 0.22, from = 0.35, grow = 1.2, spin = 700, fadeOut = 0.14, t0 = 0.2, bright = 1.8 * G, double = true })
	Detail.basic(Detail.muzzle, m, dir, P, big, { mine = mine, tier = 2 })
	Kit.emit(CFrame.lookAt(m, m + dir), { -- 마법진이 부서지며 흩어지는 룬 글자
		tex = "runes", n = if big then 12 else 7, box = Vector3.new(3.4 * k, 3.4 * k, 0.2), life = { 0.3, 0.55 }, size = { 0.75 * k, 0.35 }, color = { P.hot, P.main }, bright = 1.9 * G, le = 0.6,
		speed = { 5, 11 }, dir = "Front", spread = 70, drag = 4, rotSpeed = { -120, 120 }, transp = { 0, 0.2, 1 },
	})
	Kit.flash(m, P.main, if big then 11 else 7, 0.12, if big then 1.1 else 0.7)
	Sfx.layer("swing", m, { pitch = if big then 1.0 else 1.4, vol = if big then 0.9 else 0.6, mine = mine })
	-- 1·2타: 내디딘 발밑에 짧은 먼지 / 3타: 꽂은 자리에 큰 마법진
	if not (r and r:IsA("BasePart")) then
		return
	end
	local fwd = aimFrame(r, dir).LookVector
	local g = Kit.ground(r.Position + fwd * (if big then 2.6 else 1.4)) -- 3타는 내려찍는 앞쪽(뒤에서 봐도 보이게)
	if not g then
		return
	end
	if not big then
		Layers.dustPuff(g, P, 1.5, 1)
		return
	end
	Kit.floor("mc_outer", g, 13, P.main, { life = 0.95, from = 0.1, grow = 1, spin = 50, fadeOut = 0.4, bright = 2.3 * G, ease = "out", z = 5 })
	Kit.floor("mc_star", g, 10.4, P.hot, { life = 0.8, from = 0.1, grow = 1, spin = -80, fadeOut = 0.35, bright = 2 * G, ease = "out", z = 6 })
	Kit.floor("mc_core", g, 5, P.hot, { life = 0.6, from = 0.2, grow = 1, spin = 200, fadeOut = 0.3, bright = 2.2 * G, ease = "out", z = 7 })
	Layers.crack(g, P, 7.5, nil, { grow = 0.1, life = 0.5, bright = 2.2, scarLife = 1.4 })
	Layers.shock(g, P, 6.5, { wind = true, sfx = false })
	Layers.dustSkirt(g, P, 0.5, 9, { sfx = false, r0 = 1.4 })
	Kit.emit(g + Vector3.new(0, 0.3, 0), { -- 원 둘레에서 떠오르는 룬
		tex = "runes", n = 16, shape = "Cylinder", style = "Surface", box = Vector3.new(10, 0.3, 10), life = { 0.5, 0.95 }, size = { 0.85, 0.5 }, color = { P.hot, P.main }, bright = 1.9 * G, le = 0.6,
		speed = { 3, 7 }, dir = "Top", spread = 6, drag = 1.5, transp = { 0, 0.15, 1 },
	})
	Kit.emit(g + Vector3.new(0, 0.4, 0), { -- 위로 솟는 빛 티끌
		tex = "svd_dot", n = 26, shape = "Cylinder", box = Vector3.new(8, 0.4, 8), life = { 0.4, 0.9 }, size = { 0.16, 0.12, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3.2, speed = { 6, 14 }, dir = "Top", spread = 14, drag = 2.2, z = 1,
	})
	Kit.flash(g + Vector3.new(0, 1.5, 0), P.main, 13, 0.16, 1)
	Sfx.layer("rubble", g, { vol = 0.7, mine = mine })
	if mine then
		ScreenFx.impact(0.22, P.main)
	end
end



local missileTpl: Model? = nil
local function missileModel(big: boolean): Model?
	if not missileTpl then
		local lib = game:GetService("ReplicatedStorage"):FindFirstChild("VFX")
		local m = lib and lib:FindFirstChild("ArcaneMissile")
		missileTpl = if m and m:IsA("Model") then m else nil
	end
	if not missileTpl then
		return nil
	end
	local m = missileTpl:Clone()
	if big then
		m:ScaleTo(1.45)
	end
	local rune = m:FindFirstChild("Rune")
	if rune and rune:IsA("BasePart") and not big then
		rune.Transparency = 1
	end
	m.Parent = fxFolder()
	return m
end

local function boltShatter(pos: Vector3, dir: Vector3, P, big: boolean)
	local G = P.glow or 1
	Layers.impact(pos, P, if big then 1.5 else 1.0, if big then 2 else 1)
	Detail.basic(Detail.hit, pos, -dir, P, if big then 2 else 1, { mine = Detail.near(pos), tier = 2, spread = 80, s = if big then 1 else 0.85 }) -- 12-18 디테일 층(마법사 등급)
	local face = CFrame.lookAt(pos, pos - dir) * CFrame.Angles(math.rad(-90), 0, 0)
	Kit.plane("circle_rune", face, if big then 4.4 else 2.8, P.main, { life = 0.26, from = 0.4, grow = 1.1, spin = -480, fadeOut = 0.16, bright = 2 * G, double = true })
	-- 수정 조각: 깨진 유리 조각이 튕겨 나가며 돌고 사라짐
	local n = if big then 8 else 5
	for i = 1, n do
		local d = (Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.4, 1), rng:NextNumber(-1, 1)) - dir * 0.8).Unit
		local s = rng:NextNumber(0.12, 0.26) * (if big then 1.4 else 1)
		local shard = part({ Size = Vector3.new(s * 0.6, s * 0.6, s * 2.2), Color = P.main, Material = Enum.Material.Glass, Transparency = 0.25,
			CFrame = CFrame.lookAt(pos, pos + d) * CFrame.Angles(0, 0, rng:NextNumber(0, 6)) })
		shard.Material = Enum.Material.Glass
		local spd = rng:NextNumber(7, 13)
		local life = rng:NextNumber(0.28, 0.42)
		tween(shard, life, { CFrame = CFrame.lookAt(pos + d * spd * life, pos + d * (spd * life + 1)) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), Transparency = 1, Size = shard.Size * 0.4 })
		Debris:AddItem(shard, life + 0.05)
	end
	Kit.emit(pos, { tex = "runes", n = if big then 6 else 3, life = { 0.4, 0.6 }, size = { 0.8, 0.4 }, color = P.main, bright = 1.8 * G, le = 0.6, speed = { 3, 6 }, drag = 2, transp = { 0, 1 }, acc = Vector3.new(0, 2, 0) })
end

-- 12-16 서버 투사체 따라 그리기(마력탄·화염구): 서버는 보이지 않는 판정 부품(이름 name)을 CombatFX 에 날리고,
--   클라이언트가 지팡이 머리에서 그 부품 쪽으로 매끄럽게 따라가는 모양을 그린다. 부품이 사라지면(맞음·벽·사거리) 그 자리에서 터짐
--   kind: "bolt"(마력탄 — 비전 수정 창) · "fire"(화염구 — 불꽃 혀 메시가 흔들리며 뒤로 끌림, 터짐은 스킬 쪽 M_FireballBoom)
function Vfx.follow(name: string, P, kind: string, big: boolean, ch: Model?, scale: number?)
	task.spawn(function()
		local folder = Workspace:FindFirstChild("CombatFX") or Workspace:WaitForChild("CombatFX", 2)
		local srv = folder and folder:WaitForChild(name, 1.5)
		if not (srv and srv:IsA("BasePart")) then
			return
		end
		local fire = kind == "fire"
		local G = P.glow or 1
		local dir = srv.CFrame.LookVector
		local start = (if fire then ch and WeaponMarks.pos(ch, "Muzzle") else gateOf(ch, dir, if big then 3 else 1)) or srv.Position -- 평타는 마법진 한가운데서
		local K = if big then 1.45 else 1
		local model = if fire then nil else missileModel(big)
		local body: BasePart
		local extra: { Instance } = {}
		local helix: BasePart? = nil
		local crystal: BasePart? = nil
		local rel: { [BasePart]: CFrame } = {}
		if model then
			body = model.PrimaryPart :: BasePart
			for _, p in model:GetChildren() do
				if p:IsA("BasePart") then
					rel[p] = body.CFrame:ToObjectSpace(p.CFrame)
				end
			end
			helix = model:FindFirstChild("Helix") :: BasePart?
			crystal = model:FindFirstChild("Crystal") :: BasePart?
		else -- 화염구: 흰 심지 공 + 본색 겉불 + 뒤로 끌리는 불꽃 혀 메시 셋(돌아가며 보였다 숨으며 일렁임)
			local R = 0.75 * (scale or 1)
			-- 12-18 사용자 「화염구가 그냥 동그라미 빨간 구」: 흰 심지 · 반투명 본색 · 일렁이는 겉불 두 겹(공 네 겹)
			local bs = Skin.balls("fire", start, R * 1.1, P)
			body = bs[1]
			for i = 2, #bs do
				table.insert(extra, bs[i])
			end
		end
		local flames: { MeshPart } = {}
		local flamesFF: { MeshPart } = {}
		local smokeH: BasePart? = nil
		local flameH: BasePart? = nil
		local emberH: BasePart? = nil
		local flameNames = Assets.sets.flame
		local FFK = 1.25 -- 겉불(ForceField) 불꽃 혀 크기
		if fire then
			for _, nm in flameNames do
				local fm = Kit.mesh(nm, CFrame.new(start), Vector3.new(1.1, 1.7, 1.1) * (scale or 1), P.main, { t0 = 1 })
				if fm then
					table.insert(flames, fm)
				end
				local ff = Kit.mesh(nm, CFrame.new(start), Vector3.new(1.1, 1.7, 1.1) * FFK * (scale or 1), P.main, { t0 = 1, material = Enum.Material.ForceField })
				if ff then
					table.insert(flamesFF, ff)
				end
			end
			smokeH = Kit.emit(CFrame.new(start), { tex = "smoke_a", rate = 18, dur = 2, box = Vector3.one * 0.8, life = { 0.5, 0.8 }, size = { 1.6, 3 }, color = P.dark, bright = 1, li = 0.5, speed = { 0, 1 }, transp = { 0.45, 1 } })
			-- 12-18 질감 층: 공 겉에서 계속 타오르는 진짜 불길 그림(뒤로 남음) + 깜빡이는 불씨
			local sc = scale or 1
			flameH = Kit.emit(CFrame.new(start), {
				tex = "sv_flame", rate = 60, dur = 4, shape = "Sphere", box = Vector3.one * 1.3 * sc, life = { 0.18, 0.3 }, size = { 1.5 * sc, 1.1 * sc, 0.3 * sc },
				color = { P.hot, P.main, P.deep }, le = 0.75, bright = 2.6, transp = { 0.1, 0.3, 1 }, speed = { 0.5, 2 }, acc = Vector3.new(0, 3, 0), rot = { 0, 360 }, fps = 50, z = 2,
			})
			emberH = Kit.emit(CFrame.new(start), {
				tex = "svd_dot", rate = 70, dur = 4, shape = "Sphere", box = Vector3.one * 1.2 * sc, life = { 0.4, 0.8 }, size = { 0.13, 0.1, 0 }, color = { P.hot, P.main }, le = 0.6, bright = 3.2,
				transp = { 0.1, 0.7, 0.1, 0.6, 0.2, 1 }, speed = { 1, 3 }, spread = 180, acc = Vector3.new(0, 4, 0), drag = 1.5, z = 1,
			})
		end
		local flameAt, flameI = 0, 1
		local light = Instance.new("PointLight")
		light.Color = Kit.tone(P.main)
		light.Range = if fire then 14 elseif big then 12 else 9
		light.Brightness = if fire then 2.2 else 1.6
		light.Shadows = false
		light.Parent = body
		-- 꼬리들(몸 기준 붙임점)
		local function trail(a: Vector3, b: Vector3, c0: Color3, c1: Color3, life: number, t0: number, le: number, tex: string?, parentPart: BasePart?)
			local pp = parentPart or body
			local x0 = Instance.new("Attachment")
			x0.Position = a
			x0.Parent = pp
			local x1 = Instance.new("Attachment")
			x1.Position = b
			x1.Parent = pp
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = x0, x1
			tr.FaceCamera = tex == nil
			tr.Lifetime = life
			tr.Color = ColorSequence.new(Kit.tone(c0), Kit.tone(c1))
			tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, t0), NumberSequenceKeypoint.new(1, 1) })
			tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.15) })
			tr.LightEmission = le
			tr.LightInfluence = 0
			tr.Brightness = Kit.gain(c1, 1.2 * G) * Kit.TONE.bright
			if tex and Assets.tex[tex] then
				tr.Texture = Assets.tex[tex].id
				tr.TextureMode = Enum.TextureMode.Stretch
			end
			tr.Parent = pp
			return tr
		end
		local trails = {}
		if fire then
			local sc = scale or 1
			table.insert(trails, trail(Vector3.new(0, 0.6 * sc, 0), Vector3.new(0, -0.6 * sc, 0), P.hot, P.deep, 0.45, 0.05, 0.6)) -- 12-18 저녁: 꼬리 길게(뒤에서 봐도 날아가는 줄이 남게)
			-- 넓고 옅은 겉 꼬리(심지 꼬리 뒤로 번지는 열기)
			table.insert(trails, trail(Vector3.new(0, 1.3 * sc, 0), Vector3.new(0, -1.3 * sc, 0), P.main, P.dark, 0.65, 0.6, 0.45))
		else
			table.insert(trails, trail(Vector3.new(0, 0.1 * K, 0), Vector3.new(0, -0.1 * K, 0), P.hot, P.main, 0.16, 0, 0.7)) -- 심지
			table.insert(trails, trail(Vector3.new(0, 0.42 * K, 0), Vector3.new(0, -0.42 * K, 0), P.main, P.deep, 0.24, 0.55, 0.4)) -- 넓은 빛 꼬리
			if helix then -- 리본 끝(뒤쪽 반지름 0.4 자리 둘) — 리본이 돌면 나선으로 남음
				local hz = rel[helix].Position.Z
				for _, sgn in { 1, -1 } do
					table.insert(trails, trail(Vector3.new(0.4 * K * sgn, 0, hz + 0.9 * K), Vector3.new(0.4 * K * sgn, 0, hz + 1.05 * K), P.hot, P.main, 0.3, 0.1, 0.7, nil, helix))
				end
			end
		end
		local holder = Kit.emit(CFrame.new(start), {
			tex = if fire then "spark" else "twinkle", rate = if fire then 60 elseif big then 46 else 30, dur = 4,
			life = if fire then { 0.25, 0.45 } else { 0.2, 0.36 }, size = if fire then { 0.9, 0.5, 0 } else { 0.5, 0.25, 0 },
			color = { P.hot, P.main }, bright = 2 * G, le = 0.8, speed = if fire then { 2, 5 } else { 1, 3 },
			acc = if fire then Vector3.new(0, 6, 0) else Vector3.zero, drag = 2, rotSpeed = { -180, 180 }, box = Vector3.one * 0.8 * K, shape = "Sphere",
		})
		local runeH = if fire then nil else Kit.emit(CFrame.new(start), { -- 룬 글자 부스러기(천천히 떠오르며 사라짐)
			tex = "runes", rate = if big then 14 else 8, dur = 4, life = { 0.45, 0.7 }, size = { 0.55 * K, 0.3 }, color = P.main, bright = 1.6 * G, le = 0.5,
			speed = { 0.5, 1.5 }, acc = Vector3.new(0, 1.2, 0), transp = { 0.1, 1 }, box = Vector3.one * 0.6 * K, shape = "Sphere",
		})
		local pos = start
		local last = srv.Position
		local prev = last
		local conn
		local t0 = os.clock()
		local nextRing = 0
		local gone = 0
		conn = RunService.RenderStepped:Connect(function(dt)
			local alive = srv.Parent ~= nil and srv:GetAttribute("EndBy") == nil -- 12-17: 서버가 끝난 까닭(EndBy)을 적으면 끝난 것
			if alive then
				prev = last
				last = srv.Position
				local mv = last - prev
				if mv.Magnitude > 0.05 then
					dir = mv.Unit
				end
			end
			local np = pos:Lerp(last, math.min(1, dt * (if os.clock() - t0 < 0.1 then 16 else 28)))
			if not fire and alive then -- 12-23 지팡이를 길게 찌르며 쏘므로 시작 자리가 판정 부품보다 앞이다 → 뒤로 빨려 가지 않고 앞으로 천천히 나아가며 기다림
				local ahead = (pos - last):Dot(dir)
				if ahead > 0 then
					np = pos + dir * math.min(dt * 26, ahead) + (last - pos - dir * (last - pos):Dot(dir)) * math.min(1, dt * 12)
				end
			end
			gone += (np - pos).Magnitude
			pos = np
			local t = os.clock() - t0
			local cf = CFrame.lookAt(pos, pos + dir)
			if model then
				body.CFrame = cf
				for p, r in rel do
					if p == helix then
						p.CFrame = cf * r * CFrame.Angles(0, 0, t * 16)
					elseif p == crystal then
						p.CFrame = cf * r * CFrame.Angles(0, 0, t * 5)
					elseif p ~= body then
						p.CFrame = cf * r * (if p.Name == "Rune" then CFrame.Angles(0, 0, -t * 6) else CFrame.Angles(0, 0, t * 5))
					end
				end
				if big and gone >= nextRing then -- 큰 탄: 지나는 자리마다 마법진 고리가 남음
					nextRing = gone + 3.4
					Kit.plane("circle_rune", cf * CFrame.Angles(math.rad(-90), 0, 0), 2.8, P.main, { life = 0.32, from = 0.6, grow = 1.3, spin = 300, fadeOut = 0.2, bright = 1.8 * G, double = true })
				end
			else
				body.CFrame = cf * CFrame.Angles(0, 0, t * 9)
				for _, x in extra do
					(x :: BasePart).CFrame = CFrame.new(pos)
				end
				if #flames > 0 then -- 불꽃 혀: 뒤(날아가는 반대쪽)를 향해, 0.05초마다 다른 모양 하나만 보임
					if t >= flameAt then
						flameAt = t + 0.05
						flameI = flameI % #flames + 1
					end
					local back = CFrame.lookAt(pos, pos - dir) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.Angles(0, t * 7, 0)
					for k, fm in flames do
						local pv = Assets.pivot[flameNames[k]] or Vector3.zero
						fm.CFrame = back * CFrame.new(-pv * Vector3.new(1.1, 1.7, 1.1) * (scale or 1) + Vector3.new(0, -0.4 * (scale or 1), 0))
						fm.Transparency = if k == flameI then 0.5 else 1
						fm.Color = Kit.tone(if k == flameI then P.main else P.hot)
						local ff = flamesFF[k]
						if ff then -- 겉불: 한 칸 늦은 모양(겹쳐 일렁이게)
							local j = (flameI % #flames) + 1
							ff.CFrame = back * CFrame.Angles(0, 1.3, 0) * CFrame.new(-pv * Vector3.new(1.1, 1.7, 1.1) * FFK * (scale or 1) + Vector3.new(0, -0.4 * (scale or 1), 0))
							ff.Transparency = if k == j then 0 else 1
						end
					end
				end
			end
			for _, hh in { holder, runeH, smokeH, flameH, emberH } do
				if hh and hh.Parent then
					hh.CFrame = CFrame.new(pos)
				end
			end
			-- 12-17: 끝 사거리(EndBy=range)면 맞은 게 없다 — 부서짐·꼬리·연기 없이 그 자리에서 바로 지운다
			if not alive and srv:GetAttribute("EndBy") == "range" and (pos - last).Magnitude < 0.6 then
				conn:Disconnect()
				for _, tr in trails do
					tr:Destroy()
				end
				light:Destroy()
				for _, hh in { holder, runeH, smokeH, flameH, emberH } do
					if hh then
						hh:Destroy()
					end
				end
				for _, fm in flames do
					fm:Destroy()
				end
				for _, fm in flamesFF do
					fm:Destroy()
				end
				for _, x in extra do
					x:Destroy()
				end
				if model then
					model:Destroy()
				else
					body:Destroy()
				end
				return
			end
			if not alive and (pos - last).Magnitude < 0.4 then
				conn:Disconnect()
				if not fire then
					boltShatter(pos, dir, P, big)
					-- 12-17 마법사 LX 얹기(맞는 자리): 마력탄이 부서지는 자리에 LX — 보통 탄 = 별 + 불티 · 큰 탄(3타) = 맞는 자리 터짐
					local pn = Layers.palName(P)
					if pn and LX.has(pn) then
						if big then
							LX.burst(pos, 0.42, P, pn, { amt = 0.6, zb = 2, tk = Detail.tk() })
						else
							LX.burst(pos, 0.3, P, pn, { light = true, zb = 2 })
						end
					end
				end
				for _, tr in trails do
					tr.Enabled = false
				end
				light.Enabled = false
				for _, hh in { holder, runeH, smokeH, flameH, emberH } do
					if hh then
						hh:ClearAllChildren()
					end
				end
				if model then
					for p in rel do
						if p ~= body then
							tween(p, 0.06, { Transparency = 1 })
						end
					end
					Debris:AddItem(model, 0.4)
				else
					for _, fm in flames do
						fm:Destroy()
					end
					for _, fm in flamesFF do
						fm:Destroy()
					end
					tween(body, 0.08, { Transparency = 1 })
					Debris:AddItem(body, 0.3)
					for _, x in extra do
						tween(x, 0.1, { Transparency = 1 })
						Debris:AddItem(x, 0.3)
					end
				end
			end
		end)
	end)
end

-- 12-16 날아가는 표창(모양만 — 판정은 서버 투사체, 보이지 않음): 블렌더 표창(ReplicatedStorage.VFX.Shuriken, tools/shuriken_model.py)이
--   눕혀진 채 빠르게 돌며 날아가고, 뒤로 진보라 가는 꼬리 두 줄. 벽·몬스터에 닿으면 0.3초 박혔다가 사라지며 쇳불티
--   (사용자 「표창 지금 이 모양이다? 블렌더로 화살 만든 것처럼 만들어」 — 예전엔 서버의 회색 네모판이 그대로 날아감)
function Vfx.shuriken(a: Vector3, dir: Vector3, speed: number, range: number, P)
	if dir.Magnitude < 0.01 or Kit.lod(a) == 0 then
		return
	end
	dir = dir.Unit
	local lib = game:GetService("ReplicatedStorage"):FindFirstChild("VFX")
	local src = lib and lib:FindFirstChild("Shuriken")
	if not (src and src:IsA("Model")) then
		return
	end
	local m = src:Clone()
	local star = m.PrimaryPart :: BasePart
	m.Parent = fxFolder()
	local G = P.glow or 1
	do -- 어두운 던전에서 작은 쇳조각이 묻히지 않게 보라 테두리(Highlight) — 날 모양이 또렷이 읽힌다
		local hl = Instance.new("Highlight")
		hl.Adornee = m
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.OutlineColor = Kit.tone(P.main)
		hl.OutlineTransparency = 0.1
		hl.FillTransparency = 1 -- 속은 쇠 그대로(채우면 분홍 플라스틱처럼 보임)
		hl.Parent = m
	end
	-- 꼬리는 돌지 않는 보이지 않는 받침에(표창이 돌아도 꼬리는 곧게)
	local holder = part({ Transparency = 1, Size = Vector3.new(0.1, 0.1, 0.1), CFrame = CFrame.lookAt(a, a + dir) })
	local function trail(y: number, w: number, c0: Color3, c1: Color3, life: number, t0: number)
		local x0 = Instance.new("Attachment")
		x0.Position = Vector3.new(0, y + w, 0)
		x0.Parent = holder
		local x1 = Instance.new("Attachment")
		x1.Position = Vector3.new(0, y - w, 0)
		x1.Parent = holder
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = x0, x1
		tr.FaceCamera = true
		tr.Lifetime = life
		tr.Color = ColorSequence.new(Kit.tone(c0), Kit.tone(c1))
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, t0), NumberSequenceKeypoint.new(1, 1) })
		tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) })
		tr.LightEmission = 0 -- 진한 색(§2-1)
		tr.LightInfluence = 0
		tr.Brightness = Kit.gain(c0, 3 * G) * Kit.TONE.bright
		tr.Parent = holder
	end
	trail(0, 0.03, P.main, P.deep, 0.09, 0.2) -- 가는 꼬리 하나만(넓은 결은 보라 막대처럼 보여 뺌)
	local tilt = CFrame.Angles(math.rad(rng:NextNumber(-12, 12)), 0, math.rad(rng:NextNumber(-10, 10)))
	local spin0 = rng:NextNumber(0, math.pi * 2)
	local SPIN = 34 -- 초당 라디안
	local t0c = os.clock()
	local function place(pos: Vector3, extra: number?)
		local cf = CFrame.lookAt(pos, pos + dir)
		holder.CFrame = cf
		star.CFrame = cf * tilt * CFrame.Angles(0, spin0 + (extra or (os.clock() - t0c) * SPIN), 0)
	end
	local ex = { fxFolder(), Workspace:FindFirstChild("CombatFX") }
	for _, pl in Players:GetPlayers() do
		if pl.Character then
			table.insert(ex, pl.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ex
	local pos, gone = a, 0
	place(pos)
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local step = math.min(speed * dt, range - gone)
		local hit = Workspace:Raycast(pos, dir * step, params)
		local np = if hit then hit.Position else pos + dir * step
		gone += (np - pos).Magnitude
		pos = np
		place(pos)
		if hit or gone >= range - 0.01 then
			conn:Disconnect()
			if hit then -- 박힘: 날 하나가 0.25칸 들어간 채 잠깐 + 쇳불티(작게)
				local stuck = (os.clock() - t0c) * SPIN
				place(pos + dir * 0.25, stuck)
				Kit.emit(pos - dir * 0.2, {
					tex = "spark", n = 6, life = { 0.08, 0.18 }, size = { 0.22, 0.12, 0 }, color = { Color3.fromRGB(230, 225, 255), P.main }, le = 0, bright = 4 * G,
					speed = { 18, 34 }, drag = 10, spread = 70, dir = "Back", orient = "VelocityParallel", squash = { 2.4, 1, 0.4 }, rot = { 0, 0 }, z = 2,
				})
				task.delay(0.3, function()
					m:Destroy()
				end)
				Debris:AddItem(holder, 0.4)
			else -- 12-17 끝 사거리: 꼬리째 바로 사라짐
				m:Destroy()
				holder:Destroy()
			end
		end
	end)
end

---------------------------------------------------------------- 폭발 · 바닥 충격파 · 광선 · 장판 (2차: VfxFx)
local groundAt = Kit.ground

function Vfx.burst(pos: Vector3, r: number, color: Color3, dur: number, el: string?)
	Fx.explosion(pos, r, color, dur, el)
end

function Vfx.disc(pos: Vector3, r: number, color: Color3, dur: number, el: string?)
	Fx.nova(pos, r, color, dur, el)
end

function Vfx.beam(a: Vector3, b: Vector3, w: number, h: number, color: Color3, hold: number, dur: number, el: string?)
	Fx.beam(a, b, w, h, color, hold, dur, el)
end

function Vfx.zone(pos: Vector3, r: number, color: Color3, hold: number, dur: number, el: string?)
	Fx.zone(pos, r, color, hold, dur, el)
end

-- 부채꼴·직선 예고 · 날아가는 탄 · 상태 표시 (12-11 추가: 서버 이벤트 cone · lane · proj · aura · fx 로도 부를 수 있다)
function Vfx.cone(pos: Vector3, dir: Vector3, r: number, deg: number, color: Color3, hold: number, dur: number, soft: boolean?)
	Fx.cone(pos, dir, r, deg, color, hold, dur, soft)
end

function Vfx.lane(a: Vector3, b: Vector3, w: number, color: Color3, hold: number, dur: number)
	Fx.lane(a, b, w, color, hold, dur)
end

function Vfx.projectile(a: Vector3, b: Vector3, speed: number, color: Color3, el: string?, r: number?)
	Fx.projectile(a, b, speed, color, el, r)
end

function Vfx.aura(target: BasePart, kind: string, dur: number)
	Fx.aura(target, kind, dur)
end

-- 이름으로 부르는 이펙트(시험장 /vfx · 나중에 스킬에 연결): 목록은 VfxFx.order
function Vfx.play(name: string, pos: Vector3, dir: Vector3, arg: any)
	local fn = Fx.named[name]
	if fn then
		fn(pos, dir, arg)
		return true
	end
	return false
end

---------------------------------------------------------------- 몬스터가 부서짐 (원작: 빛나는 먼지로)
local SHARD = Color3.fromRGB(214, 198, 246)
function Vfx.crumble(pos: Vector3, s: number)
	if Settings.get("lowFx") then -- 설정 「효과 줄이기」: 부스러기 생략
		return
	end
	s = math.clamp(s, 0.6, 4)
	for _ = 1, math.clamp(math.floor(6 + s * 4), 6, 16) do
		local d = rng:NextUnitVector()
		d = Vector3.new(d.X, math.abs(d.Y) * 0.6 + 0.15, d.Z).Unit
		local k = s * rng:NextNumber(0.7, 1.3)
		local p = part({
			Color = SHARD, Size = Vector3.new(0.22, 0.6, 0.1) * k,
			CFrame = CFrame.new(pos + d * s * 0.6) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6)),
		})
		local t = rng:NextNumber(0.45, 0.85)
		tween(p, t, {
			Position = pos + d * s * rng:NextNumber(2, 4), Size = Vector3.one * 0.03,
			Orientation = p.Orientation + Vector3.new(rng:NextNumber(-200, 200), rng:NextNumber(-200, 200), 0),
		})
		Debris:AddItem(p, t + 0.05)
	end
	for _ = 1, math.clamp(math.floor(5 + s * 3), 5, 12) do -- 천천히 떠오르는 빛가루
		local off = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.5, 1), rng:NextNumber(-1, 1)) * s * 1.2
		local m = part({ Color = SHARD, Size = Vector3.one * rng:NextNumber(0.1, 0.18), CFrame = CFrame.new(pos + off) })
		local t = rng:NextNumber(0.9, 1.5)
		tween(m, t, { Position = pos + off + Vector3.new(0, rng:NextNumber(2, 4.5), 0), Size = Vector3.one * 0.02, Transparency = 0.7 }, Enum.EasingStyle.Sine, nil, rng:NextNumber(0, 0.25))
		Debris:AddItem(m, t + 0.35)
	end
	flash(pos, SHARD, 7 * s, 0.07)
	-- 2차(12-11): 가시 별 한 번 + 옅은 연기 + 떠오르는 반짝임
	Kit.emit(pos, { tex = "burst_star", n = 1, life = 0.16, size = { s * 2.4, s * 3.6 }, color = Kit.hot(SHARD, 0.6), bright = 2.4, le = 0.5, z = 0.5 })
	Kit.emit(pos, { tex = "smoke_a", n = 2, box = Vector3.one * s, life = { 0.6, 0.9 }, size = { s * 1.4, s * 2.4 }, color = Color3.fromRGB(120, 110, 140), li = 0.2, transp = { 0.35, 0.5, 1 }, speed = { 0.5, 1.5 }, z = -1 })
	Kit.emit(pos, {
		tex = "twinkle", n = math.clamp(math.floor(4 + s * 3), 4, 12), box = Vector3.one * s * 1.6, life = { 0.8, 1.4 }, size = { 0, 0.5, 0 },
		color = SHARD, bright = 2.4, le = 0.9, speed = { 0.5, 2 }, acc = Vector3.new(0, 3, 0), rotSpeed = { -60, 60 },
	})
end

---------------------------------------------------------------- 레벨 업 (2차: 금빛 빛살이 솟고 발밑에 문양 · 꺾쇠가 오른다)
local GOLD = Color3.fromRGB(226, 190, 110)
function Vfx.levelUp(root: BasePart)
	local g = groundAt(root.Position, 8) or (root.Position - Vector3.new(0, 3, 0))
	local pale = Kit.hot(GOLD, 0.45)
	Kit.floor("shock", g, 15, pale, { life = 0.45, flip = true, from = 0.4, grow = 1.05, bright = 1.7, z = 3 })
	Kit.floor("circle_rune", g, 10, GOLD, { life = 1.5, fadeIn = 0.1, fadeOut = 0.6, spin = 70, bright = 1.7, t0 = 0.1, z = 1 })
	local rb = Kit.base("ring_wave_a")
	local rm = Kit.mesh("ring_wave_a", CFrame.new(g + Vector3.new(0, 0.1, 0)), Vector3.new(1.6, 2.4, 1.6), pale, { origin = true })
	if rm then
		Kit.tween(rm, 0.45, { Size = rb * Vector3.new(7.5, 0.4, 7.5), Transparency = 0.9, Color = GOLD })
		Kit.kill(rm, 0.46)
	end
	for i = 1, 9 do -- 위로 쏘아지는 빛살
		local a = (i / 9) * math.pi * 2
		local at = g + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(1.6, 2.6)
		local m = Kit.mesh("spindle", CFrame.new(at), Vector3.new(1.3, 0.5, 1.3), WHITE, { origin = true })
		if m then
			Kit.tween(m, rng:NextNumber(0.35, 0.55), {
				CFrame = m.CFrame + Vector3.new(0, rng:NextNumber(7, 11), 0), Size = m.Size * Vector3.new(0.3, 2.6, 0.3), Color = GOLD, Transparency = 0.65,
			}, nil, nil, i * 0.02)
			Kit.kill(m, 0.8)
		end
	end
	Kit.emit(CFrame.new(g + Vector3.new(0, 0.5, 0)), {
		tex = "chevron", n = 6, box = Vector3.new(4, 0.4, 4), life = { 0.8, 1.1 }, size = { 0.7, 1.0, 0.8 }, color = GOLD, bright = 2.2, le = 0.6,
		speed = { 5, 8 }, spread = 4, rot = { 0, 0 }, transp = { 0, 0, 1 }, orient = "FacingCameraWorldUp", delay = 0.1,
	})
	Kit.emit(g + Vector3.new(0, 1, 0), {
		tex = "twinkle", n = 16, box = Vector3.new(5, 1, 5), life = { 0.8, 1.4 }, size = { 0, 0.55, 0 }, color = pale, bright = 2.6, le = 0.9,
		speed = { 3, 7 }, spread = 16, drag = 1, rotSpeed = { -60, 60 },
	})
	Kit.board("rays", g + Vector3.new(0, 3, 0), 16, pale, { life = 0.5, fadeOut = 0.35, spin = 40, bright = 2, from = 0.6, grow = 1.1, double = true })
	flash(g + Vector3.new(0, 3, 0), GOLD, 16, 0.12)
end

---------------------------------------------------------------- 구르기 먼지 (2차: 뭉게 먼지 그림)
local DUSTC = Color3.fromRGB(132, 118, 100)
function Vfx.dashDust(pos: Vector3, dir: Vector3)
	if Settings.get("lowFx") then -- 설정 「효과 줄이기」: 흙먼지 생략
		return
	end
	local g = groundAt(pos, 6)
	if not g then
		return
	end
	local back = -Vector3.new(dir.X, 0, dir.Z)
	back = if back.Magnitude < 0.01 then Vector3.new(0, 0, 1) else back.Unit
	local at = g + Vector3.new(0, 0.7, 0)
	Kit.emit(CFrame.lookAt(at, at + back + Vector3.new(0, 0.25, 0)), {
		tex = "smoke_b", n = 3, dir = "Front", spread = 28, box = Vector3.new(1.6, 0.3, 0.6), life = { 0.4, 0.6 }, size = { 1.3, 2.6, 2.9 },
		color = { DUSTC, Kit.dark(DUSTC, 0.8) }, li = 0.4, speed = { 3, 6 }, drag = 3, rot = { -20, 20 }, rotSpeed = { -30, 30 }, z = -0.5,
	})
end

-- 다른 사람 레벨 업도 보이게: 모든 플레이어의 Level 이 오르면 그 자리에서 재생
function Vfx.start()
	Kit.preload()
	local function watch(pl: Player)
		local last = pl:GetAttribute("Level")
		pl:GetAttributeChangedSignal("Level"):Connect(function()
			local now = pl:GetAttribute("Level")
			if typeof(last) == "number" and typeof(now) == "number" and now > last then
				local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				if root and root:IsA("BasePart") then
					Vfx.levelUp(root)
				end
			end
			last = now
		end)
	end
	for _, pl in Players:GetPlayers() do
		watch(pl)
	end
	Players.PlayerAdded:Connect(watch)
end

---------------------------------------------------------------- 내가 맞음
local BLOOD = Color3.fromRGB(215, 60, 50)
function Vfx.hurt(pos: Vector3)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local c = pos - Vector3.new(0, 2.6, 0)
	local toCam = cam.CFrame.Position - c
	if toCam.Magnitude < 0.5 then
		return
	end
	local facing = CFrame.lookAt(c + toCam.Unit * 1.2, cam.CFrame.Position)
	local a0 = rng:NextNumber(0, math.pi)
	for i = 1, 2 do
		local len = rng:NextNumber(2.6, 3.6)
		local s = ellipsoid({ Color = BLOOD, Size = Vector3.new(len, 0.32, 0.1), CFrame = facing * CFrame.Angles(0, 0, a0 + (i - 1) * 1.3) })
		tween(s, 0.14, { Size = Vector3.new(len * 1.3, 0.02, 0.05), Transparency = 0.5 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.03)
		Debris:AddItem(s, 0.18)
	end
	for _ = 1, 4 do
		local out = facing * CFrame.Angles(0, 0, rng:NextNumber(0, math.pi * 2))
		local chip = part({ Color = BLOOD, Size = Vector3.one * rng:NextNumber(0.14, 0.26), CFrame = out })
		tween(chip, rng:NextNumber(0.2, 0.3), {
			Position = (out * CFrame.new(rng:NextNumber(1.2, 2.6), 0, 0)).Position - Vector3.new(0, 0.8, 0), Size = Vector3.one * 0.03,
		})
		Debris:AddItem(chip, 0.32)
	end
end

---------------------------------------------------------------- 회복(물약): 초록 십자·반짝임이 몸을 따라 떠오른다 (2차)
local HEAL = Color3.fromRGB(120, 220, 130)
function Vfx.heal(root: BasePart, time: number)
	local g = groundAt(root.Position, 8)
	if g then
		Kit.floor("ring", g, 6, HEAL, { life = 0.5, from = 0.3, grow = 1.1, fadeOut = 0.3, bright = 2, z = 2 })
	end
	local att = Instance.new("Attachment")
	att.Parent = root
	local function emitter(tex: string, rate: number, size, speed: number, bright: number)
		local e = Instance.new("ParticleEmitter")
		e.Texture = Assets.tex[tex].id
		e.Rate = rate
		e.Lifetime = NumberRange.new(0.6, 1.0)
		e.Size = Kit.seq(size)
		e.Color = ColorSequence.new(HEAL)
		e.Transparency = Kit.seq({ 0, 0, 1 })
		e.LightInfluence = 0
		e.LightEmission = 0.6
		e.Brightness = bright
		e.Speed = NumberRange.new(0.2, 0.6)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Acceleration = Vector3.new(0, speed, 0)
		e.Rotation = NumberRange.new(0)
		e.Shape = Enum.ParticleEmitterShape.Sphere
		e.Parent = att
	end
	emitter("plus", 7, { 0.3, 0.6, 0.5 }, 9, 2)
	emitter("twinkle", 6, { 0, 0.4, 0 }, 6, 2.4)
	task.delay(math.clamp(time, 0.4, 6), function()
		for _, e in att:GetChildren() do
			if e:IsA("ParticleEmitter") then
				e.Enabled = false
			end
		end
		Debris:AddItem(att, 1.2)
	end)
end

---------------------------------------------------------------- 정수 흡수: 정수 색 빛이 몸으로 빨려 들어간 뒤 퍼진다
function Vfx.absorb(root: BasePart, color: Color3)
	local c = root.Position
	local hot = color:Lerp(WHITE, 0.5)
	-- 구슬이 머리 위에서 돌아 내려와 가슴으로 스며듦(12-24 정수 모양 통일)
	do
		local f = Instance.new("Folder")
		f.Name = "EssenceAbsorb"
		f.Parent = Workspace
		local orb = require(script.Parent.EssenceOrb).new(f, color)
		local a0 = rng:NextNumber(0, 6.28)
		Kit.run(0.66, function(u, t)
			if not root.Parent then
				return
			end
			local e = u * u
			local r = 2.1 * (1 - e)
			local at = root.Position + Vector3.new(math.cos(a0 + u * 7) * r, 3.4 * (1 - e) + 0.4, math.sin(a0 + u * 7) * r)
			orb.step(CFrame.new(at), 0.62 * math.min(1, t / 0.12) * (1 - 0.75 * e * e), { power = 0.4 + 0.8 * u, white = 0.8 * e * e, spin = 2 + 5 * u }, 1 / 60)
		end, function()
			f:Destroy()
		end)
	end
	for i = 1, 14 do
		local a = (i / 14) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local from = c + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(4, 6.5) + Vector3.new(0, rng:NextNumber(-2, 3), 0)
		local m = part({ Color = hot, Size = Vector3.new(0.14, 0.14, rng:NextNumber(0.6, 1.1)), CFrame = CFrame.lookAt(from, c) })
		local t = rng:NextNumber(0.35, 0.55)
		tween(m, t, {
			CFrame = CFrame.lookAt(c + (from - c).Unit * 0.4, c), Size = Vector3.new(0.05, 0.05, 0.3), Color = color,
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In, i * 0.02)
		Debris:AddItem(m, t + i * 0.02 + 0.03)
	end
	task.delay(0.6, function()
		if not root.Parent then
			return
		end
		local p = root.Position
		local shell = part({ Shape = Enum.PartType.Ball, Color = color, Transparency = 0.35, Size = Vector3.one * 2.5, CFrame = CFrame.new(p) })
		tween(shell, 0.35, { Size = Vector3.one * 8, Transparency = 1 })
		Debris:AddItem(shell, 0.4)
		local g = groundAt(p, 8)
		if g then
			Kit.floor("shock", g, 12, Kit.hot(color, 0.5), { life = 0.4, flip = true, from = 0.4, grow = 1.05, bright = 1.7, z = 2 })
			Kit.floor("ring", g, 9, color, { life = 0.45, from = 0.3, grow = 1.1, fadeOut = 0.3, bright = 2, z = 3 })
		end
		Kit.emit(p, { tex = "burst_star", n = 1, life = 0.18, size = { 5, 8 }, color = Kit.hot(color, 0.7), bright = 2.6, le = 0.5, z = 0.5 })
		Kit.emit(p, { tex = "twinkle", n = 10, box = Vector3.new(4, 5, 4), life = { 0.5, 1.0 }, size = { 0, 0.5, 0 }, color = Kit.hot(color, 0.4), bright = 2.4, le = 0.9, speed = { 1, 4 } })
		flash(p, color, 14, 0.1)
	end)
end

return Vfx
