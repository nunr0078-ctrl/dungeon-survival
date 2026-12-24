-- 균열(미궁 속 미궁) — 12-03 8층부터. 원작 근거·설계 구분은 Config/Rifts.luau 머리말 (형태만: 지형·효과·부품은 나중에 다시)
--   층 서비스가 RiftService.open(종류)로 균열을 만들고 enter(player)로 들여보낸다.
--   챕터(방)를 차례로 지나며 방에 들어서면 몬스터가 나오고, 다 잡으면 다음 문이 열린다 → 마지막 방 수호자.
--   수호자를 잡으면 포탈 둘(다음 층 / 이 층으로) — 고르면 onExit(player, "NEXT"|"BACK"). 클리어되면 onCleared(inst).
-- 플레이어 속성(클라이언트가 씀): RiftType(균열 종류 id)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Rifts = require(ReplicatedStorage.Shared.Config.Rifts)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Dungeon = require(ReplicatedStorage.Shared.Config.Dungeon)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local MonsterService = require(script.Parent.MonsterService)
local SafeSpot = require(script.Parent.SafeSpot)
local CombatService = require(script.Parent.CombatService)
local PlayerData = require(script.Parent.PlayerData)
local DungeonRun = require(script.Parent.DungeonRunService)
local Gen5 = require(script.Parent.Floor5Generator)

local RiftService = {}
RiftService.onExit = nil :: ((Player, string, any) -> ())?
RiftService.onCleared = nil :: ((any) -> ())?

local part = Gen5.part
local instances: { [number]: any } = {} -- 슬롯 번호 → 균열 인스턴스
local lastSlot = 0
local where: { [Player]: any } = {} -- 플레이어가 지금 있는 균열

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

local function rootOf(player: Player): BasePart?
	local ch = player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function teleport(player: Player, cf: CFrame)
	local ch = player.Character
	if not ch then
		return
	end
	pcall(player.RequestStreamAroundAsync, player, cf.Position, 3)
	ch:PivotTo(cf)
	Remotes.RunEvent:FireClient(player, { t = "face", look = cf.LookVector })
end
RiftService.teleport = teleport

local function glow(parent: Instance, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
	return l
end

local function fxAll(ev)
	Remotes.CombatEvent:FireAllClients(ev)
end

local function prompt(parent: Instance, action: string, object: string, hold: number): ProximityPrompt
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = action
	pr.ObjectText = object
	pr.HoldDuration = hold
	pr.MaxActivationDistance = 10
	pr.RequiresLineOfSight = false
	pr.Parent = parent
	return pr
end

-- 이 균열 안(방 하나 또는 전체)에 있는 플레이어
local function inRoom(room, pos: Vector3, pad: number?): boolean
	local d = pos - room.c
	pad = pad or 0
	return math.abs(d.X) <= room.w / 2 + pad and math.abs(d.Z) <= room.l / 2 + pad and d.Y > -30 and d.Y < 80
end

local function playersIn(inst, room): { Player }
	local out = {}
	for _, p in Players:GetPlayers() do
		local r = rootOf(p)
		if r and where[p] == inst and (not room or inRoom(room, r.Position)) then
			table.insert(out, p)
		end
	end
	return out
end

local function noteTo(list: { Player }, text: string)
	for _, p in list do
		Remotes.CombatEvent:FireClient(p, { t = "note", text = text })
	end
end

local function setHp(rec, hp: number)
	if rec.hum.MaxHealth ~= rec.def.hp then -- 수치를 바꾼 몬스터(신전 강화·혼령마·봉인 해제 분신체): 최대 체력도 맞춘다
		rec.hum.MaxHealth = rec.def.hp
		rec.model:SetAttribute("MaxHp", rec.def.hp)
	end
	rec.hp = math.clamp(hp, 1, rec.def.hp)
	rec.hum.Health = rec.hp
	rec.fill.Size = UDim2.fromScale(math.clamp(rec.hp / rec.def.hp, 0, 1), 1)
	rec.model:SetAttribute("Hp", rec.hp)
end

local function hitCircle(rec, center: Vector3, r: number, mult: number, opts)
	for _, p in Players:GetPlayers() do
		local pr = rootOf(p)
		if pr and flat(pr.Position, center) <= r and math.abs(pr.Position.Y - center.Y) < 14 and CombatService.damagePlayer then
			CombatService.damagePlayer(p, rec.def.atk * mult, center, opts)
		end
	end
end

-- 점과 선분 사이 거리(수평)
local function segDist(p: Vector3, a: Vector3, b: Vector3): number
	local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local ap = Vector3.new(p.X - a.X, 0, p.Z - a.Z)
	local len2 = ab:Dot(ab)
	local t = if len2 > 0 then math.clamp(ap:Dot(ab) / len2, 0, 1) else 0
	return (ap - ab * t).Magnitude
end

---------------------------------------------------------------- 방 장식(형태만)
local DECO = {}
function DECO.city(f, room, def, rng)
	for _, side in { -1, 1 } do
		for k = 0, 3 do
			local z = room.c.Z - room.l / 2 + 14 + k * (room.l - 28) / 3
			part(f, { Name = "House", Size = Vector3.new(10, rng:NextNumber(10, 18), 12), CFrame = CFrame.new(room.c.X + side * (room.w / 2 - 8), 6, z), Color = def.wall, Material = Enum.Material.Marble })
		end
		part(f, { Name = "Column", Shape = Enum.PartType.Cylinder, Size = Vector3.new(16, 3, 3), CFrame = CFrame.new(room.c.X + side * 14, 8, room.c.Z) * CFrame.Angles(0, 0, math.pi / 2), Color = def.floorColor, Material = Enum.Material.Marble })
	end
end
function DECO.altar(f, room, def)
	part(f, { Name = "Dais", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 50, 50), CFrame = CFrame.new(room.c + Vector3.new(0, 0.5, 10)) * CFrame.Angles(0, 0, math.pi / 2), Color = def.wall, Material = Enum.Material.Marble })
	local ring = part(f, { Name = "Circle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 40, 40), CFrame = CFrame.new(room.c + Vector3.new(0, 1.1, 10)) * CFrame.Angles(0, 0, math.pi / 2), Color = def.accent, Material = Enum.Material.Neon, Transparency = 0.6, CanCollide = false, CanQuery = false })
	glow(ring, def.accent, 40, 1.2)
end
function DECO.cave(f, room, def, rng, inst)
	for _ = 1, 6 do
		local x, z = rng:NextNumber(-room.w / 2 + 6, room.w / 2 - 6), rng:NextNumber(-room.l / 2 + 10, room.l / 2 - 10)
		part(f, { Name = "Rock", Size = Vector3.new(rng:NextNumber(4, 9), rng:NextNumber(3, 8), rng:NextNumber(4, 9)), CFrame = CFrame.new(room.c + Vector3.new(x, 2, z)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), Color = def.wall, Material = Enum.Material.Basalt })
	end
	if def.lava then -- 사방이 불에 타오르는 균열(원작) → 용암 웅덩이: 밟으면 탄다(설계)
		for _ = 1, 3 do
			local x, z = rng:NextNumber(-room.w / 2 + 10, room.w / 2 - 10), rng:NextNumber(-room.l / 2 + 14, room.l / 2 - 14)
			local at = room.c + Vector3.new(x, 0.2, z)
			local r = rng:NextNumber(5, 8)
			local lava = part(f, { Name = "Lava", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, r * 2, r * 2), CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(255, 100, 30), Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
			glow(lava, Color3.fromRGB(255, 110, 40), 18, 1.4)
			table.insert(inst.hazards, { pos = at, r = r })
		end
	end
end
function DECO.marble(f, room, def)
	for k = 0, 5 do
		for _, side in { -1, 1 } do
			local z = room.c.Z - room.l / 2 + 10 + k * (room.l - 20) / 5
			part(f, { Name = "Column", Size = Vector3.new(3, 22, 3), CFrame = CFrame.new(room.c.X + side * (room.w / 2 - 4), 11, z), Color = Color3.fromRGB(20, 18, 20), Material = Enum.Material.Marble })
		end
	end
	part(f, { Name = "Tiles", Size = Vector3.new(room.w - 2, 0.2, room.l - 2), CFrame = CFrame.new(room.c + Vector3.new(0, 0.1, 0)), Color = Color3.fromRGB(16, 14, 16), Material = Enum.Material.Marble }) -- 흑색 대리석 타일(원작)
end
function DECO.lair(f, room, def, rng, inst, chapter)
	DECO.cave(f, room, def, rng, inst)
	local n = chapter.cover or 6
	for k = 1, n do -- 숨을 곳: [붉은 숨결]을 막는 바위 기둥(설계)
		local a = (k - 0.5) / n * math.pi * 2
		local at = room.c + Vector3.new(math.cos(a) * 34, 0, math.sin(a) * 34 - 6)
		part(f, { Name = "Cover", Size = Vector3.new(7, 20, 7), CFrame = CFrame.new(at + Vector3.new(0, 10, 0)) * CFrame.Angles(0, a, 0), Color = Color3.fromRGB(40, 28, 26), Material = Enum.Material.Basalt })
	end
end
function DECO.graves(f, room, def, rng)
	for _ = 1, 14 do
		local x, z = rng:NextNumber(-room.w / 2 + 6, room.w / 2 - 6), rng:NextNumber(-room.l / 2 + 8, room.l / 2 - 8)
		part(f, { Name = "Grave", Size = Vector3.new(3, rng:NextNumber(3, 5), 0.8), CFrame = CFrame.new(room.c + Vector3.new(x, 2, z)) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), rng:NextNumber(-0.1, 0.1)), Color = Color3.fromRGB(96, 96, 100), Material = Enum.Material.Slate })
	end
end
function DECO.crypt(f, room, def, rng)
	for k = 0, 3 do
		for _, side in { -1, 1 } do
			local z = room.c.Z - room.l / 2 + 16 + k * (room.l - 32) / 3
			part(f, { Name = "Coffin", Size = Vector3.new(4, 2, 8), CFrame = CFrame.new(room.c.X + side * (room.w / 2 - 8), 1, z), Color = Color3.fromRGB(50, 44, 44), Material = Enum.Material.Wood })
			local c = part(f, { Name = "Candle", Size = Vector3.new(0.6, 1.4, 0.6), CFrame = CFrame.new(room.c.X + side * (room.w / 2 - 13), 0.7, z), Color = def.accent, Material = Enum.Material.Neon })
			glow(c, def.accent, 14, 0.9)
		end
	end
end
function DECO.cliff(f, room, def, rng)
	for _, side in { -1, 1 } do
		for _ = 1, 4 do
			local z = rng:NextNumber(-room.l / 2 + 8, room.l / 2 - 8)
			part(f, { Name = "Crag", Size = Vector3.new(8, rng:NextNumber(10, 24), 10), CFrame = CFrame.new(room.c + Vector3.new(side * (room.w / 2 - 5), 6, z)), Color = def.wall, Material = Enum.Material.Rock })
		end
	end
end
function DECO.nest(f, room, def, rng)
	for k = 1, 3 do
		local at = room.c + Vector3.new(rng:NextNumber(-room.w / 3, room.w / 3), 0, rng:NextNumber(-room.l / 3, room.l / 3))
		for j = 0, 7 do
			local a = j / 8 * math.pi * 2
			part(f, { Name = "Twig", Size = Vector3.new(1.2, 1.4, 7), CFrame = CFrame.new(at + Vector3.new(math.cos(a) * 6, 0.7, math.sin(a) * 6)) * CFrame.Angles(0, -a, 0), Color = Color3.fromRGB(110, 86, 60), Material = Enum.Material.Wood })
		end
		part(f, { Name = "Egg", Shape = Enum.PartType.Ball, Size = Vector3.new(2.4, 2.4, 2.4), CFrame = CFrame.new(at + Vector3.new(0, 1.2, 0)), Color = Color3.fromRGB(230, 220, 196), Material = Enum.Material.SmoothPlastic })
		if k == 3 then
			break
		end
	end
end
function DECO.ice(f, room, def, rng)
	for _ = 1, 8 do
		local x, z = rng:NextNumber(-room.w / 2 + 5, room.w / 2 - 5), rng:NextNumber(-room.l / 2 + 8, room.l / 2 - 8)
		part(f, { Name = "IceSpike", Size = Vector3.new(3, rng:NextNumber(6, 14), 3), CFrame = CFrame.new(room.c + Vector3.new(x, 4, z)) * CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 3), rng:NextNumber(-0.2, 0.2)), Color = def.accent, Material = Enum.Material.Glass, Transparency = 0.2 })
	end
end
function DECO.throne(f, room, def, rng)
	DECO.ice(f, room, def, rng)
	local back = room.c + Vector3.new(0, 0, room.l / 2 - 10)
	part(f, { Name = "Throne", Size = Vector3.new(10, 14, 4), CFrame = CFrame.new(back + Vector3.new(0, 7, 2)), Color = def.accent, Material = Enum.Material.Glass, Transparency = 0.15 })
	part(f, { Name = "Seat", Size = Vector3.new(10, 4, 8), CFrame = CFrame.new(back + Vector3.new(0, 2, -2)), Color = def.wall, Material = Enum.Material.Ice })
end

-- 지옥성(9층): 고문의 회랑 — 양옆 기둥 가운데 하나가 히든 피스(부수면 라망시스, 설계)
function DECO.hellhall(f, room, def, rng, inst)
	local cols = {}
	for k = 0, 5 do
		for _, side in { -1, 1 } do
			local z = room.c.Z - room.l / 2 + 12 + k * (room.l - 24) / 5
			local c = part(f, { Name = "Column", Size = Vector3.new(4, 22, 4), CFrame = CFrame.new(room.c.X + side * (room.w / 2 - 5), 11, z), Color = Color3.fromRGB(34, 22, 22), Material = Enum.Material.Basalt })
			part(f, { Name = "Chain", Size = Vector3.new(0.4, 8, 0.4), CFrame = c.CFrame * CFrame.new(-side * 2.3, -2, 0), Color = Color3.fromRGB(60, 56, 56), Material = Enum.Material.Metal, CanCollide = false })
			table.insert(cols, c)
		end
	end
	inst.hiddenCols = { list = cols, hidden = cols[rng:NextInteger(1, #cols)], room = room }
end
-- 지옥성: 검은 해자 — 가운데를 가로지르는 검은 물(형태만, 해는 없음)
function DECO.moat(f, room, def, rng)
	for _, dz in { -room.l / 4, room.l / 4 } do
		part(f, { Name = "Moat", Size = Vector3.new(room.w - 4, 0.3, 14), CFrame = CFrame.new(room.c + Vector3.new(0, 0.15, dz)), Color = Color3.fromRGB(14, 14, 30), Material = Enum.Material.Glass, Transparency = 0.1, CanCollide = false })
	end
	for _ = 1, 6 do
		local x, z = rng:NextNumber(-room.w / 2 + 6, room.w / 2 - 6), rng:NextNumber(-room.l / 2 + 8, room.l / 2 - 8)
		part(f, { Name = "Rock", Size = Vector3.new(rng:NextNumber(3, 6), rng:NextNumber(2, 5), rng:NextNumber(3, 6)), CFrame = CFrame.new(room.c + Vector3.new(x, 1.5, z)), Color = def.wall, Material = Enum.Material.Basalt })
	end
end
-- 지옥성 왕좌: 용암 웅덩이 + 뒤쪽 뿔 달린 왕좌
function DECO.hellthrone(f, room, def, rng, inst)
	DECO.cave(f, room, def, rng, inst)
	local back = room.c + Vector3.new(0, 0, room.l / 2 - 10)
	part(f, { Name = "Throne", Size = Vector3.new(14, 18, 5), CFrame = CFrame.new(back + Vector3.new(0, 9, 3)), Color = Color3.fromRGB(30, 16, 16), Material = Enum.Material.Basalt })
	for _, sx in { -1, 1 } do
		part(f, { Name = "Horn", Size = Vector3.new(2, 10, 2), CFrame = CFrame.new(back + Vector3.new(sx * 7, 20, 3)) * CFrame.Angles(0, 0, sx * -0.5), Color = Color3.fromRGB(210, 196, 170), Material = Enum.Material.SmoothPlastic })
	end
end

---------------------------------------------------------------- 짓기
-- 벽 한 면(가운데 문이 뚫릴 수 있음)
local function wallZ(f, x: number, z: number, w: number, h: number, door: number?, color: Color3)
	if door then
		local seg = (w - door) / 2
		for _, s in { -1, 1 } do
			part(f, { Name = "Wall", Size = Vector3.new(seg, h, 4), CFrame = CFrame.new(x + s * (door / 2 + seg / 2), h / 2, z), Color = color, Material = Enum.Material.Slate })
		end
	else
		part(f, { Name = "Wall", Size = Vector3.new(w, h, 4), CFrame = CFrame.new(x, h / 2, z), Color = color, Material = Enum.Material.Slate })
	end
end

local function build(slot: number, typeId: string, rng: Random)
	local def = Rifts.list[typeId]
	local O = Rifts.SLOTS[slot]
	local root = Workspace:FindFirstChild("Rifts")
	if not root then
		root = Instance.new("Folder")
		root.Name = "Rifts"
		root.Parent = Workspace
	end
	local old = root:FindFirstChild("Rift" .. slot)
	if old then
		old:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = "Rift" .. slot
	local inst = { slot = slot, typeId = typeId, def = def, folder = f, rooms = {}, hazards = {}, origin = O, born = os.clock(), cleared = false }
	local C = Rifts.CORRIDOR
	local H = 30
	-- 입구(균열 포탈로 들어오는 자리)
	part(f, { Name = "Entry", Size = Vector3.new(30, 2, 24), CFrame = CFrame.new(O + Vector3.new(0, -1, 4)), Color = def.floorColor, Material = Enum.Material.Slate })
	wallZ(f, O.X, O.Z - 8, 34, H, nil, def.wall)
	for _, s in { -1, 1 } do
		part(f, { Name = "Wall", Size = Vector3.new(4, H, 24), CFrame = CFrame.new(O + Vector3.new(s * 17, H / 2, 4)), Color = def.wall, Material = Enum.Material.Slate })
	end
	inst.start = CFrame.lookAt(O + Vector3.new(0, 4, 2), O + Vector3.new(0, 4, 40))
	local z = O.Z + 16
	for i, ch in def.chapters do
		local c = Vector3.new(O.X, O.Y, z + ch.l / 2)
		local room = { i = i, chapter = ch, c = c, w = ch.w, l = ch.l, spawned = false, cleared = false, boss = ch.boss }
		part(f, { Name = "Floor", Size = Vector3.new(ch.w, 2, ch.l), CFrame = CFrame.new(c + Vector3.new(0, -1, 0)), Color = def.floorColor, Material = if typeId == "FROSTLORD" then Enum.Material.Glacier else Enum.Material.Slate })
		wallZ(f, c.X, c.Z - ch.l / 2 - 2, ch.w + 8, H, C.w, def.wall)
		wallZ(f, c.X, c.Z + ch.l / 2 + 2, ch.w + 8, H, if i < #def.chapters then C.w else nil, def.wall)
		for _, s in { -1, 1 } do
			part(f, { Name = "Wall", Size = Vector3.new(4, H, ch.l + 8), CFrame = CFrame.new(c + Vector3.new(s * (ch.w / 2 + 2), H / 2, 0)), Color = def.wall, Material = Enum.Material.Slate })
		end
		part(f, { Name = "Ceiling", Size = Vector3.new(ch.w + 8, 2, ch.l + 8), CFrame = CFrame.new(c + Vector3.new(0, H + 1, 0)), Color = def.wall, Material = Enum.Material.Slate, Transparency = if typeId == "KALHEUM" or typeId == "KINGSNEST" then 1 else 0 })
		local lamp = part(f, { Name = "Lamp", Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(c + Vector3.new(0, H - 4, 0)), Transparency = 1, CanCollide = false, CanQuery = false })
		glow(lamp, def.accent, math.max(ch.w, ch.l) * 0.7, 0.6)
		local deco = DECO[ch.deco]
		if deco then
			deco(f, room, def, rng, inst, ch)
		end
		-- 다음 방으로 가는 통로 + 문(이 방을 다 잡아야 열린다 — 설계)
		if i < #def.chapters then
			local cz = c.Z + ch.l / 2 + 2 + C.l / 2
			part(f, { Name = "Corridor", Size = Vector3.new(C.w, 2, C.l + 4), CFrame = CFrame.new(c.X, O.Y - 1, cz), Color = def.floorColor, Material = Enum.Material.Slate })
			for _, s in { -1, 1 } do
				part(f, { Name = "Wall", Size = Vector3.new(4, H, C.l + 4), CFrame = CFrame.new(c.X + s * (C.w / 2 + 2), H / 2, cz), Color = def.wall, Material = Enum.Material.Slate })
			end
			part(f, { Name = "Ceiling", Size = Vector3.new(C.w + 8, 2, C.l + 4), CFrame = CFrame.new(c.X, H + 1, cz), Color = def.wall, Material = Enum.Material.Slate })
			room.gate = part(f, { Name = "Gate", Size = Vector3.new(C.w, H, 2), CFrame = CFrame.new(c.X, H / 2, c.Z + ch.l / 2 + 2), Color = def.accent, Material = Enum.Material.ForceField, Transparency = 0.2 })
			z = c.Z + ch.l / 2 + 4 + C.l
		end
		table.insert(inst.rooms, room)
	end
	f.Parent = root
	return inst
end

---------------------------------------------------------------- 방 몬스터
local function rollPack(rng: Random, comp): { string }
	local ids = {}
	for id, range in comp do
		for _ = 1, rng:NextInteger(range[1], range[2]) do
			table.insert(ids, id)
		end
	end
	return ids
end

local function tagRift(inst, rec)
	if rec then
		rec.lootMult = inst.def.loot or Rifts.LOOT -- 균열: 정수 드랍률이 기하급수적으로 오른다(원작) → ×3(설계). 황금 유적은 마석 ×5
		rec.rift = inst
	end
	return rec
end

-- 히든 피스(지옥성 고문의 회랑): 기둥을 「부수기」 → 숨은 하나면 라망시스(원작: 균열 안 히든 피스로만 마주친다)
local function wireHidden(inst)
	local hc = inst.hiddenCols
	if not hc then
		return
	end
	local id = hc.room.chapter.hidden
	for _, c in hc.list do
		local anchor = Instance.new("Attachment") -- 기둥이 높아서 가운데에 달면 바닥에서 닿지 않는다 → 밑동에
		anchor.Position = Vector3.new(0, -c.Size.Y / 2 + 3, 0)
		anchor.Parent = c
		local pr = prompt(anchor, "부수기", "기둥", 1.2)
		pr.Triggered:Connect(function(p)
			if not c.Parent or not inst.alive then
				return
			end
			local at = c.Position
			fxAll({ t = "burst", pos = at, r = 5, color = Color3.fromRGB(120, 100, 100), dur = 0.5 })
			c:Destroy()
			if c == hc.hidden and not hc.found then
				hc.found = true
				local inward = if hc.room.c.X > at.X then 8 else -8
				local rec = tagRift(inst, MonsterService.spawn(id, Vector3.new(at.X + inward, hc.room.c.Y + 2, at.Z), false))
				if rec then
					rec.lootMult = nil
					rec.target = p
				end
				local who = playersIn(inst)
				noteTo(who, "히든 피스")
				for _, q in who do
					Remotes.CombatEvent:FireClient(q, { t = "shake", power = 0.5, dur = 1.5 })
				end
			end
		end)
	end
end

local function openGate(inst, room)
	room.cleared = true
	if room.gate then
		room.gate.CanCollide = false
		room.gate.Transparency = 1
		local who = playersIn(inst)
		noteTo(who, "다음 길이 열렸다")
		for _, p in who do
			Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.25, dur = 0.8 })
		end
	end
end

local startGuardian -- 아래

-- 방 하나를 다 잡았을 때(문 열기 전): 백색신전 「신전의 저주」 등 특수 규칙이 쓴다
RiftService.roomListeners = {} :: { (any, any) -> () }
-- 방에서 나온 몬스터마다(백색신전: 앞 방을 깬 만큼 강해진다)
RiftService.spawnListeners = {} :: { (any, any) -> () }

local function onSpawned(inst, rec)
	for _, f in RiftService.spawnListeners do
		pcall(f, inst, rec)
	end
end

local function spawnRoom(inst, room)
	room.spawned = true
	local ch = room.chapter
	if ch.boss then
		startGuardian(inst, room)
		return
	end
	local rng = Random.new()
	room.waveLeft = room.waveLeft or (ch.waves or 1)
	local function roomDone()
		room.waveLeft -= 1
		if room.waveLeft > 0 and inst.alive then -- 웨이브(빙하굴 토템·핏빛성채 도개교, 원작: 버텨야 한다)
			local who = playersIn(inst, room)
			noteTo(who, string.format("웨이브 %d/%d", (ch.waves or 1) - room.waveLeft + 1, ch.waves or 1))
			task.delay(2, function()
				if inst.alive then
					spawnRoom(inst, room)
				end
			end)
			return
		end
		for _, f in RiftService.roomListeners do
			pcall(f, inst, room)
		end
		openGate(inst, room)
	end
	for _, comp in ch.packs or {} do
		local ids = rollPack(rng, comp)
		local entries = {}
		for k, id in ids do
			local x = rng:NextNumber(-room.w / 2 + 8, room.w / 2 - 8)
			local zz = rng:NextNumber(-room.l / 6, room.l / 2 - 10)
			table.insert(entries, { id = id, pos = room.c + Vector3.new(x, 2, zz) })
			if k > 12 then
				break
			end
		end
		local lastWave = room.waveLeft <= 1
		-- 중간 보스(핏빛성채 시체골렘·녹색 탄광 고블린 폭탄병) · 마지막 웨이브 보스(빙하굴 카툼바·낙원의 섬 일루마니카): 무리와 함께, 정예 없음
		local extra = (ch.midboss and room.waveLeft == (ch.waves or 1) and ch.midboss) or (lastWave and ch.waveBoss)
		if extra then
			table.insert(entries, { id = extra, pos = room.c + Vector3.new(0, 2, room.l / 4) })
		end
		local group = MonsterService.spawnMixed(entries, roomDone, { noNav = true, eliteChance = if ch.noElite or extra then 0 else 0.5 }) -- 일반 필드에서 나오지 않는 정예(원작) → 무리 절반에 정예 하나(설계)
		for _, m in group.members do
			tagRift(inst, m)
			onSpawned(inst, m)
			if extra and Monsters.list[extra] and m.def.name == Monsters.list[extra].name then
				noteTo(playersIn(inst, room), m.def.name)
			end
		end
		room.group = group
		if #group.members == 0 then
			roomDone()
		end
	end
	-- 희귀종(니바로크): 가끔 한 마리 섞인다(설계)
	if ch.rare and rng:NextNumber() < ch.rare.chance then
		local r = tagRift(inst, MonsterService.spawn(ch.rare.id, room.c + Vector3.new(rng:NextNumber(-room.w / 3, room.w / 3), 2, room.l / 4), false))
		if r then
			noteTo(playersIn(inst, room), r.def.name)
		end
	end
	-- 임프(원작 7등급, 기획서 「균열 공용」): 1~7층 균열 방에 가끔 한 마리 섞여 든다(설계 12%) — 방을 깨는 데는 세지 않는다
	if (inst.floor or 99) <= 7 and room.waveLeft == (ch.waves or 1) and rng:NextNumber() < 0.12 then
		local r = tagRift(inst, MonsterService.spawn("Imp", room.c + Vector3.new(rng:NextNumber(-room.w / 3, room.w / 3), 2, rng:NextNumber(0, room.l / 3)), false))
		if r then
			onSpawned(inst, r)
		end
	end
end

---------------------------------------------------------------- 수호자 패턴 (원작 패턴 이름, 수치·타이밍은 설계)
local GUARD = {}

-- 천계의 창지기 밀라옐: 1페이즈 [재귀] / 2페이즈 [빛의 가호]+[혜성분열] / 3페이즈 광폭화 [강림]
GUARD.Milayel = function(inst, room, rec)
	local HOLY = Color3.fromRGB(255, 230, 140)
	local phase, stacks = 1, 0
	local nextRecall, nextComet, nextGuard, nextSpirit = os.clock() + 4, math.huge, math.huge, math.huge
	local guardUntil = 0
	while not rec.dead and inst.alive do
		task.wait(0.25)
		local now = os.clock()
		local frac = rec.hp / rec.def.hp
		-- 천공 마법진(설계): 하나라도 서 있으면 받는 피해 −40%. [빛의 가호]: 쿨 동안 내구성 크게 증가 → 받는 피해 −25%
		local circles = 0
		for _, d in inst.devices or {} do
			if not d.dead then
				circles += 1
			end
		end
		rec.takenMult = (if circles > 0 then 0.6 else 1) * (if now < guardUntil then 0.75 else 1)
		local who = playersIn(inst, room)
		if #who == 0 then
			continue
		end
		if phase == 1 and frac <= 0.6 then
			phase = 2
			nextComet, nextGuard = now + 2, now
			noteTo(who, "밀라옐 · 2페이즈")
		elseif phase == 2 and frac <= 0.25 then
			phase = 3 -- 광폭화 [강림]: 빛의 날개가 돋아 날아오른다 → 빨라지고 빛의 정령을 불러들인다
			rec.def.speed *= 1.35
			rec.hum.WalkSpeed = rec.def.speed
			nextSpirit = now
			noteTo(who, "강림")
			fxAll({ t = "burst", pos = rec.root.Position, r = 14, color = HOLY, dur = 0.9 })
		end
		if phase >= 2 and now >= nextGuard then -- [빛의 가호]: 생명력을 대폭 회복, 쿨 동안 내구성 증가(원작)
			nextGuard = now + 30
			guardUntil = now + 12
			setHp(rec, rec.hp + rec.def.hp * 0.1)
			noteTo(who, "빛의 가호")
			fxAll({ t = "burst", pos = rec.root.Position, r = 9, color = HOLY, dur = 0.8 })
		end
		if phase >= 3 and now >= nextSpirit then
			nextSpirit = now + 20
			local alive = 0
			for _, s in inst.spirits or {} do
				if not s.dead then
					alive += 1
				end
			end
			inst.spirits = inst.spirits or {}
			for k = 1, math.min(3, 5 - alive) do
				local a = k / 3 * math.pi * 2
				local s = tagRift(inst, MonsterService.spawn("LightSpirit", rec.root.Position + Vector3.new(math.cos(a) * 8, 0, math.sin(a) * 8), false))
				if s then
					s.target = who[math.random(#who)]
					table.insert(inst.spirits, s)
				end
			end
		end
		if now >= nextRecall and not rec.attacking then -- [재귀]: 회피 불가 창 투척, 던질 때마다 위력이 조금씩 오른다 → 시간이 지나면 손으로 돌아온다(원작)
			nextRecall = now + (if phase == 1 then 6 elseif phase == 2 then 8 else 5)
			local tgt = who[math.random(#who)]
			local tr = rootOf(tgt)
			if tr then
				rec.attacking = true
				rec.hum:MoveTo(rec.root.Position)
				local a = rec.root.Position + Vector3.new(0, 2, 0)
				local dir = Vector3.new(tr.Position.X - a.X, 0, tr.Position.Z - a.Z)
				local b = a + (if dir.Magnitude > 0.1 then dir.Unit else Vector3.new(0, 0, 1)) * 70
				fxAll({ t = "beam", a = a, b = b, w = 0.6, h = 0.6, color = HOLY, hold = 0.9, dur = 0.2 })
				local mult = 0.9 + 0.12 * stacks
				stacks += 1
				task.delay(0.9, function()
					if rec.dead then
						return
					end
					rec.attacking = false
					fxAll({ t = "beam", a = a, b = b, w = 1.4, h = 1.4, color = HOLY, hold = 0.1, dur = 0.3 })
					for _, p in Players:GetPlayers() do
						local pr = rootOf(p)
						if pr and segDist(pr.Position, a, b) <= 3.5 and math.abs(pr.Position.Y - a.Y) < 10 then
							CombatService.damagePlayer(p, rec.def.atk * mult, a, { source = rec, trap = true, element = "holy", knock = 6, stagger = 0.3 })
						end
					end
					task.wait(1.6) -- 돌아오는 창(같은 길, 위력 60%)
					if rec.dead then
						return
					end
					local back = rec.root.Position + Vector3.new(0, 2, 0)
					fxAll({ t = "beam", a = b, b = back, w = 1.2, h = 1.2, color = HOLY, hold = 0.1, dur = 0.3 })
					for _, p in Players:GetPlayers() do
						local pr = rootOf(p)
						if pr and segDist(pr.Position, b, back) <= 3 and math.abs(pr.Position.Y - back.Y) < 10 then
							CombatService.damagePlayer(p, rec.def.atk * mult * 0.6, b, { source = rec, trap = true, element = "holy" })
						end
					end
				end)
			end
		end
		if phase >= 2 and now >= nextComet then -- [혜성분열]: 하늘 위로 창이 수십 갈래로 나뉘어 비처럼 쏟아진다(원작)
			nextComet = now + (if phase == 2 then 13 else 9)
			noteTo(who, "혜성분열")
			local spots = {}
			for _, p in who do
				local pr = rootOf(p)
				if pr then
					table.insert(spots, Vector3.new(pr.Position.X, room.c.Y, pr.Position.Z))
				end
			end
			for _ = 1, 18 do
				table.insert(spots, room.c + Vector3.new(math.random(-room.w / 2 + 6, room.w / 2 - 6), 0, math.random(-room.l / 2 + 6, room.l / 2 - 6)))
			end
			for _, g in spots do
				fxAll({ t = "zone", pos = g + Vector3.new(0, 0.3, 0), r = 4.5, color = HOLY, hold = 1.4, dur = 0.2 })
			end
			task.delay(1.4, function()
				if rec.dead then
					return
				end
				for _, g in spots do
					fxAll({ t = "beam", a = g + Vector3.new(0, 40, 0), b = g, w = 0.5, h = 0.5, color = HOLY, hold = 0.05, dur = 0.25 })
				end
				for _, p in Players:GetPlayers() do
					local pr = rootOf(p)
					if pr then
						for _, g in spots do
							if flat(pr.Position, g) <= 4.5 and math.abs(pr.Position.Y - g.Y) < 12 then
								CombatService.damagePlayer(p, rec.def.atk * 0.9, g, { source = rec, element = "holy", magic = true, knock = 3 })
								break
							end
						end
					end
				end
			end)
		end
	end
end

-- 레드 드래곤: [붉은 숨결](원작, 웬만해선 즉사기) — 길게 숨을 모은 뒤 부채꼴, 기둥 뒤에 숨으면 막힌다(설계)
--   드래곤 공통 스킬(원작: 전부 보유, 내용 미상 → 설계): 날갯짓(밀쳐내기), 용의 위압(2페이즈, 잠깐 굳음)
GUARD.RedDragon = function(inst, room, rec)
	local FIRE = Color3.fromRGB(255, 90, 30)
	local nextBreath, nextWing, nextFear = os.clock() + 8, os.clock() + 14, math.huge
	local phase = 1
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local covers = {}
	for _, d in inst.folder:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Cover" then
			table.insert(covers, d)
		end
	end
	params.FilterDescendantsInstances = covers
	while not rec.dead and inst.alive do
		task.wait(0.25)
		local now = os.clock()
		local who = playersIn(inst, room)
		if #who == 0 then
			continue
		end
		if phase == 1 and rec.hp / rec.def.hp <= 0.5 then
			phase = 2
			nextFear = now + 1
			noteTo(who, "레드 드래곤 · 2페이즈")
		end
		if phase == 2 and now >= nextFear and not rec.attacking then
			nextFear = now + 25
			noteTo(who, "용의 위압")
			fxAll({ t = "disc", pos = rec.root.Position, r = 40, color = FIRE, dur = 0.8 })
			for _, p in who do
				local pr = rootOf(p)
				if pr and flat(pr.Position, rec.root.Position) <= 40 and MonsterService.statusPlayer then
					MonsterService.statusPlayer(p, { stun = 1.2 })
					Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.5, dur = 1 })
				end
			end
		end
		if now >= nextWing and not rec.attacking then -- 날갯짓: 주변을 밀쳐낸다
			nextWing = now + 14
			local c = rec.root.Position
			fxAll({ t = "zone", pos = Vector3.new(c.X, room.c.Y + 0.3, c.Z), r = 18, color = Color3.fromRGB(255, 180, 120), hold = 0.8, dur = 0.2 })
			task.delay(0.8, function()
				if not rec.dead then
					fxAll({ t = "burst", pos = rec.root.Position, r = 18, color = Color3.fromRGB(255, 200, 150), dur = 0.5 })
					hitCircle(rec, rec.root.Position, 18, 0.8, { source = rec, knock = 22, stagger = 0.5 })
				end
			end)
		end
		if now >= nextBreath and not rec.attacking then
			nextBreath = now + (if phase == 1 then 16 else 12)
			local tgt = who[math.random(#who)]
			local tr = rootOf(tgt)
			if tr then
				rec.attacking = true
				rec.nextAttack = now + 4
				rec.hum:MoveTo(rec.root.Position)
				local c = rec.root.Position
				local look = Vector3.new(tr.Position.X - c.X, 0, tr.Position.Z - c.Z)
				look = if look.Magnitude > 0.1 then look.Unit else Vector3.new(0, 0, -1)
				rec.root.CFrame = CFrame.lookAt(c, c + look)
				noteTo(who, "붉은 숨결")
				-- 부채꼴 예고(원 여러 개로)
				local RANGE, HALF = 70, math.rad(35)
				for d = 12, RANGE, 12 do
					for k = -2, 2 do
						local a = k / 2 * HALF
						local dir = CFrame.Angles(0, a, 0) * look
						local g = c + dir * d
						fxAll({ t = "zone", pos = Vector3.new(g.X, room.c.Y + 0.3, g.Z), r = 3 + d * 0.12, color = FIRE, hold = 2.5, dur = 0.2 })
					end
				end
				task.delay(2.5, function()
					if rec.dead then
						return
					end
					rec.attacking = false
					local mouth = rec.root.Position + look * 6 * rec.def.scale / 3 + Vector3.new(0, 4, 0)
					for d = 10, RANGE, 10 do
						for k = -2, 2 do
							local dir = CFrame.Angles(0, k / 2 * HALF, 0) * look
							local g = c + dir * d
							fxAll({ t = "burst", pos = Vector3.new(g.X, room.c.Y + 2, g.Z), r = 3 + d * 0.1, color = FIRE, dur = 0.6 })
						end
					end
					for _, p in Players:GetPlayers() do
						local pr = rootOf(p)
						if pr then
							local to = Vector3.new(pr.Position.X - c.X, 0, pr.Position.Z - c.Z)
							local dist = to.Magnitude
							if dist <= RANGE and dist > 0.1 and math.acos(math.clamp(to.Unit:Dot(look), -1, 1)) <= HALF then
								local hit = Workspace:Raycast(mouth, pr.Position - mouth, params)
								if hit then
									Remotes.CombatEvent:FireClient(p, { t = "note", text = "기둥 뒤에 숨었다" })
								else
									CombatService.damagePlayer(p, rec.def.atk * 3.2, c, { source = rec, trap = true, magic = true, element = "fire", knock = 10 })
									if MonsterService.statusPlayer then
										MonsterService.statusPlayer(p, { poison = { dps = rec.def.atk * 0.05, dur = 4 } }) -- 화상(설계)
									end
								end
							end
						end
					end
				end)
			end
		end
	end
end

-- 이블루스: [이교 제단](원작) — 단 한 번 제단을 만들고, 쓰러지면 제단 위에서 최대 3번 되살아난다 → 제단을 부숴야 한다
GUARD.Ebilus = function(inst, room, rec)
	local at = room.c + Vector3.new(0, 2, room.l / 2 - 14)
	local altar = MonsterService.spawn("EbilusAltar", at, false)
	inst.devices = { altar }
	local lives = 3
	local who0 = playersIn(inst, room)
	noteTo(who0, "이교 제단")
	rec.onLethal = function(r)
		if altar and not altar.dead and lives > 0 then
			lives -= 1
			setHp(r, r.def.hp * 0.5)
			r.status = {}
			r.model:PivotTo(CFrame.new(altar.root.Position + Vector3.new(0, 4, -6)))
			fxAll({ t = "burst", pos = altar.root.Position, r = 10, color = Color3.fromRGB(120, 240, 160), dur = 0.9 })
			noteTo(playersIn(inst, room), string.format("제단 위에서 되살아났다 (남은 부활 %d)", lives))
			return true
		end
		return false
	end
	local broken = false
	while not rec.dead and inst.alive do
		task.wait(0.5)
		if not broken and altar and altar.dead then
			broken = true
			noteTo(playersIn(inst, room), "이교 제단이 무너졌다")
		end
	end
end

-- 와이번 로드(설계): 내리꽂기(표식 뒤 그 자리로 덮친다), 2페이즈 「왕의 포효」(와이번을 부르고 빨라진다)
GUARD.WyvernLord = function(inst, room, rec)
	local nextDive = os.clock() + 7
	local phase = 1
	while not rec.dead and inst.alive do
		task.wait(0.25)
		local now = os.clock()
		local who = playersIn(inst, room)
		if #who == 0 then
			continue
		end
		if phase == 1 and rec.hp / rec.def.hp <= 0.5 then
			phase = 2
			rec.def.speed *= 1.2
			rec.def.atk *= 1.15
			rec.hum.WalkSpeed = rec.def.speed
			noteTo(who, "왕의 포효")
			for k = 1, 2 do
				local a = k * math.pi
				tagRift(inst, MonsterService.spawn("Wyvern", rec.root.Position + Vector3.new(math.cos(a) * 10, 0, math.sin(a) * 10), false))
			end
		end
		if now >= nextDive and not rec.attacking then
			nextDive = now + (if phase == 1 then 12 else 9)
			local tr = rootOf(who[math.random(#who)])
			if tr then
				rec.attacking = true
				local g = Vector3.new(tr.Position.X, room.c.Y, tr.Position.Z)
				fxAll({ t = "zone", pos = g + Vector3.new(0, 0.3, 0), r = 10, color = Color3.fromRGB(230, 200, 140), hold = 1.3, dur = 0.2 })
				task.delay(1.3, function()
					if rec.dead then
						return
					end
					rec.model:PivotTo(CFrame.new(g + Vector3.new(0, 6, 0)))
					fxAll({ t = "burst", pos = g + Vector3.new(0, 2, 0), r = 10, color = Color3.fromRGB(230, 200, 140), dur = 0.6 })
					hitCircle(rec, g, 10, 1.4, { source = rec, knock = 14, stagger = 0.5 })
					rec.attacking = false
				end)
			end
		end
	end
end

-- 서리군주(설계): 2페이즈 「얼음 왕좌의 권능」 — 주변이 얼어붙는다(넓은 원, 맞으면 묶임)
GUARD.FrostLord = function(inst, room, rec)
	local ICE = Color3.fromRGB(170, 230, 255)
	local phase, nextNova = 1, math.huge
	while not rec.dead and inst.alive do
		task.wait(0.25)
		local now = os.clock()
		local who = playersIn(inst, room)
		if #who == 0 then
			continue
		end
		if phase == 1 and rec.hp / rec.def.hp <= 0.5 then
			phase = 2
			nextNova = now + 1
			noteTo(who, "얼음 왕좌의 권능")
		end
		if phase == 2 and now >= nextNova and not rec.attacking then
			nextNova = now + 15
			rec.attacking = true
			local c = rec.root.Position
			fxAll({ t = "zone", pos = Vector3.new(c.X, room.c.Y + 0.3, c.Z), r = 22, color = ICE, hold = 1.6, dur = 0.2 })
			task.delay(1.6, function()
				if rec.dead then
					return
				end
				rec.attacking = false
				fxAll({ t = "burst", pos = c, r = 22, color = ICE, dur = 0.7 })
				for _, p in Players:GetPlayers() do
					local pr = rootOf(p)
					if pr and flat(pr.Position, c) <= 22 and math.abs(pr.Position.Y - c.Y) < 14 then
						CombatService.damagePlayer(p, rec.def.atk * 1.0, c, { source = rec, element = "frost", magic = true })
						if MonsterService.statusPlayer then
							MonsterService.statusPlayer(p, { root = 2 })
						end
					end
				end
			end)
		end
	end
end

-- 지옥성 타우르부르드(설계 패턴, 정수 액티브 일곱과 짝): [지옥불 내려찍기]·[화염 기둥](def) + [사슬 포박]·[검은 불꽃]·[지옥견 부르기]
--   2페이즈(60%) [지옥문]: 방 네 귀퉁이에서 불길이 주기적으로 솟는다 / 3페이즈(25%) [광폭]: 빨라지고 세진다
GUARD.Taurburd = function(inst, room, rec)
	local FIRE = Color3.fromRGB(255, 80, 40)
	local BLACK = Color3.fromRGB(60, 20, 30)
	local now0 = os.clock()
	local phase = 1
	local nextChain, nextBreath, nextHounds, nextGate = now0 + 10, now0 + 16, now0 + 6, math.huge
	local gates = {}
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			table.insert(gates, room.c + Vector3.new(sx * room.w / 3, 0, sz * room.l / 3))
		end
	end
	while not rec.dead and inst.alive do
		task.wait(0.25)
		local now = os.clock()
		local who = playersIn(inst, room)
		if #who == 0 then
			continue
		end
		local frac = rec.hp / rec.def.hp
		if phase == 1 and frac <= 0.6 then
			phase = 2
			nextGate = now + 1
			noteTo(who, "지옥문")
			for _, g in gates do
				fxAll({ t = "burst", pos = g + Vector3.new(0, 3, 0), r = 8, color = FIRE, dur = 0.8 })
			end
		elseif phase == 2 and frac <= 0.25 then
			phase = 3
			rec.def.speed *= 1.3
			rec.hum.WalkSpeed = rec.def.speed
			rec.def.atk *= 1.2
			noteTo(who, "광폭")
			for _, p in who do
				Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.6, dur = 1.5 })
			end
		end
		if now >= nextGate then -- [지옥문]: 네 귀퉁이 불길
			nextGate = now + (if phase == 3 then 4 else 5)
			for _, g in gates do
				fxAll({ t = "zone", pos = g + Vector3.new(0, 0.3, 0), r = 11, color = FIRE, hold = 1.2, dur = 0.2 })
			end
			task.delay(1.2, function()
				if rec.dead then
					return
				end
				for _, g in gates do
					fxAll({ t = "burst", pos = g + Vector3.new(0, 2, 0), r = 11, color = FIRE, dur = 0.5 })
					hitCircle(rec, g, 11, 0.6, { source = rec, magic = true, element = "fire" })
				end
			end)
		end
		if now >= nextHounds then -- [지옥견 부르기]
			nextHounds = now + 30
			inst.adds = inst.adds or {}
			local alive = 0
			for _, a in inst.adds do
				if not a.dead then
					alive += 1
				end
			end
			for k = 1, math.min(3, 6 - alive) do
				local a = tagRift(inst, MonsterService.spawn("HellHound", rec.root.Position + Vector3.new((k - 2) * 8, 0, -10), false))
				if a then
					a.target = who[math.random(#who)]
					table.insert(inst.adds, a)
				end
			end
			noteTo(who, "지옥견 부르기")
		end
		if rec.attacking then
			continue
		end
		if now >= nextChain then -- [사슬 포박]: 가장 멀리 있는 사람을 끌어와 묶는다
			nextChain = now + (if phase == 3 then 13 else 18)
			local far, fd = nil, 0
			for _, p in who do
				local pr = rootOf(p)
				local d = pr and flat(pr.Position, rec.root.Position) or 0
				if d > fd then
					far, fd = p, d
				end
			end
			local fr = far and rootOf(far)
			if fr and fd > 14 then
				fxAll({ t = "beam", a = rec.root.Position, b = fr.Position, w = 0.6, h = 0.6, color = Color3.fromRGB(110, 100, 100), hold = 0.6, dur = 0.3 })
				local look = Vector3.new(fr.Position.X - rec.root.Position.X, 0, fr.Position.Z - rec.root.Position.Z).Unit
				local to = rec.root.Position + look * 9
				to = SafeSpot.blink(fr.Position, Vector3.new(to.X, fr.Position.Y, to.Z), { rec.model }, rec.root.Position)
				far.Character:PivotTo(CFrame.lookAt(Vector3.new(to.X, to.Y, to.Z), Vector3.new(rec.root.Position.X, fr.Position.Y, rec.root.Position.Z)))
				CombatService.damagePlayer(far, rec.def.atk * 0.6, rec.root.Position, { source = rec })
				if MonsterService.statusPlayer then
					MonsterService.statusPlayer(far, { root = 1.5 })
				end
				Remotes.CombatEvent:FireClient(far, { t = "note", text = "사슬 포박" })
			end
		elseif now >= nextBreath then -- [검은 불꽃]: 부채꼴
			nextBreath = now + (if phase == 3 then 11 else 16)
			local tr = rootOf(who[math.random(#who)])
			if tr then
				rec.attacking = true
				rec.hum:MoveTo(rec.root.Position)
				local c = rec.root.Position
				local look = Vector3.new(tr.Position.X - c.X, 0, tr.Position.Z - c.Z)
				look = if look.Magnitude > 0.1 then look.Unit else Vector3.new(0, 0, -1)
				rec.root.CFrame = CFrame.lookAt(c, c + look)
				noteTo(who, "검은 불꽃")
				local RANGE, HALF = 56, math.rad(35)
				for d = 12, RANGE, 11 do
					for k = -2, 2 do
						local g = c + (CFrame.Angles(0, k / 2 * HALF, 0) * look) * d
						fxAll({ t = "zone", pos = Vector3.new(g.X, room.c.Y + 0.3, g.Z), r = 3 + d * 0.12, color = BLACK, hold = 1.8, dur = 0.2 })
					end
				end
				task.delay(1.8, function()
					if rec.dead then
						return
					end
					rec.attacking = false
					for d = 10, RANGE, 10 do
						local g = c + look * d
						fxAll({ t = "burst", pos = Vector3.new(g.X, room.c.Y + 2, g.Z), r = 4 + d * 0.1, color = BLACK, dur = 0.6 })
					end
					for _, p in Players:GetPlayers() do
						local pr = rootOf(p)
						if pr then
							local to = Vector3.new(pr.Position.X - c.X, 0, pr.Position.Z - c.Z)
							if to.Magnitude <= RANGE and to.Magnitude > 0.1 and math.acos(math.clamp(to.Unit:Dot(look), -1, 1)) <= HALF then
								CombatService.damagePlayer(p, rec.def.atk * 2.4, c, { source = rec, magic = true, element = "fire", knock = 10 })
							end
						end
					end
				end)
			end
		end
	end
end

local function clearBoss(inst)
	for _, r in { inst.guardian, table.unpack(inst.devices or {}) } do
		if r and not r.dead then
			MonsterService.remove(r)
		end
	end
	for _, r in inst.adds or {} do
		if not r.dead then
			MonsterService.remove(r)
		end
	end
	for _, r in inst.spirits or {} do
		if not r.dead then
			MonsterService.remove(r)
		end
	end
	inst.guardian, inst.devices, inst.adds, inst.spirits = nil, nil, nil, nil
end

startGuardian = function(inst, room)
	local ch = room.chapter
	local back = room.c + Vector3.new(0, 2, room.l / 4)
	-- 변종 수호자(원작: 아주 드문 확률로 기존 수호자가 아닌 다른 몬스터 — 핏빛성채 캠보르미어·빙하굴 키르뒤·발란티스 묘궁 가챠본)
	local bossId = ch.boss
	if ch.variant and (inst.forceVariant or math.random() < ch.variant.chance) then
		bossId = ch.variant.id
	end
	local rec = MonsterService.spawn(bossId, back, false)
	if not rec then
		return
	end
	onSpawned(inst, rec)
	tagRift(inst, rec)
	rec.lootMult = nil -- 수호자 정수는 원작대로 33%(균열 배수 없음)
	rec.home = back
	inst.guardian = rec
	inst.devices = {}
	for _, d in ch.devices or {} do
		local dv = MonsterService.spawn(d.id, room.c + d.at + Vector3.new(0, 2, 0), false)
		if dv then
			table.insert(inst.devices, dv)
		end
	end
	inst.adds = {}
	for id, n in ch.adds or {} do
		for k = 1, n do
			local a = tagRift(inst, MonsterService.spawn(id, back + Vector3.new((k - (n + 1) / 2) * 14, 0, -10), false))
			if a then
				table.insert(inst.adds, a)
			end
		end
	end
	local who = playersIn(inst, room)
	rec.target = who[1]
	noteTo(who, rec.def.name)
	for _, p in who do
		Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.35, dur = 1.2 })
	end
	if bossId ~= ch.boss then
		noteTo(who, "변종 균열")
	end
	local script = GUARD[bossId]
	if script then
		task.spawn(function()
			local ok, err = pcall(script, inst, room, rec)
			if not ok then
				warn("[Rift] 수호자 패턴 오류:", err)
			end
		end)
	end
end

---------------------------------------------------------------- 클리어·나가기
local function exitStele(inst, room, side: number, label: string, choice: string)
	local at = room.c + Vector3.new(side * 16, 0, room.l / 2 - 8)
	local s = part(inst.folder, { Name = "ExitPortal", Size = Vector3.new(7, 12, 1.6), CFrame = CFrame.new(at + Vector3.new(0, 6, 0)), Color = Color3.fromRGB(40, 36, 44), Material = Enum.Material.Slate })
	local rune = part(inst.folder, { Name = "Rune", Size = Vector3.new(4.6, 8, 0.2), CFrame = s.CFrame * CFrame.new(0, 0.4, -0.85), Color = inst.def.accent, Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
	glow(rune, inst.def.accent, 18, 1.2)
	local pr = prompt(s, "들어가기", label, 0.5)
	pr.Triggered:Connect(function(p)
		if where[p] == inst and RiftService.onExit then
			where[p] = nil
			p:SetAttribute("RiftType", nil)
			RiftService.onExit(p, choice, inst)
		end
	end)
	DungeonRun.addWaitPrompt(s)
end

local function onCleared(inst)
	if inst.cleared then
		return
	end
	inst.cleared = true
	inst.clearedAt = os.clock()
	local room = inst.rooms[#inst.rooms]
	local f = inst.def.floor
	-- 지역이 있는 층(2층·7층)은 지역 이름으로: 1층 균열은 마석을 바치는 2층 지역(nextDir), 돌아가기는 균열이 열렸던 지역
	local nextRegion = if f == 1 then inst.def.nextDir else nil
	local backRegion = inst.ret and inst.ret.region
	exitStele(inst, room, -1, string.format("%d층 · %s", f + 1, Dungeon.floorName(f + 1, nextRegion)), "NEXT")
	exitStele(inst, room, 1, string.format("%d층 · %s", f, Dungeon.floorName(f, backRegion)), "BACK")
	local who = playersIn(inst)
	noteTo(who, "균열 클리어")
	for _, p in who do
		notify(p, "균열 클리어 · " .. inst.def.name, "reward")
		Remotes.CombatEvent:FireClient(p, { t = "shake", power = 0.3, dur = 1.5 })
	end
	if RiftService.onCleared then
		task.spawn(RiftService.onCleared, inst)
	end
end

-- 수호자 처치: 균열 클리어 + 상위 수호자 처치 보너스 경험치(원작 +3, 8층 이상 +5 → 1점 = 다음 레벨까지 5%, 설계)
local function onKill(rec, damagers)
	local inst = rec.rift
	if not inst or rec ~= inst.guardian then
		return
	end
	local B = Rifts.GUARDIAN_BONUS
	local points = if (inst.def.floor or 1) >= B.deepFrom then B.deep else B.default
	local RS = Rifts.RIFT_STONE
	local deep = (inst.def.floor or 1) >= B.deepFrom
	for p, dmg in damagers do
		local d = p.Parent and dmg > 0 and PlayerData.get(p)
		if d then
			local bonus = math.floor(Progression.expToNext(d.level or 1) * points * Rifts.BONUS_PER_POINT)
			PlayerData.addExp(p, bonus)
			Remotes.CombatEvent:FireClient(p, { t = "reward", exp = bonus })
			notify(p, string.format("상위 수호자 처치 보너스 · 경험치 +%d", bonus), "reward")
			-- 균열석(12-10): 종족 강화 6단계 재료
			if math.random() < RS.chance then
				local r = if deep then RS.deepCount else RS.count
				local n = math.random(r[1], r[2])
				PlayerData.update(p, function(data)
					data.items.RiftStone = (data.items.RiftStone or 0) + n
				end)
				notify(p, string.format("균열석 +%d", n), "reward")
				local ok, eq = pcall(require, script.Parent.EquipmentService)
				if ok and eq.push then
					eq.push(p)
				end
			end
		end
	end
	for _, r in inst.adds or {} do
		if not r.dead then
			MonsterService.remove(r)
		end
	end
	for _, r in inst.spirits or {} do
		if not r.dead then
			MonsterService.remove(r)
		end
	end
	onCleared(inst)
end

local function destroy(inst)
	inst.alive = false
	for _, rec in MonsterService.active do
		if rec.rift == inst and not rec.dead then
			MonsterService.remove(rec)
		end
	end
	clearBoss(inst)
	for _, room in inst.rooms do
		if room.group then
			for _, m in room.group.members do
				if not m.dead then
					MonsterService.remove(m)
				end
			end
		end
	end
	if inst.folder then
		inst.folder:Destroy()
	end
	if instances[inst.slot] == inst then
		instances[inst.slot] = nil
	end
end

---------------------------------------------------------------- 바깥에서 쓰는 것
-- 새 균열을 연다(빈 슬롯, 없으면 가장 오래된 클리어 균열을 치운다). typeId 없으면 그 층 종류 중 랜덤(원작)
function RiftService.open(floor: number, typeId: string?)
	local pool = Rifts.BY_FLOOR[floor]
	if not typeId then
		typeId = pool[math.random(#pool)]
	end
	-- 한 층에 균열은 하나: 같은 층의 아직 안 깬 균열에 아무도 없으면 치운다(개발 명령으로 새로 열 때 남는 것)
	for _, it in instances do
		if it.floor == floor and not it.cleared and #playersIn(it) == 0 then
			destroy(it)
		end
	end
	-- 자리: 빈 곳 → 끝난(클리어) 것 중 오래된 곳 → 차례(다른 층 균열에 사람이 있는 자리를 되도록 건드리지 않게)
	local slot = nil
	for i = 1, #Rifts.SLOTS do
		if not instances[i] then
			slot = i
			break
		end
	end
	if not slot then
		local best = math.huge
		for i, it in instances do
			if it.cleared and (it.clearedAt or 0) < best then
				slot, best = i, it.clearedAt or 0
			end
		end
	end
	if not slot then
		slot = (lastSlot % #Rifts.SLOTS) + 1
	end
	lastSlot = slot
	local old = instances[slot]
	if old then
		for p, i in where do
			if i == old then
				where[p] = nil
				p:SetAttribute("RiftType", nil)
				if RiftService.onExit then
					RiftService.onExit(p, "BACK", old)
				end
			end
		end
		destroy(old)
	end
	local inst = build(slot, typeId, Random.new())
	inst.alive = true
	inst.floor = floor
	wireHidden(inst)
	instances[slot] = inst
	return inst
end

function RiftService.enter(player: Player, inst): boolean
	if not inst or not inst.alive or not player.Character then
		return false
	end
	teleport(player, inst.start) -- 스트리밍을 기다리는 동안 감시(tick)가 「균열 밖」으로 보지 않게, 옮긴 뒤에 등록
	if not inst.alive then
		return false
	end
	where[player] = inst
	player:SetAttribute("RiftType", inst.typeId)
	require(script.Parent.MainQuestService).event(player, "rift") -- 12-23 메인 퀘스트
	if DungeonRun.inRun(player) then
		player:SetAttribute("RunFloorName", "균열 · " .. inst.def.name)
	end
	Remotes.CombatEvent:FireClient(player, { t = "note", text = inst.def.name })
	if inst.def.fieldNote then
		task.delay(1.5, function()
			Remotes.CombatEvent:FireClient(player, { t = "note", text = inst.def.fieldNote })
		end)
	end
	pcall(CombatService.refreshStats, player, false)
	return true
end

function RiftService.instanceOf(player: Player)
	return where[player]
end

-- 디버그: 수호자 방 앞으로(앞 방은 연 셈 친다)
function RiftService.toBoss(player: Player)
	local inst = where[player]
	if not inst then
		return false
	end
	for i = 1, #inst.rooms - 1 do
		local room = inst.rooms[i]
		room.spawned = true
		openGate(inst, room)
	end
	local last = inst.rooms[#inst.rooms]
	teleport(player, CFrame.lookAt(last.c + Vector3.new(0, 4, -last.l / 2 + 6), last.c + Vector3.new(0, 4, 0)))
	return true
end

---------------------------------------------------------------- 필드 효과·감시
-- 서리군주의 궁전(설계): 냉기 내성 −50
table.insert(CombatService.statOverrides, function(player: Player, s)
	local t = player:GetAttribute("RiftType")
	local def = t and Rifts.list[t]
	if def and (def.frostRes or def.res) then
		local totals = s.totals or {}
		local res = def.res or { frost = def.frostRes }
		for el, add in res do
			local r = (totals["res_" .. el] or 0) + (totals.resAll or 0) + add
			s.elemRes[el] = if r >= 0 then math.min(0.8, r / (r + 100)) else math.max(-0.5, r / 100)
		end
	end
	if def and def.moveMult then -- 빙하굴 [저체온증](원작: 민첩 수치 대폭 하락) → 이동 속도 −15%(설계)
		s.moveSpeed *= def.moveMult
	end
end)

local function tick(dt: number)
	for _, p in Players:GetPlayers() do
		local r = rootOf(p)
		local inst = where[p]
		if inst then
			local slot = r and Rifts.slotAt(r.Position)
			if not r or slot ~= inst.slot or not inst.alive then -- 쓰러져 광장으로 갔거나 다른 데로 옮겨졌다
				where[p] = nil
				p:SetAttribute("RiftType", nil)
				pcall(CombatService.refreshStats, p, false)
			elseif r.Position.Y < inst.origin.Y - 40 then
				teleport(p, inst.start)
			end
		end
	end
	for _, inst in instances do
		if not inst.alive then
			continue
		end
		for _, room in inst.rooms do
			if not room.spawned then
				for _, p in playersIn(inst, room) do
					local r = rootOf(p)
					if r and inRoom(room, r.Position, -4) then
						spawnRoom(inst, room)
						break
					end
				end
			end
		end
		-- 수호자 방이 30초 넘게 비면 처음 상태로(설계)
		local last = inst.rooms[#inst.rooms]
		if last.spawned and not inst.cleared then
			if #playersIn(inst, last) > 0 then
				inst.bossEmptySince = nil
			else
				inst.bossEmptySince = inst.bossEmptySince or os.clock()
				if os.clock() - inst.bossEmptySince > 30 then
					clearBoss(inst)
					last.spawned = false
					inst.bossEmptySince = nil
				end
			end
		end
		-- 용암 웅덩이(적룡의 심처)
		for _, hz in inst.hazards do
			for _, p in Players:GetPlayers() do
				local r = rootOf(p)
				local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if r and hum and where[p] == inst and flat(r.Position, hz.pos) <= hz.r and r.Position.Y - hz.pos.Y < 6 then
					if hz.spike then -- 강철의 묘 함정 발판(설계): 물리
						CombatService.damagePlayer(p, hum.MaxHealth * 0.08 * dt / 0.5, nil, { trap = true })
					else
						CombatService.damagePlayer(p, hum.MaxHealth * 0.06 * dt / 0.5, nil, { trap = true, magic = true, element = "fire" })
					end
				end
			end
		end
		-- 클리어 뒤 정리: 다 나갔거나 시간이 다 되면
		if inst.cleared then
			local inside = playersIn(inst)
			if #inside == 0 and os.clock() - inst.clearedAt > 20 or os.clock() - inst.clearedAt > Rifts.CLEANUP then
				for _, p in inside do
					where[p] = nil
					p:SetAttribute("RiftType", nil)
					if RiftService.onExit then
						RiftService.onExit(p, "BACK", inst)
					end
				end
				destroy(inst)
			end
		end
	end
end

-- 1~7층 균열 수호자·장식(RiftGuardians)이 이 틀에 붙는다
RiftService.GUARD = GUARD
RiftService.DECO = DECO
RiftService.util = {
	playersIn = playersIn, noteTo = noteTo, setHp = setHp, hitCircle = hitCircle, fxAll = fxAll,
	tagRift = function(inst, rec)
		local r = tagRift(inst, rec)
		if r then
			onSpawned(inst, r)
		end
		return r
	end,
	rootOf = rootOf, flat = flat, glow = glow, part = part, prompt = prompt, segDist = segDist,
	where = function(p: Player)
		return where[p]
	end,
}

function RiftService.start()
	table.insert(MonsterService.killListeners, onKill)
	task.spawn(function()
		while true do
			task.wait(0.5)
			local ok, err = pcall(tick, 0.5)
			if not ok then
				warn("[Rift] 오류:", err)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		where[p] = nil
	end)
end

return RiftService
