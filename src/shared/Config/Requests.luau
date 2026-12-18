-- 주기 의뢰(12-18 저녁 사용자 확정): 30분마다 하나 · 최대 3개 · 받은 뒤 24시간 · 교관 + 종족 강화 NPC
--   종류(사용자 선택): 사냥(교관) · 소재 납품(종족 강화 NPC) · 마석 납품(종족 강화 NPC)
--   보상: 경험치·골드, 가끔 영혼석 — 양은 레벨에 맞춰 자동
--   표시: 왼쪽 위 퀘스트 줄 아래(의뢰 시안 A) · 새 의뢰 「또롱」 + 알림 · NPC 머리 위 말풍선 + 깃펜(시안 2, 작게) · 말 걸면 「의뢰받기」 → 대화(시안 C)
-- 저장: d.requests = { list = { 의뢰 … }, nextAt = 다음 의뢰 시각(os.time), seq = 번호 }
--   의뢰 = { id, kind = "hunt"|"mat"|"stone", giver = "job"|"race", floor, target(소재 id · 마석 등급), need, prog,
--            state = "offer"(NPC 가 들고 있음)|"active"(받음), until(받은 뒤 끝나는 시각), exp, gold, soul }
-- 화면은 플레이어 속성 "Requests"(JSON) 를 읽는다.
local Materials = require(script.Parent.Materials)
local Manastones = require(script.Parent.Manastones)
local Progression = require(script.Parent.Progression)

local Requests = {}

Requests.PERIOD = 30 * 60 -- 30분마다 하나
Requests.MAX = 3 -- 받은 것 + NPC 가 들고 있는 것 합쳐 최대
Requests.TTL = 24 * 60 * 60 -- 받은 뒤 24시간
Requests.SOUL_CHANCE = 0.08 -- 가끔 영혼석 1개
Requests.WEIGHT = { hunt = 4, mat = 3, stone = 3 }
Requests.TURNIN_RANGE = 16

-- 레벨 → 의뢰 층(최대 Lv 100 · 10층 — 10레벨마다 한 층). 수치 설계(임시)
function Requests.floorFor(level: number): number
	return math.clamp(math.ceil((level or 1) / 10), 1, 10)
end

-- 층 → 소재 단계(1~2층 1단계 … 9~10층 5단계, 미스티움은 의뢰로 안 받음)
function Requests.matTier(floor: number): number
	return math.clamp(math.ceil(floor / 2), 1, 5)
end

-- 층 → 마석 등급(1층 9등급 … 9·10층 1등급 — 원작처럼 깊을수록 높은 등급)
function Requests.stoneGrade(floor: number): number
	return math.clamp(10 - floor, 1, 9)
end

local function pickKind(rng: Random): string
	local total = 0
	for _, w in Requests.WEIGHT do
		total += w
	end
	local r = rng:NextNumber() * total
	for _, k in { "hunt", "mat", "stone" } do
		r -= Requests.WEIGHT[k]
		if r <= 0 then
			return k
		end
	end
	return "hunt"
end

-- 새 의뢰 하나(NPC 가 들고 있는 상태)
function Requests.roll(level: number, seq: number, rng: Random?)
	rng = rng or Random.new()
	local floor = Requests.floorFor(level)
	local kind = pickKind(rng :: Random)
	local q = { id = "r" .. seq, kind = kind, floor = floor, prog = 0, state = "offer" }
	local base = Progression.expToNext(level)
	local goldBase = 120 + level * 60
	if kind == "hunt" then
		q.giver = "job"
		q.need = (rng :: Random):NextInteger(15, 25)
		q.exp = math.floor(base * 0.12)
		q.gold = math.floor(goldBase * 1.0)
	elseif kind == "mat" then
		q.giver = "race"
		local tier = Requests.matTier(floor)
		local pool = {}
		for id, m in Materials.list do
			if m.tier == tier and #(m.from or {}) > 0 then
				table.insert(pool, id)
			end
		end
		table.sort(pool)
		q.target = pool[(rng :: Random):NextInteger(1, math.max(#pool, 1))] or "Steel"
		q.need = (rng :: Random):NextInteger(2, 4)
		q.exp = math.floor(base * 0.15)
		q.gold = math.floor(goldBase * 0.8 + Materials.price(q.target) * q.need * 1.3) -- 상점에 파는 값보다 낫게
	else
		q.giver = "race"
		q.target = Requests.stoneGrade(floor)
		q.need = (rng :: Random):NextInteger(8, 14)
		q.exp = math.floor(base * 0.1)
		q.gold = math.floor(goldBase * 0.6 + (Manastones.PRICE[q.target] or 500) * q.need * 1.25)
	end
	q.soul = if (rng :: Random):NextNumber() < Requests.SOUL_CHANCE then 1 else 0
	return q
end

-- 목표 이름(짧게)
function Requests.targetName(q): string
	if q.kind == "mat" then
		local m = Materials.list[q.target or ""]
		return m and m.name or "소재"
	elseif q.kind == "stone" then
		return Manastones.name(q.target or 9)
	end
	return q.floor .. "층 이상 몬스터"
end

-- 왼쪽 목록 한 줄 제목
function Requests.title(q): string
	if q.kind == "hunt" then
		return string.format("%d층 이상에서 몬스터 %d마리 처치", q.floor, q.need)
	elseif q.kind == "mat" then
		return string.format("%s %d개 가져오기", Requests.targetName(q), q.need)
	end
	return string.format("%s %d개 가져오기", Requests.targetName(q), q.need)
end

-- 의뢰를 주는 NPC 쪽 대사(의뢰받기 → 대화)
function Requests.pitch(q): string
	if q.kind == "hunt" then
		return string.format(
			"길드에 들어온 토벌 의뢰다. %d층 이상으로 내려가 몬스터 %d마리를 쓰러뜨리고 와라. 하루 안에 끝내면 된다. 보수는 길드가 넉넉히 쳐 준다.",
			q.floor, q.need
		)
	elseif q.kind == "mat" then
		return string.format(
			"마침 잘 왔군. 강화에 쓸 %s이 모자라. %d개만 구해다 주게. 하루 안에만 가져오면 수고비는 섭섭지 않게 챙겨 주지.",
			Requests.targetName(q), q.need
		)
	end
	return string.format(
		"%s이 %d개 필요하네. 던전에서 몬스터를 잡으면 나오는 그것 말일세. 하루 안에 가져다주면 값보다 후하게 쳐 주지.",
		Requests.targetName(q), q.need
	)
end

function Requests.rewardText(q): string
	local s = string.format("경험치 %d · %d G", q.exp or 0, q.gold or 0)
	if (q.soul or 0) > 0 then
		s ..= " · 영혼석 " .. q.soul
	end
	return s
end

return Requests
