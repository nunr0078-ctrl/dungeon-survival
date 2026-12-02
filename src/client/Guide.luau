-- 첫 접속 길 안내 (로드맵 1단계 6번)
-- 종족 뽑기가 끝났는데 직업이 없으면: 「길드로 가 보자」 목표를 띄우고 길드 입구를 가리킨다.
-- 길드 교관에게서 전직하면 목표를 지운다(초보자 퀘스트가 이어받을 자리).
local Players = game:GetService("Players")

local QuestTracker = require(script.Parent.QuestTracker)
local Toast = require(script.Parent.Toast)

local player = Players.LocalPlayer

local Guide = {}

local QUEST_ID = "toGuild"
local shown = false

-- 서버(GuildService)가 workspace 속성으로 알려 주는 길드 입구 위치
local function guildEntrance(): Vector3?
	local pos = workspace:GetAttribute("GuildEntrance")
	if not pos then
		workspace:GetAttributeChangedSignal("GuildEntrance"):Wait()
		pos = workspace:GetAttribute("GuildEntrance")
	end
	return pos
end

local function hasJob(): boolean
	return (player:GetAttribute("Job") or "") ~= ""
end

-- 종족 연출이 끝난 뒤(또는 접속 직후 연출이 없을 때) HUD가 부른다
function Guide.afterRace()
	if hasJob() or shown then
		return
	end
	shown = true
	QuestTracker.set({
		{ id = QUEST_ID, group = "첫 걸음", title = "길드로 가 보자", target = guildEntrance(), place = "길드" },
	})
	QuestTracker.announce("길드로 가 보자")
	task.delay(1.2, function()
		if not hasJob() then
			Toast.show("길드 교관에게 말을 걸면 직업을 얻을 수 있다")
		end
	end)

	local conn
	conn = player:GetAttributeChangedSignal("Job"):Connect(function()
		if hasJob() then
			conn:Disconnect()
			shown = false
			if QuestTracker.trackedId() == QUEST_ID then
				QuestTracker.set({})
			end
		end
	end)
end

return Guide
