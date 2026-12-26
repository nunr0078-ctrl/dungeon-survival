-- 애초에 빠질 수 없게(12-24 사용자 「되돌리는 게 아니라 아예 안 빠지게 해야 할 거 아니야」)
--   까닭 셋: ① 로블록스 부품은 한 변이 2048 까지라 더 큰 땅은 말없이 잘림(7층 대륙 양 끝 66칸이 비어 있었음) → tiles 로 나눠 깔기
--           ② 섬·원판의 가장자리에 막는 것이 없음 → ring · rect 로 보이지 않는 벽, bed 로 얕은 바닥
--           ③ 순간이동한 곳의 땅이 내 화면에 아직 안 들어옴 → under(늘 들어와 있는 밑판) + client/TravelCover 가 땅이 올 때까지 붙잡음
--   새 층을 만들면: 가장자리는 꼭 ring/rect, 2000 넘는 판은 tiles, 층마다 under 하나. 다 만든 뒤 tools/floor_flood.luau 로 구멍 0 확인
local Workspace = game:GetService("Workspace")

local SG = {}
SG.MAX = 2000
SG.UNDER = "SolidGround"
local V3 = Vector3.new

local function solid(parent: Instance, name: string, cf: CFrame, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, true, false, false, false
	p.Transparency = 1
	p.Size, p.CFrame = size, cf
	p.Parent = parent
	return p
end

-- 큰 판을 2000 이하로 나눔 → { { cf, size } }
function SG.tiles(cf: CFrame, size: Vector3): { { any } }
	local out = {}
	local nx, ny, nz = math.ceil(size.X / SG.MAX), math.ceil(size.Y / SG.MAX), math.ceil(size.Z / SG.MAX)
	local s = V3(size.X / nx, size.Y / ny, size.Z / nz)
	for i = 0, nx - 1 do
		for j = 0, ny - 1 do
			for k = 0, nz - 1 do
				table.insert(out, { cf * CFrame.new((i + 0.5) * s.X - size.X / 2, (j + 0.5) * s.Y - size.Y / 2, (k + 0.5) * s.Z - size.Z / 2), s })
			end
		end
	end
	return out
end

-- 둥근 울타리: 안쪽 면이 반지름 r. gapAt(각도)·gapHalf 를 주면 그 자리만 트임(길이 이어지는 곳)
function SG.ring(parent: Instance, c: Vector3, r: number, y0: number, y1: number, gapAt: number?, gapHalf: number?)
	local from, arc = (gapAt or 0) + (gapHalf or 0), math.pi * 2 - (gapHalf or 0) * 2
	local n = math.max(24, math.floor(r / 2.5))
	local step = arc / n
	local len = 2 * (r + 4) * math.tan(step / 2) + 0.5
	for k = 0, n - 1 do
		local a = from + (k + 0.5) * step
		local p = V3(c.X + math.cos(a) * (r + 2), (y0 + y1) / 2, c.Z + math.sin(a) * (r + 2)) -- 두께 4
		solid(parent, "SafeWall", CFrame.lookAt(p, V3(c.X, p.Y, c.Z)), V3(len, y1 - y0, 4))
	end
end

-- 네모 울타리: 안쪽 면이 c ± (hx, hz)
function SG.rect(parent: Instance, c: Vector3, hx: number, hz: number, y0: number, y1: number)
	local y, h = (y0 + y1) / 2, y1 - y0
	for _, d in { { hx + 2, 0, 4, hz * 2 + 8 }, { -hx - 2, 0, 4, hz * 2 + 8 }, { 0, hz + 2, hx * 2 + 8, 4 }, { 0, -hz - 2, hx * 2 + 8, 4 } } do
		for _, t in SG.tiles(CFrame.new(c.X + d[1], y, c.Z + d[2]), V3(d[3], h, d[4])) do
			solid(parent, "SafeWall", t[1], t[2])
		end
	end
end

-- 벽 한 장: a → b
function SG.wall(parent: Instance, a: Vector3, b: Vector3, y0: number, y1: number)
	local m = V3((a.X + b.X) / 2, (y0 + y1) / 2, (a.Z + b.Z) / 2)
	solid(parent, "SafeWall", CFrame.lookAt(m, V3(b.X, m.Y, b.Z)), V3(2, y1 - y0, V3(b.X - a.X, 0, b.Z - a.Z).Magnitude))
end

-- 물 밑 바닥(진짜 땅처럼 딛는 곳): 윗면 높이 top
function SG.bed(parent: Instance, c: Vector3, r: number, top: number)
	local p = solid(parent, "SafeBed", CFrame.new(c.X, top - 4, c.Z) * CFrame.Angles(0, 0, math.pi / 2), V3(8, r * 2, r * 2))
	p.Shape = Enum.PartType.Cylinder
	p.CanQuery = true
end
function SG.bedBox(parent: Instance, cf: CFrame, size: Vector3)
	for _, t in SG.tiles(cf, size) do
		solid(parent, "SafeBed", t[1], t[2]).CanQuery = true
	end
end

-- 층 밑판: 스트리밍과 상관없이 늘 들어와 있는 두꺼운 판. 땅이 늦게 들어와도 끝없이 떨어지지 않는다
local model: Model? = nil
function SG.under(c: Vector3, sx: number, sz: number, top: number)
	if not model then
		local m = Instance.new("Model")
		m.Name = SG.UNDER
		m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		m.Parent = Workspace
		model = m
	end
	for _, t in SG.tiles(CFrame.new(c.X, top - 20, c.Z), V3(sx, 40, sz)) do
		solid(model :: Model, SG.UNDER, t[1], t[2])
	end
end

-- 층마다 밑판. 윗면은 그 층 땅의 맨 아래(지형 바닥)보다 살짝 밑 — 평소엔 아무도 닿지 않는다
function SG.start()
	local C = game:GetService("ReplicatedStorage").Shared.Config
	local F1, F2, F3, F5, F6, F7, F8, F9, F10 = require(C.Floor1), require(C.Floor2), require(C.Floor3), require(C.Floor5), require(C.Floor6), require(C.Floor7), require(C.Floor8), require(C.Floor9), require(C.Floor10)
	local function lay(o: Vector3, sx: number, sz: number, dy: number)
		SG.under(o, sx, sz, o.Y + dy)
	end
	lay(Vector3.zero, 1160, 1160, -4.2) -- 마을
	lay(F1.ORIGIN, F1.halfSize() * 2 + 80, F1.halfSize() * 2 + 80, -12.2)
	for _, r in F2.REGIONS do
		lay(r.origin, 900, 1000, -12.2)
	end
	lay(F3.ORIGIN, F3.RADIUS * 2 + 260, F3.RADIUS * 2 + 260, -12.2)
	lay(F5.ORIGIN, F5.HALF * 2 + 160, F5.HALF * 2 + 160, F5.ABYSS_Y - 1.6) -- 낭떠러지 밑의 용암 · 어둠 바로 아래: 떨어져도 여기 서고, 곧 가까운 끝으로 올려 보냄(Floor5Service)
	lay(F5.MIRROR.ORIGIN, F5.MIRROR.HALF * 2 + 160, F5.MIRROR.HALF * 2 + 160, -72) -- 벽돌집 지하실(-44)보다 아래
	lay(F6.ORIGIN, F6.SEA_HALF * 2, F6.SEA_HALF * 2, -30)
	local D, I = F7.DARK_BOX, F7.ICE_BOX
	lay(F7.DARK + V3((D.x0 + D.x1) / 2, 0, (D.z0 + D.z1) / 2), D.x1 - D.x0 + 40, D.z1 - D.z0 + 40, -75)
	lay(F7.ICE + V3((I.x0 + I.x1) / 2, 0, (I.z0 + I.z1) / 2), I.x1 - I.x0 + 40, I.z1 - I.z0 + 40, -F7.EYE_SHAPE.depth - 75)
	lay(F8.ORIGIN, F8.FIELD_R * 2 + 200, F8.FIELD_R * 2 + 200, -30)
	lay(F9.ORIGIN, F9.BOX.hx * 2 + 60, F9.BOX.hz * 2 + 60, -75)
	lay(F10.ORIGIN, F10.R * 2 + 100, F10.R * 2 + 100, -75)
end

return SG
