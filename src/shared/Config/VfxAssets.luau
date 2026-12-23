-- 이펙트 에셋 표 (12-11, 6.5-B 이펙트 2차) — 그림은 tools/vfx_textures.py, 3D 조각은 tools/vfx_meshes.py 로 다시 만들 수 있다
--   그림은 색 없이 밝기 띠만 구운 것(속 1.0 / 가운데 0.62 / 끝 0.3) → 로블록스에서 Color·Brightness 로 물들임
--   grid: 플립북 칸 수(4 = 4×4 16칸) · px: 시트 한 변 픽셀 · mode: 기본 재생(OneShot 한 번 · Loop 반복 · Random 아무 칸 · Static 칸 하나 고정)
--   3D 조각은 ReplicatedStorage.VFX.Meshes(에셋 134714205858827, 원본 문서/DungeonAssets/vfx/ds_vfx_v1.fbx)
local VfxAssets = {}

VfxAssets.tex = {
	-- 12-18 디테일 층(src/client/VfxDetail.luau)용 Sine VFX 잔 재료 — 작고 또렷한 것만(큰 덩어리 X). 고른 까닭·번호 = docs/research/2026-12-18_sine_vfx_library.md
	svd_needle = { id = "rbxassetid://18446116513", px = 1024 }, -- 가는 빛 바늘(양끝이 뾰족한 결) — 속도 방향으로 늘여 쏨
	svd_shard = { id = "rbxassetid://8030734851", px = 512 }, -- 조금 굵은 바늘
	svd_dot = { id = "rbxassetid://16171528032", px = 256 }, -- 작은 빛 점(불씨)
	svd_glow = { id = "rbxassetid://9841301023", px = 1024 }, -- 심지가 또렷한 빛 점
	svd_glint_a = { id = "rbxassetid://14590086212", px = 512 }, -- 가늘고 긴 네 갈래 반짝
	svd_glint_b = { id = "rbxassetid://13903581452", px = 512 }, -- 또렷한 네 갈래 반짝
	svd_glint_c = { id = "rbxassetid://17062451932", px = 1024 }, -- 번지는 네 갈래 반짝
	svd_star = { id = "rbxassetid://14198353638", px = 512 }, -- 굵은 네 갈래 번쩍(타격 첫 순간)
	svd_rays = { id = "rbxassetid://109437850690789", px = 1024 }, -- 빛살 다발(타격 첫 순간, 아주 짧게)
	svd_lines = { id = "rbxassetid://125928099878428", px = 1024 }, -- 방사 선(짧은 대시가 둥글게)
	svd_dust = { id = "rbxassetid://78390022776249", px = 1024 }, -- 금가루 덩이(점 수십 개 한 장)
	svd_flock = { id = "rbxassetid://18450596124", px = 1024 }, -- 성긴 가루
	svd_specs = { id = "rbxassetid://127583435334430", px = 1024 }, -- 흐릿한 가루 뭉치
	svd_motes = { id = "rbxassetid://129722699287220", px = 1024, grid = 4, mode = "OneShot" }, -- 흩어지는 빛 티끌(4×4)
	svd_motes_b = { id = "rbxassetid://70506533024687", px = 1024, grid = 4, mode = "OneShot" }, -- 빽빽한 빛 티끌(4×4)
	svd_ring = { id = "rbxassetid://101067136818478", px = 1024, grid = 8, mode = "OneShot" }, -- 가늘고 또렷한 고리(8×8)
	svd_ring_soft = { id = "rbxassetid://12402862092", px = 512 }, -- 가는 고리(한 장)
	svd_spikes = { id = "rbxassetid://13580361995", px = 512 }, -- 가시 테(충격)

	-- 12-18 Sine VFX 라이브러리(사용자가 도구 상자에서 산 것)에서 고른 그림 — 전사 3판(WarFx)은 폐기, 덧붙이는 재료로 남겨 둠(docs/research/2026-12-18_sine_vfx_library.md)
	sv_lick = { id = "rbxassetid://109612779616996", px = 1024, grid = 4, mode = "OneShot" }, -- Wide Flame Shard: 옆으로 넓게 핥고 올라가는 불 혀
	sv_flame = { id = "rbxassetid://15398107645", px = 1024, grid = 4, mode = "OneShot" }, -- Fire 7645: 위로 솟는 불길
	sv_glow = { id = "rbxassetid://11964380207", px = 1024, grid = 8, mode = "OneShot" }, -- Realistic Glowing Flame: 둥글게 피었다 지는 불덩이(8×8)
	sv_curl = { id = "rbxassetid://74091341996632", px = 1024, grid = 4, mode = "OneShot" }, -- 말려 오르는 불꽃 조각
	sv_wisp = { id = "rbxassetid://16860466525", px = 1024, grid = 4, mode = "OneShot" }, -- dissolvefireflip: 흩어지며 사라지는 불
	sv_pop = { id = "rbxassetid://109920824813240", px = 1024, grid = 4, mode = "OneShot" }, -- Flame Circle Pop: 불꽃 고리가 터져 퍼짐
	sv_blast = { id = "rbxassetid://133464299940050", px = 1024, grid = 4, mode = "OneShot" }, -- firecool_explo: 불 폭발
	sv_disperse = { id = "rbxassetid://133976235134932", px = 1024, grid = 4, mode = "OneShot" }, -- Unique Glowing Fire Disperse: 불이 흩어짐
	sv_fcres = { id = "rbxassetid://11669833150", px = 1024, grid = 4, mode = "OneShot" }, -- 불 초승달(불꽃으로 된 호)
	sv_hit = { id = "rbxassetid://10198434999", px = 1024, grid = 4, mode = "OneShot" }, -- HIT EFFECTS 1: 불꽃 뿔처럼 터지는 타격
	sv_star = { id = "rbxassetid://131857380213805", px = 1024, grid = 2, mode = "OneShot" }, -- 가시 별 번쩍(2×2)
	sv_ring = { id = "rbxassetid://14624767785", px = 1024, grid = 4, mode = "OneShot" }, -- 퍼지는 고리(가장자리 거친 테)
	sv_cross = { id = "rbxassetid://114164523570705", px = 1024, grid = 4, mode = "OneShot" }, -- 십자 별 타격
	sv_slash = { id = "rbxassetid://104431763964797", px = 1024, grid = 4, mode = "OneShot" }, -- Shaded Chromatic Slash: 굵게 그어지는 칼 호
	sv_cres = { id = "rbxassetid://87229613961377", px = 1024, grid = 4, mode = "OneShot" }, -- 두꺼운 초승달 호
	sv_sweep = { id = "rbxassetid://133741088322222", px = 1024, grid = 8, mode = "OneShot" }, -- 길게 쓸고 지나가는 호(8×8)
	sv_thin = { id = "rbxassetid://85897645665022", px = 1024, grid = 4, mode = "OneShot" }, -- 가는 칼 호

	boom = { id = "rbxassetid://103104303387464", px = 1024, grid = 4, mode = "OneShot" }, -- 폭발(둥근 뭉게 덩이, 속 → 본색 → 어두운 끝 3단)
	boom_b = { id = "rbxassetid://120708532733908", px = 1024, grid = 4, mode = "OneShot" }, -- 폭발(가장자리가 거친 에너지 폭발)
	burst_star = { id = "rbxassetid://95152594729080", px = 1024, grid = 4, mode = "OneShot" }, -- 가시 별 번쩍(타격·폭발 첫 순간)
	smoke_a = { id = "rbxassetid://76838275753716", px = 1024, grid = 4, mode = "OneShot" }, -- 연기 덩이(위 왼쪽이 밝은 2단)
	smoke_b = { id = "rbxassetid://82403221685864", px = 1024, grid = 4, mode = "OneShot" }, -- 먼지(옆으로 넓은 덩이)
	shock = { id = "rbxassetid://134621977547226", px = 1024, grid = 4, mode = "OneShot" }, -- 충격 고리(바깥 또렷·안쪽 옅게, 끝에 끊어짐)
	slash_arc = { id = "rbxassetid://109868333036702", px = 1024, grid = 4, mode = "OneShot" }, -- 베기 호(쓸고 지나간 뒤 꼬리부터 결 따라 흩어짐)
	claw = { id = "rbxassetid://139079435840787", px = 1024, grid = 4, mode = "OneShot" }, -- 할퀴기(세 줄)
	flame = { id = "rbxassetid://107839956199472", px = 1024, grid = 4, mode = "Loop" }, -- 불꽃(이어지는 16칸)
	bolt = { id = "rbxassetid://138504616082120", px = 1024, grid = 4, mode = "Random" }, -- 번개 줄기 16가지
	ice_burst = { id = "rbxassetid://129420326965717", px = 1024, grid = 4, mode = "OneShot" }, -- 얼음 결정 터짐
	splat = { id = "rbxassetid://124753629226049", px = 1024, grid = 4, mode = "OneShot" }, -- 액체 튐(독·물·피)
	circle_rune = { id = "rbxassetid://138687294866668", px = 1024 }, -- 마법진(룬 띠 + 육각 별)
	circle_warn = { id = "rbxassetid://86876493438940", px = 1024 }, -- 경고 원(바닥 범위 예고)
	runes = { id = "rbxassetid://130912310757679", px = 512, grid = 4, mode = "Static" }, -- 룬 글자 16가지
	crack = { id = "rbxassetid://99194094880239", px = 512 }, -- 금 간 바닥
	frost = { id = "rbxassetid://100472410798643", px = 512 }, -- 서리 결정(얼음 장판)
	blot = { id = "rbxassetid://72787244817293", px = 512 }, -- 얼룩(그을음·독 웅덩이)
	ring = { id = "rbxassetid://104731962338350", px = 512 }, -- 가는 고리
	glow = { id = "rbxassetid://93430779332959", px = 256 }, -- 부드러운 빛 점
	spark = { id = "rbxassetid://74424065576195", px = 512 }, -- 불티(위가 머리)
	twinkle = { id = "rbxassetid://139309037001328", px = 128 }, -- 네 갈래 반짝임
	-- 12-12 IlluGen 출력으로 만든 것(tools/vfx_illugen.py, 원본 문서/DungeonAssets/vfx_illugen) — 릴스 수준 시험(대지 가르기)
	ig_crack_grow = { id = "rbxassetid://70794072167827", px = 1024, grid = 4, mode = "OneShot", hd = { "rbxassetid://73794590281743", "rbxassetid://101817370453309", "rbxassetid://80113967624284", "rbxassetid://81151050491091" } }, -- 가운데서 뻗어 나가는 균열(흰 심지 + 빛 번짐)
	ig_crack_scar = { id = "rbxassetid://96510858811488", px = 1024 }, -- 다 자란 균열 흉터(어두운 색으로)
	ig_dust = { id = "rbxassetid://104429066917497", px = 1024, grid = 4, mode = "OneShot" }, -- 만화풍 흙먼지 덩어리(윗면 밝은 2단)
	ig_streak = { id = "rbxassetid://140142124397710", px = 1024 }, -- 바닥에서 솟는 세로 빛줄기 묶음(아래 진함)
	ig_ring = { id = "rbxassetid://71114818082410", px = 1024 }, -- 부드러운 충격파 고리(밝은 바깥 테 + 옅은 안쪽)
	-- 12-18 오후(사용자 「평타 칠 때 화질이 뭉개져 보인다」·「스킬 이펙트는 뭉개지거나 흐려지는 거 없게」): 4×4 한 장(칸당 256px) 그림에 hd = 칸당 512px 2×2 네 장(tools/vfx_hd.py)
	--   판(Kit.plane)은 늘 hd 로, 입자(Kit.emit)는 한 자리에 하나만 뿜는 것(n=1·움직임 없음)만 hd 로 네 번 이어 뿜고, 흩어지는 입자는 예전 4×4 그대로
	ig_slash_body = { id = "rbxassetid://121089082177319", px = 1024, grid = 4, mode = "OneShot",
		hd = { "rbxassetid://113355180175431", "rbxassetid://129286863148372", "rbxassetid://139296396909539", "rbxassetid://78704146154134" } }, -- 평타 베기 잔상 몸통(결 있는 호, 바깥 테 밝음, 꼬리부터 흩어짐) — 위로 볼록·왼→오른 쓸림
	ig_slash_core = { id = "rbxassetid://94021535959690", px = 1024, grid = 4, mode = "OneShot",
		hd = { "rbxassetid://137484226122119", "rbxassetid://127335062121401", "rbxassetid://129697475022263", "rbxassetid://134496032405296" } }, -- 같은 호의 흰 심지(바깥 가는 선 + 머리 빛)
	-- 12-12 밤 도적 「칼금」(tools/vfx_cut.py): 넓은 초승달(전사) 대신 가늘고 날카로운 선이 왼→오른 그어졌다 가늘어지며 사라짐. 카메라를 보는 판 + 회전(Vfx.cut)
	-- 12-13 밤 ForgeGUI 로 뽑은 흰색 결 그림(엔진에서 물들임). _fb 플립북 = 꼬리→머리로 그어졌다 가늘어지며 사라짐(4x4, 256칸)
	fg_cut_1 = { id = "rbxassetid://79413118757481", px = 1024, grid = 4, mode = "OneShot" },
	fg_cut_2 = { id = "rbxassetid://96501503749914", px = 1024, grid = 4, mode = "OneShot" },
	fg_cut_3 = { id = "rbxassetid://109299070619138", px = 1024, grid = 4, mode = "OneShot" },
	fg_thrust_1 = { id = "rbxassetid://73643252294454", px = 1024, grid = 4, mode = "OneShot" },
	fg_thrust_2 = { id = "rbxassetid://83011586086542", px = 1024, grid = 4, mode = "OneShot" },
	fg_thrust_3 = { id = "rbxassetid://111423488793842", px = 1024, grid = 4, mode = "OneShot" },
	fg_arc_1 = { id = "rbxassetid://73379200880506", px = 1024, grid = 4, mode = "OneShot" },
	fg_arc_2 = { id = "rbxassetid://72934239947284", px = 1024, grid = 4, mode = "OneShot" },
	fg_arc_3 = { id = "rbxassetid://82159849410315", px = 1024, grid = 4, mode = "OneShot" },
	fg_hit_1 = { id = "rbxassetid://125064739654693", px = 512 },
	fg_hit_2 = { id = "rbxassetid://92560368523974", px = 512 },
	fg_hit_3 = { id = "rbxassetid://86785425456587", px = 512 },
	fg_smoke_1 = { id = "rbxassetid://133652883527403", px = 512 },
	fg_smoke_2 = { id = "rbxassetid://75702402659391", px = 512 },
	fg_smoke_3 = { id = "rbxassetid://91436490828680", px = 512 },
	ig_cut = { id = "rbxassetid://112268469275362", px = 1024, grid = 4, mode = "OneShot", hd = { "rbxassetid://70387950118036", "rbxassetid://133716623156201", "rbxassetid://72653226497727", "rbxassetid://113481009432859" } }, -- 가는 흰 심지(끝 뾰족·머리 밝음) → P.hot
	ig_cut_glow = { id = "rbxassetid://106048090173181", px = 1024, grid = 4, mode = "OneShot", hd = { "rbxassetid://129602472979900", "rbxassetid://120837979411180", "rbxassetid://94029769078439", "rbxassetid://130931111992525" } }, -- 같은 선의 넓은 번짐 → P.main
	-- 12-12 밤 v5 「애니풍 타격 별」(tools/vfx_hitstar.py): 4겹(먹선 → 본색 → 밝은 결 → 흰 심지)으로 그린 뾰족한 별, 색을 구워 넣음 → 흰색으로 칠한다(Layers.hitStar)
	ig_hit_arcane = { id = "rbxassetid://121145015275663", px = 1024, grid = 4, mode = "OneShot" },
	ig_hit_blood = { id = "rbxassetid://74627095438317", px = 1024, grid = 4, mode = "OneShot" },
	ig_hit_ember = { id = "rbxassetid://126243640342793", px = 1024, grid = 4, mode = "OneShot" },
	ig_hit_frost = { id = "rbxassetid://128971300360723", px = 1024, grid = 4, mode = "OneShot" },
	ig_hit_holy = { id = "rbxassetid://106477128128744", px = 1024, grid = 4, mode = "OneShot" },
	ig_hit_shadow = { id = "rbxassetid://77344068768094", px = 1024, grid = 4, mode = "OneShot" },
	ig_hit_steel = { id = "rbxassetid://112339223659590", px = 1024, grid = 4, mode = "OneShot" },
	ig_hit_storm = { id = "rbxassetid://72102209415544", px = 1024, grid = 4, mode = "OneShot" },
	ig_hit_venom = { id = "rbxassetid://99527575810474", px = 1024, grid = 4, mode = "OneShot" },
	ig_hit_wind = { id = "rbxassetid://137921588762196", px = 1024, grid = 4, mode = "OneShot" },
	-- 12-12 밤 v6 「같은 별만 반복」 → 모양 셋: ig_hit(큰 별) · ig_hitx(십자 번쩍, 가벼운 타격) · ig_hitb(둥근 터짐 + 깨진 고리, 무거운 타격·절정)
	ig_hitb_arcane = { id = "rbxassetid://84807835947021", px = 1024, grid = 4, mode = "OneShot" },
	ig_hitb_blood = { id = "rbxassetid://121395848639365", px = 1024, grid = 4, mode = "OneShot" },
	ig_hitb_ember = { id = "rbxassetid://87233810513082", px = 1024, grid = 4, mode = "OneShot" },
	ig_hitb_frost = { id = "rbxassetid://94883795285099", px = 1024, grid = 4, mode = "OneShot" },
	ig_hitb_holy = { id = "rbxassetid://109232937791127", px = 1024, grid = 4, mode = "OneShot" },
	ig_hitb_shadow = { id = "rbxassetid://70743666058410", px = 1024, grid = 4, mode = "OneShot" },
	ig_hitb_steel = { id = "rbxassetid://77801041596639", px = 1024, grid = 4, mode = "OneShot" },
	ig_hitb_storm = { id = "rbxassetid://77205303004110", px = 1024, grid = 4, mode = "OneShot" },
	ig_hitb_venom = { id = "rbxassetid://71156887678434", px = 1024, grid = 4, mode = "OneShot" },
	ig_hitb_wind = { id = "rbxassetid://71592872818186", px = 1024, grid = 4, mode = "OneShot" },
	ig_hitx_arcane = { id = "rbxassetid://83152809018507", px = 1024, grid = 4, mode = "OneShot" },
	ig_hitx_blood = { id = "rbxassetid://138083572870041", px = 1024, grid = 4, mode = "OneShot" },
	ig_hitx_ember = { id = "rbxassetid://110617179599539", px = 1024, grid = 4, mode = "OneShot" },
	ig_hitx_frost = { id = "rbxassetid://97855438456938", px = 1024, grid = 4, mode = "OneShot" },
	ig_hitx_holy = { id = "rbxassetid://114068464292817", px = 1024, grid = 4, mode = "OneShot" },
	ig_hitx_shadow = { id = "rbxassetid://113078837409274", px = 1024, grid = 4, mode = "OneShot" },
	ig_hitx_steel = { id = "rbxassetid://105358187891584", px = 1024, grid = 4, mode = "OneShot" },
	ig_hitx_storm = { id = "rbxassetid://98007064999777", px = 1024, grid = 4, mode = "OneShot" },
	ig_hitx_venom = { id = "rbxassetid://105568979070803", px = 1024, grid = 4, mode = "OneShot" },
	ig_hitx_wind = { id = "rbxassetid://106389735207091", px = 1024, grid = 4, mode = "OneShot" },
	-- 12-13 새벽 B안(사용자 「만화풍이 들어가는 순간 이펙트가 튄다」): 타격 별도 휘두르기처럼 흑백 「심지 + 번짐」 두 장, 색은 엔진에서(§11.3)
	--   s 큰 별 · x 십자 번쩍 · b 둥근 터짐 + 빛 고리 (tools/vfx_hitglow.py). 먹선 들어간 ig_hit*_<색> 은 더 쓰지 않음
	ig_burstlines_soft = { id = "rbxassetid://91521097011206", px = 1024, grid = 4, mode = "OneShot", hd = { "rbxassetid://94429210892107", "rbxassetid://112918914720671", "rbxassetid://102630726031105", "rbxassetid://129553429681871" } },
	ig_glowb_core = { id = "rbxassetid://130151699740476", px = 1024, grid = 4, mode = "OneShot", hd = { "rbxassetid://129632825640822", "rbxassetid://77325204953672", "rbxassetid://109257824387567", "rbxassetid://86402232199094" } },
	ig_glowb_glow = { id = "rbxassetid://112381872663238", px = 1024, grid = 4, mode = "OneShot", hd = { "rbxassetid://116905227704333", "rbxassetid://91875028411631", "rbxassetid://123030846736447", "rbxassetid://90468567967334" } },
	ig_glows_core = { id = "rbxassetid://133232822737793", px = 1024, grid = 4, mode = "OneShot", hd = { "rbxassetid://134338301811356", "rbxassetid://112437606461415", "rbxassetid://83738073565022", "rbxassetid://132549536495692" } },
	ig_glows_glow = { id = "rbxassetid://115164666163016", px = 1024, grid = 4, mode = "OneShot", hd = { "rbxassetid://84496970733250", "rbxassetid://122127419366002", "rbxassetid://120121730206428", "rbxassetid://117787046351850" } },
	ig_glowx_core = { id = "rbxassetid://123233913046049", px = 1024, grid = 4, mode = "OneShot", hd = { "rbxassetid://126125415201400", "rbxassetid://100265512792670", "rbxassetid://115845862428026", "rbxassetid://129547991975939" } },
	ig_glowx_glow = { id = "rbxassetid://71332011280627", px = 1024, grid = 4, mode = "OneShot", hd = { "rbxassetid://114498868429553", "rbxassetid://88409263633428", "rbxassetid://91617884315882", "rbxassetid://89144826149646" } },
	-- 12-13 새벽 「여러 겹」 재료: roclicks 무료 VFX 텍스처 팩(스프라이트)에서 B안 결(부드러운 흰빛)만 65장 골라 흰색+투명으로 바꿔 올림(tools/rc_ids*.json)
	--   rc_burst_* 타격 터짐 16 · rc_flare_* 섬광 14 · rc_glint_* 네 갈래 반짝 7 · rc_ring_* 부드러운 고리 16 · rc_arc_* 부드러운 베기 호 12 — 매 타격 무작위로 골라 반복이 안 보이게(VfxLayers.RC)
	rc_arc_00 = { id = "rbxassetid://92823728404574" },
	rc_arc_01 = { id = "rbxassetid://95411962279196" },
	rc_arc_02 = { id = "rbxassetid://71504197880500" },
	rc_arc_03 = { id = "rbxassetid://87151752056834" },
	rc_arc_04 = { id = "rbxassetid://130365562325666" },
	rc_arc_05 = { id = "rbxassetid://74571690143529" },
	rc_arc_06 = { id = "rbxassetid://77256233790372" },
	rc_arc_07 = { id = "rbxassetid://119919327195676" },
	rc_arc_08 = { id = "rbxassetid://125937319776526" },
	rc_arc_09 = { id = "rbxassetid://133073045971414" },
	rc_arc_10 = { id = "rbxassetid://73238343572696" },
	rc_arc_11 = { id = "rbxassetid://70654422137026" },
	rc_burst_00 = { id = "rbxassetid://140402956335473" },
	rc_burst_01 = { id = "rbxassetid://95411506097457" },
	rc_burst_02 = { id = "rbxassetid://115148331691864" },
	rc_burst_03 = { id = "rbxassetid://75277978929269" },
	rc_burst_04 = { id = "rbxassetid://107819595243746" },
	rc_burst_05 = { id = "rbxassetid://84480914116005" },
	rc_burst_06 = { id = "rbxassetid://139829828828893" },
	rc_burst_07 = { id = "rbxassetid://77964457025109" },
	rc_burst_08 = { id = "rbxassetid://136310186342766" },
	rc_burst_09 = { id = "rbxassetid://78918267079887" },
	rc_burst_10 = { id = "rbxassetid://116318672843361" },
	rc_burst_11 = { id = "rbxassetid://75280688733971" },
	rc_burst_12 = { id = "rbxassetid://93911660592322" },
	rc_burst_13 = { id = "rbxassetid://124279770985925" },
	rc_burst_14 = { id = "rbxassetid://89123413634456" },
	rc_burst_15 = { id = "rbxassetid://97135074279313" },
	rc_flare_00 = { id = "rbxassetid://129399619467631" },
	rc_flare_01 = { id = "rbxassetid://113204059684068" },
	rc_flare_02 = { id = "rbxassetid://126166437174579" },
	rc_flare_03 = { id = "rbxassetid://71459342231078" },
	rc_flare_04 = { id = "rbxassetid://139486023652263" },
	rc_flare_05 = { id = "rbxassetid://87228099020091" },
	rc_flare_06 = { id = "rbxassetid://115627392552637" },
	rc_flare_07 = { id = "rbxassetid://122160486526292" },
	rc_flare_08 = { id = "rbxassetid://79388059049646" },
	rc_flare_09 = { id = "rbxassetid://136047514423151" },
	rc_flare_10 = { id = "rbxassetid://104474849629201" },
	rc_flare_11 = { id = "rbxassetid://111477747544082" },
	rc_flare_12 = { id = "rbxassetid://96325881765096" },
	rc_flare_13 = { id = "rbxassetid://137370868591455" },
	rc_glint_00 = { id = "rbxassetid://121283345449306" },
	rc_glint_01 = { id = "rbxassetid://80368458391842" },
	rc_glint_02 = { id = "rbxassetid://97108687581801" },
	rc_glint_03 = { id = "rbxassetid://126472702204915" },
	rc_glint_04 = { id = "rbxassetid://87477624160052" },
	rc_glint_05 = { id = "rbxassetid://117615770290231" },
	rc_glint_06 = { id = "rbxassetid://135118551353756" },
	rc_ring_00 = { id = "rbxassetid://132357897063874" },
	rc_ring_01 = { id = "rbxassetid://104641151438635" },
	rc_ring_02 = { id = "rbxassetid://118013654268194" },
	rc_ring_03 = { id = "rbxassetid://100268691342536" },
	rc_ring_04 = { id = "rbxassetid://70526830730010" },
	rc_ring_05 = { id = "rbxassetid://76227758523195" },
	rc_ring_06 = { id = "rbxassetid://129487222989748" },
	rc_ring_07 = { id = "rbxassetid://80465286106790" },
	rc_ring_08 = { id = "rbxassetid://138836791885795" },
	rc_ring_09 = { id = "rbxassetid://89142423575788" },
	rc_ring_10 = { id = "rbxassetid://115010186852599" },
	rc_ring_11 = { id = "rbxassetid://87105686115639" },
	rc_ring_12 = { id = "rbxassetid://127734451160303" },
	rc_ring_13 = { id = "rbxassetid://113238701778356" },
	rc_ring_14 = { id = "rbxassetid://104762744022819" },
	rc_ring_15 = { id = "rbxassetid://133420463953966" },
	ig_burstlines = { id = "rbxassetid://90083127709454", px = 1024, grid = 4, mode = "OneShot" }, -- 흰 집중선(가운데서 바깥으로 뻗는 선) — 타격 순간 테두리
	windline = { id = "rbxassetid://122096819386115", px = 1024 }, -- 바람선(호 세 가닥)
	rays = { id = "rbxassetid://76312785952446", px = 512 }, -- 사방으로 뻗는 빛살
	swirl = { id = "rbxassetid://76632584478707", px = 512 }, -- 소용돌이 팔
	-- 광선(Beam)에 입히는 그림은 「세로」가 길이 방향이어야 한다(12-11 확인: 가로로 구우면 띠가 토막 나 보임)
	beam_energy = { id = "rbxassetid://133466222103781", px = 512 }, -- 광선 무늬(물결 가닥, 세로로 이어짐)
	beam_soft = { id = "rbxassetid://73638736872647", px = 512 }, -- 굵은 빛기둥·레이저(3톤 띠, 세로로 이어짐)
	beam_cap = { id = "rbxassetid://77383211357441", px = 1024 }, -- 광선 몸통 한 장(늘여 씀): 양 끝이 뾰족하게 모이는 3톤 띠(그림 아래 = 시작)
	beam_glow = { id = "rbxassetid://113317851730314", px = 512 }, -- 광선 바깥 빛 번짐(늘여 씀, 양 끝도 사라짐)
	trail = { id = "rbxassetid://82158562673319", px = 512 }, -- 무기 잔상 띠(Trail): 그림 왼쪽 = 칼끝(첫 번째 붙임점), 세로 = 길이
	sector_60 = { id = "rbxassetid://129340694624201", px = 512 }, -- 부채꼴 예고 60도(꼭짓점이 그림 가운데, 위쪽으로 벌어짐)
	sector_90 = { id = "rbxassetid://129744535570055", px = 512 }, -- 부채꼴 예고 90도
	sector_120 = { id = "rbxassetid://95593383775491", px = 512 }, -- 부채꼴 예고 120도
	chips = { id = "rbxassetid://135659097633151", px = 512, grid = 4, mode = "Static" }, -- 부스러기 16가지
	bubble = { id = "rbxassetid://106171607029801", px = 128 }, -- 방울
	plus = { id = "rbxassetid://115213300521611", px = 128 }, -- 회복 십자
	flare = { id = "rbxassetid://104809991927239", px = 256 }, -- 가로 섬광
	hex = { id = "rbxassetid://117176471657449", px = 512 }, -- 육각 보호막 무늬
	chevron = { id = "rbxassetid://96885205196560", px = 128 }, -- 위로 꺾쇠(강화·약화 표시)
	star5 = { id = "rbxassetid://105919233816115", px = 128 }, -- 별(기절)
	-- 12-18 밤: 산 팩(LX Faultline) 땅에서 솟는 불꽃 부채·불 다발을 우리가 칸당 1024px 로 새로 그림(tools/vfx_flamefan_hd.py) — 한 장 = 한 프레임
	--   밑동 = 그림 가운데. 운석·화염구처럼 크게(20칸 넘게) 펴지는 곳만 씀(LX.slam/jet 의 o.hd) — 전사 등 확정된 곳은 원본 그대로
	flamefan_hd = { id = "rbxassetid://105146840697054", px = 1024, hd = { "rbxassetid://105146840697054", "rbxassetid://131537883390350", "rbxassetid://96235430378603", "rbxassetid://97899612446529", "rbxassetid://100887185043141", "rbxassetid://105563801345642", "rbxassetid://136353599057649", "rbxassetid://92061136304509" }, hdGrid = 1, hdCell = 1024 },
	flamejet_hd = { id = "rbxassetid://114318137051787", px = 1024, hd = { "rbxassetid://114318137051787", "rbxassetid://135271782276799", "rbxassetid://111874670949550", "rbxassetid://106887160892130", "rbxassetid://92201559807274", "rbxassetid://74473003753983", "rbxassetid://140373540137080", "rbxassetid://93921501354923" }, hdGrid = 1, hdCell = 1024 },
}

-- 모양이 여러 벌인 3D 조각(몇 프레임마다 바꿔 끼워 번쩍이게)
VfxAssets.sets = {
	spike = { "spike_burst_a", "spike_burst_b", "spike_burst_c" }, -- 가시 폭발
	flame = { "flame_a", "flame_b", "flame_c" }, -- 불꽃 혀
	crown = { "flame_crown_a", "flame_crown_b" }, -- 불꽃 왕관
	shard = { "shard_a", "shard_b", "shard_c" }, -- 수정·얼음 가시(c 는 무더기)
	rock = { "rock_a", "rock_b", "rock_c" }, -- 돌 조각
	rockSpike = { "rock_spike_a", "rock_spike_b" }, -- 돌 가시
	quakeRock = { "quake_rock_a", "quake_rock_b", "quake_rock_c" }, -- 12-12 틈이 벌어진 바위 가시 껍질(속에 quake_core 를 넣어 틈으로 빛이 샘) · 에셋 125689269320392
	shell = { "shell_torn_a", "shell_torn_b" }, -- 찢어진 구 껍질
	ring = { "ring_wave_a", "ring_wave_b" }, -- 충격 고리(b 는 끊어진 고리)
	crescent = { "crescent_a", "crescent_b" }, -- 검기 초승달
	tornado = { "tornado_a", "tornado_b" }, -- 회오리 띠
	bolt = { "bolt_a", "bolt_b", "bolt_c" }, -- 번개 줄기(높이 4)
}

-- 조각의 「기준점」(블렌더 원점: 서 있는 조각은 밑동 가운데, 번개는 땅에 닿는 끝, 초승달·원뿔은 호의 중심)이
-- 상자 중심에서 얼마나 떨어져 있는지(원래 크기 기준, 로블록스 축). Kit.mesh 에 origin = true 를 주면 이 점이 cf 에 온다.
VfxAssets.pivot = {
	bolt_a = Vector3.new(0.035, -2.015, -0.325),
	bolt_b = Vector3.new(0.340, -2.020, 0.370),
	bolt_c = Vector3.new(-0.030, -2.025, -0.305),
	cone_shell = Vector3.new(-0.000, -0.005, 0.070),
	crescent_a = Vector3.new(-0.000, -0.000, -0.605),
	crescent_b = Vector3.new(-0.000, -0.005, -0.605),
	flame_a = Vector3.new(0.080, -1.085, -0.040),
	flame_b = Vector3.new(-0.030, -1.085, -0.120),
	flame_c = Vector3.new(0.055, -1.080, -0.070),
	flame_crown_a = Vector3.new(-0.060, -1.100, 0.035),
	flame_crown_b = Vector3.new(0.185, -1.095, -0.005),
	ring_wave_a = Vector3.new(-0.000, -0.135, 0.000),
	ring_wave_b = Vector3.new(-0.005, -0.130, 0.005),
	rock_a = Vector3.new(-0.015, -0.020, -0.005),
	rock_b = Vector3.new(0.040, -0.000, 0.050),
	rock_c = Vector3.new(-0.005, -0.030, 0.015),
	quake_rock_a = Vector3.new(0.042, -0.986, 0.034),
	quake_rock_b = Vector3.new(-0.062, -0.998, 0.036),
	quake_rock_c = Vector3.new(0.017, -0.994, -0.018),
	quake_core = Vector3.new(0, -0.96, 0),
	rock_spike_a = Vector3.new(-0.095, -1.000, -0.035),
	rock_spike_b = Vector3.new(-0.020, -1.000, -0.020),
	shard_a = Vector3.new(0.005, -1.050, 0.040),
	shard_b = Vector3.new(0.040, -1.050, 0.070),
	shard_c = Vector3.new(0.105, -1.015, -0.195),
	shell_torn_a = Vector3.new(-0.000, -0.000, 0.000),
	shell_torn_b = Vector3.new(-0.000, -0.000, 0.000),
	spike_burst_a = Vector3.new(-0.130, 0.295, -0.395),
	spike_burst_b = Vector3.new(-0.070, 0.390, 0.035),
	spike_burst_c = Vector3.new(-0.205, 0.035, 0.320),
	spindle = Vector3.new(-0.000, -2.000, 0.000),
	tornado_a = Vector3.new(-0.000, -0.995, 0.000),
	tornado_b = Vector3.new(-0.020, -0.995, 0.020),
}

-- 미리 받을 순서(12-12 밤): 자주 쓰는 §11 재료부터 — 접속 직후 첫 스킬에서 판이 안 보이던 문제(아직 못 받음)
VfxAssets.FIRST = { "ig_glows_core", "ig_glows_glow", "ig_glowx_core", "ig_glowx_glow", "ig_glowb_core", "ig_glowb_glow", "ig_burstlines_soft", "ig_slash_body", "ig_slash_core", "ig_cut", "ig_cut_glow", "ig_ring", "ig_crack_grow", "ig_crack_scar", "ig_dust", "ig_streak", "flare", "burst_star", "spark", "glow", "windline", "hex" }
function VfxAssets.ids(): { string }
	local list, seen = {}, {}
	for _, k in VfxAssets.FIRST do
		local t = VfxAssets.tex[k]
		if t then
			table.insert(list, t.id)
			for _, id in t.hd or {} do
				table.insert(list, id)
			end
			seen[k] = true
		end
	end
	for k, t in VfxAssets.tex do
		if not seen[k] then
			table.insert(list, t.id)
			for _, id in t.hd or {} do
				table.insert(list, id)
			end
		end
	end
	return list
end

-- 띠(Beam·Trail)로 쓰는 그림 — 입자와 따로 미리 그려 둬야 함(VfxKit.warmBands)
function VfxAssets.bandIds(): { string }
	local list = {}
	for k, t in VfxAssets.tex do
		if string.sub(k, 1, 5) == "beam_" or k == "trail" or k == "glow" then
			table.insert(list, t.id)
			for _, id in t.hd or {} do
				table.insert(list, id)
			end
		end
	end
	return list
end

return VfxAssets
