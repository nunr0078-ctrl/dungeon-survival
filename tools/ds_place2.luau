-- _G.DS_Place2(src, finalName, x, z, facing, height)
--  src: Model inserted from FBX (front = model local -Z, as exported by Blender with axis_forward='-Z')
--  places the building so its bottom sits on y=0, centered at (x,z), front pointing along `facing`
--  moves transparent helper parts (Body etc.) and non-part children of the old Plaza[finalName] into the new model
_G.DS_Place2 = function(src, finalName, x, z, facing, height)
	for _, d in ipairs(src:GetDescendants()) do
		if d:IsA("PackageLink") then d:Destroy() end
	end
	for _, d in ipairs(src:GetDescendants()) do
		if d:IsA("MeshPart") then
			d.Anchored = true
			d.RenderFidelity = Enum.RenderFidelity.Precise
			d.DoubleSided = true
			d.CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	local cf, size = src:GetBoundingBox()
	src.WorldPivot = CFrame.new(cf.Position.X, cf.Position.Y - size.Y / 2, cf.Position.Z)
	src:ScaleTo(src:GetScale() * height / size.Y)
	local pos = Vector3.new(x, 0, z)
	-- Blender -Y (front) arrives sideways after FBX import; +90 deg made shop/exchange face `facing` (12-04).
	-- ALWAYS check with a screenshot from the avenue and turn 180 if the back faces the road.
	src:PivotTo(CFrame.lookAt(pos, pos + facing) * CFrame.Angles(0, math.pi / 2, 0))
	local c2 = src:GetBoundingBox()
	src:PivotTo(src:GetPivot() + Vector3.new(x - c2.Position.X, 0, z - c2.Position.Z))
	local plaza = workspace:FindFirstChild("Plaza")
	local old = plaza and plaza:FindFirstChild(finalName)
	local kept = {}
	if old then
		for _, c in ipairs(old:GetChildren()) do
			local keep = (c:IsA("BasePart") and not c:IsA("MeshPart") and c.Transparency >= 0.99)
				or (not c:IsA("BasePart") and not c:IsA("Model"))
			if keep then
				c.Parent = src
				table.insert(kept, c.Name)
			end
		end
		for k, v in pairs(old:GetAttributes()) do src:SetAttribute(k, v) end
		old:Destroy()
	end
	src.Name = finalName
	src.Parent = plaza or workspace
	local _, s2 = src:GetBoundingBox()
	return string.format("placed %s size %.1f,%.1f,%.1f kept: %s", finalName, s2.X, s2.Y, s2.Z, table.concat(kept, ","))
end
return "DS_Place2 ready"
