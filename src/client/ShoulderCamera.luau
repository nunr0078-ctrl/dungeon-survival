-- 3인칭 숄더뷰: 카메라를 오른쪽 어깨 위로 옮긴다.
-- 12-11 밤(사용자 결정 「몸이 이동 방향을 봄」): 예전엔 몸이 늘 카메라 쪽을 봐서 옆·뒤로 갈 때 게걸음을 하고
--   카메라를 돌리면 몸이 통째로 홱 돌았다 → 이제 몸은 가는 쪽으로 부드럽게 돌고, 공격·스킬을 쓰는 동안만 조준 쪽을 본다.
--   faceAim(초): 그동안 조준 쪽을 봄 · faceDir(방향, 초): 그동안 그 쪽을 봄(구르기)
-- PC: 마우스를 화면 가운데에 고정 (Shift로 고정 ↔ 풀기 전환). 모바일: 화면 드래그로 회전.
-- 12-05: 게임 시작은 에임 고정 풀린 상태. 풀린 상태에서는 다른 게임처럼 마우스 오른쪽 버튼을 누른 채 끌면 화면이 돈다
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local SHOULDER_OFFSET = Vector3.new(1.75, 0.6, 0)
local MIN_ZOOM, MAX_ZOOM = 7, 14

local ShoulderCamera = {}
local uiLocks = 0 -- 팝업 같은 UI가 마우스를 쓰는 중이면 1 이상
local aimFree = true -- Shift로 에임 고정을 풀어둔 상태(12-05: 처음엔 풀려 있음)
local enabled = true
local faceAimUntil = 0
local faceDirUntil = 0
local faceDirV = Vector3.new(0, 0, -1)
local TURN_MOVE = 8 -- 가는 쪽으로 도는 빠르기(클수록 빨리) — 너무 빠르면 발이 미끄러져 보임(12-11 밤 3차 11 → 8)
local TURN_AIM = 30 -- 공격할 때 조준 쪽으로 도는 빠르기(거의 즉시)

local function flatUnit(v: Vector3): Vector3?
	local f = Vector3.new(v.X, 0, v.Z)
	if f.Magnitude < 0.01 then
		return nil
	end
	return f.Unit
end

-- 공격·스킬: 지금 바로 조준 쪽을 보고, dur 초 동안 유지
function ShoulderCamera.faceAim(dur: number)
	faceAimUntil = math.max(faceAimUntil, os.clock() + dur)
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local f = flatUnit(camera.CFrame.LookVector)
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

function ShoulderCamera.aimingNow(): boolean
	return os.clock() < faceAimUntil
end

function ShoulderCamera.pushUI()
	uiLocks += 1
end

function ShoulderCamera.popUI()
	uiLocks = math.max(0, uiLocks - 1)
end

function ShoulderCamera.isMouseLocked(): boolean
	return enabled and uiLocks == 0 and not aimFree and not UserInputService.TouchEnabled
end

function ShoulderCamera.setEnabled(on: boolean)
	enabled = on
end

local function onCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.CameraOffset = SHOULDER_OFFSET
	humanoid.AutoRotate = false
end

function ShoulderCamera.start()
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

	-- 기본 카메라 스크립트가 끝난 뒤에 덮어쓴다
	RunService:BindToRenderStep("ShoulderCamera", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")

		if ShoulderCamera.isMouseLocked() then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			UserInputService.MouseIconEnabled = false
		elseif enabled and uiLocks == 0 and not UserInputService.TouchEnabled and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
			-- 풀린 상태 + 오른쪽 버튼 꾹: 마우스를 그 자리에 붙잡고 끄는 만큼 화면을 돌린다(기본 카메라가 돌림)
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			UserInputService.MouseIconEnabled = true
		else
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end

		if not (enabled and root and humanoid and humanoid.Health > 0) then
			return
		end
		if humanoid.Sit or humanoid.PlatformStand then
			return
		end
		local now = os.clock()
		local want: Vector3?, rate = nil, TURN_MOVE
		if now < faceDirUntil then
			want, rate = faceDirV, TURN_AIM
		elseif now < faceAimUntil then
			want, rate = flatUnit(camera.CFrame.LookVector), TURN_AIM
		elseif humanoid.MoveDirection.Magnitude > 0.1 then
			want = flatUnit(humanoid.MoveDirection)
			-- 12-12 밤 사용자: 「뒤로 갈 때 휙 돌아 버리지 말고 뒷걸음질」 → 카메라 반대쪽(뒤·뒤 대각)으로 가면 몸은 앞(카메라 쪽)을 본 채
			--   물러난다(Locomotion 이 run_b/walk_b 뒷걸음 동작을 고름). 옆으로 가는 건 예전처럼 그쪽으로 돈다
			local camF = flatUnit(camera.CFrame.LookVector)
			if want and camF and want:Dot(camF) < -0.3 then
				want = camF
			end
		end
		if not want then
			return -- 서 있으면 그대로(카메라를 돌려도 몸은 안 돎)
		end
		local cur = flatUnit(root.CFrame.LookVector) or want
		local a = math.atan2(-cur.X, -cur.Z)
		local b = math.atan2(-want.X, -want.Z)
		local d = (b - a + math.pi) % (2 * math.pi) - math.pi
		local k = 1 - math.exp(-rate * math.min(dt, 0.1))
		local yaw = a + d * k
		root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
	end)
end

return ShoulderCamera
