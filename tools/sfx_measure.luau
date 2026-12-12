-- 소리 재기 도구 (12-12 밤, docs/VFX_GUIDE.md §12)
-- Studio 플레이(Client) 에서 이 파일 내용을 실행한 뒤:
--   _G.sfxBatch({ "9119042093", "9126229280" })        → 소리마다 덩어리(구간)·세기·음역 비율
--   _G.sfxRegion("9119042093", 0.10, 0.70)              → 잘라 쓸 구간의 pk(dB) — Sfx.KIT 의 pk 칸에 적는 값
-- 원리: AudioPlayer:GetWaveformAsync 로 16kHz 파형을 0.5초씩(한 번에 8192개까지) 받아 10ms 단위로 잰다.
--   s/b/m/a = 150Hz 아래(낮은 쿵) · 150~800(몸통) · 800~3.5k(딱·쇳소리) · 3.5k 위(바람·쉿) 에너지 비율(%)
--   그림 |..%@#..| = 덩어리 안 세기 변화(@ 가장 큼)
local SR = 16000
local function lp(fc)
	local w = 2 * math.pi * fc / SR
	local c, s = math.cos(w), math.sin(w)
	local al = s / (2 * 0.707)
	local a0 = 1 + al
	return { (1 - c) / 2 / a0, (1 - c) / a0, (1 - c) / 2 / a0, -2 * c / a0, (1 - al) / a0 }
end
local function run(co, x, i0, i1)
	local e = 0
	local x1, x2, y1, y2 = 0, 0, 0, 0
	local b0, b1, b2, a1, a2 = co[1], co[2], co[3], co[4], co[5]
	for i = i0, i1 do
		local v = x[i]
		local o = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
		x2, x1, y2, y1 = x1, v, y1, o
		e += o * o
	end
	return e
end
local C150, C800, C3k = lp(150), lp(800), lp(3500)
local function bands(x, i0, i1)
	local E = 1e-12
	for i = i0, i1 do
		E += x[i] * x[i]
	end
	local a, b, c = run(C150, x, i0, i1), run(C800, x, i0, i1), run(C3k, x, i0, i1)
	local r = function(v)
		return math.floor(v * 100 + 0.5)
	end
	return r(a / E), r(math.max(b - a, 0) / E), r(math.max(c - b, 0) / E), r(math.max(1 - c / E, 0))
end
local chars = " .:-=+*#%@"

_G.sfxFetch = function(id, maxs)
	local p = Instance.new("AudioPlayer")
	p.Asset = "rbxassetid://" .. id
	p.Parent = workspace
	local t0 = os.clock()
	while not p.IsReady and os.clock() - t0 < 10 do
		task.wait()
	end
	if not p.IsReady then
		p:Destroy()
		return nil
	end
	local len = math.min(p.TimeLength, maxs or 6)
	local x = {}
	local t = 0
	while t < len - 1e-3 do
		local e = math.min(t + 0.5, len)
		local ok, c = pcall(function()
			return p:GetWaveformAsync(NumberRange.new(t, e), math.floor((e - t) * SR + 0.5))
		end)
		if not ok then
			break
		end
		table.move(c, 1, #c, #x + 1, x)
		t = e
	end
	local full = p.TimeLength
	p:Destroy()
	return x, full
end

_G.sfxA = function(id)
	local x, len = _G.sfxFetch(id)
	if not x then
		return id .. " NOTREADY"
	end
	local W = SR // 100
	local env, emax = {}, 0
	for k = 0, #x // W - 1 do
		local e = 0
		for i = k * W + 1, (k + 1) * W do
			e += x[i] * x[i]
		end
		e = math.sqrt(e / W)
		env[k + 1] = e
		emax = math.max(emax, e)
	end
	local thr = emax * 0.05
	local segs, cur, gap = {}, nil, 0
	for k = 1, #env do
		if env[k] > thr then
			if not cur then
				cur = { s = k, e = k, pk = env[k], pi = k }
			else
				cur.e = k
				if env[k] > cur.pk then
					cur.pk, cur.pi = env[k], k
				end
			end
			gap = 0
		elseif cur then
			gap += 1
			if gap >= 10 then
				table.insert(segs, cur)
				cur, gap = nil, 0
			end
		end
	end
	if cur then
		table.insert(segs, cur)
	end
	local out = { string.format("%s len%.2f pk%.0fdB segs%d", id, len, 20 * math.log10(emax + 1e-9), #segs) }
	for si = 1, math.min(#segs, 5) do
		local g = segs[si]
		local a, b, c, d = bands(x, (g.s - 1) * W + 1, math.min(g.e * W, #x))
		local s = {}
		local step = math.max(1, math.ceil((g.e - g.s + 1) / 24))
		for k = g.s, g.e, step do
			local m = 0
			for j = k, math.min(k + step - 1, g.e) do
				m = math.max(m, env[j])
			end
			local lv = math.clamp(math.floor(m / g.pk * 9 + 0.5), 0, 9)
			table.insert(s, chars:sub(lv + 1, lv + 1))
		end
		table.insert(out, string.format("  [%.2f-%.2f] att%d lvl%.0f s%d b%d m%d a%d |%s|", (g.s - 1) / 100, g.e / 100, (g.pi - g.s) * 10, 20 * math.log10(g.pk + 1e-9), a, b, c, d, table.concat(s)))
	end
	return table.concat(out, "\n")
end

_G.sfxBatch = function(ids)
	local res, left = {}, #ids
	for i, id in ids do
		task.spawn(function()
			res[i] = _G.sfxA(id)
			left -= 1
		end)
	end
	local t = os.clock()
	while left > 0 and os.clock() - t < 40 do
		task.wait(0.1)
	end
	return table.concat(res, "\n")
end

-- 잘라 쓸 구간의 가장 큰 10ms 세기(dB) = Sfx.KIT 의 pk
_G.sfxRegion = function(id, from, to)
	local x = _G.sfxFetch(id, to + 0.05)
	local W = 160
	local i0, i1 = math.floor(from * SR) + 1, math.min(math.floor(to * SR), #x)
	local pk, pt = 0, 0
	for s = i0, i1 - W, W do
		local e = 0
		for i = s, s + W - 1 do
			e += x[i] * x[i]
		end
		e = math.sqrt(e / W)
		if e > pk then
			pk, pt = e, (s - i0) / SR
		end
	end
	return string.format("%s [%.2f-%.2f] pk%.1f (at +%.2fs)", id, from, to, 20 * math.log10(pk + 1e-9), pt)
end

return "sfx_measure ready"
