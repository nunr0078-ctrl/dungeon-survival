-- 공통 동작 재생 (12-11 3단계) — 대기 · 네 방향 걷기/달리기 · 뛰기/떨어짐/내려섬 · 구르기 · 맞음 · 물약 · 쓰러짐 · 앉기
--   이 게임은 캐릭터가 늘 카메라 쪽을 본다(ShoulderCamera) → 옆걸음·뒷걸음이 흔하다.
--   로블록스 기본 Animate 는 어느 쪽으로 가든 「앞으로 달리기」만 틀어서 뒷걸음이 문워크가 됐다
--   → 기본 Animate 를 끄고, 움직이는 방향(몸 기준)에 따라 앞·뒤·왼·오른 달리기를 섞어 튼다. 속도가 느리면 걷기와 섞는다.
--   내 캐릭터에만 튼다(다른 사람 화면에는 로블록스가 복제). 동작 만드는 곳: tools/anim/loco_v2.py · id: Config/Anims.common
--   12-14 새벽: 무기 든 자세(Anims.hold)를 팔에만 겹쳐 튼다 — 이동·점프·구르기는 모두 같고, 손에 든 무기 종류에 따라 드는 자세만 다르다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Anims = require(ReplicatedStorage.Shared.Config.Anims)
local BowCarry = require(ReplicatedStorage.Shared.BowCarry)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local AnimPlay = require(script.Parent.AnimPlay)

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
local detail: (number) -> ()

-- 덧붙이는 움직임(아래 detail)이 쓰는 관절
-- 관절은 Motor6D(C0) 이거나, 새 아바타 관절이면 AnimationConstraint(Attachment0 의 CFrame) — 둘 다 「부모 쪽 붙는 자리」를 돌린다
local base: { [Instance]: CFrame } = {}
local motors: { root: Instance?, waist: Instance?, neck: Instance?, lshoulder: Instance? } = {}
local lastYaw, lastSpeed = nil :: number?, 0
local lean = { run = 0, roll = 0, pitch = 0, headYaw = 0, headPitch = 0, waistYaw = 0, aimPitch = 0, bowP = 0, bowY = 0 }

local function seat(j: Instance?): Instance?
	if not j then
		return nil
	end
	if j:IsA("Motor6D") then
		return j
	end
	if j:IsA("AnimationConstraint") then
		return (j :: any).Attachment0
	end
	return nil
end

local function seatGet(x: Instance): CFrame
	return if x:IsA("Motor6D") then (x :: Motor6D).C0 else (x :: Attachment).CFrame
end

local function seatSet(x: Instance?, rot: CFrame)
	if x and base[x] then
		if x:IsA("Motor6D") then
			(x :: Motor6D).C0 = base[x] * rot
		else
			(x :: Attachment).CFrame = base[x] * rot
		end
	end
end

local function grabMotors(ch: Model)
	base = {}
	local lt = ch:FindFirstChild("LowerTorso")
	local ut = ch:FindFirstChild("UpperTorso")
	local hd = ch:FindFirstChild("Head")
	motors.root = seat(lt and lt:FindFirstChild("Root"))
	motors.waist = seat(ut and ut:FindFirstChild("Waist"))
	motors.neck = seat(hd and hd:FindFirstChild("Neck"))
	local lua = ch:FindFirstChild("LeftUpperArm")
	motors.lshoulder = seat(lua and lua:FindFirstChild("LeftShoulder"))
	for _, m in { motors.root, motors.waist, motors.neck, motors.lshoulder } do
		if m then
			base[m] = seatGet(m)
		end
	end
end

local function ease(cur: number, want: number, rate: number, dt: number): number
	return cur + (want - cur) * (1 - math.exp(-rate * dt))
end


-- 12-14 직업마다 이동 동작(궁수 = 활 든 대기·걷기·달리기, 믹사모 Pro Longbow Pack) — 없으면 공통 동작
local LOCO_NAMES = { "idle", "walk_f", "walk_b", "walk_l", "walk_r", "run_f", "run_b", "run_l", "run_r", "sprint_f" }
local function jobSet(): { [string]: any }?
	-- 12-16 /pack 이름: 로블록스 공식 팩을 입혀 본다(앞으로 걷기·달리기·대기·점프·낙하만 바뀜)
	local pk = Anims.packs and Anims.packs[player:GetAttribute("LocoPack") or ""]
	if pk then
		return pk
	end
	local J = Anims.jobLoco
	return J and J[player:GetAttribute("Job") or ""] or nil
end
-- 질주(Ctrl) 동작 빠르기 배수·앞 숙임(라디안) — 12-16 사용자 「평소 움직임은 그대로, 달릴 때만 2번(엘더 빠르게 + 앞숙임)」. 개발 비교용으로 플레이어 속성 DevRunRate·DevRunLean 이 있으면 그 값
local function runRateMul(): number
	local v = player:GetAttribute("DevRunRate")
	return if typeof(v) == "number" then v else (C.runRateMul or 1)
end
local function runLean(): number
	local v = player:GetAttribute("DevRunLean")
	return if typeof(v) == "number" then v else (C.runLean or 0)
end
local function refOf(name: string): number?
	local J = jobSet()
	return (J and J.ref and J.ref[name]) or C.ref[name]
end

local function load(name: string): AnimationTrack?
	local t = tracks[name]
	if t then
		return t
	end
	local J = jobSet()
	local id = (J and J[name]) or C[name]
	if not id or not animator then
		return nil
	end
	local a = Instance.new("Animation")
	a.AnimationId = id
	local ok, res = pcall(animator.LoadAnimation, animator, a)
	if not ok then
		return nil
	end
	-- 12-16 로블록스 기본 동작은 구워진 우선순위가 제각각(Core 등)이라 여기서 맞춘다: 대기 < 이동. 그래야 대기와 걷기·달리기가 무게로 섞이고 무기 자세(Action)가 위에 온다
	if name == "idle" then
		res.Priority = Enum.AnimationPriority.Idle
	elseif string.sub(name, 1, 4) == "run_" or string.sub(name, 1, 5) == "walk_" or name == "sprint_f" or name == "jump" or name == "fall" or name == "land" then
		res.Priority = Enum.AnimationPriority.Movement
	end
	tracks[name] = res
	return res
end

local playId: { [string]: number } = {}
local END_FADE = 0.16 -- 한 번짜리 동작이 끝날 때 툭 끊기지 않게 끝나기 조금 전부터 흐리며 빠진다(12-12 「버벅거림」)

local function play(name: string, fade: number?, speed: number?, priority: Enum.AnimationPriority?): AnimationTrack?
	local t = load(name)
	if t then
		if priority then
			t.Priority = priority
		end
		local sp = speed or 1
		t:Play(fade or 0.15, 1, sp)
		playId[name] = (playId[name] or 0) + 1
		local my = playId[name]
		if not t.Looped and t.Length > 0 then
			task.delay(math.max(0.05, t.Length / sp - END_FADE), function()
				if playId[name] == my and t.IsPlaying then
					t:Stop(END_FADE)
				end
			end)
		end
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
	stop("sprint_f", fade)
end

---------------------------------------------------------------- 무기 든 자세(12-14 새벽, 사용자 「무기마다 드는 자세를 다르게」)
-- 팔만 덮는 반복 동작(우선순위 Action). 공격·스킬·구르기·맞음(Action2)이 그 위를 덮고, 끝나면 다시 이 자세로 돌아온다
--   오른팔 = HeldWeapon 의 Kind(Anims.holdFor) · 왼팔 = HeldShield 가 있으면 방패 자세 · 앉음·쓰러짐 땐 끔
local moveAmt = 0 -- 0 = 서 있음, 1 = 움직임(부드럽게 변함)
local holdTracks: { [string]: AnimationTrack } = {}
local curHold: { main: string?, off: string? } = { main = nil, off = nil }

local function holdTrack(key: string): AnimationTrack?
	local t = holdTracks[key]
	if t then
		return t
	end
	local id = Anims.hold and Anims.hold[key]
	if not id or not animator then
		return nil
	end
	local a = Instance.new("Animation")
	a.AnimationId = id
	local ok, res = pcall(animator.LoadAnimation, animator, a)
	if not ok or not res then
		return nil
	end
	res.Priority = Enum.AnimationPriority.Action
	res.Looped = true
	holdTracks[key] = res
	return res
end

local function setHold(slot: "main" | "off", key: string?)
	if curHold[slot] == key then
		return
	end
	local old = curHold[slot]
	if old then
		local t = holdTracks[old]
		if t and t.IsPlaying then
			t:Stop(0.25)
		end
	end
	curHold[slot] = nil
	if key then
		local t = holdTrack(key)
		if not t then
			return -- 아직 못 실었으면 다음 프레임에 다시
		end
		t:Play(0.25, 1, 1)
		curHold[slot] = key
	end
end

local function updateHolds()
	local ch = char
	local main, off = nil, nil
	if ch and state ~= "sit" and state ~= "downed" and state ~= "none" then
		local w = ch:FindFirstChild("HeldWeapon")
		local kind = w and w:GetAttribute("Kind")
		main = if typeof(kind) == "string" and Anims.holdFor then Anims.holdFor[kind] else nil
		if not main and ch:FindFirstChild("HeldShieldR") then
			main = "shieldR" -- 12-16 방패 둘: 오른팔도 방패 자세(왼팔 것을 뒤집은 것)
		end
		off = if ch:FindFirstChild("HeldShield") then "shield" elseif ch:FindFirstChild("HeldOffhand") then "offL" else nil -- offL = 왼손 무기(쌍수)
	end
	setHold("main", main)
	setHold("off", off)
	-- 12-16 움직일 땐 자세 세기를 낮춰 아래 달리기의 팔 흔들림이 비치게(팔이 얼어붙어 「레고」 같던 것) — 서 있으면 1
	local w = 1 - (1 - (C.holdMoveWeight or 1)) * (if state == "ground" then moveAmt else 0)
	for _, key in { curHold.main, curHold.off } do
		local t = key and holdTracks[key]
		if t and t.IsPlaying then
			t:AdjustWeight(w, 0.15)
		end
	end
end

-- 12-12 「동작 사이 버벅거림」: 대기·걷기·달리기를 상태로 나눠 껐다 켜면 그때마다 동작이 처음(0프레임)부터 다시 시작해 툭 튀었다
--   → 땅 위에 있는 동안엔 아홉 개(대기 + 네 방향 걷기·달리기)를 계속 틀어 두고 무게만 부드럽게 바꾼다(블렌드 트리 방식)
local groundOn = false
local sprintAmt = 0 -- 0 = 보통 달리기, 1 = 전력 질주(서버가 달리기를 켜 둔 동안 — 속성 Sprinting)
local lastDir = { f = 1, b = 0, l = 0, r = 0 }
local freefallSince: number? = nil

local function groundStart(fade: number)
	if groundOn then
		return
	end
	groundOn = true
	local idle = load("idle")
	if idle and not idle.IsPlaying then
		idle:Play(fade, math.max(0.001, 1 - moveAmt), 1)
	end
	for _, d in DIRS do
		for _, kind in { "run_", "walk_" } do
			local t = load(kind .. d)
			if t and not t.IsPlaying then
				t:Play(fade, 0.001, 1)
			end
		end
	end
	local sp = load("sprint_f") -- 12-14 전력 질주(Ctrl) — 앞으로 달릴 때만 섞임
	if sp and not sp.IsPlaying then
		sp:Play(fade, 0.001, 1)
	end
end

local function groundStop(fade: number)
	groundOn = false
	stop("idle", fade)
	stopMove(fade)
end

local function switch(to: string)
	local from = state
	state = to
	if from == "ground" then
		groundStop(if to == "air" then 0.15 else 0.25)
	elseif from == "air" then
		stop("fall", 0.15)
		stop("jump", 0.12)
	elseif from == "sit" then
		stop("sit", 0.25)
	elseif from == "downed" then
		stop("downed", 0.35)
		stop("down", 0.2)
	end
	if to == "ground" then
		groundStart(if from == "air" then 0.12 else 0.3)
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
	if from == "air" and to == "ground" and os.clock() - airAt > 0.28 then
		play("land", 0.05)
	end
end

local lastUpdate = os.clock()
local function update()
	local h, r = hum, root
	if not h or not r or not h.Parent or h.Health <= 0 then
		return
	end
	local now = os.clock()
	local dt = math.min(now - lastUpdate, 0.1)
	lastUpdate = now
	local st = h:GetState()
	local v = r.AssemblyLinearVelocity
	local planar = Vector3.new(v.X, 0, v.Z)
	local speed = planar.Magnitude
	-- 울퉁불퉁한 돌바닥에서 잠깐 뜨는 것(0.15초 미만)은 「공중」으로 치지 않는다 — 예전엔 그때마다 떨어지는 동작이 번쩍 끼어 버벅거렸다
	if st == Enum.HumanoidStateType.Freefall then
		freefallSince = freefallSince or now
	else
		freefallSince = nil
	end
	local target: string
	if h.Sit or st == Enum.HumanoidStateType.Seated then
		target = if (player:GetAttribute("DownedUntil") or 0) > Workspace:GetServerTimeNow() then "downed" else "sit"
	elseif st == Enum.HumanoidStateType.Jumping or (freefallSince and (now - freefallSince > 0.15 or v.Y < -12)) then
		target = "air"
	elseif state == "air" and st == Enum.HumanoidStateType.Freefall then
		target = "air"
	else
		target = "ground"
	end
	if target ~= state then
		switch(target)
	end
	updateHolds()
	if state ~= "ground" then
		return
	end
	-- 서 있음 ↔ 움직임: 속도로 부드럽게(0.6~3칸/초 사이에서 섞임)
	local want = math.clamp((speed - 0.6) / 2.4, 0, 1)
	local rate = 12
	if h.MoveDirection.Magnitude < 0.1 and os.clock() > busyUntil then
		-- 손을 뗐으면(입력 없음) 남은 미끄러짐 속도와 상관없이 바로 대기로 — 예전엔 멈추는 0.5초 동안 걷기 동작이 끼어 「종종걸음」처럼 버벅였다
		want, rate = 0, 14
	end
	moveAmt += (want - moveAmt) * (1 - math.exp(-rate * dt))
	-- 몸 기준 방향 → 네 방향 무게(거의 멈췄으면 마지막 방향 유지)
	if speed > 3 then -- 느릴 땐 방향이 흔들려 걷기 네 방향이 뒤섞였다 → 3칸/초 넘을 때만 방향을 갱신
		local loc = r.CFrame:VectorToObjectSpace(planar / speed)
		local w = { f = math.max(0, -loc.Z), b = math.max(0, loc.Z), l = math.max(0, -loc.X), r = math.max(0, loc.X) }
		local sum = w.f + w.b + w.l + w.r
		if sum > 0.01 then
			local a = 1 - math.exp(-10 * dt)
			for _, d in DIRS do
				lastDir[d] += (w[d] / sum - lastDir[d]) * a
			end
		end
	end
	local k = math.clamp((speed - C.walkMax) / (C.runMin - C.walkMax), 0, 1)
	local idle = tracks.idle
	if idle then
		idle:AdjustWeight(math.max(0.001, 1 - moveAmt), 0.1)
	end
	-- 12-14 사용자 「걷기·뛰기 차이를 둬야지」: 보통 이동 = 꼿꼿한 달리기 · Ctrl 전력 질주 = 몸을 숙이고 보폭 큰 질주(앞으로 갈 때)
	local sprintTr = tracks.sprint_f
	sprintAmt += (((if player:GetAttribute("Sprinting") == true and sprintTr then 1 else 0)) - sprintAmt) * (1 - math.exp(-8 * dt))
	for _, d in DIRS do
		local run, walk = tracks["run_" .. d], tracks["walk_" .. d]
		local share = lastDir[d]
		if run then
			local runShare = if d == "f" then 1 - sprintAmt else 1
			run:AdjustWeight(math.max(0.001, moveAmt * share * k * runShare), 0.1)
			run:AdjustSpeed(math.clamp(speed / (refOf("run_" .. d) or C.runRef), C.rateMin, C.rateMax))
		end
		if d == "f" and sprintTr then
			sprintTr:AdjustWeight(math.max(0.001, moveAmt * share * k * sprintAmt), 0.1)
			sprintTr:AdjustSpeed(math.clamp(speed / (refOf("sprint_f") or 10) * runRateMul(), C.rateMin, C.sprintRateMax or C.rateMax)) -- 12-16 사용자: 달릴 때(질주)만 엘더를 빠르게 + 앞숙임
		end
		if walk then
			walk:AdjustWeight(math.max(0.001, moveAmt * share * (1 - k)), 0.1)
			walk:AdjustSpeed(math.clamp(speed / (refOf("walk_" .. d) or C.walkRef), C.rateMin, C.rateMax))
		end
	end
end

local function onCharacter(ch: Model)
	char = ch
	tracks = {}
	holdTracks = {}
	curHold = { main = nil, off = nil }
	state = "none"
	groundOn = false
	moveAmt = 0
	freefallSince = nil
	hum = ch:WaitForChild("Humanoid", 10) :: Humanoid?
	root = ch:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not hum or not root then
		return
	end
	animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 5) :: any
	grabMotors(ch)
	lastYaw = nil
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
-- 회피(12-16 사용자 「앞구르기 · 왼쪽·오른쪽으로 피하기 · 뒤구르기. 캐릭터가 돌아버리지 말고」):
--   몸은 보던 쪽 그대로 두고, 가는 방향(몸 기준)에 맞는 동작을 튼다 — 앞 = 앞구르기 · 옆 = 옆 회피 · 뒤 = 뒤구르기
--   방향키를 안 누르고 있었으면(서버가 뒤쪽으로 보냄) 뒤로 깡충 물러나기. dur = 실제로 미끄러지는 시간
local ROLLS = { "roll_f", "roll_b", "roll_l", "roll_r", "backstep" }
local rollToken = 0
function Loco.roll(dir: Vector3?, dur: number?)
	local r, h = root, hum
	if not r or not h or state == "downed" then
		return
	end
	local moving = h.MoveDirection.Magnitude > 0.1
	local name = "backstep"
	if dir and dir.Magnitude > 0.01 and moving then
		-- 방향은 카메라 기준으로 본다(에임을 풀어 둔 땐 몸이 가는 쪽으로 돌아 있어 몸 기준으론 늘 「앞」이 된다)
		--   → 구르는 동안 몸을 카메라 앞쪽으로 고정하고, 왼쪽 키면 왼쪽 회피 · 뒤 키면 뒤구르기
		local cam = Workspace.CurrentCamera
		local cf = cam and cam.CFrame.LookVector or r.CFrame.LookVector
		local fwd = Vector3.new(cf.X, 0, cf.Z)
		fwd = if fwd.Magnitude > 0.01 then fwd.Unit else r.CFrame.LookVector
		local right = Vector3.new(-fwd.Z, 0, fwd.X)
		local d = Vector3.new(dir.X, 0, dir.Z).Unit
		local fx, rx = d:Dot(fwd), d:Dot(right)
		if math.abs(rx) > math.abs(fx) then
			name = if rx < 0 then "roll_l" else "roll_r"
		else
			name = if fx > 0 then "roll_f" else "roll_b"
		end
		ShoulderCamera.faceDir(fwd, (dur or 0.35) + 0.15)
	end
	if not C[name] then
		name = "roll_f"
	end
	rollToken += 1
	busyUntil = os.clock() + 0.45
	stop("flinch", 0.08)
	stop("potion", 0.08)
	for _, n in ROLLS do
		stop(n, 0.05)
	end
	play(name, 0.06, 1, Enum.AnimationPriority.Action2)
end

-- 지금 구르는 중인가(12-12: 구르는 동안엔 평타·스킬을 보내지 않음 — 서버도 막음)
function Loco.rolling(): boolean
	return os.clock() < busyUntil
end

-- 구르기가 끝나기까지 남은 초
function Loco.rollLeft(): number
	return math.max(0, busyUntil - os.clock())
end

-- 공격·스킬을 시작하면 구르기 동작을 바로 끊는다(예전엔 구르기(우선순위 높음)가 0.7초 동안 공격 동작을 덮어 「씹혔다」)
local function cancelRoll()
	if os.clock() < busyUntil + 0.4 then
		for _, n in ROLLS do
			stop(n, 0.08)
		end
		busyUntil = 0
	end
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
	play("potion", 0.1, 1, Enum.AnimationPriority.Action2) -- 무기 든 자세(Action)보다 위
end

---------------------------------------------------------------- 덧붙이는 움직임(12-11 밤 2차 「딱딱하다·로봇 같다」)
-- 애니메이션 위에 관절을 조금 더 돌린다(Motor6D.C0). 내 화면에서만.
--   · 도는 쪽으로 몸이 기울고(오토바이처럼), 갑자기 출발하면 앞으로, 멈추면 뒤로 살짝 젖혀진다
--   · 몸이 가는 쪽을 보고 있어도 고개·허리는 조준(카메라) 쪽을 따라 돈다(고개 최대 55°, 허리 25°)
detail = function(dt: number)
	local r, h = root, hum
	if not r or not h or not r.Parent or h.Health <= 0 or not motors.root or not base[motors.root] then
		return
	end
	dt = math.min(dt, 0.1)
	local lv = r.CFrame.LookVector
	local yaw = math.atan2(-lv.X, -lv.Z)
	local v = r.AssemblyLinearVelocity
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	local turn = 0
	if lastYaw then
		turn = ((yaw - lastYaw + math.pi) % (2 * math.pi) - math.pi) / dt -- 초당 몇 라디안 도는지
	end
	local accel = (speed - lastSpeed) / dt
	lastYaw, lastSpeed = yaw, speed
	local onGround = state == "ground"
	local fast = math.clamp(speed / 16, 0, 1.3)
	local wantRoll = if onGround then math.clamp(turn * 0.035 * fast, -0.13, 0.13) else 0
	local wantPitch = if onGround and os.clock() > busyUntil then math.clamp(-accel * 0.004, -0.08, 0.1) else 0
	-- 12-16 사용자 「움직일 때 너무 잔잔하게 깡패처럼 걷는다」: 달릴 때 앞으로 숙여 내달리는 느낌(속도 4→14 칸/초에서 0→runLean)
	--   몸 전체(뿌리) 40% + 허리 60%로 나눠 숙이고, 고개는 반쯤 들어 앞을 본다
	local wantRun = if onGround and os.clock() > busyUntil then runLean() * sprintAmt * math.clamp((speed - 4) / 10, 0, 1) else 0 -- 질주(Ctrl)일 때만
	lean.run = ease(lean.run or 0, wantRun, 6, dt)
	lean.roll = ease(lean.roll, wantRoll, 8, dt)
	lean.pitch = ease(lean.pitch, wantPitch, 6, dt)
	-- 고개·허리: 카메라가 보는 쪽(몸 기준)
	local cam = Workspace.CurrentCamera
	local hy, hp, wy = 0, 0, 0
	if cam and os.clock() > busyUntil and state ~= "downed" and state ~= "sit" then
		local loc = r.CFrame:VectorToObjectSpace(cam.CFrame.LookVector)
		local ay = math.atan2(-loc.X, -loc.Z)
		if math.abs(ay) < math.rad(150) then -- 카메라가 거의 정면(캐릭터 얼굴 쪽)이면 안 돌림
			hy = math.clamp(ay, -math.rad(55), math.rad(55))
			wy = math.clamp(ay * 0.35, -math.rad(25), math.rad(25))
			hp = math.clamp(math.asin(math.clamp(loc.Y, -1, 1)) * 0.6, -math.rad(30), math.rad(25))
		end
	end
	-- 12-14 궁수 「위·아래를 봐도 활이 늘 같은 각도」 → 조준점 높이만큼 윗몸을 굽혀 왼팔·활이 그쪽을 겨눈다
	--   (믹사모 궁수 자세는 가슴이 옆을 보고 왼팔이 앞을 겨눔 → 몸 기준 오른쪽 축으로 허리를 돌리면 활이 위아래로)
	--   에임 고정이면 늘(화면 가운데), 풀렸으면 치는 동안만(마우스 포인터). 그만큼 고개를 덜 숙인다
	-- 12-14 2차(사용자 「애매하게 숙인 자세」「활이 고정 — 위치에 따라 미묘하게 움직여야」):
	--   가운데 ±8° 는 안 굽힘(카메라가 살짝 내려다보는 것만으로 늘 숙여 있었음) · 치거나 에임 고정이면 다 따라가고,
	--   풀린 채 그냥 있을 땐 포인터 쪽을 은근히(35%) 따라봄
	local aimWant = 0
	-- 12-14 새벽: 활을 등에 멘 동안은 겨누지 않는다(손에 들었을 때만 — BowCarry)
	local isArcher = (player:GetAttribute("Job") or "") == "Archer" and char ~= nil and BowCarry.aiming(char) -- 12-17: 내려 든 때는 안 겨눔
	if isArcher and state ~= "downed" and state ~= "sit" then
		local full = ShoulderCamera.shooting() or ShoulderCamera.aimLocked()
		local ap = if full then ShoulderCamera.aimPoint() else ShoulderCamera.lookPoint(40)
		if ap then
			local d = ap - (r.Position + Vector3.new(0, 1.3, 0))
			local a = math.atan2(d.Y, Vector3.new(d.X, 0, d.Z).Magnitude)
			local dz = math.rad(8)
			a = if a > dz then a - dz elseif a < -dz then a + dz else 0
			aimWant = math.clamp(a * (if full then 1 else 0.35), -math.rad(50), math.rad(46))
			-- 풀린 채 그냥 있을 때: 허리도 포인터 좌우 쪽을 조금(카메라 대신)
			if not full and math.abs(wy) < math.rad(40) then
				local loc = r.CFrame:VectorToObjectSpace(Vector3.new(d.X, 0, d.Z).Unit)
				local py = math.atan2(-loc.X, -loc.Z)
				if math.abs(py) < math.rad(120) then
					wy = math.clamp(py * 0.3, -math.rad(22), math.rad(22))
				end
			end
		end
	end
	lean.aimPitch = ease(lean.aimPitch, aimWant, 12, dt)
	-- 활 든 팔이 살아 있게: 숨쉬기(아주 작게) + 몸을 돌릴 때 활이 반 박자 늦게 따라옴 + 움직일 때 출렁임
	local tnow = os.clock()
	local swayP = math.sin(tnow * 1.9) * math.rad(1.1) + math.sin(tnow * 7.3) * math.rad(0.6) * math.clamp(speed / 15, 0, 1.3)
	local swayY = math.clamp(-turn * 0.045, -math.rad(9), math.rad(9))
	lean.bowP = ease(lean.bowP, if isArcher then swayP else 0, 10, dt)
	lean.bowY = ease(lean.bowY, if isArcher then swayY else 0, 6, dt)
	lean.headYaw = ease(lean.headYaw, hy - wy, 7, dt)
	lean.waistYaw = ease(lean.waistYaw, wy, 6, dt)
	lean.headPitch = ease(lean.headPitch, math.clamp(hp - lean.aimPitch, -math.rad(30), math.rad(25)), 7, dt)
	local runL = lean.run or 0
	seatSet(motors.root, CFrame.Angles(lean.pitch - runL * 0.4, 0, lean.roll))
	local waistRot = CFrame.Angles(0, lean.waistYaw, 0)
	local lt = char and char:FindFirstChild("LowerTorso")
	local wp = lean.aimPitch - runL * 0.6
	if math.abs(wp) > 0.002 and lt and lt:IsA("BasePart") then
		local axis = lt.CFrame:VectorToObjectSpace(r.CFrame.RightVector)
		waistRot = CFrame.fromAxisAngle(axis, wp) * waistRot
	end
	seatSet(motors.waist, waistRot)
	seatSet(motors.neck, CFrame.Angles(lean.headPitch + runL * 0.5, lean.headYaw, 0))
	if motors.lshoulder then
		seatSet(motors.lshoulder, CFrame.Angles(lean.bowP, lean.bowY, 0))
	end
end

-- 직업이 바뀌면(전직·/setjob) 이동 동작을 그 직업 것으로 다시 싣는다
local function onJobChanged()
	for _, n in LOCO_NAMES do
		local t = tracks[n]
		if t then
			t:Stop(0.25)
			tracks[n] = nil
		end
	end
	for _, n in { "jump", "fall" } do
		local t = tracks[n]
		if t then
			t:Stop(0.1)
			tracks[n] = nil
		end
	end
	if state == "ground" then
		groundOn = false
		groundStart(0.25)
	end
end

function Loco.start()
	if not C then
		return
	end
	player:GetAttributeChangedSignal("Job"):Connect(onJobChanged)
	player:GetAttributeChangedSignal("LocoPack"):Connect(onJobChanged)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	player.CharacterAdded:Connect(onCharacter)
	RunService.Heartbeat:Connect(update)
	AnimPlay.beforeAction = cancelRoll
	RunService:BindToRenderStep("LocoDetail", Enum.RenderPriority.Character.Value + 1, detail)
	-- 12-17 손에 든 활: 팔이 처지면 활을 세로로 내려 들게(모든 궁수 — 내 화면에서만 그림)
	RunService:BindToRenderStep("BowAlign", Enum.RenderPriority.Character.Value + 2, function()
		for _, pl in Players:GetPlayers() do
			local c = pl.Character
			if c and c:FindFirstChild("HeldWeapon") then
				BowCarry.align(c)
			end
		end
	end)
end

return Loco
