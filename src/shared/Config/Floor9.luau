-- 9층 설정: 별무덤 (12-03, 형태만 — 지형·효과·부품은 나중에 다시 만든다)
--
-- 원작 근거 (나무위키 설정/미궁·몬스터·정수, 겜바바 아카이브 몬스터·스킬 도감)
--   · [운석](필드 효과): 운석이 떨어질 때 무대 조명이 켜진 듯 위에서 쏟아진 붉은 빛이 반경 50m 정도를 뒤덮는다.
--     중심부 5m 안에서 맞으면 즉사, 바깥에서 맞아도 고정 피해(어지간한 탱커도 한 방). 떨어진 뒤 크레이터 한가운데
--     벼락 줄기가 내리꽂히며 2등급 기가제르오스가 생겨난다
--   · 기가제르오스: 온몸이 전기가 흐르는 빛으로 이뤄진 거대한 인간형, 강력한 전기 이능, 엄청 민첩. 9층에서만, 2등급 최상위(천둥 거인)
--   · 태고의 땅(중심부): 특수 조건을 채우면 태고룡을 부를 수 있다
--   · 옛바위 초원(서): 「정령의 문」(히든 필드 이터널 홀), 3등급 바이욘(소형 인간형 불사종, 되살아난 고대 영웅, 정수를 써서 싸운다)
--   · 맹독 용암지(북): 포펜시스(평타로도 잡는 하위 잡몹)
--   · 꿈결 폭포(동): 별무덤에서 가장 어렵다. 필드 효과 [꿈꾸는 연못](범위 안에서 주기적으로 잠에 빠진다),
--     특수 보스 1등급 드라이즌(환상종, 거대한 뱀, [꿈꾸는 연못] 안에서 모든 피해·해로운 효과 무효), 5등급 홉피시(망둥어 같은 어류)
--   · 용골산(남): 특수 보스 1등급 본 드래곤(불사종, [본 브레스], 3페이즈 전까지 마법 100% 면역, 부위 파괴 시 생명력 10% 감소),
--     좀비 로드(물량으로 미는 언데드 잡몹)
--   · 4등급 나이트메어(이름만)
--   · 오우거(3등급, 단독으로 다니는 보스급 「숲의 폭군」)·볼-헤르찬(3등급 군집, 껍질로 덮인 초대형, 최상위 방어력) — 정수는 원작 수치·스킬,
--     9층 배치는 기획서 「정수 목록」 탭 제안(원작 서식지 미상) → 오우거는 옛바위 초원에 혼자, 볼-헤르찬은 맹독 용암지 무리(독 내성 +120 정수와 맞춤)
--
-- 설계
--   · 배치·크기, 운석 주기·피해 수치(즉사 = 최대 체력의 10배, 바깥 = 고정 1500), 기가제르오스 동시 최대 수,
--     포펜시스·좀비 로드·나이트메어 등급과 패턴, 나이트메어를 꿈결 폭포에, 본 드래고니안·용암거인을 용골산·맹독 용암지에
--   · 맹독 용암지 필드 효과(독 내성 −50), 태고룡 소환 조건(기가제르오스 셋을 잡으면 태고의 제단이 깨어난다), 10층 포탈 자리(태고의 땅 북쪽 끝)
--
-- 히든 필드 이터널 홀 (Floor9Hidden) — 원작
--   · 옛바위 초원의 「정령의 문」을 타면 나오는 히든 필드. 여러 타입의 필드가 있고 타입마다 맞는 1등급 원시 정령들이 있다
--   · 원시 정령을 목격하면 신화의 일부를 목격하는 업적. 화염 지대가 있다(아르민 탐사단이 떨어져 전멸할 뻔한 곳)
--   · 정령의 문을 타고 나가면 탐사했던 9층 이하 어디든 갈 수 있다
--   · 원시 정령의 땅: 원시 정령의 이능 [토성체]를 온전히 받아들이면 닿는 히든 필드. [필드 효과 - 원시 정령의 땅] → 상태 이상 [지양분].
--     곳곳의 세 가지 파편을 모두 합쳐 10개 부수면 자격을 얻어 탈출구로 나갈 수 있고, 깨고 나면 1분에 한 번꼴로 히든 피스가 나오는 노다지
--   설계: 대지·물·화염·바람 네 지대(화염만 원작 이름), 원시 정령 각 하나 + 원소 정령(3등급) 무리, 지대 효과(대지·화염 내성 −30,
--     화염 지대 열기, 물 지대 둔화, 바람 지대 돌풍), 들어가면 네 지대 가운데 아무 데나, 나가는 정령의 문은 5분마다 자리를 옮긴다,
--     나가면 9층 정령의 문으로(한 판 구조라 「어디든」 대신), [토성체] = 대지의 원시 정령이 4초 동안 발밑을 굳히는 것 — 끝까지 버티고 서 있으면
--     받아들인 것, [지양분] = 초당 체력 1% 회복 + 이동 속도 −15%, 파편 셋 = 흙·바위·수정, 노다지 = 1분마다 정수 하나
local Floor9 = {}

Floor9.NAME = "별무덤"
Floor9.ORIGIN = Vector3.new(-9000, 0, 12000) -- 태고의 땅 한가운데
Floor9.BOX = { hx = 680, hz = 680 }

-- 필드(ORIGIN 기준, 북 = −Z)
Floor9.FIELDS = {
	ANCIENT = { name = "태고의 땅", c = Vector3.new(0, 0, 0), r = 170 },
	OLDROCK = { name = "옛바위 초원", c = Vector3.new(-420, 0, 0), hx = 210, hz = 230 },
	VENOM = { name = "맹독 용암지", c = Vector3.new(0, 0, -420), hx = 230, hz = 210 },
	DREAM = { name = "꿈결 폭포", c = Vector3.new(420, 0, 0), hx = 210, hz = 230 },
	BONE = { name = "용골산", c = Vector3.new(0, 0, 420), hx = 230, hz = 210 },
}
Floor9.ORDER = { "ANCIENT", "OLDROCK", "VENOM", "DREAM", "BONE" }
Floor9.ARRIVE = Vector3.new(0, 0, 130) -- 8층 균열 클리어 포탈로 넘어오는 자리(태고의 땅 남쪽)
Floor9.TENTH_AT = Vector3.new(0, 0, -150) -- 10층 포탈 비석(설계)
Floor9.ALTAR_AT = Vector3.new(0, 0, 0) -- 태고의 제단(설계)
Floor9.RIFT_AT = Vector3.new(-120, 0, 40) -- 9층 균열(지옥성) 틈(설계 자리)

-- 몬스터 무리(필드별) — 3등급이 9층의 보통 몬스터(12-03 확정)
Floor9.PACKS = {
	-- 12-10 사용자: 1/3 수준으로(무리 7~8 → 4, 크기 줄임)
	OLDROCK = { count = 4, comp = { { Bayon = { 1, 1 } }, { Ogre = { 1, 1 } }, { Bayon = { 1, 1 } } } }, -- 오우거: 혼자 다닌다(원작)
	VENOM = { count = 4, comp = { { Popensis = { 2, 2 } }, { VolHerchan = { 2, 2 } }, { Popensis = { 1, 1 }, LavaGiant = { 1, 1 } } } }, -- 볼-헤르찬: 군집(원작)
	DREAM = { count = 4, comp = { { Hopfish = { 2, 2 } }, { Nightmare = { 1, 1 }, Hopfish = { 0, 1 } }, { DeepGiantSwarm = { 1, 2 } } } }, -- 심해 거인: 9층에선 군집(원작), 물가라 꿈결 폭포에(설계 배치)
	BONE = { count = 4, comp = { { ZombieLord = { 2, 3 } }, { BoneDragonian = { 1, 1 }, ZombieLord = { 1, 1 } } } },
}

-- [운석](원작 필드 효과): 수치는 설계
Floor9.METEOR = {
	every = 55, jitter = 15, -- 9층에 사람이 있으면 이만큼마다 한 번(초)
	warn = 5, -- 붉은 빛이 내려온 뒤 떨어지기까지(초)
	r = 50, core = 5, -- 반경 50m, 중심부 5m 즉사(원작)
	fixed = 1500, -- 바깥 고정 피해(설계)
	boltDelay = 2, -- 떨어지고 나서 벼락(초)
	maxGiga = 2, -- 기가제르오스 동시 최대(설계)
}
Floor9.VENOM_RES = -50 -- 맹독 용암지: 독 내성 −50(설계)
Floor9.DREAM_POND = { r = 34, sleepEvery = 8, sleep = 2 } -- [꿈꾸는 연못]: 범위 안에서 주기적으로 잠(원작), 수치 설계
Floor9.SUMMON_KILLS = 3 -- 태고룡: 기가제르오스를 이만큼 잡으면 제단이 깨어난다(설계)

-- 히든 필드: 이터널 홀(네 지대) · 원시 정령의 땅
Floor9.HALL = {
	ORIGIN = Vector3.new(-9000, 0, 15400), HALF = 250,
	ZONE_HALF = 118,
	ZONES = {
		EARTH = { name = "대지 지대", c = Vector3.new(-125, 0, -125), element = "earth", primal = "PrimalEarth", spirit = "EarthSpirit", color = Color3.fromRGB(150, 120, 80) },
		WATER = { name = "물 지대", c = Vector3.new(125, 0, -125), element = "water", primal = "PrimalWater", spirit = "WaterSpirit", color = Color3.fromRGB(80, 140, 220) },
		FIRE = { name = "화염 지대", c = Vector3.new(-125, 0, 125), element = "fire", primal = "PrimalFire", spirit = "FireSpirit", color = Color3.fromRGB(230, 90, 40) },
		WIND = { name = "바람 지대", c = Vector3.new(125, 0, 125), element = "wind", primal = "PrimalWind", spirit = "WindSpirit", color = Color3.fromRGB(170, 230, 200) },
	},
	ORDER = { "EARTH", "WATER", "FIRE", "WIND" },
	PACKS = 2, PACK = { 1, 2 }, -- 12-10: 3무리×2~3 → 2무리×1~2
	RES = -30, -- 대지·화염 지대: 그 속성 내성 −30
	HEAT = 0.01, -- 화염 지대: 초당 최대 체력의 1%
	WATER_SLOW = 0.85, -- 물 지대: 이동 속도
	GUST = { every = 7, knock = 18 }, -- 바람 지대 돌풍
	SIGHT = 50, -- 원시 정령 목격 거리
	GATE_MOVE = 300, -- 나가는 정령의 문이 자리를 옮기는 주기(초)
}
Floor9.PRIME = {
	ORIGIN = Vector3.new(-9000, 0, 16150), R = 110,
	SHARDS = { ShardSoil = 6, ShardStone = 6, ShardCrystal = 6 }, NEED = 10,
	TOSEONG = { every = 18, r = 7, warn = 4 }, -- [토성체]
	REGEN = 0.01, SLOW = 0.85, -- [지양분]
	BONANZA = 60, -- 노다지: 이만큼마다 정수 하나(초)
	BONANZA_POOL = { "Bayon", "Ogre", "VolHerchan", "Popensis", "Hopfish", "Nightmare", "ZombieLord", "EarthSpirit", "WaterSpirit", "FireSpirit", "WindSpirit" },
}

---------------------------------------------------------------- 조명(내 화면)
local function L(amb, out, br, fogc, fs, fe, exp)
	return {
		Ambient = amb, OutdoorAmbient = out, Brightness = br, ClockTime = 0,
		FogColor = fogc, FogStart = fs, FogEnd = fe,
		EnvironmentDiffuseScale = 0.2, EnvironmentSpecularScale = 0.1, ExposureCompensation = exp or 0,
	}
end
Floor9.LIGHTING = {
	ANCIENT = L(Color3.fromRGB(60, 56, 80), Color3.fromRGB(70, 66, 96), 0.6, Color3.fromRGB(26, 22, 40), 80, 600), -- 별이 박힌 밤(설계)
	OLDROCK = L(Color3.fromRGB(70, 74, 70), Color3.fromRGB(80, 86, 80), 0.6, Color3.fromRGB(30, 34, 30), 80, 560),
	VENOM = L(Color3.fromRGB(70, 80, 40), Color3.fromRGB(80, 90, 44), 0.5, Color3.fromRGB(40, 50, 10), 40, 300),
	DREAM = L(Color3.fromRGB(80, 70, 110), Color3.fromRGB(96, 84, 130), 0.7, Color3.fromRGB(70, 60, 110), 30, 260, 0.1),
	BONE = L(Color3.fromRGB(60, 58, 56), Color3.fromRGB(70, 66, 62), 0.4, Color3.fromRGB(24, 22, 20), 50, 400),
	H_EARTH = L(Color3.fromRGB(96, 80, 60), Color3.fromRGB(110, 92, 70), 0.7, Color3.fromRGB(60, 46, 30), 60, 420),
	H_WATER = L(Color3.fromRGB(60, 84, 120), Color3.fromRGB(70, 96, 140), 0.7, Color3.fromRGB(30, 50, 90), 50, 380),
	H_FIRE = L(Color3.fromRGB(120, 50, 30), Color3.fromRGB(140, 60, 34), 0.6, Color3.fromRGB(90, 30, 10), 40, 300),
	H_WIND = L(Color3.fromRGB(100, 120, 110), Color3.fromRGB(120, 140, 130), 1.0, Color3.fromRGB(170, 200, 190), 70, 500),
	PRIME = L(Color3.fromRGB(110, 96, 70), Color3.fromRGB(130, 112, 80), 0.9, Color3.fromRGB(120, 100, 60), 60, 360, 0.1),
}

---------------------------------------------------------------- 판정
function Floor9.contains(pos: Vector3): boolean
	local d = pos - Floor9.ORIGIN
	return math.abs(d.X) <= Floor9.BOX.hx and math.abs(d.Z) <= Floor9.BOX.hz and d.Y > -120 and d.Y < 300
end

local function inField(pos: Vector3, f): boolean
	local d = pos - (Floor9.ORIGIN + f.c)
	if f.r then
		return Vector3.new(d.X, 0, d.Z).Magnitude <= f.r
	end
	return math.abs(d.X) <= f.hx and math.abs(d.Z) <= f.hz
end

function Floor9.fieldAt(pos: Vector3): string?
	if not Floor9.contains(pos) then
		return nil
	end
	for _, id in Floor9.ORDER do
		if inField(pos, Floor9.FIELDS[id]) then
			return id
		end
	end
	return "ANCIENT"
end

-- 히든 필드: "H_EARTH"… 이터널 홀 네 지대, "PRIME" 원시 정령의 땅, 밖이면 nil
function Floor9.hiddenAt(pos: Vector3): string?
	local H = Floor9.HALL
	local d = pos - H.ORIGIN
	if math.abs(d.X) <= H.HALF and math.abs(d.Z) <= H.HALF and d.Y > -120 and d.Y < 300 then
		for _, id in H.ORDER do
			local z = H.ZONES[id]
			if math.abs(d.X - z.c.X) <= H.HALF / 2 + 6 and math.abs(d.Z - z.c.Z) <= H.HALF / 2 + 6 then
				return "H_" .. id
			end
		end
		return "H_EARTH"
	end
	local P = Floor9.PRIME
	local e = pos - P.ORIGIN
	if Vector3.new(e.X, 0, e.Z).Magnitude <= P.R + 20 and e.Y > -120 and e.Y < 300 then
		return "PRIME"
	end
	return nil
end

function Floor9.runName(field: string?): string
	local f = field and Floor9.FIELDS[field]
	if field == "PRIME" then
		return Floor9.NAME .. " · 원시 정령의 땅"
	elseif field and string.sub(field, 1, 2) == "H_" then
		local z = Floor9.HALL.ZONES[string.sub(field, 3)]
		return Floor9.NAME .. " · 이터널 홀" .. (if z then " · " .. z.name else "")
	end
	return if f and field ~= "ANCIENT" then Floor9.NAME .. " · " .. f.name else Floor9.NAME .. " · 태고의 땅"
end

return Floor9
