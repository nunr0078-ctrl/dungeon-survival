# 05. Roblox 엔진/구현 조사 — Locomotion v3

- 조사일: 2026-12-14 (Roblox Studio 0.750 기준 문서/API 덤프)
- 조사 방법: create.roblox.com 공식 문서(= GitHub `Roblox/creator-docs` 2026-12-12 커밋을 직접 읽음), DevForum 공지/버그 스레드, 엔진 API 덤프(`MaximumADHD/Roblox-Client-Tracker`, 버전 0.750.0.7502041), 공개 저장소 코드 열람(실행하지 않음).
- 표기 규칙
  - **[확인·문서]** 공식 문서에 명시
  - **[확인·스태프]** Roblox 스태프의 DevForum 글
  - **[확인·코드]** Roblox 기본 스크립트/Studio 내장 플러그인/API 덤프/공개 저장소 코드에서 직접 확인
  - **[커뮤니티]** 개발자 보고(스태프 확인 없음)
  - **[미확인]** 근거를 찾지 못함 → Studio 실측 필요
- 원문은 모두 의역했다. 코드 조각은 "스케치"이며 Studio에서 검증 전이다.

---

## 0. 한 장 요약 (가장 안전한 경로)

| # | 문제 | 지금 당장(현 Locomotion 모듈 유지) | 중기(스파이크 후 결정) |
|---|---|---|---|
| 1 | 위상 어긋남 | 모든 이동 클립을 **같은 발 위상으로 시작 + 같은 정규화 주기 속도**로 재생. `TimePosition`은 트랙 시작 시와 오차가 임계값을 넘을 때만 보정. 가중치 0 금지(최소 0.0001~0.001) | Animation Graph의 Blend2D(Synced)로 교체 |
| 2 | 무기 홀드 시 팔 굳음 | Action 우선순위 홀드 트랙을 **가중치 0.5~0.7**로 재생 → 남은 가중치만큼 이동 트랙의 팔 스윙이 섞임(스태프 확인 규칙) | Graph의 Mask + Over/Add |
| 3 | 가감속·린·뱅킹 | 입력 벡터 크기를 클라이언트에서 스무딩(WalkSpeed는 건드리지 않음) + `Transform` 후곱 절차적 린 | (보류) CCL/ControllerManager |
| 4 | 복제 | 트랙 재생/가중치/속도는 엔진이 복제. 절차적 포즈(`Transform`)는 복제 안 됨 → **각 클라이언트가 주변 캐릭터에 대해 직접 계산** | Graph는 파라미터만 자동 복제 |
| 5 | AJU 대응 | 관절을 클래스 무관 헬퍼로 찾고 `Transform`만 쓴다. C0/C1 쓰기 금지. 2027-02-18 강제 전환 전 테스트 | — |

핵심 일정: **2027-02-18에 모든 R15 게임에 AJU 강제 적용, 옵트아웃 속성 삭제** [확인·스태프].

---

## 1. 수동 블렌딩 트랙의 위상 동기화

### 1.1 무엇이 복제되는가

| 항목 | 복제 여부 | 근거 |
|---|---|---|
| `Play` / `Stop` (플레이어 자기 캐릭터의 Animator, 클라이언트에서 호출) | 복제됨. 단 Animator가 서버에서 생성되어 복제된 것이어야 함(클라이언트에서 만든 Animator의 트랙은 복제 안 됨) | [확인·문서] Animator:LoadAnimation |
| `AdjustSpeed` | 복제됨. 기본 Animate 스크립트가 이동 속도에 맞춰 매번 호출하며 다른 플레이어에게 보이는 것이 이 경로. 값이 바뀔 때마다 전송되어 수신 대역폭이 늘었다는 보고 있음 | [확인·코드] 기본 Animate / [커뮤니티] 2155785 |
| `AdjustWeight` | 복제됨. 단 (a) **정확히 0**으로 내리면 다른 클라이언트에서 트랙이 멈춘다는 오래된 보고, (b) 27개 트랙을 0.1초 간격으로 갱신하면 서버 쪽 가중치 합이 1 미만으로 떨어졌다는 보고(전송 누락/지연 추정) | [커뮤니티] 31594, 236941, 351135 |
| `TimePosition` | **복제 안 됨**. 속성 태그가 NotReplicated. 스트리밍으로 늦게 도착한 모델의 재생 위치가 서버와 안 맞는 문제에 대해 스태프가 "의도된 동작이며 Server Authority에서 지원 예정"이라고 답변(2025-12-03) | [확인·코드] API 덤프 / [확인·스태프] 2056629 |
| `Priority` | 과거 미복제 → 2022년 수정 예고. 현재 상태는 **[미확인]**. 자산(KeyframeSequence)에 우선순위를 구워 넣는 편이 안전 | [확인·스태프] 1320674 |
| `Looped` | 런타임 변경이 복제되지 않는다는 제목의 버그 스레드가 장기간 존재(본문은 열람하지 못함, 현재 상태 **[미확인]**) → 자산에 구워 넣기 | [커뮤니티] 192406 |
| `WeightCurrent/WeightTarget/Speed/IsPlaying/Length` | 읽기 전용·미복제(각 피어가 따로 계산) | [확인·코드] API 덤프 |

참고: Animator에는 숨겨진 복제 이벤트(`OnCombinedUpdate`: playState, fadeTime, weight, speed, timePosition, priority, looping 인자)가 있다 [확인·코드, API 덤프]. 인자 목록에 timePosition이 있으나 언제 전송되는지는 **[미확인]** — 우리 코드는 TimePosition 복제에 의존하면 안 된다.

### 1.2 TimePosition을 매 프레임 써도 되는가

- 문서상 지원되는 동작: 재생 중인 트랙에 한해 원하는 시점으로 점프시킬 수 있다 [확인·문서]. `Play` 직후에 설정해야 한다.
- 비용: 공식 수치 없음 **[미확인]**. 매 프레임 덮어쓰기는 비싸다는 2020년 커뮤니티 언급이 있으나 측정값은 없다.
- Roblox 자신의 사용 방식 [확인·코드, 기본 Animate 스크립트 2종]:
  - 구형 R15 Animate: walk 트랙의 끝 키프레임에 도달하면 walk/run 두 트랙의 TimePosition을 0으로 되돌려 재동기화.
  - 스트레이핑 지원 Animate(`humanoidClassicAnimate.lua`): 그룹에서 재생 중인 트랙의 TimePosition을 읽어, **새로 시작하는 트랙에만** 그 값을 대입. 이후에는 그룹 전체에 **동일한 AdjustSpeed 값**을 줘서 위상을 유지(= 모든 방향 클립의 길이가 같다는 전제).
- 마커/이벤트: TimePosition 점프 시 마커가 건너뛰어지거나 중복 발화하는지에 대한 공식 설명 없음 **[미확인]**. 모바일에서 `TimePosition=0`+`AdjustSpeed(0)` 조합이 다른 플레이어 화면에서 어긋났다는 보고 [커뮤니티] 3074563.
- 결론: **매 프레임 쓰지 말 것.** 시작 시 1회 + 오차 임계 초과 시에만.

### 1.3 가중치 0 트랙은 계속 진행되는가

- 상위 우선순위 트랙에 완전히 가려진 하위 트랙도 실시간으로 계속 진행된다 [확인·스태프] 1320674/356 (2022-03-10).
- 가중치를 0으로 두거나 정지시키면 다음 재생 때 순간적으로 기본 자세가 보일 수 있어, 스태프는 0 대신 0.0001 수준으로 낮춰 두기를 권했다. 이때 억제된 트랙도 프레임당 평가 비용은 그대로 든다 [확인·스태프] 1320674.
- 기본 Animate도 최솟값 0.0001을 쓰며, 주석에 "애니메이션이 멈추지 않을 만큼"이라는 취지로 적혀 있다 [확인·코드].
- 정확히 0일 때 로컬에서 계속 진행되는지는 **[미확인]**(다른 클라이언트에서 멈춘다는 보고는 있음). → **0을 쓰지 않는다.**
- `Stop()` 이후에는 `AdjustWeight`가 기대대로 동작하지 않으므로 다시 `Play`해야 한다 [확인·문서].

### 1.4 권장 알고리즘 (현 모듈 유지 시)

원칙: **위상은 TimePosition이 아니라 "속도"로 잠근다.** 속도는 복제되고 TimePosition은 복제되지 않기 때문이다.

1. 제작 규칙(우리 코드 생성기에서 강제)
   - 모든 이동 루프의 t=0을 같은 발 접지(예: 왼발 착지)로 맞춘다. 1주기 = 2걸음.
   - 같은 보행 단계(walk f/b/l/r, run f/b/l/r)는 **길이를 동일하게** 만든다. 이것이 Roblox 기본 스트레이핑 스크립트의 전제다 [확인·코드].
   - walk↔run처럼 주기가 다른 조합은 아래 "가상 주기"로 처리.
2. 런타임 (Animation Graph의 Blend1D/2D `Synced` 정의와 같은 방식 [확인·문서])
   - 이동 그룹의 정규화 가중치 w_i(합 1), 길이 L_i, 제작 속도 벡터 v_i.
   - 가상 주기 D = Σ w_i·L_i
   - 전역 배율 g = 실제 속도 / |Σ w_i·v_i| (기본 스크립트도 가중 평균 속도 벡터의 크기로 나눈다 [확인·코드])
   - 각 트랙 속도 s_i = g · L_i / D → 모든 트랙의 정규화 위상 속도가 g/D로 동일.
   - idle은 동기 그룹에서 제외.
3. 보정
   - 마스터 = 가중치 최대 트랙. φ = TimePosition/Length.
   - 다른 트랙의 위상 오차 e(−0.5~0.5로 감싼 값)가 0.02~0.03 주기를 넘으면 그 트랙만 `TimePosition = φ·L`. 점검 주기 5~10Hz면 충분.
   - 트랙을 새로 `Play`한 직후에는 항상 그룹 위상으로 맞춘다(기본 스크립트와 동일).
4. 전송 절약 (기본 스크립트의 임계값 [확인·코드])
   - 방향 변화 제곱 > 0.001, 속도 변화 > 0.01, 또는 마지막 갱신 후 1초 경과 시에만 `AdjustWeight/AdjustSpeed` 호출.
   - 기여도 10% 미만 트랙은 잘라내고 재정규화, 같은 사분면의 클립만 섞는다.
   - 페이드 시간 0.2초.
5. 발소리: 마커 대신 **마스터 위상이 0.0/0.5를 지날 때** 발화하도록 구현하면 TimePosition 보정·블렌딩과 무관하게 안정적이다(Graph의 블렌드 노드도 최고 가중치 입력의 이벤트만 전달한다 [확인·문서]).

```lua
-- 스케치: 위상 잠금 (Studio 검증 전)
local function wrap(x) return x - math.floor(x + 0.5) end
local function syncGroup(group, actualSpeed)        -- group[i] = {track, w, authoredVel(Vector2)}
	local D, V = 0, Vector2.zero
	for _, e in group do D += e.w * e.track.Length; V += e.authoredVel * e.w end
	if D <= 0 or V.Magnitude < 1e-3 then return end
	local g = actualSpeed / V.Magnitude
	local master = group[1]
	for _, e in group do if e.w > master.w then master = e end end
	local phi = master.track.TimePosition / master.track.Length
	for _, e in group do
		local s = g * e.track.Length / D
		if math.abs(s - (e.lastSpeed or -1)) > 0.01 then e.track:AdjustSpeed(s); e.lastSpeed = s end
		if e ~= master and math.abs(wrap(e.track.TimePosition / e.track.Length - phi)) > 0.025 then
			e.track.TimePosition = phi * e.track.Length   -- 로컬 전용(복제 안 됨)
		end
	end
end
```

원격 클라이언트에서는 TimePosition 보정이 전달되지 않으므로, 위상 일치는 "동시에 시작 + 같은 정규화 속도"에만 의존한다. 그래서 1번 제작 규칙이 가장 중요하다.

---

## 2. Animation Graphs (2026)

### 2.1 출시 현황

| 날짜 | 내용 | 근거 |
|---|---|---|
| 2026-04 초(추정) | Studio 베타. 공지 1쪽은 열람 실패, 5쪽 답글 날짜가 4/4~4/8 | [커뮤니티 답글] 4554788 |
| 2026-07-15 | 정식 출시(라이브 게임 사용 가능) | [확인·스태프] 4739840(2쪽 답글), 4921939 |
| 2026-10-08 | State Machine + Luau Expression 베타 | [확인·스태프] 4921939 |
| 2026-11-19 | State Machine/Expression 정식 출시. 선택 계열 노드의 루프 클립 이중 진행, 리스폰 시 메모리 누수 등 수정 | [확인·스태프] 4997058 |
| 2026-12-08 | "High-Fidelity Motion" Studio 베타: 모션 매칭, 루트 모션, 150개 이상 신규 클립, 시작/정지 전용 동작. CCL 필수, 애니메이션 교체 미지원 | [확인·스태프] 5023799 |

### 2.2 노드 (`Enum.AnimationNodeType`) [확인·문서]

| 노드 | 요점 |
|---|---|
| Clip | `AnimationClip` 자산 참조. Speed, Reverse, Trim, PlayMode(Loop/PingPong/OnceAndHold/OnceAndReset). 클립 안의 마커를 이벤트로 방출 |
| Blend1D | 축 위 가장 가까운 두 입력을 선형 보간. 범위 밖은 외삽. **PhaseSync: Synced(기본)/Unsynced** |
| Blend2D | Cartesian 또는 **Polar(X=방향 라디안, Y=크기)**. PhaseSync 동일. 입력 최대 32개 |
| Mask | **관절별 가중치**(부분 가중치 = 페더링 가능). Invert 옵션. 마스크는 노드 자식 ObjectValue의 속성(attribute)으로 저장 |
| Over | Base 위에 Over 포즈를 덮음. Weight(비클램프). Mask와 결합하면 마스크 밖 관절은 Base가 그대로 보임 |
| Add / Subtract | 가산 블렌딩. Subtract(A − w·B)로 가산 포즈를 만들어 Add로 얹는 구조 |
| Composite | Base 위에 여러 레이어를 핀 순서대로 접음. 레이어별 BlendMode(Over/Add/Subtract)와 Weight |
| OneShot | Trigger가 false→true가 되는 순간 1회 재생 후 복귀. 전환 시간 기본 0.15초 |
| Speed | 하위 그래프의 dt 배율 |
| Select / PrioritySelect / Sequence / RandomSequence / StateMachine | 전환 계열 |

- Synced의 정의: 활성 입력들의 가중 평균으로 "가상 길이"를 계산하고 각 입력의 시간 진행을 조정해 길이가 다른 클립도 같은 위상으로 수렴시킨다 [확인·문서]. → 문제 (1)의 정공법.
- 상체 오버레이 가능 여부: **가능**. Clip(홀드) → Mask(팔 1.0, 어깨/상체 0.3~0.5 등) → Over(Base=이동 Blend2D). 부분 가중치 지원 [확인·문서].
- API 덤프에는 전환 유형 열거형(CrossFade/InertialBlend/DeadBlend)과 FeatureMatch 관련 플래그가 보이나 문서에는 없음 **[미확인]**.

### 2.3 한계 [확인·문서]

- 하드 한계(초과 시 로드 실패): 노드 256, 중첩 평가 깊이 16, Blend2D 입력 32, 파라미터 이름/문자열 값 50자, 상태 64, 상태당 전환 8.
- 소프트 한계: 파라미터 16개(초과 시 예측 오차·Server Authority 예산 초과 가능).
- 전환 곡선은 Linear와 CubicV2만 지원.
- 성능 수치는 공식 발표 없음 **[미확인]**. NPC 수백 개 규모 질문에 스태프 답변 없음(2026-11-26).

### 2.4 파라미터와 복제 [확인·문서]

- `track:SetParameter(name, value)` / `GetParameter` / `GetParameterDefaults`. NaN/Inf는 0으로 치환.
- 복제 방식은 `Workspace.AuthorityMode`에 따름.
  - **Automatic**: 플레이어 캐릭터는 소유 클라이언트가 그래프를 구동. `SetParameter` 값이 다른 피어로 자동 복제(한 프레임 내 여러 호출은 마지막 값만). 다른 클라이언트는 전송 간격+지연만큼 늦게 본다. 추가 스크립트 불필요.
  - **Server**: 서버가 그래프 전체를 시뮬레이션하고 내부 노드 상태(경과 시간, 선택, 전환 진행도, RNG 시드)까지 복제. 소유 클라이언트는 예측 모드 사용.
- 동기화된 블렌드스페이스는 재생 시간 하나만 복제한다. 조건: 하위 클립이 모두 루프, 속도 1, 역재생·트림 없음. → 속도 조절은 클립별 Speed가 아니라 **블렌드 위에 Speed 노드**로 한다.
- 원격 클라이언트도 그래프를 로컬에서 평가하므로 위상 동기화가 각 피어에서 구조적으로 보장된다(수동 트랙 방식보다 원격 화면 품질이 좋아지는 지점).

### 2.5 클립으로 KeyframeSequence를 쓸 수 있는가

- Clip 노드는 `AnimationClip` 자산을 참조하며, `AnimationClip`의 하위 클래스는 KeyframeSequence, CurveAnimation, AnimationGraphDefinition이다 [확인·문서 + 확인·코드 API 덤프]. 공식 예제의 기본 걷기/손 흔들기 ID(507777826 등)도 일반 애니메이션 자산이다.
- 따라서 Open Cloud로 올린 KeyframeSequence 자산 ID를 Clip 노드의 `AnimationId`에 넣는 것은 문서상 문제 없음. 단 "Open Cloud 업로드본으로 실제 확인"은 **[미확인]** → 스파이크에서 검증.

### 2.6 UI 클릭 없이 만들 수 있는가 (핵심 질문)

확인된 사실:

1. 그래프는 **일반 인스턴스 트리**다. 루트 `AnimationGraphDefinition`(AnimationClip 하위, API 덤프상 NotCreatable 태그 없음) 아래에 `AnimationNodeDefinition`(NodeId, NodeType)들이 있고, 연결은 **핀 이름과 같은 Name을 가진 자식 ObjectValue**(Value=소스 노드)로 표현한다. 가변 입력 노드는 `AddInputPin()`/`SetOrderedInputPinNames()`로 핀을 등록한다. 노드 속성(AnimationId 등)은 노드의 attribute, 입력별 속성(Blend1D의 Position 등)은 해당 ObjectValue의 attribute다 [확인·문서 AnimationNodeDefinition].
2. 이 메서드들은 보안 제한이 없다(일반 스크립트 접근 가능) [확인·코드 API 덤프].
3. Studio 에디터 자신도 `Instance.new`로 이 트리를 만들어 `ServerStorage.RBX_ANIMSAVES/<캐릭터명>/<그래프명>`에 둔다 [확인·코드: 내장 AnimationEditor 패키지의 문자열 상수와 생성되는 Animate 스크립트 템플릿].
4. 미게시 그래프는 `AnimationClipProvider:RegisterAnimationClip(graphInstance)`로 임시 ID를 받아 `Animation.AnimationId`에 넣고 재생한다. Studio 전용, 프로세스 로컬 [확인·코드: 생성 Animate 템플릿 / 확인·문서: RegisterAnimationClip].
5. 스태프가 Studio MCP로 그래프·상태 머신·표현식을 바로 만들 수 있어야 한다고 답변(2026-11-20) [확인·스태프] 4997058.

미확인 사항:

- 파라미터 바인딩의 정확한 직렬화 형식(에디터 내부 코드에 `param::<이름>` 형태의 와이어 이름과 파라미터 정의 인스턴스가 보이지만 문서화되어 있지 않음) **[미확인]**.
- 에디터가 노드 템플릿을 얻는 `AnimationClipProvider:GetAnimationNodeDefinition`은 RobloxScriptSecurity라 우리 스크립트에서 호출 불가 [확인·코드]. NodeType을 설정하면 고정 핀이 기본값으로 초기화된다는 문서 설명에 의존해야 함.
- **게시 경로**: 문서는 에디터에서 게시해 자산 ID를 받는다고만 설명. Open Cloud Assets API에 그래프 rbxm을 Animation 타입으로 올릴 수 있는지, `AssetService:CreateAssetAsync`로 되는지 **[미확인]**. (Open Cloud의 Animation 타입은 rbxm/rbxmx를 받지만, Studio 밖에서 편집한 파일은 업로드/동작이 안 될 수 있다고 명시 [확인·문서].)
- 우리가 직접 생성한 rbxm 파일로 그래프를 만드는 방식 **[미확인]**(위 경고 때문에 권장하지 않음. Studio 안에서 스크립트로 인스턴스를 만드는 쪽이 안전).

권장 스파이크(반나절):

1. 에디터 UI로 최소 그래프(Blend2D + Speed + Mask + Over, 파라미터 3개)를 한 번 만들고, 그 인스턴스 트리와 attribute를 스크립트로 덤프해 형식을 확정한다.
2. 같은 트리를 스크립트(execute_luau)로 재현 → `RegisterAnimationClip`으로 Studio에서 재생 확인.
3. 게시를 스크립트/Open Cloud로 시도. 실패하면 "게시만 UI 1회 클릭"으로 타협 가능한지 판단.

### 2.7 출시 이후 보고된 문제

| 날짜 | 문제 | 상태 |
|---|---|---|
| 2026-04-08 | Blend2D 크기 값이 입력 사이에 있을 때 몇 번 루프 후 클립이 과속. 보고자는 일부 블렌드를 Unsynced로 바꿔 회피 | 스태프 답변 없음, 미해결 [커뮤니티] 4564132 |
| 2026-04-30 | Blend1D에 같은 Position 입력이 둘이면 첫 입력만 사용(사용자 실수였음, 경고 로그 출력) | 해결 [커뮤니티] 4606256 |
| 2026-05-24 | 이름에 공백이 있는 파트로 마스크 생성 시 오류 | 5/28 수정 [확인·스태프] 4651068 |
| 2026-07-17 | Server Authority + 큰 그래프에서 attribute 페이로드 1024바이트 초과 오류 | 이후 대역폭 개선 공지 [확인·스태프] 4739840, 4921939 |
| 2026-08-23 | MaskParameter가 Mask 속성을 바꾸지 못함(에디터·스크립트 모두) | 스태프 답변 없음 [커뮤니티] 4825996 → **마스크는 고정값으로 설계** |
| 2026-11-09 | 서버에서 설정한 Trigger 파라미터가 클라이언트에서 누락, 로드 직후 `GetParameterDefaults`가 빈 테이블 | 12/01 수정 배포 [확인·스태프] 4983906 |
| 2026-11-28 | 영향 관절이 서로 다른 클립 간 전환이 페이드 없이 스냅 | 스태프 답변 없음 [커뮤니티] 5007378 → **모든 클립에 같은 관절 집합을 키로 넣을 것** |

판단: 기능은 문제 (1)(2)(4)에 정확히 맞지만 출시 5개월 차이고 미해결 버그가 남아 있다. **현 모듈을 1.4절 방식으로 먼저 고치고, 그래프는 스파이크로 병행 검증**하는 것이 안전하다. 그래프도 하나의 AnimationTrack으로 로드되므로(우선순위 속성 보유) 공격 트랙(Action2)과의 공존은 기존 우선순위 규칙을 따를 것으로 보이나 실측 필요 **[미확인]**.

---

## 3. 우선순위 간 관절별 부분 블렌딩

### 3.1 규칙

- 우선순위 순서: Action4 > Action3 > Action2 > Action > Movement > Idle > Core [확인·문서].
- 같은 우선순위 안에서는 가중치로 섞는다 [확인·문서]. 합이 1을 넘으면 정규화된다(0.5짜리 4개 → 각 0.25) [확인·스태프] 1320674.
- **상위 우선순위 트랙의 가중치가 1 미만이면, 그 트랙이 움직이는 관절에서 하위 우선순위 트랙이 남은 가중치를 채운다**(예: 상위 0.9면 하위가 0.1). 상위가 1.0이면 공유 관절에서 하위는 기여 0이지만, 상위 트랙이 건드리지 않는 관절은 하위가 그대로 구동한다 [확인·스태프] 1320674/356 (AllYourBlox, 2022-03-10).
- 따라서 질문의 예: Action 팔 트랙 0.6 → 그 팔 관절에서 Movement 달리기 트랙이 0.4 기여. **맞다.**

### 3.2 주의점

- 기본값: `Play(fadeTime=0.1, weight=1, speed=1)`, `AdjustWeight(weight=1, fadeTime=0.1)` [확인·문서]. 매 프레임 기본 페이드로 호출하면 페이드가 계속 재시작된다 → 직접 스무딩한다면 `fadeTime=0`으로 호출하고 값 변화가 있을 때만.
- 한 우선순위 층의 가중치 합이 1 미만이면 나머지는 더 낮은 층으로 넘어간다. 구엔진에서는 합이 1 미만일 때 기본 자세 쪽으로 끌려가는 현상이 보고됨 [커뮤니티] 351135 → **이동 그룹 합은 항상 1로 정규화하고, Idle 우선순위에 가중치 1의 기본 idle을 안전망으로 깔아 둔다.**
- 팔 전용 트랙이 팔 이외 관절의 포즈를 포함하면 그 관절도 덮는다. KeyframeSequence는 관절 계층 구조로 포즈를 중첩해야 하므로 조상 포즈가 필요한데, Animation Editor가 내보낸 자산에서는 트랙이 없는 조상 포즈의 `Pose.Weight`가 0으로 저장되어 그 관절을 건드리지 않는 것으로 알려져 있다. 공식 문서의 `PoseBase.Weight` 설명은 비어 있음 **[미확인]** → 코드 생성 팔 트랙에서 조상 포즈 Weight=0이 실제로 "미구동"으로 처리되는지 Studio에서 한 번 확인할 것.
- `Stop()` 호출 후 페이드 중인 트랙은 `AdjustWeight`가 먹지 않는다 [확인·문서].
- Animator의 재생 목록에는 페이드아웃 중인 트랙도 포함된다 [확인·문서].

### 3.3 그래프 밖의 진짜 가산 블렌딩

- AnimationTrack에는 가산 모드가 없다 [확인·코드 API 덤프: 관련 속성/메서드 없음].
- 대안 1: 위 부분 가중치 규칙(가중 평균이지 가산은 아님).
- 대안 2: Animator가 쓴 뒤 `Transform`에 오프셋을 곱하는 절차적 레이어 — 사실상 가산 [확인·문서 procedural-animation].
- 대안 3: Animation Graph의 Add/Subtract/Composite.

### 3.4 문제 (2) 팔 굳음 처방

1. 홀드 트랙 가중치 0.55~0.7로 재생(어깨는 이동 스윙이 더 비치도록 홀드 클립의 어깨 회전을 약하게).
2. 홀드 클립 자체에 이동 주기와 무관한 미세 호흡 모션을 넣는다.
3. 추가로 이동 위상에 맞춘 절차적 팔 스윙/상체 반동을 `Transform` 후곱으로 얹는다(속도 비례, ±3~6° 제안값).

---

## 4. 절차적 레이어링 (린/틸트/뱅킹)과 AJU

### 4.1 언제 쓰는가

- 프레임 순서: `PreAnimation` → Animator가 `Transform` 기록 → `PreSimulation` → (병렬 작업으로 변환 일괄 적용) → 물리 [확인·문서 Motor6D.Transform / AnimationConstraint.Transform].
- `PreSimulation`은 `Stepped`의 대체 이벤트 [확인·문서]. 신규 코드는 `PreSimulation`.
- `RenderStepped`/`Heartbeat`에서 쓰면 다음 애니메이션 갱신에 덮이거나 한 프레임 늦는다 [확인·문서].
- **`Workspace.UseFixedSimulation`이 켜진 경우**: `PreSimulation`에서의 Transform 쓰기가 먹지 않는 알려진 문제가 있고(스태프 인정, 2026-09-02, 새 API 필요), 최신 문서와 AJU 공지는 `RunService:BindToSimulation(fn, Enum.StepFrequency.Hz60)` 안에서 쓰라고 안내한다 [확인·스태프] 4846108, 5011479 / [확인·문서] procedural-animation.
  - UseFixedSimulation 롤아웃은 3단계(옵트인 → 옵트아웃 → 전면). 2026-04-29 공지 시점 기본값은 Disabled, 다음 단계 날짜 미정 [확인·스태프] 4605516. 현재 단계는 **[미확인]**.
  - 켜면 관절 변환이 60Hz 고정이라 고주사율 화면에서 끊겨 보인다는 보고, FPS 하락 보고가 있음 [커뮤니티] 4605516. → **우리는 당분간 켜지 않는다.** 다만 코드가 양쪽에서 동작하도록 작성.
  - BindToSimulation 콜백 안에서는 "Simulation Access"가 표시된 속성/메서드만 읽고 쓸 수 있다 [확인·스태프/문서].
- `Animator.EvaluationThrottled`가 true인 프레임은 Animator가 Transform을 다시 쓰지 않으므로, 그 프레임에 오프셋을 또 곱하면 누적되어 포즈가 흘러간다 → **건너뛴다** [확인·문서].
- 오프셋은 스크립트 변수로 보관하고 Transform에서 되읽지 않는다 [확인·문서].
- IKControl이 구동하는 관절에는 절차적 오프셋을 얹지 않는다(IK 해 이후에 적용할 방법이 없음) [확인·문서].

### 4.2 비용

- Transform은 즉시 적용이 아니라 병렬 일괄 적용이라 C0/C1 갱신보다 효율적 [확인·문서]. 캐릭터당 관절 3~5개 쓰기는 Luau 쪽 비용이 대부분.
- 구체 수치는 **[미확인]**. 거리 컬링(참고: Character-Realism은 30스터드 밖 캐릭터를 건너뜀 [확인·코드])과 스로틀 프레임 스킵으로 관리.

### 4.3 복제

- `Transform`은 복제되지 않는다 [확인·문서 + API 덤프 NotReplicated].
- 공식 권장 패턴: 포즈가 아니라 **포즈를 만드는 작은 입력**(조준각, 시선 목표 등)을 복제하고 각 클라이언트가 포즈를 만든다. 플레이어 캐릭터는 `UnreliableRemoteEvent`로 입력 전송 → 서버 검증 후 캐릭터 attribute에 저장 → 모든 클라이언트가 애니메이션 콜백에서 읽음. 자기 캐릭터는 왕복 지연 없이 로컬 값 사용 [확인·문서].
- 서버에서 Attachment.CFrame이나 C0를 바꿔 복제하는 방식은 금지 권고(리타게팅·성능 저하) [확인·스태프] 4656414.
- **린/뱅킹은 별도 전송이 필요 없다**: 루트 파트 속도/각속도는 이미 물리 복제로 모든 클라이언트에 있으므로, 각 클라이언트가 주변 캐릭터의 `AssemblyLinearVelocity`를 읽어 직접 계산하면 된다. 원격 캐릭터는 속도 미분(가속도)이 거칠므로 스무딩을 더 길게.
- 조준/상체 회전처럼 속도로 유추할 수 없는 값만 전송. 참고 구현: Character-Realism은 pitch/yaw를 0.01 단위로 양자화하고 0.05초(20Hz) 이상 간격, 값이 변했을 때만 전송, 수신 측은 지수 스무딩(상수 0.1) [확인·코드].

### 4.4 Avatar Joint Upgrade(AJU)

| 항목 | 내용 | 근거 |
|---|---|---|
| 무엇이 바뀌나 | 엔진이 생성하는 R15 아바타의 관절이 Motor6D → `AnimationConstraint` + `BallSocketConstraint`(+ 고정 액세서리는 AccessoryRigidConstraint) | [확인·스태프] 5011479 |
| 일정 | Phase 2(2026-05-27): 속성이 Default면 자동 적용. **2027-02-18: 모든 R15 게임에 적용, 옵트아웃 속성 삭제** | [확인·스태프] 4656414, 5011479 |
| 옵트아웃 | **`StarterPlayer.AvatarJointUpgrade`**(Workspace 속성 아님). 타입 `RolloutState`(Default/Disabled/Enabled). Disabled로 두고 재게시하면 임시 옵트아웃 | [확인·스태프] 4656414 / [확인·코드] API 덤프 |
| 스크립트로 설정 | 읽기/쓰기 보안이 RobloxScriptSecurity → 플러그인/커맨드 스크립트로는 못 바꿀 가능성이 높음. Studio 속성 창에서 설정 | [확인·코드] API 덤프(실제 차단 여부는 **[미확인]**) |
| 영향 범위 | 엔진이 생성하는 R15만. R6 무관. 기존 Motor6D 인스턴스는 삭제/변환되지 않음. 커스텀 캐릭터는 Motor6D 유지 가능. 단 플레이어 스폰·HumanoidDescription 적용 경로는 관절을 새로 만들 수 있으니 테스트 필요 | [확인·스태프] 5011479 FAQ |
| Transform | Motor6D.Transform과 동일하게 동작(Animator가 매 프레임 기록) | [확인·문서] AnimationConstraint |
| C0/C1/Part0/Part1 | AnimationConstraint에서는 읽기 전용 별칭(Attachment0/1의 CFrame/Parent에 대응). 쓰기 금지 | [확인·문서] |
| 타입 검사 | `IsA("Motor6D")`는 false. 문서 권장: AnimationConstraint를 먼저 찾고 없으면 Motor6D로 폴백 | [확인·문서] |
| KeyframeSequence 자산 | 포즈는 파트 이름으로 매칭되므로 자산 자체는 관절 클래스와 무관. 우리 업로드 자산을 다시 만들 필요 없음 | [확인·문서] Pose/AnimationConstraint (실측 권장) |
| 알려진 문제 | UseFixedSimulation=true일 때 Transform 쓰기 무효(2026-10-09 보고), Server Authority에서 Transform 변경 불가(스태프 인정) | [커뮤니티] 4922352 / [확인·스태프] 4846108 |

### 4.5 두 관절 클래스 모두에서 동작하는 코드 (스케치)

```lua
local RunService = game:GetService("RunService")

-- 관절 찾기: AnimationConstraint 우선, 없으면 Motor6D (문서 권장 순서)
local function findJoint(part: Instance, name: string): (AnimationConstraint | Motor6D)?
	local j = part:FindFirstChild(name)
	if j and (j:IsA("AnimationConstraint") or j:IsA("Motor6D")) then return j end
	return part:FindFirstChildWhichIsA("AnimationConstraint") or part:FindFirstChildWhichIsA("Motor6D")
end
-- R15: Root는 LowerTorso, Waist는 UpperTorso, Neck은 Head 아래 (AJU 후에도 같은 위치에서 찾는다는 커뮤니티 튜토리얼 기준)

local function usesAJU(character: Model): boolean
	local lt = character:FindFirstChild("LowerTorso")
	return lt ~= nil and lt:FindFirstChildWhichIsA("AnimationConstraint") ~= nil
end

local function makeStep(animator: Animator, joints, computeOffsets)
	return function(dt)
		if animator.EvaluationThrottled then return end      -- 누적 방지
		local offs = computeOffsets(dt)                       -- 스크립트 변수로 보관한 상태에서 계산
		for name, joint in joints do
			joint.Transform = offs[name] * joint.Transform    -- 두 클래스 모두 같은 속성
		end
	end
end

-- 등록: 고정 시뮬레이션이 켜져 있으면 BindToSimulation, 아니면 PreSimulation
local function bind(step)
	local ok, conn = pcall(function()
		return RunService:BindToSimulation(step, Enum.StepFrequency.Hz60)
	end)
	if ok and conn then return conn end
	return RunService.PreSimulation:Connect(step)
end
```

주의: `pcall` 폴백이 실제로 "UseFixedSimulation 꺼짐"을 정확히 가려내는지는 **[미확인]**(문서는 속성이 켜져 있을 때만 메서드를 쓸 수 있다고 설명). Studio에서 양쪽 설정으로 한 번씩 확인할 것. 리스폰/HumanoidDescription 재적용 시 관절 인스턴스가 바뀔 수 있으므로 `DescendantAdded`로 다시 잡는다(Character-Realism 방식 [확인·코드]).

### 4.6 린 수치 참고 (공개 구현에서 읽은 값)

| 출처 | 값 |
|---|---|
| ChiaSeedFan 모멘텀/린 | 속도(로컬 공간)×0.008 rad → 약 0.46°/(stud/s), 16 stud/s에서 약 7°. 보간 `dt×15`(시정수 약 0.07초). 상한 없음. Heartbeat에서 C0 수정 |
| Road_Gamer2 Leg Controller | 루트 롤 최대 25°, 다리 요 최대 32.5°, 발동 속도 1.5 stud/s. 60Hz 프레임당 0.1 보간(시정수 약 0.16초), 2.5 stud/s 미만에서는 2.8배 빠르게. RenderStepped에서 C0 수정 |
| cowrse 스니펫 | 좌우 최대 65°를 루트(−전체)/허리(1/3)/목(2/3)에 분배, 전후 10°, 프레임당 0.1 보간. 팔다리 비틀림 문제 미해결 |

세 구현 모두 **C0를 직접 수정**한다 → AJU에서 동작하지 않는다(C0 읽기 전용). 수치만 참고하고 구조는 4.5를 쓴다.

제안 시작값(출처 없음, 튜닝 필요): 좌우 가속도 기반 롤 ±8~12°, 전후 가속도 기반 피치 ±5~8°, 선회 뱅킹 = 요 각속도×속도 비례 ±6~10°, 시정수 0.12~0.2초(원격 캐릭터 0.25초), 루트:허리 = 6:4 분배 + 목에서 30~50% 역보정.

---

## 5. 읽어볼 만한 공개 구현

| 이름 / URL | 라이선스(명시된 것만) | 기법·상수 (코드에서 확인) | 우리에게 쓸모 |
|---|---|---|---|
| Roblox 기본 Animate (스트레이핑 포함판) — https://github.com/MaximumADHD/Roblox-Client-Tracker/blob/roblox/avatar/unification/humanoidClassicAnimate.lua , https://github.com/MaximumADHD/Roblox-Client-Tracker/blob/roblox/avatar/scripts/humanoidR15AnimateLiveUpdates.lua | 명시 없음(Roblox 스크립트의 추적 사본) | 각 Animation의 `LinearVelocity` attribute(Vector2)로 제작 속도 선언. 2D 가중치: 속도 차/평균 속도와 각도 차×2.0을 축으로 한 거리 기반, 같은 사분면만, 10% 미만 절삭. 재생 속도 = 목표 속도 / 가중 평균 속도 크기 / 키 스케일. 최소 가중치 0.0001, 페이드 0.2초, 신규 트랙만 TimePosition 대입, 임계값(방향² 0.001, 속도 0.01, 1초). 기본 walk 6.4, run 12.8 stud/s. 구형판: walk/run 정규화 속도 0.5/1, 구간 사이에서는 두 트랙 속도 1 고정 + 가중치 교차 | **가장 중요한 참고.** 1.4절의 근거 |
| Character-Realism — https://github.com/MaximumADHD/Character-Realism | MPL-2.0 | 시선 pitch/yaw를 RemoteEvent로 복제(20Hz 상한, 0.01 양자화, 변화 시에만), 서버는 범위 검증 후 전체 중계. 수신 측 지수 스무딩 0.1, 30스터드 컬링. 최신 커밋(2026-06-23) 기준 코드가 **Motor6D와 AnimationConstraint를 모두 처리**하며, `Stepped`에서 `Transform`에 곱함(재생 트랙이 없으면 대입). 관절별 회전 계수 표(Head pitch 0.8/yaw 0.75 등) | 절차적 포즈 복제와 AJU 양립 코드의 실례 |
| Leg Controller (Road_Gamer2) — https://devforum.roblox.com/t/leg-controller-ik-included-a-quality-solution-to-leg-movement/2617356 , TS 포트 https://github.com/Coyenn/leg-controller | 원본 명시 없음 / 포트 package.json은 ISC | 4.6 표 참조. 뒤로 이동 시 부호 반전(LookVector·MoveDirection < −0.1). 클라이언트 전용 | 다리 방향 틀기(스트레이프 보조) 수치 참고. C0 기반이라 구조는 사용 불가 |
| R15/R6 Character Momentum/Leaning (ChiaSeedFan) — https://devforum.roblox.com/t/updated-open-source-r15r6-character-momentumleaning/943544 | 명시 없음("오픈소스"라고만 표기) | 4.6 표 참조 | 속도 비례 린의 최소 구현 |
| Chickynoid — https://github.com/easy-games/chickynoid | MIT | 서버 권위 캐릭터. 애니메이션은 캐릭터 데이터 레코드의 `animNum`/`animCounter`만 복제하고 각 클라이언트가 로컬 모델에서 재생(전환 0.1초). 달리기/걷기 재생 속도 = 평면 속도/16. 블렌딩·린 없음 | "상태 번호만 복제, 재생은 각자" 구조 참고 |
| PhysicsCharacterController (dthecoolest) — https://github.com/datlass/PhysicsCharacterController | MIT | 커스텀 물리 이동(v² 항력 + 평면 마찰 500, 저속에서 마찰 감쇠). 애니메이션은 기본 Animate의 walk/run 블렌딩을 그대로 복사, 속도/WalkSpeed attribute로 배율 | 관성 이동을 직접 만들 때의 힘 모델 참고(채택 비권장) |
| BetterAnimate (NOTEKAMI) — https://github.com/NOTEKAMI-RBX/BetterAnimate | Apache-2.0 | Animate 대체 모듈. 방향 블렌딩·린 없음. 후진은 역재생, 속도 구간(SpeedRange)으로 walk/run 클래스 선택, 재생 속도 = 속도/클래스별 계수 | 구조 참고 정도 |
| IKControl Footplant and Strafing (Empereans) — https://devforum.roblox.com/t/ikcontrol-footplant-and-strafing-for-rig-15/2221813 | 명시 없음(크레딧 요청) | 다리당 IKControl 1개(ChainRoot=상부 다리, EndEffector=발), 엉덩이 근처에서 아래로 레이캐스트, 목표 파트 C0 보간 `clamp(dt×7.5,0,1)`. 걷기 애니메이션과 충돌해 IK Weight 0.5 이하가 필요하다는 답글, 2026-01 데모 미동작 보고 | 7절 판단의 근거 |

보조 자료: 스트레이핑 기본 애니메이션 공지(커스텀 방향 애니메이션은 Animate 아래에 두고 `LinearVelocity` attribute 필수, 4사분면 모두 필요) https://devforum.roblox.com/t/default-r15-player-animations-now-include-strafing-and-backpedaling-beta/1999236 [확인·스태프].

"AeroMovement", "SmoothShiftLock"은 이번 조사에서 신뢰할 만한 공개 저장소를 찾지 못했다 **[미확인]**.

---

## 6. 기본 Humanoid에서 부드러운 가감속

| 방법 | 내용 | 위험 |
|---|---|---|
| A. **입력 벡터 크기 스무딩** (권장) | 클라이언트 입력(이동 벡터)의 크기를 0→1로 서서히 올려 `Humanoid:Move`에 전달. 썸스틱을 조금만 기울이면 WalkSpeed보다 느리게 걷는다는 문서 설명과 같은 원리 [확인·문서 Humanoid.WalkSpeed]. WalkSpeed를 건드리지 않으므로 **서버의 WalkSpeed 변경과 충돌하지 않는다** | 낮음. PlayerModule의 ControlModule 출력에 끼워 넣는 위치만 주의. `Workspace.PlayerScriptsUseInputActionSystem` 전환 시 입력 경로가 바뀔 수 있음 **[미확인]** |
| B. WalkSpeed 트윈 | 목표 속도를 attribute(예: 서버가 설정하는 BaseSpeed)로 두고 클라이언트가 실제 WalkSpeed를 보간. WalkSpeed는 클라이언트에서 수정 가능하고 복제되는 속성 [확인·문서] | 서버와 클라이언트가 같은 속성을 동시에 쓰면 싸움 → 서버는 attribute만 쓰도록 규칙 필요. 치트 검증은 서버에서 별도로 |
| C. ControllerManager + GroundController | `AccelerationTime`/`DecelerationTime`으로 선형 가감속(마찰 영향) [확인·문서]. 문서 예시값 0.2초/0.4초 | 높음. `Humanoid.EvaluateStateMachine=false`가 전제이며 이때 Humanoid는 힘을 가하지 않고, 바닥/사다리 감지를 하지 않고, 상태 전환과 상태 복제를 자동으로 하지 않는다 [확인·문서]. 점프·상태 기반 로직·서버 WalkSpeed 로직을 전부 다시 연결해야 함 |
| D. Character Controller Library(CCL) | 공식 라이브러리(2026-04-08 라이브 사용 가능 공지, 문서에는 아직 베타 표기). 내부적으로 ControllerManager 사용, Avatar Settings > Movement에서 켬 | 높음. `Humanoid:MoveTo` 미지원, Shift Lock 기본 비활성, 경사/사다리 관련 알려진 문제, Humanoid 상태 대신 "ability" 체계 [확인·스태프] 4565267. 기존 게임 전환은 대공사 |
| E. LinearVelocity 등 직접 속도 제어 | Humanoid 내부 힘과 충돌 | 비권장 |

참고: API 덤프에 `GroundController.AccelerationLean` 속성이 보이지만 공식 문서 속성 목록에는 없다 **[미확인]**.

권장: **A**(가속 0.15~0.25초, 감속 0.2~0.3초 제안값) + 애니메이션 쪽은 실제 `AssemblyLinearVelocity`를 읽어 블렌드/재생 속도/린을 구동. C·D는 출시 후 차기 프로젝트에서 검토.

---

## 7. 재생 중인 애니메이션 위에 발 IKControl (2026)

- 기능: Humanoid/AnimationController(Animator 포함) 자식으로 두며 ChainRoot~EndEffector 사이 관절의 애니메이션을 덮는다. Weight(0~1), SmoothTime(기본 0.05, 임계 감쇠 스프링), Priority, Pole, Offset [확인·문서].
- 공식 용도 목록에 지형에 맞춘 발 배치가 포함되어 있다 [확인·문서].
- 안정성
  - 2026-04-27: IKControl 사용 게임에서 다수 플레이어의 이동이 서버에 복제되지 않고 인접 본이 심하게 회전하는 장애. 수정 예고 답글은 있으나 스태프 여부 불명 [커뮤니티] 4601213.
  - 2026-10-06: 새 R15 리그에서 IKControl이 아무 동작도 하지 않는다는 보고, 스태프 답변 없음 [커뮤니티] 4919195.
  - AJU 리그에서는 BallSocketConstraint 한계가 IK 도달을 막을 수 있어 `LimitsEnabled=false`가 필요할 수 있다 [확인·문서 procedural-animation].
  - IK가 구동하는 관절에는 절차적 Transform 오프셋을 얹을 수 없다 [확인·문서] → 다리 린/틀기와 양립 어려움.
- 비용: 공식 수치 없음 **[미확인]**. 발마다 레이캐스트 1회 + IK 해 2개/캐릭터.
- 복제: IK 결과(포즈)는 복제되지 않는 로컬 계산이라는 것이 절차적 애니메이션 일반 원칙이며, IKControl 인스턴스/속성 자체는 서버에서 만들면 일반 인스턴스로 복제되고 클라이언트에서 만들면 로컬 전용이다. IKControl에 대한 공식 명시는 찾지 못함 **[미확인, 일반 복제 규칙에 따른 추론]**.
- 달리는 루프 위의 발 고정(풋 플랜팅)은 접지 구간 판정과 클립 위상 정보가 필요해 난도가 높고, 공개 구현도 걷기 애니메이션과 충돌을 보고한다 [커뮤니티] 2221813.

판단: **50인 서버에서 이동 중 발 IK는 비권장.** 쓰더라도 (a) 로컬 플레이어와 근거리 소수만, (b) 정지/저속(예: 2 stud/s 미만)에서 경사 적응용으로만, (c) Weight를 속도에 따라 0으로 페이드, (d) 기능 플래그로 즉시 끌 수 있게. 미끄러짐(풋 슬라이딩)은 IK가 아니라 1.4절의 재생 속도 정합으로 해결한다.

---

## 8. KeyframeSequence 제작 세부

| 질문 | 답 | 근거 |
|---|---|---|
| 런타임 보간 | 재생 중 키프레임 사이의 포즈를 보간한다(모든 프레임을 정의할 필요 없음). 보간 방식은 Pose의 EasingStyle/Direction이 결정. 30fps로 구운 키도 렌더 프레임마다 현재 TimePosition에서 평가되므로 60Hz 이상에서 계단 현상 없이 재생된다 | [확인·문서] Keyframe "Interpolation" |
| 예외 | `UseFixedSimulation`이 켜지면 관절 변환이 고정 60Hz로 갱신되어 고주사율 화면에서 끊겨 보인다는 보고 | [커뮤니티] 4605516 |
| 예외 2 | 원격 캐릭터는 거리·화면 점유·프레임 예산에 따라 Animator 평가가 스로틀된다(`Animator.PreferLodEnabled`, `Workspace.ClientAnimatorThrottling`) | [확인·문서] |
| 이징 | 런타임에 그대로 적용된다. Linear=선형, Constant=보간 없이 스냅, CubicV2/Elastic/Bounce=구간별 곡선. **Cubic(구형)은 에디터와 런타임 사이 방향이 뒤집히는 알려진 버그가 있어 CubicV2 사용** | [확인·문서] PoseEasingStyle |
| 촘촘히 구운 키의 이징 | 구간마다 가감속이 걸리는 이징(CubicV2 등)을 30fps 베이크 키에 쓰면 매 키마다 멈칫거린다 → **베이크 데이터는 전부 Linear**. 곡선 품질이 필요하면 키 밀도를 올리거나(60fps) CurveAnimation을 검토 | 설계 판단(문서의 이징 정의에서 도출) |
| Pose.Weight | 공식 설명 비어 있음. 0이면 해당 관절 미구동으로 알려짐 | **[미확인]** (3.2 참조) |
| 길이 | 최고 Time 값의 키프레임이 길이를 결정 → **루프는 마지막 키 = 첫 키 포즈**로 닫고, 위상 계산은 `Length` 기준 | [확인·문서] |
| 크기·개수 한계 | Open Cloud 업로드는 호출당 20MB. Animation 타입은 rbxm/rbxmx. Studio 밖에서 편집한 파일은 업로드/동작하지 않을 수 있음. 키프레임 개수 한계는 문서에 없음 | [확인·문서] usage-assets / 개수 **[미확인]** |
| 길이 상한 | Animator 상한 1800초라는 사용자 주장 | [커뮤니티] 3784329, **[미확인]** |
| 마커 | KeyframeMarker를 Keyframe에 `AddMarker`로 붙이고 `GetMarkerReachedSignal(name)`으로 수신. Value 문자열 전달. 같은 이름 마커가 여럿이면 각각 발화 | [확인·문서] |
| 발소리 동기 | 여러 트랙이 동시에 재생되면 각 트랙이 따로 발화하므로 최고 가중치 트랙의 신호만 채택하거나, 마커 없이 마스터 위상(0/0.5 통과)으로 발화 | 설계 판단(Graph 블렌드 노드의 이벤트 규칙과 동일 [확인·문서]) |
| Priority/Loop | 자산에 저장되며 트랙 속성으로 런타임 덮어쓰기 가능 → 복제 문제를 피하려면 자산에 구워 넣기 | [확인·문서] KeyframeSequence |
| 이름 규칙 | 포즈는 파트 이름으로 매칭, 관절 계층대로 중첩. 파트 이름이 고유해야 함 | [확인·문서] |

---

## 9. 권장 실행 순서

1. (즉시) 클립 생성기 규칙 고정: 동일 발 위상 시작, 보행 단계별 동일 길이, 마지막 키=첫 키, Linear 이징, 우선순위·루프 자산 내장, `LinearVelocity`에 해당하는 제작 속도 메타데이터.
2. (즉시) Locomotion 모듈: 1.4절 속도 잠금 + 임계 보정 + 최소 가중치 0.0001 + 갱신 임계값. Idle 우선순위 안전망 idle.
3. (즉시) 홀드 트랙 가중치 0.55~0.7 실험, 조상 포즈 Weight=0 동작 실측.
4. (즉시) 절차적 레이어 모듈: 4.5 구조, 모든 근거리 캐릭터에 대해 각 클라이언트가 계산, C0/C1 쓰기 전수 제거.
5. (1월 중) 테스트 플레이스에서 `StarterPlayer.AvatarJointUpgrade = Enabled`로 전체 회귀 테스트. 2027-02-18 전 완료.
6. (병행 스파이크) Animation Graph: 2.6절 3단계. 통과하면 이동 레이어를 Blend2D(Polar, Synced)+Speed 노드로, 홀드를 Mask+Over로 이전 검토.
7. (보류) IK 발 배치, ControllerManager/CCL, UseFixedSimulation, High-Fidelity Motion 베타는 관망.

---

## 10. 출처

공식 문서(create.roblox.com/docs — 내용은 `Roblox/creator-docs` 2026-12-12 커밋에서 확인)
- Animation Graph Editor: https://create.roblox.com/docs/animation/graph-editor
- State machine: https://create.roblox.com/docs/animation/graph-editor-state-machine
- Expressions: https://create.roblox.com/docs/animation/expressions
- Procedural animation: https://create.roblox.com/docs/animation/procedural-animation
- Animation events: https://create.roblox.com/docs/animation/events
- Animation editor(이징): https://create.roblox.com/docs/animation/editor
- Inverse kinematics: https://create.roblox.com/docs/animation/inverse-kinematics
- Enum.AnimationNodeType: https://create.roblox.com/docs/reference/engine/enums/AnimationNodeType
- AnimationNodeDefinition: https://create.roblox.com/docs/reference/engine/classes/AnimationNodeDefinition
- AnimationTrack: https://create.roblox.com/docs/reference/engine/classes/AnimationTrack
- Animator: https://create.roblox.com/docs/reference/engine/classes/Animator
- AnimationClipProvider: https://create.roblox.com/docs/reference/engine/classes/AnimationClipProvider
- AnimationConstraint: https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint
- Motor6D: https://create.roblox.com/docs/reference/engine/classes/Motor6D
- IKControl: https://create.roblox.com/docs/reference/engine/classes/IKControl
- Keyframe / Pose / KeyframeMarker / KeyframeSequence: https://create.roblox.com/docs/reference/engine/classes/Keyframe , https://create.roblox.com/docs/reference/engine/classes/Pose , https://create.roblox.com/docs/reference/engine/classes/KeyframeMarker , https://create.roblox.com/docs/reference/engine/classes/KeyframeSequence
- Enum.PoseEasingStyle: https://create.roblox.com/docs/reference/engine/enums/PoseEasingStyle
- Enum.AnimationPriority: https://create.roblox.com/docs/reference/engine/enums/AnimationPriority
- RunService: https://create.roblox.com/docs/reference/engine/classes/RunService
- Humanoid(EvaluateStateMachine, WalkSpeed): https://create.roblox.com/docs/reference/engine/classes/Humanoid
- GroundController / ControllerManager: https://create.roblox.com/docs/reference/engine/classes/GroundController , https://create.roblox.com/docs/reference/engine/classes/ControllerManager
- StarterPlayer(AvatarJointUpgrade): https://create.roblox.com/docs/reference/engine/classes/StarterPlayer
- Character Controller Library: https://create.roblox.com/docs/characters/character-controller-library/quick-start
- Open Cloud 자산 사용 가이드: https://create.roblox.com/docs/cloud/guides/usage-assets
- 문서 저장소: https://github.com/Roblox/creator-docs

DevForum 공지/스태프
- Animation Graph 베타: https://devforum.roblox.com/t/studio-beta-introducing-the-animation-graph-system/4554788
- Animation Graph 정식: https://devforum.roblox.com/t/full-release-animation-graphs-create-complex-character-motion-visually/4739840
- State Machine/Expression 베타: https://devforum.roblox.com/t/studio-beta-introducing-state-machines-and-luau-expressions-for-animation-graphs/4921939
- State Machine/Expression 정식: https://devforum.roblox.com/t/full-release-state-machines-and-luau-expressions-in-animation-graphs/4997058
- High-Fidelity Motion 베타: https://devforum.roblox.com/t/studio-beta-high-fidelity-motion-leveling-up-roblox-character-movement/5023799
- AJU 2027-02-18 공지: https://devforum.roblox.com/t/action-required-avatar-joint-upgrade-on-february-18/5011479
- AJU Phase 2: https://devforum.roblox.com/t/avatar-joint-upgrade-aju-phase-2-rollout-updated-migration-recommendations/4656414
- BindToSimulation/UseFixedSimulation: https://devforum.roblox.com/t/full-release-bindtosimulation-rolling-out-usefixedsimulation/4605516
- CCL 정식: https://devforum.roblox.com/t/full-release-the-future-of-character-movement-character-controller-library/4565267
- 애니메이션 엔진 런타임 변경(가중치 블렌딩): https://devforum.roblox.com/t/animation-engine-runtime-changes-and-fixes/1320674 , 우선순위 부분 가중치 규칙 #356: https://devforum.roblox.com/t/animation-engine-runtime-changes-and-fixes/1320674/356
- 스트레이핑 기본 애니메이션: https://devforum.roblox.com/t/default-r15-player-animations-now-include-strafing-and-backpedaling-beta/1999236
- 도착 트랙 재생 위치 비동기(스태프 답변): https://devforum.roblox.com/t/arriving-animationtrack-playback-does-not-synchronize-with-the-server/2056629
- Server Authority에서 Transform 변경 불가(스태프 인정): https://devforum.roblox.com/t/motor6danimation-constraint-transform-property-unable-to-be-changed-server-authority/4846108
- IKControl 베타/정식: https://devforum.roblox.com/t/inverse-kinematics-control-instance-for-animation-is-now-in-beta/1999010 , https://devforum.roblox.com/t/ik-controls-are-now-out-of-beta/2156480

DevForum 버그/커뮤니티
- https://devforum.roblox.com/t/avatar-joint-upgrade-setting-animationconstrainttransform-does-not-work-if-workspaceusefixedsimulation-is-true/4922352
- https://devforum.roblox.com/t/how-to-work-with-animationconstraints-or-revert-back-to-motor6ds-avatarjointupgrade/5020380
- https://devforum.roblox.com/t/is-there-an-effective-way-to-replicate-client-changes-to-joints-with-the-new-animation-update/4727048
- https://devforum.roblox.com/t/animation-graph-inconsistent-speed-bug/4564132
- https://devforum.roblox.com/t/animation-graphs-animation-graphs-randomly-ignoring-some-parameter-changes/4606256
- https://devforum.roblox.com/t/animation-graph-mask-bug/4651068
- https://devforum.roblox.com/t/maskparameter-does-not-set-mask-property-in-animation-graphs/4825996
- https://devforum.roblox.com/t/animation-graph-parameter-broken/4983906
- https://devforum.roblox.com/t/animation-graph-doesnt-properly-fade-differing-joints/5007378
- https://devforum.roblox.com/t/animationtrackadjustweight-improperly-replicates/31594
- https://devforum.roblox.com/t/animationtrackadjustweight-does-not-replicate/236941
- https://devforum.roblox.com/t/adjust-weight-replication-is-rate-limited/351135
- https://devforum.roblox.com/t/client-animation-adjustspeed-inflating-recv/2155785
- https://devforum.roblox.com/t/adjustspeed-not-correctly-replicating-to-other-clients/2907655
- https://devforum.roblox.com/t/animation-desyncing-between-client-and-server-on-mobile-only-using-adjustspeed-timeposition-getmarkerreachedsignal/3074563
- https://devforum.roblox.com/t/syncing-up-animations-between-two-characters-on-all-clients/631262
- https://devforum.roblox.com/t/blending-walking-and-sprinting-animations/315774
- https://devforum.roblox.com/t/roblox-leg-animations-blending-weirdly/4524073
- https://devforum.roblox.com/t/animationtracklooped-does-not-replicate/192406
- https://devforum.roblox.com/t/ik-controllers-causing-instability/4601213
- https://devforum.roblox.com/t/ikcontrol-does-nothing-on-a-clean-r15-rig-transform-and-position-server-and-client/4919195
- https://devforum.roblox.com/t/ikcontrol-footplant-and-strafing-for-rig-15/2221813
- https://devforum.roblox.com/t/updated-open-source-r15r6-character-momentumleaning/943544
- https://devforum.roblox.com/t/leg-controller-ik-included-a-quality-solution-to-leg-movement/2617356
- https://devforum.roblox.com/t/how-to-make-a-character-leanturn-to-the-direction-theyre-moving-r15/3269627
- https://devforum.roblox.com/t/v1315-module-betteranimate-alternative-to-animate-script/2871306
- https://devforum.roblox.com/t/is-there-any-length-limit-for-animation/3784329

코드(직접 열람)
- API 덤프와 기본 스크립트/내장 플러그인 추적: https://github.com/MaximumADHD/Roblox-Client-Tracker (Full-API-Dump.json, avatar/unification/humanoidClassicAnimate.lua, avatar/scripts/humanoidR15AnimateLiveUpdates.lua, CompiledPackages/AnimationEditor/… 의 그래프 생성 유틸과 Animate 스크립트 템플릿)
- https://github.com/MaximumADHD/Character-Realism (MPL-2.0)
- https://github.com/easy-games/chickynoid (MIT)
- https://github.com/datlass/PhysicsCharacterController (MIT)
- https://github.com/NOTEKAMI-RBX/BetterAnimate (Apache-2.0)
- https://github.com/Coyenn/leg-controller (package.json: ISC, Leg Controller의 TS 포트)

조사 한계
- Animation Graph 베타/정식 공지의 1쪽 본문은 조사 시점에 DevForum이 점검 페이지로 넘겨 직접 읽지 못했다(2쪽·5쪽 답글, 후속 공지, 공식 문서로 대체).
- DevForum 페이지 일부는 2026-09~11월 저장본으로 읽었다. 그 이후의 스태프 답변은 반영되지 않았을 수 있다.
