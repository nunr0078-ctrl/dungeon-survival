-- 강화 방(12-24): 대장간 강화 창. 방·연출은 ForgeStage/ForgeFx, 여기는 양쪽 글자 판과 흐름
--   사용자 확정: 배치 「가」(방 전체) + 판 「1. 판 없이 글자만」 — 양 끝만 어둡게 깔고 왼쪽 장비 목록 · 오른쪽 큰 숫자
--   규칙(DECISIONS §15·§17): 색은 아이보리 + 금 하나 · 결과를 글로 쓰지 않음 · 설명 글 없음
--   흐름: 「강화하기」 → 판이 양옆으로 빠짐 → 서버가 정한 결과로 연출(스페이스·클릭 = 건너뛰기) → 판이 돌아오며 새 숫자
--   튜토리얼 표시: 줄 = smith_row_<uid>(고르지 않은 것) · 단추 = smith_enhance
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local IconAssets = require(ReplicatedStorage.Shared.Config.IconAssets)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Treasures = require(ReplicatedStorage.Shared.Config.Treasures)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ForgeStage = require(script.Parent.ForgeStage)
local GearUI = require(script.Parent.GearUI)
local K = require(script.Parent.RoomKit)

local C = UIKit.C
local txt, hair, comma = K.txt, K.hair, K.comma
local player = Players.LocalPlayer

local EnhanceRoom = {}

local room = nil :: any -- 열린 방(RoomKit.open)
local busy = false -- 연출 중
local wait: any = nil -- 서버 답 기다리는 중 { uid, kill }
local sel = nil :: string?
local useUp, useGuard = false, false
local rateT, guardT = nil :: string?, nil :: string? -- 넣은 보물(누를 때마다 가진 것을 차례로)
local onStage = nil :: string? -- 모루에 올라간 것(같으면 다시 안 만듦)
local scroll = { y = 0 } -- 목록 스크롤 자리

function EnhanceRoom.busy(): boolean
	return busy
end

---------------------------------------------------------------- 자료
local function data()
	return require(script.Parent.SmithClient).data
end

local function find(uid: string?): any
	for _, it in data().equipment do
		if it.uid == uid then
			return it
		end
	end
	return nil
end

-- 끼고 있는 것(부위 차례) 먼저, 그다음 가방(단계·강화 높은 것부터)
local function listed(): ({ any }, number)
	local d = data()
	local out, on = {}, {}
	for _, slot in Equipment.SLOTS do
		local it = d.equipped[slot] and find(d.equipped[slot])
		if it and not on[it.uid] then
			on[it.uid] = true
			table.insert(out, it)
		end
	end
	local worn, rest = #out, {}
	for _, it in d.equipment do
		if not on[it.uid] then
			table.insert(rest, it)
		end
	end
	table.sort(rest, function(a, b)
		local ta, tb = if a.numbers then 7 else a.tier or 1, if b.numbers then 7 else b.tier or 1
		if ta ~= tb then
			return ta > tb
		end
		if (a.level or 0) ~= (b.level or 0) then
			return (a.level or 0) > (b.level or 0)
		end
		return a.uid < b.uid
	end)
	table.move(rest, 1, #rest, #out + 1, out)
	return out, worn
end

local function itemCount(id: string?): number
	return (id and (data().items or {})[id]) or 0
end

-- 가진 강화 보물(값싼 것부터)
local function owned(want: string): { string }
	local ids = {}
	for id, t in Treasures.list do
		if t.enh and itemCount(id) > 0 and ((want == "rate" and t.enh.rate and not t.enh.guard) or (want == "guard" and t.enh.guard)) then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		return (Treasures.list[a].price or 0) < (Treasures.list[b].price or 0)
	end)
	return ids
end
local function cycle(cur: string?, want: string): string?
	local ids = owned(want)
	return ids[(table.find(ids, cur or "") or 0) + 1]
end

---------------------------------------------------------------- 왼쪽: 장비 목록
local draw: (pop: boolean?) -> ()

local function drawList(root, H: number)
	local items, worn = listed()
	local rows = {}
	for _, it in items do
		table.insert(rows, {
			name = Equipment.displayName(it), level = it.level or 0, on = it.uid == sel, tag = "smith_row_" .. it.uid,
			art = function(f, s: number, at: UDim2)
				GearUI.itemArt(f, it, it.slot, GearUI.color(it), s, at, 3, UDim2.fromOffset(s, s))
			end,
			tap = function()
				if not busy then
					sel = it.uid
					draw()
				end
			end,
		})
	end
	K.list(root, H, "강화", rows, worn, scroll, "장비가 없다")
end

---------------------------------------------------------------- 오른쪽: 고른 장비
local HELP_Y = 480 -- 능력치 두 줄 + 실패·파괴 두 줄일 때의 자리
local STAT = { { "atk", "공격력" }, { "def", "방어력" }, { "hp", "체력" } }

local function press(it, opts)
	if busy or wait then
		return
	end
	local uid = it.uid
	busy = true
	local w: any = { uid = uid, it = it }
	wait = w
	room.away()
	Remotes.EquipAction:FireServer("enhance", uid, opts)
	task.delay(4, function() -- 서버가 거절했으면(모자람·너무 멂) 되돌림
		if wait == w then
			wait, busy = nil, false
			draw()
		end
	end)
end

local function drawDetail(root, W: number, it, pop: boolean?)
	local w = K.WIDE
	local x = W - K.EDGE - w
	local level, max = it.level or 0, Equipment.maxLevel(it)
	local top = level >= max
	local y = K.head(root, x, 116, w, Equipment.displayName(it), level, top, pop)
	local after = table.clone(it)
	after.level = level + 1
	local a, b = Equipment.statsOf(it), Equipment.statsOf(after)
	for _, s in STAT do
		if (a[s[1]] or 0) > 0 then
			K.stat(root, x, y, w, s[2], comma(a[s[1]] + 0.5), if top then nil else comma(b[s[1]] + 0.5))
			y += 30
		end
	end
	y += 10
	hair(root, x, y, w, 1, C.BRACKET, 0.35, 1)
	y += 14
	if top then
		txt({ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 40), Text = "끝까지 올랐다", TextSize = 19, TextColor3 = C.DIM, Parent = root })
		return
	end

	local row = (if it.numbers then Equipment.ENHANCE_NUMBERS else Equipment.ENHANCE)[level + 1]
	local upN, guardN = player:GetAttribute("EnhanceUpTickets") or 0, player:GetAttribute("EnhanceGuardTickets") or 0
	useUp, useGuard = useUp and upN > 0, useGuard and guardN > 0 -- 다 쓰면 꺼 둠
	rateT = if itemCount(rateT) > 0 then rateT else nil
	guardT = if itemCount(guardT) > 0 then guardT else nil
	local upOn, guardOn = useUp and row[1] < 100, useGuard and row[3] > 0
	local rt, gt = rateT and Treasures.list[rateT], guardT and Treasures.list[guardT]
	local gtUse = gt ~= nil and ((gt.enh.guard == "destroy" and row[3] > 0) or (gt.enh.guard == "down" and (row[2] > 0 or row[3] > 0)))
	local rtUse = rt ~= nil and row[1] < 100
	local bonus = (if rtUse then rt.enh.rate else 0) + (if gtUse and gt.enh.rate then gt.enh.rate else 0)
	local chance = math.min(100, row[1] + (if upOn then 10 else 0) + bonus)
	local keepDown = gtUse and gt.enh.guard == "down"
	local keepBreak = guardOn or (gtUse and gt.enh.guard == "destroy")

	K.rate(root, x, y, w, chance .. "%")
	y += 56
	if chance < 100 then
		K.line(root, x, y, w, "실패", if row[2] <= 0 or keepDown then "그대로" elseif row[2] == 1 then "한 단계 떨어짐" else row[2] .. "단계 떨어짐", if keepDown then C.GOLD else C.TEXT)
		y += 30
		if row[3] > 0 then
			K.line(root, x, y, w, "파괴", if keepBreak then "막음" else row[3] .. "%", if keepBreak then C.GOLD else C.TEXT)
			y += 30
		end
	end
	-- 도움 칸·마석·단추는 늘 같은 자리: 능력치가 한 줄이든 두 줄이든, 파괴가 있든 없든 단추가 안 움직여야 연달아 누른다
	y = math.max(y + 14, HELP_Y)

	local rId, gId = rateT or owned("rate")[1], guardT or owned("guard")[1]
	local function idle(fn: () -> ()): () -> ()
		return function()
			if not busy then
				fn()
			end
		end
	end
	K.helps(root, x, y, w, {
		{ id = "enhance_up_ticket", n = upN, on = upOn, usable = row[1] < 100, label = "상승권", eff = "+10%", tap = idle(function()
			if upN <= 0 then
				require(script.Parent.SoulShopClient).open("util")
				return
			end
			useUp = not useUp
			draw()
		end) },
		{ id = "enhance_guard_ticket", n = guardN, on = guardOn, usable = row[3] > 0, label = "보호권", eff = "파괴 막음", tap = idle(function()
			if guardN <= 0 then
				require(script.Parent.SoulShopClient).open("util")
				return
			end
			useGuard = not useGuard
			draw()
		end) },
		{ id = rId or "GobQuartz", n = itemCount(rId), on = rtUse, usable = row[1] < 100, label = "성공 보물", eff = if rt then "+" .. rt.enh.rate .. "%" else "", tap = if rId then idle(function()
			rateT = cycle(rateT, "rate")
			draw()
		end) else nil },
		{ id = gId or "Mercurial", n = itemCount(gId), on = gtUse, usable = row[2] > 0 or row[3] > 0, label = "보호 보물", eff = if keepDown then "하락 막음" else "파괴 막음", tap = if gId then idle(function()
			guardT = cycle(guardT, "guard")
			draw()
		end) else nil },
	})
	y += 116
	hair(root, x, y, w, 1, C.BRACKET, 0.35, 1)
	y += 14

	local g = Manastones.forEnhance(it.tier, level, it.numbers ~= nil)
	local cost = Equipment.enhanceCost(it.tier or 1, level, it.numbers ~= nil)
	local have = player:GetAttribute(Manastones.attr(g)) or 0
	local ok = have >= cost
	K.cost(root, x, y, w, IconAssets.itemOf("stone_" .. g), Manastones.name(g), comma(cost), comma(have), ok)
	y += 52
	K.button(root, x, y, w, if ok then "강화하기" else "마석이 모자라다", ok, function()
		press(it, { up = upOn, guard = guardOn, rateT = if rtUse then rateT else nil, guardT = if gtUse then guardT else nil })
	end, "smith_enhance")
end

---------------------------------------------------------------- 그리기
draw = function(pop: boolean?)
	if not room or busy then
		return
	end
	local it = find(sel)
	if not it then
		it = listed()[1]
		sel = it and it.uid
	end
	-- 모루
	local key = it and table.concat({ it.uid, tostring(it.tier), tostring(it.numbers) }, "|") or ""
	if key ~= onStage then
		onStage = key
		room.stage.setItem(it)
	end
	local left, right, W, H = room.sheet()
	drawList(left, H)
	if it then
		drawDetail(right, W, it, pop)
	end
end

local KIND = { success = "success", fail = "fail", down = "down", destroyed = "destroyed" }
local function onResult(e)
	local w = wait
	if not w or not room or e.uid ~= w.uid then
		return
	end
	wait = nil
	local kind = KIND[e.enhanceResult] or "fail"
	if e.guarded then
		kind = if kind == "down" then "guarded" else "held" -- 부서질 것을 막음 · 떨어질 것을 막음
	end
	local mine = room
	mine.stage.play(kind, { to = (w.it.level or 0) + 1, numbers = w.it.numbers }, function()
		busy = false
		if room ~= mine then
			return
		end
		if kind == "destroyed" then
			sel = nil
		end
		draw(kind == "success")
	end)
end

---------------------------------------------------------------- 열고 닫기
-- opts.back = 닫으면 대장간 창으로 돌아감(그 창의 탭으로 들어온 경우)
local opening = false
function EnhanceRoom.open(opts: any?)
	opts = opts or {}
	if room or opening then
		return
	end
	opening = true
	onStage, scroll.y, busy, wait = nil, 0, false, nil
	local r = K.open({
		name = "EnhanceRoom",
		stage = function()
			return ForgeStage.open({})
		end,
		before = function()
			Remotes.EquipAction:FireServer("sync")
		end,
		closable = function()
			return not busy
		end,
		onClose = function(instant: boolean?)
			busy, wait = false, nil
			room = nil
			if opts.back and not instant then
				require(script.Parent.SmithClient).open(nil)
			end
		end,
	})
	opening = false
	if not r then
		return
	end
	room = r
	local conns = r.win.conns
	table.insert(conns, Remotes.EquipSync.OnClientEvent:Connect(function(e)
		if type(e) == "table" and e.enhanceResult then
			onResult(e)
		end
	end))
	local function redraw()
		draw()
	end
	table.insert(conns, require(script.Parent.SmithClient).changed:Connect(redraw))
	table.insert(conns, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw))
	for _, a in { "EnhanceUpTickets", "EnhanceGuardTickets" } do
		table.insert(conns, player:GetAttributeChangedSignal(a):Connect(redraw))
	end
	draw()
	r.show()
end

return EnhanceRoom
