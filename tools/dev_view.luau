-- 스튜디오 플레이 시험 도우미(Client 에서 한 번 실행). 게임에는 안 들어감
--   _G.view(cf|함수, 화각) 화면 고정 · _G.free() 풀기 · _G.guis(false) 창 숨기기 · _G.go() 지금 자리에서 가림막이 걷힐 때까지 기다리기
--   _G.at(x,y,z, tx,ty,tz, 화각, k) 그 자리에서 그쪽을 보기(캐릭터는 사이 k 지점) · _G.see(자리, 거리, 높이) 안 막힌 쪽을 골라 보기 · _G.use(「들어가기」) 가장 가까운 그 말풍선 누르기 · _G.lit{…} 조명 바로 바꿔 보기
local P = game.Players.LocalPlayer local pg=P:WaitForChild("PlayerGui") local RS=game:GetService("RunService")
local t0=os.clock() while os.clock()-t0<25 do local ts=pg:FindFirstChild("TitleScreen") if ts then ts:SetAttribute("DevSkip",true) elseif pg:FindFirstChild("HUD") and P.Character then break end task.wait(0.3) end
local cur=nil
pcall(function() RS:UnbindFromRenderStep("DevView") end)
RS:BindToRenderStep("DevView",3000,function() local cam=workspace.CurrentCamera if cur then cam.CameraType=Enum.CameraType.Scriptable cam.CFrame=type(cur[1])=="function" and cur[1]() or cur[1] cam.FieldOfView=cur[2] end end)
_G.view=function(cf,fov) cur={cf,fov or 70} end
_G.free=function() cur=nil end
local saved={}
_G.guis=function(on) for _,g in pg:GetChildren() do if g:IsA("ScreenGui") and g.Name~="TravelCover" and g.Name~="VfxWarm" then if on then if saved[g]~=nil then g.Enabled=saved[g] saved[g]=nil end else if saved[g]==nil then saved[g]=g.Enabled end g.Enabled=false end end end local b=game.Lighting:FindFirstChild("UIBlur") if b and not on then b.Enabled=false end end
_G.lit=function(t) game.Lighting:SetAttribute("DevHold",true) for k,v in t do game.Lighting[k]=v end end
_G.at=function(x,y,z,tx,ty,tz,fov,k) k=k or 0.55 P:RequestStreamAroundAsync(Vector3.new(x,y,z)) local gx,gz=tx+(x-tx)*k,tz+(z-tz)*k local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={workspace.Terrain} local h=workspace:Raycast(Vector3.new(gx,40,gz),Vector3.new(0,-80,0),rp) local gy=h and h.Position.Y or 2 P.Character.HumanoidRootPart.CFrame=CFrame.lookAt(Vector3.new(gx,gy+3,gz),Vector3.new(tx,gy+3,tz)) _G.view(CFrame.lookAt(Vector3.new(x,y,z),Vector3.new(tx,ty,tz)),fov or 70) task.wait(1.2) local t=os.clock() while pg:FindFirstChild("TravelCover") and pg.TravelCover.Enabled and os.clock()-t<9 do task.wait(0.1) end _G.guis(false) task.wait(0.8) end
_G.go=function() _G.free() local t=os.clock() task.wait(1) while pg.TravelCover.Enabled and os.clock()-t<9 do task.wait(0.1) end _G.guis(false) task.wait(1) end
_G.see=function(t,dist,h,fov,k) P:RequestStreamAroundAsync(t) task.wait(0.5) local best,bd=nil,-1 for i=0,15 do local a=i/16*math.pi*2 local d=Vector3.new(math.cos(a),h/dist,math.sin(a)) local hit=workspace:Raycast(t+Vector3.new(0,3,0),d*dist*1.25) local l=hit and hit.Distance or 999 if l>bd then best,bd=d,l end end local e=t+best*dist _G.at(e.X,e.Y,e.Z,t.X,t.Y,t.Z,fov or 75,k or 1) return bd end
_G.use=function(act) local c=P.Character local best,bd for _,q in workspace:GetDescendants() do if q:IsA("ProximityPrompt") and q.Parent:IsA("BasePart") and q.ActionText==act then local d=(q.Parent.Position-c:GetPivot().Position).Magnitude if not bd or d<bd then best,bd=q,d end end end if not best then return "none" end local h=c.HumanoidRootPart local t=best.Parent.Position local dir=(h.Position-t)*Vector3.new(1,0,1) dir=dir.Magnitude>0.1 and dir.Unit or Vector3.new(0,0,1) h.CFrame=CFrame.lookAt(Vector3.new(t.X,h.Position.Y,t.Z)+dir*5,Vector3.new(t.X,h.Position.Y,t.Z)) task.wait(0.5) best:InputHoldBegin() task.wait(best.HoldDuration+0.3) best:InputHoldEnd() return best.ObjectText end
return "ok"
