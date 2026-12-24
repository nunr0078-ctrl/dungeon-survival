-- 도서관 도감 (12-05 사용자 확정: 시안 C 격자 카드, 도서관 사서 오르벨에게서만 연다, 층을 다 모으면 「총람」 + 칭호 + 골드)
--
-- 원작 근거 (나무위키·더위키 설정/라프도니아·미궁)
--   · 라비기온 중앙 도서관: 대출은 안 되고 그 자리에서 읽은 뒤 제자리에 꽂는다. 사서가 서적 탐지 마법으로 책을 찾아 준다.
--     기득권층을 위한 비밀 서고(보안 등급 높은 책, 「균열 총해록」 같은 고서)가 따로 있다
--   · 미궁 도서관섬의 책: 몬스터를 만나기 전엔 백지, 한쪽에 그림·한쪽에 설명. 깊이 갈수록 한 권에 담긴 몬스터가 많다
-- 설계
--   · 몬스터 쪽은 처치해야 채워진다(그 전엔 검은 실루엣 「???」). 정수 쪽은 그 정수를 한 번이라도 얻으면 채워진다
--   · 장(챕터) = 층·지역·균열. 장의 몬스터를 다 모으면 「◯◯ 총람」 + 칭호 「◯◯ 기록자」 + 골드
--   · 설명 글은 원작 묘사를 바탕으로 짧게, 원작에 없는 몬스터는 원작 분위기에 맞춰 지어 씀(12-05 사용자 확정)
--   · 게임 화면에는 「(원작)」「(설계)」 같은 꼬리표를 붙이지 않는다(12-04 규칙)
local Rifts = require(script.Parent.Rifts)
local Monsters = require(script.Parent.Monsters)

local Codex = {}

-- 몬스터 설명: [id] = { 글, 알려진 것(· 로 구분) }
local D = {}
Codex.desc = D

-- 1층 수정동굴
D.Goblin = { "키가 1m도 안 되는 작은 마물. 무리 지어 다니며 거리를 두고 돌을 던지고, 독 바른 단검을 쓴다. 길목에 덫을 놓는다.", "돌 던지기·독 단검·덫·무리" }
D.Ghoul = { "네 발로 기어 다니는 시체 먹는 마물. 개처럼 앉아 있다가 가까이 오면 셋이 한꺼번에 달려든다.", "매복·동시 돌진" }
D.Gnome = { "진흙으로 빚은 인형 같은 마물. 주변에 녹아들어 숨어 있다가 3m 안에 들어와야 모습을 드러낸다.", "동화·기습" }
D.BladeWolf = { "털 끝이 칼날처럼 선 늑대. 서너 마리씩 무리 지어 빠르게 몰려오고, 냄새로 끝까지 쫓아온다.", "무리·돌진 물기·추적" }
-- 2층 고블린 숲
D.GoblinSword = { "고블린의 변이종. 제 키만 한 시미터를 들고, 뒤로 돌아 들어와 휘둘러 벤다.", "뒤잡기·휘둘러 베기" }
D.GoblinArcher = { "하프를 닮은 작은 나무 활을 쓰는 고블린 변이종. 화살촉엔 마비 독, 멈춰 있을수록 투명해진다.", "마비 독 화살·은신" }
D.Hobgoblin = { "숲 바깥쪽을 어슬렁거리는 커다란 고블린. 큰 양날 도끼로 앞쪽 땅을 내려찍어 밀쳐 낸다.", "내려찍기·밀쳐내기" }
-- 2층 짐승의 소굴
D.GiantBladeWolf = { "보통 칼날늑대보다 두 배는 큰 개체. 몸통으로 들이받아 무리 앞을 연다.", "몸통 박치기" }
D.BloodBladeWolf = { "털이 피에 젖은 듯 붉은 칼날늑대. 물린 자리에서 피가 멎지 않는다.", "출혈" }
D.WallMole = { "소굴의 흙벽 속을 파고 다니는 두더지. 벽에서 불쑥 튀어나와 물고 다시 숨는다.", "벽 속 이동·기습" }
D.WallMoleQueen = { "벽두더지 무리의 어미. 몸집이 크고, 위험하면 새끼들을 불러낸다.", "새끼 부르기" }
D.HalfMoonRockBear = { "가슴에 반달 무늬가 있는 바위처럼 단단한 곰. 앞발로 땅을 내려쳐 주변을 흔든다.", "단단한 가죽·내려치기" }
D.Vulkar = { "소굴 깊은 곳의 굶주린 짐승. 상처 입은 사냥감 냄새를 맡으면 사나워진다.", "피 냄새" }
D.SaberTiger = { "긴 송곳니를 가진 맹수. 낮게 엎드려 있다가 한 번에 덮친다.", "덮치기·출혈" }
D.Werewolf = { "사람처럼 두 발로 서는 늑대. 소굴에서 가장 위험한 사냥꾼으로, 잡으면 얻는 것도 많다.", "연속 할퀴기" }
-- 2층 망자의 땅
D.Skeleton = { "망자의 땅을 가득 메운 해골. 하나하나는 약하지만 끝없이 몰려온다. 갈비뼈 사이의 핵을 부숴야 멈춘다.", "물량·핵" }
D.SkeletonWarrior = { "녹슨 검과 방패를 든 해골. 보통 스켈레톤보다 끈질기다.", "방패" }
D.SkeletonArcher = { "뒤에서 활을 쏘는 해골. 앞줄이 막는 사이 화살을 퍼붓는다.", "원거리" }
D.SkeletonMage = { "어둠의 마법을 쓰는 해골. 무리 뒤에 숨어 있으니 먼저 찾아 없애야 한다.", "어둠 마법" }
D.Banshee = { "떠도는 여인의 원혼. 먼저 공격하지 않지만, 건드린 자에게 「원한의 징표」를 새겨 끝까지 따라온다. 물리 공격이 잘 듣지 않는다.", "원한의 징표·물리 내성" }
D.SkullRat = { "해골만 남은 쥐. 싸울 힘은 거의 없고 시체 사이를 돌아다닌다.", "무해" }
D.ElderGhoul = { "오래 묵은 구울. 몸집이 크고 굶주림이 깊다.", "물어뜯기" }
D.GhoulLord = { "엘더 구울들을 거느리는 구울의 우두머리.", "무리 지휘" }
D.Deathfiend = { "칼과 방패가 된 팔을 가진 3m 인간형 언데드. 느리고 영역 밖으로는 쫓지 않지만, 상처가 다시 아물고 구울을 불러낸다. 넘어지면 일어나지 못한다.", "재생·구울 소환·영역" }
D.ChimeraWolf = { "머리가 여럿 달린 근육질 늑대. 덮쳐서 상대를 쓰러뜨린다.", "여러 머리·무력화" }
D.Dullahan = { "목 없는 기사. 물리 공격이 거의 들지 않으니 마법이나 속성으로 상대해야 한다.", "높은 물리 내성" }
-- 2층 바위사막
D.Kobold = { "개 머리를 한 작은 마물. 무리 지어 몰려다닌다.", "무리" }
D.KoboldShield = { "큰 방패를 든 코볼트. 앞을 막는 사이 동료들이 덤빈다.", "방패" }
D.CorruptedGnome = { "타락한 노움. 보통 노움보다 사납고 단단하다.", "동화·기습" }
D.StoneGolem = { "바위로 된 골렘. 「진압」으로 상대를 움직이지 못하게 묶는다. 맞으면 풀린다. 단단한 내핵이 있다.", "진압·내핵" }
D.MegalithSoldier = { "거대한 돌덩이 병사. 느리지만 한 방이 무겁다.", "내려찍기" }
D.Sandman = { "모래로 된 사람 꼴의 마물. 모래를 뿌려 발을 무겁게 만든다.", "둔화" }
D.Sandworm = { "모래 바다 속을 헤엄치는 거대한 벌레. 모래 둔덕만 움직이다 발밑에서 솟구친다.", "모래 속 이동·솟구치기" }
D.Deathworm = { "샌드웜의 상위 변이종. 샌드웜을 많이 잡으면 땅이 흔들리고 모래폭풍과 함께 상체만 솟아오른다.", "모래폭풍·출현 조건" }
-- 3층 순례자의 길
D.Lizardman = { "습지에 사는 도마뱀 인간. 창을 들고 무리 지어 싸운다.", "창·무리" }
D.LizardScout = { "열을 느껴 숨은 상대도 찾아내는 리자드맨 척후병. 은신이 통하지 않는다.", "열 감지" }
D.Frogman = { "몸이 미끈한 점액으로 덮인 개구리 인간. 공격이 미끄러져 빗나가고, 뛰어올라 피한다.", "미끈한 점액·회피" }
D.FrogShaman = { "독을 다루는 프로그맨 주술사.", "독" }
D.Wormstone = { "돌껍질을 두른 벌레. 닿으면 몸이 차갑게 식는 「저체온증」에 걸린다.", "저체온증" }
D.IronFalcon = { "강철 깃털을 가진 매. 하늘에서 내리꽂힌다.", "급강하" }
D.SteelGuard = { "강철바위 언덕을 지키는 갑주 병사.", "단단한 갑주" }
D.Iantro = { "무리 지어 다니는 덩치 큰 마물. 「균형추」 덕에 밀쳐지지 않는다.", "균형추·넉백 면역" }
D.OrcWarrior = { "타고난 힘으로 밀어붙이는 오크 전사. 군락지 곳곳에 있다.", "힘" }
D.OrcArcher = { "군락지 높은 곳에서 화살을 쏘는 오크.", "원거리" }
D.OrcShaman = { "오크 주술사. 상대의 발을 묶는 주술을 건다.", "둔화 주술" }
D.OrcGreatWarrior = { "오크 중에서도 손꼽히는 대전사. 이들이 지닌 마석이 오크의 영웅을 깨운다고 한다.", "내려찍기·대전사의 마석" }
D.OrcHeroDanish = { "군락지 제단에서 깨어나는 세 오크 영웅 중 하나. 큰 도끼를 쓴다. 체력이 반 아래로 떨어지면 몸이 커진다.", "영웅의 길·거대화" }
D.OrcHeroBelta = { "세 오크 영웅 중 하나. 대검을 쓴다. 쓰러질 듯할수록 더 단단해진다.", "영웅의 길·거대화" }
D.OrcHeroTargus = { "세 오크 영웅 중 하나. 긴 창을 쓴다.", "영웅의 길·거대화" }
D.HalfTroll = { "2.5m의 반쪽 트롤. 요정 냄새를 쫓아 끈질기게 따라온다.", "요정 추적·재생" }
D.Carnivaro = { "석궁을 든 사냥꾼 마물. 투명한 지뢰를 깔고 사냥개를 부르며, 노린 사냥감은 끝까지 쫓는다. 숲에 오래 있을수록 나타난다.", "석궁·투명 지뢰·사냥개·추적" }
D.CarnivaroHound = { "카니바로가 부르는 사냥개.", "추적" }
D.NamelessStatue = { "조각 사원에 늘어선 목 없는 석상들 가운데 하나. 가까이 가면 돌먼지를 떨구며 걸어 나온다.", "석상인 척·넉백 면역" }
D.Dryad = { "나무의 정령. 다가온 자를 「매혹」해 제 곁으로 끌어당긴다.", "매혹" }
-- 4층 천공의 탑
D.BlueGiant = { "푸른 갑주를 두른 5m의 이족 보행 거신. 탐험가 다섯이 뭉쳐야 잡는다는 중간 보스.", "철퇴·무게로 밀기" }
D.Troll = { "4m가 넘는 회백색 거인. 송곳니가 입 밖으로 삐져나왔고 척추가 굽었다. 무엇보다 재생력이 무섭다. 심장이나 머리를 부숴야 한다.", "재생" }
D.Baikundus = { "두 발로 걷는 산양 마물. 뿔까지 2.5m, 초대형 핼버드를 휘두르며 「메에엑」 하고 운다.", "핼버드" }
D.Baphomet = { "바이쿤두스의 상위 변이종. 미로의 마법진으로 불려 나온다. 잡으면 미로 전체의 지도를 얻는다.", "마법진·소환" }
D.Argos = { "몸 곳곳에 눈이 달린 「미궁의 악마」. 숨은 자도 꿰뚫어 보고 눈빛으로 태운다.", "은신 간파·눈빛 광선" }
D.Larkaz = { "라르카즈의 미로 주인. 고유한 이름을 가진 미노타우로스 상위 변이종. 거대한 불길이 가죽을 덮고 있다.", "불타는 가죽·돌진" }
D.Gardener = { "탑을 점령했던 마녀 세력의 정원을 지키는 나무 거인.", "뿌리·소환" }
-- 5층 대마경 · 지옥불 협곡 / 망령의 협곡
D.FireDead = { "불길 속에서 죽은 자의 망령. 몸이 아직도 타오른다.", "화염" }
D.RedMud = { "끓는 붉은 진흙 덩어리. 밟으면 발이 묶인다.", "둔화" }
D.StoneBurn = { "달궈진 바위 거인. 내려찍으면 주변이 불바다가 된다.", "내려찍기·화염" }
D.HellFlame = { "지옥불이 뭉쳐 생긴 불꽃 마물.", "화염" }
D.Milarodon = { "등에 거울을 단 아이만 한 다람쥐. 싸우지 않고 도망 다닌다. 잡으면 등의 거울이 떨어진다.", "도망·불의 거울" }
D.Ifrit = { "온몸이 불로 덮인 짐승. 지옥불 협곡 가장 깊은 곳의 주인. 「불타는 가죽」이 다가오는 자를 태운다.", "불타는 가죽·불기둥" }
D.CorruptCreature = { "망령의 협곡을 떠도는 일그러진 피조물.", "어둠" }
D.CurseStone = { "저주가 깃든 돌. 맞은 자에게 저주를 남긴다.", "저주" }
D.BloodWraith = { "피를 탐하는 원귀. 상처를 벌려 피를 빼앗는다.", "출혈" }
D.Darkirion = { "망령의 협곡의 거대한 어둠 짐승.", "내려찍기" }
D.SoulRider = { "소울이터가 불러내는 머리 없는 기병.", "돌격" }
D.SoulEater = { "미궁이 열릴 때 단 한 마리만 나타나는 희귀종. 영혼기병을 불러낸다. 6층으로 가려면 반드시 잡아야 한다.", "영혼기병 소환·6층의 열쇠" }
-- 5층 히든 필드 불의 거울
D.DoomSprite = { "불의 거울 너머 세계를 떠도는 파멸의 불꽃 요정.", "화염" }
D.Gremlin = { "불의 거울 세계에 사는 장난꾸러기 마물.", "기습" }
D.ChaosBug = { "혼돈을 퍼뜨리는 벌레. 물린 자는 정신이 흐려진다.", "혼란" }
D.FlameWolf = { "불꽃 갈기를 가진 늑대.", "화염·무리" }
D.HeadHunter = { "목을 노리는 사냥꾼.", "치명타" }
D.Salamander = { "불 속에 사는 도마뱀 정령.", "화염·내려찍기" }
D.Redwood = { "불타는 숲의 거목이 일어난 마물.", "뿌리·내려찍기" }
D.Bertas = { "불의 거울 세계에 드물게 나타나는 희귀종.", "불기둥" }
-- 6층 대해
D.Krungbi = { "사람 얼굴보다 큰 곤충형 마물. 활공해 날아들고 벌레 떼를 부른다.", "활공·벌레 떼" }
D.BugSwarm = { "크룽비가 부르는 작은 벌레 떼.", "소환수" }
D.Stirep = { "대형견만 한 가재 괴물. 파루네 섬 해안을 기어 다닌다.", "집게" }
D.LanemutWarrior = { "6층 바다를 대표하는 해양 마물의 전사.", "창" }
D.ConchHorn = { "소라 껍데기를 쓴 마물. 멀리서 독액을 내뿜는다.", "독액" }
D.Garbel = { "잡으면 둘로 갈라지는 마물. 세 번까지 증식한다.", "증식" }
D.Siren = { "노래로 홀리는 바다의 여인.", "매혹" }
D.SirenQueen = { "파루네 첫 번째 물결의 우두머리. 삼지창을 들고 「캬아아악」 하고 운다. 곁에 오래 있으면 노래에 힘이 빠진다.", "바다의 노래·소용돌이·세이렌 소환" }
D.GuanoSerpent = { "파루네 두 번째 물결의 우두머리인 바다뱀.", "물어뜯기" }
D.Elfrot = { "파루네 세 번째 물결의 우두머리.", "내려찍기" }
D.Stormgush = { "「바다의 오우거」라 불리는 5m의 갑각 해수종. 뼈 삼지창과 긴 꼬리를 쓰고, 물리와 마법 모두 잘 막으며 재생력이 엄청나다. 7층 클랜 수십 명이 달라붙어 잡는다.", "용맥·소용돌이·폭풍의 눈·재생" }
-- 6층 히든 필드 아틀란테
D.SeabedGuard = { "가라앉은 도시 아틀란테를 지키는 수호병.", "내려찍기" }
D.SeaGodStone = { "움직이지 못하는 석상형 마물. 물리 공격이 잘 들지 않고, 느리지만 강력한 한 방을 멀리서 쏜다.", "물리 내성·원거리 포격" }
D.Rabitor = { "아틀란테 바닥을 누비는 마물.", "돌진" }
D.MermalPriest = { "아틀란테 사원 앞을 지키는 주술사.", "소환" }
D.NagaColossus = { "거대한 나가. 삼지창을 던지고 물의 장막을 친다.", "삼지창 투척·물의 장막" }
D.RiuMobydick = { "아틀란테 바닥을 헤엄치는 흰 고래.", "돌진·물기둥" }
D.DeepGiant = { "푸른 알에 다가서면 깨어나는 심해의 거인. 심장에 모아 둔 생명력으로 상처를 메운다. 약점은 심장.", "칼날 급류·생명의 근원·심장" }
D.DeepGiantSwarm = { "9층에선 심해 거인이 잡몹처럼 무리 지어 다닌다. 심장은 드러나지 않는다.", "무리" }
-- 6층 해골섬 · 종말의 기억
D.SkullKing = { "해골섬 카타코마의 우두머리 불사종. 영혼 구슬이 깎일 때마다 저주·소환·즉사기를 쓰고, 마지막엔 「영원한 해방」으로 날뛴다.", "광역 저주·영혼 흡수·영원한 해방" }
D.DoomZealot = { "불붙은 철퇴를 든 종말섬의 광신도.", "내려찍기·화상" }
D.DoomMemory = { "불타 죽은 자들의 기억이 뭉친 영체.", "공포" }
D.CharmFlower = { "꽃가루로 홀려 끌어들이는 거대한 꽃.", "매혹" }
D.MirrorHound = { "거울 비늘로 덮인 사냥개. 떼로 덮친다.", "무리" }
D.SnigturaArta = { "아르타 비밀기지 깊은 곳의 종말의 뱀. 영혼력이 거의 봉인되는 곳에서 싸워야 한다.", "만독지체·멸망의 씨앗" }
D.DoomBeast = { "종말섬 한가운데의 무등급 특수 보스. 마녀가 순례자를 개조해 만든 마물이다. 섬의 마물을 처리할수록 힘이 약해진다.", "권능 약화" }
-- 7층 암흑대륙
D.Deadburn = { "원귀의 협곡을 떠도는 불탄 시체.", "화염" }
D.CanyonWraith = { "안개 속을 떠도는 망령. 물리로는 잡기 어렵다.", "물리 내성" }
D.DeadEye = { "외눈이 붉게 빛나는 해골 저격수.", "저격" }
D.ToothSkeleton = { "이빨이 유난히 큰 해골. 물어뜯어 피를 흘리게 한다.", "출혈" }
D.Ghosties = { "떼 지어 덮치는 작은 유령들.", "무리" }
D.CliffGhoul = { "절벽에 매달려 있다가 셋이 함께 덮치는 구울.", "매복" }
D.MalderElephant = { "회색 벌판을 누비는 거대한 코끼리 짐승.", "들이받기" }
D.SkeletonMermaidQueen = { "검은 바다 기슭의 해골 인어 여왕. 티쓰 스켈레톤을 부른다.", "소환" }
D.GigaWolf = { "강철로 개조된 야수. 판텔리온 유적지의 기계 마물 중 하나.", "강철 몸" }
D.IronWing = { "드론처럼 날아다니는 기계 마물.", "비행" }
D.Doppelr = { "이종족을 쏙 빼닮은 마물. 기계 마물 사이에 섞여 있다.", "변장" }
D.ArcaneGolem = { "판텔리온의 거대한 마공학 골렘.", "진압·내려찍기" }
D.VoidAnt = { "회색 벌판을 메우는 공허의 개미 떼.", "무리" }
D.Helgum = { "회색 벌판의 마물.", "상태 이상" }
D.Mainum = { "회색 벌판의 덩치 큰 마물.", "내려찍기" }
D.Zambet = { "독을 품은 회색 벌판의 마물.", "독" }
D.BrassExecutioner = { "놋쇠 갑주의 처형자. 몸놀림이 민첩해 창을 피한다.", "회피·내려찍기" }
D.DarkCrystal = { "어둠이 맺힌 수정 마물.", "어둠" }
D.Karpa = { "회색 벌판 깊은 곳의 마물.", "물어뜯기" }
D.Byterion = { "회색 벌판의 희귀한 야수종. 약점 속성이 없고 물리 공격이 거의 들지 않는다. 가까이 있는 사람이 많을수록 질겨진다.", "물어뜯기·높은 물리 내성·레이드" }
D.Belarios = { "용의 산맥에 사는 이무기. 마법에 대한 저항이 어느 마물보다 높다.", "재해·파쇄·용의 보주·죽음의 숨결·탐욕의 비늘" }
D.UndyingBayon = { "불멸의 땅에서 되살아난 고대 영웅. 나타날 때마다 다른 정수를 쓰고, 「초월」로 점점 강해진다.", "정수 조합·초월·레이드" }
D.BoneDragonianLord = { "용의 심처를 지키는 뼈만 남은 용인.", "내려찍기·레이드" }
D.RisenExplorer = { "불멸의 땅에서 죽은 탐험가가 언데드로 되살아난 것. 어제의 동료를 공격한다.", "불멸의 속삭임" }
-- 7층 아이스록
D.StoneWinter = { "아이스록 평야의 초대형 얼음 바위 거인.", "눈사태·빙벽" }
D.FrostGuardian = { "얼음 갑주를 두른 수호자.", "서리 방패·빙결 창" }
D.GlacierGiant = { "빙하를 집어던지는 얼음 거인.", "빙하 던지기·한파" }
D.Meran = { "아이스록 얼음 동굴에만 사는 비룡.", "서리 숨결·고드름 비" }
D.FrozenSoul = { "얼어붙은 혼령. 닿으면 몸이 굳는다.", "둔화" }
D.FrostfireTurtle = { "등에 서리불꽃을 지고 다니는 고위 거북.", "내려찍기" }
D.TaintedSnowSpirit = { "더럽혀진 눈의 정령.", "둔화" }
D.Lich = { "얼어붙은 영혼을 부리는 마법사 언데드.", "소환" }
D.FrozenWebter = { "얼음 거미줄을 쏘는 동굴 벌레.", "둔화" }
D.FrostfireGoblin = { "푸른 서리불꽃을 던지는 고블린 변이종.", "서리불꽃" }
D.UnmeltingCocoon = { "녹지 않는 얼음 고치. 안에서 웹터가 깨어 나온다.", "부화" }
D.BlueFlameBird = { "빙하의 눈에서 잡혔다는 푸른 불꽃 새.", "비행" }
-- 8층 균열
D.LightSpirit = { "빛의 도시를 떠도는 정령.", "빛" }
D.GuardianAngel = { "밀라옐 곁을 지키는 수호천사.", "내려찍기" }
D.Milayel = { "빛의 도시 칼헤움 마지막 방의 수호자 「천계의 창지기」. 하늘에서 창이 수십 갈래로 쏟아지고, 끝내 빛의 날개를 펼친다.", "재귀·빛의 가호·혜성분열·강림" }
D.Drake = { "적룡의 권속. 불타는 동굴과 용암 강에 산다.", "화염" }
D.LavaGiant = { "흑색 대리석 통로를 지키는 용암 거인.", "내려찍기·열기" }
D.RedDragon = { "적룡의 심처 가장 깊은 곳의 주인. 「붉은 숨결」은 웬만해선 즉사다. 기둥 뒤로 숨어라.", "붉은 숨결·용의 위압" }
D.BoneDragonian = { "뼈만 남은 용인. 네크로폴리스와 별무덤에서 마주친다.", "내려찍기" }
D.WraithKnight = { "머리 없는 망령 기사.", "상태 이상" }
D.Ebilus = { "네크로폴리스의 수호자. 「이교 제단」을 세우고 그 위에서 몇 번이고 되살아난다. 제단부터 부숴라.", "이교 제단·부활" }
D.Wyvern = { "왕의 둥지의 와이번.", "급강하" }
D.Inmyeonjo = { "사람 얼굴을 한 거대한 새. 둥지 언덕의 주인.", "둔화·비행" }
D.WyvernLord = { "왕의 둥지 꼭대기의 와이번 왕.", "폭풍의 눈·소환" }
D.FrostKnight = { "서리군주의 궁전을 지키는 기사.", "내려찍기·빙결" }
D.FrostLord = { "얼음 왕좌의 주인. 바바리안 족장도 젊을 때 들어갔다가 죽을 뻔했다는 곳이다.", "빙결·얼음 기둥·폭풍의 눈" }
-- 9층 별무덤
D.Bayon = { "옛바위 초원에 서 있는 되살아난 고대 영웅. 3등급 중 유일한 소형으로, 정수를 써서 싸운다.", "정수 조합" }
D.Ogre = { "「숲의 폭군」. 혼자 다니는 보스급 마물로, 맨몸으로 싸우는 힘은 땅 위에서 가장 세다.", "내려찍기" }
D.VolHerchan = { "온몸이 껍질로 덮인 초대형 마물. 무리 지어 다니며 무엇보다 단단하다.", "최상위 방어력·무리" }
D.Popensis = { "맹독 용암지의 하위 마물.", "독" }
D.Hopfish = { "망둥어처럼 생긴 물고기 마물. 꿈결 폭포에 산다.", "뛰어오르기" }
D.Nightmare = { "꿈결 폭포를 달리는 악몽의 말.", "공포" }
D.ZombieLord = { "용골산을 메우는 언데드. 한 마리는 약하지만 물량으로 민다.", "물량" }
D.GigaZeros = { "운석 크레이터에 벼락이 꽂히며 생겨나는 빛의 거인. 강력한 전기를 쓰고 엄청나게 빠르다.", "전격·민첩" }
D.Drizen = { "꿈결 폭포의 거대한 뱀. 「꿈꾸는 연못」 안에서는 모든 피해와 해로운 효과가 사라진다.", "꿈꾸는 연못" }
D.BoneDragon = { "용골산의 특수 보스인 뼈 용. 마지막 단계 전까지 마법이 통하지 않는다. 드러난 뼈 부위를 부숴라.", "본 브레스·마법 면역·부위 파괴" }
D.PrimordialDragon = { "태고의 땅에서 특별한 조건으로만 불러낼 수 있는 존재. 수백 번 도전 끝에야 쓰러뜨렸다는 이야기가 전해진다.", "태고의 숨결" }
-- 9층 이터널 홀
D.PrimalEarth = { "이터널 홀 대지 지대의 원시 정령.", "토성체" }
D.PrimalWater = { "물의 원시 정령.", "물의 장막" }
D.PrimalFire = { "화염 지대의 원시 정령.", "불기둥·열기" }
D.PrimalWind = { "바람의 원시 정령.", "폭풍의 눈" }
D.EarthSpirit = { "대지의 정령.", "대지" }
D.WaterSpirit = { "물의 정령.", "물" }
D.FireSpirit = { "화염의 정령.", "화염" }
D.WindSpirit = { "바람의 정령.", "바람" }
-- 9층 균열 지옥성
D.HellHound = { "호랑이만 한 눈 넷 달린 들개. 온몸이 검은 불꽃이다.", "검은 불꽃·무리" }
D.HellGuard = { "지옥성 성문을 지키는 수호병.", "방패" }
D.HellKnight = { "지옥성의 기사단.", "내려찍기" }
D.Abyssfish = { "9층 균열에서 처음 발견된 물고기. 이 정수 하나가 역사상 가장 비싼 값에 팔렸다고 한다.", "희귀 정수" }
D.Ramansis = { "지옥성 어딘가에 숨겨진 마물. 보통 방법으로는 절대 마주칠 수 없다.", "숨겨진 방" }
D.Nibarok = { "검은 해자에 가끔 나타나는 귀한 마물.", "희귀" }
D.Taurburd = { "지옥성 안에서만 나오는 지옥의 황소. 정수에 패시브가 없는 대신 액티브가 일곱 개다.", "내려찍기·불기둥·열기" }
-- 10층 심연
D.Gilthigos = { "날개 달린 돼지 새끼 같은 악마. 같은 마물을 먹는다. 공격력은 2등급을 넘지만 맷집은 아주 약하다.", "유리대포·악마종" }
D.Kryptid = { "「타락의 전조」를 몰고 오는 심연의 마물.", "타락의 전조" }
D.Snigtura = { "종말의 뱀. 온몸이 독이다. 죽음 직전에 한 번 다시 일어선다.", "만독지체·회광반조·멸망의 씨앗" }
D.Noctar = { "심연의 계층군주. 이 자를 쓰러뜨리면 심연의 문이 열린다.", "그림자 분신·내려찍기" }
D.NoctarShade = { "녹타르가 만들어 내는 그림자 분신.", "분신" }
-- 1층 균열
D.Deadman = { "핏빛성채 외곽을 지키는 데드맨. 잡아도 마석을 남기지 않는다.", "무리" }
D.SoldierDeadman = { "검을 든 병사 데드맨.", "검" }
D.CommanderDeadman = { "데드맨 무리를 이끄는 지휘관.", "내려찍기" }
D.CorpseGolem = { "지하 감옥의 시체골렘. 살점을 터뜨려 산성 독을 뿌린다. 불에 약하다.", "살점 폭발·산성 독·불에 약함" }
D.GargoyleStatue = { "악마 숭배실을 지키는 석상. 돌처럼 굳게 만든다.", "석화" }
D.BoneKnight = { "뼈로 된 기사.", "내려찍기" }
D.Blatter = { "핏빛성채의 수호자인 저주받은 데스나이트. 「원한」에 걸리면 치유와 재생이 크게 줄어든다.", "원한·어둠" }
D.Camborimer = { "핏빛성채에 아주 드물게 나타나는 뱀파이어 공작. 어둠 속에서 상처가 아문다.", "흡혈·재생" }
D.FrostWolf = { "빙하굴 얼음 동굴의 늑대 무리.", "냉기·무리" }
D.Yeti = { "빙하굴 문지기. 맞으면 오한이 든다.", "오한·내려찍기" }
D.Katumba = { "토템을 지키는 예티의 상위 변이종 「설원의 군주」.", "진압·내려찍기" }
D.IceGolem = { "주변에 냉기를 내뿜는 얼음 골렘.", "냉기 오러" }
D.Owlbear = { "올빼미 머리를 한 곰.", "내려찍기" }
D.IceOrc = { "얼음 기둥 앞을 지키는 아이스 오크 전사.", "큰 도끼" }
D.IceOrcShaman = { "냉기 주술을 쓰는 아이스 오크.", "냉기 주술" }
D.Tarunbas = { "빙하굴의 수호자, 얼음 몽둥이를 든 라이칸스로프. 얼음 속성이라 전격에 약하다.", "냉기·전격에 약함" }
D.Kirdui = { "빙하굴에 아주 드물게 나타나는 타락한 트롤.", "재생" }
D.GoblinMiner = { "녹색 탄광 갱도의 고블린 광부.", "곡괭이" }
D.MineralSlime = { "광물을 먹고 단단해진 슬라임.", "물리 내성" }
D.Slime = { "킹 슬라임 곁을 기어 다니는 작은 슬라임.", "무리" }
D.HobgoblinMiner = { "덩치 큰 홉고블린 광부.", "내려찍기" }
D.CopperGolem = { "구리로 된 골렘.", "내려찍기·넉백 면역" }
D.GoblinBomber = { "무너진 다리를 지키는 고블린 폭탄병. 폭탄을 멀리서 던진다.", "폭탄" }
D.KingSlime = { "50m 공동을 가득 채운 거대한 슬라임.", "내려찍기" }
D.Mummy = { "강철의 묘를 떠도는 미라.", "무리" }
D.Buriedan = { "도끼를 든 묘지기 언데드.", "도끼" }
D.GuardianEye = { "함정 회랑을 감시하는 떠다니는 눈.", "광선" }
D.IronCavalry = { "강철 갑주의 기병. 멀리서 돌격한다.", "돌격·물리 내성" }
D.IronLizardman = { "강철 비늘의 리자드맨.", "물리 내성" }
D.Ildium = { "강철의 분묘의 주인 「철인」.", "내려찍기·높은 물리 내성" }
-- 2층 균열
D.KoboldGunner = { "권총을 든 코볼트. 총포 사막에선 원거리 공격이 무엇이든 꿰뚫는다.", "총·원거리 관통" }
D.CannonGolem = { "등에 대포를 단 골렘.", "포격" }
D.WestSandman = { "총을 든 사막의 샌드맨.", "총" }
D.GunBoss = { "총포 사막 무법자들의 두목.", "속사" }
-- 3층 균열 백색신전
D.WhiteArmorGuard = { "백갑 석실의 수호병.", "넉백 면역" }
D.GreenArmorScout = { "녹갑 석실의 탐사병. 멀리서 돌진해 온다.", "돌진" }
D.SilverProphet = { "은실의 예언병. 맞으면 두려움에 떤다.", "예언·공포" }
D.BlueWhiteJudge = { "청백궁의 심판자. 활을 쏜다.", "원거리" }
D.DoomKnight = { "정원 돔의 수호자 「종말의 기사」. 혼령마를 타고 오다 내려 싸우며, 장비를 부숴 생명력을 채우고 끝내 몸을 키운다.", "기사도·거대화" }
D.SpiritHorse = { "종말의 기사가 타는 혼령마.", "돌진" }
-- 4층 균열
D.GoldGolem = { "황금 유적의 황금 골렘.", "내려찍기" }
D.GoldScarab = { "황금 풍뎅이 떼.", "무리" }
D.Kalpion = { "황금 유적의 수호자 「황금독니」. 독니에 물리면 순식간에 독이 퍼진다.", "황금 독니" }
D.DoppelSpawn = { "그림자 동굴의 도플갱어 하위 개체. 마석을 남기지 않는다.", "무리" }
D.Manticore = { "도플갱어 숲의 만티코어.", "돌진·내려찍기" }
D.Bicorn = { "뿔 둘 달린 검은 말.", "돌진" }
D.Kulbes = { "덮쳐서 기절시키는 사냥개.", "기절" }
D.DoppelSoldier = { "그림자 제단의 도플갱어 분신.", "검" }
D.Doppelganger = { "싱크홀 아래 꼬마 모습을 한 검은 점액. 자신을 복제하고 바꿔치기하며, 죽을 때 결정이 되어 거의 모든 피해를 막는다.", "자가복제·바꿔치기·결정화" }
-- 5층 균열
D.Pianil = { "불타는 숲의 주인 「화주」. 스킬을 쓸 때마다 화염 낙인이 터진다.", "재의 낙인·잿불의 종" }
D.RiftLight = { "빛의 틈새를 떠도는 정령.", "빛" }
D.Herja = { "빛의 틈새 끝의 지옥거인. 눈 하나 달린 키클롭스.", "파동 연결" }
D.Hausiel = { "영혼의 요새 꼭대기의 눈깔 마석 「영혼지기」. 오래 걸릴수록 강해진다.", "방어체계·시간에 비례해 강화" }
D.Humerite = { "낙원의 섬 동굴의 휴머라이트.", "무리" }
D.Illumanica = { "검붉은 샘의 상위 변이종.", "내려찍기" }
D.Mortis = { "종유석 공동의 「몽상가」. 「꿈의 왕국」으로 싸움터가 네 번 바뀐다.", "꿈의 왕국" }
-- 7층 균열
D.BalantisFixer = { "발란티스의 묘궁의 해결사.", "돌진" }
D.BalantisKnight = { "발란티스의 기사.", "내려찍기" }
D.IceMass = { "얼어붙은 전당의 빙괴.", "냉기" }
D.FrozenMimic = { "얼음 상자로 위장한 미믹.", "위장" }
D.BalantisMage = { "냉기를 쓰는 발란티스 마법사.", "냉기 마법" }
D.BalantisCourtKnight = { "발란티스 궁정 기사.", "넉백 면역" }
D.Balantis = { "「몰락의 별」. 불 속성이 아니면 공격이 통하지 않는다. 쓰러뜨려도 하늘에 별을 띄우고 버틴다.", "불만 통함·병사 소환·영면을 거부하는 자" }
D.Gachabon = { "발란티스의 묘궁에 드물게 나타나는 거대한 해골 수호자.", "어둠" }
-- 균열 공용
D.Mimic = { "보물 상자로 위장한 마물. 열면 깨어난다. 잡으면 그 자리의 보물을 떨군다.", "위장·보물창고" }
D.Imp = { "균열 방에 가끔 숨어 있는 작은 불의 악마.", "화염" }

-- 장(챕터): 층·지역. 몬스터 순서 = 도감 칸 순서
Codex.FLOOR_CHAPTERS = {
	{ id = "F1", floor = 1, name = "수정동굴", gold = 30000, mons = { "Goblin", "Ghoul", "Gnome", "BladeWolf" } },
	{ id = "F2N", floor = 2, name = "고블린 숲", gold = 50000, mons = { "Goblin", "GoblinSword", "GoblinArcher", "Hobgoblin" } },
	{ id = "F2E", floor = 2, name = "짐승의 소굴", gold = 50000, mons = { "GiantBladeWolf", "BloodBladeWolf", "WallMole", "WallMoleQueen", "HalfMoonRockBear", "Vulkar", "SaberTiger", "Werewolf" } },
	{ id = "F2S", floor = 2, name = "망자의 땅", gold = 50000, mons = { "Skeleton", "SkeletonWarrior", "SkeletonArcher", "SkeletonMage", "Banshee", "SkullRat", "Ghoul", "ElderGhoul", "GhoulLord", "Deathfiend", "ChimeraWolf", "Dullahan" } },
	{ id = "F2W", floor = 2, name = "바위사막", gold = 50000, mons = { "Kobold", "KoboldShield", "Gnome", "CorruptedGnome", "StoneGolem", "MegalithSoldier", "Sandman", "Sandworm", "Deathworm" } },
	{ id = "F3", floor = 3, name = "순례자의 길", gold = 80000, mons = {
		"Lizardman", "LizardScout", "Frogman", "FrogShaman", "Wormstone", "IronFalcon", "SteelGuard", "Iantro",
		"OrcWarrior", "OrcArcher", "OrcShaman", "OrcGreatWarrior", "OrcHeroDanish", "OrcHeroBelta", "OrcHeroTargus",
		"HalfTroll", "Carnivaro", "CarnivaroHound", "Dryad", "NamelessStatue",
	} },
	{ id = "F4", floor = 4, name = "천공의 탑", gold = 120000, mons = { "BlueGiant", "Troll", "Baikundus", "Baphomet", "Argos", "Larkaz", "Gardener" } },
	{ id = "F5", floor = 5, name = "대마경", gold = 200000, mons = { "FireDead", "RedMud", "StoneBurn", "HellFlame", "Milarodon", "Ifrit", "CorruptCreature", "CurseStone", "BloodWraith", "Darkirion", "SoulRider", "SoulEater" } },
	{ id = "F5M", floor = 5, name = "불의 거울", gold = 200000, mons = { "DoomSprite", "Gremlin", "ChaosBug", "FlameWolf", "HeadHunter", "Salamander", "Redwood", "Bertas" } },
	{ id = "F6", floor = 6, name = "대해", gold = 300000, mons = { "Krungbi", "Stirep", "LanemutWarrior", "ConchHorn", "Garbel", "Siren", "SirenQueen", "GuanoSerpent", "Elfrot", "Stormgush" } },
	{ id = "F6A", floor = 6, name = "아틀란테", gold = 300000, mons = { "SeabedGuard", "SeaGodStone", "Rabitor", "MermalPriest", "NagaColossus", "RiuMobydick", "DeepGiant" } },
	{ id = "F6D", floor = 6, name = "해골섬 · 종말의 기억", gold = 300000, mons = { "SkullKing", "DoomZealot", "DoomMemory", "CharmFlower", "MirrorHound", "SnigturaArta", "DoomBeast" } },
	{ id = "F7", floor = 7, name = "암흑대륙", gold = 500000, mons = {
		"Deadburn", "CanyonWraith", "DeadEye", "ToothSkeleton", "Ghosties", "CliffGhoul", "MalderElephant", "SkeletonMermaidQueen",
		"GigaWolf", "IronWing", "Doppelr", "ArcaneGolem", "VoidAnt", "Helgum", "Mainum", "Zambet", "BrassExecutioner", "DarkCrystal", "Karpa",
		"Byterion", "Belarios", "UndyingBayon", "BoneDragonianLord", "RisenExplorer",
	} },
	{ id = "F7I", floor = 7, name = "아이스록", gold = 500000, mons = { "StoneWinter", "FrostGuardian", "GlacierGiant", "Meran", "FrozenSoul", "FrostfireTurtle", "TaintedSnowSpirit", "Lich", "FrozenWebter", "FrostfireGoblin", "UnmeltingCocoon", "BlueFlameBird" } },
	{ id = "F9", floor = 9, name = "별무덤", gold = 1200000, mons = { "Bayon", "Ogre", "VolHerchan", "Popensis", "Hopfish", "Nightmare", "ZombieLord", "GigaZeros", "Drizen", "DeepGiantSwarm", "BoneDragonian", "BoneDragon", "LavaGiant", "PrimordialDragon" } },
	{ id = "F9E", floor = 9, name = "이터널 홀", gold = 1200000, mons = { "PrimalEarth", "PrimalWater", "PrimalFire", "PrimalWind", "EarthSpirit", "WaterSpirit", "FireSpirit", "WindSpirit" } },
	{ id = "F10", floor = 10, name = "심연", gold = 2000000, mons = { "Gilthigos", "Kryptid", "Snigtura", "Noctar", "NoctarShade" } },
}

-- 균열 장은 균열 설정에서 자동으로(방의 무리·중간 보스·수호자·변종·숨은 몬스터)
local RIFT_GOLD = { [1] = 100000, [2] = 150000, [3] = 200000, [4] = 300000, [5] = 400000, [7] = 700000, [8] = 1000000, [9] = 1500000 }
local function riftMons(def)
	local list, seen = {}, {}
	local function add(id)
		local m = id and Monsters.list[id]
		if m and not seen[id] and m.rank ~= "device" and not m.dummy and (m.exp or 1) > 0 then
			seen[id] = true
			table.insert(list, id)
		end
	end
	for _, ch in def.chapters or {} do
		for _, pack in ch.packs or {} do
			local ids = {}
			for id in pack do
				table.insert(ids, id)
			end
			table.sort(ids, function(a, b)
				return (Monsters.list[a] and Monsters.list[a].grade or 9) > (Monsters.list[b] and Monsters.list[b].grade or 9)
			end)
			for _, id in ids do
				add(id)
			end
		end
		for id in ch.adds or {} do
			add(id)
		end
		add(ch.midboss)
		add(ch.waveBoss)
		add(ch.hidden)
		add(ch.rare and ch.rare.id)
		add(ch.boss)
		add(ch.variant and ch.variant.id)
	end
	return list
end

Codex.chapters = {}
Codex.byId = {}
for _, ch in Codex.FLOOR_CHAPTERS do
	ch.kind = "floor"
	table.insert(Codex.chapters, ch)
end
local riftKeys = {}
for key in Rifts.list do
	table.insert(riftKeys, key)
end
table.sort(riftKeys, function(a, b)
	local fa, fb = Rifts.list[a].floor or 0, Rifts.list[b].floor or 0
	if fa ~= fb then
		return fa < fb
	end
	return Rifts.list[a].name < Rifts.list[b].name
end)
for _, key in riftKeys do
	local def = Rifts.list[key]
	local mons = riftMons(def)
	if #mons > 0 then
		table.insert(Codex.chapters, { id = "R_" .. key, kind = "rift", floor = def.floor or 0, name = def.name, gold = RIFT_GOLD[def.floor or 1] or 300000, mons = mons })
	end
end
-- 균열 공용(미믹·임프)
table.insert(Codex.chapters, { id = "R_COMMON", kind = "rift", floor = 0, name = "균열 곳곳", gold = 100000, mons = { "Mimic", "Imp" } })
for _, ch in Codex.chapters do
	ch.book = ch.name .. " 총람"
	ch.title = ch.name .. " 기록자"
	Codex.byId[ch.id] = ch
end

-- 어느 몬스터가 어느 장에 있나(처치 기록 → 장 완성 검사)
Codex.chaptersOf = {}
for _, ch in Codex.chapters do
	for _, id in ch.mons do
		Codex.chaptersOf[id] = Codex.chaptersOf[id] or {}
		table.insert(Codex.chaptersOf[id], ch.id)
	end
end

-- 위쪽 층 고르기 칩
Codex.TABS = { "1층", "2층", "3층", "4층", "5층", "6층", "7층", "9층", "10층", "균열" }
function Codex.chaptersForTab(tab: string)
	local out = {}
	for _, ch in Codex.chapters do
		if tab == "균열" then
			if ch.kind == "rift" then
				table.insert(out, ch)
			end
		elseif ch.kind == "floor" and tostring(ch.floor) .. "층" == tab then
			table.insert(out, ch)
		end
	end
	return out
end

-- 소문 책: 도서관 책장에 꽂힌 카더라. 처음부터 다 읽을 수 있다
Codex.RUMORS = {
	{ "신전의 비밀", "몸에 깃든 정수가 마음에 들지 않으면, 신전의 사제가 대가를 받고 지워 준다더라. 값이 꽤 나간다지. 다만 한 번 지운 정수는 다시는 돌아오지 않는다고." },
	{ "숨어 있는 노움", "수정동굴의 노움은 3m 안에 들어서기 전까진 보이지 않는다. 바닥이 이상하게 울퉁불퉁하면 발을 멈춰라." },
	{ "밴시를 건드리지 마라", "망자의 땅의 밴시는 먼저 덤비지 않는다. 그런데 한 대라도 치면 원한의 징표가 새겨져 끝까지 쫓아온다더군." },
	{ "흔들리는 모래", "바위사막에서 샌드웜을 계속 잡다 보면 땅이 흔들리고 모래폭풍이 인다. 그때 솟아오르는 놈은 차원이 다르다." },
	{ "오크의 제단", "순례자의 길 오크 군락지 한가운데 제단이 있다. 대전사들이 지닌 마석을 일곱 개 모아 바치면 잠든 영웅들이 깨어난다고." },
	{ "마녀의 숲", "마녀의 숲에 너무 오래 머물지 마라. 시간이 지날수록 석궁 든 사냥꾼이 찾아온다." },
	{ "운명의 계단", "천공의 탑에서 문 셋이 모두 운명의 문양이면, 아무도 모르는 곳으로 이어진다는 소문이 있다." },
	{ "소울이터", "대마경의 소울이터는 미궁이 열릴 때마다 딱 한 마리만 나온다. 6층으로 가려면 그놈을 잡아야 한다." },
	{ "거울 다람쥐", "대마경 어딘가에 등에 거울을 진 다람쥐가 산다. 잡아서 그 거울에 마력을 부으면 불길 너머가 보인다나." },
	{ "땅이 흔들리면", "층에 처음 발을 들였을 때 땅이 흔들리면 근처 어딘가에 균열이 열린 거다. 들어가면 수호자를 잡기 전엔 못 나온다." },
	{ "상자를 조심해라", "던전에서 보물 상자를 보면 한 번쯤 의심해라. 열자마자 이빨을 드러내는 녀석들이 있다." },
	{ "해골왕의 구슬", "해골섬 카타코마의 해골왕은 영혼 구슬이 깎일 때마다 다른 짓을 한다. 마지막엔 미쳐 날뛴다고." },
	{ "불만 통하는 별", "발란티스의 묘궁 가장 깊은 곳의 몰락한 별에게는 불이 아니면 아무것도 통하지 않는다더라." },
	{ "붉은 숨결", "적룡의 숨결을 정면으로 받고 살아남은 자는 없다. 숨을 모으는 게 보이면 기둥 뒤로 뛰어라." },
	{ "비싼 물고기", "9층 균열에서 처음 잡힌 작은 물고기의 정수가 역사상 가장 비싼 값에 팔렸다는 얘기를 들었나?" },
	{ "심연의 문", "10층 심연의 군주를 쓰러뜨리면 닫혀 있던 문이 열린다고 한다. 그 너머를 본 사람은 아직 없다." },
}

-- 비밀 서고는 넣지 않는다(12-05 사용자 결정: 균열 공략·히든 피스 위치는 사람들이 직접 찾게)

return Codex
