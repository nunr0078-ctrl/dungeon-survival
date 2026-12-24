-- 3층 순례자의 길 생성기 (원작 근거·설계 구분은 Config/Floor3.luau 머리말, 시안 assets/floor3/3층_시안_*.jpg)
-- 한 장의 넓은 맵: 가운데 마녀의 숲과 첨탑(4층 포탈), 숲을 감싸 흐르는 강, 바깥 네 방향에 도착 필드, 그 사이에 오크 군락지·조각 사원·가시갈대 밭
-- 12-25 시안대로 새로 만듦: 땅 = Floor3Land, 소품 = Floor3Scene, 오두막 꽃밭(따로 떨어진 곳) = Floor3Garden
-- 돌려주는 land: folder, arrivals[dir] = {pos, start, face}, spots[field] = {Vector3}, portalPos, portalFace, hutSites, trees(Model),
--   altar = {part, statue(Parts), heroSpots, slots, face}, groundAt, rng
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Floor3 = require(ReplicatedStorage.Shared.Config.Floor3)
local Land = require(script.Parent.Floor3Land)
local Scene = require(script.Parent.Floor3Scene)
local Props = require(script.Parent.Floor2Props)

local Floor3Generator = {}
local V3 = Vector3.new

function Floor3Generator.generate(seed: number)
	local rng = Random.new(seed)
	local O = Floor3.ORIGIN
	local F = Floor3.FIELDS
	local made0 = Props.made
	local old = Workspace:FindFirstChild("Floor3")
	if old then
		old:Destroy()
	end
	Land.colors()
	local t0 = os.clock()
	local ground = Land.build(O, rng)
	task.wait() -- 지형을 채운 바로 그 순간에는 땅을 못 짚는다
	task.wait()
	local t1 = os.clock()

	local folder = Instance.new("Folder")
	folder.Name = "Floor3"
	folder.Parent = Workspace -- 소품이 수천 개라 한꺼번에 넣으면 멈칫함 → 처음부터 넣어 두고 채움
	local X = Scene.context(O, ground, rng, folder)
	for dir, a in Floor3.ARRIVALS do
		X.block(a.at, 24)
	end
	Scene.water(X)
	Scene.bridges(X)
	local tower = Scene.spire(X)
	local altar = Scene.camp(X)
	local court = Scene.temple(X)
	Scene.hill(X)

	---------------------------------------------------------------- 도착 지점
	local arrivals = {}
	for dir, a in Floor3.ARRIVALS do
		local g = X.ground(a.at)
		local face = V3(a.face.X, 0, a.face.Y)
		arrivals[dir] = {
			pos = g,
			face = face,
			-- 돌아가는 포탈이 화면을 가리지 않게 포탈 뒤에 서서 맵 안쪽을 본다
			start = CFrame.lookAt(g - face * 9 + V3(0, 3.5, 0), g + face * 20 + V3(0, 3.5, 0)),
		}
	end

	---------------------------------------------------------------- 몬스터 자리: 큰 소품을 놓은 뒤, 잔 소품을 흩기 전에 잡아 둔다
	local spots = {}
	local hillTop = O.Y + Land.HILL - 1.2
	for field, sp in Floor3.SPAWNS do
		local f = F[field]
		local list = {}
		local gap = if field == "ORC" then 30 elseif field == "TEMPLE" then 34 else 42
		local t = 0
		while #list < sp.spots and t < 2600 do
			t += 1
			local a, d = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber()) * f.r * 0.92
			local v = f.at + Vector2.new(math.cos(a), math.sin(a)) * d
			if ground.zone(v.X, v.Y) ~= field or not X.free(v, 7) or ground.edge(v.X, v.Y) < 4 then
				continue
			end
			local g = X.ground(v)
			local ok = Floor3.fieldAt(g) == field
			for _, arr in arrivals do
				if (Floor3.rel(arr.pos) - v).Magnitude < 80 then
					ok = false
				end
			end
			if field == "E" and g.Y < hillTop then -- 강철바위 언덕 무리는 고지대 위에만
				ok = false
			elseif field == "WITCH" and v.Magnitude < Floor3.WITCH.clearingR + 14 then
				ok = false
			end
			if ok then
				for _, s in list do
					if (Floor3.rel(s) - v).Magnitude < gap then
						ok = false
						break
					end
				end
			end
			if ok then
				table.insert(list, g)
				X.block(v, 8)
			end
		end
		spots[field] = list
	end

	local wood = Scene.forest(X)
	Scene.swamp(X)
	Scene.estuary(X)
	Scene.slope(X)
	Scene.reeds(X)
	Scene.wilds(X)

	local hutWorld = {}
	for _, h in wood.hutSites do
		table.insert(hutWorld, X.ground(h))
	end
	print(string.format("[Floor3] 땅 %.2f초 · 소품 %.2f초 · 부품 %d", t1 - t0, os.clock() - t1, Props.made - made0))
	return {
		folder = folder,
		arrivals = arrivals,
		spots = spots,
		court = court,
		portalPos = tower.portalPos,
		portalFace = tower.portalFace,
		spire = tower.spire,
		hutSites = hutWorld,
		trees = wood.trees,
		altar = altar,
		groundAt = X.groundAt,
		rng = rng,
	}
end

return Floor3Generator
