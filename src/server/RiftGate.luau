-- 균열 입구 하나 세우기(12-24 사용자 「3번 2번 같이해서」 = 찢어진 틈 + 깨진 유리). 서버는 자리만 잡고 모양은 client/RiftFx 가 그린다
--   make(땅 위 자리(LookVector = 앞), 높이의 절반, 부모, 균열 이름) → 보이지 않는 부품(여기에 ProximityPrompt 를 단다)
--   open(부품, 균열 이름) = 「금 세 번 → 깨짐 → 찢어짐」 연출과 함께 열림 · close(부품) = 유리가 빨려 들며 닫힘
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local RiftGate = {}
RiftGate.TAG = "VfxRift"
RiftGate.CLOSE = 1.6 -- 닫히는 데 걸리는 시간(이만큼 지난 뒤에 치운다)

function RiftGate.make(at: CFrame, half: number, parent: Instance, id: string?): Part
	local p = Instance.new("Part")
	p.Name = "RiftGate"
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(half * 0.6, half * 1.9, 1)
	p.CFrame = at * CFrame.new(0, half * 1.1, 0) -- 틈의 아래 끝이 땅에 살짝 박히게(tools/rift_tear.py: 끝 = 1.15)
	p:SetAttribute("H", half)
	p:SetAttribute("Rift", id)
	p.Parent = parent
	CollectionService:AddTag(p, RiftGate.TAG)
	return p
end

-- lead = 땅이 먼저 흔들리고 금이 가기까지(초). 그동안 각자 화면이 그림을 받아 둔다
function RiftGate.open(gate: BasePart, id: string, lead: number?)
	gate:SetAttribute("CloseAt", nil)
	gate:SetAttribute("OpenAt", Workspace:GetServerTimeNow() + (lead or 1))
	gate:SetAttribute("Rift", id)
end

function RiftGate.close(gate: BasePart)
	if gate:GetAttribute("Rift") and not gate:GetAttribute("CloseAt") then
		gate:SetAttribute("CloseAt", Workspace:GetServerTimeNow())
	end
end

return RiftGate
