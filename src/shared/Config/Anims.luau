-- 애니메이션 에셋 표 (12-11) — 만드는 법: tools/anim/*.py → assets/anim/*.rbxmx → Open Cloud(Animation) → 여기 id
--   up   상체 동작(걷거나 달리면서도 그대로)
--   legs 하체 동작(제자리에 서서 칠 때만 같이 튼다)
--   hit  타격 표시(Hit 마커) 시점(초, 원래 속도) — 마커를 못 받았을 때 대신 쓰는 값
--   fx   그 순간 나오는 베기 모양: r2l(오른쪽→왼쪽) · l2r(왼쪽→오른쪽) · chop(내려찍기)
local Anims = {}

Anims.BASE_INTERVAL = 0.55 -- 이 간격(초)으로 칠 때가 원래 속도. 공격 속도가 빠르면 그만큼 빨리 튼다

Anims.basic = {
	Warrior = {
		{ up = "rbxassetid://83856157160920", legs = "rbxassetid://132263819051583", hit = 0.12, fx = "r2l" },
		{ up = "rbxassetid://112063776283872", legs = "rbxassetid://112305231192785", hit = 0.12, fx = "l2r" },
		{ up = "rbxassetid://85174449741936", legs = "rbxassetid://113396114814048", hit = 0.17, fx = "chop" },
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
