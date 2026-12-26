-- 화면에서 「제 그림이 있는 표면」이 얼마나 되는지 재기(12-26, 곳마다 같은 잣대로 견주려고 만듦). 플레이 중 Client 에서 실행, 먼저 tools/dev_view.luau 를 부를 것
--   return _G.scan("1층 기념비", Vector3.new(3000, 1, 34), Vector3.new(3000, 1, -3))      서는 자리, 보는 자리[, 뒤로, 위로, 화각, 올려다보기]
--   화면에 64 × 28 줄기를 쏘아 닿은 것을 셈: 제 그림(TextureID · SurfaceAppearance · MaterialVariant · 덮어쓴 지형) / 로블록스 기본 재질(벽 · 땅 · 소품) / 민무늬 / 하늘
--   소품은 광선에 안 잡히는 것이 많아 둘레 330 안의 것만 이 플레이 동안 CanQuery 를 켬. 층 옮기기는 Server 에서 DevCommand(/arena · /f2 N · /f3 WITCH · /f4 · /f5 …)
--   12-26 잰 값: 마을 100 · 1층 0 · 2층 33 / 5 / 1 / 2 · 3층 96 / 80 / 75 / 85 / 61 / 36 · 4층 100 · 5층 100 (%)
local MS = game:GetService("MaterialService")
local function look()
	local cam = workspace.CurrentCamera
	local here = cam.CFrame.Position
	for _, x in workspace:GetDescendants() do
		if x:IsA("BasePart") and not x.CanQuery and x.Transparency < 0.5 and (x.Position - here).Magnitude < 330 then
			x.CanQuery = true
		end
	end
	local rp = RaycastParams.new()
	rp.FilterDescendantsInstances = { game.Players.LocalPlayer.Character }
	rp.IgnoreWater = false
	local W, H = cam.ViewportSize.X, cam.ViewportSize.Y
	local c = { n = 0, own = 0, wall = 0, ground = 0, prop = 0, plain = 0, sky = 0 }
	local kinds = {}
	local function has(material: Enum.Material, variant: string): boolean
		local v = if variant ~= "" then variant else MS:GetBaseMaterialOverride(material)
		return v ~= "" and v ~= material.Name
	end
	for i = 0, 63 do
		for j = 0, 27 do
			local r = cam:ViewportPointToRay((i + 0.5) / 64 * W, (j + 0.5) / 28 * H)
			local o, hit = r.Origin, nil
			for _ = 1, 6 do -- 안 보이는 막이는 지나감
				hit = workspace:Raycast(o, r.Direction * 600, rp)
				if hit and hit.Instance ~= workspace.Terrain and hit.Instance.Transparency > 0.85 then
					o, hit = hit.Position + r.Direction * 0.15, nil
				else
					break
				end
			end
			if not hit then
				c.sky += 1
				continue
			end
			c.n += 1
			local x = hit.Instance
			if x == workspace.Terrain then
				local k = if has(hit.Material, "") then "own" elseif hit.Normal.Y > 0.6 then "ground" else "wall"
				c[k] += 1
			elseif x:IsA("MeshPart") then
				local s = x:FindFirstChildOfClass("SurfaceAppearance")
				if x.TextureID ~= "" or s then
					c.own += 1
					kinds[if x.TextureID ~= "" then x.TextureID else s.ColorMap] = true
				elseif x.Material == Enum.Material.SmoothPlastic or x.Material == Enum.Material.Plastic or x.Material == Enum.Material.Neon then
					c.plain += 1
				else
					c.prop += 1
				end
			else
				local k = if has(x.Material, x.MaterialVariant) then "own" else "plain"
				c[k] += 1
			end
		end
	end
	local k = 0
	for _ in kinds do
		k += 1
	end
	return c, k
end
_G.scan = function(name: string, at: Vector3, to: Vector3, back: number?, up: number?, fov: number?, lookUp: number?)
	_G.f5(at, to, back or 14, up or 7, fov or 72, 5, lookUp or 5)
	local c, k = look()
	local f = 100 / math.max(1, c.n)
	return string.format("%s: 제 그림 %.0f%% · 기본 재질 벽 %.0f 땅 %.0f 소품 %.0f · 민무늬 %.0f · 하늘 %.0f · 한 화면 그림 %d장", name, c.own * f, c.wall * f, c.ground * f, c.prop * f, c.plain * f, c.sky / (c.n + c.sky) * 100, k)
end
return "ok"
