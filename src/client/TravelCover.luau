-- 12-16 밤 사용자 「화면 전환은 로딩(모델·조명) 다 끝난 뒤에」:
--   캐릭터가 한 번에 멀리(TELEPORT_DIST 넘게) 옮겨지면(던전 입장·층 이동·광장 귀환·포탈·부활) 그 프레임을 그리기 전에 검은 막으로 가리고,
--   새 자리 둘레를 스트리밍으로 받은 뒤 부품·빛이 더 안 들어올 때까지(QUIET 초) 기다렸다가 천천히 걷는다.
--   첫 접속은 LoadingScreen 이 맡으므로 그동안(로딩·시작 화면)은 건드리지 않는다.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local UIKit = require(game:GetService("ReplicatedStorage").Shared.UIKit)

local TravelCover = {}
TravelCover.TELEPORT_DIST = 120 -- 한 프레임에 이만큼 넘게 움직이면 순간이동으로 본다(구르기·점멸 스킬은 훨씬 짧다)
TravelCover.NEAR = 220 -- 새 자리 둘레 이 거리 안에 들어오는 부품만 센다
TravelCover.QUIET = 0.6 -- 이 시간 동안 새 부품이 없으면 다 들어온 것
TravelCover.MIN = 0.35
TravelCover.MAX = 7

local player = Players.LocalPlayer
local gui, shade, label
local busy = 0 -- 지금 가리고 있는 순번(겹쳐 오면 마지막 것만 걷는다)

local function build()
	gui = UIKit.new("ScreenGui", {
		Name = "TravelCover", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60, Enabled = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
	shade = UIKit.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = gui })
	label = UIKit.text({
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -36, 1, -30), Size = UDim2.fromOffset(300, 28),
		Text = "불러오는 중…", TextSize = 16, TextColor3 = UIKit.C.DIM, TextXAlignment = Enum.TextXAlignment.Right, Parent = shade,
	})
end

local function firstLoading(): boolean
	local pg = player:FindFirstChild("PlayerGui")
	return pg ~= nil and (pg:FindFirstChild("LoadingScreen") ~= nil or pg:FindFirstChild("TitleScreen") ~= nil)
end

local function cover(at: Vector3)
	busy += 1
	local me = busy
	gui.Enabled = true
	shade.BackgroundTransparency = 0
	label.TextTransparency = 1
	TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()
	task.spawn(function()
		local t0 = os.clock()
		local last = os.clock()
		local conn = Workspace.DescendantAdded:Connect(function(d)
			if (d:IsA("BasePart") and (d.Position - at).Magnitude <= TravelCover.NEAR) or d:IsA("Light") then
				last = os.clock()
			end
		end)
		task.spawn(function()
			pcall(player.RequestStreamAroundAsync, player, at, 5)
			last = os.clock()
		end)
		while os.clock() - t0 < TravelCover.MAX do
			if os.clock() - t0 >= TravelCover.MIN and os.clock() - last >= TravelCover.QUIET then
				break
			end
			task.wait(0.05)
		end
		conn:Disconnect()
		if me ~= busy then
			return -- 그새 또 옮겨졌다 — 그쪽이 걷는다
		end
		local tw = TweenService:Create(shade, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 })
		TweenService:Create(label, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
		tw:Play()
		tw.Completed:Wait()
		if me == busy then
			gui.Enabled = false
		end
	end)
end

-- 옮겨진 자리의 땅이 내 화면에 들어올 때까지 몸을 붙잡아 둔다(12-24 사용자 「아예 안 빠지게」: 내 몸의 움직임은 내 컴퓨터가 계산하므로 땅이 늦으면 그대로 떨어진다)
local function footing(root: BasePart): boolean
	local rp = RaycastParams.new()
	rp.RespectCanCollide = true
	rp.FilterDescendantsInstances = { root.Parent :: Instance }
	return Workspace:Raycast(root.Position + Vector3.new(0, 1.5, 0), Vector3.new(0, -18, 0), rp) ~= nil
end
local function hold(root: BasePart)
	if root.Anchored or footing(root) then
		return
	end
	root.Anchored = true
	task.spawn(function()
		local t0, got = os.clock(), nil
		task.spawn(function()
			pcall(player.RequestStreamAroundAsync, player, root.Position, 8)
			got = os.clock()
		end)
		while root.Parent and os.clock() - t0 < 12 do
			if footing(root) or (got and os.clock() - got > 2.5) then -- 다 받았는데도 땅이 없으면 원래 허공인 곳
				break
			end
			task.wait()
		end
		if root.Parent then
			root.Anchored = false
		end
	end)
end

function TravelCover.start()
	build()
	local lastPos: Vector3? = nil
	local lastRoot: BasePart? = nil
	RunService:BindToRenderStep("TravelCover", Enum.RenderPriority.First.Value, function()
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			return
		end
		local pos = root.Position
		if root ~= lastRoot or (lastPos and (pos - lastPos).Magnitude > TravelCover.TELEPORT_DIST) then
			lastRoot = root
			hold(root) -- 첫 접속·부활도
		end
		if lastPos and (pos - lastPos).Magnitude > TravelCover.TELEPORT_DIST and not firstLoading() then
			cover(pos)
		end
		lastPos = pos
	end)
end

return TravelCover
