-- 치장(12-23): 입기 · 벗기 · 갑옷 숨기기 · 얻기. 몸에 그리는 건 ArmorVisual(갑옷과 한 묶음), 저장은 PlayerData.looks
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Looks = require(ReplicatedStorage.Shared.Config.Looks)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local ArmorVisual = require(script.Parent.ArmorVisual)

local LookService = {}

local GAP = 0.12 -- 연달아 누르기 막기(초)
local last: { [Player]: number } = {}

function LookService.has(d, id: string): boolean
	return id == Looks.DEFAULT or (d.looks and d.looks.own[id] ~= nil) or false
end

-- 치장 하나 얻기. 처음 얻은 것이면 true, 이미 있으면 false(뽑기에서 중복 보상을 정할 때 씀)
function LookService.give(player: Player, id: string): boolean
	local d = PlayerData.get(player)
	if not d or not Looks.list[id] or LookService.has(d, id) then
		return false
	end
	PlayerData.update(player, function(data)
		data.looks.own[id] = os.time()
	end)
	return true
end

local function act(player: Player, action: any, a: any)
	local t = os.clock()
	if t - (last[player] or 0) < GAP then
		return
	end
	last[player] = t
	local d = PlayerData.get(player)
	if not d then
		return
	end
	if action == "wear" then
		local def = Looks.get(a)
		if not def or not LookService.has(d, a) then
			return
		end
		PlayerData.update(player, function(data)
			data.looks.on[def.slot] = a
		end)
	elseif action == "off" then
		if type(a) ~= "string" or not table.find(Looks.SLOTS, a) then
			return
		end
		PlayerData.update(player, function(data)
			data.looks.on[a] = nil
		end)
	elseif action == "hide" then
		PlayerData.update(player, function(data)
			data.looks.hide = a == true
		end)
	else
		return
	end
	ArmorVisual.refresh(player)
end

function LookService.start()
	Remotes.LookAction.OnServerEvent:Connect(act)
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
end

return LookService
