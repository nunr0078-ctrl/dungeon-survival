-- 옷 입은 내 캐릭터를 창 안에 세우기(12-23 치장 칸): 장비 창 「치장」의 큰 모습 · 가방·치장 목록의 작은 그림
--   지금 내 캐릭터를 복제해 옷만 바꿔 입힌다. bare = 갑옷·무기를 벗긴 모습
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Outfits = require(ReplicatedStorage.Shared.Config.Outfits)
local CharPose = require(script.Parent.CharPose)

local new = UIKit.new
local OutfitView = {}

function OutfitView.model(id: string, bare: boolean): Model?
	local char = Players.LocalPlayer.Character
	if not char then
		return nil
	end
	local was = char.Archivable
	char.Archivable = true
	local model = char:Clone()
	char.Archivable = was
	if bare then
		for _, c in model:GetChildren() do
			if c:IsA("Model") and c.Name ~= "RaceAccents" then -- 갑옷(ArmorGear)·손에 든 것
				c:Destroy()
			end
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("ForceField") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			local t = d:GetAttribute("ArmorOrigT") -- 갑옷이 덮어서 숨겨 둔 몸
			if bare and t ~= nil then
				d.Transparency = t
			end
		end
	end
	local o = Outfits.list[id] or Outfits.list[Outfits.DEFAULT]
	local shirt, pants = model:FindFirstChildOfClass("Shirt"), model:FindFirstChildOfClass("Pants")
	if shirt then
		shirt.ShirtTemplate = "rbxassetid://" .. o.shirt
	end
	if pants then
		pants.PantsTemplate = "rbxassetid://" .. o.pants
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	return model
end

-- 작은 그림: 목 아래부터 무릎까지(옷이 잘 보이게), 살짝 옆에서
function OutfitView.thumb(parent: GuiObject, id: string, z: number?)
	local vp = new("ViewportFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(178, 170, 158), LightColor = Color3.fromRGB(255, 236, 204),
		LightDirection = Vector3.new(-0.5, -0.7, 0.6), ZIndex = z or 2, Parent = parent,
	})
	local model = OutfitView.model(id, true)
	if not model then
		return vp
	end
	model.Parent = new("WorldModel", { Parent = vp })
	CharPose.rest(model)
	local center, height = CharPose.bodyBox(model)
	local cam = new("Camera", { FieldOfView = 26, Parent = vp })
	vp.CurrentCamera = cam
	local at = center + Vector3.new(0, -height * 0.02, 0)
	cam.CFrame = CFrame.lookAt(at + CFrame.Angles(0, math.rad(-20), 0):VectorToWorldSpace(Vector3.new(0, height * 0.12, -height * 1.95)), at)
	return vp
end

return OutfitView
