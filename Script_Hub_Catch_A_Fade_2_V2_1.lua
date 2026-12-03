-- SCRIPT HUB | CATCH A FADE 2 | V2.1 experimental
-- Training and diagnostic additions. No new server-side privileges.
-- LucidUI MIT: https://github.com/Kyotaah/lucidui
-- Client-side prototype. Server damage/physics are not controlled by this file.
local Players = game:GetService('Players')
local RunService = game:GetService('RunService')
local UIS = game:GetService('UserInputService')
local GuiService = game:GetService('GuiService')
if not game:IsLoaded() then game.Loaded:Wait() end
local me = Players.LocalPlayer
if not me then return end
local pg = me:WaitForChild('PlayerGui', 15)
if not pg then return end
local env = type(getgenv) == 'function' and getgenv() or _G
local key = 'SH_CAF2_CLEANUP'
if type(env[key]) == 'function' then pcall(env[key]) end
local running = true
local links, markers, controls = {}, {}, {}
local UI, window, gui, status, diagnostics
local cfg = { punch=false, range=7, delay=.65, alternate=true, speed=false, walk=24, esp=false, hitbox=false, size=6, names=true, health=true, distance=true }
local stats = {sent=0, errors=0, fps=0, last='Waiting', lastError='None'}
-- Independent, local-only practice and accessibility settings.
local practice = {healthMonitor=true, lowHealth=true, healthThreshold=30,
    manualCounter=true, inputMonitor=true, showPing=true,
    visualRange=100, outlineAlpha=0.15, boxAlpha=0.75, textSize=12,
    visualColor=Color3.fromRGB(175,125,255)}
local telemetry = {manualLeft=0,manualRight=0,manualSpace=0,manualGuard=0,
    damageTaken=0,damageEvents=0,lastHealth=nil,character=nil,lastInput='None',
    started=os.clock(),lastAlert=-math.huge,low=false,ping=nil,respawns=0}
local drill = {state='idle',cueAt=0,deadline=0,results={},last=nil,falseStarts=0}
local drillDisplay, personalDisplay, inputDisplay, healthDisplay, connectionDisplay
local function drillSummary()
    local sum,best=0,math.huge
    for _,v in ipairs(drill.results) do sum=sum+v; best=math.min(best,v) end
    local n=#drill.results
    return string.format('State: %s | Last: %s\nAverage: %s | Best: %s | Trials: %d\nEarly presses: %d',drill.state,drill.last and string.format('%d ms',drill.last) or '--',n>0 and string.format('%.0f ms',sum/n) or '--',n>0 and string.format('%.0f ms',best) or '--',n,drill.falseStarts)
end
local function setDrillText()
    if drillDisplay then pcall(function() drillDisplay:Set(drillSummary()) end) end
end
local function startDrill()
    drill.state='waiting'; drill.cueAt=os.clock()+1.5+math.random()*3
    drill.deadline=drill.cueAt+5; setDrillText()
end
local function respondDrill()
    local now=os.clock()
    if drill.state=='waiting' then drill.falseStarts=drill.falseStarts+1; drill.state='too early'
    elseif drill.state=='GO!' then
        local result=math.floor(math.max(0,now-drill.cueAt)*1000+.5)
        drill.last=result; table.insert(drill.results,result)
        if #drill.results>30 then table.remove(drill.results,1) end
        drill.state='complete'
    end
    setDrillText()
end
local function updateDrill()
    local now=os.clock()
    if drill.state=='waiting' and now>=drill.cueAt then
        drill.state='GO!'; drill.cueAt=now; drill.deadline=now+5; setDrillText()
    elseif drill.state=='GO!' and now>drill.deadline then
        drill.state='timed out'; setDrillText()
    end
end
local vim
pcall(function() vim = game:GetService('VirtualInputManager') end)
local speedHum, originalSpeed, lastSpeed
local mobileButtons = {left=nil,right=nil}
local lastAttempt, nextLeft = -math.huge, true
local pending, serial = nil, 0
local function connect(signal, callback)
    local c = signal:Connect(callback)
    links[#links+1] = c
    return c
end
local function setStatus(s) stats.last=tostring(s) end
local function safe(name, fn)
    local ok, err=pcall(fn)
    if not ok then
        local message=name..': '..tostring(err)
        if message~=stats.lastError then warn('[Script Hub] '..message) end
        stats.lastError=message; stats.errors=stats.errors+1
    end
    return ok
end
local function character(pl)
    local ch=pl.Character
    if not ch then return end
    local h=ch:FindFirstChildOfClass('Humanoid')
    local r=ch:FindFirstChild('HumanoidRootPart')
    if h and h.Health>0 and r and r:IsA('BasePart') then return ch,h,r end
end
local function restoreSpeed()
    if speedHum and speedHum.Parent and speedHum.WalkSpeed==lastSpeed then speedHum.WalkSpeed=originalSpeed end
    speedHum,originalSpeed,lastSpeed=nil,nil,nil
end
local function updateSpeed()
    local _,h=character(me)
    if not cfg.speed or not h then restoreSpeed(); return end
    if h~=speedHum then restoreSpeed(); speedHum=h; originalSpeed=h.WalkSpeed end
    -- Do not continuously fight a server/game correction.
    if lastSpeed and h.WalkSpeed~=lastSpeed then
        cfg.speed=false; restoreSpeed(); setStatus('Speed changed by game; stopped')
        if controls.speed then pcall(function() controls.speed:Set(false) end) end
        return
    end
    if lastSpeed~=cfg.walk then h.WalkSpeed=cfg.walk; lastSpeed=cfg.walk end
end
local function removeMarker(ch)
    local m=markers[ch]
    if not m then return end
    for _,o in pairs(m) do if typeof(o)=='Instance' then pcall(function() o:Destroy() end) end end
    markers[ch]=nil
end
local function clearMarkers()
    for ch in pairs(markers) do removeMarker(ch) end
end
local function updateVisuals()
    local _,_,r=character(me)
    if not r or not (cfg.esp or cfg.hitbox) then clearMarkers(); return end
    local seen={}
    for _,pl in ipairs(Players:GetPlayers()) do
        if pl~=me then
            local ch,h,part=character(pl)
            if ch and (part.Position-r.Position).Magnitude<=practice.visualRange then
                seen[ch]=true
                local m=markers[ch]
                if not m then
                    local highlight=Instance.new('Highlight'); highlight.Adornee=ch; highlight.DepthMode=Enum.HighlightDepthMode.Occluded; highlight.FillTransparency=.85; highlight.OutlineColor=Color3.fromRGB(175,125,255); highlight.Parent=gui
                    local billboard=Instance.new('BillboardGui'); billboard.Adornee=part; billboard.Size=UDim2.fromOffset(180,44); billboard.StudsOffset=Vector3.new(0,3,0); billboard.MaxDistance=200; billboard.AlwaysOnTop=false; billboard.Parent=gui
                    local label=Instance.new('TextLabel'); label.Size=UDim2.fromScale(1,1); label.BackgroundTransparency=1; label.TextColor3=Color3.new(1,1,1); label.TextStrokeTransparency=.25; label.Font=Enum.Font.GothamMedium; label.TextSize=12; label.TextWrapped=true; label.Parent=billboard
                    local box=Instance.new('BoxHandleAdornment'); box.Adornee=part; box.AlwaysOnTop=false; box.Color3=Color3.fromRGB(160,110,255); box.Transparency=.75; box.Parent=gui
                    m={highlight=highlight,billboard=billboard,label=label,box=box}; markers[ch]=m
                end
                m.highlight.Enabled=cfg.esp; m.billboard.Enabled=cfg.esp; m.box.Visible=cfg.hitbox
                m.highlight.OutlineColor=practice.visualColor; m.highlight.OutlineTransparency=practice.outlineAlpha
                m.box.Color3=practice.visualColor; m.box.Transparency=practice.boxAlpha
                m.billboard.MaxDistance=practice.visualRange; m.label.TextSize=practice.textSize
                m.box.Size=Vector3.new(cfg.size,cfg.size,cfg.size)
                local parts={}
                if cfg.names then parts[#parts+1]=pl.DisplayName end
                if cfg.health then parts[#parts+1]=('HP %d/%d'):format(math.floor(h.Health),math.floor(h.MaxHealth)) end
                if cfg.distance then parts[#parts+1]=('%d studs'):format(math.floor((part.Position-r.Position).Magnitude)) end
                m.label.Text=table.concat(parts,' | ')
            end
        end
    end
    for ch in pairs(markers) do if not seen[ch] then removeMarker(ch) end end
end
local function visible(o)
    if not o or not o:IsDescendantOf(pg) then return false end
    local cur=o
    while cur and cur~=pg do
        if cur:IsA('GuiObject') and not cur.Visible then return false end
        if cur:IsA('ScreenGui') and not cur.Enabled then return false end
        cur=cur.Parent
    end
    return o.AbsoluteSize.X>0 and o.AbsoluteSize.Y>0
end
local function menuOpen()
    return window and window.Main and window.Main.Parent and window.Main.Visible and (not window.Gui or not window.Gui:IsA('ScreenGui') or window.Gui.Enabled)
end
local function findButton(side)
    local cached=mobileButtons[side]
    if visible(cached) then return cached end
    local matches={}
    local aliases=side=='left' and {leftpunch=true,punchleft=true,leftjab=true,m1=true} or {rightpunch=true,punchright=true,rightjab=true,m2=true}
    for _,o in ipairs(pg:GetDescendants()) do
        if o:IsA('GuiButton') and visible(o) and not o:IsDescendantOf(gui) and not (window and window.Gui and o:IsDescendantOf(window.Gui)) then
            local n=o.Name:lower():gsub('[^%w]','')
            local txt=o:IsA('TextButton') and o.Text:lower():gsub('[^%w]','') or ''
            if aliases[n] or aliases[txt] then matches[#matches+1]=o end
        end
    end
    mobileButtons[side]=#matches==1 and matches[1] or nil
    return mobileButtons[side]
end
local function release()
    local p=pending; pending=nil
    if not p or not vim then return end
    pcall(function()
        if p.touch then vim:SendTouchEvent(8217,2,p.x,p.y) else vim:SendMouseButtonEvent(p.x,p.y,p.button,false,game,0) end
    end)
end
local function punch(side)
    if not vim then setStatus('Input unavailable'); return end
    if pending or menuOpen() or UIS:GetFocusedTextBox() then return end
    local x,y,button,touch
    if UIS.TouchEnabled and not UIS.MouseEnabled then
        local b=findButton(side)
        if not b then setStatus('Mobile punch button not identified: '..side); return end
        local point=b.AbsolutePosition+b.AbsoluteSize/2
        local screen=b:FindFirstAncestorWhichIsA('ScreenGui')
        if screen and not screen.IgnoreGuiInset then point=point+GuiService:GetGuiInset() end
        x,y,touch=point.X,point.Y,true
    else
        local cam=workspace.CurrentCamera
        if not cam then return end
        local p=cam.ViewportSize/2; x,y=p.X,p.Y; button=side=='left' and 0 or 1
    end
    local ok,err=pcall(function()
        if touch then vim:SendTouchEvent(8217,0,x,y) else vim:SendMouseButtonEvent(x,y,button,true,game,0) end
    end)
    if not ok then setStatus('Input rejected'); stats.lastError=tostring(err); stats.errors=stats.errors+1; return end
    pending={touch=touch,x=x,y=y,button=button}; serial=serial+1; local token=serial
    stats.sent=stats.sent+1; setStatus('Punch input sent; damage not verified')
    task.delay(.05,function() if serial==token then release() end end)
end
local function nearOpponent()
    local ch,_,r=character(me)
    if not ch then return false end
    local params=RaycastParams.new(); params.FilterType=Enum.RaycastFilterType.Exclude; params.FilterDescendantsInstances={ch}
    for _,pl in ipairs(Players:GetPlayers()) do
        if pl~=me then
            local other,_,part=character(pl)
            if other then
                local d=part.Position-r.Position
                if d.Magnitude<=cfg.range and d.Magnitude>.1 and r.CFrame.LookVector:Dot(d.Unit)>.35 then
                    local hit=workspace:Raycast(r.Position,d,params)
                    if not hit or hit.Instance:IsDescendantOf(other) then return true end
                end
            end
        end
    end
    return false
end
local function updatePunch()
    if not cfg.punch then return end
    if menuOpen() then setStatus('Minimize menu; raise guard manually'); return end
    if not nearOpponent() then setStatus('Waiting for nearby opponent'); return end
    if os.clock()-lastAttempt<cfg.delay then return end
    lastAttempt=os.clock()
    local side=(not cfg.alternate or nextLeft) and 'left' or 'right'
    nextLeft=not nextLeft; punch(side)
end
local function updatePersonal()
    local ch,h,r=character(me)
    if not h then
        telemetry.lastHealth=nil; telemetry.character=nil
        if healthDisplay then healthDisplay:Set('Waiting for character') end
        return
    end
    if telemetry.character~=ch then telemetry.character=ch; telemetry.lastHealth=h.Health; telemetry.low=false end
    local hp=h.Health/math.max(h.MaxHealth,1)*100
    if telemetry.lastHealth and h.Health<telemetry.lastHealth then
        telemetry.damageTaken=telemetry.damageTaken+telemetry.lastHealth-h.Health
        telemetry.damageEvents=telemetry.damageEvents+1
    end
    telemetry.lastHealth=h.Health
    local low=hp<=practice.healthThreshold
    if practice.lowHealth and low and not telemetry.low and os.clock()-telemetry.lastAlert>=5 then
        telemetry.lastAlert=os.clock()
        if UI and type(UI.Notify)=='function' then pcall(function() UI:Notify({Title='Low health',Message=string.format('Health: %.0f%%',hp),Duration=3}) end) end
    end
    telemetry.low=low
    if healthDisplay then healthDisplay:Set(practice.healthMonitor and string.format('HP: %.0f / %.0f (%.0f%%)\nWalk speed: %.1f | Actual speed: %.1f',h.Health,h.MaxHealth,hp,h.WalkSpeed,r.AssemblyLinearVelocity.Magnitude) or 'Monitor off') end
    if personalDisplay then personalDisplay:Set(string.format('Manual M1: %d | M2: %d\nSpace: %d | R: %d\nObserved damage: %.0f (%d events)\nRespawns: %d',telemetry.manualLeft,telemetry.manualRight,telemetry.manualSpace,telemetry.manualGuard,telemetry.damageTaken,telemetry.damageEvents,telemetry.respawns)) end
    if inputDisplay then inputDisplay:Set(practice.inputMonitor and telemetry.lastInput or 'Monitor off') end
    if practice.showPing then
        local ok,p=pcall(function() return me:GetNetworkPing()*1000 end)
        telemetry.ping=ok and math.floor(p+.5) or nil
    else telemetry.ping=nil end
    if connectionDisplay then connectionDisplay:Set(string.format('FPS: %d | NetworkPing: %s\nTouch: %s | Mouse: %s | Keyboard: %s',stats.fps,telemetry.ping and (telemetry.ping..' ms') or '--',tostring(UIS.TouchEnabled),tostring(UIS.MouseEnabled),tostring(UIS.KeyboardEnabled))) end
end
local function resetPersonal()
    telemetry.manualLeft=0; telemetry.manualRight=0; telemetry.manualSpace=0; telemetry.manualGuard=0
    telemetry.damageTaken=0; telemetry.damageEvents=0; telemetry.lastHealth=nil; telemetry.character=nil; telemetry.respawns=0
end
local function cleanup(fromLibrary)
    if not running then return end
    running=false; cfg.punch=false; serial=serial+1
    release(); pcall(restoreSpeed); pcall(clearMarkers)
    for _,c in ipairs(links) do pcall(function() c:Disconnect() end) end
    if gui then pcall(function() gui:Destroy() end) end
    if window and not fromLibrary then pcall(function() window:Destroy() end) end
    if env[key] then env[key]=nil end
end
local function boot()
    -- Accept the verified root place or a place in the same experience.
    local placeId, universeId = game.PlaceId, game.GameId
    local allowed = placeId == 103820982596314 or universeId == 10195887022
    assert(allowed, string.format('This prototype is limited to Catch A Fade 2. PlaceId: %s | UniverseId: %s', tostring(placeId), tostring(universeId)))
    local source=game:HttpGet('https://raw.githubusercontent.com/Kyotaah/lucidui/main/dist/lucidui.lua')
    local f,err=loadstring(source); assert(f,err)
    UI=f(); assert(type(UI)=='table' and type(UI.CreateWindow)=='function','LucidUI unavailable')
    window=UI:CreateWindow({Name='SCRIPT HUB | CATCH A FADE 2',Theme='Nebula',Width=650,Height=450,IntroEnabled=false})
    assert(window,'Window not created')
    if window.Gui and window.Gui:IsA('ScreenGui') then window.Gui.ResetOnSpawn=false end
    gui=Instance.new('ScreenGui'); gui.Name='SH_CAF2_Visuals'; gui.ResetOnSpawn=false; gui.Parent=pg
    local function section(tab,heading) return window:CreateTab({Name=tab}):CreateSection({Name=heading}) end
    local function toggle(s,name,k)
        controls[k]=s:CreateToggle({Name=name,CurrentValue=cfg[k],Callback=function(v) if running then cfg[k]=v==true; if k=='punch' and not v then release() end end end})
    end
    local function slider(s,name,k,a,b,step)
        s:CreateSlider({Name=name,Range={a,b},Increment=step,CurrentValue=cfg[k],Callback=function(v) if type(v)=='number' then cfg[k]=math.clamp(v,a,b) end end})
    end
    local function display(s,title,content) return s:CreateTextDisplay({Title=title,Content=content}) end
    local function action(s,name,fn) s:CreateButton({Name=name,Callback=function() if running then safe(name,fn) end end}) end
    local home=section('Home','Eclipse | V2.1')
    display(home,'Profile',me.DisplayName..' | Catch A Fade 2')
    display(home,'Controls','R = guard | M1/M2 = punch | Space = block/dive. Raise guard manually.')
    status=display(home,'Status','Waiting')
    local combat=section('Combat','Auto Punch')
    toggle(combat,'Auto Punch (experimental)','punch'); toggle(combat,'Alternate left / right','alternate')
    slider(combat,'Punch range (studs)','range',3,10,1); slider(combat,'Punch interval (seconds)','delay',.35,1.5,.05)
    display(combat,'Mobile','Requires identifiable punch buttons. Minimize menu before use. No damage confirmation.')
    local hit=section('Hitbox','Visual hitbox')
    toggle(hit,'Hitbox preview','hitbox'); slider(hit,'Preview size','size',2,12,1)
    display(hit,'Limitation','Visual only; real server hitbox is unchanged.')
    local movement=section('Movement','Speed')
    toggle(movement,'Speed (local test)','speed'); slider(movement,'Walk speed','walk',16,40,1)
    display(movement,'Status','Stops if the game restores speed.')
    local visual=section('ESP','Visible player indicators')
    toggle(visual,'Player ESP','esp'); toggle(visual,'Names','names'); toggle(visual,'Health','health'); toggle(visual,'Distance','distance')
    local function ptoggle(s,name,k)
        return s:CreateToggle({Name=name,CurrentValue=practice[k],Callback=function(v) if running then practice[k]=v==true end end})
    end
    local function pslider(s,name,k,a,b,step)
        return s:CreateSlider({Name=name,Range={a,b},Increment=step,CurrentValue=practice[k],Callback=function(v) if running and type(v)=='number' then practice[k]=math.clamp(v,a,b) end end})
    end
    pslider(visual,'Display range', 'visualRange',25,200,5)
    pslider(visual,'Outline transparency','outlineAlpha',0,1,.05)
    pslider(visual,'Preview transparency','boxAlpha',.1,1,.05)
    pslider(visual,'Label size','textSize',10,20,1)
    visual:CreateColorPicker({Name='Indicator color',Default=practice.visualColor,Callback=function(v) if typeof(v)=='Color3' then practice.visualColor=v end end})
    local health=section('Health','Personal monitor')
    ptoggle(health,'Health and movement monitor','healthMonitor'); ptoggle(health,'Low health warning','lowHealth')
    pslider(health,'Low health threshold (%)','healthThreshold',10,80,5)
    healthDisplay=display(health,'Live status','Waiting for character')
    local training=section('Training','Manual practice')
    display(training,'Controls reference','R: guard | M1/M2: punches | C: kick | V: spinning kick | F: headbutt | Space: block/dodge | G: slam | Q: crouch | Shift: sprint. Confirm custom bindings in game.')
    ptoggle(training,'Count manual input events (Auto Punch off)','manualCounter')
    personalDisplay=display(training,'Session statistics','Waiting')
    action(training,'Reset statistics',resetPersonal)
    display(training,'Reaction drill','Start, wait for GO!, then tap Respond or press Enter. Local exercise only; no combat action is sent.')
    drillDisplay=display(training,'Reaction results',drillSummary())
    action(training,'Start reaction drill',startDrill)
    action(training,'Respond',respondDrill)
    action(training,'Reset reaction results',function() drill.state='idle'; drill.results={}; drill.last=nil; drill.falseStarts=0; setDrillText() end)
    local device=section('Device','Input and performance')
    ptoggle(device,'Input monitor','inputMonitor'); ptoggle(device,'Network ping monitor','showPing')
    inputDisplay=display(device,'Last input','Waiting'); connectionDisplay=display(device,'Device and network','Waiting')
    display(device,'Important','Input events are not confirmed hits. NetworkPing is the Roblox metric, not a measured input delay.')
    local server=section('Server','Unavailable functions')
    display(server,'God Mode','Not implemented. Requires server-authorized damage control.')
    display(server,'Attract Players','Not implemented. Requires server-authorized movement.')
    local settings=section('Settings','Diagnostics')
    diagnostics=display(settings,'Runtime','Waiting')
    action(settings,'Pause active functions',function()
        cfg.punch=false; cfg.speed=false; release(); restoreSpeed()
        for _,k in ipairs({'punch','speed'}) do if controls[k] then pcall(function() controls[k]:Set(false) end) end end
        setStatus('Active functions paused')
    end)
    action(settings,'Clear errors',function() stats.errors=0; stats.lastError='None' end)
    action(settings,'Unload Script Hub',function() cleanup(false) end)
    if type(UI.OnCleanup)=='function' then UI:OnCleanup(function() cleanup(true) end) end
    env[key]=function() cleanup(false) end
    connect(me.CharacterRemoving,function() release(); restoreSpeed(); clearMarkers(); mobileButtons={left=nil,right=nil}; telemetry.lastHealth=nil; telemetry.character=nil end)
    connect(me.CharacterAdded,function() telemetry.respawns=telemetry.respawns+1 end)
    connect(UIS.InputBegan,function(input,processed)
        if not running then return end
        if practice.inputMonitor then telemetry.lastInput=tostring(input.UserInputType)..' / '..tostring(input.KeyCode)..(processed and ' (UI)' or '') end
        if not processed and not UIS:GetFocusedTextBox() and practice.manualCounter and not cfg.punch then
            if input.UserInputType==Enum.UserInputType.MouseButton1 then telemetry.manualLeft=telemetry.manualLeft+1
            elseif input.UserInputType==Enum.UserInputType.MouseButton2 then telemetry.manualRight=telemetry.manualRight+1
            elseif input.KeyCode==Enum.KeyCode.Space then telemetry.manualSpace=telemetry.manualSpace+1
            elseif input.KeyCode==Enum.KeyCode.R then telemetry.manualGuard=telemetry.manualGuard+1 end
        end
        if input.KeyCode==Enum.KeyCode.Return and not UIS:GetFocusedTextBox() and (drill.state=='waiting' or drill.state=='GO!') then respondDrill() end
    end)
    local elapsed,visualTime,displayTime,frames=0,0,0,0
    connect(RunService.Heartbeat,function(dt)
        if not running then return end
        elapsed=elapsed+dt; visualTime=visualTime+dt; displayTime=displayTime+dt; frames=frames+1
        updateDrill()
        if elapsed>=.10 then elapsed=0; safe('Punch',updatePunch); safe('Speed',updateSpeed) end
        if visualTime>=.25 then visualTime=0; safe('Visuals',updateVisuals) end
        if displayTime>=1 then
            stats.fps=math.floor(frames/displayTime+.5); displayTime=0; frames=0
            safe('Personal metrics',updatePersonal)
            safe('Status',function() status:Set(stats.last) end)
            safe('Diagnostics',function() diagnostics:Set(('FPS: %d | Inputs: %d | Errors: %d\n%s'):format(stats.fps,stats.sent,stats.errors,stats.lastError)) end)
        end
    end)
end
local ok,err=xpcall(boot,function(e) return tostring(e) end)
if not ok then
    cleanup(false); warn('[SCRIPT HUB STARTUP] '..err)
    local old=pg:FindFirstChild('SH_CAF2_Error'); if old then old:Destroy() end
    local g=Instance.new('ScreenGui'); g.Name='SH_CAF2_Error'; g.ResetOnSpawn=false; g.DisplayOrder=200; g.Parent=pg
    local b=Instance.new('TextButton'); b.Size=UDim2.fromScale(.8,.24); b.Position=UDim2.fromScale(.1,.38); b.TextWrapped=true; b.TextSize=16; b.TextColor3=Color3.new(1,1,1); b.BackgroundColor3=Color3.fromRGB(42,25,58); b.Text='SCRIPT HUB | STARTUP ERROR\n'..err..'\nTap to dismiss'; b.Parent=g; b.Activated:Connect(function() g:Destroy() end)
end
