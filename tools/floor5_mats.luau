-- 5층 바닥 · 용암 재질 아홉 가지를 MaterialService 에 만든다(스튜디오 Edit 에서 한 번 실행). 그림은 tools/floor5_tiles.py → Image 로 올림
-- 지형에 바르는 법: 지형 재질(바탕)마다 덮어쓰기 이름을 정하면 그 재질 지형이 통째로 이 그림이 됨 → client/Floor5Fx 가 5층에 있는 동안 내 화면에서만 켬(MaterialService:SetBaseMaterialOverride). 색은 Terrain:SetMaterialColor 가 곱해짐
-- 빛남(EmissiveMask) = 갈라진 틈의 불빛 · 용암. 부품에 바를 때는 부품.Material = 바탕, 부품.MaterialVariant = 이름
local MS = game:GetService("MaterialService")
local M = Enum.Material
local LIST = {
	-- 이름, 바탕, 한 장 크기(스터드), 색 그림, 요철 그림, 빛남 그림, 빛남 세기
	{ "F5_Hell", M.CrackedLava, 32, 121903264275394, 89564112808514, 85657445316954, 1.8 }, -- 지옥불 협곡
	{ "F5_Wail", M.Limestone, 36, 84084478097080, 85893098132050 }, -- 망령의 협곡
	{ "F5_Frost", M.Glacier, 40, 106933401992973, 117236126040665 }, -- 서리협곡의 눈
	{ "F5_Shard", M.Pavement, 34, 110706448712917, 114533231099010 }, -- 깨진 거울 협곡
	{ "F5_Waste", M.Asphalt, 36, 80102491949494, 81353750052419, 96501994658513, 1.8 }, -- 불의 거울: 황야 · 숲
	{ "F5_Ash", M.Salt, 44, 88803389187726, 125611355873476 }, -- 불의 거울: 잿빛산맥
	{ "F5_Ice", M.Slate, 40, 96779030800400, 128231213593612 }, -- 얼어붙은 호수(부품)
	{ "F5_Tray", M.Slate, 44, 72399723521152, 111049055301248 }, -- 쟁반 바위 윗면(부품)
	{ "F5_Lava", M.Slate, 64, 83096991295651, 99467952209863, 117601089516966, 0.6 }, -- 용암(부품)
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
-- 지형의 세로 면(절벽 판 사이로 보이는 바위 · 언덕 비탈)은 바닥 그림 대신 쪼개진 바위 그림(tools/floor5_tiles.py rock?)
local SIDE = {
	F5_Hell = { 130707166963286, 85885834972332 }, F5_Wail = { 123492955118849, 117638023966461 }, F5_Frost = { 89501121360579, 86315622644982 },
	F5_Shard = { 111173732241439, 111257591083901 }, F5_Waste = { 109555066364101, 119176615733089 }, F5_Ash = { 131421794944428, 114507866838243 },
}
for name, e in SIDE do
	local v = MS[name]
	local d = v:FindFirstChild("Side") or Instance.new("TerrainDetail")
	d.Name, d.Face, d.StudsPerTile, d.MaterialPattern = "Side", Enum.TerrainFace.Side, 34, Enum.MaterialPattern.Regular
	d.ColorMap, d.NormalMap = "rbxassetid://" .. e[1], "rbxassetid://" .. e[2]
	d.Parent = v
end
-- 벽돌집 지하실: 4층 벽돌 그림을 잘게(시안 18 의 벽돌은 사람 머리만 함)
for name, e in { F5_Brick = { "F4_Brick", 9 }, F5_BrickFloor = { "F4_BrickFloor", 12 } } do
	local v = MS:FindFirstChild(name) or MS[e[1]]:Clone()
	v.Name, v.StudsPerTile = name, e[2]
	v.Parent = MS
end
return #LIST .. " 재질"
