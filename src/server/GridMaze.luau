-- 격자 미로 도우미: 파기(깊이 우선 + 고리) · 벽 세우기 · 몬스터 길찾기(nav) — 4층 지혜의 미로·라르카즈의 미로가 같이 쓴다
--   칸 (c, r): c = 1..cols(서→동), r = 1..rows(북→남). 벽 h[c][r] = 칸 (c, r)의 북쪽 벽, v[c][r] = 서쪽 벽
local GridMaze = {}
GridMaze.__index = GridMaze

function GridMaze.new(cols: number, rows: number, cell: number, center: Vector3)
	local self = setmetatable({}, GridMaze)
	self.cols, self.rows, self.cell = cols, rows, cell
	self.y = center.Y
	self.x0 = center.X - cols * cell / 2
	self.z0 = center.Z - rows * cell / 2
	self.h, self.v = {}, {}
	for c = 1, cols + 1 do
		self.h[c], self.v[c] = {}, {}
		for r = 1, rows + 1 do
			self.h[c][r], self.v[c][r] = true, true
		end
	end
	self.distCache = {}
	self.skip = {} :: { [number]: boolean } -- 미로로 안 쓰는 칸(그 자리에 따로 지은 방이 있음)
	return self
end

-- 칸 w×h 덩어리를 미로에서 뺀다: 길을 안 파고, 안쪽 벽도 안 세움(둘레 벽만). 들고 나는 곳 · 안에서 다닐 수 있는 칸은 setOpen 으로 따로 연다
function GridMaze:block(c0: number, r0: number, w: number, h: number)
	for c = c0, c0 + w - 1 do
		for r = r0, r0 + h - 1 do
			self.skip[c * 100 + r] = true
		end
	end
end

function GridMaze:cellPos(c: number, r: number): Vector3
	return Vector3.new(self.x0 + (c - 0.5) * self.cell, self.y, self.z0 + (r - 0.5) * self.cell)
end

function GridMaze:cellAt(pos: Vector3): (number, number)
	local c = math.clamp(math.floor((pos.X - self.x0) / self.cell) + 1, 1, self.cols)
	local r = math.clamp(math.floor((pos.Z - self.z0) / self.cell) + 1, 1, self.rows)
	return c, r
end

-- 두 이웃 칸 사이가 트였는가
function GridMaze:open(c: number, r: number, dc: number, dr: number): boolean
	local nc, nr = c + dc, r + dr
	if nc < 1 or nc > self.cols or nr < 1 or nr > self.rows then
		return false
	end
	if dr == -1 then
		return not self.h[c][r]
	elseif dr == 1 then
		return not self.h[c][r + 1]
	elseif dc == -1 then
		return not self.v[c][r]
	else
		return not self.v[c + 1][r]
	end
end

function GridMaze:setOpen(c: number, r: number, dc: number, dr: number)
	if dr == -1 then
		self.h[c][r] = false
	elseif dr == 1 then
		self.h[c][r + 1] = false
	elseif dc == -1 then
		self.v[c][r] = false
	else
		self.v[c + 1][r] = false
	end
end

local DIRS = { { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } }
GridMaze.DIRS = DIRS

-- 깊이 우선으로 판다. loops = 칸 수 대비 더 뚫을 벽 비율(막다른 길을 줄여 고리를 만든다)
function GridMaze:carve(rng: Random, startC: number, startR: number, loops: number)
	local visited = {}
	for c = 1, self.cols do
		visited[c] = {}
		for r = 1, self.rows do
			visited[c][r] = self.skip[c * 100 + r]
		end
	end
	local stack = { { startC, startR } }
	visited[startC][startR] = true
	while #stack > 0 do
		local cur = stack[#stack]
		local c, r = cur[1], cur[2]
		local opts = {}
		for _, d in DIRS do
			local nc, nr = c + d[1], r + d[2]
			if nc >= 1 and nc <= self.cols and nr >= 1 and nr <= self.rows and not visited[nc][nr] then
				table.insert(opts, d)
			end
		end
		if #opts == 0 then
			table.remove(stack)
		else
			local d = opts[rng:NextInteger(1, #opts)]
			self:setOpen(c, r, d[1], d[2])
			visited[c + d[1]][r + d[2]] = true
			table.insert(stack, { c + d[1], r + d[2] })
		end
	end
	for _ = 1, math.floor(self.cols * self.rows * loops) do
		local c, r = rng:NextInteger(1, self.cols), rng:NextInteger(1, self.rows)
		local d = DIRS[rng:NextInteger(1, 4)]
		local nc, nr = c + d[1], r + d[2]
		if nc >= 1 and nc <= self.cols and nr >= 1 and nr <= self.rows and not self.skip[c * 100 + r] and not self.skip[nc * 100 + nr] then
			self:setOpen(c, r, d[1], d[2])
		end
	end
end

-- 칸 w×h 덩어리 안쪽 벽을 모두 터서 방으로
function GridMaze:openBlock(c0: number, r0: number, w: number, h: number)
	for c = c0, c0 + w - 1 do
		for r = r0, r0 + h - 1 do
			if c < c0 + w - 1 then
				self:setOpen(c, r, 1, 0)
			end
			if r < r0 + h - 1 then
				self:setOpen(c, r, 0, 1)
			end
		end
	end
end

-- 막다른 칸(트인 쪽이 하나)
function GridMaze:isDeadEnd(c: number, r: number): boolean
	local n = 0
	for _, d in DIRS do
		if self:open(c, r, d[1], d[2]) then
			n += 1
		end
	end
	return n == 1
end

-- 벽 세우기(끝을 0.02 들여 맞은 벽 속에 숨김: 겉면과 나란하면 그 자리만 무늬가 어긋남). makeWall(cf, size, key) 로 부품을 만들고 key("h:c:r"/"v:c:r") → 부품 표를 돌려준다
function GridMaze:build(wallH: number, thick: number, makeWall: (CFrame, Vector3, string) -> BasePart?)
	local parts = {}
	local y = self.y
	for c = 1, self.cols + 1 do
		for r = 1, self.rows + 1 do
			local x, z = self.x0 + (c - 1) * self.cell, self.z0 + (r - 1) * self.cell
			local here = self.skip[c * 100 + r]
			if c <= self.cols and self.h[c][r] and not (here and self.skip[c * 100 + r - 1]) then
				local key = string.format("h:%d:%d", c, r)
				parts[key] = makeWall(CFrame.new(x + self.cell / 2, y + wallH / 2, z), Vector3.new(self.cell + thick - 0.04, wallH, thick), key)
			end
			if r <= self.rows and self.v[c][r] and not (here and self.skip[(c - 1) * 100 + r]) then
				local key = string.format("v:%d:%d", c, r)
				parts[key] = makeWall(CFrame.new(x, y + wallH / 2, z + self.cell / 2), Vector3.new(thick, wallH, self.cell + thick - 0.04), key)
			end
		end
	end
	return parts
end

-- 한 줄로 이어진 벽을 긴 부품 하나로: 벽돌 무늬가 칸마다 끊기지 않고, 겹친 끝이 깜빡이지 않으며 부품도 준다. keep[key] = 따로 여닫는 벽이라 그대로 둘 것
function GridMaze:join(parts: { [string]: BasePart }, keep: { [string]: any }?)
	local function line(kind: string, fixed: number, n: number)
		local run: { string } = {}
		local function flush()
			if #run > 1 then
				local first, last = parts[run[1]], parts[run[#run]]
				local a, b = first.Position, last.Position
				local len = (b - a).Magnitude
				for k = 2, #run do
					parts[run[k]]:Destroy()
					parts[run[k]] = first
				end
				first.Size += if kind == "h" then Vector3.new(len, 0, 0) else Vector3.new(0, 0, len)
				first.CFrame = first.CFrame.Rotation + (a + b) / 2
			end
			run = {}
		end
		for i = 1, n do
			local key = if kind == "h" then string.format("h:%d:%d", i, fixed) else string.format("v:%d:%d", fixed, i)
			if parts[key] and not (keep and keep[key]) then
				table.insert(run, key)
			else
				flush()
			end
		end
		flush()
	end
	for r = 1, self.rows + 1 do
		line("h", r, self.cols)
	end
	for c = 1, self.cols + 1 do
		line("v", c, self.rows)
	end
end

-- 두 칸 사이 최단 경로(칸 목록)
function GridMaze:path(c1: number, r1: number, c2: number, r2: number): { { number } }
	local prev = {}
	local function k(c, r)
		return c * 1000 + r
	end
	prev[k(c1, r1)] = false
	local q, head = { { c1, r1 } }, 1
	while head <= #q do
		local cur = q[head]
		head += 1
		if cur[1] == c2 and cur[2] == r2 then
			break
		end
		for _, d in DIRS do
			local nc, nr = cur[1] + d[1], cur[2] + d[2]
			if prev[k(nc, nr)] == nil and self:open(cur[1], cur[2], d[1], d[2]) then
				prev[k(nc, nr)] = cur
				table.insert(q, { nc, nr })
			end
		end
	end
	local out = {}
	local node = { c2, r2 }
	while node do
		table.insert(out, 1, node)
		node = prev[k(node[1], node[2])]
	end
	return out
end

-- 몬스터 길찾기(MonsterService nav): 목표 칸까지 거리가 줄어드는 이웃 칸 가운데로
function GridMaze:nav()
	local maze = self
	local nav = {}
	local function distTo(gc: number, gr: number)
		local key = gc * 1000 + gr
		local d = maze.distCache[key]
		if d then
			return d
		end
		d = { [key] = 0 }
		local q, head = { { gc, gr } }, 1
		while head <= #q do
			local cur = q[head]
			head += 1
			local here = d[cur[1] * 1000 + cur[2]]
			for _, dd in DIRS do
				local nc, nr = cur[1] + dd[1], cur[2] + dd[2]
				local nk = nc * 1000 + nr
				if d[nk] == nil and maze:open(cur[1], cur[2], dd[1], dd[2]) then
					d[nk] = here + 1
					table.insert(q, { nc, nr })
				end
			end
		end
		maze.distCache[key] = d
		return d
	end
	function nav.nextPoint(_self, fromPos: Vector3, toPos: Vector3): Vector3?
		local ac, ar = maze:cellAt(fromPos)
		local bc, br = maze:cellAt(toPos)
		if ac == bc and ar == br then
			return toPos
		end
		local d = distTo(bc, br)
		local here = d[ac * 1000 + ar]
		local center = maze:cellPos(ac, ar)
		if here == nil then
			return center
		end
		for _, dd in DIRS do
			local nc, nr = ac + dd[1], ar + dd[2]
			local nd = d[nc * 1000 + nr]
			if nd ~= nil and nd < here and maze:open(ac, ar, dd[1], dd[2]) then
				local nb = maze:cellPos(nc, nr)
				-- 칸 가운데에서 옆으로 많이 벗어나 있으면 먼저 가운데로(모서리에 걸리지 않게)
				local toNb = Vector3.new(dd[1], 0, dd[2])
				local fromA = Vector3.new(fromPos.X - center.X, 0, fromPos.Z - center.Z)
				local sideways = (fromA - toNb * fromA:Dot(toNb)).Magnitude
				if sideways > maze.cell * 0.25 then
					return center
				end
				return Vector3.new(nb.X, fromPos.Y, nb.Z)
			end
		end
		return toPos
	end
	function nav.isSafe(_self, _pos: Vector3): boolean
		return false
	end
	return nav
end

return GridMaze
