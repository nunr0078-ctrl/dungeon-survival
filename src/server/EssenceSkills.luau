-- 정수 액티브 구현 (Config/Essences.luau 의 actives 와 같은 id·설명). Skills.luau 와 같은 틀:
-- 각 함수는 ctx(player, st, char, root, aim, point, skill, stats, rankMult)를 받고, false 를 돌려주면 발동 안 함.
local Workspace = game:GetService("Workspace")
local SafeSpot = require(script.Parent.SafeSpot)

return function(api)
	local S = {}

	local function burst(pos: Vector3, r: number, color: Color3, dur: number?)
		api.fx({ t = "burst", pos = pos, r = r, color = color, dur = dur or 0.4 })
	end

	---------------------------------------------------------------- 고블린
	S.E_Goblin_1 = function(ctx) -- 독 단검: 던져서 140% + 5초 중독
		api.launch(ctx.root.Position + Vector3.new(0, 1, 0), ctx.aim, {
			speed = 110, range = 30, radius = 1,
			size = Vector3.new(0.3, 0.3, 1.6), shape = Enum.PartType.Block,
			color = Color3.fromRGB(110, 220, 90),
			onHit = function(rec)
				api.hit(ctx, rec, 1.4)
				api.applyPoison(rec, ctx.player, ctx.stats.atk * 0.25, 5)
			end,
		})
	end

	S.E_Goblin_2 = function(ctx) -- 덫 만들기(원작 액티브): 10초 안에 밟은 적 2초 속박 + 120%
		local pos = ctx.root.Position - Vector3.new(0, 2.5, 0)
		local trap = Instance.new("Part")
		trap.Name = "EssenceTrap"
		trap.Shape = Enum.PartType.Cylinder
		trap.Size = Vector3.new(0.2, 4, 4)
		trap.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
		trap.Color = Color3.fromRGB(150, 110, 70)
		trap.Material = Enum.Material.Metal
		trap.Anchored = true
		trap.CanCollide = false
		trap.CanQuery = false
		trap.CanTouch = false
		trap.Parent = Workspace:FindFirstChild("CombatFX") or Workspace
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < 10 and trap.Parent do
				local hits = api.inRadius(pos, 2.4)
				if #hits > 0 then
					burst(pos, 3, Color3.fromRGB(170, 100, 230), 0.4)
					for _, rec in hits do
						api.hit(ctx, rec, 1.2)
						api.applyRoot(rec, 2)
					end
					break
				end
				task.wait(0.15)
			end
			trap:Destroy()
		end)
	end

	---------------------------------------------------------------- 고블린 검사·홉고블린 (원작에 정수 정보 없음 → 설계)
	S.E_GoblinSword_1 = function(ctx) -- 휘둘러 베기: 앞쪽 6m 넓은 부채꼴 150%
		local dir = ctx.aim
		api.fx({ t = "slash", pos = ctx.root.Position, dir = dir, big = true, color = Color3.fromRGB(170, 180, 200), range = 6 })
		for _, rec in api.inCone(ctx.root.Position, dir, 6, 80) do
			api.hit(ctx, rec, 1.5)
		end
	end

	S.E_Hobgoblin_1 = function(ctx) -- 내려찍기: 앞쪽 4m 지점 반경 5m 200% + 1초 기절
		local center = ctx.root.Position + ctx.aim * 4
		burst(center - Vector3.new(0, 2.5, 0), 5, Color3.fromRGB(170, 120, 70), 0.45)
		for _, rec in api.inRadius(center, 5) do
			api.hit(ctx, rec, 2.0)
			api.applyStun(rec, 1)
		end
	end

	S.E_Hobgoblin_2 = function(ctx) -- 위협의 포효: 주변 7m 적 2.5초 공포
		burst(ctx.root.Position, 7, Color3.fromRGB(230, 80, 70), 0.5)
		for _, rec in api.inRadius(ctx.root.Position, 7) do
			api.applyFear(rec, 2.5, ctx.root.Position)
		end
	end

	---------------------------------------------------------------- 고블린 궁수
	S.E_GoblinArcher_1 = function(ctx) -- 도둑 걸음: 6초 은신(원작: 멈춰 있거나 천천히 움직일 때 잘 숨는다 → 은신 중 느려짐)
		api.stealth(ctx.player, 6, false)
		burst(ctx.root.Position, 3, Color3.fromRGB(110, 220, 90), 0.35)
	end

	---------------------------------------------------------------- 구울
	S.E_Ghoul_1 = function(ctx) -- 도약 할퀴기: 12m 안 적에게 뛰어들어 160% + 출혈
		local rec = api.nearestMonster(ctx.root.Position, 12)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		local to = rec.root.Position - ctx.root.Position
		local dir = api.flat(to)
		local dist = math.max(0, Vector3.new(to.X, 0, to.Z).Magnitude - rec.def.radius - 1.5)
		api.dash(ctx, dir, dist, 0.2, nil)
		task.delay(0.2, function()
			if not rec.dead then
				api.fx({ t = "slash", pos = rec.root.Position, dir = dir, big = true, color = Color3.fromRGB(230, 80, 70), range = 4 })
				api.hit(ctx, rec, 1.6)
				api.applyBleed(rec, ctx.player, ctx.stats.atk * 0.25, 4)
			end
		end)
	end

	S.E_Ghoul_2 = function(ctx) -- 포식: 3초 동안 최대 체력 15% 회복
		local _, hum = api.getChar(ctx.player)
		if not hum then
			return false
		end
		api.healOverTime(ctx, hum.MaxHealth * 0.15 / 3, 3)
		burst(ctx.root.Position, 3, Color3.fromRGB(190, 180, 170), 0.6)
	end

	---------------------------------------------------------------- 노움
	S.E_Gnome_1 = function(ctx) -- 돌 던지기: 150% + 2초 둔화 30%
		api.launch(ctx.root.Position + Vector3.new(0, 1.5, 0), ctx.aim, {
			speed = 75, range = 35, radius = 1.3, size = Vector3.new(1.6, 1.6, 1.6),
			color = Color3.fromRGB(150, 110, 70),
			onHit = function(rec)
				api.hit(ctx, rec, 1.5)
				api.applySlow(rec, 0.7, 2)
			end,
		})
	end

	S.E_Gnome_3 = function(ctx) -- 동화(원작 노움 액티브): 주변에 녹아들어 8초 은신
		api.stealth(ctx.player, 8, false)
		burst(ctx.root.Position - Vector3.new(0, 2, 0), 3.5, Color3.fromRGB(150, 120, 80), 0.5)
	end

	S.E_Gnome_2 = function(ctx) -- 진흙 갑옷: 5초 동안 받는 피해 −25%
		ctx.st.drUntil = os.clock() + 5
		ctx.st.dr = 0.25
		burst(ctx.root.Position, 3, Color3.fromRGB(220, 190, 130), 0.6)
		api.notify(ctx.player, "진흙 갑옷")
	end

	---------------------------------------------------------------- 칼날늑대
	S.E_BladeWolf_1 = function(ctx) -- 돌진 물기: 앞으로 8m, 처음 닿은 적 170%
		local dir = api.flat(ctx.root.CFrame.LookVector)
		local done = false
		api.fx({ t = "slash", pos = ctx.root.Position, dir = dir, big = false, color = Color3.fromRGB(150, 175, 220), range = 8 })
		api.dash(ctx, dir, 8, 0.22, function(pos)
			if done then
				return
			end
			local hits = api.inRadius(pos, 3)
			if hits[1] then
				done = true
				api.hit(ctx, hits[1], 1.7)
			end
		end)
	end

	S.E_BladeWolf_2 = function(ctx) -- 울부짖기: 6초 동안 나와 주변 아군 공격력 +15%
		for _, p in api.playersNear(ctx.root.Position, 15) do
			api.buffAtk(p, 0.15, 6)
		end
		api.fx({ t = "disc", pos = ctx.root.Position, r = 15, color = Color3.fromRGB(230, 80, 70), dur = 0.6 })
	end

	---------------------------------------------------------------- 폭군 타룬바스 (1층 균열 수호자, 무지개)
	S.E_Tarunbas_1 = function(ctx) -- 얼음 몽둥이: 앞쪽 6m 냉기 220% + 2초 둔화 50%
		local look = api.flat(ctx.root.CFrame.LookVector)
		api.fx({ t = "slash", pos = ctx.root.Position, dir = look, big = true, color = Color3.fromRGB(140, 210, 255), range = 6 })
		for _, rec in api.inCone(ctx.root.Position, look, 6, 60) do
			api.hit(ctx, rec, 2.2, { element = "frost" })
			api.applySlow(rec, 0.5, 2)
		end
	end

	S.E_Tarunbas_2 = function(ctx) -- 불굴(이름 원작 — 겜바바 아카이브: 타룬바스 정수의 핵심 스킬): 8초 받는 피해 −30% + 기절·속박·공포 면역(효과 설계)
		ctx.st.unyieldUntil = math.max(ctx.st.unyieldUntil, os.clock() + 8)
		api.addDr(ctx.player, "Indomitable", 0.3, 8)
		api.knockImmune(ctx.player, 8)
		api.fx({ t = "disc", pos = ctx.root.Position, r = 6, color = Color3.fromRGB(140, 210, 255), dur = 0.5 })
	end

	---------------------------------------------------------------- 2층 정수 공용 도구
	local function cone(ctx, range: number, half: number, mult: number, color: Color3, onHit: ((any) -> ())?)
		local dir = ctx.aim
		api.fx({ t = "slash", pos = ctx.root.Position, dir = dir, big = true, color = color, range = range })
		for _, rec in api.inCone(ctx.root.Position, dir, range, half) do
			api.hit(ctx, rec, mult)
			if onHit and not rec.dead then
				onHit(rec)
			end
		end
	end

	local function circle(ctx, center: Vector3, r: number, mult: number, color: Color3, onHit: ((any) -> ())?)
		burst(center - Vector3.new(0, 2, 0), r, color, 0.45)
		for _, rec in api.inRadius(center, r) do
			api.hit(ctx, rec, mult)
			if onHit and not rec.dead then
				onHit(rec)
			end
		end
	end

	-- 가까운 적에게 뛰어들어 친다(구울 도약 할퀴기와 같은 틀)
	local function leap(ctx, range: number, mult: number, color: Color3, onHit: ((any) -> ())?)
		local rec = api.nearestMonster(ctx.root.Position, range)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		local to = rec.root.Position - ctx.root.Position
		local dir = api.flat(to)
		local dist = math.max(0, Vector3.new(to.X, 0, to.Z).Magnitude - rec.def.radius - 1.5)
		api.dash(ctx, dir, dist, 0.22, nil)
		task.delay(0.22, function()
			if not rec.dead then
				api.fx({ t = "slash", pos = rec.root.Position, dir = dir, big = true, color = color, range = 4 })
				api.hit(ctx, rec, mult)
				if onHit and not rec.dead then
					onHit(rec)
				end
			end
		end)
		return true
	end

	-- 앞으로 돌진하며 지나간 적 모두 친다(한 번씩)
	local function charge(ctx, dist: number, dur: number, mult: number, knock: number, color: Color3)
		local dir = api.flat(ctx.root.CFrame.LookVector)
		local hitSet = {}
		api.fx({ t = "slash", pos = ctx.root.Position, dir = dir, big = true, color = color, range = dist })
		api.dash(ctx, dir, dist, dur, function(pos)
			for _, rec in api.inRadius(pos, 3.5) do
				if not hitSet[rec] then
					hitSet[rec] = true
					api.hit(ctx, rec, mult)
					if knock > 0 and not rec.dead then
						api.knockback(rec, dir, knock, 0.25)
					end
				end
			end
		end)
	end

	---------------------------------------------------------------- 2층 짐승의 소굴 (설계)
	S.E_GiantBladeWolf_1 = function(ctx) -- 몸통 박치기: 8m 돌진, 부딪힌 적 모두 180% + 넉백
		charge(ctx, 8, 0.25, 1.8, 6, Color3.fromRGB(150, 175, 220))
	end

	S.E_BloodBladeWolf_1 = function(ctx) -- 피의 송곳니: 6m 안 적 170% + 5초 출혈
		return leap(ctx, 6, 1.7, Color3.fromRGB(200, 60, 50), function(rec)
			api.applyBleed(rec, ctx.player, ctx.stats.atk * 0.3, 5)
		end)
	end

	S.E_WallMole_1 = function(ctx) -- 흙 뿌리기: 앞쪽 5m 120% + 2초 둔화 40%
		cone(ctx, 5, 55, 1.2, Color3.fromRGB(150, 120, 80), function(rec)
			api.applySlow(rec, 0.6, 2)
		end)
	end

	S.E_WallMoleQueen_1 = function(ctx) -- 굴 무너뜨리기: 앞쪽 6m 지점 반경 5m 150% + 1.5초 속박
		circle(ctx, ctx.root.Position + ctx.aim * 6, 5, 1.5, Color3.fromRGB(170, 140, 100), function(rec)
			api.applyRoot(rec, 1.5)
		end)
	end

	S.E_HalfMoonRockBear_1 = function(ctx) -- 앞발 후려치기: 앞쪽 5m 넓게 180% + 넉백
		cone(ctx, 5, 70, 1.8, Color3.fromRGB(120, 100, 90), function(rec)
			api.knockback(rec, ctx.aim, 6, 0.25)
		end)
	end

	S.E_Vulkar_1 = function(ctx) -- 급강하: 14m 안 적에게 내리꽂기 160%
		return leap(ctx, 14, 1.6, Color3.fromRGB(190, 180, 170), nil)
	end

	S.E_SaberTiger_1 = function(ctx) -- 도약 송곳니: 14m 안 적 220% + 4초 출혈
		return leap(ctx, 14, 2.2, Color3.fromRGB(230, 170, 90), function(rec)
			api.applyBleed(rec, ctx.player, ctx.stats.atk * 0.35, 4)
		end)
	end

	S.E_SaberTiger_2 = function(ctx) -- 포효: 주변 8m 적 2초 공포
		burst(ctx.root.Position, 8, Color3.fromRGB(220, 190, 130), 0.5)
		for _, rec in api.inRadius(ctx.root.Position, 8) do
			api.applyFear(rec, 2, ctx.root.Position)
		end
	end

	S.E_Werewolf_1 = function(ctx) -- 광란: 8초 공격력 +20%·이동 속도 +15%
		api.buffAtk(ctx.player, 0.2, 8)
		api.speedBuff(ctx.player, 0.15, 8)
		burst(ctx.root.Position, 3, Color3.fromRGB(200, 60, 50), 0.5)
	end

	S.E_Werewolf_2 = function(ctx) -- 연속 할퀴기: 앞쪽 5m 세 번 각 80% + 출혈
		for k = 0, 2 do
			task.delay(k * 0.18, function()
				if ctx.root.Parent then
					cone(ctx, 5, 60, 0.8, Color3.fromRGB(200, 70, 60), if k == 2 then function(rec)
						api.applyBleed(rec, ctx.player, ctx.stats.atk * 0.25, 4)
					end else nil)
				end
			end)
		end
	end

	---------------------------------------------------------------- 2층 망자의 땅
	S.E_Skeleton_1 = function(ctx) -- 뼈 방패: 5초 받는 피해 −30%
		ctx.st.drUntil = os.clock() + 5
		ctx.st.dr = 0.3
		burst(ctx.root.Position, 3, Color3.fromRGB(225, 230, 240), 0.6)
	end

	S.E_Skeleton_2 = function(ctx) -- 뼈 화살: 150%
		api.launch(ctx.root.Position + Vector3.new(0, 1.2, 0), ctx.aim, {
			speed = 100, range = 36, radius = 1, size = Vector3.new(0.3, 0.3, 1.8), shape = Enum.PartType.Block,
			color = Color3.fromRGB(225, 220, 205),
			onHit = function(rec)
				api.hit(ctx, rec, 1.5)
			end,
		})
	end

	S.E_Banshee_1 = function(ctx) -- 비명: 주변 7m 적 2초 공포
		burst(ctx.root.Position, 7, Color3.fromRGB(190, 210, 235), 0.6)
		for _, rec in api.inRadius(ctx.root.Position, 7) do
			api.applyFear(rec, 2, ctx.root.Position)
		end
	end

	S.E_ElderGhoul_1 = function(ctx) -- 물어뜯기: 5m 안 적 170%, 준 피해의 30% 회복
		local rec = api.nearestMonster(ctx.root.Position, 5)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		local hp0 = rec.hp
		api.fx({ t = "slash", pos = rec.root.Position, dir = ctx.aim, big = true, color = Color3.fromRGB(200, 60, 50), range = 4 })
		api.hit(ctx, rec, 1.7)
		local dealt = math.max(0, hp0 - math.max(rec.hp, 0))
		if dealt > 0 then
			api.heal(ctx.player, dealt * 0.3)
		end
	end

	S.E_GhoulLord_1 = function(ctx) -- 통솔의 포효: 6초 나와 아군 공격력 +15%, 주변 적 1초 공포
		for _, p in api.playersNear(ctx.root.Position, 15) do
			api.buffAtk(p, 0.15, 6)
		end
		api.fx({ t = "disc", pos = ctx.root.Position, r = 10, color = Color3.fromRGB(70, 66, 80), dur = 0.6 })
		for _, rec in api.inRadius(ctx.root.Position, 7) do
			api.applyFear(rec, 1, ctx.root.Position)
		end
	end

	-- 망자의 부름(원작 데스핀드 액티브): 땅에서 구울 둘을 불러낸다. 15초 동안 가까운 적을 쫓아 할퀸다(설계: 몬스터에게 맞지 않는 소환수)
	local function spawnGhoul(ctx, at: Vector3, life: number, tint: Color3?)
		local folder = Workspace:FindFirstChild("CombatFX") or Workspace
		local model = Instance.new("Model")
		model.Name = "SummonedGhoul"
		local color = tint or Color3.fromRGB(110, 120, 100)
		local function part(size: Vector3, offset: Vector3, c: Color3, ball: boolean?)
			local p = Instance.new("Part")
			p.Size = size
			p.Color = c
			p.Material = Enum.Material.SmoothPlastic
			if ball then
				p.Shape = Enum.PartType.Ball
			end
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p:SetAttribute("Offset", offset)
			p.Parent = model
			return p
		end
		local parts = {
			part(Vector3.new(1.6, 1.4, 2.6), Vector3.new(0, 0, 0), color),
			part(Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 0.6, -1.6), color, true),
			part(Vector3.new(0.25, 0.25, 0.25), Vector3.new(-0.3, 0.8, -2.15), Color3.fromRGB(220, 60, 50), true),
			part(Vector3.new(0.25, 0.25, 0.25), Vector3.new(0.3, 0.8, -2.15), Color3.fromRGB(220, 60, 50), true),
			part(Vector3.new(0.4, 1.4, 0.4), Vector3.new(-0.6, -1.1, -0.9), color:Lerp(Color3.new(0, 0, 0), 0.3)),
			part(Vector3.new(0.4, 1.4, 0.4), Vector3.new(0.6, -1.1, -0.9), color:Lerp(Color3.new(0, 0, 0), 0.3)),
			part(Vector3.new(0.4, 1.4, 0.4), Vector3.new(-0.6, -1.1, 0.9), color:Lerp(Color3.new(0, 0, 0), 0.3)),
			part(Vector3.new(0.4, 1.4, 0.4), Vector3.new(0.6, -1.1, 0.9), color:Lerp(Color3.new(0, 0, 0), 0.3)),
		}
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { Workspace.Terrain }
		local function ground(p: Vector3): Vector3
			local hit = Workspace:Raycast(p + Vector3.new(0, 6, 0), Vector3.new(0, -30, 0), params)
			return if hit then hit.Position + Vector3.new(0, 1.8, 0) else p
		end
		local pos = ground(at)
		local look = ctx.aim
		local function place()
			local cf = CFrame.lookAt(pos, pos + Vector3.new(look.X, 0, look.Z))
			for _, p in parts do
				p.CFrame = cf * CFrame.new(p:GetAttribute("Offset"))
			end
		end
		place()
		model.Parent = folder
		burst(pos - Vector3.new(0, 1.5, 0), 2.4, Color3.fromRGB(80, 70, 60), 0.5)
		task.spawn(function()
			local t0 = os.clock()
			local nextHit = 0
			while os.clock() - t0 < life and model.Parent and ctx.player.Parent do
				local dt = task.wait(0.1)
				local _, _, proot = api.getChar(ctx.player)
				local target = api.nearestMonster(pos, 22)
				local goal = if target then target.root.Position elseif proot then proot.Position else pos
				local to = Vector3.new(goal.X - pos.X, 0, goal.Z - pos.Z)
				local stopAt = if target then target.def.radius + 2 else 5
				if to.Magnitude > stopAt then
					local stepLen = math.min(to.Magnitude - stopAt, 20 * dt)
					pos = ground(pos + to.Unit * stepLen)
				end
				if to.Magnitude > 0.1 then
					look = to.Unit
				end
				place()
				if target and to.Magnitude <= stopAt + 1.5 and os.clock() >= nextHit then
					nextHit = os.clock() + 1.1
					api.fx({ t = "slash", pos = target.root.Position, dir = look, big = false, color = Color3.fromRGB(200, 70, 60), range = 3 })
					api.hit(ctx, target, 0.6, { keepStealth = true })
				end
			end
			burst(pos - Vector3.new(0, 1.5, 0), 2, Color3.fromRGB(80, 70, 60), 0.4)
			model:Destroy()
			api.summonGone(ctx) -- [어미새](인면조 정수): 소환수가 사라지면 영혼력·쿨 환급
		end)
	end

	S.E_Deathfiend_1 = function(ctx) -- 망자의 부름: 구울 둘을 15초 동안
		local side = Vector3.new(-ctx.aim.Z, 0, ctx.aim.X)
		spawnGhoul(ctx, ctx.root.Position + ctx.aim * 3 + side * 2.5, 15)
		spawnGhoul(ctx, ctx.root.Position + ctx.aim * 3 - side * 2.5, 15)
	end

	S.E_ChimeraWolf_1 = function(ctx) -- 무력화 포효(원작: 움직이지 못하게 하는 울음): 주변 8m 적 2초 기절
		api.fx({ t = "disc", pos = ctx.root.Position, r = 8, color = Color3.fromRGB(230, 80, 70), dur = 0.6 })
		for _, rec in api.inRadius(ctx.root.Position, 8) do
			api.applyStun(rec, 2)
		end
	end

	S.E_Dullahan_1 = function(ctx) -- 망령 돌격: 14m 돌격, 지나간 적 200% + 넉백
		charge(ctx, 14, 0.35, 2.0, 8, Color3.fromRGB(120, 200, 230))
	end

	S.E_Dullahan_2 = function(ctx) -- 목 없는 일격: 앞쪽 6m 넓게 250%
		cone(ctx, 6, 70, 2.5, Color3.fromRGB(150, 150, 165), nil)
	end

	---------------------------------------------------------------- 2층 바위사막
	S.E_CorruptedGnome_1 = function(ctx) -- 썩은 진흙: 주변 5m 120% + 4초 중독
		circle(ctx, ctx.root.Position, 5, 1.2, Color3.fromRGB(120, 90, 130), function(rec)
			api.applyPoison(rec, ctx.player, ctx.stats.atk * 0.2, 4)
		end)
	end

	S.E_Kobold_1 = function(ctx) -- 창 찌르기: 앞으로 8m 꿰뚫어 160%
		local dir = ctx.aim
		api.fx({ t = "beam", a = ctx.root.Position, b = ctx.root.Position + dir * 8, w = 0.4, h = 0.4, color = Color3.fromRGB(170, 160, 150), hold = 0.05, dur = 0.2 })
		for _, rec in api.inCone(ctx.root.Position, dir, 8, 12) do
			api.hit(ctx, rec, 1.6)
		end
	end

	S.E_KoboldShield_1 = function(ctx) -- 방패 밀치기: 앞쪽 4m 120% + 넉백 + 1초 기절
		cone(ctx, 4, 60, 1.2, Color3.fromRGB(150, 175, 220), function(rec)
			api.knockback(rec, ctx.aim, 6, 0.2)
			api.applyStun(rec, 1)
		end)
	end

	S.E_StoneGolem_1 = function(ctx) -- 진압(원작): 적 하나를 6초 꼼짝 못 하게, 피해를 입으면 풀린다
		local rec = api.nearestMonster(ctx.root.Position + ctx.aim * 6, 12)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		api.applyStun(rec, 6)
		local s = rec.status.stun
		if s then
			s.breakOnHit = true
		end
		burst(rec.root.Position, 2.6, Color3.fromRGB(150, 120, 90), 0.5)
	end

	S.E_MegalithSoldier_1 = function(ctx) -- 선돌 내려찍기: 앞쪽 5m 지점 반경 5m 230% + 넉백
		local center = ctx.root.Position + ctx.aim * 5
		circle(ctx, center, 5, 2.3, Color3.fromRGB(110, 106, 100), function(rec)
			api.knockback(rec, rec.root.Position - center, 7, 0.25)
		end)
	end

	S.E_Sandman_1 = function(ctx) -- 모래 뿌리기: 앞쪽 7m 넓게 100% + 3초 둔화 50%
		cone(ctx, 7, 60, 1.0, Color3.fromRGB(214, 184, 128), function(rec)
			api.applySlow(rec, 0.5, 3)
		end)
	end

	S.E_Sandworm_1 = function(ctx) -- 솟구치기: 1초 모래 속(무적) → 반경 5m 200%
		local st = ctx.st
		st.iframesUntil = math.max(st.iframesUntil, os.clock() + 1)
		api.stealth(ctx.player, 1, true)
		burst(ctx.root.Position - Vector3.new(0, 2, 0), 3, Color3.fromRGB(214, 184, 128), 0.6)
		task.delay(1, function()
			local _, _, root = api.getChar(ctx.player)
			if root then
				circle(ctx, root.Position, 5, 2.0, Color3.fromRGB(214, 184, 128), nil)
			end
		end)
	end

	S.E_Deathworm_1 = function(ctx) -- 땅 삼키기: 앞쪽 8m 지점 반경 7m 280% + 2초 속박
		circle(ctx, ctx.root.Position + ctx.aim * 8, 7, 2.8, Color3.fromRGB(190, 160, 110), function(rec)
			api.applyRoot(rec, 2)
		end)
	end

	S.E_Deathworm_2 = function(ctx) -- 모래 토하기: 250% + 3초 둔화 50%
		api.launch(ctx.root.Position + Vector3.new(0, 1.5, 0), ctx.aim, {
			speed = 80, range = 40, radius = 2, size = Vector3.new(2.4, 2.4, 2.4),
			color = Color3.fromRGB(196, 164, 112),
			onHit = function(rec)
				api.hit(ctx, rec, 2.5)
				api.applySlow(rec, 0.5, 3)
			end,
		})
	end

	S.E_Deathworm_3 = function(ctx) -- 몸통 내려찍기: 앞쪽 9m 넓게 300% + 큰 넉백
		cone(ctx, 9, 70, 3.0, Color3.fromRGB(150, 120, 90), function(rec)
			api.knockback(rec, ctx.aim, 12, 0.3)
		end)
	end

	---------------------------------------------------------------- 3층 순례자의 길
	-- 적 하나를 내 앞으로 끌어온다(혀 낚아채기·매혹)
	local function pull(ctx, range: number, color: Color3)
		local rec = api.nearestMonster(ctx.root.Position + ctx.aim * (range * 0.4), range)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return nil
		end
		local to = ctx.root.Position - rec.root.Position
		local d = Vector3.new(to.X, 0, to.Z).Magnitude - rec.def.radius - 3
		api.fx({ t = "beam", a = ctx.root.Position + Vector3.new(0, 1, 0), b = rec.root.Position, w = 0.3, h = 0.3, color = color, hold = 0.1, dur = 0.3 })
		if d > 0.5 then
			api.knockback(rec, api.flat(to), d, 0.25)
		end
		return rec
	end

	S.E_Lizardman_1 = function(ctx) -- 꼬리 후려치기: 주변 5m 140% + 넉백
		circle(ctx, ctx.root.Position, 5, 1.4, Color3.fromRGB(110, 160, 90), function(rec)
			api.knockback(rec, rec.root.Position - ctx.root.Position, 6, 0.25)
		end)
	end

	S.E_LizardScout_1 = function(ctx) -- 체온색적(원작): 10초 동안 45m 안 몬스터·숨은 적이 보인다(쓴 사람 화면에만)
		api.toPlayer(ctx.player, { t = "thermal", dur = 10, r = 45 })
		burst(ctx.root.Position, 3, Color3.fromRGB(255, 120, 60), 0.5)
		api.notify(ctx.player, "체온색적")
	end

	S.E_Frogman_1 = function(ctx) -- 혀 낚아채기: 14m 안 적 하나를 끌어와 130%
		local rec = pull(ctx, 14, Color3.fromRGB(220, 110, 130))
		if not rec then
			return false
		end
		task.delay(0.25, function()
			if not rec.dead then
				api.hit(ctx, rec, 1.3)
			end
		end)
	end

	S.E_FrogShaman_1 = function(ctx) -- 독 늪: 앞쪽 8m 4초, 0.5초마다 30% + 둔화 40%
		local center = ctx.root.Position + ctx.aim * 8
		api.fx({ t = "zone", pos = center - Vector3.new(0, 2.5, 0), r = 5, color = Color3.fromRGB(120, 160, 70), hold = 4, dur = 0.3 })
		task.spawn(function()
			for _ = 1, 8 do
				for _, rec in api.inRadius(center, 5) do
					api.hit(ctx, rec, 0.3, { keepStealth = true })
					api.applySlow(rec, 0.6, 0.7)
				end
				task.wait(0.5)
			end
		end)
	end

	S.E_Wormstone_1 = function(ctx) -- 땅속 박치기: 9m 돌진 160% + 2초 저체온증
		local dir = api.flat(ctx.root.CFrame.LookVector)
		local hitSet = {}
		api.fx({ t = "slash", pos = ctx.root.Position, dir = dir, big = true, color = Color3.fromRGB(200, 225, 240), range = 9 })
		api.dash(ctx, dir, 9, 0.28, function(pos)
			for _, rec in api.inRadius(pos, 3.5) do
				if not hitSet[rec] then
					hitSet[rec] = true
					api.hit(ctx, rec, 1.6, { element = "frost" })
					api.applySlow(rec, 0.6, 2)
				end
			end
		end)
	end

	S.E_IronFalcon_1 = function(ctx) -- 철갑깃털: 깃털 5개 부채꼴 각 70%
		local base = ctx.aim
		for i = -2, 2 do
			local a = math.rad(i * 9)
			local d = Vector3.new(base.X * math.cos(a) - base.Z * math.sin(a), base.Y, base.X * math.sin(a) + base.Z * math.cos(a))
			api.launch(ctx.root.Position + Vector3.new(0, 1.2, 0), d.Unit, {
				speed = 110, range = 30, radius = 0.8, size = Vector3.new(0.2, 0.5, 1.6), shape = Enum.PartType.Block,
				color = Color3.fromRGB(150, 175, 160),
				onHit = function(rec)
					api.hit(ctx, rec, 0.7)
				end,
			})
		end
	end

	S.E_SteelGuard_1 = function(ctx) -- 방패 돌진: 8m 150% + 넉백
		charge(ctx, 8, 0.25, 1.5, 7, Color3.fromRGB(150, 175, 220))
	end

	S.E_Iantro_1 = function(ctx) -- 균형추(원작): 8초 넉백 면역 + 받는 피해 −20%
		api.knockImmune(ctx.player, 8)
		api.addDr(ctx.player, "balance", 0.2, 8)
		burst(ctx.root.Position - Vector3.new(0, 2, 0), 3.5, Color3.fromRGB(190, 180, 170), 0.6)
		api.notify(ctx.player, "균형추")
	end

	S.E_OrcWarrior_1 = function(ctx) -- 도끼 내려찍기: 앞쪽 5m 180% + 1초 기절
		cone(ctx, 5, 45, 1.8, Color3.fromRGB(200, 80, 60), function(rec)
			api.applyStun(rec, 1)
		end)
	end

	S.E_OrcArcher_1 = function(ctx) -- 관통 사격: 꿰뚫는 화살 170%
		api.launch(ctx.root.Position + Vector3.new(0, 1.2, 0), ctx.aim, {
			speed = 130, range = 45, radius = 1, pierce = true,
			size = Vector3.new(0.25, 0.25, 2.4), shape = Enum.PartType.Block, color = Color3.fromRGB(150, 110, 70),
			onHit = function(rec)
				api.hit(ctx, rec, 1.7)
			end,
		})
	end

	S.E_OrcShaman_1 = function(ctx) -- 열광(원작): 가까운 아군(없으면 나) 물리 내성 10초 ×3
		local target = ctx.player
		local best = 16
		for _, p in api.playersNear(ctx.root.Position, 16) do
			if p ~= ctx.player then
				local _, _, r = api.getChar(p)
				if r and (r.Position - ctx.root.Position).Magnitude < best then
					target, best = p, (r.Position - ctx.root.Position).Magnitude
				end
			end
		end
		local st = api.state(target)
		st.frenzyUntil = os.clock() + 10
		local _, _, troot = api.getChar(target)
		if troot then
			burst(troot.Position, 3, Color3.fromRGB(230, 80, 70), 0.6)
		end
		api.notify(target, "열광")
	end

	S.E_OrcGreatWarrior_1 = function(ctx) -- 회전 베기: 주변 6m 두 바퀴 각 110%
		for k = 0, 1 do
			task.delay(k * 0.3, function()
				local _, _, root = api.getChar(ctx.player)
				if root then
					circle(ctx, root.Position, 6, 1.1, Color3.fromRGB(200, 80, 60), nil)
				end
			end)
		end
	end

	S.E_OrcGreatWarrior_2 = function(ctx) -- 대지 가르기: 앞으로 10m 230% + 1초 기절
		local dir = ctx.aim
		local a = ctx.root.Position - Vector3.new(0, 2.5, 0)
		api.fx({ t = "beam", a = a, b = a + api.flat(dir) * 10, w = 2.4, h = 0.6, color = Color3.fromRGB(150, 110, 70), hold = 0.3, dur = 0.4 })
		for _, rec in api.inCone(ctx.root.Position, dir, 10, 14) do
			api.hit(ctx, rec, 2.3)
			api.applyStun(rec, 1)
		end
	end

	S.E_HalfTroll_1 = function(ctx) -- 트롤 후려치기: 앞쪽 6m 넓게 210% + 큰 넉백
		cone(ctx, 6, 65, 2.1, Color3.fromRGB(110, 130, 100), function(rec)
			api.knockback(rec, ctx.aim, 10, 0.3)
		end)
	end

	S.E_Carnivaro_1 = function(ctx) -- 사냥개 부르기: 사냥개 둘 15초
		local side = Vector3.new(-ctx.aim.Z, 0, ctx.aim.X)
		local tint = Color3.fromRGB(70, 62, 66)
		spawnGhoul(ctx, ctx.root.Position + ctx.aim * 3 + side * 2.5, 15, tint)
		spawnGhoul(ctx, ctx.root.Position + ctx.aim * 3 - side * 2.5, 15, tint)
	end

	S.E_Carnivaro_2 = function(ctx) -- 투명 지뢰: 20초, 다가온 적 반경 4m 200%
		local pos = ctx.root.Position - Vector3.new(0, 2.5, 0)
		local mine = Instance.new("Part")
		mine.Name = "EssenceMine"
		mine.Shape = Enum.PartType.Cylinder
		mine.Size = Vector3.new(0.2, 2.2, 2.2)
		mine.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
		mine.Color = Color3.fromRGB(170, 100, 230)
		mine.Material = Enum.Material.Neon
		mine.Transparency = 0.85 -- 거의 안 보인다
		mine.Anchored = true
		mine.CanCollide = false
		mine.CanQuery = false
		mine.CanTouch = false
		mine.Parent = Workspace:FindFirstChild("CombatFX") or Workspace
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < 20 and mine.Parent do
				if #api.inRadius(pos, 3) > 0 then
					circle(ctx, pos + Vector3.new(0, 2, 0), 4, 2.0, Color3.fromRGB(170, 100, 230), nil)
					break
				end
				task.wait(0.15)
			end
			mine:Destroy()
		end)
	end

	S.E_Dryad_1 = function(ctx) -- 매혹: 14m 안 적 하나 끌어와 2초 기절
		local rec = pull(ctx, 14, Color3.fromRGB(240, 150, 200))
		if not rec then
			return false
		end
		task.delay(0.25, function()
			if not rec.dead then
				api.applyStun(rec, 2)
				burst(rec.root.Position, 2.4, Color3.fromRGB(240, 150, 200), 0.5)
			end
		end)
	end

	---------------------------------------------------------------- 오크 히어로 (원작 액티브 이름, 효과 수치는 설계)
	S.E_OrcHero_1 = function(ctx) -- 열광의 함성: 나와 15m 아군 8초 공격력 +20%, 주변 8m 적 2초 공포
		local pos = ctx.root.Position
		for _, p in api.playersNear(pos, 15) do
			api.buffAtk(p, 0.2, 8)
		end
		api.fx({ t = "disc", pos = pos, r = 15, color = Color3.fromRGB(230, 80, 70), dur = 0.6 })
		for _, rec in api.inRadius(pos, 8) do
			api.applyFear(rec, 2, pos)
		end
	end

	S.E_OrcHero_2 = function(ctx) -- 투쟁의 깃발: 12초 반경 10m 아군 받는 피해 −20%
		local pos = ctx.root.Position + ctx.aim * 2
		local folder = Workspace:FindFirstChild("CombatFX") or Workspace
		local flag = Instance.new("Model")
		flag.Name = "BattleFlag"
		local pole = Instance.new("Part")
		pole.Size = Vector3.new(0.4, 9, 0.4)
		pole.CFrame = CFrame.new(pos + Vector3.new(0, 1.5, 0))
		pole.Color = Color3.fromRGB(90, 70, 50)
		pole.Material = Enum.Material.Wood
		local cloth = Instance.new("Part")
		cloth.Size = Vector3.new(0.15, 2.6, 3.6)
		cloth.CFrame = CFrame.new(pos + Vector3.new(0, 4.6, 1.9))
		cloth.Color = Color3.fromRGB(70, 110, 200)
		cloth.Material = Enum.Material.Fabric
		for _, p in { pole, cloth } do
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Parent = flag
		end
		flag.Parent = folder
		api.fx({ t = "disc", pos = pos, r = 10, color = Color3.fromRGB(90, 150, 255), dur = 0.6 })
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < 12 and flag.Parent do
				for _, p in api.playersNear(pos, 10) do
					api.addDr(p, "flag", 0.2, 0.7)
				end
				task.wait(0.5)
			end
			flag:Destroy()
		end)
	end

	S.E_OrcHero_3 = function(ctx) -- 거대화(원작): 12초 몸 1.3배, 공격력 +25%, 받는 피해 −15%, 넉백 면역
		local char = ctx.char
		local st = ctx.st
		if st.giantToken then
			return false
		end
		local token = {}
		st.giantToken = token
		local ok, before = pcall(function()
			return char:GetScale()
		end)
		before = if ok then before else 1
		pcall(function()
			char:ScaleTo(before * 1.3)
		end)
		api.buffAtk(ctx.player, 0.25, 12)
		api.addDr(ctx.player, "giant", 0.15, 12)
		api.knockImmune(ctx.player, 12)
		burst(ctx.root.Position, 4, Color3.fromRGB(110, 220, 90), 0.6)
		task.delay(12, function()
			if st.giantToken == token then
				st.giantToken = nil
			end
			if char.Parent then
				pcall(function()
					char:ScaleTo(before)
				end)
			end
		end)
	end

	---------------------------------------------------------------- 4층 천공의 탑 · 히든 필드 (트롤 액티브 이름·효과 원작, 수치와 나머지는 설계)
	S.E_BlueGiant_1 = function(ctx) -- 철퇴 내려찍기: 앞쪽 6m 지점 반경 5m 240% + 1.5초 기절
		circle(ctx, ctx.root.Position + ctx.aim * 6, 5, 2.4, Color3.fromRGB(90, 150, 255), function(rec)
			api.applyStun(rec, 1.5)
		end)
	end

	S.E_BlueGiant_2 = function(ctx) -- 거신의 발구르기: 주변 7m 150% + 2초 둔화 50%
		circle(ctx, ctx.root.Position, 7, 1.5, Color3.fromRGB(150, 175, 220), function(rec)
			api.applySlow(rec, 0.5, 2)
		end)
	end

	S.E_Troll_1 = function(ctx) -- 광분(원작): 8초 통증이 사라진다 — 넉백 면역, 공격력 +25%, 이동 속도 +15%
		api.knockImmune(ctx.player, 8)
		api.buffAtk(ctx.player, 0.25, 8)
		api.speedBuff(ctx.player, 0.15, 8)
		burst(ctx.root.Position, 3.5, Color3.fromRGB(110, 220, 90), 0.6)
		api.notify(ctx.player, "광분")
	end

	S.E_Troll_2 = function(ctx) -- 초재생(원작: 목숨이 위험할 때): 체력 40% 이하일 때만 즉시 30% + 5초 동안 15%
		local _, hum = api.getChar(ctx.player)
		if not hum or hum.Health > hum.MaxHealth * 0.4 then
			api.notify(ctx.player, "아직 쓸 수 없다")
			return false
		end
		api.heal(ctx.player, hum.MaxHealth * 0.3)
		api.healOverTime(ctx, hum.MaxHealth * 0.15 / 5, 5)
		burst(ctx.root.Position, 3, Color3.fromRGB(226, 214, 186), 0.7)
	end

	S.E_Baikundus_1 = function(ctx) -- 핼버드 휩쓸기: 앞쪽 8m 넓게 190% + 넉백
		cone(ctx, 8, 70, 1.9, Color3.fromRGB(170, 120, 70), function(rec)
			api.knockback(rec, ctx.aim, 8, 0.25)
		end)
	end

	S.E_Baikundus_2 = function(ctx) -- 메에엑: 주변 8m 적 2초 공포 + 6초 이동 속도 +15%
		local pos = ctx.root.Position
		burst(pos, 8, Color3.fromRGB(190, 180, 170), 0.5)
		for _, rec in api.inRadius(pos, 8) do
			api.applyFear(rec, 2, pos)
		end
		api.speedBuff(ctx.player, 0.15, 6)
	end

	S.E_Baphomet_1 = function(ctx) -- 무리 부르기: 산양 그림자 하나 15초
		spawnGhoul(ctx, ctx.root.Position + ctx.aim * 3, 15, Color3.fromRGB(46, 38, 52))
	end

	S.E_Baphomet_2 = function(ctx) -- 불붙은 눈: 불덩이 260% + 4초 화상
		api.launch(ctx.root.Position + Vector3.new(0, 1.5, 0), ctx.aim, {
			speed = 80, range = 38, radius = 1.4, size = Vector3.new(1.4, 1.4, 1.4),
			color = Color3.fromRGB(255, 120, 40),
			onHit = function(rec)
				api.hit(ctx, rec, 2.6, { element = "fire" })
				if not rec.dead then
					api.applyBurn(rec, ctx.player, ctx.stats.atk * 0.2, 4)
				end
			end,
		})
	end

	S.E_Argos_1 = function(ctx) -- 꿰뚫는 시선: 적을 꿰뚫는 붉은 광선 230%
		local from = ctx.root.Position + Vector3.new(0, 1.5, 0)
		api.fx({ t = "beam", a = from, b = from + ctx.aim * 32, w = 0.5, h = 0.5, color = Color3.fromRGB(255, 70, 60), hold = 0.15, dur = 0.35 })
		for _, rec in api.inCone(ctx.root.Position, ctx.aim, 32, 6) do
			api.hit(ctx, rec, 2.3)
		end
	end

	S.E_Argos_2 = function(ctx) -- 천 개의 눈: 12초 동안 50m 안 몬스터·숨은 적이 보인다(쓴 사람 화면에만)
		api.toPlayer(ctx.player, { t = "thermal", dur = 12, r = 50 })
		burst(ctx.root.Position, 3, Color3.fromRGB(170, 100, 230), 0.5)
		api.notify(ctx.player, "천 개의 눈")
	end

	S.E_Minotaur_1 = function(ctx) -- 황소 돌진: 12m 200% + 큰 넉백
		charge(ctx, 12, 0.3, 2.0, 11, Color3.fromRGB(230, 80, 70))
	end

	S.E_Minotaur_2 = function(ctx) -- 양날 도끼: 주변 6m 두 번 각 120%
		circle(ctx, ctx.root.Position, 6, 1.2, Color3.fromRGB(170, 120, 70), nil)
		task.delay(0.35, function()
			local _, _, root = api.getChar(ctx.player)
			if root then
				circle(ctx, root.Position, 6, 1.2, Color3.fromRGB(170, 120, 70), nil)
			end
		end)
	end

	S.E_Minotaur_3 = function(ctx) -- 미궁의 포효: 주변 10m 적 2.5초 공포 + 8초 공격력 +15%
		local pos = ctx.root.Position
		api.fx({ t = "disc", pos = pos, r = 10, color = Color3.fromRGB(70, 66, 80), dur = 0.6 })
		for _, rec in api.inRadius(pos, 10) do
			api.applyFear(rec, 2.5, pos)
		end
		api.buffAtk(ctx.player, 0.15, 8)
	end

	S.E_Gardener_1 = function(ctx) -- 덩굴 속박: 앞쪽 10m 지점 반경 6m 120% + 2.5초 속박
		circle(ctx, ctx.root.Position + ctx.aim * 10, 6, 1.2, Color3.fromRGB(110, 220, 90), function(rec)
			api.applyRoot(rec, 2.5)
		end)
	end

	S.E_Gardener_2 = function(ctx) -- 꽃가루비: 나와 주변 12m 아군 6초 동안 최대 체력 20% 회복
		local pos = ctx.root.Position
		api.fx({ t = "disc", pos = pos, r = 12, color = Color3.fromRGB(240, 150, 200), dur = 0.8 })
		local targets = api.playersNear(pos, 12)
		task.spawn(function()
			for _ = 1, 12 do
				for _, p in targets do
					local _, hum = api.getChar(p)
					if hum and hum.Health > 0 then
						api.heal(p, hum.MaxHealth * 0.2 / 12)
					end
				end
				task.wait(0.5)
			end
		end)
	end

	---------------------------------------------------------------- 5층 대마경 · 불의 거울 (이프리트 [불타는 가죽], 베르타스 [증오의 군단]·[파멸광선] 이름·종류 원작, 수치와 나머지는 설계)
	S.E_Ifrit_1 = function(ctx) -- 불타는 가죽: 10초 동안 주변 4m 적에게 0.5초마다 35% 화염 피해
		local _, _, root = api.getChar(ctx.player)
		if not root then
			return false
		end
		local fire = Instance.new("Fire")
		fire.Size = 8
		fire.Heat = 10
		fire.Color = Color3.fromRGB(255, 110, 40)
		fire.SecondaryColor = Color3.fromRGB(255, 200, 90)
		fire.Parent = root
		burst(root.Position, 4, Color3.fromRGB(255, 110, 40), 0.5)
		task.spawn(function()
			for _ = 1, 20 do
				local _, hum, r = api.getChar(ctx.player)
				if not r or not hum or hum.Health <= 0 then
					break
				end
				for _, rec in api.inRadius(r.Position, 4) do
					api.hit(ctx, rec, 0.35, { element = "fire" })
				end
				task.wait(0.5)
			end
			fire:Destroy()
		end)
	end

	S.E_Bertas_1 = function(ctx) -- 증오의 군단: 증오의 그림자 셋(15초)
		local side = Vector3.new(-ctx.aim.Z, 0, ctx.aim.X)
		local tint = Color3.fromRGB(60, 24, 24)
		spawnGhoul(ctx, ctx.root.Position + ctx.aim * 3, 15, tint)
		spawnGhoul(ctx, ctx.root.Position + ctx.aim * 2 + side * 3, 15, tint)
		spawnGhoul(ctx, ctx.root.Position + ctx.aim * 2 - side * 3, 15, tint)
	end

	S.E_Bertas_2 = function(ctx) -- 파멸광선: 앞으로 35m 꿰뚫는 광선 280% 화염
		local from = ctx.root.Position + Vector3.new(0, 1.5, 0)
		api.fx({ t = "beam", a = from, b = from + ctx.aim * 35, w = 0.9, h = 0.9, color = Color3.fromRGB(255, 80, 40), hold = 0.2, dur = 0.4 })
		for _, rec in api.inCone(ctx.root.Position, ctx.aim, 35, 6) do
			api.hit(ctx, rec, 2.8, { element = "fire" })
		end
	end

	S.E_HellFlame_1 = function(ctx) -- 지옥불덩이: 240% + 4초 화상
		api.launch(ctx.root.Position + Vector3.new(0, 1.5, 0), ctx.aim, {
			speed = 85, range = 38, radius = 1.4, size = Vector3.new(1.4, 1.4, 1.4),
			color = Color3.fromRGB(255, 120, 40),
			onHit = function(rec)
				api.hit(ctx, rec, 2.4, { element = "fire" })
				if not rec.dead then
					api.applyBurn(rec, ctx.player, ctx.stats.atk * 0.2, 4)
				end
			end,
		})
	end

	S.E_HellFlame_2 = function(ctx) -- 불꽃 기둥: 앞쪽 12m 지점 반경 5m 200% 화염
		local center = ctx.root.Position + ctx.aim * 12
		burst(center - Vector3.new(0, 2, 0), 5, Color3.fromRGB(255, 150, 60), 0.5)
		for _, rec in api.inRadius(center, 5) do
			api.hit(ctx, rec, 2.0, { element = "fire" })
		end
	end

	S.E_BloodWraith_1 = function(ctx) -- 피 빨기: 가까운 적에게 날아들어 180% + 최대 체력 8% 회복
		return leap(ctx, 14, 1.8, Color3.fromRGB(200, 40, 50), function()
			local _, hum = api.getChar(ctx.player)
			if hum and hum.Health > 0 then
				api.heal(ctx.player, hum.MaxHealth * 0.08)
			end
		end)
	end

	S.E_Darkirion_1 = function(ctx) -- 암흑 일격: 앞쪽 7m 부채꼴 220% + 1초 기절
		cone(ctx, 7, 60, 2.2, Color3.fromRGB(70, 66, 80), function(rec)
			api.applyStun(rec, 1)
		end)
	end

	S.E_Darkirion_2 = function(ctx) -- 흑기사의 맹세: 8초 넉백 면역 + 공격력 +15%
		api.knockImmune(ctx.player, 8)
		api.buffAtk(ctx.player, 0.15, 8)
		burst(ctx.root.Position, 3.5, Color3.fromRGB(70, 66, 80), 0.6)
	end

	S.E_Redwood_1 = function(ctx) -- 줄기 채찍: 앞쪽 10m 좁게 200% + 1.5초 속박
		cone(ctx, 10, 20, 2.0, Color3.fromRGB(150, 60, 40), function(rec)
			api.applyRoot(rec, 1.5)
		end)
	end

	---------------------------------------------------------------- 6층 대해 (세이렌 여왕 [바다의 노래]·[소용돌이]·[충성의 증거] 이름·효과 원작, 수치와 나머지는 설계)
	S.E_SirenQueen_1 = function(ctx) -- 바다의 노래: 8초 동안 주변 10m 적이 들을수록 느려진다
		local stacks = {}
		api.fx({ t = "disc", pos = ctx.root.Position, r = 10, color = Color3.fromRGB(90, 150, 255), dur = 0.8 })
		task.spawn(function()
			for _ = 1, 8 do
				local _, hum, r = api.getChar(ctx.player)
				if not r or not hum or hum.Health <= 0 then
					break
				end
				for _, rec in api.inRadius(r.Position, 10) do
					stacks[rec] = (stacks[rec] or 0) + 1
					api.applySlow(rec, math.max(0.45, 1 - 0.08 * stacks[rec]), 1.3)
				end
				task.wait(1)
			end
		end)
	end

	S.E_SirenQueen_2 = function(ctx) -- 소용돌이: 220% + 맞힌 적 하나당 영혼력 4%
		api.launch(ctx.root.Position + Vector3.new(0, 1.2, 0), ctx.aim, {
			speed = 70, range = 30, radius = 2.2, pierce = true, size = Vector3.new(2.4, 2.4, 2.4),
			color = Color3.fromRGB(80, 210, 200),
			onHit = function(rec)
				api.hit(ctx, rec, 2.2, { element = "water" })
				local st = api.state(ctx.player)
				if st and st.stats then
					st.soul = math.min(st.stats.soulMax, st.soul + st.stats.soulMax * 0.04)
				end
			end,
		})
	end

	S.E_SirenQueen_3 = function(ctx) -- 충성의 증거: 세이렌을 불러낸다(20초)
		spawnGhoul(ctx, ctx.root.Position + ctx.aim * 3, 20, Color3.fromRGB(120, 200, 210))
	end

	S.E_Siren_1 = function(ctx) -- 유혹의 노래: 주변 9m 적 2초 기절
		local pos = ctx.root.Position
		api.fx({ t = "disc", pos = pos, r = 9, color = Color3.fromRGB(150, 230, 255), dur = 0.6 })
		for _, rec in api.inRadius(pos, 9) do
			api.applyStun(rec, 2)
		end
	end

	S.E_GuanoSerpent_1 = function(ctx) -- 휘감기: 앞쪽 8m 250% + 2초 속박
		cone(ctx, 8, 40, 2.5, Color3.fromRGB(70, 140, 110), function(rec)
			api.applyRoot(rec, 2)
		end)
	end

	S.E_GuanoSerpent_2 = function(ctx) -- 해일 내려찍기: 주변 9m 220% + 큰 넉백
		local pos = ctx.root.Position
		circle(ctx, pos, 9, 2.2, Color3.fromRGB(90, 160, 220), function(rec)
			api.knockback(rec, api.flat(rec.root.Position - pos), 12, 0.3)
		end)
	end

	S.E_Elfrot_1 = function(ctx) -- 거신의 주먹: 앞쪽 6m 지점 반경 6m 300% + 1.5초 기절
		circle(ctx, ctx.root.Position + ctx.aim * 6, 6, 3.0, Color3.fromRGB(80, 140, 100), function(rec)
			api.applyStun(rec, 1.5)
		end)
	end

	S.E_Elfrot_2 = function(ctx) -- 해저 진군: 10초 이동 속도 +20% + 넉백 면역
		api.speedBuff(ctx.player, 0.2, 10)
		api.knockImmune(ctx.player, 10)
		burst(ctx.root.Position, 3.5, Color3.fromRGB(80, 140, 100), 0.6)
	end

	---------------------------------------------------------------- 6층 히든 필드 아틀란테 (설계)
	S.E_SeaGodStone_1 = function(ctx) -- 해신의 일격: 0.8초 모았다가 45m 물 포탄 380% + 큰 넉백
		burst(ctx.root.Position, 2.5, Color3.fromRGB(120, 220, 255), 0.8)
		api.speedBuff(ctx.player, -0.6, 0.8)
		task.delay(0.8, function()
			local _, hum, root = api.getChar(ctx.player)
			if not root or not hum or hum.Health <= 0 then
				return
			end
			local dir = api.flat(root.CFrame.LookVector)
			api.launch(root.Position + Vector3.new(0, 1.5, 0), dir, {
				speed = 70, range = 45, radius = 2.4, size = Vector3.new(2.6, 2.6, 2.6),
				color = Color3.fromRGB(120, 220, 255),
				onHit = function(rec)
					api.hit(ctx, rec, 3.8, { element = "water" })
					if not rec.dead then
						api.knockback(rec, dir, 14, 0.35)
					end
				end,
			})
		end)
	end

	S.E_SeaGodStone_2 = function(ctx) -- 부동: 6초 받는 피해 −35%, 넉백 면역, 이동 속도 −50%
		api.addDr(ctx.player, "SeaGodStone", 0.35, 6)
		api.knockImmune(ctx.player, 6)
		api.speedBuff(ctx.player, -0.5, 6)
		burst(ctx.root.Position, 3.5, Color3.fromRGB(110, 140, 160), 0.6)
	end

	S.E_Rabitor_1 = function(ctx) -- 급류 돌진: 14m 돌진, 지나간 적 230% + 0.8초 기절
		local dir = api.flat(ctx.root.CFrame.LookVector)
		local hitSet = {}
		api.fx({ t = "slash", pos = ctx.root.Position, dir = dir, big = true, color = Color3.fromRGB(80, 210, 200), range = 14 })
		api.dash(ctx, dir, 14, 0.3, function(pos)
			for _, rec in api.inRadius(pos, 3.5) do
				if not hitSet[rec] then
					hitSet[rec] = true
					api.hit(ctx, rec, 2.3)
					if not rec.dead then
						api.applyStun(rec, 0.8)
					end
				end
			end
		end)
	end

	S.E_Rabitor_2 = function(ctx) -- 피 냄새: 10초 이동 속도 +20%, 공격력 +12%
		api.speedBuff(ctx.player, 0.2, 10)
		api.buffAtk(ctx.player, 0.12, 10)
		burst(ctx.root.Position, 3, Color3.fromRGB(200, 60, 60), 0.5)
	end

	S.E_MermalPriest_1 = function(ctx) -- 수호병 부르기: 해저 수호병 하나(20초)
		spawnGhoul(ctx, ctx.root.Position + ctx.aim * 3, 20, Color3.fromRGB(60, 100, 120))
	end

	S.E_MermalPriest_2 = function(ctx) -- 삼지창 물살: 세 갈래 각 180% 물
		for _, deg in { -14, 0, 14 } do
			local dir = (CFrame.Angles(0, math.rad(deg), 0) * ctx.aim).Unit
			api.launch(ctx.root.Position + Vector3.new(0, 1.3, 0), dir, {
				speed = 80, range = 32, radius = 1.6, size = Vector3.new(1.6, 1.6, 1.6),
				color = Color3.fromRGB(90, 200, 255),
				onHit = function(rec)
					api.hit(ctx, rec, 1.8, { element = "water" })
				end,
			})
		end
	end

	S.E_MermalPriest_3 = function(ctx) -- 심해의 축복: 나와 주변 12m 아군 8초 받는 피해 −20%
		local pos = ctx.root.Position
		api.fx({ t = "disc", pos = pos, r = 12, color = Color3.fromRGB(200, 240, 255), dur = 0.8 })
		for _, p in api.playersNear(pos, 12) do
			api.addDr(p, "MermalBless", 0.2, 8)
		end
	end

	---------------------------------------------------------------- 7층 암흑대륙·아이스록 (설계, 벨라리오스·바이테리온 이름은 원작)
	local function shoot(ctx, mult: number, color: Color3, opts, onHit: ((any) -> ())?)
		opts = opts or {}
		api.launch(ctx.root.Position + Vector3.new(0, 1.3, 0), opts.dir or ctx.aim, {
			owner = ctx.player, speed = opts.speed or 85, range = opts.range or 36, radius = opts.radius or 1.4, pierce = opts.pierce,
			size = Vector3.new(1.4, 1.4, 1.4) * (opts.scale or 1), color = color,
			onHit = function(rec)
				api.hit(ctx, rec, mult, { element = opts.element })
				if onHit and not rec.dead then
					onHit(rec)
				end
			end,
		})
	end

	S.E_MalderElephant_1 = function(ctx) -- 코끼리 돌진: 16m 220% + 큰 넉백
		charge(ctx, 16, 0.4, 2.2, 12, Color3.fromRGB(150, 146, 150))
	end
	S.E_MalderElephant_2 = function(ctx) -- 짓밟기: 주변 8m 200% + 1초 기절
		circle(ctx, ctx.root.Position, 8, 2.0, Color3.fromRGB(170, 120, 70), function(rec)
			api.applyStun(rec, 1)
		end)
	end
	S.E_MermaidQueen_1 = function(ctx) -- 해골 부르기: 티쓰 스켈레톤(18초)
		spawnGhoul(ctx, ctx.root.Position + ctx.aim * 3, 18, Color3.fromRGB(214, 206, 190))
	end
	S.E_MermaidQueen_2 = function(ctx) -- 검은 물살: 꿰뚫는 230% 어둠
		shoot(ctx, 2.3, Color3.fromRGB(40, 60, 70), { pierce = true, element = "dark", scale = 1.6, speed = 75 })
	end
	S.E_IronWing_1 = function(ctx) -- 연속 사격: 세 발 각 120%
		for k = 0, 2 do
			task.delay(k * 0.15, function()
				local _, _, root = api.getChar(ctx.player)
				if root then
					api.launch(root.Position + Vector3.new(0, 1.3, 0), ctx.aim, {
						owner = ctx.player, speed = 110, range = 40, radius = 1, size = Vector3.new(0.4, 0.4, 1.6), shape = Enum.PartType.Block,
						color = Color3.fromRGB(255, 170, 80),
						onHit = function(rec)
							api.hit(ctx, rec, 1.2)
						end,
					})
				end
			end)
		end
	end
	S.E_IronWing_2 = function(ctx) -- 급강하: 18m 안 적에게 220%
		return leap(ctx, 18, 2.2, Color3.fromRGB(160, 160, 170))
	end
	S.E_Doppelr_1 = function(ctx) -- 흉내: 6초 은신
		api.stealth(ctx.player, 6, true)
		burst(ctx.root.Position, 3, Color3.fromRGB(150, 160, 176), 0.5)
	end
	S.E_Doppelr_2 = function(ctx) -- 겹친 그림자: 나를 닮은 그림자(15초)
		spawnGhoul(ctx, ctx.root.Position + ctx.aim * 3, 15, Color3.fromRGB(150, 160, 176))
	end
	S.E_Mainum_1 = function(ctx) -- 내려찍기: 앞쪽 6m 지점 반경 6m 240% + 넉백
		local c = ctx.root.Position + ctx.aim * 6
		circle(ctx, c, 6, 2.4, Color3.fromRGB(120, 124, 128), function(rec)
			api.knockback(rec, api.flat(rec.root.Position - c), 8, 0.25)
		end)
	end
	S.E_Mainum_2 = function(ctx) -- 분노: 8초 공격력 +18%
		api.buffAtk(ctx.player, 0.18, 8)
		burst(ctx.root.Position, 3, Color3.fromRGB(230, 80, 70), 0.5)
	end
	S.E_Zambet_1 = function(ctx) -- 산성 침 뱉기: 200% + 5초 중독
		shoot(ctx, 2.0, Color3.fromRGB(150, 220, 80), { element = "poison" }, function(rec)
			api.applyPoison(rec, ctx.player, ctx.stats.atk * 0.25, 5)
		end)
	end
	S.E_Zambet_2 = function(ctx) -- 독안개: 주변 8m 120% + 5초 중독
		circle(ctx, ctx.root.Position, 8, 1.2, Color3.fromRGB(120, 180, 60), function(rec)
			api.applyPoison(rec, ctx.player, ctx.stats.atk * 0.25, 5)
		end)
	end
	S.E_FrostfireTurtle_1 = function(ctx) -- 등딱지 숨기: 5초 받는 피해 −50%, 이동 −70%
		api.addDr(ctx.player, "TurtleShell", 0.5, 5)
		api.speedBuff(ctx.player, -0.7, 5)
		burst(ctx.root.Position, 3.5, Color3.fromRGB(80, 110, 130), 0.6)
	end
	S.E_FrostfireTurtle_2 = function(ctx) -- 서리불꽃: 주변 7m 180% 냉기 + 3초 둔화 40%
		local c = ctx.root.Position
		burst(c - Vector3.new(0, 2, 0), 7, Color3.fromRGB(150, 210, 255), 0.5)
		for _, rec in api.inRadius(c, 7) do
			api.hit(ctx, rec, 1.8, { element = "frost" })
			if not rec.dead then
				api.applySlow(rec, 0.6, 3)
			end
		end
	end
	S.E_FrozenWebter_1 = function(ctx) -- 거미줄 쏘기: 150% + 3초 속박
		shoot(ctx, 1.5, Color3.fromRGB(230, 240, 255), { element = "frost" }, function(rec)
			api.applyRoot(rec, 3)
		end)
	end
	S.E_FrozenWebter_2 = function(ctx) -- 얼음 그물: 앞쪽 10m 지점 반경 6m 100% + 4초 둔화 50%
		local c = ctx.root.Position + ctx.aim * 10
		burst(c - Vector3.new(0, 2, 0), 6, Color3.fromRGB(220, 236, 250), 0.5)
		for _, rec in api.inRadius(c, 6) do
			api.hit(ctx, rec, 1.0, { element = "frost" })
			if not rec.dead then
				api.applySlow(rec, 0.5, 4)
			end
		end
	end
	S.E_FrostfireGoblin_1 = function(ctx) -- 서리불꽃 던지기: 220% 냉기 + 2초 둔화
		shoot(ctx, 2.2, Color3.fromRGB(110, 180, 255), { element = "frost" }, function(rec)
			api.applySlow(rec, 0.6, 2)
		end)
	end
	S.E_FrostfireGoblin_2 = function(ctx) -- 눈보라 걸음: 6초 이동 +25% + 구르기 쿨 초기화
		api.speedBuff(ctx.player, 0.25, 6)
		api.resetDodge(ctx.player)
		burst(ctx.root.Position, 3, Color3.fromRGB(220, 236, 250), 0.5)
	end
	S.E_BlueFlameBird_1 = function(ctx) -- 청염 강하: 16m 안 적 240% 화염 + 4초 화상
		return leap(ctx, 16, 2.4, Color3.fromRGB(90, 150, 255), function(rec)
			api.applyBurn(rec, ctx.player, ctx.stats.atk * 0.2, 4)
		end)
	end
	S.E_BlueFlameBird_2 = function(ctx) -- 불꽃 날개: 8초 이동 +25%
		api.speedBuff(ctx.player, 0.25, 8)
		burst(ctx.root.Position, 3, Color3.fromRGB(90, 150, 255), 0.5)
	end
	S.E_ArcaneGolem_1 = function(ctx) -- 진압: 가까운 적 하나 3초 기절
		local rec = api.nearestMonster(ctx.root.Position + ctx.aim * 6, 18)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		api.fx({ t = "beam", a = ctx.root.Position + Vector3.new(0, 1, 0), b = rec.root.Position, w = 0.4, h = 0.4, color = Color3.fromRGB(255, 160, 70), hold = 0.15, dur = 0.3 })
		api.applyStun(rec, 3)
	end
	S.E_ArcaneGolem_2 = function(ctx) -- 마력 포격: 300%
		shoot(ctx, 3.0, Color3.fromRGB(120, 220, 255), { scale = 1.4, speed = 90 })
	end
	S.E_ArcaneGolem_3 = function(ctx) -- 지면 강타: 주변 9m 220% + 큰 넉백
		local c = ctx.root.Position
		circle(ctx, c, 9, 2.2, Color3.fromRGB(170, 120, 70), function(rec)
			api.knockback(rec, api.flat(rec.root.Position - c), 12, 0.3)
		end)
	end
	S.E_BrassExecutioner_1 = function(ctx) -- 처형: 앞쪽 6m 300%, 체력 30% 이하 ×1.5
		local dir = ctx.aim
		api.fx({ t = "slash", pos = ctx.root.Position, dir = dir, big = true, color = Color3.fromRGB(240, 210, 90), range = 6 })
		for _, rec in api.inCone(ctx.root.Position, dir, 6, 50) do
			local low = rec.hp / rec.def.hp <= 0.3
			api.hit(ctx, rec, if low then 4.5 else 3.0)
		end
	end
	S.E_BrassExecutioner_2 = function(ctx) -- 잔상: 12m 이동 + 2초 받는 피해 −60%
		api.addDr(ctx.player, "Afterimage", 0.6, 2)
		api.dash(ctx, api.flat(ctx.root.CFrame.LookVector), 12, 0.25, nil)
		burst(ctx.root.Position, 2.5, Color3.fromRGB(176, 140, 70), 0.4)
	end
	S.E_DarkCrystal_1 = function(ctx) -- 결정 파편: 부채꼴 다섯 조각 각 110%
		for _, deg in { -24, -12, 0, 12, 24 } do
			shoot(ctx, 1.1, Color3.fromRGB(170, 90, 255), { dir = (CFrame.Angles(0, math.rad(deg), 0) * ctx.aim).Unit, element = "dark", scale = 0.8, speed = 95, range = 32 })
		end
	end
	S.E_DarkCrystal_2 = function(ctx) -- 암흑 결정: 앞쪽 12m 지점 반경 6m 260% + 1초 기절
		local c = ctx.root.Position + ctx.aim * 12
		burst(c - Vector3.new(0, 2, 0), 6, Color3.fromRGB(70, 40, 110), 0.5)
		for _, rec in api.inRadius(c, 6) do
			api.hit(ctx, rec, 2.6, { element = "dark" })
			if not rec.dead then
				api.applyStun(rec, 1)
			end
		end
	end
	S.E_Karpa_1 = function(ctx) -- 덮치기: 20m 안 적 260% + 5초 출혈
		return leap(ctx, 20, 2.6, Color3.fromRGB(110, 220, 90), function(rec)
			api.applyBleed(rec, ctx.player, ctx.stats.atk * 0.25, 5)
		end)
	end
	S.E_Karpa_2 = function(ctx) -- 광포: 10초 공격 +20%, 이동 +15%
		api.buffAtk(ctx.player, 0.2, 10)
		api.speedBuff(ctx.player, 0.15, 10)
		burst(ctx.root.Position, 3, Color3.fromRGB(230, 80, 70), 0.5)
	end
	S.E_TaintedSnowSpirit_1 = function(ctx) -- 눈보라: 주변 10m 200% 냉기 + 3초 둔화 50%
		local c = ctx.root.Position
		burst(c - Vector3.new(0, 2, 0), 10, Color3.fromRGB(220, 230, 250), 0.6)
		for _, rec in api.inRadius(c, 10) do
			api.hit(ctx, rec, 2.0, { element = "frost" })
			if not rec.dead then
				api.applySlow(rec, 0.5, 3)
			end
		end
	end
	S.E_TaintedSnowSpirit_2 = function(ctx) -- 오염: 260% + 5초 중독
		shoot(ctx, 2.6, Color3.fromRGB(190, 170, 210), { element = "frost" }, function(rec)
			api.applyPoison(rec, ctx.player, ctx.stats.atk * 0.25, 5)
		end)
	end
	S.E_Lich_1 = function(ctx) -- 망령 부르기: 얼어붙은 영혼 둘(20초)
		local side = Vector3.new(-ctx.aim.Z, 0, ctx.aim.X)
		spawnGhoul(ctx, ctx.root.Position + ctx.aim * 2 + side * 3, 20, Color3.fromRGB(170, 210, 240))
		spawnGhoul(ctx, ctx.root.Position + ctx.aim * 2 - side * 3, 20, Color3.fromRGB(170, 210, 240))
	end
	S.E_Lich_2 = function(ctx) -- 서리 화살: 280% 냉기 + 1초 빙결
		shoot(ctx, 2.8, Color3.fromRGB(140, 220, 255), { element = "frost", speed = 100 }, function(rec)
			api.applyFreeze(rec, 1)
		end)
	end
	S.E_UnmeltingCocoon_1 = function(ctx) -- 고치 감싸기: 4초 받는 피해 −70%, 움직이지 못함 + 최대 체력 15% 회복
		api.addDr(ctx.player, "Cocoon", 0.7, 4)
		api.speedBuff(ctx.player, -0.95, 4)
		local _, hum = api.getChar(ctx.player)
		if hum then
			api.heal(ctx.player, hum.MaxHealth * 0.15)
		end
		burst(ctx.root.Position, 3.5, Color3.fromRGB(220, 236, 246), 0.8)
	end
	S.E_UnmeltingCocoon_2 = function(ctx) -- 부화: 프로즌 웹터(18초)
		spawnGhoul(ctx, ctx.root.Position + ctx.aim * 3, 18, Color3.fromRGB(200, 226, 240))
	end
	-- 벨라리오스(원작 정수 액티브)
	S.E_Belarios_1 = function(ctx) -- 탐욕의 비늘(원작): 12초 — 받는 마법 피해가 항마력에 비례해 줄고(최대 50%), 줄인 만큼 물리도 버틴다
		api.greedScale(ctx.player, 12)
		burst(ctx.root.Position, 4, Color3.fromRGB(70, 150, 230), 0.7)
	end
	S.E_Belarios_2 = function(ctx) -- 용의 보주: 6초 주변 10m 다른 사람 소모 12배, 내 소모는 영혼력으로 돌려받음(= 비용 0)
		local pos = ctx.root.Position
		api.fx({ t = "disc", pos = pos, r = 10, color = Color3.fromRGB(90, 150, 255), dur = 0.8 })
		for _, p in api.playersNear(pos, 10) do
			if p ~= ctx.player then
				api.costCurse(p, 12, 6)
				api.notify(p, "용의 보주")
			end
		end
		api.freeCast(ctx.player, 6)
	end
	S.E_Belarios_3 = function(ctx) -- 파쇄(원작): 원거리 지정 대상 주변을 우그러뜨린다, 가까이 쓰면 위력이 크게 오르는 회피·방어 불가 즉발
		local rec = api.nearestMonster(ctx.root.Position + ctx.aim * 10, 30)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		local near = (rec.root.Position - ctx.root.Position).Magnitude <= 6 + rec.def.radius
		burst(rec.root.Position, 3 + rec.def.radius, Color3.fromRGB(240, 210, 90), 0.4)
		api.hit(ctx, rec, if near then 4.8 else 2.4)
	end
	S.E_Belarios_4 = function(ctx) -- 재해(원작): 반경 안에 무작위 필드 효과, 적과 아군 모두
		local pos = ctx.root.Position
		local kinds = { "TYPHOON", "QUAKE", "DROUGHT" }
		local kind = kinds[math.random(#kinds)]
		local col = if kind == "TYPHOON" then Color3.fromRGB(170, 220, 240) elseif kind == "QUAKE" then Color3.fromRGB(170, 120, 70) else Color3.fromRGB(220, 170, 90)
		api.fx({ t = "zone", pos = pos - Vector3.new(0, 2.5, 0), r = 14, color = col, hold = 8, dur = 0.3 })
		for _, p in api.playersNear(pos, 14) do
			api.setCalamity(p, kind, 8)
		end
		local now = os.clock()
		if kind == "DROUGHT" then
			for _, rec in api.inRadius(pos, 14) do
				for _, st in rec.status do
					if type(st) == "table" and st.untilT and st.untilT > now then
						st.untilT = now + (st.untilT - now) * 1.5
					end
				end
				rec.status.mark = { untilT = now + 8, owner = ctx.player }
			end
		elseif kind == "QUAKE" then
			for _, rec in api.inRadius(pos, 14) do
				api.applyRoot(rec, 4)
			end
		else
			task.spawn(function()
				for _ = 1, 8 do
					for _, rec in api.inRadius(pos, 14) do
						if math.random() < 0.5 then
							api.applyStun(rec, 0.5)
						end
					end
					task.wait(1)
				end
			end)
		end
	end
	S.E_Belarios_5 = function(ctx) -- 물결유영(원작 이름): 물결을 타고 미끄러지며 지나간 적 180%, 3초 이동 속도 +30%
		charge(ctx, 18, 0.3, 1.8, 6, Color3.fromRGB(150, 210, 240))
		api.speedBuff(ctx.player, 0.3, 3)
	end
	S.E_Belarios_6 = function(ctx) -- 죽음의 숨결(원작 이름): 앞쪽 14m 숨결 320% 어둠 + 5초 받는 피해 +10%
		api.fx({ t = "slash", pos = ctx.root.Position, dir = ctx.aim, big = true, color = Color3.fromRGB(60, 50, 80), range = 14 })
		for _, rec in api.inCone(ctx.root.Position, ctx.aim, 14, 40) do
			api.hit(ctx, rec, 3.2, { element = "dark" })
			if not rec.dead then
				rec.vuln = { untilT = os.clock() + 5, v = 0.1 }
			end
		end
	end
	-- 바이테리온([물어뜯기] 원작)
	S.E_Byterion_1 = function(ctx) -- 물어뜯기: 앞쪽 6m 320% + 6초 출혈
		cone(ctx, 6, 45, 3.2, Color3.fromRGB(190, 180, 170), function(rec)
			api.applyBleed(rec, ctx.player, ctx.stats.atk * 0.3, 6)
		end)
	end
	S.E_Byterion_2 = function(ctx) -- 야수의 포효: 주변 12m 2.5초 공포
		local pos = ctx.root.Position
		api.fx({ t = "disc", pos = pos, r = 12, color = Color3.fromRGB(230, 80, 70), dur = 0.6 })
		for _, rec in api.inRadius(pos, 12) do
			api.applyFear(rec, 2.5, pos)
		end
	end
	S.E_Byterion_3 = function(ctx) -- 들이받기: 16m 260% + 넉백
		charge(ctx, 16, 0.4, 2.6, 10, Color3.fromRGB(170, 120, 70))
	end

	---------------------------------------------------------------- 8층 균열 (설계, 밀라옐·이블루스·[붉은 숨결] 이름·뼈대는 원작)
	local HOLY = Color3.fromRGB(255, 230, 140)
	local function segHits(a: Vector3, b: Vector3, width: number)
		local out = {}
		local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		local len = ab.Magnitude
		if len < 0.1 then
			return out
		end
		for _, rec in api.inRadius((a + b) / 2, len / 2 + width) do
			local ap = Vector3.new(rec.root.Position.X - a.X, 0, rec.root.Position.Z - a.Z)
			local t = math.clamp(ap:Dot(ab) / (len * len), 0, 1)
			if (ap - ab * t).Magnitude <= width + rec.def.radius then
				table.insert(out, rec)
			end
		end
		return out
	end
	-- 밀라옐(원작 정수 액티브)
	S.E_Milayel_1 = function(ctx) -- [재귀]: 회피 불가 창 투척 → 손으로 돌아온다. 쓸 때마다 전투가 끝날 때까지 다음 위력 +15%
		local st = ctx.st
		local now = os.clock()
		if now - (st.recallAt or 0) > 20 then -- 20초 넘게 안 쓰면 전투가 끝난 셈
			st.recallStacks = 0
		end
		st.recallAt = now
		local stacks = st.recallStacks or 0
		st.recallStacks = stacks + 1
		local mult = 3.4 * (1 + 0.15 * stacks)
		local a = ctx.root.Position + Vector3.new(0, 1.3, 0)
		local b = a + ctx.aim * 40
		api.fx({ t = "beam", a = a, b = b, w = 0.8, h = 0.8, color = HOLY, hold = 0.1, dur = 0.3 })
		for _, rec in segHits(a, b, 2.5) do
			api.hit(ctx, rec, mult, { element = "holy" })
		end
		task.delay(1.5, function()
			local _, _, root = api.getChar(ctx.player)
			if not root then
				return
			end
			local back = root.Position + Vector3.new(0, 1.3, 0)
			api.fx({ t = "beam", a = b, b = back, w = 0.6, h = 0.6, color = HOLY, hold = 0.1, dur = 0.3 })
			for _, rec in segHits(b, back, 2.5) do
				api.hit(ctx, rec, mult * 0.5, { element = "holy" })
			end
		end)
	end
	S.E_Milayel_2 = function(ctx) -- [빛의 가호]: 생명력 대폭 회복 + 쿨타임 동안 내구성 증가(원작) → 35% 회복, 20초 받는 피해 −20%
		local _, hum = api.getChar(ctx.player)
		if hum then
			api.heal(ctx.player, hum.MaxHealth * 0.35)
		end
		api.addDr(ctx.player, "LightGuard", 0.2, 20)
		burst(ctx.root.Position, 5, HOLY, 0.8)
	end
	S.E_Milayel_3 = function(ctx) -- [혜성분열]: 시전자의 모든 투사체가 복사된다(원작) → 10초
		api.cometSplit(ctx.player, 10)
		burst(ctx.root.Position, 4, HOLY, 0.6)
		api.notify(ctx.player, "혜성분열")
	end
	S.E_Milayel_4 = function(ctx) -- [강림]: 빛의 날개, 빛의 정령을 불러들인다(원작) → 12초 이동 +35%, 정령 둘(15초)
		api.speedBuff(ctx.player, 0.35, 12)
		local side = Vector3.new(-ctx.aim.Z, 0, ctx.aim.X)
		spawnGhoul(ctx, ctx.root.Position + side * 3, 15, HOLY)
		spawnGhoul(ctx, ctx.root.Position - side * 3, 15, HOLY)
		burst(ctx.root.Position, 6, HOLY, 0.9)
	end
	-- 레드 드래곤
	S.E_RedDragon_1 = function(ctx) -- [붉은 숨결]: 앞쪽 14m 부채꼴 500% 화염 + 5초 화상
		cone(ctx, 14, 50, 5.0, Color3.fromRGB(255, 90, 30), function(rec)
			api.applyBurn(rec, ctx.player, ctx.stats.atk * 0.3, 5)
		end)
	end
	S.E_RedDragon_2 = function(ctx) -- 날갯짓: 주변 10m 220% + 크게 밀쳐낸다
		local c = ctx.root.Position
		circle(ctx, c, 10, 2.2, Color3.fromRGB(255, 180, 120), function(rec)
			api.knockback(rec, api.flat(rec.root.Position - c), 16, 0.35)
		end)
	end
	S.E_RedDragon_3 = function(ctx) -- 용의 위압: 주변 14m 적 2초 기절
		local pos = ctx.root.Position
		api.fx({ t = "disc", pos = pos, r = 14, color = Color3.fromRGB(255, 90, 30), dur = 0.6 })
		for _, rec in api.inRadius(pos, 14) do
			api.applyStun(rec, 2)
		end
	end
	-- 이블루스
	S.E_Ebilus_1 = function(ctx) -- [이교 제단](원작): 단 한 번 제단을 만들고, 죽으면 그 위에서 최대 3번 부활
		local at = ctx.root.Position - Vector3.new(0, 2.6, 0)
		local p = Instance.new("Part")
		p.Name = "CultAltar"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.Size = Vector3.new(4, 1.2, 3)
		p.Color = Color3.fromRGB(60, 50, 64)
		p.Material = Enum.Material.Slate
		p.CFrame = CFrame.new(at + Vector3.new(0, 0.6, 0))
		local flame = Instance.new("PointLight")
		flame.Color = Color3.fromRGB(120, 240, 160)
		flame.Range = 12
		flame.Brightness = 1.2
		flame.Parent = p
		p.Parent = workspace:FindFirstChild("CombatFX") or workspace
		api.setAltar(ctx.player, { pos = ctx.root.Position, left = 3, untilT = os.clock() + 600, part = p })
		task.delay(600, function()
			if p.Parent then
				p:Destroy()
			end
		end)
		burst(ctx.root.Position, 4, Color3.fromRGB(120, 240, 160), 0.8)
	end
	S.E_Ebilus_2 = function(ctx) -- 저주 기둥: 가까운 적 둘레 네 곳, 1초 뒤 각 220% 어둠
		local rec = api.nearestMonster(ctx.root.Position + ctx.aim * 8, 24)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		local g = rec.root.Position
		local spots = { g }
		for k = 1, 3 do
			local a = k / 3 * math.pi * 2
			table.insert(spots, g + Vector3.new(math.cos(a) * 6, 0, math.sin(a) * 6))
		end
		for _, sp in spots do
			api.fx({ t = "zone", pos = sp - Vector3.new(0, 2.5, 0), r = 4, color = Color3.fromRGB(90, 200, 140), hold = 1, dur = 0.2 })
		end
		task.delay(1, function()
			local hitSet = {}
			for _, sp in spots do
				burst(sp, 4, Color3.fromRGB(90, 200, 140), 0.5)
				for _, m in api.inRadius(sp, 4) do
					if not hitSet[m] then
						hitSet[m] = true
						api.hit(ctx, m, 2.2, { element = "dark" })
					end
				end
			end
		end)
	end
	S.E_Ebilus_3 = function(ctx) -- 망령 부르기: 망령 기사(20초)
		spawnGhoul(ctx, ctx.root.Position + ctx.aim * 3, 20, Color3.fromRGB(70, 90, 84))
	end
	-- 와이번 로드
	S.E_WyvernLord_1 = function(ctx) -- 왕의 강하: 26m 안 적 320% + 둘레 넉백
		return leap(ctx, 26, 3.2, Color3.fromRGB(230, 200, 140), function(rec)
			for _, m in api.inRadius(rec.root.Position, 6) do
				if m ~= rec then
					api.knockback(m, api.flat(m.root.Position - rec.root.Position), 8, 0.25)
				end
			end
		end)
	end
	S.E_WyvernLord_2 = function(ctx) -- 돌풍: 주변 10m 180% + 3초 둔화 50%
		local c = ctx.root.Position
		burst(c - Vector3.new(0, 2, 0), 10, Color3.fromRGB(220, 230, 240), 0.5)
		for _, rec in api.inRadius(c, 10) do
			api.hit(ctx, rec, 1.8, { element = "wind" })
			if not rec.dead then
				api.applySlow(rec, 0.5, 3)
			end
		end
	end
	S.E_WyvernLord_3 = function(ctx) -- 와이번 부르기(20초)
		spawnGhoul(ctx, ctx.root.Position + ctx.aim * 3, 20, Color3.fromRGB(90, 110, 70))
	end
	-- 서리군주
	S.E_FrostLord_1 = function(ctx) -- 얼음 창 셋(꿰뚫음), 각 160% 냉기
		for _, deg in { -8, 0, 8 } do
			shoot(ctx, 1.6, Color3.fromRGB(170, 230, 255), { dir = (CFrame.Angles(0, math.rad(deg), 0) * ctx.aim).Unit, element = "frost", pierce = true, speed = 95 })
		end
	end
	S.E_FrostLord_2 = function(ctx) -- 눈보라: 주변 12m 220% 냉기 + 3초 둔화 50%
		local c = ctx.root.Position
		burst(c - Vector3.new(0, 2, 0), 12, Color3.fromRGB(220, 236, 250), 0.6)
		for _, rec in api.inRadius(c, 12) do
			api.hit(ctx, rec, 2.2, { element = "frost" })
			if not rec.dead then
				api.applySlow(rec, 0.5, 3)
			end
		end
	end
	S.E_FrostLord_3 = function(ctx) -- 얼음 왕좌의 권능: 주변 14m 260% 냉기 + 2초 속박
		local c = ctx.root.Position
		burst(c - Vector3.new(0, 2, 0), 14, Color3.fromRGB(170, 230, 255), 0.7)
		for _, rec in api.inRadius(c, 14) do
			api.hit(ctx, rec, 2.6, { element = "frost" })
			if not rec.dead then
				api.applyRoot(rec, 2)
			end
		end
	end
	-- 일반
	S.E_LightSpirit_1 = function(ctx) -- 빛의 화살 280%
		shoot(ctx, 2.8, HOLY, { element = "holy", speed = 100 })
	end
	S.E_LightSpirit_2 = function(ctx) -- 정화의 빛: 나와 주변 12m 아군 최대 체력 12%
		for _, p in api.playersNear(ctx.root.Position, 12) do
			local _, hum = api.getChar(p)
			if hum then
				api.heal(p, hum.MaxHealth * 0.12)
			end
		end
		api.fx({ t = "disc", pos = ctx.root.Position, r = 12, color = HOLY, dur = 0.7 })
	end
	S.E_GuardianAngel_1 = function(ctx) -- 빛의 창: 앞쪽 6m 지점 반경 6m 320%
		circle(ctx, ctx.root.Position + ctx.aim * 6, 6, 3.2, HOLY, nil)
	end
	S.E_GuardianAngel_2 = function(ctx) -- 수호: 6초 받는 피해 −40%, 주변 12m 아군 −20%
		for _, p in api.playersNear(ctx.root.Position, 12) do
			api.addDr(p, "AngelGuard", if p == ctx.player then 0.4 else 0.2, 6)
		end
		api.fx({ t = "disc", pos = ctx.root.Position, r = 12, color = HOLY, dur = 0.7 })
	end
	S.E_GuardianAngel_3 = function(ctx) -- 천사의 돌진: 16m 280%
		charge(ctx, 16, 0.35, 2.8, 6, HOLY)
	end
	S.E_Drake_1 = function(ctx) -- 화염 숨: 앞쪽 7m 260% 화염 + 4초 화상
		cone(ctx, 7, 55, 2.6, Color3.fromRGB(255, 110, 40), function(rec)
			api.applyBurn(rec, ctx.player, ctx.stats.atk * 0.2, 4)
		end)
	end
	S.E_Drake_2 = function(ctx) -- 덮치기: 20m 260%
		return leap(ctx, 20, 2.6, Color3.fromRGB(200, 70, 50))
	end
	S.E_LavaGiant_1 = function(ctx) -- 용암 내려찍기: 주변 8m 260% 화염 + 3초 화상
		local c = ctx.root.Position
		burst(c - Vector3.new(0, 2, 0), 8, Color3.fromRGB(255, 100, 30), 0.5)
		for _, rec in api.inRadius(c, 8) do
			api.hit(ctx, rec, 2.6, { element = "fire" })
			if not rec.dead then
				api.applyBurn(rec, ctx.player, ctx.stats.atk * 0.2, 3)
			end
		end
	end
	S.E_LavaGiant_2 = function(ctx) -- 용암 갑옷: 6초 받는 피해 −35%
		api.addDr(ctx.player, "LavaArmor", 0.35, 6)
		burst(ctx.root.Position, 3.5, Color3.fromRGB(255, 100, 30), 0.6)
	end
	S.E_BoneDragonian_1 = function(ctx) -- 꼬리 휩쓸기: 주변 9m 280% + 넉백
		local c = ctx.root.Position
		circle(ctx, c, 9, 2.8, Color3.fromRGB(214, 206, 186), function(rec)
			api.knockback(rec, api.flat(rec.root.Position - c), 8, 0.25)
		end)
	end
	S.E_BoneDragonian_2 = function(ctx) -- 뼈 창: 꿰뚫는 300%
		shoot(ctx, 3.0, Color3.fromRGB(230, 222, 200), { pierce = true, speed = 95, scale = 1.2 })
	end
	S.E_WraithKnight_1 = function(ctx) -- 망령 베기: 앞쪽 7m 320% 어둠 + 2초 둔화
		cone(ctx, 7, 50, 3.2, Color3.fromRGB(120, 220, 160), function(rec)
			api.applySlow(rec, 0.6, 2)
		end)
	end
	S.E_WraithKnight_2 = function(ctx) -- 망령 돌격: 14m 260% + 1.5초 공포
		local from = ctx.root.Position
		charge(ctx, 14, 0.35, 2.6, 6, Color3.fromRGB(70, 90, 84))
		task.delay(0.4, function()
			local _, _, root = api.getChar(ctx.player)
			if root then
				for _, rec in api.inRadius(root.Position, 5) do
					api.applyFear(rec, 1.5, from)
				end
			end
		end)
	end
	S.E_Wyvern_1 = function(ctx) -- 독침 240% + 5초 중독
		shoot(ctx, 2.4, Color3.fromRGB(150, 220, 80), { element = "poison" }, function(rec)
			api.applyPoison(rec, ctx.player, ctx.stats.atk * 0.25, 5)
		end)
	end
	S.E_Wyvern_2 = function(ctx) -- 급강하: 22m 250%
		return leap(ctx, 22, 2.5, Color3.fromRGB(120, 110, 80))
	end
	S.E_Inmyeonjo_1 = function(ctx) -- 괴성: 주변 10m 240% + 2초 둔화 50%
		local c = ctx.root.Position
		burst(c - Vector3.new(0, 2, 0), 10, Color3.fromRGB(230, 210, 180), 0.5)
		for _, rec in api.inRadius(c, 10) do
			api.hit(ctx, rec, 2.4)
			if not rec.dead then
				api.applySlow(rec, 0.5, 2)
			end
		end
	end
	S.E_Inmyeonjo_2 = function(ctx) -- 깃털 날리기: 부채꼴 다섯, 각 150%
		for _, deg in { -20, -10, 0, 10, 20 } do
			shoot(ctx, 1.5, Color3.fromRGB(230, 210, 180), { dir = (CFrame.Angles(0, math.rad(deg), 0) * ctx.aim).Unit, scale = 0.7, speed = 100, range = 30 })
		end
	end
	S.E_FrostKnight_1 = function(ctx) -- 서리 베기: 앞쪽 7m 300% 냉기 + 2초 둔화 40%
		cone(ctx, 7, 50, 3.0, Color3.fromRGB(170, 230, 255), function(rec)
			api.applySlow(rec, 0.6, 2)
		end)
	end
	S.E_FrostKnight_2 = function(ctx) -- 얼음 방패: 5초 받는 피해 −50%
		api.addDr(ctx.player, "IceShield", 0.5, 5)
		burst(ctx.root.Position, 3.5, Color3.fromRGB(170, 230, 255), 0.6)
	end

	---------------------------------------------------------------- 9층 별무덤 (설계, [본 브레스]·[꿈꾸는 연못] 이름은 원작)
	local function spotsAround(ctx, range: number, n: number, ring: number): { Vector3 }?
		local rec = api.nearestMonster(ctx.root.Position + ctx.aim * (range * 0.4), range)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return nil
		end
		local g = rec.root.Position
		local spots = { g }
		for k = 1, n - 1 do
			local a = k / (n - 1) * math.pi * 2
			table.insert(spots, g + Vector3.new(math.cos(a) * ring, 0, math.sin(a) * ring))
		end
		return spots
	end
	local function delayedSpots(ctx, spots: { Vector3 }, r: number, mult: number, color: Color3, delay: number, element: string?, onHit: ((any) -> ())?)
		for _, sp in spots do
			api.fx({ t = "zone", pos = sp - Vector3.new(0, 2.5, 0), r = r, color = color, hold = delay, dur = 0.2 })
		end
		task.delay(delay, function()
			local hitSet = {}
			for _, sp in spots do
				burst(sp, r, color, 0.5)
				for _, m in api.inRadius(sp, r) do
					if not hitSet[m] then
						hitSet[m] = true
						api.hit(ctx, m, mult, { element = element })
						if onHit and not m.dead then
							onHit(m)
						end
					end
				end
			end
		end)
	end
	S.E_Bayon_1 = function(ctx) -- [초월](켬, 원작): 다음 정수 액티브 하나 숨은 능력 개방(15초 안)
		api.transcend(ctx.player, 15)
		burst(ctx.root.Position, 4, Color3.fromRGB(220, 210, 255), 0.7)
		api.notify(ctx.player, "초월")
	end
	-- 오우거 (빨강 [휘두르기]·군청 [웅크리기] 원작, 나머지 설계)
	local OGREC = Color3.fromRGB(150, 110, 80)
	S.E_Ogre_1 = function(ctx) -- [휘두르기]: 근력에 비례해 크게, 근력 1200 이상이면 체력 90% 이상인 적에게 2배(원작)
		local str = ctx.stats.totals and ctx.stats.totals.str or 0
		local mult = 2.6 * (1 + str / 400)
		api.fx({ t = "slash", pos = ctx.root.Position, dir = ctx.aim, big = true, color = OGREC, range = 7 })
		for _, rec in api.inCone(ctx.root.Position, ctx.aim, 7, 55) do
			local m = mult
			if str >= 1200 and rec.hp / rec.def.hp >= 0.9 then
				m *= 2
			end
			api.hit(ctx, rec, m)
		end
	end
	S.E_Ogre_2 = function(ctx) -- [웅크리기](원작 이름): 8초 받는 피해 −60%, 받은 피해만큼 20초 공격력(최대 +30%)
		api.addDr(ctx.player, "Crouch", 0.6, 8)
		burst(ctx.root.Position, 3.5, Color3.fromRGB(60, 70, 160), 0.6)
		local _, hum = api.getChar(ctx.player)
		if not hum then
			return
		end
		task.spawn(function()
			local lost, last = 0, hum.Health
			for _ = 1, 32 do
				task.wait(0.25)
				if hum.Health < last then
					lost += last - hum.Health
				end
				last = hum.Health
			end
			local bonus = math.min(0.3, lost / math.max(1, hum.MaxHealth))
			if bonus > 0.01 then
				api.buffAtk(ctx.player, bonus, 20)
				api.notify(ctx.player, string.format("웅크리기 · 공격력 +%d%%", math.floor(bonus * 100)))
			end
		end)
	end
	S.E_Ogre_3 = function(ctx) -- 폭군의 포효: 주변 12m 2초 공포
		local pos = ctx.root.Position
		api.fx({ t = "disc", pos = pos, r = 12, color = Color3.fromRGB(230, 140, 60), dur = 0.6 })
		for _, rec in api.inRadius(pos, 12) do
			api.applyFear(rec, 2, pos)
		end
	end
	S.E_Ogre_4 = function(ctx) -- 땅 구르기: 주변 9m 300% + 1초 기절
		circle(ctx, ctx.root.Position, 9, 3.0, OGREC, function(rec)
			api.applyStun(rec, 1)
		end)
	end
	S.E_Ogre_5 = function(ctx) -- 바위 던지기: 320%
		shoot(ctx, 3.2, Color3.fromRGB(120, 110, 100), {}, nil)
	end
	S.E_Ogre_6 = function(ctx) -- 폭군의 돌진: 18m 280%
		charge(ctx, 18, 0.35, 2.8, 10, OGREC)
	end
	S.E_Ogre_7 = function(ctx) -- 짓밟기: 앞쪽 5m 380% + 2초 둔화
		cone(ctx, 5, 60, 3.8, OGREC, function(rec)
			api.applySlow(rec, 0.6, 2)
		end)
	end
	-- 볼-헤르찬 (초록 [철옹성] 원작, 나머지 설계)
	local SHELLC = Color3.fromRGB(110, 140, 90)
	S.E_VolHerchan_1 = function(ctx) -- [철옹성](원작): 10초 진화형 외피 효과 1.5배
		api.fortress(ctx.player, 10)
		burst(ctx.root.Position, 4, SHELLC, 0.7)
	end
	S.E_VolHerchan_2 = function(ctx) -- 껍질 구르기: 16m 260% + 넉백
		charge(ctx, 16, 0.35, 2.6, 12, SHELLC)
	end
	S.E_VolHerchan_3 = function(ctx) -- 껍질 가시: 주변 8m 220% + 5초 받는 피해 −20%
		circle(ctx, ctx.root.Position, 8, 2.2, SHELLC, nil)
		api.addDr(ctx.player, "ShellSpike", 0.2, 5)
	end
	-- 니바로크 (그림자 도약은 「정수 목록」 탭, 나머지 설계)
	local NIBC = Color3.fromRGB(70, 60, 90)
	S.E_Nibarok_1 = function(ctx) -- 그림자 도약: 20m 300%
		return leap(ctx, 20, 3.0, NIBC)
	end
	S.E_Nibarok_2 = function(ctx) -- 그림자 발톱: 앞쪽 6m 280% + 출혈
		cone(ctx, 6, 55, 2.8, NIBC, function(rec)
			api.applyBleed(rec, ctx.player, ctx.stats.atk * 0.2, 4)
		end)
	end
	S.E_Nibarok_3 = function(ctx) -- 그늘 숨기: 6초 이동 +30%, 받는 피해 −20%
		api.speedBuff(ctx.player, 0.3, 6)
		api.addDr(ctx.player, "Shade", 0.2, 6)
		burst(ctx.root.Position, 3, NIBC, 0.5)
	end
	S.E_GigaZeros_1 = function(ctx) -- 벼락 줄기: 네 곳 각 240% 번개
		local spots = spotsAround(ctx, 26, 4, 6)
		if not spots then
			return false
		end
		delayedSpots(ctx, spots, 4, 2.4, Color3.fromRGB(170, 220, 255), 1, "lightning")
	end
	S.E_GigaZeros_2 = function(ctx) -- 번개 돌진: 20m 300%
		charge(ctx, 20, 0.3, 3.0, 8, Color3.fromRGB(170, 220, 255))
	end
	S.E_GigaZeros_3 = function(ctx) -- 방전: 주변 10m 260% 번개 + 1초 기절
		local c = ctx.root.Position
		burst(c - Vector3.new(0, 2, 0), 10, Color3.fromRGB(190, 230, 255), 0.5)
		for _, rec in api.inRadius(c, 10) do
			api.hit(ctx, rec, 2.6, { element = "lightning" })
			if not rec.dead then
				api.applyStun(rec, 1)
			end
		end
	end
	S.E_Drizen_1 = function(ctx) -- [꿈꾸는 연못]: 반경 8m 4초, 안에 있는 아군 모든 피해 무효
		local pos = ctx.root.Position
		api.fx({ t = "zone", pos = pos - Vector3.new(0, 2.5, 0), r = 8, color = Color3.fromRGB(150, 130, 230), hold = 4, dur = 0.2 })
		task.spawn(function()
			for _ = 1, 16 do
				for _, p in api.playersNear(pos, 8) do
					api.addDr(p, "DreamPond", 1.0, 0.35)
				end
				task.wait(0.25)
			end
		end)
	end
	S.E_Drizen_2 = function(ctx) -- 물기둥: 세 곳 각 300%
		local spots = spotsAround(ctx, 26, 3, 6)
		if not spots then
			return false
		end
		delayedSpots(ctx, spots, 5, 3.0, Color3.fromRGB(140, 180, 255), 1, "water")
	end
	S.E_Drizen_3 = function(ctx) -- 꼬리 휩쓸기: 주변 12m 260% + 넉백
		local c = ctx.root.Position
		circle(ctx, c, 12, 2.6, Color3.fromRGB(150, 130, 230), function(rec)
			api.knockback(rec, api.flat(rec.root.Position - c), 10, 0.3)
		end)
	end
	S.E_BoneDragon_1 = function(ctx) -- [본 브레스]: 앞쪽 14m 450% 어둠 + 3초 둔화
		cone(ctx, 14, 50, 4.5, Color3.fromRGB(230, 220, 196), function(rec)
			api.applySlow(rec, 0.6, 3)
		end)
	end
	S.E_BoneDragon_2 = function(ctx) -- 뼈 폭풍: 주변 10m 260% + 넉백
		local c = ctx.root.Position
		circle(ctx, c, 10, 2.6, Color3.fromRGB(214, 206, 186), function(rec)
			api.knockback(rec, api.flat(rec.root.Position - c), 10, 0.3)
		end)
	end
	S.E_BoneDragon_3 = function(ctx) -- 죽은 자의 부름: 좀비 로드 둘(20초)
		local side = Vector3.new(-ctx.aim.Z, 0, ctx.aim.X)
		spawnGhoul(ctx, ctx.root.Position + side * 3, 20, Color3.fromRGB(90, 104, 80))
		spawnGhoul(ctx, ctx.root.Position - side * 3, 20, Color3.fromRGB(90, 104, 80))
	end
	S.E_PrimordialDragon_1 = function(ctx) -- 태고의 숨결: 앞쪽 16m 520% 대지
		cone(ctx, 16, 50, 5.2, Color3.fromRGB(230, 190, 110), nil)
	end
	S.E_PrimordialDragon_2 = function(ctx) -- 대지 붕괴: 다섯 곳 각 300%
		local spots = spotsAround(ctx, 30, 5, 7)
		if not spots then
			return false
		end
		delayedSpots(ctx, spots, 5, 3.0, Color3.fromRGB(200, 160, 90), 1, "earth")
	end
	S.E_PrimordialDragon_3 = function(ctx) -- 별 떨구기: 3초 뒤 운석, 반경 10m 600%
		local rec = api.nearestMonster(ctx.root.Position + ctx.aim * 12, 36)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		delayedSpots(ctx, { rec.root.Position }, 10, 6.0, Color3.fromRGB(255, 90, 40), 3, "fire")
	end
	S.E_Popensis_1 = function(ctx) -- 맹독 뱉기: 240% + 5초 중독
		shoot(ctx, 2.4, Color3.fromRGB(150, 220, 40), { element = "poison" }, function(rec)
			api.applyPoison(rec, ctx.player, ctx.stats.atk * 0.25, 5)
		end)
	end
	S.E_Popensis_2 = function(ctx) -- 독 웅덩이: 주변 8m 140% + 5초 중독
		circle(ctx, ctx.root.Position, 8, 1.4, Color3.fromRGB(150, 220, 40), function(rec)
			api.applyPoison(rec, ctx.player, ctx.stats.atk * 0.25, 5)
		end)
	end
	S.E_Hopfish_1 = function(ctx) -- 뛰어오르기: 16m 220%
		return leap(ctx, 16, 2.2, Color3.fromRGB(110, 140, 150))
	end
	S.E_Hopfish_2 = function(ctx) -- 물 뿜기: 200% + 2초 둔화
		shoot(ctx, 2.0, Color3.fromRGB(140, 180, 255), { element = "water" }, function(rec)
			api.applySlow(rec, 0.6, 2)
		end)
	end
	S.E_Nightmare_1 = function(ctx) -- 악몽 질주: 18m 260% + 1.5초 공포
		local from = ctx.root.Position
		charge(ctx, 18, 0.35, 2.6, 6, Color3.fromRGB(90, 60, 140))
		task.delay(0.4, function()
			local _, _, root = api.getChar(ctx.player)
			if root then
				for _, rec in api.inRadius(root.Position, 5) do
					api.applyFear(rec, 1.5, from)
				end
			end
		end)
	end
	S.E_Nightmare_2 = function(ctx) -- 잠의 안개: 주변 10m 140% + 1.5초 잠(기절)
		circle(ctx, ctx.root.Position, 10, 1.4, Color3.fromRGB(150, 130, 230), function(rec)
			api.applyStun(rec, 1.5)
		end)
	end
	S.E_ZombieLord_1 = function(ctx) -- 썩은 손: 앞쪽 6m 280% + 2초 둔화
		cone(ctx, 6, 50, 2.8, Color3.fromRGB(110, 130, 90), function(rec)
			api.applySlow(rec, 0.6, 2)
		end)
	end
	S.E_ZombieLord_2 = function(ctx) -- 시체 부르기: 좀비(18초)
		spawnGhoul(ctx, ctx.root.Position + ctx.aim * 3, 18, Color3.fromRGB(90, 104, 80))
	end

	---------------------------------------------------------------- 9층 균열 지옥성 (설계)
	local HELLFIRE = Color3.fromRGB(255, 80, 40)
	S.E_Taurburd_1 = function(ctx) -- 지옥불 내려찍기: 주변 10m 380% 화염 + 넉백
		local c = ctx.root.Position
		circle(ctx, c, 10, 3.8, HELLFIRE, function(rec)
			api.knockback(rec, api.flat(rec.root.Position - c), 10, 0.3)
		end)
	end
	S.E_Taurburd_2 = function(ctx) -- 화염 기둥: 다섯 곳 각 280% 화염
		local spots = spotsAround(ctx, 28, 5, 7)
		if not spots then
			return false
		end
		delayedSpots(ctx, spots, 5, 2.8, HELLFIRE, 1, "fire")
	end
	S.E_Taurburd_3 = function(ctx) -- 사슬 포박: 24m 안 가장 먼 적을 끌어와 200% + 2초 기절
		local far, fd = nil, 0
		for _, rec in api.inRadius(ctx.root.Position, 24) do
			local d = (rec.root.Position - ctx.root.Position).Magnitude
			if d > fd then
				far, fd = rec, d
			end
		end
		if not far then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		api.fx({ t = "beam", a = ctx.root.Position, b = far.root.Position, w = 0.6, h = 0.6, color = Color3.fromRGB(110, 100, 100), hold = 0.4, dur = 0.3 })
		api.knockback(far, api.flat(ctx.root.Position - far.root.Position), math.max(0, fd - 4), 0.3)
		task.delay(0.3, function()
			if not far.dead then
				api.hit(ctx, far, 2.0)
				if not far.dead then
					api.applyStun(far, 2)
				end
			end
		end)
	end
	S.E_Taurburd_4 = function(ctx) -- 검은 불꽃: 앞쪽 14m 480% 화염
		cone(ctx, 14, 50, 4.8, Color3.fromRGB(60, 20, 30), nil)
	end
	S.E_Taurburd_5 = function(ctx) -- 지옥견 부르기: 둘(25초)
		local side = Vector3.new(-ctx.aim.Z, 0, ctx.aim.X)
		spawnGhoul(ctx, ctx.root.Position + side * 3, 25, Color3.fromRGB(30, 22, 22))
		spawnGhoul(ctx, ctx.root.Position - side * 3, 25, Color3.fromRGB(30, 22, 22))
	end
	S.E_Taurburd_6 = function(ctx) -- 지옥문: 발밑 반경 12m, 6초 동안 1초마다 90% 화염
		local pos = ctx.root.Position
		api.fx({ t = "zone", pos = pos - Vector3.new(0, 2.5, 0), r = 12, color = HELLFIRE, hold = 6, dur = 0.2 })
		task.spawn(function()
			for _ = 1, 6 do
				task.wait(1)
				burst(pos - Vector3.new(0, 2, 0), 12, HELLFIRE, 0.3)
				for _, rec in api.inRadius(pos, 12) do
					api.hit(ctx, rec, 0.9, { element = "fire" })
				end
			end
		end)
	end
	S.E_Taurburd_7 = function(ctx) -- 광폭: 10초 공격 +30%, 이동 +20%
		api.buffAtk(ctx.player, 0.3, 10)
		api.speedBuff(ctx.player, 0.2, 10)
		burst(ctx.root.Position, 4, HELLFIRE, 0.6)
	end
	S.E_HellHound_1 = function(ctx) -- 검은 불꽃 물기: 앞쪽 4m 180% 화염
		cone(ctx, 4, 50, 1.8, Color3.fromRGB(60, 20, 30), nil)
	end
	S.E_HellHound_2 = function(ctx) -- 사냥개 돌진: 14m 160%
		charge(ctx, 14, 0.3, 1.6, 5, Color3.fromRGB(60, 20, 30))
	end
	S.E_HellGuard_1 = function(ctx) -- 창 찌르기: 앞쪽 7m 좁은 부채꼴 200%
		cone(ctx, 7, 20, 2.0, Color3.fromRGB(150, 70, 60), nil)
	end
	S.E_HellGuard_2 = function(ctx) -- 수호 자세: 4초 받는 피해 −30%
		api.addDr(ctx.player, "HellGuard", 0.3, 4)
		burst(ctx.root.Position, 3, Color3.fromRGB(150, 70, 60), 0.5)
	end
	S.E_HellKnight_1 = function(ctx) -- 지옥검 내려찍기: 주변 9m 340% 화염 + 넉백
		local c = ctx.root.Position
		circle(ctx, c, 9, 3.4, HELLFIRE, function(rec)
			api.knockback(rec, api.flat(rec.root.Position - c), 8, 0.3)
		end)
	end
	S.E_HellKnight_2 = function(ctx) -- 불꽃 베기: 앞쪽 8m 300% 화염
		cone(ctx, 8, 60, 3.0, HELLFIRE, nil)
	end
	S.E_HellKnight_3 = function(ctx) -- 기사의 맹세: 6초 받는 피해 −35%
		api.addDr(ctx.player, "HellKnight", 0.35, 6)
		burst(ctx.root.Position, 3.5, HELLFIRE, 0.6)
	end
	S.E_Ramansis_1 = function(ctx) -- 차원 틈: 앞으로 14m 틈을 지나가며 280%
		charge(ctx, 14, 0.25, 2.8, 4, Color3.fromRGB(170, 90, 230))
	end
	S.E_Ramansis_4 = function(ctx) -- 그림자 덮치기: 20m 300%
		return leap(ctx, 20, 3.0, Color3.fromRGB(110, 60, 140))
	end
	S.E_Ramansis_2 = function(ctx) -- 어둠 기둥: 네 곳 각 260%
		local spots = spotsAround(ctx, 26, 4, 6)
		if not spots then
			return false
		end
		delayedSpots(ctx, spots, 5, 2.6, Color3.fromRGB(170, 90, 230), 1, "dark")
	end
	S.E_Abyssfish_1 = function(ctx) -- 심연 물기: 앞쪽 3m 150%
		cone(ctx, 3, 50, 1.5, Color3.fromRGB(40, 50, 90), nil)
	end

	---------------------------------------------------------------- 9층 히든 필드 이터널 홀 (설계)
	local EARTHC, WATERC, FIREC, WINDC = Color3.fromRGB(170, 130, 80), Color3.fromRGB(120, 170, 255), Color3.fromRGB(255, 110, 40), Color3.fromRGB(190, 240, 220)
	S.E_PrimalEarth_1 = function(ctx) -- 대지 융기: 주변 12m 360% 대지 + 넉백
		local c = ctx.root.Position
		circle(ctx, c, 12, 3.6, EARTHC, function(rec)
			api.knockback(rec, api.flat(rec.root.Position - c), 10, 0.3)
		end)
	end
	S.E_PrimalEarth_2 = function(ctx) -- 토성체: 6초 받는 피해 −40%
		api.addDr(ctx.player, "Toseong", 0.4, 6)
		burst(ctx.root.Position, 4, EARTHC, 0.6)
	end
	S.E_PrimalEarth_3 = function(ctx) -- 바위 비: 다섯 곳 각 260% 대지
		local spots = spotsAround(ctx, 28, 5, 7)
		if not spots then
			return false
		end
		delayedSpots(ctx, spots, 5, 2.6, EARTHC, 1, "earth")
	end
	S.E_PrimalWater_1 = function(ctx) -- 해일: 앞쪽 14m 380% + 3초 둔화
		cone(ctx, 14, 50, 3.8, WATERC, function(rec)
			api.applySlow(rec, 0.6, 3)
		end)
	end
	S.E_PrimalWater_2 = function(ctx) -- 물의 감옥: 가까운 적 하나 260% + 2.5초 기절
		local rec = api.nearestMonster(ctx.root.Position + ctx.aim * 8, 24)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		burst(rec.root.Position, 4, WATERC, 0.8)
		api.hit(ctx, rec, 2.6)
		if not rec.dead then
			api.applyStun(rec, 2.5)
		end
	end
	S.E_PrimalWater_3 = function(ctx) -- 맑은 샘: 6초 최대 체력 30% 회복
		local _, hum = api.getChar(ctx.player)
		if hum then
			api.healOverTime(ctx, hum.MaxHealth * 0.3 / 6, 6)
		end
		burst(ctx.root.Position, 4, WATERC, 0.6)
	end
	S.E_PrimalFire_1 = function(ctx) -- 불꽃 폭풍: 주변 12m 400% 화염
		circle(ctx, ctx.root.Position, 12, 4.0, FIREC, nil)
	end
	S.E_PrimalFire_2 = function(ctx) -- 화염 창: 420% 화염 + 4초 화상
		shoot(ctx, 4.2, FIREC, { element = "fire" }, function(rec)
			api.applyBurn(rec, ctx.player, ctx.stats.atk * 0.25, 4)
		end)
	end
	S.E_PrimalFire_3 = function(ctx) -- 불의 땅: 발밑 10m, 5초 동안 1초마다 100% 화염
		local pos = ctx.root.Position
		api.fx({ t = "zone", pos = pos - Vector3.new(0, 2.5, 0), r = 10, color = FIREC, hold = 5, dur = 0.2 })
		task.spawn(function()
			for _ = 1, 5 do
				task.wait(1)
				burst(pos - Vector3.new(0, 2, 0), 10, FIREC, 0.3)
				for _, rec in api.inRadius(pos, 10) do
					api.hit(ctx, rec, 1.0, { element = "fire" })
				end
			end
		end)
	end
	S.E_PrimalWind_1 = function(ctx) -- 회오리: 주변 12m 끌어당기며 300%
		local c = ctx.root.Position
		api.fx({ t = "disc", pos = c, r = 12, color = WINDC, dur = 0.6 })
		for _, rec in api.inRadius(c, 12) do
			local d = api.flat(c - rec.root.Position)
			api.knockback(rec, d, math.max(0, (rec.root.Position - c).Magnitude - 4), 0.3)
			api.hit(ctx, rec, 3.0)
		end
	end
	S.E_PrimalWind_2 = function(ctx) -- 질풍 돌진: 24m 320%
		charge(ctx, 24, 0.3, 3.2, 8, WINDC)
	end
	S.E_PrimalWind_3 = function(ctx) -- 바람의 장막: 6초 받는 피해 −30%, 이동 +20%
		api.addDr(ctx.player, "WindVeil", 0.3, 6)
		api.speedBuff(ctx.player, 0.2, 6)
		burst(ctx.root.Position, 4, WINDC, 0.6)
	end
	S.E_EarthSpirit_1 = function(ctx) -- 흙 주먹: 앞쪽 6m 300%
		cone(ctx, 6, 45, 3.0, EARTHC, nil)
	end
	S.E_EarthSpirit_2 = function(ctx) -- 돌 껍질: 5초 −35%
		api.addDr(ctx.player, "StoneShell", 0.35, 5)
		burst(ctx.root.Position, 3, EARTHC, 0.5)
	end
	S.E_WaterSpirit_1 = function(ctx) -- 물방울 쏘기: 260% + 2초 둔화
		shoot(ctx, 2.6, WATERC, { element = "water" }, function(rec)
			api.applySlow(rec, 0.6, 2)
		end)
	end
	S.E_WaterSpirit_2 = function(ctx) -- 물보라: 주변 8m 180% + 2초 둔화
		circle(ctx, ctx.root.Position, 8, 1.8, WATERC, function(rec)
			api.applySlow(rec, 0.6, 2)
		end)
	end
	S.E_FireSpirit_1 = function(ctx) -- 불덩이: 280% 화염
		shoot(ctx, 2.8, FIREC, { element = "fire" }, nil)
	end
	S.E_FireSpirit_2 = function(ctx) -- 불꽃 튀기기: 주변 7m 220% 화염
		circle(ctx, ctx.root.Position, 7, 2.2, FIREC, nil)
	end
	S.E_WindSpirit_1 = function(ctx) -- 바람 베기: 앞쪽 8m 260%
		cone(ctx, 8, 55, 2.6, WINDC, nil)
	end
	S.E_WindSpirit_2 = function(ctx) -- 바람 도약: 18m 220%
		return leap(ctx, 18, 2.2, WINDC)
	end

	---------------------------------------------------------------- 6층 스톰거쉬 (원작 이름·효과, 수치 설계)
	local STORM, VENOM_G = Color3.fromRGB(150, 210, 220), Color3.fromRGB(90, 160, 220)
	S.E_Stormgush_1 = function(ctx) -- 폭풍의 눈: 5초 반경 10m 적을 끌어당긴다
		local player = ctx.player
		api.fx({ t = "zone", pos = ctx.root.Position - Vector3.new(0, 2.5, 0), r = 10, color = STORM, hold = 5, dur = 0.3 })
		task.spawn(function()
			for _ = 1, 10 do
				local _, _, root = api.getChar(player)
				if not root then
					return
				end
				for _, m in api.inRadius(root.Position, 10) do
					local to = root.Position - m.root.Position
					if Vector3.new(to.X, 0, to.Z).Magnitude > 3 then
						api.knockback(m, api.flat(to), 2, 0.3)
					end
					api.hit(ctx, m, 0.4, { element = "wind" })
				end
				task.wait(0.5)
			end
		end)
	end
	S.E_Stormgush_2 = function(ctx) -- 용맥: 대상 아래 표식 → 1.2초 뒤 공기 기둥 300% → 그 자리 4초 소용돌이(묶임, 초당 40%)
		local rec = api.nearestMonster(ctx.root.Position + ctx.aim * 8, 26)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		local g = rec.root.Position
		api.fx({ t = "zone", pos = g - Vector3.new(0, 2.5, 0), r = 6, color = Color3.fromRGB(200, 40, 30), hold = 1.2, dur = 0.2 })
		task.delay(1.2, function()
			burst(g, 6, Color3.fromRGB(220, 230, 240), 0.6)
			for _, m in api.inRadius(g, 6) do
				api.hit(ctx, m, 3.0, { element = "wind" })
			end
			api.fx({ t = "zone", pos = g - Vector3.new(0, 2.5, 0), r = 6, color = STORM, hold = 4, dur = 0.2 })
			for _ = 1, 4 do
				task.wait(1)
				for _, m in api.inRadius(g, 6) do
					api.hit(ctx, m, 0.4, { element = "wind" })
					if not m.dead then
						api.applyRoot(m, 1.1)
					end
				end
			end
		end)
	end
	S.E_Stormgush_3 = function(ctx) -- 폭군의 포효: 반경 10m 2초 기절
		burst(ctx.root.Position, 10, Color3.fromRGB(230, 220, 200), 0.5)
		for _, rec in api.inRadius(ctx.root.Position, 10) do
			api.applyStun(rec, 2)
		end
	end
	S.E_Stormgush_4 = function(ctx) -- 폭풍의 혈족: 10초 초당 체력 2% + 공격력 +25%
		local hum = ctx.char:FindFirstChildOfClass("Humanoid")
		if hum then
			api.healOverTime(ctx, hum.MaxHealth * 0.02, 10)
		end
		api.buffAtk(ctx.player, 0.25, 10)
		burst(ctx.root.Position, 4, Color3.fromRGB(90, 200, 160), 0.6)
	end
	S.E_Stormgush_5 = function(ctx) -- 기우제: 12초 반경 14m 비
		local pos = ctx.root.Position
		local st = ctx.st
		st.rainUntil = os.clock() + 12
		st.rainPos = pos
		api.fx({ t = "zone", pos = pos - Vector3.new(0, 2.5, 0), r = 14, color = VENOM_G, hold = 12, dur = 0.3 })
		task.spawn(function()
			for _ = 1, 12 do
				local _, hum, root = api.getChar(ctx.player)
				if root and hum and (root.Position - pos).Magnitude <= 14 then
					api.buffAtk(ctx.player, 0.2, 1.2)
					api.heal(ctx.player, hum.MaxHealth * 0.01)
				end
				for _, rec in api.inRadius(pos, 14) do
					api.applySlow(rec, 0.7, 1.2)
					rec.vuln = { untilT = os.clock() + 1.2, v = 0.1 }
				end
				task.wait(1)
			end
		end)
	end
	S.E_Stormgush_6 = function(ctx) -- 폭풍부름: 영혼력 30%, 비 안이면 체력 15%
		local st = ctx.st
		st.soul = math.min(ctx.stats.soulMax, st.soul + ctx.stats.soulMax * 0.3)
		burst(ctx.root.Position, 6, STORM, 0.5)
		if os.clock() < (st.rainUntil or 0) and st.rainPos and (ctx.root.Position - st.rainPos).Magnitude <= 14 then
			local hum = ctx.char:FindFirstChildOfClass("Humanoid")
			if hum then
				api.heal(ctx.player, hum.MaxHealth * 0.15)
			end
		end
	end
	S.E_Stormgush_7 = function(ctx) -- 폭풍의 제사장: 3초 면역·정지 → 20초 받는 피해 −40% + 주변 8m 초당 100%, 스킬 봉인
		local player = ctx.player
		api.priest(player, 3, 20)
		api.fx({ t = "zone", pos = ctx.root.Position - Vector3.new(0, 2.5, 0), r = 8, color = STORM, hold = 3, dur = 0.3 })
		task.delay(3, function()
			api.addDr(player, "StormPriest", 0.4, 20)
			for _ = 1, 20 do
				local _, _, root = api.getChar(player)
				if not root then
					return
				end
				burst(root.Position, 8, STORM, 0.3)
				for _, rec in api.inRadius(root.Position, 8) do
					api.hit(ctx, rec, 1.0, { element = "wind" })
				end
				task.wait(1)
			end
		end)
	end
	---------------------------------------------------------------- 6층 아틀란테 (심해 거인 원작 이름·효과, 나가쿨로스·리우모비딕 설계)
	local DEEPC = Color3.fromRGB(90, 170, 255)
	S.E_DeepGiant_1 = function(ctx) -- 칼날 급류: 앞으로 물길 열둘, 각 60%
		for k = -5, 6 do
			local dir = (CFrame.Angles(0, math.rad((k - 0.5) * 6), 0) * ctx.aim).Unit
			api.launch(ctx.root.Position + Vector3.new(0, 1, 0), dir, {
				speed = 120, range = 32, radius = 1, size = Vector3.new(0.25, 0.25, 2.2), shape = Enum.PartType.Block, color = DEEPC,
				onHit = function(rec)
					api.hit(ctx, rec, 0.6, { element = "water" })
				end,
			})
		end
	end
	S.E_DeepGiant_2 = function(ctx) -- 생명의 근원: 체력 25% 회복, 8초 받는 피해 +20%
		local hum = ctx.char:FindFirstChildOfClass("Humanoid")
		if hum then
			api.heal(ctx.player, hum.MaxHealth * 0.25)
		end
		api.vulnerable(ctx.player, 0.2, 8)
		burst(ctx.root.Position, 4, DEEPC, 0.6)
	end
	S.E_DeepGiant_3 = function(ctx) -- 영혼 잠수: 비어 있는 영혼력의 40%
		local st = ctx.st
		st.soul = math.min(ctx.stats.soulMax, st.soul + (ctx.stats.soulMax - st.soul) * 0.4)
		burst(ctx.root.Position, 4, Color3.fromRGB(90, 220, 160), 0.6)
	end
	S.E_DeepGiant_4 = function(ctx) -- 거인의 피(변신): 15초 공격력 +30%·받는 피해 −25%·넉백 면역 / [태초의 세포]면 효과 1.5배
		local k = if ctx.stats.passives.primalCell then 1.5 else 1
		api.buffAtk(ctx.player, 0.3 * k, 15)
		api.addDr(ctx.player, "GiantBlood", math.min(0.5, 0.25 * k), 15)
		api.knockImmune(ctx.player, 15)
		local hl = Instance.new("Highlight")
		hl.FillColor = DEEPC
		hl.FillTransparency = 0.6
		hl.OutlineColor = Color3.fromRGB(200, 240, 255)
		hl.Parent = ctx.char
		task.delay(15, function()
			hl:Destroy()
		end)
		burst(ctx.root.Position, 6, DEEPC, 0.7)
	end
	S.E_NagaColossus_1 = function(ctx) -- 삼지창 투척: 250% 물 관통
		api.launch(ctx.root.Position + Vector3.new(0, 1, 0), ctx.aim, {
			speed = 110, range = 40, radius = 1.2, size = Vector3.new(0.4, 0.4, 3), shape = Enum.PartType.Block, color = Color3.fromRGB(150, 230, 220), pierce = true,
			onHit = function(rec)
				api.hit(ctx, rec, 2.5, { element = "water" })
			end,
		})
	end
	S.E_NagaColossus_2 = function(ctx) -- 물기둥 셋: 각 200%
		local spots = spotsAround(ctx, 26, 3, 5)
		if not spots then
			return false
		end
		delayedSpots(ctx, spots, 5, 2.0, Color3.fromRGB(90, 200, 220), 1, "water")
	end
	S.E_RiuMobydick_1 = function(ctx) -- 고래 돌진: 20m 260% + 큰 넉백
		charge(ctx, 20, 0.3, 2.6, 14, Color3.fromRGB(226, 232, 236))
	end
	S.E_RiuMobydick_2 = function(ctx) -- 물기둥: 주변 10m 240% + 띄움(0.8초 기절)
		circle(ctx, ctx.root.Position, 10, 2.4, DEEPC, function(rec)
			api.applyStun(rec, 0.8)
		end)
	end
	---------------------------------------------------------------- 7층 아이스록 3등급 (설계)
	local ICEC = Color3.fromRGB(190, 230, 255)
	S.E_StoneWinter_1 = function(ctx) -- 눈사태: 다섯 곳 각 260% 냉기
		local spots = spotsAround(ctx, 28, 5, 7)
		if not spots then
			return false
		end
		delayedSpots(ctx, spots, 5, 2.6, ICEC, 1, "frost")
	end
	S.E_StoneWinter_2 = function(ctx) -- 빙벽: 8초 받는 피해 −40%
		api.addDr(ctx.player, "IceWall", 0.4, 8)
		burst(ctx.root.Position, 4, ICEC, 0.6)
	end
	S.E_StoneWinter_3 = function(ctx) -- 동토 강타: 주변 12m 300% + 1초 기절
		circle(ctx, ctx.root.Position, 12, 3.0, ICEC, function(rec)
			api.applyStun(rec, 1)
		end)
	end
	S.E_FrostGuardian_1 = function(ctx) -- 빙결 창: 앞쪽 9m 320% + 2초 둔화 50%
		cone(ctx, 9, 22, 3.2, ICEC, function(rec)
			api.applySlow(rec, 0.5, 2)
		end)
	end
	S.E_FrostGuardian_2 = function(ctx) -- 서리 방패: 6초 받는 피해 −50%
		api.addDr(ctx.player, "FrostShield", 0.5, 6)
		burst(ctx.root.Position, 3.5, ICEC, 0.6)
	end
	S.E_FrostGuardian_3 = function(ctx) -- 얼음 감옥: 주변 10m 2초 묶음 + 180%
		circle(ctx, ctx.root.Position, 10, 1.8, ICEC, function(rec)
			api.applyRoot(rec, 2)
		end)
	end
	S.E_GlacierGiant_1 = function(ctx) -- 빙하 던지기: 340% + 맞은 자리 5m 둔화
		api.launch(ctx.root.Position + Vector3.new(0, 2, 0), ctx.aim, {
			speed = 80, range = 40, radius = 2, size = Vector3.new(2.4, 2.4, 2.4), color = ICEC,
			onHit = function(rec, at)
				api.hit(ctx, rec, 3.4, { element = "frost" })
				local c = at or rec.root.Position
				burst(c, 5, ICEC, 0.4)
				for _, m in api.inRadius(c, 5) do
					api.applySlow(m, 0.6, 3)
				end
			end,
		})
	end
	S.E_GlacierGiant_2 = function(ctx) -- 한파: 주변 14m 4초 둔화 50% + 200%
		circle(ctx, ctx.root.Position, 14, 2.0, ICEC, function(rec)
			api.applySlow(rec, 0.5, 4)
		end)
	end
	S.E_GlacierGiant_3 = function(ctx) -- 짓밟기: 앞쪽 6m 380% + 넉백
		local c = ctx.root.Position
		cone(ctx, 6, 50, 3.8, Color3.fromRGB(200, 210, 220), function(rec)
			api.knockback(rec, api.flat(rec.root.Position - c), 10, 0.3)
		end)
	end
	S.E_Meran_1 = function(ctx) -- 서리 숨결: 앞쪽 12m 300% + 둔화
		cone(ctx, 12, 40, 3.0, ICEC, function(rec)
			api.applySlow(rec, 0.6, 2.5)
		end)
	end
	S.E_Meran_2 = function(ctx) -- 고드름 비: 네 곳 각 240%
		local spots = spotsAround(ctx, 26, 4, 6)
		if not spots then
			return false
		end
		delayedSpots(ctx, spots, 5, 2.4, ICEC, 1, "frost")
	end
	S.E_Meran_3 = function(ctx) -- 활강: 가까운 적에게 날아들어 280%
		return leap(ctx, 22, 2.8, ICEC)
	end

	---------------------------------------------------------------- 10층 심연 (녹타르 셋은 기획서 설계, 나머지 이름은 원작·수치 설계)
	local VOID, VENOM, SIN = Color3.fromRGB(150, 80, 220), Color3.fromRGB(110, 220, 90), Color3.fromRGB(200, 50, 70)
	-- 나를 따라다니며 가까운 적을 베는 그림자(형태만): n개, dur초, 1.1초마다 mult
	local function shadowAllies(ctx, n: number, dur: number, mult: number, color: Color3)
		local holder = Workspace:FindFirstChild("CombatFX") or Workspace
		for k = 1, n do
			local side = if k % 2 == 1 then -4 else 4
			local body = Instance.new("Model")
			body.Name = "ShadowAlly"
			local torso = Instance.new("Part")
			torso.Name = "Torso"
			torso.Size = Vector3.new(2, 3, 1)
			torso.Color = color
			torso.Material = Enum.Material.Neon
			torso.Transparency = 0.4
			torso.Anchored = true
			torso.CanCollide = false
			torso.CanQuery = false
			torso.CanTouch = false
			torso.Parent = body
			local head = torso:Clone()
			head.Name = "Head"
			head.Shape = Enum.PartType.Ball
			head.Size = Vector3.new(1.4, 1.4, 1.4)
			head.CFrame = torso.CFrame * CFrame.new(0, 2.2, 0)
			head.Parent = body
			body.PrimaryPart = torso
			body:PivotTo(ctx.root.CFrame * CFrame.new(side, 0, 2))
			body.Parent = holder
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < dur and body.Parent and ctx.player.Parent do
					task.wait(1.1)
					local _, _, root = api.getChar(ctx.player)
					if not root then
						break
					end
					local rec = api.nearestMonster(root.Position, 24)
					if rec and not rec.dead then
						local at = rec.root.Position - api.flat(rec.root.Position - body:GetPivot().Position) * (rec.def.radius + 2)
						at = Vector3.new(at.X, root.Position.Y, at.Z)
						body:PivotTo(CFrame.lookAt(at, Vector3.new(rec.root.Position.X, at.Y, rec.root.Position.Z)))
						api.fx({ t = "slash", pos = at, dir = api.flat(rec.root.Position - at), big = false, color = color, range = 4 })
						api.hit(ctx, rec, mult, { keepStealth = true })
					else
						body:PivotTo(root.CFrame * CFrame.new(side, 0, 2))
					end
				end
				body:Destroy()
			end)
		end
	end
	S.E_Noctar_1 = function(ctx) -- 공허 붕괴: 반경 8m 를 끌어당긴 뒤 3초 후 폭발 600% 어둠
		local rec = api.nearestMonster(ctx.root.Position + ctx.aim * 10, 26)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		local c = rec.root.Position
		api.fx({ t = "zone", pos = c - Vector3.new(0, 2.5, 0), r = 8, color = VOID, hold = 3, dur = 0.2 })
		task.spawn(function()
			for _ = 1, 6 do
				task.wait(0.5)
				for _, m in api.inRadius(c, 14) do
					local to = c - m.root.Position
					if Vector3.new(to.X, 0, to.Z).Magnitude > 2 then
						api.knockback(m, api.flat(to), 2.5, 0.3)
					end
				end
			end
			burst(c, 8, VOID, 0.7)
			for _, m in api.inRadius(c, 8) do
				api.hit(ctx, m, 6.0, { element = "dark" })
			end
		end)
	end
	S.E_Noctar_2 = function(ctx) -- 그림자 분신: 20초 동안 그림자 둘이 따라다니며 벤다(1.1초마다 80%)
		shadowAllies(ctx, 2, 20, 0.8, Color3.fromRGB(60, 30, 90))
		burst(ctx.root.Position, 4, VOID, 0.5)
	end
	S.E_Noctar_3 = function(ctx) -- 심연의 문: 가까운 적 등 뒤로 순간이동해 300% 어둠
		local rec = api.nearestMonster(ctx.root.Position + ctx.aim * 8, 24)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		burst(ctx.root.Position, 3, VOID, 0.4)
		local back = api.flat(rec.root.CFrame.LookVector)
		local at = rec.root.Position - back * (rec.def.radius + 3)
		at = Vector3.new(at.X, ctx.root.Position.Y, at.Z)
		at = SafeSpot.blink(ctx.root.Position, at, { Workspace:FindFirstChild("Monsters") :: any }, rec.root.Position) -- 등 뒤가 벽이면 옆 빈자리
		ctx.char:PivotTo(CFrame.lookAt(at, Vector3.new(rec.root.Position.X, at.Y, rec.root.Position.Z)))
		api.fx({ t = "slash", pos = at, dir = api.flat(rec.root.Position - at), big = true, color = VOID, range = 5 })
		api.hit(ctx, rec, 3.0, { element = "dark" })
	end
	S.E_Snigtura_1 = function(ctx) -- 자가 복제(원작): 25초 동안 분신 하나(1.1초마다 120%)
		shadowAllies(ctx, 1, 25, 1.2, Color3.fromRGB(60, 110, 60))
		burst(ctx.root.Position, 4, VENOM, 0.5)
	end
	S.E_Snigtura_2 = function(ctx) -- 멸망의 씨앗(원작): 20m 안 무작위 적 하나에 피할 수 없는 일격 400%
		local list = api.inRadius(ctx.root.Position, 20)
		if #list == 0 then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		local rec = list[math.random(#list)]
		burst(rec.root.Position, 4, VENOM, 0.5)
		api.hit(ctx, rec, 4.0)
	end
	S.E_Snigtura_3 = function(ctx) -- 독액분출(원작): 앞쪽 10m 부채꼴 300% 독 + 강한 중독
		api.fx({ t = "slash", pos = ctx.root.Position, dir = ctx.aim, big = true, color = VENOM, range = 10 })
		for _, rec in api.inCone(ctx.root.Position, ctx.aim, 10, 40) do
			api.hit(ctx, rec, 3.0, { element = "poison" })
			if not rec.dead then
				api.applyPoison(rec, ctx.player, ctx.stats.atk * 0.5, 6, 5)
			end
		end
	end
	S.E_Gilthigos_1 = function(ctx) -- 붉은 마안: 앞쪽 16m 적 하나 8초 받는 피해 +25%
		local rec = api.nearestMonster(ctx.root.Position + ctx.aim * 6, 16)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		rec.vuln = { untilT = os.clock() + 8, v = 0.25 }
		burst(rec.root.Position, 3, SIN, 0.6)
	end
	S.E_Gilthigos_2 = function(ctx) -- 검은 마안: 주변 12m 적 2초 공포
		burst(ctx.root.Position, 12, Color3.fromRGB(40, 20, 40), 0.5)
		for _, rec in api.inRadius(ctx.root.Position, 12) do
			api.applyFear(rec, 2, ctx.root.Position)
		end
	end
	S.E_Gilthigos_3 = function(ctx) -- 금빛 마안: 8초 공격력 +30%
		api.buffAtk(ctx.player, 0.3, 8)
		burst(ctx.root.Position, 3, Color3.fromRGB(240, 210, 90), 0.5)
	end
	S.E_Kryptid_1 = function(ctx) -- 타락의 전조(원작): 표식 3초 뒤 반경 7m 500% 어둠 + 공포
		local spots = spotsAround(ctx, 28, 1, 0)
		if not spots then
			return false
		end
		local g = spots[1]
		delayedSpots(ctx, spots, 7, 5.0, VOID, 3, "dark", function(m)
			api.applyFear(m, 1.5, g)
		end)
	end
	S.E_Kryptid_2 = function(ctx) -- 그림자 손아귀: 주변 14m 적을 끌어당기며 220%
		local c = ctx.root.Position
		burst(c, 14, Color3.fromRGB(40, 30, 60), 0.5)
		for _, rec in api.inRadius(c, 14) do
			local to = c - rec.root.Position
			local d = Vector3.new(to.X, 0, to.Z).Magnitude
			if d > 4 then
				api.knockback(rec, api.flat(to), math.min(8, d - 3), 0.3)
			end
			api.hit(ctx, rec, 2.2, { element = "dark" })
		end
	end
	S.E_Kryptid_3 = function(ctx) -- 어둠의 장막: 6초 받는 피해 −30%
		api.addDr(ctx.player, "Veil", 0.3, 6)
		burst(ctx.root.Position, 4, Color3.fromRGB(40, 30, 60), 0.6)
	end

	---------------------------------------------------------------- 6층 해골섬·종말의 기억 (해골왕 패턴 이름은 원작, 효과·수치 설계)
	local BONE, EMBER, FROSTB = Color3.fromRGB(200, 190, 160), Color3.fromRGB(255, 120, 50), Color3.fromRGB(160, 220, 255)
	S.E_SkullKing_1 = function(ctx) -- 광역 저주: 주변 12m 8초 받는 피해 +20%
		local c = ctx.root.Position
		burst(c, 12, Color3.fromRGB(90, 60, 110), 0.6)
		local any = false
		for _, rec in api.inRadius(c, 12) do
			any = true
			rec.vuln = { untilT = os.clock() + 8, v = 0.2 }
			api.fx({ t = "burst", pos = rec.root.Position, r = 2, color = Color3.fromRGB(120, 70, 150), dur = 0.4 })
		end
		if not any then
			api.notify(ctx.player, "대상 없음")
			return false
		end
	end
	S.E_SkullKing_2 = function(ctx) -- 영혼 흡수: 5초 받는 피해 −60% + 초당 체력 3%
		api.addDr(ctx.player, "SoulDrain", 0.6, 5)
		api.healOverTime(ctx, ctx.stats.maxHp * 0.03, 5)
		burst(ctx.root.Position, 5, Color3.fromRGB(150, 120, 220), 0.6)
	end
	S.E_SkullKing_3 = function(ctx) -- 영원한 해방: 10초 공격력 +30%·이동 +20%
		api.buffAtk(ctx.player, 0.3, 10)
		api.speedBuff(ctx.player, 0.2, 10)
		burst(ctx.root.Position, 5, BONE, 0.6)
	end
	S.E_DoomZealot_1 = function(ctx) -- 불꽃 철퇴: 앞 7m 300% 화염 + 3초 화상
		cone(ctx, 7, 40, 3.0, EMBER, function(rec)
			api.applyBurn(rec, ctx.player, ctx.stats.atk * 0.2, 3)
		end)
	end
	S.E_DoomZealot_2 = function(ctx) -- 수문장의 맹세: 6초 받는 피해 −35%
		api.addDr(ctx.player, "ZealotOath", 0.35, 6)
		burst(ctx.root.Position, 4, EMBER, 0.6)
	end
	S.E_DoomMemory_1 = function(ctx) -- 되살아난 기억: 주변 10m 220% 어둠 + 1.5초 공포
		local c = ctx.root.Position
		circle(ctx, c, 10, 2.2, Color3.fromRGB(200, 120, 90), function(rec)
			api.applyFear(rec, 1.5, c)
		end)
	end
	S.E_DoomMemory_2 = function(ctx) -- 잔상: 14m 스쳐 지나가며 200%
		charge(ctx, 14, 0.22, 2.0, 0, Color3.fromRGB(200, 120, 90))
	end
	S.E_CharmFlower_1 = function(ctx) -- 매료: 가까운 적 하나를 끌어당겨 2초 기절
		local rec = api.nearestMonster(ctx.root.Position + ctx.aim * 8, 22)
		if not rec then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		local to = ctx.root.Position - rec.root.Position
		local d = Vector3.new(to.X, 0, to.Z).Magnitude
		api.fx({ t = "burst", pos = rec.root.Position, r = 3, color = Color3.fromRGB(255, 150, 200), dur = 0.5 })
		if d > 5 and not rec.def.knockImmune then
			api.knockback(rec, api.flat(to), math.min(14, d - 4), 0.35)
		end
		api.applyStun(rec, 2)
	end
	S.E_CharmFlower_2 = function(ctx) -- 가시 덩굴: 주변 9m 200% + 3초 묶음
		circle(ctx, ctx.root.Position, 9, 2.0, Color3.fromRGB(110, 180, 90), function(rec)
			api.applyRoot(rec, 3)
		end)
	end
	S.E_MirrorHound_1 = function(ctx) -- 거울 돌진: 18m 240% + 넉백
		charge(ctx, 18, 0.28, 2.4, 10, Color3.fromRGB(200, 210, 220))
	end
	S.E_MirrorHound_2 = function(ctx) -- 비친 그림자: 8초 그림자 둘(각 70%)
		shadowAllies(ctx, 2, 8, 0.7, Color3.fromRGB(200, 214, 230))
	end
	S.E_DoomBeast_1 = function(ctx) -- 빙결검: 앞 8m 380% 냉기 + 1.5초 빙결
		cone(ctx, 8, 45, 3.8, FROSTB, function(rec)
			api.applyFreeze(rec, 1.5)
		end)
	end
	S.E_DoomBeast_2 = function(ctx) -- 서리 칼바람: 300% 냉기 관통
		api.launch(ctx.root.Position + Vector3.new(0, 1, 0), ctx.aim, {
			speed = 100, range = 42, radius = 1.6, size = Vector3.new(3, 0.4, 1.2), shape = Enum.PartType.Block, color = FROSTB, pierce = true,
			onHit = function(rec)
				api.hit(ctx, rec, 3.0, { element = "frost" })
			end,
		})
	end
	S.E_DoomBeast_3 = function(ctx) -- 혹한: 주변 14m 4초, 0.5초마다 60% 냉기 + 둔화 50%
		local c = ctx.root.Position
		api.fx({ t = "zone", pos = c - Vector3.new(0, 2.5, 0), r = 14, color = FROSTB, hold = 4, dur = 0.3 })
		task.spawn(function()
			for _ = 1, 8 do
				for _, rec in api.inRadius(c, 14) do
					api.hit(ctx, rec, 0.6, { element = "frost" })
					if not rec.dead then
						api.applySlow(rec, 0.5, 1)
					end
				end
				task.wait(0.5)
			end
		end)
	end
		---------------------------------------------------------------- 1~7층 균열 정수 (12-03 밤) — 원작 이름은 원작, 효과·수치 설계
	local RC = {
		dark = Color3.fromRGB(120, 60, 110), blood = Color3.fromRGB(180, 30, 50), ice = Color3.fromRGB(160, 220, 255),
		green = Color3.fromRGB(110, 220, 110), steel = Color3.fromRGB(200, 204, 214), gold = Color3.fromRGB(255, 214, 90),
		ember = Color3.fromRGB(255, 120, 40), pale = Color3.fromRGB(200, 210, 235), purple = Color3.fromRGB(170, 120, 255),
		bone = Color3.fromRGB(220, 210, 190), gray = Color3.fromRGB(170, 170, 176), white = Color3.fromRGB(235, 238, 245),
		sand = Color3.fromRGB(255, 220, 130), holy = Color3.fromRGB(255, 246, 210),
	}
	local function front(ctx, d: number): Vector3
		return ctx.root.Position + ctx.aim * d
	end
	local function aimed(ctx, d: number): Vector3
		if ctx.point and (ctx.point - ctx.root.Position).Magnitude < d * 1.6 then
			return ctx.point
		end
		return front(ctx, d)
	end
	local function target(ctx, r: number)
		local rec = api.nearestMonster(ctx.root.Position + ctx.aim * 4, r)
		if not rec then
			api.notify(ctx.player, "대상 없음")
		end
		return rec
	end
	local function maxHp(ctx): number
		local _, hum = api.getChar(ctx.player)
		return if hum then hum.MaxHealth else ctx.stats.maxHp
	end
	local function healPct(ctx, pct: number)
		api.healOverTime(ctx, maxHp(ctx) * pct, 1)
	end
	local function eCircle(ctx, center: Vector3, r: number, mult: number, color: Color3, element: string?, onHit: ((any) -> ())?)
		burst(center - Vector3.new(0, 2, 0), r, color, 0.45)
		local n = 0
		for _, rec in api.inRadius(center, r) do
			n += 1
			api.hit(ctx, rec, mult, if element then { element = element } else nil)
			if onHit and not rec.dead then
				onHit(rec)
			end
		end
		return n
	end
	local function eCone(ctx, range: number, half: number, mult: number, color: Color3, element: string?, onHit: ((any) -> ())?)
		api.fx({ t = "slash", pos = ctx.root.Position, dir = ctx.aim, big = true, color = color, range = range })
		local n = 0
		for _, rec in api.inCone(ctx.root.Position, ctx.aim, range, half) do
			n += 1
			api.hit(ctx, rec, mult, if element then { element = element } else nil)
			if onHit and not rec.dead then
				onHit(rec)
			end
		end
		return n
	end
	local function shot(ctx, mult: number, o)
		api.launch(ctx.root.Position + Vector3.new(0, 1, 0), o.dir or ctx.aim, {
			speed = o.speed or 100, range = o.range or 36, radius = o.radius or 1.2,
			size = o.size or Vector3.new(0.6, 0.6, 1.8), shape = Enum.PartType.Block, color = o.color, pierce = o.pierce,
			onHit = function(rec)
				api.hit(ctx, rec, mult, if o.element then { element = o.element } else nil)
				if o.onHit and not rec.dead then
					o.onHit(rec)
				end
			end,
		})
	end
	local function leapTo(ctx, rec, mult: number, color: Color3, onHit: ((any) -> ())?)
		local to = rec.root.Position - ctx.root.Position
		local dir = api.flat(to)
		local dist = math.max(0, Vector3.new(to.X, 0, to.Z).Magnitude - rec.def.radius - 1.5)
		api.dash(ctx, dir, dist, 0.2, nil)
		task.delay(0.2, function()
			if not rec.dead then
				api.fx({ t = "slash", pos = rec.root.Position, dir = dir, big = true, color = color, range = 4 })
				api.hit(ctx, rec, mult)
				if onHit and not rec.dead then
					onHit(rec)
				end
			end
		end)
	end
	-- 나를 따라다니는 오오라 / 한자리 장판: interval 초마다 onTick(rec)
	local function aura(ctx, r: number, duration: number, interval: number, color: Color3, follow: boolean, onTick: (any) -> ())
		local fixed = ctx.root.Position
		api.fx({ t = "zone", pos = fixed - Vector3.new(0, 2.5, 0), r = r, color = color, hold = if follow then 0.6 else duration, dur = 0.3 })
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < duration and ctx.player.Parent do
				local c = fixed
				if follow then
					local _, _, root = api.getChar(ctx.player)
					if not root then
						return
					end
					c = root.Position
				end
				for _, rec in api.inRadius(c, r) do
					onTick(rec)
				end
				task.wait(interval)
			end
		end)
	end
	local function knock(ctx, rec, dist: number)
		if not rec.def.knockImmune then
			api.knockback(rec, api.flat(rec.root.Position - ctx.root.Position), dist, 0.3)
		end
	end
	local function fearAround(ctx, r: number, dur: number, color: Color3)
		burst(ctx.root.Position, r, color, 0.5)
		for _, rec in api.inRadius(ctx.root.Position, r) do
			api.applyFear(rec, dur, ctx.root.Position)
		end
	end
	local function lineHit(ctx, len: number, width: number, mult: number, color: Color3, element: string?)
		local a = ctx.root.Position
		local b = a + ctx.aim * len
		api.fx({ t = "beam", a = a, b = b, w = width, h = width, color = color, hold = 0.1, dur = 0.3 })
		local seen = {}
		for d = 2, len, 2 do
			for _, rec in api.inRadius(a + ctx.aim * d, width) do
				if not seen[rec] then
					seen[rec] = true
					api.hit(ctx, rec, mult, if element then { element = element } else nil)
				end
			end
		end
	end

	-- 수호자
	S.E_Blatter_1 = function(ctx) -- 원한
		aura(ctx, 12, 10, 0.5, RC.dark, true, function(rec)
			api.hit(ctx, rec, 0.25, { element = "dark" })
			if not rec.dead then
				api.applySlow(rec, 0.8, 0.6)
			end
		end)
	end
	S.E_Blatter_2 = function(ctx) -- 저주의 돌격
		charge(ctx, 14, 0.25, 2.6, 10, RC.dark)
	end
	S.E_Camborimer_1 = function(ctx) -- 제물 각인(원작 이름): 붉은 문신을 새긴 제물 수만큼 강해진다
		local n = 0
		for _, rec in api.inRadius(ctx.root.Position, 10) do
			if n >= 3 then
				break
			end
			n += 1
			burst(rec.root.Position, 2.5, RC.blood, 0.4)
			api.hit(ctx, rec, 1.2, { element = "dark" })
		end
		if n == 0 then
			api.notify(ctx.player, "대상 없음")
			return false
		end
		api.buffAtk(ctx.player, 0.08 * n, 8)
	end
	S.E_Camborimer_2 = function(ctx) -- 영생자(원작 이름)
		api.healOverTime(ctx, maxHp(ctx) * 0.2 / 6, 6)
		api.addDr(ctx.player, "Undying", 0.2, 6)
		burst(ctx.root.Position, 4, RC.blood, 0.5)
	end
	S.E_Camborimer_3 = function(ctx) -- 피의 주인(원작 이름)
		local n = eCircle(ctx, ctx.root.Position, 10, 2.2, RC.blood, "dark")
		if n > 0 then
			healPct(ctx, 0.03 * n)
		end
	end
	S.E_Kirdui_1 = function(ctx) -- 휘두르기(원작: 오우거)
		eCone(ctx, 10, 75, 3.0, RC.gray, nil, function(rec)
			knock(ctx, rec, 10)
		end)
	end
	S.E_Kirdui_2 = function(ctx) -- 검은 포효
		fearAround(ctx, 9, 2, RC.dark)
	end
	S.E_KingSlime_1 = function(ctx) -- 내려앉기
		eCircle(ctx, ctx.root.Position, 8, 2.2, RC.green, nil, function(rec)
			api.applyStun(rec, 0.8)
		end)
	end
	S.E_KingSlime_2 = function(ctx) -- 분열
		shadowAllies(ctx, 2, 8, 0.5, RC.green)
	end
	S.E_Ildium_1 = function(ctx) -- 강철화
		api.addDr(ctx.player, "IronSkin", 0.5, 6)
		burst(ctx.root.Position, 4, RC.steel, 0.5)
	end
	S.E_Ildium_2 = function(ctx) -- 회전 베기
		eCircle(ctx, ctx.root.Position, 7, 2.4, RC.steel, nil)
	end
	S.E_GunBoss_1 = function(ctx) -- 난사
		for k = -2, 2 do
			shot(ctx, 0.9, { dir = CFrame.Angles(0, math.rad(k * 10), 0) * ctx.aim, speed = 150, range = 34, color = RC.sand })
		end
	end
	S.E_GunBoss_2 = function(ctx) -- 저격
		shot(ctx, 4.0, { speed = 180, range = 60, pierce = true, size = Vector3.new(0.4, 0.4, 3), color = RC.sand })
	end
	S.E_DoomKnight_1 = function(ctx) -- 종복(원작): 혼령마
		shadowAllies(ctx, 1, 15, 1.2, RC.pale)
	end
	S.E_DoomKnight_2 = function(ctx) -- 기사의 돌격
		charge(ctx, 16, 0.3, 2.8, 12, RC.pale)
	end
	S.E_Kalpion_1 = function(ctx) -- 황금 독니
		local rec = target(ctx, 14)
		if not rec then
			return false
		end
		leapTo(ctx, rec, 3.2, RC.gold, function(r)
			api.applyPoison(r, ctx.player, ctx.stats.atk * 0.25, 5)
		end)
	end
	S.E_Kalpion_2 = function(ctx) -- 황금 비
		local c = aimed(ctx, 12)
		for _ = 1, 6 do
			local at = c + Vector3.new(math.random(-8, 8), 0, math.random(-8, 8))
			api.fx({ t = "zone", pos = at - Vector3.new(0, 2.5, 0), r = 3, color = RC.gold, hold = 0.7, dur = 0.2 })
			task.delay(0.7, function()
				eCircle(ctx, at, 3, 1.6, RC.gold, nil)
			end)
		end
	end
	S.E_Doppel_1 = function(ctx) -- 바꿔치기
		shadowAllies(ctx, 1, 8, 0.7, RC.purple)
		api.dash(ctx, -api.flat(ctx.aim), 10, 0.2, nil)
	end
	S.E_Doppel_2 = function(ctx) -- 결정화
		api.addDr(ctx.player, "Crystal", 0.9, 3)
		burst(ctx.root.Position, 4, Color3.fromRGB(220, 220, 240), 0.6)
	end
	S.E_Pianil_1 = function(ctx) -- 재의 낙인
		local rec = target(ctx, 16)
		if not rec then
			return false
		end
		rec.vuln = { untilT = os.clock() + 8, v = 0.15 }
		api.applyBurn(rec, ctx.player, ctx.stats.atk * 0.2, 8)
		burst(rec.root.Position, 2.5, Color3.fromRGB(160, 150, 140), 0.5)
	end
	S.E_Pianil_2 = function(ctx) -- 잿불의 종
		shadowAllies(ctx, 2, 12, 0.8, RC.ember)
	end
	S.E_Herja_1 = function(ctx) -- 파동 연결
		local rec = target(ctx, 14)
		if not rec then
			return false
		end
		api.hit(ctx, rec, 3.2)
		for _, other in api.inRadius(rec.root.Position, 12) do
			if other ~= rec and not other.dead then
				api.fx({ t = "beam", a = rec.root.Position, b = other.root.Position, w = 0.4, h = 0.4, color = RC.purple, hold = 0.1, dur = 0.3 })
				api.hit(ctx, other, 3.2)
				break
			end
		end
	end
	S.E_Herja_2 = function(ctx) -- 외눈의 시선
		lineHit(ctx, 28, 3, 2.8, RC.purple, nil)
	end
	S.E_Hausiel_1 = function(ctx) -- 방어체계
		task.spawn(function()
			for _ = 1, 10 do
				local _, _, root = api.getChar(ctx.player)
				if not root then
					return
				end
				local list = api.inRadius(root.Position, 18)
				if #list > 0 then
					local rec = list[math.random(#list)]
					api.fx({ t = "beam", a = rec.root.Position + Vector3.new(0, 24, 0), b = rec.root.Position, w = 0.6, h = 0.6, color = RC.purple, hold = 0.05, dur = 0.25 })
					api.hit(ctx, rec, 1.0)
				end
				task.wait(1)
			end
		end)
	end
	S.E_Mortis_1 = function(ctx) -- 꿈의 왕국
		aura(ctx, 14, 12, 0.5, RC.purple, false, function(rec)
			api.hit(ctx, rec, 0.3, { element = "dark" })
			if not rec.dead then
				api.applySlow(rec, 0.6, 0.6)
			end
		end)
	end
	S.E_Balantis_1 = function(ctx) -- 일식
		eCircle(ctx, ctx.root.Position, 16, 3.0, Color3.fromRGB(40, 20, 40), "dark", function(rec)
			api.applyFear(rec, 2, ctx.root.Position)
		end)
	end
	S.E_Balantis_2 = function(ctx) -- 부정 물질
		aura(ctx, 14, 6, 0.5, Color3.fromRGB(60, 20, 60), false, function(rec)
			api.hit(ctx, rec, 0.7, { element = "fire" })
		end)
	end
	S.E_Balantis_3 = function(ctx) -- 쇄국
		aura(ctx, 12, 10, 0.5, Color3.fromRGB(80, 60, 90), true, function(rec)
			api.applySlow(rec, 0.5, 0.6)
			rec.vuln = { untilT = os.clock() + 0.6, v = 0.15 }
		end)
	end
	S.E_Balantis_4 = function(ctx) -- 미래 확정
		api.buffAtk(ctx.player, 0.4, 8)
		api.addDr(ctx.player, "FutureFixed", 0.3, 8)
		burst(ctx.root.Position, 5, Color3.fromRGB(60, 40, 70), 0.6)
	end
	S.E_Gachabon_1 = function(ctx) -- 뼈 폭풍
		eCircle(ctx, ctx.root.Position, 9, 2.6, RC.bone, nil)
	end
	S.E_Gachabon_2 = function(ctx) -- 위험부담(원작): 8초 받는 피해 2배, 그동안 [확률적 보복] 반사 50%
		api.addDr(ctx.player, "RiskTaking", -1, 8)
		ctx.st.riskUntil = os.clock() + 8
		burst(ctx.root.Position, 4, RC.bone, 0.5)
	end

	-- 잡몹
	S.E_BoneKnight_1 = function(ctx) -- 생기 흡수(원작)
		local n = eCone(ctx, 6, 50, 2.0, RC.white, nil)
		if n > 0 then
			healPct(ctx, 0.03 * n)
		end
	end
	S.E_CorpseGolem_1 = function(ctx) -- 살점폭발(원작)
		eCircle(ctx, ctx.root.Position, 7, 1.8, RC.blood, nil, function(rec)
			api.applyPoison(rec, ctx.player, ctx.stats.atk * 0.2, 4)
		end)
	end
	S.E_IceOrcShaman_1 = function(ctx) -- 강철빙벽(원작)
		api.addDr(ctx.player, "IceWall", 0.4, 6)
		burst(ctx.root.Position, 4, RC.ice, 0.5)
	end
	S.E_Yeti_1 = function(ctx) -- 서리 할퀴기(설계 — [오한]은 원작대로 패시브로 옮김)
		eCone(ctx, 6, 50, 2.0, RC.ice, "frost", function(rec)
			api.applySlow(rec, 0.6, 2)
		end)
	end
	S.E_Katumba_1 = function(ctx) -- 설원의 포효
		eCircle(ctx, ctx.root.Position, 9, 1.6, RC.ice, "frost", function(rec)
			api.applyRoot(rec, 1)
		end)
	end
	S.E_GoblinBomber_1 = function(ctx) -- 폭탄 던지기
		local c = aimed(ctx, 10)
		api.fx({ t = "zone", pos = c - Vector3.new(0, 2.5, 0), r = 6, color = RC.ember, hold = 0.5, dur = 0.2 })
		task.delay(0.5, function()
			eCircle(ctx, c, 6, 2.2, RC.ember, "fire")
		end)
	end
	S.E_KoboldGunner_1 = function(ctx) -- 속사
		task.spawn(function()
			for _ = 1, 3 do
				shot(ctx, 0.8, { speed = 150, range = 34, color = RC.sand })
				task.wait(0.12)
			end
		end)
	end
	S.E_CannonGolem_1 = function(ctx) -- 포격
		local c = aimed(ctx, 16)
		api.fx({ t = "zone", pos = c - Vector3.new(0, 2.5, 0), r = 7, color = RC.gray, hold = 1, dur = 0.2 })
		task.delay(1, function()
			eCircle(ctx, c, 7, 2.5, RC.gray, nil)
		end)
	end
	S.E_WhiteArmorGuard_1 = function(ctx) -- 백갑 내려찍기
		eCircle(ctx, front(ctx, 5), 6, 2.3, RC.white, nil, function(rec)
			api.applyStun(rec, 1)
		end)
	end
	S.E_GreenArmorScout_1 = function(ctx) -- 탐사 돌진
		charge(ctx, 16, 0.25, 2.2, 0, RC.green)
	end
	S.E_SilverProphet_1 = function(ctx) -- 예언
		fearAround(ctx, 10, 2, RC.white)
	end
	S.E_BlueWhiteJudge_1 = function(ctx) -- 심판의 화살
		shot(ctx, 3.0, { speed = 140, range = 50, pierce = true, color = Color3.fromRGB(170, 200, 250) })
	end
	S.E_Manticore_1 = function(ctx) -- 가시 꼬리
		shot(ctx, 2.5, { speed = 110, range = 34, color = Color3.fromRGB(150, 220, 90), element = "poison", onHit = function(rec)
			api.applyPoison(rec, ctx.player, ctx.stats.atk * 0.25, 4)
		end })
	end
	S.E_Manticore_2 = function(ctx) -- 도약(원작 이름)
		local rec = target(ctx, 16)
		if not rec then
			return false
		end
		local to = rec.root.Position - ctx.root.Position
		local land = rec.root.Position
		api.dash(ctx, api.flat(to), math.max(0, Vector3.new(to.X, 0, to.Z).Magnitude - rec.def.radius - 1.5), 0.2, nil)
		task.delay(0.22, function()
			if ctx.player.Parent then
				eCircle(ctx, land, 5, 2.4, Color3.fromRGB(220, 170, 90), nil)
			end
		end)
	end
	S.E_Bicorn_1 = function(ctx) -- 이각 돌진
		charge(ctx, 18, 0.3, 2.6, 10, Color3.fromRGB(90, 80, 100))
	end
	S.E_Kulbes_1 = function(ctx) -- 그림자 물기
		local rec = target(ctx, 14)
		if not rec then
			return false
		end
		leapTo(ctx, rec, 2.6, RC.purple, function(r)
			api.applyBleed(r, ctx.player, ctx.stats.atk * 0.25, 4)
		end)
	end
	S.E_Humerite_1 = function(ctx) -- 모방
		shadowAllies(ctx, 1, 8, 0.8, RC.gray)
	end
	S.E_Illumanica_1 = function(ctx) -- 검붉은 샘
		eCircle(ctx, ctx.root.Position, 9, 2.2, RC.blood, nil)
		healPct(ctx, 0.1)
	end
	S.E_Illumanica_2 = function(ctx) -- 촉수
		lineHit(ctx, 10, 2.5, 2.5, RC.blood, nil)
	end
	S.E_BalantisMage_1 = function(ctx) -- 빙결 화살
		shot(ctx, 2.8, { speed = 90, range = 40, color = RC.ice, element = "frost", onHit = function(rec)
			api.applySlow(rec, 0.6, 2)
		end })
	end
	S.E_BalantisCourtKnight_1 = function(ctx) -- 궁정 검술
		eCone(ctx, 7, 50, 3.0, RC.white, nil)
	end
	S.E_BalantisCourtKnight_2 = function(ctx) -- 수호의 맹세
		api.addDr(ctx.player, "CourtOath", 0.35, 6)
		burst(ctx.root.Position, 4, RC.white, 0.5)
	end
	S.E_BalantisKnight_1 = function(ctx) -- 기사 돌격
		charge(ctx, 14, 0.25, 2.2, 6, RC.gray)
	end
	S.E_IceMass_1 = function(ctx) -- 빙괴 낙하
		local c = aimed(ctx, 10)
		api.fx({ t = "zone", pos = c - Vector3.new(0, 2.5, 0), r = 7, color = RC.ice, hold = 0.8, dur = 0.2 })
		task.delay(0.8, function()
			eCircle(ctx, c, 7, 2.4, RC.ice, "frost", function(rec)
				api.applyFreeze(rec, 1)
			end)
		end)
	end
	S.E_FrozenMimic_1 = function(ctx) -- 덥석
		eCone(ctx, 5, 50, 2.6, RC.ice, nil, function(rec)
			api.applyRoot(rec, 1.5)
		end)
	end
	S.E_GoldGolem_1 = function(ctx) -- 황금 주먹
		eCircle(ctx, front(ctx, 4), 5, 2.6, RC.gold, nil, function(rec)
			api.applyStun(rec, 1)
		end)
	end
	S.E_GoldScarab_1 = function(ctx) -- 굴러 들이받기
		charge(ctx, 12, 0.22, 2.0, 4, RC.gold)
	end
	S.E_IronCavalry_1 = function(ctx) -- 철기 돌격
		charge(ctx, 16, 0.25, 2.2, 6, RC.steel)
	end
	S.E_IronLizardman_1 = function(ctx) -- 철갑 할퀴기
		eCone(ctx, 5, 50, 2.0, RC.steel, nil)
	end
	S.E_GuardianEye_1 = function(ctx) -- 응시 광선
		shot(ctx, 1.6, { speed = 120, range = 36, color = RC.sand })
	end
	S.E_Owlbear_1 = function(ctx) -- 할퀴기
		eCone(ctx, 5, 50, 1.8, Color3.fromRGB(170, 130, 90), nil)
	end
	S.E_IceGolem_1 = function(ctx) -- 둔화 오러
		aura(ctx, 9, 8, 0.5, RC.ice, true, function(rec)
			api.applySlow(rec, 0.7, 0.6)
		end)
	end
	S.E_FrostWolf_1 = function(ctx) -- 서리 물기
		local rec = target(ctx, 10)
		if not rec then
			return false
		end
		burst(rec.root.Position, 2, RC.ice, 0.4)
		api.hit(ctx, rec, 1.5, { element = "frost" })
		api.applySlow(rec, 0.7, 1.5)
	end
	S.E_Mummy_1 = function(ctx) -- 붕대 휘감기
		local rec = target(ctx, 12)
		if not rec then
			return false
		end
		burst(rec.root.Position, 2, Color3.fromRGB(210, 196, 160), 0.4)
		api.hit(ctx, rec, 1.0)
		api.applyRoot(rec, 1.5)
	end
	S.E_GoblinMiner_1 = function(ctx) -- 곡괭이질
		eCircle(ctx, front(ctx, 3), 4, 2.0, Color3.fromRGB(150, 130, 90), nil)
	end
	S.E_MineralSlime_1 = function(ctx) -- 산성 점액
		shot(ctx, 1.5, { speed = 80, range = 30, color = RC.green, element = "poison", onHit = function(rec)
			api.applyPoison(rec, ctx.player, ctx.stats.atk * 0.2, 3)
		end })
	end
	S.E_GargoyleStatue_1 = function(ctx) -- 악의 소리
		eCircle(ctx, ctx.root.Position, 8, 1.2, RC.gray, nil, function(rec)
			api.applyFear(rec, 1.5, ctx.root.Position)
		end)
	end
	S.E_CopperGolem_1 = function(ctx) -- 구리 주먹
		eCircle(ctx, front(ctx, 4), 5, 2.2, Color3.fromRGB(184, 115, 51), nil)
	end
	S.E_HobgoblinMiner_1 = function(ctx) -- 대곡괭이 내려찍기
		eCircle(ctx, front(ctx, 4), 6, 2.4, Color3.fromRGB(150, 130, 90), nil, function(rec)
			api.applyStun(rec, 0.8)
		end)
	end
	S.E_Buriedan_1 = function(ctx) -- 묻힌 자의 도끼
		eCone(ctx, 5, 50, 1.7, RC.dark, nil)
	end
	S.E_SpiritHorse_1 = function(ctx) -- 혼령 질주
		api.speedBuff(ctx.player, 0.35, 6)
		burst(ctx.root.Position, 3, RC.pale, 0.4)
	end
	S.E_RiftLight_1 = function(ctx) -- 빛살
		shot(ctx, 2.6, { speed = 130, range = 44, pierce = true, color = RC.holy, element = "holy" })
	end
	S.E_BalantisFixer_1 = function(ctx) -- 처리
		local rec = target(ctx, 12)
		if not rec then
			return false
		end
		leapTo(ctx, rec, 2.4, RC.dark)
	end

	-- 희귀 보물 자리 · 균열 공용(12-04)
	S.E_Mimic_1 = function(ctx) -- 보물창고
		local DungeonRun = require(script.Parent.DungeonRunService)
		if not DungeonRun.secureLoot(ctx.player) then
			api.notify(ctx.player, "던전 안에서만")
			return false
		end
		burst(ctx.root.Position, 3, Color3.fromRGB(200, 160, 90), 0.5)
		api.notify(ctx.player, "보물창고 · 지금까지 주운 것을 넣었다")
	end
	S.E_Imp_1 = function(ctx) -- 불씨
		shot(ctx, 1.8, { speed = 90, range = 36, color = RC.ember, element = "fire" })
	end
	return S
end
