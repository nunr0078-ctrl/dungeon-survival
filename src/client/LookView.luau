-- 치장 그림(12-23): 장비 창 「치장」의 큰 모습 · 가방·치장 목록의 작은 그림
--   지금 내 캐릭터를 복제해 옷·모자·등 장식만 바꿔 입힌다. bare = 갑옷을 벗긴 모습 · noHands = 손에 든 것 없이
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Looks = require(ReplicatedStorage.Shared.Config.Looks)
local CharPose = require(script.Parent.CharPose)

local new = UIKit.new
local LookView = {}

local function modelOf(def): BasePart?
	local lib = ReplicatedStorage:FindFirstChild("LookModels")
	local src = def.model and lib and lib:FindFirstChild(def.model)
	return if src and src:IsA("BasePart") then src else nil
end

-- wear = { outfit = id, hat = id 또는 false(벗음), back = … } — 없는 칸은 지금 입은 그대로
function LookView.model(wear: { [string]: any }?, bare: boolean, noHands: boolean?): Model?
	local char = Players.LocalPlayer.Character
	if not char then
		return nil
	end
	local was = char.Archivable
	char.Archivable = true
	local model = char:Clone()
	char.Archivable = was
	local gear = model:FindFirstChild("ArmorGear")
	if noHands then
		for _, c in model:GetChildren() do
			if c:IsA("Model") and c ~= gear and c.Name ~= "RaceAccents" then
				c:Destroy()
			end
		end
	end
	if bare and gear then
		for _, c in gear:GetChildren() do
			if string.sub(c.Name, 1, 5) ~= "look_" then
				c:Destroy()
			end
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("ForceField") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			local t = d:GetAttribute("ArmorOrigT") -- 갑옷이 덮어서 숨겨 둔 몸·머리 장식
			if bare and t ~= nil then
				d.Transparency = t
			end
		end
	end
	for slot, id in wear or {} do
		local def = Looks.get(id)
		if slot == "outfit" then
			local o = def or Looks.list[Looks.DEFAULT]
			local shirt, pants = model:FindFirstChildOfClass("Shirt"), model:FindFirstChildOfClass("Pants")
			if shirt and pants then
				shirt.ShirtTemplate = "rbxassetid://" .. o.shirt
				pants.PantsTemplate = "rbxassetid://" .. o.pants
			end
		else
			local old = gear and gear:FindFirstChild("look_" .. slot)
			if old then
				old:Destroy()
			end
			local src = def and modelOf(def)
			local body = def and model:FindFirstChild(def.part or (if slot == "hat" then "Head" else "UpperTorso"))
			if src and body then
				local p = src:Clone()
				p.Name, p.Anchored = "look_" .. slot, true
				p.CFrame = body.CFrame * (def.at or CFrame.new())
				local w = Instance.new("Weld")
				w.Part0, w.Part1, w.C0 = body, p, def.at or CFrame.new()
				w.Parent = p
				p.Parent = gear or model
			end
		end
	end
	if model:FindFirstChild("look_hat", true) then -- 치장 모자를 쓰면 아바타가 원래 쓰던 모자는 숨김
		for _, a in model:GetChildren() do
			if a:IsA("Accessory") and a.AccessoryType == Enum.AccessoryType.Hat then
				a:Destroy()
			end
		end
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	return model
end

-- 작은 그림. 옷은 머리 없이 옷만(얼굴이 반쯤 잘려 보이지 않게), 모자·등은 그 물건만. whole = 크게 볼 때는 머리부터 발끝까지
function LookView.thumb(parent: GuiObject, id: string, z: number?, whole: boolean?)
	local def = Looks.get(id)
	if not def then
		return nil
	end
	local vp = new("ViewportFrame", {
		Name = "Thumb", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(178, 170, 158), LightColor = Color3.fromRGB(255, 236, 204),
		LightDirection = Vector3.new(-0.5, -0.7, 0.6), ZIndex = z or 2, Parent = parent,
	})
	local cam = new("Camera", { FieldOfView = 26, Parent = vp })
	vp.CurrentCamera = cam
	if def.slot == "outfit" then
		local model = LookView.model({ outfit = id, hat = false, back = false }, true, true)
		if model then
			model.Parent = new("WorldModel", { Parent = vp })
			CharPose.rest(model)
			local center, height = CharPose.bodyBox(model)
			if not whole then
				for _, c in model:GetChildren() do
					if c.Name == "Head" or c:IsA("Accessory") then
						c:Destroy()
					end
				end
			end
			local at = center + Vector3.new(0, if whole then height * 0.01 else -height * 0.1, 0)
			local far = height * (if whole then 2.5 else 1.95)
			cam.CFrame = CFrame.lookAt(at + CFrame.Angles(0, math.rad(-20), 0):VectorToWorldSpace(Vector3.new(0, height * 0.12, -far)), at)
		end
	else
		local src = modelOf(def)
		if src then
			local p = src:Clone()
			p.Anchored = true
			p.CFrame = CFrame.new()
			p.Parent = vp
			local r = p.Size.Magnitude / 2
			local dir = if def.slot == "back" then Vector3.new(0.35, 0.18, 1) else Vector3.new(-0.45, 0.3, -1) -- 등 장식은 뒷모습
			cam.CFrame = CFrame.lookAt(dir.Unit * (r / math.sin(math.rad(13)) * 0.92), Vector3.zero)
		end
	end
	return vp
end

-- 빈 칸 실루엣(장비 빈 칸과 같은 옅기)
function LookView.empty(parent: GuiObject, slot: string)
	local e = Looks.EMPTY
	return new("ImageLabel", {
		Name = "EmptySil", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.9), BackgroundTransparency = 1,
		Image = e.image, ImageRectOffset = Vector2.new(e.at[slot] * e.cell, 0), ImageRectSize = Vector2.new(e.cell, e.cell),
		ImageColor3 = Color3.fromRGB(214, 206, 190), ImageTransparency = 0.72, ScaleType = Enum.ScaleType.Fit, ZIndex = 2, Parent = parent,
	})
end

return LookView
