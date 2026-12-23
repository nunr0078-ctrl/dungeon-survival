-- 가방·장비창 공용 부품 (12-04 컨펌 시안 A-1): 부위 아이콘(선으로 그린 모양), 단계 색, 이름, 착용 비교
--   아이콘은 그림 파일 없이 Frame·UIStroke 로 그린다(6.5단계 그래픽 개편 때 그림으로 바꿀 수 있게 한곳에)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.Shared.UIKit)
local Equipment = require(ReplicatedStorage.Shared.Config.Equipment)
local Stats = require(ReplicatedStorage.Shared.Config.Stats)
local IconAssets = require(ReplicatedStorage.Shared.Config.IconAssets)

local new = UIKit.new
local C = UIKit.C
local GearUI = {}

GearUI.GOOD = Color3.fromRGB(150, 200, 120)
GearUI.BAD = Color3.fromRGB(226, 104, 92)
GearUI.EMPTY = Color3.fromRGB(106, 101, 92)

function GearUI.color(it): Color3
	if not it then
		return GearUI.EMPTY
	end
	if it.numbers then
		return Equipment.NUMBERS_COLOR
	end
	local t = Equipment.TIERS[it.tier or 1]
	return t and t.color or C.TEXT
end

function GearUI.name(it): string
	return Equipment.displayName(it) .. (if (it.level or 0) > 0 then " +" .. it.level else "")
end

-- 부위·종류·단계 한 줄
function GearUI.subline(it): string
	local parts = { Equipment.SLOT_NAMES[it.slot] or "" }
	if it.slot == "weapon" and it.kind and Equipment.WEAPONS[it.kind] then
		table.insert(parts, Equipment.WEAPONS[it.kind].name)
	elseif it.slot ~= "shield" and it.slot ~= "ring" and it.slot ~= "weapon" then
		table.insert(parts, if it.heavy then "중갑" else "경갑")
	end
	table.insert(parts, if it.numbers then "넘버스 No." .. it.numbers else string.format("%d단계", it.tier or 1))
	return table.concat(parts, " · ")
end

---------------------------------------------------------------- 강화 수치(12-18 밤 사용자 확정: 오른쪽 아래 +N, 숫자 색만 강마다 다르게 — 안1 한 줄기)
-- 흰 → 금 → 주황 → 빨강(장비 단계 이름 색 회·흰·초록·파랑·보라·주황과 겹치지 않게) · 테두리는 모든 강이 같은 얇은 검정
GearUI.LEVEL_COLORS = {
	Color3.fromRGB(236, 236, 236), Color3.fromRGB(242, 236, 214), Color3.fromRGB(246, 230, 188), Color3.fromRGB(250, 222, 160), Color3.fromRGB(255, 212, 128),
	Color3.fromRGB(255, 198, 100), Color3.fromRGB(255, 182, 82), Color3.fromRGB(255, 162, 70), Color3.fromRGB(255, 140, 62), Color3.fromRGB(255, 118, 58),
	Color3.fromRGB(255, 96, 62), Color3.fromRGB(250, 76, 74), Color3.fromRGB(242, 58, 92), Color3.fromRGB(232, 50, 122), Color3.fromRGB(255, 70, 56),
}
function GearUI.levelColor(n: number): Color3
	return GearUI.LEVEL_COLORS[math.clamp(n, 1, #GearUI.LEVEL_COLORS)]
end

-- 칸 오른쪽 아래 +N(0강이면 아무것도 안 그림). size: 칸 크기(px) — 글자 크기를 칸에 맞춤
function GearUI.levelLabel(parent: Instance, level: number?, size: number, z: number?)
	local n = level or 0
	if n <= 0 then
		return nil
	end
	local col = GearUI.levelColor(n)
	local ts = math.max(12, math.floor(size * 0.24))
	local zi = z or 6
	local box = new("Frame", {
		Name = "Level", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -math.floor(size * 0.07), 1, -math.floor(size * 0.06)), Size = UDim2.fromOffset(ts * 2.4, ts + 4),
		BackgroundTransparency = 1, ZIndex = zi, Parent = parent,
	})
	-- 12-18 밤 사용자 「+15 도 색은 좋은데 겉 테두리는 진해지지 않게」 → 높은 강도 번짐 뺌, 숫자 색만 바뀜
	local lab = new("TextLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "+" .. n, TextSize = ts, FontFace = UIKit.FontHeavy, TextColor3 = col,
		TextXAlignment = Enum.TextXAlignment.Right, ZIndex = zi + 1, Parent = box,
	})
	new("UIStroke", { Color = Color3.fromRGB(14, 9, 6), Thickness = 1.6, Parent = lab })
	return box
end

---------------------------------------------------------------- 장비 그림(12-18 밤 무기·방패 · 12-23 방어구·반지: 3D 모델을 찍은 그림)
function GearUI.hasArt(it): boolean
	return IconAssets.gearOf(it) ~= nil
end

-- it 의 그림이 있으면 칸을 꽉 채우는 그림, 없으면 GearUI.icon(선 아이콘). 반환: 그림(또는 선 아이콘 틀), 그림이었는지
function GearUI.itemArt(parent: Instance, it, slot: string, color: Color3, lineSize: number, pos: UDim2?, z: number?, artSize: UDim2?)
	local img = IconAssets.gearOf(it)
	if img then
		return new("ImageLabel", {
			Name = "Art", AnchorPoint = Vector2.new(0.5, 0.5), Position = pos or UDim2.fromScale(0.5, 0.5), Size = artSize or UDim2.fromScale(1, 1),
			BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit, ZIndex = z or 2, Parent = parent,
		}), true
	end
	return GearUI.icon(parent, slot, color, lineSize, pos, z), false
end

-- 가방을 처음 열 때 그림이 1~2초 비는 것 막기(12-23): 들어오고 조금 뒤 아이템 그림을 뒤에서 미리 받아 둠(장비 그림은 많아서 빼고)
task.delay(6, function()
	local list = {}
	for _, id in IconAssets.item do
		table.insert(list, id)
	end
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(list)
	end)
end)

-- 장비가 아닌 것(소모품·소재·마석·보물): 그림이 있으면 칸을 채우는 그림, 없으면 선 아이콘(12-23)
function GearUI.stuffArt(parent: Instance, key: string?, icon: string, color: Color3, lineSize: number, pos: UDim2?, z: number?, artSize: UDim2?)
	local img = IconAssets.itemOf(key)
	if img then
		return new("ImageLabel", {
			Name = "Art", AnchorPoint = Vector2.new(0.5, 0.5), Position = pos or UDim2.fromScale(0.5, 0.5), Size = artSize or UDim2.fromScale(1, 1),
			BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit, ZIndex = z or 2, Parent = parent,
		})
	end
	return GearUI.icon(parent, icon, color, lineSize, pos, z)
end

---------------------------------------------------------------- 아이콘
local function piece(parent, props)
	props.BorderSizePixel = 0
	props.AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5)
	props.Parent = parent
	return new("Frame", props)
end
local function outline(frame, color, th)
	new("UIStroke", { Color = color, Thickness = th or 2, Parent = frame })
	return frame
end
local function round(frame, r)
	new("UICorner", { CornerRadius = r, Parent = frame })
	return frame
end

-- slot: 부위 id 또는 "mat_metal"/"mat_leather"/"mat_wood"/"treasure". 반환: 아이콘 틀(정사각형)
function GearUI.icon(parent: Instance, slot: string, color: Color3, size: number, pos: UDim2?, z: number?)
	local holder = new("Frame", {
		Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = pos or UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1, ZIndex = z or 2, Parent = parent,
	})
	local zi = holder.ZIndex
	local function S(x, y)
		return UDim2.fromScale(x, y)
	end
	local clear = 1
	if slot == "weapon" then
		piece(holder, { Position = S(0.55, 0.45), Size = S(0.12, 0.72), Rotation = 45, BackgroundColor3 = color, ZIndex = zi })
		piece(holder, { Position = S(0.33, 0.67), Size = S(0.42, 0.09), Rotation = -45, BackgroundColor3 = color, ZIndex = zi })
		piece(holder, { Position = S(0.2, 0.8), Size = S(0.1, 0.1), Rotation = 45, BackgroundColor3 = color, ZIndex = zi })
	elseif slot == "shield" then
		round(outline(piece(holder, { Position = S(0.5, 0.48), Size = S(0.6, 0.72), BackgroundTransparency = clear, ZIndex = zi }), color), UDim.new(0.3, 0))
		piece(holder, { Position = S(0.5, 0.48), Size = S(0.07, 0.5), BackgroundColor3 = color, ZIndex = zi })
	elseif slot == "helm" then
		round(outline(piece(holder, { Position = S(0.5, 0.45), Size = S(0.66, 0.5), BackgroundTransparency = clear, ZIndex = zi }), color), UDim.new(0.5, 0))
		piece(holder, { Position = S(0.5, 0.68), Size = S(0.76, 0.08), BackgroundColor3 = color, ZIndex = zi })
		piece(holder, { Position = S(0.5, 0.5), Size = S(0.07, 0.28), BackgroundColor3 = color, ZIndex = zi })
	elseif slot == "armor" then
		outline(piece(holder, { Position = S(0.5, 0.58), Size = S(0.5, 0.56), BackgroundTransparency = clear, ZIndex = zi }), color)
		piece(holder, { Position = S(0.5, 0.26), Size = S(0.8, 0.12), BackgroundColor3 = color, ZIndex = zi })
	elseif slot == "gloves" then
		outline(piece(holder, { Position = S(0.5, 0.6), Size = S(0.4, 0.44), BackgroundTransparency = clear, ZIndex = zi }), color)
		for i, x in { 0.36, 0.46, 0.56, 0.66 } do
			piece(holder, { Position = S(x - 0.02, 0.28), Size = S(0.07, 0.22 + (if i == 2 or i == 3 then 0.06 else 0)), BackgroundColor3 = color, ZIndex = zi })
		end
		piece(holder, { Position = S(0.25, 0.52), Size = S(0.14, 0.07), Rotation = -30, BackgroundColor3 = color, ZIndex = zi })
	elseif slot == "legs" then
		outline(piece(holder, { Position = S(0.5, 0.22), Size = S(0.56, 0.12), BackgroundTransparency = clear, ZIndex = zi }), color)
		outline(piece(holder, { Position = S(0.37, 0.58), Size = S(0.2, 0.56), BackgroundTransparency = clear, ZIndex = zi }), color)
		outline(piece(holder, { Position = S(0.63, 0.58), Size = S(0.2, 0.56), BackgroundTransparency = clear, ZIndex = zi }), color)
	elseif slot == "boots" then
		outline(piece(holder, { Position = S(0.42, 0.42), Size = S(0.26, 0.5), BackgroundTransparency = clear, ZIndex = zi }), color)
		piece(holder, { Position = S(0.55, 0.74), Size = S(0.56, 0.14), BackgroundColor3 = color, ZIndex = zi })
	elseif slot == "ring" then
		round(outline(piece(holder, { Position = S(0.5, 0.6), Size = S(0.52, 0.52), BackgroundTransparency = clear, ZIndex = zi }), color, 2.5), UDim.new(1, 0))
		piece(holder, { Position = S(0.5, 0.26), Size = S(0.18, 0.18), Rotation = 45, BackgroundColor3 = color, ZIndex = zi })
	elseif slot == "mat_metal" then
		outline(piece(holder, { Position = S(0.5, 0.6), Size = S(0.7, 0.3), BackgroundTransparency = clear, ZIndex = zi }), color)
		outline(piece(holder, { Position = S(0.5, 0.36), Size = S(0.5, 0.2), BackgroundTransparency = clear, ZIndex = zi }), color)
	elseif slot == "mat_leather" then
		round(outline(piece(holder, { Position = S(0.5, 0.5), Size = S(0.66, 0.56), Rotation = 8, BackgroundTransparency = clear, ZIndex = zi }), color), UDim.new(0.25, 0))
		piece(holder, { Position = S(0.5, 0.5), Size = S(0.4, 0.05), Rotation = 8, BackgroundColor3 = color, ZIndex = zi })
	elseif slot == "mat_wood" then
		round(outline(piece(holder, { Position = S(0.5, 0.5), Size = S(0.74, 0.22), Rotation = -30, BackgroundTransparency = clear, ZIndex = zi }), color), UDim.new(0.5, 0))
		piece(holder, { Position = S(0.3, 0.62), Size = S(0.12, 0.12), Rotation = -30, BackgroundColor3 = color, ZIndex = zi })
	elseif slot == "potion" then -- 회복 물약(12-10 상점): 둥근 병 + 목 + 마개, 안에 물약
		round(outline(piece(holder, { Position = S(0.5, 0.62), Size = S(0.56, 0.56), BackgroundTransparency = clear, ZIndex = zi }), color), UDim.new(1, 0))
		round(piece(holder, { Position = S(0.5, 0.7), Size = S(0.38, 0.26), BackgroundColor3 = color, BackgroundTransparency = 0.25, ZIndex = zi }), UDim.new(0.5, 0))
		outline(piece(holder, { Position = S(0.5, 0.27), Size = S(0.16, 0.14), BackgroundTransparency = clear, ZIndex = zi }), color)
		piece(holder, { Position = S(0.5, 0.15), Size = S(0.24, 0.07), BackgroundColor3 = color, ZIndex = zi })
	elseif slot == "elixir" then -- 비약: 가늘고 긴 병
		round(outline(piece(holder, { Position = S(0.5, 0.58), Size = S(0.34, 0.6), BackgroundTransparency = clear, ZIndex = zi }), color), UDim.new(0.3, 0))
		round(piece(holder, { Position = S(0.5, 0.7), Size = S(0.22, 0.3), BackgroundColor3 = color, BackgroundTransparency = 0.25, ZIndex = zi }), UDim.new(0.3, 0))
		piece(holder, { Position = S(0.5, 0.2), Size = S(0.22, 0.07), BackgroundColor3 = color, ZIndex = zi })
	elseif slot == "scroll" then -- 스크롤: 말린 두루마리
		outline(piece(holder, { Position = S(0.5, 0.5), Size = S(0.48, 0.54), BackgroundTransparency = clear, ZIndex = zi }), color)
		round(piece(holder, { Position = S(0.5, 0.22), Size = S(0.66, 0.1), BackgroundColor3 = color, ZIndex = zi }), UDim.new(0.5, 0))
		round(piece(holder, { Position = S(0.5, 0.78), Size = S(0.66, 0.1), BackgroundColor3 = color, ZIndex = zi }), UDim.new(0.5, 0))
		for _, y in { 0.42, 0.52, 0.62 } do
			piece(holder, { Position = S(0.5, y), Size = S(0.28, 0.035), BackgroundColor3 = color, BackgroundTransparency = 0.3, ZIndex = zi })
		end
	elseif slot == "torch" then -- 횃불: 자루 + 불꽃
		piece(holder, { Position = S(0.5, 0.66), Size = S(0.11, 0.5), Rotation = 12, BackgroundColor3 = color, ZIndex = zi })
		round(piece(holder, { Position = S(0.47, 0.3), Size = S(0.3, 0.34), Rotation = 12, BackgroundColor3 = color, BackgroundTransparency = 0.15, ZIndex = zi }), UDim.new(0.5, 0))
		round(piece(holder, { Position = S(0.47, 0.33), Size = S(0.14, 0.18), Rotation = 12, BackgroundColor3 = Color3.fromRGB(255, 236, 170), ZIndex = zi }), UDim.new(0.5, 0))
	elseif slot == "essence" then -- 흡수 전 정수(12-11 거래): 빛나는 구슬 + 바깥 고리
		round(outline(piece(holder, { Position = S(0.5, 0.5), Size = S(0.74, 0.74), BackgroundTransparency = clear, ZIndex = zi }), color, 1.5), UDim.new(1, 0))
		round(piece(holder, { Position = S(0.5, 0.5), Size = S(0.46, 0.46), BackgroundColor3 = color, BackgroundTransparency = 0.15, ZIndex = zi }), UDim.new(1, 0))
		round(piece(holder, { Position = S(0.42, 0.42), Size = S(0.12, 0.12), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.3, ZIndex = zi }), UDim.new(1, 0))
	else -- 보물·기타: 보석
		outline(piece(holder, { Position = S(0.5, 0.5), Size = S(0.46, 0.46), Rotation = 45, BackgroundTransparency = clear, ZIndex = zi }), color)
		piece(holder, { Position = S(0.5, 0.5), Size = S(0.16, 0.16), Rotation = 45, BackgroundColor3 = color, ZIndex = zi })
	end
	return holder
end

---------------------------------------------------------------- 비교
-- 장비 a(새것)를 b(지금 착용, 없으면 nil)와 비교한 줄들: { {k, text, color} }
function GearUI.compare(a, b)
	local sa, sb = Equipment.statsOf(a), if b then Equipment.statsOf(b) else nil
	local rows = {}
	local function base(k, key)
		local va = math.floor(sa[key] + 0.5)
		local vb = if sb then math.floor(sb[key] + 0.5) else 0
		if va == 0 and vb == 0 then
			return
		end
		local d = va - vb
		local text = if sb then string.format("%d → %d", vb, va) else tostring(va)
		if sb and d ~= 0 then
			text ..= string.format("  %s%d", if d > 0 then "▲" else "▼", math.abs(d))
		end
		table.insert(rows, { k = k, text = text, color = if not sb then C.TEXT elseif d > 0 then GearUI.GOOD elseif d < 0 then GearUI.BAD else C.TEXT })
	end
	base("공격력", "atk")
	base("방어력", "def")
	base("체력", "hp")
	local ids = {}
	for id in sa.opts do
		ids[id] = true
	end
	if sb then
		for id in sb.opts do
			ids[id] = true
		end
	end
	local list = {}
	for id in ids do
		table.insert(list, id)
	end
	table.sort(list, function(x, y)
		return (Stats.list[x] and Stats.list[x].name or x) < (Stats.list[y] and Stats.list[y].name or y)
	end)
	for _, id in list do
		local va, vb = sa.opts[id] or 0, if sb then sb.opts[id] or 0 else 0
		local d = va - vb
		local nm = Stats.list[id] and Stats.list[id].name or id
		local text = if not sb then "+" .. va
			elseif va == 0 then string.format("+%d → 없음", vb)
			elseif vb == 0 then string.format("없음 → +%d", va)
			else string.format("+%d → +%d", vb, va)
		if sb and d ~= 0 then
			text ..= string.format("  %s%d", if d > 0 then "▲" else "▼", math.abs(d))
		end
		table.insert(rows, { k = nm, text = text, color = if not sb then C.TEXT elseif d > 0 then GearUI.GOOD elseif d < 0 then GearUI.BAD else C.TEXT })
	end
	return rows
end

return GearUI
