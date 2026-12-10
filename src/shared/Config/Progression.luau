-- 레벨·스킬 포인트·정수 칸 규칙 (기획서 확정본 기준, 경험치 곡선은 임시값)
-- 12-11 사용자: 회귀는 없앰(「정수가 없어지면 허무」) → 최대 레벨 100, Lv 50부터 하드 던전(일반 10층 누적 10회 클리어도 필요)
local Progression = {}

Progression.MAX_LEVEL = 100
Progression.SOUL_PACT_LEVEL = 40 -- 하우시엘 정수 [영혼의 계약](원작: 즉시 8레벨) → Lv 40(설계)
Progression.SKILL_MAX_RANK = 5

-- 하드 던전 입장 조건(12-11 사용자: 도전 의식)
Progression.HARD_LEVEL = 50
Progression.HARD_CLEARS = 10 -- 일반 던전 10층 클리어 누적 횟수(명예의 전당 「최다 클리어」와 같은 숫자)

function Progression.maxLevel(_old: any?): number
	return Progression.MAX_LEVEL
end

-- 다음 레벨까지 필요한 경험치 (임시 곡선, 1층 프로토타입에서 조정)
function Progression.expToNext(level: number): number
	return math.floor(40 * level ^ 1.6 + 60)
end

-- 스킬 배우기(12-02 확정): 해금 레벨 없이, 이 레벨마다 배울 칸이 하나씩 열리고 12개 중 아무거나 고른다
Progression.LEARN_LEVELS = { 1, 3, 5, 8, 10, 12, 16, 20, 22, 26, 30, 34 }
function Progression.learnSlots(level: number): number
	local n = 0
	for _, lv in Progression.LEARN_LEVELS do
		if level >= lv then
			n += 1
		end
	end
	return n
end
function Progression.nextLearnLevel(level: number): number?
	for _, lv in Progression.LEARN_LEVELS do
		if lv > level then
			return lv
		end
	end
	return nil
end

-- 스킬 포인트는 랭크 올리기에만: 2레벨마다 1포인트 (Lv 50 = 25, Lv 100 = 50). 12개 × 4랭크 = 48
function Progression.skillPoints(level: number): number
	return math.floor(level / 2)
end

-- 정수 칸: Lv 1에 1칸, Lv 20에 2칸, Lv 40에 3칸 (최대 3칸 고정)
function Progression.essenceSlots(level: number): number
	if level >= 40 then
		return 3
	elseif level >= 20 then
		return 2
	end
	return 1
end

Progression.SKILL_BAR_SLOTS = 9 -- 12-03: 6 → 9칸(1~6 + Z·X·C). 직업 액티브 9 + 정수 액티브까지 넣을 자리
Progression.SKILL_BAR_KEYS = { "1", "2", "3", "4", "5", "6", "Z", "X", "C" } -- 칸에 적히는 키

-- 레벨업 영혼력(12-02 확정): Lv 2~5 +10, Lv 6부터 +5 → Lv 50 265 · 만렙 Lv 100 515
function Progression.levelSoul(level: number): number
	level = math.max(1, math.floor(level))
	return (math.min(level, 5) - 1) * 10 + math.max(0, level - 5) * 5
end

-- 몬스터 경험치(웹판 방식: 잡을 때마다 지급, 12-02 확정). 등급별 기본값 × 몬스터 격.
-- 9등급은 1~2층, 등급이 오를수록 깊은 층(1~4층 9~7등급, 6~9층 5~3등급, 10층·수호자 2~1등급)
Progression.EXP_BY_GRADE = { [9] = 15, [8] = 40, [7] = 90, [6] = 180, [5] = 350, [4] = 700, [3] = 1400, [2] = 2800, [1] = 5600 }
Progression.EXP_RANK = { normal = 1, elite = 3, guardian = 10, boss = 20, lord = 40 }

-- 몬스터 데이터에 exp가 따로 적혀 있으면 그 값, 없으면 표에서
function Progression.monsterExp(def): number
	if def.exp then
		return def.exp
	end
	local base = Progression.EXP_BY_GRADE[def.grade or 9] or 15
	return math.floor(base * (Progression.EXP_RANK[def.rank or "normal"] or 1))
end

return Progression
