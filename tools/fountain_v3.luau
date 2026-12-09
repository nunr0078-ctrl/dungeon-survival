-- 분수 v3 (12-10 사용자: 꼭대기 해 장식 떼고, 물이 흐르게 퀄리티 있게)
-- 블렌더: fountain2(pack2) → 해 장식·굳은 물줄기 면 삭제, 물 면만 따로(fountain3_water) → FBX 업로드
--   모델 139737963307717(v3) → 사자 입·고리 둘레 뾰족 조각 더 지운 v3b 74340939483111 (ServerStorage.DS_fountain3b)
--   원본·블렌드: 문서\DungeonAssets\fountain\ (fountain3.blend, fountain3b.fbx, 물 그림 4장)
-- 이 스크립트: 옛 분수를 백업으로 옮기고 새 분수 + 흐르는 물(빔·입자)을 Plaza 에 만든다. 스튜디오 명령창/MCP 에서 실행.
local K = 31.845 -- 블렌더 1 = 31.845 스터드(옛 분수와 같은 크기)
local BASE = 0.097 -- 블렌더 z=0 의 월드 높이
local IMG = {
	caustic = "rbxassetid://139773379822909",
	stream = "rbxassetid://135343046379879",
	ripple = "rbxassetid://106733075430966",
	splash = "rbxassetid://74518256179883",
}
local plaza = workspace.Plaza
local props, fx = plaza.Props, plaza.TownFX
local src = game.ServerStorage:FindFirstChild("DS_fountain3b")
assert(src, "ServerStorage.DS_fountain3b 없음")

-- 옛 분수 → 백업
local backup = game.ServerStorage:FindFirstChild("PlazaOld_Backup") or Instance.new("Folder")
backup.Name = "PlazaOld_Backup"
backup.Parent = game.ServerStorage
local old = props:FindFirstChild("fountain2")
if old then
	old.Parent = backup
end
for _, n in { "fountain3", "fountain3_water", "fountain3_shimmer" } do
	local x = props:FindFirstChild(n)
	if x then
		x:Destroy()
	end
end
local oldFx = fx:FindFirstChild("FountainFlow")
if oldFx then
	oldFx:Destroy()
end

-- 블렌더 좌표(x,y,z) → 월드: x→X, z→Y, y→−Z
local function W(bx, by, bz)
	return Vector3.new(bx * K, BASE + bz * K, -by * K)
end

local stoneSrc = src:FindFirstChild("fountain3", true) :: MeshPart
local waterSrc = src:FindFirstChild("fountain3_water", true) :: MeshPart
local rel = (waterSrc.Position - stoneSrc.Position) * K

local stone = stoneSrc:Clone()
stone.Size = stoneSrc.Size * K
stone.CFrame = CFrame.new(0, BASE + 0.0001 * K + stone.Size.Y / 2, 0)
stone.Anchored = true
stone.CastShadow = true
stone.DoubleSided = true
stone:SetAttribute("Zone", "plaza")
stone:SetAttribute("Prop", "fountain3")
stone.Parent = props

-- 물 겉면: 유리처럼 반짝이는 층 + 위에 움직이는 물빛(포스필드 + 물결 무늬)
local water = waterSrc:Clone()
water.Size = waterSrc.Size * K
water.CFrame = stone.CFrame + rel + Vector3.new(0, 0.05, 0)
water.Anchored, water.CanCollide, water.CanQuery, water.CanTouch, water.CastShadow = true, false, false, false, false
water.Material = Enum.Material.Glass
water.Color = Color3.fromRGB(86, 176, 186)
water.Transparency = 0.35
water.Reflectance = 0.15
water.TextureID = ""
water.Parent = props

local shimmer = water:Clone()
shimmer.Name = "fountain3_shimmer"
shimmer.CFrame = water.CFrame + Vector3.new(0, 0.08, 0)
shimmer.Material = Enum.Material.ForceField
shimmer.Color = Color3.fromRGB(64, 128, 146) -- 물결 무늬가 너무 튀지 않게 어둡게
shimmer.Transparency = 0
shimmer.Reflectance = 0
shimmer.TextureID = IMG.caustic
shimmer.Parent = props

local folder = Instance.new("Folder")
folder.Name = "FountainFlow"
folder.Parent = fx

local anchor = Instance.new("Part")
anchor.Name = "FlowAnchor"
anchor.Size = Vector3.new(1, 1, 1)
anchor.Transparency = 1
anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
anchor.CFrame = CFrame.new()
anchor.Parent = folder

local function att(pos: Vector3, axis: Vector3?)
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	if axis then
		a.WorldAxis = axis.Unit
		local side = axis.Unit:Cross(Vector3.yAxis)
		if side.Magnitude < 0.1 then
			side = Vector3.xAxis
		end
		a.WorldSecondaryAxis = side.Unit:Cross(axis.Unit).Unit
	end
	a.Parent = anchor
	return a
end

local WATER_SEQ = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(225, 250, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 225, 240)),
})

-- 떨어지는 물줄기 한 가닥(두 겹: 느린 넓은 막 + 빠른 가는 줄기)
local function stream(a0: Attachment, a1: Attachment, w0: number, w1: number, c0: number, c1: number)
	for layer = 1, 2 do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.Texture = IMG.stream
		b.TextureMode = Enum.TextureMode.Wrap
		b.TextureLength = if layer == 1 then 5 else 2.6
		b.TextureSpeed = if layer == 1 then 1.1 else 1.9
		b.Width0, b.Width1 = w0 * (if layer == 1 then 1 else 0.7), w1 * (if layer == 1 then 1 else 0.7)
		b.CurveSize0, b.CurveSize1 = c0, c1
		b.Segments = 14
		b.FaceCamera = true
		b.Color = WATER_SEQ
		b.LightEmission = 0.35
		b.LightInfluence = 0.55
		b.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, if layer == 1 then 0.25 else 0.1),
			NumberSequenceKeypoint.new(0.8, if layer == 1 then 0.35 else 0.25),
			NumberSequenceKeypoint.new(1, 0.85),
		})
		b.ZOffset = layer * 0.05
		b.Parent = anchor
	end
end

-- 물 닿는 자리: 물보라 + 잔물결 고리
local function impact(pos: Vector3, scale: number)
	local a = att(pos)
	local sp = Instance.new("ParticleEmitter")
	sp.Name = "Splash"
	sp.Texture = IMG.splash
	sp.Rate = 26 * scale
	sp.Lifetime = NumberRange.new(0.35, 0.6)
	sp.Speed = NumberRange.new(4 * scale, 7 * scale)
	sp.SpreadAngle = Vector2.new(35, 35)
	sp.EmissionDirection = Enum.NormalId.Top
	sp.Acceleration = Vector3.new(0, -38, 0)
	sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35 * scale), NumberSequenceKeypoint.new(1, 0.1 * scale) })
	sp.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	sp.Color = ColorSequence.new(Color3.fromRGB(230, 250, 255))
	sp.LightEmission = 0.4
	sp.LightInfluence = 0.5
	sp.Parent = a
	local rp = Instance.new("ParticleEmitter")
	rp.Name = "Ripple"
	rp.Texture = IMG.ripple
	rp.Rate = 2.2 * scale
	rp.Lifetime = NumberRange.new(1.1, 1.5)
	rp.Speed = NumberRange.new(0.01)
	rp.EmissionDirection = Enum.NormalId.Top
	rp.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	rp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6 * scale), NumberSequenceKeypoint.new(1, 3.2 * scale) })
	rp.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	rp.Color = ColorSequence.new(Color3.fromRGB(220, 248, 255))
	rp.LightEmission = 0.3
	rp.LightInfluence = 0.6
	rp.Rotation = NumberRange.new(0, 360)
	rp.Parent = a
end

-- 1) 꼭대기 분출: 위로 솟았다 떨어지는 물
do
	local a = att(W(0, 0, 0.705))
	local jet = Instance.new("ParticleEmitter")
	jet.Name = "Jet"
	jet.Texture = IMG.splash
	jet.Rate = 70
	jet.Lifetime = NumberRange.new(0.55, 0.75)
	jet.Speed = NumberRange.new(9, 11)
	jet.SpreadAngle = Vector2.new(7, 7)
	jet.EmissionDirection = Enum.NormalId.Top
	jet.Acceleration = Vector3.new(0, -34, 0)
	jet.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0.2) })
	jet.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.8, 0.3), NumberSequenceKeypoint.new(1, 1) })
	jet.Color = ColorSequence.new(Color3.fromRGB(230, 250, 255))
	jet.LightEmission = 0.4
	jet.LightInfluence = 0.5
	jet.Parent = a
	impact(W(0, 0, 0.712), 0.6)
end

-- 2) 잔마다 가장자리에서 아래 잔으로 넘쳐 흐르는 물 막(빙 둘러)
local tiers = {
	-- { 가장자리 반지름, 가장자리 높이, 떨어지는 곳 반지름, 떨어지는 곳 높이, 가닥 수, 폭 }
	{ 0.084, 0.722, 0.098, 0.632, 10, 1.25 }, -- 꼭대기 잔 → 둘째 잔
	{ 0.128, 0.636, 0.142, 0.524, 12, 1.35 }, -- 둘째 잔 → 첫째 잔
	{ 0.158, 0.527, 0.172, 0.168, 16, 1.4 }, -- 첫째 잔 → 기둥 둘레 도랑
}
for ti, t in tiers do
	local n = t[5]
	for i = 1, n do
		local ang = (i - 0.5) / n * math.pi * 2 + ti * 0.3
		local cx, cy = math.cos(ang), math.sin(ang)
		local p0 = W(cx * t[1], cy * t[1], t[2])
		local p1 = W(cx * t[3], cy * t[3], t[4])
		local out = Vector3.new(p0.X, 0, p0.Z).Unit
		local a0 = att(p0, out)
		local a1 = att(p1, Vector3.new(0, -1, 0))
		local fall = p0.Y - p1.Y
		stream(a0, a1, t[6], t[6] * 1.15, math.min(1.2, fall * 0.25), -fall * 0.35)
		if i % 2 == 0 then
			impact(p1 + Vector3.new(0, 0.05, 0), if ti == 3 then 0.9 else 0.55)
		end
	end
end

-- 3) 사자 입 네 곳 → 바깥 큰 물받이로 휘어 떨어지는 물줄기
for _, deg in { 67, 157, 247, 337 } do
	local r = math.rad(deg)
	local cx, cy = math.cos(r), math.sin(r)
	local p0 = W(cx * 0.222, cy * 0.222, 0.333)
	local p1 = W(cx * 0.315, cy * 0.315, 0.172)
	local out = Vector3.new(p0.X, 0, p0.Z).Unit
	local a0 = att(p0, (out + Vector3.new(0, 0.25, 0)))
	local a1 = att(p1, Vector3.new(0, -1, 0))
	stream(a0, a1, 0.75, 1.1, 3.2, -1.6)
	impact(p1 + Vector3.new(0, 0.05, 0), 1)
end

return "ok"

-- 실행 뒤 손본 값(12-10): 물줄기 빔 색 (196,238,246)→(120,196,214), 빛 0.12, 빛 영향 0.8,
--   투명도 넘쳐흐름 0.62/0.5(겹) · 사자 0.45/0.3, 폭 넘쳐흐름 ×0.72 · 사자 0.62→0.9 / 0.42→0.6
--   옛 TierSplash 끔, BasinSplash 140→25
