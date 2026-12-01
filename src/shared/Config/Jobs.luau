-- 직업·스킬 데이터 (기획서 「직업·스킬」 탭 초안 v0.1과 같은 값)
-- dmg: 공격력 대비 배율(1.0 = 100%), cd: 쿨타임(초), cost: 영혼력
local Jobs = {}

Jobs.order = { "Warrior", "Mage", "Archer", "Rogue" }

Jobs.list = {
	Warrior = {
		name = "전사",
		role = "탱커·근접",
		desc = "앞에서 맞아 주고 적을 묶는다. 파티의 방패.",
		mainStats = { "근력", "골강도" },
		color = Color3.fromRGB(210, 80, 70),
		basic = { name = "검 3연타", hits = { 1.0, 1.0, 1.5 }, range = 7, note = "3타에 짧은 넉백" },
		skills = {
			{ id = "W_Charge", name = "돌진 베기", kind = "active", unlock = 1, cd = 6, cost = 10, dmg = 1.8,
				desc = "앞으로 8m 돌진, 지나간 적에게 180%", awaken = "돌진 끝에서 1초 기절" },
			{ id = "W_Taunt", name = "도발의 함성", kind = "active", unlock = 3, cd = 14, cost = 15,
				desc = "반경 10m 적 4초 도발, 받는 피해 -20%", awaken = "도발 중 받은 피해 15% 반사" },
			{ id = "W_Whirl", name = "회전 베기", kind = "active", unlock = 6, cd = 10, cost = 20, dmg = 1.2,
				desc = "2초간 회전, 반경 5m 초당 120%", awaken = "지속 3초" },
			{ id = "W_Block", name = "방패 막기", kind = "active", unlock = 10, cd = 8, cost = 5,
				desc = "누르는 동안 정면 피해 -70%, 0.3초 안에 맞으면 패링", awaken = "패링 성공 시 쿨 초기화" },
			{ id = "W_Quake", name = "대지 가르기", kind = "active", unlock = 15, cd = 16, cost = 30, dmg = 3.0,
				desc = "전방 12m 직선 충격파 300% + 1초 띄우기", awaken = "충격파 2번" },
			{ id = "W_Unyield", name = "불굴의 의지", kind = "active", unlock = 22, cd = 40, cost = 40,
				desc = "6초간 경직·넉백 면역, 받는 피해 -30%", awaken = "지속 중 체력이 1 아래로 안 떨어짐" },
			{ id = "W_IronSkin", name = "강철 피부", kind = "passive", unlock = 8,
				desc = "방어력 랭크당 +4%", awaken = "맞을 때 5% 확률로 피해 무효" },
			{ id = "W_LastStand", name = "최후의 저항", kind = "passive", unlock = 30,
				desc = "체력 30% 이하에서 공격력 랭크당 +4%, 받는 피해 랭크당 -3%", awaken = "첫 발동 시 체력 15% 회복 (60초에 1번)" },
		},
	},
	Mage = {
		name = "마법사",
		role = "광역·제어",
		desc = "몸은 약하지만 멀리서 넓게 터뜨리고 묶는다.",
		mainStats = { "영혼력", "속성 감응도" },
		color = Color3.fromRGB(90, 130, 230),
		basic = { name = "마력탄 3연발", hits = { 0.9, 0.9, 1.3 }, range = 30, note = "약한 유도" },
		skills = {
			{ id = "M_Fireball", name = "화염구", kind = "active", unlock = 1, cd = 5, cost = 15, dmg = 2.0,
				desc = "반경 4m 폭발 200% + 3초 화상", awaken = "폭발 반경 6m" },
			{ id = "M_FrostRing", name = "서리 고리", kind = "active", unlock = 3, cd = 12, cost = 20, dmg = 1.3,
				desc = "주변 8m 냉기 폭발 130% + 3초 둔화 50%", awaken = "둔화 대신 1초 빙결" },
			{ id = "M_Blink", name = "점멸", kind = "active", unlock = 6, cd = 10, cost = 15,
				desc = "바라보는 방향으로 12m 순간이동", awaken = "2회 충전" },
			{ id = "M_Chain", name = "연쇄 번개", kind = "active", unlock = 10, cd = 8, cost = 25, dmg = 1.6,
				desc = "대상 160% 후 주변 4명에게 튕김", awaken = "6명까지 튕기고 0.5초 감전" },
			{ id = "M_Shield", name = "마력 보호막", kind = "active", unlock = 15, cd = 20, cost = 35,
				desc = "6초간 최대 체력 25% 보호막", awaken = "깨질 때 주변 적 넉백" },
			{ id = "M_Meteor", name = "운석 낙하", kind = "active", unlock = 22, cd = 30, cost = 50, dmg = 4.5,
				desc = "1.2초 시전 후 반경 7m 450%", awaken = "작은 운석 2개 추가(각 150%)" },
			{ id = "M_Affinity", name = "원소 친화", kind = "passive", unlock = 8,
				desc = "속성 피해 랭크당 +4%", awaken = "화상·둔화 지속 +1초" },
			{ id = "M_SoulCycle", name = "영혼 순환", kind = "passive", unlock = 30,
				desc = "스킬 적중 시 영혼력 랭크당 0.5% 회복, 처치 시 2%", awaken = "영혼력이 바닥나면 3초간 비용 0 (60초에 1번)" },
		},
	},
	Archer = {
		name = "궁수",
		role = "원거리 단일·견제",
		desc = "거리를 벌리며 한 놈씩 정확히 끊고, 표식으로 파티 화력을 모은다.",
		mainStats = { "민첩", "시야" },
		color = Color3.fromRGB(90, 180, 90),
		basic = { name = "화살 3연사", hits = { 0.9, 0.9, 1.4 }, range = 40, note = "꾹 누르면 차지샷(최대 250%)" },
		skills = {
			{ id = "A_Pierce", name = "관통 화살", kind = "active", unlock = 1, cd = 6, cost = 15, dmg = 2.2,
				desc = "직선으로 꿰뚫는 화살 220%", awaken = "관통한 적마다 피해 +10%" },
			{ id = "A_Rain", name = "화살비", kind = "active", unlock = 3, cd = 14, cost = 25, dmg = 0.9,
				desc = "지정 위치 반경 6m, 3초간 초당 90%", awaken = "범위 안 적 둔화 30%" },
			{ id = "A_Leap", name = "후방 도약", kind = "active", unlock = 6, cd = 9, cost = 10, dmg = 1.5,
				desc = "뒤로 8m 뛰며 화살 150%, 착지 후 이동속도 +30%", awaken = "2회 충전" },
			{ id = "A_Trap", name = "덫 설치", kind = "active", unlock = 10, cd = 12, cost = 15, dmg = 1.2,
				desc = "밟은 적 2초 속박 + 120%, 최대 2개", awaken = "최대 3개, 터질 때 반경 3m" },
			{ id = "A_Mark", name = "표식 사격", kind = "active", unlock = 15, cd = 18, cost = 20,
				desc = "8초 표식: 파티 전체 피해 +15%, 은신 드러냄", awaken = "표식 대상 처치 시 쿨 초기화" },
			{ id = "A_Storm", name = "폭풍 연사", kind = "active", unlock = 22, cd = 28, cost = 45, dmg = 0.6,
				desc = "3초간 15발 난사(각 60%), 걸으며 사격", awaken = "20발" },
			{ id = "A_HawkEye", name = "매의 눈", kind = "passive", unlock = 8,
				desc = "사거리 랭크당 +4%, 치명타 확률 랭크당 +2%", awaken = "치명타 피해 +30%" },
			{ id = "A_Sniper", name = "원거리 저격", kind = "passive", unlock = 30,
				desc = "20m 넘게 떨어진 적에게 피해 랭크당 +4%", awaken = "30m 넘으면 추가 +10%" },
		},
	},
	Rogue = {
		name = "도적",
		role = "근접 폭딜·기동·탐색",
		desc = "등 뒤로 파고들어 한 번에 끝내고, 던전의 숨은 보물을 찾는다.",
		mainStats = { "민첩", "행운", "절삭력" },
		color = Color3.fromRGB(150, 90, 200),
		basic = { name = "쌍단검 4연타", hits = { 0.6, 0.6, 0.8, 1.4 }, range = 6, note = "공격 속도 빠름" },
		skills = {
			{ id = "R_Shadow", name = "그림자 습격", kind = "active", unlock = 1, cd = 8, cost = 15, dmg = 2.0,
				desc = "15m 안 대상 등 뒤로 순간이동 + 200%", awaken = "2초간 등 뒤 공격 치명타 확정" },
			{ id = "R_Poison", name = "독 바르기", kind = "active", unlock = 3, cd = 18, cost = 15, dmg = 0.2,
				desc = "10초간 기본 공격에 독(초당 20%, 3중첩)", awaken = "최대 5중첩" },
			{ id = "R_Smoke", name = "연막탄", kind = "active", unlock = 6, cd = 16, cost = 20,
				desc = "반경 6m 연막 4초: 아군 회피 +40%, 적은 대상을 놓침", awaken = "연막 안 아군 이동속도 +20%" },
			{ id = "R_Stealth", name = "은신", kind = "active", unlock = 10, cd = 20, cost = 25,
				desc = "6초 은신, 첫 공격 치명타 확정 + 피해 +50%", awaken = "은신 중 이동속도 감소 없음" },
			{ id = "R_Blades", name = "칼날 폭풍", kind = "active", unlock = 15, cd = 10, cost = 25, dmg = 0.7,
				desc = "0.8초간 주변 5m 6번 베기(각 70%)", awaken = "끝나면 회피 쿨 초기화" },
			{ id = "R_Vital", name = "급소 찌르기", kind = "active", unlock = 22, cd = 25, cost = 40, dmg = 5.0,
				desc = "단일 500%, 대상 체력 30% 이하면 1.5배", awaken = "처치 시 쿨 절반 돌려받음" },
			{ id = "R_QuickHands", name = "빠른 손", kind = "passive", unlock = 8,
				desc = "공격 속도 랭크당 +3%, 회피 쿨 랭크당 -0.2초", awaken = "회피 직후 1초간 피해 +20%" },
			{ id = "R_Grave", name = "도굴꾼의 감", kind = "passive", unlock = 30,
				desc = "함정·숨은 방·상자 감지, 드롭 랭크당 +3%", awaken = "상자 보상 10% 확률로 한 단계 위" },
		},
	},
}

-- 공통 회피(구르기)
Jobs.DODGE = { cd = 4, iframes = 0.3, distance = 10 }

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

-- 직업을 고를 때 자동으로 1랭크 배우는 Lv 1 스킬
function Jobs.starterSkill(jobId: string)
	local job = Jobs.list[jobId]
	return job and job.skills[1] or nil
end

return Jobs
