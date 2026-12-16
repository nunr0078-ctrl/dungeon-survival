-- 종족: 첫 접속 때 랜덤 뽑기 + 아바타에 종족 포인트(귀·뿔 등) + 머리 위 이름표
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UITheme = require(ReplicatedStorage.Shared.Config.UITheme)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Stats = require(ReplicatedStorage.Shared.Config.Stats)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)

local RaceService = {}
local rng = Random.new()

-- 머리 기준 위치에 장식 파츠를 붙인다 (임시 도형, 나중에 블렌더 메시로 교체)
local function addPart(folder: Instance, head: BasePart, props: { [string]: any }, offset: CFrame)
	local part = Instance.new(props.ClassName or "Part")
	props.ClassName = nil
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.Anchored = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(part :: any)[k] = v
	end
	part.CFrame = head.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = part
	weld.Parent = part
	part.Parent = folder
end

local ACCENTS = {
	Fairy = function(folder, head, color)
		-- 뾰족한 귀 두 개
		for _, side in { -1, 1 } do
			addPart(folder, head, { ClassName = "WedgePart", Size = Vector3.new(0.12, 0.5, 0.35), Color = color, Material = Enum.Material.SmoothPlastic },
				CFrame.new(side * 0.62, 0.15, 0) * CFrame.Angles(0, 0, side * math.rad(-35)))
		end
	end,
	Beastkin = function(folder, head, _color)
		-- 머리 위 동물 귀 두 개
		for _, side in { -1, 1 } do
			addPart(folder, head, { ClassName = "WedgePart", Size = Vector3.new(0.18, 0.45, 0.3), Color = Color3.fromRGB(150, 100, 60), Material = Enum.Material.Fabric },
				CFrame.new(side * 0.35, 0.75, 0) * CFrame.Angles(0, math.rad(90), 0))
		end
	end,
	Dwarf = function(folder, head, _color)
		-- 턱수염
		addPart(folder, head, { Size = Vector3.new(0.8, 0.55, 0.25), Color = Color3.fromRGB(120, 70, 35), Material = Enum.Material.Fabric },
			CFrame.new(0, -0.55, -0.5))
	end,
	Barbarian = function(folder, head, color)
		-- 붉은 머리띠 (혼령각인 느낌)
		addPart(folder, head, { Size = Vector3.new(1.25, 0.18, 1.25), Color = color, Material = Enum.Material.Fabric },
			CFrame.new(0, 0.3, 0))
	end,
	Human = function() end,
}

local function makeNameTag(player: Player, head: BasePart)
	local gui = Instance.new("BillboardGui")
	gui.Name = "NameTag"
	gui.Size = UDim2.fromOffset(220, 54)
	gui.StudsOffset = Vector3.new(0, 2.6, 0)
	gui.MaxDistance = 80
	gui.AlwaysOnTop = false
	gui.Adornee = head
	gui.PlayerToHideFrom = player -- 12-16 사용자: 내 이름표가 내 화면 가운데(몬스터 정면)를 가림 → 내 화면에서만 숨김

	local top = Instance.new("TextLabel")
	top.Name = "Top"
	top.BackgroundTransparency = 1
	top.Size = UDim2.new(1, 0, 0.55, 0)
	top.FontFace = UITheme.Bold
	top.TextScaled = true
	top.TextColor3 = Color3.new(1, 1, 1)
	top.TextStrokeTransparency = 0.4
	top.Parent = gui

	local bottom = Instance.new("TextLabel")
	bottom.Name = "Bottom"
	bottom.BackgroundTransparency = 1
	bottom.Position = UDim2.new(0, 0, 0.55, 0)
	bottom.Size = UDim2.new(1, 0, 0.45, 0)
	bottom.FontFace = UITheme.Bold
	bottom.TextScaled = true
	bottom.TextColor3 = Color3.fromRGB(220, 220, 220)
	bottom.TextStrokeTransparency = 0.5
	bottom.Parent = gui

	local function refresh()
		local race = Races.list[player:GetAttribute("Race") or ""]
		local job = Jobs.list[player:GetAttribute("Job") or ""]
		top.Text = (race and ("[" .. race.name .. "] ") or "") .. player.DisplayName
		top.TextColor3 = race and race.color or Color3.new(1, 1, 1)
		-- 12-11 약탈자 낙인: 빨간 이름, 상위 10명은 「악명 n위」
		if player:GetAttribute("Looter") then
			local rank = player:GetAttribute("LooterRank")
			top.Text = (if rank then "[악명 " .. rank .. "위] " else "[약탈자] ") .. player.DisplayName
			top.TextColor3 = Color3.fromRGB(226, 70, 60)
		end
		-- VIP(12-11 8단계): 이름 앞 금빛 VIP
		if player:GetAttribute("Pass_VIP") then
			top.Text = '<font color="#E8C877">VIP</font> ' .. top.Text
		end
		bottom.Text = string.format("Lv %d%s", player:GetAttribute("Level") or 1, job and (" · " .. job.name) or "")
	end
	top.RichText = true
	refresh()
	for _, attr in { "Race", "Job", "Level", "Looter", "LooterRank", "Pass_VIP" } do
		player:GetAttributeChangedSignal(attr):Connect(refresh)
	end

	gui.Parent = head
end

local function applyAppearance(player: Player, character: Model)
	local head = character:WaitForChild("Head", 10) :: BasePart?
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not head or not humanoid then
		return
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None

	local old = character:FindFirstChild("RaceAccents")
	if old then
		old:Destroy()
	end
	local raceId = player:GetAttribute("Race")
	local race = Races.list[raceId or ""]
	if race then
		local folder = Instance.new("Folder")
		folder.Name = "RaceAccents"
		folder.Parent = character
		ACCENTS[raceId](folder, head, race.accent or race.color)
	end
	if not head:FindFirstChild("NameTag") then
		makeNameTag(player, head)
	end
end

function RaceService.start()
	PlayerData.onLoaded(function(player: Player, data)
		if data.race == "" then
			local rolled = Races.roll(rng)
			PlayerData.update(player, function(d)
				d.race = rolled
				d.stats.race = Stats.rollRace(rolled, rng) -- 종족 기본값: 세부 스탯마다 랜덤
			end)
			PlayerData.bumpStats(player)
			-- 이번 접속에서 처음 뽑았다는 표시 (화면에서 뽑기 연출)
			player:SetAttribute("RaceJustRolled", true)
		end
		if player.Character then
			task.spawn(applyAppearance, player, player.Character)
		end
	end)

	-- 종족 다시 뽑기: 남은 횟수(무료·코드·변경권)를 1 쓰고, 지금 종족을 뺀 나머지에서 뽑는다
	local lastReroll: { [Player]: number } = {}
	Remotes.RerollRace.OnServerEvent:Connect(function(player: Player)
		if os.clock() - (lastReroll[player] or 0) < 1.5 then
			return
		end
		lastReroll[player] = os.clock()
		local data = PlayerData.get(player)
		if not data or data.race == "" then
			return
		end
		if data.raceRerolls <= 0 then
			Remotes.Notify:FireClient(player, "뽑기 없음", "warn")
			return
		end
		local newRace = Races.rollExcept(rng, data.race)
		PlayerData.update(player, function(d)
			d.raceRerolls -= 1
			d.race = newRace
			d.stats.race = Stats.rollRace(newRace, rng) -- 다시 뽑으면 기본값도 새로 굴림
			require(script.Parent.RaceEnhService).onRaceChanged(d) -- 종족 강화: 단계는 새 종족으로 옮기고 고른 것은 비움(12-10)
		end)
		PlayerData.bumpStats(player)
		if player.Character then
			task.spawn(applyAppearance, player, player.Character)
		end
		Remotes.RaceRolled:FireClient(player, newRace)
		task.spawn(PlayerData.save, player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastReroll[player] = nil
	end)

	local function hook(player: Player)
		player.CharacterAdded:Connect(function(character)
			if player:GetAttribute("DataLoaded") then
				applyAppearance(player, character)
			end
		end)
	end
	Players.PlayerAdded:Connect(hook)
	for _, player in Players:GetPlayers() do
		hook(player)
	end
end

return RaceService
