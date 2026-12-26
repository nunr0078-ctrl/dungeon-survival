-- 스튜디오 플레이 시험 도우미(Client 에서 한 번 실행). 게임에는 안 들어감
--   _G.view(cf|함수, 화각) 화면 고정 · _G.free() 풀기 · _G.guis(false) 창 숨기기 · _G.go() 지금 자리에서 가림막이 걷힐 때까지 기다리기
--   _G.walk(자리, 초, 빠르기) 걸어가기(지나온 자리를 돌려줌) · _G.perf(기다릴 초) 그리는 양과 프레임(숫자는 1초쯤 늦게 바뀜)
--   _G.v3(x,y,z, tx,ty,tz, 화각, k) = 3층 한가운데 기준 자리로 _G.at
--   _G.spot(x,z, tx,tz, 뒤로, 위로, 화각, 올려다보기, 기다릴 초) = 3층 (x,z)에 서서 (tx,tz)를 보는 플레이어 눈높이 화면. 구역 이름과 안개 끝을 돌려줌
--   _G.up(올려다보는 각, 방향(도, 180 = 서쪽 · 0 = 동쪽), 화각, 기다릴 초) = 서 있는 자리에서 하늘 보기 · _G.au() 오로라 빔 수 · 눈송이 수 · 입자 · 안개 끝
--   _G.road(점들(Vector2, 3층 한가운데 기준), 빠르기, 최대 초) = 길을 따라 걸으며 1.2초 넘게 못 나아간 자리와 앞을 막은 것을 적음(막히면 다음 점으로 건너뜀)
--   말풍선(_G.use)은 게임 카메라가 그쪽을 보고 있어야 뜬다 → 먼저 Server 에서 Remotes.RunEvent:FireClient(p, { t = "face", look = 방향 })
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
_G.at=function(x,y,z,tx,ty,tz,fov,k) k=k or 0.55 P:RequestStreamAroundAsync(Vector3.new(x,y,z)) local gx,gz=tx+(x-tx)*k,tz+(z-tz)*k local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={workspace.Terrain} local h=workspace:Raycast(Vector3.new(gx,140,gz),Vector3.new(0,-240,0),rp) local gy=h and h.Position.Y or 2 P.Character.HumanoidRootPart.CFrame=CFrame.lookAt(Vector3.new(gx,gy+3,gz),Vector3.new(tx,gy+3,tz)) _G.view(CFrame.lookAt(Vector3.new(x,y,z),Vector3.new(tx,ty,tz)),fov or 70) task.wait(1.2) local t=os.clock() while pg:FindFirstChild("TravelCover") and pg.TravelCover.Enabled and os.clock()-t<9 do task.wait(0.1) end _G.guis(false) task.wait(0.8) end
_G.v3=function(x,y,z,tx,ty,tz,fov,k) _G.at(-4200+x,y,-4600+z,-4200+tx,ty,-4600+tz,fov,k) end
_G.spot=function(x,z,tx,tz,back,up,fov,lookUp,wait) local O=Vector3.new(-4200,0,-4600) P:RequestStreamAroundAsync(O+Vector3.new(x,8,z)) local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={workspace.Terrain} local h=workspace:Raycast(O+Vector3.new(x,180,z),Vector3.new(0,-260,0),rp) local a=O+Vector3.new(x,h and h.Position.Y or 2,z) local d=(Vector3.new(tx-x,0,tz-z)).Unit P.Character.HumanoidRootPart.CFrame=CFrame.lookAt(a+Vector3.new(0,3,0),a+Vector3.new(0,3,0)+d) _G.view(CFrame.lookAt(a-d*(back or 14)+Vector3.new(0,up or 7,0),a+Vector3.new(0,5+(lookUp or 0),0)+d*14),fov or 70) task.wait(1.2) local t=os.clock() while pg:FindFirstChild("TravelCover") and pg.TravelCover.Enabled and os.clock()-t<9 do task.wait(0.1) end _G.guis(false) task.wait(wait or 3) return tostring(P:GetAttribute("Floor3Field")).." 안개 "..game.Lighting.FogEnd end
_G.up=function(pitch,yaw,fov,wait) local c=P.Character.HumanoidRootPart.Position+Vector3.new(0,3.5,0) local a,b=math.rad(pitch),math.rad(yaw or 180) local d=Vector3.new(math.cos(b)*math.cos(a),math.sin(a),math.sin(b)*math.cos(a)) _G.view(CFrame.lookAt(c,c+d,pitch>86 and Vector3.new(-math.cos(b),0,-math.sin(b)) or Vector3.yAxis),fov or 85) task.wait(wait or 2) end
_G.au=function() local on,all,f,e=0,0,0,0 local a=workspace:FindFirstChild("Aurora") if a then for _,q in a:GetDescendants() do if q:IsA("Beam") then all+=1 if q.Enabled then on+=1 end end end end for _,q in workspace:GetDescendants() do if q.Name=="Flake" then f+=1 elseif q:IsA("ParticleEmitter") and q.Enabled then e+=q.Rate end end return string.format("빔 %d/%d 눈송이 %d 입자 %d/초 안개 %.0f",on,all,f,e,game.Lighting.FogEnd) end
_G.go=function() _G.free() local t=os.clock() task.wait(1) while pg.TravelCover.Enabled and os.clock()-t<9 do task.wait(0.1) end _G.guis(false) task.wait(1) end
_G.see=function(t,dist,h,fov,k) P:RequestStreamAroundAsync(t) task.wait(0.5) local best,bd=nil,-1 for i=0,15 do local a=i/16*math.pi*2 local d=Vector3.new(math.cos(a),h/dist,math.sin(a)) local hit=workspace:Raycast(t+Vector3.new(0,3,0),d*dist*1.25) local l=hit and hit.Distance or 999 if l>bd then best,bd=d,l end end local e=t+best*dist _G.at(e.X,e.Y,e.Z,t.X,t.Y,t.Z,fov or 75,k or 1) return bd end
_G.use=function(act) local c=P.Character local best,bd for _,q in workspace:GetDescendants() do if q:IsA("ProximityPrompt") and q.Parent:IsA("BasePart") and q.ActionText==act then local d=(q.Parent.Position-c:GetPivot().Position).Magnitude if not bd or d<bd then best,bd=q,d end end end if not best then return "none" end local h=c.HumanoidRootPart local t=best.Parent.Position local dir=(h.Position-t)*Vector3.new(1,0,1) dir=dir.Magnitude>0.1 and dir.Unit or Vector3.new(0,0,1) h.CFrame=CFrame.lookAt(Vector3.new(t.X,h.Position.Y,t.Z)+dir*5,Vector3.new(t.X,h.Position.Y,t.Z)) task.wait(0.5) best:InputHoldBegin() task.wait(best.HoldDuration+0.3) best:InputHoldEnd() return best.ObjectText end
_G.walk=function(t,sec,spd) local c=P.Character local h,r=c.Humanoid,c.HumanoidRootPart local o={} RS:BindToRenderStep("DevWalk",2000,function() h.WalkSpeed=spd or 16 local d=(t-r.Position)*Vector3.new(1,0,1) h:Move(if d.Magnitude>1 then d.Unit else Vector3.zero,false) end) local t0=os.clock() while os.clock()-t0<sec and ((t-r.Position)*Vector3.new(1,0,1)).Magnitude>1.2 do table.insert(o,string.format("%.0f,%.1f,%.0f",r.Position.X,r.Position.Y,r.Position.Z)) task.wait(0.2) end RS:UnbindFromRenderStep("DevWalk") h:Move(Vector3.zero,false) return table.concat(o," ") end
_G.road=function(pts,spd,budget)
	local O=Vector3.new(-4200,0,-4600) local c=P.Character local h,r=c.Humanoid,c.HumanoidRootPart
	P:RequestStreamAroundAsync(O+Vector3.new(pts[1].X,8,pts[1].Y))
	local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={workspace.Terrain}
	local function floor(v) local g=workspace:Raycast(O+Vector3.new(v.X,180,v.Y),Vector3.new(0,-260,0),rp) return O+Vector3.new(v.X,(g and g.Position.Y or 4)+4,v.Y) end
	r.CFrame=CFrame.new(floor(pts[1])) task.wait(2)
	local i,out,t0,goal=2,{},os.clock(),nil
	RS:BindToRenderStep("DevRoad",2000,function() h.WalkSpeed=spd if goal then local d=(goal-r.Position)*Vector3.new(1,0,1) h:Move(if d.Magnitude>1 then d.Unit else Vector3.zero,false) end end)
	local best,bestAt=1e9,os.clock()
	while i<=#pts and os.clock()-t0<budget do
		goal=O+Vector3.new(pts[i].X,0,pts[i].Y)
		local d=((goal-r.Position)*Vector3.new(1,0,1)).Magnitude
		if d<5 then i+=1 best=1e9 bestAt=os.clock() else
			if d<best-0.6 then best=d bestAt=os.clock() end
			if os.clock()-bestAt>1.2 then
				local v,names=r.Position-O,{} local op=OverlapParams.new() op.FilterType=Enum.RaycastFilterType.Exclude op.FilterDescendantsInstances={c}
				for _,q in workspace:GetPartBoundsInRadius(r.Position+(goal-r.Position)*Vector3.new(1,0,1)/d*3,3.5,op) do if q.CanCollide then names[q.Name]=true end end
				local s={} for k in names do table.insert(s,k) end
				table.insert(out,string.format("막힘 (%.0f, %.1f, %.0f) %s",v.X,v.Y,v.Z,table.concat(s,"/")))
				i+=1 if pts[i] then r.CFrame=CFrame.new(floor(pts[i])) end best=1e9 bestAt=os.clock()+0.5
			end
		end
		task.wait()
	end
	RS:UnbindFromRenderStep("DevRoad") h:Move(Vector3.zero,false)
	return string.format("%d/%d 점 · %.0f초 · 막힘 %d %s",i-1,#pts,os.clock()-t0,#out,table.concat(out," | "))
end
-- 5층: _G.f5(서는 자리, 보는 자리, 뒤로, 위로, 화각, 기다릴 초, 올려다보기) · _G.cam(x,y,z, tx,ty,tz, 화각) 화면만 옮김
_G.f5=function(at,to,back,up,fov,wait,lookUp) P:RequestStreamAroundAsync(at) local d=(to-at)*Vector3.new(1,0,1) d=d.Unit P.Character:PivotTo(CFrame.lookAt(at+Vector3.new(0,3.2,0),at+Vector3.new(0,3.2,0)+d)) _G.view(CFrame.lookAt(at-d*(back or 14)+Vector3.new(0,up or 7,0),at+Vector3.new(0,5+(lookUp or 0),0)+d*14),fov or 70) task.wait(1) local t=os.clock() while pg:FindFirstChild("TravelCover") and pg.TravelCover.Enabled and os.clock()-t<9 do task.wait(0.1) end _G.guis(false) task.wait(wait or 3) return tostring(P:GetAttribute("Floor5Field")).." 안개 "..math.floor(game.Lighting.FogEnd).." 위치 "..tostring(P.Character:GetPivot().Position) end
_G.cam=function(x,y,z,tx,ty,tz,fov) _G.view(CFrame.lookAt(Vector3.new(x,y,z),Vector3.new(tx,ty,tz)),fov or 70) end
-- 5층 거울 앞: _G.mirror(종류 HOT/COLD/PALE/WARM/SOUL, x, z, 떨어진 거리, 기다릴 초) = (x, z)에서 가장 가까운 그 거울 앞에 서서 보기
_G.mirror=function(kind,x,z,dist,wait) P:RequestStreamAroundAsync(Vector3.new(x,8,z)) task.wait(1) local best,bd for _,q in game:GetService("CollectionService"):GetTagged("F5Sheen") do if q:GetAttribute("Kind")==kind then local d=((q.Position-Vector3.new(x,q.Position.Y,z)).Magnitude) if not bd or d<bd then best,bd=q,d end end end if not best then return "없음" end local l=best.CFrame.LookVector*Vector3.new(1,0,1) l=l.Unit local b=best.Position*Vector3.new(1,0,1)+Vector3.new(0,1,0) return _G.f5(b+l*dist,b,14,8,76,wait or 3,4) end
local S=game:GetService("Stats")
_G.perf=function(w) task.wait(w or 1) local n,t0=0,os.clock() local c=RS.RenderStepped:Connect(function() n+=1 end) task.wait(1) c:Disconnect() return string.format("그리기 %d번 삼각형 %d 그림자 %d · %.0f fps",S.SceneDrawcallCount,S.SceneTriangleCount,S.ShadowsTriangleCount,n/(os.clock()-t0)) end
return "ok"
