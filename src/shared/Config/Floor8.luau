-- 8층 설정: 여명의 땅 (12-03, 형태만 — 지형·효과·부품은 나중에 다시 만든다)
--
-- 원작 근거 (나무위키 설정/미궁·몬스터·정수)
--   · 8층부터 심층. 던전 앤 스톤 표기 다운 랜드(dawn land). 처음 8층에 들어서면 영혼력 +50
--   · 우뚝 솟은 초록 동산, 주변엔 드넓은 초원, 따스한 바람. 필드 면적은 미궁 전 층 중 가장 작다
--   · 몬스터가 나오지 않는 안전지대. 대신 반드시 균열 하나가 열려 있고 어떤 타입인지는 랜덤.
--     포탈은 동산에서 보일 만큼 가까이 있다
--   · 균열을 완전히 클리어하면 포탈 둘 — 9층으로 갈지 8층으로 돌아갈지 고른다.
--     어느 쪽이든 클리어되면 8층에 균열이 다시 생기고 그 순환이 이어진다
--   · 균열이 열리면 지진이라도 난 듯 땅이 흔들리며 포탈이 생긴다
--   (균열 종류·수호자는 Config/Rifts.luau)
--
-- 설계
--   · 배치·크기(동산 반지름·높이, 초원 넓이, 도착 지점, 균열 포탈 자리), 도착 비석에서 「던전이 끝날 때까지 기다리기」
--   · 영혼력 +50 은 계정에 한 번(처음 8층 도착)
local Floor8 = {}

Floor8.NAME = "여명의 땅"
Floor8.ORIGIN = Vector3.new(9000, 0, 6000) -- 초원 바닥 중심(동산 꼭대기 아래)
Floor8.FIELD_R = 150 -- 가장 작은 필드(원작) — 반지름
Floor8.HILL = { r = 60, h = 26 } -- 우뚝 솟은 초록 동산(원작)
Floor8.ARRIVE = Vector3.new(0, 0, 118) -- 7층에서 넘어오는 자리(남쪽 끝)
Floor8.RIFT_AT = Vector3.new(-70, 0, -82) -- 균열 포탈: 동산에서 보일 만큼 가까이(원작)
Floor8.SOUL_BONUS = 50 -- 처음 8층에 들어서면 영혼력 +50(원작)

---------------------------------------------------------------- 조명(내 화면) — 따스한 새벽빛(설계)
Floor8.LIGHTING = {
	Ambient = Color3.fromRGB(120, 110, 96), OutdoorAmbient = Color3.fromRGB(150, 136, 118), Brightness = 2.2, ClockTime = 6.6,
	FogColor = Color3.fromRGB(236, 206, 170), FogStart = 160, FogEnd = 900,
	EnvironmentDiffuseScale = 0.4, EnvironmentSpecularScale = 0.2, ExposureCompensation = 0.1,
}
Floor8.WIND = Vector3.new(10, 0, -4) -- 따스한 바람(원작)

---------------------------------------------------------------- 판정
function Floor8.contains(pos: Vector3): boolean
	local d = pos - Floor8.ORIGIN
	return Vector3.new(d.X, 0, d.Z).Magnitude <= Floor8.FIELD_R + 60 and d.Y > -80 and d.Y < 200
end

return Floor8
