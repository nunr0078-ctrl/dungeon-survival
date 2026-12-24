-- 3인칭 숄더뷰 카메라 (12-14 다시 짬 — 사용자 「시점 전환 방식이 거지 같다」)
--   PC(마우스): 카메라를 우리가 직접 움직인다(Scriptable). 두 가지 모드 — Shift 로 전환
--     · 에임 고정(Shift): 다른 게임의 시프트 락처럼 마우스가 화면 가운데에 묶이고, 마우스를 움직이면 화면이 돌고, 캐릭터는 늘 카메라가 보는 쪽을 본다
--       (옆·뒤로 가면 게걸음·뒷걸음). 조준 = 화면 가운데
--     · 에임 풀림(처음): 마우스 포인터가 자유롭게 움직이고 「조준 = 마우스 포인터가 가리키는 곳」. 캐릭터는 가는 쪽을 보다가
--       칠 때만 포인터 쪽으로 돈다. 마우스 오른쪽을 꾹 누른 채 끌면 화면이 돈다(GUI 위에서 눌러도 됨 — 기본 카메라는 GUI가 먹으면 안 돌았다)
--     · 휠 = 가까이/멀리(7~14), 벽에 막히면 카메라가 앞으로 당겨진다
--   터치(모바일): 예전처럼 기본 카메라(드래그로 회전) + 어깨 오프셋
--   다른 코드가 카메라를 쓰는 법: lookAlong(방향) = 그쪽을 보게 돌림 · setEnabled(false) = 잠시 손 뗌(종족 방 등) · aimRay() = 조준 광선
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local SHOULDER_OFFSET = Vector3.new(1.75, 0.6, 0)
local MIN_ZOOM, MAX_ZOOM = 7, 14
local PIVOT_Y = 1.6 -- 뿌리(HumanoidRootPart)에서 카메라가 도는 중심 높이(머리쯤)
local PITCH_MIN, PITCH_MAX = math.rad(-72), math.rad(42) -- 위를 볼 땐 카메라가 땅에 닿아 몸에 붙으므로 40°쯤까지
local MOUSE_RAD = math.rad(0.32) -- 마우스 1픽셀당 회전(감도는 설정의 MouseDeltaSensitivity 가 곱해져 옴)

local ShoulderCamera = {}
local uiLocks = 0 -- 팝업 같은 UI가 마우스를 쓰는 중이면 1 이상
local aimFree = true -- 에임 풀림(처음) ↔ 고정(Shift)
local enabled = true
local faceAimUntil = 0
local faceDirUntil = 0
local faceDirV = Vector3.new(0, 0, -1)
local aimDirV: Vector3? = nil -- 칠 때 돌아볼 쪽(에임 풀림: 포인터 쪽)
local TURN_MOVE = 8 -- 가는 쪽으로 도는 빠르기(클수록 빨리)
local TURN_AIM = 30 -- 조준 쪽으로 도는 빠르기(거의 즉시)
local TURN_LOCK = 22 -- 에임 고정: 카메라 쪽으로 도는 빠르기

-- 우리가 직접 움직이는 카메라의 상태
local yaw, pitch = 0, math.rad(-12)
local zoom, zoomWant = 10, 10
local pivotY: number? = nil
local custom = false -- 이번 기기에서 직접 카메라를 쓰는가(마우스 있는 PC)
local seeThrough: { [BasePart]: boolean } = {} -- 카메라가 뚫고 지나가는 안 보이는 벽
local lastFade = 0
-- 12-16 사용자 영상: 큰 몬스터(정예 트롤)에 붙어 싸우면 카메라가 몬스터 몸 속·뒤로 들어가 화면이 몸통으로 꽉 참
--   → 카메라와 내 머리 사이를 가리는 몬스터는 내 화면에서만 반투명(카메라는 몬스터에 안 막힘 — 그대로)
local MON_FADE = 0.72
local monFaded: { [Model]: { BasePart | Decal } } = {}
local monOverlap = OverlapParams.new()
monOverlap.FilterType = Enum.RaycastFilterType.Include
local function monRoot(inst: Instance, mons: Instance): Model?
	local cur = inst
	while cur and cur.Parent ~= mons do
		cur = cur.Parent
	end
	return if cur and cur:IsA("Model") then cur else nil
end
local function setMonFade(m: Model, on: boolean)
	if on then
		local list = {}
		for _, d in m:GetDescendants() do
			if (d:IsA("BasePart") or d:IsA("Decal")) and (d :: any).LocalTransparencyModifier < MON_FADE then
				(d :: any).LocalTransparencyModifier = MON_FADE
				table.insert(list, d)
			end
		end
		monFaded[m] = list
	else
		for _, d in monFaded[m] or {} do
			if d.Parent and math.abs((d :: any).LocalTransparencyModifier - MON_FADE) < 0.01 then
				(d :: any).LocalTransparencyModifier = 0 -- 멀어서 MonsterCull 이 숨긴(1) 건 건드리지 않음
			end
		end
		monFaded[m] = nil
	end
end
local function fadeBlockingMonsters(camPos: Vector3, pivot: Vector3)
	local mons = Workspace:FindFirstChild("Monsters")
	local hitSet: { [Model]: boolean } = {}
	if mons then
		monOverlap.FilterDescendantsInstances = { mons }
		local seg = pivot - camPos
		local n = 6
		for i = 0, n - 1 do -- 카메라에서 머리 바로 앞까지 구슬 6개로 훑음(카메라가 몸 속에 있는 경우 포함)
			local at = camPos + seg * (i / n)
			for _, part in Workspace:GetPartBoundsInRadius(at, 0.9, monOverlap) do
				local m = monRoot(part, mons)
				if m then
					hitSet[m] = true
				end
			end
		end
	end
	for m in hitSet do
		if not monFaded[m] then
			setMonFade(m, true)
		end
	end
	for m in monFaded do
		if not hitSet[m] or not m.Parent then
			setMonFade(m, false)
		end
	end
end
local camParams = RaycastParams.new()
camParams.FilterType = Enum.RaycastFilterType.Exclude
camParams.IgnoreWater = true
pcall(function()
	(camParams :: any).RespectCanCollide = true -- 효과·장식(안 부딪히는 것)엔 안 막힘
end)

local function flatUnit(v: Vector3): Vector3?
	local f = Vector3.new(v.X, 0, v.Z)
	if f.Magnitude < 0.01 then
		return nil
	end
	return f.Unit
end

local function useCustom(): boolean
	return UserInputService.MouseEnabled or not UserInputService.TouchEnabled
end

-- 조준 광선: 에임 고정 = 화면 가운데 · 풀림 = 마우스 포인터
function ShoulderCamera.aimRay(): Ray
	local vs = camera.ViewportSize
	if custom and aimFree and uiLocks == 0 and enabled then
		local m = UserInputService:GetMouseLocation()
		if m.X > 0 and m.Y > 0 and m.X < vs.X and m.Y < vs.Y then
			return camera:ViewportPointToRay(m.X, m.Y)
		end
	end
	return camera:ViewportPointToRay(vs.X * 0.5, vs.Y * 0.5)
end

-- 칠 때 조준점(CombatClient 가 알려 줌) — 몸(허리·활)이 그 높이를 겨누는 데 씀(Locomotion)
local aimPointV: Vector3? = nil
function ShoulderCamera.setAimPoint(p: Vector3)
	aimPointV = p
end

-- 지금 몸이 겨눌 곳: 에임 고정 = 화면 가운데 광선 위 · 풀림 = 치는 동안만(포인터 광선 위, 마지막 조준점 거리만큼)
function ShoulderCamera.aimPoint(): Vector3?
	if not enabled or uiLocks > 0 then
		return nil
	end
	local r = ShoulderCamera.aimRay()
	if not aimFree then
		return r.Origin + r.Direction.Unit * 60
	end
	if os.clock() < faceAimUntil and aimPointV then
		local d = math.clamp((aimPointV - r.Origin).Magnitude, 8, 120)
		return r.Origin + r.Direction.Unit * d
	end
	return nil
end

-- 지금 보는 곳(조준 광선 위 dist 칸): 고정 = 화면 가운데 · 풀림 = 마우스 포인터 — 몸이 은근히 따라 보는 데 씀
function ShoulderCamera.lookPoint(dist: number): Vector3?
	if not enabled or uiLocks > 0 then
		return nil
	end
	local r = ShoulderCamera.aimRay()
	return r.Origin + r.Direction.Unit * dist
end

-- 지금 치는 중인가(조준 쪽을 봐야 하는 시간)
function ShoulderCamera.shooting(): boolean
	return os.clock() < faceAimUntil
end

-- 에임 고정인가(조준점이 화면 가운데)
function ShoulderCamera.aimLocked(): boolean
	return not aimFree
end

-- 공격·스킬: 조준 쪽을 보고 dur 초 동안 유지. dir = 조준 방향(없으면 카메라 앞)
function ShoulderCamera.faceAim(dur: number, dir: Vector3?)
	faceAimUntil = math.max(faceAimUntil, os.clock() + dur)
	local f = (dir and flatUnit(dir)) or flatUnit(camera.CFrame.LookVector)
	aimDirV = f
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and f then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + f)
	end
end

-- 구르기: dur 초 동안 그 방향을 봄(바로 돌림)
function ShoulderCamera.faceDir(dir: Vector3, dur: number)
	local f = flatUnit(dir)
	if not f then
		return
	end
	faceDirV = f
	faceDirUntil = os.clock() + dur
	faceAimUntil = 0
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + f)
	end
end

-- 카메라를 그 방향으로 돌린다(던전 입장 등). pitchDeg = 아래로 볼 각도(기본 −18°)
function ShoulderCamera.lookAlong(dir: Vector3, pitchDeg: number?)
	local f = flatUnit(dir)
	if not f then
		return
	end
	yaw = math.atan2(-f.X, -f.Z)
	pitch = math.rad(pitchDeg or -18)
	if not custom then
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			camera.CFrame = CFrame.lookAt(root.Position - f * 13 + Vector3.new(0, 6, 0), root.Position + f * 4 + Vector3.new(0, 1.5, 0))
		end
	end
end

function ShoulderCamera.pushUI()
	uiLocks += 1
end

function ShoulderCamera.popUI()
	uiLocks = math.max(0, uiLocks - 1)
end

function ShoulderCamera.isMouseLocked(): boolean
	return enabled and uiLocks == 0 and not aimFree and not (UserInputService.TouchEnabled and not UserInputService.MouseEnabled)
end

function ShoulderCamera.setEnabled(on: boolean)
	enabled = on
end

-- 시험용: 지금 카메라 상태
function ShoulderCamera.debugSet(o)
	if o.yaw then
		yaw = math.rad(o.yaw)
	end
	if o.pitch then
		pitch = math.rad(o.pitch)
	end
	if o.free ~= nil then
		aimFree = o.free
	end
	if o.zoom then
		zoom, zoomWant = o.zoom, o.zoom
	end
end

local function onCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.AutoRotate = false
	humanoid.CameraOffset = if custom then Vector3.zero else SHOULDER_OFFSET
	pivotY = nil
	-- 새 캐릭터: 몸이 보는 쪽 뒤에서 시작
	local root = character:WaitForChild("HumanoidRootPart", 5) :: BasePart?
	if root and custom then
		local f = flatUnit(root.CFrame.LookVector)
		if f then
			yaw = math.atan2(-f.X, -f.Z)
		end
	end
end

-- 몸 돌리기(캐릭터가 어느 쪽을 볼지)
local function turnBody(dt: number, root: BasePart, humanoid: Humanoid)
	if humanoid.Sit or humanoid.PlatformStand then
		return
	end
	local now = os.clock()
	local camF = flatUnit(camera.CFrame.LookVector)
	local want: Vector3?, rate = nil, TURN_MOVE
	if now < faceDirUntil then
		want, rate = faceDirV, TURN_AIM
	elseif not aimFree and uiLocks == 0 then
		want, rate = camF, TURN_LOCK -- 에임 고정: 늘 카메라 쪽(게걸음·뒷걸음)
	elseif now < faceAimUntil then
		want, rate = aimDirV or camF, TURN_AIM
	elseif humanoid.MoveDirection.Magnitude > 0.1 then
		want = flatUnit(humanoid.MoveDirection)
		-- 12-12 밤 사용자: 「뒤로 갈 때 휙 돌아 버리지 말고 뒷걸음질」 → 카메라 반대쪽으로 가면 몸은 카메라 쪽을 본 채 물러난다
		if want and camF and want:Dot(camF) < -0.3 then
			want = camF
		end
	end
	if not want then
		return -- 서 있으면 그대로(카메라를 돌려도 몸은 안 돎 — 고개·허리는 Locomotion 이 조준 쪽으로)
	end
	local cur = flatUnit(root.CFrame.LookVector) or want
	local a = math.atan2(-cur.X, -cur.Z)
	local b = math.atan2(-want.X, -want.Z)
	local d = (b - a + math.pi) % (2 * math.pi) - math.pi
	local k = 1 - math.exp(-rate * math.min(dt, 0.1))
	root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, a + d * k, 0)
end

function ShoulderCamera.start()
	custom = useCustom()
	-- 시험 도구: 스튜디오에서 LocalPlayer 속성 DevCam = "yaw,pitch,free(1/0),zoom" 을 넣으면 카메라를 그렇게 둔다
	player:GetAttributeChangedSignal("DevCam"):Connect(function()
		local v = string.split(tostring(player:GetAttribute("DevCam") or ""), ",")
		ShoulderCamera.debugSet({ yaw = tonumber(v[1]), pitch = tonumber(v[2]), free = if v[3] then v[3] == "1" else nil, zoom = tonumber(v[4]) })
	end)
	player.CameraMinZoomDistance = MIN_ZOOM
	player.CameraMaxZoomDistance = MAX_ZOOM

	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	player.CharacterAdded:Connect(onCharacter)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or UserInputService:GetFocusedTextBox() then
			return
		end
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
			aimFree = not aimFree
		end
	end)
	-- 휠: 가까이·멀리(GUI 위에서 굴린 건 창 스크롤이므로 무시)
	UserInputService.InputChanged:Connect(function(input, processed)
		if not custom or processed or not enabled or uiLocks > 0 then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			zoomWant = math.clamp(zoomWant - input.Position.Z * 1.2, MIN_ZOOM, MAX_ZOOM)
		end
	end)

	RunService:BindToRenderStep("ShoulderCamera", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		dt = math.min(dt, 0.1)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")

		---------------------------------------------------------------- 마우스
		local rmb = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		local rotating = false
		if ShoulderCamera.isMouseLocked() then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			UserInputService.MouseIconEnabled = false
			rotating = true
		elseif enabled and uiLocks == 0 and custom and rmb then
			-- 풀린 상태 + 오른쪽 꾹: 포인터를 그 자리에 붙잡고 끄는 만큼 화면을 돌린다
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			UserInputService.MouseIconEnabled = true
			rotating = true
		elseif enabled and uiLocks == 0 and not custom and rmb then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			UserInputService.MouseIconEnabled = true
		else
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end

		if not enabled then
			return -- 다른 화면(종족 방 등)이 카메라를 쓰는 중
		end

		if custom then
			if rotating then
				local d = UserInputService:GetMouseDelta()
				yaw -= d.X * MOUSE_RAD
				pitch = math.clamp(pitch - d.Y * MOUSE_RAD, PITCH_MIN, PITCH_MAX)
			end
			-- 게임패드 오른쪽 스틱
			for _, st in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
				if st.KeyCode == Enum.KeyCode.Thumbstick2 and st.Position.Magnitude > 0.15 then
					yaw -= st.Position.X * 3.2 * dt
					pitch = math.clamp(pitch + st.Position.Y * 2.2 * dt, PITCH_MIN, PITCH_MAX)
				end
			end
		end

		if not (root and humanoid and humanoid.Health > 0) then
			return
		end
		turnBody(dt, root, humanoid)

		if not custom then
			return -- 터치: 기본 카메라가 위치를 잡는다
		end
		---------------------------------------------------------------- 카메라 놓기
		camera.CameraType = Enum.CameraType.Scriptable
		zoom += (zoomWant - zoom) * (1 - math.exp(-12 * dt))
		local py = root.Position.Y + PIVOT_Y
		pivotY = if pivotY then pivotY + (py - pivotY) * (1 - math.exp(-20 * dt)) else py
		local pivot = Vector3.new(root.Position.X, pivotY :: number, root.Position.Z)
		local rot = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
		local offset = rot:VectorToWorldSpace(Vector3.new(SHOULDER_OFFSET.X, SHOULDER_OFFSET.Y, zoom))
		-- 벽에 막히면 앞으로 당김(캐릭터·몬스터·효과는 무시)
		local ex = { character }
		local mons = Workspace:FindFirstChild("Monsters")
		if mons then
			table.insert(ex, mons)
		end
		for _, n in { "VfxFX", "CombatFX" } do
			local f = Workspace:FindFirstChild(n)
			if f then
				table.insert(ex, f)
			end
		end
		for _, pl in Players:GetPlayers() do
			if pl.Character then
				table.insert(ex, pl.Character)
			end
		end
		for p in seeThrough do
			if p.Parent and (p.Transparency > 0.9 or p.LocalTransparencyModifier > 0.9) then
				table.insert(ex, p)
			else -- 막 도착해 물건이 들어오는 순간 잠깐 투명했던 진짜 벽이 계속 「안 보이는 벽」으로 남아 카메라가 벽을 뚫던 것(12-25)
				seeThrough[p] = nil
			end
		end
		camParams.FilterDescendantsInstances = ex
		local dist = offset.Magnitude
		for _ = 1, 4 do -- 안 보이는 벽(플레이 경계 등)·거의 투명한 것엔 안 막힘(로블록스 기본 카메라와 같게)
			local hit = Workspace:Spherecast(pivot, 0.45, offset, camParams)
			if not hit then
				break
			end
			local inst = hit.Instance
			if inst:IsA("BasePart") and (inst.Transparency > 0.9 or inst.LocalTransparencyModifier > 0.9) and not inst:GetAttribute("CamBlock") then -- CamBlock: 나무 몸통 기둥처럼 보이는 것 대신 막는 투명 부품
				seeThrough[inst] = true
				table.insert(ex, inst)
				camParams.FilterDescendantsInstances = ex
			else
				dist = math.max(0.6, hit.Distance - 0.1)
				break
			end
		end
		local camPos = pivot + offset.Unit * dist
		camera.CFrame = CFrame.new(camPos) * rot
		camera.Focus = CFrame.new(pivot)
		fadeBlockingMonsters(camPos, pivot)
		-- 카메라가 몸에 너무 붙으면(벽·위를 볼 때) 내 캐릭터를 흐리게
		local fade = math.clamp((3.2 - dist) / 1.6, 0, 0.85)
		if math.abs(fade - lastFade) > 0.01 then
			lastFade = fade
			for _, d in character:GetDescendants() do
				if (d:IsA("BasePart") or d:IsA("Decal")) and d.Name ~= "String" then -- 활 시위는 Vfx 가 당기는 동안 따로 숨김
					(d :: any).LocalTransparencyModifier = fade
				end
			end
		end
	end)
end

return ShoulderCamera
