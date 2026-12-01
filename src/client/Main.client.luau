-- 클라이언트 시작점
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local HUD = require(script.Parent.HUD)
local CombatClient = require(script.Parent.CombatClient)

ShoulderCamera.start()
HUD.start(ShoulderCamera)
CombatClient.start()
