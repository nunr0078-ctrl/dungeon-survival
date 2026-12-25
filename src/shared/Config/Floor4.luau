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
Floor4.STAGE_GAP = 200 -- 단계마다 석실이 이만큼 위에 생긴다(오를수록 높이). 위로 뚫린 탑 속(4~6단계)이 160 까지 솟음
Floor4.STAGES = 10 -- 10단계에 5층 포탈(원작 100단계 축소)
Floor4.JOIN_WINDOW = 300 -- 원작: 약 5분 뒤 포탈 색이 변하며 아무도 못 들어온다

Floor4.ROOM = 112 -- 석실 한 변(스터드). 12-25 시안대로 넓힘(64 → 112): 원작 40평보다 크지만 여럿이 싸울 자리
Floor4.WALL_H = 48
Floor4.DOOR_W = 16
Floor4.DOOR_H = 24
-- 오를수록 바뀌는 모습(12-25 사용자 확정): 1~3 닫힌 석실 · 4~6 위로 뚫린 탑 속 · 7~9 하얀 높은 석실 · 10 꼭대기 둥근 홀
Floor4.SHAFT_H = 160
Floor4.PALE_H = 76
Floor4.TOP = { sides = 18, side = 26, r = 73.7, h = 42, eye = 27 } -- 벽 한 면 = 벽 그림 한 장 너비(26)라 이음매가 안 보임
function Floor4.look(stage: number): string
	return if stage >= 10 then "TOP" elseif stage >= 7 then "PALE" elseif stage >= 4 then "SHAFT" else "ROOM"
end
Floor4.MAZE_Z = 350 -- 지혜의 미로 가운데(탑 자리에서 +Z)
Floor4.CELL_Z = 200 -- 밀실
Floor4.HIDDEN_Z = 1100 -- 히든 필드 가운데(서로 · 탑과 안 보이게 멀리)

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
--   12-25: 시안대로 함정 셋 — 바닥 가시 · 벽에서 나오는 화살 · 흔들리는 도끼 추. 아픈 정도는 셋 다 같음(spikeMult)
Floor4.WISDOM = { cols = 7, rows = 7, cell = 28, wallH = 30, spikes = 5, arrows = 3, axes = 3, spikeMult = 0.14, packs = 2, packSize = { 2, 3 } }
-- 도끼 추: 흔들리는 각도 · 한 번 오가는 시간 · 날까지 길이 · 매단 높이. 28.5 도 = 날 끝이 양쪽 벽 홈(AxeSlot)을 지나 벽 두께(3) 안에서 멈춤. 52 도이던 때는 벽을 뚫고 옆 통로로 5 칸 나갔음(12-25 사용자)
Floor4.AXE = { amp = 28.5, period = 2.4, len = 17, hinge = 25.4 }
function Floor4.axeAngle(t: number, phase: number): number -- 서버(맞았나)와 화면(모양)이 같은 식
	return math.rad(Floor4.AXE.amp) * math.sin((t / Floor4.AXE.period + phase) * math.pi * 2)
end

-- 히든 필드 3종(특수 단계의 세 문): 라르카즈의 미로(원작) · 망각의 투기장(설계) · 뒤집힌 정원(설계)
Floor4.HIDDEN = { "LARKAZ", "ARENA", "GARDEN" }
Floor4.HIDDEN_NAME = { LARKAZ = "라르카즈의 미로", ARENA = "망각의 투기장", GARDEN = "뒤집힌 정원" }

-- 조명(석실: 횃불만, 차갑고 어두운 돌빛)
local function light(amb: Color3, out: Color3, bright: number, fog: Color3, fs: number, fe: number, exp: number)
	return {
		Ambient = amb, OutdoorAmbient = out, Brightness = bright, ClockTime = 0, FogColor = fog,
		FogStart = fs, FogEnd = fe, EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0, ExposureCompensation = exp,
		ColorShift_Top = Color3.new(), ColorShift_Bottom = Color3.new(), -- 마을 저녁 햇빛의 주황이 따라오지 않게(정원 잔디가 누렇게 떴음)
	}
end
local rgb = Color3.fromRGB
Floor4.LIGHTING = { -- 12-25 밤: 스튜디오에서 시안(자리 1~19)의 색을 재어 맞춤. 밝기(끝 숫자)를 낮추고 돌빛(Floor4Kit.MAT)을 올림 — 사람만 하얗게 타던 것
	ROOM = light(rgb(114, 123, 132), rgb(114, 123, 132), 0, rgb(34, 47, 57), 40, 230, 0.12), -- 푸른 불꽃만 떠 있는 닫힌 석실
	SHAFT = light(rgb(98, 110, 120), rgb(98, 110, 120), 0, rgb(46, 62, 74), 40, 240, 0.05), -- 위로 뚫린 탑 속
	PALE = light(rgb(92, 106, 116), rgb(92, 106, 116), 0, rgb(44, 56, 65), 40, 260, -0.24), -- 하얀 높은 석실
	TOP = light(rgb(96, 110, 128), rgb(96, 110, 128), 0, rgb(18, 26, 36), 60, 300, 0.12), -- 별 뜬 꼭대기
	HEAT = light(rgb(100, 96, 100), rgb(100, 96, 100), 0, rgb(146, 78, 40), 46, 205, 0.1),
	COLD = light(rgb(114, 127, 141), rgb(114, 127, 141), 0, rgb(86, 104, 122), 24, 205, 0.1),
	GRIEF = light(rgb(76, 76, 76), rgb(76, 76, 76), 0, rgb(0, 0, 0), 30, 130, 0.25),
	WISDOM = light(rgb(80, 99, 107), rgb(80, 99, 107), 0, rgb(18, 31, 39), 26, 170, 0.28),
	LOCKED = light(rgb(92, 97, 104), rgb(92, 97, 104), 0, rgb(8, 7, 12), 24, 120, 0.2),
	LARKAZ = light(rgb(72, 62, 58), rgb(72, 62, 58), 0, rgb(8, 4, 3), 30, 170, 0.1), -- 횃불 통로
	ARENA = light(rgb(104, 98, 96), rgb(104, 98, 96), 0, rgb(8, 8, 11), 100, 320, 0.05),
	GARDEN = light(rgb(174, 172, 180), rgb(174, 172, 180), 2.2, rgb(214, 220, 232), 380, 3200, -0.02), -- 발밑이 하늘
}
Floor4.LIGHTING.DEFAULT = Floor4.LIGHTING.ROOM
-- 손불 = 밝기 · 닿는 거리 · 색(기본 0.8 은 얼굴과 팔이 하얗게 탐)
local COOL, WARM = rgb(206, 220, 236), rgb(255, 214, 170)
Floor4.HAND = {
	ROOM = { 0.1, 24, COOL }, SHAFT = { 0.1, 24, COOL }, PALE = { 0.05, 24, COOL }, TOP = { 0.1, 26, COOL }, HEAT = { 0.05, 24, WARM }, COLD = { 0.06, 24, COOL }, GRIEF = { 0.34, 20, COOL },
	WISDOM = { 0.08, 24, COOL }, LOCKED = { 0.1, 22, COOL }, LARKAZ = { 0.1, 24, WARM }, ARENA = { 0.05, 24, WARM }, GARDEN = { 0, 24, COOL },
}
-- 하늘 그림을 쓰는 곳(tools/sky_floor4.py). 밤 시각이면 그림이 새까맣게 꺼지므로 낮 시각에 햇빛만 끈다(2층과 같음)
Floor4.LIGHTING.TOP.ClockTime = 14
Floor4.LIGHTING.GARDEN.ClockTime = 15.2
local function sky(ft: number, bk: number, lf: number, rt: number, up: number, dn: number): { [string]: string }
	local id = "rbxassetid://%d"
	return { SkyboxFt = id:format(ft), SkyboxBk = id:format(bk), SkyboxLf = id:format(lf), SkyboxRt = id:format(rt), SkyboxUp = id:format(up), SkyboxDn = id:format(dn) }
end
Floor4.SKY = { -- tools/sky_floor4.py (T4 · G4)
	F4T = sky(120406697532760, 140346997362405, 88087522396624, 89104973271531, 128842693533090, 86543609144207),
	F4G = sky(80908975961837, 102137391304357, 132974786192451, 124937550880050, 84097707191722, 133947253818079), -- 구름바다: tools/sky_clouds.c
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
	return pos.X > o.X - 280 and pos.X < o.X + Floor4.SLOTS * Floor4.SLOT_GAP - 280
		and pos.Z > o.Z - 300 and pos.Z < o.Z + Floor4.HIDDEN_Z + 420 and pos.Y > o.Y - 240 and pos.Y < o.Y + Floor4.STAGES * Floor4.STAGE_GAP + 200
end

function Floor4.slotAt(pos: Vector3): number
	return math.floor((pos.X - Floor4.ORIGIN.X + Floor4.SLOT_GAP / 2) / Floor4.SLOT_GAP)
end

-- 4층 숨은 상자(라르카즈·투사·정원 등)에서 나오는 마석 등급(12-05 마석 등급제)
Floor4.HIDDEN_STONE_GRADE = 6

return Floor4
