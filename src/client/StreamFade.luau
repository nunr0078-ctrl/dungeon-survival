-- 멀리서 새로 나타나는 것을 서서히 보이게(12-05, 사용자 「갑자기 튀어나오지 말고 흐리게 있다가 나오게」)
--   스트리밍으로 멀리 있는 건물·지형 부품이 내 화면에 새로 들어오면 툭 나타난다 → 투명에서 0.8초 동안 서서히.
--   가까이에서 생기는 것(스킬 효과·떨어진 물건 등)은 그대로 바로 보이게: 카메라에서 FAR_FROM 넘게 떨어진 것만.
--   몬스터는 MonsterCull이 따로 서서히 보이게 한다. 캐릭터(사람)는 건드리지 않는다.
--   LocalTransparencyModifier(내 화면에서만 투명)만 쓰므로 서버 값과 겹치지 않는다.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local FarCull = require(script.Parent.FarCull)

local StreamFade = {}
StreamFade.FAR_FROM = 110 -- 카메라에서 이보다 멀리 나타나는 것만 서서히
StreamFade.TIME = 0.8

local FADE = TweenInfo.new(StreamFade.TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function skip(d: Instance): boolean
	local monsters = Workspace:FindFirstChild("Monsters")
	if monsters and d:IsDescendantOf(monsters) then
		return true
	end
	local model = d:FindFirstAncestorOfClass("Model")
	while model do
		if Players:GetPlayerFromCharacter(model) then
			return true
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return false
end

function StreamFade.start()
	Workspace.DescendantAdded:Connect(function(d)
		if not d:IsA("BasePart") or d.Transparency >= 1 then
			return
		end
		local cam = Workspace.CurrentCamera
		if not cam or (d.Position - cam.CFrame.Position).Magnitude < StreamFade.FAR_FROM then
			return
		end
		if FarCull.owns(d) or skip(d) then -- 2층 소품은 FarCull 이 서서히 나타나게 함(12-25)
			return
		end
		d.LocalTransparencyModifier = 1
		TweenService:Create(d, FADE, { LocalTransparencyModifier = 0 }):Play()
	end)
end

return StreamFade
