-- 플레이스 모듈 ReplicatedStorage.DevDetailClient 의 본문 사본(플레이스 쪽에는 가까운 카메라 "close" 가 더 있음)
local r = require(game.ReplicatedStorage.DevCmpClient).setup()
local RS = game:GetService("ReplicatedStorage")
local Rem = RS.Remotes
local P = game.Players.LocalPlayer
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
_G.CamMode = "bk"
RunService:UnbindFromRenderStep("GameSideCam")
RunService:BindToRenderStep("GameSideCam", Enum.RenderPriority.Last.Value + 50, function()
	local cam = workspace.CurrentCamera cam.CameraType = Enum.CameraType.Scriptable cam.FieldOfView = 60
	local mid = _G.DP + Vector3.new(0, 1.2, 2.2)
	local m = _G.CamMode
	if m == "sideN" then
		cam.CFrame = CFrame.lookAt(mid + Vector3.new(-13, 4, 1), mid)
	else
		cam.CFrame = CFrame.lookAt(mid + Vector3.new(-7.5, 5, 10.5), mid + Vector3.new(0, 0, -1.5))
	end
end)
_G.Basic = function(n, gap)
	for _ = 1, n or 1 do
		local hrp = P.Character.HumanoidRootPart
		local look = ((_G.DP - hrp.Position) * Vector3.new(1, 0, 1)).Unit
		Rem.CombatAction:FireServer("basic", nil, look, _G.DP)
		task.wait(gap or 0.5)
	end
end
_G.HudOff = function(off)
	for _, g in P.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Name ~= "CmpLabel" then
			if off then if g:GetAttribute("WasOn") == nil then g:SetAttribute("WasOn", g.Enabled) end g.Enabled = false
			elseif g:GetAttribute("WasOn") ~= nil then g.Enabled = g:GetAttribute("WasOn") g:SetAttribute("WasOn", nil) end
		end
	end
end
-- 어두운 방(던전 밝기): 흰 방 부품 색만 내 화면에서 바꿈
_G.Dark = function(on)
	_G.DarkOn = on
	for _, p in workspace.SkillRoom:GetChildren() do
		if p:IsA("BasePart") then p.Color = on and Color3.fromRGB(46, 44, 50) or Color3.new(1, 1, 1) end
	end
end
RunService:UnbindFromRenderStep("SR_Light")
local stash = Lighting:FindFirstChild("SR_Stash")
RunService:BindToRenderStep("SR_Light", Enum.RenderPriority.Last.Value + 40, function()
	local d = _G.DarkOn
	Lighting.Ambient = d and Color3.fromRGB(70, 70, 78) or Color3.fromRGB(150, 150, 150)
	Lighting.OutdoorAmbient = d and Color3.fromRGB(70, 70, 78) or Color3.fromRGB(170, 170, 170)
	Lighting.Brightness = d and 0.6 or 2 Lighting.ClockTime = 13 Lighting.FogEnd = 1e6 Lighting.FogStart = 1e6 Lighting.ExposureCompensation = 0
	for _, e in Lighting:GetChildren() do if e:IsA("PostEffect") and e.Name ~= "DS_ImpactFlash" and e.Name ~= "DS_ImpactFrame" or e:IsA("Atmosphere") then e.Parent = stash end end
end)
_G.Seq = function(mode, title)
	workspace:SetAttribute("FxMode", mode)
	_G.Label(title, "평타 3연타")
	_G.Stand(5) task.wait(0.5)
	_G.Basic(3, 0.55) task.wait(1.3)
	_G.Basic(3, 0.55) task.wait(1.3)
	_G.Label(nil, "방패 강타")
	_G.Dev() task.wait(0.4)
	_G.Cast(3, 2.0)
	_G.Dev() task.wait(0.4)
	_G.Cast(3, 2.0)
	_G.Label("", "")
	return "ok"
end
-- 짧은 판(전후 비교 녹화용): 평타 3연타 1번 + 방패 강타 1번
_G.Short = function(mode, title)
	workspace:SetAttribute("FxMode", mode)
	_G.Stand(5) task.wait(0.3)
	_G.Label(title, "평타 3연타")
	_G.Basic(3, 0.55) task.wait(1.4)
	_G.Label(title, "방패 강타")
	_G.Dev() task.wait(0.25)
	_G.Cast(3, 2.2)
	_G.Label("", "")
end
_G.HudOff(true)
_G.Stand(5)
task.wait(1)
return r
