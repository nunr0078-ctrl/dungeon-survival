-- 파티장 따라가기(12-23 사용자 「파티장이 들어가면 파티장이 들어가는 곳으로 파티원이 다 같이 들어가지게」)
--   ① 마을 포탈: 파티장이 들어가면 같은 마을의 파티원도 함께 던전으로(ServerService 가 같은 접속 코드로 옮긴다)
--   ② 던전 1층: 시작 자리는 원작처럼 무작위지만 파티원은 파티장 곁에서 시작
--   ③ 다음 층 포탈: 파티장이 넘어가면 앞 층에 있는 파티원이 3초 뒤 파티장 곁으로(뒤로 돌아가는 건 안 끌고 감)
--   쓰러진 사람·균열 안에 있는 사람은 그대로 둔다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PartyService = require(script.Parent.PartyService)
local DungeonRun = require(script.Parent.DungeonRunService)
local SafeSpot = require(script.Parent.SafeSpot)

local PartyFollow = {}
PartyFollow.START_WINDOW = 90 -- 1층: 이 시간(초) 안에 들어온 사람끼리 모은다

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind)
end

local function rootOf(p: Player): BasePart?
	local ch = p.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	return if hum and hum.Health > 0 then ch:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end

-- 이 사람이 파티장이면 이 서버에 있는 나머지 파티원
function PartyFollow.followers(leader: Player): { Player }
	local party = PartyService.partyOf(leader)
	local out = {}
	if party and party.leader == leader.UserId then
		for _, uid in party.members do
			local p = Players:GetPlayerByUserId(uid)
			if p and p ~= leader then
				table.insert(out, p)
			end
		end
	end
	return out
end

local function canMove(p: Player): boolean
	local r = rootOf(p)
	return r ~= nil and not r.Anchored and not p:GetAttribute("DownedUntil") and not p:GetAttribute("RiftType") and (p:GetAttribute("Job") or "") ~= ""
end

-- p 를 leader 곁(둘레 5칸, 막힌 곳이면 같은 자리)으로
local function bring(p: Player, leader: Player, floor: number, region: string?)
	local lr = rootOf(leader)
	if not lr or not canMove(p) or leader:GetAttribute("RunFloor") ~= floor then
		return
	end
	pcall(p.RequestStreamAroundAsync, p, lr.Position, 3)
	lr = rootOf(leader)
	local ch = p.Character
	if not lr or not ch or not canMove(p) then
		return
	end
	local a = math.random() * math.pi * 2
	local off = Vector3.new(math.cos(a), 0, math.sin(a)) * 5
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { ch, leader.Character :: Model }
	if workspace:Raycast(lr.Position, off * 1.4, params) or not workspace:Raycast(lr.Position + off, Vector3.new(0, -12, 0), params) then
		off = Vector3.zero
	end
	local to = SafeSpot.near(lr.Position + off, nil, lr.Position, 8) or lr.Position + Vector3.new(0, 0.5, 0)
	ch:PivotTo(CFrame.new(to) * lr.CFrame.Rotation)
	if not DungeonRun.inRun(p) then
		DungeonRun.start(p)
	end
	if p:GetAttribute("RunFloor") ~= floor then
		DungeonRun.setFloor(p, floor, region)
	end
end
PartyFollow.bring = bring

local function onFloor(player: Player, floor: number, region: string?)
	-- 파티장이 층에 들어섬 → 뒤에 있는 파티원
	for _, p in PartyFollow.followers(player) do
		local pf = p:GetAttribute("RunFloor")
		if floor == 1 then
			local at = p:GetAttribute("FloorAt")
			if pf == 1 and type(at) == "number" and math.abs((player:GetAttribute("FloorAt") or at) - at) < PartyFollow.START_WINDOW then
				task.delay(1, bring, p, player, 1, region) -- 파티원이 먼저 도착해 있었음
			elseif pf == nil and canMove(p) then
				task.delay(1, bring, p, player, 1, region) -- 같은 서버 광장(스튜디오 등)
			end
		elseif type(pf) == "number" and pf < floor and canMove(p) then
			notify(p, string.format("파티장이 %d층으로 · 3초 뒤 함께 이동", floor))
			task.delay(3, function()
				if p.Parent and player.Parent and (p:GetAttribute("RunFloor") or 99) < floor then
					bring(p, player, floor, region)
				end
			end)
		end
	end
	-- 파티원이 1층에 늦게 도착 → 파티장 곁으로
	if floor == 1 then
		local party = PartyService.partyOf(player)
		local leader = party and party.leader ~= player.UserId and Players:GetPlayerByUserId(party.leader)
		if leader and leader:GetAttribute("RunFloor") == 1 then
			local at = leader:GetAttribute("FloorAt")
			if type(at) == "number" and math.abs((player:GetAttribute("FloorAt") or at) - at) < PartyFollow.START_WINDOW then
				task.delay(1, bring, player, leader, 1, region)
			end
		end
	end
end

function PartyFollow.start()
	table.insert(DungeonRun.floorListeners, onFloor)
end

return PartyFollow
