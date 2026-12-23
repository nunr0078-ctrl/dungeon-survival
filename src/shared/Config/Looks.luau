-- 치장(12-23 사용자: 치장 칸은 「옷 한 벌(위아래 같이) · 모자·머리 장식 · 등 장식(망토·날개)」 + 「갑옷 숨기기」). 능력치는 없다 — 겉모습만
--   옷: 클래식 셔츠·바지 그림(tools/explorer_clothes.py). 갑옷 아래에 입는다 → 갑옷을 다 입으면 가려지므로 「갑옷 숨기기」를 켜면 옷이 보인다(능력치는 그대로)
--   모자·등: model = ReplicatedStorage.LookModels 안의 모델 이름, 몸 부위(part)에 at 자리로 붙인다. 투구가 보일 때는 모자를 안 그린다
--   가진 것·입은 것은 PlayerData.looks = { own = {[id]=얻은 시각}, on = {[칸]=id}, hide } → 플레이어 속성 Looks · Look_outfit · Look_hat · Look_back · HideArmor
--   얻는 길(옷 뽑기)은 다음 단계 — LookService.give(player, id)
local Looks = {}

Looks.SLOTS = { "hat", "outfit", "back" }
Looks.SLOT_NAMES = { hat = "모자", outfit = "옷", back = "등" }
Looks.DEFAULT = "explorer_vest" -- 누구나 가진 기본 옷(사용자 확정 「가」)
-- 빈 칸 실루엣(tools/ui/look_slots.py): 한 장에 256칸 셋
Looks.EMPTY = { image = "rbxassetid://120944660266210", cell = 256, at = { hat = 0, outfit = 1, back = 2 } }

Looks.list = {
	explorer_vest = { slot = "outfit", name = "탐험가의 가죽 조끼", shirt = 118389811561340, pants = 117820685932754 },
	explorer_ranger = { slot = "outfit", name = "순찰자의 웃옷", shirt = 95169776328898, pants = 120306452079444 },
	explorer_gambeson = { slot = "outfit", name = "용병의 누빈 옷", shirt = 130226972260530, pants = 120992352296614 },
}

function Looks.get(id: string?)
	return if type(id) == "string" then Looks.list[id] else nil
end

-- 가진 것(칸을 주면 그 칸 것만). 기본 옷이 맨 앞, 나머지는 이름순
function Looks.owned(player: Player, slot: string?): { string }
	local out = {}
	for id in string.gmatch(player:GetAttribute("Looks") or "", "[^,]+") do
		local def = Looks.list[id]
		if def and id ~= Looks.DEFAULT and (not slot or def.slot == slot) then
			table.insert(out, id)
		end
	end
	table.sort(out, function(a, b)
		local x, y = Looks.list[a], Looks.list[b]
		if x.slot ~= y.slot then
			return (table.find(Looks.SLOTS, x.slot) or 9) < (table.find(Looks.SLOTS, y.slot) or 9)
		end
		return x.name < y.name
	end)
	if not slot or slot == "outfit" then
		table.insert(out, 1, Looks.DEFAULT)
	end
	return out
end

-- 그 칸에 입은 것(옷은 없으면 기본 옷)
function Looks.worn(player: Player, slot: string): string?
	local id = player:GetAttribute("Look_" .. slot)
	local def = Looks.get(id)
	if def and def.slot == slot then
		return id
	end
	return if slot == "outfit" then Looks.DEFAULT else nil
end

return Looks
