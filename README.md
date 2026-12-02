# 던전에서 살아남기 (dungeon-survival)

로블록스 3인칭 숄더뷰 던전 RPG. 한 판 30분 안에 1→10층을 내려가며 정수를 파밍한다.
기획서: 「던전에서 살아남기 기획서 v0.1」 (Claude 문서, 탭: 본문 / 직업·스킬 / 정수 목록 / 원작 설정 자료)

## 폴더 구조 (Rojo 호환)

| 레포 경로 | 스튜디오 위치 | 내용 |
|---|---|---|
| `src/shared/Config/Races.luau` | ReplicatedStorage.Shared.Config.Races | 5종족, 뽑기 확률, 장단점 |
| `src/shared/Config/Jobs.luau` | ReplicatedStorage.Shared.Config.Jobs | 4직업, 기본 공격, 스킬 풀 8개씩 |
| `src/shared/Config/Progression.luau` | ReplicatedStorage.Shared.Config.Progression | 최대 레벨·회귀·스킬 포인트·정수 칸 |
| `src/shared/Remotes.luau` | ReplicatedStorage.Shared.Remotes | RemoteEvent 목록 |
| `src/server/Main.server.luau` | ServerScriptService.Server.Main | 서버 시작점 |
| `src/server/PlayerData.luau` | ServerScriptService.Server.PlayerData | 저장·불러오기·자동 저장 |
| `src/server/RaceService.luau` | ServerScriptService.Server.RaceService | 종족 뽑기, 종족 포인트, 이름표 |
| `src/server/JobService.luau` | ServerScriptService.Server.JobService | 직업 선택 |
| `src/server/CodeService.luau` | ServerScriptService.Server.CodeService | 코드 입력 보상 (코드 목록은 서버에만) |
| `src/server/ProductService.luau` | ServerScriptService.Server.ProductService | 로벅스 결제 처리 (중복 지급 방지) |
| `src/shared/Config/Products.luau` | ReplicatedStorage.Shared.Config.Products | 개발자 상품 목록 (id는 대시보드에서 만든 뒤 입력) |
| `src/client/Main.client.luau` | StarterPlayerScripts.Client.Main | 클라이언트 시작점 |
| `src/client/ShoulderCamera.luau` | StarterPlayerScripts.Client.ShoulderCamera | 숄더뷰 카메라 |
| `src/client/HUD.luau` | StarterPlayerScripts.Client.HUD | 상태 패널, 종족 뽑기 연출, 직업 선택 |
| `src/shared/Config/Combat.luau` | ReplicatedStorage.Shared.Config.Combat | 전투 수치, 자원 방식 2종(soul / soul_stamina), 스탯 공식 |
| `src/shared/Config/Monsters.luau` | ReplicatedStorage.Shared.Config.Monsters | 1층 몬스터 4종(고블린·구울·노움·칼날늑대)과 고블린 덫 |
| `src/shared/Config/Floor1.luau` | ReplicatedStorage.Shared.Config.Floor1 | 1층 수정동굴 설정(원작 기준: 방위 몬스터, 포탈 4개, 고정 장소, 구역별 밝기) |
| `src/server/CaveGenerator.luau` | ServerScriptService.Server.CaveGenerator | 1층 동굴 미로 생성(지형·수정·기념비·포탈 비석·고정 장소), 몬스터 길찾기 |
| `src/server/Floor1Service.luau` | ServerScriptService.Server.Floor1Service | 1층 운영: 생성, 몬스터 무리·덫, 포탈 비석, 입장, 계층군주 경보 |
| `src/client/DungeonClient.luau` | StarterPlayerScripts.Client.DungeonClient | 던전 화면: 구역별 조명, 손불빛, 나침반, 감지 종족 덫·노움 보기, 흔들림 |
| `src/server/CombatService.luau` | ServerScriptService.Server.CombatService | 기본 공격·회피·스킬 판정, 자원, 플레이어 피해 |
| `src/server/Skills.luau` | ServerScriptService.Server.Skills | 스킬 구현 12개 (직업당 Lv 1·3·6) |
| `src/server/MonsterService.luau` | ServerScriptService.Server.MonsterService | 몬스터 생김새·무리·AI(원작 행동)·사망 연출·보상 |
| `src/server/DevCommands.luau` | ServerScriptService.Server.DevCommands | 스튜디오 전용 채팅 명령 |
| `src/client/CombatClient.luau` | StarterPlayerScripts.Client.CombatClient | 전투 UI·입력·이펙트 |
| `tools/build_plaza.luau` | (한 번 실행) | 광장 임시 맵 생성기 |

## 스튜디오 테스트 메모

- 저장까지 테스트하려면 스튜디오 **Game Settings → Security → Enable Studio Access to API Services**를 켠다. 꺼져 있으면 임시 데이터로 돌고 화면에 「저장 안 됨」이 뜬다.
- PC 조작: 마우스가 화면 가운데에 고정됨. Shift를 누르면 고정 ↔ 풀기가 전환된다.

## 진행 현황

- [x] 뼈대: 데이터 저장, 종족 랜덤 뽑기, 직업 선택, 숄더뷰, 광장 임시 맵
- [x] 종족 다시 뽑기: 처음 2회 무료 + 코드 + 종족 변경권(상품 id 입력 전까지 준비 중)
- [x] 전투 프로토타입 v0: 기본 공격·회피·스킬 바 6칸·1층 몬스터 4종·테스트 사냥터 (직업당 스킬 3개 구현, 나머지 「준비 중」)
- [x] 1층 수정동굴 원작대로 재제작: 서버마다 새 동굴 미로, 벽·천장의 보라빛 수정, 가운데 기념비 공동(안전지대), 바깥 암흑지대, 방위별 포탈 비석 4개, 고정 장소 3곳, 몬스터 네 종 원작 행동, 고블린 덫
- [ ] 전투 프로토타입 다음: 나머지 스킬(Lv 10·15·22)·패시브, 전투 자원 방식 결정, 모바일 버튼 배치 점검
- [ ] 매칭·던전 서버 텔레포트

## 전투 테스트 (스튜디오)

- 채팅 명령: `/loadout [레벨]`(스킬 3랭크+스킬 바, 기본 Lv 22), `/lv N`, `/arena`(1층 무작위 위치로 입장), `/regen [시드]`(1층 새로 만들기), `/portal`(가까운 포탈 비석으로), `/lord`(계층군주 경보: 수정이 붉게), `/heal`, `/killall`, `/mode soul|soul_stamina`(자원 방식 비교)
- 광장 던전 입구에서 「입장」을 눌러도 1층으로 간다 (매칭·전용 서버는 다음 단계)
- 스튜디오 도구에서는 `ServerStorage.DevCommand:Fire(player, "/arena")` 로 같은 명령을 보낼 수 있다
- 조작: 좌클릭 기본 공격(누르고 있으면 연속) · 1~6 스킬 · Q 회피 · 왼쪽 Ctrl 누르고 있으면 달리기(기력 소모) · 모바일은 오른쪽 버튼
- 1층 방위(원작): 북 고블린 / 동 칼날늑대 / 남 구울 / 서 노움 / 중심부는 넷 다 / 가운데 기념비 공동은 안전지대
- 1층은 서버가 열릴 때마다 지형이 새로 생긴다 (place 파일에는 동굴이 저장되지 않음, 위치 X=3000)
