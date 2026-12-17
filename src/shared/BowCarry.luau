--!strict
-- 활 메기(12-14 새벽, 사용자 결정: 「등에 메는걸로」)
--   평소엔 등에 대각선으로 메고, 쏘거나 스킬을 쓰면 왼손으로 옮긴다. 마지막으로 쏜 뒤 HOLD 초가 지나면 다시 등에.
--   등에 멜 때 활의 휜 면(시위 쪽 −Z)이 몸 옆을 보게 둔다 → 뒤(카메라)에서 휜 활과 시위가 보인다
--   (12-14 영상: 활 판이 카메라와 나란하면 옆면만 보여 「허리에 꽂힌 초록 막대기」처럼 보였다)
--   서버가 캐릭터 속성 BowUntil 로 상태를 정하고(모두에게 보임), 내 화면은 쏘는 순간 먼저 손으로 옮긴다(늦게 붙어 보이지 않게)
local BowCarry = {}

BowCarry.HOLD = 2.2 -- 마지막 공격 뒤 이만큼 손에 들고 있다가 등으로

-- 윗몸(UpperTorso) 기준: 등 뒤 0.62 · 위가 오른쪽 어깨 쪽으로 35° 기울어짐 · 활 X(두께) = 몸 뒤쪽, 활 Y(위) = 위, 활 Z = 몸 왼쪽
BowCarry.BACK = CFrame.new(0, 0.05, 0.62)
	* CFrame.Angles(0, 0, math.rad(-35))
	* CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0, 1), Vector3.new(0, 1, 0), Vector3.new(-1, 0, 0))

-- 12-17 사용자 「모션도 괜찮냐 직접 활로 넣어봐야지」 → 진짜 활을 들고 보니, 쏘고 난 뒤 손에 든 채(HOLD 동안) 팔이 내려가면
--   쏠 때 쥔 방향 그대로라 활이 발밑에 가로로 누워 다리를 꿰뚫어 보였음 → 팔 방향에 따라 쥐는 방향을 부드럽게 바꿈(BowCarry.align, 클라이언트 매 프레임):
--   팔을 앞으로 뻗으면(겨눔) HandC0 그대로 · 팔이 아래로 처지면 LOW = 활을 팔과 나란히 세로로(아래 끝이 앞으로 25°) · 그 사이는 섞음
BowCarry.LOW = CFrame.new(0, -0.15, 0) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(math.rad(-25), 0, 0)
BowCarry.AIM_MIN = 0.55 -- 쏜 뒤 적어도 이만큼은 겨눈 쥠 유지(그 뒤 공격 동작이 끝났으면 내려 듦)

local function parts(char: Model): (Model?, Weld?)
	local m = char:FindFirstChild("HeldWeapon")
	if not m or not m:IsA("Model") or m:GetAttribute("Kind") ~= "bow" then
		return nil, nil
	end
	local pp = m.PrimaryPart
	local w = pp and pp:FindFirstChild("GripWeld")
	if w and w:IsA("Weld") then
		return m, w
	end
	return m, nil
end

function BowCarry.isBow(char: Model?): boolean
	if not char then
		return false
	end
	local m = parts(char)
	return m ~= nil
end

-- drawn = true: 왼손 · false: 등 · low = 왼손에 내려 든 쥠
function BowCarry.set(char: Model?, drawn: boolean, low: boolean?)
	if not char then
		return
	end
	local m, w = parts(char)
	if not m or not w then
		return
	end
	if drawn then
		local hand = char:FindFirstChild("LeftHand") or char:FindFirstChild("Left Arm")
		local c0 = m:GetAttribute("HandC0")
		if hand and hand:IsA("BasePart") and typeof(c0) == "CFrame" then
			w.Part0 = hand
			w.C0 = c0 -- 내려 든 모양은 클라이언트 align 이 팔 방향 따라 섞음(서버는 겨눔 쥠 그대로)
		end
	else
		local ut = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
		if ut and ut:IsA("BasePart") then
			w.Part0 = ut
			w.C0 = BowCarry.BACK
		end
	end
	m:SetAttribute("Drawn", drawn)
	m:SetAttribute("Low", drawn and low == true)
end

-- 클라이언트 매 프레임(모든 궁수): 손에 든 활의 쥠을 왼팔 방향에 맞춰 섞음 — 팔이 앞이면 겨눔 쥠, 아래로 처지면 세로로 내려 든 쥠
function BowCarry.align(char: Model?)
	if not char then
		return
	end
	local m, w = parts(char)
	if not m or not w or m:GetAttribute("Drawn") ~= true then
		return
	end
	local hand = w.Part0
	local c0 = m:GetAttribute("HandC0")
	if not (hand and hand:IsA("BasePart") and hand.Name ~= "UpperTorso" and typeof(c0) == "CFrame") then
		return
	end
	local fingers = -hand.CFrame.UpVector -- 손목 → 손끝
	local f = math.clamp((-fingers.Y - 0.45) / 0.4, 0, 1) -- 손끝이 아래로 0.45 넘게 처지면 섞기 시작, 0.85 면 다 내려 듦
	f = f * f * (3 - 2 * f)
	local want = if f <= 0.001 then c0 elseif f >= 0.999 then BowCarry.LOW else c0:Lerp(BowCarry.LOW, f)
	if w.C0 ~= want then
		w.C0 = want
	end
end

-- 손에 들고 겨누는 중(내려 든 때 · 등에 멘 때는 false)
function BowCarry.aiming(char: Model?): boolean
	if not char then
		return false
	end
	local m = parts(char)
	return m ~= nil and m:GetAttribute("Drawn") == true and m:GetAttribute("Low") ~= true
end

-- 공격·스킬 동작(Action 이상)이 아직 돌고 있나(서버에서도 플레이어 동작이 보임)
local function attacking(char: Model): boolean
	local hum = char:FindFirstChildOfClass("Humanoid")
	local an = hum and hum:FindFirstChildOfClass("Animator")
	if not an then
		return false
	end
	for _, t in an:GetPlayingAnimationTracks() do
		if t.Priority.Value >= Enum.AnimationPriority.Action.Value and t.IsPlaying and t.WeightTarget > 0.05 then
			return true
		end
	end
	return false
end

function BowCarry.drawn(char: Model?): boolean
	if not char then
		return false
	end
	local m = parts(char)
	return m ~= nil and m:GetAttribute("Drawn") == true
end

-- 서버: 공격·스킬 때 부른다(HOLD 초 동안 손에)
function BowCarry.draw(char: Model?)
	if not char or not BowCarry.isBow(char) then
		return
	end
	char:SetAttribute("BowUntil", os.clock() + BowCarry.HOLD)
	char:SetAttribute("BowAimUntil", os.clock() + BowCarry.AIM_MIN)
	if not BowCarry.aiming(char) then
		BowCarry.set(char, true, false)
	end
end

-- 서버: 주기적으로 불러 시간이 지난 활을 등으로
function BowCarry.tick(char: Model?)
	if not char or not BowCarry.drawn(char) then
		return
	end
	local u = char:GetAttribute("BowUntil")
	if typeof(u) ~= "number" or os.clock() > u then
		if attacking(char) then -- 긴 스킬(폭풍 연사 등)은 동작이 끝날 때까지 손에
			char:SetAttribute("BowUntil", os.clock() + 0.4)
			return
		end
		BowCarry.set(char, false)
		return
	end
	local a = char:GetAttribute("BowAimUntil")
	if BowCarry.aiming(char) and (typeof(a) ~= "number" or os.clock() > a) and not attacking(char) then
		BowCarry.set(char, true, true) -- 쏘는 동작이 끝남 → 내려 든 쥠
	end
end

return BowCarry
