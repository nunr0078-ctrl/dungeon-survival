-- 영상 촬영 도우미(스튜디오 플레이 중 Server 에서 한 번 실행). 게임에는 안 들어감. 짝: tools/dev_film.luau(Client)
--   ★ 먼저 _G.dc("/snap") — 다 찍고 플레이를 멈추기 전에 _G.dc("/restore") (직업·장비·골드가 시험 전으로)
--   _G.job("Warrior", 5, "sword shield 5")  직업 · 갑옷 단계 · 손에 든 것(Archer "bow - 5" · Rogue "dagger - 5" · Mage "staff - 5")
--   _G.place(자리, 보는 곳, 바닥 높이)  그 자리에 서고 앞 14·20·20칸에 허수아비 셋(없으면 만듦). 흰 방은 바닥 높이 3000
local p = game.Players:GetPlayers()[1]
local cmd = game.ServerStorage:WaitForChild("DevCommand")
local ev = game.ReplicatedStorage:FindFirstChild("DevCD") or Instance.new("RemoteEvent")
ev.Name, ev.Parent = "DevCD", game.ReplicatedStorage
if not _G.DevCDConn then
	_G.DevCDConn = ev.OnServerEvent:Connect(function(pl, s)
		cmd:Fire(pl, type(s) == "string" and s or "/cdreset")
	end)
end
_G.dc = function(s, t)
	cmd:Fire(p, s)
	task.wait(t or 0.5)
end
_G.job = function(job, gear, hands)
	_G.dc("/setjob " .. job, 1.4)
	_G.dc("/loadout 60 5", 0.8)
	_G.dc("/gearset " .. gear, 1.6)
	_G.dc("/hands " .. hands, 1.8)
	return job
end
_G.place = function(pos, face, floorY)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { p.Character, workspace:FindFirstChild("Monsters") }
	local function ground(x, z)
		local h = workspace:Raycast(Vector3.new(x, (floorY or 0) + 30, z), Vector3.new(0, -60, 0), rp)
		return h and h.Position.Y or (floorY or 2)
	end
	local function dummies()
		local o = {}
		for _, m in workspace:GetDescendants() do
			if m:IsA("Model") and string.find(m.Name, "허수아비") and m:FindFirstChild("HumanoidRootPart") then
				table.insert(o, m)
			end
		end
		return o
	end
	local d = ((face - pos) * Vector3.new(1, 0, 1)).Unit
	local y = ground(pos.X, pos.Z) + 3.2
	p.Character.HumanoidRootPart.CFrame = CFrame.lookAt(Vector3.new(pos.X, y, pos.Z), Vector3.new(face.X, y, face.Z))
	task.wait(0.5)
	for _ = #dummies() + 1, 3 do
		_G.dc("/spawn Dummy", 0.6)
	end
	local side = d:Cross(Vector3.yAxis)
	local spots = { pos + d * 14, pos + d * 20 + side * 7, pos + d * 20 - side * 7 }
	for i, m in dummies() do
		local s = spots[i]
		if s then
			local hrp, hum = m.HumanoidRootPart, m:FindFirstChildOfClass("Humanoid")
			local hy = ground(s.X, s.Z) + (hum and hum.HipHeight or 2) + hrp.Size.Y / 2
			m:PivotTo(CFrame.lookAt(Vector3.new(s.X, hy, s.Z), Vector3.new(pos.X, hy, pos.Z)))
			hrp.Anchored = true
		else
			m:Destroy()
		end
	end
	return "허수아비 " .. #dummies()
end
if not p:GetAttribute("DevGod") then
	_G.dc("/god")
end
return "film server ok"
