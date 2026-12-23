-- 화면 알림(토스트) — 12-02 확정: T2 「검은 띠 + 종류별 색 금선」, 체력바 바로 위
-- 새 알림은 맨 아래에서 살짝 떠오르며 나타나고, 먼저 뜬 알림들은 한 칸씩 부드럽게 밀려 올라간다.
-- 오래된 알림은 제자리에서 서서히 사라진다. 한 번에 최대 MAX개.
--
--   Toast.show(text, kind?)   kind: "info"(기본) | "reward"(획득·보상, 금색) | "warn"(경고, 빨강)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local UIKit = require(game:GetService("ReplicatedStorage").Shared.UIKit)

local K = UIKit.C
local new = UIKit.new

local Toast = {}

local MAX = 4 -- 동시에 보이는 개수
local LIFE = 2.8 -- 떠 있는 시간(초)
local BOTTOM = 180 -- 화면 아래에서 맨 아래 알림까지(체력바 바로 위)
local GAP = 38 -- 줄 간격
local RISE = 16 -- 새 알림이 떠오르는 거리

local MOVE = TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local IN = TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local OUT = TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

local KINDS = {
	info = { text = K.TEXT, line = K.DIM },
	reward = { text = K.GOLD, line = K.GOLD },
	warn = { text = K.BAD, line = K.BAD },
	feat = { text = K.GOLD, line = K.GOLD, chime = true }, -- 12-24 누군가의 +13 이상 강화(서버 전체)
	request = { text = K.GOLD, line = K.GOLD, chime = true }, -- 12-18 주기 의뢰: 새 의뢰·목표 달성 「또롱」
}
-- 12-18 저녁 주기 의뢰 「또롱」: 직접 만든 종 두 번(B5 → E6, 부드러운 울림 · tools/ui/request_chime 참고)
local CHIME = "rbxassetid://127542744588507"
local chimeAt = 0
local function chime()
	if os.clock() - chimeAt < 0.8 then
		return
	end
	chimeAt = os.clock()
	local SoundService = game:GetService("SoundService")
	local s = Instance.new("Sound")
	s.SoundId = CHIME
	s.Volume = 0.55
	s.SoundGroup = SoundService:FindFirstChild("SFX") :: SoundGroup?
	s.Parent = SoundService
	s:Play()
	s.Ended:Once(function()
		s:Destroy()
	end)
	task.delay(4, function()
		if s.Parent then
			s:Destroy()
		end
	end)
end

local gui
local items = {} -- 최신이 1번(맨 아래)
local lifted = 0 -- 아래에 다른 띠(스킬 배우기 알림)가 있으면 그만큼 위에서
function Toast.lift(px: number)
	lifted = px
end

local function slot(i: number, extra: number?)
	return UDim2.new(0.5, 0, 1, -BOTTOM - lifted - (i - 1) * GAP + (extra or 0))
end

-- 보이기(0) ↔ 숨기기(1) 사이를 원래 투명도 기준으로 트윈
local function fade(it, hidden: boolean, info: TweenInfo)
	for _, t in it.parts do
		local goal = if hidden then 1 else t[3]
		TweenService:Create(t[1], info, { [t[2]] = goal }):Play()
	end
end

local function remove(it)
	local i = table.find(items, it)
	if not i then
		return
	end
	table.remove(items, i)
	fade(it, true, OUT)
	task.delay(OUT.Time, function()
		it.frame:Destroy()
	end)
end

local function ensureGui()
	if gui and gui.Parent then
		return
	end
	gui = new("ScreenGui", {
		Name = "Toast", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50, -- 창이 열려도 보이게 맨 위
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
end

function Toast.show(text: string, kind: string?)
	ensureGui()
	local k = KINDS[kind or "info"] or KINDS.info
	if k.chime then
		chime()
	end

	local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = slot(1, RISE), Size = UDim2.fromOffset(460, 34), BackgroundTransparency = 1, Parent = gui })
	local band = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = f })
	new("UIGradient", {
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.4), NumberSequenceKeypoint.new(0.7, 0.4), NumberSequenceKeypoint.new(1, 1) }),
		Parent = band,
	})
	local line = new("Frame", { Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = k.line, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = f })
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.1), NumberSequenceKeypoint.new(1, 1) }), Parent = line })
	local label = UIKit.outline(UIKit.text({ Size = UDim2.fromScale(1, 1), Text = text, TextSize = 20, TextColor3 = k.text, TextTransparency = 1, Parent = f }))
	local stroke = label:FindFirstChildOfClass("UIStroke")
	local strokeBase = stroke.Transparency
	stroke.Transparency = 1

	local it = {
		frame = f,
		parts = { { band, "BackgroundTransparency", 0 }, { line, "BackgroundTransparency", 0 }, { label, "TextTransparency", 0 }, { stroke, "Transparency", strokeBase } },
	}
	table.insert(items, 1, it)

	-- 넘치면 맨 위(가장 오래된) 것부터 사라짐
	while #items > MAX do
		local last = items[#items]
		TweenService:Create(last.frame, MOVE, { Position = slot(MAX + 1) }):Play()
		remove(last)
	end
	-- 기존 알림은 한 칸씩 위로, 새 알림은 아래에서 떠오르며 나타남
	for i, other in items do
		TweenService:Create(other.frame, if other == it then IN else MOVE, { Position = slot(i) }):Play()
	end
	fade(it, false, IN)
	local play = UIKit.shine(f, { width = 0.3, strength = 0.9, time = 1.5, rotation = 0 })
	task.delay(0.15, play)

	task.delay(LIFE, function()
		remove(it)
	end)
end

return Toast
