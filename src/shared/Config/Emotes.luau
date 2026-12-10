-- 감정표현 (7단계, 12-11 사용자 확정: 휠 A 그대로 · 칸마다 작은 동그라미에 그 동작 실루엣 · 칸 6개 중 처음 4개 무료)
--   나머지 2칸은 잠김 — 8단계 과금(감정표현 25~199R)에서 채운다
--   애니메이션: Roblox 기본 R15 · Roblox 공식 감정표현 모듈(EmoteBar)의 id
local Emotes = {}

Emotes.SLOTS = 6
Emotes.KEY = Enum.KeyCode.B

-- 휠 위쪽부터 시계 방향. pose = 동그라미 안 실루엣이 멈춰 있는 장면(애니메이션 길이의 비율), 마우스를 올리면 움직인다
Emotes.list = {
	{ id = "wave", name = "인사", anim = "rbxassetid://3344650532", tempo = 1, pose = 0.4 },
	{ id = "applaud", name = "박수", anim = "rbxassetid://5915693819", tempo = 2, loop = true, pose = 0.3 },
	{ id = "sit", name = "앉기", sit = true, preview = "rbxassetid://2506281703", pose = 0.5 },
	{ id = "point", name = "가리키기", anim = "rbxassetid://507770453", tempo = 1, pose = 0.55 },
	{ id = "locked1", name = "잠김", locked = true },
	{ id = "locked2", name = "잠김", locked = true },
}

return Emotes
