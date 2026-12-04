-- 마을 건물 앞 NPC 말 걸기(12-04): 기능이 아직 없는 곳은 대사 한 줄만 띄운다.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TownNpcs = require(ReplicatedStorage.Shared.Config.TownNpcs)
local Dialogue = require(script.Parent.Dialogue)

local player = Players.LocalPlayer
local byId = {}
for _, info in TownNpcs.list do
	byId[info.id] = info
end

local TownNpcClient = {}

function TownNpcClient.start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, who: Player)
		local info = who == player and byId[prompt:GetAttribute("TownNpc")]
		if not info or not info.lines or Dialogue.isOpen() then
			return
		end
		task.spawn(function()
			Dialogue.say({ name = info.name, title = info.title, color = Color3.fromRGB(240, 214, 150), text = info.lines[math.random(#info.lines)] })
		end)
	end)
end

return TownNpcClient
