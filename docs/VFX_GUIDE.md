# 이펙트·애니메이션 제작 규칙 (12-07 정리 — 모든 이펙트·애니메이션은 이 방식으로 일관되게)

> 이 문서가 기준. 바꾸려면 사용자 확인. 작업 전에 이 문서 → `docs/vendor/roblox-suite/roblox-vfx/SKILL.md` · `roblox-animation/SKILL.md` 순으로 읽는다.

## 0. 사용자 평가 기록
- 기본 공격(초승달 베기·별 모양 타격 불꽃·몬스터 번쩍)은 「생각보다 괜찮다」 → 유지
- 덩어리(공·네모)만으로 만든 폭발·바닥 고리·먼지는 「망했다」 → 다시 만든다
- **2차(12-11) 범용 74종**: 「생각보다 훨씬 좋게 나왔다」 → 단, 더 풍성하게 · 채도를 게임 분위기에 맞게 살짝 낮추기 · 광선이 어색함 → 3차에서 다듬기 (자세히: `docs/VFX_PLAN.md` 4번)
- 무엇을 어떤 순서로 만들지 · 차수별 제작 기록은 `docs/VFX_PLAN.md`
- 목표 예시: yorusdevs 「3D 에너지 파동」, Fa5our 「Claude로 애니 VFX」(영역 전개 등), goodgood3d 블렌더 스타일 이펙트

## 1. 기술 등급 — 등급마다 들어가는 것이 정해져 있다
| 등급 | 대상 | 넣는 것 |
|---|---|---|
| 가벼움 | 기본 공격·일반 스킬 | 애니메이션 + 궤적/베기 + 타격 불꽃 + 타격 정지 + 소리. 화면 연출 없음 |
| 중간 | 강한 스킬·정수 액티브 | 위 + 블렌더 3D 조각 이펙트(파동·불기둥 등) + 보조 효과(고리·먼지·불티) + 짧은 번쩍 |
| 큰 기술 | 궁극기급 정수·보스 패턴·계층군주 | 위 + **분위기 전환**(하늘·안개·색 보정) + **큰 3D 소품** + **바닥 마법진** + **기술 이름 글자 카드** + **카메라 연출** + 전용 소리 |
- 일반 스킬에 큰 기술 연출을 넣지 않는다(과하면 피곤함 — 다른 게임 댓글 「이펙트가 너무 많다」).

## 2. 모양 만드는 법 (블렌더 → 로블록스)
1. 블렌더에서 **단순한 3D 조각**(반구·원반·고리·길쭉한 불꽃 혀·화살촉)을 스크립트로 만든다. 같은 조각을 **모양만 다르게 3~4벌**.
2. 무늬는 블렌더에서 노이즈/보로노이를 **3단 색 띠로 끊어 그림으로 굽는다**(붓 자국 느낌). 그림 속에 조명·광택을 넣지 않는다.
3. FBX 한 파일로 묶어 `문서\DungeonAssets\vfx\`에 내보내고 Open Cloud로 올린다 → `ReplicatedStorage.VFX`에 둔다.
4. 로블록스에서 **조각을 2~4프레임마다 바꿔 끼워** 깜빡이게 하고(튕기지 않고 번쩍), 무늬는 흘리거나 플립북으로.
5. 주변에 보조 효과를 겹친다: 충격 고리 · 먼지 · 바람선 · 불티. **여러 겹이 품질을 만든다.**
6. 폭발·연기처럼 번지는 것은 **플립북**(블렌더에서 검은 배경·흰 배경으로 두 번 렌더 → 차이로 투명도 → 4×4 16프레임 시트, 1024×1024). OneShot 모드로 수명에 맞춤.

## 3. 색·빛·타이밍 (어기지 말 것)
- 색은 **3단 평면색**: 속(밝은 흰빛/노랑) → 본색 → 어두운 끝. 그라데이션으로 뭉개지 않는다.
- 빛은 **첫 프레임에 꽉 찼다가 뚝 끊긴다.** 서서히 사라지게 하지 않는다. 흰 Neon은 0.05초 안에 끊는다(마을·던전이 어두워 Bloom이 세서 화면이 하얗게 덮임 — 시험에서 확인).
- 한 번짜리 이펙트는 0.2~0.6초. 16프레임을 초당 20~30장.
- 게임 톤은 어둡다: 채도 높은 원색을 크게 깔지 않는다. 금색은 UI 금색(226,190,110) 계열.
- 속성 색 고정: 불 주황·붉음 / 얼음 하늘·흰 / 번개 연보라·흰 / 독 탁한 초록 / 어둠 보라·검정 / 신성 연노랑 / 대지 흙빛.

## 4. 타격감 묶음 (공격마다 같은 순서)
애니메이션 마커(`GetMarkerReachedSignal`) 시점에 한꺼번에: 이펙트 → 소리 → 타격 정지(0.04~0.08초) → 화면 흔들림 → 맞은 대상 번쩍·움찔. 이펙트가 애니메이션보다 먼저 나오면 안 된다.

## 5. 애니메이션
- 준비 동작 → 빠른 타격 → 회수(속도 차이를 크게). 포즈는 과장.
- 플레이어 R15: 걷기·대기·구르기는 영상→애니메이션(로블록스 Animation Capture, 영상은 직접 찍거나 AI 영상), 공격·스킬은 포즈를 직접 잡는다.
- 사람형 몬스터는 플레이어 동작을 같이 쓴다(Adaptive Animation). 네발·특이 몬스터는 트리포 리깅 + 동작(크레딧 쓰기 전 사용자에게 물어보기).
- 마커 이름 규칙: `Hit`(타격), `Fx:<이름>`(이펙트), `Sfx:<이름>`(소리), `Step`(발소리).

## 6. 성능 (모바일 필수)
- 이펙트는 클라이언트에서만 만든다(서버는 이벤트만 보냄 — 지금 구조 유지).
- 멀리 있는 이펙트는 줄이거나 끈다. 한 화면 파티클·부품 수에 상한.
- 텍스처는 적은 수의 시트를 여러 이펙트가 같이 쓴다. 미리 불러오기(PreloadAsync).

## 7. 진행 방식
- **하나를 끝까지 만들어 보여 주고 컨펌 → 그다음 넓힌다.** 한꺼번에 만들지 않는다.
- 작업 순서·끝낸 것·남은 것은 `docs/VFX_PLAN.md` 0번 표가 기준(12-11)
- 새 종류(불·얼음·번개·폭발)는 만들기 전에 예시를 보여 주고 방향 컨펌.
- 코드: `src/client/Vfx.luau`(이펙트), 에셋 만드는 블렌더 스크립트는 `tools/vfx_*.py`로 남긴다(다시 만들 수 있게).

## 7.5 참고 자료 3차 (12-10 사용자가 저장한 릴스 5개)
- **tataku_love(타타꾸센터, 한국어) — 블렌더 카메라·얼굴 키트**: 깃허브 `tatakuResourceCenter/tataku-shorts-factory/roblox-blender-cam-face`. 내용 확인함(설명서 + Luau 코드 4개, 실행 파일 없음, 다만 라이선스 표기 없음).
  - **로블록스 ↔ 블렌더 동작 왕복**: 블렌더 애드온 RBXMonkey + 스튜디오 플러그인 「RBXMonkey – Blender Animations」. 캐릭터를 .rbxm으로 저장 → 블렌더에서 다듬기 → Bake → 클립보드 → 스튜디오에 붙여 넣기. **애니메이션을 블렌더로 만들어 들여오는 길이 이것** (둘 다 사용자가 직접 설치해야 함, 블렌더 로그인 필요)
  - 애니메이션 요령: 키는 베지어(AUTO_CLAMPED, 직선 보간은 로봇 같음) · 머리·아래팔·손은 몸통보다 **2프레임 늦게**(오버랩) · 펀치는 허리 +30° 비틀기 · 달리기 예: 30fps 20프레임, 앞으로 11°, 다리 ±42°, 무릎 최대 100°, 팔 ±50°
  - 카메라: 흔들림 계산은 **한 곳에서만**(BindToRenderStep 두 개면 덜덜 떨림), 발 디딜 때 쿵 · 속도 비례 흔들림 · 숨쉬기 흔들림. 아바타 옷·액세서리는 블렌더로 못 내보냄 → 동작만 왕복
- **nochuhere_ — Claude + 블렌더로 그림 한 장 → 로우폴리 로블록스 모델**(부위별 색 바꾸기, FBX 하나). 스킬 무료(댓글로 링크 받는 방식). 댓글에 「사실 메시·트리포로 만든 것」이라는 의심도 있음
- **yorusdevs — 블렌더 vs 포마(Forma), 어느 쪽이 컨셉 그림에 더 가깝나** 비교
- **rigdirectors — 글이나 영상으로 로블록스 애니메이션 만드는 유료 AI 서비스**(R15·R6·커스텀 몸, 플러그인으로 스튜디오에 바로). 댓글에 「하루 토큰 2개」 → 무료는 매우 제한적인 듯, 가격 미확인
- **zemblo7 — AI로 만든 로블록스 장면**(9초, 설명 없음)
- 결론: 애니메이션은 ① 블렌더에서 직접 만들어 RBXMonkey로 들여오기(무료, 사용자 설치 2개 필요) ② rigdirectors 같은 유료 서비스 ③ 로블록스 Animation Capture(영상) 셋 중 고름

### 확인 결과 (12-10, 가격·라이선스 직접 확인)
- **RBXMonkey – Blender Animations**(스튜디오 플러그인, 크리에이터 상점 asset 16708835782, 제작 @CAUTlONED): **무료**, 「앞으로도 무료」 명시, 평점 93%(2천 표), 리뷰 263개, 2024-03 제작·2026-10-09 업데이트. 짝인 블렌더 애드온은 깃허브 `revate/Blender-Animations-Plugin`(GPL-3.0, 상업 게임에 써도 됨 — 플러그인 자체를 유료로 되팔지만 않으면). 블렌더 쪽에서 31337 포트로 서버를 켜고 스튜디오 플러그인의 「Blender Sync」로 연결 → 실시간 동기화 가능. 원조는 Den_S의 「Blender rig exporter/animation importer」(데브포럼 34729)
- **rigdirectors.com**: 구독 Mini $5(25크레딧)/Basic $9(50)/Starter $15(100, **커스텀 몸·괴물·자동 리깅은 여기부터**)/Creator $39(300)/Studio $79(750)/Enterprise $299(3,500), 연간 −20%, 크레딧 따로 사기 가능. 애니메이션 1개에 싼 모델 1~4크레딧(비싼 모델은 더). 실패는 무료, 남은 월 크레딧은 이월 안 됨, 14일 안에 이유 없이 철회 가능(쓴 만큼 빼고), 결과가 마음에 안 든다는 이유의 환불은 없음. 내보내기 플러그인·FBX·GLB·Luau 무제한. 영상 참고는 Basic부터. 무료 체험은 페이지에 없음
- **컴퓨터 상태(12-10 확인)**: 블렌더 MCP 애드온이 오래돼서 Claude가 블렌더에 연결 못 함(필요한 버전 19). 블렌더 5.3 사용 중

### 애니메이션 도구 설치 (12-11) — 방법 ①(Claude가 스튜디오에서 키프레임 코드로) + ②(블렌더 → RBXMonkey) 섞어서 쓰기로 사용자 결정
- **블렌더 애드온** `Roblox Animations Importer/Exporter` 2.5.1(깃허브 revate/Blender-Animations-Plugin, GPL-3.0) — Claude가 코드 확인 후 설치·켜기 완료. 확인한 것: 연결 서버는 내 컴퓨터 안(127.0.0.1:31337)에서만 열림, 바깥 통신은 로블록스 주소(로그인·메시 받기)뿐. 설치 파일 사본 `문서\DungeonAssets\tools\rbx_anim_v2.5.1.zip`
- **스튜디오 플러그인** RBXMonkey(16708835782)는 이미 설치돼 있었음 → Blender Sync 탭에서 31337 포트로 **연결 성공**
- 주의: 블렌더 애드온엔 「켤 때 서버 자동 시작」 설정이 없음 → 블렌더를 다시 켜면 서버를 다시 켜야 함(Claude가 작업 시작할 때 블렌더 MCP로 켬: `server.server.start_server(31337)`), 그다음 스튜디오 플러그인에서 Connect

## 8. 도구 상태 (12-07)
- 넣음: `docs/vendor/roblox-suite/`(이펙트·애니메이션 지침서, MIT, 문서뿐이라 안전)
- **안 넣음: animation-mcp**(ThatGuyTHD) — 훑어본 범위에선 악성 코드는 못 찾았지만 ① (정정 12-07) 기록은 2026-06-17부터 9번, 만든 사람 1명, 로브허브에 10-18 등록·「검증되지 않음」 표시 — 처음에 「이틀·커밋 1개」라고 한 건 최신 기록만 받아 본 Claude의 착오 ② 라이선스 파일 없음 ③ 파이썬 파일 384개라 전부 검토 못 함 ④ 설치 스크립트가 여러 AI 도구 설정 파일을 고치고 외부에서 내려받음 ⑤ 블렌더 안에서 코드를 실행함. 그리고 이 대화에서는 사용자 컴퓨터에 프로그램을 설치할 방법이 없음(사용자가 직접 설치해야 함). 쓰려면 사용자 결정.

## 8. 이펙트 2차 (12-11) — 범용 이펙트 묶음: 만든 것 · 쓰는 법 · 배운 것

### 8.1 파일
| 파일 | 역할 |
|---|---|
| `tools/vfx_textures.py` | 그림 37장 생성(numpy·cv2). `python3 tools/vfx_textures.py [이름…]` → `assets/vfx/*.png` + `_preview/`. 색은 굽지 않고 밝기 띠만(속 1.0 / 가운데 0.62 / 끝 0.3) |
| `tools/vfx_meshes.py` | 블렌더 스크립트. `build_all(fbx경로)` → 3D 조각 29개(`DS_VFX` 컬렉션) + FBX. 원본 `문서\DungeonAssets\vfx\ds_vfx_v1.fbx` |
| `src/shared/Config/VfxAssets.luau` | 그림 id·칸 수·재생 방식, 조각 묶음(sets), 조각 기준점(pivot) |
| `src/client/VfxKit.luau` | 엔진: 입자(emit) · 평면 그림(plane/floor/board) · 3D 조각(mesh/flicker/rise) · 번개 줄(bolt) · 불티/먼지/돌 |
| `src/client/VfxFx.luau` | 조합: 폭발·충격파·광선·벽·장판·부채꼴/직선 예고·탄·상태 표시 + 이름으로 부르는 74종(`Fx.named`, 목록 `Fx.order`) |
| `src/client/VfxShow.luau` | 시험장(`/vfx`) |
| `src/client/Vfx.luau` | 게임이 부르는 입구(기존 slash/hit/hurt 유지, 나머지는 Fx 로 넘김) |

에셋: 3D 조각 모델 `134714205858827` → `ReplicatedStorage.VFX.Meshes`(크기 1/100, Neon, 양면). 그림 id 는 `VfxAssets.tex`.

### 8.2 보는 법 (개발 명령)
- `/vfx all` 전부 차례로(이름표와 함께) · `/vfx <이름>` 하나 · `/vfx list` 이름 목록(출력 창) · `/vfx stop`
- `/vfxslow 4` 4배 느리게(1 = 원래 속도) — 모양을 자세히 볼 때

### 8.3 종류 (74종)
- **속성 폭발 11**: `explosion_` none · fire · ice · lightning · poison · dark · holy · earth · water · arcane · blood
- **바닥 충격파 8** `nova_…` · **바닥 예고→폭발 6** `zone_…` · **광선 5** `beam_…`
- **보스 예고 2**: `telegraph_cone`(부채꼴 60·90·120도) · `telegraph_line`(직선 띠)
- **날아가는 탄 8** `projectile_` fire · ice · poison · dark · holy · arcane · earth · water
- **기술 12**: fire_pillar · meteor · ice_line · lightning_strike · chain_lightning · poison_cloud · dark_void · holy_smite · earth_line · water_spout · tornado · ground_slam
- **근접·자기 11**: sword_wave · slash_arc · claw · shield · guard · buff · debuff · stun · charge · teleport · heal
- **상태 표시 8** `aura_` burn · poison · freeze · bleed · shock · bless · curse · haste
- **기타 3**: loot_beam(전리품 빛기둥) · spawn(등장) · portal(차원문)

### 8.4 게임에서 부르기
- 지금 있는 서버 이벤트(`burst`·`disc`·`beam`·`zone`)는 그대로 — 색으로 속성을 짐작해(`Fx.element`) 그 속성 모양으로 나온다. 정확히 하려면 이벤트에 `el = "fire"` 처럼 적는다. 직업 색(전사 빨강·마법사 파랑·궁수 초록·도적 보라)은 none/arcane/dark 로 남도록 짐작 범위를 좁게 잡았다.
- 새 이벤트(클라이언트 처리만 넣어 둠 — 서버에서 쓰기 시작하면 됨):
  - `{t="cone", pos, dir, r, deg, color, hold, dur}` 부채꼴 예고 · `{t="lane", a, b, w, color, hold, dur}` 직선 예고
  - `{t="proj", a, b, speed, color, el, r}` 날아가는 탄(닿으면 r 크기 폭발)
  - `{t="aura", who=플레이어|모델, kind, dur}` 상태 표시 · `{t="fx", name, pos, dir, arg}` 이름으로 부르기
- 클라이언트 코드에서는 `Vfx.play(name, pos, dir, arg)` · `Vfx.cone/lane/projectile/aura`.

### 8.5 배운 것 (다시 틀리지 말 것)
1. **입자 Size 는 반지름 격**이다(Size 4 → 폭 약 8칸). `Kit.emit` 은 `size` 를 지름(칸)으로 받아 0.5 를 곱한다.
2. **밝기 보정**: 흰색에 가까운 색에 Brightness 를 그대로 주면 하얗게 타 버린다 → `Kit.gain(색, 밝기)` 가 채도에 따라 줄인다.
3. **트윈 DelayTime 금지**: 같은 속성을 뒤에 또 움직이는 트윈을 `DelayTime` 으로 미리 걸면 앞 트윈이 지워진다(솟았다 가라앉는 가시가 안 솟음) → `Kit.tween` 은 delay 를 `task.delay` 로 처리.
4. **바닥에 붙은 폭발 그림이 바닥에 반듯하게 잘린다**(카메라를 보는 그림의 아래 절반이 땅속) → `Fx.explosion` 이 중심을 0.75r 띄우고 `Kit.ZBIAS` 로 카메라 쪽으로 당긴다.
5. **Beam 그림은 세로가 길이 방향**이다(가로로 구우면 토막 나 보임). 길이 방향 투명도 곡선은 `Segments` 수만큼만 따라간다(1 이면 처음→끝 직선이라 기둥 전체가 반투명).
6. **윗면 SurfaceGui 의 그림 위쪽 = 부품의 −X**. `Kit.plane` 이 90도 돌려 「그림 위쪽 = cf 의 +Z」로 맞춘다. 판을 직접 옮길 땐 `Kit.planeCF`.
7. **Neon 보라는 분홍 공처럼 뜬다** — 어두운 것(검은 구·검은 가시)은 SmoothPlastic 으로.
8. splat·smoke_b 처럼 칸을 다 채우지 않는 그림은 다른 그림보다 크게 적어야 같은 크기로 보인다.
9. 시험 요령: `screen_capture` 는 카메라를 Custom 으로 되돌린다 → RenderStep(Last)에서 매 프레임 카메라를 덮어쓰고, 같은 이펙트를 시간차로 4개 나란히 틀어 한 장에 진행 과정을 찍는다. 입자·SurfaceGui 는 편집 모드 캡처에 잘 안 나온다(플레이로 확인).
10. 스크립트 올리기: `tools`(repo 밖 `/home/claude/tools/mkrbxm.py`)로 rbxm 묶음 → Open Cloud 로 모델 `124865389449097` 갱신 → `insert_asset` → 제자리에 Source 반영 → 해시 대조. (`.rbxmx` 는 올릴 수 없음)

### 8.6 남은 것
- 서버 스킬·몬스터 공격에 `el`·새 이벤트 연결(지금은 색 짐작) — 보스 패턴에 cone/lane, 원거리 스킬에 proj, 상태 이상에 aura
- 소리 묶음(이펙트마다 소리) · 화면 흔들림 연결 · 큰 기술용 분위기 전환/글자 카드(§1 큰 기술 등급)
- 대장간 강화 연출(창 안 고품질 연출 — 12-11 방향 확정, 아직 안 만듦)
- 모바일 성능 실측(지금은 거리 110칸 밖·「효과 줄이기」 설정에서 연기·부스러기 생략)

### 8.7 3차 다듬기 (12-11 밤) — 새로 생긴 규칙
- **전체 톤은 엔진이 입힌다**: 이펙트를 만들 때는 원래 색(Fx.COLORS · 직업 색)을 그대로 넘긴다. `VfxKit.TONE`(sat · val · bright)이 가장 아래 재료에서 한 번 눌러 준다. Beam · Trail 처럼 엔진을 안 거치고 직접 만드는 것은 `Kit.tone(color)` · `Kit.TONE.bright` 를 직접 곱한다
- **광선**: 한 장을 늘여 쓰는 그림은 `ribbon(..., { stretch = true })`. `beam_cap` 은 그림 아래 = 시작 쪽(짧게 모임), 위 = 끝 쪽(길게 모임) → 붙임점을 (a1, a0) 순서로 준다. 굵기는 값이 바뀔 때만 다시 넣는다(매 프레임 넣으면 흐릿해짐)
- **머리·심은 흰색으로 두지 않는다**: 흰빛에 가까운 Neon·밝은 glow 는 Bloom 에 타서 속성 색이 사라진다 → 탄 머리 `Kit.hot(color, 0.3)` 이하, glow 밝기 1.3 이하
- **도는 입자 뿌리개**: `Kit.emit` 에 rate·dur 를 주면 돌려받는 holder 를 `Kit.run` 안에서 옮기면 지나간 자리에 꼬리가 남는다(회오리). 주변 조명이 색을 바꾸면 `li` 를 0.05 로
- **무기 잔상**(`AnimPlay.trail`): 칼날 바깥쪽 절반 · 그림 `trail`(왼쪽 = 칼끝 = 첫 붙임점) · Stretch · 수명 0.2초. 도는 동작은 `trailAt` 으로 내려칠 때만 켠다
- **스크립트 순서 실수 잡기**: `python3 /home/claude/tools/scope_check.py <파일>` — 최상위 local 을 정의보다 앞에서 부르는 곳을 찾는다(저장소 `tools/scope_check.py` 에도 둠)
- **제목 화면 넘기기(시험용)**: 플레이 시작 뒤 클라이언트에서 `PlayerGui.TitleScreen:SetAttribute("DevSkip", true)` — 단, 불러오는 화면(ReplicatedFirst)이 사라진 **뒤에** 해야 한다. 너무 일찍 넘기면 불러오는 화면이 「제목 화면이 뜨길」 20초 동안 기다린다(시험 도구 탓, 게임 버그 아님). 연달아 플레이를 껐다 켜면 저장소 대기로 데이터가 늦게 오기도 한다

### 8.8 공통 동작 (12-11 밤, 3단계) — 규칙
- 기본 Animate 는 끈다. 대기·이동·공중·앉기·쓰러짐은 `client/Locomotion.luau` 가 상태를 보고 튼다(우선순위: 대기 Idle < 이동 Movement < 공격·맞음 Action < 구르기·쓰러짐 Action2)
- 새 반복 동작은 `Body(loop=True, full=True)` 로, 끝 프레임 = 첫 프레임. 걷기류는 `loco()` 의 숫자(보폭 A · 높이 H · 디딤 비율 · 숙임)를 고쳐 네 벌을 한꺼번에 다시 뽑는다 → 8개 다시 올리고 `Config/Anims.common` 의 id 교체
- 몸이 뒤집히는 동작은 `b.local = True` + 「가장 낮은 곳 재서 골반 올리기」(common.py roll 참고)
- 시험: 플레이 중 `_G` 도구를 쓸 때 **끝나면 연결을 반드시 끊는다**(Heartbeat 로 `hum:Move` 를 부르던 시험 코드가 남아 방향 판정이 전부 「앞」으로 나왔다)
- `execute_luau` 로 서버 모듈을 require 하면 **다른 사본**이라 PlayerData 가 비어 있다 → 서버 상태는 개발 명령(`/stats` 등)으로 본다

### 8.9 직업 스킬 연출 틀 (12-11 밤, 4단계) — 새 스킬을 붙이는 순서
1. 동작: `tools/anim/<직업>_skills.py` 에 `Body` 로 적기(그 자리에서 하는 건 `full=True`, 걸으면서 쓰는 건 `legs=False` 상체만) → 올리고 `Config/Anims.skill[스킬id] = { id, at(타격 시점) }`
2. 서버 `Skills.luau`: `api.fx({ t = "cast", id = 스킬id, who = ctx.player, pos, dir, … })` 하나만 보낸다. 무거운 한 방은 `task.delay(at, …)` 로 피해 시점을 동작에 맞춘다
3. 클라이언트 `SkillFx.luau`: `H.스킬id = function(e, mine, ch, root)` — `if mine then AnimPlay.skill(id) end` → `Kit.after(at(id), function() … 이펙트·소리·흔들림 end)`
4. 옆에서 봐도 보여야 하는 것은 평면 그림 한 장에 기대지 않는다(굵은 띠·3D 조각·입자와 같이)
5. 시험: 서버에서 `Remotes.CombatEvent:FireClient(player, { t = "cast", id = …, who = player, pos = …, dir = … })` 로 이벤트만 쏴 볼 수 있다(스킬을 안 배웠어도)
