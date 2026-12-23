-- 몬스터 체력바 (12-02 시안 1 확정)
--   머리 위 바: 깎인 만큼 하얀 지연 띠가 잠깐 남았다가 따라 줄어든다
--   정예·필드 보스(Boss 속성, 12-03): 화면 위 가운데에 판 없이 「◆ 정예 이름」 + 긴 눈금 막대(지연 띠 + 숫자)
-- 수치는 서버가 몬스터 모델 속성(Hp·MaxHp·Elite·DisplayName)으로 준다. 여기는 보여주기만.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local MonsterLevels = require(ReplicatedStorage.Shared.Config.MonsterLevels)
local C = UIKit.C
local new = UIKit.new

local player = Players.LocalPlayer
local MonsterBars = {}

local LAG_HOLD = 0.35 -- 깎이고 이만큼 그대로 있다가
local LAG_TIME = 0.45 -- 이 시간 동안 따라 내려간다
local LAG_COLOR = Color3.fromRGB(239, 233, 220)
local SHOW_RANGE = 30 -- 이 안의 정예는 큰 바를 띄운다
local KEEP_RANGE = 50 -- 이미 띄운 정예(또는 싸우던 정예)는 이만큼 멀어질 때까지 유지

local function comma(n: number): string
	local s = tostring(math.max(0, math.floor(n + 0.5)))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

-- 지연 띠 하나: fill 이 줄면 hold 뒤에 lag 를 fill 까지 줄인다. 늘면 바로 맞춘다
local function makeLag(lag: Frame)
	local token = 0
	return function(frac: number)
		token += 1
		if frac >= lag.Size.X.Scale then
			lag.Size = UDim2.fromScale(frac, 1)
			return
		end
		local my = token
		task.delay(LAG_HOLD, function()
			if my == token and lag.Parent then
				TweenService:Create(lag, TweenInfo.new(LAG_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Size = UDim2.fromScale(frac, 1),
				}):Play()
			end
		end)
	end
end

---------------------------------------------------------------- 머리 위 바
-- 상태 이상 글자(바 아래): 서버가 모델 속성 Status 에 "stun,poison:3" 처럼 준다
local STATUS_TEXT = {
	stun = { "기절", "#FFE178" }, freeze = { "빙결", "#96DCFF" }, fear = { "공포", "#BE8CF0" },
	root = { "속박", "#AAC86E" }, slow = { "둔화", "#8CB4FF" }, burn = { "화상", "#FF9646" },
	poison = { "독", "#8CDC5A" }, bleed = { "출혈", "#E65050" }, taunt = { "도발", "#FF825A" },
	mark = { "표식", "#FF5A5A" },
}

local function statusText(key: string): string
	local out = {}
	for part in string.gmatch(key, "[^,]+") do
		local k, n = string.match(part, "^(%a+):?(%d*)$")
		local e = k and STATUS_TEXT[k]
		if e then
			table.insert(out, string.format('<font color="%s">%s%s</font>', e[2], e[1], if n ~= "" then " " .. n else ""))
		end
	end
	return table.concat(out, " ")
end

-- 12-23 「Lv.3」: 내 레벨과의 차이로 색(빨강 = 내 피해가 크게 줆 · 회색 = 경험치 거의 없음)
local function lvText(model: Instance): string
	local lv = model:GetAttribute("Lv")
	if type(lv) ~= "number" then
		return ""
	end
	return string.format('<font color="%s">Lv.%d</font> ', MonsterLevels.color(player:GetAttribute("Level") or 1, lv), lv)
end

local function hookHeadBar(model: Instance)
	local bar = model:WaitForChild("Bar", 5)
	local back = bar and bar:WaitForChild("Back", 5)
	local fill = back and back:WaitForChild("Fill", 5) :: Frame?
	local lag = back and back:WaitForChild("Lag", 5) :: Frame?
	if not fill or not lag then
		return
	end
	local follow = makeLag(lag)
	fill:GetPropertyChangedSignal("Size"):Connect(function()
		follow(fill.Size.X.Scale)
	end)
	-- 상태 이상 줄: 바 아래에 한 줄 더(이 화면에서만 바 높이를 늘린다)
	bar.Size = UDim2.fromOffset(bar.Size.X.Offset, 38)
	local label = UIKit.outline(UIKit.text({
		Name = "Status", Position = UDim2.fromOffset(-20, 24), Size = UDim2.new(1, 40, 0, 12),
		TextSize = 10, RichText = true, Text = "", Parent = bar,
	}), nil, 1)
	local function refresh()
		label.Text = statusText(model:GetAttribute("Status") or "")
	end
	model:GetAttributeChangedSignal("Status"):Connect(refresh)
	refresh()
	-- 이름 앞 레벨: 이름 글자는 서버 것, 레벨은 내 화면에서만(사람마다 색이 다름)
	local nameLabel = bar:FindFirstChildOfClass("TextLabel")
	if nameLabel then
		local lvLabel = nameLabel:Clone()
		lvLabel.Name = "Lv"
		lvLabel.Parent = bar
		nameLabel.TextTransparency, nameLabel.TextStrokeTransparency = 1, 1 -- 원래 글자는 감추고 레벨을 붙인 글자로
		lvLabel.Size = UDim2.new(1, 80, 0, 14)
		lvLabel.Position = UDim2.fromOffset(-40, 0)
		local function paint()
			lvLabel.Text = lvText(model) .. nameLabel.Text
			lvLabel.TextColor3 = nameLabel.TextColor3
		end
		nameLabel:GetPropertyChangedSignal("Text"):Connect(paint)
		nameLabel:GetPropertyChangedSignal("TextColor3"):Connect(paint)
		model:GetAttributeChangedSignal("Lv"):Connect(paint)
		local conn = player:GetAttributeChangedSignal("Level"):Connect(paint)
		model.Destroying:Connect(function()
			conn:Disconnect()
		end)
		paint()
	end
end

---------------------------------------------------------------- 정예 큰 체력바
local function buildEliteBar()
	local gui = new("ScreenGui", {
		Name = "EliteBar", ResetOnSpawn = false, IgnoreGuiInset = false, DisplayOrder = 4,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui"),
	})
	local holder = new("CanvasGroup", {
		Name = "Holder", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 52), -- 던전 진행 표시 띠 아래
		Size = UDim2.fromOffset(580, 74), BackgroundTransparency = 1, GroupTransparency = 1, Visible = false, Parent = gui,
	})
	local name = UIKit.outline(UIKit.text({
		Name = "Name", Size = UDim2.new(1, 0, 0, 30), TextSize = 25, RichText = true, Text = "", Parent = holder,
	}))
	-- 금빛 안쪽선(1px) → 검은 두꺼운 테두리(2px) → 움푹한 칸
	local rim = new("Frame", {
		Name = "Rim", Position = UDim2.fromOffset(0, 37), Size = UDim2.new(1, 0, 0, 32),
		BackgroundColor3 = C.INNER, BorderSizePixel = 0, Parent = holder,
	})
	local back = new("Frame", {
		Name = "Back", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6),
		BackgroundColor3 = C.WELL, BorderSizePixel = 0, ClipsDescendants = true, Parent = rim,
	})
	new("UIStroke", { Color = C.EDGE, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = back })
	local lag = new("Frame", { Name = "Lag", Size = UDim2.fromScale(1, 1), BackgroundColor3 = LAG_COLOR, BorderSizePixel = 0, ZIndex = 1, Parent = back })
	local fill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.HP, BorderSizePixel = 0, ZIndex = 2, Parent = back })
	for i = 1, 9 do
		new("Frame", {
			Position = UDim2.new(i / 10, 0, 0, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = C.EDGE,
			BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 3, Parent = back,
		})
	end
	local num = UIKit.outline(UIKit.text({ Name = "Num", Size = UDim2.fromScale(1, 1), TextSize = 17, Text = "", ZIndex = 4, Parent = back }))
	return holder, name, fill, lag, num
end

function MonsterBars.start()
	local folder = Workspace:WaitForChild("Monsters")
	for _, m in folder:GetChildren() do
		task.spawn(hookHeadBar, m)
	end
	folder.ChildAdded:Connect(function(m)
		hookHeadBar(m)
	end)

	local holder, nameLabel, fill, lag, num = buildEliteBar()
	local follow = makeLag(lag)
	local current: Model? = nil
	local dyingUntil = 0 -- 쓰러뜨린 정예: 0이 된 바를 잠깐 더 보여 준다
	local shown = false
	local hideToken = 0

	local function show(on: boolean)
		if on == shown then
			return
		end
		shown = on
		hideToken += 1
		local my = hideToken
		if on then
			holder.Visible = true
			TweenService:Create(holder, TweenInfo.new(0.2), { GroupTransparency = 0 }):Play()
		else
			TweenService:Create(holder, TweenInfo.new(0.3), { GroupTransparency = 1 }):Play()
			task.delay(0.3, function()
				if my == hideToken then
					holder.Visible = false
				end
			end)
		end
	end

	local function setTarget(m: Model?)
		current = m
		if not m then
			return
		end
		local tag = if m:GetAttribute("Named") then '<font color="#E0503C">◆ 네임드</font> '
			elseif m:GetAttribute("Guardian") then '<font color="#B48CE8">◆ 균열 수호자</font> '
			elseif m:GetAttribute("Raid") then '<font color="#C04A3A">◆ 레이드</font> '
			elseif m:GetAttribute("Boss") then '<font color="#E07A4E">◆ 필드 보스</font> ' else '<font color="#D6B46C">◆ 정예</font> '
		nameLabel.Text = tag .. lvText(m) .. tostring(m:GetAttribute("DisplayName") or m.Name)
		local frac = math.clamp((m:GetAttribute("Hp") or 0) / math.max(1, m:GetAttribute("MaxHp") or 1), 0, 1)
		fill.Size = UDim2.fromScale(frac, 1)
		lag.Size = UDim2.fromScale(frac, 1)
	end

	local function alive(m: Instance?): boolean
		return m ~= nil and m.Parent == folder and (m:GetAttribute("Hp") or 0) > 0
	end

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then
			return
		end
		acc = 0
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			show(false)
			return
		end
		-- 지금 보이는 정예가 살아 있고 너무 멀지 않으면 유지, 아니면 가까운 정예(깎인 쪽 우선)를 고른다
		local function dist(m: Model): number
			return (m:GetPivot().Position - root.Position).Magnitude
		end
		local now = os.clock()
		if dyingUntil > 0 then
			if now < dyingUntil then
				return
			end
			dyingUntil = 0
			current = nil
			show(false)
			return
		end
		if current and (current:GetAttribute("Hp") or 0) <= 0 then -- 쓰러뜨림: 0까지 보여 주고 잠깐 뒤 사라진다
			fill.Size = UDim2.fromScale(0, 1)
			follow(0)
			num.Text = "0 / " .. comma(current:GetAttribute("MaxHp") or 0)
			dyingUntil = now + 0.8
			return
		end
		if not (alive(current) and dist(current :: Model) <= KEEP_RANGE * (if current and current:GetAttribute("Boss") then 2 else 1)) then
			local best, bestScore = nil, math.huge
			for _, m in folder:GetChildren() do
				if m:IsA("Model") and (m:GetAttribute("Elite") or m:GetAttribute("Boss")) and alive(m) then
					local d = dist(m)
					local damaged = (m:GetAttribute("Hp") or 0) < (m:GetAttribute("MaxHp") or 0)
					local reach = if m:GetAttribute("Boss") then 2 else 1 -- 필드 보스는 더 멀리서부터 띄운다
					if d <= SHOW_RANGE * reach or (damaged and d <= KEEP_RANGE * reach) then
						local score = d - (if damaged then 20 else 0)
						if score < bestScore then
							best, bestScore = m, score
						end
					end
				end
			end
			if best ~= current then
				setTarget(best)
			end
		end
		local m = current
		if not m then
			show(false)
			return
		end
		local hp, maxHp = m:GetAttribute("Hp") or 0, math.max(1, m:GetAttribute("MaxHp") or 1)
		local frac = math.clamp(hp / maxHp, 0, 1)
		if math.abs(fill.Size.X.Scale - frac) > 1e-4 then
			fill.Size = UDim2.fromScale(frac, 1)
			follow(frac)
		end
		num.Text = comma(hp) .. " / " .. comma(maxHp)
		show(true)
	end)
end

return MonsterBars
