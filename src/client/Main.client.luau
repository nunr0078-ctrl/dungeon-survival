-- 클라이언트 시작점
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local HUD = require(script.Parent.HUD)

ShoulderCamera.start()
HUD.start(ShoulderCamera)
