-- 설정 적용(12-10 설정 창): 저장된 설정(속성 "Settings" JSON)을 읽어 이 화면에 적용하고, 바꾸면 조금 뒤 서버에 저장한다.
--   소리: SoundService 의 BGM(배경 음악) · SFX(효과음) · Town(주변 소리) 묶음 크기
--   감도: UserInputService.MouseDeltaSensitivity(마우스로 카메라 돌리기)
--   흔들림·피해 숫자: ScreenFx·CombatClient 가 Settings.get 으로 확인
--   그림자: Lighting.GlobalShadows(던전 조명이 바꿔도 다시 맞춤)
--   효과 줄이기: 빛 번짐·햇살·흐림 끄고, 마을 불티·먼지 같은 입자를 줄이고, Vfx 의 먼지·부스러기를 뺀다
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local GameSettings = require(ReplicatedStorage.Shared.Config.GameSettings)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local player = Players.LocalPlayer

local Settings = {}
local state = GameSettings.defaults()
local changedEvent = Instance.new("BindableEvent")
Settings.changed = changedEvent.Event -- (key, value)

function Settings.get(key: string): any
	return state[key]
end

local function group(name: string): SoundGroup
	local g = SoundService:FindFirstChild(name)
	if not g then
		g = Instance.new("SoundGroup")
		g.Name = name
		g.Volume = 1
		g.Parent = SoundService
	end
	return g :: SoundGroup
end

-- 효과 줄이기: 원래 값을 기억해 두었다가 끄면 되돌린다
local savedRate: { [ParticleEmitter]: number } = setmetatable({}, { __mode = "k" }) :: any
local savedEnabled: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local LOW_RATE = 0.3

local function applyEmitter(pe: ParticleEmitter, low: boolean)
	if low then
		if savedRate[pe] == nil then
			savedRate[pe] = pe.Rate
		end
		pe.Rate = savedRate[pe] * LOW_RATE
	elseif savedRate[pe] ~= nil then
		pe.Rate = savedRate[pe]
		savedRate[pe] = nil
	end
end

local function applyPost(c: Instance, low: boolean)
	if c:IsA("BloomEffect") or c:IsA("SunRaysEffect") or c:IsA("DepthOfFieldEffect") then
		if low then
			if savedEnabled[c] == nil then
				savedEnabled[c] = (c :: any).Enabled
			end
			(c :: any).Enabled = false
		elseif savedEnabled[c] ~= nil then
			(c :: any).Enabled = savedEnabled[c]
			savedEnabled[c] = nil
		end
	end
end

local function applyLowFx(low: boolean)
	for _, c in Lighting:GetChildren() do
		applyPost(c, low)
	end
	local plaza = workspace:FindFirstChild("Plaza")
	if plaza then
		for _, d in plaza:GetDescendants() do
			if d:IsA("ParticleEmitter") then
				applyEmitter(d, low)
			end
		end
	end
end

local function apply()
	group("BGM").Volume = state.bgm
	group("SFX").Volume = state.sfx
	group("Town").Volume = state.amb
	UserInputService.MouseDeltaSensitivity = GameSettings.sensMult(state.sens)
	Lighting.GlobalShadows = state.shadows
	applyLowFx(state.lowFx)
end

local saveToken = 0
local function scheduleSave()
	saveToken += 1
	local my = saveToken
	task.delay(0.8, function()
		if my == saveToken then
			Remotes.SettingsSave:FireServer(state)
		end
	end)
end

-- 바꾸기(창에서): 바로 적용하고 0.8초 뒤 저장
function Settings.set(key: string, value: any)
	local clean = GameSettings.sanitize({ [key] = value })
	if clean[key] == nil or clean[key] == state[key] then
		return
	end
	state[key] = clean[key]
	apply()
	changedEvent:Fire(key, state[key])
	scheduleSave()
end

function Settings.reset()
	state = GameSettings.defaults()
	apply()
	changedEvent:Fire(nil, nil)
	scheduleSave()
end

local function load()
	local json = player:GetAttribute("Settings")
	if type(json) ~= "string" then
		return
	end
	local ok, t = pcall(HttpService.JSONDecode, HttpService, json)
	if not ok then
		return
	end
	local merged = GameSettings.defaults()
	for k, v in GameSettings.sanitize(t) do
		merged[k] = v
	end
	state = merged
	apply()
	changedEvent:Fire(nil, nil)
end

function Settings.start()
	apply()
	load()
	-- 서버가 처음 알려 줄 때(들어온 직후) 한 번 읽는다. 그 뒤로는 내가 바꾼 값이 기준
	local first = true
	player:GetAttributeChangedSignal("Settings"):Connect(function()
		if first then
			first = false
			load()
		end
	end)
	if player:GetAttribute("Settings") ~= nil then
		first = false
	end
	-- 던전 조명이 그림자를 다시 켜도 설정을 따른다
	Lighting:GetPropertyChangedSignal("GlobalShadows"):Connect(function()
		if Lighting.GlobalShadows ~= state.shadows then
			Lighting.GlobalShadows = state.shadows
		end
	end)
	-- 효과 줄이기: 새로 생기는 후보정·마을 입자에도
	Lighting.ChildAdded:Connect(function(c)
		if state.lowFx then
			applyPost(c, true)
		end
	end)
	task.defer(function()
		local plaza = workspace:WaitForChild("Plaza", 30)
		if plaza then
			plaza.DescendantAdded:Connect(function(d)
				if state.lowFx and d:IsA("ParticleEmitter") then
					task.defer(applyEmitter, d, true)
				end
			end)
			if state.lowFx then
				applyLowFx(true)
			end
		end
	end)
end

return Settings
