-- 정수 창(12-02 컨펌 시안): 왼쪽 정수 칸 3개 목록, 오른쪽 고른 정수 자세히(스탯·패시브·액티브).
-- 단축키·스킬 칸 번호 없음(스킬은 스킬 창에서 원하는 칸에 끼운다). 흡수 전 정수는 인벤토리에서 다룬다(5단계 가방).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local UITheme = require(ReplicatedStorage.Shared.Config.UITheme)
local Essences = require(ReplicatedStorage.Shared.Config.Essences)
local Stats = require(ReplicatedStorage.Shared.Config.Stats)
local Window = require(script.Parent.Window)

local new = UIKit.new
local C = UIKit.C
local L, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local EssenceWindow = {}

local SLOT_LEVEL = { 1, 20, 40 } -- 칸이 열리는 레벨
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 138, 122)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 211, 110)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(123, 224, 160)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(122, 176, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 155, 255)),
})

local function txt(props)
	return UIKit.outline(UIKit.text(props))
end

-- 정수 보석(마름모) + 은은한 빛
local function gem(parent: Instance, pos: UDim2, size: number, color: Color3?, rainbow: boolean?)
	local holder = new("Frame", { Position = pos, Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Parent = parent })
	if color then
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.05, 1.05), Rotation = 45,
			BackgroundColor3 = color, BackgroundTransparency = 0.78, BorderSizePixel = 0, Parent = holder,
		})
	end
	local d = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.7, 0.7), Rotation = 45,
		BackgroundColor3 = if rainbow then Color3.new(1, 1, 1) else (color or Color3.fromRGB(42, 40, 44)), BorderSizePixel = 0, Parent = holder,
	})
	new("UIStroke", { Color = Color3.fromRGB(10, 10, 11), Thickness = 2, Parent = d })
	if rainbow then
		new("UIGradient", { Color = RAINBOW, Rotation = -45, Parent = d })
	elseif color then
		new("Frame", { Size = UDim2.fromScale(0.45, 0.45), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.55, BorderSizePixel = 0, Parent = d })
	end
	return holder
end

local function absorbed(player: Player)
	local list = {}
	for part in string.gmatch(player:GetAttribute("Essences") or "", "[^,]+") do
		local id, color = part:match("^(%w+):(%d+)$")
		if id and Essences.list[id] then
			table.insert(list, { id = id, color = tonumber(color) or 1 })
		end
	end
	return list
end

local function colorOf(ess)
	local e = Essences.list[ess.id]
	local c = e.colors[ess.color] or e.colors[1]
	return c
end

function EssenceWindow.open(camera, onClose)
	local player = Players.LocalPlayer
	local win = Window.open({ name = "EssenceWindow", title = "정수", W = 900, H = 620, camera = camera, onClose = onClose })
	local body = win.body
	local left = new("Frame", { Size = UDim2.new(0, 270, 1, 0), BackgroundTransparency = 1, Parent = body })
	-- 오른쪽(자세히): 글이 길면 줄을 바꾸고, 그래도 넘치면 아래로 스크롤
	local right = new("ScrollingFrame", {
		Position = UDim2.fromOffset(292, 0), Size = UDim2.new(1, -292, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 6, ScrollBarImageColor3 = C.DIM, Parent = body,
	})
	local RIGHT_W = 900 - 36 - 292 - 12 -- 창 폭 기준 내용 폭(스크롤 막대 자리 뺌)
	local selected = 1

	-- 글 높이 재기(줄 바꿈 포함)
	local function textHeight(text: string, size: number, width: number): number
		if text == "" then
			return 0
		end
		local params = Instance.new("GetTextBoundsParams")
		params.Text = text
		params.Font = UITheme.Bold
		params.Size = math.floor(size * require(script.Parent.TextScale).K + 0.5) -- 12-16 글자 1.35배와 같게 잰다
		params.Width = width
		local ok, v = pcall(TextService.GetTextBoundsAsync, TextService, params)
		return if ok then math.ceil(v.Y) else size * 2
	end

	local shownKey = nil -- 같은 정수를 다시 그릴 땐 스크롤 위치를 그대로 둔다(다른 정수를 고를 때만 맨 위로)
	local function renderDetail(ess)
		local key = ess and (ess.id .. ":" .. tostring(ess.color)) or ""
		local keepY = if key == shownKey then right.CanvasPosition.Y else 0
		shownKey = key
		right:ClearAllChildren()
		right.CanvasPosition = Vector2.zero
		if keepY > 0 then
			task.defer(function()
				right.CanvasPosition = Vector2.new(0, keepY)
			end)
		end
		if not ess then
			txt({ Position = UDim2.fromOffset(4, 150), Size = UDim2.new(1, -8, 0, 34), Text = "흡수한 정수가 없다", TextSize = 26, TextColor3 = C.DIM, Parent = right })
			txt({ Position = UDim2.fromOffset(4, 192), Size = UDim2.new(1, -8, 0, 52), Text = "던전에서 몬스터가 떨어뜨린 정수를 주워 흡수하면\n스탯·패시브·액티브 스킬이 붙는다.", TextSize = 18, TextColor3 = C.DIM, TextWrapped = true, Parent = right })
			return
		end
		local e = Essences.list[ess.id]
		local c = colorOf(ess)
		gem(right, UDim2.fromOffset(2, 0), 62, c.color, e.rainbow)
		local title = txt({ Position = UDim2.fromOffset(80, 4), Size = UDim2.new(1, -86, 0, 34), Text = e.name .. "의 정수", TextSize = 30, TextColor3 = C.GOLD, TextXAlignment = L, TextScaled = true, Parent = right })
		new("UITextSizeConstraint", { MaxTextSize = 30, Parent = title })
		local kind = if e.guardian then "균열 수호자 · " else ""
		txt({ Position = UDim2.fromOffset(80, 38), Size = UDim2.new(1, -86, 0, 22), Text = string.format("%s%d등급 · %s", kind, e.grade, c.name), TextSize = 18, TextColor3 = C.DIM, TextXAlignment = L, Parent = right })
		Window.goldLine(right, UDim2.fromOffset(0, 76), UDim.new(1, -12))

		-- 스탯: 두 줄씩
		local y = 88
		local i = 0
		for _, sid in Stats.order do
			local v = e.statIds[sid]
			if v then
				local col, row = i % 2, math.floor(i / 2)
				local cell = new("Frame", {
					Position = UDim2.new(col * 0.5, col * 6, 0, y + row * 32), Size = UDim2.new(0.5, -18, 0, 30),
					BackgroundTransparency = 1, Parent = right,
				})
				txt({ Size = UDim2.fromScale(1, 1), Text = Stats.list[sid].name, TextSize = 20, TextXAlignment = L, Parent = cell })
				txt({ Size = UDim2.fromScale(1, 1), Text = string.format("%+d", v), TextSize = 20, TextColor3 = if v >= 0 then C.GOOD else C.BAD, TextXAlignment = R, Parent = cell })
				i += 1
			end
		end
		y += math.ceil(i / 2) * 32 + 12

		-- 패시브: 이름 한 줄, 설명은 그 아래로 줄을 바꿔 전부
		local pText = if e.passive then e.passive.desc else ""
		local pH = textHeight(pText, 18, RIGHT_W - 28)
		local pasH = 12 + 26 + (if pH > 0 then pH + 6 else 0) + 10
		local pas = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, -12, 0, pasH), Parent = right })
		UIKit.wash(pas, C.GOLD, 0.82, 1).ZIndex = 0
		txt({ Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 26), Text = if e.passive then e.passive.name else "패시브 없음", TextSize = 20, TextColor3 = C.GOLD, TextXAlignment = L, Parent = pas })
		if pH > 0 then
			txt({
				Position = UDim2.fromOffset(14, 40), Size = UDim2.new(1, -28, 0, pH + 4), Text = pText, TextSize = 18, TextColor3 = C.DIM,
				TextXAlignment = L, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Parent = pas,
			})
		end
		y += pasH + 12

		-- 액티브: 두 칸씩, 칸 높이는 그 줄에서 긴 설명에 맞춤
		local acts = Essences.activesOf(ess.id, ess.color)
		local boxW = math.floor((RIGHT_W - 12) / 2) - 6
		for k = 1, #acts, 2 do
			local rowH = 0
			for j = k, math.min(k + 1, #acts) do
				local a = Essences.actives[acts[j]]
				rowH = math.max(rowH, 36 + textHeight(a.desc, 15, boxW - 28) + 12)
			end
			for j = k, math.min(k + 1, #acts) do
				local a = Essences.actives[acts[j]]
				local col = j - k
				local box = UIKit.panel({
					small = true, Position = UDim2.new(col * 0.5, if col == 1 then 0 else 0, 0, y),
					Size = UDim2.new(0.5, -12, 0, rowH), Parent = right,
				})
				txt({ Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 26), Text = a.name, TextSize = 21, TextXAlignment = L, Parent = box })
				txt({
					Position = UDim2.fromOffset(14, 36), Size = UDim2.new(1, -28, 0, rowH - 42), Text = a.desc, TextSize = 15, TextColor3 = C.DIM,
					TextXAlignment = L, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Parent = box,
				})
			end
			y += rowH + 8
		end
		-- 스크롤 끝 여백
		new("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(1, 4), BackgroundTransparency = 1, Parent = right })
	end

	local function render()
		left:ClearAllChildren()
		local list = absorbed(player)
		local open = math.max(player:GetAttribute("EssenceSlots") or 1, 1)
		local tickets = player:GetAttribute("RemoveTickets") or 0
		win.setSub(string.format('칸 %d / %d    <font color="#D6B46C">정수 지우기권 %d</font>', #list, open, tickets))
		if selected > #list then
			selected = math.max(1, #list)
		end
		for i = 1, 3 do
			local ess = list[i]
			local cell = UIKit.panel({ small = true, Position = UDim2.fromOffset(0, (i - 1) * 82), Size = UDim2.new(1, 0, 0, 72), Parent = left })
			if ess then
				local e = Essences.list[ess.id]
				local c = colorOf(ess)
				gem(cell, UDim2.fromOffset(12, 18), 36, c.color, e.rainbow)
				local nm = txt({ Position = UDim2.fromOffset(60, 12), Size = UDim2.new(1, -70, 0, 26), Text = e.name, TextSize = 21, TextScaled = true, TextColor3 = if i == selected then C.GOLD else C.TEXT, TextXAlignment = L, Parent = cell })
				new("UITextSizeConstraint", { MaxTextSize = 21, Parent = nm }) -- 긴 이름은 글자를 줄여 칸 안에
				txt({ Position = UDim2.fromOffset(60, 38), Size = UDim2.new(1, -70, 0, 20), Text = string.format("%d등급 · %s", e.grade, c.name), TextSize = 16, TextColor3 = if e.grade <= 5 then UIKit.gradeColor(e.grade) else C.DIM, TextXAlignment = L, Parent = cell })
				Window.select(cell, i == selected)
				local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8, Parent = cell })
				UIKit.hover(cell, hit)
				hit.Activated:Connect(function()
					if selected ~= i then
						selected = i
						render()
					end
				end)
			elseif i <= open then
				cell.BackgroundTransparency = 0.25
				gem(cell, UDim2.fromOffset(14, 20), 32, nil, false)
				txt({ Position = UDim2.fromOffset(60, 12), Size = UDim2.new(1, -70, 0, 26), Text = "빈 칸", TextSize = 20, TextColor3 = C.DIM, TextXAlignment = L, Parent = cell })
				txt({ Position = UDim2.fromOffset(60, 38), Size = UDim2.new(1, -70, 0, 20), Text = "정수를 흡수하면 여기에", TextSize = 15, TextColor3 = C.DIM, TextXAlignment = L, Parent = cell })
			else
				cell.BackgroundTransparency = 0.45
				gem(cell, UDim2.fromOffset(14, 20), 32, nil, false)
				txt({ Position = UDim2.fromOffset(60, 0), Size = UDim2.new(1, -70, 1, 0), Text = string.format("Lv %d에 열림", SLOT_LEVEL[i]), TextSize = 19, TextColor3 = C.DIM, TextXAlignment = L, Parent = cell })
			end
		end
		renderDetail(list[selected])
	end

	render()
	for _, attr in { "Essences", "EssenceSlots", "RemoveTickets" } do
		table.insert(win.conns, player:GetAttributeChangedSignal(attr):Connect(render))
	end
	win.show()
	return win
end

return EssenceWindow
