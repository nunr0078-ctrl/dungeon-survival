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
