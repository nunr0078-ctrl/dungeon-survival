-- 층에 구멍이 있는지: 걸어서(뛰어넘기 포함) 갈 수 있는 칸을 모두 따라가며 발밑에 땅이 없는 칸을 찾는다. 플레이 중 Server 에서 실행
--   쓰는 법: 이 파일을 통째로 실행 → return _G.tour({"/f7","/f7 ICE", ...}, 4). 「구멍 0」 이어야 함. 낭떠러지는 30 넘게 떨어지는 곳(밑에 땅 있음)
--   층을 새로 만들거나 고치면 꼭 돌릴 것(12-24: 7층 대륙 끝·빙하의 눈 길·6층 섬 둘레가 이렇게 드러남)
local p = game.Players:GetPlayers()[1]
local D = game.ServerStorage.DevCommand
local T = workspace.Terrain
for _, d in workspace:GetDescendants() do -- 광선에 안 잡히는 막이도 막은 것으로 치기(플레이가 끝나면 원래대로)
	if d:IsA("BasePart") and d.CanCollide and not d.CanQuery and d.Name ~= "SolidGround" then
		d.CanQuery = true
	end
end
workspace.DescendantAdded:Connect(function(d)
	if d:IsA("BasePart") and d.Name == "SafeWall" then
		task.defer(function()
			d.CanQuery = true
		end)
	end
end)
local function occ(q)
	local c = T:WorldToCell(q)
	local lo = Vector3.new(c.X, c.Y, c.Z) * 4
	local m, o = T:ReadVoxels(Region3.new(lo, lo + Vector3.new(4, 4, 4)), 4)
	local x = m[1][1][1]
	return if x ~= Enum.Material.Air and x ~= Enum.Material.Water then o[1][1][1] else 0
end
local rp = RaycastParams.new()
rp.RespectCanCollide = true
_G.flood2 = function(start, step, maxn)
	local mon = { p.Character }
	for _, n in { "Monsters", "CombatFX", "VfxFX" } do
		table.insert(mon, workspace:FindFirstChild(n))
	end
	rp.FilterDescendantsInstances = mon
	local g0 = workspace:Raycast(start + Vector3.new(0, 2, 0), Vector3.new(0, -30, 0), rp)
	if not g0 then
		return "시작 바닥 없음"
	end
	local seen, q, idx = { ["0,0"] = true }, { g0.Position }, { { 0, 0 } }
	local holes, falls, n, head = {}, {}, 0, 1
	local lo, hi = g0.Position, g0.Position
	while head <= #q and n < maxn do
		local c, id = q[head], idx[head]
		head += 1
		n += 1
		lo, hi = lo:Min(c), hi:Max(c)
		for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local key = (id[1] + d[1]) .. "," .. (id[2] + d[2])
			if not seen[key] then
				local mv, ok = Vector3.new(d[1] * step, 0, d[2] * step), nil
				for _, up in { 4.2, 9 } do -- 걷기, 뛰기
					if not ok and (up < 5 or not workspace:Raycast(c + Vector3.new(0, 3, 0), Vector3.new(0, up - 1.5, 0), rp)) then
						local from = c + Vector3.new(0, up, 0)
						if not workspace:Spherecast(from, 1.1, mv, rp) and occ(from + mv) < 0.5 and not workspace:Raycast(from, mv, rp) then
							ok = from + mv
						end
					end
				end
				if ok then
					seen[key] = true
					local g = workspace:Raycast(ok, Vector3.new(0, -200, 0), rp)
					if not g then
						table.insert(holes, string.format("%d,%.0f,%d", ok.X, ok.Y, ok.Z))
					else
						if ok.Y - g.Position.Y > 30 then
							table.insert(falls, string.format("%d,%d→%d", ok.X, ok.Z, g.Position.Y))
						end
						table.insert(q, g.Position)
						table.insert(idx, { id[1] + d[1], id[2] + d[2] })
					end
				end
			end
		end
		if n % 1500 == 0 then
			task.wait()
		end
	end
	return string.format("칸 %d%s 구멍 %d 낭떠러지 %d 높이 %.0f~%.0f x%d~%d z%d~%d %s", n, if n >= maxn then "+" else "", #holes, #falls, lo.Y, hi.Y, lo.X - start.X, hi.X - start.X, lo.Z - start.Z, hi.Z - start.Z, table.concat(holes, " / ", 1, math.min(6, #holes)))
end
_G.tour = function(list, wait0)
	local out = {}
	for _, c in list do
		D:Fire(p, c)
		task.wait(wait0 or 4)
		local ch = p.Character
		local r = ch and ch:FindFirstChild("HumanoidRootPart")
		table.insert(out, if r then string.format("%s (%d,%d,%d) %s", c, r.Position.X, r.Position.Y, r.Position.Z, _G.flood2(r.Position, 5, 120000)) else c .. " 캐릭터 없음")
	end
	return table.concat(out, "\n")
end
