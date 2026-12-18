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

## ★ 이미지 생성 일관성 규칙 (12-16 밤 사용자 확정 — 무조건)
- 시안 하나가 「이게 낫다」로 **오케이 나면**, 그 뒤로 뽑는 모든 그림(무기 나머지·몬스터·던전 안·소품 …)은 **무조건** 이 순서로 뽑는다:
  1. 트리포 이미지 생성 → **「더 많은 템플릿」**
  2. **「동일 스타일 파생」** 템플릿 고르기
  3. 프롬프트 칸 왼쪽 아래 **사진 추가 버튼**으로 오케이 난 시안 그림 올리기 → 그다음 프롬프트 쓰고 생성
- 프롬프트 첫머리: `Use the attached reference image as the style guide: match its art style exactly …`
- 생성 후에도 템플릿·참고 그림이 칸에 붙어 있는지 매번 확인(빠졌으면 1~3 다시).
- 참고 그림 올리기(Claude): 내장 브라우저에선 파일 창을 못 쓰니, 페이지 안 JS로 그 시안 그림 주소를 fetch → File → `input[type=file]` 에 DataTransfer 로 넣고 change 이벤트.

### 지금 기준 시안 (그림체 정답)
- **무기·방패: C 「소울식 반사실」**(12-16 밤 사용자 「일단은 C가 나을 것 같다」) — 트리포 이미지 `generate-image/20261216/42047ab1-…`, 로컬 `DungeonAssets\weapons\concepts\style_C_souls.png`, 레포 `assets/weapons/style_v2_ABCD.jpg`(C). v1(로우폴리 평면색)은 「너무 유아틱」으로 탈락, A 포지식·B 와우식·D 각진 로우폴리는 안 고름.
- 프롬프트 모음: `assets/weapons/concept_prompts_v3_C.json`

## 작업 분담 (12-16 밤~ — 아래 12-04 분담을 대체)
- **Claude 가 트리포로 직접 생성**(사용자 12-16 「너가 트리포로 뽑아 — 큰 건물이라 퀄리티가 떨어졌지 작은 소품·무기는 그럴 일 없다」): 무기·방패 → 던전 1~10층 소품 → 몬스터 순.
- 컨셉 그림 → **사용자 오케이** → 3D 는 그대로. 크레딧이 많이 드는 설정(HD·4K 등)은 필요한 것만.

## 작업 분담 (12-04~)
- **사용자:** 트리포 스튜디오에서 컨셉 그림 생성 → 수정 → 3D 생성까지 직접.
- **Claude:** 프롬프트 제공 → 사용자가 만든 결과(모델 ID 또는 트리포 작업 목록)를 받아 검수(4방향 렌더·광선 검사·면 수) → 다운로드 → 블렌더 정리 → FBX → Roblox 업로드·배치·저장.

## B. 건물 고정 문구 (The Forge식 스타일라이즈, 더 크고 어둡게 — 12-04 확정 방향)
컨셉 그림용(트리포 스튜디오 웹 「이미지 생성」 → **Nano Banana Pro**, 무료 1000장):
```
Game concept art: a 3D render of a stylized low-poly building for a grim dark fantasy dungeon survival game on Roblox. Isolated single building on plain light grey background, three-quarter view from the front. Flat unlit colors only: no lighting, no shadows, no ambient occlusion, no glow, no light sources, no lit windows or lanterns, every surface shown in its plain base color, like an unlit albedo texture render. Art style: chunky simplified faceted shapes like a hand-built Roblox game, clean surfaces, hand-painted flat textures, heavy and imposing, mature dark fantasy mood, NOT cute, NOT toy-like. Muted desaturated palette: dark grey stone, dark brown timber, slate blue-grey roof, rusted iron, faded gold accents. Walk-in design: one very wide open entrance with no doors, at least half the width of the front wall. The inside floor, side walls and back wall use the same flat colors as the outside and are clearly visible through the entrance, no dark shadow inside. The interior is shallow and empty, nothing standing inside. Sits on one solid thick flat stone platform. Solid thick shapes only, no thin details, no chains, no weapon racks, no fences. Strong readable silhouette. Subject: …
```
- 건물은 「컨셉 그림 → 4방향 그림(multiview) → 3D」가 기본. 한 장→3D는 바닥 빠짐·구멍·뒷면 추측이 생김.
- 무겁고 어두운 분위기는 모델이 아니라 광장 조명(흐린 하늘·안개·랜턴)으로 낸다.
- 기준작: 대장간 v6(확정) — `concepts/smithy_v6_walls.png` + `smithy_v6_views/` → `DS_Smithy_V6`, 높이 45칸. (v4는 바닥 13%·구멍 많아 폐기)
- 건물은 들어갈 수 있게: 1층 앞을 트고 입구 10칸 이상. 스튜디오에서 MeshPart DoubleSided = true, CollisionFidelity = PreciseConvexDecomposition.
- 그림 수정은 Nano Banana Pro 「이미지 편집」("Keep everything exactly the same… only …"). 한 장마다 사용자 확인, 오케이 후에만 3D.
- 사슬·무기 거치대·울타리·허수아비·과녁 같은 얇은 소품은 그림에서 빼고 나중에 따로 만든다.
- **입구가 막히는 문제(12-04 신전·명예의 전당·현상수배소 실패):** 컨셉에서 입구 안쪽이 깊고 어둡거나 안에 석상·제단이 서 있으면 3D 변환이 그걸 벽으로 메운다. 움푹 들어간 게시판은 판이 사라지고 종이만 뜬다.
  - 컨셉 규칙: 입구는 정면 폭의 절반 이상, 문 없음. **조명·그림자·불빛 없이 색만**(12-04 사용자 지시 — 불빛·어두운 그림자가 3D 변환에서 벽/구멍으로 착각됨). 안쪽 바닥·옆벽·뒷벽도 바깥과 같은 평면 색으로 또렷이 보이게. 안은 **비워 둔다**(석상·제단·가구 금지 — 따로 만든다). 게시판·간판은 두꺼운 판에 **평평하게 그려 붙인** 형태.
  - 검수 규칙: ① 4방향 그림에서 정면 입구가 열려 보이는지 확인 → ② 3D 나오면 블렌더에서 4방향 렌더로 눈 확인 → ③ **광선 검사**(캐릭터 높이에서 둘레 72방향으로 광선을 쏴서 건물 폭의 40% 이상 들어가는 방향이 있는지) — 그림만 입구처럼 칠해진 가짜 입구를 걸러냄 → 통과한 것만 스튜디오에 올린다. 여러 개를 한꺼번에 해도 건너뛰지 않는다.
  - Smart Mesh P2에서 입구가 계속 메워지면 **HD v3.1(삼각형, face 20000)**로 다시 만든다 — 12-04 신전이 P2에선 막히고 HD에선 뚫림.

### 마을 건물 1차 (12-04, 컨셉 9종 승인 → 3D)
| 건물 | 컨셉 | Roblox 에셋 | 높이 |
|---|---|---|---|
| 포탈 | 01_portal.png | 103658492767220 | 35 |
| 상점 | 02_shop.png | 131554677687205 | 32 |
| 거래소 | 03_exchange_v2.png (간판 글자 제거) | 122734506038320 | 32 |
| 신전 | 04_temple_v2.png (넓은 아치·밝은 내부) — **HD v3.1**로 생성 | 110633541528130 | 45 |
| 현상수배소 | 사용자 생성 모델(medieval_notice_board) + 블렌더에서 양쪽 박공벽·뒷방 바닥 메움 | 100800963593460 | 32 |
| 명예의 전당 | 06_hall_v2.png (석상 제거·앞면 전체 트임) | 97660015102924 | 28 (가로 52) |
| 도서관 | 07_library.png | 129537977938933 | 42 |
| 길드 | 사용자 모델(medieval_tavern v2 텍스처 2K, 스마트 메시) + 교차지붕 틈 덧댐 | 90676107116338 | 40 |
| 훈련장 | 09_training_v2.png (허수아비·과녁 제거) | 99019813668385 | 24 (가로 60) |
- 파일: `문서\DungeonAssets\concepts\buildings_v1\` (4방향은 `mv\`), FBX는 `문서\DungeonAssets\buildings_v1\`.
- 스튜디오 배치: 광장 밖 임시 줄(x=±130)에 겹침 검사 후 배치. 최종 마을 배치는 사용자 확인 후.
- 명예의 전당 내부: 부문별 1등(최다 처치·최다 던전 클리어·종합 최강·로벅스 사용) 캐릭터를 석상처럼 진열 — 시스템은 나중에 구현.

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

## 부품 조립 방식 (12-04 길드로 첫 시험 — 이후 건물 기본)
통째로 3D를 뽑으면 구멍·막힘·뭉개짐이 계속 나서, 건물마다 **그 건물 전용 부품**을 따로 뽑아 블렌더에서 조립한다(공용 부품 아님).
1. 건물 컨셉 1장(조명 없는 평면 색 프롬프트) — 부품이 잘 나뉘어 보이게 "made of clearly separate repeated parts" 포함.
2. 컨셉 카드 「이미지 편집」(Nano Banana Pro, 무료)으로 부품을 하나씩 뽑기: "Show only ONE single part of this building, completely alone, everything else removed: …"
3. 부품별 이미지→3D. **단순 덩어리(기둥·들보·버팀대·바닥판)=P1(약 35)**, **창문 벽·지붕·간판처럼 복잡한 것=P2(약 110)** — 사용자 지시.
4. 블렌더 검수: 구멍·모양 확인 → AI가 지어낸 **뒷면 무늬는 앞면을 대칭 복사**(symmetrize)로 교체 → 색 튀는 부품은 기준 부품 평균색에 맞춤.
5. 조립: 같은 부품을 여러 번 배치(길드: 기둥 4·버팀대 4·1층 벽 6·2층 창벽 10·들보 4·박공 2·지붕 2·간판 1, 총 35조각). 무거운 부품은 감면(데시메이트)해서 부품당 6천 면 이하.
6. FBX → 업로드 → 배치. 길드 v2: 9 MeshPart, 약 3.2만 면, 46×42×40칸, 앞 1층 전체가 열린 통로.
- 길드 v2 비용: 부품 9개 × P2 ≈ 990 크레딧(22,515 → 21,525). 다음부터 단순 부품은 P1이라 약 절반으로 줄어듦.
- 블렌더 조립 파일: `문서\DungeonAssets\guild_parts\guild_v2_assembly.blend`

## 마을(라비기온 차원광장) 배치 — 12-04 v2 (place v189)
원작 분위기(나무위키 설정): 라프도니아 = 30m 성벽의 회색 석조 도시, 정비된 도로, 대로변엔 3층 이하 건물이 드물 만큼 높은 석재 건물, 높은 첨탑. 7-13구역 라비기온(탐험가·서민 구역, 인구 70%)마다 매달 포탈이 열리는 차원광장이 있음.
→ 게임 마을 = 라비기온 한 구역: 가운데 분수 광장 + 남쪽 큰길(살짝 꺾임) 끝에 포탈 광장, 동·서·북으로 골목. 건물은 원형이 아니라 각자 길 쪽을 보고 자연스럽게 흩어짐. (v1 원형 배치는 "너무 동그랗고 좁다"는 피드백으로 폐기)

- 바닥: Ground 1100×1100(회색 포장석), 분수 광장 지름 230, 길은 workspace.TownRoads(MainSouth1/2, PortalSquare 지름150, West/East/NorthStreet, TrainingPath)
- 건물 자리: workspace.TownLots/Lot_이름, 70×70, 금색 화살표 = 정면
- 모델 방향 주의: 우리 건물 모델은 정면이 +Z(피벗 LookVector 반대쪽). 자리의 정면 방향 d에 맞추려면 피벗 LookVector = -d.

| 자리 | 중심 (X,Z) | 정면이 보는 곳 | 비고 |
|---|---|---|---|
| 포탈 | (0,-385) | 포탈 광장/큰길(북) | DS_Portal 배치됨, DungeonGate 앞 |
| 현상수배소 | (-75,-265) | 큰길(동) | **완료 v1 (스마트 메시)** — 사용자 모델(빨간 깃발·책상·굴뚝, 8,264면) + 동쪽(+X) 박공 트인 곳 메움 + 4조각×1024 베이크 → 에셋 124781514076518, 높이 38. 이름 Plaza.현상수배소 (참조 스크립트 없음, BountyBoard 자리표시는 별개) |
| 대장간 | (85,-205) | 큰길(서) | DS_Smithy_V6 배치됨 |
| 상점 | (-150,-55) | 서쪽 골목(북) | **완료 v4** — 사용자 오픈형 모델 + 뒷면 구멍 메움·색 통일·내부 파편 정리 + 8조각×1024 재베이크 → 에셋 120023375532791, 높이 40, 모델 자체 간판, 판매용 투명 Body |
| 거래소 | (160,-90) | 동쪽 골목(북) | **완료 v2** — 사용자 모델 그대로 + 8조각×1024 재베이크 → 에셋 95215426655659, 높이 40, 정면(저울·남색 깃발)이 길 쪽 |
| 신전 | (-165,120) | 광장(남동) | **완료 v3** — 사용자 오픈형 모델(흰 대리석·첨탑) 그대로 + 8조각×1024 재베이크 → 에셋 138976977813756, 높이 45, 정수 지우기용 투명 Body |
| 명예의 전당 | (150,115) | 광장(남서) | **v5e 부품 방식 시험 중(115727756785733), 이전 완료 v3 (스마트 메시)** — 사용자 모델(받침대 4개·금색 깃발, 9,370면, 2K 텍스처) + 양쪽 박공 삼각형 막음·뒤 모서리 틈 기둥으로 메움 + 4조각×1024 베이크 → 에셋 132129536987286, 높이 36. (v4 80257784192639는 시험 후 사용자 판단으로 v3 복귀) |
| 길드 | (-60,215) | 광장(북서) | **완료 v2 (스마트 메시, 12-04 텍스처 다시 받은 판)** — 사용자 모델(선술집형 길드 홀, 주황 깃발·원탁, 8,933면) + 앞쪽 교차지붕 골짜기 틈 아래 지붕판 덧댐 + 4조각×1024 베이크 → 에셋 90676107116338(v1 108598727459213 대체), 높이 40. GuildEntrance(투명)는 정면 10스터드 앞으로 옮김(교관 4명이 여기 줄섬). 정면 = 모델 피벗 RightVector |
| 도서관 | (110,250) | 광장(북동) | **완료 v1 (스마트 메시)** — 사용자 모델(사방 트인 정자형 서고, 7,199면) + 구멍 없음 확인(지붕 안쪽 광선 검사) + 4조각×1024 베이크 → 에셋 89471415731165, 높이 40. 이름 Plaza.도서관 |
| 훈련장 | (-390,110) | — | 서쪽 길 끝 |

스크립트가 이름으로 찾는 Plaza 안 자리표시(대장간·길드·상점·거래소·명예의 전당·신전·DungeonGate·BountyBoard·PlazaSpawn)는 각 자리로 옮겨 둠. 새 건물은 같은 이름 자리에 넣고 자리표시를 교체.

### 사용자 모델 적용 절차 (12-04 상점부터)
1. 받은 GLB를 `문서\DungeonAssets\buildings_v1\`에 저장 → 블렌더로 열어 4방향 렌더 + 광선 검사(입구 뚫림).
2. 채색 없는 모델은 높이·위치로 면을 나눠 재질 슬롯(바닥/돌/나무/지붕/굴뚝 등) → 재질별로 분리해 FBX(조각마다 MeshPart).
3. Open Cloud로 Model 업로드 → 삽입 → 조각마다 Color(어두운 회색 돌·갈색 나무·청회색 슬레이트)·SmoothPlastic, DoubleSided, PreciseConvexDecomposition.
4. 정면을 피벗 +X로 맞추고 크기 맞춘 뒤, `fromMatrix(자리 위치, 자리 정면, 위)`로 자리에 놓음.
5. 스크립트가 찾는 이름(Plaza.상점 등)으로 바꿔 Plaza에 넣고 기존 자리표시 삭제. 스크립트가 쓰는 하위 파트(Body·GuildEntrance 등)는 투명하게 새로 넣는다.
6. 자리 표시(TownLots)는 숨기고 Built=true.

## C. 건물 프롬프트 v3 — 오픈형 (12-04, 대장간·포탈·훈련장 제외 전부 다시)
이유: 상점 v2(막힌 오두막 + 입구 하나)가 너무 작고 미니멀하고 안이 텅 빈 상자처럼 보임. 잘 나온 대장간·The Forge처럼 **지붕을 굵은 기둥이 받치고 두 면 이상 뚫린 오픈형 + 안을 용도 소품으로 채움**으로 방향 변경. (B의 "안은 비워 둔다" 규칙은 이 v3에서 폐기 — 옆이 뚫려 있으면 소품이 입구를 막지 않음)

공통 문구:
```
Game concept art: a 3D render of a large stylized low-poly open-air building for a grim dark fantasy dungeon survival game on Roblox, like a hand-built Roblox RPG town. Isolated single building on plain light grey background, three-quarter view from the front. Flat unlit colors only: no lighting, no shadows, no ambient occlusion, no glow, no light sources, every surface shown in its plain base color like an unlit albedo render. Open pavilion design: a big heavy roof held up by thick stone pillars and chunky timber posts, the front and at least one side completely open with no walls, only a solid back wall and low stone half walls, so the whole inside is clearly visible from outside. The inside is filled with big chunky solid props that show what the building is for, all standing firmly on the floor, simple thick shapes with no thin parts. Rich layered detail: wide stone platform with steps, thick timber beams and braces, layered roof with ridge, overhang and a small tower or chimney, heavy banners as thick solid boards. Large wide footprint, imposing and busy, NOT a small cottage, NOT minimal, NOT empty. Chunky faceted shapes, hand-painted flat textures. Muted desaturated palette: dark grey stone, dark brown timber, slate blue-grey roof, rusted iron, faded gold accents, plus the accent color named below. No text or letters anywhere. Strong readable silhouette. Subject:
```

| 건물 | Subject |
|---|---|
| 상점 | a merchant general store: a long heavy wooden sales counter across the open front, shelves along the back wall packed with crates, barrels, grain sacks and rows of potion jars as solid blocks, a big hanging signboard with a painted coin pouch emblem, accent color: deep green cloth awnings over the roof edge |
| 거래소 | a currency exchange and trading house: a raised stone trading floor with a big wooden exchange booth, a giant brass balance scale in the middle, stacked iron-bound strongboxes and chests, a large blank price board on the back wall, accent color: deep navy blue banners |
| 신전 | a temple shrine: a tall open colonnade of thick pale grey marble pillars under a steep roof with a pointed spire, a raised stone altar platform at the back with a large stone offering bowl, prayer benches as solid blocks, accent color: faded gold and white cloth banners |
| 현상수배소 | a bounty office: a huge thick wooden notice board wall covered with wanted posters painted flat onto it, a clerk's heavy desk with ledgers, a weapon rack made of thick solid blocks, iron lantern posts without light, accent color: dark blood red banners |
| 명예의 전당 | a hall of fame gallery: a long open colonnade with four large empty stone pedestals in a row for champion statues, laurel and crown emblems carved on the pillars, trophy shields on the back wall, accent color: royal purple banners with gold trim |
| 도서관 | a small archive library: an open-sided reading hall, tall heavy bookshelves full of book blocks along the back and side wall, two big reading tables with open book blocks, a small pointed spire on the roof, accent color: dark teal banners |
| 길드 | an explorers' guild hall: a big two-story hall with an open ground floor, a huge round meeting table, a large quest board, a heavy shield emblem crest above the front, stacked supply crates and maps rolled as solid blocks, accent color: burnt orange and bronze banners |
- 사용자 모델 검수 추가 항목(12-04 상점): 건물 **안에서** 카메라를 두고 렌더해 공중에 뜬 파편·삼각형 조각을 찾는다. 카메라 화면 픽셀로 광선을 쏴서 면 번호를 집고, 이웃 면이 없는 외톨이 큰 삼각형·공중에 뜬 작은 상자는 지운다(박공벽 같은 진짜 외톨이 면도 있으니 위치 보고 판단).
- 로블록스 메시는 RenderFidelity=Precise로 둔다(Automatic이면 멀리서 지붕이 가시처럼 깨져 보임). 한 메시 2만 면 넘으면 블렌더에서 조각으로 나눠 FBX.
- **텍스처 선명도(12-04):** 트리포 모델은 건물 전체가 8192 텍스처 한 장인데 로블록스 MeshPart 텍스처는 1024까지라 통째로 넣으면 뭉개짐. → 블렌더에서 면 수 기준으로 8조각 나누고(긴 축 반씩 계속 자르기), 조각마다 새 UV(Smart UV) + 1024 텍스처로 원본에서 색만 베이크(Cycles DIFFUSE color, bake UV를 active_render로). 조각당 1024라 약 8배 선명. 함수: 블렌더 driver_namespace `ds_rebake2(glb, 이름, 8)` / 현재 장면용 `ds_bake_current(이름, 8)`.
- 스튜디오 배치 함수 `_G.DS_Place(모델이름, 높이, "Lot_이름", "최종이름")`: 패키지 링크 제거·Precise·충돌 설정·정면 맞춤·크기·자리 배치·예전 자리표시의 투명 파트(Body 등) 옮겨 담기·자리 표시 숨김.

### 사용자 직접 제작 설정 (12-04 확정, 조사 근거)
- 로블록스 공식: 메시 하나당 삼각형 20,000개 한도, 텍스처 최대 1024×1024(20×20스터드 물체 기준 권장). 우리 건물은 40스터드 안팎이라 1장 1024면 흐림 → 받은 뒤 8조각×1024 베이크로 보완.
- 트리포 웹 「모델」→ **스마트 메시** 탭, 토폴로지 **삼각형**, 면 수 단순 건물 5,000~8,000 / 소품 많은 건물 10,000, 생성 개수 1, AI 모델 P2.0. (HD 모델 + 8K는 쓰지 않는다 — 표면이 울퉁불퉁하고 잔무늬가 뭉개짐)
- 스마트 메시는 형태만 나옴(회색) → 모델 선택한 채 왼쪽 「텍스처」에서 그림 한 장 모드로 컨셉 그림 업로드, **조명 제거 켜기**, 해상도 2K → 텍스처 생성(10크레딧).
- 디테일은 모양 말고 색(텍스처)으로. 마을 전체 화면 기준 100만 삼각형 아래 목표.
- 블렌더 베이크/내보내기 도구는 `문서\DungeonAssets\tools\ds_bake.py`(bake_current(이름, 조각수), export_fbx(경로)). sys.path에 tools 추가 후 import.


## 건물 안 소품 — 무료 에셋으로 채우기 (12-04 시험 → 폐기)

- 길드 안 소품을 지우고 스토어 무료 에셋(Decompiled Studios 소품 팩)으로 바꿔 봤으나 사용자 판단으로 **폐기**. 건물은 트리포 통짜 모델 그대로 둔다.
- 길드는 v2(90676107116338)로 원상 복구, 시험용 소품·키트 보관 폴더 모두 삭제.

## 배경·바닥 방향 (12-04 사용자 확정)

| 항목 | 결정 |
|---|---|
| 바닥 방식 | **블렌더 바닥 타일이 기본**(건물과 같은 손그림·로우폴리 그림체: 광장·큰길 돌판, 길 가장자리) + **지형(Terrain)+손그림 재질을 섞음**(넓은 흙·풀밭·빈 땅) |
| 바깥 배경 | **성벽 + 먼 도시 실루엣** — 마을 둘레 성벽, 그 너머에 들어갈 수 없는 낮은 디테일 석조 건물·첨탑 덩어리 + 안개로 큰 도시 속 느낌(원작 라비기온: 높은 회색 석조 건물·첨탑이 빽빽한 도시) |
| 재질 그림 출처 | **로블록스 재질 생성기(스튜디오 내장 AI, 무료) 먼저** → 별로면 트리포 이미지 생성(사용자가 뽑고 Claude는 프롬프트 제공) |
| 안 하는 것 | 건물 안 소품 교체(통짜 모델 그대로), 사실풍 텍스처 |

### 바닥 재질 1차 시험 결과 (12-04) — 로블록스 재질 생성기: 탈락
- 돌길: 손그림풍이긴 한데 파란 사각 무늬가 박혀 나와 어색. 2차 돌길·흙길은 텍스처가 아예 안 불러와짐(밋밋한 판).
- 풀밭 2종: 둘 다 사실적인 풀잎 사진 느낌 → 그림체 안 맞음.
- → 결정대로 **2번: 트리포 이미지 생성**으로 넘어감. 시험 판·재질은 삭제.

## D. 바닥 텍스처 프롬프트 (트리포 이미지 생성 → Nano Banana Pro, 정사각 1:1)

뽑은 그림은 Claude가 받아서 **이음매 없게(타일링) 가공** → 블렌더 바닥 타일·지형 재질에 씀.

공통 문구:
```
Seamless tileable game texture, perfectly flat top-down orthographic view looking straight down, the pattern fills the entire square edge to edge with no border and no perspective. Hand-painted stylized texture for a grim dark fantasy dungeon survival game on Roblox, same style as chunky low-poly hand-built Roblox RPG buildings. Flat even lighting only: no cast shadows, no highlights from a light source, no vignette, no glow. Simple painterly brush strokes, clean readable shapes, matte, low noise, NOT photorealistic, NOT cute. Muted desaturated colors. No text, no objects, no plants sticking up. Subject:
```

| 텍스처 | Subject |
|---|---|
| 광장 돌판 | large irregular flat paving slabs of dark grey and blue-grey stone, chunky shapes of different sizes, thick dark grey-brown gaps between slabs, a few small chips on the edges |
| 큰길 자갈 | rounded cobblestones of medium size in warm grey and dull brown-grey, packed tightly, dark mortar lines |
| 흙길 | packed dry dirt in muted grey-brown, soft painted patches of lighter and darker earth, a few tiny flat pebbles, faint cart wheel ruts |
| 풀밭 | dark muted olive-green ground with soft painted blotches of yellow-green and darker green, no individual grass blades, like a hand-painted lawn seen from above |

### 바닥 텍스처 v1 (12-04, 트리포 Nano Banana Pro로 Claude가 생성 → 적용)
- 4장 모두 거의 이음매 없이 나옴(가장자리 차이 ≈ 안쪽 차이). 흙·풀은 큰 얼룩 반복이 보여 저주파 평탄화만 함. 흙 1차는 나무판 짜임처럼 나와 프롬프트 수정 후 재생성(「no wood, no planks, no repeating geometric pattern」 추가).
- 파일: `assets/textures/ground/ds_ground_*.png` (기기: 문서\DungeonAssets\textures\ground)

| MaterialVariant | 기본 재질 | 이미지 에셋 | 칸/타일 | 쓰는 곳 |
|---|---|---|---|---|
| DS_Plaza | Slate | 133793309813775 | 28 | 광장 원판(PlazaFloor)·포탈 광장(PortalSquare) |
| DS_Cobble | Cobblestone | 111114653146920 | 14 | 큰길·골목(TownRoads) |
| DS_Dirt | Ground | 102496357065640 | 36 | 마을 바닥 전체(Plaza.Ground) |
| DS_Grass | Grass | 139296181801902 | 30 | (아직 안 씀 — 풀밭 구역용) |

- 원래 값은 각 파트 속성 OrigMaterial/OrigColor에 남겨 둠(되돌리기용).
- 다음: 블렌더 돌판 타일(각진 두께 있는 판)로 광장 가장자리·길 경계 입체감, 풀밭 구역, 조명·안개.

## 마을 배치 v3 — 큰길 양옆 (12-04 사용자 선택)

포탈 광장(남) → 자갈 큰길(폭 30, z −250~−50) → 분수 광장(지름 124, 스폰) → 북쪽에 신전·명예의 전당. 건물 사이 약 12칸.

| 건물 | 위치 (X, Z) | 정면 |
|---|---|---|
| 포탈 (+DungeonGate) | (0, −290) | 북(+Z) |
| 대장간 (DS_Smithy_V6 + 자리표시 투명) | (−47.5, −199.5) | 동(+X, 큰길) |
| 거래소 | (−38, −139.5) | 동 |
| 도서관 | (−42, −83) | 동 |
| 현상수배소 (+BountyBoard) | (38.5, −193.5) | 서(−X, 큰길) |
| 상점 | (39.5, −139.5) | 서 |
| 길드 (+GuildEntrance) | (41, −83) | 서 |
| 신전 | (−38, 83) | 남(광장) |
| 명예의 전당 | (40, 78) | 남 |
| 훈련장 | (−102, 0) | 광장 서쪽 골목 |

- 길: TownRoads = Avenue(자갈)·TrainingPath·PortalSquare(지름 100, 돌판). 이전 길은 ServerStorage.TownLayoutV2_Backup, 이전 위치는 각 모델 속성 LayoutV2Pivot.
- TownLots 자리판은 전부 숨김(Built). VFX 시험대는 (+260, +200) 밖으로 뺌.

## E. 3D 바닥 타일 v1 (12-04, 트리포로 Claude가 생성)

흐름: 무료 이미지(Nano Banana Pro)로 타일 컨셉 → **HD 모델 · 텍스처 끔 · 8K 끔 · 부분별 끔 = 30크레딧**(스마트 메시 100은 비쌈, 커브만 시험으로 씀) → 2K 텍스처 10크레딧 → 웹 「내보내기」 GLB → 블렌더: 바닥면 삭제·3,200면으로 줄임·새 UV에 원본 색 굽기(1024) → FBX 업로드.
- 이번 사용: 커브 100 + 타일 5×30 + 텍스처 6×10 = **310 크레딧**.
- 주의: 줄이기(데시메이트)만 하면 UV가 섞여 색이 깨짐 → 반드시 원본→저폴리 굽기.

컨셉 공통 문구(정사각 타일):
```
Game asset concept art: a 3D render of ONE single square floor tile module for a stylized low-poly Roblox RPG town, seen from a three-quarter top-down angle, isolated on a plain light grey background. The tile is a perfectly square flat block with straight vertical cut sides and a flat bottom, thickness about one tenth of its width, so many copies can be placed side by side in a grid. Flat unlit colors only: no lighting, no shadows, no ambient occlusion, no glow. Chunky simplified faceted shapes, hand-painted flat textures, matte, grim dark fantasy mood, NOT cute, NOT toy-like. Muted desaturated palette. Nothing standing on top, no plants, no props, no text. Subject: …
```

| 타일 | 에셋 ID | 면 수 |
|---|---|---|
| 광장 돌판 A (어두운 청회색) | 115078928857461 | 3,200 |
| 광장 돌판 B (금 간 돌판) | 116641714454116 | 3,200 |
| 자갈 A | 100639933300764 | 3,200 |
| 자갈 B (빠진 돌·흙) | 136636180315379 | 3,200 |
| 흙 + 디딤돌 | 107702404550610 | 3,200 |
| 연석 (길 가장자리) | 133796881082032 | 1,600 |

배치(Workspace.GroundTiles3D, 134개, 15칸 타일): 큰길 2줄×13 자갈(A 60%·B 40%) + 양쪽 연석, 분수 광장 반지름 62·포탈 광장 반지름 50 돌판(A 60%·B 40%), 건물 앞·광장 가장자리 12곳 흙+디딤돌. 타일마다 90° 단위 무작위 회전 + 높이 ±0.08 + 밝기 0.9~1.04 → 같은 모양 반복이 덜 보이게. 원본은 ServerStorage.GroundTiles.

## 명예의 전당 v5 — 부품 분리 워크플로 시험 (12-04)

사용자 방식: 컨셉 1장 → 분해도(부품 펼친 그림) → 부품별로 자르기 → 부품마다 멀티뷰 → 부품마다 3D → 블렌더에서 조립.

| 부품 | 멀티뷰 | 설정 | 크레딧 | 블렌더 처리 |
|---|---|---|---|---|
| 본체(지붕·기둥·뒷벽·받침대·단상) | 5f1f7517 | HD, 울트라 메시, 4K 텍스처, 조명 제거, PBR 끔, 30만 면 | 65 | 28만 면 → 9만 면, 가로로 8조각(각 ~1.1만 면) × 1024 베이크 |
| 민무늬 깃발 | c2b96398 | HD + 2K 텍스처, 울트라 끔, 2만 면 | 40 | 3천 면 × 512 |
| 왕관 깃발 | 0ce7ffcb | 〃 | 40 | 3천 면 × 512 |
| 굴뚝 위 | 9bb850c2 | 〃 | 40 | 3천 면 × 512 |
| 굴뚝 아래 | 9abae77f | 〃 | 40 | 안 씀(굴뚝 위만으로 충분) |

- 합계 약 225 크레딧. 결과 13개 메시, 약 10.5만 면. 깃발 4개(왼쪽부터 민무늬·왕관·왕관·민무늬)는 앞 처마 밑 기둥 사이, 굴뚝은 지붕 뒤쪽.
- 에셋 **133177887978986** → 최종 **115727756785733**(v5e: 깃발 윗단을 앞 처마 보 밑면에 0.008 박아 붙임, 굴뚝은 용마루 위로 옮겨 처마 안쪽으로 안 삐져나오게, 높이 38.43(굴뚝이 올라간 만큼 — 건물 크기는 그대로)). 이전 v5d 139783748130729. 원본 모델의 한쪽 박공 끝(뒤 모서리 기둥·지붕 모서리)이 깨져 있었음. v5b에서 기둥만 복사해 붙였다가 위가 톱니처럼 뜯기고 지붕과 안 붙어 실패 → v5c/d: 멀쩡한 반대쪽 끝(x>0.40) 전체를 좌우 대칭 복사해 깨진 끝을 통째로 교체(겹침 0.008), 잘린 뒷벽 판 끝은 기둥 뒤로 곧게 맞춤, 왕관 깃발 뒷면(검정)은 금색 한 점으로 UV 고정. 블렌더 파일 hall_v5/hall_v5.blend, DS_Place 높이 36, (40,78) 남향. v3는 ServerStorage.HallV3_Backup 에 보관 → 사용자 비교 후 결정.
- **블렌더 주의(이번에 겪은 버그):** 스마트 UV를 temp_override 로만 돌리면 실제로는 '이전 활성 오브젝트'(원본 고해상도 포함)의 UV를 덮어쓴다 → 텍스처가 타일 단위로 뒤섞임. 반드시 `view_layer.objects.active = lo` 를 먼저 지정하고 편집 모드 진입. 원본이 망가졌으면 GLB를 다시 불러와 베이크.
- 베이크는 DIFFUSE 대신 EMIT(텍스처→방출 연결)로 — 조명/금속 영향 없이 색만 옮겨짐.
- 검수 항목 추가: 3D 결과에서 **네 모서리 기둥이 다 있는지** 광선으로 확인(옆면에서 가로 광선 → 앞·뒤 모서리 둘 다 맞는지). 트리포가 한쪽 모서리 기둥을 빼먹는 경우가 있음.

## 건물 v4 일괄 교체 — 바탕화면 시안 멀티뷰 → HD v3.5 (12-04)
- 입력: 사용자 바탕화면 `<건물> 시안` 폴더의 본체 멀티뷰 4장(정면·좌·뒤·우) → Tripo MCP `multiview_to_model` (HD v3.5, geometry detailed, face 50만, 4K 텍스처, delight, PBR 끔). 건물당 약 65크레딧, 7채 + 대장간 깃발 1개 ≈ 500크레딧 (잔액 19020).
- 다운로드: 블렌더 안에 127.0.0.1:8765 작은 수신 서버 → 브라우저 탭에서 Tripo URL fetch 후 POST → `문서\DungeonAssets\tripo_raw` 저장 (사용자 클릭 없음).
- 블렌더: 정면을 −Y로 회전 → 11만 면 데시메이트 → 가로 8조각(조각당 ~1.4만) → 조각마다 Smart UV + 1024 EMIT 베이크. **베이크 cage 0.002 / 최대거리 0.008** (0.006/무제한이면 처마 아래·뒤면에 반대쪽 지붕 색이 번져 흰 얼룩 생김 — 현상수배소에서 발견, 전부 다시 구움).
- 스튜디오: `tools/ds_place2.luau` `_G.DS_Place2(src, 이름, x, z, 정면방향, 높이)` + 배치 후 큰길에서 캡처해 정면 확인, 틀리면 `_G.DS_Turn(model, 각도)` (도우미 투명 파트는 제자리). 텍스처만 바꿀 땐 `_G.DS_Swap`.

| 건물 | 에셋(최종) | 높이 | 정면 |
|---|---|---|---|
| 대장간 v7 | 113375181145172 | 40 | 큰길(+X) |
| 상점 v4 | 108693315998693 | 40 | 큰길(−X) |
| 거래소 v4 | 91292499834377 | 40 | 큰길(+X) |
| 현상수배소 v4 | 98307363930113 | 40 | 큰길(−X) |
| 도서관 v4 | 124152372928286 | 40 | 광장(+Z) |
| 길드 v4 | 115981559255089 | 40 | 큰길(−X) |
| 신전 v4 | 118664225774531 | 48 | 광장(−Z) |
| 명예의 전당 v5e | 115727756785733 | 38.4 | 광장(−Z) |
- 이전 버전은 ServerStorage `<이름>_PrevBackup`, 대장간 v6은 ServerStorage.DS_Smithy_V6.

## 마을 배치 v4 — 큰길 한 줄, 1.3배, 포탈 옆 명예의 전당 (12-04)
- 수정: 거래소 뒷벽 튀어나온 상자·턱 삭제(빈 자리 돌 받침 파트 BackPatchA/B) → 에셋 122798439176692, 길드 탁자 위 떠 있던 검은 덩어리 2개 삭제 → 129117219585311, 도서관 가운데 깨진 의자·탁자 묶음 삭제 → 106604724559466.
- 크기: 각 건물 바닥 긴 변 74칸(이전 대비 약 1.2~1.6배)으로 통일. 키가 너무 커지는 현상수배소(58)·신전(66)만 높이 기준으로 조금 줄임.
- 정렬: 메시 파트 회전값이 FBX마다 제각각이라 바닥 넓이가 최소가 되는 각도를 찾아 축에 맞춤. 정면 판별 = 블렌더 조각 순서(_1→_8 = 블렌더 +X) 기준 front = (−z, x) — 명예의 전당으로 검증.
- 위치 (큰길 폭 30, z −50~−400, 건물 중심 x=±57, 간격 84):

| z | 서쪽(정면 +X) | 동쪽(정면 −X) |
|---|---|---|
| −100 | 신전 | 길드 |
| −184 | 도서관 | 상점 |
| −268 | 거래소 | 현상수배소 |
| −352 | 대장간 | 명예의 전당(포탈 바로 앞) |
- 포탈 광장·DungeonGate·DS_Portal·바닥 타일 −160 이동(포탈 z −450). 큰길 타일 40장 복제해 연장. 이전 배치 백업 ServerStorage.TownLayoutV3_Backup.
- **(12-04 밤) 크기 재조정:** v4 배치가 캐릭터에 비해 너무 커서 높이 기준으로 줄임 — 기본 46칸(신전 54·현상수배소 44·명예의 전당 42), 건물 중심 x=±47, 간격 66, 큰길 z −50~−330, 포탈 z −372. 대장간은 폭이 넓어 3칸 바깥으로.

## 마을 소품 v1 (12-04) — 62종 3D 생성 완료
- 컨셉: 트리포 웹 Nano Banana Pro(무료) 1:1, 소품 공통 문구(아래) + Subject. 얇은 부분(무기 거치대·저울·원탁)은 「extra thick, nothing thin」으로 다시 뽑음(…2).
- 3D: Tripo MCP `image_to_model` HD v3.5 · standard · face 40000 · 텍스처 2K · delight · PBR 끔 → 개당 약 40크레딧. 분수 v2만 멀티뷰 4장 → HD detailed 50만·4K.
- 사용 크레딧: 약 2,500 (잔액 19,020 → 16,515).
- 파일(기기): `문서\DungeonAssets\tripo_raw\prop_*.png`(컨셉) · `문서\DungeonAssets\props_raw\*.glb`(모델) · `props_raw\preview\*.png`(확인용 렌더)
- 다운로드 자동화: MCP로 받은 서명 URL 목록을 `device_commit_files`로 기기에 JSON으로 보내고 블렌더가 읽어서 병렬 다운로드(붙여넣기 없음).

공통 문구:
```
Game asset concept art: a 3D render of ONE single stylized low-poly prop for a grim dark fantasy dungeon survival game on Roblox, like a hand-built Roblox RPG town. Isolated on a plain light grey background, three-quarter view from the front. Flat unlit colors only: no lighting, no shadows, no ambient occlusion, no glow, no light sources, every surface shown in its plain base color like an unlit albedo render. Chunky faceted shapes, hand-painted flat textures, solid thick shapes only, no thin parts, heavy and imposing, mature dark fantasy mood, NOT cute, NOT toy-like. Muted desaturated palette: dark grey stone, dark brown timber, slate blue-grey, rusted iron, faded gold accents. No text or letters anywhere. Strong readable silhouette. Subject: …
```

| 구역 | 소품 |
|---|---|
| 스폰 광장 | fountain2(분수 v2), bench, lamp, planter, banner, waystone |
| 마을 거리 | barrel, barrelstack, crates, cart, well, brazier, firewood, hay, stall, signpost, trough, noticeboard, tavernset, claypot, lionstatue, herostatue, tent, campfire, rubble, archway, tree, bush, rocks, fishcrate, shopsign, lumber |
| 상점 | counter, shelf, sacks, potioncabinet |
| 대장간 | anvil, forge, grindstone, quenchtub, armorstand, weaponrack2 |
| 거래소 | scale2, strongboxes, goldbags |
| 신전 | altar, pew, candles, goddess |
| 도서관 | bookshelf, readingtable, lectern, scrollrack, globe |
| 현상수배소 | clerkdesk |
| 명예의 전당 | pedestal, trophies |
| 길드 | guildtable2, monsterhead |
| 공용 실내 | chair, table, chest |

## 마을 소품 배치 v2 (12-04 밤) — 다시 배치
- v1 배치(소품을 구역마다 대칭으로 채움)는 사용자 판정 「연관 없는 곳에 물건만 때려박음」 → 전부 걷고 다시 배치.
- 원칙과 좌표 전부: `tools/town_props_layout.luau` (Studio 명령창에서 실행하면 그대로 재현).
  - 소품은 「장면」 단위(아침 장 노점+짐 내린 수레, 파티 모집 게시판, 우물, 노천 먹거리, 대장간 길가 진열…)로만, 장면 없는 자리는 비움.
  - 건물 하나 = 장면 하나. 대칭은 기념물(명예의 전당 사자, 포탈 문 화로·깃발)만.
  - 건물 안은 원래 모델 가구와 겹치는 건 뺌(빈 바닥·받침대 위만).
  - 배경 나무는 숲 덩어리 15개 + 빈터, 덩어리 가장자리에 덤불·바위.
  - 참고: 위쳐3 노비그라드(구역마다 성격, 일부러 비뚤게, 장면 단위 「beautiful corner」), 레데리2 마을(사는 사람이 남긴 흔적), 원작 라프도니아(차원광장 앞 대로변 = 치안 좋은 중심가).
- 소품 파이프라인(블렌더): glb 정렬(앞면 −Y) → 저폴리(작은 것 2200·보통 3200·큰 것 5000·분수 14000 삼각형) → 512 텍스처(분수·노점·텐트·아치·나무 1024) 굽기 → FBX 묶음 → Open Cloud 업로드 → `ServerStorage.DS_Props`(62종, 피벗 = 바닥 중앙).
  - 묶음 에셋: pack0 132784614852978 · pack1 137837857711943 · pack2 74674146041521 · pack3 82901012453318 · pack4 117312622646604 · pack5 96193409255841 · pack6 73736789319656 · 나무 v3 110573248654973(잎 색을 텍스처에서 진하게 — 텍스처 있는 MeshPart는 Color로 색이 안 바뀜)
- 조명(마을): Ambient 80,80,88 · OutdoorAmbient 126,130,146 · Brightness 2.6 · ClockTime 13.3 · Atmosphere Density 0.34 / Haze 1.4. 원래 값은 Lighting 속성 `Orig_*`·`Orig2_Ambient`에 보관. 건물 안 은은한 보조등 `Plaza.PropLights`(건물당 2개 + 대장간 화덕 불). 가로등·화로·촛대에 불빛(FX).
- 기타: 옛 분수·현상금 판자는 `ServerStorage.PlazaOld_Backup`, 던전 문 기둥·상인방은 투명 처리(속성 `OrigT`)하고 아치 소품으로 감쌈. 광장 바깥 잔디 `Plaza.GrassFrame`.

### 배치 v2 수정 (12-04 밤, 사용자 피드백)
- 명예의 전당: 단상(받침대) 위 트로피·몬스터 머리, 가운데 영웅상 치움 → 나중에 **플레이어 캐릭터 석상** 자리. 계단 양옆 사자상은 유지.
- 갑옷 거치대(armorstand) 전부 뺌 — 「너무 크고 별로」. 앞으로 쓰지 않음.
- 대장간 건물 0.72배로 줄임(모루가 사람 키에 맞게). 기준점 = 건물 앞 땅(x −31, z −294). 원래 위치·크기는 각 부품 속성 `OrigCF`·`OrigSize`.
- 던전 입구: 옛 보라 판자 문 + 아치 소품 → **새 원형 포탈 DS_Portal**(90° 돌려 고리가 큰길 쪽을 봄, 원래 값 속성 `OrigPivot`). `DungeonGate.Portal`을 고리 안 보라 원판(지름 22.5, Neon, 반짝이 입자)으로 바꾸고 `WorldPivot`을 (0,13,−372)로. 입장 손잡이는 원판 아래 `PromptAnchor`(단상 높이)에 달림 — `Floor1Service`.
- 가로등 → **lamptall**(블렌더에서 기둥만 0.75 늘림, 높이 26.25). 큰길은 건물 사이마다 양쪽 대칭(z −63·−129·−195·−261·−327, x ±18.5). 에셋 118519565635867.
- 도서관: 블렌더에서 건물 메시의 뭉개진 뒤 책장·옆 책장·책상(책 포함) 면을 지움(`buildings_v2/library/library_v5.blend`, `ds_library_v5b.fbx`, 에셋 105145540504281). 빈 자리에 새 bookshelf(높이만 14.5로 늘림) 뒤벽 3·옆벽 2, 새 readingtable(책 포함, 15×4.8×8.6) 2, 의자·지구본·독서대. 옛 메시 `ServerStorage.Library_v4_Backup`.
- (23시) 2차 피드백: 포탈 광장 서쪽 상자·가로등 삭제 / 큰길 가로등 x ±16.5로 안쪽 당김 / 광장 가로등은 대칭 4개만((±52,−27)·(±57,29)) / 도서관 의자 4개 책상 쪽으로, 검게 보이던 독서대 삭제, 책상 자리 남은 조각(세로 면)까지 지운 메시 v5d(에셋 116809099325183).
- (23시 15분) 광장 벤치 6개를 사용자가 표시한 자리로 옮김(분수 둘레 → 서쪽 가장자리 2·남쪽 스폰 쪽 2·게시판 옆·나무 북쪽), 노천 탁자 2개 똑바로 한 줄 정렬.
- (23시 20분) 광장 벤치를 두 개씩 붙여 세 쌍(서쪽 가장자리·남쪽 스폰 앞·북동쪽), 노천 탁자는 하나만 남겨 (18,40)으로. 작업 중 Plaza 모델 전체가 (−15.5, +4.56, −8) 밀려 있던 것을 스폰 패드 (0,0.6,32) 기준으로 되돌림.
- (23시 21분) 대장간 「대장간」, 던전 입구 「던전 입구 (매칭)」 머리 위 글자 제거(ServerStorage.RemovedLabels_Backup에 보관).

### 성벽 도시 배경 (12-05)
- 원작 라프도니아 = 30m 성벽의 성채 도시 + 빽빽한 라비기온 → 마을을 성벽으로 두르고 벽 안팎을 집·첨탑으로 채움. 사용자가 그림 시안 5장 확인 후 트리포 3D(각 ~40크레딧).
- 에셋: 성벽 bgwall 82892652032988 · 탑 bgtower 84182493053469 · 성문 bggate 129457700299654 · 집 블록 bgcityA 100987391388238(v3 — 뒤쪽 L자 평판 실루엣을 블렌더에서 떼고 텍스처 0.8배 어둡게) · 첨탑 bgcityB 127157170828478. 원본 `props_raw/bg_*.glb`, FBX `props_fbx/bg_*.fbx`.
- 배치 `tools/city_backdrop.luau`: 벽 x=±175, 북 z=−500, 남 z=+130(성문 폭 ±62), 벽 높이 49·두께 25, 탑 0.7배(높이 ~69), 성문 1.3배, 집 블록 0.6배(±10%)·x=±122 띠 + 북쪽·남쪽 띠, 벽 밖 첨탑 1.1배. 모두 Box 충돌. 대기 Density 0.34·Haze 1.6.

### 성벽 도시 배경 v2 (12-05 00시 30분)
- 피드백: 「나무·건물 겹침, 포탈이 원래 도시 중앙 느낌, 나열 말고 자연스럽게」 → 직사각 벽·줄 세운 집을 버리고 타원 성벽 + 골목을 남긴 흩뿌림 배치로 다시 만듦. 포탈 (0,−372)이 성벽 타원 중심 (0,−360) 근처.
- 규칙: 집은 다트 던지기(최소 간격 0.8×반지름 합), 마을 본체·스폰~성문 길·골목은 비움, 첨탑은 도시 안 4·밖 8. 나무는 블록 회전 상자와 겹치면 삭제.
- 북쪽 도시가 Plaza.Ground(±550) 밖이라 같은 재질로 바닥·잔디 연장(CityBackdrop.GroundExt).

### 플레이 구역·안개 (12-05 00시 40분)
- 사용자 결정: 플레이어는 마을(광장·큰길·포탈 광장) 흙바닥 안에서만 움직이고, 밖은 안개로 막고 그 뒤로 큰 도시처럼 보이게. 배경은 「행색만」.
- `CityBackdrop.PlayBounds` 투명 벽 4장(x ±87, z +71/−435, 높이 120). `EdgeFog` 연기 입자 띠 4개(경계 바깥 12~20). 대기 Density 0.42·Offset 0.25·Haze 1.8.
- 구역 안 9×21 지점(눈높이 6)에서 광선을 쏴 한 번도 안 맞는 집 블록 삭제 → 56→26채. 배경 MeshPart: CastShadow·CanCollide·CanQuery·CanTouch 끔, RenderFidelity Performance.
- (00시 15분) 피드백 「안개가 너무 가까워 안개 마을 같음」 → 안개 띠를 경계 바깥 약 50(x ±140, z +125/−490)으로 물리고 옅게(투명 0.72~0.76), 대기 Density 0.3·Offset 0·Haze 1.4. 가까운 곳 맑고 먼 성벽·첨탑만 흐림.
- (00시 20분) 사용자가 직접 걸어 보고 「수정 전이 낫다 — 밝은 게임이 아니고 후보정 들어가면 더 어두워질 것」 → 첫 안개에서 반의반발만 뒤로: 띠 x ±112·z +96/−460(경계 바깥 약 26), 투명 0.58~0.63, 대기 Density 0.4·Offset 0.2·Haze 1.7. **방향: 안개는 가깝고 진한 쪽, 어두운 톤.**
- (00시 20분) 성문 왼쪽에 박혀 있던 탑 삭제, 성문 양옆 벽을 성문 가장자리에서 끝나게 다시 맞춤(튀어나온 벽 끝 제거). VFX 시험 두 개(StylizedSlam·SlamDust) 머리 위 글씨 삭제.

### 조명: 해가 거의 다 진 해 질 녘 (12-05 15시 50분 — **지금 쓰는 것**)
- 사용자 「완전 밤은 너무 어두워 분위기가 죽는다」 → 하늘 위는 검고 서쪽 끝만 붉은 띠, 땅은 어둡지만 형태가 보이게. 재현 `tools/lighting_late_dusk.luau`(값은 그 파일 — STATUS 1-4 와 같음)

### 조명: 완전 밤 (12-05 15시 20분 — 30분 쓰고 바꿈)
- 사용자 「해 질 녘 말고 완전 밤으로」. ClockTime 0(자정), Brightness 1.6, 노출 0, Ambient (40,42,62)·Outdoor (70,76,108), ColorShift_Top (150,170,220) 푸른 달빛.
- 대기 Color (62,72,104)·Decay (22,26,44)·Density 0.35·Glare 0·Haze 1.2. 후보정 `NightGrade`(옛 DuskGrade) 대비 0.14·채도 −0.05·색조 (205,214,255). SunRays 끔. 별 3000. Bloom·가로등·화로 불빛은 그대로.
- 재현 `tools/lighting_night.luau`. 해 질 녘으로 되돌리려면 `tools/lighting_dusk.luau`.

### 조명: 해 질 녘 (12-05 01시 30분)
- 사용자 선택 「해 질 녘」 + 앞서 정한 「밝지 않은 게임, 어두운 톤」.
- ClockTime 17.15·위도 20 → 해가 서쪽(−X) 고도 약 13°. Brightness 2.8, Ambient (78,64,68), OutdoorAmbient (128,100,96), ColorShift_Top (255,168,108).
- 대기 Color (196,163,148)·Decay (104,82,94)·Glare 0.45. ColorCorrection `DuskGrade` 대비 0.12·채도 −0.12·색조 (255,238,222). Bloom 0.6/28/1.4, SunRays 0.08/0.7, DepthOfField 먼 곳 0.2(초점 40, 반경 120).
- FX 불빛(가로등·화로·촛대 22개) 1.9배·(255,176,104)·그림자 끔. 이전 값은 `DayBrightness` 속성. 전체 재현 `tools/lighting_dusk.luau`.
- (01시 30분) v2 피드백 「반사 효과, 광원 더 어둑, 더 검은 하늘에 해가 지는 느낌」 → ClockTime 17.75(해 고도 약 4°, 별 보이는 짙은 남색 하늘), Brightness 2.2, 노출 −0.3, Ambient (58,48,56)·Outdoor (98,78,82), 환경 반사 1, 대기 Glare 0.6. 건물 Reflectance 0.06·길 0.1·포탈 0.08(원래 값 `DayReflectance`).
- (01시 35분) 「가로등 은은하게, 너무 삭막」 → 큰가로등 14개: 아래로 비추는 SpotLight(120°, 밝기 1.6, 범위 26)로 바닥에 빛 웅덩이 + 등 둘레 후광(겹친 원 9장 BillboardGui, 8스터드, (255,150,62)) + PointLight 0.9/26. 화로 4개 후광. 건물 안 보조등 16개 0.75·따뜻한 색. Bloom 문턱 1.2·세기 0.7.
- (01시 45분) 「색감 더, 바닥에도 은은히, 원 후광이 투박」 → 빛 텍스처 3장을 코드로 그려(블렌더 numpy) 업로드: ds_glow(이미지 138515634010311) · ds_flare(117668346286721) · ds_pool(112149066470948). 가로등 후광 = flare 14스터드·밝기 4, 화로 = glow 10스터드. 가로등 밑 바닥 빛 웅덩이 14개(`workspace.LampPools`, SurfaceGui 빛 영향 없음, 28×28). 후보정 채도 +0.08·대비 0.16·색조 (255,232,212). 더 좋은 효과(움직이는 불꽃, 빛줄기 Beam, 먼지 입자 등)로 계속 올릴 수 있음.

### 살아 있는 마을 (12-05 01시 50분)
- 피드백 「고정된 그림자·빛 말고 일렁이고 움직이는 세상, 지금은 딱딱한 레고 세상」.
- `src/client/TownAmbience.luau` (내 화면에서만, 카메라 260 안만): 가로등 불빛 ±14%·화로/촛대 ±30% 일렁임(노이즈 두 겹) + 후광 크기·바닥 빛 웅덩이가 같이 숨쉼 / 나무 1.1°·덤불 1.8° 바람 흔들림 + 돌풍 / 깃발 위쪽 축으로 2.6° 펄럭 / 가로등마다 떠다니는 빛 먼지 입자. 원래 값은 FlickerBase·SwayBase 속성으로 고정(재수집해도 안 밀림).
- 장소: GlobalWind (4,0,2.5) → 안개 입자 흐름, 노을빛 구름 Clouds(덮임 0.5·밀도 0.45·(120,100,118)).
- (01시 55분) 「주요 건물 광택·화면 은은한 효과, 가로등 빛줄기 별처럼 박혀 안 예쁨, 건물 안 너무 밝음」 → 건물·포탈 SmoothPlastic+반사 0.1~0.12(길에 주면 하얗게 번쩍여 길은 재질 유지+반사 0.1), Bloom 0.85/40/1.05, 가로등 후광 빛줄기 빼고 부드러운 glow 9스터드(일렁임은 TownAmbience), 건물 안 보조등 0.32, 노출 −0.15·Outdoor (112,90,96).

## 그림체 기준 (12-05 02시 — 사용자 결정)
- **B = 깔끔한 로우폴리(평평한 색면)** → 마을 NPC·플레이어·장비·아이템. 대표 그림 `문서\DungeonAssets\style_refs\STYLE_B_town_npc_player (felix).png` (거래 중개인 페릭스 시안).
- **A = 질감이 그려진 사실풍 페인팅(때·주름·그림자)** → 던전 몬스터. 대표 그림(임시) `style_refs\STYLE_A_dungeon_monster (harman).png` (잡화상 하르만 시안) — 몬스터 A 시안이 확정되면 그걸로 바꿀 수 있음.
- 같이 지킬 것: 머리 크기·몸 비율·면 수 수준은 A·B 같게, 채도 낮춘 같은 색 계열.
- **시안 만드는 방법 고정:** 트리포 이미지 생성 → 「더 많은 템플릿」 → **「동일 스타일 파생」**에 해당 대표 그림을 넣고 대상만 바꿔 뽑는다(그림체가 매번 달라지는 것 방지).

## NPC 외형 방식 (12-05 — 사용자 승인 「오케이 한번해봐 시작해」)
- 참고: 로블록스 인기작 **The Forge** — 각진 블록 몸 + 손으로 그린 평면 옷(클래식 셔츠·바지) + 애니풍 머리카락 액세서리 + 단순한 얼굴, NPC는 일하는 장면 속에 세움.
- 트리포 3D 대신 **로블록스 몸**. 머리카락·수염·모자·안경·귀 같은 **딱딱한 액세서리만** 카탈로그에서(게임 안 NPC는 구매 불필요). 겹옷(레이어드)·아바타 번들 몸은 안 씀.
- 옷·얼굴은 `tools/npc_clothes.py`(PIL)로 직접 그림 → `문서\DungeonAssets\npc_clothes\` → Decal 업로드 → 이미지 ID를 `Config/NpcLooks.luau`에.
- 기본 R15 머리는 움직이는 머리라 얼굴 그림이 안 붙음 → `NpcLook.dress`가 머리를 숨기고 **클래식 머리(SpecialMesh Head) + 얼굴 Decal**을 덧댐.
- 대장장이 볼그림: 키 0.85·폭 1.2(드워프). 뒤 앞치마 액세서리는 넓은 몸에서 검은 덩어리로 보여 뺌.
- 마법사 교관 일레나: 사용자 요청대로 **젊은 미녀**(은발·마녀 모자·남색 로브).

### 얼굴·머리 교체 (12-05 03시 — 사용자: 「눈이 너무 별로, 얼굴 픽 잘못된 듯, 다른 겜이 주로 쓰는 얼굴 조사」, 「빨강·파랑 옷 애 머리 화려하게」)
- 조사: The Forge NPC(광부 프레드·탐욕의 세이·마리아 등)는 **로블록스 클래식 얼굴**(검은 점 눈·굵은 눈썹·단순한 입)을 그대로 씀. Fashion Frenzy 같은 인기작은 크리에이터 스토어의 **무료 애니풍 얼굴 데칼**을 씀.
- 그래서 직접 그린 얼굴은 버리고: 하르만·볼그림·가렛(아저씨들) = 클래식 얼굴(승리의 미소·비관주의자·응시), 아델린·오르벨·일레나 = 애니풍 데칼(파랑·초록·보라 눈), 카일 = 붉은 눈 날카로운 데칼, 페릭스 = 눈 감고 웃는 데칼.
- 머리: 카일 = 붉은 긴 스파이키(130455305856045), 페릭스 = 금갈색 울프컷(116940829064663), 일레나 = 은발 앞머리가 눈을 가려 긴 흑발(15420332607).
- 주의: 얼굴 데칼은 앞머리가 눈을 덮는 머리와 같이 쓰면 안 보임 — 머리 고를 때 미리보기로 확인.
- (03시 20분) 사용자 「파랑 둘(일레나·페릭스)·초록(오르벨)·흰옷(아델린) 얼굴·머리 별로」 → 후보 3개씩 미리보기 후 사용자 선택:
  일레나 = 진보라 긴 머리(135055887551303) + 보라 눈 웃는 얼굴(이미지 4213810060) / 아델린 = 금발 웨이브(108194721964033) + 노을빛 눈 얼굴(3514936545)
  오르벨 = 짧은 은발(73887995698715) + 실눈 미소(11577186054), 안경 유지 / 페릭스 = 긴 갈색 낮은 묶음머리(15677811719) + 미남 미소(10008676831)

## NPC 일하는 장면 (12-05 03시 반 — 외형 확정 후)
- `tools/npc_scenes.luau` 로 `Plaza.NpcScenes.<id>` 생성: 길가(큰길 연석 x=±16 안쪽, x≈±19~21) 흙바닥에 소품(DS_Props 0.3~0.75배 축소) + `Spot`(서 있을 자리·방향) + 얼굴 비추는 은은한 불빛(PointLight 0.9/13).
- 하르만 = 계산대 뒤(저울·금화 자루·상자·자루·등불) / 볼그림 = 모루·화로·담금통·장작·화로 / 아델린 = 여신상 곁 작은 제단 + 촛대 둘 / 페릭스 = 사무 책상 뒤 금고·상자·금화·저울·등불 / 카일 = 게시판 옆 탁자 위 몬스터 머리 + 무기 거치대 / 오르벨 = 독서 책상(촛불) 뒤 책장·두루마리 선반 / 가렛 = 사자상 사이 의자·받침대·전리품·깃발·화로.
- 소품 앞면 = MeshPart LookVector 쪽 → 큰길 쪽을 보게 놓음. 키 큰 소품(제단 0.6배)이 NPC를 가리면 줄일 것.
- `TownNpcService`: Spot 이 있으면 그 CFrame 에 NPC 를 세우고 말 걸기 기준 Body 도 그리로 옮김.

## 교관 3명 외형 (12-05 03시 40분)
- 옷은 직접 그림(`npc_clothes.py`): 전사 = 사슬갑옷 + 붉은 겉옷·강철 장화 / 궁수 = 초록 가죽옷·화살통 끈 / 도적(쉐이, 여) = 보라·검정 가죽옷·징.
- 얼굴 조사: 로블록스 공식 클래식 얼굴 553개 목록 = 크리에이터 문서 「Classic and Dynamic head comparison」(이미지 파일 이름에 에셋 ID). 공식 캐릭터 번들 얼굴(Serious Scar Face, Rogueish Good Looks 등)이 질이 좋음.
- 사용자 선택: 브론 = 회색 머리·수염(74170858161510) + Serious Scar Face / 카엘 = 초록 머리(102018494553093) + Rogueish Good Looks / 쉐이 = 보라 옆머리(125109301396531) + Classic Female 얼굴 + **눈가리개**(14194577842) — 「평범한 얼굴에 안대로 눈 가려버리자」.
- 앞머리가 얼굴 그림을 가리는 머리는 `hairOffset`(용접 C0 (0,-0.2,-0.25))으로 살짝 위·뒤로.
- 사용자 미감 메모: 이상한 애니 데칼·개그 얼굴·과한 화장 싫어함. 여자는 패션 프렌지식 깔끔한 애니 눈(아델린·일레나), 남자는 공식 캐릭터 얼굴이 무난.
- 길드 앞 장면: 전사 = 무기 거치대·갑옷 걸이·통 / 마법사 = 촛대·지구본·물약 장 / 궁수 = 건초 과녁·무기 거치대·통 / 도적 = 상자·궤짝·탁자. 독서대(lectern) 소품은 어둡게 보면 괴물처럼 보여 쓰지 않음.
- (03시 55분) 사용자 「도적이니까 검게, 보라 둘(쉐이·일레나) 겹침 / 일레나 앞 검정 덩어리(독서대) 치워」 → 쉐이 = 검정 가죽옷(은색 징)·검은 높은 묶음머리(87085089945968)·검은 눈가리개(14194512385). 독서대 제거 확인.
- (04시) 브론 옆 갑옷 걸이(armorstand) 뺌. NPC를 건물 안으로 넣어 봤다가 사용자 「전처럼 앞에 나오게, 되돌려」 → 길가 장면 그대로 유지(건물 안 배치 안 함).

## 마을 생동감·소리 (12-05)
- 소리: 로블록스 무료 라이선스 오디오만 사용(ProSoundEffects·DistroKid·APM). BGM 0.22, 웅성임 0.07로 작게 깔고 분수·화로는 3D로 가까이 가야 들림.
- 효과: 분수는 반짝이 물보라(입자 텍스처 sparkles_main) + 은은한 하늘색 빛, 굴뚝은 어두운 연기(smoke_main). 과하지 않게 — 카툰풍 마을에 맞춰 작고 부드럽게.
- NPC 동작: 기본 R15 애니메이션만 사용(외부 애니 없음). 서로 박자가 겹치지 않게 속도·시작점을 랜덤으로.

## UI 효과 (12-05, 모든 창 공통 — `UIKit.shine / hover / breathe / blur`)
- 광택은 **은은하게**(사용자 지적). 큰 판 가끔 투명도 0.94, 창 열 때 0.92, 버튼 마우스 올림 0.88
- 뒤 화면 흐림(BlurEffect 14)은 창·결산창에만. 종족 창(뒤에 3D 방)·대화창(NPC가 보여야 함)은 흐리지 않음
- 글자는 언제나 선명하게(CanvasGroup 안 씀)
- 도감 그림: 실제 몬스터 모형을 서버가 `ReplicatedStorage.CodexModels`에 만들어 뷰포트로. 못 잡은 몬스터는 검은 실루엣
- (12-05 저녁) 더 포지식으로 효과를 줄여 봤으나 사용자 「아까가 나은 듯」 → **원래 효과로 되돌리고 광택 속도만 느리게**:
  판 가끔 광택 2.6초, 창 열 때 2초, 제목 띠 2.6초(10초마다), 마우스 올림 1초, 알림 1.5초, 스킬 준비 0.9초, 도감 고른 칸 2초(6초마다) · 움직임 Sine
- (12-05 밤) 「광택이 너무 진함 → 더 연하고 은은하게, 마우스 올리면 살짝 커지기, 정수·몬스터 등급 색 다시」:
  광택 투명도 판 0.97 · 창 열 때 0.96 · 제목 띠 0.95 · 마우스 올림 0.95 · 알림 0.9 · 스킬 준비 0.9 · 도감 고른 칸 0.94 (높을수록 연함)
  마우스 올림 = 1.02배로 살짝 커짐(0.14초), 누르면 0.97배 · 등급 색(`UIKit.GRADE`/`gradeColor`)은 5등급 이상만 색, 6~9등급은 흰 글씨 — 도감·정수 창·결산창·가방 마석 칸·대장간 마석 줄

## 아이콘 (12-18 밤 — 사용자 확정)
- 스킬 48개 = 게임 속 실제 이펙트를 검은 방에서 찍어 **틀 A(검정 반투명 + 금테 두 줄)** · 무기·방패 42개 = 게임 3D 모델을 칸에 꽉 차게 + 덧칠(G1) · 무채색 바탕 · 강화 수치는 오른쪽 아래 글자(흰→금→주황→빨강, +10부터 빛)
- 그림 id 는 `src/shared/Config/IconAssets.luau` 한 곳 · 만든 법·스킬별 장면·남은 것은 `docs/ICON_PLAN.md`
