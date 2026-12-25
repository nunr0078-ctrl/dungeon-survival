-- 창·기능 장면 촬영 도우미(플레이 중 Client 에서, tools/dev_view.luau · tools/dev_film.luau 다음에). 게임에는 안 들어감
--   부르기: 묶어 올린 뒤(tools/film/pack.py) game:GetObjects("https://assetdelivery.roblox.com/v1/asset/?id=124865389449097&version=N")[1] 의 모듈을 require()() — 플레이를 안 멈춰도 됨
--   _G.quiet({"BagWindow",…})   화면 글자·이름표·안내를 숨기고 적은 창만 남김(다시 부르면 바뀜) · 이름은 나와도 됨(사용자 12-25)
--   _G.cursor(켜기)             마우스 화살표를 그려 넣음: 진짜(가상) 마우스를 부드럽게 따라감, 누르면 동그라미. 녹화에는 원래 화살표가 안 찍힘
--   _G.big(창 이름, 폭)          그 창을 화면 가운데에 크게(기본 = 화면 폭의 53.95% — 세로로 잘라도 꽉 참). _G.quiet 에 적은 창은 열리는 순간부터 저절로
--   _G.spotOf(글자 또는 이름, 몇 번째)  그 글자·단추의 가운데 자리(user_mouse_input 의 x,y)
--   _G.hero({yaw,dist,h,up,fov})  내 캐릭터를 잡는 멈춘 화면
local P = game.Players.LocalPlayer
local RS = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local SS = game:GetService("SoundService")
local GS = game:GetService("GuiService")
local pg = P:WaitForChild("PlayerGui")
local KEEP = { TravelCover = true, VfxWarm = true, DevCut = true, FilmCursor = true, ScreenFx = true }

---------------------------------------------------------------- 화면 치우기
local tags = {} -- 세상에 떠 있는 글자·표시(BillboardGui·Highlight)
local function isTag(d)
	return d:IsA("BillboardGui") or d:IsA("Highlight")
end
if _G.tagConn then
	_G.tagConn:Disconnect()
end
for _, d in workspace:GetDescendants() do
	if isTag(d) then
		tags[d] = true
	end
end
_G.tagConn = workspace.DescendantAdded:Connect(function(d)
	if isTag(d) then
		tags[d] = true
	end
end)
pcall(function()
	RS:UnbindFromRenderStep("FilmQuiet")
end)
_G.quiet = function(allow)
	if _G.cleanConn then
		_G.cleanConn:Disconnect()
		_G.cleanConn = nil
	end
	if _G.own then
		_G.own()
	end
	_G.allowed = {}
	for _, n in allow or {} do
		_G.allowed[n] = true
	end
	for _, n in { "BGM", "Music" } do
		local g = SS:FindFirstChild(n)
		if g then
			g.Volume = 0
		end
	end
	pcall(function()
		RS:UnbindFromRenderStep("FilmQuiet")
	end)
	RS:BindToRenderStep("FilmQuiet", 3300, function()
		game:GetService("ProximityPromptService").Enabled = _G.keepPrompt == true
		for _, g in pg:GetChildren() do
			if g:IsA("ScreenGui") then
				if _G.allowed[g.Name] then
					if g:GetAttribute("FilmOff") then
						g:SetAttribute("FilmOff", nil)
						g.Enabled = true
					end
				elseif g.Enabled and not KEEP[g.Name] and not g:GetAttribute("Film") then
					g:SetAttribute("FilmOff", true)
					g.Enabled = false
				end
			end
		end
		if not _G.keepTags then
			for d in tags do
				if not d.Parent then
					tags[d] = nil
				elseif d.Enabled and not d:GetAttribute("Film") and (d:IsA("Highlight") or d.AlwaysOnTop or d:FindFirstChildWhichIsA("TextLabel", true)) then
					d.Enabled = false
				end
			end
		end
	end)
	return "ok"
end
_G.unquiet = function()
	pcall(function()
		RS:UnbindFromRenderStep("FilmQuiet")
	end)
	for _, g in pg:GetChildren() do
		if g:IsA("ScreenGui") and g:GetAttribute("FilmOff") then
			g:SetAttribute("FilmOff", nil)
			g.Enabled = true
		end
	end
	game:GetService("ProximityPromptService").Enabled = true
end

---------------------------------------------------------------- 마우스 화살표
local cg = pg:FindFirstChild("FilmCursor")
if cg then
	cg:Destroy()
end
cg = Instance.new("ScreenGui")
cg.Name, cg.IgnoreGuiInset, cg.DisplayOrder, cg.ResetOnSpawn, cg.Enabled = "FilmCursor", true, 10000, false, false
cg.Parent = pg
local arrow = Instance.new("ImageLabel")
arrow.BackgroundTransparency, arrow.Size, arrow.Image, arrow.ZIndex = 1, UDim2.fromOffset(116, 116), "rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png", 5
arrow.AnchorPoint = Vector2.new(0.5, 0.5) -- 그림 가운데가 화살표 끝
arrow.Parent = cg
local pos, vel = Vector2.new(960, 1500), Vector2.zero
_G.cursorTo = nil -- 자리를 직접 정하고 싶을 때(없으면 마우스를 따라감)
pcall(function()
	RS:UnbindFromRenderStep("FilmCursor")
end)
RS:BindToRenderStep("FilmCursor", 3100, function(dt)
	if not cg.Enabled then
		return
	end
	UIS.MouseIconEnabled = false
	local goal = _G.cursorTo or UIS:GetMouseLocation()
	-- 사람 손처럼: 빠르게 다가가 살짝 느려지며 멈춤(임계 감쇠 용수철)
	local w = _G.cursorSpeed or 9
	dt = math.min(dt, 0.05)
	local a = (goal - pos) * (w * w) - vel * (2 * w)
	vel += a * dt
	pos += vel * dt
	arrow.Position = UDim2.fromOffset(pos.X, pos.Y)
end)
local function ring()
	local r = Instance.new("Frame")
	r.AnchorPoint, r.Position, r.Size, r.BackgroundTransparency, r.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromOffset(pos.X, pos.Y), UDim2.fromOffset(14, 14), 1, 4
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = r
	local s = Instance.new("UIStroke")
	s.Thickness, s.Color, s.Transparency = 3, Color3.fromRGB(255, 236, 190), 0.1
	s.Parent = r
	r.Parent = cg
	local T = game:GetService("TweenService")
	T:Create(r, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Size = UDim2.fromOffset(84, 84) }):Play()
	T:Create(s, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Transparency = 1 }):Play()
	T:Create(arrow, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true), { Size = UDim2.fromOffset(100, 100) }):Play()
	task.delay(0.4, function()
		r:Destroy()
	end)
end
if _G.ringConn then
	_G.ringConn:Disconnect()
end
_G.ringConn = UIS.InputBegan:Connect(function(i)
	if cg.Enabled and i.UserInputType == Enum.UserInputType.MouseButton1 then
		ring()
	end
end)
_G.cursor = function(on, x, y)
	cg.Enabled = on
	if x then
		pos, vel = Vector2.new(x, y), Vector2.zero
	end
	return on
end

---------------------------------------------------------------- 창
-- 허락한 창(_G.quiet)이 열리는 순간부터 화면 폭에 맞춰 키워 둠: 폭 _G.WIDE(기본 = 세로로 잘랐을 때 꽉 차는 폭), 높이도 그 안에
local fits = setmetatable({}, { __mode = "k" })
local function fitOf(g)
	if fits[g] and fits[g].Parent then
		return fits[g]
	end
	local best, area = nil, 0
	for _, s in g:GetDescendants() do
		if s:IsA("UIScale") and s.Parent:IsA("GuiObject") then
			local q = s.Parent.Size
			local a = q.X.Offset * q.Y.Offset
			if a > area then
				best, area = s, a
			end
		end
	end
	fits[g] = best
	return best
end
_G.big = function(name, width)
	local g = pg:FindFirstChild(name)
	local f = g and fitOf(g)
	if not f then
		return "없음 " .. name
	end
	local q = f.Parent.Size
	local vs = workspace.CurrentCamera.ViewportSize
	local w = width or (_G.WIDE or 0.5395) * vs.X
	f.Scale = math.min(w / q.X.Offset, 0.5395 * vs.Y / q.Y.Offset)
	return string.format("%s %.0f×%.0f ×%.2f", name, q.X.Offset * f.Scale, q.Y.Offset * f.Scale, f.Scale)
end
pcall(function()
	RS:UnbindFromRenderStep("FilmBig")
end)
RS:BindToRenderStep("FilmBig", 3310, function()
	for n in _G.allowed or {} do
		if string.find(n, "Window") or _G.bigToo and _G.bigToo[n] then
			local g = pg:FindFirstChild(n)
			if g and fitOf(g) then
				_G.big(n)
			end
		end
	end
end)
local function shown(o)
	local x = o
	while x and x ~= pg do
		if x:IsA("GuiObject") and not x.Visible or x:IsA("ScreenGui") and not x.Enabled then
			return false
		end
		x = x.Parent
	end
	return true
end
_G.spotOf = function(what, nth, root)
	local list = {}
	for _, d in (if root then pg:FindFirstChild(root) or pg else pg):GetDescendants() do
		if d:IsA("GuiObject") and shown(d) and d.AbsoluteSize.X > 2 then
			local t = if d:IsA("TextLabel") or d:IsA("TextButton") then d.ContentText else ""
			if d.Name == what or t == what or (#what > 3 and string.find(t, what, 1, true)) then
				table.insert(list, d)
			end
		end
	end
	table.sort(list, function(a, b)
		local p, q = a.AbsolutePosition, b.AbsolutePosition
		return if math.abs(p.Y - q.Y) > 6 then p.Y < q.Y else p.X < q.X
	end)
	local out = {}
	for i, d in list do
		local c = d.AbsolutePosition + d.AbsoluteSize / 2
		table.insert(out, string.format("%d) %.0f,%.0f %s", i, c.X, c.Y, d.Name))
	end
	if nth then
		return out[nth]
	end
	return table.concat(out, " | ")
end
-- 창 안에서 누를 수 있는 것들을 글자와 자리로 훑기
_G.buttons = function(root, max)
	local o = {}
	for _, d in pg[root]:GetDescendants() do
		if d:IsA("GuiButton") and shown(d) and d.AbsoluteSize.X > 8 and d.AbsoluteSize.X < 900 then
			local t = {}
			if d:IsA("TextButton") and d.ContentText ~= "" then
				table.insert(t, d.ContentText)
			end
			for _, q in d:GetDescendants() do
				if q:IsA("TextLabel") and q.ContentText ~= "" and #t < 3 then
					table.insert(t, q.ContentText)
				end
			end
			local c = d.AbsolutePosition + d.AbsoluteSize / 2
			table.insert(o, string.format("%.0f,%.0f %s", c.X, c.Y, table.concat(t, "/"):sub(1, 40)))
		end
	end
	return #o .. "개 " .. table.concat(o, " | ", 1, math.min(#o, max or 70))
end
_G.openWin = function(module, ...)
	local C = P.PlayerScripts.Client
	return require(C[module]).open(require(C.ShoulderCamera), function() end, ...)
end

---------------------------------------------------------------- 내 캐릭터 잡기
local flat = Vector3.new(1, 0, 1)
_G.hero = function(o)
	o = o or {}
	local r = P.Character.HumanoidRootPart
	local f = (r.CFrame.LookVector * flat).Unit
	local base = r.Position
	local t0 = os.clock()
	local dir = CFrame.Angles(0, math.rad(o.yaw or 160), 0):VectorToWorldSpace(-f)
	_G.view(function()
		local k = if o.push then 1 - o.push * math.min(1, (os.clock() - t0) / (o.sec or 6)) else 1
		local b = if o.follow then r.Position else base
		return CFrame.lookAt(b + dir * (o.dist or 12) * k + Vector3.new(0, o.h or 3, 0), b + Vector3.new(0, o.up or 0.6, 0) + (o.off or Vector3.zero))
	end, o.fov or 60)
end
-- 촬영할 때만 쓰는 빛: 카메라 쪽에서 약하게 비추기(밤이라 건물·검은 옷이 묻힘) + 얼굴·손이 전구처럼 하얗게 타지 않게 누르기
--   _G.look(true) 켜기 · _G.look(false) 되돌리기 · _G.fill(밝기, 거리, 각도, 카메라 기준 자리) · _G.soft(남들, 나)
_G.fill = function(b, range, ang, off)
	local p = workspace:FindFirstChild("FilmFill")
	if p then
		p:Destroy()
	end
	pcall(function()
		RS:UnbindFromRenderStep("FilmFill")
	end)
	if not b or b <= 0 then
		return
	end
	p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = "FilmFill", true, false, false, false, 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Parent = workspace
	local l = Instance.new("SpotLight")
	l.Brightness, l.Range, l.Angle, l.Color, l.Shadows, l.Face = b, range or 60, ang or 130, Color3.fromRGB(255, 222, 190), false, Enum.NormalId.Front
	l.Parent = p
	RS:BindToRenderStep("FilmFill", 3350, function()
		p.CFrame = workspace.CurrentCamera.CFrame * CFrame.new(off or Vector3.new(-2, 7, 4))
	end)
end
_G.soft = function(k, me)
	for _, h in workspace:GetDescendants() do
		if h:IsA("Humanoid") and h.Parent then
			local lim = if h.Parent == P.Character then me or k else k
			for _, q in h.Parent:GetDescendants() do
				if q:IsA("BasePart") then
					local o = q:GetAttribute("FilmCol")
					if not o then
						o = q.Color
						q:SetAttribute("FilmCol", o)
					end
					local m = math.max(o.R, o.G, o.B)
					local r = if lim and m > lim then lim / m else 1
					q.Color = Color3.new(o.R * r, o.G * r, o.B * r)
				end
			end
		end
	end
end
local was = nil
_G.look = function(on, exp, fillB)
	local L = game.Lighting
	local b = L:FindFirstChild("Bloom")
	was = was or { L.ExposureCompensation, b and b.Threshold, b and b.Intensity }
	_G.looking = on
	if on then
		L.ExposureCompensation = exp or 0.32
		if b then
			b.Threshold, b.Intensity = 1.35, 0.45
		end
		_G.fill(fillB or 0.5)
		_G.soft(0.5, 0.6)
	else
		L.ExposureCompensation = was[1]
		if b then
			b.Threshold, b.Intensity = was[2], was[3]
		end
		_G.fill()
		_G.soft()
	end
end
-- 느낌 있는 장면 이어 찍기: _G.cine({ {sec=5, cam={{자리,보는 곳,화각}, …둘 이상}, me={서는 곳, 가는 곳, 빠르기, 늦게 출발(초)}, dof={초점 거리, 선명한 폭, 뒤 흐림, 앞 흐림}, cut=0.35, ease="io"|"o"|"l"}, … })
--   카메라는 점들을 부드럽게 지나감(처음과 끝이 느림) · 사이는 까만 화면으로 나눔 · me 의 자리는 (x, z) 만 봄
local EASE = {
	io = function(k)
		return k * k * (3 - 2 * k)
	end,
	o = function(k)
		return 1 - (1 - k) ^ 3
	end,
	l = function(k)
		return k
	end,
}
local function spline(p, i, k, f)
	local a, b, c, d = p[math.max(1, i - 1)], p[i], p[math.min(#p, i + 1)], p[math.min(#p, i + 2)]
	a, b, c, d = f(a), f(b), f(c), f(d)
	return ((b * 2) + (c - a) * k + (a * 2 - b * 5 + c * 4 - d) * k * k + (b * 3 - a - c * 3 + d) * k * k * k) * 0.5
end
_G.stopWalk = function()
	pcall(function()
		RS:UnbindFromRenderStep("FilmWalk")
	end)
	P.Character.Humanoid:Move(Vector3.zero, false)
end
_G.walkTo = function(to, spd, late)
	local h, r = P.Character.Humanoid, P.Character.HumanoidRootPart
	local t0 = os.clock()
	pcall(function()
		RS:UnbindFromRenderStep("FilmWalk")
	end)
	RS:BindToRenderStep("FilmWalk", 2000, function()
		h.WalkSpeed = spd or 8
		local v = (to - r.Position) * flat
		h:Move(if v.Magnitude > 1 and os.clock() - t0 > (late or 0) then v.Unit else Vector3.zero, false)
	end)
end
_G.groundY = function(x, z, from)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { P.Character }
	local g = workspace:Raycast(Vector3.new(x, from or 12, z), Vector3.new(0, -60, 0), rp)
	return g and g.Position.Y or 0
end
_G.stand = function(at, face)
	local r, h = P.Character.HumanoidRootPart, P.Character.Humanoid
	local y = _G.groundY(at.X, at.Z, at.Y > 0.5 and at.Y + 6 or nil) + h.HipHeight + r.Size.Y / 2 + 0.05
	local p = Vector3.new(at.X, y, at.Z)
	r.AssemblyLinearVelocity = Vector3.zero
	r.CFrame = CFrame.lookAt(p, Vector3.new(face.X, y, face.Z))
end
_G.settle = function(max)
	local cover = pg:FindFirstChild("TravelCover")
	task.wait(0.25)
	local t0 = os.clock()
	while cover and cover.Enabled and os.clock() - t0 < (max or 9) do
		task.wait(0.05)
	end
	return os.clock() - t0
end
_G.dof = function(t)
	local d = game.Lighting:FindFirstChild("FilmDof") or Instance.new("DepthOfFieldEffect")
	d.Name = "FilmDof"
	d.Enabled = t ~= nil
	if t then
		d.FocusDistance, d.InFocusRadius, d.FarIntensity, d.NearIntensity = t[1], t[2], t[3] or 0.2, t[4] or 0.5
	end
	d.Parent = game.Lighting
	return d
end
_G.cine = function(list)
	local marks, T0 = {}, os.clock()
	for n, s in list do
		_G.black(true)
		_G.stopWalk()
		if s.pre then
			s.pre()
		end
		local cam = s.cam
		workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
		_G.view(CFrame.lookAt(cam[1][1], cam[1][2]), cam[1][3] or 65)
		if s.me then
			_G.stand(s.me[1], s.me[2] or s.me[1] + Vector3.zAxis)
			_G.settle() -- 멀리 옮기면 뜨는 검은 막(TravelCover)이 걷힐 때까지 까만 화면 뒤에서 기다림
			if _G.looking then
				_G.soft(0.5, 0.6) -- 새로 들어온 사람들도
			end
			_G.stand(s.me[1], s.me[2] or s.me[1] + Vector3.zAxis)
		end
		local e = EASE[s.ease or "io"]
		local t0 = os.clock() + (s.cut or 0.35)
		_G.dof(s.dof)
		_G.view(function()
			local k = e(math.clamp((os.clock() - t0) / s.sec, 0, 1)) * (#cam - 1)
			local i = math.min(math.floor(k), #cam - 2)
			local f = k - i
			i += 1
			local at = spline(cam, i, f, function(q)
				return q[1]
			end)
			local look = spline(cam, i, f, function(q)
				return q[2]
			end)
			local fov = spline(cam, i, f, function(q)
				return q[3] or 65
			end)
			workspace.CurrentCamera.FieldOfView = fov
			_G.cineFov = fov
			return CFrame.lookAt(at, look)
		end, 65)
		pcall(function()
			RS:UnbindFromRenderStep("FilmFov")
		end)
		RS:BindToRenderStep("FilmFov", 3001, function()
			if _G.cineFov then
				workspace.CurrentCamera.FieldOfView = _G.cineFov
			end
		end)
		if s.me and s.me[2] and (s.me[3] or 1) > 0 then
			_G.walkTo(s.me[2], s.me[3], (s.me[4] or 0) + (s.cut or 0.35) * 0.4)
		end
		task.wait(s.cut or 0.35)
		_G.black(false)
		table.insert(marks, string.format("%d %.2f~%.2f", n, os.clock() - T0, os.clock() - T0 + s.sec))
		if s.act then
			task.spawn(s.act)
		end
		task.wait(s.sec)
	end
	_G.black(true)
	_G.stopWalk()
	task.wait(0.3)
	_G.black(false)
	_G.cineFov = nil
	pcall(function()
		RS:UnbindFromRenderStep("FilmFov")
	end)
	_G.dof(nil)
	return table.concat(marks, " | ")
end
return "shoot ok"
