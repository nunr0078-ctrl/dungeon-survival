-- 2층 짐승의 소굴 생성기 (원작 근거는 Config/Floor2.luau 머리말, 시안 assets/floor2/2층_시안_2_짐승의소굴.jpg)
-- 협곡 미로: 땅을 통째로 절벽(지형)으로 채운 뒤 칸과 칸 사이 길을 넓게 파내고, 그 앞에 절벽 판(모형 Cliff*)을 세워 진짜 벽으로 쓴다(위는 하늘로 트임).
--   · 무작위 깊이 우선 미로 + 샛길 → 갈림길이 아주 많다. 길 폭 28(12-25 사용자 확정: 전에는 14라 카메라가 벽에 끼었음)
--   · 서쪽 끝 가운데로 들어와 동쪽 깊은 곳으로. 동쪽 deepFrom 부터 절벽이 검고 바닥이 잿빛이다(8등급 구역)
--   · 막다른 칸 일부는 천장 있는 동굴 → 몬스터 소굴. 굴마다 사는 짐승이 정해져 있고(kind) 살림도 그에 맞춤
--   · 길 위 쓰레기 더미, 일부는 밑에 구덩이(밟으면 빠진다). 이미 꺼져 속이 보이는 것도 있다
--   · 가장 깊은 곳에 3층 포탈 비석 하나(원작에 개수 없음 → 하나)
-- 돌려주는 canyon: start, arrival, steles, dens({pos, deep, kind}), roams({pos, deep}), pits({pos, r}), nav, deepX, groundAt, rng, folder
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor2 = require(ReplicatedStorage.Shared.Config.Floor2)
local Props = require(script.Parent.Floor2Props)

local CanyonGenerator = {}
local terrain = Workspace.Terrain
local V3 = Vector3.new

local CLIFF_NEAR = Enum.Material.Sandstone -- 붉은 갈색 절벽
local CLIFF_DEEP = Enum.Material.Limestone -- 검은 절벽(색을 검게 바꿔 씀)
local FLOOR = Enum.Material.Sandstone -- 붉은 모랫바닥(절벽과 같은 재질)
local FLOOR_DEEP = Enum.Material.Slate -- 깊은 곳 잿빛 돌바닥(색은 1층이 정함). Rock 은 푸른 빛 아래서 보라색으로 떴음(12-25)

function CanyonGenerator.generate(dir: string, seed: number)
	local R = Floor2.REGIONS[dir]
	local O = R.origin
	local C, cols, rows = R.cell, R.cols, R.rows
	local W, L = cols * C, rows * C
	local H = R.cliffHeight
	local rng = Random.new(seed)
	local made0 = Props.made
	local function rnd(a: number, b: number): number
		return rng:NextNumber(a, b)
	end

	local old = Workspace:FindFirstChild("Floor2_" .. dir)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Floor2_" .. dir

	local x0, z0 = O.X - W / 2, O.Z - L / 2
	local deepCol = math.floor(cols * R.deepFrom)
	local deepX = x0 + deepCol * C

	---------------------------------------------------------------- 미로(칸·연결)
	local cells = {}
	local function key(i, j)
		return i * 1000 + j
	end
	for i = 0, cols - 1 do
		for j = 0, rows - 1 do
			cells[key(i, j)] = {
				i = i, j = j, key = key(i, j),
				pos = V3(x0 + C / 2 + i * C, O.Y, z0 + C / 2 + j * C),
				links = {}, deep = i >= deepCol,
			}
		end
	end
	local DIRS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
	local function link(a, b)
		a.links[b.key] = b
		b.links[a.key] = a
	end
	local startCell = cells[key(0, math.floor(rows / 2))]
	-- 미로: 대개 마지막 칸에서 이어 가고(굽이진 긴 길), 가끔 아무 칸에서나 가지를 침(갈림길·막다른 칸이 많아짐)
	local seen = { [startCell.key] = true }
	local stack = { startCell }
	while #stack > 0 do
		local at = if rng:NextNumber() < 0.3 then rng:NextInteger(1, #stack) else #stack
		local c = stack[at]
		local opts = {}
		for _, d in DIRS do
			local n = cells[key(c.i + d[1], c.j + d[2])]
			if n and not seen[n.key] then
				table.insert(opts, n)
			end
		end
		if #opts == 0 then
			table.remove(stack, at)
		else
			local n = opts[rng:NextInteger(1, #opts)]
			seen[n.key] = true
			link(c, n)
			table.insert(stack, n)
		end
	end
	-- 칸은 늘 같은 차례로 훑는다(사전 순서에 맡기면 같은 시드라도 달라짐)
	local ordered = {}
	for i = 0, cols - 1 do
		for j = 0, rows - 1 do
			table.insert(ordered, cells[key(i, j)])
		end
	end
	local function degree(c)
		local n = 0
		for _ in c.links do
			n += 1
		end
		return n
	end
	-- 입구에서 거리(BFS)
	local function distances()
		local dist = { [startCell.key] = 0 }
		local queue, head = { startCell }, 1
		while head <= #queue do
			local c = queue[head]
			head += 1
			for k, n in c.links do
				if dist[k] == nil then
					dist[k] = dist[c.key] + 1
					table.insert(queue, n)
				end
			end
		end
		return dist
	end
	local exitCell -- 가장 깊은 곳의 막다른 칸
	do
		local dist = distances()
		for _, c in ordered do
			if c.i >= cols - 2 and degree(c) == 1 and (not exitCell or dist[c.key] > dist[exitCell.key]) then
				exitCell = c
			end
		end
		for _, c in ordered do
			if not exitCell and c.i == cols - 1 then
				exitCell = c
			end
		end
	end

	-- 소굴(동굴): 막다른 칸 중 입구·출구와 그 이웃이 아닌 곳. 샛길을 내기 전에 골라 두고 샛길이 뚫지 않게 한다
	-- (전에는 샛길을 먼저 내서 막다른 칸이 둘·셋만 남기도 했음 12-25. 원작: 몬스터 대부분이 절벽 동굴에 산다)
	local denList = {}
	do
		local pools = { near = {}, deep = {} }
		for _, c in ordered do
			if degree(c) == 1 and c ~= startCell and c ~= exitCell and not startCell.links[c.key] and not exitCell.links[c.key] and c.i > 0 then
				table.insert(if c.deep then pools.deep else pools.near, c)
			end
		end
		for _, list in { pools.near, pools.deep } do -- 섞기
			for k = #list, 2, -1 do
				local m = rng:NextInteger(1, k)
				list[k], list[m] = list[m], list[k]
			end
		end
		local wantDeep = math.floor(R.dens * 0.4 + 0.5)
		while #denList < R.dens and (#pools.near > 0 or #pools.deep > 0) do
			local deepNow = 0
			for _, c in denList do
				if c.deep then
					deepNow += 1
				end
			end
			local from = if #pools.deep > 0 and (deepNow < wantDeep or #pools.near == 0) then pools.deep elseif #pools.near > 0 then pools.near else pools.deep
			local c = table.remove(from) :: any
			c.shut = true
			table.insert(denList, c)
		end
		exitCell.shut = true
	end
	-- 샛길: 갈림길·고리를 더한다(원작: 갈림길이 워낙 많다). 굴과 출구 칸은 한쪽만 트인 채로 둔다
	for _, c in ordered do
		for _, d in { { 1, 0 }, { 0, 1 } } do
			local n = cells[key(c.i + d[1], c.j + d[2])]
			if n and not c.links[n.key] and not c.shut and not n.shut and rng:NextNumber() < R.extraLinks then
				link(c, n)
			end
		end
	end
	local dist = distances()
	local NEAR_KIND, DEEP_KIND = { "mole", "wolf", "bear" }, { "tiger", "werewolf" }
	local nn, nd = rng:NextInteger(0, 2), rng:NextInteger(0, 1)
	for _, c in denList do
		c.den = true
		if c.deep then
			nd += 1
			c.kind = DEEP_KIND[nd % 2 + 1]
		else
			nn += 1
			c.kind = NEAR_KIND[nn % 3 + 1]
		end
	end

	---------------------------------------------------------------- 지형: 채우고 파낸다(절벽 판이 앞에 서므로 판보다 4 뒤까지)
	terrain:SetMaterialColor(CLIFF_NEAR, Color3.fromRGB(114, 76, 57))
	terrain:SetMaterialColor(CLIFF_DEEP, Color3.fromRGB(31, 32, 38))
	local pad = 60
	local pw = R.pathWidth
	local half = pw / 2
	local cut = pw + 8
	local TH = H - 10 -- 판 꼭대기(53~62)가 하늘에 드러나게 지형은 조금 낮게
	terrain:FillBlock(CFrame.new(O + V3(0, H / 2 + 20, 0)), V3(W + pad * 2, H + 60, L + pad * 2), Enum.Material.Air)
	local nearW = deepX - (x0 - pad)
	terrain:FillBlock(CFrame.new(V3(x0 - pad + nearW / 2, O.Y + TH / 2, O.Z)), V3(nearW, TH, L + pad * 2), CLIFF_NEAR)
	local deepW = (x0 + W + pad) - deepX
	terrain:FillBlock(CFrame.new(V3(deepX + deepW / 2, O.Y + TH / 2, O.Z)), V3(deepW, TH, L + pad * 2), CLIFF_DEEP)
	task.wait()

	local function carveCorridor(a: Vector3, b: Vector3, width: number, height: number, over: number)
		local mid = (a + b) / 2
		local len = (V3(b.X, 0, b.Z) - V3(a.X, 0, a.Z)).Magnitude
		local cf = CFrame.lookAt(V3(mid.X, O.Y + height / 2, mid.Z), V3(b.X, O.Y + height / 2, b.Z))
		terrain:FillBlock(cf, V3(width, height, len + over), Enum.Material.Air)
	end
	local ROOM, ROOM_H = 40, 20
	local pairsList = {} -- 트인 길(칸 둘)
	local mouths = {} -- 굴 입구 { outer, den, d }
	local n = 0
	for _, c in ordered do
		if not c.den then
			terrain:FillBlock(CFrame.new(c.pos + V3(0, H / 2 + 5, 0)), V3(cut, H + 12, cut), Enum.Material.Air)
		else
			-- 둥근 천장 굴: 큰 공 하나로 파고 벽·천장을 울퉁불퉁하게
			terrain:FillBall(c.pos + V3(0, 1, 0), ROOM_H + 1, Enum.Material.Air)
			terrain:FillCylinder(CFrame.new(c.pos + V3(0, 5, 0)), 10, ROOM / 2, Enum.Material.Air)
			for _ = 1, 9 do
				local a = rnd(0, 6.28)
				terrain:FillBall(c.pos + V3(math.cos(a) * ROOM * 0.4, rnd(5, 14), math.sin(a) * ROOM * 0.4), rnd(5, 8), Enum.Material.Air)
			end
		end
		for _, d in { { 1, 0 }, { 0, 1 } } do
			local nb = cells[key(c.i + d[1], c.j + d[2])]
			if nb and c.links[nb.key] then
				if c.den or nb.den then
					local outer, den = if c.den then nb else c, if c.den then c else nb
					local dv = (den.pos - outer.pos).Unit
					table.insert(mouths, { outer = outer, den = den, d = dv })
					carveCorridor(outer.pos + dv * half, den.pos, 17, 15, 2)
				else
					table.insert(pairsList, { c, nb })
					carveCorridor(c.pos, nb.pos, cut, H + 12, 0)
				end
			end
		end
		n += 1
		if n % 24 == 0 then
			task.wait()
		end
	end
	-- 바닥을 다시 깔아 평평하게(동굴 방 둥근 바닥도 메움)
	terrain:FillBlock(CFrame.new(V3(x0 - pad + nearW / 2, O.Y - 6, O.Z)), V3(nearW, 12, L + pad * 2), FLOOR)
	terrain:FillBlock(CFrame.new(V3(deepX + deepW / 2, O.Y - 6, O.Z)), V3(deepW, 12, L + pad * 2), FLOOR_DEEP)
	for _ = 1, 26 do -- 두 바닥이 섞이는 띠
		terrain:FillCylinder(CFrame.new(V3(deepX + rnd(-34, 34), O.Y - 2, O.Z + rnd(-L / 2, L / 2))), 4, rnd(6, 14), if rng:NextNumber() < 0.5 then FLOOR else FLOOR_DEEP)
	end
	task.wait()

	local groundParams = RaycastParams.new()
	groundParams.FilterType = Enum.RaycastFilterType.Include
	groundParams.FilterDescendantsInstances = { terrain }
	local function groundAt(p: Vector3): Vector3
		local hit = Workspace:Raycast(V3(p.X, O.Y + 8, p.Z), V3(0, -30, 0), groundParams)
		return if hit then hit.Position else V3(p.X, O.Y, p.Z)
	end
	local steps = 0
	local function breathe()
		steps += 1
		if steps % 50 == 0 then
			task.wait()
		end
	end
	local function sub(name: string): Folder
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = folder
		return f
	end
	local walls, stuff, trashFolder = sub("Walls"), sub("Props"), sub("Trash")

	---------------------------------------------------------------- 절벽 판·모서리 기둥·굴 입구·돌다리
	local function tintOf(x: number): string
		return if x >= deepX then "E2" else "E"
	end
	local NEAR_WALL, DEEP_WALL = { "CliffA", "CliffB", "CliffC" }, { "CliffA", "CliffB", "CliffC", "CliffClaw", "CliffClaw" }
	local last = ""
	local function panel(p: Vector3, inward: Vector3)
		local deep = p.X >= deepX
		local list = if deep then DEEP_WALL elseif rng:NextNumber() < 0.06 then DEEP_WALL else NEAR_WALL
		local name = list[rng:NextInteger(1, #list)]
		if name == last then
			name = list[rng:NextInteger(1, #list)]
		end
		last = name
		Props.place(name, Props.face(p - inward * 0.4 + V3(0, -1.2, 0), inward), walls, V3(1, rnd(0.92, 1.24), 1), tintOf(p.X))
		breathe()
	end
	for _, c in ordered do
		if c.den then
			continue
		end
		for _, d in DIRS do -- 막힌 쪽
			local nb = cells[key(c.i + d[1], c.j + d[2])]
			if not nb or not c.links[nb.key] then
				local dv = V3(d[1], 0, d[2])
				panel(c.pos + dv * half, -dv)
			end
		end
		for _, dx in { -1, 1 } do -- 두 길이 꺾이는 모서리
			for _, dz in { -1, 1 } do
				local a, b = cells[key(c.i + dx, c.j)], cells[key(c.i, c.j + dz)]
				if a and b and c.links[a.key] and c.links[b.key] and not (a.den and b.den) then
					local at = c.pos + V3(dx * (half + 5.5), -1.2, dz * (half + 5.5))
					Props.place("CliffCorner", Props.yaw(at, rnd(0, 6.28)), walls, V3(1, rnd(0.94, 1.16), 1), tintOf(at.X))
					breathe()
				end
			end
		end
	end
	for _, e in pairsList do -- 트인 길 양옆
		local a, b = e[1].pos, e[2].pos
		local mid, along = (a + b) / 2, (b - a).Unit
		local s = V3(-along.Z, 0, along.X)
		panel(mid + s * half, -s)
		panel(mid - s * half, s)
	end
	for _, m in mouths do
		local at = m.outer.pos + m.d * half
		Props.place("CaveMouth", Props.face(at + V3(0, -0.6, 0), -m.d), walls, V3(1, 1.02, 1), tintOf(at.X))
		breathe()
	end

	---------------------------------------------------------------- 쓰레기 더미·구덩이(시안 자리 8)
	local pits = {}
	local openCells = {}
	for _, c in ordered do
		if not c.den and c ~= startCell and c ~= exitCell and not startCell.links[c.key] then
			table.insert(openCells, c)
		end
	end
	local used = {} -- 큰 물건이 놓인 자리 { pos, r }
	local function free(p: Vector3, r: number): boolean
		for _, u in used do
			if V3(u.pos.X - p.X, 0, u.pos.Z - p.Z).Magnitude < u.r + r then
				return false
			end
		end
		return true
	end
	for _ = 1, R.trash do
		local c = openCells[rng:NextInteger(1, #openCells)]
		local nbs = {}
		for _, d in DIRS do
			local nb = cells[key(c.i + d[1], c.j + d[2])]
			if nb and c.links[nb.key] and not nb.den then
				table.insert(nbs, nb)
			end
		end
		local p, side = c.pos, V3(1, 0, 0)
		if #nbs > 0 and rng:NextNumber() < 0.7 then -- 칸 사이 길 위, 한쪽으로 치우치게(옆으로 지나갈 수 있게)
			local nb = nbs[rng:NextInteger(1, #nbs)]
			p = c.pos:Lerp(nb.pos, rnd(0.34, 0.66))
			local al = (nb.pos - c.pos).Unit
			side = V3(-al.Z, 0, al.X)
		else
			side = CFrame.Angles(0, rnd(0, 6.28), 0) * side
		end
		if rng:NextNumber() < 0.5 then
			side = -side
		end
		p += side * rnd(3.5, 5.5)
		if free(p, 9) then
			local tint = tintOf(p.X)
			local withPit = rng:NextNumber() < R.pitChance
			table.insert(used, { pos = p, r = 9 })
			if withPit then
				-- 깊이 6쯤, 바닥은 새까맣게. 지형은 4칸 단위라 칸에 맞춰 네모로 파야 제 깊이가 나온다(공·원기둥으로 파면 얕은 웅덩이가 됨 12-25)
				p = V3(math.floor(p.X / 4) * 4 + 2, p.Y, math.floor(p.Z / 4) * 4 + 2)
				local gy = O.Y + 2
				terrain:FillBlock(CFrame.new(V3(p.X, O.Y - 2, p.Z)), V3(12, 12, 12), Enum.Material.Air) -- 바닥은 -6(지형 겉면은 채운 칸 위로 2 올라온다)
				local out = if math.abs(side.X) > math.abs(side.Z) then V3(-math.sign(side.X), 0, 0) else V3(0, 0, -math.sign(side.Z)) -- 길 가운데 쪽은 비탈(걸어 나올 수 있게)
				terrain:FillBlock(CFrame.new(V3(p.X, O.Y, p.Z) + out * 8), V3(4 + math.abs(out.Z) * 8, 8, 4 + math.abs(out.X) * 8), Enum.Material.Air)
				local pit: any = { pos = V3(p.X, O.Y, p.Z), r = R.pitRadius }
				table.insert(pits, pit)
				Props.place("PitRim", Props.yaw(V3(p.X, gy - 0.3, p.Z), rnd(0, 6.28)), trashFolder, V3(1.06, 1, 1.06), tint)
				for _, d in Props.place("WormHole", CFrame.new(V3(p.X, O.Y - 2.8, p.Z)), trashFolder, 1.5, nil, { only = "Dark", solid = false }) do
					CollectionService:AddTag(d, "PitDark") -- 빠진 사람 화면에서는 치움(client/Floor2Fx)
				end
				if rng:NextNumber() < 0.62 then -- 아직 안 꺼진 것: 겉보기엔 그냥 쓰레기 더미
					pit.cover = Props.place("TrashHeap", Props.yaw(V3(p.X, gy - 0.5, p.Z), rnd(0, 6.28)), trashFolder, V3(1.2, 0.9, 1.2), tint, { solid = false }) -- 누가 빠지면 함께 꺼짐(Floor2Service)
				end
			else
				Props.place("TrashHeap", Props.yaw(groundAt(p) + V3(0, -0.2, 0), rnd(0, 6.28)), trashFolder, rnd(0.85, 1.1), tint, { solid = false })
			end
			breathe()
		end
	end

	---------------------------------------------------------------- 길가 소품
	local function put(name: string, p: Vector3, cf: CFrame?, scale: any, o: any?)
		local g = groundAt(p)
		Props.place(name, if cf then CFrame.new(g) * cf.Rotation else Props.yaw(g, rnd(0, 6.28)), stuff, scale, tintOf(p.X), o)
		breathe()
	end
	local function toward(d: Vector3): CFrame
		return CFrame.lookAt(V3(0, 0, 0), d)
	end
	local wind = V3(1, 0, 0.2) -- 마른 풀·가시나무가 눕는 쪽(Config WIND.E)
	local leanCf = toward(V3(-wind.Z, 0, wind.X)) -- 모형은 왼쪽(-X)으로 휘어 있음 → 왼쪽이 바람 가는 쪽이 되게
	local function weeds(p: Vector3, k: number)
		for _ = 1, k do
			local q = p + V3(rnd(-3, 3), 0, rnd(-3, 3))
			put(if rng:NextNumber() < 0.8 then "DryGrass" else "PebblesB", q, leanCf * CFrame.Angles(0, rnd(-0.4, 0.4), 0), rnd(0.9, 1.5))
		end
	end
	local arches = 0
	for _, e in pairsList do
		local a, b = e[1], e[2]
		local mid, along = (a.pos + b.pos) / 2, (b.pos - a.pos).Unit
		local s = V3(-along.Z, 0, along.X)
		local deep = mid.X >= deepX
		if arches < R.arches and a ~= startCell and b ~= startCell and rng:NextNumber() < 0.14 then
			arches += 1
			Props.place("RockArch", Props.face(groundAt(mid) + V3(0, -0.6, 0), along), walls, V3(1.04, rnd(1, 1.2), 1.1), tintOf(mid.X))
		end
		for _, sd in { 1, -1 } do
			for t = -1, 1 do
				if rng:NextNumber() < 0.62 then
					weeds(mid + along * (t * 10 + rnd(-3, 3)) + s * sd * rnd(9, 11), rng:NextInteger(1, 3))
				end
			end
			local p = mid + along * rnd(-11, 11) + s * sd * rnd(8.5, 10.5)
			if free(p, 5) then
				local k = rng:NextNumber()
				local name, sc
				if deep then
					name, sc = if k < 0.2 then "TeethRocks" elseif k < 0.38 then "BlockHeap" elseif k < 0.5 then "StainSlab" elseif k < 0.64 then "BonePile" elseif k < 0.74 then "RockNeedle" else nil, if k < 0.2 then 0.72 elseif k < 0.38 then 0.6 elseif k < 0.5 then 0.8 elseif k < 0.64 then 1 else 0.62
				else
					name, sc = if k < 0.24 then "WindBush" elseif k < 0.42 then "BoulderA" elseif k < 0.52 then "BoulderB" elseif k < 0.6 then "RockNeedle" elseif k < 0.66 then "HandCart" elseif k < 0.72 then "RopeLadder" else nil, if k < 0.24 then rnd(1.2, 1.8) elseif k < 0.42 then rnd(0.9, 1.3) elseif k < 0.52 then 0.75 elseif k < 0.6 then 0.55 else 1
				end
				if name then
					put(name, p, if name == "WindBush" then leanCf elseif name == "TeethRocks" then toward(-s * sd) else nil, sc)
					table.insert(used, { pos = p, r = 5 })
				end
			end
		end
	end
	local MARKS = 0
	for _, c in openCells do
		local shut = {}
		for _, d in DIRS do
			local nb = cells[key(c.i + d[1], c.j + d[2])]
			if not nb or not c.links[nb.key] then
				table.insert(shut, V3(d[1], 0, d[2]))
			end
		end
		local deg = degree(c)
		if deg >= 3 and MARKS < R.marks and rng:NextNumber() < 0.6 then -- 갈림길: 먼저 온 탐험가가 천을 묶어 둔 표시
			local a = rng:NextInteger(0, 3) * math.pi / 2 + math.pi / 4
			local p = c.pos + V3(math.cos(a), 0, math.sin(a)) * 9.5
			if free(p, 4) then
				MARKS += 1
				put("PathMark", p, nil, 1.05)
				table.insert(used, { pos = p, r = 4 })
			end
		elseif #shut > 0 and rng:NextNumber() < 0.75 then
			local d = shut[rng:NextInteger(1, #shut)]
			local back = toward(-d)
			local k = rng:NextNumber()
			local p = c.pos + d * (half - 5)
			if free(p, 8) then
				if deg == 1 then -- 막다른 길
					put(if k < 0.4 then "LeanSlabs" elseif k < 0.7 then "SplitBoulder" else "BlockHeap", p, back, if k < 0.4 then 0.85 else 0.95)
				elseif c.deep then
					put(if k < 0.24 then "RockOverhang" elseif k < 0.44 then "BlockHeap" elseif k < 0.6 then "RibCage" elseif k < 0.78 then "TeethRocks" else "SplitBoulder", p, back, if k < 0.24 then 0.9 elseif k < 0.6 then 0.8 else 0.78)
				else
					put(if k < 0.24 then "LeanSlabs" elseif k < 0.42 then "RockNeedle" elseif k < 0.58 then "BlockHeap" elseif k < 0.74 then "HandCart" elseif k < 0.88 then "BoulderB" else "RockOverhang", p, back, if k < 0.24 then 0.7 elseif k < 0.42 then 0.75 elseif k < 0.58 then 0.65 elseif k < 0.88 then 1 else 0.85)
				end
				table.insert(used, { pos = p, r = 8 })
			end
			weeds(c.pos + d * (half - 3) + V3(d.Z, 0, d.X) * rnd(-9, 9), 3)
		end
		if c.deep and rng:NextNumber() < 0.4 then
			put("BoneScatter", c.pos + V3(rnd(-9, 9), 0, rnd(-9, 9)), nil, rnd(1.1, 1.6))
		end
	end

	---------------------------------------------------------------- 굴 안(시안 자리 7): 사는 짐승마다 다른 살림. 앞 = 입구 쪽
	local dens = {}
	for _, m in mouths do
		local c, f = m.den, -m.d
		local s = V3(-f.Z, 0, f.X)
		local ctr = c.pos
		local function at(fwd: number, sd: number): Vector3
			return ctr + f * fwd + s * sd
		end
		local kind = c.kind
		if kind == "mole" then -- 벽두더지: 벽마다 파 들어간 구멍
			put("MoleHole", at(-15, 0), toward(f), 1.05)
			put("MoleHole", at(-2, 16), toward(-s), 0.85)
			put("MoleHole", at(-1, -16), toward(s), 0.8)
			put("PebblesB", at(-6, 6), nil, 1.3)
			put("BoneScatter", at(3, -6), nil, 1.2)
		elseif kind == "wolf" then -- 칼날늑대: 털 깔린 잠자리와 씹은 뼈
			put("FurBed", at(-12, 7), nil, 1.25)
			put("FurBed", at(-13, -6), nil, 1.1)
			put("RibCage", at(-4, -13), toward(f + s), 0.85)
			put("BonePile", at(-3, 13), nil, 1.1)
			put("BoneScatter", at(2, 2), nil, 1.5)
		elseif kind == "bear" then -- 반달바위곰: 몸 비빈 바위와 큰 둥지
			put("TwigNest", at(-10, 0), nil, 1.5)
			put("RubRock", at(-9, 14), toward(f - s), 1)
			put("BonePile", at(-2, -14), nil, 1.2)
			put("BoulderB", at(-13, -13), nil, 0.9)
			put("BoneScatter", at(4, 4), nil, 1.3)
		elseif kind == "tiger" then -- 샤벨타이거
			put("StainSlab", at(-10, 0), nil, 1.25)
			put("RubRock", at(-12, 13), toward(f - s), 1.1)
			put("RibCage", at(-5, -13), toward(f + s), 1)
			put("BonePile", at(0, 14), nil, 1.2)
			put("BoneScatter", at(3, -2), nil, 1.6)
		else -- 웨어울프: 나뭇가지 둥지와 끌고 온 갑옷
			put("TwigNest", at(-11, 5), nil, 1.4)
			put("FurBed", at(-10, -9), nil, 1.2)
			put("RustArmor", at(-2, 14), toward(f - s), 1.1)
			put("BonePile", at(-1, -14), nil, 1.1)
			put("TeethRocks", at(-16, 0), toward(f), 0.7)
		end
		Props.gleam(ctr + V3(0, ROOM_H - 6, 0) - f * 4, stuff, if c.deep then Color3.fromRGB(150, 176, 214) else Color3.fromRGB(196, 186, 180), 36, 0.8) -- 굴 안쪽이 어렴풋이 보일 만큼만
		table.insert(dens, { pos = groundAt(ctr), deep = c.deep, kind = kind })
	end

	---------------------------------------------------------------- 출구 비석·배회 자리
	local exIn = V3(-1, 0, 0) -- 출구 칸으로 들어오는 쪽
	for _, nb in exitCell.links do
		exIn = (nb.pos - exitCell.pos).Unit
		break
	end
	local ex = groundAt(exitCell.pos - exIn * 8)
	local steles = { { part = Props.stele("SteleClaw", Props.face(ex, exIn), folder, 1, "E3") } }
	do
		local s = V3(-exIn.Z, 0, exIn.X)
		put("TeethRocks", exitCell.pos - exIn * 9 + s * 11, toward(exIn), 0.75)
		put("BlockHeap", exitCell.pos - exIn * 9 - s * 11, nil, 0.7)
		put("BoneScatter", exitCell.pos + s * 7, nil, 1.4)
	end
	local roams = {}
	for _, c in openCells do
		if dist[c.key] and dist[c.key] > 3 and rng:NextNumber() < R.roamChance then
			table.insert(roams, { pos = groundAt(c.pos), deep = c.deep })
		end
	end

	---------------------------------------------------------------- 몬스터 길찾기(미로 칸 BFS)
	local nav = {}
	local distCache = {}
	local function cellAt(p: Vector3)
		local i = math.clamp(math.floor((p.X - x0) / C), 0, cols - 1)
		local j = math.clamp(math.floor((p.Z - z0) / C), 0, rows - 1)
		return cells[key(i, j)]
	end
	local function distTo(goal)
		local d = distCache[goal.key]
		if d then
			return d
		end
		d = { [goal.key] = 0 }
		local q, h = { goal }, 1
		while h <= #q do
			local c = q[h]
			h += 1
			for k, nb in c.links do
				if d[k] == nil then
					d[k] = d[c.key] + 1
					table.insert(q, nb)
				end
			end
		end
		distCache[goal.key] = d
		return d
	end
	function nav.nextPoint(_self, fromPos: Vector3, toPos: Vector3): Vector3?
		local a, b = cellAt(fromPos), cellAt(toPos)
		if a == b then
			return toPos
		end
		local d = distTo(b)
		local here = d[a.key]
		if here == nil then
			return a.pos
		end
		-- 칸 가운데에서 벗어나 있으면 먼저 가운데로(좁은 길에서 벽에 끼지 않게)
		local off = V3(fromPos.X - a.pos.X, 0, fromPos.Z - a.pos.Z).Magnitude
		for k, nb in a.links do
			if d[k] ~= nil and d[k] < here then
				local toNb = V3(nb.pos.X - a.pos.X, 0, nb.pos.Z - a.pos.Z).Unit
				local fromA = V3(fromPos.X - a.pos.X, 0, fromPos.Z - a.pos.Z)
				local sideways = (fromA - toNb * fromA:Dot(toNb)).Magnitude
				local room = if a.den or nb.den then 5 else pw * 0.3 -- 굴 입구는 폭 15라 더 가운데로
				if off > 4 and sideways > room then
					return a.pos
				end
				return nb.pos
			end
		end
		return toPos
	end
	function nav.isSafe(_self, _pos: Vector3): boolean
		return false
	end

	folder.Parent = Workspace
	local g = groundAt(startCell.pos)
	-- 뚫린 칸 쪽을 본다(전에는 늘 동쪽이라 벽을 보고 서기도 했음 12-24)
	local go = V3(1, 0, 0)
	for _, nb in startCell.links do
		local d = V3(nb.pos.X - g.X, 0, nb.pos.Z - g.Z)
		if d.Magnitude > 1 then
			go = d.Unit
			break
		end
	end
	Props.gleam(exitCell.pos + exIn * 1 + V3(0, 18, 0), folder, Color3.fromRGB(140, 176, 220), 36, 0.9)
	return {
		dir = dir,
		folder = folder,
		arrival = g,
		start = CFrame.lookAt(g - go * 6 + V3(0, 3.5, 0), g + go * 10 + V3(0, 3.5, 0)),
		steles = steles,
		real = 1,
		dens = dens,
		roams = roams,
		pits = pits,
		nav = nav,
		deepX = deepX,
		groundAt = groundAt,
		rng = rng,
		exitDist = dist[exitCell.key],
		made = Props.made - made0,
	}
end

return CanyonGenerator
