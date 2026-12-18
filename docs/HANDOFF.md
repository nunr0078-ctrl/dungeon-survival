# 새 대화 시작용 인수인계 — 『던전에서 살아남기』

> 갱신: **2026-12-18 새벽** · 플레이스 저장 버전 **638** · 마지막 커밋은 `git log -1`
> **읽는 순서:** 이 파일 → `docs/STATUS.md`(전체 진행·남은 것) → 지금 하는 일이 이펙트·애니메이션이면 `docs/VFX_GUIDE.md`(기준) → `docs/VFX_PLAN.md`(어디까지·순서) → 무기를 건드리면 `docs/WEAPON_SPEC.md`. 그래픽 수치 기록은 `docs/ART_STYLE.md`, 지난 이펙트 기록 원문은 `docs/VFX_HISTORY.md`(참고만).
> 사용자에게는 「STATUS 보고 이어서」라고만 말해도 이어지게 해 둠.

---

## 1. 프로젝트 기본

| 항목 | 값 |
|---|---|
| 게임 | 로블록스 『던전에서 살아남기』 — 웹소설 『게임 속 바바리안으로 살아남기』 팬게임 |
| 저장소 | `nunr0078-ctrl/dungeon-survival` (작업 폴더 `/home/claude/dungeon-survival`, 없으면 add_repo → clone) |
| 로블록스 | placeId 118303083161025 · universeId 10780262797 · 만든이 userId 2336826165 · Team Create(저장 = 로블록스에 새 버전) |
| 스튜디오 id | `fcc1cf6c-3d59-4b1c-a99c-5738bfa7c287` (12-16~, 스튜디오를 다시 열 때마다 바뀜) — 안 되면 `list_roblox_studios` 로 다시 확인 |
| 기획서 | Claude 아티팩트 「기획서 v0.2」(로드맵 탭) |
| 내 컴퓨터 자료 | `문서\DungeonAssets\` — `tools\sync\`(동기화 묶음) · `anim\`(동작 파일) · `vfx_illugen\out\`(올릴 그림) · `forge\`(웹에서 받은 것) · 컨셉 그림·3D·FBX 원본 |
| 폴더 구조 | `src/shared`→ReplicatedStorage.Shared · `src/server`→ServerScriptService.Server · `src/client`→StarterPlayer.StarterPlayerScripts.Client · `src/first`→ReplicatedFirst |
| 출시 목표 | 1~10층 전체 완성 후 **1월 말** · 친구 7~8명 테스트 가능 |

### 커밋 규칙
- 바꾼 건 문서에 적고 → 커밋 → `git -c push.negotiate=true push`. 커밋 메시지 끝에:
  ```
  Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_012bKTXiWzm9bGPSQL8zocNt
  ```
  (새 대화의 세션 주소가 따로 주어지면 그걸 쓴다)

---

## 2. 사용자 규칙 (그대로 지킬 것)

1. **제 1원칙:** 모르거나 애매한 건 원작 「게임 속 바바리안으로 살아남기」 설정을 인터넷에서 직접 찾아보고 따른다.
2. **제 2원칙:** 계속 찾아도 안 나오면 원작 설정에 최대한 맞춰 스스로 창작한다.
3. 개발 중 헷갈리거나 애매하거나 확실하지 않은 건 **무조건 사용자에게 물어보고 확인받은 뒤** 진행.
4. **트리포 AI로 만들기 전에는 반드시 먼저 물어본다.** 말없이 진행 금지. (컨셉 그림 OK → 그다음 3D)
5. 답은 **항상 한국어**(갑자기 영어 금지).
6. 저장·다운로드는 Claude가 알아서(사용자가 일일이 누르게 하지 않기). 스튜디오 저장(`save_place`)도 작업 끝나면 바로.
7. **새 대화로 옮기라고 권하지 않는다** — 어디서 이어 갈지는 사용자가 정함.
8. 스튜디오가 플레이 중이면 묻지 말고 Claude가 멈추고 계속 진행.
9. 돈 드는 건 먼저 묻는다: ForgeGUI(그림 한 장 ≈ 630 크레딧, 한 장씩만) · 유료 도구 · 트리포. 무료 도구는 받아도 됨(12-13 「공짜인 거만 다 받아」). 비밀번호·로그인·관리자 승인(UAC)은 사용자가 직접.
10. `/bagtrim`(착용 안 한 장비 삭제)은 쓰지 않는다. 로블록스 Plugins 폴더에 다른 경로로 쓰지 않는다.
11. 이펙트는 **일관성이 제일 중요**(「느낌이 틀어지는 순간 싸 보임」) → `VFX_GUIDE` 대로만.

그 밖에 다시 안 물을 규칙은 `STATUS.md` 3장, 안 하기로 한 것은 4장, 아직 안 정한 것은 체크리스트 I.

---

## 3. 작업 방법

### 코드를 스튜디오에 넣는 법 (12-11~ — 여러 파일을 한 번에)
1. 로컬 파일 수정 → 문법·범위 확인 `python3 tools/scope_check.py <파일>`
2. `bash tools/sync.sh <바뀐 파일들> > /tmp/sync.log 2>&1; tail /tmp/sync.log` → `/mnt/user-data/outputs/vfx_stage/ds_sync.rbxm` + 파일마다 「이름 길이 해시」
3. (2가 끝난 **뒤** 따로) 먼저 `device_stage_files` 로 그 경로 파일의 `mtimeMs` 를 얻고 → `device_commit_files` 로 `C:\Users\a0106\Documents\DungeonAssets\tools\sync\ds_sync.rbxm` 에 덮어쓰기(이미 있는 파일이라 `expectedMtimeMs` 꼭 넣기)
4. 스튜디오가 플레이 중이면 멈춤
5. `open_cloud_invoke` PATCH `/assets/v1/assets/124865389449097` — body `{"request":"{\"assetId\":\"124865389449097\"}"}`, files `[{name:"fileContent", path:<3의 경로>, contentType:"model/x-rbxm"}]` → 8~18초 기다림
6. (플레이 중이면 실패 — 먼저 멈춤) `insert_asset` assetId "124865389449097", assetName "ds_sync", assetType "Model", parentPath "game.ServerStorage"
7. 편집 모드에서:
   ```lua
   local old=game.ServerStorage:FindFirstChild("DS_Sync_import") if old then old:Destroy() end
   local f=workspace:FindFirstChild("ds_sync") or game.ServerStorage:FindFirstChild("ds_sync")
   f.Parent=game.ServerStorage f.Name="DS_Sync_import"
   return require(game.ServerStorage.DS_ApplySync)()
   ```
   → 찍힌 해시가 sync.log 와 같아야 함
8. 플레이로 시험 → `save_place` → 문서 → 커밋·푸시
- 한두 줄 고칠 땐 `multi_edit` 도 됨(옛 방식 `tools/mkdiff.py`). 새 스크립트는 반드시 위 방식.

### 동작(애니메이션) 올리는 법
1. `python3 tools/anim/<직업>.py` → `.rbxmx` (미리보기: `… preview`)
2. `/mnt/user-data/outputs/anim_stage/` 에 복사 → `device_commit_files` 로 `DungeonAssets\anim\`
3. `open_cloud_invoke` POST `/assets/v1/assets` — body `{"request":"{\"assetType\":\"Animation\",\"displayName\":…,\"creationContext\":{\"creator\":{\"userId\":\"2336826165\"}}}"}` + 파일 → operation 에서 assetId
4. `src/shared/Config/Anims.luau` 에 id 교체(옛 id 는 주석으로)

### 그림 올리는 법
1. PNG 를 `DungeonAssets\vfx_illugen\out\` 에 커밋
2. 블렌더가 그 폴더를 `localhost:8768` 로 열어 둠(블렌더를 다시 켰으면 `execute_blender_code` 로 `ThreadingHTTPServer` 를 `bpy.app.driver_namespace['ds_httpd']` 에 다시 띄움)
3. `upload_image` imagePaths `http://localhost:8768/이름.png` → `VfxAssets.tex` 에 id
- 이 작업 공간 셸은 인터넷이 막혀 있음 → 웹 파일은 블렌더 `urllib` 로 `DungeonAssets\forge` 에 받고 `device_stage_files` 로 가져옴

### 플레이 시험 순서 (이펙트·동작 확인)
1. `start_stop_play` true
2. 클라이언트: 70초 동안 0.2초마다 `PlayerGui.TitleScreen:SetAttribute("DevSkip", true)` → 제목 화면 없음 + `LoadingScreen` 꺼짐 + 캐릭터 있음이 10번 연속일 때까지 기다림
3. `DevRemote`(`ReplicatedStorage:FindFirstChild("DevRemote", true)`) `"/spawn Dummy"` → 「허수아비」
4. 서버: 플레이어를 `CFrame.lookAt((-1.5,3.5,66),(-1.5,3.5,40))`, 허수아비를 `(-2,y,49)` 에 두고 고정
5. (12-14~ 카메라는 ShoulderCamera 가 직접 움직임) 카메라 방향·모드는 LocalPlayer 속성 `DevCam = "yaw,pitch,free(1/0),zoom"` 로 · 다른 자리에서 찍으려면 BindToRenderStep(Camera+2 이상)으로 CFrame 을 덮어씀
6. `video_capture` datamodel_type "Client" is_start true → `Remotes.CombatAction:FireServer("basic", nil, look, pos)` 몇 번 → is_start false
7. 옆 모습은 Scriptable 카메라를 RenderStepped 로
8. 영상은 `AppData\Local\Roblox\tmp-capture-storage\mcp\<id>\*.mp4` 를 `device_stage_files` → `bash tools/vidsheet.sh <mp4> <out.jpg> <시작초> <fps> <장수>` 로 장면 모음
- 개발 명령(`src/server/DevCommands.luau` 맨 위 목록): `/setjob Warrior|Rogue|Archer|Mage`(스킬 초기화) · `/loadout`(Lv34 + 스킬 전부 3랭크) · `/gearset 1~6 [dagger 등]`(장비 주고 바로 착용) · `/god` · `/spawn 이름` · `/vfx 이름|all|list` · `/vfxslow n` · `/killnear n` · `/gold n` 등
- 개발 명령은 서버에서 `game.ServerStorage.DevCommand:Fire(플레이어, "/god")` 처럼도 됨 · `/pack 이름|default` = 이동 동작 팩 바꿔 보기(플레이어 속성 `LocoPack`, 저장 안 됨)
- **지금 시험 캐릭터 = 전사**(loadout · `/hands sword -` 장검 하나 두 손). 손 조합 시험: `/hands 오른손 왼손`(예: `/hands sword sword` · `/hands mace shield` · `/hands shield shield`). 궁수로 되돌리려면 `/setjob Archer` → `/loadout` → `/gearset 3`
- 동작 구조(12-16~): 이동(대기·걷기·달리기·전력 질주·점프·낙하) = **로블록스 엘더 팩 + 기본 8방향**, 모든 직업 같음(`Anims.common`, Movement/Idle) · 회피 = `Anims.common` roll_f/b/l/r·backstep(카메라 기준 방향, `Locomotion.roll`) · 손에 든 무기 종류 → `Anims.hold`(팔만, Action, 움직이면 세기 0.55) · 평타·스킬·감정표현 = Action2(AnimPlay). 팩 17종 번호 표 = `Anims.packs`. 새 동작은 `tools/anim/*.py` 로 짜고 **흰 방 6방향 영상 → 게임 화면 영상** 둘 다 본 뒤 보고
- **스킬·모션 시연 = 무조건 흰 방**(12-16 사용자 「광장에서 하지 말고 흰색 방으로 이동해서」): 플레이 중 Server 에서 `tools/animlab/skillroom_server.lua`(+ `return ROOM.enter("Archer")`) → Client 에서 `skillroom_client.lua`(+ `return SR.setup()`) → `_G.Stand(14)` · `_G.Cast(슬롯, 초)` · `_G.CamMode`. 스튜디오 녹화는 AlwaysOnTop 빌보드를 안 찍음
- 평타 동작(12-16~): **직업 + 무기 종류**로 고름(`Anims.basicFor`) · 방패를 들면 윗몸은 `upS`(방패 든 판, `python3 tools/anim/build_shield.py save` 로 다시 만듦) · 궁수는 `archer_v5.py`(옆으로 서기) · 창은 `warrior_spear2.py` · 동작 올린 id 는 `assets/anim/v2_ids.txt`
- 양손 자유 장착(12-16, v518): 손 칸 둘(오른손 `equipped.weapon` · 왼손 `equipped.shield`)에 무기·방패 아무거나 → 드는 방식 `Grip`(2h·1h·ws·dual·s1·s2)이 자동으로 정해짐(`Equipment.hands`, `StatCalc.hands`) · 동작은 `Anims.setFor(직업, 무기, 드는 방식, 왼손 무기)` 한 곳에서 고름(서버·클라 공통) · 왼손 타는 `tools/anim/mirror.py` 로 뒤집어 만듦 · 방패 평타는 `tools/anim/shield_attack.py` · 수치 `Equipment.GRIP` · **실행 창(execute_luau)에서 require 한 서버 모듈은 게임 것과 다른 복사본**이라 PlayerData·EquipmentService 를 직접 부르면 아무 일도 안 일어난다 → 시험은 `ServerStorage.DevCommand:Fire(p, "/명령")` 으로

### 꼭 알아둘 것
- 플레이 중에는 편집 모델이 없음 → 고치려면 플레이를 멈춤(사용자 규칙 8).
- `execute_luau` 는 게임과 require 캐시가 따로(서버에서 `require` 하면 다른 사본 — `PlayerData.get` 이 nil) → 리모트·개발 명령·속성으로 확인.
- `screen_capture` 는 `capture_id` 가 필요하고 가끔 옛 화면이 옴(다시 찍기). 화면이 하얗게 나오면 PC 잠금·창 숨김 → 잠시 기다림.
- 몬스터 시험은 허수아비로(트롤 등은 AI가 때려서 방해).
- 시작 화면 START 가상 클릭이 안 먹으면 `GuiService.SelectedObject = START 버튼` 후 `Return`. 끝나면 nil.
- user_mouse_input 좌표 = GUI 좌표(스크린샷보다 y 약 −58). 가상 마우스로는 hover·끌기 시험 불가 → 사용자에게 부탁.
- 렌더 프레임은 스튜디오 창이 앞에 없으면 15로 묶임(게임 계산은 60).

---

## 4. 지금 상태와 다음 할 것 (12-16 밤 다시 정리 — 이 순서가 기준)

> **12-17 밤 추가**: LX 팩 부품으로 4직업 이펙트 통일 끝(v626) — 기준은 `VFX_GUIDE` 「★ LX 통일 정리」, 기록은 `STATUS` LX ①~⑫. 다음 = 사용자 확인(궁수·마법사) → 정수 스킬 큰 판 → #89 마법사 자세(1인칭 영상 대기).
> **12-18 새벽**: 스킬 이펙트 갈아엎음 — 스킬마다 LX 무브 통째로(`src/client/SkillFxLX.luau`, 예전과 안 섞음). 색 변형 무브는 플레이스에만 있음(LX 코드 레포 금지) — 다시 만들 땐 `tools/lx_variants.luau`. 정점 색 메시 무브(Moonrise·Skyhook·AzureCyclone·Breaker·Deepfall)는 색 변형 불가. 녹화는 `/cdreset` + `workspace:SetAttribute("FxMode","old"|"new")`. 다음 = 사용자 확인 → 정수 스킬 큰 판.
> **12-18 새벽 2차**: LX 통째는 비전 광선·연쇄 번개만(`SkillFxLX`). 전사 스킬은 `WarFx.luau`(Sine VFX 그림 sv_*). Sine VFX 플러그인 코드는 제작자가 AI 금지라 열지 않음 — 라이브러리 id 목록만. 회전 베기 모션 2판(`warrior_whirl2.py`, 방패 판 `W_Whirl_s`). 녹화: 플레이 중 Server `require(game.ServerStorage.DevCmpServer).enter("Warrior")` → Client `require(game.ReplicatedStorage.DevCmpClient).setup()` → `_G.Run(제목, "old"|"new", _G.L.Warrior)`. 다음 = 사용자 전사 확인 → 도적·궁수·마법사.
> **12-18 새벽 3차**: 전사 3판(WarFx) 폐기 — 사용자 「전 이펙트가 나은 듯, Sine 은 통째 분석해서 예전 것에 덧붙여라, 예전 전열 정비(금빛 가루)가 마음에 든다」. 분석·후보 = `docs/research/2026-12-18_sine_vfx_library.md`. 다음 = 덧붙일 후보 사용자 확인 → 전사부터 한 겹씩.
> **12-18 아침**: 디테일 층(`VfxDetail.luau`, v643) — 예전 이펙트 + 잔 층 6겹, 큰 덩어리는 줄임. 전사 평타·방패 강타만 적용, 영상 `전사_평타_방패강타_디테일층_전후.mp4` 사용자 확인 대기. 기준 = `VFX_GUIDE` 「★ 디테일 층」. 시험 = `require(ReplicatedStorage.DevDetailClient).setup()` 뒤 `_G.Short("old"|"new", 제목)`. 통과하면 전사 나머지 스킬 → 도적·궁수·마법사
> **12-18 낮**: 디테일 층을 4직업 평타·스킬 전부에 붙임(v645). 등급 3단 확정 — 전사·도적·궁수 = 기준 / 마법사 = 한 단계 더(`tier = 2`) / 정수 스킬 = 수십 겹(`Detail.grand`, 아직 시연만). 새 기술은 `VFX_GUIDE` 「★ 디테일 층」의 「어떻게 했나」 순서대로. 다음 = 사용자 확인 → 정수 스킬 원형을 만들며 절정에 `Detail.grand`
> **12-18 낮 2**: 질감 층(`VfxSkin.luau`, v649) — 사용자 「장난감 질감·단면적으로 띡·동그라미 빨간 구 — 여러 겹 쌓아라」. 메시는 속 빛·반투명 몸·ForceField 껍질 두 겹 + 표면 입자, 방패 막기는 블렌더 3D 막. 기준 = `VFX_GUIDE` 「★ 질감 층」. 시험 = `_G.Pair(job, 슬롯, 거리, 기다림, 제목)`(전·새 연달아). 직업 바꿀 땐 서버 `_G.ROOM.enter(job)` 뒤 Job 속성 확인(가끔 안 바뀜)
> **12-18 저녁 2**: 해상도 작업은 「모양 1픽셀도 안 바꾸고 선명하게만」 — 입자 hd 나눠 뿜기는 꺼 둠(모양이 바뀜), 판 hd 는 겹쳐 두기. D안 비교 영상은 1.6배 확대본이라 새 영상과 견줄 땐 같은 확대로(`crop=810:450:379:104`)
>
> **12-18 저녁**: 접속 첫 평타 칼금 빠짐 → `Kit.warm`(그림 402장 미리 그려 붙잡아 둠). 검수 방 `enter` 는 무기가 손에 붙을 때까지 기다림(안 그러면 전사 첫 3연타가 방패 치기). 검수 영상은 무기 확인 뒤 찍을 것
>
> **12-18 오후 3**: 도적 TK 0.65 · 궁수 TK 0 확정. 그림은 `hd` 필드(칸당 512px 2×2 네 장, `tools/vfx_hd.py`)로 — 새 4×4 그림을 크게 쓸 거면 hd 도 같이 만들 것
>
> **12-18 오후 2**: 크게 펴지는 판 그림은 칸당 512px 이상(`sheets` 2×2 여러 장) — 칼 호 바꿈. 검수 영상은 잘라 키우지 말 것(스튜디오 화면이 약 1300×610)
>
> **12-18 오후**: 평타 큰 덩어리 크기 = `VfxDetail.TK`(직업별 0~1, 0 = 12-17 크기). 전사 0 확정(D안). 도적·궁수는 4단계 영상 보고 고르는 중
>
> **12-18 저녁**: 겹 빛줄기 `VfxStreak`(v653) — 빛줄기·바늘·불티는 입자 한 장으로 뿌리지 말고 `St.one/burst/stream`(빔 세 겹 + 꼬리 가루). **확정한 평타(Vfx.luau)는 건드리지 말 것** — 평타 바늘은 `Detail.basic` 로 입자 유지, 맞은 자리 크기 축소도 되돌림. 방패 막기 = 막 하나(따로 뜨는 고리 없음)
>
> **12-18 낮 3**: 전 기술 같은 수준으로(v651) — 바닥 장 `Skin.field` · 막 구 `Skin.orb` · 방패 막기 몸에 붙임. **원칙(사용자): 하나만 좋게 하지 말고 평타·스킬·바닥·막·투사체 전부 같은 수준 — 새 기술도 질감 층 + 디테일 층 + 바닥 장을 처음부터**. 전체 검수 = `_G.Full(제목, "new", 직업, 거리, 간격)`
> 검수 때 꼭: **진짜 무기 들기** `/hands sword - | dagger - | bow - | staff -` (`/loadout` 은 무기 안 줌) · 흰 방 · 맞는 쪽 카메라도 같이
> LX 그림 새 색이 필요하면 `tools/lx_recolor.js`(내장 브라우저 create.roblox.com 탭) — 올린 뒤 다시 받아 차이 0 확인
> 스튜디오 id 는 다시 열면 바뀜 → `list_roblox_studios` 로 확인(12-17 밤 = 14450f49-…)

- 1~9단계 시스템 **완료**. 12-16 밤 사용자 수정 목록 ①~⑦ **완료**(STATUS 체크리스트 A-1). 정수 강화·처음 3번 무료 지우기·정수 강화권 로벅스 상품 **완료**.
- 지금 「사용자 확인 대기」 묶음(STATUS A-1 맨 아래) — 사용자가 한 번에 플레이해서 보면 됨.
- **앞으로 순서**(12-16 밤 사용자 확정 — 표와 이유는 STATUS 「앞으로 순서」): 1 주기 의뢰 → 2 상태 이상·몬스터 예고 → 3 정수 스킬 원형 → 4 대장간·정수 강화 연출 → 5 **무기·방패 3D(트리포)** → 미리보기·아이콘 → 6 **던전 1~10층 소품(트리포)** → 7 몬스터 3D·동작 → 8 전체 효과 → 9 소리 2차 → 10 출시 준비
- **트리포는 이제 Claude 가 직접 뽑는다**(12-16 사용자 「너가 트리포로 뽑아」 — 작은 소품·무기·던전 소품). 단 컨셉 그림 먼저 보여 주고 오케이 뒤 3D. 코드 쪽 연출·선택은 질문해서 컨펌
- 시안 캔버스 https://claude.ai/artifact/3MLySvtsKvciBbFGNMiKep — 맨 아래 줄이 최신(정수 강화 A/B/C · 의뢰 A/B/C · 머리 표시 1~4)
- 보류: **Sine VFX**(유료 이펙트 도구) — 상업 이용 가능 확인됨, 카드가 없어 못 삼. 체크카드 생기면 스토어 $7.99

## 5. 아직 사용자 확인이 안 된 것 (12-05부터 남은 것)
- 재화 가치 다시 잡기: 마석 판매가·강화 개수·정수 지우기(영혼석 500 / 1,000만 골드)·**정수 강화 비용(골드·마석·같은 정수, 12-16)** — 전부 임시(출시 준비 밸런스 때)
- 6층 추진 장치 「아무 등급 마석 5개」 — Claude가 정함
- 가방 6~9등급 마석 칸 색 구분(칸에 등급 숫자 띄울지)
- 오른쪽 버튼 끌기 화면 회전 — 사용자 실제 확인 필요

## 동작 검수 방 (12-14, 사용자 지시: 「흰색배경 빈방에 모든모션을 모든각도로 하나씩 다 확인하면서 영상으로 남겨둬」)
- 동작을 만들거나 고치면 **반드시 이 방에서 모든 각도 영상을 남기고 본 뒤** 보고한다(게임 화면 한두 장면만 보고 「됐다」 금지)
- 순서(플레이 중):
  1. 서버: 플레이어 캐릭터를 (0, 3003, 60) 에 옮겨 고정 — **캐릭터 근처만 그려지므로** 방(0, 3000, 0) 가까이 둬야 보임
  2. 클라이언트: `tools/animlab/lab.lua` 의 setup 부분 실행(흰 바닥·벽, 조명 평평하게, 캐릭터 복제 더미 + 검, 다른 UI 숨김, 카메라는 `AnimLab` 속성 Cam)
  3. `video_capture` 시작 → `tools/animlab/play_list.lua`(LIST 에 동작 2~3개) → 정지. **녹화는 한 번에 30초까지**라 동작 2~3개씩
     - 6방향(정면·앞 대각·오른쪽·뒤(플레이 시점)·왼쪽·위), 동작 사이 0.4초 검은 화면
  4. `python3 tools/animlab/split.py 녹화.mp4 출력폴더 이름…` → 동작마다 파일 하나
  5. 사용자 컴퓨터 `Downloads\동작검수\<판>\` 에 저장(수정 전 = `수정전`)

