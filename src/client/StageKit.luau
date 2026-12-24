-- 전용 방 연출의 공통 뼈대(12-24): 대장간 강화(ForgeStage) · 정수 강화(EssenceStage)가 같이 씀
--   방 자리 찾기 · 불빛 · 치는 맛(용수철 카메라). 만드는 법은 docs/VFX_GUIDE 2-2장
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent.Settings)

local StageKit = {}
local V3 = Vector3.new

-- 내 머리 위 빈자리(멀리 두면 엔진이 불빛을 늦게 계산해 캄캄함)
function StageKit.findSpot(from: Vector3): Vector3
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Players.LocalPlayer.Character :: Instance }
	for _, up in { 70, 100, 130, -80 } do
		local at = V3(from.X, from.Y + up, from.Z)
		if #Workspace:GetPartBoundsInBox(CFrame.new(at + V3(0, 10, -2)), V3(38, 24, 40), params) == 0 then
			return at
		end
	end
	return from + V3(0, 70, 0)
end

function StageKit.lampAt(room: Instance, cf: CFrame, class: string, props): any
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency, p.Size, p.CFrame = 1, V3(0.2, 0.2, 0.2), cf
	local l: any = Instance.new(class)
	for k, v in props do
		l[k] = v
	end
	l.Parent = p
	p.Parent = room
	return l
end

-- 치는 맛(12-24 사용자 「화면이 너무 정적이네, 조금 흔들리게」 → 「너무 흔들린다, 반 정도, 멀미 나면 안 돼」 → 「지금 딱 좋다」 확정)
--   맞을 때마다 카메라를 용수철로 툭 친다: y 위아래 · x 옆 · r 기울기(도) · z 화각(도, 음수 = 확대) · a 물건 들썩
--   멀미는 기울기와 느린 일렁임에서 온다 → 기울기는 아주 조금, 한두 번 만에 멈추게(DAMP), 평소 일렁임은 거의 없음
local DAMP = 0.42
function StageKit.spring(): (any, (number, number) -> (), (number) -> ())
	local spring = { y = { 0, 0, 20 }, x = { 0, 0, 18 }, r = { 0, 0, 18 }, z = { 0, 0, 18 }, a = { 0, 0, 30 } } -- { 자리, 빠르기, 떨림 빠르기 }
	local function kick(k: number, side: number)
		spring.a[2] -= 3 * k -- 모루·장비가 받침째 들썩(카메라가 아니라 물건이 움직여서 멀미 없음)
		if Settings.get("shake") == false then -- 설정 「화면 흔들림」 끔
			return
		end
		spring.y[2] -= 2.4 * k -- 눌렸다 튀어 오름
		spring.x[2] += 0.5 * k * side
		spring.r[2] += 7 * k * side
		spring.z[2] -= 26 * k
	end
	local function swing(dt: number)
		for _, s in spring do
			local n = math.clamp(math.ceil(dt / 0.008), 1, 12)
			for _ = 1, n do
				local h = dt / n
				s[2] += (-s[3] * s[3] * s[1] - 2 * DAMP * s[3] * s[2]) * h
				s[1] += s[2] * h
			end
		end
	end
	return spring, kick, swing
end

return StageKit
