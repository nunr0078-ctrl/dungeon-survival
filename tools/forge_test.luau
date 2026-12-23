-- 강화 연출 시험 도우미(Studio 에서만): ReplicatedStorage 에 ModuleScript "ForgeTest" 로 넣고, 플레이 중 Client 에서
--   _G.T = require(game.ReplicatedStorage.ForgeTest)  _G.T.ready()
--   _G.T.run("guarded", 8, { slot = "weapon", kind = "sword", tier = 4, level = 11 })   -- success fail down destroyed guarded held
--   _G.T.meter(...) = run + 카메라가 얼마나 흔들렸는지(기울기 도 · 화각 · 한 장면 사이 이동 %)
-- **저장·퍼블리시 전에 반드시 지울 것**
local M = {}
local p = game.Players.LocalPlayer
function M.ready()
	local pg = p:WaitForChild("PlayerGui")
	local t0 = os.clock()
	while os.clock() - t0 < 120 do
		local ts = pg:FindFirstChild("TitleScreen")
		if ts then
			ts:SetAttribute("DevSkip", true)
		end
		if not ts and not pg:FindFirstChild("LoadingScreen") and p:GetAttribute("DataLoaded") then
			break
		end
		task.wait(0.3)
	end
	task.wait(2)
	for _, g in pg:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled and g.Name ~= "EnhMock" then
			g.Enabled = false
		end
	end
	M.S = require(p.PlayerScripts.Client.ForgeStage).open({})
	M.S.setItem({ slot = "weapon", kind = "sword", tier = 4, level = 7 })
	task.wait(1.5)
	return "ok"
end
function M.run(kind, to, it)
	if it then
		M.S.setItem(it)
		task.wait(0.4)
	end
	local d = false
	M.S.play(kind, { to = to }, function()
		d = true
	end)
	local t = os.clock()
	repeat
		task.wait()
	until d or os.clock() - t > 16
	return os.clock() - t
end
function M.meter(kind, to, it)
	local cam = workspace.CurrentCamera
	local log = {}
	local cn = game:GetService("RunService").RenderStepped:Connect(function()
		local _, _, rz = cam.CFrame:ToOrientation()
		local sp = cam:WorldToViewportPoint(M.S.root + Vector3.new(0, 3.2, 0))
		table.insert(log, { math.deg(rz), sp.Y / cam.ViewportSize.Y * 100, cam.FieldOfView })
	end)
	local d = M.run(kind, to, it)
	cn:Disconnect()
	local r, f0, f1, jump = 0, 99, 0, 0
	for i = 2, #log do
		local a, b = log[i - 1], log[i]
		r = math.max(r, math.abs(b[1]))
		f0, f1 = math.min(f0, b[3]), math.max(f1, b[3])
		jump = math.max(jump, math.abs(b[2] - a[2]))
	end
	return string.format("%s %.2fs 기울기 %.2f도 화각 %.1f~%.1f 튐 %.1f%%", kind, d, r, f0, f1, jump)
end
return M
