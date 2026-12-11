-- 공통 동작 재생 (12-11 3단계) — 대기 · 네 방향 걷기/달리기 · 뛰기/떨어짐/내려섬 · 구르기 · 맞음 · 물약 · 쓰러짐 · 앉기
--   이 게임은 캐릭터가 늘 카메라 쪽을 본다(ShoulderCamera) → 옆걸음·뒷걸음이 흔하다.
--   로블록스 기본 Animate 는 어느 쪽으로 가든 「앞으로 달리기」만 틀어서 뒷걸음이 문워크가 됐다
--   → 기본 Animate 를 끄고, 움직이는 방향(몸 기준)에 따라 앞·뒤·왼·오른 달리기를 섞어 튼다. 속도가 느리면 걷기와 섞는다.
--   내 캐릭터에만 튼다(다른 사람 화면에는 로블록스가 복제). 동작 만드는 곳: tools/anim/common.py · id: Config/Anims.common
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Anims = require(ReplicatedStorage.Shared.Config.Anims)

local Loco = {}
local player = Players.LocalPlayer
local C = Anims.common
local DIRS = { "f", "b", "l", "r" }

local char: Model? = nil
local hum: Humanoid? = nil
local root: BasePart? = nil
local animator: Animator? = nil
local tracks: { [string]: AnimationTrack } = {}
local state = "none" -- idle · move · air · sit · downed
local airAt = 0
local lastFlinch = 0
local busyUntil = 0 -- 구르기 중(다른 한 번짜리 동작을 막는다)

local function load(name: string): AnimationTrack?
	local t = tracks[name]
	if t then
		return t
	end
	local id = C[name]
	if not id or not animator then
		return nil
	end
	local a = Instance.new("Animation")
	a.AnimationId = id
	local ok, res = pcall(animator.LoadAnimation, animator, a)
	if not ok then
		return nil
	end
	tracks[name] = res
	return res
end

local function play(name: string, fade: number?, speed: number?, priority: Enum.AnimationPriority?): AnimationTrack?
	local t = load(name)
	if t then
		if priority then
			t.Priority = priority
		end
		t:Play(fade or 0.15, 1, speed or 1)
	end
	return t
end

local function stop(name: string, fade: number?)
	local t = tracks[name]
	if t and t.IsPlaying then
		t:Stop(fade or 0.2)
	end
end

local function stopMove(fade: number)
	for _, d in DIRS do
		stop("run_" .. d, fade)
		stop("walk_" .. d, fade)
	end
end

local function switch(to: string)
	local from = state
	state = to
	-- 12-11 밤 「딱딱함」: 동작 사이를 더 길게 섞는다(0.2 → 0.3초)
	if from == "idle" then
		stop("idle", 0.3)
	elseif from == "move" then
		stopMove(0.3)
	elseif from == "air" then
		stop("fall", 0.12)
		stop("jump", 0.1)
	elseif from == "sit" then
		stop("sit", 0.25)
	elseif from == "downed" then
		stop("downed", 0.35)
		stop("down", 0.2)
	end
	if to == "idle" then
		play("idle", 0.3)
	elseif to == "move" then
		for _, d in DIRS do -- 여덟 개를 같은 순간에 시작해 발 박자를 맞춘다(무게는 매 프레임 정한다)
			local r, w = play("run_" .. d, 0.22), play("walk_" .. d, 0.22)
			if r then
				r:AdjustWeight(0.001, 0)
			end
			if w then
				w:AdjustWeight(0.001, 0)
			end
		end
	elseif to == "air" then
		airAt = os.clock()
		local v = root and root.AssemblyLinearVelocity.Y or 0
		play("fall", if v > 6 then 0.3 else 0.2)
		if v > 6 then -- 뛰어오름(떨어지기 시작한 게 아니라)
			play("jump", 0.05)
		end
	elseif to == "sit" then
		play("sit", 0.3)
	elseif to == "downed" then
		play("downed", 0.4)
		play("down", 0.08, 1, Enum.AnimationPriority.Action2)
	end
	if from == "air" and (to == "idle" or to == "move") and os.clock() - airAt > 0.28 then
		play("land", 0.05)
	end
end

local function update()
	local h, r = hum, root
	if not h or not r or not h.Parent or h.Health <= 0 then
		return
	end
	local st = h:GetState()
	local v = r.AssemblyLinearVelocity
	local planar = Vector3.new(v.X, 0, v.Z)
	local speed = planar.Magnitude
	local target: string
	if h.Sit or st == Enum.HumanoidStateType.Seated then
		target = if (player:GetAttribute("DownedUntil") or 0) > Workspace:GetServerTimeNow() then "downed" else "sit"
	elseif st == Enum.HumanoidStateType.Freefall or st == Enum.HumanoidStateType.Jumping then
		target = "air"
	elseif speed > 1.5 then
		target = "move"
	else
		target = "idle"
	end
	if target ~= state then
		switch(target)
	end
	if state ~= "move" then
		return
	end
	-- 몸 기준 움직이는 방향 → 네 방향 무게. 속도 → 걷기·달리기 무게와 재생 속도(둘의 한 주기 길이를 같게 맞춰 발 박자가 어긋나지 않게)
	local loc = r.CFrame:VectorToObjectSpace(planar / speed)
	local w = { f = math.max(0, -loc.Z), b = math.max(0, loc.Z), l = math.max(0, -loc.X), r = math.max(0, loc.X) }
	local sum = w.f + w.b + w.l + w.r
	if sum < 0.01 then
		return
	end
	local k = math.clamp((speed - C.walkMax) / (C.runMin - C.walkMax), 0, 1)
	local back = 1 - 0.1 * w.b / sum -- 뒷걸음은 보폭이 짧다 → 같은 속도면 발을 조금 더 빨리 놀린다(주기를 10% 줄임)
	local pr = C.runT / math.max(speed / C.runRef, 0.35) * back
	local pw = C.walkT / math.max(speed / C.walkRef, 0.35) * back
	local period = math.clamp(pw + (pr - pw) * k, 0.3, 1.6)
	for _, d in DIRS do
		local run, walk = tracks["run_" .. d], tracks["walk_" .. d]
		local share = w[d] / sum
		if run then
			run:AdjustWeight(math.max(0.001, share * k), 0.25) -- 방향을 바꿀 때 0.25초에 걸쳐 넘어감
			run:AdjustSpeed(C.runT / period)
		end
		if walk then
			walk:AdjustWeight(math.max(0.001, share * (1 - k)), 0.25)
			walk:AdjustSpeed(C.walkT / period)
		end
	end
end

local function onCharacter(ch: Model)
	char = ch
	tracks = {}
	state = "none"
	hum = ch:WaitForChild("Humanoid", 10) :: Humanoid?
	root = ch:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not hum or not root then
		return
	end
	animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 5) :: any
	if not animator then
		return
	end
	-- 기본 Animate 끄기(늦게 붙는 경우도 잡는다) + 그게 틀어 둔 동작 멈추기
	local function kill(a: Instance)
		if a.Name == "Animate" and a:IsA("LocalScript") then
			a.Enabled = false
			if animator then
				for _, t in animator:GetPlayingAnimationTracks() do
					local an = t.Animation
					if an and an:IsDescendantOf(a) then
						t:Stop(0.1)
					end
				end
			end
		end
	end
	for _, c in ch:GetChildren() do
		kill(c)
	end
	ch.ChildAdded:Connect(kill)
	for name in C do -- 미리 싣기
		if type(C[name]) == "string" then
			load(name)
		end
	end
end

---------------------------------------------------------------- 한 번짜리 동작
-- 구르기: 가는 방향(세계 좌표)에 맞는 쪽으로
function Loco.roll(dir: Vector3?)
	local r = root
	if not r or state == "downed" then
		return
	end
	local name = "roll_b"
	if dir and dir.Magnitude > 0.01 then
		local loc = r.CFrame:VectorToObjectSpace(Vector3.new(dir.X, 0, dir.Z).Unit)
		if math.abs(loc.Z) >= math.abs(loc.X) then
			name = if loc.Z < 0 then "roll_f" else "roll_b"
		else
			name = if loc.X < 0 then "roll_l" else "roll_r"
		end
	end
	busyUntil = os.clock() + 0.5
	stop("flinch", 0.08)
	stop("potion", 0.08)
	play(name, 0.07, 1, Enum.AnimationPriority.Action2)
end

-- 맞음: 상체가 젖혀졌다 돌아온다(공격·구르기 중에는 안 튼다 — skip 이 true 면 건너뜀)
function Loco.flinch(skip: boolean?)
	local now = os.clock()
	if skip or now < busyUntil or now - lastFlinch < 0.45 or state == "downed" or state == "sit" then
		return
	end
	lastFlinch = now
	play("flinch", 0.04)
end

function Loco.potion()
	if os.clock() < busyUntil or state == "downed" or state == "sit" then
		return
	end
	play("potion", 0.1)
end

function Loco.start()
	if not C then
		return
	end
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	player.CharacterAdded:Connect(onCharacter)
	RunService.Heartbeat:Connect(update)
end

return Loco
