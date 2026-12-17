-- 직업 스킬 새 이펙트 = LX Combat VFX 무브 통째(12-17 밤, 사용자 「조각조각 얹으니 애매하게 섞여 별로 — 싹 엎고 이펙트팩을 제대로 뜯어서 그 수준으로」)
--   LX 팩을 뜯어 보니 무브 하나 = 미리 짠 입자·빔·메시 묶음(Template) + 시간표(Events: 몇 초에 무엇을 몇 개·소리) + 매 프레임 움직이는 drive.
--   그 완성도는 조각을 떼어 얹어서는 안 나옴(시간표·겹·소리가 같이 맞물려야) → 스킬마다 가장 맞는 무브를 통째로 고르고,
--   직업 색이 다르면 「색 변형 무브」(tools/lx_variants.luau: 그림 색상만 돌림 + 무브 코드의 색도 같은 만큼 이동)를 씀.
--   예전 이펙트와 섞지 않는다(그 스킬은 새 무브만). 전후 비교: workspace 속성 FxMode = "old" 면 예전 것
--   기준·배정표: docs/VFX_GUIDE.md 「LX 무브 통째로」
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Anims = require(ReplicatedStorage.Shared.Config.Anims)
local AnimPlay = require(script.Parent.AnimPlay)
local Vfx = require(script.Parent.Vfx)
local Layers = require(script.Parent.VfxLayers)

local M = {}
local V3 = Vector3.new
local player = Players.LocalPlayer

local VFX: any = nil
local function lx(): any
	if VFX then
		return VFX
	end
	local f = ReplicatedStorage:FindFirstChild("LX_CombatVFX")
	local m = f and f:FindFirstChild("VFX")
	if m then
		local ok, res = pcall(require, m)
		if ok then
			VFX = res
		end
	end
	return VFX
end

function M.enabled(): boolean
	return Workspace:GetAttribute("FxMode") ~= "old" and lx() ~= nil
end

local function at(id: string): number
	return Anims.impact(id)
end

local function flatDir(e): Vector3
	local d = e.dir
	if typeof(d) ~= "Vector3" or d.Magnitude < 0.01 then
		return V3(0, 0, -1)
	end
	d = V3(d.X, 0, d.Z)
	return if d.Magnitude > 0.01 then d.Unit else V3(0, 0, -1)
end

local function rootOf(inst: any): BasePart?
	if typeof(inst) ~= "Instance" then
		return nil
	end
	local r = inst:FindFirstChild("HumanoidRootPart") or (inst:IsA("Model") and inst.PrimaryPart)
	return if r and r:IsA("BasePart") then r else nil
end

-- 무브 한 번: delay 초 뒤 cf 에(to 가 있으면 그쪽으로). 무브 안의 주 타격 시각(lead)이 우리 동작의 타격 순간에 오도록 delay 를 잡는다
local function play(name: string, delay: number, cf: () -> CFrame?, to: (() -> Vector3?)?, vol: number?)
	task.delay(math.max(0, delay), function()
		local V = lx()
		local c = cf()
		if not (V and c) then
			return
		end
		local o: any = { volume = vol or 0.9, quality = "full" }
		if to then
			o.to = to()
		end
		local ok, err = pcall(V.play, name, c, o)
		if not ok then
			warn("[SkillFxLX]", name, err)
		end
	end)
end

-- 무브 안의 주 타격 시각(초) — Effects 모듈 머리의 상수(HIT·CRACK·BITE 등)에서 읽어 둔 값
local LEAD = {
	Crosscut = 0.12, ThousandCuts = 0.05, Breaker = 0.34, HornetRush = 0.35, Skyhook = 0.15, Faultline = 0.06,
	Deepfall = 0.25, Inkstep = 0.10, InkCut = 0.54, Flicker = 0.02, NovaLance = 1.0, Stormpike = 0.35, Clash = 0.06,
	Briar = 0.13, AzureCyclone = 0.6, Kingsfall = 1.12, Moonrise = 0.24,
}
local function lead(name: string): number
	return LEAD[(string.split(name, "_"))[1]] or 0
end
-- 우리 타격 순간 t 에 무브 name 의 주 타격이 오게
local function on(name: string, t: number, cf: () -> CFrame?, to: (() -> Vector3?)?, vol: number?)
	play(name, t - lead(name), cf, to, vol)
end

-- 늘 도는 LX 효과(모델) 잠깐 켜기: 빛기둥·연기·먹구름
local function loop(model: string, cf: CFrame, scale: number, dur: number)
	local f = ReplicatedStorage:FindFirstChild("LX_CombatVFX")
	local lib = f and f:FindFirstChild("Looping")
	local src = lib and lib:FindFirstChild(model)
	if not (src and src:IsA("Model")) then
		return
	end
	local m = src:Clone()
	m:PivotTo(cf)
	if scale ~= 1 then
		m:ScaleTo(scale)
	end
	m.Parent = Workspace
	task.delay(dur, function()
		for _, d in m:GetDescendants() do
			if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Light") or d:IsA("Trail") then
				(d :: any).Enabled = false
			end
		end
		task.delay(2.5, function()
			m:Destroy()
		end)
	end)
end

local function ground(p: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ex = {}
	for _, pl in Players:GetPlayers() do
		if pl.Character then
			table.insert(ex, pl.Character)
		end
	end
	params.FilterDescendantsInstances = ex
	local hit = Workspace:Raycast(p + V3(0, 2, 0), V3(0, -30, 0), params)
	return if hit then hit.Position else p - V3(0, 3, 0)
end

-- 대상 자리(살아 있으면 그 몸, 아니면 점)
local function tgtCF(e, fallback: Vector3): () -> CFrame
	return function()
		local r = rootOf(e.target)
		return if r then r.CFrame else CFrame.new(fallback)
	end
end

local N: { [string]: (e: any, mine: boolean, ch: Model?, root: BasePart?) -> () } = {}

---------------------------------------------------------------- 전사(불 주황 · 금빛)
-- 돌진 베기: 먹 대신 불꽃으로 물든 Inkstep(달려간 길에 획 일곱 + 끝에서 갈라짐)
N.W_Charge = function(e, mine)
	if mine then
		AnimPlay.skill("W_Charge")
	end
	local d = flatDir(e)
	local a = e.pos
	local b = a + d * (tonumber(e.dist) or 10)
	play("Inkstep_ember", at("W_Charge") - 0.31, function()
		return CFrame.lookAt(a, b)
	end, function()
		return b
	end)
end
-- 도발의 함성: 발밑이 용암처럼 갈라져 끓고(Looping Magma) 함성 순간 흰 번쩍 + 불꽃(Clash 불색판)
--   (Deepfall·AzureCyclone 불색판은 결정·회오리 메시에 청록·파랑이 정점 색으로 박혀 있어 색 이동이 안 먹음 → 안 씀)
N.W_Taunt = function(e, mine, _, root)
	if mine then
		AnimPlay.skill("W_Taunt")
	end
	task.delay(at("W_Taunt") - 0.05, function()
		local p = if root and root.Parent then root.Position else e.pos
		loop("Magma", CFrame.new(ground(p)), 2.2, 1.4)
	end)
	on("Clash_ember", at("W_Taunt"), function()
		local p = if root and root.Parent then root.Position else e.pos
		return CFrame.new(p + V3(0, 1, 0))
	end, nil, 0.8)
end
-- 방패 강타: 한 방 주먹 무브 Breaker(공기가 유리처럼 갈라졌다 세 번 쾅) — 맞는 몸에서 뒤로
N.W_Bash = function(e, mine, _, root)
	if mine then
		AnimPlay.skill("W_Bash")
	end
	local d = flatDir(e)
	on("Breaker", at("W_Bash"), function()
		local r = rootOf(e.target)
		local p = if r then r.Position else e.pos + d * 3
		return CFrame.lookAt(p, p + d)
	end)
end
-- 회전 베기: 두 큰 칼금이 X 로 교차해 걸렸다 불붙은 유리로 찢어짐(Crosscut 을 불색으로 — 그림은 전사 주황 세트)
--   (Moonrise 불색판은 달 조각 메시에 보라가 박혀 있어 안 씀)
N.W_Whirl = function(e, mine, _, root)
	if mine then
		AnimPlay.skill("W_Whirl", { loopFor = tonumber(e.dur) or 1 })
	end
	local d = flatDir(e)
	if root then
		d = root.CFrame.LookVector * V3(1, 0, 1)
		d = if d.Magnitude > 0.01 then d.Unit else V3(0, 0, -1)
	end
	local a = e.pos
	play("Crosscut_ember", 0.05, function()
		local p = if root and root.Parent then root.Position else a
		return CFrame.lookAt(p + d * 3, p + d * 4)
	end)
end
-- 사슬 갈고리: 걸린 몸에서 내 쪽으로 불꽃 먹 획이 끌려옴(Inkstep 불색판을 거꾸로 — 끌어당김)
--   (Skyhook 불색판은 송곳니 메시에 초록이 박혀 있어 안 씀)
N.W_Chain = function(e, mine, _, root)
	if mine then
		AnimPlay.skill("W_Chain")
	end
	play("Inkstep_ember", at("W_Chain") - 0.10, function()
		local r = rootOf(e.target)
		local a = if r then r.Position else e.pos + flatDir(e) * 10
		local b = if root and root.Parent then root.Position else e.pos
		return CFrame.lookAt(a, b + V3(0.001, 0, 0))
	end, function()
		return if root and root.Parent then root.Position else e.pos
	end)
end
-- 방패 막기: 칼과 방패가 맞부딪는 불꽃(Clash 를 불색으로) — 몸 앞
N.W_Block = function(e, mine, _, root)
	if mine then
		AnimPlay.skill("W_Block")
	end
	on("Clash_ember", at("W_Block"), function()
		local r = root
		if r and r.Parent then
			return CFrame.new(r.Position + r.CFrame.LookVector * 2.2 + V3(0, 0.6, 0))
		end
		return CFrame.new(e.pos)
	end)
end
-- 대지 가르기: Faultline 그대로(원래 용암 주황) — 발밑 내리찍기 → 갈라지는 땅 → 용암 분수 → 바위 첨탑
N.W_Quake = function(e, mine, ch)
	if mine then
		AnimPlay.skill("W_Quake")
	end
	local d = flatDir(e)
	if ch then
		local r = ch:FindFirstChild("HumanoidRootPart")
		if r and r:IsA("BasePart") then
			local lv = r.CFrame.LookVector * V3(1, 0, 1)
			if lv.Magnitude > 0.01 then
				d = lv.Unit
			end
		end
	end
	local a = e.pos
	on("Faultline", at("W_Quake"), function()
		return CFrame.lookAt(a, a + d)
	end, function()
		return a + d * 20
	end)
end
-- 전열 정비: 둘레로 모닥불 여섯이 피어오르고(LX 늘 도는 효과 Bonfire) 가운데 번쩍(Clash 불색판)
--   (Sunfall 은 은은한 빛이라 밝은 곳에선 거의 안 보여 바꿈)
N.W_Rally = function(e, mine, _, root)
	if mine then
		AnimPlay.skill("W_Rally")
	end
	task.delay(at("W_Rally"), function()
		local c = ground(if root and root.Parent then root.Position else e.pos)
		local r = math.clamp((tonumber(e.r) or 8) * 0.6, 4, 7)
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			loop("Bonfire", CFrame.new(c + V3(math.cos(a) * r, 0, math.sin(a) * r)), 1.3, 1.8)
		end
	end)
	on("Clash_ember", at("W_Rally"), function()
		return CFrame.new(e.pos + V3(0, 1, 0))
	end, nil, 0.6)
end
-- 불굴의 의지: 하늘에서 검은 왕의 검이 내리꽂혀 금빛으로 갈라짐(Kingsfall 그대로)
N.W_Unyield = function(e, mine, _, root)
	if mine then
		AnimPlay.skill("W_Unyield")
	end
	on("Kingsfall", at("W_Unyield"), function()
		return if root and root.Parent then root.CFrame else CFrame.new(e.pos)
	end, nil, 0.8)
end

---------------------------------------------------------------- 도적(그림자 보라 · 핏빛)
-- 그림자 습격: Inkstep 그대로(먹으로 찢기며 사라져 대상 앞으로 → 한 박자 뒤 갈라짐)
N.R_Shadow = function(e, mine)
	if mine then
		AnimPlay.skill("R_Shadow")
	end
	local a = e.pos
	local b = if typeof(e.dest) == "Vector3" then e.dest else a + flatDir(e) * 10
	play("Inkstep", at("R_Shadow") - 0.54, function()
		return CFrame.lookAt(a, b + V3(0, 0, 0.001))
	end, function()
		return b
	end)
end
-- 독 바르기: 산성 빛 가시가 둘레로 솟았다 휘어 터짐(Briar 그대로 — 원래 독 연두)
N.R_Poison = function(e, mine, _, root)
	if mine then
		AnimPlay.skill("R_Poison")
	end
	on("Briar", at("R_Poison"), function()
		return if root and root.Parent then root.CFrame else CFrame.new(e.pos)
	end, nil, 0.7)
end
-- 표창 투척: 수정 창이 날아가 박히고 번개가 떨어짐(Stormpike 그대로 — 원래 푸른 보라)
N.R_Shuriken = function(e, mine, _, root)
	if mine then
		AnimPlay.skill("R_Shuriken")
	end
	local d = flatDir(e)
	on("Stormpike", at("R_Shuriken"), function()
		local p = if root and root.Parent then root.Position else e.pos
		return CFrame.lookAt(p, p + d)
	end, function()
		local p = if root and root.Parent then root.Position else e.pos
		return p + d * 14
	end, 0.8)
end
-- 연막탄: 붉은 테 검은 연기가 깔림(LX Nightfall) + 던지는 자리 먹 터짐
N.R_Smoke = function(e, mine)
	if mine then
		AnimPlay.skill("R_Smoke")
	end
	task.delay(at("R_Smoke"), function()
		loop("Nightfall", CFrame.new(ground(e.pos)), math.max(1, (tonumber(e.r) or 6) / 5), math.max(1, (tonumber(e.dur) or 4) - 0.5))
	end)
	play("Inkstep", at("R_Smoke") - 0.10, function()
		return CFrame.new(e.pos)
	end, function()
		return e.pos + V3(0.01, 0, 0.01)
	end, 0.6)
end
-- 은신: 제자리에서 먹으로 찢겨 사라짐(Inkstep 제자리)
N.R_Stealth = function(e, mine, _, root)
	if mine then
		AnimPlay.skill("R_Stealth")
	end
	play("Inkstep", at("R_Stealth") - 0.10, function()
		local p = if root and root.Parent then root.Position else e.pos
		return CFrame.new(p)
	end, function()
		local p = if root and root.Parent then root.Position else e.pos
		return p + V3(0.01, 0, 0.01)
	end, 0.6)
end
-- 다리 베기: 몸을 도는 달 칼날이 바닥을 물고 대상 뒤로 초승달이 솟음(Moonrise 그대로 — 원래 보라)
N.R_Hamstring = function(e, mine)
	if mine then
		AnimPlay.skill("R_Hamstring")
	end
	local a = if typeof(e.root) == "Vector3" then e.root else e.pos
	on("Moonrise", at("R_Hamstring"), function()
		local tp = (rootOf(e.target) and (rootOf(e.target) :: BasePart).Position) or e.pos
		return CFrame.lookAt(a, tp + V3(0.001, 0, 0))
	end, function()
		local r = rootOf(e.target)
		return if r then r.Position else e.pos
	end)
end
-- 칼날 폭풍: 몸 둘레에 가는 칼금이 점점 빨리 걸리다 한꺼번에 찢어짐(ThousandCuts 그대로 — 핏빛)
N.R_Blades = function(e, mine, _, root)
	if mine then
		AnimPlay.skill("R_Blades")
	end
	play("ThousandCuts", 0, function()
		return if root and root.Parent then root.CFrame else CFrame.new(e.pos)
	end)
end
-- 그림자 분신: 분신 자리마다 먹이 찢겨 빚어짐(Inkstep 제자리)
N.R_Clone = function(e, mine)
	if mine then
		AnimPlay.skill("R_Clone")
	end
	local spots = if typeof(e.spots) == "table" then e.spots else { e.pos }
	for i, p in spots do
		if typeof(p) == "Vector3" then
			play("Inkstep", at("R_Clone") - 0.10 + (i - 1) * 0.05, function()
				return CFrame.new(p + V3(0, 2.5, 0))
			end, function()
				return p + V3(0.01, 2.5, 0.01)
			end, 0.5)
		end
	end
end
-- 분신 터짐: 분신 자리에서 먹이 찢기며 터짐(Inkstep 그대로 — 제자리)
--   (Deepfall 그림자판은 결정 메시 가장자리에 청록이 정점 색으로 남아 안 씀)
N.R_CloneBoom = function(e)
	play("Inkstep", 0, function()
		return CFrame.new(e.pos)
	end, function()
		return e.pos + V3(0.01, 0, 0.01)
	end, 0.6)
end
-- 급소 찌르기: 두 칼금이 X 로 교차해 걸렸다 붉은 유리로 찢어짐(Crosscut 그대로 — 핏빛)
N.R_Vital = function(e, mine)
	if mine then
		AnimPlay.skill("R_Vital")
	end
	on("Crosscut", at("R_Vital"), tgtCF(e, e.pos + flatDir(e) * 3))
end

---------------------------------------------------------------- 궁수(바람 연두)
local function nock(ch: Model?, id: string)
	if ch then
		Vfx.nock(ch, Layers.PAL.wind, at(id))
	end
end
-- 관통 화살: 빛 매듭을 움켜쥐었다 찢긴 창으로 꿰뚫음(NovaLance 를 바람 연두로)
N.A_Pierce = function(e, mine, ch, root)
	if mine then
		AnimPlay.skill("A_Pierce")
	end
	nock(ch, "A_Pierce")
	local d = flatDir(e)
	on("NovaLance_wind", at("A_Pierce"), function()
		local p = if root and root.Parent then root.Position else e.pos
		return CFrame.lookAt(p, p + d)
	end, function()
		local p = if root and root.Parent then root.Position else e.pos
		return p + d * 26
	end)
end
-- 화살비: 과녁 위 먹구름에서 비가 쏟아지고(LX Stormcloud) 진짜 화살이 박힘
N.A_Rain = function(e, mine, ch)
	if mine then
		AnimPlay.skill("A_Rain")
	end
	nock(ch, "A_Rain")
	local P = Layers.PAL.wind
	local d = flatDir(e)
	local pt = if typeof(e.target) == "Vector3" then e.target else e.pos + d * 12
	local r = tonumber(e.r) or 6
	local dur = tonumber(e.dur) or 3
	local g = ground(pt)
	task.delay(at("A_Rain") + 0.3, function()
		loop("Stormcloud", CFrame.new(g), math.max(1, r / 4), dur)
	end)
	task.delay(at("A_Rain") + 0.45, function()
		local slant = V3(0.15, -1, 0.1).Unit
		local n = math.floor(dur * 30)
		for i = 1, n do
			task.delay((i - 1) * dur / n, function()
				local ang = math.random() * math.pi * 2
				local dd = math.sqrt(math.random()) * r
				local land = g + V3(math.cos(ang) * dd, 0, math.sin(ang) * dd)
				Vfx.arrow(land - slant * 24, slant, 150, 26, P, false, nil)
			end)
		end
	end)
	on("Skyhook", at("A_Rain") + 0.6, function()
		return CFrame.new(g + V3(0, 3, 0))
	end, nil, 0.6)
end
-- 후방 도약: 번개처럼 꺾여 뒤로 뛰는 세 번의 도약(Flicker 그대로 — 원래 청록)
N.A_Leap = function(e, mine, ch)
	if mine then
		AnimPlay.skill("A_Leap")
	end
	nock(ch, "A_Leap")
	local d = flatDir(e)
	local a = e.pos
	play("Flicker", 0.05, function()
		return CFrame.lookAt(a, a - d)
	end, function()
		return a - d * 8
	end, 0.7)
end
N.A_Frost = function(e, mine, ch)
	if mine then
		AnimPlay.skill("A_Frost")
	end
	nock(ch, "A_Frost")
end
-- 빙결 화살이 맞은 자리: 바닥이 꺼지며 차가운 유리 왕관(Deepfall 그대로 — 원래 청록 얼음빛)
N.A_FrostHit = function(e)
	play("Deepfall", 0, function()
		return CFrame.new(e.pos)
	end, nil, 0.8)
end
-- 덫이 물었을 때: 바닥을 찢고 솟는 초록 송곳니(Skyhook 그대로)
N.A_TrapSnap = function(e)
	play("Skyhook", 0, function()
		return CFrame.new(e.pos + V3(0, 2.5, 0))
	end, nil, 0.8)
end
-- 산탄 사격: 둘레로 가시가 솟아 빛이 오르고 휘며 산성 빛 창을 사방으로 던짐(Briar 그대로 — 원래 연두)
--   (Breaker 바람판은 유리 조각 메시가 붉게 박혀 있어 안 씀)
N.A_Scatter = function(e, mine, ch, root)
	if mine then
		AnimPlay.skill("A_Scatter")
	end
	nock(ch, "A_Scatter")
	play("Briar", at("A_Scatter") - 0.6, function()
		return if root and root.Parent then root.CFrame else CFrame.new(e.pos)
	end, nil, 0.8)
end
-- 표식이 박힐 때: 붉은 X(Crosscut 그대로) + 과녁 모델은 예전 것
N.A_MarkOn = function(e, _, _, _, old)
	if old then
		old()
	end
	play("Crosscut", 0, tgtCF(e, e.pos or V3()))
end
-- 매가 할퀼 때: 흰 번쩍 + 튀는 불꽃(Clash 그대로)
N.A_HawkHit = function(e)
	play("Clash", 0, function()
		return CFrame.new(e.pos + V3(0, 1, 0))
	end, nil, 0.5)
end
-- 폭풍 연사: 침 떼가 둘러싸 차례로 꽂히고 마지막에 큰 창이 꿰뚫음(HornetRush 를 바람 연두로)
N.A_Storm = function(e, mine, ch, root)
	local dur = tonumber(e.dur) or 3
	if mine then
		AnimPlay.skill("A_Storm", { loopFor = dur + 0.15 })
	end
	local d = flatDir(e)
	play("HornetRush_wind", at("A_Storm"), function()
		local p = (if root and root.Parent then root.Position else e.pos) + d * 14
		return CFrame.lookAt(p, p + d)
	end)
end

---------------------------------------------------------------- 마법사(비전 파랑 · 원소)
-- 화염구 터짐: 공기가 갈라졌다 세 번 쾅, 바닥이 뒤로 찢김(Breaker 그대로 — 원래 불 주황)
N.M_FireballBoom = function(e)
	local d = flatDir(e)
	play("Breaker", 0, function()
		return CFrame.lookAt(e.pos, e.pos + d)
	end)
end
N.M_Fireball = function(e, mine)
	if mine then
		AnimPlay.skill("M_Fireball")
	end
end
-- 서리 고리: 바닥에서 뜯겨 오르는 푸른 회오리(AzureCyclone 그대로 — 원래 푸른빛)
N.M_FrostRing = function(e, mine, _, root)
	if mine then
		AnimPlay.skill("M_FrostRing")
	end
	on("AzureCyclone", at("M_FrostRing"), function()
		return if root and root.Parent then root.CFrame else CFrame.new(e.pos)
	end)
end
-- 얼어붙는 몸: 칼이 맞부딪는 듯한 흰 번쩍 + 튀는 불꽃(Clash 그대로)
N.M_FrostFreeze = function(e)
	play("Clash", 0, tgtCF(e, e.pos), nil, 0.5)
end
N.M_Blink = function(e, mine)
	if mine then
		AnimPlay.skill("M_Blink")
	end
end
-- 점멸: 번개처럼 세 번 꺾여 새 자리로(Flicker 를 비전 파랑으로)
N.M_BlinkOut = function(e)
	local a = e.pos
	local b = if typeof(e.dest) == "Vector3" then e.dest else a
	play("Flicker_arcane", 0, function()
		return CFrame.lookAt(a, b + V3(0.001, 0, 0))
	end, function()
		return b
	end, 0.8)
end
-- 화염 벽: 긋는 줄을 따라 땅이 갈라지고 용암 분수(Faultline 그대로)
N.M_FireWall = function(e, mine)
	if mine then
		AnimPlay.skill("M_FireWall")
	end
	local a, b = e.a, e.b
	if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then
		return
	end
	on("Faultline", at("M_FireWall"), function()
		return CFrame.lookAt(a, b + V3(0.001, 0, 0))
	end, function()
		return b
	end)
end
N.M_Chain = function(e, mine)
	if mine then
		AnimPlay.skill("M_Chain")
	end
end
-- 연쇄 번개 한 칸: 번개처럼 꺾여 다음 몸으로(Flicker 비전 파랑) + 맞은 몸에 번쩍(Clash)
N.M_ChainHop = function(e)
	local a, b = e.a, e.b
	if typeof(a) ~= "Vector3" or typeof(b) ~= "Vector3" then
		return
	end
	local r = rootOf(e.target)
	if r then
		b = r.Position
	end
	play("Flicker_arcane", 0, function()
		return CFrame.lookAt(a, b + V3(0.001, 0, 0))
	end, function()
		return b
	end, 0.6)
	play("Clash", 0.05, function()
		return CFrame.new(b)
	end, nil, 0.5)
end
-- 중력장: 하늘에서 가는 빛이 떨어져 바닥이 꺼지고 유리 결정 왕관이 섰다 부서짐(Deepfall 그대로 — 원래 청록, 바닥이 꺼지는 무브라 중력에 맞음)
--   끝날 때 흰 비전 번쩍(Clash 그대로). (Rift 늘 도는 효과는 밝은 곳에서 거의 안 보여 뺌)
N.M_Gravity = function(e, mine)
	if mine then
		AnimPlay.skill("M_Gravity")
	end
	local p = if typeof(e.target) == "Vector3" then e.target else e.pos
	on("Deepfall", at("M_Gravity"), function()
		return CFrame.new(p + V3(0, 2.5, 0))
	end)
end
N.M_GravityEnd = function(e)
	play("Clash", 0, function()
		return CFrame.new(e.pos + V3(0, 1.5, 0))
	end, nil, 0.7)
end
-- 비전 광선: 빛 매듭을 움켜쥐었다 찢긴 창으로 쏨(NovaLance 를 비전 파랑으로)
N.M_Beam = function(e, mine, _, root)
	if mine then
		AnimPlay.skill("M_Beam")
	end
	local d = flatDir(e)
	on("NovaLance_arcane", at("M_Beam"), function()
		local p = if root and root.Parent then root.Position else e.pos
		return CFrame.lookAt(p, p + d)
	end, function()
		local p = if root and root.Parent then root.Position else e.pos
		return p + d * 22
	end)
end
-- 운석 낙하: 하늘에서 거대한 검은 검이 떨어져 꽂힘(Kingsfall 그대로) — 작은 운석은 불빛 유리 왕관(Deepfall 불색)
N.M_Meteor = function(e, mine)
	if mine then
		AnimPlay.skill("M_Meteor")
	end
	local p = if typeof(e.target) == "Vector3" then e.target else e.pos
	local fall = tonumber(e.fall) or 0.7
	on("Kingsfall", at("M_Meteor") + fall, function()
		return CFrame.new(p + V3(0, 2.5, 0))
	end)
end
N.M_MeteorSmall = function(e)
	local p = if typeof(e.target) == "Vector3" then e.target else e.pos
	local fall = tonumber(e.fall) or 0.7
	-- 작은 운석 자리: 바닥이 녹아 끓고(Magma) 번쩍(Clash 불색판) — Deepfall 불색판은 결정 메시가 청록으로 남아 안 씀
	task.delay(fall, function()
		loop("Magma", CFrame.new(ground(p)), 1.2, 0.9)
	end)
	on("Clash_ember", fall, function()
		return CFrame.new(p + V3(0, 1, 0))
	end, nil, 0.5)
end
N.M_MeteorHit = function() end -- 운석 쪽 무브가 다 그림

function M.has(id: string): boolean
	return N[id] ~= nil and M.enabled()
end

function M.run(id: string, e, mine: boolean, ch: Model?, root: BasePart?, old: (() -> ())?)
	local h = N[id]
	if not h then
		return false
	end
	local ok, err = pcall(h, e, mine, ch, root, old)
	if not ok then
		warn("[SkillFxLX]", id, err)
	end
	return true
end

-- 직업이 정해지면 그 직업이 쓰는 무브를 미리 불러 둠(첫 사용 때 흰 네모·소리 늦음 없게)
local USES = {
	Warrior = { "Inkstep_ember", "Clash_ember", "Breaker", "Crosscut_ember", "Clash_ember", "Faultline", "Kingsfall" },
	Rogue = { "Inkstep", "Briar", "Stormpike", "Moonrise", "ThousandCuts", "Crosscut" },
	Archer = { "NovaLance_wind", "Skyhook", "Flicker", "Deepfall", "Briar", "Clash", "Crosscut", "HornetRush_wind" },
	Mage = { "Breaker", "AzureCyclone", "Clash", "Flicker_arcane", "Faultline", "Deepfall", "NovaLance_arcane", "Kingsfall", "Clash_ember" },
}
function M.preloadFor(job: string?)
	local V = lx()
	local list = job and USES[job]
	if not (V and list) then
		return
	end
	for _, n in list do
		task.spawn(function()
			pcall(V.preload, n)
		end)
	end
end
task.spawn(function()
	local function go()
		M.preloadFor(player:GetAttribute("Job"))
	end
	player:GetAttributeChangedSignal("Job"):Connect(go)
	task.wait(3)
	go()
end)

return M
