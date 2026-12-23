-- 업적: 조건을 감시하다가 처음 한 번 달성하면 영구 스탯을 주고 원작식 로그를 띄운다.
-- 예: 「[업적 달성] 생명력이 2% 이하로 하락」 → 「정신력이 영구적으로 +1 상승」
-- 지금 감시하는 것: 생명력 2%·0.1% 이하 생존, 기력 5% 이하, 몬스터 처치(3·1등급, 정예, 균열 수호자), 파티원 사망·부활(12-11).
-- 나머지(층 도달·PvP·파티·계층군주 등)는 그 시스템을 만들 때 AchievementService.unlock(player, id)를 부르면 된다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Achievements = require(ReplicatedStorage.Shared.Config.Achievements)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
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
		require(script.Parent.MainQuestService).markFresh(data, "ach_" .. id) -- 퀘스트 창 업적 탭에서 밝혀지는 모습
		for sid, v in a.reward do
			data.stats.ach[sid] = (data.stats.ach[sid] or 0) + v
		end
	end)
	PlayerData.bumpStats(player)
	Remotes.Notify:FireClient(player, "[업적 달성] " .. a.text, "reward")
	require(script.Parent.MainQuestService).publish(player)
	for sid, v in a.reward do
		local s = Stats.list[sid]
		Remotes.Notify:FireClient(player, string.format("%s 수치가 영구적으로 %+d 상승", s and s.name or sid, v), "reward")
	end
	task.spawn(PlayerData.save, player)
end

-- 신화적인 발견(12-10): 발견 대상(Achievements.MYTH)을 처음 보면 원작 로그 + 발견 수만큼 myth1~3
local function mythFound(d): { [string]: number }
	local found = {}
	for k, t in d.myth or {} do
		found[k] = t
	end
	for old, k in Achievements.MYTH_LEGACY do
		if d.ach[old] and not found[k] then
			found[k] = d.ach[old]
		end
	end
	return found
end

function AchievementService.myth(player: Player, key: string)
	local d = PlayerData.get(player)
	if not d or d.job == "" or not Achievements.MYTH[key] then
		return
	end
	local found = mythFound(d)
	if found[key] then
		return
	end
	local n = 1
	for _ in found do
		n += 1
	end
	PlayerData.update(player, function(data)
		data.myth = data.myth or {}
		data.myth[key] = os.time()
	end)
	Remotes.Notify:FireClient(player, Achievements.MYTH_LOG, "reward")
	local id = Achievements.MYTH_STEPS[n]
	if id then
		AchievementService.unlock(player, id)
	else
		task.spawn(PlayerData.save, player)
	end
end

-- 예전 「푸른 알 목격」·「원시 정령 목격」 업적을 받은 사람: 발견으로 옮기고 그 수만큼 myth 를 받은 걸로(영혼력은 이미 받음)
local function migrateMyth(player: Player)
	local d = PlayerData.get(player)
	if not d then
		return
	end
	local legacy = false
	for old in Achievements.MYTH_LEGACY do
		if d.ach[old] then
			legacy = true
		end
	end
	if not legacy then
		return
	end
	PlayerData.update(player, function(data)
		local found = mythFound(data)
		data.myth = data.myth or {}
		local n = 0
		for k, t in found do
			data.myth[k] = data.myth[k] or t
			n += 1
		end
		for i = 1, math.min(n, #Achievements.MYTH_STEPS) do
			local id = Achievements.MYTH_STEPS[i]
			data.ach[id] = data.ach[id] or os.time()
		end
		for old in Achievements.MYTH_LEGACY do
			data.ach[old] = nil
		end
	end)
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

-- 업적 3차(12-11): 파티원이 실제로 죽으면 같은 판의 다른 파티원 모두 「처음으로 파티원이 사망」,
--   쓰러졌다가 같은 파티원이 일으켜 세우면 「쓰러졌다가 파티원 부활로 살아남음」
--   (DungeonRun·PartyService 는 서로 require 가 돌지 않게 Main 에서 넘겨받음)
function AchievementService.start(MonsterService, DungeonRun, PartyService)
	table.insert(MonsterService.killListeners, AchievementService.onKill)
	if DungeonRun and PartyService then
		table.insert(DungeonRun.deathListeners, function(victim: Player)
			local party = PartyService.partyOf(victim)
			if not party then
				return
			end
			for _, uid in party.members do
				local p = Players:GetPlayerByUserId(uid)
				if p and p ~= victim and DungeonRun.inRun(p) then
					AchievementService.unlock(p, "partyDeath")
				end
			end
		end)
		table.insert(DungeonRun.reviveListeners, function(player: Player, by: Player?)
			if by and by ~= player and PartyService.sameParty(player, by) then
				AchievementService.unlock(player, "revived")
			end
		end)
	end
	PlayerData.onLoaded(function(player)
		migrateMyth(player)
		local d = PlayerData.get(player)
		if d and (d.level or 1) >= Progression.MAX_LEVEL then
			AchievementService.unlock(player, "lv100") -- 이미 Lv 100 인 사람(업적 4차가 생기기 전)
		end
	end)
end

return AchievementService
