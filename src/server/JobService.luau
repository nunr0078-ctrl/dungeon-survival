-- 직업 선택: 처음 한 번만 고를 수 있다(이후 변경은 직업 초기화권). 고르면 Lv 1 스킬을 1랭크 배우고 스킬 바 1번에 넣는다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)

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
		local starter = Jobs.starterSkill(jobId)
		PlayerData.update(player, function(d)
			d.job = jobId
			if starter then
				d.skills[starter.id] = 1
				d.skillBar[1] = starter.id
			end
		end)
		player:SetAttribute("RaceJustRolled", nil)
		Remotes.Notify:FireClient(player, Jobs.list[jobId].name .. "(으)로 모험을 시작합니다!")
		PlayerData.save(player)
	end)
end

return JobService
