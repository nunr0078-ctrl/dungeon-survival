-- ServerStorage.DS_Sync_import 의 ModuleScript("<경로>|<클래스>")들을 제자리에 Source 로 옮기고 길이·해시를 돌려준다
local SES = game:GetService("ScriptEditorService")
local imp = game.ServerStorage:FindFirstChild("DS_Sync_import")
if not imp then return "no import" end
local function f(s) local h=0x811c9dc5 for i=1,#s do h=bit32.bxor(h,string.byte(s,i)) h=bit32.band((bit32.lshift(h,24)+h*403)%4294967296,0xFFFFFFFF) end return h end
local out = {}
local list = {}
for _, m in imp:GetDescendants() do
	if m:IsA("ModuleScript") and string.find(m.Name, "|", 1, true) then table.insert(list, m) end
end
if imp:IsA("ModuleScript") and string.find(imp.Name, "|", 1, true) then table.insert(list, imp) end
for _, m in list do
	local path, class = string.match(m.Name, "^(.-)|(.+)$")
	local parts = string.split(path, ".")
	local cur = game
	for i, name in parts do
		local nxt
		if i == 1 then nxt = game:GetService(name) else nxt = cur:FindFirstChild(name) end
		if not nxt then
			nxt = Instance.new(if i == #parts then class else "Folder")
			nxt.Name = name
			nxt.Parent = cur
		end
		cur = nxt
	end
	local src = m.Source
	SES:UpdateSourceAsync(cur, function() return src end)
	table.insert(out, parts[#parts] .. " " .. #cur.Source .. " " .. f(cur.Source))
end
imp:Destroy()
return table.concat(out, "\n")
