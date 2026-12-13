-- 애니메이션 에셋 표 (12-11) — 만드는 법: tools/anim/*.py → assets/anim/*.rbxmx → Open Cloud(Animation) → 여기 id
--   up    상체 동작(걷거나 달리면서도 그대로)
--   legs  하체 동작(서서 칠 때 같이 튼다. legsAlways = 움직이는 중에도 — 뛰어오르는 마무리 일격)
--   hit   타격 표시(Hit 마커) 시점(초, 원래 속도) — 마커를 못 받았을 때 대신 쓰는 값
--   fx    그 순간 나오는 베기 모양: r2l(오른쪽→왼쪽) · l2r(왼쪽→오른쪽) · chop(내려찍기)
--   trailAt 무기 잔상을 켜는 시점 · trail 켜 두는 시간(초) · stop 맞혔을 때 타격 정지(초) · shake 맞혔을 때 화면 흔들림
local Anims = {}

Anims.RATE_MAX = { Rogue = 1.15, Archer = 1.15 } -- 12-13 밤: 도적 평타는 0.32초 간격에 맞춰 짠 「제 속도」 동작이라 더 빨리 틀지 않는다(예전엔 1.7배 이상 빨라져 동작이 쪼그라들었다)
Anims.BASE_INTERVAL = 0.55 -- 이 간격(초)으로 칠 때가 원래 속도. 공격 속도가 빠르면 그만큼 빨리 튼다

-- 12-12 밤 v3: 머리·방패 팔 오버랩(늦게 따라옴) + 1·2타 준비 동작 더 깊게(tools/anim/warrior.py LAG). 예전 id: 71059024939254 · 126212658197581 · 101136326748528 (+legs)
Anims.basic = {
	Warrior = {
		{ up = "rbxassetid://130427675573262", legs = "rbxassetid://75961701592228", hit = 0.12, fx = "r2l", trailAt = 0.04, trail = 0.2, stop = 0.045, shake = 0.06 },
		{ up = "rbxassetid://139457603182416", legs = "rbxassetid://84877811842809", hit = 0.12, fx = "l2r", trailAt = 0.04, trail = 0.2, stop = 0.045, shake = 0.06 },
		{ up = "rbxassetid://98442566758752", legs = "rbxassetid://115876653333622", hit = 0.20, fx = "chop", trailAt = 0.13, trail = 0.17, stop = 0.09, shake = 0.2, legsAlways = true, slam = true },
	},
	-- 12-14 궁수 v2 = 믹사모 모션 캡처(Pro Longbow Pack, tools/anim/archer_mixamo.py): 손을 시위에 걸고 당겨 → 놓음(hit) → 손이 뒤로 튐 → 활을 든 채 다음 화살
	--   3타는 끝까지 당겨 잠깐 겨눴다 놓음. hit = 시위를 놓는 순간(서버가 그때 화살을 쏨)
	--   v1(손으로 짠 것, tools/anim/archer.py) id: 108633583848281·105117325713185 / 135063247861079·134552549594655 / 131835044092733·110490241780075
	Archer = {
		{ up = "rbxassetid://88466713551382", legs = "rbxassetid://82383989282220", hit = 0.233, fx = "shot", stop = 0, shake = 0 },
		{ up = "rbxassetid://105210477265092", legs = "rbxassetid://87207078995129", hit = 0.217, fx = "shot", stop = 0, shake = 0 },
		{ up = "rbxassetid://116351502684249", legs = "rbxassetid://128941252730158", hit = 0.40, fx = "shot_big", stop = 0, shake = 0 },
	},
	-- 12-12 밤 도적 v4(tools/anim/rogue.py): 오른손 무기 하나(사용자: 양손이면 장비 제한) — 베기 → 손등 베기 → 찌르기 → 뛰어들어 내리긋기
	--   이펙트는 가는 칼금(Vfx.cut, §11.9). 예전 쌍단검판 id: 138046199431883 · 113279515498048 · 136960398990569 · 92513310349363
	Rogue = {
		{ up = "rbxassetid://128862983588876", legs = "rbxassetid://98789469132168", hit = 0.058, fx = "cut_r2l", trailAt = 0.03, trail = 0.09, lunge = 1.3, stop = 0.035, shake = 0.04 },
		{ up = "rbxassetid://83833097525935", legs = "rbxassetid://113323616661362", hit = 0.058, fx = "cut_l2r", trailAt = 0.03, trail = 0.09, lunge = 1.3, stop = 0.035, shake = 0.04 },
		{ up = "rbxassetid://109478948415072", legs = "rbxassetid://117646235624681", hit = 0.058, fx = "stab", trailAt = 0.035, trail = 0.07, lunge = 2, stop = 0.045, shake = 0.05 },
		{ up = "rbxassetid://71090434418309", legs = "rbxassetid://116868107817422", hit = 0.091, fx = "cut_fin", trailAt = 0.05, trail = 0.1, lunge = 2.6, stop = 0.08, shake = 0.14, legsAlways = true },
	},
}

-- 공통 동작 — 온몸 한 벌. 재생: client/Locomotion
-- 12-11 밤: 대기·걷기·달리기(4방향)·회피(4방향)·맞음은 믹사모 모션 캡처(검과 방패 팩)를 블렌더로 뽑아 R15 로 옮김(tools/anim/mixamo.py)
--   점프·낙하·착지·물약·쓰러짐·앉기는 예전 것(tools/anim/common.py)
--   12-11 밤 3차: 앞 달리기는 다시 칼방패 달리기(사용자 「걷는 모션은 아까가 나았다」)에 보폭만 키운 판(m_run_big, 원본 114860084453251),
--     재생 빠르기 최대 1.45배로 되돌림
--     (2배로 돌리니 다리가 허둥대 로봇 같았다 — 업계 기준은 ±15~20%, 넘으면 차라리 발이 조금 미끄러지는 게 낫다)
--   12-11 밤 2차: (앞 달리기 = 스프린트였음), roll_f = 앞구르기(Quick Roll), roll_b = 뒤로 물러나기(방향키 없이 회피). roll_l/r 는 안 씀
-- runRef/walkRef: 이 속도(칸/초)일 때 원래 빠르기로 재생. 더 빠르면 빨리 돌리되 rateMin~rateMax 안에서
--   runRef·walkRef = 그 동작이 원래 속도일 때의 이동 속도(칸/초). walkMax 아래는 걷기만, runMin 위는 달리기만, 사이는 섞음
Anims.common = {
	runRef = 10, walkRef = 2.5, walkMax = 7, runMin = 11, rateMin = 0.8, rateMax = 1.75, -- 12-12 밤: 1.45 → 1.75(이동 속도 15에서도 발이 땅에 붙게)
	-- 동작마다 원래 이동 속도(칸/초, tools/anim/mixamo.py 가 출력) — 지금 속도 ÷ 이 값 = 재생 빠르기
	ref = { run_f = 9.2, run_b = 7.5, run_l = 6.0, run_r = 5.8, walk_f = 2.6, walk_b = 1.9, walk_l = 1.9, walk_r = 2.1, sprint_f = 10.6 },
	idle = "rbxassetid://85459616529523",
	run_f = "rbxassetid://132264681443245", run_b = "rbxassetid://88856115141783", run_l = "rbxassetid://138195088694074", run_r = "rbxassetid://133580382285775",
	walk_f = "rbxassetid://140100269290809", walk_b = "rbxassetid://137818072163522", walk_l = "rbxassetid://119959763742809", walk_r = "rbxassetid://119620824051353",
	jump = "rbxassetid://94709976636763", fall = "rbxassetid://110025252401155", land = "rbxassetid://79910657036041",
	roll_f = "rbxassetid://95624618907885", roll_b = "rbxassetid://110804180115906", roll_l = "rbxassetid://95962732061769", roll_r = "rbxassetid://124632423152741",
	flinch = "rbxassetid://85019252064615", potion = "rbxassetid://78752096224611",
	sprint_f = "rbxassetid://84568703701011", -- 12-14 Ctrl 전력 질주(믹사모 Sprint, 보폭 큼) — Locomotion 이 앞으로 달릴 때 섞음
	down = "rbxassetid://120070336356353", downed = "rbxassetid://77931212461884", sit = "rbxassetid://81331068569393",
}

-- 12-14 직업별 이동 동작(있으면 공통 동작 대신 — client/Locomotion). 궁수 = 믹사모 Pro Longbow Pack(활 든 대기·걷기·달리기, 몸을 옆으로 세운 궁수 자세)
--   ref = 원래 이동 속도(칸/초, archer_mixamo.py 출력)
Anims.jobLoco = {
	-- 12-14 v3(사용자 「어정쩡하게 숙인 자세」「걷기·뛰기 차이」): 윗몸을 세우고 골반을 올려 다리를 폄(archer_mixamo.py straighten)
	--   달리기 = 꼿꼿한 달리기 · sprint_f = Ctrl 전력 질주(몸을 숙이고 보폭 크게). v2 id: idle 98798990691288 …
	Archer = {
		idle = "rbxassetid://137806001973669",
		walk_f = "rbxassetid://100000693209698", walk_b = "rbxassetid://132748924005753", walk_l = "rbxassetid://88488311109364", walk_r = "rbxassetid://108896549885837",
		run_f = "rbxassetid://95862634807870", run_b = "rbxassetid://105643838891000", run_l = "rbxassetid://91691271270278", run_r = "rbxassetid://98421144627625",
		sprint_f = "rbxassetid://136678587969799",
		ref = { walk_f = 2.0, walk_b = 1.6, walk_l = 2.6, walk_r = 2.7, run_f = 7.6, run_b = 5.0, run_l = 5.5, run_r = 5.6, sprint_f = 9.0 },
	},
}

-- 직업 스킬 동작(12-11 4단계). at = 이펙트·타격이 나오는 시점(초) · 만드는 곳: tools/anim/<직업>_skills.py · 이펙트: client/SkillFx
Anims.skill = {
	W_Charge = { id = "rbxassetid://112680012468304", at = 0.26 },
	W_Taunt = { id = "rbxassetid://119917565462365", at = 0.2, wind = 0.6 },
	W_Bash = { id = "rbxassetid://129164191204950", at = 0.12, wind = 0.5 },
	W_Whirl = { id = "rbxassetid://88943115145405", at = 0 },
	W_Chain = { id = "rbxassetid://112107813722029", at = 0.18, wind = 0.65 },
	W_Block = { id = "rbxassetid://76741550323379", at = 0.08 },
	W_Quake = { id = "rbxassetid://132331380520248", at = 0.26, wind = 0.6 },
	W_Rally = { id = "rbxassetid://136915298206516", at = 0.15, wind = 0.6 },
	W_Unyield = { id = "rbxassetid://105354836676915", at = 0.2, wind = 0.6 },
	-- 도적(12-12 밤, tools/anim/rogue_skills.py) — 전사보다 짧게. 그림자 습격은 at 의 2/3 에 등 뒤로 옮김(Skills.luau)
	R_Shadow = { id = "rbxassetid://135054992446339", at = 0.18, wind = 0.75 },
	R_Poison = { id = "rbxassetid://96531423035211", at = 0.25 }, -- v4 한 손: 왼손으로 날 훑기
	R_Shuriken = { id = "rbxassetid://95541577725120", at = 0.14, wind = 0.8 },
	R_Smoke = { id = "rbxassetid://134445151598256", at = 0.16, wind = 0.8 },
	R_Stealth = { id = "rbxassetid://101567231776368", at = 0.18 },
	R_Hamstring = { id = "rbxassetid://115516865101264", at = 0.12, wind = 0.7 },
	R_Blades = { id = "rbxassetid://133571933444289", at = 0 }, -- v4 회전 없이 제자리 난도질(1.05초)
	R_Clone = { id = "rbxassetid://117432885365811", at = 0.1 }, -- v4 왼손 수인
	R_Vital = { id = "rbxassetid://90273755067313", at = 0.24, wind = 0.6 },
}
local SKILL_PREFIX = { Warrior = "W_", Mage = "M_", Archer = "A_", Rogue = "R_" }

-- 12-12 사용자 「움직이다가 딱 나가고 이펙트가 나가야지, 이펙트가 먼저 나가면 안 돼」:
--   스킬 동작의 타격 순간(at)이 0.12~0.26초라 너무 빨라, 몸이 휘두르는 게 보이기도 전에 이펙트가 터졌다
--   → wind = 타격 전까지 재생 빠르기(느리게 = 준비 동작이 보임). 타격 뒤엔 AFTER 배로 빠르게 마무리
--   impact(id) = 실제 타격까지 걸리는 초. 클라이언트 이펙트(SkillFx)·서버 피해(Skills)·이동 멈춤이 모두 이 값을 쓴다
Anims.AFTER = 1.15
function Anims.impact(id: string): number
	local a = Anims.skill[id]
	if not a then
		return 0
	end
	return a.at / (a.wind or 1)
end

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
