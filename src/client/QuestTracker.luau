-- 퀘스트 목표 표시 (12-02 확정: Q3 「새 목표」 알림 + Q4 진행 막대, 크기는 작은 한 줄에 맞춤)
-- 왼쪽 위 상태 패널 아래에 퀘스트를 여러 개 쌓고, 누른 퀘스트를 「추적」한다.
-- 추적 중인 퀘스트의 목표 지점엔 금색 마름모 표식 + 거리, 화면 밖이면 화면 가장자리에 붙어 방향을 알려 준다.
--
--   QuestTracker.set({ { id = "q1", group = "초보자 퀘스트", step = "1 / 4", title = "길드로 가 보자",
--                        progress = { 2, 3 }?, target = Vector3 | BasePart?, place = "길드" }, ... })
--   QuestTracker.track(id)        -- 추적할 퀘스트 고르기(왼쪽 목록을 눌러도 됨)
--   QuestTracker.announce(text)   -- 화면 위 가운데 「새 목표」 알림
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local RequestClient = require(script.Parent.RequestClient)
local UIKit = require(game:GetService("ReplicatedStorage").Shared.UIKit)

local player = Players.LocalPlayer
local K = UIKit.C
local new = UIKit.new
local L = Enum.TextXAlignment.Left

local QuestTracker = {}

local TOP = 172 -- 상태 패널(62~154) 바로 아래
local LEFT = 22
-- 화면 가장자리 표식 여백(왼·오른쪽 메뉴·위 재화·아래 스킬바를 피함)
local EDGE_L, EDGE_R, EDGE_T, EDGE_B = 70, 235, 90, 200

local gui, list, marker, markerText, banner
local quests = {} -- 지금 표시 중인 퀘스트들
local trackedId = nil
local rows = {}

local function txt(props)
	return UIKit.outline(UIKit.text(props))
end

local function diamond(parent, pos, s, color)
	local d = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(s, s), Rotation = 45,
		BackgroundColor3 = color or K.GOLD, BorderSizePixel = 0, Parent = parent,
	})
	new("UIStroke", { Color = Color3.new(), Thickness = 1.5, Parent = d })
	return d
end

local function targetPos(q): Vector3?
	local t = q and q.target
	if type(t) == "function" then
		t = t() -- 상황에 따라 바뀌는 목표(예: 광장에 있을 때만 던전 입구)
	end
	if typeof(t) == "Vector3" then
		return t
	elseif typeof(t) == "Instance" and t:IsA("BasePart") and t.Parent then
		return t.Position
	elseif typeof(t) == "Instance" and t:IsA("Model") and t.Parent then
		return t:GetPivot().Position
	end
	return nil
end

local function find(id)
	for _, q in quests do
		if q.id == id then
			return q
		end
	end
	return nil
end

-- 왼쪽 목록 다시 그리기
local function redraw()
	if not list then
		return -- 아직 화면을 안 만들었으면 start 때 그린다
	end
	for _, r in rows do
		r.frame:Destroy()
	end
	rows = {}
	local y = 0
	for _, q in quests do
		local tracked = q.id == trackedId
		local h = if q.progress then 80 else 58 -- 12-16 밤 글자 1.35배에 맞춰 줄 높이·너비 늘림
		local f = new("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(440, h), BackgroundTransparency = 1, Parent = list })
		diamond(f, UDim2.fromOffset(6, 12), 9, if tracked then K.GOLD else K.DIM)
		txt({
			Position = UDim2.fromOffset(20, 0), Size = UDim2.fromOffset(400, 26),
			Text = q.group .. (if q.step then "  " .. q.step else ""), TextSize = 16,
			TextColor3 = if tracked then K.GOLD else K.DIM, TextXAlignment = L, Parent = f,
		})
		local title = txt({
			Position = UDim2.fromOffset(0, 26), Size = UDim2.fromOffset(440, 32), Text = q.title, TextSize = 21,
			TextColor3 = if tracked then K.TEXT else K.DIM, TextXAlignment = L, Parent = f,
		})
		local dist = nil
		if tracked and targetPos(q) then
			dist = txt({ Position = UDim2.fromOffset(0, 28), Size = UDim2.fromOffset(100, 30), Text = "", TextSize = 17, TextColor3 = K.DIM, TextXAlignment = L, Parent = f })
		end
		if q.progress then
			local cur, max = q.progress[1], q.progress[2]
			local bar = new("Frame", { Position = UDim2.fromOffset(0, 66), Size = UDim2.fromOffset(200, 9), BackgroundColor3 = K.WELL, BorderSizePixel = 0, Parent = f })
			new("UIStroke", { Color = K.EDGE, Thickness = 2, Parent = bar })
			new("Frame", { Size = UDim2.fromScale(math.clamp(cur / math.max(max, 1), 0, 1), 1), BackgroundColor3 = if tracked then K.GOLD else K.DIM, BorderSizePixel = 0, Parent = bar })
			txt({ Position = UDim2.fromOffset(212, 58), Size = UDim2.fromOffset(100, 26), Text = cur .. " / " .. max, TextSize = 16, TextColor3 = if tracked then K.TEXT else K.DIM, TextXAlignment = L, Parent = f })
		end
		-- 누르면 이 퀘스트를 추적
		local b = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = f })
		b.Activated:Connect(function()
			QuestTracker.track(q.id)
		end)
		rows[q.id] = { frame = f, title = title, dist = dist }
		y += h + 10
	end
end

function QuestTracker.set(list_)
	quests = list_ or {}
	if not find(trackedId) then
		trackedId = if quests[1] then quests[1].id else nil
	end
	redraw()
end

function QuestTracker.track(id)
	if find(id) then
		trackedId = id
		redraw()
	end
end

function QuestTracker.trackedId()
	return trackedId
end

-- 화면 위 가운데 「새 목표」 알림 (잠깐 떴다가 사라짐)
function QuestTracker.announce(text: string, kicker: string?)
	if not banner then
		return
	end
	banner.Title.Text = text
	banner.Kicker.Text = kicker or "새 목표"
	banner.Visible = true
	UIKit.fadeIn(banner)
	local token = {}
	banner:SetAttribute("Token", tostring(token))
	task.delay(2.6, function()
		if banner:GetAttribute("Token") == tostring(token) then
			UIKit.fadeOut(banner, function()
				if banner:GetAttribute("Token") == tostring(token) then
					banner.Visible = false
				end
			end)
		end
	end)
end

local function build()
	gui = new("ScreenGui", {
		Name = "QuestTracker", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 8,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui"),
	})
	list = new("Frame", { Name = "List", Position = UDim2.fromOffset(LEFT, TOP), Size = UDim2.fromOffset(440, 400), BackgroundTransparency = 1, Parent = gui })

	-- 목표 지점 표식(화면 위에 그려서 따라다님)
	marker = new("Frame", { Name = "Marker", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(150, 56), BackgroundTransparency = 1, Visible = false, Parent = gui })
	diamond(marker, UDim2.new(0.5, 0, 0, 12), 16)
	markerText = txt({ Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 24), Text = "", TextSize = 18, Parent = marker })

	-- 새 목표 알림
	banner = UIKit.fadeGroup({ Name = "Banner", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 96), Size = UDim2.fromOffset(640, 100), Visible = false, Parent = gui })
	local band = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BorderSizePixel = 0, Parent = banner })
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(0.7, 0.35), NumberSequenceKeypoint.new(1, 1) }), Parent = band })
	for _, y in { 0, 1 } do
		local ln = new("Frame", { Position = UDim2.new(0, 0, y, -y), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = K.GOLD, BackgroundTransparency = 0.2, BorderSizePixel = 0, Parent = banner })
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = ln })
	end
	local kicker = txt({ Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 24), Text = "새 목표", TextSize = 18, TextColor3 = K.GOLD, Parent = banner })
	kicker.Name = "Kicker"
	local title = txt({ Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 44), Text = "", TextSize = 36, Parent = banner })
	title.Name = "Title"
end

-- 매 프레임: HUD가 숨으면 같이 숨고, 추적 표식·거리 갱신
local function step()
	local hud = player.PlayerGui:FindFirstChild("HUD")
	gui.Enabled = hud == nil or hud.Enabled
	local q = find(trackedId)
	local pos = targetPos(q)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (pos and root and gui.Enabled) then
		marker.Visible = false
		return
	end
	local d = math.floor((pos - root.Position).Magnitude + 0.5) -- 1스터드 = 1m (스킬 사거리와 같은 단위)
	local r = rows[q.id]
	if r and r.dist then
		r.dist.Text = d .. "m"
		local k = r.title.AbsoluteSize.X / 440 -- 창 열 때 HUD 가 살짝 작아져도(UIZoom) 어긋나지 않게
		r.dist.Position = UDim2.fromOffset(r.title.TextBounds.X / math.max(k, 0.01) + 10, 29)
	end
	local cam = workspace.CurrentCamera
	local vs = cam.ViewportSize
	local p, onScreen = cam:WorldToViewportPoint(pos)
	local x, y = p.X, p.Y
	if p.Z < 0 then -- 뒤쪽이면 반대로 뒤집어 가장자리로
		x, y = vs.X - x, vs.Y - y
	end
	local l, rr, t, b = EDGE_L, vs.X - EDGE_R, EDGE_T, vs.Y - EDGE_B
	local inside = onScreen and x > l and x < rr and y > t and y < b
	if not inside then
		local cx, cy = vs.X / 2, vs.Y / 2
		local dx, dy = x - cx, y - cy
		local sx = if dx > 0 then (rr - cx) / dx elseif dx < 0 then (l - cx) / dx else math.huge
		local sy = if dy > 0 then (b - cy) / dy elseif dy < 0 then (t - cy) / dy else math.huge
		local s = math.min(sx, sy)
		x, y = cx + dx * s, cy + dy * s
	end
	if inside then -- 12-23 같은 NPC 머리 위에 의뢰 표시(깃펜)가 떠 있으면 그 아래로 — 둘이 안 겹치게
		local tip = RequestClient.tipNear(pos)
		if tip then
			y = math.max(y, cam:WorldToViewportPoint(tip).Y + 34)
		end
	end
	marker.Position = UDim2.fromOffset(x, y)
	markerText.Text = (q.place or q.title) .. " · " .. d .. "m"
	marker.Visible = true
end

function QuestTracker.start()
	build()
	redraw()
	RunService.RenderStepped:Connect(step)
end

return QuestTracker
