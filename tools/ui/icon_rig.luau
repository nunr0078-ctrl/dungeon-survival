-- 아이콘 촬영 도구(12-18 밤) — 플레이 중 Client 에서 이 파일 내용을 execute_luau 로 실행해 _G.IC 를 만든다
--   앞서: Server 에서 require(game.ServerStorage.DevCmpServer).enter("Warrior") 등으로 흰 방 입장 · Client 에서 require(game.ReplicatedStorage.DevCmpClient).setup()
--   방을 검게: SkillRoom 의 Part 색을 (6,6,8) 로, 천장 하나 덮고, SR_Light 바인딩에서 Ambient (70,70,80) · Brightness 0.5 · ClockTime 0
--   쓰는 법:
--     _G.IC.sil() _G.IC.hideDummy() _G.IC.hideUI() _G.IC.rim(true, 색)        -- 검은 실루엣 + 얇은 테두리(Highlight), 허수아비·UI 숨김
--     _G.IC.shoot({ {슬롯, 카메라, 허수아비와 거리, 기다릴 초, 미리 할 함수?}, ... })  -- 스킬마다 흰 화면 3프레임 → 시전 (녹화는 video_capture)
--       카메라 = { kind = "rel", e = {앞, 위, 오른쪽}, a = {앞, 위, 오른쪽}, fov = 40 }  -- 캐릭터 발 높이 기준(허수아비 쪽이 앞)
--              | { kind = "follow", name = "Fireball_", e = {...}, a = {앞, 위}, fov }   -- 이름이 그 글자로 시작하는 새 물체(투사체)를 따라감
--     _G.IC.em(붙일 곳, "svd_glint_b", 색, { rate, life, speed(음수면 빨려 듦), size, rot, ... })  -- 게임 VFX 텍스처로 파티클(패시브 연출용)
--     _G.IC.light(붙일 곳, 색, 범위, 밝기) · _G.IC.box(위치, 크기) · _G.IC.clear()
--   영상은 tools/ui/icon_cap.py 로 흰 화면 기준 구간을 나누고, tools/ui/skill_icons.py 의 PICKS 에 (영상, 구간, 초) 를 적는다
--   장비: 무기 모델(ReplicatedStorage.Weapons.<종류>_<단계>)을 검은 화면 ViewportFrame 4×2(칸 400px, x = 28 + 열×420, y = 2 + 줄×402)에 비스듬히 세워 screen_capture → tools/ui/gear_icons.py
--     (12-18 밤엔 그 세션에서 만든 _G.GearPair 로 두 개씩 세운 뒤 칸을 옮겨 담음 — 모델의 Base→Tip 을 화면 오른쪽 위로, 방패는 정면)
local RunService = game:GetService("RunService")
local P = game.Players.LocalPlayer
local VA = require(game.ReplicatedStorage.Shared.Config.VfxAssets)
local cam = workspace.CurrentCamera
pcall(function() RunService:UnbindFromRenderStep("IconCam") end)

local IC = {}
_G.IC = IC
IC.mode = nil
local tracked
workspace.DescendantAdded:Connect(function(d)
	local m = IC.mode
	if m and m.kind == "follow" and (d:IsA("BasePart") or d:IsA("Model")) and string.sub(d.Name, 1, #m.name) == m.name then
		tracked = d
	end
end)
RunService:BindToRenderStep("IconCam", Enum.RenderPriority.Last.Value + 60, function()
	local m = IC.mode
	if not m then return end
	local h = P.Character and P.Character:FindFirstChild("HumanoidRootPart")
	if not h then return end
	cam.CameraType = Enum.CameraType.Scriptable
	local fwd = ((_G.DP - h.Position) * Vector3.new(1, 0, 1)).Unit
	local right = fwd:Cross(Vector3.yAxis)
	local base = Vector3.new(h.Position.X, _G.DP.Y, h.Position.Z)
	local eye, at
	if m.kind == "rel" then
		eye = base + fwd * m.e[1] + Vector3.yAxis * m.e[2] + right * m.e[3]
		at = base + fwd * m.a[1] + Vector3.yAxis * m.a[2] + right * m.a[3]
	else
		if tracked and tracked.Parent then
			IC.lastF = if tracked:IsA("Model") then tracked:GetPivot() else tracked.CFrame
		end
		local p = IC.lastF
		if not p then
			eye, at = base - fwd * 4 + Vector3.yAxis * 3, base + fwd * 8
		else
			eye = p.Position + fwd * m.e[1] + Vector3.yAxis * m.e[2] + right * m.e[3]
			at = p.Position + fwd * (m.a and m.a[1] or 0) + Vector3.yAxis * (m.a and m.a[2] or 0)
		end
	end
	cam.CFrame = CFrame.lookAt(eye, at)
	cam.FieldOfView = m.fov or 40
	_G.CamCF = cam.CFrame
end)

-- 흰 화면(구간 표시) — UI 를 숨겨도 이것만은 켬
local g = P.PlayerGui:FindFirstChild("ICFlash") or Instance.new("ScreenGui")
g.Name = "ICFlash" g.ResetOnSpawn = false g.DisplayOrder = 1000 g.IgnoreGuiInset = true g.Parent = P.PlayerGui
local fr = g:FindFirstChild("F") or Instance.new("Frame")
fr.Name = "F" fr.Size = UDim2.fromScale(1, 1) fr.BackgroundColor3 = Color3.new(1, 1, 1) fr.BorderSizePixel = 0 fr.Visible = false fr.Parent = g
function IC.flash()
	g.Enabled = true fr.Visible = true
	for _ = 1, 3 do RunService.RenderStepped:Wait() end
	fr.Visible = false
end

function IC.shoot(list)
	tracked = nil
	for _, s in list do
		_G.Dev() task.wait(0.25)
		_G.Stand(s[3]) task.wait(0.15)
		IC.hideDummy()
		IC.mode = s[2] IC.lastF = nil
		task.wait(0.35)
		if s[5] then s[5]() end
		IC.flash()
		_G.Cast(s[1])
		task.wait(s[4])
	end
	return "shot"
end

function IC.sil()
	local ch = P.Character
	for _, a in ch:GetChildren() do if a:IsA("Accessory") then a:Destroy() end end
	for _, p in ch:GetChildren() do
		if p:IsA("BasePart") then p.Color = Color3.fromRGB(8, 8, 12) p.Material = Enum.Material.SmoothPlastic end
		if p:IsA("Shirt") or p:IsA("Pants") or p:IsA("BodyColors") then p:Destroy() end
	end
end
function IC.hideDummy()
	if not _G.FindDummy then return end
	local d = _G.FindDummy()
	if d then
		for _, p in d:GetDescendants() do
			if p:IsA("BasePart") then p.LocalTransparencyModifier = 1 end
			if p:IsA("BillboardGui") then p.Enabled = false end
		end
	end
end
function IC.hideUI()
	for _, s in P.PlayerGui:GetChildren() do
		if s:IsA("ScreenGui") and s.Name ~= "ICFlash" and s.Name ~= "GearGrid" then s.Enabled = false end
	end
end
function IC.rim(on, col)
	local ch = P.Character
	local h = ch:FindFirstChild("ICRim")
	if not on then if h then h:Destroy() end return end
	h = h or Instance.new("Highlight")
	h.Name = "ICRim" h.FillTransparency = 1 h.OutlineColor = col or Color3.fromRGB(230, 220, 200) h.OutlineTransparency = 0.15
	h.DepthMode = Enum.HighlightDepthMode.Occluded h.Adornee = ch h.Parent = ch
end

function IC.clear()
	local f = workspace:FindFirstChild("ICStage") if f then f:Destroy() end
	local f2 = Instance.new("Folder") f2.Name = "ICStage" f2.Parent = workspace
	for _, d in P.Character:GetDescendants() do if d.Name == "ICEm" or d.Name == "ICLight" then d:Destroy() end end
	return f2
end
function IC.em(at, key, col, o)
	local e = Instance.new("ParticleEmitter")
	e.Name = "ICEm" e.Texture = VA.tex[key].id e.Color = ColorSequence.new(col) e.LightEmission = o.le or 1 e.Rate = o.rate or 20
	local sp = o.speed or 1
	e.Lifetime = NumberRange.new(o.life or 1, (o.life or 1) * 1.4)
	e.Speed = NumberRange.new(math.min(sp, sp * 1.5), math.max(sp, sp * 1.5))
	e.SpreadAngle = o.spread or Vector2.new(180, 180)
	e.Size = o.size or NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = o.tr or NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Acceleration = o.acc or Vector3.zero e.Drag = o.drag or 0
	e.Rotation = o.rot or NumberRange.new(0, 360) e.RotSpeed = o.rs or NumberRange.new(-40, 40)
	e.EmissionDirection = o.dir or Enum.NormalId.Top e.Shape = o.shape or Enum.ParticleEmitterShape.Box
	if o.orient then e.Orientation = o.orient end
	if o.zo then e.ZOffset = o.zo end
	if o.squash then e.Squash = NumberSequence.new(o.squash) end -- 바늘 텍스처를 길게: 2.7 + rot 90 = 가로 줄
	e.Parent = at
	return e
end
function IC.light(at, col, range, br)
	local l = Instance.new("PointLight") l.Name = "ICLight" l.Color = col l.Range = range l.Brightness = br l.Shadows = false l.Parent = at
	return l
end
function IC.box(pos, size)
	local p = Instance.new("Part") p.Anchored = true p.CanCollide = false p.Transparency = 1 p.Size = size p.CFrame = CFrame.new(pos)
	p.Parent = workspace:FindFirstChild("ICStage") or IC.clear()
	return p
end
IC.clear()
return "IC ready"
