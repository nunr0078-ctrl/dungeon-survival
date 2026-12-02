-- 업적: 조건을 감시하다가 처음 한 번 달성하면 영구 스탯을 주고 원작식 로그를 띄운다.
-- 예: 「[업적 달성] 생명력이 2% 이하로 하락」 → 「정신력이 영구적으로 +1 상승」
-- 지금 감시하는 것: 생명력 2%·0.1% 이하 생존, 기력 5% 이하, 몬스터 처치(3·1등급, 정예, 균열 수호자).
-- 나머지(층 도달·PvP·파티·계층군주 등)는 그 시스템을 만들 때 AchievementService.unlock(player, id)를 부르면 된다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Achievements = require(ReplicatedStorage.Shared.Config.Achievements)
local Stats = require(ReplicatedStorage.Shared.Config.Stats)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)

local AchievementService = {}

function AchievementService.has(player: Player, id: string): boolean
	local d = PlayerData.get(player)
	return d ~= nil and d.ach[id] ~= nil
end

function AchievementService.unlock(player: Player, id: string)
	local a = Achievements.list[id]
	local d = PlayerData.get(player)
	if not a or not d or d.ach[id] or d.job == "" then
		return
	end
	PlayerData.update(player, function(data)
		data.ach[id] = os.time()
		for sid, v in a.reward do
			data.stats.ach[sid] = (data.stats.ach[sid] or 0) + v
		end
	end)
	PlayerData.bumpStats(player)
	Remotes.Notify:FireClient(player, "[업적 달성] " .. a.text, "reward")
	for sid, v in a.reward do
		local s = Stats.list[sid]
		Remotes.Notify:FireClient(player, string.format("%s 수치가 영구적으로 %+d 상승", s and s.name or sid, v), "reward")
	end
	task.spawn(PlayerData.save, player)
end

-- 맞은 뒤 살아 있을 때 체력 비율
function AchievementService.checkHp(player: Player, ratio: number)
	if ratio <= 0.001 then
		AchievementService.unlock(player, "hp2")
		AchievementService.unlock(player, "hp01")
	elseif ratio <= 0.02 then
		AchievementService.unlock(player, "hp2")
	end
end

-- 몬스터 처치(피해를 준 모두)
function AchievementService.onKill(rec, damagers: { [Player]: number })
	local def = rec.def
	if def.dummy then
		return
	end
	for player, dmg in damagers do
		if player.Parent and dmg > 0 then
			if (def.grade or 9) <= 3 then
				AchievementService.unlock(player, "grade3")
			end
			if def.grade == 1 then
				AchievementService.unlock(player, "grade1")
			end
			if def.rank == "elite" then
				AchievementService.unlock(player, "firstElite")
			elseif def.rank == "guardian" then
				AchievementService.unlock(player, "firstGuardian")
			end
		end
	end
end

function AchievementService.start(MonsterService)
	table.insert(MonsterService.killListeners, AchievementService.onKill)
end

return AchievementService
