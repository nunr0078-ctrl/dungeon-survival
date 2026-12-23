# 새 대화 시작용 인수인계 — 『던전에서 살아남기』

> 갱신: **2026-12-18 밤** · 플레이스 저장 버전 **686** · 마지막 커밋은 `git log -1`
> **읽는 순서:** 이 파일 → `docs/STATUS.md`(전체 진행·남은 것) → 지금 하는 일이 이펙트·애니메이션이면 `docs/VFX_GUIDE.md`(기준) → `docs/VFX_PLAN.md`(어디까지·순서) → 무기를 건드리면 `docs/WEAPON_SPEC.md` → 방어구·반지·몸 규격은 `docs/ARMOR_SPEC.md` → 아이콘은 `docs/ICON_PLAN.md` → 재화는 `docs/ECONOMY.md`. 그래픽 수치 기록은 `docs/ART_STYLE.md`, 지난 이펙트 기록 원문은 `docs/VFX_HISTORY.md`(참고만).
> 사용자에게는 「STATUS 보고 이어서」라고만 말해도 이어지게 해 둠.

---

## 1. 프로젝트 기본

| 항목 | 값 |
|---|---|
| 게임 | 로블록스 『던전에서 살아남기』 — 웹소설 『게임 속 바바리안으로 살아남기』 팬게임 |
| 저장소 | `nunr0078-ctrl/dungeon-survival` (작업 폴더 `/home/claude/dungeon-survival`, 없으면 add_repo → clone) |
| 로블록스 | placeId 118303083161025 · universeId 10780262797 · 만든이 userId 2336826165 · Team Create(저장 = 로블록스에 새 버전) |
| 스튜디오 id | `e40a60f7-e6d5-4819-9592-49192137c328` (12-18 저녁 — 스튜디오를 다시 열 때마다 바뀜) — 안 되면 `list_roblox_studios` 로 다시 확인(비어 있으면 잠시 뒤 다시) |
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
14. 디스코드 메시지는 허락 없이 안 보냄 · 라이브 게임은 아직 퍼블리시하지 않음 · 사용자는 결제 카드 없음.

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
- 아이콘(12-18 밤): 이름이 겹치지 않게 `icon_skill_<id>.png` · `icon_gear_<종류>_<단계>.png` 로 같은 폴더에 → `upload_image` 45장씩 → `Config/IconAssets` (처음 화면에 뜰 때 잠깐 비어 보이는 건 받아 오는 시간)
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
- 흰 방 주의(12-18 밤): 플레이스 안 `ReplicatedStorage.DevCmpClient` 는 옛판이라 `_G.L` 에 전사 목록만 있다 → 다른 직업 스킬을 돌릴 땐 레포 `tools/animlab/cmp_client.lua` 의 `_G.L` 표를 실행 창에 직접 넣어 `_G.Run(제목, "new", 표)` · 갑옷 입히기는 `/gearset 단계`(전사 = 중갑, 나머지 = 경갑) 뒤 `/hands …`
- 개발 명령(`src/server/DevCommands.luau` 맨 위 목록): `/setjob Warrior|Rogue|Archer|Mage`(스킬 초기화) · `/loadout`(Lv34 + 스킬 전부 3랭크) · `/gearset 1~6 [dagger 등]`(장비 주고 바로 착용) · `/god` · `/spawn 이름` · `/vfx 이름|all|list` · `/vfxslow n` · `/killnear n` · `/gold n` 등
- 개발 명령은 서버에서 `game.ServerStorage.DevCommand:Fire(플레이어, "/god")` 처럼도 됨 · `/pack 이름|default` = 이동 동작 팩 바꿔 보기(플레이어 속성 `LocoPack`, 저장 안 됨)
- **지금 시험 캐릭터 = 전사**(loadout · `/hands sword -` 장검 하나 두 손). 손 조합 시험: `/hands 오른손 왼손`(예: `/hands sword sword` · `/hands mace shield` · `/hands shield shield`). 궁수로 되돌리려면 `/setjob Archer` → `/loadout` → `/gearset 3`
- 동작 구조(12-16~): 이동(대기·걷기·달리기·전력 질주·점프·낙하) = **로블록스 엘더 팩 + 기본 8방향**, 모든 직업 같음(`Anims.common`, Movement/Idle) · 회피 = `Anims.common` roll_f/b/l/r·backstep(카메라 기준 방향, `Locomotion.roll`) · 손에 든 무기 종류 → `Anims.hold`(팔만, Action, 움직이면 세기 0.55) · 평타·스킬·감정표현 = Action2(AnimPlay). 팩 17종 번호 표 = `Anims.packs`. 새 동작은 `tools/anim/*.py` 로 짜고 **흰 방 6방향 영상 → 게임 화면 영상** 둘 다 본 뒤 보고
- **스킬·모션 시연 = 무조건 흰 방**(12-16 사용자 「광장에서 하지 말고 흰색 방으로 이동해서」): 지금은 플레이스 안에 들어 있음 — 플레이 중 Server 에서 `_G.ROOM = require(game.ServerStorage.DevCmpServer); _G.ROOM.enter("Mage", "/hands staff -")`(무기를 쥘 때까지 기다리고 허수아비를 세움) → Client 에서 `require(game.ReplicatedStorage.DevCmpClient).setup()` (원본 `tools/animlab/cmp_server.lua`·`cmp_client.lua`, 옛판 `skillroom_*.lua`) → `_G.Stand(14)` · `_G.Cast(슬롯, 초)` · `_G.CamMode`. 스튜디오 녹화는 AlwaysOnTop 빌보드를 안 찍음
- 평타 동작(12-16~): **직업 + 무기 종류**로 고름(`Anims.basicFor`) · 방패를 들면 윗몸은 `upS`(방패 든 판, `python3 tools/anim/build_shield.py save` 로 다시 만듦) · 궁수는 `archer_v5.py`(옆으로 서기) · 창은 `warrior_spear2.py` · 동작 올린 id 는 `assets/anim/v2_ids.txt`
- 양손 자유 장착(12-16, v518): 손 칸 둘(오른손 `equipped.weapon` · 왼손 `equipped.shield`)에 무기·방패 아무거나 → 드는 방식 `Grip`(2h·1h·ws·dual·s1·s2)이 자동으로 정해짐(`Equipment.hands`, `StatCalc.hands`) · 동작은 `Anims.setFor(직업, 무기, 드는 방식, 왼손 무기)` 한 곳에서 고름(서버·클라 공통) · 왼손 타는 `tools/anim/mirror.py` 로 뒤집어 만듦 · 방패 평타는 `tools/anim/shield_attack.py` · 수치 `Equipment.GRIP` · **실행 창(execute_luau)에서 require 한 서버 모듈은 게임 것과 다른 복사본**이라 PlayerData·EquipmentService 를 직접 부르면 아무 일도 안 일어난다 → 시험은 `ServerStorage.DevCommand:Fire(p, "/명령")` 으로

### 꼭 알아둘 것
- **시험은 `/snap` 으로 시작해 `/restore` 로 끝낸다**(12-23) — 스튜디오 플레이도 사용자의 진짜 저장 기록을 쓴다.
- 몬스터 레벨·레벨 차이 표는 `Config/MonsterLevels` 한 곳. 새 몬스터는 도감(`Codex`) 장에 넣으면 레벨이 저절로 붙는다.
- 플레이 중에는 편집 모델이 없음 → 고치려면 플레이를 멈춤(사용자 규칙 8).
- `execute_luau` 는 게임과 require 캐시가 따로(서버에서 `require` 하면 다른 사본 — `PlayerData.get` 이 nil) → 리모트·개발 명령·속성으로 확인.
- `screen_capture` 는 `capture_id` 가 필요하고 가끔 옛 화면이 옴(다시 찍기). 화면이 하얗게 나오면 PC 잠금·창 숨김 → 잠시 기다림.
- 몬스터 시험은 허수아비로(트롤 등은 AI가 때려서 방해).
- 시작 화면 START 가상 클릭이 안 먹으면 `GuiService.SelectedObject = START 버튼` 후 `Return`. 끝나면 nil.
- user_mouse_input 좌표 = GUI 좌표(스크린샷보다 y 약 −58). 가상 마우스로는 hover·끌기 시험 불가 → 사용자에게 부탁.
- 렌더 프레임은 스튜디오 창이 앞에 없으면 15로 묶임(게임 계산은 60).
- 메뉴 버튼 가상 클릭: 버튼의 `AbsolutePosition + AbsoluteSize/2` 를 그대로 x·y 로(그 좌표 = 스크린샷 y −58). instance_path 는 이름 없는 Frame 이 겹쳐 잘 안 찾음
- 창을 코드로 열기(12-18 밤): Client 에서 `require(PlayerScripts.Client.SkillWindow).open(require(PlayerScripts.Client.ShoulderCamera), function() end)` — BagWindow·EquipWindow 도 같은 꼴. 메뉴 버튼을 가상 클릭하면 열린 창이 닫히며 꼬이기 쉬움
- 시험 프로필 가방이 무게 100/100 이라 새 장비가 안 들어감(`/bagtrim` 금지) → 칸 모양 시험은 `ItemCell.cell(부모, {k="gear", it={...}}, 순서)` 로 가짜 칸을 그려서

---

## 4. 지금 상태와 다음 할 것 (12-19 새벽 — 순서 기준은 `STATUS` 「★ 지금 남은 것」)

**지금 상태 한 줄**: 시스템 1~9단계 완료 · 진짜 무기·방패 42개(12-17) · 4직업 평타·스킬 36개 이펙트 품질(12-17~18) · 주기 의뢰 · 상태 이상·공격 예고(3D 별·방울) · 마법사 지팡이 방향 · 산 팩 그림 고해상도 · **스킬 아이콘 48개 + 무기·방패 아이콘 42개 + 강화 수치 색**(12-18 밤, v686) · **방어구·반지 3D 입히기**(12-19 새벽, v705 — 관절마다 조각 · 손목 30% · `ARMOR_SPEC` 4-2·4-3장) 끝.

**12-19 새벽 추가로 끝낸 것(v711)**: 빈손 막기 · 의뢰 표시 · 쌍수 회전 베기 · 라이트닝 스크롤 뺌 · 무기 ×1.4(방패는 전사만) · 대장간 보물 칸 · **퀘스트 창 + 오늘의 목표**(오른쪽 메뉴, 단축키 없음 — 사용자 「굳이 단축키 필요없을듯」) · 막대 C · 픽셀 동전·영혼 불꽃. 자세한 건 STATUS 5장 「12-19 새벽(3)」

**UI 새로 만들 때(12-19)**: 진행 막대는 `UIKit.gauge`(막대 C — 사용자 「앞으로 게이지바는 이런 느낌」), 골드·영혼석은 `UIKit.coin`·`UIKit.gem`(픽셀). HTML 시안은 「다 별로」였음 → **게임 안에서 진짜 `Window`·`UIKit` 로 시안**을 만들어 보여 줄 것

**12-23 부터는 STATUS 「★★ 12-23 플레이 피드백」이 먼저**(① · 조작·마법·이펙트 · 아이콘 끝 → **메인 퀘스트·업적 창이 다음** · 스킬 미리보기는 몬스터 3D 뒤로), 그 뒤 아래 순서.

**다음 차례**(12-18 사용자 순서 + 12-19 방어구 마무리)
0. 사용자 확인 대기 묶음(STATUS ★ 0) — 사용자가 시간 날 때 한 번에 플레이
1. 방어구 마무리: 끝면 어둡게(사용자 선택) · 방어구·반지 아이콘
2. 스킬·직업 미리보기(움짤) + 남은 아이콘(방어구·반지·소모품·소재·보물) — 시안 먼저
3. 대장간 강화 + 정수 강화 연출 — 시안 → 컨펌
4. 던전 1~10층 소품(트리포 — 컨셉 그림 먼저 · 물어보고) → 5. 몬스터 3D·동작·보스 연출
6. **정수 스킬 원형 연출(몬스터 3D 뒤 — 12-18 사용자 「몬스터 이미지랑 안 맞으면」)**
7. 전체 효과(갑옷 광택 포함) → 8. 소리 2차 → 9. 출시 준비·친구 테스트 → 출시(12월 말~1월 초 목표)

**방어구 만질 때(12-19)**: 몸 부위마다 조각을 용접(몸보다 아주 조금 크게) · 몸은 숨기지 않음(장갑 낀 맨손만) · 손 조각 각도는 클라 `ArmorWrist`(KEEP 0.3) · 빚기·굽기 도구 `tools/armor/boxfit.py` · 블렌더 파일 `DungeonAssets\armor\armor_work.blend` · 흰 방 카메라는 HRP 기준 위치(`_G.REL`)로 RenderStep 에 묶어야 캐릭터가 돌아도 안 놓침

**이펙트 만질 때 꼭 지킬 것(12-17~18 사용자 지적 모음)**
- 확정한 평타·이펙트는 다른 걸 고치다가 바꾸지 않는다 — 바꿀 거면 먼저 묻기(전사 평타 = D안, `VfxDetail.TK`)
- 「해상도만」이라고 하면 **모양은 1픽셀도 안 바꾸고** 선명하게만. 바꾼 뒤 예전 영상과 **같은 확대로 나란히** 비교해서 확인
- 하나만 좋게 하지 말고 평타·스킬·바닥·막·투사체 전부 같은 수준, 한 겹이면 장난감 — 여러 겹
- 새 그림은 VfxAssets(또는 LX.ids)에 등록해야 `Kit.warm` 이 미리 그려 둔다(안 하면 첫 사용 때 짧은 입자가 안 보임)
- 검수 영상은 흰 방 · **무기를 쥔 뒤**(enter 가 기다림) · 원래 크기 그대로 · 짧은 입자(0.1초)는 10fps 장면 모음으로 판단하지 말고 30fps 로 볼 것
- 검수 때 진짜 무기 들기 `/hands sword - | dagger - | bow - | staff -` (`/loadout` 은 무기 안 줌)
- LX 그림 새 색이 필요하면 `tools/lx_recolor.js`(내장 브라우저 create.roblox.com 탭) — 올린 뒤 다시 받아 차이 0 확인

**아이콘 다시 찍을 때(12-18 밤)**: 흰 방 → 검게 칠하고 `tools/ui/icon_rig.luau` 실행 → `_G.IC.shoot` 녹화 → `icon_cap.py sheet` 로 장면 고르기 → `skill_icons.py` PICKS → 업로드. 자세한 건 `ICON_PLAN` 2장.

**12-17~18 이펙트 작업 줄기**(자세한 건 STATUS 5장 ⑬~㉔ · `VFX_GUIDE` ★): LX 팩 통일(v626) → 스킬 LX 통째·Sine 전사판은 사용자 「별로」로 폐기(비전 광선·연쇄 번개만 LX 통째) → 디테일 층 `VfxDetail`(등급 3단: 직업 1 · 마법사 2 · 정수 `Detail.grand`) → 질감 층 `VfxSkin` → 바닥 장·막 구 → 겹 빛줄기 `VfxStreak` → 평타 크기 `VfxDetail.TK` → 판 그림 hd → `Kit.warm` → D안 모양 되돌림(v664) → 산 팩 그림 고해상도(v684)
- 시안 캔버스 https://claude.ai/artifact/3MLySvtsKvciBbFGNMiKep — 맨 아래 줄이 최신(정수 강화 A/B/C · 의뢰 A/B/C · 머리 표시 1~4)

## 5. 아직 사용자 확인이 안 된 것 (12-05부터 남은 것)
- 재화 가치 다시 잡기: 마석 판매가·강화 개수·정수 지우기(영혼석 500 / 1,000만 골드)·**정수 강화 비용(골드·마석·같은 정수, 12-16)** — 전부 임시(출시 준비 밸런스 때)
- 6층 추진 장치 「아무 등급 마석 5개」 — Claude가 정함
- 가방 6~9등급 마석 칸 색 구분(칸에 등급 숫자 띄울지)
- 오른쪽 버튼 끌기 화면 회전 — 사용자 실제 확인 필요

## 6. 동작 검수 방 (12-14, 사용자 지시: 「흰색배경 빈방에 모든모션을 모든각도로 하나씩 다 확인하면서 영상으로 남겨둬」)
- 동작을 만들거나 고치면 **반드시 이 방에서 모든 각도 영상을 남기고 본 뒤** 보고한다(게임 화면 한두 장면만 보고 「됐다」 금지)
- 순서(플레이 중):
  1. 서버: 플레이어 캐릭터를 (0, 3003, 60) 에 옮겨 고정 — **캐릭터 근처만 그려지므로** 방(0, 3000, 0) 가까이 둬야 보임
  2. 클라이언트: `tools/animlab/lab.lua` 의 setup 부분 실행(흰 바닥·벽, 조명 평평하게, 캐릭터 복제 더미 + 검, 다른 UI 숨김, 카메라는 `AnimLab` 속성 Cam)
  3. `video_capture` 시작 → `tools/animlab/play_list.lua`(LIST 에 동작 2~3개) → 정지. **녹화는 한 번에 30초까지**라 동작 2~3개씩
     - 6방향(정면·앞 대각·오른쪽·뒤(플레이 시점)·왼쪽·위), 동작 사이 0.4초 검은 화면
  4. `python3 tools/animlab/split.py 녹화.mp4 출력폴더 이름…` → 동작마다 파일 하나
  5. 사용자 컴퓨터 `Downloads\동작검수\<판>\` 에 저장(수정 전 = `수정전`)

