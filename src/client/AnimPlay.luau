-- 전투 애니메이션 재생 (12-11)
--   서버가 인정한 공격(이벤트)에 맞춰 내 캐릭터에 튼다 → 다른 사람 화면에는 로블록스가 알아서 복제해 준다
--   타격 표시(Hit 마커) 시점에 onHit 을 부른다 = 이펙트·소리·흔들림이 칼이 닿는 순간에 맞음 (VFX_GUIDE §2 7번)
--   12-11 밤: 무기 잔상(trail) · 타격 정지(hitStop) 추가 — 「좀 더 화려하고 역동적」
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Anims = require(ReplicatedStorage.Shared.Config.Anims)
local VfxAssets = require(ReplicatedStorage.Shared.Config.VfxAssets)
local WeaponMarks = require(ReplicatedStorage.Shared.WeaponMarks)
local Kit = require(script.Parent.VfxKit)

local AnimPlay = {}
local player = Players.LocalPlayer
local tracks: { [string]: AnimationTrack } = {}
local owner: Model? = nil
local playing: { AnimationTrack } = {}
local playSpeed = 1
local stopToken = 0

local function humanoid(): Humanoid?
	local ch = player.Character
	return ch and ch:FindFirstChildOfClass("Humanoid")
end

local function track(id: string): AnimationTrack?
	local ch = player.Character
	local hum = humanoid()
	if not ch or not hum then
		return nil
	end
	if owner ~= ch then -- 캐릭터가 새로 생기면 다시 싣는다
		owner = ch
		tracks = {}
		playing = {}
	end
	local t = tracks[id]
	if not t then
		local animator = hum:FindFirstChildOfClass("Animator")
		if not animator then
			return nil
		end
		local a = Instance.new("Animation")
		a.AnimationId = id
		local ok, res = pcall(animator.LoadAnimation, animator, a)
		if not ok then
			return nil
		end
		t = res
		-- 12-14 새벽: 무기 든 자세(Anims.hold, 우선순위 Action)가 팔을 늘 잡고 있으므로 공격·스킬은 한 단계 위(Action2)에서 덮는다
		t.Priority = Enum.AnimationPriority.Action2
		tracks[id] = t
	end
	return t
end

-- 한 번짜리 동작이 끝에서 툭 끊기지 않게(12-12 「버벅거림」): 끝나기 0.14초 전부터 흐리며 빠져 다음 동작(달리기·대기)으로 넘어간다
local function fadeOutAtEnd(t: AnimationTrack, speed: number)
	if t.Looped or t.Length <= 0 then
		return
	end
	task.spawn(function()
		-- 재생 위치를 보며 기다린다(타격 정지로 잠깐 느려져도 맞게) — 다른 동작으로 바뀌었으면 손대지 않음
		while t.IsPlaying and table.find(playing, t) do
			local left = (t.Length - t.TimePosition) / math.max(math.abs(t.Speed), 0.05)
			if left <= 0.14 then
				t:Stop(0.14)
				return
			end
			task.wait()
		end
	end)
end

-- 공격·스킬 동작을 틀기 직전에 부른다(Locomotion 이 구르기를 끊으려고 채워 둠)
AnimPlay.beforeAction = nil :: (() -> ())?

-- 스킬 동작을 내 캐릭터에 튼다. o.loopFor = 반복 동작을 이만큼(초) 틀고 멈춤
function AnimPlay.skill(id: string, o: { loopFor: number?, speed: number?, fade: number? }?): AnimationTrack?
	-- 12-16 무기마다 스킬 동작이 따로 있으면 그것(예: W_Whirl_spear) — 오른손 무기 종류로 고른다
	local hum0 = humanoid()
	local held = hum0 and hum0.Parent and hum0.Parent:FindFirstChild("HeldWeapon")
	local kind = held and held:GetAttribute("Kind")
	-- 12-18 방패를 들었으면(드는 방식 ws) 방패 든 판(_s)이 있으면 그것: 무기별 방패 판 → 무기별 → 방패 판 → 기본
	local shield = hum0 and hum0.Parent and hum0.Parent:GetAttribute("Grip") == "ws"
	local k = if typeof(kind) == "string" then kind else nil
	-- 12-19 쌍수(양손에 무기)면 쌍수판(_d)이 있으면 그것 — 무기 종류와 상관없이 두 팔을 다 씀
	local dual = hum0 and hum0.Parent and hum0.Parent:GetAttribute("Grip") == "dual"
	local a = (k and shield and Anims.skill[id .. "_" .. k .. "_s"])
		or (dual and Anims.skill[id .. "_d"])
		or (k and Anims.skill[id .. "_" .. k])
		or (shield and Anims.skill[id .. "_s"])
		or Anims.skill[id]
	if not a or not humanoid() then
		return nil
	end
	local t = track(a.id)
	if not t or t.Length <= 0 then
		return nil
	end
	if AnimPlay.beforeAction then
		AnimPlay.beforeAction()
	end
	stopToken += 1
	local my = stopToken
	for _, p in playing do
		p:Stop(0.07)
	end
	playing = { t }
	playSpeed = (o and o.speed) or a.wind or 1
	t:Play((o and o.fade) or 0.07, 1, playSpeed)
	if a.wind and not (o and o.speed) then -- 준비 동작은 느리게, 타격 순간부터 빠르게 마무리
		task.delay(a.at / a.wind, function()
			if stopToken == my and t.IsPlaying then
				playSpeed = Anims.AFTER
				t:AdjustSpeed(Anims.AFTER)
			end
		end)
	end
	if not (o and o.loopFor) then
		fadeOutAtEnd(t, playSpeed)
	end
	if o and o.loopFor then
		task.delay(o.loopFor, function()
			if stopToken == my and t.IsPlaying then
				t:Stop(0.18)
			end
		end)
	end
	return t
end

-- 지금 공격 동작을 트는 중인가(맞는 동작이 공격을 덮지 않게)
function AnimPlay.attacking(): boolean
	for _, t in playing do
		if t.IsPlaying then
			return true
		end
	end
	return false
end

-- 미리 실어 두기(처음 칠 때 늦게 나오지 않게)
function AnimPlay.preload(job: string)
	for _, id in Anims.ids(job) do
		track(id)
	end
end

-- 그 직업 n 번째 기본 공격의 표 항목(없으면 nil)
function AnimPlay.entry(job: string, n: number?, kind: string?, grip: string?, kindL: string?)
	local set = Anims.setFor(job, kind, grip, kindL) -- 12-16 무기마다 · 드는 방식마다(두 손·쌍수·방패·방패로 치기)
	return set and n and set[n] or nil
end

-- 이번 공격의 재생 속도(공격 간격이 짧으면 빨리)
function AnimPlay.speedFor(gap: number?, job: string?): number
	local hi = (job and Anims.RATE_MAX and Anims.RATE_MAX[job]) or 2.2 -- 12-13 밤: 도적은 동작을 제 속도로 짜 두어 거의 안 빠르게(쪼그라듦 방지)
	return math.clamp(Anims.BASE_INTERVAL / math.max(gap or Anims.BASE_INTERVAL, 0.05), 0.85, hi)
end

-- 내 캐릭터에 기본 공격 동작을 튼다. gap = 이번 공격 간격(초). 틀었으면 true
function AnimPlay.basic(job: string, n: number, gap: number?, onHit: (() -> ())?, kind: string?, grip: string?, kindL: string?): boolean
	local a = AnimPlay.entry(job, n, kind, grip, kindL)
	local hum = humanoid()
	if not a or not hum then
		return false
	end
	local up = track(a.up) -- 드는 방식에 맞는 윗몸은 Anims.setFor 가 이미 골라 둠(방패 든 판 upS · 뒤집은 판 upM)
	if not up or up.Length <= 0 then -- 아직 못 받았으면 이번엔 동작 없이
		return false
	end
	local speed = AnimPlay.speedFor(gap, job)
	if AnimPlay.beforeAction then
		AnimPlay.beforeAction()
	end
	stopToken += 1
	for _, t in playing do
		t:Stop(0.07)
	end
	playing = { up }
	playSpeed = speed
	up:Play(0.07, 1, speed) -- 0.07초 섞여 들어감 = 앞 동작의 끝 자세에서 이번 준비 자세로 넘어가는 시간
	fadeOutAtEnd(up, speed)
	local standing = hum.MoveDirection.Magnitude < 0.1 and hum.FloorMaterial ~= Enum.Material.Air
	if a.legs and (standing or a.legsAlways) then
		local legs = track(a.legs)
		if legs and legs.Length > 0 then
			legs:Play(0.07, 1, speed)
			fadeOutAtEnd(legs, speed)
			table.insert(playing, legs)
		end
	end
	if onHit then
		local fired = false
		local conn: RBXScriptConnection? = nil
		local function fire()
			if not fired then
				fired = true
				if conn then
					conn:Disconnect()
				end
				onHit()
			end
		end
		conn = up:GetMarkerReachedSignal("Hit"):Connect(fire)
		task.delay(a.hit / speed + 0.06, fire) -- 마커를 놓쳐도 이펙트는 나오게
	end
	return true
end

-- 궁수 꾹 누르기(12-23): 3타 동작(귀까지 당겨 버티다 놓음)을 놓기 직전에서 멈춰 두었다가, 놓으면 이어서 튼다
local holding: AnimationTrack? = nil
function AnimPlay.drawHold(job: string, kind: string?): boolean
	local a = AnimPlay.entry(job, 3, kind)
	local hum = humanoid()
	local up = a and track(a.up)
	if not a or not hum or not up or up.Length <= 0 then
		return false
	end
	if AnimPlay.beforeAction then
		AnimPlay.beforeAction()
	end
	stopToken += 1
	for _, t in playing do
		t:Stop(0.1)
	end
	playing = { up }
	playSpeed = 1
	holding = up
	up:Play(0.1, 1, 1)
	local legs = nil
	if hum.MoveDirection.Magnitude < 0.1 and hum.FloorMaterial ~= Enum.Material.Air then
		legs = track(a.legs)
		if legs and legs.Length > 0 then
			legs:Play(0.1, 1, 1)
			table.insert(playing, legs)
		else
			legs = nil
		end
	end
	local stopAt = math.max(a.hit - 0.03, 0.05)
	task.spawn(function()
		local frozen = false
		while holding == up and up.IsPlaying do
			if not frozen and up.TimePosition >= stopAt then
				frozen = true
				up:AdjustSpeed(0)
				if legs then
					legs:AdjustSpeed(0)
				end
			end
			if legs and hum.MoveDirection.Magnitude > 0.1 then -- 당긴 채 걷기 시작하면 다리는 걷는 동작으로
				legs:Stop(0.15)
				legs = nil
			end
			task.wait()
		end
	end)
	return true
end
-- fire = 쏨(반동까지 이어 감) · false = 그만둠
function AnimPlay.drawEnd(fire: boolean)
	local up = holding
	holding = nil
	if not up or not up.IsPlaying or not table.find(playing, up) then
		return
	end
	for _, t in playing do
		if t.IsPlaying then
			if fire then
				t:AdjustSpeed(1.1)
				fadeOutAtEnd(t, 1.1)
			else
				t:Stop(0.18)
			end
		end
	end
	playSpeed = 1.1
end

-- 타격 정지: 지금 도는 내 공격 동작을 dur 초 동안 거의 멈췄다 다시 이어 간다(맞힌 순간의 묵직함)
function AnimPlay.hitStop(dur: number)
	if dur <= 0 or #playing == 0 or holding then -- 당겨 버티는 동작은 건드리지 않음(앞 화살이 맞아도)
		return
	end
	stopToken += 1
	local token = stopToken
	local list = table.clone(playing)
	local speed = playSpeed
	for _, t in list do
		if t.IsPlaying then
			t:AdjustSpeed(0.03)
		end
	end
	task.delay(dur, function()
		if stopToken ~= token then -- 그사이 다음 공격이 시작됐으면 건드리지 않는다
			return
		end
		for _, t in list do
			if t.IsPlaying then
				t:AdjustSpeed(speed)
			end
		end
	end)
end

---------------------------------------------------------------- 무기 잔상
-- 캐릭터(누구든)의 손에 든 무기에 잔상 띠를 dur 초 동안 켠다. 무기 모델은 서버 GearVisual 이 만든 HeldWeapon(손잡이가 기준, +Y 가 날 쪽)
local trailToken: { [Instance]: number } = {}
-- at 초 뒤부터 dur 초 동안 켠다(3타처럼 도는 동안은 끄고 내려칠 때만 긋게)
local function trailOne(held: Instance?, color: Color3, dur: number, at: number?)
	local root = held and held:IsA("Model") and held.PrimaryPart
	if not root then
		return
	end
	local tr = root:FindFirstChild("SwingTrail") :: Trail?
	if not tr then
		-- 12-14 무기 규격: 표시점 Base·Tip 이 있으면 그걸로(진짜 모델로 바뀌어도 날을 따라감), 없으면 옛 방식(가장 높은 부품 끝)
		local tipP, baseP = WeaponMarks.local_(held :: Model, "Tip"), WeaponMarks.local_(held :: Model, "Base")
		local top = 0.8
		if not tipP then
			for _, p in held:GetChildren() do
				if p:IsA("BasePart") and p ~= root then
					local c = root.CFrame:PointToObjectSpace(p.Position)
					top = math.max(top, c.Y + p.Size.Y / 2)
				end
			end
		end
		local tipAt = tipP or Vector3.new(0, top, 0)
		-- 날 바깥쪽 65%만(전체 폭이면 큰 판처럼 보였다 — 12-11 플레이)
		-- 12-16 사용자 「이펙트가 따로 논다 — 검 휘두르는 대로 나가게」: 잔상을 주인공으로(날 바깥쪽 82%, 더 오래 남게)
		local baseAt = if tipP and baseP then baseP:Lerp(tipP, 0.18) else Vector3.new(0, math.max(0.3, top * 0.3), 0)
		local a0 = Instance.new("Attachment")
		a0.Name = "TrailTip"
		a0.Position = tipAt
		a0.Parent = root
		local a1 = Instance.new("Attachment")
		a1.Name = "TrailBase"
		a1.Position = baseAt
		a1.Parent = root
		local t = Instance.new("Trail")
		t.Name = "SwingTrail"
		t.Attachment0 = a0
		t.Attachment1 = a1
		t.Texture = VfxAssets.tex.trail.id -- 칼끝 쪽이 하얗고 안쪽으로 어두워지는 3톤 띠(12-11 플레이에서 확인: 그림 왼쪽 = 첫 붙임점, 세로 = 길이)
		t.TextureMode = Enum.TextureMode.Stretch
		t.TextureLength = 1
		t.Lifetime = 0.3
		t.MinLength = 0.02
		t.FaceCamera = false
		t.LightEmission = 0.45
		t.LightInfluence = 0
		t.Brightness = 2.2
		t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.55, 0.25), NumberSequenceKeypoint.new(1, 1) })
		t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.6) })
		t.Enabled = false
		t.Parent = root
		tr = t
	end
	local trail = tr :: Trail
	color = Kit.tone(color)
	trail.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.18), color) -- 12-16 「직업별 색을 더 진하게」: 흰빛 섞기 0.5/0.2 → 0.18/0
	local token = (trailToken[trail] or 0) + 1
	trailToken[trail] = token
	local wait0 = at or 0
	if wait0 > 0 then
		trail.Enabled = false
		task.delay(wait0, function()
			if trailToken[trail] == token and trail.Parent then
				trail.Enabled = true
			end
		end)
	else
		trail.Enabled = true
	end
	task.delay(wait0 + dur, function()
		if trailToken[trail] == token and trail.Parent then
			trail.Enabled = false
		end
	end)
end

-- 이번 타를 치는 손의 무기에 잔상(12-16 쌍수: hand = "L" 이면 왼손 무기 HeldOffhand, 아니면 오른손 HeldWeapon). 방패로 치는 타는 잔상 없음
function AnimPlay.trail(ch: Model, color: Color3, dur: number, at: number?, hand: string?)
	local model = ch:FindFirstChild(if hand == "L" then "HeldOffhand" else "HeldWeapon")
	if model then
		trailOne(model, color, dur, at)
	end
end

return AnimPlay
