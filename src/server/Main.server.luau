-- 서버 시작점: 서비스들을 순서대로 켠다
local ReplicatedStorage = game:GetService("ReplicatedStorage")

require(ReplicatedStorage.Shared.Remotes) -- RemoteEvent 먼저 만든다

local PlayerData = require(script.Parent.PlayerData)
local RaceService = require(script.Parent.RaceService)
local JobService = require(script.Parent.JobService)
local CodeService = require(script.Parent.CodeService)
local ProductService = require(script.Parent.ProductService)
local MonsterService = require(script.Parent.MonsterService)
local CombatService = require(script.Parent.CombatService)
local DevCommands = require(script.Parent.DevCommands)

RaceService.start() -- 데이터 로드 이벤트를 먼저 듣고
JobService.start()
CodeService.start()
ProductService.start()
MonsterService.start()
CombatService.start()
DevCommands.start()
PlayerData.start() -- 그다음 플레이어 데이터를 불러온다
