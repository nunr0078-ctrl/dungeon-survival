-- 방어구 단계별 텍스처(서버 ArmorVisual 이 몸에 입힐 때 · 클라 ForgeStage 가 모루에 올릴 때 같이 씀)
-- 짝수 단계 텍스처(tools/armor/tier_recolor.py → 이미지 에셋). 키 = <부위>_<h|l>_tier<n> · ring_tier<n>
-- 12-19: 장갑·각반·장화는 네모 상자에 다시 구운(bake) 텍스처라 1~6단계 전부 여기서 입힌다(홀수 = 구운 원본, 짝수 = 색만 바꾼 것)
return {
	armor_h_tier2 = 103148330378948, armor_h_tier4 = 130340267597290, armor_h_tier6 = 93285424163055,
	armor_l_tier2 = 99308539796007, armor_l_tier4 = 106617942604571, armor_l_tier6 = 111882125393628,
	helm_h_tier2 = 113900732878316, helm_h_tier4 = 71427076938679, helm_h_tier6 = 70552083151753,
	helm_l_tier2 = 77004576720772, helm_l_tier4 = 102708616674520, helm_l_tier6 = 94188459772782,
	ring_tier2 = 136217582073669, ring_tier4 = 97506744863125, ring_tier6 = 115898122868288,
	boots_h_tier1 = 101957943564192, boots_h_tier2 = 118550905614151, boots_h_tier3 = 118985924879040, boots_h_tier4 = 117192590217634, boots_h_tier5 = 106781679478863, boots_h_tier6 = 97245365864273,
	boots_l_tier1 = 81613530032271, boots_l_tier2 = 117878198858660, boots_l_tier3 = 77378843116976, boots_l_tier4 = 130472854835123, boots_l_tier5 = 99088528485059, boots_l_tier6 = 135489859644868,
	gloves_h_tier1 = 87945142831529, gloves_h_tier2 = 95612465795412, gloves_h_tier3 = 99967107215846, gloves_h_tier4 = 87333573127043, gloves_h_tier5 = 109793278898446, gloves_h_tier6 = 96010702774860,
	gloves_l_tier1 = 103495903623478, gloves_l_tier2 = 78620088279462, gloves_l_tier3 = 139831658245451, gloves_l_tier4 = 132459516426098, gloves_l_tier5 = 89097473437026, gloves_l_tier6 = 82847630908503,
	legs_h_tier1 = 134802629608698, legs_h_tier2 = 92958393560935, legs_h_tier3 = 87928494193921, legs_h_tier4 = 121360690272446, legs_h_tier5 = 99360851241261, legs_h_tier6 = 109341935363262,
	legs_l_tier1 = 133624232263567, legs_l_tier2 = 79923378249424, legs_l_tier3 = 104394812279041, legs_l_tier4 = 92197736458135, legs_l_tier5 = 86549625459801, legs_l_tier6 = 70437711025792,
}
