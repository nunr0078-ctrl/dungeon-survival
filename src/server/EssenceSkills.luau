-- 정수 액티브 구현 (Config/Essences.luau 의 actives 와 같은 id·설명). Skills.luau 와 같은 틀:
-- 각 함수는 ctx(player, st, char, root, aim, point, skill, stats, rankMult)를 받고, false 를 돌려주면 발동 안 함.
local Workspace = game:GetService("Workspace")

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

	S.E_Tarunbas_2 = function(ctx) -- 빙결 포효: 주변 8m 냉기 100% + 1초 속박
		local pos = ctx.root.Position
		api.fx({ t = "disc", pos = pos, r = 8, color = Color3.fromRGB(140, 210, 255), dur = 0.5 })
		for _, rec in api.inRadius(pos, 8) do
			api.hit(ctx, rec, 1.0, { element = "frost" })
			api.applyRoot(rec, 1)
		end
	end

	return S
end
