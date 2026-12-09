-- 도서관 도감 서버(12-05): 처치 기록·정수 기록을 저장하고, 장을 다 모으면 「◯◯ 총람」 + 칭호 + 골드.
-- 도감 창은 도서관 사서 오르벨에게서만 연다(원작: 대출 불가, 그 자리에서만 읽는다).
-- 12-10 사용자: 장을 다 채워도 바로 주지 않고, 사서 오르벨에게 직접 가서 말을 걸어야 받는다.
--   받을 게 남아 있으면 플레이어 속성 CodexReward = 개수(사서 머리 위 표시·대화 선택지에 쓰임).
--   Remotes.CodexAction(client→server): ("sync") 기록 요청 / ("models", {id...}) 그림용 몬스터 모형 요청 / ("claim") 보상 받기
--   Remotes.CodexSync(server→client): { kills, ess, done = {[장 id]=시각}, claimed = {[장 id]=시각}, justClaimed = {{book,title,gold}…}? }
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Codex = require(ReplicatedStorage.Shared.Config.Codex)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)

local CodexService = {}

local function comma(n: number): string
	local s = tostring(math.floor(n))
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

local function ensure(d)
	d.codex = d.codex or {}
	d.codex.kills = d.codex.kills or {}
	d.codex.ess = d.codex.ess or {}
	d.codex.done = d.codex.done or {}
	if d.codex.claimed == nil then
		-- 이 기능 전(12-10 전)에 완성한 장은 이미 보상을 받았다
		d.codex.claimed = {}
		for chId, t in d.codex.done do
			d.codex.claimed[chId] = t
		end
	end
	return d.codex
end

function CodexService.snapshot(player: Player)
	local d = PlayerData.get(player)
	if not d then
		return nil
	end
	local c = ensure(d)
	-- 도감이 생기기 전에 이미 가진 정수(흡수한 것·가방 속)도 기록으로 친다
	for _, e in d.essences or {} do
		if e.id and not c.ess[e.id] then
			c.ess[e.id] = true
		end
	end
	for _, e in d.essenceInv or {} do
		if e.id and not c.ess[e.id] then
			c.ess[e.id] = true
		end
	end
	return { kills = c.kills, ess = c.ess, done = c.done, claimed = c.claimed }
end

-- 받을 보상(완성했지만 아직 사서에게 안 받은 장) 개수 → 속성
local function pendingCount(d): number
	local c = ensure(d)
	local n = 0
	for chId in c.done do
		if not c.claimed[chId] then
			n += 1
		end
	end
	return n
end

local function refreshPending(player: Player)
	local d = PlayerData.get(player)
	if d then
		player:SetAttribute("CodexReward", pendingCount(d))
	end
end

local function push(player: Player)
	local s = CodexService.snapshot(player)
	if s then
		Remotes.CodexSync:FireClient(player, s)
	end
end

-- 장을 다 모았나 → 총람·칭호·골드
local function checkChapters(player: Player, monsterId: string)
	for _, chId in Codex.chaptersOf[monsterId] or {} do
		local ch = Codex.byId[chId]
		local d = PlayerData.get(player)
		local c = d and ensure(d)
		if ch and c and not c.done[chId] then
			local all = true
			for _, id in ch.mons do
				if (c.kills[id] or 0) <= 0 then
					all = false
					break
				end
			end
			if all then
				PlayerData.update(player, function(data)
					ensure(data).done[chId] = os.time()
				end)
				refreshPending(player)
				notify(player, "도감 「" .. ch.name .. "」 기록을 다 채웠다 · 도서관 사서 오르벨에게 가 보자", "reward")
			end
		end
	end
end

local function onKill(rec, damagers)
	local id = rec.id
	local def = rec.def
	if not id or not def or def.dummy or def.rank == "device" then
		return
	end
	for player, dmg in damagers do
		if player.Parent and dmg > 0 and PlayerData.get(player) then
			local first = false
			PlayerData.update(player, function(data)
				local c = ensure(data)
				first = (c.kills[id] or 0) == 0
				c.kills[id] = (c.kills[id] or 0) + 1
			end)
			if first and Codex.chaptersOf[id] then
				notify(player, "도감에 새 기록 · " .. (def.name or id), "info")
				checkChapters(player, id)
			end
		end
	end
end

-- 정수를 처음 얻으면 정수 쪽이 채워진다(EssenceService.give 가 부른다)
function CodexService.essenceSeen(player: Player, essenceId: string)
	local d = PlayerData.get(player)
	if not d or ensure(d).ess[essenceId] then
		return
	end
	PlayerData.update(player, function(data)
		ensure(data).ess[essenceId] = true
	end)
end

-- 그림용 모형: 마을 클라이언트엔 던전 몬스터가 없으니, 서버가 몬스터 모형을 한 번 만들어 ReplicatedStorage 에 둔다
local modelFolder: Folder? = nil
function CodexService.ensureModels(ids: { string })
	if not CodexService.buildModel then
		return
	end
	if not modelFolder then
		local f = Instance.new("Folder")
		f.Name = "CodexModels"
		f.Parent = ReplicatedStorage
		modelFolder = f
	end
	local n = 0
	for _, id in ids do
		if n >= 40 then
			break
		end
		local def = type(id) == "string" and Monsters.list[id]
		if def and not (modelFolder :: Folder):FindFirstChild(id) then
			n += 1
			local ok, model = pcall(function()
				return (CodexService.buildModel(def, CFrame.new(0, -5000, 0)))
			end)
			if ok and model then
				for _, x in model:GetDescendants() do
					if x:IsA("BillboardGui") or x:IsA("BaseScript") or x:IsA("Sound") or x:IsA("ParticleEmitter") then
						x:Destroy()
					elseif x:IsA("BasePart") then
						x.Anchored = true
						x.CanCollide = false
						x.CanQuery = false
						x.CanTouch = false
					end
				end
				model.Name = id
				model.Parent = modelFolder
			end
		end
	end
end

function CodexService.start(MonsterService)
	CodexService.buildModel = MonsterService.buildModel
	table.insert(MonsterService.killListeners, onKill)
	Remotes.CodexAction.OnServerEvent:Connect(function(player: Player, action: string, arg)
		if action == "sync" then
			push(player)
		elseif action == "models" and type(arg) == "table" then
			CodexService.ensureModels(arg)
		elseif action == "claim" then
			CodexService.claim(player)
		end
	end)
	PlayerData.onLoaded(function(player: Player)
		refreshPending(player)
	end)
	for _, p in Players:GetPlayers() do
		refreshPending(p)
	end
end

-- 사서 오르벨에게 말 걸어 보상 받기: 완성했지만 안 받은 장 전부(총람·칭호·골드)
function CodexService.claim(player: Player)
	local d = PlayerData.get(player)
	if not d then
		return
	end
	local list = {}
	PlayerData.update(player, function(data)
		local c = ensure(data)
		for chId in c.done do
			local ch = Codex.byId[chId]
			if ch and not c.claimed[chId] then
				c.claimed[chId] = os.time()
				data.gold += ch.gold
				if not data.titles[ch.title] then
					data.titles[ch.title] = os.time()
				end
				table.insert(list, { book = ch.book, title = ch.title, gold = ch.gold })
			end
		end
	end)
	refreshPending(player)
	for _, r in list do
		notify(player, "「" .. r.book .. "」을 받았다 · 칭호 「" .. r.title .. "」 · +" .. comma(r.gold) .. " G", "reward")
	end
	local snap = CodexService.snapshot(player)
	if snap then
		snap.justClaimed = list
		Remotes.CodexSync:FireClient(player, snap)
	end
end

return CodexService
