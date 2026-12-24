-- 홍보 영상 촬영 도우미(스튜디오 플레이 중 Client 에서 한 번 실행 — tools/dev_view.luau 를 먼저). 게임에는 안 들어감. 순서·화면 크기는 docs/HANDOFF 「영상 찍기」
--   _G.clean()               화면 글자·말풍선·이름표·안내 표시를 모두 숨기고 배경 음악만 끔(효과음·주변 소리는 남김)
--   _G.ready(x,z,{자리…},{…})  까만 화면 뒤에서 자리로 옮기고 길·카메라를 걸어 둠 → 녹화를 켠 다음 _G.play(최대 초) = 넓게 이어서 달리기(중간에 안 끊김)
--       dist 18 · h 7 · up 2.2 · ahead 9 · fov 86 · spd 27(걷기 9.5) · sway 12(좌우로 흔드는 각도) · period 11 · look 26 · turn 1.5 · yaw(등 뒤에서 몇 도 옆) · settle 1.6 · wait · smooth 3
--   _G.dolly({S,E,L1,L2,sec,fov}) 카메라만 천천히 움직이기 · _G.black(켜기) · _G.cut(초) 까만 화면(장면 나누는 표시)
--   _G.skin(k) 내 몸 밝기 ×k(하얗게 타면 0.62) · _G.lift(노출, 가장 어두운 주변빛, 안개 배) 어두운 층을 촬영할 때만 밝게 · _G.LT = nil 이면 풀림
--   _G.riftready(x,z,보는 x,z,"균열") → 녹화 → _G.riftfilm("균열") = 틈이 열리고 달려가 들어가서 안쪽 2초
--   _G.scam({yaw,dist,h,up,mid,fov}) 허수아비를 보는 고정 화면 · _G.show("Warrior",1,4,5,5) = 평타 5번(5칸 앞) + 스킬 1~4. 돌려주는 숫자 = 각 기술이 나간 때(초, 녹화 시작에서 +0.5) → tools/film/skills.py 가 빈 데를 잘라 냄
--       허수아비·직업·장비는 Server 에서 tools/dev_film_server.luau · 흰 방은 _G.studio() 로 바닥·벽을 이음매 없는 흰색으로
local P = game.Players.LocalPlayer
local RS = game:GetService("RunService")
local PF = game:GetService("PathfindingService")
local SS = game:GetService("SoundService")
local pg = P:WaitForChild("PlayerGui")

local flat = Vector3.new(1, 0, 1)
local function body()
	local c = P.Character
	return c, c.Humanoid, c.HumanoidRootPart
end

-- 우리가 몸과 카메라를 모두 움직임: 게임 카메라를 떼고 몸은 가는 쪽을 보게
_G.own = function()
	pcall(function()
		RS:UnbindFromRenderStep("ShoulderCamera")
	end)
	local UIS = game:GetService("UserInputService")
	UIS.MouseBehavior = Enum.MouseBehavior.Default
	UIS.MouseIconEnabled = true
	local _, h = body()
	h.AutoRotate = true
end

local hidden = {}
_G.clean = function()
	_G.own()
	game:GetService("ProximityPromptService").Enabled = false
	for _, n in { "BGM", "Music" } do
		local g = SS:FindFirstChild(n)
		if g then
			g.Volume = 0
		end
	end
	if _G.cleanConn then
		_G.cleanConn:Disconnect()
	end
	local last = 0
	_G.cleanConn = RS.Heartbeat:Connect(function()
		if os.clock() - last < 0.25 then
			return
		end
		last = os.clock()
		for _, g in pg:GetChildren() do
			if g:IsA("ScreenGui") and g.Enabled and g.Name ~= "TravelCover" and g.Name ~= "VfxWarm" and g.Name ~= "DevCut" and not g:GetAttribute("Film") then
				g.Enabled = false
			end
		end
		local b = game.Lighting:FindFirstChild("UIBlur")
		if b then
			b.Enabled = false
		end
		if _G.keepTags then
			return
		end
		for _, root in { workspace, pg } do
			for _, d in root:GetDescendants() do
				if d:IsA("BillboardGui") and d.Enabled and (d.AlwaysOnTop or d:FindFirstChildWhichIsA("TextLabel", true)) then
					hidden[d] = true
					d.Enabled = false
				elseif d:IsA("Highlight") and d.Enabled then
					d.Enabled = false
				end
			end
		end
	end)
	return "clean"
end

-- 까만 화면(장면 나누기)
local cutGui = pg:FindFirstChild("DevCut") or Instance.new("ScreenGui")
cutGui.Name = "DevCut"
cutGui.IgnoreGuiInset = true
cutGui.DisplayOrder = 9999
cutGui.ResetOnSpawn = false
local cutF = cutGui:FindFirstChildOfClass("Frame") or Instance.new("Frame")
cutF.BackgroundColor3 = Color3.new()
cutF.BorderSizePixel = 0
cutF.Size = UDim2.fromScale(1, 1)
cutF.Visible = false
cutF.Parent = cutGui
cutGui.Parent = pg
_G.black = function(on)
	cutF.Visible = on
end
_G.cut = function(sec)
	cutF.Visible = true
	task.wait(sec or 0.35)
	cutF.Visible = false
end

local seeIgnore = RaycastParams.new()
seeIgnore.FilterType = Enum.RaycastFilterType.Exclude
local function ignoreList()
	local ex = { P.Character }
	for _, n in { "Monsters", "VfxFX", "CombatFX" } do
		local f = workspace:FindFirstChild(n)
		if f then
			table.insert(ex, f)
		end
	end
	return ex
end
-- 앞이 막히면 그만큼 당김(거의 투명한 것은 지나감)
local function clear(from, to, r)
	local ex = ignoreList()
	seeIgnore.FilterDescendantsInstances = ex
	local v = to - from
	for _ = 1, 5 do
		local hit = workspace:Spherecast(from, r or 0.7, v, seeIgnore)
		if not hit then
			return 1
		end
		local i = hit.Instance
		if i:IsA("BasePart") and (i.Transparency > 0.9 or not i.CanCollide and i.Size.Magnitude < 6) and not i:GetAttribute("CamBlock") then
			table.insert(ex, i)
			seeIgnore.FilterDescendantsInstances = ex
		else
			return math.max(0.15, (hit.Distance - 0.3) / v.Magnitude)
		end
	end
	return 1
end

_G.find = function(a, b)
	local path = PF:CreatePath({ AgentRadius = 2.6, AgentHeight = 5.5, AgentCanJump = true, WaypointSpacing = 7 })
	local ok = pcall(function()
		path:ComputeAsync(a, b)
	end)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		return nil
	end
	local o = {}
	for _, w in path:GetWaypoints() do
		table.insert(o, w.Position)
	end
	return o
end

-- 자리들을 이어 길 만들기(길 찾기가 안 되면 곧게)
local function route(list)
	local _, _, r = body()
	local pts, from = {}, r.Position
	for _, t in list do
		local w = _G.find(from, t) or { from, t }
		for i = 2, #w do
			table.insert(pts, w[i])
		end
		from = t
	end
	return pts
end

local function drive(pts, spd, onDone)
	local _, h, r = body()
	local i, tries = 1, 0
	local mark, markAt = r.Position, os.clock()
	P:SetAttribute("Sprinting", spd >= 20)
	RS:BindToRenderStep("FilmDrive", 2000, function()
		h.WalkSpeed = spd
		while i <= #pts and ((pts[i] - r.Position) * flat).Magnitude < 3.2 do
			i += 1
		end
		if os.clock() - markAt > 0.6 then -- 나무·돌에 걸리면 점 두 개를 건너뜀
			if ((r.Position - mark) * flat).Magnitude < 0.6 then
				i += 2
				tries += 1
			end
			mark, markAt = r.Position, os.clock()
		end
		if i > #pts or tries > 5 then
			h:Move(Vector3.zero, false)
			onDone()
			return
		end
		h:Move(((pts[i] - r.Position) * flat).Unit, false)
		if pts[i].Y - r.Position.Y > 0.5 and ((pts[i] - r.Position) * flat).Magnitude < 5 then
			h.Jump = true
		end
	end)
	return function()
		RS:UnbindFromRenderStep("FilmDrive")
		h:Move(Vector3.zero, false)
		P:SetAttribute("Sprinting", false)
	end
end

_G.to = function(t, sec, spd)
	local done = false
	local stop = drive(route({ t }), spd or 26, function()
		done = true
	end)
	local t0 = os.clock()
	while not done and os.clock() - t0 < (sec or 10) do
		task.wait()
	end
	stop()
	return done
end

-- 자리 옮기기(스트리밍 요청이 안 돌아올 때가 있어 1초까지만 기다림)
_G.tp = function(x, z, lx, lz, y)
	local t = Vector3.new(x, y or 5, z)
	local came = false
	task.spawn(function()
		pcall(function()
			P:RequestStreamAroundAsync(t, 2)
		end)
		came = true
	end)
	local t0 = os.clock()
	while not came and os.clock() - t0 < 1 do
		task.wait()
	end
	local c, _, r = body()
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { c }
	local hit = workspace:Raycast(t + Vector3.new(0, 8, 0), Vector3.new(0, -30, 0), rp)
	local gy = hit and hit.Position.Y or (y or 5) - 3
	r.AssemblyLinearVelocity = Vector3.zero
	r.CFrame = CFrame.lookAt(Vector3.new(x, gy + 3.2, z), Vector3.new(lx, gy + 3.2, lz))
	task.wait(0.3)
	return gy
end

local take
_G.ready = function(x, z, list, o)
	o = o or {}
	_G.black(true)
	_G.own()
	_G.tp(x, z, list[1].X, list[1].Z, o.y)
	local _, _, r = body()
	local pts = route(list)
	for _ = 1, o.smooth or 3 do -- 길 모서리를 둥글게
		local q = table.clone(pts)
		for i = 2, #pts - 1 do
			q[i] = pts[i - 1] * 0.25 + pts[i] * 0.5 + pts[i + 1] * 0.25
		end
		pts = q
	end
	local total, p = 0, r.Position
	for _, q in pts do
		total += ((q - p) * flat).Magnitude
		p = q
	end
	local dist, hh, up, ahead, fov, spd = o.dist or 18, o.h or 7, o.up or 2.2, o.ahead or 9, o.fov or 86, o.spd or 27
	local sway, period, look, turn, yaw0 = math.rad(o.sway or 12), o.period or 11, o.look or 26, o.turn or 1.5, math.rad(o.yaw or 0)
	local dir = pts[1] and ((pts[math.min(3, #pts)] - r.Position) * flat).Unit or r.CFrame.LookVector
	r.CFrame = CFrame.lookAt(r.Position, r.Position + dir)
	local T = { pts = pts, spd = spd, wait = o.wait, max = o.max, total = total }
	take = T
	local k, foc, last, near = 1, r.Position, os.clock(), 1
	_G.view(function()
		local now = os.clock()
		local dt = math.min(now - last, 0.1)
		last = now
		-- 앞길 look 칸 앞을 보고 천천히 돌아감(몸이 꺾일 때 화면이 홱 돌지 않게)
		while near < #pts and ((pts[near] - r.Position) * flat).Magnitude < 4 do
			near += 1
		end
		local left, aim, q = look, pts[#pts], r.Position
		for i = near, #pts do
			local d = ((pts[i] - q) * flat).Magnitude
			if d >= left then
				aim = q:Lerp(pts[i], left / d)
				break
			end
			left -= d
			q = pts[i]
		end
		if aim and ((aim - r.Position) * flat).Magnitude > 3 then
			dir = (dir:Lerp(((aim - r.Position) * flat).Unit, 1 - math.exp(-turn * dt)) * flat).Unit
		end
		foc = foc:Lerp(r.Position, 1 - math.exp(-12 * dt))
		local t = T.t0 and now - T.t0 or 0
		local back = CFrame.Angles(0, yaw0 + sway * math.sin(t / period * math.pi * 2), 0):VectorToWorldSpace(-dir)
		local piv = foc + Vector3.new(0, up, 0)
		local want = piv + back * dist + Vector3.new(0, hh - up, 0)
		local c = clear(piv, want)
		k += (c - k) * (1 - math.exp(-(if c < k then 9 else 2.2) * dt))
		return CFrame.lookAt(piv:Lerp(want, k), piv - back * ahead + Vector3.new(0, o.tilt or 0, 0))
	end, fov)
	task.wait(o.settle or 1.6)
	return string.format("길 %.0f칸 · 점 %d", total, #pts)
end
_G.play = function(max)
	local T = take
	local done = false
	_G.black(false)
	T.t0 = os.clock()
	local stop = drive(T.pts, T.spd, function()
		done = true
	end)
	while not done and os.clock() - T.t0 < (max or T.max or 27) do
		task.wait()
	end
	stop()
	if T.wait then
		task.wait(T.wait)
	end
	return string.format("%.1f초", os.clock() - T.t0)
end

_G.dolly = function(s)
	local t0 = os.clock()
	local function cf()
		local a = math.clamp((os.clock() - t0) / s.sec, 0, 1)
		a = a * a * (3 - 2 * a) * 0.6 + a * 0.4
		return CFrame.lookAt(s.S:Lerp(s.E, a), s.L1:Lerp(s.L2 or s.L1, a))
	end
	_G.view(cf, s.fov or 80)
	if s.settle then
		task.wait(s.settle)
		t0 = os.clock()
	end
	_G.black(false)
	while os.clock() - t0 < s.sec do
		task.wait()
	end
end

---------------------------------------------------------------- 밝기
local base = {}
_G.skin = function(k)
	for _, d in P.Character:GetDescendants() do
		local prop = if d:IsA("BasePart") then "Color" elseif d:IsA("SurfaceAppearance") then "Color" elseif d:IsA("Shirt") or d:IsA("Pants") then "Color3" elseif d:IsA("SpecialMesh") then "VertexColor" else nil
		if prop then
			base[d] = base[d] or (d :: any)[prop]
			local b = base[d]
			;(d :: any)[prop] = if typeof(b) == "Vector3" then b * k else Color3.new(math.min(b.R * k, 1), math.min(b.G * k, 1), math.min(b.B * k, 1))
		end
	end
end
-- 조명 값을 매 프레임 이 값으로(층마다 게임이 다시 고쳐 놓으므로 한 번 넣어서는 안 됨)
pcall(function()
	RS:UnbindFromRenderStep("FilmLight")
end)
RS:BindToRenderStep("FilmLight", 2999, function()
	for k, v in _G.LT or {} do
		(game.Lighting :: any)[k] = v
	end
end)
_G.lift = function(ex, minA, fogMul)
	local L = game.Lighting
	_G.LT = nil
	task.wait(0.1)
	local function up(c)
		local m = math.max(c.R, c.G, c.B, 0.01)
		return if m >= (minA or 0) then c else Color3.new(c.R / m * minA, c.G / m * minA, c.B / m * minA):Lerp(Color3.new(minA, minA, minA), 0.35)
	end
	_G.LT = { ExposureCompensation = L.ExposureCompensation + (ex or 0), Ambient = up(L.Ambient), OutdoorAmbient = up(L.OutdoorAmbient), FogEnd = L.FogEnd * (fogMul or 1), FogStart = L.FogStart, FogColor = L.FogColor }
	return string.format("노출 %.2f 안개 %.0f", _G.LT.ExposureCompensation, _G.LT.FogEnd)
end

---------------------------------------------------------------- 균열(Server 에 DevCD 가 있어야 함 — dev_film_server.luau)
_G.Dev = function(cmd)
	game.ReplicatedStorage:WaitForChild("DevCD", 5):FireServer(cmd)
end
_G.riftready = function(x, z, lx, lz, o)
	o = o or {}
	_G.black(true)
	_G.own()
	_G.tp(x, z, lx, lz, o.y)
	local _, _, r = body()
	local f = (r.CFrame.LookVector * flat).Unit
	local back = CFrame.Angles(0, math.rad(o.yaw or 14), 0):VectorToWorldSpace(-f)
	_G.view(function()
		local c = r.Position
		return CFrame.lookAt(c + back * (o.dist or 17) + Vector3.new(0, o.h or 6, 0), c + f * (o.ahead or 10) + Vector3.new(0, 3, 0))
	end, o.fov or 78)
	task.wait(1.2)
	return "ok"
end
_G.riftfilm = function(key)
	local _, h, r = body()
	_G.black(false)
	_G.Dev("/riftlook " .. key)
	task.wait(4.2)
	local gate
	for _, g in game:GetService("CollectionService"):GetTagged("VfxRift") do
		if g:GetAttribute("Look") and (not gate or (g.Position - r.Position).Magnitude < (gate.Position - r.Position).Magnitude) then
			gate = g
		end
	end
	if not gate then
		return "틈 없음"
	end
	local t0 = os.clock()
	while ((gate.Position - r.Position) * flat).Magnitude > 3.5 and os.clock() - t0 < 4 do
		h.WalkSpeed = 24
		h:Move(((gate.Position - r.Position) * flat).Unit, false)
		task.wait()
	end
	_G.Dev("/rift " .. key)
	task.wait(0.3)
	_G.view(function()
		local c = r.Position
		return CFrame.lookAt(c - r.CFrame.LookVector * 17 + Vector3.new(0, 6, 0), c + r.CFrame.LookVector * 10 + Vector3.new(0, 3, 0))
	end, 80)
	task.wait(4)
	return "ok"
end

---------------------------------------------------------------- 스킬
_G.S = { -- 칸, 허수아비에서 떨어질 거리, 끝날 때까지(초)
	Warrior = { { 1, 12, 2.0 }, { 2, 6, 1.9 }, { 3, 5, 1.7 }, { 4, 5, 2.7 }, { 5, 12, 2.1 }, { 6, 5, 1.7 }, { 7, 10, 2.7 }, { 8, 8, 2.8 }, { 9, 8, 3.6 } },
	Rogue = { { 1, 10, 1.9 }, { 2, 6, 1.5 }, { 3, 12, 1.7 }, { 4, 8, 2.8 }, { 5, 8, 1.8 }, { 6, 5, 1.7 }, { 7, 5, 2.9 }, { 8, 8, 3.0 }, { 9, 5, 2.6 } },
	Archer = { { 1, 14, 1.9 }, { 2, 14, 3.3 }, { 3, 8, 1.9 }, { 4, 14, 2.1 }, { 5, 10, 2.2 }, { 6, 10, 2.1 }, { 7, 14, 2.5 }, { 8, 14, 4.2 }, { 9, 14, 3.8 } },
	Mage = { { 1, 14, 2.1 }, { 2, 8, 2.3 }, { 3, 10, 1.7 }, { 4, 12, 2.6 }, { 5, 14, 2.1 }, { 6, 12, 3.3 }, { 7, 10, 1.9 }, { 8, 14, 3.0 }, { 9, 14, 4.3 } },
}
_G.gap = 0.45
_G.setDP = function()
	local _, h, r = body()
	h.AutoRotate = false
	local n, best = 0, nil
	for _, m in workspace:GetDescendants() do
		if m:IsA("Model") and string.find(m.Name, "허수아비") and m:FindFirstChild("HumanoidRootPart") then
			n += 1
			local d = (m.HumanoidRootPart.Position - r.Position).Magnitude
			if not best or d < best then
				best, _G.DP = d, m.HumanoidRootPart.Position
			end
			for _, g in m:GetDescendants() do
				if g:IsA("BillboardGui") then
					g.Enabled = false
				end
			end
		end
	end
	return n
end
_G.scam = function(o)
	o = o or {}
	local _, _, r = body()
	_G.sdir = o.dir or ((_G.DP - r.Position) * flat).Unit
	local mid = _G.DP - _G.sdir * (o.mid or 5)
	local back = CFrame.Angles(0, math.rad(o.yaw or 16), 0):VectorToWorldSpace(-_G.sdir)
	_G.view(CFrame.lookAt(mid + back * (o.dist or 25) + Vector3.new(0, o.h or 8, 0), mid + Vector3.new(0, o.up or 3.6, 0)), o.fov or 70)
end
_G.standAt = function(dist)
	local c, _, r = body()
	local pos = _G.DP - _G.sdir * dist
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { c, workspace:FindFirstChild("Monsters") }
	local hit = workspace:Raycast(pos + Vector3.new(0, 14, 0), Vector3.new(0, -40, 0), rp)
	local y = hit and hit.Position.Y + 3.1 or r.Position.Y
	r.AssemblyLinearVelocity = Vector3.zero
	r.CFrame = CFrame.lookAt(Vector3.new(pos.X, y, pos.Z), Vector3.new(_G.DP.X, y, _G.DP.Z))
end
_G.show = function(job, from, to, basic, bd)
	local act = game.ReplicatedStorage.Remotes.CombatAction
	local function aim()
		local _, _, r = body()
		return ((_G.DP - r.Position) * flat).Unit
	end
	local t0, marks = os.clock(), {}
	_G.Dev("/cdreset")
	_G.Dev("/heal")
	task.wait(0.3)
	if basic then
		_G.standAt(bd or 5)
		task.wait(0.35)
		table.insert(marks, string.format("%.1f", os.clock() - t0))
		for _ = 1, basic do
			act:FireServer("basic", nil, aim(), _G.DP)
			task.wait(0.5)
		end
		task.wait(0.5)
	end
	for i = from, to do
		local s = _G.S[job][i]
		if i > from and (i - from) % 2 == 0 then
			_G.Dev("/cdreset")
			_G.Dev("/heal")
		end
		_G.standAt(s[2])
		task.wait(0.35)
		table.insert(marks, string.format("%.1f", os.clock() - t0))
		act:FireServer("skill", s[1], aim(), _G.DP)
		task.wait(s[3] + _G.gap)
	end
	table.insert(marks, string.format("%.1f", os.clock() - t0))
	return table.concat(marks, ",")
end
-- 흰 방(DevCmpClient.setup 다음에): 벽을 멀리 치우고 안개로 바닥과 이어 붙임 · 마을 노을빛이 바닥에 분홍으로 물드는 것도 끔
_G.studio = function()
	RS:UnbindFromRenderStep("GameSideCam")
	local L, W = game.Lighting, Color3.new(1, 1, 1)
	L.EnvironmentDiffuseScale, L.EnvironmentSpecularScale = 0, 0
	for _, w in workspace.SkillRoom:GetChildren() do
		if w.Name == "Wall" then
			local x = if math.abs(w.Position.X) > 10 then math.sign(w.Position.X) * 175 else 0
			local z = if math.abs(w.Position.Z) > 10 then math.sign(w.Position.Z) * 175 else 0
			w.Size = Vector3.new(if x ~= 0 then 2 else 400, 400, if z ~= 0 then 2 else 400)
			w.CFrame = CFrame.new(x, 3190, z)
			w.Material, w.Color = Enum.Material.Neon, W
		elseif w.Name == "Floor" then
			w.Size, w.Color = Vector3.new(400, 2, 400), Color3.fromRGB(230, 231, 234)
		end
	end
	local a = Color3.fromRGB(226, 226, 229)
	_G.LT = { Ambient = a, OutdoorAmbient = a, Brightness = 1.3, ClockTime = 10.5, FogStart = 50, FogEnd = 108, FogColor = W, ExposureCompensation = 0.16, ColorShift_Top = Color3.new(), ColorShift_Bottom = Color3.new() }
end

return "film ok " .. tostring(workspace.CurrentCamera.ViewportSize)
