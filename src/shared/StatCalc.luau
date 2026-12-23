-- 스탯 계산: 출처별 세부 스탯 합산 → 메인(육체·정신·이능) → 전투 수치
-- 서버(전투 판정)와 클라이언트(상태창)가 같은 식을 쓴다. 저장 데이터(d)만 넣으면 된다.
--   출처: 종족 기본값(d.stats.race) · 레벨(영혼력) · 정수별(d.essences) · 업적(d.stats.ach) · 종족 강화(d.stats.raceEnh, 능력은 Config.RaceEnh)
-- 계산식의 숫자는 1층에서 쳐 보며 맞추는 초안이다(기획서 「스탯·성장」 탭 「계산식」).
local Shared = script.Parent
local Stats = require(Shared.Config.Stats)
local Essences = require(Shared.Config.Essences)
local EssenceEnh = require(Shared.Config.EssenceEnh)
local Races = require(Shared.Config.Races)
local Combat = require(Shared.Config.Combat)
local Progression = require(Shared.Config.Progression)
local Equipment = require(Shared.Config.Equipment)
local Curses = require(Shared.Config.Curses)
local RaceEnh = require(Shared.Config.RaceEnh)

local StatCalc = {}

-- 12-16 양손 자유 장착: 오른손("weapon" 칸)·왼손("shield" 칸)에 든 것과 드는 방식. 규칙은 Equipment.hands
function StatCalc.hands(d)
	local byUid = {}
	for _, it in d.equipment or {} do
		byUid[it.uid] = it
	end
	local eq = d.equipped or {}
	local r, l = eq.weapon and byUid[eq.weapon], eq.shield and byUid[eq.shield]
	if r and r.slot ~= "weapon" and r.slot ~= "shield" then
		r = nil
	end
	if l and l.slot ~= "weapon" and l.slot ~= "shield" then
		l = nil
	end
	return Equipment.hands(d.job, r, l)
end

-- 착용 중인 장비 목록(d.equipped = { 부위 = uid }, d.equipment = { 장비... }). 직업에 안 맞는 무기·방패는 무시
function StatCalc.equippedItems(d)
	local out = {}
	local byUid = {}
	for _, it in d.equipment or {} do
		byUid[it.uid] = it
	end
	local r, l = StatCalc.hands(d)
	if r then
		table.insert(out, r)
	end
	if l then
		table.insert(out, l)
	end
	for slot, uid in d.equipped or {} do
		local it = byUid[uid]
		if it and it.slot == slot and slot ~= "weapon" and slot ~= "shield" then
			table.insert(out, it)
		end
	end
	return out
end

-- 직업별 공격력 가중치(주 능력치 기준: 전사 근력·골강도 / 마법사 영혼력·속성 감응도 / 궁수 민첩·시야 / 도적 민첩·행운·절삭력)
StatCalc.ATK_BASE = 6
StatCalc.ATK_WEIGHTS = {
	Warrior = { str = 1.0, bone = 0.3 },
	Rogue = { str = 0.4, agi = 0.6, luck = 0.2 },
	Archer = { str = 0.4, agi = 0.6, vision = 0.4 },
	Mage = { mental = 0.8, mana = 2.0, soul = 0.1 },
}
StatCalc.BLADE_JOBS = { Warrior = true, Rogue = true } -- 절삭력이 붙는 날붙이 직업

local function add(t, id, v)
	if v ~= 0 then
		t[id] = (t[id] or 0) + v
	end
end

-- 세부 스탯 합계 + 출처 목록
-- 돌려줌: totals[id] = 값, sources[id] = { {src, name, value}, ... }
function StatCalc.totals(d, extra)
	local totals, sources = {}, {}
	local function put(id, v, src, name)
		if v == 0 or not Stats.list[id] then
			return
		end
		add(totals, id, v)
		sources[id] = sources[id] or {}
		table.insert(sources[id], { src = src, name = name, value = v })
	end
	local st = d.stats or {}
	for id, v in st.race or {} do
		put(id, v, "race", Stats.SOURCE_NAMES.race)
	end
	put("soul", Progression.levelSoul(d.level or 1), "level", Stats.SOURCE_NAMES.level)

	for _, ess in d.essences or {} do
		local e = Essences.list[ess.id]
		if e then
			local lv = ess.enh or 0 -- 정수 강화(12-16): 단계마다 +5%
			for id, v in e.statIds do
				put(id, EssenceEnh.scale(v, lv), "essence", "정수: " .. e.name .. (if lv > 0 then " +" .. lv else ""))
			end
		end
	end
	-- [설원의 피](폭군 타룬바스 정수, 원작): 냉기 감응도 수치 1.5배 — 정수로 얻은 냉기 감응도까지 합친 뒤에 곱한다
	for _, ess in d.essences or {} do
		local e = Essences.list[ess.id]
		if e and e.passive and e.passive.fx and e.passive.fx.frostBlood and (totals.sense_frost or 0) > 0 then
			local extra = totals.sense_frost * 0.5
			add(totals, "sense_frost", extra)
			sources.sense_frost = sources.sense_frost or {}
			table.insert(sources.sense_frost, { src = "essence", name = "설원의 피(×1.5)", value = extra })
			break
		end
	end
	for _, it in StatCalc.equippedItems(d) do -- 장비 옵션(세부 스탯)
		for id, v in it.opts or {} do
			put(id, v, "equip", "장비: " .. Equipment.displayName(it) .. (if (it.level or 0) > 0 then " +" .. it.level else ""))
		end
	end
	for _, key in { "ach", "raceEnh", "growth", "deep", "heredity" } do -- growth: 벨라리오스 [순환의 고리]로 쌓인 스탯 · deep: 처음 8층(심층) 영혼력 +50 · heredity: 만티코어 [유전]
		for id, v in st[key] or {} do
			put(id, v, key, Stats.SOURCE_NAMES[key])
		end
	end
	for id, v in extra or {} do -- 비약·스크롤로 잠깐 오른 스탯(서버 전투 상태가 넘겨줌)
		put(id, v, "item", Stats.SOURCE_NAMES.item)
	end
	return totals, sources
end

function StatCalc.mains(totals)
	local m = { body = 0, mind = 0, arcane = 0 }
	for id, v in totals do
		local s = Stats.list[id]
		if s then
			m[s.main] += v * s.coef
		end
	end
	return m
end

-- 종합 전투 지수: 육체 + 정신 + 이능 + 착용 장비 아이템 레벨 합 × 0.5(12-04)
function StatCalc.power(mains, itemLevel: number?): number
	return math.floor(mains.body + mains.mind + mains.arcane + (itemLevel or 0) * Equipment.POWER_ITEM_WEIGHT + 0.5)
end

-- 착용 중인 장비 아이템 레벨 합(직업이 못 쓰는 무기·방패는 빠짐)
function StatCalc.itemLevel(d): number
	local sum = 0
	for _, it in StatCalc.equippedItems(d) do
		sum += Equipment.itemLevel(it)
	end
	return sum
end

-- 흡수한 정수들의 패시브 효과 모음
function StatCalc.passives(d)
	local p = {
		trapDamage = 0, manastoneDrop = 0, bleedOnHit = nil, packHunt = nil, lowHpAtk = nil, bowPoison = nil, poisonOnHit = nil,
		backstab = 0, fearOnHit = nil, dmgTakenRed = 0, frontGuard = 0, rangedTakenRed = 0, knockImmune = false, regenMult = 0,
		slowOnHit = nil, stunOnHit = nil, grudge = 0, heroPath = nil, moving = nil, bluntDodge = false, cycleRing = nil, list = {},
		essenceDrop = 0, ironHide = false, evolvingHide = false, transcend = false, abyssEye = false, huigwang = false, devour = false,
		origin = false, primalCell = false,
		-- 12-04 겜바바 아카이브 정수 도감 반영
		retaliate = nil, chill = nil, soulVessel = false, stench = false, soulmate = nil, shortCircuit = nil, explodeScar = nil,
		motherBird = false, heredity = nil, poisonImmune = false,
	}
	for _, ess in d.essences or {} do
		local e = Essences.list[ess.id]
		local fx = e and e.passive and e.passive.fx
		if fx then
			table.insert(p.list, e.passive.name)
			p.trapDamage += fx.trapDamage or 0
			p.manastoneDrop += fx.manastoneDrop or 0
			p.bleedOnHit = fx.bleedOnHit or p.bleedOnHit
			p.packHunt = fx.packHunt or p.packHunt
			p.lowHpAtk = fx.lowHpAtk or p.lowHpAtk
			p.bowPoison = fx.bowPoison or p.bowPoison
			p.poisonOnHit = fx.poisonOnHit or p.poisonOnHit
			p.backstab += fx.backstab or 0
			p.fearOnHit = fx.fearOnHit or p.fearOnHit
			p.dmgTakenRed += fx.dmgTakenRed or 0
			p.frontGuard += fx.frontGuard or 0
			p.rangedTakenRed += fx.rangedTakenRed or 0
			p.knockImmune = p.knockImmune or fx.knockImmune == true
			p.regenMult += fx.regenMult or 0
			p.slowOnHit = fx.slowOnHit or p.slowOnHit
			p.stunOnHit = fx.stunOnHit or p.stunOnHit
			p.grudge += fx.grudge or 0
			p.heroPath = fx.heroPath or p.heroPath -- 영웅의 길(오크 히어로)
			p.moving = fx.moving or p.moving -- 추적자의 발걸음(카니바로)
			p.bluntDodge = p.bluntDodge or fx.bluntDodge == true -- 썩은 점액(프로그맨): 무기 종류가 생기면 쓴다
			p.cycleRing = fx.cycleRing or p.cycleRing -- 순환의 고리(벨라리오스): EssenceService 처치 처리에서 쓴다
			p.essenceDrop += fx.essenceDrop or 0 -- 희귀종(니바로크): 정수 드롭률 +
			p.ironHide = p.ironHide or fx.ironHide == true -- 무쇠가죽(오우거, 원작): 물리 내성 2배
			p.evolvingHide = p.evolvingHide or fx.evolvingHide == true -- 진화형 외피(볼-헤르찬, 원작)
			p.transcend = p.transcend or fx.transcend == true -- 초월(바이욘, 원작): 모든 패시브 성능 1.5배
			p.abyssEye = p.abyssEye or fx.abyssEye == true -- 심연의 눈(녹타르): 은신·환각 간파, 어둠 피해 +30%
			p.huigwang = p.huigwang or fx.huigwang == true -- 회광반조(스닉투라, 원작)
			p.devour = p.devour or fx.devour == true -- 원죄 포식(길티고스, 원작)
			p.origin = p.origin or fx.origin == true -- 기원(스톰거쉬, 원작): 바닷물에 닿으면 재생 상승
			p.unholy = p.unholy or fx.unholy == true -- 부정한 자(캠보르미어, 원작): 정수 최대치 −1, 모든 정수 액티브 1.5배
			p.chivalry = p.chivalry or fx.chivalry == true -- 기사도(종말의 기사, 원작): 쓰러질 피해를 한 번 버틴다(장비 단계 전엔 장비 파괴 없이)
			p.soulPact = p.soulPact or fx.soulPact == true -- 영혼의 계약(하우시엘, 원작): 즉시 8레벨, 경험치 습득 불가
			p.oneEye = p.oneEye or fx.oneEye == true -- 외눈박이(헤르쟈, 원작): 보이지 않는 것을 본다
			p.refuseRest = p.refuseRest or fx.refuseRest == true -- 영면을 거부하는 자(발란티스, 원작)
			p.preservative = p.preservative or fx.preservative == true -- 방부제(본 나이트, 원작): 독·출혈·부패 절반
			p.primalCell = p.primalCell or fx.primalCell == true -- 태초의 세포(심해 거인, 원작): 변신 스킬 소모 절반·효과 1.5배
			p.retaliate = fx.retaliate or p.retaliate -- 확률적 보복(가챠본, 원작): 피해 무시 + 반사
			p.chill = fx.chill or p.chill -- 오한(예티, 원작): 모든 공격에 냉기 추가 피해 + 냉기 취약
			p.soulVessel = p.soulVessel or fx.soulVessel == true -- 영혼의 함(리치, 원작 이름)
			p.stench = p.stench or fx.stench == true -- 악취(구아노 씨 서펜트, 원작): 지속 피해 2배
			p.soulmate = fx.soulmate or p.soulmate -- 단짝(라망시스, 원작): 나와 곁의 한 명에게 축복
			p.shortCircuit = fx.shortCircuit or p.shortCircuit -- 합선지대(기가제르오스, 원작)
			p.explodeScar = fx.explodeScar or p.explodeScar -- 폭발의 상흔(베르타스, 원작): 같은 곳 두 번이면 폭발
			p.motherBird = p.motherBird or fx.motherBird == true -- 어미새(인면조, 원작): 소환수가 사라지면 영혼력·쿨 환급
			p.heredity = fx.heredity or p.heredity -- 유전(만티코어, 원작): 마석을 먹으면 영구 스탯
			p.poisonImmune = p.poisonImmune or fx.poisonImmune == true -- 만독지체(스닉투라, 원작): 독 면역
		end
	end
	if p.transcend then -- [초월](꺼둠, 원작): 다른 패시브 수치를 1.5배로
		local K = 1.5
		for _, key in { "dmgTakenRed", "rangedTakenRed", "backstab", "frontGuard", "regenMult", "manastoneDrop", "grudge", "essenceDrop" } do
			p[key] *= K
		end
		local function scaled(t, keys)
			if not t then
				return nil
			end
			local c = table.clone(t)
			for _, k in keys do
				if type(c[k]) == "number" then
					c[k] *= K
				end
			end
			return c
		end
		p.lowHpAtk = scaled(p.lowHpAtk, { "atk" })
		p.packHunt = scaled(p.packHunt, { "atk" })
		p.poisonOnHit = scaled(p.poisonOnHit, { "chance" })
		p.bleedOnHit = scaled(p.bleedOnHit, { "chance" })
		p.fearOnHit = scaled(p.fearOnHit, { "chance" })
		p.stunOnHit = scaled(p.stunOnHit, { "chance" })
		p.slowOnHit = scaled(p.slowOnHit, { "chance" })
	end
	return p
end

local function clamp(v, lo, hi)
	return math.clamp(v, lo, hi)
end

-- 감소율: 양수면 r/(r+k), 음수면 받는 피해가 늘어남
local function reduction(r: number, k: number, cap: number): number
	if r >= 0 then
		return math.min(cap, r / (r + k))
	end
	return math.max(-0.5, r / k)
end

-- 전투 수치(서버가 전투에 쓰고, 상태창도 같은 값을 보여 줌)
function StatCalc.derive(d, extra)
	local totals, sources = StatCalc.totals(d, extra)
	local mains = StatCalc.mains(totals)
	local function v(id)
		return totals[id] or 0
	end
	local job = if (d.job or "") == "" then Combat.JOB_MOD.None else (Combat.JOB_MOD[d.job] or Combat.JOB_MOD.Warrior)
	local race = Races.list[d.race or ""]
	local b = race and race.bonus or {}
	local restoreMult = 1 + v("restore") / 100

	-- 공격력: 직업 가중치 × 세부 스탯 (근력은 근질량 %·종족 근력 보정 적용)
	local strEff = v("str") * (1 + v("muscle") / 100) * (1 + (b.strength or 0))
	local atk = StatCalc.ATK_BASE
	for id, w in StatCalc.ATK_WEIGHTS[d.job or ""] or StatCalc.ATK_WEIGHTS.Warrior do
		atk += w * (if id == "str" then strEff else v(id))
	end
	-- 장비 기본 능력치(공격력·방어력·체력·이동·회피·막기)
	local gear = { atk = 0, def = 0, hp = 0, move = 0, dodge = 0, block = 0, speed = 1, reach = 1, kind = nil :: string?, kindL = nil :: string?, grip = "none", mage = false }
	local handR, handL, grip = StatCalc.hands(d)
	local G = Equipment.GRIP
	gear.grip = grip -- 12-16 드는 방식(두 손·쌍수·무기+방패·방패만) — 동작과 역할이 갈린다
	gear.mage = d.job == "Mage" -- 12-18 저녁: 마법사는 드는 방식별 최종 피해(Equipment.MAGE_GRIP)
	for _, it in StatCalc.equippedItems(d) do
		local s = Equipment.statsOf(it)
		local atk, def = s.atk, s.def
		if it == handR and grip == "solo" then
			atk *= G.SOLO -- 근접 무기 한 자루만(왼손 빔): 한 방이 세다(12-16 사용자: 모션은 한 손, 보너스는 유지)
		elseif it == handL and grip == "dual" then
			atk *= G.DUAL_OFF -- 쌍수 왼손 무기는 힘이 덜 실린다(대신 빨리 친다)
		elseif grip == "s1" or grip == "s2" then
			if it == handL then
				atk = Equipment.shieldAtk(it) -- 방패로 친다
			elseif it == handR then
				atk = Equipment.shieldAtk(it) * G.SHIELD_SECOND
				def *= G.SHIELD_SECOND
			end
		end
		gear.atk += atk
		gear.def += def
		gear.hp += s.hp
		gear.move += s.move
		gear.dodge += s.dodge
		gear.block = math.max(gear.block, s.block)
	end
	if handR and handR.slot == "weapon" then
		local w = Equipment.WEAPONS[handR.kind]
		gear.speed = w and w.speed or 1
		gear.swing = w and w.swing or 1 -- 평타 한 방 배수(무기마다 다른 빠르기를 맞춤)
		gear.reach = w and w.reach or 1
		gear.kind = handR.kind -- 기본 공격 모양(창·철퇴·장검·단검)
		if grip == "dual" and handL then
			local wl = Equipment.WEAPONS[handL.kind]
			gear.kindL = handL.kind
			gear.speed = (gear.speed + (wl and wl.speed or 1)) / 2 * G.DUAL_SPEED
			gear.swing = (gear.swing + (wl and wl.swing or 1)) / 2
		end
	elseif grip == "s1" or grip == "s2" then
		gear.kind = "shield"
		gear.speed = Equipment.SHIELD_WEAPON.speed
		gear.reach = Equipment.SHIELD_WEAPON.reach
	end
	-- 종족 강화(12-10): 바바리안 「무구의 혼」 장비 기본 능력치 +, 드워프 「장비 룬」(룬을 새긴 장비를 끼고 있을 때)
	local rfx = RaceEnh.fx(d)
	if rfx.gear then
		gear.atk *= 1 + rfx.gear
		gear.def *= 1 + rfx.gear
		gear.hp *= 1 + rfx.gear
	end
	local rune = { atk = 0, def = 0, hp = 0 }
	if rfx.runes and d.raceEnh and d.raceEnh.runes then
		local n = 0
		for _, it in StatCalc.equippedItems(d) do
			local r = RaceEnh.RUNES[d.raceEnh.runes[it.uid] or ""]
			if r and n < rfx.runes then
				n += 1
				rune.atk += r.atk or 0
				rune.def += r.def or 0
				rune.hp += r.hp or 0
			end
		end
	end
	atk = math.max(1, (atk + gear.atk) * (1 + rune.atk))
	-- 착용한 넘버스 고유 효과(fx) 모음: 숫자는 더하고 나머지는 켬(12-04)
	local nfx = {}
	for _, it in StatCalc.equippedItems(d) do
		local n = it.numbers and Equipment.NUMBERS_BY_NO[it.numbers]
		for k, val in n and n.fx or {} do
			if type(val) == "number" then
				nfx[k] = (nfx[k] or 0) + val
			else
				nfx[k] = val
			end
		end
	end
	-- 가방 무게(근력 연동)
	local carried = Equipment.carried(d)
	local carryCap = Equipment.capacity(v("str"))
	local weightMult = Equipment.weightSpeed(carried, carryCap)

	local elemMult = {}
	for _, e in Stats.ELEMENTS do
		elemMult[e] = math.max(0.1, (1 + (v("sense_" .. e) + v("senseAll")) / 100) * (1 + (b.elementalDamage or 0)))
	end
	local elemRes = {}
	for _, e in Stats.RES_ELEMENTS do
		elemRes[e] = reduction(v("res_" .. e) + v("resAll"), 100, 0.8)
	end

	local soulMax = math.max(10, (50 + v("soul")) * job.soul * (1 + (b.soulPower or 0)))
	local maxHp = (math.max(20, (40 + mains.body * 0.8) * job.hp * (1 + (b.maxHp or 0))) + gear.hp) * (1 + rune.hp) -- 육체 평균 190 → 전사 약 240
	-- 저주 흔적(12-10): 1개당 공격력 −1% · 받는 피해 +1%, 15개 이상 「잠식」 최대 체력 −15%(신전에서 정화)
	local curseStacks = (d.curse and d.curse.stacks) or 0
	local curseAtk, curseTaken, curseHp = Curses.effect(curseStacks)
	atk *= curseAtk
	maxHp *= curseHp
	local magicRes = v("magicRes")
	local passives = StatCalc.passives(d)
	local physResRaw = v("physRes") * (if passives.ironHide then 2 else 1) -- 무쇠가죽(원작): 물리 내성 수치 2배

	return {
		totals = totals, sources = sources, mains = mains,
		power = StatCalc.power(mains, StatCalc.itemLevel(d)),
		itemLevel = StatCalc.itemLevel(d),
		passives = passives,

		maxHp = maxHp,
		atk = atk,
		def = (math.max(0, (v("bone") * 0.6 + v("weight") * 0.15) * job.def * (1 + (b.defense or 0))) + gear.def) * (1 + rune.def), -- 평균 약 9 + 장비
		gear = gear, -- 장비 기본 능력치 합(막기·무기 속도·사거리)
		physRes = reduction(physResRaw, 150, 0.75), -- 받는 물리 피해 감소율
		physResRaw = physResRaw, -- 진화형 외피 문턱용
		magicResPct = reduction(magicRes, 150, 0.75), -- 받는 마법 피해 감소율
		statusRes = reduction(magicRes, 200, 0.8), -- 상태 이상 지속 감소율
		ccImmune = magicRes >= 400, -- 문턱: 항마력 400 이상 제압 면역
		poisonHalf = v("res_poison") >= 100, -- 문턱: 독 내성 100 이상 중독(상)→(하)
		elemMult = elemMult,
		elemRes = elemRes,
		manaMult = math.max(0.1, 1 + v("mana") / 100), -- 속성 없는 마법(마력탄 등)
		bladeMult = if StatCalc.BLADE_JOBS[d.job or ""] then math.max(0.5, 1 + v("cutting") * 0.005) else 1,
		lowHpAtk = math.max(0, v("fight") * 0.003), -- 체력 30% 이하일 때 공격력 +

		soulMax = soulMax,
		soulRegen = soulMax * 0.04 * (1 + v("soulRegen") / 50) * restoreMult, -- 초당
		staminaMax = math.max(20, 60 + v("vigor") * 2 + v("endurance")) * 2, -- 12-16 밤 사용자 「기력이 2배는 적은 느낌」 → 최대치만 2배(소모·재생은 그대로)
		staminaRegen = math.max(5, 15 + v("endurance") * 0.7) * (1 + (nfx.staminaRegen or 0)), -- 초당(조난자의 기력 반지 +30%)
		regenCombat = math.max(0, v("regen") * 0.1) * restoreMult, -- 초당 체력(전투 중에도)
		regenIdle = 0.015 * restoreMult, -- 전투 밖 최대 체력 비율(초당)
		restoreMult = restoreMult,

		moveSpeed = 17 * clamp(1 + (v("agi") - 10) * 0.004, 0.75, 1.5) * (1 + (b.moveSpeed or 0)) * (1 + gear.move) * weightMult, -- 무게가 넘치면 느려짐 · 12-12: 기본 16 → 13(사용자 「속도 좀 낮추자」, 달리기 동작이 덜 미끄러지게) → 12-12 밤 15(「이동 속도 답답」, 달리기 동작 재생 상한을 올려 발이 안 미끄러지게)
		numbersFx = nfx,
		weight = carried,
		weightCap = carryCap,
		attackSpeed = clamp(1 + (v("agi") - 10) * 0.003, 0.7, 1.6), -- 기본 공격 간격을 이것으로 나눔
		crit = clamp(job.crit + v("luck") * 0.0015 + v("flex") * 0.0005, 0, 0.75),
		critDmg = 1.5,
		critArmorPen = b.critArmorPen or 0,
		armorPen = rfx.armorPen or 0, -- 인간 「오러」: 물리 공격이 적 방어력 일부를 무시(12-10)
		curseStacks = curseStacks, -- 저주 흔적 수(12-10)
		curseTaken = curseTaken, -- 저주 흔적: 받는 피해 +(CombatService.damagePlayer)
		raceFx = rfx, -- 종족 강화 능력 모음(도발·영혼수·정령 등은 서버가 읽음)
		dodgeChance = clamp(v("flex") * 0.0008 + v("vision") * 0.0005 + gear.dodge, 0, 0.3), -- 맞을 때 자동 회피(경갑 +)
		dodgeDist = 15 * clamp(1 + (v("flex") - 10) * 0.01, 0.6, 1.8), -- 구르기 거리
		iframes = 0.3 * clamp(1 + (v("perception") - 10) * 0.01, 0.5, 2), -- 구르기 무적 시간
		staggerRes = reduction(v("pain"), 50, 0.8),
		knockbackRes = reduction(v("weight"), 50, 0.8),
		jumpPower = 47 * clamp(1 + (v("jump") - 10) * 0.0075, 0.7, 1.7), -- 12-12: 예전(50·1%·2배)과 낮춘 값(44·0.5%·1.45배)의 중간(사용자 「답답하다, 그 사이값으로」) — 도약 75 기준 82.5 / 58 → 70
		rangeMult = clamp(1 + (v("sight") - 10) * 0.005, 0.8, 1.5),
		dropMult = math.max(0.5, 1 + v("luck") * 0.005), -- 드롭률 배수(행운)
		manastoneGain = b.manastoneGain or 0,
	}
end

return StatCalc
