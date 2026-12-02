-- 클라이언트 시작점
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local HUD = require(script.Parent.HUD)
local CombatClient = require(script.Parent.CombatClient)
local DungeonClient = require(script.Parent.DungeonClient)
local QuestTracker = require(script.Parent.QuestTracker)
local InstructorClient = require(script.Parent.InstructorClient)

ShoulderCamera.start()
QuestTracker.start() -- HUD보다 먼저(첫 접속 안내가 바로 목표를 띄움)
HUD.start(ShoulderCamera)
CombatClient.start()
DungeonClient.start()
InstructorClient.start()
