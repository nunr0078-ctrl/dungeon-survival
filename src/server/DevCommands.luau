-- 개발 전용 채팅 명령 (스튜디오에서만 켜진다. 출시 빌드에서는 동작하지 않음)
--   /loadout [레벨]  직업 스킬 전부 3랭크 + 스킬 바 채우기 (기본 Lv 22)
--   /lv 숫자         레벨 설정
--   /arena           1층 테스트 사냥터로 이동
--   /heal            체력·자원 가득
--   /killall         몬스터 전부 제거 (리스폰 없음)
--   /mode soul|soul_stamina   전투 자원 방식 바꾸기
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local CombatService = require(script.Parent.CombatService)
local MonsterService = require(script.Parent.MonsterService)

local DevCommands = {}

local function say(player: Player, text: string)
	Remotes.Notify:FireClient(player, text)
end

local function handle(player: Player, message: string)
	local cmd, rest = message:match("^/(%w+)%s*(.*)$")
	if not cmd then
		return
	end
	cmd = cmd:lower()
	local data = PlayerData.get(player)

	if cmd == "loadout" or cmd == "lv" then
		if not data or data.job == "" then
			return say(player, "먼저 직업을 고르세요")
		end
		local level = tonumber(rest) or (cmd == "loadout" and 22 or data.level)
		level = math.clamp(math.floor(level), 1, Progression.maxLevel(data.rebirth))
		PlayerData.update(player, function(d)
			d.level = level
			d.exp = 0
			if cmd == "loadout" then
				local slot = 0
				d.skillBar = {}
				for _, skill in Jobs.list[d.job].skills do
					if skill.kind == "active" and skill.unlock <= level and slot < Progression.SKILL_BAR_SLOTS then
						d.skills[skill.id] = 3
						slot += 1
						d.skillBar[slot] = skill.id
					end
				end
			end
		end)
		CombatService.refreshStats(player, true)
		say(player, "Lv " .. level)
	elseif cmd == "arena" then
		local arena = Workspace:FindFirstChild("Floor1Test")
		local spawn = arena and arena:FindFirstChild("PlayerSpawn") :: BasePart?
		local char = player.Character
		if spawn and char then
			char:PivotTo(spawn.CFrame + Vector3.new(0, 4, 0))
		else
			say(player, "사냥터가 없어요")
		end
	elseif cmd == "heal" then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.Health = hum.MaxHealth
		end
		CombatService.refreshStats(player, true)
	elseif cmd == "killall" then
		MonsterService.clearAll()
	elseif cmd == "mode" then
		if Combat.MODES[rest] then
			Workspace:SetAttribute("ResourceMode", rest)
			say(player, Combat.MODES[rest].label)
		else
			say(player, "soul | soul_stamina")
		end
	end
end

function DevCommands.start()
	if not RunService:IsStudio() then
		return
	end
	local function hook(player: Player)
		player.Chatted:Connect(function(msg)
			handle(player, msg)
		end)
	end
	for _, p in Players:GetPlayers() do
		hook(p)
	end
	Players.PlayerAdded:Connect(hook)
end

return DevCommands
