-- 던전 한 판(런) 클라이언트
--   지금: 판 시작·끝·쓰러짐 알림, 내 몸의 「일으켜 세우기」 표시는 내 화면에서 숨김
--   진행 표시(30분 시계)·층 이름 연출·쓰러짐 화면은 시안 컨펌 뒤 여기에 붙인다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Toast = require(script.Parent.Toast)

local player = Players.LocalPlayer
local RunClient = {}

local function hideOwnRevive(ch: Model)
	ch.DescendantAdded:Connect(function(d)
		if d:IsA("ProximityPrompt") and d.Name == "RevivePrompt" then
			d.Enabled = false -- 나는 나를 못 일으킨다(이 화면에서만 끔)
		end
	end)
end

function RunClient.start()
	if player.Character then
		hideOwnRevive(player.Character)
	end
	player.CharacterAdded:Connect(hideOwnRevive)

	Remotes.RunEvent.OnClientEvent:Connect(function(e)
		if type(e) ~= "table" then
			return
		end
		if e.t == "down" then
			Toast.show(string.format("쓰러졌다 · %d초 안에 파티원이 일으켜 세워야 한다", e.seconds or 15), "warn")
		elseif e.t == "revived" then
			Toast.show(if e.by then e.by .. "이(가) 일으켜 세웠다" else "다시 일어났다", "reward")
		elseif e.t == "end" then
			local lost = ""
			if (e.lostMs or 0) > 0 or (e.lostEss or 0) > 0 then
				lost = string.format(" · 마석 −%d, 정수 −%d", e.lostMs or 0, e.lostEss or 0)
			end
			if e.reason == "timeout" then
				Toast.show("30분이 지났다 · 광장으로 귀환" .. lost, "warn")
			elseif e.reason == "death" then
				Toast.show("광장에서 눈을 떴다 · 이번 판 파밍물은 쓰러진 자리에" .. lost, "warn")
			elseif e.reason == "clear" then
				Toast.show("10층 돌파 · 광장으로 귀환", "reward")
			elseif e.reason == "escape" then
				Toast.show("귀환 포탈 · 광장으로", "reward")
			end
		end
	end)
end

return RunClient
