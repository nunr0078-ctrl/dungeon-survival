-- 효과음 1차 (가볍게. 소리 마무리는 10단계)
-- 전투 효과(slash·burst·beam…)와 내 공격 입력에 맞춰 짧은 소리를 낸다. 위치가 있으면 그 자리에서(3D), 없으면 내 귀에.
-- 소리 id 는 Creator Store 무료 효과음. 바꾸고 싶으면 아래 IDS 만 고치면 된다.
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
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
-- 12-10 사용자: 효과음 전체를 낮은 톤으로(어두운 분위기에 맞게) — 음 높이 ×0.88(2반음쯤) + 고음 깎기
local PITCH = 0.88

-- 효과음 묶음(설정 창 「효과음」 크기가 이 묶음 Volume) — 이미 있으면 그것을 쓴다
local group = SoundService:FindFirstChild("SFX") :: SoundGroup?
if not group then
	group = Instance.new("SoundGroup")
	group.Name = "SFX"
	group.Volume = 1
	group.Parent = SoundService
end
do
	local eq = Instance.new("EqualizerSoundEffect")
	eq.LowGain, eq.MidGain, eq.HighGain = 2, 0, -5
	eq.Parent = group
	-- 12-12 밤 §12: 층이 여러 개 겹쳐도 한 덩어리로 들리게(큰 타격만 살짝 눌림)
	local comp = Instance.new("CompressorSoundEffect")
	comp.Threshold, comp.Ratio, comp.Attack, comp.Release, comp.GainMakeup = -12, 3, 0.004, 0.14, 0
	comp.Priority = 1
	comp.Parent = group
end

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
	s.PlaybackSpeed = PITCH * (pitch or 1) * (0.94 + math.random() * 0.12) -- 매번 살짝 다르게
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

---------------------------------------------------------------- §12 소리 재료(12-12 밤) — 이펙트 5박자와 같은 층으로
-- 규칙 문서: docs/VFX_GUIDE.md §11 (전체 규칙 VFX_HISTORY 3장). 출처는 ProSoundEffects·APM(로블록스가 사서 푼 공식 라이선스)만 — 다른 게임에서 뜯은 소리 금지.
-- id 한 파일에서 쓸 부분만 잘라(from~to 초) 쓴다. pk = 그 부분의 가장 큰 소리(dB, Studio 에서 잰 값) →
-- 「역할 크기(ROLE)」에 맞춰 저절로 볼륨이 정해진다(소리마다 원본 크기가 30dB 넘게 달라서 손으로 맞추면 반드시 틀어짐).
-- 새 소리를 넣을 때: tools/sfx_measure.luau 로 pk 를 재서 적는다. 볼륨 숫자를 직접 적지 않는다.
Sfx.ROLE = {
	core = -13, -- ② 절정의 쿵(가장 큼)
	crack = -15, -- ② 바위·쇠가 깨지는 딱
	body = -17, -- ③ 색 묶음 음색(불꽃 화르륵·금빛 울림·심장 박동)
	shock = -19, -- ④ 퍼지는 바람
	spread = -19, -- ④ 돌·흙 부스러기
	move = -19, -- 돌진·사슬 같은 움직임
	swing = -19, -- 휘두름(맞는 소리 -16 보다 작게)
	antic = -23, -- ① 빨려 드는 소리(작게, 절정 순간에 딱 끊김)
	cool = -24, -- ⑤ 남는 울림
}
Sfx.KIT = {
	-- ① 기 모으기: 끝이 절정 순간에 맞게 뒤에서부터 lead 초만 튼다(endAligned)
	antic = { id = 9043342825, from = 1.4, to = 2.45, pk = -9.2, role = "antic", endAligned = true }, -- APM 거꾸로 감긴 바람(끝이 딱 끊김)
	anticDeep = { id = 9113083077, from = 0.8, to = 1.56, pk = -10.1, role = "antic", endAligned = true }, -- PSE 낮게 빨려 드는 바람(센 기술만)
	-- ② 절정
	thump = { id = 1837830050, from = 0, to = 1.3, pk = -4.8, role = "core", fade = 0.3 }, -- APM Sub Boom(낮은 쿵)
	boom = { id = 9125484367, from = 0, to = 2.0, pk = -4.1, role = "core", fade = 0.5 }, -- PSE 깊게 울리는 쿵(센 기술 power≥0.9)
	crack = { id = 9119042093, from = 0.10, to = 0.70, pk = -3.8, role = "crack", fade = 0.15 }, -- PSE 큰 바위 부딪쳐 깨짐
	metal = { id = 9116684884, from = 0.20, to = 1.0, pk = -5.7, role = "crack", fade = 0.25 }, -- PSE 쇠 부딪침(방패·사슬)
	-- ③ 색 묶음 음색(PAL_BODY)
	fire = { id = 9114444126, from = 0.24, to = 0.93, pk = -8.4, role = "body" }, -- PSE 불꽃 화르륵(ember)
	fireS = { id = 9114444125, from = 0.12, to = 0.50, pk = -11.9, role = "body" }, -- 짧은 불꽃
	shimmer = { id = 1841209502, from = 0, to = 1.8, pk = -12.2, role = "body", fade = 0.6, pitch = 0.85 }, -- APM 맑은 울림(holy)
	heart = { id = 9043365842, from = 0.05, to = 0.85, pk = -3.6, role = "body" }, -- APM 낮은 심장 박동 두 번(blood)
	shadowB = { id = 9114344093, from = 1.70, to = 2.70, pk = -15, role = "body", fade = 0.4 }, -- PSE 낮게 웅 지나가는 기운(shadow)
	growl = { id = 9113971531, from = 0, to = 1.45, pk = -19, role = "body", fade = 0.35, pitch = 0.85 }, -- PSE 짐승 그르렁(도발의 함성 밑)
	-- ④ 퍼짐
	shock = { id = 9126234246, from = 0.85, to = 1.85, pk = -11.4, role = "shock", fade = 0.3 }, -- PSE 묵직한 바람 지나감
	debris = { id = 9118693444, from = 0.30, to = 1.35, pk = -2.5, role = "spread", fade = 0.3 }, -- PSE 돌 무너져 구름(power≥0.8)
	rubble = { id = 9125869804, from = 0, to = 0.9, pk = -14.4, role = "spread", fade = 0.25 }, -- PSE 돌 떨어져 흩어짐(작은 것)
	-- ⑤ 식음
	rumble = { id = 9113222322, from = 0.4, to = 2.8, pk = -17.9, role = "cool", fade = 0.8 }, -- PSE 땅 울림 꼬리
	-- 움직임
	swing = { id = 9126229280, from = 0.08, to = 0.55, pk = -6.3, role = "swing", fade = 0.12, gap = 0.04 }, -- PSE 빠르게 휙 + 둔탁(평타·베기)
	dash = { id = 9126233950, from = 0.45, to = 1.9, pk = -12.7, role = "move", fade = 0.35 }, -- PSE 묵직하게 지나가는 바람(돌진)
	chain = { id = 9114792334, from = 0.5, to = 1.12, pk = -22, role = "move", fade = 0.15 }, -- PSE 무거운 쇠사슬
	-- 오늘의 상자(12-23): 전부 PSE
	boxLand = { id = 9113769181, from = 0, to = 0.4, pk = -11.3, role = "body", fade = 0.12 }, -- 묵직한 나무 떨어짐
	boxKnock = { id = 9120876086, from = 0, to = 0.28, pk = -20.3, role = "shock", fade = 0.1 }, -- 나무 덧문 쾅(덜컹)
	boxOpen = { id = 9120829478, from = 2.78, to = 3.55, pk = -12.8, role = "body", fade = 0.2 }, -- 나무 삐걱 + 덜컥(뚜껑)
	coins = { id = 9113849583, from = 0.25, to = 1.9, pk = -9.1, role = "spread", fade = 0.5 }, -- 동전 여러 개 떨어짐
	rise = { id = 9120734010, from = 0.34, to = 1.2, pk = -13, role = "antic", fade = 0.3 }, -- PSE 솟는 바람(방패 세움)
	-- 시간 되감기(12-24 강화 보호권): 끝이 「챙」 순간에 딱 맞게 뒤에서부터 lead 초
	backWind = { id = 9120698917, from = 2.6, to = 4.34, pk = -13.8, role = "move", endAligned = true }, -- PSE 거꾸로 빨려 오는 두꺼운 바람(쉬유유융)
	backSuck = { id = 1843028572, from = 3.4, to = 5.22, pk = -18.2, role = "move", endAligned = true }, -- APM 길고 높은 빨아들임
	backCymbal = { id = 9114023924, from = 2.8, to = 4.47, pk = -13.5, role = "body", endAligned = true }, -- PSE 거꾸로 울리는 심벌(쇳조각)
	backGlass = { id = 9120984699, from = 0, to = 0.9, pk = -18.6, role = "spread", endAligned = true }, -- PSE 유리 같은 거꾸로 휙
	-- 대장간 강화(12-24): 전부 PSE
	anvilA = { id = 9113445305, from = 0, to = 0.7, pk = -15, role = "crack", fade = 0.35, gap = 0.01 }, -- 대장간 모루 땅(맑게 울림)
	anvilB = { id = 9113445306, from = 0, to = 0.7, pk = -19.6, role = "crack", fade = 0.35, gap = 0.01 },
	anvilC = { id = 9113445644, from = 0, to = 0.7, pk = -20, role = "crack", fade = 0.35, gap = 0.01 },
	anvilTap = { id = 9113446174, from = 0, to = 0.45, pk = -31.5, role = "spread", fade = 0.25, gap = 0.01 }, -- 되튀며 토독
	anvilBig = { id = 9125672562, from = 0, to = 0.8, pk = -11.9, role = "core", fade = 0.4, gap = 0.01 }, -- 큰 망치로 쇠빔(마지막 일격)
	clank = { id = 9116541944, from = 0, to = 0.4, pk = -10.9, role = "body", fade = 0.2, gap = 0.01 }, -- 쇠가 떨어져 덜그럭
	handBell = { id = 9113585009, from = 0.02, to = 1.7, pk = -15.6, role = "body", fade = 1.0 }, -- 놋쇠 종 띵
	chime = { id = 9114133612, from = 0.07, to = 3.0, pk = -23, role = "body", fade = 1.8 }, -- 길게 남는 맑은 울림
	knell = { id = 9113804171, from = 0, to = 2.2, pk = -24.6, role = "cool", fade = 1.2 }, -- 둔한 종(파괴 뒤)
	hiss = { id = 9120560481, from = 0.07, to = 0.6, pk = -13.4, role = "spread", fade = 0.3 }, -- 물·김 뿜는 치익
	iceTick = { id = 9114858761, from = 0.12, to = 0.34, pk = -15.2, role = "crack", fade = 0.08, gap = 0.01 }, -- 금 가는 틱
	iceCrack = { id = 9114858583, from = 0.18, to = 0.85, pk = -6.4, role = "crack", fade = 0.2, gap = 0.01 }, -- 쩌적
	shatter = { id = 9114591515, from = 1.05, to = 2.1, pk = -2.7, role = "crack", fade = 0.4 }, -- 산산조각
	shatterBig = { id = 9113966327, from = 0.18, to = 1.6, pk = -2.8, role = "core", fade = 0.6 }, -- 쇠·유리 더미 와장창
}
-- 색 묶음 → ③ 음색 (VfxLayers.core 가 저절로 붙인다). 다른 직업 색은 그 직업 작업 때 정해 여기 적는다.
Sfx.PAL_BODY = { ember = "fire", steel = "metal", holy = "shimmer", rally = "shimmer", blood = "heart", crimson = "heart", shadow = "shadowB" }

local MAX_VOICES = 28 -- 한꺼번에 나는 층 소리 상한(넘으면 퍼짐·식음 층부터 버림)
local LOW = { spread = true, cool = true, antic = true }
local active = 0

-- 소리를 늘 메모리에 붙잡아 둔다(12-12 밤 측정): 그 소리를 쓰는 Sound 가 하나도 없으면 몇 초 뒤 내려가서
-- 다음에 새 Sound 를 만들면 0.4초 늦게 난다(미리 받기 PreloadAsync 만으로는 안 됨). 안 트는 Sound 를 하나씩 남겨 두면 0.02~0.05초.
-- → 12-10 「효과음이 늦다」의 진짜 원인. 맞는 소리·구르기 소리까지 전부 붙잡는다.
local keepFolder = Instance.new("Folder")
keepFolder.Name = "SfxKeep"
keepFolder.Parent = SoundService
local kept: { [string]: boolean } = {}
local function keep(id: string)
	if kept[id] then
		return
	end
	kept[id] = true
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = 0
	s.Parent = keepFolder
end
for _, k in Sfx.KIT do
	keep("rbxassetid://" .. k.id)
end
for _, id in Sfx.IDS do
	keep(id)
end

-- 반환: 그 Sound(중간에 늦추거나 끊을 때만 씀)
-- name: KIT 이름 · pos: 소리 날 곳(없으면 내 귀) · o.vol: 크기 배수 · o.pitch · o.lead(① 끝 맞춤 초) · o.mine=false 면 남의 기술(작게) · o.gap
function Sfx.layer(name: string, pos: Vector3?, o: any?): Sound?
	local k = Sfx.KIT[name]
	if not k then
		return nil
	end
	o = o or {}
	local now = os.clock()
	local key = "k_" .. name
	if now - (last[key] or 0) < (o.gap or k.gap or 0.05) then
		return nil
	end
	if active >= MAX_VOICES and LOW[k.role] then
		return nil
	end
	last[key] = now
	local speed = PITCH * (k.pitch or 1) * (o.pitch or 1) * (0.97 + math.random() * 0.06)
	local from = k.from
	if o.lead and k.endAligned then
		from = math.max(k.from, k.to - o.lead * speed)
	end
	local len = (k.to - from) / speed
	local vol = 10 ^ (((Sfx.ROLE[k.role] or -18) - k.pk) / 20) * (o.vol or 1) * (if o.mine == false then 0.6 else 1)
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. k.id
	s.PlaybackRegionsEnabled = true
	s.PlaybackRegion = NumberRange.new(from, k.to)
	s.PlaybackSpeed = speed
	s.Volume = vol
	s.SoundGroup = group
	local holder: Instance = s
	if pos then
		local att = Instance.new("Attachment")
		att.WorldPosition = pos
		att.Parent = Workspace.Terrain
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = 14
		s.RollOffMaxDistance = 120
		s.Parent = att
		holder = att
	else
		s.Parent = group
	end
	s:Play()
	active += 1
	if k.fade and len > k.fade then
		task.delay(len - k.fade, function()
			if s.Parent then
				TweenService:Create(s, TweenInfo.new(k.fade, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 0 }):Play()
			end
		end)
	end
	task.delay(len + 0.05, function()
		active -= 1
		holder:Destroy()
	end)
	return s
end

-- ② 절정 소리 묶음: 쿵(센 기술은 깊은 쿵) + 색 묶음 음색 + (땅을 치면) 바위 깨짐
function Sfx.core(pos: Vector3, palName: string?, power: number, mine: boolean?, ground: boolean?)
	local m = if mine == false then false else nil
	if power >= 0.9 then
		Sfx.layer("boom", pos, { vol = power, mine = m })
	else
		Sfx.layer("thump", pos, { vol = math.clamp(power * 1.5, 0.5, 1.1), mine = m })
	end
	local body = palName and Sfx.PAL_BODY[palName]
	if body then
		Sfx.layer(body, pos, { vol = math.clamp(power * 1.3, 0.5, 1.2), mine = m })
	end
	if ground ~= false then
		Sfx.layer("crack", pos, { vol = math.clamp(power * 1.2, 0.4, 1.2), mine = m })
	end
end

-- 휘두름: 휙 소리의 가장 큰 곳(잘라 낸 부분 0.15초 뒤)이 칼이 닿는 순간에 오게 hitIn 초 뒤 타격이면 그만큼 미리 튼다
-- (§11.1 「이펙트·소리가 동작보다 먼저 나가지 않게」 — 12-12 밤까지는 서버 이벤트 받는 순간 바로 나서 칼보다 빨랐음)
local SWING_PEAK = 0.15
function Sfx.swing(pos: Vector3, big: boolean, hitIn: number, mine: boolean?, pitchMul: number?)
	local pitch = (if big then 0.9 else 1) * (pitchMul or 1) -- 도적은 가볍고 날카롭게 높여서(§11.9)
	local lead = SWING_PEAK / (PITCH * pitch)
	task.delay(math.max(0, hitIn - lead), function()
		Sfx.layer("swing", pos, { vol = if big then 1.15 else 0.9, pitch = pitch, mine = mine })
	end)
	if big then
		task.delay(math.max(0, hitIn), function()
			Sfx.play("heavy", pos, 0.9, 0.5)
		end)
	end
end

-- 전투 효과 이벤트 하나에 맞는 소리
function Sfx.forEvent(e)
	local t = e.t
	if t == "slash" then
		if e.n == nil then -- 기본 공격(n 있음)은 CombatClient 가 칼이 닿는 순간에 맞춰 Sfx.swing 을 부른다
			Sfx.swing(e.pos, e.big == true, 0)
		end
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
		if not e.fin then -- 철퇴 마무리 충격(fin)은 VfxLayers.shock 이 소리까지 낸다
			Sfx.play("whoosh", e.pos, 0.6, 0.8)
		end
	elseif t == "dash" then
		if e.roll then
			Sfx.roll()
		else
			Sfx.play("whoosh", nil, 1, 0.8)
		end
	elseif t == "dodged" then
		Sfx.play("whoosh", nil, 1.3, 0.6)
	end
end

-- 구르기 소리(12-10 사용자: 바람 소리가 아니라 다크소울·엘든링처럼 「구르는」 소리로, 타이밍도 맞게)
-- 옷·몸이 땅을 스치는 소리(누르는 순간) + 어깨·등이 땅에 닿는 둔탁한 쿵(구르기 중간)을 겹친다.
-- 후보 3개 — 개발 명령 /rollsfx 1~3 으로 바꿔 들어 보고 고른다(기본 1).
local ROLL_SETS = {
	{ -- 1: 구르기 전용 소리 + 몸 떨어지는 쿵
		{ id = "rbxassetid://104490458689470", at = 0, vol = 0.7 }, -- Cultist Dodge Roll
		{ id = "rbxassetid://9113471786", at = 0.09, vol = 0.45, pitch = 1.05, from = 0, to = 0.2 }, -- Body Fall Master 5 첫 쿵(Pro Sound Effects)
	},
	{ -- 2: 짧은 옷 스침 + 쿵
		{ id = "rbxassetid://117285971515545", at = 0, vol = 0.6 }, -- dodge roll
		{ id = "rbxassetid://9113471786", at = 0.08, vol = 0.5, from = 0, to = 0.2 },
	},
	{ -- 3: 옷 스침 + 다른 몸 쿵(조금 더 무거움)
		{ id = "rbxassetid://117285971515545", at = 0, vol = 0.55 },
		{ id = "rbxassetid://9113471779", at = 0.06, vol = 0.55, pitch = 0.95, from = 0.2, to = 0.45 }, -- Body Fall Master 4
	},
}

-- 처음 구를 때 소리를 불러오느라 늦게 나지 않게 붙잡아 둔다(위 keep 참고)
for _, set in ROLL_SETS do
	for _, l in set do
		keep(l.id)
	end
end

local function layer(l)
	local s = Instance.new("Sound")
	s.SoundId = l.id
	s.Volume = l.vol
	s.PlaybackSpeed = PITCH * (l.pitch or 1) * (0.95 + math.random() * 0.1)
	if l.from then
		s.PlaybackRegionsEnabled = true
		s.PlaybackRegion = NumberRange.new(l.from, l.to)
	end
	s.SoundGroup = group
	s.Parent = group
	s:Play()
	Debris:AddItem(s, 2)
end

function Sfx.roll()
	local now = os.clock()
	if now - (last.roll or 0) < 0.2 then
		return
	end
	last.roll = now
	local n = game:GetService("Players").LocalPlayer:GetAttribute("RollSfx")
	local set = ROLL_SETS[n or 1] or ROLL_SETS[1]
	for _, l in set do
		if l.at <= 0 then
			layer(l)
		else
			task.delay(l.at, layer, l)
		end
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
	if job == "Archer" then -- 12-13 밤: 궁수는 시위를 놓는 순간 Vfx.bowRelease 가 낸다
		return
	end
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
