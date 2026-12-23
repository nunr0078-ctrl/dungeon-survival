-- 애니메이션 에셋 표 (12-11) — 만드는 법: tools/anim/*.py → assets/anim/*.rbxmx → Open Cloud(Animation) → 여기 id
--   up    상체 동작(걷거나 달리면서도 그대로)
--   legs  하체 동작(서서 칠 때 같이 튼다. legsAlways = 움직이는 중에도 — 뛰어오르는 마무리 일격)
--   hit   타격 표시(Hit 마커) 시점(초, 원래 속도) — 마커를 못 받았을 때 대신 쓰는 값
--   fx    그 순간 나오는 베기 모양: r2l(오른쪽→왼쪽) · l2r(왼쪽→오른쪽) · chop(내려찍기)
--   trailAt 무기 잔상을 켜는 시점 · trail 켜 두는 시간(초) · stop 맞혔을 때 타격 정지(초) · shake 맞혔을 때 화면 흔들림
local Anims = {}

Anims.RATE_MAX = { Rogue = 1.15, Archer = 1.15, Mage = 1.15 } -- 12-13 밤: 도적 평타는 0.32초 간격에 맞춰 짠 「제 속도」 동작이라 더 빨리 틀지 않는다(예전엔 1.7배 이상 빨라져 동작이 쪼그라들었다)
Anims.BASE_INTERVAL = 0.55 -- 이 간격(초)으로 칠 때가 원래 속도. 공격 속도가 빠르면 그만큼 빨리 튼다

-- 12-14 새벽 v3(tools/anim/warrior_v3.py, 사용자 「직접 짜 넣은 게 낫다 · 역동적인 느낌 부족」): 몸이 앞으로 파고들며
--   1타 가로베기(허리 90°+ 비틀기, 왼발 크게 내딛음) → 2타 왼 어깨 위에서 오른 아래로 사선 내리베기 → 3타 웅크렸다 뛰어 한 바퀴 돌며 내려찍기
--   hit = 칼이 닿는 프레임(서버 피해·베기 이펙트·소리·타격 정지가 모두 이 순간). lunge = 칠 때 앞으로 파고드는 거리(칸)
--   v2 id: 92858812755542·127082648230432 / 136922263213306·71690478871100 / 120117505482055·120787313110802
--   12-12 밤 v3(옛) id: 130427675573262·75961701592228 / 139457603182416·84877811842809 / 98442566758752·115876653333622
Anims.basic = {
	Warrior = {
		{ up = "rbxassetid://100661862953095", up1 = "rbxassetid://79648771859390", upS = "rbxassetid://106919979466048", upM = "rbxassetid://138114525002349", legsM = "rbxassetid://135245102319532", legs = "rbxassetid://78859418423111", hit = 0.22, fx = "r2l", trailAt = 0.14, trail = 0.2, lunge = 1.8, stop = 0.055, shake = 0.07 },
		{ up = "rbxassetid://89880218336674", up1 = "rbxassetid://73768824769580", upS = "rbxassetid://125738568530376", legs = "rbxassetid://137882292201274", hit = 0.185, fx = "diag", trailAt = 0.12, trail = 0.2, lunge = 1.6, stop = 0.055, shake = 0.07 },
		{ up = "rbxassetid://97625824276491", upS = "rbxassetid://132415142195554", legs = "rbxassetid://105529027039158", hit = 0.40, fx = "chop", trailAt = 0.2, trail = 0.3, lunge = 2.4, stop = 0.1, shake = 0.22, legsAlways = true, slam = true },
	},
	-- 12-16 궁수 v4(tools/anim/archer_v4.py, 손작업 — 전사 v3·도적 v7 방식): 어깨 뒤 화살통에서 뽑아 → 턱까지 당겨 멈칫 → 놓음(hit) → 손이 뒤로 크게 튀고 몸이 반동
	--   2타는 무릎을 낮추며 · 3타는 웅크려 귀까지 당겨 버티다 놓으며 뒤로 깡충 물러남. (스튜디오 generate_animation 은 시험해 보고 못 씀)
	--   v2(믹사모 Pro Longbow) id: 88466713551382·82383989282220 / 105210477265092·87207078995129 / 116351502684249·128941252730158
	--   v1(손으로, tools/anim/archer.py) id: 108633583848281·105117325713185 / 135063247861079·134552549594655 / 131835044092733·110490241780075
	Archer = {
		-- v5(12-16 사용자 「시위 당기는 오른팔이 이상」): 옆으로 서서(윗몸 −78°→−86°) 가슴 앞을 따라 곧게 당김 — 손이 몸에 묻히던 것·팔꿈치가 머리 위로 솟던 것 고침(tools/anim/archer_v5.py)
		-- v4c(12-16 사용자 「손 모양 이상함 · 뒤로 폴짝은 빼고 화면 흔들림·효과로」): 시위 손이 팔뚝 쪽으로 접혀 있던 것 폄(rig rfree) · 3타는 제자리 반동 + 흔들림
		{ up = "rbxassetid://120755429036425", legs = "rbxassetid://131734922955469", hit = 0.15, fx = "shot", stop = 0, shake = 0.05 },
		{ up = "rbxassetid://129499500810790", legs = "rbxassetid://74678283398804", hit = 0.14, fx = "shot", stop = 0, shake = 0.05 },
		{ up = "rbxassetid://128376164528976", legs = "rbxassetid://114350480990416", hit = 0.27, fx = "shot_big", stop = 0.05, shake = 0.24, legsAlways = true },
	},
	-- 12-16 도적 v7(tools/anim/rogue_v7.py, 전사 v3 방식): 한손 무기 자세에서 시작·끝(이동과 이어짐) · 감고 0.025초 멈칫 → 한 프레임에 통과 → 낮게 버팀
	--   1타 사선 베기 → 2타 되올려 베기 → 3타 미끄러지며 찌르기 → 4타 뛰어올라 착지하며 낮게 내리긋기
	--   v6(12-13, tools/anim/rogue.py) id: 128862983588876·98789469132168 / 83833097525935·113323616661362 / 109478948415072·117646235624681 / 71090434418309·116868107817422
	Rogue = {
		{ up = "rbxassetid://112092381100531", upS = "rbxassetid://140628713496811", upM = "rbxassetid://94250279177717", legsM = "rbxassetid://121671021744296", legs = "rbxassetid://80657253492022", hit = 0.09, fx = "cut_r2l", trailAt = 0.07, trail = 0.11, lunge = 1.4, stop = 0.04, shake = 0.04 },
		{ up = "rbxassetid://94841302514189", upS = "rbxassetid://85181676252195", legs = "rbxassetid://84460831242388", hit = 0.085, fx = "cut_l2r", trailAt = 0.065, trail = 0.11, lunge = 1.4, stop = 0.04, shake = 0.04 },
		{ up = "rbxassetid://95813707478790", upS = "rbxassetid://79595414818612", legs = "rbxassetid://108725786669239", hit = 0.09, fx = "stab", trailAt = 0.07, trail = 0.08, lunge = 2.2, stop = 0.05, shake = 0.05 },
		{ up = "rbxassetid://128482146139744", upS = "rbxassetid://122521583393796", legs = "rbxassetid://127736654843276", hit = 0.155, fx = "cut_fin", trailAt = 0.13, trail = 0.12, lunge = 2.6, stop = 0.09, shake = 0.16, legsAlways = true },
	},
	-- 12-16 무기별 평타(손으로 짠 동작: tools/anim/warrior_mace.py · warrior_spear.py · rogue_sword.py)
	Warrior_mace = { -- 철퇴: 길게 감고 낮고 넓게 휩쓸기 → 되감아 올려치기 → 머리 위에서 땅 내려찍기(묵직하게 멈칫·흔들림 크게)
		{ up = "rbxassetid://104329002038679", up1 = "rbxassetid://90333505330406", upS = "rbxassetid://76015834155105", upM = "rbxassetid://73361624923738", legsM = "rbxassetid://96918588837096", legs = "rbxassetid://99272775980376", hit = 0.27, fx = "r2l", trailAt = 0.22, trail = 0.22, lunge = 1.2, stop = 0.07, shake = 0.1 },
		{ up = "rbxassetid://118544996986069", up1 = "rbxassetid://104249942683500", upS = "rbxassetid://128298980336318", legs = "rbxassetid://90294730305316", hit = 0.24, fx = "l2r", trailAt = 0.2, trail = 0.22, lunge = 1.2, stop = 0.07, shake = 0.1 },
		{ up = "rbxassetid://125273217803990", up1 = "rbxassetid://90021259395465", upS = "rbxassetid://90860163089951", legs = "rbxassetid://76135356864149", hit = 0.36, fx = "chop", trailAt = 0.3, trail = 0.28, lunge = 1.8, stop = 0.12, shake = 0.28, legsAlways = true, slam = true },
	},
	Warrior_spear = { -- 2판(12-16 사용자 「관우마냥 휘두르는 건 어떰」 → 휘두르기 2 + 찌르기 마무리): 크게 휩쓸기 → 걷어 올리기 → 깊게 꿰뚫기. 방패 없으면 두 손
		{ up = "rbxassetid://70379225912896", up1 = "rbxassetid://79512434924992", upS = "rbxassetid://79512434924992", legs = "rbxassetid://132816392739036", hit = 0.25, fx = "r2l", trailAt = 0.2, trail = 0.22, lunge = 1.4, stop = 0.06, shake = 0.09 },
		{ up = "rbxassetid://96225378840706", up1 = "rbxassetid://139348714921985", upS = "rbxassetid://139348714921985", legs = "rbxassetid://110206546373939", hit = 0.23, fx = "l2r", trailAt = 0.18, trail = 0.22, lunge = 1.4, stop = 0.06, shake = 0.09 },
		{ up = "rbxassetid://137718615597181", up1 = "rbxassetid://104234557865685", upS = "rbxassetid://104234557865685", legs = "rbxassetid://84206265893296", hit = 0.30, fx = "stab", trailAt = 0.26, trail = 0.14, lunge = 3.0, stop = 0.1, shake = 0.22, legsAlways = true },
	},
	-- 12-16 방패로 치기(방패만 들었을 때 — 전사·도적): 밀어 치기 → 모서리 후려치기 → 두 팔로 들어 내려찍기
	--   방패 둘이면 1타(왼 방패) → 뒤집은 1타(upM, 오른 방패) → 내려찍기(두 방패). 직업의 타수에 맞춰 Anims.setFor 가 늘어놓는다
	Shield = {
		{ up = "rbxassetid://113198434880639", upM = "rbxassetid://98275393424918", legs = "rbxassetid://89095284145846", legsM = "rbxassetid://84871533986346", hit = 0.16, fx = "bash", lunge = 2.0, stop = 0.07, shake = 0.1 },
		{ up = "rbxassetid://74323359384527", legs = "rbxassetid://127277084575462", hit = 0.21, fx = "bash", lunge = 1.4, stop = 0.065, shake = 0.1 },
		{ up = "rbxassetid://140650306258017", legs = "rbxassetid://78179156958097", hit = 0.33, fx = "bash_slam", lunge = 2.2, stop = 0.1, shake = 0.24, legsAlways = true, slam = true },
	},
	Rogue_sword = { -- 도적 장검: 수평 베기 → 되돌려 가로 베기 → 사선 내려 베기 → 솟구쳐 올려 베기(단검보다 큰 호, 찌르기 없음)
		{ up = "rbxassetid://116625177159208", upS = "rbxassetid://127911927112390", upM = "rbxassetid://106949451520336", legsM = "rbxassetid://85882595185972", legs = "rbxassetid://135685500541345", hit = 0.10, fx = "cut_r2l", trailAt = 0.075, trail = 0.13, lunge = 1.5, stop = 0.045, shake = 0.045 },
		{ up = "rbxassetid://140041741703490", upS = "rbxassetid://138228869423111", legs = "rbxassetid://103954282988580", hit = 0.095, fx = "cut_l2r", trailAt = 0.07, trail = 0.13, lunge = 1.5, stop = 0.045, shake = 0.045 },
		{ up = "rbxassetid://88205906259010", upS = "rbxassetid://139702301717339", legs = "rbxassetid://77859785023143", hit = 0.10, fx = "cut_r2l", trailAt = 0.075, trail = 0.13, lunge = 1.8, stop = 0.05, shake = 0.05 },
		{ up = "rbxassetid://85660858541222", upS = "rbxassetid://137918454616040", legs = "rbxassetid://75249016161329", hit = 0.135, fx = "cut_fin", trailAt = 0.11, trail = 0.14, lunge = 2.2, stop = 0.09, shake = 0.16, legsAlways = true },
	},
	-- 12-16 마법사 v1(tools/anim/mage.py, 사용자 「다음거 넘어가」): 지팡이(오른손, rig sup 채널 = 지팡이 머리 쪽)로 마력탄 3연발
	--   1타 한 손으로 앞으로 내밀며 쏨 → 2타 오른쪽에서 왼쪽으로 휘두르며 쏨 → 3타 두 손으로 머리 위 → 앞으로 내리 겨눠 큰 탄
	--   마력탄은 서버가 hit 순간에 쏘고(보이지 않는 판정 부품), 모양은 클라이언트가 그 부품을 따라 그림(Vfx.bolt)
	Mage = {
		{ up = "rbxassetid://74663850018670", legs = "rbxassetid://102201778358341", hit = 0.16, fx = "bolt", stop = 0, shake = 0.03 },
		{ up = "rbxassetid://128088379986109", legs = "rbxassetid://82483217677346", hit = 0.15, fx = "bolt", stop = 0, shake = 0.03 },
		{ up = "rbxassetid://74328018717604", legs = "rbxassetid://108116287815268", hit = 0.30, fx = "bolt_big", stop = 0.05, shake = 0.18, legsAlways = true },
	},
}

-- 12-16 무기마다 평타 동작을 따로(사용자 「무기마다 모션이 조금씩 다르게 — 하나로 돌려쓰면 어색」)
--   Anims.basic["직업_무기"] 가 있으면 그걸, 없으면 Anims.basic[직업]. 무기 = Equipment.WEAPONS 의 kind(sword·mace·spear·dagger·bow·staff)
--   전사: 장검(기본) · 철퇴(Warrior_mace) · 창(Warrior_spear) / 도적: 단검(기본) · 장검(Rogue_sword) / 궁수: 장궁 / 마법사: 지팡이
--   12-16 두 손: 전사 장검·철퇴는 방패가 없으면 두 손으로 쥔다(사용자) — up = 두 손 판(_2h, tools/anim/twohand.py: 한 손 동작에서 쥔 손만 몸 앞으로 끌어와 왼손이 자루를 같이 쥠).
--     한 손 원본(방패 든 판의 바탕) id: 장검 79648771859390·73768824769580 / 철퇴 90333505330406·104249942683500. 3타는 원래 두 손 마무리라 그대로. 도적은 한 손(날랜 결)
--   12-16 방패: 항목에 upS 가 있으면 방패를 들었을 때(HeldShield) 윗몸은 그걸 튼다(왼팔이 방패를 앞에 세우고, 무기가 지나갈 때만 비킴 — tools/anim/shield.py). 다리는 같은 것
function Anims.basicFor(job: string?, kind: string?)
	if not job then
		return nil
	end
	return (kind and Anims.basic[job .. "_" .. kind]) or Anims.basic[job]
end

-- 12-16 양손 자유 장착: 드는 방식(grip)까지 넣어 이번 콤보의 동작 표를 만든다(서버 타격 시점·클라이언트 재생이 같은 표를 본다)
--   solo(근접 무기 한 자루) = 한 손 판(up1, 없으면 up) — 12-16 사용자 「무기 하나만 끼면 굳이 양손 말고 한 손으로」 · 1h·none = 기본 표 · ws = 윗몸을 방패 든 판(upS)으로
--   dual(쌍수) = 홀수 타는 오른손(왼팔은 방패 든 판의 가드 자세로 왼손 무기를 세움), 짝수 타는 **왼손 무기 종류의 1타를 좌우로 뒤집은 것**(upM·legsM), 마무리는 오른손
--   s1(방패 하나) = Anims.basic.Shield 1·2타 → 마무리 3타 / s2(방패 둘) = 왼 방패 치기 → 오른 방패 치기(뒤집음) → 마무리 두 방패 내려찍기
--   항목에 hand = "L" 이면 왼손이 치는 타(잔상·판정 무기 종류 kindHit)
local MIRROR_FX = { r2l = "l2r", l2r = "r2l", cut_r2l = "cut_l2r", cut_l2r = "cut_r2l" }
local setCache = {}
local function with(e, over)
	local c = table.clone(e)
	for k, v in over do
		c[k] = v
	end
	return c
end
function Anims.setFor(job: string?, kind: string?, grip: string?, kindL: string?)
	if not job then
		return nil
	end
	local key = job .. "|" .. tostring(kind) .. "|" .. tostring(grip) .. "|" .. tostring(kindL)
	local hitSet = setCache[key]
	if hitSet ~= nil then
		return hitSet or nil
	end
	local jobSet = Anims.basic[job]
	local out = nil
	if (grip == "s1" or grip == "s2") and Anims.basic.Shield and jobSet then
		local S = Anims.basic.Shield
		out = {}
		for n = 1, #jobSet do
			if n == #jobSet then
				out[n] = with(S[3], { kindHit = "shield" })
			elseif grip == "s2" and n % 2 == 0 and S[1].upM then
				out[n] = with(S[1], { up = S[1].upM, legs = S[1].legsM or S[1].legs, hand = "R", kindHit = "shield" })
			elseif grip == "s1" and n % 2 == 0 then
				out[n] = with(S[2], { kindHit = "shield" })
			else
				out[n] = with(S[1], { kindHit = "shield" })
			end
		end
	else
		local base = Anims.basicFor(job, kind)
		if base and grip == "ws" then
			out = {}
			for n, e in base do
				out[n] = if e.upS then with(e, { up = e.upS }) else e
			end
		elseif base and grip == "solo" then
			out = {}
			for n, e in base do
				out[n] = if e.up1 then with(e, { up = e.up1 }) else e
			end
		elseif base and grip == "dual" then
			local baseL = Anims.basicFor(job, kindL) or base
			out = {}
			for n, e in base do
				local l1 = baseL[1]
				if n ~= #base and n % 2 == 0 and l1 and l1.upM then
					out[n] = with(l1, { up = l1.upM, legs = l1.legsM or l1.legs, fx = MIRROR_FX[l1.fx or ""] or l1.fx, hand = "L", kindHit = kindL })
				else
					out[n] = if e.upS then with(e, { up = e.upS }) else e
				end
			end
		else
			out = base
		end
	end
	setCache[key] = out or false
	return out
end

-- 공통 동작 — 온몸 한 벌. 재생: client/Locomotion
-- 12-14 새벽 v2(tools/anim/loco_v2.py, 사용자 「믹사모 빼 · 로블 게임에서 왜 현실적인 움직임 · 기본 움직임·구르기·점프는 똑같이, 무기마다 드는 자세만 다르게」):
--   손으로 짠 만화풍 동작. 발이 땅에 붙은 채 몸 기준 그 속도로 밀려 나가게 짬(발 미끄러짐 검사 통과) — ref = 그 동작이 제 속도일 때 이동 속도(칸/초)
--   팔은 비워 두고(가볍게 흔듦) 무기 든 자세는 Anims.hold(무기 종류별 팔 겹침)가 덮는다
--   옛 믹사모판 id: idle 85459616529523 · run_f 132264681443245 · walk_f 140100269290809 · roll_f 95624618907885 · roll_b 110804180115906 · sprint_f 84568703701011
--   점프·낙하·착지·구르기·맞음도 v2. 물약·쓰러짐·앉기는 예전 것(tools/anim/common.py)
-- walkMax 아래는 걷기만, runMin 위는 달리기만, 사이는 섞음. 재생 빠르기 = 지금 속도 ÷ ref, rateMin~rateMax 안에서
-- 12-16 사용자 결정 「걷기·뛰기·점프는 로블록스에 있는 걸로 하고 우린 공격 모션만 붙이면 안 되냐」 → 로블록스 기본 R15 세트(옆·뒤 이동 포함)를 그대로 쓴다
--   번호는 기본 Animate 스크립트(옆걸음 켠 기본 아바타)에서 읽음. 걷기 = 6.4칸/초, 달리기 = 12.8칸/초 기준으로 만들어진 동작
--   대각선(runForwardLeft 10319903622 · runForwardRight 10319882993 · runBackwardLeft 10382960556 · runBackwardRight 10382949241 /
--     walkForwardLeft 10404251500 · walkForwardRight 10404269576 · walkBackwardLeft 10382771806 · walkBackwardRight 10382635795)은 아직 안 씀 — 네 방향을 섞어 씀
--   구르기·착지·맞음·물약·쓰러짐·앉기는 기본 세트에 없어 우리 것 그대로. 직접 짠 v2(loco_v2.py) 번호는 assets/anim/v2_ids.txt
Anims.common = {
	runLean = 0.2, runRateMul = 1.3, -- 12-16 질주 때만: 앞으로 약 11° 숙임(뿌리 40%·허리 60%) · 엘더 달리기 1.3배 빠르게(비교 영상 2번, 사용자 선택)
	runRef = 12.8, walkRef = 6.4, walkMax = 6.4, runMin = 11, rateMin = 0.6, rateMax = 1.7, sprintRateMax = 2.0, -- 12-23 달리기가 빨라져 발도 더 빨리
	
	ref = { run_f = 16, run_b = 12.8, run_l = 12.8, run_r = 12.8, walk_f = 6.4, walk_b = 6.4, walk_l = 6.4, walk_r = 6.4, sprint_f = 16 }, -- 팩 달리기는 16칸/초 기준(비교로 띄워 본 속도 그대로 나오게)
	-- 12-16 사용자 결정: 모든 직업 이동 동작 = 로블록스 「엘더(elder)」 팩으로 고정(앞으로 걷기·달리기·대기·점프·낙하). 직업마다 다른 건 무기 공격·스킬뿐
	--   옆·뒤 이동은 팩에 없어 기본 세트. 예전 기본 번호: idle 507766388 · run_f 10899968825 · walk_f 10921541949 · jump 507765000 · fall 507767968
	idle = "rbxassetid://845397899",
	run_f = "rbxassetid://845386501", run_b = "rbxassetid://10358526981", run_l = "rbxassetid://10404604071", run_r = "rbxassetid://10404627994",
	walk_f = "rbxassetid://845403856", walk_b = "rbxassetid://10358505520", walk_l = "rbxassetid://10404377900", walk_r = "rbxassetid://10404404615",
	jump = "rbxassetid://845398858", fall = "rbxassetid://845396048", land = "rbxassetid://104551116389208",
	-- 12-16 방향별 회피(사용자 「앞구르기·옆으로 피하기·뒤구르기, 캐릭터가 돌아버리지 말고」) — 몸은 보던 쪽 그대로, 가는 방향에 맞는 동작(tools/anim/dodge_v3.py)
	--   2판(12-16 「너무 정직해 보인다 — 더 역동적으로」): 빠르게 몸을 던져 어깨로 비스듬히 구르고 낮은 런지로 받음 / 옆은 몸을 눕히듯 던져 미끄러지며 받음
	--   1판 번호: roll_f 90658495044209 · roll_b 70509847429241 · roll_l 87555223341036 · roll_r 107958427824882
	roll_f = "rbxassetid://114288121376729", roll_b = "rbxassetid://118432899219420", -- 3판(부드럽게: 한 장에 도는 각 45° → 19°, 0.70초). 2판: 129526412970760 · 127394730844588
	 roll_l = "rbxassetid://135095389854909", roll_r = "rbxassetid://132496413271661",
	backstep = "rbxassetid://71942473991982", -- 방향키 없이 회피: 뒤로 깡충 물러남(예전 roll_b)
	flinch = "rbxassetid://80836253071088", potion = "rbxassetid://78752096224611",
	sprint_f = "rbxassetid://845386501", -- 12-16 사용자: 질주도 엘더 달리기로 맞춤(같은 동작을 더 빠르게). 예전 = 닌자 656118852
	-- -- 전력 질주 = 로블록스 「닌자」 팩 달리기(몸을 숙이고 팔을 뒤로) — 12-16 사용자 「뛰는 모션은 팩에서 추가」. 후보: 기사 657564596 · 스타일리시 616140816 · 슈퍼히어로 616117076
	down = "rbxassetid://120070336356353", downed = "rbxassetid://77931212461884", sit = "rbxassetid://81331068569393",
	holdMoveWeight = 0.55, -- 움직일 때 무기 든 자세 세기(1 = 팔이 얼어붙음). 낮출수록 아래 달리기의 팔 흔들림이 비친다
}

-- 12-16 로블록스 공식 아바타 애니메이션 팩(번호: create.roblox.com/docs/animation/using 의 표) — 비교·교체용. /pack 이름 으로 내 캐릭터에 바로 입혀 본다(/pack default = 기본)
--   팩에는 앞으로 걷기·달리기·대기·점프·낙하만 있다. 옆·뒤 이동은 기본 세트(Anims.common)를 그대로 씀
Anims.packs = {
	ninja = { run_f = "rbxassetid://656118852", walk_f = "rbxassetid://656121766", jump = "rbxassetid://656117878", idle = "rbxassetid://656117400", fall = "rbxassetid://656115606" },
	knight = { run_f = "rbxassetid://657564596", walk_f = "rbxassetid://657552124", jump = "rbxassetid://658409194", idle = "rbxassetid://657595757", fall = "rbxassetid://657600338" },
	stylish = { run_f = "rbxassetid://616140816", walk_f = "rbxassetid://616146177", jump = "rbxassetid://616139451", idle = "rbxassetid://616136790", fall = "rbxassetid://616134815" },
	superhero = { run_f = "rbxassetid://616117076", walk_f = "rbxassetid://616122287", jump = "rbxassetid://616115533", idle = "rbxassetid://616111295", fall = "rbxassetid://616108001" },
	mage = { run_f = "rbxassetid://707861613", walk_f = "rbxassetid://707897309", jump = "rbxassetid://707853694", idle = "rbxassetid://707742142", fall = "rbxassetid://707829716" },
	rthro = { run_f = "rbxassetid://2510198475", walk_f = "rbxassetid://2510202577", jump = "rbxassetid://2510197830", idle = "rbxassetid://2510197257", fall = "rbxassetid://2510195892" },
	werewolf = { run_f = "rbxassetid://1083216690", walk_f = "rbxassetid://1083178339", jump = "rbxassetid://1083218792", idle = "rbxassetid://1083195517", fall = "rbxassetid://1083189019" },
	vampire = { run_f = "rbxassetid://1083462077", walk_f = "rbxassetid://1083473930", jump = "rbxassetid://1083455352", idle = "rbxassetid://1083445855", fall = "rbxassetid://1083443587" },
	pirate = { run_f = "rbxassetid://750783738", walk_f = "rbxassetid://750785693", jump = "rbxassetid://750782230", idle = "rbxassetid://750781874", fall = "rbxassetid://750780242" },
	cartoony = { run_f = "rbxassetid://742638842", walk_f = "rbxassetid://742640026", jump = "rbxassetid://742637942", idle = "rbxassetid://742637544", fall = "rbxassetid://742637151" },
	toy = { run_f = "rbxassetid://782842708", walk_f = "rbxassetid://782843345", jump = "rbxassetid://782847020", idle = "rbxassetid://782841498", fall = "rbxassetid://782846423" },
	bubbly = { run_f = "rbxassetid://910025107", walk_f = "rbxassetid://910034870", jump = "rbxassetid://910016857", idle = "rbxassetid://910004836", fall = "rbxassetid://910001910" },
	elder = { run_f = "rbxassetid://845386501", walk_f = "rbxassetid://845403856", jump = "rbxassetid://845398858", idle = "rbxassetid://845397899", fall = "rbxassetid://845396048" },
	robot = { run_f = "rbxassetid://616091570", walk_f = "rbxassetid://616095330", jump = "rbxassetid://616090535", idle = "rbxassetid://616088211", fall = "rbxassetid://616087089" },
	zombie = { run_f = "rbxassetid://616163682", walk_f = "rbxassetid://616168032", jump = "rbxassetid://616161997", idle = "rbxassetid://616158929", fall = "rbxassetid://616157476" },
	astronaut = { run_f = "rbxassetid://891636393", walk_f = "rbxassetid://891636393", jump = "rbxassetid://891627522", idle = "rbxassetid://891621366", fall = "rbxassetid://891617961" },
	levitation = { run_f = "rbxassetid://616010382", walk_f = "rbxassetid://616013216", jump = "rbxassetid://616008936", idle = "rbxassetid://616006778", fall = "rbxassetid://616005863" },
}

-- 12-14 새벽 무기 든 자세(팔만 덮는 반복 동작, 우선순위 Action — 공격·스킬·구르기(Action2)가 위에서 덮는다)
--   오른팔: 손에 든 무기 종류(HeldWeapon 의 Kind)로 · 왼팔: 방패(HeldShield)가 있으면 방패 자세. 활은 등에 메므로 없음
Anims.hold = {
	["1h"] = "rbxassetid://95080415063081", -- 한손 무기(장검·철퇴·단검): 칼끝을 앞으로 세운 전사 기본 자세
	staff = "rbxassetid://138396270391328", -- 지팡이: 오른손에 세워 듦(12-14 검수 뒤 고침 — 처음 판 104425925352757 은 앞으로 누워 창처럼 보였음)
	spear = "rbxassetid://87984224036027", -- 창: 낮게 앞으로 겨눔
	shield = "rbxassetid://94966896704862", -- 방패: 왼팔을 앞으로
	shieldR = "rbxassetid://106962147106090", -- 12-16 오른팔 방패(방패 둘): 위 것을 좌우로 뒤집음(tools/anim/mirror.py)
	offL = "rbxassetid://70540544950634", -- 12-16 왼손 무기(쌍수): 1h 를 좌우로 뒤집음
}
Anims.holdFor = { sword = "1h", mace = "1h", dagger = "1h", staff = "staff", spear = "spear" }

-- 직업별 이동 동작(있으면 공통 동작 대신 — client/Locomotion). 12-14 새벽: 궁수 믹사모판 뺌(사용자 「믹사모 빼」) → 모두 공통 동작
--   옛 궁수 v3 id: idle 137806001973669 · run_f 95862634807870 …
Anims.jobLoco = {}

-- 직업 스킬 동작(12-11 4단계). at = 이펙트·타격이 나오는 시점(초) · 만드는 곳: tools/anim/<직업>_skills.py · 이펙트: client/SkillFx
Anims.skill = {
	W_Charge = { id = "rbxassetid://112680012468304", at = 0.26 },
	W_Charge_spear = { id = "rbxassetid://127118017126407", at = 0.26 }, -- 12-16 창 판: 두 손으로 겨눈 채 돌진 → 끝에서 깊게 내지름(칼 판은 끝의 가로 베기 때 자루가 가슴을 뚫음)
	W_Taunt = { id = "rbxassetid://119917565462365", at = 0.2, wind = 0.6 },
	W_Bash = { id = "rbxassetid://129164191204950", at = 0.12, wind = 0.5 },
	W_Whirl = { id = "rbxassetid://121044246556830", at = 0 }, -- 12-18 2판(tools/anim/warrior_whirl2.py): 낮게 앉아 안으로 기울고 윗몸이 먼저 돌아 칼을 끌고 감 · 왼팔은 반대쪽으로 벌려 균형 (1판 88943115145405 = 꼿꼿이 팽이처럼, 사용자 「모션이 이상하다」)
	W_Whirl_d = { id = "rbxassetid://104819287941985", at = 0 }, -- 12-19 쌍수판(사용자 「한손 철퇴 + 한손 장검이면 모션 이상 — 가렌 E 느낌」): 허리 세우고 두 팔을 양옆으로 쭉, 두 무기를 수평으로 눕혀 팽이처럼
	W_Whirl_s = { id = "rbxassetid://92399002597521", at = 0 }, -- 12-18 방패 든 판: 같은 회전 + 방패를 가슴 앞에 바짝 세움
	W_Whirl_spear = { id = "rbxassetid://127178068418498", at = 0 }, -- 12-16 창 판: 두 손으로 가슴 앞에 가로로 쥐고 창끝을 바깥으로 뻗어 돈다(칼 판은 창 자루가 몸을 뚫고 한 팔로 질질 끄는 듯했음)
	W_Chain = { id = "rbxassetid://112107813722029", at = 0.18, wind = 0.65 },
	W_Block = { id = "rbxassetid://76741550323379", at = 0.08 },
	W_Quake = { id = "rbxassetid://132331380520248", at = 0.26, wind = 0.6 },
	W_Quake_spear = { id = "rbxassetid://130614876484912", at = 0.26, wind = 0.6 }, -- 12-16 창 판: 창을 머리 위로 곧추세웠다 창끝을 앞 땅에 내리꽂음(칼 판은 자루가 몸통·머리를 뚫음)
	W_Rally = { id = "rbxassetid://136915298206516", at = 0.15, wind = 0.6 },
	W_Unyield = { id = "rbxassetid://105354836676915", at = 0.2, wind = 0.6 },
	-- 도적(12-12 밤, tools/anim/rogue_skills.py) — 전사보다 짧게. 그림자 습격은 at 의 2/3 에 등 뒤로 옮김(Skills.luau)
	-- 12-16 도적 v5(tools/anim/rogue_skills_v5.py): 오른손 한 자루 · 한손 무기 자세에서 시작·끝 · 감고 멈칫 → 빠른 통과 → 버팀. 옛 v4 id 는 v2_ids.txt 위쪽
	R_Shadow = { id = "rbxassetid://71908661811141", at = 0.23, wind = 0.75 }, -- 가라앉아 숨었다(이때 등 뒤로) 솟구쳐 위에서 내리꽂기
	R_Poison = { id = "rbxassetid://89150460892237", at = 0.30 }, -- 왼손으로 날 훑고 털기(윗몸)
	R_Shuriken = { id = "rbxassetid://132832069693140", at = 0.16, wind = 0.8 }, -- 왼손으로 허리에서 집어 부채꼴로 뿌림(윗몸)
	R_Smoke = { id = "rbxassetid://104593911676176", at = 0.18, wind = 0.8 }, -- 왼손으로 귀 옆까지 들었다 발 앞에 내리꽂음(윗몸)
	R_Stealth = { id = "rbxassetid://104827050420026", at = 0.20 }, -- 왼팔로 망토 끌어 덮듯 얼굴 가림(윗몸)
	R_Hamstring = { id = "rbxassetid://95640858777930", at = 0.13, wind = 0.7 }, -- 감았다 미끄러지며 무릎 높이 가로 베기
	R_Blades = { id = "rbxassetid://109280978984547", at = 0.12, first = 0.12, step = 0.13 }, -- 제자리 난도질 여섯(타격 first + step·i, 서버·이펙트가 같은 값)
	R_Clone = { id = "rbxassetid://132987925465374", at = 0.12 }, -- 왼손 수인(윗몸)
	R_Vital = { id = "rbxassetid://86397279179142", at = 0.31, wind = 0.6 }, -- 허리 뒤까지 당겨 기 모음 → 뛰어들며 깊게 찌름
	-- 12-16 궁수 v1(tools/anim/archer_skills.py): 평타 v5(옆으로 서서 가슴 앞 화살 줄을 따라 당김) 기준. at = 놓는 순간
	A_Pierce = { id = "rbxassetid://90866135807057", at = 0.38, charge = 0.16, hold = true }, -- 깊게 가라앉아 귀 뒤까지 당겨 기 모음(0.16~0.36) → 큰 반동
	A_Rain = { id = "rbxassetid://139283152471028", at = 0.26 }, -- 활을 하늘로 55° 들고 쏨(윗몸)
	A_Leap = { id = "rbxassetid://71957074023613", at = 0.2, jump = 0.06, land = 0.38 }, -- 웅크렸다(0.06 뛰어오름) 공중에서 쏨 → 착지(0.38)
	A_Frost = { id = "rbxassetid://124214585695691", at = 0.32, charge = 0.06 }, -- 당긴 채 서리를 모음(윗몸)
	A_Trap = { id = "rbxassetid://125018449521496", at = 0.30, hold = true }, -- 무릎 꿇고 앞 바닥에 덫을 내려놓음
	A_Scatter = { id = "rbxassetid://118632932258382", at = 0.18, hold = true }, -- 활을 옆으로 눕혀 한 걸음 내딛으며 쏨 → 반동
	A_Mark = { id = "rbxassetid://91695432975359", at = 0.40, charge = 0.22 }, -- 천천히 겨눠 정확히(윗몸)
	A_Hawk = { id = "rbxassetid://81063841530197", at = 0.26 }, -- 휘파람 → 하늘로 팔을 뻗어 매를 띄움(윗몸)
	A_Storm = { id = "rbxassetid://92727602653091", at = 0.1, step = 0.2 }, -- 반복(0.4초에 두 발) — loopFor 로 끝냄(윗몸)
	-- 12-16 마법사 스킬 9개 v1(tools/anim/mage_skills.py): 지팡이 자세는 평타 v1 과 같음. holdFor = 타격 뒤에도 제자리로 묶는 초(광선·운석)
	M_Fireball = { id = "rbxassetid://122985545135302", at = 0.32, charge = 0.16 }, -- 왼손에 불을 모아 지팡이와 함께 밀어 던짐(윗몸) · 12-18 밤 지팡이 쥠 −60° 따져 다시 뽑음(rig stilt 60, 이전 102671369299921)
	M_FrostRing = { id = "rbxassetid://80169335401783", at = 0.36, hold = true }, -- 두 손으로 세워 들었다가 자루 끝을 땅에 내리꽂음 · 12-18 밤 지팡이 쥠 −60° 따져 다시 뽑음(rig stilt 60, 이전 114290309269456)
	M_Blink = { id = "rbxassetid://100179351140903", at = 0.16, hold = true }, -- 낮게 웅크렸다 사라짐 → 새 자리에서 몸을 폄 · 12-18 밤 지팡이 쥠 −60° 따져 다시 뽑음(rig stilt 60, 이전 117155658747147)
	M_FireWall = { id = "rbxassetid://98097480050586", at = 0.38, hold = true }, -- 낮게 웅크리며 오른쪽 → 왼쪽으로 땅을 긋듯 휩쓸기 · 12-18 밤 지팡이 쥠 −60° 따져 다시 뽑음(rig stilt 60, 이전 124840070917475)
	M_Chain = { id = "rbxassetid://114526289167251", at = 0.26 }, -- 지팡이를 치켜든 채 왼손을 앞으로 뻗어 손끝에서 번개(윗몸) · 12-18 밤 지팡이 쥠 −60° 따져 다시 뽑음(rig stilt 60, 이전 111728597166749)
	M_Gravity = { id = "rbxassetid://100117932052021", at = 0.42, hold = true }, -- 하늘로 치켜들어 모았다가 움켜쥐며 끌어내림 · 12-18 밤 지팡이 쥠 −60° 따져 다시 뽑음(rig stilt 60, 이전 107714443970926)
	M_Shield = { id = "rbxassetid://115265662930733", at = 0.28 }, -- 지팡이를 앞에 세우고 왼손바닥을 펼쳐 막(윗몸) · 12-18 밤 지팡이 쥠 −60° 따져 다시 뽑음(rig stilt 60, 이전 75519018570733)
	M_Beam = { id = "rbxassetid://85771819052050", at = 0.32, hold = true, holdFor = 2.05 }, -- 12-18 저녁 v5 m_beam2(올린 이름 m_beam7): 지팡이를 머리 위로 곧게 세워 치켜듦 + 왼손바닥을 과녁으로 내밀어 겨눔 · 앞발에 무게, 허리 낮춤(뒤로 눕지 않음) · 지팡이 쥠 −60° 따짐(rig stilt) · 이전: 껄렁한 판 78261935877482, 가로로 누운 판 72567227766623, 두 손 든 판 125858174866340, 옛 앞으로 겨눔 135602211246970
	M_Meteor = { id = "rbxassetid://86699640791529", at = 0.5, hold = true, holdFor = 0.75, fall = 0.7 }, -- 하늘로 치켜듦(0.5) → 운석이 떨어질 때(+0.7) 내리 가리킴 · 12-18 밤 지팡이 쥠 −60° 따져 다시 뽑음(rig stilt 60, 이전 94105040354527)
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
	for key, set in Anims.basic do -- 12-16 무기별 세트(직업_무기)도 같이 · 방패로 치기(Shield)는 방패를 드는 직업만
		if key == job or string.sub(key, 1, #job + 1) == job .. "_" or (key == "Shield" and (job == "Warrior" or job == "Rogue")) then
			for _, a in set do
				table.insert(out, a.up)
				for _, k in { "upS", "upM", "legsM", "up1" } do
					if a[k] then
						table.insert(out, a[k])
					end
				end
				if a.legs then
					table.insert(out, a.legs)
				end
			end
		end
	end
	return out
end

return Anims
