-- 장면 찍기 도우미(스튜디오 플레이 중 Client 에서, shoot.luau 다음에 한 번). 게임에는 안 들어감. 짝: stage.luau(Server)
--   _G.call("dc", "/heal", 0)      서버 쪽 _G 함수를 불러 줌(dc · mobs · loose · bare …)
--   _G.follow(f, s, h, up, fov)    걷는 나를 따라가기. f 앞(+)·뒤(−) 칸, s 오른쪽 칸, h 카메라 높이, up 화면 가운데에 둘 높이
--   _G.orbit(a0, a1, r0, r1, h, up, fov, sec)  나를 가운데 두고 돌며 다가가기(각도 0 = 정면, 180 = 등 뒤)
--   _G.win("BagWindow", { len = 12, act = fn, open = fn })  광장에서 창을 열고 마우스 화살표까지(누르기는 user_mouse_input)
--   _G.scrollTo("CodexWindow", "LeftList", 6700, 4.8, 2.6)  목록을 천천히 넘기기(초, 늦게 시작)
--   _G.fixText("BagWindow")        창을 키울 때 글자 크기 한도(UITextSizeConstraint)도 같이 · nil 이면 끔
--   _G.hideText("BagWindow", "무게")  그 말이 든 글자 감추기 · nil 이면 끔
--   _G.fresh("EssenceSoak")        내 사본 하나 더 · _G.patch("CodexWindow", 고친 소스)  고친 사본
--   _G.noBlur(true) 창 뒤 흐림 끄기 · _G.noCover(true) 옮길 때 까만 막 끄기 · _G.freezeLight(true) 지금 빛 붙들기(마을로 돌아가도 던전 빛 그대로)
--   _G.lane(x, z, R, len)          걷기·달리기 찍을 만한 빈 길 찾기(걸리는 것 없는 곧은 길, 가까운 순)
--   크게: _G.quiet{"결산창 이름"} 뒤 ScreenGui 에 UIScale 을 넣으면(창 안 말고) 열리는 연출까지 그대로 커짐
local P = game.Players.LocalPlayer
local pg = P.PlayerGui
local C = P.PlayerScripts.Client
local RS = game:GetService("RunService")
local TS = game:GetService("TweenService")
local L = game.Lighting
local V = Vector3.new
local flat = V(1, 0, 1)
local made = 0

local ev = game.ReplicatedStorage:WaitForChild("FilmCall", 5)
_G.call = function(name, ...)
	ev:FireServer(name, ...)
end

-- 매 프레임 할 일 켜고 끄기
local function each(name: string, order: number, fn: (() -> ())?)
	pcall(function()
		RS:UnbindFromRenderStep(name)
	end)
	if fn then
		RS:BindToRenderStep(name, order, fn)
	end
end

_G.fresh = function(name)
	made += 1
	local m = C[name]:Clone()
	m.Name = name .. "_Film" .. made
	m.Parent = C
	return require(m)
end
_G.patch = function(name, src)
	made += 1
	local m = Instance.new("ModuleScript")
	m.Name = name .. "_Patch" .. made
	m.Source = src
	m.Parent = C
	return require(m)
end

---------------------------------------------------------------- 카메라
local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
_G.follow = function(f, s, h, up, fov, lag)
	local r = P.Character.HumanoidRootPart
	local dir = (r.CFrame.LookVector * flat).Unit
	local side = V(-dir.Z, 0, dir.X)
	local at, last = r.Position, os.clock()
	_G.view(function()
		local now = os.clock()
		at = at:Lerp(r.Position, 1 - math.exp(-(lag or 5) * (now - last))) -- 살짝 늦게 따라가 덜 딱딱하게
		last = now
		return CFrame.lookAt(at + dir * f + side * s + V(0, h, 0), at + V(0, up or 0.5, 0))
	end, fov or 50)
end
_G.orbit = function(a0, a1, r0, r1, h, up, fov, sec)
	local r = P.Character.HumanoidRootPart
	local base, p0, t0 = (r.CFrame.LookVector * flat).Unit, r.Position, os.clock()
	_G.view(function()
		local k = math.clamp((os.clock() - t0) / sec, 0, 1)
		k = 0.35 * k + 0.65 * smooth(k)
		local d = CFrame.Angles(0, math.rad(a0 + (a1 - a0) * k), 0):VectorToWorldSpace(base)
		return CFrame.lookAt(p0 + d * (r0 + (r1 - r0) * k) + V(0, h, 0), p0 + V(0, up, 0))
	end, fov)
end
-- 빈 길: (x, z) 둘레에서 여덟 방향으로 곧게 len 칸, 발밑이 고르고 허리·머리 높이에 걸리는 게 없는 곳
_G.lane = function(cx, cz, R, len)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { P.Character, workspace:FindFirstChild("Monsters") }
	local rng, out = Random.new(7), {}
	for i = 1, 400 do
		local x, z = cx + rng:NextNumber(-R, R), cz + rng:NextNumber(-R, R)
		local a = rng:NextInteger(0, 7) * math.pi / 4
		local d = V(math.cos(a), 0, math.sin(a))
		local y0 = _G.groundY(x, z, P.Character.HumanoidRootPart.Position.Y + 12)
		local ok = y0 ~= 0
		for q = 0, 1, 0.125 do
			local p = V(x, 0, z) + d * len * q
			if ok and math.abs(_G.groundY(p.X, p.Z, y0 + 12) - y0) > 1.2 then
				ok = false
			end
		end
		for _, h in { 1.5, 4 } do
			for _, w in { -2.5, 0, 2.5 } do
				if ok and workspace:Raycast(V(x, y0 + h, z) + V(-d.Z, 0, d.X) * w, d * len, rp) then
					ok = false
				end
			end
		end
		if ok then
			table.insert(out, { m = (V(x, 0, z) - V(cx, 0, cz)).Magnitude, s = string.format("(%.0f, %.0f) → (%.0f, %.0f)", x, z, x + d.X * len, z + d.Z * len) })
		end
		if i % 50 == 0 then
			task.wait()
		end
	end
	table.sort(out, function(a, b)
		return a.m < b.m
	end)
	local t = {}
	for i = 1, math.min(8, #out) do
		t[i] = out[i].s
	end
	return #out .. "곳 " .. table.concat(t, " | ")
end

---------------------------------------------------------------- 화면
_G.fixText = function(name)
	each("FilmText", 3312, name and function()
		local g = pg:FindFirstChild(name)
		for _, c in g and g:GetDescendants() or {} do
			if c:IsA("UITextSizeConstraint") and not c:GetAttribute("K") then
				c:SetAttribute("K", c.MaxTextSize)
				local s, x = 1, c.Parent
				while x and x ~= g do
					local u = x:FindFirstChildOfClass("UIScale")
					s *= u and u.Scale or 1
					x = x.Parent
				end
				c.MaxTextSize *= s
			end
		end
	end)
end
_G.hideText = function(name, word)
	each("FilmHide", 3313, name and function()
		local g = pg:FindFirstChild(name)
		for _, d in g and g:GetDescendants() or {} do
			if d:IsA("TextLabel") and string.find(d.ContentText, word, 1, true) then
				d.Visible = false
			end
		end
	end)
end
_G.noBlur = function(on)
	each("FilmNoBlur", 3400, on and function()
		local b = L:FindFirstChild("UIBlur")
		if b then
			b.Enabled = false
		end
	end)
	local b = L:FindFirstChild("UIBlur")
	if b and not on then
		b.Enabled = true
	end
end
_G.noCover = function(on)
	each("FilmNoCover", 3402, on and function()
		local c = pg:FindFirstChild("TravelCover")
		if c then
			c.Enabled = false
		end
	end)
end
_G.freezeLight = function(on)
	if not on then
		return each("FilmFreeze", 0, nil)
	end
	local keep = {}
	local function save(o, list)
		keep[o] = {}
		for _, k in list do
			keep[o][k] = o[k]
		end
	end
	save(L, { "Ambient", "OutdoorAmbient", "Brightness", "ColorShift_Top", "ColorShift_Bottom", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "ExposureCompensation", "ClockTime", "GeographicLatitude", "FogColor", "FogEnd", "FogStart" })
	for _, c in L:GetChildren() do
		if c:IsA("Atmosphere") then
			save(c, { "Density", "Offset", "Color", "Decay", "Glare", "Haze" })
		elseif c:IsA("ColorCorrectionEffect") and c.Name ~= "DS_ImpactFlash" then
			save(c, { "Brightness", "Contrast", "Saturation", "TintColor", "Enabled" })
		elseif c:IsA("BloomEffect") then
			save(c, { "Intensity", "Size", "Threshold", "Enabled" })
		end
	end
	each("FilmFreeze", 3390, function()
		for o, t in keep do
			if o.Parent then
				for k, v in t do
					o[k] = v
				end
			end
		end
	end)
end

---------------------------------------------------------------- 창
_G.scrollTo = function(gui, name, y, sec, delay)
	task.delay(delay or 0, function()
		local l = pg[gui]:FindFirstChild(name, true)
		if l then
			TS:Create(l, TweenInfo.new(sec, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CanvasPosition = Vector2.new(0, y) }):Play()
		end
	end)
end
-- 광장(던전문이 뒤에 보이는 자리)에 서서 창 하나 열기. 녹화에서 창이 열리는 때 ≈ 시작 2.8초
_G.win = function(gui, o)
	o = o or {}
	task.wait(0.4)
	_G.black(true)
	local me, face = V(0, 4, -62), V(3, 4, -40)
	_G.stand(me, face)
	_G.settle()
	_G.stand(me, face)
	_G.soft(0.45, 0.5)
	_G.quiet({ gui, "FilmCursor" })
	_G.fixText(gui)
	local t0, len = os.clock(), o.len or 12
	_G.view(function()
		local k = math.clamp((os.clock() - t0) / (len + 2), 0, 1)
		return CFrame.lookAt(V(5.5 - k, 5.2 + 0.5 * k, -50 + 1.6 * k), V(0.4, 5.4, -62))
	end, 55)
	task.wait(0.8)
	_G.black(false)
	task.wait(0.6)
	local w = if o.open then o.open() else _G.openWin(gui)
	task.wait(0.4)
	_G.cursorTo, _G.cursorSpeed = nil, 8
	_G.cursor(true, 1560, 1950)
	if o.act then
		o.act()
	end
	task.wait(len - 1)
	_G.black(true)
	_G.cursor(false)
	return w
end
return "scene ok"
