# 던전에서 살아남기 (dungeon-survival)

로블록스 3인칭 숄더뷰 던전 RPG. 한 판 최대 1시간 안에 1→10층을 내려가며 정수를 파밍한다.
처음 설계는 Claude 아티팩트 기획서(12월 초), 지금 기준은 `docs/STATUS.md`·`docs/DECISIONS.md`

**진행 상황·다음 할 일은 `docs/STATUS.md`, 새 대화 인수인계는 `docs/HANDOFF.md`** (아래 표는 뼈대가 되는 파일만 — 전체는 `src/`, 시스템별 파일은 `docs/DECISIONS.md`)

## 폴더 구조 (Rojo 호환)

| 레포 경로 | 스튜디오 위치 | 내용 |
|---|---|---|
| `src/shared/Config/Races.luau` | ReplicatedStorage.Shared.Config.Races | 5종족, 뽑기 확률, 장단점 |
| `src/shared/Config/Jobs.luau` | ReplicatedStorage.Shared.Config.Jobs | 4직업, 기본 공격, 직업마다 스킬 12개(액티브 9 · 패시브 3) |
| `src/shared/Config/Progression.luau` | ReplicatedStorage.Shared.Config.Progression | 최대 레벨(100)·스킬 포인트·정수 칸 |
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
| `src/client/HUD.luau` | StarterPlayerScripts.Client.HUD | 상태 패널, 재화, 오른쪽 메뉴, 종족 창 |
| `src/shared/Config/Combat.luau` | ReplicatedStorage.Shared.Config.Combat | 전투 수치(공격 간격·무기별 판정·자원). 스탯 계산은 `Shared/StatCalc` |
| `src/shared/Config/Monsters.luau` | ReplicatedStorage.Shared.Config.Monsters | 몬스터 266종 전부. 레벨은 `Config/MonsterLevels` |
| `src/shared/Config/Floor1.luau` | ReplicatedStorage.Shared.Config.Floor1 | 1층 수정동굴 설정(원작 기준: 방위 몬스터, 포탈 4개, 고정 장소, 구역별 밝기) |
| `src/server/CaveGenerator.luau` | ServerScriptService.Server.CaveGenerator | 1층 네모난 맵 생성(가운데 공동·큰길 넷·방·사잇길·바깥 암흑지대, 천장 빛 줄기, 기념비·포탈 비석·고정 장소), 몬스터 길찾기 |
| `src/server/Floor1Service.luau` | ServerScriptService.Server.Floor1Service | 1층 운영: 생성, 몬스터 무리·덫, 포탈 비석, 입장, 계층군주 경보 |
| `src/client/DungeonClient.luau` | StarterPlayerScripts.Client.DungeonClient | 던전 화면: 구역별 조명, 손불빛, 나침반, 감지 종족 덫·노움 보기, 흔들림 |
| `src/server/CombatService.luau` | ServerScriptService.Server.CombatService | 기본 공격·회피·스킬 판정, 자원, 플레이어 피해 |
| `src/server/Skills.luau` | ServerScriptService.Server.Skills | 직업 스킬 48개 + 정수 스킬 구현 |
| `src/server/MonsterService.luau` | ServerScriptService.Server.MonsterService | 몬스터 생김새·무리·AI(원작 행동)·사망 연출·보상 |
| `src/server/DevCommands.luau` | ServerScriptService.Server.DevCommands | 스튜디오 전용 채팅 명령 |
| `src/client/CombatClient.luau` | StarterPlayerScripts.Client.CombatClient | 전투 UI·입력·이펙트 |
| `src/shared/Config/IconAssets.luau` | ReplicatedStorage.Shared.Config.IconAssets | 아이콘 그림 id 전부 — 스킬·장비·소모품·소재·마석·보물 (`docs/ICON_PLAN.md`) |

## 스튜디오 테스트 메모

- 저장까지 테스트하려면 스튜디오 **Game Settings → Security → Enable Studio Access to API Services**를 켠다. 꺼져 있으면 임시 데이터로 돌고 화면에 「저장 안 됨」이 뜬다.
- PC 조작: 처음엔 마우스가 자유롭고(조준 = 포인터), Shift 를 누르면 가운데 고정 ↔ 풀기가 바뀐다.

## 진행 현황

- `docs/STATUS.md` 0장 표가 기준(여기엔 따로 적지 않음)

## 전투 테스트 (스튜디오)

- 채팅 명령: `/loadout [레벨] [랭크]`(스킬 전부 + 스킬 바, 기본 Lv 34 · 3랭크), `/lv N`, `/arena`(1층 무작위 위치로 입장), `/regen [시드]`(1층 새로 만들기), `/portal`(가까운 포탈 비석으로), `/lord`(계층군주 경보: 수정이 붉게), `/heal`, `/killall`, `/mode soul|soul_stamina`(자원 방식 비교)
- 포탈 앞 발판에 올라서서 「랜덤 매칭 시작하기」를 눌러도 5초 뒤 1층으로 간다(실제 게임에서는 던전 서버로 옮겨 감)
- 스튜디오 도구에서는 `ServerStorage.DevCommand:Fire(player, "/arena")` 로 같은 명령을 보낼 수 있다
- 조작: 좌클릭 기본 공격(누르고 있으면 연속) · 스킬 바 9칸(1~6 · Z · X · C) · Q 회피 · 왼쪽 Ctrl 누르고 있으면 달리기(기력 소모) · 모바일은 오른쪽 버튼
- 1층 방위(원작): 북 고블린 / 동 칼날늑대 / 남 구울 / 서 노움 / 중심부는 넷 다 / 가운데 기념비 공동은 안전지대
- 1층은 서버가 열릴 때마다 지형이 새로 생긴다 (place 파일에는 동굴이 저장되지 않음, 위치 X=3000)

## 성능 규칙 (12-03 정리 — 렉 재발 방지)

모든 층(1~10층·균열)이 **던전 서버 하나에 동시에** 있다(마을은 다른 장소, 스튜디오에서는 둘이 한 판에 같이 돎). 몬스터가 수백 마리, 부품이 수만 개라 아래를 지키지 않으면 렉이 바로 다시 생긴다.

**이미 들어가 있는 장치**
- 스트리밍(플레이스 설정, `default.project.json`에도 기록): `StreamingTargetRadius 768` · `StreamOutBehavior Opportunistic`(멀어진 층은 내 화면에서 내려감) · `PauseOutsideLoadedArea`(덜 불러온 곳에 떨어지지 않음).
- 서버: 플레이어가 근처에 없는 몬스터는 잠든다(`MonsterService.activeRange`).
- 클라이언트 `MonsterCull`: 240m 밖 몬스터는 내 화면에서만 투명 + 정예 윤곽 끔(220m 안이면 다시 보임). 서버 판정·위치는 그대로.
- 몬스터 머리 위 바는 `MaxDistance 60`.

**새로 만들 때 지킬 것**
1. 장식 부품(잎·덤불·풀·잔해·불꽃)은 `CanCollide/CanQuery/CanTouch = false`, **`CastShadow = false`**. 그림자는 벽·기둥처럼 큰 구조물만.
2. 빛(PointLight·SpotLight)은 **`Shadows = false`**가 기본. 그림자 지는 빛은 한 화면에 1~2개까지.
3. `Highlight`는 한 화면에 31개가 한도이고 비싸다. 정예·보스·잠깐 쓰는 효과에만, 쓰고 나면 지운다.
4. 같은 자리에 오래 남는 것은 `Anchored = true`. 몬스터 몸 장식은 루트에 붙이고(Weld) 루트만 움직인다.
5. 매 프레임(`RenderStepped/Heartbeat`)에서 `workspace:GetDescendants()`·폴더 전체 순회 금지. 0.25~0.5초 간격 루프 + 필요한 폴더만.
6. 층 하나 부품 수 목표 ~8천 이하(지금 고블린 숲 ≈ 7.7천, 나무 1,880그루). 넘으면 밀도를 줄이거나 멀리 있는 것을 합친다.
7. 다른 플레이어·서버 쪽 부품을 클라이언트가 직접 찾지 말 것(스트리밍으로 없을 수 있다). 꼭 필요하면 속성(Attribute)이나 리모트로 받는다.
8. 순간이동 뒤 바닥이 아직 안 불러와졌을 수 있다 — 멀리 보내는 곳은 `player:RequestStreamAroundAsync(pos)` 를 먼저 부른다.

**스튜디오에서 테스트할 때**
- 스튜디오 「플레이」는 서버와 클라이언트를 한 창에서 같이 돌려서 실제 게임보다 무겁다. 렉 판단은 실제 서버(퍼블리시 후 접속)·폰에서 한 번 더.
- 탐색기에서 큰 폴더(숲·몬스터 폴더 등)를 선택해 두면 파란 선택 윤곽을 수천 개 그리느라 크게 느려진다. 테스트 전 선택 해제(빈 곳 클릭).
- 출력 창에 「Assistant plugin version changed … restart Roblox Studio」가 보이면 스튜디오를 한 번 껐다 켠다.
