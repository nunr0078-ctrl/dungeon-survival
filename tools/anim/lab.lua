-- 애니메이션 시험 도구(플레이 중 클라이언트에서 실행): 내 캐릭터를 복제해 나란히 세우고, 각자 다른 시점에 멈춰 한 장에 찍는다
--   _G.AnimStrip(assetId, {시점…}, 옵션)  · 카메라는 RenderStep(Last)에서 매 프레임 덮어씀(캡처 도구가 Custom 으로 되돌리므로)
local RunService = game:GetService("RunService")
local pl = game.Players.LocalPlayer
local base = Vector3.new(0, 1.1, 42)
_G.ALabCF = nil
pcall(function() RunService:UnbindFromRenderStep("ALabCam") end)
RunService:BindToRenderStep("ALabCam", Enum.RenderPriority.Last.Value, function()
	if _G.ALabCF then workspace.CurrentCamera.CFrame = _G.ALabCF end
end)
local folder = workspace:FindFirstChild("AnimLab") or Instance.new("Folder")
folder.Name = "AnimLab"; folder.Parent = workspace
local function dummy(at: CFrame, sword: boolean)
	local ch = pl.Character
	ch.Archivable = true
	local d = ch:Clone()
	for _, x in d:GetDescendants() do
		if x:IsA("BillboardGui") or x:IsA("Script") or x:IsA("LocalScript") then x:Destroy() end
	end
	local held = d:FindFirstChild("HeldWeapon")
	if held and sword then held:Destroy() end
	d.Name = "Dummy"
	local root = d.HumanoidRootPart
	root.Anchored = true
	d:PivotTo(at)
	d.Parent = folder
	if sword then -- 오른손 장검(게임과 같은 잡는 법: 손 아래 0.15, 날이 손의 앞)
		local hand = d:FindFirstChild("RightHand")
		local p = Instance.new("Part"); p.Size = Vector3.new(0.18, 3.4, 0.5); p.Color = Color3.fromRGB(200, 205, 215)
		p.Material = Enum.Material.Metal; p.CanCollide = false; p.Massless = true
		local w = Instance.new("Weld"); w.Part0 = hand; w.Part1 = p
		w.C0 = CFrame.new(0, -0.15, 0) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.new(0, 1.5, 0)
		w.Parent = p; p.Parent = d
	end
	return d
end
_G.AnimStrip = function(id, times, o)
	o = o or {}
	folder:ClearAllChildren()
	local n = #times
	local gap = o.gap or 5.5
	local yaw = math.rad(o.yaw or 0) -- 0 = 등을 보임(카메라가 뒤), 180 = 정면
	for i, t in times do
		local x = (i - 1 - (n - 1) / 2) * gap
		local at = CFrame.new(base + Vector3.new(x, 3, 0)) * CFrame.Angles(0, yaw, 0)
		local d = dummy(at, o.sword ~= false)
		local animator = d:FindFirstChildOfClass("Humanoid"):FindFirstChildOfClass("Animator")
		local a = Instance.new("Animation"); a.AnimationId = "rbxassetid://" .. tostring(id)
		local tr = animator:LoadAnimation(a)
		task.spawn(function()
			local t0 = os.clock()
			while tr.Length == 0 and os.clock() - t0 < 8 do task.wait(0.05) end
			tr:Play(0, 1, 0)
			tr.TimePosition = math.min(t, tr.Length - 0.001)
		end)
	end
	local dist = o.dist or (8 + n * 2.6)
	_G.ALabCF = CFrame.lookAt(base + Vector3.new(o.side or 0, o.up or 5.5, dist), base + Vector3.new(0, 3.2, 0))
end
return "anim lab ready"
