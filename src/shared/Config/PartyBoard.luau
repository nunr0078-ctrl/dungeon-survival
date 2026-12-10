-- 광장 파티 모집 게시판(7단계, 12-11 사용자 확정: 시안 A 줄 목록, 자유 글 없이 고르기만)
local PartyBoard = {}

PartyBoard.GOALS = { "1~3층 사냥", "4~6층 사냥", "7~9층 사냥", "10층 클리어", "균열", "하드 던전" }

-- 레벨 범위: d = 올린 사람 레벨 ± d, min = 최소 레벨
PartyBoard.RANGES = {
	{ label = "아무나" },
	{ label = "내 레벨 ±5", d = 5 },
	{ label = "내 레벨 ±10", d = 10 },
	{ label = "Lv 50 이상", min = 50 },
}

PartyBoard.LIFE = 15 * 60 -- 글이 남아 있는 시간(초)

function PartyBoard.bounds(rangeIdx: number, level: number): (number, number)
	local r = PartyBoard.RANGES[rangeIdx] or PartyBoard.RANGES[1]
	if r.d then
		return math.max(1, level - r.d), level + r.d
	elseif r.min then
		return r.min, 999
	end
	return 1, 999
end

function PartyBoard.rangeText(minLv: number, maxLv: number): string
	if minLv <= 1 and maxLv >= 999 then
		return "아무나"
	elseif maxLv >= 999 then
		return string.format("Lv %d~", minLv)
	end
	return string.format("Lv %d~%d", minLv, maxLv)
end

return PartyBoard
