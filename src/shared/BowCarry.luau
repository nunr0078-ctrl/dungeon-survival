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

-- drawn = true: 왼손 · false: 등
function BowCarry.set(char: Model?, drawn: boolean)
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
			w.C0 = c0
		end
	else
		local ut = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
		if ut and ut:IsA("BasePart") then
			w.Part0 = ut
			w.C0 = BowCarry.BACK
		end
	end
	m:SetAttribute("Drawn", drawn)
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
	if not BowCarry.drawn(char) then
		BowCarry.set(char, true)
	end
end

-- 서버: 주기적으로 불러 시간이 지난 활을 등으로
function BowCarry.tick(char: Model?)
	if not char or not BowCarry.drawn(char) then
		return
	end
	local u = char:GetAttribute("BowUntil")
	if typeof(u) ~= "number" or os.clock() > u then
		BowCarry.set(char, false)
	end
end

return BowCarry
