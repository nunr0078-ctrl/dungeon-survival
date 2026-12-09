-- 설정(12-10 설정 창): 소리 · 조작 · 그래픽 · 화면. 값은 플레이어 데이터(settings)에 저장되고 화면(클라이언트)에서만 쓴다.
--   slider: 0~1 (소리는 그대로 소리 크기 배수, 감도는 sensMult 로 바꿈) · toggle: true/false
local GameSettings = {}

GameSettings.LIST = {
	{ key = "bgm", section = "소리", kind = "slider", label = "배경 음악", default = 1 },
	{ key = "sfx", section = "소리", kind = "slider", label = "효과음", default = 1 },
	{ key = "amb", section = "소리", kind = "slider", label = "주변 소리", default = 1, desc = "마을 웅성거림 · 분수 · 화로 · 던전 소리" },
	{ key = "sens", section = "조작", kind = "slider", label = "카메라 감도", default = 0.5, desc = "가운데가 기본" },
	{ key = "shake", section = "조작", kind = "toggle", label = "화면 흔들림", default = true, desc = "맞거나 큰 기술이 터질 때 화면이 흔들림" },
	{ key = "shadows", section = "그래픽", kind = "toggle", label = "그림자", default = true },
	{ key = "lowFx", section = "그래픽", kind = "toggle", label = "효과 줄이기", default = false, desc = "낮은 사양 폰용 — 빛 번짐·햇살·흐림·먼지·불티를 줄인다" },
	{ key = "dmgNum", section = "화면", kind = "toggle", label = "피해 숫자", default = true, desc = "때리고 맞을 때 뜨는 숫자" },
}
GameSettings.SECTIONS = { "소리", "조작", "그래픽", "화면" }

GameSettings.byKey = {}
for _, s in GameSettings.LIST do
	GameSettings.byKey[s.key] = s
end

-- 기본값 표
function GameSettings.defaults(): { [string]: any }
	local t = {}
	for _, s in GameSettings.LIST do
		t[s.key] = s.default
	end
	return t
end

-- 받은 표에서 알맞은 값만 남긴다(서버가 저장 전에, 화면이 읽을 때)
function GameSettings.sanitize(t: any): { [string]: any }
	local out = {}
	if type(t) ~= "table" then
		return out
	end
	for key, v in t do
		local s = type(key) == "string" and GameSettings.byKey[key]
		if s then
			if s.kind == "slider" and type(v) == "number" and v == v then
				out[key] = math.floor(math.clamp(v, 0, 1) * 100 + 0.5) / 100
			elseif s.kind == "toggle" and type(v) == "boolean" then
				out[key] = v
			end
		end
	end
	return out
end

-- 감도 0~1 → 마우스 움직임 배수(0.5 = 1배, 0 = 0.35배, 1 = 2.8배)
function GameSettings.sensMult(v: number): number
	return 2 ^ ((v - 0.5) * 3)
end

return GameSettings
