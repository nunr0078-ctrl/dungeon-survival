-- 스탯창에 보낼 계산 결과: 세부 스탯 합계·출처, 메인 수치, 전투 지수, 전투 수치 요약.
-- 계산은 서버(StatCalc)가 하고 클라이언트는 보여 주기만 한다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StatCalc = require(ReplicatedStorage.Shared.StatCalc)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)

local StatService = {}

local last: { [Player]: number } = {}

function StatService.snapshot(player: Player)
	local d = PlayerData.get(player)
	if not d then
		return nil
	end
	local s = StatCalc.derive(d)
	return {
		totals = s.totals,
		sources = s.sources,
		mains = s.mains,
		power = s.power,
		combat = {
			maxHp = s.maxHp, atk = s.atk, def = s.def, soulMax = s.soulMax, soulRegen = s.soulRegen,
			staminaMax = s.staminaMax, crit = s.crit, physRes = s.physRes, moveSpeed = s.moveSpeed,
		},
	}
end

function StatService.start()
	Remotes.StatsRequest.OnServerEvent:Connect(function(player: Player)
		local now = os.clock()
		if now - (last[player] or 0) < 0.25 then
			return
		end
		last[player] = now
		local snap = StatService.snapshot(player)
		if snap then
			Remotes.StatsSnapshot:FireClient(player, snap)
		end
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
end

return StatService
