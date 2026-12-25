-- 4층 히든 필드 셋을 짓는다(12-25 새로 씀, 시안 assets/floor4/4층_시안_4 · 5 의 자리 11~19). 싸움 · 보상은 Floor4Hidden
--   라르카즈의 미로(원작): 일정 간격 횃불의 일자 통로 · 들어서면 횃불이 한꺼번에 켜지는 숨은 석실 둘(바포메트 · 아르고스) · 한가운데 육각형 보스방(세 입구에 쇠창살) · 돌문 안쪽 토굴의 붉은 보석
--   망각의 투기장 · 뒤집힌 정원(설계)
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Floor4 = require(ReplicatedStorage.Shared.Config.Floor4)
local GridMaze = require(script.Parent.GridMaze)
local K = require(script.Parent.Floor4Kit)
local Gen = require(script.Parent.Floor4Generator)

local Fields = {}
local V3, rgb = Vector3.new, Color3.fromRGB
local UP = Vector3.yAxis
local TAU = math.pi * 2
local wallCF, holedWall = Gen.wallCF, Gen.holedWall

local function fieldBase(slot: number): Vector3
	return Floor4.slotOrigin(slot) + V3(0, 0, Floor4.HIDDEN_Z)
end
local function folder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end
local function dirOf(deg: number): (Vector3, Vector3) -- 북쪽 0, 시계 방향 → 바깥쪽, 오른쪽
	local a = math.rad(deg)
	return V3(math.sin(a), 0, -math.cos(a)), V3(math.cos(a), 0, math.sin(a))
end

-- 벽 횃불: 벽 면에 붙은 자리(cf 앞 = 방 안쪽, 높이 = 받침 밑). 불은 나중에 켤 수 있게 자리만 돌려줌
local TORCH_S = 0.76 -- 쇠 받침이 사람 키를 넘지 않게(시안: 불꽃까지 사람 키의 1.3 배쯤)
local function torchAt(cf: CFrame, parent: Instance): Vector3
	K.prop("TorchIron", cf, parent, TORCH_S)
	return (cf * CFrame.new(0, 4.9 * TORCH_S, -2.1 * TORCH_S)).Position
end

---------------------------------------------------------------- 라르카즈의 미로(자리 11~16)
local TORCH = rgb(255, 206, 158) -- 횃불이 비추는 빛(더 붉으면 벽돌이 온통 주황)
local CELL, MH, HH = 30, 30, 40 -- 칸 · 통로 높이 · 보스방 높이
local HEX, APO = 52, 45.03 -- 육각형 보스방: 꼭짓점까지 · 벽까지
Fields.LARKAZ = { cols = 9, rows = 9, cell = CELL }

function Fields.larkaz(slot: number, rng: Random): any
	local base = fieldBase(slot)
	local C, N = 9, 9
	local half = C * CELL / 2
	local model = Instance.new("Model")
	model.Name = "Larkaz"
	local shell, decor = folder(model, "Shell"), folder(model, "Decor")
	local grid = GridMaze.new(C, N, CELL, base)
	grid:block(3, 2, 5, 6) -- 한가운데: 보스방과 토굴
	grid:carve(rng, 5, N, 0.16)
	-- 보스방으로 드는 세 입구(서 · 동 · 남)와 그 안에서 다닐 수 있는 칸
	grid.v[3][4], grid.v[8][4], grid.h[5][8] = false, false, false
	for _, l in { { 3, 4, 1, 0 }, { 6, 4, 1, 0 }, { 4, 4, 1, 0 }, { 5, 4, 1, 0 }, { 4, 5, 1, 0 }, { 5, 5, 1, 0 }, { 4, 4, 0, 1 }, { 5, 4, 0, 1 }, { 6, 4, 0, 1 }, { 5, 5, 0, 1 }, { 5, 6, 0, 1 } } do
		grid:setOpen(l[1], l[2], l[3], l[4])
	end
	for c = 4, 6 do -- 들어온 석실과 이어진 데
		grid.h[c][N + 1] = false
	end
	-- 숨은 석실 둘: 서쪽 바깥 · 동쪽 바깥
	local rooms = {
		{ side = -1, row = rng:NextInteger(3, 7), kind = "Baphomet" },
		{ side = 1, row = rng:NextInteger(3, 7), kind = "Argos" },
	}
	if rng:NextNumber() < 0.5 then
		rooms[1].kind, rooms[2].kind = rooms[2].kind, rooms[1].kind
	end
	local doorKeys = {}
	for _, r in rooms do
		r.key = if r.side < 0 then string.format("v:1:%d", r.row) else string.format("v:%d:%d", C + 1, r.row)
		r.cell = { if r.side < 0 then 1 else C, r.row }
		doorKeys[r.key] = r
	end
	-- 숨은 공간(탐색꾼만 찾음): 바깥 벽에 붙은 막다른 칸
	local pockets, pocketKeys = {}, {}
	for r = 1, N do
		for _, c in { 1, C } do
			local room = rooms[if c == 1 then 1 else 2]
			if #pockets < 3 and math.abs(r - room.row) >= 2 and grid:isDeadEnd(c, r) and rng:NextNumber() < 0.85 then
				local key = if c == 1 then string.format("v:1:%d", r) else string.format("v:%d:%d", C + 1, r)
				local pk = { c = c, r = r, key = key }
				table.insert(pockets, pk)
				pocketKeys[key] = pk
			end
		end
	end

	-- 바닥 하나, 천장은 통로(30)와 보스방 자리(40)를 따로
	K.block(shell, "BrickFloor", V3(half * 2 + 130, 4, half * 2 + 60), CFrame.new(base + V3(0, -2, 27)))
	local function lid(x0: number, x1: number, z0: number, z1: number, y: number)
		K.block(shell, "BrickDark", V3(x1 - x0, 3, z1 - z0), CFrame.new(base + V3((x0 + x1) / 2, y + 1.5, (z0 + z1) / 2)))
	end
	lid(-137, 137, -137, -105, MH)
	lid(-137, -75, -105, 75, MH)
	lid(75, 137, -105, 75, MH)
	lid(-137, 137, 75, 137, MH)
	lid(-76, 76, -106, 76, HH)
	for _, e in { { 0, -105, 150, 3 }, { 0, 75, 150, 3 }, { -75, -15, 3, 180 }, { 75, -15, 3, 180 } } do -- 두 천장 사이 턱
		K.block(shell, "BrickDark", V3(e[3], HH - MH, e[4]), CFrame.new(base + V3(e[1], (HH + MH) / 2, e[2])))
	end

	-- 벽
	local T = 3
	local walls = grid:build(MH, T, function(cf: CFrame, size: Vector3, key: string)
		local d = doorKeys[key]
		if d then -- 숨은 석실로 드는 어두운 문
			local foot = CFrame.lookAt(cf.Position - V3(d.side * T / 2, MH / 2, 0), cf.Position - V3(d.side * 9, MH / 2, 0))
			holedWall(shell, "Brick", function(u, v, w)
				return foot * CFrame.new(-u, v, w)
			end, size.Z / 2, MH, { 10.4, 15.2 }, T)
			K.prop("HiddenFrame", foot * CFrame.new(0, 0, T / 2), shell)
			for _, s in { -1, 1 } do
				K.solid(shell, V3(2.6, 15, 4.4), foot * CFrame.new(s * 6.4, 7.5, T / 2))
			end
			return nil
		end
		return K.block(shell, "Brick", size, cf)
	end)
	grid:join(walls, pocketKeys) -- 숨은 공간 벽은 따로 열리니 그대로

	-- 일정 간격 횃불(원작): 곧은 통로 칸마다 마주 선 벽기둥과 돌 아치
	local function pier(face: Vector3, look: Vector3, lit: boolean)
		local cf = CFrame.lookAt(face, face + look)
		K.prop("TorchPier", cf, decor)
		if lit then
			K.fire(torchAt(cf * CFrame.new(0, 7.2, -3.4), decor), decor, "torch", 0.84, 130, 0.58, TORCH)
		end
	end
	local n = 0
	for c = 1, C do
		for r = 1, N do
			if grid.skip[c * 100 + r] then
				continue
			end
			local p = grid:cellPos(c, r)
			local e, w, no, so = grid:open(c, r, 1, 0), grid:open(c, r, -1, 0), grid:open(c, r, 0, -1), grid:open(c, r, 0, 1)
			local gap = CELL / 2 - T / 2
			n += 1
			if not e and not w and not doorKeys[string.format("v:%d:%d", c, r)] and not doorKeys[string.format("v:%d:%d", c + 1, r)] and not pocketKeys[string.format("v:%d:%d", c, r)] and not pocketKeys[string.format("v:%d:%d", c + 1, r)] then
				pier(p + V3(gap, 0, 0), V3(-1, 0, 0), true)
				pier(p - V3(gap, 0, 0), V3(1, 0, 0), n % 2 == 0)
				K.prop("BrickRib", CFrame.new(p + V3(0, 19, 0)), decor)
			elseif not no and not so and r < N then
				pier(p + V3(0, 0, gap), V3(0, 0, -1), n % 2 == 0)
				pier(p - V3(0, 0, gap), V3(0, 0, 1), true)
				K.prop("BrickRib", CFrame.new(p + V3(0, 19, 0)) * CFrame.Angles(0, math.pi / 2, 0), decor)
			else -- 꺾이는 데 · 막다른 데: 벽 한 곳에만
				for _, d in { { no, V3(0, 0, 1) }, { so, V3(0, 0, -1) }, { e, V3(-1, 0, 0) }, { w, V3(1, 0, 0) } } do
					local look = d[2] :: Vector3
					local key = if look.X == 0 then string.format("h:%d:%d", c, if look.Z > 0 then r else r + 1) else string.format("v:%d:%d", if look.X > 0 then c else c + 1, r)
					if not d[1] and walls[key] and not pocketKeys[key] then
						pier(p - look * gap, look, true)
						break
					end
				end
			end
		end
	end

	-- 숨은 공간: 벽 너머 새까만 방
	for _, pk in pockets do
		pk.wall = walls[pk.key]
		local dir = if pk.c == 1 then -1 else 1
		pk.center = grid:cellPos(pk.c, pk.r) + V3(dir * (CELL / 2 + 11), 0, 0)
		for _, d in { V3(0, 0, 1), V3(0, 0, -1), V3(dir, 0, 0) } do
			K.block(shell, "BrickDark", if d.X ~= 0 then V3(2, 20, 22) else V3(20, 20, 2), CFrame.new(pk.center + d * 10.5 + V3(0, 10, 0)))
		end
		K.block(shell, "BrickDark", V3(22, 2, 24), CFrame.new(pk.center + V3(0, 21, 0)))
		pk.dark = K.dark(shell, V3(18, 18, 18), CFrame.new(pk.center + V3(0, 9.5, 0)))
		pk.dark.Transparency = 0.04
	end

	-- 숨은 석실 둘
	local RS = 28
	for _, r in rooms do
		local rc = V3(base.X + r.side * (half + T / 2 + RS), base.Y, grid:cellPos(1, r.row).Z)
		r.center = rc
		local out = V3(r.side, 0, 0)
		r.out = out
		for _, d in { out, V3(0, 0, 1), V3(0, 0, -1) } do
			K.block(shell, "Brick", if d.X ~= 0 then V3(3, 28, RS * 2 + 6) else V3(RS * 2, 28, 3), CFrame.new(rc + d * (RS + 1.5) + V3(0, 14, 0)))
		end
		K.block(shell, "BrickDark", V3(RS * 2 + 3, 3, RS * 2 + 6), CFrame.new(rc + V3(r.side * 1.5, 29.5, 0)))
		r.circle = K.find(K.prop("CircleStone", CFrame.new(rc) * CFrame.Angles(0, 0.3, 0), decor), ".Glow")
		K.glow(r.circle, nil)
		K.disc(decor, rc + V3(0, 0.45, 0), 14, 1)
		r.torches = {}
		for _, d in { V3(0, 0, 1), V3(0, 0, -1) } do
			for _, s in { -1, 1 } do
				table.insert(r.torches, torchAt(CFrame.lookAt(rc + d * RS + V3(s * 15, 8, 0), rc + V3(s * 15, 8, 0)), decor))
			end
		end
		for _, s in { -1, 1 } do
			table.insert(r.torches, torchAt(CFrame.lookAt(rc + out * RS + V3(0, 8, s * 17), rc + V3(0, 8, s * 17)), decor))
		end
		local back = rc + out * (RS - 5)
		if r.kind == "Baphomet" then -- 염소 머리 장대
			K.prop("GoatPoleFoot", K.face(back, -out), decor, 1.1)
			K.prop("GoatPole", K.face(back + V3(0, 5.2, 0), -out), decor, 1.1)
			K.prop("SkullHeap", K.yaw(rc + out * 18 + V3(0, 0, 21), 1.2), decor, 0.9)
			K.prop("SkullHeap", K.yaw(rc + out * 20 + V3(0, 0, -20), 4), decor, 1.05)
			K.prop("SkullHeap", K.yaw(rc - out * 21 + V3(0, 0, 21), 2.6), decor, 0.8)
			r.map = CFrame.lookAt(rc + out * (RS - 1.2) + V3(0, 9, -11), rc + V3(0, 9, -11))
		else -- 벽을 덮은 해골 산
			K.prop("SkullMount", K.face(back - out * 3, -out), decor)
			K.prop("SkullMount", K.face(back + V3(0, 0, 17), -out), decor, V3(0.9, 0.72, 0.9))
			K.prop("SkullMount", K.face(back + V3(0, 0, -17), -out), decor, V3(0.85, 0.8, 0.9))
			K.prop("SkullHeap", K.yaw(rc - out * 20 + V3(0, 0, -21), 1), decor)
			K.solid(decor, V3(12, 12, 52), CFrame.new(back - out * 1 + V3(0, 6, 0)))
		end
	end

	-- 들어온 석실
	local hub = base + V3(0, 0, half + 23)
	for _, s in { -1, 1 } do
		K.block(shell, "Brick", V3(3, MH, 48), CFrame.new(hub + V3(s * 47, MH / 2, 0)))
		K.fire(torchAt(CFrame.lookAt(hub + V3(s * 45.4, 8, -2), hub + V3(0, 8, -2)), decor), decor, "torch", 0.9, nil, 0.62, TORCH)
	end
	K.block(shell, "Brick", V3(97, MH, 3), CFrame.new(hub + V3(0, MH / 2, 23)))
	lid(-49, 49, half, half + 48, MH)
	for c = 4, 6 do
		local x = grid:cellPos(c, N).X
		local cf = CFrame.lookAt(V3(x, base.Y, base.Z + half + 1), V3(x, base.Y, base.Z + half + 9))
		K.prop("HallArch", cf, decor, V3(1.12, 1, 0.8))
		for _, s in { -1, 1 } do
			K.solid(shell, V3(4, 24, 4), cf * CFrame.new(s * 12, 12, 0))
			K.block(shell, "Brick", V3(3.6, MH, 3), cf * CFrame.new(s * 13.4, MH / 2, 1))
		end
		K.block(shell, "Brick", V3(26, MH - 25, 3), cf * CFrame.new(0, 25 + (MH - 25) / 2, 1))
	end
	for _, s in { -1, 1 } do
		K.fire(torchAt(CFrame.lookAt(hub + V3(s * 24, 8, 21.4), hub + V3(s * 24, 8, 0)), decor), decor, "torch", 0.9, nil, 0.62, TORCH)
	end

	-- 육각형 보스방
	local hc = base + V3(0, 0, -7.5)
	local hall = { center = hc, r = APO, bars = {}, gates = {} } :: any
	local function side(deg: number)
		local o, r = dirOf(deg)
		return function(u: number, v: number, w: number): CFrame
			return wallCF(hc, { o = o, r = r }, APO, u, v, w)
		end
	end
	K.prop("FloorSeal", CFrame.new(hc - V3(0, 0.1, 0)), decor, 1, { tint = "F4LS" })
	for _, deg in { 0, 60, 120, 180, 240, 300 } do
		local at = side(deg)
		local L = HEX / 2 + 3
		if deg == 0 then -- 돌문: 문양이 빛난다(원작)
			holedWall(shell, "Brick", at, L, HH, { 23, 27.6 }, 5)
			K.prop("BossFrame", at(0, 0, 0), decor)
			for _, s in { -1, 1 } do
				K.solid(shell, V3(5, 28, 7), at(s * 13.4, 14, 0))
			end
			hall.left = K.prop("BossLeafL", at(-11, 0, 0.6), decor)
			hall.right = K.prop("BossLeafR", at(11, 0, 0.6), decor)
			hall.hingeL, hall.hingeR = at(-11, 0, 0.6), at(11, 0, 0.6)
			hall.block = K.solid(shell, V3(23, 28, 2), at(0, 14, 1), true)
			hall.glows = { K.find(hall.left, ".Glow"), K.find(hall.right, ".Glow") }
			for _, g in hall.glows do
				K.glow(g, rgb(96, 40, 18))
			end
			for _, s in { -1, 1 } do
				K.prop("IronBrazier", at(s * 19, 0, -6.5), decor, 0.62) -- 시안: 가슴 높이 화로
				K.fire(at(s * 19, 4, -6.5).Position, decor, "basket", 1.1, nil, 0.62, TORCH)
			end
			hall.front = at(0, 3, -12).Position
			hall.inside = at(0, 3, 9).Position
		elseif deg == 60 or deg == 180 or deg == 300 then -- 쇠창살이 내려오는 세 입구
			holedWall(shell, "Brick", at, L, HH, { 16.8, 23.8 }, 5)
			K.prop("HallArch", at(0, 0, 0.6), decor)
			for _, s in { -1, 1 } do
				K.solid(shell, V3(4.4, 24, 6), at(s * 10.2, 12, 0.6))
				K.fire(torchAt(at(s * 17.5, 9, 0), decor), decor, "torch", 0.9, nil, 0.62, TORCH)
			end
			local bars = K.prop("Portcullis", at(0, 24.6, 2.2), decor)
			local stop = K.solid(shell, V3(17, 24, 1.6), at(0, 12, 2.2))
			stop.CanCollide = false
			table.insert(hall.gates, { at = at, bars = bars, stop = stop })
		else -- 황소 머리를 새긴 벽
			K.block(shell, "Brick", V3(L * 2, HH, 5), at(0, HH / 2, 2.5))
			K.prop("BullBlock", at(0, 10, -1.6), decor, 1.5)
			for _, s in { -1, 1 } do
				K.fire(torchAt(at(s * 14, 9, 0), decor), decor, "torch", 0.9, nil, 0.62, TORCH)
			end
		end
		K.prop("BrickRib", at(0, 28.2, -0.6), decor, V3(1.62, 1, 0.8))
		for i = -1, 1, 2 do
			K.prop("BrickPlinth", at(i * (if deg == 0 then 22.5 else 19), 0, 0), decor, V3(if deg == 0 then 0.42 else 0.86, 1, 0.8), { solid = false })
		end
		local o = dirOf(deg + 30)
		K.prop("TorchPier", CFrame.lookAt(hc + o * (HEX - 1.2), hc), decor, V3(1.35, 1.52, 1.35))
	end
	-- 세 입구 앞 곁방(미로와 보스방 사이)
	for _, s in { -1, 1 } do
		K.block(shell, "Brick", V3(50, HH, 3), CFrame.new(base + V3(s * 51, HH / 2, -54)))
		K.block(shell, "Brick", V3(24, HH, 3), CFrame.new(base + V3(s * 63.5, HH / 2, -6)))
		K.block(shell, "Brick", V3(3, HH, 34), CFrame.new(base + V3(s * 18, HH / 2, 58)))
		K.fire(torchAt(CFrame.lookAt(base + V3(s * 64, 8, -52.4), base + V3(s * 64, 8, 0)), decor), decor, "torch", 0.9, nil, 0.62, TORCH)
	end
	K.fire(torchAt(CFrame.lookAt(base + V3(-16.4, 8, 60), base + V3(0, 8, 60)), decor), decor, "torch", 0.9, nil, 0.62, TORCH)

	-- 돌문 안쪽 토굴: 붉은 보석 「절제된 소망」
	local S = 0.85
	local cc = base + V3(0, 0, -77)
	K.prop("CaveShell", CFrame.lookAt(cc, cc + V3(0, 0, 1)), decor, S)
	for i = 0, 15 do -- 울퉁불퉁한 벽 대신 매끈한 막이
		local a = math.rad(-55 + 290 * (i + 0.5) / 16)
		local p = cc + V3(math.cos(a) * 24, 14, -math.sin(a) * 21)
		K.solid(shell, V3(10, 28, 3), CFrame.lookAt(p, V3(cc.X, p.Y, cc.Z)))
	end
	local altar = cc + V3(0, 0, -6)
	K.prop("GemAltar", CFrame.lookAt(altar, altar + V3(0, 0, 1)), decor, 0.95)
	local gemAt = altar + V3(0, 8.6, 0)
	local gem = K.prop("RedGem", CFrame.new(gemAt), decor, 1.1)
	K.spin(gem, CFrame.new(gemAt), 26, 0.5)
	local gemLight = K.light(decor, gemAt + V3(0, 0, 2), rgb(255, 44, 52), 30, 0.6)
	for _, l in gemLight:GetDescendants() do
		if l:IsA("Light") then
			l.Enabled = false -- 돌문이 열릴 때 켬(빛이 닫힌 돌문을 뚫고 보스방까지 붉게 물들였음)
		end
	end
	gemLight:SetAttribute("Halo", 9)
	gemLight:SetAttribute("HaloColor", rgb(255, 60, 66))
	CollectionService:AddTag(gemLight, "F4Halo")
	for _, a in { 18, 62, 118, 162 } do
		local r = math.rad(a)
		local p = cc + V3(math.cos(r) * 22.2, 13.5, -math.sin(r) * 19.8)
		K.prop("BullSkull", CFrame.lookAt(p, V3(cc.X, p.Y - 2, cc.Z)), decor, 0.7)
	end
	for _, a in { -8, 40, 140, 188 } do
		local r = math.rad(a)
		local p = cc + V3(math.cos(r) * 23.4, 6.5, -math.sin(r) * 20.4)
		K.fire(torchAt(CFrame.lookAt(p, V3(cc.X, p.Y, cc.Z)), decor), decor, "torch", 0.84, nil, 0.3, TORCH)
	end
	for _, e in { { -13, 4 }, { 14, -3 }, { -9, -13 }, { 11, -12 } } do
		K.prop("ChainLong", CFrame.new(cc + V3(e[1], 24.5, e[2])) * CFrame.Angles(0, e[1], 0), decor, 0.62)
	end
	model.Parent = Gen.rootFolder()
	return {
		model = model, decor = decor, shell = shell, base = base, grid = grid, nav = grid:nav(), rooms = rooms, pockets = pockets, hall = hall,
		gem = gem, gemAt = gemAt, gemLight = gemLight, altar = altar,
		arrive = CFrame.lookAt(hub + V3(0, 3, 12), hub + V3(0, 3, -10)),
	}
end

---------------------------------------------------------------- 망각의 투기장(자리 17)
local AR = 75.8
Fields.ARENA_R = AR
function Fields.arena(slot: number, rng: Random): any
	local base = fieldBase(slot)
	local model = Instance.new("Model")
	model.Name = "Arena"
	local shell, decor = folder(model, "Shell"), folder(model, "Decor")
	K.block(shell, "Sand", V3(AR * 2 + 16, 4, AR * 2 + 16), CFrame.new(base - V3(0, 2, 0)))
	local WH = 21.6
	local gates = {}
	for i = 0, 19 do -- 벽 스무 면(한 면 = 벽 그림 한 장 너비 24)
		local o, r = dirOf(i * 18)
		local function at(u: number, v: number, w: number): CFrame
			return wallCF(base, { o = o, r = r }, AR, u, v, w)
		end
		if i % 5 == 0 then -- 동서남북: 무거운 쇠문
			holedWall(shell, "Arena", at, 12.2, WH, { 15, 19.6 }, 3)
			K.prop("ArenaGate", at(0, 0, 0.4), decor)
			local bars = K.prop("ArenaBars", at(0, 0, 1.6), decor)
			K.solid(shell, V3(16, 20, 1.4), at(0, 10, 1.6))
			for _, s in { -1, 1 } do
				K.solid(shell, V3(6.6, 22, 4.4), at(s * 10.4, 11, 0))
				K.dark(shell, V3(1, 20, 12), at(s * 7.8, 10, 9))
			end
			K.dark(shell, V3(16, 1, 12), at(0, 20, 9))
			K.dark(shell, V3(17, 21, 1), at(0, 10, 12))
			table.insert(gates, { at = at, bars = bars, deg = i * 18 })
		else
			K.block(shell, "Arena", V3(24.2, WH, 3), at(0, WH / 2, 1.5))
		end
		local o2 = dirOf(i * 18 + 9)
		local post = CFrame.lookAt(base + o2 * (AR + 0.7), base)
		K.prop("ArenaPost", post, decor)
		if i % 2 == 0 then
			K.fire(torchAt(post * CFrame.new(0, 9, -2.7), decor), decor, "torch", 1, nil, 0.95, rgb(255, 212, 172))
		end
	end
	for i = 0, 23 do -- 갓돌 · 관중석 · 뒷벽
		local yaw = CFrame.new(base + V3(0, WH, 0)) * CFrame.Angles(0, math.rad(i * 15), 0)
		K.prop("ArenaCap", yaw, shell)
		K.prop("Stand", yaw, shell)
		if i % 6 == 3 then
			K.prop("StandStep", yaw, shell)
		end
		local o, r = dirOf(i * 15 + 7.5)
		local back = wallCF(base, { o = o, r = r }, 106.4, 0, WH + 18.4 + 8, 1.5)
		K.block(shell, "ArenaDark", V3(28.6, 16, 3), back)
		K.dark(shell, V3(29, 26, 1), back * CFrame.new(0, 20, 0))
		if i % 6 == 0 then
			K.prop("StandArch", back * CFrame.new(0, -8, -1.6), shell)
		end
	end
	K.dark(shell, V3(232, 2, 232), CFrame.new(base + V3(0, 80, 0)))
	K.light(decor, base + V3(0, 26, 0), rgb(255, 234, 208), 60, 1.2) -- 시안: 한가운데 모래판이 환함
	for i = 0, 7 do -- 석상 관중이 어둠에 묻히지 않게. 앞줄은 횃불빛을 받아 누렇고 뒤로 갈수록 어두움(시안)
		local o = dirOf(i * 45 + 22.5)
		K.light(decor, base + o * 84 + V3(0, 40, 0), rgb(232, 214, 190), 44, 0.6)
	end
	-- 석상 관중
	for t = 0, 3 do -- 시안 자리 17: 줄마다 빽빽이 들어찬 석상, 눈만 흐리게 빛남. 앞줄은 서 있는 것이 많음
		local m = ({ 54, 54, 46, 34 })[t + 1]
		for i = 1, m do
			local deg = i / m * 360 + t * 4.7 + rng:NextNumber(-1.1, 1.1)
			if rng:NextNumber() < 0.93 and math.abs((deg - 45) % 90 - 90 * math.round(((deg - 45) % 90) / 90)) > 4.5 then -- 계단 자리는 비움
				local o = dirOf(deg)
				local p = base + o * (81.7 + t * 7) + V3(0, WH + 4.6 * (t + 1), 0)
				local cf = CFrame.lookAt(p, V3(base.X, p.Y, base.Z)) * CFrame.Angles(0, rng:NextNumber(-0.22, 0.22), 0)
				local kind = if rng:NextNumber() < (if t == 0 then 0.36 else 0.55) then "StatueSit" else "StatueStand"
				local s = rng:NextNumber(1.1, 1.26)
				K.prop(kind .. "L", cf, decor, s)
				K.prop(kind .. "Eyes", cf, decor, s)
			end
		end
	end
	-- 모래에 박힌 무기 · 뒹구는 무기
	for _, d in { 32, 118, 205, 330 } do
		local o = dirOf(d)
		K.prop("SandWeapons", K.yaw(base + o * 60 - V3(0, 0.2, 0), rng:NextNumber(0, TAU)), decor, rng:NextNumber(0.62, 0.78))
	end
	for i = 1, 15 do
		local o = dirOf(i * 24 + rng:NextNumber(-8, 8))
		local d = ({ { "LooseSword", 0.74 }, { "LooseSpear", 0.9 }, { "LooseShield", 0.72 }, { "RubbleLow", 0.6 } })[if i % 5 == 0 then 4 else rng:NextInteger(1, 3)] -- 사람이 들 만한 크기(시안: 칼 = 키의 1.3 배, 방패 = 0.9 배)
		K.prop(d[1] :: string, K.yaw(base + o * rng:NextNumber(22, 66), rng:NextNumber(0, TAU)), decor, d[2])
	end
	local go = dirOf(166)
	local gong = base + go * 66
	K.prop("BronzeGong", CFrame.lookAt(gong, V3(base.X, gong.Y, base.Z)), decor, 0.86)
	model.Parent = Gen.rootFolder()
	return { model = model, decor = decor, base = base, gates = gates, arrive = CFrame.lookAt(base + V3(0, 3, AR - 14), base + V3(0, 3, 0)) }
end

---------------------------------------------------------------- 뒤집힌 정원(자리 18 · 19)
-- 머리 위가 땅, 발밑이 하늘. 떠 있는 섬들을 건너 정원지기의 둥근 뜰로
function Fields.garden(slot: number, rng: Random): any
	local base = fieldBase(slot)
	local model = Instance.new("Model")
	model.Name = "Garden"
	local shell, decor = folder(model, "Shell"), folder(model, "Decor")
	-- 볕 드는 자리에 맞춰 다시 칠한 그림(tools/skin_f4.py garden → Floor2Props.SKIN 「F4G.모형」). 가로등은 없음 — 둘레가 이미 환함(12-25 사용자)
	local function put(name: string, cf: CFrame, parent: Instance, scale: any?, o: any?): { BasePart }
		local opt = o or {}
		opt.tint = "F4G"
		return K.prop(name, cf, parent, scale, opt)
	end
	local islands = {}
	local function isle(pos: Vector3, big: boolean, scale: number)
		local r = (if big then 20.4 else 16.4) * scale
		put(if big then "IsleA" else "IsleB", K.yaw(pos, rng:NextNumber(0, TAU)), shell, scale)
		K.disc(shell, pos + V3(0, 0.3, 0), r, 6)
		put("InvTree", K.yaw(pos - V3(rng:NextNumber(-3, 3), (if big then 13 else 11) * scale, rng:NextNumber(-3, 3)), rng:NextNumber(0, TAU)), decor, rng:NextNumber(0.75, 1) * scale)
		table.insert(islands, { pos = pos, r = r })
	end
	isle(base + V3(0, 0, 178), true, 1)
	for i = 1, 6 do
		local prev = islands[#islands]
		local s = if i % 2 == 0 then 1 else -1
		local big = i == 3
		local scale = if big then 0.9 else rng:NextNumber(0.82, 1)
		local r = (if big then 20.4 else 16.4) * scale
		local gap = rng:NextNumber(15, 19)
		local dir = V3(s * rng:NextNumber(0.3, 0.6), 0, -1).Unit
		local to = prev.pos + dir * (prev.r + gap + r) + V3(0, rng:NextNumber(-2, 4), 0)
		local mid = prev.pos + dir * (prev.r + gap / 2) + V3(rng:NextNumber(-2, 2), (to.Y - prev.pos.Y) / 2 + 0.5, 0)
		put("StepIsle", K.yaw(mid, rng:NextNumber(0, TAU)), shell, 0.62) -- 사이에 뜬 징검돌
		K.disc(shell, mid + V3(0, 0.1, 0), 3.5, 3)
		isle(to, big, scale)
	end
	local BUSH = { "BushRose", "BushViolet", "BushGreen" }
	local function bush(cf: CFrame, scale: number, kind: number?) -- 꽃덤불(몸은 안 부딪힘)
		put(BUSH[kind or rng:NextInteger(1, 3)], cf * CFrame.new(0, -0.25 * scale, 0) * CFrame.Angles(0, rng:NextNumber(0, TAU), 0), decor, scale)
	end
	for i, isl in islands do -- 섬 위: 꽃밭 · 아치 · 벤치 · 가장자리 꽃덤불(가운데는 디딜 자리)
		for k = 1, 3 do
			local a = i * 1.7 + k * 2.1
			put("FlowerMat", K.yaw(isl.pos + V3(math.cos(a), 0, math.sin(a)) * isl.r * 0.55 - V3(0, 0.14, 0), a), decor, V3(0.85, 0.8, 0.85)) -- 꽃밭 밑판은 잔디 속에 묻고 꽃만 올라오게
		end
		for k, deg in { -34, 3, 36, -22, 24 } do -- 건너는 쪽(앞뒤)은 비우고 양옆 가장자리에
			local side = if (k <= 3) == (i % 2 == 0) then 1 else -1
			local a = math.rad(deg + rng:NextNumber(-4, 4))
			bush(CFrame.new(isl.pos + V3(side * math.cos(a), 0, math.sin(a)) * isl.r * 0.87 + V3(0, 0.3, 0)), rng:NextNumber(0.62, 0.95), (i + k) % 3 + 1)
		end
		if i == 2 or i == 5 then
			put("FlowerArch", K.face(isl.pos + V3(0, 0.2, isl.r * 0.5), V3(0, 0, 1)), decor, 0.8, { solid = false })
		elseif i == 4 then
			put("VineBench", K.face(isl.pos + V3(-isl.r * 0.5, 0.2, -isl.r * 0.3), V3(1, 0, 0.4)), decor, 0.54)
		end
	end

	-- 정원지기의 뜰: 돌 그릇처럼 떠 있는 둥근 섬
	local last = islands[#islands]
	local c = last.pos + V3(0, 3, -(last.r + 30 + 46))
	local TR = 41
	local floor = K.block(shell, "PaleFloor", V3(3, 84, 84), CFrame.new(c - V3(0, 1.5, 0)) * CFrame.Angles(0, 0, math.pi / 2), { color = rgb(202, 193, 184) })
	floor.Shape = Enum.PartType.Cylinder
	for i = 0, 11 do
		local yaw = CFrame.new(c) * CFrame.Angles(0, math.rad(i * 30), 0)
		if i ~= 0 then -- 남쪽(+Z)은 들어오는 자리
			put("TerraceRim", yaw, shell)
			K.solid(shell, V3(24, 9, 5), yaw * CFrame.new(0, 3.5, 43.6))
		else -- 문턱 돌(바닥 높이에 맞춰 낮춰 놓음): 비워 두면 뜰 밑이 훤히 들여다보임
			put("TerraceRim", yaw * CFrame.new(0, -2.5, 0), shell)
		end
		put("TerraceUnder", yaw, shell)
	end
	local slabs = 4
	for i = 1, slabs do -- 건너가는 판돌
		local t = i / (slabs + 1)
		local p = (last.pos + V3(0, 0, -last.r)):Lerp(c + V3(0, -0.4, 43), t)
		put("GardenSlab", CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(-0.12, 0.12), 0), shell)
		K.solid(shell, V3(16.6, 1.6, 7.2), CFrame.new(p - V3(0, 0.8, 0)))
	end
	put("InvFountain", CFrame.new(c + V3(0, 0, -20)), decor, 1.1)
	K.solid(shell, V3(16, 9, 16), CFrame.new(c + V3(0, 4.5, -20)))
	for _, p in put("FountainJet", CFrame.new(c + V3(0, 3.6, -20)), decor, V3(1.1, 1.25, 1.1)) do
		p.CanCollide = false
		p:SetAttribute("At", c + V3(0, 3.6, -20))
		CollectionService:AddTag(p, "F4Fountain")
	end
	-- 둘레를 두른 꽃밭과 산울타리(가운데 반지름 22 는 싸울 자리)
	for _, d in { 26, 334, 62, 298, 126, 234 } do
		put("Hedge", CFrame.lookAt(c + dirOf(d) * (if d == 126 or d == 234 then 36.5 else 32.5), c), decor, V3(1.02, 0.66, 0.74))
	end
	for i, d in { 42, 318, 78, 282, 104, 256, 128, 232, 150, 210 } do
		local o = dirOf(d)
		put("FlowerMat", K.yaw(c + o * 28, d), decor, V3(0.84, 0.8, 0.84))
		bush(CFrame.new(c + dirOf(d + (if d < 180 then 9 else -9)) * 35.5), rng:NextNumber(0.6, 0.85), i % 3 + 1)
	end
	for _, d in { 0, 65, 295 } do -- 무너진 회랑과 거기 늘어진 꽃덩굴
		local cf = CFrame.lookAt(c + dirOf(d) * 37.5, c)
		put("Arcade", cf, decor, 0.86, { solid = false })
		for _, q in { { 9, 21.4, 0.62 }, { 1.2, 19.6, 0.46 } } do -- 무너지지 않은 쪽 들보에만(끝에 걸면 허공에 뜸)
			put("Wisteria", cf * CFrame.new(q[1], q[2], -2.6), decor, V3(q[3], rng:NextNumber(0.5, 0.75), 0.7))
		end
	end
	for _, d in { 98, 262 } do
		put("VineBench", CFrame.lookAt(c + dirOf(d) * 36, c), decor, 0.58)
	end
	put("FlowerArch", CFrame.lookAt(c + V3(0, 0, 39.5), c + V3(0, 0, 90)), decor, 1.15, { solid = false })
	put("GardenShears", CFrame.lookAt(c + V3(-15, 0, -16), c), decor, 0.86)
	table.insert(islands, { pos = c, r = TR, boss = true })

	-- 머리 위 「땅」: 불룩 내려온 흙언덕마다 풀밭 · 거꾸로 자란 보라 나무 · 꽃덩굴이 매달림(자리 18)
	local mid = base + V3(0, 128, -40)
	for x = -1, 1 do
		for z = -2, 1 do
			put("EarthCeil", CFrame.new(mid + V3(x * 240, 0, z * 240 + 120)), shell, V3(2.008, 1.5, 2.008)) -- 살짝 겹쳐 이음매로 하늘이 새지 않게
		end
	end
	for i, g in { { -58, 142, 1 }, { 66, 104, 1.1 }, { -84, 46, 1.2 }, { 46, 18, 0.85 }, { 118, -14, 1.3 }, { -52, -52, 0.95 }, { 84, -96, 1.15 }, { -112, -128, 1.35 }, { -52, -262, 1.2 }, { 92, -232, 1.25 }, { -170, 118, 1.5 }, { 176, 84, 1.5 } } do
		local s = g[3]
		local top = CFrame.new(base + V3(g[1], 131, g[2])) * CFrame.Angles(0, i * 1.3, 0)
		put("HangGarden", top, shell, s)
		local under = top * CFrame.new(0, -18.2 * s, 0)
		put("InvTree", under * CFrame.new(rng:NextNumber(-3, 3) * s, 0.6, rng:NextNumber(-3, 3) * s) * CFrame.Angles(0, rng:NextNumber(0, TAU), 0), decor, rng:NextNumber(1.15, 1.4) * s)
		for k = 0, 1 do
			local a = i + k * 2.6
			put("Wisteria", under * CFrame.new(math.cos(a) * 10.5 * s, 0.8, math.sin(a) * 10.5 * s) * CFrame.Angles(0, -a + math.pi / 2, 0), decor, s * rng:NextNumber(0.9, 1.25))
		end
	end

	-- 둘레의 관상용 섬: 물이 흘러 떨어지는 큰 섬에 흰 회랑 · 꽃덤불 · 보라 나무(위에도, 거꾸로 매달린 것도). 못 건너감
	local function grand(at: Vector3, s: number, rich: boolean)
		local pos = base + at
		local cf = CFrame.lookAt(pos, V3(base.X, pos.Y, pos.Z + (base.Z - 20 - pos.Z) * 0.35)) -- 앞 = 물길이 나가는 쪽(길 쪽)
		put("GrandIsle", cf, shell, s, { solid = false })
		local function on(x: number, y: number, z: number): CFrame
			return cf * CFrame.new(V3(x, y, z) * s)
		end
		local function tree(x: number, y: number, z: number, k: number) -- 바로 선 보라 나무 = 거꾸로 나무를 뒤집은 것
			put("InvTree", on(x, y, z) * CFrame.Angles(math.pi, rng:NextNumber(0, TAU), 0), decor, k * s)
		end
		tree(-13, 7.2, 12, 1.15)
		tree(22, 0, 14, 1.35)
		tree(-27, 0, -8, 1.05)
		for _, u in { { 4, -33, 6, 1.5 }, { -20, -21, 10, 1.2 }, { 19, -22, -8, 1.15 } } do
			put("InvTree", on(u[1], u[2], u[3]) * CFrame.Angles(0, rng:NextNumber(0, TAU), 0), decor, u[4] * s)
		end
		if rich then
			put("Arcade", on(-2, 7.6, 22), decor, 0.72 * s, { solid = false })
			put("FlowerArch", on(12, 0.4, -7) * CFrame.Angles(0, 0.7, 0), decor, 0.8 * s, { solid = false })
			for _, m in { { -14, 0.25, -20 }, { 20, 0.25, -14 }, { 4, 7.5, 10 }, { -30, 0.25, 6 } } do
				put("FlowerMat", on(m[1], m[2], m[3]), decor, V3(1.25, 1.1, 1.25) * s)
			end
		end
		for k, b in { { -9, 0.4, -30, 1.5 }, { 11, 0.4, -31, 1.6 }, { -22, 0.4, -24, 1.7 }, { 27, 0.4, -20, 1.5 }, { -35, 0.4, -2, 1.6 }, { 35, 0.4, 2, 1.7 }, { 5, 7.6, 2, 1.4 }, { -20, 7.6, 9, 1.4 }, { 31, 0.4, 19, 1.6 } } do
			if rich or k % 2 == 1 then
				bush(on(b[1], b[2], b[3]), b[4] * s * (if rich then 1 else 1.35), k % 3 + 1)
			end
		end
		local lip = K.solid(decor, V3(1, 1, 1), on(0, 0.7, -41))
		lip.Name, lip.CanCollide, lip.CanQuery = "Fall", false, false
		lip:SetAttribute("Len", 120 * s)
		lip:SetAttribute("W", 6.2 * s)
		CollectionService:AddTag(lip, "F4Fall") -- 떨어지는 물(client/Floor4Fx)
	end
	local NEAR = { { -128, -14, 112, 0.92 }, { 132, -6, 34, 0.98 }, { -140, 10, -58, 1.05 }, { 126, 16, -152, 1 }, { -112, 18, -262, 0.95 }, { 58, -26, -334, 1.25 }, { 104, -34, 236, 0.9 } }
	for _, g in NEAR do
		grand(V3(g[1], g[2], g[3]), g[4], true)
	end
	for _, g in { { -262, -58, 20, 1.6 }, { 268, -64, -96, 1.7 }, { -236, -70, -350, 1.9 }, { 246, -76, -410, 1.8 }, { -24, -96, -476, 2.1 }, { 262, -58, 250, 1.5 }, { -250, -66, 340, 1.8 } } do -- 구름 너머로 겹쳐 보이는 먼 섬. 옆 탑(560 칸)의 필드를 뚫지 않게 좌우 280 안에
		grand(V3(g[1], g[2], g[3]), g[4], false)
	end
	local rocks, spots = 0, {}
	for _ = 1, 60 do -- 길과 큰 섬에서 떨어진 자리에 뜬 바위(가까우면 카메라를 가리고, 섬에 박힘)
		local at = V3((if rocks % 2 == 0 then 1 else -1) * rng:NextNumber(50, 96), rng:NextNumber(-36, 44), rng:NextNumber(-230, 215))
		local free = true
		for _, g in NEAR do
			free = free and (at - V3(g[1], g[2], g[3])).Magnitude > 46 * g[4] + 16
		end
		for _, q in spots do
			free = free and (at - q).Magnitude > 58
		end
		if free then
			rocks += 1
			table.insert(spots, at)
			put("FloatRock", CFrame.new(base + at) * CFrame.Angles(0, rng:NextNumber(0, TAU), 0), decor, rng:NextNumber(0.55, 1.25), { solid = false })
			if rocks >= 8 then
				break
			end
		end
	end
	model.Parent = Gen.rootFolder()
	return { model = model, decor = decor, islands = islands, base = base, terrace = c, arrive = CFrame.lookAt(islands[1].pos + V3(0, 3.3, 8), islands[2].pos + V3(0, 3, 0)) }
end

return Fields
