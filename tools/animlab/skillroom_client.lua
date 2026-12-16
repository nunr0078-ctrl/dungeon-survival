-- 스킬·모션 시연용 흰 방 — 클라이언트 쪽(12-16). skillroom_server.lua 의 ROOM.enter 뒤에 Client 에서 실행.
--   이 파일 내용 + 맨 끝에:  return SR.setup()
--   그 뒤 같은 플레이 세션 안에서:  _G.Stand(14) · _G.Cast(슬롯, 기다릴 초) · _G.Basic() · _G.Cam("side"|"front"|"back"|"close")
--   조명: 밝고 평평(마을·층의 안개·색보정·대기는 잠시 치움, 매 프레임 지켜서 지역 조명이 덮어쓰지 못하게)
--   카메라: 시전자와 허수아비 사이를 옆에서(기본). RenderPriority.Last+50 (Camera 우선순위는 게임 카메라가 덮어씀)
--   ※ 스튜디오 영상 녹화(video_capture)는 AlwaysOnTop 빌보드를 안 찍음 — 시연할 이펙트는 AlwaysOnTop 을 쓰지 않는다
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local P = Players.LocalPlayer

local SR = {}
local ORIGIN = Vector3.new(0, 3000, 0)

function SR.setup()
	local stash = Lighting:FindFirstChild("SR_Stash") or Instance.new("Folder")
	stash.Name = "SR_Stash"
	stash.Parent = Lighting
	for _, e in Lighting:GetChildren() do
		if e:IsA("PostEffect") or e:IsA("Atmosphere") or e:IsA("Sky") or e:IsA("Clouds") then
			e.Parent = stash
		end
	end
	local cg = P.PlayerGui:FindFirstChild("ControlsGuide")
	if cg then
		cg.Enabled = false
	end
	RunService:UnbindFromRenderStep("SR_Light")
	RunService:BindToRenderStep("SR_Light", Enum.RenderPriority.Last.Value + 40, function()
		Lighting.Ambient = Color3.fromRGB(150, 150, 150)
		Lighting.OutdoorAmbient = Color3.fromRGB(170, 170, 170)
		Lighting.Brightness = 2
		Lighting.ClockTime = 13
		Lighting.FogEnd = 1e6
		Lighting.FogStart = 1e6
		Lighting.ExposureCompensation = 0
		for _, e in Lighting:GetChildren() do
			if e:IsA("PostEffect") or e:IsA("Atmosphere") then
				e.Parent = stash
			end
		end
	end)
	local Rem = game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
	local function dummy()
		for _, m in workspace:GetDescendants() do
			if m:IsA("Model") and string.find(m.Name, "허수아비") and m:FindFirstChild("HumanoidRootPart") then
				return m
			end
		end
	end
	_G.Stand = function(dist: number)
		local dm = _G.DM
		if not (dm and dm.Parent) then
			dm = dummy()
		end
		if not dm then
			return "no dummy"
		end
		_G.DM = dm
		_G.DP = dm.HumanoidRootPart.Position
		local hrp = P.Character.HumanoidRootPart
		local pos = Vector3.new(_G.DP.X, _G.DP.Y, _G.DP.Z + dist)
		hrp.CFrame = CFrame.lookAt(pos, Vector3.new(_G.DP.X, pos.Y, _G.DP.Z))
		_G.Home = hrp.CFrame
		return "ok"
	end
	_G.CamMode = "side"
	_G.Cam = function(mode: string)
		_G.CamMode = mode
	end
	RunService:UnbindFromRenderStep("GameSideCam")
	RunService:BindToRenderStep("GameSideCam", Enum.RenderPriority.Last.Value + 50, function()
		if not (_G.Home and _G.DP) then
			return
		end
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		local hp = _G.Home.Position
		local fwd = ((_G.DP - hp) * Vector3.new(1, 0, 1)).Unit
		local side = fwd:Cross(Vector3.yAxis)
		local mid = hp:Lerp(_G.DP, 0.5)
		local d = (_G.DP - hp).Magnitude
		local m = _G.CamMode
		if m == "front" then
			cam.CFrame = CFrame.lookAt(_G.DP + fwd * 6 + side * 4 + Vector3.new(0, 4, 0), mid + Vector3.new(0, 1.5, 0))
		elseif m == "back" then
			cam.CFrame = CFrame.lookAt(hp - fwd * 9 + Vector3.new(0, 5, 0), _G.DP + Vector3.new(0, 1, 0))
		elseif m == "close" then
			cam.CFrame = CFrame.lookAt(_G.DP - side * 7 - fwd * 3 + Vector3.new(0, 3, 0), _G.DP + Vector3.new(0, 2, 0))
		else
			cam.CFrame = CFrame.lookAt(mid - side * (10 + d * 0.6) + Vector3.new(0, 6 + d * 0.15, 0), mid + Vector3.new(0, 1.5, 0))
		end
	end)
	_G.Cast = function(slot: number, w: number?)
		local hrp = P.Character.HumanoidRootPart
		local look = ((_G.DP - hrp.Position) * Vector3.new(1, 0, 1)).Unit
		Rem.CombatAction:FireServer("skill", slot, look, _G.DP)
		if w then
			task.wait(w)
		end
	end
	_G.Basic = function(n: number?, gap: number?)
		for _ = 1, n or 1 do
			local hrp = P.Character.HumanoidRootPart
			local look = ((_G.DP - hrp.Position) * Vector3.new(1, 0, 1)).Unit
			Rem.CombatAction:FireServer("basic", nil, look, _G.DP)
			task.wait(gap or 0.45)
		end
	end
	return _G.Stand(14)
end

function SR.teardown()
	RunService:UnbindFromRenderStep("SR_Light")
	RunService:UnbindFromRenderStep("GameSideCam")
	local stash = Lighting:FindFirstChild("SR_Stash")
	if stash then
		for _, e in stash:GetChildren() do
			e.Parent = Lighting
		end
		stash:Destroy()
	end
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	return "ok"
end
