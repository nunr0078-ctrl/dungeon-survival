-- 하드 던전 분위기(12-11 사용자 확정: 일반 던전 그대로에 붉고 어두운 빛만 더한다)
--   하드 서버(Workspace 속성 HardServer)에서 던전 안(RunFloor 속성)에 있을 때만, 내 화면에 붉은 색 보정을 서서히 건다
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Hard = require(ReplicatedStorage.Shared.Config.Hard)

local HardClient = {}

function HardClient.start()
	local player = Players.LocalPlayer
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "HardTint"
	cc.Enabled = true
	cc.TintColor = Color3.new(1, 1, 1)
	cc.Parent = Lighting
	local on: boolean? = nil
	local function update()
		local want = workspace:GetAttribute("HardServer") == true and player:GetAttribute("RunFloor") ~= nil
		if want == on then
			return
		end
		on = want
		local T = Hard.TINT
		TweenService:Create(cc, TweenInfo.new(if want then 2.5 else 1), {
			TintColor = if want then T.tint else Color3.new(1, 1, 1),
			Brightness = if want then T.brightness else 0,
			Contrast = if want then T.contrast else 0,
			Saturation = if want then T.saturation else 0,
		}):Play()
	end
	workspace:GetAttributeChangedSignal("HardServer"):Connect(update)
	player:GetAttributeChangedSignal("RunFloor"):Connect(update)
	update()
end

return HardClient
