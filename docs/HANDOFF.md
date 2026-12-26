# 새 대화 시작용 인수인계 — 『던전에서 살아남기』

> 갱신: **2026-12-25 새벽** · 플레이스 저장 버전은 `STATUS.md` 맨 위 · 마지막 커밋은 `git log -1`
> **읽는 순서:** 이 파일 → `docs/STATUS.md`(할 일·순서는 여기 하나) → 하는 일에 맞는 문서 하나(STATUS 맨 아래 「문서 지도」). 시스템마다 정한 내용은 `DECISIONS.md`, 남은 단계 만드는 법은 `PLAN.md`.
> 사용자에게는 「STATUS 보고 이어서」라고만 말해도 이어지게 해 둠.

---

## 1. 프로젝트 기본

| 항목 | 값 |
|---|---|
| 게임 | 로블록스 『던전에서 살아남기』 — 웹소설 『게임 속 바바리안으로 살아남기』 팬게임 |
| 저장소 | `nunr0078-ctrl/dungeon-survival` (작업 폴더 `/home/claude/dungeon-survival`, 없으면 add_repo → clone) |
| 로블록스 | 마을(시작 장소, 여기서 작업) placeId 118303083161025 최대 20명 · 던전 placeId 80800208180995 최대 40명(포탈로만 들어옴, 같은 내용) · universeId 10780262797 · 만든이 userId 2336826165 · Team Create(저장 = 로블록스에 새 버전) |
| 스튜디오 id | `c9d78ccd-e6b9-4f29-9855-c7f90b8a34d7` (스튜디오를 다시 열 때마다 바뀜) — 안 되면 `list_roblox_studios` 로 다시 확인(비어 있으면 잠시 뒤 다시) |
| 기획서 | Claude 아티팩트 「던전에서 살아남기 기획서」 — **12월 초 처음 설계라 지난 것**. 지금 기준은 `STATUS`·`DECISIONS` |
| 내 컴퓨터 자료 | `문서\DungeonAssets\` — `tools\sync\`(동기화 묶음) · `anim\`(동작 파일) · `vfx_illugen\out\`(올릴 그림) · `forge\`(웹에서 받은 것) · 컨셉 그림·3D·FBX 원본 |
| 폴더 구조 | `src/shared`→ReplicatedStorage.Shared · `src/server`→ServerScriptService.Server · `src/client`→StarterPlayer.StarterPlayerScripts.Client · `src/first`→ReplicatedFirst |
| 출시 목표 | 1~10층 전체 완성 후 **12월 말~1월 초**(12-19 사용자) · 친구 7~8명 테스트 가능 |

### 커밋 규칙
- 바꾼 건 문서에 적고 → 커밋 → `git -c push.negotiate=true push`. 커밋 메시지 끝에:
  ```
  Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_012bKTXiWzm9bGPSQL8zocNt
  ```
  (새 대화의 세션 주소가 따로 주어지면 그걸 쓴다)

---

## 2. 사용자 규칙 (그대로 지킬 것)

1. **제 1원칙:** 모르거나 애매한 건 원작 「게임 속 바바리안으로 살아남기」 설정을 인터넷에서 직접 찾아보고 따른다.
2. **제 2원칙:** 계속 찾아도 안 나오면 원작 설정에 최대한 맞춰 스스로 창작한다.
3. 개발 중 헷갈리거나 애매하거나 확실하지 않은 건 **무조건 사용자에게 물어보고 확인받은 뒤** 진행.
4. **트리포 AI로 만들기 전에는 반드시 먼저 물어본다.** 말없이 진행 금지. (트리포는 Claude 가 돌리되 매번 컨셉 그림 → 사용자 OK → 그다음 3D) · **트리포로 3D 만들 에셋은 컨셉 그림도 트리포 스튜디오 이미지 생성으로**(12-19 「시안을 왜 힉스필드로 뽑냐」 — 힉스필드 금지, 무기·방어구 스타일 기준 그림을 참고로 붙임 · 무료 한도 안)
5. 답은 **항상 한국어**(갑자기 영어 금지).
6. 저장·다운로드는 Claude가 알아서(사용자가 일일이 누르게 하지 않기). 스튜디오 저장(`save_place`)도 작업 끝나면 바로.
7. **새 대화로 옮기라고 권하지 않는다** — 어디서 이어 갈지는 사용자가 정함.
8. 스튜디오가 플레이 중이면 묻지 말고 Claude가 멈추고 계속 진행.
9. 돈 드는 건 먼저 묻는다: ForgeGUI(그림 한 장 ≈ 630 크레딧, 한 장씩만) · 유료 도구 · 트리포. 무료 도구는 받아도 됨(12-13 「공짜인 거만 다 받아」). 비밀번호·로그인·관리자 승인(UAC)은 사용자가 직접.
10. `/bagtrim`(착용 안 한 장비 삭제)은 쓰지 않는다. 로블록스 Plugins 폴더에 다른 경로로 쓰지 않는다.
11. 이펙트는 **일관성이 제일 중요**(「느낌이 틀어지는 순간 싸 보임」) → `VFX_GUIDE` 대로만. 확정한 평타·이펙트는 다른 걸 고치다 바꾸지 않는다(바꿀 거면 먼저 묻기) · 「해상도만」 = 모양 그대로.
12. **그림은 먼저 시안을 보여 주고** 만든다(「막 만들지 말고」) · **UI 는 시안 여러 개 → 컨펌** · 시연 영상은 **흰 방** · 소품·표시는 코드 기본 도형·그림 한 장으로 대충 말고 블렌더 메시·여러 겹.
13. 산 팩: **LX** 코드는 레포에 안 넣음(재배포 금지 — 플레이스 템플릿 그림만 바꿈) · **Sine VFX 플러그인 코드는 열지도 분석하지도 않음**(AI 금지) — 라이브러리 그림 id 만.
14. 디스코드 메시지는 허락 없이 안 보냄 · **퍼블리시는 고칠 때마다 던전·마을 두 곳 모두**(12-23 사용자 「한군데 수정하면 남은 한곳도」) — 게임을 공개로 바꾸는 것은 사용자가 · 사용자는 결제 카드 없음.

그 밖에 다시 안 물을 규칙은 `STATUS.md` 3장, 안 하기로 한 것은 5장, 사용자가 정할 것은 2장.

---

## 3. 작업 방법

### 코드를 스튜디오에 넣는 법 (12-11~ — 여러 파일을 한 번에)
1. 로컬 파일 수정 → 문법·범위 확인 `python3 tools/scope_check.py <파일>`
2. `bash tools/sync.sh <바뀐 파일들> > /tmp/sync.log 2>&1; tail /tmp/sync.log` → `/mnt/user-data/outputs/vfx_stage/ds_sync.rbxm` + 파일마다 「이름 길이 해시」
3. (2가 끝난 **뒤** 따로) `device_commit_files` 로 `C:\Users\a0106\Documents\DungeonAssets\tools\sync\ds_sync.rbxm` 에 덮어쓰기(`force: true`)
4. 스튜디오가 플레이 중이면 멈춤
5. `open_cloud_invoke` PATCH `/assets/v1/assets/124865389449097` — body `{"request":"{\"assetId\":\"124865389449097\"}"}`, files `[{name:"fileContent", path:<3의 경로>, contentType:"model/x-rbxm"}]` → **40초** 기다림(짧으면 옛 파일이 들어옴 — 12-24 에 21초·27초로 한 번씩 실패, 해시가 다르면 `insert_asset` 부터 다시) · 그 전에 편집 모드에서 `ServerStorage.ds_sync` 가 남아 있으면 지움
6. (플레이 중이면 실패 — 먼저 멈춤) `insert_asset` assetId "124865389449097", assetName "ds_sync", assetType "Model", parentPath "game.ServerStorage"
7. 편집 모드에서:
   ```lua
   local old=game.ServerStorage:FindFirstChild("DS_Sync_import") if old then old:Destroy() end
   local f=workspace:FindFirstChild("ds_sync") or game.ServerStorage:FindFirstChild("ds_sync")
   f.Parent=game.ServerStorage f.Name="DS_Sync_import"
   return require(game.ServerStorage.DS_ApplySync)()
   ```
   → 찍힌 해시가 sync.log 와 같아야 함
8. 플레이로 시험 → `save_place` → 두 곳에 퍼블리시 → 문서 → 커밋·푸시
9. 퍼블리시(스튜디오 화면 조작, 던전 먼저): 전체 화면 제어를 사용자가 승인 → 파일 → 다음으로 게시 → 「던전에서 살아남기」(목록에 함께 뜨는 「성벽 위의 폭군」·「일단」은 다른 게임이니 고르지 말 것) → **「던전」이 골라졌는지 화면으로 확인**하고 덮어쓰기(40초쯤) → 완료 → 파일 → 게시(마을, 30초쯤) → 화면 제어 돌려주기(스튜디오가 둘째 모니터에 있으면 먼저 그쪽 화면으로 바꿔 봄 · 파일 메뉴는 뒤에서 누르는 방식으로는 안 열려 전체 화면 제어가 꼭 필요). 끝나면 `/assets/v1/assets/<placeId>/versions` 로 둘 다 `published` 인지 확인. 스튜디오는 계속 마을 장소를 연 채로 있음
- 한두 줄 고칠 땐 `multi_edit` 도 됨. 새 스크립트는 반드시 위 방식.

### 동작(애니메이션) 올리는 법
1. `python3 tools/anim/<직업>.py` → `.rbxmx` (미리보기: `… preview` · 네모 몸으로 뒤·옆·앞 보기: `tools/anim/blockview.py` 의 `sheet` — **뒤에서 본 모습부터**)
2. `/mnt/user-data/outputs/anim_stage/` 에 복사 → `device_commit_files` 로 `DungeonAssets\anim\`
3. `open_cloud_invoke` POST `/assets/v1/assets` — body `{"request":"{\"assetType\":\"Animation\",\"displayName\":…,\"creationContext\":{\"creator\":{\"userId\":\"2336826165\"}}}"}` + 파일 → operation 에서 assetId
4. `src/shared/Config/Anims.luau` 에 id 교체(옛 id 는 주석으로)

### 그림 올리는 법
1. PNG 를 `DungeonAssets\vfx_illugen\out\` 에 커밋
2. 블렌더가 그 폴더를 `localhost:8768` 로 열어 둠(블렌더를 다시 켰으면 `execute_blender_code` 로 `ThreadingHTTPServer` 를 `bpy.app.driver_namespace['ds_httpd']` 에 다시 띄움)
3. `upload_image` imagePaths `http://localhost:8768/이름.png` → `VfxAssets.tex` 에 id
- 아이콘(12-18 밤): 이름이 겹치지 않게 `icon_skill_<id>.png` · `icon_gear_<종류>_<단계>.png` 로 같은 폴더에 → `upload_image` 45장씩 → `Config/IconAssets` (처음 화면에 뜰 때 잠깐 비어 보이는 건 받아 오는 시간)
- 이 작업 공간 셸은 인터넷이 막혀 있음 → 웹 파일은 블렌더 `urllib` 로 `DungeonAssets\forge` 에 받고 `device_stage_files` 로 가져옴

### 모형 올리는 법 (소품 FBX → 키트, 12-25 2층에서 정리)
1. 만들기(이 작업 공간의 `bpy` 로 바로 돌아감): 직접 만든 것 `python3 tools/floor2_props.py <출력> [모아보기.png] [이름,…]` · 트리포 `tools/floor2_tripo.py`(그림 붙은 FBX, 한 파일 20MB 까지라 둘로) · 1층은 `cave_props.py`·`cave_tripo.py`. 부품 이름 = `모형__재질`
2. `device_commit_files` 로 `DungeonAssets\floor2\` → `open_cloud_invoke` POST `/assets/v1/assets`(assetType Model, contentType `model/fbx`) → operation 에서 assetId → `insert_asset`(ServerStorage)
3. 편집 모드에서 `tools/floor2_kit.luau` → `ServerStorage.DungeonKit.Props.<이름>` 에 부품마다 `Off`(기준점 = 바닥 가운데)를 적어 넣음. 로블록스가 크기를 제멋대로(긴 변 2048) 바꾸므로 아는 부품 하나로 배율을 되짚음. 한두 개만 고칠 땐 작은 FBX 를 새로 올려 덮어씀(`FIXES`)
4. 재질·색은 놓을 때(`Floor2Props.TINT`·`FIX`) — 모형은 그대로 두고 구역마다 물들임. `CollisionFidelity` 는 Size 를 정한 **뒤에**. 안 부딪히는 것은 Box
- **지금 올라간 것**: 소품 75568696210538 · 나무 120463181628800 · 트리포 106622163697241 · 95178449847800 · 고친 것 134667222007727 · 111348817099551 · 127723992462205 · 128074422782846 · 먼 나무 102707026132974(→ `ReplicatedStorage.DungeonLod`)
- 하늘: `tools/sky_floor2.py <N|E|S|W|WS>` 여섯 장 → 그림 올리는 법대로(한 번에 6장까지 — 35장을 한꺼번에 올리면 시간 초과) → `Config/Floor2.SKY`. 지평선 색 = 그 구역 `FogColor`(안개는 하늘을 안 물들여서). 직접 올린 하늘은 ClockTime 0 이면 까매짐 → 14 로 두고 밝기를 낮춤
- `MeshPart:ApplyMesh` 는 처음 쓰는 모형마다 화면이 0.4초씩 멎음 → 모형을 바꿔 보일 땐 미리 복제해 둔 부품을 켜고 끄기(`FarCull`)
- **3층부터는 표면 그림을 구워서 올림**(12-25, 사용자 「트리포와 같은 품질이거나 더 좋게」): `tools/floor3_props.py`(모양) → `tools/floor3_paint.py <출력> all` → `… merge`(그림 붙은 FBX, 한 파일 18MB 이하) → 올리기 → `tools/floor3_kit.luau`. 먼 모형 `tools/floor3_lod.py`(자잘한 것은 `small`). 시안과 맞대 보기 `tools/floor3_compare.py`. 뒤집힌 면 찾기 `tools/paint/holes.py`(게임은 면의 뒤를 안 그려서 그 자리가 뚫려 보임)
  - 올라간 것: 소품 127526824458411 · 113583471318564 · 100869867713748 · 트리포 129253807200373 · 먼 모형 80887778083653 · 129443843321656 · 첨탑 74392693102270(먼 것 97747557839454) · 하늘 둘레 91327212758072 · 고친 것 117953898011542(먼 오두막 96620433558913) · 눈송이 판 107136282694211(`ReplicatedStorage.DungeonFx.F3Flake`)
  - `CollisionFidelity` 는 **게임 안에 넣은 뒤에** 정해야 남음 — 밖에서 정하면 말없이 Default 로 돌아감
- **움직이는 모형(뼈대)**(12-25 영혼수): `tools/companions_rig.py`(트리포 GLB → 면 줄이기·그림 굽기·뼈대·무게 → FBX) → 올려 넣으면 `RootPart` 아래 `Bone` 이 살아 있음(뼈대 파일은 100배 크기로 들어와 `Model:ScaleTo(0.01)`) → `tools/companions_kit.luau` → `ReplicatedStorage.CompanionModels`. 동작은 클라이언트가 `Bone.Transform` 을 매 프레임 넣음(동작 파일 없이). 뼈에 직접 붙인 입자는 안 따라오므로 `Root` 에 붙인 Attachment 를 옮겨 씀. 몬스터 3D 때도 이 방법. 서버 없이 보기 `tools/film/companion_show.luau` · 종족 바꿔 보기 `/setrace Beastkin` → `/raceenh 4 wolf|bear|hawk`, `/setrace Fairy` → `/raceenh 6 fire`(먼저 `/snap`, 끝나면 `/restore`)
  - 띠(`Trail`, Stretch)는 그림의 **오른쪽이 새것**
- **4층 모형**(12-25 밤): 모양 `tools/floor4_props.py` → 굽기 `tools/floor4_paint.py <출력> <이름,…>` → `… merge <이름,…> <파일 이름>` → 먼 모형 `tools/floor4_lod.py` → 올리기 → `tools/floor4_kit.luau`(있는 것만 넣으므로 몇 개만 고쳐도 됨. 올라간 번호는 파일 머리말) · 벽과 바닥 그림 `tools/floor4_tiles.py` → `tools/floor4_mats.luau`(MaterialVariant) · 트리포 여섯 `tools/floor4_tripo.py`·`floor4_statues.py` · 화면 그림(열기 · 서리 · 안개 · 폭포 · 빛줄기) `tools/floor4_fx.py` · 불꽃 `tools/floor4_flame.py` · 하늘 `tools/sky_floor4.py`(구름바다 `sky_clouds.c`)
  - 벽은 `GridMaze:build` → `join`(곧은 벽을 한 부품으로: 무늬가 안 끊기고 부품이 줄어듦. 끝은 맞은 벽 속 0.02 에 숨김). 꺾이는 자리는 모서리 돌기둥 `MazePost` 가 덮음
  - 처음 들어갈 때 회색으로 보이지 않게 그림을 미리 받음: `Floor4Generator.PRELOAD` 에 모형 이름을 적음(히든 필드 · 솟는 얼음까지). 새 모형을 만들면 여기에도
  - 출력 창의 `No asset content representation found …` 는 갓 올린 그림의 줄인 판이 아직 없다는 로블록스 쪽 알림(그림은 원본으로 잘 나옴). `could not fetch` 가 한두 개 떠도 그 물건이 실제로 나올 때 다시 받아서 보임(12-25 밤 분수 물줄기 · 전지가위로 확인)
- **5층 모형**(12-26): 모양 `tools/floor5_props.py` → 굽기 `bash tools/bench/w1.sh 이름,…`(두 개씩, 하나 25~45초) — 처음엔 `tools/bench/README.md` 의 준비부터 → 묶기 `floor5_paint.py <폴더> merge <이름,…> <파일 이름>` → 먼 모형은 `F5_LOW=.2` 로 **따로 구워** `floor5_low.py` → 올리기 → `tools/floor5_kit.luau`(묶음에 있는 것만 갈아 끼움, 올라간 번호는 파일 머리말) · 빛나는 그림 `floor5_glow.py`(`GLOWMAP`) · 바닥 `floor5_tiles.py` → `floor5_mats.luau` · 이끼 `floor5_moss.py` · 색 고르기 `floor5_touch.py` · 하늘 `sky_floor5.py`
  - 키트를 스튜디오에 넣는 법: `python3 tools/mkrbxm.py <출력> tools/dev_view.luau tools/floor5_kit.luau` → `DungeonAssets\tools\sync\ds_kit.rbxm` → 에셋 106418726895448 에 PATCH → 27초쯤 뒤 `insert_asset`(이름 `ds_kit`) + 묶음 모형들 → `require(SS:FindFirstChild("floor5_kit", true):Clone())` → `ds_kit` 지우기
  - 그림만 여러 장 올릴 때: `tools/pics_fbx.py`(네모 판마다 그림 한 장 → FBX 하나 → 꽂아서 `TextureID` 읽기)
  - 색만 누를 때: 키트의 `TINT`(`SurfaceAppearance.Color` 곱하기). `Part.Color` 는 그림 붙은 모형에 안 먹음
  - 갓 구운 망령 바위의 푸른 기 덜기 `tools/bench/calm.sh <폴더> 이름,…` — **두 번 돌리면 잿빛이 됨**, 갓 구운 것에만
  - 벽 판 옆이 뚫려 보이면 `tools/bench/holescan.py`(열린 가장자리). 5층 `contour5` 가 첫 칸 면을 빼먹던 버그는 고침 — 2~4층 먼 모형과 벽 옆구리도 같은 흠이 없는지 끌어올릴 때 볼 것
  - 지형을 뒤로 파내야 눈구멍 · 입처럼 뚫린 데가 까맣게 보임(`Scene.pit` 의 `FillBlock … Air`)
  - 부품 이름은 `모형.재질`(예: `WailCliff.Body`), 부모는 `Workspace.Floor5.Decor/Walls/Valley`
- **땅 재질 덮어쓰기는 내 화면에서만**(5층): `MaterialService:SetBaseMaterialOverride(재질, 이름)` 을 그 층에 있는 동안만 켬(`client/Floor5Fx`). 같은 재질을 다른 층이 써도 안 섞임. 앞 층 땅을 바꿀 때도 같은 방법
- **화면에 기본 재질이 얼마나 남았나**: `tools/surface_scan.luau`(플레이 중 Client). 층을 끝내기 전 100% 인지 볼 것
- **층을 끝내기 전 두 가지 검사**(12-25 밤): 크기와 밝기(`ART_STYLE` 「크기와 밝기 재는 법」, `tools/tone_check.py`) · 벽을 뚫은 것(`tools/pierce_check.luau`, 플레이 중 Client)
- **판마다 달라지는 층은 한 판만 보고 끝내지 말 것**: `python3 tools/sim/floor3_sim.py` 가 스튜디오 없이 수십 판을 돌려 소품 수 · 길 막힘 · 뜬 것을 찾음. 4층부터도 같은 방법으로

### 플레이 시험 순서 (이펙트·동작 확인)
1. `start_stop_play` true
2. 클라이언트: 70초 동안 0.2초마다 `PlayerGui.TitleScreen:SetAttribute("DevSkip", true)` → 제목 화면 없음 + `LoadingScreen` 꺼짐 + 캐릭터 있음이 10번 연속일 때까지 기다림
3. `DevRemote`(`ReplicatedStorage:FindFirstChild("DevRemote", true)`) `"/spawn Dummy"` → 「허수아비」
4. 서버: 플레이어를 `CFrame.lookAt((-1.5,3.5,66),(-1.5,3.5,40))`, 허수아비를 `(-2,y,49)` 에 두고 고정
5. (12-14~ 카메라는 ShoulderCamera 가 직접 움직임) 카메라 방향·모드는 LocalPlayer 속성 `DevCam = "yaw,pitch,free(1/0),zoom"` 로 · 다른 자리에서 찍으려면 BindToRenderStep(Camera+2 이상)으로 CFrame 을 덮어씀
6. `video_capture` datamodel_type "Client" is_start true → `Remotes.CombatAction:FireServer("basic", nil, look, pos)` 몇 번 → is_start false
7. 옆 모습은 Scriptable 카메라를 RenderStepped 로
8. 영상은 `AppData\Local\Roblox\tmp-capture-storage\mcp\<id>\*.mp4` → 블렌더 파이썬으로 `DungeonAssets\vids\` 에 복사 → `device_stage_files` → `bash tools/vidsheet.sh <mp4> <out.jpg> <시작초> <fps> <장수>` 로 장면 모음
- **던전 둘러보기 도우미**(12-25): 플레이를 시작한 뒤 `tools/dev_view.luau` 내용을 Client 에서 한 번 실행 → `_G.at`(그 자리에서 보기) · `_G.see`(안 막힌 쪽을 골라 보기) · `_G.use("들어가기")` · `_G.walk` · `_G.perf`(그리는 양). 먼저 서버에서 5초 기다렸다 `/god` — 안 하면 몬스터에 맞아 결산 창과 흐림이 화면을 가림. 구역 이동 `/f2 N|E|S|W`, 다른 층 `/f3 ORC` 처럼. 4층은 `/f4 <단계 1~10> [DOOR|COURAGE|HEAT|COLD|GRIEF|RARE5|WISDOM|FATE|SPECIAL|LOCKED|LARKAZ|ARENA|GARDEN]`(지혜 · 밀실은 문만 열리니 `/slay` 몇 번 뒤 문 앞에서 E, 시련 시간은 서버 `workspace` 속성 `DevTrial = 900`). 조명 값을 바꿔 보며 잴 땐 화면에서 먼저 시험하고, **화면 쪽 속성은 화면에서 지울 것**(서버에서 지우면 안 지워져 다음 방까지 따라감). 3층은 `_G.spot(x, z, 보는 x, 보는 z, 뒤, 위, 시야각, 기다림)`(층 가운데 기준) · 하늘 보기 `_G.up(올려다보는 각, 방향 180 = 서쪽)`
- **폰 화면으로 보기**(12-25): 편집 모드에서 `ReplicatedStorage` 속성 `DevPhone = true` → 플레이(폰용 개수 · 폰용 그리는 거리로 돎, `Shared/Device`). **저장하기 전에 속성을 꼭 지울 것**
- **대장간 강화 연출 보기**(12-24): `/gearset 4` → `/enh 11 success`(또는 `fail`·`break`, 끝나면 `/enh off`) → 서버에서 캐릭터를 `workspace:GetAttribute("TownNpc_Smith")` 앞 6칸으로 → E → 「장비를 강화한다」. 보호권은 창에서 켜고 `break`
- **정수 강화 연출 보기**(12-24): `/setess SirenQueen,VolHerchan,Milayel` → `/essenh 6` → `/essinv SirenQueen 5` → `/essres success`(또는 `fail`·`break`, 끝나면 `off`) → `TownNpc_Priest` 앞 6칸 → E → 「정수를 강화한다」. `/snap` 은 서버 메모리에만 남으니 **플레이를 멈추기 전에 꼭 `/restore`**(잊었으면 `PlayerData_v1_studio` 의 이전 판에서 되살림)
- 갑옷 입히기는 `/gearset 단계`(전사 = 중갑, 나머지 = 경갑) 뒤 `/hands …`
- 개발 명령(`src/server/DevCommands.luau` 맨 위 목록): `/setjob Warrior|Rogue|Archer|Mage`(스킬 초기화) · `/loadout`(Lv34 + 스킬 전부 3랭크) · `/gearset 1~6 [dagger 등]`(장비 주고 바로 착용) · `/god` · `/spawn 이름` · `/vfx 이름|all|list` · `/vfxslow n` · `/killnear n` · `/gold n` · `/look all|clear|<id>`(치장) 등
- 개발 명령은 서버에서 `game.ServerStorage.DevCommand:Fire(플레이어, "/god")` 처럼도 됨
- **시험 기록은 실서버와 따로다**(12-23 밤, `server/StoreName`): 스튜디오에서는 저장소 이름 뒤에 `_studio` 가 붙음(기록·거래소·파티·명예의 전당·매칭 모두). 스튜디오 기록이 비어 있으면 실서버 기록을 한 번 읽어 와 채움(읽기만). 그래서 `/wipe` 로 새 유저 흐름을 시험해도 사용자의 진짜 기록은 안전 — `/snap`·`/restore` 는 이제 안 써도 됨. 손 조합 시험: `/hands 오른손 왼손`(예: `/hands sword sword` · `/hands mace shield` · `/hands shield shield`).
- 동작 구조(12-16~): 이동(대기·걷기·달리기·전력 질주·점프·낙하) = **로블록스 엘더 팩 + 기본 8방향**, 모든 직업 같음(`Anims.common`, Movement/Idle) · 회피 = `Anims.common` roll_f/b/l/r·backstep(카메라 기준 방향, `Locomotion.roll`) · 손에 든 무기 종류 → `Anims.hold`(팔만, Action, 움직이면 세기 0.55) · 평타·스킬·감정표현 = Action2(AnimPlay). 새 동작은 `tools/anim/*.py` 로 짜고 **흰 방 6방향 영상 → 게임 화면 영상** 둘 다 본 뒤 보고
- **스킬·모션 시연 = 무조건 흰 방**(12-16 사용자 「광장에서 하지 말고 흰색 방으로 이동해서」): 지금은 플레이스 안에 들어 있음 — 플레이 중 Server 에서 `_G.ROOM = require(game.ServerStorage.DevCmpServer); _G.ROOM.enter("Mage", "/hands staff -")`(무기를 쥘 때까지 기다리고 허수아비를 세움) → Client 에서 `require(game.ReplicatedStorage.DevCmpClient).setup()` (원본 `tools/animlab/cmp_server.lua`·`cmp_client.lua`) → `_G.All()` 그 직업 평타 5번 + 스킬 9개 전부(프레임도 잼) · `_G.Run(제목, 표)` · `_G.Stand(14)` · `_G.Cast(슬롯, 초)` · `_G.CamMode`. 스튜디오 녹화는 AlwaysOnTop 빌보드를 안 찍음
- 평타 동작(12-16~): **직업 + 무기 종류**로 고름(`Anims.basicFor`) · 방패를 들면 윗몸은 `upS`(방패 든 판, `python3 tools/anim/build_shield.py save` 로 다시 만듦) · 궁수는 `archer_v5.py`(옆으로 서기) · 창은 `warrior_spear2.py` · 동작 올린 id 는 `assets/anim/v2_ids.txt`
- 양손 자유 장착(12-16, v518): 손 칸 둘(오른손 `equipped.weapon` · 왼손 `equipped.shield`)에 무기·방패 아무거나 → 드는 방식 `Grip`(2h·1h·ws·dual·s1·s2)이 자동으로 정해짐(`Equipment.hands`, `StatCalc.hands`) · 동작은 `Anims.setFor(직업, 무기, 드는 방식, 왼손 무기)` 한 곳에서 고름(서버·클라 공통) · 왼손 타는 `tools/anim/mirror.py` 로 뒤집어 만듦 · 방패 평타는 `tools/anim/shield_attack.py` · 수치 `Equipment.GRIP` · **실행 창(execute_luau)에서 require 한 서버 모듈은 게임 것과 다른 복사본**이라 PlayerData·EquipmentService 를 직접 부르면 아무 일도 안 일어난다 → 시험은 `ServerStorage.DevCommand:Fire(p, "/명령")` 으로

### 영상 찍기 (12-25, 사용자 개발일지·홍보 영상용)
사용자 취향: 「너무 줌인해서 찍는다」「부분부분 말고 활용도 좋게 **전체적으로**」 → 카메라는 17~19칸 뒤 · 7칸 위, 한 번에 길게 이어서. 마을은 「천천히 걸으면서」(9.5). 화면 글자·이름은 안 나오게, 배경 음악은 끄고 효과음만.
1. **화면 크기**: Edit 에서 `StudioDeviceSimulatorService:SetDeviceAsync("hd_1080")` → `SetResolutionAsync(1920,1920)` → `SetScalingModeAsync(Enum.DeviceSimulatorScalingMode.ActualResolution)`(플레이 중에도 됨). 녹화가 1920×1920 정사각으로 나와 세로(1080×1920)·가로(1920×1080)를 둘 다 잘라 쓴다. **끝나면 `SetDeviceAsync("default")`** — 안 하면 사용자의 스튜디오 화면이 그대로 남음
2. 플레이 → 시작 화면이 완전히 걷힐 때까지(약 30~40초) → Server 에서 `tools/dev_film_server.luau`, `_G.dc("/snap")` → Client 에서 `tools/dev_view.luau`, `tools/dev_film.luau`
3. `_G.clean()` → `_G.ready(…)` → `video_capture` 켜기 → `_G.play()` → 끄기. 한 번에 30초까지. `execute_luau` 에는 `timeout` 40 을 꼭(안 돌아오는 호출에 12분 묶인 적 있음)
4. 스킬: Server `_G.job` · `_G.place`(허수아비 셋) → Client `_G.setDP()` · `_G.scam{…}` · `_G.show(…)`. 어두운 2층(기마상 앞 2936,2856 → 2976,2808)이 빛이 가장 잘 산다. 흰 방은 `DevCmpClient.setup()` 다음에 `_G.studio()`
5. 어두운 층(3·7·9·10층)은 `_G.lift(0.3~0.8, 0.5, 1.4)` 로 촬영할 때만 밝게. 4층 히든 방에서는 `/runtime 1` 로 나온 뒤에 다른 층으로
6. 다 찍으면 `/restore` → 플레이 멈춤 → 화면 크기 되돌림
7. 자르기(컨테이너): 녹화 파일을 `DungeonAssets\vids` 로 옮겨 가져온 뒤 `tools/film/multi.sh`(훑어보기) → `smooth.py`(끊김·보이는 구간) → `join.py 목록.json`(조각을 이어 세로·가로로, 한 편 23MB 안쪽) · 스킬은 `skills.py` 가 조용한 데를 빼 줌
- 12-25 촬영분: 사용자 컴퓨터 `Downloads\홍보영상_게임장면\세로 · 가로 · 원본_정사각`. 새벽: 1·2층 11 · 3~10층 8 · 마을 3 · 균열 3 · 직업 스킬 8(3~10층은 **고치기 전 모습**이라 다시 못 찍음) / 낮: 「새로 찍을 장면」 2~9화 79개
- **창·기능 장면 찍기(12-25 낮)** — 사용자: 「내 캐릭터는 원래 아바타 옷 입고」 「이름 나와도 되는데 느낌 있게, 모르겠으면 평범하게」. 창은 가운데에 크게 띄우고 마우스로 천천히. 다른 사람 캐릭터는 안 나오게
  1. 화면은 2160×2160(위 1번에서 숫자만 바꿈). 도우미는 `tools/film/pack.py` 로 묶어 동기화 에셋에 올리고, 플레이 중에 `game:GetObjects("https://assetdelivery.roblox.com/v1/asset/?id=124865389449097&version=N")[1]` 의 모듈을 `require()()` — Server: `stage` · `dev_film_server`, Client: `dev_view` · `dev_film` · `shoot` · `scene`. 쓰는 법은 파일마다 머리말
  2. 순서: `_G.dc("/snap")` → 옷 `_G.bare()` + `Remotes.LookAction:FireServer("hide", true)` → 마을은 `_G.look(true)` · `_G.soft(0.45, 0.5)`(얼굴·흰 옷이 등불에 하얗게 타는 것 누름) → `_G.quiet{ 보일 창 }` → 녹화 켜기 → 장면 함수를 `task.spawn` → 마우스·키는 `user_mouse_input`·`user_keyboard_input`(좌표 = `_G.buttons(창)`) → 끄기
  3. 창 내용이 비면 내 사본이 서버 자료를 못 받은 것 → 그 모듈의 `.start()`, 또는 `_G.fake`(stage) · `_G.patch`(고친 사본)
  4. 자르기 `tools/film/cut.py 목록.json`(창은 `win`·`winh`, 가로 자를 높이는 `yw` — 대화는 1480 이어야 상대 얼굴이 안 잘림). 뒤에서 여러 목록을 이을 땐 `;` 로 한 줄에(`pgrep -f` 로 기다리면 자기 자신을 보고 끝없이 돎)
  5. 다 자르면 **`tools/film/look.py done`** 으로 까만 장면이 섞였는지 꼭 확인 → 폴더로 보내기는 짧은 영문 이름으로 올린 뒤 블렌더 파이썬으로 한글 이름에 옮김. 녹화 원본은 60개쯤 넘으면 스튜디오가 오래된 것부터 지우므로 **그날 바로** `원본_정사각` 으로 복사

### 꼭 알아둘 것
- **코드 점검(12-23)**: 공식 Luau 검사기를 깃허브에서 받아 돌림 — `luau-lang/luau` 의 `luau-ubuntu.zip`(문법 `luau-compile --null`), `JohnnyMorganz/luau-lsp` 의 `luau-lsp-linux-x86_64.zip` + `scripts/globalTypes.d.luau`(`luau-lsp analyze` 로 안 쓰는 변수·함수·타입 오류). 이펙트 코드를 정리할 땐 `luau-compile --text -O1 -g0` 결과를 전후로 비교하면 모양이 안 바뀐 걸 확인할 수 있음
- **지운 것을 다시 봐야 할 때**: 레포는 `git show 1c95bcd:<경로>`(12-23 정리 직전), 플레이스는 버전 741
- **새 유저 처음부터 시험**(12-23 밤): `/wipe` → 종족 창 → 길드 → … · 중간부터는 `/quest n`(9 = 끝) · `/mainq n on` · `/manastone 개수 등급` · `/attend n` · `/request`. NPC 앞으로 옮기기 = 서버에서 `ProximityPrompt` 속성 `TownNpc` 로 찾아 4칸 앞에 세우고 E → 대화는 1·2·3 키
- **흰 방에서 조준이 엉뚱하면**: 촬영용 카메라(`GameSideCam`)는 조준 광선까지 바꾸고, 사용자가 실제 마우스를 움직여도 조준이 바뀐다 → 이펙트 방향을 볼 땐 `RunService:UnbindFromRenderStep("GameSideCam")` 뒤 진짜 플레이 카메라로 찍는다
- **던전 매칭(12-23 밤)**: 포탈 상호작용은 없앰. `Plaza.MatchPad` 발판(속성 Radius 9.4) → `client/MatchClient` 창 → `server/MatchService`(모으기, MemoryStore `DungeonGather_v1`) → `ServerService.reserve/sendGroup`(새 던전 예약 → 한꺼번에 이동) → 던전에서 `GateNeed/GateReady/GateOpen` 으로 최대 15초 기다렸다 같이 시작. 스튜디오에서는 이동 없이 1층으로
- 몬스터 레벨·레벨 차이 표는 `Config/MonsterLevels` 한 곳. 새 몬스터는 도감(`Codex`) 장에 넣으면 레벨이 저절로 붙는다.
- 플레이 중에는 편집 모델이 없음 → 고치려면 플레이를 멈춤(사용자 규칙 8).
- `execute_luau` 는 게임과 require 캐시가 따로(서버에서 `require` 하면 다른 사본 — `PlayerData.get` 이 nil) → 리모트·개발 명령·속성으로 확인.
- 플레이를 시작했는데 바로 「불러옴」이면 이미 돌고 있던 판일 수 있음(옛 코드) → 멈췄다 다시 시작(12-23)
- `screen_capture` 는 `capture_id` 가 필요하고 가끔 옛 화면이 옴(다시 찍기). 화면이 하얗게 나오면 PC 잠금·창 숨김 → 잠시 기다림.
- 몬스터 시험은 허수아비로(트롤 등은 AI가 때려서 방해).
- 시작 화면 START 가상 클릭이 안 먹으면 `GuiService.SelectedObject = START 버튼` 후 `Return`. 끝나면 nil.
- user_mouse_input 좌표 = GUI 좌표(스크린샷보다 y 약 −58). 가상 마우스로는 hover·끌기 시험 불가 → 사용자에게 부탁.
- 렌더 프레임은 스튜디오 창이 앞에 없으면 15로 묶임(게임 계산은 60).
- 캐릭터를 코드로 걷게 할 때 `Humanoid:Move` 는 조작 코드가 매 프레임 덮어써서 안 움직임 → `Humanoid:MoveTo` 를 0.1초마다 다시 부르기(12-26 미끄럼틀 시험)
- 시험 카메라를 벽 · 나무 속에 두면 검은 조각이 보임(모형 뒷면) — 흠이 아님. 층 입구에서는 뒤로 14 가면 벽 속이라 가운데로 나와 찍기
- **빔 `TextureSpeed` 의 기본값은 1** — 멈춘 그림이면 0 을 꼭 적기. 말풍선(`ProximityPrompt`)을 키 큰 투명 부품 가운데 두면 10 넘게 떨어져 안 뜸 → 사람 키 높이에
- **빔(Beam)으로 하늘을 그릴 때**(12-25 잼, 오로라): ① 하늘 그림만 빼고 모두 안개를 탄다 — 더하기 빔·입자는 안개 끝에서 사라짐 → 카메라를 따라다니게 두고 거리를 안개 안쪽으로 당김 ② 화면에 더해지는 빛 = `Brightness × (그림 불투명도 × (1 − Transparency) × 색)²`, 거리로는 `(1 − 거리/안개 끝)` 쯤 줄어듦 → **옅은 곳이 생각보다 훨씬 어둡게** 나오니 부드럽게 보이려면 그림 불투명도를 제곱근으로 담고, 두 장을 겹쳐 넘길 땐 `1 − √비율` ③ `FaceCamera = false` 면 붙임점 Y 축이 띠의 폭 방향, `Stretch` 에서 `TextureLength` 는 그림이 되풀이되는 수 ④ 투명 그림을 입힌 MeshPart 는 `Transparency` 가 0.02 이상이어야 그림의 투명이 살아남
- 메뉴 버튼 가상 클릭: 버튼의 `AbsolutePosition + AbsoluteSize/2` 를 그대로 x·y 로(그 좌표 = 스크린샷 y −58). instance_path 는 이름 없는 Frame 이 겹쳐 잘 안 찾음
- 창을 코드로 열기(12-18 밤): Client 에서 `require(PlayerScripts.Client.SkillWindow).open(require(PlayerScripts.Client.ShoulderCamera), function() end)` — BagWindow·EquipWindow 도 같은 꼴. 메뉴 버튼을 가상 클릭하면 열린 창이 닫히며 꼬이기 쉬움
- 시험 프로필 가방이 무게 100/100 이라 새 장비가 안 들어감(`/bagtrim` 금지) → 칸 모양 시험은 `ItemCell.cell(부모, {k="gear", it={...}}, 순서)` 로 가짜 칸을 그려서

---

## 4. 지금 상태와 다음 할 것
**`docs/STATUS.md` 1장 하나만 본다**(12-23 정리 — 순서 표를 여기 따로 두지 않는다). 확인 기다리는 것·원인 모르는 버그는 STATUS 2장.

## 5. 자주 다시 찾는 것
- **새 연출(정수 강화·정수 스킬 절정·보스)**: `VFX_GUIDE` 2-2장 순서대로 — 사용자가 가장 마음에 들어 한 방식(12-24). 본보기 코드 `client/ForgeStage`·`ForgeFx`
- **UI 새로 만들 때**: HTML 시안은 「다 별로」였음 → 게임 안에서 진짜 `Window`·`UIKit` 로 시안 여러 개. 진행 막대 `UIKit.gauge` · 골드·영혼석 `UIKit.coin`·`UIKit.gem`
- **픽셀 그림**(재화·게임패스·메뉴): `tools/ui/pixel_coins.py` · `pixel_pass.py` · `pixel_menu.py`(32칸) → 띄울 때 `ResampleMode = Pixelated`, 크기는 32의 배수
- **화면이 무거운지 보기**: `_G.perf()` 의 삼각형 수. 자동 단계 줄이기(RenderFidelity)는 300칸 안에서는 안 먹으므로 소품을 수백 개 까는 층은 `FarCull` 에 폴더를 더함(지금은 2·3층). 한 화면 50만 안쪽을 목표로
- **트리포 3D 파일 받기**: 내보내기 링크 서버가 파이썬 요청을 막음(403, 1010). 브라우저인 척 이름을 바꿔 뚫지 말 것 → **내장 브라우저의 트리포 탭**(사용자 로그인)에서 `fetch` → base64 를 `javascript_tool` 결과로 돌려받으면 큰 결과가 작업 공간 파일로 저장됨 → 풀어서 씀. **저장 창이 안 떠서 사용자가 누를 게 없음.** 압축된 GLB 는 `meshoptimizer` 로 한 번 풀고 `tools/cave_tripo.py`
- **땅에 안 빠지게**(12-24): ① 부품 한 변은 2048 이 끝 — 더 크게 넣으면 말없이 잘려 끝이 빈다 → `SolidGround.tiles` ② 섬·원판 가장자리는 `SolidGround.ring/rect/bed` ③ 지형은 겉만 단단해서 **속으로 들어가면 그대로 밑으로 빠진다** → 캐릭터를 옮기는 코드는 `SafeSpot.near`(자리 찾기)·`SafeSpot.blink`(순간이동 기술)를 거치고 `SafeSpot.stream` 으로 땅을 먼저 보냄 ④ 내 화면에 땅이 늦으면 `TravelCover` 가 붙잡음 ⑤ 층마다 밑판 `SolidGround.start`(새 층이면 한 줄 추가). 확인은 `tools/floor_flood.luau`
- **포탈 세우기**(12-24): `PortalGate.stand`(땅에 맞춤) · `aside`(도착 자리의 귀환 포탈 — 정면이 아니라 앞쪽 옆) · `slab`+`before`(네모 석판을 오는 쪽으로 돌려 키우고 앞에 포탈) · `at`(폴더가 아직 Workspace 에 없을 때). **지형을 채운 바로 그 틱에는 땅을 못 짚는다** → `task.wait()` 뒤에 레이. 새 포탈은 앞이 트였나·땅 틈·벽 겹침을 재고 실제로 들어가 볼 것
- **블렌더 FBX → 로블록스**: `insert_asset` 은 모형을 보는 방향으로 돌려 넣을 때가 있음 → 자리(`Off`)는 기준 부품의 회전을 빼고 계산. 크기 배율은 부품 하나로 재서 전체에 곱함. 컨테이너에 `bpy` 5.3 이 있어 `tools/cave_props.py` 는 블렌더 없이도 돌아감
- **던전 시안 뽑기**(12-25 고침, 무료 횟수 안): 내장 브라우저 트리포 「이미지」 → **More Templates → 「Variants」(동일 스타일 파생) → 기준 그림 붙이기** → Nano Banana Pro · 자리 그림 16:9, 소품 여섯 개짜리 장 4:3 · 2장씩. **글로만 뽑으면 안 됨**(사용자가 두 번 말함 — `ART_STYLE` 「이미지 생성 일관성 규칙」). 기준 그림: 소품 `assets/style/던전소품_기준판.jpg` · 자리는 2층 확정 자리 그림 넷. 문구 틀 `tools/concept/floor3_prompts.py`
  - 기준 그림 붙이는 법: 트리포 기록(오른쪽 목록)을 아래로 내려 예전 그림 주소를 모으고 → 페이지 안에서 `fetch` → `File` → `input[type=file]`(png 받는 것)에 `DataTransfer` + change. 올라가는 동안은 Generate 가 꺼져 있음. 뽑기 직전마다 칸에 Variants 와 그림이 둘 다 붙어 있는지, 값이 0 인지 확인
  - **무료 횟수**: Generate 단추 위 `Free 777/1000` 은 **쓴 장수**(한 장 뽑으면 1 늘어남) → 12-26 아침 남은 것 223장. 다 쓰면 한 장 20크레딧이니 자리도 소품 장도 **1장씩** 뽑고 어긋난 것만 다시. 언제 다시 채워지는지는 아직 모름 → 5층 뒤에 확인
  - 기록 목록은 진짜 휠 스크롤을 해야 더 불러옴(페이지 안에서 맨 아래로 옮긴 뒤 휠 한 번 → 8개씩). 5층 자리 기준 그림 넷 = 2층 소굴 검은 절벽(12.24 22:07 「very tall black cliffs」) · 3층 군락지 제단(12.25 05:39) · 4층 더위 · 추위(12.25 16:53). 소품 장은 `던전소품_기준판`
  - 비율 단추는 **켜진 걸 또 누르면 꺼져** 정사각으로 나옴 → `data-state` 보고 누르기. 받을 때는 페이지 안에서 캔버스로 합쳐 webp 로(결과 한 번에 약 25만 글자까지)
- **아이템 아이콘 뽑기**: 트리포 스튜디오 이미지 → 더 많은 템플릿 → 동일 스타일 파생 + 참고 그림. 문구·자르기·마감은 `ICON_PLAN` 4장, `python3 tools/ui/item_cut.py <출력>`
- **스킬 아이콘 다시 찍기**: 흰 방을 검게 → `tools/ui/icon_rig.luau` → `_G.IC.shoot` 녹화 → `icon_cap.py sheet` → `skill_icons.py` PICKS → 업로드(`ICON_PLAN` 2장)
- **영상 링크 보기**: 내장 브라우저로 열어 영상 장면을 캔버스에 격자로 그려 캡처, 유튜브는 「스크립트 표시」로 대본(`research/2026-12-23_vfx_links.md`)
- **시안 캔버스**: https://claude.ai/artifact/3MLySvtsKvciBbFGNMiKep

## 6. 동작 검수 방 (12-14, 사용자 지시: 「흰색배경 빈방에 모든모션을 모든각도로 하나씩 다 확인하면서 영상으로 남겨둬」)
- 동작을 만들거나 고치면 **반드시 이 방에서 모든 각도 영상을 남기고 본 뒤** 보고한다(게임 화면 한두 장면만 보고 「됐다」 금지)
- 순서(플레이 중):
  1. 서버: 플레이어 캐릭터를 (0, 3003, 60) 에 옮겨 고정 — **캐릭터 근처만 그려지므로** 방(0, 3000, 0) 가까이 둬야 보임
  2. 클라이언트: `tools/animlab/lab.lua` 의 setup 부분 실행(흰 바닥·벽, 조명 평평하게, 캐릭터 복제 더미 + 검, 다른 UI 숨김, 카메라는 `AnimLab` 속성 Cam)
  3. `video_capture` 시작 → `tools/animlab/play_list.lua`(LIST 에 동작 2~3개) → 정지. **녹화는 한 번에 30초까지**라 동작 2~3개씩
     - 6방향(정면·앞 대각·오른쪽·뒤(플레이 시점)·왼쪽·위), 동작 사이 0.4초 검은 화면
  4. `python3 tools/animlab/split.py 녹화.mp4 출력폴더 이름…` → 동작마다 파일 하나
  5. 사용자 컴퓨터 `Downloads\동작검수\<판>\` 에 저장(수정 전 = `수정전`)

