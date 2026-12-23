-- 산 팩(LX Combat VFX)의 무브를 통째로 쓰는 스킬 — 비전 광선(NovaLive2·3)과 연쇄 번개(Flicker·Clash) 둘뿐.
--   나머지 스킬은 SkillFx 의 우리 이펙트(12-18 사용자: 통째로 넣은 건 이 둘만 남기고 뺌). LX 코드는 레포에 안 넣음(플레이스에만)
--   기준: docs/VFX_GUIDE.md 「LX 를 쓸 때 지킬 것」
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local AnimPlay = require(script.Parent.AnimPlay)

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
	return lx() ~= nil
end

local function rootOf(inst: any): BasePart?
	if typeof(inst) ~= "Instance" then
		return nil
	end
	local r = inst:FindFirstChild("HumanoidRootPart") or (inst:IsA("Model") and inst.PrimaryPart)
	return if r and r:IsA("BasePart") then r else nil
end

-- 무브 한 번: delay 초 뒤 cf 에(to 가 있으면 그쪽으로)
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

local N: { [string]: (e: any, mine: boolean, ch: Model?, root: BasePart?, old: (() -> ())?) -> () } = {}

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
