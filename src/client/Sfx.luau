-- 효과음 1차 (가볍게. 소리 마무리는 10단계)
-- 전투 효과(slash·burst·beam…)와 내 공격 입력에 맞춰 짧은 소리를 낸다. 위치가 있으면 그 자리에서(3D), 없으면 내 귀에.
-- 소리 id 는 Creator Store 무료 효과음. 바꾸고 싶으면 아래 IDS 만 고치면 된다.
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Sfx = {}

Sfx.IDS = {
	swing = "rbxassetid://134671877618939", -- 칼 휘두르는 바람 소리
	hit = "rbxassetid://126976659766267", -- 맞는 소리(둔탁)
	heavy = "rbxassetid://79476956608476", -- 묵직한 타격(치명타·내가 맞음·내려찍기)
	boom = "rbxassetid://138533090376585", -- 폭발(화염구·운석·분신)
	zap = "rbxassetid://9114277757", -- 번개·광선·표식
	whoosh = "rbxassetid://609350494", -- 휙(구르기·대시·투사체·마력탄)
	bow = "rbxassetid://90951132448816", -- 활 쏘기
}

local VOLUME = { swing = 0.35, hit = 0.3, heavy = 0.4, boom = 0.45, zap = 0.3, whoosh = 0.3, bow = 0.4 }
local GAP = 0.06 -- 같은 소리가 너무 겹치지 않게(초)

local group = Instance.new("SoundGroup")
group.Name = "SFX"
group.Volume = 1
group.Parent = SoundService

local last: { [string]: number } = {}

-- name: IDS 키, pos: 소리 날 위치(없으면 2D), pitch: 음 높이 배수, vol: 볼륨 배수
function Sfx.play(name: string, pos: Vector3?, pitch: number?, vol: number?)
	local id = Sfx.IDS[name]
	if not id then
		return
	end
	local now = os.clock()
	if now - (last[name] or 0) < GAP then
		return
	end
	last[name] = now
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = (VOLUME[name] or 0.3) * (vol or 1)
	s.PlaybackSpeed = (pitch or 1) * (0.94 + math.random() * 0.12) -- 매번 살짝 다르게
	s.SoundGroup = group
	if pos then
		local att = Instance.new("Attachment")
		att.WorldPosition = pos
		att.Parent = Workspace.Terrain
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = 10
		s.RollOffMaxDistance = 90
		s.Parent = att
		s:Play()
		Debris:AddItem(att, 3)
	else
		s.Parent = group
		s:Play()
		Debris:AddItem(s, 3)
	end
end

-- 전투 효과 이벤트 하나에 맞는 소리
function Sfx.forEvent(e)
	local t = e.t
	if t == "slash" then
		Sfx.play(if e.big then "heavy" else "swing", e.pos, if e.big then 0.9 else 1, if e.big then 0.6 else 1)
	elseif t == "dmg" then
		Sfx.play(if e.c then "heavy" else "hit", e.pos, if e.c then 1.05 else 1.1, if e.c then 0.8 else 0.8)
	elseif t == "hurt" then
		Sfx.play("heavy", nil, 0.85, 0.7)
	elseif t == "burst" then
		if (e.r or 0) >= 3.5 then -- 큰 폭발만(기절 별·점멸 같은 작은 건 조용히)
			Sfx.play("boom", e.pos, 1, math.clamp((e.r or 4) / 6, 0.6, 1.2))
		end
	elseif t == "beam" then
		if (e.w or 1) <= 0.5 then
			Sfx.play("zap", e.b or e.a, 1.1)
		elseif (e.hold or 0) >= 1 then -- 불벽
			Sfx.play("boom", e.a and e.b and (e.a + e.b) / 2 or nil, 0.7, 0.6)
		else
			Sfx.play("zap", e.a, 0.7, 0.7) -- 비전 광선
		end
	elseif t == "disc" then
		Sfx.play("whoosh", e.pos, 0.6, 0.8)
	elseif t == "dash" then
		Sfx.play("whoosh", nil, 1, 0.8)
	elseif t == "dodged" then
		Sfx.play("whoosh", nil, 1.3, 0.6)
	end
end

-- 원거리 직업의 발사음(서버 효과 이벤트가 없어서 여기서)
local function shot(job: string)
	if job == "Archer" then
		Sfx.play("bow", nil, 1)
	elseif job == "Mage" then
		Sfx.play("whoosh", nil, 1.35, 0.8)
	end
end

-- 기본 공격을 눌렀을 때: 누르고 있으면 계속 보내므로, 실제 공격 간격쯤으로만
local lastBasic = 0
function Sfx.forBasic(job: string, gap: number)
	local now = os.clock()
	if now - lastBasic < gap then
		return
	end
	lastBasic = now
	shot(job)
end

-- 스킬이 실제로 나갔을 때(서버가 쿨타임을 보내 줌)
function Sfx.forCast(job: string)
	shot(job)
end

return Sfx
