# 04. Overgrowth 실제 소스 분석 — 절차적 로코모션이 코드로 어떻게 돼 있나

- 조사일: 2026-12-14
- 대상: `github.com/WolfireGames/overgrowth` (얕은 클론, 커밋 `245fe48`, 2025-03-20). 읽기만 했고 아무것도 실행하지 않음.
- 표기: **[코드]** = 코드에서 직접 확인 / **[2차]** = 강연 요약 등 2차 자료 / **[추론]** = 코드·수식에서 내가 유도했거나 우리 쪽에 맞춰 환산한 값
- 단위: Overgrowth는 미터·초, 시뮬레이션 120 Hz(`Source/Main/engine.cpp:6097` `SetStepFrequency(120)`). 코드의 `pow(x, frames)` 꼴 상수는 전부 "120 Hz 프레임당 계수"다. 시간상수 환산은 τ = −1 / (120·ln x).

| 프레임당 계수 | 0.80 | 0.85 | 0.89 | 0.90 | 0.92 | 0.93 | 0.94 | 0.95 | 0.97 | 0.98 |
|---|---|---|---|---|---|---|---|---|---|---|
| τ (초) | 0.037 | 0.051 | 0.072 | 0.079 | 0.100 | 0.115 | 0.135 | 0.163 | 0.274 | 0.413 |

---

## 0. 라이선스와 범위

- **[코드]** `LICENSE`는 Apache License 2.0 전문. `README.md`는 "코드만 이 저장소에 있고, 아트 에셋·레벨 같은 게임 데이터는 게임을 구매해야 합법적으로 얻을 수 있다", "원본 에셋을 배포하려면 Wolfire의 서면 허락이 필요하다"고 명시한다. 코드 일부를 쓰면 LICENSE 전문 포함, 수정 파일 표시, 저작권 고지 유지가 조건.
- **[코드]** 캐릭터 스크립트 `Data/Scripts/aschar.as`(15,576줄, AngelScript)는 **저장소 안에 들어 있고** 파일 머리말에 Apache-2.0 고지가 붙어 있다. 별도 사본을 찾을 필요가 없었다.
- **확인 못 한 것**: `Data/Animations/*.anm`(키포즈 바이너리)과 `r_movement.xml` 같은 블렌드 정의 XML은 저장소에 없다(게임 데이터). 그래서 **걷기/달리기 각각의 키포즈 개수, `ground_speed`·`run_bounce`·블렌드 좌표의 실제 숫자는 코드로 확인 불가**. GitHub 코드 검색과 웹 검색으로 공개 사본도 찾지 못했다. 에셋은 복사하지 않았다.

핵심 파일:

| 파일 | 역할 |
|---|---|
| `Data/Scripts/aschar.as` | 이동·기울기·IK·2차 모션·상태 전환 전부 |
| `Data/Scripts/aircontrols.as`, `fliproll.as`, `playercontrol.as` | 점프/공중, 구르기·플립, 입력 |
| `Source/Asset/Asset/syncedanimation.cpp` | 속도 동기 블렌드 그룹, 재생 주파수, **바운스** |
| `Source/Asset/Asset/animation.cpp` | 키포즈 보간(4점 스플라인), 블렌드, 리타겟 |
| `Source/Graphics/animationreader.cpp`, `animationclient.cpp` | 위상 전진, 크로스페이드, 레이어 |
| `Source/Objects/movementobject.cpp` | 스크립트 IK 함수의 C++ 이식판(`CDoFootIK` 등) |

참고: `aschar.as`의 `DoFootIK`, `DoHipIK`, `DrawArms` 등은 첫 줄에서 C++ 버전을 부르고 바로 return 하지만, 그 아래에 같은 로직의 스크립트 원본이 그대로 남아 있다. 상수는 양쪽이 일치함을 대조했다(차이 하나: C++ 쪽은 `arm_loose`에서 `threat_amount`를 추가로 뺀다).

---

## 1. 전체 구조 한 장 요약 [코드]

1. **게임플레이 먼저**: 캐릭터는 반지름 0.45 m 구(`_leg_sphere_size`)로 움직인다. 속도는 `v += 입력·35·dt` 뒤 `v *= exp(−35·dt / max_speed)` (`UpdateGroundMovementControls`, `ApplyPhysics`). 종단 속도 = `max_speed`(달리기 8 m/s, 절대 상한 12 m/s), 가감속 시간상수 = 8/35 ≈ 0.23 s. 걷기 키를 누르면 입력 크기가 0.2로 잘려 1.6 m/s가 된다(`kWalkSpeed = 0.2`).
2. **애니메이션은 그 속도를 읽기만 한다**: `UpdateAnimation`이 매 스텝 `speed_coord`와 `ground_speed` 두 블렌드 좌표에 `수평 속력 / 캐릭터 스케일`을 넣는다.
3. 엔진이 그 좌표로 포즈를 고르고(동기 블렌드 그룹), 위상을 전진시키고, 바운스를 더한다.
4. 스크립트가 다시 받아서 몸 전체 기울기 → 가슴·머리 스프링 → 발 IK → 골반 IK → 팔 물리 → 호흡 순으로 덧씌운다(`FinalAnimationMatrixUpdate`).

---

## 2. 항목별 분석

### a. 보행 주기 위상 전진 ("측량 바퀴")

**[코드]** 바퀴 반지름이라는 변수는 없다. 대신 블렌드 XML의 각 애니메이션에 `ground_speed` 속성(그 사이클이 원래 맞춰진 이동 속도)을 적고, 재생 주파수를 실제 속도에 비례시킨다.

- `AnimationReader::IncrementTime` (`animationreader.cpp`): `normalized_time += dt × 주파수 × speed_mult`, 1.0을 넘으면 감는다.
- 단일 애니메이션의 주파수 = `1000 / length(ms)` (`Animation::GetPeriod`).
- 그룹의 주파수 (`SyncedAnimationGroup::GetFrequency`):
  `f = mix( f_prev × v/gs_prev , f_next × v/gs_next , interp )`
  여기서 `interp = (coord − coord_prev) / (coord_next − coord_prev)` 는 `speed_coord` 상에서 이웃한 두 애니메이션 사이의 선형 비율.
- 즉 사이클 하나가 덮는 거리(보폭 2개) `S = gs × 주기`가 애니메이션마다 고정이고, **걷기와 달리기 사이에서는 1/S 를 선형 보간**한다 → 속도가 오르면 보폭이 걷기 값에서 달리기 값으로 매끄럽게 늘어난다. [추론: 위 식을 정리한 결과]
- 걷기·달리기 포즈 자체도 같은 `interp`로 선형 믹스(본 단위 위치 lerp + 회전 slerp). 두 애니메이션이 **같은 normalized_time을 공유**하므로 발 위상이 항상 맞는다.
- XML에 `<Overshoot>true`가 있으면 양 끝을 넘어서 외삽한다(달리기보다 빠를 때 포즈를 더 과장).
- 임계값: `_walk_threshold = 0.6` m/s 미만이면 idle, 이상이고 `feet_moving`이면 `"movement"` 그룹. `_stance_move_threshold = 5.0` m/s 미만 + 전투 대상 주시 중이면 사이클 대신 "스탠스 이동"(e 참고).
- 코드에 있는 `_run_threshold = 0.8`은 선언만 있고 쓰이지 않는다.
- 사소한 버그: `GetFrequency`에서 `next_freq_mult`를 1로 되돌리는 조건이 `prev_anim`을 두 번 검사한다. 동작에 큰 영향은 없음.

**[2차]** 강연 요약들은 이것을 "stride wheel / surveyor wheel"이라고 부르고, 포즈를 pass와 reach 두 종류로 설명한다([techarthub 정리](https://techarthub.com/first-do-no-harm-to-the-gameplay/), [Unity 포럼 스레드](https://discussions.unity.com/t/surveyor-wheel-technique/540745)). Unity 스레드의 재현 코드는 "이동 거리 ÷ 보폭 = 위상"으로 구현했는데, 실제 엔진 코드는 "속도 ÷ 기준 속도 × 기준 주파수"를 적분하는 형태라 수학적으로 같은 것이다.

### b. 키포즈 보간 곡선과 포즈 개수

**[코드]** `Animation::GetMatrices` (`animation.cpp`): 현재 시각 기준 **앞쪽 키 2개 + 뒤쪽 키 2개, 총 4개 키프레임**을 잡고(루프면 순환), 균일 **Catmull-Rom** 가중치로 섞는다.

```cpp
// Source/Asset/Asset/animation.cpp  GetCubicSplineWeights
weights[0] = 0.5f * (-interp_cubed + 2.0f * interp_squared - interp);
weights[1] = 0.5f * (3.0f * interp_cubed - 5.0f * interp_squared + 2.0f);
weights[2] = 0.5f * (-3.0f * interp_cubed + 4.0f * interp_squared + interp);
weights[3] = 0.5f * (interp_cubed - interp_squared);
```

- 본 변환은 `BlendFourBones`가 누적 가중 순차 믹스로 합친다(위치 lerp, 회전은 `Slerp`). 가중치 0과 3이 음수가 되므로 **키포즈를 살짝 지나치는 오버슛**이 자연히 생긴다. 스프링이 아니라 스플라인의 성질이다.
- 예외: 루트 오프셋(`center_offset`), 회전값, **IK 타깃(발·손) 변환은 선형 보간**이다(코드에 4점 블렌드가 주석 처리돼 있음). 발 목표는 오버슛하지 않게 한 것.
- 키 간격이 불균등해도 가중치는 인덱스 기준 균일 스플라인이다.
- 포즈 개수: `.anm` 파일이 없어 **코드로는 확인 불가**. 다만 바운스 코드가 `normalized_time > 0.5`면 0.5를 빼는 것으로 보아 한 사이클 = 좌우 두 걸음이고, 반 사이클마다 같은 모양이 반복된다는 전제가 깔려 있다.

**[2차]** 기본 로코모션 전체가 키포즈 13개라는 것([techarthub](https://techarthub.com/first-do-no-harm-to-the-gameplay/), [Unity 포럼](https://discussions.unity.com/t/an-indie-approach-to-procedural-animation-gdc-video-talk/538228)), 걷기·달리기가 각각 pass 1개 + reach 1개를 좌우 미러해서 4프레임 사이클이 된다는 것([TAMU 학생 재현](https://people.engr.tamu.edu/sueda/courses/CSCE450/2022F/projects/Peter_Castelein/index.html), [letsbuild 재현](https://letsbuild.gg/sketchpunk/overgrowth-gdc-inspired-animation-system-12im)). 재현자들은 선형 보간은 로봇 같고 큐빅으로 바꾸면 해결된다고 적는데, 이는 위 코드와 일치한다.

### c. 수직 바운스

**[코드]** `syncedanimation.cpp`의 `GetMatricesFromSyncedAnimation`. XML에서 `run_bounce` 속성이 붙은 애니메이션에만 적용된다.

```cpp
// Source/Asset/Asset/syncedanimation.cpp
anim_speed = max(anim_speed, 2.0f);              // 사이클 주파수(Hz), 하한 2
float time = (1.0f / anim_speed) * 0.5f;         // 한 걸음 시간 T
float initial_vel = -time * Physics::Instance()->gravity[1];
float anim_time = normalized_time;
if (anim_time > 0.5f) { anim_time -= 0.5f; }
float t = anim_time / anim_speed;                // 이번 걸음 경과 초
anim_output.center_offset[1] += (initial_vel * t + t * t * gravity[1]) * bounce_mult;
```

정리하면 (g = 9.8, `physics.h`):

**y(t) = run_bounce × g × t × (T − t)**,  T = 0.5 / 사이클 주파수

- 걸음마다 포물선 하나. t = 0과 t = T(정규화 시간 0, 0.5)에서 0이고 꺾인다(속도 불연속 = 착지 충격감). **정점은 걸음 한가운데(정규화 0.25, 0.75), 높이 = run_bounce × g × T² / 4**.
- 주파수는 a의 `v/ground_speed` 보정이 들어간 실제 값이므로, **빨리 뛸수록 T가 줄어 바운스 높이가 T² 로 줄어든다**. 느릴 때는 주파수 하한 2 Hz(T ≤ 0.25 s) 때문에 최대 0.153 m × run_bounce 에서 멈춘다.
- 식이 ½g가 아니라 g를 쓰므로 실제 탄도의 2배 곡률이고, `run_bounce`가 예술적 배율이다. 실제 값은 XML에 있어 미확인.
- 공중 그룹(`<InAir>true`)은 `center_offset`을 0으로 지운다.
- 걷기의 상하 움직임을 만드는 별도 수식은 없다. 포즈에서 나온다.

**[추론]** 발 착지와의 관계: 정규화 0·0.5에 놓인 키포즈가 몸이 가장 낮은 지지 순간(pass, 한 발이 몸 아래), 0.25·0.75가 양다리가 벌어진 체공(reach)일 가능성이 높다. 달리기에서 몸은 지지 중간에 가장 낮고 체공 중간에 가장 높기 때문. 키 배치는 데이터라 확정은 못 한다.

**[2차]** 강연 목차에 "bounce gravity" 단계가 따로 있다([techarthub](https://techarthub.com/first-do-no-harm-to-the-gameplay/)).

### d. 가속·속도에 따른 기울기

**[코드]** `HandleAccelTilt` + `UpdateTilt` (`aschar.as`), 적용은 `FinalAnimationMatrixUpdate` 앞부분.

```angelscript
// Data/Scripts/aschar.as  HandleAccelTilt (지상, 이동 상태)
target_tilt = this_mo.velocity * 0.5f / char_scale;
accel_tilt = mix((this_mo.velocity - old_vel) * 120.0f / ts.frames(),
                 accel_tilt, pow(0.95f, ts.frames()));
...
target_tilt += accel_tilt / char_scale;
// UpdateTilt
float _tilt_inertia = on_ground ? 0.9f : 0.95f;
tilt = tilt * pow(_tilt_inertia, frames) + target_tilt * (1 - pow(_tilt_inertia, frames));
```

- 기울기 벡터의 **길이가 "도" 단위 각도**, 방향이 기울 방향이다. 회전축 = `cross(up, tilt)`, 각도 = `|tilt| / 180 × π`, **회전 중심은 그 프레임의 질량중심**(발이 아니라 몸통 중심에서 돈다).
- 속도 항: **0.5° per m/s** → 달리기 8 m/s에서 정상 상태 4° 앞으로 숙임.
- 가속 항: `(Δv × 120 / frames)`는 m/s² 가속도이므로 **1° per m/s²**, 0.95/프레임 저역통과(τ ≈ 0.16 s).
- 최종 평활: 지상 0.9/프레임(τ ≈ 0.08 s), 공중 0.95(τ ≈ 0.16 s).
- 발이 안 움직이는 상태(착지 직후 등)면 목표 0, `accel_tilt *= 0.8^frames`.
- 방향 전환 시의 옆 기울기는 따로 없다. 속도 벡터가 옆으로 꺾이면 가속 벡터가 옆을 향하므로 같은 식에서 뱅킹이 나온다.
- 공중: `target_tilt = 수평속도 × 2.0`(도), 수직 속력이 8 m/s(`_tilt_transition_vel`) 미만이면 `sqrt(|vy|/8)`로 줄이고, 하강 중이면 부호를 뒤집는다(뒤로 젖힘). 낙하 속도 10 m/s 초과분 × 0.05 만큼 사인파 흔들림(진폭 10°, 5 rad/s·3 rad/s)을 섞는다.
- 점프 예비 동작 때는 `target_tilt = 점프 수평속도 × 2.0`, 벽 점프는 `tilt = velocity × 5.0`을 즉시 대입.

**[추론]** 정지에서 출발하면 가속이 35·e^(−t/0.23) m/s² 이므로 저역통과 후 가속 항의 정점은 약 15°(t ≈ 0.19 s), 그때 속도 항 2.3°가 더해진다. 멈출 때는 같은 크기로 뒤로 젖혀진다. 이 "출발 때 푹 숙였다가 4°로 돌아오는" 모양이 강연에서 말한 acceleration tilt의 실체다.

### e. 진행 방향을 향한 회전, 옆걸음·뒷걸음

**[코드]** `UpdateAnimation`.

- 속력 > 0.6 m/s이고 스탠스 이동이 아니면 **몸의 yaw를 속도 방향으로 초당 10 rad(≈ 573°/s) 등속 회전**시킨다(`turn_speed = ts.step() * 10.0f`). 남은 각이 한 스텝 회전량보다 작으면 스냅. 지수 보간 버전(0.8/프레임)은 주석 처리돼 있다.
- 예외: 현재 정면과 입력 방향(`target_velocity + 0.1 × 속도방향`)의 내적이 음수면, 아직 안 바뀐 속도 대신 입력 방향을 목표로 삼되 현재 각에서 ±0.6π(108°) 안으로 제한한다. 급반전 때 몸이 먼저 돌기 시작하게 하는 장치.
- 공중에서는 `InterpDirections(속도방향, 현재, 0.85^frames)`(τ ≈ 0.05 s). 벽에 닿았거나 플립 중이면 회전 안 함.
- `InterpDirections`(`interpdirection.as`)는 두 방향의 내적이 −0.8 미만이면 수직 방향을 경유해서 180° 반전 때 멈칫하지 않게 한다.
- **옆걸음·뒷걸음 전용 사이클은 없다.** 플레이어의 `WantsToWalkBackwards()`는 항상 `FORWARDS`를 돌려준다. 속도 방향으로 몸을 안 돌리는 경우는 "스탠스 이동"뿐이다:
  - 조건: 전투 대상을 주시 중이고 속력 < 5.0 m/s, 또는 붙잡힘/끌기, 또는 나이프 레이어 중, 또는 입력은 있는데 속력 < 0.6.
  - 이때는 사이클 대신 **idle(전투 자세) 포즈 + 절차적 발 딛기**(`HandleFootStance`, g 참고)로 어느 방향이든 움직인다. 대상을 향한 회전은 `1 − 0.9^frames`(τ ≈ 0.08 s).
- AI 순찰만 `WALK_BACKWARDS`/`STRAFE`를 쓰며, 뒷걸음이면 `−속도` 방향으로 `1 − 0.95^frames` 회전한다.

### f. 2차 모션

전부 `FinalAnimationMatrixUpdate`에서 그려지는 프레임마다 돈다(`num_frames` = 지난 그리기 이후의 120 Hz 스텝 수). 8스텝 넘게 밀리면 2차 모션을 리셋하고 건너뛴다.

**팔 지연 [코드]** `DrawArms` / `CDrawArmsImpl`: 팔꿈치·손목을 질점으로 둔 Verlet.

```angelscript
// Data/Scripts/aschar.as  DrawArms
float arm_drag = 0.92f;
float arm_loose = 1.0f - length(this_mo.velocity) / max_speed;   // 전투 idle 0, 공중 0.7, 플립 0
float arm_stiffness = mix(0.9f, 0.97f, arm_loose);
vec3 full_vel_offset = this_mo.velocity * time_step * num_frames;
vec3 vel_offset = ((p - old_p) - full_vel_offset) * pow(arm_drag, num_frames) + full_vel_offset;
p += vel_offset;
p += (target - p) * (1.0f - pow(arm_stiffness, num_frames));
```

- 캐릭터 이동분을 뺀 상대 속도에만 0.92/프레임 감쇠. 애니메이션 목표로 당기는 힘은 **전속력일 때 0.9(τ ≈ 0.08 s, 빳빳), 서 있을 때 0.97(τ ≈ 0.27 s, 축 늘어짐)**.
- 이후 길이 제약(위팔·아래팔)과 팔꿈치 경첩 제약을 0.75 강도로 1회. 키프레임의 `leftarm_blend`/`rightarm_blend` 상태값이 1이면 물리를 끄고 애니메이션 그대로(무기 공격·난간 등).
- 한 프레임에 10 m 넘게 튀면(순간이동) 물리 무시.

**가슴·머리 스프링 [코드]** `DoChestIK`, `DoHeadIK`: 시선 목표 각도를 스프링으로 따라간다.

| | 감쇠(프레임당) | 강성(프레임당) | 환산 ω, ζ [추론] |
|---|---|---|---|
| 가슴 | 0.93 | 0.5 | ω ≈ 7.7 rad/s, ζ ≈ 0.56 |
| 머리 | 0.90 | 0.8 | ω ≈ 9.8 rad/s, ζ ≈ 0.65 |

- 가슴 회전은 복부 위·아래 두 피벗에 절반씩, 머리는 목과 머리에 절반씩 나눠 준다. 가슴 좌우 ±1.0 rad, 머리 ±1.3 rad(토끼 외 종은 ×0.7), 상하 ±0.8 rad 제한. 머리 각속도 ±15 rad/s 제한.
- 매 프레임 목표에 잡음: 가슴 ±0.005 rad, 머리 ±0.001 rad(살아 있는 떨림).
- AI가 한가하게 서 있을 때는 가슴 감쇠 0.99·강성 0.03으로 풀려 아주 느리게 돈다.
- 가슴·머리를 돌린 뒤 **질량중심이 수평으로 밀린 만큼 상체 전체를 반대로 옮겨 균형 보정**(`GetCenterOfMassEstimate`).

**호흡 [코드]** `Breathe`: `목표 호흡속도 = 0.9 + 4.0 × (속력/max_speed)` rad/s(상한 5), 관성 0.999~0.99/프레임. 구르기 +1.0, 점프 +2.0 즉시 가산. `breath_amount = (sin(t)·0.5 + 0.5) × mix(0.5, 1, 호흡속도/5)`. 적용량(`CDisplayMatrixUpdateImpl` 등): 가슴 앞·위로 각 0.01 m + 0.05 rad 회전, 복부 0.008/0.005 m + −0.02 rad, 쇄골 0.01 m, 어깨 0.002~0.005 m, 목·머리 0.005/0.002 m.

**idle 체중 이동 [코드]** `FinalAnimationMatrixUpdate`: 0.7~4.0초마다 무작위 목표(좌우 = 양발 간격의 ±5%, 상하 ±0.005 m, 전후 ±0.01 m)를 뽑고 `vel *= 0.97; vel += (목표 − 현재) × 5 × dt`로 따라간다. 좌우 이동량 × 0.25 rad만큼 골반·가슴·머리를 함께 기울인다. `idle_stance_amount`(진입 0.94, 이탈 0.98/프레임)로 가중.

**웅크림 스프링 [코드]** `UpdateDuckAmount`: 아래 h 참고.

**액티브 랙돌 [코드]** `SetActiveRagdollFallPose` + `riggedobject.cpp`: 랙돌 중에도 애니메이션이 돌고, 그 포즈가 관절 모터 목표가 된다. 강도 = `min(0.8, 평균속도 × 0.1)`(빠르게 날아갈수록 몸을 가눔), 주변 4 m 안 표면이 가까우면 태아 자세·앞 짚기 레이어 불투명도를 올린다. 일어날 때는 랙돌 포즈 → 애니메이션을 부모 상대 공간에서 `ragdoll_fade_speed`(1~4 /s)로 선형 블렌드.

**귀·꼬리 [코드]** 같은 Verlet(감쇠 0.95). 우리 리그와 무관해 생략.

**[2차]** 강연 목차의 "spring damper interpolation between additive poses"가 웅크림·위협 자세 스프링에 해당([techarthub](https://techarthub.com/first-do-no-harm-to-the-gameplay/)).

### g. 발 IK와 발 딛기

**발 높이 맞춤 [코드]** `DoFootIK` / `CDoFootIKImpl` (지상일 때만):

- 발 위치에서 위 0.2 m → 아래 0.6 m로 반지름 0.05 m 구를 쓸어 지면을 찾는다.
- 지면 높이는 이전 값 ±0.1 m로 자른 뒤 0.8/프레임으로 평활(τ ≈ 0.04 s).
- 새 발 높이 = 지면 + (애니메이션상 발 높이 − 0.05). 즉 **애니메이션의 발 들림은 그대로 보존하고 바닥 기준만 옮긴다**.
- 발 회전: 지면 법선에 맞추되 가중치 = `max(0, 1 − (애니 발높이 − 0.05) × 4)`. 발이 0.3 m 이상 들려 있으면 정렬 안 함. 회전도 0.8/프레임 평활.
- 한쪽 발만 지면을 찾으면 그 보정량을 다른 발에도 준다. 둘 다 못 찾으면 `ik_failed`.
- 전체 가중치 = 키프레임에 저장된 IK 가중치 × (1 − `roll_ik_fade`).

**발 굴림(heel-toe) [코드]** 절차적 뒤꿈치→발끝 굴림은 **없다**. 발 방향은 키포즈 보간 + 위의 법선 정렬뿐이고, 발끝 본은 `RotateBoneToMatchVec(foot_base, foot_tip)`으로 방향만 맞춘다.

**무릎 튐 방지 [코드]** 다리를 늘이는 대신 **골반을 내린다**. `DoHipIK`:

- 포즈에서의 골반–발 거리(`target_leg_length`)를 기억해 두고, 발이 IK로 움직인 뒤 각 고관절을 "발에서 그 거리만큼" 떨어진 곳으로 옮긴다(2회 반복). 수평 위치는 원래대로 두고 높이만 바뀐다.
- 골반 기울임은 `max(0, 0.2 − 0.2 × 수평속력)` rad로 제한 → **1 m/s 이상이면 골반이 기울지 않는다**(서 있을 때 경사 적응용).
- 결과 오프셋을 0.95/프레임으로 평활(τ ≈ 0.16 s). 그래서 계단에서 골반이 부드럽게 따라온다.

`DrawLeg`: 해석적 2본 IK가 아니다. 애니메이션의 무릎·발목 위치를 새 골반→발 벡터에 맞춰 통째로 회전·균등 스케일한 다음, 뼈 길이 제약을 2회 반복 완화한다. 무릎 굽힘 방향이 포즈에서 그대로 오므로 무릎이 뒤집히지 않는다. 최대 신장 한계값 같은 것은 따로 없다.

**절차적 발 딛기(스탠스 이동) [코드]** `HandleFootStance`:

```angelscript
// Data/Scripts/aschar.as  HandleFootStance
const float step_speed = max(2.0f, length(temp_vel) * 1.5f + 1.0f);      // 초당 걸음 수
foot_info_target_pos[i] += temp_vel * time_step * 60.0f / step_speed;     // 반 걸음만큼 앞을 목표
...
foot_info_progress[i] += ts.step() * step_speed;
foot_info_height[i] = min(0.1f, sin(foot_info_progress[i] * 3.1415f) * length_squared(temp_vel) * 0.005f);
```

- 두 발이 다 붙어 있고 어느 발의 목표가 기존 위치에서 0.1 m 넘게 벗어나면, 포즈상 진행 방향 쪽에 놓인 발을 먼저 뗀다(옆으로 갈 때 가까운 발부터). 한 발이 닿으면 반대 발을 검사해 번갈아 딛는다.
- 발 궤적 = 옛 위치 → 목표 위치 선형, 높이 = `sin(π·진행) × v² × 0.005`(상한 0.1 m).
- 착지 순간 속력²에 따라 crouchwalk(<4) / walk(<20) / run 발소리 이벤트.
- 스탠스 이동이 꺼지면 오프셋을 스텝마다 ×0.9로 0에 수렴.

**[추론]** 달리기·걷기 사이클에서는 발 미끄럼을 막는 장치가 없다. a의 재생 속도 비례가 유일한 대책이고, 포즈가 `ground_speed`에 맞게 만들어졌다는 전제에 의존한다.

### h. 상태 전환

**[코드]** `AnimationClient::SetAnimation(path, fade_speed)` (`animationclient.cpp`): 이전 리더를 `fade_out` 목록에 넣고 **불투명도 1 → 0 선형, 초당 `fade_speed`** 로 내린다. 페이드 중인 이전 애니메이션도 계속 시간이 흐른다. 관성 블렌딩이나 속도 보존 오프셋은 **없다**.

| 전환 | fade_speed | 시간 |
|---|---|---|
| → movement, → idle | 5.0 | 0.20 s |
| → roll | 4.0 | 0.25 s |
| 착지 → idle | 10.0 | 0.10 s |
| → jump(공중) | 20.0 | 0.05 s |
| 난간 오름 → idle | 20.0 | 0.05 s |

- 루트 모션: 페이드 중에는 새 애니메이션의 이동·회전 델타를 불투명도만큼만 쓰고 나머지는 `delta_offset_overflow`에 쌓아 다음 프레임에 넘긴다(이동량 보존).
- 오버슛 페이드: `fade_speed`가 음수면 `sin(opac × 1.5π + π) × opac` 곡선을 쓰고 음수 구간에 0.3을 곱해 목표 포즈를 살짝 지나쳤다 돌아온다. 엔진에 기능은 있으나 `aschar.as`의 로코모션 전환에서는 쓰지 않는다.

부드러움의 실제 출처는 크로스페이드가 아니라 **스프링으로 움직이는 블렌드 좌표**다.

```angelscript
// Data/Scripts/aschar.as  UpdateDuckAmount
const float _duck_accel = 120.0f;
const float _duck_vel_inertia = 0.89f;
duck_vel += (target_duck_amount - duck_amount) * ts.step() * _duck_accel;
duck_vel *= pow(_duck_vel_inertia, ts.frames());
duck_amount += duck_vel * ts.step();
```

- `tall_coord = 1 − duck_amount`가 서기↔웅크림 포즈 블렌드 좌표. 환산하면 ω ≈ 11 rad/s, ζ ≈ 0.64의 부족감쇠 스프링 [추론] → 약간 지나쳤다 돌아온다. 위협 자세(`threat_coord`)도 같은 구조(가속 150~200, 관성 0.89).
- **점프 예비**: 점프 입력 시 `duck_vel = 30 × (1 − 0.6·duck)`로 스프링에 충격을 줘 푹 앉게 하고, 0.04 s(`_pre_jump_delay`) 뒤에 실제 상승 속도를 준다. 동시에 팔 레이어(`r_jump_arms.anm`, 불투명도 0.5, 페이드 2.0)를 얹는다.
- **공중 포즈**: `"jump"` 그룹을 `up_coord = −0.5 × (min(1.5, vy/5 + 0.5) + 0.5·jump_launch) + 0.5`로 블렌드. 즉 **수직 속도가 포즈를 고른다**(상승 포즈 ↔ 하강 포즈). `jump_launch`는 1에서 초당 2로 줄어드는 도약 스트레치. `tuck_coord`, `flail_coord`도 같이. 좌우 발은 점프마다 번갈아 미러. 공중에서는 발 IK 끔.
- **착지** (`Land`): 지면 쪽 속도 성분이 크면 `duck_amount = 1`, `duck_vel = 3.0`으로 두고 스프링이 일으켜 세운다. 수직 속도는 −10 m/s로 자름.
- **구르기** (`fliproll.as`): 진행 0→1을 초당 2.0(0.5 s), 속도를 12 m/s 쪽으로 0.95/프레임 믹스, 진행 0.8까지 웅크림 유지. 몸 회전은 포즈가 아니라 **질량중심 기준 축 회전**(`flip_modifier_rotation = flip_angle × 2π`)이고 각도는 가속 50·관성 0.89 스프링. 구르는 동안 볼록껍질 최저점이 바닥에 닿도록 루트를 올리고(`1 − (2|0.5 − 진행|)²` 가중), 질량중심이 중력보다 빨리 떨어지지 않게 한다. `roll_ik_fade`는 ±5 /s.
- **출발·정지**: 전용 전환 애니메이션 없음. 속도 모델(τ 0.23 s) + d의 가속 기울기 + 0.2 s 크로스페이드가 전부.

**[2차]** 강연의 원칙이 "게임플레이를 해치지 말 것"이고 반응성은 물리에 먼저 넣은 뒤 애니메이션을 얹었다는 것([techarthub](https://techarthub.com/first-do-no-harm-to-the-gameplay/), [Unity 포럼](https://discussions.unity.com/t/an-indie-approach-to-procedural-animation-gdc-video-talk/538228)). 코드 구조와 일치한다.

### i. 무기·아이템 레이어

**[코드]** 세 가지 층이 있다.

1. **사이클 교체**: 아이템 XML의 `anim_override`가 캐릭터의 `"movement"`, `"idle"` 경로를 바꿔치기한다(`item.cpp`, 매니페스트에 `r_weaponmovement.xml`, `r_spearmovement.xml` 존재).
2. **위상 동기 포즈 오버레이**: 아이템의 `anim_blend`가 지정되면 `AnimationReader::GetMatrices`가 **기본 애니메이션과 같은 normalized_time**으로 그 애니메이션을 뽑아 `add_mix(…, 1.0)`로 덮는다. 이름은 add지만 실제는 본별 가중치(`physics_weights`, 키프레임에 저장) × 알파의 **치환 블렌드**다. 가중치가 0인 본(다리)은 그대로, 1인 본(무기 든 팔)은 교체.
3. **일회성 레이어**: `AddLayer(path, fade_speed)` — 칼 뽑기/넣기(8.0), 줍기(4.0), 움찔(8.0~10.0), 나이프 베기(7.0), 점프 팔(2.0). 각 레이어가 독자 시간·페이드 인/아웃·불투명도 배율을 가지며 같은 본별 가중 치환으로 기본 포즈 위에 순서대로 얹힌다. 끝나면 스크립트 `LayerRemoved(id)` 콜백.

무기 자체는 키프레임에 "어느 본 기준 상대 변환"으로 들어 있어 손을 따라간다. f의 팔 물리는 `*_blend` 상태값으로 꺼진다.

---

## 3. 강연 요약과 코드의 대조

| 강연 단계 [2차] | 코드 위치 [코드] | 일치 여부 |
|---|---|---|
| 반응성 있는 이동 먼저 | `UpdateGroundMovementControls`, `ApplyPhysics` | 일치 |
| idle 포즈 + 속도 방향 회전 | `UpdateAnimation` 10 rad/s | 일치 |
| 가속 기울기 | `HandleAccelTilt` | 일치 (0.5°/(m/s) + 1°/(m/s²)) |
| stride wheel, pass/reach | `SyncedAnimationGroup::GetFrequency` | 개념 일치, 구현은 주파수 스케일 |
| 걷기·달리기 다중 속도와 블렌드 | `speed_coord` 선형 믹스 + 위상 공유 | 일치 |
| bounce gravity | `GetMatricesFromSyncedAnimation` | 일치, 2g 곡률 × 배율 |
| 큐빅 보간 | `GetCubicSplineWeights` | Catmull-Rom으로 확인 |
| 웅크림 포즈 + 스프링 댐퍼 | `UpdateDuckAmount`, `tall_coord` | 일치. 단 "additive"가 아니라 블렌드 좌표 |
| 키포즈 13개 | `.anm` 없음 | 확인 불가 |

읽지 못한 페이지: GitHub `wellwhy/anim_proc_gen` README(가져오기 서비스의 사이트별 한도에 두 번 걸림. 사이트가 거부한 것은 아님). 강연 영상 자체의 자막·전사본은 찾지 못했다.

---

## 4. 우리 경우(R15 블록 휴머노이드)로 옮기기

전제: 다리 길이 L = 1.57 스터드, 고관절 반폭 0.35, 걷기 4~7, 달리기 14~15, 스프린트 20 스터드/s. 루프 트랙을 미리 굽고 재생 속도를 실제 속도에 맞춤. 클라이언트에서 프레임당 관절 오프셋 가능. 이 절은 전부 **[추론]**(코드 상수를 우리 치수로 환산하거나 우리 쪽 설계로 제안한 것)이다.

### 4.1 환산 계수

- 속도 기준: 14.5 / 8 = **1.81 스터드 per Overgrowth 미터**. Overgrowth 상한 12 m/s × 1.81 = 21.7 로 우리 스프린트 20과도 맞는다. 길이·속도 상수는 ×1.81, 시간·각도·무차원 스프링 상수는 그대로 쓴다.
- Overgrowth도 `speed / GetCharScale()`로 속도를 체격에 맞춰 정규화하고, 리타겟 때 다리 길이 비율로 루트를 스케일한다(`animation.cpp` `Retarget`). 같은 방식이다.

| Overgrowth 상수 | 원래 값 | 우리 값 |
|---|---|---|
| idle 전환 속력 | 0.6 m/s | 1.1 스터드/s |
| 스탠스 이동 상한 | 5.0 m/s | 9 스터드/s |
| 가속 / 시간상수 | 35 m/s², 0.23 s | 63 스터드/s², 0.23 s |
| 속도 기울기 | 0.5°/(m/s) | **0.28°/(스터드/s)** → 걷기 5.5에서 1.5°, 달리기 14.5에서 4.0°, 스프린트 20에서 5.5° |
| 가속 기울기 | 1°/(m/s²) | **0.55°/(스터드/s²)**, 저역통과 τ 0.16 s → 0.08 s |
| 회전 속도 | 10 rad/s | 10 rad/s |
| 발 레이캐스트 | +0.2 / −0.6 m, 구 0.05 | +0.36 / −1.1, 구 0.09 스터드 |
| 지면 높이 변화 제한 | ±0.1 m | ±0.18 스터드 |
| 스탠스 발 들림 | min(0.1, sin·v²·0.005) m | min(0.18, sin(π p) · v² · 0.0028) 스터드 |
| 스탠스 걸음 속도 | max(2, 1.5v + 1) /s | max(2, 0.83v + 1) /s |
| 스탠스 발 떼는 거리 | 0.1 m | 0.18 스터드 |
| 호흡 가슴 이동 | 0.01 m, 0.05 rad | 0.018 스터드, 2.9° |

### 4.2 사이클에 구워 넣을 것

1. **포즈 보간 = Catmull-Rom.** 사이클당 키포즈 4개(pass-L, reach-L, pass-R, reach-R)를 정규화 시간 0, 0.25, 0.5, 0.75에 놓고 관절 회전은 4점 Catmull-Rom(쿼터니언은 순차 slerp 누적), **발 목표 위치만 선형**으로 보간해서 30~60 fps로 촘촘히 굽는다. Roblox 키프레임 이징에 맡기지 말고 굽는 쪽에서 계산해야 오버슛이 재현된다.
2. **걸음당 포물선 바운스.** 루트 Y에 `y(u) = A · 4u(1 − u)`, `u = frac(2 × 위상)`. 0과 0.5(pass)에서 0이고 꺾이며, 0.25·0.75(reach)에서 정점. Overgrowth 법칙 `A = k · g · T² / 4`(T = 한 걸음 시간)를 따르면 빠를수록 자동으로 낮아진다.
   - 달리기를 14.5 스터드/s, 사이클 0.50 s로 굽는다면 T = 0.25 s. Roblox 기본 중력 196.2로 k = 0.072를 잡으면 A ≈ 0.22 스터드(다리 길이의 14%). 취향에 따라 k 0.05~0.10.
   - 걷기에는 넣지 않는다(Overgrowth도 `run_bounce` 달린 것만). 걷기 상하는 다리 기하에서 나오게 둔다.
3. **정상 상태 기울기.** 각 사이클의 기준 속도에 해당하는 0.28°/(스터드/s)를 루트 피치에 굽는다(걷기 1.5°, 달리기 4°, 스프린트 5.5°). 회전 중심은 발이 아니라 몸통 중심.
4. **호흡**은 idle 트랙에 굽되 주기를 0.9 rad/s(약 7초)로. 달리기 직후 빨라지는 것까지 원하면 4.3으로.
5. **팔 지연의 근사.** 물리를 못 돌리는 원격 캐릭터용으로, 아래팔 위상을 위팔보다 사이클의 8~12% 늦게 굽는다(τ 0.08 s 1차 지연은 0.5 s 사이클에서 위상 약 45° = 12% 지연. 거기서 시작해 눈으로 조정).
6. **공중 포즈 2장**(상승·하강)을 따로 굽고 수직 속도로 가중치를 고른다(4.3-6).

제안 사이클 표(우리 설계안, 조정 전제):

| 사이클 | 기준 속도 | 사이클 길이 | 사이클당 거리 S | 한 걸음 | 바운스 A |
|---|---|---|---|---|---|
| 걷기 | 5.5 | 0.60 s | 3.3 | 1.65 (1.05 L) | 없음 |
| 달리기 | 14.5 | 0.50 s | 7.25 | 3.63 (2.3 L) | 0.22 |
| 스프린트(선택) | 20 | 0.42 s | 8.4 | 4.2 (2.7 L) | 0.16 |

주의: 다리 1.57로 발이 바닥에 붙어 있을 수 있는 거리는 2L·sin(35°) ≈ 1.8 스터드뿐이다. 달리기 한 걸음 3.63 중 절반은 체공이어야 미끄러지지 않는다. 그래서 reach 포즈는 두 발이 다 떠 있는 포즈로 그려야 하고, 바운스 정점이 거기에 와야 한다. Overgrowth 방식이 블록 캐릭터에 잘 맞는 이유다.

### 4.3 매 프레임 코드로 돌릴 것

1. **재생 속도와 걷기↔달리기 블렌드.** 두 트랙을 같은 길이(정규화 1.0)로 굽고 동시에 재생, 같은 `TimePosition` 비율을 유지한다.
   ```lua
   local k = math.clamp((v - V_WALK) / (V_RUN - V_WALK), 0, 1)
   local cyclesPerSec = v * ((1 - k) / S_WALK + k / S_RUN)   -- 1/S 를 선형 보간
   walkTrack:AdjustWeight(1 - k); runTrack:AdjustWeight(k)
   walkTrack:AdjustSpeed(cyclesPerSec * LEN); runTrack:AdjustSpeed(cyclesPerSec * LEN)
   ```
   v < 1.1 이면 idle로 0.2 s 페이드. 스프린트 트랙을 따로 안 만들면 달리기 트랙을 v/14.5 배속(20에서 1.38배)으로 돌린다.
2. **바운스 높이 보정(선택).** 구운 A는 기준 속도용이다. 배속이 달라지면 `ΔY = (A_ref · (1/rate² − 1)) · 4u(1 − u)`를 루트 관절에 더해 T² 법칙을 맞춘다. 스프린트에서 A가 0.22 → 0.115로 낮아진다. 느린 쪽은 Overgrowth처럼 T ≤ 0.25 s로 자른다.
3. **가속 기울기.** `a = (v − v_prev) / dt`를 τ 0.16 s 저역통과 → × 0.55°/(스터드/s²) → 구운 속도 기울기와의 차분만 더함 → 전체를 τ 0.08 s로 한 번 더 평활. Humanoid의 가속이 Overgrowth(τ 0.23 s)보다 급하면 각도가 과해지므로 **±12~15°로 자르거나** 실제 가속을 측정해 계수를 낮춘다(측정 필요).
4. **몸 회전.** 속도 방향으로 10 rad/s 등속. 급반전(정면·입력 내적 < 0)이면 입력 방향을 목표로. `Humanoid.AutoRotate`를 끄고 직접 돌리거나, 켠 채로 상체 yaw만 보정.
5. **착지·점프 웅크림 스프링.** `x'' = 120(target − x)`, 속도에 프레임당 0.89(120 Hz 기준, dt 보정은 `0.89^(dt·120)`). 착지 시 x = 1, x' = 3. 점프 입력 시 x' = 30을 주고 0.04 s 뒤 상승. x를 웅크림 트랙 가중치 또는 골반 Y 오프셋(1 = −0.4 스터드 정도에서 시작)에 연결.
6. **공중 포즈 선택.** `up = clamp(vy / v_jump + 0.5, …)`로 상승·하강 트랙 가중치. 진입 페이드 0.05 s, 착지 후 idle 0.1 s.
7. **팔 Verlet(로컬 플레이어만).** 팔꿈치·손목 질점, 상대속도 감쇠 `0.92^(dt·120)`, 목표 당김 `1 − s^(dt·120)`에서 s = lerp(0.9, 0.97, 1 − v/v_max). 무기 든 팔은 끔.
8. **머리·가슴 시선 스프링.** 머리 ω 9.8·ζ 0.65, 가슴 ω 7.7·ζ 0.56, 각각 목/머리·허리/가슴에 절반씩.
9. **스탠스 이동(락온 옆걸음·뒷걸음).** v < 9 이고 락온이면 사이클을 끄고 전투 idle + 4.1 표의 발 딛기. Overgrowth에는 옆걸음 사이클이 없으니 이것이 그쪽 방식 그대로다.
10. **발 IK.** 평평한 던전 바닥이면 생략 가능. 계단·경사에서만 4.1 표 값으로 발 높이 + 골반 내리기(τ 0.16 s)를 켠다.

구현 메모(Roblox 일반 지식, 미검증): Animator가 `Motor6D.Transform`을 매 프레임 덮어쓰므로 절차 오프셋은 `RunService.PreSimulation`(구 Stepped)에서 `Transform`에 곱하거나 `C0`에 넣는다.

### 4.4 가져오지 않을 것

- 액티브 랙돌, 구르기의 볼록껍질 접지 보정, 귀·꼬리 물리: 우리 리그·장르에 과함.
- 관성 블렌딩류: Overgrowth에도 없다. 0.05~0.25 s 선형 페이드 + 스프링 좌표로 충분하다는 것이 이 코드의 결론.
