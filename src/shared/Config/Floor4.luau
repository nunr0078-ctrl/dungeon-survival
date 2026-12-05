-- 4층 천공의 탑 설정 (12-03). 층은 같은 서버 안 구역: 다른 층과 멀리 떨어진 하늘 높이에, 탑 한 채가 한 무리(인스턴스)
--
-- 원작 근거 (나무위키 설정/미궁·몬스터)
--   · 독립적인 층. 한 번 입장하고 약 5분이 지나면 포탈 색이 변하며 어느 탐험가도 들어올 수 없는 공간이 된다
--   · 입장하면 40평 남짓한 석실, 벽면마다 굳게 닫힌 문. 들어서자마자 첫 시련으로 몬스터가 쏟아진다
--     — 3층 몬스터들이 서식지와 무관하게 무리 지어 덤빈다(비요른이 「수련의 탑」이라 부르는 이유)
--   · 시련을 마치면 문이 열린다. 문마다 문양(용기·지혜·운명·인내), 세 계단 중 하나를 골라 위 단계로. 시련을 넘을수록 어려워진다
--     용기: 무작위 몬스터. 다 잡고도 4시간을 기다려야 다음 단계
--     지혜: 지름길, 한 번에 5단계. 길이 복잡하고 함정·간간이 몬스터, 4시간 대기 없음
--     인내: 모두 기피하는 시련. 덥고, 춥고, 슬프고, 좋지 않은 기억이 떠오른다(환각계는 과거에 상처 준 인물이 나와 멘탈을 공격).
--           마치면 중심부 상자에서 인내만의 보상(운이 좋으면 넘버스·6등급 이하 랜덤 정수)
--     운명: 출현율 5% 미만. 대부분은 다른 시련이지만 1층으로 되돌아가기·5등급 출현·밀실 갇힘 같은 함정.
--           세 문이 모두 운명이면 특수 단계 → 히든 필드 3종으로 들어갈 수 있다
--   · 최대 6등급까지 나오는 게 상식, 5등급은 극악 확률(이한수는 저층에서 5등급 트롤을 만남)
--   · 100단계부터 5층 포탈을 찾을 수 있다. 5층 포탈이 있는 단계엔 무조건 5등급이 나오고 중심부에 포탈 비석
--   · 클리어한 단계엔 몬스터가 다시 생기지 않는다
--
-- 원작 없음·축소 → 설계(12-03 확정): 10단계(지혜 +3), 4시간 대기 없음, 인내 30초 버티기 + 상자(마석, 낮은 확률 6등급 이하 정수 —
--   넘버스는 5단계 장비 때), 6등급 희귀 = 청갑 거신병(원작: 3·4층 탐험가가 5인으로 잡는 중간 보스), 5등급 = 트롤,
--   특수 단계 단계마다 0.5%, 석실 크기(원작 40평 → 싸울 자리 때문에 넓힘), 운명 결과 비율, 미로 크기·함정
local Floor4 = {}

Floor4.NAME = "천공의 탑"
Floor4.ORIGIN = Vector3.new(-2600, 600, 6000) -- 0번 탑 자리(1층 석실 바닥 중심). 탑은 +X로 나란히
Floor4.SLOT_GAP = 560 -- 탑 사이 간격
Floor4.SLOTS = 10 -- 동시에 열려 있을 수 있는 탑 수
Floor4.STAGE_GAP = 60 -- 단계마다 석실이 이만큼 위에 생긴다(오를수록 높이)
Floor4.STAGES = 10 -- 10단계에 5층 포탈(원작 100단계 축소)
Floor4.JOIN_WINDOW = 300 -- 원작: 약 5분 뒤 포탈 색이 변하며 아무도 못 들어온다

Floor4.ROOM = 64 -- 석실 한 변(스터드)
Floor4.WALL_H = 26
Floor4.DOOR_W = 12
Floor4.DOOR_H = 16

-- 문(계단) 종류. 문양은 석판에 새긴 도형, 색은 은은한 빛
Floor4.DOORS = {
	COURAGE = { name = "용기의 계단", color = Color3.fromRGB(214, 112, 76) },
	WISDOM = { name = "지혜의 계단", color = Color3.fromRGB(106, 150, 226) },
	ENDURANCE = { name = "인내의 계단", color = Color3.fromRGB(196, 170, 96) },
	FATE = { name = "운명의 계단", color = Color3.fromRGB(170, 110, 220) },
}
Floor4.FATE_CHANCE = 0.04 -- 문 하나가 운명일 확률(원작: 5% 미만)
Floor4.SPECIAL_CHANCE = 0.005 -- 세 문 모두 운명 = 특수 단계(12-03 확정: 단계마다 0.5%)
Floor4.WISDOM_JUMP = 3 -- 지혜의 계단: 한 번에 3단계(원작 5단계/100단계 축소)
-- 운명을 고르면(설계 비율): 다른 시련 70% / 1단계로 되돌아감 10% / 5등급 출현 10% / 밀실 30초 10%
Floor4.FATE = { trial = 0.7, reset = 0.1, rare5 = 0.1, locked = 0.1 }
Floor4.LOCK_TIME = 30

-- 용기: 3층 몬스터가 섞여 쏟아진다. 단계가 오를수록 많아지고 정예가 잦아진다
Floor4.COURAGE = {
	base = 4, perStage = 1, max = 14, -- 마리 수 = base + 단계 × perStage
	eliteBonus = 0.03, -- 단계마다 정예 확률 +
	rare6 = 0.03, rare6PerStage = 0.012, -- 6등급(청갑 거신병)이 섞일 확률
	rare5 = 0.005, -- 5등급(트롤)이 섞일 확률(원작: 극악)
	pause = 2.5, -- 시련 끝 → 문이 열리기까지
}
-- 3층 몬스터 가중치(서식지와 무관하게 섞인다). 카니바로는 숲에서만 사냥감을 쫓는 놈이라 드물게
Floor4.POOL = {
	Lizardman = 10, LizardScout = 6, Frogman = 10, FrogShaman = 5, Wormstone = 8, IronFalcon = 6, SteelGuard = 7,
	OrcWarrior = 10, OrcArcher = 7, OrcShaman = 5, Dryad = 2,
	Iantro = 4, OrcGreatWarrior = 3, HalfTroll = 3, Carnivaro = 1,
}
Floor4.RARE6 = "BlueGiant" -- 청갑 거신병
Floor4.RARE5 = "Troll"

-- 인내: 30초 버티기. 더위·추위·슬픔(환각) 중 하나. 끝나면 중심부에 상자
Floor4.ENDURANCE = {
	time = 30,
	heat = { dps = 0.012, ventEvery = 2.2, ventRadius = 7, ventMult = 0.12 }, -- 체력 비율
	cold = { dps = 0.008, slow = 0.7, spikeEvery = 1.6, spikeRadius = 5, spikeMult = 0.1 },
	grief = { count = 3, every = 5, max = 7 }, -- 기억의 그림자가 다가온다
	chest = { manastone = { 1, 3 }, perStage = 0.5, stoneGrade = 7, essenceChance = 0.1, essenceMinGrade = 6 }, -- 6등급 이하 = 등급 숫자 6 이상
}

-- 지혜: 복잡한 통로 미로, 함정(바닥 가시), 간간이 몬스터
Floor4.WISDOM = { cols = 7, rows = 7, cell = 18, wallH = 16, spikes = 9, spikeMult = 0.14, packs = 2, packSize = { 2, 3 } }

-- 히든 필드 3종(특수 단계의 세 문): 라르카즈의 미로(원작) · 망각의 투기장(설계) · 뒤집힌 정원(설계)
Floor4.HIDDEN = { "LARKAZ", "ARENA", "GARDEN" }
Floor4.HIDDEN_NAME = { LARKAZ = "라르카즈의 미로", ARENA = "망각의 투기장", GARDEN = "뒤집힌 정원" }

-- 조명(석실: 횃불만, 차갑고 어두운 돌빛)
local function light(amb: Color3, out: Color3, bright: number, fog: Color3, fs: number, fe: number, exp: number)
	return {
		Ambient = amb, OutdoorAmbient = out, Brightness = bright, ClockTime = 0, FogColor = fog,
		FogStart = fs, FogEnd = fe, EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0, ExposureCompensation = exp,
	}
end
Floor4.LIGHTING = {
	DEFAULT = light(Color3.fromRGB(112, 114, 130), Color3.fromRGB(118, 120, 136), 0, Color3.fromRGB(12, 12, 16), 60, 220, 0.4),
	HEAT = light(Color3.fromRGB(120, 72, 52), Color3.fromRGB(128, 78, 56), 0, Color3.fromRGB(40, 16, 8), 30, 160, 0.3),
	COLD = light(Color3.fromRGB(84, 100, 128), Color3.fromRGB(90, 108, 136), 0, Color3.fromRGB(150, 170, 200), 20, 140, 0.3),
	GRIEF = light(Color3.fromRGB(58, 54, 66), Color3.fromRGB(62, 58, 70), 0, Color3.fromRGB(6, 6, 8), 14, 90, 0.15),
	WISDOM = light(Color3.fromRGB(98, 96, 106), Color3.fromRGB(104, 102, 112), 0, Color3.fromRGB(8, 8, 10), 30, 120, 0.3),
	LOCKED = light(Color3.fromRGB(50, 50, 56), Color3.fromRGB(54, 54, 60), 0, Color3.fromRGB(4, 4, 6), 10, 60, 0.1),
	LARKAZ = light(Color3.fromRGB(100, 86, 78), Color3.fromRGB(106, 92, 82), 0, Color3.fromRGB(10, 6, 4), 26, 110, 0.3), -- 횃불 통로
	ARENA = light(Color3.fromRGB(100, 96, 108), Color3.fromRGB(108, 104, 116), 0, Color3.fromRGB(20, 18, 24), 80, 300, 0.25),
	GARDEN = light(Color3.fromRGB(110, 104, 130), Color3.fromRGB(130, 122, 150), 0, Color3.fromRGB(150, 160, 200), 120, 520, 0.25), -- 발밑이 하늘
}

function Floor4.slotOrigin(slot: number): Vector3
	return Floor4.ORIGIN + Vector3.new(slot * Floor4.SLOT_GAP, 0, 0)
end

function Floor4.stageY(stage: number): number
	return Floor4.ORIGIN.Y + (stage - 1) * Floor4.STAGE_GAP
end

-- 탑 구역 안인가(클라이언트 조명·나침반용)
function Floor4.contains(pos: Vector3): boolean
	local o = Floor4.ORIGIN
	return pos.X > o.X - 320 and pos.X < o.X + Floor4.SLOTS * Floor4.SLOT_GAP
		and math.abs(pos.Z - o.Z) < 620 and pos.Y > o.Y - 140 and pos.Y < o.Y + Floor4.STAGES * Floor4.STAGE_GAP + 200
end

function Floor4.slotAt(pos: Vector3): number
	return math.floor((pos.X - Floor4.ORIGIN.X + Floor4.SLOT_GAP / 2) / Floor4.SLOT_GAP)
end

-- 4층 숨은 상자(라르카즈·투사·정원 등)에서 나오는 마석 등급(12-05 마석 등급제)
Floor4.HIDDEN_STONE_GRADE = 6

return Floor4
