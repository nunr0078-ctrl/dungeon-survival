-- 코드 입력: 계정당 코드마다 한 번씩 보상. 코드 목록은 서버에만 있어서 클라이언트가 볼 수 없다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)

-- 코드 = { 보상, expires = 만료 시각(os.time, 없으면 무기한) }  ※ 출시 전에 실제 코드로 바꾼다
local CODES = {
	OPENDUNGEON = { raceRerolls = 2 },
	SURVIVE = { raceRerolls = 1 },
}

local CodeService = {}

local function normalize(text: string): string
	return string.upper((string.gsub(text, "%s", "")))
end

function CodeService.start()
	local last: { [Player]: number } = {}
	Remotes.RedeemCode.OnServerEvent:Connect(function(player: Player, text: any)
		if type(text) ~= "string" or #text > 40 then
			return
		end
		if os.clock() - (last[player] or 0) < 1 then
			return
		end
		last[player] = os.clock()

		local code = normalize(text)
		local reward = CODES[code]
		local data = PlayerData.get(player)
		if not data then
			return
		end
		if not reward or (reward.expires and os.time() > reward.expires) then
			Remotes.Notify:FireClient(player, "없거나 만료된 코드예요.")
			return
		end
		if data.codes[code] then
			Remotes.Notify:FireClient(player, "이미 쓴 코드예요.")
			return
		end
		PlayerData.update(player, function(d)
			d.codes[code] = os.time()
			d.raceRerolls += reward.raceRerolls or 0
			d.gold += reward.gold or 0
		end)
		local parts = {}
		if reward.raceRerolls then
			table.insert(parts, "종족 뽑기 " .. reward.raceRerolls .. "회")
		end
		if reward.gold then
			table.insert(parts, "골드 " .. reward.gold)
		end
		Remotes.Notify:FireClient(player, "코드 보상: " .. table.concat(parts, ", "))
		task.spawn(PlayerData.save, player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		last[player] = nil
	end)
end

return CodeService
