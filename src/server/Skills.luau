-- 직업 스킬 구현 (Jobs.luau 의 설명과 같은 값). 5랭크(ctx.rank >= 5)면 각성 효과가 붙는다.
-- 각 함수는 ctx 를 받는다. false 를 돌려주면 「발동 안 함」(비용·쿨타임 안 씀).
-- ctx: player, st(전투 상태), char, root, aim(조준 방향), point(조준한 땅 위치), rank, skill, stats, rankMult
local Workspace = game:GetService("Workspace")
local Anims = require(game:GetService("ReplicatedStorage").Shared.Config.Anims)
local Jobs = require(game:GetService("ReplicatedStorage").Shared.Config.Jobs)

return function(api)
	local S = {}

	local function elementFx(pos: Vector3, r: number, color: Color3, dur: number?)
		api.fx({ t = "burst", pos = pos, r = r, color = color, dur = dur or 0.4 })
	end

	---------------------------------------------------------------- 전사
	local WARRIOR = Color3.fromRGB(255, 120, 90)
	-- 조준 방향(카메라가 보는 쪽, 땅과 나란히). 없으면 캐릭터가 보는 쪽
	local function aimDir(ctx): Vector3
		local d = api.flat(ctx.aim or Vector3.zero)
		if d.Magnitude < 0.1 then
			d = api.flat(ctx.root.CFrame.LookVector)
		end
		return d
	end
	local function awakened(ctx): boolean
		return (ctx.rank or 1) >= 5
	end
	-- 앞쪽 직선(길이 len, 폭 width) 안의 몬스터
	local function inLine(origin: Vector3, dir: Vector3, len: number, width: number)
		local list = {}
		for _, rec in api.inRadius(origin, len) do
			local rel = rec.root.Position - origin
			local along = rel.X * dir.X + rel.Z * dir.Z
			local side = math.abs(rel.X * dir.Z - rel.Z * dir.X)
			if along >= -1 and along <= len and side <= width + rec.def.radius then
				table.insert(list, rec)
			end
		end
		return list
	end

	S.W_Charge = function(ctx) -- 돌진 베기: 앞으로 8m 돌진, 지나간 적에게 180% / 각성: 돌진 끝에서 1초 기절
		local dir = aimDir(ctx)
		local hit = {}
		api.fx({ t = "cast", id = "W_Charge", who = ctx.player, pos = ctx.root.Position, dir = dir, dist = 8, dur = 0.25 })
		api.dash(ctx, dir, 8, 0.25, function(pos)
			for _, rec in api.inRadius(pos, 3.5) do
				if not hit[rec] then
					hit[rec] = true
					api.hit(ctx, rec, 1.8)
				end
			end
		end)
		if awakened(ctx) then
			task.delay(0.3, function()
				for rec in hit do
					if not rec.dead then
						api.applyStun(rec, 1)
					end
				end
			end)
		end
	end

	S.W_Taunt = function(ctx) -- 도발의 함성: 반경 10m 적 4초 도발, 받는 피해 -20% / 각성: 받은 피해 15% 반사
		local now = os.clock()
		for _, rec in api.inRadius(ctx.root.Position, 10) do
			rec.status.taunt = { player = ctx.player, untilT = now + 4 }
			rec.target = ctx.player
		end
		ctx.st.drUntil = now + 4
		ctx.st.dr = 0.2
		if awakened(ctx) then
			ctx.st.reflectUntil = now + 4
			ctx.st.reflect = 0.15
		end
		api.fx({ t = "cast", id = "W_Taunt", who = ctx.player, pos = ctx.root.Position, r = 10 })
	end

	S.W_Bash = function(ctx) -- 방패 강타: 단일 140% + 1.5초 기절 / 각성: 기절한 적이 받는 피해 +20%
		local look = aimDir(ctx)
		local best, bestD = nil, math.huge
		for _, rec in api.inCone(ctx.root.Position, look, 6, 50) do
			local d = (rec.root.Position - ctx.root.Position).Magnitude
			if d < bestD then
				best, bestD = rec, d
			end
		end
		if not best then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		api.fx({ t = "cast", id = "W_Bash", who = ctx.player, pos = ctx.root.Position, dir = look, target = best.root.Position })
		local awake = awakened(ctx)
		task.delay(Anims.impact("W_Bash"), function() -- 방패가 닿는 순간(동작의 타격 시점)에 피해·기절
			if not best.dead then
				api.hit(ctx, best, 1.4)
				if not best.dead then
					api.applyStun(best, 1.5, if awake then 0.2 else nil)
				end
			end
		end)
	end

	S.W_Whirl = function(ctx) -- 회전 베기: 2초간 회전, 반경 5m 초당 120% / 각성: 지속 3초
		local ticks = if awakened(ctx) then 6 else 4
		api.fx({ t = "cast", id = "W_Whirl", who = ctx.player, pos = ctx.root.Position, dur = ticks * 0.5 })
		task.spawn(function()
			for _ = 1, ticks do
				local _, _, root = api.getChar(ctx.player)
				if not root then
					break
				end
				for _, rec in api.inRadius(root.Position, 5) do
					api.hit(ctx, rec, 0.6)
				end
				task.wait(0.5)
			end
		end)
	end

	S.W_Chain = function(ctx) -- 사슬 갈고리: 12m 적을 앞까지 끌어옴 120% (정예·보스는 내가 끌려감) / 각성: 2초 둔화 50%
		local look = api.flat(ctx.aim)
		local best, bestD = nil, math.huge
		for _, rec in api.inCone(ctx.root.Position, look, 12, 25) do
			local d = (rec.root.Position - ctx.root.Position).Magnitude
			if d < bestD then
				best, bestD = rec, d
			end
		end
		if not best then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		local to = best.root.Position - ctx.root.Position
		local flatTo = Vector3.new(to.X, 0, to.Z)
		api.fx({ t = "cast", id = "W_Chain", who = ctx.player, pos = ctx.root.Position, dir = api.flat(flatTo), target = best.root.Position })
		local heavy = (best.def.rank or "normal") ~= "normal"
		local gap = math.max(0, flatTo.Magnitude - best.def.radius - 2.5)
		if heavy then
			api.dash(ctx, api.flat(flatTo), gap, 0.25, nil) -- 무거운 적: 내가 끌려감
		else
			api.knockback(best, -flatTo, gap, 0.25)
		end
		task.delay(Anims.impact("W_Chain") + 0.07, function()
			if not best.dead then
				api.hit(ctx, best, 1.2)
				if awakened(ctx) and not best.dead then
					api.applySlow(best, 0.5, 2)
				end
			end
		end)
	end

	S.W_Block = function(ctx) -- 방패 막기: 1.5초 동안 정면 피해 −70%, 시작 0.3초 안에 맞으면 패링 / 각성: 패링 성공 시 쿨 초기화
		local now = os.clock()
		ctx.st.blockStart = now
		ctx.st.blockUntil = now + 1.5
		ctx.st.blockAwaken = awakened(ctx)
		api.fx({ t = "cast", id = "W_Block", who = ctx.player, pos = ctx.root.Position, dir = aimDir(ctx), dur = 1.5 })
	end

	S.W_Quake = function(ctx) -- 대지 가르기: 전방 16m 부채꼴(±42°) 충격파 300%(12-11 밤 넓힘, 전에는 12m 직선) + 1초 띄우기 / 각성: 충격파 2번
		local dir = aimDir(ctx)
		local origin = ctx.root.Position
		api.fx({ t = "cast", id = "W_Quake", who = ctx.player, pos = origin, dir = dir, twice = awakened(ctx) })
		local function wave()
			-- 12-11 밤 사용자 결정: 이펙트(다섯 갈래 부채꼴, 약 16칸·±38°)에 맞춰 피해도 부채꼴로(전에는 앞 12칸 한 줄)
			for _, rec in api.inCone(origin, dir, 16, 42) do
				api.hit(ctx, rec, 3.0)
				if not rec.dead then
					api.applyStun(rec, 1) -- 띄우기: 1초 동안 아무것도 못 함
				end
			end
		end
		task.delay(Anims.impact("W_Quake"), wave) -- 칼이 땅에 꽂히는 순간(동작의 타격 시점, 12-12 준비 동작 느리게 한 만큼)
		if awakened(ctx) then
			task.delay(Anims.impact("W_Quake") + 0.45, wave)
		end
	end

	S.W_Rally = function(ctx) -- 전열 정비: 반경 10m 아군 8초간 받는 피해 −15% / 각성: 시전 때 아군 체력 10% 회복
		for _, p in api.playersNear(ctx.root.Position, 10) do
			local st = api.state(p)
			st.rallyUntil = os.clock() + 8
			st.rallyDr = 0.15
			if awakened(ctx) then
				local _, hum = api.getChar(p)
				if hum then
					api.heal(p, hum.MaxHealth * 0.1)
				end
			end
			if p ~= ctx.player then
				api.notify(p, "전열 정비 · 받는 피해 −15%")
			end
		end
		api.fx({ t = "cast", id = "W_Rally", who = ctx.player, pos = ctx.root.Position, r = 10 })
	end

	S.W_Unyield = function(ctx) -- 불굴의 의지: 6초간 경직·넉백·속박 면역, 받는 피해 −30% / 각성: 체력이 1 아래로 안 떨어짐
		ctx.st.unyieldUntil = os.clock() + 6
		ctx.st.unyieldAwaken = awakened(ctx)
		ctx.st.rootUntil = 0
		api.fx({ t = "cast", id = "W_Unyield", who = ctx.player, pos = ctx.root.Position, dur = 6 })
		api.notify(ctx.player, "불굴의 의지")
	end

	---------------------------------------------------------------- 마법사
	local FIRE = Color3.fromRGB(255, 120, 40)
	local FROST = Color3.fromRGB(140, 210, 255)
	local ARCANE = Color3.fromRGB(150, 130, 255)
	local BOLT = Color3.fromRGB(190, 225, 255)

	-- 원소 친화 각성: 화상·둔화 지속 +1초
	local function elemDur(ctx, d: number): number
		return d + (if (ctx.st.jobPassives.M_Affinity or 0) >= 5 then 1 else 0)
	end

	local groundParams = RaycastParams.new()
	groundParams.FilterType = Enum.RaycastFilterType.Exclude
	groundParams.RespectCanCollide = true
	-- 조준한 땅(캐릭터에서 maxDist 안으로 당김). 돌려주는 높이는 캐릭터 몸통 높이(땅 + 3)
	local function groundPoint(ctx, maxDist: number): Vector3
		local from = ctx.root.Position
		local target = ctx.point or (from + aimDir(ctx) * maxDist * 0.6)
		local off = Vector3.new(target.X - from.X, 0, target.Z - from.Z)
		if off.Magnitude > maxDist then
			off = off.Unit * maxDist
		end
		groundParams.FilterDescendantsInstances = { ctx.char, Workspace:FindFirstChild("Monsters"), Workspace:FindFirstChild("CombatFX") }
		-- 벽 너머로는 못 놓는다
		local wall = Workspace:Raycast(from, off, groundParams)
		if wall then
			off = (wall.Position - from) * Vector3.new(1, 0, 1)
			off = if off.Magnitude > 2 then off - off.Unit * 1.5 else Vector3.zero
		end
		local top = from + off + Vector3.new(0, 4, 0)
		local down = Workspace:Raycast(top, Vector3.new(0, -30, 0), groundParams)
		local y = if down then down.Position.Y + 3 else from.Y
		return Vector3.new(top.X, y, top.Z)
	end

	-- 앞쪽 원뿔에서 가장 가까운 몬스터
	local function pickTarget(origin: Vector3, dir: Vector3, range: number, halfDeg: number)
		local best, bestD = nil, math.huge
		local cosMin = math.cos(math.rad(halfDeg))
		for _, rec in api.inRadius(origin, range) do
			local rel = (rec.root.Position - origin) * Vector3.new(1, 0, 1)
			local d = rel.Magnitude
			if d < 2.5 or rel.Unit:Dot(dir) >= cosMin then
				if d < bestD then
					best, bestD = rec, d
				end
			end
		end
		return best
	end

	-- 12-16 마법사 스킬 v1: 수치는 그대로, 동작(Anims.skill.M_*)의 타격 순간에 맞춰 task.delay 로 낸다(스킬 함수 안에서 기다리지 않음).
	--   모양은 전부 클라이언트(SkillFx H.M_*) — 서버는 cast 이벤트(id·자리·방향·대상)만 보낸다. 투사체는 보이지 않는 판정 부품 + 이름(bolt 이벤트)
	local function rid(prefix: string): string
		return prefix .. "_" .. tostring(math.random(1, 1e9))
	end

	S.M_Fireball = function(ctx) -- 화염구: 반경 4m 폭발 200% + 3초 화상 / 각성: 반경 6m
		local r = if awakened(ctx) then 6 else 4
		local dir = aimDir(ctx)
		api.fx({ t = "cast", rank = ctx.rank, id = "M_Fireball", who = ctx.player, pos = ctx.root.Position, dir = dir })
		task.delay(Anims.impact("M_Fireball"), function()
			local _, _, r2 = api.getChar(ctx.player)
			local rt = r2 or ctx.root
			local origin = rt.Position + Vector3.new(0, 1, 0) + dir * 1.5
			local name = rid("Fireball")
			api.fx({ t = "bolt", name = name, who = ctx.player, kind = "fire", pal = "ember", rank = ctx.rank })
			api.launch(origin, dir, {
				owner = ctx.player, name = name, invisible = true,
				speed = 58, range = 75, radius = 1, size = Vector3.new(1.8, 1.8, 1.8), color = FIRE, -- 12-16 밤 「잘 보이게 조금 느리게」: 70 → 49(70%)
				onEnd = function(pos, why)
					if why == "range" then -- 12-17 사용자: 아무것도 안 맞고 끝 사거리에 닿으면 터지지 않고 그냥 사라진다
						return
					end
					api.fx({ t = "cast", rank = ctx.rank, id = "M_FireballBoom", pos = pos, r = r })
					for _, rec in api.inRadius(pos, r) do
						api.hit(ctx, rec, 2.0, { element = "fire" })
						api.applyBurn(rec, ctx.player, ctx.stats.atk * 0.25, elemDur(ctx, 3))
					end
				end,
			})
		end)
	end

	S.M_FrostRing = function(ctx) -- 서리 고리: 주변 11m(12-23 사거리 ↑) 130% + 3초 둔화 50% / 각성: 둔화 대신 1초 빙결
		local aw = awakened(ctx)
		api.fx({ t = "cast", rank = ctx.rank, id = "M_FrostRing", who = ctx.player, pos = ctx.root.Position, dir = aimDir(ctx), r = 11, freeze = aw })
		task.delay(Anims.impact("M_FrostRing"), function()
			local _, _, r2 = api.getChar(ctx.player)
			local pos = (r2 or ctx.root).Position
			for _, rec in api.inRadius(pos, 11) do
				api.hit(ctx, rec, 1.3, { element = "frost" })
				if aw then
					api.applyFreeze(rec, 1)
					api.fx({ t = "cast", rank = ctx.rank, id = "M_FrostFreeze", pos = rec.root.Position, target = rec.model, dur = 1 })
				else
					api.applySlow(rec, 0.5, elemDur(ctx, 3))
				end
			end
		end)
	end

	S.M_Blink = function(ctx) -- 점멸: 조준 방향으로 20m(12-23, 전에 12) 순간이동 / 각성: 2회 충전(Jobs.awakenCharges)
		local dir = aimDir(ctx)
		api.fx({ t = "cast", rank = ctx.rank, id = "M_Blink", who = ctx.player, pos = ctx.root.Position, dir = dir })
		task.delay(Anims.impact("M_Blink"), function()
			local ch, _, r2 = api.getChar(ctx.player)
			local rt = r2 or ctx.root
			if not ch or not rt.Parent then
				return
			end
			local from = rt.Position
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { ch, Workspace:FindFirstChild("Monsters"), Workspace:FindFirstChild("CombatFX") }
			params.RespectCanCollide = true
			local dest = from + dir * 20
			local wall = Workspace:Raycast(from, dir * 20, params)
			if wall then
				dest = wall.Position - dir * 2
			end
			ch:PivotTo(CFrame.lookAt(dest, dest + dir))
			api.fx({ t = "cast", rank = ctx.rank, id = "M_BlinkOut", pos = from, dest = dest, dir = dir })
		end)
	end

	S.M_FireWall = function(ctx) -- 화염 벽: 지정 위치에 10m 불벽 4초, 지나는 적 초당 80% + 화상 / 각성: 15m
		local center = groundPoint(ctx, 40)
		local fwd = api.flat(center - ctx.root.Position)
		if fwd.Magnitude < 0.1 then
			fwd = aimDir(ctx)
		end
		local side = Vector3.new(-fwd.Z, 0, fwd.X)
		local len = if awakened(ctx) then 18 else 12
		local a = center - side * (len / 2)
		local b = center + side * (len / 2)
		api.fx({ t = "cast", rank = ctx.rank, id = "M_FireWall", who = ctx.player, pos = ctx.root.Position, dir = fwd, a = a, b = b, target = center, dur = 4 })
		task.delay(Anims.impact("M_FireWall"), function()
			for _ = 1, 8 do
				for _, rec in inLine(a, side, len, 1.2) do
					api.hit(ctx, rec, 0.4, { element = "fire" })
					api.applyBurn(rec, ctx.player, ctx.stats.atk * 0.2, elemDur(ctx, 2))
				end
				task.wait(0.5)
			end
		end)
	end

	S.M_Chain = function(ctx) -- 연쇄 번개: 대상 160% 후 주변 4명에게 튕김 / 각성: 6명, 0.5초 감전
		local origin = ctx.root.Position
		local first = pickTarget(origin, aimDir(ctx), 40, 30) -- 12-18 저녁 사용자 「연쇄 번개 사거리가 너무 짧다」: 25 → 40m, 튕김 8 → 14m
		if not first then
			api.toPlayer(ctx.player, { t = "note", text = "대상 없음" })
			return false
		end
		local jumps = if awakened(ctx) then 6 else 4
		local aw = awakened(ctx)
		api.fx({ t = "cast", rank = ctx.rank, id = "M_Chain", who = ctx.player, pos = origin, dir = api.flat(first.root.Position - origin), target = first.model })
		task.delay(Anims.impact("M_Chain"), function()
			local hit = {}
			local _, _, r2 = api.getChar(ctx.player)
			local cur, from, mult = first, (r2 or ctx.root).Position + Vector3.new(0, 1, 0), 1.6
			for i = 0, jumps do
				if not cur or cur.dead then
					break
				end
				hit[cur] = true
				local to = cur.root.Position
				api.fx({ t = "cast", rank = ctx.rank, id = "M_ChainHop", pos = to, a = from, b = to, i = i, src = if i == 0 then ctx.player else nil, target = cur.model })
				api.hit(ctx, cur, mult, { element = "lightning" })
				if aw then
					api.applyStun(cur, 0.5)
				end
				-- 다음: 이번 대상 주변 14m 안에서 아직 안 맞은 가장 가까운 적
				local nxt, bestD = nil, math.huge
				for _, rec in api.inRadius(to, 14) do
					if not hit[rec] then
						local d = (rec.root.Position - to).Magnitude
						if d < bestD then
							nxt, bestD = rec, d
						end
					end
				end
				from, cur, mult = to, nxt, mult * 0.85
				if i < jumps then
					task.wait(0.08)
				end
			end
		end)
	end

	S.M_Gravity = function(ctx) -- 중력장: 반경 6m, 2초간 끌어모으고 둔화 40%, 끝에 150% / 각성: 끝날 때 1초 기절
		local center = groundPoint(ctx, 40)
		local aw = awakened(ctx)
		api.fx({ t = "cast", rank = ctx.rank, id = "M_Gravity", who = ctx.player, pos = ctx.root.Position, dir = api.flat(center - ctx.root.Position), target = center, r = 7, dur = 2 })
		task.delay(Anims.impact("M_Gravity"), function()
			for _ = 1, 10 do
				for _, rec in api.inRadius(center, 7) do
					local to = (center - rec.root.Position) * Vector3.new(1, 0, 1)
					local rank = rec.def.rank or "normal"
					local pull = if rank == "normal" then 1.4 elseif rank == "elite" then 0.6 else 0
					if pull > 0 and to.Magnitude > 1.2 then
						api.knockback(rec, to, math.min(pull, to.Magnitude - 1), 0.2)
					end
					api.applySlow(rec, 0.6, 0.35)
				end
				task.wait(0.2)
			end
			api.fx({ t = "cast", rank = ctx.rank, id = "M_GravityEnd", pos = center, r = 7 })
			for _, rec in api.inRadius(center, 7) do
				api.hit(ctx, rec, 1.5, { magic = true })
				if aw then
					api.applyStun(rec, 1)
				end
			end
		end)
	end

	S.M_Shield = function(ctx) -- 마력 보호막: 6초간 최대 체력 25% 보호막 / 각성: 깨질 때 주변 적 넉백
		local st = ctx.st
		local hum = ctx.char:FindFirstChildOfClass("Humanoid")
		if not hum then
			return false
		end
		api.fx({ t = "cast", rank = ctx.rank, id = "M_Shield", who = ctx.player, pos = ctx.root.Position, dir = aimDir(ctx) })
		task.delay(Anims.impact("M_Shield"), function()
			local ch, _, rt = api.getChar(ctx.player)
			if not ch or not rt then
				return
			end
			if st.shieldPart then
				st.shieldPart:Destroy()
			end
			st.shield = hum.MaxHealth * 0.25
			st.shieldUntil = os.clock() + 6
			st.shieldAwaken = awakened(ctx)
			-- 12-16: 막 모양은 클라이언트(M_ShieldOn — 육각 무늬 구). 서버 부품은 「막이 있다」 표시(깨지면 지워져 클라이언트 막도 깨짐)만, 안 보이게
			local ball = Instance.new("Part")
			ball.Name = "MagicShield"
			ball.Shape = Enum.PartType.Ball
			ball.Size = Vector3.new(7, 7, 7)
			ball.Transparency = 1
			ball.CanCollide = false
			ball.CanQuery = false
			ball.CanTouch = false
			ball.Massless = true
			ball.CFrame = rt.CFrame
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = rt
			weld.Part1 = ball
			weld.Parent = ball
			ball.Parent = ch
			st.shieldPart = ball
			api.fx({ t = "cast", rank = ctx.rank, id = "M_ShieldOn", who = ctx.player, pos = rt.Position, dur = 6 })
			task.delay(6, function()
				if st.shieldPart == ball then
					ball:Destroy()
					st.shieldPart = nil
				end
			end)
		end)
	end

	-- 비전 광선: 2초(각성 3초) 동안 조준점까지 광선, 초당 160% / 각성(5랭크): 광선 3줄
	--   12-23 사용자 「세 갈래가 하나로 모여지는 느낌 · 사용 느낌이 이상함」:
	--     ① 쏘는 동안 조준점을 따라 움직인다(클라가 beamAim 을 보냄, 다른 사람 화면은 캐릭터 속성 BeamAim) ② 세 줄은 서로 떨어진 마법진 셋에서 따로 나가 따로 꽂힌다
	--     ③ 구르면 끊긴다 · 사거리 30 → 45
	local BEAM = Jobs.BEAM
	S.M_Beam = function(ctx)
		local st = ctx.st
		local char = ctx.char
		local dur = if awakened(ctx) then BEAM.durAwaken else BEAM.dur
		local root = ctx.root
		local function clampAim(p: Vector3): Vector3
			local off = Vector3.new(p.X - root.Position.X, 0, p.Z - root.Position.Z)
			local d = if off.Magnitude > 0.5 then off.Unit else api.flat(root.CFrame.LookVector)
			return root.Position + d * math.clamp(off.Magnitude, BEAM.min, BEAM.range)
		end
		st.beamToken = (st.beamToken or 0) + 1
		local token = st.beamToken
		st.beaming, st.beamCancel = true, false
		st.beamPoint = ctx.point or (root.Position + aimDir(ctx) * BEAM.range * 0.7)
		local cur = clampAim(st.beamPoint)
		char:SetAttribute("BeamAim", cur)
		api.fx({ t = "cast", rank = ctx.rank, id = "M_Beam", who = ctx.player, pos = root.Position, dir = aimDir(ctx), dur = dur })
		task.delay(Anims.impact("M_Beam"), function()
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { char, Workspace:FindFirstChild("Monsters"), Workspace:FindFirstChild("CombatFX") }
			params.RespectCanCollide = true
			local t0, nextHit = os.clock(), 0
			while os.clock() - t0 < dur - 0.02 do
				local hum = char:FindFirstChildOfClass("Humanoid")
				if token ~= st.beamToken or st.beamCancel or not root.Parent or not hum or hum.Health <= 0 or os.clock() < (st.stunUntil or 0) then
					break
				end
				cur = clampAim(cur:Lerp(st.beamPoint, 0.55)) -- 0.08초마다 절반 넘게 따라붙음(순간이동처럼 튀지 않게)
				char:SetAttribute("BeamAim", cur)
				if os.clock() - t0 >= nextHit then
					nextHit += 0.25
					local got = {}
					for _, lane in (if awakened(ctx) then BEAM.lanes else { BEAM.lanes[1] }) do
						local a, b = Jobs.beamLane(root.Position, cur, lane)
						local rel = (b - a) * Vector3.new(1, 0, 1)
						local d, len = rel.Unit, rel.Magnitude
						local wall = Workspace:Raycast(a + Vector3.new(0, 0.6, 0), d * len, params)
						if wall then
							len = (wall.Position - a).Magnitude
						end
						for _, rec in inLine(a, d, len + 2, 1.6) do
							if not got[rec] then
								got[rec] = true
								api.hit(ctx, rec, 0.4, { magic = true })
							end
						end
					end
				end
				task.wait(0.08)
			end
			if token == st.beamToken then
				st.beaming = false
				char:SetAttribute("BeamAim", nil)
			end
		end)
	end

	S.M_Meteor = function(ctx) -- 운석 낙하: 1.2초 뒤 반경 7m 450% / 각성: 작은 운석 2개 추가(각 150%)
		local center = groundPoint(ctx, 45)
		local fall = Anims.skill.M_Meteor.fall or 0.7
		local strikeAt = Anims.impact("M_Meteor") + fall
		api.fx({ t = "cast", rank = ctx.rank, id = "M_Meteor", who = ctx.player, pos = ctx.root.Position, dir = api.flat(center - ctx.root.Position), target = center, r = 7, fall = fall })
		local function strike(pos: Vector3, r: number, mult: number, small: boolean)
			api.fx({ t = "cast", rank = ctx.rank, id = "M_MeteorHit", pos = pos, r = r, small = small })
			for _, rec in api.inRadius(pos, r) do
				api.hit(ctx, rec, mult, { element = "fire" })
			end
		end
		task.delay(strikeAt, function()
			strike(center, 7, 4.5, false)
			if awakened(ctx) then
				for _ = 1, 2 do
					local ang = math.random() * math.pi * 2
					local off = Vector3.new(math.cos(ang), 0, math.sin(ang)) * (3 + math.random() * 3)
					api.fx({ t = "cast", rank = ctx.rank, id = "M_MeteorSmall", pos = center + off, target = center + off, r = 3, fall = 0.3 })
					task.wait(0.3)
					strike(center + off, 3, 1.5, true)
				end
			end
		end)
	end

	---------------------------------------------------------------- 궁수
	local ARROW = Color3.fromRGB(150, 255, 150)
	local ICE = Color3.fromRGB(150, 220, 255)

	-- 12-16 궁수 스킬 v1: 화살 모양은 클라이언트(Vfx.arrow — 블렌더 화살 모델), 서버 부품은 판정만(안 보이게). pal = 화살 꼬리 색 묶음 이름
	local function arrow(ctx, from: Vector3, dir: Vector3, range: number, opts)
		opts = opts or {}
		local r = range * (ctx.stats.rangeMult or 1)
		local spd = opts.speed or 130
		api.fx({ t = "arrow", a = from, dir = dir, speed = spd, range = r, big = opts.big == true, who = ctx.player, pal = opts.pal })
		api.launch(from, dir, {
			speed = spd, range = r, radius = opts.radius or 1.2,
			pierce = opts.pierce, homing = opts.homing, invisible = true, owner = ctx.player, -- 늦게 쏘는 화살도 주인이 시전자
			size = opts.size or Vector3.new(0.3, 0.3, 3), shape = Enum.PartType.Block,
			color = opts.color or ARROW,
			onHit = opts.onHit,
		})
	end

	-- 지금 몸 앞(활 앞) 쏘는 자리 — 동작이 끝나기 전에 몸이 움직였으면 그 자리
	local function bowFrom(ctx, dir: Vector3): Vector3
		local _, _, r2 = api.getChar(ctx.player)
		local rt = r2 or ctx.root
		return rt.Position + Vector3.new(0, 1, 0) + api.flat(dir) * 1.5
	end

	-- 방향 dir 을 y축으로 deg 만큼 돌린 것
	local function turn(dir: Vector3, deg: number): Vector3
		return (CFrame.Angles(0, math.rad(deg), 0) * CFrame.lookAt(Vector3.zero, dir)).LookVector
	end

	S.A_Pierce = function(ctx) -- 관통 화살: 직선으로 꿰뚫는 화살 220% / 각성: 관통한 적마다 피해 +10%
		local aim = ctx.aim
		api.fx({ t = "cast", id = "A_Pierce", who = ctx.player, pos = ctx.root.Position, dir = aim })
		task.delay(Anims.impact("A_Pierce"), function() -- 기를 모았다 놓는 순간 -- 12-16: 스킬 함수 안에서 기다리면 비용·쿨·시전자(castingPlayer)가 그동안 묶임 → delay
			local n = 0
			arrow(ctx, bowFrom(ctx, aim), aim, 40, {
				speed = 140, pierce = true, size = Vector3.new(0.35, 0.35, 5), big = true,
				onHit = function(rec)
					n += 1
					api.hit(ctx, rec, 2.2 * (if awakened(ctx) then 1 + 0.1 * (n - 1) else 1))
				end,
			})
		end)
	end

	S.A_Rain = function(ctx) -- 화살비: 지정 위치 반경 6m, 3초간 초당 90% / 각성: 범위 안 적 둔화 30%
		local pt = groundPoint(ctx, 40 * (ctx.stats.rangeMult or 1))
		api.fx({ t = "cast", id = "A_Rain", who = ctx.player, pos = ctx.root.Position, dir = aimDir(ctx), target = pt, r = 6, dur = 3 })
		task.spawn(function()
			task.wait(Anims.impact("A_Rain") + 0.45) -- 하늘로 쏜 화살이 쏟아지기 시작하는 때(클라이언트 이펙트와 같은 값)
			for _ = 1, 3 do
				for _, rec in api.inRadius(pt, 6) do
					api.hit(ctx, rec, 0.9)
					if awakened(ctx) then
						api.applySlow(rec, 0.7, 1.1)
					end
				end
				task.wait(1)
			end
		end)
	end

	S.A_Leap = function(ctx) -- 후방 도약: 뒤로 8m 뛰며 화살 150%, 착지 후 이동속도 +30% / 각성: 2회 충전
		local aim = aimDir(ctx)
		local a = Anims.skill.A_Leap
		api.fx({ t = "cast", id = "A_Leap", who = ctx.player, pos = ctx.root.Position, dir = aim })
		task.delay(a.jump, function() -- 웅크렸다 뛰어오르는 순간
			api.dash(ctx, -aim, 8, a.land - a.jump, nil)
		end)
		task.delay(Anims.impact("A_Leap"), function() -- 공중에서 놓는 순간
			arrow(ctx, bowFrom(ctx, aim), aim, 40, {
				onHit = function(rec)
					api.hit(ctx, rec, 1.5)
				end,
			})
		end)
		task.delay(a.land, function()
			api.speedBuff(ctx.player, 0.3, 2)
		end)
	end

	S.A_Frost = function(ctx) -- 빙결 화살: 단일 140% + 3초 둔화 40% / 각성: 1.5초 빙결
		local aim = ctx.aim
		api.fx({ t = "cast", id = "A_Frost", who = ctx.player, pos = ctx.root.Position, dir = aim })
		task.delay(Anims.impact("A_Frost"), function() -- 12-16: 스킬 함수 안에서 기다리면 비용·쿨·시전자(castingPlayer)가 그동안 묶임 → delay
			arrow(ctx, bowFrom(ctx, aim), aim, 40, {
				color = ICE, size = Vector3.new(0.45, 0.45, 3.4), homing = true, pal = "frost", big = true,
				onHit = function(rec)
					api.hit(ctx, rec, 1.4, { element = "frost" })
					api.fx({ t = "cast", id = "A_FrostHit", pos = rec.root.Position, r = 2.2 * rec.def.scale, freeze = awakened(ctx) })
					if awakened(ctx) then
						api.applyFreeze(rec, 1.5)
					else
						api.applySlow(rec, 0.6, 3)
					end
				end,
			})
		end)
	end

	-- 덫 모양(12-16 v2, 사용자 「덫이 좀 별로 — 퀄리티 있게」): 블렌더 곰덫(tools/trap_model.py → ReplicatedStorage.VFX.HunterTrap)
	--   바닥 판·경첩·용수철·사슬 + 톱니 달린 반원 턱 둘(열린 채 바닥에 누움). 물면 턱이 경첩 축(Root X)을 중심으로 「철컥」 닫힘
	local function trapModel(pos: Vector3): Model?
		local lib = game:GetService("ReplicatedStorage"):FindFirstChild("VFX")
		local src = lib and lib:FindFirstChild("HunterTrap")
		if not (src and src:IsA("Model")) then
			return nil
		end
		local m = src:Clone()
		m:PivotTo(CFrame.new(pos + Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, math.random() * math.pi * 2, 0))
		m.Parent = Workspace:FindFirstChild("CombatFX") or Workspace
		return m
	end
	local function trapSnap(m: Model)
		local root = m.PrimaryPart
		if not root then
			return
		end
		local jaws = {}
		for _, j in m:GetChildren() do
			if j:IsA("BasePart") and j:GetAttribute("HingeY") then
				table.insert(jaws, { part = j, rel = root.CFrame:ToObjectSpace(j.CFrame), hy = j:GetAttribute("HingeY"), sign = j:GetAttribute("CloseSign") or 1 })
			end
		end
		for step = 1, 5 do -- 0.08초에 닫힘(빠르게 — 끝에서 살짝 되튐)
			local a = math.rad(({ 22, 48, 70, 84, 80 })[step])
			for _, jw in jaws do
				local hinge = CFrame.new(0, jw.hy, 0)
				jw.part.CFrame = root.CFrame * hinge * CFrame.Angles(a * jw.sign, 0, 0) * hinge:Inverse() * jw.rel
			end
			task.wait(1 / 60)
		end
	end

	S.A_Trap = function(ctx) -- 덫 설치: 밟은 적 2초 속박 + 120%, 최대 2개 / 각성: 최대 3개, 터질 때 반경 3m
		local st = ctx.st
		local maxN = if awakened(ctx) then 3 else 2
		local aw = awakened(ctx)
		local look = api.flat(ctx.root.CFrame.LookVector)
		api.fx({ t = "cast", id = "A_Trap", who = ctx.player, pos = ctx.root.Position, dir = look })
		task.delay(Anims.impact("A_Trap"), function() -- 손이 바닥에 닿는 순간 -- 12-16: 스킬 함수 안에서 기다리면 비용·쿨·시전자(castingPlayer)가 그동안 묶임 → delay
			local _, _, r2 = api.getChar(ctx.player)
			local rt = r2 or ctx.root
			local at = rt.Position + look * 1.6
			groundParams.FilterDescendantsInstances = { ctx.char, Workspace:FindFirstChild("Monsters"), Workspace:FindFirstChild("CombatFX") }
			local down = Workspace:Raycast(at + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), groundParams)
			local gy = if down then down.Position.Y else rt.Position.Y - 3
			local pos = Vector3.new(at.X, gy, at.Z)
			while #st.traps >= maxN do -- 오래된 덫부터 치운다
				local old = table.remove(st.traps, 1)
				if old.part then
					old.part:Destroy()
				end
				old.done = true
			end
			local model = trapModel(pos)
			if not model then
				return
			end
			local trap = { part = model, done = false }
			table.insert(st.traps, trap)
			api.fx({ t = "cast", id = "A_TrapSet", pos = pos })
			local center = pos + Vector3.new(0, 3, 0) -- 몸통 높이
			task.spawn(function()
				local t0 = os.clock()
				while not trap.done and os.clock() - t0 < 30 do
					local victims = api.inRadius(center, 1.6)
					if #victims > 0 then
						trap.done = true
						if aw then
							victims = api.inRadius(center, 3)
						end
						for _, rec in victims do
							api.applyRoot(rec, 2)
							api.hit(ctx, rec, 1.2)
						end
						api.fx({ t = "cast", id = "A_TrapSnap", pos = pos, r = if aw then 3 else 1.6 })
						trapSnap(model) -- 턱이 「철컥」 닫힘
						task.wait(0.9)
						break
					end
					task.wait(0.1)
				end
				trap.done = true
				local i = table.find(st.traps, trap)
				if i then
					table.remove(st.traps, i)
				end
				model:Destroy()
			end)
		end)
	end

	S.A_Scatter = function(ctx) -- 산탄 사격: 전방 부채꼴 5발 각 80%, 5m 안 적 넉백 / 각성: 7발
		local dir = aimDir(ctx)
		local n = if awakened(ctx) then 7 else 5
		api.fx({ t = "cast", id = "A_Scatter", who = ctx.player, pos = ctx.root.Position, dir = dir, n = n })
		task.delay(Anims.impact("A_Scatter"), function() -- 12-16: 스킬 함수 안에서 기다리면 비용·쿨·시전자(castingPlayer)가 그동안 묶임 → delay
			local from = bowFrom(ctx, dir)
			for i = 1, n do
				local deg = -25 + 50 * (i - 1) / (n - 1)
				arrow(ctx, from, turn(dir, deg), 25, {
					speed = 120, size = Vector3.new(0.25, 0.25, 2.4),
					onHit = function(rec)
						api.hit(ctx, rec, 0.8)
					end,
				})
			end
			local _, _, r2 = api.getChar(ctx.player)
			local origin = (r2 or ctx.root).Position
			for _, rec in api.inCone(origin, dir, 5, 60) do
				api.knockback(rec, rec.root.Position - origin, 6, 0.25)
			end
		end)
	end

	S.A_Mark = function(ctx) -- 표식 사격: 8초 표식(파티 전체 피해 +15%, 은신 드러냄) / 각성: 표식 대상 처치 시 쿨 초기화
		local range = 40 * (ctx.stats.rangeMult or 1)
		local target = pickTarget(ctx.root.Position, aimDir(ctx), range, 25)
		if not target then
			api.toPlayer(ctx.player, { t = "note", text = "대상 없음" })
			return false
		end
		api.fx({ t = "cast", id = "A_Mark", who = ctx.player, pos = ctx.root.Position, dir = api.flat(target.root.Position - ctx.root.Position), target = target.model })
		task.delay(Anims.impact("A_Mark"), function() -- 12-16: 스킬 함수 안에서 기다리면 비용·쿨·시전자(castingPlayer)가 그동안 묶임 → delay
			if target.dead then
				return
			end
			local from = bowFrom(ctx, target.root.Position - ctx.root.Position)
			local to = target.root.Position
			local spd = 160
			api.fx({ t = "arrow", a = from, dir = (to - from).Unit, speed = spd, range = (to - from).Magnitude + 0.5, who = ctx.player, pal = "blood", big = true })
			task.wait((to - from).Magnitude / spd)
			if target.dead then
				return
			end
			local old = target.status.mark
			if old and old.part then
				old.part:Destroy()
			end
			local mark = { untilT = os.clock() + 8, owner = ctx.player, awaken = awakened(ctx), part = nil }
			target.status.mark = mark
			api.fx({ t = "cast", id = "A_MarkOn", pos = target.root.Position, target = target.model, dur = 8 }) -- 머리 위 과녁 표시(클라이언트)
			task.delay(8, function()
				if target.status.mark == mark then
					target.status.mark = nil
				end
			end)
		end)
	end

	S.A_Hawk = function(ctx) -- 사냥매: 10초간 대상을 쫓으며 초당 50% / 각성: 매 2마리
		local range = 40 * (ctx.stats.rangeMult or 1)
		local first = pickTarget(ctx.root.Position, aimDir(ctx), range, 30)
		if not first then
			api.toPlayer(ctx.player, { t = "note", text = "대상 없음" })
			return false
		end
		api.fx({ t = "cast", id = "A_Hawk", who = ctx.player, pos = ctx.root.Position, dir = aimDir(ctx) })
		task.delay(Anims.impact("A_Hawk"), function() -- 팔을 뻗어 띄우는 순간 -- 12-16: 스킬 함수 안에서 기다리면 비용·쿨·시전자(castingPlayer)가 그동안 묶임 → delay
			local count = if awakened(ctx) then 2 else 1
			local function nearestTo(pos: Vector3, skip)
				local best, bestD = nil, math.huge
				for _, rec in api.inRadius(pos, 30) do
					if rec ~= skip then
						local d = (rec.root.Position - pos).Magnitude
						if d < bestD then
							best, bestD = rec, d
						end
					end
				end
				return best
			end
			for k = 1, count do
				local target = if k == 1 then first else (nearestTo(first.root.Position, first) or first)
				-- 판정·위치만 서버(보이지 않는 부품). 매 모양·날갯짓은 클라이언트가 이 부품을 따라 그린다(A_HawkBird)
				local bird = Instance.new("Part")
				bird.Name = "Hawk_" .. tostring(math.random(1, 1e9)) -- 클라이언트가 이름으로 찾는다(만든 즉시 보낸 참조는 아직 복제 전이라 nil 로 감)
				bird.Size = Vector3.new(0.4, 0.4, 0.4)
				bird.Transparency = 1
				bird.Anchored = true
				bird.CanCollide = false
				bird.CanQuery = false
				bird.CanTouch = false
				local _, _, r2 = api.getChar(ctx.player)
				local pos = (r2 or ctx.root).Position + Vector3.new(0, 4, 0)
				bird.CFrame = CFrame.new(pos)
				bird.Parent = Workspace:FindFirstChild("CombatFX") or Workspace
				api.fx({ t = "cast", id = "A_HawkBird", birdName = bird.Name, dur = 10, pos = pos })
				task.spawn(function()
					local t0, nextHit, ang = os.clock(), os.clock() + 0.6, k * math.pi
					while os.clock() - t0 < 10 do
						local dt = task.wait(0.05)
						if not target or target.dead then
							local _, _, root = api.getChar(ctx.player)
							target = if root then nearestTo(root.Position, nil) else nil
							if not target then
								break
							end
						end
						ang += dt * 4
						local goal = target.root.Position + Vector3.new(math.cos(ang) * 3, 3 + math.sin(ang * 2) * 0.6, math.sin(ang) * 3)
						local step = goal - pos
						local maxStep = 60 * dt
						if step.Magnitude > maxStep then
							step = step.Unit * maxStep
						end
						local newPos = pos + step
						if (newPos - pos).Magnitude > 0.01 then
							bird.CFrame = CFrame.lookAt(newPos, newPos + (newPos - pos))
						end
						pos = newPos
						if os.clock() >= nextHit and (pos - target.root.Position).Magnitude < 6 then
							nextHit = os.clock() + 1
							api.hit(ctx, target, 0.5)
							api.fx({ t = "cast", id = "A_HawkHit", pos = target.root.Position, dir = api.flat(target.root.Position - pos), bird = bird })
						end
					end
					bird:Destroy()
				end)
			end
		end)
	end

	S.A_Storm = function(ctx) -- 폭풍 연사: 3초간 15발(각 60%), 걸으며 사격 / 각성: 20발
		local n = if awakened(ctx) then 20 else 15
		local base = aimDir(ctx)
		local range = 35
		api.fx({ t = "cast", id = "A_Storm", who = ctx.player, pos = ctx.root.Position, dir = base, dur = 3, n = n })
		task.spawn(function()
			task.wait(Anims.impact("A_Storm"))
			for _ = 1, n do
				local _, _, root = api.getChar(ctx.player)
				if not root then
					break
				end
				local look = api.flat(root.CFrame.LookVector)
				local target = pickTarget(root.Position, look, range * (ctx.stats.rangeMult or 1), 60)
				local dir = if target then (target.root.Position - root.Position).Unit else turn(base, math.random(-6, 6))
				arrow(ctx, root.Position + Vector3.new(0, 1, 0) + api.flat(dir) * 1.5, dir, range, {
					speed = 150, size = Vector3.new(0.25, 0.25, 2.6),
					onHit = function(rec)
						api.hit(ctx, rec, 0.6)
					end,
				})
				task.wait(3 / n)
			end
		end)
	end

	---------------------------------------------------------------- 도적
	local SHADOW = Color3.fromRGB(170, 100, 230)
	local VENOM = Color3.fromRGB(120, 220, 90)

	-- 근접 대상: 조준 쪽 넓은 원뿔에서 가장 가까운 적
	local function meleeTarget(ctx, range: number)
		return pickTarget(ctx.root.Position, aimDir(ctx), range, 60)
	end

	S.R_Shadow = function(ctx) -- 그림자 습격: 15m 안 대상 등 뒤로 순간이동 + 200% / 각성: 2초간 등 뒤 공격 치명타 확정
		local rec = pickTarget(ctx.root.Position, aimDir(ctx), 15, 60) or api.nearestMonster(ctx.root.Position, 15)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		local tp = rec.root.Position
		local y = ctx.root.Position.Y
		local behind = tp - rec.root.CFrame.LookVector * (rec.def.radius + 2)
		local dest = Vector3.new(behind.X, y, behind.Z)
		-- 12-12 밤: 웅크렸다(동작) 사라지는 순간 옮기고, 찌르는 순간 피해 — 이펙트는 클라이언트 SkillFx.R_Shadow
		api.fx({ t = "cast", id = "R_Shadow", who = ctx.player, pos = ctx.root.Position, dir = api.flat(tp - ctx.root.Position), dest = dest, target = tp })
		local T = Anims.impact("R_Shadow")
		local char = ctx.char
		task.delay(T * 0.66, function()
			if char.Parent then
				char:PivotTo(CFrame.lookAt(dest, Vector3.new(tp.X, y, tp.Z)))
			end
		end)
		local aw = awakened(ctx)
		task.delay(T, function()
			if aw then
				ctx.st.backCritUntil = os.clock() + 2
			end
			if not rec.dead then
				api.hit(ctx, rec, 2.0, { crit = true })
			end
		end)
	end

	S.R_Poison = function(ctx) -- 독 바르기: 10초간 기본 공격에 독(초당 20%, 3중첩) / 각성: 5중첩
		ctx.st.poisonUntil = os.clock() + 10
		ctx.st.poisonMax = if awakened(ctx) then 5 else 3
		api.notify(ctx.player, "독 바르기")
		api.fx({ t = "cast", id = "R_Poison", who = ctx.player, pos = ctx.root.Position, dir = aimDir(ctx), dur = 10 })
	end

	S.R_Shuriken = function(ctx) -- 표창 투척: 3방향 표창 각 90%, 사거리 15m / 각성: 표창에 독 1중첩
		local dir = aimDir(ctx)
		api.fx({ t = "cast", id = "R_Shuriken", who = ctx.player, pos = ctx.root.Position, dir = dir })
		task.wait(Anims.impact("R_Shuriken")) -- 손을 뿌리는 순간에 날린다
		local _, _, r2 = api.getChar(ctx.player)
		local from = (if r2 then r2.Position else ctx.root.Position) + Vector3.new(0, 1, 0)
		for _, deg in { -15, 0, 15 } do
			api.launch(from, turn(dir, deg), {
				speed = 60, range = 15, radius = 1, -- 12-16: 110 → 60(표창 모델이 눈에 보이게 — 15m 를 0.25초)
				size = Vector3.new(0.9, 0.15, 0.9), shape = Enum.PartType.Block,
				color = Color3.fromRGB(200, 200, 215), invisible = true, -- 12-16 모양은 클라이언트 Vfx.shuriken(블렌더 표창)
				onHit = function(rec)
					api.hit(ctx, rec, 0.9)
					if awakened(ctx) then
						api.applyPoison(rec, ctx.player, ctx.stats.atk * 0.2, 4, ctx.st.poisonMax)
					end
				end,
			})
		end
	end

	S.R_Smoke = function(ctx) -- 연막탄: 반경 6m 연막 4초, 아군 회피 +40%, 적은 대상을 놓침 / 각성: 연막 안 아군 이동속도 +20%
		local pos = ctx.root.Position
		local aw = awakened(ctx)
		api.fx({ t = "cast", id = "R_Smoke", who = ctx.player, pos = pos, r = 6, dur = 3.7 }) -- 12-12 밤: 연기는 클라이언트 SkillFx.R_Smoke
		task.spawn(function()
			task.wait(Anims.impact("R_Smoke"))
			for _ = 1, 8 do
				for _, p in api.playersNear(pos, 6) do
					local st = api.states[p]
					if st then
						st.smokedUntil = os.clock() + 0.7
						if aw then
							api.speedBuff(p, 0.2, 0.7)
						end
					end
				end
				task.wait(0.5)
			end
		end)
	end

	S.R_Stealth = function(ctx) -- 은신: 6초(이동속도 +30%), 첫 공격 치명타 + 피해 50% / 각성: 은신 중 이동속도 +50%(12-16 사용자 「도적이잖아, 이속 버프」)
		api.fx({ t = "cast", id = "R_Stealth", who = ctx.player, pos = ctx.root.Position })
		local aw = awakened(ctx)
		task.delay(Anims.impact("R_Stealth"), function() -- 몸을 감추는 동작이 끝나는 순간 사라짐
			api.stealth(ctx.player, 6, true, if aw then 0.5 else 0.3)
		end)
		api.notify(ctx.player, "은신")
	end

	S.R_Hamstring = function(ctx) -- 다리 베기: 단일 160% + 2초 이동 불가 / 각성: 4초 출혈(초당 25%)
		local rec = meleeTarget(ctx, 7)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		api.fx({ t = "cast", id = "R_Hamstring", who = ctx.player, pos = ctx.root.Position, dir = api.flat(rec.root.Position - ctx.root.Position), target = rec.root.Position, root = 2 })
		local aw = awakened(ctx)
		task.delay(Anims.impact("R_Hamstring"), function()
			if rec.dead then
				return
			end
			api.hit(ctx, rec, 1.6)
			if not rec.dead then
				api.applyRoot(rec, 2)
				if aw then
					api.applyBleed(rec, ctx.player, ctx.stats.atk * 0.25, 4)
				end
			end
		end)
	end

	S.R_Blades = function(ctx) -- 칼날 폭풍: 0.8초간 주변 5m 6번 베기(각 70%) / 각성: 끝나면 회피 쿨 초기화
		local aw = awakened(ctx)
		api.fx({ t = "cast", id = "R_Blades", who = ctx.player, pos = ctx.root.Position, dur = 0.8 }) -- 12-12 밤: 칼금·잔상은 클라이언트 SkillFx.R_Blades
		task.spawn(function()
			local B = Anims.skill.R_Blades
			task.wait(B.first or 0.12) -- 첫 난도질이 닿는 순간(동작 rogue_skills_v5.blades: first + step·i)
			for i = 1, 6 do
				local _, _, root = api.getChar(ctx.player)
				if not root then
					return
				end
				for _, rec in api.inRadius(root.Position, 5) do
					api.hit(ctx, rec, 0.7)
				end
				task.wait(B.step or 0.13)
			end
			if aw then
				api.resetDodge(ctx.player)
			end
		end)
	end

	-- 캐릭터 겉모습만 복사한 분신(움직이지 않음, 부딪히지 않음)
	local function makeClone(ctx, cf: CFrame)
		local ch = ctx.char
		local was = ch.Archivable
		ch.Archivable = true
		local c = ch:Clone()
		ch.Archivable = was
		if not c then
			return nil
		end
		for _, d in c:GetDescendants() do
			if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("BillboardGui") or d.Name == "MagicShield" then -- 이름표도 빼기(12-12 밤: 분신 머리 위에 이름이 두 번 보였음)
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
				if d:GetAttribute("ArmorOrigT") ~= nil then
					d.Transparency = 1 -- 12-18 밤: 방어구가 덮어 숨긴 몸 부위·투구 밑 머리 장식은 분신에서도 숨김(전엔 맨몸 아바타가 보였음)
				elseif d.Name ~= "HumanoidRootPart" then
					d.Transparency = math.min(d.Transparency, 0.3)
				end
			elseif d:IsA("Decal") then
				d.Transparency = 0
			end
		end
		-- 12-19 장갑 손 조각: 화면(ArmorWrist)처럼 손목 꺾임의 30%만 — 분신은 굳은 자세라 여기서 한 번 맞춤
		local gear = c:FindFirstChild("ArmorGear")
		for _, side in { "Right", "Left" } do
			local piece = gear and gear:FindFirstChild(if side == "Right" then "gloves_RH" else "gloves_LH")
			local hand = c:FindFirstChild(side .. "Hand")
			local m = hand and hand:FindFirstChild(side .. "Wrist")
			local w = piece and piece:FindFirstChildWhichIsA("Weld")
			if piece and m and m:IsA("Motor6D") and m.Part0 and w then
				local p0 = m.Part0.CFrame * m.C0
				local t = p0:Inverse() * (hand.CFrame * m.C1)
				local wc0 = w.C0
				w:Destroy() -- 굳은 분신이라 용접은 필요 없음(남아 있으면 자리를 되돌릴 수 있어서)
				piece.CFrame = p0 * CFrame.new():Lerp(t, 0.3) * m.C1:Inverse() * wc0
			end
		end
		local hum = c:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		end
		local hl = Instance.new("Highlight")
		hl.FillColor = SHADOW
		hl.FillTransparency = 0.45
		hl.OutlineColor = Color3.fromRGB(60, 20, 90)
		hl.Parent = c
		c.Name = "ShadowClone"
		c:PivotTo(cf)
		c.Parent = Workspace:FindFirstChild("CombatFX") or Workspace
		return c
	end

	S.R_Clone = function(ctx) -- 그림자 분신: 분신을 남기고 4초 은신 이동, 분신이 터지며 반경 4m 150% / 각성: 분신 2개
		local base = ctx.root.CFrame
		local n = if awakened(ctx) then 2 else 1
		local clones = {}
		for i = 1, n do
			local off = if i == 1 then Vector3.zero else base.RightVector * 3.5
			local c = makeClone(ctx, base + off)
			if c then
				table.insert(clones, c)
			end
		end
		local spots = {}
		for _, c in clones do
			table.insert(spots, c:GetPivot().Position)
		end
		api.fx({ t = "cast", id = "R_Clone", who = ctx.player, pos = ctx.root.Position, spots = spots })
		api.stealth(ctx.player, 4, true, 0.3) -- 12-16 은신 이동 +30%
		task.delay(2, function()
			for _, c in clones do
				local pos = c:GetPivot().Position
				api.fx({ t = "cast", id = "R_CloneBoom", who = ctx.player, pos = pos, r = 4 })
				for _, rec in api.inRadius(pos, 4) do
					api.hit(ctx, rec, 1.5, { keepStealth = true })
				end
				c:Destroy()
			end
		end)
	end

	S.R_Vital = function(ctx) -- 급소 찌르기: 단일 500%, 대상 체력 30% 이하면 1.5배 / 각성: 처치 시 쿨 절반 돌려받음
		local rec = meleeTarget(ctx, 7)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		local low = rec.hp / rec.def.hp <= 0.3
		api.fx({ t = "cast", id = "R_Vital", who = ctx.player, pos = ctx.root.Position, dir = api.flat(rec.root.Position - ctx.root.Position), target = rec.root.Position })
		-- 찌르는 순간에 피해(동작 준비가 길어 0.4초쯤). 각성: 처치하면 그때 남은 쿨 절반을 돌려받음(api.refundCd)
		local aw = awakened(ctx)
		task.delay(Anims.impact("R_Vital"), function()
			if rec.dead then
				return
			end
			api.hit(ctx, rec, 5.0 * (if low then 1.5 else 1))
			if aw and rec.dead then
				api.refundCd(ctx.player, "R_Vital", 0.5)
				api.notify(ctx.player, "급소 · 쿨타임 절반")
			end
		end)
	end

	return S
end
