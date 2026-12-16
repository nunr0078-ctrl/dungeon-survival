-- 스킬·모션 시연용 흰 방(12-16 사용자 「스킬이나 모션 시연할 때 광장에서 하지 말고 무조건 흰색 방으로 이동해서 해야 보이지」)
--   플레이 중 Server 에서 실행(execute_luau, Server). 방을 서버에 만들어야 허수아비(서버 몬스터)도 바닥에 선다.
--   이 파일 내용 + 맨 끝에 한 줄:  return ROOM.enter("Archer")   -- 직업 · 장비 · 무적 · 손 무기 · 방으로 이동 · 허수아비 14칸 앞
--                                return ROOM.leave()             -- 방 치우고 마을로
--   방: (0, 3000, 0) 흰 바닥 120×120 + 흰 벽 4면(높이 40). 조명은 클라이언트 쪽 skillroom_client.lua 가 맡음
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local ROOM = {}
local ORIGIN = Vector3.new(0, 3000, 0)
local HANDS = { Warrior = "/hands sword -", Archer = "/hands bow -", Rogue = "/hands dagger -", Mage = "/hands staff -" }

local function white(p: BasePart, folder: Instance)
	p.Anchored = true
	p.Color = Color3.new(1, 1, 1)
	p.Material = Enum.Material.SmoothPlastic
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.Parent = folder
end

function ROOM.build()
	local old = workspace:FindFirstChild("SkillRoom")
	if old then
		return old
	end
	local folder = Instance.new("Folder")
	folder.Name = "SkillRoom"
	folder.Parent = workspace
	local floor = Instance.new("Part")
	floor.Name = "Floor"
	floor.Size = Vector3.new(120, 2, 120)
	floor.CFrame = CFrame.new(ORIGIN - Vector3.new(0, 1, 0))
	white(floor, folder)
	for _, s in { { Vector3.new(120, 40, 2), Vector3.new(0, 20, -60) }, { Vector3.new(120, 40, 2), Vector3.new(0, 20, 60) }, { Vector3.new(2, 40, 120), Vector3.new(-60, 20, 0) }, { Vector3.new(2, 40, 120), Vector3.new(60, 20, 0) } } do
		local w = Instance.new("Part")
		w.Name = "Wall"
		w.Size = s[1]
		w.CFrame = CFrame.new(ORIGIN + s[2])
		white(w, folder)
	end
	return folder
end

function ROOM.enter(job: string?)
	local p = Players:GetPlayers()[1]
	local D = ServerStorage:FindFirstChild("DevCommand")
	if job and D then
		D:Fire(p, "/setjob " .. job)
		task.wait(1.2)
		D:Fire(p, "/loadout")
		task.wait(0.5)
		D:Fire(p, "/god")
		task.wait(0.3)
		if HANDS[job] then
			D:Fire(p, HANDS[job])
			task.wait(0.8)
		end
	end
	ROOM.build()
	for _, m in workspace:GetDescendants() do
		if m:IsA("Model") and string.find(m.Name, "허수아비") then
			m:Destroy()
		end
	end
	local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	hrp.CFrame = CFrame.lookAt(ORIGIN + Vector3.new(0, 3, 7), ORIGIN + Vector3.new(0, 3, -7))
	task.wait(0.4)
	if D then
		D:Fire(p, "/spawn Dummy")
		task.wait(0.6)
	end
	-- 허수아비를 방 가운데 앞(−Z)으로
	for _, m in workspace:GetDescendants() do
		if m:IsA("Model") and string.find(m.Name, "허수아비") and m:FindFirstChild("HumanoidRootPart") then
			m:PivotTo(CFrame.lookAt(ORIGIN + Vector3.new(0, 3, -7), ORIGIN + Vector3.new(0, 3, 7)))
		end
	end
	return "ok"
end

function ROOM.leave()
	local f = workspace:FindFirstChild("SkillRoom")
	if f then
		f:Destroy()
	end
	return "ok"
end
