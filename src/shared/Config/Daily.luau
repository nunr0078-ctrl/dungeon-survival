-- 오늘의 목표(일일 퀘스트, 12-19 사용자 「일일 퀘스트 같은 것도」 → 「오늘의 목표 따로 추가」)
--   매일 아침 6시(한국 시간)에 새로 3개 · 저절로 셈(받으러 갈 필요 없음) · 끝내는 순간 그 목표 보상이 바로 들어옴(12-23, 예전엔 단추를 눌러야)
--   셋을 다 끝내면 상자 하나(Config/DailyBox) · 창에서 직접 연다
--   12-23 사용자 「셋을 다 깨면 하루 20분 정도 걸릴 분량」 → 칸마다 하는 일을 나눔:
--     첫째 = 던전에서 살아 돌아오기(드나드는 데 약 4분) · 둘째 = 사냥(약 12분, 셋 중 제일 큼) · 셋째 = 마을 일·보물(약 4분)
--     분 = 1분에 6마리 잡는다고 보고 어림한 것(정예는 12마리에 하나꼴) → 친구 테스트 때 재서 KINDS.need 를 맞춘다
--   목록은 날짜 + 플레이어 번호로 정해져서 같은 날엔 다시 접속해도 같음 · 주기 의뢰(30분마다)는 그대로 따로
-- 저장: d.daily = { day = 날짜 번호, goals = { { kind, need, prog, claimed } … }, bonus = 상자를 열었나, box = 나온 것 }
-- 화면: 플레이어 속성 "Daily" = JSON { day, goals, bonus, box, resetAt, now }
local Progression = require(script.Parent.Progression)

local Daily = {}

Daily.COUNT = 3
Daily.RESET_HOUR = 6 -- 한국 시간
Daily.TZ = 9 * 3600

-- 종류 · 칸(slot) · 제목(%d = 개수) · 개수(레벨에 따라) · 걸리는 시간 어림(분)
Daily.KINDS = {
	run = { slot = 1, title = "던전에서 살아 돌아오기", need = function(_lv) return 1 end, min = 4 },
	kill = { slot = 2, title = "몬스터 %d마리 처치", need = function(lv) return 60 + math.min(4, math.floor(lv / 10)) * 5 end, min = 12 },
	elite = { slot = 2, title = "정예 · 보스 %d마리 처치", need = function(_lv) return 6 end, min = 12 },
	enhance = { slot = 3, title = "대장간에서 강화 %d번", need = function(_lv) return 1 end, min = 3 },
	request = { slot = 3, title = "의뢰 %d개 끝내기", need = function(_lv) return 1 end, min = 5, needRequests = true },
	treasure = { slot = 3, title = "희귀 보물 %d개 줍기", need = function(_lv) return 1 end, min = 5 },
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

-- 하나 끝낼 때 보상(레벨에 맞춰): 골드, 경험치
function Daily.reward(level: number): (number, number)
	local lv = math.max(1, level or 1)
	return 400 + lv * 50, math.floor(Progression.expToNext(lv) * 0.08)
end

-- 오늘 목록(같은 날·같은 사람이면 늘 같음)
function Daily.roll(day: number, userId: number, level: number, requestsOk: boolean)
	local rng = Random.new(day * 7919 + (userId % 100000))
	local out = {}
	for slot = 1, Daily.COUNT do
		local pool = {}
		for _, k in Daily.ORDER do
			local t = Daily.KINDS[k]
			if t.slot == slot and (requestsOk or not t.needRequests) then
				table.insert(pool, k)
			end
		end
		local k = pool[rng:NextInteger(1, #pool)]
		table.insert(out, { kind = k, need = Daily.KINDS[k].need(level), prog = 0 })
	end
	return out
end

return Daily
