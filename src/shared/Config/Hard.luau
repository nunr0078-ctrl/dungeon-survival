-- 하드 던전 (9단계, 12-11 사용자 확정)
--
-- 원작 근거 (나무위키 설정/몬스터·미궁)
--   · 몬스터 분류: 변이종(같은 종족·다른 직업) · 상위종(그 층 평균보다 등급이 하나라도 높음) · 희귀종 ·
--     상위 변이종(개체 고유의 기억·개별 이름을 지닌 네임드. 더 높은 지능, 정수의 힘, 다른 개체의 이능도 씀,
--     처치하면 추가 경험치, 넘버스 아이템 드롭 가능) · 변종(지하에만 나오는 키메라)
--   · 원작에 「하드 던전」이나 「심연 변이종」은 없다 → 위 분류로 설계
-- 사용자 확정(12-11)
--   · 입장: Lv 50 + 일반 던전 10층 클리어 10회(도전의식). 광장의 같은 포탈에서 「하드 입장」을 고른다
--   · 하드 전용 서버: 고르면 하드만 도는 따로 된 서버로 옮겨 간다 → 그 서버는 10층 전부 하드(+ PvP, 7단계에서)
--   · 몬스터: 같은 10층에 모두 한 단계 센 상위종 + 네임드(상위 변이종). 네임드는 층마다 최대 1마리, 아예 없을 때도 있게(드물어야 무게감)
--   · 분위기: 일반 던전 그대로에 붉고 어두운 빛만 더한다
--   · 정수: 나오는 정수는 그대로, 드롭률만 오른다(등급이 오르는 게 아니다)
--   · 몬스터 세기는 나중에 파워 그래프를 보고 맞춘다 → 아래 MONSTER 는 임시값
local Progression = require(script.Parent.Progression)

local Hard = {}

Hard.REQ_LEVEL = Progression.HARD_LEVEL -- 50
Hard.REQ_CLEARS = Progression.HARD_CLEARS -- 일반 10층 클리어 10회
Hard.MAX_PLAYERS = 12 -- 하드 서버 하나에 모이는 최대 인원(서버 찾기용)

-- 몬스터 배율(임시 — 파워 그래프 보고 다시 맞춘다)
Hard.MONSTER = { hp = 2.5, atk = 1.8 }
-- 보상 배율(임시): exp = 경험치, loot = 정수·마석·소재·장비 드롭률(정수 종류·등급은 그대로)
Hard.REWARD = { exp = 2, loot = 1.5 }

-- 네임드(상위 변이종): 층마다 최대 1마리. ROLL_EVERY 초마다 CHANCE 로 그 층에 살아 있는 해당 몬스터 하나가 네임드로 깨어난다
--   잡히면 RESPAWN 초 동안은 다시 굴리지 않는다
Hard.NAMED = {
	CHANCE = 0.3,
	ROLL_EVERY = 10 * 60,
	FIRST_ROLL = 3 * 60, -- 서버가 하드가 되고 나서 첫 굴림까지
	RESPAWN = 25 * 60,
	hp = 4, atk = 1.4, scale = 1.25, exp = 5, -- 하드 배율 위에 더 곱한다(임시)
	essence = 0.08, -- 정수 드롭률(정예 3%보다 높게, 정수는 그 몬스터 정수 그대로)
	numbers = 0.15, -- 넘버스 드롭(원작: 상위 변이종 「넘버스 아이템 드롭 가능」)
	color = Color3.fromRGB(200, 40, 36),
}

-- 빌린 이능 세기 ≈ 공격력 × 0.25~0.3 /초(임시)
-- 층별 네임드 하나(원작에 개별 이름이 없는 층은 원작 분위기로 지은 이름). borrow = 다른 몬스터에게서 빌린 이능(원작: 다른 개체의 이능도 쓴다)
--   floor 8(여명의 땅)은 몬스터가 없는 안전지대라 없음
Hard.NAMED_LIST = {
	[1] = { base = "BladeWolf", name = "잿빛 송곳니 바르크", borrow = { bleed = { dps = 3, dur = 4 } }, note = "출혈" },
	[2] = { base = "Hobgoblin", name = "피도끼 그룰", borrow = { poison = { dps = 8, dur = 4 } }, note = "독" },
	[3] = { base = "OrcGreatWarrior", name = "부족 학살자 카르곤", borrow = { slow = { mult = 0.6, dur = 2 } }, note = "움츠러듦" },
	[4] = { base = "Troll", name = "돌가죽 우르곤", borrow = { bleed = { dps = 24, dur = 4 } }, note = "출혈" },
	[5] = { base = "HellFlame", name = "잿불 군주 이그나르", borrow = { poison = { dps = 22, dur = 4 } }, note = "화상" },
	[6] = { base = "Siren", name = "심해의 노래 멜리스", borrow = { slow = { mult = 0.55, dur = 2.5 } }, note = "홀림" },
	[7] = { base = "GigaWolf", name = "검은 송곳니 바우르", borrow = { bleed = { dps = 12, dur = 4 } }, note = "출혈" },
	[9] = { base = "Ogre", name = "별무덤의 폭군 가르논", borrow = { slow = { mult = 0.6, dur = 2 } }, note = "움츠러듦" },
	[10] = { base = "Kryptid", name = "타락을 부르는 자 네헤라", borrow = { poison = { dps = 160, dur = 4 } }, note = "타락" },
}

-- 붉은 분위기(내 화면, 하드 서버에서 던전 안에 있을 때만)
Hard.TINT = { tint = Color3.fromRGB(255, 196, 186), brightness = -0.06, contrast = 0.12, saturation = -0.08 }

function Hard.eligible(d): (boolean, number, number)
	local lv = d and d.level or 1
	local clears = d and d.hof and d.hof.clears or 0
	return lv >= Hard.REQ_LEVEL and clears >= Hard.REQ_CLEARS, lv, clears
end

return Hard
