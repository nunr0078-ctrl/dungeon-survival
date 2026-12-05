-- 마을이 살아 있는 느낌(12-05): 「레고 세상처럼 딱딱하다」 피드백
-- 내 화면에서만 돌아감(서버 부담 없음). 카메라 근처(ACTIVE_RANGE) 것만 움직인다.
--  · 가로등·화로·촛대 불빛 일렁임(밝기·후광 크기·바닥 빛 웅덩이가 함께 숨쉬듯)
--  · 나무·덤불은 바람에 흔들리고(돌풍 섞임), 깃발은 위를 축으로 펄럭
--  · 가로등 둘레 떠다니는 빛 먼지
local RunService = game:GetService("RunService")

local TownAmbience = {}

local ACTIVE_RANGE = 260
local TICK = 1 / 30

local camera = workspace.CurrentCamera

type Flicker = { light: Light, base: number, seed: number, amp: number, pos: Vector3, halo: BillboardGui?, haloBase: UDim2?, pool: ImageLabel?, poolBase: number? }
type Sway = { part: BasePart, base: CFrame, pivotUp: number, amp: number, freq: number, seed: number, axis: Vector3 }

local flickers: { Flicker } = {}
local sways: { Sway } = {}

local function nearestPool(pos: Vector3): ImageLabel?
	local pools = workspace:FindFirstChild("LampPools")
	if not pools then return nil end
	local best, bd = nil, 6
	for _, p in pools:GetChildren() do
		if p:IsA("BasePart") then
			local d = (Vector3.new(p.Position.X, 0, p.Position.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
			if d < bd then
				local sg = p:FindFirstChildOfClass("SurfaceGui")
				local im = sg and sg:FindFirstChildOfClass("ImageLabel")
				if im then best, bd = im, d end
			end
		end
	end
	return best
end

local function addMotes(att: Attachment)
	if att:FindFirstChild("Motes") then return end
	local e = Instance.new("ParticleEmitter")
	e.Name = "Motes"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(255, 196, 120))
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.18), NumberSequenceKeypoint.new(0.8, 0.14), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.25), NumberSequenceKeypoint.new(0.75, 0.35), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(4, 7)
	e.Rate = 1.6
	e.Speed = NumberRange.new(0.2, 0.6)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, 0.12, 0)
	e.Drag = 0.6
	e.RotSpeed = NumberRange.new(-30, 30)
	e.Parent = att
end

local function collect()
	table.clear(flickers)
	table.clear(sways)
	local props = workspace:FindFirstChild("Plaza") and workspace.Plaza:FindFirstChild("Props")
	if not props then return end

	-- 불빛
	for _, d in props:GetDescendants() do
		if d:IsA("Attachment") and d.Name == "FX" then
			local kind = d.Parent and d.Parent.Name
			local amp = (kind == "lamptall") and 0.14 or 0.3 -- 등은 은은하게, 화로·촛대는 크게
			local halo = d:FindFirstChild("Halo")
			for _, l in d:GetChildren() do
				if l:IsA("Light") then
					if l:GetAttribute("FlickerBase") == nil then l:SetAttribute("FlickerBase", l.Brightness) end
					table.insert(flickers, {
						light = l,
						base = l:GetAttribute("FlickerBase"),
						seed = math.random() * 100,
						amp = amp,
						pos = d.WorldPosition,
						halo = (l:IsA("PointLight") and halo and halo:IsA("BillboardGui")) and halo or nil,
						haloBase = (halo and halo:IsA("BillboardGui")) and halo.Size or nil,
						pool = (kind == "lamptall" and l:IsA("SpotLight")) and nearestPool(d.WorldPosition) or nil,
					})
				end
			end
			if kind == "lamptall" then addMotes(d) end
		end
	end
	for _, f in flickers do
		if f.pool then
			if f.pool:GetAttribute("FlickerBase") == nil then f.pool:SetAttribute("FlickerBase", f.pool.ImageTransparency) end
			f.poolBase = f.pool:GetAttribute("FlickerBase")
		end
		if f.halo and f.halo:GetAttribute("BaseScale") == nil then f.halo:SetAttribute("BaseScale", f.halo.Size.X.Scale) end
		if f.halo then
			local b = f.halo:GetAttribute("BaseScale")
			f.haloBase = UDim2.fromScale(b, b)
		end
	end

	-- 흔들림
	for _, p in props:GetChildren() do
		if p:IsA("BasePart") then
			if p:GetAttribute("SwayBase") == nil then p:SetAttribute("SwayBase", p.CFrame) end
			local n = p.Name
			if n == "tree" then
				table.insert(sways, { part = p, base = p:GetAttribute("SwayBase"), pivotUp = -p.Size.Y / 2, amp = math.rad(1.1), freq = 0.45 + math.random() * 0.2, seed = math.random() * 100, axis = Vector3.new(1, 0, 0.4).Unit })
			elseif n == "bush" or n == "planter" then
				table.insert(sways, { part = p, base = p:GetAttribute("SwayBase"), pivotUp = -p.Size.Y / 2, amp = math.rad(1.8), freq = 0.7 + math.random() * 0.3, seed = math.random() * 100, axis = Vector3.new(1, 0, 0.3).Unit })
			elseif n == "banner" then
				-- 깃발은 위쪽을 축으로
				table.insert(sways, { part = p, base = p:GetAttribute("SwayBase"), pivotUp = p.Size.Y / 2, amp = math.rad(2.6), freq = 0.9 + math.random() * 0.3, seed = math.random() * 100, axis = Vector3.new(1, 0, 0) })
			end
		end
	end
end

local acc, since = 0, 0
local active: { [any]: boolean } = {}

local function refreshActive()
	local cp = camera.CFrame.Position
	table.clear(active)
	for _, f in flickers do
		if (f.pos - cp).Magnitude < ACTIVE_RANGE then active[f] = true end
	end
	for _, s in sways do
		if (s.base.Position - cp).Magnitude < ACTIVE_RANGE then active[s] = true end
	end
end

local function step(dt: number)
	acc += dt
	since += dt
	if since > 0.5 then
		since = 0
		refreshActive()
	end
	if acc < TICK then return end
	acc = 0
	local t = os.clock()

	for _, f in flickers do
		if active[f] then
			local n = math.noise(t * 1.7, f.seed) * 0.7 + math.noise(t * 7.3, f.seed + 31) * 0.3
			local k = 1 + n * f.amp * 2
			f.light.Brightness = f.base * k
			if f.halo and f.haloBase then
				local s = 1 + n * f.amp * 0.6
				f.halo.Size = UDim2.fromScale(f.haloBase.X.Scale * s, f.haloBase.Y.Scale * s)
			end
			if f.pool and f.poolBase then
				f.pool.ImageTransparency = math.clamp(f.poolBase - n * f.amp * 0.8, 0, 1)
			end
		end
	end

	-- 바람: 느린 기본 흔들림 + 가끔 오는 돌풍
	local gust = math.max(0, math.noise(t * 0.15, 7.7)) * 1.6
	for _, s in sways do
		if active[s] then
			local w = math.sin(t * s.freq * math.pi * 2 + s.seed) * 0.7 + math.noise(t * 0.8, s.seed) * 0.6
			local ang = s.amp * w * (1 + gust)
			local pivot = s.base * CFrame.new(0, s.pivotUp, 0)
			s.part.CFrame = pivot * CFrame.fromAxisAngle(s.axis, ang) * CFrame.new(0, -s.pivotUp, 0)
		end
	end
end

-- 마을 포탈(12-05): 푸른 소용돌이 그림 여러 겹을 돌리고 가운데 빛이 숨쉬듯(멀리서 봐도 돌게 — 그림 몇 장 돌리는 거라 가벼움)
local function portalSpin()
	local gate = workspace:WaitForChild("Plaza", 30)
	gate = gate and gate:WaitForChild("DungeonGate", 30)
	if not gate then
		return
	end
	local spins, glows = {}, {}
	local function scan()
		table.clear(spins)
		table.clear(glows)
		for _, d in gate:GetDescendants() do
			if d:IsA("ImageLabel") then
				if d:GetAttribute("Spin") then
					table.insert(spins, d)
				elseif d.Name == "Glow" then
					table.insert(glows, { img = d, base = d.ImageTransparency })
				end
			end
		end
	end
	scan()
	gate.DescendantAdded:Connect(function(d)
		if d:IsA("ImageLabel") then
			task.defer(scan)
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		local portal = gate:FindFirstChild("Portal") -- 스트리밍으로 늦게 들어올 수 있어 매번 찾는다
		if not camera or not portal or (camera.CFrame.Position - portal.Position).Magnitude > 2000 then
			return
		end
		local t = os.clock()
		for _, im in spins do
			im.Rotation = (im.Rotation + (im:GetAttribute("Spin") or 0) * dt) % 360
		end
		for _, g in glows do
			g.img.ImageTransparency = g.base + 0.12 * (0.5 + 0.5 * math.sin(t * 1.6))
		end
	end)
end

function TownAmbience.start()
	task.spawn(portalSpin)
	task.defer(function()
		-- 스트리밍으로 마을이 늦게 들어올 수 있으니 잠깐 기다렸다가 모은다
		local plaza = workspace:WaitForChild("Plaza", 30)
		if plaza then plaza:WaitForChild("Props", 30) end
		task.wait(2)
		collect()
		refreshActive()
		RunService.RenderStepped:Connect(step)
		-- 스트리밍으로 소품이 새로 들어오면 다시 모은다(가끔)
		local pending = false
		if plaza and plaza:FindFirstChild("Props") then
			plaza.Props.ChildAdded:Connect(function()
				if pending then return end
				pending = true
				task.delay(3, function()
					pending = false
					collect()
				end)
			end)
		end
	end)
	camera = workspace.CurrentCamera or camera
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		camera = workspace.CurrentCamera
	end)
end

return TownAmbience
