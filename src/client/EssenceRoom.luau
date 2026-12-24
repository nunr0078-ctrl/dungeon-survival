-- 정수 강화 방(12-24): 신전 사제 아델린의 정수 강화 창. 방·연출은 EssenceStage/EssenceFx, 화면은 대장간 강화 창과 같은 RoomKit
--   사용자 「대장간과 최대한 동일한 UI」 · 규칙(DECISIONS §15·§17): 색은 아이보리 + 금 하나 · 결과를 글로 쓰지 않음 · 설명 글 없음
--   흐름: 「강화하기」 → 판이 양옆으로 빠짐 → 서버가 정한 결과로 연출(스페이스·클릭 = 건너뛰기) → 판이 돌아오며 새 숫자
--   수치는 Config/EssenceEnh. 전에 쓰던 EssenceEnhWindow(12-16, 결과를 큰 글씨로 띄우던 창)를 대신함
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Essences = require(ReplicatedStorage.Shared.Config.Essences)
local EssenceEnh = require(ReplicatedStorage.Shared.Config.EssenceEnh)
local IconAssets = require(ReplicatedStorage.Shared.Config.IconAssets)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Stats = require(ReplicatedStorage.Shared.Config.Stats)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local EssenceOrb = require(script.Parent.EssenceOrb)
local EssenceStage = require(script.Parent.EssenceStage)
local K = require(script.Parent.RoomKit)

local C = UIKit.C
local txt, hair, comma = K.txt, K.hair, K.comma
local player = Players.LocalPlayer

local EssenceRoom = {}

local room = nil :: any -- 열린 방(RoomKit.open)
local busy = false -- 연출 중
local wait: any = nil -- 서버 답 기다리는 중 { index, enh, rainbow }
local sel = 1 -- 고른 정수(흡수한 순서)
local useUp, useGuard = false, false
local onStage = nil :: string? -- 제단에 떠 있는 것(같으면 다시 안 만듦)
local scroll = { y = 0 }

function EssenceRoom.busy(): boolean
	return busy
end

---------------------------------------------------------------- 자료(서버가 속성으로 보냄: Essences "id:색,…" · EssenceEnh "단계,…" 같은 순서)
local function absorbed(): { any }
	local list = {}
	local levels = string.split(player:GetAttribute("EssenceEnh") or "", ",")
	local i = 0
	for part in string.gmatch(player:GetAttribute("Essences") or "", "[^,]+") do
		i += 1
		local id, color = part:match("^(%w+):(%d+)$")
		local e = id and Essences.list[id]
		if e then
			local c = e.colors[tonumber(color) or 1] or e.colors[1]
			table.insert(list, { index = i, id = id, e = e, color = c.color, enh = tonumber(levels[i]) or 0 })
		end
	end
	return list
end

local function invCount(id: string): number
	local n = 0
	for part in string.gmatch(player:GetAttribute("EssenceInvIds") or "", "[^,]+") do
		if part == id then
			n += 1
		end
	end
	return n
end

-- 큰 수는 짧게(골드: 12,340,000 → 1,234만)
local function short(n: number): string
	if n >= 100000000 then
		return (string.format("%.1f", n / 100000000):gsub("%.0$", "")) .. "억"
	elseif n >= 10000 then
		return comma(n / 10000) .. "만"
	end
	return comma(n)
end

---------------------------------------------------------------- 그리기
local draw: (pop: boolean?) -> ()

local function drawList(root, H: number, list: { any })
	local rows = {}
	for i, ess in list do
		table.insert(rows, {
			name = ess.e.name, level = ess.enh, on = i == sel,
			art = function(f, s: number, at: UDim2)
				EssenceOrb.icon(f, ess.color, ess.e.rainbow, s, at, 3)
			end,
			tap = function()
				if not busy then
					sel = i
					draw()
				end
			end,
		})
	end
	K.list(root, H, "정수 강화", rows, 0, scroll, "흡수한 정수가 없다")
end

local function press(ess, opts)
	if busy or wait then
		return
	end
	busy = true
	local w: any = { index = ess.index, enh = ess.enh, rainbow = ess.e.rainbow }
	wait = w
	room.away()
	Remotes.EssenceAction:FireServer("enhance", ess.index, opts)
	task.delay(4, function() -- 서버가 거절했으면(모자람·너무 멂) 되돌림
		if wait == w then
			wait, busy = nil, false
			draw()
		end
	end)
end

local HELP_Y = 500 -- 능력치가 가장 많은 정수(9개 = 두 칸 다섯 줄)에 맞춘 자리(도움 칸·재료·단추가 정수를 바꿔도 안 움직임)

local function drawDetail(root, W: number, ess, pop: boolean?)
	local w = K.WIDE
	local x = W - K.EDGE - w
	local e, lv = ess.e, ess.enh
	local target = lv + 1
	local top = lv >= EssenceEnh.MAX
	local y = K.head(root, x, 116, w, e.name .. "의 정수", lv, top, pop)
	-- 능력치: 다섯까지는 한 줄씩, 더 많으면 두 칸으로
	local rows = {}
	for _, sid in Stats.order do
		local v = e.statIds[sid]
		if v then
			local a, b = EssenceEnh.scale(v, lv), EssenceEnh.scale(v, target)
			table.insert(rows, { Stats.list[sid].name, string.format("%+d", a), if top or a == b then nil else string.format("%+d", b) })
		end
	end
	table.insert(rows, { "스킬 위력", string.format("+%d%%", lv * EssenceEnh.SKILL_PER * 100 + 0.5), if top then nil else string.format("+%d%%", target * EssenceEnh.SKILL_PER * 100 + 0.5) })
	local two = #rows > 4
	local step = if two then 24 else 28
	for i, r in rows do
		if two then
			local half = (w - 24) / 2
			K.stat(root, x + ((i - 1) % 2) * (half + 24), y + math.floor((i - 1) / 2) * step, half, r[1], r[2], r[3], true)
		else
			K.stat(root, x, y + (i - 1) * step, w, r[1], r[2], r[3])
		end
	end
	y += (if two then math.ceil(#rows / 2) else #rows) * step + 10
	hair(root, x, y, w, 1, C.BRACKET, 0.35, 1)
	y += 10
	if top then
		txt({ Position = UDim2.fromOffset(x, y + 4), Size = UDim2.fromOffset(w, 40), Text = "끝까지 올랐다", TextSize = 19, TextColor3 = C.DIM, Parent = root })
		return
	end

	local upN, guardN = player:GetAttribute("EssEnhUpTickets") or 0, player:GetAttribute("EssEnhGuardTickets") or 0
	useUp, useGuard = useUp and upN > 0, useGuard and guardN > 0 -- 다 쓰면 꺼 둠
	local breaks = EssenceEnh.breaks(target)
	local guardOn = useGuard and breaks
	K.rate(root, x, y, w, EssenceEnh.pct(EssenceEnh.rate(target, useUp)))
	y += 54
	K.line(root, x, y, w, "실패", if not breaks then "그대로" elseif guardOn then "파괴 막음" else "부서짐", if guardOn then C.GOLD else C.TEXT)
	y += 30
	y = math.max(y + 10, HELP_Y)

	local function flip(n: number, fn: () -> ()): () -> ()
		return function()
			if busy then
				return
			end
			if n <= 0 then
				require(script.Parent.SoulShopClient).open("util")
				return
			end
			fn()
			draw()
		end
	end
	K.helps(root, x, y, w, {
		{ id = "ess_enh_up_ticket", n = upN, on = useUp, usable = true, label = "상승권", eff = "×" .. EssenceEnh.UP_MULT, tap = flip(upN, function()
			useUp = not useUp
		end) },
		{ id = "ess_enh_guard_ticket", n = guardN, on = guardOn, usable = breaks, label = "보호권", eff = "파괴 막음", tap = flip(guardN, function()
			useGuard = not useGuard
		end) },
	})
	y += 104
	hair(root, x, y, w, 1, C.BRACKET, 0.35, 1)
	y += 10

	local cost = EssenceEnh.cost(e.grade, target)
	local gold = player:GetAttribute("Gold") or 0
	local stones = player:GetAttribute(Manastones.attr(cost.stoneGrade)) or 0
	local dupes = invCount(ess.id)
	local okG, okS, okD = gold >= cost.gold, stones >= cost.stones, not cost.dupe or dupes > 0
	K.cost(root, x, y, w, function(f, _s: number, at: UDim2)
		UIKit.coin(f, at - UDim2.fromOffset(16, 16), 32)
	end, "골드", short(cost.gold), short(gold), okG)
	y += 36
	K.cost(root, x, y, w, IconAssets.itemOf("stone_" .. cost.stoneGrade), Manastones.name(cost.stoneGrade), comma(cost.stones), comma(stones), okS)
	y += 36
	if cost.dupe then
		K.cost(root, x, y, w, function(f, s: number, at: UDim2)
			EssenceOrb.icon(f, ess.color, e.rainbow, s, at, 3)
		end, e.name .. "의 정수", "1", tostring(dupes), okD)
	end
	y += 46
	local ok = okG and okS and okD
	K.button(root, x, y, w, if ok then "강화하기" elseif not okG then "골드가 모자라다" elseif not okS then "마석이 모자라다" else "같은 정수가 필요하다", ok, function()
		press(ess, { up = useUp, guard = guardOn })
	end)
end

draw = function(pop: boolean?)
	if not room or busy then
		return
	end
	local list = absorbed()
	sel = math.clamp(sel, 1, math.max(1, #list))
	local ess = list[sel]
	local key = ess and table.concat({ ess.index, ess.id, ess.color:ToHex() }, "|") or ""
	if key ~= onStage then
		onStage = key
		room.stage.setItem(if ess then { color = ess.color, rainbow = ess.e.rainbow } else nil)
	end
	local left, right, W, H = room.sheet()
	drawList(left, H, list)
	if ess then
		drawDetail(right, W, ess, pop)
	end
end

local KIND = { success = "success", fail = "fail", broken = "destroyed" }
local function onResult(e)
	local w = wait
	if not w or not room or type(e) ~= "table" or e.index ~= w.index then
		return
	end
	wait = nil
	local kind = if e.guarded then "guarded" else KIND[e.result] or "fail"
	local mine = room
	mine.stage.play(kind, { to = w.enh + 1, rainbow = w.rainbow }, function()
		busy = false
		if room ~= mine then
			return
		end
		if kind == "destroyed" then
			onStage = nil -- 빈 제단 → 남은 정수가 새로 떠오름
		end
		draw(kind == "success")
	end)
end

---------------------------------------------------------------- 열기
local opening = false
function EssenceRoom.open()
	if room or opening then
		return
	end
	opening = true
	EssenceOrb.warm()
	onStage, scroll.y, busy, wait = nil, 0, false, nil
	local r = K.open({
		name = "EssenceRoom",
		stage = EssenceStage.open,
		closable = function()
			return not busy
		end,
		onClose = function()
			busy, wait = false, nil
			room = nil
		end,
	})
	opening = false
	if not r then
		return
	end
	room = r
	local conns = r.win.conns
	table.insert(conns, Remotes.EssEnhResult.OnClientEvent:Connect(onResult))
	local function redraw()
		draw()
	end
	table.insert(conns, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw))
	-- 강화 한 번에 속성 여럿이 한꺼번에 바뀌므로 한 프레임에 한 번만 다시 그림
	local queued = false
	local function soon()
		if not queued then
			queued = true
			task.defer(function()
				queued = false
				draw()
			end)
		end
	end
	local watch = { "Essences", "EssenceEnh", "EssenceInvIds", "Gold", "EssEnhUpTickets", "EssEnhGuardTickets" }
	for _, g in Manastones.GRADES do
		table.insert(watch, Manastones.attr(g))
	end
	for _, a in watch do
		table.insert(conns, player:GetAttributeChangedSignal(a):Connect(soon))
	end
	draw()
	while EssenceOrb.warmth() < 2.6 do -- 구슬 그림이 그려질 때까지 가림막을 덮어 둠(신전 앞에서 이미 해 뒀으면 바로)
		task.wait(0.1)
	end
	r.show()
end

return EssenceRoom
