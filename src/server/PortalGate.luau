-- 포탈 하나 세우기(12-24 사용자 「밝은 공 말고 포탈로, 파란 에너지가 도는 포탈」). 서버는 자리만 잡고 모양은 client/PortalFx 가 그린다
--   make(이름, 가운데 CFrame(LookVector = 앞), 반지름, 부모, opening) → 보이지 않는 부품(여기에 ProximityPrompt 를 단다)
--   opening = true 면 「점 → 고리가 벌어짐 → 안이 켜짐」 연출부터. from = 기운이 흘러나오는 곳(비석 가운데)
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local PortalGate = {}
PortalGate.TAG = "VfxPortal"

function PortalGate.make(name: string, cf: CFrame, radius: number, parent: Instance, opening: boolean?, from: Vector3?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(radius * 1.6, radius * 1.6, 1)
	p.CFrame = cf
	p:SetAttribute("R", radius)
	if opening then
		p:SetAttribute("OpenAt", Workspace:GetServerTimeNow())
	end
	if from then
		p:SetAttribute("From", from)
	end
	p.Parent = parent
	CollectionService:AddTag(p, PortalGate.TAG)
	return p
end

-- 땅 위에 세우기: near 아래의 땅을 찾아 아래 끝이 살짝 닿게. toward = 바라볼 곳(높이는 무시)
function PortalGate.stand(name: string, near: Vector3, toward: Vector3, radius: number, parent: Instance, opening: boolean?, from: Vector3?): Part
	local rp = RaycastParams.new()
	rp.RespectCanCollide = true
	local skip = {}
	for _, p in Players:GetPlayers() do
		table.insert(skip, p.Character)
	end
	table.insert(skip, Workspace:FindFirstChild("SolidGround")) -- 층 밑판은 땅이 아님(지형보다 먼저 걸려 포탈이 땅속에 서던 것 12-24)
	rp.FilterDescendantsInstances = skip
	local hit = Workspace:Raycast(near + Vector3.new(0, 4, 0), Vector3.new(0, -30, 0), rp)
	local at = (if hit then hit.Position else near) + Vector3.new(0, radius * 1.03, 0)
	local d = Vector3.new(toward.X - near.X, 0, toward.Z - near.Z)
	if d.Magnitude < 0.05 then
		d = Vector3.new(0, 0, -1)
	end
	return PortalGate.make(name, CFrame.lookAt(at, at + d), radius, parent, opening, from)
end

-- 도착 자리의 귀환 포탈: 가는 길 정면이 아니라 앞쪽 옆에(정면이면 포탈이 화면을 다 가림 12-24). 벽이 있는 쪽을 먼저, 없으면 오른쪽
function PortalGate.aside(name: string, arrival: Vector3, start: CFrame, radius: number, parent: Instance): Part
	local rp = RaycastParams.new()
	rp.RespectCanCollide = true
	local best, bestD = 1, math.huge
	for _, s in { 1, -1 } do
		local hit = Workspace:Raycast(arrival + Vector3.new(0, radius, 0), start.RightVector * s * 16, rp)
		local d = if hit then hit.Distance else 16
		if d >= radius * 2 and d < bestD then
			best, bestD = s, d
		end
	end
	local off = math.min(if bestD == math.huge then 0 else bestD - radius * 0.95 - 0.3, radius * 2)
	return PortalGate.stand(name, arrival + start.RightVector * best * off + start.LookVector * 1.5, start.Position, radius, parent)
end

-- 바닥 높이를 아는 자리에 세우기(지형 폴더가 아직 Workspace 에 없을 때 — 땅을 못 찾으니)
function PortalGate.at(name: string, floor: Vector3, toward: Vector3, radius: number, parent: Instance, opening: boolean?, from: Vector3?): Part
	local d = Vector3.new(toward.X - floor.X, 0, toward.Z - floor.Z)
	if d.Magnitude < 0.05 then
		d = Vector3.new(0, 0, -1)
	end
	local c = floor + Vector3.new(0, radius * 1.03, 0)
	return PortalGate.make(name, CFrame.lookAt(c, c + d), radius, parent, opening, from)
end

-- 비석 키우기: 앞에 포탈이 서도 뒤로 비석이 보이게(발밑은 그대로)
function PortalGate.grow(slab: BasePart, k: number)
	local up = slab.Size.Y * (k - 1) / 2
	slab.Size *= k
	slab.CFrame *= CFrame.new(0, up, 0)
	for _, g in slab:GetChildren() do
		if g:IsA("SurfaceGui") then
			g.PixelsPerStud /= k
		end
	end
end
-- 4층부터의 네모 석판(예전엔 빛나는 네모 무늬만): 사람이 오는 쪽(toward)으로 돌리고 키운 뒤 before 로 앞에 포탈
function PortalGate.slab(slab: BasePart, toward: Vector3)
	local at = slab.Position
	slab.CFrame = CFrame.lookAt(at, Vector3.new(toward.X, at.Y, toward.Z))
	PortalGate.grow(slab, 1.5)
end
function PortalGate.before(slab: BasePart, opening: boolean?): Part
	local look = slab.CFrame.LookVector
	local floor = slab.Position - Vector3.new(0, slab.Size.Y / 2, 0) + look * 5
	if slab:IsDescendantOf(Workspace) then -- 울퉁불퉁한 땅이면 땅에 맞춤
		return PortalGate.stand("PortalGate", floor, floor + look, 4.4, slab.Parent :: Instance, opening, slab.Position)
	end
	return PortalGate.at("PortalGate", floor, floor + look, 4.4, slab.Parent :: Instance, opening, slab.Position)
end

return PortalGate
