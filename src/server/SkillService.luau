-- 스킬 배우기·랭크 올리기(스킬 창이 부름). 12-02 확정 규칙:
--   배우기: 해금 레벨 없음. Progression.LEARN_LEVELS 레벨마다 배울 칸이 하나씩 열리고, 직업 스킬 12개 중 아무거나 1랭크로 배운다
--   랭크:   스킬 포인트(2레벨마다 1)로 1랭크씩, 최대 5랭크. 5랭크에 각성 효과
-- 배운 액티브는 비어 있는 스킬 바 칸에 자동으로 들어간다(칸은 스킬 창에서 자유롭게 바꾼다).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)

local SkillService = {}

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

local function learnedCount(d): number
	local n = 0
	for _, rank in d.skills do
		if rank > 0 then
			n += 1
		end
	end
	return n
end
SkillService.learnedCount = learnedCount

function SkillService.learnLeft(d): number
	return math.max(0, Progression.learnSlots(d.level) - learnedCount(d))
end

function SkillService.pointsLeft(d): number
	return PlayerData.skillPointsLeft(d)
end

function SkillService.learn(player: Player, id: any)
	local d = PlayerData.get(player)
	if not d or type(id) ~= "string" or d.job == "" then
		return
	end
	local skill = Jobs.getSkill(d.job, id)
	if not skill or (d.skills[id] or 0) > 0 then
		return
	end
	if SkillService.learnLeft(d) <= 0 then
		local nextLv = Progression.nextLearnLevel(d.level)
		notify(player, if nextLv then string.format("다음 스킬은 Lv %d에 배울 수 있다", nextLv) else "더 배울 수 있는 칸이 없다", "warn")
		return
	end
	-- 12-23 튜토리얼: 「스킬 바에 넣기」 단계를 없애서 배우면 저절로 들어간다. (예전 12-16: 배우기 단계에서는 바에 저절로 넣지 않는다(다음 단계에서 직접 넣어 보게)
	local cur = require(script.Parent.QuestService).currentStep(player)
	local manual = cur ~= nil and cur.id == "learn"
	if manual and skill.kind ~= "active" then -- 튜토리얼 첫 스킬은 바에 넣어 써 봐야 해서 액티브만(Lv 1엔 칸이 하나뿐)
		notify(player, "첫 스킬은 직접 쓰는 액티브 스킬로 골라라. 패시브는 레벨이 오른 뒤에", "warn")
		return
	end
	PlayerData.update(player, function(data)
		data.skills[id] = 1
		if skill.kind == "active" then
			for i = 1, Progression.SKILL_BAR_SLOTS do
				if (data.skillBar[i] or "") == "" then
					data.skillBar[i] = id
					break
				end
			end
		end
	end)
	notify(player, "[스킬 습득] " .. skill.name, "reward")
	PlayerData.bumpStats(player)
	task.spawn(PlayerData.save, player)
	require(script.Parent.QuestService).progress(player, "skillLearn")
end

function SkillService.rankUp(player: Player, id: any)
	local d = PlayerData.get(player)
	if not d or type(id) ~= "string" or d.job == "" then
		return
	end
	local skill = Jobs.getSkill(d.job, id)
	local rank = d.skills[id] or 0
	if not skill or rank < 1 or rank >= Progression.SKILL_MAX_RANK then
		return
	end
	if PlayerData.skillPointsLeft(d) <= 0 then
		notify(player, "스킬 포인트가 없다", "warn")
		return
	end
	PlayerData.update(player, function(data)
		data.skills[id] = rank + 1
	end)
	notify(player, string.format("[랭크 업] %s %d → %d", skill.name, rank, rank + 1), "reward")
	if rank + 1 >= Progression.SKILL_MAX_RANK and skill.awaken then
		notify(player, "[각성] " .. skill.awaken, "reward")
	end
	PlayerData.bumpStats(player)
	task.spawn(PlayerData.save, player)
	require(script.Parent.QuestService).progress(player, "skillLearn") -- 이미 다 배운 사람은 랭크 올리기로도 넘어간다
end

function SkillService.start()
	Remotes.SkillAction.OnServerEvent:Connect(function(player: Player, action: any, id: any)
		if action == "learn" then
			SkillService.learn(player, id)
		elseif action == "rankup" then
			SkillService.rankUp(player, id)
		end
	end)
end

return SkillService
