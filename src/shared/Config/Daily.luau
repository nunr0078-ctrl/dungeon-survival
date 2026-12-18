-- 오늘의 목표(일일 퀘스트, 12-19 사용자 「일일 퀘스트 같은 것도」 → 「오늘의 목표 따로 추가」 · 퀘스트 창 시안 3)
--   매일 아침 6시(한국 시간)에 새로 3개 · 저절로 셈(받으러 갈 필요 없음) · 하나 끝낼 때마다 퀘스트 창에서 「보상 받기」
--   셋 다 받으면 「셋 다 하면」 보상(영혼석 1 + 골드)도 받기
--   목록은 날짜 + 플레이어 번호로 정해져서 같은 날엔 다시 접속해도 같음 · 주기 의뢰(30분마다)는 그대로 따로
-- 저장: d.daily = { day = 날짜 번호, goals = { { kind, need, prog, claimed } … }, bonus = 받았나 }
-- 화면: 플레이어 속성 "Daily" = JSON { day, goals, bonus, resetAt, now }
local Progression = require(script.Parent.Progression)

local Daily = {}

Daily.COUNT = 3
Daily.RESET_HOUR = 6 -- 한국 시간
Daily.TZ = 9 * 3600

-- 종류 · 제목(%d = 개수) · 개수(레벨에 따라) · 설명
Daily.KINDS = {
	run = { title = "던전에서 살아 돌아오기", need = function(_lv) return 1 end, desc = "던전에 들어가 기다리기로 나오거나, 시간이 다 되거나, 10층을 깨고 돌아오면 된다(쓰러지면 안 셈)." },
	kill = { title = "몬스터 %d마리 처치", need = function(lv) return 30 + math.floor(lv / 5) * 5 end, desc = "던전 어느 층에서든 잡으면 센다." },
	elite = { title = "정예·수호자·보스 %d마리 처치", need = function(_lv) return 2 end, desc = "정예·균열 수호자·층 보스처럼 강한 몬스터." },
	enhance = { title = "대장간에서 강화 %d번", need = function(_lv) return 1 end, desc = "볼그림에게 아무 장비나 강화하면 된다(성공·실패 상관없음)." },
	request = { title = "주기 의뢰 %d개 끝내기", need = function(_lv) return 1 end, desc = "교관·종족 강화 NPC 의 의뢰를 끝내고 보고하면 된다.", needRequests = true },
	treasure = { title = "희귀 보물 %d개 줍기", need = function(_lv) return 1 end, desc = "던전 필드·균열에서 반짝이는 희귀 보물." },
}
Daily.ORDER = { "run", "kill", "elite", "enhance", "request", "treasure" }

-- 오늘 번호(아침 6시 기준)와 다음 바뀌는 시각
function Daily.dayOf(t: number): number
	return math.floor((t + Daily.TZ - Daily.RESET_HOUR * 3600) / 86400)
end
function Daily.resetAt(t: number): number
	return (Daily.dayOf(t) + 1) * 86400 - Daily.TZ + Daily.RESET_HOUR * 3600
end

function Daily.title(g): string
	local k = Daily.KINDS[g.kind]
	if not k then
		return "?"
	end
	return if string.find(k.title, "%%d") then string.format(k.title, g.need) else k.title
end

-- 하나 끝낼 때 보상(레벨에 맞춰) · 셋 다 하면 보상
function Daily.reward(level: number): (number, number)
	local lv = math.max(1, level or 1)
	return 400 + lv * 50, math.floor(Progression.expToNext(lv) * 0.08)
end
function Daily.bonus(level: number): (number, number)
	return 2000 + math.max(1, level or 1) * 100, 1 -- 골드, 영혼석
end

-- 오늘 목록(같은 날·같은 사람이면 늘 같음)
function Daily.roll(day: number, userId: number, level: number, requestsOk: boolean)
	local rng = Random.new(day * 7919 + (userId % 100000))
	local pool = {}
	for _, k in Daily.ORDER do
		if requestsOk or not Daily.KINDS[k].needRequests then
			table.insert(pool, k)
		end
	end
	local out = {}
	-- 「살아 돌아오기」는 늘 첫째(매일 던전 한 판이 기본), 나머지 둘은 섞어서
	table.insert(out, { kind = "run", need = 1, prog = 0 })
	table.remove(pool, table.find(pool, "run"))
	for _ = 2, Daily.COUNT do
		local i = rng:NextInteger(1, #pool)
		local k = table.remove(pool, i)
		table.insert(out, { kind = k, need = Daily.KINDS[k].need(level), prog = 0 })
	end
	return out
end

return Daily
