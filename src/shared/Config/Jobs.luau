-- 직업·스킬 데이터 (기획서 「직업·스킬」 탭 v0.2: 직업마다 액티브 9 · 패시브 3)
-- 해금 레벨 없음(12-02): 정해진 레벨마다 배울 칸이 하나씩 열리고 아무 스킬이나 고른다(Progression.LEARN_LEVELS)
-- dmg: 공격력 대비 배율(1.0 = 100%), cd: 쿨타임(초), cost: 영혼력
local Jobs = {}

Jobs.order = { "Warrior", "Mage", "Archer", "Rogue" }

Jobs.list = {
	Warrior = {
		name = "전사",
		role = "탱커·근접",
		desc = "앞에서 버틴다",
		mainStats = { "근력", "골강도" },
		color = Color3.fromRGB(210, 80, 70),
		basic = { name = "검 3연타", hits = { 1.0, 1.0, 1.5 }, range = 7, note = "3타에 짧은 넉백" },
		skills = {
			{ id = "W_Charge", name = "돌진 베기", kind = "active", cd = 6, cost = 10, dmg = 1.8,
				desc = "앞으로 8m 돌진, 지나간 적에게 180%", awaken = "돌진 끝에서 1초 기절" },
			{ id = "W_Taunt", name = "도발의 함성", kind = "active", cd = 14, cost = 15,
				desc = "반경 10m 적 4초 도발, 받는 피해 −20%", awaken = "도발 중 받은 피해 15% 반사" },
			{ id = "W_Bash", name = "방패 강타", kind = "active", cd = 7, cost = 10, dmg = 1.4, needShield = true,
				desc = "[방패 필요] 단일 140% + 1.5초 기절", awaken = "기절한 적이 받는 피해 +20%" },
			{ id = "W_Whirl", name = "회전 베기", kind = "active", cd = 10, cost = 20, dmg = 1.2,
				desc = "2초간 회전, 반경 5m 초당 120%", awaken = "지속 3초" },
			{ id = "W_IronSkin", name = "강철 피부", kind = "passive",
				desc = "방어력 랭크당 +4%", awaken = "맞을 때 5% 확률로 피해 무효" },
			{ id = "W_Chain", name = "사슬 갈고리", kind = "active", cd = 12, cost = 15, dmg = 1.2,
				desc = "12m 사슬로 적을 끌어옴 120% (정예·보스는 내가 끌려감)", awaken = "끌려온 적 2초 둔화 50%" },
			{ id = "W_Block", name = "방패 막기", kind = "active", cd = 8, cost = 5, needShield = true,
				desc = "[방패 필요] 1.5초 동안 정면 피해 −70%, 시작 0.3초 안에 맞으면 패링(적 1.5초 기절)", awaken = "패링 성공 시 쿨 초기화" },
			{ id = "W_Quake", name = "대지 가르기", kind = "active", cd = 16, cost = 30, dmg = 3.0,
				desc = "전방 16m 부채꼴 충격파(다섯 갈래) 300% + 1초 띄우기", awaken = "충격파 2번" },
			{ id = "W_Bloodlust", name = "피의 갈증", kind = "passive",
				desc = "기본 공격 적중 시 준 피해의 랭크당 1% 체력 회복", awaken = "처치 시 체력 3% 회복" },
			{ id = "W_Rally", name = "전열 정비", kind = "active", cd = 30, cost = 30,
				desc = "반경 10m 아군 8초간 받는 피해 −15%, 경직 저항", awaken = "시전 때 아군 체력 10% 회복" },
			{ id = "W_LastStand", name = "최후의 저항", kind = "passive",
				desc = "체력 30% 이하에서 공격력 랭크당 +4%, 받는 피해 랭크당 −3%", awaken = "첫 발동 시 체력 15% 회복 (60초에 1번)" },
			{ id = "W_Unyield", name = "불굴의 의지", kind = "active", cd = 40, cost = 40,
				desc = "6초간 경직·넉백 면역, 받는 피해 −30%", awaken = "지속 중 체력이 1 아래로 안 떨어짐" },
		},
	},
	Mage = {
		name = "마법사",
		role = "광역·제어",
		desc = "멀리서 넓게",
		mainStats = { "영혼력", "속성 감응도" },
		color = Color3.fromRGB(90, 130, 230),
		basic = { name = "마력탄 3연발", hits = { 0.9, 0.9, 1.66 } --[[ 12-23 밤: 3타 뒤에 더 쉬는 만큼(1.35배) 올림 — 초당 피해는 같음(3.1 → 3.46) ]], range = 42, note = "약한 유도" },
		skills = {
			{ id = "M_Fireball", name = "화염구", kind = "active", cd = 5, cost = 15, dmg = 2.0,
				desc = "반경 4m 폭발 200% + 3초 화상", awaken = "폭발 반경 6m" },
			{ id = "M_FrostRing", name = "서리 고리", kind = "active", cd = 12, cost = 20, dmg = 1.3,
				desc = "주변 11m 냉기 폭발 130% + 3초 둔화 50%", awaken = "둔화 대신 1초 빙결" },
			{ id = "M_Blink", name = "점멸", kind = "active", cd = 10, cost = 15, awakenCharges = 2,
				desc = "바라보는 방향으로 20m 순간이동", awaken = "2회 충전" },
			{ id = "M_FireWall", name = "화염 벽", kind = "active", cd = 14, cost = 25, dmg = 0.8,
				desc = "40m 안에 12m 불벽 4초, 지나는 적 초당 80% + 화상", awaken = "벽 길이 18m" },
			{ id = "M_Affinity", name = "원소 친화", kind = "passive",
				desc = "속성 피해 랭크당 +4%", awaken = "화상·둔화 지속 +1초" },
			{ id = "M_Chain", name = "연쇄 번개", kind = "active", cd = 8, cost = 25, dmg = 1.6,
				desc = "40m 안 대상 160% 후 주변 14m 안 4명에게 튕김", awaken = "6명까지 튕기고 0.5초 감전" },
			{ id = "M_Gravity", name = "중력장", kind = "active", cd = 18, cost = 30, dmg = 1.5,
				desc = "40m 안 반경 7m, 2초간 적을 끌어모으고 둔화 40%, 끝에 150%", awaken = "끝날 때 1초 기절" },
			{ id = "M_Shield", name = "마력 보호막", kind = "active", cd = 20, cost = 35,
				desc = "6초간 최대 체력 25% 보호막", awaken = "깨질 때 주변 적 넉백" },
			{ id = "M_Overload", name = "마력 과부하", kind = "passive",
				desc = "영혼력 70% 이상일 때 스킬 피해 랭크당 +3%", awaken = "스킬 3번마다 다음 스킬 비용 0" },
			{ id = "M_Beam", name = "비전 광선", kind = "active", cd = 16, cost = 35, dmg = 1.6,
				desc = "2초간 45m 광선 초당 160%. 조준을 따라 움직인다", awaken = "지속 3초 + 광선 3줄" },
			{ id = "M_SoulCycle", name = "영혼 순환", kind = "passive",
				desc = "스킬 적중 시 영혼력 랭크당 0.5% 회복, 처치 시 2%", awaken = "영혼력이 바닥나면 3초간 비용 0 (60초에 1번)" },
			{ id = "M_Meteor", name = "운석 낙하", kind = "active", cd = 30, cost = 50, dmg = 4.5,
				desc = "45m 안에 1.2초 뒤 반경 7m 450%", awaken = "작은 운석 2개 추가(각 150%)" },
		},
	},
	Archer = {
		name = "궁수",
		role = "원거리 단일·견제",
		desc = "멀리서 하나씩",
		mainStats = { "민첩", "시야" },
		color = Color3.fromRGB(90, 180, 90),
		basic = { name = "화살 3연사", hits = { 0.9, 0.9, 1.4 }, range = 40, note = "톡톡 누르면 연사, 꾹 누르면 당겨서 최대 250% · 가득 당기면 꿰뚫음" },
		skills = {
			{ id = "A_Pierce", name = "관통 화살", kind = "active", cd = 6, cost = 15, dmg = 2.2,
				desc = "직선으로 꿰뚫는 화살 220%", awaken = "관통한 적마다 피해 +10%" },
			{ id = "A_Rain", name = "화살비", kind = "active", cd = 14, cost = 25, dmg = 0.9,
				desc = "지정 위치 반경 6m, 3초간 초당 90%", awaken = "범위 안 적 둔화 30%" },
			{ id = "A_Leap", name = "후방 도약", kind = "active", cd = 9, cost = 10, dmg = 1.5, awakenCharges = 2,
				desc = "뒤로 8m 뛰며 화살 150%, 착지 후 이동속도 +30%", awaken = "2회 충전" },
			{ id = "A_Frost", name = "빙결 화살", kind = "active", cd = 8, cost = 15, dmg = 1.4,
				desc = "단일 140% + 3초 둔화 40%", awaken = "둔화 대신 1.5초 빙결" },
			{ id = "A_HawkEye", name = "매의 눈", kind = "passive",
				desc = "사거리 랭크당 +4%, 치명타 확률 랭크당 +2%", awaken = "치명타 피해 +30%" },
			{ id = "A_Trap", name = "덫 설치", kind = "active", cd = 12, cost = 15, dmg = 1.2,
				desc = "밟은 적 2초 속박 + 120%, 최대 2개", awaken = "최대 3개, 터질 때 반경 3m" },
			{ id = "A_Scatter", name = "산탄 사격", kind = "active", cd = 10, cost = 20, dmg = 0.8,
				desc = "전방 부채꼴 5발 각 80%, 5m 안 적 넉백", awaken = "7발" },
			{ id = "A_Mark", name = "표식 사격", kind = "active", cd = 18, cost = 20,
				desc = "8초 표식: 파티 전체 피해 +15%, 은신 드러냄", awaken = "표식 대상 처치 시 쿨 초기화" },
			{ id = "A_Stride", name = "사냥꾼의 발걸음", kind = "passive",
				desc = "걸으며 쏠 때 느려지지 않음, 이동속도 랭크당 +2%", awaken = "회피 직후 다음 화살 치명타 확정" },
			{ id = "A_Hawk", name = "사냥매", kind = "active", cd = 25, cost = 30, dmg = 0.5,
				desc = "매가 10초간 대상을 쫓으며 초당 50%, 은신 드러냄", awaken = "매 2마리" },
			{ id = "A_Sniper", name = "원거리 저격", kind = "passive",
				desc = "20m 넘게 떨어진 적에게 피해 랭크당 +4%", awaken = "30m 넘으면 추가 +10%" },
			{ id = "A_Storm", name = "폭풍 연사", kind = "active", cd = 28, cost = 45, dmg = 0.6,
				desc = "3초간 15발 난사(각 60%), 걸으며 사격", awaken = "20발" },
		},
	},
	Rogue = {
		name = "도적",
		role = "근접 폭딜·기동·탐색",
		desc = "뒤에서 한 방",
		mainStats = { "민첩", "행운", "절삭력" },
		color = Color3.fromRGB(150, 90, 200),
		basic = { name = "쌍단검 4연타", hits = { 0.6, 0.6, 0.8, 1.4 }, range = 6, note = "공격 속도 빠름" },
		skills = {
			{ id = "R_Shadow", name = "그림자 습격", kind = "active", cd = 8, cost = 15, dmg = 2.0,
				desc = "15m 안 대상 등 뒤로 순간이동 + 200%", awaken = "2초간 등 뒤 공격 치명타 확정" },
			{ id = "R_Poison", name = "독 바르기", kind = "active", cd = 18, cost = 15, dmg = 0.2,
				desc = "10초간 기본 공격에 독(초당 20%, 3중첩)", awaken = "최대 5중첩" },
			{ id = "R_Shuriken", name = "표창 투척", kind = "active", cd = 6, cost = 10, dmg = 0.9,
				desc = "3방향 표창 각 90%, 사거리 15m", awaken = "표창에 독 1중첩" },
			{ id = "R_Smoke", name = "연막탄", kind = "active", cd = 16, cost = 20,
				desc = "반경 6m 연막 4초: 아군 회피 +40%, 적은 대상을 놓침", awaken = "연막 안 아군 이동속도 +20%" },
			{ id = "R_QuickHands", name = "빠른 손", kind = "passive",
				desc = "공격 속도 랭크당 +3%, 회피 쿨 랭크당 −0.2초", awaken = "회피 직후 1초간 피해 +20%" },
			{ id = "R_Stealth", name = "은신", kind = "active", cd = 20, cost = 25,
				desc = "6초 은신(이동속도 +30%), 첫 공격 치명타 확정 + 피해 +50%", awaken = "은신 중 이동속도 +50%" },
			{ id = "R_Hamstring", name = "다리 베기", kind = "active", cd = 9, cost = 15, dmg = 1.6,
				desc = "단일 160% + 2초 이동 불가", awaken = "4초 출혈(초당 25%)" },
			{ id = "R_Blades", name = "칼날 폭풍", kind = "active", cd = 10, cost = 25, dmg = 0.7,
				desc = "0.8초간 주변 5m 6번 베기(각 70%)", awaken = "끝나면 회피 쿨 초기화" },
			{ id = "R_Opportunist", name = "기회주의자", kind = "passive",
				desc = "둔화·기절·독·속박에 걸린 적에게 피해 랭크당 +4%", awaken = "그런 적을 처치하면 회피 쿨 초기화" },
			{ id = "R_Clone", name = "그림자 분신", kind = "active", cd = 22, cost = 30, dmg = 1.5,
				desc = "분신을 남기고 4초 은신 이동(이동속도 +30%), 분신이 터지며 반경 4m 150%", awaken = "분신 2개" },
			{ id = "R_Grave", name = "도굴꾼의 감", kind = "passive",
				desc = "함정·숨은 방·상자 감지, 드롭 랭크당 +3%", awaken = "상자 보상 10% 확률로 한 단계 위" },
			{ id = "R_Vital", name = "급소 찌르기", kind = "active", cd = 25, cost = 40, dmg = 5.0,
				desc = "단일 500%, 대상 체력 30% 이하면 1.5배", awaken = "처치 시 쿨 절반 돌려받음" },
		},
	},
}

-- 공통 회피(구르기)
Jobs.DODGE = { cd = 4, iframes = 0.3, distance = 15 }

-- 비전 광선(12-23): 서버 판정과 클라이언트 그림이 같은 줄을 쓴다
--   lanes: 광선마다 { 옆으로 떨어진 자리, 높이, 꽂히는 자리의 옆 거리(45칸 기준, 가까우면 줄어듦) } — 첫 줄이 가운데
Jobs.BEAM = {
	range = 45, min = 7, dur = 2, durAwaken = 3,
	gate = 10.5, -- 머리 위 마법진 높이(뿌리 기준, 천장이 낮으면 낮아짐) — 어깨 뒤 카메라에서 광선이 위에서 아래로 길게 보이게
	lanes = { { x = 0, y = 0.9, spread = 0 }, { x = 3.6, y = -1.1, spread = 5 }, { x = -3.6, y = -1.1, spread = -5 } }, -- y = 마법진 가운데 기준 -- 12-23 사용자 「좀 가깝게 세 갈래로」
}
-- 뿌리 자리 from, 조준점 aim → 이 줄의 시작(높이 뺀 바닥 자리)·끝
function Jobs.beamLane(from: Vector3, aim: Vector3, lane): (Vector3, Vector3)
	local rel = Vector3.new(aim.X - from.X, 0, aim.Z - from.Z)
	local d = if rel.Magnitude > 0.1 then rel.Unit else Vector3.new(0, 0, -1)
	local right = Vector3.new(-d.Z, 0, d.X)
	local side = if lane.x == 0 then 0 else lane.x + (lane.spread - lane.x) * math.clamp(rel.Magnitude / Jobs.BEAM.range, 0, 1)
	return from + right * lane.x, from + rel + right * side
end

function Jobs.getSkill(jobId: string, skillId: string)
	local job = Jobs.list[jobId]
	if not job then
		return nil
	end
	for _, skill in job.skills do
		if skill.id == skillId then
			return skill
		end
	end
	return nil
end

-- 직업을 고를 때 자동으로 1랭크 배우는 처음 스킬(배울 칸 첫 번째를 쓴다)
function Jobs.starterSkill(jobId: string)
	local job = Jobs.list[jobId]
	return job and job.skills[1] or nil
end

return Jobs
