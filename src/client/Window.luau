-- 메뉴 창 공용 틀(정수·스탯, 앞으로 가방·장비·스킬도): 가운데 돌판(금테·모서리 장식·지형도 무늬) + 제목 띠 + 닫기.
-- 한 번에 하나만 열린다. 열 때 화면이 살짝 어두워지고 창이 페이드 + 살짝 커지며 나타난다. 단축키 없음(오른쪽 메뉴로만 연다).
--   local win = Window.open({ name = "EssenceWindow", title = "정수", W = 900, H = 560, camera = camera, onClose = fn })
--   ... win.body 안에 내용을 만든 뒤 win.show()
--   win.setSub(text)  제목 띠 오른쪽 글자,  win.close()
--   opts.side = { W = 560, title = "가방" } → 오른쪽에 판을 하나 더(거래 창 + 가방, 12-11 시안 B2). win.sideBody · win.setSideSub(text)
--   12-11 사용자: 창이 열리면 뒤 화면(3D·HUD)이 살짝 작아진다(UIZoom)
local Players = game:GetService("Players")

local UIKit = require(game:GetService("ReplicatedStorage").Shared.UIKit)
local UIZoom = require(script.Parent.UIZoom)

local new = UIKit.new
local C = UIKit.C

local Window = {}

local current = nil

function Window.isOpen(): boolean
	return current ~= nil
end

-- 지금 열린 창 이름(opts.name) — 단축키로 같은 창을 다시 누르면 닫기용
function Window.currentName(): string?
	return current and current.name
end

function Window.closeCurrent()
	if current then
		current.close()
	end
end

function Window.open(opts)
	if current then
		current.close(true)
	end
	local player = Players.LocalPlayer
	local cam = workspace.CurrentCamera
	local W, H = opts.W or 900, opts.H or 560

	local gui = new("ScreenGui", {
		Name = opts.name or "Window", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 25, Enabled = false, -- 내용을 다 만든 뒤 show()에서 켠다(깜박임 방지)
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player.PlayerGui,
	})
	local group = UIKit.fadeGroup({ Size = UDim2.fromScale(1, 1), Parent = gui })
	-- 바깥: 은은하게 어둡게(가장자리가 더 어두운 그라데이션). 누르면 닫힘
	local shade = new("TextButton", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35,
		BorderSizePixel = 0, AutoButtonColor = false, Text = "", Parent = group,
	})
	new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 0.1),
		}),
		Parent = shade,
	})

	local side = opts.side
	local SIDE_GAP = 18
	local totalW = if side then W + SIDE_GAP + side.W else W
	local content = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(totalW, H),
		BackgroundTransparency = 1, Parent = group,
	})
	-- 창 안 빈 곳을 눌러도 뒤의 어둠(누르면 닫힘)으로 새지 않게 막는 판(12-11 고침: 빈 곳을 누르면 창이 닫히던 것)
	new("TextButton", { Name = "Sink", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, AutoButtonColor = false, Text = "", ZIndex = 0, Parent = content })
	local fit = new("UIScale", { Parent = content })
	local function rescale()
		local vs = cam.ViewportSize
		fit.Scale = math.min(1, (vs.X - 40) / totalW, (vs.Y - 40) / H)
	end
	rescale()
	local conns = { cam:GetPropertyChangedSignal("ViewportSize"):Connect(rescale) }

	local panel = UIKit.panel({ Size = UDim2.new(0, W, 1, 0), BackgroundTransparency = 0.04, Active = true, noFx = true, Parent = content })
	UIKit.texture(panel)
	local header = UIKit.header(panel, opts.title or "", 46, 25)
	-- 12-05 효과: 열 때 판 전체에 광택 한 번 + 제목 띠에 가끔 은은한 광택, 금테가 천천히 숨 쉼
	local shinePanel = UIKit.shine(panel, { width = 0.4, strength = 0.96, time = 2 })
	UIKit.shine(header, { width = 0.25, strength = 0.95, time = 2.6, every = 10, delay = 3 })
	local rim = panel:FindFirstChild("GoldRim")
	local rimStroke = rim and rim:FindFirstChildOfClass("UIStroke")

	local sub = UIKit.outline(UIKit.text({
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -118, 0, 0), Size = UDim2.new(0, 520, 1, 0),
		TextSize = 18, TextColor3 = C.DIM, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = header.ZIndex, Parent = header,
	}))
	sub.RichText = true

	-- 닫기: 종족 창과 같은 빨간 그라데이션(작게)
	local closeBtn = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(96, 32),
		BackgroundColor3 = Color3.fromRGB(150, 26, 30), BorderSizePixel = 0, AutoButtonColor = false, Text = "",
		ZIndex = header.ZIndex + 2, Parent = header,
	})
	new("UIGradient", {
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 0.3), NumberSequenceKeypoint.new(1, 0) }),
		Parent = closeBtn,
	})
	new("UIStroke", { Color = Color3.fromRGB(200, 60, 60), Thickness = 1, Transparency = 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = closeBtn })
	UIKit.outline(UIKit.text({
		Size = UDim2.new(1, -12, 1, 0), Text = "닫기", TextSize = 19, TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = closeBtn.ZIndex, Parent = closeBtn,
	}))

	-- 내용 자리(제목 띠 아래)
	local body = new("Frame", {
		Name = "Body", Position = UDim2.fromOffset(18, 62), Size = UDim2.new(1, -36, 1, -80), BackgroundTransparency = 1,
		ZIndex = panel.ZIndex + 1, Parent = panel,
	})

	-- 오른쪽 판(선택): 같은 돌판 · 제목 띠만(닫기는 왼쪽 판에)
	local sideBody, sideSub = nil, nil
	if side then
		local sp = UIKit.panel({ Position = UDim2.fromOffset(W + SIDE_GAP, 0), Size = UDim2.new(0, side.W, 1, 0), BackgroundTransparency = 0.04, Active = true, noFx = true, Parent = content })
		UIKit.texture(sp)
		local sh = UIKit.header(sp, side.title or "", 46, 25)
		sideSub = UIKit.outline(UIKit.text({
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 0), Size = UDim2.new(0, 360, 1, 0),
			TextSize = 16, TextColor3 = C.DIM, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = sh.ZIndex, Parent = sh,
		}))
		sideSub.RichText = true
		sideBody = new("Frame", {
			Name = "SideBody", Position = UDim2.fromOffset(18, 62), Size = UDim2.new(1, -36, 1, -80), BackgroundTransparency = 1,
			ZIndex = sp.ZIndex + 1, Parent = sp,
		})
	end

	if opts.camera then
		opts.camera.pushUI()
	end

	local win = { gui = gui, body = body, panel = panel, conns = conns, sideBody = sideBody }
	function win.setSideSub(text: string)
		if sideSub then
			sideSub.Text = text
		end
	end
	local closed = false
	function win.setSub(text: string)
		sub.Text = text
	end
	local shown = false
	function win.show()
		if shown then
			return
		end
		shown = true
		UIKit.fadeIn(group)
		gui.Enabled = true
		UIKit.blur(true)
		UIZoom.push()
		task.delay(0.08, shinePanel)
		if rimStroke then
			task.delay(UIKit.FADE_IN.Time + 0.05, function()
				if not closed then
					UIKit.breathe(rimStroke, "Transparency", 0.15, 0.6, 3.2)
				end
			end)
		end
	end
	function win.close(instant: boolean?)
		if closed then
			return
		end
		closed = true
		if shown then
			UIKit.blur(false)
			UIZoom.pop()
		end
		if current == win then
			current = nil
		end
		for _, c in conns do
			c:Disconnect()
		end
		if instant then
			gui:Destroy()
		else
			UIKit.fadeOut(group, function()
				gui:Destroy()
			end)
		end
		if opts.camera then
			opts.camera.popUI()
		end
		if opts.onClose then
			task.spawn(opts.onClose)
		end
	end
	shade.Activated:Connect(function()
		win.close()
	end)
	closeBtn.Activated:Connect(function()
		win.close()
	end)
	win.name = opts.name
	current = win
	return win
end

-- 금빛 그라데이션 선(왼쪽 진하고 오른쪽으로 사라짐)
function Window.goldLine(parent: GuiObject, pos: UDim2, width: UDim)
	local line = new("Frame", {
		Position = pos, Size = UDim2.new(width.Scale, width.Offset, 0, 1), BackgroundColor3 = C.GOLD,
		BackgroundTransparency = 0.15, BorderSizePixel = 0, Parent = parent,
	})
	new("UIGradient", { Transparency = NumberSequence.new(0, 1), Parent = line })
	return line
end

-- 고른 칸 표시: 왼쪽에서 금빛이 번지고 금테
function Window.select(cell: GuiObject, on: boolean)
	local wash = cell:FindFirstChild("SelWash")
	local stroke = cell:FindFirstChild("SelStroke")
	if on and not wash then
		wash = UIKit.wash(cell, C.GOLD, 0.68, 1)
		wash.Name = "SelWash"
		wash.ZIndex = 0
		local ring = new("Frame", { Name = "SelStroke", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = cell.ZIndex, Parent = cell })
		new("UIStroke", { Color = C.GOLD, Thickness = 1.5, Transparency = 0.1, Parent = ring })
	elseif not on and wash then
		wash:Destroy()
		if stroke then
			stroke:Destroy()
		end
	end
end

return Window
