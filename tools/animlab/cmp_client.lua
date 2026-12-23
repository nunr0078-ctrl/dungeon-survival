-- 녹화용(클라이언트) — 플레이 중 Client 에서: require(game.ReplicatedStorage.DevCmpClient).setup()
--   그 뒤 _G.All() = 지금 직업의 평타 5번 + 스킬 9개 전부(프레임·가장 느린 프레임을 돌려줌)
--   _G.Run(제목, _G.L.Warrior) · _G.CamMode = "side"|"back"|"near" · _G.Cast(슬롯, 초) · _G.Dev("/명령")
local M = {}
function M.setup()
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local Lighting = game:GetService("Lighting")
	local RS = game:GetService("ReplicatedStorage")
	local P = Players.LocalPlayer
	local ts = P.PlayerGui:FindFirstChild("TitleScreen") if ts then ts.Enabled = false end
	local stash = Lighting:FindFirstChild("SR_Stash") or Instance.new("Folder")
	stash.Name = "SR_Stash" stash.Parent = Lighting
	for _, e in Lighting:GetChildren() do
		if e:IsA("PostEffect") or e:IsA("Atmosphere") or e:IsA("Sky") or e:IsA("Clouds") then e.Parent = stash end
	end
	local cg = P.PlayerGui:FindFirstChild("ControlsGuide") if cg then cg.Enabled = false end
	RunService:UnbindFromRenderStep("SR_Light")
	RunService:BindToRenderStep("SR_Light", Enum.RenderPriority.Last.Value + 40, function()
		Lighting.Ambient = Color3.fromRGB(150, 150, 150) Lighting.OutdoorAmbient = Color3.fromRGB(170, 170, 170)
		Lighting.Brightness = 2 Lighting.ClockTime = 13 Lighting.FogEnd = 1e6 Lighting.FogStart = 1e6 Lighting.ExposureCompensation = 0
		for _, e in Lighting:GetChildren() do if e:IsA("PostEffect") or e:IsA("Atmosphere") then e.Parent = stash end end
	end)
	local Rem = RS:WaitForChild("Remotes")
	_G.FindDummy = function()
		for _, m in workspace:GetDescendants() do
			if m:IsA("Model") and string.find(m.Name, "허수아비") and m:FindFirstChild("HumanoidRootPart") then _G.DP = m.HumanoidRootPart.Position return m end
		end
	end
	_G.FindDummy()
	_G.CamMode = _G.CamMode or "back"
	RunService:UnbindFromRenderStep("GameSideCam")
	RunService:BindToRenderStep("GameSideCam", Enum.RenderPriority.Last.Value + 50, function()
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable cam.FieldOfView = 70
		local m = _G.CamMode
		local mid = _G.DP + Vector3.new(0, 2, 5)
		if m == "near" then
			local hrp = P.Character and P.Character:FindFirstChild("HumanoidRootPart")
			if hrp then
				local c = hrp.Position
				local off = CFrame.Angles(0, math.rad(_G.CamYaw or 30), 0) * Vector3.new(0, 3.5, 11)
				cam.CFrame = CFrame.lookAt(c + off, c + Vector3.new(0, 0.5, 0))
			end
		elseif m == "back" then -- 게임 화면에 가까운 뒤쪽 3/4
			cam.CFrame = CFrame.lookAt(mid + Vector3.new(-13, 9, 19), mid + Vector3.new(0, 0, -1))
		else
			cam.CFrame = CFrame.lookAt(mid + Vector3.new(-21, 7.5, 0), mid)
		end
	end)
	local g = P.PlayerGui:FindFirstChild("CmpLabel") or Instance.new("ScreenGui")
	g.Name = "CmpLabel" g.ResetOnSpawn = false g.DisplayOrder = 99 g.Parent = P.PlayerGui
	local function lab(name, y, size)
		local t = g:FindFirstChild(name) or Instance.new("TextLabel")
		t.Name = name t.BackgroundTransparency = 1 t.Size = UDim2.new(1, 0, 0, size) t.Position = UDim2.new(0, 0, 0, y)
		t.Font = Enum.Font.GothamBold t.TextSize = size t.TextColor3 = Color3.new(1, 1, 1)
		t.TextStrokeTransparency = 0.2 t.Text = "" t.Parent = g
		return t
	end
	local big, small = lab("Big", 70, 38), lab("Small", 116, 28)
	_G.Label = function(a, b) if a then big.Text = a end if b then small.Text = b end end
	local function stand(dist)
		local hrp = P.Character.HumanoidRootPart
		local pos = Vector3.new(_G.DP.X, _G.DP.Y, _G.DP.Z + dist)
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.CFrame = CFrame.lookAt(pos, Vector3.new(_G.DP.X, pos.Y, _G.DP.Z))
	end
	_G.Stand = stand
	local CD = RS:WaitForChild("DevCD")
	_G.Dev = function(cmd) CD:FireServer(cmd) end
	_G.Cast = function(slot, w)
		local hrp = P.Character.HumanoidRootPart
		local look = ((_G.DP - hrp.Position) * Vector3.new(1, 0, 1)).Unit
		Rem.CombatAction:FireServer("skill", slot, look, _G.DP)
		if w then task.wait(w) end
	end
	_G.Run = function(title, list)
		_G.FindDummy()
		CD:FireServer() task.wait(0.6)
		_G.Label(title, "")
		for i, s in list do
			if i == 6 then CD:FireServer() task.wait(0.2) end
			stand(s[3]) task.wait(0.35)
			_G.Label(nil, s[2])
			_G.Cast(s[1], s[4])
		end
		_G.Label("", "")
		return "done"
	end
	_G.L = {
		Warrior = { {1,"돌진 베기",12,2.0},{2,"도발의 함성",6,1.9},{3,"방패 강타",5,1.7},{4,"회전 베기",5,2.7},{5,"사슬 갈고리",12,2.1},{6,"방패 막기",5,1.7},{7,"대지 가르기",10,2.5},{8,"전열 정비",8,2.8},{9,"불굴의 의지",8,4.4} },
		Rogue = { {1,"그림자 습격",10,1.9},{2,"독 바르기",6,1.5},{3,"표창 투척",12,1.7},{4,"연막탄",8,2.8},{5,"은신",8,1.8},{6,"다리 베기",5,1.7},{7,"칼날 폭풍",5,2.9},{8,"그림자 분신",8,3.0},{9,"급소 찌르기",5,2.6} },
		Archer = { {1,"관통 화살",14,1.9},{2,"화살비",14,3.3},{3,"후방 도약",8,1.9},{4,"빙결 화살",14,2.1},{5,"덫 설치",10,2.2},{6,"산탄 사격",10,2.1},{7,"표식 사격",14,2.5},{8,"사냥매",14,4.2},{9,"폭풍 연사",14,3.8} },
		Mage = { {1,"화염구",14,2.1},{2,"서리 고리",8,2.3},{3,"점멸",10,1.7},{4,"화염 벽",12,2.6},{5,"연쇄 번개",14,2.1},{6,"중력장",12,3.3},{7,"마력 보호막",10,1.9},{8,"비전 광선",14,3.0},{9,"운석 낙하",14,4.3} },
	}
	_G.All = function()
		_G.FindDummy() stand(5) task.wait(0.3)
		local n, t0, worst = 0, os.clock(), 0
		local c = RunService.RenderStepped:Connect(function(dt) n += 1 worst = math.max(worst, dt) end)
		for _ = 1, 5 do
			local hrp = P.Character.HumanoidRootPart
			Rem.CombatAction:FireServer("basic", nil, ((_G.DP - hrp.Position) * Vector3.new(1, 0, 1)).Unit, _G.DP)
			task.wait(0.5)
		end
		local job = P:GetAttribute("Job")
		_G.Run(job, _G.L[job])
		c:Disconnect()
		return string.format("%s %.0f fps · 가장 느린 프레임 %.0fms", job, n / (os.clock() - t0), worst * 1000)
	end
	stand(10)
	return "ready " .. tostring(P:GetAttribute("Job"))
end
return M
