-- 이펙트 시험장 (12-11): /vfx [이름|all|list] [크기] · /vfxslow n · /vfxtone 채도 색밝기 빛
--   내 캐릭터 앞 14칸 자리에서 재생한다. all 은 VfxFx.order 를 차례로(이름표와 함께).
local Players = game:GetService("Players")

local Vfx = require(script.Parent.Vfx)
local Toast = require(script.Parent.Toast)

local VfxShow = {}
local player = Players.LocalPlayer
local token = 0

local function spot(): (Vector3?, Vector3?)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil, nil
	end
	local look = root.CFrame.LookVector
	local dir = Vector3.new(look.X, 0, look.Z).Unit
	return root.Position - Vector3.new(0, 2.6, 0) + dir * 14, dir
end

local function label(pos: Vector3, text: string, time: number)
	local p = Vfx.Kit.part({ Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(pos + Vector3.new(0, 11, 0)) })
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(360, 36)
	g.AlwaysOnTop = true
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Text = text
	t.TextSize = 22
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = Color3.fromRGB(240, 220, 170)
	t.TextStrokeTransparency = 0.3
	t.Parent = g
	game:GetService("Debris"):AddItem(p, time)
end

local function playOne(name: string, arg: any, showLabel: boolean): boolean
	local pos, dir = spot()
	if not pos or not dir then
		return false
	end
	-- 앞으로 뻗는 종류는 내 자리에서 시작
	local fromMe = name:find("^beam_") or name:find("^projectile_") or name:find("^telegraph_") or name:find("_line$") or name == "sword_wave" or name == "slash_arc" or name == "claw" or name == "chain_lightning"
	local selfFx = name == "shield" or name == "guard" or name == "buff" or name == "debuff" or name == "stun" or name == "charge" or name == "teleport" or name == "heal"
	local at = pos
	if fromMe or selfFx then
		at = pos - dir * 14
	end
	if name == "ground_slam" then
		at = pos - dir * 6
	end
	local ok = Vfx.play(name, at, dir, arg)
	if ok and showLabel then
		label(if selfFx then at + dir * 2 else pos, name, 1.6 * Vfx.Kit.SLOW)
	end
	return ok
end

function VfxShow.handle(e)
	if e.tone then -- /vfxtone 채도 색밝기 빛(비우면 기본값)
		local T = Vfx.Kit.TONE
		T.sat, T.val, T.bright, T.size = e.tone[1] or 0.88, e.tone[2] or 0.95, e.tone[3] or 0.95, e.tone[4] or 1.25
		Toast.show(string.format("이펙트 톤 · 채도 %.2f · 색 밝기 %.2f · 빛 %.2f · 크기 %.2f", T.sat, T.val, T.bright, T.size), "info")
		return
	end
	if e.slow then
		Vfx.Kit.SLOW = e.slow
		Toast.show(string.format("이펙트 속도 1/%s", tostring(e.slow)), "info")
		return
	end
	local name = tostring(e.name or "all")
	token += 1
	local my = token
	if name == "list" then
		print("[vfx] " .. table.concat(Vfx.Fx.order, " "))
		Toast.show("이펙트 " .. #Vfx.Fx.order .. "종 — 이름은 출력 창(F9)에", "info")
	elseif name == "all" then
		task.spawn(function()
			for _, n in Vfx.Fx.order do
				if token ~= my then
					return
				end
				playOne(n, e.arg, true)
				local long = n:find("^zone_") or n:find("^telegraph_") or n:find("^aura_") or n == "dark_void" or n == "tornado" or n == "fire_pillar" or n == "meteor" or n == "loot_beam" or n == "portal"
				local wait = if long then 2.8 else 1.7
				task.wait(wait * Vfx.Kit.SLOW)
			end
		end)
	elseif name == "stop" then
		Toast.show("이펙트 시험 멈춤", "info")
	elseif not playOne(name, e.arg, true) then
		Toast.show("그런 이펙트가 없다: " .. name .. " (/vfx list)", "warn")
	end
end

return VfxShow
