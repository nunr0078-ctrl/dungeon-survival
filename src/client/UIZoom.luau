-- 창을 열면 뒤 화면이 살짝 작아지는 효과 (12-11 사용자: 「뒤에 배경에 있는 건 좀 쪼그라들거나 작게 줌인아웃 효과처럼」 · 3D 화면 + HUD 둘 다)
--   3D 화면: 카메라 시야(FOV)를 조금 넓혀 세상이 살짝 물러나 보이게
--   HUD: 체력바·스킬바·메뉴 같은 화면 칸들이 제자리에서 살짝 작아짐(창 뒤 어둠·흐림은 Window 가 이미 함)
--   Window.show 에서 push, 닫을 때 pop. 창을 바꿔 열어도(닫고 바로 열기) 출렁이지 않게 카운트로 묶는다
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local UIZoom = {}

local FOV_ADD = 7 -- 시야 +7도
local HUD_SCALE = 0.94
local MIN_ORDER, MAX_ORDER = 0, 19 -- 이 DisplayOrder 사이 화면만(아래 -10 화면 효과 · 위 창·알림·대화는 그대로)
local TI_IN = TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local TI_OUT = TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local player = Players.LocalPlayer
local count = 0
local restFov: number? = nil -- 효과 전 시야(돌아갈 값)
local touched: { [GuiObject]: { scale: UIScale, own: boolean, orig: number } } = {}
local fovTween: Tween? = nil

local function fullScreen(g: GuiObject): boolean
	return g.Size.X.Scale >= 0.99 and g.Size.Y.Scale >= 0.99
end

local function shrinkHud()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	for _, gui in pg:GetChildren() do
		if gui:IsA("ScreenGui") and gui.Enabled and gui.DisplayOrder >= MIN_ORDER and gui.DisplayOrder <= MAX_ORDER then
			for _, c in gui:GetChildren() do
				if c:IsA("GuiObject") and c.Visible and not fullScreen(c) then
					local rec = touched[c]
					if not rec then
						local existing = c:FindFirstChildOfClass("UIScale")
						if existing then
							rec = { scale = existing, own = false, orig = existing.Scale }
						else
							local s = Instance.new("UIScale")
							s.Name = "UIZoomScale"
							s.Parent = c
							rec = { scale = s, own = true, orig = 1 }
						end
						touched[c] = rec
					end
					TweenService:Create(rec.scale, TI_IN, { Scale = rec.orig * HUD_SCALE }):Play()
				end
			end
		end
	end
end

local function restoreHud()
	for c, rec in touched do
		local tw = TweenService:Create(rec.scale, TI_OUT, { Scale = rec.orig })
		tw.Completed:Connect(function()
			if count == 0 and touched[c] == rec then
				touched[c] = nil
				if rec.own then
					rec.scale:Destroy()
				end
			end
		end)
		tw:Play()
	end
end

function UIZoom.push()
	count += 1
	if count > 1 then
		return
	end
	local cam = workspace.CurrentCamera
	if not restFov then
		restFov = cam.FieldOfView
	end
	if fovTween then
		fovTween:Cancel()
	end
	fovTween = TweenService:Create(cam, TI_IN, { FieldOfView = (restFov :: number) + FOV_ADD })
	fovTween:Play()
	shrinkHud()
end

function UIZoom.pop()
	if count == 0 then
		return
	end
	count -= 1
	if count > 0 then
		return
	end
	local cam = workspace.CurrentCamera
	if fovTween then
		fovTween:Cancel()
	end
	if restFov then
		local tw = TweenService:Create(cam, TI_OUT, { FieldOfView = restFov })
		fovTween = tw
		tw.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed and count == 0 then
				restFov = nil -- 다 돌아오면 다음엔 그때 시야를 다시 잰다
			end
		end)
		tw:Play()
	end
	restoreHud()
end

return UIZoom
