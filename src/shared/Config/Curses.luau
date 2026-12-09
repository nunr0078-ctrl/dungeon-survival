-- 저주 흔적(12-10, 신전 저주 정화). 원작: 신전 신관에게 돈을 바치면 저주를 풀어 준다(주문 「아르테나 비아르」),
--   중첩된 저주가 15개 이상인데 신성력·마법으로 치료하지 않으면 신체 능력이 저하된다.
-- 게임(12-10 사용자 확정):
--   · 던전에서 저주에 걸릴 때마다 「저주 흔적」 1개 — 판이 끝나도 남는다(최대 30)
--   · 흔적 1개당 공격력 −1% · 받는 피해 +1%
--   · 15개 이상이면 「저주 잠식」: 최대 체력 −15% 더
--   · 신전 아델린이 정화(전부): 흔적 1개당 레벨 × 300 G, 잠식이면 2배
--   · 흔적을 남기는 저주: 2층 밴시 「원한의 징표」 · 6층 해골왕 저주 넷 · 균열 블라터 「원한」 · 백색신전 「신전의 저주」
--     + 저주 쓰는 몹(12-10 사용자 선택): 3층 오크 주술사 「주술 낙인」 · 3층 프로그맨 주술사 「늪의 저주」 · 5층 커스스톤 「저주의 돌」
--   · 몹이 거는 저주는 그 판에서 20초 동안 받는 피해 +5%(「저주」 표시)도 함께
local Curses = {}

Curses.MAX = 30
Curses.PER = 0.01 -- 흔적 1개당 공격력 −·받는 피해 +
Curses.ERODE = 15 -- 이 이상이면 잠식
Curses.ERODE_HP = 0.15 -- 잠식: 최대 체력 −
Curses.PRICE_PER_LEVEL = 300 -- 정화 값: 흔적 1개 × 레벨 × 이 값
Curses.ERODE_PRICE_MULT = 2
Curses.HEX = { taken = 0.05, dur = 20 } -- 몹 저주: 그 판에서 잠깐 받는 피해 +
Curses.SAME_KEY_GAP = 600 -- 같은 저주(같은 원인)는 10분에 한 번만 흔적을 남긴다(오러처럼 계속 걸리는 것)

-- 몹이 거는 저주(Monsters 정의의 curse 필드가 이름으로 가리킴)
Curses.MONSTER = {
	hexBrand = { name = "주술 낙인" }, -- 오크 주술사: 주술 불덩이 세 번째마다
	swamp = { name = "늪의 저주" }, -- 프로그맨 주술사: 독기 화살 세 번째마다
	stone = { name = "저주의 돌" }, -- 커스스톤: 맞으면 30%
}

function Curses.price(stacks: number, level: number): number
	if stacks <= 0 then
		return 0
	end
	local p = stacks * math.max(1, level) * Curses.PRICE_PER_LEVEL
	if stacks >= Curses.ERODE then
		p *= Curses.ERODE_PRICE_MULT
	end
	return math.floor(p)
end

-- 흔적 수 → { atk 배수, 받는 피해 더하기, 최대 체력 배수 }
function Curses.effect(stacks: number): (number, number, number)
	local n = math.clamp(math.floor(stacks or 0), 0, Curses.MAX)
	local hp = if n >= Curses.ERODE then 1 - Curses.ERODE_HP else 1
	return 1 - n * Curses.PER, n * Curses.PER, hp
end

return Curses
