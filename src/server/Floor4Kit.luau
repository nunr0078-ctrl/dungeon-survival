-- 4층 부품 · 소품 놓기 도구(12-25, 시안 assets/floor4/4층_시안_*.jpg)
--   벽 · 바닥 = 그림을 바른 네모 부품(MaterialService 의 F4_*, tools/floor4_tiles.py → floor4_mats.luau). 그림은 면의 왼쪽 위에서 시작하고 Color 로 물든다
--   그 앞에 서는 것 = ServerStorage.DungeonKit.Props (tools/floor4_props.py 직접 만든 것 · floor4_tripo.py 트리포 여섯 · 앞 층 것)
--   움직이는 것은 서버가 자리 · 시각만 정하고 모양은 client/Floor4Fx 가 그린다(꼬리표 F4Move · F4Axe · F4Spin · F4Arrow · F4Glass)
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Props = require(script.Parent.Floor2Props)
local SolidGround = require(script.Parent.SolidGround)

local K = {}
local V3, rgb = Vector3.new, Color3.fromRGB
local M = Enum.Material
K.Props = Props

-- 이름 = { 그림, 색 }. 구워 둔 소품(Body 그림)과 밝기가 맞게 재어 정한 색
K.MAT = {
	Wall = { "F4_Wall", rgb(130, 138, 135) },
	WallDark = { "F4_Wall", rgb(80, 86, 86) },
	Floor = { "F4_Floor", rgb(124, 126, 124) },
	Ceil = { "F4_Floor", rgb(128, 130, 134) },
	Pale = { "F4_Pale", rgb(158, 164, 164) },
	PaleFloor = { "F4_PaleFloor", rgb(168, 168, 164) },
	Maze = { "F4_Maze", rgb(104, 116, 116) },
	MazeFloor = { "F4_MazeFloor", rgb(108, 120, 120) },
	Brick = { "F4_Brick", rgb(116, 123, 130) }, -- 붉은 기를 눌러야 횃불 아래에서 갈색 벽돌로 보임(그대로면 주황으로 탐)
	BrickDark = { "F4_Brick", rgb(68, 68, 72) },
	BrickFloor = { "F4_BrickFloor", rgb(112, 123, 130) },
	Arena = { "F4_Arena", rgb(150, 152, 156) },
	ArenaDark = { "F4_Arena", rgb(98, 94, 102) },
	Sand = { "F4_Sand", rgb(168, 180, 220) }, -- 그림이 노래서 푸른 쪽으로 눌러야 시안의 흐린 모래색이 됨
	Tally = { "F4_Tally", rgb(114, 120, 122) },
	Cellar = { "F5_Brick", rgb(124, 124, 120) }, -- 5층 벽돌집 지하실: 같은 벽돌 그림을 잘게(tools/floor5_mats.luau)
	CellarFloor = { "F5_BrickFloor", rgb(118, 118, 114) },
}
K.BLACK = rgb(0, 0, 0)

local function base(parent: Instance, name: string, size: Vector3, cf: CFrame): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanTouch, p.CastShadow = true, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame = size, cf
	p.Parent = parent
	return p
end

-- 그림 바른 네모. o = { color, collide = false, name, shadow }
function K.block(parent: Instance, mat: string, size: Vector3, cf: CFrame, o: any?): Part
	local d = K.MAT[mat]
	local p = base(parent, (o and o.name) or mat, size, cf)
	p.Material = if mat == "Sand" then M.Sand else M.Slate
	p.MaterialVariant = d[1]
	p.Color = (o and o.color) or d[2]
	p.CanCollide = not (o and o.collide == false)
	p.CastShadow = (o and o.shadow) == true
	return p
end

-- 새까만 판(빛을 안 받음): 끝이 안 보이는 어둠
function K.dark(parent: Instance, size: Vector3, cf: CFrame, collide: boolean?): Part
	local p = base(parent, "Dark", size, cf)
	p.Material, p.Color, p.CanCollide, p.CanQuery = M.Neon, K.BLACK, collide == true, collide == true
	return p
end

-- 보이지 않는 막이
function K.solid(parent: Instance, size: Vector3, cf: CFrame, cam: boolean?): Part
	local p = base(parent, "Solid", size, cf)
	p.Transparency = 1
	if cam then
		p:SetAttribute("CamBlock", true)
	end
	return p
end
function K.disc(parent: Instance, c: Vector3, r: number, thick: number): Part -- 딛는 둥근 판(윗면 = c.Y)
	local p = K.solid(parent, V3(thick, r * 2, r * 2), CFrame.new(c - V3(0, thick / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2))
	p.Shape = Enum.PartType.Cylinder
	return p
end
K.ring, K.wall = SolidGround.ring, SolidGround.wall

function K.prop(name: string, cf: CFrame, parent: Instance, scale: any?, o: any?): { BasePart }
	return Props.place(name, cf, parent, scale, o and o.tint, o)
end
K.yaw, K.face, K.gleam = Props.yaw, Props.face, Props.gleam

-- 불: kind = soul(공중의 푸른 불꽃) · soulv(보라) · torch · basket · grate(바닥 창살) · vent(벽 구멍) · ember · candle
--   near = 이 안에 들어와야 타오름, lum = 둘레를 비추는 빛의 배수, tone = 그 빛의 색
function K.fire(pos: Vector3, parent: Instance, kind: string, size: number?, near: number?, lum: number?, tone: Color3?): BasePart
	local p = Props.fire(pos, parent, kind, size)
	p:SetAttribute("Near", near)
	p:SetAttribute("L", lum)
	p:SetAttribute("LC", tone)
	return p
end

---------------------------------------------------------------- 움직임(내 화면이 그림, 다 움직인 자리는 서버가 적어 둠)
-- how = { hinge = CFrame(돌쩌귀), axis = 축(돌쩌귀 기준), angle = 도, slide = 옮길 만큼, dur, ease = "Bounce" | "Quad" …, dir = "In" | "Out", delay }
local function movedTo(from: CFrame, how): CFrame
	local cf = from
	if how.hinge then
		cf = how.hinge * CFrame.fromAxisAngle(how.axis or Vector3.yAxis, math.rad(how.angle)) * how.hinge:Inverse() * cf
	end
	return if how.slide then cf + how.slide else cf
end
function K.move(parts: { BasePart }, how: any)
	local t0 = Workspace:GetServerTimeNow() + (how.delay or 0) + 0.06
	for _, p in parts do
		p:SetAttribute("MvFrom", p.CFrame)
		p:SetAttribute("MvHinge", how.hinge)
		p:SetAttribute("MvAxis", how.axis or Vector3.yAxis)
		p:SetAttribute("MvAngle", how.angle or 0)
		p:SetAttribute("MvSlide", how.slide or Vector3.zero)
		p:SetAttribute("MvDur", how.dur or 1)
		p:SetAttribute("MvEase", (how.ease or "Quad") .. "." .. (how.dir or "InOut"))
		p:SetAttribute("MvAt", t0) -- 이것이 바뀌면 움직이기 시작
		CollectionService:AddTag(p, "F4Move")
	end
	task.delay((how.delay or 0) + (how.dur or 1) + 0.2, function()
		for _, p in parts do
			if p.Parent and p:GetAttribute("MvAt") == t0 then
				p.CFrame = movedTo(p:GetAttribute("MvFrom") :: CFrame, how)
			end
		end
	end)
end

-- 늘 도는 것(운명의 바퀴 · 떠 있는 보석): speed = 도/초, bob = 오르내리는 높이
function K.spin(parts: { BasePart }, center: CFrame, speed: number, bob: number?)
	for _, p in parts do
		p:SetAttribute("SpFrom", p.CFrame)
		p:SetAttribute("SpC", center)
		p:SetAttribute("SpV", speed)
		p:SetAttribute("SpBob", bob or 0)
		CollectionService:AddTag(p, "F4Spin")
	end
end

---------------------------------------------------------------- 문 위 · 비석의 빛(평소엔 어두운 홈, 켜지면 빛남)
K.SHUT = rgb(38, 38, 44)
function K.glow(p: BasePart?, color: Color3?)
	if not p then
		return
	end
	if color then
		p.Material, p.Color = M.Neon, color
	else
		p.Material, p.Color = M.Slate, K.SHUT
	end
end
function K.find(parts: { BasePart }, suffix: string): BasePart?
	for _, p in parts do
		if string.sub(p.Name, -#suffix) == suffix then
			return p
		end
	end
	return nil
end

function K.light(parent: Instance, pos: Vector3, color: Color3, range: number, bright: number): BasePart
	local p = base(parent, "Gleam", Vector3.one, CFrame.new(pos))
	p.Transparency, p.CanCollide, p.CanQuery = 1, false, false
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright, false
	l.Parent = p
	return p
end

function K.prompt(parent: Instance, action: string, object: string, dist: number, hold: number): ProximityPrompt
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText, pr.ObjectText = action, object
	pr.MaxActivationDistance, pr.HoldDuration = dist, hold
	pr.RequiresLineOfSight = false
	pr.Parent = parent
	return pr
end

return K
