-- 전투 이펙트 (12-06, 6.5-B 1차): 로우폴리 덩어리 스타일
--   시험판 VFX_Tests.StylizedSlam(사용자 OK)과 같은 재료 — 기본 Part + 트윈, 그림(텍스처) 없이
--   원칙: 빛은 첫 프레임에 꽉 찼다가 서서히 말고 뚝 끊긴다 · 색은 흰 속 → 본색 → 어두운 끝 3단
--   서버 CombatEvent(slash·burst·disc·beam·zone·dmg)를 CombatClient가 받아 여기로 넘긴다
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Vfx = {}

local WHITE = Color3.new(1, 1, 1)
local DUST = { Color3.fromRGB(132, 116, 96), Color3.fromRGB(108, 96, 82), Color3.fromRGB(150, 134, 110) }
local ROCK = { Color3.fromRGB(78, 74, 72), Color3.fromRGB(62, 58, 58), Color3.fromRGB(92, 86, 80) }
local rng = Random.new()

local folder: Folder? = nil
local function fxFolder(): Folder
	if not folder or not folder.Parent then
		local f = Instance.new("Folder")
		f.Name = "VfxFX"
		f.Parent = Workspace
		folder = f
	end
	return folder :: Folder
end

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
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, 0, false, delay or 0), goal)
	tw:Play()
	return tw
end

local function darker(c: Color3, k: number): Color3
	return Color3.new(c.R * k, c.G * k, c.B * k)
end

-- 번쩍: 꽉 찬 빛이 dur 뒤 그대로 꺼진다(서서히 줄지 않음)
local function flash(pos: Vector3, color: Color3, range: number, dur: number)
	local p = part({ Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(pos) })
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = math.min(range, 40)
	l.Brightness = 3
	l.Shadows = false
	l.Parent = p
	Debris:AddItem(p, dur)
end

---------------------------------------------------------------- 베기
-- 초승달 모양 호를 조각 여러 개로 — 한쪽 끝에서 반대쪽으로 쓸고 지나간 뒤 뚝 끊긴다
local sweepFlip = false
function Vfx.slash(pos: Vector3, dir: Vector3, range: number, big: boolean, color: Color3)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	flat = if flat.Magnitude < 0.01 then Vector3.new(0, 0, -1) else flat.Unit
	sweepFlip = not sweepFlip
	local sign = if sweepFlip then 1 else -1
	local R = math.clamp(range * 0.62, 3, 13)
	local span = math.rad(if big then 185 else 140)
	local W = (if big then 0.34 else 0.2) * R -- 가운데 폭
	local thick = if big then 0.22 else 0.14
	local center = pos + Vector3.new(0, 0.4, 0)
	local base = CFrame.lookAt(center, center + flat) * CFrame.Angles(0, 0, math.rad(sign * rng:NextNumber(8, 26)))
	local N = if big then 11 else 9
	local segLen = (span * R / N) * 1.2
	local hot = color:Lerp(WHITE, 0.8)
	local dark = darker(color, 0.45)
	local hold = 0.05
	for i = 1, N do
		local f = (i - 0.5) / N
		local theta = (f - 0.5) * span * sign
		local w = W * (math.sin(math.pi * f) ^ 0.7) + 0.06
		local r = R - w / 2
		local cf = base * CFrame.new(math.sin(theta) * r, 0, -math.cos(theta) * r) * CFrame.Angles(0, -theta, 0)
		task.delay(f * 0.05, function()
			local p = part({ Color = hot, Size = Vector3.new(segLen, thick, w), CFrame = cf })
			task.delay(0.03, function()
				p.Color = color
			end)
			tween(p, 0.13, {
				Color = dark, Size = Vector3.new(segLen * 0.9, 0.02, 0.03),
				CFrame = cf * CFrame.new(0, 0, -w * 0.6), Transparency = 0.6,
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.In, hold)
			Debris:AddItem(p, hold + 0.15)
		end)
	end
	-- 튀는 불티
	for _ = 1, if big then 6 else 3 do
		local theta = (rng:NextNumber(0.25, 0.75) - 0.5) * span * sign
		local cf0 = base * CFrame.Angles(0, -theta, 0) * CFrame.new(0, 0, -R)
		local len = rng:NextNumber(0.7, 1.5)
		local p = part({ Color = hot, Size = Vector3.new(0.11, 0.11, len), CFrame = cf0 })
		tween(p, rng:NextNumber(0.14, 0.22), {
			CFrame = cf0 * CFrame.new(0, rng:NextNumber(-0.6, 0.9), -rng:NextNumber(1.8, 4.5)),
			Size = Vector3.new(0.03, 0.03, len * 0.3), Color = color,
		})
		Debris:AddItem(p, 0.25)
	end
	if big then
		flash(center + flat * R * 0.6, color, R * 2.2, 0.09)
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
	h.FillColor = if crit then Color3.fromRGB(255, 236, 170) else WHITE
	h.FillTransparency = 0.35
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

-- 내 공격이 맞은 자리: 별 모양 불꽃 + 흰 속 + 튀는 조각, 맞은 몬스터가 한순간 하얗게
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
	local facing = CFrame.lookAt(p0, cam.CFrame.Position)
	local col = if crit then Color3.fromRGB(255, 226, 130) else Color3.fromRGB(255, 250, 235)
	local L = if crit then 6.5 else 3.8
	local n = if crit then 4 else 3
	local a0 = rng:NextNumber(0, math.pi)
	for i = 1, n do
		local cf = facing * CFrame.Angles(0, 0, a0 + (i - 1) * math.pi / n + rng:NextNumber(-0.2, 0.2))
		local len = L * rng:NextNumber(0.75, 1.1)
		local s = ellipsoid({ Color = col, Size = Vector3.new(len, 0.4, 0.12), CFrame = cf })
		tween(s, 0.12, { Size = Vector3.new(len * 1.35, 0.02, 0.05), Transparency = 0.5 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.03)
		Debris:AddItem(s, 0.16)
	end
	local c0 = if crit then 2.4 else 1.5
	local core = ellipsoid({ Color = WHITE, Size = Vector3.new(c0, c0, 0.3), CFrame = facing })
	tween(core, 0.07, { Size = Vector3.new(0.1, 0.1, 0.1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.03)
	Debris:AddItem(core, 0.11)
	for _ = 1, if crit then 7 else 4 do
		local out = facing * CFrame.Angles(0, 0, rng:NextNumber(0, math.pi * 2))
		local s = rng:NextNumber(0.16, 0.3)
		local chip = part({ Color = col, Size = Vector3.new(s, s, s), CFrame = out * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0) })
		tween(chip, rng:NextNumber(0.18, 0.28), {
			Position = (out * CFrame.new(rng:NextNumber(1.6, if crit then 5 else 3.4), 0, 0)).Position - Vector3.new(0, 0.5, 0),
			Size = Vector3.new(0.04, 0.04, 0.04),
		})
		Debris:AddItem(chip, 0.3)
	end
	if crit then
		local ring = part({
			Shape = Enum.PartType.Cylinder, Color = col, Transparency = 0.45,
			Size = Vector3.new(0.06, 1.4, 1.4), CFrame = facing * CFrame.Angles(0, math.pi / 2, 0),
		})
		tween(ring, 0.2, { Size = Vector3.new(0.03, 8, 8), Transparency = 1 })
		Debris:AddItem(ring, 0.22)
		flash(p0, col, 14, 0.07)
	end
end

return Vfx
