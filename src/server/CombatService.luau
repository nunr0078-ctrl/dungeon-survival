-- 전투 서버: 입력 검증, 기본 공격·회피·스킬 실행, 자원(영혼력·기력) 관리, 플레이어 피해 처리
-- 클라이언트는 「무엇을 눌렀는지」만 보내고, 판정·피해·쿨타임은 전부 여기서 계산한다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local MonsterLevels = require(ReplicatedStorage.Shared.Config.MonsterLevels)
local BowCarry = require(ReplicatedStorage.Shared.BowCarry)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Essences = require(ReplicatedStorage.Shared.Config.Essences)
local EssenceEnh = require(ReplicatedStorage.Shared.Config.EssenceEnh)
local StatCalc = require(ReplicatedStorage.Shared.StatCalc)
local Consumables = require(ReplicatedStorage.Shared.Config.Consumables)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local RaceEnh = require(ReplicatedStorage.Shared.Config.RaceEnh)
local PlayerData = require(script.Parent.PlayerData)
local PartyService = require(script.Parent.PartyService)
local AchievementService = require(script.Parent.AchievementService)
local QuestService = require(script.Parent.QuestService)
local MonsterService = require(script.Parent.MonsterService)
local SkillsFactory = require(script.Parent.Skills)
local EssenceSkillsFactory = require(script.Parent.EssenceSkills)

local CombatService = {}
CombatService.statOverride = nil :: ((Player, any) -> ())? -- 필드 효과가 전투 수치를 바꿀 때(refreshStats 끝에서 부름)
CombatService.statOverrides = {} :: { (Player, any) -> () } -- 여러 층의 필드 효과(5층 「잿불낙인」·「지박령」 등). 위 statOverride 와 함께 차례로 부름
CombatService.skillListeners = {} :: { (Player, string) -> () } -- 스킬(직업·정수)을 실제로 쓴 뒤 부름(5층 균열 피아닐 [재의 낙인] 등)
CombatService.raceImpl = {} :: { [string]: (any) -> any } -- 종족 액티브(RC_, 12-10): RaceEnhService 가 채운다
local states: { [Player]: any } = {}
local api = {} -- 스킬 구현에 넘기는 도구 모음(아래에서 채움). 정수 패시브가 hitMonster 에서 쓰므로 먼저 선언
local skillImpl: { [string]: (any) -> any }
local essenceImpl: { [string]: (any) -> any }
local fxFolder: Folder

---------------------------------------------------------------- 도우미
local function finiteVec(v: any): boolean
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e5
end

local function cleanDir(v: any): Vector3?
	if finiteVec(v) and v.Magnitude > 0.01 then
		return v.Unit
	end
	return nil
end

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 0.001 then f.Unit else Vector3.new(0, 0, -1)
end

local function flatDist(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function getChar(player: Player)
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if ch and hum and root and hum.Health > 0 then
		return ch, hum, root
	end
	return nil, nil, nil
end

local function modeCfg()
	return Combat.mode(Combat.currentModeName())
end

local function getState(player: Player)
	local st = states[player]
	if not st then
		st = {
			cds = {}, combo = 0, lastBasic = 0, nextBasic = 0, nextDodge = 0,
			iframesUntil = 0, drUntil = 0, dr = 0, poisonUntil = 0, smokedUntil = 0,
			lastHurt = 0, lastStaminaUse = 0, soul = 0, stamina = 0, stats = nil,
			rootUntil = 0, slowUntil = 0, slowMult = 1, pPoison = nil, nextPoisonTick = 0, pBleed = nil, nextBleedTick = 0,
			sprinting = false, exhaustedUntil = 0, atkBuffUntil = 0, atkBuff = 0, healUntil = 0, healPerSec = 0,
			-- 직업 스킬 상태: 막기(패링), 반사, 추가 피해 감소(전열 정비·불굴), 배운 패시브 랭크
			blockUntil = 0, blockStart = 0, blockAwaken = false, reflectUntil = 0, reflect = 0,
			rallyUntil = 0, rallyDr = 0, unyieldUntil = 0, unyieldAwaken = false, lastStandCd = 0,
			jobPassives = {},
			-- 마법사: 보호막, 공짜 시전(마력 과부하·영혼 순환 각성), 점멸 충전
			shield = 0, shieldUntil = 0, shieldAwaken = false, shieldPart = nil, castCount = 0, freeCast = false, freeUntil = 0, soulCycleCd = 0,
			charges = {},
			-- 궁수: 이동속도 버프(후방 도약), 다음 공격 치명타(사냥꾼의 발걸음 각성), 덫
			speedBuffUntil = 0, speedBuff = 0, nextCrit = false, traps = {},
			-- 도적: 은신, 등 뒤 치명(그림자 습격 각성), 빠른 손 각성, 독 최대 중첩
			stealthUntil = 0, stealthAwaken = false, stealthSaved = nil, stealthToken = nil,
			backCritUntil = 0, qhUntil = 0, poisonMax = 3,
			stunUntil = 0, -- 기절·경직: 못 움직이고 공격·스킬·구르기 불가
			downedUntil = 0, -- 쓰러짐(던전 판 안): 못 움직이고 몬스터가 노리지 않음, 피해·회복 없음
		}
		states[player] = st
	end
	return st
end

local function toPlayer(player: Player, evt)
	Remotes.CombatEvent:FireClient(player, evt)
end

local function toAll(evt)
	Remotes.CombatEvent:FireAllClients(evt)
end

local function notify(player: Player, text: string)
	toPlayer(player, { t = "note", text = text })
end

---------------------------------------------------------------- 스탯·자원
local function syncResources(player: Player, st)
	player:SetAttribute("Soul", math.floor(st.soul))
	player:SetAttribute("Stamina", math.floor(st.stamina))
end

-- 벨라리오스 [용의 보주](원작): 반경 안 다른 사람의 자원 소모량 배수
local function curseOf(st, now: number): number
	return if st.costCurseUntil and now < st.costCurseUntil then st.costCurse or 1 else 1
end

local function refreshStats(player: Player, fillUp: boolean?)
	local d = PlayerData.get(player)
	if not d or d.race == "" then -- 12-16 밤: 직업이 없어도(전직 전) 수치를 만든다 — 달리기·구르기에 기력이 필요(사용자 「직업 없이도 달리기·구르기」)
		return
	end
	local st = getState(player)
	local old = st.stats
	-- 비약·스크롤 일시 스탯(끝난 건 정리)
	local extra, now0 = {}, os.clock()
	for i = #(st.itemBuffs or {}), 1, -1 do
		local b = st.itemBuffs[i]
		if now0 >= b.untilT then
			table.remove(st.itemBuffs, i)
		elseif b.stat then
			extra[b.stat] = (extra[b.stat] or 0) + b.value
		end
	end
	st.stats = StatCalc.derive(d, extra) -- 세부 스탯(종족·레벨·정수·업적·종족 강화) → 전투 수치
	-- 12-19 사용자 「직업 바꾸고 빈손이면 바로 스킬·평타 안 써지게」: 손에 든 게 없으면 화면도 알게 속성으로
	player:SetAttribute("Unarmed", (st.stats.gear and st.stats.gear.grip or "none") == "none")
	-- 배운 직업 패시브 랭크(강철 피부·최후의 저항 등) — 전투 계산에서 바로 읽는다
	local jp = {}
	local job = Jobs.list[d.job]
	for _, s in job and job.skills or {} do
		if s.kind == "passive" and (d.skills[s.id] or 0) > 0 then
			jp[s.id] = d.skills[s.id]
		end
	end
	st.jobPassives = jp
	-- 수치를 바꾸는 직업 패시브
	local s = st.stats
	if jp.A_HawkEye then -- 매의 눈: 사거리 +4%·치명타 +2%(랭크당), 각성 치명타 피해 +30%
		s.rangeMult *= 1 + 0.04 * jp.A_HawkEye
		s.crit = math.min(0.9, s.crit + 0.02 * jp.A_HawkEye)
		if jp.A_HawkEye >= 5 then
			s.critDmg += 0.3
		end
	end
	for _, b in st.itemBuffs or {} do -- 스크롤: 기력 소모 감소·기력 재생 증가
		if b.effect == "staminaRegen" then
			s.staminaRegen *= b.value
		end
	end
	if jp.A_Stride then -- 사냥꾼의 발걸음: 이동속도 랭크당 +2%
		s.moveSpeed *= 1 + 0.02 * jp.A_Stride
	end
	if jp.R_QuickHands then -- 빠른 손: 공격 속도 랭크당 +3% (회피 쿨은 doDodge 에서)
		s.attackSpeed *= 1 + 0.03 * jp.R_QuickHands
	end
	s.costMult = 1 -- 소모 값 배수(5층 「잿불낙인」 1.5)
	s.staminaCost = 1 -- 기력 소모 배수(상급 지구력 보조 스크롤 0.7)
	for _, b in st.itemBuffs or {} do
		if b.effect == "staminaCost" then
			s.staminaCost *= b.value
		end
	end
	if CombatService.statOverride then -- 필드 효과(4층 히든 필드 「균형의 수호자」·「역천」 등)
		CombatService.statOverride(player, s)
	end
	for _, fn in CombatService.statOverrides do
		fn(player, s)
	end
	player:SetAttribute("AbyssEye", if s.passives.abyssEye then true else nil) -- [심연의 눈]: 클라이언트가 숨은 몬스터를 보이고 환각을 건너뛴다

	local mode = modeCfg()
	local staminaMax = if mode.stamina > 0 then st.stats.staminaMax else 0
	st.staminaMax = staminaMax
	player:SetAttribute("SoulMax", math.floor(st.stats.soulMax))
	player:SetAttribute("WeightCap", math.floor(st.stats.weightCap or 0)) -- 가방 무게 한도(근력 연동)
	player:SetAttribute("Weight", st.stats.weight or 0)
	player:SetAttribute("StaminaMax", math.floor(staminaMax))
	if fillUp or not old then
		st.soul = st.stats.soulMax
		st.stamina = staminaMax
	else
		st.soul = math.min(st.soul, st.stats.soulMax)
		st.stamina = math.min(st.stamina, staminaMax)
	end
	syncResources(player, st)

	local _, hum = getChar(player)
	if hum then
		local ratio = if fillUp or hum.MaxHealth <= 0 then 1 else hum.Health / hum.MaxHealth
		hum.MaxHealth = st.stats.maxHp
		hum.Health = st.stats.maxHp * ratio
		hum.WalkSpeed = st.stats.moveSpeed
		hum.UseJumpPower = true
		hum.JumpPower = st.stats.jumpPower
	end
end

local function hookPlayer(player: Player)
	getState(player)
	local function onChar(char: Model)
		char:WaitForChild("Humanoid")
		-- ForceField(스폰 보호막)가 있으면 회피 연출이 이상하므로 지운다
		-- 로블록스 기본 「Health」 스크립트(초당 최대 체력 1% 회복)도 지운다: 회복은 전투 코드(자연 재생·전투 밖 회복)가 맡는다.
		-- 남겨 두면 원귀의 협곡(치유·재생 봉인)·빙하의 눈(재생 역적용) 같은 필드 효과를 뚫고 몰래 회복된다(12-03 발견)
		local function strip(c: Instance)
			if c:IsA("ForceField") or (c:IsA("Script") and c.Name == "Health") then
				c:Destroy()
			end
		end
		for _, c in char:GetChildren() do
			strip(c)
		end
		char.ChildAdded:Connect(strip)
		refreshStats(player, true)
	end
	player.CharacterAdded:Connect(onChar)
	if player.Character then
		task.spawn(onChar, player.Character)
	end
	for _, attr in { "Level", "Job", "Race", "StatsRev", "Rebirth" } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			refreshStats(player, false)
		end)
	end
	if player:GetAttribute("DataLoaded") then
		refreshStats(player, true)
	else
		player:GetAttributeChangedSignal("DataLoaded"):Connect(function()
			refreshStats(player, true)
		end)
	end
end

local function regenLoop()
	local last = os.clock()
	while true do
		task.wait(0.1)
		local now = os.clock()
		local dt = now - last
		last = now
		local mode = modeCfg()
		for player, st in states do
			if st.stats and player.Parent then
				local _, hum = getChar(player)
				if hum then
					-- 영혼력 재생은 총량에 비례(+영혼 재생력·수복력), 방식별 기본 속도 차이는 유지
					local sru = st.stats.numbersFx and st.stats.numbersFx.soulRegenUnhurt -- 순환의 보주: 다치지 않은 동안(3초) 영혼력 회복 2배
					local sm = if sru and now - st.lastHurt > 3 then 1 + sru else 1
					st.soul = math.min(st.stats.soulMax, st.soul + st.stats.soulRegen * sm * (mode.soulRegen / 2.5) * dt)
					local stMax = st.staminaMax or 0
					if stMax > 0 and now - st.lastStaminaUse >= mode.staminaDelay and now >= st.exhaustedUntil then
						st.stamina = math.min(stMax, st.stamina + st.stats.staminaRegen * (mode.staminaRegen / 22) * dt)
					end
					-- 달리기: 움직이는 동안 기력을 쓰며 빨라짐 (기력이 바닥나면 보통 속도)
					local speedMult = 1
					local sprintOn = false
					if st.sprinting and hum.MoveDirection.Magnitude > 0.1 then
						if mode.sprintDrain <= 0 then
							speedMult = mode.sprintMult
							sprintOn = true
						elseif st.stamina >= 1 and now >= st.exhaustedUntil then
							speedMult = mode.sprintMult
							sprintOn = true
							st.stamina = math.max(0, st.stamina - mode.sprintDrain * (st.stats.staminaCost or 1) * dt)
							st.lastStaminaUse = now
							CombatService.afterStaminaUse(player, st)
						end
					end
					if (player:GetAttribute("Sprinting") == true) ~= sprintOn then -- 12-14: 전력 질주 동작(Locomotion sprint_f)을 이걸로 튼다
						player:SetAttribute("Sprinting", sprintOn)
						if sprintOn then
							QuestService.progress(player, "sprint") -- 12-16 튜토리얼: 달리기
						end
					end
					-- 몬스터가 건 상태 이상: 묶임·둔화·중독
					if now < st.speedBuffUntil then
						speedMult *= 1 + st.speedBuff
					end
					if now < st.stealthUntil then
						if (st.stealthSpeed or 0) > 0 then -- 도적 은신·분신: 빨라짐
							speedMult *= 1 + st.stealthSpeed
						elseif not st.stealthAwaken then -- 정수 은신: 느려진다(각성·noSlow 면 그대로)
							speedMult *= 0.75
						end
					end
					if now < (st.painUntil or 0) then -- 회복 물약 고통(바르면 아프다, 원작)
						speedMult *= Consumables.PAIN_SLOW
					end
					do -- 12-12 밤: 뒷걸음질(몸은 앞, 움직임은 뒤)은 조금 느리게 — 뒷걸음 동작과 발이 맞고 자연스럽다
						local md = hum.MoveDirection
						local rootP = hum.RootPart
						if rootP and md.Magnitude > 0.1 then
							local lk = rootP.CFrame.LookVector
							if (md.X * lk.X + md.Z * lk.Z) < -0.3 then
								speedMult *= 0.85
							end
						end
					end
					if st.drawAt then -- 궁수가 시위를 당기는 중: 천천히 걸음. 기절·무기 바꿈·너무 오래면 그만둠
						speedMult = math.min(speedMult, 1) * Combat.CHARGE.walk
						if now < st.stunUntil or (st.stats.gear and st.stats.gear.kind) ~= "bow" or now - st.drawAt > 20 then
							st.drawAt = nil
							toAll({ t = "draw", who = player, off = true })
						end
					end
					if now < (st.castHoldUntil or 0) then -- 스킬 준비 동작 중(12-12)
						speedMult *= 0.12
					end
					if now < st.rootUntil or now < st.stunUntil then
						speedMult = 0
					elseif now < st.slowUntil then
						speedMult *= st.slowMult
					end
					hum.WalkSpeed = st.stats.moveSpeed * speedMult
					do -- 12-18 몸에 붙는 상태 이상 표시: 캐릭터 속성 Status("stun,poison" 처럼 — 몬스터와 같은 이름) → 클라이언트 StatusFx
						local parts = {}
						local feared = now < (st.fearUntil or 0)
						local charmed = now < (st.charmUntil or 0)
						if now < st.stunUntil and now >= st.downedUntil and not feared and not charmed then -- 쓰러진 동안은 기절 별을 안 띄움(엎드린 몸 위 허공에 떠 보였다, 12-25)
							table.insert(parts, "stun")
						end
						if feared then
							table.insert(parts, "fear")
						end
						if charmed then
							table.insert(parts, "charm")
						end
						if now < st.rootUntil then
							table.insert(parts, "root")
						end
						if now < st.slowUntil then
							table.insert(parts, "slow")
						end
						if st.pPoison and now < st.pPoison.untilT then
							table.insert(parts, "poison")
						end
						if st.pBleed and now < st.pBleed.untilT then
							table.insert(parts, "bleed")
						end
						local key = table.concat(parts, ",")
						local chm = hum.Parent
						if chm and chm:GetAttribute("Status") ~= key then
							chm:SetAttribute("Status", key)
						end
					end
					local pb = st.pBleed -- 출혈(짐승의 소굴 늑대·샤벨타이거·웨어울프)
					if pb and (now < st.downedUntil or now >= pb.untilT) then
						st.pBleed = nil
					elseif pb and now >= st.nextBleedTick then
						st.nextBleedTick = now + 0.5
						local a = math.max(1, math.floor(pb.dps * 0.5 + 0.5))
						CombatService.loseHp(player, hum, a)
						st.lastHurt = now
						local _, _, root = getChar(player)
						if root then
							toPlayer(player, { t = "bled", a = a, pos = root.Position + Vector3.new(0, 3, 0) })
						end
					end
					local pp = st.pPoison
					if pp and now < st.downedUntil then
						st.pPoison = nil
						pp = nil
					end
					if pp then
						if now >= pp.untilT then
							st.pPoison = nil
						elseif now >= st.nextPoisonTick then
							st.nextPoisonTick = now + 0.5
							local a = math.max(1, math.floor(pp.dps * 0.5 + 0.5))
							CombatService.loseHp(player, hum, a)
							st.lastHurt = now
							local _, _, root = getChar(player)
							if root then
								toPlayer(player, { t = "poisoned", a = a, pos = root.Position + Vector3.new(0, 3, 0) })
							end
						end
					end
					-- [회광반조] 동안 근처(20m)에 적이 있으면 초당 0.5%씩 준다
					if now < (st.huigwangUntil or 0) and now >= (st.huigwangTick or 0) then
						st.huigwangTick = now + 0.5
						local _, _, hr = getChar(player)
						if hr then
							for _, m in MonsterService.active do
								if not m.dead and (m.root.Position - hr.Position).Magnitude <= 20 then
									CombatService.loseHp(player, hum, hum.MaxHealth * 0.0025)
									break
								end
							end
						end
					end
					-- [합선지대](기가제르오스 정수, 원작: 범위 내 영혼력 지속 감소·전격 속성) → 주변 적에게 1초마다 번개 피해, 그동안 내 영혼력이 줄어든다(설계)
					local scp = st.stats.passives.shortCircuit
					if scp and now >= (st.scTick or 0) and now >= st.downedUntil then
						st.scTick = now + 1
						local _, _, sr = getChar(player)
						if sr then
							local hitList = {}
							for _, m in MonsterService.active do
								if not m.dead and not m.def.dummy and (m.root.Position - sr.Position).Magnitude <= scp.r then
									table.insert(hitList, m)
								end
							end
							for _, m in hitList do
								local em = m.def.elemMult
								MonsterService.damage(m, st.stats.atk * scp.ratio * (em and em.lightning or 1), player, false)
								if m.dead then
									CombatService.onKill(player, st, m)
								end
							end
							if #hitList > 0 then
								st.soul = math.max(0, st.soul - st.stats.soulMax * scp.drain)
							end
						end
					end
					-- 체력 재생: 자연 재생력(전투 중에도) + 전투 밖(6초 안 맞으면) 최대 체력 비율 + 회복 효과(포식 등)
					if hum.Health < hum.MaxHealth and now >= st.downedUntil then
						local heal = st.stats.regenCombat
						if now - st.lastHurt > 6 then
							heal += hum.MaxHealth * st.stats.regenIdle
						end
						heal *= 1 + st.stats.passives.regenMult -- 정수 패시브 「육체보존」(데스핀드)
						if st.stats.passives.origin then -- [기원](스톰거쉬 정수, 원작): 바닷물에 닿아 있으면 재생이 오르고, 오래일수록 더(최대 3배, 설계)
							local wet = hum:GetState() == Enum.HumanoidStateType.Swimming
								or player:GetAttribute("Floor6Island") == "ATLANTE" or player:GetAttribute("Floor6Island") == "RUINS"
							if wet then
								st.originSince = st.originSince or now
								heal *= 1 + math.min(2, (now - st.originSince) / 30)
							else
								st.originSince = nil
							end
						end
						if now < st.healUntil then
							heal += st.healPerSec
						end
						if heal < 0 then -- 회복이 거꾸로(불멸의 땅 [기회박탈] 등)
							CombatService.loseHp(player, hum, -heal * dt)
						else
							hum.Health = math.min(hum.MaxHealth, hum.Health + heal * dt)
						end
					end
					syncResources(player, st)
				end
				if (mode.stamina > 0) ~= ((st.staminaMax or 0) > 0) then
					refreshStats(player, false) -- 자원 방식을 바꿨을 때
				end
			end
		end
	end
end

---------------------------------------------------------------- 적 찾기·피해
-- 12-11 PvP(하드 던전): 다른 탐험가도 대상 — PvPService 가 몬스터처럼 생긴 대리(isPlayer)를 준다
--   hitOwner = 지금 공격(기본 공격·스킬의 동기 부분)을 하는 사람, basicOwner = 기본 공격 중인 사람(PvP 피해 100%, 나머지 70%)
CombatService.pvpTargets = nil :: ((Player?) -> { any })?
CombatService.pvpStatus = nil :: ((any, string, number?, number?) -> ())?
local hitOwner: Player? = nil
local basicOwner: Player? = nil
local NO_TARGETS = {}
local function pvpList(owner: Player?): { any }
	local f = CombatService.pvpTargets
	return if f and owner then f(owner) else NO_TARGETS
end
function CombatService.isBasicHit(player: Player): boolean
	return basicOwner == player
end

local function monstersInRadius(pos: Vector3, radius: number)
	local list = {}
	local function try(rec)
		if not rec.dead and math.abs(rec.root.Position.Y - pos.Y) < 14 then
			if flatDist(pos, rec.root.Position) - rec.def.radius <= radius then
				table.insert(list, rec)
			end
		end
	end
	for _, rec in MonsterService.active do
		try(rec)
	end
	for _, rec in pvpList(hitOwner) do
		try(rec)
	end
	return list
end

local function monstersInCone(pos: Vector3, look: Vector3, range: number, halfAngleDeg: number)
	local cosLimit = math.cos(math.rad(halfAngleDeg))
	local list = {}
	local function try(rec)
		if not rec.dead and math.abs(rec.root.Position.Y - pos.Y) < 14 then
			local to = Vector3.new(rec.root.Position.X - pos.X, 0, rec.root.Position.Z - pos.Z)
			local d = to.Magnitude
			if d - rec.def.radius <= range and (d <= rec.def.radius + 1 or to.Unit:Dot(look) >= cosLimit) then
				table.insert(list, rec)
			end
		end
	end
	for _, rec in MonsterService.active do
		try(rec)
	end
	for _, rec in pvpList(hitOwner) do
		try(rec)
	end
	return list
end

local function nearestMonster(pos: Vector3, range: number)
	local best, bestD = nil, range
	local function try(rec)
		if not rec.dead then
			local d = flatDist(pos, rec.root.Position) - rec.def.radius
			if d < bestD then
				best, bestD = rec, d
			end
		end
	end
	for _, rec in MonsterService.active do
		try(rec)
	end
	for _, rec in pvpList(hitOwner) do
		try(rec)
	end
	return best
end

-- [악취](구아노 씨 서펜트 정수, 원작): 내가 거는 지속 피해(독·출혈·화상) 2배
local function dotMult(owner: Player?): number
	local s = owner and states[owner]
	return if s and s.stats and s.stats.passives.stench then 2 else 1
end

-- [단짝](라망시스 정수, 원작: 자신과 주변 한 명에게 강력한 축복) — 내가 가졌고 곁(15m)에 다른 플레이어가 있거나, 곁의 누군가가 가졌으면 축복(설계)
local function soulmateBond(player: Player)
	local _, _, root = getChar(player)
	if not root then
		return nil
	end
	local mine = states[player] and states[player].stats and states[player].stats.passives.soulmate
	for _, p in Players:GetPlayers() do
		if p ~= player then
			local _, _, r = getChar(p)
			if r and (r.Position - root.Position).Magnitude <= 15 then
				if mine then
					return mine
				end
				local other = states[p] and states[p].stats and states[p].stats.passives.soulmate
				if other then
					return other
				end
			end
		end
	end
	return nil
end

-- 근처(range)에 다른 플레이어가 있나 (정수 패시브 「무리 사냥」)
local function allyNear(player: Player, range: number): boolean
	local _, _, root = getChar(player)
	if not root then
		return false
	end
	for _, p in Players:GetPlayers() do
		if p ~= player then
			local _, _, r = getChar(p)
			if r and (r.Position - root.Position).Magnitude <= range then
				return true
			end
		end
	end
	return false
end

-- 「추적자의 발걸음」(카니바로): 움직이는 동안 자동 회피 +
local function movingDodge(player: Player, stats): number
	local mv = stats.passives and stats.passives.moving
	if not mv then
		return 0
	end
	local _, hum = getChar(player)
	return if hum and hum.MoveDirection.Magnitude > 0.1 then mv.dodge else 0
end

-- 공격 배수: 속성 감응도 / 마나 감응도 / 절삭력, 저체력(투쟁심·정수 패시브), 무리 사냥, 버프
local function attackMult(player: Player, st, opts): number
	local stats = st.stats
	local m = 1
	-- 12-18 저녁 사용자 「방패는 마법사도 들 만하지 않나 — 끼면 방어력, 안 끼고 지팡이만 들면 마법을 좀 더」: 마법사 드는 방식별 최종 피해
	local mg = stats.gear and stats.gear.grip
	if stats.gear and stats.gear.mage and mg then
		m *= Equipment.MAGE_GRIP[mg] or 1
	end
	if opts.element then
		m *= stats.elemMult[opts.element] or 1
		local af = st.jobPassives.M_Affinity -- 원소 친화: 속성 피해 랭크당 +4%
		if af then
			m *= 1 + 0.04 * af
		end
	elseif opts.magic then
		m *= stats.manaMult
	else
		m *= stats.bladeMult
	end
	local _, hum = getChar(player)
	if hum and hum.MaxHealth > 0 then
		local r = hum.Health / hum.MaxHealth
		if r < 0.3 then
			m *= 1 + stats.lowHpAtk
		end
		local lp = stats.passives.lowHpAtk
		if lp and r < lp.below then
			m *= 1 + lp.atk
		end
		local ls = st.jobPassives.W_LastStand -- 전사 패시브 「최후의 저항」
		if ls and r < 0.3 then
			m *= 1 + 0.04 * ls
		end
	end
	local brand = player:GetAttribute("BrandStacks") -- 망각의 투기장 「투사의 낙인」: 연속 처치할수록 공격력 +
	if type(brand) == "number" and brand > 0 then
		m *= 1 + 0.03 * brand
	end
	local mv = stats.passives.moving -- 정수 패시브 「추적자의 발걸음」(카니바로): 움직이는 동안 공격력 +
	if mv and hum and hum.MoveDirection.Magnitude > 0.1 then
		m *= 1 + mv.atk
	end
	local ph = stats.passives.packHunt
	if ph and allyNear(player, ph.range) then
		m *= 1 + ph.atk
	end
	if os.clock() < st.atkBuffUntil then
		m *= 1 + st.atkBuff
	end
	if os.clock() < (st.raceAtkUntil or 0) then -- 종족 액티브(야성분출·영혼수 합체, 12-10)
		m *= 1 + (st.raceAtk or 0)
	end
	if os.clock() < (st.devourUntil or 0) then -- [원죄 포식] 겹
		m *= 1 + 0.04 * (st.devourN or 0)
	end
	local bond = soulmateBond(player)
	if bond then -- [단짝](라망시스)
		m *= 1 + bond.atk
	end
	return m
end

-- 둔화·기절·독·속박 중인가 (기회주의자)
local CC_KEYS = { "slow", "stun", "poison", "root" }
local function isControlled(rec, now: number): boolean
	for _, k in CC_KEYS do
		local s = rec.status[k]
		if s and s.untilT > now then
			return true
		end
	end
	return false
end

local function hitMonster(player: Player, st, rec, mult: number, opts)
	opts = opts or {}
	if rec.magicImmune and (opts.magic or opts.element) then -- 9층 본 드래곤(원작): 3페이즈 전까지 마법 100% 면역
		toAll({ t = "miss", pos = rec.root.Position + Vector3.new(0, 3 * rec.def.scale, 0) })
		return
	end
	local stats = st.stats
	local now = os.clock()
	local jp = st.jobPassives
	local crit = opts.crit or math.random() < stats.crit
	if st.nextCrit then -- 사냥꾼의 발걸음 각성: 회피 직후 다음 공격 치명타
		crit = true
		st.nextCrit = false
	end
	local fromStealth = false
	if now < st.stealthUntil and not opts.keepStealth then -- 은신 첫 공격: 치명타 + 피해 50%
		crit = true
		fromStealth = true
		CombatService.endStealth(player, st)
	end
	if now < st.backCritUntil then -- 그림자 습격 각성: 등 뒤 공격 치명타
		local _, _, root = getChar(player)
		if root then
			local to = flat(root.Position - rec.root.Position)
			if flat(rec.root.CFrame.LookVector):Dot(to) < -0.2 then
				crit = true
			end
		end
	end
	local ccd = isControlled(rec, now)
	local amount = stats.atk * mult * (opts.rankMult or 1) * (0.95 + math.random() * 0.1) * attackMult(player, st, opts)
	local mark = rec.status.mark
	if mark and mark.untilT > now then -- 표식 사격: 누가 때려도 +15%
		amount *= 1.15
	end
	local vuln = rec.vuln
	if vuln and vuln.untilT > now then -- 길티고스 정수 [붉은 마안]: 받는 피해 +
		amount *= 1 + vuln.v
	end
	if opts.element == "dark" and stats.passives.abyssEye then -- 녹타르 정수 [심연의 눈](기획서): 어둠 피해 +30%
		amount *= 1.3
	end
	if fromStealth then
		amount *= 1.5
	end
	local nfx = stats.numbersFx or {} -- 착용한 넘버스 고유 효과
	local physical = not opts.magic and not opts.element
	if physical and nfx.physAmp then -- 이그제니스 마룡검: 물리 피해 +25%
		amount *= 1 + nfx.physAmp
	end
	if fromStealth and nfx.stealthAmp then -- 흑단 휘장: 은신 공격 피해 +50%
		amount *= 1 + nfx.stealthAmp
	end
	if nfx.demonDmg and rec.def.demon then -- 크라울의 악마분쇄기: 악마종 +30%
		amount *= 1 + nfx.demonDmg
	end
	if (stats.passives.backstab or 0) > 0 then -- 정수 패시브 「뒤치기」(고블린 검사): 등 뒤에서 +
		local _, _, root = getChar(player)
		if root and flat(rec.root.CFrame.LookVector):Dot(flat(root.Position - rec.root.Position)) < -0.2 then
			amount *= 1 + stats.passives.backstab
		end
	end
	if stats.passives.grudge > 0 and st.lastAttacker == rec then -- 정수 패시브 「원한의 징표」: 마지막으로 나를 때린 적
		amount *= 1 + stats.passives.grudge
	end
	if now < st.qhUntil then -- 빠른 손 각성: 회피 직후 1초 +20%
		amount *= 1.2
	end
	if jp.R_Opportunist and ccd then -- 기회주의자: 둔화·기절·독·속박 걸린 적 +4%/랭크
		amount *= 1 + 0.04 * jp.R_Opportunist
	end
	if jp.A_Sniper then -- 원거리 저격: 20m 넘게 떨어진 적 +4%/랭크, 각성 30m 넘으면 +10%
		local _, _, root = getChar(player)
		local d = if root then flatDist(root.Position, rec.root.Position) else 0
		if d > 20 then
			amount *= 1 + 0.04 * jp.A_Sniper
			if jp.A_Sniper >= 5 and d > 30 then
				amount *= 1.1
			end
		end
	end
	if crit then
		amount *= stats.critDmg
	end
	local stun = rec.status.stun
	if stun and stun.vuln and stun.untilT > os.clock() then -- 방패 강타 각성: 기절한 적이 받는 피해 +
		amount *= 1 + stun.vuln
	end
	local def = rec.def.def
	if crit then
		def *= (1 - stats.critArmorPen)
	end
	if physical and (stats.armorPen or 0) > 0 then -- 인간 종족 강화 「오러」: 물리 공격이 방어 일부 무시(12-10)
		def *= 1 - stats.armorPen
	end
	local taunt = stats.raceFx and stats.raceFx.taunt
	if taunt and rec.target ~= player and not rec.def.boss and math.random() < taunt then -- 바바리안 「야성의 혼」: 때린 적이 나를 노린다
		rec.target = player
	end
	if nfx.pierce then -- 독사의 송곳니: 관통력(방어 일부 무시)
		def *= 1 - nfx.pierce
	end
	if rec.def.physRes and not opts.magic and not opts.element and not nfx.toMagic then -- 밴시·듀라한: 물리로는 잘 안 들어간다(원작) — 이그제니스 마룡검은 마법 피해로 바뀌어 통한다
		amount *= 1 - rec.def.physRes
	end
	if rec.def.magicRes and (opts.magic or opts.element) then -- 벨라리오스(항마력이 어느 몬스터보다 높다)·스톰거쉬(높은 항마력): 마법 피해 감소
		amount *= 1 - rec.def.magicRes
	end
	if now < (rec.drUntil or 0) then -- 스톤윈터 「빙벽」 등: 받는 피해 감소(설계)
		amount *= 1 - (rec.dr or 0)
	end
	if opts.element == "frost" and now < (rec.chillUntil or 0) then -- [오한](예티 정수, 원작: 대상 냉기 내성 감소) → 받는 냉기 피해 +15%(설계)
		amount *= 1.15
	end
	local em = rec.def.elemMult -- 속성 약점(폭군 타룬바스: 전격에 약하다, 원작)
	if em and opts.element and em[opts.element] then
		amount *= em[opts.element]
	end
	local only = rec.onlyElement or rec.def.onlyElement -- 몰락의 별 발란티스: 불 속성 외에는 공격이 통하지 않는다(원작) → 다른 피해 10%(설계)
	if only and opts.element ~= only then
		amount *= 0.1
	end
	if now < (rec.greedUntil or 0) then -- 벨라리오스 [탐욕의 비늘]: 마법 피해를 더 줄이고 줄인 만큼 물리도 버틴다(설계)
		amount *= if opts.magic or opts.element then 0.5 else 0.75
	end
	if rec.def.frontGuard and not opts.magic and not opts.element then -- 코볼트 방패병: 정면에서 온 공격은 방패로 막는다(설계)
		local _, _, root = getChar(player)
		if root and flat(rec.root.CFrame.LookVector):Dot(flat(root.Position - rec.root.Position)) > 0.3 then
			amount *= 1 - rec.def.frontGuard
		end
	end
	amount *= Combat.MONSTER_DEF_K / (Combat.MONSTER_DEF_K + def)
	local dealt = MonsterService.damage(rec, amount, player, crit)
	-- 12-23 딸림 피해(용광로 망치·오한·폭발의 상흔)는 damage 가 레벨 보정을 다시 곱하므로 보정 전 값(raw)으로 준다
	local raw = dealt or 0
	if dealt and rec.lv then
		raw = dealt / MonsterLevels.damageMult(player:GetAttribute("Level") or 1, rec.lv)
	end
	if dealt and rec.dead and not rec.def.dummy then
		CombatService.onKill(player, st, rec)
		if ccd and (jp.R_Opportunist or 0) >= 5 then -- 기회주의자 각성: 그런 적을 처치하면 회피 쿨 초기화
			CombatService.resetDodge(player, st)
		end
	end
	-- 넘버스 공격 효과: 서리혼령 가락지(확률 냉기) · 로암의 용광로 망치(화염 관통 추가) · 나락갈퀴(확률 출혈)
	if dealt and not rec.dead and not rec.def.dummy and not opts.proc then
		if nfx.frostOnHit and math.random() < nfx.frostOnHit then
			hitMonster(player, st, rec, 0.5, { element = "frost", proc = true })
		end
		if nfx.fireOnHit and physical and not rec.dead then
			local em3 = rec.def.elemMult
			MonsterService.damage(rec, raw * nfx.fireOnHit * (em3 and em3.fire or 1), player, false)
			if rec.dead then
				CombatService.onKill(player, st, rec)
			end
		end
		if nfx.bleedOnHit and not rec.dead and math.random() < nfx.bleedOnHit then
			rec.status.bleed = { untilT = now + 4, dps = stats.atk * 0.15 * dotMult(player), owner = player, stacks = 1 }
		end
	end
	-- 정수 패시브: 공격 시 확률로 중독 / 「위압」(홉고블린): 확률로 공포
	local pz = stats.passives.poisonOnHit
	if dealt and pz and not rec.dead and not rec.def.dummy and math.random() < pz.chance then
		api.applyPoison(rec, player, stats.atk * pz.ratio, pz.dur)
	end
	local fr = stats.passives.fearOnHit
	if dealt and fr and not rec.dead and not rec.def.dummy and math.random() < fr.chance then
		local _, _, root = getChar(player)
		if root then
			api.applyFear(rec, fr.dur, root.Position)
		end
	end
	local so = stats.passives.slowOnHit -- 「타락」(타락한 노움)
	if dealt and so and not rec.dead and not rec.def.dummy and math.random() < so.chance then
		api.applySlow(rec, so.mult, so.dur)
	end
	local sh = stats.passives.stunOnHit -- 「땅울림」(샌드웜)
	if dealt and sh and not rec.dead and not rec.def.dummy and math.random() < sh.chance then
		api.applyStun(rec, sh.dur)
	end
	-- 정수 패시브 「썩은 손톱」: 공격 시 확률로 출혈
	local bleed = stats.passives.bleedOnHit
	if dealt and bleed and not rec.dead and not rec.def.dummy and math.random() < bleed.chance then
		rec.status.bleed = { untilT = os.clock() + bleed.dur, dps = stats.atk * bleed.ratio * dotMult(player), owner = player, stacks = 1 }
	end
	-- [오한](예티 정수, 원작): 모든 공격에 냉기 추가 피해 + 대상 냉기 내성 감소(4초 냉기 취약)
	local ch = stats.passives.chill
	if dealt and ch and not rec.dead and not rec.def.dummy then
		rec.chillUntil = now + ch.dur
		local em2 = rec.def.elemMult
		MonsterService.damage(rec, raw * ch.ratio * (em2 and em2.frost or 1), player, false)
		if rec.dead then
			CombatService.onKill(player, st, rec)
		end
	end
	-- [폭발의 상흔](베르타스 정수, 원작: 동일 부위를 두 번 가격하면 폭발) → 같은 적을 2초 안에 두 번 치면 주변에 폭발(설계)
	local sc = stats.passives.explodeScar
	if dealt and sc and not rec.def.dummy then
		local mk = rec.scar
		if mk and mk.by == player and now - mk.t <= sc.window then
			rec.scar = nil
			local at = rec.root.Position
			toAll({ t = "burst", pos = at, r = sc.r, color = Color3.fromRGB(255, 140, 60), dur = 0.4 })
			for _, r2 in api.inRadius(at, sc.r) do
				if not r2.dead and not r2.def.dummy then
					MonsterService.damage(r2, raw * sc.ratio, player, false)
					if r2.dead then
						CombatService.onKill(player, st, r2)
					end
				end
			end
		else
			rec.scar = { by = player, t = now }
		end
	end
	return dealt
end

---------------------------------------------------------------- 플레이어가 받는 피해
-- opts: { magic = 마법 피해, element = 속성, trap = 함정 }
function CombatService.damagePlayer(player: Player, amount: number, fromPos: Vector3?, opts: any?)
	opts = opts or {}
	local _, hum, root = getChar(player)
	if not hum or not root then
		return
	end
	local st = getState(player)
	local stats = st.stats
	local now = os.clock()
	if now < st.downedUntil or player:GetAttribute("DevGod") then -- 쓰러진 사람은 더 맞지 않는다(DevGod: 스튜디오 테스트용 /god)
		return
	end
	if not opts.sure and (now < st.iframesUntil or (st.smokedUntil > now and math.random() < 0.4)
		or (stats and not opts.trap and math.random() < stats.dodgeChance + movingDodge(player, stats))) then -- 유연성·시야: 자동 회피 (sure: 피할 수 없는 일격 — 스닉투라 [멸망의 씨앗] 등)
		toPlayer(player, { t = "dodged", pos = root.Position + Vector3.new(0, 3, 0) })
		return
	end
	if now < (st.priestImmuneUntil or 0) then -- [폭풍의 제사장](스톰거쉬 정수, 원작): 게이지가 차는 동안 모든 피해 면역
		toPlayer(player, { t = "dodged", pos = root.Position + Vector3.new(0, 3, 0) })
		return
	end
	-- [확률적 보복](가챠본 정수, 원작): 약 10% 확률로 피해를 무시하고 10% 반사(대성공 100%) / [위험부담] 중엔 반사 50%
	local rt = stats and stats.passives.retaliate
	if rt and not opts.trap and not opts.sure and math.random() < rt.chance then
		local great = math.random() < rt.great
		local ratio = if great then 1 elseif now < (st.riskUntil or 0) then 0.5 else rt.reflect
		local src = opts.source
		if not (src and not src.dead) and fromPos then -- 때린 몬스터를 모르면 맞은 쪽에서 가장 가까운 몬스터
			local bestD = 8
			for _, m in MonsterService.active do
				if not m.dead then
					local dd = (m.root.Position - fromPos).Magnitude
					if dd < bestD then
						src, bestD = m, dd
					end
				end
			end
		end
		if src and not src.dead and not src.def.dummy then
			MonsterService.damage(src, amount * ratio, player, false)
			if src.dead then
				CombatService.onKill(player, st, src)
			end
		end
		toPlayer(player, { t = "dodged", pos = root.Position + Vector3.new(0, 3, 0) })
		toPlayer(player, { t = "note", text = if great then "확률적 보복 · 대성공" else "확률적 보복" })
		return
	end
	local jp = st.jobPassives
	local blocked = false
	-- 방패 막기: 정면에서 온 공격 −70%, 막기 시작 0.3초 안이면 패링(적 1.5초 기절)
	if now < st.blockUntil and fromPos and not opts.trap and not opts.sure then
		local toSrc = Vector3.new(fromPos.X - root.Position.X, 0, fromPos.Z - root.Position.Z)
		local look = flat(root.CFrame.LookVector)
		if toSrc.Magnitude < 0.1 or look:Dot(toSrc.Unit) > 0.2 then
			if now - st.blockStart <= 0.3 and opts.source and not opts.source.dead then
				opts.source.status.stun = { untilT = now + 1.5 }
				toAll({ t = "burst", pos = root.Position + look * 2, r = 3, color = Color3.fromRGB(255, 230, 140), dur = 0.35 })
				toPlayer(player, { t = "note", text = "패링!" })
				if st.blockAwaken then
					st.cds.W_Block = 0
					toPlayer(player, { t = "cd", id = "W_Block", dur = 0 })
				end
				return
			end
			amount *= 0.3
			blocked = true
		end
	end
	-- 방패(장비): 정면 공격을 확률로 막아 피해 절반. 확률 = 방패 막기 + 넘버스(철벽·수호병단의 징표). 극지 방패는 막으면 적 2초 둔화
	local gb = stats and stats.gear and stats.gear.block or 0
	if not blocked and gb > 0 and fromPos and not opts.trap and not opts.sure then
		local toSrc = Vector3.new(fromPos.X - root.Position.X, 0, fromPos.Z - root.Position.Z)
		if toSrc.Magnitude < 0.1 or flat(root.CFrame.LookVector):Dot(toSrc.Unit) > 0.2 then
			local nf = stats.numbersFx or {}
			if math.random() < gb + (nf.blockBonus or 0) then
				amount *= 0.5
				blocked = true
				toAll({ t = "burst", pos = root.Position + flat(root.CFrame.LookVector) * 1.5, r = 1.6, color = Color3.fromRGB(220, 210, 170), dur = 0.2 })
				if nf.blockFrost and opts.source and not opts.source.dead then
					api.applySlow(opts.source, 0.5, 2)
				end
			end
		end
	end
	-- 강철 피부 각성: 5% 확률로 피해 무효
	if jp.W_IronSkin and jp.W_IronSkin >= 5 and math.random() < 0.05 then
		toPlayer(player, { t = "dodged", pos = root.Position + Vector3.new(0, 3, 0) })
		return
	end
	local dmg = amount
	if stats then
		if opts.magic then
			dmg *= 1 - stats.magicResPct -- 항마력
		else
			local def = stats.def * (1 + 0.04 * (jp.W_IronSkin or 0)) -- 강철 피부: 방어력 랭크당 +4%
			dmg *= Combat.PLAYER_DEF_K / (Combat.PLAYER_DEF_K + def) -- 골강도·체중 → 방어력
			local pr = stats.physRes
			if now < (st.frenzyUntil or 0) then -- 정수 액티브 「열광」(오크 주술사): 물리 내성 ×3(최대 60%)
				pr = math.max(pr, math.min(0.6, pr * 3))
			end
			dmg *= 1 - pr -- 물리 내성
			local pzz = stats.passives
			if pzz and pzz.evolvingHide then -- [진화형 외피](볼-헤르찬, 원작 문턱 70·350·750): 근접(도검)·투사체(관통)·모든 물리 — 감소량은 설계(원작 50%의 절반)
				local raw = stats.physResRaw or 0
				local red = 0
				if raw >= 70 and not opts.ranged then
					red += 0.25
				end
				if raw >= 350 and opts.ranged then
					red += 0.25
				end
				if raw >= 750 then
					red += 0.25
				end
				if now < (st.fortressUntil or 0) then -- [철옹성](원작): 진화형 외피 효과 1.5배
					red *= 1.5
				end
				dmg *= 1 - math.min(0.75, red)
			end
		end
		if opts.element then
			dmg *= 1 - (stats.elemRes[opts.element] or 0)
		end
		if opts.trap then
			dmg *= math.max(0, 1 - stats.passives.trapDamage) -- 정수 패시브 「덫꾼」
		end
	end
	if now < st.drUntil then
		dmg *= (1 - st.dr)
	end
	if now < (st.greedUntil or 0) then -- [탐욕의 비늘](벨라리오스 정수, 원작): 항마력에 비례해 마법 피해를 줄이고, 줄인 만큼 물리도 버틴다
		dmg *= 1 - (if opts.magic or opts.element then st.greedRed else st.greedRed * 0.5)
	end
	if now < (st.vulnUntil or 0) then -- [생명의 근원](심해 거인 정수): 그만큼 심장 방어도가 낮아진다
		dmg *= 1 + st.vuln
	end
	if now < st.rallyUntil then -- 전열 정비
		dmg *= (1 - st.rallyDr)
	end
	if now < (st.raceDrUntil or 0) then -- 종족 액티브(야성분출·영혼수 합체, 12-10)
		dmg *= 1 - math.min(0.5, st.raceDr or 0)
	end
	if stats and (stats.curseTaken or 0) > 0 then -- 저주 흔적(12-10): 판이 끝나도 남는다, 신전에서 정화
		dmg *= 1 + stats.curseTaken
	end
	if now < (st.hexUntil or 0) then -- 몹이 건 저주(주술 낙인 등, 12-10): 잠깐 받는 피해 +
		dmg *= 1 + (st.hex or 0)
	end
	local pz = stats and stats.passives
	local bond = soulmateBond(player)
	if bond then -- [단짝](라망시스 정수)
		dmg *= 1 - bond.dr
	end
	if pz then -- 정수 패시브: 받는 피해 감소(두꺼운 가죽 등)·투사체(뼈 몸 등)·정면(방패벽)
		if pz.dmgTakenRed > 0 then
			dmg *= 1 - math.min(0.4, pz.dmgTakenRed)
		end
		if pz.rangedTakenRed > 0 and opts.ranged then
			dmg *= 1 - math.min(0.4, pz.rangedTakenRed)
		end
		if pz.frontGuard > 0 and fromPos then
			local toSrc = Vector3.new(fromPos.X - root.Position.X, 0, fromPos.Z - root.Position.Z)
			if toSrc.Magnitude > 0.1 and flat(root.CFrame.LookVector):Dot(toSrc.Unit) > 0.3 then
				dmg *= 1 - math.min(0.4, pz.frontGuard)
			end
		end
	end
	if pz and pz.heroPath then -- 정수 패시브 「영웅의 길」(오크 히어로): 체력 50% 아래부터 줄어 20% 이하에서 최대
		local hp = pz.heroPath
		local r = if hum.MaxHealth > 0 then hum.Health / hum.MaxHealth else 1
		if r < hp.from then
			local k = math.clamp((hp.from - r) / (hp.from - hp.to), 0, 1)
			dmg *= 1 - hp.red * k
		end
	end
	if st.drList then -- 겹쳐 걸리는 받는 피해 감소(균형추·투쟁의 깃발·거대화)
		for key, d in st.drList do
			if now < d.untilT then
				dmg *= 1 - d.amount
			else
				st.drList[key] = nil
			end
		end
	end
	if opts.source then
		st.lastAttacker = opts.source -- 정수 패시브 「원한의 징표」(밴시)
	end
	if now < st.unyieldUntil then -- 불굴의 의지
		dmg *= 0.7
	end
	local pain = player:GetAttribute("PainAmp") -- 3층 마녀의 숲 「통각강화」: 받는 피해 증가(배율은 Floor3Service 가 넣는다)
	if type(pain) == "number" and pain > 1 then
		dmg *= pain
	end
	local ratio = if hum.MaxHealth > 0 then hum.Health / hum.MaxHealth else 1
	if jp.W_LastStand and ratio < 0.3 then -- 최후의 저항: 체력 30% 이하 받는 피해 랭크당 −3%
		dmg *= 1 - 0.03 * jp.W_LastStand
	end
	local nfxp = stats and stats.numbersFx or {}
	if nfxp.dr then -- 수호자의 팔목 보호대: 받는 피해 −5%
		dmg *= 1 - nfxp.dr
	end
	if nfxp.fireAbsorbSoul and opts.element == "fire" then -- 용암 방패: 화염 피해를 흡수해 그만큼 영혼력 회복
		local absorbed = dmg * nfxp.fireAbsorbSoul
		dmg -= absorbed
		st.soul = math.min(stats.soulMax, st.soul + absorbed)
		syncResources(player, st)
	end
	dmg = math.max(1, math.floor(dmg + 0.5))
	-- 도발의 함성 각성: 받은 피해 일부를 때린 몬스터에게 돌려줌
	if now < st.reflectUntil and opts.source and not opts.source.dead then
		MonsterService.damage(opts.source, dmg * st.reflect, player, false)
	end
	-- 마력 보호막: 피해를 먼저 흡수, 깨지면(각성) 주변 적 넉백
	if now < st.shieldUntil and st.shield > 0 then
		local absorbed = math.min(st.shield, dmg)
		st.shield -= absorbed
		dmg -= absorbed
		if st.shield <= 0 then
			st.shieldUntil = 0
			if st.shieldPart then
				st.shieldPart:Destroy()
				st.shieldPart = nil
			end
			toPlayer(player, { t = "note", text = "보호막이 깨졌다" })
			if st.shieldAwaken then
				toAll({ t = "disc", pos = root.Position, r = 6, color = Color3.fromRGB(150, 130, 255), dur = 0.5 })
				for _, rec in monstersInRadius(root.Position, 6) do
					MonsterService.knockback(rec, rec.root.Position - root.Position, 8, 0.25)
				end
			end
		end
		if dmg <= 0 then
			toPlayer(player, { t = "dodged", pos = root.Position + Vector3.new(0, 3, 0) })
			return
		end
	end
	local floor = if now < st.unyieldUntil and st.unyieldAwaken then 1 else 0 -- 불굴 각성: 체력이 1 아래로 안 떨어짐
	if floor > 0 then
		hum.Health = math.max(math.min(floor, hum.Health), hum.Health - dmg)
	else
		CombatService.loseHp(player, hum, dmg)
	end
	-- [회광반조](스닉투라 정수, 원작): 체력 10% 미만 → 15초 공격력 2배·상태 이상 면역, 그동안 못 움직이고 적이 가까우면 체력이 준다(2분에 한 번)
	if stats and stats.passives.huigwang and hum.Health > 0 and hum.MaxHealth > 0 and hum.Health / hum.MaxHealth < 0.1 and now >= (st.huigwangCd or 0)
		and os.clock() >= st.downedUntil then -- 쓰러진 상태(체력 1)에서는 켜지지 않는다
		st.huigwangCd = now + 120
		st.huigwangUntil = now + 15
		st.rootUntil = math.max(st.rootUntil, now + 15)
		st.atkBuffUntil = now + 15
		st.atkBuff = 1
		st.pPoison = nil
		st.pBleed = nil
		st.stunUntil = now
		toPlayer(player, { t = "note", text = "회광반조" })
		toAll({ t = "burst", pos = root.Position, r = 6, color = Color3.fromRGB(110, 220, 90), dur = 0.6 })
	end
	-- 최후의 저항 각성: 30% 아래로 처음 떨어질 때 15% 회복(60초에 1번)
	if jp.W_LastStand and jp.W_LastStand >= 5 and ratio >= 0.3 and hum.MaxHealth > 0 and hum.Health / hum.MaxHealth < 0.3
		and hum.Health > 0 and now >= st.lastStandCd then
		st.lastStandCd = now + 60
		hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * 0.15 * st.stats.restoreMult)
		toPlayer(player, { t = "note", text = "최후의 저항" })
	end
	st.lastHurt = now
	toPlayer(player, { t = "hurt", a = dmg, pos = root.Position + Vector3.new(0, 3, 0) })
	-- 경직·넉백(정예 등 묵직한 공격): 인내력(경직 저항)·체중(넉백 저항)이 줄여 준다. 막기·불굴·제압 면역이면 없음
	if not blocked and now >= st.unyieldUntil and not (stats and stats.ccImmune) and hum.Health > 0 then
		if opts.stagger then
			local d = opts.stagger * (1 - (if stats then stats.staggerRes else 0))
			if d > 0.05 then
				st.stunUntil = math.max(st.stunUntil, now + d)
			end
		end
		if opts.knock and fromPos and not (stats and stats.passives.knockImmune) and now >= (st.knockImmuneUntil or 0) then -- 정수 패시브 넉백 면역(거구·바위 피부)
			local dist = opts.knock * (1 - (if stats then stats.knockbackRes else 0))
			if dist > 0.5 then
				toPlayer(player, { t = "dash", dir = flat(root.Position - fromPos), dist = dist, dur = 0.2 })
			end
		end
		-- 빨아들이기(벨라리오스 [폭풍의 눈]): 넉백과 반대로 끌려간다. 넉백 면역이면 버틴다
		if opts.pull and fromPos and not (stats and stats.passives.knockImmune) and now >= (st.knockImmuneUntil or 0) then
			local gap = Vector3.new(fromPos.X - root.Position.X, 0, fromPos.Z - root.Position.Z).Magnitude
			local dist = math.min(opts.pull * (1 - (if stats then stats.knockbackRes else 0)), gap - 4)
			if dist > 0.5 then
				toPlayer(player, { t = "dash", dir = flat(fromPos - root.Position), dist = dist, dur = 0.3 })
			end
		end
	end
	if hum.Health > 0 and hum.MaxHealth > 0 then
		AchievementService.checkHp(player, hum.Health / hum.MaxHealth) -- 생명력 2%·0.1% 이하로 하락(살아남음)
	end
end

-- 플레이어 상태 이상: {poison = {dps, dur}, root = 초, slow = {mult, dur}}
function CombatService.applyPlayerStatus(player: Player, status)
	local st = getState(player)
	local now = os.clock()
	if now < st.iframesUntil or now < (st.huigwangUntil or 0) then -- [회광반조](스닉투라 정수, 원작): 상태 이상 면역
		return
	end
	local stats = st.stats
	local keep = 1 - (stats and stats.statusRes or 0) -- 항마력: 상태 이상 지속 감소
	if st.calamity == "DROUGHT" and now < (st.calamityUntil or 0) then -- [재해]·가뭄: 해로운 효과 강화
		keep *= 1.5
	end
	if status.poison and not (stats and stats.passives.poisonImmune) then -- [만독지체](스닉투라 정수, 원작): 모든 독 면역
		local cur = st.pPoison
		local inDps = status.poison.dps
		if stats then
			inDps *= 1 - (stats.elemRes.poison or 0) -- 독 내성
			if stats.poisonHalf then -- 문턱: 독 내성 100 이상이면 중독(상)이 중독(하)로
				inDps *= 0.5
			end
			if stats.passives.preservative then -- [방부제](본 나이트 정수, 원작): 모든 상처 악화 효과(독·출혈·부패) 절반
				inDps *= 0.5
			end
		end
		local dps = math.max(inDps, cur and cur.dps or 0)
		st.pPoison = { dps = dps, untilT = math.max(now + status.poison.dur * keep, cur and cur.untilT or 0) }
	end
	if status.root and not (stats and stats.ccImmune) and now >= st.unyieldUntil then -- 문턱: 항마력 400 이상 제압 면역 / 불굴의 의지
		st.rootUntil = math.max(st.rootUntil, now + status.root * keep)
	end
	if status.slow then
		st.slowUntil = now + status.slow.dur * keep
		st.slowMult = status.slow.mult
	end
	if status.bleed then -- 출혈: 고통내성·항마력이 지속을 줄인다(keep)
		local cur = st.pBleed
		local bdps = status.bleed.dps * (if stats and stats.passives.preservative then 0.5 else 1) -- [방부제](본 나이트 정수, 원작)
		st.pBleed = { dps = math.max(bdps, cur and cur.dps or 0), untilT = math.max(now + status.bleed.dur * keep, cur and cur.untilT or 0) }
	end
	if status.suppress and not (stats and stats.ccImmune) and now >= st.unyieldUntil then -- 스톤골렘 「진압」: 맞기 전까지 꼼짝 못 함(원작)
		st.suppressUntil = now + status.suppress * keep
		st.stunUntil = math.max(st.stunUntil, st.suppressUntil)
		toPlayer(player, { t = "note", text = "진압" })
	end
	if status.stun and not (stats and stats.ccImmune) and now >= st.unyieldUntil then -- 기절(제압 면역·불굴이면 없음)
		st.stunUntil = math.max(st.stunUntil, now + status.stun * keep)
		toPlayer(player, { t = "note", text = "기절" })
	end
	if status.drain and stats then -- 세이렌 여왕 [소용돌이](원작): 맞으면 영혼력을 빼앗긴다(최대치의 비율)
		st.soul = math.max(0, st.soul - stats.soulMax * status.drain)
		if now >= (st.drainNoteAt or 0) then -- 소용돌이 안에서 0.5초마다 빼앗겨도 알림은 5초에 한 번
			st.drainNoteAt = now + 5
			toPlayer(player, { t = "note", text = "소용돌이" })
		end
	end
	if status.fear and not (stats and stats.ccImmune) and now >= st.unyieldUntil then -- 공포(10층 크립티드 [타락의 전조] 등): 몸이 굳는다(설계)
		st.stunUntil = math.max(st.stunUntil, now + status.fear * keep)
		st.fearUntil = math.max(st.fearUntil or 0, now + status.fear * keep) -- 12-18 몸에 붙는 상태 표시(Status 속성)
		toPlayer(player, { t = "note", text = "공포" })
	end
	if status.charm and not (stats and stats.ccImmune) and now >= st.unyieldUntil then -- 드라이어드 「매혹」: 홀려서 꼼짝 못 함(끌려가는 건 몬스터 쪽)
		st.stunUntil = math.max(st.stunUntil, now + status.charm * keep)
		st.charmUntil = math.max(st.charmUntil or 0, now + status.charm * keep)
		toPlayer(player, { t = "note", text = "매혹" })
	end
end

---------------------------------------------------------------- 투사체
local castingPlayer: Player? = nil -- 스킬·정수 액티브를 쓰는 동안(동기 부분) 시전자 — 투사체 주인

local function launch(origin: Vector3, dir: Vector3, opts)
	-- 밀라옐 정수 [혜성분열](원작): 시전자의 모든 투사체가 복사된다(늘어난 것은 복제 판정 → 다시 복사되지 않음)
	local owner = opts.owner or castingPlayer
	if owner and not opts.copy then
		local ost = states[owner]
		if ost and os.clock() < (ost.cometUntil or 0) then
			for _, deg in { -10, 10 } do
				local o2 = table.clone(opts)
				o2.copy = true
				o2.owner = owner
				launch(origin, (CFrame.Angles(0, math.rad(deg), 0) * dir).Unit, o2)
			end
		end
	end
	local part = Instance.new("Part")
	part.Shape = opts.shape or Enum.PartType.Ball
	part.Size = opts.size or Vector3.new(1, 1, 1)
	part.Material = Enum.Material.Neon
	part.Color = opts.color or Color3.new(1, 1, 1)
	if opts.invisible then -- 모양은 클라이언트가 그림(궁수 화살 12-13 밤)
		part.Transparency = 1
	end
	if opts.name then -- 12-16 클라이언트가 이름으로 찾아 모양을 따라 그림(마력탄·화염구)
		part.Name = opts.name
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CFrame = CFrame.lookAt(origin, origin + dir)
	if opts.light then -- 마력탄·화염구: 날아가며 주변을 비춘다
		local l = Instance.new("PointLight")
		l.Color = part.Color
		l.Range = 10
		l.Brightness = 1.4
		l.Shadows = false
		l.Parent = part
	end
	part.Parent = fxFolder

	local exclude = { fxFolder, Workspace:FindFirstChild("Monsters") }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(exclude, p.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude
	params.RespectCanCollide = true

	-- 12-17 사용자 「안 맞으면 적당히 날아가다 끝 사거리에서 바로 사라지게」: 사거리 끝까지 날고, 끝난 까닭(why)을 부품 속성 EndBy 로 남긴다
	--   "hit"(맞음) · "wall"(벽) · "range"(끝 사거리) — 클라이언트 모양은 range 면 터짐 없이 그 자리에서 바로 지워진다
	local limit = opts.range
	task.spawn(function()
		local pos, traveled, last = origin, 0, os.clock()
		local hitSet = {}
		local done = false
		local why = "range"
		while not done and traveled < limit do
			local now = os.clock()
			local dt = math.min(now - last, 0.1)
			last = now

			if opts.homing then -- 약한 유도: 앞쪽 가까운 몬스터 쪽으로 살짝 꺾는다
				local best, bestD = nil, 22
				local function aim(rec)
					if not rec.dead then
						local to = rec.root.Position - pos
						if to.Magnitude < bestD and to.Unit:Dot(dir) > 0.8 then
							best, bestD = rec, to.Magnitude
						end
					end
				end
				for _, rec in MonsterService.active do
					aim(rec)
				end
				for _, rec in pvpList(owner) do
					aim(rec)
				end
				if best then
					dir = dir:Lerp((best.root.Position - pos).Unit, math.min(1, dt * 5)).Unit
				end
			end

			local step = dir * opts.speed * dt
			local lastStep = false
			if limit - traveled <= step.Magnitude + 0.01 then
				-- 12-17: 남은 거리가 아주 작으면 Vector3(소수 7자리)에서 0으로 뭉개져 traveled 가 안 늘고
				--   투사체가 끝 사거리에 영영 멈춰 있었다(「스킬이 안 사라짐」의 진짜 원인) → 이번 걸음이 마지막
				step = dir * math.max(0, limit - traveled)
				lastStep = true
			end
			local newPos = pos + step

			local wall = Workspace:Raycast(pos, step, params)
			if wall then
				newPos = wall.Position
				done = true
				why = "wall"
			end

			local stopped = false
			for _, list in { MonsterService.active, pvpList(owner) } do -- 12-11 PvP: 하드 던전에선 다른 탐험가도 맞는다
				for _, rec in list do
					if not rec.dead and not hitSet[rec] then
						local c = rec.root.Position
						local seg = newPos - pos
						local t = if seg.Magnitude > 0.001 then math.clamp((c - pos):Dot(seg) / seg:Dot(seg), 0, 1) else 0
						local closest = pos + seg * t
						if (c - closest).Magnitude <= opts.radius + rec.def.radius then
							hitSet[rec] = true
							if opts.onHit then
								opts.onHit(rec, closest)
							end
							if not opts.pierce then
								newPos = closest
								done = true
								why = "hit"
								stopped = true
								break
							end
						end
					end
				end
				if stopped then
					break
				end
			end

			traveled += (newPos - pos).Magnitude
			pos = newPos
			part.CFrame = CFrame.lookAt(pos, pos + dir)
			if lastStep and not done then
				done = true -- why 는 "range" 그대로
			end
			if not done then
				task.wait()
			end
		end
		part:SetAttribute("EndBy", why)
		task.delay(0.05, function() -- 속성이 클라이언트에 먼저 닿게 한 박자 뒤에 지운다(같은 순간에 지우면 속성이 안 넘어감)
			part:Destroy()
		end)
		if opts.onEnd then
			opts.onEnd(pos, why)
		end
	end)
end

---------------------------------------------------------------- 스킬이 쓰는 도구 모음
-- api 는 파일 위쪽에서 선언했다
api.flat = flat
api.getChar = getChar
api.inRadius = monstersInRadius
api.inCone = monstersInCone
api.nearestMonster = nearestMonster
api.launch = launch
-- 12-12: 스킬을 쓰면(cast 이벤트) 준비 동작 동안 발을 묶는다 — 「움직이다가 딱 멈춰서 스킬이 나가고, 그다음 이펙트」
--   (전에는 달리던 채로 동작이 미끄러지고 이펙트는 시전한 자리에 남아 「밀려」 보였다). 돌진·회전 베기·막기는 원래 움직이는 스킬이라 제외(wind 가 없음)
local AnimsCfg = require(ReplicatedStorage.Shared.Config.Anims)
api.fx = function(e)
	if type(e) == "table" and e.t == "cast" and typeof(e.who) == "Instance" and e.who:IsA("Player") then
		local a = AnimsCfg.skill[e.id]
		local st = states[e.who]
		if a and (a.wind or a.hold) and st then -- hold: 바람(wind) 없이도 타격까지 제자리(12-16 궁수 관통·덫·산탄)
			st.castHoldUntil = os.clock() + AnimsCfg.impact(e.id) + (if e.id == "M_Beam" then (tonumber(e.dur) or 2) + 0.05 else a.holdFor or 0.08) -- holdFor: 광선·운석처럼 타격 뒤에도 버티는 스킬
		end
	end
	toAll(e)
end
api.notify = notify
api.states = states

function api.hit(ctx, rec, mult: number, opts)
	opts = opts or {}
	opts.rankMult = ctx.rankMult
	local st = ctx.st
	local jp = st.jobPassives
	if jp.M_Overload and st.stats and st.soul >= st.stats.soulMax * 0.7 then -- 마력 과부하: 영혼력 70% 이상 스킬 피해 +3%/랭크
		mult *= 1 + 0.03 * jp.M_Overload
	end
	local dealt = hitMonster(ctx.player, st, rec, mult, opts)
	if dealt and jp.M_SoulCycle and st.stats and not rec.def.dummy then -- 영혼 순환: 스킬 적중 시 영혼력 0.5%/랭크
		st.soul = math.min(st.stats.soulMax, st.soul + st.stats.soulMax * 0.005 * jp.M_SoulCycle)
		syncResources(ctx.player, st)
	end
	return dealt
end

function api.applyBurn(rec, owner: Player, dps: number, duration: number)
	rec.status.burn = { untilT = os.clock() + duration, dps = dps * dotMult(owner), owner = owner, stacks = 1 }
end

function api.applySlow(rec, mult: number, duration: number)
	rec.status.slow = { untilT = os.clock() + duration, mult = mult }
end

function api.applyBleed(rec, owner: Player, dps: number, duration: number)
	rec.status.bleed = { untilT = os.clock() + duration, dps = dps * dotMult(owner), owner = owner, stacks = 1 }
end

function api.applyRoot(rec, duration: number)
	rec.status.root = { untilT = os.clock() + duration }
end

-- 즉시 회복(수복력 적용)
function CombatService.heal(player: Player, amount: number)
	local st = states[player]
	local _, hum = getChar(player)
	if not hum or hum.Health <= 0 or amount <= 0 then
		return
	end
	local mult = if st and st.stats then st.stats.restoreMult else 1
	if mult < 0 then -- 7층 불멸의 땅 [기회박탈](원작): 모든 치유·회복 효과가 반대로
		CombatService.loseHp(player, hum, amount * -mult)
		return
	end
	hum.Health = math.min(hum.MaxHealth, hum.Health + amount * mult)
end
api.heal = CombatService.heal

-- 7층 벨라리오스 [재해](원작): 반경 안에 무작위 필드 효과 — TYPHOON(스킬 절반 실패) · QUAKE(이동기 봉인) · DROUGHT(이로운 효과 제거·해로운 효과 1.5배)
function CombatService.setCalamity(player: Player, kind: string, duration: number)
	local st = getState(player)
	local now = os.clock()
	st.calamity = kind
	st.calamityUntil = now + duration
	if kind == "DROUGHT" then
		st.atkBuffUntil = 0
		st.drUntil = 0
		st.shieldUntil = 0
		st.healUntil = 0
		st.speedBuffUntil = 0
		st.devourUntil = 0
	end
	toPlayer(player, { t = "note", text = if kind == "TYPHOON" then "재해 · 태풍" elseif kind == "QUAKE" then "재해 · 지진" else "재해 · 가뭄" })
end
local function calamityOf(st, now: number): string?
	return if st.calamity and now < (st.calamityUntil or 0) then st.calamity else nil
end

-- 처치했을 때(직업 패시브 각성 등)
function CombatService.onKill(player: Player, st, rec)
	local mk = rec.status.mark
	if mk and mk.awaken and mk.untilT > os.clock() and mk.owner then -- 표식 사격 각성: 표식 대상이 죽으면 쿨 초기화
		local ost = states[mk.owner]
		if ost then
			ost.cds.A_Mark = 0
			toPlayer(mk.owner, { t = "cd", id = "A_Mark", dur = 0 })
			toPlayer(mk.owner, { t = "note", text = "표식 대상 처치 · 쿨타임 초기화" })
		end
	end
	if st.jobPassives.M_SoulCycle and st.stats then -- 영혼 순환: 처치 시 영혼력 2%
		st.soul = math.min(st.stats.soulMax, st.soul + st.stats.soulMax * 0.02)
		syncResources(player, st)
	end
	local bl = st.jobPassives.W_Bloodlust
	if bl and bl >= 5 then -- 피의 갈증 각성: 처치 시 체력 3%
		local _, hum = getChar(player)
		if hum then
			CombatService.heal(player, hum.MaxHealth * 0.03)
		end
	end
end

-- 공포: 공격을 멈추고 from 반대쪽으로 달아난다
function api.applyFear(rec, duration: number, from: Vector3)
	if rec.dead or rec.def.dummy then
		return
	end
	rec.status.fear = { untilT = os.clock() + duration, from = from }
	rec.attacking = false
	toAll({ t = "burst", pos = rec.root.Position + Vector3.new(0, 3 * rec.def.scale, 0), r = 1.4, color = Color3.fromRGB(170, 110, 220), dur = 0.5 })
end

-- 빙결: 기절과 같지만 얼음 표시(머리 위 「빙결」)
function api.applyFreeze(rec, duration: number)
	api.applyStun(rec, duration)
	local s = rec.status.stun
	if s then
		s.freeze = true
	end
end

-- 기절(움직임·공격 멈춤). vuln: 기절 중 받는 피해 +
function api.applyStun(rec, duration: number, vuln: number?)
	if rec.dead or rec.def.dummy then
		return
	end
	duration *= rec.def.stunMult or 1 -- 데스핀드: 넘어지면 혼자 못 일어난다(원작) → 기절이 길다
	local cur = rec.status.stun
	local untilT = math.max(os.clock() + duration, cur and cur.untilT or 0)
	rec.status.stun = { untilT = untilT, vuln = vuln or (cur and cur.vuln) }
	rec.attacking = false
	toAll({ t = "burst", pos = rec.root.Position + Vector3.new(0, 3 * rec.def.scale, 0), r = 1.6, color = Color3.fromRGB(255, 225, 120), dur = 0.5 })
end

api.knockback = function(rec, dir: Vector3, dist: number, duration: number)
	MonsterService.knockback(rec, dir, dist, duration)
end
api.state = getState

-- 은신: 몬스터가 대상을 놓치고, 캐릭터가 흐려진다. 공격하면(keepStealth 아닌 피해) 풀린다
function CombatService.stealth(player: Player, duration: number, noSlow: boolean, speedBonus: number?)
	local st = states[player]
	local ch = player.Character
	if not st or not ch then
		return
	end
	if not st.stealthSaved then
		-- 12-16: 투명하게 만드는 건 클라이언트(StealthLook)가 한다 — 서버가 부품 Transparency 를 바꾸면 몸만 사라지고 옷 무늬·무기가 떠 보였다
		local saved = {}
		ch:SetAttribute("Stealthed", true)
		saved[ch] = "Stealthed"
		local hum = ch:FindFirstChildOfClass("Humanoid")
		if hum then
			saved[hum] = hum.DisplayDistanceType
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
		st.stealthSaved = saved
	end
	st.stealthUntil = os.clock() + duration
	st.stealthAwaken = noSlow
	st.stealthSpeed = speedBonus or 0 -- 12-16 사용자 「도적인데 은신할 때 이속 버프」: 도적 은신·분신은 빨라진다(정수 은신은 그대로)
	local token = {}
	st.stealthToken = token
	task.delay(duration, function()
		if st.stealthToken == token then
			CombatService.endStealth(player, st)
		end
	end)
end

function CombatService.endStealth(player: Player, st)
	st.stealthUntil = 0
	st.stealthToken = nil
	local saved = st.stealthSaved
	st.stealthSaved = nil
	if saved then
		for d, v in saved do
			if d.Parent then
				if d:IsA("Humanoid") then
					d.DisplayDistanceType = v
				elseif d:IsA("Model") then
					d:SetAttribute("Stealthed", nil)
				else
					d.Transparency = v
				end
			end
		end
	end
end
api.stealth = CombatService.stealth

-- 체력을 깎는다. 던전 판 안에서 0이 되면 죽지 않고 쓰러진다(onLethal 이 true 를 돌려주면)
CombatService.onLethal = nil :: ((Player) -> boolean)?
CombatService.onHurt = nil :: ((Player, number) -> ())?
function CombatService.loseHp(player: Player, hum: Humanoid, amount: number)
	local st = getState(player)
	local now = os.clock()
	if amount > 0 and st.suppressUntil and now < st.suppressUntil then -- 「진압」은 피해를 1이라도 입으면 풀린다(원작: 잡몹에게 맞거나 출혈로 푼다)
		if st.stunUntil <= st.suppressUntil then
			st.stunUntil = now
		end
		st.suppressUntil = 0
	end
	if amount > 0 and CombatService.onHurt then -- 맞으면(망각의 투기장 「투사의 낙인」 초기화 등)
		CombatService.onHurt(player, amount)
	end
	local after = hum.Health - amount
	-- [두 번째 심장](넘버스 3120): 치명상을 입으면 한 번 버팀 — 체력 15%, 1초 무적(재사용 120초)
	local stc0 = st.stats
	local lg = stc0 and stc0.numbersFx and stc0.numbersFx.lethalGuard
	if after <= 0 and amount > 0 and lg and now >= (st.lethalGuardCd or 0) then
		st.lethalGuardCd = now + lg
		st.iframesUntil = math.max(st.iframesUntil, now + 1)
		hum.Health = math.max(1, hum.MaxHealth * 0.15)
		toPlayer(player, { t = "note", text = "두 번째 심장" })
		return
	end
	-- [기사도](종말의 기사 정수, 원작: 사망에 이르는 피해 → 입은 장비를 부수고 착용 시간에 비례해 회복)
	--   장비가 5단계에 들어오기 전엔: 5분에 한 번 최대 체력 30%로 버틴다(설계)
	local stc = st.stats
	if after <= 0 and amount > 0 and stc and stc.passives.chivalry and now >= (st.chivalryCd or 0) then
		st.chivalryCd = now + 300
		hum.Health = math.max(1, hum.MaxHealth * 0.3)
		toPlayer(player, { t = "note", text = "기사도" })
		return
	end
	-- [영혼의 함](리치 정수, 이름 원작): 영혼력이 절반 이상이면 그걸 모두 써서 체력 25%로 버틴다(10분에 한 번, 설계)
	if after <= 0 and amount > 0 and stc and stc.passives.soulVessel and now >= (st.soulVesselCd or 0) and st.soul >= stc.soulMax * 0.5 then
		st.soulVesselCd = now + 600
		st.soul = 0
		syncResources(player, st)
		hum.Health = math.max(1, hum.MaxHealth * 0.25)
		toPlayer(player, { t = "note", text = "영혼의 함" })
		return
	end
	-- [영면을 거부하는 자](발란티스 정수, 원작: 0%가 되면 '별'이 떠올라 부서지기 전까지 모든 피해 면역) → 10분에 한 번 5초 무적 + 체력 20%(설계)
	if after <= 0 and amount > 0 and stc and stc.passives.refuseRest and now >= (st.refuseRestCd or 0) then
		st.refuseRestCd = now + 600
		st.iframesUntil = math.max(st.iframesUntil, now + 5)
		hum.Health = math.max(1, hum.MaxHealth * 0.2)
		toPlayer(player, { t = "note", text = "영면을 거부하는 자" })
		return
	end
	if after <= 0 and CombatService.onLethal and CombatService.onLethal(player) then
		hum.Health = 1
		return
	end
	hum.Health = math.max(0, after)
end

-- 쓰러짐 켜기·끄기 (DungeonRunService 가 부른다)
function CombatService.setDowned(player: Player, seconds: number)
	local st = getState(player)
	local now = os.clock()
	if seconds > 0 then
		st.downedUntil = now + seconds
		st.stunUntil = math.max(st.stunUntil, now + seconds)
		st.pPoison = nil
		st.pBleed = nil
		st.shieldUntil = 0
	else
		st.downedUntil = 0
		st.stunUntil = 0
		st.iframesUntil = now + 2 -- 일어나자마자 맞지 않게
	end
end

-- 회피 쿨타임 초기화
-- 개발: 스킬 쿨타임 전부 없앰(12-17 밤 전후 비교 영상 — 같은 스킬을 예전·새 이펙트로 연달아)
function CombatService.resetCooldowns(player: Player)
	local st = states[player]
	if st then
		table.clear(st.cds)
		st.nextDodge = 0
		if st.stats then
			st.soul = st.stats.soulMax
		end
	end
end

function CombatService.resetDodge(player: Player, st)
	st.nextDodge = 0
	toPlayer(player, { t = "cd", id = "DODGE", dur = 0 })
end
-- 남은 쿨타임을 frac 만큼 돌려준다(급소 찌르기 각성: 처치하면 절반 — 피해가 동작의 찌르는 순간에 나가서 시전 뒤에 판정, 12-12 밤)
api.refundCd = function(player: Player, id: string, frac: number)
	local st = states[player]
	if not st or not st.cds[id] then
		return
	end
	local now = os.clock()
	local left = st.cds[id] - now
	if left <= 0 then
		return
	end
	left *= 1 - frac
	st.cds[id] = now + left
	toPlayer(player, { t = "cd", id = id, dur = left, reset = true })
end

api.resetDodge = function(player: Player)
	local st = states[player]
	if st then
		CombatService.resetDodge(player, st)
	end
end

-- 이름 붙은 받는 피해 감소(같은 이름은 덮어쓰고, 다른 이름끼리는 겹친다)
function api.addDr(player: Player, key: string, amount: number, duration: number)
	local st = states[player]
	if st then
		st.drList = st.drList or {}
		st.drList[key] = { amount = amount, untilT = os.clock() + duration }
	end
end

-- [초월](바이욘): 다음 정수 액티브 하나 위력 1.5배 / [철옹성](볼-헤르찬): 진화형 외피 효과 1.5배
function api.transcend(player: Player, duration: number)
	local st = states[player]
	if st then
		st.transcendUntil = os.clock() + duration
	end
end
function api.fortress(player: Player, duration: number)
	local st = states[player]
	if st then
		st.fortressUntil = os.clock() + duration
	end
end

-- 자원 소모량 배수(벨라리오스 [용의 보주]) · 비용 0 시간
function api.costCurse(player: Player, mult: number, duration: number)
	local st = states[player]
	if st then
		st.costCurse = mult
		st.costCurseUntil = os.clock() + duration
	end
end
-- 이블루스 정수 [이교 제단](원작): 단 한 번 제단을 만들고, 죽으면 그 제단 위에서 최대 3번까지 부활한다
function api.setAltar(player: Player, altar)
	local st = states[player]
	if st then
		if st.altar and st.altar.part then
			st.altar.part:Destroy()
		end
		st.altar = altar
	end
end
function CombatService.tryAltar(player: Player): boolean
	local st = states[player]
	local a = st and st.altar
	if not a or a.left <= 0 or os.clock() > a.untilT or not a.part or not a.part.Parent then
		return false
	end
	a.left -= 1
	local ch, hum = getChar(player)
	if ch and hum then
		ch:PivotTo(CFrame.new(a.pos + Vector3.new(0, 4, 0)))
		st.iframesUntil = math.max(st.iframesUntil, os.clock() + 2)
		task.defer(function()
			if hum.Parent and hum.Health > 0 then
				hum.Health = hum.MaxHealth * 0.5
			end
		end)
	end
	toPlayer(player, { t = "note", text = string.format("이교 제단 · 부활 (남은 %d)", a.left) })
	if a.left <= 0 then
		a.part:Destroy()
		st.altar = nil
	end
	return true
end
function api.cometSplit(player: Player, duration: number) -- 밀라옐 정수 [혜성분열]
	local st = states[player]
	if st then
		st.cometUntil = os.clock() + duration
	end
end
function api.freeCast(player: Player, duration: number)
	local st = states[player]
	if st then
		st.freeUntil = math.max(st.freeUntil or 0, os.clock() + duration)
	end
end

-- 잠깐 넉백 면역(균형추·거대화)
function api.knockImmune(player: Player, duration: number)
	local st = states[player]
	if st then
		st.knockImmuneUntil = math.max(st.knockImmuneUntil or 0, os.clock() + duration)
	end
end

-- 소환수가 사라졌다(스킬 한 번에 한 번만): [어미새](인면조 정수, 원작) — 그 스킬의 영혼력 80% 환급, 남은 재사용 대기 80% 감소
function api.summonGone(ctx)
	local st = ctx.st
	if ctx.motherDone or not (st and st.stats and st.stats.passives.motherBird) or not ctx.player.Parent then
		return
	end
	ctx.motherDone = true
	local now = os.clock()
	st.soul = math.min(st.stats.soulMax, st.soul + (ctx.paidCost or 0) * 0.8)
	local id = ctx.skillId
	if id and (st.cds[id] or 0) > now then
		local left = (st.cds[id] - now) * 0.2
		st.cds[id] = now + left
		toPlayer(ctx.player, { t = "cd", id = id, dur = left })
	end
	syncResources(ctx.player, st)
	toPlayer(ctx.player, { t = "note", text = "어미새" })
end

-- 이동속도 버프(후방 도약 등)
function api.speedBuff(player: Player, amount: number, duration: number)
	local st = states[player]
	if st then
		st.speedBuffUntil = os.clock() + duration
		st.speedBuff = amount
	end
end
api.toPlayer = toPlayer

-- 지속 회복(초당 perSec, 수복력 적용)
function api.healOverTime(ctx, perSec: number, duration: number)
	ctx.st.healUntil = os.clock() + duration
	ctx.st.healPerSec = perSec * ctx.stats.restoreMult
end

api.setCalamity = CombatService.setCalamity
CombatService.costCurse = function(player: Player, mult: number, duration: number) -- 벨라리오스 [용의 보주](몬스터 쪽)
	api.costCurse(player, mult, duration)
end
function api.greedScale(player: Player, duration: number) -- [탐욕의 비늘]: 감소율 = 항마력 비율(최대 50%) + 10%
	local st = states[player]
	if st and st.stats then
		st.greedUntil = os.clock() + duration
		st.greedRed = math.min(0.5, (st.stats.magicResPct or 0) + 0.1)
	end
end
function api.vulnerable(player: Player, amount: number, duration: number)
	local st = states[player]
	if st then
		st.vulnUntil = os.clock() + duration
		st.vuln = amount
	end
end
function api.priest(player: Player, channel: number, duration: number) -- [폭풍의 제사장]: 채널 동안 면역·정지, 끝날 때까지 스킬 봉인
	local st = states[player]
	if st then
		local now = os.clock()
		st.priestImmuneUntil = now + channel
		st.rootUntil = math.max(st.rootUntil, now + channel)
		st.priestUntil = now + channel + duration
	end
end

function CombatService.isPoisoned(player: Player): boolean
	local st = states[player]
	return st ~= nil and st.pPoison ~= nil and st.pPoison.untilT > os.clock()
end

function api.buffAtk(player: Player, amount: number, duration: number)
	local st = states[player]
	if st then
		st.atkBuffUntil = os.clock() + duration
		st.atkBuff = amount
	end
end

-- pos 근처(r)에 있는 살아 있는 플레이어들
function api.playersNear(pos: Vector3, r: number): { Player }
	local list = {}
	for _, p in Players:GetPlayers() do
		local _, _, root = getChar(p)
		if root and (root.Position - pos).Magnitude <= r then
			table.insert(list, p)
			if castingPlayer and p ~= castingPlayer then
				PartyService.noteSupport(castingPlayer, p) -- 12-11 관여: 스킬로 주변 아군을 치유·강화하면 그 사람이 잡는 몬스터 경험치를 같이
			end
		end
	end
	return list
end

function api.applyPoison(rec, owner: Player, dps: number, duration: number, maxStacks: number?)
	local cur = rec.status.poison
	local stacks = math.min(maxStacks or 3, (cur and cur.stacks or 0) + 1)
	local ost = states[owner]
	local pm = ost and ost.stats and ost.stats.numbersFx and ost.stats.numbersFx.poisonMult or 1 -- 독사의 송곳니: 중독 피해 2배
	rec.status.poison = { untilT = os.clock() + duration, dps = dps * dotMult(owner) * pm, owner = owner, stacks = stacks }
end

-- 클라이언트 캐릭터를 잠깐 밀게 시키고(대시), 서버는 그동안 위치를 따라가며 onTick 을 부른다
function api.dash(ctx, dir: Vector3, dist: number, duration: number, onTick: ((Vector3) -> ())?)
	toPlayer(ctx.player, { t = "dash", dir = dir, dist = dist, dur = duration })
	if onTick then
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < duration + 0.15 do -- 이동은 클라이언트가 하므로 복제 지연만큼 조금 더 본다
				local _, _, root = getChar(ctx.player)
				if not root then
					break
				end
				onTick(root.Position)
				task.wait()
			end
		end)
	end
end

---------------------------------------------------------------- 기본 공격·회피·스킬
-- 궁수 꾹 누르기: 당기던 것을 그만둠(구르기·스킬·기절·무기 바꿈)
local function endDraw(player: Player, st)
	if st.drawAt then
		st.drawAt = nil
		toAll({ t = "draw", who = player, off = true })
	end
end

-- 평타 한 번 값의 기력이 있는지(있으면 use 를 돌려줌, 모자라면 nil)
local function basicCost(st, now: number): number?
	local mode = modeCfg()
	if mode.basicStamina <= 0 then
		return 0
	end
	local use = mode.basicStamina * (st.stats.costMult or 1) * (st.stats.staminaCost or 1) * curseOf(st, now)
	return if st.stamina < use or now < st.exhaustedUntil then nil else use
end

-- 당기기 시작: 여기서부터 서버가 시간을 잰다(클라이언트가 보낸 시간은 안 믿음)
local function doDraw(player: Player, st, data)
	local now = os.clock()
	if st.drawAt or data.job ~= "Archer" or (st.stats.gear and st.stats.gear.kind) ~= "bow" then
		return
	end
	if now < st.nextBasic or now < st.stunUntil or now < (st.painUntil or 0) or now < (st.rollLockUntil or 0) or not basicCost(st, now) then
		return
	end
	st.drawAt = now
	st.drawFull = Combat.CHARGE.full / math.clamp(st.stats.attackSpeed, 1, 1.6)
	toAll({ t = "draw", who = player, full = st.drawFull })
end

-- 놓기: 당긴 만큼 센 한 발
local function doLoose(player: Player, st, data, aimDir: Vector3)
	local now = os.clock()
	local t0 = st.drawAt
	if not t0 then
		return
	end
	local _, _, root = getChar(player)
	local use = basicCost(st, now)
	if not root or not use or now < st.stunUntil then
		endDraw(player, st)
		return
	end
	st.drawAt = nil
	if use > 0 then
		st.stamina -= use
		st.lastStaminaUse = now
		CombatService.afterStaminaUse(player, st)
	end
	local G = Combat.CHARGE
	local f = math.clamp((now - t0) / st.drawFull, 0, 1)
	local full = f >= 0.98
	local mult = G.min + (G.max - G.min) * f
	st.nextBasic = now + G.after / st.stats.attackSpeed
	st.combo = 0
	st.lastBasic = now
	local look = flat(aimDir)
	if look.Magnitude < 0.5 then
		look = flat(root.CFrame.LookVector)
	end
	local range = Jobs.list[data.job].basic.range * st.stats.rangeMult * (1 + (G.range - 1) * f)
	local speed = Combat.BASIC_PROJECTILE_SPEED * (1 + (G.speed - 1) * f)
	local origin = root.Position + Vector3.new(0, 1, 0) + look * 1.5
	toAll({ t = "loose", who = player, dir = look, f = f })
	toAll({ t = "arrow", a = origin, dir = aimDir, speed = speed, range = range, big = f >= 0.6, pierce = full, who = player })
	hitOwner, basicOwner = player, player
	launch(origin, aimDir, {
		owner = player, speed = speed, range = range, radius = 0.8 + 0.3 * f, invisible = true, light = false, pierce = full,
		size = Vector3.new(0.25, 0.25, 2.2), shape = Enum.PartType.Block,
		onHit = function(rec)
			hitMonster(player, st, rec, mult, {})
			local bp = st.stats.passives.bowPoison
			if bp and not rec.dead and not rec.def.dummy then
				api.applyPoison(rec, player, st.stats.atk * bp.ratio, bp.dur)
			end
		end,
	})
	hitOwner, basicOwner = nil, nil
end

local function doBasic(player: Player, st, data, aimDir: Vector3)
	local now = os.clock()
	endDraw(player, st) -- 당기려다 톡 누른 것이면 그냥 한 발
	if now < st.nextBasic or now < st.stunUntil or now < (st.painUntil or 0) or now < (st.rollLockUntil or 0) then -- 12-12: 구르는 중엔 못 침
		return
	end
	local job = Jobs.list[data.job]
	local ch, _, root = getChar(player)
	if not job or not root or not ch then
		return
	end
	local mode = modeCfg()
	if mode.basicStamina > 0 then
		local use = mode.basicStamina * (st.stats and st.stats.costMult or 1) * (st.stats and st.stats.staminaCost or 1) * curseOf(st, now)
		if st.stamina < use or now < st.exhaustedUntil then
			return
		end
		st.stamina -= use
		st.lastStaminaUse = now
		CombatService.afterStaminaUse(player, st)
	end

	st.nextBasic = now + Combat.ATTACK_INTERVAL[data.job] * (st.stats.gear and st.stats.gear.speed or 1) / st.stats.attackSpeed -- 민첩성: 공격 속도, 무기 종류(철퇴 느림·단검 빠름)
	if now - st.lastBasic > Combat.COMBO_RESET then
		st.combo = 0
	end
	st.lastBasic = now
	local hits = job.basic.hits
	st.combo = st.combo % #hits + 1
	local mult = hits[st.combo] * (st.stats.gear and st.stats.gear.swing or 1) -- 무기 빠르기를 바꾼 만큼 한 방을 맞춤(Equipment.WEAPONS.swing)
	local finisher = st.combo == #hits
	local look = flat(aimDir) -- 12-11 밤: 몸이 가는 쪽을 보게 바뀌어 몸 방향 대신 조준 방향으로 친다(클라이언트도 칠 때 조준 쪽으로 돌림)
	if look.Magnitude < 0.5 then
		look = flat(root.CFrame.LookVector)
	end
	local jobId = data.job
	hitOwner, basicOwner = player, player -- 12-11 PvP: 이 기본 공격이 다른 탐험가를 맞힐 수 있게(근접 100%)

	if job.basic.range <= 10 then -- 근접: 무기 종류에 따라 모양이 다르다(장검 부채꼴 · 철퇴 넓게 · 창 길게 찌르기 · 단검 뒤치기)
		local gear = st.stats.gear
		local wk = gear and gear.kind
		local grip, wkL = gear and gear.grip, gear and gear.kindL
		-- 12-16 양손 자유 장착: 이번 타의 동작 항목(드는 방식까지). 쌍수 왼손 타·방패로 치는 타는 그 무기 종류의 판정을 쓴다
		local set = AnimsCfg.setFor(jobId, wk, grip, wkL)
		local entry = set and set[st.combo] or nil
		local wb = Combat.WEAPON_BASIC[(entry and entry.kindHit) or wk or ""] or Combat.WEAPON_BASIC.sword
		local range = job.basic.range * (gear and gear.reach or 1) * (if finisher and wb.finisherReach then wb.finisherReach else 1)
		if wb.thrust and not (AnimsCfg.basic[jobId .. "_" .. (wk or "")]) then
			toAll({ t = "beam", a = root.Position + look * 1.2, b = root.Position + look * range, w = if finisher then 0.7 else 0.45, h = 0.45, color = job.color, dur = 0.18 })
		else
			toAll({ t = "slash", pos = root.Position, dir = look, big = finisher, color = job.color, range = range, who = player, n = st.combo, gap = st.nextBasic - now, kind = wk, grip = grip, kindL = wkL }) -- who·n·gap: 클라이언트가 기본 공격 동작을 맞춰 튼다(12-11)
		end
		-- 12-14 새벽(사용자 지시 「애니메이션·이펙트·소리·타격을 칼이 닿는 프레임에 맞춰라」): 피해를 동작의 Hit 시점에 준다
		--   예전엔 누르는 순간 피해 숫자가 먼저 뜨고 칼은 0.1~0.2초 뒤에 닿았다. 동작이 없는 찌르기(창)는 그대로 바로
		local function applyHits()
			local _, _, r2 = getChar(player)
			local rt = r2 or root
			if not rt.Parent then
				return
			end
			local hitSet = {}
			for _, rec in monstersInCone(rt.Position, look, range, if finisher and wb.finisherHalf then wb.finisherHalf else wb.half) do
				hitSet[rec] = true
				local m = mult
				if wb.backstab and rec.root and rec.root.CFrame.LookVector:Dot(look) > 0.3 then -- 단검: 등 뒤에서 찌르면 더 아프다
					m *= wb.backstab
				end
				local dealt = hitMonster(player, st, rec, m, nil)
				if dealt and wb.push and not rec.dead then
					MonsterService.knockback(rec, rec.root.Position - rt.Position, wb.push, 0.12)
				elseif dealt and grip == "solo" and not rec.dead then
					MonsterService.knockback(rec, rec.root.Position - rt.Position, 2.5, 0.1) -- 12-16 무기 한 자루: 맞으면 조금 밀려난다
				end
				if dealt then
					local bl = st.jobPassives.W_Bloodlust -- 피의 갈증: 준 피해의 랭크당 1% 회복
					if bl then
						CombatService.heal(player, dealt * 0.01 * bl)
					end
					if jobId == "Warrior" and finisher then
						MonsterService.knockback(rec, rec.root.Position - rt.Position, 5, 0.2)
					end
					if jobId == "Rogue" and st.poisonUntil > now then
						api.applyPoison(rec, player, st.stats.atk * 0.2, 4, st.poisonMax)
					end
				end
			end
			local shock = finisher and wb.finisherShock
			if shock then -- 철퇴 마무리: 앞쪽 땅을 내리쳐 둘레까지 충격파(이미 맞은 적은 제외)
				local center = rt.Position + look * (range * 0.6)
				toAll({ t = "disc", pos = center - Vector3.new(0, 2.5, 0), r = shock.radius, color = job.color, dur = 0.35, fin = true, who = player }) -- fin: 클라가 §11 충격파로 그림(12-12 밤)
				for _, rec in monstersInCone(center, look, shock.radius, 180) do
					if not hitSet[rec] then
						local dealt = hitMonster(player, st, rec, mult * shock.mult, nil)
						if dealt and not rec.dead then
							MonsterService.knockback(rec, rec.root.Position - center, shock.push, 0.2)
						end
					end
				end
			end
		end
		if entry and (entry.hit or 0) > 0 then
			local gap = st.nextBasic - now
			local hi = (AnimsCfg.RATE_MAX and AnimsCfg.RATE_MAX[jobId]) or 2.2
			local speed = math.clamp(AnimsCfg.BASE_INTERVAL / math.max(gap, 0.05), 0.85, hi)
			task.delay(entry.hit / speed, function()
				hitOwner, basicOwner = player, player
				applyHits()
				hitOwner, basicOwner = nil, nil
			end)
		else
			applyHits()
		end
	else -- 원거리: 투사체 (마법사는 약한 유도)
		local isMage = jobId == "Mage"
		local range = job.basic.range * st.stats.rangeMult
		local function fire()
			local _, _, r2 = getChar(player)
			local rt = r2 or root
			local origin = rt.Position + Vector3.new(0, 1, 0) + look * 1.5
			local bname = nil
			if jobId == "Archer" then -- 12-13 밤: 화살 모양은 클라이언트가 매끄럽게 그린다(서버 부품은 판정만, 안 보이게)
				toAll({ t = "arrow", a = origin, dir = aimDir, speed = Combat.BASIC_PROJECTILE_SPEED, range = range, big = finisher, who = player })
			elseif isMage then -- 12-16 마력탄도 모양은 클라이언트(Vfx.follow) — 유도로 꺾이므로 서버 부품을 이름으로 따라감
				bname = "Bolt_" .. tostring(math.random(1, 1e9))
				toAll({ t = "bolt", name = bname, who = player, big = finisher })
			end
			launch(origin, aimDir, {
				owner = player, name = bname,
				speed = Combat.BASIC_PROJECTILE_SPEED * (if isMage then 0.7 else 1), range = range, radius = 0.8, -- 시각: 사거리 · 12-16 밤 마력탄은 70% 속도(잘 보이게)
				homing = isMage, light = false, color = job.color, invisible = jobId == "Archer" or isMage,
				size = if isMage then Vector3.new(1, 1, 1) else Vector3.new(0.25, 0.25, 2.2),
				shape = if isMage then Enum.PartType.Ball else Enum.PartType.Block,
				onHit = function(rec)
					hitMonster(player, st, rec, mult, { magic = isMage }) -- 마력탄: 마나 감응도
					local bp = st.stats.passives.bowPoison -- 정수 패시브 「독화살」(고블린 궁수): 활 공격에 독
					if bp and not isMage and not rec.dead and not rec.def.dummy then
						api.applyPoison(rec, player, st.stats.atk * bp.ratio, bp.dur)
					end
				end,
			})
		end
		local gk = st.stats.gear and st.stats.gear.kind
		local bset = AnimsCfg.basicFor(jobId, gk)
		local entry = bset and bset[st.combo]
		if entry then -- 12-13 밤 궁수: 시위를 놓는 순간(동작의 Hit)에 화살이 나간다. 동작은 클라이언트가 shot 이벤트로 튼다
			local gap = st.nextBasic - now
			local hi = (AnimsCfg.RATE_MAX and AnimsCfg.RATE_MAX[jobId]) or 2.2
			local speed = math.clamp(AnimsCfg.BASE_INTERVAL / math.max(gap, 0.05), 0.85, hi)
			toAll({ t = "shot", who = player, n = st.combo, gap = gap, dir = look, big = finisher, kind = gk })
			if entry.rest then -- 12-23 밤 마법사 3타: 끝 자세를 보여 주고 다음 타로(동작 속도는 그대로)
				st.nextBasic += gap * (entry.rest - 1)
			end
			local b0, b1 = hitOwner, basicOwner
			task.delay((entry.hit or 0) / speed, function()
				hitOwner, basicOwner = b0, b1
				fire()
				hitOwner, basicOwner = nil, nil
			end)
		else
			fire()
		end
	end
	hitOwner, basicOwner = nil, nil
end

local function doDodge(player: Player, st, dir: Vector3?)
	local now = os.clock()
	if now < st.nextDodge or now < st.stunUntil then
		return
	end
	if calamityOf(st, now) == "QUAKE" then -- [재해]·지진: 이동에 관련된 모든 효과 봉인(원작)
		st.nextDodge = now + 0.6
		toPlayer(player, { t = "note", text = "지진 · 이동기 봉인" })
		return
	end
	local _, _, root = getChar(player)
	if not root then
		return
	end
	local mode = modeCfg()
	if mode.dodgeStamina > 0 then
		local use = mode.dodgeStamina * (st.stats and st.stats.costMult or 1) * (st.stats and st.stats.staminaCost or 1) * curseOf(st, now)
		if st.stamina < use or now < st.exhaustedUntil then
			return
		end
		st.stamina -= use
		st.lastStaminaUse = now
		CombatService.afterStaminaUse(player, st)
	end
	local qh = st.jobPassives.R_QuickHands or 0
	local dodgeCd = math.max(0.4, mode.dodgeCd - 0.2 * qh) -- 빠른 손: 회피 쿨 랭크당 −0.2초
	st.nextDodge = now + dodgeCd
	endDraw(player, st)
	if qh >= 5 then
		st.qhUntil = now + 1
	end
	st.iframesUntil = now + st.stats.iframes -- 인지력: 무적 시간
	if (st.jobPassives.A_Stride or 0) >= 5 then
		st.nextCrit = true
	end
	st.beamCancel = true -- 구르면 비전 광선이 끊긴다(12-23)
	local d = if dir then flat(dir) else flat(-root.CFrame.LookVector)
	st.rollLockUntil = now + 0.45 -- 12-12(사용자 「구르기 중 평타치면 모션 개판 → 구르기 중엔 공격 못하게」): 구르는 0.45초 동안 평타·스킬 막음
	toPlayer(player, { t = "dash", dir = d, dist = st.stats.dodgeDist, dur = 0.4, roll = true }) -- 12-23 「구르기가 너무 짧다」 10 → 15칸(0.4초) -- 12-11 밤: 0.25 → 0.36초(진짜 구르기 동작과 맞춤) -- 유연성: 구르기 거리 · roll: 구르기 소리
	toPlayer(player, { t = "cd", id = "DODGE", dur = dodgeCd })
	QuestService.progress(player, "dodge")
end

-- 넘버스 사용 효과(12-04): 착용 중인 넘버스만, 스킬 바에서 발동
local function ownsNumbersUse(data, id: string): boolean
	local sk = Equipment.numbersSkill(id)
	if not sk then
		return false
	end
	for _, it in StatCalc.equippedItems(data) do
		if it.numbers == sk.numbers then
			return true
		end
	end
	return false
end
CombatService.ownsNumbersUse = ownsNumbersUse

local function numbersUseImpl(ctx)
	local st, player, root = ctx.st, ctx.player, ctx.root
	local fx = ctx.skill.numbersUse.fx
	local now = os.clock()
	if fx.resDouble then -- 룩베르타의 비둘기 장화(원작): 잠깐 물리 내성·항마력 2배
		local t = st.stats.totals or {}
		st.itemBuffs = st.itemBuffs or {}
		for i = #st.itemBuffs, 1, -1 do
			if st.itemBuffs[i].id == ctx.skillId then
				table.remove(st.itemBuffs, i)
			end
		end
		table.insert(st.itemBuffs, { id = ctx.skillId, stat = "physRes", value = t.physRes or 0, untilT = now + fx.resDouble })
		table.insert(st.itemBuffs, { id = ctx.skillId, stat = "magicRes", value = t.magicRes or 0, untilT = now + fx.resDouble })
		refreshStats(player, false)
		task.delay(fx.resDouble + 0.1, function()
			if states[player] == st then
				refreshStats(player, false)
			end
		end)
		toAll({ t = "burst", pos = root.Position, r = 4, color = Color3.fromRGB(230, 230, 255), dur = 0.4 })
		toPlayer(player, { t = "note", text = string.format("%s · %d초 동안 물리 내성·항마력 2배", ctx.skill.name, fx.resDouble) })
	elseif fx.pushCleanse then -- 수호자의 팔목 보호대(원작): 주변을 밀쳐내고 해로운 효과 해제
		for _, rec in monstersInRadius(root.Position, fx.pushCleanse) do
			MonsterService.knockback(rec, rec.root.Position - root.Position, 10, 0.25)
		end
		st.pPoison = nil
		st.pBleed = nil
		st.slowUntil = 0
		st.rootUntil = 0
		toAll({ t = "disc", pos = root.Position - Vector3.new(0, 2.5, 0), r = fx.pushCleanse, color = Color3.fromRGB(230, 210, 150), dur = 0.4 })
		toPlayer(player, { t = "note", text = ctx.skill.name .. " · 밀쳐내고 해로운 효과 해제" })
	elseif fx.cdCut then -- 파벨러의 고장난 회중시계(원작): 잠깐 스킬 재사용 대기 대폭 감소
		st.cdCut = fx.cdCut[1]
		st.cdCutUntil = now + fx.cdCut[2]
		toAll({ t = "burst", pos = root.Position, r = 3, color = Color3.fromRGB(200, 180, 120), dur = 0.5 })
		toPlayer(player, { t = "note", text = string.format("%s · %d초 동안 스킬 대기 %d%% 감소", ctx.skill.name, fx.cdCut[2], math.floor(fx.cdCut[1] * 100 + 0.5)) })
	end
	return true
end

function CombatService.numbersFx(player: Player)
	local st = states[player]
	return st and st.stats and st.stats.numbersFx or {}
end

local function doSkill(player: Player, st, data, slot: number, aimDir: Vector3, point: Vector3?)
	local id = data.skillBar[slot]
	if type(id) ~= "string" or id == "" then
		return
	end
	if os.clock() < (st.rollLockUntil or 0) then -- 12-12: 구르는 중엔 스킬도 못 씀(동작이 뒤엉켰다)
		return
	end
	local skill, rank, impl
	if string.sub(id, 1, 2) == "N_" then -- 넘버스 사용 효과
		if not ownsNumbersUse(data, id) then
			notify(player, "그 넘버스를 착용하고 있지 않다")
			return
		end
		skill, rank, impl = Equipment.numbersSkill(id), 1, numbersUseImpl
	elseif RaceEnh.getActive(id) then -- 종족 액티브(12-10): 내 종족 + 그 단계까지 새긴 것만
		if not RaceEnh.ownsActive(data, id) then
			return
		end
		skill, rank, impl = RaceEnh.getActive(id), 1, CombatService.raceImpl[id]
	elseif Essences.getActive(id) then -- 정수 액티브: 흡수한 정수(색)에 있는 것만
		if not CombatService.ownsEssenceActive(data, id) then
			return
		end
		skill, rank, impl = Essences.getActive(id), 1, essenceImpl[id]
	else
		skill = Jobs.getSkill(data.job, id)
		rank = data.skills[id] or 0
		if not skill or skill.kind ~= "active" or rank < 1 then
			return
		end
		impl = skillImpl[id]
	end
	if not impl then
		notify(player, "준비 중인 스킬")
		return
	end
	local now = os.clock()
	if now < (st.painUntil or 0) then -- 물약 고통 중엔 스킬도 못 쓴다
		return
	end
	if now < st.stunUntil then
		return
	end
	if now < (st.priestUntil or 0) then -- [폭풍의 제사장](스톰거쉬 정수, 원작): 끝날 때까지 스킬 사용 불가
		notify(player, "폭풍의 제사장 · 스킬 봉인")
		return
	end
	-- 12-16 양손 자유 장착: 방패 스킬(방패 강타·방패 막기)은 어느 손이든 방패를 들어야 쓴다
	if skill.needShield then
		local g = st.stats and st.stats.gear and st.stats.gear.grip
		if g ~= "ws" and g ~= "s1" and g ~= "s2" then
			notify(player, "방패를 들어야 쓸 수 있다")
			return
		end
	end
	-- 충전식(점멸 각성 등): 쓴 충전이 차례로 돌아온다
	local maxCh = if skill.awakenCharges and rank >= 5 then skill.awakenCharges else 1
	if maxCh > 1 then
		local live = {}
		for _, t in st.charges[id] or {} do
			if t > now then
				table.insert(live, t)
			end
		end
		st.charges[id] = live
		if #live >= maxCh then
			return
		end
	elseif (st.cds[id] or 0) > now then
		return
	end
	local cost = math.ceil(skill.cost * (st.stats.costMult or 1) * curseOf(st, now)) -- 「잿불낙인」: 모든 소모 값 1.5배(원작) / 「용의 보주」: 12배
	if skill.transform and st.stats.passives.primalCell then -- [태초의 세포](심해 거인 정수, 원작): 변신 스킬 영혼력 소모 절반
		cost = math.ceil(cost * 0.5)
	end
	if st.freeCast or now < st.freeUntil then -- 마력 과부하·영혼 순환 각성: 비용 0
		cost = 0
	end
	if st.soul < cost then
		notify(player, "영혼력 부족")
		return
	end
	local ch, _, root = getChar(player)
	if not ch or not root then
		return
	end
	if calamityOf(st, now) == "TYPHOON" and math.random() < 0.5 then -- [재해]·태풍: 모든 스킬의 발동률 50%(원작)
		st.cds[id] = now + 1
		toPlayer(player, { t = "note", text = "태풍 · 발동 실패" })
		return
	end

	local ctx = {
		player = player, st = st, char = ch, root = root, aim = aimDir, point = point,
		rank = rank, skill = skill, stats = st.stats, skillId = id,
		rankMult = 1 + Combat.RANK_DAMAGE_PER_RANK * (rank - 1),
	}
	if string.sub(id, 1, 2) == "E_" then -- 정수 강화(12-16): 그 정수 단계마다 위력 +2%
		for _, ess in data.essences do
			if (ess.enh or 0) > 0 and table.find(Essences.activesOf(ess.id, ess.color), id) then
				ctx.rankMult *= EssenceEnh.skillMult(ess.enh)
				break
			end
		end
	end
	if string.sub(id, 1, 2) == "E_" and st.stats.passives.unholy then -- [부정한 자](캠보르미어 정수, 원작): 모든 액티브 스킬 성능 1.5배
		ctx.rankMult *= 1.5
	end
	if string.sub(id, 1, 2) == "E_" and id ~= "E_Bayon_1" and now < (st.transcendUntil or 0) then -- [초월](켬, 바이욘 원작): 다음 액티브 하나의 숨은 능력 개방 → 위력 1.5배(설계)
		ctx.rankMult *= 1.5
		ctx.transcended = true
	end
	castingPlayer = player
	hitOwner = player
	local ok, result = pcall(impl, ctx)
	castingPlayer = nil
	hitOwner = nil
	if not ok then
		warn("[CombatService] 스킬 오류", id, result)
		return
	end
	QuestService.progress(player, "skill") -- 초보자 퀘스트 「스킬 써 보기」: 대상이 없어도 눌러 봤으면 인정
	if result == false then
		return -- 발동 조건이 안 맞음(대상 없음 등): 비용·쿨타임을 쓰지 않는다
	end
	if ctx.transcended then
		st.transcendUntil = 0
		toPlayer(player, { t = "note", text = "초월 · 숨은 능력" })
	end
	if cost == 0 and skill.cost > 0 and st.freeCast then
		st.freeCast = false
	end
	st.soul -= cost
	ctx.paidCost = cost -- [어미새](인면조): 소환수가 사라지면 80% 환급
	local cdLeft = skill.cd * (ctx.cdMult or 1) -- 급소 찌르기 각성 등: 쿨 일부 돌려받기
	if now < (st.cdCutUntil or 0) and string.sub(id, 1, 2) ~= "N_" then -- 파벨러의 고장난 회중시계
		cdLeft *= 1 - (st.cdCut or 0)
	end
	local scp = st.stats.passives.shortCircuit
	if scp and string.sub(id, 1, 2) == "E_" then -- [합선지대](기가제르오스 정수, 원작): 스킬 쿨타임 감소
		cdLeft *= 1 - scp.cdRed
	end
	if maxCh > 1 then
		local live = st.charges[id]
		local latest = now
		for _, t in live do
			latest = math.max(latest, t)
		end
		table.insert(live, latest + skill.cd)
		cdLeft = 0
		if #live >= maxCh then
			cdLeft = math.huge
			for _, t in live do
				cdLeft = math.min(cdLeft, t - now)
			end
		end
	end
	st.cds[id] = now + cdLeft
	for _, f in CombatService.skillListeners do
		task.spawn(f, player, id)
	end
	local jp = st.jobPassives
	st.castCount += 1
	if jp.M_Overload and jp.M_Overload >= 5 and st.castCount % 3 == 0 then -- 마력 과부하 각성: 3번마다 다음 스킬 비용 0
		st.freeCast = true
	end
	if jp.M_SoulCycle and jp.M_SoulCycle >= 5 and st.soul < 1 and now >= st.soulCycleCd then -- 영혼 순환 각성
		st.freeUntil = now + 3
		st.soulCycleCd = now + 60
		toPlayer(player, { t = "note", text = "영혼 순환 · 3초간 비용 0" })
	end
	syncResources(player, st)
	toPlayer(player, { t = "cd", id = id, dur = cdLeft })
end

-- 흡수한 정수(그 색)에 이 액티브가 있나
function CombatService.ownsEssenceActive(data, activeId: string): boolean
	for _, ess in data.essences do
		if table.find(Essences.activesOf(ess.id, ess.color), activeId) then
			return true
		end
	end
	return false
end

-- 기력을 쓴 뒤: 0이면 1.5초 탈진(문턱), 5% 이하면 업적
function CombatService.afterStaminaUse(player: Player, st)
	local stMax = st.staminaMax or 0
	if stMax <= 0 then
		return
	end
	local now = os.clock()
	if st.stamina <= 0.5 and now >= st.exhaustedUntil then
		st.stamina = 0
		st.exhaustedUntil = now + 1.5
		st.sprinting = false
		toPlayer(player, { t = "note", text = "탈진", kind = "warn" })
	end
	if st.stamina <= stMax * 0.05 then
		AchievementService.unlock(player, "stamina5")
	end
end

-- 스킬 바 칸 바꾸기(스킬 창·정수 창이 부름): 배운 직업 스킬이나 흡수한 정수 액티브만, 같은 스킬이 다른 칸에 있으면 자리 바꿈
local function setSkillSlot(player: Player, slot: any, id: any)
	if type(slot) ~= "number" or slot ~= math.floor(slot) or slot < 1 or slot > Progression.SKILL_BAR_SLOTS or type(id) ~= "string" then
		return
	end
	local data = PlayerData.get(player)
	if not data then
		return
	end
	if id ~= "" then
		if string.sub(id, 1, 2) == "N_" then -- 넘버스 사용 효과: 착용 중인 것만
			if not ownsNumbersUse(data, id) then
				return
			end
		elseif RaceEnh.getActive(id) then -- 종족 액티브(12-10)
			if not RaceEnh.ownsActive(data, id) then
				return
			end
		elseif Essences.getActive(id) then
			if not CombatService.ownsEssenceActive(data, id) then
				return
			end
		else
			local skill = Jobs.getSkill(data.job, id)
			if not skill or skill.kind ~= "active" or (data.skills[id] or 0) < 1 then
				return
			end
		end
	end
	PlayerData.update(player, function(d)
		local prev = d.skillBar[slot] or ""
		if id ~= "" then
			for i = 1, Progression.SKILL_BAR_SLOTS do
				if i ~= slot and d.skillBar[i] == id then
					d.skillBar[i] = if prev ~= "" then prev else nil
				end
			end
		end
		d.skillBar[slot] = if id ~= "" then id else nil
	end)
	if id ~= "" then
		QuestService.progress(player, "skillSlot") -- 12-16 튜토리얼: 배운 스킬을 스킬 바에
	end
end
CombatService.setSkillSlot = setSkillSlot

local function onAction(player: Player, kind: any, arg: any, aim: any, point: any)
	if type(kind) ~= "string" then
		return
	end
	local data = PlayerData.get(player)
	local st = states[player]
	if not data or not st or not st.stats then
		return
	end
	if data.job == "" and kind ~= "sprint" and kind ~= "dodge" then -- 전직 전: 달리기·구르기만
		return
	end
	if kind == "sprint" then
		st.sprinting = arg == true
		return
	end
	if kind == "beamAim" then -- 12-23 비전 광선: 쏘는 동안 조준점이 따라간다(쏘는 중이 아니면 버림)
		if st.beaming and finiteVec(point) then
			st.beamPoint = point
		end
		return
	end
	local _, _, root = getChar(player)
	if not root then
		return
	end

	local look = flat(root.CFrame.LookVector)
	local aimDir = cleanDir(aim) or look
	local pt = if finiteVec(point) then point else nil
	if pt and (pt - root.Position).Magnitude > 3 then
		aimDir = (pt - root.Position).Unit
	end

	-- 12-19 빈손(무기·방패 둘 다 없음)이면 평타·직업 스킬이 안 나간다(정수 스킬은 무기와 상관없어 그대로). 안내는 화면이 띄움
	if (kind == "basic" or kind == "skill" or kind == "draw") and (st.stats.gear and st.stats.gear.grip or "none") == "none" then
		local sid = kind == "skill" and type(arg) == "number" and data.skillBar and data.skillBar[arg] or nil
		if kind ~= "skill" or not (sid and Essences.getActive(sid)) then
			return
		end
	end
	if st.beaming and (kind == "basic" or kind == "skill" or kind == "draw") then -- 12-23 비전 광선을 쏘는 동안은 구르기로만 끊는다(동작이 뒤엉켰다)
		return
	end
	if kind == "basic" or kind == "skill" or kind == "draw" then -- 12-14 활 메기: 쏘거나 스킬을 쓰면 등의 활을 손으로
		BowCarry.draw(player.Character)
	end
	if kind == "basic" then
		doBasic(player, st, data, aimDir)
	elseif kind == "draw" then
		doDraw(player, st, data)
	elseif kind == "loose" then
		doLoose(player, st, data, aimDir)
	elseif kind == "dodge" then
		doDodge(player, st, cleanDir(arg))
	elseif kind == "skill" then
		if type(arg) == "number" and arg >= 1 and arg <= Progression.SKILL_BAR_SLOTS and arg == math.floor(arg) then
			if (st.cds[data.skillBar[arg]] or 0) <= os.clock() then -- 쿨이 도는 스킬을 잘못 눌러 당기던 게 풀리지 않게
				endDraw(player, st)
			end
			doSkill(player, st, data, arg, aimDir, pt)
		end
	end
end

-- 스튜디오 테스트·개발 명령에서 쓰는 열쇠
-- 정수 액티브를 비용·쿨 없이 바로 써 보기(/ecast)
function CombatService.testEssence(player: Player, activeId: string): string
	local impl = essenceImpl and essenceImpl[activeId]
	local skill = Essences.getActive(activeId)
	local st = states[player]
	local ch, _, root = getChar(player)
	if not impl or not skill or not st or not st.stats or not root then
		return "없음"
	end
	local look = flat(root.CFrame.LookVector)
	local ctx = {
		player = player, st = st, char = ch, root = root, aim = look, point = nil,
		rank = 1, skill = skill, stats = st.stats, rankMult = 1,
	}
	castingPlayer = player
	hitOwner = player
	local ok, result = pcall(impl, ctx)
	castingPlayer = nil
	hitOwner = nil
	return if not ok then "오류 " .. tostring(result) elseif result == false then "발동 안 함" else "ok"
end
CombatService.getState = getState
-- 소모품(12-04): 회복 물약(고통) · 비약·스크롤(일시 효과) · 라이트닝 스크롤. 횃불은 ConsumableService 가 붙인다
-- 반환: 썼는지, 못 쓴 이유
function CombatService.useConsumable(player: Player, c, look: Vector3?): (boolean, string?)
	local st = states[player]
	local _, hum, root = getChar(player)
	if not st or not st.stats or not hum or not root or hum.Health <= 0 then
		return false, nil
	end
	local now = os.clock()
	if now < st.downedUntil then
		return false, "쓰러진 상태에서는 쓸 수 없다"
	end
	if c.kind == "potion" then
		if now < (st.potionCd or 0) then
			return false, string.format("물약은 %d초 뒤에", math.ceil(st.potionCd - now))
		end
		st.potionCd = now + Consumables.POTION_CD
		toPlayer(player, { t = "cd", id = "POTION", dur = Consumables.POTION_CD })
		-- 원작: 상처에 바르면 피가 끓으며 빠르게 재생되지만 아프다 → 잃은 체력이 많을수록 오래 아프다
		local missing = 1 - hum.Health / math.max(1, hum.MaxHealth)
		local pain = math.min(Consumables.PAIN_MAX, Consumables.PAIN_BASE + Consumables.PAIN_PER_MISSING * missing)
		st.painUntil = math.max(st.painUntil or 0, now + pain)
		local total = hum.MaxHealth * c.heal
		toAll({ t = "burst", pos = root.Position, r = 3, color = c.color, dur = 0.5 })
		toPlayer(player, { t = "note", text = string.format("%s · 아프다 (%.1f초)", c.name, pain) })
		task.spawn(function()
			local ticks = 10
			for _ = 1, ticks do
				task.wait(Consumables.POTION_TIME / ticks)
				if states[player] ~= st then
					return
				end
				CombatService.heal(player, total / ticks)
			end
		end)
		return true, nil
	elseif c.effect == "lightning" then
		local dir = flat(look or root.CFrame.LookVector)
		local best, bd = nil, math.huge
		for _, rec in monstersInCone(root.Position, dir, c.range, 40) do
			local d = flatDist(rec.root.Position, root.Position)
			if d < bd and not rec.def.dummy then
				best, bd = rec, d
			end
		end
		if not best then
			return false, "번개를 내리칠 적이 없다"
		end
		toAll({ t = "beam", a = root.Position + Vector3.new(0, 2, 0), b = best.root.Position, w = 0.6, h = 0.6, color = c.color, dur = 0.25 })
		hitMonster(player, st, best, c.value, { magic = true, element = "lightning" })
		return true, nil
	elseif c.stat or c.effect then -- 비약·보조 스크롤: 같은 걸 또 쓰면 시간만 새로
		st.itemBuffs = st.itemBuffs or {}
		for i = #st.itemBuffs, 1, -1 do
			if st.itemBuffs[i].id == c.id then
				table.remove(st.itemBuffs, i)
			end
		end
		table.insert(st.itemBuffs, { id = c.id, stat = c.stat, effect = c.effect, value = c.value, untilT = now + c.dur })
		refreshStats(player, false)
		toPlayer(player, { t = "note", text = c.name .. " · " .. c.desc })
		task.delay(c.dur + 0.1, function()
			if states[player] == st then
				refreshStats(player, false)
			end
		end)
		return true, nil
	end
	return true, nil
end

CombatService.refreshStats = refreshStats
-- 종족 강화 영혼수·정령(12-10)이 때릴 때: 내 공격력 × mult (은신은 풀지 않음)
function CombatService.companionHit(player: Player, rec, mult: number, opts)
	local st = states[player]
	if not st or not st.stats or rec.dead then
		return nil
	end
	opts = opts or {}
	opts.keepStealth = true
	return hitMonster(player, st, rec, mult, opts)
end
CombatService.monstersInRadius = monstersInRadius
CombatService.nearestMonster = nearestMonster
CombatService.fxAll = toAll
CombatService.state = function(player: Player)
	return states[player]
end

function CombatService.statsOf(player: Player) -- 지금 전투 수치(디버그·필드 효과 확인용)
	local st = states[player]
	return st and st.stats
end
CombatService.onAction = onAction

function CombatService.start()
	fxFolder = Workspace:FindFirstChild("CombatFX") :: Folder
	if not fxFolder then
		fxFolder = Instance.new("Folder")
		fxFolder.Name = "CombatFX"
		fxFolder.Parent = Workspace
	end

	skillImpl = SkillsFactory(api)
	essenceImpl = EssenceSkillsFactory(api)
	Remotes.SetSkillSlot.OnServerEvent:Connect(setSkillSlot)
	Workspace:SetAttribute("ResourceMode", Combat.currentModeName())

	MonsterService.damagePlayer = CombatService.damagePlayer
	MonsterService.statusPlayer = CombatService.applyPlayerStatus
	-- [원죄 포식](길티고스 정수, 원작: 먹으면 강해진다): 15m 안에서 몬스터가 쓰러지면 체력 3% + 20초 공격력 +4%(최대 5번)
	table.insert(MonsterService.killListeners, function(rec)
		if rec.def.dummy or not rec.root then
			return
		end
		for player, st in states do
			if st.stats and st.stats.passives.devour and player.Parent then
				local _, hum, root = getChar(player)
				if hum and root and hum.Health > 0 and (root.Position - rec.root.Position).Magnitude <= 15 then
					local now = os.clock()
					st.devourN = if now < (st.devourUntil or 0) then math.min(5, (st.devourN or 0) + 1) else 1
					st.devourUntil = now + 20
					hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * 0.03)
					toPlayer(player, { t = "note", text = "원죄 포식 " .. st.devourN })
				end
			end
		end
	end)
	MonsterService.isHidden = function(player: Player)
		local st = states[player]
		local now = os.clock()
		return st ~= nil and (st.smokedUntil > now or st.stealthUntil > now or st.downedUntil > now)
	end
	-- 12-11 PvP: 대리(isPlayer)에게 거는 상태 이상은 진짜 탐험가 상태 이상으로(제어 절반 · 지속 피해 70% — PvPService)
	for name, kind in { applySlow = "slow", applyRoot = "root", applyStun = "stun", applyFreeze = "freeze", applyFear = "fear", applyPoison = "poison", applyBurn = "burn", applyBleed = "bleed" } do
		local orig = api[name]
		api[name] = function(rec, ...)
			if type(rec) == "table" and rec.isPlayer then
				local f = CombatService.pvpStatus
				if f then
					local args = { ... }
					if kind == "slow" then
						f(rec, kind, args[1], args[2])
					elseif kind == "poison" or kind == "burn" or kind == "bleed" then
						f(rec, kind, args[2], args[3]) -- (owner, dps, dur)
					else
						f(rec, kind, args[1])
					end
				end
				return
			end
			return orig(rec, ...)
		end
	end
	MonsterService.onDamaged = function(attacker: Player?, rec, amount: number, crit: boolean)
		if attacker and attacker.Parent then
			toPlayer(attacker, { t = "dmg", pos = rec.root.Position + Vector3.new(0, 4 * rec.def.scale, 0), a = amount, c = crit, p = rec.root.Position, m = rec.model })
		end
	end

	Remotes.CombatAction.OnServerEvent:Connect(onAction)

	for _, p in Players:GetPlayers() do
		hookPlayer(p)
	end
	Players.PlayerAdded:Connect(hookPlayer)
	Players.PlayerRemoving:Connect(function(p)
		states[p] = nil
	end)
	task.spawn(regenLoop)
end

return CombatService
