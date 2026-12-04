-- 마을 NPC 일하는 장면 (12-05, 더 포지 방식) — Studio 명령줄/MCP 로 한 번 실행.
-- Plaza.NpcScenes.<NPC id> 안에 소품(DS_Props 축소본) + Spot(서 있을 자리) + 은은한 불빛을 만든다.
-- TownNpcService 는 Spot 이 있으면 NPC 를 그 자리에(Spot 이 보는 방향 = 큰길 쪽) 세운다.
-- 로컬 좌표: a = 큰길 쪽(+)/건물 쪽(-), b = 옆(z 방향, 동쪽 건물은 -z 가 오른쪽), 크기 배율 s.
local P = game:GetService("ServerStorage").DS_Props
local plaza = workspace.Plaza

local SCENES = {
	Merchant = { x = 20, z = -162, items = { -- 잡화상 하르만: 노점 계산대 뒤
		{ "counter", 2.6, 0, 0.6 }, { "scale2", 0.8, 5.2, 0.42 }, { "goldbags", 3.2, -5.2, 0.5 },
		{ "crates", -2.8, -3.5, 0.55 }, { "sacks", -2.6, 3.8, 0.6 }, { "lamp", 1.2, -7.2, 0.55 },
	} },
	Smith = { x = -20, z = -294, items = { -- 대장장이 볼그림: 모루 앞, 뒤에 화로
		{ "anvil", 2.2, 1.6, 0.75 }, { "forge", -4.8, -0.5, 0.55 }, { "quenchtub", 0.6, 4.6, 0.6 },
		{ "firewood", -1.2, -5.6, 0.5 }, { "brazier", 2.6, -4, 0.45 },
	} },
	Priest = { x = -19, z = -92, items = { -- 사제 아델린: 여신상 곁 제단 뒤
		{ "altar", 2.3, 0, 0.42 }, { "candles", 2.2, 3.4, 0.55 }, { "candles", 2.2, -3.4, 0.55 }
	} },
	Broker = { x = -20, z = -228, items = { -- 거래 중개인 페릭스: 사무 책상 뒤, 금고·저울
		{ "clerkdesk", 2.5, 0, 0.6 }, { "strongboxes", -2.4, 3.6, 0.6 }, { "goldbags", 1.6, -4.8, 0.5 },
		{ "scale2", 2.4, 5.4, 0.38 }, { "lamp", 0, -7, 0.5 }, { "chest", -2.4, -3.4, 0.6 },
	} },
	BountyClerk = { x = 19, z = -225, items = { -- 현상금 관리인 카일: 게시판 옆 탁자, 몬스터 머리 전리품
		{ "table", 2.3, 0, 0.6 }, { "monsterhead", 2.3, -1.7, 0.3, 0, 2.4 }, { "weaponrack2", -2.6, 4.8, 0.5 },
		{ "lamp", 1, -4.2, 0.5 },
	} },
	Librarian = { x = -20, z = -162, items = { -- 사서 오르벨: 독서대 책상 뒤, 책장
		{ "readingtable", 2.3, 0, 0.6 }, { "bookshelf", -3, 0, 0.6 }, { "scrollrack", -2.2, 5.6, 0.5, -90 },
		{ "candles", 2.3, -2, 0.32, 0, 3.66 }, { "lamp", 0.5, 7.5, 0.5 },
	} },
	HallKeeper = { x = 21, z = -294, items = { -- 전당지기 가렛: 사자상 사이, 의자·전리품·화로
		{ "chair", -0.6, 2.8, 0.6, -60 }, { "pedestal", 1.2, -4, 0.55 }, { "trophies", -3.4, 0, 0.6 },
		{ "brazier", 2.8, 4.6, 0.45 }, { "banner", -3.2, -4.6, 0.4 }, { "banner", -3.2, 4.6, 0.4 },
	} },
}

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
local function groundY(x: number, z: number, ignore: { Instance }): number
	rp.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(Vector3.new(x, 9, z), Vector3.new(0, -20, 0), rp) -- 지붕 아래에서 쏴서 지붕 위에 올라가지 않게
	return hit and hit.Position.Y or 0.55
end

local root = plaza:FindFirstChild("NpcScenes")
if root then
	root:Destroy()
end
root = Instance.new("Folder")
root.Name = "NpcScenes"
local ignore = { root, plaza:FindFirstChild("Props"), workspace:FindFirstChild("NpcStage"), workspace:FindFirstChild("PlayBounds") }

for id, sc in SCENES do
	local side = if sc.x > 0 then 1 else -1
	local fwd = Vector3.new(-side, 0, 0) -- 큰길 쪽
	local right = Vector3.new(0, 0, side) -- 큰길을 볼 때 오른쪽
	local m = Instance.new("Model")
	m.Name = id
	local gy = groundY(sc.x, sc.z, ignore)
	local spot = Instance.new("Part")
	spot.Name = "Spot"
	spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch = true, false, false, false
	spot.Transparency = 1
	spot.Size = Vector3.new(1, 0.2, 1)
	local sp = Vector3.new(sc.x, gy, sc.z)
	spot.CFrame = CFrame.lookAt(sp, sp + fwd)
	spot.Parent = m
	for _, it in sc.items do
		local name, a, b, s, yaw, lift = it[1], it[2], it[3], it[4], it[5] or 0, it[6]
		local src = P:FindFirstChild(name)
		if not src then
			warn("소품 없음", name)
			continue
		end
		local part = src:Clone() :: MeshPart
		part.Anchored = true
		part.Size = part.Size * s
		local base = sp + fwd * a + right * b
		local y = if lift then gy + lift else groundY(base.X, base.Z, ignore)
		local look = CFrame.lookAt(Vector3.zero, fwd) * CFrame.Angles(0, math.rad(yaw), 0) -- 소품 앞면(LookVector)이 큰길 쪽을 보게
		part.CFrame = CFrame.new(base.X, y + part.Size.Y / 2, base.Z) * look.Rotation
		part.CastShadow = true
		part.Parent = m
	end
	-- 얼굴이 보이게 은은한 불빛(어두운 해 질 녘이라)
	local glow = Instance.new("Part")
	glow.Name = "NpcGlow"
	glow.Anchored, glow.CanCollide, glow.CanQuery, glow.CanTouch = true, false, false, false
	glow.Transparency = 1
	glow.Size = Vector3.new(0.2, 0.2, 0.2)
	glow.Position = sp + fwd * 3 + Vector3.new(0, 7, 0)
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 196, 140)
	l.Brightness = 0.9
	l.Range = 13
	l.Shadows = false
	l.Parent = glow
	glow.Parent = m
	m.Parent = root
end
root.Parent = plaza
return "ok"
