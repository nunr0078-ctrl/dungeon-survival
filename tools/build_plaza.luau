-- 광장 임시 맵 생성기 (스튜디오 명령창/MCP에서 한 번 실행). Workspace.Plaza를 새로 만든다.
-- 건물은 자리 표시용 블록이고, 나중에 블렌더 모델로 교체한다.
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local old = Workspace:FindFirstChild("Plaza")
if old then
	old:Destroy()
end
for _, name in { "Baseplate", "SpawnLocation" } do
	local inst = Workspace:FindFirstChild(name)
	if inst then
		inst:Destroy()
	end
end

local plaza = Instance.new("Model")
plaza.Name = "Plaza"

local function part(props)
	local p = Instance.new(props.ClassName or "Part")
	props.ClassName = nil
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	p.Parent = props.Parent or plaza
	return p
end

local function sign(adornee, text, color)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(260, 60)
	gui.StudsOffset = Vector3.new(0, adornee.Size.Y / 2 + 3, 0)
	gui.MaxDistance = 220
	gui.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.3
	t.Parent = gui
	gui.Parent = adornee
end

-- 바닥
part({ Name = "Ground", Size = Vector3.new(400, 4, 400), Position = Vector3.new(0, -2, 0), Material = Enum.Material.Grass, Color = Color3.fromRGB(70, 95, 60) })
part({ Name = "PlazaFloor", ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 150, 150),
	CFrame = CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Cobblestone, Color = Color3.fromRGB(125, 120, 115) })

-- 가운데 분수대
part({ Name = "FountainBase", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 22, 22),
	CFrame = CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Marble, Color = Color3.fromRGB(200, 200, 205) })
part({ Name = "FountainWater", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 19, 19),
	CFrame = CFrame.new(0, 2.05, 0) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Glass, Color = Color3.fromRGB(80, 150, 210), Transparency = 0.3 })
local pillar = part({ Name = "FountainPillar", Size = Vector3.new(3, 9, 3), Position = Vector3.new(0, 6, 0), Material = Enum.Material.Marble, Color = Color3.fromRGB(210, 210, 215) })
sign(pillar, "던전에서 살아남기", Color3.fromRGB(235, 190, 90))

-- 던전 입구 (북쪽)
local gate = Instance.new("Model")
gate.Name = "DungeonGate"
gate.Parent = plaza
for _, x in { -9, 9 } do
	part({ Name = "Pillar", Size = Vector3.new(4, 22, 4), Position = Vector3.new(x, 11, -62), Material = Enum.Material.Basalt, Color = Color3.fromRGB(45, 40, 50), Parent = gate })
end
part({ Name = "Lintel", Size = Vector3.new(24, 4, 5), Position = Vector3.new(0, 24, -62), Material = Enum.Material.Basalt, Color = Color3.fromRGB(45, 40, 50), Parent = gate })
local portal = part({ Name = "Portal", Size = Vector3.new(14, 20, 1), Position = Vector3.new(0, 11, -62), Material = Enum.Material.Neon,
	Color = Color3.fromRGB(120, 60, 200), Transparency = 0.35, CanCollide = false, Parent = gate })
sign(portal, "던전 입구 (매칭)", Color3.fromRGB(190, 140, 255))
local light = Instance.new("PointLight")
light.Color = Color3.fromRGB(150, 90, 255)
light.Range = 30
light.Brightness = 3
light.Parent = portal

-- 건물 자리 (이름, 위치, 색)
local BUILDINGS = {
	{ "대장간", Vector3.new(-52, 0, -18), Color3.fromRGB(150, 80, 50) },
	{ "상점", Vector3.new(-52, 0, 22), Color3.fromRGB(180, 150, 90) },
	{ "거래소", Vector3.new(52, 0, -18), Color3.fromRGB(70, 110, 160) },
	{ "신전", Vector3.new(52, 0, 22), Color3.fromRGB(220, 215, 200) },
	{ "명예의 전당", Vector3.new(0, 0, 60), Color3.fromRGB(200, 170, 80) },
}
for _, b in BUILDINGS do
	local name, pos, color = b[1], b[2], b[3]
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = plaza
	local body = part({ Name = "Body", Size = Vector3.new(18, 12, 14), Position = pos + Vector3.new(0, 6, 0), Material = Enum.Material.Brick, Color = color, Parent = model })
	part({ Name = "Roof", ClassName = "WedgePart", Size = Vector3.new(18, 5, 7), CFrame = CFrame.new(pos + Vector3.new(0, 14.5, -3.5)), Material = Enum.Material.WoodPlanks, Color = Color3.fromRGB(90, 55, 40), Parent = model })
	part({ Name = "Roof2", ClassName = "WedgePart", Size = Vector3.new(18, 5, 7), CFrame = CFrame.new(pos + Vector3.new(0, 14.5, 3.5)) * CFrame.Angles(0, math.rad(180), 0), Material = Enum.Material.WoodPlanks, Color = Color3.fromRGB(90, 55, 40), Parent = model })
	sign(body, name)
	model.PrimaryPart = body
	-- 광장 가운데를 바라보게
	model:PivotTo(CFrame.lookAt(model:GetPivot().Position, Vector3.new(0, model:GetPivot().Position.Y, 0)))
end

-- 현상수배 게시판
local board = part({ Name = "BountyBoard", Size = Vector3.new(8, 6, 0.6), Position = Vector3.new(-18, 4, -28), Material = Enum.Material.Wood, Color = Color3.fromRGB(110, 75, 45) })
board.CFrame = CFrame.lookAt(board.Position, Vector3.new(0, 4, 0))
part({ Name = "BoardLeg", Size = Vector3.new(0.6, 4, 0.6), Position = Vector3.new(-18, 1, -28), Material = Enum.Material.Wood, Color = Color3.fromRGB(90, 60, 35) })
sign(board, "현상수배", Color3.fromRGB(230, 90, 80))

-- 스폰 (남쪽, 분수대를 바라봄)
local spawn = Instance.new("SpawnLocation")
spawn.Name = "PlazaSpawn"
spawn.Anchored = true
spawn.Size = Vector3.new(10, 1, 10)
spawn.Position = Vector3.new(0, 0.6, 32)
spawn.Material = Enum.Material.Marble
spawn.Color = Color3.fromRGB(200, 195, 185)
spawn.Duration = 0
spawn.Parent = plaza
local decal = spawn:FindFirstChildOfClass("Decal")
if decal then
	decal:Destroy()
end

plaza.Parent = Workspace

-- 늦은 오후 분위기
Lighting.ClockTime = 16.5
Lighting.Brightness = 2

return "Plaza built"
