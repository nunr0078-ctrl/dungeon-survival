-- 스킬·장비 아이콘 그림 (12-18 밤, 사용자 확정)
--   스킬: 게임 속 실제 이펙트를 검은 방에서 찍어 틀 A(검정 + 금테)에 넣음 — tools/ui/skill_icons.py · 원본 assets/ui/skills/
--   장비: 게임 3D 무기 모델을 꽉 차게 + 덧칠(G1) · 무채색 바탕 — tools/ui/gear_icons.py · 원본 assets/ui/gear/
--   강화 수치는 그림에 굽지 않고 글자로 오른쪽 아래(GearUI.levelLabel) — 숫자 색은 강마다 흰→금→주황→빨강(+10부터 빛)
local IconAssets = {}

IconAssets.skill = {
	W_Charge = "rbxassetid://123344041215307",
	W_Taunt = "rbxassetid://81834032272581",
	W_Bash = "rbxassetid://132599670349322",
	W_Whirl = "rbxassetid://125629499028951",
	W_IronSkin = "rbxassetid://112447610677898",
	W_Chain = "rbxassetid://97707510414205",
	W_Block = "rbxassetid://125581045397929",
	W_Quake = "rbxassetid://119686453618836",
	W_Bloodlust = "rbxassetid://80831070900385",
	W_Rally = "rbxassetid://111958026205718",
	W_LastStand = "rbxassetid://91618336401615",
	W_Unyield = "rbxassetid://105362012148764",
	M_Fireball = "rbxassetid://95269948382201",
	M_FrostRing = "rbxassetid://112327230483628",
	M_Blink = "rbxassetid://117504886933049",
	M_FireWall = "rbxassetid://129956160101309",
	M_Affinity = "rbxassetid://101819267280281",
	M_Chain = "rbxassetid://105181648836974",
	M_Gravity = "rbxassetid://100446365884304",
	M_Shield = "rbxassetid://74810844117191",
	M_Overload = "rbxassetid://117227545415039",
	M_Beam = "rbxassetid://98518643694065",
	M_SoulCycle = "rbxassetid://80784519141876",
	M_Meteor = "rbxassetid://139365990213694",
	A_Pierce = "rbxassetid://131287719483828",
	A_Rain = "rbxassetid://102925917249333",
	A_Leap = "rbxassetid://111705607199561",
	A_Frost = "rbxassetid://84082874217971",
	A_HawkEye = "rbxassetid://106793021796583",
	A_Trap = "rbxassetid://71390098617862",
	A_Scatter = "rbxassetid://111895475736347",
	A_Mark = "rbxassetid://135718036837710",
	A_Stride = "rbxassetid://97032225911793",
	A_Hawk = "rbxassetid://95936509273131",
	A_Sniper = "rbxassetid://123613267941288",
	A_Storm = "rbxassetid://136190535712642",
	R_Shadow = "rbxassetid://116908742002604",
	R_Poison = "rbxassetid://82111953310204",
	R_Shuriken = "rbxassetid://108848747903308",
	R_Smoke = "rbxassetid://95210743513942",
	R_QuickHands = "rbxassetid://114401091443414",
	R_Stealth = "rbxassetid://108900866894270",
	R_Hamstring = "rbxassetid://85361366518029",
	R_Blades = "rbxassetid://112997230875062",
	R_Opportunist = "rbxassetid://129758099408930",
	R_Clone = "rbxassetid://101150669783546",
	R_Grave = "rbxassetid://110853146309432",
	R_Vital = "rbxassetid://105986637811265",
}

-- 무기 6종 × 6단계 + 방패 6단계(모델 이름 그대로 <종류>_<단계>)
IconAssets.gear = {
	sword_1 = "rbxassetid://97333678410364", sword_2 = "rbxassetid://122633982051479", sword_3 = "rbxassetid://82379578863458", sword_4 = "rbxassetid://126475368554087", sword_5 = "rbxassetid://115565533385913", sword_6 = "rbxassetid://109022558187884",
	mace_1 = "rbxassetid://99728233999468", mace_2 = "rbxassetid://139249119084795", mace_3 = "rbxassetid://126770577752882", mace_4 = "rbxassetid://85642832639170", mace_5 = "rbxassetid://133516755083686", mace_6 = "rbxassetid://118586444716901",
	spear_1 = "rbxassetid://99935646330875", spear_2 = "rbxassetid://99489104589250", spear_3 = "rbxassetid://110306435874331", spear_4 = "rbxassetid://93342880252775", spear_5 = "rbxassetid://82436281392766", spear_6 = "rbxassetid://82081604389533",
	dagger_1 = "rbxassetid://89496383330861", dagger_2 = "rbxassetid://92333833666730", dagger_3 = "rbxassetid://76486404210863", dagger_4 = "rbxassetid://120599836977105", dagger_5 = "rbxassetid://109171937810012", dagger_6 = "rbxassetid://86252037017868",
	bow_1 = "rbxassetid://114231940470265", bow_2 = "rbxassetid://125035093517154", bow_3 = "rbxassetid://96586727271720", bow_4 = "rbxassetid://132384031262791", bow_5 = "rbxassetid://91577486543369", bow_6 = "rbxassetid://112126548466014",
	staff_1 = "rbxassetid://108639219204734", staff_2 = "rbxassetid://104609094359853", staff_3 = "rbxassetid://136562262332075", staff_4 = "rbxassetid://72779450196156", staff_5 = "rbxassetid://135039997536394", staff_6 = "rbxassetid://126043366602820",
	shield_1 = "rbxassetid://125258429707455", shield_2 = "rbxassetid://87598366799459", shield_3 = "rbxassetid://82841514142266", shield_4 = "rbxassetid://106261137560307", shield_5 = "rbxassetid://93115510414904", shield_6 = "rbxassetid://117534155004319",
	-- 방어구 5부위 × 중갑 h/경갑 l × 6단계 + 반지 6단계(12-23 사용자: 구도 B·그림체 B-3 무광 낡은 결) — tools/ui/armor_render.py → armor_icons.py
	helm_h_1 = "rbxassetid://85817154970723", helm_h_2 = "rbxassetid://131938633663851", helm_h_3 = "rbxassetid://135577387738081", helm_h_4 = "rbxassetid://73206962300851", helm_h_5 = "rbxassetid://82392363650903", helm_h_6 = "rbxassetid://117303095472258",
	helm_l_1 = "rbxassetid://88814328022092", helm_l_2 = "rbxassetid://117001729232205", helm_l_3 = "rbxassetid://91629113377140", helm_l_4 = "rbxassetid://139077112243457", helm_l_5 = "rbxassetid://117529588480520", helm_l_6 = "rbxassetid://131041439209577",
	armor_h_1 = "rbxassetid://121451508770961", armor_h_2 = "rbxassetid://139019125505563", armor_h_3 = "rbxassetid://96596453353976", armor_h_4 = "rbxassetid://120843384101114", armor_h_5 = "rbxassetid://115211281829037", armor_h_6 = "rbxassetid://102435920419841",
	armor_l_1 = "rbxassetid://80782424956323", armor_l_2 = "rbxassetid://111608896805895", armor_l_3 = "rbxassetid://140549388042076", armor_l_4 = "rbxassetid://110652119216451", armor_l_5 = "rbxassetid://117906673533840", armor_l_6 = "rbxassetid://87709240554028",
	gloves_h_1 = "rbxassetid://96817843249419", gloves_h_2 = "rbxassetid://82349597803251", gloves_h_3 = "rbxassetid://88590436255390", gloves_h_4 = "rbxassetid://123879282961997", gloves_h_5 = "rbxassetid://76478674067658", gloves_h_6 = "rbxassetid://109037555249298",
	gloves_l_1 = "rbxassetid://76795902161107", gloves_l_2 = "rbxassetid://139300836868611", gloves_l_3 = "rbxassetid://75517834631808", gloves_l_4 = "rbxassetid://85333689377493", gloves_l_5 = "rbxassetid://91557896945191", gloves_l_6 = "rbxassetid://96184371849341",
	legs_h_1 = "rbxassetid://135912638604534", legs_h_2 = "rbxassetid://87923635163071", legs_h_3 = "rbxassetid://137616000537714", legs_h_4 = "rbxassetid://137021362260439", legs_h_5 = "rbxassetid://90769720672505", legs_h_6 = "rbxassetid://91567215325479",
	legs_l_1 = "rbxassetid://87091707363346", legs_l_2 = "rbxassetid://87013192039186", legs_l_3 = "rbxassetid://70641192458981", legs_l_4 = "rbxassetid://137434848086419", legs_l_5 = "rbxassetid://82141302322599", legs_l_6 = "rbxassetid://91136156196144",
	boots_h_1 = "rbxassetid://124971393167790", boots_h_2 = "rbxassetid://77190950058381", boots_h_3 = "rbxassetid://81461077064901", boots_h_4 = "rbxassetid://111613472693657", boots_h_5 = "rbxassetid://109607326235944", boots_h_6 = "rbxassetid://119253030635953",
	boots_l_1 = "rbxassetid://97975746542073", boots_l_2 = "rbxassetid://121642603173567", boots_l_3 = "rbxassetid://140492655457544", boots_l_4 = "rbxassetid://93507317080066", boots_l_5 = "rbxassetid://114526996137559", boots_l_6 = "rbxassetid://115566578031604",
	ring_1 = "rbxassetid://81040219836105", ring_2 = "rbxassetid://134731425850251", ring_3 = "rbxassetid://82634630318861", ring_4 = "rbxassetid://102407510265223", ring_5 = "rbxassetid://88933181552828", ring_6 = "rbxassetid://117185361241650",
}

local ARMOR = { helm = true, armor = true, gloves = true, legs = true, boots = true }
-- 장비 하나의 그림(없으면 nil)
--   넘버스는 단계가 없어서 그 종류의 6단계 모델 그림
function IconAssets.gearOf(it): string?
	if type(it) ~= "table" then
		return nil
	end
	local tier = if it.numbers then 6 else math.clamp(it.tier or 1, 1, 6)
	if it.slot == "ring" then
		return IconAssets.gear["ring_" .. tier]
	elseif ARMOR[it.slot or ""] then
		return IconAssets.gear[it.slot .. (if it.heavy then "_h_" else "_l_") .. tier]
	end
	local kind = if it.slot == "shield" or it.kind == "shield" then "shield" else it.kind
	if not kind then
		return nil
	end
	return IconAssets.gear[kind .. "_" .. tier]
end

-- 장비 말고 가방에 드는 것(12-23): 열쇠 = 소모품·보물 id · 소재 "mat_<id>" · 마석 "stone_<등급>". 없는 것은 선 아이콘으로 나옴
--   소모품 12종 = 블렌더 모델(tools/ui/item_models.py, 사용자 확정 「나」: 철테 두른 병·나무 축 스크롤·쇠테 횃불) + 방어구와 같은 B-3 결
IconAssets.item = {
	hp_potion = "rbxassetid://86370826167638",
	hp_potion2 = "rbxassetid://129618254231887",
	hp_potion3 = "rbxassetid://123122951993701",
	hp_potion4 = "rbxassetid://99095110243401",
	elixir_str = "rbxassetid://127628308554094",
	elixir_agi = "rbxassetid://138289172456855",
	elixir_end = "rbxassetid://85743334762973",
	elixir_mind = "rbxassetid://70931051825755",
	scroll_guard = "rbxassetid://135903376373265",
	scroll_endure = "rbxassetid://71225335124496",
	scroll_regen = "rbxassetid://82196098948264",
	torch = "rbxassetid://124097684826997",
	-- 마석 9~1등급(12-23 사용자 확정 「가」: 원작대로 붉은 각진 돌, 등급이 높을수록 크고 속빛이 셈) — 트리포 그림, tools/ui/item_cut.py
	stone_9 = "rbxassetid://77914599607400",
	stone_8 = "rbxassetid://78009720899167",
	stone_7 = "rbxassetid://115728226585200",
	stone_6 = "rbxassetid://106766525372376",
	stone_5 = "rbxassetid://118122550168599",
	stone_4 = "rbxassetid://103286332872949",
	stone_3 = "rbxassetid://96480861597440",
	stone_2 = "rbxassetid://119256037772770",
	stone_1 = "rbxassetid://130888259105541",
	-- 장비 소재 20 + 균열석(12-23 사용자 확정: 헌 갑옷처럼 낡고 무광, 금속 = 주괴 하나 · 가죽 = 접어 묶음) — 트리포 그림, tools/ui/item_cut.py
	mat_Steel = "rbxassetid://128755341057416",
	mat_Laitinum = "rbxassetid://127412891113068",
	mat_Idium = "rbxassetid://98348207936182",
	mat_Moonstone = "rbxassetid://94235397306198",
	mat_Mithril = "rbxassetid://74354582766394",
	mat_Adamantium = "rbxassetid://99731113030873",
	mat_Mystium = "rbxassetid://93433878399258",
	mat_BladeWolfHide = "rbxassetid://97245725793429",
	mat_WyvernHide = "rbxassetid://92377197924483",
	mat_SaberHide = "rbxassetid://116591192810903",
	mat_TrollHide = "rbxassetid://109325393990918",
	mat_GigaWolfHide = "rbxassetid://100536885438130",
	mat_OgreHide = "rbxassetid://108013634245156",
	mat_DrakeHide = "rbxassetid://87409716023983",
	mat_Ash = "rbxassetid://119769487480479",
	mat_Redwood = "rbxassetid://82620882854805",
	mat_TrollBone = "rbxassetid://81520537958874",
	mat_Bortal = "rbxassetid://89289953030421",
	mat_MithrilRod = "rbxassetid://122626734073150",
	mat_WorldTree = "rbxassetid://118765967062369",
	RiftStone = "rbxassetid://105972093612012",
	-- 희귀 보물 13(12-23 사용자 확정: 무광 · 수수한 물건 · 은은한 고유색) — 열쇠 = Config/Treasures 의 id
	CrystalShard = "rbxassetid://117538363833673",
	GobQuartz = "rbxassetid://97134192929578",
	ManaIce = "rbxassetid://85964758664385",
	Mercurial = "rbxassetid://112011963937583",
	DesertRose = "rbxassetid://125612709614357",
	EarthShard = "rbxassetid://140319361320527",
	SealedMalice = "rbxassetid://116432840645620",
	CooledLavaHeart = "rbxassetid://131186068306648",
	OriginalSin = "rbxassetid://104766747579001",
	EternalDew = "rbxassetid://100108033380769",
	DawnDew = "rbxassetid://97458899834315",
	GoldenSand = "rbxassetid://97796935565873",
	AbyssShard = "rbxassetid://117843272323482",
	-- 이용권(12-23 사용자 확정 「2번」 색칠한 나무 패) · 오늘의 상자(「ㄱ」 붉은 궤). race_ticket 은 아이템이 아니라 상점 그림 열쇠
	enhance_up_ticket = "rbxassetid://91045885968383",
	enhance_guard_ticket = "rbxassetid://96134287412821",
	job_reset_ticket = "rbxassetid://106134244568050",
	race_ticket = "rbxassetid://119748976063389",
	ess_enh_up_ticket = "rbxassetid://132919013907200", -- 정수 세 장은 「B 둥근 구슬」(정수 = 둥근 구, 무늬 하나만)
	ess_enh_guard_ticket = "rbxassetid://131456909027154",
	essence_remove_ticket = "rbxassetid://116150825210591",
	daily_box = "rbxassetid://106811900821917",
	daily_box_open = "rbxassetid://86189848933965",
} :: { [string]: string }
function IconAssets.itemOf(key: string?): string?
	return if key then IconAssets.item[key] else nil
end

-- 상점 게임패스 그림(12-23 사용자 확정 「다 동전 + ×2 글자」): 금화·영혼석과 같은 32픽셀 동전(tools/ui/pixel_pass.py) → 쓰는 쪽에서 ResampleMode = Pixelated
IconAssets.pass = {
	VIP = "rbxassetid://87890859809234", -- 붉은 동전 + 왕관 + 별 셋
	Exp2x = "rbxassetid://135617957486336", -- 초록 동전 + 위로 화살표 둘 + ×2
	EssenceDrop2x = "rbxassetid://79781535175062", -- 청록 동전 + 정수 구슬 둘 + ×2
} :: { [string]: string }

-- 오른쪽 메뉴 열 칸(12-23 사용자 「정수 2배·골드·영혼석 그림마냥」 → 색감 「가. 살짝」 죽임): 32픽셀 동전 열 개를 한 장(5×2, 칸 34)에
--   셋째 줄은 화면 막대 그림 셋(심장 HP · 영혼 불꽃 MP · 번개 SP, 16픽셀, 칸 18) — 글자 대신 그림(「2. 픽셀 그림만」)이라 외국인도 알아봄
--   만드는 법: tools/ui/pixel_vital.py → pixel_menu.py · 원본 assets/ui/items/menu_coins.png · 띄울 때 ResampleMode = Pixelated
IconAssets.menu = {
	image = "rbxassetid://83520857683964", cell = 34, size = 32,
	at = { bag = { 0, 0 }, equip = { 1, 0 }, stats = { 2, 0 }, skill = { 3, 0 }, quest = { 4, 0 }, essence = { 0, 1 }, party = { 1, 1 }, race = { 2, 1 }, shop = { 3, 1 }, settings = { 4, 1 } },
	vital = { hp = 1, mp = 19, sp = 37, y = 69, size = 16 }, -- 셋째 줄(왼쪽 x)
}
-- 화면 막대(tools/ui/hud_bars.py): 2배 크기 · 줄마다 왼쪽 끝 64 | 가운데 8 | 오른쪽 끝 64 · 줄 간격 66
--   줄: 체력 0 바탕 1 색 2 흰 판 3 금줄 · 영혼력·기력 4 바탕 5 보라 6 노랑 7 흰 판 8 금줄 → UIKit.slimBar
IconAssets.bars = "rbxassetid://114120402872351"

-- 장비창 빈 칸 실루엣(12-18 밤 사용자 시안 C 「옅은 실루엣 + 테두리」) — 흰 그림, 쓰는 쪽에서 옅게(ImageTransparency)
--   만드는 법: tools/ui/slot_silhouettes.py(방어구 컨셉 v2 1~2단계 모양 · 무기 장검 1 · 방패 1) · 원본 assets/ui/slots/
IconAssets.slotEmpty = {
	helm = "rbxassetid://100785156008001", armor = "rbxassetid://128313663849683", gloves = "rbxassetid://126734532639366",
	legs = "rbxassetid://84388655039116", boots = "rbxassetid://93781735702333", ring = "rbxassetid://119547266595755",
	weapon = "rbxassetid://99540055651548", shield = "rbxassetid://78748738025534",
}

return IconAssets
