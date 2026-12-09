-- 설정 저장(12-10 설정 창): 화면이 바꾼 설정을 받아 플레이어 데이터(settings)에 넣고, 들어올 때 속성 "Settings"(JSON)로 알려 준다.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameSettings = require(ReplicatedStorage.Shared.Config.GameSettings)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)

local SettingsService = {}

local lastSave: { [Player]: number } = {}

local function publish(player: Player, t)
	local ok, json = pcall(HttpService.JSONEncode, HttpService, t or {})
	if ok then
		player:SetAttribute("Settings", json)
	end
end

function SettingsService.start()
	PlayerData.onLoaded(function(player: Player, d)
		publish(player, GameSettings.sanitize(d.settings))
	end)
	Remotes.SettingsSave.OnServerEvent:Connect(function(player: Player, t: any)
		-- 너무 자주 오면(슬라이더 끌기) 0.3초에 한 번까지만
		local now = os.clock()
		if now - (lastSave[player] or 0) < 0.3 then
			return
		end
		lastSave[player] = now
		local clean = GameSettings.sanitize(t)
		PlayerData.update(player, function(d)
			d.settings = clean
		end)
		publish(player, clean)
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		lastSave[player] = nil
	end)
end

return SettingsService
