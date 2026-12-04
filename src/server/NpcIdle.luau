-- 마을 NPC·교관이 가만히 있을 때 동작 (12-05): 숨쉬기(기본 대기) + 가끔 두리번·손짓, 가까이 온 플레이어에게 손 흔들기.
-- 대장장이는 망치질(검 휘두르기 동작을 짧게 반복) + 모루 쇳소리. 애니메이션은 Roblox 기본 R15 애니메이션(누구나 사용 가능).
local Players = game:GetService("Players")

local NpcIdle = {}

local ANIM = {
	idle = "rbxassetid://507766388", -- R15 대기(숨쉬기)
	look = "rbxassetid://507766666", -- R15 주변 둘러보기
	wave = "rbxassetid://507770239", -- R15 손 흔들기
	point = "rbxassetid://507770453", -- R15 가리키기
	swing = "rbxassetid://522635514", -- R15 검 휘두르기(망치질로 사용)
}

local WAVE_RANGE = 14 -- 이 거리 안에 플레이어가 들어오면 가끔 손을 흔든다
local WAVE_COOLDOWN = 25

local function load(animator: Animator, id: string, priority: Enum.AnimationPriority, looped: boolean): AnimationTrack
	local a = Instance.new("Animation")
	a.AnimationId = id
	local t = animator:LoadAnimation(a)
	t.Priority = priority
	t.Looped = looped
	return t
end

local function nearestPlayerDist(pos: Vector3): number
	local best = math.huge
	for _, p in Players:GetPlayers() do
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r then
			best = math.min(best, (r.Position - pos).Magnitude)
		end
	end
	return best
end

-- opts.hammer = true → 대장장이 망치질, opts.hammerSound = Sound(있으면 망치질마다 재생)
function NpcIdle.attach(rig: Model, opts: { hammer: boolean?, hammerSound: Sound? }?)
	opts = opts or {}
	local hum = rig:FindFirstChildOfClass("Humanoid")
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not root then
		return
	end
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = hum
	local rnd = Random.new()
	local idle = load(animator, ANIM.idle, Enum.AnimationPriority.Idle, true)
	idle:Play(0.3, 1, rnd:NextNumber(0.85, 1.1))
	idle.TimePosition = rnd:NextNumber(0, 2) -- NPC마다 숨 쉬는 박자가 다르게

	if opts.hammer then
		local swing = load(animator, ANIM.swing, Enum.AnimationPriority.Action, false)
		task.spawn(function()
			while rig.Parent do
				-- 서너 번 두드리고 잠깐 쉰다
				for _ = 1, rnd:NextInteger(3, 5) do
					if not rig.Parent then
						return
					end
					swing:Play(0.08, 1, 1.25)
					task.wait(0.32)
					if opts.hammerSound then
						opts.hammerSound.PlaybackSpeed = rnd:NextNumber(0.92, 1.08)
						opts.hammerSound:Play()
					end
					task.wait(rnd:NextNumber(0.55, 0.75))
				end
				task.wait(rnd:NextNumber(2.5, 4.5))
			end
		end)
		return
	end

	local look = load(animator, ANIM.look, Enum.AnimationPriority.Action, false)
	local wave = load(animator, ANIM.wave, Enum.AnimationPriority.Action, false)
	local point = load(animator, ANIM.point, Enum.AnimationPriority.Action, false)
	local lastWave = -math.huge
	task.spawn(function()
		task.wait(rnd:NextNumber(1, 6))
		while rig.Parent do
			local now = os.clock()
			if nearestPlayerDist(root.Position) < WAVE_RANGE and now - lastWave > WAVE_COOLDOWN then
				lastWave = now
				wave:Play(0.25)
				task.wait(rnd:NextNumber(4, 6))
			else
				local r = rnd:NextNumber()
				if r < 0.6 then
					look:Play(0.4, 1, rnd:NextNumber(0.8, 1))
				elseif r < 0.75 then
					point:Play(0.3)
				end
				task.wait(rnd:NextNumber(7, 15))
			end
		end
	end)
end

return NpcIdle
