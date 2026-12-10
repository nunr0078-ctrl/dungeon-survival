-- 전투 애니메이션 재생 (12-11)
--   서버가 인정한 공격(이벤트)에 맞춰 내 캐릭터에 튼다 → 다른 사람 화면에는 로블록스가 알아서 복제해 준다
--   타격 표시(Hit 마커) 시점에 onHit 을 부른다 = 이펙트·소리·흔들림이 칼이 닿는 순간에 맞음 (VFX_GUIDE 4번)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Anims = require(ReplicatedStorage.Shared.Config.Anims)

local AnimPlay = {}
local player = Players.LocalPlayer
local tracks: { [string]: AnimationTrack } = {}
local owner: Model? = nil
local playing: { AnimationTrack } = {}

local function humanoid(): Humanoid?
	local ch = player.Character
	return ch and ch:FindFirstChildOfClass("Humanoid")
end

local function track(id: string): AnimationTrack?
	local ch = player.Character
	local hum = humanoid()
	if not ch or not hum then
		return nil
	end
	if owner ~= ch then -- 캐릭터가 새로 생기면 다시 싣는다
		owner = ch
		tracks = {}
		playing = {}
	end
	local t = tracks[id]
	if not t then
		local animator = hum:FindFirstChildOfClass("Animator")
		if not animator then
			return nil
		end
		local a = Instance.new("Animation")
		a.AnimationId = id
		local ok, res = pcall(animator.LoadAnimation, animator, a)
		if not ok then
			return nil
		end
		t = res
		tracks[id] = t
	end
	return t
end

-- 미리 실어 두기(처음 칠 때 늦게 나오지 않게)
function AnimPlay.preload(job: string)
	for _, id in Anims.ids(job) do
		track(id)
	end
end

-- 그 직업 n 번째 기본 공격의 표 항목(없으면 nil)
function AnimPlay.entry(job: string, n: number?)
	local set = Anims.basic[job]
	return set and n and set[n] or nil
end

-- 내 캐릭터에 기본 공격 동작을 튼다. gap = 이번 공격 간격(초). 틀었으면 true
function AnimPlay.basic(job: string, n: number, gap: number?, onHit: (() -> ())?): boolean
	local a = AnimPlay.entry(job, n)
	local hum = humanoid()
	if not a or not hum then
		return false
	end
	local up = track(a.up)
	if not up or up.Length <= 0 then -- 아직 못 받았으면 이번엔 동작 없이
		return false
	end
	local speed = math.clamp(Anims.BASE_INTERVAL / math.max(gap or Anims.BASE_INTERVAL, 0.05), 0.85, 2.2)
	for _, t in playing do
		t:Stop(0.04)
	end
	playing = { up }
	up:Play(0.04, 1, speed)
	if a.legs and hum.MoveDirection.Magnitude < 0.1 and hum.FloorMaterial ~= Enum.Material.Air then -- 서 있을 때만 하체도
		local legs = track(a.legs)
		if legs and legs.Length > 0 then
			legs:Play(0.04, 1, speed)
			table.insert(playing, legs)
		end
	end
	if onHit then
		local fired = false
		local conn: RBXScriptConnection? = nil
		local function fire()
			if not fired then
				fired = true
				if conn then
					conn:Disconnect()
				end
				onHit()
			end
		end
		conn = up:GetMarkerReachedSignal("Hit"):Connect(fire)
		task.delay(a.hit / speed + 0.06, fire) -- 마커를 놓쳐도 이펙트는 나오게
	end
	return true
end

return AnimPlay
