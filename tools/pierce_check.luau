-- 소품이 벽을 뚫고 반대쪽으로 나왔는지 찾기(12-25, 도끼 추가 벽을 뚫던 일 뒤로 층마다 한 번). 플레이 중 Client 에서 실행, ROOT 만 그 층 폴더로
--   벽 = 그림 바른(MaterialVariant) 세로 네모 · 소품 = 보이는 MeshPart. 소품 상자의 꼭짓점이 벽 두께의 양쪽에 다 있으면 뚫은 것
--   문틀처럼 일부러 벽에 끼운 것도 나오니 이름을 보고 가림. 흔들리는 것은 가장 크게 흔들린 자리까지 따로 계산(tools/floor4_props.py AxeSlot 주석)
local ROOT = workspace.Floor4
local walls, props, seen = {}, {}, {}
for _, d in ROOT:GetDescendants() do
	if d:IsA("Part") and d.MaterialVariant ~= "" and d.Size.Y > 12 and math.min(d.Size.X, d.Size.Z) < 6 and d.Shape == Enum.PartType.Block then
		table.insert(walls, d)
	elseif d:IsA("MeshPart") and d.Transparency < 1 then
		table.insert(props, d)
	end
end
for _, p in props do
	local s = p.Size / 2
	for _, w in walls do
		if (w.Position - p.Position).Magnitude > w.Size.Magnitude / 2 + s.Magnitude then
			continue
		end
		local thinX = w.Size.X < w.Size.Z
		local lo, hi, lo2, hi2, ly, hy = 1e9, -1e9, 1e9, -1e9, 1e9, -1e9
		for i = 0, 7 do
			local c = Vector3.new(if i % 2 == 0 then -s.X else s.X, if i // 2 % 2 == 0 then -s.Y else s.Y, if i // 4 == 0 then -s.Z else s.Z)
			local q = w.CFrame:PointToObjectSpace(p.CFrame:PointToWorldSpace(c))
			local t, l = if thinX then q.X else q.Z, if thinX then q.Z else q.X
			lo, hi, lo2, hi2, ly, hy = math.min(lo, t), math.max(hi, t), math.min(lo2, l), math.max(hi2, l), math.min(ly, q.Y), math.max(hy, q.Y)
		end
		local half, len, up = (if thinX then w.Size.X else w.Size.Z) / 2, (if thinX then w.Size.Z else w.Size.X) / 2, w.Size.Y / 2
		if lo < -half - 0.15 and hi > half + 0.15 and hi2 > -len + 0.5 and lo2 < len - 0.5 and hy > -up + 0.5 and ly < up - 0.5 then
			seen[p.Name] = string.format("%s @%s  벽 두께 ±%.1f 인데 %.1f ~ %.1f", p.Name, tostring(p.Position // 1), half, lo, hi)
		end
	end
end
local out = {}
for _, v in seen do
	table.insert(out, v)
end
return string.format("벽 %d · 소품 %d · 뚫은 것 %d\n%s", #walls, #props, #out, table.concat(out, "\n"))
