-- 영혼수·정령 모형을 ReplicatedStorage.CompanionModels 에 정리한다(스튜디오 Edit 에서 한 번 실행). tools/companions_rig.py 가 만든 FBX 넷을 올려 ServerStorage 에 ds_comp_<이름> 으로 넣은 뒤
--   12-25: 늑대 134108086711692 · 곰 71842828485094 · 매 92978863662018 · 정령 99670849053983
-- 모형 하나 = Root(안 보이는 부품, 뼈가 다 여기 달림) + Body(안 비치는 몸) + Smoke(연기로 풀리는 갈기·꼬리·날개 끝, 그림의 투명을 쓰려면 Transparency 0.02 이상)
local SS, RS = game:GetService("ServerStorage"), game:GetService("ReplicatedStorage")
local old = RS:FindFirstChild("CompanionModels")
if old then
	old:Destroy()
end
local out = Instance.new("Folder")
out.Name = "CompanionModels"
local log = {}
for _, name in { "Wolf", "Bear", "Hawk", "Spirit" } do
	local src = SS:FindFirstChild("ds_comp_" .. name)
	if not src then
		table.insert(log, name .. " 없음")
		continue
	end
	local m = src:Clone()
	m.Name = name
	for _, d in m:GetDescendants() do
		if d:IsA("PackageLink") or d:IsA("AnimationController") or d.Name == "InitialPoses" then
			d:Destroy()
		end
	end
	local root = m:FindFirstChild("RootPart") :: BasePart
	root.Name = "Root"
	m.PrimaryPart = root
	m:ScaleTo(0.01) -- 블렌더 FBX 의 뼈대는 센티미터로 들어옴
	local bones = 0
	for _, d in m:GetDescendants() do
		if d:IsA("Bone") then
			bones += 1
		elseif d:IsA("BasePart") then
			d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow, d.Massless = false, false, false, false, d ~= root
			d.Anchored = d == root
			d.Material = Enum.Material.SmoothPlastic
			d.Color = Color3.new(1, 1, 1)
			if d:IsA("MeshPart") then
				d.Name = string.match(d.Name, "__(.+)$") or d.Name
				d.Transparency = if d.Name == "Smoke" then 0.02 else 0
				d.RenderFidelity = Enum.RenderFidelity.Precise
			end
		end
	end
	root.Transparency = 1
	m:PivotTo(CFrame.new(0, 0, 0))
	m.Parent = out
	table.insert(log, string.format("%s 뼈 %d · Body %s · Smoke %s · 배율 %.3f", name, bones, tostring(m.Body.Size), tostring(m.Smoke.Size), m:GetScale()))
end
out.Parent = RS
return table.concat(log, "\n")
