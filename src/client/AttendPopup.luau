-- 출석 선물을 화면 가운데에(12-23 피드백 3차 사용자 「첫 퀘스트 다 끝내고 가운데 화면에, 그 뒤로는 그날 첫 접속하면 가운데 띄워 줘」)
--   받을 선물이 있고(서버가 초보자 퀘스트를 끝낸 사람만 준다) 마을에 있고 다른 창·대화·로딩·연출이 없을 때 하루 한 번
local Players = game:GetService("Players")

local Dialogue = require(script.Parent.Dialogue)
local QuestWindow = require(script.Parent.QuestWindow)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local Window = require(script.Parent.Window)

local player = Players.LocalPlayer
local AttendPopup = {}

local function busy(): boolean
	local pg = player:FindFirstChild("PlayerGui")
	if not pg or Window.isOpen() or Dialogue.isOpen() then
		return true
	end
	for _, n in { "LoadingScreen", "TitleScreen", "RaceWindow", "RunSummary", "TransferCover" } do
		if pg:FindFirstChild(n) then
			return true
		end
	end
	local tc = pg:FindFirstChild("TravelCover") :: ScreenGui?
	return (tc ~= nil and tc.Enabled) or player:GetAttribute("RunFloor") ~= nil or player:GetAttribute("OnPad") == true
end

function AttendPopup.start()
	task.spawn(function()
		local calm = 0 -- 조용한 시간(대화가 막 끝난 순간에 튀어나오지 않게)
		local shown = false
		while true do
			task.wait(0.25)
			if not QuestWindow.attendReady() then
				shown = false -- 받았다 → 다음 날 아침 6시가 지나면 다시
				calm = 0
			elseif not shown and player:GetAttribute("DataLoaded") then
				calm = if busy() then 0 else calm + 0.25
				if calm >= 1.5 then
					shown = true
					QuestWindow.openAttend(ShoulderCamera)
				end
			end
		end
	end)
end

return AttendPopup
