-- 퀘스트 창 고정 핀 · 오늘의 목표 데이터(12-19, 사용자 「퀘스트 창에서 받은 의뢰·일일 퀘스트를 골라 왼쪽 안내 칸에 고정」)
--   서버 속성: "QuestPins" = JSON 목록("daily_1" · "req_r12" …) — "" 면 아직 손댄 적 없음 → 기본값 = 받은 의뢰 전부(최대 3)
--              "Daily" = JSON { day, goals, bonus, resetAt, now }
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RequestClient = require(script.Parent.RequestClient)
local MainQuestClient = require(script.Parent.MainQuestClient)

local player = Players.LocalPlayer
local QuestPins = {}
QuestPins.MAX = 3
QuestPins.changed = Instance.new("BindableEvent")

local daily = { goals = {} }
local dailyAt = os.time()

local function decode(attr: string)
	local js = player:GetAttribute(attr)
	if type(js) ~= "string" or js == "" then
		return nil
	end
	local ok, t = pcall(HttpService.JSONDecode, HttpService, js)
	return if ok and type(t) == "table" then t else nil
end

function QuestPins.daily()
	return daily
end

-- 오늘의 목표가 바뀌기까지 남은 시간 글
function QuestPins.resetText(): string
	local now = (daily.now or dailyAt) + (os.time() - dailyAt)
	local s = math.max(0, (daily.resetAt or now) - now)
	local h, m = math.floor(s / 3600), math.floor(s % 3600 / 60)
	return if h > 0 then string.format("%d시간 %d분 남음", h, m) else string.format("%d분 남음", math.max(1, m))
end

-- 지금 고정된 키 목록(기본값 포함)
function QuestPins.list(): { string }
	local t = decode("QuestPins")
	if t then
		return t
	end
	local out = {}
	for _, q in RequestClient.list() do
		if q.state == "active" and #out < QuestPins.MAX then
			table.insert(out, "req_" .. q.id)
		end
	end
	return out
end

function QuestPins.has(key: string): boolean
	return table.find(QuestPins.list(), key) ~= nil
end

function QuestPins.toggle(key: string)
	local on = not QuestPins.has(key)
	local list = QuestPins.list()
	if on and #list >= QuestPins.MAX then
		require(script.Parent.Toast).show("안내 칸에는 3개까지 고정할 수 있다 · 다른 핀을 먼저 빼세요", "warn")
		return
	end
	Remotes.DailyAction:FireServer("pin", key, on, list)
end

function QuestPins.start()
	local function readDaily()
		daily = decode("Daily") or { goals = {} }
		daily.goals = daily.goals or {}
		dailyAt = os.time()
		QuestPins.changed:Fire()
	end
	player:GetAttributeChangedSignal("Daily"):Connect(readDaily)
	player:GetAttributeChangedSignal("QuestPins"):Connect(function()
		QuestPins.changed:Fire()
	end)
	RequestClient.changed.Event:Connect(function()
		QuestPins.changed:Fire()
	end)
	MainQuestClient.changed.Event:Connect(function()
		QuestPins.changed:Fire()
	end)
	readDaily()
end

return QuestPins
