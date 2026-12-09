-- 종족 고유 강화 서버(12-10): 종족 NPC 곁에서 단계 새기기 · 고르기(요정 속성·수인 영혼수) · 드워프 룬,
-- 종족 액티브(야성분출·영혼수 합체), 던전에서 함께 싸우는 수인 영혼수 · 요정 정령.
-- 수치·단계표는 Config.RaceEnh, 스탯 반영은 StatCalc(d.stats.raceEnh · RaceEnh.fx).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local RaceEnh = require(ReplicatedStorage.Shared.Config.RaceEnh)
local Items = require(ReplicatedStorage.Shared.Config.Items)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local CombatService = require(script.Parent.CombatService)

local RaceEnhService = {}
RaceEnhService.dungeonCheck = nil :: ((Player) -> boolean)? -- Main 이 DungeonRun.inRun 을 넣는다(순환 require 피하기)

local function notify(p: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(p, text, kind)
end

local function comma(n: number): string
	local s = tostring(math.floor(n))
	while true do
		local k
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then
			break
		end
	end
	return s
end

-- 내 종족 NPC 곁인가(TownNpcService 가 Workspace 속성 TownNpc_Race<종족> 에 자리를 적어 둔다)
local function nearRaceNpc(player: Player, race: string): boolean
	local at = Workspace:GetAttribute("TownNpc_Race" .. race)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if typeof(at) ~= "Vector3" or not root then
		return false
	end
	return (root.Position - at).Magnitude <= RaceEnh.NPC_RANGE
end

local function changed(player: Player)
	PlayerData.bumpStats(player)
	CombatService.refreshStats(player, false)
end

-- 6단계 재료가 다 있나 → 빠진 것 글
local function missing6(d, cost): string?
	local items = d.items or {}
	local miss = {}
	if (items.RiftStone or 0) < cost.riftStone then
		table.insert(miss, string.format("균열석 %d/%d", items.RiftStone or 0, cost.riftStone))
	end
	if cost.treasure and (items[cost.treasure] or 0) < cost.treasureN then
		table.insert(miss, string.format("%s %d/%d", Items.name(cost.treasure), items[cost.treasure] or 0, cost.treasureN))
	end
	if (items[RaceEnh.SAND] or 0) < cost.sand then
		table.insert(miss, string.format("%s %d/%d", Items.name(RaceEnh.SAND), items[RaceEnh.SAND] or 0, cost.sand))
	end
	return if #miss > 0 then table.concat(miss, " · ") else nil
end

-- 새로 열린 종족 액티브를 스킬 바 빈칸에 넣는다
local function putOnBar(d, id: string)
	for i = 1, Progression.SKILL_BAR_SLOTS do
		if d.skillBar[i] == id then
			return
		end
	end
	for i = 1, Progression.SKILL_BAR_SLOTS do
		if not d.skillBar[i] or d.skillBar[i] == "" then
			d.skillBar[i] = id
			return
		end
	end
end

local function engrave(player: Player, choice: any)
	local d = PlayerData.get(player)
	if not d or d.race == "" then
		return
	end
	local def = RaceEnh.of(d.race)
	if not def then
		return
	end
	if not nearRaceNpc(player, d.race) then
		notify(player, "너무 멀다", "warn")
		return
	end
	local stage = RaceEnh.stageOf(d)
	if stage >= RaceEnh.MAX then
		return
	end
	local nextStage = stage + 1
	local st = def.stages[nextStage]
	-- 고르는 단계: 요정 1단계 속성, 수인 3단계 영혼수
	local el, beast = nil, nil
	if st.choose == "el" then
		el = type(choice) == "table" and choice.el
		if not table.find(RaceEnh.ELEMENTS, el) then
			return
		end
	elseif st.choose == "beast" then
		beast = type(choice) == "table" and choice.beast
		if not RaceEnh.BEASTS[beast] then
			return
		end
	end
	local cost = RaceEnh.costOf(d.race, nextStage)
	if cost.gold then
		if d.gold < cost.gold then
			notify(player, string.format("골드가 모자라다 (%s G 필요)", comma(cost.gold)), "warn")
			return
		end
	else
		local miss = missing6(d, cost)
		if miss then
			notify(player, "재료가 모자라다 · " .. miss, "warn")
			return
		end
	end
	PlayerData.update(player, function(data)
		if cost.gold then
			data.gold -= cost.gold
		else
			data.items.RiftStone -= cost.riftStone
			data.items[cost.treasure] -= cost.treasureN
			data.items[RaceEnh.SAND] -= cost.sand
			for _, k in { "RiftStone", cost.treasure, RaceEnh.SAND } do
				if (data.items[k] or 0) <= 0 then
					data.items[k] = nil
				end
			end
		end
		data.raceEnh = data.raceEnh or { stage = 0, runes = {} }
		data.raceEnh.stage = nextStage
		if el then
			data.raceEnh.el = el
		end
		if beast then
			data.raceEnh.beast = beast
		end
		RaceEnh.recompute(data)
		if st.active then
			putOnBar(data, st.active)
		end
	end)
	changed(player)
	if not cost.gold then
		local eq = require(script.Parent.EquipmentService)
		eq.push(player) -- 가방(보물·균열석) 다시 보내기
		local ts = require(script.Parent.TreasureService)
		ts.syncAttrs(player)
	end
	Remotes.RaceEnhAction:FireClient(player, "done", nextStage)
	notify(player, string.format("%s %d단계 · %s", def.name, nextStage, st.name), "reward")
	task.spawn(PlayerData.save, player)
end

-- 종족을 바꾼 뒤 비어 있는 고르기(속성·영혼수)를 채운다 — 이미 고른 것은 바꾸지 않는다
local function choose(player: Player, kind: any, value: any)
	local d = PlayerData.get(player)
	if not d or not RaceEnh.of(d.race) or not nearRaceNpc(player, d.race) then
		return
	end
	local stage = RaceEnh.stageOf(d)
	d.raceEnh = d.raceEnh or { stage = 0, runes = {} }
	if kind == "el" and d.race == "Fairy" and stage >= 1 and not d.raceEnh.el and table.find(RaceEnh.ELEMENTS, value) then
		PlayerData.update(player, function(data)
			data.raceEnh.el = value
			RaceEnh.recompute(data)
		end)
	elseif kind == "beast" and d.race == "Beastkin" and stage >= 3 and not d.raceEnh.beast and RaceEnh.BEASTS[value] then
		PlayerData.update(player, function(data)
			data.raceEnh.beast = value
		end)
	else
		return
	end
	changed(player)
	Remotes.RaceEnhAction:FireClient(player, "done", stage)
end

-- 드워프 룬: uid 장비에 rune(종류) 새기기 / "" 면 지우기. 새길 수 있는 개수는 3단계 1개 · 6단계 2개
local function rune(player: Player, uid: any, kind: any)
	local d = PlayerData.get(player)
	if not d or d.race ~= "Dwarf" or type(uid) ~= "string" or type(kind) ~= "string" then
		return
	end
	if not nearRaceNpc(player, d.race) then
		notify(player, "너무 멀다", "warn")
		return
	end
	local fx = RaceEnh.fx(d)
	local limit = fx.runes or 0
	if limit <= 0 then
		return
	end
	local owned = false
	for _, it in d.equipment or {} do
		owned = owned or it.uid == uid
	end
	if not owned or (kind ~= "" and not RaceEnh.RUNES[kind]) then
		return
	end
	PlayerData.update(player, function(data)
		data.raceEnh.runes = data.raceEnh.runes or {}
		local runes = data.raceEnh.runes
		-- 없어진 장비(팔기·승계·버리기)의 룬은 정리
		local have = {}
		for _, it in data.equipment or {} do
			have[it.uid] = true
		end
		for u in runes do
			if not have[u] then
				runes[u] = nil
			end
		end
		if kind == "" then
			runes[uid] = nil
			return
		end
		if not runes[uid] then
			local n = 0
			for _ in runes do
				n += 1
			end
			if n >= limit then
				return -- 자리 없음(클라이언트가 먼저 지우게 함)
			end
		end
		runes[uid] = kind
	end)
	changed(player)
	Remotes.RaceEnhAction:FireClient(player, "done", RaceEnh.stageOf(d))
end

---------------------------------------------------------------- 종족 액티브
local function nearbyFoes(pos: Vector3, radius: number)
	local list = {}
	for _, rec in CombatService.monstersInRadius(pos, radius) do
		if not rec.hidden and not rec.def.dummy and rec.def.rank ~= "device" and not rec.def.static then
			table.insert(list, rec)
		end
	end
	return list
end

local function registerActives()
	-- 야성분출(바바리안 3단계): 주변 적이 나를 노리고, 노리는 적 하나당 공격 +5%·받는 피해 −3%
	CombatService.raceImpl.RC_WildBurst = function(ctx)
		local W = RaceEnh.WILD
		local foes = nearbyFoes(ctx.root.Position, W.radius)
		table.sort(foes, function(a, b)
			return (a.root.Position - ctx.root.Position).Magnitude < (b.root.Position - ctx.root.Position).Magnitude
		end)
		local n = 0
		for _, rec in foes do
			if n >= W.max then
				break
			end
			if not rec.def.boss then
				rec.target = ctx.player
			end
			n += 1
		end
		local now = os.clock()
		ctx.st.raceAtk = W.atk * n
		ctx.st.raceAtkUntil = now + W.dur
		ctx.st.raceDr = W.dr * n
		ctx.st.raceDrUntil = now + W.dur
		CombatService.fxAll({ t = "burst", pos = ctx.root.Position, r = 7, color = Color3.fromRGB(210, 60, 50), dur = 0.7 })
		CombatService.fxAll({ t = "zone", pos = ctx.root.Position - Vector3.new(0, 2.5, 0), r = W.radius, color = Color3.fromRGB(200, 50, 40), hold = 0.2, dur = 0.5 })
		Remotes.CombatEvent:FireClient(ctx.player, { t = "shake", power = 0.35, dur = 0.4 })
		Remotes.CombatEvent:FireClient(ctx.player, { t = "note", text = string.format("야성분출 · %d마리 · 공격 +%d%% · 받는 피해 −%d%%", n, math.floor(W.atk * n * 100 + 0.5), math.floor(W.dr * n * 100 + 0.5)) })
		return true
	end
	-- 영혼수 합체(수인 6단계): 15초 동안 고른 영혼수의 힘
	CombatService.raceImpl.RC_SoulMerge = function(ctx)
		local d = PlayerData.get(ctx.player)
		local b = d and d.raceEnh and RaceEnh.BEASTS[d.raceEnh.beast or ""]
		if not b then
			Remotes.CombatEvent:FireClient(ctx.player, { t = "note", text = "영혼수를 먼저 골라야 한다" })
			return false
		end
		local now = os.clock()
		ctx.st.raceAtk = b.merge.atk or 0
		ctx.st.raceAtkUntil = if b.merge.atk then now + RaceEnh.MERGE_DUR else 0
		ctx.st.raceDr = b.merge.dr or 0
		ctx.st.raceDrUntil = if b.merge.dr then now + RaceEnh.MERGE_DUR else 0
		ctx.st.mergeUntil = now + RaceEnh.MERGE_DUR
		ctx.player:SetAttribute("SoulMerge", RaceEnh.MERGE_DUR)
		task.delay(RaceEnh.MERGE_DUR, function()
			if ctx.player.Parent then
				ctx.player:SetAttribute("SoulMerge", nil)
			end
		end)
		CombatService.fxAll({ t = "burst", pos = ctx.root.Position, r = 6, color = b.color, dur = 0.8 })
		Remotes.CombatEvent:FireClient(ctx.player, { t = "note", text = "영혼수 합체 · " .. b.name .. " · " .. b.mergeDesc })
		return true
	end
end

---------------------------------------------------------------- 영혼수·정령(던전 안에서만 곁에)
local companions: { [Player]: any } = {}
local folder: Folder

local function mk(model: Model, props): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	for k, v in props do
		if k ~= "off" then
			(p :: any)[k] = v
		end
	end
	p:SetAttribute("Off", props.off or CFrame.new())
	p.Parent = model
	return p
end

-- 짐승 모양(영혼이라 반투명하게 빛난다). 몸 중심 기준 off
local function buildBeast(kind: string, color: Color3): Model
	local m = Instance.new("Model")
	m.Name = "SpiritBeast"
	local dim = color:Lerp(Color3.new(0, 0, 0), 0.25)
	local T = 0.35
	if kind == "wolf" then
		mk(m, { Size = Vector3.new(1.3, 1.2, 3), Color = color, Transparency = T, off = CFrame.new() })
		mk(m, { Size = Vector3.new(1.1, 1, 1.2), Color = color, Transparency = T, off = CFrame.new(0, 0.45, -1.8) })
		mk(m, { Size = Vector3.new(0.6, 0.5, 0.8), Color = dim, Transparency = T, off = CFrame.new(0, 0.25, -2.6) })
		mk(m, { Size = Vector3.new(0.25, 0.5, 0.2), Color = color, Transparency = T, off = CFrame.new(-0.35, 1.15, -1.7) })
		mk(m, { Size = Vector3.new(0.25, 0.5, 0.2), Color = color, Transparency = T, off = CFrame.new(0.35, 1.15, -1.7) })
		for _, o in { Vector3.new(-0.45, -1, -1), Vector3.new(0.45, -1, -1), Vector3.new(-0.45, -1, 1), Vector3.new(0.45, -1, 1) } do
			mk(m, { Size = Vector3.new(0.35, 1.1, 0.35), Color = dim, Transparency = T, off = CFrame.new(o) })
		end
		mk(m, { Size = Vector3.new(0.3, 0.3, 1.3), Color = color, Transparency = T, off = CFrame.new(0, 0.5, 1.9) * CFrame.Angles(math.rad(25), 0, 0) })
	elseif kind == "bear" then
		mk(m, { Size = Vector3.new(2.4, 2.2, 3.6), Color = color, Transparency = T, off = CFrame.new() })
		mk(m, { Size = Vector3.new(1.6, 1.5, 1.5), Color = color, Transparency = T, off = CFrame.new(0, 0.6, -2.2) })
		mk(m, { Size = Vector3.new(0.8, 0.6, 0.6), Color = dim, Transparency = T, off = CFrame.new(0, 0.3, -3.1) })
		mk(m, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5), Color = color, Transparency = T, off = CFrame.new(-0.6, 1.45, -2.1) })
		mk(m, { Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5), Color = color, Transparency = T, off = CFrame.new(0.6, 1.45, -2.1) })
		for _, o in { Vector3.new(-0.8, -1.5, -1.2), Vector3.new(0.8, -1.5, -1.2), Vector3.new(-0.8, -1.5, 1.2), Vector3.new(0.8, -1.5, 1.2) } do
			mk(m, { Size = Vector3.new(0.7, 1.2, 0.7), Color = dim, Transparency = T, off = CFrame.new(o) })
		end
	else -- hawk
		mk(m, { Size = Vector3.new(0.7, 0.6, 1.6), Color = color, Transparency = T, off = CFrame.new() })
		mk(m, { Size = Vector3.new(0.55, 0.55, 0.55), Color = color, Transparency = T, off = CFrame.new(0, 0.25, -0.95) })
		mk(m, { Size = Vector3.new(0.18, 0.18, 0.35), Color = Color3.fromRGB(255, 220, 120), Transparency = 0.2, off = CFrame.new(0, 0.15, -1.35) })
		mk(m, { Size = Vector3.new(2.2, 0.12, 0.9), Color = dim, Transparency = T, off = CFrame.new(-1.3, 0.1, 0) * CFrame.Angles(0, 0, math.rad(12)) })
		mk(m, { Size = Vector3.new(2.2, 0.12, 0.9), Color = dim, Transparency = T, off = CFrame.new(1.3, 0.1, 0) * CFrame.Angles(0, 0, math.rad(-12)) })
		mk(m, { Size = Vector3.new(0.6, 0.1, 0.8), Color = dim, Transparency = T, off = CFrame.new(0, 0, 1.1) })
	end
	local core = m:GetChildren()[1] :: BasePart
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 10
	light.Brightness = 1.2
	light.Parent = core
	local sp = Instance.new("ParticleEmitter")
	sp.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.5))
	sp.LightEmission = 1
	sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) })
	sp.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	sp.Lifetime = NumberRange.new(0.6, 1.2)
	sp.Rate = 10
	sp.Speed = NumberRange.new(0.5, 1.5)
	sp.SpreadAngle = Vector2.new(180, 180)
	sp.Parent = core
	m.PrimaryPart = core
	return m
end

local ELEMENT_COLOR = {
	fire = Color3.fromRGB(255, 120, 60), frost = Color3.fromRGB(140, 210, 255), lightning = Color3.fromRGB(255, 240, 120),
	earth = Color3.fromRGB(200, 160, 100), wind = Color3.fromRGB(160, 255, 200), water = Color3.fromRGB(80, 160, 255),
}

local function buildSpirit(el: string, greater: boolean): Model
	local m = Instance.new("Model")
	m.Name = "Spirit"
	local color = ELEMENT_COLOR[el] or Color3.new(1, 1, 1)
	local s = if greater then 1.6 else 1
	local core = mk(m, { Shape = Enum.PartType.Ball, Size = Vector3.one * 0.7 * s, Color = color:Lerp(Color3.new(1, 1, 1), 0.6), off = CFrame.new() })
	mk(m, { Shape = Enum.PartType.Ball, Size = Vector3.one * 1.3 * s, Color = color, Transparency = 0.6, off = CFrame.new() })
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 12 * s
	light.Brightness = 1.6
	light.Parent = core
	local sp = Instance.new("ParticleEmitter")
	sp.Color = ColorSequence.new(color)
	sp.LightEmission = 1
	sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35 * s), NumberSequenceKeypoint.new(1, 0) })
	sp.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	sp.Lifetime = NumberRange.new(0.4, 0.8)
	sp.Rate = 18
	sp.Speed = NumberRange.new(0.3, 1)
	sp.SpreadAngle = Vector2.new(180, 180)
	sp.Parent = core
	m.PrimaryPart = core
	return m
end

local function place(c, cf: CFrame)
	c.cf = cf
	for _, p in c.model:GetChildren() do
		if p:IsA("BasePart") then
			p.CFrame = cf * (p:GetAttribute("Off") :: CFrame)
		end
	end
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
local function groundY(pos: Vector3, fallback: number): number
	local list = { folder }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	local mf = Workspace:FindFirstChild("Monsters")
	if mf then
		table.insert(list, mf)
	end
	groundParams.FilterDescendantsInstances = list
	local hit = Workspace:Raycast(pos + Vector3.new(0, 6, 0), Vector3.new(0, -20, 0), groundParams)
	return if hit then hit.Position.Y else fallback
end

local function removeCompanion(player: Player)
	local c = companions[player]
	if c then
		c.model:Destroy()
		companions[player] = nil
	end
end

-- 지금 있어야 할 동료: { kind = "beast"|"spirit", key, ... } 또는 nil
local function wanted(player: Player, st)
	if not RaceEnhService.dungeonCheck or not RaceEnhService.dungeonCheck(player) then
		return nil
	end
	local fx = st and st.stats and st.stats.raceFx
	if not fx then
		return nil
	end
	local d = PlayerData.get(player)
	if not d or not d.raceEnh then
		return nil
	end
	if fx.beast and d.race == "Beastkin" and RaceEnh.BEASTS[d.raceEnh.beast or ""] then
		if os.clock() < (st.mergeUntil or 0) then
			return nil -- 합체 중엔 영혼수가 내 안에
		end
		return { kind = "beast", key = "beast:" .. d.raceEnh.beast, beast = d.raceEnh.beast, boost = fx.beastBoost == true }
	end
	if fx.spirit and d.race == "Fairy" and d.raceEnh.el then
		return { kind = "spirit", key = "spirit:" .. d.raceEnh.el .. ":" .. fx.spirit, el = d.raceEnh.el, greater = fx.spirit >= 2 }
	end
	return nil
end

local function stepCompanion(player: Player, c, want, root: BasePart, dt: number)
	local now = os.clock()
	local ownerPos = root.Position
	local look = root.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	flatLook = if flatLook.Magnitude > 0.01 then flatLook.Unit else Vector3.new(0, 0, -1)
	local side = Vector3.new(-flatLook.Z, 0, flatLook.X)
	if want.kind == "spirit" then
		-- 어깨 위에 떠서 천천히 맴돈다, 가까운 적에게 속성 화살
		local S = RaceEnh.SPIRIT
		c.t = (c.t or 0) + dt
		local goal = ownerPos + side * 2.2 + Vector3.new(0, 2.6 + math.sin(c.t * 2) * 0.3, 0) - flatLook * 0.6
		local pos = c.cf.Position:Lerp(goal, math.min(1, dt * 8))
		place(c, CFrame.new(pos))
		if now >= (c.next or 0) then
			local target = nil
			local best = S.range
			for _, rec in nearbyFoes(ownerPos, S.range) do
				local dd = (rec.root.Position - ownerPos).Magnitude
				if dd < best then
					target, best = rec, dd
				end
			end
			if target then
				c.next = now + S.every
				local color = ELEMENT_COLOR[want.el] or Color3.new(1, 1, 1)
				CombatService.fxAll({ t = "beam", a = pos, b = target.root.Position, w = 0.35, h = 0.35, color = color, hold = 0, dur = 0.25 })
				local mult = S.dmg * (if want.greater then S.greaterMult else 1)
				CombatService.companionHit(player, target, mult, { element = want.el })
				if want.greater then
					for _, rec in nearbyFoes(target.root.Position, S.splash) do
						if rec ~= target then
							CombatService.companionHit(player, rec, mult * 0.5, { element = want.el })
						end
					end
					CombatService.fxAll({ t = "burst", pos = target.root.Position, r = S.splash * 0.5, color = color, dur = 0.35 })
				end
			end
		end
		return
	end
	-- 영혼수
	local b = RaceEnh.BEASTS[want.beast]
	local target = c.target
	if target and (target.dead or (target.root.Position - ownerPos).Magnitude > 40) then
		target = nil
	end
	if not target then
		local best = 28
		for _, rec in nearbyFoes(ownerPos, 28) do
			local dd = (rec.root.Position - ownerPos).Magnitude
			if dd < best then
				target, best = rec, dd
			end
		end
	end
	c.target = target
	local pos = c.cf.Position
	local faceDir = flatLook
	local goal
	if target then
		local tp = target.root.Position
		local to = Vector3.new(tp.X - pos.X, 0, tp.Z - pos.Z)
		if to.Magnitude > 0.1 then
			faceDir = to.Unit
		end
		local stopAt = if b.ranged then 10 else target.def.radius + 2
		goal = if to.Magnitude > stopAt then pos + to.Unit * math.min(to.Magnitude - stopAt, b.speed * dt) else pos
		if to.Magnitude <= (if b.ranged then b.range else stopAt + 1.5) and now >= (c.next or 0) then
			c.next = now + b.every
			local mult = b.dmg * (if want.boost then RaceEnh.BEAST_BOOST else 1)
			if b.ranged then
				CombatService.fxAll({ t = "beam", a = pos, b = tp, w = 0.3, h = 0.3, color = b.color, hold = 0, dur = 0.2 })
			else
				CombatService.fxAll({ t = "slash", pos = tp, dir = faceDir, big = want.beast == "bear", color = b.color, range = if want.beast == "bear" then 5 else 3 })
			end
			CombatService.companionHit(player, target, mult)
		end
	else
		-- 주인 옆(뒤쪽 옆)으로
		local spot = ownerPos - flatLook * 3 + side * 3
		local to = Vector3.new(spot.X - pos.X, 0, spot.Z - pos.Z)
		if to.Magnitude > 60 then
			pos = spot -- 너무 멀어지면(포탈 이동 등) 곁으로 순간이동
			to = Vector3.zero
		end
		goal = if to.Magnitude > 1.5 then pos + to.Unit * math.min(to.Magnitude - 1, (b.speed + 6) * dt) else pos
	end
	local y
	if b.ranged then
		c.t = (c.t or 0) + dt
		y = math.max(groundY(goal, ownerPos.Y - 3), ownerPos.Y - 3) + 6 + math.sin(c.t * 3) * 0.6
	else
		local hipH = if want.beast == "bear" then 2.7 else 1.55
		y = groundY(goal, ownerPos.Y - 3) + hipH
	end
	local p2 = Vector3.new(goal.X, y, goal.Z)
	place(c, CFrame.lookAt(p2, p2 + faceDir))
end

local function companionLoop()
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.05 then
			return
		end
		local step = acc
		acc = 0
		for _, player in Players:GetPlayers() do
			local st = CombatService.state(player)
			local want = wanted(player, st)
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not want or not hum or hum.Health <= 0 or not root or player:GetAttribute("DownedUntil") then
				removeCompanion(player)
				continue
			end
			local c = companions[player]
			if c and c.key ~= want.key then
				removeCompanion(player)
				c = nil
			end
			if not c then
				local model = if want.kind == "spirit" then buildSpirit(want.el, want.greater) else buildBeast(want.beast, RaceEnh.BEASTS[want.beast].color)
				model.Name = player.Name .. "_" .. model.Name
				model.Parent = folder
				c = { model = model, key = want.key, cf = CFrame.new(root.Position - root.CFrame.LookVector * 3) }
				companions[player] = c
				CombatService.fxAll({ t = "burst", pos = c.cf.Position, r = 2.5, color = if want.kind == "spirit" then (ELEMENT_COLOR[want.el] or Color3.new(1, 1, 1)) else RaceEnh.BEASTS[want.beast].color, dur = 0.5 })
			end
			local ok, err = pcall(stepCompanion, player, c, want, root, step)
			if not ok then
				warn("[RaceEnh] 동료 오류", err)
				removeCompanion(player)
			end
		end
	end)
	Players.PlayerRemoving:Connect(removeCompanion)
end

---------------------------------------------------------------- 시작
function RaceEnhService.start()
	folder = Workspace:FindFirstChild("Companions") :: Folder
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Companions"
		folder.Parent = Workspace
	end
	PlayerData.onLoaded(function(_player, d)
		d.raceEnh = d.raceEnh or { stage = 0, runes = {} }
		d.raceEnh.runes = d.raceEnh.runes or {}
		RaceEnh.recompute(d) -- 단계표가 바뀌어도 늘 지금 표대로
	end)
	local last: { [Player]: number } = {}
	Remotes.RaceEnhAction.OnServerEvent:Connect(function(player: Player, action: any, a: any, b: any)
		if os.clock() - (last[player] or 0) < 0.4 then
			return
		end
		last[player] = os.clock()
		if action == "engrave" then
			engrave(player, a)
		elseif action == "choose" then
			choose(player, a, b)
		elseif action == "rune" then
			rune(player, a, b)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
	registerActives()
	companionLoop()
end

-- 종족을 바꿨을 때(RaceService): 단계는 그대로 새 종족 강화로, 고른 것은 비우고 다른 종족 액티브는 스킬 바에서 뺀다
function RaceEnhService.onRaceChanged(d)
	d.raceEnh = d.raceEnh or { stage = 0, runes = {} }
	d.raceEnh.el = nil
	d.raceEnh.beast = nil
	d.raceEnh.runes = {}
	RaceEnh.recompute(d)
	for i = 1, Progression.SKILL_BAR_SLOTS do
		local id = d.skillBar[i]
		if id and RaceEnh.getActive(id) and not RaceEnh.ownsActive(d, id) then
			d.skillBar[i] = nil
		end
	end
	local def = RaceEnh.of(d.race)
	if def then
		for i = 1, math.min(RaceEnh.stageOf(d), RaceEnh.MAX) do
			local a = def.stages[i].active
			if a then
				putOnBar(d, a)
			end
		end
	end
end

return RaceEnhService
