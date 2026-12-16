-- 이펙트 층 재료 (12-12 밤, 대지 가르기 v3 = 사용자 확정 「최소 품질」)
--   모든 직업 스킬·평타·정수 스킬은 여기 있는 「색 묶음(PAL)」과 「층 함수」로만 짠다 → 어느 기술을 봐도 같은 손맛·같은 색 규칙
--   규칙 문서: docs/VFX_GUIDE.md §2~6 (원칙 · 직업별 결 · 5박자 · 색 · 등급·성능)
--
--   5박자: ① anticipate(기 모으기) → ② core(멈칫·번쩍·화면 튐) → ③ 주 모양(기술마다 다름) → ④ shock·dustSkirt·sparks(퍼짐) → ⑤ crack 흉터·embers(식음)
--   소리(§12, 12-12 밤): ①②④ 층 함수가 소리까지 같이 낸다(Sfx.KIT) — o.sfx = false 면 그 층은 조용히. ③ 주 모양 소리만 기술에서 직접.
local Players = game:GetService("Players")

local Kit = require(script.Parent.VfxKit)
local AnimPlay = require(script.Parent.AnimPlay)
local ScreenFx = require(script.Parent.ScreenFx)
local Settings = require(script.Parent.Settings)
local Sfx = require(script.Parent.Sfx)

local L = {}
local V3 = Vector3.new
local rng = Random.new()
local rgb = Color3.fromRGB

---------------------------------------------------------------- 색 5단(+먼지·돌)
-- hot: 흰 심지(0.12초 이하만) · main: 본색(채도 높게) · deep: 식어 가는 색 · dark: 흉터·잔해 · dust: 흙먼지(조명 받음) · rock: 돌 껍질
-- 새 색 묶음을 만들 땐 이 여섯 칸을 다 채운다(빈칸이면 기술마다 제각각 색을 고르게 되어 분위기가 틀어진다)
L.PAL = {
	ember = { -- 전사 기본·대지·불꽃 계열(전사 직업 색)
		hot = rgb(255, 205, 130), main = rgb(255, 104, 20), deep = rgb(222, 60, 12), dark = rgb(30, 21, 16), -- 12-16 「직업 고유색을 더 진하게」: 심지를 흰빛 → 밝은 주황
		dust = rgb(196, 176, 150), rock = rgb(78, 68, 62),
	},
	steel = { -- 칼날 베기(쇠빛) — 전사 평타의 칼끝 잔상 테두리
		hot = rgb(255, 214, 150), main = rgb(255, 132, 44), deep = rgb(226, 78, 26), dark = rgb(40, 30, 26), -- 12-16 진하게
		dust = rgb(196, 176, 150), rock = rgb(78, 68, 62),
	},
	frost = {
		hot = rgb(240, 252, 255), main = rgb(110, 200, 255), deep = rgb(60, 120, 230), dark = rgb(22, 34, 52),
		dust = rgb(200, 220, 235), rock = rgb(120, 150, 175),
	},
	storm = {
		hot = rgb(250, 245, 255), main = rgb(180, 140, 255), deep = rgb(110, 70, 240), dark = rgb(26, 20, 44),
		dust = rgb(180, 175, 200), rock = rgb(70, 66, 84),
	},
	venom = {
		hot = rgb(240, 255, 220), main = rgb(120, 220, 70), deep = rgb(60, 150, 40), dark = rgb(20, 34, 16),
		dust = rgb(160, 175, 130), rock = rgb(66, 76, 58),
	},
	shadow = { -- 12-13 새벽 사용자 「도적 것 너무 밝았어, 하얀빛이」 → 「톤 다운·진하게, 너무 연하다, 담백하게」:
		--   심지 흰빛 → 진한 보라, 빛 세기 0.6배(glow), 타격은 「담백」 짜임(style = "clean": 별·반짝이 없이 번쩍 + 빗살 + 그림자 연기)
		hot = rgb(150, 96, 240), main = rgb(104, 36, 205), deep = rgb(58, 18, 130), dark = rgb(10, 5, 20),
		dust = rgb(90, 70, 110), rock = rgb(44, 36, 56), glow = 0.6, style = "clean",
	},
	holy = {
		hot = rgb(255, 252, 235), main = rgb(255, 215, 110), deep = rgb(235, 160, 60), dark = rgb(60, 46, 24),
		dust = rgb(230, 215, 180), rock = rgb(150, 132, 100),
	},
	rally = { -- 12-16 전열 정비: holy 는 심지가 거의 흰색이라 화면이 하얗게 탐 → 전사 주황에 가까운 금빛
		hot = rgb(255, 220, 140), main = rgb(255, 176, 50), deep = rgb(226, 110, 20), dark = rgb(50, 34, 16),
		dust = rgb(220, 196, 150), rock = rgb(120, 96, 70),
	},
	crimson = { -- 12-16 불굴의 의지: blood 는 분홍빛이 돌아 전사 주황과 따로 놂 → 주황 쪽으로 기운 진홍
		hot = rgb(255, 170, 110), main = rgb(232, 62, 28), deep = rgb(165, 24, 12), dark = rgb(34, 10, 6),
		dust = rgb(170, 120, 100), rock = rgb(80, 44, 36),
	},
	blood = {
		hot = rgb(255, 230, 225), main = rgb(235, 40, 50), deep = rgb(150, 15, 25), dark = rgb(30, 6, 8),
		dust = rgb(150, 110, 105), rock = rgb(70, 40, 40),
	},
	wind = { -- 궁수 기본(12-12 밤 사용자 확정): 연두~청록 바람. 직업 색(초록)과 이어지되 독(venom)처럼 보이지 않게 푸른 쪽으로
		-- 12-13 밤(도적에서 배운 것 「흰빛 너무 밝고 연하다」): 심지를 흰빛 → 연두로, 빛 0.75배, 담백 짜임. 연기는 어둡지 않게 옅은 박하빛 바람
		hot = rgb(150, 250, 170), main = rgb(56, 214, 120), deep = rgb(20, 140, 104), dark = rgb(16, 36, 32), -- 12-16 진하게
		dust = rgb(200, 215, 190), rock = rgb(90, 104, 92), glow = 0.75, style = "clean", smoke = rgb(170, 235, 205), smokeT0 = 0.62,
	},
	arcane = { -- 마법사 마력탄·점멸·보호막·중력장(12-12 밤 확정): 비전 파랑. 원소 기술은 ember·frost·storm
		hot = rgb(170, 200, 255), main = rgb(64, 118, 255), deep = rgb(38, 50, 214), dark = rgb(14, 18, 48), -- 12-16 진하게
		dust = rgb(180, 190, 220), rock = rgb(70, 76, 100),
	},
}

-- 색 묶음 표 → 이름(소리 음색 고를 때)
local PAL_NAME = {}
for k, v in L.PAL do
	PAL_NAME[v] = k
end
function L.palName(pal): string?
	return PAL_NAME[pal]
end

-- 직업 → 기본 색 묶음(12-12 밤 사용자 확정: 전사 ember · 도적 shadow · 궁수 wind · 마법사 arcane)
--   마법사는 기술마다 원소 색: 화염구·화염 벽·운석 = ember · 서리 고리 = frost · 연쇄 번개·비전 광선 = storm · 나머지 = arcane
--   궁수 빙결 화살 = frost · 도적 독 바르기 = venom (기술 쪽 SkillFx 에서 고른다)
L.JOB = { Warrior = "ember", Rogue = "shadow", Archer = "wind", Mage = "arcane" }
local HUES = { ember = 24, holy = 42, venom = 100, wind = 140, frost = 200, arcane = 222, storm = 262, shadow = 278, blood = 356 }
function L.palFor(job: string?, color: Color3?)
	local key = job and L.JOB[job]
	if key then
		return L.PAL[key]
	end
	if color then
		local h, sat = color:ToHSV()
		if sat < 0.2 then
			return L.PAL.steel
		end
		local best, bd = "ember", 999
		for k, deg in HUES do
			local d = math.abs(((h * 360 - deg) + 180) % 360 - 180)
			if d < bd then
				best, bd = k, d
			end
		end
		return L.PAL[best]
	end
	return L.PAL.ember
end

-- 내 직업 색 묶음(내가 때린 자리 불꽃 등)
function L.mine()
	local p = Players.LocalPlayer
	return L.palFor(p and p:GetAttribute("Job") or nil, nil)
end

---------------------------------------------------------------- 상세도
-- 내 기술이거나(가까운) 남의 기술: 전부 / 남의 기술·「효과 줄이기」: 잔 장식(갈래마다 균열 판·불티)을 뺀다
function L.full(mine: boolean, pos: Vector3): boolean
	if Settings.get("lowFx") then
		return false
	end
	if mine then
		return true
	end
	return Kit.lod(pos) >= 2 and #Players:GetPlayers() <= 6
end

---------------------------------------------------------------- ① 기 모으기 (타격 lead 초 전에 부른다, 보통 0.3~0.4)
-- 불씨가 한 점으로 빨려 들고, 바닥 고리가 조여 들고, 무기에 잔상
function L.anticipate(g: Vector3, pal, o)
	o = o or {}
	local r = o.r or 7
	local lead = o.lead or 0.38
	Kit.emit(g + V3(0, 1.2, 0), {
		tex = "spark", n = o.n or 22, shape = "Sphere", inout = "Inward", style = "Surface", box = V3(r, r * 0.45, r),
		life = { lead * 0.75, lead * 0.95 }, size = { 0.5, 0.35, 0 }, color = { pal.hot, pal.main }, bright = 3, le = 1, speed = { r * 2, r * 2.8 },
		orient = "VelocityParallel", z = 1,
	})
	Kit.floor("ig_ring", g, r * 1.3, pal.main, { life = lead, from = 1, grow = 0.18, fadeIn = 0.1, t0 = 0.25, bright = 2.4, z = 5 })
	Kit.floor("glow", g, r * 0.85, pal.main, { life = lead, from = 0.4, grow = 1, fadeIn = lead * 0.65, t0 = 0.35, bright = 2, z = 2 })
	if o.ch then
		AnimPlay.trail(o.ch, pal.main, lead + 0.05, 0)
	end
	if o.sfx ~= false then -- 끝이 절정 순간에 딱 끊기는 빨려 드는 바람(센 기술은 낮은 바람 한 겹 더)
		Sfx.layer("antic", g, { lead = lead })
		if (o.power or 0) >= 0.9 then
			Sfx.layer("anticDeep", g, { lead = lead })
		end
	end
end

---------------------------------------------------------------- 애니풍 타격 별(12-12 밤 v5, 사용자 참고 릴스: 손으로 그린 4겹 별 + 집중선)
-- 먹선이 있어 밝은 바닥(던전 주황 조명)에서도 또렷하다. 모든 타격·절정에 같은 별을 쓴다(색만 직업 색)
local HIT_TEX = { star = "ig_glows_", cross = "ig_glowx_", burst = "ig_glowb_" }
local HIT_CYCLE = { "star", "cross", "burst", "cross" }
local hitTurn = 0
-- o.kind: "star"(큰 별) · "cross"(십자 번쩍, 가벼운 타격) · "burst"(둥근 터짐 + 빛 고리, 무거운 타격·절정) · 없으면 돌아가며
-- 12-12 밤 v6 「같은 것만 반복」→ 모양을 돌려 쓰고 크기·각도를 매번 흔든다.
-- 12-13 새벽 B안 「만화풍이 들어가면 튄다」→ 먹선 없이 휘두르기와 같은 결: 흰 심지(P.hot) + 넓은 번짐(P.main). 집중선도 부드러운 것.
function L.hitStar(pos: Vector3, pal, size: number, o)
	o = o or {}
	local kind = o.kind
	if not kind then
		hitTurn = hitTurn % #HIT_CYCLE + 1
		kind = HIT_CYCLE[hitTurn]
	end
	local life = o.life or 0.26
	local s = size * rng:NextNumber(0.85, 1.15) * (if kind == "cross" then 1.15 else 1)
	local rot = o.rot or rng:NextNumber(0, 360)
	local tex = HIT_TEX[kind]
	Kit.board(tex .. "glow", pos, s * 1.08, pal.main, { life = life, flip = true, bright = 2.2, rot = rot, double = true, z = 1 })
	Kit.board(tex .. "core", pos, s, pal.hot, { life = life, flip = true, bright = o.bright or 2.8, rot = rot, double = true, z = 2 })
	if o.lines then
		Kit.board("ig_burstlines_soft", pos, s * 1.7, pal.hot, { life = life * 0.8, flip = true, bright = 1.8, rot = rng:NextNumber(0, 360), z = 1 })
	end
	if kind ~= "cross" then
		Kit.board("flare", pos, s * 0.6, pal.hot, { life = 0.06, fadeOut = 0.05, bright = 3, double = true, z = 3 })
	end
end

---------------------------------------------------------------- 타격 「여러 겹」 (12-13 새벽, 사용자 「너무 가볍다·한 겹이다 — 영상들은 여러 겹으로 깐다」)
-- 근거: 공개된 로블록스 타격 레시피(roclicks impact-recipe·vfx-particles, flipfx 베기 해부) — 좋은 한 방은 8~12겹을
--   0 / 0.01 / 0.03 / 0.05초로 엇갈려 쌓고, 번쩍은 0.1초 안에 끝나도 「몸통」(연기·불씨·고리)은 0.5~1.5초 남는다. 세기는 내려가기만 한다.
-- 겹(모두 B안 결: 흰 심지 + 색 번짐, 먹선 없음):
--   ① 번쩍(0초)  : flare 판 0 → 2.5R, 0.08초 + 점광(빛이 주변을 물들임)
--   ② 그림자 받침 : 별 번짐 모양의 어두운 판(옅게) — 밝은 바닥에서도 빛이 떠 보이게(외곽선 아님, 부드러운 어둠)
--   ③ 타격 별 여러 개(0.03초) : 별·십자·터짐 중 2~4개를 크기·각도 다르게 입자로 한 번에
--   ④ 빗살(0.05초) : 속도 방향으로 늘어난 빛줄기가 60~160 속도로 튀고 금방 멈춤
--   ⑤ 고리(0.05초) : 부드러운 빛 고리가 0.3초 동안 2.5R 까지 퍼짐
--   ⑥ 몸통 연기(0.05초) : 팔레트 어두운 색 연기가 천천히 커지며 0.6~1초 남음
--   ⑦ 불씨(0.05초) : 작은 빛 점이 흩어져 천천히 떨어짐(0.5~1.2초)
--   ⑧ 집중선 · ⑨ 두 번째 고리 : 무거운 타격 이상
-- w: 1 = 가벼운 타격(평타 1~3타) · 2 = 무거운 타격(마무리·치명) · 3 = 절정(스킬 핵심)
local STAR_KINDS = { "ig_glows_", "ig_glowx_", "ig_glowb_" }
-- roclicks 팩에서 고른 재료 묶음(VfxAssets rc_*) — 매번 무작위로 골라 같은 그림이 반복돼 보이지 않게
local RC = { burst = 16, flare = 14, glint = 7, ring = 16, arc = 12 }
L.RC = RC
local function rc(kind: string): string
	return string.format("rc_%s_%02d", kind, rng:NextInteger(0, RC[kind] - 1))
end
L.rc = rc
-- 「담백」 타격(도적): 별·반짝이·집중선 없이 — 짧은 번쩍 하나 + 칼 방향 빗살 + 진한 그림자 연기(남음) + 무거우면 얇은 고리 하나
local function impactClean(p: Vector3, pal, R: number, w: number)
	local G = pal.glow or 1
	local hit = "fg_hit_" .. rng:NextInteger(1, 3) -- 12-13 밤 ForgeGUI 타격 번쩍(바늘 빛살) — 한 장만, 짧게
	local hr = rng:NextNumber(0, 360)
	Kit.board(hit, p, R * 1.6, pal.main, { life = 0.09, from = 0.55, grow = 1.1, fadeOut = 0.06, bright = 1.8 * G, double = true, rot = hr, z = 4 })
	Kit.board(hit, p, R * 0.9, pal.hot, { life = 0.07, from = 0.6, grow = 1, fadeOut = 0.05, bright = 2.2 * G, double = true, rot = hr, z = 5 })
	Kit.flash(p, pal.main, R * (1.4 + w * 0.6), 0.08 + w * 0.05, (0.6 + w * 0.5) * G)
	Kit.emit(p, {
		tex = "spark", n = 1 + w * 2, delay = 0.02, life = { 0.08, 0.16 }, size = { R * 0.3, R * 0.16, 0 }, color = { pal.hot, pal.main }, le = 1, bright = 1.6 * G,
		speed = { 25, 45 + w * 10 }, drag = 12, spread = 180, orient = "VelocityParallel", squash = { 2.2, 1, 0.4 }, rot = { 0, 0 }, z = 2,
	})
	if pal.smoke then -- 궁수: 옅은 바람 결 연기(ForgeGUI)
		Kit.board("fg_smoke_" .. rng:NextInteger(1, 3), p, R * (0.9 + w * 0.25), pal.smoke, {
			life = 0.4 + w * 0.06, from = 0.5, grow = 1.05, t0 = pal.smokeT0 or 0.45, fadeOut = 0.28, rot = rng:NextNumber(0, 360), z = 0,
		})
	else
		-- 도적: 12-16 사용자 「때릴 때 나오는 보라 연기 뭉게구름이 싼티 난다」 → 뭉게 연기(fg_smoke) 뺌.
		--   대신 진보라 가시가 짧게 터져 나가고(빛 더하기 0 + 밝기 크게 = 진한 색) 맞은 자리에 어두운 받침이 한순간 — 머무는 것 없음
		Kit.emit(p, {
			tex = "spark", n = 5 + w * 3, life = { 0.07, 0.13 }, size = { R * 0.55, R * 0.3, 0 }, color = { pal.main, pal.deep }, le = 0, bright = 4 * G,
			speed = { 30, 55 + w * 10 }, drag = 14, spread = 180, orient = "VelocityParallel", squash = { 3, 1.4, 0.5 }, rot = { 0, 0 }, z = 1,
		})
		Kit.board("ig_glows_glow", p, R * (1.3 + w * 0.2), pal.dark, { life = 0.12, flip = true, t0 = 0.62, rot = rng:NextNumber(0, 360), z = 0 })
	end
	if w >= 2 then
		Kit.board(rc("ring"), p, R * 2.2, pal.main, { life = 0.22, from = 0.2, grow = 1, fadeOut = 0.16, bright = 1.4 * G, t0 = 0.4, rot = rng:NextNumber(0, 360), z = 1 })
	end
	if w >= 3 then
		Kit.emit(p, { tex = rc("burst"), n = 1, life = 0.2, size = { R * 1.2, R * 2.6, R * 2.8 }, transp = { 0.35, 0.45, 1 }, color = pal.main, le = 1, bright = 1.8 * G, rot = { 0, 360 }, z = 2 })
	end
end

-- 「진한 색」 시험 스위치: LocalPlayer 속성 VfxDeep(true/false) — 기본은 L.DEEP_DEFAULT
L.DEEP_DEFAULT = true -- 12-16 사용자 「수정 후가 확실히 좋다」
function L.deepOn(): boolean
	local lp = game:GetService("Players").LocalPlayer
	local v = lp and lp:GetAttribute("VfxDeep")
	if v == nil then
		return L.DEEP_DEFAULT
	end
	return v == true
end

function L.impact(pos: Vector3, pal, R: number, w: number, o)
	o = o or {}
	w = w or 1
	if pal.style == "clean" then
		local camF0 = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.LookVector or V3(0, 0, -1)
		impactClean(pos - camF0 * 0.6, pal, R, w)
		return
	end
	local camF = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.LookVector or V3(0, 0, -1)
	local p = pos - camF * 0.6 -- 몸에 반쯤 가리지 않게 카메라 쪽으로 조금
	local G = pal.glow or 1 -- 팔레트 빛 세기(그림자 0.65: 하얗게 날아가지 않게)
	local hotC = if G < 1 then pal.main else pal.hot -- 그림자는 한가운데 번쩍도 본색으로(블룸에 하얗게 날아감)
	-- 12-16 「진한 색」 시험(디스코드 공개 이펙트에서 배움): 빛 더하기(LightEmission 1) 대신 0 + 밝기 크게 → 겹쳐도 하얗게 안 뜨고 본색이 진하게
	local D = L.deepOn()
	local LE, BM = (if D then 0 else 1), (if D then 2.4 else 1)
	local HC = if D then pal.main else pal.hot -- 별 심지·반짝 색
	if D then
		hotC = pal.main
	end
	-- ① 번쩍 + 점광
	Kit.board("flare", p, R * 2.5 * (0.5 + 0.5 * G), hotC, { life = if D then 0.045 else 0.08, from = 0.2, grow = 1, fadeOut = if D then 0.03 else 0.06, bright = 3.2 * G, double = true, z = 4 })
	Kit.flash(p, hotC, R * (1.6 + w * 0.8), 0.1 + w * 0.06, (0.8 + w * 0.7) * G * (if D then 0.6 else 1)) -- 주변을 살짝만(여러 번 겹치면 화면이 통째로 물듦)
	-- ② 부드러운 그림자 받침(빛이 떠 보이게)
	Kit.board("ig_glows_glow", p + camF * 0.4, R * (2.1 + w * 0.3), pal.dark, { life = 0.16 + w * 0.05, flip = true, t0 = 0.62, rot = rng:NextNumber(0, 360), z = 0 })
	-- ③ 타격 별 여러 개(입자, 한 번에)
	local stars = if w >= 3 then 4 elseif w == 2 then 3 else 2
	-- ③-1 팩 재료: 터짐 1장 + 섬광 1장 + 네 갈래 반짝(무거우면 더) — 크기·각도·회전 제각각, 금방 커졌다 사라짐
	Kit.emit(p, { tex = rc("burst"), n = 1, life = 0.16 + w * 0.04, size = { R * 1.2, R * (2.6 + w * 0.5), R * (2.9 + w * 0.5) }, transp = { 0, 0.1, 1 }, color = pal.main, le = LE, bright = 2.4 * G * BM, rot = { 0, 360 }, rotSpeed = { -60, 60 }, z = 2 })
	Kit.emit(p, { tex = rc("flare"), n = 1, life = 0.1 + w * 0.03, size = { R * 2.2 * G, R * (3 + w * 0.4) * G }, transp = { 0.1, 1 }, color = hotC, le = LE, bright = 3 * G * BM, rot = { 0, 360 }, z = 3 })
	Kit.emit(p, { tex = rc("glint"), n = w, delay = 0.03, box = V3(R * 0.8, R * 0.8, R * 0.8), life = { 0.12, 0.22 }, size = { R * 0.4, R * 1.6, 0 }, color = HC, le = LE, bright = 3 * G * BM, rot = { -20, 20 }, z = 3 })
	for i = 1, stars - 1 do
		local kind = STAR_KINDS[(i + rng:NextInteger(0, 2)) % 3 + 1]
		local sz = R * (if i == 1 then 2.2 else rng:NextNumber(1.1, 1.7)) * (0.8 + w * 0.2)
		local off = if i == 1 then V3() else V3(rng:NextNumber(-0.45, 0.45), rng:NextNumber(-0.45, 0.45), rng:NextNumber(-0.45, 0.45)) * R
		Kit.emit(p + off, { tex = kind .. "glow", n = 1, delay = 0.02 * (i - 1), life = 0.2 + w * 0.04, size = sz * 1.1, color = pal.main, le = LE, bright = 2.2 * G * BM, rot = { 0, 360 }, z = 2, flip = "OneShot", fps = 16 / (0.2 + w * 0.04) })
		Kit.emit(p + off, { tex = kind .. "core", n = 1, delay = 0.02 * (i - 1), life = 0.2 + w * 0.04, size = sz, color = HC, le = LE, bright = 2.8 * G * BM, rot = { 0, 360 }, z = 3, flip = "OneShot", fps = 16 / (0.2 + w * 0.04) })
	end
	-- ④ 빗살
	Kit.emit(p, {
		tex = "spark", n = 6 + w * 6, delay = 0.03, life = { 0.12, 0.26 }, size = { R * 0.5, R * 0.25, 0 }, color = { HC, pal.main }, le = LE, bright = 2.6 * G * BM,
		speed = { 60, 100 + w * 30 }, drag = 10, spread = 180, orient = "VelocityParallel", squash = { 2.2, 1, 0.4 }, rot = { 0, 0 }, z = 2,
	})
	-- ⑤ 고리
	Kit.board(rc("ring"), p, R * 2.4 * (0.75 + w * 0.25), pal.main, { life = 0.28, from = 0.15, grow = 1, fadeOut = 0.2, bright = 2.2 * G, t0 = 0.3, rot = rng:NextNumber(0, 360), z = 1 })
	-- ⑥ 몸통 연기(남는 것)
	Kit.emit(p, {
		tex = "ig_dust", n = w, delay = 0.04, box = V3(R * 0.4, R * 0.4, R * 0.4), life = { 0.45, 0.6 + w * 0.12 }, size = { R * 0.6, R * (1.0 + w * 0.25) },
		color = pal.deep:Lerp(pal.dark, 0.3), li = 0.3, bright = 1.4 * G, transp = { 0.55, 0.65, 1 }, speed = { 3, 6 + w * 2 }, spread = 180, drag = 3, rotSpeed = { -40, 40 }, fps = 14, z = -0.5,
	})
	-- ⑦ 불씨
	Kit.emit(p, {
		tex = "spark", n = 3 + w * 4, delay = 0.05, life = { 0.5, 0.9 + w * 0.15 }, size = { R * 0.16, R * 0.1, 0 }, color = { HC, pal.main }, le = LE, bright = 2.6 * G * BM,
		speed = { 10, 30 + w * 12 }, drag = 5, spread = 180, acc = V3(0, -8, 0), z = 1,
	})
	if w >= 2 then -- ⑧ 집중선 · ⑨ 두 번째 고리
		Kit.board("ig_burstlines_soft", p, R * 3.6, pal.hot, { life = 0.2, flip = true, bright = 1.8 * G, rot = rng:NextNumber(0, 360), z = 1 })
		Kit.after(0.07, function()
			Kit.board(rc("ring"), p, R * 3.8, pal.hot, { life = 0.36, from = 0.1, grow = 1, fadeOut = 0.26, bright = 2.6 * G, t0 = 0.25, rot = rng:NextNumber(0, 360), z = 1 })
		end)
	end
end

---------------------------------------------------------------- ② 절정: 멈칫 + 흰 심지 번쩍 + 화면 튐
-- power 0~1.2 · mine 이면 내 동작 멈칫(hitStop)과 카메라 당김을 크게
function L.core(g: Vector3, pal, power: number, mine: boolean, o)
	o = o or {}
	if mine and (o.stop or 0.07) > 0 then
		task.delay(0.02, function() -- 동작이 「타격 뒤 빠르게」로 바뀐 뒤에 멈춰야 그 빠르기로 이어진다
			AnimPlay.hitStop(o.stop or 0.07)
		end)
	end
	if o.screen ~= false then
		ScreenFx.impact(if mine then 0.9 * power else 0.35 * power, pal.main)
		if mine and power >= 0.8 then
			ScreenFx.impactFrame(pal.main) -- 큰 절정: 빛이 확 번지는 한 컷(12-13 B안)
		end
	end
	local h = o.h or 1.3
	local G = pal.glow or 1 -- 그림자(도적)는 빛을 줄여 하얗게 날아가지 않게(12-13)
	-- 12-16: o.flare(번쩍 판 크기 배율) · o.light(주변 비춤 배율) — 몸 가까이 터지는 스킬(돌진·방패·버프)은 작게 해서 화면·허수아비가 하얗게 타지 않게
	local FL, LI = o.flare or 1, o.light or 1
	Kit.board("flare", g + V3(0, h, 0), 13 * power * (0.6 + 0.4 * G) * FL, if G < 1 then pal.main else pal.hot, { life = 0.12, fadeOut = 0.09, bright = 3.2 * G, double = true, t0 = 1 - G * 0.9 - 0.1 })
	L.impact(g + V3(0, h * 0.85, 0), pal, 4.2 * power * math.max(FL, 0.35), if FL < 1 then 2 else 3)
	Kit.flash(g + V3(0, 2, 0), pal.main, 14 * power, 0.2, 1.9 * G * LI)
	if o.sfx ~= false then -- 쿵 + 색 묶음 음색 + 땅을 치면 바위 깨짐(o.ground = false 면 뺌: 함성·방패·하늘 쪽)
		Sfx.core(g, PAL_NAME[pal], power, mine, o.ground)
	end
end

---------------------------------------------------------------- ③ 바닥 균열(자람 → 식음 → 흉터)
-- size: 칸 · yaw: 도(nil 이면 무작위) · o.hotLayer: 흰 심지 겹(큰 타격에만) · o.grow: 뻗는 시간
function L.crack(g: Vector3, pal, size: number, yaw: number?, o)
	o = o or {}
	local grow = o.grow or 0.24
	local y = yaw or rng:NextNumber(0, 360)
	if o.hotLayer then
		Kit.floor("ig_crack_grow", g, size, pal.hot, { life = grow + 0.06, flipT = grow, yaw = y, bright = 2.8, fadeOut = 0.12, z = 4 })
	end
	Kit.floor("ig_crack_grow", g, size, pal.main, { life = o.life or 1.2, flipT = grow, yaw = y, bright = o.bright or 4, fadeOut = 0.75, z = 3, color2 = pal.deep })
	if o.scar ~= false then
		Kit.floor("ig_crack_scar", g, size, pal.dark, { life = o.scarLife or 3, fadeIn = 0.3, fadeOut = 1.1, yaw = y, t0 = 0.05, li = 1, z = 1 })
	end
end

---------------------------------------------------------------- ④ 충격파: 흰 테(빠름) → 본색 테 → 바닥 바람선
function L.shock(g: Vector3, pal, r: number, o)
	o = o or {}
	Kit.floor("ig_ring", g, r * 2, pal.hot, { life = 0.28, from = 0.08, grow = 1, fadeOut = 0.18, bright = 3, z = 5 })
	Kit.floor("ig_ring", g, r * 1.45, pal.main, { life = 0.5, from = 0.12, grow = 1, fadeOut = 0.32, bright = 2.4, t0 = 0.15, z = 5 })
	if o.wind ~= false then
		for k = 0, 2 do
			Kit.floor("windline", g + V3(0, 0.3, 0), r * 1.05, pal.hot, { life = 0.34, from = 0.25, grow = 1.1, spin = 260, rot = k * 120, fadeOut = 0.2, t0 = 0.25, bright = 2, z = 6 })
		end
	end
	if o.sfx ~= false then
		Sfx.layer("shock", g, { vol = math.clamp(r / 10, 0.45, 1.2) })
	end
end

-- 낮게 깔리며 바깥으로 밀려나는 흙먼지(크기 제각각) — n 개를 고리로
function L.dustSkirt(g: Vector3, pal, power: number, n: number?, o)
	o = o or {}
	n = n or 12
	local r0 = o.r0 or 1.8
	for i = 1, n do
		local a = (i / n + rng:NextNumber(-0.03, 0.03)) * math.pi * 2
		local d = V3(math.cos(a), 0, math.sin(a))
		local big = rng:NextNumber(0.7, 1.4)
		Kit.emit(CFrame.lookAt(g + d * r0 + V3(0, 0.5, 0), g + d * (r0 + 2) + V3(0, 0.9, 0)), {
			tex = "ig_dust", n = 1, life = { 0.5, 0.8 }, size = { 2.2 * big * power, 4.2 * big * power }, color = pal.dust, li = 0.45, bright = 1.2, transp = { 0.05, 0.1, 1 },
			dir = "Front", speed = { 14 * power, 22 * power }, spread = 8, drag = 5, acc = V3(0, 3, 0), rot = { 0, 360 }, rotSpeed = { -40, 40 }, fps = 20, z = -0.5,
		})
	end
	if o.sfx ~= false then -- 센 타격은 돌무더기 무너지는 소리, 약하면 돌 조금 흩어짐
		if power >= 0.8 then
			Sfx.layer("debris", g, { vol = power * 0.9 })
		else
			Sfx.layer("rubble", g, { vol = power + 0.3 })
		end
	end
end

-- 흙먼지 한 덩이(위로 솟음) — 갈래 끝·착지 등
function L.dustPuff(p: Vector3, pal, size: number, n: number?)
	Kit.emit(p + V3(0, 0.6, 0), {
		tex = "ig_dust", n = n or 2, box = V3(1.5, 0.4, 1.5), life = { 0.55, 0.85 }, size = { size * 0.55, size }, color = pal.dust, li = 0.45, bright = 1.2, transp = { 0.05, 0.12, 1 },
		speed = { 6, 11 }, spread = 22, drag = 2.5, rotSpeed = { -30, 30 }, fps = 18, z = -0.5,
	})
end

-- 튀는 불티(본색, 끝이 흰빛)
function L.sparks(p: Vector3, pal, n: number, speed: number, o)
	o = o or {}
	Kit.sparks(p, pal.main, n, speed, { dir = o.dir or "Top", spread = o.spread or { 70, 70 }, acc = o.acc or V3(0, -60, 0), drag = 0.5, life = o.life or { 0.3, 0.6 }, bright = 3 })
end

---------------------------------------------------------------- ⑤ 식음: 바닥에서 피어오르는 불씨
function L.embers(center: Vector3, pal, box: Vector3, o)
	o = o or {}
	Kit.after(o.delay or 0.35, function()
		Kit.emit(center + V3(0, 0.4, 0), {
			tex = "spark", rate = o.rate or 26, dur = o.dur or 0.7, box = box, life = { 0.6, 1.1 }, size = { 0.35, 0.25, 0 }, color = { pal.hot, pal.main },
			bright = 2.6, le = 1, speed = { 2, 5 }, spread = 20, acc = V3(0, 3, 0), drag = 0.5, orient = "VelocityParallel",
		})
	end)
end

---------------------------------------------------------------- 주 모양 재료: 틈이 벌어진 바위 가시(껍질 + 속 심지)
-- k: 크기 · hold: 서 있는 시간 · d: 기울 방향(앞)
function L.rockSpike(at: Vector3, d: Vector3, k: number, hold: number, pal)
	local lean = CFrame.lookAt(Vector3.zero, d) * CFrame.Angles(math.rad(-rng:NextNumber(14, 32)), 0, math.rad(rng:NextNumber(-12, 12)))
	local rot = lean * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	local set = { "quake_rock_a", "quake_rock_b", "quake_rock_c" }
	Kit.rise(set[rng:NextInteger(1, 3)], at, rot, k * 1.15, k * 1.45, pal.rock, { material = Enum.Material.Slate, up = 0.08, hold = hold, down = 0.35, t1 = 0 })
	Kit.rise("quake_core", at, rot, k * 0.96, k * 1.34, pal.main, { material = Enum.Material.Neon, up = 0.08, hold = hold, down = 0.35, t1 = 0, color2 = pal.deep:Lerp(pal.dark, 0.55) }) -- 서 있는 동안 식어 어두운 숯빛으로(12-12 「바위가 너무 빨갛게 남음」)
end

---------------------------------------------------------------- (12-16) 디스코드 공개 이펙트에서 배운 재료
-- 아지랑이(공기 일그러짐): ForceField 재질 공이 빠르게 커지며 사라짐 — 공개 「Distorson」 이펙트 방식(뒤집힌 구 + ForceField)
--   흰 번쩍 없이도 「쾅」 하는 충격이 공기로 보임. 색은 본색을 아주 옅게
function L.distort(p: Vector3, pal, size: number, life: number?)
	if Kit.lod(p) == 0 then
		return
	end
	local t = life or 0.28
	local b = Kit.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * (size * 0.25), CFrame = CFrame.new(p), Color = pal.main, Material = Enum.Material.ForceField, Transparency = 0.15 })
	Kit.tween(b, t, { Size = Vector3.one * size, Transparency = 1 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	Kit.kill(b, t + 0.05)
end

-- 모이는 속도선: 타격 직전 0.12초 동안 바깥에서 한 점으로 빨려 드는 짧은 선(공개 HitEffect 의 음수 속도 선)
function L.converge(p: Vector3, pal, r: number, n: number?)
	Kit.emit(p, {
		tex = "windline", n = n or 14, shape = "Sphere", style = "Surface", inout = "Inward", box = Vector3.one * (r * 2), life = { 0.1, 0.16 },
		size = { r * 0.5, r * 0.1 }, color = pal.main, bright = 2.2, le = 0.4, speed = { r * 7, r * 9 }, orient = "VelocityParallel", rot = { 90, 90 },
		transp = { 0.2, 0.2, 1 },
	})
end

return L
