-- 흰 방에서 평타 세트를 「연결된 콤보」로 본다(12-16 무기별 평타 검수). lab.lua 내용 뒤에 붙여 Client 에서 실행.
--   더미 손에는 내 캐릭터가 실제로 든 무기(HeldWeapon)를 복제해 쥐어 준다 → 철퇴·창·장검 길이 그대로
--   SET = { {up, legs}, … } · GAP = 실제 공격 간격(초) · ANG = { {이름, 각도, 높이}, … }
local SET = __SET__
local GAP = __GAP__
local TITLE = "__TITLE__"
local RATE_HI = __RATEHI__
local ANG = { { "앞 대각", 45, 4 }, { "오른쪽", 90, 3 }, { "뒤(플레이 시점)", 180, 12 }, { "왼쪽", 270, 3 } }
LAB.setup("None")
local d = workspace.AnimLab.LabDummy
local mine = game.Players.LocalPlayer.Character:FindFirstChild("HeldWeapon")
if mine then
	mine.Archivable = true
	local w = mine:Clone()
	local gw = w:FindFirstChild("GripWeld", true)
	if gw then
		gw.Part0 = d.RightHand
	end
	w.Parent = d
end
local an = d.Humanoid.Animator
local tracks = {}
for i, pair in SET do
	tracks[i] = {}
	for _, id in pair do
		local a = Instance.new("Animation")
		a.AnimationId = id
		local t = an:LoadAnimation(a)
		local t0 = os.clock()
		while t.Length <= 0 and os.clock() - t0 < 6 do
			task.wait()
		end
		t.Priority = Enum.AnimationPriority.Action2 -- 게임처럼 무기 든 자세(Action) 위
		table.insert(tracks[i], t)
	end
end
local speed = math.clamp(0.55 / GAP, 0.85, RATE_HI)
local label = game.Players.LocalPlayer.PlayerGui.AnimLabGui.TextLabel
for _, ang in ANG do
	camAt(ang[2], ang[3])
	label.Text = string.format("%s  ·  %s  ·  간격 %.2f초", TITLE, ang[1], GAP)
	task.wait(0.4)
	for i = 1, #SET do
		for _, t in tracks[i] do
			t:Play(0.07, 1, speed)
		end
		if i > 1 then
			for _, t in tracks[i - 1] do
				t:Stop(0.07)
			end
		end
		task.wait(if i == #SET then tracks[i][1].Length / speed + 0.3 else GAP)
	end
	for _, t in tracks[#SET] do
		t:Stop(0.07)
	end
	task.wait(0.3)
end
return "done"
