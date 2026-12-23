-- 마을 ↔ 던전 서버 옮기기 화면 (7단계, 12-11)
--   · 서버가 { t = "teleport", to = "dungeon"|"hard"|"town" } 을 보내면: 검은 화면 + 「던전으로 들어가는 중…」을 띄우고
--     로블록스 이동 화면으로도 건다(SetTeleportGui) — 옮겨 가는 동안 같은 화면이 이어진다
--   · { t = "teleportFail" } 이면 걷는다
--   · 마을에 도착했는데 텔레포트 데이터에 결산이 있으면: 로딩 화면이 걷힌 뒤 결산창을 띄운다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RunSummary = require(script.Parent.RunSummary)

local new = UIKit.new
local C = UIKit.C

local TransferClient = {}
local player = Players.LocalPlayer
local cover: ScreenGui? = nil

local TEXT = {
	dungeon = "던전으로 들어가는 중…",
	hard = "하드 던전으로 들어가는 중…",
	town = "마을로 돌아가는 중…",
	party = "파티장이 있는 마을로 가는 중…",
}

local function makeCover(to: string): ScreenGui
	local g = new("ScreenGui", { Name = "TransferCover", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 900 })
	local bg = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 7, 10), BorderSizePixel = 0, Parent = g })
	new("UIGradient", {
		Color = ColorSequence.new(if to == "hard" then Color3.fromRGB(70, 18, 20) else Color3.fromRGB(46, 30, 70), Color3.fromRGB(6, 5, 8)),
		Rotation = 90, Parent = bg,
	})
	local title = UIKit.outline(UIKit.text({
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.9, 0.12),
		FontFace = UIKit.FontHeavy, Text = "DUNGEON SURVIVAL", TextScaled = true, TextColor3 = Color3.fromRGB(236, 206, 140), Parent = bg,
	}))
	new("UITextSizeConstraint", { MaxTextSize = 90, Parent = title })
	UIKit.outline(UIKit.text({
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromOffset(600, 30),
		Text = TEXT[to] or TEXT.dungeon, TextSize = 22, TextColor3 = C.DIM, Parent = bg,
	}))
	return g
end

local function hideCover()
	if cover then
		local g = cover
		cover = nil
		for _, d in g:GetDescendants() do
			if d:IsA("Frame") then
				TweenService:Create(d, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
			elseif d:IsA("TextLabel") then
				TweenService:Create(d, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
			end
		end
		task.delay(0.35, function()
			g:Destroy()
		end)
	end
end

function TransferClient.start()
	Remotes.RunEvent.OnClientEvent:Connect(function(e)
		if type(e) ~= "table" then
			return
		end
		if e.t == "teleport" then
			hideCover()
			cover = makeCover(e.to)
			cover.Parent = player:WaitForChild("PlayerGui")
			pcall(function()
				TeleportService:SetTeleportGui(makeCover(e.to))
			end)
		elseif e.t == "teleportFail" then
			hideCover()
		end
	end)
	-- 마을에 도착: 텔레포트 데이터의 결산창
	local td = TeleportService:GetLocalPlayerTeleportData()
	if type(td) == "table" and type(td.summary) == "table" then
		task.spawn(function()
			local pg = player:WaitForChild("PlayerGui")
			local t0 = os.clock()
			while pg:FindFirstChild("LoadingScreen") and os.clock() - t0 < 60 do
				task.wait(0.3)
			end
			task.wait(0.6)
			RunSummary.show(td.summary)
		end)
	end
end

return TransferClient
