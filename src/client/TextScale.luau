-- 12-16 밤 사용자 「UI 글자 크기 1.35배 — 가방·대장간·도서관 다 포함, 게임 전체 글자가 너무 작다」
-- 내 화면(PlayerGui)의 모든 글자를 1.35배로. 판·칸 크기는 그대로(시안 「창 글자 크기 비교」에서 고른 방식).
-- 코드가 나중에 TextSize 를 바꾸면 그 값을 새 기준으로 삼아 다시 1.35배. TextScaled(칸에 맞춰 자동) 글자는 건드리지 않는다.
local Players = game:GetService("Players")

local TextScale = {}
TextScale.K = 1.35

local base: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
local want: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

local richSet: { [Instance]: string } = setmetatable({}, { __mode = "k" }) :: any

-- 서식 글(RichText)의 <font size="N"> 도 같이 1.35배 — 안 그러면 「(1포인트)」 같은 작은 글자만 옛 크기로 남는다
local function scaleRich(t: TextLabel)
	local txt = t.Text
	if richSet[t] == txt or not string.find(txt, "size=", 1, true) then
		return
	end
	if t:GetAttribute("RichScaledText") == txt then -- 이미 키운 칸을 복제한 것
		richSet[t] = txt
		return
	end
	local out = string.gsub(txt, 'size=(["\']?)(%d+)(["\']?)', function(q1, n, q2)
		return "size=" .. q1 .. tostring(math.min(100, math.floor(tonumber(n) * TextScale.K + 0.5))) .. q2
	end)
	richSet[t] = out
	t:SetAttribute("RichScaledText", out)
	if out ~= txt then
		t.Text = out
	end
end

local function apply(o: Instance)
	if not (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) then
		return
	end
	local t = o :: TextLabel
	if t.TextScaled or t:GetAttribute("NoTextScale") then
		return
	end
	if base[t] == nil then
		base[t] = t:GetAttribute("BaseTextSize") or t.TextSize -- 복제된 칸은 원본 기준을 물려받음
		t:SetAttribute("BaseTextSize", base[t])
		t:GetPropertyChangedSignal("TextSize"):Connect(function()
			if want[t] == t.TextSize then
				return
			end
			base[t] = t.TextSize -- 코드가 새 크기를 넣음 → 새 기준
			t:SetAttribute("BaseTextSize", base[t])
			want[t] = math.min(100, math.floor(base[t] * TextScale.K + 0.5))
			t.TextSize = want[t]
		end)
	end
	want[t] = math.min(100, math.floor(base[t] * TextScale.K + 0.5))
	if t.TextSize ~= want[t] then
		t.TextSize = want[t]
	end
	if richSet[t] == nil and not o:IsA("TextBox") then
		richSet[t] = ""
		t:GetPropertyChangedSignal("Text"):Connect(function()
			scaleRich(t)
		end)
	end
	if not o:IsA("TextBox") then
		scaleRich(t)
	end
end

function TextScale.start()
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	for _, d in pg:GetDescendants() do
		apply(d)
	end
	pg.DescendantAdded:Connect(apply)
end

return TextScale
