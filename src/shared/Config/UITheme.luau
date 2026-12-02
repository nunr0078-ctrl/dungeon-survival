-- 게임 전체 글꼴 기준. 새 UI를 만들 때도 여기 값만 쓴다.
-- 영어·러시아어·숫자는 Merriweather로 나오고, 한·중·일 글자는
-- 로블록스가 글꼴을 바꿀 수 없어서 기본 고딕의 굵은 꼴로 나온다(2026-12 스튜디오 확인).
-- 한글은 Bold 이상에서만 굵기가 바뀌므로 본문도 Bold를 쓴다.
local UITheme = {}

UITheme.FAMILY = "rbxasset://fonts/families/Merriweather.json"

UITheme.Bold = Font.new(UITheme.FAMILY, Enum.FontWeight.Bold) -- 기본: 모든 글자
UITheme.Heavy = Font.new(UITheme.FAMILY, Enum.FontWeight.Heavy) -- 큰 제목·이름

return UITheme
