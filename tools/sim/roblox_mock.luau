-- 로블록스 흉내(3층 생성기를 통째로 돌려 보는 시험용)
local V2mt = {}
V2mt.__index = function(s, k)
	if k == "Magnitude" then return math.sqrt(s.X * s.X + s.Y * s.Y) end
	if k == "Unit" then local m = math.sqrt(s.X * s.X + s.Y * s.Y) return Vector2.new(s.X / m, s.Y / m) end
	if k == "Dot" then return function(a, b) return a.X * b.X + a.Y * b.Y end end
end
Vector2 = { new = function(x, y) return setmetatable({ X = x, Y = y }, V2mt) end }
Vector2.zero = Vector2.new(0, 0)
V2mt.__add = function(a, b) return Vector2.new(a.X + b.X, a.Y + b.Y) end
V2mt.__sub = function(a, b) return Vector2.new(a.X - b.X, a.Y - b.Y) end
V2mt.__mul = function(a, b) if type(b) == "number" then return Vector2.new(a.X * b, a.Y * b) elseif type(a) == "number" then return Vector2.new(b.X * a, b.Y * a) end return Vector2.new(a.X * b.X, a.Y * b.Y) end
V2mt.__div = function(a, b) return Vector2.new(a.X / b, a.Y / b) end
V2mt.__unm = function(a) return Vector2.new(-a.X, -a.Y) end
local V3mt = {}
V3mt.__index = function(s, k)
	if k == "Magnitude" then return math.sqrt(s.X * s.X + s.Y * s.Y + s.Z * s.Z) end
	if k == "Unit" then local m = math.sqrt(s.X * s.X + s.Y * s.Y + s.Z * s.Z) return Vector3.new(s.X / m, s.Y / m, s.Z / m) end
	if k == "Cross" then return function(a, b) return Vector3.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end end
	if k == "Dot" then return function(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end end
end
Vector3 = { new = function(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V3mt) end }
Vector3.one, Vector3.zero = Vector3.new(1, 1, 1), Vector3.new(0, 0, 0)
V3mt.__add = function(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3mt.__sub = function(a, b) return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3mt.__mul = function(a, b) if type(b) == "number" then return Vector3.new(a.X * b, a.Y * b, a.Z * b) elseif type(a) == "number" then return Vector3.new(b.X * a, b.Y * a, b.Z * a) end return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z) end
V3mt.__div = function(a, b) return Vector3.new(a.X / b, a.Y / b, a.Z / b) end
V3mt.__unm = function(a) return Vector3.new(-a.X, -a.Y, -a.Z) end
-- CFrame: p = 자리, r = 오른쪽·위·뒤 세 벡터
local CFmt = {}
local function mk(p, x, y, z) return setmetatable({ Position = p, xv = x, yv = y, zv = z }, CFmt) end
CFmt.__index = function(s, k) if k == "LookVector" then return -s.zv elseif k == "RightVector" then return s.xv elseif k == "UpVector" then return s.yv end end
local ex, ey, ez = Vector3.new(1, 0, 0), Vector3.new(0, 1, 0), Vector3.new(0, 0, 1)
local function rotv(c, v) return c.xv * v.X + c.yv * v.Y + c.zv * v.Z end
CFmt.__mul = function(a, b)
	if getmetatable(b) == V3mt then return a.Position + rotv(a, b) end
	return mk(a.Position + rotv(a, b.Position), rotv(a, b.xv), rotv(a, b.yv), rotv(a, b.zv))
end
CFrame = {}
CFrame.new = function(x, y, z) if type(x) == "number" then return mk(Vector3.new(x, y, z), ex, ey, ez) end return mk(x or Vector3.zero, ex, ey, ez) end
CFrame.Angles = function(a, b, c)
	local ca, sa, cb, sb, cc, sc = math.cos(a), math.sin(a), math.cos(b), math.sin(b), math.cos(c), math.sin(c)
	local X = mk(Vector3.zero, ex, Vector3.new(0, ca, sa), Vector3.new(0, -sa, ca))
	local Y = mk(Vector3.zero, Vector3.new(cb, 0, -sb), ey, Vector3.new(sb, 0, cb))
	local Z = mk(Vector3.zero, Vector3.new(cc, sc, 0), Vector3.new(-sc, cc, 0), ez)
	return X * Y * Z
end
CFrame.lookAt = function(at, to) local z = (at - to).Unit local x = ey:Cross(z) x = if x.Magnitude < 1e-6 then ex else x.Unit return mk(at, x, z:Cross(x), z) end
CFrame.fromMatrix = function(p, x, y, z) return mk(p, x, y, z or x:Cross(y)) end
local any any = setmetatable({}, { __index = function(_, k) return setmetatable({}, { __index = function(_, q) return q end }) end })
Enum = any
Color3 = {}
local C3 = { __index = function(_, k) if k == "Lerp" then return function(a) return a end end end }
Color3.fromRGB = function(r, g, b) return setmetatable({ r, g, b }, C3) end
Color3.new = Color3.fromRGB
Region3 = { new = function(a, b) return { a, b } end }
task = { wait = function() end, spawn = function(f) f() end, delay = function() end }
Random = { new = function(seed)
	local s = (seed * 7919 + 104729) % 2147483647 if s <= 0 then s = 12345 end
	local r = {}
	function r:raw() s = (s * 48271) % 2147483647 return s / 2147483647 end
	for _ = 1, 5 do r:raw() end
	function r:NextNumber(a, b) local t = r:raw() if a then return a + (b - a) * t end return t end
	function r:NextInteger(a, b) return math.min(b, a + math.floor(r:raw() * (b - a + 1))) end
	return r
end }
local IM = {}
IM.__index = function(s, k)
	if k == "SetAttribute" or k == "Destroy" or k == "AddTag" then return function() end end
	if k == "GetAttribute" or k == "FindFirstChild" then return function() return nil end end
	if k == "GetChildren" or k == "GetDescendants" then return function() return {} end end
end
Instance = { new = function(c) return setmetatable({ ClassName = c }, IM) end }
RaycastParams = { new = function() return {} end }
LAND = nil
OX, OY, OZ = 0, 0, 0
workspace = { Terrain = { WriteVoxels = function() end, SetMaterialColor = function() end }, FindFirstChild = function() return nil end }
workspace.Raycast = function(_, p) return { Position = Vector3.new(p.X, OY + LAND.height(p.X - OX, p.Z - OZ), p.Z) } end
local names = setmetatable({}, { __index = function(_, k) return k end })
script = { Parent = names }
game = { GetService = function(_, n) if n == "Workspace" then return workspace end return setmetatable({ Shared = { Config = names }, AddTag = function() end }, { __index = function() return function() end end }) end }
-- 소품은 이름과 자리만 적음
LOG = {}
local P = { made = 0, FIRE_TAG = "f" }
local part = function(pos) return setmetatable({ Position = pos }, IM) end
P.has = function() return true end
P.place = function(name, cf, parent, scale, tint, o)
	local x, z = cf.Position.X - OX, cf.Position.Z - OZ
	local r = o and (o.block or o.sit) or 0
	local lo, hi = LAND.height(x, z), LAND.height(x, z)
	if r > 1 then for k = 0, 7 do local a = k * math.pi / 4 local h = LAND.height(x + math.cos(a) * r * 0.8, z + math.sin(a) * r * 0.8) lo, hi = math.min(lo, h), math.max(hi, h) end end
	table.insert(LOG, { name, x, cf.Position.Y - OY, z, if type(scale) == "number" then scale elseif scale then scale.X else 1, parent and parent.Name or "?", r, LAND.road(x, z), LAND.edge(x, z), lo, hi, if o and o.solid == false then 0 else 1 })
	P.made += 1
	return { part(cf.Position) }
end
P.trunk = function(pos, r, h, parent) return part(pos) end
P.sit = function(groundAt, p, r)
	local g = groundAt(p) local y = g.Y
	if r > 1 then for k = 0, 3 do local a = k * math.pi / 2 + 0.6 y = math.min(y, groundAt(p + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)).Y) end end
	return Vector3.new(g.X, math.max(y, g.Y - 2.5), g.Z)
end
P.face = function(at, dir) local d = Vector3.new(dir.X, 0, dir.Z) return CFrame.lookAt(at, at + (if d.Magnitude > 0.01 then d else Vector3.new(0, 0, -1))) end
P.yaw = function(at, a) return CFrame.new(at) * CFrame.Angles(0, a, 0) end
P.fire = function(pos, parent, kind) table.insert(LOG, { "불:" .. kind, pos.X - OX, pos.Y - OY, pos.Z - OZ, 1, parent and parent.Name or "?", 0, 0, 0, 0, 0, 0 }) return part(pos) end
P.gleam = function() end
P.puddle = function() return true end
MODS = { Floor2Props = P, SolidGround = { wall = function() end, rect = function() end } }
