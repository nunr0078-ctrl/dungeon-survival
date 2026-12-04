-- 정수(임시 화면): 정수 창은 Window·EssenceWindow. 주웠을 때 묻기·신전 지우기는 확정된 A4 대화창으로 처리한다.
--   · 정수를 주우면: 스탯·패시브·액티브를 보여 주고 「흡수한다 / 가방에 넣어 둔다 / 버린다」
--   · 신전 「정수 지우기」: 흡수한 정수 중 하나를 마석을 내고 지운다
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Essences = require(ReplicatedStorage.Shared.Config.Essences)
local Stats = require(ReplicatedStorage.Shared.Config.Stats)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Dialogue = require(script.Parent.Dialogue)
local TownNpcs = require(ReplicatedStorage.Shared.Config.TownNpcs)

local player = Players.LocalPlayer

local EssenceClient = {}

local queue = {} -- 한꺼번에 여러 개 주웠을 때 차례로 묻기
local busy = false

local function statText(e): string
	local parts = {}
	for _, sid in Stats.order do
		local v = e.statIds[sid]
		if v then
			table.insert(parts, string.format("%s %+d", Stats.list[sid].name, v))
		end
	end
	return table.concat(parts, " · ")
end

local function activesText(essenceId: string, color: number): string
	local parts = {}
	for _, aid in Essences.activesOf(essenceId, color) do
		local a = Essences.actives[aid]
		table.insert(parts, "「" .. a.name .. "」 " .. a.desc)
	end
	return table.concat(parts, " / ")
end

local function offer(item)
	local e = Essences.list[item.id]
	if not e then
		return
	end
	local c = e.colors[item.color] or e.colors[1]
	local slots = player:GetAttribute("EssenceSlots") or 1
	local count = player:GetAttribute("EssenceCount") or 0
	local passiveText = if e.passive then "패시브 「" .. e.passive.name .. "」 " .. e.passive.desc else "패시브 없음"
	local text = statText(e) .. "\n" .. passiveText .. "\n액티브 " .. activesText(item.id, item.color)
	local pick = Dialogue.ask({
		name = e.name .. "의 정수", title = e.grade .. "등급 · " .. c.name, color = c.color, text = text,
		choices = {
			{ text = string.format("흡수한다 (정수 칸 %d/%d)", count, slots), primary = true },
			{ text = "가방에 넣어 둔다" },
			{ text = "버린다" },
		},
	})
	if pick == 1 then
		Remotes.EssenceAction:FireServer("absorb", item.uid)
	elseif pick == 3 then
		Remotes.EssenceAction:FireServer("discard", item.uid)
	end
end

local function pump()
	if busy then
		return
	end
	busy = true
	while #queue > 0 do
		while Dialogue.isOpen() do -- 다른 대화가 끝날 때까지
			task.wait(0.2)
		end
		local item = table.remove(queue, 1)
		local ok, err = pcall(offer, item)
		if not ok then
			warn("[EssenceClient] " .. tostring(err))
		end
		task.wait(0.3)
	end
	busy = false
end

-- 흡수한 정수 목록: 서버가 플레이어 속성 "Essences"(id:색, 쉼표로 구분)로 알려 준다
local function absorbedList(): { { id: string, color: number } }
	local raw = player:GetAttribute("Essences") or ""
	local list = {}
	for part in string.gmatch(raw, "[^,]+") do
		local id, color = part:match("^(%w+):(%d+)$")
		if id then
			table.insert(list, { id = id, color = tonumber(color) or 1 })
		end
	end
	return list
end

local function temple()
	local list = absorbedList()
	local stone = player:GetAttribute("Manastone") or 0
	local npc = TownNpcs.byId.Priest
	local who = { name = npc.name, title = npc.title, color = TownNpcs.NAME_COLOR }
	if #list == 0 then
		Dialogue.ask({ name = who.name, title = who.title, color = who.color, text = "지울 정수가 없다.", choices = { { text = "돌아간다", primary = true } } })
		return
	end
	local choices = {}
	for i, ess in list do
		local e = Essences.list[ess.id]
		choices[i] = { text = string.format("%s의 정수 (마석 %d)", e and e.name or ess.id, Essences.REMOVE_COST[e and e.grade or 9] or 0) }
	end
	table.insert(choices, { text = "그만둔다", primary = true })
	local pick = Dialogue.ask({
		name = who.name, title = who.title, color = who.color,
		text = string.format("지울 정수를 고르라. 그 정수로 얻은 스탯·패시브·액티브가 모두 사라진다. (마석 %d개)", stone),
		choices = choices,
	})
	local ess = pick and list[pick]
	if not ess then
		return
	end
	local e = Essences.list[ess.id]
	local ok = Dialogue.ask({
		name = who.name, title = who.title, color = who.color,
		text = string.format("정말 %s의 정수를 지우겠는가? 되돌릴 수 없다.", e and e.name or ess.id),
		choices = { { text = "지운다", primary = true }, { text = "그만둔다" } },
	})
	if ok == 1 then
		Remotes.EssenceAction:FireServer("remove", pick)
	end
end

-- 사제 대화창에서 「정수를 지운다」를 고르면 부른다(TownNpcClient)
function EssenceClient.openTemple()
	local ok, err = pcall(temple)
	if not ok then
		warn("[EssenceClient] " .. tostring(err))
	end
end

function EssenceClient.start()
	Remotes.EssenceGot.OnClientEvent:Connect(function(item)
		table.insert(queue, item)
		task.spawn(pump)
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, who: Player)
		if who == player and prompt:GetAttribute("Temple") and not Dialogue.isOpen() then
			local ok, err = pcall(temple)
			if not ok then
				warn("[EssenceClient] " .. tostring(err))
			end
		end
	end)
end

return EssenceClient
