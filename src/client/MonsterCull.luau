-- 멀리 있는 몬스터는 내 화면에서만 감춘다(렉 방지, 12-03)
--   1~4층 몬스터가 한 서버에 모두 있어(수백 마리) 클라이언트가 전부 그리면 프레임이 크게 떨어진다.
--   서버는 그대로(멀리 있는 몬스터는 서버에서 이미 잠든다) — 여기서는 보이는 것만 끈다:
--     · 몸 부품: LocalTransparencyModifier = 1 (내 화면에서만 투명, 서버가 바꾸는 Transparency 와 겹치지 않음)
--     · 정예 금빛 윤곽(Highlight): Enabled = false (Highlight 는 한 화면에 31개까지라 아끼기도 함)
--   머리 위 체력바는 BillboardGui.MaxDistance(60)로 이미 멀면 안 그려진다.
--   폴더에서 빼거나 옮기지 않는다(다른 스크립트가 Monsters 폴더·ChildAdded 를 쓰고, 서버 위치 갱신이 끊기지 않게).
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

local MonsterCull = {}
MonsterCull.FAR = 240 -- 이보다 멀면 감춘다(바깥 필드 안개 끝 ~260)
MonsterCull.NEAR = 220 -- 이보다 가까워지면 다시 보인다(경계에서 깜빡이지 않게 간격을 둔다)
MonsterCull.EVERY = 0.4

local hidden: { [Model]: RBXScriptConnection } = {}

local function setLook(model: Model, off: boolean)
	local v = if off then 1 else 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = v
		elseif d:IsA("Highlight") then
			d.Enabled = not off
		end
	end
end

local function hide(model: Model)
	if hidden[model] then
		return
	end
	setLook(model, true)
	-- 감춰진 동안 새로 붙는 부품(불길·소환 표시 등)도 감춘다
	hidden[model] = model.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
		elseif d:IsA("Highlight") then
			d.Enabled = false
		end
	end)
end

local function show(model: Model)
	local conn = hidden[model]
	if not conn then
		return
	end
	conn:Disconnect()
	hidden[model] = nil
	if model.Parent then
		-- 다시 보일 때 툭 튀어나오지 않게 0.6초 동안 서서히(12-05)
		local fade = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				TweenService:Create(d, fade, { LocalTransparencyModifier = 0 }):Play()
			elseif d:IsA("Highlight") then
				d.Enabled = true
			end
		end
	end
end

function MonsterCull.isHidden(model: Model): boolean
	return hidden[model] ~= nil
end

function MonsterCull.start()
	local folder = Workspace:WaitForChild("Monsters")
	task.spawn(function()
		while true do
			task.wait(MonsterCull.EVERY)
			local ch = player.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			local at = if root then root.Position else Workspace.CurrentCamera.CFrame.Position
			for _, m in folder:GetChildren() do
				if m:IsA("Model") then
					local ok, pivot = pcall(m.GetPivot, m)
					if ok then
						local d = (pivot.Position - at).Magnitude
						if d > MonsterCull.FAR then
							hide(m)
						elseif d < MonsterCull.NEAR then
							show(m)
						end
					end
				end
			end
			-- 사라진 몬스터 정리
			for m, conn in hidden do
				if m.Parent ~= folder then
					conn:Disconnect()
					hidden[m] = nil
				end
			end
		end
	end)
end

return MonsterCull
