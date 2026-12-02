-- 직업 스킬 구현 (Jobs.luau 의 설명과 같은 값). 5랭크(ctx.rank >= 5)면 각성 효과가 붙는다.
-- 각 함수는 ctx 를 받는다. false 를 돌려주면 「발동 안 함」(비용·쿨타임 안 씀).
-- ctx: player, st(전투 상태), char, root, aim(조준 방향), point(조준한 땅 위치), rank, skill, stats, rankMult
local Workspace = game:GetService("Workspace")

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
		api.fx({ t = "slash", pos = ctx.root.Position, dir = dir, big = true, color = WARRIOR, range = 8 })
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
		api.fx({ t = "disc", pos = ctx.root.Position, r = 10, color = Color3.fromRGB(255, 170, 60), dur = 0.6 })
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
		api.fx({ t = "burst", pos = best.root.Position, r = 2.5, color = Color3.fromRGB(220, 200, 160), dur = 0.3 })
		api.hit(ctx, best, 1.4)
		if not best.dead then
			api.applyStun(best, 1.5, if awakened(ctx) then 0.2 else nil)
		end
	end

	S.W_Whirl = function(ctx) -- 회전 베기: 2초간 회전, 반경 5m 초당 120% / 각성: 지속 3초
		local ticks = if awakened(ctx) then 6 else 4
		task.spawn(function()
			for _ = 1, ticks do
				local _, _, root = api.getChar(ctx.player)
				if not root then
					break
				end
				api.fx({ t = "disc", pos = root.Position, r = 5, color = Color3.fromRGB(255, 110, 90), dur = 0.35 })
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
		api.fx({ t = "slash", pos = ctx.root.Position, dir = api.flat(flatTo), big = false, color = Color3.fromRGB(190, 190, 200), range = flatTo.Magnitude })
		local heavy = (best.def.rank or "normal") ~= "normal"
		local gap = math.max(0, flatTo.Magnitude - best.def.radius - 2.5)
		if heavy then
			api.dash(ctx, api.flat(flatTo), gap, 0.25, nil) -- 무거운 적: 내가 끌려감
		else
			api.knockback(best, -flatTo, gap, 0.25)
		end
		task.delay(0.25, function()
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
		api.fx({ t = "burst", pos = ctx.root.Position + aimDir(ctx) * 2, r = 2.2, color = Color3.fromRGB(200, 210, 230), dur = 1.5 })
	end

	S.W_Quake = function(ctx) -- 대지 가르기: 전방 12m 직선 충격파 300% + 1초 띄우기 / 각성: 충격파 2번
		local dir = aimDir(ctx)
		local origin = ctx.root.Position
		local function wave()
			api.fx({ t = "slash", pos = origin, dir = dir, big = true, color = Color3.fromRGB(200, 150, 90), range = 12 })
			for k = 1, 4 do
				api.fx({ t = "burst", pos = origin + dir * (k * 3) - Vector3.new(0, 2.5, 0), r = 2.4, color = Color3.fromRGB(170, 130, 80), dur = 0.35 })
			end
			for _, rec in inLine(origin, dir, 12, 2.5) do
				api.hit(ctx, rec, 3.0)
				if not rec.dead then
					api.applyStun(rec, 1) -- 띄우기: 1초 동안 아무것도 못 함
				end
			end
		end
		wave()
		if awakened(ctx) then
			task.delay(0.45, wave)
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
		api.fx({ t = "disc", pos = ctx.root.Position, r = 10, color = Color3.fromRGB(230, 200, 120), dur = 0.7 })
	end

	S.W_Unyield = function(ctx) -- 불굴의 의지: 6초간 경직·넉백·속박 면역, 받는 피해 −30% / 각성: 체력이 1 아래로 안 떨어짐
		ctx.st.unyieldUntil = os.clock() + 6
		ctx.st.unyieldAwaken = awakened(ctx)
		ctx.st.rootUntil = 0
		api.fx({ t = "disc", pos = ctx.root.Position, r = 4, color = Color3.fromRGB(255, 90, 60), dur = 0.8 })
		api.notify(ctx.player, "불굴의 의지")
	end

	---------------------------------------------------------------- 마법사
	S.M_Fireball = function(ctx) -- 화염구: 반경 4m 폭발 200% + 3초 화상
		local origin = ctx.root.Position + Vector3.new(0, 1, 0)
		api.launch(origin, ctx.aim, {
			speed = 70, range = 60, radius = 1, size = Vector3.new(1.8, 1.8, 1.8),
			color = Color3.fromRGB(255, 120, 40),
			onEnd = function(pos)
				elementFx(pos, 4, Color3.fromRGB(255, 120, 40), 0.45)
				for _, rec in api.inRadius(pos, 4) do
					api.hit(ctx, rec, 2.0, { element = "fire" })
					api.applyBurn(rec, ctx.player, ctx.stats.atk * 0.25, 3)
				end
			end,
		})
	end

	S.M_FrostRing = function(ctx) -- 서리 고리: 주변 8m 130% + 3초 둔화 50%
		local pos = ctx.root.Position
		api.fx({ t = "disc", pos = pos, r = 8, color = Color3.fromRGB(140, 210, 255), dur = 0.5 })
		for _, rec in api.inRadius(pos, 8) do
			api.hit(ctx, rec, 1.3, { element = "frost" })
			api.applySlow(rec, 0.5, 3)
		end
	end

	S.M_Blink = function(ctx) -- 점멸: 바라보는 방향으로 12m 순간이동
		local dir = api.flat(ctx.root.CFrame.LookVector)
		local from = ctx.root.Position
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { ctx.char, Workspace:FindFirstChild("Monsters"), Workspace:FindFirstChild("CombatFX") }
		params.RespectCanCollide = true
		local dest = from + dir * 12
		local wall = Workspace:Raycast(from, dir * 12, params)
		if wall then
			dest = wall.Position - dir * 2
		end
		elementFx(from, 2.5, Color3.fromRGB(150, 130, 255), 0.3)
		ctx.char:PivotTo(CFrame.lookAt(dest, dest + dir))
		elementFx(dest, 2.5, Color3.fromRGB(150, 130, 255), 0.3)
	end

	---------------------------------------------------------------- 궁수
	S.A_Pierce = function(ctx) -- 관통 화살: 직선으로 꿰뚫는 화살 220%
		api.launch(ctx.root.Position + Vector3.new(0, 1, 0), ctx.aim, {
			speed = 140, range = 40, radius = 1.2, pierce = true,
			size = Vector3.new(0.35, 0.35, 5), shape = Enum.PartType.Block,
			color = Color3.fromRGB(150, 255, 150),
			onHit = function(rec)
				api.hit(ctx, rec, 2.2)
			end,
		})
	end

	S.A_Rain = function(ctx) -- 화살비: 지정 위치 반경 6m, 3초간 초당 90%
		local root = ctx.root
		local pt = ctx.point or (root.Position + api.flat(root.CFrame.LookVector) * 20)
		local off = pt - root.Position
		if off.Magnitude > 40 then
			pt = root.Position + off.Unit * 40
		end
		task.spawn(function()
			for _ = 1, 3 do
				api.fx({ t = "disc", pos = pt, r = 6, color = Color3.fromRGB(120, 230, 120), dur = 0.9 })
				for _, rec in api.inRadius(pt, 6) do
					api.hit(ctx, rec, 0.9)
				end
				task.wait(1)
			end
		end)
	end

	S.A_Leap = function(ctx) -- 후방 도약: 뒤로 8m 뛰며 화살 150%, 착지 후 이동속도 +30%
		local look = api.flat(ctx.root.CFrame.LookVector)
		api.dash(ctx, -look, 8, 0.3, nil)
		local aim = ctx.aim
		task.delay(0.12, function()
			local _, _, root = api.getChar(ctx.player)
			if not root then
				return
			end
			api.launch(root.Position + Vector3.new(0, 1, 0), aim, {
				speed = 130, range = 40, radius = 1.2,
				size = Vector3.new(0.3, 0.3, 3), shape = Enum.PartType.Block,
				color = Color3.fromRGB(150, 255, 150),
				onHit = function(rec)
					api.hit(ctx, rec, 1.5)
				end,
			})
		end)
	end

	---------------------------------------------------------------- 도적
	S.R_Shadow = function(ctx) -- 그림자 습격: 15m 안 대상 등 뒤로 순간이동 + 200%
		local rec = api.nearestMonster(ctx.root.Position, 15)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		local tp = rec.root.Position
		local y = ctx.root.Position.Y
		local behind = tp - rec.root.CFrame.LookVector * (rec.def.radius + 2)
		local dest = Vector3.new(behind.X, y, behind.Z)
		elementFx(ctx.root.Position, 2.5, Color3.fromRGB(170, 100, 230), 0.3)
		ctx.char:PivotTo(CFrame.lookAt(dest, Vector3.new(tp.X, y, tp.Z)))
		elementFx(dest, 2.5, Color3.fromRGB(170, 100, 230), 0.3)
		api.hit(ctx, rec, 2.0, { crit = true })
	end

	S.R_Poison = function(ctx) -- 독 바르기: 10초간 기본 공격에 독(초당 20%, 3중첩)
		ctx.st.poisonUntil = os.clock() + 10
		api.notify(ctx.player, "독 바르기")
		elementFx(ctx.root.Position, 2, Color3.fromRGB(120, 220, 90), 0.4)
	end

	S.R_Smoke = function(ctx) -- 연막탄: 반경 6m 연막 4초, 아군 회피 +40%, 적은 대상을 놓침
		local pos = ctx.root.Position
		api.fx({ t = "disc", pos = pos, r = 6, color = Color3.fromRGB(150, 150, 160), dur = 4 })
		task.spawn(function()
			for _ = 1, 8 do
				for _, p in game:GetService("Players"):GetPlayers() do
					local _, _, root = api.getChar(p)
					local st = api.states[p]
					if root and st and (root.Position - pos).Magnitude <= 6 then
						st.smokedUntil = os.clock() + 0.7
					end
				end
				task.wait(0.5)
			end
		end)
	end

	return S
end
