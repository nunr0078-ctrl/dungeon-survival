-- 주기 의뢰 화면(12-18 저녁) — 서버 RequestService 가 플레이어 속성 "Requests"(JSON)로 알려 준다
--   · 왼쪽 위 퀘스트 줄 아래(의뢰 시안 A): 받은 의뢰마다 한 줄(진행 막대) + NPC 가 들고 있는 새 의뢰는 NPC 마다 한 줄
--   · NPC 머리 위 말풍선 + 깃펜(머리 표시 시안 2, 작게): 새 의뢰가 있으면 양피지 색, 보고할 게 있으면 금빛
--   · 말 걸면 「의뢰받기」 → 의뢰 내용 대화 → 받는다(의뢰 시안 C) / 「의뢰 보고」
--   · 새 의뢰 「또롱」 + 알림은 서버 Notify(kind "request") → Toast
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Requests = require(ReplicatedStorage.Shared.Config.Requests)
local Instructors = require(ReplicatedStorage.Shared.Config.Instructors)
local TownNpcs = require(ReplicatedStorage.Shared.Config.TownNpcs)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Manastones = require(ReplicatedStorage.Shared.Config.Manastones)

local player = Players.LocalPlayer

local RequestClient = {}
RequestClient.changed = Instance.new("BindableEvent")

-- 12-18 저녁 사용자 「촌스럽다 → 검정 반투명 + 금테, 시안 여러 개」 → B(마름모 — 왼쪽 위 퀘스트 표식과 같은 결) + 「아래에 살짝 뾰족 말풍선처럼」 (tools/ui/request_icon_b2.py)
--   예전 양피지 말풍선: 114726629565438 · 135901662501124
local ICON_OFFER = "rbxassetid://78297347779880" -- 검정 반투명 마름모 + 금테 + 금 깃펜
local ICON_READY = "rbxassetid://72385639735752" -- 금빛이 번지는 판(보고할 게 있음)

local data = { list = {}, nextAt = 0, now = 0 }
local recvAt = os.time()

local function parse()
	local js = player:GetAttribute("Requests")
	if type(js) ~= "string" or js == "" then
		data = { list = {}, nextAt = 0, now = 0 }
		return
	end
	local ok, t = pcall(HttpService.JSONDecode, HttpService, js)
	if ok and type(t) == "table" then
		data = t
		data.list = data.list or {}
		recvAt = os.time()
	end
end

function RequestClient.list()
	return data.list
end

-- 지금 가진 양(마석은 속성으로 바로, 나머지는 서버가 보낸 값)
function RequestClient.have(q): number
	if q.kind == "stone" then
		return player:GetAttribute(Manastones.attr(q.target or 9)) or (q.have or 0)
	elseif q.kind == "hunt" then
		return q.prog or 0
	end
	return q.have or 0
end

function RequestClient.ready(q): boolean
	return q.state == "active" and RequestClient.have(q) >= (q.need or 1)
end

-- 이 NPC 의 의뢰(giver = "job" | "race")
function RequestClient.forGiver(giver: string)
	local offers, ready, active = {}, {}, {}
	for _, q in data.list do
		if q.giver == giver then
			if q.state == "offer" then
				table.insert(offers, q)
			elseif RequestClient.ready(q) then
				table.insert(ready, q)
			else
				table.insert(active, q)
			end
		end
	end
	return offers, ready, active
end

local function giverPos(giver: string): Vector3?
	if giver == "job" then
		return workspace:GetAttribute("Instructor_" .. (player:GetAttribute("Job") or ""))
	end
	return workspace:GetAttribute("TownNpc_Race" .. (player:GetAttribute("Race") or ""))
end

function RequestClient.giverName(giver: string): string
	if giver == "job" then
		local info = Instructors.list[player:GetAttribute("Job") or ""]
		return info and info.name or "교관"
	end
	local info = TownNpcs.byId["Race" .. (player:GetAttribute("Race") or "")]
	return info and info.name or "종족 강화 NPC"
end

local function inTown(): boolean
	return (player:GetAttribute("RunEndsAt") or 0) <= 0
end

local function leftText(q): string?
	local u = q["until"]
	if not u or u <= 0 then
		return nil
	end
	local now = (data.now or recvAt) + (os.time() - recvAt)
	local s = math.max(0, u - now)
	local h = math.floor(s / 3600)
	if h >= 1 then
		return h .. "시간 남음"
	end
	return math.max(1, math.floor(s / 60)) .. "분 남음"
end

RequestClient.leftText = leftText -- 퀘스트 창(12-19)이 남은 시간을 씀
-- 왼쪽 위 목록에 넣을 줄들(Guide 가 초보자 퀘스트 줄 아래에 붙임)
function RequestClient.entries()
	local out = {}
	local offerBy = {}
	for _, q in data.list do
		if q.state == "offer" then
			offerBy[q.giver] = (offerBy[q.giver] or 0) + 1
		end
	end
	for _, q in data.list do
		if q.state == "active" then
			local ready = RequestClient.ready(q)
			local giver = q.giver
			table.insert(out, {
				id = "req_" .. q.id,
				group = "의뢰",
				step = if ready then "완료 · 보고하자" else leftText(q),
				title = if ready then RequestClient.giverName(giver) .. "에게 보고하기" else Requests.title(q),
				progress = if ready then nil else { math.min(RequestClient.have(q), q.need), q.need },
				target = function()
					if ready or q.kind ~= "hunt" then
						return if inTown() then giverPos(giver) else nil
					end
					return nil
				end,
				place = RequestClient.giverName(giver),
			})
		end
	end
	-- 12-19 사용자 「왼쪽 위 『클라크에게 의뢰 3개』는 안 띄우고, 받은 의뢰만 무슨 의뢰인지」 → NPC 가 들고 있는 의뢰 줄은 뺌
	--   (새 의뢰는 NPC 머리 위 표시 · 「또롱」 알림으로 안다)
	local _ = offerBy
	return out
end

---------------------------------------------------------------- 대화(의뢰 시안 C)
-- 교관·종족 강화 NPC 대화 맨 앞에 붙일 선택지들: { text, primary, run = function(line) } — line(text, choices) = Dialogue.ask
function RequestClient.choices(giver: string)
	local offers, ready, active = RequestClient.forGiver(giver)
	local out = {}
	for _, q in ready do
		table.insert(out, {
			text = "의뢰 보고", primary = true,
			run = function(line)
				Remotes.RequestAction:FireServer("turnin", q.id)
				local t0 = os.clock()
				local gone = false
				while os.clock() - t0 < 2.5 and not gone do
					task.wait(0.15)
					gone = true
					for _, x in data.list do
						if x.id == q.id then
							gone = false
						end
					end
				end
				if gone then
					line(string.format("수고했다. 「%s」 — 약속한 보수다. %s", Requests.title(q), Requests.rewardText(q)), { { text = "고맙다", primary = true } })
				end
			end,
		})
	end
	if #offers > 0 then
		table.insert(out, {
			text = if #offers > 1 then string.format("의뢰받기 (%d)", #offers) else "의뢰받기", primary = true,
			run = function(line)
				for i, q in offers do
					local pick = line(Requests.pitch(q) .. "\n보수: " .. Requests.rewardText(q), {
						{ text = "받는다", primary = true },
						{ text = if i < #offers then "다른 의뢰를 본다" else "다음에" },
					})
					if pick == 1 then
						Remotes.RequestAction:FireServer("accept", q.id)
						return
					elseif pick == nil then
						return
					end
				end
			end,
		})
	end
	if #active > 0 then -- 12-18 밤: 받은 의뢰 포기(서버엔 있었고 화면 길이 없었음) — 고른 뒤 한 번 더 묻고
		table.insert(out, {
			text = "의뢰 포기",
			run = function(line)
				for i, q in active do
					local pick = line(string.format("「%s」(%d/%d) — 포기할 건가? 지금까지 한 것은 사라진다.", Requests.title(q), math.min(q.have or q.prog or 0, q.need), q.need), {
						{ text = "포기한다" },
						{ text = if i < #active then "다른 의뢰" else "그만둔다", primary = true },
					})
					if pick == 1 then
						Remotes.RequestAction:FireServer("drop", q.id)
						line("알겠다. 다른 일을 찾아보지.", { { text = "그래", primary = true } })
						return
					elseif pick == nil then
						return
					end
				end
			end,
		})
	end
	return out
end

---------------------------------------------------------------- NPC 머리 위 표시(머리 표시 시안 2, 작게)
local marks = {} -- giver → BillboardGui

local function npcModel(giver: string): Model?
	if giver == "job" then
		local plaza = workspace:FindFirstChild("Plaza")
		local f = plaza and plaza:FindFirstChild("길드")
		f = f and f:FindFirstChild("Instructors")
		return f and f:FindFirstChild("Instructor_" .. (player:GetAttribute("Job") or "")) :: Model?
	end
	local id = "Race" .. (player:GetAttribute("Race") or "")
	for _, p in workspace:GetDescendants() do
		if p:IsA("ProximityPrompt") and p:GetAttribute("TownNpc") == id then
			return p:FindFirstAncestorWhichIsA("Model")
		end
	end
	return nil
end

local function head(m: Model): BasePart?
	local h = m:FindFirstChild("Head")
	if h and h:IsA("BasePart") then
		return h
	end
	return m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
end

-- 표시가 머리 바로 위를 차지하니 NPC 이름표(서버가 만든 Nameplate, 오프셋 1.7)를 표시 위로 올림 — 내 화면에서만
local NAME_UP = 1.5
-- 12-19 표시 크기(화면 픽셀): 가까이(NEAR_D 안) NEAR_PX → 멀리(FAR_D 밖) FAR_PX
local NEAR_PX, FAR_PX, NEAR_D, FAR_D = 46, 92, 14, 90
-- top: 이름표 아래끝을 둘 높이(머리 가운데 기준 스터드) — 주면 표시 바로 위로, 안 주면 NAME_UP 만큼
local function liftName(h: Instance?, on: boolean, top: number?)
	local m = h and h:FindFirstAncestorOfClass("Model")
	if not m then
		return
	end
	for _, g in m:GetDescendants() do
		if g:IsA("BillboardGui") and g.Name == "Nameplate" then
			local orig = g:GetAttribute("BaseOffsetY")
			if orig == nil then
				orig = g.StudsOffset.Y
				g:SetAttribute("BaseOffsetY", orig)
			end
			local up = if not on then 0 elseif top then math.max(0, top - orig + 0.3) else NAME_UP
			g.StudsOffset = Vector3.new(g.StudsOffset.X, orig + up, g.StudsOffset.Z)
		end
	end
end

-- 머리 위 표시 하나 만들기(의뢰 NPC · 사서가 같이 씀): 마름모 그림, 가까우면 작게 멀면 크게, 살짝 떠 있음
local function makeMark(h: BasePart): BillboardGui
	local bb = Instance.new("BillboardGui")
	bb.Name = "RequestMark"
	-- 12-19 사용자 「멀리서는 대빵 크게 보이다가 가까이 가면 작아지게 — 지금은 너무 작다」:
	--   화면 픽셀 크기로 두고 거리에 따라 NEAR_PX(가까이) → FAR_PX(멀리)로 키움(아래 떠 있는 루프에서) · 멀리서도 보이게 MaxDistance 늘림
	bb.Size = UDim2.fromOffset(NEAR_PX, NEAR_PX)
	bb.SizeOffset = Vector2.new(0, 0.5) -- 그림 아래끝(꼬리)이 기준점에 오게 — 커져도 머리를 안 덮음
	-- 12-18 밤: 사용자 「딱 캐릭터 머리 위에, 애매하게 이상한 곳에 뜨지 말고」 → 머리 꼭대기 바로 위(꼬리가 머리를 가리킴), 이름표는 그 위로 올림
	-- 12-19: 모자(마법사 교관 고깔모자 등)가 있으면 모자 꼭대기 위 — 머리 위에 두면 가까이서 모자 속에 묻혀 안 보였음
	local topY = h.Position.Y + h.Size.Y * 0.5
	local mdl = h:FindFirstAncestorOfClass("Model")
	for _, a in (mdl and mdl:GetChildren()) or {} do
		local hd = a:IsA("Accessory") and a:FindFirstChild("Handle")
		if hd and hd:IsA("BasePart") and (hd.Position - h.Position).Magnitude < 4 then
			topY = math.max(topY, hd.Position.Y + hd.Size.Y * 0.5)
		end
	end
	local base = topY - h.Position.Y + 0.15
	bb.StudsOffsetWorldSpace = Vector3.new(0, base, 0)
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.MaxDistance = 400
	bb.Adornee = h
	local img = Instance.new("ImageLabel")
	img.Name = "Icon"
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Parent = bb
	bb.Parent = player:WaitForChild("PlayerGui")
	-- 살짝 위아래로 떠 있음
	task.spawn(function()
		local t0 = os.clock()
		local hh = h
		while bb.Parent do
			bb.StudsOffsetWorldSpace = Vector3.new(0, base + math.sin((os.clock() - t0) * 2.2) * 0.08, 0)
			local cam = workspace.CurrentCamera
			if cam and hh.Parent and bb.Enabled then
				local dist = (cam.CFrame.Position - hh.Position).Magnitude
				local a = math.clamp((dist - NEAR_D) / (FAR_D - NEAR_D), 0, 1)
				local px = math.floor(NEAR_PX + (FAR_PX - NEAR_PX) * a + 0.5)
				bb.Size = UDim2.fromOffset(px, px)
				-- 이 크기가 세상에선 몇 스터드인지 → 이름표를 그만큼 위로(표시와 안 겹치게)
				local vh = math.max(cam.ViewportSize.Y, 1)
				local studs = px * 2 * dist * math.tan(math.rad(cam.FieldOfView) / 2) / vh
				liftName(hh, true, base + studs + 0.35)
			end
			task.wait(1 / 30)
		end
	end)
	return bb
end

-- 다른 NPC 도 같은 표시를 쓴다(12-23 사서: 받을 도감 보상). want: "offer" | "ready"
function RequestClient.mark(h: BasePart, want: string): BillboardGui
	local bb = makeMark(h)
	;(bb:FindFirstChild("Icon") :: ImageLabel).Image = if want == "ready" then ICON_READY else ICON_OFFER
	liftName(h, true)
	return bb
end
function RequestClient.unmark(bb: BillboardGui)
	liftName(bb.Adornee, false)
	bb:Destroy()
end

local function refreshMarks()
	for _, giver in { "job", "race" } do
		local offers, ready = RequestClient.forGiver(giver)
		local want = if #ready > 0 then ICON_READY elseif #offers > 0 then ICON_OFFER else nil
		if giver == "job" and RequestClient.mainState then -- 12-23 메인 퀘스트: 보고할 게 있으면 금빛, 줄 일이 있으면 깃펜
			local st = RequestClient.mainState()
			want = if st == "ready" then ICON_READY elseif st == "offer" then want or ICON_OFFER else want
		end
		local bb = marks[giver]
		if not want then
			if bb then
				bb.Enabled = false
				liftName(bb.Adornee, false)
			end
			continue
		end
		if not (bb and bb.Parent and bb.Adornee and bb.Adornee.Parent) then
			local m = npcModel(giver)
			local h = m and head(m)
			if not h then
				continue
			end
			if bb then
				bb:Destroy()
			end
			bb = makeMark(h)
			marks[giver] = bb
		end
		bb.Enabled = true
		liftName(bb.Adornee, true)
		;(bb:FindFirstChild("Icon") :: ImageLabel).Image = want
	end
end

RequestClient.mainState = nil :: (() -> string)? -- MainQuestClient 가 넣음
RequestClient.refreshMarks = refreshMarks

function RequestClient.start()
	parse()
	player:GetAttributeChangedSignal("Requests"):Connect(function()
		parse()
		refreshMarks()
		RequestClient.changed:Fire()
	end)
	for _, g in Manastones.GRADES do
		player:GetAttributeChangedSignal(Manastones.attr(g)):Connect(function()
			RequestClient.changed:Fire()
			refreshMarks()
		end)
	end
	for _, a in { "Job", "Race" } do
		player:GetAttributeChangedSignal(a):Connect(function()
			for _, bb in marks do
				bb:Destroy()
			end
			marks = {}
			refreshMarks()
		end)
	end
	task.spawn(function() -- NPC 가 늦게 받아지거나(스트리밍) 던전에서 돌아왔을 때 다시 붙임 · 남은 시간 갱신
		while true do
			task.wait(5)
			refreshMarks()
			RequestClient.changed:Fire()
		end
	end)
	refreshMarks()
end

return RequestClient
