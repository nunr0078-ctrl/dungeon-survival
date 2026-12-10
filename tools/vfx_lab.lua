local RunService = game:GetService("RunService")
local pl = game.Players.LocalPlayer
local Vfx = require(pl.PlayerScripts.Client.Vfx)
_G.DSVfx = Vfx
local Kit = Vfx.Kit
local base = Vector3.new(0, 1.1, 42)
_G.DSBase = base
_G.DSCamCF = nil
pcall(function() RunService:UnbindFromRenderStep("DSLabCam") end)
RunService:BindToRenderStep("DSLabCam", Enum.RenderPriority.Last.Value, function()
	if _G.DSCamCF then workspace.CurrentCamera.CFrame = _G.DSCamCF end
end)
_G.DSCam = function(from, to) _G.DSCamCF = from and CFrame.lookAt(from, to) or nil end
-- 여러 이펙트를 줄마다, 줄 안에서는 시간차로(왼쪽이 가장 이른 장면)
_G.DSGrid = function(names, S, delta, arg, n, gap, rowGap, extra, dir)
	n = n or 4; gap = gap or 9.5; rowGap = rowGap or 11
	local rows = #names
	local zc = -(rows - 1) * rowGap / 2
	_G.DSCam(base + Vector3.new(0, 10 + rows * 5, 20 + rows * 3), base + Vector3.new(0, 2, zc * 0.8))
	Kit.SLOW = S
	for ri, name in names do
		local z = -(ri - 1) * rowGap + (rows - 1) * rowGap * 0.25
		for k = 0, n - 1 do
			task.delay((n - 1 - k) * delta * S, function()
				Vfx.play(name, base + Vector3.new((k - (n - 1) / 2) * gap, 0, z), dir or Vector3.new(0, 0, -1), arg)
			end)
		end
	end
	task.wait((n - 1) * delta * S + (extra or 0.03) * S)
end
-- 이름들을 옆으로 나란히 한꺼번에: t 초(이펙트 시간) 뒤
_G.DSRow = function(names, S, t, gap, arg, camUp, camBack, z0, lookZ, dir)
	gap = gap or 8
	local n = #names
	_G.DSCam(base + Vector3.new(0, camUp or 14, camBack or 24), base + Vector3.new(0, 2, lookZ or -6))
	Kit.SLOW = S
	for k, name in names do
		Vfx.play(name, base + Vector3.new((k - 1 - (n - 1) / 2) * gap, 0, z0 or 8), dir or Vector3.new(0, 0, -1), arg)
	end
	task.wait(t * S)
end
