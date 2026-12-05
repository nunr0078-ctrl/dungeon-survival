-- 3인칭 숄더뷰: 카메라를 오른쪽 어깨 위로 옮기고, 캐릭터가 카메라 방향을 바라보게 한다.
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
	RunService:BindToRenderStep("ShoulderCamera", Enum.RenderPriority.Camera.Value + 1, function()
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
		local look = camera.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude > 0.01 then
			root.CFrame = CFrame.lookAt(root.Position, root.Position + flat.Unit)
		end
	end)
end

return ShoulderCamera
