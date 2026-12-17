-- LX 무브 색 변형 만들기 (12-17 밤, 사용자 「제대로 이펙트팩 뜯고 분석해서 비슷한 수준으로」)
--   스튜디오 편집 모드 execute_luau 로 돌림. ReplicatedStorage.LX_CombatVFX.VFX.Effects 안에 <무브>_<색> 을 만든다(플레이스에만, 레포에 LX 코드 안 넣음)
--   1) 템플릿 복사 → 입자·빔 그림을 색 돌린 그림 id 로(MAP: "원본id|색상" → 새 id, tools/lx_recolor.js 결과)
--   2) 템플릿 색(입자·빔 ColorSequence, 빛, 부품 Color)을 색상만 DELTA 만큼 이동(채도 낮은 흰빛·검정은 그대로)
--   3) 모듈 코드 = 머리말(Color3 를 색상 이동판으로 가림) + 원본 코드 → drive 가 매 프레임 칠하는 색도 같이 이동
--   쓰는 법: local B = loadstring 불가 → 이 파일 내용을 그대로 실행 창에 붙이고 맨 끝 BUILD(...) 호출
local FX = game.ReplicatedStorage.LX_CombatVFX.VFX.Effects

local function shiftColor(c: Color3, d: number): Color3
	local h, s, v = c:ToHSV()
	if s < 0.12 then
		return c
	end
	return Color3.fromHSV((h + d) % 1, s, v)
end
local function shiftSeq(cs: ColorSequence, d: number): ColorSequence
	local k = {}
	for _, p in cs.Keypoints do
		table.insert(k, ColorSequenceKeypoint.new(p.Time, shiftColor(p.Value, d)))
	end
	return ColorSequence.new(k)
end

local HEADER = [[
-- (DS 변형) 색상 이동판: 이 무브의 모든 색을 색상만 %s° 돌림 — tools/lx_variants.luau 가 만듦
local __C3 = Color3
local __D = %s / 360
local function __sh(c: Color3): Color3
	local h, s, v = c:ToHSV()
	if s < 0.12 then return c end
	return __C3.fromHSV((h + __D) %% 1, s, v)
end
local Color3 = setmetatable({
	new = function(...) return __sh(__C3.new(...)) end,
	fromRGB = function(...) return __sh(__C3.fromRGB(...)) end,
	fromHSV = function(...) return __sh(__C3.fromHSV(...)) end,
	fromHex = function(...) return __sh(__C3.fromHex(...)) end,
}, { __index = __C3 }) :: any
]]

function BUILD(move: string, tag: string, nativeHue: number, targetHue: number, map: { [string]: string })
	local src = FX:FindFirstChild(move)
	assert(src, "no move " .. move)
	local name = move .. "_" .. tag
	local old = FX:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local deltaDeg = ((targetHue - nativeHue + 180) % 360) - 180
	local d = deltaDeg / 360
	local m = src:Clone()
	m.Name = name
	-- 코드: 머리말 + 원본(--!strict 줄은 빼서 머리말 타입 문제 없게)
	local code = (m :: ModuleScript).Source
	code = string.gsub(code, "^%-%-!strict\n", "")
	;(m :: ModuleScript).Source = string.format(HEADER, tostring(deltaDeg), tostring(deltaDeg)) .. code
	local swapped, kept = 0, 0
	for _, x in m.Template:GetDescendants() do
		if x:IsA("ParticleEmitter") or x:IsA("Beam") then
			local id = string.match(x.Texture, "%d+")
			local n = id and map[id .. "|" .. tostring(targetHue)]
			if n and n ~= id then
				x.Texture = "rbxassetid://" .. n
				swapped += 1
			else
				kept += 1
			end
			x.Color = shiftSeq(x.Color, d)
		elseif x:IsA("Light") then
			x.Color = shiftColor(x.Color, d)
		elseif x:IsA("BasePart") then
			x.Color = shiftColor(x.Color, d)
		end
	end
	-- 휴대폰용 작은 그림 표(키 = 원본 그림)는 바꾼 그림과 안 맞으므로 비움 → 늘 큰 그림
	local ph = m:FindFirstChild("Phone")
	if ph then
		ph:Destroy()
	end
	m.Parent = FX
	return string.format("%s: Δ%d° 그림 %d장 바꿈 · %d장 그대로", name, deltaDeg, swapped, kept)
end
