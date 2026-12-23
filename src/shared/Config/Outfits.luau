-- 옷(12-23 피드백 3차 사용자 「맨 갈색 몸에 아무 옷도 없다 — 기본 탐험가 옷 입혀 줘」 · 「옷은 갑옷 아래 입는 걸로, 옷 없을 때는 기본 옷으로」)
--   클래식 셔츠·바지 그림(직접 그림 — tools/explorer_clothes.py). 갑옷·각반·장화를 끼면 그 부위는 갑옷이 덮는다
--   나중에: 옷 뽑기 상자(등급 · 확률표). 그때 여기에 옷을 더하고 PlayerData 에 입은 옷 id 를 둔다
local Outfits = {}

Outfits.DEFAULT = "explorer_vest"

Outfits.list = {
	explorer_vest = { name = "탐험가의 가죽 조끼", shirt = 118389811561340, pants = 117820685932754 },
	explorer_ranger = { name = "순찰자의 웃옷", shirt = 95169776328898, pants = 120306452079444 },
	explorer_gambeson = { name = "용병의 누빈 옷", shirt = 130226972260530, pants = 120992352296614 },
}

-- 가진 옷 · 입은 옷(서버가 플레이어 속성으로 알려 준다). 아직 저장이 없어 기본 옷만 — 스튜디오에서는 모두 보임(시안용)
function Outfits.owned(player: Player): { string }
	local out = { Outfits.DEFAULT }
	local have = player:GetAttribute("Outfits")
	if type(have) == "string" then
		for id in string.gmatch(have, "[^,]+") do
			if Outfits.list[id] and id ~= Outfits.DEFAULT then
				table.insert(out, id)
			end
		end
	end
	return out
end
function Outfits.worn(player: Player): string
	local w = player:GetAttribute("Outfit")
	return if type(w) == "string" and Outfits.list[w] then w else Outfits.DEFAULT
end

return Outfits
