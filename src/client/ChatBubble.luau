-- 머리 위 말풍선 채팅 (7단계, 12-11 사용자 확정: 2 게임 색 — 어두운 판 · 금빛 안쪽선 · 게임 글꼴)
--   로블록스 TextChatService 말풍선을 그대로 쓰고 모양만 바꾼다(테두리는 UIStroke 가 안 먹어서 9-slice 그림으로)
--   그림: assets/ui/bubble_9slice.png → 에셋 77449090833396
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local UITheme = require(ReplicatedStorage.Shared.Config.UITheme)

local C = UIKit.C
local ChatBubble = {}

local IMAGE = "rbxassetid://77449090833396"
local VIP_IMAGE = "rbxassetid://115685667962935" -- VIP(12-11 8단계): 밝은 금테(assets/ui/bubble_vip_9slice.png)
local VIP_TEXT = Color3.fromRGB(240, 212, 140)

local function child(parent: Instance, class: string)
	local c = parent:FindFirstChildOfClass(class)
	if not c then
		c = Instance.new(class)
		c.Parent = parent
	end
	return c
end

function ChatBubble.start()
	local cfg = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
	if not cfg then
		return
	end
	cfg.Enabled = true
	cfg.BackgroundColor3 = C.PANEL
	cfg.BackgroundTransparency = 0.06
	cfg.TextColor3 = C.TEXT
	cfg.FontFace = UITheme.Bold
	cfg.TextSize = 17
	cfg.TailVisible = true
	cfg.BubbleDuration = 12
	cfg.MaxBubbles = 3
	cfg.MaxDistance = 90
	cfg.MinimizeDistance = 45
	child(cfg, "UICorner").CornerRadius = UDim.new(0, 5)
	local pad = child(cfg, "UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	local img = child(cfg, "ImageLabel")
	img.Image = IMAGE
	img.ScaleType = Enum.ScaleType.Slice
	img.SliceCenter = Rect.new(10, 10, 54, 54)
	img.SliceScale = 1
	img.ImageColor3 = Color3.new(1, 1, 1)
	img.ImageTransparency = 0

	-- VIP(12-11 8단계): 채팅창은 이름 앞 금빛 [VIP] + 금색 글, 말풍선은 금색 글 + 밝은 금테
	local Players = game:GetService("Players")
	local function isVip(message: TextChatMessage): boolean
		local src = message.TextSource
		local p = src and Players:GetPlayerByUserId(src.UserId)
		return p ~= nil and p:GetAttribute("Pass_VIP") == true
	end
	TextChatService.OnIncomingMessage = function(message: TextChatMessage)
		if not isVip(message) then
			return nil
		end
		local props = Instance.new("TextChatMessageProperties")
		props.PrefixText = '<font color="#E8C877">[VIP]</font> ' .. message.PrefixText
		props.Text = string.format('<font color="#%s">%s</font>', VIP_TEXT:ToHex(), message.Text)
		return props
	end
	TextChatService.OnBubbleAdded = function(message: TextChatMessage)
		if not isVip(message) then
			return nil
		end
		local props = Instance.new("BubbleChatMessageProperties")
		props.TextColor3 = VIP_TEXT
		local vimg = Instance.new("ImageLabel")
		vimg.Image = VIP_IMAGE
		vimg.ScaleType = Enum.ScaleType.Slice
		vimg.SliceCenter = Rect.new(10, 10, 54, 54)
		vimg.BackgroundTransparency = 1
		vimg.Parent = props
		return props
	end
end

return ChatBubble
