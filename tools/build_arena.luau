-- 1층 수정동굴 테스트 사냥터 생성기 (스튜디오 명령창/execute_luau 에서 한 번 실행, 다시 실행하면 새로 만든다)
-- 광장과 떨어진 (600, 0, 0) 에 만든다. 방위별 몬스터: 북 고블린 / 동 구울 / 남 노움 / 서 칼날늑대, 가운데는 안전지대.
local Workspace = game:GetService("Workspace")

local old = Workspace:FindFirstChild("Floor1Test")
if old then
	old:Destroy()
end
local oldSpawns = Workspace:FindFirstChild("MonsterSpawns")
if oldSpawns then
	oldSpawns:Destroy()
end

local CENTER = Vector3.new(600, 0, 0)
local SIZE = 220
local rng = Random.new(7)

local model = Instance.new("Model")
model.Name = "Floor1Test"

local function part(name: string, size: Vector3, pos: Vector3, color: Color3, material: Enum.Material?, parent: Instance?)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.Position = pos
	p.Color = color
	p.Material = material or Enum.Material.Slate
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent or model
	return p
end

part("Floor", Vector3.new(SIZE, 2, SIZE), CENTER + Vector3.new(0, -1, 0), Color3.fromRGB(48, 44, 60))

-- 둘레 벽
local wallH = 30
for _, w in {
	{ Vector3.new(SIZE, wallH, 4), Vector3.new(0, wallH / 2, SIZE / 2) },
	{ Vector3.new(SIZE, wallH, 4), Vector3.new(0, wallH / 2, -SIZE / 2) },
	{ Vector3.new(4, wallH, SIZE), Vector3.new(SIZE / 2, wallH / 2, 0) },
	{ Vector3.new(4, wallH, SIZE), Vector3.new(-SIZE / 2, wallH / 2, 0) },
} do
	part("Wall", w[1], CENTER + w[2], Color3.fromRGB(38, 35, 50), Enum.Material.Rock)
end

-- 빛나는 수정 기둥
local palette = { Color3.fromRGB(120, 170, 255), Color3.fromRGB(170, 120, 255), Color3.fromRGB(110, 230, 220) }
for _ = 1, 70 do
	local x, z = rng:NextNumber(-SIZE / 2 + 8, SIZE / 2 - 8), rng:NextNumber(-SIZE / 2 + 8, SIZE / 2 - 8)
	if math.sqrt(x * x + z * z) > 26 then
		local h = rng:NextNumber(5, 16)
		local c = palette[rng:NextInteger(1, #palette)]
		local crystal = part("Crystal", Vector3.new(rng:NextNumber(2, 4), h, rng:NextNumber(2, 4)), CENTER + Vector3.new(x, h / 2, z), c, Enum.Material.Neon)
		crystal.Orientation = Vector3.new(rng:NextNumber(-10, 10), rng:NextNumber(0, 360), rng:NextNumber(-10, 10))
		crystal.Transparency = 0.2
		local light = Instance.new("PointLight")
		light.Color = c
		light.Range = 22
		light.Brightness = 1.2
		light.Parent = crystal
	end
end

-- 가운데 안전지대(기념비)
local monument = part("Monument", Vector3.new(4, 12, 4), CENTER + Vector3.new(0, 6, 0), Color3.fromRGB(190, 200, 255), Enum.Material.Neon)
monument.Transparency = 0.15
local mLight = Instance.new("PointLight")
mLight.Range = 40
mLight.Brightness = 2
mLight.Color = Color3.fromRGB(190, 200, 255)
mLight.Parent = monument
local ring = part("SafeZone", Vector3.new(0.4, 40, 40), CENTER + Vector3.new(0, 0.1, 0), Color3.fromRGB(110, 140, 255), Enum.Material.Neon)
ring.Shape = Enum.PartType.Cylinder
ring.Orientation = Vector3.new(0, 0, 90)
ring.Transparency = 0.7
ring.CanCollide = false

-- 플레이어 시작 위치 (안전지대 남쪽 가장자리 근처)
local ps = part("PlayerSpawn", Vector3.new(6, 1, 6), CENTER + Vector3.new(0, 0.5, 14), Color3.fromRGB(255, 255, 255), Enum.Material.Neon)
ps.Transparency = 0.6
ps.CanCollide = false

model.Parent = Workspace

-- 몬스터 스폰 지점 (투명 Part, 속성: Monster / Count / Radius)
local spawns = Instance.new("Folder")
spawns.Name = "MonsterSpawns"
local function spawnPoint(id: string, offset: Vector3, count: number)
	local p = Instance.new("Part")
	p.Name = "Spawn_" .. id
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(2, 2, 2)
	p.Position = CENTER + offset
	p:SetAttribute("Monster", id)
	p:SetAttribute("Count", count)
	p:SetAttribute("Radius", 22)
	p.Parent = spawns
end
spawnPoint("Goblin", Vector3.new(0, 1, -70), 5) -- 북
spawnPoint("Ghoul", Vector3.new(70, 1, 0), 3) -- 동
spawnPoint("Gnome", Vector3.new(0, 1, 70), 4) -- 남
spawnPoint("BladeWolf", Vector3.new(-70, 1, 0), 4) -- 서
spawns.Parent = Workspace

print("[build_arena] 1층 테스트 사냥터 생성 완료")
