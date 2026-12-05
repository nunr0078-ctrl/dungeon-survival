-- 코드 입력: 계정당 코드마다 한 번씩 보상. 코드 목록은 서버에만 있어서 클라이언트가 볼 수 없다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local Items = require(ReplicatedStorage.Shared.Config.Items)

-- 코드 = { 보상, expires = 만료 시각(os.time, 없으면 무기한) }  ※ 출시 전에 실제 코드로 바꾼다
-- 보상: raceRerolls(종족 뽑기) · gold · items = { [아이템 id] = 개수 } — 정수 지우기권(essence_remove_ticket)은 무과금용으로 코드로 종종 뿌린다(12-05)
local CODES = {
	OPENDUNGEON = { raceRerolls = 2, items = { essence_remove_ticket = 1 } },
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
			Remotes.Notify:FireClient(player, "잘못된 코드", "warn")
			return
		end
		if data.codes[code] then
			Remotes.Notify:FireClient(player, "이미 사용함", "warn")
			return
		end
		PlayerData.update(player, function(d)
			d.codes[code] = os.time()
			d.raceRerolls += reward.raceRerolls or 0
			d.gold += reward.gold or 0
			for id, n in reward.items or {} do
				d.items[id] = (d.items[id] or 0) + n
			end
		end)
		local parts = {}
		if reward.raceRerolls then
			table.insert(parts, "뽑기 +" .. reward.raceRerolls)
		end
		if reward.gold then
			table.insert(parts, "골드 +" .. reward.gold)
		end
		for id, n in reward.items or {} do
			table.insert(parts, Items.name(id) .. " +" .. n)
		end
		Remotes.Notify:FireClient(player, table.concat(parts, "   "), "reward")
		task.spawn(PlayerData.save, player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		last[player] = nil
	end)
end

return CodeService
