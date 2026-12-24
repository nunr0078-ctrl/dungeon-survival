-- 화면 UI. 원칙: 글은 짧게, 색·배치·아이콘으로 의미를 전한다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")

local UITheme = require(ReplicatedStorage.Shared.Config.UITheme)
local UIKit = require(ReplicatedStorage.Shared.UIKit)
local TutorTag = require(script.Parent.TutorTag)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local IconAssets = require(ReplicatedStorage.Shared.Config.IconAssets)
local Curses = require(ReplicatedStorage.Shared.Config.Curses)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Toast = require(script.Parent.Toast)
local Guide = require(script.Parent.Guide)
local StatWindow = require(script.Parent.StatWindow)
local EssenceWindow = require(script.Parent.EssenceWindow)
local SkillWindow = require(script.Parent.SkillWindow)
local BagWindow = require(script.Parent.BagWindow)
local EquipWindow = require(script.Parent.EquipWindow)
local SettingsWindow = require(script.Parent.SettingsWindow)
local PartyClient = require(script.Parent.PartyClient)
local Window = require(script.Parent.Window)
local Dialogue = require(script.Parent.Dialogue)
local Products = require(ReplicatedStorage.Shared.Config.Products)

local player = Players.LocalPlayer
local HUD = {}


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

function HUD.start(camera)
	local gui = new("ScreenGui", { Name = "HUD", ResetOnSpawn = false, IgnoreGuiInset = true, Parent = player:WaitForChild("PlayerGui") })

	-- 조준점: 에임 고정일 때만 화면 가운데에 보인다(12-14 — 풀렸을 땐 마우스 포인터가 조준점). crosshair = 창이 열리면 감추는 틀
	local crosshair = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(6, 6),
		BackgroundTransparency = 1, Parent = gui,
	})
	local crossDot = new("Frame", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.2, Parent = crosshair,
	}, { corner(3) })
	game:GetService("RunService").RenderStepped:Connect(function()
		local on = camera.aimLocked == nil or camera.aimLocked()
		if crossDot.Visible ~= on then
			crossDot.Visible = on
		end
	end)

	-- 상태 패널(왼쪽 위): 큰 레벨 칸 · 종족·직업 · 경험치 막대
	local K = UIKit.C
	local panel = UIKit.panel({ Name = "Status", Position = UDim2.fromOffset(18, 62), Size = UDim2.fromOffset(300, 82), Parent = gui })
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
		if not t then
			return 0
		end
		-- 12-16 밤: 창이 열려 화면이 줄어들면(UIZoom) TextBounds 가 화면 픽셀이라 작아져 점이 「인간·」에 붙던 것 — 판 크기 기준으로 되돌린다
		local k = if holder.Size.X.Offset > 0 and holder.AbsoluteSize.X > 0 then holder.AbsoluteSize.X / holder.Size.X.Offset else 1
		return t.TextBounds.X / math.max(k, 0.01)
	end
	local titleHooked = false
	local function placeTitle()
		local x = 86 + labelWidth(raceHolder) + 10
		titleDot.Position = UDim2.fromOffset(x, 27)
		jobHolder.Position = UDim2.fromOffset(x + 10, 14)
	end
	-- 경험치(12-23 사용자 「화면 맨 아래 얇은 반투명 흰색, 76 / 300 이런 식으로 몇 퍼인지도」): 왼쪽 위 흰 줄을 없애고 화면 맨 아래 끝에서 끝까지
	local expHold = new("Frame", { Name = "Exp", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui }) -- 화면 크기 칸에 담아야 창이 열릴 때(UIZoom) 줄이 안 줄어듦
	local expBack = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.86, BorderSizePixel = 0, Parent = expHold })
	local expFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.35, BorderSizePixel = 0, Parent = expBack })
	local expText = UIKit.outline(UIKit.text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.fromOffset(320, 16), TextSize = 13, TextColor3 = K.EXP, TextTransparency = 0.1, Parent = expHold }))
	local noSave = new("Frame", { -- 스튜디오에서 저장이 꺼져 있을 때만 보이는 빨간 점
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = K.BAD, Visible = false, ZIndex = 10, Parent = panel,
	}, { corner(4) })
	-- 저주 흔적(12-10): 있으면 종족·직업 아래에 보랏빛으로(신전에서 정화)
	local curseText = UIKit.text({
		Position = UDim2.fromOffset(86, 44), Size = UDim2.fromOffset(200, 20), TextSize = 15, TextColor3 = Color3.fromRGB(196, 130, 236),
		TextXAlignment = Enum.TextXAlignment.Left, Visible = false, Parent = panel,
	})
	local function refreshCurse()
		local n = player:GetAttribute("CurseStacks") or 0
		curseText.Visible = n > 0
		curseText.Text = if n >= Curses.ERODE then string.format("저주 잠식 · 흔적 %d", n) else string.format("저주 흔적 %d", n)
	end
	player:GetAttributeChangedSignal("CurseStacks"):Connect(refreshCurse)
	refreshCurse()

	-- 재화(오른쪽 위): 금화·영혼석(유료 재화) 칸 — 마석은 가방 「소재」에
	local function wallet(y: number, icon, color: Color3)
		local f = UIKit.panel({ small = true, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, y), Size = UDim2.fromOffset(170, 40), Parent = gui })
		icon(f, UDim2.fromOffset(10, 9), 22)
		return UIKit.text({ Position = UDim2.fromOffset(40, 6), Size = UDim2.new(1, -52, 0, 28), TextSize = 22, FontFace = UIKit.FontHeavy, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Right, Parent = f })
	end
	local goldText = wallet(62, UIKit.coin, K.COIN)
	local stoneText = wallet(110, UIKit.gem, K.GEM)
	-- 영혼석 칸을 누르면 영혼석 상점(8단계, 12-11 사용자)
	do
		local box = stoneText.Parent
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5, Parent = box })
		UIKit.hover(box, hit)
		hit.Activated:Connect(function()
			require(script.Parent.SoulShopClient).open()
		end)
	end

	local function comma(n: number): string
		local s = tostring(math.floor(n))
		local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
		return (out:gsub("^,", ""))
	end

	-- 12-17 사용자 「숫자가 커지니까 왼쪽이 잘린다 — 단위를 m 같은 걸로」: 100만부터 M, 10억부터 B(소수 둘째 자리까지 내림, 끝 0은 뺌)
	local function short(n: number): string
		n = math.floor(n)
		local function unit(v: number, u: string): string
			local s = string.format("%.2f", math.floor(v * 100) / 100)
			s = s:gsub("0+$", ""):gsub("%.$", "")
			return s .. u
		end
		if n >= 1e9 then
			return unit(n / 1e9, "B")
		elseif n >= 1e6 then
			return unit(n / 1e6, "M")
		end
		return comma(n)
	end

	local function refresh()
		local race = Races.list[player:GetAttribute("Race") or ""]
		local job = Jobs.list[player:GetAttribute("Job") or ""]
		setRaceName(race and race.name or "?", race and race.color or K.TEXT)
		setJobName(job and job.name or "", K.TEXT)
		titleDot.Visible = job ~= nil
		task.defer(placeTitle)
		if not titleHooked then -- 글자 폭이 늦게 정해지거나(1.35배) 화면이 줄었다 늘면 다시 둔다
			titleHooked = true
			for _, h in { raceHolder } do
				local t = h:FindFirstChild("Text")
				if t then
					t:GetPropertyChangedSignal("TextBounds"):Connect(placeTitle)
				end
			end
		end
		levelText.Text = tostring(player:GetAttribute("Level") or 1)
		do
			local have, need = player:GetAttribute("Exp") or 0, player:GetAttribute("ExpNext") or 1
			local top = (player:GetAttribute("Level") or 1) >= Progression.MAX_LEVEL
			local f = if top then 1 else math.clamp(have / math.max(need, 1), 0, 1)
			local size = UDim2.fromScale(f, 1)
			if f > expFill.Size.X.Scale then -- 오를 때만 스르륵(레벨이 올라 처음으로 돌아갈 땐 바로)
				TweenService:Create(expFill, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = size }):Play()
			else
				expFill.Size = size
			end
			expText.Text = if top then "최대 레벨" else string.format("%s / %s  (%d%%)", comma(have), comma(need), math.floor(f * 100))
		end
		goldText.Text = short(player:GetAttribute("Gold") or 0)
		stoneText.Text = short(player:GetAttribute("Soulstone") or 0)
		noSave.Visible = player:GetAttribute("DataSaving") == false
	end
	player.AttributeChanged:Connect(refresh)
	refresh()

	-- 알림 토스트 (Toast 모듈: 체력바 위에 쌓이며 밀려 올라감)
	local notify = Toast.show
	Remotes.Notify.OnClientEvent:Connect(function(text: string, kind: string?, card: any?)
		if type(card) == "table" then -- 누군가의 강화 성공(서버 모두에게): 위쪽 알림 창
			require(script.Parent.FeatBanner).show(card)
			if kind ~= "featTop" then
				return
			end
		end
		if kind == "featTop" then -- 12-24 최고 강화 달성: 서버 모두에게 크게
			require(script.Parent.ScreenFx).intro("최고 강화", text, UIKit.C.GOLD)
			return
		end
		notify(text, kind)
	end)

	-- 종족 창 (포지 한글판 방식): 조명 하나 켜진 나무 방에 내 캐릭터를 세우고, 왼쪽 「종족 통계」 · 오른쪽 「종족 확률」 판을 띄운다.
	-- 열고 닫을 때는 검은 막이 부드럽게 덮였다 걷히며(카메라 전환을 가림) 판이 페이드 + 살짝 커지며 나타난다.
	-- 뽑을 때는 가운데 이름이 빠르게 돌다가 느려지며 멈추고, 종족 색으로 번쩍한 뒤 캐릭터가 바뀐다.
	local ROOM = Vector3.new(0, 600, 0) -- 방 위치(클라이언트에만, 창을 열 때마다 내 머리 위로 정함 — placeRoom)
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

	-- 12-23 사용자 「아직도 종족 창 불이 늦게 켜짐」: 맵 위 600칸에 두었더니 엔진이 그 먼 자리 불빛을 늦게 계산해 4초쯤 캄캄했음(영상 밝기로 잼).
	--   내 머리 위 70칸이면 0.1초 안에 켜짐 → 열 때마다 가까운 빈자리에 새로 만들고, 닫을 때 지움(하늘에 상자가 안 남게)
	local function placeRoom(from: Vector3)
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { player.Character :: Instance }
		for _, up in { 70, 100, 130, -80 } do
			local at = Vector3.new(from.X, from.Y + up, from.Z)
			if #workspace:GetPartBoundsInBox(CFrame.new(at + Vector3.new(0, 12, -4)), Vector3.new(38, 26, 42), params) == 0 then
				ROOM = at
				return
			end
		end
		ROOM = Vector3.new(from.X, from.Y + 70, from.Z)
	end

	local function raceRoom(): Model
		local room = workspace:FindFirstChild("RaceRoom")
		if room then
			room:Destroy()
		end
		room = new("Model", { Name = "RaceRoom" })
		local function part(size: Vector3, pos: Vector3, color: Color3, mat: Enum.Material)
			return new("Part", {
				Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Size = size, Position = ROOM + pos,
				Color = color, Material = mat, Parent = room,
			})
		end
		local wood, dark = Color3.fromRGB(62, 44, 34), Color3.fromRGB(48, 35, 28)
		part(Vector3.new(36, 1, 40), Vector3.new(0, -0.5, 0), wood, Enum.Material.WoodPlanks) -- 바닥
		part(Vector3.new(36, 24, 1), Vector3.new(0, 12, 10), dark, Enum.Material.WoodPlanks) -- 뒷벽
		part(Vector3.new(36, 24, 1), Vector3.new(0, 12, -18), dark, Enum.Material.WoodPlanks) -- 앞벽(카메라 뒤)
		part(Vector3.new(1, 24, 40), Vector3.new(-14, 12, 0), dark, Enum.Material.WoodPlanks)
		part(Vector3.new(1, 24, 40), Vector3.new(14, 12, 0), dark, Enum.Material.WoodPlanks)
		part(Vector3.new(36, 1, 40), Vector3.new(0, 24, 0), Color3.fromRGB(28, 21, 17), Enum.Material.Wood) -- 천장
		part(Vector3.new(7, 0.1, 18), Vector3.new(0, 0.05, -2), Color3.fromRGB(74, 40, 34), Enum.Material.Fabric) -- 깔개
		local lamp = part(Vector3.new(0.4, 0.4, 0.4), Vector3.new(0, 13, -4), Color3.new(), Enum.Material.SmoothPlastic)
		lamp.Transparency = 1
		new("SpotLight", { Face = Enum.NormalId.Bottom, Angle = 50, Range = 24, Brightness = 8, Color = Color3.fromRGB(255, 208, 160), Shadows = true, Parent = lamp })
		local fill = part(Vector3.new(0.4, 0.4, 0.4), Vector3.new(0, 5, -9), Color3.new(), Enum.Material.SmoothPlastic)
		fill.Transparency = 1
		new("PointLight", { Range = 18, Brightness = 1.3, Color = Color3.fromRGB(255, 170, 120), Parent = fill })
		room.Parent = workspace
		return room
	end

	local function placeDummy(room: Model)
		local old = room:FindFirstChild("Dummy")
		if old then
			old:Destroy()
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
		model.Name = "Dummy"
		for _, d in model:GetDescendants() do
			if d:IsA("BaseScript") or d:IsA("BillboardGui") or d:IsA("ForceField") or d:IsA("Sound") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
			end
		end
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
		model:PivotTo(CFrame.new(ROOM + Vector3.new(0, 4, 0))) -- 앞(-Z)이 카메라 쪽
		local cf, size = model:GetBoundingBox()
		model:PivotTo(model:GetPivot() - Vector3.new(0, (cf.Position.Y - size.Y / 2) - ROOM.Y, 0)) -- 발을 바닥에
		model.Parent = room
	end

	local function openRaceWindow(onClose: (() -> ())?)
		if raceWin then
			return raceWin
		end
		local win = {}
		raceWin = win
		local K = UIKit.C
		local L, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
		local function txt(props)
			return UIKit.outline(UIKit.text(props))
		end

		local combatHud = player.PlayerGui:FindFirstChild("CombatHUD")
		local cam = workspace.CurrentCamera
		local savedFov = cam.FieldOfView
		camera.pushUI()
		crosshair.Visible = false

		-- 맨 위 층: 검은 막(전환 가림) + 창 내용(페이드)
		local layer = new("ScreenGui", { Name = "RaceWindow", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player.PlayerGui })
		local group = UIKit.fadeGroup({ Size = UDim2.fromScale(1, 1), Parent = layer })
		local curtain = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 100, Parent = layer })
		local vignette = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = group })
		new("UIGradient", { Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.32, 0.8), NumberSequenceKeypoint.new(0.68, 0.8), NumberSequenceKeypoint.new(1, 0.1),
		}), Parent = vignette })

		local W, H = 1300, 720
		local content = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Parent = group })
		local fit = new("UIScale", { Parent = content })
		local function rescale()
			local vs = cam.ViewportSize
			fit.Scale = math.min(1, (vs.X - 24) / W, (vs.Y - 24) / H)
		end
		rescale()
		local conns = {}
		table.insert(conns, cam:GetPropertyChangedSignal("ViewportSize"):Connect(rescale))

		-- 가운데 위: 현재 종족
		txt({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 26), Size = UDim2.fromOffset(500, 36), Text = "현재 종족:", TextSize = 30, Parent = content })
		local flash = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 98), Size = UDim2.fromOffset(460, 70), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = content })
		local nameLbl = txt({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 66), Size = UDim2.fromOffset(500, 64), TextSize = 54, Parent = content })
		local namePop = new("UIScale", { Parent = nameLbl })

		-- 왼쪽: 종족 통계
		local left = UIKit.panel({ Position = UDim2.fromOffset(0, 120), Size = UDim2.fromOffset(440, 330), BackgroundTransparency = 0.12, Parent = content })
		UIKit.texture(left)
		UIKit.header(left, "종족 통계")
		txt({ Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 0, 24), Text = "종족 특전:", TextSize = 19, TextColor3 = K.DIM, Parent = left })
		local function perk(y: number, title: string, color: Color3)
			local f = UIKit.panel({ small = true, Position = UDim2.fromOffset(16, y), Size = UDim2.new(1, -32, 0, 112), BackgroundTransparency = 0.2, Parent = left })
			UIKit.header(f, title, 30, 18)
			return txt({ Position = UDim2.fromOffset(14, 44), Size = UDim2.new(1, -28, 0, 58), TextSize = 20, TextColor3 = color, TextXAlignment = L, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Parent = f })
		end
		local proLbl = perk(84, "장점", K.GOOD)
		local conLbl = perk(206, "단점", K.BAD)

		-- 오른쪽: 종족 확률 (다시 뽑기 기준 — 지금 종족은 다시 나오지 않음)
		local right = UIKit.panel({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 120), Size = UDim2.fromOffset(400, 64 + #Races.order * 52), BackgroundTransparency = 0.12, Parent = content })
		UIKit.texture(right)
		UIKit.header(right, "종족 확률")
		local oddsRows = {}
		for i, id in Races.order do
			local r = Races.list[id]
			local row = new("Frame", { Position = UDim2.fromOffset(14, 54 + (i - 1) * 52), Size = UDim2.new(1, -28, 0, 44), BackgroundTransparency = 1, Parent = right })
			local wash = UIKit.wash(row, r.color, 0.88, 1)
			new("Frame", { Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(70, 64, 58), BackgroundTransparency = 0.4, BorderSizePixel = 0, Parent = row })
			txt({ Position = UDim2.fromOffset(16, 0), Size = UDim2.fromOffset(14, 44), Text = "•", TextSize = 20, Parent = row })
			local label = txt({ Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -48, 1, 0), TextSize = 23, TextColor3 = r.color, TextXAlignment = L, Parent = row })
			oddsRows[id] = { wash = wash, label = label }
		end

		-- 오른쪽 위: 닫기 (빨간 그라데이션)
		local closeBtn = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 22), Size = UDim2.fromOffset(230, 62), BackgroundColor3 = Color3.fromRGB(150, 26, 30), BorderSizePixel = 0, AutoButtonColor = false, Text = "", Parent = content })
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 0.25), NumberSequenceKeypoint.new(1, 0) }), Parent = closeBtn })
		new("UIStroke", { Color = Color3.fromRGB(200, 60, 60), Thickness = 1, Transparency = 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = closeBtn })
		txt({ Size = UDim2.new(1, -24, 1, 0), Text = "닫기", TextSize = 30, TextXAlignment = R, Parent = closeBtn })

		-- 아래: 남은 뽑기 · 다시 뽑기 · 변경권 · 코드
		local countLbl = txt({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 572), Size = UDim2.fromOffset(300, 24), TextSize = 19, TextColor3 = K.DIM, Parent = content })
		local rerollFrame = UIKit.panel({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 602), Size = UDim2.fromOffset(280, 70), Parent = content })
		UIKit.texture(rerollFrame)
		local rerollWash = UIKit.wash(rerollFrame, K.GOLD, 0.55, 1, 90)
		local rerollText = txt({ Size = UDim2.fromScale(1, 1), Text = "다시 뽑기", TextSize = 34, Parent = rerollFrame })
		local rerollBtn = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5, Parent = rerollFrame })
		local ticket = Products.list.RaceTicket
		local buyFrame = UIKit.panel({ small = true, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 228, 0, 616), Size = UDim2.fromOffset(150, 46), Parent = content })
		UIKit.wash(buyFrame, Color3.fromRGB(40, 120, 60), 0.35, 1, 90)
		txt({ Size = UDim2.fromScale(1, 1), Text = "변경권 구매", TextSize = 20, TextColor3 = if ticket.id ~= 0 then K.TEXT else K.DIM, Parent = buyFrame })
		local buyBtn = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5, Parent = buyFrame })
		local codeWrap = UIKit.panel({ small = true, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 120 + 64 + #Races.order * 52 + 16), Size = UDim2.fromOffset(400, 48), Parent = content })
		local codeBox = new("TextBox", {
			Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -110, 1, 0), BackgroundTransparency = 1, PlaceholderText = "코드 입력",
			PlaceholderColor3 = K.DIM, Text = "", ClearTextOnFocus = false, FontFace = UIKit.Font, TextSize = 19, TextColor3 = K.TEXT,
			TextXAlignment = L, Parent = codeWrap,
		})
		local _, redeemBtn = UIKit.button({ small = true, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(84, 34), Text = "입력", TextSize = 18, TextColor3 = K.GOLD, Parent = codeWrap })

		local spinning, closing = false, false
		local function setRace(id: string)
			local r = Races.list[id]
			if not r then
				return
			end
			nameLbl.Text = r.name
			nameLbl.TextColor3 = r.color
			proLbl.Text = r.pro
			conLbl.Text = r.con
			local odds = rerollOdds(id)
			for oid, row in oddsRows do
				local cur = oid == id
				row.label.Text = Races.list[oid].name .. (if cur then "  (지금)" else string.format("  (%d%%)", math.floor(odds[oid] * 100 + 0.5)))
				row.wash:FindFirstChildOfClass("UIGradient").Transparency = NumberSequence.new(if cur then 0.5 else 0.88, 1)
			end
		end
		local function refreshCount()
			local n = player:GetAttribute("RaceRerolls") or 0
			countLbl.Text = "남은 뽑기  " .. n
			rerollText.TextColor3 = if n > 0 then K.TEXT else K.DIM
			rerollWash.Visible = n > 0
		end
		local function setBusy(b: boolean)
			spinning = b
			rerollFrame.Visible = not b
			buyFrame.Visible = not b
			codeWrap.Visible = not b
			closeBtn.Visible = not b
			countLbl.Visible = not b
		end

		-- 여는 연출: 검은 막 덮기 → 방·카메라 준비 → 막 걷기 + 창 페이드 인
		TweenService:Create(curtain, TweenInfo.new(0.12), { BackgroundTransparency = 0 }):Play()
		task.wait(0.13)
		local char = player.Character or player.CharacterAdded:Wait()
		local hrp = char:WaitForChild("HumanoidRootPart", 5)
		placeRoom(if hrp then hrp.Position else cam.CFrame.Position)
		local room = raceRoom()
		gui.Enabled = false
		if combatHud then
			combatHud.Enabled = false
		end
		camera.setEnabled(false)
		-- 첫 접속 땐 캐릭터가 막 생기면서 기본 카메라가 다시 잡아채므로, 창이 열려 있는 동안 매 프레임 방 카메라로 고정
		local roomCam = CFrame.lookAt(ROOM + Vector3.new(0, 4.4, -16.8), ROOM + Vector3.new(0, 2.8, 0)) -- 12-16 밤 사용자 「종족 창 카메라 더 멀리」: −13 → −16.8(앞벽 바로 앞) · 시야 36 → 40
		local function holdCam()
			cam.CameraType = Enum.CameraType.Scriptable
			cam.FieldOfView = 40
			cam.CFrame = roomCam
		end
		holdCam()
		RunService:BindToRenderStep("RaceRoomCam", Enum.RenderPriority.Camera.Value + 5, holdCam)
		task.wait(0.15) -- 옷·장식이 붙고 방 불이 켜질 시간
		placeDummy(room)
		setRace(player:GetAttribute("Race") or Races.order[1])
		refreshCount()
		TweenService:Create(curtain, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
		UIKit.fadeIn(group)

		function win.close()
			if spinning or closing or raceWin ~= win then
				return
			end
			closing = true
			for _, c in conns do
				c:Disconnect()
			end
			UIKit.fadeOut(group)
			TweenService:Create(curtain, TweenInfo.new(0.13), { BackgroundTransparency = 0 }):Play()
			task.wait(0.15)
			RunService:UnbindFromRenderStep("RaceRoomCam")
			cam.CameraType = Enum.CameraType.Custom -- 첫 접속 땐 열 때 값이 Fixed일 수 있어 항상 기본 카메라로
			cam.FieldOfView = savedFov
			camera.setEnabled(true)
			room:Destroy()
			gui.Enabled = true
			if combatHud then
				combatHud.Enabled = true
			end
			camera.popUI()
			crosshair.Visible = true
			local t = TweenService:Create(curtain, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 })
			t.Completed:Once(function()
				layer:Destroy()
			end)
			t:Play()
			raceWin = nil
			if onClose then
				onClose()
			end
		end

		-- 이름이 돌다가 finalId에서 멈춤
		function win.spin(finalId: string)
			if not Races.list[finalId] then
				return
			end
			setBusy(true)
			local order = Races.order
			local steps = 26
			local start = table.find(order, finalId) or 1
			for i = 1, steps do
				local r = Races.list[order[((start + i - steps - 1) % #order) + 1]]
				nameLbl.Text = r.name
				nameLbl.TextColor3 = r.color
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
			task.delay(0.35, function()
				placeDummy(room) -- 서버가 종족 장식을 바꿀 시간을 조금 준 뒤 다시 세운다
			end)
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
				notify("뽑기 없음", "warn")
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
		table.insert(conns, closeBtn.Activated:Connect(function()
			task.spawn(win.close)
		end))
		table.insert(conns, player:GetAttributeChangedSignal("RaceRerolls"):Connect(refreshCount))
		return win
	end

	local function showRacePanel()
		if Races.list[player:GetAttribute("Race") or ""] then
			openRaceWindow()
		end
	end

	-- 종족 연출이 끝나면: 직업이 없으면 「길드로 가 보자」 안내(전직은 길드 교관에게서)
	local function afterReveal()
		Guide.afterRace()
	end
	-- 서버가 새 종족을 뽑으면: 창이 열려 있으면 그 안에서 돌리고, 아니면 창을 열고 돌린다(처음 접속 포함)
	local function showRaceReveal(raceId: string, onDone: (() -> ())?)
		local win = raceWin or openRaceWindow(onDone)
		while raceWin == win and not win.spin do -- 창이 열리는 중이면 준비될 때까지
			task.wait()
		end
		if win.spin then
			task.spawn(win.spin, raceId)
		end
	end
	Remotes.RaceRolled.OnClientEvent:Connect(function(raceId: string)
		showRaceReveal(raceId)
	end)

	-- 메뉴 줄: 가방·장비·스탯·스킬·퀘스트(12-19)·정수·종족·상점·설정.
	-- 단축키(12-05 사용자 확정, 12-02 「단축키 없음」을 바꿈): 가방 I · 장비 K · 스탯 J · 정수 L 딱 넷. 같은 키를 다시 누르면 닫힘
	local function menuWindow(mod)
		return function()
			crosshair.Visible = false
			mod.open(camera, function()
				crosshair.Visible = true
			end)
		end
	end
	local menuItems = {
		{ name = "가방", icon = "bag", open = menuWindow(BagWindow), key = Enum.KeyCode.I, keyText = "I", win = "BagWindow" }, -- 12-04 컨펌 시안 A-1
		{ name = "장비", icon = "equip", open = menuWindow(EquipWindow), key = Enum.KeyCode.K, keyText = "K", win = "EquipWindow" }, -- 12-04 컨펌 시안 A-1
		{ name = "스탯", icon = "stats", open = menuWindow(StatWindow), key = Enum.KeyCode.J, keyText = "J", win = "StatWindow" },
		{ name = "스킬", icon = "skill", open = menuWindow(SkillWindow) },
		{ name = "퀘스트", icon = "quest", open = menuWindow(require(script.Parent.QuestWindow)), win = "QuestWindow" }, -- 12-19 퀘스트 창(시안 3): 오늘의 목표 · 받은 의뢰 · 안내 칸 고정 · 단축키 없음(사용자 「굳이 단축키까지 필요없을듯」)
		{ name = "정수", icon = "essence", open = menuWindow(EssenceWindow), key = Enum.KeyCode.L, keyText = "L", win = "EssenceWindow" },
		{ name = "파티", icon = "party", open = menuWindow(PartyClient), key = Enum.KeyCode.P, keyText = "P", win = "PartyWindow" }, -- 12-11 7단계 시안 A
		{ name = "종족", icon = "race", open = showRacePanel },
		{ name = "상점", icon = "shop", open = function() require(script.Parent.SoulShopClient).open() end }, -- 12-11 영혼석 상점(영혼석 칸과 같음)
		{ name = "설정", icon = "settings", open = menuWindow(SettingsWindow), win = "SettingsWindow" }, -- 12-10 설정 창
	}
	local function openMenu(item)
		if item.open then
			item.open()
		else
			notify(item.name .. " · 준비 중")
		end
	end
	-- 메뉴는 화면 한쪽에 세로로: 큰 판(금테·모서리 장식) 안에 간격을 둔 작은 칸
	local MENU_SIDE = "right" -- "right": 재화 칸 아래 / "left": 상태 칸 아래
	local MENU_W, MENU_H, MENU_GAP = 112, 40, 10
	local MENU_PAD = 12
	local menuWrap = UIKit.panel({ Name = "MenuWrap", Size = UDim2.fromOffset(MENU_W + MENU_PAD * 2, 100), Parent = gui })
	local menuRow = new("Frame", { Name = "MenuBar", Position = UDim2.fromOffset(MENU_PAD, MENU_PAD), Size = UDim2.fromOffset(MENU_W, 100), BackgroundTransparency = 1, Parent = menuWrap })
	local menuList = new("UIListLayout", { Padding = UDim.new(0, MENU_GAP), Parent = menuRow })
	local menuCells = {}
	for i, item in menuItems do
		local cell = UIKit.panel({ small = true, Size = UDim2.fromOffset(MENU_W, MENU_H), LayoutOrder = i, Parent = menuRow })
		-- 왼쪽 픽셀 동전 + 이름(12-23: 금빛 선 아이콘 22 → 게임패스·영혼석과 같은 픽셀 동전 32)
		local M = IconAssets.menu
		local at = M.at[item.icon]
		new("ImageLabel", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0.5, 0), Size = UDim2.fromOffset(M.size, M.size), BackgroundTransparency = 1,
			Image = M.image, ImageRectOffset = Vector2.new(at[1] * M.cell + 1, at[2] * M.cell + 1), ImageRectSize = Vector2.new(M.size, M.size),
			ResampleMode = Enum.ResamplerMode.Pixelated, Parent = cell,
		})
		UIKit.label({ Position = UDim2.fromOffset(46, 0), Size = UDim2.new(1, -54, 1, 0), Text = item.name, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, Parent = cell })
		-- 단축키: 칸 오른쪽(가장자리에서 조금 안쪽)에 키 글자
		if item.keyText then
			UIKit.label({
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0), Size = UDim2.fromOffset(20, 20),
				Text = item.keyText, TextSize = 16, TextColor3 = UIKit.C.DIM,
				TextXAlignment = Enum.TextXAlignment.Center, Parent = cell,
			})
		end
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
		hit.Activated:Connect(function()
			openMenu(item)
		end)
		UIKit.hover(cell, hit, { scale = 1.08 }) -- 12-16 밤 사용자 「올린 창이 조금 커지게 — 약간의 모션만」
		TutorTag.set(cell, "menu_" .. item.name) -- 튜토리얼 안내가 가리킬 곳
		if item.win == "QuestWindow" or item.win == "BagWindow" then -- 12-23 출석·보고할 것(퀘스트) · 열지 않은 상자(가방)가 있으면 작은 금빛 점
			local dot = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -7, 0, 7), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = UIKit.C.GOLD, BorderSizePixel = 0, ZIndex = 7, Visible = false, Parent = cell })
			new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = dot })
			new("UIStroke", { Color = Color3.new(), Thickness = 1.5, Parent = dot })
			if item.win == "BagWindow" then
				local function refreshBag()
					dot.Visible = (player:GetAttribute("DailyBoxes") or 0) > 0 and player:GetAttribute("RunFloor") == nil
				end
				player:GetAttributeChangedSignal("DailyBoxes"):Connect(refreshBag)
				player:GetAttributeChangedSignal("RunFloor"):Connect(refreshBag)
				refreshBag()
			else
				local QuestWindow, QuestPins = require(script.Parent.QuestWindow), require(script.Parent.QuestPins)
				local function refreshDot()
					dot.Visible = QuestWindow.hot()
				end
				QuestPins.changed.Event:Connect(function()
					task.defer(refreshDot)
				end)
				task.delay(3, refreshDot)
			end
		end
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
	for _, item in menuItems do
		if item.name == "스킬" then -- 12-23 배울 칸이 있으면 알림
			require(script.Parent.LearnHint).start(gui, item.open)
		end
	end
	-- 단축키: 채팅 입력 중·NPC 대화 중·시작 화면에서는 안 먹음 (Tab은 로블록스 접속자 목록이라 안 씀)
	-- ContextActionService로 높은 우선순위에 묶어 키를 삼킴 — 기본 카메라의 I/O 확대·축소와 겹치지 않게
	local function toggleMenu(item)
		if UserInputService:GetFocusedTextBox() or Dialogue.isOpen() or player.PlayerGui:FindFirstChild("TitleScreen") then
			return
		end
		if Window.currentName() == item.win then
			Window.closeCurrent()
		else
			openMenu(item)
		end
	end
	for _, item in menuItems do
		if item.key then
			ContextActionService:BindActionAtPriority("Menu_" .. item.win, function(_, state: Enum.UserInputState)
				if state == Enum.UserInputState.Begin then
					toggleMenu(item)
				end
				return Enum.ContextActionResult.Sink
			end, false, Enum.ContextActionPriority.High.Value, item.key)
		end
	end
	-- 예비: 다른 무엇이 먼저 키를 가져가 위 묶음이 안 불렸을 때(위에서 처리하면 processed=true로 와서 두 번 안 열림)
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed then
			return
		end
		for _, item in menuItems do
			if item.key and input.KeyCode == item.key then
				toggleMenu(item)
				return
			end
		end
	end)
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutMenu)
	end
	-- 시작 화면(12-04): 접속하면 먼저 「DUNGEON SURVIVAL」 제목과 START 버튼 → 누르면 종족 뽑기 연출(처음일 때)·길 안내
	-- 나중에 손볼 것(12-03 사용자 요청): 광장을 다 만든 뒤, 배경을 무작위 광장 장면으로 깔고 카메라가 천천히 돌면서
	-- 글자와 START 가 뜨게. 게임 시작 전에는 무조건 이 화면을 거친다
	local function titleScreen()
		local tg = new("ScreenGui", { Name = "TitleScreen", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 100, Parent = player:WaitForChild("PlayerGui") })
		local bg = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 7, 10), BorderSizePixel = 0, Active = true, Parent = tg })
		new("UIGradient", {
			Color = ColorSequence.new(Color3.fromRGB(46, 30, 70), Color3.fromRGB(6, 5, 8)), Rotation = 90, Parent = bg,
		})
		local title = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.38), Size = UDim2.fromScale(0.9, 0.16),
			BackgroundTransparency = 1, FontFace = UITheme.Heavy, Text = "DUNGEON SURVIVAL", TextScaled = true,
			TextColor3 = Color3.fromRGB(236, 206, 140), Parent = bg,
		})
		new("UITextSizeConstraint", { MaxTextSize = 110, Parent = title })
		new("UIStroke", { Color = Color3.fromRGB(20, 12, 4), Thickness = 3, Parent = title })
		local sub = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.05),
			BackgroundTransparency = 1, FontFace = UITheme.Bold, Text = "던전에서 살아남기", TextScaled = true,
			TextColor3 = Color3.fromRGB(180, 170, 200), Parent = bg,
		})
		new("UITextSizeConstraint", { MaxTextSize = 30, Parent = sub })
		local start = new("TextButton", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.fromOffset(240, 64),
			BackgroundColor3 = Color3.fromRGB(150, 110, 50), BorderSizePixel = 0, AutoButtonColor = true,
			FontFace = UITheme.Heavy, Text = "START", TextSize = 34, TextColor3 = Color3.fromRGB(255, 244, 220), Parent = bg,
		})
		new("UICorner", { CornerRadius = UDim.new(0, 6), Parent = start })
		new("UIStroke", { Color = Color3.fromRGB(240, 210, 140), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = start })
		-- 버튼이 천천히 숨 쉬듯
		local pulse = TweenService:Create(start, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundColor3 = Color3.fromRGB(190, 140, 64) })
		pulse:Play()
		gui.Enabled = false
		local pressed = false
		start.Activated:Connect(function()
			pressed = true
		end)
		repeat
			task.wait()
		until pressed or tg:GetAttribute("DevSkip") -- (DevSkip: 스튜디오 시험에서 코드로 넘길 때 — 화면만 넘어가므로 해가 없다)
		pulse:Cancel()
		start.Active = false
		local fade = TweenInfo.new(0.4)
		TweenService:Create(bg, fade, { BackgroundTransparency = 1 }):Play()
		for _, d in bg:GetDescendants() do
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				TweenService:Create(d, fade, { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
			elseif d:IsA("UIStroke") then
				TweenService:Create(d, fade, { Transparency = 1 }):Play()
			end
		end
		task.wait(0.42)
		tg:Destroy()
		gui.Enabled = true
	end

	-- 데이터가 오면: 시작 화면 → 방금 뽑은 종족이면 연출, 그다음 길 안내
	local function onReady()
		-- 12-11 마을 ↔ 던전 서버를 옮겨 온 거면 시작 화면 없이 바로
		local td = game:GetService("TeleportService"):GetLocalPlayerTeleportData()
		if not (type(td) == "table" and td.transfer == true) then
			titleScreen()
		end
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
