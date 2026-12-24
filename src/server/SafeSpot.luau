-- 몸이 벽·땅·바위 속에 묻히지 않게(12-24 사용자 「캐릭터 파묻히는 버그는 없는지 확인」)
--   near(가고 싶은 자리, 무시할 것들, 보이는 곳) → 설 수 있는 가장 가까운 자리. 순간이동(그림자 습격·심연의 문)·시작 자리·파티 따라가기가 씀
--   start() → 0.4초마다 땅속에 갇히거나 맵 밑으로 빠진 사람을 찾아 가까운 빈자리로 꺼냄(어떤 까닭으로든 묻혔을 때의 마지막 안전망)
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local SafeSpot = {}
local V3 = Vector3.new
local STAND = 3.05 -- 발바닥에서 몸 가운데(HumanoidRootPart)까지
local SOLID = 0.55 -- 지형 칸이 이만큼 차 있으면 속으로 봄

-- 그 점의 지형이 얼마나 차 있나(0~1). 물은 뺌
local function filled(p: Vector3): number
	local t = Workspace.Terrain
	local c = t:WorldToCell(p)
	local lo = V3(c.X, c.Y, c.Z) * 4
	local mat, occ = t:ReadVoxels(Region3.new(lo, lo + V3(4, 4, 4)), 4)
	local m = mat[1][1][1]
	return if m == Enum.Material.Air or m == Enum.Material.Water then 0 else occ[1][1][1]
end

local probe: Part? = nil
local function bodyBox(): Part
	if not probe then
		local p = Instance.new("Part")
		p.Size, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = V3(1.8, 3.6, 1.4), true, false, false, false, 1
		probe = p
	end
	return probe :: Part
end

local function skipList(ignore: { Instance }?): { Instance }
	local out: { Instance } = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(out, p.Character)
		end
	end
	for _, i in ignore or {} do
		table.insert(out, i)
	end
	return out
end

-- 옮겨 갈 곳의 땅을 미리 보내 두기(기다리지 않음 — 붙잡아 두는 건 client/TravelCover)
function SafeSpot.stream(player: Player, pos: Vector3)
	task.spawn(function()
		pcall(player.RequestStreamAroundAsync, player, pos, 6)
	end)
end

-- 순간이동 기술이 갈 곳: 벽 속이면 그 앞 빈자리, 낭떠러지 위면 그대로(밑에 땅이 있을 때만), 아니면 제자리
function SafeSpot.blink(from: Vector3, dest: Vector3, ignore: { Instance }?, seen: Vector3?): Vector3
	local to = SafeSpot.near(dest, ignore, seen or from, 6)
	if to then
		return to
	end
	local rp = RaycastParams.new()
	rp.RespectCanCollide = true
	rp.FilterDescendantsInstances = skipList(ignore)
	if SafeSpot.clear(dest, ignore) and not Workspace:Raycast(seen or from, dest - (seen or from), rp) and Workspace:Raycast(dest, V3(0, -150, 0), rp) then
		return dest
	end
	return from
end

-- pos(몸 가운데)에 섰을 때 몸이 지형이나 딱딱한 물건 속인지
function SafeSpot.clear(pos: Vector3, ignore: { Instance }?): boolean
	if filled(pos) > SOLID or filled(pos + V3(0, 1.6, 0)) > SOLID then
		return false
	end
	local rp = RaycastParams.new()
	rp.RespectCanCollide = true
	rp.FilterDescendantsInstances = skipList(ignore)
	for i = 0, 7 do -- 옆으로 한 뼘
		local a = i / 8 * math.pi * 2
		if Workspace:Raycast(pos + V3(0, 0.4, 0), V3(math.cos(a), 0, math.sin(a)) * 1.3, rp) then
			return false
		end
	end
	local op = OverlapParams.new()
	op.RespectCanCollide = true
	op.FilterDescendantsInstances = rp.FilterDescendantsInstances
	op.MaxParts = 1
	local b = bodyBox()
	b.CFrame = CFrame.new(pos + V3(0, 0.7, 0))
	b.Parent = Workspace
	local hit = Workspace:GetPartsInPart(b, op)
	b.Parent = nil
	return #hit == 0
end

local RINGS = { 0, 2.5, 5, 8, 12, 17, 24 }
-- want 에서 가장 가까운, 설 수 있는 자리. seen 을 주면 거기서 벽 없이 이어진 곳만(벽 너머로 넘어가지 않게). 없으면 nil
function SafeSpot.near(want: Vector3, ignore: { Instance }?, seen: Vector3?, reach: number?): Vector3?
	local rp = RaycastParams.new()
	rp.RespectCanCollide = true
	rp.FilterDescendantsInstances = skipList(ignore)
	for _, r in RINGS do
		if r > (reach or 24) then
			break
		end
		local n = if r == 0 then 1 else math.floor(6 + r)
		for i = 1, n do
			local a = i / n * math.pi * 2
			local p = want + V3(math.cos(a), 0, math.sin(a)) * r
			for _, up in { 1.5, 6 } do
				if filled(p + V3(0, up, 0)) <= SOLID then
					local g = Workspace:Raycast(p + V3(0, up, 0), V3(0, -(up + 11), 0), rp)
					if g and g.Normal.Y > 0.5 then
						local at = g.Position + V3(0, STAND, 0)
						if SafeSpot.clear(at, ignore) and not (seen and Workspace:Raycast(seen, at - seen, rp)) then
							return at
						end
					end
					break
				end
			end
		end
	end
	return nil
end

-- 아래층으로 돌아갈 때 비석 앞에 설 자리(비석을 등지고). 포탈이 비석 앞 5에 서 있어서, 14쯤에 세우면 몸 뒤 12에 있는 카메라가 포탈 속에 들어가 화면이 온통 파래졌다(12-25) → 넉넉히 앞으로
function SafeSpot.front(stele: Vector3, facing: Vector3, y: number): Vector3
	local f = V3(facing.X, 0, facing.Z).Unit
	for _, d in { 23, 26, 20, 29, 17 } do
		local at = SafeSpot.near(V3(stele.X, y, stele.Z) + f * d, nil, nil, 2.5)
		if at then
			return at
		end
	end
	local want = V3(stele.X, y, stele.Z) + f * 14
	return SafeSpot.near(want) or want
end

-- 땅속에 갇힌 사람 · 맵 밑으로 빠진 사람 꺼내기
--   갇힘 = 몸 가운데와 머리가 다 지형 속(두 번 이어서 — 잠깐 겹치는 건 게임이 알아서 밀어냄)
--   빠짐 = 발밑 400 안에 딛을 땅이 없음(두 번 이어서). 땅 쪽은 SolidGround 가 애초에 막고, 여기는 만약을 위한 그물
local stuck: { [Player]: number } = {}
local lost: { [Player]: number } = {}
local lastGood: { [Player]: Vector3 } = {}
local function rescue(p: Player, ch: Model, root: BasePart, to: Vector3, why: string)
	print(string.format("[SafeSpot] %s %s (%d, %d, %d) → (%d, %d, %d)", p.Name, why, root.Position.X, root.Position.Y, root.Position.Z, to.X, to.Y, to.Z))
	local _, yaw = root.CFrame:ToOrientation()
	root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	ch:PivotTo(CFrame.new(to) * CFrame.Angles(0, yaw, 0))
end
local function watch(p: Player)
	local ch = p.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not ch or not root or not hum or hum.Health <= 0 or root.Anchored then
		stuck[p] = nil
		return
	end
	local at = root.Position
	local good = lastGood[p]
	if good and V3(good.X - at.X, 0, good.Z - at.Z).Magnitude > 90 then
		good = nil -- 다른 층으로 옮겨진 뒤
	end
	if filled(at) > 0.7 and filled(at + V3(0, 1.6, 0)) > 0.7 then
		stuck[p] = (stuck[p] or 0) + 1
		if stuck[p] >= 2 then
			stuck[p] = nil
			local to = (good and SafeSpot.near(good)) or SafeSpot.near(at) or SafeSpot.near(at + V3(0, 12, 0)) or lastGood[p]
			if to then
				rescue(p, ch, root, to, "땅속에서 꺼냄")
			end
		end
		return
	end
	stuck[p] = nil
	local rp = RaycastParams.new()
	rp.RespectCanCollide = true
	rp.FilterDescendantsInstances = skipList()
	local g = Workspace:Raycast(at, V3(0, -400, 0), rp) -- 보이지 않는 밑판(SolidGround)은 광선에 안 잡힘
	if g then
		lost[p] = nil
		if g.Distance < 8 and hum.FloorMaterial ~= Enum.Material.Air then
			lastGood[p] = at
		end
		return
	end
	if good and at.Y > good.Y - 6 then
		return
	end
	lost[p] = (lost[p] or 0) + 1
	if lost[p] >= 2 then
		lost[p] = nil
		local to = good and (SafeSpot.near(good) or good)
		for k = 0, 22 do -- 옮겨지자마자 빠졌으면 밑에서부터 훑어 올라가 가장 먼저 나오는 바닥(위에서 찾으면 동굴 지붕에 올려놓음)
			if to then
				break
			end
			to = SafeSpot.near(at + V3(0, k * 6, 0), nil, nil, 5)
		end
		to = to or lastGood[p] -- 맵 바깥이면 마지막에 서 있던 곳
		if to then
			rescue(p, ch, root, to, "맵 밑에서 꺼냄")
		end
	end
end
function SafeSpot.start()
	Players.PlayerRemoving:Connect(function(p)
		stuck[p], lost[p], lastGood[p] = nil, nil, nil
	end)
	task.spawn(function()
		while true do
			task.wait(0.4)
			for _, p in Players:GetPlayers() do
				local ok, err = pcall(watch, p)
				if not ok then
					warn("[SafeSpot]", err)
				end
			end
		end
	end)
end

return SafeSpot
