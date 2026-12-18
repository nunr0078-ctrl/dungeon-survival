-- 직업 선택: 처음 한 번만 고를 수 있다(이후 변경은 직업 초기화권). 고르면 Lv 1 스킬을 1랭크 배우고 스킬 바 1번에 넣는다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Essences = require(ReplicatedStorage.Shared.Config.Essences)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local QuestService = require(script.Parent.QuestService)
local GuildService = require(script.Parent.GuildService)

local JobService = {}

function JobService.start()
	Remotes.ChooseJob.OnServerEvent:Connect(function(player: Player, jobId: any)
		if type(jobId) ~= "string" or not Jobs.list[jobId] then
			return
		end
		local data = PlayerData.get(player)
		if not data or data.job ~= "" or data.race == "" then
			return
		end
		-- 12-16 밤 사용자: 전직 때 첫 스킬을 자동으로 배우지 않는다 — 튜토리얼 「스킬 창에서 스킬 배우기」에서 직접 골라 배우고 「스킬 바에 넣기」로 넣는다
		PlayerData.update(player, function(d)
			d.job = jobId
		end)
		player:SetAttribute("RaceJustRolled", nil)
		QuestService.startBeginner(player) -- 전직하면 바로 초보자 퀘스트 시작
		Remotes.Notify:FireClient(player, "전직 · " .. Jobs.list[jobId].name, "reward")
		-- 12-19 직업 초기화 뒤 새 직업: 못 드는 무기·방패는 내려서 가방으로(순환 require 피하려고 여기서 부름)
		local dropped = require(script.Parent.EquipmentService).settleHandsFor(player)
		if dropped > 0 then
			Remotes.Notify:FireClient(player, "이 직업이 못 드는 무기는 가방에 넣었다", "info")
		end
		PlayerData.save(player)
	end)

	-- 직업 초기화: 자기 직업 교관 앞에서 직업 초기화권 1장 → 직업·배운 스킬·스킬 바 비움(레벨·골드·퀘스트 기록은 그대로)
	Remotes.ResetJob.OnServerEvent:Connect(function(player: Player)
		local data = PlayerData.get(player)
		if not data or data.job == "" or (data.items.job_reset_ticket or 0) < 1 then
			return
		end
		if not GuildService.isNear(player, data.job) then
			return
		end
		PlayerData.update(player, function(d)
			d.items.job_reset_ticket -= 1
			d.job = ""
			d.skills = {}
			local bar = {} -- 정수 액티브는 직업과 상관없으니 그대로 둔다
			for i = 1, Progression.SKILL_BAR_SLOTS do
				if d.skillBar[i] and Essences.getActive(d.skillBar[i]) then
					bar[i] = d.skillBar[i]
				end
			end
			d.skillBar = bar
		end)
		Remotes.Notify:FireClient(player, "직업 초기화", "info")
		QuestService.finishOnReset(player) -- 12-17: 다시 전직해도 튜토리얼 안 나오게
		PlayerData.save(player)
	end)
end

return JobService
