# 아트 스타일 고정 규칙 (3D 에셋)

> 모든 3D 에셋은 이 문서의 고정 문구를 **그대로** 앞에 붙이고, 뒤에 「Subject:」로 대상만 바꿔 넣는다.
> 고정 문구는 함부로 고치지 않는다 — 바꿀 때는 사용자 컨펌 후 이 문서부터 수정한다.

## 기준작 (스타일 정답)
- 홉고블린 보스 v2 — `concepts/hobgoblin_boss_v2.png` → Tripo 모델 01a23d3d-8743-7874-bd19-c489f41e1c08 (Roblox 에셋 130151615914173)
- 고블린 v2 — `concepts/goblin_v2.png` → Tripo 모델 01a23d3e-aa5b-71c3-8380-0d1467e203b9 (Roblox 에셋 134811540298668)
- 로컬 파일: `문서\DungeonAssets\concepts`, `문서\DungeonAssets\style_test`

## A. 몬스터·캐릭터 고정 문구
```
Stylized low-poly 3D game model for a grim dark fantasy dungeon survival game. Chunky faceted hard-edged shapes, clean surfaces, hand-painted textures, mature and menacing, NOT cute, NOT childish, NOT toy-like. Muted desaturated palette: ash grey, sickly grey-green, dark olive, blackened iron, dried-blood dark red, rust brown. Only one small glowing accent. Exaggerated proportions: oversized hands and feet, wiry or heavy limbs, hunched aggressive stance. Full body, standing A-pose, plain background, game ready. Subject: …
```
- 보스는 Subject 끝에 `boss, massive, layered spiked armor, scars, trophies` 계열을 더하고 빛나는 포인트 1곳을 지정.

## B. 건물 고정 문구 (The Forge식 스타일라이즈, 더 크고 어둡게 — 12-04 확정 방향)
컨셉 그림용(트리포 스튜디오 웹 「이미지」 → Nano Banana, 무료):
```
Game concept art: a 3D render of a stylized low-poly building for a grim dark fantasy dungeon survival game on Roblox. Isolated single building on plain dark charcoal background, three-quarter view. Art style: chunky simplified faceted shapes like a hand-built Roblox game, clean surfaces, hand-painted flat textures, heavy and imposing, mature dark fantasy mood, NOT cute, NOT toy-like. Muted desaturated palette: soot-blackened grey stone, charred dark timber, cold dark slate roof, rusted iron. Subject: … Only glowing accent: … Moody overcast lighting, strong readable silhouette.
```
- 건물은 「컨셉 그림 → 이미지→3D」가 기본 (글만으로 만들면 표면이 뭉개짐).
- 무겁고 어두운 분위기는 모델이 아니라 광장 조명(흐린 하늘·안개·랜턴)으로 낸다.
- 기준작: 대장간 v4(확정) — `concepts/smithy_v4_sign.png` → Tripo 01a23d5c-e6a9-7ee0-9e21-3b97bd272dea (Roblox 71172249161414), 스튜디오 높이 45칸(가로 약 60칸), 앞이 트인 작업장 + 마당 입구 간판.
- 건물은 들어갈 수 있게: 1층 앞을 트고(기둥만), 마당 입구를 둔다. 스튜디오에서 MeshPart CollisionFidelity = PreciseConvexDecomposition.
- 그림 순서: Nano Banana로 처음 그림 → 부분 수정은 Nano Banana Pro(이미지 편집). 한 장마다 사용자 확인, 오케이 후에만 3D.
- 그림 속 무기 거치대 같은 소품은 나중에 지우거나 실제 무기 모델로 교체.

## 생성 설정
| 분류 | 방식 | 면 수(face_limit) | 스튜디오 높이 |
|---|---|---|---|
| 보스 | Smart Mesh P2.0 (Nexus-v2.0-20260801), 삼각형 | 12,000 | 8~14칸 |
| 일반 몬스터 | Smart Mesh P2.0, 삼각형 | 8,000 | 3~6칸 |
| 건물 | Smart Mesh P2.0, 삼각형 | 20,000 | 30~45칸 (플레이어 약 5칸) |
| 소품 | P1.0 또는 HD+리토폴로지 | 2,000~5,000 | — |

- 텍스처는 블렌더에서 1024로 줄인 뒤 FBX(텍스처 포함)로 내보내 Open Cloud 업로드.
- 컨셉 그림이 있으면 이미지→3D가 가장 정확, 없으면 고정 문구 텍스트→3D.
- 무기처럼 얇은 물건은 캐릭터와 따로 만들어 손에 붙인다.
- 같은 몸 변종(일반/엘리트 등)은 새로 만들지 않고 텍스처·색만 바꾼다.
