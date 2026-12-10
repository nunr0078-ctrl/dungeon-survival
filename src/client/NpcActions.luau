-- 건물 안 종족 강화 NPC가 하는 일(12-10): 서버가 태그 "NpcAction" + 속성 NpcAction 을 단 NPC의 팔·머리·허리를
-- 이 화면에서만 움직인다(Motor6D.Transform). 애니메이션 파일 없이 각도 표로 — 6.5-B 애니메이션 작업 때 진짜 애니메이션으로 바꿀 자리.
--   practice: 인간 오러 검사 — 장검 자세로 서 있다가 몇 초마다 천천히 내려베기(칼날에 오러)
--   drink:    바바리안 혼령 각인사 — 잔을 들고 있다가 가끔 들이켬
--   read:     요정 정령술사 — 펼친 책을 내려다보고 가끔 책장을 넘김, 곁에 작은 정령이 맴돎
--   engrave:  드워프 룬 장인 — 정을 대고 망치로 두드림(룬석에 불꽃)
--   pet:      수인 영혼수 조련사 — 곁에 앉은 영혼 늑대를 쓰다듬음
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local NpcActions = {}

local RANGE = 140 -- 카메라에서 이보다 먼 NPC는 쉬게 둔다
local rad = math.rad

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- 시간에 따라 0 → 1 → 0 으로 갔다 오는 값(올림 rise초 · 유지 hold초 · 내림 fall초)
local function pulse(t: number, rise: number, hold: number, fall: number): number
	if t < 0 then
		return 0
	elseif t < rise then
		return smooth(t / rise)
	elseif t < rise + hold then
		return 1
	elseif t < rise + hold + fall then
		return 1 - smooth((t - rise - hold) / fall)
	end
	return 0
end

-- 자세: { 관절 이름 = {x, y, z} (도) }
local POSES = {}

POSES.practice = function(t: number, seed: number)
	local breathe = math.sin(t * 1.5 + seed) * 1.5
	local p = {
		Waist = { breathe, 0, 0 },
		Neck = { -4, 0, 0 },
		RightShoulder = { 38, 0, -12 },
		RightElbow = { 55, 0, 0 },
		LeftShoulder = { 22, 0, 14 },
		LeftElbow = { 35, 0, 0 },
	}
	-- 5.5초마다 내려베기 1.8초: 들기(0.5) → 베기(0.25) → 거두기
	local c = (t + seed) % 5.5
	if c < 1.8 then
		local up = if c < 0.5 then smooth(c / 0.5) elseif c < 0.75 then 1 - smooth((c - 0.5) / 0.25) else 0
		local down = if c < 0.5 then 0 elseif c < 0.75 then smooth((c - 0.5) / 0.25) else 1 - smooth((c - 0.75) / 1.05)
		p.RightShoulder = { 38 + up * 112 - down * 30, 0, -12 + up * 6 }
		p.RightElbow = { 55 - up * 30 - down * 30, 0, 0 }
		p.LeftShoulder = { 22 + up * 100 - down * 10, 0, 14 - up * 20 }
		p.LeftElbow = { 35 - up * 10, 0, 0 }
		p.Waist = { breathe - down * 10 + up * 3, -up * 12 + down * 8, 0 }
		p.Neck = { -4 - down * 6, 0, 0 }
	end
	return p
end

POSES.drink = function(t: number, seed: number)
	local breathe = math.sin(t * 1.3 + seed) * 1.8
	local p = {
		Waist = { breathe, 0, 0 },
		Neck = { 0, math.sin(t * 0.4 + seed) * 8, 0 },
		RightShoulder = { 28, 0, -6 },
		RightElbow = { 92, 0, 0 },
		LeftShoulder = { 6, 0, 10 },
		LeftElbow = { 12, 0, 0 },
	}
	-- 8초마다 들이켜기(들기 0.5 · 마시기 1.0 · 내리기 0.6)
	local c = (t + seed) % 8
	local k = pulse(c - 1, 0.5, 1.0, 0.6)
	if k > 0 then
		local gulp = if c > 1.5 and c < 2.5 then math.sin((c - 1.5) * 12) * 2 else 0
		p.RightShoulder = { lerp(28, 88, k), 0, lerp(-6, -18, k) }
		p.RightElbow = { lerp(92, 128, k), 0, 0 }
		p.Neck = { lerp(0, 24, k) + gulp, p.Neck[2] * (1 - k), 0 }
		p.Waist = { breathe + k * 5, 0, 0 }
	end
	return p
end

POSES.read = function(t: number, seed: number)
	local breathe = math.sin(t * 1.4 + seed) * 1.2
	local p = {
		Waist = { -3 + breathe, 0, 0 },
		Neck = { -7, math.sin(t * 0.5 + seed) * 5, math.sin(t * 0.3) * 3 }, -- 12-10 얼굴이 보이게 고개를 덜 숙임(-18 → -7)
		RightShoulder = { 52, 0, -22 },
		RightElbow = { 72, 0, 0 },
		LeftShoulder = { 52, 0, 22 },
		LeftElbow = { 72, 0, 0 },
	}
	-- 7초마다 책장 넘기기: 왼손이 오른쪽으로 쓸고 돌아옴
	local c = (t + seed) % 7
	local k = pulse(c - 4, 0.35, 0.1, 0.35)
	if k > 0 then
		p.LeftShoulder = { 58, 0, lerp(22, -14, k) }
		p.LeftElbow = { 72 + k * 10, 0, 0 }
		p.Neck = { -7, -k * 6, 0 }
	end
	return p
end

POSES.engrave = function(t: number, seed: number)
	local p = {
		Waist = { -8, 0, 0 },
		Neck = { -5, 0, 0 }, -- 12-10 얼굴이 보이게(허리 -14 · 고개 -16 → -8 · -5)
		LeftShoulder = { 62, 0, 18 },
		LeftElbow = { 38, 0, 0 },
		RightShoulder = { 58, 0, -8 },
		RightElbow = { 68, 0, 0 },
	}
	-- 네 번 두드리고(0.55초 간격) 2초 쉼
	local c = (t + seed) % 4.2
	local hit = false
	if c < 2.2 then
		local s = c % 0.55
		local up = if s < 0.3 then smooth(s / 0.3) else 1 - smooth((s - 0.3) / 0.12)
		if s >= 0.42 then
			up = 0
		end
		p.RightShoulder = { 58 + up * 42, 0, -8 }
		p.RightElbow = { 68 + up * 34, 0, 0 }
		hit = s >= 0.42 and s < 0.42 + 1 / 30
	else
		p.Waist = { -8 + math.sin(t * 1.2) * 1.5, 0, 0 } -- 쉬면서 허리를 살짝 편다
		p.Neck = { 2, math.sin(t * 0.7) * 6, 0 } -- 쉬는 동안엔 고개를 들어 손님을 본다
	end
	return p, hit
end

POSES.pet = function(t: number, seed: number)
	local breathe = math.sin(t * 1.5 + seed) * 1.3
	local stroke = math.sin((t + seed) * 4.2)
	-- 12-11: 영혼수를 빼 두는 동안엔 쓰다듬지 않고 가만히 서서 숨쉬고 두리번(영혼수를 다시 넣으면 아래 옛 자세로)
	local p = {
		Waist = { breathe, math.sin(t * 0.35 + seed) * 6, 0 },
		Neck = { 0, math.sin(t * 0.5 + seed) * 12, 0 },
		RightShoulder = { 4, 0, -6 },
		RightElbow = { 8, 0, 0 },
		LeftShoulder = { 4, 0, 6 },
		LeftElbow = { 8, 0, 0 },
	}
	local _ = stroke --[[ 옛 쓰다듬기 자세: Waist {-6+breathe,-8,0} · Neck {-6,-14,0} · RightShoulder {34+stroke*7,0,26} · RightElbow {22+stroke*8,0,0} ]]
	return p
end

local rigs: { [Model]: any } = {}

local function scan(rig: Model): ({ [string]: Instance }, number)
	local motors, n = {}, 0
	for _, d in rig:GetDescendants() do
		-- HumanoidDescription 으로 만든 리그는 관절이 Motor6D 대신 AnimationConstraint 일 수 있다(둘 다 Transform 을 쓴다)
		if d:IsA("Motor6D") or d:IsA("AnimationConstraint") then
			motors[d.Name] = d
			n += 1
		end
	end
	return motors, n
end

local function track(rig: Instance)
	if not rig:IsA("Model") or rigs[rig] then
		return
	end
	local motors, n = scan(rig)
	rigs[rig] = { motors = motors, n = n, scanAt = os.clock(), seed = (#rig.Name % 7) * 0.9, act = rig:GetAttribute("NpcAction") }
end

local function untrack(rig: Instance)
	rigs[rig :: Model] = nil
end

local function stoneNear(pos: Vector3): BasePart?
	for _, s in CollectionService:GetTagged("NpcRuneStone") do
		if s:IsA("BasePart") and (s.Position - pos).Magnitude < 8 then
			return s
		end
	end
	return nil
end

local clink: Sound? = nil
local function playClink(at: BasePart)
	if not clink then
		clink = Instance.new("Sound")
		clink.SoundId = "rbxassetid://9113445305" -- 대장장이와 같은 모루 소리(작게)
		clink.Volume = 0.18
		clink.PlaybackSpeed = 1.6
		clink.RollOffMode = Enum.RollOffMode.InverseTapered
		clink.RollOffMinDistance = 6
		clink.RollOffMaxDistance = 45
	end
	local s = clink:Clone()
	s.Parent = at
	s:Play()
	task.delay(1.5, function()
		s:Destroy()
	end)
end

function NpcActions.start()
	for _, r in CollectionService:GetTagged("NpcAction") do
		track(r)
	end
	CollectionService:GetInstanceAddedSignal("NpcAction"):Connect(track)
	CollectionService:GetInstanceRemovedSignal("NpcAction"):Connect(untrack)
	local wispHome: { [BasePart]: Vector3 } = {}
	local wolfTail: { [Instance]: { part: BasePart, cf: CFrame } } = {}
	local lastHit: { [Model]: boolean } = {}
	RunService.Stepped:Connect(function(time: number)
		local cam = workspace.CurrentCamera
		local camPos = cam and cam.CFrame.Position or Vector3.zero
		for rig, st in rigs do
			if not rig.Parent then
				rigs[rig] = nil
				continue
			end
			local root = rig.PrimaryPart or rig:FindFirstChild("HumanoidRootPart")
			if not root or ((root :: BasePart).Position - camPos).Magnitude > RANGE then
				continue
			end
			-- 스트리밍으로 몸이 늦게 다 들어오면 관절을 다시 모은다(1초에 한 번까지)
			if st.n < 6 and os.clock() - st.scanAt > 1 then
				st.motors, st.n = scan(rig)
				st.scanAt = os.clock()
				st.act = rig:GetAttribute("NpcAction")
			end
			local pose = POSES[st.act or ""]
			if not pose then
				continue
			end
			local p, hit = pose(time, st.seed)
			for name, a in p do
				local m = st.motors[name]
				if m then
					m.Transform = CFrame.Angles(rad(a[1]), rad(a[2]), rad(a[3]))
				end
			end
			if hit and not lastHit[rig] then
				local stone = stoneNear((root :: BasePart).Position)
				local at = stone and stone:FindFirstChild("SparkAt")
				local pe = at and at:FindFirstChild("Sparks")
				if pe and pe:IsA("ParticleEmitter") then
					pe:Emit(7)
					playClink(stone :: BasePart)
				end
			end
			lastHit[rig] = hit == true
		end
		-- 요정 곁 정령: 제자리 둘레를 천천히 맴돈다
		for _, w in CollectionService:GetTagged("NpcWisp") do
			if w:IsA("BasePart") and (w.Position - camPos).Magnitude < RANGE then
				local home = wispHome[w] or w:GetAttribute("Home") or w.Position
				wispHome[w] = home
				w.CFrame = CFrame.new(home + Vector3.new(math.cos(time * 0.9) * 0.9, math.sin(time * 1.7) * 0.35, math.sin(time * 0.9) * 0.9))
			end
		end
		-- 영혼 늑대 꼬리 흔들기
		for _, wolf in CollectionService:GetTagged("NpcSpiritWolf") do
			local rec = wolfTail[wolf]
			if not rec then
				local tail = wolf:FindFirstChild("Tail")
				if tail and tail:IsA("BasePart") then
					rec = { part = tail, cf = tail.CFrame }
					wolfTail[wolf] = rec
				end
			end
			if rec and (rec.cf.Position - camPos).Magnitude < RANGE then
				-- 꼬리 뿌리(앞쪽 끝) 기준으로 좌우로
				local pivot = rec.cf * CFrame.new(0, 0, -rec.part.Size.Z / 2)
				rec.part.CFrame = pivot * CFrame.Angles(0, math.sin(time * 5) * 0.45, 0) * CFrame.new(0, 0, rec.part.Size.Z / 2)
			end
		end
	end)
end

return NpcActions
