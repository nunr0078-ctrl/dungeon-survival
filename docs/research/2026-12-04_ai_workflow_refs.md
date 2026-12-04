# 참고 영상 분석 (12-04, 사용자 제공)

※ 인스타는 로그인 벽 때문에 캡션·썸네일만, 유튜브는 제목·설명·챕터만 확인(자막은 차단됨).

## 1. YorusDevs — "This NEW AI is CRAZY for character ANIMATIONS (ROBLOX OR AAA)" (2026-12-03)
- 영상(클립·유튜브·AI 생성 영상)을 Roblox R15/R6 애니메이션으로 바꾸는 흐름.
- 도구: RGB MoCap (github.com/toyxyz/toyxyz_RGBMocap) — 윈도우용 무료(MIT), 로컬 AI 처리. NVIDIA GPU 필요, 모델 파일 포함 약 68GB. 모델: ExMR / FlowHMR / GVHMR(손가락 추적 옵션). FBX/BVH 내보내기.
- 챕터: 설치 → 모델 선택 → 알맞은 영상 고르기 → 캡처 → 키프레임 코치(정리) → R6 문제 → 결과 → Kling AI로 원하는 동작 영상 직접 만들기.
- 작성자 스킬 모음: github.com/yorusd1/yoruskills ("Video to Roblox mocap" + keyframe-coach).
- 비슷한 대안: MocapGen(웹, R15 전용), NoCapMocap + Motion Lab(스튜디오 플러그인, 글/영상 → R15).

## 2. yorusdevs 릴스 — "how my ai makes the vfx for my roblox game in unreal engine"
- 언리얼에서 AI로 이펙트를 만들어 로블록스로 가져옴(플립북/스프라이트시트 방식으로 추정).
- 일반적 흐름: AI 영상으로 검은 배경 위 이펙트 생성 → 프레임을 격자 한 장(1024)으로 묶음 → 로블록스 ParticleEmitter Flipbook으로 재생.

## 3. Ropilot AI 릴스 4개
- 알 굴리기 시스템+VFX+애니메이션 / 스스로 지어지는 다리 / 건물+애니메이션 / 글리치 능력.
- Ropilot = 스튜디오 안에서 코드 작성·적용·플레이테스트까지 하는 AI 코딩 에이전트(우리가 쓰는 Studio MCP 방식과 같은 계열).

## 4. "Roblox + Claude" — 게임 Anime Card Hunter
- 클로드로 로블록스 게임 제작 사례.

# 이펙트(VFX) 제작 방법 조사 (12-04)

## 로블록스 쪽 제약
- ParticleEmitter 플립북: 정사각형·2의 거듭제곱(최대 1024×1024), 배치 2×2 / 4×4 / 8×8 (+ 클라이언트 베타 Custom: 열·행 1~64 따로 지정). 8×8이면 한 칸 128px, 64프레임. 재생 최대 30fps.
- Beam·Trail(무기 궤적), 메쉬 VFX(블렌더에서 만든 베기 원호 메쉬 + 텍스처 스크롤), 화면 효과(카메라 흔들림·ColorCorrection·Blur), 사운드.

## AI로 이펙트 텍스처 만들기
1. 영상 → 스프라이트시트: 이미지→영상 AI(Kling, Seedance 등)로 검은 배경 위 이펙트 영상 생성 → FFmpeg로 프레임을 8×8 격자 1장으로 → 로블록스 플립북(LightEmission=1이면 검은 배경 사라짐). 첫·끝 프레임 지정되는 모델이 유리(끝 프레임=사라지는 모습).
2. 이미지 AI로 정지 텍스처(베기 원호, 균열, 룬 원, 연기 덩어리) → Beam/메쉬/파티클 텍스처.
3. 블렌더로 직접 렌더(불·연기 시뮬, 충격파 링) → 플립북. 무료, 완전 제어.
4. 로블록스 Studio 자체 AI(generate_texture / generate_material) — Studio MCP로 호출 가능.

## 스튜디오 플러그인(사람이 다듬을 때)
- VFX Editor(무료, GitHub) — 파티클/빔/트레일 편집 통합.
- Arc(무료) — 캐릭터 애니처럼 키프레임으로 VFX 타이밍.
- Effect Designer Suite(무료), VFX Suite(유료), VFX Forge(유료: 메쉬 VFX·데칼/빔 플립북·베지어·번개).
- 플립북 200~480개 들어있는 무료 라이브러리 플러그인도 있음.

## 우리 게임 적용 우선순위(제안)
- 바바리안 기본 공격: 무기 Trail + 베기 원호 메쉬 + 타격 스파크 플립북 + 짧은 화면 흔들림/히트스톱.
- 정수 흡수 연출, 포탈 소용돌이, 마석 획득 반짝임, 스킬별 이펙트.

# VFX 2차 조사 — 퀄리티 끌어올리는 기법 (국내외)

## A. 타격감(손맛) — 이펙트보다 먼저
- 히트스톱: 맞는 순간 공격자·피격자 1~6프레임 정지 + 정지 중 미세 떨림 + 기술별 배율. 대검 종베기 묵직함 = 히트스톱·후딜 길이·카메라 흔들림 감쇠.
- 동기화: VFX·SFX·UI·카메라가 같은 프레임에 터져야 "한 사건".
- 카메라 흔들림: 랜덤보다 곡선(∞자 Lemniscate)으로 움직이면 고급스러움(국내 인디 개발 일지).
- 타격음은 여러 겹 레이어.
- 로블록스 모듈: MotionFX(카메라 흔들림·FOV 킥·블러·색·비네트·소리·오버레이를 한 효과로 묶음, 클라이언트 전용).

## B. 애니 연출(임팩트 프레임)
- 임팩트 프레임: 한순간 화면 흑백/반전 + 집중선. 로블록스 구현 = ColorCorrection + Highlight(캐릭터·이펙트만 반대색) 조합, 또는 손그림 프레임을 화면 ImageLabel로 재생. 오픈소스 Impactframe 모듈 있음.
- 슬로모션(MoonScale), 크로매틱 수차(ViewportFrame).

## C. 지형 반응
- 크레이터/파편 모듈(TSB 스타일): 바닥 레이캐스트로 바닥 색·재질을 따라하는 돌 조각 링, PartCache로 성능. 베지어 궤적 파편+먼지+소리(Bezier Debris). 
- 바바리안 내려찍기·도약 착지에 딱 맞음.

## D. 이펙트 텍스처 제작 도구
- EmberGen(JangaFX): 실시간 불·연기·폭발 시뮬 → 플립북 바로 출력(유료, 무료 체험). 업계 200+ 스튜디오 사용.
- Effekseer + effekseer-vfx-skill(MIT): v0.3부터 이미지→영상 AI 클립을 플립북으로(Godot/Unity용이지만 플립북 시트는 로블록스에도 사용 가능).
- 블렌더 렌더, AI 영상(Kling/Seedance, 첫·끝 프레임 지정), AI 이미지.

## E. 스튜디오 내 고급 요소
- Lightning Beams(절차적 번개, 오픈소스 인기), Electric Arcs.
- EditableMesh/EditableImage: 런타임 메쉬·텍스처 생성(동적 균열, 소용돌이 등). 퍼블리시 가능(클라이언트 베타). 실시간 버텍스 셰이더식 변형은 비추 — CFrame/스킨드 메쉬가 낫다는 로블록스 직원 답변.
- 로블록스 인기 배틀그라운드(JJS, TSB) 스타일: 메쉬 원호 + 파티클 + 바람 링 + 아우라 + 지형 파편 + 임팩트 프레임 + 사운드를 겹겹이.

## F. 국내 자료
- gamefx.co.kr "로블록스를 사용한 이펙트 제작 예제들", 네이버 카페 unrealfx(메쉬 활용 이펙트 강좌), 위키독스 타격감 연출서(히트스톱 = 멈춤+떨림+배율).

# EmberGen 첫 시안 (12-04, 체험 30일 시작)
- 프리셋 Artillery Explosion 1 → Render 노드 Export: Flipbook 1024×1024, 8×8(64프레임), PNG(RGBA, 투명 배경) → `문서\DungeonAssets\vfx\`.
- 로블록스 이미지 139250130802460. 시험대: workspace.VFX_Tests.SlamDust (0,0.5,70), ParticleEmitter Grid8x8 OneShot, 수명 2.1초, 크기 22, 끝 25% 페이드.
- 조작 요령: EmberGen 노드 그래프는 일반 클릭이 안 먹고 mouse_down/up 분리 + 마우스 이동을 넣어야 반응. 휠 줌 안 됨 → Ctrl+A 후 노드 끌어서 화면 이동.
- 개선점: 첫 프레임들 물체가 작음(카메라 더 당기기), 끝이 안 사라짐(시뮬 길이 늘려 흩어지게 or 로블록스에서 페이드), 불꽃 비중이 커서 "흙먼지"보다 "폭발" — 흙먼지용은 불(온도) 끄고 연기만.
