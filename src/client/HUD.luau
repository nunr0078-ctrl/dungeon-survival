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

-- 「+ 장점  − 단점」 한 줄
local function proCon(race)
	return string.format('<font color="#78DC8C">+ %s</font>\n<font color="#F06E64">− %s</font>', race.pro, race.con)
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
	local title = UIKit.text({ Position = UDim2.fromOffset(86, 14), Size = UDim2.new(1, -98, 0, 26), TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = panel })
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
		title.Text = (race and race.name or "?") .. (job and ("  ·  " .. job.name) or "")
		title.TextColor3 = race and race.color or K.TEXT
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

	-- 종족 뽑기 연출: 이름이 돌다가 멈춤 → 장단점 한 줄 → 확인
	local function showRaceReveal(raceId: string, onDone: () -> ())
		local box, close = modal(UDim2.fromOffset(380, 230))
		local nameText = text({ Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, 56), Text = "", TextSize = 46, FontFace = UITheme.Heavy, Parent = box })
		local line = text({ Position = UDim2.fromOffset(0, 88), Size = UDim2.new(1, 0, 0, 44), Text = "", TextSize = 16, RichText = true, FontFace = UITheme.Bold, Parent = box })
		local ok = button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(140, 38), Visible = false,
			BackgroundColor3 = GOLD, Text = "확인", TextSize = 17, TextColor3 = PANEL, Parent = box })

		local final = Races.list[raceId]
		for i = 1, 22 do
			local race = Races.list[Races.order[(i % #Races.order) + 1]]
			nameText.Text = race.name
			nameText.TextColor3 = race.color
			task.wait(0.04 + i * 0.006)
		end
		nameText.Text = final.name
		nameText.TextColor3 = final.color
		line.Text = proCon(final)
		ok.Visible = true
		ok.Activated:Wait()
		close()
		onDone()
	end

	local function afterReveal()
		if (player:GetAttribute("Job") or "") == "" then
			showJobSelect()
		end
	end
	Remotes.RaceRolled.OnClientEvent:Connect(function(raceId: string)
		showRaceReveal(raceId, afterReveal)
	end)

	-- 종족 창: 지금 종족 / 남은 뽑기 / 다시 뽑기 · 변경권 / 코드
	local function showRacePanel()
		local race = Races.list[player:GetAttribute("Race") or ""]
		if not race then
			return
		end
		local box, close = modal(UDim2.fromOffset(340, 270), true)
		text({ Size = UDim2.new(1, 0, 0, 34), Text = race.name, TextSize = 28, TextColor3 = race.color, FontFace = UITheme.Heavy, Parent = box })
		text({ Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 40), Text = proCon(race), TextSize = 14, RichText = true, FontFace = UITheme.Bold, Parent = box })
		text({ Position = UDim2.fromOffset(0, 88), Size = UDim2.new(1, 0, 0, 20), Text = "뽑기 " .. (player:GetAttribute("RaceRerolls") or 0), TextSize = 15, TextColor3 = GOLD, Parent = box })

		local ticket = Products.list.RaceTicket
		local reroll = button({ Position = UDim2.fromOffset(0, 120), Size = UDim2.new(0.5, -5, 0, 40), BackgroundColor3 = Color3.fromRGB(110, 80, 190), Text = "다시 뽑기", TextSize = 16, Parent = box })
		local buy = button({ Position = UDim2.new(0.5, 5, 0, 120), Size = UDim2.new(0.5, -5, 0, 40), BackgroundColor3 = Color3.fromRGB(60, 120, 70), Text = "변경권", TextSize = 16, Parent = box })
		if ticket.id == 0 then
			buy.BackgroundColor3 = CARD
			buy.TextColor3 = DIM
		end
		local codeBox = new("TextBox", {
			Position = UDim2.fromOffset(0, 176), Size = UDim2.new(1, -78, 0, 34), BackgroundColor3 = CARD, PlaceholderText = "코드",
			PlaceholderColor3 = DIM, Text = "", ClearTextOnFocus = false, FontFace = UITheme.Bold, TextSize = 15, TextColor3 = Color3.new(1, 1, 1), Parent = box,
		}, { corner(8) })
		local redeem = button({ Position = UDim2.new(1, -70, 0, 176), Size = UDim2.fromOffset(70, 34), BackgroundColor3 = GOLD, Text = "입력", TextSize = 15, TextColor3 = PANEL, Parent = box })

		reroll.Activated:Connect(function()
			if (player:GetAttribute("RaceRerolls") or 0) <= 0 then
				notify("뽑기 없음")
				return
			end
			close()
			Remotes.RerollRace:FireServer()
		end)
		buy.Activated:Connect(function()
			if ticket.id ~= 0 then
				MarketplaceService:PromptProductPurchase(player, ticket.id)
			end
		end)
		local function submit()
			if codeBox.Text ~= "" then
				Remotes.RedeemCode:FireServer(codeBox.Text)
				codeBox.Text = ""
			end
		end
		redeem.Activated:Connect(submit)
		codeBox.FocusLost:Connect(function(enter)
			if enter then
				submit()
			end
		end)
		-- 코드·구매로 뽑기 수가 바뀌면 창을 새로 그린다
		local conn
		conn = player:GetAttributeChangedSignal("RaceRerolls"):Connect(function()
			conn:Disconnect()
			if box.Parent then
				close()
				showRacePanel()
			end
		end)
	end

	-- 메뉴 바(화면 맨 위 가로 한 줄): 로블록스 기본 버튼(메뉴·채팅) 오른쪽 빈자리에 큰 판 하나, 칸마다 이름 + 단축키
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
	local MENU_GAP, MENU_PAD, MENU_H = 6, 6, 36
	local menuPanel = UIKit.panel({ Name = "MenuBar", Position = UDim2.fromOffset(216, 5), Size = UDim2.fromOffset(100, MENU_H + MENU_PAD * 2), Parent = gui })
	local menuRow = new("Frame", { Position = UDim2.fromOffset(MENU_PAD, MENU_PAD), Size = UDim2.new(1, -MENU_PAD * 2, 0, MENU_H), BackgroundTransparency = 1, Parent = menuPanel })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, MENU_GAP), Parent = menuRow })
	local menuCells = {}
	for i, item in menuItems do
		local cell = UIKit.panel({ small = true, Size = UDim2.fromOffset(104, MENU_H), LayoutOrder = i, Parent = menuRow })
		local nameLbl = UIKit.text({ Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -44, 1, 0), Text = item.name, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, Parent = cell })
		local keyBox = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -7, 0.5, 0), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = K.WELL, BorderSizePixel = 0, Parent = cell })
		new("UIStroke", { Color = K.INNER, Thickness = 1, Parent = keyBox })
		UIKit.text({ Size = UDim2.fromScale(1, 1), Text = item.key.Name, TextSize = 13, TextColor3 = K.GOLD, Parent = keyBox })
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
		hit.Activated:Connect(function()
			openMenu(item)
		end)
		menuCells[i] = { cell = cell, name = nameLbl, key = keyBox }
	end
	-- 화면 폭에 맞춰 칸 크기 조절: 좁으면(폰) 단축키 칸을 숨기고 이름만
	local function layoutMenu()
		local cam = workspace.CurrentCamera
		local avail = (cam and cam.ViewportSize.X or 1280) - 216 - 18
		local w = math.clamp(math.floor((avail - MENU_PAD * 2 - MENU_GAP * (#menuItems - 1)) / #menuItems), 44, 104)
		local showKey = w >= 92
		for _, c in menuCells do
			c.cell.Size = UDim2.fromOffset(w, MENU_H)
			c.key.Visible = showKey
			c.name.Position = UDim2.fromOffset(if showKey then 10 else 0, 0)
			c.name.Size = UDim2.new(1, if showKey then -44 else 0, 1, 0)
			c.name.TextXAlignment = if showKey then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
			c.name.TextSize = if w < 56 then 14 else 17
		end
		menuPanel.Size = UDim2.fromOffset(w * #menuItems + MENU_GAP * (#menuItems - 1) + MENU_PAD * 2, MENU_H + MENU_PAD * 2)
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
