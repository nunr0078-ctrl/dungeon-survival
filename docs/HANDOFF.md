# 새 대화 시작용 인수인계 — 『던전에서 살아남기』

> 갱신: **2026-12-14** · 플레이스 저장 버전 **488** · 마지막 커밋은 `git log -1`
> **읽는 순서:** 이 파일 → `docs/STATUS.md`(전체 진행·남은 것) → 지금 하는 일이 이펙트·애니메이션이면 `docs/VFX_GUIDE.md`(기준) → `docs/VFX_PLAN.md`(어디까지·순서) → 무기를 건드리면 `docs/WEAPON_SPEC.md`. 그래픽 수치 기록은 `docs/ART_STYLE.md`, 지난 이펙트 기록 원문은 `docs/VFX_HISTORY.md`(참고만).
> 사용자에게는 「STATUS 보고 이어서」라고만 말해도 이어지게 해 둠.

---

## 1. 프로젝트 기본

| 항목 | 값 |
|---|---|
| 게임 | 로블록스 『던전에서 살아남기』 — 웹소설 『게임 속 바바리안으로 살아남기』 팬게임 |
| 저장소 | `nunr0078-ctrl/dungeon-survival` (작업 폴더 `/home/claude/dungeon-survival`, 없으면 add_repo → clone) |
| 로블록스 | placeId 118303083161025 · universeId 10780262797 · 만든이 userId 2336826165 · Team Create(저장 = 로블록스에 새 버전) |
| 스튜디오 id | `393234d1-9b4d-4135-8249-67e070cf6c6f` (12-14~, 스튜디오를 다시 열 때마다 바뀜) — 안 되면 `list_roblox_studios` 로 다시 확인 |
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
3. (2가 끝난 **뒤** 따로) `device_commit_files` 로 `C:\Users\a0106\Documents\DungeonAssets\tools\sync\ds_sync.rbxm` 에 덮어쓰기
4. 스튜디오가 플레이 중이면 멈춤
5. `open_cloud_invoke` PATCH `/assets/v1/assets/124865389449097` — body `{"request":"{\"assetId\":\"124865389449097\"}"}`, files `[{name:"fileContent", path:<3의 경로>, contentType:"model/x-rbxm"}]` → 18초 뒤 operation GET 으로 끝났는지
6. `insert_asset` assetId "124865389449097", assetName "ds_sync", assetType "Model", parentPath "game.ServerStorage"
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
- **지금 시험 캐릭터 = 전사**(loadout · gearset 3 sword, 방패 있음). 궁수로 되돌리려면 `/setjob Archer` → `/loadout` → `/gearset 3`
- 동작 구조(12-14 새벽~): 이동·점프·구르기·맞음 = 모두 같은 `Anims.common`(Movement/Idle) · 손에 든 무기 종류 → `Anims.hold`(팔만, Action) · 평타·스킬·감정표현 = Action2(AnimPlay 가 실을 때 정함). 새 동작은 `tools/anim/*.py` 로 짜고 **흰 방 6방향 영상 → 게임 화면 영상** 둘 다 본 뒤 보고

### 꼭 알아둘 것
- 플레이 중에는 편집 모델이 없음 → 고치려면 플레이를 멈춤(사용자 규칙 8).
- `execute_luau` 는 게임과 require 캐시가 따로(서버에서 `require` 하면 다른 사본 — `PlayerData.get` 이 nil) → 리모트·개발 명령·속성으로 확인.
- `screen_capture` 는 `capture_id` 가 필요하고 가끔 옛 화면이 옴(다시 찍기). 화면이 하얗게 나오면 PC 잠금·창 숨김 → 잠시 기다림.
- 몬스터 시험은 허수아비로(트롤 등은 AI가 때려서 방해).
- 시작 화면 START 가상 클릭이 안 먹으면 `GuiService.SelectedObject = START 버튼` 후 `Return`. 끝나면 nil.
- user_mouse_input 좌표 = GUI 좌표(스크린샷보다 y 약 −58). 가상 마우스로는 hover·끌기 시험 불가 → 사용자에게 부탁.
- 렌더 프레임은 스튜디오 창이 앞에 없으면 15로 묶임(게임 계산은 60).

---

## 4. 지금 상태와 다음 할 것

- 1~9단계 시스템(전직·스탯·정수·전투·던전 10층·장비·마을 시설·하드·멀티·PvP·거래·과금) **완료** — 남은 시스템 일은 친구 테스트뿐(STATUS 체크리스트 E)
- **지금 = 6.5-B 이펙트·애니메이션** — 어디까지는 `VFX_PLAN` 0장, 다음 순서는 1장:
  1~3 끝(무기 규격 · 진짜 화살 · 궁수 = 믹사모 동작 v2, 사용자 확인 대기) → 4. 도적 평타(믹사모 동작으로) → 6. 도적·궁수 스킬 → 7. 마법사 → … (공격도 믹사모로 — 12-14 사용자 결정)
- 그 뒤: 몬스터 3D(트리포 전 물어보기) · 소리 2차 · 던전 1~10층 그래픽 → 전체 효과 → 10 출시 준비

## 5. 아직 사용자 확인이 안 된 것 (12-05부터 남은 것)
- 재화 가치 다시 잡기: 마석 판매가·강화 개수·정수 지우기(영혼석 500 / 1,000만 골드) — 전부 임시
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

