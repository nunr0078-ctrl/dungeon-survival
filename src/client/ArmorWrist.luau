-- 장갑 손 조각 손목 각도 (12-19 새벽 사용자 「손목 각도만 너무 삐뚤어져 있어서 손목 각도가 팔하고 떨어져」)
--   무기 드는 자세(한손 무기·방패)는 손목을 많이 꺾는다(오른손 약 36°, 방패 든 왼손 약 84°).
--   장갑 손 조각이 손에 그대로 붙어 있으면 아래팔 조각과 따로 놀아 손이 팔에서 떨어져 꺾인 판처럼 보였음.
--   → 손 조각은 손목 꺾임의 KEEP(30%)만 따라가게 한다. 아래팔 조각과 거의 한 줄로 이어진 건틀릿처럼 보이고, 동작 느낌은 조금 남는다.
--   맨손(몸 Hand)은 장갑을 끼면 서버(ArmorVisual HIDE)가 숨긴다 — 장갑 손 조각이 손 자리를 대신한다.
--   애니메이션(무기 각도)은 그대로. 화면에만 적용(각 클라이언트가 모든 캐릭터에 대해 매 프레임 손 조각 Weld.C0 만 고친다).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ArmorWrist = {}

local KEEP = 0.3
local SIDES = {
	{ piece = "gloves_RH", hand = "RightHand", motor = "RightWrist" },
	{ piece = "gloves_LH", hand = "LeftHand", motor = "LeftWrist" },
}

local baseC0: { [Weld]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
local IDENT = CFrame.new()

local function fix(char: Model)
	local gear = char:FindFirstChild("ArmorGear")
	if not gear then
		return
	end
	for _, s in SIDES do
		local piece = gear:FindFirstChild(s.piece)
		local hand = char:FindFirstChild(s.hand)
		local m = hand and hand:FindFirstChild(s.motor)
		local w = piece and piece:FindFirstChildWhichIsA("Weld")
		if w and m and m:IsA("Motor6D") then
			local base = baseC0[w]
			if not base then
				base = w.C0
				baseC0[w] = base
			end
			local t = m.Transform
			-- 손 = 아래팔·C0·T·C1⁻¹ → 손 조각을 아래팔·C0·T(30%)·C1⁻¹·base 에 두려면 손 기준으로 C1·T⁻¹·T(30%)·C1⁻¹·base
			w.C0 = m.C1 * t:Inverse() * IDENT:Lerp(t, KEEP) * m.C1:Inverse() * base
		end
	end
end

function ArmorWrist.start()
	-- 애니메이션이 손목을 돌린 뒤(PreAnimation 다음)·물리가 몸 자리를 잡기 전 → 한 프레임 늦지 않게
	RunService.PreSimulation:Connect(function()
		for _, pl in Players:GetPlayers() do
			local c = pl.Character
			if c then
				fix(c)
			end
		end
	end)
end

return ArmorWrist
