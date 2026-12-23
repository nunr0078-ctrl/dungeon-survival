-- 강화 방(12-24): 대장간 강화 창. 방·연출은 ForgeStage/ForgeFx, 여기는 양쪽 글자 판과 흐름
--   사용자 확정: 배치 「가」(방 전체) + 판 「1. 판 없이 글자만」 — 양 끝만 어둡게 깔고 왼쪽 장비 목록 · 오른쪽 큰 숫자
--   규칙(DECISIONS §15·§17): 색은 아이보리 + 금 하나 · 결과를 글로 쓰지 않음 · 설명 글 없음
--   흐름: 「강화하기」 → 판이 양옆으로 빠짐 → 서버가 정한 결과로 연출(스페이스·클릭 = 건너뛰기) → 판이 돌아오며 새 숫자
--   튜토리얼 표시: 줄 = smith_row_<uid>(고르지 않은 것) · 단추 = smith_enhance
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local IconAssets = require(ReplicatedStorage.Shared.Config.IconAssets)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)
local Treasures = require(ReplicatedStorage.Shared.Config.Treasures)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ForgeStage = require(script.Parent.ForgeStage)
local GearUI = require(script.Parent.GearUI)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local TutorTag = require(script.Parent.TutorTag)
local Window = require(script.Parent.Window)

local new, C = UIKit.new, UIKit.C
local L, R, MID = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local rgb = Color3.fromRGB
local player = Players.LocalPlayer
local IVORY, GREY, DARK = rgb(238, 232, 220), rgb(118, 114, 107), rgb(92, 88, 82)
local BASE_H, MIN_W = 900, 1360 -- 이 크기로 그리고 화면에 맞춰 줄임
local EDGE = 56 -- 화면 끝에서 글자까지

local EnhanceRoom = {}

local win, stage = nil :: any, nil :: any
local busy = false -- 연출 중
local wait: any = nil -- 서버 답 기다리는 중 { uid, kill }
local sel = nil :: string?
local useUp, useGuard = false, false
local rateT, guardT = nil :: string?, nil :: string? -- 넣은 보물(누를 때마다 가진 것을 차례로)
local onStage = nil :: string? -- 모루에 올라간 것(같으면 다시 안 만듦)
local holdL, holdR: any, any = nil, nil
local listY = 0 -- 목록 스크롤 자리

function EnhanceRoom.busy(): boolean
	return busy
end

---------------------------------------------------------------- 그리는 도구
local function txt(p)
	p.BackgroundTransparency = 1
	p.FontFace = p.FontFace or UIKit.Font
	p.TextColor3 = p.TextColor3 or C.TEXT
	p.TextSize = p.TextSize or 16
	p.RichText = true
	p.TextXAlignment = p.TextXAlignment or L
	return UIKit.outline(new("TextLabel", p))
end

local function hair(parent, x, y, w, h, col, a, b)
	local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = col, BorderSizePixel = 0, Parent = parent })
	new("UIGradient", { Transparency = NumberSequence.new(a, b), Parent = f })
	return f
end

local function click(parent, onClick)
	local b = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 9, Parent = parent })
	b.Activated:Connect(onClick)
	return b
end

local function comma(n: number): string
	return ((tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()):gsub("^,", ""))
end

local function shade(parent, left: boolean, w: number)
	local f = new("Frame", {
		AnchorPoint = Vector2.new(if left then 0 else 1, 0), Position = UDim2.fromScale(if left then 0 else 1, 0), Size = UDim2.new(0, w, 1, 0),
		BackgroundColor3 = rgb(8, 6, 5), BorderSizePixel = 0, Parent = parent,
	})
	new("UIGradient", { Rotation = if left then 0 else 180, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.08), NumberSequenceKeypoint.new(0.55, 0.32), NumberSequenceKeypoint.new(1, 1) }), Parent = f })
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
	local W = 372
	txt({ Position = UDim2.fromOffset(EDGE, 92), Size = UDim2.fromOffset(300, 44), Text = "강화", TextSize = 34, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, Parent = root })
	hair(root, EDGE, 146, W - 12, 1, C.BRACKET, 0.3, 1)
	local sf = new("ScrollingFrame", {
		Position = UDim2.fromOffset(EDGE, 156), Size = UDim2.fromOffset(W + 10, H - 156 - 56), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = C.BRACKET, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), Parent = root,
	})
	local rows, worn = listed()
	local y = 4
	for i, it in rows do
		if i == worn + 1 and worn > 0 then
			hair(sf, 0, y + 10, W - 12, 1, C.BRACKET, 0.55, 1)
			y += 21
		end
		local now = it.uid == sel
		local h = if now then 78 else 60
		local f = new("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(W - 12, h), BackgroundTransparency = 1, Parent = sf })
		if now then
			hair(f, 0, 0, W - 12, h, C.GOLD, 0.88, 1)
			new("Frame", { Position = UDim2.fromOffset(0, 10), Size = UDim2.fromOffset(2, h - 20), BackgroundColor3 = C.GOLD, BorderSizePixel = 0, Parent = f })
		end
		local s = if now then 52 else 38
		GearUI.itemArt(f, it, it.slot, GearUI.color(it), s, UDim2.fromOffset(40, h / 2), 3, UDim2.fromOffset(s, s))
		txt({
			Position = UDim2.fromOffset(80, 0), Size = UDim2.new(1, -150, 1, 0), Text = Equipment.displayName(it), TextSize = if now then 22 else 17,
			TextColor3 = if now then IVORY else C.DIM, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f,
		})
		txt({
			Position = UDim2.new(1, -72, 0, 0), Size = UDim2.new(0, 60, 1, 0), Text = tostring(it.level or 0), TextSize = if now then 34 else 20, FontFace = UIKit.FontHeavy,
			TextColor3 = if now then IVORY else GREY, TextXAlignment = R, Parent = f,
		})
		if not now then
			UIKit.hover(f, click(f, function()
				if not busy then
					sel = it.uid
					draw()
				end
			end))
			TutorTag.set(f, "smith_row_" .. it.uid)
		end
		y += h
	end
	if #rows == 0 then
		txt({ Position = UDim2.fromOffset(16, 0), Size = UDim2.fromOffset(300, 60), Text = "장비가 없다", TextSize = 17, TextColor3 = C.DIM, Parent = sf })
	end
	sf.CanvasSize = UDim2.fromOffset(0, y + 8)
	sf.CanvasPosition = Vector2.new(0, listY)
	sf:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		listY = sf.CanvasPosition.Y
	end)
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
	-- 판이 양옆으로 빠진다
	local out = TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(holdL, out, { Position = UDim2.fromScale(-0.5, 0) }):Play()
	TweenService:Create(holdR, out, { Position = UDim2.fromScale(0.5, 0) }):Play()
	Remotes.EquipAction:FireServer("enhance", uid, opts)
	task.delay(4, function() -- 서버가 거절했으면(모자람·너무 멂) 되돌림
		if wait == w then
			wait, busy = nil, false
			draw()
		end
	end)
end

-- 도움 칸 넷: 켜면 금테 + 효과, 아니면 흐린 그림 + 이름
local function helps(root, x: number, y: number, w: number, slots)
	local step, s = (w + 14) / 4, 60
	for i, h in slots do
		local cx = x + (i - 1) * step
		local f = new("Frame", {
			Position = UDim2.fromOffset(cx, y), Size = UDim2.fromOffset(s + 8, s + 8), BackgroundColor3 = C.GOLD, BackgroundTransparency = if h.on then 0.9 else 1, BorderSizePixel = 0, Parent = root,
		})
		new("UIStroke", { Color = if h.on then C.GOLD else C.BRACKET, Thickness = 1, Transparency = if h.on then 0.1 elseif h.usable and h.n > 0 then 0.5 else 0.75, Parent = f })
		new("ImageLabel", {
			Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(s, s), BackgroundTransparency = 1, Image = IconAssets.itemOf(h.id) or "",
			ImageTransparency = if h.on then 0 elseif h.usable and h.n > 0 then 0.3 else 0.72, ZIndex = 3, Parent = f,
		})
		txt({ Position = UDim2.fromOffset(s - 26, s - 14), Size = UDim2.fromOffset(30, 20), Text = tostring(h.n), TextSize = 15, TextColor3 = if h.on then IVORY else C.DIM, TextXAlignment = R, ZIndex = 5, Parent = f })
		txt({
			Position = UDim2.fromOffset(cx - 14, y + s + 12), Size = UDim2.fromOffset(s + 36, 22), Text = if h.on then h.eff else h.label, TextSize = if h.on then 15 else 13,
			TextColor3 = if h.on then C.GOLD elseif h.usable then C.DIM else DARK, TextXAlignment = MID, Parent = root,
		})
		if h.tap and h.usable then
			UIKit.hover(f, click(f, function()
				if not busy then
					h.tap()
				end
			end))
		end
	end
end

local function drawDetail(root, W: number, it, pop: boolean?)
	local w = 372
	local x = W - EDGE - w
	local y = 116
	local level, max = it.level or 0, Equipment.maxLevel(it)
	local top = level >= max
	txt({ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 38), Text = Equipment.displayName(it), TextSize = 28, FontFace = UIKit.FontHeavy, TextColor3 = C.GOLD, TextTruncate = Enum.TextTruncate.AtEnd, Parent = root })
	y += 46
	-- 지금 → 다음. 큰 숫자 하나
	local big = txt({
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(if top then x else x + 158, y + 44), Size = UDim2.fromOffset(200, 100), Text = tostring(if top then level else level + 1),
		TextSize = 88, FontFace = UIKit.FontHeavy, TextColor3 = IVORY, Parent = root,
	})
	if not top then
		txt({ Position = UDim2.fromOffset(x, y + 34), Size = UDim2.fromOffset(90, 44), Text = tostring(level), TextSize = 38, FontFace = UIKit.FontHeavy, TextColor3 = GREY, Parent = root })
		hair(root, x + 66, y + 58, 82, 1, C.BRACKET, 0.9, 0.2)
	end
	if pop then
		local sc = new("UIScale", { Scale = 1.28, Parent = big })
		TweenService:Create(sc, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	y += 104
	local after = table.clone(it)
	after.level = level + 1
	local a, b = Equipment.statsOf(it), Equipment.statsOf(after)
	for _, s in STAT do
		if (a[s[1]] or 0) > 0 then
			txt({ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(120, 26), Text = s[2], TextSize = 17, TextColor3 = C.DIM, Parent = root })
			txt({
				Position = UDim2.fromOffset(x + w - 240, y), Size = UDim2.fromOffset(240, 26), TextSize = 19, TextColor3 = IVORY, TextXAlignment = R, Parent = root,
				Text = if top then comma(a[s[1]] + 0.5) else string.format('<font color="#76726B">%s</font>   %s', comma(a[s[1]] + 0.5), comma(b[s[1]] + 0.5)),
			})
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

	txt({ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(100, 54), Text = "성공", TextSize = 17, TextColor3 = C.DIM, Parent = root })
	txt({ Position = UDim2.fromOffset(x + w - 200, y), Size = UDim2.fromOffset(200, 54), Text = chance .. "%", TextSize = 44, FontFace = UIKit.FontHeavy, TextColor3 = IVORY, TextXAlignment = R, Parent = root })
	y += 56
	local function line(label: string, value: string, col: Color3)
		txt({ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(120, 26), Text = label, TextSize = 17, TextColor3 = C.DIM, Parent = root })
		txt({ Position = UDim2.fromOffset(x + w - 240, y), Size = UDim2.fromOffset(240, 26), Text = value, TextSize = 17, TextColor3 = col, TextXAlignment = R, Parent = root })
		y += 30
	end
	if chance < 100 then
		line("실패", if row[2] <= 0 or keepDown then "그대로" elseif row[2] == 1 then "한 단계 떨어짐" else row[2] .. "단계 떨어짐", if keepDown then C.GOLD else C.TEXT)
		if row[3] > 0 then
			line("파괴", if keepBreak then "막음" else row[3] .. "%", if keepBreak then C.GOLD else C.TEXT)
		end
	end
	-- 도움 칸·마석·단추는 늘 같은 자리: 능력치가 한 줄이든 두 줄이든, 파괴가 있든 없든 단추가 안 움직여야 연달아 누른다
	y = math.max(y + 14, HELP_Y)

	local rId, gId = rateT or owned("rate")[1], guardT or owned("guard")[1]
	helps(root, x, y, w, {
		{ id = "enhance_up_ticket", n = upN, on = upOn, usable = row[1] < 100, label = "상승권", eff = "+10%", tap = function()
			if upN <= 0 then
				require(script.Parent.SoulShopClient).open("util")
				return
			end
			useUp = not useUp
			draw()
		end },
		{ id = "enhance_guard_ticket", n = guardN, on = guardOn, usable = row[3] > 0, label = "보호권", eff = "파괴 막음", tap = function()
			if guardN <= 0 then
				require(script.Parent.SoulShopClient).open("util")
				return
			end
			useGuard = not useGuard
			draw()
		end },
		{ id = rId or "GobQuartz", n = itemCount(rId), on = rtUse, usable = row[1] < 100, label = "성공 보물", eff = if rt then "+" .. rt.enh.rate .. "%" else "", tap = if rId then function()
			rateT = cycle(rateT, "rate")
			draw()
		end else nil },
		{ id = gId or "Mercurial", n = itemCount(gId), on = gtUse, usable = row[2] > 0 or row[3] > 0, label = "보호 보물", eff = if keepDown then "하락 막음" else "파괴 막음", tap = if gId then function()
			guardT = cycle(guardT, "guard")
			draw()
		end else nil },
	})
	y += 116
	hair(root, x, y, w, 1, C.BRACKET, 0.35, 1)
	y += 14

	local g = Manastones.forEnhance(it.tier, level, it.numbers ~= nil)
	local cost = Equipment.enhanceCost(it.tier or 1, level, it.numbers ~= nil)
	local have = player:GetAttribute(Manastones.attr(g)) or 0
	local ok = have >= cost
	new("ImageLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1, Image = IconAssets.itemOf("stone_" .. g) or "", Parent = root })
	txt({ Position = UDim2.fromOffset(x + 44, y), Size = UDim2.fromOffset(180, 34), Text = Manastones.name(g), TextSize = 17, TextColor3 = C.DIM, Parent = root })
	txt({ Position = UDim2.fromOffset(x + w - 200, y), Size = UDim2.fromOffset(200, 34), Text = string.format('%s <font color="#76726B">/ %s</font>', comma(cost), comma(have)), TextSize = 19, TextColor3 = if ok then IVORY else C.DIM, TextXAlignment = R, Parent = root })
	y += 52
	local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 56), BackgroundColor3 = C.GOLD, BackgroundTransparency = if ok then 0.82 else 0.95, BorderSizePixel = 0, Parent = root })
	new("UIStroke", { Color = if ok then C.GOLD else C.BRACKET, Thickness = 1, Transparency = if ok then 0.25 else 0.6, Parent = f })
	txt({ Size = UDim2.fromScale(1, 1), Text = if ok then "강화하기" else "마석이 모자라다", TextSize = 22, TextColor3 = if ok then C.GOLD else GREY, TextXAlignment = MID, Parent = f })
	if ok then
		UIKit.hover(f, click(f, function()
			press(it, { up = upOn, guard = guardOn, rateT = if rtUse then rateT else nil, guardT = if gtUse then guardT else nil })
		end))
		TutorTag.set(f, "smith_enhance")
	end
end

---------------------------------------------------------------- 그리기
draw = function(pop: boolean?)
	if not win or busy then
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
		stage.setItem(it)
	end
	local vs = workspace.CurrentCamera.ViewportSize
	local k = math.min(vs.Y / BASE_H, vs.X / MIN_W)
	local W, H = vs.X / k, vs.Y / k
	for _, h in { holdL, holdR } do
		h:ClearAllChildren()
	end
	local function canvas(hold, left: boolean)
		shade(hold, left, (if left then 620 else 680) * k)
		local root = new("Frame", { Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Parent = hold })
		new("UIScale", { Scale = k, Parent = root })
		return root
	end
	drawList(canvas(holdL, true), H)
	local right = canvas(holdR, false)
	if it then
		drawDetail(right, W, it, pop)
	end
	-- 닫기(다른 창과 같은 모양)
	local b = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(W - 28, 34), Size = UDim2.fromOffset(96, 32), BackgroundColor3 = rgb(150, 26, 30), BorderSizePixel = 0, Parent = right })
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 0.3), NumberSequenceKeypoint.new(1, 0) }), Parent = b })
	txt({ Size = UDim2.new(1, -12, 1, 0), Text = "닫기", TextSize = 19, TextXAlignment = R, Parent = b })
	click(b, function()
		if win and not busy then
			win.close()
		end
	end)
	-- 들어오기
	local inn = TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	for _, h in { holdL, holdR } do
		if h.Position ~= UDim2.new() then
			TweenService:Create(h, inn, { Position = UDim2.new() }):Play()
		end
	end
end

local KIND = { success = "success", fail = "fail", down = "down", destroyed = "destroyed" }
local function onResult(e)
	local w = wait
	if not w or not win or e.uid ~= w.uid then
		return
	end
	wait = nil
	local kind = KIND[e.enhanceResult] or "fail"
	if e.guarded then
		kind = if kind == "down" then "guarded" else "held" -- 부서질 것을 막음 · 떨어질 것을 막음
	end
	local mine = win
	stage.play(kind, { to = (w.it.level or 0) + 1, numbers = w.it.numbers }, function()
		busy = false
		if win ~= mine then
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
	if win or opening then
		return
	end
	opening = true
	local pg = player.PlayerGui
	local curtainGui = new("ScreenGui", { Name = "ForgeCurtain", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 45, Parent = pg })
	local curtain = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = curtainGui })
	local function cover(on: boolean, t: number)
		TweenService:Create(curtain, TweenInfo.new(t, Enum.EasingStyle.Quad), { BackgroundTransparency = if on then 0 else 1 }):Play()
	end
	Window.closeCurrent()
	cover(true, 0.16)
	Remotes.EquipAction:FireServer("sync")
	task.wait(0.34) -- 앞 창의 화각 트윈(UIZoom)이 끝난 뒤에 카메라를 넘겨받는다

	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		opening = false
		curtainGui:Destroy()
		return
	end
	local wasAnchored = root.Anchored
	root.Anchored = true -- 방에 있는 동안 몸은 제자리(걸어가 버리면 대장장이와 멀어짐)
	local chat = false
	pcall(function()
		chat = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Chat)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
	end)
	stage = ForgeStage.open({})
	onStage, listY, busy, wait = nil, 0, false, nil
	local me
	me = Window.open({
		name = "EnhanceRoom", room = true, camera = ShoulderCamera,
		onClose = function(instant: boolean?)
			busy, wait = false, nil
			win = nil
			if not curtainGui.Parent then
				curtainGui.Parent = pg
			end
			curtain.BackgroundTransparency = 0 -- 카메라가 돌아가는 순간을 가림
			stage.close()
			stage = nil
			if root.Parent then
				root.Anchored = wasAnchored
			end
			if chat then
				pcall(function()
					StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true)
				end)
			end
			if opts.back and not instant then
				require(script.Parent.SmithClient).open(nil)
			end
			cover(false, 0.26)
			task.delay(0.3, function()
				curtainGui:Destroy()
			end)
		end,
	})
	win = me
	opening = false
	holdL = new("Frame", { Name = "Left", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = me.body })
	holdR = new("Frame", { Name = "Right", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = me.body })
	table.insert(me.conns, Remotes.EquipSync.OnClientEvent:Connect(function(e)
		if type(e) == "table" and e.enhanceResult then
			onResult(e)
		end
	end))
	local function redraw()
		draw()
	end
	table.insert(me.conns, require(script.Parent.SmithClient).changed:Connect(redraw))
	table.insert(me.conns, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw))
	for _, a in { "EnhanceUpTickets", "EnhanceGuardTickets" } do
		table.insert(me.conns, player:GetAttributeChangedSignal(a):Connect(redraw))
	end
	table.insert(me.conns, player.CharacterRemoving:Connect(function()
		me.close(true)
	end))
	draw()
	me.show()
	task.wait(0.3)
	cover(false, 0.3)
end

return EnhanceRoom
