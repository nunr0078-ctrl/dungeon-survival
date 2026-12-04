-- 마을 배경 v2: 포탈이 도시 한가운데 오도록 성벽을 타원 고리로 크게 두르고,
-- 벽 안은 골목(포탈에서 뻗는 길·큰길 옆 샛길)을 남긴 채 집 블록을 자연스럽게 흩뿌림.
-- Studio 명령 모음에서 그대로 실행 → workspace.CityBackdrop 를 지우고 다시 만든다.
-- 라이브러리: ServerStorage.DS_Props 의 bgwall / bgtower / bggate / bgcityA / bgcityB
-- 방향 규칙: yaw 0 → 앞면 −Z

local SS = game:GetService("ServerStorage")
local CHS = game:GetService("ChangeHistoryService")
local lib = SS:WaitForChild("DS_Props")
local rng = Random.new(51205)

-- 타원 성벽: 중심을 포탈 쪽으로 → 포탈(0,−372)이 도시 중심 근처
local CX, CZ, RX, RZ = 0, -360, 300, 470 -- 남쪽 끝 z=+110(성문), 북쪽 끝 z≈−830
local PORTAL = Vector2.new(0, -372)
local WALL_H, WALL_D = 49, 25
local NV = 20 -- 성벽 꼭짓점 수

local rec = CHS:TryBeginRecording("CityBackdrop v2")
local old = workspace:FindFirstChild("CityBackdrop")
if old then old:Destroy() end
local root = Instance.new("Folder")
root.Name = "CityBackdrop"

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain }
local function groundY(x, z)
	local r = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -600, 0), rp)
	return r and r.Position.Y or 0
end

local placed = {} -- {x,z,r}
local function put(name, x, z, yawRad, size, sink, group)
	local p = lib:FindFirstChild(name):Clone()
	p.Size = size
	p.PivotOffset = CFrame.new(0, -size.Y / 2, 0)
	p.Anchored = true
	p.CanCollide = true
	p.CollisionFidelity = Enum.CollisionFidelity.Box
	p:PivotTo(CFrame.new(x, groundY(x, z) - (sink or 1.5), z) * CFrame.Angles(0, yawRad, 0))
	p.Parent = group
	table.insert(placed, { x, z, math.max(size.X, size.Z) / 2 })
	return p
end
local function base(name) return lib:FindFirstChild(name).Size end
-- 앞면(−Z)이 (tx,tz)를 보게
local function faceYaw(x, z, tx, tz) return math.atan2(-(tx - x), -(tz - z)) end

---------------------------------------------------------------- 성벽 (살짝 일그러진 타원)
local walls = Instance.new("Folder"); walls.Name = "Walls"; walls.Parent = root
local verts = {}
for i = 0, NV - 1 do
	local th = (i + 0.5) / NV * math.pi * 2 -- θ=0 이 남쪽(성문)
	local k = 1 + rng:NextNumber(-0.05, 0.05)
	table.insert(verts, Vector2.new(CX + RX * k * math.sin(th), CZ + RZ * k * math.cos(th)))
end
for i = 1, NV do
	local a, b = verts[i], verts[i % NV + 1]
	local mid = (a + b) / 2
	if i == NV then
		-- 남쪽 한가운데 칸 = 성문
		local gs = base("bggate") * 1.2
		put("bggate", mid.X, mid.Y, faceYaw(mid.X, mid.Y, CX, CZ), gs, 2, walls)
	else
		local d = b - a
		local yaw = math.atan2(-d.Y, d.X) -- 로컬 X 를 벽 방향에 맞춤
		local front = Vector2.new(-math.sin(yaw), -math.cos(yaw))
		local toC = Vector2.new(CX, CZ) - mid
		if front:Dot(toC) < 0 then yaw += math.pi end
		put("bgwall", mid.X, mid.Y, yaw, Vector3.new(d.Magnitude + 6, WALL_H, WALL_D), 2, walls)
	end
	if i % 2 == 1 and i ~= NV and i ~= 1 then
		local t = base("bgtower") * rng:NextNumber(0.66, 0.74)
		put("bgtower", b.X, b.Y, faceYaw(b.X, b.Y, CX, CZ), t, 2, walls)
	end
end

-- 성문 손질(12-05): 성문 폭이 성문 칸보다 넓어 옆 탑이 성문에 박히고 벽 끝이 튀어나옴
-- → 성문 근처 탑 삭제, 양옆 벽은 성문 가장자리에서 끝나게 다시 맞춤
do
	local gate
	for _, p in walls:GetChildren() do if p.Name == "bggate" then gate = p end end
	local gp = gate.Position
	for _, p in walls:GetChildren() do
		if p.Name == "bgtower" and (Vector2.new(p.Position.X, p.Position.Z) - Vector2.new(gp.X, gp.Z)).Magnitude < 70 then
			p:Destroy()
		end
	end
	local half = gate.Size.X / 2 - 4
	for _, p in walls:GetChildren() do
		if p.Name == "bgwall" and math.abs(p.Position.X - gp.X) < 120 and p.Position.Z > gp.Z - 80 then
			local side = (p.Position.X > gp.X) and 1 or -1
			local dir = p.CFrame.RightVector
			local a, b = p.Position + dir * p.Size.X / 2, p.Position - dir * p.Size.X / 2
			local far = ((a - gp).Magnitude > (b - gp).Magnitude) and a or b
			local near = Vector3.new(gp.X + side * half, far.Y, gp.Z - 2)
			local mid = (far + near) / 2
			local d = Vector3.new(near.X - far.X, 0, near.Z - far.Z)
			local cf = CFrame.new(mid.X, p.Position.Y, mid.Z) * CFrame.Angles(0, math.atan2(-d.Unit.Z, d.Unit.X), 0)
			if cf.LookVector.Z > 0 then cf = cf * CFrame.Angles(0, math.pi, 0) end -- 앞면이 도시 쪽(북)
			p.Size = Vector3.new(d.Magnitude + 4, p.Size.Y, p.Size.Z)
			p.CFrame = cf
		end
	end
end

---------------------------------------------------------------- 안쪽 도시
local inner = Instance.new("Folder"); inner.Name = "InnerCity"; inner.Parent = root

local function insideEllipse(x, z, margin)
	local a, b = RX - margin, RZ - margin
	return (x - CX) ^ 2 / (a * a) + (z - CZ) ^ 2 / (b * b) < 1
end
-- 마을 본체(건물·큰길·광장·포탈 광장) + 스폰~성문 길
local function inCore(x, z, r)
	if math.abs(x) < 90 + r and z < 78 + r and z > -440 - r then return true end
	if math.abs(x) < 34 + r and z > 40 then return true end
	return false
end
-- 골목: 포탈에서 뻗는 길 5개 + 큰길에서 옆으로 빠지는 샛길 3개
local RAYS = { 0, 35, 145, 215, 325 } -- 도(0 = 북쪽 −Z), 시계 방향
local LANES = { -129, -195, -261 }
local function onStreet(x, z, r)
	for _, deg in RAYS do
		local th = math.rad(deg)
		local dir = Vector2.new(math.sin(th), -math.cos(th))
		local v = Vector2.new(x, z) - PORTAL
		local t = v:Dot(dir)
		if t > 0 and (v - dir * t).Magnitude < 13 + r * 0.8 then return true end
	end
	for _, lz in LANES do
		if math.abs(z - lz) < 10 + r * 0.8 and math.abs(x) > 80 then return true end
	end
	return false
end
local function free(x, z, r)
	for _, p in placed do
		local dx, dz = x - p[1], z - p[2]
		if dx * dx + dz * dz < ((r + p[3]) * 0.8) ^ 2 then return false end
	end
	return true
end

local aBase, bBase = base("bgcityA"), base("bgcityB")

-- 도시 안 랜드마크(첨탑 성당 몇 채) 먼저
for _, L in { { -175, -585, 0.72 }, { 190, -640, 0.8 }, { -205, -235, 0.66 }, { 205, -40, 0.62 } } do
	local x, z, s = L[1], L[2], L[3]
	put("bgcityB", x, z, faceYaw(x, z, PORTAL.X, PORTAL.Y) + math.rad(rng:NextNumber(-20, 20)), bBase * s, 2, inner)
end

-- 집 블록 흩뿌리기 (다트 던지기, 가까운 순서로 빽빽해지게)
local houses, tries = 0, 0
while houses < 96 and tries < 20000 do
	tries += 1
	local x = rng:NextNumber(CX - RX, CX + RX)
	local z = rng:NextNumber(CZ - RZ, CZ + RZ)
	local s = rng:NextNumber(0.5, 0.7)
	local r = math.max(aBase.X, aBase.Z) * s / 2 * 0.92
	if insideEllipse(x, z, r + 22) and not inCore(x, z, r) and not onStreet(x, z, r) and free(x, z, r) then
		-- 큰길 옆 동네는 큰길 쪽, 포탈 뒤 동네는 포탈 쪽을 보게 + 약간 흐트러짐
		local tx, tz = PORTAL.X, PORTAL.Y
		if z > -400 then tx, tz = 0, z end
		local yaw = faceYaw(x, z, tx, tz) + math.rad(rng:NextNumber(-14, 14))
		put("bgcityA", x, z, yaw, aBase * s * Vector3.new(1, rng:NextNumber(0.92, 1.1), 1), 1.5, inner)
		houses += 1
	end
	if tries % 500 == 0 then task.wait() end
end

---------------------------------------------------------------- 벽 밖 먼 첨탑 (성벽 위로 보이는 실루엣)
local outer = Instance.new("Folder"); outer.Name = "OuterCity"; outer.Parent = root
for _, deg in { 62, 100, 128, 168, 196, 236, 262, 300 } do
	local th = math.rad(deg + rng:NextNumber(-8, 8))
	local k = rng:NextNumber(1.18, 1.38)
	local x, z = CX + RX * k * math.sin(th), CZ + RZ * k * math.cos(th)
	put("bgcityB", x, z, rng:NextNumber(0, math.pi * 2), bBase * rng:NextNumber(1.0, 1.3), 2, outer)
end

-- 바닥 연장: 기존 Plaza.Ground(1100×1100)는 z −550 까지라 북쪽 도시 아래를 이어 깐다
local ext = Instance.new("Folder"); ext.Name = "GroundExt"; ext.Parent = root
local g = workspace.Plaza.Ground:Clone(); g.Name = "GroundNorth"
g.Size = Vector3.new(1100, 4, 700); g.Position = Vector3.new(0, -2, -900); g.Parent = ext
local gr = workspace.Plaza.GrassFrame.Grass:Clone(); gr.Name = "GrassNorth"
gr.Size = Vector3.new(1100, 0.3, 700); gr.Position = Vector3.new(0, -0.02, -900); gr.Parent = ext

root.Parent = workspace

---------------------------------------------------------------- 나무·덤불·바위: 블록과 겹치는 것만 치움(회전 상자 기준)
local removed = 0
local props = workspace:FindFirstChild("Plaza") and workspace.Plaza:FindFirstChild("Props")
if props then
	local boxes = {}
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") then table.insert(boxes, p) end
	end
	for _, m in props:GetChildren() do
		if m.Name == "tree" or m.Name == "bush" or m.Name == "rocks" then
			local pos, msz
			if m:IsA("BasePart") then
				pos, msz = m.Position, m.Size
			else
				local cf
				cf, msz = m:GetBoundingBox()
				pos = cf.Position
			end
			local mr = math.max(msz.X, msz.Z) / 2
			for _, b in boxes do
				local lp = b.CFrame:PointToObjectSpace(pos)
				if math.abs(lp.X) < b.Size.X / 2 + mr + 3 and math.abs(lp.Z) < b.Size.Z / 2 + mr + 3 then
					m:Destroy(); removed += 1; break
				end
			end
		end
	end
end

---------------------------------------------------------------- 플레이 구역: 흙바닥(x ±86, z +70 ~ −434)만 걸을 수 있게 투명 벽
local bounds = Instance.new("Folder"); bounds.Name = "PlayBounds"; bounds.Parent = root
local function wall(n, cx, cz, sx, sz)
	local p = Instance.new("Part")
	p.Name = n; p.Anchored = true; p.Transparency = 1; p.CanCollide = true
	p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Size = Vector3.new(sx, 120, sz); p.Position = Vector3.new(cx, 60, cz); p.Parent = bounds
end
local X0, X1, Z0, Z1 = -86, 86, -434, 70
wall("East", X1 + 1, (Z0 + Z1) / 2, 2, Z1 - Z0 + 4)
wall("West", X0 - 1, (Z0 + Z1) / 2, 2, Z1 - Z0 + 4)
wall("North", 0, Z0 - 1, X1 - X0 + 4, 2)
wall("South", 0, Z1 + 1, X1 - X0 + 4, 2)

---------------------------------------------------------------- 안에서 안 보이는 집은 지움(렉 줄이기)
do
	local samples = {}
	for x = -80, 80, 20 do for z = 64, -428, -24 do table.insert(samples, Vector3.new(x, 6, z)) end end
	local vrp = RaycastParams.new()
	vrp.FilterType = Enum.RaycastFilterType.Exclude
	vrp.FilterDescendantsInstances = { bounds, workspace.Plaza.Props }
	for _, h in inner:GetChildren() do
		if h.Name == "bgcityA" then
			local vis = false
			local top = (h.CFrame * CFrame.new(0, h.Size.Y * 0.25, 0)).Position
			for _, s in samples do
				for _, off in { 0, h.Size.Y * 0.2 } do
					local tgt = top + Vector3.new(0, off, 0)
					local r = workspace:Raycast(s, (tgt - s) * 1.02, vrp)
					if r and r.Instance == h then vis = true; break end
				end
				if vis then break end
			end
			if not vis then h:Destroy() end
		end
	end
end

---------------------------------------------------------------- 배경은 보기만: 그림자·충돌·판정 끔, 렌더 성능 우선
for _, p in root:GetDescendants() do
	if p:IsA("BasePart") and p.Parent ~= bounds then
		p.CastShadow = false; p.CanTouch = false; p.CanQuery = false
		if p.Parent.Name ~= "GroundExt" then p.CanCollide = false end
		if p:IsA("MeshPart") then p.RenderFidelity = Enum.RenderFidelity.Performance end
	end
end

---------------------------------------------------------------- 구역 바로 바깥 낮은 안개 띠 + 먼 곳 대기 안개
local fog = Instance.new("Folder"); fog.Name = "EdgeFog"; fog.Parent = root
local function emitter(x, z, sx, sz)
	local p = Instance.new("Part")
	p.Name = "FogBand"; p.Anchored = true; p.Transparency = 1; p.CanCollide = false
	p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Size = Vector3.new(sx, 2, sz); p.Position = Vector3.new(x, 4, z); p.Parent = fog
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(205, 214, 226))
	e.LightInfluence = 1; e.LightEmission = 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 26), NumberSequenceKeypoint.new(1, 40) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.58), NumberSequenceKeypoint.new(0.7, 0.63), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(14, 20); e.Rate = math.max(sx, sz) / 42
	e.Speed = NumberRange.new(0.5, 1.5); e.SpreadAngle = Vector2.new(180, 10)
	e.Rotation = NumberRange.new(0, 360); e.RotSpeed = NumberRange.new(-4, 4)
	e.Acceleration = Vector3.new(0, 0.15, 0)
	e.Parent = p
end
-- 경계 바깥 약 26 — 첫 위치(18)에서 「반의반발」 뒤. 어두운 게임 톤엔 가까운 안개가 어울림(12-05 사용자 결정)
emitter(112, -182, 16, 540); emitter(-112, -182, 16, 540)
emitter(0, -460, 236, 16); emitter(0, 96, 236, 16)

local atm = game.Lighting:FindFirstChildOfClass("Atmosphere")
if atm then atm.Density = 0.4; atm.Offset = 0.2; atm.Haze = 1.7 end

if rec then CHS:FinishRecording(rec, Enum.FinishRecordingOperation.Commit) end
return string.format("houses=%d tries=%d parts=%d removedProps=%d", houses, tries, #root:GetDescendants(), removed)
