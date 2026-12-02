-- 개발 전용 채팅 명령 (스튜디오에서만 켜진다. 출시 빌드에서는 동작하지 않음)
--   /loadout [레벨]  직업 스킬 전부 3랭크 + 스킬 바 채우기 (기본 Lv 22)
--   /lv 숫자         레벨 설정
--   /arena           1층 수정동굴 무작위 위치로 입장
--   /regen [시드]    1층 지형을 새로 만든다
--   /lord            계층군주 경보(수정이 붉게) 켜고 끄기
--   /portal          가장 가까운 포탈 비석 앞으로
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
local Floor1Service = require(script.Parent.Floor1Service)

local DevCommands = {}

local function say(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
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
			return say(player, "먼저 직업을 고르세요", "warn")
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
		say(player, "Lv " .. level, "reward")
	elseif cmd == "resetjob" then -- 테스트용: 직업 비우기(교관 전직 확인)
		PlayerData.update(player, function(d)
			d.job = ""
			d.skills = {}
			d.skillBar = {}
			d.quests.beginner = { step = 0, prog = 0 }
		end)
		say(player, "직업 초기화")
	elseif cmd == "ticket" then -- 테스트용: 직업 초기화권 +1 (상품 만들기 전)
		PlayerData.update(player, function(d)
			d.items.job_reset_ticket = (d.items.job_reset_ticket or 0) + 1
		end)
		say(player, "직업 초기화권 +1", "reward")
	elseif cmd == "wipe" then -- 테스트용: 데이터 처음 상태로 → 나갔다 들어오면 신규 유저 흐름
		PlayerData.wipe(player)
		PlayerData.save(player)
		say(player, "데이터 초기화 · 다시 접속하세요", "warn")
	elseif cmd == "arena" then
		Floor1Service.enter(player)
	elseif cmd == "regen" then
		Floor1Service.generate(tonumber(rest))
		Floor1Service.enter(player)
	elseif cmd == "lord" then
		Floor1Service.setAlert(not Workspace:GetAttribute("Floor1Alert"))
	elseif cmd == "portal" then
		local cave = Floor1Service.cave
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if cave and root then
			local best, bestD = nil, math.huge
			for _, portal in cave.portals do
				local d = (portal.pos - root.Position).Magnitude
				if d < bestD then
					best, bestD = portal, d
				end
			end
			if best then
				player.Character:PivotTo(CFrame.new(best.pos + best.facing * 8 + Vector3.new(0, 4, 0)))
			end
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
	-- 스튜디오 도구에서 채팅 없이 명령을 보낼 수 있는 통로: ServerStorage.DevCommand:Fire(player, "/arena")
	local bindable = Instance.new("BindableEvent")
	bindable.Name = "DevCommand"
	bindable.Event:Connect(handle)
	bindable.Parent = game:GetService("ServerStorage")
end

return DevCommands
