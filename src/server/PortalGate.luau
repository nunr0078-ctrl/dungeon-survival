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
	rp.FilterDescendantsInstances = skip
	local hit = Workspace:Raycast(near + Vector3.new(0, 4, 0), Vector3.new(0, -30, 0), rp)
	local at = (if hit then hit.Position else near) + Vector3.new(0, radius * 1.03, 0)
	local d = Vector3.new(toward.X - near.X, 0, toward.Z - near.Z)
	if d.Magnitude < 0.05 then
		d = Vector3.new(0, 0, -1)
	end
	return PortalGate.make(name, CFrame.lookAt(at, at + d), radius, parent, opening, from)
end

return PortalGate
