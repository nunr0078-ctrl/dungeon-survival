-- 스킬 구현 (Lv 1·3·6 해금 스킬, 직업당 3개 / 12개). 값은 Jobs.luau 의 설명과 같게 맞췄다.
-- 각 함수는 ctx 를 받는다. false 를 돌려주면 「발동 안 함」(비용·쿨타임 안 씀).
-- ctx: player, st(전투 상태), char, root, aim(조준 방향), point(조준한 땅 위치), rank, skill, stats, rankMult
local Workspace = game:GetService("Workspace")

return function(api)
	local S = {}

	local function elementFx(pos: Vector3, r: number, color: Color3, dur: number?)
		api.fx({ t = "burst", pos = pos, r = r, color = color, dur = dur or 0.4 })
	end

	---------------------------------------------------------------- 전사
	S.W_Charge = function(ctx) -- 돌진 베기: 앞으로 8m 돌진, 지나간 적에게 180%
		local dir = api.flat(ctx.root.CFrame.LookVector)
		local hit = {}
		api.fx({ t = "slash", pos = ctx.root.Position, dir = dir, big = true, color = Color3.fromRGB(255, 120, 90), range = 8 })
		api.dash(ctx, dir, 8, 0.25, function(pos)
			for _, rec in api.inRadius(pos, 3.5) do
				if not hit[rec] then
					hit[rec] = true
					api.hit(ctx, rec, 1.8)
				end
			end
		end)
	end

	S.W_Taunt = function(ctx) -- 도발의 함성: 반경 10m 적 4초 도발, 받는 피해 -20%
		local now = os.clock()
		for _, rec in api.inRadius(ctx.root.Position, 10) do
			rec.status.taunt = { player = ctx.player, untilT = now + 4 }
			rec.target = ctx.player
		end
		ctx.st.drUntil = now + 4
		ctx.st.dr = 0.2
		api.fx({ t = "disc", pos = ctx.root.Position, r = 10, color = Color3.fromRGB(255, 170, 60), dur = 0.6 })
	end

	S.W_Whirl = function(ctx) -- 회전 베기: 2초간 회전, 반경 5m 초당 120%
		task.spawn(function()
			for _ = 1, 4 do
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
