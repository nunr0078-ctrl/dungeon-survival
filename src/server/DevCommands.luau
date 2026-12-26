-- 개발 전용 채팅 명령 (스튜디오에서만 켜진다. 출시 빌드에서는 동작하지 않음)
--   /loadout [레벨] [랭크]  직업 스킬 12개 전부 배우기(기본 3랭크) + 스킬 바에 액티브 앞 6개 (기본 Lv 34)
--   /lv 숫자         레벨 설정
--   /arena           1층 수정동굴 무작위 위치로 입장
--   /regen [시드]    1층 지형을 새로 만든다
--   /lord            계층군주 경보(수정이 붉게) 켜고 끄기
--   /portal          가장 가까운 포탈 비석 앞으로
--   /heal            체력·자원 가득
--   /killall         몬스터 전부 제거 (리스폰 없음)
--   /slay            둘레 몬스터를 전부 내가 잡은 것으로(문 열림 · 전리품 · 보스 뒤처리 확인용)
--   /mode soul|soul_stamina   전투 자원 방식 바꾸기
--   /essence 정수id [색]   정수를 가방에 넣기(흡수할지 물어봄) — 정수 id는 Config/Essences.luau(몬스터 id와 같음, 오크 히어로 OrcHero)
--   /ecast 액티브id  정수 액티브를 비용·쿨 없이 바로 써 보기(예: E_OrcHero_3)
--   /gear [단계] [부위]  장비 하나 받기(부위 없으면 무작위) · /gearset [단계]  내 직업 무기+방패+방어구 5+반지 한 벌
--   /consumables [개수]  소모품 13종 전부 받기
--   /snap · /restore  내 기록 찍어 두기 · 되돌리기(시험 전후)
--   /daily <종류|all> [수]  오늘의 목표 진행 올리기(시험용)
--   /mats [단계] [개수]  그 단계 소재 전부 받기(음수면 빼기) · /numbers [번호]  넘버스 받기(번호 없으면 1차 20종 전부)
--   /setess id[:색],...  흡수한 정수를 바로 바꿔 끼우기(테스트, 칸 제한 없음) — 비우면 지금 목록·패시브만
--   /droprate 배수   정수 드롭률 배수(테스트용, 기본 1)
--   /manastone 개수 [등급]  마석 주기(등급 없으면 9~1등급 전부 그 개수씩) · /rmticket [개수]  정수 지우기권
--   /soulstone 개수  영혼석(유료 재화) 주기
--   /stats           메인 스탯·전투 수치를 출력 창에 찍기
--   /ach 업적id      업적 강제 달성
--   /vfx [이름|all|list] [크기]  이펙트 시험장(내 앞에서 재생) · /vfxslow n  이펙트만 n배 느리게 · /vfxtone 채도 색밝기 빛  전체 톤
--   /pass 키         게임패스 켜고 끄기(VIP · Exp2x · EssenceDrop2x, 시험용 · 저장 안 됨)
--   /exp 양          경험치 주기(레벨 업 로그·정수 칸 확인)
--   /killnear [n]    가까운 몬스터 n마리를 내가 잡은 것으로 처리(정수·마석·경험치·업적 확인, 기본 1)
--   /elite [몬스터id]  앞에 정예 하나 소환(기본 Ghoul) · /elitechance 0~1  무리 정예 확률 바꾸기
--   /spawn [몬스터id]  앞에 보통 몬스터 하나 소환 · /god  받는 피해 무시 켜고 끄기(테스트용)
--   /runtime 초   지금 판 남은 시간을 이만큼으로(1시간 끝 귀환 확인) · /down  쓰러지기(쓰러짐 확인) · /selfhit 비율  내게 피해
--   /f2 [N]  2층 지역으로 바로(판 시작) · /regen2 [N]  2층 지역 새로 만들기
--   /f3 [N|E|S|W|WITCH|ORC|TEMPLE|REED]  3층 도착 지점·필드로 바로 · /regen3  3층 새로 만들기
--   /f4 [단계] [시련]  4층 천공의 탑으로(시련: COURAGE·ENDURANCE·HEAT·COLD·GRIEF·RARE5 / 다음 문: WISDOM·FATE·SPECIAL / 운명 결과: LOCKED·RESET·TRIAL·RARE5FATE / 히든 필드: LARKAZ·ARENA·GARDEN)
--   /f5 [START|HELLFIRE|WRAITH|FROST|SHARD|LAKE|CAMP|BEAST|BURST|IFRIT|SOUL|ROPE|ROAD|MIRROR|WASTE|FOREST|HOUSE|CELLAR|STELE|ASH|LAVA|ALTAR|MILA|QUAKE|REGEN]  5층 대마경으로(협곡·원반·보스·로프·용암 길 / 불의 거울과 그 안의 자리 / 밀라로든의 거울·땅울림·새로 만들기)
--   /f6 [RAIMIA|PARUNE|GATE|GRANDROCK|DEEP|ATLANTE|WAVE]  6층 대해 섬으로(DEEP: 붉은 바위섬 해금 건너뛰고 유적지로, ATLANTE: 아틀란테로)
--   /f7 [CANYON|ESTUARY|PANTELION|DRAGON|GREY|NEST|IMMORTAL|ICE|CAVE|EYE|BOTTOM]  7층 암흑대륙·아이스록 필드로 · /f7raid  쓰러진 레이드 다시
--   /storm  6층 네 번째 웨이브(스톰거쉬) · /giant  아틀란테 심해 거인
--   /skull [curse]  해골섬 카타코마(저주 넷) · /doom [arta|beast]  종말의 기억
--   /hall [EARTH|WATER|FIRE|WIND|GATE]  이터널 홀 · /prime  원시 정령의 땅
--   /f9 [ANCIENT|OLDROCK|VENOM|DREAM|BONE|POND|ARENA|ALTAR|GATE]  9층 별무덤 · /meteor  내 자리에 운석 · /altar n  태고의 제단 충전
--   /f10 [NEST|SWAMP|SPIRE|BRIDGE|PLAZA|DOOR]  10층 심연 · /noctar  녹타르 다시 · /abysskey  문 열쇠 받기 · /abyssroom  심연의 방으로
--   /f8  8층 여명의 땅 · /rift [KALHEUM|REDDRAGON|NECROPOLIS|KINGSNEST|FROSTLORD|HELLCASTLE]  새 균열 열고 들어가기(HELLCASTLE = 9층) · /riftboss  수호자 방 앞으로
--   /f3 [N|E|S|W|WITCH|TEMPLE|ORC|REED|GARDEN|LOOK|DOOR]  3층 자리로(GARDEN 오두막 꽃밭 · LOOK 언덕 전망 자리(오로라와 눈) · DOOR 빛나는 나무 앞)
--   /orcstones 개수  대전사의 마석 · /eye 초  마녀의 눈 시간 덮어쓰기(빈칸이면 원래대로) · /hurtnear 비율  가까운 몬스터 체력 깎기
--   /resetjob · /ticket · /wipe   직업 비우기 · 직업 초기화권 +1 · 데이터 처음 상태로
--   /hof [clears|robux 숫자]  명예의 전당: 내 기록 바로 올리고 1등 다시 읽기(숫자 주면 그 기록을 먼저 바꿈)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local CombatService = require(script.Parent.CombatService)
local MonsterService = require(script.Parent.MonsterService)
local Floor1Service = require(script.Parent.Floor1Service)
local EssenceService = require(script.Parent.EssenceService)
local AchievementService = require(script.Parent.AchievementService)
local DungeonRun = require(script.Parent.DungeonRunService)
local Floor2Service = require(script.Parent.Floor2Service)
local Floor3Service = require(script.Parent.Floor3Service)
local Floor4Service = require(script.Parent.Floor4Service)
local Floor5Service = require(script.Parent.Floor5Service)
local Floor6Service = require(script.Parent.Floor6Service)
local Floor7Service = require(script.Parent.Floor7Service)
local Floor8Service = require(script.Parent.Floor8Service)
local Floor9Service = require(script.Parent.Floor9Service)
local Floor9Hidden = require(script.Parent.Floor9Hidden)
local Floor10Service = require(script.Parent.Floor10Service)
local RiftService = require(script.Parent.RiftService)
local HallOfFameService = require(script.Parent.HallOfFameService)
local HardService = require(script.Parent.HardService)

local snaps: { [Player]: any } = {} -- /snap 으로 찍어 둔 기록
local PvPService = require(script.Parent.PvPService)
local TradeService = require(script.Parent.TradeService)
local MarketService = require(script.Parent.MarketService)
local Floor3 = require(ReplicatedStorage.Shared.Config.Floor3)
local Floor5 = require(ReplicatedStorage.Shared.Config.Floor5)
local Floor6 = require(ReplicatedStorage.Shared.Config.Floor6)
local Rifts = require(ReplicatedStorage.Shared.Config.Rifts)
local StatCalc = require(ReplicatedStorage.Shared.StatCalc)
local Stats = require(ReplicatedStorage.Shared.Config.Stats)

local DevCommands = {}

local function say(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

local function handle(player: Player, message: string)
	local cmd, rest = message:match("^/(%w+)%s*(.*)$")
	if not cmd then
		return
	end
	cmd = cmd:lower()
	local data = PlayerData.get(player)

	if cmd == "loadout" or cmd == "lv" then
		if not data or data.job == "" then
			return say(player, "먼저 직업을 고르세요", "warn")
		end
		local a1, a2 = rest:match("^(%d+)%s*(%d*)")
		local level = tonumber(a1) or (if cmd == "loadout" then 34 else data.level)
		local rank = math.clamp(tonumber(a2) or 3, 1, Progression.SKILL_MAX_RANK)
		level = math.clamp(math.floor(level), 1, Progression.MAX_LEVEL)
		PlayerData.update(player, function(d)
			d.level = level
			d.exp = 0
			if cmd == "loadout" then
				local slot = 0
				d.skillBar = {}
				for _, skill in Jobs.list[d.job].skills do
					d.skills[skill.id] = rank
					if skill.kind == "active" and slot < Progression.SKILL_BAR_SLOTS then
						slot += 1
						d.skillBar[slot] = skill.id
					end
				end
			end
		end)
		PlayerData.bumpStats(player)
		CombatService.refreshStats(player, true)
		say(player, "Lv " .. level, "reward")
	elseif cmd == "setjob" then -- /setjob Warrior|Mage|Archer|Rogue  직업 바로 바꾸기(12-11 애니메이션 확인용) + 그 직업 장비 한 벌은 /gearset
		local id = rest:sub(1, 1):upper() .. rest:sub(2):lower()
		if not Jobs.list[id] then
			say(player, "직업 이름: Warrior · Mage · Archer · Rogue")
		else
			local starter = Jobs.starterSkill(id)
			PlayerData.update(player, function(d)
				d.job = id
				d.skills = {}
				d.skillBar = {}
				if starter then
					d.skills[starter.id] = 1
					d.skillBar[1] = starter.id
				end
			end)
			say(player, "직업 → " .. Jobs.list[id].name .. " (장비는 /gearset)")
		end
	elseif cmd == "resetjob" then -- 테스트용: 직업 비우기(교관 전직 확인)
		PlayerData.update(player, function(d)
			d.job = ""
			d.skills = {}
			d.skillBar = {}
			d.quests.beginner = { step = 0, prog = 0 }
		end)
		say(player, "직업 초기화")
	elseif cmd == "hof" then -- 명예의 전당: 기록 올리고 다시 읽기
		local key, num = rest:match("^(%a+)%s+(%d+)")
		local n = tonumber(num)
		if (key == "clears" or key == "robux") and n then
			PlayerData.update(player, function(d)
				d.hof = d.hof or { clears = 0, robux = 0 }
				d.hof[key] = n
			end)
		end
		task.spawn(HallOfFameService.forceRefresh)
		say(player, "명예의 전당 갱신", "reward")
	elseif cmd == "hard" then -- /hard on|off  이 서버를 하드 서버로(스튜디오에선 서버 이동이 안 돼서, 12-11)
		local on = rest:lower():match("off") == nil
		HardService.setHard(on)
		say(player, if on then "하드 서버 켜짐 · 몬스터 하드 배율" else "하드 서버 꺼짐", "reward")
	elseif cmd == "looter" then -- /looter n  약탈자 낙인·악명 n(0이면 지움) — 이름표·현상수배소 확인용(12-11)
		local n = math.max(0, math.floor(tonumber(rest:match("%d+")) or 3))
		PvPService.devMark(player, n)
		say(player, if n > 0 then "약탈자 낙인 · 악명 " .. n else "낙인 지움", "reward")
	elseif cmd == "vfx" then -- /vfx [이름|all|list] [크기]  이펙트 시험장(12-11): 내 앞에서 재생 · all 은 전부 차례로 · list 는 이름 목록
		local name, arg = rest:match("^(%S*)%s*(%S*)")
		Remotes.CombatEvent:FireClient(player, { t = "vfx", name = if name == "" or name == nil then "all" else name, arg = tonumber(arg) })
	elseif cmd == "vfxslow" then -- /vfxslow n  이펙트만 n배 느리게(1 = 원래대로) — 한 장면씩 확인용
		Remotes.CombatEvent:FireClient(player, { t = "vfx", slow = math.clamp(tonumber(rest:match("[%d%.]+")) or 1, 1, 20) })
	elseif cmd == "bagtrim" then -- /bagtrim  가방에서 「착용하지 않은 장비」를 전부 지운다(시험하다 쌓인 장비로 과적일 때. 되돌릴 수 없음)
		local n = 0
		PlayerData.update(player, function(d)
			local worn = {}
			for _, uid in d.equipped or {} do
				worn[uid] = true
			end
			local keep = {}
			for _, it in d.equipment or {} do
				if worn[it.uid] then
					table.insert(keep, it)
				else
					n += 1
				end
			end
			d.equipment = keep
		end)
		require(script.Parent.EquipmentService).push(player)
		PlayerData.bumpStats(player)
		say(player, string.format("착용하지 않은 장비 %d개를 지웠다", n), "reward")
	elseif cmd == "vfxtone" then -- /vfxtone [채도 밝기색 빛 크기]  이펙트 전체 톤(12-11 3차). 예: /vfxtone 0.88 0.95 0.95 1.25 · 인자 없으면 기본값 · /vfxtone 1 1 1 = 톤 없음
		local a, b, c, d = rest:match("^%s*([%d%.]*)%s*([%d%.]*)%s*([%d%.]*)%s*([%d%.]*)")
		Remotes.CombatEvent:FireClient(player, { t = "vfx", tone = { tonumber(a), tonumber(b), tonumber(c), tonumber(d) } })
	elseif cmd == "pass" then -- /pass VIP|Exp2x|EssenceDrop2x  게임패스 켜고 끄기(12-11 8단계, 스튜디오 시험용 — 저장 안 됨)
		local key = rest:match("%S+") or "VIP"
		local on = not player:GetAttribute("Pass_" .. key)
		player:SetAttribute("Pass_" .. key, if on then true else nil)
		say(player, string.format("게임패스 %s %s", key, if on then "켬" else "끔"), "reward")
	elseif cmd == "pkkill" then -- /pkkill n  플레이어를 n명 처치한 걸로(업적 「첫 플레이어 처치」「10회」 확인용, 12-11)
		local n = math.max(1, math.floor(tonumber(rest:match("%d+")) or 1))
		PvPService.devKill(player, n)
		local d = PlayerData.get(player)
		say(player, "플레이어 처치 누적 " .. tostring(d and d.pk and d.pk.kills or 0), "reward")
	elseif cmd == "marketbot" then -- /marketbot  시험 상인이 거래소에 물건 3개를 올림(12-11, 스튜디오만 — 혼자서 사기 확인용)
		MarketService.devListings(player)
	elseif cmd == "tradebot" then -- /tradebot  시험 상인과 1:1 거래 창 열기(12-11, 스튜디오만 — 혼자서 거래 흐름 확인용)
		TradeService.devBot(player)
	elseif cmd == "named" then -- /named [층]  그 층 네임드 바로 깨우기(비우면 지금 층)
		local floor = tonumber(rest:match("%d+")) or player:GetAttribute("RunFloor") or 1
		local ok, msg = HardService.forceNamed(floor)
		say(player, (if ok then "네임드 깨움: " else "네임드 실패: ") .. tostring(msg), if ok then "reward" else "warn")
	elseif cmd == "rollsfx" then -- /rollsfx 1~3  구르기 소리 후보 바꿔 듣기(12-10)
		local n = math.clamp(tonumber(rest:match("%d+")) or 1, 1, 3)
		player:SetAttribute("RollSfx", n)
		say(player, "구르기 소리 " .. n .. "번")
	elseif cmd == "request" then -- /request [clear]  주기 의뢰 바로 채우기(12-18 확인용) · clear = 모두 지움
		local RequestService = require(script.Parent.RequestService)
		if rest:match("clear") then
			PlayerData.update(player, function(d)
				d.requests = { list = {}, nextAt = 0, seq = (d.requests and d.requests.seq) or 0 }
			end)
		end
		RequestService.devFill(player)
		say(player, "주기 의뢰 채움")
	elseif cmd == "quest" then -- /quest n  초보자 퀘스트 n단계로(12-10 튜토리얼 확인용, 0 = 시작 전)
		local n = tonumber(rest:match("%d+")) or 1
		local Quests = require(ReplicatedStorage.Shared.Config.Quests)
		PlayerData.update(player, function(d)
			d.quests.beginner = { step = n, prog = 0, v = Quests.beginner.version }
		end)
		say(player, "초보자 퀘스트 " .. n .. "단계")
	elseif cmd == "codexdone" then -- /codexdone 장id  도감 장 하나를 완성한 셈(사서 보상 확인용, 예: /codexdone F1)
		local id = rest:match("%S+") or "F1"
		PlayerData.update(player, function(d)
			d.codex = d.codex or { kills = {}, ess = {}, done = {} }
			d.codex.done = d.codex.done or {}
			d.codex.claimed = d.codex.claimed or {}
			d.codex.done[id] = os.time()
			d.codex.claimed[id] = nil
		end)
		local CodexService = require(script.Parent.CodexService)
		CodexService.snapshot(player)
		player:SetAttribute("CodexReward", (player:GetAttribute("CodexReward") or 0) + 1)
		say(player, "도감 " .. id .. " 완성 처리")
	elseif cmd == "raceenh" then -- /raceenh n [속성|영혼수]  종족 강화 n단계로(12-10 확인용, 예: /raceenh 3 wolf · /raceenh 6 fire)
		local n = math.clamp(tonumber(rest:match("%d+")) or 0, 0, 6)
		local pick = rest:match("%a+")
		local RaceEnh = require(ReplicatedStorage.Shared.Config.RaceEnh)
		PlayerData.update(player, function(d)
			d.raceEnh = d.raceEnh or { stage = 0, runes = {} }
			d.raceEnh.stage = n
			if pick and RaceEnh.BEASTS[pick] then
				d.raceEnh.beast = pick
			elseif pick and table.find(RaceEnh.ELEMENTS, pick) then
				d.raceEnh.el = pick
			end
			RaceEnh.recompute(d)
		end)
		PlayerData.bumpStats(player)
		CombatService.refreshStats(player, false)
		say(player, "종족 강화 " .. n .. "단계", "reward")
	elseif cmd == "setrace" then -- /setrace Human|Barbarian|Beastkin|Fairy|Dwarf  종족 바로 바꾸기(12-10 종족 강화 확인용, 기본값 다시 굴림)
		local Races = require(ReplicatedStorage.Shared.Config.Races)
		local Stats = require(ReplicatedStorage.Shared.Config.Stats)
		local want = rest:match("%a+") or ""
		if not Races.list[want] then
			say(player, "종족 id: Human Barbarian Beastkin Fairy Dwarf", "warn")
		else
			PlayerData.update(player, function(d)
				d.race = want
				d.stats.race = Stats.rollRace(want, Random.new())
				require(script.Parent.RaceEnhService).onRaceChanged(d)
			end)
			PlayerData.bumpStats(player)
			CombatService.refreshStats(player, false)
			say(player, "종족 → " .. want, "reward")
		end
	elseif cmd == "curse" then -- /curse n  저주 흔적 +n(12-10 신전 정화 확인용, 0 이면 비움)
		local n = tonumber(rest:match("%d+")) or 1
		if n == 0 then
			PlayerData.update(player, function(d)
				d.curse = { stacks = 0 }
			end)
			PlayerData.bumpStats(player)
			CombatService.refreshStats(player, false)
		else
			local CS = require(script.Parent.CurseService)
			for _ = 1, n do
				CS.add(player, "시험 저주")
			end
		end
	elseif cmd == "snap" or cmd == "restore" then -- /snap  내 기록을 통째로 찍어 둠 · /restore  찍어 둔 때로 되돌림(12-23, 시험이 진짜 기록에 남지 않게)
		local function deep(t)
			if type(t) ~= "table" then
				return t
			end
			local o = {}
			for k, v in t do
				o[k] = deep(v)
			end
			return o
		end
		if cmd == "snap" then
			snaps[player] = deep(data)
			say(player, "기록을 찍어 뒀다")
		elseif snaps[player] then
			PlayerData.update(player, function(d)
				table.clear(d)
				for k, v in deep(snaps[player]) do
					d[k] = v
				end
			end)
			PlayerData.bumpStats(player)
			CombatService.refreshStats(player, true)
			require(script.Parent.EquipmentService).push(player)
			say(player, "기록을 되돌렸다", "reward")
		else
			say(player, "먼저 /snap", "warn")
		end
	elseif cmd == "gold" then -- /gold n  골드 +n(12-10 종족 강화 비용 확인용, 비우면 1천만)
		local n = tonumber(rest:match("%d+")) or 10000000
		PlayerData.update(player, function(d)
			d.gold += n
		end)
		say(player, "골드 +" .. n, "reward")
	elseif cmd == "riftstone" then -- /riftstone n  균열석(12-10)
		local n = tonumber(rest:match("%d+")) or 10
		PlayerData.update(player, function(d)
			d.items.RiftStone = (d.items.RiftStone or 0) + n
		end)
		local ok, eq = pcall(require, script.Parent.EquipmentService)
		if ok then
			eq.push(player)
		end
		say(player, "균열석 +" .. n, "reward")
	elseif cmd == "ticket" then -- 테스트용: 직업 초기화권 +1 (상품 만들기 전)
		PlayerData.update(player, function(d)
			d.items.job_reset_ticket = (d.items.job_reset_ticket or 0) + 1
		end)
		say(player, "직업 초기화권 +1", "reward")
	elseif cmd == "wipe" then -- 테스트용: 데이터 처음 상태로 → 나갔다 들어오면 신규 유저 흐름
		PlayerData.wipe(player)
		PlayerData.save(player)
		say(player, "데이터 초기화 · 다시 접속하세요", "warn")
	elseif cmd == "essence" then
		local id, color = rest:match("^(%w+)%s*(%d*)$")
		if not id or not EssenceService.give(player, id, tonumber(color) or 1) then
			say(player, "정수 id: Goblin Ghoul Gnome BladeWolf Tarunbas", "warn")
		end
	elseif cmd == "setess" then -- 테스트: 흡수한 정수를 바로 바꿔 끼움(칸 제한 없음, 예: /setess Yeti,Bertas:2) — 비우면 지금 목록만 보여 줌
		local Essences = require(ReplicatedStorage.Shared.Config.Essences)
		if rest == "none" then -- 모두 빼기
			PlayerData.update(player, function(d)
				d.essences = {}
			end)
			PlayerData.bumpStats(player)
		elseif rest ~= "" then
			local list = {}
			for tok in string.gmatch(rest, "[^,%s]+") do
				local eid, col = tok:match("^(%w+):?(%d*)$")
				if eid and Essences.list[eid] then
					table.insert(list, { id = eid, color = tonumber(col) or 1, at = os.time() })
				end
			end
			PlayerData.update(player, function(d)
				d.essences = list
			end)
			PlayerData.bumpStats(player)
		end
		local d2 = PlayerData.get(player)
		local names = {}
		for _, e in d2 and d2.essences or {} do
			table.insert(names, e.id .. ":" .. (e.color or 1))
		end
		local tot = d2 and StatCalc.totals(d2) or {}
		local pz = d2 and StatCalc.passives(d2)
		local line = table.concat(names, ",") .. " | 패시브 " .. (pz and table.concat(pz.list, "/") or "-")
			.. " | 냉기 감응도 " .. tostring(tot.sense_frost or 0) .. " · 골밀도 " .. tostring(tot.boneDensity or 0)
		print("[setess] " .. line)
		say(player, line)
	elseif cmd == "essadd" or cmd == "essdel" then -- 개발자 칸: 흡수한 정수 하나 끼우기(/essadd id[:색], 칸 제한 없음) · 빼기(/essdel 번호)
		local Essences = require(ReplicatedStorage.Shared.Config.Essences)
		if cmd == "essadd" then
			local eid, col = rest:match("^(%w+):?(%d*)$")
			if not eid or not Essences.list[eid] then
				return say(player, "없는 정수: " .. rest, "warn")
			end
			PlayerData.update(player, function(d)
				table.insert(d.essences, { id = eid, color = tonumber(col) or 1, at = os.time() })
			end)
			say(player, "정수 끼움 · " .. Essences.list[eid].name)
		else
			local n = tonumber(rest)
			PlayerData.update(player, function(d)
				if n and d.essences[n] then
					table.remove(d.essences, n)
				end
			end)
		end
		PlayerData.bumpStats(player)
	elseif cmd == "ecast" then -- 정수 액티브 바로 쓰기(비용·쿨 없음)
		local res = CombatService.testEssence(player, rest)
		print("[ecast] " .. rest .. " → " .. res) -- 출력 창에서도 확인
		say(player, rest .. " → " .. res)
	elseif cmd == "droprate" then
		Workspace:SetAttribute("EssenceDropMult", tonumber(rest) or 1)
		say(player, "정수 드롭률 ×" .. (tonumber(rest) or 1))
	elseif cmd == "hands" then -- /hands 오른손 왼손 [단계]  예: /hands sword sword · /hands mace shield · /hands shield shield · /hands shield - · /hands sword -  (12-16 양손 자유 장착 시험)
		local EquipmentService = require(script.Parent.EquipmentService)
		local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
		local a, b, c = string.match(rest or "", "^(%S*)%s*(%S*)%s*(%S*)")
		local tier = math.clamp(tonumber(c) or 3, 1, 6)
		local rng = Random.new()
		PlayerData.update(player, function(d)
			d.equipped = d.equipped or {}
			d.equipped.weapon, d.equipped.shield = nil, nil
			local keep = {}
			for _, it in d.equipment or {} do
				if not (it.dev and (it.slot == "weapon" or it.slot == "shield")) then
					table.insert(keep, it)
				end
			end
			d.equipment = keep
		end)
		local made = {}
		for _, pair in { { a, "weapon" }, { b, "shield" } } do
			local what = pair[1]
			if what and what ~= "" and what ~= "-" then
				local item = if what == "shield" then Equipment.roll(rng, "shield", tier) else Equipment.roll(rng, "weapon", tier, what)
				item.dev = true
				EquipmentService.give(player, item, true)
				table.insert(made, { item = item, hand = pair[2] })
			end
		end
		-- 두 손 칸에 바로 적어 넣고(하나씩 착용하면 「하나뿐이면 무기 = 오른손 · 방패 = 왼팔」 정리 때문에 순서에 따라 자리가 바뀐다) 마지막 것만 착용 절차로 정리·반영
		PlayerData.update(player, function(d)
			d.equipped = d.equipped or {}
			for _, m in made do
				d.equipped[m.hand] = m.item.uid
			end
		end)
		if #made > 0 then
			EquipmentService.equipUid(player, made[#made].item.uid, made[#made].hand)
		end
		local d2 = PlayerData.get(player)
		local _, _, grip = StatCalc.hands(d2)
		say(player, "드는 방식 → " .. (Equipment.GRIP_NAMES[grip] or grip))
	elseif cmd == "look" then -- /look all 치장 전부 얻기 · /look clear 다 없애기 · /look <id> 하나
		local Looks = require(ReplicatedStorage.Shared.Config.Looks)
		local LookService = require(script.Parent.LookService)
		if rest == "clear" then
			PlayerData.update(player, function(d)
				d.looks = { own = {}, on = {}, hide = false }
			end)
			require(script.Parent.ArmorVisual).refresh(player)
		else
			for id in Looks.list do
				if rest == "all" or rest == id then
					LookService.give(player, id)
				end
			end
		end
		say(player, "치장 → " .. (player:GetAttribute("Looks") or ""))
	elseif cmd == "gear" or cmd == "gearset" or cmd == "mats" or cmd == "numbers" then
		local EquipmentService = require(script.Parent.EquipmentService)
		local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
		local Materials = require(ReplicatedStorage.Shared.Config.Materials)
		local a, b = string.match(rest or "", "^(%S*)%s*(%S*)")
		local rng = Random.new()
		if cmd == "gear" then
			local tier = math.clamp(tonumber(a) or 1, 1, 6)
			local slot = if b ~= "" and Equipment.SLOT_NAMES[b] then b else Equipment.SLOTS[rng:NextInteger(1, #Equipment.SLOTS)]
			EquipmentService.give(player, Equipment.roll(rng, slot, tier))
		elseif cmd == "gearset" then
			local tier = math.clamp(tonumber(a) or 1, 1, 6)
			local kinds = Equipment.JOB_WEAPONS[data.job] or { sword = true }
			local kind = if b ~= "" and kinds[b] then b else next(kinds) -- /gearset 3 mace 처럼 무기 종류를 고를 수 있다
			-- 전에 /gearset 으로 받은 것 중 지금 안 입은 것은 치운다(여러 번 치면 가방이 무거워져 이동 속도가 바닥까지 떨어졌다 — 12-11)
			PlayerData.update(player, function(d)
				local worn = {}
				for _, uid in d.equipped or {} do
					worn[uid] = true
				end
				local keep = {}
				for _, it in d.equipment or {} do
					if not (it.dev and not worn[it.uid]) then
						table.insert(keep, it)
					end
				end
				d.equipment = keep
			end)
			local got = {}
			local function give(item)
				item.dev = true -- 시험용으로 준 장비 표시
				EquipmentService.give(player, item, true)
				table.insert(got, item)
			end
			give(Equipment.roll(rng, "weapon", tier, kind))
			if Equipment.JOB_SHIELD[data.job] then
				give(Equipment.roll(rng, "shield", tier))
			end
			for _, s in { "helm", "armor", "gloves", "legs", "boots" } do
				give(Equipment.roll(rng, s, tier, nil, data.job == "Warrior"))
			end
			give(Equipment.roll(rng, "ring", tier))
			for _, item in got do -- 12-11: 받은 것을 바로 착용(애니메이션·이펙트 확인용)
				if item.uid then
					EquipmentService.equipUid(player, item.uid)
				end
			end
			say(player, tier .. "단계 장비 한 벌(착용함)", "reward")
		elseif cmd == "mats" then
			local tier, n = tonumber(a), tonumber(b) or 20
			if n < 0 then -- 음수 = 빼기(무게 시험 뒤 되돌릴 때)
				PlayerData.update(player, function(d)
					for id, m in Materials.list do
						local key = Materials.itemId(id)
						if (not tier or m.tier == tier) and d.items[key] then
							d.items[key] = math.max(0, d.items[key] + n)
							if d.items[key] == 0 then
								d.items[key] = nil
							end
						end
					end
				end)
				EquipmentService.push(player)
				say(player, "소재 " .. n, "info")
			else
				for id, m in Materials.list do
					if not tier or m.tier == tier then
						EquipmentService.giveMaterial(player, id, n, true)
					end
				end
				say(player, "소재 +" .. n, "reward")
			end
		else
			if tonumber(a) then
				EquipmentService.give(player, Equipment.makeNumbers(tonumber(a)))
			else
				for _, nn in Equipment.NUMBERS do
					EquipmentService.give(player, Equipment.makeNumbers(nn.no), true)
				end
				say(player, "넘버스 20종", "reward")
			end
		end
	elseif cmd == "enh" then -- /enh n [success|fail|break|off]  입은 장비를 모두 +n · 강화권·강화 보물·마석 채움 · 결과를 적으면 다음부터 그 결과로(12-24 강화 연출 확인용)
		local EquipmentService = require(script.Parent.EquipmentService)
		local a, b = string.match(rest or "", "^(%-?%d*)%s*(%a*)")
		local n = tonumber(a)
		if b ~= "" then
			EquipmentService.testResult[player] = if b == "off" then nil else b
		end
		PlayerData.update(player, function(d)
			local worn = {}
			for _, uid in d.equipped or {} do
				worn[uid] = true
			end
			if n then
				for _, it in d.equipment or {} do
					if worn[it.uid] then
						it.level = math.clamp(n, 0, require(ReplicatedStorage.Shared.Config.Equipment).maxLevel(it))
					end
				end
			end
			for _, id in { "enhance_up_ticket", "enhance_guard_ticket", "GobQuartz", "Mercurial", "AbyssShard" } do
				d.items[id] = math.max(d.items[id] or 0, 5)
			end
			for _, g in Manastones.GRADES do
				Manastones.add(d, g, 200)
			end
		end)
		EquipmentService.push(player)
		say(player, string.format("입은 장비 +%s · 다음 결과 %s", tostring(n), EquipmentService.testResult[player] or "원래대로"), "reward")
	elseif cmd == "consumables" then -- /consumables [개수]  소모품 13종 전부(상점 생기기 전 시험용)
		local ConsumableService = require(script.Parent.ConsumableService)
		local Consumables = require(ReplicatedStorage.Shared.Config.Consumables)
		local n = tonumber(rest) or 5
		for id, c in Consumables.list do
			if not c.retired then
				ConsumableService.give(player, id, n)
			end
		end
		say(player, "소모품 전부 +" .. n, "reward")
	elseif cmd == "attend" then -- /attend [n]  출석을 n일 받은 상태로(오늘 또 받을 수 있게, 12-23)
		require(script.Parent.AttendanceService).dev(player, tonumber(rest) or 0)
	elseif cmd == "ach" then -- /ach id  업적 하나 달성(밝혀지는 모습 확인용, 12-23)
		require(script.Parent.AchievementService).unlock(player, rest:match("%S+") or "")
	elseif cmd == "mainq" then -- /mainq <부탁 1~6 · 레벨 10~50> [on]  메인 퀘스트를 그 묶음으로(on = 이미 받은 상태, 12-23)
		require(script.Parent.MainQuestService).dev(player, tonumber(rest:match("%d+")) or 10, rest:match("on") ~= nil)
		say(player, "메인 퀘스트 " .. (rest or ""))
	elseif cmd == "daily" then -- /daily <종류> [수]  오늘의 목표 진행 올리기(시험용, 12-19) · /daily all = 셋 다 채우기
		local DailyService = require(script.Parent.DailyService)
		local kind, n = string.match(rest or "", "^(%S+)%s*(%d*)")
		if kind == "new" then -- /daily new  오늘 목록을 새로 뽑고 상자도 다시(시험용)
			PlayerData.update(player, function(d)
				d.daily = nil
			end)
			DailyService.bump(player, "", 0) -- 새 목록을 바로 뽑아 화면에 알림
		elseif kind == "all" then
			for _, k in { "run", "kill", "elite", "enhance", "request", "treasure" } do
				DailyService.bump(player, k, 999)
			end
		elseif kind then
			DailyService.bump(player, kind, tonumber(n) or 1)
		end
		say(player, "오늘의 목표 진행 +", "reward")
	elseif cmd == "box" then -- /box [종류]  오늘의 상자를 하나 주고 바로 연다(시험용, 12-23) — 종류: gold mat soul30 up guard essUp essGuard soul1000
		PlayerData.update(player, function(d)
			d.items.daily_box = (d.items.daily_box or 0) + 1
		end)
		require(script.Parent.DailyService).openBox(player, rest:match("%S+"))
	elseif cmd == "soulstone" then
		PlayerData.update(player, function(d)
			d.soulstone = (d.soulstone or 0) + (tonumber(rest) or 100)
		end)
	elseif cmd == "manastone" then
		local a, b = string.match(rest or "", "^(%-?%d+)%s*(%d?)")
		local n, g = tonumber(a) or 10, tonumber(b)
		PlayerData.update(player, function(d)
			for _, gg in Manastones.GRADES do
				if not g or g == gg then
					Manastones.add(d, gg, n)
				end
			end
		end)
		say(player, (if g then Manastones.name(g) else "마석 각 등급") .. " +" .. n, "reward")
	elseif cmd == "rmticket" then
		local n = tonumber(rest) or 1
		PlayerData.update(player, function(d)
			d.items.essence_remove_ticket = math.max(0, (d.items.essence_remove_ticket or 0) + n)
		end)
		say(player, "정수 지우기권 +" .. n, "reward")
	elseif cmd == "enter1" then -- /enter1  던전 1층으로 바로(포탈 E 를 누른 것과 같음, 12-16 튜토리얼 시험용)
		require(script.Parent.Floor1Service).enter(player)
		say(player, "1층 입장", "info")
	elseif cmd == "essenh" then -- /essenh n [칸]  흡수한 정수 강화 단계 바로 정하기(12-16 정수 강화 확인용, 칸 비우면 전부)
		local a, b = string.match(rest or "", "^(%d+)%s*(%d*)$")
		local lv, slot = tonumber(a) or 0, tonumber(b)
		PlayerData.update(player, function(d)
			for i, ess in d.essences do
				if not slot or slot == i then
					ess.enh = math.clamp(lv, 0, 10)
				end
			end
		end)
		PlayerData.bumpStats(player)
		say(player, "정수 강화 단계 → +" .. lv, "reward")
	elseif cmd == "essres" then -- /essres success|fail|break|off  다음부터 정수 강화를 그 결과로 + 골드·마석·강화권 채움(12-24 연출 확인용. break 는 +6부터)
		local EssenceService = require(script.Parent.EssenceService)
		EssenceService.testResult[player] = if rest == "off" or rest == "" then nil else rest
		PlayerData.update(player, function(d)
			d.gold = math.max(d.gold or 0, 50000000)
			d.items.ess_enh_up_ticket = math.max(d.items.ess_enh_up_ticket or 0, 5)
			d.items.ess_enh_guard_ticket = math.max(d.items.ess_enh_guard_ticket or 0, 5)
			for _, g in Manastones.GRADES do
				Manastones.add(d, g, 100)
			end
		end)
		say(player, "정수 강화 다음 결과 → " .. (EssenceService.testResult[player] or "원래대로"), "reward")
	elseif cmd == "essinv" then -- /essinv id [개수]  흡수 안 한 정수를 가방에(정수 강화 재료 확인용)
		local id, n = string.match(rest or "", "^(%w+)%s*(%d*)$")
		n = tonumber(n) or 1
		PlayerData.update(player, function(d)
			for _ = 1, n do
				table.insert(d.essenceInv, { uid = game:GetService("HttpService"):GenerateGUID(false), id = id, color = 1 })
			end
		end)
		say(player, string.format("가방에 정수 %s ×%d", tostring(id), n), "reward")
	elseif cmd == "essticket" then -- /essticket [개수]  정수 강화 확률 상승권·보호권 둘 다
		local n = tonumber(rest) or 1
		PlayerData.update(player, function(d)
			d.items.ess_enh_up_ticket = (d.items.ess_enh_up_ticket or 0) + n
			d.items.ess_enh_guard_ticket = (d.items.ess_enh_guard_ticket or 0) + n
		end)
		say(player, "정수 강화권 둘 다 +" .. n, "reward")
	elseif cmd == "stats" then
		local s = StatCalc.derive(data)
		local lines = {
			string.format("육체 %d · 정신 %d · 이능 %d · 전투 지수 %d", s.mains.body, s.mains.mind, s.mains.arcane, s.power),
			string.format("체력 %d · 공격 %.1f · 방어 %.1f · 물리 내성 %.0f%% · 영혼력 %d(+%.1f/s) · 기력 %d(+%.1f/s)",
				s.maxHp, s.atk, s.def, s.physRes * 100, s.soulMax, s.soulRegen, s.staminaMax, s.staminaRegen),
			string.format("이동 %.1f · 공속 ×%.2f · 치명 %.1f%% · 회피 %.1f%% · 구르기 %.1f · 무적 %.2fs · 재생 %.2f/s",
				s.moveSpeed, s.attackSpeed, s.crit * 100, s.dodgeChance * 100, s.dodgeDist, s.iframes, s.regenCombat),
		}
		local parts = {}
		for _, id in Stats.order do
			local v = s.totals[id]
			if v and v ~= 0 then
				table.insert(parts, Stats.list[id].name .. " " .. math.floor(v + 0.5))
			end
		end
		print("[stats] " .. player.Name .. "\n" .. table.concat(lines, "\n") .. "\n" .. table.concat(parts, ", "))
		say(player, lines[1])
	elseif cmd == "ach" then
		AchievementService.unlock(player, rest)
	elseif cmd == "myth" then -- /myth egg|primal|dragon  신화적인 발견 시험(12-10) · /myth reset 비움
		if rest == "reset" then
			local back = { myth1 = 10, myth2 = 20, myth3 = 30, blueEgg = 10, primalSight = 20 } -- 받은 영혼력도 되돌림
			PlayerData.update(player, function(d)
				d.myth = {}
				for id, v in back do
					if d.ach[id] then
						d.ach[id] = nil
						d.stats.ach.soul = (d.stats.ach.soul or 0) - v
					end
				end
			end)
			PlayerData.bumpStats(player)
		else
			AchievementService.myth(player, rest)
		end
	elseif cmd == "exp" then
		PlayerData.addExp(player, tonumber(rest) or 100)
	elseif cmd == "killnear" then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			return
		end
		local list = {}
		for _, rec in MonsterService.active do
			if not rec.dead and not rec.def.dummy then
				table.insert(list, { rec = rec, d = (rec.root.Position - root.Position).Magnitude })
			end
		end
		table.sort(list, function(a, b)
			return a.d < b.d
		end)
		for i = 1, math.min(tonumber(rest) or 1, #list) do
			list[i].rec.submerged = nil -- 모래 속 샌드웜도 잡히게(테스트용)
			MonsterService.damage(list[i].rec, list[i].rec.hp * 20 + 1, player, false)
		end
	elseif cmd == "runtime" then
		local run = DungeonRun.get(player)
		if run then
			run.endsAt = Workspace:GetServerTimeNow() + (tonumber(rest) or 10)
			player:SetAttribute("RunEndsAt", run.endsAt)
		else
			say(player, "던전 판 밖", "warn")
		end
	elseif cmd == "selfhit" then -- /selfhit 비율  내게 최대 체력 비율만큼 피해(피할 수 없음 — 체력 문턱 패시브 확인용)
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			CombatService.damagePlayer(player, hum.MaxHealth * (tonumber(rest) or 0.1), nil, { trap = true, sure = true })
			say(player, string.format("체력 %d/%d", hum.Health, hum.MaxHealth))
		end
	elseif cmd == "down" then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and not DungeonRun.down(player) then
			say(player, "던전 판 밖", "warn")
		end
	elseif cmd == "f2" then
		local dir = if rest ~= "" then string.upper(rest) else "N"
		if not Floor2Service.enter(player, dir) then
			say(player, "2층 " .. dir .. " 지역 없음", "warn")
		end
	elseif cmd == "f4" then
		local args = string.split(rest, " ")
		say(player, "4층 → " .. Floor4Service.debug(player, args))
	elseif cmd == "f5" then
		local key = if rest ~= "" then string.upper(rest) else "START"
		if key == "REGEN" then
			Floor5Service.generate()
			key = "START"
		end
		local land = Floor5Service.land
		local here = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if key == "MILA" and land and here then -- 지금 서 있는 자리 앞에 떨어뜨림
			Floor5Service.dropMirror(here.Position + here.CFrame.LookVector * 8)
		elseif key == "QUAKE" and land then -- 지금 서 있는 자리에서 땅울림
			Floor5Service.quake()
		elseif not land or not Floor5Service.enter(player) then
			say(player, "5층 없음", "warn")
		elseif key == "MIRROR" then
			Floor5Service.mirror.enter({ player })
		elseif Floor5Service.mirror.place(key) then -- 불의 거울 안의 자리
			Floor5Service.teleport(player, Floor5Service.mirror.place(key))
		elseif key ~= "START" then
			local at: Vector3? = nil
			if key == "IFRIT" and land.boss.HELLFIRE then
				at = land.boss.HELLFIRE.center
			elseif key == "SOUL" and land.boss.WRAITH then
				at = land.boss.WRAITH.center
			elseif key == "ROPE" and land.ropes[1] then
				at = land.ropes[1].a
			elseif key == "ROAD" and land.roads[1] then
				local l = land.roads[1].l
				at = (land.center(l.c, l.r) + land.center(l.c2, l.r2)) / 2
			else
				for _, ds in land.discs do -- 원반 땅의 이름(lake · camp · beast · burst · leak)
					if string.upper(ds.def.role) == key then
						at = ds.center
					end
				end
				for _, m in land.mirrors do
					if not at and m.field == key then
						at = m.pos
					end
				end
				if not at then
					for c = 1, Floor5.COLS do
						for r = 1, Floor5.ROWS do
							if not at and land.cellField(c, r) == key then
								at = land.grid:cellPos(c, r)
							end
						end
					end
				end
			end
			if at then
				Floor5Service.teleport(player, CFrame.new(land.groundAt(at) + Vector3.new(0, 4, 0)))
			else
				say(player, "5층 " .. key .. " 없음", "warn")
			end
		end
	elseif cmd == "f6" then
		local key = if rest ~= "" then string.upper(rest) else "RAIMIA"
		if not Floor6Service.enter(player) then
			say(player, "6층 없음", "warn")
		elseif Floor6.ISLANDS[key] and key ~= "RAIMIA" then
			local c = Floor6.ORIGIN + Floor6.ISLANDS[key].pos
			player.Character:PivotTo(CFrame.new(c + Vector3.new(0, 6, 30)))
		elseif (key == "DEEP" or key == "ATLANTE") and Floor6Service.hidden then
			Floor6Service.hidden.debugOpen()
			local d = Floor6Service.hidden.places()
			Floor6Service.teleport(player, if key == "DEEP" then d.ruinsIn else d.atlanteIn)
		end
	elseif cmd == "f7raid" then -- 쓰러진 7층 3등급 레이드 보스를 바로 다시
		say(player, "레이드 " .. Floor7Service.respawnRaids() .. "마리 다시")
	elseif cmd == "storm" then -- 6층 파루네 네 번째 웨이브(스톰거쉬) 바로
		Floor6Service.enter(player)
		local c = Floor6.ORIGIN + Floor6.ISLANDS.PARUNE.pos
		player.Character:PivotTo(CFrame.new(c + Vector3.new(0, 6, 30)))
		say(player, if Floor6Service.runStorm(player) then "폭풍의 웨이브" else "웨이브 중", "warn")
	elseif cmd == "giant" then -- 6층 아틀란테 심해 거인 바로(알 앞으로)
		if Floor6Service.enter(player) and Floor6Service.hidden then
			Floor6Service.hidden.debugOpen()
			local d = Floor6Service.hidden.places()
			Floor6Service.teleport(player, CFrame.new(Floor6.DEEP.ATLANTE + Vector3.new(0, 5, 70)))
			if not (d.giant and not d.giant.dead) then
				Floor6Service.hidden.spawnGiant()
			end
		end
	elseif cmd == "skull" then -- 6층 해골섬 카타코마 보스방 앞(/skull curse: 저주 넷도)
		if Floor6Service.enter(player) and Floor6Service.doom then
			local d = Floor6Service.doom.places()
			Floor6Service.teleport(player, CFrame.lookAt(Floor6.DOOM.CATA + Vector3.new(0, 4, 30), Floor6.DOOM.CATA + Vector3.new(0, 4, 0)))
			if rest == "curse" then
				Floor6Service.doom.debugCurses(player)
			end
			say(player, "해골왕 " .. (if d.king and not d.king.dead then "있음" else "없음") .. " · 포탈 회랑 " .. tostring(d.portalArm))
		end
	elseif cmd == "doom" then -- 6층 종말의 기억 바로(/doom arta: 비밀기지, /doom beast: 짐승 퀘스트 완료로)
		if Floor6Service.enter(player) and Floor6Service.doom then
			local run = DungeonRun.get(player)
			if run then
				run.doomUsed = nil
			end
			Floor6Service.doom.enter(player)
			local d = Floor6Service.doom.places()
			if rest == "arta" then
				Floor6Service.teleport(player, d.baseEntry)
			elseif rest == "beast" then
				Floor6Service.doom.debugQuest()
				Floor6Service.teleport(player, CFrame.new(Floor6.DOOM.SEA + Floor6.DOOM.ISLES.CENTER.pos + Vector3.new(0, 5, 70)))
			end
		end
	elseif cmd == "f7" then -- /f7 [CANYON|ESTUARY|PANTELION|DRAGON|GREY|NEST|IMMORTAL|ICE|CAVE|EYE|BOTTOM]
		local key = if rest ~= "" then string.upper(rest) else "CANYON"
		local ice = key == "ICE" or key == "PLAIN" or key == "CAVE" or key == "EYE" or key == "BOTTOM"
		if not Floor7Service.enter(player, if ice then "ICE" else "DARK") then
			say(player, "7층 없음", "warn")
		elseif key ~= "CANYON" and key ~= "ICE" then
			local cf = Floor7Service.fieldSpot(key)
			if cf then
				Floor7Service.teleport(player, cf)
			end
		end
	elseif cmd == "f8" then -- /f8  8층 여명의 땅 도착 지점
		if not Floor8Service.enter(player) then
			say(player, "8층 없음", "warn")
		end
	elseif cmd == "rift" then -- /rift [KALHEUM|REDDRAGON|NECROPOLIS|KINGSNEST|FROSTLORD]  새 균열을 열고 들어가기 · 1~7층 균열은 /rift BLOODCASTLE [v](변종 수호자)
		local word, flag = string.match(rest, "^(%S*)%s*(%S*)")
		local key = if word and word ~= "" then string.upper(word) else nil
		local def = key and Rifts.list[key]
		if def and def.floor <= 7 then
			local RiftOpen = require(script.Parent.RiftOpen)
			local inst = RiftOpen.devOpen(player, key, flag == "v")
			say(player, if inst then ("균열 · " .. def.name .. (if flag == "v" then " (변종)" else "")) else "못 열었다")
		elseif def and def.floor == 9 then
			Floor9Service.enter(player)
			Floor9Service.openRift(key)
			Floor9Service.enterRift(player)
		else
			Floor8Service.enter(player)
			Floor8Service.openRift(key)
			Floor8Service.enterRift(player)
		end
	elseif cmd == "riftlook" then -- /riftlook 균열 [높이 절반]  들어가지 않고 입구 모양만 앞에 열어 보기 · /riftlook = 닫기
		local RiftGate = require(script.Parent.RiftGate)
		local word, half = string.match(rest, "^(%S*)%s*(%S*)")
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		for _, g in Workspace:GetChildren() do
			if g.Name == "RiftGate" and g:GetAttribute("Look") then
				RiftGate.close(g :: BasePart)
				task.delay(RiftGate.CLOSE, g.Destroy, g)
			end
		end
		if root and word ~= "" then
			local h = tonumber(half) or 5.6
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
			local hit = Workspace:Raycast(root.Position + look * h * 3 + Vector3.new(0, 6, 0), Vector3.new(0, -30, 0))
			local at = if hit then hit.Position else root.Position + look * h * 3 - Vector3.new(0, 3, 0)
			local gate = RiftGate.make(CFrame.lookAt(at, at - look), h, Workspace)
			gate:SetAttribute("Look", true)
			RiftGate.open(gate, string.upper(word))
		end
	elseif cmd == "f9" then -- /f9 [ANCIENT|OLDROCK|VENOM|DREAM|BONE|POND|ARENA|ALTAR|GATE]  9층 별무덤
		if not Floor9Service.enter(player) then
			say(player, "9층 없음", "warn")
		elseif rest ~= "" then
			local cf = Floor9Service.fieldSpot(string.upper(rest))
			if cf then
				Floor9Service.teleport(player, cf)
			end
		end
	elseif cmd == "f10" then -- /f10 [NEST|SWAMP|SPIRE|BRIDGE|PLAZA|DOOR]  10층 심연
		if not Floor10Service.enter(player) then
			say(player, "10층 없음", "warn")
		elseif rest ~= "" then
			local cf = Floor10Service.fieldSpot(string.upper(rest))
			if cf then
				Floor10Service.teleport(player, cf)
			end
		end
	elseif cmd == "noctar" then -- 잡힌 녹타르 바로 다시
		say(player, if Floor10Service.respawnLord() then "다시 나타났다" else "살아 있거나 없음")
	elseif cmd == "abysskey" then -- 녹타르를 잡은 셈(심연의 문 열쇠)
		say(player, "열쇠 " .. Floor10Service.giveKey(player))
	elseif cmd == "abyssroom" then -- 심연의 방으로 바로(열쇠 없으면 새로 받음)
		local key = player:GetAttribute("AbyssKey") or Floor10Service.giveKey(player)
		Floor10Service.enter(player)
		Floor10Service.enterRoom(player, key)
	elseif cmd == "meteor" then -- 내 자리에 운석(9층 필드 효과 확인)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			Floor9Service.dropMeteor(root.Position)
		end
	elseif cmd == "hall" then -- /hall [EARTH|WATER|FIRE|WIND|GATE]  이터널 홀
		local key = string.upper(rest)
		if key == "GATE" then
			Floor9Hidden.toHall(player, nil)
			local cf = Floor9Hidden.gateCFrame()
			if cf then
				Floor9Service.teleport(player, cf)
			end
		else
			Floor9Hidden.toHall(player, if key ~= "" then key else nil)
		end
	elseif cmd == "prime" then -- 원시 정령의 땅으로 바로
		Floor9Hidden.toPrime(player)
	elseif cmd == "f9boss" then -- /f9boss DRIZEN|BONE  죽은 특수 보스 바로 다시
		say(player, if Floor9Service.respawnBoss(string.upper(rest)) then "다시 나타났다" else "살아 있거나 없음")
	elseif cmd == "altar" then -- /altar 숫자  태고의 제단 충전(태고룡 확인)
		Floor9Service.chargeAltar(tonumber(rest) or 3)
	elseif cmd == "riftboss" then -- 지금 균열의 수호자 방 앞으로(앞 방은 연 셈)
		if not RiftService.toBoss(player) then
			say(player, "균열 안이 아님", "warn")
		end
	elseif cmd == "treasure" then -- /treasure [보물 id] [m]  내 앞에 희귀 보물 하나(m = 미믹 상자). id 를 비우면 지금 장소의 보물
		local TS = require(script.Parent.TreasureService)
		local Treasures = require(ReplicatedStorage.Shared.Config.Treasures)
		local word, flag = string.match(rest, "^(%S*)%s*(%S*)")
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local run = DungeonRun.get(player)
		local id = if word ~= "" then word else (run and Treasures.byPlace[TS.placeOf(player, run) or ""])
		if root and id and TS.spawnAt(id, root.Position + root.CFrame.LookVector * 8 - Vector3.new(0, 3, 0), flag == "m") then
			say(player, "보물 · " .. id)
		else
			say(player, "보물 없음", "warn")
		end
	elseif cmd == "tchance" then -- /tchance 배수  이번 판 희귀 보물 확률 배수 + 지금까지 들른 장소를 다시 굴림(테스트용)
		local run = DungeonRun.get(player)
		if run then
			run.treasureMult = tonumber(rest) or 1
			run.tPlaces = {}
			say(player, "보물 확률 ×" .. tostring(run.treasureMult))
		end
	elseif cmd == "riftchance" then -- /riftchance 1  1~7층 균열이 열릴 확률(테스트용, 서버 껐다 켜면 3%로)
		Rifts.CHANCE = tonumber(rest) or Rifts.CHANCE
		say(player, string.format("균열 확률 %d%%", math.floor(Rifts.CHANCE * 100 + 0.5)))
	elseif cmd == "hurtguard" then -- /hurtguard 비율  지금 균열 수호자(없으면 별 같은 장치)만 깎기 — 페이즈 확인용
		local inst = RiftService.instanceOf(player)
		local rec = inst and inst.guardian
		if rec and (rec.dead or rec.immune) then
			for _, d in inst.devices or {} do
				if not d.dead then
					rec = d
					break
				end
			end
		end
		if rec and not rec.dead then
			MonsterService.damage(rec, rec.def.hp * (tonumber(rest) or 0.3), player, false)
			say(player, string.format("%s 체력 %d/%d", rec.def.name, math.max(0, math.floor(rec.hp)), rec.def.hp))
			print(string.format("[hurtguard] %s %d/%d", rec.def.name, math.max(0, math.floor(rec.hp)), rec.def.hp))
		else
			say(player, "수호자 없음", "warn")
		end
	elseif cmd == "f7info" then
		local info = Floor7Service.debugInfo(player)
		print("[f7info] " .. info)
		say(player, info)
	elseif cmd == "f3" or cmd == "regen3" then
		if cmd == "regen3" then
			Floor3Service.generate()
		end
		local key = if rest ~= "" then string.upper(rest) else "N"
		if Floor3.ARRIVALS[key] then
			Floor3Service.enter(player, key)
		elseif key == "GARDEN" and Floor3Service.garden then
			player.Character:PivotTo(Floor3Service.garden.arrive)
		elseif key == "DOOR" and Floor3Service.land and Floor3Service.land.hut then
			Floor3Service.enter(player, "N")
			player.Character:PivotTo(CFrame.new(Floor3Service.land.hut.pos + Vector3.new(0, 4, 13)))
		elseif key == "LOOK" and Floor3Service.land then
			Floor3Service.enter(player, "E")
			local g = Floor3Service.land.groundAt(Floor3.toWorld(Vector2.new(520, 57)))
			player.Character:PivotTo(CFrame.lookAt(g + Vector3.new(0, 4, 0), g + Vector3.new(-40, 4, -4)))
		elseif Floor3.FIELDS[key] and Floor3Service.land then
			Floor3Service.enter(player, "N")
			local g = Floor3Service.land.groundAt(Floor3.toWorld(Floor3.FIELDS[key].at + Vector2.new(0, if key == "WITCH" then 120 else 0)))
			player.Character:PivotTo(CFrame.new(g + Vector3.new(0, 4, 0)))
		else
			say(player, "3층 " .. key .. " 없음", "warn")
		end
	elseif cmd == "hurtnear" then -- 가까운 몬스터 체력을 이 비율만큼 깎기(거대화·영웅의 길 확인용)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local best, bd = nil, math.huge
		for _, rec in MonsterService.active do
			local d = root and (rec.root.Position - root.Position).Magnitude or math.huge
			if d < bd and not rec.def.dummy then
				best, bd = rec, d
			end
		end
		if best then
			MonsterService.damage(best, best.def.hp * (tonumber(rest) or 0.6), player, false)
			say(player, string.format("%s 체력 %d/%d", best.def.name, math.max(0, math.floor(best.hp)), best.def.hp))
		end
	elseif cmd == "orcstones" then
		player:SetAttribute("OrcStones", tonumber(rest) or 7)
	elseif cmd == "eye" then
		Workspace:SetAttribute("EyeLimit", tonumber(rest))
		say(player, "마녀의 눈 " .. tostring(tonumber(rest) or "기본"))
	elseif cmd == "regen2" then
		local dir = if rest ~= "" then string.upper(rest) else "N"
		Floor2Service.generate(dir)
		Floor2Service.enter(player, dir)
	elseif cmd == "elite" then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local id = if rest ~= "" then rest else "Ghoul"
		if root and MonsterService.spawn then
			local pos = root.Position + root.CFrame.LookVector * 14
			MonsterService.spawn(id, pos, true)
			say(player, "정예 " .. id)
		end
	elseif cmd == "spawn" then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local id = if rest ~= "" then rest else "Ghoul"
		if root and MonsterService.spawn and Monsters.list[id] then
			MonsterService.spawn(id, root.Position + root.CFrame.LookVector * 14, false)
			say(player, "소환 " .. id)
		end
	elseif cmd == "cdreset" then -- 12-17 밤: 스킬 쿨타임 전부 없앰(전후 비교 촬영)
		CombatService.resetCooldowns(player)
		say(player, "쿨타임 초기화")
	elseif cmd == "god" then
		player:SetAttribute("DevGod", not player:GetAttribute("DevGod"))
		say(player, "무적 " .. (if player:GetAttribute("DevGod") then "켬" else "끔"))
	elseif cmd == "elitechance" then
		Workspace:SetAttribute("EliteChance", tonumber(rest))
		say(player, "정예 확률 " .. tostring(tonumber(rest) or "기본"))
	elseif cmd == "arena" then
		Floor1Service.enter(player)
	elseif cmd == "regen" then
		Floor1Service.generate(tonumber(rest))
		Floor1Service.enter(player)
	elseif cmd == "lord" then
		Floor1Service.setAlert(not Workspace:GetAttribute("Floor1Alert"))
	elseif cmd == "portal" then
		local cave = Floor1Service.cave
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if cave and root then
			local best, bestD = nil, math.huge
			for _, portal in cave.portals do
				local d = (portal.pos - root.Position).Magnitude
				if d < bestD then
					best, bestD = portal, d
				end
			end
			if best then
				DungeonRun.start(player) -- 광장에서 바로 와도 판 안으로 친다(포탈 F 「기다리기」·결산창이 그대로 동작하게)
				player.Character:PivotTo(CFrame.new(best.pos + best.facing * 8 + Vector3.new(0, 4, 0)))
			end
		end
	elseif cmd == "heal" then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.Health = hum.MaxHealth
		end
		CombatService.refreshStats(player, true)
	elseif cmd == "killall" then
		MonsterService.clearAll()
	elseif cmd == "slay" then -- 진짜로 잡은 것처럼(무리 전멸 · 전리품까지)
		for _, rec in table.clone(MonsterService.active) do
			if not rec.def.dummy and not rec.dead then
				MonsterService.damage(rec, 1e8, player)
			end
		end
	elseif cmd == "mode" then
		if Combat.MODES[rest] then
			Workspace:SetAttribute("ResourceMode", rest)
			say(player, Combat.MODES[rest].label)
		else
			say(player, "soul | soul_stamina")
		end
	end
end

function DevCommands.start()
	if not RunService:IsStudio() then
		return
	end
	local function hook(player: Player)
		player.Chatted:Connect(function(msg)
			handle(player, msg)
		end)
	end
	for _, p in Players:GetPlayers() do
		hook(p)
	end
	Players.PlayerAdded:Connect(hook)
	-- 스튜디오 도구에서 채팅 없이 명령을 보낼 수 있는 통로: ServerStorage.DevCommand:Fire(player, "/arena")
	local bindable = Instance.new("BindableEvent")
	bindable.Name = "DevCommand"
	bindable.Event:Connect(handle)
	bindable.Parent = game:GetService("ServerStorage")
	-- 개발자 칸(클라이언트 DevPanel)에서 오는 명령 — 스튜디오에서만 만들어진다
	local remote = Instance.new("RemoteEvent")
	remote.Name = "DevRemote"
	remote.OnServerEvent:Connect(function(player, msg)
		if type(msg) == "string" and #msg < 200 then
			handle(player, msg)
		end
	end)
	remote.Parent = ReplicatedStorage
end

return DevCommands
