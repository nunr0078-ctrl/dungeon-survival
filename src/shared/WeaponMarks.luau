-- 무기 표시점 읽기 (12-14, docs/WEAPON_SPEC.md 2장)
--   무기 모델(서버 GearVisual 이 캐릭터 안에 만드는 HeldWeapon · HeldOffhand · HeldShield) 안의 Attachment 이름으로 위치를 찾는다.
--   이펙트·잔상은 손 위치를 짐작하지 말고 여기서 읽는다 → 진짜 무기 모델로 바뀌어도(길이·모양이 달라도) 그대로 따라간다.
--   표시점: 근접·지팡이 Base·Tip · 지팡이 Muzzle · 활 Nock·Rest·TopTip·BottomTip · 방패 Center
local WeaponMarks = {}

-- which: "HeldWeapon"(기본) · "HeldOffhand" · "HeldShield"
function WeaponMarks.model(ch: Instance?, which: string?): Model?
	local m = ch and ch:FindFirstChild(which or "HeldWeapon")
	if m and m:IsA("Model") and m.PrimaryPart then
		return m
	end
	return nil
end

function WeaponMarks.att(ch: Instance?, name: string, which: string?): Attachment?
	local m = WeaponMarks.model(ch, which)
	if not m then
		return nil
	end
	local a = (m.PrimaryPart :: BasePart):FindFirstChild(name)
	if a and a:IsA("Attachment") then
		return a
	end
	for _, d in m:GetDescendants() do
		if d:IsA("Attachment") and d.Name == name then
			return d
		end
	end
	return nil
end

function WeaponMarks.pos(ch: Instance?, name: string, which: string?): Vector3?
	local a = WeaponMarks.att(ch, name, which)
	return a and a.WorldPosition
end

function WeaponMarks.cf(ch: Instance?, name: string, which: string?): CFrame?
	local a = WeaponMarks.att(ch, name, which)
	return a and a.WorldCFrame
end

-- 날(근접 무기): Base·Tip 둘 다 있으면 (Base, Tip) 월드 위치
function WeaponMarks.blade(ch: Instance?, which: string?): (Vector3?, Vector3?)
	local b, t = WeaponMarks.pos(ch, "Base", which), WeaponMarks.pos(ch, "Tip", which)
	if b and t then
		return b, t
	end
	return nil, nil
end

-- 무기 모델 기준(Grip 좌표) 표시점 위치 — 잔상 붙임점처럼 무기 안에 다시 붙일 때
function WeaponMarks.local_(m: Model, name: string): Vector3?
	local root = m.PrimaryPart
	if not root then
		return nil
	end
	for _, d in m:GetDescendants() do
		if d:IsA("Attachment") and d.Name == name then
			return root.CFrame:PointToObjectSpace(d.WorldPosition)
		end
	end
	return nil
end

return WeaponMarks
