-- 화면 UI: 상태 패널(종족·직업·레벨·경험치·골드·마석), 종족 뽑기 연출, 직업 선택, 조준점, 알림
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")

local Races = require(ReplicatedStorage.Shared.Config.Races)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Products = require(ReplicatedStorage.Shared.Config.Products)

local player = Players.LocalPlayer
local HUD = {}

local PANEL = Color3.fromRGB(22, 20, 28)
local GOLD = Color3.fromRGB(235, 190, 90)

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

local function label(props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or Enum.Font.GothamMedium
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return new("TextLabel", props)
end

function HUD.start(camera)
	local gui = new("ScreenGui", { Name = "HUD", ResetOnSpawn = false, IgnoreGuiInset = true, Parent = player:WaitForChild("PlayerGui") })

	-- 조준점
	local crosshair = new("Frame", {
		Name = "Crosshair", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(6, 6), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.2, Parent = gui,
	}, { corner(3) })

	-- 상태 패널 (왼쪽 위)
	local panel = new("Frame", {
		Name = "Status", Position = UDim2.fromOffset(16, 60), Size = UDim2.fromOffset(260, 112),
		BackgroundColor3 = PANEL, BackgroundTransparency = 0.25, Parent = gui,
	}, { corner(10), new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingTop = UDim.new(0, 8), PaddingRight = UDim.new(0, 12) }) })
	local title = label({ Size = UDim2.new(1, 0, 0, 24), Font = Enum.Font.GothamBold, TextSize = 18, Parent = panel })
	local levelText = label({ Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 18), TextSize = 14, Parent = panel })
	local expBack = new("Frame", {
		Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = Color3.fromRGB(60, 55, 70), Parent = panel,
	}, { corner(4) })
	local expFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(120, 200, 255), Parent = expBack }, { corner(4) })
	local money = label({ Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 18), TextSize = 14, TextColor3 = GOLD, Parent = panel })
	local warnText = label({
		Position = UDim2.fromOffset(0, 82), Size = UDim2.new(1, 0, 0, 16), TextSize = 12,
		TextColor3 = Color3.fromRGB(255, 150, 120), Text = "", Parent = panel,
	})

	local function refresh()
		local race = Races.list[player:GetAttribute("Race") or ""]
		local job = Jobs.list[player:GetAttribute("Job") or ""]
		title.Text = (race and race.name or "?") .. " · " .. (job and job.name or "직업 없음")
		title.TextColor3 = race and race.color or Color3.new(1, 1, 1)
		local level = player:GetAttribute("Level") or 1
		local exp = player:GetAttribute("Exp") or 0
		local expNext = player:GetAttribute("ExpNext") or 1
		levelText.Text = string.format("Lv %d / %d   ·   스킬 포인트 %d   ·   정수 칸 %d",
			level, player:GetAttribute("MaxLevel") or 50, player:GetAttribute("SkillPoints") or 0, player:GetAttribute("EssenceSlots") or 1)
		expFill.Size = UDim2.fromScale(math.clamp(exp / expNext, 0, 1), 1)
		money.Text = string.format("골드 %d   ·   마석 %d", player:GetAttribute("Gold") or 0, player:GetAttribute("Manastone") or 0)
		warnText.Text = if player:GetAttribute("DataSaving") == false then "※ 스튜디오 테스트: 저장 안 됨" else ""
	end
	player.AttributeChanged:Connect(refresh)
	refresh()

	-- 알림 토스트
	local toast = label({
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 80), Size = UDim2.fromOffset(420, 40),
		BackgroundColor3 = PANEL, BackgroundTransparency = 1, TextTransparency = 1, Font = Enum.Font.GothamBold,
		TextSize = 18, TextXAlignment = Enum.TextXAlignment.Center, Parent = gui,
	})
	corner(10).Parent = toast
	local function notify(text: string)
		toast.Text = text
		toast.BackgroundTransparency = 0.2
		toast.TextTransparency = 0
		task.delay(2.5, function()
			if toast.Text == text then
				TweenService:Create(toast, TweenInfo.new(0.5), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			end
		end)
	end
	Remotes.Notify.OnClientEvent:Connect(notify)

	-- 공용 모달 틀
	local function modal(name: string, size: UDim2)
		local dim = new("Frame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Parent = gui })
		local box = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = size, BackgroundColor3 = PANEL, Parent = dim,
		}, { corner(14), new("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20), PaddingTop = UDim.new(0, 16), PaddingBottom = UDim.new(0, 16) }) })
		camera.pushUI()
		crosshair.Visible = false
		local function close()
			dim:Destroy()
			camera.popUI()
			crosshair.Visible = true
		end
		return box, close
	end

	local jobOpen = false
	local function showJobSelect()
		if jobOpen or (player:GetAttribute("Job") or "") ~= "" then
			return
		end
		jobOpen = true
		local box, close = modal("JobSelect", UDim2.fromOffset(760, 360))
		label({ Size = UDim2.new(1, 0, 0, 32), Text = "직업을 고르세요", Font = Enum.Font.GothamBold, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Center, Parent = box })
		label({ Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 18), Text = "직업 변경은 나중에 직업 초기화권으로만 가능해요", TextSize = 13, TextColor3 = Color3.fromRGB(170, 170, 180), TextXAlignment = Enum.TextXAlignment.Center, Parent = box })
		local row = new("Frame", { Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 1, -64), BackgroundTransparency = 1, Parent = box }, {
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
		})
		for i, jobId in Jobs.order do
			local job = Jobs.list[jobId]
			local card = new("TextButton", {
				LayoutOrder = i, Size = UDim2.new(0.25, -9, 1, 0), BackgroundColor3 = Color3.fromRGB(38, 35, 48), AutoButtonColor = true, Text = "", Parent = row,
			}, { corner(10), new("UIStroke", { Color = job.color, Thickness = 2 }), new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 10) }) })
			label({ Size = UDim2.new(1, 0, 0, 30), Text = job.name, Font = Enum.Font.GothamBold, TextSize = 24, TextColor3 = job.color, Parent = card })
			label({ Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 18), Text = job.role, TextSize = 14, Parent = card })
			label({ Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 0, 90), Text = job.desc, TextSize = 13, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromRGB(200, 200, 210), Parent = card })
			label({ Position = UDim2.fromOffset(0, 150), Size = UDim2.new(1, 0, 0, 34), Text = "주 스탯: " .. table.concat(job.mainStats, "·"), TextSize = 12, TextWrapped = true, TextColor3 = GOLD, Parent = card })
			local starter = Jobs.starterSkill(jobId)
			label({ Position = UDim2.fromOffset(0, 188), Size = UDim2.new(1, 0, 0, 40), Text = "첫 스킬: " .. (starter and starter.name or "-") .. "\n기본 공격: " .. job.basic.name, TextSize = 12, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = card })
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

	local function showRaceReveal(raceId: string, onDone: () -> ())
		local box, close = modal("RaceReveal", UDim2.fromOffset(440, 300))
		label({ Size = UDim2.new(1, 0, 0, 28), Text = "종족 뽑기", Font = Enum.Font.GothamBold, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center, Parent = box })
		local nameText = label({ Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 0, 60), Text = "?", Font = Enum.Font.GothamBlack, TextSize = 48, TextXAlignment = Enum.TextXAlignment.Center, Parent = box })
		local info = label({ Position = UDim2.fromOffset(0, 118), Size = UDim2.new(1, 0, 0, 80), Text = "", TextSize = 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Top, Parent = box })
		local ok = new("TextButton", {
			AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(160, 40), Visible = false,
			BackgroundColor3 = GOLD, Text = "확인", Font = Enum.Font.GothamBold, TextSize = 18, TextColor3 = PANEL, Parent = box,
		}, { corner(8) })

		-- 이름이 빠르게 돌다가 멈추는 연출
		local final = Races.list[raceId]
		for i = 1, 22 do
			local id = Races.order[(i % #Races.order) + 1]
			nameText.Text = Races.list[id].name
			nameText.TextColor3 = Races.list[id].color
			task.wait(0.04 + i * 0.006)
		end
		nameText.Text = final.name
		nameText.TextColor3 = final.color
		info.Text = string.format("%s (확률 %d%%)\n%s", final.trait, math.floor(final.weight / Races.totalWeight * 100 + 0.5), final.desc)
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

	-- 종족 창: 지금 종족, 남은 뽑기, 다시 뽑기, 종족 변경권 구매, 코드 입력
	local function showRacePanel()
		local box, close = modal("RacePanel", UDim2.fromOffset(420, 330))
		local race = Races.list[player:GetAttribute("Race") or ""]
		label({ Size = UDim2.new(1, 0, 0, 28), Text = "종족", Font = Enum.Font.GothamBold, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center, Parent = box })
		label({ Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 30), Text = race and (race.name .. " · " .. race.trait) or "?", Font = Enum.Font.GothamBold, TextSize = 20, TextColor3 = race and race.color or Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Center, Parent = box })
		label({ Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 0, 40), Text = race and race.desc or "", TextSize = 13, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, Parent = box })
		label({ Position = UDim2.fromOffset(0, 112), Size = UDim2.new(1, 0, 0, 20), Text = string.format("남은 뽑기 %d회 · 종족마다 확률 %d%%", player:GetAttribute("RaceRerolls") or 0, math.floor(100 / #Races.order + 0.5)), TextSize = 14, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Center, Parent = box })

		local function button(text: string, y: number, color: Color3)
			return new("TextButton", {
				Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = color,
				Text = text, Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = Color3.new(1, 1, 1), Parent = box,
			}, { corner(8) })
		end
		local rerollBtn = button("다시 뽑기 (1회 사용)", 140, Color3.fromRGB(110, 80, 190))
		local ticket = Products.list.RaceTicket
		local buyBtn = button(ticket.id ~= 0 and (ticket.name .. " 구매") or (ticket.name .. " (준비 중)"), 182, Color3.fromRGB(60, 120, 70))
		local codeBox = new("TextBox", {
			Position = UDim2.fromOffset(0, 226), Size = UDim2.new(1, -96, 0, 34), BackgroundColor3 = Color3.fromRGB(45, 42, 55),
			PlaceholderText = "코드 입력", Text = "", ClearTextOnFocus = false, Font = Enum.Font.GothamMedium, TextSize = 15,
			TextColor3 = Color3.new(1, 1, 1), Parent = box,
		}, { corner(8) })
		local codeBtn = new("TextButton", {
			Position = UDim2.new(1, -88, 0, 226), Size = UDim2.fromOffset(88, 34), BackgroundColor3 = GOLD,
			Text = "입력", Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = PANEL, Parent = box,
		}, { corner(8) })
		local closeBtn = new("TextButton", {
			AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(120, 30),
			BackgroundColor3 = Color3.fromRGB(70, 65, 80), Text = "닫기", Font = Enum.Font.GothamBold, TextSize = 14,
			TextColor3 = Color3.new(1, 1, 1), Parent = box,
		}, { corner(8) })

		rerollBtn.Activated:Connect(function()
			if (player:GetAttribute("RaceRerolls") or 0) <= 0 then
				notify("남은 뽑기가 없어요. 코드나 종족 변경권으로 얻을 수 있어요.")
				return
			end
			close()
			Remotes.RerollRace:FireServer()
		end)
		buyBtn.Activated:Connect(function()
			if ticket.id == 0 then
				notify("종족 변경권은 아직 준비 중이에요.")
				return
			end
			MarketplaceService:PromptProductPurchase(player, ticket.id)
		end)
		codeBtn.Activated:Connect(function()
			if codeBox.Text ~= "" then
				Remotes.RedeemCode:FireServer(codeBox.Text)
				codeBox.Text = ""
			end
		end)
		closeBtn.Activated:Connect(close)
		local conn
		conn = player:GetAttributeChangedSignal("RaceRerolls"):Connect(function()
			if box.Parent then
				close()
				conn:Disconnect()
				showRacePanel()
			else
				conn:Disconnect()
			end
		end)
	end

	-- 상태 패널 아래 「종족」 버튼
	local raceBtn = new("TextButton", {
		Position = UDim2.fromOffset(16, 178), Size = UDim2.fromOffset(120, 32), BackgroundColor3 = PANEL, BackgroundTransparency = 0.15,
		Text = "종족 뽑기", Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.new(1, 1, 1), Parent = gui,
	}, { corner(8) })
	raceBtn.Activated:Connect(showRacePanel)

	-- 데이터가 오면: 방금 뽑은 종족이면 연출, 직업이 없으면 직업 선택
	local function onReady()
		if player:GetAttribute("RaceJustRolled") then
			showRaceReveal(player:GetAttribute("Race"), afterReveal)
		elseif (player:GetAttribute("Job") or "") == "" then
			showJobSelect()
		end
	end
	if player:GetAttribute("DataLoaded") then
		task.spawn(onReady)
	else
		local conn
		conn = player:GetAttributeChangedSignal("DataLoaded"):Connect(function()
			conn:Disconnect()
			task.defer(onReady) -- 같은 순간 들어온 RaceJustRolled 속성까지 받은 뒤
		end)
	end
end

return HUD
