-- 애니메이션 에셋 표 (12-11) — 만드는 법: tools/anim/*.py → assets/anim/*.rbxmx → Open Cloud(Animation) → 여기 id
--   up    상체 동작(걷거나 달리면서도 그대로)
--   legs  하체 동작(서서 칠 때 같이 튼다. legsAlways = 움직이는 중에도 — 뛰어오르는 마무리 일격)
--   hit   타격 표시(Hit 마커) 시점(초, 원래 속도) — 마커를 못 받았을 때 대신 쓰는 값
--   fx    그 순간 나오는 베기 모양: r2l(오른쪽→왼쪽) · l2r(왼쪽→오른쪽) · chop(내려찍기)
--   trailAt 무기 잔상을 켜는 시점 · trail 켜 두는 시간(초) · stop 맞혔을 때 타격 정지(초) · shake 맞혔을 때 화면 흔들림
local Anims = {}

Anims.BASE_INTERVAL = 0.55 -- 이 간격(초)으로 칠 때가 원래 속도. 공격 속도가 빠르면 그만큼 빨리 튼다

Anims.basic = {
	Warrior = {
		{ up = "rbxassetid://71059024939254", legs = "rbxassetid://128575122016090", hit = 0.12, fx = "r2l", trailAt = 0.04, trail = 0.2, stop = 0.045, shake = 0.06 },
		{ up = "rbxassetid://126212658197581", legs = "rbxassetid://96549802326042", hit = 0.12, fx = "l2r", trailAt = 0.04, trail = 0.2, stop = 0.045, shake = 0.06 },
		{ up = "rbxassetid://101136326748528", legs = "rbxassetid://119861364934138", hit = 0.20, fx = "chop", trailAt = 0.13, trail = 0.17, stop = 0.09, shake = 0.2, legsAlways = true, slam = true },
	},
}

function Anims.ids(job: string): { string }
	local out = {}
	for _, a in Anims.basic[job] or {} do
		table.insert(out, a.up)
		if a.legs then
			table.insert(out, a.legs)
		end
	end
	return out
end

return Anims
