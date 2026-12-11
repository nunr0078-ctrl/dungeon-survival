-- 애니메이션 에셋 표 (12-11) — 만드는 법: tools/anim/*.py → assets/anim/*.rbxmx → Open Cloud(Animation) → 여기 id
--   up    상체 동작(걷거나 달리면서도 그대로)
--   legs  하체 동작(서서 칠 때 같이 튼다. legsAlways = 움직이는 중에도 — 뛰어오르는 마무리 일격)
--   hit   타격 표시(Hit 마커) 시점(초, 원래 속도) — 마커를 못 받았을 때 대신 쓰는 값
--   fx    그 순간 나오는 베기 모양: r2l(오른쪽→왼쪽) · l2r(왼쪽→오른쪽) · chop(내려찍기)
--   trailAt 무기 잔상을 켜는 시점 · trail 켜 두는 시간(초) · stop 맞혔을 때 타격 정지(초) · shake 맞혔을 때 화면 흔들림
local Anims = {}

Anims.BASE_INTERVAL = 0.55 -- 이 간격(초)으로 칠 때가 원래 속도. 공격 속도가 빠르면 그만큼 빨리 튼다

Anims.basic = {
	Warrior = {
		{ up = "rbxassetid://71059024939254", legs = "rbxassetid://128575122016090", hit = 0.12, fx = "r2l", trailAt = 0.04, trail = 0.2, stop = 0.045, shake = 0.06 },
		{ up = "rbxassetid://126212658197581", legs = "rbxassetid://96549802326042", hit = 0.12, fx = "l2r", trailAt = 0.04, trail = 0.2, stop = 0.045, shake = 0.06 },
		{ up = "rbxassetid://101136326748528", legs = "rbxassetid://119861364934138", hit = 0.20, fx = "chop", trailAt = 0.13, trail = 0.17, stop = 0.09, shake = 0.2, legsAlways = true, slam = true },
	},
}

-- 공통 동작(12-11 3단계) — 온몸 한 벌. 재생: client/Locomotion · 만드는 곳: tools/anim/common.py
--   runRef·walkRef = 그 동작이 원래 속도일 때의 이동 속도(칸/초). walkMax 아래는 걷기만, runMin 위는 달리기만, 사이는 섞음
Anims.common = {
	runT = 0.6, walkT = 0.9, runRef = 14, walkRef = 6, walkMax = 7, runMin = 11,
	idle = "rbxassetid://80504395277633",
	run_f = "rbxassetid://113889773056085", run_b = "rbxassetid://139897809886117", run_l = "rbxassetid://136624938147281", run_r = "rbxassetid://103079684525961",
	walk_f = "rbxassetid://98288112934015", walk_b = "rbxassetid://71149654634689", walk_l = "rbxassetid://113528421511920", walk_r = "rbxassetid://107564862669786",
	jump = "rbxassetid://94709976636763", fall = "rbxassetid://110025252401155", land = "rbxassetid://79910657036041",
	roll_f = "rbxassetid://118747082779850", roll_b = "rbxassetid://114928627579696", roll_l = "rbxassetid://72782842611453", roll_r = "rbxassetid://134716673824965",
	flinch = "rbxassetid://133651214173133", potion = "rbxassetid://78752096224611",
	down = "rbxassetid://120070336356353", downed = "rbxassetid://77931212461884", sit = "rbxassetid://81331068569393",
}

-- 직업 스킬 동작(12-11 4단계). at = 이펙트·타격이 나오는 시점(초) · 만드는 곳: tools/anim/<직업>_skills.py · 이펙트: client/SkillFx
Anims.skill = {
	W_Charge = { id = "rbxassetid://112680012468304", at = 0.26 },
	W_Taunt = { id = "rbxassetid://119917565462365", at = 0.2 },
	W_Bash = { id = "rbxassetid://129164191204950", at = 0.12 },
	W_Whirl = { id = "rbxassetid://88943115145405", at = 0 },
	W_Chain = { id = "rbxassetid://112107813722029", at = 0.18 },
	W_Block = { id = "rbxassetid://76741550323379", at = 0.08 },
	W_Quake = { id = "rbxassetid://132331380520248", at = 0.26 },
	W_Rally = { id = "rbxassetid://136915298206516", at = 0.15 },
	W_Unyield = { id = "rbxassetid://105354836676915", at = 0.2 },
}
local SKILL_PREFIX = { Warrior = "W_", Mage = "M_", Archer = "A_", Rogue = "R_" }

function Anims.ids(job: string): { string }
	local out = {}
	local pre = SKILL_PREFIX[job]
	for key, a in Anims.skill do
		if pre and string.sub(key, 1, 2) == pre then
			table.insert(out, a.id)
		end
	end
	for _, a in Anims.basic[job] or {} do
		table.insert(out, a.up)
		if a.legs then
			table.insert(out, a.legs)
		end
	end
	return out
end

return Anims
