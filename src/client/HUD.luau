-- 화면 UI. 원칙: 글은 짧게, 색·배치·아이콘으로 의미를 전한다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local UserInputService = game:GetService("UserInputService")

local UITheme = require(ReplicatedStorage.Shared.Config.UITheme)
local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Products = require(ReplicatedStorage.Shared.Config.Products)

local player = Players.LocalPlayer
local HUD = {}

local PANEL = Color3.fromRGB(22, 20, 28)
local CARD = Color3.fromRGB(38, 35, 48)
local GOLD = Color3.fromRGB(235, 190, 90)
local STONE = Color3.fromRGB(170, 120, 255)
local BAD = Color3.fromRGB(240, 110, 100)
local DIM = Color3.fromRGB(160, 155, 175)

local function new(className: string, props: { [string]: any }, children: { Instance }?)
	local inst = Instance.new(className)
	for k, v in props do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

local function corner(r: number)
	return new("UICorner", { CornerRadius = UDim.new(0, r) })
end

local function text(props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.FontFace = props.FontFace or UITheme.Bold
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Center
	return new("TextLabel", props)
end

local function button(props)
	props.FontFace = props.FontFace or UITheme.Bold
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.AutoButtonColor = true
	return new("TextButton", props, { corner(8) })
end

function HUD.start(camera)
	local gui = new("ScreenGui", { Name = "HUD", ResetOnSpawn = false, IgnoreGuiInset = true, Parent = player:WaitForChild("PlayerGui") })

	local crosshair = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(6, 6),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.2, Parent = gui,
	}, { corner(3) })

	-- 상태 패널(왼쪽 위): 큰 레벨 칸 · 종족·직업 · 경험치 막대
	local K = UIKit.C
	local panel = UIKit.panel({ Name = "Status", Position = UDim2.fromOffset(18, 62), Size = UDim2.fromOffset(300, 92), Parent = gui })
	local lvBox = new("Frame", { Position = UDim2.fromOffset(12, 11), Size = UDim2.fromOffset(60, 60), BackgroundColor3 = K.WELL, BorderSizePixel = 0, Parent = panel })
	new("UIStroke", { Color = K.INNER, Thickness = 1, Parent = lvBox })
	UIKit.text({ Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, 14), Text = "LV", TextSize = 12, TextColor3 = K.DIM, Parent = lvBox })
	local levelText = UIKit.text({ Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 38), TextSize = 32, FontFace = UIKit.FontHeavy, TextColor3 = K.GOLD, Parent = lvBox })
	-- 종족 · 직업: 고정 글자라 본명조 그림 라벨 두 개를 이어 붙인다
	local raceHolder, setRaceName = UIKit.label({ Position = UDim2.fromOffset(86, 14), Size = UDim2.fromOffset(110, 26), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
	local titleDot = new("Frame", { Size = UDim2.fromOffset(4, 4), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = K.DIM, BorderSizePixel = 0, Parent = panel })
	local jobHolder, setJobName = UIKit.label({ Size = UDim2.fromOffset(110, 26), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, Parent = panel })
	local function labelWidth(holder: Frame): number
		local g = holder:FindFirstChild("Glyph") :: ImageLabel
		if g and g.Visible then
			return g.Size.X.Offset
		end
		local t = holder:FindFirstChild("Text") :: TextLabel
		return t and t.TextBounds.X or 0
	end
	local function placeTitle()
		local x = 86 + labelWidth(raceHolder) + 10
		titleDot.Position = UDim2.fromOffset(x, 27)
		jobHolder.Position = UDim2.fromOffset(x + 10, 14)
	end
	local expBack = new("Frame", { Position = UDim2.new(0, 12, 1, -13), Size = UDim2.new(1, -24, 0, 4), BackgroundColor3 = Color3.fromRGB(40, 38, 42), BorderSizePixel = 0, Parent = panel })
	local expFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = K.EXP, BorderSizePixel = 0, Parent = expBack })
	local noSave = new("Frame", { -- 스튜디오에서 저장이 꺼져 있을 때만 보이는 빨간 점
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = K.BAD, Visible = false, ZIndex = 10, Parent = panel,
	}, { corner(4) })

	-- 재화(오른쪽 위): 금화·마석 칸
	local function wallet(y: number, icon, color: Color3)
		local f = UIKit.panel({ small = true, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, y), Size = UDim2.fromOffset(170, 40), Parent = gui })
		icon(f, UDim2.fromOffset(10, 9), 22)
		return UIKit.text({ Position = UDim2.fromOffset(40, 6), Size = UDim2.new(1, -52, 0, 28), TextSize = 22, FontFace = UIKit.FontHeavy, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Right, Parent = f })
	end
	local goldText = wallet(62, UIKit.coin, K.COIN)
	local stoneText = wallet(110, UIKit.gem, K.GEM)

	local function comma(n: number): string
		local s = tostring(math.floor(n))
		local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
		return (out:gsub("^,", ""))
	end

	local function refresh()
		local race = Races.list[player:GetAttribute("Race") or ""]
		local job = Jobs.list[player:GetAttribute("Job") or ""]
		setRaceName(race and race.name or "?", race and race.color or K.TEXT)
		setJobName(job and job.name or "", K.TEXT)
		titleDot.Visible = job ~= nil
		task.defer(placeTitle)
		levelText.Text = tostring(player:GetAttribute("Level") or 1)
		expFill.Size = UDim2.fromScale(math.clamp((player:GetAttribute("Exp") or 0) / (player:GetAttribute("ExpNext") or 1), 0, 1), 1)
		goldText.Text = comma(player:GetAttribute("Gold") or 0)
		stoneText.Text = comma(player:GetAttribute("Manastone") or 0)
		noSave.Visible = player:GetAttribute("DataSaving") == false
	end
	player.AttributeChanged:Connect(refresh)
	refresh()

	-- 알림 토스트
	local toast = text({
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 80), Size = UDim2.fromOffset(260, 36),
		BackgroundColor3 = PANEL, BackgroundTransparency = 1, TextTransparency = 1, TextSize = 16, Parent = gui,
	})
	corner(10).Parent = toast
	local function notify(msg: string)
		toast.Text = msg
		toast.BackgroundTransparency = 0.2
		toast.TextTransparency = 0
		task.delay(2, function()
			if toast.Text == msg then
				TweenService:Create(toast, TweenInfo.new(0.4), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			end
		end)
	end
	Remotes.Notify.OnClientEvent:Connect(notify)

	-- 모달 틀 (닫기 X는 선택)
	local function modal(size: UDim2, withClose: boolean?)
		local dim = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Parent = gui })
		local box = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = size, BackgroundColor3 = PANEL, Parent = dim,
		}, { corner(14), new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18), PaddingTop = UDim.new(0, 16), PaddingBottom = UDim.new(0, 16) }) })
		camera.pushUI()
		crosshair.Visible = false
		local closed = false
		local function close()
			if closed then
				return
			end
			closed = true
			dim:Destroy()
			camera.popUI()
			crosshair.Visible = true
		end
		if withClose then
			button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 8, 0, -8), Size = UDim2.fromOffset(28, 28),
				BackgroundColor3 = CARD, Text = "✕", TextSize = 14, Parent = box }).Activated:Connect(close)
		end
		return box, close
	end

	-- 직업 선택: 카드 4장 (이름 · 역할 · 한마디)
	local jobOpen = false
	local function showJobSelect()
		if jobOpen or (player:GetAttribute("Job") or "") ~= "" then
			return
		end
		jobOpen = true
		local box, close = modal(UDim2.fromOffset(640, 230))
		text({ Size = UDim2.new(1, 0, 0, 26), Text = "직업 선택", TextSize = 20, Parent = box })
		local row = new("Frame", { Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -40), BackgroundTransparency = 1, Parent = box }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
		})
		for i, jobId in Jobs.order do
			local job = Jobs.list[jobId]
			local card = button({ LayoutOrder = i, Size = UDim2.new(0.25, -8, 1, 0), BackgroundColor3 = CARD, Text = "", Parent = row })
			new("UIStroke", { Color = job.color, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = card })
			text({ Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 32), Text = job.name, TextSize = 26, TextColor3 = job.color, Parent = card })
			text({ Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 0, 18), Text = job.role, TextSize = 13, TextColor3 = DIM, FontFace = UITheme.Bold, Parent = card })
			text({ Position = UDim2.fromOffset(0, 104), Size = UDim2.new(1, 0, 0, 20), Text = job.desc, TextSize = 14, FontFace = UITheme.Bold, Parent = card })
			card.Activated:Connect(function()
				Remotes.ChooseJob:FireServer(jobId)
			end)
		end
		local conn
		conn = player:GetAttributeChangedSignal("Job"):Connect(function()
			if (player:GetAttribute("Job") or "") ~= "" then
				conn:Disconnect()
				jobOpen = false
				close()
			end
		end)
	end

	-- 종족 창 (포지식 3단): 왼쪽 종족 능력 · 가운데 이름과 내 캐릭터 · 오른쪽 다시 뽑기 확률
	-- 뽑을 때는 가운데 이름이 빠르게 돌다가 느려지며 멈추고, 종족 색으로 번쩍한 뒤 캐릭터가 바뀐다.
	-- 배경은 검게 덮는다. 나중에 던전 느낌 그림을 RACE_BACKDROP에 넣으면 그 위에 깔린다.
	local RACE_BACKDROP = "" -- 예: "rbxassetid://123" (비우면 검은 배경)
	local raceWin = nil -- 열려 있는 종족 창

	local function rerollOdds(currentId: string): { [string]: number }
		local total = 0
		for _, id in Races.order do
			if id ~= currentId then
				total += Races.list[id].weight
			end
		end
		local out = {}
		for _, id in Races.order do
			out[id] = if id == currentId or total <= 0 then 0 else Races.list[id].weight / total
		end
		return out
	end

	local function openRaceWindow(onClose: (() -> ())?)
		if raceWin then
			return raceWin
		end
		local combatHud = player.PlayerGui:FindFirstChild("CombatHUD")
		if combatHud then
			combatHud.Enabled = false
		end
		camera.pushUI()
		crosshair.Visible = false

		-- 별도 화면 층(맨 위). 겹침 순서는 형제끼리만 비교(Sibling)
		local layer = new("ScreenGui", { Name = "RaceWindow", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player.PlayerGui })
		local root = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(7, 6, 9), BorderSizePixel = 0, Parent = layer })
		if RACE_BACKDROP ~= "" then
			new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = RACE_BACKDROP, ScaleType = Enum.ScaleType.Crop, ImageTransparency = 0.35, Parent = root })
		end
		local content = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(960, 620), BackgroundTransparency = 1, Parent = root })
		local fit = new("UIScale", { Parent = content })
		local function rescale()
			local vs = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
			fit.Scale = math.min(1, (vs.X - 24) / 960, (vs.Y - 24) / 620)
		end
		rescale()
		local scaleConn = workspace.CurrentCamera and workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

		-- 가운데: 제목 · 이름 · 캐릭터
		UIKit.label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(400, 26), Text = "현재 종족", TextSize = 22, TextColor3 = K.TEXT, Parent = content })
		local nameLbl, setName = UIKit.label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 28), Size = UDim2.fromOffset(420, 58), TextSize = 50, FontFace = UIKit.FontHeavy, Parent = content })
		local namePop = new("UIScale", { Parent = nameLbl })
		local flash = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 57), Size = UDim2.fromOffset(460, 70), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0, Parent = content })
		local vp = new("ViewportFrame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 96), Size = UDim2.fromOffset(320, 380), BackgroundTransparency = 1, Ambient = Color3.fromRGB(170, 160, 150), LightColor = Color3.fromRGB(255, 240, 220), LightDirection = Vector3.new(-0.4, -1, -0.6), Parent = content })
		local vpCam = new("Camera", { FieldOfView = 38, Parent = vp })
		vp.CurrentCamera = vpCam
		local function refreshModel()
			for _, old in vp:GetChildren() do
				if old:IsA("Model") then
					old:Destroy()
				end
			end
			local char = player.Character
			if not char then
				return
			end
			local was = char.Archivable
			char.Archivable = true
			local ok, model = pcall(function()
				return char:Clone()
			end)
			char.Archivable = was
			if not ok or not model then
				return
			end
			for _, d in model:GetDescendants() do
				if d:IsA("BaseScript") or d:IsA("BillboardGui") or d:IsA("ForceField") or d:IsA("Sound") then
					d:Destroy()
				elseif d:IsA("BasePart") then
					d.Anchored = true
				end
			end
			model:PivotTo(CFrame.new(0, 0, 0)) -- 캐릭터 앞(-Z)이 카메라 쪽
			model.Parent = vp
			vpCam.CFrame = CFrame.lookAt(Vector3.new(0, 0.6, -7.5), Vector3.new(0, 0.3, 0))
		end

		-- 왼쪽: 종족 능력
		local left = UIKit.panel({ Position = UDim2.fromOffset(0, 150), Size = UDim2.fromOffset(290, 200), Parent = content })
		UIKit.label({ Position = UDim2.fromOffset(18, 14), Size = UDim2.new(1, -36, 0, 24), Text = "종족 능력", TextSize = 20, TextColor3 = K.GOLD, TextXAlignment = Enum.TextXAlignment.Left, Parent = left })
		local function trait(y: number, label: string, color: Color3)
			local f = UIKit.panel({ small = true, Position = UDim2.fromOffset(16, y), Size = UDim2.new(1, -32, 0, 62), Parent = left })
			UIKit.label({ Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 16), Text = label, TextSize = 13, TextColor3 = K.DIM, TextXAlignment = Enum.TextXAlignment.Left, Parent = f })
			return UIKit.outline(UIKit.text({ Position = UDim2.fromOffset(12, 22), Size = UDim2.new(1, -24, 0, 34), TextSize = 17, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Parent = f }))
		end
		local proLbl = trait(50, "장점", K.GOOD)
		local conLbl = trait(122, "단점", K.BAD)

		-- 오른쪽: 다시 뽑기 확률 (지금 종족은 다시 나오지 않음)
		local right = UIKit.panel({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 150), Size = UDim2.fromOffset(270, 76 + #Races.order * 34), Parent = content })
		UIKit.label({ Position = UDim2.fromOffset(18, 14), Size = UDim2.new(1, -36, 0, 24), Text = "다시 뽑기 확률", TextSize = 20, TextColor3 = K.GOLD, TextXAlignment = Enum.TextXAlignment.Left, Parent = right })
		local oddsRows = {}
		for i, id in Races.order do
			local r = Races.list[id]
			local row = new("Frame", { Position = UDim2.fromOffset(18, 50 + (i - 1) * 34), Size = UDim2.new(1, -36, 0, 28), BackgroundTransparency = 1, Parent = right })
			new("Frame", { Position = UDim2.fromOffset(1, 10), Size = UDim2.fromOffset(8, 8), Rotation = 45, BackgroundColor3 = r.color, BorderSizePixel = 0, Parent = row })
			local _, setRow = UIKit.label({ Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -80, 1, 0), Text = r.name, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
			local _, setValue = UIKit.label({ Size = UDim2.fromScale(1, 1), TextSize = 17, TextColor3 = K.DIM, TextXAlignment = Enum.TextXAlignment.Right, Parent = row })
			oddsRows[id] = { setName = setRow, setValue = setValue }
		end

		-- 아래: 남은 뽑기 · 다시 뽑기 · 변경권 · 코드
		local leftCount = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -64, 0, 486), Size = UDim2.fromOffset(230, 22), BackgroundTransparency = 1, Parent = content })
		UIKit.label({ Size = UDim2.new(0.5, 6, 1, 0), Text = "남은 뽑기", TextSize = 17, TextColor3 = K.DIM, TextXAlignment = Enum.TextXAlignment.Right, Parent = leftCount })
		local countNum = UIKit.outline(UIKit.text({ Position = UDim2.new(0.5, 14, 0, 0), Size = UDim2.new(0.5, -14, 1, 0), TextSize = 18, TextColor3 = K.GOLD, TextXAlignment = Enum.TextXAlignment.Left, Parent = leftCount }))
		local rerollFrame, rerollBtn, setRerollText = UIKit.button({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -64, 0, 514), Size = UDim2.fromOffset(230, 60), Text = "다시 뽑기", TextSize = 27, Parent = content })
		local ticket = Products.list.RaceTicket
		local buyFrame, buyBtn = UIKit.button({ small = true, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 128, 0, 524), Size = UDim2.fromOffset(120, 42), Text = "변경권", TextSize = 18, TextColor3 = if ticket.id ~= 0 then K.GEM else K.DIM, Parent = content })
		local codeWrap = UIKit.panel({ small = true, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 524), Size = UDim2.fromOffset(230, 42), Parent = content })
		local codeBox = new("TextBox", {
			Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -84, 1, 0), BackgroundTransparency = 1, PlaceholderText = "코드 입력",
			PlaceholderColor3 = K.DIM, Text = "", ClearTextOnFocus = false, FontFace = UIKit.Font, TextSize = 16, TextColor3 = K.TEXT,
			TextXAlignment = Enum.TextXAlignment.Left, Parent = codeWrap,
		})
		local _, redeemBtn = UIKit.button({ small = true, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(64, 30), Text = "입력", TextSize = 15, TextColor3 = K.GOLD, Parent = codeWrap })
		local _, closeBtn = UIKit.button({ small = true, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(44, 44), Text = "X", TextSize = 20, Parent = content })

		local spinning = false
		local function setRace(id: string)
			local r = Races.list[id]
			if not r then
				return
			end
			setName(r.name, r.color)
			proLbl.Text = r.pro
			conLbl.Text = r.con
			local odds = rerollOdds(id)
			for oid, row in oddsRows do
				local cur = oid == id
				row.setName(Races.list[oid].name, if cur then Races.list[oid].color else K.TEXT)
				row.setValue(if cur then "지금" else string.format("%d%%", math.floor(odds[oid] * 100 + 0.5)), if cur then Races.list[oid].color else K.DIM)
			end
		end
		local function refreshCount()
			local n = player:GetAttribute("RaceRerolls") or 0
			countNum.Text = tostring(n)
			setRerollText("다시 뽑기", if n > 0 then K.GOLD else K.DIM)
		end
		local function setBusy(b: boolean)
			spinning = b
			rerollFrame.Visible = not b
			buyFrame.Visible = not b
			codeWrap.Visible = not b
			closeBtn.Parent.Visible = not b
			leftCount.Visible = not b
		end

		local win = {}
		local conns = {}
		function win.close()
			if spinning or not raceWin then
				return
			end
			raceWin = nil
			for _, c in conns do
				c:Disconnect()
			end
			if scaleConn then
				scaleConn:Disconnect()
			end
			layer:Destroy()
			camera.popUI()
			crosshair.Visible = true
			if combatHud then
				combatHud.Enabled = true
			end
			if onClose then
				onClose()
			end
		end
		-- 이름이 돌다가 finalId에서 멈춤
		function win.spin(finalId: string)
			setBusy(true)
			local order = Races.order
			local steps = 26
			local start = table.find(order, finalId) or 1
			for i = 1, steps do
				local id = order[((start + i - steps - 1) % #order) + 1]
				local r = Races.list[id]
				setName(r.name, r.color)
				namePop.Scale = 0.92
				TweenService:Create(namePop, TweenInfo.new(0.06), { Scale = 1 }):Play()
				task.wait(0.035 + (i / steps) ^ 2.2 * 0.26)
			end
			setRace(finalId)
			local r = Races.list[finalId]
			flash.BackgroundColor3 = r.color
			flash.BackgroundTransparency = 0.55
			TweenService:Create(flash, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1, Size = UDim2.fromOffset(620, 110) }):Play()
			namePop.Scale = 1.35
			TweenService:Create(namePop, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			task.delay(0.35, refreshModel) -- 서버가 종족 장식을 바꿀 시간을 조금 준다
			task.wait(0.5)
			flash.Size = UDim2.fromOffset(460, 70)
			setBusy(false)
			refreshCount()
		end

		table.insert(conns, rerollBtn.Activated:Connect(function()
			if spinning then
				return
			end
			if (player:GetAttribute("RaceRerolls") or 0) <= 0 then
				notify("뽑기 없음")
				return
			end
			setBusy(true)
			Remotes.RerollRace:FireServer()
			-- 서버가 거절하면(뽑기 부족 등) 결과가 안 오므로 잠시 뒤 버튼을 되살린다
			local before = player:GetAttribute("Race")
			task.delay(4, function()
				if raceWin == win and spinning and player:GetAttribute("Race") == before then
					setBusy(false)
				end
			end)
		end))
		table.insert(conns, buyBtn.Activated:Connect(function()
			if ticket.id ~= 0 then
				MarketplaceService:PromptProductPurchase(player, ticket.id)
			end
		end))
		local function submit()
			if codeBox.Text ~= "" then
				Remotes.RedeemCode:FireServer(codeBox.Text)
				codeBox.Text = ""
			end
		end
		table.insert(conns, redeemBtn.Activated:Connect(submit))
		table.insert(conns, codeBox.FocusLost:Connect(function(enter)
			if enter then
				submit()
			end
		end))
		table.insert(conns, closeBtn.Activated:Connect(win.close))
		table.insert(conns, player:GetAttributeChangedSignal("RaceRerolls"):Connect(refreshCount))

		setRace(player:GetAttribute("Race") or Races.order[1])
		refreshCount()
		refreshModel()
		raceWin = win
		return win
	end

	local function showRacePanel()
		if Races.list[player:GetAttribute("Race") or ""] then
			openRaceWindow()
		end
	end

	local function afterReveal()
		if (player:GetAttribute("Job") or "") == "" then
			showJobSelect()
		end
	end
	-- 서버가 새 종족을 뽑으면: 창이 열려 있으면 그 안에서 돌리고, 아니면 창을 열고 돌린다(처음 접속 포함)
	local function showRaceReveal(raceId: string, onDone: (() -> ())?)
		local win = raceWin or openRaceWindow(onDone)
		task.spawn(win.spin, raceId)
	end
	Remotes.RaceRolled.OnClientEvent:Connect(function(raceId: string)
		showRaceReveal(raceId)
	end)

	-- 메뉴 줄: 가방·장비·스탯·스킬·정수·종족·상점·설정
	local menuItems = {
		{ name = "가방", key = Enum.KeyCode.B },
		{ name = "장비", key = Enum.KeyCode.V },
		{ name = "스탯", key = Enum.KeyCode.C },
		{ name = "스킬", key = Enum.KeyCode.K },
		{ name = "정수", key = Enum.KeyCode.J },
		{ name = "종족", key = Enum.KeyCode.R, open = showRacePanel },
		{ name = "상점", key = Enum.KeyCode.P },
		{ name = "설정", key = Enum.KeyCode.N },
	}
	local function openMenu(item)
		if item.open then
			item.open()
		else
			notify(item.name .. " · 준비 중")
		end
	end
	-- 메뉴는 화면 한쪽에 세로로: 큰 판(금테·모서리 장식) 안에 간격을 둔 작은 칸. 단축키는 표시 없이 키만 동작
	local MENU_SIDE = "right" -- "right": 재화 칸 아래 / "left": 상태 칸 아래
	local MENU_W, MENU_H, MENU_GAP = 100, 40, 10
	local MENU_PAD = 12
	local menuWrap = UIKit.panel({ Name = "MenuWrap", Size = UDim2.fromOffset(MENU_W + MENU_PAD * 2, 100), Parent = gui })
	local menuRow = new("Frame", { Name = "MenuBar", Position = UDim2.fromOffset(MENU_PAD, MENU_PAD), Size = UDim2.fromOffset(MENU_W, 100), BackgroundTransparency = 1, Parent = menuWrap })
	local menuList = new("UIListLayout", { Padding = UDim.new(0, MENU_GAP), Parent = menuRow })
	local menuCells = {}
	for i, item in menuItems do
		local cell = UIKit.panel({ small = true, Size = UDim2.fromOffset(MENU_W, MENU_H), LayoutOrder = i, Parent = menuRow })
		local nameLbl = UIKit.label({ Size = UDim2.fromScale(1, 1), Text = item.name, TextSize = 18, Parent = cell })
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
		hit.Activated:Connect(function()
			openMenu(item)
		end)
		menuCells[i] = { cell = cell, name = nameLbl }
	end
	-- 화면 높이에 맞춰 칸 높이 조절: 아래쪽 공격 버튼 위까지만 쓰고, 좁으면(폰) 칸과 간격을 줄임
	local function layoutMenu()
		local cam = workspace.CurrentCamera
		local vh = cam and cam.ViewportSize.Y or 720
		local top = if MENU_SIDE == "right" then 62 + 88 + 18 else 62 + 92 + 18
		local n = #menuItems
		local gap = if vh < 600 then 6 else MENU_GAP
		local h = math.clamp(math.floor((vh - top - 140 - MENU_PAD * 2 - gap * (n - 1)) / n), 28, MENU_H)
		menuList.Padding = UDim.new(0, gap)
		local listH = n * h + (n - 1) * gap
		menuWrap.AnchorPoint = Vector2.new(if MENU_SIDE == "right" then 1 else 0, 0)
		menuWrap.Position = if MENU_SIDE == "right" then UDim2.new(1, -18, 0, top) else UDim2.fromOffset(18, top)
		menuWrap.Size = UDim2.fromOffset(MENU_W + MENU_PAD * 2, listH + MENU_PAD * 2)
		menuRow.Size = UDim2.fromOffset(MENU_W, listH)
		for _, c in menuCells do
			c.cell.Size = UDim2.fromOffset(MENU_W, h)
		end
	end
	layoutMenu()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutMenu)
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or UserInputService:GetFocusedTextBox() then
			return
		end
		for _, item in menuItems do
			if input.KeyCode == item.key then
				openMenu(item)
				return
			end
		end
	end)

	-- 데이터가 오면: 방금 뽑은 종족이면 연출, 직업이 없으면 직업 선택
	local function onReady()
		if player:GetAttribute("RaceJustRolled") then
			showRaceReveal(player:GetAttribute("Race"), afterReveal)
		else
			afterReveal()
		end
	end
	if player:GetAttribute("DataLoaded") then
		task.spawn(onReady)
	else
		local conn
		conn = player:GetAttributeChangedSignal("DataLoaded"):Connect(function()
			conn:Disconnect()
			task.defer(onReady)
		end)
	end
end

return HUD
