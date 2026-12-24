-- 2층처럼 소품이 수천 개인 곳에서 이 화면이 그릴 필요 없는 것 빼기(12-25, 폰에서도 돌아가게)
--   안개에 완전히 묻힌 것 · 멀리 있는 자잘한 것(풀 · 낙엽 · 자갈)은 서서히 숨기고, 큰 나무는 멀면 가벼운 모형으로 바꿔 끼운다
--   (요정의 숲 도착 자리에서 그리는 삼각형 144만 → 30만쯤. 로블록스의 자동 단계 줄이기는 300칸 안에서는 안 먹는다)
--   서버 부품은 그대로 두고 내 화면에서만 LocalTransparencyModifier 로 숨기고, 먼 나무 자리에는 가벼운 모형(ReplicatedStorage.DungeonLod ← tools/floor2_lod.py, 이름 「모형.부품」)을 세운다
--   (MeshPart:ApplyMesh 로 바꿔 끼우면 처음 쓰는 모형마다 화면이 0.4초씩 멎어서 안 씀 12-25)
--   떠난 구역 · 광장 · 1층도 통째로 숨긴다(parkFar)
--   높이 솟은 것(아치 · 기둥 · 바위탑)은 안개 끝을 넘어서도 하늘에 검은 그림자로 비치므로 더 멀리까지 남긴다(TALL)
local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Floor1 = require(ReplicatedStorage.Shared.Config.Floor1)
local Floor2 = require(ReplicatedStorage.Shared.Config.Floor2)

local FarCull = {}
local PHONE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local K = if PHONE then 0.7 else 1
local TALL = { N = 1, E = 1.35, S = 1.8, W = 1.8 }
local SWAP = 95 * K -- 이보다 멀면 가벼운 나무
local FADE = TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local GAP = 9 -- 경계에서 깜빡이지 않게

type Rec = { p: MeshPart, at: Vector3, r: number, lim: number, tall: boolean, off: boolean?, low: boolean, lod: MeshPart?, ghost: MeshPart? }
local list: { Rec } = {}
local index: { [Instance]: number } = {}
local cursor = 0
local zone: Instance? = nil
local dir: string? = nil
local conns: { RBXScriptConnection } = {}
local low: { [string]: MeshPart } = {}
local ghosts = Instance.new("Folder") -- 먼 자리에 대신 서 있는 가벼운 모형들
ghosts.Name = "FarTrees"

local function reach(r: Rec): number
	local fog = Lighting.FogEnd * (if r.tall then TALL[dir :: string] or 1 else 1) + 6
	return math.min(r.lim, fog)
end

local function lookTree(r: Rec, d: number, off: boolean) -- 큰 나무: 원래 모형 / 가벼운 모형 / 없음
	local want = not off and (if r.low then d > SWAP else d > SWAP + GAP)
	local hide = if off or want then 1 else 0
	if off == r.off and want == r.low then
		if r.p.LocalTransparencyModifier ~= hide then -- 다른 데(StreamFade)서 건드린 것
			r.p.LocalTransparencyModifier = hide
		end
		return
	end
	r.off, r.low = off, want
	r.p.LocalTransparencyModifier = hide
	local g = r.ghost
	if want and not g then
		local n = (r.lod :: MeshPart):Clone()
		n.Size, n.CFrame, n.Material, n.Color = r.p.Size, r.p.CFrame, r.p.Material, r.p.Color
		n.Parent = ghosts
		r.ghost, g = n, n
	end
	if g then
		g.Transparency = if want then 0 else 1
	end
end

local function look(r: Rec, cam: Vector3)
	local p = r.p
	local d = (r.at - cam).Magnitude - r.r
	local far = reach(r)
	local was = r.off
	local off = if was == false then d > far + GAP else d > far
	if r.lod then
		lookTree(r, d, off)
	elseif off ~= was then
		r.off = off
		if was == nil then
			p.LocalTransparencyModifier = if off then 1 else 0
		else
			TweenService:Create(p, FADE, { LocalTransparencyModifier = if off then 1 else 0 }):Play()
		end
	elseif off and p.LocalTransparencyModifier == 0 then -- 다른 데(StreamFade)서 다시 보이게 해 둔 것
		p.LocalTransparencyModifier = 1
	end
end

local function add(d: Instance)
	if not d:IsA("MeshPart") or index[d] then
		return
	end
	local p = d :: MeshPart
	local s = p.Size
	local m = math.max(s.X, s.Y, s.Z)
	local r: Rec = {
		p = p,
		at = p.Position,
		r = m * 0.5,
		lim = if m < 3.4 or s.Y < 0.6 then 100 * K elseif m < 6.5 then 145 * K elseif m < 11 then 200 * K else math.huge,
		tall = p.Position.Y + s.Y * 0.5 > 16,
		low = false,
		lod = low[p.Name],
	}
	table.insert(list, r)
	index[p] = #list
	local cam = Workspace.CurrentCamera
	look(r, cam.CFrame.Position)
	if not r.lod and not r.off and (r.at - cam.CFrame.Position).Magnitude > 110 then -- 새로 들어온 것은 서서히(StreamFade 와 같게)
		p.LocalTransparencyModifier = 1
		TweenService:Create(p, FADE, { LocalTransparencyModifier = 0 }):Play()
	end
end

local function drop(d: Instance)
	local i = index[d]
	if i then
		index[d] = nil
		local g = list[i].ghost
		if g then
			g:Destroy()
		end
		local last = table.remove(list) :: Rec
		if last.p ~= d then
			list[i] = last
			index[last.p] = i
		end
	end
end

local function leave()
	for _, c in conns do
		c:Disconnect()
	end
	for _, r in list do -- 스트리밍이 바로 치우지 않으니 떠난 구역은 숨겨 둠(돌아오면 add 가 다시 정함)
		r.p.LocalTransparencyModifier = 1
	end
	ghosts:ClearAllChildren()
	conns, list, index, cursor, zone = {}, {}, {}, 0, nil
end

-- 지나온 광장·1층도 멀어지면 통째로 숨김: 스트리밍이 한참 뒤에야 치워서 수천 칸 너머에서도 계속 그려진다(망자의 땅에서 그리던 178만 가운데 155만이 광장이었음)
local AREAS = { { name = "Floor1", at = Floor1.ORIGIN, r = 900 } }
for _, name in { "Plaza", "CityBackdrop", "GroundTiles3D", "TownRoads", "LampPools" } do
	table.insert(AREAS, { name = name, at = Vector3.zero, r = 1800 })
end
local parked: { [string]: { BasePart } } = {}
local function parkFar(cam: Vector3)
	for _, a in AREAS do
		local far = (cam - a.at).Magnitude > a.r
		local hid = parked[a.name]
		if far then
			if not hid then
				hid = {}
				local f = Workspace:FindFirstChild(a.name)
				for _, d in if f then f:GetDescendants() else {} do
					if d:IsA("BasePart") and d.Transparency < 1 then
						table.insert(hid, d)
					end
				end
				parked[a.name] = hid
			end
			for _, d in hid do -- 막 들어오던 것은 StreamFade 가 다시 보이게 하므로 돌 때마다 확인
				if d.LocalTransparencyModifier < 1 then
					d.LocalTransparencyModifier = 1
				end
			end
		elseif hid then
			for _, d in hid do
				d.LocalTransparencyModifier = 0
			end
			parked[a.name] = nil
		end
	end
end

-- 이 부품은 여기서 서서히 나타나게 하니 StreamFade 는 건너뛰라고
function FarCull.owns(d: Instance): boolean
	return zone ~= nil and d:IsDescendantOf(zone)
end

function FarCull.start()
	ghosts.Parent = Workspace
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("DungeonLod", 30)
		if folder then
			for _, m in folder:GetChildren() do
				if m:IsA("MeshPart") then
					low[m.Name] = m
				end
			end
			pcall(ContentProvider.PreloadAsync, ContentProvider, folder:GetChildren())
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.4)
			parkFar(Workspace.CurrentCamera.CFrame.Position)
		end
	end)
	RunService.Heartbeat:Connect(function()
		local cam = Workspace.CurrentCamera.CFrame.Position
		local now = Floor2.regionAt(cam)
		if now ~= dir or (now and not zone) then
			if now ~= dir then
				leave()
				dir = now
			end
			local f = if now then Workspace:FindFirstChild("Floor2_" .. now) else nil
			if f then
				zone = f
				table.insert(conns, f.DescendantAdded:Connect(add))
				table.insert(conns, f.DescendantRemoving:Connect(drop))
				for _, d in f:GetDescendants() do
					add(d)
				end
			end
		end
		local n = #list
		if n > 0 then -- 한 번에 1/24 씩 돌려 봄
			for _ = 1, math.ceil(n / 24) do
				cursor = cursor % n + 1
				look(list[cursor], cam)
			end
		end
	end)
end

return FarCull
