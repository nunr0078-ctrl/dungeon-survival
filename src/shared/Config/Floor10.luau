-- 10층 설정: 심연 (12-03, 형태만 — 지형·효과·부품은 나중에 다시 만든다)
--
-- 원작 근거 (나무위키 설정/미궁·몬스터·정수, 겜바바 아카이브)
--   · 미궁은 1층부터 10층까지, 마지막 층에 「심연의 문」이 있다. 문 너머(마지막 구역)는 '한 파티'만 들어갈 수 있다
--   · 1등급 몬스터의 80%가 10층에서만 나온다. 1등급은 모든 스킬이 즉사기나 다름없다
--   · 심연의 문 근처에는 밟기만 해도 즉사하는 함정 타일이 즐비하다
--   · 10층 마지막 부분에 퍼즐 같은 미니게임 — 정확한 선택지를 정확한 순서대로 골라야 하고, 여러 번 시도해야 하는데
--     실패의 대가가 최대 파티 전멸
--   · 길티고스(1등급 악마종): 끔찍한 날개 달린 돼지 새끼 같은 모습, 같은 마물을 먹는다(앞발 손톱을 포크처럼), 공격력·스킬은 2등급을 넘지만
--     맷집이 매우 약한 유리대포. 정수 (P)[원죄 포식]: 오오라, 반경 안 생명체에 '왜곡' — 몬스터는 죽어도 시체가 남고,
--     탐험가는 마석을 뱉거나 낮은 확률로 가진 정수를 떨군다. 먹으면 강해진다 / (A)[??색 마안]
--   · 스닉투라(1등급, 종말의 뱀): [만독지체](모든 독 무효·체액에 최상급 독·독 피해 증폭), [회광반조](체력 10% 미만에서 모든 능력치 2배·
--     상태 이상 면역, 체력이 계속 줄고 1분 동안 움직이지 못함), [멸망의 씨앗](반경 안 무작위 적에게 피할 수 없는 일격),
--     [치명적인 중독](체력 20% 이하 적에게 중독 효과 8배), [형태 변환](다른 1등급 스킬: 크립티드 [타락의 전조]·[불멸의 의지] 자연 재생력 +1000),
--     [독액분출]. 정수: (P)[회광반조]·[자가 복제](분신)
--   · 크립티드(1등급): [타락의 전조]
--   · 루드엘 리메닌 일행이 처음 10층에 닿은 뒤 계층군주가 소환되기 시작했다
-- 설계
--   · 12-03 본인 결정: 창세보구 없이 계층군주 「녹타르」(기획서 오리지널)를 잡으면 심연의 문이 열린다(문에 보구 홈 여섯은 모양만),
--     문 너머는 파티마다 따로(파티 시스템 전에는 녹타르를 같이 잡은 사람들이 한 무리)
--   · 필드 배치(탐식의 둥지·종말의 늪·타락의 첨탑·군주의 제단), 함정 타일 다리(안전한 길 하나, 희미하게 다른 금), 녹타르 패턴,
--     퍼즐(기둥 여섯 · 다섯 순서, 벽화는 관측의 원에 서 있을 때 앞 셋만 보여 줌, 4·5번째는 후보 둘을 반쪽씩,
--     틀릴 때마다 방 안 모두 25% → 50% → 즉사), 몬스터 수치
--   · 톨-라푸파(10층 히든 필드 전용)는 히든 필드 정보가 없어 뺌
local Floor10 = {}

Floor10.NAME = "심연"
Floor10.ORIGIN = Vector3.new(9000, 0, 16000)
Floor10.R = 360

Floor10.ARRIVE = Vector3.new(0, 0, 320)
Floor10.FIELDS = {
	NEST = { name = "탐식의 둥지", c = Vector3.new(-200, 0, 60), r = 120 }, -- 길티고스
	SWAMP = { name = "종말의 늪", c = Vector3.new(200, 0, 60), r = 120 }, -- 스닉투라
	SPIRE = { name = "타락의 첨탑", c = Vector3.new(0, 0, -90), r = 80 }, -- 크립티드
}
Floor10.ORDER = { "NEST", "SWAMP", "SPIRE" }

-- 심연의 문 앞: 함정 다리 → 군주의 제단(녹타르) → 심연의 문
Floor10.BRIDGE = { z0 = -190, cols = 7, rows = 6, tile = 8, trapRate = 0.45 } -- 앞쪽(z0)에서 뒤(−Z)로 rows줄
Floor10.PLAZA = { c = Vector3.new(0, 0, -290), r = 48 }
Floor10.DOOR = Vector3.new(0, 0, -338)

Floor10.PACKS = {
	NEST = { count = 4, comp = { { Gilthigos = { 1, 1 } }, { Gilthigos = { 1, 2 } } } }, -- 1등급: 하나둘씩(원작: 1등급 셋이면 문을 열 스펙도 힘들다)
	SPIRE = { count = 3, comp = { { Kryptid = { 1, 1 } } } },
}
Floor10.GILTHIGOS = { aura = 16, every = 3, spitChance = 0.35, spitMs = { 5, 15 }, essChance = 0.04, devourR = 24, devourHeal = 0.2, devourAtk = 0.1, devourMax = 3 }
Floor10.LORD_RESPAWN = 300 -- 녹타르를 잡은 뒤 다시 나타나기까지(초) — 함정 다리도 그때 새로 깐다
Floor10.SWAMP_POOL = { n = 5, dmg = 0.03, poison = 0.012 } -- 종말의 늪 독웅덩이: 0.5초마다 최대 체력 비율 + 중독
Floor10.BOSS_RESPAWN = 600

-- 문 너머 「심연의 방」(파티마다 따로)
Floor10.ROOM_SLOTS = {}
for k = 1, 6 do
	Floor10.ROOM_SLOTS[k] = Vector3.new(9000 + (k - 1) * 220, 0, 17000)
end
Floor10.ROOM = { r = 46, pillarR = 30, seqLen = 5, shown = 3, penalties = { 0.25, 0.5, 1 }, clearDelay = 6 }
Floor10.PILLARS = {
	{ name = "핏빛 문장", color = Color3.fromRGB(210, 50, 50) },
	{ name = "심해 문장", color = Color3.fromRGB(60, 100, 230) },
	{ name = "이끼 문장", color = Color3.fromRGB(70, 190, 90) },
	{ name = "황금 문장", color = Color3.fromRGB(230, 190, 60) },
	{ name = "자줏빛 문장", color = Color3.fromRGB(160, 70, 210) },
	{ name = "뼛빛 문장", color = Color3.fromRGB(230, 226, 214) },
}

local function L(amb, out, br, fogc, fs, fe, exp)
	return {
		Ambient = amb, OutdoorAmbient = out, Brightness = br, ClockTime = 0,
		FogColor = fogc, FogStart = fs, FogEnd = fe,
		EnvironmentDiffuseScale = 0.15, EnvironmentSpecularScale = 0.1, ExposureCompensation = exp or 0,
	}
end
Floor10.LIGHTING = {
	ABYSS = L(Color3.fromRGB(34, 26, 44), Color3.fromRGB(40, 30, 52), 0.3, Color3.fromRGB(10, 6, 16), 30, 320),
	NEST = L(Color3.fromRGB(50, 26, 30), Color3.fromRGB(56, 30, 34), 0.3, Color3.fromRGB(20, 6, 8), 26, 260),
	SWAMP = L(Color3.fromRGB(30, 46, 30), Color3.fromRGB(34, 52, 34), 0.3, Color3.fromRGB(8, 18, 8), 24, 240),
	SPIRE = L(Color3.fromRGB(26, 22, 40), Color3.fromRGB(30, 26, 46), 0.25, Color3.fromRGB(6, 4, 14), 22, 220),
	DOOR = L(Color3.fromRGB(46, 30, 66), Color3.fromRGB(52, 34, 74), 0.35, Color3.fromRGB(16, 8, 26), 40, 360, 0.05),
	ROOM = L(Color3.fromRGB(60, 48, 80), Color3.fromRGB(66, 52, 88), 0.5, Color3.fromRGB(14, 10, 22), 40, 260, 0.1),
}

function Floor10.contains(pos: Vector3): boolean
	local d = pos - Floor10.ORIGIN
	return Vector3.new(d.X, 0, d.Z).Magnitude <= Floor10.R + 30 and d.Y > -150 and d.Y < 300
end

-- 문 너머 방 번호(밖이면 nil)
function Floor10.roomAt(pos: Vector3): number?
	for k, o in Floor10.ROOM_SLOTS do
		local d = pos - o
		if Vector3.new(d.X, 0, d.Z).Magnitude <= Floor10.ROOM.r + 20 and d.Y > -100 and d.Y < 200 then
			return k
		end
	end
	return nil
end

function Floor10.fieldAt(pos: Vector3): string?
	if Floor10.roomAt(pos) then
		return "ROOM"
	end
	if not Floor10.contains(pos) then
		return nil
	end
	local d = pos - Floor10.ORIGIN
	if d.Z < Floor10.BRIDGE.z0 + 10 then
		return "DOOR"
	end
	for _, id in Floor10.ORDER do
		local f = Floor10.FIELDS[id]
		if Vector3.new(d.X - f.c.X, 0, d.Z - f.c.Z).Magnitude <= f.r then
			return id
		end
	end
	return "ABYSS"
end

function Floor10.runName(field: string?): string
	local f = field and Floor10.FIELDS[field]
	if field == "DOOR" then
		return Floor10.NAME .. " · 심연의 문"
	elseif field == "ROOM" then
		return Floor10.NAME .. " · 문 너머"
	end
	return if f then Floor10.NAME .. " · " .. f.name else Floor10.NAME
end

return Floor10
