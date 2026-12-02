-- 퀘스트 진행: 전투·처치·대화에서 「사건」을 받아 단계를 올리고 보상을 준다.
-- 데이터: data.quests.beginner = { step = 0(시작 전) | 1~4(진행) | 5(완료), prog = 현재 단계 진행 수 }
-- 화면은 플레이어 속성 BeginnerStep · BeginnerProg 를 읽는다(PlayerData.sync).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)

local QuestService = {}

local REPORT_RANGE = 16 -- 교관에게 보고할 수 있는 거리

local function comma(n: number): string
	local s = tostring(math.floor(n))
	while true do
		local k
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then
			return s
		end
	end
end

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

-- 전직 직후: 초보자 퀘스트 시작(이미 했으면 그대로)
function QuestService.startBeginner(player: Player)
	PlayerData.update(player, function(d)
		if d.quests.beginner.step == 0 then
			d.quests.beginner = { step = 1, prog = 0 }
		end
	end)
end

local function finishBeginner(player: Player)
	local final = Quests.beginner.final
	PlayerData.update(player, function(d)
		d.quests.beginner = { step = #Quests.beginner.steps + 1, prog = 0 }
		d.gold += final.gold
		for id, n in final.items do
			d.items[id] = (d.items[id] or 0) + n
		end
		if final.title and not d.titles[final.title] then
			d.titles[final.title] = os.time()
			if d.title == "" then
				d.title = final.title
			end
		end
	end)
	notify(player, "초보자 퀘스트 완료", "reward")
	notify(player, "+" .. comma(final.gold) .. " G", "reward")
	for id, n in final.items do
		notify(player, (Quests.ITEM_NAMES[id] or id) .. " +" .. n, "reward")
	end
	if final.title then
		notify(player, "칭호 「" .. final.title .. "」 획득", "reward")
	end
	PlayerData.save(player)
end

-- 사건 하나: "skill" | "dodge" | "kill" | "report"
function QuestService.progress(player: Player, event: string, amount: number?)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	local q = data.quests.beginner
	local steps = Quests.beginner.steps
	local step = steps[q.step]
	if not step or step.event ~= event then
		return
	end
	if q.step == #steps then
		finishBeginner(player)
		return
	end
	local prog = math.min(q.prog + (amount or 1), step.need)
	if prog < step.need then
		PlayerData.update(player, function(d)
			d.quests.beginner.prog = prog
		end)
		return
	end
	-- 단계 완료
	local done = q.step
	PlayerData.update(player, function(d)
		d.quests.beginner = { step = done + 1, prog = 0 }
		d.gold += step.gold or 0
	end)
	notify(player, string.format("%s %d / %d 완료   +%s G", Quests.beginner.name, done, #steps, comma(step.gold or 0)), "reward")
end

function QuestService.start()
	-- 교관에게 보고: 자기 직업 교관 가까이에서만
	Remotes.QuestReport.OnServerEvent:Connect(function(player: Player)
		local data = PlayerData.get(player)
		if not data or data.job == "" then
			return
		end
		local folder = workspace:FindFirstChild("Plaza") and workspace.Plaza:FindFirstChild("길드")
		folder = folder and folder:FindFirstChild("Instructors")
		local npc = folder and folder:FindFirstChild("Instructor_" .. data.job)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not npc or not root or (npc:GetPivot().Position - root.Position).Magnitude > REPORT_RANGE then
			return
		end
		QuestService.progress(player, "report")
	end)
end

return QuestService
