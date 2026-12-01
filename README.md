# 던전에서 살아남기 (dungeon-survival)

로블록스 3인칭 숄더뷰 던전 RPG. 한 판 30분 안에 1→10층을 내려가며 정수를 파밍한다.
기획서: 「던전에서 살아남기 기획서 v0.1」 (Claude 문서, 탭: 본문 / 직업·스킬 / 정수 목록 / 원작 설정 자료)

## 폴더 구조 (Rojo 호환)

| 레포 경로 | 스튜디오 위치 | 내용 |
|---|---|---|
| `src/shared/Config/Races.luau` | ReplicatedStorage.Shared.Config.Races | 6종족, 뽑기 확률, 고유 능력 |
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
| `tools/build_plaza.luau` | (한 번 실행) | 광장 임시 맵 생성기 |

## 스튜디오 테스트 메모

- 저장까지 테스트하려면 스튜디오 **Game Settings → Security → Enable Studio Access to API Services**를 켠다. 꺼져 있으면 임시 데이터로 돌고 화면에 「저장 안 됨」이 뜬다.
- PC 조작: 마우스가 화면 가운데에 고정됨. 왼쪽 Alt를 누르고 있으면 마우스가 풀린다.

## 진행 현황

- [x] 뼈대: 데이터 저장, 종족 랜덤 뽑기, 직업 선택, 숄더뷰, 광장 임시 맵
- [x] 종족 다시 뽑기: 처음 2회 무료 + 코드 + 종족 변경권(상품 id 입력 전까지 준비 중)
- [ ] 전투 프로토타입: 기본 공격·회피·스킬 바, 1층 몬스터
- [ ] 매칭·던전 서버 텔레포트
