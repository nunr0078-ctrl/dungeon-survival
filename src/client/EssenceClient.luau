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
local Curses = require(ReplicatedStorage.Shared.Config.Curses)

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

local function comma(n: number): string
	local s = tostring(math.floor(n))
	repeat
		local k
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end

-- 정수 지우기(12-05): 마석이 아니라 지우기권 1장 / 영혼석 / 골드 — 등급 상관없이 같은 값
local function temple()
	local list = absorbedList()
	local npc = TownNpcs.byId.Priest
	local who = { name = npc.name, title = npc.title, color = TownNpcs.NAME_COLOR }
	if #list == 0 then
		Dialogue.ask({ name = who.name, title = who.title, color = who.color, text = "안타깝게도 지울 정수가 없네요. 정수를 흡수한 뒤에 다시 찾아오세요.", choices = { { text = "알겠다", primary = true } } })
		return
	end
	local choices = {}
	for i, ess in list do
		local e = Essences.list[ess.id]
		choices[i] = { text = string.format("%s의 정수 (%d등급)", e and e.name or ess.id, e and e.grade or 9) }
	end
	table.insert(choices, { text = "그만둔다", primary = true })
	local pick = Dialogue.ask({
		name = who.name, title = who.title, color = who.color,
		text = "어떤 정수를 지울까요? 그 정수로 얻은 스탯과 패시브, 액티브가 모두 사라져요.",
		choices = choices,
	})
	local ess = pick and list[pick]
	if not ess then
		return
	end
	local e = Essences.list[ess.id]
	local R = Essences.REMOVE
	local rg = Essences.removeGold(ess.id) -- 12-17: 정수 등급 구간 1시간치
	local tickets = player:GetAttribute("RemoveTickets") or 0
	local soul = player:GetAttribute("Soulstone") or 0
	local gold = player:GetAttribute("Gold") or 0
	local pays, payChoices = {}, {}
	local function add(id: string, text: string, can: boolean)
		if can then
			table.insert(pays, id)
			table.insert(payChoices, { text = text, primary = #pays == 1 })
		end
	end
	local free = player:GetAttribute("FreeEssenceRemoves") or 0
	add("free", string.format("무료로 지운다 (남은 %d번)", free), free > 0)
	add("ticket", string.format("정수 지우기권 %d장 (보유 %d장)", R.ticket, tickets), tickets >= R.ticket)
	add("soul", string.format("영혼석 %s개 (보유 %s개)", comma(R.soulstone), comma(soul)), soul >= R.soulstone)
	add("gold", string.format("%s G (보유 %s G)", comma(rg), comma(gold)), gold >= rg)
	if #pays == 0 then
		Dialogue.ask({
			name = who.name, title = who.title, color = who.color,
			text = string.format("정수를 지우려면 대가가 필요해요. 정수 지우기권 %d장, 영혼석 %s개, 아니면 %s 골드예요. 안타깝지만 지금은 어느 것도 부족하네요.", R.ticket, comma(R.soulstone), comma(rg)),
			choices = { { text = "돌아간다", primary = true } },
		})
		return
	end
	table.insert(payChoices, { text = "그만둔다" })
	local how = Dialogue.ask({
		name = who.name, title = who.title, color = who.color,
		text = string.format("%s의 정수를 지울까요? 한 번 지우면 되돌릴 수 없어요. 무엇으로 대가를 치르시겠어요?", e and e.name or ess.id),
		choices = payChoices,
	})
	if how and pays[how] then
		Remotes.EssenceAction:FireServer("remove", pick, pays[how])
	end
end

-- 저주 정화(12-10): 원작 신관의 저주 해제 「아르테나 비아르」 — 흔적 전부를 골드로
local function purify()
	local npc = TownNpcs.byId.Priest
	local who = { name = npc.name, title = npc.title, color = TownNpcs.NAME_COLOR }
	local n = player:GetAttribute("CurseStacks") or 0
	local level = player:GetAttribute("Level") or 1
	local cost = Curses.price(n, level)
	local gold = player:GetAttribute("Gold") or 0
	local erode = n >= Curses.ERODE
	local text = string.format("몸에 저주의 흔적이 %d개 남아 있네요.%s %s 골드를 바치시면 아르테나 비아르로 모두 씻어 드릴게요.", n,
		if erode then " 이미 저주가 몸을 갉아먹고 있어요. 그냥 두면 점점 약해져요." else "", comma(cost))
	if gold < cost then
		Dialogue.ask({ name = who.name, title = who.title, color = who.color, text = text .. string.format(" 안타깝지만 지금 가진 골드(%s)로는 부족해요.", comma(gold)), choices = { { text = "돌아간다", primary = true } } })
		return
	end
	local pick = Dialogue.ask({
		name = who.name, title = who.title, color = who.color, text = text,
		choices = { { text = string.format("정화한다 (%s G)", comma(cost)), primary = true }, { text = "그만둔다" } },
	})
	if pick == 1 then
		Remotes.CursePurify:FireServer()
	end
end

-- 신전에서 할 일 고르기(12-16: 정수 강화 추가). 저주 흔적이 있으면 정화가 맨 앞
local function templeMenu()
	local n = player:GetAttribute("CurseStacks") or 0
	local npc = TownNpcs.byId.Priest
	local acts = {}
	local choices = {}
	if n > 0 then
		table.insert(choices, { text = string.format("저주를 정화한다 (흔적 %d개)", n), primary = true })
		table.insert(acts, purify)
	end
	table.insert(choices, { text = "정수를 강화한다", primary = n <= 0 })
	table.insert(acts, EssenceClient.openEnhance)
	table.insert(choices, { text = "정수를 지운다" })
	table.insert(acts, temple)
	table.insert(choices, { text = "그만둔다" })
	local pick = Dialogue.ask({ name = npc.name, title = npc.title, color = TownNpcs.NAME_COLOR, text = "무엇을 도와드릴까요?", choices = choices })
	if pick and acts[pick] then
		acts[pick]()
	end
end

-- 사제 대화(TownNpcClient MULTI)에서 바로 여는 것들
function EssenceClient.openEnhance()
	require(script.Parent.EssenceEnhWindow).open()
end
function EssenceClient.openRemove()
	local ok, err = pcall(temple)
	if not ok then
		warn("[EssenceClient] " .. tostring(err))
	end
end
function EssenceClient.openPurify()
	if (player:GetAttribute("CurseStacks") or 0) <= 0 then
		local npc = TownNpcs.byId.Priest
		Dialogue.ask({ name = npc.name, title = npc.title, color = TownNpcs.NAME_COLOR, text = "지금은 씻어 낼 저주의 흔적이 없네요. 아르테나의 가호가 함께하길.", choices = { { text = "고맙다", primary = true } } })
		return
	end
	local ok, err = pcall(purify)
	if not ok then
		warn("[EssenceClient] " .. tostring(err))
	end
end

-- 사제 대화창에서 「신전의 도움을 청한다」를 고르면 부른다(TownNpcClient)
function EssenceClient.openTemple()
	local ok, err = pcall(templeMenu)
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
			local ok, err = pcall(templeMenu)
			if not ok then
				warn("[EssenceClient] " .. tostring(err))
			end
		end
	end)
end

return EssenceClient
