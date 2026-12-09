-- 저주 흔적(12-10, 신전 저주 정화): 던전에서 저주에 걸리면 흔적이 쌓이고(판이 끝나도 남음), 신전 아델린이 정화한다.
--   CurseService.add(player, 이름, key?)  흔적 +1 (key 가 같으면 10분에 한 번만 — 오러·되풀이 저주)
--   CurseService.hex(player, 이름)        몹 저주: 흔적 +1 + 그 판에서 20초 동안 받는 피해 +5%
--   정화: Remotes.CursePurify — 아델린 곁에서, 흔적 1개당 레벨 × 300 G(잠식이면 2배)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Curses = require(ReplicatedStorage.Shared.Config.Curses)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)

local CurseService = {}

local seen: { [Player]: { [string]: number } } = {}

local function comma(n: number): string
	local s = tostring(math.floor(n))
	while true do
		local k
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then
			break
		end
	end
	return s
end

local function refresh(player: Player)
	PlayerData.bumpStats(player)
	local ok, Combat = pcall(require, script.Parent.CombatService)
	if ok and Combat.refreshStats then
		pcall(Combat.refreshStats, player, false)
	end
end

function CurseService.stacks(player: Player): number
	local d = PlayerData.get(player)
	return d and d.curse and d.curse.stacks or 0
end

-- 흔적 +1. 반환: 새 흔적 수(못 쌓았으면 nil)
function CurseService.add(player: Player, name: string, key: string?): number?
	if not player.Parent then
		return nil
	end
	local now = os.clock()
	if key then
		seen[player] = seen[player] or {}
		if now - (seen[player][key] or -1e9) < Curses.SAME_KEY_GAP then
			return nil
		end
		seen[player][key] = now
	end
	local d = PlayerData.get(player)
	if not d then
		return nil
	end
	local before = d.curse and d.curse.stacks or 0
	if before >= Curses.MAX then
		return before
	end
	PlayerData.update(player, function(data)
		data.curse = data.curse or { stacks = 0 }
		data.curse.stacks = math.min(Curses.MAX, (data.curse.stacks or 0) + 1)
	end)
	local n = before + 1
	refresh(player)
	if n == Curses.ERODE then
		Remotes.Notify:FireClient(player, string.format("저주 잠식 — 흔적 %d개 · 최대 체력 −%d%% (신전에서 정화)", n, math.floor(Curses.ERODE_HP * 100)), "warn")
	else
		Remotes.Notify:FireClient(player, string.format("%s · 저주 흔적 %d개 (신전에서 정화)", name, n), "warn")
	end
	return n
end

-- 몹 저주(주술 낙인·늪의 저주·저주의 돌): 흔적 +1 + 잠깐 받는 피해 +
function CurseService.hex(player: Player, name: string)
	local ok, Combat = pcall(require, script.Parent.CombatService)
	local st = ok and Combat.state and Combat.state(player)
	if st then
		st.hexUntil = os.clock() + Curses.HEX.dur
		st.hex = Curses.HEX.taken
	end
	Remotes.CombatEvent:FireClient(player, { t = "note", text = name })
	CurseService.add(player, name)
end

local function nearPriest(player: Player): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local pos = workspace:GetAttribute("TownNpc_Priest")
	return root ~= nil and typeof(pos) == "Vector3" and (root.Position - pos).Magnitude <= 18
end

local function purify(player: Player)
	local d = PlayerData.get(player)
	if not d then
		return
	end
	local n = d.curse and d.curse.stacks or 0
	if n <= 0 then
		return
	end
	if not nearPriest(player) then
		Remotes.Notify:FireClient(player, "신전에서 너무 멀다", "warn")
		return
	end
	local cost = Curses.price(n, d.level or 1)
	if d.gold < cost then
		Remotes.Notify:FireClient(player, string.format("골드가 모자라다 (%s G 필요)", comma(cost)), "warn")
		return
	end
	PlayerData.update(player, function(data)
		data.gold -= cost
		data.curse = { stacks = 0 }
	end)
	refresh(player)
	Remotes.Notify:FireClient(player, string.format("아르테나 비아르 — 저주 흔적 %d개 정화 · −%s G", n, comma(cost)), "reward")
	task.spawn(PlayerData.save, player)
end

function CurseService.start()
	Remotes.CursePurify.OnServerEvent:Connect(purify)
	Players.PlayerRemoving:Connect(function(p)
		seen[p] = nil
	end)
end

return CurseService
