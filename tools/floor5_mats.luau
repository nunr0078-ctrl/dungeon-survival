-- 5층 바닥 · 용암 재질 아홉 가지를 MaterialService 에 만든다(스튜디오 Edit 에서 한 번 실행). 그림은 tools/floor5_tiles.py → Image 로 올림
-- 지형에 바르는 법: 지형 재질(바탕)마다 덮어쓰기 이름을 정하면 그 재질 지형이 통째로 이 그림이 됨 → client/Floor5Fx 가 5층에 있는 동안 내 화면에서만 켬(MaterialService:SetBaseMaterialOverride). 색은 Terrain:SetMaterialColor 가 곱해짐
-- 빛남(EmissiveMask) = 갈라진 틈의 불빛 · 용암. 부품에 바를 때는 부품.Material = 바탕, 부품.MaterialVariant = 이름
local MS = game:GetService("MaterialService")
local M = Enum.Material
local LIST = {
	-- 이름, 바탕, 한 장 크기(스터드), 색 그림, 요철 그림, 빛남 그림, 빛남 세기
	{ "F5_Hell", M.CrackedLava, 32, 121903264275394, 89564112808514, 85657445316954, 1.8 }, -- 지옥불 협곡
	{ "F5_Wail", M.Limestone, 36, 84084478097080, 85893098132050 }, -- 망령의 협곡
	{ "F5_Frost", M.Glacier, 40, 93777502866570, 103486502093689 }, -- 서리협곡의 눈
	{ "F5_Shard", M.Pavement, 34, 110706448712917, 114533231099010 }, -- 깨진 거울 협곡
	{ "F5_Waste", M.Asphalt, 36, 80102491949494, 81353750052419, 96501994658513, 1.8 }, -- 불의 거울: 황야 · 숲
	{ "F5_Ash", M.Salt, 40, 83806246804342, 115719506339989 }, -- 불의 거울: 잿빛산맥
	{ "F5_Ice", M.Slate, 40, 96779030800400, 128231213593612 }, -- 얼어붙은 호수(부품)
	{ "F5_Tray", M.Slate, 44, 72399723521152, 111049055301248 }, -- 쟁반 바위 윗면(부품)
	{ "F5_Lava", M.Slate, 64, 83096991295651, 99467952209863, 117601089516966, 0.9 }, -- 용암(부품)
}
for _, e in LIST do
	local v = MS:FindFirstChild(e[1]) or Instance.new("MaterialVariant")
	v.Name, v.BaseMaterial, v.StudsPerTile, v.MaterialPattern = e[1], e[2], e[3], Enum.MaterialPattern.Regular
	v.ColorMap, v.NormalMap = "rbxassetid://" .. e[4], "rbxassetid://" .. e[5]
	if e[6] then
		v.EmissiveMaskContent = Content.fromUri("rbxassetid://" .. e[6])
		v.EmissiveStrength = e[7]
	end
	v.Parent = MS
end
return #LIST .. " 재질"
