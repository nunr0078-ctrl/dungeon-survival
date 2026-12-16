-- 은신 모습 (12-16 사용자 「은신할 때 반투명처럼 옷까지 투명해져야지 — 지금은 몸만 쏙 사라지고 옷만 둥둥」)
--   예전엔 서버가 부품 Transparency 를 0.8 로 바꿨다 → 맨살·얼굴은 거의 사라지는데 셔츠·바지 무늬·장신구·손에 든 무기는 따로 놀아 「옷만 떠다님」
--   지금: 서버는 캐릭터 속성 Stealthed 만 켠다. 각 클라이언트가 그 캐릭터 전체(몸·옷 무늬·장신구·무기·방패 — 나중에 붙는 것까지)를
--   같은 반투명으로 만들고(LocalTransparencyModifier), 진보라 그림자 막(Highlight)을 씌워 한 덩어리 그림자처럼 보이게 한다
--   내 캐릭터는 내가 어디 있는지 보이게 덜 투명(0.55), 남의 캐릭터는 더 투명(0.8)
local Players = game:GetService("Players")

local StealthLook = {}

local SELF_T, OTHER_T = 0.55, 0.8
local FILL = Color3.fromRGB(46, 16, 74)
local EDGE = Color3.fromRGB(150, 90, 220)

local active: { [Model]: { conn: RBXScriptConnection?, hl: Highlight?, decals: { [Instance]: number } } } = {}

local function fadeOne(d: Instance, t: number, rec)
	if d:IsA("BasePart") then
		if d.Name ~= "HumanoidRootPart" then
			d.LocalTransparencyModifier = t
		end
	elseif d:IsA("Decal") then -- 얼굴 등(LocalTransparencyModifier 가 없음)
		if rec.decals[d] == nil then
			rec.decals[d] = d.Transparency
		end
		d.Transparency = math.max(d.Transparency, t)
	end
end

local function apply(ch: Model, on: boolean)
	local rec = active[ch]
	if on then
		if rec then
			return
		end
		rec = { decals = {} }
		active[ch] = rec
		local t = if Players:GetPlayerFromCharacter(ch) == Players.LocalPlayer then SELF_T else OTHER_T
		for _, d in ch:GetDescendants() do
			fadeOne(d, t, rec)
		end
		rec.conn = ch.DescendantAdded:Connect(function(d) -- 은신 중 새로 붙는 무기·장신구도
			fadeOne(d, t, rec)
		end)
		local hl = Instance.new("Highlight")
		hl.Name = "StealthLook"
		hl.FillColor = FILL
		hl.FillTransparency = if t == SELF_T then 0.55 else 0.72
		hl.OutlineColor = EDGE
		hl.OutlineTransparency = if t == SELF_T then 0.35 else 0.75
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Adornee = ch
		hl.Parent = ch
		rec.hl = hl
	else
		if not rec then
			return
		end
		active[ch] = nil
		if rec.conn then
			rec.conn:Disconnect()
		end
		if rec.hl then
			rec.hl:Destroy()
		end
		for _, d in ch:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 0
			end
		end
		for d, v in rec.decals do
			if d.Parent then
				d.Transparency = v
			end
		end
	end
end

local function watch(ch: Model)
	apply(ch, ch:GetAttribute("Stealthed") == true)
	ch:GetAttributeChangedSignal("Stealthed"):Connect(function()
		apply(ch, ch:GetAttribute("Stealthed") == true)
	end)
	ch.AncestryChanged:Connect(function()
		if not ch.Parent then
			active[ch] = nil
		end
	end)
end

function StealthLook.start()
	local function onPlayer(pl: Player)
		if pl.Character then
			watch(pl.Character)
		end
		pl.CharacterAdded:Connect(watch)
	end
	for _, pl in Players:GetPlayers() do
		onPlayer(pl)
	end
	Players.PlayerAdded:Connect(onPlayer)
end

return StealthLook
