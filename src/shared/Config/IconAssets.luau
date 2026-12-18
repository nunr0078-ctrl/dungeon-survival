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
}

-- 장비 하나의 그림(없으면 nil — 방어구·반지는 아직 선 아이콘)
--   넘버스는 단계가 없어서 그 종류의 6단계 모델 그림
function IconAssets.gearOf(it): string?
	if type(it) ~= "table" then
		return nil
	end
	local kind = if it.slot == "shield" or it.kind == "shield" then "shield" else it.kind
	if not kind then
		return nil
	end
	local tier = if it.numbers then 6 else math.clamp(it.tier or 1, 1, 6)
	return IconAssets.gear[kind .. "_" .. tier]
end

-- 장비창 빈 칸 실루엣(12-18 밤 사용자 시안 C 「옅은 실루엣 + 테두리」) — 흰 그림, 쓰는 쪽에서 옅게(ImageTransparency)
--   만드는 법: tools/ui/slot_silhouettes.py(방어구 컨셉 v2 1~2단계 모양 · 무기 장검 1 · 방패 1) · 원본 assets/ui/slots/
IconAssets.slotEmpty = {
	helm = "rbxassetid://100785156008001", armor = "rbxassetid://128313663849683", gloves = "rbxassetid://126734532639366",
	legs = "rbxassetid://84388655039116", boots = "rbxassetid://93781735702333", ring = "rbxassetid://119547266595755",
	weapon = "rbxassetid://99540055651548", shield = "rbxassetid://78748738025534",
}

return IconAssets
