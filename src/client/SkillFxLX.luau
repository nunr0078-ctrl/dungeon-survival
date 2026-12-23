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

local N: { [string]: (e: any, mine: boolean, ch: Model?, root: BasePart?, old: (() -> ())?) -> () } = {}

-- 12-18 새벽 사용자: LX 무브를 통째로 넣은 건 비전 광선·연쇄 번개만 남기고 전부 뺌(「따와서 비슷하게 만들라 했지 그대로 때려박으라곤 안 했다」)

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
-- 비전 광선: 동작·광선은 SkillFx H.M_Beam 이 하고, 줄마다 LX 창 하나를 얹는다
--   12-23 사용자 「이펙트가 나올 때 같이 나와야지, 왜 먼저 빔이 나오고 이펙트가 나오냐 · 너무 무거우면 렉」 →
--   모으는 1초를 뺀 유지판(NovaLive2·3)을 광선이 켜지는 바로 그 순간 줄마다 하나씩 — 끝까지 유지되고 follow 로 조준을 따라감
--   (그 전엔 완성 무브를 겹쳐 쏴서 늦게 나오고, 한 덩어리로 뭉치고, 무거웠음)
-- 그림 미리 부르기(굵은 줄 full · 곁줄 phone 둘 다). Core.run 은 안 불러 둔 그림이 있으면 멈춰 기다리므로, 이걸 안 하면 첫 발의 창이 늦게 나옴
function M.warmLance(pin: boolean?)
	local V = lx()
	if not V then
		return
	end
	local ok, Core = pcall(require, ReplicatedStorage.LX_CombatVFX.VFX.Core)
	if not ok then
		return
	end
	for _, n in { "NovaLive2", "NovaLive3" } do
		for _, q in { "full", "phone" } do
			task.spawn(function()
				pcall((Core :: any).preload, n, q, pin == true)
			end)
		end
	end
end
function M.lance(dur: number, follow: () -> (Vector3?, Vector3?), k: number, side: boolean): any
	if not M.enabled() then
		return nil
	end
	local V = lx()
	local a, b = follow()
	if not (V and a and b) then
		return nil
	end
	local ok, h = pcall(V.play, if dur > 2.4 then "NovaLive3" else "NovaLive2", CFrame.lookAt(a, b), {
		to = b, follow = follow, k = k, light = side, volume = if side then 0 else 0.8, quality = if side then "phone" else "full", -- 곁줄은 입자·돌·가닥을 절반만(무게)
	})
	if not ok then
		warn("[SkillFxLX] lance", h)
		return nil
	end
	return h
end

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
	Mage = { "Flicker_arcane", "Clash" } -- 비전 광선의 창은 warmLance,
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
	if job == "Mage" then
		M.warmLance(true)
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
