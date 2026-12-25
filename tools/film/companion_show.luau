-- 영혼수·정령 보기(플레이 중 Client 에서 한 번 실행): 빈 방 + 가짜 영혼수. _G.cs.mk("wolf") → _G.cs.run(부품, 길, 빠르기) …  서버 없이 모습만 봄(CompanionFx.fake)
--   방 = 흰 방("white") 또는 어두운 방("dark", 던전 밝기에 가까움). 카메라 _G.cs.cam(자리, 볼 곳) · 따라가기 _G.cs.follow(부품, 옆으로, 위, 뒤)
local Players, RunService, Lighting = game:GetService("Players"), game:GetService("RunService"), game:GetService("Lighting")
local me = Players.LocalPlayer
local C = require(me.PlayerScripts.Client.CompanionFx)
C.start()
local S = { C = C, O = Vector3.new(0, 6000, 0), list = {} }
_G.cs = S
local old = workspace:FindFirstChild("CsRoom")
if old then
	old:Destroy()
end
local room = Instance.new("Folder")
room.Name = "CsRoom"
room.Parent = workspace
local parts = {}
local function slab(size, pos)
	local p = Instance.new("Part")
	p.Anchored, p.Size, p.CFrame, p.Material, p.CastShadow, p.TopSurface = true, size, CFrame.new(S.O + pos), Enum.Material.SmoothPlastic, false, Enum.SurfaceType.Smooth
	p.Parent = room
	table.insert(parts, p)
	return p
end
slab(Vector3.new(400, 2, 400), Vector3.new(0, -1, 0))
for _, w in { { 400, 90, 2, 0, 200 }, { 400, 90, 2, 0, -200 }, { 2, 90, 400, 200, 0 }, { 2, 90, 400, -200, 0 } } do
	slab(Vector3.new(w[1], w[2], w[3]), Vector3.new(w[4], 45, w[5]))
end
local keep = {}
function S.room(kind)
	local dark = kind ~= "white"
	for _, p in parts do
		p.Color = if dark then Color3.fromRGB(58, 58, 66) else Color3.new(1, 1, 1)
		p.Material = if dark then Enum.Material.Slate else Enum.Material.SmoothPlastic
	end
	for _, e in Lighting:GetChildren() do
		if e:IsA("Atmosphere") or e:IsA("Clouds") or e:IsA("ColorCorrectionEffect") or e:IsA("DepthOfFieldEffect") or e:IsA("SunRaysEffect") then
			table.insert(keep, e)
			e.Parent = nil
		end
	end
	RunService:UnbindFromRenderStep("CsLight")
	RunService:BindToRenderStep("CsLight", Enum.RenderPriority.Last.Value + 40, function()
		Lighting.Ambient = if dark then Color3.fromRGB(74, 78, 92) else Color3.fromRGB(150, 150, 150)
		Lighting.OutdoorAmbient = if dark then Color3.fromRGB(74, 78, 92) else Color3.fromRGB(170, 170, 170)
		Lighting.Brightness, Lighting.ClockTime, Lighting.FogEnd, Lighting.FogStart, Lighting.ExposureCompensation = if dark then 0.6 else 2, 13, 1e6, 1e6, 0
	end)
end
local view
RunService:UnbindFromRenderStep("CsCam")
RunService:BindToRenderStep("CsCam", Enum.RenderPriority.Last.Value + 50, function()
	if view then
		local c = workspace.CurrentCamera
		c.CameraType = Enum.CameraType.Scriptable
		c.FieldOfView = S.fov or 50
		c.CFrame = view()
	end
end)
function S.cam(from, to)
	view = function()
		return CFrame.lookAt(S.O + from, S.O + to)
	end
end
function S.follow(p, side, up, back, aim)
	local at
	view = function()
		local o = C.get(p)
		local pos = if o then o.pos else p.Position
		at = if at then at:Lerp(pos, 0.25) else pos
		local f = p.CFrame.LookVector
		f = Vector3.new(f.X, 0, f.Z).Unit
		S.dir = if S.dir then S.dir:Lerp(f, 0.06).Unit else f
		local r = Vector3.new(-S.dir.Z, 0, S.dir.X)
		return CFrame.lookAt(at + r * side + Vector3.new(0, up, 0) - S.dir * back, at + Vector3.new(0, aim or 1.8, 0))
	end
end
function S.mk(kind, pos, el, greater, yaw)
	local y = if kind == "hawk" then 6 elseif kind == "spirit" then 3.2 else 0
	local p = C.fake(kind, CFrame.new(S.O + (pos or Vector3.zero) + Vector3.new(0, y, 0)) * CFrame.Angles(0, math.rad(yaw or 0), 0), el, greater)
	table.insert(S.list, p)
	return p
end
function S.clear()
	for _, p in S.list do
		p:Destroy()
	end
	S.list = {}
end
-- 길: 점들을 지나는 매끈한 길을 빠르기대로(점마다 { 자리, 빠르기 })
function S.run(p, pts, done)
	task.spawn(function()
		local y = p.Position.Y
		local pos, i, v = p.Position, 1, 0
		while p.Parent and i <= #pts do
			local dt = task.wait()
			local to = S.O + pts[i][1]
			to = Vector3.new(to.X, y, to.Z)
			local d = to - pos
			v += (pts[i][2] - v) * math.min(1, dt * 3)
			if d.Magnitude < math.max(0.4, v * dt * 1.5) then
				i += 1
				continue
			end
			local look = p.CFrame.LookVector:Lerp(d.Unit, math.min(1, dt * 6))
			look = Vector3.new(look.X, 0, look.Z).Unit
			pos += look * v * dt
			p.CFrame = CFrame.lookAt(pos, pos + look)
		end
		if done then
			done()
		end
	end)
end
function S.circle(p, c, r, v, turns, dir)
	task.spawn(function()
		local y = p.Position.Y
		local a, sp = math.atan2(p.Position.Z - (S.O + c).Z, p.Position.X - (S.O + c).X), 0
		local go = 0
		while p.Parent and go < (turns or 1) * math.pi * 2 do
			local dt = task.wait()
			sp += (v - sp) * math.min(1, dt * 2)
			local w = sp / r * dt
			a += w * (dir or 1)
			go += w
			local pos = S.O + c + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			pos = Vector3.new(pos.X, y, pos.Z)
			local t = Vector3.new(-math.sin(a), 0, math.cos(a)) * (dir or 1)
			p.CFrame = CFrame.lookAt(pos, pos + t)
		end
	end)
end
function S.hit(p, pos)
	p:SetAttribute("AtkPos", S.O + pos)
	p:SetAttribute("Atk", (p:GetAttribute("Atk") or 0) + 1)
end
return "ready"
