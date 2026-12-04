--!strict
-- 마을 배경: 성벽 고리 + 성문 + 벽 안쪽 빽빽한 집 블록 + 벽 밖 첨탑 (원작 라프도니아 = 30m 성벽, 빽빽한 도시)
-- Studio 명령 모음에서 그대로 실행한다. 재실행하면 workspace.CityBackdrop 을 지우고 다시 만든다.
-- 라이브러리: ServerStorage.DS_Props 의 bgwall / bgtower / bggate / bgcityA / bgcityB
-- 방향 규칙: yaw 0 → 앞면 −Z, 90 → −X, −90 → +X, 180 → +Z

local SS = game:GetService("ServerStorage")
local CHS = game:GetService("ChangeHistoryService")
local lib = SS:WaitForChild("DS_Props")

-- 마을 바깥 경계 (건물 뒷면 x≈±69, 포탈 광장 끝 z≈−422, 스폰 뒤 z≈70)
local WX = 175 -- 성벽 x (좌우)
local WN = -500 -- 성벽 북쪽 z (포탈 뒤)
local WS = 130 -- 성벽 남쪽 z (스폰 뒤, 성문)
local GATE_HALF = 62

local WALL_H, WALL_D = 49, 25
local TOWER_S = 0.7
local GATE_S = 1.3
local CITYA_S = 0.6
local CITYB_S = 1.1

local rec = CHS:TryBeginRecording("CityBackdrop")

local old = workspace:FindFirstChild("CityBackdrop")
if old then old:Destroy() end
local root = Instance.new("Folder")
root.Name = "CityBackdrop"

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain }

local function groundY(x: number, z: number): number
	local r = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -600, 0), rp)
	return r and r.Position.Y or 0
end

local footprints: { { number } } = {}

local function put(name: string, x: number, z: number, yawDeg: number, size: Vector3, sink: number?, group: Instance)
	local src = lib:FindFirstChild(name) :: MeshPart
	local p = src:Clone()
	p.Size = size
	p.PivotOffset = CFrame.new(0, -size.Y / 2, 0)
	p.Anchored = true
	p.CanCollide = true
	p.CollisionFidelity = Enum.CollisionFidelity.Box
	local y = groundY(x, z) - (sink or 1.5)
	p:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yawDeg), 0))
	p.Parent = group
	local r = math.max(size.X, size.Z) / 2
	table.insert(footprints, { x, z, r })
	return p
end

local function scaled(name: string, s: number): Vector3
	return (lib:FindFirstChild(name) :: MeshPart).Size * s
end

---------------------------------------------------------------- 성벽
local walls = Instance.new("Folder")
walls.Name = "Walls"
walls.Parent = root

local towerSize = scaled("bgtower", TOWER_S)

-- 한 변: a→b 를 균등하게 나눠 벽 조각, 두 칸마다 탑
local function edge(ax: number, az: number, bx: number, bz: number, yawWall: number, startTower: boolean, endTower: boolean)
	local dx, dz = bx - ax, bz - az
	local L = math.sqrt(dx * dx + dz * dz)
	local n = math.max(1, math.ceil(L / 115))
	local step = L / n
	local alongX = math.abs(dx) > math.abs(dz)
	for i = 0, n - 1 do
		local t = (i + 0.5) / n
		local x, z = ax + dx * t, az + dz * t
		put("bgwall", x, z, yawWall, Vector3.new(step + 8, WALL_H, WALL_D), 2, walls)
	end
	local towerYaw = alongX and 90 or 0
	for i = 0, n do
		local isEnd = (i == 0 and startTower) or (i == n and endTower)
		local isMid = i > 0 and i < n and i % 2 == 0
		if isEnd or isMid then
			put("bgtower", ax + dx * i / n, az + dz * i / n, towerYaw, towerSize, 2, walls)
		end
	end
end

edge(WX, WS, WX, WN, 90, true, true) -- 동쪽 벽 (앞면 → 마을 쪽 −X)
edge(-WX, WS, -WX, WN, -90, true, true) -- 서쪽 벽
edge(-WX, WN, WX, WN, 180, false, false) -- 북쪽 벽 (포탈 뒤, 앞면 +Z)
edge(-WX, WS, -GATE_HALF, WS, 0, false, false) -- 남쪽 벽 왼쪽
edge(GATE_HALF, WS, WX, WS, 0, false, false) -- 남쪽 벽 오른쪽

-- 성문 (스폰 뒤, 앞면이 마을 쪽 −Z)
put("bggate", 0, WS, 0, scaled("bggate", GATE_S), 2, walls)

---------------------------------------------------------------- 벽 안쪽 집 블록 (라비기온 느낌의 빽빽한 지붕)
local inner = Instance.new("Folder")
inner.Name = "InnerCity"
inner.Parent = root
local rng = Random.new(1204)
local aSize = scaled("bgcityA", CITYA_S)

-- 좌우 띠: x=±122, z 를 따라 촘촘히
for z = 95, WN + 50, -62 do
	for _, side in { 1, -1 } do
		local yaw = (side == 1) and 90 or -90 -- 집 앞면이 마을 쪽
		yaw += (rng:NextInteger(0, 1) == 1) and 180 or 0
		local s = rng:NextNumber(0.9, 1.08)
		put("bgcityA", side * (122 + rng:NextNumber(-4, 4)), z + rng:NextNumber(-4, 4), yaw, aSize * s, 1.5, inner)
	end
end
-- 북쪽 띠 (포탈 광장 뒤)
for x = -110, 110, 62 do
	local s = rng:NextNumber(0.9, 1.08)
	put("bgcityA", x + rng:NextNumber(-4, 4), -462, 180 + ((rng:NextInteger(0, 1) == 1) and 90 or 0), aSize * s, 1.5, inner)
end
-- 남쪽 (스폰 뒤, 성문 길 |x|<34 는 비움)
for _, x in { -128, -78, 78, 128 } do
	put("bgcityA", x, 96, (rng:NextInteger(0, 1) == 1) and 0 or 90, aSize * rng:NextNumber(0.9, 1.05), 1.5, inner)
end

---------------------------------------------------------------- 벽 밖 첨탑·고딕 블록 (성벽 위로 보이는 먼 스카이라인)
local outer = Instance.new("Folder")
outer.Name = "OuterCity"
outer.Parent = root
local bSize = scaled("bgcityB", CITYB_S)
local aFar = scaled("bgcityA", 0.85)
local OUT = {
	-- {name, x, z, yaw, scale}
	{ "bgcityB", 260, -40, 30, 1.0 },
	{ "bgcityB", 300, -230, -20, 1.15 },
	{ "bgcityB", 265, -420, 60, 0.95 },
	{ "bgcityB", -270, -110, -40, 1.1 },
	{ "bgcityB", -255, -320, 15, 1.0 },
	{ "bgcityB", -300, -520, -70, 1.2 },
	{ "bgcityB", 120, -600, 10, 1.05 },
	{ "bgcityB", -110, -620, -30, 1.15 },
	{ "bgcityB", 360, 160, 45, 1.2 },
	{ "bgcityB", -350, 140, -45, 1.1 },
	{ "bgcityA", 235, -140, 90, 1.0 },
	{ "bgcityA", 240, -320, -90, 1.0 },
	{ "bgcityA", -235, -220, 90, 1.0 },
	{ "bgcityA", -240, -440, -90, 1.0 },
	{ "bgcityA", 10, -590, 0, 1.0 },
	{ "bgcityA", 230, 60, 0, 1.0 },
	{ "bgcityA", -230, 30, 180, 1.0 },
}
for _, o in OUT do
	local base = (o[1] == "bgcityB") and bSize or aFar
	put(o[1] :: string, o[2] :: number, o[3] :: number, o[4] :: number, base * (o[5] :: number), 2, outer)
end

root.Parent = workspace

---------------------------------------------------------------- 겹치는 숲·덤불·바위 정리 (블록 자리와 겹치는 것만)
local removed = 0
local props = workspace:FindFirstChild("Plaza") and workspace.Plaza:FindFirstChild("Props")
if props then
	for _, m in props:GetChildren() do
		if m.Name == "tree" or m.Name == "bush" or m.Name == "rocks" then
			local pos = (m :: any):GetPivot().Position
			for _, f in footprints do
				local ddx, ddz = pos.X - f[1], pos.Z - f[2]
				if ddx * ddx + ddz * ddz < (f[3] + 4) ^ 2 then
					m:Destroy()
					removed += 1
					break
				end
			end
		end
	end
end

---------------------------------------------------------------- 먼 곳 흐리게 (도시가 안개 속으로 이어지는 느낌)
local atm = game.Lighting:FindFirstChildOfClass("Atmosphere")
if atm then
	atm.Density = math.max(atm.Density, 0.33)
	atm.Haze = math.max(atm.Haze, 1.6)
end

if rec then CHS:FinishRecording(rec, Enum.FinishRecordingOperation.Commit) end
return string.format("parts=%d removedProps=%d", #root:GetDescendants(), removed)
