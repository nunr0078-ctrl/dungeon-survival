-- 스킬 아이콘 자리(12-04): 스킬 바(핫바)·스킬창 목록·스킬창 아래 바에 같은 아이콘을 쓴다
--   스킬 정의에 icon(rbxassetid://…)이 있으면 그 그림, 없으면 임시 그림(속성·직업 색 바탕 + 이름 첫 글자)
--   6.5단계 그래픽 개편 때 스킬마다 icon 만 채우면 전부 그림으로 바뀐다
--   fill = true(12-04 시안 B 통과): 칸 전체에 은은하게 깔고 가장자리를 어둡게 — 스킬 바(핫바·스킬창 아래 바)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local IconAssets = require(ReplicatedStorage.Shared.Config.IconAssets)

local new = UIKit.new

local SkillIcon = {}

-- 정수 스킬 속성 색(임시 그림 바탕)
local ELEMENT_COLOR = {
	fire = Color3.fromRGB(214, 98, 52),
	frost = Color3.fromRGB(110, 178, 226),
	dark = Color3.fromRGB(128, 86, 176),
	light = Color3.fromRGB(226, 196, 104),
	poison = Color3.fromRGB(110, 176, 84),
	lightning = Color3.fromRGB(220, 206, 90),
	earth = Color3.fromRGB(160, 120, 80),
	wind = Color3.fromRGB(140, 206, 170),
	water = Color3.fromRGB(80, 140, 210),
	blood = Color3.fromRGB(176, 52, 60),
}
local ESSENCE_DEFAULT = Color3.fromRGB(150, 132, 186)

local function colorOf(skill): Color3
	if skill.iconColor then
		return skill.iconColor
	end
	if skill.element and ELEMENT_COLOR[skill.element] then
		return ELEMENT_COLOR[skill.element]
	end
	if skill.essence ~= nil or skill.cd and not skill.kind then -- 정수 액티브
		return ESSENCE_DEFAULT
	end
	local job = Jobs.list[Players.LocalPlayer:GetAttribute("Job") or ""]
	return job and job.color or UIKit.C.GOLD
end

-- 12-18 밤: 직업 스킬 48개는 그림(IconAssets.skill — 게임 속 이펙트를 찍어 틀 A 에 넣은 것). 정수 스킬 등 그림이 없으면 예전 임시 그림
local function iconOf(skill): string?
	return skill.icon or (skill.id and IconAssets.skill[skill.id]) or nil
end

-- parent 안에 아이콘 칸을 만든다. 반환: { frame, set(skill?) }
-- 칸 가장자리를 어둡게(가운데만 살짝 밝게): 네 변에 안쪽으로 옅어지는 검은 띠
local function vignette(frame: Frame, width: number, z: number)
	for _, side in { "top", "bottom", "left", "right" } do
		local vertical = side == "top" or side == "bottom"
		local f = new("Frame", {
			Name = "Edge", BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = z, Parent = frame,
			Size = if vertical then UDim2.new(1, 0, 0, width) else UDim2.new(0, width, 1, 0),
			AnchorPoint = if side == "bottom" then Vector2.new(0, 1) elseif side == "right" then Vector2.new(1, 0) else Vector2.zero,
			Position = if side == "bottom" then UDim2.fromScale(0, 1) elseif side == "right" then UDim2.fromScale(1, 0) else UDim2.new(),
		})
		new("UIGradient", {
			Rotation = ({ top = 90, bottom = 270, left = 0, right = 180 })[side],
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) }),
			Parent = f,
		})
	end
end

function SkillIcon.create(parent: Instance, props)
	if props.fill then
		-- 칸을 꽉 채우는 은은한 배경 아이콘(시안 B). props: ZIndex, edge(가장자리 띠 폭)
function SkillIcon.createFill(parent: Instance, props)
	local z = props.ZIndex or 1
	local frame = new("Frame", { Name = "SkillIcon", Size = UDim2.fromScale(1, 1), BackgroundColor3 = UIKit.C.WELL, BorderSizePixel = 0, ZIndex = z, Parent = parent })
	local image = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ScaleType = Enum.ScaleType.Crop, ZIndex = z, Parent = frame })
	local glyph = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		TextScaled = true, FontFace = UIKit.FontHeavy, ZIndex = z, Parent = frame,
	})
	new("UITextSizeConstraint", { MaxTextSize = 44, Parent = glyph })
	vignette(frame, props.edge or 14, z)
	local api = { frame = frame }
	function api.set(skill, dim: boolean?)
		if not skill then
			frame.Visible = false
			return
		end
		frame.Visible = true
		local c = colorOf(skill)
		frame.BackgroundColor3 = c:Lerp(Color3.new(0, 0, 0), 0.72)
		local icon = iconOf(skill)
		for _, e in frame:GetChildren() do
			if e.Name == "Edge" then
				e.Visible = icon == nil -- 그림엔 틀 A 가 있으니 가장자리 띠는 뺀다
			end
		end
		frame.BackgroundTransparency = if icon then 1 else 0
		if icon then
			image.Image = icon
			image.ScaleType = Enum.ScaleType.Fit
			image.Visible = true
			image.ImageTransparency = if dim then 0.55 else 0 -- 12-18 밤: 진짜 그림은 또렷하게(예전 0.5 는 임시 그림용)
			glyph.Text = ""
		else
			image.Visible = false
			glyph.Text = string.sub(skill.name or "?", 1, utf8.offset(skill.name or "?", 2) - 1)
			glyph.TextColor3 = c
			glyph.TextTransparency = if dim then 0.8 else 0.5
		end
	end
	return api
end

return SkillIcon.createFill(parent, props)
	end
	local frame = new("Frame", {
		Name = "SkillIcon", AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5), Position = props.Position, Size = UDim2.fromOffset(props.size, props.size),
		BackgroundColor3 = UIKit.C.WELL, BorderSizePixel = 0, ZIndex = props.ZIndex or 2, Parent = parent,
	})
	new("UICorner", { CornerRadius = UDim.new(0, math.floor(props.size * 0.18)), Parent = frame })
	local stroke = new("UIStroke", { Thickness = 1, Transparency = 0.3, Color = UIKit.C.INNER, Parent = frame })
	local image = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = frame.ZIndex + 1, Parent = frame })
	new("UICorner", { CornerRadius = UDim.new(0, math.floor(props.size * 0.18)), Parent = image })
	local glyph = UIKit.outline(UIKit.text({ Size = UDim2.fromScale(1, 1), TextSize = math.floor(props.size * 0.5), FontFace = UIKit.FontHeavy, ZIndex = frame.ZIndex + 1, Parent = frame }))
	local api = { frame = frame }
	function api.set(skill, dim: boolean?)
		if not skill then
			frame.Visible = false
			return
		end
		frame.Visible = true
		local c = colorOf(skill)
		local icon = iconOf(skill)
		if icon then
			image.Image = icon
			image.Visible = true
			glyph.Text = ""
		else
			image.Visible = false
			glyph.Text = string.sub(skill.name or "?", 1, utf8.offset(skill.name or "?", 2) - 1)
			glyph.TextColor3 = c:Lerp(Color3.new(1, 1, 1), 0.55)
		end
		frame.BackgroundColor3 = c:Lerp(Color3.new(0, 0, 0), 0.55)
		stroke.Color = c
		stroke.Enabled = icon == nil -- 그림엔 금테가 있으니 칸 선은 뺀다
		frame.BackgroundTransparency = if icon then 1 elseif dim then 0.5 else 0
		glyph.TextTransparency = if dim then 0.5 else 0
		image.ImageTransparency = if dim then 0.5 else 0
	end
	return api
end

return SkillIcon
