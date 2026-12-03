-- 세부 스탯 38종 (기획서 「스탯·성장」 탭 v0.2 기준) + 원작 표기 스탯 5종(12-04: 겜바바 아카이브 정수 도감에만 나오는 인내심·손재주·신장·집착·인식방해 — 효과 없음, 종족 기본값 0)
-- main: 육체(body) · 정신(mind) · 이능(arcane). 메인 수치 = 세부 스탯 × 계수의 합.
-- coef: 일반 1 · 희귀 3 · 초희귀 5 (12-02 확정). rare: 정수 예산에서 1을 2.5로 치는 스탯.
-- 속성 감응도·속성 내성은 기획서에서 한 줄(속성별)이라 38종으로 세고, 게임에선 속성마다 따로 갖는다.
local Stats = {}

Stats.MAINS = { "body", "mind", "arcane" }
Stats.MAIN_NAMES = { body = "육체", mind = "정신", arcane = "이능" }

Stats.ELEMENTS = { "fire", "frost", "lightning", "earth", "wind", "water" } -- 감응도
Stats.ELEMENT_NAMES = {
	fire = "화염", frost = "냉기", lightning = "번개", earth = "대지", wind = "바람", water = "물",
	poison = "독", holy = "신성", dark = "어둠", sun = "태양",
}
Stats.RES_ELEMENTS = { "fire", "lightning", "earth", "frost", "poison", "holy", "dark", "sun" } -- 내성

-- id, 이름, 메인, 계수, 희귀(nil | "rare" | "super"), 효과(설명), 문턱(설명)
local defs = {
	-- 육체
	{ "str", "근력", "body", 1, nil, "물리 공격력, 소지 무게" },
	{ "agi", "민첩성", "body", 1, nil, "이동 속도, 공격 속도" },
	{ "flex", "유연성", "body", 1, nil, "회피·치명타 소폭, 구르기 거리" },
	{ "physRes", "물리 내성", "body", 3, "rare", "받는 물리 피해 % 감소" },
	{ "bone", "골강도", "body", 1, nil, "방어력" },
	{ "weight", "체중", "body", 1, nil, "넉백 저항, 둔기 피해" },
	{ "pain", "고통내성", "body", 1, nil, "경직 시간 감소" },
	{ "regen", "자연 재생력", "body", 3, "rare", "전투 밖·안 초당 체력 회복" },
	{ "endurance", "지구력", "body", 1, nil, "기력 최대치·재생 속도" },
	{ "vigor", "기력", "body", 1, nil, "기력 최대치", "기력이 0이 되면 1.5초 탈진(못 뜀·못 구름)" },
	{ "cutting", "절삭력", "body", 1, nil, "검(날붙이) 피해" },
	{ "jump", "도약력", "body", 1, nil, "점프 높이" },
	{ "muscle", "근질량", "body", 5, "super", "근력 총합 1당 +1%" },
	{ "sight", "시각", "body", 1, nil, "원거리 사거리, 보이는 거리" },
	{ "smell", "후각", "body", 1, nil, "숨은 길·희귀 보물 반짝임 감지 거리", "일정 이상이면 마력 냄새로 포탈 방향 표시" },
	{ "hearing", "청각", "body", 1, nil, "은신·뒤쪽 적 소리 표시 범위" },
	{ "appetite", "식욕", "body", 1, nil, "효과 없음(원작 재미 요소)" },
	{ "boneDensity", "골밀도", "body", 1, nil, "캐릭터 키가 약간 작아짐(외형)" },
	{ "lung", "폐활량", "body", 1, nil, "물속 숨 참기 시간(6층 대해)" },
	{ "dexterity", "손재주", "body", 1, nil, "효과 없음(원작 표기 스탯)" },
	{ "height", "신장", "body", 1, nil, "효과 없음(원작 표기 스탯)" },
	-- 정신
	{ "fight", "투쟁심", "mind", 1, nil, "공포 저항, 체력 30% 이하일 때 공격력", "일정 이상이면 공포 상태에서 빨리 벗어남" },
	{ "mental", "정신력", "mind", 1, nil, "정신계 상태 이상 저항" },
	{ "control", "통제력", "mind", 1, nil, "공포·매혹 저항" },
	{ "perception", "인지력", "mind", 1, nil, "패링·회피 판정 시간 소폭 증가", "낮으면 반대로 둔해짐" },
	{ "sixth", "육감", "mind", 1, nil, "함정·숨은 방 감지, 기습 직전 경고 표시" },
	{ "adapt", "적응력", "mind", 1, nil, "디버프가 오래 걸릴수록 효과 감소" },
	{ "vision", "시야", "mind", 1, nil, "시야각, 회피 소폭" },
	{ "luck", "행운", "mind", 1, nil, "치명타 확률, 드롭률" },
	{ "discern", "분별력", "mind", 1, nil, "환각·위장(미믹·도플갱어) 간파" },
	{ "accuracy", "명중률", "mind", 1, nil, "투사체 유도, 회피당할 확률 감소" },
	{ "patience", "인내심", "mind", 1, nil, "효과 없음(원작 표기 스탯)" },
	{ "obsession", "집착", "mind", 1, nil, "효과 없음(원작 표기 스탯)" },
	{ "disrupt", "인식방해", "mind", 1, nil, "효과 없음(원작 표기 스탯)" },
	-- 이능
	{ "magicRes", "항마력", "arcane", 3, "rare", "받는 마법 피해 감소, 상태 이상 저항", "400 이상: 제압(기절·속박·넉백) 면역" },
	{ "soul", "영혼력", "arcane", 3, "rare", "스킬 자원(영혼력) 최대치, 재생은 총량에 비례" },
	{ "soulRegen", "영혼 재생력", "arcane", 5, "super", "영혼력 재생 속도" },
	{ "restore", "수복력", "arcane", 5, "super", "모든 회복·재생 효과 %(영혼력 회복 포함)" },
	{ "senseAll", "모든 속성 감응도", "arcane", 3, "rare", "모든 속성 스킬 위력" },
	{ "resAll", "모든 내성", "arcane", 1, nil, "모든 속성 피해 감소" },
	{ "mana", "마나 감응도", "arcane", 3, "rare", "속성 없는 마법 스킬 위력(마력탄·비전 광선 등)" },
}
for _, e in Stats.ELEMENTS do
	table.insert(defs, { "sense_" .. e, Stats.ELEMENT_NAMES[e] .. " 감응도", "arcane", 3, "rare", "그 속성 스킬 위력" })
end
for _, e in Stats.RES_ELEMENTS do
	table.insert(defs, {
		"res_" .. e, Stats.ELEMENT_NAMES[e] .. " 내성", "arcane", 1, nil, "그 속성 피해 감소",
		if e == "poison" then "100 이상: 중독(상)이 중독(하)로" else nil,
	})
end

Stats.order = {} -- 표시 순서
Stats.list = {} -- [id] = {id, name, main, coef, rare, effect, threshold}
Stats.byName = {} -- [이름] = id (정수·업적 데이터를 이름으로 적을 때)
for _, d in defs do
	local s = { id = d[1], name = d[2], main = d[3], coef = d[4], rare = d[5], effect = d[6], threshold = d[7] }
	Stats.list[s.id] = s
	Stats.byName[s.name] = s.id
	table.insert(Stats.order, s.id)
end
-- 원작·기획서의 다른 표기
Stats.byName["민첩"] = "agi"
Stats.byName["자연 재생"] = "regen"
Stats.byName["지각"] = "perception"
Stats.byName["시력"] = "sight"
Stats.byName["태양 내성"] = "res_sun"
Stats.byName["인식 방해"] = "disrupt"
Stats.byName["어둠저항력"] = "res_dark"

---------------------------------------------------------------- 종족 기본값(처음 뽑을 때 랜덤, 다시 뽑으면 새로 굴림)
-- 일반 5~15, 희귀 0~3, 초희귀 0, 육감 0~50, 행운 0~20. 속성별 감응도·내성은 0에서 시작(정수·장비로 얻음).
-- 종족 보정: 그 스탯 범위 +5 (보정 합은 종족마다 같게)
Stats.BASE_RANGE = { normal = { 5, 15 }, rare = { 0, 3 }, super = { 0, 0 } }
Stats.BASE_SPECIAL = { sixth = { 0, 50 }, luck = { 0, 20 } }
Stats.BASE_ZERO = { senseAll = true, resAll = true, dexterity = true, height = true, patience = true, obsession = true, disrupt = true } -- 원작 표기 스탯 5종은 정수로만 얻는다
for _, e in Stats.ELEMENTS do
	Stats.BASE_ZERO["sense_" .. e] = true
end
for _, e in Stats.RES_ELEMENTS do
	Stats.BASE_ZERO["res_" .. e] = true
end
Stats.RACE_MOD = {
	Human = { luck = 5, perception = 5, adapt = 5, cutting = 5 },
	Barbarian = { str = 5, bone = 5, weight = 5, pain = 5 },
	Beastkin = { agi = 5, smell = 5, hearing = 5, jump = 5 },
	Fairy = { flex = 5, sight = 5, mental = 5, mana = { 1, 5 } },
	Dwarf = { bone = 5, endurance = 5, weight = 5, physRes = { 1, 5 } },
}

-- 종족 기본값 굴림 → { [statId] = 값 }
function Stats.rollRace(raceId: string, rng: Random?)
	rng = rng or Random.new()
	local mod = Stats.RACE_MOD[raceId] or {}
	local out = {}
	for _, id in Stats.order do
		local s = Stats.list[id]
		local range
		if Stats.BASE_ZERO[id] then
			range = { 0, 0 }
		else
			range = Stats.BASE_SPECIAL[id] or Stats.BASE_RANGE[s.rare or "normal"]
		end
		local m = mod[id]
		if type(m) == "table" then
			range = m
		elseif type(m) == "number" then
			range = { range[1] + m, range[2] + m }
		end
		local v = if range[2] > range[1] then (rng :: Random):NextInteger(range[1], range[2]) else range[1]
		if v ~= 0 then
			out[id] = v
		end
	end
	return out
end

-- 출처 이름(상태창·로그 표시용)
Stats.SOURCE_NAMES = {
	race = "종족 기본값",
	level = "레벨",
	ach = "업적",
	train = "훈련",
	raceEnh = "종족 강화",
	growth = "순환의 고리",
	deep = "심층 진입",
	heredity = "유전",
}

return Stats
