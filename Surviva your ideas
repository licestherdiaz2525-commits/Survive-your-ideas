-- SCRIPT HUB | SURVIVE YOUR IDEAS | ECLIPSE OBSIDIAN V2.4
-- Rebuilt from the supplied V1.5. LucidUI 0.12.2 API.
-- Client-side experimental features; server acceptance is not guaranteed.
-- No purchase automation. Test only where permitted.
local P=game:GetService('Players')
local R=game:GetService('RunService')
local I=game:GetService('UserInputService')
local HS=game:GetService('HttpService')
local GS=game:GetService('GuiService')
local me=P.LocalPlayer
if not me then return end
local pg=me:WaitForChild('PlayerGui',15)
if not pg then return end
local env=type(getgenv)=='function' and getgenv() or _G
if type(env.SH_SYI_Cleanup)=='function' then pcall(env.SH_SYI_Cleanup) end
for _,name in ipairs({'SH_SYI_V15','SH_SYI_V2_Controls','SH_SYI_V2_Error'}) do local old=pg:FindFirstChild(name); if old then old:Destroy() end end
local S={alive=true,links={},markers={},hazards={},errors={},stats={},jobs={},generation=0,dirty=false}
local C=Color3.fromRGB
local colors={Player=C(91,158,255),Monster=C(255,83,111),Disaster=C(243,203,120)}
local defaults={EmergencyTP=false,AutoEscape=false,AntiReturn=true,AntiKnockback=false,HealthAlert=true,DisasterAlert=true,Speed=false,SpeedValue=30,Fly=false,FlySpeed=45,Jump=false,Noclip=false,PlayerESP=false,MonsterESP=false,DisasterESP=false,HealthESP=true,Distance=true,AutoWord=false,AutoSave=true,Theme='Nebula',ThreatRadius=45,EmergencyRadius=24,MarkerRange=500,MarkerLimit=24,ReactionMs=80,HealthThreshold=35,ProtectSafeBase=true,NukeBunkerPriority=true,SafeBaseRadius=18,LandingMargin=12,PredictionTime=0.6}
local cfg={}
for k,v in pairs(defaults) do cfg[k]=v end
local limits={SpeedValue={16,80},FlySpeed={20,100},ThreatRadius={25,100},EmergencyRadius={10,50},MarkerRange={100,800},MarkerLimit={5,30},ReactionMs={50,300},HealthThreshold={10,70},SafeBaseRadius={5,50},LandingMargin={5,40},PredictionTime={0,1.5}}
local file='SH_SYI_V2.json'
local storage=type(readfile)=='function' and type(writefile)=='function'
local UI,W,gui,cleanup
local function validNumber(n) return type(n)=='number' and n==n and math.abs(n)<math.huge end
local function log(name,err)
    local now=os.clock(); local v=S.errors[name]
    if not v then v={count=0,last=0,message=''}; S.errors[name]=v end
    v.count=v.count+1
    local message=tostring(err)
    if v.message~=message or now-v.last>10 then warn('[Script Hub / '..name..'] '..message); v.last=now; v.message=message end
end
local function guarded(name,fn,...)
    local ok,value=pcall(fn,...)
    if not ok then log(name,value) end
    return ok,value
end
local function connect(signal,fn)
    local c=signal:Connect(function(...) if S.alive then fn(...) end end)
    S.links[#S.links+1]=c; return c
end
local function setpref(k,v)
    if type(v)~=type(defaults[k]) then return false end
    if type(v)=='number' then
        if not validNumber(v) then return false end
        if limits[k] then v=math.clamp(v,limits[k][1],limits[k][2]) end
    end
    cfg[k]=v; S.dirty=true; return true
end
local function loadPrefs()
    if not storage then return end
    local ok,data=pcall(function() return HS:JSONDecode(readfile(file)) end)
    if not ok or type(data)~='table' then return end
    for k,v in pairs(data) do if defaults[k]~=nil then setpref(k,v) end end
    -- Active movement/input features always require a fresh user choice.
    for _,k in ipairs({'EmergencyTP','AutoEscape','AntiKnockback','Speed','Fly','Jump','Noclip','AutoWord'}) do cfg[k]=false end
    S.dirty=false
end
local function save(force)
    if not storage or (not cfg.AutoSave and not force) or (not S.dirty and not force) then return end
    local ok=guarded('Preferences',function() writefile(file,HS:JSONEncode(cfg)) end)
    if ok then S.dirty=false end
end
loadPrefs()
local function notify(title,message)
    if UI then guarded('Notification',function() UI:Notify({Title=title,Message=tostring(message),Duration=4}) end) end
end
local function char()
    local ch=me.Character
    if not ch then return nil,nil,nil end
    return ch,ch:FindFirstChildOfClass('Humanoid'),ch:FindFirstChild('HumanoidRootPart')
end
local function living()
    local ch,h,r=char(); if h and r and h.Health>0 then return ch,h,r end
end
local function create(class,parent,props)
    local obj=Instance.new(class)
    for k,v in pairs(props or {}) do obj[k]=v end
    obj.Parent=parent; return obj
end
local function normalized(x) return tostring(x or ''):lower():gsub('[^%w]','') end
-- A bounded scheduler prevents one yielding or failing module from blocking others.
local function job(name,interval,fn)
    S.jobs[#S.jobs+1]={name=name,interval=interval,fn=fn,nextAt=0,busy=false,runs=0,failures=0}
end
local function runJobs()
    local now=os.clock()
    for _,j in ipairs(S.jobs) do
        if not j.busy and now>=j.nextAt then
            local current=j
            current.busy=true; current.nextAt=now+current.interval()
            task.spawn(function()
                if S.alive then
                    local start=os.clock(); local ok=guarded(current.name,current.fn)
                    current.runs=current.runs+1; current.lastMs=(os.clock()-start)*1000
                    if not ok then current.failures=current.failures+1; current.nextAt=os.clock()+math.min(2,0.1*current.failures) else current.failures=0 end
                end
                current.busy=false
            end)
        end
    end
end
-- HAZARD INDEX: event driven, bounded startup scan, model deduplication.
-- Safe-zone detection uses explicit names or attributes, not arbitrary "base" names.
-- Names are conservative candidates; the actual map is not available in this environment.
local safeNames={nukebase=true,basenuke=true,nukesafezone=true,nukeshelter=true,nukebunker=true,safezone=true,safearea=true}
local zoneParts={}
local bunkerZones={}
local manualBase=nil
local bunkerNames={nukebase=true,basenuke=true,nukesafezone=true,nukeshelter=true,nukebunker=true,bunker=true,bunkernuke=true,nuclearbunker=true,nuclearshelter=true,bombshelter=true,falloutshelter=true}
local function bunkerIdentity(o)
    if not o then return false end
    return bunkerNames[normalized(o.Name)]==true or o:GetAttribute('IsNukeBunker')==true or o:GetAttribute('NukeShelter')==true
end
local function bunkerAncestor(o)
    while o and o~=workspace do
        if bunkerIdentity(o) then return o end
        o=o.Parent
    end
end
local function safeIdentity(o)
    if not o then return false end
    return o:GetAttribute('IsSafeZone')==true or o:GetAttribute('SafeZone')==true or safeNames[normalized(o.Name)]==true or bunkerIdentity(o)
end
local function safeAncestor(o)
    while o and o~=workspace do
        if safeIdentity(o) then return o end
        o=o.Parent
    end
end
local function indexZone(o)
    -- Only explicit parts can serve as volume markers. Models are checked via floor ancestry.
    if o:IsA('BasePart') and safeIdentity(o) then zoneParts[o]=true end
    if (o:IsA('BasePart') or o:IsA('Model') or o:IsA('Folder')) and bunkerIdentity(o) then bunkerZones[o]=true end
end
-- Public event names are aliases, not verified internal Roblox instance names.
local eventNames={
    Monster={'shark','zombie','monster','dinosaur','godzilla','trex','worm','kingkong','whale','spider','snake','wolf','octopus','lion','bear','crocodile','mosquito','bees','jellyfish','dragon','giant','devil','robot','ninja','ogre','animatronic','nextbot','mummy','skeleton','slime','pirate','sirenhead','skinwalker','werewolf','herobrine','reaper','slenderman','clown','scp096','seek','mahoraga','kaiju','finalboss','alien'},
    Disaster={'tsunami','tidalwave','tornado','meteor','meteorshower','blackhole','lava','flood','flashflood','volcano','supernova','lightning','nuke','nuclearstrike','fallout','apocalypse','antimatter','earthquake','titanic','satellite','acidrain','acid','epidemic','rumbling','wildfire','fire','zone','storm','thunderstorm','blizzard','sandstorm','sandshower','hail','heatwave','airstrike','fireball','bomb','missile','rocket','explosion','laserbeam','radiation','shockwave'}
}
local eventIndex={}
for kind,names in pairs(eventNames) do for _,name in ipairs(names) do eventIndex[name]=kind end end
local aliases={nuclearbomb='nuke',nukestrike='nuke',nuclearexplosion='nuke',bombanuclear='nuke',maremoto='tsunami',terremoto='earthquake',inundacion='flood',volcan='volcano',agujeronegro='blackhole',lluviaacida='acidrain',tormenta='storm',tiburon='shark',dinosaurio='dinosaur',meteorito='meteor',incendio='fire',apocalipsis='apocalypse'}
local function namedEvent(value)
    local n=normalized(value)
    if eventIndex[n] then return eventIndex[n],n end
    n=n:gsub('%d+$','')
    n=aliases[n] or n
    if eventIndex[n] then return eventIndex[n],n end
    -- Match known wrappers without treating arbitrary scenery as a hazard.
    for _,suffix in ipairs({'projectile','hazard','hitbox','damagezone','wave','model','npc','effect','event','mastered','attack','part'}) do
        if #n>#suffix and n:sub(-#suffix)==suffix then
            local k=n:sub(1,#n-#suffix); if eventIndex[k] then return eventIndex[k],k end
        end
    end
    for _,prefix in ipairs({'mastered','disaster','hazard','event','active','spawned'}) do
        if n:sub(1,#prefix)==prefix then local k=n:sub(#prefix+1); if eventIndex[k] then return eventIndex[k],k end end
    end
end
local function classify(o)
    if not (o:IsA('Model') or o:IsA('BasePart')) then return end
    if safeAncestor(o) then return end
    local ancestor=o
    while ancestor and ancestor~=workspace do
        if ancestor:IsA('Model') and P:GetPlayerFromCharacter(ancestor) then return end
        ancestor=ancestor.Parent
    end
    if o:GetAttribute('Active')==false or o:GetAttribute('IsHazard')==false then return end
    local name=normalized(o.Name)
    if name:find('warning',1,true) or name:find('spawner',1,true) or name:find('safe',1,true) or name:find('bunker',1,true) or name:find('shelter',1,true) or name:find('base',1,true) or name:find('preview',1,true) or name:find('template',1,true) then return end
    for _,key in ipairs({'HazardType','DisasterType','EventName','HazardName'}) do
        local value=o:GetAttribute(key)
        if type(value)=='string' then local kind,event=namedEvent(value); if kind then return kind,event end end
    end
    if o:GetAttribute('IsHazard')==true or o:GetAttribute('IsDisaster')==true then return 'Disaster',name end
    local kind,event=namedEvent(o.Name)
    if kind then return kind,event end
    for _,key in ipairs({'tsunami','tornado','meteor','blackhole','volcano','supernova','earthquake','dinosaur','godzilla','zombie','shark','acidrain','nuclearstrike','flashflood','sandstorm'}) do
        if name:find(key,1,true) then return eventIndex[key],key end
    end
end
local function partOf(o)
    if o:IsA('BasePart') then return o end
    if o:IsA('Model') then return o:FindFirstChild('HumanoidRootPart') or o.PrimaryPart or o:FindFirstChildWhichIsA('BasePart',true) end
end
local function register(o)
    indexZone(o)
    local kind,event=classify(o); if not kind then S.hazards[o]=nil; return end
    local parent=o.Parent
    while parent and parent~=workspace do
        if classify(parent) then S.hazards[o]=nil; return end
        parent=parent.Parent
    end
    local e=S.hazards[o]
    if e and e.kind==kind and e.event==event then return end
    S.hazards[o]={kind=kind,event=event,part=nil,cf=nil,size=nil,updated=0}
end
local function refreshBounds(o,e,now)
    if e.cf and now-e.updated<0.12 and e.part and e.part.Parent then return true end
    local part=partOf(o); if not part or not part:IsA('BasePart') then return false end
    e.part=part
    if o:IsA('Model') then
        local ok,cf,size=pcall(function() return o:GetBoundingBox() end)
        if ok then e.cf,e.size=cf,size else e.cf,e.size=part.CFrame,part.Size end
    else e.cf,e.size=part.CFrame,part.Size end
    e.updated=now; return true
end
local function edgeDistance(point,cf,size)
    local p=cf:PointToObjectSpace(point); local half=size*0.5
    local x=math.max(math.abs(p.X)-half.X,0)
    local y=math.max(math.abs(p.Y)-half.Y,0)
    local z=math.max(math.abs(p.Z)-half.Z,0)
    return math.sqrt(x*x+y*y+z*z)
end
local function snapshot()
    local now=os.clock(); local result={}
    for o,e in pairs(S.hazards) do
        if not o:IsDescendantOf(workspace) or not classify(o) then S.hazards[o]=nil
        elseif refreshBounds(o,e,now) then result[#result+1]={object=o,kind=e.kind,event=e.event,part=e.part,cf=e.cf,size=e.size,velocity=e.part.AssemblyLinearVelocity} end
    end
    local counts,summary={},{}
    for _,e in ipairs(result) do local k=e.event or e.object.Name; counts[k]=(counts[k] or 0)+1 end
    for k,n in pairs(counts) do summary[#summary+1]=k..' ('..n..')' end
    table.sort(summary); S.stats.eventSummary=table.concat(summary,', ')
    S.stats.hazards=#result; return result
end
local function nearest(point,list)
    local best,dist=nil,math.huge
    for _,e in ipairs(list) do
        local d=edgeDistance(point,e.cf,e.size)
        if d<dist then best,dist=e,d end
    end
    return best,dist
end
local scanSerial=0
local scanning=false
local function scanHazards()
    if scanning then return end
    scanning=true; scanSerial=scanSerial+1; local serial=scanSerial
    task.spawn(function()
        for i,o in ipairs(workspace:GetDescendants()) do
            if not S.alive or serial~=scanSerial then scanning=false; return end
            if o.Parent then guarded('Hazard index',register,o) end
            if i%250==0 then task.wait() end
        end
        scanning=false
    end)
end
-- SURVIVAL: single owner for automatic movement, no competing jobs.
local escape={mode='IDLE',lastHealth=nil,damage=0,damageAt=0,lastTP=-math.huge,lastWalk=0,lock=0,origin=nil,originUntil=0,moving=false,points={},lastPoint=0,reason='Waiting'}
local function stopWalk()
    local _,h,r=char()
    if escape.moving and h and r then h:MoveTo(r.Position); h:Move(Vector3.zero,false) end
    escape.moving=false
end
local function rayParams()
    local p=RaycastParams.new(); p.FilterType=Enum.RaycastFilterType.Exclude
    p.FilterDescendantsInstances=me.Character and {me.Character} or {}; return p
end
-- Check the floor and explicit safe-volume markers; do not treat a nearby base as protection.
local function insideBase(pos,params)
    if not cfg.ProtectSafeBase then return nil end
    if manualBase then
        if manualBase.floor and not manualBase.floor:IsDescendantOf(workspace) then manualBase=nil
        else
            local center=manualBase.floor and manualBase.floor.CFrame:PointToWorldSpace(manualBase.localCenter) or manualBase.center
            local delta=pos-center
            if math.abs(delta.Y)<=7 and Vector3.new(delta.X,0,delta.Z).Magnitude<=cfg.SafeBaseRadius then
                return 'Manual Nuke base'
            end
        end
    end
    local hit=workspace:Raycast(pos+Vector3.new(0,0.5,0),Vector3.new(0,-9,0),params)
    if hit then
        local zone=safeAncestor(hit.Instance)
        if zone then return zone.Name end
    end
    for o in pairs(zoneParts) do
        if not o:IsDescendantOf(workspace) or not safeIdentity(o) then zoneParts[o]=nil
        else
            local p=o.CFrame:PointToObjectSpace(pos); local h=o.Size*0.5
            if math.abs(p.X)<=h.X and math.abs(p.Z)<=h.Z and math.abs(p.Y)<=h.Y then return o.Name end
        end
    end
end
local function markBase()
    local _,_,r=living(); if not r then return false,'Character unavailable' end
    local hit=workspace:Raycast(r.Position,Vector3.new(0,-9,0),rayParams())
    if not hit or hit.Material==Enum.Material.Water or hit.Normal.Y<0.65 then return false,'Stand on the protected floor first' end
    if not hit.Instance:IsA('BasePart') or not hit.Instance.CanCollide then return false,'No solid base floor' end
    manualBase={center=r.Position,floor=hit.Instance,localCenter=hit.Instance.CFrame:PointToObjectSpace(r.Position)}
    return true,'Nuke base marked for this session'
end
local function groundAt(pos,params)
    local hit=workspace:Raycast(pos+Vector3.new(0,10,0),Vector3.new(0,-40,0),params)
    if not hit or hit.Material==Enum.Material.Water or hit.Normal.Y<0.65 then return end
    if hit.Instance:IsA('BasePart') and not hit.Instance.CanCollide then return end
    local o=hit.Instance
    while o and o~=workspace do if classify(o) then return end; o=o.Parent end
    local target=hit.Position+Vector3.new(0,3.5,0)
    if workspace:Raycast(target,Vector3.new(0,3.5,0),params) then return end
    -- Verify support under the landing footprint, not only the center point.
    for _,off in ipairs({Vector3.new(2,0,0),Vector3.new(-2,0,0),Vector3.new(0,0,2),Vector3.new(0,0,-2)}) do
        local support=workspace:Raycast(target+off,Vector3.new(0,-7,0),params)
        if not support or support.Material==Enum.Material.Water or support.Normal.Y<0.65 then return end
        if support.Instance:IsA('BasePart') and not support.Instance.CanCollide then return end
        if math.abs(support.Position.Y-hit.Position.Y)>2.5 or classify(support.Instance) then return end
        if workspace:Raycast(target+off,Vector3.new(0,3,0),params) then return end
    end
    return target
end
local function forbidden(p,now)
    return cfg.AntiReturn and escape.origin and now<escape.originUntil and (p-escape.origin).Magnitude<35
end
local function awayFrom(pos,threat)
    local d=threat and pos-threat.cf.Position or Vector3.new(1,0,0)
    d=Vector3.new(d.X,0,d.Z); return d.Magnitude>0.1 and d.Unit or Vector3.new(1,0,0)
end
local function rotated(d,degrees)
    local a=math.rad(degrees); local c,s=math.cos(a),math.sin(a)
    return Vector3.new(d.X*c-d.Z*s,0,d.X*s+d.Z*c)
end
-- Conservative prediction: compare the current and a short extrapolation of each hazard.
local function projectedClearance(point,list)
    local best=math.huge
    for _,e in ipairs(list) do
        local d=edgeDistance(point,e.cf,e.size)
        local v=e.velocity
        if v and v.Magnitude>0.1 and v.Magnitude<350 and cfg.PredictionTime>0 then
            d=math.min(d,edgeDistance(point,e.cf+v*cfg.PredictionTime,e.size),edgeDistance(point,e.cf+v*(cfg.PredictionTime*0.5),e.size))
        end
        best=math.min(best,d)
    end
    return best
end
local function safeTarget(origin,list,walking)
    local now=os.clock(); local threat=nearest(origin,list); local away=awayFrom(origin,threat)
    local params=rayParams(); local best,score=nil,-math.huge
    local current=projectedClearance(origin,list)
    local evaluated=0
    local function evaluate(p)
        if forbidden(p,now) then return end
        local ground=groundAt(p,params); if not ground or forbidden(ground,now) then return end
        local d=(ground-origin).Magnitude
        if d<5 or d>160 then return end
        evaluated=evaluated+1
        local shelter=insideBase(ground,params)
        local danger=projectedClearance(ground,list)
        if walking then
            if not shelter and danger<current+2 then return end
            if workspace:Raycast(origin,Vector3.new(ground.X-origin.X,0,ground.Z-origin.Z),params) then return end
        elseif not shelter and danger<cfg.ThreatRadius+cfg.LandingMargin then return end
        local value=math.min(danger,300)-d*0.45+(shelter and 350 or 0)-math.abs(ground.Y-origin.Y)*0.25
        if value>score then best,score=ground,value end
    end
    -- Compare all search rings rather than accepting the first merely usable spot.
    for _,radius in ipairs(walking and {12,18} or {30,45,75,110,140}) do
        for _,a in ipairs({0,35,-35,70,-70,120,-120,180}) do evaluate(origin+rotated(away,a)*radius) end
    end
    if not walking then
        for _,p in ipairs(escape.points) do evaluate(p) end
        if manualBase then
            local center=manualBase.floor and manualBase.floor.Parent and manualBase.floor.CFrame:PointToWorldSpace(manualBase.localCenter) or manualBase.center
            evaluate(center)
        end
    end
    S.stats.landingCandidates=evaluated
    return best
end
-- Nuke routing does not depend on the ordinary nearby-threat radius.
local function nukeActive(list)
    for _,e in ipairs(list) do
        if e.event=='nuke' or e.event=='nuclearstrike' then return true end
    end
    return false
end
local function manualCenter()
    if not manualBase or not manualBase.floor or not manualBase.floor:IsDescendantOf(workspace) then return nil end
    return manualBase.floor.CFrame:PointToWorldSpace(manualBase.localCenter)
end
local function bunkerAt(pos,params)
    local center=manualCenter()
    if center then
        local d=pos-center
        if math.abs(d.Y)<=5 and Vector3.new(d.X,0,d.Z).Magnitude<=math.min(cfg.SafeBaseRadius,12) then
            local hit=workspace:Raycast(pos,Vector3.new(0,-7,0),params)
            if hit and hit.Instance==manualBase.floor then return 'Marked Nuke bunker' end
        end
    end
    local hit=workspace:Raycast(pos+Vector3.new(0,0.3,0),Vector3.new(0,-7,0),params)
    if hit then
        local name=normalized(hit.Instance.Name)
        local z=bunkerAncestor(hit.Instance)
        if z and not name:find('roof',1,true) and not name:find('ceiling',1,true) and not name:find('techo',1,true) then return z.Name end
    end
    for z in pairs(bunkerZones) do
        if not z:IsDescendantOf(workspace) or not bunkerIdentity(z) then bunkerZones[z]=nil
        elseif z:IsA('BasePart') and not z.CanCollide then
            local p=z.CFrame:PointToObjectSpace(pos); local h=z.Size*0.5
            if math.abs(p.X)<=h.X and math.abs(p.Y)<=h.Y and math.abs(p.Z)<=h.Z then return z.Name end
        end
    end
end
local function bunkerTarget(origin,list)
    local params=rayParams(); local best,bestScore=nil,-math.huge
    local function evaluate(pos)
        -- Cast down from character height, not from above the bunker roof.
        local hit=workspace:Raycast(pos+Vector3.new(0,0.4,0),Vector3.new(0,-8,0),params)
        if not hit or hit.Normal.Y<0.65 or hit.Material==Enum.Material.Water then return end
        if hit.Instance:IsA('BasePart') and not hit.Instance.CanCollide then return end
        local target=hit.Position+Vector3.new(0,3.2,0)
        if not bunkerAt(target,params) then return end
        if workspace:Raycast(target,Vector3.new(0,2.2,0),params) then return end
        for _,off in ipairs({Vector3.new(1,0,0),Vector3.new(-1,0,0),Vector3.new(0,0,1),Vector3.new(0,0,-1)}) do
            local support=workspace:Raycast(target+off,Vector3.new(0,-6,0),params)
            if not support or support.Material==Enum.Material.Water or support.Normal.Y<0.65 or math.abs(support.Position.Y-hit.Position.Y)>1.5 then return end
            if support.Instance:IsA('BasePart') and not support.Instance.CanCollide then return end
            if workspace:Raycast(target,off,params) then return end
        end
        local other={}
        for _,e in ipairs(list) do if e.event~='nuke' and e.event~='nuclearstrike' then other[#other+1]=e end end
        local clearance=projectedClearance(target,other)
        if clearance<cfg.LandingMargin then return end
        local score=math.min(clearance,100)*0.2-(target-origin).Magnitude
        if score>bestScore then best,bestScore=target,score end
    end
    local center=manualCenter()
    if center then evaluate(center); if best then return best end end
    local checked=0
    local function inspect(p)
        if not p:IsA('BasePart') or not p.CanCollide or checked>=160 then return end
        checked=checked+1
        -- Sample top surfaces only on reasonably horizontal floor candidates.
        if p.CFrame.UpVector.Y<0.65 or p.Size.X<3 or p.Size.Z<3 then return end
        for _,x in ipairs({0,-0.25,0.25}) do
            for _,z in ipairs({0,-0.25,0.25}) do
                evaluate(p.CFrame:PointToWorldSpace(Vector3.new(p.Size.X*x,p.Size.Y/2,p.Size.Z*z))+Vector3.new(0,3.2,0))
            end
        end
    end
    for z in pairs(bunkerZones) do
        if not z:IsDescendantOf(workspace) or not bunkerIdentity(z) then bunkerZones[z]=nil
        elseif z:IsA('BasePart') then
            if z.CanCollide then inspect(z) else evaluate(z.Position) end
        else
            for _,p in ipairs(z:GetDescendants()) do
                if checked>=160 then break end
                local n=normalized(p.Name)
                if n:find('floor',1,true) or n:find('ground',1,true) or n:find('suelo',1,true) then inspect(p) end
            end
        end
    end
    return best
end
local function teleportSafe(list,preferBunker)
    local _,h,r=living(); if not r then return false end
    local now=os.clock()
    local shelter=preferBunker and bunkerAt(r.Position,rayParams()) or (not preferBunker and insideBase(r.Position,rayParams()))
    if shelter then stopWalk(); escape.mode='SAFE BASE'; escape.reason='Stay inside: '..shelter; return false end
    if now-escape.lastTP<1.2 or now<escape.lock then return false end
    if cfg.Fly then escape.reason='Flight active; teleport paused'; return false end
    stopWalk(); escape.mode='SEARCHING'; escape.lastTP=now
    list=list or snapshot()
    local target
    if preferBunker then target=bunkerTarget(r.Position,list) else target=safeTarget(r.Position,list,false) end
    if not target then escape.mode='RECOVERY'; escape.reason=preferBunker and 'NUKE: bunker not validated; mark interior' or 'No validated landing'; escape.lock=now+0.8; return false end
    -- Recheck state and destination just before moving.
    local _,currentH,currentR=living()
    if currentR~=r or currentH~=h then return false end
    if preferBunker and bunkerAt(r.Position,rayParams()) or not preferBunker and insideBase(r.Position,rayParams()) then return false end
    local fresh=snapshot()
    if preferBunker and (not nukeActive(fresh) or not bunkerAt(target,rayParams())) then
        escape.mode='RECOVERY'; escape.reason='Nuke or bunker no longer confirmed'; escape.lock=now+0.5; return false
    end
    if not preferBunker and not insideBase(target,rayParams()) and projectedClearance(target,fresh)<cfg.ThreatRadius+cfg.LandingMargin then
        escape.mode='RECOVERY'; escape.reason='Landing became unsafe'; escape.lock=now+0.5; return false
    end
    escape.origin=r.Position; escape.originUntil=now+10; escape.lock=now+1.6
    escape.mode='RECOVERY'; escape.reason=preferBunker and 'NUKE: bunker teleport requested' or 'Teleport requested'; escape.damage=0
    r.AssemblyLinearVelocity=Vector3.zero; r.AssemblyAngularVelocity=Vector3.zero
    r.CFrame=CFrame.new(target)*r.CFrame.Rotation
    local gen=S.generation
    task.delay(0.35,function()
        if not S.alive or gen~=S.generation then return end
        local _,_,current=char()
        if current~=r then return end
        if (r.Position-target).Magnitude<12 and (not preferBunker or bunkerAt(r.Position,rayParams())) then escape.reason=preferBunker and 'NUKE: bunker arrival confirmed locally' or 'Position confirmed locally'
        else escape.reason='Position not confirmed; waiting'; escape.lock=math.max(escape.lock,os.clock()+2) end
    end)
    return true
end
local latest={}
local function survivalTick()
    local _,h,r=living(); if not r then stopWalk(); escape.lastHealth=nil; escape.mode='WAITING'; S.stats.shelter=nil; return end
    local now=os.clock(); latest=snapshot()
    local threat,danger=nearest(r.Position,latest); S.stats.danger=danger; S.stats.threat=threat and threat.object.Name or 'None'
    local hp=h.Health/math.max(h.MaxHealth,1); S.stats.hp=math.floor(hp*100)
    local damage=escape.lastHealth and math.max(0,escape.lastHealth-h.Health) or 0; escape.lastHealth=h.Health
    if now-escape.damageAt>0.5 then escape.damage=0 end
    if damage>0 then escape.damage=escape.damage+damage; escape.damageAt=now end
    local nuclear=cfg.NukeBunkerPriority and nukeActive(latest)
    S.stats.nuke=nuclear
    local shelter
    if nuclear then shelter=bunkerAt(r.Position,rayParams()) else shelter=insideBase(r.Position,rayParams()) end
    S.stats.shelter=shelter
    if shelter then
        stopWalk(); escape.mode='SAFE BASE'; escape.reason='Protected zone: '..shelter
        escape.damage=0; escape.damageAt=now; return
    end
    if now<escape.lock then stopWalk(); return end
    if nuclear and cfg.EmergencyTP and not cfg.Fly then
        stopWalk()
        teleportSafe(latest,true)
        return -- Never select a random outdoor destination during a Nuke.
    end
    local predicted=projectedClearance(r.Position,latest); S.stats.predicted=predicted
    -- Damage alone does not trigger a blind teleport without a recognized nearby threat.
    if cfg.EmergencyTP and not cfg.Fly and threat and (predicted<cfg.EmergencyRadius or (escape.damage>=h.MaxHealth*0.15 and danger<cfg.ThreatRadius+20) or (hp<0.3 and danger<55)) then
        if teleportSafe(latest) then return end
    end
    if cfg.AutoEscape and not cfg.Fly and threat and predicted<cfg.ThreatRadius then
        if now-escape.lastWalk>=0.25 then
            escape.lastWalk=now; local target=safeTarget(r.Position,latest,true)
            if target then h:MoveTo(target); escape.moving=true; escape.mode='ESCAPING'; escape.reason='Moving away from hazard'
            else stopWalk(); escape.mode='IDLE'; escape.reason='Escape path blocked' end
        end
    else
        stopWalk(); escape.mode='IDLE'; escape.reason=(cfg.EmergencyTP or cfg.AutoEscape) and 'Monitoring' or 'Protection off'
        if cfg.EmergencyTP and danger>cfg.ThreatRadius+20 and h.FloorMaterial~=Enum.Material.Air and now-escape.lastPoint>1.5 then
            local p=groundAt(r.Position,rayParams())
            if p and not forbidden(p,now) then escape.lastPoint=now; escape.points[#escape.points+1]=p; if #escape.points>10 then table.remove(escape.points,1) end end
        end
    end
    if cfg.AntiKnockback and not cfg.Fly and escape.mode=='IDLE' then
        local v=r.AssemblyLinearVelocity; local f=Vector3.new(v.X,0,v.Z); local limit=math.max(h.WalkSpeed*2,55)
        if f.Magnitude>limit then local reduced=f.Unit*limit; r.AssemblyLinearVelocity=Vector3.new(reduced.X,v.Y,reduced.Z) end
    end
end
-- MOVEMENT: track the specific instances we own, restore on disable/respawn.
local speedHum,originalSpeed,lastApplied
local collision={}
local function restoreSpeed()
    if speedHum and speedHum.Parent and speedHum.WalkSpeed==lastApplied then speedHum.WalkSpeed=originalSpeed end
    speedHum,originalSpeed,lastApplied=nil,nil,nil
end
local function speedTick()
    local _,h=living(); if not cfg.Speed or not h then restoreSpeed(); return end
    if h~=speedHum then restoreSpeed(); speedHum=h; originalSpeed=h.WalkSpeed end
    if h.WalkSpeed~=cfg.SpeedValue then h.WalkSpeed=cfg.SpeedValue end
    lastApplied=cfg.SpeedValue
end
local function restoreCollision()
    for p,v in pairs(collision) do if p.Parent then p.CanCollide=v end; collision[p]=nil end
end
local function collisionTick()
    local ch=living(); if not cfg.Noclip or not ch then restoreCollision(); return end
    for _,p in ipairs(ch:GetDescendants()) do if p:IsA('BasePart') then if collision[p]==nil then collision[p]=p.CanCollide end; p.CanCollide=false end end
    for p in pairs(collision) do if not p:IsDescendantOf(ch) then collision[p]=nil end end
end
local fly={attachment=nil,velocity=nil,pad=nil,held={},vertical=0}
local function stopFly()
    if fly.velocity then fly.velocity:Destroy(); fly.velocity=nil end
    if fly.attachment then fly.attachment:Destroy(); fly.attachment=nil end
    if fly.pad then fly.pad.Visible=false end
    fly.held={}; fly.vertical=0
end
local function flyTick()
    local _,h,r=living()
    if not cfg.Fly or not r or os.clock()<escape.lock then stopFly(); return end
    stopWalk()
    if not fly.attachment or fly.attachment.Parent~=r or not fly.velocity or fly.velocity.Parent~=r then
        stopFly(); fly.attachment=create('Attachment',r,{Name='SH_SYI_FlyAttachment'})
        fly.velocity=create('LinearVelocity',r,{Name='SH_SYI_FlyVelocity',Attachment0=fly.attachment,RelativeTo=Enum.ActuatorRelativeTo.World,MaxForce=math.huge,VectorVelocity=Vector3.zero})
    end
    if fly.pad then fly.pad.Visible=I.TouchEnabled end
    local y=0
    for _,value in pairs(fly.held) do y=y+value end
    if not I:GetFocusedTextBox() then
        if I:IsKeyDown(Enum.KeyCode.Space) then y=1 elseif I:IsKeyDown(Enum.KeyCode.LeftControl) then y=-1 end
    end
    local d=h.MoveDirection+Vector3.new(0,math.clamp(y,-1,1),0)
    fly.velocity.VectorVelocity=(d.Magnitude>1 and d.Unit or d)*cfg.FlySpeed
end
-- VISUALS: rank candidates by range and use a bounded number of instances.
local function removeMarker(o)
    local m=S.markers[o]; if not m then return end
    m.h:Destroy(); m.b:Destroy(); S.markers[o]=nil
end
local function clearMarkers() for o in pairs(S.markers) do removeMarker(o) end end
local function updateMarker(e)
    local m=S.markers[e.o]
    if m and (not m.h.Parent or not m.b.Parent or m.part~=e.part) then removeMarker(e.o); m=nil end
    if not m then
        local color=colors[e.kind]
        local h=create('Highlight',gui,{Adornee=e.o,FillTransparency=1,OutlineColor=color,OutlineTransparency=0.1,DepthMode=Enum.HighlightDepthMode.AlwaysOnTop})
        local b=create('BillboardGui',gui,{Adornee=e.part,Size=UDim2.fromOffset(150,44),StudsOffsetWorldSpace=Vector3.new(0,3,0),AlwaysOnTop=true,MaxDistance=cfg.MarkerRange})
        local l=create('TextLabel',b,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,TextColor3=color,TextStrokeTransparency=0.25,TextSize=12,TextWrapped=true,Font=Enum.Font.GothamMedium})
        m={h=h,b=b,l=l,part=e.part}; S.markers[e.o]=m
    end
    local label=e.name or e.o.Name
    if cfg.Distance then label=label..'\n'..math.floor(e.d)..' studs' end
    if cfg.HealthESP and e.o:IsA('Model') then local h=e.o:FindFirstChildOfClass('Humanoid'); if h then label=label..' | HP '..math.floor(h.Health) end end
    m.b.MaxDistance=cfg.MarkerRange; m.l.Text=label
end
local function espTick()
    local _,_,r=living(); if not r then clearMarkers(); return end
    if not (cfg.PlayerESP or cfg.MonsterESP or cfg.DisasterESP) then clearMarkers(); return end
    local candidates={}
    local function add(o,p,kind,d,name) if p and d<=cfg.MarkerRange then candidates[#candidates+1]={o=o,part=p,kind=kind,d=d,name=name} end end
    if cfg.PlayerESP then for _,pl in ipairs(P:GetPlayers()) do if pl~=me and pl.Character then local part=partOf(pl.Character); if part then add(pl.Character,part,'Player',(part.Position-r.Position).Magnitude,pl.DisplayName) end end end end
    for _,e in ipairs(latest) do if e.object.Parent and e.part.Parent and ((e.kind=='Monster' and cfg.MonsterESP) or (e.kind=='Disaster' and cfg.DisasterESP)) then add(e.object,e.part,e.kind,edgeDistance(r.Position,e.cf,e.size)) end end
    table.sort(candidates,function(a,b) return a.d<b.d end)
    local desired={}
    for i=1,math.min(#candidates,math.floor(cfg.MarkerLimit)) do local e=candidates[i]; desired[e.o]=true; updateMarker(e) end
    for o in pairs(S.markers) do if not desired[o] then removeMarker(o) end end
    S.stats.markers=math.min(#candidates,math.floor(cfg.MarkerLimit))
end
-- WORD MODULE: exact button labels, explicit turn, no purchases, one attempt per turn.
local VIM; pcall(function() VIM=game:GetService('VirtualInputManager') end)
local wordState={submitted=false,busy=false,lastTurn=-math.huge,lastAttempt=-math.huge,previous=nil,status='Off',scan='Not scanned',selected='--',serial=0,pending=nil}
-- Ordinary words reported in public game guides, not paid slash commands.
-- Actual availability and effects remain subject to the game's current rules.
local attackWords={'nuke','tsunami','black_hole','meteor','supernova','apocalypse','antimatter','lava','earthquake','tornado','dinosaur','zombie'}
local freeWords={}
for _,word in ipairs(attackWords) do freeWords[word]=true end
local writeNames={write=true,writeenter=true,escribir=true,escribirenter=true}
local sendNames={send=true,sendenter=true,submit=true,submitenter=true,enviar=true,enviarenter=true}
local function ownInterface(o)
    return (gui and o:IsDescendantOf(gui)) or (W and W.Gui and o:IsDescendantOf(W.Gui))
end
local function visible(o)
    if not o or not o:IsDescendantOf(pg) then return false end
    local p=o
    while p and p~=pg do
        if p:IsA('GuiObject') and not p.Visible then return false end
        if p:IsA('ScreenGui') and not p.Enabled then return false end
        p=p.Parent
    end
    return not o:IsA('GuiObject') or (o.AbsoluteSize.X>0 and o.AbsoluteSize.Y>0)
end
local function buttonValues(b)
    local v={b.Name}; if b:IsA('TextButton') then v[#v+1]=b.Text end
    for _,o in ipairs(b:GetDescendants()) do if o:IsA('TextLabel') and visible(o) then v[#v+1]=o.Text end end
    return v
end
local function matches(b,allowed)
    local values=buttonValues(b); local matched=false
    for _,v in ipairs(values) do
        local n=normalized(v)
        for _,bad in ipairs({'robux','premium','purchase','comprar','gamepass','siguiente','next'}) do if n:find(bad,1,true) then return false end end
        if allowed[n] then matched=true end
    end
    return matched
end
local function scanGameUI()
    local turn=false; local writes,inputs,sends={},{},{}
    for _,o in ipairs(pg:GetDescendants()) do
        if not ownInterface(o) and visible(o) then
            if o:IsA('TextLabel') or o:IsA('TextButton') then
                local t=o.Text:lower()
                if t:find('your turn',1,true) or t:find('tu turno',1,true) or t:find('you are the writer',1,true) then turn=true end
            end
            if o:IsA('GuiButton') and o.Active then
                if matches(o,writeNames) then writes[#writes+1]=o end
                if matches(o,sendNames) then sends[#sends+1]=o end
            elseif o:IsA('TextBox') and o.TextEditable then inputs[#inputs+1]=o end
        end
    end
    local result={turn=turn,write=#writes==1 and writes[1] or nil,box=nil,send=nil}
    if turn then
        local pairsFound={}
        for _,box in ipairs(inputs) do
            local p=box.Parent
            for _=1,4 do
                if not p or p:IsA('ScreenGui') then break end
                local found={}
                for _,b in ipairs(sends) do if b:IsDescendantOf(p) then found[#found+1]=b end end
                if #found==1 then pairsFound[#pairsFound+1]={box,found[1]}; break elseif #found>1 then break end
                p=p.Parent
            end
        end
        if #pairsFound==1 then result.box,result.send=pairsFound[1][1],pairsFound[1][2] end
    end
    wordState.scan=string.format('Turn: %s | Write: %s | Input: %s | Send: %s',tostring(turn),tostring(result.write~=nil),tostring(result.box~=nil),tostring(result.send~=nil))
    return result
end
local function menuBlocks(point)
    if not W or W.Floating or W.Visible==false or not W.Main or not W.Main.Parent or not W.Main.Visible then return false end
    local pos=W.Main.AbsolutePosition; local sz=W.Main.AbsoluteSize
    if W.Gui and not W.Gui.IgnoreGuiInset then pos=pos+GS:GetGuiInset() end
    return point.X>=pos.X and point.X<=pos.X+sz.X and point.Y>=pos.Y and point.Y<=pos.Y+sz.Y
end
local function press(b,allowed)
    if not VIM or not visible(b) or not matches(b,allowed) then return false,'Input unavailable' end
    local point=b.AbsolutePosition+b.AbsoluteSize/2
    local screen=b:FindFirstAncestorOfClass('ScreenGui'); if screen and not screen.IgnoreGuiInset then point=point+GS:GetGuiInset() end
    if menuBlocks(point) then return false,'Move or minimize menu away from game button' end
    -- Use only one input route per attempt; do not double-submit on a fallback.
    if I.TouchEnabled then
        local ok,err=pcall(function() VIM:SendTouchEvent(7521,0,point.X,point.Y) end)
        if not ok then return false,tostring(err) end
        task.wait(0.035); local up=pcall(function() VIM:SendTouchEvent(7521,2,point.X,point.Y) end)
        return up,up and 'Touch requested' or 'Touch release failed'
    end
    local ok,err=pcall(function() VIM:SendMouseButtonEvent(point.X,point.Y,0,true,game,0) end)
    if not ok then return false,tostring(err) end
    task.wait(0.035); local up=pcall(function() VIM:SendMouseButtonEvent(point.X,point.Y,0,false,game,0) end)
    return up,up and 'Click requested' or 'Click release failed'
end
local function chooseWord()
    local _,_,r=living(); if not r then return nil end
    -- Cycle through the offensive pool, advancing only after a send request.
    -- Never substitute healing or protection words automatically.
    local nextIndex=1
    for i,w in ipairs(attackWords) do
        if w==wordState.previous then nextIndex=i%#attackWords+1; break end
    end
    local word=attackWords[nextIndex]
    if freeWords[word] and not word:find('/',1,true) then return word end
    return nil
end
local function wordTick()
    if not cfg.AutoWord then wordState.status='Off'; return end
    if wordState.busy then return end
    local state=scanGameUI(); local now=os.clock()
    if not state.turn then
        if now-wordState.lastTurn>1.5 then wordState.submitted=false; wordState.pending=nil end
        wordState.status='Waiting for your turn'; return
    end
    wordState.lastTurn=now
    if wordState.submitted then wordState.status='Submission requested; waiting'; return end
    if now-wordState.lastAttempt<1.25 then return end
    local word=chooseWord(); wordState.selected=word or '--'
    if not state.box or not state.send then
        if state.write then
            wordState.lastAttempt=now; wordState.busy=true
            local ok,msg=press(state.write,writeNames); wordState.busy=false; wordState.status=msg or tostring(ok)
        else wordState.status='Waiting for unique input controls' end
        return
    end
    local pending=wordState.pending
    local owned=pending and pending.box==state.box and pending.send==state.send and pending.word==state.box.Text
    if owned then word=pending.word else wordState.pending=nil end
    if not word or not freeWords[word] or (state.box.Text~='' and not owned) then wordState.status='Manual text preserved'; return end
    if I:GetFocusedTextBox() and I:GetFocusedTextBox()~=state.box then return end
    wordState.lastAttempt=now; wordState.busy=true
    local gen=S.generation; local serial=wordState.serial
    local ok,err=pcall(function()
        if not owned then state.box.Text=word; wordState.pending={box=state.box,send=state.send,word=word}; task.wait(0.12) end
        if not S.alive or not cfg.AutoWord or gen~=S.generation or serial~=wordState.serial then return end
        local current=scanGameUI()
        if not current.turn or current.box~=state.box or current.send~=state.send or state.box.Text~=word then wordState.status='Controls changed; review manually'; return end
        local sent,msg=press(state.send,sendNames)
        wordState.status=sent and ('Requested: '..word) or ('Word ready; '..tostring(msg))
        if sent then wordState.submitted=true; wordState.previous=word; wordState.pending=nil end
    end)
    wordState.busy=false
    if not ok then error(err) end
end
-- LIFECYCLE AND GUI
local controls,displays={},{}
local function display(section,key,title,initial)
    displays[key]={object=section:CreateTextDisplay({Title=title,Content=initial}),last=initial}
end
local function show(key,value)
    local d=displays[key]; value=tostring(value)
    if d and d.last~=value then local ok=guarded('Display '..key,function() d.object:Set(value) end); if ok then d.last=value end end
end
local function toggle(section,key,title,description)
    controls[key]=section:CreateToggle({Name=title,Tooltip=description,CurrentValue=cfg[key],Callback=function(v)
        if not S.alive then return end
        setpref(key,v==true)
        if key=='AutoSave' then save(true) end
        if key=='AutoWord' then wordState.serial=wordState.serial+1; wordState.pending=nil; if v then wordState.submitted=false end end
        if key=='AutoEscape' and not v then stopWalk() end
        if key=='Fly' and not v then stopFly() end
        if key=='Speed' and not v then restoreSpeed() end
        if key=='Noclip' and not v then restoreCollision() end
    end})
end
local function slider(section,key,title,step)
    local range=limits[key]
    controls[key]=section:CreateSlider({Name=title,Range=range,CurrentValue=cfg[key],Increment=step or 1,Callback=function(v) if S.alive then setpref(key,v) end end})
end
local function button(section,name,fn)
    section:CreateButton({Name=name,Callback=function() if S.alive then guarded(name,fn) end end})
end
local function resetCharacter()
    S.generation=S.generation+1
    guarded('Stop walking',stopWalk); guarded('Stop flight',stopFly); guarded('Restore speed',restoreSpeed); guarded('Restore collision',restoreCollision); guarded('Clear markers',clearMarkers)
    latest={}; S.stats.hp=nil; S.stats.danger=nil; S.stats.threat=nil; S.stats.shelter=nil; S.stats.predicted=nil
    escape.mode='WAITING'; escape.lastHealth=nil; escape.damage=0; escape.lock=0; escape.lastTP=-math.huge; escape.lastWalk=0; escape.origin=nil; escape.originUntil=0; escape.points={}; escape.lastPoint=0
    wordState.serial=wordState.serial+1; wordState.submitted=false; wordState.lastAttempt=-math.huge; wordState.pending=nil
end
local function stop(destroyWindow)
    if not S.alive then return end
    S.alive=false; S.generation=S.generation+1; scanSerial=scanSerial+1
    save(false)
    for _,c in ipairs(S.links) do pcall(function() c:Disconnect() end) end
    resetCharacter()
    if gui then pcall(function() gui:Destroy() end) end
    if destroyWindow~=false and W then pcall(function() W:Destroy() end) end
    if env.SH_SYI_Cleanup==cleanup then env.SH_SYI_Cleanup=nil end
end
cleanup=stop; env.SH_SYI_Cleanup=cleanup
local function build()
    local source=game:HttpGet('https://raw.githubusercontent.com/Kyotaah/lucidui/main/dist/lucidui.lua')
    local compiled,err=loadstring(source); assert(compiled,err)
    UI=compiled(); assert(type(UI)=='table' and type(UI.CreateWindow)=='function','LucidUI API not available')
    if UI.OnCleanup then UI:OnCleanup(function() stop(false) end) end
    W=UI:CreateWindow({Name='SCRIPT HUB',Theme=cfg.Theme,Width=630,Height=450,IntroEnabled=false,IntroTitle='SCRIPT HUB',IntroSubtitle='SURVIVE YOUR IDEAS | V2.4'})
    assert(W and W.Gui and W.Main,'LucidUI window failed')
    if W.Gui:IsA('ScreenGui') then W.Gui.ResetOnSpawn=false end
    if UI.SetEdgeMode then UI:SetEdgeMode('strict') end
    gui=create('ScreenGui',pg,{Name='SH_SYI_V2_Controls',ResetOnSpawn=false,DisplayOrder=125,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
    fly.pad=create('Frame',gui,{Size=UDim2.fromOffset(120,50),Position=UDim2.new(0,12,1,-145),BackgroundColor3=C(24,21,38),Visible=false})
    create('UICorner',fly.pad,{CornerRadius=UDim.new(0,12)})
    for i,item in ipairs({{'UP',1},{'DOWN',-1}}) do
        local b=create('TextButton',fly.pad,{Size=UDim2.fromOffset(54,42),Position=UDim2.fromOffset(4+(i-1)*58,4),Text=item[1],Font=Enum.Font.GothamBold,TextSize=13,TextColor3=C(255,255,255),BackgroundColor3=C(66,48,105)})
        create('UICorner',b,{CornerRadius=UDim.new(0,8)})
        local direction=item[2]
        connect(b.InputBegan,function(input) if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then fly.held[input]=direction end end)
    end
    connect(I.InputEnded,function(input) fly.held[input]=nil end)
    connect(I.JumpRequest,function() if cfg.Jump and not cfg.Fly then local _,h=living(); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end end)
    local function section(tab,name) return tab:CreateSection({Name=name}) end
    local home=W:CreateTab({Name='Home',Icon='home'})
    local overview=section(home,'ECLIPSE OBSIDIAN | V2.4')
    display(overview,'profile','Profile',me.DisplayName..' | @'..me.Name)
    display(overview,'performance','Performance','Waiting for FPS')
    display(overview,'health','Status','Waiting for character')
    local surv=W:CreateTab({Name='Survival',Icon='shield'})
    local a=section(surv,'Emergency Controller')
    toggle(a,'EmergencyTP','Emergency Teleport','Experimental local movement; server acceptance not guaranteed')
    toggle(a,'AutoEscape','Auto Escape','Walk away from nearby recognized threats')
    toggle(a,'AntiReturn','Anti Return','Avoid recently escaped location')
    toggle(a,'AntiKnockback','Anti Knockback','Experimental local velocity correction')
    slider(a,'ThreatRadius','Escape radius',5); slider(a,'EmergencyRadius','Emergency radius',2); slider(a,'ReactionMs','Analysis interval (ms)',10)
    button(a,'Safe Zone Teleport',function() local list=snapshot(); local ok=teleportSafe(list,cfg.NukeBunkerPriority and nukeActive(list)); if not ok then notify('Survival',escape.reason) end end)
    display(a,'escape','Controller','Waiting')
    local base=section(surv,'Safe Base Protection')
    toggle(base,'NukeBunkerPriority','Nuke bunker priority','During a detected Nuke, emergency teleport seeks a validated bunker, not an outdoor spot')
    toggle(base,'ProtectSafeBase','Protect safe base','Blocks automatic and manual escape teleport while inside a recognized or marked base')
    slider(base,'SafeBaseRadius','Manual base radius (studs)',1)
    slider(base,'LandingMargin','Landing safety margin',1)
    slider(base,'PredictionTime','Hazard prediction (seconds)',0.1)
    button(base,'Mark current Nuke base',function() local ok,msg=markBase(); notify('Safe Base',msg) end)
    button(base,'Clear manual base',function() manualBase=nil; notify('Safe Base','Manual marker removed') end)
    display(base,'baseState','Safe base status','Waiting')
    local b=section(surv,'Alerts')
    toggle(b,'HealthAlert','Low Health Alert','Show health warning'); slider(b,'HealthThreshold','Health threshold (%)',5)
    toggle(b,'DisasterAlert','Disaster Alert','Show nearby threat status'); display(b,'danger','Environment','Waiting'); display(b,'events','Recognized active hazards','None')
    local move=W:CreateTab({Name='Movement',Icon='person'})
    local m=section(move,'Movement controls')
    toggle(m,'Speed','Speed Boost','Experimental local speed'); slider(m,'SpeedValue','Walk Speed',1)
    toggle(m,'Fly','Fly','Touch up/down or space/control'); slider(m,'FlySpeed','Fly Speed',5)
    toggle(m,'Jump','Infinite Jump','Local jump request'); toggle(m,'Noclip','Noclip','Local collision test')
    local visual=W:CreateTab({Name='Visuals',Icon='eye'})
    local v=section(visual,'ESP')
    for _,item in ipairs({{'PlayerESP','Player ESP'},{'MonsterESP','Monster ESP'},{'DisasterESP','Disaster ESP'},{'HealthESP','Health ESP'},{'Distance','Distance Indicator'}}) do toggle(v,item[1],item[2],'Visual preference') end
    slider(v,'MarkerRange','Maximum distance',25); slider(v,'MarkerLimit','Maximum markers',1)
    for _,kind in ipairs({'Player','Monster','Disaster'}) do local k=kind; v:CreateColorPicker({Name=k..' Color',Default=colors[k],Callback=function(value) colors[k]=value; clearMarkers() end}) end
    local words=W:CreateTab({Name='Auto Word',Icon='text'})
    local w=section(words,'Word controller')
    toggle(w,'AutoWord','Automatic Words | Offensive','Cycles normal disaster words on your turn; no premium commands or purchases')
    display(w,'wordPool','Offensive words',table.concat(attackWords,', '))
    display(w,'word','Status','Off'); display(w,'wordScan','Game controls','Not scanned')
    button(w,'Scan Game Interface',function() scanGameUI(); show('wordScan',wordState.scan); print('[SH] '..wordState.scan) end)
    local settings=W:CreateTab({Name='Settings',Icon='settings'})
    local set=section(settings,'Interface')
    toggle(set,'AutoSave','Auto Save','Save local preferences when supported')
    for _,theme in ipairs({'Nebula','Dark','Midnight','Dracula','Tokyo Night'}) do local t=theme; button(set,'Theme: '..t,function() W:SetTheme(t); setpref('Theme',t) end) end
    button(set,'Save preferences',function() save(true); notify('Preferences',storage and 'Save requested' or 'Storage unsupported') end)
    button(set,'Center Menu',function() W:Center() end)
    button(set,'Minimize Menu',function() W:SetMinimized(true) end)
    button(set,'Unload Script Hub',function() stop(true) end)
    local diag=W:CreateTab({Name='Diagnostics',Icon='activity'})
    local d=section(diag,'Runtime')
    display(d,'diagnostics','Modules','Starting'); display(d,'errors','Last errors','None')
    button(d,'Rescan Hazards',scanHazards)
    button(d,'Print Diagnostics',function() for _,j in ipairs(S.jobs) do print(j.name,j.runs,j.failures,j.lastMs) end; for k,e in pairs(S.errors) do print(k,e.count,e.message) end end)
    button(d,'Clear Error Log',function() S.errors={} end)
    local lastAlert,lastAlertAt='',0
    local function renderStatus()
        local _,h,r=living(); local hp=S.stats.hp or 0; local distance=S.stats.danger or math.huge
        show('health',r and string.format('Health: %d%% | WalkSpeed: %.1f',hp,h.WalkSpeed) or 'Waiting for character')
        show('escape',escape.mode..' | '..escape.reason)
        show('baseState',(S.stats.shelter and ('INSIDE: '..S.stats.shelter..' | Escape blocked') or 'Outside recognized base')..' | Nuke: '..(S.stats.nuke and 'YES' or 'NO')..' | Manual mark: '..(manualBase and 'YES' or 'NO')..' | Landing candidates: '..tostring(S.stats.landingCandidates or 0))
        local alert='Monitoring'; if S.stats.shelter then alert='Inside safe base' elseif cfg.HealthAlert and hp<cfg.HealthThreshold and r then alert='LOW HEALTH: '..hp..'%' elseif cfg.DisasterAlert and distance<100 then alert='DANGER: '..tostring(S.stats.threat)..' | '..math.floor(distance)..' studs' end
        show('danger',alert)
        show('events',S.stats.eventSummary and S.stats.eventSummary~='' and S.stats.eventSummary or 'None with physical bounds')
        if alert~='Monitoring' and alert~='Inside safe base' and alert~=lastAlert and os.clock()-lastAlertAt>5 then notify('Survival',alert); lastAlertAt=os.clock() end; lastAlert=alert
        show('word',wordState.status..' | Selected: '..wordState.selected); show('wordScan',wordState.scan)
        local lines={string.format('Hazards: %d | Markers: %d',S.stats.hazards or 0,S.stats.markers or 0),'Storage: '..tostring(storage)..' | Input: '..tostring(VIM~=nil)}
        for _,j in ipairs(S.jobs) do lines[#lines+1]=string.format('%s: %d runs / %d failures',j.name,j.runs,j.failures) end
        show('diagnostics',table.concat(lines,'\n'))
        local errs={}; for k,e in pairs(S.errors) do errs[#errs+1]=k..' ('..e.count..'): '..e.message:sub(1,120) end; table.sort(errs); show('errors',#errs>0 and table.concat(errs,'\n') or 'None')
    end
    connect(workspace.DescendantAdded,register)
    connect(workspace.DescendantRemoving,function(o) S.hazards[o]=nil; zoneParts[o]=nil; bunkerZones[o]=nil; if manualBase and manualBase.floor==o then manualBase=nil end end)
    scanHazards()
    connect(me.CharacterRemoving,resetCharacter)
    connect(me.CharacterAdded,function() escape.lastHealth=nil; escape.mode='IDLE'; escape.reason='Character ready' end)
    job('Survival',function() return cfg.ReactionMs/1000 end,survivalTick)
    job('Hazard reindex',function() return 12 end,scanHazards)
    job('Speed',function() return 0.25 end,speedTick)
    job('ESP',function() return 0.3 end,espTick)
    job('Word',function() return 0.4 end,wordTick)
    job('Status',function() return 0.65 end,renderStatus)
    job('Save',function() return 1.5 end,function() save(false) end)
    connect(R.Heartbeat,function() runJobs(); if cfg.Fly or fly.attachment then guarded('Fly',flyTick) end end)
    connect(R.Stepped,function() if cfg.Noclip or next(collision) then guarded('Collision',collisionTick) end end)
    local elapsed,frames=0,0
    connect(R.RenderStepped,function(dt) elapsed=elapsed+dt; frames=frames+1; if elapsed>=1 then show('performance',string.format('%d FPS | %s',math.floor(frames/elapsed+0.5),I.TouchEnabled and 'Touch' or 'Keyboard / mouse')); elapsed,frames=0,0 end end)
    if W.Gui then connect(W.Gui.Destroying,function() stop(false) end) end
    notify('SCRIPT HUB','Survive Your Ideas V2.4 loaded')
end
local ok,err=xpcall(build,function(e) return tostring(e) end)
if not ok then
    warn('[Script Hub startup] '..err); stop(true)
    local errorGui=create('ScreenGui',pg,{Name='SH_SYI_V2_Error',ResetOnSpawn=false,DisplayOrder=150})
    local label=create('TextButton',errorGui,{Size=UDim2.new(0.84,0,0,120),Position=UDim2.fromScale(0.08,0.35),BackgroundColor3=C(50,24,65),TextColor3=C(255,255,255),TextWrapped=true,TextSize=15,Text='SCRIPT HUB STARTUP ERROR\n'..err..'\nTap to dismiss'})
    label.Activated:Connect(function() errorGui:Destroy() end)
end
