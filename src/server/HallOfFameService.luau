-- 명예의 전당 (12-05): 받침대 4개 위에 부문별 1등 플레이어 캐릭터(아바타 그대로)를 세운다.
--   부문(사용자 확정 12-05): 종합 최강(종합 전투 지수) · 최다 처치 · 최다 클리어(10층 클리어 횟수) · 로벅스 사용
--   범위·주기: 전 서버 통합(OrderedDataStore), 1시간마다 다시 읽어 1등이 바뀌면 석상 교체
--   내 기록은 접속 중 10분마다 + 나갈 때 바뀐 것만 올린다.
--   받침대 자리: 명예의 전당 모델(Plaza.명예의 전당) 안 x 45, 윗면 y 8.8, 정면 −X(큰길 쪽) — 레이로 잰 값
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local UITheme = require(ReplicatedStorage.Shared.Config.UITheme)
local StoreName = require(script.Parent.StoreName) -- 스튜디오는 저장소를 따로
local PlayerData = require(script.Parent.PlayerData)

local HallOfFame = {}

local REFRESH = 3600 -- 1등 다시 읽기(초)
local SUBMIT = 600 -- 내 기록 올리기(초)
local STORE_PREFIX = "HallOfFame_v1_"
local STATUE_SCALE = 1.35
local GOLD = Color3.fromRGB(226, 190, 110)
local DIM = Color3.fromRGB(196, 186, 166)

-- 받침대 4개: 포탈 쪽(−z)부터
local PEDESTAL_X, PEDESTAL_TOP, FRONT_X = 45, 8.8, 42.95
local CATS = {
	{
		id = "power", label = "종합 최강", unit = "",
		z = -314,
		get = function(player: Player, _d)
			return player:GetAttribute("Power") or 0
		end,
	},
	{
		id = "kills", label = "최다 처치", unit = "마리",
		z = -302,
		get = function(_p, d)
			local n = 0
			for _, k in (d.codex and d.codex.kills) or {} do
				n += k
			end
			return n
		end,
	},
	{
		id = "clears", label = "최다 클리어", unit = "회",
		z = -289,
		get = function(_p, d)
			return (d.hof and d.hof.clears) or 0
		end,
	},
	{
		id = "robux", label = "로벅스 사용", unit = "R$",
		z = -276.5,
		get = function(_p, d)
			return (d.hof and d.hof.robux) or 0
		end,
	},
}

local stores: { [string]: OrderedDataStore } = {}
local submitted: { [Player]: { [string]: number } } = {}
local tops: { [string]: { userId: number, name: string, value: number }? } = {}
local hallFolder: Folder? = nil

local function comma(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

local function fmt(cat, v: number): string
	if cat.unit == "R$" then
		return "R$ " .. comma(v)
	end
	return comma(v) .. (if cat.unit ~= "" then " " .. cat.unit else "")
end

local function storeOf(cat): OrderedDataStore?
	if stores[cat.id] then
		return stores[cat.id]
	end
	local ok, s = pcall(function()
		return DataStoreService:GetOrderedDataStore(StoreName(STORE_PREFIX .. cat.id))
	end)
	if ok then
		stores[cat.id] = s
		return s
	end
	return nil
end

-- 내 기록 올리기(바뀐 것만)
local function submit(player: Player)
	local d = PlayerData.get(player)
	if not d then
		return
	end
	local last = submitted[player] or {}
	submitted[player] = last
	for _, cat in CATS do
		local v = math.floor(cat.get(player, d) or 0)
		if v > 0 and last[cat.id] ~= v then
			local s = storeOf(cat)
			if s then
				local ok, err = pcall(function()
					s:SetAsync("u_" .. player.UserId, v)
				end)
				if ok then
					last[cat.id] = v
				else
					warn("[HallOfFame] 기록 저장 실패:", cat.id, err)
				end
			end
		end
	end
end

-- 받침대 앞 이름판
local function plaque(cat): TextLabel
	local folder = hallFolder :: Folder
	local old = folder:FindFirstChild("Plaque_" .. cat.id)
	if old then
		old:Destroy()
	end
	local p = Instance.new("Part")
	p.Name = "Plaque_" .. cat.id
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Slate
	p.Color = Color3.fromRGB(28, 24, 22)
	p.Size = Vector3.new(0.12, 2.6, 4.2)
	p.CFrame = CFrame.new(FRONT_X, 6.1, cat.z)
	p.Parent = folder
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Left -- −X(큰길 쪽)
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 60
	sg.LightInfluence = 0.4
	sg.MaxDistance = 90
	sg.Parent = p
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Parent = sg
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(150, 120, 62)
	stroke.Thickness = 4
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = frame
	local function label(y: number, h: number, size: number, color: Color3, font: Font, text: string): TextLabel
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Position = UDim2.new(0, 12, 0, y)
		t.Size = UDim2.new(1, -24, 0, h)
		t.FontFace = font
		t.TextSize = size
		t.TextColor3 = color
		t.TextStrokeColor3 = Color3.new(0, 0, 0)
		t.TextStrokeTransparency = 0.3
		t.TextScaled = false
		t.TextTruncate = Enum.TextTruncate.AtEnd
		t.Text = text
		t.Parent = frame
		return t
	end
	label(12, 34, 30, GOLD, UITheme.Heavy, cat.label)
	local line = Instance.new("Frame")
	line.BorderSizePixel = 0
	line.BackgroundColor3 = Color3.fromRGB(150, 120, 62)
	line.Position = UDim2.new(0.2, 0, 0, 52)
	line.Size = UDim2.new(0.6, 0, 0, 2)
	line.Parent = frame
	local name = label(62, 40, 34, Color3.fromRGB(240, 232, 214), UITheme.Bold, "")
	name.Name = "Who"
	local val = label(106, 34, 26, DIM, UITheme.Bold, "")
	val.Name = "Value"
	return name
end

-- 받침대 위 캐릭터: 그 플레이어 아바타 그대로(사용자 12-05 「본인 캐릭터 올려줘야지」)
local function buildStatue(cat, userId: number)
	local folder = hallFolder :: Folder
	local ok, rig = pcall(function()
		return Players:CreateHumanoidModelFromUserId(userId)
	end)
	if not ok or not rig then
		warn("[HallOfFame] 아바타를 못 불러옴:", userId, rig)
		return
	end
	rig.Name = "Statue_" .. cat.id
	for _, s in rig:GetDescendants() do
		if s:IsA("Script") or s:IsA("LocalScript") then
			s:Destroy()
		elseif s:IsA("BasePart") then
			-- 몸통 중심만 고정하고 나머지는 관절(Motor6D)로 붙어 있게(전부 고정하면 관절이 맞춰지기 전 자리에 굳어 팔다리가 뜯겨 보임)
			s.Anchored = s.Name == "HumanoidRootPart"
			s.CanCollide = false
			s.CanTouch = false
			s.CanQuery = false
		end
	end
	local hum = rig:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.BreakJointsOnDeath = false
		hum.EvaluateStateMachine = false
	end
	rig:ScaleTo(STATUE_SCALE)
	-- 발바닥을 받침대 윗면에(NPC처럼 HipHeight 기준 — 부모에 넣기 전 바운딩 박스는 팔다리가 덜 맞춰져 떠 보임), 큰길(−X)을 보게
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart?
	local lift = if hum and root then hum.HipHeight + root.Size.Y / 2 else 3 * STATUE_SCALE
	local pos = Vector3.new(PEDESTAL_X, PEDESTAL_TOP + lift, cat.z)
	rig:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(-1, 0, 0)))
	-- 발밑 은은한 금빛
	if root then
		local glow = Instance.new("PointLight")
		glow.Color = Color3.fromRGB(255, 205, 130)
		glow.Brightness = 0.7
		glow.Range = 9
		glow.Shadows = false
		glow.Parent = root
	end
	-- 아바타를 받는 동안 다른 갱신이 끼어들 수 있으니 옛 석상은 마지막에 지운다
	for _, old in folder:GetChildren() do
		if old.Name == "Statue_" .. cat.id then
			old:Destroy()
		end
	end
	rig.Parent = folder
end

local function applyTop(cat, top)
	local who = plaque(cat)
	local val = (who.Parent :: Frame):FindFirstChild("Value") :: TextLabel
	if top then
		who.Text = top.name
		val.Text = fmt(cat, top.value)
	else
		who.Text = "아직 없음"
		who.TextColor3 = DIM
		val.Text = "—"
		local old = (hallFolder :: Folder):FindFirstChild("Statue_" .. cat.id)
		if old then
			old:Destroy()
		end
	end
end

local function displayName(userId: number): string
	local ok, infos = pcall(function()
		return game:GetService("UserService"):GetUserInfosByUserIdsAsync({ userId })
	end)
	if ok and infos and infos[1] then
		return infos[1].DisplayName
	end
	local ok2, n = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	return if ok2 and n then n else "알 수 없는 탐험가"
end

-- 1등 다시 읽기(한 번에 하나만)
local refreshing = false
local function refresh()
	if refreshing then
		return
	end
	refreshing = true
	for _, cat in CATS do
		local s = storeOf(cat)
		local top = nil
		if s then
			local ok, pages = pcall(function()
				return s:GetSortedAsync(false, 1)
			end)
			if ok and pages then
				local e = pages:GetCurrentPage()[1]
				if e and e.value > 0 then
					local uid = tonumber((tostring(e.key):gsub("^u_", "")))
					if uid then
						top = { userId = uid, value = e.value, name = "" }
					end
				end
			else
				warn("[HallOfFame] 순위 읽기 실패:", cat.id, pages)
			end
		end
		local prev = tops[cat.id]
		if top then
			top.name = if prev and prev.userId == top.userId then prev.name else displayName(top.userId)
		end
		tops[cat.id] = top
		applyTop(cat, top)
		if top and (not prev or prev.userId ~= top.userId or not (hallFolder :: Folder):FindFirstChild("Statue_" .. cat.id)) then
			buildStatue(cat, top.userId)
		end
	end
	refreshing = false
end

function HallOfFame.start()
	local plaza = workspace:WaitForChild("Plaza", 10)
	local hall = plaza and plaza:FindFirstChild("명예의 전당")
	if not hall then
		warn("[HallOfFame] 명예의 전당 건물 없음")
		return
	end
	local f = Instance.new("Folder")
	f.Name = "HallOfFame"
	f.Parent = hall
	hallFolder = f

	Players.PlayerRemoving:Connect(function(player)
		task.spawn(function()
			submit(player)
			submitted[player] = nil
		end)
	end)
	game:BindToClose(function()
		for _, p in Players:GetPlayers() do
			pcall(submit, p)
		end
	end)

	Remotes.HallAction.OnServerEvent:Connect(function(player, kind)
		if kind ~= "info" then
			return
		end
		local d = PlayerData.get(player)
		local rows = {}
		for _, cat in CATS do
			local t = tops[cat.id]
			table.insert(rows, {
				label = cat.label,
				top = if t then string.format("%s (%s)", t.name, fmt(cat, t.value)) else "아직 없음",
				mine = if d then fmt(cat, math.floor(cat.get(player, d) or 0)) else "—",
			})
		end
		Remotes.HallInfo:FireClient(player, rows)
	end)

	task.spawn(function()
		task.wait(8) -- 데이터 불러오기 뒤
		refresh()
		local sinceRefresh, sinceSubmit = 0, 0
		while true do
			task.wait(30)
			sinceRefresh += 30
			sinceSubmit += 30
			if sinceSubmit >= SUBMIT then
				sinceSubmit = 0
				for _, p in Players:GetPlayers() do
					task.spawn(submit, p)
				end
			end
			if sinceRefresh >= REFRESH then
				sinceRefresh = 0
				refresh()
			end
		end
	end)
end

-- 개발용: 바로 기록 올리고 다시 읽기(DevCommands /hof)
function HallOfFame.forceRefresh()
	for _, p in Players:GetPlayers() do
		submit(p)
	end
	refresh()
end

return HallOfFame
