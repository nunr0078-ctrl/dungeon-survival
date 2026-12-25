-- 4층 벽·바닥 재질 열한 가지를 MaterialService 에 만든다(스튜디오 Edit 에서 한 번 실행). 그림은 tools/floor4_tiles.py → upload_image
-- 쓰는 법: 부품.Material = 바탕, 부품.MaterialVariant = 이름, 부품.Color 로 물들임
local MS = game:GetService("MaterialService")
local M = Enum.Material
local LIST = {
	-- 이름, 바탕, 한 장 크기(스터드), 색 그림, 요철 그림
	{ "F4_Wall", M.Slate, 26, 75295119724930, 138468506885779 },
	{ "F4_Floor", M.Slate, 32, 96961005556923, 109832115275186 },
	{ "F4_Pale", M.Slate, 24, 76893208123898, 82481230505200 },
	{ "F4_PaleFloor", M.Slate, 32, 99108209184922, 77930993909069 },
	{ "F4_Maze", M.Slate, 21, 83306982781079, 71678087521912 },
	{ "F4_MazeFloor", M.Slate, 24, 86985136700569, 94452260600380 },
	{ "F4_Brick", M.Slate, 20, 85260688605942, 92206193392814 },
	{ "F4_BrickFloor", M.Slate, 24, 111039414811910, 82611613409806 },
	{ "F4_Arena", M.Slate, 24, 102190124254370, 100766592420583 },
	{ "F4_Sand", M.Sand, 32, 95574869731946, 129084642408733 },
	{ "F4_Tally", M.Slate, 24, 85278872362884, 119312423594418 },
}
for _, e in LIST do
	local v = MS:FindFirstChild(e[1]) or Instance.new("MaterialVariant")
	v.Name = e[1]
	v.BaseMaterial = e[2]
	v.StudsPerTile = e[3]
	v.MaterialPattern = Enum.MaterialPattern.Regular
	v.ColorMap = "rbxassetid://" .. e[4]
	v.NormalMap = "rbxassetid://" .. e[5]
	v.Parent = MS
end
return #LIST .. " 재질"
