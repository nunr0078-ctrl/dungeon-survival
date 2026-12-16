# Sine VFX 디스코드 공개 이펙트 뜯어보기 (12-16)

> 사용자 허락을 받고 #open-source 고정 메시지에서 7개를 받음. **공부용으로만 봤고 게임에 그대로 넣지 않음**(대부분 「공부용」 또는 「쓰면 크레딧 표기」 조건).
> 받은 곳: 사용자 컴퓨터 `Downloads\` — Practice.rbxm · practice (1).rbxm · Explosion.rbxm · HitEffect.rbxm · Kick.rbxm · darkish_sakuraish_slash_end_my_suffering.rbxm · Distorson.rbxm · R6IK_blocks double rig practice.blend
> 읽은 도구: `rbxm_dump.py`(이진 .rbxm → 나무 구조 글) — 작업 공간에서 직접 짬

## 배운 것

| # | 요령 | 어디서 | 우리 쪽 |
|---|---|---|---|
| 1 | **진한 색을 내려면 LightEmission 을 0 이나 음수(−1~−5)로 두고 Brightness 를 크게(10~45)** — 덧셈 빛(LE 1)은 겹칠수록 하얗게 뜸 | 보라 베기(LE −2/−5, 밝기 10~20) · 폭발(주황 223,102,13 · LE 0 · 밝기 45) | 다음에 공통 타격(`Layers.impact`)·심지 색을 바꿀 때 시험할 것 |
| 2 | **어두운 바탕색 × 큰 밝기** 로 은은한 빛 덩어리(62,31,4 · 밝기 44) — 흰색 없이 짙은 주황 빛 | 폭발 Glow | 〃 |
| 3 | **한두 프레임짜리 번쩍**(수명 0.02~0.06초, 크기 3→15) | 베기 끝 · 폭발 ImpJump | 지금 `flare` 0.08~0.12초 — 더 짧게 시험 |
| 4 | **모이는 속도선**: 음수 속도(−150), 0.1~0.3초, 크기 9→0, VelocityParallel | HitEffect | `Layers.converge` 로 넣음(방패 강타 직전) |
| 5 | **공기 일그러짐**: 뒤집힌 공 + ForceField 재질 | Distorson | `Layers.distort` 로 넣음(돌진·함성·방패·불굴) |
| 6 | 파편: 35개 · 속도 50~150 · 끌림 20(금방 멈춤) · 중력 −20 · 회전 ±240 | 보라 베기 | 지금 `sparks` 와 비슷 |
| 7 | 크기는 처음에 확 커지고 천천히(베지어 ease-out), 투명도는 빨리 빠짐 | 전부 | 지금도 비슷 |
| 8 | **한 색으로만**(보라 하나, 주황 하나) — 색을 섞지 않고 밝기·그림으로 층을 나눔 | 보라 베기 · 폭발 | `VFX_GUIDE` 일관성 원칙과 같음 |
| 9 | 동작은 블렌더에서 60fps 로 굽고(모든 프레임 키) 로블록스로 — 1.5초 발차기 91프레임 | Kick · practice | 우리 `tools/anim` 과 같은 방식 |

- 몇 개는 Qwinkles(다른 플러그인) 형식(Configuration·ObjectValue·RenderTemplate)이라 그 플러그인 없이는 그대로 못 터뜨림
- 고조 등 남의 캐릭터 기술을 흉내 낸 파일은 받지 않음
