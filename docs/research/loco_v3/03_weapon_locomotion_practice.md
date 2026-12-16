# 03. 무기 든 이동 · 뒤에서 보이는 것 · 시작/정지 · 사이클 · 아이들 · 코드 베이크 함정 — 실무 조사 (2차)

- 조사일: 2026-12-14 · 방법: 웹 검색 + 원문 열람(영어권 실무자 글, 엔진 문서, 공개 소스 코드)
- 대상: 로블록스 R15(관절 15개, 블록형) · 키 포즈에서 코드로 굽는 동작 · 카메라는 캐릭터 뒤·위
- 1차 조사(블렌드 스페이스, 모션 매칭, 관성 보간, 걷기 키 포즈, 오버랩 일반론)는 반복하지 않는다. 여기서는 **바로 구현할 수 있는 수치와 구조**만 모았다.

## 표기 규칙

- 각 주장 끝에 출처 URL. 원문을 풀어 썼고 인용은 하지 않았다.
- **[추론]** = 출처에 없는, 내가 출처들을 엮어 끌어낸 판단. **[추정]** = 내가 어림한 숫자(출처 없음, 눈으로 맞춰야 함).
- 프레임 수는 따로 말이 없으면 30fps 기준. 24fps 출처는 환산값에 [추정]을 붙였다.
- 열지 못했거나 내용이 없던 출처는 맨 끝 G장에 모았다.

---

## A. 무기를 든 채 이동 — 출시작들이 쓰는 세 가지 방식

### A-1. 방식 비교

| 방식 | 무엇을 만드나 | 쓰는 곳(출처) | 장단 |
|---|---|---|---|
| ① 무기별 전체 세트 | 무기 종류마다 아이들·이동·시작/정지·회전을 따로 | Lyra: 무기마다 자식 애님 블루프린트를 두고 동작과 변수를 무기별로 끼움(예: ABP_PistolAnimLayers) https://dev.epicgames.com/documentation/unreal-engine/animation-in-lyra-sample-game-in-unreal-engine · 유니티 포럼의 RPG 구성 권고도 무기별 하위 상태 기계 https://discussions.unity.com/t/whats-the-correct-arrangement-of-animator-layers-for-a-typical-rpg-character/572689 | 품질 최고, 양이 무기 수만큼 곱해짐. TPS 한 무기 종류에 80~150클립이라는 어림도 있음 https://mocaponline.com/blogs/mocap-news/third-person-shooter-animation-guide |
| ② 기본 이동 + 상체 오버레이 포즈 + 「기본 이동의 흔들림」을 덧셈으로 되돌림 | 무기별 **정지 포즈 1장**(+ 부위별 가중치 값) | ALS v4 오버레이 상태, GASP용 동적 덧셈 오버레이 | 포즈 1장으로 무기 추가. 가중치를 잘못 잡으면 팔이 굳거나 무기가 흔들림 |
| ③ 정지 포즈 마스크 + 손의 움직임 델타만 복사 | 무기별 정지 포즈 + 스케일 값 몇 개 | 포트나이트 챕터 5 이후(Copy Motion 노드) | 수백 종 아이템을 런타임 절차로 처리. 값은 눈으로 튜닝 |

- 포트나이트는 원래 아이템마다 덧셈 애니메이션을 손으로 만들었으나, 수백 종을 시즌 일정 안에 만들 수 없고 메모리 한계도 있어 ③으로 갈아탔다고 한다(GDC 2024 발표의 요약 페이지 — AI 생성 요약이라 세부는 틀릴 수 있음) https://videohighlight.com/v/u9Z8CK561_Y
- 호라이즌 제로 던: 하체 걷기/달리기 위에 상체 「하위 상태」 레이어를 얹음(적 근처에서 어깨를 올리고 두리번, 자동 발도, 부상). 활은 달릴 때는 왼손을 따라가고, 조준 때는 반대로 손이 활을 따라가도록 리그를 전환 https://80.lv/articles/animation-details-in-character-movements/
- 유니티 포럼의 경고: 팔만 마스크하면 어색하다. 양손 무기는 걸을 때 상체 전체가 같이 흔들려야 하므로 상체 전체를 무기용으로 움직여야 하고, 활 정도만 팔 마스크로 넘어갈 수 있다 https://discussions.unity.com/t/whats-the-correct-arrangement-of-animator-layers-for-a-typical-rpg-character/572689

### A-2. 언리얼 「Layered blend per bone」 — 공식 문서에 있는 숫자

- 공식 예제 설정: 가지 필터 뼈 `spine_01`, Blend Depth `1`, Mesh Space Rotation Blend 켬. 기본 포즈는 이동 캐시, 덮는 포즈는 UpperBody 슬롯 https://dev.epicgames.com/documentation/unreal-engine/using-layered-animations-in-unreal-engine
- **Blend Depth의 뜻(공식)**: 양수면 지정 뼈에서 자식 쪽으로 가중치가 서서히 올라간다. 깊이 2면 지정 뼈가 0.5, 바로 아래 자식이 1. 0이면 지정 뼈부터 전부 1. 음수면 그 가지에서 덮는 포즈를 끄고 기본 포즈를 쓴다 https://dev.epicgames.com/documentation/unreal-engine/animation-blueprint-blend-nodes-in-unreal-engine
- 포럼의 소스 코드 해석: 뼈 하나 내려갈 때마다 1/깊이만큼 가중치가 늘고 1에서 멈춤. 깊이 4면 0.25씩 → 네 번째 뼈에서 100% (마지막 문장은 그 식에서 나오는 계산) https://forums.unrealengine.com/t/documentation-how-to-use-blend-depth-in-layered-blend-per-bone-node/339150
- **Mesh Space Rotation Blend**: 회전 블렌드를 메시(캐릭터) 공간에서 할지 부모 기준(로컬) 공간에서 할지 고르는 옵션. 공식 문서는 정의만 줌 https://dev.epicgames.com/documentation/unreal-engine/animation-blueprint-blend-nodes-in-unreal-engine
  - [추론] 메시 공간 = 덮는 포즈의 팔·무기 방향이 **캐릭터 기준으로 고정**된다(아래 척추가 달리기로 비틀려도 방패 면, 창끝은 그대로). 로컬 공간 = 팔이 **몸통에 붙어 같이 돈다**(몸이 비틀리면 무기도 같이 흔들림). 겨누는 것은 메시 공간, 늘어뜨려 든 것은 로컬 공간이 맞다.
- Blend Mask를 쓰면 뼈마다 가중치를 직접 지정할 수 있다. Lyra의 상/하체 분리도 이 노드 + 블렌드 마스크 https://dev.epicgames.com/documentation/unreal-engine/animation-in-lyra-sample-game-in-unreal-engine
- 실전 함정(포럼): `spine_02`에서 갈랐는데 머리와 팔이 엉뚱한 방향 → 원인은 덮는 동작의 **골반 회전이 아이들과 달랐던 것**. 상체 전용 동작은 골반 회전을 기본 포즈와 같게 잠가야 한다 https://forums.unrealengine.com/t/layered-blend-per-bone-rotation-issues/1033630
- 검 공격 + 이동 결합 포럼 결론: 블렌드 설정만으로는 한계가 있고, **골반 움직임이 작은 이동용 공격을 따로** 만드는 편이 가장 실용적 https://forums.unrealengine.com/t/combining-movement-with-sword-animation/1384244
- 가중치가 0/1일 필요는 없다는 예: 전력 질주 중 이동 0.3 / 무기 레이어 0.7, 투척 순간에는 상체 가중치를 1 가까이 올렸다 내림 https://mocaponline.com/blogs/mocap-news/third-person-shooter-animation-guide

### A-3. ALS v4 — 오버레이 포즈가 켜져도 팔이 살아 있는 구조 (공개 C++ 소스로 확인)

소스: https://github.com/dyanikoglu/ALS-Community/blob/main/Source/ALSV4_CPP/Private/Character/Animation/ALSCharacterAnimInstance.cpp (`UpdateLayerValues`) · 구조체: https://github.com/dyanikoglu/ALS-Community/blob/main/Source/ALSV4_CPP/Public/Library/ALSAnimationStructLibrary.h

1. **세 가지 재료**: 기본 레이어(무기 없는 이동), 기본 포즈(서기 `BasePose_N` / 웅크리기 `BasePose_CLF`), 오버레이 포즈(무기별 정지 포즈).
2. **동적 덧셈 만들기**: 「기본 레이어 − 기본 포즈」를 매 프레임 덧셈 포즈로 만든다. 메시 공간판과 로컬 공간판 두 벌을 만들고 부위마다 하나를 고른다(ALS 분석 글) https://www.bilibili.com/read/cv9226463
3. **부위별 레이어**: 다리, 골반, 척추, 머리, 왼팔, 오른팔 + 손 전용 레이어. 손 레이어는 팔의 덧셈 흔들림이 손가락과 무기 IK 뼈에 번지지 않게 막는 용도 https://www.bilibili.com/read/cv9226463
4. **오버레이 포즈 안에 커브로 값을 심는다**(소스에서 읽는 이름):
   - `Layering_Spine_Add`, `Layering_Head_Add`, `Layering_Arm_L_Add`, `Layering_Arm_R_Add` — 오버레이 포즈 위에 **기본 이동의 흔들림을 얼마나 되돌려 얹을지**(부위별 덧셈 양).
   - `Layering_Arm_L` / `Layering_Arm_R` — 그 팔을 오버레이가 차지하는 정도. 손 IK 가중치 = `Enable_HandIK_L` × `Layering_Arm_L` 로 묶여 있어, 팔을 오버레이가 잡고 있을 때만 손 IK가 켜진다.
   - `Layering_Arm_L_LS` / `_R_LS` — 팔을 로컬 공간으로 섞을지. 메시 공간 가중치 = 1 − floor(LS값), 즉 **LS 커브가 완전히 1일 때만 로컬, 그 밖에는 메시 공간**.
   - `Layering_Hand_L` / `_R` — 손 덮어쓰기 가중치.
   - `Mask_AimOffset` — 조준 오프셋을 끄는 마스크(조준 오프셋 가중치 = 1 − 마스크).
5. 커브로 레이어를 끄면 그 부위는 기본 레이어가 그대로 나오고, 켜면 오버레이 포즈에 덧셈 포즈가 섞여 나온다 https://www.bilibili.com/read/cv9226463
6. 몽타주가 오버레이를 일시적으로 누를 때는 「Layering Override」 슬롯 + 커브 슬롯으로 처리 https://www.bilibili.com/read/cv9226463

- **무기별 실제 커브 값(소총 포즈의 Spine_Add가 몇인지 등)은 바이너리 포즈 에셋 안에 있어 글로 확인하지 못했다.** 대신 같은 구조를 쓰는 GASP용 오버레이 플러그인 문서의 권장값이 아래 A-4.

### A-4. 문서에 적힌 부위별 가중치 (GASP 동적 덧셈 오버레이 문서)

출처: https://unreal-devop.gitbook.io/gasp-dynamicadditiveoverlay/basics/gasp-dao-1.44/editor-1/editor-4/primary-data-asset-creation/pda_overlaylayering

| 레이어 | 겨누지 않을 때 | 겨눌 때 | 비고 |
|---|---|---|---|
| 팔 본 포즈(메시 공간 회전 블렌드) | 0.0 (처리 안 함) | 1.0 | 겨눌 때만 팔 방향을 캐릭터 기준으로 고정 |
| 팔 2차 움직임(이동의 팔 흔들림) | 로컬 공간 0.5 권장 | 0.0 | 겨눌 때 켜면 총구가 흔들림 |
| 상체 2차 움직임(이동의 상체 흔들림, 메시 공간) | 0.5 안팎까지 높게 | 0.15 이하(양손 소총은 특히) | 이동의 생동감을 포즈 위로 옮기는 층 |
| 척추 | 부분 오버레이 0.5, 0.75 예시 | — | 팔이 굳어 보이면: 척추·팔 모두 오버레이 후 상체 2차 움직임을 로컬로 0.1~0.3 살짝 |
| 머리 | — | 소총에 머리가 가까우면 오버레이로 굳힘 | |
| 다리 | 건드리지 않음 | | 움직이는 동작에서 다리를 덮으면 방향이 어긋남 |
| 골반 | 포즈의 낮춘 골반을 넘길 때만 | | 그 포즈에서 발이 땅에 닿아 있어야 다리가 안 잠김 |

- 같은 문서군: 손 IK는 **덧셈이 만든 어긋남을 고치는 용도**로만 쓴다. 덧셈을 얹으면 한 손이 다른 손 기준 위치에서 밀리므로, 가상 뼈를 기준점으로 삼아 보조 손을 무기 손 기준 자리로 되돌린다 https://unreal-devop.gitbook.io/gasp-dynamicadditiveoverlay/basics/gasp-dao-1.52/base-features
- Lyra에서도 왼손 IK는 조준 오프셋 같은 덧셈이 손을 그립에서 떼어 놓는 것을 막는 용도로 이해되고 있고, 오른손 IK는 Lyra 본편에서는 직접 쓰지 않고 체형이 다른 메시로 옮길 때를 위한 준비라고 에픽 직원이 답함 https://forums.unrealengine.com/t/whats-the-purpose-of-right-hand-ik-in-lyra/2743139
- 유니티 쪽 유사 시스템도 층마다 세 값(기본 가중치, 덧셈 가중치, 로컬 가중치)을 오버레이 클립의 커브로 들고 다니고, 로컬 가중치는 손가락·발가락과 가끔 팔에 쓴다 https://kinemation.gitbook.io/character-animation-system-docs/character-animation-system/layered-blending

### A-5. Lyra — 상체를 따로 굴리는 방법

- 이동 동작은 대부분 전신이고, 사격·재장전 같은 상체 동작을 「Upperbody/lowerbody split」 주석 아래의 Layered blend per bone + 블렌드 마스크로 얹는다 https://dev.epicgames.com/documentation/unreal-engine/animation-in-lyra-sample-game-in-unreal-engine
- 포럼 설명(검증된 답은 아님): 재장전은 UpperBody 슬롯(뼈별 블렌드)과 UpperBodyAdditive 슬롯(덧셈 경로) 양쪽으로 흐른다. 이름과 달리 덧셈 슬롯의 실제 효과는 **다리 쪽 디테일을 더하는 것**이고, 상체 부분은 UpperBody 슬롯이 덮는다. 땅에서는 그 덧셈 다리 디테일이 섞이고 공중에서는 상체 동작만 나온다. 사격은 FullBodyAdditivePreAim 슬롯 사용 https://forums.unrealengine.com/t/understanding-lyras-upper-body-and-lower-body-split/2365966
- 조준 오프셋은 FullBody_Aiming 레이어에서 루트 요 오프셋 값을 받아 쓴다 https://dev.epicgames.com/documentation/unreal-engine/animation-in-lyra-sample-game-in-unreal-engine
- Lyra 애님 그래프 내부의 정확한 뼈별 가중치는 문서에 없고 에셋을 열어야 보인다(확인 못 함).

### A-6. 포트나이트의 Copy Motion — 정지 포즈 위에 팔 펌핑을 되살리는 법

출처(에픽 직원 답변 포함 포럼 글): https://forums.unrealengine.com/t/understanding-copy-motion/2650454

- 원리: 기본 이동 포즈에서 **원본 뼈(보통 오른손 IK 뼈)가 정지 아이들 기준에서 얼마나 움직였는지**를 재고, 그 차이를 고른 뼈(무기나 가상 뼈)에 델타로 얹는다. 정지 무기 포즈를 마스크로 덮으면서 잃은 팔 펌핑이 되돌아온다. 그 결과를 IK가 받아 팔을 움직인다.
- 조절값: 재는 공간/얹는 공간(글쓴이 해석으로는 위쪽 척추에서 재고 골반 근처에 얹음 — 에픽 확인은 아님), 이동/회전 스케일은 **흔히 0.1 또는 0.2**, 과거 포즈를 읽는 지연(무기에 무게감), 양손 무기용 회전 중심 이동, 팔꿈치 비틀림을 IK에 넘기는 커브.
- 에픽 답: 믿을 만한 기본값은 없고 아티스트가 실행 중에 눈으로 맞춘다.
- 덧셈을 직접 만들 때의 함정(포트나이트식 덧셈 상체를 흉내 내던 개발자 글): 무기 기본 포즈를 기준으로 달리기 덧셈을 만들었더니 중간부터 척추가 조금씩 다른 방향으로 돌고 오차가 사슬 아래로 커졌다. 마스크가 골반 위를 잘라 척추가 골반 회전을 물려받지 못한 탓으로 의심 https://forums.unrealengine.com/t/fortnites-additive-upperbody/122082
- 블렌드 스페이스를 통째로 덧셈으로 돌리면 메시가 망가졌고, **일반 동작들을 각각 덧셈으로 바꾼 뒤 블렌드 스페이스를 만드는** 순서로 해결 https://forums.unrealengine.com/t/additive-locomotion/135885

### A-7. R15 + 코드 베이크에 옮기는 안 [추론]

R15는 척추가 사실상 2마디(LowerTorso, Waist→UpperTorso)와 Neck뿐이라 언리얼의 「spine_01~03에 걸친 완만한 경사」를 그대로 쓸 수 없다. 대신 굽는 단계에서 식으로 처리한다.

```
최종(관절 j, 위상 φ) = 오버레이포즈(j) ∘ ( k_j × [ 기본달리기(j, φ) − 기본기준포즈(j) ] )
```

- 기본기준포즈 = 달리기 한 주기의 평균 포즈(또는 무기 없는 아이들). ALS의 「기본 레이어 − 기본 포즈」, 포트나이트의 「정지 아이들 기준 델타」와 같은 생각.
- 골반·다리는 항상 기본 달리기 그대로(k=1, 오버레이 0). A-2 포럼 교훈대로 **오버레이 포즈의 골반 회전은 기본과 같게**.
- 팔은 부모 기준(로컬)과 캐릭터 기준(메시) 두 방식 중 무기별로 고른다. 메시 공간으로 가려면 UpperTorso 회전의 역을 어깨에 곱해 상쇄.
- 양손이 한 물건을 잡는 경우(창 양손, 지팡이 양손)는 무기 손을 먼저 정하고 보조 손은 무기의 표시점으로 2관절 IK(A-4의 「IK는 덧셈이 만든 어긋남 교정용」).
- 무기 끝은 손보다 2~3프레임 늦게(위상 지연) 따라오게 한다(포트나이트의 과거 포즈 지연과 같은 효과).

무기별 시작값 [추정 — A-4 표에서 출발해 눈으로 맞출 것]:

| 무기 | Waist k | 무기 팔 | 반대 팔 | 팔 공간 | 메모 |
|---|---|---|---|---|---|
| 한손검(늘어뜨려 듦) | 1.0 | 0.5 | 1.0 | 로컬 | 무기 팔만 절반, 손목에 검 끝 지연 |
| 검+방패 | 0.6 | 0.4 | 0.15 | 방패 팔만 메시 | 방패 면이 흔들리면 싸구려로 보임. 방패는 상하 바운스만 조금 |
| 지팡이(한손 세워 듦) | 0.75 | 0.3 | 1.0 | 로컬 | 지팡이 머리가 크게 흔들리지 않게 손목에서 상쇄 |
| 창(양손) | 0.5 | 0.2 | IK | 메시 | 창끝 방향 고정, 상체 2차 움직임 0.15 수준(「겨눌 때」 값) |
| 활(등에 멤) | 1.0 | 1.0 | 1.0 | — | 팔은 맨손 달리기 그대로, 활만 UpperTorso에 2~3프레임 지연 + 감쇠 |

---

## B. 뒤·위 카메라에서 읽히는 것

### B-1. 실무자 글에서 확인한 것

- 영화 애니메이터는 눈 → 머리 → 실루엣 순으로 본다. 게임플레이는 뒤에서 보므로 눈이 안 보이고 **머리가 다음 우선순위**다(사이먼 엉거, IO 인터랙티브) https://gamedeveloper.com/art/head-over-heels-upper-body-movement-in-gameplay
- 급회전 참고 영상에서는 머리가 비교적 제자리에 있고 몸이 머리 위치를 중심으로 도는 것처럼 보인다. 발 고정을 우선하면 땅이 지렛목이 되어 과하게 휘둘린다. 사람의 회전 중심은 몸통 중하부(같은 글).
- 카메라를 통제할 수 없으니 모든 각도에서 확인하고, **한 축으로만 움직이는 동작, 팔다리가 축과 나란한 포즈를 피하고** 축에서 벗어난 흐름선으로 포즈를 짠다(쿠퍼의 「게임 애니메이션의 다섯 기본」과 같은 제목·구성의 학생 블로그 정리 — 블로그 자체는 원저자를 밝히지 않음) https://yufeizheng.myblog.arts.ac.uk/2021/10/24/thesis-research-week-3-the-five-fundamentals-of-game-animation/
  - [추론] 뒤 카메라에서 「앞뒤로만」 흔드는 팔·다리는 깊이 방향이라 거의 안 보인다. 뒤에서 보이는 것은 좌우(골반 이동, 팔의 안팎 벌어짐, 발 너비), 상하(바운스), 그리고 깊이 축을 도는 회전(골반·어깨의 기울기=롤, 비틀림=요가 만드는 어깨선 변화)이다.
- 멀리서도 읽히도록 핵심 순간의 포즈를 더 오래 잡고 동작을 키운다. 과장 정도는 프로젝트 전체에서 일정하게. 실루엣을 바꾸는 리깅 요소(천 등)는 값싸게 품질을 올린다(쿠퍼 책 발췌) https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games
- 포즈를 「보려면」 30fps에서 5~8프레임이 필요하고, 미세한 움직임은 2프레임이어도 「느낀다」(리처드 리코, 번지 출신) https://80.lv/articles/animation-in-games-function-and-automation/
  - [추론] 16~18프레임 달리기에서 한 접지 포즈는 2~3프레임뿐이라 포즈 자체는 안 보이고 리듬과 실루엣의 흔들림 폭만 읽힌다. 그래서 극단 포즈 근처에서 속도를 늦춰(완급) 극단에 머무는 시간을 늘려야 한다.
- 모캡 그대로의 타이밍은 굼떠 보여서 반응성을 위해 밀고 다듬는다. 양식화 게임은 과장된 타이밍과 포즈를 쓴다(게릴라 게임즈 애니메이터) https://80.lv/articles/animation-details-in-character-movements/
- 달리기 자체의 성격은 균형점, 상하 바운스, 골반 흔들림 세 가지가 만든다. 바운스는 무게감과 에너지를 좌우하니 전진 이동과 따로 다룬다. 발 너비도 스타일이다(넓으면 조심스러움, 좁으면 자신감). 단거리 선수는 출발 때 발 간격 약 15인치에서 9~10걸음째에 7인치 미만으로 좁아진다(스티브 시어도어) https://theodox.github.io/pages/pub/one_foot_in_front
- 달리기 비평 글(폴리카운트)에서 반복되는 지적: 몸통과 어깨가 굳어 있으면 상하 움직임을 더 준다. 골반은 어깨와 반대로 비틀려야 지나가는 다리가 앞으로 나온다. 골반은 지나가는 다리가 아니라 딛는 다리 위로 이동한다. 가슴을 더 숙인다. 팔이 산만하면 줄인다. 주먹이 가슴 중앙선을 넘지 않으면 가슴을 치는 것처럼 보인다. 한쪽 다리에서 더 솟으면 **절뚝이는 것으로 읽힌다** https://polycount.com/discussion/154464/run-cycle
- 머리 상하 움직임은 발 착지보다 몇 프레임 늦게 온다. 척추는 골반과 반대로 돌아 어깨선과 골반선이 엇갈린다. 머리는 보통 앞을 보고 바로 세우는데, 들면 겁먹은 느낌, 숙이면 결연한 느낌(1999년 글이지만 원칙은 유효) https://gamedeveloper.com/art/animating-the-run-cycle
- 걷기 기준 어깨 반대 회전은 걸음당 2~5도 https://mocaponline.com/blogs/mocap-news/locomotion-animations-game-dev
- 전력 질주의 앞 기울기 15~30도 https://mocaponline.com/blogs/mocap-news/run-cycle-animation
- 로블록스 개발자 포럼의 R15 달리기 피드백도 같은 방향: 몸통이 걸음마다 오르내리게(몸통 먼저, 다리 나중), 몸통을 팔 휘두르는 쪽으로 비틀고, 살짝 숙이고 굽히고, 선형 보간 대신 완급(발은 착지에서 느려지고 차낼 때 빠르게) https://devforum.roblox.com/t/how-can-i-improve-this-running-animation-and-make-it-look-more-lively/2648677 · https://devforum.roblox.com/t/any-tips-for-creating-a-r15-walk-animation/1938040
- 카메라를 어깨 너머로 두면 발이 가려져 발 미끄러짐이 덜 보인다(대니얼 홀든) https://theorangeduck.com/page/code-vs-data-driven-displacement

### B-2. 뒤 카메라용 우선순위 [추론]

1. **머리**: 몸통이 흔들려도 머리는 거의 수평·정면 유지(Neck에서 Waist의 롤·요를 60~80% 상쇄 [추정]). 회전 시작은 머리가 먼저.
2. **어깨선 기울기(롤)와 골반선 기울기의 엇갈림**: 뒤에서 가장 크게 보이는 선. 달리기에서 어깨선 롤 ±4~6도, 골반 롤 ±3~5도 [추정], 서로 반대 위상.
3. **골반 좌우 이동**: 딛는 다리 쪽으로. R15 기준 ±0.08~0.15스터드 [추정].
4. **상하 바운스**: 한 주기에 두 번. 머리 높이의 1/3~1/2라는 실사 기준(D장)에서 블록 캐릭터는 조금 키움.
5. **팔의 안팎 궤적**: 앞으로 나올 때 몸 중앙선 쪽으로, 뒤로 갈 때 바깥으로(팔꿈치가 몸 밖으로 보이게). 뒤에서 팔이 몸통에 가려지면 팔이 없는 것처럼 보인다.
6. **발 너비와 뒤로 차올리는 발바닥**: 뒤 카메라에서는 뒤로 찬 발이 가장 잘 보이는 다리 포즈다.
7. **2차 움직임**: 등의 활, 방패, 검 끝. 블록 리그에서 「살아 있음」을 가장 싸게 주는 요소(쿠퍼의 실루엣 조언과 같은 맥락).

- 모캡 대비 과장 배율에 대한 **숫자 출처는 찾지 못했다**. 블록 리그는 관절 수가 적고 변형이 없으니 회전·이동 진폭을 실사 수치의 1.5~2배에서 시작해 줄여 가는 것을 권한다 [추정].

---

## C. 시작 · 정지 · 피벗 · 제자리 회전 (모캡 없이, 반응성 우선)

### C-1. 최소 세트 — 출처들이 말하는 목록

- 기본 이동용 최소 10~15클립: 아이들 1~2, 걷기 1, 달리기 1, 좌우 스트레이프(걷기·달리기 각 2), 180도 회전 1~2, 걷다 멈춤 1~2, 아이들→걷기 1~2. 상용 품질은 40~80클립. 클립 길이 어림: 이동 루프 1~3초, 회전 0.3~1초 https://motion-matching-for-unity.readthedocs.io/en/latest/animation-guide/
- 학생 프로젝트지만 실용적인 8개 세트: 아이들 루프, 걷기 루프, 앞으로 한 걸음, 좌우 90도 걸음, 좌우 180도 걸음, 걷다가 멈춤 https://80.lv/articles/studying-game-animation-principles/
- 모션 매칭용 촬영 목록(캐릭터가 진행 방향을 봄): 제자리 회전 좌우 45/90/135/180, 출발(정면 + 각 방향), 루프, 정지(왼발/오른발), 플랜트(방향 전환) 45~180, 호(넓게/중간/좁게), 가감속 — 전부 속도별. 45도가 권장 최소 간격 https://motion-matching-for-unity.readthedocs.io/en/latest/Motion%20Matching%20-%20Guide%20for%20Animation%20Authoring.pdf
- 변형이 기하급수로 는다는 경고: 방향 × 속도 × 자세 × 앞발 https://80.lv/articles/animation-details-in-character-movements/
- 포트나이트는 시작/정지, 아이들, 달리기 사이클 등으로 데이터베이스를 나눔 https://videohighlight.com/v/u9Z8CK561_Y · 에픽 게임 애니메이션 샘플: 출발은 「미래 속도 대 현재 속도」로, 피벗은 궤적 방향 변화로 감지. 피벗은 중간에 끊기지 않게 보호. 제자리 회전은 루트와 캡슐의 회전 차가 50도를 넘을 때(조준 중이거나 막 멈춘 직후). 스트레이프 피벗 문턱 약 45도 https://dev.epicgames.com/documentation/en-us/unreal-engine/game-animation-sample-project-in-unreal-engine

### C-2. 시간·문턱 숫자

| 항목 | 값 | 출처 |
|---|---|---|
| 슈터의 출발 가속 | 0 → 4.5m/s 를 약 10프레임 안에 | 댄 로의 말 https://www.cartoonbrew.com/educational/an-analysis-of-animation-systems-in-red-dead-redemption-2-166968.html |
| 출발 연기 | 폭발적으로, 목표 속도에 빨리 도달, 출발 쪽으로 미리 기울이지 않음(모션 매칭 촬영 지침) | https://motion-matching-for-unity.readthedocs.io/en/latest/Motion%20Matching%20-%20Guide%20for%20Animation%20Authoring.pdf |
| 정지·플랜트 | 가능한 한 빨리, 이상적으로 **한 걸음 안에** | 같은 문서 |
| 재생 속도·보폭 보정 한계 | 약 15~20%를 넘으면 품질 저하(업계 통념으로 소개) | https://www.unrealengine.com/tech-blog/adapting-lyra-animation-to-your-ue5-game |
| 이동→아이들 블렌드 | 0.2~0.4초 / 언리얼 일반 전환 0.15~0.25초 | https://mocaponline.com/blogs/mocap-news/idle-animation-game-dev-guide · https://mocaponline.com/blogs/mocap-news/idle-animation-loop |
| 조준 전환 | 0.15~0.25초, 0.3초 넘으면 굼뜸 | https://mocaponline.com/blogs/mocap-news/third-person-shooter-animation-guide |
| ALS 제자리 회전 | 조준각 45도 초과 + 조준 요 속도 50도/초 미만이 유지될 때. 대기 시간은 각도 45→180도에 0→0.75초로 대응. 130도 미만은 90도 동작, 이상은 180도 동작 — **동작은 이 둘뿐이고 회전량을 (실제 각 ÷ 동작의 각)으로 배율 조정**해 모든 각도를 처리 | https://github.com/dyanikoglu/ALS-Community/blob/main/Source/ALSV4_CPP/Public/Library/ALSAnimationStructLibrary.h |
| ALS 피벗 | 방향 전환 순간 속도가 200cm/s 미만일 때만 피벗 표시, 0.1초 유지 | https://github.com/dyanikoglu/ALS-Community/blob/main/Source/ALSV4_CPP/Private/Character/Animation/ALSCharacterAnimInstance.cpp |
| ALS 기울기 | 가속(또는 제동)을 최대 가속/최대 제동으로 나눠 −1~1로 만든 뒤 캐릭터 기준 앞뒤·좌우 성분으로 기울임. 보간 속도 4, 속도 블렌드 보간 12 | 같은 소스 |
| ALS 발 재배치 | 서 있을 때 발이 목표에서 8단위 넘게 어긋나면 한 발만 옮기는 덧셈 전환 재생(블렌드 인/아웃 0.2초, 재생 속도 1.5, 클립의 0.8초 지점부터) | 같은 소스 |
| ALS 애니메이션 기준 속도 | 걷기 150, 달리기 350, 질주 600 cm/s | 헤더 파일 |
| 유니티 3D 게임 킷 급회전 | 전진 속도 2m/s 초과 + 방향 차 145도 초과 | https://kybernetik.com.au/animancer/docs/samples/animator-controllers/3d-game-kit/locomotion/turning |
| 겐신 대시 | 약 20프레임(60fps 기준, ±1~3) | https://library.keqingmains.com/combat-mechanics/frames |

- Lyra: 시작·정지·착지는 거리 맞춤(재생 속도를 실제 이동에 맞춤), 그것으로 모자라면 보폭 워핑. 출발 상태에서는 먼저 거리 맞춤으로 포즈를 지키다가 조깅에 가까워지며 보폭 워핑으로 넘긴다. 스트레이프는 4방향만 만들고 나머지 각도는 방향 워핑(하체를 진행 각도로 비틂)으로 메운다 https://dev.epicgames.com/documentation/unreal-engine/animation-in-lyra-sample-game-in-unreal-engine
- Lyra 제자리 회전: 캐릭터 회전을 루트 뼈 반대 회전으로 상쇄해 발 미끄러짐을 줄이고, 오프셋 모드 셋(아이들=누적, 출발=유지, 조깅 진입=풀어냄)으로 관리. 회전 동작과 대기 시간은 무기별 설정 https://dev.epicgames.com/documentation/unreal-engine/animation-in-lyra-sample-game-in-unreal-engine
- 피벗 동작은 속도가 완전히 0이 되지 않을 수 있어 「정지」 판정 속도 문턱을 올려 쓴다 https://dev.epicgames.com/documentation/unreal-engine/distance-matching-in-unreal-engine

### C-3. 반응성을 지키는 원칙

- 디자이너는 예비 동작을 최소로, 애니메이터는 더 원한다. 너무 길면 반응이 죽고 너무 짧으면 무게가 없다. **끝나기 전에 조작을 돌려주는 프레임**을 두어 입력이 없을 때만 뒤풀이가 끝까지 재생되게 한다. 순식간에 최고 속도가 되면 무게가 없어 보이니 **기울이며 발로 밀어내는 시각 단서**를 준다(쿠퍼) https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games
- 설정 동작이 끝날 때는 뚝 멈추지 말고 도착 시점을 어긋나게: 루트 → 머리 → 팔다리 순으로, 약간 지나쳤다 돌아오게. 꼬리 부분은 새 입력으로 끊을 수 있게 https://yufeizheng.myblog.arts.ac.uk/2021/10/24/thesis-research-week-3-the-five-fundamentals-of-game-animation/
- 흔한 실수(스포츠 게임 프로그래머): ① 스틱이 180도 돌며 중앙을 지나는 순간 「정지」가 잘못 발동 ② 끊을 수 없는 정지 동작 ③ 블렌드 중에 나가는 동작이 프레임을 다 써서 속도가 0이 됨(불연속) ④ 긴 크로스페이드가 들어오는 동작의 예비 동작을 가림. 처방: 최근 몇 프레임 입력 평균으로 안정 여부 확인(지연 몇 프레임), 나가는 동작은 블렌드 내내 움직이게, 핵심 포즈는 블렌드가 충분히 올라온 뒤에 오게 https://www.gamedeveloper.com/programming/common-mistakes-in-game-animation
- 스틱을 미는 속도에 전환 속도를 맞춘다(천천히 밀면 머뭇, 확 밀면 날카롭게) https://gamedeveloper.com/art/opinion-growing-game-animation---transitions-player-input
- 러닝 속도에서 90도 꺾으려면 먼저 감속하고 몸 앞·옆으로 힘을 줘야 한다(엉거) https://gamedeveloper.com/art/head-over-heels-upper-body-movement-in-gameplay
- 어쌔신 크리드 3: 달리며 회전할 때 절차적 기울기와 발 배치를 사용(GDC 2013 요약, 기억으로 재구성된 글) https://wolfire-blog.appspot.com/2013/04/GDC13-Summary-Animation-Bootcamp-Part-4-6
- 반응성은 먼저 물리(이동 코드)에서 만들고 애니메이션은 그 위에 얹는다. 오버그로스는 키프레임 13장으로 전부 처리(데이비드 로젠 GDC 2014 발표에 대한 포럼 요약) https://discussions.unity.com/t/an-indie-approach-to-procedural-animation-gdc-video-talk/538228 · 그 발표를 재현한 과제들은 걷기·달리기를 각각 「패스」「리치」 포즈 좌우 4장으로, 웅크리기 1장, 아이들 1장으로 구성 https://people.engr.tamu.edu/sueda/courses/CSC474/2016W/demos/ismithgr/index.html · https://people.engr.tamu.edu/sueda/courses/CSCE450/2022F/projects/Peter_Castelein/index.html
- 시뮬레이션(캡슐)을 스프링으로 반응성 있게 움직이고 캐릭터가 따라가게 하면 반응은 좋지만 미끄러짐이 생기고, 반대로 하면 굼뜨다. 보정량을 캐릭터 속도의 비율(예 0.5)로 제한하면 방향 전환·출발·정지의 미끄러짐이 준다 https://theorangeduck.com/page/code-vs-data-driven-displacement

### C-4. 절차적 기울기 — 식

- 기울기 각 = atan2(수평 가속, 중력). 5m/s² 이면 약 27도. 선회는 atan2(v²/r, g). 게임용 세기 계수는 0.3~0.7 권장, 0.5도 미만은 무시, 저역 통과로 평활, 각도를 골반→위 척추로 나눠 주되 아래 관절이 더 많이 받게 https://docs.vulkan.org/tutorial/latest/Advanced_glTF/Procedural_Animation_IK/06_physics_driven_lean.html
- 적용 순서: 기본 동작 → 발 IK → 기울기 → 시선(같은 문서).
- 에픽 샘플도 좌우 가속으로 구동하는 덧셈 기울기 블렌드 스페이스를 쓰고, 가속은 최대 가속/최대 제동 기준 −1~1로 정규화 https://dev.epicgames.com/documentation/en-us/unreal-engine/game-animation-sample-project-in-unreal-engine

### C-5. 모캡 없이 만드는 안 [추론 · 숫자는 추정]

전제: 이동 속도는 코드가 즉시 바꾸고(로블록스 Humanoid), 동작은 그 위에 얹는다(C-3의 로젠 방식). 별도 「시작 클립」을 재생하지 않고 **달리기 사이클 위에 짧은 덧셈 층**으로 처리하면 입력을 막지 않는다.

- **출발(8~10프레임)**: ① 사이클 위상을 「뒷발이 밀어내는 포즈」로 맞춰 시작 ② 앞 기울기 스파이크: 0→+10~14도(3~4프레임째 최대)→정상 기울기로 10프레임째 안착 ③ 첫 걸음 보폭 0.6배→둘째 걸음 1.0배 ④ 골반을 첫 2프레임에 0.1스터드쯤 낮췄다가 밀어 올림(웅크림을 「지나가는」 정도, 멈춰서 기다리지 않음) ⑤ 팔은 2프레임 늦게 진폭이 올라옴.
- **정지(한 걸음 안, 8~12프레임)**: ① 가장 가까운 접지 위상까지만 진행하고 그 발을 버팀 발로 ② 뒤 기울기 스파이크 −6~−8도 후 약한 반동 ③ 골반 낮춤 0.1~0.15스터드 후 복귀 ④ 도착 순서 루트 → 머리 → 팔·무기(무기 끝이 마지막, 2~4프레임 지나침) ⑤ 아이들로 0.2~0.3초 블렌드. 스틱 중앙 통과 오발동을 막기 위해 입력 0이 3~4프레임 유지될 때만 발동.
- **180도 피벗(10~12프레임, 끊을 수 있게)**: 발동 조건은 속도가 달리기의 절반 이상 + 방향 차 135~145도 이상. ① 0~4프레임: 바깥 발 버팀 포즈, 골반 낮춤, 상체는 옛 진행 방향 반대로 기울이고 **머리가 먼저 새 방향으로** ② 4~6: 캡슐 회전(빠르게) ③ 6~12: 출발 층과 동일. 방향 차가 그보다 작으면 피벗 없이 선회 기울기(C-4)만.
- **제자리 회전**: 이동 방향을 보는 액션 RPG에서는 아이들 중 캐릭터를 직접 돌릴 일이 적다. 필요하면 45~50도 문턱 + 대기 0~0.75초(ALS)로, 90도 한 걸음(0.3~0.5초)과 180도 두 걸음(0.5~0.8초) 두 개만.
- **게임별 실제 프레임 수(젤다, 겐신, 포트나이트, 하데스, 다크 소울)**: 글로 된 프레임 단위 분석은 찾지 못했다(G장). 위 숫자는 C-2의 일반 수치에서 끌어낸 것이다.

---

## D. 사이클 설계 — 양식화 「게임 달리기」와 「전투 걷기」

### D-1. 한 주기 프레임 수 (30fps, 한 주기 = 좌우 두 걸음)

| 걸음새 | 속도 | 한 주기 이동 | 분당 걸음 | 프레임/주기 | 출처 |
|---|---|---|---|---|---|
| 신중한 걷기 | 1.0m/s | 1.2m | 100 | 36 | 시어도어 표 https://theodox.github.io/pages/pub/one_foot_in_front |
| 보통 걷기 | 1.5 | 1.5 | 120 | 30 | 〃 |
| 빠른 걷기 | 2.5 | 2.0 | 150 | 24 | 〃 |
| 느린 조깅 | 1.6 | 1.33 | 150 | 24 | 〃 |
| 가벼운 조깅 | 2.7 | 1.8 | 180 | 20 | 〃 |
| 장거리 달리기 | 4.5 | 2.7 | 200 | 18 | 〃 |
| 단거리 질주 | 11.2 | 4.8 | 280 | 13 | 〃 |
| 일반 달리기 | — | 예: 한 루프 180cm | — | 16~20 | https://mocaponline.com/blogs/mocap-news/run-cycle-animation |
| 질주 | — | — | — | 12~16 | 〃 |

- 사람 달리기가 14프레임(분당 260걸음)보다 빠르면 우스워 보인다. 지면 속도 = 걸음 빈도 × 보폭. 빠른 걷기는 느긋한 걷기보다 2.5배 멀리 가지만 빈도는 33%만 빠르다(= 속도는 주로 보폭으로 올린다). 걷기와 달리기는 역학이 달라 직접 섞지 말고 각 걸음새 안에서 빠른/느린 판을 섞는다 https://theodox.github.io/pages/pub/one_foot_in_front
- 게임 달리기 속도 예: 맥스 페인 5.5, 잭 앤 덱스터 6.6, 갓 오브 워 7.5 m/s(같은 글).
- 걷기는 8박(8/16/32프레임), 왼발 1박·오른발 5박 https://mocaponline.com/blogs/mocap-news/locomotion-animations-game-dev
- 2D 전통(24fps): 걸음당 6프레임이 표준, 4프레임은 빠른 달리기, 8프레임은 가벼운 달리기. 6~8프레임 달리기가 가장 보기 좋다는 평(윌리엄스 책 요약) https://mattlawsonhall.blogspot.com/2024/10/run-cycles-locomotion-and-mechanics-for.html → 30fps 환산 주기 15 / 10 / 20프레임 [추정: 단순 환산]
- 미야자키의 기준(24fps): 걸음당 4프레임은 빠르고 가볍고 격렬, 6프레임은 묵직하고 힘 있음(당시 가장 안전한 표준), 8프레임은 가벼운 달리기나 짐 진 장거리. 무거운 리듬에 극단 포즈를 넣으면 붕 뜬다. 6프레임 걸음에 공중 프레임을 넣으면 필수 포즈가 빠져 힘이 준다 https://animationobsessive.substack.com/p/hayao-miyazaki-on-running
- **특정 인기 게임의 달리기를 프레임 단위로 센 글은 찾지 못했다.** 간접 자료: 게임 걷기/달리기를 따라 그리는 작가가 보통은 프레임을 15로 줄여 그리지만, 베놈 스네이크나 세키로처럼 빠른 캐릭터는 15로는 디테일이 너무 빠져 30fps를 쓴다고 함 https://kotaku.com/video-game-walk-cycles-are-just-the-best-1844935924

**우리 수치로 환산** [추정]: 로블록스 기본 이동 속도 16스터드/초 ≈ 4.5m/s(1스터드 0.28m로 계산)는 위 표의 「장거리 달리기」와 댄 로의 4.5m/s와 같다. 18프레임 주기면 한 주기 9.6스터드(걸음당 4.8), 16프레임이면 8.5스터드(걸음당 4.3). R15 다리가 짧으므로 **16프레임(걸음당 8프레임)** 을 기본으로, 무거운 무기는 18, 가벼운 직업은 14까지.

### D-2. 키 포즈와 공중 비율

- 달리기 키 포즈 순서: 접지 → 다운(가장 낮고 눌린 포즈, 딛는 다리 굽힘) → 푸시 → 피크(가장 높고 완전히 공중) → 접지. 무게 이동은 접지의 곧은 다리와 다운의 굽은 다리의 대비로 보인다 https://blog.animschool.edu/?p=634
- 다른 블로킹: 스트라이드(가장 높고 발이 가장 벌어짐), 다운, 미드 스트라이드(패싱), 푸시 오프. 밀어낼 때 골반을 앞으로 「펌프」하면 역동적 — 단 카메라가 캐릭터를 따라가면 조심 https://www.animationmentor.com/blog/animating-dynamic-run-cycles/
- 24프레임 주기 학생 예: 3프레임째가 무게 중심 최저, 6프레임째가 최고. 발걸음의 상하+좌우가 합쳐져 **8자(∞) 경로** https://yufeizheng.myblog.arts.ac.uk/2021/04/23/personal-project-week-1-run-cycle/
- 실사 달리기의 상하 폭은 머리 높이의 1/3~1/2, 빠를수록 작아진다. 뚱뚱하면 더 크다 https://mattlawsonhall.blogspot.com/2024/10/run-cycles-locomotion-and-mechanics-for.html
- 앞다리가 착지 때 45도 이하로 누우면 지렛대가 아니라 **브레이크**다. 보폭을 늘리려면 앞발을 더 뻗지 말고 딛는 시간을 줄이고 뒷발 차올림을 키운다 https://theodox.github.io/pages/pub/one_foot_in_front
- 공중에 약간의 체공 시간을 더하라는 비평 https://polycount.com/discussion/154464/run-cycle
- 공중 비율은 푸리에 걸음 모델에서도 독립 조절값(gait)으로 다룬다 https://perso.liris.cnrs.fr/alexandre.meyer/teaching/master_charanim/papers_pdf/FourierEmotion_unuma.pdf
- **공중 비율 숫자 출처는 찾지 못했다.** 시작값 [추정]: 조깅은 걸음당 10~15%(8프레임 걸음이면 1프레임), 게임 달리기 25~35%(8프레임 중 2~3프레임), 질주 40~50%. 양식화할수록 피크에 1프레임 더 머문다.

### D-3. 골반 · 몸통 · 머리

- 골반은 먼저 전진과 상하, 그다음 회전 순으로 잡는다. 착지하는 쪽 골반이 내려가고 드는 쪽이 올라간다 https://gamedeveloper.com/art/animating-the-run-cycle
- 걷기 교본(32프레임 주기): 1프레임에 오른쪽 골반이 앞(요), 17프레임에 반대. 9프레임(패싱)에는 위에서 보면 골반과 어깨가 평행이고 앞에서 보면 딛는 쪽 골반이 더 높다, 25프레임에 반대. 5프레임(반동)에 골반이 내려간다. 어깨는 위에서 볼 때 골반의 거울 https://education.siggraph.org/static/HyperGraph/animation/character_animation/walking/walking_excercise.htm
  - [추론] 두 출처가 「어느 쪽 골반이 높은가」에서 다르게 들리는 것은 시점 차이다(착지 충격 순간 대 패싱). 구현은 「골반 롤 = 주기당 1회 사인」으로 두고 위상을 뒤 카메라에서 보며 정한다. 요(주기당 1회), 좌우 이동(1회), 상하(2회), 앞 기울기 흔들림(2회)이 서로 위상이 어긋나며 8자를 만든다.
- 어깨는 골반과 반대로 비튼다 https://mattlawsonhall.blogspot.com/2024/10/run-cycles-locomotion-and-mechanics-for.html · 가슴과 머리의 움직임을 시간차로 어긋나게 해 연쇄 효과를 만든다 https://www.animationmentor.com/blog/animating-dynamic-run-cycles/
- 몸은 걷기보다 더 숙이고 빠를수록 더. 코너에서는 안쪽으로 기울인다 https://mattlawsonhall.blogspot.com/2024/10/run-cycles-locomotion-and-mechanics-for.html
- 비틀림 각도의 실무 숫자는 걷기 어깨 2~5도(B-1)뿐이었다. 달리기 시작값 [추정]: 골반 요 ±6~8도, UpperTorso 반대 요 ±10~14도(골반 기준 상대), 앞 기울기 12~18도(질주 20~25도).

### D-4. 팔 드는 방식

- 실사 달리기는 팔 움직임이 줄고, 아주 빠르면 팔을 제대로 흔들기 어려워 **팔을 앞으로 뻗는(쫓는)** 처리가 도움이 된다. 팔을 다리의 두 배 빠르기로 펌핑하면 에너지가 늘지만 좌우가 겹친다. 고속에서 과한 팔은 혼란스럽다 https://mattlawsonhall.blogspot.com/2024/10/run-cycles-locomotion-and-mechanics-for.html
- 무거운 것을 들면 팔을 앞에 두고 거의 흔들지 않는다. 겁먹으면 허우적댄다 https://gamedeveloper.com/art/animating-the-run-cycle
- 팔은 진자처럼, 앞뒤뿐 아니라 안팎 범위도 있다 https://yufeizheng.myblog.arts.ac.uk/2021/04/23/personal-project-week-1-run-cycle/
- 팔은 다리와 반대로 움직이고 몇 프레임 늦는다 https://education.siggraph.org/static/HyperGraph/animation/character_animation/walking/walking_excercise.htm
- 「닌자 달리기」(팔을 뒤로 뻗음) 등 스타일별 실무 글은 찾지 못했다. [추론] 세 가지로 정리: ① 펌핑(팔꿈치 90도, 맨손·활) ② 낮게 든 팔(팔꿈치 120~140도, 진폭 절반, 한손검·지팡이) ③ 뒤로 뻗은 팔(진폭 거의 0, 대신 상체 기울기와 무기 지연으로 생동감 — 질주 전용). 뒤 카메라에서는 ③이 팔 실루엣이 몸 밖으로 가장 잘 나온다.

### D-5. 대칭 깨기와 좌우 차

- 좌우 접지 포즈를 거울로 찍어 내지 말 것(루프가 기계적으로 보임). 다운 높이를 걸음마다 바꾸거나, 패싱 포즈를 하나 걸러 다운으로 써서 반복을 숨긴다 https://mattlawsonhall.blogspot.com/2024/10/run-cycles-locomotion-and-mechanics-for.html
- 양쪽이 똑같은 「쌍둥이」를 피한다 https://gamedeveloper.com/art/animating-the-run-cycle
- 반대 경고: 한쪽에서 더 솟으면 절뚝임으로 읽힌다 https://polycount.com/discussion/154464/run-cycle
- 루프는 서너 주기를 담으면(모션 매칭 기준) 변화가 생긴다 https://motion-matching-for-unity.readthedocs.io/en/latest/Motion%20Matching%20-%20Guide%20for%20Animation%20Authoring.pdf
- [추론·추정] 좌우 상하 차는 바운스 진폭의 5~10% 이내, 타이밍 차는 0. 무기를 든 쪽 어깨를 2~3도 낮게 **상시** 두는 정적 비대칭이 주기 비대칭보다 안전하다. 굽는 루프를 2주기(32프레임)로 만들어 둘째 주기에만 팔·머리에 미세 변화를 주면 절뚝임 없이 반복이 숨는다.

### D-6. 무기 지연

- 몸의 부위는 서로 다른 빠르기로 움직여야 하고, 천·머리카락 같은 부드러운 부분은 물리로 구동하면 다음 입력 뒤에도 움직임이 이어진다 https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games
- 포트나이트: 원본 손의 **과거 변환을 읽는 지연**으로 무기에 무게감을 준다 https://forums.unrealengine.com/t/understanding-copy-motion/2650454
- 리코: 이동값을 뽑아 2차 움직임을 어긋나게 하는 도구를 직접 만듦 https://80.lv/articles/animation-in-games-function-and-automation/
- 아이들 과제의 오프셋 예: 목·머리·가슴 2~3프레임, 코어 6프레임 https://yufeizheng.myblog.arts.ac.uk/2021/05/01/week2-idle-animation/
- [추정] 달리기에서 손목 1~2프레임, 검 끝 2~3프레임, 등의 활 2~3프레임, 방패는 지연 대신 진폭만 줄임.

### D-7. 전투 걷기 [추론 — 직접 다룬 출처 없음]

- 출발점: 시어도어 표의 신중한 걷기(36프레임, 1.0m/s)~빠른 걷기(24프레임). 넓은 발 너비 = 조심스러움(B-1), 전투 아이들의 조건(양발에 고른 체중, 척추 약간 숙임, 팔 들어 올림 — E장)을 그대로 유지.
- 24~28프레임 주기, 무릎을 완전히 펴지 않음(F-1의 무릎 튐도 피함), 상하 바운스는 달리기의 1/3, 골반 요는 키우고(±8~10도) 어깨는 무기 방향 고정, 머리는 수평 고정. 값은 전부 [추정].

---

## E. 아이들 — 블록 리그에서 얼지 않는 전투 숨쉬기

### E-1. 출처의 숫자

| 항목 | 값 | 출처 |
|---|---|---|
| 루프 길이 | 숨만: 2~4초(60~120프레임) / 체중 이동 포함: 8~12초 | https://mocaponline.com/blogs/mocap-news/idle-animation-game-dev-guide |
| 호흡 수 | 편안 15~20회/분, 경계 20~25, 전투 25~30 | 〃 |
| 호흡 진폭 | 가슴·어깨 수직 약 1~2cm | 〃 |
| 체중 이동 | 발에서 발로 한 바퀴 4~8초 | 〃 |
| 머리 | 호흡을 따라 수 mm | 〃 |
| 전투 아이들 | 무기 종류마다 하나. 양발 고른 체중, 척추 약간 앞, 팔을 들거나 뻗음 | 〃 |
| 변주(피젯) | 30~60초마다 무작위 단발 클립. 상용은 5~10개 | 〃 |
| 덧셈 층 | 숨·피젯은 덧셈으로 만들어 어떤 기본 아이들 위에도 재사용 | 〃 |
| 루프 인지 | 한 루프만 돌리면 약 90초 뒤 눈에 띔. 보조 아이들 2~4개 | https://mocaponline.com/blogs/mocap-news/idle-animation-loop |
| 가슴 회전 상한 | 약 10도(그 이상은 과장) — 변형 없는 아바타에서 가슴 관절을 앞뒤로 흔들어 호흡을 흉내 낼 때 | https://wiki.secondlife.com/wiki/Animating_Breathing_and_Other_Subtle_Motion |
| 호흡 수(참고) | 안정 시 약 12회/분, 힘든 작업 40, 들숨과 날숨 길이는 보통 비슷 | 〃 |
| 시간차 | 목·머리·가슴 2~3프레임, 코어 6프레임 오프셋 | https://yufeizheng.myblog.arts.ac.uk/2021/05/01/week2-idle-animation/ |

- 아이들은 차분하고 미묘하게 둬서 시끄럽고 반복적인 달리기와 대비시킨다. 뚜렷한 행동이 있는 변주가 대비를 더한다(리코) https://80.lv/articles/animation-in-games-function-and-automation/
- 가만히 선 사람도 작은 움직임을 열두 가지쯤 한다 https://gamedeveloper.com/design/5-tips-to-make-your-game-animations-better
- 상황별 아이들 우선순위 예(호라이즌): 숨참 > 비 > 느긋함. 오래 달린 뒤에는 숨찬 아이들 https://80.lv/articles/animation-details-in-character-movements/
- 정지 시 무게 중심은 두 발 사이에 둬야 블렌드 문제가 없다. 아이들끼리 기준점 포즈를 맞춘다 https://yufeizheng.myblog.arts.ac.uk/2021/10/24/thesis-research-week-3-the-five-fundamentals-of-game-animation/
- 세컨드 라이프 위키의 경우는 우리와 같은 조건(메시가 부풀지 않는 아바타)이라 방식 자체가 참고가 된다: 가슴 관절의 앞뒤 흔들림으로 호흡을 표현.

### E-2. R15용 구성안 [추론 · 숫자는 추정]

루프 8초(240프레임)에 정수 주기로 층을 쌓는다. 모든 층이 루프 안에서 정수 번 돌면 이음매가 수학적으로 맞는다(F-4).

| 층 | 주기 수/8초 | 관절 | 진폭 | 위상 |
|---|---|---|---|---|
| 호흡 | 4회(=30회/분, 전투) 또는 3회(22.5회/분, 경계) | UpperTorso 피치 | ±1.5~2.5도 | 기준 |
| 호흡 — 어깨 | 〃 | 양 어깨 상하 + 팔 미세 회전 | 0.03~0.06스터드(1~2cm 환산의 약 1~1.5배) | 가슴보다 2~3프레임 늦게 |
| 호흡 — 머리 상쇄 | 〃 | Neck 피치 반대로 | 가슴의 60~70% | 2~3프레임 늦게 |
| 체중 이동 | 1회 | LowerTorso 좌우 이동 + 롤, 무릎 굽힘 차 | ±0.06~0.1스터드, 롤 ±1.5도 | 발은 IK로 고정 |
| 머리 미세 움직임 | 2회 + 1회 섞음 | Neck 요·롤 | ±1~2도 | 호흡과 무관한 위상 |
| 무기 흔들림 | 호흡과 같되 지연 | 손목 | 검 끝 기준 ±0.05~0.1스터드 | 4~6프레임 늦게 |

- 호흡 곡선은 순수 사인보다 들숨이 조금 빠르고 날숨 끝에 짧게 머무는 모양이 덜 기계적이다(2차 고조파를 10~20% 섞음).
- 블록 리그는 가슴이 부풀지 않으므로 「몸통 피치 + 어깨 올림 + 머리 상쇄」 세 가지가 같이 움직여야 숨으로 읽힌다. 몸통만 끄덕이면 인사하는 것처럼 보인다.
- 30~60초마다 피젯(무기 고쳐 쥐기, 어깨 돌리기, 발 옮기기)을 덧셈 단발로.

---

## F. 코드·IK로 구울 때의 함정과 표준 처방

### F-1. 다리가 완전히 펴질 때 무릎이 튐

- 원인: 2관절 IK에서 목표가 다리 길이에 가까워지면 무릎 각이 급변하고, 굽힘 축을 「엉덩이→발」과 「엉덩이→무릎」의 외적으로 구하면 두 벡터가 거의 나란해져 축이 불안정 https://theorangeduck.com/page/simple-two-joint
- 처방 1: 목표 거리를 [eps, 총 길이 − eps]로 잘라 **완전히 펴지지도 접히지도 않게**(예시 eps 0.01). 처방 2: 굽힘 축을 무릎이 향하는 고정 기준 벡터(무릎의 앞 방향 등)와의 외적으로 구함(같은 글).
- 소프트 IK(앤디 니컬러스): 완전 신장에서 「소프트 거리」 안으로 들어오면 사슬이 목표를 **조금 늦게** 따라가게 해 튐을 없앤다. 예시는 사슬 길이 3에 소프트 거리 1, 작은 값도 효과가 큼. 부작용: 끝점이 목표에 정확히 닿지 않으므로 발을 고정하려면 소프트 거리를 따로 조절해야 함 http://www.softimageblog.com/archives/108 (수식은 그림이라 읽지 못함)
  - 공개 구현의 형태: 발동 거리 = 총 길이 − 소프트 시작값, 현재 길이가 그 이상이면 지수 함수 `1 − exp(−(현재 − 발동) / 소프트)` 로 눌러 줌 https://github.com/PaulSchweizer/softIkNode
  - 널리 쓰는 식(내 기억, 위 구현과 같은 지수 형태): `d' = d_a + d_soft × (1 − exp(−(d − d_a)/d_soft))`, `d_a = 총 길이 − d_soft`, d > d_a 일 때만. [추론] 코드 베이크에서는 발을 땅에서 떼는 대신 **골반을 그만큼 발 쪽으로 당기는** 방식으로 적용하면 발 고정이 유지된다. d_soft 는 다리 길이의 5~10% [추정].
- 대안: 다리를 약간(예 5%) 늘어나게 하는 방식은 발이 지면과 어긋날 수 있다는 비판이 있고, 사슬을 항상 약간 굽혀 두거나 폴 타깃을 쓰는 방법도 언급 https://www.blendernation.com/2017/11/27/avoiding-bone-poping-ik-chains/
- 언리얼 컨트롤 릭의 소프트 IK 튜토리얼도 같은 니컬러스 방식을 옮긴 것 https://forums.unrealengine.com/t/tutorial-control-rig-5-3-soft-ik/1738801

### F-2. 발 미끄러짐

- 근본: 지면 속도 = 빈도 × 보폭. 재생 속도만 바꿔 속도를 맞추는 것은 비현실적이고, 다른 빈도의 사이클을 섞는 편이 낫다 https://theodox.github.io/pages/pub/one_foot_in_front
- 재생 속도·보폭 보정은 15~20% 안에서 https://www.unrealengine.com/tech-blog/adapting-lyra-animation-to-your-ue5-game
- ALS: 속도→보폭 배율 곡선(걷기용·달리기용 따로)으로 보폭을 줄이고 재생 속도를 맞춰, 걷기 반 달리기 반의 어정쩡한 블렌드를 피함 https://github.com/dyanikoglu/ALS-Community/blob/main/Source/ALSV4_CPP/Private/Character/Animation/ALSCharacterAnimInstance.cpp
- 모자란 이동을 모든 프레임에 고르게 더하면 **멈춰 있어야 할 구간이 미끄러진다**. 속도 곡선에 배율을 곱해야 정지 구간이 정지로 남는다(예: 20% 증가) https://www.gamedeveloper.com/programming/common-mistakes-in-game-animation
- 방향별 변형끼리 보폭과 속도를 일정하게 https://mocaponline.com/blogs/mocap-news/run-cycle-animation
- 하체 블렌드를 상체보다 빠르게 하면 미끄러짐이 준다(포트나이트, 요약 페이지) https://videohighlight.com/v/u9Z8CK561_Y
- 발 고정(접지 중 발끝을 잠그고, 너무 멀어지면 푸는 반경)은 최후 수단 https://theorangeduck.com/page/code-vs-data-driven-displacement
- [추론] 코드로 굽는 우리는 근본 해법이 가능하다: 접지 구간의 발 궤적을 루트 기준 **정확히 −v 의 등속 직선**으로 정의하고(접지 시간 × v = 접지 중 이동 거리), 스윙 구간만 곡선으로 만든다. 그러면 기준 속도에서 미끄러짐이 0이고, 실행 중 속도 차는 재생 속도 ±15~20% 안에서만 보정한다.

### F-3. 선형 구간 · 한 축 움직임

- R15 피드백의 단골: 선형 보간을 완급으로 바꾸고, 발은 착지에서 감속·차낼 때 가속 https://devforum.roblox.com/t/how-can-i-improve-this-running-animation-and-make-it-look-more-lively/2648677
- 팔이 한 직선 경로로만 움직이면 굳어 보인다 https://devforum.roblox.com/t/any-tips-for-creating-a-r15-walk-animation/1938040
- 한 축 움직임과 축에 나란한 포즈를 피함(B-1의 쿠퍼 요약).
- [추론] 키 포즈 사이를 구간별 선형·구간별 완급으로 이으면 키마다 속도가 꺾인다(C0만 연속). 주기 전체를 하나의 주기적 스플라인이나 사인 합으로 표현하면 속도까지 연속(C1 이상)이 된다 → F-4.

### F-4. 루프 이음매의 속도 불연속

- 첫 프레임과 끝 프레임은 포즈뿐 아니라 **관절 속도**까지 맞아야 한다. 0.5배·1배·2배속으로 이음매를 확인. 어깨 튐, 발 미끄러짐을 본다 https://mocaponline.com/blogs/mocap-news/idle-animation-game-dev-guide
- 각 부위의 운동량이 이음매를 넘어 이어져야 하고, 보통 이음매 근처 곡선을 손봐서 맞춘다 https://yufeizheng.myblog.arts.ac.uk/2021/10/24/thesis-research-week-3-the-five-fundamentals-of-game-animation/
- 30프레임 주기면 1프레임을 끝에 복사하고 1~29만 내보낸다(중복 프레임 때문에 한 프레임 멈칫하는 것 방지) https://gamedeveloper.com/art/animating-the-run-cycle
- 루프 지점은 0프레임이 아니라 발 접지와 체중 이동이 양끝에서 맞는 곳에 두고, 실제 프레임률로 세 번 연속 재생해 확인 https://mocaponline.com/blogs/mocap-news/run-cycle-animation
- 루프가 아닌 데이터를 루프로 만드는 법(홀든): 끝−시작의 포즈 차와 속도 차를 구해 오프셋으로 분산. ① 스프링 감쇠 오프셋(이음매에 잔차가 남음) ② **3차 다항식 오프셋**: 블렌드 시간 안에 정확히 0으로 — t=시간/블렌드시간, d=x, c=v·블렌드시간, b=−3d−2c, a=2d+c, 오프셋=a·t³+b·t²+c·t+d ③ 클립 전체에 선형 분산(속도 불연속이 생겨 양끝에 속도 전용 3차 보정 추가, 드리프트·발 미끄러짐 위험) ④ 구간 한정 소프트 페이드. 루트는 속도 차만 보정 https://theorangeduck.com/page/creating-looping-animations-motion-capture
- 곡선 편집기의 주기 처리: 블렌더는 주기 수정자를 달면 자동 핸들이 경계에서 매끄러워지도록 접선을 돌린다. 모양을 지키려면 경계 키의 핸들을 「정렬」로 두거나 수동 조정 https://developer.blender.org/T83023
- 푸리에 표현(우누마 외, SIGGRAPH 95): 주기 운동의 각 관절각을 `Θ(t) = A0 + Σ An·sin(n·t + φn)` 로. **고조파 3개면 대개 충분, 많아야 7개**. 진폭에 계수를 곱하면 보폭 조절, 두 걸음새의 계수를 보간하면 전환, 1을 넘겨 외삽하면 특징 과장, 계수 차를 다른 걸음새에 더하면 「활기」 같은 특징 이식. 고주파 난수 고조파로 떨림 https://perso.liris.cnrs.fr/alexandre.meyer/teaching/master_charanim/papers_pdf/FourierEmotion_unuma.pdf
- [추론] 구현 선택지 두 가지:
  1. **주기적 3차 스플라인**: 키 포즈 N장을 원형 배열로 보고(인덱스 mod N) 접선을 이웃 키로 계산(캣멀–롬) → 이음매가 다른 키와 똑같이 취급되어 속도 연속이 자동. 회전은 쿼터니언을 같은 반구로 맞춘 뒤 성분별 보간 후 정규화하거나 회전 벡터로.
  2. **위상 어긋난 사인 층**: 관절 채널마다 1차·2차(필요하면 3차) 고조파의 진폭·위상만 저장. 이음매 문제가 원리적으로 없고, 보폭·과장·무기별 감쇠(A-7의 k)를 진폭 곱으로 처리할 수 있다. 키 포즈에서 출발하려면 포즈들을 푸리에 계수로 최소제곱 맞춤(키 4~8장 → 고조파 2~3개).
  - 권장: 다리(발 궤적)는 접지 직선 + 스윙 스플라인(F-2), 골반·몸통·머리·팔·무기는 사인 층. 층마다 위상을 2~3프레임씩 뒤로 밀어 오버랩을 만든다(D-6).

### F-5. 그 밖의 함정

- 덧셈/레이어 결합 시 골반 회전 불일치로 상체가 틀어짐 → 상체 포즈의 골반을 기본과 같게(A-2).
- 덧셈 기준 포즈가 어긋나면 사슬 아래로 오차 누적(A-6).
- 블렌드 중 나가는 동작이 멈추면 속도 불연속(C-3).
- 좌우 완전 대칭은 기계적, 과한 비대칭은 절뚝임(D-5).
- 기울기·IK·시선의 적용 순서를 고정: 기본 → 발 IK → 기울기 → 시선(C-4). 머리 추적, IK, 레이어, 절차 시스템은 따로 만들면 충돌하니 함께 설계(엉거) https://gamedeveloper.com/art/head-over-heels-upper-body-movement-in-gameplay

---

## G. 열지 못했거나 내용을 얻지 못한 출처

| 출처 | 상태 |
|---|---|
| 조너선 쿠퍼 『Game Anim』 책 본문 | 직접 열람 불가. 게임 디벨로퍼의 발췌 기사와, 책의 「다섯 기본」 장과 같은 구성의 학생 블로그(원저자 표기 없음)로만 확인 |
| gameanim.com | 첫 페이지에 이동·달리기 관련 글이 없었음. 마인크래프트 레전드(블록 캐릭터 스타일) 글은 영상만 있고 본문 없음 https://www.gameanim.com/2024/09/25/minecraft-legends-building-a-unique-animation-style-true-to-minecraft/ |
| 크리스티안 자지우크 GDC 2016 모션 매칭 발표 | GDC 볼트 개요만 열림(내용 없음). 촬영 목록은 유니티용 모션 매칭 문서로 대체 |
| GDC 애니메이션 부트캠프 요약(울프파이어 블로그) | 이동 관련 프레임 수치 없음. AC3의 규모와 절차적 기울기 언급만 |
| 댄 로 | 본인 글은 찾지 못함. RDR2 분석 기사 안의 인용만 |
| 마리엘 카트라이트(스컬걸즈) | 2D 격투 원칙만(예비 동작 1프레임도 도움, 오버슈트 1프레임). 이동 내용 없음 https://80.lv/articles/tips-on-making-fluid-and-powerful-animations |
| 팀 보렐리 | 관련 글 찾지 못함 |
| 마이크 융블루스 | 전환과 입력에 대한 글 1편(숫자 없음) |
| ALS v4 포즈 에셋의 무기별 커브 값 | 바이너리 에셋이라 글로 확인 불가. 커브 이름과 계산식만 C++ 소스로 확인 |
| Lyra 애님 그래프의 뼈별 가중치, 손 IK 커브 이름 | 문서에 없음. 포럼 설명만 |
| RWTH 아헨의 오버레이 시스템 위키 | 봇 차단으로 열리지 않음 |
| 소프트 IK 원문 수식 | 그림이라 읽지 못함. 공개 구현 소스로 형태만 확인 |
| 워싱턴대 곡선 래핑 PDF | 로그인 필요 |
| 켄 펄린 GDC 노트 | 열렸으나 구체 수치 없음 |
| 뉴 프레임 플러스(댄 루트) | 이동 반응성 관련 자막 텍스트 찾지 못함(열린 자막은 RDR2 상호작용 주제) |
| 저스틴 카터 「Responsive Animation」 논문 | 초록만 |
| 젤다·겐신·포트나이트·하데스·다크 소울의 시작/정지/회전 프레임 분석 글 | 글로 된 것 찾지 못함. 겐신 대시 프레임과 포트나이트 구조만 확인 |
| 인기 게임 달리기의 프레임 단위 분석, 공중 비율 숫자, 닌자 달리기 실무 글, 모캡 대비 과장 배율 숫자 | 찾지 못함 → 해당 항목은 [추정] |
| 에픽 GDC 2024 발표 | 원 영상이 아니라 AI 생성 요약 페이지로 확인(오류 가능) |

---

## H. 바로 쓸 체크리스트 [추론]

1. 달리기 16프레임 주기(걸음당 8), 공중 2프레임, 앞 기울기 12~18도에서 시작. 무거운 무기 18프레임.
2. 골반·몸통·머리·팔은 1차/2차 사인 층 + 위상 지연, 발은 접지 등속 직선 + 스윙 스플라인. 이음매는 정수 주기로 자동 해결.
3. 무기별로 정지 포즈 1장 + 표(A-7)의 k 값. 골반은 포즈에서 건드리지 않음. 겨누는 무기는 메시 공간, 늘어뜨린 무기는 로컬.
4. 뒤 카메라 확인 순서: 머리 수평 → 어깨선/골반선 엇갈림 → 좌우 이동 → 바운스 → 팔이 몸 밖으로 나오는가 → 무기 지연.
5. 출발·정지·피벗은 별도 클립이 아니라 덧셈 층(기울기 스파이크 + 보폭 배율 + 골반 낮춤), 전부 새 입력으로 끊을 수 있게. 정지는 입력 0이 3~4프레임 유지될 때만.
6. 아이들 8초 루프: 호흡 4회 + 체중 이동 1회 + 머리 2회, 몸통 피치·어깨 올림·머리 상쇄 세트.
7. IK는 목표 거리를 잘라 완전 신장 금지, 굽힘 축은 고정 기준 벡터로, 필요하면 소프트 IK를 골반 당김으로.
8. 모든 루프를 0.5배·1배·2배속으로 세 번 연속 재생해 이음매·절뚝임 확인.
