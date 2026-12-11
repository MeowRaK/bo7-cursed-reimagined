-- Cursed Reimagined - prompt text for Perk Remove ("Press F to Remove ...").
-- Perk Remove - Made by Kazuto. Based on his zm_perk_remove_post.lua: same
-- helpers and native UI timer.
-- The GSC puts the text in dvar pr_prompt (zm_perk_remove.gsc) while you are
-- at a perk machine you can remove ("" = hidden).
-- Replaces zm_perk_remove_post.lua: keep the standalone Perk Remove mod off.
-- The Arsenal has its own copy: zm_cursed_arsenal_prompt_post.lua.
-- Install: Assets/Lua/ui/zm_cursed_perk_remove_prompt_post.lua
-- Position: AR_LEFT / AR_TOP are offsets from screen centre (virtual 1920x1080);
-- AR_LEFT lines the text up with the left edge of the prompt title,
-- AR_TOP puts it on the prompt's description line (same as zm_perk_remove_post.lua).

-- -------------------- SETTINGS --------------------
local USE_NATIVE = true   -- write into the prompt's own description line (false = old overlay)
-- Overlay only (used if the prompt card can't be found):
local AR_LEFT  = -62
local AR_TOP   = 192
local AR_WIDTH = 300
local AR_SIZE  = 16
local AR_RGB   = 0xd2d6dc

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
local old=rawget(_G,"CursedPerkRemovePrompt")
if old then old.enabled=false;if old.clear then pcall(old.clear) end end
local S={enabled=true,ticks=0}
rawset(_G,"CursedPerkRemovePrompt",S)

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

    call(frame,"SetAnchorsAndPosition",.5,.5,.5,.5,AR_LEFT,AR_LEFT+AR_WIDTH,AR_TOP,AR_TOP+AR_SIZE+8)
    local text=newElement("UIStyledText")
    call(text,"SetAnchorsAndPosition",0,1,0,1,0,AR_WIDTH,0,AR_SIZE+6)
    local fonts=rawget(_G,"FONT_HANDLE")
    local font=get(fonts,"SecondaryRegular") or get(fonts,"TertiaryMedium") or get(fonts,"PrimaryRegular")
    if font then call(text,"SetFont",font) end
    call(text,"SetFontSize",AR_SIZE*(tonumber(rawget(_G,"_PT")) or 1))
    call(text,"SetRGB",AR_RGB);call(text,"SetAlignment",0)
    passive(text);call(frame,"addElement",text)
    S.frame=frame;S.parent=parent;S.text=text
end

-- -------------------- NATIVE PROMPT LINE --------------------
-- The Zombies prompt card (widget id "zminteractiveobjectbutton", see
-- ui/generated/widgets/ingame/zm/sat/zminteractiveobjectbutton.lua) has a
-- "description" line under the title. The perk machine hint leaves it empty, so
-- the text goes straight into it: same spot, font and color as perk
-- descriptions. Falls back to the overlay below if the card is not found.
local function alive(element)
    if element==nil then return false end
    local ok,parent=pcall(call,element,"getParent")
    return ok and parent~=nil
end
local function findCards(root)
    local found,stack,seen={}, {root},0
    while #stack>0 and seen<20000 do
        local element=table.remove(stack);seen=seen+1
        if get(element,"id")=="zminteractiveobjectbutton" and get(element,"description") then
            found[#found+1]=element
        end
        local okChild,child=pcall(call,element,"getFirstChild")
        while okChild and child do
            stack[#stack+1]=child
            okChild,child=pcall(call,child,"getNextSibling")
        end
    end
    return found
end
local function cards()
    local list=S.cards
    local valid=list and #list>0
    if valid then for _,card in ipairs(list) do if not alive(card) then valid=false;break end end end
    if not valid and (S.ticks-(S.cardScan or -999))>=30 then
        S.cardScan=S.ticks
        local root=displayParent()
        list=root and findCards(root) or {}
        S.cards=list
    end
    return S.cards or {}
end
local function nativeSet(value)
    local list=cards()
    if #list==0 then return false end
    for _,card in ipairs(list) do
        local desc=get(card,"description")
        local ok,current=pcall(call,desc,"getText")
        if not ok or current~=value then pcall(call,desc,"setText",value) end
    end
    S.nativeText=value
    return true
end
-- The game's own description for the prompt now on screen (cg.hud.hints.
-- interactiveObject.description, the value the card's subscriber shows).
local function stockDescription()
    local model=get(get(get(get(get(rawget(_G,"_DataSources"),"cg"),"hud"),"hints"),"interactiveObject"),"description")
    if model==nil then return "" end
    local ok,value=pcall(call,model,"GetValue",0)
    if ok and type(value)=="string" then return value end
    return ""
end
-- Leaving the machine: put the game's own description back (usually empty),
-- whatever the line shows now.
local function nativeClear()
    if not S.nativeText then return end
    local stock=stockDescription()
    for _,card in ipairs(S.cards or {}) do
        if alive(card) then pcall(call,get(card,"description"),"setText",stock) end
    end
    S.nativeText=nil
end

-- -------------------- UPDATE --------------------
local function tick()
    S.ticks=S.ticks+1
    if not inMatch() then if S.frame then clear() end;S.cards=nil;S.nativeText=nil;return end

    local value=read("pr_prompt") or ""
    if value=="" or invoke(get(rawget(_G,"LUI"),"FlowManager"),"IsInStack",H("MPPauseMenu"))==true then
        nativeClear();hide();return
    end
    if USE_NATIVE and nativeSet(value) then hide();return end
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
            local animation=call(host,"Wait",16)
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
