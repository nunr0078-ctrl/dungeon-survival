-- 동작 검수 방: 여러 동작을 6방향으로 차례로 튼다(동작 사이 0.4초 검은 화면 = 파일 자르는 표시). lab.lua 의 setup 뒤에 Client 에서.
--   LIST = { {이름, {id, …}, 반복?, 반복 시간} , … }
local LIST = __LIST__
local ORIGIN = Vector3.new(0, 3000, 0)
local ANGLES = { { "정면", 0, 3.2 }, { "앞 대각", 45, 3.2 }, { "오른쪽", 90, 3.2 }, { "뒤(플레이 시점)", 180, 4.4 }, { "왼쪽", 270, 3.2 }, { "위", 0, 99 } }
local f = workspace.AnimLab
local d = f.LabDummy
local gui = game.Players.LocalPlayer.PlayerGui.AnimLabGui
local label = gui.TextLabel
local black = gui:FindFirstChild("Black") or Instance.new("Frame")
black.Name = "Black"
black.Size = UDim2.fromScale(1, 1)
black.BackgroundColor3 = Color3.new(0, 0, 0)
black.ZIndex = 10
black.Visible = false
black.Parent = gui
local an = d.Humanoid.Animator
local done = {}
for _, item in LIST do
	local name, ids, loop, hold = item[1], item[2], item[3], item[4] or 2
	black.Visible = true
	local tracks = {}
	for _, id in ids do
		local a = Instance.new("Animation")
		a.AnimationId = id
		local t = an:LoadAnimation(a)
		-- 12-14 새벽: 동작에 구워 둔 우선순위 그대로(무기 든 자세 Action 이 대기·달리기 위에 겹치는지 보려고)
		table.insert(tracks, t)
	end
	local t0 = os.clock()
	while tracks[1].Length <= 0 and os.clock() - t0 < 5 do
		task.wait()
	end
	task.wait(0.4)
	black.Visible = false
	local len = tracks[1].Length
	for _, g in ANGLES do
		if g[3] > 50 then
			f:SetAttribute("Cam", CFrame.lookAt(ORIGIN + Vector3.new(0, 15, 0.01), ORIGIN))
		else
			local y = math.rad(g[2])
			f:SetAttribute("Cam", CFrame.lookAt(ORIGIN + Vector3.new(math.sin(y) * 10, g[3], -math.cos(y) * 10), ORIGIN + Vector3.new(0, 2.6, 0)))
		end
		label.Text = string.format("%s  ·  %s  ·  %.2f초", name, g[1], len)
		task.wait(0.3)
		for _, t in tracks do
			t.Looped = loop == true
			t:Play(0, 1, 1)
		end
		task.wait(if loop then hold else len + 0.4)
		for _, t in tracks do
			t:Stop(0)
		end
		task.wait(0.2)
	end
	for _, t in tracks do
		t:Destroy()
	end
	table.insert(done, string.format("%s %.2f", name, len))
end
black.Visible = true
task.wait(0.4)
black.Visible = false
return table.concat(done, " / ")
