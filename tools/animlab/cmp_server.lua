-- 녹화용 흰 방(서버) — 플레이 중 Server 에서: require(game.ServerStorage.DevCmpServer).enter("Warrior", "/hands sword shield")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")
local ROOM = {}
local ORIGIN = Vector3.new(0, 3000, 0)
local HANDS = { Warrior = "/hands sword shield", Archer = "/hands bow -", Rogue = "/hands dagger -", Mage = "/hands staff -" }
local function white(p, folder)
	p.Anchored = true p.Color = Color3.new(1, 1, 1) p.Material = Enum.Material.SmoothPlastic p.CastShadow = false p.TopSurface = Enum.SurfaceType.Smooth p.Parent = folder
end
function ROOM.build()
	local old = workspace:FindFirstChild("SkillRoom") if old then return old end
	local folder = Instance.new("Folder") folder.Name = "SkillRoom" folder.Parent = workspace
	local floor = Instance.new("Part") floor.Name = "Floor" floor.Size = Vector3.new(160, 2, 160) floor.CFrame = CFrame.new(ORIGIN - Vector3.new(0, 1, 0)) white(floor, folder)
	for _, s in { { Vector3.new(160, 50, 2), Vector3.new(0, 25, -80) }, { Vector3.new(160, 50, 2), Vector3.new(0, 25, 80) }, { Vector3.new(2, 50, 160), Vector3.new(-80, 25, 0) }, { Vector3.new(2, 50, 160), Vector3.new(80, 25, 0) } } do
		local w = Instance.new("Part") w.Name = "Wall" w.Size = s[1] w.CFrame = CFrame.new(ORIGIN + s[2]) white(w, folder)
	end
	return folder
end
function ROOM.enter(job, hands)
	local p = Players:GetPlayers()[1]
	local D = ServerStorage:FindFirstChild("DevCommand")
	local ev = RS:FindFirstChild("DevCD") or Instance.new("RemoteEvent")
	ev.Name = "DevCD" ev.Parent = RS
	if not _G.DevCDConn then
		_G.DevCDConn = ev.OnServerEvent:Connect(function(pl, cmd)
			if D then D:Fire(pl, type(cmd) == "string" and cmd or "/cdreset") end
		end)
	end
	if job and D then
		D:Fire(p, "/setjob " .. job) task.wait(1.2)
		D:Fire(p, "/loadout") task.wait(0.5)
		if not p:GetAttribute("DevGod") then D:Fire(p, "/god") end task.wait(0.3)
		D:Fire(p, hands or HANDS[job]) task.wait(0.8)
		-- 12-18 저녁: 무기가 손에 늦게 붙으면 첫 평타가 「방패만 든 판(방패 치기)」으로 나가 영상 첫 3연타가 다른 동작이 됐다 → 무기가 붙을 때까지 기다림
		local want = hands or HANDS[job]
		local t0 = os.clock()
		while os.clock() - t0 < 8 do
			local ch = p.Character
			local okW = ch and ch:FindFirstChild("HeldWeapon")
			local okS = (not string.find(want, "shield")) or (ch and ch:FindFirstChild("HeldShield"))
			if okW and okS then break end
			task.wait(0.2)
		end
		task.wait(0.5)
	end
	ROOM.build()
	for _, m in workspace:GetDescendants() do if m:IsA("Model") and string.find(m.Name, "허수아비") then m:Destroy() end end
	local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	hrp.CFrame = CFrame.lookAt(ORIGIN + Vector3.new(0, 3, 7), ORIGIN + Vector3.new(0, 3, -7))
	task.wait(0.4)
	if D then D:Fire(p, "/spawn Dummy") task.wait(0.6) end
	for _, m in workspace:GetDescendants() do
		if m:IsA("Model") and string.find(m.Name, "허수아비") and m:FindFirstChild("HumanoidRootPart") then
			m:PivotTo(CFrame.lookAt(ORIGIN + Vector3.new(0, 3, -7), ORIGIN + Vector3.new(0, 3, 7)))
			m.HumanoidRootPart.Anchored = true
		end
	end
	return "ok " .. job .. " god=" .. tostring(p:GetAttribute("DevGod"))
end
return ROOM
