-- 소모품 사용·빠른 칸(12-04 컨펌)
--   ItemAction: ("use", id, 바라보는 방향) / ("quick", 칸 번호 1~2, id 또는 "")
--   빠른 칸은 저장 데이터 d.quickSlots 에 두고 플레이어 속성 Quick1·Quick2 로 내보낸다(스킬 바 옆 칸이 읽음)
--   횃불: 던전 판 안에서만, 이번 판 내내 내 둘레를 밝힌다(판이 끝나면 꺼짐)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Consumables = require(ReplicatedStorage.Shared.Config.Consumables)
local PlayerData = require(script.Parent.PlayerData)
local CombatService = require(script.Parent.CombatService)
local DungeonRun = require(script.Parent.DungeonRunService)
local EquipmentService = require(script.Parent.EquipmentService)

local ConsumableService = {}

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind or "warn")
end

local function publishQuick(player: Player)
	local d = PlayerData.get(player)
	local q = d and d.quickSlots or {}
	for i = 1, Consumables.QUICK_SLOTS do
		local id = q[i] or ""
		local c = Consumables.list[id]
		if c and c.retired then -- 12-19 뺀 소모품(라이트닝 스크롤)이 빠른 칸에 남아 있으면 비움
			q[i] = ""
			id = ""
		end
		player:SetAttribute("Quick" .. i, id)
	end
end

ConsumableService.publish = publishQuick -- 빠른 칸을 밖에서 바꾼 뒤 화면에 알림(12-23 첫 무기와 함께 주는 물약)

---------------------------------------------------------------- 횃불
local torches: { [Player]: { light: PointLight, char: Model } } = {}

local function removeTorch(player: Player)
	local t = torches[player]
	if t then
		if t.light then
			t.light:Destroy()
		end
		torches[player] = nil
		player:SetAttribute("Torch", nil)
	end
end

local function lightTorch(player: Player): boolean
	local char = player.Character
	local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
	if not head then
		return false
	end
	removeTorch(player)
	-- 원작: 한 뼘짜리 마도구 횃불, 투구 홈에 꽂아 쓴다 → 머리 위에서 따뜻한 빛
	local light = Instance.new("PointLight")
	light.Name = "RunTorch"
	light.Range = 40
	light.Brightness = 1.6
	light.Color = Color3.fromRGB(255, 176, 104)
	light.Shadows = true
	light.Parent = head
	torches[player] = { light = light, char = char }
	player:SetAttribute("Torch", true)
	return true
end

---------------------------------------------------------------- 사용
local function use(player: Player, id: any, look: any)
	if type(id) ~= "string" then
		return
	end
	local c = Consumables.get(id)
	local d = PlayerData.get(player)
	if not c or not d or (d.items[id] or 0) <= 0 then
		return
	end
	if c.kind == "torch" then
		if not DungeonRun.inRun(player) then
			return notify(player, "횃불은 던전 안에서 켠다")
		end
		if torches[player] then
			return notify(player, "횃불이 이미 켜져 있다")
		end
		if not lightTorch(player) then
			return
		end
		notify(player, "횃불을 켰다 · 이번 판 내내 밝다", "info")
	else
		local ok, why = CombatService.useConsumable(player, c, if typeof(look) == "Vector3" then look else nil)
		if not ok then
			if why then
				notify(player, why)
			end
			return
		end
	end
	PlayerData.update(player, function(data)
		data.items[id] = (data.items[id] or 0) - 1
		if data.items[id] <= 0 then
			data.items[id] = nil
		end
	end)
	EquipmentService.push(player)
end

local function setQuick(player: Player, slot: any, id: any)
	if type(slot) ~= "number" or slot < 1 or slot > Consumables.QUICK_SLOTS or slot % 1 ~= 0 then
		return
	end
	if type(id) ~= "string" or (id ~= "" and not Consumables.get(id)) then
		return
	end
	PlayerData.update(player, function(data)
		data.quickSlots = data.quickSlots or {}
		for i = 1, Consumables.QUICK_SLOTS do -- 같은 걸 두 칸에 넣지 않는다
			if id ~= "" and data.quickSlots[i] == id then
				data.quickSlots[i] = ""
			end
		end
		data.quickSlots[slot] = id
	end)
	publishQuick(player)
	if id ~= "" then
		require(script.Parent.QuestService).progress(player, "quickSet") -- 12-16 튜토리얼: 물약을 R 칸에
	end
end

function ConsumableService.give(player: Player, id: string, n: number)
	if not Consumables.get(id) or n <= 0 then
		return
	end
	PlayerData.update(player, function(data)
		data.items[id] = (data.items[id] or 0) + n
	end)
	EquipmentService.push(player)
end

function ConsumableService.start()
	Remotes.ItemAction.OnServerEvent:Connect(function(player: Player, action: any, a: any, b: any)
		if action == "use" then
			use(player, a, b)
		elseif action == "quick" then
			setQuick(player, a, b)
		end
	end)
	local function onPlayer(player: Player)
		task.spawn(function()
			for _ = 1, 60 do
				if PlayerData.get(player) then
					publishQuick(player)
					return
				end
				task.wait(0.5)
			end
		end)
	end
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
	Players.PlayerAdded:Connect(onPlayer)
	Players.PlayerRemoving:Connect(removeTorch)
	-- 판이 끝났거나(광장으로) 캐릭터가 바뀌면 횃불을 끈다
	task.spawn(function()
		while true do
			task.wait(2)
			for p, t in torches do
				if not p.Parent or not DungeonRun.inRun(p) or p.Character ~= t.char or not t.light.Parent then
					removeTorch(p)
				end
			end
		end
	end)
end

return ConsumableService
