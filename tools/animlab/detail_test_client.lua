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
-- 스킬 전체 검수용 카메라: 허수아비와 시전자가 같이 보이는 뒤쪽 3/4 (dist 로 거리)
_G.SkillCam = function(dist)
	_G.CamMode = "skill" _G.CamDist = dist or 1
end
RunService:UnbindFromRenderStep("GameSideCam2")
RunService:BindToRenderStep("GameSideCam2", Enum.RenderPriority.Last.Value + 51, function()
	if _G.CamMode ~= "skill" then return end
	local cam = workspace.CurrentCamera
	local k = _G.CamDist or 1
	local mid = _G.DP + Vector3.new(0, 1.5, 5)
	cam.FieldOfView = 60
	cam.CFrame = CFrame.lookAt(mid + Vector3.new(-11, 7, 15) * k, mid + Vector3.new(0, 0, -0.5))
end)
-- 정수 등급(수십 겹) 시연: 허수아비 자리에서 Detail.grand
_G.Grand = function(pal, r)
	local Layers = require(P.PlayerScripts.Client.VfxLayers)
	local Detail = require(P.PlayerScripts.Client.VfxDetail)
	Detail.grand(_G.DP + Vector3.new(0, 0.5, 0), Layers.PAL[pal or "ember"], { r = r or 6, mine = true })
end
_G.L.Rogue = { {1,"그림자 습격",10,1.9},{2,"독 바르기",6,1.5},{3,"표창 투척",12,1.7},{4,"연막탄",8,2.8},{5,"은신",8,1.8},{6,"다리 베기",5,1.7},{7,"칼날 폭풍",5,2.9},{8,"그림자 분신",8,3.0},{9,"급소 찌르기",5,2.6} }
_G.L.Archer = { {1,"관통 화살",14,1.9},{2,"화살비",14,3.3},{3,"후방 도약",8,1.9},{4,"빙결 화살",14,2.1},{5,"덫 설치",10,2.2},{6,"산탄 사격",10,2.1},{7,"표식 사격",14,2.5},{8,"사냥매",14,3.2},{9,"폭풍 연사",14,3.6} }
_G.L.Mage = { {1,"화염구",14,2.1},{2,"서리 고리",8,2.3},{3,"점멸",10,1.7},{4,"화염 벽",12,2.6},{5,"연쇄 번개",14,2.1},{6,"중력장",12,3.3},{7,"마력 보호막",10,1.9},{8,"비전 광선",14,3.0},{9,"운석 낙하",14,4.3} }
-- 평타 3연타 먼저, 그 뒤 스킬 전부(직업은 서버에서 _G.ROOM.enter("Rogue") 로 바꾸고, 그 뒤 _G.FindDummy() · _G.HudOff(true) 다시)
_G.Full = function(title, mode, job, dist, gap)
	_G.FindDummy()
	workspace:SetAttribute("FxMode", mode)
	_G.Label(title, "평타 3연타")
	_G.Stand(dist) task.wait(0.4)
	_G.Basic(3, gap or 0.6) task.wait(0.9)
	return _G.Run(title, mode, _G.L[job])
end
-- 한 기술을 전(old) / 새(new) 로 연달아
_G.Pair = function(job, slot, dist, wait, title)
	for _, mode in { "old", "new" } do
		workspace:SetAttribute("FxMode", mode)
		_G.Dev() task.wait(0.25)
		_G.Stand(dist) task.wait(0.35)
		_G.Label((mode == "old" and "전 · " or "새 · ") .. title, "")
		_G.Cast(slot, wait)
	end
	_G.Label("", "")
end
_G.HudOff(true)
_G.Stand(5)
task.wait(1)
return r
