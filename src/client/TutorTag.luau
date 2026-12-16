-- 튜토리얼 안내(TutorCoach)가 「누를 곳」을 찾을 수 있게 화면 조각에 이름을 붙인다(12-16 밤).
--   TutorTag.set(조각, "menu_가방") → CollectionService 태그 "TutorTarget" + 속성 Tutor = 이름
local CollectionService = game:GetService("CollectionService")

local TutorTag = {}
TutorTag.TAG = "TutorTarget"

function TutorTag.set(obj: Instance?, name: string)
	if not obj then
		return
	end
	obj:SetAttribute("Tutor", name)
	CollectionService:AddTag(obj, TutorTag.TAG)
end

-- 이름이 같은 것 중 화면에 실제로 보이는 것 하나(여럿이면 화면에서 가장 위·왼쪽 — 목록 맨 앞 줄)
function TutorTag.find(name: string): GuiObject?
	local best, bestKey = nil, math.huge
	for _, o in CollectionService:GetTagged(TutorTag.TAG) do
		if o:GetAttribute("Tutor") == name and o:IsA("GuiObject") and o.Parent then
			local g = o:FindFirstAncestorOfClass("ScreenGui")
			if g and g.Enabled and o.AbsoluteSize.X > 2 and o.AbsoluteSize.Y > 2 then
				local vis = true
				local p: Instance? = o
				while p and p ~= g do
					if p:IsA("GuiObject") and not p.Visible then
						vis = false
						break
					end
					p = p.Parent
				end
				if vis then
					local key = o.AbsolutePosition.Y * 10000 + o.AbsolutePosition.X
					if key < bestKey then
						best, bestKey = o, key
					end
				end
			end
		end
	end
	return best
end

-- 이름이 prefix 로 시작하는 것 중 보이는 것 하나(예: "equip_cand_" — 어느 무기든)
function TutorTag.findPrefix(prefix: string): GuiObject?
	for _, o in CollectionService:GetTagged(TutorTag.TAG) do
		local n = o:GetAttribute("Tutor")
		if type(n) == "string" and string.sub(n, 1, #prefix) == prefix then
			local hit = TutorTag.find(n)
			if hit then
				return hit
			end
		end
	end
	return nil
end

return TutorTag
