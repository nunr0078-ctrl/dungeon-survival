--[[
	마을 소품 배치 v2 (12-04 밤, 다시 배치)
	Studio 명령창(execute)에서 실행. ServerStorage.DS_Props(62종 MeshPart 보관함)가 있어야 함.
	결과: workspace.Plaza.Props 아래에 소품 복제, 각자 속성 Zone / Prop.

	배치 원칙 (위쳐3 노비그라드·레데리2 마을 참고, 원작 라프도니아 분위기)
	- 소품은 「누가 여기서 뭘 하다 두고 간 장면」 단위로만 묶는다. 장면이 없는 자리는 비워 둔다.
	- 건물 하나에 그 가게를 알려주는 장면 한 덩어리. 사자상·깃발·화로를 건물마다 복사하지 않는다.
	- 기념물(명예의 전당·포탈 문)만 대칭, 나머지는 살짝 비뚤게.
	- 건물 안은 원래 모델에 있는 가구와 겹치는 건 넣지 않는다(빈 바닥·받침대 위만).
	- 나무는 줄 세우지 않고 덩어리(숲)와 빈터로.
	- 광장 = 차원광장 앞 대로변 중심가(치안 좋고 정돈된 곳): 노숙 텐트·모닥불 없음.
	- 포탈 광장 = 엄숙한 의식 장소: 문 양쪽 화로·깃발만, 출정 보급품은 동쪽 한쪽에 모음.

	행 형식: {구역, 소품, x, y, z, 회전(도), 크기X, 크기Y, 크기Z, 충돌} (크기는 스터드 절대값 — 책장·책상처럼 한 축만 늘린 것 때문)
	회전 규칙: 0 → 앞면이 −Z(포탈 쪽), 90 → −X, −90 → +X, 180 → +Z(광장 쪽)
]]

local LAYOUT = {
	{"avenue","lamptall",-18.50,0.00,-129.00,-90.0,4.11,26.25,4.10,true},
	{"avenue","lamptall",-18.50,0.00,-195.00,-90.0,4.11,26.25,4.10,true},
	{"avenue","lamptall",-18.50,0.00,-261.00,-90.0,4.11,26.25,4.10,true},
	{"avenue","lamptall",-18.50,0.00,-63.00,-90.0,4.11,26.25,4.10,true},
	{"avenue","lamptall",-18.50,0.31,-327.00,-90.0,4.11,26.25,4.10,true},
	{"avenue","lamptall",18.50,0.00,-129.00,90.0,4.11,26.25,4.10,true},
	{"avenue","lamptall",18.50,0.00,-195.00,90.0,4.11,26.25,4.10,true},
	{"avenue","lamptall",18.50,0.00,-261.00,90.0,4.11,26.25,4.10,true},
	{"avenue","lamptall",18.50,0.00,-63.00,90.0,4.11,26.25,4.10,true},
	{"avenue","lamptall",18.50,0.31,-327.00,90.0,4.11,26.25,4.10,true},
	{"fronts","barrel",23.50,0.00,-183.00,0.0,3.98,5.00,3.98,true},
	{"fronts","barrel",24.50,0.00,-186.00,0.0,3.38,4.25,3.38,true},
	{"fronts","barrel",25.50,0.00,-228.00,0.0,3.18,4.00,3.18,true},
	{"fronts","bench",-23.00,0.00,-149.00,-90.0,8.00,4.83,3.30,true},
	{"fronts","candles",-20.50,0.00,-85.50,-80.0,2.71,4.80,2.71,true},
	{"fronts","candles",-23.00,0.00,-86.50,-100.0,2.03,3.60,2.03,true},
	{"fronts","cart",-23.00,0.00,-205.00,0.0,10.20,6.23,6.76,true},
	{"fronts","cart",21.00,0.00,-193.00,-10.0,10.20,6.23,6.76,true},
	{"fronts","chest",-21.00,0.00,-211.00,-40.0,5.00,4.08,4.00,true},
	{"fronts","crates",-24.00,0.00,-144.50,-15.0,4.31,4.40,2.82,true},
	{"fronts","crates",27.00,0.00,-180.00,80.0,6.26,6.40,4.10,true},
	{"fronts","firewood",-21.00,0.00,-314.00,0.0,7.20,4.70,7.00,true},
	{"fronts","goddess",-22.00,0.00,-81.00,-90.0,8.00,16.00,8.04,true},
	{"fronts","grindstone",-24.00,0.00,-306.00,-60.0,5.93,6.00,3.67,true},
	{"fronts","lionstatue",29.00,0.00,-284.00,90.0,5.94,10.00,7.22,true},
	{"fronts","lionstatue",29.00,0.00,-304.00,90.0,5.94,10.00,7.22,true},
	{"fronts","lumber",-28.00,0.00,-317.00,80.0,6.30,4.00,5.46,true},
	{"fronts","noticeboard",23.00,0.00,-233.00,82.0,10.02,10.00,6.13,true},
	{"fronts","quenchtub",-26.00,0.00,-311.00,10.0,5.40,2.94,5.06,true},
	{"fronts","sacks",28.00,0.00,-186.00,30.0,5.66,4.46,6.00,true},
	{"fronts","strongboxes",-27.50,0.00,-209.00,-70.0,4.60,6.40,3.34,true},
	{"fronts","weaponrack2",-21.00,0.00,-281.00,-90.0,9.00,8.84,4.29,true},
	{"fronts","weaponrack2",24.00,0.52,-115.00,95.0,8.10,7.96,3.86,true},
	{"interior","banner",57.50,3.33,-306.00,90.0,5.41,16.00,5.65,true},
	{"interior","banner",57.50,3.41,-282.00,90.0,5.41,16.00,5.65,true},
	{"interior","bookshelf",-60.00,3.75,-145.30,0.0,8.80,14.50,4.10,true},
	{"interior","bookshelf",-60.00,3.75,-178.70,-180.0,8.80,14.50,4.10,true},
	{"interior","bookshelf",-64.20,3.75,-153.20,-90.0,8.80,14.50,4.10,true},
	{"interior","bookshelf",-64.20,3.75,-162.00,-90.0,8.80,14.50,4.10,true},
	{"interior","bookshelf",-64.20,3.75,-170.80,-90.0,8.80,14.50,4.10,true},
	{"interior","brazier",53.00,3.33,-301.00,0.0,5.88,4.50,5.91,true},
	{"interior","brazier",53.00,3.42,-287.00,0.0,5.88,4.50,5.91,true},
	{"interior","candles",-57.00,3.02,-104.00,-90.0,3.38,6.00,3.39,true},
	{"interior","candles",-57.00,3.06,-88.00,-90.0,3.38,6.00,3.39,true},
	{"interior","chair",-41.00,3.75,-158.00,0.0,3.43,5.50,3.36,true},
	{"interior","chair",-47.00,3.75,-146.50,-180.0,3.43,5.50,3.36,true},
	{"interior","chair",-52.00,3.75,-173.50,0.0,3.43,5.50,3.36,true},
	{"interior","globe",-33.00,3.75,-176.00,-120.0,5.37,6.50,5.44,true},
	{"interior","lectern",-34.00,3.75,-147.00,-60.0,4.31,6.00,3.93,true},
	{"interior","monsterhead",45.00,3.77,-213.00,0.0,5.40,7.19,3.97,true},
	{"interior","readingtable",-47.00,3.75,-152.00,0.0,15.00,4.80,8.60,true},
	{"interior","readingtable",-47.00,3.75,-167.80,0.0,15.00,4.80,8.60,true},
	{"interior","trophies",58.00,3.94,-238.00,150.0,5.60,3.91,0.73,true},
	{"interior","trophies",60.00,3.66,-97.00,90.0,6.40,4.47,0.83,true},
	{"interior","weaponrack2",-52.60,1.64,-283.92,-90.0,9.00,8.84,4.29,true},
	{"interior","weaponrack2",36.00,3.91,-214.00,0.0,8.10,7.96,3.86,true},
	{"interior","weaponrack2",62.00,3.67,-88.00,90.0,9.00,8.84,4.29,true},
	{"plaza","archway",0.00,0.60,-54.00,-180.0,38.00,32.79,14.71,true},
	{"plaza","barrel",-31.00,0.60,-33.00,0.0,3.38,4.25,3.38,true},
	{"plaza","barrel",42.00,0.60,-30.00,0.0,3.38,4.25,3.38,true},
	{"plaza","barrel",44.50,0.60,-32.50,0.0,3.18,4.00,3.18,true},
	{"plaza","barrelstack",52.00,0.60,26.00,-20.0,7.65,6.95,4.51,true},
	{"plaza","bench",-21.00,0.60,17.00,-56.0,8.00,4.83,3.30,true},
	{"plaza","bench",-24.00,0.61,-13.00,-114.4,8.00,4.83,3.30,true},
	{"plaza","bench",23.00,0.60,-15.00,120.1,8.00,4.83,3.30,true},
	{"plaza","bench",25.00,0.60,12.00,66.4,8.00,4.83,3.30,true},
	{"plaza","bench",28.00,0.60,-38.00,135.0,8.00,4.83,3.30,true},
	{"plaza","bench",42.00,0.60,2.00,63.4,8.00,4.83,3.30,true},
	{"plaza","bush",44.00,0.60,14.00,0.0,6.00,4.79,4.85,true},
	{"plaza","bush",54.00,0.60,-3.00,60.0,4.80,3.83,3.88,true},
	{"plaza","cart",-49.00,0.60,-17.00,35.3,12.00,7.32,7.95,true},
	{"plaza","claypot",-36.00,0.62,36.00,0.0,3.19,3.60,3.26,true},
	{"plaza","claypot",-38.00,0.60,39.00,20.0,2.60,2.92,2.65,true},
	{"plaza","claypot",38.00,0.60,40.00,0.0,3.19,3.60,3.26,true},
	{"plaza","crates",-46.00,0.60,-24.00,35.0,5.87,6.00,3.85,true},
	{"plaza","fishcrate",-36.00,0.61,-22.00,15.0,5.40,2.16,3.44,true},
	{"plaza","fountain2",0.00,0.10,0.00,0.0,29.90,31.83,29.92,true},
	{"plaza","lamptall",-11.00,0.60,50.00,0.0,4.11,26.25,4.10,true},
	{"plaza","lamptall",-17.00,0.60,-50.00,0.0,4.11,26.25,4.10,true},
	{"plaza","lamptall",-28.00,0.60,46.00,0.0,4.11,26.25,4.10,true},
	{"plaza","lamptall",17.00,0.60,-50.00,0.0,4.11,26.25,4.10,true},
	{"plaza","lamptall",26.00,0.63,46.00,0.0,4.11,26.25,4.10,true},
	{"plaza","lamptall",46.00,0.60,-40.00,0.0,4.11,26.25,4.10,true},
	{"plaza","noticeboard",36.00,0.60,-36.00,124.7,10.02,10.00,6.13,true},
	{"plaza","planter",-29.00,0.60,-40.00,0.0,6.29,3.85,6.30,true},
	{"plaza","planter",13.00,0.60,52.00,0.0,6.29,3.85,6.30,true},
	{"plaza","sacks",-34.00,0.60,-24.00,-10.0,5.66,4.46,6.00,true},
	{"plaza","signpost",-12.00,0.60,-45.00,-155.1,6.02,11.00,10.52,true},
	{"plaza","stall",-40.00,0.60,-30.00,-118.8,12.94,12.00,8.53,true},
	{"plaza","stall",44.00,0.60,34.00,57.3,12.94,12.00,8.53,true},
	{"plaza","tavernset",31.00,0.63,42.00,-78.4,10.05,6.58,11.00,true},
	{"plaza","tavernset",32.00,0.60,30.00,-78.4,10.05,6.58,11.00,true},
	{"plaza","tree",50.00,0.60,6.00,40.0,19.13,22.10,14.96,true},
	{"plaza","trough",-50.00,0.60,22.00,-45.0,8.50,2.69,3.91,true},
	{"plaza","well",-42.00,0.60,30.00,-30.0,9.63,13.00,7.74,true},
	{"portal","banner",-26.00,0.52,-352.00,-180.0,5.41,16.00,5.65,true},
	{"portal","banner",26.00,0.55,-352.00,-180.0,5.41,16.00,5.65,true},
	{"portal","barrelstack",45.00,0.31,-370.00,120.0,7.20,6.54,4.25,true},
	{"portal","brazier",-10.00,1.97,-346.00,0.0,5.88,4.50,5.91,true},
	{"portal","brazier",10.00,1.70,-346.00,0.0,5.88,4.50,5.91,true},
	{"portal","chest",-37.00,0.52,-356.00,-80.0,5.00,4.08,4.00,true},
	{"portal","crates",31.00,0.55,-352.00,20.0,5.87,6.00,3.85,true},
	{"portal","lamptall",-30.00,0.60,-343.00,0.0,4.11,26.25,4.10,true},
	{"portal","rocks",34.00,0.48,-404.00,60.0,6.01,5.31,7.70,true},
	{"portal","rubble",-40.00,0.31,-398.00,30.0,9.00,4.73,7.27,true},
	{"portal","sacks",33.00,0.51,-367.00,0.0,5.66,4.46,6.00,true},
	{"portal","tent",38.00,0.31,-360.00,-120.0,14.88,11.70,12.36,true},
	{"portal","weaponrack2",44.00,0.31,-350.00,-160.0,7.65,7.51,3.64,true},
}

-- 배경 숲: 덩어리 {중심x, 중심z, 나무 수, 반경} — Random.new(204)로 흩뿌림, 가장자리에 덤불·바위
local GROVES = {
	{-92,-10,4,14},{-84,52,3,10},{95,30,4,13},{88,-40,2,7},{-30,96,3,11},{42,100,4,13},
	{-108,-120,4,14},{-100,-215,3,10},{-112,-300,4,15},{106,-110,3,11},{112,-190,4,14},{100,-285,3,10},
	{-82,-390,4,13},{78,-370,3,11},{0,-445,4,16},
}
local LONE_TREES = {{-66,-46,0.9},{68,52,0.85}}

local lib = game:GetService("ServerStorage"):WaitForChild("DS_Props")
local plaza = workspace:WaitForChild("Plaza")
local PF = plaza:FindFirstChild("Props") or Instance.new("Folder")
PF.Name = "Props"
PF.Parent = plaza

local function addFx(c)
	local pr = c:GetAttribute("Prop")
	local function att(y)
		local a = Instance.new("Attachment") a.Name = "FX" a.Position = Vector3.new(0, y, 0) a.Parent = c
		return a
	end
	local function light(a, range, b, col)
		local pl = Instance.new("PointLight") pl.Range = range pl.Brightness = b pl.Color = col pl.Shadows = false pl.Parent = a
	end
	if pr == "lamptall" then
		light(att(c.Size.Y * 0.33), 24, 0.6, Color3.fromRGB(255, 196, 110))
	elseif pr == "lamp" then
		light(att(c.Size.Y * 0.3), 18, 0.5, Color3.fromRGB(255, 196, 110))
	elseif pr == "brazier" then
		local a = att(c.Size.Y * 0.38)
		local f = Instance.new("Fire") f.Size = 4 f.Heat = 7 f.Color = Color3.fromRGB(255, 150, 60) f.SecondaryColor = Color3.fromRGB(255, 90, 30) f.Parent = a
		light(a, 16, 0.7, Color3.fromRGB(255, 160, 80))
	elseif pr == "candles" then
		light(att(c.Size.Y * 0.45), 10, 0.4, Color3.fromRGB(255, 210, 140))
	end
end

local function place(zone, name, x, y, z, yaw, sx, sy, sz, collide)
	local base = lib:FindFirstChild(name)
	if not base then warn("소품 없음: " .. name) return end
	local c = base:Clone()
	if type(sy) == "boolean" then -- 배경 숲: (배율, 충돌)
		collide = sy
		c.Size = c.Size * sx
	else -- 배치표: 절대 크기
		c.Size = Vector3.new(sx, sy, sz)
	end
	c.PivotOffset = CFrame.new(0, -c.Size.Y / 2, 0)
	c.CanCollide = collide
	c:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw), 0))
	c:SetAttribute("Zone", zone)
	addFx(c)
	c.Parent = PF
	return c
end

PF:ClearAllChildren()
for i, r in LAYOUT do
	place(table.unpack(r))
	if i % 40 == 0 then task.wait() end
end

-- 배경 숲
local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = {PF}
local function groundY(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 7, z), Vector3.new(0, -20, 0), rp)
	return hit and hit.Position.Y or 0
end
local R = Random.new(204)
local function tree(x, z, s)
	local h = lib.tree.Size.Y * s
	place("backdrop", "tree", x, groundY(x, z) - h * 0.05, z, R:NextNumber(0, 360), s, true)
end
for _, g in GROVES do
	local cx, cz, n, rad = g[1], g[2], g[3], g[4]
	for _ = 1, n do
		local a, d = R:NextNumber(0, math.pi * 2), rad * math.sqrt(R:NextNumber())
		tree(cx + math.cos(a) * d, cz + math.sin(a) * d, R:NextNumber(0.72, 1.15))
	end
	for _ = 1, math.floor(n * 1.2) do
		local a, d = R:NextNumber(0, math.pi * 2), rad + R:NextNumber(-3, 6)
		local x, z = cx + math.cos(a) * d, cz + math.sin(a) * d
		place("backdrop", R:NextNumber() < 0.7 and "bush" or "rocks", x, groundY(x, z), z, R:NextNumber(0, 360), R:NextNumber(0.7, 1.2), false)
	end
	task.wait()
end
for _, t in LONE_TREES do tree(t[1], t[2], t[3]) end

print(("[town_props_layout] 소품 %d개 배치"):format(#PF:GetChildren()))
