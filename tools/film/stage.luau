-- 창 장면에 넣을 내용 차리기(플레이 중 Server 에서). 게임에는 안 들어감 · 내 기록은 안 바뀜(내 화면에만 보여 줌)
--   창을 열면 서버가 진짜 기록을 보내 주는데, 그 바로 뒤에 여기서 차린 내용을 한 번 더 보내 덮는다. _G.fake[이름] = 보낼 것(nil 이면 안 덮음)
--   이름: codex 도감 · bounty 수배지 · board 모집 글 · market 내 매물 · party 파티 · hall 명예의 전당
local p = game.Players:GetPlayers()[1]
local RS = game.ReplicatedStorage
local R = RS:WaitForChild("Remotes")
local Codex = require(RS.Shared.Config.Codex)
local Ess = require(RS.Shared.Config.Essences)
_G.fake = _G.fake or {}

-- 도감: 1~3층은 다 채우고 깊은 층은 군데군데 물음표
do
	local kills, ess, done = {}, {}, {}
	local rnd = Random.new(7)
	for _, ch in Codex.chapters do
		local full = ch.floor > 0 and ch.floor <= 3 and ch.kind ~= "rift"
		for _, id in ch.mons do
			if full or ch.floor <= 3 or rnd:NextNumber() > 0.22 then
				kills[id] = kills[id] or rnd:NextInteger(3, 420)
				if Ess.byMonster[id] and rnd:NextNumber() < 0.75 then
					ess[Ess.byMonster[id]] = true
				end
			end
		end
		if full then
			done[ch.id] = os.time()
		end
	end
	for id, e in Ess.list do
		if not e.hidden and rnd:NextNumber() < 0.6 then
			ess[id] = true
		end
	end
	_G.fake.codex = { kills = kills, ess = ess, done = done, claimed = done }
end
_G.fake.bounty = {
	list = { { id = p.UserId, rank = 1, name = p.DisplayName, notoriety = 87, bounty = 2450000 } },
	me = { mark = true, rank = 1, notoriety = 87, bounty = 2450000, cost = 4450000 },
}
_G.fake.board = {
	{ leader = 11, name = "새벽라면", level = 34, job = "Archer", goal = 1, min = 25, max = 45, n = 2, cap = 4 },
	{ leader = 12, name = "고구마맛탕", level = 58, job = "Warrior", goal = 2, min = 50, max = 70, n = 3, cap = 4, far = true },
	{ leader = 13, name = "달빛산책", level = 61, job = "Mage", goal = 3, min = 50, max = 70, n = 1, cap = 4 },
	{ leader = 14, name = "느긋한거북이", level = 22, job = "Rogue", goal = 1, min = 10, max = 30, n = 2, cap = 4, far = true },
	{ leader = 15, name = "문어빵세개", level = 73, job = "Archer", goal = 4, min = 60, max = 100, n = 3, cap = 4, far = true },
	{ leader = 16, name = "겨울곰", level = 47, job = "Warrior", goal = 5, min = 1, max = 100, n = 1, cap = 4 },
}
local after = {
	CodexAction = { sync = { "CodexSync", "codex" } },
	BountyAction = { open = { "BountySync", "bounty" } },
	BoardAction = { list = { "BoardSync", "board" } },
	PartyAction = { sync = { "PartySync", "party" } },
	MarketAction = { mine = { "MarketSync", "market" } },
	HallAction = { info = { "HallInfo", "hall" } },
}
if _G.fakeConns then
	for _, c in _G.fakeConns do
		c:Disconnect()
	end
end
_G.fakeConns = {}
_G.fakeSend = function(name)
	for _, acts in after do
		for _, t in acts do
			if t[2] == name and _G.fake[name] then
				R[t[1]]:FireClient(p, _G.fake[name])
			end
		end
	end
end
for remote, acts in after do
	table.insert(_G.fakeConns, R[remote].OnServerEvent:Connect(function(who, act)
		local t = acts[act]
		if who == p and t and _G.fake[t[2]] then
			for _, w in { 0.03, 0.12, 0.35 } do -- 진짜 답이 늦게 와도 덮이게
				task.wait(w)
				R[t[1]]:FireClient(p, _G.fake[t[2]])
			end
		end
	end))
end
---------------------------------------------------------------- 몬스터 세우기 · Client 에서 부르기
--   _G.bare() 아바타 옷 · _G.mobs("Goblin", { 자리, … }, 보는 곳)  몬스터를 그 자리에 세워 둠(멈춘 채) · _G.loose() 풀어 주기
--   Client 의 _G.call("mobs", …) 처럼 여기 _G 함수를 이름으로 부를 수 있음(scene.luau)
local held = {}
_G.mobs = function(id, spots, face)
	local cmd = game.ServerStorage:WaitForChild("DevCommand")
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	for _, at in spots do
		local seen = {}
		for _, m in workspace.Monsters:GetChildren() do
			seen[m] = true
		end
		cmd:Fire(p, "/spawn " .. id)
		local new, t0 = nil, os.clock()
		while not new and os.clock() - t0 < 1.5 do -- 나올 때까지 기다림
			task.wait()
			for _, m in workspace.Monsters:GetChildren() do
				if m:IsA("Model") and not seen[m] and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart) then
					new = m
				end
			end
		end
		for _, m in { new } do
			local r = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
			if r then
				rp.FilterDescendantsInstances = { workspace.Monsters, p.Character }
				local g = workspace:Raycast(at + Vector3.new(0, 12, 0), Vector3.new(0, -40, 0), rp)
				local bottom = r.Position.Y - (m:GetBoundingBox().Position.Y - m:GetExtentsSize().Y / 2)
				local to = Vector3.new(at.X, (g and g.Position.Y or at.Y) + bottom, at.Z)
				r.Anchored = true
				m:PivotTo(CFrame.lookAt(to, Vector3.new(face.X, to.Y, face.Z)) * r.CFrame:ToObjectSpace(m:GetPivot()))
				table.insert(held, r)
			end
		end
	end
end
_G.loose = function()
	for _, r in held do
		if r.Parent then
			r.Anchored = false
		end
	end
	table.clear(held)
end
-- 내 아바타 옷 그대로 보이게(사용자 12-25 「내 캐릭터는 원래 아바타 옷 입고」). 갑옷은 Client 에서 Remotes.LookAction:FireServer("hide", true) 로 숨김
_G.bare = function()
	local model = game.Players:CreateHumanoidModelFromUserId(p.UserId)
	local want = {}
	for class, key in { Shirt = "ShirtTemplate", Pants = "PantsTemplate" } do
		local w = model:FindFirstChildOfClass(class)
		want[class] = w and { key, w[key] }
	end
	model:Destroy()
	if _G.bareConn then
		_G.bareConn:Disconnect()
	end
	_G.bareConn = game:GetService("RunService").Heartbeat:Connect(function()
		for class, w in want do
			local cur = p.Character and p.Character:FindFirstChildOfClass(class)
			if cur and cur[w[1]] ~= w[2] then
				cur[w[1]] = w[2]
			end
		end
	end)
end
local ev = RS:FindFirstChild("FilmCall") or Instance.new("RemoteEvent")
ev.Name, ev.Parent = "FilmCall", RS
if _G.callConn then
	_G.callConn:Disconnect()
end
_G.callConn = ev.OnServerEvent:Connect(function(who, name, ...)
	if who == p and type(_G[name]) == "function" then
		_G[name](...)
	end
end)
return "stage ok"
