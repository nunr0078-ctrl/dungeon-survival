-- 저장소 이름(12-23): 스튜디오에서 시험할 때는 모든 저장소·공용 목록을 따로 쓴다
--   까닭: 스튜디오 시험이 진짜 기록을 열면 「지금 주인」(PlayerData 의 session)이 스튜디오가 되어, 그때 게임을 하고 있던
--   실서버의 저장이 전부 버려졌다 → 던전에서 쓴 물약이 되돌아오는 것처럼 보임 · 시험한 직업·레벨이 진짜 기록에 남음
local RunService = game:GetService("RunService")
local STUDIO = RunService:IsStudio()

return function(name: string): string
	return if STUDIO then name .. "_studio" else name
end
