-- 출석 선물(12-23) — 규칙·선물은 Config/Attendance. 받기 = Remotes.DailyAction("attend")(DailyService 가 넘겨줌)
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attendance = require(ReplicatedStorage.Shared.Config.Attendance)
local Daily = require(ReplicatedStorage.Shared.Config.Daily)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local MainQuestService = require(script.Parent.MainQuestService)

local AttendanceService = {}

local function state(d): (number, boolean)
	local a = d.attend or { n = 0, day = 0 }
	local ready = (d.job or "") ~= "" and Daily.dayOf(os.time()) > (a.day or 0)
	local n = a.n or 0
	if ready and n >= Attendance.DAYS then
		n = 0 -- 새 바퀴
	end
	return n, ready
end

local told: { [Player]: number } = {}
local function publish(p: Player)
	local d = PlayerData.get(p)
	if not d then
		return
	end
	local n, ready = state(d)
	p:SetAttribute("Attend", HttpService:JSONEncode({ n = n, ready = ready }))
	local today = Daily.dayOf(os.time())
	if ready and told[p] ~= today then
		told[p] = today
		task.delay(6, function()
			if p.Parent and p:GetAttribute("Attend") and select(2, state(d)) then
				Remotes.Notify:FireClient(p, string.format("출석 %d일째 선물이 있다 · 퀘스트 창", n + 1), "request")
			end
		end)
	end
end

function AttendanceService.claim(p: Player)
	local d = PlayerData.get(p)
	if not d then
		return
	end
	local n, ready = state(d)
	if not ready then
		return
	end
	local g = Attendance.gifts(d.level or 1)[n + 1]
	PlayerData.update(p, function(data)
		data.attend = { n = n + 1, day = Daily.dayOf(os.time()) }
		MainQuestService.markFresh(data, "attend_" .. (n + 1))
		data.gold += g.gold or 0
		data.soulstone = (data.soulstone or 0) + (g.soul or 0)
		if g.item then
			data.items[g.item[1]] = (data.items[g.item[1]] or 0) + g.item[2]
		end
		if g.stone then
			Manastones.add(data, g.stone[1], g.stone[2])
		end
	end)
	Remotes.Notify:FireClient(p, string.format("출석 %d일째 · %s", n + 1, g.name), "reward")
	if g.item then
		pcall(function()
			require(script.Parent.EquipmentService).push(p)
			require(script.Parent.ConsumableService).publish(p)
		end)
	end
	PlayerData.save(p)
	MainQuestService.publish(p)
	publish(p)
end

-- 개발 명령 /attend [n]: 받은 날 수를 n 으로 두고 오늘 또 받을 수 있게
function AttendanceService.dev(p: Player, n: number)
	PlayerData.update(p, function(d)
		d.attend = { n = math.clamp(n, 0, 7), day = 0 }
	end)
	publish(p)
end

function AttendanceService.start()
	PlayerData.onLoaded(publish)
	local function watch(p: Player)
		p:GetAttributeChangedSignal("Job"):Connect(function()
			publish(p)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
		publish(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		told[p] = nil
	end)
	task.spawn(function() -- 아침 6시가 지나면 다음 칸
		while true do
			task.wait(60)
			for _, p in Players:GetPlayers() do
				pcall(publish, p)
			end
		end
	end)
end

return AttendanceService
