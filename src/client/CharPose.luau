-- 창 안에 세우는 내 캐릭터의 자세를 늘 똑같이(12-23 피드백 3차 사용자 「장비창에서 계속 일관된 자세로 뜨게」)
--   전에는 창을 여는 순간의 모습을 그대로 복제해서, 뛰다가 열면 뛰는 자세 · 칼을 휘두르다 열면 휘두르는 자세로 섰다
--   복제본의 관절을 모두 풀어 똑바로 세우고(움직임 = 0), 팔만 살짝 벌려 둔다. 갑옷·무기·머리 장식은 붙어 있던 부위를 그대로 따라간다
local CharPose = {}

-- 부위마다 살짝 돌리는 각도(도). 팔을 몸에서 조금 떼고 팔꿈치를 살짝 굽힌다
local ARM_OUT, ELBOW = 7, 10
local POSE = {
	LeftUpperArm = CFrame.Angles(math.rad(2), 0, math.rad(-ARM_OUT)),
	RightUpperArm = CFrame.Angles(math.rad(2), 0, math.rad(ARM_OUT)),
	LeftLowerArm = CFrame.Angles(math.rad(ELBOW), 0, 0),
	RightLowerArm = CFrame.Angles(math.rad(ELBOW), 0, 0),
}
CharPose.BODY = {
	Head = true, UpperTorso = true, LowerTorso = true, LeftUpperArm = true, LeftLowerArm = true, LeftHand = true, RightUpperArm = true, RightLowerArm = true, RightHand = true,
	LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true, RightUpperLeg = true, RightLowerLeg = true, RightFoot = true, HumanoidRootPart = true,
}

type Edge = { to: BasePart, rest: CFrame? }

-- model(복제본, 부품은 이미 고정)을 at 자리에 똑바로 세운다
function CharPose.rest(model: Model)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local old: { [BasePart]: CFrame } = {}
	local edges: { [BasePart]: { Edge } } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			old[d] = d.CFrame
		end
	end
	local function link(a: Instance?, b: Instance?, rest: CFrame?) -- rest: a 에서 본 b 의 기본 자리(없으면 지금 붙은 그대로)
		if a and b and a:IsA("BasePart") and b:IsA("BasePart") and old[a] and old[b] then
			edges[a] = edges[a] or {}
			edges[b] = edges[b] or {}
			table.insert(edges[a], { to = b, rest = rest })
			table.insert(edges[b], { to = a, rest = rest and rest:Inverse() })
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			link(d.Part0, d.Part1, d.C0 * d.C1:Inverse())
		elseif d:IsA("AnimationConstraint") then
			local a, b = d.Attachment0, d.Attachment1
			if a and b then
				link(a.Parent, b.Parent, a.CFrame * b.CFrame:Inverse())
			end
		elseif d:IsA("RigidConstraint") then
			local a, b = d.Attachment0, d.Attachment1
			if a and b then
				link(a.Parent, b.Parent, a.CFrame * b.CFrame:Inverse())
			end
		elseif d:IsA("JointInstance") or d:IsA("WeldConstraint") then
			link(d.Part0, d.Part1, nil)
		end
	end
	local at = CFrame.new(root.Position)
	local done = { [root] = at }
	root.CFrame = at
	local queue = { root }
	while #queue > 0 do
		local p = table.remove(queue, 1) :: BasePart
		for _, e in edges[p] or {} do
			if not done[e.to] then
				local cf = done[p] * (e.rest or (old[p]:Inverse() * old[e.to]))
				local bend = if CharPose.BODY[e.to.Name] and e.to.Parent == model then POSE[e.to.Name] else nil
				if bend then -- 관절 자리를 축으로 돌린다
					local pivot = e.to:FindFirstChild(if string.find(e.to.Name, "Upper") then string.gsub(e.to.Name, "UpperArm", "") .. "ShoulderRigAttachment" else string.gsub(e.to.Name, "LowerArm", "") .. "ElbowRigAttachment")
					local off = if pivot and pivot:IsA("Attachment") then CFrame.new(pivot.Position) else CFrame.new(0, e.to.Size.Y / 2, 0)
					cf = cf * off * bend * off:Inverse()
				end
				e.to.CFrame = cf
				done[e.to] = cf
				table.insert(queue, e.to)
			end
		end
	end
	-- 어디에도 안 이어진 것(있다면)은 몸과 함께
	for p, cf in old do
		if not done[p] then
			p.CFrame = at * (old[root]:Inverse() * cf)
		end
	end
end

-- 몸만 잰 상자(무기 길이와 상관없이 늘 같은 크기로 보이게): 가운데, 높이
function CharPose.bodyBox(model: Model): (Vector3, number)
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") and CharPose.BODY[d.Name] and d.Name ~= "HumanoidRootPart" then
			local h = d.Size / 2
			lo, hi = lo:Min(d.Position - h), hi:Max(d.Position + h)
		end
	end
	return (lo + hi) / 2, hi.Y - lo.Y
end

return CharPose
