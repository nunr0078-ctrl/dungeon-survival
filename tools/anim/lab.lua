-- 애니메이션 시험 도구(플레이 중 클라이언트에서 실행). 내 캐릭터를 복제해 나란히 세우고 시점마다 멈춰 한 장에 찍는다.
--   _G.AStrip({상체id, 하체id}, {시점…}, {yaw=…, gap=…, dist=…, up=…, side=…})
--   카메라는 RenderStep(Last)에서 매 프레임 덮어쓴다(캡처 도구가 Custom 으로 되돌리므로). _G.ALabOff() 로 끝.
local RunService = game:GetService("RunService")
local pl = game.Players.LocalPlayer
local base = Vector3.new(0, 1.1, 42)
local L = game.Lighting
_G.ALabSaved = _G.ALabSaved or { L.Ambient, L.OutdoorAmbient, L.ExposureCompensation }
L.Ambient = Color3.fromRGB(170, 170, 175); L.OutdoorAmbient = Color3.fromRGB(170, 170, 175); L.ExposureCompensation = 0.6
local folder = workspace:FindFirstChild("AnimLab") or Instance.new("Folder")
folder.Name = "AnimLab"; folder.Parent = workspace
_G.ALabCF = nil
pcall(function() RunService:UnbindFromRenderStep("ALabCam") end)
RunService:BindToRenderStep("ALabCam", Enum.RenderPriority.Last.Value, function()
	if _G.ALabCF then workspace.CurrentCamera.CFrame = _G.ALabCF end
end)
local function sword(d)
	local hand = d:FindFirstChild("RightHand")
	local m = Instance.new("Model"); m.Name = "HeldWeapon"
	local function piece(size, y, color)
		local p = Instance.new("Part"); p.Size = size; p.Color = color; p.Material = Enum.Material.Metal
		p.CanCollide = false; p.Massless = true; p.CastShadow = false; p.Parent = m
		return p, y
	end
	local root = piece(Vector3.new(0.22, 0.8, 0.22), 0, Color3.fromRGB(70, 50, 40))
	m.PrimaryPart = root
	local grip = CFrame.new(0, -0.15, 0) * CFrame.Angles(math.rad(-90), 0, 0)
	root.CFrame = hand.CFrame * grip
	local w = Instance.new("Weld"); w.Part0 = hand; w.Part1 = root; w.C0 = grip; w.Parent = root
	for _, spec in { { Vector3.new(0.9, 0.16, 0.25), 0.48 }, { Vector3.new(0.12, 2.9, 0.32), 2.0 } } do
		local p = piece(spec[1], spec[2], Color3.fromRGB(205, 210, 220))
		p.CFrame = root.CFrame * CFrame.new(0, spec[2], 0)
		local wc = Instance.new("WeldConstraint"); wc.Part0 = root; wc.Part1 = p; wc.Parent = p
	end
	m.Parent = d
end
_G.ASword = sword
local function dummy(at)
	local ch = pl.Character; ch.Archivable = true
	local d = ch:Clone()
	for _, x in d:GetDescendants() do
		if x:IsA("BillboardGui") or x:IsA("Script") or x:IsA("LocalScript") then x:Destroy() end
	end
	for _, n in { "HeldWeapon", "HeldShield" } do local h = d:FindFirstChild(n); if h then h:Destroy() end end
	d.Name = "Dummy"; d.HumanoidRootPart.Anchored = true; d:PivotTo(at); d.Parent = folder
	sword(d)
	return d
end
_G.AStrip = function(ids, times, o)
	o = o or {}
	folder:ClearAllChildren()
	local wall = Instance.new("Part"); wall.Anchored = true; wall.CanCollide = false; wall.Size = Vector3.new(90, 34, 0.5)
	wall.Color = Color3.fromRGB(150, 150, 155); wall.CFrame = CFrame.new(0, 14, 30); wall.Parent = folder
	local floor = Instance.new("Part"); floor.Anchored = true; floor.CanCollide = false; floor.Size = Vector3.new(90, 0.2, 40)
	floor.Color = Color3.fromRGB(118, 118, 124); floor.CFrame = CFrame.new(0, 1.22, 44); floor.Parent = folder
	local n = #times
	local gap = o.gap or 5.5
	for i, t in times do
		local at = CFrame.new(base + Vector3.new((i - 1 - (n - 1) / 2) * gap, 3, 0)) * CFrame.Angles(0, math.rad(o.yaw or 0), 0)
		local d = dummy(at)
		local animator = d:FindFirstChildOfClass("Humanoid"):FindFirstChildOfClass("Animator")
		for _, id in ids do
			local a = Instance.new("Animation"); a.AnimationId = "rbxassetid://" .. tostring(id)
			local tr = animator:LoadAnimation(a)
			task.spawn(function()
				local t0 = os.clock()
				while tr.Length == 0 and os.clock() - t0 < 8 do task.wait(0.05) end
				tr:Play(0, 1, 0); tr.TimePosition = math.min(t, tr.Length - 0.001)
			end)
		end
	end
	_G.ALabCF = CFrame.lookAt(base + Vector3.new(o.side or 0, o.up or 6, o.dist or (10 + n * 2.6)), base + Vector3.new(0, 3.0, 0))
end
_G.ALabOff = function()
	folder:ClearAllChildren(); _G.ALabCF = nil
	L.Ambient, L.OutdoorAmbient, L.ExposureCompensation = table.unpack(_G.ALabSaved)
end
return "anim lab ready"
