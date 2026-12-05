-- 도서관 도감 서버(12-05): 처치 기록·정수 기록을 저장하고, 장을 다 모으면 「◯◯ 총람」 + 칭호 + 골드.
-- 도감 창은 도서관 사서 오르벨에게서만 연다(원작: 대출 불가, 그 자리에서만 읽는다).
--   Remotes.CodexAction(client→server): ("sync") 기록 요청 / ("models", {id...}) 그림용 몬스터 모형 요청
--   Remotes.CodexSync(server→client): { kills = {[id]=n}, ess = {[id]=true}, done = {[장 id]=시각} }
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
	return { kills = c.kills, ess = c.ess, done = c.done }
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
					local cc = ensure(data)
					cc.done[chId] = os.time()
					data.gold += ch.gold
					if not data.titles[ch.title] then
						data.titles[ch.title] = os.time()
					end
				end)
				notify(player, "도감 완성 · 「" .. ch.book .. "」을 받았다", "reward")
				notify(player, "칭호 「" .. ch.title .. "」 획득 · +" .. comma(ch.gold) .. " G", "reward")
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
		end
	end)
end

return CodexService
