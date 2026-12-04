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

	행 형식: {구역, 소품, x, y, z, 회전(도), 크기 배율, 충돌}
	회전 규칙: 0 → 앞면이 −Z(포탈 쪽), 90 → −X, −90 → +X, 180 → +Z(광장 쪽)
]]

local LAYOUT = {
	-- 광장: 분수 + 의자 4개(분수 쪽), 큰길 입구 아치·가로등·이정표
	{"plaza","fountain2",0,0.10,0,0,0.88,true},
	{"plaza","bench",-24,0.61,-13,-114.4,1,true},{"plaza","bench",23,0.60,-15,120.1,1,true},
	{"plaza","bench",-21,0.60,17,-56,1,true},{"plaza","bench",25,0.60,12,66.4,1,true},
	{"plaza","archway",0,0.60,-54,180,1,true},
	{"plaza","lamp",-17,0.60,-50,0,1,true},{"plaza","lamp",17,0.60,-50,0,1,true},
	{"plaza","signpost",-12,0.60,-45,-155.1,1,true},
	-- 북서: 아침 장(노점 + 짐 내린 수레)
	{"plaza","stall",-40,0.60,-30,-118.8,1,true},{"plaza","cart",-49,0.60,-17,35.3,1,true},
	{"plaza","crates",-46,0.60,-24,35,0.75,true},{"plaza","sacks",-34,0.60,-24,-10,1,true},
	{"plaza","barrel",-31,0.60,-33,0,0.85,true},{"plaza","fishcrate",-36,0.61,-22,15,0.9,true},
	{"plaza","planter",-29,0.60,-40,0,0.7,true},
	-- 북동: 파티 모집 게시판
	{"plaza","noticeboard",36,0.60,-36,124.7,1,true},{"plaza","bench",28,0.60,-38,135,1,true},
	{"plaza","barrel",42,0.60,-30,0,0.85,true},{"plaza","barrel",44.5,0.60,-32.5,0,0.8,true},
	{"plaza","lamp",46,0.60,-40,0,1,true},
	-- 동: 나무 그늘 쉼터
	{"plaza","tree",50,0.60,6,40,0.85,true},{"plaza","bush",44,0.60,14,0,1,true},
	{"plaza","bush",54,0.60,-3,60,0.8,true},{"plaza","bench",42,0.60,2,63.4,1,true},
	-- 남동: 노천 먹거리 노점 + 탁자
	{"plaza","stall",44,0.60,34,57.3,1,true},{"plaza","tavernset",32,0.60,30,-78.4,1,true},
	{"plaza","tavernset",31,0.63,42,-78.4,1,true},{"plaza","barrelstack",52,0.60,26,-20,0.85,true},
	{"plaza","claypot",38,0.60,40,0,0.8,true},{"plaza","lamp",26,0.63,46,0,1,true},
	-- 남서: 우물
	{"plaza","well",-42,0.60,30,-30,1,true},{"plaza","trough",-50,0.60,22,-45,0.85,true},
	{"plaza","claypot",-36,0.62,36,0,0.8,true},{"plaza","claypot",-38,0.60,39,20,0.65,true},
	{"plaza","lamp",-28,0.60,46,0,1,true},
	-- 스폰 쪽
	{"plaza","lamp",-11,0.60,50,0,1,true},{"plaza","planter",13,0.60,52,0,0.7,true},

	-- 큰길: 가로등 엇갈리게
	{"avenue","lamp",-18.5,0,-68,-90,1,true},{"avenue","lamp",-18.5,0,-138,-90,1,true},
	{"avenue","lamp",-18.5,0,-204,-90,1,true},{"avenue","lamp",-18.5,0,-274,-90,1,true},
	{"avenue","lamp",18.5,0.52,-104,90,1,true},{"avenue","lamp",18.5,0.60,-172,90,1,true},
	{"avenue","lamp",18.5,0,-242,90,1,true},{"avenue","lamp",18.5,0,-312,90,1,true},

	-- 건물 앞: 가게마다 장면 하나
	{"fronts","goddess",-22,0,-81,-90,1,true},{"fronts","candles",-20.5,0,-85.5,-80,0.8,true},{"fronts","candles",-23,0,-86.5,-100,0.6,true}, -- 신전: 여신상과 봉헌 촛대
	{"fronts","bench",-23,0,-149,-90,1,true},{"fronts","crates",-24,0,-144.5,-15,0.55,true}, -- 도서관: 처마 밑 독서 의자
	{"fronts","cart",-23,0,-205,0,0.85,true},{"fronts","strongboxes",-27.5,0,-209,-70,0.8,true},{"fronts","chest",-21,0,-211,-40,1,true}, -- 거래소: 금고 싣는 수레
	{"fronts","weaponrack2",-21,0,-281,-90,1,true},{"fronts","grindstone",-24,0,-306,-60,1,true}, -- 대장간: 길가 진열 + 밖으로 번진 작업
	{"fronts","quenchtub",-26,0,-311,10,0.9,true},{"fronts","firewood",-21,0,-314,0,0.8,true},{"fronts","lumber",-28,0,-317,80,0.7,true},
	{"fronts","armorstand",25,0,-78,100,1,true},{"fronts","weaponrack2",24,0.52,-115,95,0.9,true}, -- 길드: 훈련 장비(교관은 x=13)
	{"fronts","crates",27,0,-180,80,0.8,true},{"fronts","barrel",23.5,0,-183,0,1,true},{"fronts","barrel",24.5,0,-186,0,0.85,true}, -- 상점: 들여놓을 물건 + 수레
	{"fronts","sacks",28,0,-186,30,1,true},{"fronts","cart",21,0,-193,-10,0.85,true},
	{"fronts","noticeboard",23,0,-233,82,1,true},{"fronts","barrel",25.5,0,-228,0,0.8,true}, -- 현상수배소: 수배 게시판
	{"fronts","lionstatue",29,0,-284,90,1,true},{"fronts","lionstatue",29,0,-304,90,1,true}, -- 명예의 전당: 계단 양옆 사자

	-- 건물 안: 원래 가구와 겹치지 않는 것만
	{"interior","candles",-57,3.06,-88,-90,1,true},{"interior","candles",-57,3.02,-104,-90,1,true}, -- 신전 제단 양옆
	{"interior","globe",-57,3.72,-169,-90,1,true},{"interior","scrollrack",-54,3.79,-177,180,1,true}, -- 도서관 안쪽 빈 바닥
	{"interior","weaponrack2",-61,2.28,-280,-90,1,true},{"interior","armorstand",-61,2.26,-308,-90,1,true}, -- 대장간 벽
	{"interior","weaponrack2",62,3.67,-88,90,1,true},{"interior","armorstand",62,4.26,-106,90,1,true},{"interior","trophies",60,3.66,-97,90,0.8,true}, -- 길드 벽
	{"interior","weaponrack2",36,3.91,-214,0,0.9,true},{"interior","monsterhead",45,3.77,-213,0,0.9,true},{"interior","trophies",58,3.94,-238,150,0.7,true}, -- 현상수배소
	{"interior","herostatue",56,3.18,-294,90,0.7,true},{"interior","brazier",53,3.42,-287,0,1,true},{"interior","brazier",53,3.33,-301,0,1,true}, -- 명예의 전당
	{"interior","banner",57.5,3.41,-282,90,1,true},{"interior","banner",57.5,3.33,-306,90,1,true},
	{"interior","trophies",45,8.82,-289,90,0.42,true},{"interior","trophies",45,8.79,-314,90,0.42,true}, -- 받침대 위
	{"interior","monsterhead",45,8.71,-277,90,0.6,true},{"interior","monsterhead",45,8.83,-302,90,0.6,true},

	-- 포탈 광장(차원광장)
	{"portal","archway",0,0.30,-334,180,0.9,true},
	{"portal","brazier",-17,0.49,-331,0,1,true},{"portal","brazier",17,0.49,-331,0,1,true},
	{"portal","banner",-24,0.60,-336,180,1,true},{"portal","banner",24,0.57,-336,180,1,true},
	{"portal","tent",38,0.31,-360,-120,0.9,true},{"portal","crates",31,0.55,-352,20,0.75,true}, -- 동쪽 보급소
	{"portal","sacks",33,0.51,-367,0,1,true},{"portal","weaponrack2",44,0.31,-350,-160,0.85,true},
	{"portal","barrelstack",45,0.31,-370,120,0.8,true},
	{"portal","armorstand",-34,0.52,-350,-60,1,true},{"portal","chest",-37,0.52,-356,-80,1,true},{"portal","lamp",-30,0.60,-343,0,1,true}, -- 서쪽 경비 초소
	{"portal","rubble",-40,0.31,-398,30,1,true},{"portal","rocks",34,0.48,-404,60,1.1,true},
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
	if pr == "lamp" then
		light(att(c.Size.Y * 0.3), 18, 0.5, Color3.fromRGB(255, 196, 110))
	elseif pr == "brazier" then
		local a = att(c.Size.Y * 0.38)
		local f = Instance.new("Fire") f.Size = 4 f.Heat = 7 f.Color = Color3.fromRGB(255, 150, 60) f.SecondaryColor = Color3.fromRGB(255, 90, 30) f.Parent = a
		light(a, 16, 0.7, Color3.fromRGB(255, 160, 80))
	elseif pr == "candles" then
		light(att(c.Size.Y * 0.45), 10, 0.4, Color3.fromRGB(255, 210, 140))
	end
end

local function place(zone, name, x, y, z, yaw, s, collide)
	local base = lib:FindFirstChild(name)
	if not base then warn("소품 없음: " .. name) return end
	local c = base:Clone()
	if s ~= 1 then c.Size = c.Size * s c.PivotOffset = CFrame.new(0, -c.Size.Y / 2, 0) end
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
