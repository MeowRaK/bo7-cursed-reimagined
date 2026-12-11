-- Cursed Reimagined - Rex Infernus coordinates (test tool for the height limits).
-- Shows the dvar cursed_rex_coords ("X ...   Y ...   Z (height) ...") on screen.
-- The GSC (zm_cursed_rex_fixes.gsc, rex_coords_show) writes it on Rex Infernus
-- while cursed_opt_rex_no_barriers and cursed_rex_show_coords are on;
-- "" = hidden (other maps, boss fight, setting off).
-- Same helpers and native UI timer as zm_cursed_arsenal_prompt_post.lua.

-- -------------------- SETTINGS --------------------
-- Position: offsets from the top centre of the screen (virtual 1920x1080).
local RC_TOP   = 150
local RC_WIDTH = 600
local RC_SIZE  = 20
local RC_RGB   = 0xffffff

-- -------------------- SETUP --------------------
local C=rawget(_G,"CLUA")
local H=rawget(_G,"xhash") or rawget(_G,"PushXHash") or (type(C)=="table" and C.PushXHash)
local HD=rawget(_G,"xhashdvar") or rawget(_G,"PushXHashDvar") or (type(C)=="table" and C.PushXHashDvar)
if type(H)~="function" or type(HD)~="function" then return end
local function cachedHash(native)
    local cache={}
    return function(name)
        local value=cache[name]
        if value==nil then value=native(name);cache[name]=value end
        return value
    end
end
H,HD=cachedHash(H),cachedHash(HD)
local old=rawget(_G,"CursedRexCoords")
if old then old.enabled=false;if old.clear then pcall(old.clear) end end
local S={enabled=true,ticks=0}
rawset(_G,"CursedRexCoords",S)

-- -------------------- HELPERS --------------------
local function get(object,key)
    if object==nil then return nil end
    local plain,value=pcall(function()return object[key]end)
    if plain and value~=nil then return value end
    local ok,hashed=pcall(function()return object[H(key)]end)
    if ok then return hashed end
    return nil
end
local function invoke(object,key,...)
    local f=get(object,key)
    if type(f)=="function" then return f(...) end
end
local function call(object,key,...)
    local f=get(object,key)
    if type(f)=="function" then return f(object,...) end
end
local function read(name)
    local value=invoke(rawget(_G,"Dvar"),"GetDvarString",HD(name))
    if value~=nil then return tostring(value) end
end
local function inMatch()
    return invoke(rawget(_G,"Engine"),"InFrontend")==false
end
local function newElement(kind)
    local f=get(get(rawget(_G,"LUI"),kind),"new")
    if type(f)~="function" then error("Native "..kind.." constructor unavailable",0) end
    return f()
end
local function passive(element)
    call(element,"SetHandleMouse",false);call(element,"setFocusable",false)
end

-- -------------------- DRAWING --------------------
local function clear()
    if S.frame then pcall(call,S.frame,"closeTree") end
    S.frame=nil;S.parent=nil;S.text=nil;S.last=nil;S.visible=false
end
local function hide()
    if S.frame and S.visible then call(S.frame,"SetAlpha",0,0) end
    S.visible=false;S.last=nil
end
local function parentFor(root)
    if type(get(root,"addElement"))~="function" then return nil end
    for _=1,16 do
        local parent=call(root,"getParent")
        if not parent or parent==root then break end
        root=parent
    end
    return root
end
local function displayParent()
    return parentFor(invoke(get(rawget(_G,"LUI"),"UIRoot"),"GetRootForControllerIndex",0))
end

local function build(parent)
    clear()
    local frame=newElement("UIElement")
    call(frame,"SetAlpha",0);call(frame,"setPriority",1000);passive(frame);call(parent,"addElement",frame)
    call(frame,"SetAnchorsAndPosition",.5,.5,0,1,-RC_WIDTH/2,RC_WIDTH/2,RC_TOP,RC_TOP+RC_SIZE+8)
    local text=newElement("UIStyledText")
    call(text,"SetAnchorsAndPosition",0,1,0,1,0,RC_WIDTH,0,RC_SIZE+6)
    local fonts=rawget(_G,"FONT_HANDLE")
    local font=get(fonts,"SecondaryRegular") or get(fonts,"TertiaryMedium") or get(fonts,"PrimaryRegular")
    if font then call(text,"SetFont",font) end
    call(text,"SetFontSize",RC_SIZE*(tonumber(rawget(_G,"_PT")) or 1))
    call(text,"SetRGB",RC_RGB);call(text,"SetAlignment",1)
    passive(text);call(frame,"addElement",text)
    S.frame=frame;S.parent=parent;S.text=text
end

-- -------------------- UPDATE --------------------
local function tick()
    S.ticks=S.ticks+1
    if not inMatch() then if S.frame then clear() end;return end
    local value=read("cursed_rex_coords") or ""
    if value=="" or invoke(get(rawget(_G,"LUI"),"FlowManager"),"IsInStack",H("MPPauseMenu"))==true then
        hide();return
    end
    local parent=displayParent()
    if not parent then return end
    if not S.frame or S.parent~=parent then build(parent) end
    if value~=S.last then call(S.text,"setText",value);S.last=value end
    if not S.visible then call(S.frame,"SetAlpha",1,0);S.visible=true end
end

-- -------------------- TIMER --------------------
local function timerRoot()
    local L=rawget(_G,"LUI")
    local ok,current=pcall(invoke,L,"GetRoot")
    if ok and current then return current end
    return get(L,"primaryRoot")
end
local function ensureTimer()
    if not S.enabled then return end
    local root=timerRoot()
    if not root then return end
    local okParent,parent=pcall(call,S.timer,"getParent")
    if okParent and parent==root then return end
    if S.timer then pcall(call,S.timer,"closeTree") end
    S.timer=nil
    pcall(function()
        local host=newElement("UIElement")
        passive(host);call(root,"addElement",host);S.timer=host
        local function schedule()
            if not S.enabled or S.timer~=host then return end
            local animation=call(host,"Wait",50)
            if not animation then S.timer=nil;return end
            animation.onComplete=function()
                if not S.enabled or S.timer~=host then return end
                local ok=pcall(tick)
                if not ok then clear() end
                pcall(schedule)
            end
        end
        schedule()
    end)
end
S.ensureTimer=ensureTimer;S.clear=clear

-- -------------------- RESTART --------------------
local installed=setmetatable({},{__mode="k"})
local function install()
    local input=get(rawget(_G,"LUI"),"UIRoot")
    local original=get(input,"QueueInput")
    if type(original)~="function" or installed[input] then return end
    local wrapped=function(...)
        if S.enabled then pcall(ensureTimer) end
        return original(...)
    end
    installed[input]=true
    input.QueueInput=wrapped;input[H("QueueInput")]=wrapped
end
pcall(ensureTimer)
pcall(install)
